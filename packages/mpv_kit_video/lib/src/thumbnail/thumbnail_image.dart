/// MpvScreenshot → `ui.Image` conversion for the thumbnail convenience layer
/// (Phase 34, THMB-07; plan 34-06 Task 1).
///
/// 边界声明（裁定）：本文件与 `thumbnail_provider.dart` 是 `mpv_kit_video` 仅有的
/// 两个 `import 'dart:ui'` 文件；本目录是该包第一个组件型目录，命名照
/// `src/anime4k/` 同构。`mpv_kit` 包侧的 `src/thumbnail/` 保持零 dart:ui
/// （34-03 verify 门持续成立）——跨包边界双侧门。
///
/// RED-phase compiling stub: the raw chain
/// (`ImmutableBuffer.fromUint8List` → `ImageDescriptor.raw(rowBytes:, rgba8888)`
/// → `instantiateCodec` → `getNextFrame`) is filled in the GREEN commit.
library;

import 'dart:typed_data';

import 'dart:ui' as ui;

import 'package:mpv_kit/mpv_kit.dart';

/// Converts a raw rgba [MpvScreenshot] into a [ui.Image].
///
/// RED stub — throws until the Task 1 GREEN implementation lands.
Future<ui.Image> thumbnailImageFrom(
  MpvScreenshot screenshot, {
  int? targetWidth,
  int? targetHeight,
}) async {
  throw UnimplementedError('34-06 Task 1 GREEN fills the raw chain');
}
