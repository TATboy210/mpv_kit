// Headless integration tests against a real libmpv (vo=null, ao=null).
// Fails loudly if libmpv cannot be loaded (no silent skip).
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Per-cell hang cap (a duration boundary, not a per-case annotation): a
/// cell that neither exits nor crashes inside it is killed, and the kill is
/// that segment's lost measurement (32-03 decision data). Higher than the
/// package:test default, which would fire long before a serial harness
/// reaches this boundary.
const Duration _cellBound = Duration(seconds: 120);

/// Drain bound for a killed child's pipes; never wait unbounded.
const Duration _drainBound = Duration(seconds: 10);

/// The ten-segment measurement grid, one subprocess per segment x scenario.
/// Value = the number of C5-PROBE rows the cell emits on a clean run
/// (reference only: the suite asserts the measured-cells contract, not
/// per-cell completeness — Amendment 2026-12-12).
///
/// Order (user ruling 2026-12-12, instrument-level, measurements untouched):
/// the bridged cells first — they carry the D2-bound / T-BLOCK prologue
/// inputs — then the handshake and teardown cells, and the two I-helper
/// cells last: the first isolated run of `I-helper:idle` aborted (exit 3),
/// so the rerun of that cell doubles as the consistency datapoint for the
/// finding, and a second crash can no longer starve any other cell.
const Map<String, int> _cells = {
  'P-prologue:bridged-blocked': 1,
  'P-shutdown:blocked-readers': 1,
  'P-shutdown:idle-bridge': 1,
  'P-quit:idle': 1,
  'P-SHUTDOWN:idle': 1,
  'P-残余:idle': 1,
  'P-quit:busy': 1,
  'P-SHUTDOWN:busy': 1,
  'P-同步全拆:busy-after-handshake': 1,
  'P-同步全拆:idle': 1,
  'P-同步全拆:busy': 1,
  'P-async:idle': 1,
  'H-join:stuck-source': 1,
  'I-spawn:idle': 1,
  'I-helper:idle': 1,
  'I-helper:busy': 1,
};

/// The two cells whose outcome is first-class recorded data rather than a
/// suite failure (Amendment 2026-12-12, user ruling): the I-helper cells
/// crash or hang on this machine (F3, reproducible), and the probe must
/// stay green on the hosted legs while F3 is captured as per-leg data.
/// They still run, never skipped: a clean run emits a C5-PROBE row, a
/// crash or hang emits a C5-FINDING row — a silently dropped cell would be
/// the harness defect, not data.
const Set<String> _findingCells = {'I-helper:idle', 'I-helper:busy'};

/// Measured-cells contract floor: a hosted leg forwards 14 C5-PROBE rows
/// when the I-helper cells crash there and 16 when they pass — both are
/// complete collections under this bar.
const int _minProbeRows = 12;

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

/// Last 200 characters of [err] with control characters stripped; crash
/// diagnostics are untrusted output and only ever travel as this data
/// excerpt (the same discipline as F2-REPRO's stderrTail).
String _stderrTail(String err) {
  final clean = err.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ');
  return clean.length > 200 ? clean.substring(clean.length - 200) : clean;
}

/// Prints the one C5-FINDING evidence line for a cell that died: non-zero
/// exit (crash), the 120 s kill (timeout), or a spawn failure (spawn-error).
/// e.g. `C5-FINDING {"schema":"c5-finding-1","cell":"I-helper:idle","kind":"crash","exitCode":3,"stderrTail":"","os":"windows"}` —
/// key order is the contract (schema/cell/kind/exitCode/stderrTail/os), the
/// same evidence-row discipline as C5-PROBE and F2-REPRO: the line only
/// ever reaches the log, never an assertion.
void _printFinding({
  required String cell,
  required String kind,
  required int? exitCode,
  required String stderrTail,
}) {
  print(
    'C5-FINDING ${jsonEncode(<String, Object?>{
      'schema': 'c5-finding-1',
      'cell': cell,
      'kind': kind,
      'exitCode': exitCode,
      'stderrTail': stderrTail,
      'os': Platform.operatingSystem,
    })}',
  );
}

void main() {
  // Collection, not verification: every segment x scenario cell runs in its
  // own subprocess (the F2 ruling), so a crash corrupts only that cell. The
  // harness forwards the cell's C5-PROBE rows verbatim (the key-order
  // contract inside each row belongs to the fixture). A cell that dies —
  // non-zero exit, the 120 s kill, or a spawn failure — leaves exactly one
  // C5-FINDING row AFTER its partial C5-PROBE rows are forwarded: a
  // crashing cell is data, never a skip (Amendment 2026-12-12). The final
  // assertions are the measured-cells contract: >= 12 forwarded rows, and
  // every cell outside [_findingCells] exits 0 — a red measurement cell
  // still fails the suite.
  test('ten-segment subprocess probe', () async {
    final measurementFailures = <String>[];
    var probeRows = 0;
    for (final entry in _cells.entries) {
      final Process proc;
      try {
        proc = await Process.start(
          Platform.resolvedExecutable,
          ['run', 'test/fixtures/c5_probe_cell.dart', entry.key],
          environment: _childEnv(),
        );
      } on Object catch (e) {
        // No pipes exist on a spawn failure, so nothing is forwarded and the
        // finding row is the cell's only trace.
        _printFinding(
          cell: entry.key,
          kind: 'spawn-error',
          exitCode: null,
          stderrTail: _stderrTail(e.toString()),
        );
        if (!_findingCells.contains(entry.key)) {
          measurementFailures.add('cell ${entry.key} failed to spawn: $e');
        }
        continue;
      }
      final out = StringBuffer();
      final err = StringBuffer();
      final drained = Future.wait([
        proc.stdout.transform(utf8.decoder).forEach(out.write),
        proc.stderr.transform(utf8.decoder).forEach(err.write),
      ]);
      var timedOut = false;
      final code = await proc.exitCode.timeout(
        _cellBound,
        onTimeout: () {
          timedOut = true;
          proc.kill(ProcessSignal.sigkill);
          return -9;
        },
      );
      // A killed child may leave its pipes open briefly; never wait unbounded.
      await drained.timeout(_drainBound, onTimeout: () => <void>[]);
      // Forward first, then record: the finding row lands after any partial
      // C5-PROBE rows the dying cell managed to emit.
      final rows = out
          .toString()
          .split('\n')
          .where((line) => line.startsWith('C5-PROBE '))
          .toList();
      for (final row in rows) {
        print(row);
      }
      probeRows += rows.length;
      if (timedOut || code != 0) {
        // Timeout outranks crash: a cell killed at the 120 s bound is a
        // timeout finding even though the kill surfaces as exit -9.
        _printFinding(
          cell: entry.key,
          kind: timedOut ? 'timeout' : 'crash',
          exitCode: code,
          stderrTail: _stderrTail(err.toString()),
        );
        if (!_findingCells.contains(entry.key)) {
          measurementFailures.add(
            timedOut
                ? 'cell ${entry.key} hung (killed at the '
                    '${_cellBound.inSeconds}s bound); stderr:\n$err'
                : 'cell ${entry.key} crashed (exit $code); stderr:\n$err',
          );
        }
      }
    }
    expect(
      probeRows,
      greaterThanOrEqualTo(_minProbeRows),
      reason: 'collected $probeRows C5-PROBE rows; the measured-cells '
          'contract needs >= $_minProbeRows — a missing row is that '
          'segment\'s lost measurement (32-03 decision data)',
    );
    expect(
      measurementFailures,
      isEmpty,
      reason: measurementFailures.join('\n\n'),
    );
  }, timeout: const Timeout(Duration(minutes: 15)));
}
