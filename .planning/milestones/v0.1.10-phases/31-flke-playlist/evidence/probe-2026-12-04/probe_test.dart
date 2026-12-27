// Phase 31 / FLKE research probe (2026-12-04). Real libmpv only.
// Measures which `playlist` snapshot a synchronous read observes when it is
// issued right after un-awaited async playlist writes, and whether an
// in-flight dispatch item makes the interleaving deterministic.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

String _wav(Directory dir, String name) {
  const rate = 8000, bytesPerSample = 2;
  final dataBytes = rate * bytesPerSample; // 1 s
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

Future<Player> _idle() async {
  final p = Player(options: const {'vo': 'null', 'ao': 'null'});
  await p.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return p;
}

/// Back to idle `[a]` with synchronous (dispatch-locked) commands only.
void _reset(Player p, String a) {
  var n = (p.mpv.getProperty('playlist') as List).length;
  while (n-- > 0) {
    p.mpv.command(['playlist-remove', 0]);
  }
  p.mpv.command(['loadfile', a, 'append']);
}

List<Future<Object?>> _burst(Player p, String b, String c, String d) => [
  p.mpv.commandAsync(['loadfile', b, 'insert-at', 0]).result,
  p.mpv.commandAsync(['loadfile', c, 'append']).result,
  p.mpv.commandAsync(['loadfile', d, 'insert-at', 1]).result,
];

void _bump(Map<String, int> h, String k) => h[k] = (h[k] ?? 0) + 1;

void main() {
  late Directory tmp;
  late String a, b, c, d;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flke_probe');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('S slow-item candidate durations (sync calls, idle core)', () async {
    final p = await _idle();
    for (final prop in [
      'demuxer-lavf-list',
      'options',
      'option-info',
      'video-codecs',
      'audio-codecs',
      'protocols',
      'playlist',
    ]) {
      var sum = 0, max = 0;
      for (var i = 0; i < 15; i++) {
        final sw = Stopwatch()..start();
        p.mpv.getProperty(prop);
        final us = sw.elapsedMicroseconds;
        sum += us;
        if (us > max) max = us;
      }
      print('S get_property($prop): avg_us=${sum ~/ 15} max_us=$max');
    }
    await p.dispose();
  });

  test('A sync read right after an un-awaited async burst (Player.mpv)',
      () async {
    final p = await _idle();
    final hist = <String, int>{};
    var maxBurstUs = 0, maxReadUs = 0, sumBurst = 0, sumRead = 0, bad = 0;
    const k = 500;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      final sw = Stopwatch()..start();
      final burst = _burst(p, b, c, d);
      final tBurst = sw.elapsedMicroseconds;
      final snap = p.mpv.getProperty('playlist') as List;
      final tRead = sw.elapsedMicroseconds - tBurst;
      _bump(hist, 'len=${snap.length}');
      sumBurst += tBurst;
      sumRead += tRead;
      if (tBurst > maxBurstUs) maxBurstUs = tBurst;
      if (tRead > maxReadUs) maxReadUs = tRead;
      await Future.wait(burst);
      final after = p.mpv.getProperty('playlist') as List;
      if (_names(after).join(',') != 'b.wav,d.wav,a.wav,c.wav') {
        bad++;
        print('A iteration $i unexpected after=${_names(after)}');
      }
    }
    print('A K=$k hist=$hist burstEnqueue avg_us=${sumBurst ~/ k} '
        'max_us=$maxBurstUs syncRead avg_us=${sumRead ~/ k} max_us=$maxReadUs '
        'badAfter=$bad');
    await p.dispose();
  });

  test('C removeById as-is right after an un-awaited async burst', () async {
    final p = await _idle();
    final hist = <String, int>{};
    const k = 300;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      final seeded = p.mpv.getProperty('playlist') as List;
      final targetId = (seeded[0] as Map)['id'] as int;
      final burst = _burst(p, b, c, d);
      final removed = await p.removeById(targetId);
      await Future.wait(burst);
      final after = _names(p.mpv.getProperty('playlist'));
      _bump(hist, 'removed=$removed after=${after.join(',')}');
    }
    print('C K=$k outcomes=$hist');
    await p.dispose();
  });

  test('E ordered (async) read right after an un-awaited async burst',
      () async {
    final p = await _idle();
    final hist = <String, int>{};
    const k = 300;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      final burst = _burst(p, b, c, d);
      final snap = await p.mpv.getPropertyAsync('playlist') as List;
      _bump(hist, 'len=${snap.length}');
      await Future.wait(burst);
    }
    print('E K=$k hist=$hist');
    await p.dispose();
  });

  test('G Dart cache state right after await Future.wait(burst)', () async {
    final p = await _idle();
    final hist = <String, int>{};
    const k = 300;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      // Let the projection observe [a] first (as the original test does).
      await p.playlist.stream
          .firstWhere((l) => l.length == 1 && l.first.id != null)
          .timeout(const Duration(seconds: 5));
      final burst = _burst(p, b, c, d);
      await Future.wait(burst);
      _bump(hist, 'cacheLenAfterBarrier=${p.playlist.value.length}');
    }
    print('G K=$k hist=$hist');
    await p.dispose();
  });

  test(
      'H synchronous burst: Dart cache provably lags; removeById resolves '
      'live', () async {
    final p = await _idle();
    final hist = <String, int>{};
    const k = 200;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      await p.playlist.stream
          .firstWhere((l) => l.length == 1 && l.first.id != null)
          .timeout(const Duration(seconds: 5));
      final targetId = p.playlist.value[0].id!;
      p.mpv.command(['loadfile', b, 'insert-at', 0]);
      p.mpv.command(['loadfile', c, 'append']);
      p.mpv.command(['loadfile', d, 'insert-at', 1]);
      final cacheLen = p.playlist.value.length;
      final removed = await p.removeById(targetId);
      final after = _names(p.mpv.getProperty('playlist'));
      _bump(
        hist,
        'cacheLen=$cacheLen removed=$removed after=${after.join(',')}',
      );
    }
    print('H K=$k hist=$hist');
    await p.dispose();
  });

  test(
      'B2 margin item (async get_property demuxer-lavf-list) + burst + sync '
      'read', () async {
    final p = await _idle();
    final hist = <String, int>{};
    var maxUs = 0;
    const k = 300;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      final sw = Stopwatch()..start();
      final slow = p.mpv.getPropertyAsync('demuxer-lavf-list');
      final burst = _burst(p, b, c, d);
      final snap = p.mpv.getProperty('playlist') as List;
      final t = sw.elapsedMicroseconds;
      if (t > maxUs) maxUs = t;
      _bump(hist, 'len=${snap.length}');
      await Future.wait([...burst, slow]);
    }
    print('B2 K=$k hist=$hist max_enqueue+read_us=$maxUs');
    await p.dispose();
  });

  test('C2 margin item + burst + removeById (as-is product code)', () async {
    final p = await _idle();
    final hist = <String, int>{};
    const k = 300;
    for (var i = 0; i < k; i++) {
      _reset(p, a);
      final seeded = p.mpv.getProperty('playlist') as List;
      final targetId = (seeded[0] as Map)['id'] as int;
      final slow = p.mpv.getPropertyAsync('demuxer-lavf-list');
      final burst = _burst(p, b, c, d);
      final removed = await p.removeById(targetId);
      await Future.wait([...burst, slow]);
      final after = _names(p.mpv.getProperty('playlist'));
      _bump(hist, 'removed=$removed after=${after.join(',')}');
    }
    print('C2 K=$k outcomes=$hist');
    await p.dispose();
  });
}
