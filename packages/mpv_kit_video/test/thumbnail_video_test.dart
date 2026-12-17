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

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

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

MpvPlaylistEntry entry(String filename) =>
    MpvPlaylistEntry(filename: filename);

// 假引擎（手写 final class implements ThumbnailEngineFace——ThumbnailEngine
// 是 final class 库外禁 implements，缝接口按组合适配承载真实引擎；零 mock 包
// 零 libmpv，34-PATTERNS §15 姿态）。broadcast controller 交付是同步的——
// 断言零轮询零定时器（S5）。
final class _FakeEngine implements ThumbnailEngineFace {
  int evictionsListenCount = 0;
  int disposeCalls = 0;
  int cancelAllCalls = 0;
  final List<(String, ThumbnailPriority)> fetchLog =
      <(String, ThumbnailPriority)>[];
  final List<(List<String>, ThumbnailPriority)> pregenerateLog =
      <(List<String>, ThumbnailPriority)>[];
  final _evictionsController = StreamController<String>.broadcast(sync: true);
  final _pregenerateControllers = <StreamController<ThumbnailProgress>>[];

  @override
  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) async {
    fetchLog.add((source, priority));
    return MpvThumbnailSuccess(
      screenshot: syntheticShot(),
      cacheKey: 'key-$source',
      elapsed: Duration.zero,
    );
  }

  @override
  Stream<ThumbnailProgress> pregenerate(
    List<ThumbnailRequest> requests, {
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) {
    pregenerateLog.add(([for (final r in requests) r.source], priority));
    final controller = StreamController<ThumbnailProgress>(sync: true);
    _pregenerateControllers.add(controller);
    return controller.stream;
  }

  @override
  Stream<String> get evictions {
    evictionsListenCount++;
    return _evictionsController.stream;
  }

  @override
  void cancelAll() {
    cancelAllCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }

  /// Closes every controller this fake created (close_sinks hygiene; called
  /// via addTearDown).
  Future<void> closeAll() async {
    await _evictionsController.close();
    for (final controller in _pregenerateControllers) {
      await controller.close();
    }
  }
}

/// 假引擎（M2 形态）：pregenerate 是真 async* 生成器（引擎语义镜像——每项
/// 先 gate 后「取帧」再 yield 进度；订阅取消在下一个 yield 处终止生成器，
/// 与真实引擎的「在途一回合自然收尾、后续不再取」语义一致）。`fetchCalls`
/// 是解码轮次的确定性观测口（零轮询零定时器——S5）。
final class _GatedBatchEngine implements ThumbnailEngineFace {
  _GatedBatchEngine();

  /// 16 个预置 gate 覆盖任意测试批；测试按序放开。
  final gates = <Completer<void>>[
    for (var i = 0; i < 16; i++) Completer<void>(),
  ];

  /// 已发起的解码轮次数（在 gate 放行、生成器前进后递增）。
  int fetchCalls = 0;

  /// 批内解码轮次（pregenerate 生成器推进数——与可见区 warm fetch 的
  /// `fetchCalls` 区分开，M2 断言只看批轮次）。
  int batchRounds = 0;

  /// 引擎级 cancelAll 的受理计数（M2 owning 语义的观测口；pre-fix 门面
  /// 从不调用——计数恒 0，即 RED 面）。
  int cancelAllCalls = 0;

  final batchDone = Completer<void>();

  void release(int index) {
    if (!gates[index].isCompleted) gates[index].complete();
  }

  void releaseAll() {
    for (final gate in gates) {
      if (!gate.isCompleted) gate.complete();
    }
  }

  @override
  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) async {
    fetchCalls++;
    return MpvThumbnailSuccess(
      screenshot: syntheticShot(),
      cacheKey: 'key-$source',
      elapsed: Duration.zero,
    );
  }

  @override
  Stream<ThumbnailProgress> pregenerate(
    List<ThumbnailRequest> requests, {
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) async* {
    assert(requests.length <= gates.length);
    // finally = 正常收尾与订阅取消两条路都完成 batchDone（取消在 yield 处
    // 解栈，finally 必运行——与真实引擎批的收尾面一致）。
    try {
      yield ThumbnailProgress(completed: 0, total: requests.length, failed: 0);
      for (var i = 0; i < requests.length; i++) {
        await gates[i].future;
        fetchCalls++; // the decode round
        batchRounds++;
        yield ThumbnailProgress(
          completed: i + 1,
          total: requests.length,
          failed: 0,
        );
      }
    } finally {
      batchDone.complete();
    }
  }

  @override
  Stream<String> get evictions => const Stream<String>.empty();

  @override
  void cancelAll() {
    cancelAllCalls++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  // 收敛形状照 framework precacheImage（widgets/image.dart:128-135）：
  // listener + Completer，事件驱动、零轮询零 sleep（S5）。错误经 onError
  // 回调交付（测试自行断言），helper 以 null 完成而非重抛。
  Future<ImageInfo?> resolveFirst(
    MpvThumbnailProvider provider, {
    void Function(Object error, StackTrace? stack)? onError,
  }) {
    final completer = Completer<ImageInfo?>();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, _) {
        if (!completer.isCompleted) {
          completer.complete(info);
        }
      },
      onError: (Object error, StackTrace? stack) {
        onError?.call(error, stack);
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      },
    );
    final stream = provider.resolve(ImageConfiguration.empty);
    stream.addListener(listener);
    return completer.future.whenComplete(() => stream.removeListener(listener));
  }

  group('MpvThumbnailProvider: loadImage override / reportError / evict', () {
    test('ready path: fake fetch success → completer delivers the converted '
        'ui.Image (Task 1 chain)', () async {
      final provider = MpvThumbnailProvider(
        key: const MpvThumbnailKey(source: 'vid.mp4', timeMs: 1000),
        fetch: (_) async => MpvThumbnailSuccess(
          screenshot: syntheticShot(),
          cacheKey: 'fake|t=1000|box=*x*',
          elapsed: Duration.zero,
        ),
      );
      final info = (await resolveFirst(provider))!;
      addTearDown(info.image.dispose);
      expect(info.image.width, 4, reason: 'provider 解码路径经 Task 1 转换链');
      expect(info.image.height, 2);
    });

    test('failure path: typed MpvThumbnailFailure reaches the completer error '
        'channel — zero uncaught exceptions (UI errorBuilder consumable)',
        () async {
      final errors = <Object>[];
      final provider = MpvThumbnailProvider(
        key: const MpvThumbnailKey(source: 'drm.mp4', timeMs: 1000),
        fetch: (_) async => const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.corruptOrDrm,
          detail: 'unreadable',
        ),
      );
      await resolveFirst(
        provider,
        onError: (error, stack) => errors.add(error),
      );
      expect(errors, hasLength(1), reason: 'listener onError 恰一次，零重抛');
      final error = errors.single;
      expect(
        error,
        isA<MpvThumbnailFailure>(),
        reason: '类型化失败对象经 reportError 通道（is 检查）',
      );
      expect(
        (error as MpvThumbnailFailure).reason,
        MpvThumbnailFailureReason.corruptOrDrm,
      );
      // 测试进程零未捕获异常：package:test 对未捕获异步错误会判 fail——
      // 本测试自然通过即证明零穿透。
    });

    test('evict linkage: handleEviction clears the ImageCache entry — next '
        'resolve re-fetches (fake engine counts)', () async {
      var fetchCalls = 0;
      final provider = MpvThumbnailProvider(
        key: const MpvThumbnailKey(source: 'ev.mp4', timeMs: 500),
        fetch: (_) async {
          fetchCalls++;
          return MpvThumbnailSuccess(
            screenshot: syntheticShot(),
            cacheKey: 'evict-me',
            elapsed: Duration.zero,
          );
        },
      );
      final first = (await resolveFirst(provider))!;
      addTearDown(first.image.dispose);
      expect(fetchCalls, 1);

      // 引擎 LRU 逐出（engine.evictions 广播的键）→ provider 单点记账清除
      provider.handleEviction('evict-me');

      final second = (await resolveFirst(provider))!;
      addTearDown(second.image.dispose);
      expect(fetchCalls, 2, reason: '逐出后重新 resolve 触发重新 fetch');
    });
  });

  group('MpvThumbnailView: three fabricated states (zero libmpv)', () {
    // Directionality 由真实 app 的 MaterialApp 提供——测试树照惯例显式包一层。
    Widget wrap(Widget child) =>
        Directionality(textDirection: TextDirection.ltr, child: child);

    testWidgets('loading / ready / failure render from immutable snapshots',
        (tester) async {
      await tester.pumpWidget(
        wrap(const MpvThumbnailView(state: ThumbnailViewStateLoading())),
      );
      expect(
        find.byKey(const ValueKey('mpv-thumbnail-loading')),
        findsOneWidget,
      );

      // fabricated ui.Image：真转换链（runAsync 包真异步），零 libmpv
      final ui.Image? fakeImage = await tester.runAsync(() async {
        final image = await thumbnailImageFrom(syntheticShot());
        return image;
      });
      addTearDown(fakeImage!.dispose);
      await tester.pumpWidget(
        wrap(
          MpvThumbnailView(
            state: ThumbnailViewStateReady(
              image: fakeImage,
              width: fakeImage.width,
              height: fakeImage.height,
            ),
          ),
        ),
      );
      final raw = tester.widget<RawImage>(find.byType(RawImage));
      expect(identical(raw.image, fakeImage), isTrue);

      await tester.pumpWidget(
        wrap(
          const MpvThumbnailView(
            state: ThumbnailViewStateFailure(
              reason: MpvThumbnailFailureReason.corruptOrDrm,
            ),
          ),
        ),
      );
      expect(find.textContaining('corruptOrDrm'), findsOneWidget);
    });
  });

  group('MpvThumbnails facade (zero-side-effect constructor / start() / '
      'orchestration)', () {
    test('constructor stores references only — start() activates exactly once',
        () async {
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _FakeEngine();
      addTearDown(engine.closeAll);
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );

      // 构造零副作用（裁定收紧点直接断言）：不订阅事件流、不订阅 evictions。
      expect(events.hasListener, isFalse, reason: '构造不订阅 playlistEvents');
      expect(engine.evictionsListenCount, 0, reason: '构造不触碰 engine');

      facade.start();
      expect(events.hasListener, isTrue, reason: 'start() 才订阅');
      expect(engine.evictionsListenCount, 1, reason: 'start() 才激活 engine 面');

      facade.start(); // 幂等
      expect(engine.evictionsListenCount, 1, reason: '重复 start 不重复激活');
      expect(events.hasListener, isTrue);
    });

    test('playlistEvents orchestration: visible on-demand / nearCursor band / '
        'background rest-of-table', () async {
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _FakeEngine();
      addTearDown(engine.closeAll);
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );
      facade.start();

      // broadcast controller 的 add 对 listener 是同步交付——编排日志同步落账。
      events.add(
        MpvPlaylistEntriesAdded(
          entries: [entry('a.mp4')],
          snapshot: [
            entry('a.mp4'),
            entry('b.mp4'),
            entry('c.mp4'),
            entry('d.mp4'),
          ],
        ),
      );
      expect(
        engine.fetchLog,
        contains(('a.mp4', ThumbnailPriority.visible)),
        reason: '新条目按需请求以 visible 优先级入队',
      );
      expect(engine.pregenerateLog, hasLength(1));
      final (sources, priority) = engine.pregenerateLog.single;
      expect(priority, ThumbnailPriority.background, reason: '其余整表背景预生成');
      expect(sources, ['b.mp4', 'c.mp4', 'd.mp4'], reason: '新条目不重复入批');

      // 光标附近带（缺省半径 2）：index=2 → 0..3 全带 nearCursor。
      events.add(
        MpvPlaylistCurrentChanged(previousIndex: 0, index: 2),
      );
      expect(engine.pregenerateLog, hasLength(2));
      final (band, bandPriority) = engine.pregenerateLog.last;
      expect(bandPriority, ThumbnailPriority.nearCursor, reason: '光标附近带');
      expect(band, ['a.mp4', 'b.mp4', 'c.mp4', 'd.mp4']);
    });

    test('progress passthrough: facade forwards engine progress in order, '
        'zero rewrite', () async {
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _FakeEngine();
      addTearDown(engine.closeAll);
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );
      final progressEvents = <ThumbnailProgress>[];
      // 事件驱动收敛（S5）：第三事件到达即完成，零微任务泵计数猜谜。
      final third = Completer<void>();
      facade.progress.listen((p) {
        progressEvents.add(p);
        if (progressEvents.length == 3 && !third.isCompleted) {
          third.complete();
        }
      });
      facade.start();

      events.add(
        MpvPlaylistEntriesAdded(
          entries: [entry('a.mp4')],
          snapshot: [entry('a.mp4'), entry('b.mp4')],
        ),
      );
      final batch = engine._pregenerateControllers.single;
      addTearDown(batch.close); // close-sinks hygiene; close 幂等
      const p0 = ThumbnailProgress(completed: 0, total: 2, failed: 0);
      const p1 = ThumbnailProgress(completed: 1, total: 2, failed: 0);
      const p2 = ThumbnailProgress(completed: 1, total: 2, failed: 1);
      batch.add(p0);
      batch.add(p1);
      batch.add(p2);
      await third.future;
      expect(
        progressEvents,
        [p0, p1, p2],
        reason: '透传保真：同序同值，门面零改写记账（取消口径在引擎侧）',
      );
    });

    test('parent close invalidates in-flight orchestration; dispose is '
        'idempotent and disposes the owned engine exactly once', () async {
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _FakeEngine();
      addTearDown(engine.closeAll);
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );
      final progressEvents = <ThumbnailProgress>[];
      final progressDone = Completer<void>();
      facade.progress.listen(
        progressEvents.add,
        onDone: progressDone.complete,
      );
      facade.start();

      events.add(
        MpvPlaylistEntriesAdded(
          entries: [entry('a.mp4')],
          snapshot: [entry('a.mp4'), entry('b.mp4')],
        ),
      );
      final batch = engine._pregenerateControllers.single;
      addTearDown(batch.close); // close-sinks hygiene; close 幂等
      batch.add(const ThumbnailProgress(completed: 0, total: 2, failed: 0));
      await Future<void>.value(); // _progress 异步交付微任务泵
      await Future<void>.value();
      expect(progressEvents, hasLength(1));

      // 父级关闭模拟：关闭订阅（onDone）→ _opSeq 递增 → 在途编排作废。
      await events.close();
      await Future<void>.value(); // 微任务泵（onDone 投递），非定时器
      await Future<void>.value();
      batch.add(const ThumbnailProgress(completed: 1, total: 2, failed: 0));
      await Future<void>.value();
      await Future<void>.value();
      expect(progressEvents, hasLength(1), reason: '旧纪元回调被作废，零透传');

      // dispose 幂等 + 持有引擎恰好关一次（THMB-08 路径四便捷层半边）。
      await facade.dispose();
      expect(engine.disposeCalls, 1);
      await facade.dispose();
      expect(engine.disposeCalls, 1, reason: '双 dispose 不重复');
      await progressDone.future;
      expect(progressEvents, hasLength(1), reason: 'dispose 后进度流收到 done');
    });

    test('parent-close stops the facade-owned batch: no further decode '
        'rounds (M2)', () async {
      // M2 的 RED 面：`_opSeq` 作废只丢进度事件、不停批本体——player 关闭后
      // 整表预生成继续把剩余条目解码完（门面 listener 维持生成器前进）。
      // 修复面：parent-close 取消本门面自己发起的批次订阅，生成器在下一
      // 个 yield 处终止——最多一回合在途自然收尾（引擎的既定不可强杀语义）。
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _GatedBatchEngine();
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );
      addTearDown(facade.dispose);
      facade.start();
      events.add(
        MpvPlaylistEntriesAdded(
          entries: [entry('a.mp4')],
          snapshot: [
            entry('a.mp4'),
            entry('b.mp4'),
            entry('c.mp4'),
            entry('d.mp4'),
          ],
        ),
      );
      // 微任务泵：async* 批体启动、首进度事件交付（S5——非定时器等待）。
      await Future<void>.value();
      await Future<void>.value();
      expect(engine.batchRounds, 0,
          reason: 'item 0 的回合停在 gate 上（在途未取帧；warm fetch 不计批轮次）');
      // 父级关闭模拟：player 的 playlistEvents 流关闭（onDone）。
      await events.close();
      await Future<void>.value();
      await Future<void>.value();
      // 放行所有剩余 gate——修复后不再有任何新取帧。
      engine.releaseAll();
      await engine.batchDone.future.timeout(const Duration(seconds: 2));
      expect(engine.batchRounds, 1, reason: 'M2: parent-close must stop the '
          'batch — the remaining items must not decode (pre-fix the facade '
          'listener kept the generator alive: 3 rounds)');
    });

    test('dispose stops the owned batch and settles the engine with '
        'cancelAll exactly once (M2)', () async {
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _GatedBatchEngine();
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );
      facade.start();
      events.add(
        MpvPlaylistEntriesAdded(
          entries: [entry('a.mp4')],
          snapshot: [
            entry('a.mp4'),
            entry('b.mp4'),
            entry('c.mp4'),
            entry('d.mp4'),
          ],
        ),
      );
      await Future<void>.value();
      await Future<void>.value();
      expect(engine.batchRounds, 0,
          reason: '批首回合停在 gate 上（warm fetch 不计批轮次）');
      await facade.dispose();
      expect(engine.cancelAllCalls, 1, reason: 'M2 owning semantics: the '
          'facade-owned engine settles its outstanding rounds typed '
          'cancelled on dispose (pre-fix the face had no cancelAll at all)');
      engine.releaseAll();
      await engine.batchDone.future.timeout(const Duration(seconds: 2));
      expect(engine.batchRounds, 1, reason: 'the remaining batch items must '
          'not decode after dispose (batch subscriptions cancelled)');
    });

    test('evict linkage end-to-end: engine.evictions → provider eviction → '
        're-resolve refetches', () async {
      final events = StreamController<MpvPlaylistEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final engine = _FakeEngine();
      addTearDown(engine.closeAll);
      final facade = MpvThumbnails.forTesting(
        playlistEvents: events.stream,
        engine: engine,
      );
      facade.start();

      final provider = facade.providerFor(source: 'x.mp4', timeMs: 100);
      final first = (await resolveFirst(provider))!;
      addTearDown(first.image.dispose);
      expect(engine.fetchLog.where((f) => f.$1 == 'x.mp4'), hasLength(1));

      // 引擎 LRU 逐出键广播 → 门面路由 → provider.handleEviction（Task 2 单点）。
      engine._evictionsController.add('key-x.mp4');

      final second = (await resolveFirst(provider))!;
      addTearDown(second.image.dispose);
      expect(
        engine.fetchLog.where((f) => f.$1 == 'x.mp4'),
        hasLength(2),
        reason: '联动贯通：逐出后重新 resolve 触发重新 fetch',
      );
    });
  });
}
