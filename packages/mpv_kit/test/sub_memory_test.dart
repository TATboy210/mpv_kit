@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

// 39-02: raw UTF-8 only. The largest measured sample is not an API limit.
void main() {
  final skip = realBundleRequired();
  group('memory:// subtitles', () {
    late Directory dir;
    late Player player;
    setUp(() async {
      dir = Directory.systemTemp.createTempSync('subt39-memory-');
      addTearDown(() => dir.deleteSync(recursive: true));
      player = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(player.dispose);
      await openAndWaitRestart(player, writeSilentWav(dir, 'carrier.wav'));
    });

    Future<void> mount(String srt) async {
      await player.mpv.commandAsync(['sub-add', memorySubtitleUrl(srt)]).result;
      // reply-order: read the native snapshot before waiting for Dart events.
      final rows = (player.mpv.getProperty('track-list') as List)
          .whereType<Map<String, Object?>>()
          .where((t) => t['type'] == 'sub' && t['external'] == true);
      final id = rows.single['id'];
      await until(
        player.tracks,
        (ts) => ts.any(
          (t) => t.type == MpvTrackType.sub && t.external && t.id == id,
        ),
      );
    }

    Future<String?> textAt(int ms) async {
      await seekAndWaitRestart(player, Duration(milliseconds: ms));
      return player.mpv.getPropertyString('sub-text');
    }

    test('probe-noext: four cues and a gap', () async {
      await mount(File(writeSequentialSrt(dir, 'seq.srt')).readAsStringSync());
      for (final (ms, cue) in const [
        (1000, 'one'),
        (2500, 'two'),
        (4000, 'three'),
        (5500, 'four'),
      ]) {
        expect(await textAt(ms), contains(cue));
        expect(subTextLines(player), 1);
      }
      await textAt(7000);
      expect(subTextLines(player), 0);
    });

    const header = '1\n00:00:00,500 --> 00:00:01,500\n';
    for (final (probe, cue) in const [
      ('nonascii', '中文字幕 🎬'),
      ('percent', '100%20 字幕 %'),
    ]) {
      test('$probe: verbatim text', () async {
        await mount('$header$cue\n');
        expect(await textAt(1000), cue);
      });
    }

    test('payload: largest successful 39-02 sample', () async {
      const size = 16 << 20;
      const start = '${header}PAYLOAD-MARKER $size\n';
      await mount('$start${'X' * (size - start.length - 1)}\n');
      expect((await textAt(1000))?.contains('PAYLOAD-MARKER'), isTrue);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }, skip: skip);
}
