// Phase 31 / FLKE research probe, part 6 (2026-12-04). Real libmpv only.
// Compares occupier candidates by core-side work per Dart-side enqueue cost
// (the margin that makes the lock-first interleaving deterministic), on a
// raw Mpv (no Player observers).
//
// NOTE (post-run): test "U" below is INVALID — its restore step removed one
// entry too many, so the baseline drifted and `count == n` was false for a
// reason unrelated to scheduling. The shuffle-occupier result that counts
// is probe7 (test "V": 12/12 pre-burst with N=20000). Test "T" is valid.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

String _wav(Directory dir, String name) {
  const rate = 8000, bytesPerSample = 2;
  final dataBytes = rate * bytesPerSample;
  final b = ByteData(44 + dataBytes);
  void tag(int offset, String s) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(offset + i, s.codeUnitAt(i));
    }
  }
  tag(0, 'RIFF');
  b.setUint32(4, 36 + dataBytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little);
  b.setUint32(28, rate * bytesPerSample, Endian.little);
  b.setUint16(32, bytesPerSample, Endian.little);
  b.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  b.setUint32(40, dataBytes, Endian.little);
  final path = '${dir.path}${Platform.pathSeparator}$name';
  File(path).writeAsBytesSync(b.buffer.asUint8List());
  return path;
}

Future<Mpv> _idleMpv() async {
  final m = Mpv.create(options: const {'vo': 'null', 'ao': 'null'});
  await m.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return m;
}

void main() {
  late Directory tmp;
  late String a, b, c, d;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flke_probe6');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('T occupier candidates on raw Mpv', () async {
    for (final n in [2000, 20000, 100000]) {
      final m = await _idleMpv();
      final m3u = File('${tmp.path}${Platform.pathSeparator}big-$n.m3u')
        ..writeAsStringSync(List.filled(n, a).join('\n'));
      m.command(['loadlist', m3u.path, 'replace']);
      expect(m.getProperty('playlist-count'), n);
      // Warm-up, then sync timing = pure core-side work.
      m.command(['playlist-shuffle']);
      var sum = 0, max = 0;
      for (var i = 0; i < 5; i++) {
        final sw = Stopwatch()..start();
        m.command(['playlist-shuffle']);
        final us = sw.elapsedMicroseconds;
        sum += us;
        if (us > max) max = us;
      }
      // ignore: avoid_print
      print('T shuffle N=$n sync avg_us=${sum ~/ 5} max_us=$max');
      m.dispose();
    }

    // demuxer-lavf-list as async items: Dart enqueue time vs completion.
    final m = await _idleMpv();
    for (final k in [20, 200]) {
      var enqSum = 0, wallSum = 0;
      for (var r = 0; r < 3; r++) {
        final sw = Stopwatch()..start();
        final f = <Future<Object?>>[
          for (var j = 0; j < k; j++) m.getPropertyAsync('demuxer-lavf-list'),
        ];
        final enq = sw.elapsedMicroseconds;
        await Future.wait(f);
        enqSum += enq;
        wallSum += sw.elapsedMicroseconds;
      }
      // ignore: avoid_print
      print('T demuxer-lavf-list x$k: dartEnqueue avg_us=${enqSum ~/ 3} '
          'wall avg_us=${wallSum ~/ 3} (last iteration includes decode)');
      // Re-measure wall with replies ignored (no Dart decode of the node).
      final sw = Stopwatch()..start();
      final f = <Future<Object?>>[
        for (var j = 0; j < k; j++)
          m.getPropertyAsync('demuxer-lavf-list').then((v) => v == null),
      ];
      final enq = sw.elapsedMicroseconds;
      // Completion of the last reply is observed through the event stream.
      await Future.wait(f);
      // ignore: avoid_print
      print('T   (decoded) dartEnqueue_us=$enq wall_us=${sw.elapsedMicroseconds}');
    }
    m.dispose();
  });

  test('U shuffle-occupier + burst + sync read (raw Mpv, playlist-count)',
      () async {
    const n = 20000, k = 20;
    final m = await _idleMpv();
    final m3u = File('${tmp.path}${Platform.pathSeparator}big-u.m3u')
      ..writeAsStringSync(List.filled(n, a).join('\n'));
    m.command(['loadlist', m3u.path, 'replace']);
    expect(m.getProperty('playlist-count'), n);
    final hist = <String, int>{};
    var maxUs = 0;
    for (var i = 0; i < k; i++) {
      var occupierDone = false;
      final sw = Stopwatch()..start();
      final slow = m
          .commandAsync(['playlist-shuffle'])
          .result
          .then((v) {
            occupierDone = true;
            return v;
          })
          .catchError((_) => null);
      final burst = <Future<Object?>>[
        m.commandAsync(['loadfile', b, 'insert-at', 0]).result,
        m.commandAsync(['loadfile', c, 'append']).result,
        m.commandAsync(['loadfile', d, 'insert-at', 1]).result,
      ];
      final count = m.getProperty('playlist-count');
      final t = sw.elapsedMicroseconds;
      if (t > maxUs) maxUs = t;
      final key = 'count==n:${count == n} occupierDoneAtRead:$occupierDone';
      hist[key] = (hist[key] ?? 0) + 1;
      await Future.wait([...burst, slow]);
      // Restore n entries with synchronous commands.
      m.command(['playlist-remove', 0]);
      m.command(['playlist-remove', 0]);
      final last = m.getProperty('playlist-count') as int;
      m.command(['playlist-remove', last - 1]);
      m.command(['playlist-remove', last - 2]);
    }
    // ignore: avoid_print
    print('U K=$k N=$n hist=$hist max_enqueue+read_us=$maxUs');
    m.dispose();
  });
}
