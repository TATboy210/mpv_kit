import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

const _all14Shaders = <String>[
  'Anime4K_AutoDownscalePre_x2.glsl',
  'Anime4K_AutoDownscalePre_x4.glsl',
  'Anime4K_Clamp_Highlights.glsl',
  'Anime4K_Restore_CNN_M.glsl',
  'Anime4K_Restore_CNN_S.glsl',
  'Anime4K_Restore_CNN_Soft_M.glsl',
  'Anime4K_Restore_CNN_Soft_S.glsl',
  'Anime4K_Restore_CNN_Soft_VL.glsl',
  'Anime4K_Restore_CNN_VL.glsl',
  'Anime4K_Upscale_CNN_x2_M.glsl',
  'Anime4K_Upscale_CNN_x2_S.glsl',
  'Anime4K_Upscale_CNN_x2_VL.glsl',
  'Anime4K_Upscale_Denoise_CNN_x2_M.glsl',
  'Anime4K_Upscale_Denoise_CNN_x2_VL.glsl',
];

final class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets, {this.onLoad});

  final Map<String, Uint8List> assets;
  final Future<void> Function(String key)? onLoad;

  @override
  Future<ByteData> load(String key) async {
    if (onLoad != null) {
      await onLoad!(key);
    }
    final bytes = assets[key];
    if (bytes == null) {
      throw StateError('Asset not found: $key');
    }
    return ByteData.sublistView(bytes);
  }
}

final class _FakeChannel {
  _FakeChannel({
    this.backend = MpvVideoBackend.vulkan,
    this.reason = 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU',
    List<String>? initialShaders,
  }) : liveShaders = List<String>.from(initialShaders ?? const <String>[]);

  MpvVideoBackend backend;
  String reason;
  List<String> liveShaders;
  Object? throwOnApply;
  Object? throwOnClear;
  Object? throwOnRead;

  int applyCount = 0;
  int clearCount = 0;

  Anime4kBinding toBinding() => Anime4kBinding(
    backend: () => backend,
    reason: () => reason,
    applyChain: (paths) {
      final err = throwOnApply;
      if (err != null) {
        throw err;
      }
      applyCount++;
      liveShaders = List<String>.from(paths);
    },
    clearChain: () {
      final err = throwOnClear;
      if (err != null) {
        throw err;
      }
      clearCount++;
      liveShaders = <String>[];
    },
    readChain: () {
      final err = throwOnRead;
      if (err != null) {
        throw err;
      }
      return List<String>.from(liveShaders);
    },
  );
}

_MemoryAssetBundle _makeBundle({Future<void> Function(String key)? onLoad}) {
  final manifestLines = StringBuffer();
  final assets = <String, Uint8List>{};
  for (final name in _all14Shaders) {
    final bytes = utf8.encode('//!HOOK MAIN\n// $name\n');
    final hash = Anime4kShaderStore.sha256Hex(bytes);
    manifestLines.writeln('$hash  ./$name');
    assets['${Anime4kShaderStore.assetPrefix}/$name'] = Uint8List.fromList(
      bytes,
    );
  }
  assets['${Anime4kShaderStore.assetPrefix}/${Anime4kShaderStore.manifestFileName}'] =
      Uint8List.fromList(utf8.encode(manifestLines.toString()));
  return _MemoryAssetBundle(assets, onLoad: onLoad);
}

void main() {
  group('Anime4kAutoPolicy pure strategy table', () {
    test('extractDeviceName parses ADR 0004 head and ignores trails/via', () {
      expect(
        Anime4kAutoPolicy.extractDeviceName(
          'vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU',
        ),
        'NVIDIA GeForce RTX 4060 Laptop GPU',
      );
      expect(
        Anime4kAutoPolicy.extractDeviceName(
          'd3d11 (gpu) on Intel(R) UHD Graphics 630; '
          'vulkan/gpu-next unavailable: GeForce RTX missing',
        ),
        'Intel(R) UHD Graphics 630',
      );
      expect(
        Anime4kAutoPolicy.extractDeviceName(
          'vulkan (gpu-next) on Apple M2 Pro via MoltenVK',
        ),
        'Apple M2 Pro',
      );
      expect(
        Anime4kAutoPolicy.extractDeviceName('NVIDIA GeForce RTX 4060'),
        'NVIDIA GeForce RTX 4060',
      );
      expect(Anime4kAutoPolicy.extractDeviceName(''), '');
    });

    test('table-driven resolution and GPU capability matrix', () {
      final cases =
          <
            ({
              String label,
              int? w,
              int? h,
              int? tw,
              int? th,
              String device,
              (Anime4kMode, Anime4kVariant)? expected,
            })
          >[
            (
              label: '720p + Intel UHD -> (a, fast)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'Intel(R) UHD Graphics 770',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: '720p + AMD Radeon(TM) iGPU -> (a, fast)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'AMD Radeon(TM) Graphics',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: '720p + Apple GPU (MoltenVK) -> (a, fast)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'vulkan (gpu-next) on Apple M2 Pro via MoltenVK',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: '720p + GeForce -> (a, hq)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060 Laptop GPU',
              expected: (Anime4kMode.a, Anime4kVariant.hq),
            ),
            (
              label: '720p + Radeon RX -> (a, hq)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'AMD Radeon(TM) RX 7800 XT',
              expected: (Anime4kMode.a, Anime4kVariant.hq),
            ),
            (
              label: '720p + Intel Arc -> (a, hq)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'Intel(R) Arc(TM) A770 Graphics',
              expected: (Anime4kMode.a, Anime4kVariant.hq),
            ),
            (
              label: '1080p + Intel Iris -> (a, fast)',
              w: 1920,
              h: 1080,
              tw: null,
              th: null,
              device: 'Intel(R) Iris(R) Xe Graphics',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: '1080p + GeForce -> (a, hq)',
              w: 1920,
              h: 1080,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060',
              expected: (Anime4kMode.a, Anime4kVariant.hq),
            ),
            (
              label: '720p -> 1080p (< 2x) on GeForce stays primary (a, hq)',
              w: 1280,
              h: 720,
              tw: 1920,
              th: 1080,
              device: 'NVIDIA GeForce RTX 4060',
              expected: (Anime4kMode.a, Anime4kVariant.hq),
            ),
            (
              label: '1080p -> 1440p (< 2x) on GeForce stays primary (a, hq)',
              w: 1920,
              h: 1080,
              tw: 2560,
              th: 1440,
              device: 'NVIDIA GeForce RTX 4060',
              expected: (Anime4kMode.a, Anime4kVariant.hq),
            ),
            (
              label: '1080p -> 4K (== 2x) on GeForce allows secondary (aa, hq)',
              w: 1920,
              h: 1080,
              tw: 3840,
              th: 2160,
              device: 'NVIDIA GeForce RTX 4060',
              expected: (Anime4kMode.aa, Anime4kVariant.hq),
            ),
            (
              label: '720p -> 1440p (== 2x) on Intel Iris stays conservative (a, fast)',
              w: 1280,
              h: 720,
              tw: 2560,
              th: 1440,
              device: 'Intel(R) Iris(R) Xe Graphics',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: '4K landscape (3840x2160) -> null (off)',
              w: 3840,
              h: 2160,
              tw: 3840,
              th: 2160,
              device: 'NVIDIA GeForce RTX 4060',
              expected: null,
            ),
            (
              label: '4K portrait (2160x3840) -> null (off)',
              w: 2160,
              h: 3840,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060',
              expected: null,
            ),
            (
              label: '8K (7680x4320) -> null (off)',
              w: 7680,
              h: 4320,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060',
              expected: null,
            ),
            (
              label: 'unknown device -> fast (conservative)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'Mystery Graphics Accelerator 9000',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: 'empty device -> fast (conservative)',
              w: 1920,
              h: 1080,
              tw: null,
              th: null,
              device: '',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: 'llvmpipe software rasterizer -> fast (conservative)',
              w: 1280,
              h: 720,
              tw: null,
              th: null,
              device: 'opengl (gpu) on llvmpipe (LLVM 15.0.7)',
              expected: (Anime4kMode.a, Anime4kVariant.fast),
            ),
            (
              label: 'null width -> null',
              w: null,
              h: 720,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060',
              expected: null,
            ),
            (
              label: 'null height -> null',
              w: 1280,
              h: null,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060',
              expected: null,
            ),
            (
              label: 'non-positive dimensions -> null',
              w: 0,
              h: 720,
              tw: null,
              th: null,
              device: 'NVIDIA GeForce RTX 4060',
              expected: null,
            ),
          ];

      for (final c in cases) {
        final actual = Anime4kAutoTier.selectTierForTesting(
          width: c.w,
          height: c.h,
          deviceHint: c.device,
          targetWidth: c.tw,
          targetHeight: c.th,
        );
        expect(actual, c.expected, reason: c.label);
        expect(
          Anime4kAutoPolicy.select(
            width: c.w,
            height: c.h,
            deviceHint: c.device,
            targetWidth: c.tw,
            targetHeight: c.th,
          ),
          c.expected,
          reason: '${c.label} (direct policy call)',
        );
      }

      // Explicit invariant: any aspect-preserving upscale ratio < 2x never
      // selects secondary modes (including portrait/letterboxed 1.0x fit).
      const secondaryModes = {Anime4kMode.aa, Anime4kMode.bb, Anime4kMode.ca};
      for (final pair in const [
        (1280, 720, 1920, 1080),
        (1920, 1080, 2560, 1440),
        (1920, 1080, 1920, 1080),
        (1920, 1080, 1280, 720),
        (400, 1080, 1920, 1080),
      ]) {
        final pick = Anime4kAutoPolicy.select(
          width: pair.$1,
          height: pair.$2,
          deviceHint: 'NVIDIA GeForce RTX 4060',
          targetWidth: pair.$3,
          targetHeight: pair.$4,
        );
        expect(pick, isNotNull);
        expect(
          secondaryModes.contains(pick!.$1),
          isFalse,
          reason: 'ratio < 2x must not select secondary mode for $pair',
        );
      }
    });
  });

  group('Anime4kAutoTier orchestration, override, rollback, and safety', () {
    late Directory tempRoot;
    late StreamController<MpvVideoParams?> paramsController;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('anime4k_auto_tier_test_');
      paramsController = StreamController<MpvVideoParams?>.broadcast();
    });

    tearDown(() async {
      await paramsController.close();
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    Anime4kShaderStore makeStore({Future<void> Function(String)? onLoad}) =>
        Anime4kShaderStore(
          bundle: _makeBundle(onLoad: onLoad),
          cacheDir: tempRoot.path,
        );

    test(
      'D-01 default OFF: zero glsl-shaders writes occur before start()',
      () async {
        final channel = _FakeChannel();
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        expect(autoTier.isRunning, isFalse);

        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        paramsController.add(const MpvVideoParams(width: 1920, height: 1080));
        await Future<void>.delayed(Duration.zero);

        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, isEmpty);
      },
    );

    test(
      'start() subscribes to videoParams, selects tier, debounces unchanged ticks, and disables on 4K',
      () async {
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        expect(autoTier.isRunning, isTrue);

        // Tick 1: 720p on GeForce -> (a, hq)
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;

        expect(channel.applyCount, 1);
        expect(autoTier.lastAppliedTier, (Anime4kMode.a, Anime4kVariant.hq));
        expect(facade.status().activeMode, Anime4kMode.a);
        expect(facade.status().activeVariant, Anime4kVariant.hq);

        // Tick 2: identical 720p event -> debounced, zero writes
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.applyCount, 1);

        // Tick 3: 1080p on GeForce -> same tier (a, hq), zero extra writes
        paramsController.add(const MpvVideoParams(width: 1920, height: 1080));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.applyCount, 1);

        // Tick 4: 4K source -> policy returns null -> clears shaders
        paramsController.add(const MpvVideoParams(width: 3840, height: 2160));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.clearCount, 1);
        expect(channel.liveShaders, isEmpty);
        expect(autoTier.lastAppliedTier, isNull);

        await autoTier.stop();
        expect(autoTier.isRunning, isFalse);
      },
    );

    test(
      'gate unsupported records advisory status and never writes glsl-shaders',
      () async {
        final channel = _FakeChannel(
          backend: MpvVideoBackend.software,
          reason: 'software (sw) on cpu',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;

        expect(autoTier.lastAdvisoryStatus, isNotNull);
        expect(autoTier.lastAdvisoryStatus!.supported, isFalse);
        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, isEmpty);

        await autoTier.stop();
        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
      },
    );

    test(
      'external glsl-shaders write permanently disables auto tier and prevents further writes',
      () async {
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.applyCount, 1);

        // User/external code writes a custom shader directly to glsl-shaders.
        channel.liveShaders = <String>['/user/custom_override.glsl'];

        // Next videoParams tick detects override and permanently disables auto.
        paramsController.add(const MpvVideoParams(width: 3840, height: 2160));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;

        expect(autoTier.isOverridden, isTrue);
        expect(autoTier.isRunning, isFalse);
        expect(channel.applyCount, 1);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, const ['/user/custom_override.glsl']);

        // Subsequent events and even re-calling start() or stop() do not write.
        autoTier.start();
        expect(autoTier.isRunning, isFalse);
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        await autoTier.stop();

        expect(channel.applyCount, 1);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, const ['/user/custom_override.glsl']);
      },
    );

    test(
      'stop() clears glsl-shaders when no manual chain existed before start()',
      () async {
        final channel = _FakeChannel(
          reason: 'd3d11 (gpu-next) on Intel(R) Iris(R) Xe Graphics',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.liveShaders, isNotEmpty);

        await autoTier.stop();
        expect(channel.liveShaders, isEmpty);
        expect(facade.status(), const Anime4kStatus(supported: true));
      },
    );

    test(
      'stop() restores exact pre-start manual chain snapshot element-by-element',
      () async {
        final channel = _FakeChannel(
          reason: 'd3d11 (gpu-next) on Intel(R) Iris(R) Xe Graphics',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        // User manually enables Mode B HQ before starting auto tier.
        final manualStatus = await facade.enable(
          Anime4kMode.b,
          variant: Anime4kVariant.hq,
        );
        final manualSnapshot = List<String>.from(manualStatus.chainPaths);

        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        // Auto switches to (a, fast) for 720p on Intel Iris.
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(facade.status().activeMode, Anime4kMode.a);
        expect(facade.status().activeVariant, Anime4kVariant.fast);

        // Stopping auto tier restores the exact pre-start manual chain.
        await autoTier.stop();
        expect(channel.liveShaders, manualSnapshot);
        expect(facade.status(), manualStatus);
      },
    );

    test(
      'benign swallow: exception during tick is swallowed, keeps subscription alive, and retries next tick',
      () async {
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();

        // Inject transient failure (e.g., dispose race / mpv busy).
        channel.throwOnApply = StateError('transient dispose race');
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;

        // Swallowed cleanly: still running, no partial chain written.
        expect(autoTier.isRunning, isTrue);
        expect(autoTier.isOverridden, isFalse);
        expect(channel.liveShaders, isEmpty);
        expect(autoTier.lastAppliedTier, isNull);

        // Clear fault: next tick (even same 720p) retries and succeeds.
        channel.throwOnApply = null;
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;

        expect(channel.applyCount, 1);
        expect(autoTier.lastAppliedTier, (Anime4kMode.a, Anime4kVariant.hq));
        expect(facade.status().activeMode, Anime4kMode.a);
        expect(facade.status().activeVariant, Anime4kVariant.hq);

        await autoTier.stop();
      },
    );

    test(
      'stop() during an in-flight async tick waits and rolls back cleanly without partial chain',
      () async {
        final loadGate = Completer<void>();
        final loadStarted = Completer<void>();
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final store = makeStore(
          onLoad: (key) async {
            if (key.endsWith('Anime4K_Clamp_Highlights.glsl') &&
                !loadStarted.isCompleted) {
              loadStarted.complete();
              await loadGate.future;
            }
          },
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: store,
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await loadStarted.future;

        // Stop while ensureAll is suspended mid-flight.
        final stopFuture = autoTier.stop();
        loadGate.complete();
        await stopFuture;

        expect(autoTier.isRunning, isFalse);
        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, isEmpty);
      },
    );

    test(
      'CR-01: manual disable() after auto apply permanently overrides and next tick never re-enables',
      () async {
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.applyCount, 1);
        expect(channel.liveShaders, isNotEmpty);

        // User manually turns Anime4K off via facade.disable().
        await facade.disable();
        expect(channel.liveShaders, isEmpty);
        expect(channel.clearCount, 1);

        // Next videoParams event must treat empty live chain as override and
        // never re-enable Anime4K.
        paramsController.add(const MpvVideoParams(width: 1920, height: 1080));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;

        expect(autoTier.isOverridden, isTrue);
        expect(autoTier.isRunning, isFalse);
        expect(channel.applyCount, 1);
        expect(channel.liveShaders, isEmpty);

        // Direct raw clear (bypassing facade) also triggers override.
        final channel2 = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final facade2 = Anime4k.forTesting(
          binding: channel2.toBinding(),
          store: makeStore(),
        );
        final autoTier2 = Anime4kAutoTier.forTesting(
          facade: facade2,
          videoParamsStream: paramsController.stream,
        );
        autoTier2.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier2.idleForTesting;
        expect(channel2.applyCount, 1);

        // Bypass facade: clear glsl-shaders directly (clearAnime4kChain).
        channel2.liveShaders = <String>[];
        paramsController.add(const MpvVideoParams(width: 1920, height: 1080));
        await Future<void>.delayed(Duration.zero);
        await autoTier2.idleForTesting;

        expect(autoTier2.isOverridden, isTrue);
        expect(autoTier2.isRunning, isFalse);
        expect(channel2.applyCount, 1);
        expect(channel2.liveShaders, isEmpty);
      },
    );

    test(
      'CR-01: stop() does not restore pre-start manual chain over a manual disable()',
      () async {
        final channel = _FakeChannel(
          reason: 'd3d11 (gpu-next) on Intel(R) Iris(R) Xe Graphics',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        await facade.enable(Anime4kMode.b, variant: Anime4kVariant.hq);
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(facade.status().activeMode, Anime4kMode.a);

        // User manually clears shaders, then stops auto tier.
        channel.liveShaders = <String>[];
        await autoTier.stop();

        expect(autoTier.isOverridden, isTrue);
        expect(channel.liveShaders, isEmpty);
      },
    );

    test(
      'CR-02: concurrent manual write during ensureAll is preserved and marks auto overridden',
      () async {
        final loadStarted = Completer<void>();
        final loadGate = Completer<void>();
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final store = makeStore(
          onLoad: (key) async {
            if (key.endsWith('Anime4K_Restore_CNN_VL.glsl') &&
                !loadStarted.isCompleted) {
              loadStarted.complete();
              await loadGate.future;
            }
          },
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: store,
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await loadStarted.future;

        // While auto-tier is suspended inside ensureAll, user manually enables
        // Mode C Fast (which does not use Restore_CNN_VL).
        final manualC = await facade.enable(Anime4kMode.c);
        expect(channel.applyCount, 1);

        // Resume auto-tier's ensureAll; it must re-check post-await state,
        // detect override, and NOT overwrite Mode C.
        loadGate.complete();
        await autoTier.idleForTesting;

        expect(autoTier.isOverridden, isTrue);
        expect(autoTier.isRunning, isFalse);
        expect(channel.applyCount, 1);
        expect(facade.status(), manualC);
      },
    );

    test(
      'WR-04: stop() catches MpvException during rollback and still resets state in finally',
      () async {
        final channel = _FakeChannel(
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );

        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(autoTier.lastAppliedTier, (Anime4kMode.a, Anime4kVariant.hq));

        channel.throwOnClear = const MpvException(
          -11,
          'property error',
          operation: 'set_property(glsl-shaders)',
        );

        await autoTier.stop();
        expect(autoTier.isRunning, isFalse);
        expect(autoTier.lastAppliedTier, isNull);
      },
    );

    test(
      'WR-04/WR-05: stop(rollback: false) stops cleanly without intermediate rollback write',
      () async {
        final channel = _FakeChannel(
          reason: 'd3d11 (gpu-next) on Intel(R) Iris(R) Xe Graphics',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );
        await facade.enable(Anime4kMode.c, variant: Anime4kVariant.hq);
        expect(channel.applyCount, 1);

        final autoTier = Anime4kAutoTier.forTesting(
          facade: facade,
          videoParamsStream: paramsController.stream,
        );
        autoTier.start();
        paramsController.add(const MpvVideoParams(width: 1280, height: 720));
        await Future<void>.delayed(Duration.zero);
        await autoTier.idleForTesting;
        expect(channel.applyCount, 2);

        // Panel manual takeover stops without restoring Mode C first.
        await autoTier.stop(rollback: false);
        expect(autoTier.isRunning, isFalse);
        expect(channel.applyCount, 2);
        expect(channel.clearCount, 0);
      },
    );
  });
}
