// Phase 31 / FLKE research probe, part 7 (2026-12-04): debug why the
// single shuffle-occupier did not yield a pre-burst read in probe6 U.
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
    tmp = Directory.systemTemp.createTempSync('flke_probe7');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('V per-iteration counts', () async {
    for (final n in [1, 20000]) {
      final m = await _idleMpv();
      if (n > 1) {
        final m3u = File('${tmp.path}${Platform.pathSeparator}big-v.m3u')
          ..writeAsStringSync(List.filled(n, a).join('\n'));
        m.command(['loadlist', m3u.path, 'replace']);
      } else {
        m.command(['loadfile', a, 'append']);
      }
      expect(m.getProperty('playlist-count'), n);
      const k = 12;
      final lines = <String>[];
      for (var i = 0; i < k; i++) {
        final sw = Stopwatch()..start();
        final slow = m.commandAsync(['playlist-shuffle']).result;
        final tSlowEnq = sw.elapsedMicroseconds;
        final burst = <Future<Object?>>[
          m.commandAsync(['loadfile', b, 'insert-at', 0]).result,
          m.commandAsync(['loadfile', c, 'append']).result,
          m.commandAsync(['loadfile', d, 'insert-at', 1]).result,
        ];
        final tBurstEnq = sw.elapsedMicroseconds;
        final count = m.getProperty('playlist-count') as int;
        final tRead = sw.elapsedMicroseconds;
        await Future.wait([...burst, slow]);
        lines.add('i=$i tSlowEnq=$tSlowEnq tBurstEnq=$tBurstEnq '
            'tRead=$tRead count=$count (n=$n)');
        // Restore n entries: the two front inserts, then the tail append.
        m.command(['playlist-remove', 0]);
        m.command(['playlist-remove', 0]);
        final last = m.getProperty('playlist-count') as int;
        if (last > n) m.command(['playlist-remove', last - 1]);
      }
      // ignore: avoid_print
      print('V n=$n\n${lines.join('\n')}');
      m.dispose();
    }
  });
}
