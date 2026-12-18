// Phase 31 / FLKE research probe, part 2 (2026-12-04). Real libmpv only.
// C0/A0 reproduce the original test's exact precondition on a fresh player;
// B3 widens the margin with several slow dispatch items; D measures a lone
// synchronous read on an idle core (run separately: a hang would block).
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

/// Exactly the original test's player setup (playlist_test.dart:64-71).
Future<Player> _newIdlePlayer() async {
  final player = Player(options: const {'vo': 'null', 'ao': 'null'});
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return player;
}

void _bump(Map<String, int> h, String k) => h[k] = (h[k] ?? 0) + 1;

void main() {
  late Directory tmp;
  late String a, b, c, d;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flke_probe2');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('C0 original test sequence on a fresh player, repeated', () async {
    const which = String.fromEnvironment('PROBE', defaultValue: 'C0');
    final hist = <String, int>{};
    const k = 200;
    for (var i = 0; i < k; i++) {
      // Same sequence as playlist_test.dart 'coalesced property events'.
      final player = await _newIdlePlayer();
      await player.insertAt(0, a);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final targetId = seeded.first.id!;
      final sw = Stopwatch()..start();
      final burst = <Future<void>>[
        player.insertAt(0, b),
        player.add(c),
        player.insertAt(1, d),
      ];
      final removed = await player.removeById(targetId);
      await Future.wait(burst);
      final elapsedMs = sw.elapsedMilliseconds;
      if (which == 'C0') {
        final after = _names(player.mpv.getProperty('playlist'));
        _bump(hist, 'removed=$removed after=${after.join(',')}');
      } else {
        // A0: only the first synchronous read, issued by the test itself.
        await player.dispose();
        final p2 = await _newIdlePlayer();
        await p2.insertAt(0, a);
        await _until(p2.playlist, (l) => l.length == 1 && l.first.id != null);
        final burst2 = <Future<void>>[
          p2.insertAt(0, b),
          p2.add(c),
          p2.insertAt(1, d),
        ];
        final snap = p2.mpv.getProperty('playlist') as List;
        _bump(hist, 'firstReadLen=${snap.length}');
        await Future.wait(burst2);
        await p2.dispose();
      }
      if (i % 50 == 0) {
        // ignore: avoid_print
        print('$which progress $i elapsedMs=$elapsedMs');
      }
      await player.dispose();
    }
    // ignore: avoid_print
    print('$which K=$k outcomes=$hist');
  });

  test('B3 margin: N slow async reads + burst + sync read (Player.mpv)',
      () async {
    final p = await _newIdlePlayer();
    await p.insertAt(0, a);
    await _until(p.playlist, (l) => l.length == 1 && l.first.id != null);
    final hist = <String, int>{};
    var maxUs = 0;
    const k = 200, slowCount = 20;
    for (var i = 0; i < k; i++) {
      final sw = Stopwatch()..start();
      final slow = <Future<Object?>>[
        for (var j = 0; j < slowCount; j++) p.mpv.getPropertyAsync('demuxer-lavf-list'),
      ];
      final burst = <Future<Object?>>[
        p.mpv.commandAsync(['loadfile', b, 'insert-at', 0]).result,
        p.mpv.commandAsync(['loadfile', c, 'append']).result,
        p.mpv.commandAsync(['loadfile', d, 'insert-at', 1]).result,
      ];
      final snap = p.mpv.getProperty('playlist') as List;
      final t = sw.elapsedMicroseconds;
      if (t > maxUs) maxUs = t;
      _bump(hist, 'len=${snap.length}');
      await Future.wait([...burst, ...slow]);
      // Restore [a] with synchronous commands (no event-loop turn needed).
      p.mpv.command(['playlist-remove', 0]);
      p.mpv.command(['playlist-remove', 0]);
      p.mpv.command(['playlist-remove', 0]);
      p.mpv.command(['playlist-remove', 0]);
      p.mpv.command(['loadfile', a, 'append']);
    }
    // ignore: avoid_print
    print('B3 K=$k slowCount=$slowCount hist=$hist max_enqueue+read_us=$maxUs');
    await p.dispose();
  });

  test('D lone synchronous read latency on an idle core', () async {
    final p = await _newIdlePlayer();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    var sum = 0, max = 0;
    const k = 20;
    for (var i = 0; i < k; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final sw = Stopwatch()..start();
      final v = p.mpv.getProperty('idle-active');
      final us = sw.elapsedMicroseconds;
      sum += us;
      if (us > max) max = us;
      expect(v, isTrue);
    }
    // ignore: avoid_print
    print('D K=$k loneSyncReadOnIdleCore avg_us=${sum ~/ k} max_us=$max');
    await p.dispose();
  }, timeout: const Timeout(Duration(seconds: 60)));
}
