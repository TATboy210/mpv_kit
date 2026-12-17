/// Compat facade for the P0 thumbnail envelope (Phase 34, THMB-01/02;
/// decided in 34-DECISIONS.md §A D10/D11, D2/D3/D9 by reference).
///
/// 本文件属于纯 Dart 层（`mpv_kit`）+ dart:io：零 Flutter import——与
/// `thumbnail_cache.dart` 是 thumbnail 目录仅有的两个 dart:io import 点
/// （临时文件中继需要 Directory.systemTemp）。api_freeze 不可见
/// （`MpvCreateLease` 先例，33-DECISIONS §A D1）：[MpvThumbnailCompat] 由
/// 包 barrel 导出但对 `Mpv`/`Player` 反射面零成员添加——绝不加入
/// api-freeze 测试的 `_baseline` 键。
///
/// D10 signature (the mechanical-replacement landing point for
/// flutter_video_thumbnail_plus; steering P0 acceptance bar 2026-12-13):
///
/// ```dart
/// Future<Uint8List?> thumbnailData({
///   required String video,
///   int? maxWidth,
///   int? maxHeight,
///   int timeMs = 1000,       // black-first-frame avoidance, verbatim
///   int quality = 85,        // direct to the mpv quality option
///   ThumbnailFormat format = ThumbnailFormat.jpeg,
/// })
/// ```
///
/// Semantics (D10 verbatim): the returned future **never throws** — every
/// failure lands as `null`, with the typed D9 reason kept observable on the
/// `@visibleForTesting` [MpvThumbnailCompat.lastFailure] port (a null return
/// never swallows its diagnosis).
///
/// Wiring ("门面经 engine 真实取帧——门面不直连 mpv"): the facade holds
/// [ThumbnailEngine] instances and its `thumbnailData` is a pure conversion
/// face over `engine.fetch`. The frame acquisition itself is the 34-04
/// mode-A pipeline: the facade's own engines are wired through the engine's
/// public `workerFactory` seam with [_CompatRelayWorker] — a worker running
/// the D12 round (probe -> fit-in-box -> loadfile with `start` + `vf=scale`
/// file-local options -> PLAYBACK_RESTART -> screenshot exit -> stop) whose
/// exit is `screenshot-to-file` instead of `screenshot-raw`, so the JPEG/
/// PNG/WebP encoding is done by the bundled mpv (image_writer's built-in
/// libjpeg — `video/image_writer.c:35`), and the Dart side only does temp
/// file IO + hand-written byte validation. Zero new dependencies (T-34-SC:
/// no crypto/image package — the magic checks are literal byte constants).
///
/// Encoding identity: the facade lazily creates **one owned engine per
/// `(format, quality)` pair** (D2 default engine budgets; D6 lazy cores —
/// zero-side-effect construction). The D3 cache key is frame identity
/// (`source|t|box` — frozen ruling, no encoding inputs), so keeping one
/// engine per encoding makes a `quality`/`format` change a genuinely fresh
/// encode instead of a stale cache hit. An **injected** engine (test seam)
/// serves every encoding through its own workers — the facade validates the
/// relay bytes against the success's format marker, so the injection seam is
/// marker-driven; the D3 frame-identity staleness edge for encoding variants
/// applies there (documented on the constructor).
///
/// Ownership rules (Anime4k store convention): the facade disposes only the
/// engines it created; an injected engine is the caller's property and is
/// left untouched by [MpvThumbnailCompat.dispose].
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:meta/meta.dart';

import '../core/errors.dart';
import '../core/events.dart';
import '../core/mpv.dart';
import '../player/models.dart';
import 'thumbnail_cache.dart' show cacheKeyFor;
import 'thumbnail_engine.dart';
import 'thumbnail_models.dart';
import 'worker_options.dart' show mpvPinnedWorkerOptions;

/// Screenshot-to-file output format（后缀即格式选择——`screenshot-to-file`
/// 的扩展名覆盖 `screenshot-format`，`screenshot.c:488-492` 逐字：`int
/// format = image_writer_format_from_ext(mp_get_ext(bstr0(filename)));`）。
///
/// - [jpeg] → `.jpg`，质量直达 `--screenshot-jpeg-quality`（bundle 内建
///   libjpeg，`image_writer.c:35,86-103`）。
/// - [png] → `.png`，无质量参数（`--screenshot-png-compression` 是压缩率
///   语义，不是质量——门面按计划跳过）。
/// - [webp] → `.webp`，质量直达 `--screenshot-webp-quality`
///   （`image_writer.c:93`）。
enum ThumbnailFormat { jpeg, png, webp }

/// D10 兼容门面：下游 `FlutterVideoThumbnailPlus.thumbnailData` 的机械替换
/// 落点（P0 验收栏；实例持有引擎，禁 static 单例——2026-12-04 裁定）。
///
/// See the library doc for the full wiring/ownership contract.
final class MpvThumbnailCompat {
  /// Creates the facade. [engine] is the test injection seam: when given,
  /// every call flows through it and `dispose` will NOT dispose it (caller
  /// ownership). When omitted, owned engines are lazily created per
  /// `(format, quality)` on first use (D2 default budgets, D6 lazy cores)
  /// and are disposed by [dispose].
  MpvThumbnailCompat({ThumbnailEngine? engine}) : _injectedEngine = engine;

  final ThumbnailEngine? _injectedEngine;
  final Map<String, ThumbnailEngine> _ownedEngines = <String, ThumbnailEngine>{};
  bool _disposed = false;
  MpvThumbnailFailure? _lastFailure;

  /// The typed D9 failure behind the most recent `null` return (diagnostic
    /// port, `@visibleForTesting`): null after a success, a populated
  /// [MpvThumbnailFailure] after any null — a null return never swallows its
  /// diagnosis（null 不吞诊断）.
  @visibleForTesting
  MpvThumbnailFailure? get lastFailure => _lastFailure;

  /// @visibleForTesting observation port (Pitfall 3, adapter
  /// `coreForTesting` precedent): a throwaway relay worker's live core,
  /// born with the pinned option set — the compat-side pinned-option
  /// read-back asserts against it (34-09 H2: the D2-R1 pin must hold on the
  /// relay face, not only on the adapter). The caller owns the returned
  /// core and tears it down via the Phase 32 dispose contract.
  @visibleForTesting
  Mpv relayWorkerCoreForTesting() =>
      _CompatRelayWorker(format: ThumbnailFormat.jpeg, quality: 85)
          .coreForTesting;

  /// D10 envelope call（签名逐字 = flutter_video_thumbnail_plus 的下游调用
  /// 面；失败全出口 null，永不抛）.
  ///
  /// - [video] — media path/URI; relayed verbatim to `engine.fetch`.
  /// - [maxWidth]/[maxHeight] — fit-in-box longest-edge constraints (null =
  ///   unconstrained); the engine's fit math never upscales (parity (e)).
  /// - [timeMs] — explicit time point, default 1000 ms (D10; D11 clamping
  ///   is absorbed engine-side — app 零越界分支).
  /// - [quality] — direct to `--screenshot-jpeg-quality` /
  ///   `--screenshot-webp-quality` ([ThumbnailFormat.png] has no quality
  ///   parameter — skipped per plan).
  /// - [format] — picks the relay file suffix, which picks the mpv encoder
  ///   (screenshot.c ext override).
  Future<Uint8List?> thumbnailData({
    required String video,
    int? maxWidth,
    int? maxHeight,
    int timeMs = 1000,
    int quality = 85,
    ThumbnailFormat format = ThumbnailFormat.jpeg,
  }) async {
    MpvThumbnailFailure? failure;
    Uint8List? bytes;
    try {
      if (_disposed) {
        failure = const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'compat facade disposed',
        );
      } else {
        // No facade-level timeout: the engine's requestTimeout is the only
        // bound (S5 — the engine never hands off a second timer face).
        final result = await _engineFor(format, quality).fetch(
          source: video,
          timeMs: timeMs,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        );
        switch (result) {
          case final MpvThumbnailSuccess s:
            (bytes, failure) = _validateRelayBytes(
              s.screenshot,
              maxWidth: maxWidth,
              maxHeight: maxHeight,
            );
          case final MpvThumbnailFailure f:
            failure = f;
        }
      }
    } on Object catch (error) {
      // The never-throw net (D10): parameter-shape ArgumentErrors from the
      // engine's construction-time validation, engine dispatch faults, any
      // IO face — all convert to null with a diagnostic reason.
      failure = MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.corruptOrDrm,
        detail: 'compat facade never-throw conversion: $error',
      );
    }
    _lastFailure = failure;
    return bytes;
  }

  /// Idempotent teardown (幂等闸首行照 video_controller 惯例): disposes the
  /// owned engines (each via the engine's Phase 32 contract teardown). An
  /// injected engine is caller-owned and deliberately untouched. Further
  /// calls are no-ops; calls to [thumbnailData] after dispose land null
  /// (typed `disposed` on [lastFailure]).
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    final engines = List.of(_ownedEngines.values);
    _ownedEngines.clear();
    for (final engine in engines) {
      await engine.dispose();
    }
  }

  /// The engine serving `(format, quality)`: the injected engine when given
  /// (marker-driven validation — see the library doc's staleness note),
  /// otherwise a lazily-created owned engine whose workers carry the fixed
  /// encoding identity (D2 default budgets).
  ThumbnailEngine _engineFor(ThumbnailFormat format, int quality) {
    final injected = _injectedEngine;
    if (injected != null) {
      return injected;
    }
    return _ownedEngines.putIfAbsent('${format.name}:$quality', () {
      return ThumbnailEngine(
        workerFactory: (_) => _CompatRelayWorker(
          format: format,
          quality: quality,
        ),
      );
    });
  }

  /// Relay-byte validation (D10 语义等同：失败 → null + 诊断): magic check
  /// per the success's format marker + the minimal SOF scan asserting the
  /// encoded jpeg fits the requested box（FF D8/FF D9 + 最小 SOF 尺寸扫描
  /// ≤ 包络盒——手写字节常量，零图像依赖）.
  (Uint8List?, MpvThumbnailFailure?) _validateRelayBytes(
    MpvScreenshot shot, {
    required int? maxWidth,
    required int? maxHeight,
  }) {
    final bytes = shot.data;
    final marker = shot.format;
    if (!_magicMatches(bytes, marker)) {
      return (
        null,
        MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.corruptOrDrm,
          detail:
              'relay bytes failed the "$marker" magic check '
              '(${bytes.length} bytes)',
        ),
      );
    }
    if (marker == 'jpeg' && (maxWidth != null || maxHeight != null)) {
      final dims = _sofDims(bytes);
      if (dims == null) {
        return (
          null,
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.corruptOrDrm,
            detail: 'relay jpeg carries no SOF frame header',
          ),
        );
      }
      if (maxWidth != null && dims.$1 > maxWidth) {
        return (
          null,
          MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.corruptOrDrm,
            detail: 'relay SOF width ${dims.$1} exceeds box $maxWidth',
          ),
        );
      }
      if (maxHeight != null && dims.$2 > maxHeight) {
        return (
          null,
          MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.corruptOrDrm,
            detail: 'relay SOF height ${dims.$2} exceeds box $maxHeight',
          ),
        );
      }
    }
    return (Uint8List.fromList(bytes), null);
  }
}

/// Hand-written magic check for the relay bytes (T-34-SC: no crypto/image
/// package). JPEG: SOI head + EOI tail; PNG: the 8-byte signature;
/// WebP: `RIFF` + `WEBP` at offset 8. An unknown marker fails closed —
/// only compat-relay successes (which carry their format marker) pass.
bool _magicMatches(List<int> bytes, String marker) {
  switch (marker) {
    case 'jpeg':
      // SOI head + EOI tail (the smallest legal JPEG is a few bytes).
      if (bytes.length < 4) {
        return false;
      }
      return bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[bytes.length - 2] == 0xFF &&
          bytes[bytes.length - 1] == 0xD9;
    case 'png':
      // The fixed 8-byte signature.
      if (bytes.length < 8) {
        return false;
      }
      return bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0D &&
          bytes[5] == 0x0A &&
          bytes[6] == 0x1A &&
          bytes[7] == 0x0A;
    case 'webp':
      // `RIFF` + `WEBP` at offset 8 (12-byte floor covers both).
      if (bytes.length < 12) {
        return false;
      }
      return bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50;
    default:
      return false;
  }
}

/// Minimal JPEG SOF scan: `(width, height)` of the first SOF0/1/2 frame
/// header before SOS, or null when the stream carries none. Marker walk by
/// segment length — hand-written, zero dependencies.
(int, int)? _sofDims(List<int> jpeg) {
  var i = 2; // past SOI
  while (i + 8 < jpeg.length) {
    if (jpeg[i] != 0xFF) {
      return null;
    }
    final marker = jpeg[i + 1];
    if (marker == 0xFF ||
        marker == 0x00 ||
        marker == 0x01 ||
        (marker >= 0xD0 && marker <= 0xD9)) {
      i += 2; // standalone markers carry no length
      continue;
    }
    if (i + 4 > jpeg.length) {
      return null;
    }
    final len = (jpeg[i + 2] << 8) | jpeg[i + 3];
    if (marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC) {
      if (i + 9 > jpeg.length) {
        return null;
      }
      final h = (jpeg[i + 5] << 8) | jpeg[i + 6];
      final w = (jpeg[i + 7] << 8) | jpeg[i + 8];
      return (w, h);
    }
    i += 2 + len;
  }
  return null;
}

/// The compat relay worker: the 34-04 mode-A pipeline with the exit swapped
/// to `screenshot-to-file` + byte relay. Implements the frozen
/// [ThumbnailWorker] interface, so the engine keeps owning the queue,
/// semaphore, timeout, cancellation and D3 cache; the worker owns one
/// lazily-created resident headless core per slot (D6).
///
/// The round is the `MpvWorkerFetchAdapter` form, re-derived for the encoded
/// exit (34-04's measured contract preserved verbatim):
///
/// - probe load -> FILE_LOADED track-list dims -> PLAYBACK_RESTART drain ->
///   duration read AFTER the restart (T0 measured basis) -> probe memo per
///   source (repeat rounds run ONE loadfile instead of two);
/// - D9 pre-classification on the probe faces;
/// - `fitIntoBox` integers (never upscale) + the D11 clamp
///   `min(t, dur - 500ms)` (the facade always sends explicit times — the D1
///   percent face is unreachable here);
/// - main loadfile carrying `start=<sec>` + `vf=scale=w=W:h=H` as **file-local
///   options** (the 34-04 measured basis: a runtime vf set between loads
///   races the stale VO frame; the options face is 7/7 deterministic);
/// - manual event subscriptions (listen + cancel in `finally`), END_FILE
///   (reason: stop) faces ignored (the replace face), round-identity
///   re-checks after every await and before every further command (the
///   relay stop included — H1, 34-09); a probe captured after the round
///   was superseded is dropped, never memoized;
/// - quality option write (runtime-writable per A8/S11) -> `screenshot-to-file`
///   into `Directory.systemTemp` under the `mpv_kit_thumb_` prefix -> read
///   bytes -> hand-written magic + SOF dims validation -> trailing stop;
///   the temp file is deleted in `finally` — the five exits (success, write
///   failure, read failure, engine-side timeout/cancel, dispose) leave zero
///   residue (S11 断言本体，比 shader_store 的 on-Object 清扫更严);
/// - rounds never throw: every outcome lands typed (D9).
final class _CompatRelayWorker implements ThumbnailWorker {
  /// Creates a relay worker carrying the fixed encoding identity
  /// ([format], [quality]); the headless core is born lazily on first use
  /// (D6), loaded from [libraryPath] when given. The engine's dispatch slot
  /// index is intentionally not carried — the compat face adds no observation
  /// seam beyond the facade's own port.
  _CompatRelayWorker({
    required ThumbnailFormat format,
    required int quality,
    String? libraryPath,
  }) : _format = format,
       _quality = quality,
       _libraryPath = libraryPath;

  /// §4 pinned worker option set — the single shared constant
  /// `mpvPinnedWorkerOptions` (worker_options.dart), byte-identical with the
  /// real adapter's set (X3: never a Player, never a createClient
  /// sub-client). 34-09 H2: the pre-fix hand-copied map here lacked
  /// `vd-lavc-threads` — the D2-R1 decoder-thread pin landed only on
  /// `MpvWorkerFetchAdapter` (34-08), leaving the compat P0 relay face at
  /// mpv's auto (16-core 4K row ≈ +711–745 MB). The shared constant is the
  /// structural fix: one source, both workers, no drift.
  static const _workerOptions = mpvPinnedWorkerOptions;

  static int _tempSeq = 0;

  final ThumbnailFormat _format;
  final int _quality;
  final String? _libraryPath;
  Mpv? _core;
  var _disposed = false;
  var _roundSeq = 0;

  /// Probe memo per source: `(demuxW, demuxH, durationMs)` — same shape and
  /// bound as the real adapter (repeat rounds of one source run ONE loadfile).
  final Map<String, (int, int, int)> _probeMemo = <String, (int, int, int)>{};
  static const _probeMemoLimit = 32;

  @override
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request) async {
    if (_disposed) {
      return const MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.disposed,
        detail: 'relay worker disposed',
      );
    }
    final round = ++_roundSeq;
    final sw = Stopwatch()..start();
    try {
      // T-34-02: the scheme pre-check rejects network-face sources BEFORE
      // any loadfile (same classification as the real adapter).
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
        // H1 (34-09): superseded while probing — same guard as the real
        // adapter. The raced face (possibly the other source's) is dropped,
        // never memoized, and the main load never lands on top of the
        // newer round's file. The engine has settled this round already;
        // the result is discarded there.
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
      // The compat face always sends explicit times (D10 default 1000);
      // the D11 clamp absorbs out-of-range values against the probed
      // duration (app 零越界分支).
      final keyMs = request.resolvedTimeMs ?? request.timeMs!;
      final startValue =
          _secondsValue(_clampTimeMs(keyMs, durationMs));
      final options = tw != demuxW || th != demuxH
          ? 'start=$startValue,vf=scale=w=$tw:h=$th'
          : 'start=$startValue';
      final outcome = await _mainLoadAndRelay(core, request.source, options,
          round, tw, th, keyMs, request.maxWidth, request.maxHeight, sw);
      if (outcome != null) {
        return outcome;
      }
      return MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.seekFailure,
        detail:
            'main load did not reach PLAYBACK_RESTART (start=$startValue, '
            'source: ${request.source})',
      );
    } on Object catch (error) {
      // D9 catch-all: command-level MpvException faces are load/seek
      // family; anything else is unknown content. Never rethrow.
      return MpvThumbnailFailure(
        reason: error is MpvException
            ? MpvThumbnailFailureReason.seekFailure
            : MpvThumbnailFailureReason.corruptOrDrm,
        detail: '$error',
      );
    }
  }

  @override
  Future<(int?, MpvThumbnailFailure?)> probeDurationMs(String source) async {
    // Unreachable through the facade: `thumbnailData` always sends an
    // explicit timeMs (D10 default 1000), and the engine only probes for
    // the D1 default-time face. Kept typed like the _FnWorker precedent so
    // a direct caller cannot misroute a media error.
    return (
      null,
      const MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.disposed,
        detail: 'the compat relay face carries no D1 default-time probe',
      ),
    );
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
    // Phase 32 teardown contract: disposeAsync plus the explicit coreDisposed
    // bounded wait — never hand-rolled timeout or kill logic.
    await core.disposeAsync();
    await core.coreDisposed;
  }

  /// Lazily creates the resident headless core (D6) — bare `Mpv.create` with
  /// secureDefaults and the §4 pinned set.
  Mpv _ensureCore() =>
      _core ??= Mpv.create(
        libraryPath: _libraryPath,
        secureDefaults: true,
        options: _workerOptions,
      );

  /// @visibleForTesting observation port (Pitfall 3): the live worker core,
  /// created on demand — the pinned-option read-back asserts against it
  /// (34-09 H2; the adapter's `coreForTesting` shape).
  Mpv get coreForTesting => _ensureCore();

  /// The main load + relay round (D12 S2a variant a with the encoded exit):
  /// loadfile replace carrying the per-file options, converge on
  /// PLAYBACK_RESTART, round-identity guard, quality option write,
  /// `screenshot-to-file` relay with the five-exit finally delete, trailing
  /// stop. Returns null when the load ended before playback started or the
  /// round was superseded (the caller classifies the face; a superseded
  /// round's result is discarded engine-side anyway).
  Future<MpvThumbnailResult?> _mainLoadAndRelay(
    Mpv core,
    String uri,
    String options,
    int round,
    int tw,
    int th,
    int keyMs,
    int? maxWidth,
    int? maxHeight,
    Stopwatch sw,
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
      // The 4-argument loadfile (url, flags, index, options) is the 0.38+
      // signature (repo matrix: libmpv 0.41/0.42) — the options argument
      // carries the per-file start + vf face.
      await core
          .commandAsync(['loadfile', uri, 'replace', '0', options]).result;
      final which = await winner.future;
      if (which != 'restart') {
        // The load ended before playback started (bad start / demux failure
        // face), or the core was torn down under the round. No stop here —
        // the load self-terminated, and an extra stop would emit an extra
        // END_FILE face.
        return null;
      }
      // Round identity: a superseded (timed-out) round must not issue any
      // further command — its late stop would kill the next round's playback.
      if (round != _roundSeq) {
        return null;
      }
      _applyQualityOption(core);
      final tempFile = _nextTempFile();
      try {
        // The relay: mpv encodes the held frame with its built-in writer
        // (the suffix picked the format) and writes it to the temp file.
        await core
            .commandAsync(['screenshot-to-file', tempFile.path, 'video'])
            .result;
        final bytes = await tempFile.readAsBytes();
        // Hand-written byte validation before anything is published: magic
        // per format, and for jpeg the SOF dims must match the fit box.
        if (!_magicMatches(bytes, _format.name)) {
          return MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.corruptOrDrm,
            detail:
                'relay bytes failed the "$_format.name" magic check '
                '(${bytes.length} bytes)',
          );
        }
        if (_format == ThumbnailFormat.jpeg) {
          final dims = _sofDims(bytes);
          if (dims == null || dims.$1 != tw || dims.$2 != th) {
            final got = dims == null ? '<none>' : '${dims.$1}x${dims.$2}';
            return MpvThumbnailFailure(
              reason: MpvThumbnailFailureReason.corruptOrDrm,
              detail: 'relay SOF dims $got != fit box ${tw}x$th',
            );
          }
        }
        // Round identity: the trailing stop is a further command too (H1,
        // 34-09) — the readAsBytes window is real disk IO, and a late stop
        // would kill the next round's playback. Re-check before issuing it.
        if (round == _roundSeq) {
          await core.commandAsync(['stop']).result;
        }
        return MpvThumbnailSuccess(
          screenshot: MpvScreenshot(
            width: tw,
            height: th,
            stride: tw * 4,
            format: _format.name,
            data: bytes,
          ),
          cacheKey: cacheKeyFor(
            source: uri,
            resolvedTimeMs: keyMs,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          elapsed: sw.elapsed,
        );
      } finally {
        // Five-exit delete (S11 断言本体): success, write failure, read
        // failure, engine-side timeout/cancel (this round keeps running
        // unobserved and still cleans), dispose — zero residue.
        await _deleteQuietly(tempFile);
      }
    } finally {
      for (final sub in subs) {
        await sub.cancel();
      }
    }
  }

  /// Quality direct to the mpv option (runtime-writable per A8/S11):
  /// jpeg → `screenshot-jpeg-quality`, webp → `screenshot-webp-quality`,
  /// png skipped (compression is a different semantic — plan 逐字). A
  /// rejecting option write lands typed through the round's catch-all.
  void _applyQualityOption(Mpv core) {
    switch (_format) {
      case ThumbnailFormat.jpeg:
        core.setOptionString('screenshot-jpeg-quality', '$_quality');
      case ThumbnailFormat.png:
        break;
      case ThumbnailFormat.webp:
        core.setOptionString('screenshot-webp-quality', '$_quality');
    }
  }

  /// Per-request unique temp file under the `mpv_kit_thumb_` audit prefix
  /// (shader_store's `$pid.${_tempSeq++}` convention); the suffix picks the
  /// mpv encoder (screenshot.c ext override).
  File _nextTempFile() {
    final ext = switch (_format) {
      ThumbnailFormat.jpeg => 'jpg',
      ThumbnailFormat.png => 'png',
      ThumbnailFormat.webp => 'webp',
    };
    return File('${Directory.systemTemp.path}'
        '${Platform.pathSeparator}mpv_kit_thumb_$pid.${_tempSeq++}.$ext');
  }

  /// Best-effort cleanup during error recovery (shader_store :350-358
  /// precedent verbatim).
  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Best-effort cleanup during error recovery.
    }
  }

  /// T-34-02 pre-load reject classification (same as the real adapter):
  /// local faces are bare paths, `file:`, `av:` (the libavformat bridge the
  /// lavfi probes use) and Windows drive letters; everything else is a
  /// network scheme.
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
  /// load replaces it (the S2a-proven form; a stop between loads with
  /// keep-open=always retains the last VO frame and delays the new file's
  /// frame past PLAYBACK_RESTART). Duration is read AFTER the restart (T0
  /// measured note); real containers report true durations on both faces.
  Future<_RelayProbe> _probeFile(Mpv core, String uri) async {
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
      await core.commandAsync(['loadfile', uri, 'replace']).result;
      final which = await winner.future;
      if (which == 'end') {
        final end = endEvent!;
        final reason = end.fileError == MpvError.nothingToPlay.code
            ? MpvThumbnailFailureReason.noVideoTrack
            : MpvThumbnailFailureReason.corruptOrDrm;
        return _RelayProbe.failed(
          MpvThumbnailFailure(
            reason: reason,
            detail:
                'probe load ended (${end.reason.name}'
                '${end.fileError != 0 ? ', fileError ${end.fileError}' : ''})',
          ),
        );
      }
      if (which == 'closed') {
        return _RelayProbe.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.disposed,
            detail: 'probe round raced the core teardown',
          ),
        );
      }
      final tracks =
          ((core.tryGetProperty('track-list') as List<Object?>?) ??
                  const <Object?>[])
              .whereType<Map<Object?, Object?>>()
              .toList();
      final videoTracks = tracks.where((m) => m['type'] == 'video').toList();
      final audioTracks = tracks.where((m) => m['type'] == 'audio').toList();
      if (videoTracks.isEmpty && audioTracks.isNotEmpty) {
        await restarted.future;
        return _RelayProbe.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.audioOnly,
            detail: 'probe: no video track, audio track present (D9)',
          ),
        );
      }
      if (videoTracks.isEmpty && audioTracks.isEmpty) {
        await restarted.future;
        return _RelayProbe.failed(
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
        return _RelayProbe.failed(
          const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.unsupportedContent,
            detail:
                'probe: video track without usable demux dimensions (D9)',
          ),
        );
      }
      await restarted.future;
      final duration = core.tryGetProperty('duration');
      final durationMs = duration is num ? (duration * 1000).round() : 0;
      if (durationMs <= 0) {
        return _RelayProbe.failed(
          MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.unsupportedContent,
            detail: 'probe: video track reported duration $durationMs (D9)',
          ),
        );
      }
      return _RelayProbe.loaded(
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

  static int _nodeInt(Object? v) => v is int ? v : (v is num ? v.round() : 0);
}

/// The relay probe round's outcome (same shape as the real adapter's
/// `_ProbeOutcome`): either the classified failure or the track face the
/// main load needs (dims + duration).
final class _RelayProbe {
  const _RelayProbe._(this.failure, this.demuxW, this.demuxH, this.durationMs);

  factory _RelayProbe.loaded({
    required int demuxW,
    required int demuxH,
    required int durationMs,
  }) => _RelayProbe._(null, demuxW, demuxH, durationMs);

  factory _RelayProbe.failed(MpvThumbnailFailure? failure) =>
      _RelayProbe._(failure, 0, 0, 0);

  final MpvThumbnailFailure? failure;
  final int demuxW;
  final int demuxH;
  final int durationMs;
}

/// D11 out-of-range clamp: `t = min(t, duration - 500ms)`, floored at zero
/// (the frozen epsilon; identical to the engine's clamp).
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
