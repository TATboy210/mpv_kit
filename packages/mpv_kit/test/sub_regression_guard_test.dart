// Regression guards for the "known unaffected" subtitle items (headless,
// vo=null, ao=null): the default SDR path of mpv#18286 and the zero-duration
// ASS event of mpv#18532 / #18856. Unlike the probes, these ASSERT exact
// values: an mpv or FFmpeg upgrade that flips a default, or changes what a
// zero-duration marker does to the first line, must turn this file red here
// instead of surfacing at the user's — which is why it needs the real libmpv
// and not a mock. Fails loudly if libmpv cannot be loaded (no silent skip).
//
// P7 is version-aware (user ruling 2026-12-31): FFmpeg < 9 keeps the first
// line and must; FFmpeg >= 9 (libavformat 63.x) drops it in assdec.c
// (mpv#18532 / #18856) and that known upstream behaviour is pinned as the
// expected one — both directions turn red when they change.
@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

const _schema = 'subi-guard-1';
const _caseTimeout = Timeout(Duration(minutes: 1));
const _plain = <String, String>{'vo': 'null', 'ao': 'null'};

const _p6Reason =
    'resync with the mpv default if an mpv upgrade flips it; this library '
    'never sets it';
const _p7Reason =
    'FFmpeg < 9 keeps the first line after a zero-duration event (mpv #18532 / '
    '#18856); red here means that behaviour changed — check the FFmpeg version '
    'first, then this library';
const _p7Ffmpeg9Reason =
    'FFmpeg >= 9 (libavformat 63.x) drops the first line after a zero-duration '
    'event in assdec.c (mpv #18532 / #18856): measured on the CI legs that '
    'link FFmpeg 9 (native-verify run 52920857502 — macOS and Windows x64 read '
    'libavformat 63.16.100 and sub-text "" at t=1.0, while the Linux leg on '
    'libavformat 60.16.100 reads "First line"). This guard pins that known '
    'upstream behaviour; red here means FFmpeg or mpv changed it';
const _p7Ffmpeg9FinalReason =
    'on FFmpeg >= 9 the first line is dropped by assdec.c but the final line '
    'stays (native-verify run 52925929781: "Final line" at t=2.5 on macOS '
    'arm64, Windows x64 and Windows arm64). This assertion is what tells a '
    'dropped first line apart from a track that cannot be read at all '
    '(review WR-05)';

const _firstLine = 'First line';
const _finalLine = 'Final line';

/// First number of mpv's `ffmpeg-version` (`av_version_info()`, e.g. "8.1.3"
/// or "n8.1.3"), or null when it cannot be read.
int? _ffmpegMajor(String version) {
  final m = RegExp(r'(\d+)\.\d+').firstMatch(version);
  return m == null ? null : int.parse(m.group(1)!);
}

/// Self-written sample for this repository: a zero-duration `Dialogue`
/// marker with empty text at 0:00:00.00, followed by two timed lines
/// (0.50-1.50 s, 2.00-3.00 s). Written for this repository; nothing is
/// copied from elsewhere.
const _zeroMarkerAss =
    '''
[Script Info]
ScriptType: v4.00+

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,20,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,1,0,2,10,10,10,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.00,0:00:00.00,Default,,0,0,0,,
Dialogue: 0,0:00:00.50,0:00:01.50,Default,,0,0,0,,$_firstLine
Dialogue: 0,0:00:02.00,0:00:03.00,Default,,0,0,0,,$_finalLine
''';

void main() {
  final skip = realBundleRequired();
  late Directory tmp;
  setUpAll(
    () => tmp = Directory.systemTemp.createTempSync('mpv_kit_subprobe_guard'),
  );
  tearDownAll(() => tmp.deleteSync(recursive: true));

  group('P6 / P7 regression guards (real libmpv)', () {
    test('P6 #18286: target-colorspace-hint defaults to auto (the mpv default) '
        'on a bare Mpv and on Player', () {
      // Same shape as player_test.dart:627-647 — mpv's own default and this
      // library's Player side by side, so a default that drifts on either
      // side fails here. The source-side half of this guard (no hand-written
      // lib/ code references the option) lives in the plan's verify.
      final raw = Mpv.create(options: _plain);
      addTearDown(raw.dispose);
      final rawValue = raw.getPropertyString('target-colorspace-hint');
      probeRow(_schema, {'probe': 'p6-raw', 'value': rawValue});
      expect(rawValue, 'auto', reason: _p6Reason);

      final p = Player(options: _plain);
      addTearDown(p.dispose);
      final playerValue = p.mpv.getPropertyString('target-colorspace-hint');
      probeRow(_schema, {'probe': 'p6-player', 'value': playerValue});
      expect(playerValue, 'auto', reason: _p6Reason);
    });

    test('P7 #18532 / #18856: a zero-duration marker does not drop the first '
        'line', () async {
      final wav = writeSilentWav(tmp, 'media.wav', seconds: 4);
      final ass = writeTextFile(tmp, 'zero_marker.ass', _zeroMarkerAss);
      final p = Player(options: _plain);
      addTearDown(p.dispose);
      final ffmpeg = p.mpv.getPropertyString('ffmpeg-version') ?? '';
      final major = _ffmpegMajor(ffmpeg);
      // An unreadable version stays on the strict side (the historical
      // expectation); only a version that says >= 9 flips the assertion.
      final dropsFirstLine = major != null && major >= 9;
      await openAndWaitRestart(p, wav, play: false);
      await p.addSubtitle(ass);
      await until(
        p.tracks,
        (l) => l.any((t) => t.type == MpvTrackType.sub && t.selected),
      );
      await seekAndWaitRestart(p, const Duration(seconds: 1));
      final first = p.mpv.getPropertyString('sub-text') ?? '';
      probeRow(_schema, {
        'probe': 'p7-first',
        't': 1.0,
        'subText': first,
        'expectedContains': dropsFirstLine ? null : _firstLine,
        'ffmpeg': ffmpeg,
        'ffmpegMajor': major,
        'dropsFirstLine': dropsFirstLine,
      });
      if (dropsFirstLine) {
        expect(first, isNot(contains(_firstLine)), reason: _p7Ffmpeg9Reason);
      } else {
        expect(first, contains(_firstLine), reason: _p7Reason);
      }
      await seekAndWaitRestart(p, const Duration(milliseconds: 2500));
      final last = p.mpv.getPropertyString('sub-text') ?? '';
      probeRow(_schema, {
        'probe': 'p7-final',
        't': 2.5,
        'subText': last,
        'expectedContains': _finalLine,
      });
      // Asserted on BOTH branches (review WR-05): with only the negative
      // "first line is gone" assertion on FFmpeg >= 9, a track that cannot be
      // read at all would pass too. The final line is what separates the two.
      expect(
        last,
        contains(_finalLine),
        reason: dropsFirstLine ? _p7Ffmpeg9FinalReason : _p7Reason,
      );
    }, timeout: _caseTimeout);
  }, skip: skip);
}
