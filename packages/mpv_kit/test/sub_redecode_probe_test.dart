// Real-libmpv P1 probe for mpv#19022 / #19050 (headless, vo=null, ao=null):
// do on-screen overlapping subtitle events disappear after an option change
// that rebuilds the subtitle track (UPDATE_SUB_HARD) while paused?
// Fails loudly if libmpv cannot be loaded (no silent skip).
//
// This is a recording instrument, not a safety assertion: a case passes when
// its preconditions hold and one definite value was observed and printed as a
// `SUBI-PROBE` row (`expect` pins preconditions only — never "must hit" or
// "must not hit"). Root-cause chain behind the SUMMARY's file:line column
// (38-RESEARCH Q4): the HARD update drops and rebuilds the ASS objects
// (`sd_ass.c:1101-1106`), then `sub_redecode_cached_packets` redecodes from
// `cached_pkt_pos` only (`dec_sub.c:413`) because earlier packets were
// already released by `update_pkt_cache` (`dec_sub.c:327`; `sub_delay` is
// applied twice on that path, `dec_sub.c:321` and `dec_sub.c:350`). The probe
// only observes the vendored tree — it changes nothing there.
@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

/// The position every variant reads at. `hit` is judged only while the
/// playback position is still here (±[_tolerance] seconds).
const _target = Duration(seconds: 3);
const _targetSeconds = 3.0;
const _tolerance = 0.01;

const _caseTimeout = Timeout(Duration(minutes: 2));
const _options = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'keep-open-pause': 'no',
};

const _srtSample = '''
1
00:00:00,500 --> 00:00:07,500
A: alpha line

2
00:00:00,500 --> 00:00:07,500
B: bravo line

3
00:00:00,500 --> 00:00:07,500
C: charlie line
''';

late Directory _tmp;
late String _wav;
late String _ass;
late String _srt;

void main() {
  final skip = realBundleRequired();
  setUpAll(() {
    _tmp = Directory.systemTemp.createTempSync('mpv_kit_subprobe_p1');
    _wav = writeSilentWav(_tmp, 'media.wav', seconds: 10);
    _ass = writeOverlapAss(_tmp);
    _srt = writeTextFile(_tmp, 'overlap.srt', _srtSample);
  });
  tearDownAll(() => _tmp.deleteSync(recursive: true));

  group('P1 #19022 / #19050 family', () {
    test(
      'A + N: external ASS, HARD rebuild while paused, then a same-position nudge',
      () async {
        final p = _newPlayer();
        final before = await _externalBefore(p, _ass);
        final a = _writeAndRead(p, 'sub-ass-override', 'force');
        _row(
          probe: 'A',
          variant: 'ass',
          option: 'sub-ass-override',
          value: 'force',
          before: before,
          after: a.after,
          timePosAfter: a.timePos,
        );
        // N (U4): the same position once more — do the lines come back, and
        // does the position even move?
        await seekAndWaitRestart(p, _target);
        final nudgeAfter = subTextLines(p);
        final nudgePos = p.mpv.tryGetProperty('time-pos');
        _row(
          probe: 'N',
          variant: 'ass',
          option: 'seek',
          value: '3.0',
          before: before,
          after: a.after,
          timePosAfter: nudgePos,
          extra: {
            'afterNudge': nudgeAfter,
            'timePosChanged': nudgePos != a.timePos,
          },
        );
      },
      timeout: _caseTimeout,
    );

    test(
      'B: #19050 — alternating HARD writes at the same paused position',
      () async {
        final p = _newPlayer();
        final before = await _externalBefore(p, _ass);
        const writes = <(String, Object?)>[
          ('sub-ass', 'no'),
          ('sub-ass', 'yes'),
          ('sub-ass-style-overrides', 'FontName=Arial'),
          ('sub-ass-style-overrides', ''),
        ];
        for (final (option, value) in writes) {
          final r = _writeAndRead(p, option, value);
          _row(
            probe: 'B',
            variant: 'ass',
            option: option,
            value: value,
            before: before,
            after: r.after,
            timePosAfter: r.timePos,
          );
        }
      },
      timeout: _caseTimeout,
    );

    test('C: control, external ASS — OSD-only options', () async {
      final p = _newPlayer();
      final before = await _externalBefore(p, _ass);
      await _control(p, before, 'ass');
    }, timeout: _caseTimeout);

    test('C: control, embedded ASS track — OSD-only options', () async {
      final p = _newPlayer();
      final path = embeddedFixture('embedded_ass.mkv', 102783);
      final before = await _embeddedBefore(p, path);
      await _control(p, before, 'embedded-ass');
    }, timeout: _caseTimeout);

    test(
      'D: sub-delay matrix — delay written before the seek, then A\'s change',
      () async {
        for (final delay in const <double>[0, 0.5, -0.29]) {
          final p = _newPlayer();
          final before = await _externalBefore(
            p,
            _ass,
            beforeSeek: (q) => q.mpv.setProperty('sub-delay', delay),
          );
          final r = _writeAndRead(p, 'sub-ass-override', 'force');
          _row(
            probe: 'D',
            variant: 'ass',
            option: 'sub-ass-override',
            value: 'force',
            before: before,
            after: r.after,
            timePosAfter: r.timePos,
            extra: {'delay': delay},
          );
        }
      },
      timeout: _caseTimeout,
    );

    test('S: external SRT — HARD rebuild while paused', () async {
      final p = _newPlayer();
      final before = await _externalBefore(p, _srt);
      final r = _writeAndRead(p, 'sub-ass-override', 'force');
      _row(
        probe: 'S',
        variant: 'srt',
        option: 'sub-ass-override',
        value: 'force',
        before: before,
        after: r.after,
        timePosAfter: r.timePos,
      );
    }, timeout: _caseTimeout);

    test(
      'E-A + R: embedded ASS track — HARD rebuild, then nudge away and back',
      () async {
        final p = _newPlayer();
        final path = embeddedFixture('embedded_ass.mkv', 102783);
        final before = await _embeddedBefore(p, path);
        final e = _writeAndRead(p, 'sub-ass-override', 'force');
        _row(
          probe: 'E-A',
          variant: 'embedded-ass',
          option: 'sub-ass-override',
          value: 'force',
          before: before,
          after: e.after,
          timePosAfter: e.timePos,
        );
        // R: the reported recovery recipe — step off the position by 10 ms,
        // then return to it.
        await seekAndWaitRestart(p, const Duration(milliseconds: 3010));
        await seekAndWaitRestart(p, _target);
        _recoveryRow(
          probe: 'R',
          before: before,
          after: e.after,
          value: '3.01,3.0',
          p: p,
        );
      },
      timeout: _caseTimeout,
    );

    test('E-S: embedded SRT track — HARD rebuild while paused', () async {
      final p = _newPlayer();
      final path = embeddedFixture('embedded_srt.mkv', 102154);
      final before = await _embeddedBefore(p, path);
      final r = _writeAndRead(p, 'sub-ass-override', 'force');
      _row(
        probe: 'E-S',
        variant: 'embedded-srt',
        option: 'sub-ass-override',
        value: 'force',
        before: before,
        after: r.after,
        timePosAfter: r.timePos,
      );
    }, timeout: _caseTimeout);

    test(
      'R2: embedded ASS track — one same-position seek after the HARD rebuild',
      () async {
        final p = _newPlayer();
        final path = embeddedFixture('embedded_ass.mkv', 102783);
        final before = await _embeddedBefore(p, path);
        final e = _writeAndRead(p, 'sub-ass-override', 'force');
        await seekAndWaitRestart(p, _target);
        _recoveryRow(
          probe: 'R2',
          before: before,
          after: e.after,
          value: '3.0',
          p: p,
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

/// External precondition: the shared 10 s WAV plus [subtitlePath] as an
/// external track, paused, exact seek to the target. [beforeSeek] runs after
/// the track is selected and before the seek (D writes `sub-delay` there).
/// Returns the `sub-text` line count at the target, which must be 3 — the
/// three overlapping events are on screen together — otherwise something
/// other than the defect is being measured.
Future<int> _externalBefore(
  Player p,
  String subtitlePath, {
  void Function(Player p)? beforeSeek,
}) async {
  await openAndWaitRestart(p, _wav, play: false);
  await p.addSubtitle(subtitlePath);
  await until(
    p.tracks,
    (l) => l.any((t) => t.type == MpvTrackType.sub && t.selected),
  );
  if (beforeSeek != null) beforeSeek(p);
  await seekAndWaitRestart(p, _target);
  return _linesAtTarget(p);
}

/// Embedded precondition: the 38-01 sample at [path] (its default track is
/// selected on its own, so no `sub-add`), paused, exact seek to the target.
Future<int> _embeddedBefore(Player p, String path) async {
  await openAndWaitRestart(p, path, play: false);
  await until(
    p.tracks,
    (l) => l.any((t) => t.type == MpvTrackType.sub && t.selected),
  );
  await seekAndWaitRestart(p, _target);
  return _linesAtTarget(p);
}

int _linesAtTarget(Player p) {
  final before = subTextLines(p);
  expect(
    before,
    3,
    reason:
        'precondition: the three overlapping events must be on screen '
        'together at 3.0 s (read $before lines)',
  );
  return before;
}

/// C: the OSD-only control — `sub-font-size` 45 -> 35 -> 65 and `sub-pos`
/// 100 -> 95 -> 65, one row per write. Source says these only redraw the
/// OSD (UPDATE_OSD), so the count is expected to stay at [before]; what is
/// recorded is what was read.
Future<void> _control(Player p, int before, String variant) async {
  const writes = <(String, Object?)>[
    ('sub-font-size', 45),
    ('sub-font-size', 35),
    ('sub-font-size', 65),
    ('sub-pos', 100),
    ('sub-pos', 95),
    ('sub-pos', 65),
  ];
  for (final (option, value) in writes) {
    final r = _writeAndRead(p, option, value);
    _row(
      probe: 'C',
      variant: variant,
      option: option,
      value: value,
      before: before,
      after: r.after,
      timePosAfter: r.timePos,
    );
  }
}

/// R / R2 row: the count after the recovery seeks, read on [p].
void _recoveryRow({
  required String probe,
  required int before,
  required int after,
  required String value,
  required Player p,
}) {
  _row(
    probe: probe,
    variant: 'embedded-ass',
    option: 'seek',
    value: value,
    before: before,
    after: after,
    timePosAfter: p.mpv.tryGetProperty('time-pos'),
    extra: {'afterRecover': subTextLines(p)},
  );
}

/// Writes one option and reads the observable right after it: the `sub-text`
/// line count and the raw `time-pos` it was taken at. The write is
/// synchronous — a HARD rebuild completes before `setProperty` returns.
({int after, Object? timePos}) _writeAndRead(
  Player p,
  String option,
  Object? value,
) {
  p.mpv.setProperty(option, value);
  return (after: subTextLines(p), timePos: p.mpv.tryGetProperty('time-pos'));
}

/// Prints one `subi-19022-1` row: the common keys in fixed order, then
/// [extra]. `hit` is computed here, once, from measured values only:
/// `after < before`, judged solely while the playback position is still on
/// the target (±[_tolerance] s). A position that drifted elsewhere turns
/// "0 lines" into "no subtitle at this time" rather than "events lost", so
/// `hit` is null then and the SUMMARY has to say so.
void _row({
  required String probe,
  required String variant,
  required String option,
  required Object? value,
  required int before,
  required int after,
  required Object? timePosAfter,
  Map<String, Object?> extra = const {},
}) {
  final double? pos = timePosAfter is num ? timePosAfter.toDouble() : null;
  final bool? hit = pos != null && (pos - _targetSeconds).abs() <= _tolerance
      ? after < before
      : null;
  probeRow('subi-19022-1', {
    'probe': probe,
    'variant': variant,
    'option': option,
    'value': value,
    'before': before,
    'after': after,
    'timePosAfter': pos,
    'hit': hit,
    ...extra,
  });
}
