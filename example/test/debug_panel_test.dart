// Debug panel tests. The panel itself needs a live Player (libmpv), so these
// cover the pure helpers and the input widgets that do not: WAV generation,
// the file stream source, value parsing and formatting, catalog filtering,
// event summaries, and the text-action submit guard. No libmpv is loaded.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_example/debug_event_sections.dart';
import 'package:mpv_kit_example/debug_stream_source.dart';
import 'package:mpv_kit_example/debug_widgets.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

/// Reads a little-endian unsigned 32-bit value at [offset] of [bytes].
int _u32(Uint8List bytes, int offset) =>
    ByteData.sublistView(bytes).getUint32(offset, Endian.little);

void main() {
  group('buildToneWav', () {
    test('writes a canonical 16-bit mono PCM WAV header', () {
      // Arrange / Act
      final wav = buildToneWav();

      // Assert: tags and chunk layout.
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(String.fromCharCodes(wav.sublist(12, 16)), 'fmt ');
      expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
      final dataBytes = toneSampleRate * toneSeconds * 2;
      expect(wav.length, wavHeaderBytes + dataBytes);
      expect(_u32(wav, 40), dataBytes);
      expect(_u32(wav, 4), 36 + dataBytes);
      expect(_u32(wav, 24), toneSampleRate);
    });

    test('contains a non-silent tone after the header', () {
      final wav = buildToneWav();
      final samples = ByteData.sublistView(wav, wavHeaderBytes);
      var peak = 0;
      for (var i = 0; i + 1 < samples.lengthInBytes; i += 2) {
        final s = samples.getInt16(i, Endian.little).abs();
        if (s > peak) peak = s;
      }
      // Amplitude is 0.3 of full scale; a silent or clipped tone fails here.
      expect(peak, greaterThan(8000));
      expect(peak, lessThanOrEqualTo((toneAmplitude * 32767).round() + 1));
    });
  });

  group('FileStreamSource', () {
    late Directory dir;
    late File file;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dbg_stream_test');
      file = File('${dir.path}${Platform.pathSeparator}bytes.bin')
        ..writeAsBytesSync(List<int>.generate(256, (i) => i));
    });

    tearDown(() => dir.deleteSync(recursive: true));

    test('reports its size and reads from the current position', () async {
      final source = await FileStreamSource.open(file.path);
      addTearDown(source.close);

      expect(source.size, 256);
      expect(await source.read(4), [0, 1, 2, 3]);
      expect(await source.read(2), [4, 5]);
    });

    test('seek moves the read position and returns the new offset', () async {
      final source = await FileStreamSource.open(file.path);
      addTearDown(source.close);

      expect(await source.seek(200), 200);
      expect(await source.read(3), [200, 201, 202]);
    });

    test('returns an empty chunk at end of stream', () async {
      final source = await FileStreamSource.open(file.path);
      addTearDown(source.close);

      await source.seek(256);
      expect(await source.read(8), isEmpty);
    });
  });

  group('openDebugFile', () {
    test('rejects a URI with no path after the scheme', () async {
      expect(await openDebugFile('dbgfile://'), isNull);
    });

    test('rejects a path that does not exist', () async {
      expect(
        await openDebugFile('dbgfile://Z:/definitely/not/here.mp4'),
        isNull,
      );
    });
  });

  group('parseLooseValue', () {
    test('maps booleans, integers, doubles and falls back to text', () {
      expect(parseLooseValue('true'), isTrue);
      expect(parseLooseValue('false'), isFalse);
      expect(parseLooseValue('42'), 42);
      expect(parseLooseValue('1.5'), 1.5);
      expect(parseLooseValue('audio'), 'audio');
      expect(parseLooseValue('True'), 'True');
    });
  });

  group('fmtValue', () {
    test('returns short values unchanged', () {
      expect(fmtValue(12), '12');
      expect(fmtValue(null), 'null');
    });

    test('truncates long values with an ellipsis', () {
      final out = fmtValue('x' * 500, maxChars: 50);
      expect(out.length, 51);
      expect(out.endsWith('…'), isTrue);
    });
  });

  group('fmtDuration', () {
    test('formats seconds with two decimals and dashes for null', () {
      expect(fmtDuration(const Duration(milliseconds: 1234)), '1.23s');
      expect(fmtDuration(null), '-');
    });
  });

  group('filterCatalog', () {
    test('returns the same list for an empty query', () {
      expect(
        identical(filterCatalog(mpvProperties, ''), mpvProperties),
        isTrue,
      );
    });

    test('matches names and summaries case-insensitively', () {
      final byName = filterCatalog(mpvProperties, 'volume');
      expect(byName, isNotEmpty);
      expect(
        byName.every(
          (e) =>
              e.name.contains('volume') ||
              e.summary.toLowerCase().contains('volume'),
        ),
        isTrue,
      );
      expect(filterCatalog(mpvProperties, 'no-such-property-xyz'), isEmpty);
    });
  });

  group('describeEvent', () {
    test('summarises property changes with the name and value', () {
      const e = PropertyChangeEvent(0, 0, 'pause', true);
      expect(describeEvent(e), 'prop pause=true');
    });

    test('summarises shutdown and hook events', () {
      expect(describeEvent(const ShutdownEvent(0, 0)), 'core shutdown');
      expect(
        describeEvent(const HookEvent(0, 0, 'on_load', 7)),
        'hook on_load id=7',
      );
    });

    test('summarises client messages by joining their arguments', () {
      expect(
        describeEvent(const ClientMessageEvent(0, 0, ['a', 'b'])),
        'client-message a b',
      );
    });
  });

  group('DebugTextAction', () {
    testWidgets('ignores empty input and submits trimmed text', (tester) async {
      final submitted = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DebugTextAction(
              hint: 'hint',
              label: 'go',
              onSubmit: (s) async => submitted.add(s),
            ),
          ),
        ),
      );

      await tester.tap(find.text('go'));
      await tester.pump();
      expect(submitted, isEmpty);

      await tester.enterText(find.byType(TextField), '   clip.mp4  ');
      await tester.tap(find.text('go'));
      await tester.pump();
      expect(submitted, ['clip.mp4']);
    });
  });
}
