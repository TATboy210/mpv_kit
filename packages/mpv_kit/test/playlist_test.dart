// Real-libmpv playlist tests (headless, vo=null, ao=null).
// Fails loudly if libmpv cannot be loaded (no silent skip).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show max, min;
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
String _writeSilentWav(Directory dir, String name, {double seconds = 8}) {
  const rate = 8000, bytesPerSample = 2;
  final dataBytes = (seconds * rate * bytesPerSample).round();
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

/// Same as [_newIdlePlayer] with extra mpv options (e.g. `keep-open: no` or
/// `autocreate-playlist: same`).
Future<Player> _newIdlePlayerWithOptions(Map<String, String> options) async {
  final player = Player(options: options);
  addTearDown(player.dispose);
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return player;
}

/// A fresh subdirectory under [parent] (the suite temp dir, cleaned by
/// tearDownAll).
Directory _subDir(Directory parent, String name) =>
    Directory('${parent.path}${Platform.pathSeparator}$name')..createSync();

/// Basenames of the live playlist projection, so assertions survive mpv's
/// absolute/relative path spelling.
List<String> _basenames(List<MpvPlaylistEntry> list) => list
    .map((e) => e.filename.split(Platform.pathSeparator).last)
    .toList(growable: false);

/// The playlist as mpv reports it right now, through one synchronous
/// `mpv_get_property`: a dispatch lock request, not a queued async item.
/// This is not the `Player.playlist` projection, which only advances when
/// the event loop drains `playlist` property notifications.
List<MpvPlaylistEntry> _livePlaylist(Player player) {
  final raw = player.mpv.getProperty('playlist');
  return [
    if (raw is List<Object?>)
      for (final e in raw)
        if (e is Map<String, Object?>) MpvPlaylistEntry.fromNode(e),
  ];
}

/// Parses a `playlist` node that arrived as an async reply, the same way
/// [_livePlaylist] parses a directly read one.
List<MpvPlaylistEntry> _entriesOf(Object? raw) => [
  if (raw is List<Object?>)
    for (final e in raw)
      if (e is Map<String, Object?>) MpvPlaylistEntry.fromNode(e),
];

/// Occupier reads queued per forced round (RULING D2 in 31-DECISIONS.md).
///
/// Each `demuxer-lavf-list` read costs the core a few hundred microseconds
/// (about 160-400 us each, 37-46 ms for all 200, measured on one Windows x64
/// host and unverified elsewhere), which is what holds the core thread while
/// the burst waits behind it. The client event ring has only 1000 slots
/// (`player/client.c:284`), so this must stay at or below 500.
const _occupierReads = 200;

/// Forced rounds per run (RULING D2 in 31-DECISIONS.md).
const _forcedRounds = 20;

/// Rounds of the natural interleaving histogram, which queues no occupier
/// and only records how long the list was when the un-aided read landed.
const _naturalRounds = 100;

/// Insert-then-remove rounds of the ordered-snapshot latency samples.
const _latencySamples = 20;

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

  group('PLIST-03 removeById basics and id scoping (real libmpv)', () {
    test('removes the exact middle entry by id and keeps the rest', () async {
      final player = await _newIdlePlayer();
      await player.openPlaylist([wavA, wavB, wavC], play: false);
      final list = await _until(
        player.playlist,
        (l) => l.length == 3 && l.every((e) => e.id != null),
      );
      final idB = list[1].id!;
      expect(await player.removeById(idB), isTrue);
      expect(_basenames(player.playlist.value), ['a.wav', 'c.wav']);
    });

    test('unknown ids return false without throwing', () async {
      final player = await _newIdlePlayer();
      await player.openPlaylist([wavA], play: false);
      await _until(player.playlist, (l) => l.length == 1);
      expect(await player.removeById(999999), isFalse);
      expect(await player.removeById(-1), isFalse);
      expect(player.playlist.value, hasLength(1));
    });

    test(
      'a foreign instance id is benign and never removes anything',
      () async {
        final p1 = await _newIdlePlayer();
        await p1.openPlaylist([wavA, wavB], play: false);
        final staleId = (await _until(
          p1.playlist,
          (l) => l.length == 2,
        )).last.id!;

        final p2 = await _newIdlePlayer();
        await p2.openPlaylist([wavC], play: false);
        final p2List = await _until(
          p2.playlist,
          (l) => l.length == 1 && l.first.id != null,
        );
        // Test premise, asserted explicitly so a future playlist-shape edit
        // can never silently skip the foreign-id path: mpv assigns per-core
        // monotonic ids from 1, so p1's two-entry id range ends above p2's
        // single-entry id.
        expect(
          p2List.first.id,
          isNot(staleId),
          reason:
              'mpv ids are monotonic per core; p1 (2 entries) must end '
              'above p2 (1 entry) or this test no longer exercises the '
              'foreign-id path',
        );
        // ids are instance-scoped: p1's id must be unknown to p2.
        expect(await p2.removeById(staleId), isFalse);
        expect(p2.playlist.value, hasLength(1));
        // ... while the owning instance still resolves it exactly.
        expect(await p1.removeById(staleId), isTrue);
        expect(_basenames(p1.playlist.value), ['a.wav']);
      },
    );

    test('removeById throws StateError after dispose', () async {
      final player = _newHeadlessPlayer();
      await player.dispose();
      await expectLater(player.removeById(42), throwsStateError);
    });
  });

  group('PLIST-03 removeById mpv concurrency races (real libmpv)', () {
    test(
      'eof advance: concurrent removals neither throw nor remove wrongly',
      () async {
        final dir = _subDir(tmp, 'eof_race');
        final a = _writeSilentWav(dir, 'a.wav', seconds: 1.2);
        final b = _writeSilentWav(dir, 'b.wav', seconds: 2);
        final c = _writeSilentWav(dir, 'c.wav', seconds: 0.4);
        final player = await _newIdlePlayerWithOptions(const {
          'vo': 'null',
          'ao': 'null',
          'keep-open': 'no',
        });

        await player.openPlaylist([a, b, c], play: true);
        final list = await _until(
          player.playlist,
          (l) => l.length == 3 && l[0].id != null && l[2].id != null,
        );
        final idA = list[0].id!;
        final idC = list[2].id!;
        await _until(player.playlistIndex, (i) => i == 0);

        // Fire the first removal while A is still playing (0.3 s more into
        // A's 1.2 s), submitted without awaiting.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        final removeCFuture = player.removeById(idC);
        // Wait for the natural eof advance to B, then remove A inside the
        // transition window.
        await _until(player.playlistIndex, (i) => i == 1);
        final removeAFuture = await player.removeById(idA);

        expect(
          await removeCFuture,
          isTrue,
          reason: 'C was a queued future entry; eof must not disturb it',
        );
        expect(
          removeAFuture,
          isTrue,
          reason: 'A stays in the playlist after eof advances past it',
        );
        final after = await _until(player.playlist, (l) => l.length == 1);
        expect(_basenames(after), ['b.wav']);
        expect(player.idle.value, isFalse, reason: 'b.wav (2 s) still plays');
      },
    );

    test('end-file(redirect): stale m3u entry id is benign and expansion '
        'survives; openPlaylist auto-expands too', () async {
      final dir = _subDir(tmp, 'redirect');
      final w1 = _writeSilentWav(dir, 'w1.wav', seconds: 2);
      final w2 = _writeSilentWav(dir, 'w2.wav', seconds: 2);
      final m3u = File('${dir.path}${Platform.pathSeparator}list.m3u')
        ..writeAsStringSync('$w1\n$w2\n');

      // Standard idle-startup wait (25-01) so open() cannot race mpv's
      // prepare_playlist.
      final player = await _newIdlePlayer();
      final events = <MpvEventData>[];
      final sub = player.mpv.events.listen(events.add);
      addTearDown(sub.cancel);

      await player.open(m3u.path);
      final expanded = await _until(
        player.playlist,
        (l) => l.length == 2 && l.every((e) => e.filename != m3u.path),
      );
      expect(_basenames(expanded), ['w1.wav', 'w2.wav']);
      final startIds = events
          .whereType<StartFileEvent>()
          .map((e) => e.playlistEntryId)
          .toList();
      expect(startIds, isNotEmpty);
      expect(
        events.whereType<EndFileEvent>().map((e) => e.reason),
        contains(EndFileReason.redirect),
      );
      final idM3u = startIds.first;

      // The m3u entry no longer exists after the redirect: benign false,
      // and the expanded entries are untouched.
      expect(await player.removeById(idM3u), isFalse);
      expect(_basenames(player.playlist.value), ['w1.wav', 'w2.wav']);

      // PLIST-05 evidence: openPlaylist([m3u]) auto-expands as well.
      final player2 = await _newIdlePlayer();
      await player2.openPlaylist([m3u.path], play: false);
      final expanded2 = await _until(player2.playlist, (l) => l.length == 2);
      expect(_basenames(expanded2), ['w1.wav', 'w2.wav']);
    });

    test('autocreate-playlist: removal targets the sibling-shifted entry '
        'precisely', () async {
      final dir = _subDir(tmp, 'autocreate');
      _writeSilentWav(dir, '01.wav', seconds: 2);
      final f02 = _writeSilentWav(dir, '02.wav', seconds: 2);
      _writeSilentWav(dir, '03.wav', seconds: 2);
      final player = await _newIdlePlayerWithOptions(const {
        'vo': 'null',
        'ao': 'null',
        'autocreate-playlist': 'same',
      });

      await player.open(f02);
      final list = await _until(player.playlist, (l) => l.length == 3);
      expect(_basenames(list), [
        '01.wav',
        '02.wav',
        '03.wav',
      ], reason: '02.wav shifted from index 0 to 1 during auto-expansion');
      final id02 = list[1].id!;
      expect(await player.removeById(id02), isTrue);
      expect(_basenames(player.playlist.value), [
        '01.wav',
        '03.wav',
      ], reason: '01.wav must never be removed by mistake');
    });

    test('coalesced property events: removal resolves the live snapshot, not '
        'the lagging Dart cache', () async {
      final player = await _newIdlePlayer();
      await player.insertAt(0, wavA);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final targetId = seeded.first.id!;

      // Nothing may be assumed about queue order: every dispatch-loop turn
      // serves lock requests before the queue head (misc/dispatch.c:283-286),
      // and asynchronous calls may be reordered arbitrarily against
      // synchronous ones (client.h:127-129). The burst therefore goes out as
      // three synchronous commands, the same ones Player.insertAt and
      // Player.add send: mpv now holds the post-burst list while the Dart
      // cache still lags it, because no await has drained a `playlist`
      // notification in this stretch.
      player.mpv.command(['loadfile', wavB, 'insert-at', 0]);
      player.mpv.command(['loadfile', wavC, 'append']);
      player.mpv.command(['loadfile', wavD, 'insert-at', 1]);
      // Test premise, asserted explicitly so a future edit can never turn
      // this into a different scenario without the test saying so.
      expect(
        player.playlist.value,
        hasLength(1),
        reason:
            'the Dart cache must still hold only [a] here: the synchronous '
            'stretch above cannot drain a playlist notification',
      );
      expect(_basenames(_livePlaylist(player)), [
        'b.wav',
        'd.wav',
        'a.wav',
        'c.wav',
      ], reason: 'mpv must already hold the post-burst list [b, d, a, c]');

      final removed = await player.removeById(targetId);
      expect(removed, isTrue);
      expect(_basenames(_livePlaylist(player)), ['b.wav', 'd.wav', 'c.wav']);
      final settled = await _until(
        player.playlist,
        (l) =>
            l.length == 3 &&
            l[0].filename == wavB &&
            l[1].filename == wavD &&
            l[2].filename == wavC,
      );
      expect(_basenames(settled), ['b.wav', 'd.wav', 'c.wav']);
    });
  });

  group('FLKE-02 dispatch scheduling probe (real libmpv)', () {
    // The five-minute cap only bounds a hang. It is not a retry, a wait or a
    // convergence mechanism, and nothing in the rounds below depends on it:
    // they converge through Future.wait and synchronous reads only. Twenty
    // rounds cost about 1-2 s locally; that margin has not been measured on
    // hosted runners, and a run that exceeds the cap fails as it is.
    test('occupier forces the synchronous read ahead of the burst', () async {
      // Diagnostics only: the timings and the forced-round counters go
      // into the printed evidence line, never into an expectation.
      final enqueueReadUs = <int>[];
      final occupierTotalUs = <int>[];
      var pre = 0;
      var total = 0;
      int? lowest(List<int> samples) =>
          samples.isEmpty ? null : samples.reduce(min);
      int? highest(List<int> samples) =>
          samples.isEmpty ? null : samples.reduce(max);
      try {
        for (var round = 0; round < _forcedRounds; round++) {
          final player = await _newIdlePlayer();
          await player.insertAt(0, wavA);
          final seeded = await _until(
            player.playlist,
            (l) => l.length == 1 && l.first.id != null,
          );
          final targetId = seeded.first.id!;
          total++;

          // One synchronous stretch, no await: the occupier is queued
          // first and holds the core thread, the burst queues behind it,
          // and the live read is a lock request, which every dispatch-loop
          // turn serves before the queue head (misc/dispatch.c:283-286).
          final sw = Stopwatch()..start();
          final slow = <Future<Object?>>[
            for (var i = 0; i < _occupierReads; i++)
              player.mpv.getPropertyAsync('demuxer-lavf-list'),
          ];
          final burst = <Future<void>>[
            player.insertAt(0, wavB),
            player.add(wavC),
            player.insertAt(1, wavD),
          ];
          final snap = _livePlaylist(player);
          enqueueReadUs.add(sw.elapsedMicroseconds);

          // The pre-burst hard assertion lands on this one read only: a
          // later read inside the occupier window races the core again,
          // and a callback counter would be vacuous because no callback
          // can run inside the synchronous stretch.
          expect(
            snap,
            hasLength(1),
            reason:
                'while the occupier holds the core, the synchronous read '
                'is served after the current item and before the burst; '
                'a length of 2-4 means the burst had already run or the '
                'occupier was too short on this machine',
          );
          expect(
            snap.first.id,
            targetId,
            reason:
                'the pre-burst snapshot is exactly the seeded entry, so '
                'the read cannot be mistaken for a post-burst prefix',
          );
          pre++;

          await Future.wait([...burst, ...slow]);
          occupierTotalUs.add(sw.elapsedMicroseconds);
          expect(
            _basenames(_livePlaylist(player)),
            ['b.wav', 'd.wav', 'a.wav', 'c.wav'],
            reason:
                'the burst ran behind the occupier in queue order, which '
                'proves it was queued before the read was served',
          );
          // Idempotent with the addTearDown registered by _newIdlePlayer:
          // only one core is alive at a time.
          await player.dispose();
        }
      } finally {
        // Printed exactly once, also when a hard assertion fails, so the
        // failure leaves its timings behind. An empty sample list (no
        // round got that far) prints null.
        final evidence = <String, Object?>{
          'schema': 'flke-probe-1',
          'forced': {'pre': pre, 'total': total},
          'occupier': _occupierReads,
          'enqueueReadUs': {
            'min': lowest(enqueueReadUs),
            'max': highest(enqueueReadUs),
          },
          'occupierTotalUs': {
            'min': lowest(occupierTotalUs),
            'max': highest(occupierTotalUs),
          },
          'os': Platform.operatingSystem,
        };
        print('FLKE-PROBE ${jsonEncode(evidence)}');
      }
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('reply barrier: the burst lands before the removal and the removal '
        'still hits the target', () async {
      // Complement of the probe above, which forces the read ahead of the
      // burst. Here the burst is served first and the order is fixed by
      // waiting for its replies, so both real schedules are covered.
      final player = await _newIdlePlayer();
      await player.insertAt(0, wavA);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final targetId = seeded.first.id!;

      final burst = <Future<void>>[
        player.insertAt(0, wavB),
        player.add(wavC),
        player.insertAt(1, wavD),
      ];
      // All three replies have arrived, so all three changes have run: a
      // reply is sent from inside its own dispatch item and async items are
      // strictly FIFO. The replies guarantee the core state only, never the
      // Dart cache (misc/dispatch.c:283-286, client.h:127-129), so every
      // assertion below reads the live list; the cache is only waited for.
      await Future.wait(burst);
      expect(
        _basenames(_livePlaylist(player)),
        ['b.wav', 'd.wav', 'a.wav', 'c.wav'],
        reason:
            'three replies received means three changes executed, so the '
            'removal resolves its index against the post-burst list',
      );

      final removed = await player.removeById(targetId);
      expect(removed, isTrue);
      expect(_basenames(_livePlaylist(player)), ['b.wav', 'd.wav', 'c.wav']);
      final settled = await _until(
        player.playlist,
        (l) =>
            l.length == 3 &&
            l[0].filename == wavB &&
            l[1].filename == wavD &&
            l[2].filename == wavC,
      );
      expect(_basenames(settled), ['b.wav', 'd.wav', 'c.wav']);
    });

    // The cap only bounds a hang here as well, for the same reason as above:
    // 100 player lifecycles cost about 1-1.5 s locally, nothing below depends
    // on the cap, and a run that exceeds it fails as it is.
    test('natural interleaving histogram (log only)', () async {
      // Control data for the question whether natural interleaving is more
      // common on slow CI legs: how long the list was when the un-aided read
      // landed (1 = before the whole burst, 4 = after it). The tally is
      // logged and never expected, so timing noise cannot fail this test.
      // JSON object keys are strings, so the lengths are keyed "1".."4".
      final readLengths = <String, int>{'1': 0, '2': 0, '3': 0, '4': 0};
      for (var round = 0; round < _naturalRounds; round++) {
        final player = await _newIdlePlayer();
        await player.insertAt(0, wavA);
        await _until(
          player.playlist,
          (l) => l.length == 1 && l.first.id != null,
        );
        final burst = <Future<void>>[
          player.insertAt(0, wavB),
          player.add(wavC),
          player.insertAt(1, wavD),
        ];
        final snap = _livePlaylist(player);
        readLengths.update('${snap.length}', (n) => n + 1, ifAbsent: () => 1);
        await Future.wait(burst);
        expect(_basenames(_livePlaylist(player)), [
          'b.wav',
          'd.wav',
          'a.wav',
          'c.wav',
        ], reason: 'the burst completes whatever order the read observed');
        await player.dispose();
      }
      final evidence = <String, Object?>{
        'schema': 'flke-natural-1',
        'k': _naturalRounds,
        'len': readLengths,
        'os': Platform.operatingSystem,
      };
      print('FLKE-PROBE ${jsonEncode(evidence)}');
    }, timeout: const Timeout(Duration(minutes: 5)));
  });

  group('FLKE-04 removeById ordered snapshot (real libmpv)', () {
    test("removeById resolves behind the caller's un-awaited burst (occupier "
        'forced)', () async {
      final player = await _newIdlePlayer();
      await player.insertAt(0, wavA);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final targetId = seeded.first.id!;

      // One synchronous stretch, no await, the same shape as the occupier
      // probe above: the occupier holds the core thread and the un-awaited
      // burst queues behind it. removeById's synchronous first read is a
      // lock request, served at once and still seeing [a]
      // (misc/dispatch.c:283-286); only a read queued behind the burst
      // can resolve the target's index in the list the burst produced.
      final slow = <Future<Object?>>[
        for (var i = 0; i < _occupierReads; i++)
          player.mpv.getPropertyAsync('demuxer-lavf-list'),
      ];
      final burst = <Future<void>>[
        player.insertAt(0, wavB),
        player.add(wavC),
        player.insertAt(1, wavD),
      ];
      // Queued behind the burst and ahead of everything removeById
      // queues, so its reply carries the post-burst, pre-removal list:
      // the ids mpv assigned to the burst entries.
      final afterBurst = player.mpv.getPropertyAsync('playlist');
      final removed = await player.removeById(targetId);
      // Captured before any further await, in the shape of the existing
      // call sites that read the cache right after removeById: it can only
      // hold if removeById reconciled the projection before returning.
      final cacheAfterReturn = _basenames(player.playlist.value);
      await Future.wait([...burst, ...slow]);
      final postBurst = _entriesOf(await afterBurst);
      final burstIds = <int>{
        for (final e in postBurst)
          if (e.id != null && e.id != targetId) e.id!,
      };

      expect(
        removed,
        isTrue,
        reason:
            'the index must be resolved from a read queued behind the '
            'un-awaited burst, not from the synchronous first read, which '
            'still saw [a] alone',
      );
      final live = _livePlaylist(player);
      expect(_basenames(live), ['b.wav', 'd.wav', 'c.wav']);
      expect(cacheAfterReturn, ['b.wav', 'd.wav', 'c.wav']);
      expect(
        burstIds,
        hasLength(3),
        reason:
            'premise: the post-burst list holds the target and the three '
            'burst entries',
      );
      expect(
        live.map((e) => e.id),
        containsAll(burstIds),
        reason: 'no collateral: every burst entry survived the removal',
      );
    });

    test('removeById twice: the second call is a benign miss', () async {
      final player = await _newIdlePlayer();
      await player.openPlaylist([wavA, wavB, wavC], play: false);
      final list = await _until(
        player.playlist,
        (l) => l.length == 3 && l.every((e) => e.id != null),
      );
      final idB = list[1].id!;
      expect(await player.removeById(idB), isTrue);
      final afterFirst = _basenames(_livePlaylist(player));

      // The id no longer exists. The synchronous first read already says so,
      // so the call returns before any ordered read is queued and the list
      // is exactly what the first removal left.
      expect(await player.removeById(idB), isFalse);
      expect(_basenames(_livePlaylist(player)), afterFirst);
      expect(_basenames(player.playlist.value), afterFirst);
      expect(afterFirst, ['a.wav', 'c.wav']);
    });

    test('removeById racing dispose in the same turn returns false', () async {
      final player = await _newIdlePlayer();
      await player.insertAt(0, wavA);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final idA = seeded.first.id!;

      // Same synchronous turn: the ordered read is in flight when the
      // teardown starts, and Mpv.dispose fails pending requests with a
      // StateError, which the ordered read turns into a benign miss.
      final pending = player.removeById(idA);
      final disposing = player.dispose();
      expect(await pending, isFalse);
      await disposing;
    });

    test('removeById is benign when a listener disposes the handle as the '
        'ordered reply arrives', () async {
      final player = await _newIdlePlayer();
      await player.insertAt(0, wavA);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final idA = seeded.first.id!;

      // The other dispose schedule. The reply has been delivered, and a
      // synchronous events listener tears the handle down inside the same
      // drain, before the awaiting continuation runs. Nothing is pending
      // by then for Mpv.dispose to fail, so the ordered read still returns
      // a value and the code after it meets a dead handle.
      final sub = player.mpv.events.listen((e) {
        if (e is GetPropertyReplyEvent && e.name == 'playlist') {
          player.mpv.dispose();
        }
      });
      addTearDown(sub.cancel);

      expect(await player.removeById(idA), isFalse);
      expect(
        player.mpv.isDisposed,
        isTrue,
        reason: 'premise: the listener disposed the handle on the reply',
      );
    });

    test('ordered-snapshot latency samples (log only)', () async {
      // Research assumption A5: what the extra round trip costs, measured on
      // this machine only. The timings go to the printed evidence line and
      // never into an expectation; the only assertion is that every removal
      // succeeded.
      final player = await _newIdlePlayer();
      final samples = <int>[];
      for (var round = 0; round < _latencySamples; round++) {
        await player.insertAt(0, wavA);
        final seeded = await _until(
          player.playlist,
          (l) => l.length == 1 && l.first.id != null,
        );
        final id = seeded.first.id!;
        final sw = Stopwatch()..start();
        final removed = await player.removeById(id);
        final elapsedUs = sw.elapsedMicroseconds;
        samples.add(elapsedUs);
        expect(removed, isTrue, reason: 'latency round $round');
      }
      final sorted = [...samples]..sort();
      // Even sample count: the median is the mean of the two middle order
      // statistics.
      final half = sorted.length ~/ 2;
      final evidence = <String, Object?>{
        'schema': 'flke-latency-1',
        'samples': samples,
        'medianUs': (sorted[half - 1] + sorted[half]) / 2,
        'maxUs': sorted.last,
        'os': Platform.operatingSystem,
      };
      print('FLKE-PROBE ${jsonEncode(evidence)}');
    });
  });

  group(
    'SC3 playlistEvents / playlistPlayingIndex two-state (real libmpv)',
    () {
      test('writing playlist-current-pos emits CurrentChanged only; '
          'playing-pos stays', () async {
        final dir = _subDir(tmp, 'twostate');
        final w1 = _writeSilentWav(dir, 'w1.wav', seconds: 2);
        final w2 = _writeSilentWav(dir, 'w2.wav', seconds: 2);
        final player = await _newIdlePlayer();

        final events = <MpvPlaylistEvent>[];
        final sub = player.playlistEvents.listen(events.add);
        addTearDown(sub.cancel);

        // play:false still loads (paused): playing-pos follows to 0, while a
        // bare cursor move must not.
        await player.openPlaylist([w1, w2], play: false);
        await _until(player.playlist, (l) => l.length == 2);
        await _until(player.playlistIndex, (i) => i == 0);
        await _pollUntil(
          () => player.playlistPlayingIndex.value == 0,
          'paused load makes playlist-playing-pos 0',
        );

        events.clear();
        player.mpv.setProperty('playlist-current-pos', 1);
        final changed =
            await player.playlistEvents
                    .firstWhere(
                      (e) => e is MpvPlaylistCurrentChanged && e.index == 1,
                    )
                    .timeout(const Duration(seconds: 10))
                as MpvPlaylistCurrentChanged;
        expect(changed.previousIndex, 0);
        expect(changed.playlistEntryId, isNotNull);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        expect(
          player.playlistPlayingIndex.value,
          0,
          reason: 'playlist-playing-pos must not follow the cursor',
        );
        expect(
          events.whereType<MpvPlaylistPlayingChanged>(),
          isEmpty,
          reason:
              'cursor move without a playback switch emits no '
              'PlayingChanged',
        );
      });

      test('idle insert emits EntriesAdded with playing-pos -1; jump emits '
          'PlayingChanged with the entry id', () async {
        final player = await _newIdlePlayer();
        final events = <MpvPlaylistEvent>[];
        final sub = player.playlistEvents.listen(events.add);
        addTearDown(sub.cancel);

        // mpv may drain the `playlist` property notification before the
        // insertAt command reply, so the event must be collected by the
        // early listener, not awaited through a later firstWhere.
        await player.insertAt(0, wavA);
        await _pollUntil(
          () => events.whereType<MpvPlaylistEntriesAdded>().isNotEmpty,
          'EntriesAdded after insertAt on an idle player',
        );
        final added = events.whereType<MpvPlaylistEntriesAdded>().single;
        expect(added.entries.single.filename, wavA);
        expect(added.snapshot.single.filename, wavA);
        expect(
          player.playlistPlayingIndex.value,
          -1,
          reason: 'insert-at never starts playback',
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(events.whereType<MpvPlaylistPlayingChanged>(), isEmpty);

        player.jump(0);
        final playing =
            await player.playlistEvents
                    .firstWhere(
                      (e) => e is MpvPlaylistPlayingChanged && e.index == 0,
                    )
                    .timeout(const Duration(seconds: 10))
                as MpvPlaylistPlayingChanged;
        expect(playing.playlistEntryId, isNotNull);
        expect(playing.endReason, isNull);
        await _until(player.idle, (v) => !v);
      });

      test(
        'm3u redirect expansion emits EntriesRemoved then EntriesAdded',
        () async {
          final dir = _subDir(tmp, 'events_redirect');
          final w1 = _writeSilentWav(dir, 'w1.wav', seconds: 2);
          final w2 = _writeSilentWav(dir, 'w2.wav', seconds: 2);
          final m3u = File('${dir.path}${Platform.pathSeparator}list.m3u')
            ..writeAsStringSync('$w1\n$w2\n');

          // Standard idle-startup wait (25-01): a fresh player's insertAt can
          // race prepare_playlist, and here the m3u could even load and
          // redirect before the projection observed the entry.
          final player = await _newIdlePlayer();
          final events = <MpvPlaylistEvent>[];
          final sub = player.playlistEvents.listen(events.add);
          addTearDown(sub.cancel);

          // Seed the m3u entry WITHOUT loading it, so the Dart projection
          // provably observes [m3u] first; the redirect diff then guarantees
          // an EntriesRemoved. (With open(m3u) directly, mpv may coalesce the
          // playlist notification over the intermediate [m3u]-only state, and
          // the projection honestly never saw the entry that vanished.)
          await player.insertAt(0, m3u.path);
          await _until(player.playlist, (l) => l.length == 1);
          player.jump(0);
          await _until(
            player.playlist,
            (l) => l.length == 2 && l.every((e) => e.filename != m3u.path),
          );
          // The playlistEvents controller delivers asynchronously, so poll
          // instead of reading the captured list synchronously.
          await _pollUntil(
            () => events.whereType<MpvPlaylistEntriesRemoved>().isNotEmpty,
            'EntriesRemoved after the redirect expansion',
          );
          final removed = events
              .whereType<MpvPlaylistEntriesRemoved>()
              .toList();
          final added = events.whereType<MpvPlaylistEntriesAdded>().toList();
          expect(removed.last.entries.single.filename, m3u.path);
          expect(added, isNotEmpty);
          expect(added.last.entries.map((e) => e.filename), [w1, w2]);
          expect(
            removed.last.snapshot.length,
            2,
            reason: 'the diff snapshot is the full post-expansion list',
          );
        },
      );

      test('end reason reaches PlayingChanged when playing-pos leaves the '
          'window', () async {
        final player = await _newIdlePlayer();
        await player.open(wavA);
        await _until(player.idle, (v) => !v);
        await _pollUntil(
          () => player.playlistPlayingIndex.value == 0,
          'w1 loaded and playing',
        );

        final events = <MpvPlaylistEvent>[];
        final sub = player.playlistEvents.listen(events.add);
        addTearDown(sub.cancel);

        player.stop();
        final stopped =
            await player.playlistEvents
                    .firstWhere(
                      (e) =>
                          e is MpvPlaylistPlayingChanged &&
                          e.index == -1 &&
                          e.endReason != null,
                    )
                    .timeout(const Duration(seconds: 10))
                as MpvPlaylistPlayingChanged;
        expect(stopped.endReason, EndFileReason.stop);
        expect(
          events.whereType<MpvPlaylistPlayingChanged>(),
          contains(stopped),
        );
      });

      test('dispose closes playlistEvents and playlistPlayingIndex', () async {
        final player = _newHeadlessPlayer();
        final eventsDone = Completer<void>();
        final playingDone = Completer<void>();
        player.playlistEvents.listen((_) {}, onDone: eventsDone.complete);
        player.playlistPlayingIndex.stream.listen(
          (_) {},
          onDone: playingDone.complete,
        );
        await player.dispose();
        await eventsDone.future.timeout(const Duration(seconds: 10));
        await playingDone.future.timeout(const Duration(seconds: 10));
      });
    },
  );

  group('PLIST-05 playlist-move paradox live cross-check (real libmpv)', () {
    test(
      'mpv actual order matches applyPlaylistMoveForTesting exactly',
      () async {
        final player = await _newIdlePlayer();
        await player.openPlaylist([wavA, wavB, wavC, wavD], play: false);
        await _until(player.playlist, (l) => l.length == 4);

        Future<void> expectMove(int from, int to) async {
          final expected = Player.applyPlaylistMoveForTesting(
            _basenames(player.playlist.value),
            from,
            to,
          );
          player.move(from, to);
          await _pollUntil(
            () => _listEquals(_basenames(player.playlist.value), expected),
            'playlist to settle at $expected after move($from, $to)',
          );
        }

        await expectMove(0, 2);
        await expectMove(0, 1);
        await expectMove(0, 4);
        await expectMove(2, 0);
      },
    );
  });

  group('PLIST-02 open() D-01 replace semantics (real libmpv)', () {
    test(
      'open replaces the playlist and never auto-scans sibling files',
      () async {
        final dir = _subDir(tmp, 'd01');
        final f1 = _writeSilentWav(dir, 'one.wav', seconds: 2);
        final f2 = _writeSilentWav(dir, 'two.wav', seconds: 2);
        final f3 = _writeSilentWav(dir, 'three.wav', seconds: 2);
        final player = await _newIdlePlayer(); // default options: no
        // autocreate-playlist.

        await player.openPlaylist([f1, f2], play: false);
        await _until(player.playlist, (l) => l.length == 2);
        await player.open(f3);
        final after = await _until(player.playlist, (l) => l.length == 1);
        expect(
          _basenames(after),
          ['three.wav'],
          reason:
              'D-01: open replaces the playlist and never expands '
              'siblings by default',
        );
      },
    );
  });
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
