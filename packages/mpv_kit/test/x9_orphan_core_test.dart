// X9 orphan-core reproduction instrument (33-05): the harness spawns each
// cell (test/fixtures/x9_cell.dart) in its own dart subprocess, so a crash
// corrupts only that cell and is recorded as data, never as a host failure.
//
// THIS FILE IS A REPRODUCTION INSTRUMENT, NOT A SAFETY ASSERTION: the
// outcome rows it prints are the qualification input for the blocking
// decision checkpoint (33-05 Task 2) — a clean outcome supports "this
// construction produced no detectable crash on this machine", it does NOT
// support "safe". Outcome is recorded, never asserted to a single value
// (the C5-FINDING recording contract): a cell crash or hang does not fail
// this suite.
@TestOn('vm')
@Tags(['failure-injection'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Per-cell hang cap (a duration boundary, not a per-case annotation): a
/// cell that neither exits nor crashes inside it is killed, and the kill is
/// that cell's recorded data point (kind=timeout). Same cell-bound
/// convention as f2_repro_test.dart.
const Duration _cellBound = Duration(seconds: 90);

/// Drain bound for a killed child's pipes; never wait unbounded.
const Duration _drainBound = Duration(seconds: 10);

/// x9-idle (negative control: no event sources — the wakeup should never
/// fire) and x9-playing (positive probe: EOF/events arrive after the helper
/// isolate is dead). Harvest order is fixed: idle first, playing second.
const List<String> _cells = ['idle', 'playing'];

/// Prepends the pinned bundle's lib directory to PATH for the child so its
/// libmpv dependency closure resolves, exactly like the existing verify
/// commands do for the host process. `MPV_KIT_LIBMPV_PATH` is inherited.
Map<String, String> _childEnv() {
  final dll = Platform.environment['MPV_KIT_LIBMPV_PATH'];
  var path = Platform.environment['PATH'] ?? '';
  if (dll != null && dll.isNotEmpty) {
    final libDir = File(dll).parent.path;
    final separator = Platform.isWindows ? ';' : ':';
    path = '$libDir$separator$path';
  }
  return <String, String>{...Platform.environment, 'PATH': path};
}

/// Last 200 characters of [err] with control characters stripped; CRT assert
/// text is untrusted output and only ever travels as this data excerpt.
String _stderrTail(StringBuffer err) {
  final clean = err.toString().replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ');
  return clean.length > 200 ? clean.substring(clean.length - 200) : clean;
}

void main() {
  test('x9 orphan-core cells', () async {
    // cell → schema token of its evidence row. Both tokens count toward the
    // pass condition; the KEY ORDER inside each row is the contract:
    //   X9-PROBE   {"schema":"x9-cell-1","cell":…,"exitCode":…,"orphanLeaked":true,"os":…}
    //   X9-FINDING {"schema":"x9-finding-1","cell":…,"kind":"crash|timeout","exitCode":…,"stderrTail":…,"os":…}
    final rows = <String, String>{};
    for (final cell in _cells) {
      final proc = await Process.start(
        Platform.resolvedExecutable,
        ['run', 'test/fixtures/x9_cell.dart', cell],
        environment: _childEnv(),
      );
      final out = StringBuffer();
      final err = StringBuffer();
      final drained = Future.wait([
        proc.stdout.transform(utf8.decoder).forEach(out.write),
        proc.stderr.transform(utf8.decoder).forEach(err.write),
      ]);
      final exitCodeValue = await proc.exitCode.timeout(
        _cellBound,
        onTimeout: () {
          proc.kill(ProcessSignal.sigkill);
          return -9;
        },
      );
      // A killed child may leave its pipes open briefly; never wait unbounded.
      await drained.timeout(_drainBound, onTimeout: () => <void>[]);

      // Honest mitigation note for the §X9 table (not an evidence row): the
      // cell's own X9-MITIG line, parsed straight from its stdout.
      final mitig = RegExp(
        r'X9-MITIG crt=(\S+) errmode=(\S+) seterrmode=(\S+)',
      ).firstMatch(out.toString());
      print(
        'x9-cell "$cell" mitigation crt=${mitig?.group(1) ?? 'unknown'} '
        'errmode=${mitig?.group(2) ?? 'unknown'} '
        'seterrmode=${mitig?.group(3) ?? 'unknown'}',
      );

      if (exitCodeValue == 0) {
        // Clean outcome: orphan constructed, window passed, process exited 0
        // — no detectable native failure on this machine.
        print(
          'X9-PROBE ${jsonEncode(<String, Object?>{
            'schema': 'x9-cell-1',
            'cell': cell,
            'exitCode': exitCodeValue,
            'orphanLeaked': true,
            'os': Platform.operatingSystem,
          })}',
        );
        rows[cell] = 'x9-cell-1';
      } else {
        // Crash / hang outcome — recorded data, never a suite failure.
        // -9 is this harness's own bounded kill (kind=timeout); every other
        // non-zero exit is recorded as kind=crash (the f2 convention:
        // crashed = exitCode != 0).
        print(
          'X9-FINDING ${jsonEncode(<String, Object?>{
            'schema': 'x9-finding-1',
            'cell': cell,
            'kind': exitCodeValue == -9 ? 'timeout' : 'crash',
            'exitCode': exitCodeValue,
            'stderrTail': _stderrTail(err),
            'os': Platform.operatingSystem,
          })}',
        );
        rows[cell] = 'x9-finding-1';
      }
    }
    // The single pass condition: both cells produced exactly one evidence
    // row (PROBE or FINDING both count) and every harvest completed inside
    // its bound (a bound-kill is itself the recorded kind=timeout outcome).
    expect(rows.keys, containsAll(_cells));
  }, timeout: const Timeout(Duration(minutes: 15)));
}
