// Shared helper for the Phase 38 subtitle probes. The `sub_*_test.dart`
// files import it by relative path (`import 'fixtures/subtitle_probe.dart';`).
// It is a plain library, not a test: it never imports the test framework and
// carries no `@TestOn` — `expect` / `test()` belong to the callers. Every wait
// it offers is event-driven and bounded; nothing here sleeps or retries.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';

/// Upper bound for every event wait in the probes (thumbnail_test.dart:64).
const Duration probeTimeout = Duration(seconds: 30);

/// Real-bundle gate for a probe suite (first line of its `main()`).
///
/// Returns `null` when libmpv loads; the skip reason `'libmpv not available'`
/// when it does not and `MPV_KIT_REQUIRE_LIBMPV` is unset; throws
/// [StateError] when it does not and the variable is set, so a CI run fails
/// instead of skipping silently. Narrow catch on purpose: only a missing
/// library is a gate, anything else surfaces.
String? realBundleRequired() {
  try {
    MpvLibrary.open();
    return null;
  } on MpvLibraryNotFound {
    if (Platform.environment['MPV_KIT_REQUIRE_LIBMPV'] != null) {
      throw StateError(
        'libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not be '
        'loaded — set MPV_KIT_LIBMPV_PATH (see README)',
      );
    }
    return 'libmpv not available';
  }
}

/// Writes [seconds] of silent 8 kHz mono 16-bit PCM as a WAV file and
/// returns its path.
///
/// Seek probes need a source with exact, index-free seeking: lavfi sources
/// are not seekable in mpv's demuxer cache (`seekable-ranges` stays empty)
/// and their low-level seeks land on arbitrary frames, which made a lavfi
/// seek test pass only when it caught a transient position.
String writeSilentWav(Directory dir, String name, {double seconds = 8}) {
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

/// Writes [content] to `<dir>/<name>` (UTF-8, newlines as written) and returns
/// the path. External `.ass` / `.srt` samples are written at run time into a
/// temp directory; the path keeps the platform's own separators.
String writeTextFile(Directory dir, String name, String content) {
  final path = '${dir.path}${Platform.pathSeparator}$name';
  File(path).writeAsStringSync(content);
  return path;
}

/// Writes `overlap.ass` and returns its path: three `Dialogue` events with
/// fully overlapping windows (`0:00:00.50` -> `0:00:07.50`, style `Default`,
/// texts `A: alpha line` / `B: bravo line` / `C: charlie line`). All three
/// are on screen together at 3.0 s, so a healthy track reads back 3 lines.
/// The text is written for this repository; nothing is copied from elsewhere.
String writeOverlapAss(Directory dir) => writeTextFile(dir, 'overlap.ass', '''
[Script Info]
ScriptType: v4.00+

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,20,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,1,0,2,10,10,10,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.50,0:00:07.50,Default,,0,0,0,,A: alpha line
Dialogue: 0,0:00:00.50,0:00:07.50,Default,,0,0,0,,B: bravo line
Dialogue: 0,0:00:00.50,0:00:07.50,Default,,0,0,0,,C: charlie line
''');

/// Absolute path of a read-only embedded sample committed by plan 38-01
/// under `test/fixtures/subtitles/` (spec: the README next to it).
///
/// `dart test` runs with the package root as the working directory, so the
/// package-relative spelling is tried first and the repository-relative one
/// second. The file is read back on every call: its byte count must equal
/// [expectedBytes] and its first four bytes must be the Matroska EBML magic
/// (`1A 45 DF A3`), otherwise it counts as missing. Samples are only ever
/// read — never written, regenerated or produced by any tool here.
String embeddedFixture(String name, int expectedBytes) {
  const dir = 'test/fixtures/subtitles';
  final spellings = <String>['$dir/$name', 'packages/mpv_kit/$dir/$name'];
  for (final spelling in spellings) {
    final file = File(spelling);
    if (!file.existsSync()) continue;
    final bytes = file.readAsBytesSync();
    final head = ByteData.sublistView(bytes);
    final intact =
        bytes.length == expectedBytes &&
        bytes.length >= 4 &&
        head.getUint8(0) == 0x1A &&
        head.getUint8(1) == 0x45 &&
        head.getUint8(2) == 0xDF &&
        head.getUint8(3) == 0xA3;
    if (!intact) break;
    return file.resolveSymbolicLinksSync();
  }
  throw StateError(
    'embedded fixture $name is missing or corrupted — '
    'see test/fixtures/subtitles/README.md',
  );
}

/// Opens [path] and returns once the core reports `playback-restart` for it.
///
/// The subscription is taken before the command because the event may arrive
/// before `open` returns (thumbnail_test.dart:376-381); the wait is bounded
/// by [probeTimeout]. `Player.open` itself resolves as soon as mpv *accepts*
/// the `loadfile`, so this is the convergence signal every probe needs first.
Future<void> openAndWaitRestart(
  Player player,
  String path, {
  bool play = false,
}) async {
  final restarted = player.mpv.events
      .firstWhere((e) => e is PlaybackRestartEvent)
      .timeout(probeTimeout);
  // If open throws, nobody awaits `restarted`; without this it would complete
  // with a TimeoutException 30 s later as an unhandled async error that masks
  // the real failure (review WR-03). `await restarted` below still throws.
  restarted.ignore();
  await player.open(path, play: play);
  await restarted;
}

/// Seeks to [to] (`absolute+exact` unless [exact] is false) and returns once
/// the core reports `playback-restart` for the seek — same subscribe-first
/// order as [openAndWaitRestart].
Future<void> seekAndWaitRestart(
  Player player,
  Duration to, {
  bool exact = true,
}) async {
  final restarted = player.mpv.events
      .firstWhere((e) => e is PlaybackRestartEvent)
      .timeout(probeTimeout);
  restarted.ignore(); // see openAndWaitRestart (review WR-03)
  await player.seek(to, exact: exact);
  await restarted;
}

/// Resolves with the value of [state] once [ok] holds for it: immediately
/// when it already does, otherwise on the first stream change that satisfies
/// it, bounded by [timeout] (player_test.dart:15-17).
Future<T> until<T>(
  MpvState<T> state,
  bool Function(T) ok, {
  Duration timeout = const Duration(seconds: 10),
}) => ok(state.value)
    ? Future.value(state.value)
    : state.stream.firstWhere(ok).timeout(timeout);

/// Line count of the `sub-text` pull property, empty lines dropped. Several
/// on-screen events are joined with `\n`, so the count is the observable for
/// "how many subtitle events are on screen".
int subTextLines(Player player) =>
    (player.mpv.getPropertyString('sub-text') ?? '')
        .split('\n')
        .where((line) => line.isNotEmpty)
        .length;

/// `sub-start` / `sub-end` of the current (bitmap) subtitle in seconds, or
/// `null` when neither is available (= no subtitle on screen). Both may be
/// unavailable, so they are read through `tryGetProperty`.
({double? start, double? end})? subStartEnd(Player player) {
  final start = player.mpv.tryGetProperty('sub-start');
  final end = player.mpv.tryGetProperty('sub-end');
  final double? secondsStart = start is num ? start.toDouble() : null;
  final double? secondsEnd = end is num ? end.toDouble() : null;
  if (secondsStart == null && secondsEnd == null) return null;
  return (start: secondsStart, end: secondsEnd);
}

/// Raw `track-list` maps in track order. `MpvTrack` has no named
/// `external-filename` / `main-selection` fields, so probes read those keys
/// from `.raw` (models.dart:100-101) instead of casting the property.
List<Map<String, Object?>> trackRows(Player player) =>
    player.tracks.value.map((t) => t.raw).toList(growable: false);

/// Prints one probe evidence row: `SUBI-PROBE {json}` with the key order
/// `schema`, the row's own keys, then `os` (thumbnail_test.dart:82-93). The
/// key order is the contract and the SUMMARY quotes these lines verbatim.
/// A row must not carry its own `schema` (it would override the argument);
/// `os` is appended only when the row does not already supply one (review
/// IN-09), so a caller-provided platform value is never silently replaced.
/// SUBI-PROBE {"schema":"subi-p0-1","probe":"mpv-version","version":"mpv 0.42.0","os":"windows"}
void probeRow(String schema, Map<String, Object?> row) {
  final full = <String, Object?>{
    'schema': schema,
    ...row,
    if (!row.containsKey('os')) 'os': Platform.operatingSystem,
  };
  print('SUBI-PROBE ${jsonEncode(full)}');
}

/// Four disjoint cues for exact seeks and subtitle stepping.
String writeSequentialSrt(Directory dir, String name) =>
    writeTextFile(dir, name, '''
1
00:00:00,500 --> 00:00:01,500
one

2
00:00:02,000 --> 00:00:03,000
two

3
00:00:03,500 --> 00:00:04,500
three

4
00:00:05,000 --> 00:00:06,000
four
''');

/// mpv's memory stream consumes the literal bytes after the prefix.
String memorySubtitleUrl(String srt) => 'memory://$srt';

/// Owned by the caller, along with [parent].
Directory createAwkwardPathDir(Directory parent) =>
    Directory('${parent.path}${Platform.pathSeparator}带 空格 %25 目录')
      ..createSync();
