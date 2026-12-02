// Anime4K panel widget tests (A4K-05) — pure widgets, no libmpv: snapshots
// are fabricated and callbacks are injected.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_example/anime4k_panel.dart';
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

final class _MemoryBundle extends CachingAssetBundle {
  _MemoryBundle(this.assets);
  final Map<String, Uint8List> assets;

  @override
  Future<ByteData> load(String key) async {
    final bytes = assets[key];
    if (bytes == null) throw StateError('Asset not found: $key');
    return ByteData.sublistView(bytes);
  }
}

Anime4kShaderStore _makeStore(Directory dir) {
  final manifest = StringBuffer();
  final assets = <String, Uint8List>{};
  for (final name in _all14Shaders) {
    final bytes = utf8.encode('//!HOOK MAIN\n// $name\n');
    final hash = Anime4kShaderStore.sha256Hex(bytes);
    manifest.writeln('$hash  ./$name');
    assets['${Anime4kShaderStore.assetPrefix}/$name'] = Uint8List.fromList(
      bytes,
    );
  }
  assets['${Anime4kShaderStore.assetPrefix}/${Anime4kShaderStore.manifestFileName}'] =
      Uint8List.fromList(utf8.encode(manifest.toString()));
  return Anime4kShaderStore(bundle: _MemoryBundle(assets), cacheDir: dir.path);
}

Widget _wrap(Widget panel) => MaterialApp(
  home: Scaffold(body: Stack(children: [panel])),
);

void main() {
  group('Anime4kPanel rendering', () {
    testWidgets('vulkan fabricated snapshot renders mode row and 7 buttons', (
      tester,
    ) async {
      final model = Anime4kPanelModel.fabricated(
        reason: 'vulkan (gpu-next) on test gpu',
        mode: Anime4kMode.a,
        variant: Anime4kVariant.fast,
      );
      expect(model.supported, isTrue);

      await tester.pumpWidget(_wrap(Anime4kPanel(visible: true, model: model)));

      expect(find.text('ANIME4K (F8)'), findsOneWidget);
      expect(find.textContaining('A (fast)'), findsOneWidget);
      for (final label in ['A', 'B', 'C', 'A+A', 'B+B', 'C+A', 'Off']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Fast'), findsOneWidget);
      expect(find.text('HQ'), findsOneWidget);

      final status = tester.widget<Text>(find.textContaining('A (fast)'));
      expect(status.style?.color, const Color(0xFFAAAAAA));
    });

    testWidgets(
      'software fabricated snapshot renders unsupported label in error color',
      (tester) async {
        final model = Anime4kPanelModel.fabricated(
          reason: 'software (sw) on cpu; vulkan/gpu-next unavailable: no gpu',
        );
        expect(model.supported, isFalse);

        await tester.pumpWidget(
          _wrap(Anime4kPanel(visible: true, model: model)),
        );

        final unsupportedFinder = find.textContaining('unsupported');
        expect(unsupportedFinder, findsOneWidget);
        final status = tester.widget<Text>(unsupportedFinder);
        expect(status.style?.color, const Color(0xFFFF6666));
      },
    );

    testWidgets('hidden state shows only the F8 hint', (tester) async {
      final model = Anime4kPanelModel.fabricated();
      await tester.pumpWidget(
        _wrap(Anime4kPanel(visible: false, model: model)),
      );
      expect(find.text('F8: A4K'), findsOneWidget);
      expect(find.text('ANIME4K (F8)'), findsNothing);
    });
  });

  group('Anime4kPanel interactions', () {
    testWidgets(
      'tapping Mode A invokes callback with default fast variant (D-02)',
      (tester) async {
        Anime4kMode? selectedMode;
        Anime4kVariant? selectedVariant;
        var disabledCount = 0;

        await tester.pumpWidget(
          _wrap(
            Anime4kPanel(
              visible: true,
              model: Anime4kPanelModel.fabricated(),
              onSelectMode: (mode, variant) {
                selectedMode = mode;
                selectedVariant = variant;
              },
              onDisable: () => disabledCount++,
            ),
          ),
        );

        await tester.tap(find.text('A'));
        await tester.pump();

        expect(selectedMode, Anime4kMode.a);
        expect(selectedVariant, Anime4kVariant.fast);

        await tester.tap(find.text('HQ'));
        await tester.pump();
        await tester.tap(find.text('C+A'));
        await tester.pump();

        expect(selectedMode, Anime4kMode.ca);
        expect(selectedVariant, Anime4kVariant.hq);

        await tester.tap(find.text('Off'));
        await tester.pump();
        expect(disabledCount, 1);
      },
    );

    testWidgets('toggling Auto switch invokes injected callback (D-01)', (
      tester,
    ) async {
      final toggled = <bool>[];

      await tester.pumpWidget(
        _wrap(
          Anime4kPanel(
            visible: true,
            model: Anime4kPanelModel.fabricated(autoOn: false),
            onToggleAuto: toggled.add,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('a4k_auto_switch')));
      await tester.pump();

      expect(toggled, [true]);
    });

    testWidgets(
      'WR-05: non-live facade error renders dedicated error line without faking unsupported',
      (tester) async {
        final facade = Anime4k.forTesting(
          binding: Anime4kBinding(
            backend: () => MpvVideoBackend.vulkan,
            reason: () => 'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
            applyChain: (_) {},
            clearChain: () {},
            readChain: () => const <String>[],
          ),
          store: Anime4kShaderStore(
            bundle: _MemoryBundle(const {}),
            cacheDir: 'relative/invalid',
          ),
        );

        await tester.pumpWidget(
          _wrap(
            Anime4kPanel(
              visible: true,
              model: Anime4kPanelModel.fabricated(
                mode: Anime4kMode.b,
                variant: Anime4kVariant.fast,
              ),
              facade: facade,
            ),
          ),
        );

        await tester.tap(find.text('A'));
        await tester.pump();
        await tester.pump();

        // Action error appears in red on its own line (setState fired in
        // non-live mode) while the backend status stays supported (not
        // falsified into "unsupported:").
        final errorFinder = find.byKey(const Key('a4k_action_error'));
        expect(errorFinder, findsOneWidget);
        expect(
          tester.widget<Text>(errorFinder).style?.color,
          const Color(0xFFFF6666),
        );
        expect(find.textContaining('B (fast)'), findsOneWidget);
        expect(find.textContaining('unsupported'), findsNothing);
      },
    );

    testWidgets(
      'WR-05: tapping Off while autoTier runs does not write intermediate rollback chain',
      (tester) async {
        final tmp = Directory.systemTemp.createTempSync('a4k_panel_auto_');
        addTearDown(() => tmp.deleteSync(recursive: true));

        var live = <String>[];
        var applyCount = 0;
        var clearCount = 0;
        final binding = Anime4kBinding(
          backend: () => MpvVideoBackend.vulkan,
          reason: () => 'd3d11 (gpu-next) on Intel(R) Iris(R) Xe Graphics',
          applyChain: (paths) {
            applyCount++;
            live = List<String>.from(paths);
          },
          clearChain: () {
            clearCount++;
            live = <String>[];
          },
          readChain: () => List<String>.from(live),
        );
        final facade = Anime4k.forTesting(
          binding: binding,
          store: _makeStore(tmp),
        );
        final params = StreamController<MpvVideoParams?>.broadcast();
        addTearDown(params.close);

        // Pre-start manual Mode C -> Auto switches to Mode A -> user taps Off.
        late final Anime4kAutoTier autoTier;
        await tester.runAsync(() async {
          await facade.enable(Anime4kMode.c);
          expect(applyCount, 1);

          autoTier = Anime4kAutoTier.forTesting(
            facade: facade,
            videoParamsStream: params.stream,
          );
          autoTier.start();
          params.add(const MpvVideoParams(width: 1280, height: 720));
          await Future<void>.delayed(Duration.zero);
          await autoTier.idleForTesting;
        });
        expect(applyCount, 2);
        expect(autoTier.isRunning, isTrue);

        await tester.pumpWidget(
          _wrap(
            Anime4kPanel(
              visible: true,
              model: Anime4kPanelModel.capture(facade, autoTier),
              facade: facade,
              autoTier: autoTier,
            ),
          ),
        );

        await tester.tap(find.text('Off'));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();

        // Auto stopped cleanly without re-applying Mode C before disabling.
        expect(autoTier.isRunning, isFalse);
        expect(applyCount, 2);
        expect(clearCount, 1);
        expect(live, isEmpty);
      },
    );

    testWidgets('IN-01: custom non-preset shader chain renders custom count', (
      tester,
    ) async {
      final model = Anime4kPanelModel.fabricated(chainCount: 2);
      await tester.pumpWidget(_wrap(Anime4kPanel(visible: true, model: model)));
      expect(find.text('custom (2)'), findsOneWidget);
      expect(model.isActive, isTrue);
    });

    testWidgets(
      'WR-05: variant selection stays on HQ while async mode switch is in flight',
      (tester) async {
        final gate = Completer<void>();
        final calls = <(Anime4kMode, Anime4kVariant)>[];

        Widget buildWith(Anime4kPanelModel model) => _wrap(
          Anime4kPanel(
            visible: true,
            model: model,
            onSelectMode: (mode, variant) async {
              calls.add((mode, variant));
              await gate.future;
            },
          ),
        );

        await tester.pumpWidget(
          buildWith(
            Anime4kPanelModel.fabricated(
              mode: Anime4kMode.a,
              variant: Anime4kVariant.fast,
            ),
          ),
        );

        // Tap HQ: triggers async switch to (a, hq).
        await tester.tap(find.text('HQ'));
        await tester.pump();
        expect(calls, [(Anime4kMode.a, Anime4kVariant.hq)]);

        // Simulated stale rebuild carrying the old 'fast' variant while the
        // switch is still awaiting must NOT revert HQ selection.
        await tester.pumpWidget(
          buildWith(
            Anime4kPanelModel.fabricated(
              mode: Anime4kMode.a,
              variant: Anime4kVariant.fast,
            ),
          ),
        );
        final hqText = tester.widget<Text>(find.text('HQ'));
        expect(hqText.style?.color, const Color(0xFF7EC8E3));

        gate.complete();
        await tester.pump();
      },
    );
  });
}
