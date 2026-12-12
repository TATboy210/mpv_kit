/// Three-state thumbnail view: immutable snapshot model + widget (Phase 34,
/// THMB-07; plan 34-06 Task 2).
///
/// 数据模型与 widget 拆分（example anime4k_panel.dart :1-9 先例逐字措辞——
/// The data layer is split from the widget so widget tests can run on
/// fabricated snapshots with zero libmpv dependency）。widget 只消费不可变
/// 快照（@immutable final class + const ctor）；构造面只有快照与占位样式参数
/// ——**不接受任意 builder 注入原生路径**（Security Domain 逐字）。
/// `ui.Image` 在此仅作类型引用（34-06 Task 3 允许点 = 实际需要类型引用者；
/// dart:ui 解码链不出现在本文件）。
///
/// RED stub: the snapshot classes + `MpvThumbnailView.build` fill in GREEN.
library;

import 'dart:ui' as ui show Image;

import 'package:flutter/widgets.dart';
import 'package:mpv_kit/mpv_kit.dart';

/// Sealed three-state snapshot（S3 typed 三态：loading / ready / failure）。
sealed class ThumbnailViewState {
  /// Allows subclass construction; this base class is never instantiated.
  const ThumbnailViewState();
}

/// 加载中：占位盒（零解码、零抛）。
final class ThumbnailViewStateLoading extends ThumbnailViewState {
  /// Creates the loading snapshot.
  const ThumbnailViewStateLoading();
}

/// 就绪：携带已解码的 [image] 与尺寸（快照语义——image.dispose 归属
/// provider/ImageCache 生命周期，Pitfall 11 标准通道）。
final class ThumbnailViewStateReady extends ThumbnailViewState {
  /// Creates the ready snapshot.
  const ThumbnailViewStateReady({
    required this.image,
    required this.width,
    required this.height,
  });

  /// 已解码图像（`ui.Image` 类型引用）。
  final ui.Image image;

  /// 图像宽（像素）。
  final int width;

  /// 图像高（像素）。
  final int height;
}

/// 失败：携带类型化原因（D9 词汇）——展示面，零异常穿透。
final class ThumbnailViewStateFailure extends ThumbnailViewState {
  /// Creates the failure snapshot.
  const ThumbnailViewStateFailure({required this.reason, this.detail = ''});

  /// 九类失败原因之一（D9）。
  final MpvThumbnailFailureReason reason;

  /// 人类可读补充上下文；空串 = 无。
  final String detail;
}

/// 三态缩略图 widget（现成展示面）。
final class MpvThumbnailView extends StatelessWidget {
  /// Creates the view bound to [state].
  const MpvThumbnailView({
    super.key,
    required this.state,
    this.width,
    this.height,
  });

  /// 不可变快照（唯一数据源——不接受 builder 注入）。
  final ThumbnailViewState state;

  /// 占位盒宽（逻辑像素）；null = 不约束。
  final double? width;

  /// 占位盒高（逻辑像素）；null = 不约束。
  final double? height;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      ThumbnailViewStateLoading() => SizedBox(
        width: width,
        height: height,
        child: const ColoredBox(
          key: ValueKey('mpv-thumbnail-loading'),
          color: Color(0x11000000),
        ),
      ),
      ThumbnailViewStateReady(:final image) => SizedBox(
        width: width,
        height: height,
        child: RawImage(
          key: const ValueKey('mpv-thumbnail-ready'),
          image: image,
          fit: BoxFit.contain,
        ),
      ),
      ThumbnailViewStateFailure(:final reason, :final detail) => SizedBox(
        width: width,
        height: height,
        child: Center(
          child: Text(
            key: const ValueKey('mpv-thumbnail-failure'),
            detail.isEmpty
                ? 'thumbnail failed: ${reason.name}'
                : 'thumbnail failed: ${reason.name} ($detail)',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    };
  }
}
