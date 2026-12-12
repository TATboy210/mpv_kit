/// Thumbnail [ImageProvider] bridging the mpv_kit engine face into Flutter's
/// image pipeline (Phase 34, THMB-07; plan 34-06 Task 2).
///
/// 边界声明（裁定）：本文件与 `thumbnail_image.dart` 是 `mpv_kit_video` 仅有的
/// 两个携带 dart:ui 解码链的文件（widget 侧仅类型引用，Task 3 允许点）。
///
/// 失败不抛 UI（裁定面）：解码失败经 completer 标准错误通道携带**类型化失败
/// 对象**——UI 经 `errorBuilder` 消费，异常零穿透。机制事实（pin both halves，
/// 双半落档）：`MultiFrameImageStreamCompleter` 把 codec Future 的错误经
/// `reportError` 原对象透传（image_stream.dart:1006-1010；3.38.0 同形状于
/// image_stream.dart:968 起）——失败对象从本文件的 codec Future 抛出即到 listener。
///
/// 覆写签名逐字照 A2 :671 基类形状（`ImageStreamCompleter loadImage(T key,
/// ImageDecoderCallback decode)`，T = [MpvThumbnailKey]）；provider 内零字节
/// 缓存（引擎 LRU 是唯一真值，ImageCache 只是兜底——Don't Hand-Roll 逐字）。
library;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:mpv_kit/mpv_kit.dart';

import 'thumbnail_image.dart';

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
///
/// 每实例绑定一个 [MpvThumbnailKey]（resolve 语义由 obtainKey 承载）；实例
/// 便宜，ImageCache 按键相等去重——相等键的多个实例共享同一缓存图。
class MpvThumbnailProvider extends ImageProvider<MpvThumbnailKey> {
  /// Creates a provider bound to one [MpvThumbnailKey]; the injected [fetch]
  /// callback is wired by the facade (Task 3 接线).
  MpvThumbnailProvider({required this.fetch, required MpvThumbnailKey key})
    : _key = key;

  /// 引擎取帧回调（永不抛——引擎 API 面契约，结果二选一）。
  final Future<MpvThumbnailResult> Function(MpvThumbnailKey key) fetch;

  final MpvThumbnailKey _key;

  /// Engine cacheKey → provider key 映射（单一记账归属，措辞照
  /// `handle_lease.dart` :14-18 纪律：this map is the single owner of the
  /// "which live image belongs to which engine cache key" fact — scattered
  /// maps across providers were the C-#6 defect shape）。只在成功时登记：
  /// 只有成功帧会进引擎 LRU，也才可能被逐出。
  final Map<String, MpvThumbnailKey> _keysByEngineKey =
      <String, MpvThumbnailKey>{};

  @override
  Future<MpvThumbnailKey> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<MpvThumbnailKey>(_key);

  @override
  ImageStreamCompleter loadImage(
    MpvThumbnailKey key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadCodec(key),
      scale: 1.0,
      debugLabel: 'MpvThumbnail(${key.source})',
      informationCollector:
          () => <DiagnosticsNode>[
            DiagnosticsProperty<MpvThumbnailKey>('MpvThumbnailKey', key),
          ],
    );
  }

  /// Evicts the ImageCache entry whose engine LRU slot was reclaimed
  /// ([cacheKey] comes from `ThumbnailEngine.evictions` — the facade
  /// subscribes the stream and forwards each key here, Task 3 联动贯通).
  ///
  /// Idempotent no-op when nothing maps (unknown key, already evicted).
  /// Live images held by attached widgets are untouched — eviction follows
  /// the standard `ImageCache` lifecycle (RESEARCH Pitfall 11: provider 标
  /// 准生命周期管 `ui.Image`，引擎 LRU 逐出时同步记账清除）。
  void handleEviction(String cacheKey) {
    final key = _keysByEngineKey.remove(cacheKey);
    if (key != null) {
      PaintingBinding.instance.imageCache.evict(key);
    }
  }

  Future<ui.Codec> _loadCodec(MpvThumbnailKey key) async {
    final result = await fetch(key);
    switch (result) {
      case MpvThumbnailSuccess(:final screenshot, :final cacheKey):
        _keysByEngineKey[cacheKey] = key;
        return thumbnailCodecFrom(
          screenshot,
          targetWidth: key.maxWidth,
          targetHeight: key.maxHeight,
        );
      case final MpvThumbnailFailure failure:
        // 抛出即 completer.reportError 通道（类 doc 机制事实）——异常零穿透 UI。
        throw failure;
    }
  }
}
