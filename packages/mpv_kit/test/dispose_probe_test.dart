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
/// Value = the exact number of C5-PROBE rows the cell must emit.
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

void main() {
  // Collection, not verification: every segment x scenario cell runs in its
  // own subprocess (the F2 ruling), so a crash corrupts only that cell. The
  // harness forwards the cell's C5-PROBE rows verbatim (the key-order
  // contract inside each row belongs to the fixture). A failing cell is
  // recorded and the grid moves on — one cell's crash must never starve the
  // measurements behind it; the accumulated failures fail the test at the
  // end, so the collection log keeps every cell's outcome.
  test('ten-segment subprocess probe', () async {
    final failures = <String>[];
    for (final entry in _cells.entries) {
      final proc = await Process.start(
        Platform.resolvedExecutable,
        ['run', 'test/fixtures/c5_probe_cell.dart', entry.key],
        environment: _childEnv(),
      );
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
      final rows = out
          .toString()
          .split('\n')
          .where((line) => line.startsWith('C5-PROBE '))
          .toList();
      for (final row in rows) {
        print(row);
      }
      if (timedOut) {
        failures.add('cell ${entry.key} hung; stderr:\n$err');
      }
      if (code != 0) {
        failures.add(
          'cell ${entry.key} crashed (exit $code); stderr:\n$err',
        );
      }
      if (rows.length != entry.value) {
        failures.add(
          'cell ${entry.key} emitted ${rows.length} C5-PROBE rows, expected '
          '${entry.value} — a missing row is that segment\'s lost measurement '
          '(32-03 decision data); stderr:\n$err',
        );
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n\n'));
  }, timeout: const Timeout(Duration(minutes: 15)));
}
