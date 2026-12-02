import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

/// All 14 vendored Anime4K v4.0.1 filenames so any of the 12 chains can be
/// materialized in-memory without touching the real Flutter asset bundle.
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

final class _FakeShaderChannel {
  _FakeShaderChannel({
    this.backend = MpvVideoBackend.vulkan,
    this.reason = 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU',
    List<String>? initialShaders,
    this.dropWrites = false,
    this.ignoreClear = false,
  }) : liveShaders = List<String>.from(initialShaders ?? const <String>[]);

  MpvVideoBackend backend;
  String reason;
  List<String> liveShaders;
  bool dropWrites;
  bool ignoreClear;

  int applyCount = 0;
  int clearCount = 0;
  int readCount = 0;
  final List<List<String>> appliedChains = <List<String>>[];

  Anime4kBinding toBinding() => Anime4kBinding(
    backend: () => backend,
    reason: () => reason,
    applyChain: (paths) {
      applyCount++;
      appliedChains.add(List<String>.unmodifiable(paths));
      if (!dropWrites) {
        liveShaders = List<String>.from(paths);
      }
    },
    clearChain: () {
      clearCount++;
      if (!ignoreClear) {
        liveShaders = <String>[];
      }
    },
    readChain: () {
      readCount++;
      return List<String>.from(liveShaders);
    },
  );
}

_MemoryAssetBundle _makeBundle({
  Map<String, String>? manifestHashOverrides,
  Future<void> Function(String key)? onLoad,
}) {
  final manifestLines = StringBuffer();
  final assets = <String, Uint8List>{};
  for (final name in _all14Shaders) {
    final bytes = utf8.encode('//!HOOK MAIN\n// $name\n');
    final hash =
        manifestHashOverrides?[name] ?? Anime4kShaderStore.sha256Hex(bytes);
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
  group('Anime4kGate pure decisions (facade baseline)', () {
    test('rejects software backend enum independently of reason', () {
      final decision = Anime4kGate.resolve(
        'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        MpvVideoBackend.software.name,
      );
      expect(decision.supported, isFalse);
      expect(decision.reason, contains('software'));
    });

    test('rejects software first token in reason independently of enum', () {
      final decision = Anime4kGate.resolve(
        'software (sw) on cpu; vulkan/gpu-next unavailable: no device',
        MpvVideoBackend.vulkan.name,
      );
      expect(decision.supported, isFalse);
      expect(decision.reason, contains('software'));
    });

    test('rejects empty or unknown reason on GPU enum without guessing', () {
      for (final reason in const ['', '   ', 'metal (gpu-next) on M2', 'bad']) {
        final decision = Anime4kGate.resolve(
          reason,
          MpvVideoBackend.vulkan.name,
        );
        expect(decision.supported, isFalse, reason: 'reason="$reason"');
        expect(decision.reason, contains('unknown'));
      }
    });
  });

  group('Anime4k facade gating, apply, switch, disable, and status', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('anime4k_gate_test_');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    Anime4kShaderStore makeStore({
      Map<String, String>? manifestHashOverrides,
      Future<void> Function(String key)? onLoad,
    }) => Anime4kShaderStore(
      bundle: _makeBundle(
        manifestHashOverrides: manifestHashOverrides,
        onLoad: onLoad,
      ),
      cacheDir: tempRoot.path,
    );

    test(
      'gate=software (backend enum) returns typed unsupported and never writes glsl-shaders',
      () async {
        final channel = _FakeShaderChannel(
          backend: MpvVideoBackend.software,
          reason: 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
          initialShaders: const ['/existing/user.glsl'],
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        final status = await facade.enable(Anime4kMode.a);
        expect(status.supported, isFalse);
        expect(status.activeMode, isNull);
        expect(status.activeVariant, isNull);
        expect(status.chainPaths, isEmpty);
        expect(status.message, isNotNull);
        expect(status.message, contains('software'));

        // Prohibition: glsl-shaders must never be written or cleared.
        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, const ['/existing/user.glsl']);
      },
    );

    test(
      'gate=software (reason first token only) returns typed unsupported and never writes glsl-shaders',
      () async {
        final channel = _FakeShaderChannel(
          backend: MpvVideoBackend.vulkan,
          reason:
              'software (sw) on cpu; vulkan/gpu-next unavailable: no vulkan 1.3',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        final status = await facade.enable(Anime4kMode.a);
        expect(status.supported, isFalse);
        expect(status.activeMode, isNull);
        expect(status.activeVariant, isNull);
        expect(status.chainPaths, isEmpty);
        expect(status.message, contains('software'));

        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, isEmpty);
      },
    );

    test(
      'GPU backend with empty or unknown reason returns typed unsupported and never writes',
      () async {
        for (final badReason in const [
          '',
          '   ',
          'metal (gpu-next) on Apple M2',
          'unknown-api (gpu) on Mystery',
        ]) {
          final channel = _FakeShaderChannel(
            backend: MpvVideoBackend.vulkan,
            reason: badReason,
          );
          final facade = Anime4k.forTesting(
            binding: channel.toBinding(),
            store: makeStore(),
          );

          final status = await facade.enable(Anime4kMode.a);
          expect(status.supported, isFalse, reason: 'reason="$badReason"');
          expect(status.activeMode, isNull);
          expect(status.activeVariant, isNull);
          expect(status.chainPaths, isEmpty);
          expect(status.message, contains('unknown'));
          expect(channel.applyCount, 0);
          expect(channel.clearCount, 0);
          expect(channel.liveShaders, isEmpty);
        }
      },
    );

    test(
      'enable(a) defaults variant to fast (D-02), verifies assets, writes node-array, and confirms read-back',
      () async {
        final channel = _FakeShaderChannel(
          backend: MpvVideoBackend.vulkan,
          reason: 'd3d11 (gpu-next) on NVIDIA GeForce RTX 4060',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        final status = await facade.enable(Anime4kMode.a);
        final expectedFiles = Anime4kChain.forMode(
          Anime4kMode.a,
          Anime4kVariant.fast,
        );

        expect(status.supported, isTrue);
        expect(status.activeMode, Anime4kMode.a);
        expect(status.activeVariant, Anime4kVariant.fast);
        expect(status.message, isNull);
        expect(status.chainPaths, hasLength(expectedFiles.length));
        for (var i = 0; i < expectedFiles.length; i++) {
          expect(status.chainPaths[i], endsWith('/${expectedFiles[i]}'));
          expect(status.chainPaths[i], isNot(contains(r'\')));
          expect(File(status.chainPaths[i]).existsSync(), isTrue);
        }

        // Read-back matches exactly and chainPaths is unmodifiable.
        expect(channel.applyCount, 1);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, status.chainPaths);
        expect(
          () => status.chainPaths.add('/illegal'),
          throwsUnsupportedError,
        );
      },
    );

    test(
      'enable(b, variant: hq) atomically replaces prior chain with zero residue',
      () async {
        final channel = _FakeShaderChannel(
          backend: MpvVideoBackend.vulkan,
          reason: 'opengl (gpu) on llvmpipe',
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        final first = await facade.enable(Anime4kMode.a);
        expect(first.activeMode, Anime4kMode.a);
        expect(first.activeVariant, Anime4kVariant.fast);

        final second = await facade.enable(
          Anime4kMode.b,
          variant: Anime4kVariant.hq,
        );
        final expectedHqB = Anime4kChain.forMode(
          Anime4kMode.b,
          Anime4kVariant.hq,
        );

        expect(second.supported, isTrue);
        expect(second.activeMode, Anime4kMode.b);
        expect(second.activeVariant, Anime4kVariant.hq);
        expect(second.chainPaths, hasLength(expectedHqB.length));
        for (var i = 0; i < expectedHqB.length; i++) {
          expect(second.chainPaths[i], endsWith('/${expectedHqB[i]}'));
        }

        // Atomic whole-chain replace: no clear step, no Mode A Fast residue.
        expect(channel.applyCount, 2);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, second.chainPaths);
        expect(
          channel.liveShaders.any((p) => p.endsWith('Anime4K_Upscale_CNN_x2_S.glsl')),
          isFalse,
        );
      },
    );

    test('disable() clears glsl-shaders and returns off status', () async {
      final channel = _FakeShaderChannel();
      final facade = Anime4k.forTesting(
        binding: channel.toBinding(),
        store: makeStore(),
      );

      await facade.enable(Anime4kMode.c);
      expect(channel.liveShaders, isNotEmpty);

      final off = await facade.disable();
      expect(off, const Anime4kStatus(supported: true));
      expect(off.supported, isTrue);
      expect(off.activeMode, isNull);
      expect(off.activeVariant, isNull);
      expect(off.chainPaths, isEmpty);
      expect(channel.clearCount, 1);
      expect(channel.liveShaders, isEmpty);
    });

    test('disable() on software backend returns unsupported without clearing', () async {
      final channel = _FakeShaderChannel(
        backend: MpvVideoBackend.software,
        reason: 'software (sw) on cpu',
        initialShaders: const ['/custom.glsl'],
      );
      final facade = Anime4k.forTesting(
        binding: channel.toBinding(),
        store: makeStore(),
      );

      final status = await facade.disable();
      expect(status.supported, isFalse);
      expect(status.message, contains('software'));
      expect(channel.clearCount, 0);
      expect(channel.liveShaders, const ['/custom.glsl']);
    });

    test(
      'store.ensureAll Anime4kAssetException propagates and never writes glsl-shaders',
      () async {
        final channel = _FakeShaderChannel();
        final badStore = makeStore(
          manifestHashOverrides: {
            'Anime4K_Restore_CNN_M.glsl': '0' * 64,
          },
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: badStore,
        );

        await expectLater(
          facade.enable(Anime4kMode.a),
          throwsA(
            isA<Anime4kAssetException>().having(
              (e) => e.fileName,
              'fileName',
              'Anime4K_Restore_CNN_M.glsl',
            ),
          ),
        );
        expect(channel.applyCount, 0);
        expect(channel.clearCount, 0);
        expect(channel.liveShaders, isEmpty);
      },
    );

    test(
      'throws Anime4kApplyException when read-back disagrees with written chain',
      () async {
        final channel = _FakeShaderChannel(dropWrites: true);
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        await expectLater(
          facade.enable(Anime4kMode.a),
          throwsA(isA<Anime4kApplyException>()),
        );
        expect(channel.applyCount, 1);
      },
    );

    test(
      'throws Anime4kApplyException when disable read-back remains non-empty',
      () async {
        final channel = _FakeShaderChannel(
          initialShaders: const ['/stale.glsl'],
          ignoreClear: true,
        );
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(),
        );

        await expectLater(
          facade.disable(),
          throwsA(isA<Anime4kApplyException>()),
        );
        expect(channel.clearCount, 1);
      },
    );

    test('status() derives unsupported, off, active, and foreign chain states', () async {
      final channel = _FakeShaderChannel();
      final facade = Anime4k.forTesting(
        binding: channel.toBinding(),
        store: makeStore(),
      );

      // Off
      expect(facade.status(), const Anime4kStatus(supported: true));

      // Active known chain
      final enabled = await facade.enable(
        Anime4kMode.ca,
        variant: Anime4kVariant.hq,
      );
      expect(facade.status(), enabled);

      // Foreign external shader list
      channel.liveShaders = ['/custom/foo.glsl'];
      final foreign = facade.status();
      expect(foreign.supported, isTrue);
      expect(foreign.activeMode, isNull);
      expect(foreign.activeVariant, isNull);
      expect(foreign.chainPaths, const ['/custom/foo.glsl']);

      // Unsupported software backend
      channel.backend = MpvVideoBackend.software;
      final unsupported = facade.status();
      expect(unsupported.supported, isFalse);
      expect(unsupported.activeMode, isNull);
      expect(unsupported.chainPaths, isEmpty);
      expect(unsupported.message, contains('software'));
    });

    test(
      'WR-03: enable() superseded by disable() during ensureAll aborts without writing',
      () async {
        final loadStarted = Completer<void>();
        final loadGate = Completer<void>();
        final channel = _FakeShaderChannel();
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(
            onLoad: (key) async {
              if (key.endsWith('Anime4K_Restore_CNN_M.glsl') &&
                  !loadStarted.isCompleted) {
                loadStarted.complete();
                await loadGate.future;
              }
            },
          ),
        );

        final enableFuture = facade.enable(Anime4kMode.a);
        await loadStarted.future;

        final off = await facade.disable();
        expect(off, const Anime4kStatus(supported: true));
        expect(channel.clearCount, 1);

        loadGate.complete();
        final staleResult = await enableFuture;

        expect(staleResult, const Anime4kStatus(supported: true));
        expect(channel.applyCount, 0);
        expect(channel.liveShaders, isEmpty);
      },
    );

    test(
      'WR-03: slow enable(a) superseded by fast enable(b, hq) does not overwrite Mode B',
      () async {
        final slowStarted = Completer<void>();
        final slowGate = Completer<void>();
        final channel = _FakeShaderChannel();
        final facade = Anime4k.forTesting(
          binding: channel.toBinding(),
          store: makeStore(
            onLoad: (key) async {
              // Mode A Fast uses Restore_CNN_M; Mode B HQ does not.
              if (key.endsWith('Anime4K_Restore_CNN_M.glsl') &&
                  !slowStarted.isCompleted) {
                slowStarted.complete();
                await slowGate.future;
              }
            },
          ),
        );

        final slowA = facade.enable(Anime4kMode.a);
        await slowStarted.future;

        final fastB = await facade.enable(
          Anime4kMode.b,
          variant: Anime4kVariant.hq,
        );
        expect(fastB.activeMode, Anime4kMode.b);
        expect(fastB.activeVariant, Anime4kVariant.hq);
        expect(channel.applyCount, 1);

        slowGate.complete();
        final staleA = await slowA;

        // Mode B HQ remains active; stale Mode A never overwrote glsl-shaders.
        expect(channel.applyCount, 1);
        expect(facade.status(), fastB);
        expect(staleA, fastB);
      },
    );
  });
}
