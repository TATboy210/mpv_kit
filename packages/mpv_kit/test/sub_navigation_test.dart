@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

void main() {
  final skip = realBundleRequired();
  group('subtitle navigation', () {
    late Directory dir;
    late Player p;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('subt39-nav-');
      addTearDown(() => dir.deleteSync(recursive: true));
      p = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(p.dispose);
    });

    Future<int> start() async {
      await openAndWaitRestart(p, writeSilentWav(dir, 'carrier.wav'));
      await p.addSubtitle(writeSequentialSrt(dir, 'seq.srt'));
      final track = await until(p.subtitleTrack, (id) => id != null);
      await seekAndWaitRestart(p, const Duration(milliseconds: 1200));
      return track!;
    }

    num pos() => p.mpv.getProperty('time-pos') as num;
    num delay() => p.mpv.getProperty('sub-delay') as num;

    Future<void> jump(int n) async {
      final restart = p.mpv.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(probeTimeout);
      restart.ignore();
      expect(await p.seekToSubtitle(n), MpvSubtitleNavigationResult.requested);
      await restart;
    }

    test('sub-seek moves playback in either direction', () async {
      await start();
      final before = pos();
      await jump(1);
      expect(pos(), greaterThan(before));
      expect(pos(), inInclusiveRange(2, 2.25));
      expect(p.mpv.getPropertyString('sub-text'), 'two');
      await jump(-1);
      expect(pos(), lessThan(before));
      expect(p.mpv.getPropertyString('sub-text'), 'one');
    });

    test('sub-step changes delay without moving playback', () async {
      await start();
      final before = pos(), oldDelay = delay();
      expect(await p.stepSubtitle(1), MpvSubtitleNavigationResult.requested);
      expect(delay(), isNot(oldDelay));
      expect(pos(), closeTo(before, 0.05));
      probeRow('subt-nav-1', {
        'probe': 'step',
        'delayBefore': oldDelay,
        'delayAfter': delay(),
        'posBefore': before,
        'posAfter': pos(),
      });
    });

    test('no track leaves delay and position untouched', () async {
      final id = await start();
      p.removeSubtitle(id);
      await until(p.subtitleTrack, (id) => id == null);
      final before = pos(), oldDelay = delay();
      expect(
        await p.seekToSubtitle(1),
        MpvSubtitleNavigationResult.noSubtitleTrack,
      );
      expect(
        await p.stepSubtitle(1),
        MpvSubtitleNavigationResult.noSubtitleTrack,
      );
      expect(delay(), oldDelay);
      expect(pos(), before);
    });

    test('idle has no playback time, loading enables navigation', () async {
      expect(
        await p.seekToSubtitle(1),
        MpvSubtitleNavigationResult.noPlaybackTime,
      );
      expect(
        await p.stepSubtitle(1),
        MpvSubtitleNavigationResult.noPlaybackTime,
      );
      await start();
      await jump(1);
    });

    test('subtitleAssText is absent on gaps and after removal', () async {
      final id = await start();
      expect(p.subtitleAssText, contains('one'));
      await seekAndWaitRestart(p, const Duration(seconds: 7));
      expect(p.subtitleAssText, isNull);
      p.removeSubtitle(id);
      expect(p.subtitleAssText, isNull);
    });

    for (final n in [0, 1, -1, 100]) {
      test('observe sub-step and sub-seek count $n', () async {
        await start();
        for (final step in [true, false]) {
          final r = await (step ? p.stepSubtitle(n) : p.seekToSubtitle(n));
          probeRow('subt-nav-1', {
            'probe': 'boundary',
            'command': step ? 'step' : 'seek',
            'count': n,
            'result': r.name,
            'timePosAtReply': pos(),
            'subDelay': delay(),
          });
          if (step) {
            p.setSubtitleDelay(Duration.zero);
            await seekAndWaitRestart(p, const Duration(milliseconds: 1200));
          }
        }
      });
    }
  }, skip: skip);
}
