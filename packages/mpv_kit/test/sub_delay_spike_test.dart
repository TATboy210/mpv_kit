@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

void _row(String probe, Map<String, Object?> data) =>
    probeRow('subt-delay-1', {'probe': probe, ...data});

void main() {
  final skip = realBundleRequired();
  test(
    'record subtitle delay and stepping observations',
    () async {
      stdout.encoding = utf8;
      final dir = Directory.systemTemp.createTempSync('subt39-delay-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final player = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(player.dispose);
      _row('self', {
        'pid': pid,
        'libmpv': Platform.environment['MPV_KIT_LIBMPV_PATH'],
        'dart': Platform.version,
        'carrier': 'WAV 8 kHz mono, 8 s',
        'frameSize': null,
      });

      final a = writeSilentWav(dir, 'a.wav');
      final b = writeSilentWav(dir, 'b.wav');
      final path = writeSequentialSrt(dir, 'seq.srt');
      final m = player.mpv;
      Future<void> attach() async {
        await player.addSubtitle(path);
        await until(
          player.tracks,
          (ts) => ts.any((t) => t.type == MpvTrackType.sub && t.selected),
        );
      }

      Future<({String text, double? start})> readAt(int millis) async {
        await seekAndWaitRestart(player, Duration(milliseconds: millis));
        return (
          text: m.getPropertyString('sub-text') ?? '',
          start: subStartEnd(player)?.start,
        );
      }

      await openAndWaitRestart(player, a);
      await attach();
      player.setSubtitleDelay(Duration.zero);
      final before = await readAt(1200);
      player.setSubtitleDelay(const Duration(milliseconds: 500));
      final delay = m.getProperty('sub-delay');
      final after = await readAt(1200);
      final early = await readAt(300);
      // 1.2 s overlaps the original and delayed intervals. Check a point
      // past the undelayed end as well to rule out an unchanged timeline.
      final late = await readAt(1700);
      final direction = switch ((before.text, early.text, late.text)) {
        ('one', '', 'one') => 'later',
        ('one', 'one', _) => 'earlier',
        _ => 'undetermined',
      };
      _row('sign', {
        'textBefore': before.text, 'startBefore': before.start,
        'propertyValue': delay,
        'textAfter': after.text,
        'startAfter': after.start,
        'textAt300ms': early.text, 'textAt1700ms': late.text,
        'direction': direction,
        // dec_sub.c maps media PTS to subtitle PTS by subtracting delay.
        'sourceCrossCheck': direction == 'later',
      });
      await openAndWaitRestart(player, b);
      final second = m.getProperty('sub-delay');
      await openAndWaitRestart(player, a);
      _row('cross-open', {
        'afterSecondOpen': second,
        'afterReopenFirst': m.getProperty('sub-delay'),
      });
      await attach();

      for (final us in [1234567, -250000]) {
        final old = player.subtitleDelay.value;
        player.setSubtitleDelay(Duration(microseconds: us));
        final seconds = m.getProperty('sub-delay');
        Duration? state;
        try {
          state = await until(player.subtitleDelay, (d) => d != old);
        } on TimeoutException {
          // Record a missing projection without asserting a test outcome.
        }
        _row('state-roundtrip', {
          'requestedMicros': us,
          'stateMicros': state?.inMicroseconds,
          'propertySeconds': seconds,
          'roundTripExact': state?.inMicroseconds == us,
        });
      }
      player.setSubtitleDelay(Duration.zero);
      await readAt(1200);
      final delayBefore = m.getProperty('sub-delay');
      final pos = m.getProperty('time-pos');
      String? error;
      try {
        await m.commandAsync(['sub-step', '1']).result;
      } on MpvException catch (e) {
        error = e.message;
      }
      _row('step-moves-delay', {
        'delayBefore': delayBefore,
        'delayAfter': m.getProperty('sub-delay'),
        'timePosBefore': pos,
        'timePosAfter': m.getProperty('time-pos'),
        'error': error,
      });
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
