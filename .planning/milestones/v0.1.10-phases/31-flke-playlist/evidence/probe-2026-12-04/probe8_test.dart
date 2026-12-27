// Phase 31 / FLKE research probe, part 8 (2026-12-04): core-side duration
// of one occupier item, measured as the gap between two back-to-back
// lock-first synchronous reads issued behind N queued occupier items.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

Future<Mpv> _idleMpv() async {
  final m = Mpv.create(options: const {'vo': 'null', 'ao': 'null'});
  await m.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return m;
}

void main() {
  test('W occupier item duration', () async {
    final m = await _idleMpv();
    // Warm-up.
    await Future.wait([for (var j = 0; j < 50; j++) m.getPropertyAsync('demuxer-lavf-list')]);
    for (final n in [50, 200]) {
      final rows = <String>[];
      for (var r = 0; r < 6; r++) {
        final sw = Stopwatch()..start();
        final f = <Future<Object?>>[
          for (var j = 0; j < n; j++) m.getPropertyAsync('demuxer-lavf-list'),
        ];
        final tEnq = sw.elapsedMicroseconds;
        m.getProperty('playlist-count');
        final tR1 = sw.elapsedMicroseconds;
        m.getProperty('playlist-count');
        final tR2 = sw.elapsedMicroseconds;
        m.getProperty('playlist-count');
        final tR3 = sw.elapsedMicroseconds;
        await Future.wait(f);
        rows.add('r=$r tEnq=$tEnq tR1=$tR1 tR2=$tR2 tR3=$tR3 '
            'wall=${sw.elapsedMicroseconds}');
      }
      // ignore: avoid_print
      print('W n=$n\n${rows.join('\n')}');
    }
    m.dispose();
  });
}
