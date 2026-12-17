/// Playlist thumbnail engine: priority-band queue, concurrency semaphore,
/// request timeout, cancellation and the byte-budgeted LRU cache
/// (Phase 34, THMB-02/04/05; decided in 34-DECISIONS.md §A D2/D5/D6/D9).
///
/// 本文件属于纯 Dart 层（`mpv_kit`）：零 Flutter import、零 dart:io——编排面
/// 可在无 libmpv 的 ms 级单测里闭环（`test/thumbnail_cache_test.dart`）。
/// worker 的真实取帧（mode-A 回合 + headless core 生命周期）由
/// [MpvWorkerFetchAdapter] 经 [ThumbnailWorkerFactory] 的默认路径接入
/// （34-04）：默认构造即真实 worker，纯 Dart 测试仍走 [ThumbnailEngine.forTesting]
/// 注入假 fetch。
///
/// Freeze-invisible by the `MpvCreateLease` precedent (33-DECISIONS §A D1):
/// [ThumbnailEngine] is exported by the package barrel, but it adds zero
/// members to `Mpv` or `Player` — the api-freeze reflection test only
/// reflects those two classes, so a new class stays invisible to the frozen
/// assertions (never add these types to its `_baseline` keys).
///
/// Contract (34-DECISIONS.md §A + §B + RESEARCH 纪律):
///
/// - D5: the class name is the frozen `ThumbnailEngine`; 34-06's
///   `MpvThumbnails` and 34-05's `MpvThumbnailCompat` consume this face.
/// - X5/D6: `maxConcurrent` defaults to 1 (serial worker); the worker pool
///   is created lazily per slot only when `maxConcurrent > 1`. There is
///   **no static singleton** — hot restart zeroes statics while cores live;
///   the app owns the instance and calls [dispose] explicitly.
/// - D9: every negative outcome lands as a typed [MpvThumbnailFailure] —
///   the engine API face never throws a media/lifecycle error to the caller.
///   The only throws are [ArgumentError] parameter-shape guards (empty
///   source, negative time, non-positive box), the same construction-time
///   validation class as `fitIntoBox` — `pregenerate` isolates even those
///   per item (`逐条隔离 try→Failure`), mapped to the load/seek-family
///   face with a `parameter-shape:` detail prefix (the nine-value D9
///   vocabulary has no dedicated validation bucket; `disposed` would be the
///   engine-lifecycle lie — 34-09 M5).
/// - D1/D11: a request whose time point is omitted (`timeMs: null`) is the
///   engine-default face — the worker's duration preread resolves the D3
///   key face and the round sends the mpv-native `10%` percent syntax
///   (A7: one absolute-seconds fallback if the percent load fails). Explicit
///   times are clamped by the worker round (`min(t, dur - 500ms)`) so the
///   app never branches (D11 absorbed-by-engine).
/// - Cancellation is a three-state machine (done/failed/cancelled, RESEARCH
///   Pitfall 8): [MpvThumbnailFailureReason.cancelled] never counts as
///   completed; `pregenerate` accounting moves cancelled items out of
///   `total` (「cancelled 只减 total」口径), so `completed + failed` stays
///   equal to the live `total` and `completed + failed + cancelled` equals
///   the initial batch size.
/// - S5 boundary for timers: the **single** Dart [Timer] in this file is the
///   idle worker reclaim (D6: `idle-self-destruct=timer-30s(injectable,
///   zero=disabled)`). It is opportunistic memory reclaim and participates
///   in no correctness wait — request timeout uses `Future.timeout`, queue
///   wakeups are synchronous, and no retry/sleep/polling exists anywhere
///   (the A7 percent-fallback is a decision-mandated single fallback path,
///   not a retry loop).
/// - Timing-out or cancelled rounds release their dispatch slot immediately;
///   the underlying worker round keeps running (a worker cannot be force-
///   killed) and a late success still lands in the cache — it is a valid
///   frame for that key, and progress accounting never counts it twice. A
///   superseded round re-checks its identity after every await and before
///   issuing any further command — the screenshot and the trailing `stop`
///   included — and it never memoizes a probe face captured after it was
///   superseded (34-09 H1: the pre-34-09 guard covered only the
///   screenshot; the late `stop` could kill the next round's playback and
///   a raced probe could memoize the other source's dims/duration).
/// - THMB-08 teardown: every disposal path (explicit [dispose], idle
///   reclaim) routes through one helper — the Phase 32 `disposeAsync` +
///   `coreDisposed` bounded-wait contract per core, never hand-rolled
///   timeout or kill logic.
library;

import 'dart:async';
import 'dart:collection';

import 'package:meta/meta.dart';

import '../core/errors.dart';
import '../core/events.dart';
import '../core/mpv.dart';
import '../player/models.dart';
import 'thumbnail_cache.dart'
    show ThumbnailCache, cacheKeyFor, thumbnailStatProbe;
import 'thumbnail_models.dart';
import 'worker_options.dart' show mpvPinnedWorkerOptions;

/// The real frame-fetch function a worker provides; [MpvWorkerFetchAdapter]
/// is the 34-04 implementation behind this interface. The pure-Dart tests
/// inject hand-written fakes (no mock packages — 里程碑裁定 T-34-SC).
typedef ThumbnailFetchFn =
    Future<MpvThumbnailResult> Function(ThumbnailRequest request);

/// Lazy worker interface (D6 worker-host): the real resident headless core
/// is [MpvWorkerFetchAdapter]. The engine creates workers on first use per
/// dispatch slot and destroys them on idle ([ThumbnailEngine.dispose]
/// disposes eagerly).
abstract interface class ThumbnailWorker {
  /// Runs one fetch round for [request] (the resolved time point is set;
  /// `timeMs == null` marks the D1 engine-default face — the round sends
  /// the mpv-native percent syntax for it).
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request);

  /// Duration preread for the D1 default-time resolution (34-04). Returns
  /// `(durationMs, null)` on success, or `(null, typed failure)` so the
  /// engine settles a default-time request with the probe's classified
  /// failure instead of misclassifying a media error as a dispatch fault.
  /// Implementations must never throw across this face.
  Future<(int?, MpvThumbnailFailure?)> probeDurationMs(String source);

  /// Tears the worker down (real core disposal uses the Phase 32
  /// `disposeAsync` + `coreDisposed` bounded-wait contract).
  Future<void> dispose();

  /// Drops this worker's per-source probe memo entry for [source] (34-09
  /// H3 联动裁定: the D3 invalidation and the probe memo move together —
  /// a source whose on-disk (size, mtime) face changed must not keep
  /// serving stale dims/duration from the memo). Implementations without a
  /// memo may no-op.
  void invalidateProbeMemo(String source);
}

/// Creates the worker for dispatch [slot]; the engine's default factory
/// builds [MpvWorkerFetchAdapter] (the real resident headless core).
typedef ThumbnailWorkerFactory = ThumbnailWorker Function(int slot);

/// One queued or in-flight fetch round. All accounting for the job — queue
/// membership, key registration, resolve-once — flows through the engine's
/// single structures; the job itself only carries identity and state. `key`
/// is mutable by design: a D1 default-time request is queued under a
/// provisional key and re-keyed once the worker's duration preread resolves
/// the D3 key face.
final class _Job {
  _Job({required this.bandSeq, required this.request, required this.key});

  final (int, int) bandSeq;
  final ThumbnailRequest request;
  String key;
  final Completer<MpvThumbnailResult> completer = Completer<MpvThumbnailResult>();
  int slot = 0;
  bool dispatched = false;
  bool resolved = false;
}

/// 缩略图取帧引擎（D5 命名定稿；app 持有、禁 static 单例）。
///
/// Public face frozen for 34-04/34-05/34-06: [fetch], [pregenerate],
/// [cancel]/[cancelAll], [dispose], [evictions], plus the `@visibleForTesting`
/// [aliveWorkerCount] / `forTesting` seams (Anime4k.forTesting precedent).
final class ThumbnailEngine {
  /// Creates an engine. The default [workerFactory] wires the real worker
  /// ([MpvWorkerFetchAdapter] — one lazily-created resident headless core
  /// per slot, Phase 32 teardown contract); inject a factory only in tests.
  ///
  /// [maxConcurrent] defaults to 1 (X5 裁定：并发默认 1 天然串行；提并发必须
  /// 附 Windows 真机数值). [cacheMaxBytes] defaults to the D2 budget
  /// (67108864 = 64 MiB). [requestTimeout] bounds one fetch round; the
  /// [idleTimeout] timer reclaims idle workers (`Duration.zero` = disabled,
  /// D6), and it never participates in a correctness wait (S5).
  /// [onWorkerDisposed] is the THMB-08 self-destruct observation hook
  /// (fires after a worker's teardown completes — the idle-reclaim test's
  /// event-driven wait, never a polling loop).
  ThumbnailEngine({
    String? libraryPath,
    int maxConcurrent = 1,
    int cacheMaxBytes = 67108864,
    Duration requestTimeout = const Duration(seconds: 30),
    Duration idleTimeout = const Duration(seconds: 30),
    ThumbnailWorkerFactory? workerFactory,
    @visibleForTesting void Function(int slot)? onWorkerDisposed,
    @visibleForTesting void Function(MpvThumbnailResult result)?
        onPregenerateItemResultForTesting,
  }) : _maxConcurrent = maxConcurrent < 1 ? 1 : maxConcurrent,
       _requestTimeout = requestTimeout,
       _idleTimeout = idleTimeout,
       _onWorkerDisposed = onWorkerDisposed,
       _onPregenerateItemResult = onPregenerateItemResultForTesting,
       _workerFactory =
           workerFactory ??
           ((slot) => MpvWorkerFetchAdapter(libraryPath: libraryPath, slot: slot)) {
    // H3 (34-09): the production cache carries the real D3 (size, mtime)
    // probe — the D3 invalidation is a cache-key contract (34-DECISIONS
    // D3), and the pre-34-09 wiring left `_statChanged` permanently false
    // (a dead invalidation path while 34-04-SUMMARY claimed the memo face
    // "protected by D3"). The forTesting constructor lands here too, so
    // the production construction point is asserted by the same tests.
    _cache = ThumbnailCache(maxBytes: cacheMaxBytes, statFn: thumbnailStatProbe);
  }

  /// Test seam (Anime4k.forTesting precedent): injects the worker's fetch
  /// function so queue/semaphore/cancel/timeout/cache orchestration runs
  /// against hand-written fakes with zero libmpv dependency.
  ///
  /// Default [idleTimeout] here is `Duration.zero` (reclaim disabled) — the
  /// reclaim tests inject a short value explicitly.
  @visibleForTesting
  ThumbnailEngine.forTesting({
    required ThumbnailFetchFn fetchFn,
    int maxConcurrent = 1,
    int cacheMaxBytes = 67108864,
    Duration requestTimeout = const Duration(seconds: 30),
    Duration idleTimeout = Duration.zero,
    void Function(int slot)? onWorkerDisposed,
    void Function(MpvThumbnailResult result)? onPregenerateItemResultForTesting,
  }) : this(
         maxConcurrent: maxConcurrent,
         cacheMaxBytes: cacheMaxBytes,
         requestTimeout: requestTimeout,
         idleTimeout: idleTimeout,
         onWorkerDisposed: onWorkerDisposed,
         onPregenerateItemResultForTesting: onPregenerateItemResultForTesting,
         workerFactory: (slot) => _FnWorker(fetchFn),
       );

  final int _maxConcurrent;
  final Duration _requestTimeout;
  final Duration _idleTimeout;
  final ThumbnailWorkerFactory _workerFactory;
  final void Function(int slot)? _onWorkerDisposed;
  final void Function(MpvThumbnailResult result)? _onPregenerateItemResult;

  late final ThumbnailCache _cache;

  /// Per-source on-disk (size, mtime) fingerprints seen by THIS engine —
  /// the memo-staleness sensor (34-09 H3). The cache keeps its own
  /// per-entry fingerprints (its invalidation domain is the cached frame);
  /// this one covers the workers' probe memos, whose staleness domain is
  /// the worker: when a source's (size, mtime) face changes between
  /// fetches, every live worker's memo entry for it is dropped so the next
  /// round re-probes the NEW file instead of sizing/clamping against the
  /// old one (联动裁定 34-REVIEW H3). Entries are tiny (int + DateTime per
  /// source, playlist scale).
  final Map<String, (int, DateTime)> _statFingerprints =
      <String, (int, DateTime)>{};

  /// Priority-band queue: band order `visible(0) < nearCursor(1) <
  /// background(2)`, in-band FIFO by a monotonic seq — the map's first key
  /// is always the next job to dispatch（单一记账归属照 handle_lease 纪律：
  /// the queue is the single owner of "what is waiting, in what order"）.
  final SplayTreeMap<(int, int), _Job> _queue =
      SplayTreeMap<(int, int), _Job>(
        (a, b) =>
            a.$1 != b.$1 ? (a.$1 - b.$1).sign : (a.$2 - b.$2).sign,
      );

  final Map<String, Set<_Job>> _jobsByKey = <String, Set<_Job>>{};
  final Map<int, ThumbnailWorker> _workers = <int, ThumbnailWorker>{};
  int _active = 0;
  int _seq = 0;
  int _cancelEpoch = 0;
  bool _disposed = false;
  Timer? _idleTimer;

  /// The number of lazily-created workers currently alive — the engine-side
  /// observation port for THMB-08's four-path zero-survivor assertions.
  /// Lives on this class, not on `Mpv`/`Player`, so the frozen reflection
  /// surface stays untouched.
  @visibleForTesting
  int get aliveWorkerCount => _workers.length;

  /// The cache keys currently registered in the engine's pending-job map —
  /// the M1 (34-09) leak-assertion port: a cancelled queued job must leave
  /// this set immediately (it can never settle through `_settle`).
  @visibleForTesting
  Set<String> get pendingKeysForTesting => _jobsByKey.keys.toSet();

  /// Cache evictions passthrough (LRU 逐出键广播，供便捷层 provider evict
  /// 联动 — RESEARCH Pitfall 11).
  Stream<String> get evictions => _cache.evictions;

  /// Fetches one thumbnail. Never throws media/lifecycle errors: everything
  /// lands as a typed [MpvThumbnailResult].
  ///
  /// Parameter-shape problems throw [ArgumentError] (construction-time
  /// validation, `fitIntoBox` precedent); a well-formed request that cannot
  /// be served resolves typed — including a disposed engine.
  ///
  /// D1 default: omitting [timeMs] queues the request under a provisional
  /// key; the worker's duration preread resolves the D3 key face before the
  /// cache lookup, so the result is cached under the resolved `t=` key like
  /// any explicit request. The provisional key is never published (callers
  /// of [cancel] key off `MpvThumbnailSuccess.cacheKey`, which is the
  /// resolved face).
  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) {
    _validateArgs(source: source, timeMs: timeMs, maxWidth: maxWidth, maxHeight: maxHeight);
    if (_disposed) {
      return Future<MpvThumbnailResult>.value(
        const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'engine disposed',
        ),
      );
    }
    // H3 (34-09): the passive (size, mtime) sensor runs before any
    // queue/peek face so a changed source can never reach a round with a
    // memoized stale dims/duration face.
    _invalidateMemoIfSourceChanged(source);
    final isDefaultTime = timeMs == null;
    // D3 key face for resolved requests; a distinct provisional key for the
    // default-time face (never collides with `cacheKeyFor` output, never
    // published, replaced on resolution).
    final key = isDefaultTime
        ? 'pending|$source|t=<unresolved>|box=${maxWidth ?? '*'}x${maxHeight ?? '*'}'
        : cacheKeyFor(
            source: source,
            resolvedTimeMs: timeMs,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          );
    // Fast path: sync LRU hit check (with invalidation) — no queue round.
    // Only meaningful for resolved requests (the default-time key does not
    // exist until the worker resolves it).
    final hit = isDefaultTime ? null : _cache.peek(key);
    if (hit != null) {
      return Future<MpvThumbnailResult>.value(hit);
    }
    final job = _Job(
      bandSeq: (priority.index, _seq++),
      request: ThumbnailRequest(
        source: source,
        timeMs: timeMs,
        resolvedTimeMs: timeMs,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        priority: priority,
      ),
      key: key,
    );
    _queue[job.bandSeq] = job;
    (_jobsByKey[key] ??= <_Job>{}).add(job);
    _pump();
    return job.completer.future;
  }

  /// Pregenerates a batch, emitting a [ThumbnailProgress] per resolved item
  /// plus the initial zero-progress. Single-subscription (the stream IS the
  /// batch). Per-item isolation: one malformed request or failed round lands
  /// typed and the batch continues (RESEARCH Pitfall 7 / THMB-06).
  ///
  /// After [cancelAll] the remaining items leave the expected set
  /// (「cancelled 只减 total」) and the stream closes — nothing is fetched
  /// behind a cancellation.
  Stream<ThumbnailProgress> pregenerate(
    List<ThumbnailRequest> requests, {
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) async* {
    if (_disposed) {
      return;
    }
    final epoch = _cancelEpoch;
    var completed = 0;
    var failed = 0;
    var total = requests.length;
    yield ThumbnailProgress(completed: 0, total: total, failed: 0);
    for (final request in requests) {
      if (_disposed) {
        return;
      }
      if (epoch != _cancelEpoch) {
        while (total > completed + failed) {
          total--;
          yield ThumbnailProgress(
            completed: completed,
            total: total,
            failed: failed,
          );
        }
        return;
      }
      // Mutable on purpose: the try/catch isolation assigns twice.
      MpvThumbnailResult result;
      try {
        result = await fetch(
          source: request.source,
          timeMs: request.resolvedTimeMs ?? request.timeMs,
          maxWidth: request.maxWidth,
          maxHeight: request.maxHeight,
          priority: priority,
        );
      } on ArgumentError catch (error) {
        // M5 (34-09): a malformed batch item is a construction-time
        // parameter-shape reject — NOT an engine-lifecycle state. The D9
        // nine-value vocabulary has no dedicated validation bucket, so the
        // explicit mapping is the load/seek-family face (`seekFailure`: the
        // round cannot even begin — the D9 坏索引 row covers a bad time
        // point), with a `parameter-shape:` detail prefix so diagnosis
        // names the real error family. Pre-34-09 this face was mislabeled
        // `disposed` (the engine is alive — the label lied).
        result = MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.seekFailure,
          detail: 'parameter-shape: $error',
        );
      } on Object catch (error) {
        // 逐条隔离 try→Failure：malformed items land typed (D9), the batch
        // never breaks (RESEARCH Pitfall 7). Defensive net classified like
        // the dispatch-level one (`seekFailure` — load/seek family).
        result = MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.seekFailure,
          detail: error.toString(),
        );
      }
      final reportItem = _onPregenerateItemResult;
      if (reportItem != null) {
        reportItem(result);
      }
      switch (result) {
        case MpvThumbnailSuccess():
          completed++;
        case MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.cancelled,
        ):
          total--; // cancelled 只减 total（Pitfall 8 口径）
        case MpvThumbnailFailure():
          failed++;
      }
      yield ThumbnailProgress(
        completed: completed,
        total: total,
        failed: failed,
      );
    }
  }

  /// Invalidates every cached frame of [source] (cache face) and drops the
  /// workers' probe memo entries for it (memo face — 34-09 H3 联动裁定:
  /// the two staleness domains move together). The explicit entry point for
  /// convenience layers / file-change events; the passive (size, mtime)
  /// sensor runs on [fetch] and covers the faces a watcher cannot wait for.
  void invalidate(String source) {
    _cache.invalidate(source);
    for (final worker in _workers.values) {
      worker.invalidateProbeMemo(source);
    }
  }

  /// The passive (size, mtime) sensor (34-09 H3): records the source's
  /// current on-disk fingerprint and, when it differs from the previous
  /// fetch's fingerprint, drops every live worker's probe memo entry for
  /// the source. Non-file/unreadable faces stat null → skip (the D3
  /// documented face).
  void _invalidateMemoIfSourceChanged(String source) {
    final stat = thumbnailStatProbe(source);
    if (stat == null) {
      return;
    }
    final fingerprint = (stat.size, stat.modified);
    final seen = _statFingerprints[source];
    _statFingerprints[source] = fingerprint;
    if (seen != null &&
        (seen.$1 != fingerprint.$1 || seen.$2 != fingerprint.$2)) {
      for (final worker in _workers.values) {
        worker.invalidateProbeMemo(source);
      }
    }
  }

  /// Cancels every outstanding request carrying [cacheKey] (see
  /// [cacheKeyFor]; [MpvThumbnailSuccess.cacheKey] hands it to callers).
  /// Queued jobs are dropped; in-flight jobs resolve typed
  /// [MpvThumbnailFailureReason.cancelled] immediately while their worker
  /// round runs out unobserved (never counted as completed).
  void cancel(String cacheKey) {
    final jobs = _jobsByKey[cacheKey]?.toList();
    if (jobs == null) {
      return;
    }
    for (final job in jobs) {
      _cancelJob(job);
    }
  }

  /// Cancels all outstanding requests (queued and in-flight) and raises the
  /// cancellation epoch so running [pregenerate] batches stop fetching and
  /// settle their accounting per the Pitfall-8 口径.
  void cancelAll() {
    _cancelEpoch++;
    final jobs = <_Job>[
      for (final keyed in _jobsByKey.values) ...keyed,
    ];
    for (final job in jobs) {
      _cancelJob(job);
    }
  }

  /// Idempotent teardown (幂等闸首行照 video_controller 惯例): cancels the
  /// idle timer, drains the queue with typed `disposed` failures, lets
  /// in-flight rounds finish naturally (bounded by [requestTimeout]) and
  /// disposes every live worker — each via the Phase 32 `disposeAsync` +
  /// `coreDisposed` bounded-wait contract (Analog C; the engine never
  /// hand-rolls its own teardown timeout). Further calls are no-ops.
  /// This is the engine face of the THMB-08 parent-close path (34-06's
  /// facade dispose delegates here).
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _idleTimer?.cancel();
    _idleTimer = null;
    _cancelEpoch++;
    for (final bandSeq in _queue.keys.toList()) {
      final job = _queue.remove(bandSeq);
      if (job != null) {
        _settle(
          job,
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.disposed,
            detail: 'engine disposed',
          ),
        );
      }
    }
    final workers = List.of(_workers.entries);
    _workers.clear();
    for (final entry in workers) {
      await _disposeWorker(entry.key, entry.value);
    }
    _cache.close();
  }

  void _validateArgs({
    required String source,
    required int? timeMs,
    required int? maxWidth,
    required int? maxHeight,
  }) {
    if (source.isEmpty) {
      throw ArgumentError.value(source, 'source', 'must not be empty');
    }
    if (timeMs != null && timeMs < 0) {
      throw ArgumentError.value(timeMs, 'timeMs', 'must not be negative');
    }
    if (maxWidth != null && maxWidth <= 0) {
      throw ArgumentError.value(maxWidth, 'maxWidth', 'must be positive');
    }
    if (maxHeight != null && maxHeight <= 0) {
      throw ArgumentError.value(maxHeight, 'maxHeight', 'must be positive');
    }
  }

  /// Dispatch loop: fills every free slot from the queue head (band order,
  /// in-band FIFO). Synchronous — a job's worker round starts within the
  /// caller's task, which is what makes the tests' completers observable
  /// without any polling.
  void _pump() {
    while (!_disposed && _active < _maxConcurrent && _queue.isNotEmpty) {
      final bandSeq = _queue.firstKey();
      if (bandSeq == null) {
        break;
      }
      final job = _queue.remove(bandSeq);
      if (job == null) {
        break;
      }
      job.slot = _active;
      job.dispatched = true;
      _active++;
      unawaited(_run(job));
    }
  }

  Future<void> _run(_Job job) async {
    MpvThumbnailResult result;
    try {
      final worker = _ensureWorker(job.slot);
      if (worker == null) {
        result = const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'no worker wired (34-04 fills MpvWorkerFetchAdapter)',
        );
      } else {
        // The timeout bounds the WHOLE round — the D1 default-time probe
        // resolution included, not just the cache face.
        result = await _round(job, worker).timeout(
          _requestTimeout,
          onTimeout:
              () => MpvThumbnailFailure(
                reason: MpvThumbnailFailureReason.timeout,
                detail:
                    'round exceeded ${_requestTimeout.inMilliseconds} ms '
                    '(source: ${job.request.source})',
              ),
        );
      }
    } on Object catch (error) {
      // Defensive never-throw net: dispatch internals must not leak.
      result = MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.seekFailure,
        detail: error.toString(),
      );
    }
    _active--;
    _armIdleTimer();
    _settle(job, result);
    if (!_disposed) {
      _pump();
    }
  }

  /// One dispatched round: resolves the D1 default time when needed, then
  /// runs the cached fetch through the slot worker.
  Future<MpvThumbnailResult> _round(_Job job, ThumbnailWorker worker) async {
    var request = job.request;
    if (request.resolvedTimeMs == null) {
      // D1 default: the worker's duration preread resolves the key face;
      // the round itself sends the mpv-native percent syntax (D1 resolver).
      final (durationMs, failure) = await worker.probeDurationMs(request.source);
      if (job.resolved) {
        // Cancelled while probing: the round runs out unobserved; the
        // settled (cancelled) result stands. Never double-settle.
        return failure ?? const MpvThumbnailFailure(reason: MpvThumbnailFailureReason.disposed);
      }
      if (failure != null) {
        return failure;
      }
      if (durationMs == null || durationMs <= 0) {
        return MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.unsupportedContent,
          detail: 'default-time resolution: the probe reported no usable '
              'duration (source: ${request.source})',
        );
      }
      final resolvedMs = _defaultTimeMs(durationMs);
      request = request.withResolvedTime(resolvedMs);
      _rekeyJob(
        job,
        cacheKeyFor(
          source: request.source,
          resolvedTimeMs: resolvedMs,
          maxWidth: request.maxWidth,
          maxHeight: request.maxHeight,
        ),
      );
    }
    return _cache.get(
      source: request.source,
      resolvedTimeMs: request.resolvedTimeMs!,
      maxWidth: request.maxWidth,
      maxHeight: request.maxHeight,
      fetchFn:
          (
            String source,
            int timeMs,
            int? maxWidth,
            int? maxHeight,
          ) => worker.fetch(
            ThumbnailRequest(
              source: source,
              // The original timeMs distinguishes the D1 engine-default face
              // (null → the mpv-native percent syntax) from an explicit
              // request (absolute seconds, D11 clamp) inside the round.
              timeMs: request.timeMs,
              resolvedTimeMs: timeMs,
              maxWidth: maxWidth,
              maxHeight: maxHeight,
              priority: request.priority,
            ),
          ),
    );
  }

  /// Re-registers a job under its resolved D3 key (the D1 default-time
  /// provisional key is replaced once the duration preread resolves). The
  /// provisional entry leaves the cancel map with the job.
  void _rekeyJob(_Job job, String newKey) {
    if (job.key == newKey) {
      return;
    }
    final byKey = _jobsByKey[job.key];
    if (byKey != null) {
      byKey.remove(job);
      if (byKey.isEmpty) {
        _jobsByKey.remove(job.key);
      }
    }
    job.key = newKey;
    (_jobsByKey[newKey] ??= <_Job>{}).add(job);
  }

  void _settle(_Job job, MpvThumbnailResult result) {
    final byKey = _jobsByKey[job.key];
    if (byKey != null) {
      byKey.remove(job);
      if (byKey.isEmpty) {
        _jobsByKey.remove(job.key);
      }
    }
    if (job.resolved) {
      return; // already cancelled/timed-out: the late result is discarded
    }
    job.resolved = true;
    job.completer.complete(result);
  }

  void _cancelJob(_Job job) {
    if (job.resolved) {
      return;
    }
    if (!job.dispatched) {
      _queue.remove(job.bandSeq);
    }
    // M1 (34-09): the cancel path bypasses `_settle`, so the key
    // registration must be removed here. A queued job never runs `_run`
    // (its completer resolves cancelled right here), so without this
    // removal the job (completer + request) stays registered in
    // `_jobsByKey` until the engine is GC'd — an unbounded leak across
    // repeated pregenerate + cancelAll cycles. Mirrors the `_settle`
    // removal exactly (same single-owner bookkeeping).
    final byKey = _jobsByKey[job.key];
    if (byKey != null) {
      byKey.remove(job);
      if (byKey.isEmpty) {
        _jobsByKey.remove(job.key);
      }
    }
    job.resolved = true;
    job.completer.complete(
      MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.cancelled,
        detail: 'cancelled by caller (key: ${job.key})',
      ),
    );
  }

  /// Lazy per-slot worker creation (D6: pool only when `maxConcurrent > 1`).
  /// A worker that is no longer referenced by a slot is dropped by the idle
  /// reclaim or [dispose].
  ThumbnailWorker? _ensureWorker(int slot) {
    final existing = _workers[slot];
    if (existing != null) {
      return existing;
    }
    final worker = _workerFactory(slot);
    _workers[slot] = worker;
    return worker;
  }

  /// The single Dart Timer of this file (S5 boundary): re-armed after each
  /// completed request; fires only when nothing is in flight (otherwise it
  /// re-arms once — opportunistic reclaim, never a correctness wait).
  void _armIdleTimer() {
    if (_disposed || _idleTimeout <= Duration.zero || _workers.isEmpty) {
      return;
    }
    _idleTimer?.cancel();
    _idleTimer = Timer(_idleTimeout, _destroyIdleWorkers);
  }

  void _destroyIdleWorkers() {
    _idleTimer = null;
    if (_active > 0) {
      _armIdleTimer();
      return;
    }
    final workers = List.of(_workers.entries);
    _workers.clear();
    for (final entry in workers) {
      unawaited(_disposeWorker(entry.key, entry.value));
    }
  }

  /// The single teardown helper every disposal path routes through
  /// (THMB-08: 单一出口). Fires [onWorkerDisposed] after the worker's
  /// teardown completes — the idle-reclaim observation point.
  Future<void> _disposeWorker(int slot, ThumbnailWorker worker) async {
    try {
      await worker.dispose();
    } on Object {
      // Best-effort worker teardown; the engine must not throw from
      // dispose even if one worker's disposal faults.
    }
    _onWorkerDisposed?.call(slot);
  }
}

/// D1 default-time resolution: ten percent of the probed duration, clamped
/// by D11 (`min(t, dur - 500ms)`), floored at zero. Shared by the engine's
/// key resolution and the worker round.
int _defaultTimeMs(int durationMs) => _clampTimeMs(durationMs ~/ 10, durationMs);

/// D11 out-of-range clamp: `t = min(t, duration - 500ms)`, floored at zero.
int _clampTimeMs(int timeMs, int durationMs) {
  if (durationMs <= 0) {
    return timeMs < 0 ? 0 : timeMs;
  }
  final bound = durationMs - 500; // the D11 epsilon
  final clamped = timeMs < bound ? timeMs : bound;
  return clamped < 0 ? 0 : clamped;
}

/// Milliseconds as the mpv `start` seconds string (e.g. 500 -> `0.500`).
String _secondsValue(int ms) => (ms / 1000).toStringAsFixed(3);

/// Real frame-fetch worker (34-04): one lazily-created resident headless
/// core per adapter (D6), running the D12 mode-A round per request and
/// classifying every negative face per D9.
///
/// @visibleForTesting: the engine's default [ThumbnailWorkerFactory] builds
/// this adapter; tests may also construct it directly to reach the
/// observation ports (pinned-option read-back, loadfile count, in-flight
/// rounds). Adding zero members to `Mpv`/`Player` keeps the api-freeze
/// reflection surface untouched.
///
/// Contract (34-DECISIONS §A + §B):
///
/// - Worker core: bare `Mpv.create(secureDefaults: true)` with the §4
///   pinned set (D2 budgets) — never a Player (X3 red line), never a
///   sub-client of a playing core. `optionNotFound` tolerance is inherited from
///   `Mpv.create` (older bundles missing an option keep the rest).
/// - Round (D12 fixed form, 34-01 S2a variant a): probe load (FILE_LOADED
///   -> track-list dims -> PLAYBACK_RESTART drain -> duration) ->
///   failure pre-classification (D9) -> fit-in-box integers (34-03 pure
///   math, never upscale) -> main loadfile carrying the per-file options
///   (`start=<t>` + `vf=scale=w=W:h=H`) -> PLAYBACK_RESTART ->
///   `screenshot-raw video rgba` (both params explicit, Pitfall 1) ->
///   stride check (S4) -> stop.
/// - The vf chain and the start position ride the loadfile **file-local
///   options argument**, not a runtime property set (measured 2026-12-13,
///   probe rows archived in .planning/tmp/): a runtime `vf` set between
///   loads (a) fires a chain-reinit PLAYBACK_RESTART of the still-loaded
///   probe file that steals the main race's restart signal, and (b) is
///   subject to the file-local option inheritance, so the replacement
///   file's chain raced the stale VO frame (360x640 unscaled measured).
///   With `vf` in the loadfile options the file's chain is born scaled —
///   7/7 deterministic across same-source/different-t, different-source/
///   different-box, clear and restore faces. This honors D12/D14's
///   invariant (the vf chain is in place before the frame is enqueued)
///   with the mpv-native mechanism.
/// - Rounds never throw: every outcome lands typed (D9). An engine-side
///   timeout releases the dispatch slot while this round keeps running
///   unobserved; a superseded round re-checks its identity after every
///   await and before issuing any further command — the screenshot and the
///   trailing `stop` included — so a timed-out round can neither corrupt
///   the next round with a late command nor memoize a probe face it raced
///   (34-09 H1: the identity is bumped by every `fetch` AND every
///   `probeDurationMs`, so both engine paths guard the same way).
/// - END_FILE(reason: stop) faces are ignored by every race — they are the
///   replace face (the previous file unloading because THIS loadfile
///   replaced it), never a genuine failure of the new load.
/// - Subscriptions are manual (`listen` + cancel in `finally`): a pending
///   `firstWhere` on the events stream completes with a [StateError] when
///   dispose closes the stream and would turn teardown into a throwing
///   path.
/// - The probe outcome (dims + duration) is memoized per source (bounded,
///   cleared wholesale on overflow): repeat rounds of one source run ONE
///   loadfile instead of two. A probe captured after the round was
///   superseded is never memoized (34-09 H1 — the face may describe the
///   other source). A stale memo after an on-disk file change is dropped
///   by the engine's (size, mtime) sensor (34-09 H3 — the D3 invalidation
///   and the memo move together).
/// - No timers/sleep/polling anywhere in the round: waits are event futures
///   on the core's event stream (S5); the engine's requestTimeout is the
///   only bound. The A7 percent-fallback is a decision-mandated single
///   fallback, not a retry loop.
@visibleForTesting
final class MpvWorkerFetchAdapter implements ThumbnailWorker {
  /// Creates an adapter for dispatch slot [slot]; the headless core is born
  /// lazily on first use (D6), loaded from [libraryPath] when given.
  MpvWorkerFetchAdapter({String? libraryPath, int slot = 0})
    : _libraryPath = libraryPath,
      _slot = slot;

  /// §4 pinned worker option set — the single shared constant
  /// `mpvPinnedWorkerOptions` (worker_options.dart; 34-09 H2 structural
  /// anti-drift: one constant instead of two hand-copied maps). The full
  /// D2-R1 `vd-lavc-threads` rationale lives on the shared constant.
  static const _workerOptions = mpvPinnedWorkerOptions;

  final String? _libraryPath;
  final int _slot;
  Mpv? _core;
  var _disposed = false;
  var _roundSeq = 0;
  var _loadfileCount = 0;
  var _inFlightRounds = 0;

  /// Probe memo per source: `(demuxW, demuxH, durationMs)` — the
  /// classification face (dims + duration) so repeat rounds of one source
  /// skip the probe load. See the class doc for the staleness edge.
  final Map<String, (int, int, int)> _probeMemo =
      <String, (int, int, int)>{};
  static const _probeMemoLimit = 32;

  /// Lazily creates the resident headless core (D6: worker cores are born
  /// on first use, never at engine construction). Bare `Mpv.create` with
  /// secureDefaults — the optionNotFound tolerance for older bundles is
  /// inherited (mpv.dart's option pack contract).
  Mpv _ensureCore() =>
      _core ??= Mpv.create(
        libraryPath: _libraryPath,
        secureDefaults: true,
        options: _workerOptions,
      );

  /// @visibleForTesting observation port (Pitfall 3): the live worker core,
  /// created on demand — the pinned-option read-back asserts against it.
  Mpv get coreForTesting => _ensureCore();

  /// @visibleForTesting: loadfile commands issued since creation — the
  /// zero-loadfile assertion port for the networkStream pre-check (T-34-02).
  int get loadfileCountForTesting => _loadfileCount;

  /// @visibleForTesting: rounds currently running on this adapter (the
  /// THMB-05 maxConcurrent smoke observation port).
  int get inFlightRoundsForTesting => _inFlightRounds;

  /// @visibleForTesting: the dispatch slot this adapter serves.
  int get slot => _slot;

  /// @visibleForTesting: an unmodifiable view of the probe memo — the H1
  /// (34-09) cross-source pollution assertions read the per-source probe
  /// faces here (the memo must only ever describe its own source).
  Map<String, (int, int, int)> get probeMemoForTesting =>
      Map.unmodifiable(_probeMemo);

  @override
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request) async {
    if (_disposed) {
      return const MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.disposed,
        detail: 'worker disposed',
      );
    }
    final round = ++_roundSeq;
    _inFlightRounds++;
    final sw = Stopwatch()..start();
    try {
      // T-34-02: the scheme pre-check rejects network-face sources BEFORE
      // any loadfile (zero loadfile — asserted via loadfileCountForTesting).
      if (_isNetworkSource(request.source)) {
        return const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.networkStream,
          detail:
              'non-file scheme rejected before load (thumbnails do not '
              'fetch network streams)',
        );
      }
      final core = _ensureCore();
      final memo = _probeMemo[request.source];
      final (int, int, int) probeData;
      if (memo != null) {
        probeData = memo;
      } else {
        final probe = await _probeFile(core, request.source);
        // H1 (34-09): superseded while probing — a newer round owns the
        // core, so this face may describe the OTHER source's file. Never
        // memoize it and never issue the main load on top of the newer
        // round's file. The engine has already settled this round
        // (cancelled/timeout); the result is discarded there.
        if (round != _roundSeq) {
          return MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.seekFailure,
            detail: 'superseded while probing (identity $round != '
                '$_roundSeq, source: ${request.source})',
          );
        }
        if (probe.failure != null) {
          return probe.failure!;
        }
        probeData = (probe.demuxW, probe.demuxH, probe.durationMs);
        _probeMemo[request.source] = probeData;
        if (_probeMemo.length > _probeMemoLimit) {
          _probeMemo.clear();
        }
      }
      final demuxW = probeData.$1;
      final demuxH = probeData.$2;
      final durationMs = probeData.$3;
      final (tw, th) = fitIntoBox(
        sourceWidth: demuxW,
        sourceHeight: demuxH,
        maxWidth: request.maxWidth,
        maxHeight: request.maxHeight,
      );
      // Start value: engine-default requests (timeMs omitted) use the D1
      // mpv-native percent syntax; explicit requests use absolute seconds
      // clamped by D11 against the probed duration. The start rides the
      // loadfile file-local options (D12: 时间点经 file-local-options 写入).
      final int keyMs;
      final String startValue;
      if (request.timeMs == null) {
        keyMs = _defaultTimeMs(durationMs);
        startValue = '10%';
      } else {
        keyMs = request.resolvedTimeMs ?? request.timeMs!;
        startValue = _secondsValue(_clampTimeMs(keyMs, durationMs));
      }
      final options = tw != demuxW || th != demuxH
          ? 'start=$startValue,vf=scale=w=$tw:h=$th'
          : 'start=$startValue';
      var node = await _mainLoad(core, request.source, options, round);
      if (node == null && request.timeMs == null && round == _roundSeq) {
        // A7 fallback: the percent start failed on this face; retry ONCE
        // with the absolute seconds the duration preread resolved (the D1
        // fallback path — a decision-mandated fallback, not a retry loop).
        node = await _mainLoad(
          core,
          request.source,
          _optionsWithStart(options, _secondsValue(_clampTimeMs(keyMs, durationMs))),
          round,
        );
      }
      if (node == null) {
        return MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.seekFailure,
          detail:
              'main load did not reach PLAYBACK_RESTART (start=$startValue, '
              'source: ${request.source})',
        );
      }
      final shot = MpvScreenshot.fromNode(node);
      if (shot == null) {
        return MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.seekFailure,
          detail:
              'screenshot-raw returned no usable node after a restart '
              '(source: ${request.source})',
        );
      }
      // S4 engine-side stride contract; the violation lands typed
      // corruptOrDrm per plan (the rejection shape S4 pins).
      if (shot.stride <= 0 || shot.stride < shot.width * 4) {
        return MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.corruptOrDrm,
          detail:
              'stride ${shot.stride} violates the positive >= w*4 contract '
              '(w=${shot.width})',
        );
      }
      return MpvThumbnailSuccess(
        screenshot: shot,
        cacheKey: cacheKeyFor(
          source: request.source,
          resolvedTimeMs: keyMs,
          maxWidth: request.maxWidth,
          maxHeight: request.maxHeight,
        ),
        elapsed: sw.elapsed,
      );
    } on Object catch (error) {
      // D9 catch-all: command-level MpvException faces are load/seek
      // family; anything else is unknown content. Never rethrow — the
      // engine API face never throws.
      return MpvThumbnailFailure(
        reason: error is MpvException
            ? MpvThumbnailFailureReason.seekFailure
            : MpvThumbnailFailureReason.corruptOrDrm,
        detail: '$error',
      );
    } finally {
      _inFlightRounds--;
    }
  }

  @override
  Future<(int?, MpvThumbnailFailure?)> probeDurationMs(String source) async {
    if (_disposed) {
      return (
        null,
        const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'worker disposed',
        ),
      );
    }
    final memo = _probeMemo[source];
    if (memo != null) {
      return (memo.$3, null);
    }
    if (_isNetworkSource(source)) {
      return (
        null,
        const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.networkStream,
          detail:
              'non-file scheme rejected before load (thumbnails do not '
              'fetch network streams)',
        ),
      );
    }
    final round = ++_roundSeq;
    try {
      final probe = await _probeFile(_ensureCore(), source);
      // H1 (34-09): superseded while probing — a newer operation owns the
      // core; the raced face (possibly the other source's) is dropped,
      // never memoized.
      if (round != _roundSeq) {
        return (
          null,
          MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.seekFailure,
            detail: 'superseded while probing (identity $round != '
                '$_roundSeq, source: $source)',
          ),
        );
      }
      if (probe.failure != null) {
        return (null, probe.failure);
      }
      _probeMemo[source] = (probe.demuxW, probe.demuxH, probe.durationMs);
      if (_probeMemo.length > _probeMemoLimit) {
        _probeMemo.clear();
      }
      return (probe.durationMs, null);
    } on Object catch (error) {
      return (
        null,
        MpvThumbnailFailure(
          reason: error is MpvException
              ? MpvThumbnailFailureReason.seekFailure
              : MpvThumbnailFailureReason.corruptOrDrm,
          detail: '$error',
        ),
      );
    }
  }

  @override
  void invalidateProbeMemo(String source) {
    _probeMemo.remove(source);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _probeMemo.clear();
    final core = _core;
    if (core == null) {
      return; // never created: nothing to tear down
    }
    // Phase 32 teardown contract (Analog C, Don't Hand-Roll): disposeAsync
    // plus the explicit coreDisposed bounded wait — the engine NEVER
    // hand-rolls its own timeout or kill logic (Pitfall 9).
    await core.disposeAsync();
    await core.coreDisposed;
  }

  /// T-34-02 pre-load reject: non-file-face sources must never reach
  /// loadfile. Local faces: bare paths (no scheme), `file:`, `av:` (the
  /// libavformat bridge the lavfi probes use), and Windows drive letters
  /// (a single letter before the colon is a drive, not a scheme).
  static bool _isNetworkSource(String source) {
    final colon = source.indexOf(':');
    if (colon <= 0) {
      return false; // no scheme: a bare local path
    }
    final head = source.substring(0, colon);
    // Not a scheme shape at all: a path that merely contains a colon.
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*$').hasMatch(head)) {
      return false;
    }
    if (head.length == 1) {
      return false; // Windows drive letter
    }
    final scheme = head.toLowerCase();
    return scheme != 'file' && scheme != 'av';
  }

  /// The probe round (D12): load with the pinned options, converge on
  /// FILE_LOADED, read the track-list face + duration, then drain the
  /// round's own PLAYBACK_RESTART. The file is NOT stopped here — the main
  /// load replaces it (the S2a-proven form: back-to-back loadfile replace,
  /// measured 2026-12-13. A stop between loads with keep-open=always
  /// retains the last VO frame and delays the new file's frame past
  /// PLAYBACK_RESTART, so a screenshot at the restart grabs the stale
  /// frame; without the stop the new frame wins at restart — the S2a
  /// per-t digest-distinctness evidence).
  ///
  /// Subscriptions are manual and cancelled in `finally`: a pending
  /// `firstWhere` on the events stream would complete with a [StateError]
  /// when dispose closes the stream and turn teardown into a throwing path.
  /// END_FILE(reason: stop) faces are ignored by the races — they are the
  /// replace face (the previous file unloading because THIS loadfile
  /// replaced it), never a genuine failure of the new load.
  Future<_ProbeOutcome> _probeFile(Mpv core, String uri) async {
    final winner = Completer<String>();
    final restarted = Completer<void>();
    EndFileEvent? endEvent;
    final subs = <StreamSubscription<MpvEventData>>[
      core.events.listen(
        (e) {
          if (e is FileLoadedEvent && !winner.isCompleted) {
            winner.complete('loaded');
          }
        },
        onDone: () {
          if (!winner.isCompleted) winner.complete('closed');
        },
        onError: (Object _) {
          if (!winner.isCompleted) winner.complete('closed');
        },
      ),
      core.events.listen(
        (e) {
          if (e is EndFileEvent &&
              e.reason != EndFileReason.stop &&
              !winner.isCompleted) {
            endEvent = e;
            winner.complete('end');
          }
        },
        onDone: () {
          if (!winner.isCompleted) winner.complete('closed');
        },
        onError: (Object _) {
          if (!winner.isCompleted) winner.complete('closed');
        },
      ),
      core.events.listen(
        (e) {
          if (e is PlaybackRestartEvent && !restarted.isCompleted) {
            restarted.complete();
          }
        },
        onDone: () {
          if (!restarted.isCompleted) restarted.complete();
        },
        onError: (Object _) {
          if (!restarted.isCompleted) restarted.complete();
        },
      ),
    ];
    try {
      _loadfileCount++;
      await core.commandAsync(['loadfile', uri, 'replace']).result;
      final which = await winner.future;
      if (which == 'end') {
        final end = endEvent!;
        // D9 on the terminal face: a demuxed-but-unplayable load (nothing
        // to play — no video and no audio track) is the noVideoTrack face
        // (measured: a subtitle-only .ass ends with NOTHING_TO_PLAY); every
        // other error face is unreadable content (corruptOrDrm).
        final reason = end.fileError == MpvError.nothingToPlay.code
            ? MpvThumbnailFailureReason.noVideoTrack
            : MpvThumbnailFailureReason.corruptOrDrm;
        return _ProbeOutcome.failed(
          MpvThumbnailFailure(
            reason: reason,
            detail:
                'probe load ended (${end.reason.name}'
                '${end.fileError != 0 ? ', fileError ${end.fileError}' : ''})',
          ),
        );
      }
      if (which == 'closed') {
        // The core was torn down under the round (dispose raced it).
        return _ProbeOutcome.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.disposed,
            detail: 'probe round raced the core teardown',
          ),
        );
      }
      // FILE_LOADED is the pre-decode discovery point (34-RESEARCH compat
      // envelope (c)): the track-list face is readable before any frame.
      final tracks =
          ((core.tryGetProperty('track-list') as List<Object?>?) ??
                  const <Object?>[])
              .whereType<Map<Object?, Object?>>()
              .toList();
      final videoTracks = tracks.where((m) => m['type'] == 'video').toList();
      final audioTracks = tracks.where((m) => m['type'] == 'audio').toList();
      if (videoTracks.isEmpty && audioTracks.isNotEmpty) {
        await restarted.future;
        return _ProbeOutcome.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.audioOnly,
            detail: 'probe: no video track, audio track present (D9)',
          ),
        );
      }
      if (videoTracks.isEmpty && audioTracks.isEmpty) {
        await restarted.future;
        return _ProbeOutcome.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.noVideoTrack,
            detail: 'probe: no video track and no audio track (D9)',
          ),
        );
      }
      final dims = videoTracks.first;
      final demuxW = _nodeInt(dims['demux-w']);
      final demuxH = _nodeInt(dims['demux-h']);
      if (demuxW <= 0 || demuxH <= 0) {
        await restarted.future;
        return _ProbeOutcome.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.unsupportedContent,
            detail: 'probe: video track without usable demux dimensions (D9)',
          ),
        );
      }
      // Drain the round's own PLAYBACK_RESTART before anything else — it
      // fires for every family that reached FILE_LOADED (measured: video,
      // audio-only, still-image faces) and a stale restart must never be
      // caught by the next round's main-load race.
      await restarted.future;
      // Duration is read AFTER the restart (T0 measured note, 34-01): the
      // FILE_LOADED face reads null/1.0 non-deterministically on synthetic
      // sources while the restart face is consistently populated; real
      // containers report true durations on both faces. Only positivity
      // matters here — the D11 clamp and the D1 default derive from it.
      final duration = core.tryGetProperty('duration');
      final durationMs = duration is num ? (duration * 1000).round() : 0;
      if (durationMs <= 0) {
        return _ProbeOutcome.failed(
          MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.unsupportedContent,
            detail: 'probe: video track reported duration $durationMs (D9)',
          ),
        );
      }
      return _ProbeOutcome.loaded(
        demuxW: demuxW,
        demuxH: demuxH,
        durationMs: durationMs,
      );
    } finally {
      for (final sub in subs) {
        await sub.cancel();
      }
    }
  }

  /// The main load round (D12 S2a variant a): loadfile replace carrying the
  /// per-file options (`start=<t>` + `vf=scale=w=W:h=H` — see the class doc
  /// for why the vf rides the options argument), converge on
  /// PLAYBACK_RESTART, take the `screenshot-raw video rgba` frame (both
  /// params explicit — Pitfall 1), then stop (release the demuxer budget —
  /// Pattern 1's trailing stop). Returns null when the load ended before
  /// playback started (the caller classifies the face).
  Future<Object?> _mainLoad(
    Mpv core,
    String uri,
    String options,
    int round,
  ) async {
    final winner = Completer<String>();
    final subs = <StreamSubscription<MpvEventData>>[
      core.events.listen(
        (e) {
          if (e is PlaybackRestartEvent && !winner.isCompleted) {
            winner.complete('restart');
          }
        },
        onDone: () {
          if (!winner.isCompleted) winner.complete('closed');
        },
        onError: (Object _) {
          if (!winner.isCompleted) winner.complete('closed');
        },
      ),
      core.events.listen(
        (e) {
          if (e is EndFileEvent &&
              e.reason != EndFileReason.stop &&
              !winner.isCompleted) {
            winner.complete('end');
          }
        },
        onDone: () {
          if (!winner.isCompleted) winner.complete('closed');
        },
        onError: (Object _) {
          if (!winner.isCompleted) winner.complete('closed');
        },
      ),
    ];
    try {
      _loadfileCount++;
      // The 4-argument loadfile (url, flags, index, options) is the 0.38+
      // signature; the repo's support matrix is libmpv 0.41/0.42
      // (client API 2.6, v0.42.0 bundle) — the options argument carries the
      // per-file start + vf face.
      await core
          .commandAsync(['loadfile', uri, 'replace', '0', options]).result;
      final which = await winner.future;
      if (which != 'restart') {
        // The load ended before playback started (bad start / demux failure
        // face), or the core was torn down under the round. No stop here:
        // the load self-terminated, and an extra stop would emit an extra
        // END_FILE face.
        return null;
      }
      // Round identity: a superseded round (the engine timeout fired and a
      // newer round started) must not issue any further command — its late
      // stop would kill the next round's playback.
      if (round != _roundSeq) {
        return null;
      }
      final node =
          await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result;
      // H1 (34-09): the stop is a further command too — the screenshot
      // await is a real window (a large node transfer), and a late stop
      // would kill the next round's playback. Re-check before issuing it.
      if (round == _roundSeq) {
        await core.commandAsync(['stop']).result;
      }
      return node;
    } finally {
      for (final sub in subs) {
        await sub.cancel();
      }
    }
  }

  /// Replaces the `start=` value inside a loadfile options string (the A7
  /// percent-fallback path swaps the percent syntax for absolute seconds).
  static String _optionsWithStart(String options, String startValue) {
    final parts = options.split(',');
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].startsWith('start=')) {
        parts[i] = 'start=$startValue';
      }
    }
    return parts.join(',');
  }

  static int _nodeInt(Object? v) => v is int ? v : (v is num ? v.round() : 0);
}

/// The probe round's outcome: either the classified failure or the track
/// face the main round needs (dims + duration). A tiny private carrier —
/// records with three nullable elements read worse at the call sites.
final class _ProbeOutcome {
  const _ProbeOutcome._(this.failure, this.demuxW, this.demuxH, this.durationMs);

  factory _ProbeOutcome.loaded({
    required int demuxW,
    required int demuxH,
    required int durationMs,
  }) => _ProbeOutcome._(null, demuxW, demuxH, durationMs);

  factory _ProbeOutcome.failed(MpvThumbnailFailure? failure) =>
      _ProbeOutcome._(failure, 0, 0, 0);

  final MpvThumbnailFailure? failure;
  final int demuxW;
  final int demuxH;
  final int durationMs;
}

/// Worker wrapper around an injected [ThumbnailFetchFn] — the forTesting
/// seam's carrier; [dispose] is a no-op (the engine fires the observation
/// hook after teardown, single accounting point for THMB-08). The default
/// [probeDurationMs] keeps pure-Dart fakes valid: the engine settles a
/// default-time request typed `disposed` instead of misrouting the probe.
final class _FnWorker implements ThumbnailWorker {
  _FnWorker(this._fetchFn);

  final ThumbnailFetchFn _fetchFn;

  @override
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request) =>
      _fetchFn(request);

  @override
  Future<(int?, MpvThumbnailFailure?)> probeDurationMs(String source) async => (
    null,
    const MpvThumbnailFailure(
      reason: MpvThumbnailFailureReason.disposed,
      detail: 'the fake worker cannot resolve the D1 default time',
    ),
  );

  @override
  void invalidateProbeMemo(String source) {
    // No memo behind the fake fetch fn — nothing to drop.
  }

  @override
  Future<void> dispose() async {}
}
