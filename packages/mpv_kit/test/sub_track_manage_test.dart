@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

void main() {
  final skip = realBundleRequired();
  late Player player;
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('subt39-manage-');
    addTearDown(() => dir.deleteSync(recursive: true));
    player = Player(options: const {'vo': 'null', 'ao': 'null'});
    addTearDown(player.dispose);
  });

  String srt(String name) => writeTextFile(
    dir,
    '$name.srt',
    '1\n00:00:00,500 --> 00:00:01,500\n$name\n\n',
  );

  Future<void> open() =>
      openAndWaitRestart(player, writeSilentWav(dir, 'carrier.wav'));

  Future<List<MpvTrack>> subtitles(int count) async {
    final ts = await until(
      player.tracks,
      (l) => l.where((t) => t.type == MpvTrackType.sub).length == count,
    );
    return ts.where((t) => t.type == MpvTrackType.sub).toList();
  }

  Future<(int, int)> pair({bool duplicate = false}) async {
    await open();
    final a = srt('a');
    await player.addSubtitle(a);
    await player.addSubtitle(duplicate ? a : srt('b'), select: false);
    final tracks = await subtitles(2);
    await until(player.subtitleTrack, (id) => id == tracks.first.id);
    return (tracks.first.id, tracks.last.id);
  }

  Future<int> embedded() async {
    await openAndWaitRestart(
      player,
      embeddedFixture('embedded_srt.mkv', 102154),
    );
    return (await subtitles(1)).single.id;
  }

  final notExternal = throwsA(
    isA<StateError>().having(
      (e) => e.message,
      'message',
      contains('not external'),
    ),
  );

  group('removeSubtitle', () {
    test('removing another track preserves the primary selection', () async {
      final (a, b) = await pair();
      player.removeSubtitle(b);
      expect((await subtitles(1)).single.id, a);
      expect(player.mpv.getProperty('sid'), a);
    });

    test('removing the current track updates both projections', () async {
      final (a, b) = await pair();
      player.selectTrack(MpvTrackType.sub, b);
      await until(player.subtitleTrack, (v) => v == b);
      player.removeSubtitle(b);
      expect((await subtitles(1)).single.id, a);
      final sid = player.mpv.getProperty('sid');
      expect(sid, anyOf(a, false, 'no'));
      final expected = sid is int ? sid : null;
      await until(player.subtitleTrack, (v) => v == expected);
      expect(player.subtitleTrack.value, expected);
    });

    test('embedded tracks are rejected and remain available', () async {
      final id = await embedded();
      expect(() => player.removeSubtitle(id), notExternal);
      expect((await subtitles(1)).single.id, id);
    });

    test('unknown and already removed ids are rejected', () async {
      final (_, b) = await pair();
      expect(() => player.removeSubtitle(9999), throwsStateError);
      player.removeSubtitle(b);
      expect(() => player.removeSubtitle(b), throwsStateError);
    });
  }, skip: skip);

  Map<String, Object?> rawSubtitle(int id) =>
      (player.mpv.getProperty('track-list') as List<Object?>)
          .whereType<Map<String, Object?>>()
          .singleWhere((row) => row['type'] == 'sub' && row['id'] == id);

  group('reloadSubtitle', () {
    test('returns the selected track even when its id is reused', () async {
      await open();
      await player.addSubtitle(srt('a'), title: 'Custom');
      final original = (await subtitles(1)).single;
      final secondary = player.mpv.getProperty('secondary-sid');
      final id = await player.reloadSubtitle();
      final current = rawSubtitle(id);
      expect(current['external-filename'], original.externalFilename);
      expect(player.mpv.getProperty('sid'), id);
      expect(player.mpv.getProperty('secondary-sid'), secondary);
      await until(player.subtitleTrack, (value) => value == id);
      probeRow('subt-reload-1', {
        'beforeId': original.id,
        'afterId': id,
        'titleBefore': original.title,
        'titleAfter': current['title'],
      });
    });

    test('reloading an unselected track preserves both selections', () async {
      final (a, b) = await pair();
      final filename = rawSubtitle(a)['external-filename'];
      player.selectTrack(MpvTrackType.sub, b);
      await until(player.subtitleTrack, (v) => v == b);
      final secondary = player.mpv.getProperty('secondary-sid');
      final id = await player.reloadSubtitle(a);
      expect(rawSubtitle(id)['external-filename'], filename);
      expect(player.mpv.getProperty('sid'), b);
      expect(player.mpv.getProperty('secondary-sid'), secondary);
    });

    test('reloading the secondary track restores its new id', () async {
      final (a, b) = await pair();
      player.mpv.setProperty('secondary-sid', b);
      expect(player.mpv.getProperty('secondary-sid'), b);
      final main = await player.reloadSubtitle(a);
      expect(player.mpv.getProperty('sid'), main);
      expect(player.mpv.getProperty('secondary-sid'), b);
      final secondary = await player.reloadSubtitle(b);
      expect(rawSubtitle(secondary)['external-filename'], endsWith('b.srt'));
      expect(player.mpv.getProperty('sid'), main);
      expect(player.mpv.getProperty('secondary-sid'), secondary);
      probeRow('subt-reload-1', {
        'primaryBefore': a,
        'primaryAfter': main,
        'secondaryBefore': b,
        'secondaryAfter': secondary,
      });
    });

    test('the last matching filename identifies the re-added track', () async {
      final (a, b) = await pair(duplicate: true);
      final id = await player.reloadSubtitle(a);
      final remain = rawSubtitle(b);
      expect(id, isNot(b));
      expect(rawSubtitle(id)['external-filename'], remain['external-filename']);
      expect(player.mpv.getProperty('sid'), id);
    });

    test('disabled stays disabled and implicit reload is rejected', () async {
      final (a, _) = await pair();
      player.selectTrack(MpvTrackType.sub, null);
      await until(player.subtitleTrack, (v) => v == null);
      await expectLater(player.reloadSubtitle(), throwsStateError);
      await player.reloadSubtitle(a);
      expect(player.mpv.getProperty('sid'), anyOf(false, 'no'));
      await until(player.subtitleTrack, (v) => v == null);
    });

    test('embedded subtitles are rejected without removing them', () async {
      final id = await embedded();
      await expectLater(player.reloadSubtitle(id), notExternal);
      expect(rawSubtitle(id)['external'], isFalse);
    });

    test('unknown ids are rejected', () async {
      await open();
      await expectLater(player.reloadSubtitle(9999), throwsStateError);
    });
  }, skip: skip);

  group('rescanExternalFiles', () {
    for (final keep in [true, false]) {
      test('keepSelection=$keep discovers newly added subtitles', () async {
        await open();
        await player.addSubtitle(srt('b'));
        final manual = (await subtitles(1)).single.id;
        srt('carrier');
        if (keep) {
          await player.rescanExternalFiles();
        } else {
          await player.rescanExternalFiles(keepSelection: false);
        }
        final rows = await subtitles(2);
        expect(
          rows.any(
            (row) => row.externalFilename?.endsWith('carrier.srt') == true,
          ),
          isTrue,
        );
        final sid = player.mpv.getProperty('sid');
        if (keep) {
          expect(sid, manual);
        } else {
          probeRow('subt-rescan-1', {
            'sidAfter': sid,
            'changed': sid != manual,
          });
          player.selectTrack(MpvTrackType.sub, manual);
        }
      });
    }
  }, skip: skip);
}
