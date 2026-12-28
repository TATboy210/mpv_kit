// Real-libmpv P0 preconditions for the Phase 38 subtitle probes (headless,
// vo=null, ao=null).
// Fails loudly if libmpv cannot be loaded (no silent skip).
@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

void main() {
  final skip = realBundleRequired();
  late Directory tmp;
  setUpAll(
    () => tmp = Directory.systemTemp.createTempSync('mpv_kit_subprobe_p0'),
  );
  tearDownAll(() => tmp.deleteSync(recursive: true));

  group('P0 preconditions', () {
    late Player player;
    setUp(() => player = Player(options: const {'vo': 'null', 'ao': 'null'}));
    tearDown(() => player.dispose());

    test('(a) mpv-version is the pinned 0.42.0 build', () {
      final version = player.mpv.getPropertyString('mpv-version');
      expect(
        version,
        contains('0.42.0'),
        reason:
            'not the pinned bundle — two libmpv-2.dll builds exist on this '
            'machine (38-RESEARCH Pitfall 2)',
      );
      probeRow('subi-p0-1', {'probe': 'mpv-version', 'version': version});
    });

    test('(b1) default keep-open sets the user pause flag at EOF', () async {
      final keepOpenPause = player.mpv.getPropertyString('keep-open-pause');
      expect(
        keepOpenPause,
        'yes',
        reason: 'keep-open-pause is not at the mpv default on this core',
      );
      final wav = writeSilentWav(tmp, 'eof-default.wav', seconds: 1);
      await openAndWaitRestart(player, wav, play: true);
      await until(player.completed, (c) => c);
      // The flag lands after eof-reached, once the audio output has drained
      // (playloop.c:1005-1008): wait for the observed change, never read once.
      await until(player.paused, (p) => p);
      final pauseAtEof = player.mpv.getPropertyString('pause');
      expect(
        pauseAtEof,
        'yes',
        reason: 'default keep-open did not set pause at EOF (Pitfall 5)',
      );
      probeRow('subi-p0-1', {
        'probe': 'keep-open-default',
        'keepOpenPause': keepOpenPause,
        'pauseAtEof': pauseAtEof,
      });
    });

    test('(b2) keep-open-pause: no leaves pause unset at EOF', () async {
      final p = Player(
        options: const {'vo': 'null', 'ao': 'null', 'keep-open-pause': 'no'},
      );
      addTearDown(p.dispose);
      final keepOpenPause = p.mpv.getPropertyString('keep-open-pause');
      expect(
        keepOpenPause,
        'no',
        reason:
            'keep-open-pause: no was not applied — the ROUT-05 evasion is '
            'unproven (U1)',
      );
      final wav = writeSilentWav(tmp, 'eof-no.wav', seconds: 1);
      await openAndWaitRestart(p, wav, play: true);
      await until(p.completed, (c) => c);
      final pauseAtEof = p.mpv.getPropertyString('pause');
      expect(
        pauseAtEof,
        'no',
        reason: 'pause was set at EOF despite keep-open-pause: no (U1)',
      );
      // Negative half of the same measurement: in the default configuration
      // the flag flips some time after eof-reached, so one read proves
      // nothing on its own — watch the observed flag for a bounded window.
      final flipped = await p.paused.stream
          .firstWhere((v) => v)
          .timeout(const Duration(seconds: 2))
          .then<bool>((_) => true, onError: (Object _) => false);
      expect(
        flipped,
        isFalse,
        reason:
            'pause flipped to yes within 2 s after EOF despite '
            'keep-open-pause: no (U1)',
      );
      probeRow('subi-p0-1', {
        'probe': 'keep-open-no',
        'keepOpenPause': keepOpenPause,
        'pauseAtEof': pauseAtEof,
      });
    });

    test('(c) vo=null: paused exact seek, then sub-text is readable', () async {
      final wav = writeSilentWav(tmp, 'subtext.wav', seconds: 10);
      // The path keeps the platform separators: this pins that sub-add takes
      // a native-separator path.
      final ass = writeOverlapAss(tmp);
      await openAndWaitRestart(player, wav, play: false);
      await player.addSubtitle(ass);
      await until(
        player.tracks,
        (l) => l.any((t) => t.type == MpvTrackType.sub && t.selected),
      );
      await seekAndWaitRestart(player, const Duration(seconds: 3));
      final lines = subTextLines(player);
      expect(
        lines,
        greaterThanOrEqualTo(1),
        reason:
            'sub-text is empty after a paused exact seek under vo=null (U2) '
            '— the pull property cannot serve as the probe observable',
      );
      probeRow('subi-p0-1', {'probe': 'vo-null-subtext', 'lines': lines});
    });
  }, skip: skip);
}
