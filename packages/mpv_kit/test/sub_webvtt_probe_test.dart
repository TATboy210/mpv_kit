// Real-libmpv P5 probe for mpv#15172 (headless, vo=null, ao=null): does the
// text of a WebVTT cue reach `sub-text` exactly, or do NOTE / STYLE blocks
// and cue ids leak into it? Two variants: an external `.vtt` written here,
// and the embedded two-track `embedded_vtt.mkv` (committed by 38-01, read
// only). Fails loudly if libmpv cannot be loaded (no silent skip).
//
// Recording instrument only: every value is recorded as read and nothing is
// asserted about it. `exact` says whether `sub-text` equals the cue text
// exactly; `metadataLeaked` says whether it carries text from the NOTE /
// STYLE blocks. Styling (`::cue` colours, fonts) is invisible to `sub-text`
// and is not judged here — it stays a real-window check for the end of the
// phase. Upstream, the reproduction needs VTT embedded in MKV plus a switch
// between tracks; an external file is said not to reproduce (CLAIMED,
// 38-RESEARCH Q8) — the external rows can only confirm or contradict that.
@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

const _caseTimeout = Timeout(Duration(minutes: 1));
const _options = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'keep-open-pause': 'no',
};

const _schema = 'subi-15172-1';

late Directory _tmp;
late String _wav;
late String _vttPath;

// Self-written sample for this repository; nothing is copied from elsewhere.
// A `WEBVTT` header, one NOTE block (one line), one STYLE block, a first cue
// with an id and a second cue without one.
const _noteLine = 'This NOTE block is metadata and is not a cue.';
const _styleLine = '::cue { color: yellow; }';
const _cueOne = 'Cue one text';
const _cueTwo = 'Cue two text';
const _metadataVtt =
    '''
WEBVTT

NOTE
$_noteLine

STYLE
$_styleLine

cue-one
00:00:01.000 --> 00:00:01.800
$_cueOne

00:00:02.500 --> 00:00:03.300
$_cueTwo
''';

/// Text that would prove a NOTE / STYLE block of the external sample leaked.
const _externalLeakMarkers = [_noteLine, '::cue', 'color: yellow'];

/// The embedded sample's cue texts (subtitles/README.md: two WebVTT tracks,
/// T1 `VTT1 line`, T2 `VTT2 line`, same window).
const _vtt1 = 'VTT1 line';
const _vtt2 = 'VTT2 line';

/// The embedded sample's STYLE block is not written here (its spec is the
/// README next to it); these tokens would prove it leaked.
const _embeddedLeakMarkers = ['::cue', 'color:', 'NOTE', 'STYLE'];

void main() {
  final skip = realBundleRequired();
  setUpAll(() {
    _tmp = Directory.systemTemp.createTempSync('mpv_kit_subprobe_p5');
    _wav = writeSilentWav(_tmp, 'media.wav', seconds: 4);
    _vttPath = writeTextFile(_tmp, 'metadata.vtt', _metadataVtt);
  });
  tearDownAll(() => _tmp.deleteSync(recursive: true));

  group('P5 #15172 (real libmpv)', () {
    test('external metadata.vtt at 1.0 s and 2.5 s', () async {
      final p = _newPlayer();
      await openAndWaitRestart(p, _wav, play: false);
      await p.addSubtitle(_vttPath);
      await _untilSubSelected(p);
      await seekAndWaitRestart(p, const Duration(seconds: 1));
      _row(
        variant: 'external',
        t: 1.0,
        subText: p.mpv.getPropertyString('sub-text'),
        expected: _cueOne,
        markers: _externalLeakMarkers,
      );
      await seekAndWaitRestart(p, const Duration(milliseconds: 2500));
      _row(
        variant: 'external',
        t: 2.5,
        subText: p.mpv.getPropertyString('sub-text'),
        expected: _cueTwo,
        markers: _externalLeakMarkers,
      );
    }, timeout: _caseTimeout);

    test('embedded_vtt.mkv at 3.0 s: sid 1 -> 2 -> 1', () async {
      final p = _newPlayer();
      // Read-only sample: the helper re-checks byte count and EBML magic.
      final path = embeddedFixture('embedded_vtt.mkv', 102278);
      await openAndWaitRestart(p, path, play: false);
      await _untilSubSelected(p);
      await seekAndWaitRestart(p, const Duration(seconds: 3));
      _row(
        variant: 'embedded',
        sid: 1,
        t: 3.0,
        subText: p.mpv.getPropertyString('sub-text'),
        expected: _vtt1,
        markers: _embeddedLeakMarkers,
      );
      // `tracks` is the event-fed projection of `track-list`
      // (player.dart:222-226): the synchronous write does not update it, the
      // next track-list event does. Wait for that event (bounded) before
      // reading. The predicate names the sub track on purpose: the file also
      // has an audio track with tid 1, which is selected throughout and
      // would satisfy a bare `id == 1` immediately.
      p.mpv.setProperty('sid', 2);
      await until(p.tracks, (l) => l.any((t) => _isSub(t, 2)));
      _row(
        variant: 'embedded',
        sid: 2,
        t: 3.0,
        subText: p.mpv.getPropertyString('sub-text'),
        expected: _vtt2,
        markers: _embeddedLeakMarkers,
      );
      p.mpv.setProperty('sid', 1);
      await until(p.tracks, (l) => l.any((t) => _isSub(t, 1)));
      _row(
        variant: 'embedded',
        sid: 1,
        t: 3.0,
        subText: p.mpv.getPropertyString('sub-text'),
        expected: _vtt1,
        markers: _embeddedLeakMarkers,
      );
    }, timeout: _caseTimeout);
  }, skip: skip);
}

/// A paused, never-played Player with the probe's pinned options; disposed
/// through `addTearDown` so every case owns exactly its own core.
Player _newPlayer() {
  final p = Player(options: _options);
  addTearDown(p.dispose);
  return p;
}

/// Any selected subtitle track. `await` in statement position on purpose:
/// a `Future<void>` return context would drive `until<T>`'s type argument to
/// `void` and leave the lambda parameters untyped.
Future<void> _untilSubSelected(Player p) async {
  await until(
    p.tracks,
    (l) => l.any((t) => t.type == MpvTrackType.sub && t.selected),
  );
}

/// Subtitle track [id] is selected.
bool _isSub(MpvTrack t, int id) =>
    t.type == MpvTrackType.sub && t.id == id && t.selected;

/// Prints one `subi-15172-1` row: the plan's keys in fixed order, `sid` only
/// on the embedded variant. Nothing here judges the values.
void _row({
  required String variant,
  required double t,
  required String? subText,
  required String expected,
  required List<String> markers,
  int? sid,
}) {
  final text = subText ?? '';
  probeRow(_schema, {
    'variant': variant,
    't': t,
    'sid': ?sid,
    'subText': subText,
    'expected': expected,
    'exact': text == expected,
    'metadataLeaked': markers.any(text.contains),
    // The marker set travels with the row (review IN-07): `false` only means
    // "none of THESE strings appeared", which is weaker for the embedded
    // sample whose STYLE block is not written in this file.
    'leakMarkers': markers,
  });
}
