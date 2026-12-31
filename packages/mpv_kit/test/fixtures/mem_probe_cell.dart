// mem_probe_cell.dart - SUBI-04 memory observation cells (P8 blur / P9 DirectWrite): record-only, one mode per process (Phase 38, plan 38-05).
// Every memory number only ever reaches a SUBI-PROBE evidence line (schema subi-mem-1): the cell records Working Set / Private Bytes / Handles of its own PID and prints least-squares slopes, never asserting or thresholding a value.
// Picture carrier: the committed 160x90 embedded_srt.mkv (a lavfi source cannot seek exactly); under vo=null subtitles rasterize at the video frame size, so the magnitude recorded here is a lower bound only (real-size measurement belongs to Phase 41 MEM).

import 'dart:convert';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';

import 'subtitle_probe.dart';

/// Picture carrier of both modes: the committed 160x90 / 10 fps / 10 s
/// `embedded_srt.mkv` (38-01 fixture, read-only through [embeddedFixture]),
/// carrying the blur-heavy external `.ass` through `sub-files`. A lavfi source
/// was tried first and is not usable here: it cannot seek exactly
/// (`subtitle_probe.dart` :43-46) — a seek to 0.6 s parks at the end of the
/// 2 s clip, where the subtitle events are over, so most samples had no
/// subtitle on screen. Under `vo=null` subtitles rasterize at the video
/// frame size, so this carrier yields a lower-bound magnitude only; the
/// embedded SRT track is never the selected one ([_requireExternalSubtitleSelected]).
final String _carrier = embeddedFixture('embedded_srt.mkv', 102154);

/// Seek targets (seconds) and `sub-scale` values rotated per iteration. With
/// k = lcm(5, 4) = 20 iterations every (position, scale) pair is visited once.
const _positions = <double>[0.2, 0.6, 1.0, 1.4, 1.8];
const _scales = <double>[1.00, 1.01, 1.02, 1.03];

/// Headless options shared by every Player the cell creates. The subtitle is
/// attached through `sub-files`, the runtime path-list option (options.c:729).
/// `sub-file` is only a CLI alias in mpv 0.42.0 (options.c:730
/// `OPT_CLI_ALIAS("sub-files-append")`, resolved by the CLI / config-file
/// parser alone): set through libmpv at create time it is recorded by
/// `Mpv.create` as `option not found` and silently ignored, so the first run
/// of this cell (de9b63e) measured without any subtitle track. The blur
/// segments add `sub-ass-override`; P9 leaves it to the mpv default (plan
/// 38-05: the treatment segment's options with `sub-ass-override` not set).
/// [_requireExternalSubtitleSelected] guards the loading after every open.
Map<String, String> _baseOptions(String assPath) => {
  'vo': 'null',
  'ao': 'null',
  'idle': 'yes',
  'sub-files': assPath,
};

/// Writes `blur_heavy.ass` into [dir] and returns its path: 20 fully
/// overlapping events (0:00:00.00 - 0:00:02.00); event j carries
/// `{\blur<j+11>\fs<j+99>\bord12\shad4}` so font size and blur radius differ
/// per event and no two events share a glyph bitmap cache key. The text is
/// written for this repository; nothing is copied from elsewhere.
String _writeBlurHeavyAss(Directory dir) {
  final b = StringBuffer()
    ..writeln('[Script Info]')
    ..writeln('ScriptType: v4.00+')
    ..writeln('PlayResX: 1920')
    ..writeln('PlayResY: 1080')
    ..writeln()
    ..writeln('[V4+ Styles]')
    ..writeln(
      'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding',
    )
    ..writeln(
      'Style: Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,1,2,10,10,10,1',
    )
    ..writeln()
    ..writeln('[Events]')
    ..writeln(
      'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text',
    );
  for (var j = 1; j <= 20; j++) {
    b.writeln(
      'Dialogue: 0,0:00:00.00,0:00:02.00,Default,,0,0,0,,{\\blur${j + 11}\\fs${j + 99}\\bord12\\shad4}重模糊字幕行 $j',
    );
  }
  return writeTextFile(dir, 'blur_heavy.ass', b.toString());
}

/// One memory sample of this very process, read by PID through PowerShell
/// (38-RESEARCH.md CE-5: `Get-Counter` instance names are unreliable once
/// several dart processes exist). The script is a raw string and only its
/// `__PID__` placeholder is replaced, by this process's integer [pid].
/// Returns `(ws, pb, handles)`, the three integers PowerShell printed; an
/// unreadable sample throws [StateError] so the cell exits 1 instead of
/// printing zeros as if it had measured something.
({int ws, int pb, int handles}) _sample() {
  const script =
      r'$p = Get-Process -Id __PID__; "{0},{1},{2}" -f $p.WorkingSet64, $p.PrivateMemorySize64, $p.Handles';
  final result = Process.runSync('powershell.exe', [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    script.replaceFirst('__PID__', '$pid'),
  ]);
  final stdoutText = result.stdout as String;
  final lines = const LineSplitter().convert(stdoutText);
  final parts = lines.isEmpty ? const <String>[] : lines.first.split(',');
  final ws = parts.length == 3 ? int.tryParse(parts[0].trim()) : null;
  final pb = parts.length == 3 ? int.tryParse(parts[1].trim()) : null;
  final handles = parts.length == 3 ? int.tryParse(parts[2].trim()) : null;
  if (ws == null || pb == null || handles == null) {
    throw StateError(
      'memory sample unreadable (exit ${result.exitCode}): stdout=${stdoutText.trim()} stderr=${(result.stderr as String).trim()}',
    );
  }
  return (ws: ws, pb: pb, handles: handles);
}

/// `ProcessName` of this PID, read the same way as [_sample] (`Get-Process
/// -Id`): the `self` row carries it so the SUMMARY can state which process
/// the numbers below belong to (probe_receipt assumption 1 expects `dartvm`).
String _processName() {
  final result = Process.runSync('powershell.exe', [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    '(Get-Process -Id $pid).ProcessName',
  ]);
  final name = (result.stdout as String).trim();
  if (name.isEmpty) {
    throw StateError(
      'process name unreadable (exit ${result.exitCode}): ${(result.stderr as String).trim()}',
    );
  }
  return name;
}

/// Validity guard used by both modes right after `openAndWaitRestart`: the
/// track `sid` selects — looked up live in `track-list` through the same node
/// the `tracks` projection reads (player.dart `_maps`), never the lagging
/// projection itself — must be `type: sub` AND `external: true`, i.e. the
/// blur-heavy `.ass`. "Some subtitle is selected" is not enough: the carrier
/// carries an embedded SRT, and a silently selected embedded track would make
/// the cell measure an unrelated three-line subtitle. Anything else throws
/// [StateError], which takes the cell down the `mem-cell <mode> failed: ...`
/// + `exit(1)` path, so an unloaded or wrong subtitle can never pass for a
/// subtitle scenario.
void _requireExternalSubtitleSelected(Player player) {
  final sid = player.mpv.tryGetProperty('sid');
  final tracks = player.mpv.tryGetProperty('track-list');
  Map<String, Object?>? selected;
  if (sid is num && tracks is List<Object?>) {
    for (final t in tracks.whereType<Map<String, Object?>>()) {
      if (t['id'] is num && t['id'] == sid) {
        selected = t;
        break;
      }
    }
  }
  if (selected == null ||
      selected['type'] != 'sub' ||
      selected['external'] != true) {
    throw StateError(
      'the selected subtitle track is not the external blur_heavy.ass (sid=$sid, selected=$selected): the memory numbers would not be the blur scenario',
    );
  }
}

/// Frame size of the freshly opened [player] as `"<width>x<height>"`, read
/// back from the `width` / `height` properties for the `self` row: under
/// `vo=null` this is the size the subtitles rasterize at, so every evidence
/// file states its own scale.
String _videoSize(Player player) {
  final w = player.mpv.tryGetProperty('width');
  final h = player.mpv.tryGetProperty('height');
  if (w is! num || h is! num) {
    throw StateError('video frame size unreadable (width=$w, height=$h)');
  }
  return '${w}x$h';
}

/// Static facts of this process for the `self` row (everything except `mode`
/// and `video`, which the modes add once the first player is open).
Map<String, Object?> _selfFacts() => {
  'kind': 'self',
  'pid': pid,
  'proc': _processName(),
  'dart': Platform.version.split(' ').first.split('.').take(3).join('.'),
  'os': Platform.operatingSystem,
  'libmpv': MpvLibrary.resolvedPath,
};

/// Prints one evidence line: `SUBI-PROBE {json}` of [row] behind the fixed
/// `schema` key, so every row starts `{"schema":"subi-mem-1","mode":...`. The
/// key order is the contract (subtitle_probe.dart `probeRow`, c5 cell
/// `_probe`); the SUMMARY quotes these lines verbatim.
void _row(Map<String, Object?> row) {
  print(
    'SUBI-PROBE ${jsonEncode(<String, Object?>{'schema': 'subi-mem-1', ...row})}',
  );
}

/// Least-squares slope of [ys] over [xs] (dy per unit of x), rounded to three
/// decimals; 0.0 for a degenerate fit (fewer than two distinct x values).
double _slope(List<double> xs, List<double> ys) {
  final n = xs.length;
  if (n < 2) return 0.0;
  final mx = xs.reduce((a, b) => a + b) / n;
  final my = ys.reduce((a, b) => a + b) / n;
  var num = 0.0;
  var den = 0.0;
  for (var i = 0; i < n; i++) {
    num += (xs[i] - mx) * (ys[i] - my);
    den += (xs[i] - mx) * (xs[i] - mx);
  }
  return den == 0 ? 0.0 : ((num / den) * 1000).round() / 1000;
}

int _min(List<int> values) => values.reduce((a, b) => a < b ? a : b);

int _max(List<int> values) => values.reduce((a, b) => a > b ? a : b);

/// [text] cut to its first 40 code points (the `sub-text` of 20 overlapping
/// events is far longer than an evidence line needs).
String _clip(String text) =>
    text.runes.length <= 40 ? text : String.fromCharCodes(text.runes.take(40));

/// `blur <k>` (P8): a control segment (`sub-ass-override=strip`, every `\blur`
/// removed) and a treatment segment (`sub-ass-override=yes`, `\blur`
/// honoured), each exactly [k] iterations of seek -> `sub-scale` nudge ->
/// subtitled screenshot -> `sub-text` -> memory sample, so the two segments
/// differ in that one option only. Each segment closes with a `summary` row;
/// the mode closes with exactly one `delta` row (treatment max minus control
/// max). The loop count is fixed, never time-based. [selfFacts] become the
/// `self` row once the first player of the process is open and guarded.
Future<void> _blur(int k, Map<String, Object?> selfFacts) async {
  final dir = await Directory.systemTemp.createTemp('mpv_kit_subi_mem');
  try {
    final assPath = _writeBlurHeavyAss(dir);
    final maxima = <String, ({int ws, int pb})>{};
    for (final scenario in const ['strip', 'yes']) {
      final watch = Stopwatch()..start();
      final player = Player(
        options: {..._baseOptions(assPath), 'sub-ass-override': scenario},
      );
      final t = <int>[];
      final ws = <int>[];
      final pb = <int>[];
      try {
        await openAndWaitRestart(player, _carrier, play: false);
        _requireExternalSubtitleSelected(player);
        if (scenario == 'strip') {
          // First player of the process: the `self` row is the first
          // SUBI-PROBE line and carries the frame size read back from it.
          _row({'mode': 'blur', ...selfFacts, 'video': _videoSize(player)});
        }
        for (var i = 0; i < k; i++) {
          final position = _positions[i % _positions.length];
          final scale = _scales[i % _scales.length];
          await seekAndWaitRestart(
            player,
            Duration(milliseconds: (position * 1000).round()),
          );
          player.mpv.setPropertyString('sub-scale', scale.toStringAsFixed(2));
          await player.screenshot(includeSubtitles: true);
          final subText = player.mpv.getPropertyString('sub-text') ?? '';
          final s = _sample();
          final tMs = watch.elapsedMilliseconds;
          t.add(tMs);
          ws.add(s.ws);
          pb.add(s.pb);
          _row({
            'mode': 'blur',
            'kind': 'sample',
            'scenario': scenario,
            't': tMs,
            'ws': s.ws,
            'pb': s.pb,
            'handles': s.handles,
            'subScale': scale,
            'subText': _clip(subText),
          });
        }
        _row({
          'mode': 'blur',
          'kind': 'summary',
          'scenario': scenario,
          't': watch.elapsedMilliseconds,
          'samples': t.length,
          'ws_first': ws.first,
          'ws_min': _min(ws),
          'ws_max': _max(ws),
          'pb_first': pb.first,
          'pb_min': _min(pb),
          'pb_max': _max(pb),
          'pb_slope_bps': _slope(
            t.map((ms) => ms / 1000).toList(),
            pb.map((v) => v.toDouble()).toList(),
          ),
        });
      } finally {
        await player.dispose();
      }
      maxima[scenario] = (ws: _max(ws), pb: _max(pb));
    }
    _row({
      'mode': 'blur',
      'kind': 'delta',
      'ws_max_delta': maxima['yes']!.ws - maxima['strip']!.ws,
      'pb_max_delta': maxima['yes']!.pb - maxima['strip']!.pb,
    });
  } finally {
    try {
      dir.deleteSync(recursive: true);
    } on Object {
      // Best-effort cleanup; a locked file must not fail the cell.
    }
  }
}

/// `directwrite <n>` (P9): [n] iterations, each one complete Player (an mpv
/// core with its own `ASS_Library` and DirectWrite font provider) opened,
/// seeked twice with a subtitled screenshot at each stop, disposed, and only
/// then sampled by PID, so every sample is taken with that core gone. One
/// `summary` row closes the mode. [selfFacts] become the `self` row once the
/// first player of the process is open and guarded.
Future<void> _directwrite(int n, Map<String, Object?> selfFacts) async {
  final dir = await Directory.systemTemp.createTemp('mpv_kit_subi_mem');
  try {
    final assPath = _writeBlurHeavyAss(dir);
    final watch = Stopwatch()..start();
    final ws = <int>[];
    final pb = <int>[];
    final handles = <int>[];
    for (var i = 1; i <= n; i++) {
      final player = Player(options: _baseOptions(assPath));
      try {
        await openAndWaitRestart(player, _carrier, play: false);
        _requireExternalSubtitleSelected(player);
        if (i == 1) {
          // First player of the process: the `self` row is the first
          // SUBI-PROBE line and carries the frame size read back from it.
          _row({
            'mode': 'directwrite',
            ...selfFacts,
            'video': _videoSize(player),
          });
        }
        await seekAndWaitRestart(player, const Duration(milliseconds: 500));
        await player.screenshot(includeSubtitles: true);
        await seekAndWaitRestart(player, const Duration(milliseconds: 1500));
        await player.screenshot(includeSubtitles: true);
      } finally {
        await player.dispose();
      }
      final s = _sample();
      ws.add(s.ws);
      pb.add(s.pb);
      handles.add(s.handles);
      _row({
        'mode': 'directwrite',
        'kind': 'sample',
        'i': i,
        't': watch.elapsedMilliseconds,
        'ws': s.ws,
        'pb': s.pb,
        'handles': s.handles,
      });
    }
    final xs = List<double>.generate(n, (i) => (i + 1).toDouble());
    _row({
      'mode': 'directwrite',
      'kind': 'summary',
      'n': n,
      't': watch.elapsedMilliseconds,
      'pb_first': pb.first,
      'pb_last': pb.last,
      'pb_min': _min(pb),
      'pb_max': _max(pb),
      'pb_slope_b_per_iter': _slope(xs, pb.map((v) => v.toDouble()).toList()),
      'handles_first': handles.first,
      'handles_last': handles.last,
      'handles_slope_per_iter': _slope(
        xs,
        handles.map((v) => v.toDouble()).toList(),
      ),
      'ws_first': ws.first,
      'ws_last': ws.last,
    });
  } finally {
    try {
      dir.deleteSync(recursive: true);
    } on Object {
      // Best-effort cleanup; a locked file must not fail the cell.
    }
  }
}

Future<void> main(List<String> args) async {
  // The subtitle text is Chinese; a redirected dart stdout would otherwise
  // encode it in the system code page and the evidence files would not be
  // UTF-8.
  stdout.encoding = utf8;
  final mode = args.length == 2 ? args[0] : '';
  final n = args.length == 2 ? int.tryParse(args[1]) : null;
  if ((mode != 'blur' && mode != 'directwrite') || n == null || n <= 0) {
    stderr.writeln(
      'usage: dart run test/fixtures/mem_probe_cell.dart <blur|directwrite> <n>   (n = positive integer: iterations per segment for blur, iterations for directwrite)',
    );
    await stderr.flush();
    exit(77);
  }
  // Windows-only by design (DirectWrite + PowerShell Get-Process sampling):
  // on any other host a ProcessException would exit 1, which this cell's
  // convention reads as "measurement failed" rather than "not applicable"
  // (review IN-05).
  if (!Platform.isWindows) {
    stderr.writeln(
      'mem-cell is Windows-only (PowerShell Get-Process sampling)',
    );
    await stderr.flush();
    exit(77);
  }
  try {
    final skip = realBundleRequired();
    if (skip != null) {
      throw StateError(skip);
    }
    final selfFacts = _selfFacts();
    if (mode == 'blur') {
      await _blur(n, selfFacts);
    } else {
      await _directwrite(n, selfFacts);
    }
  } on Object catch (error, stack) {
    stderr.writeln('mem-cell $mode failed: $error\n$stack');
    await stderr.flush();
    exit(1);
  }
  await stdout.flush();
  exit(0);
}
