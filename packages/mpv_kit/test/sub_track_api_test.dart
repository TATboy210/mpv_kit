@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

const _srt = '''1
00:00:00,500 --> 00:00:01,500
One

2
00:00:02,500 --> 00:00:03,500
Two
''';

void main() {
  final skip = realBundleRequired();
  group('subtitle track metadata', () {
    late Directory dir;
    late Player player;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('subt39-tracer-');
      addTearDown(() => dir.deleteSync(recursive: true));
      player = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(player.dispose);
    });

    Future<List<MpvTrack>> subtitles(int count) async {
      final tracks = await until(
        player.tracks,
        (ts) => ts.where((t) => t.type == MpvTrackType.sub).length == count,
      );
      return tracks.where((t) => t.type == MpvTrackType.sub).toList();
    }

    test('external metadata reaches the track-list and projection', () async {
      await openAndWaitRestart(player, writeSilentWav(dir, 'carrier.wav'));
      await player.addSubtitle(
        writeTextFile(dir, 'ext.srt', _srt),
        title: 'Tracer 标题',
        lang: 'chi',
      );
      final raw = (player.mpv.getProperty('track-list') as List)
          .whereType<Map<String, Object?>>()
          .where((row) => row['type'] == 'sub')
          .single;
      final t = (await subtitles(1)).single;
      expect(raw['external'], isTrue);
      expect(raw['external-filename'], endsWith('ext.srt'));
      expect(t.id, raw['id']);
      expect(player.mpv.getProperty('sid'), t.id);
      expect(t.external, isTrue);
      expect(t.externalFilename, raw['external-filename']);
      expect(t.title, 'Tracer 标题');
      expect(t.lang, 'chi');
      expect(t.forced, isFalse);
      expect(t.image, isFalse);
      expect(t.forced, raw['forced']);
      expect(t.image, raw['image']);
    });

    test('lang without a title preserves the positional argument', () async {
      await openAndWaitRestart(player, writeSilentWav(dir, 'carrier.wav'));
      await player.addSubtitle(
        writeTextFile(dir, 'plain.srt', _srt),
        lang: 'eng',
      );
      final t = (await subtitles(1)).single;
      expect(t.lang, 'eng');
      // loadfile.c derives this title before sub-add applies overrides.
      expect(t.title, 'plain.srt');
    });

    test('auto leaves the first subtitle selected', () async {
      await openAndWaitRestart(player, writeSilentWav(dir, 'carrier.wav'));
      await player.addSubtitle(writeTextFile(dir, 'a.srt', _srt));
      final first = (await subtitles(1)).single;
      for (final name in ['b.srt', 'c.srt']) {
        await player.addSubtitle(writeTextFile(dir, name, _srt), select: false);
      }
      expect((await subtitles(3)).every((t) => t.external), isTrue);
      expect(player.mpv.getProperty('sid'), first.id);
    });

    test('embedded SRT has no external filename', () async {
      await openAndWaitRestart(
        player,
        embeddedFixture('embedded_srt.mkv', 102154),
      );
      final t = (await subtitles(1)).single;
      expect(t.external, isFalse);
      expect(t.externalFilename, isNull);
      expect(t.forced, isFalse);
      expect(t.image, isFalse);
    });
  }, skip: skip);
}
