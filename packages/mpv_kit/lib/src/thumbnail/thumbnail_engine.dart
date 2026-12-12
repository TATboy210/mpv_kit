/// Playlist thumbnail engine: priority-band queue, concurrency semaphore,
/// request timeout, cancellation and the byte-budgeted LRU cache
/// (Phase 34, THMB-02/04/05; decided in 34-DECISIONS.md §A D2/D5/D6/D9).
///
/// 本文件属于纯 Dart 层（`mpv_kit`）：零 Flutter import、零 dart:io——编排面
/// 可在无 libmpv 的 ms 级单测里闭环（`test/thumbnail_cache_test.dart`）。worker
/// 的真实取帧（mode-A 回合 + headless core 生命周期）在 34-04 经
/// [ThumbnailWorkerFactory] 的正式路径接入——本文件只定接口与惰性委派点。
///
/// Freeze-invisible by the `MpvCreateLease` precedent (33-DECISIONS §A D1):
/// [ThumbnailEngine] is exported by the package barrel, but it adds zero
/// members to `Mpv` or `Player` — the api-freeze reflection test only
/// reflects those two classes, so a new class stays invisible to the frozen
/// assertions (never add these types to its `_baseline` keys).
///
/// Contract (34-DECISIONS.md §A + RESEARCH 纪律):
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
///   per item (`逐条隔离 try→Failure`).
/// - A request whose time point is omitted (`timeMs: null`) is legal API
///   shape (D1 percent-10 default), but the resolution needs the worker's
///   duration preread: until 34-04 wires it, such requests resolve typed to
///   [MpvThumbnailFailureReason.disposed] with an explanatory detail.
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
///   wakeups are synchronous, and no retry/sleep/polling exists anywhere.
/// - Timing-out or cancelled rounds release their dispatch slot immediately;
///   the underlying worker round keeps running (a worker cannot be force-
///   killed) and a late success still lands in the cache — it is a valid
///   frame for that key, and progress accounting never counts it twice.
library;

import 'dart:async';
import 'dart:collection';

import 'package:meta/meta.dart';

import 'thumbnail_cache.dart';
import 'thumbnail_models.dart';

/// The real frame-fetch function a worker provides; 34-04 fills
/// `MpvWorkerFetchAdapter` behind this interface. The pure-Dart tests inject
/// hand-written fakes (no mock packages — 里程碑裁定 T-34-SC).
typedef ThumbnailFetchFn =
    Future<MpvThumbnailResult> Function(ThumbnailRequest request);

/// Lazy worker interface (D6 worker-host): the real resident headless core
/// lands in 34-04. The engine creates workers on first use per dispatch slot
/// and destroys them on idle ([ThumbnailEngine.dispose] disposes eagerly).
abstract interface class ThumbnailWorker {
  /// Runs one fetch round for [request] (the resolved time point is set).
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request);

  /// Tears the worker down (real core disposal in 34-04 uses the Phase 32
  /// `disposeAsync` + `coreDisposed` bounded-wait contract).
  Future<void> dispose();
}

/// Creates the worker for dispatch [slot]; null disables real fetching (all
/// requests then resolve typed [MpvThumbnailFailureReason.disposed]).
typedef ThumbnailWorkerFactory = ThumbnailWorker Function(int slot);

/// One queued or in-flight fetch round. All accounting for the job — queue
/// membership, key registration, resolve-once — flows through the engine's
/// single structures; the job itself only carries identity and state.
final class _Job {
  _Job({required this.bandSeq, required this.request, required this.key});

  final (int, int) bandSeq;
  final ThumbnailRequest request;
  final String key;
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
  /// Creates an engine. [libraryPath] and [workerFactory] are the 34-04
  /// wiring points; until a factory is provided, every request resolves
  /// typed [MpvThumbnailFailureReason.disposed] ("no worker wired").
  ///
  /// [maxConcurrent] defaults to 1 (X5 裁定：并发默认 1 天然串行；提并发必须
  /// 附 Windows 真机数值). [cacheMaxBytes] defaults to the D2 budget
  /// (67108864 = 64 MiB). [requestTimeout] bounds one fetch round; the
  /// [idleTimeout] timer reclaims idle workers (`Duration.zero` = disabled,
  /// D6), and it never participates in a correctness wait (S5).
  ThumbnailEngine({
    String? libraryPath,
    int maxConcurrent = 1,
    int cacheMaxBytes = 67108864,
    Duration requestTimeout = const Duration(seconds: 30),
    Duration idleTimeout = const Duration(seconds: 30),
    ThumbnailWorkerFactory? workerFactory,
  }) : _libraryPath = libraryPath,
       _maxConcurrent = maxConcurrent < 1 ? 1 : maxConcurrent,
       _requestTimeout = requestTimeout,
       _idleTimeout = idleTimeout,
       _workerFactory = workerFactory {
    _cache = ThumbnailCache(maxBytes: cacheMaxBytes);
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
  }) : this(
         maxConcurrent: maxConcurrent,
         cacheMaxBytes: cacheMaxBytes,
         requestTimeout: requestTimeout,
         idleTimeout: idleTimeout,
         workerFactory: (slot) => _FnWorker(fetchFn, slot, onWorkerDisposed),
       );

  // 34-04 wiring point: the worker factory will hand this to the headless
  // core loader. Unread until then, by design.
  // ignore: unused_field
  final String? _libraryPath;
  final int _maxConcurrent;
  final Duration _requestTimeout;
  final Duration _idleTimeout;
  final ThumbnailWorkerFactory? _workerFactory;

  late final ThumbnailCache _cache;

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

  /// Cache evictions passthrough (LRU 逐出键广播，供便捷层 provider evict
  /// 联动 — RESEARCH Pitfall 11).
  Stream<String> get evictions => _cache.evictions;

  /// Fetches one thumbnail. Never throws media/lifecycle errors: everything
  /// lands as a typed [MpvThumbnailResult].
  ///
  /// Parameter-shape problems throw [ArgumentError] (construction-time
  /// validation, `fitIntoBox` precedent); a well-formed request that cannot
  /// be served (no time point for the D1 default, no worker wired, disposed
  /// engine) resolves typed [MpvThumbnailFailureReason.disposed].
  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) {
    _validateArgs(source: source, timeMs: timeMs, maxWidth: maxWidth, maxHeight: maxHeight);
    if (timeMs == null) {
      return Future<MpvThumbnailResult>.value(
        MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail:
              'no time point: the D1 percent-10 default needs the worker '
              'duration preread (wired in 34-04); pass timeMs — the compat '
              'facade default is 1000 (D10/D11)',
        ),
      );
    }
    if (_disposed) {
      return Future<MpvThumbnailResult>.value(
        const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'engine disposed',
        ),
      );
    }
    final key = cacheKeyFor(
      source: source,
      resolvedTimeMs: timeMs,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
    // Fast path: sync LRU hit check (with invalidation) — no queue round.
    final hit = _cache.peek(key);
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
      } on Object catch (error) {
        // 逐条隔离 try→Failure：malformed items land typed (D9), the batch
        // never breaks (RESEARCH Pitfall 7).
        result = MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: error.toString(),
        );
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
  /// disposes every live worker (real core disposal is the Phase 32
  /// `disposeAsync` + `coreDisposed` contract in 34-04). Further calls are
  /// no-ops.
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
    final workers = List.of(_workers.values);
    _workers.clear();
    for (final worker in workers) {
      try {
        await worker.dispose();
      } on Object {
        // Best-effort worker teardown; the engine must not throw from
        // dispose even if one worker's disposal faults.
      }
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
        result = await _cache
            .get(
              source: job.request.source,
              resolvedTimeMs: job.request.resolvedTimeMs!,
              maxWidth: job.request.maxWidth,
              maxHeight: job.request.maxHeight,
              fetchFn: (source, timeMs, maxWidth, maxHeight) => worker.fetch(
                ThumbnailRequest(
                  source: source,
                  resolvedTimeMs: timeMs,
                  maxWidth: maxWidth,
                  maxHeight: maxHeight,
                  priority: job.request.priority,
                ),
              ),
            )
            .timeout(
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
    final factory = _workerFactory;
    if (factory == null) {
      return null;
    }
    final worker = factory(slot);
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
    final workers = List.of(_workers.values);
    _workers.clear();
    for (final worker in workers) {
      unawaited(worker.dispose());
    }
  }
}

/// Worker wrapper around an injected [ThumbnailFetchFn] — the forTesting
/// seam's carrier; [dispose] fires the injected observation hook so tests
/// watch the worker lifecycle without any real core (real disposal in 34-04).
final class _FnWorker implements ThumbnailWorker {
  _FnWorker(this._fetchFn, this._slot, this._onDisposed);

  final ThumbnailFetchFn _fetchFn;
  final int _slot;
  final void Function(int slot)? _onDisposed;

  @override
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request) =>
      _fetchFn(request);

  @override
  Future<void> dispose() async {
    _onDisposed?.call(_slot);
  }
}
