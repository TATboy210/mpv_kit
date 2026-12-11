// F2 reproduction matrix: each cell runs in its own subprocess, so a crash
// corrupts only that cell and is recorded as data, never as a host failure.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';

/// Per-cell hang cap (a duration boundary, not a per-case annotation): a cell
/// that neither exits nor crashes inside it is killed, and the kill is that
/// cell's recorded data point.
const Duration _cellBound = Duration(seconds: 90);

/// Drain bound for a killed child's pipes; never wait unbounded.
const Duration _drainBound = Duration(seconds: 10);

const List<String> _cells = ['f1', 'f2', 'f3', 'f4', 'f5'];

late final Directory _wavDir;
late final String _busyWavPath;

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

/// Last 200 characters of [err] with control characters stripped; CRT assert
/// text is untrusted output and only ever travels as this data excerpt.
String _stderrTail(StringBuffer err) {
  final clean = err.toString().replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ');
  return clean.length > 200 ? clean.substring(clean.length - 200) : clean;
}

void main() {
  setUpAll(() async {
    _wavDir = await Directory.systemTemp.createTemp('mpv_kit_f2_repro');
    _busyWavPath = _writeSilentWav(_wavDir, 'busy.wav');
  });
  tearDownAll(() {
    try {
      _wavDir.deleteSync(recursive: true);
    } on Object {
      // Best-effort cleanup; a locked file must not fail the suite.
    }
  });

  // The single pass condition: every cell leaves exactly one evidence row —
  // F2-REPRO {"schema":"f2-repro-1","cell":...} — with the key order
  // schema/cell/exitCode/crashed/stderrTail/crtRedirect/errorMode/os. A cell
  // crash, non-zero exit or degraded mitigation is data, never a failure:
  // this host process only spawns, observes, drains and prints, and
  // attribution belongs to the classification step, not the matrix.
  test('f2 matrix', () async {
    for (final cell in _cells) {
      final proc = await Process.start(
        Platform.resolvedExecutable,
        ['run', 'test/fixtures/f2_cell.dart', cell, _busyWavPath],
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
      final mitig = RegExp(
        r'F2-MITIG crt=(\S+) errmode=(\S+)',
      ).firstMatch(out.toString());
      print(
        'F2-REPRO ${jsonEncode(<String, Object?>{
          'schema': 'f2-repro-1',
          'cell': cell,
          'exitCode': exitCodeValue,
          'crashed': exitCodeValue != 0,
          'stderrTail': _stderrTail(err),
          'crtRedirect': mitig?.group(1) ?? 'unknown',
          'errorMode': mitig?.group(2) ?? 'unknown',
          'os': Platform.operatingSystem,
        })}',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 15)));
}
