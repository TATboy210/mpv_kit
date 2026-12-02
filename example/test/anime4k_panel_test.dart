// Anime4K panel widget tests (A4K-05) — pure widgets, no libmpv: snapshots
// are fabricated and callbacks are injected.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_example/anime4k_panel.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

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
  });
}
