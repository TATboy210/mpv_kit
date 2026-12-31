// Real-libmpv P2 probe for mpv#16580 (headless, vo=null, ao=null): what does
// `sub-reload` do to `sid` / `secondary-sid` and to the track list?
// Fails loudly if libmpv cannot be loaded (no silent skip).
//
// Recording instrument, not a safety assertion: `expect` pins the step-1
// preconditions only; every value of steps 2-5 is recorded as read. The
// expectation the SUMMARY compares these rows against comes from source
// (38-RESEARCH Q5): `cmd_track_reload` only reloads external tracks
// (`command.c:6841`), removes the old track and re-adds the file under a new
// tid (`find_new_tid` = largest same-type tid still present + 1,
// `loadfile.c:498`), then switches the new track in as the MAIN track
// (`command.c:6871`); removing a selected track first clears its slot
// (`mp_deselect_track`, `loadfile.c:903`). `sub-reload` is an async command —
// the track-list change arrives after its reply, so every step waits for it.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

const _caseTimeout = Timeout(Duration(minutes: 2));
const _options = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'keep-open-pause': 'no',
};

/// Observation window for a reload whose track list is not expected to
/// change (steps 4 and 5). Running out of it is recorded as
/// `windowTimedOut` — never a failure — and the final comparison with the
/// baseline is recorded next to it as `finalSameAsBefore`, because the
/// window alone cannot tell "unchanged" from "changed, then quiet" (review
/// WR-04).
const _changeWindow = Duration(seconds: 5);

late Directory _tmp;
late String _wav;
late String _xPath;
late String _yPath;

void main() {
  final skip = realBundleRequired();
  setUpAll(() {
    _tmp = Directory.systemTemp.createTempSync('mpv_kit_subprobe_p2');
    _wav = writeSilentWav(_tmp, 'media.wav', seconds: 10);
    _xPath = writeTextFile(_tmp, 'X.ass', _singleLineAss('X: external one'));
    _yPath = writeTextFile(_tmp, 'Y.ass', _singleLineAss('Y: external two'));
  });
  tearDownAll(() => _tmp.deleteSync(recursive: true));

  group('P2 #16580', () {
    test(
      'steps 1-4: external X.ass + Y.ass — reload main, secondary, current',
      () async {
        final p = _newPlayer();
        // Step 1: baseline. X becomes the selected main track; Y is added
        // unselected and then made the secondary one.
        await openAndWaitRestart(p, _wav, play: false);
        await p.addSubtitle(_xPath);
        await until(
          p.tracks,
          (l) => l.any(
            (t) => t.id == 1 && t.type == MpvTrackType.sub && t.selected,
          ),
        );
        final sid1 = p.mpv.getProperty('sid');
        expect(
          sid1,
          1,
          reason:
              'precondition: X.ass must be the selected main subtitle '
              '(sid read $sid1)',
        );
        await p.addSubtitle(_yPath, select: false);
        await until(
          p.tracks,
          (l) => l.any((t) => t.id == 2 && t.type == MpvTrackType.sub),
        );
        expect(
          _subTrack(_snapshot(p), 2)?.selected,
          isFalse,
          reason: 'precondition: Y.ass must be added unselected',
        );
        p.mpv.setProperty('secondary-sid', 2);
        final secondary1 = p.mpv.getProperty('secondary-sid');
        expect(
          secondary1,
          2,
          reason: 'precondition: secondary-sid did not take (read $secondary1)',
        );
        // `tracks` is the event-fed projection of `track-list`
        // (player.dart:222-226): the synchronous write above does not update
        // it, the next track-list event does. Wait for that event (bounded)
        // before reading, or the snapshot is still the pre-write one.
        await until(p.tracks, _bothSubsSelected);
        final s1 = _snapshot(p);
        final subSelected1 = [
          for (var i = 0; i < s1.trackIds.length; i++)
            if (s1.trackIds[i].startsWith('sub:')) s1.selected[i],
        ];
        expect(
          subSelected1,
          [true, true],
          reason:
              'precondition: main and secondary must both read selected '
              '(got $subSelected1)',
        );
        _row16580(step: '1-baseline', s: s1, hit: false);

        // Step 2: reload the main track (tid 1).
        await p.mpv.commandAsync(['sub-reload', '1']).result;
        await until(
          p.tracks,
          (l) => l.any((t) => t.id == 3 && t.type == MpvTrackType.sub),
        );
        final s2 = _snapshot(p);
        final reloadedX = _subTrack(s2, 3);
        _row16580(
          step: '2-reload-main',
          s: s2,
          hit:
              s2.sid == 3 &&
              s2.secondarySid == 2 &&
              !s2.trackIds.contains('sub:1') &&
              reloadedX?.externalBasename == _basename(_xPath),
        );

        // Step 3: reload the secondary track (tid 2).
        await p.mpv.commandAsync(['sub-reload', '2']).result;
        await until(
          p.tracks,
          (l) => l.any((t) => t.id == 4 && t.type == MpvTrackType.sub),
        );
        final s3 = _snapshot(p);
        final formerMain = _subTrack(s3, 3);
        final reloadedY = _subTrack(s3, 4);
        _row16580(
          step: '3-reload-secondary',
          s: s3,
          hit:
              s3.sid == 4 &&
              s3.secondarySid == false &&
              formerMain?.selected == false &&
              reloadedY?.externalBasename == _basename(_yPath),
        );

        // Step 4 (optional): `sub-reload` without an argument = the current
        // main track. Subscribe first: with one other sub track left the
        // re-added file gets its own tid back, so the list can come out
        // identical — then no track-list event fires at all, and running out
        // of the window is the observation.
        final before4 = _snapshot(p);
        final settled = p.tracks.stream
            .firstWhere((l) => _sameAs(l, before4))
            .timeout(_changeWindow);
        // A non-MpvException from the reload must not leave `settled` to
        // complete unhandled 5 s later and bury the real error (review WR-03).
        settled.ignore();
        String? error4;
        var windowTimedOut4 = false;
        try {
          await p.mpv.commandAsync(['sub-reload']).result;
        } on MpvException catch (e) {
          error4 = e.toString();
        }
        try {
          await settled;
        } on TimeoutException {
          // Recorded as windowTimedOut below; whether the list ended up the
          // same is recorded next to it (review WR-04).
          windowTimedOut4 = true;
        }
        final s4 = _snapshot(p);
        final mainBefore = before4.sid is int
            ? _subTrack(before4, before4.sid as int)
            : null;
        final mainAfter = s4.sid is int ? _subTrack(s4, s4.sid as int) : null;
        _row16580(
          step: '4-reload-current',
          s: s4,
          hit:
              mainAfter != null &&
              mainBefore != null &&
              mainAfter.selected &&
              mainAfter.externalBasename == mainBefore.externalBasename &&
              s4.secondarySid == before4.secondarySid,
          extra: {
            'trackIdsBefore': before4.trackIds,
            'reloadError': error4,
            'windowTimedOut': windowTimedOut4,
            'finalSameAsBefore': _sameAs(p.tracks.value, before4),
          },
        );
      },
      timeout: _caseTimeout,
    );

    test(
      'step 5: embedded track — sub-reload is expected to be refused',
      () async {
        final p = _newPlayer();
        final path = embeddedFixture('embedded_ass.mkv', 102783);
        await openAndWaitRestart(p, path, play: false);
        await until(
          p.tracks,
          (l) => l.any((t) => t.type == MpvTrackType.sub && t.selected),
        );
        final before = _snapshot(p);
        // Subscribe first: the manual limits sub-reload to external files, so
        // the expectation is an error and an unchanged track list — any change
        // arriving inside the window would be the observation that matters.
        final changed = p.tracks.stream
            .firstWhere((l) => !_sameAs(l, before))
            .timeout(_changeWindow);
        changed.ignore(); // review WR-03, see step 4
        String? reloadError;
        var windowTimedOut5 = false;
        try {
          await p.mpv.commandAsync(['sub-reload', '1']).result;
        } on MpvException catch (e) {
          reloadError = e.toString();
        }
        try {
          await changed;
        } on TimeoutException {
          // No change inside the window; recorded below.
          windowTimedOut5 = true;
        }
        _row16580(
          step: '5-embedded',
          s: _snapshot(p),
          hit: null,
          extra: {
            'reloadError': reloadError,
            'trackIdsBefore': before.trackIds,
            'windowTimedOut': windowTimedOut5,
            'finalSameAsBefore': _sameAs(p.tracks.value, before),
          },
        );
      },
      timeout: _caseTimeout,
    );
  }, skip: skip);
}

/// A paused, never-played Player with the probe's pinned options; disposed
/// through `addTearDown` so every case owns exactly its own core.
Player _newPlayer() {
  final p = Player(options: _options);
  addTearDown(p.dispose);
  return p;
}

/// One read of the observables, taken together. `sid` / `secondarySid` are
/// the raw property values (an int tid, or `false` for "no"). The three lists
/// follow `track-list` order; ids are spelled `<type>:<id>` because mpv
/// numbers ids per type (audio 1 and sub 1 coexist in one file).
typedef _Snapshot = ({
  Object? sid,
  Object? secondarySid,
  List<String> trackIds,
  List<bool> selected,
  List<String?> externalBasename,
});

_Snapshot _snapshot(Player p) {
  final rows = trackRows(p);
  return (
    sid: p.mpv.getProperty('sid'),
    secondarySid: p.mpv.getProperty('secondary-sid'),
    trackIds: [for (final r in rows) '${r['type']}:${r['id']}'],
    selected: [for (final r in rows) r['selected'] == true],
    externalBasename: [
      for (final r in rows) _basenameOf(r['external-filename']),
    ],
  );
}

/// The `sub:<id>` entry of [s], or null when that sub track is absent.
({bool selected, String? externalBasename})? _subTrack(_Snapshot s, int id) {
  final i = s.trackIds.indexOf('sub:$id');
  return i < 0
      ? null
      : (selected: s.selected[i], externalBasename: s.externalBasename[i]);
}

/// Whether the live [tracks] projection reads exactly like [s] (ids and
/// selection, in order).
bool _sameAs(List<MpvTrack> tracks, _Snapshot s) {
  final ids = [for (final t in tracks) '${t.type.name}:${t.id}'];
  final selected = [for (final t in tracks) t.selected];
  return ids.join(',') == s.trackIds.join(',') &&
      selected.join(',') == s.selected.join(',');
}

/// Step-1 wait: exactly two sub tracks, both selected (main + secondary).
bool _bothSubsSelected(List<MpvTrack> tracks) {
  final subs = tracks.where((t) => t.type == MpvTrackType.sub).toList();
  return subs.length == 2 && subs.every((t) => t.selected);
}

/// Prints one `subi-16580-1` row: the plan's keys in fixed order, then
/// [extra]. Nothing here judges the values — `hit` is passed in already
/// computed from them.
void _row16580({
  required String step,
  required _Snapshot s,
  required bool? hit,
  Map<String, Object?> extra = const {},
}) {
  probeRow('subi-16580-1', {
    'step': step,
    'sid': s.sid,
    'secondarySid': s.secondarySid,
    'trackIds': s.trackIds,
    'selected': s.selected,
    'externalBasename': s.externalBasename,
    'hit': hit,
    ...extra,
  });
}

/// Basenames are compared, never full paths: mpv may respell the path it was
/// given (playlist_test.dart:91-95 does the same for playlist entries).
String _basename(String path) => path.split(RegExp(r'[\\/]')).last;
String? _basenameOf(Object? path) => path is String ? _basename(path) : null;

/// A minimal `.ass` with one `Dialogue` carrying [text] over the same window
/// as the overlap sample.
String _singleLineAss(String text) =>
    '''
[Script Info]
ScriptType: v4.00+

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,20,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,1,0,2,10,10,10,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.50,0:00:07.50,Default,,0,0,0,,$text
''';
