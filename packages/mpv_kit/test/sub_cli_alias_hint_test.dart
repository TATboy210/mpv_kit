@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

void main() {
  final skip = realBundleRequired();
  group('CLI-only subtitle aliases', () {
    late Directory dir;
    late String wav;
    late String srt;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('subt39-cli-');
      addTearDown(() => dir.deleteSync(recursive: true));
      wav = writeSilentWav(dir, 'carrier.wav');
      srt = writeSequentialSrt(dir, 'unrelated.srt');
    });

    Player create([String? key]) {
      final p = Player(
        options: {'vo': 'null', 'ao': 'null', 'sub-auto': 'no', ?key: srt},
      );
      addTearDown(p.dispose);
      return p;
    }

    test('a creation hint leaves sub-file ignored', () async {
      final p = create('sub-file');
      expect(
        p.mpv.ignoredOptionsForTesting,
        contains(startsWith('sub-file (')),
      );
      await openAndWaitRestart(p, wav);
      expect(p.mpv.getProperty('sub-files'), isEmpty);
      final tracks = p.mpv.getProperty('track-list') as List;
      expect(
        tracks.whereType<Map<String, Object?>>().where(
          (row) => row['type'] == 'sub',
        ),
        isEmpty,
      );
    });

    test('the runtime option loads the file', () async {
      final p = create('sub-files');
      await openAndWaitRestart(p, wav);
      await seekAndWaitRestart(p, const Duration(seconds: 1));
      expect(p.mpv.getPropertyString('sub-text'), 'one');
    });

    test('loadfile parses the singular CLI alias', () async {
      final p = create();
      final started = p.mpv.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(probeTimeout);
      started.ignore();
      await p.open(wav, play: false, options: {'sub-file': srt});
      await started;
      await seekAndWaitRestart(p, const Duration(seconds: 1));
      expect(p.mpv.getPropertyString('sub-text'), 'one');
    });
  }, skip: skip);
}
