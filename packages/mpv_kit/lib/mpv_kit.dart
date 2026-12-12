/// mpv_kit — libmpv 0.42 (client API 2.6) 的完整 Dart 绑定。
///
/// * [Mpv] — 1:1 low-level client API (commands, properties, observers,
///   async requests, hooks, logs, sub-clients).
/// * [Player] — typed high-level player state and commands.
/// * [mpvProperties], [mpvCommands], [mpvOptions] — catalog generated from
///   the bundled mpv documentation.
/// * [MpvOptions] — every option of the bundled libmpv as a typed
///   [MpvOption], for [Mpv.getOptionValue] / [Mpv.setOptionValue].
/// * [MpvBindings] — raw symbol table for anything not wrapped.
/// * [MpvCreateLease] — create-in-flight lease accounting (Phase 33): the
///   window in which the video controller's method-channel create round
///   trip holds the core's address; the teardown entries consult it.
/// * [ThumbnailEngine] — playlist thumbnail engine (Phase 34): priority-band
///   queue, concurrency semaphore, request timeout, cancellation and the
///   byte-budgeted LRU cache; app-owned (no static singleton). Adds zero
///   members to `Mpv`/`Player` (api-freeze), like [MpvCreateLease].
/// * [ThumbnailRequest], [MpvThumbnailResult], [MpvThumbnailFailureReason],
///   [ThumbnailProgress] — thumbnail models with the D9 nine-reason failure
///   taxonomy and the fit-in-box math.
/// * [ThumbnailCache] — byte-budgeted LRU with in-flight dedup and local
///   file (size, mtime) invalidation; the engine's single cache truth.
/// * [MpvThumbnailCompat], [ThumbnailFormat] — compat facade (Phase 34,
///   plan 34-05, D10): the flutter_video_thumbnail_plus replacement face —
///   `thumbnailData` returns encoded jpeg/png/webp bytes written by mpv's
///   bundled libjpeg through the screenshot-to-file relay; never throws,
///   null on failure (typed reasons on the lastFailure port).
library;

export 'src/core/handle_lease.dart';
export 'src/core/errors.dart';
export 'src/core/events.dart';
export 'src/core/mpv.dart';
export 'src/core/node.dart' show readNode, writeNode;
export 'src/core/stream_bridge.dart'
    show MpvMemoryStreamSource, MpvStreamOpener, MpvStreamSource;
export 'src/ffi/bindings.dart';
export 'src/ffi/library.dart';
export 'src/generated/catalog.dart';
export 'src/generated/catalog_types.dart';
export 'src/generated/option_types.dart';
export 'src/generated/options.dart';
export 'src/player/anime4k.dart';
export 'src/player/hwdec_defaults.dart'
    show defaultHwdecFor, defaultHwdecForBackend;
export 'src/player/models.dart' hide secondsToDuration, nodeInt;
export 'src/player/player.dart';
export 'src/player/resume_options.dart';
export 'src/thumbnail/thumbnail_cache.dart';
export 'src/thumbnail/thumbnail_compat.dart';
export 'src/thumbnail/thumbnail_engine.dart';
export 'src/thumbnail/thumbnail_models.dart';
