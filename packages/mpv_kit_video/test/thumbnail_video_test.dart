// Thumbnail convenience-layer tests (Phase 34, THMB-07; plan 34-06).
//
// 假引擎注入姿态（34-PATTERNS §15）：全部替身手写 final class（零 mock 包）、
// 零 libmpv 依赖——像素→ui.Image 断言用真 ImmutableBuffer（flutter_test 环境
// dart:ui 可用）；不落 REQUIRE_LIBMPV 守卫（纯假引擎设计，判定规则照 §15）。
//
// A2 下限核对门（34-06 Task 1 第一步，实现前逐点执行并落档；pin both halves
// 双半钉住法照 handle_lease_test :113-119 先例——本机签名 + 3.38.0 tag 行号，
// 两条都记录）：
//
// 1. `ui.ImmutableBuffer.fromUint8List`
//    - 3.38.0 框架用法: packages/flutter/lib/src/painting/image_provider.dart
//      :1639 与 :1719 两行逐字命中（`git grep @3.38.0`）
//    - 3.38.0 引擎定义: engine/src/flutter/lib/ui/painting.dart:7710
//      `static Future<ImmutableBuffer> fromUint8List(Uint8List list)`
//    - 本机 (3.50.2, engine 243fd89): sky_engine painting.dart 用法 :2481,:2709
// 2. `ImageStreamCompleter loadImage(T key, ImageDecoderCallback decode)`
//    - 3.38.0 基类签名: image_provider.dart:671（第二参类型
//      `ImageDecoderCallback`——provider 覆写签名依据）
//    - 本机: image_provider.dart:676（形状逐字一致，行漂移 +5）
// 3. `factory ImageDescriptor.raw(ImmutableBuffer buffer, {required int width,
//    required int height, int? rowBytes, required PixelFormat pixelFormat})`
//    - 本机 sky_engine painting.dart:8983
//    - 3.38.0 引擎: engine/src/flutter/lib/ui/painting.dart:7818
// 4. `Future<Codec> instantiateCodec({int? targetWidth, int? targetHeight})`
//    - 本机 sky_engine painting.dart:9030（3.50.2 增补
//      `TargetPixelFormat targetFormat` 缺省参——禁用面，本仓不传）
//    - 3.38.0 引擎: engine/src/flutter/lib/ui/painting.dart:7865/:7939
//      （仅 targetWidth/targetHeight——下限本无 TargetPixelFormat，弃用面禁用
//      门与下限互证）
//
// 禁用面（34-RESEARCH State of the Art 表逐字）: decodeImageFromPixels /
// decodeImageFromPixelsSync / loadBuffer / TargetPixelFormat 全文零出现。
// targetWidth/targetHeight 仅回退分支传（34-DECISIONS D14: S1 主分支 =
// vf=scale 已在 mpv 内缩放；回退分支 = 全尺寸帧 + instantiateCodec 缩放）。
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';
import 'package:mpv_kit_video/src/thumbnail/thumbnail_image.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 4x2 合成截图：rgba、stride=20（w*4=16 + 4 字节 padding 垃圾）、
  /// alpha 字节预置 0x00（转换函数必须强制 0xFF——红线）。
  /// 行 0 = 4 个红像素；行 1 = [蓝, 绿, 白, 黑]。
  MpvScreenshot syntheticShot() {
    const w = 4;
    const h = 2;
    const stride = 20; // > w * 4：模拟 padding 行
    final data = Uint8List(stride * h);
    void px(int x, int y, int r, int g, int b) {
      final o = y * stride + x * 4;
      data[o] = r;
      data[o + 1] = g;
      data[o + 2] = b;
      data[o + 3] = 0x00; // 预置非透明——转换必须覆盖为 0xFF
    }

    for (var x = 0; x < w; x++) {
      px(x, 0, 255, 0, 0); // 行 0 全红
    }
    px(0, 1, 0, 0, 255); // 行 1 首像素蓝（stride 逐行拷贝正确性锚点）
    px(1, 1, 0, 255, 0);
    px(2, 1, 255, 255, 255);
    px(3, 1, 0, 0, 0);
    // padding 区（每行尾 4 字节）填垃圾值，证明它从不进入输出
    for (var y = 0; y < h; y++) {
      for (var p = w * 4; p < stride; p++) {
        data[y * stride + p] = 0xAB;
      }
    }
    return MpvScreenshot(
      width: w,
      height: h,
      stride: stride,
      format: 'rgba',
      data: data,
    );
  }

  group('thumbnailImageFrom: MpvScreenshot → ui.Image (raw chain)', () {
    test('produces a width×height image with forced 0xFF alpha and '
        'stride-correct rows', () async {
      final image = await thumbnailImageFrom(syntheticShot());
      addTearDown(image.dispose);
      expect(image.width, 4, reason: '主分支原尺寸（D14: vf=scale 已在 mpv 内缩放）');
      expect(image.height, 2);

      final bytes = (await image.toByteData())!.buffer.asUint8List();
      expect(bytes.length, 4 * 2 * 4, reason: '精确尺寸输出，padding 从不进入');
      // alpha 红线：所有第 4 字节强制 0xFF
      for (var i = 3; i < bytes.length; i += 4) {
        expect(bytes[i], 0xFF, reason: 'alpha byte ${i ~/ 4} forced to 0xFF');
      }
      // 第二行首像素 = 蓝（stride 逐行拷贝未串位）
      final p10 = bytes.indexed
          .skip(16)
          .take(4)
          .map((e) => e.$2)
          .toList();
      expect(p10, [0, 0, 255, 0xFF]);
      // 行 0 首像素 = 红
      expect(bytes.sublist(0, 4), [255, 0, 0, 0xFF]);
      // padding 垃圾 0xAB 不出现在任何颜色通道
      expect(bytes.where((b) => b == 0xAB), isEmpty);
    });

    test('fallback branch: targetWidth/targetHeight scale via '
        'instantiateCodec; null targets keep source size (对照断言)', () async {
      final scaled = await thumbnailImageFrom(
        syntheticShot(),
        targetWidth: 2,
        targetHeight: 1,
      );
      addTearDown(scaled.dispose);
      expect(scaled.width, 2, reason: '回退分支 instantiateCodec 缩放落点');
      expect(scaled.height, 1);

      final control = await thumbnailImageFrom(syntheticShot());
      addTearDown(control.dispose);
      expect(control.width, 4, reason: '主分支（target 为 null）走原尺寸');
      expect(control.height, 2);
    });

    test('resource discipline: returned image stays fully usable after the '
        'function returns (buffer/codec disposed inside)', () async {
      // buffer/codec 的成对 dispose 在 try/finally 内完成；框架面无可注入的
      // 实例计数，泄漏纪律的代码路径审查记录进 SUMMARY——此处断言可观测面：
      // 函数返回后（buffer/codec 已释放）产出的 ui.Image 仍可完整解码读回。
      final image = await thumbnailImageFrom(syntheticShot());
      addTearDown(image.dispose);
      final bytes = (await image.toByteData())!.buffer.asUint8List();
      expect(bytes.length, 32);
      expect(bytes[3], 0xFF);
    });

    test('stride guard: non-positive or sub-width stride throws ArgumentError '
        '(最后防线；engine 侧失败态是第一道)', () async {
      final good = syntheticShot();
      expect(
        () => thumbnailImageFrom(
          MpvScreenshot(
            width: 4,
            height: 2,
            stride: 0,
            format: 'rgba',
            data: good.data,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => thumbnailImageFrom(
          MpvScreenshot(
            width: 4,
            height: 2,
            stride: 12, // < w * 4
            format: 'rgba',
            data: good.data,
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}
