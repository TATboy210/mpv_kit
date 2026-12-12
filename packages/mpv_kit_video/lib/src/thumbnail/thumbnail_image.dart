/// MpvScreenshot → `ui.Image`/`ui.Codec` conversion for the thumbnail
/// convenience layer (Phase 34, THMB-07; plan 34-06 Task 1/2).
///
/// 边界声明（裁定）：本文件与 `thumbnail_provider.dart` 是 `mpv_kit_video` 仅有的
/// 两个携带 dart:ui 解码链（ImmutableBuffer/ImageDescriptor/Codec 调用点）的
/// 文件；`thumbnail_widget.dart` 仅以类型引用加入（Task 3 允许点 = 实际需要
/// 类型引用者）；本目录是该包第一个组件型目录，命名照 `src/anime4k/` 同构。
/// `mpv_kit` 包侧的 `src/thumbnail/` 保持零 dart:ui（34-03 verify 门持续成立）
/// ——跨包边界双侧门。
///
/// 机制链（34-RESEARCH §5 SDK 证据链；A2 下限核对门已逐点执行并落档于
/// `test/thumbnail_video_test.dart` 头注，pin both halves：本机 3.50.2 签名 +
/// 3.38.0 tag 行号）：
///
/// `ImmutableBuffer.fromUint8List`（3.38.0 image_provider.dart:1639,1719）→
/// `ImageDescriptor.raw(buffer, width:, height:, rowBytes:, pixelFormat:)`
/// （sky_engine painting.dart:8983；3.38.0 engine painting.dart:7818）→
/// `instantiateCodec()`（:9030；3.38.0 :7865——下限签名仅 targetWidth/
/// targetHeight，无 target-format 枚举参数（该枚举 3.38.0 不存在），弃用面
/// 禁用门与下限互证）→ `getNextFrame()` → [ui.Image]。
///
/// 禁用面（34-RESEARCH State of the Art 表逐字；逐字名单 pin 在测试头注的
/// A2 记录里，本文件全文零出现）：像素直接解码便捷函数族及其同步变体（其
/// 文档自述吞异步错误）、3.38.0 下限不存在因此未证明的 target-format 枚举
/// 参数、以及 ImageProvider 侧 3.7 起被 `loadImage` 取代的弃用 buffer 装载
/// 覆写族——只用 SUMMARY 已证明的 `ImageDescriptor.raw` 链。
///
/// 两个公共入口共享同一条私有链（无第二套拷贝逻辑）：
/// [thumbnailCodecFrom] 是 codec 面（`MultiFrameImageStreamCompleter` 的
/// 输入形状，sdk `instantiateImageCodecWithSize` 的 buffer 生命周期先例——
/// sky_engine painting.dart:2572-2589 在 instantiateCodec 后于 finally 释放
/// buffer）；[thumbnailImageFrom] 在其上取首帧（Task 1 公共面）。
library;

import 'dart:typed_data';

import 'dart:ui' as ui;

import 'package:mpv_kit/mpv_kit.dart';

/// Converts a raw rgba [MpvScreenshot] into a [ui.Image].
///
/// 管线（THMB-07 本体）：按 [MpvScreenshot.stride] 逐行拷贝 [MpvScreenshot.data]
/// 进精确尺寸（`w*4*h` 字节）的新 [Uint8List]，拷贝时把每像素第 4 字节强制写
/// `0xFF`（alpha 红线默认强制——RESEARCH Pitfall 4；S3 实测分布仅作未来优化
/// 依据，不赌）→ `ui.ImmutableBuffer.fromUint8List` →
/// `ui.ImageDescriptor.raw(rowBytes: w*4, pixelFormat: rgba8888)` →
/// `instantiateCodec()` → `getNextFrame()` → [ui.Image]。
///
/// **两分支同一入口**（34-DECISIONS §A D14 S1 分支行）：[targetWidth]/
/// [targetHeight] 为 null 时是主分支——`vf=scale` 已在 mpv 内完成缩放，
/// `instantiateCodec()` 不带目标尺寸走原尺寸；回退分支（S1 = fallback 时，
/// 全尺寸帧 + Dart 侧缩放）传目标尺寸，由 `instantiateCodec(targetWidth:,
/// targetHeight:)` 承担缩放（sdk 语义：只传一边按宽高比缩另一边）。绝不手写
/// 像素缩放（RESEARCH Anti-Patterns）。
///
/// **两道防线分工**：负/过小 stride 已在引擎 34-04 侧挡进失败态
/// （[MpvThumbnailFailureReason]，永不抛）；这里是最后防线——到达本函数的
/// stride 已越过引擎失败态面，违反调用契约（`> 0` 且 `>= width*4`）抛
/// [ArgumentError]（构造期参数校验，`fitIntoBox` 校验类，不是失败态语义）。
/// `format` 必须是 `'rgba'`：`bgr0` 第 4 字节是未定义 padding 且字节序为
/// BGRX（models.dart doc 逐字），静默转换会得到错色图——同类契约违例。
///
/// 资源纪律：buffer 与 codec 在 `try/finally` 中成对 dispose；返回的
/// [ui.Image] 所有权移交调用方（widget 经 `ImageProvider` 标准生命周期持有，
/// Pitfall 11）。
Future<ui.Image> thumbnailImageFrom(
  MpvScreenshot screenshot, {
  int? targetWidth,
  int? targetHeight,
}) async {
  final codec = await thumbnailCodecFrom(
    screenshot,
    targetWidth: targetWidth,
    targetHeight: targetHeight,
  );
  try {
    final frame = await codec.getNextFrame();
    return frame.image;
  } finally {
    codec.dispose();
  }
}

/// Converts a raw rgba [MpvScreenshot] into a lazily-decoding [ui.Codec].
///
/// The codec face of the same raw chain as [thumbnailImageFrom] — the input
/// shape `MultiFrameImageStreamCompleter` consumes. Buffer lifetime follows
/// the SDK's own `instantiateImageCodecWithSize` precedent (sky_engine
/// painting.dart:2572-2589): dispose the buffer in a `finally` right after
/// `instantiateCodec` returns; the codec owns its own decoding handle.
/// [ui.Codec] ownership transfers to the caller (dispose after the last
/// frame is consumed).
///
/// Guards and branch semantics are identical to [thumbnailImageFrom] — they
/// live on this shared chain.
Future<ui.Codec> thumbnailCodecFrom(
  MpvScreenshot screenshot, {
  int? targetWidth,
  int? targetHeight,
}) async {
  final w = screenshot.width;
  final h = screenshot.height;
  final stride = screenshot.stride;
  if (stride <= 0 || stride < w * 4) {
    throw ArgumentError.value(
      stride,
      'screenshot.stride',
      'must be positive and >= width * 4 ($w*4=${w * 4})',
    );
  }
  if (screenshot.format != 'rgba') {
    throw ArgumentError.value(
      screenshot.format,
      'screenshot.format',
      "must be 'rgba' (bgr0's 4th byte is undefined padding, not alpha; "
      'the engine fetches rgba via Player.screenshot(format: rgba))',
    );
  }
  final data = screenshot.data;
  if (data.length < stride * h) {
    throw ArgumentError.value(
      data.length,
      'screenshot.data',
      'must carry at least stride * height bytes (${stride * h})',
    );
  }

  // 逐行拷贝：行宽 = w*4，padding 字节（stride 与 w*4 之间）从不进入输出；
  // 每 4 字节的第 4 位写 0xFF（alpha 红线）。数据面动态风险（字节数不足）
  // 已由上方长度守卫挡下；元素类型是静态 `List<int>`——fromNode 的显式 is
  // 检查纪律在此由类型系统承担，无动态通道可赌。
  final pixels = Uint8List(w * 4 * h);
  var out = 0;
  for (var y = 0; y < h; y++) {
    final rowStart = y * stride;
    for (var x = 0; x < w; x++) {
      final src = rowStart + x * 4;
      pixels[out++] = data[src];
      pixels[out++] = data[src + 1];
      pixels[out++] = data[src + 2];
      pixels[out++] = 0xFF;
    }
  }

  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  try {
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: w,
      height: h,
      rowBytes: w * 4,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    // 主分支（target 全 null）不带目标尺寸；回退分支由 codec 缩放
    // （sdk: 只传一边按宽高比缩另一边）。
    return await descriptor.instantiateCodec(
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );
  } finally {
    buffer.dispose();
  }
}
