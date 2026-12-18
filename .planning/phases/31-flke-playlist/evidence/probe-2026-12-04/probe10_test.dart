// Phase 31 / FLKE research probe, part 10 (2026-12-04): second, larger sample
// of the T1-barrier form, logging WHICH iterations still see a stale Dart
// cache right after `await Future.wait(burst)` (cold-start-only or spread?).
// Same shape as the original test: fresh player per iteration, Player API burst.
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

void main() {
  late Directory tmp;
  late String a, b, c, d;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flke_probe10');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('Y T1-barrier second sample, stale-cache iterations logged', () async {
    final hist = <String, int>{};
    final staleAt = <int>[];
    const k = 400;
    for (var i = 0; i < k; i++) {
      final p = Player(options: const {'vo': 'null', 'ao': 'null'});
      await p.mpv.events
          .firstWhere((e) => e is IdleEvent)
          .timeout(const Duration(seconds: 10));
      await p.insertAt(0, a);
      final seeded =
          await _until(p.playlist, (l) => l.length == 1 && l.first.id != null);
      final targetId = seeded.first.id!;
      final burst = <Future<void>>[
        p.insertAt(0, b),
        p.add(c),
        p.insertAt(1, d),
      ];
      await Future.wait(burst);
      final cacheLenAtRemove = p.playlist.value.length;
      final liveAtRemove = _names(p.mpv.getProperty('playlist')).join(',');
      if (cacheLenAtRemove != 4) staleAt.add(i);
      final removed = await p.removeById(targetId);
      final after = _names(p.mpv.getProperty('playlist'));
      final key = 'cache=$cacheLenAtRemove live=$liveAtRemove removed=$removed '
          'after=${after.join(',')}';
      hist[key] = (hist[key] ?? 0) + 1;
      await p.dispose();
    }
    // ignore: avoid_print
    print('Y K=$k staleCacheIterations=$staleAt outcomes=$hist');
  });
}
