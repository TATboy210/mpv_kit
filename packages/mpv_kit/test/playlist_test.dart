// Real-libmpv playlist tests (headless, vo=null, ao=null).
// Fails loudly if libmpv cannot be loaded (no silent skip).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

Future<T> _until<T>(MpvState<T> s, bool Function(T) ok) => ok(s.value)
    ? Future.value(s.value)
    : s.stream.firstWhere(ok).timeout(const Duration(seconds: 10));

Future<void> _pollUntil(bool Function() ok, String description) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    if (ok()) return;
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
  fail('Timed out waiting for: $description');
}

/// Writes [seconds] of silent 8 kHz mono 16-bit PCM as a WAV file.
String _writeSilentWav(Directory dir, String name, {int seconds = 8}) {
  const rate = 8000, bytesPerSample = 2;
  final dataBytes = seconds * rate * bytesPerSample;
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

Player _newHeadlessPlayer() =>
    Player(options: const {'vo': 'null', 'ao': 'null'});

/// Creates a headless player and waits until mpv's core thread finishes
/// startup (`prepare_playlist`) and enters `idle_loop` (`IdleEvent`).
///
/// `Player.idle` starts at `true` before mpv reaches `prepare_playlist`, so
/// sending `insertAt` immediately after construction can race with startup
/// assigning `playlist->current` while the player is still idle.
Future<Player> _newIdlePlayer() async {
  final player = _newHeadlessPlayer();
  addTearDown(player.dispose);
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return player;
}

void main() {
  late Directory tmp;
  late String wavA;
  late String wavB;
  late String wavC;
  late String wavD;
  late String wavE;
  late String wavX;
  late String wavY;
  late String wavZ;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('mpv_kit_playlist_test');
    wavA = _writeSilentWav(tmp, 'a.wav');
    wavB = _writeSilentWav(tmp, 'b.wav');
    wavC = _writeSilentWav(tmp, 'c.wav');
    wavD = _writeSilentWav(tmp, 'd.wav');
    wavE = _writeSilentWav(tmp, 'e.wav');
    wavX = _writeSilentWav(tmp, 'x.wav');
    wavY = _writeSilentWav(tmp, 'y.wav');
    wavZ = _writeSilentWav(tmp, 'z.wav');
  });

  tearDownAll(() => tmp.deleteSync(recursive: true));

  group('PLIST-01 insert and appendPlay (real libmpv)', () {
    test('idle player: default play=false queues without starting playback '
        'and honors edge indices', () async {
      final player = await _newIdlePlayer();

      // Empty playlist: insertPrevious clamps cur=-1 to 0.
      await player.insertPrevious(wavC);
      var list = await _until(player.playlist, (l) => l.length == 1);
      expect(list.map((e) => e.filename), [wavC]);
      expect(player.idle.value, isTrue);

      // insertAt(0, ...) prepends without starting playback.
      await player.insertAt(0, wavA);
      list = await _until(player.playlist, (l) => l.length == 2);
      expect(list.map((e) => e.filename), [wavA, wavC]);
      expect(player.idle.value, isTrue);

      // insertNext(...) queues without starting playback.
      await player.insertNext(wavB);
      list = await _until(player.playlist, (l) => l.length == 3);
      expect(list.map((e) => e.filename), contains(wavB));
      expect(player.idle.value, isTrue);

      // Negative index appends to the end (mpv loadfile contract).
      await player.insertAt(-1, wavD);
      list = await _until(player.playlist, (l) => l.length == 4);
      expect(list.last.filename, wavD);
      expect(player.idle.value, isTrue);

      // Out-of-bounds index appends to the end (mpv loadfile contract).
      await player.insertAt(99, wavE);
      list = await _until(player.playlist, (l) => l.length == 5);
      expect(list.last.filename, wavE);

      // Confirm playback still did not auto-start after settling.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(player.idle.value, isTrue);
    });

    test(
      'active playback: insertAt, insertNext, and insertPrevious place items '
      'at expected indices without interrupting current entry',
      () async {
        final player = _newHeadlessPlayer();
        addTearDown(player.dispose);

        await player.openPlaylist([wavA, wavB], startIndex: 1);
        await _until(player.idle, (v) => !v);
        await _until(
          player.playlist,
          (l) => l.length == 2 && l[1].current && l[1].id != null,
        );
        await _pollUntil(
          () => player.mpv.tryGetProperty('playlist-playing-pos') == 1,
          'playlist-playing-pos == 1',
        );

        final playingId = player.playlist.value[1].id!;
        final lifecycleEvents = <MpvEventData>[];
        final sub = player.mpv.events.listen((e) {
          if (e is StartFileEvent || e is EndFileEvent) {
            lifecycleEvents.add(e);
          }
        });
        addTearDown(sub.cancel);

        // insertAt(0, X) -> [X, A, B], B keeps playing undisturbed.
        await player.insertAt(0, wavX);
        var list = await _until(player.playlist, (l) => l.length == 3);
        expect(list.map((e) => e.filename), [wavX, wavA, wavB]);
        expect(list[2].current, isTrue);
        expect(list[2].id, playingId);
        await _until(player.playlistIndex, (i) => i == 2);

        // insertNext(Y) -> [X, A, B, Y], B keeps playing undisturbed.
        await player.insertNext(wavY);
        list = await _until(player.playlist, (l) => l.length == 4);
        expect(list.map((e) => e.filename), [wavX, wavA, wavB, wavY]);
        expect(list[2].current, isTrue);
        expect(list[2].id, playingId);

        // insertPrevious(Z) -> [X, A, Z, B, Y], B keeps playing undisturbed.
        await player.insertPrevious(wavZ);
        list = await _until(player.playlist, (l) => l.length == 5);
        expect(list.map((e) => e.filename), [wavX, wavA, wavZ, wavB, wavY]);
        expect(list[3].current, isTrue);
        expect(list[3].id, playingId);
        await _until(player.playlistIndex, (i) => i == 3);

        expect(player.idle.value, isFalse);
        expect(player.mpv.tryGetProperty('playlist-playing-pos'), 3);
        expect(lifecycleEvents, isEmpty);
      },
    );

    test('insertAt(play: true) starts playback on idle player', () async {
      final player = await _newIdlePlayer();

      await player.insertAt(0, wavA, play: true);
      await _until(player.idle, (v) => !v);
      final list = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.current,
      );
      expect(list.first.filename, wavA);
      await _pollUntil(
        () => player.mpv.tryGetProperty('playlist-playing-pos') == 0,
        'playlist-playing-pos == 0',
      );
    });

    test('insertNext(play: true) starts playback on idle player', () async {
      final player = await _newIdlePlayer();

      await player.insertNext(wavB, play: true);
      await _until(player.idle, (v) => !v);
      final list = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.current,
      );
      expect(list.first.filename, wavB);
      await _pollUntil(
        () => player.mpv.tryGetProperty('playlist-playing-pos') == 0,
        'playlist-playing-pos == 0',
      );
    });

    test('insertPrevious(play: true) starts playback on idle player', () async {
      final player = await _newIdlePlayer();

      await player.insertPrevious(wavC, play: true);
      await _until(player.idle, (v) => !v);
      final list = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.current,
      );
      expect(list.first.filename, wavC);
      await _pollUntil(
        () => player.mpv.tryGetProperty('playlist-playing-pos') == 0,
        'playlist-playing-pos == 0',
      );
    });

    test('appendPlay starts playback on empty idle player', () async {
      final player = await _newIdlePlayer();

      await player.appendPlay(wavA);
      await _until(player.idle, (v) => !v);
      final list = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.current,
      );
      expect(list.first.filename, wavA);
    });

    test(
      'appendPlay starts the appended file on a non-empty idle playlist',
      () async {
        final player = await _newIdlePlayer();

        await player.insertAt(0, wavA);
        await _until(player.playlist, (l) => l.length == 1);
        expect(player.idle.value, isTrue);

        await player.appendPlay(wavB);
        await _until(player.idle, (v) => !v);
        final list = await _until(
          player.playlist,
          (l) => l.length == 2 && l[1].current,
        );
        expect(list.map((e) => e.filename), [wavA, wavB]);
        await _pollUntil(
          () => player.mpv.tryGetProperty('playlist-playing-pos') == 1,
          'playlist-playing-pos == 1',
        );
      },
    );

    test('appendPlay appends without interrupting active playback', () async {
      final player = _newHeadlessPlayer();
      addTearDown(player.dispose);

      await player.open(wavA);
      await _until(player.idle, (v) => !v);
      final initial = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.current && l.first.id != null,
      );
      await _pollUntil(
        () => player.mpv.tryGetProperty('playlist-playing-pos') == 0,
        'playlist-playing-pos == 0',
      );
      final playingId = initial.first.id!;

      final lifecycleEvents = <MpvEventData>[];
      final sub = player.mpv.events.listen((e) {
        if (e is StartFileEvent || e is EndFileEvent) {
          lifecycleEvents.add(e);
        }
      });
      addTearDown(sub.cancel);

      await player.appendPlay(wavB);
      final list = await _until(player.playlist, (l) => l.length == 2);
      expect(list.map((e) => e.filename), [wavA, wavB]);
      expect(list.first.current, isTrue);
      expect(list.first.id, playingId);
      expect(player.idle.value, isFalse);
      expect(player.mpv.tryGetProperty('playlist-playing-pos'), 0);
      expect(lifecycleEvents, isEmpty);
    });

    test(
      'insert methods and appendPlay throw StateError after dispose',
      () async {
        final player = _newHeadlessPlayer();
        await player.dispose();

        expect(() => player.insertAt(0, wavA), throwsStateError);
        expect(() => player.insertNext(wavA), throwsStateError);
        expect(() => player.insertPrevious(wavA), throwsStateError);
        expect(() => player.appendPlay(wavA), throwsStateError);
      },
    );
  });

  group('PLIST-04 MpvPlaylistEntry metadata (real libmpv)', () {
    test('populates title, isCurrent, playing, and id while keeping duration '
        'honestly null even when Player.duration is non-zero', () async {
      final player = await _newIdlePlayer();

      // Seed title via standard M3U #EXTINF metadata (works across libmpv
      // 0.41+ without relying on writable `playlist/0/title`).
      final m3u = File('${tmp.path}${Platform.pathSeparator}titled.m3u')
        ..writeAsStringSync('#EXTM3U\n#EXTINF:-1,Track Alpha\n$wavA\n$wavB\n');
      await player.mpv.commandAsync(['loadlist', m3u.path, 'replace']).result;
      await _until(player.idle, (v) => !v);
      await _until(player.duration, (d) => d > Duration.zero);

      final list = await _until(
        player.playlist,
        (l) =>
            l.length == 2 &&
            l[0].title == 'Track Alpha' &&
            l[0].isCurrent &&
            l[0].playing,
      );

      final first = list[0];
      final second = list[1];

      expect(first.filename, wavA);
      expect(first.title, 'Track Alpha');
      expect(first.current, isTrue);
      expect(first.isCurrent, isTrue);
      expect(first.playing, isTrue);
      expect(first.id, isNotNull);
      // D-03: mpv 0.42 playlist/N nodes do not carry duration; never
      // fabricate it from Player.duration.
      expect(player.duration.value, greaterThan(Duration.zero));
      expect(first.duration, isNull);

      expect(second.filename, wavB);
      expect(second.title, isNull);
      expect(second.current, isFalse);
      expect(second.isCurrent, isFalse);
      expect(second.playing, isFalse);
      expect(second.duration, isNull);
      expect(second.id, isNotNull);
      expect(second.id, isNot(first.id));
      expect(first, isNot(second));
    });
  });
}
