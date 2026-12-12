/// Thumbnail [ImageProvider] bridging the mpv_kit engine face into Flutter's
/// image pipeline (Phase 34, THMB-07; plan 34-06 Task 2).
///
/// 边界声明（裁定）：本文件与 `thumbnail_image.dart` 是 `mpv_kit_video` 仅有的
/// 两个 `import 'dart:ui'` 文件（widget 侧仅类型引用，Task 3 允许点）。
///
/// 失败不抛 UI（裁定面）：解码失败经 completer 标准错误通道携带**类型化失败
/// 对象**——UI 经 `errorBuilder` 消费，异常零穿透。provider 内零字节缓存
/// （引擎 LRU 是唯一真值，ImageCache 只是兜底——Don't Hand-Roll 逐字）。
///
/// RED stub: `loadImage` / `handleEviction` fill in the GREEN commit.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:mpv_kit/mpv_kit.dart';

/// Identifies one thumbnail request (D3 request identity; id excluded).
@immutable
final class MpvThumbnailKey {
  /// Creates a thumbnail key.
  const MpvThumbnailKey({
    required this.source,
    this.timeMs,
    this.maxWidth,
    this.maxHeight,
  });

  /// 媒体源（路径或 URI）。
  final String source;

  /// 请求时间点（毫秒）；null = 引擎默认（D1 percent-10，34-04 解析）。
  final int? timeMs;

  /// 目标盒宽（像素）；null = 该边不约束。
  final int? maxWidth;

  /// 目标盒高（像素）；null = 该边不约束。
  final int? maxHeight;

  @override
  bool operator ==(Object other) =>
      other is MpvThumbnailKey &&
      other.source == source &&
      other.timeMs == timeMs &&
      other.maxWidth == maxWidth &&
      other.maxHeight == maxHeight;

  @override
  int get hashCode => Object.hash(source, timeMs, maxWidth, maxHeight);
}

/// ImageProvider over the engine fetch face (loadImage 覆写).
class MpvThumbnailProvider extends ImageProvider<MpvThumbnailKey> {
  /// Creates a provider bound to one [MpvThumbnailKey]; the injected [fetch]
  /// callback is wired by the [facade][MpvThumbnails] (Task 3 接线).
  MpvThumbnailProvider({required this.fetch, required MpvThumbnailKey key})
    : _key = key;

  /// 引擎取帧回调（永不抛——引擎 API 面契约，结果二选一）。
  final Future<MpvThumbnailResult> Function(MpvThumbnailKey key) fetch;

  final MpvThumbnailKey _key;

  @override
  Future<MpvThumbnailKey> obtainKey(ImageConfiguration configuration) =>
      throw UnimplementedError('34-06 Task 2 GREEN fills the provider');

  @override
  ImageStreamCompleter loadImage(
    MpvThumbnailKey key,
    ImageDecoderCallback decode,
  ) => throw UnimplementedError('34-06 Task 2 GREEN fills the provider');

  /// Evicts the ImageCache entry whose engine LRU slot was reclaimed
  /// ([cacheKey] comes from `ThumbnailEngine.evictions`).
  void handleEviction(String cacheKey) =>
      throw UnimplementedError('34-06 Task 2 GREEN fills the provider');
}
