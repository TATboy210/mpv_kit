@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

// 39-02: all three native paths survived verbatim. No URL normalization.
void main() {
  final skip = realBundleRequired();
  late Player player;
  late Directory dir;
  late String wav;
  void setup() {
    final root = Directory.systemTemp.createTempSync('subt39-path-');
    addTearDown(() => root.deleteSync(recursive: true));
    dir = createAwkwardPathDir(root);
    player = Player(options: const {'vo': 'null', 'ao': 'null'});
    addTearDown(player.dispose);
    wav = writeSilentWav(root, 'carrier.wav');
  }

  group('external paths', () {
    setUp(setup);
    for (final name in ['a b.srt', '字幕.srt', '100%20.srt']) {
      test(name, () async {
        final path = writeSequentialSrt(dir, name);
        await openAndWaitRestart(player, wav);
        await player.addSubtitle(path);
        bool external(MpvTrack t) => t.type == MpvTrackType.sub && t.external;
        final tracks = await until(player.tracks, (ts) => ts.any(external));
        final sub = tracks.singleWhere(external);
        expect(sub.externalFilename, path);
        expect(player.mpv.getProperty('sid'), sub.id);
        await seekAndWaitRestart(player, const Duration(seconds: 1));
        expect(player.mpv.getPropertyString('sub-text'), contains('one'));
      });
    }
  }, skip: skip);

  group('cached flag', () {
    setUp(setup);
    test('cached reuses a path and select appends', () async {
      final path = writeSequentialSrt(dir, '字幕.srt');
      await openAndWaitRestart(player, wav);
      Future<void> add(String mode) async {
        await player.mpv.commandAsync(['sub-add', path, mode]).result;
      }

      int count() => (player.mpv.getProperty('track-list') as List)
          .whereType<Map<String, Object?>>()
          .where((t) => t['type'] == 'sub' && t['external'] == true)
          .length;
      await add('select');
      final first = player.mpv.getProperty('sid');
      expect(count(), 1);
      await add('cached');
      expect(count(), 1);
      expect(player.mpv.getProperty('sid'), first);
      await add('select');
      expect(count(), 2);
    });
  }, skip: skip);

  group('dispose and open transitions', () {
    setUp(setup);
    final rejected = anyOf(isA<StateError>(), isA<MpvException>());
    test('commands after dispose fail safely', () async {
      final path = writeSequentialSrt(dir, 'a.srt');
      await player.dispose();
      for (final command in <Future<void> Function()>[
        () => player.addSubtitle(path),
        () async => player.removeSubtitle(1),
        () async {
          await player.reloadSubtitle(1);
        },
        () => player.rescanExternalFiles(),
      ]) {
        await expectLater(Future<void>.sync(command), throwsA(rejected));
      }
    });
    test('adding before restart leaves the player usable', () async {
      final path = writeSequentialSrt(dir, 'a.srt');
      await player.open(wav, play: false);
      try {
        await player.addSubtitle(path);
      } on Object catch (error) {
        expect(error, rejected);
      }
      await openAndWaitRestart(player, wav);
      expect(player.mpv.getProperty('time-pos'), isA<num>());
    });
  }, skip: skip);
}
