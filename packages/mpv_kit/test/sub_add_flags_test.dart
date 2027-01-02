@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

void main() {
  final skip = realBundleRequired();
  group('sub-add flags', () {
    late Directory dir;
    late Player p;
    late String a, b;
    late int first;
    setUp(() async {
      dir = Directory.systemTemp.createTempSync('subt39-mode-');
      addTearDown(() => dir.deleteSync(recursive: true));
      p = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(p.dispose);
      a = writeSequentialSrt(dir, 'a.srt');
      b = writeSequentialSrt(dir, 'b.srt');
      await openAndWaitRestart(p, writeSilentWav(dir, 'carrier.wav'));
      await p.addSubtitle(a, title: 'Original', lang: 'eng');
      first = p.mpv.getProperty('sid') as int;
      await until(p.subtitleTrack, (id) => id == first);
    });

    List<MpvTrack> rows() => (p.mpv.getProperty('track-list') as List)
        .whereType<Map<String, Object?>>()
        .map(MpvTrack.fromNode)
        .where((t) => t.type == MpvTrackType.sub)
        .toList();

    test('legacy select and auto retain their behavior', () async {
      expect(rows().single.id, first);
      await p.addSubtitle(b, select: false);
      expect(rows(), hasLength(2));
      expect(p.mpv.getProperty('sid'), first);
      await p.addSubtitle(a);
      expect(rows(), hasLength(3));
      expect(p.mpv.getProperty('sid'), isNot(first));
    });

    test('cached reselects without overwriting title or language', () async {
      p.selectTrack(MpvTrackType.sub, null);
      await p.addSubtitle(
        a,
        mode: MpvSubtitleAddMode.cached,
        title: 'X',
        lang: 'yue',
      );
      final row = rows().single;
      expect(row.id, first);
      expect(row.title, 'Original');
      expect(row.lang, 'eng');
      expect(p.mpv.getProperty('sid'), first);
    });

    test('explicit cached takes precedence over select false', () async {
      await p.addSubtitle(b, select: false);
      final second = rows().last.id;
      expect(second, isNot(first));
      await p.addSubtitle(b, select: false, mode: MpvSubtitleAddMode.cached);
      expect(rows(), hasLength(2));
      expect(p.mpv.getProperty('sid'), second);
    });

    test('auto does not change the selected track', () async {
      await p.addSubtitle(b, mode: MpvSubtitleAddMode.auto);
      expect(rows(), hasLength(2));
      expect(p.mpv.getProperty('sid'), first);
    });

    test('cached miss loads and selects, preserving the lang slot', () async {
      await p.addSubtitle(b, lang: 'eng', mode: MpvSubtitleAddMode.cached);
      final row = rows().last;
      expect(row.id, isNot(first));
      expect(p.mpv.getProperty('sid'), row.id);
      expect(row.lang, 'eng');
      expect(row.title, 'b.srt');
    });
  }, skip: skip);
}
