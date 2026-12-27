// Phase 31 / FLKE research probe, part 5 (2026-12-04). Real libmpv only.
// Validates the recommended probe recipe at a conservative occupier size:
// slowCount async property reads keep the core inside dispatch items while
// the burst and the synchronous reads are issued.
//
// NOTE (post-run): the `occupierDone` flag / `occupierIncompleteAtRead`
// counter is VACUOUS — a `.then` callback can never run inside the
// synchronous stretch, so the counter is always `slowCount`. Do not reuse
// it as a non-vacuity check; the pre-burst snapshot itself is the proof.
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

List<String> _names(Object? node) => (node as List)
    .map((e) => ((e as Map)['filename'] as String)
        .split(Platform.pathSeparator)
        .last)
    .toList();

Future<T> _until<T>(MpvState<T> s, bool Function(T) ok) => ok(s.value)
    ? Future.value(s.value)
    : s.stream.firstWhere(ok).timeout(const Duration(seconds: 10));

Future<Player> _seeded(String a) async {
  final player = Player(options: const {'vo': 'null', 'ao': 'null'});
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  await player.insertAt(0, a);
  await _until(player.playlist, (l) => l.length == 1 && l.first.id != null);
  return player;
}

void _bump(Map<String, int> h, String k) => h[k] = (h[k] ?? 0) + 1;

void main() {
  late Directory tmp;
  late String a, b, c, d;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flke_probe5');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('Q1 occupier(200): both sync reads pre-burst; hazard demo', () async {
    const slowCount = 200, k = 20;
    final hist = <String, int>{};
    var maxUs = 0, occupierIncomplete = 0;
    final total = Stopwatch()..start();
    for (var i = 0; i < k; i++) {
      final p = await _seeded(a);
      final targetId = p.mpv.getProperty('playlist') as List;
      final id = (targetId[0] as Map)['id'] as int;
      var occupierDone = 0;
      final sw = Stopwatch()..start();
      final slow = <Future<Object?>>[
        for (var j = 0; j < slowCount; j++)
          p.mpv.getPropertyAsync('demuxer-lavf-list').then((v) {
            occupierDone++;
            return v;
          }),
      ];
      final burst = <Future<Object?>>[
        p.mpv.commandAsync(['loadfile', b, 'insert-at', 0]).result,
        p.mpv.commandAsync(['loadfile', c, 'append']).result,
        p.mpv.commandAsync(['loadfile', d, 'insert-at', 1]).result,
      ];
      // Exactly what removeById (as-is) does: snapshot, then per-index id.
      final snap = p.mpv.getProperty('playlist') as List;
      final index = snap.indexWhere((e) => (e as Map)['id'] == id);
      final perIndexId = p.mpv.tryGetProperty('playlist/$index/id');
      final t = sw.elapsedMicroseconds;
      if (t > maxUs) maxUs = t;
      if (occupierDone < slowCount) occupierIncomplete++;
      _bump(hist, 'snapLen=${snap.length} index=$index '
          'perIndexIdMatches=${perIndexId == id}');
      // Index-based removal landing after the queued burst.
      final remove = p.mpv.commandAsync(['playlist-remove', index]).result;
      await Future.wait([...burst, ...slow, remove]);
      final after = _names(p.mpv.getProperty('playlist'));
      _bump(hist, 'after=${after.join(',')}');
      await p.dispose();
    }
    // ignore: avoid_print
    print('Q1 K=$k slowCount=$slowCount hist=$hist '
        'occupierIncompleteAtRead=$occupierIncomplete max_enqueue+reads_us=$maxUs '
        'total_ms=${total.elapsedMilliseconds}');
  });

  test('Q3 occupier(200) + burst + real removeById (as-is product code)',
      () async {
    const slowCount = 200, k = 20;
    final hist = <String, int>{};
    for (var i = 0; i < k; i++) {
      final p = await _seeded(a);
      final id = p.playlist.value[0].id!;
      final slow = <Future<Object?>>[
        for (var j = 0; j < slowCount; j++)
          p.mpv.getPropertyAsync('demuxer-lavf-list'),
      ];
      final burst = <Future<void>>[p.insertAt(0, b), p.add(c), p.insertAt(1, d)];
      final removed = await p.removeById(id);
      await Future.wait([...burst, ...slow]);
      final after = _names(p.mpv.getProperty('playlist'));
      _bump(hist, 'removed=$removed after=${after.join(',')}');
      await p.dispose();
    }
    // ignore: avoid_print
    print('Q3 K=$k slowCount=$slowCount outcomes=$hist');
  });
}
