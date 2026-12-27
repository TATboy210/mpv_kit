// Phase 31 / FLKE research probe, part 4 (2026-12-04). Real libmpv only.
// A0  first synchronous read distribution under the original test's exact
//     precondition (fresh idle player, awaited insert, projection settled);
// C0b the original test sequence repeated (second sample of its local
//     failure rate);
// H2  simulation of the recommended removeById read path (ordered async
//     snapshot + synchronous per-index id check + remove) under the
//     margin-constructed bad interleaving and under the natural race.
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

Future<Player> _newIdlePlayer() async {
  final player = Player(options: const {'vo': 'null', 'ao': 'null'});
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return player;
}

/// The original test's precondition: fresh player, [a] inserted and observed.
Future<Player> _seeded(String a) async {
  final player = await _newIdlePlayer();
  await player.insertAt(0, a);
  await _until(player.playlist, (l) => l.length == 1 && l.first.id != null);
  return player;
}

List<Future<void>> _burst(Player p, String b, String c, String d) => [
  p.insertAt(0, b),
  p.add(c),
  p.insertAt(1, d),
];

void _bump(Map<String, int> h, String k) => h[k] = (h[k] ?? 0) + 1;

int _indexOf(List<Object?> list, int id) =>
    list.indexWhere((e) => (e as Map)['id'] == id);

Set<int> _ids(List<Object?> list) => {
  for (final e in list)
    if ((e as Map)['id'] != null) e['id']! as int,
};

/// Simulation of "ordered snapshot read + synchronous id check + remove".
Future<bool> _hardenedRemoveById(Player p, int id) async {
  final Object? raw;
  try {
    raw = await p.mpv.getPropertyAsync('playlist');
  } on MpvException {
    return false;
  }
  final list = raw as List;
  var index = _indexOf(list, id);
  if (index < 0) return false;
  final knownIds = _ids(list);
  // Synchronous stretch: check and enqueue happen without an event-loop turn.
  if (p.mpv.tryGetProperty('playlist/$index/id') != id) return false;
  try {
    await p.mpv.commandAsync(['playlist-remove', index]).result;
  } on MpvException {
    return false;
  }
  final after = p.mpv.getProperty('playlist') as List;
  if (after.any((e) => (e as Map)['id'] == id)) return false;
  final afterIds = _ids(after);
  return !knownIds.any((sid) => sid != id && !afterIds.contains(sid));
}

void main() {
  late Directory tmp;
  late String a, b, c, d;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('flke_probe4');
    a = _wav(tmp, 'a.wav');
    b = _wav(tmp, 'b.wav');
    c = _wav(tmp, 'c.wav');
    d = _wav(tmp, 'd.wav');
  });
  tearDownAll(() => tmp.deleteSync(recursive: true));

  test('A0 first sync read after burst, original precondition', () async {
    final hist = <String, int>{};
    const k = 200;
    for (var i = 0; i < k; i++) {
      final p = await _seeded(a);
      final burst = _burst(p, b, c, d);
      final snap = p.mpv.getProperty('playlist') as List;
      _bump(hist, 'firstReadLen=${snap.length}');
      await Future.wait(burst);
      await p.dispose();
    }
    // ignore: avoid_print
    print('A0 K=$k hist=$hist');
  });

  test('C0b original test sequence repeated (second sample)', () async {
    final hist = <String, int>{};
    const k = 300;
    for (var i = 0; i < k; i++) {
      final p = await _seeded(a);
      final targetId = p.playlist.value[0].id!;
      final burst = _burst(p, b, c, d);
      final removed = await p.removeById(targetId);
      await Future.wait(burst);
      final after = _names(p.mpv.getProperty('playlist'));
      _bump(hist, 'removed=$removed after=${after.join(',')}');
      await p.dispose();
    }
    // ignore: avoid_print
    print('C0b K=$k outcomes=$hist');
  });

  test('H2 simulated ordered-read removeById: natural race and forced race',
      () async {
    final nat = <String, int>{};
    final forced = <String, int>{};
    const k = 200;
    for (var i = 0; i < k; i++) {
      // (1) natural race: un-awaited burst, then the hardened call.
      var p = await _seeded(a);
      var targetId = p.playlist.value[0].id!;
      var burst = _burst(p, b, c, d);
      var removed = await _hardenedRemoveById(p, targetId);
      await Future.wait(burst);
      _bump(nat, 'removed=$removed after=${_names(p.mpv.getProperty('playlist')).join(',')}');
      await p.dispose();

      // (2) forced race: slow in-flight item keeps the burst queued behind
      //     the lock-first window, then the hardened call.
      p = await _seeded(a);
      targetId = p.playlist.value[0].id!;
      final slow = p.mpv.getPropertyAsync('demuxer-lavf-list');
      burst = _burst(p, b, c, d);
      removed = await _hardenedRemoveById(p, targetId);
      await Future.wait([...burst, slow]);
      _bump(forced, 'removed=$removed after=${_names(p.mpv.getProperty('playlist')).join(',')}');
      await p.dispose();
    }
    // ignore: avoid_print
    print('H2 K=$k natural=$nat forced=$forced');
  });
}
