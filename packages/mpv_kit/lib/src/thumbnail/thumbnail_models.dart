/// Thumbnail request/result models for the mpv_kit thumbnail engine
/// (Phase 34, THMB-02/04/05; decided in 34-DECISIONS.md §A D1..D3, D9, D11).
///
/// 纯 Dart 层边界：本文件零 Flutter import、零 dart:io——失败分类与 fit-in-box
/// 数学必须能在无 libmpv、无 UI 框架的纯 Dart 单测（`test/thumbnail_cache_test.dart`）
/// 里闭环。thumbnail 目录内唯一的 dart:io import 在 `thumbnail_cache.dart`
/// （FileStat 失效判据）；引擎面因此可在所有平台无阻塞加载。
///
/// Freeze-invisible by the `MpvCreateLease` precedent (33-DECISIONS §A D1):
/// these types are exported by the package barrel, but they add zero members
/// to `Mpv` or `Player` — the api-freeze reflection test only reflects those
/// two classes, so a new class stays invisible to the frozen assertions.
///
/// Contract (34-DECISIONS.md §A):
///
/// - D9: every media/lifecycle failure is the typed [MpvThumbnailFailure]
///   with a [MpvThumbnailFailureReason] from the nine-value vocabulary below;
///   the engine never throws across its API face. The one deliberate throw in
///   this library is [fitIntoBox]'s [ArgumentError] on non-positive sizes —
///   construction-time parameter validation, not failure-state semantics.
/// - D3: the cache key face uses the engine-resolved time point
///   ([ThumbnailRequest.resolvedTimeMs]), never `MpvPlaylistEntry.id`
///   (ruling 2026-12-04: opaque, instance-scoped).
/// - D1/D11: [ThumbnailRequest.timeMs] omitted means "engine default" — the
///   D1 percent-10 position resolved by the engine and backfilled into
///   [ThumbnailRequest.resolvedTimeMs] once the duration is known; the
///   compat facade supplies its own `timeMs: 1000` default (D10/D11).
library;

import 'package:meta/meta.dart';

import '../player/models.dart';

/// 取帧优先级带（公平性带序：可见区按需 > 光标附近预生成 > 其余背景批）。
///
/// The numeric order of the values is the dispatch order of the engine's
/// priority-band queue: a queued [ThumbnailRequest] with [visible] is always
/// scheduled before any queued [nearCursor] request, which in turn is always
/// scheduled before [background]. Within one band the engine keeps strict
/// FIFO order (first queued, first dispatched).
enum ThumbnailPriority {
  /// Currently on screen — fetch on demand, dispatch first.
  visible,

  /// Around the cursor / imminent viewport — pregenerate, dispatch second.
  nearCursor,

  /// The rest of the playlist — background pregeneration, dispatch last.
  background,
}

/// 失败九类（D9 词汇逐字：六类媒体失败源 + 三类生命周期态）。
///
/// Classification rules per value are the D9 row verbatim; the engine maps
/// every negative round-trip outcome to exactly one of these and never leaks
/// an exception to the caller.
enum MpvThumbnailFailureReason {
  /// 有视频轨 + 有音轨但取不到视频帧 → audioOnly（D9: no-video-track-plus-audio）。
  audioOnly,

  /// 无视频轨、无音轨（如纯数据文件）→ noVideoTrack（D9: no-video-track-no-audio）。
  noVideoTrack,

  /// 视频轨存在但 duration ≤ 0（图片、异常封装）→ unsupportedContent
  /// （D9: video-track-duration-le-0）。
  unsupportedContent,

  /// 非 file scheme 的源在预载即拒（本阶段不对网络流取图）→ networkStream
  /// （D9: non-file-scheme, pre-load-reject）。
  networkStream,

  /// `loadfile`/seek 回合失败（格式不支持、坏索引等）→ seekFailure
  /// （D9: loadfile/seek-fail）。
  seekFailure,

  /// 文件不可读或 DRM 保护 → corruptOrDrm（D9: unreadable-or-drm）。
  corruptOrDrm,

  /// 取帧回合超过引擎请求时限 → timeout（生命周期三类之一）。
  timeout,

  /// 请求在完成前被 [取消][ThumbnailProgress]（cancel/cancelAll）→ cancelled；
  /// 取消项绝不计入 completed，只从进度总数中移除（RESEARCH Pitfall 8 口径）。
  cancelled,

  /// 引擎已 dispose 或尚未接入可服务的 worker → disposed（生命周期三类之一）。
  disposed,
}

/// 一次缩略图取帧请求（D3 键面输入 + D1 时间点语义）。
///
/// [source] 是媒体源字符串（路径或 URI）；[timeMs] 是调用方请求的时间点，
/// 省略即「引擎默认」——D1 的 percent-10 位置由引擎解析后经
/// [withResolvedTime] 回填进 [resolvedTimeMs]。键面永远用解析值（D3）：
/// `cacheKeyFor` 以 resolvedTimeMs 为输入，绝不使用 `MpvPlaylistEntry.id`。
final class ThumbnailRequest {
  /// Creates a thumbnail request.
  const ThumbnailRequest({
    required this.source,
    this.timeMs,
    this.maxWidth,
    this.maxHeight,
    this.priority = ThumbnailPriority.background,
    this.resolvedTimeMs,
  });

  /// 媒体源（文件路径或 URI）。本地文件的失效判据是 (size, mtime)（D3）。
  final String source;

  /// 调用方请求的时间点（毫秒）；null = 引擎默认（D1 percent-10）。
  final int? timeMs;

  /// 目标盒宽（像素）；null = 该边不约束。fit 数学永不放大（见 [fitIntoBox]）。
  final int? maxWidth;

  /// 目标盒高（像素）；null = 该边不约束。
  final int? maxHeight;

  /// 优先级带；缺省 [ThumbnailPriority.background]（后台批）。
  final ThumbnailPriority priority;

  /// 引擎解析后的时间点（D1 默认解析 / D11 越界钳制的回填值）。
  ///
  /// 键面用解析值照 D3；null 表示尚未解析（纯 Dart 面的请求原样携带调用方
  /// 输入，解析发生在引擎的取帧回合内）。
  final int? resolvedTimeMs;

  /// 返回回填了解析时间点的副本（引擎解析后回填；D1/D3）。
  ThumbnailRequest withResolvedTime(int resolvedTimeMs) => ThumbnailRequest(
    source: source,
    timeMs: timeMs,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    priority: priority,
    resolvedTimeMs: resolvedTimeMs,
  );
}

/// 引擎取帧回合的结果基类（sealed：Success / Failure 二选一，永不抛）。
///
/// 照 `MpvPlaylistEvent` 的 sealed 层级惯例（player/models.dart）——调用方
/// switch 穷举即可，新增子类是编译期破坏性变更而非静默漂移。
sealed class MpvThumbnailResult {
  /// Allows subclass construction; this base class is never instantiated.
  const MpvThumbnailResult();
}

/// 成功：携带既有 [MpvScreenshot]（引擎复用既有像素模型，不新建）+ 键 + 耗时。
final class MpvThumbnailSuccess extends MpvThumbnailResult {
  /// Creates a success result.
  const MpvThumbnailSuccess({
    required this.screenshot,
    required this.cacheKey,
    required this.elapsed,
  });

  /// mpv 内缩放后的原始像素帧（`screenshot-raw` 产物，格式见其 doc）。
  final MpvScreenshot screenshot;

  /// 本帧的缓存键（D3 组成；调用方可用它调 `ThumbnailEngine.cancel`）。
  final String cacheKey;

  /// 本回合实际耗时（从派发到结果落定）。
  final Duration elapsed;
}

/// 失败：typed 失败态，永不抛契约的出口形状（D9）。
///
/// toString 带 context（照 shader_store 异常类的形状）：reason 名 + detail。
final class MpvThumbnailFailure extends MpvThumbnailResult {
  /// Creates a typed failure.
  const MpvThumbnailFailure({required this.reason, this.detail = ''});

  /// 九类失败原因之一（D9 词汇，分类规则见枚举值 doc）。
  final MpvThumbnailFailureReason reason;

  /// 人类可读上下文（源、路径、底层错误串）；空串 = 无补充信息。
  final String detail;

  @override
  String toString() =>
      'MpvThumbnailFailure(${reason.name}${detail.isEmpty ? '' : ': $detail'})';
}

/// 预生成进度三元组（THMB-06 引擎半边：`{completed, total, failed}`）。
///
/// Pitfall 8 口径（doc 逐字落定）：取消的请求**不计入** [completed]——
/// completed 只被成功递增（单调）；被取消的项从 [total] 中移除（
/// 「cancelled 只减 total」），于是任意时刻 `completed + failed <= total`，
/// 且 `初始 total == 当前 total + 取消数 == completed + failed + 取消数`。
final class ThumbnailProgress {
  /// Creates a progress snapshot.
  const ThumbnailProgress({
    required this.completed,
    required this.total,
    required this.failed,
  });

  /// 已成功完成数（单调递增；取消/超时不计入）。
  final int completed;

  /// 仍被本批期待解决的请求数（取消项移出；dispose 型失败不移出）。
  final int total;

  /// 已失败数（typed 失败，含超时；取消不算）。
  final int failed;

  /// Returns a copy advanced by one resolved item (success or typed failure).
  /// Test-only surface per 35-DECISIONS D35-3 (34-REVIEW L3)——生产零消费，
  /// 未来生产面使用会被 analyzer 标记。
  @visibleForTesting
  ThumbnailProgress advance({required bool success}) => ThumbnailProgress(
    completed: completed + (success ? 1 : 0),
    total: total,
    failed: failed + (success ? 0 : 1),
  );

  /// Returns a copy with one item cancelled (移出 total 口径——Pitfall 8)。
  /// Test-only surface per 35-DECISIONS D35-3 (34-REVIEW L3)——生产零消费，
  /// 未来生产面使用会被 analyzer 标记。
  @visibleForTesting
  ThumbnailProgress cancelOne() =>
      ThumbnailProgress(completed: completed, total: total - 1, failed: failed);

  /// Returns a copy with the given fields replaced.
  /// Test-only surface per 35-DECISIONS D35-3 (34-REVIEW L3)——生产零消费，
  /// 未来生产面使用会被 analyzer 标记。
  @visibleForTesting
  ThumbnailProgress copyWith({int? completed, int? total, int? failed}) =>
      ThumbnailProgress(
        completed: completed ?? this.completed,
        total: total ?? this.total,
        failed: failed ?? this.failed,
      );
}

/// 保宽高比的 fit-in-box 数学（THMB-03 纯函数半边；显式整数运算）。
///
/// 规则：只缩小、永不放大（`min(scale, 1)`——parity 表 (e)）；某边为 null 即
/// 该边不约束；两边都 null 返回原尺寸；先按宽度约束、再按高度约束复核。
/// 缩放比取整为四舍五入（`(v * target + den ~/ 2) ~/ den`）——钉死用例
/// （640x360/360x640 → 320 盒）是精确整数，舍入只影响非整除中间步。
///
/// 零/负入参抛 [ArgumentError]：这是构造期参数校验，不是失败态语义
/// （失败态一律走 [MpvThumbnailFailure]，永不抛契约指引擎 API 面）。
(int, int) fitIntoBox({
  required int sourceWidth,
  required int sourceHeight,
  int? maxWidth,
  int? maxHeight,
}) {
  if (sourceWidth <= 0) {
    throw ArgumentError.value(sourceWidth, 'sourceWidth', 'must be positive');
  }
  if (sourceHeight <= 0) {
    throw ArgumentError.value(
      sourceHeight,
      'sourceHeight',
      'must be positive',
    );
  }
  if (maxWidth != null && maxWidth <= 0) {
    throw ArgumentError.value(maxWidth, 'maxWidth', 'must be positive');
  }
  if (maxHeight != null && maxHeight <= 0) {
    throw ArgumentError.value(maxHeight, 'maxHeight', 'must be positive');
  }

  var width = sourceWidth;
  var height = sourceHeight;
  if (maxWidth != null && width > maxWidth) {
    height = (height * maxWidth + width ~/ 2) ~/ width;
    width = maxWidth;
  }
  if (maxHeight != null && height > maxHeight) {
    width = (width * maxHeight + height ~/ 2) ~/ height;
    height = maxHeight;
  }
  return (width, height);
}
