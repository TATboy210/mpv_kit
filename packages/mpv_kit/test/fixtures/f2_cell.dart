// F2 reproduction cells: one factor per cell, each in its own subprocess.
// The parent harness (f2_repro_test.dart) spawns, observes and records.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

/// Wide upper bound that only caps a hang; a healthy handshake returns far
/// below it, so it delays a failure instead of ever manufacturing a pass.
const Duration _shutdownBound = Duration(seconds: 60);

/// Wide upper bound for the busy-core convergence marker.
const Duration _playingBound = Duration(seconds: 10);

Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);

// ---------------------------------------------------------------------------
// Assert-dialog mitigation, installed inside each subprocess before any
// libmpv work. Process-local only: machine settings are never touched.
// Every symbol resolves through a guarded lookup; a missing export records
// `unavailable` and the cell continues — the degradation is honest, and a
// missing mitigation never fails a cell.
// ---------------------------------------------------------------------------

/// CRT report types (ucrtbase): _CRT_WARN / _CRT_ERROR / _CRT_ASSERT.
const int _crtWarn = 0;
const int _crtError = 1;
const int _crtAssert = 2;

/// _CRTDBG_MODE_FILE: route CRT reports to a file handle chosen by
/// _CrtSetReportFile instead of the debugger dialog.
const int _crtDbgModeFile = 4;

/// _CRTDBG_FILE_STDERR: assert text lands in the captured stderr pipe.
const int _crtDbgFileStderr = 2;

/// kernel32 SetErrorMode flags: suppress critical-error and GP fault boxes so
/// a crashing cell dies fast instead of blocking on a dialog.
const int _semFailcriticalerrors = 0x0001;
const int _semNogpfaulterrorbox = 0x0002;

String _redirectCrtAssertsToStderr() {
  if (!Platform.isWindows) return 'not-applicable';
  try {
    final ucrt = DynamicLibrary.open('ucrtbase.dll');
    final setMode = ucrt
        .lookupFunction<IntPtr Function(IntPtr, IntPtr), int Function(int, int)>(
          '_CrtSetReportMode',
        );
    final setFile = ucrt
        .lookupFunction<IntPtr Function(IntPtr, IntPtr), int Function(int, int)>(
          '_CrtSetReportFile',
        );
    for (final type in const [_crtWarn, _crtError, _crtAssert]) {
      if (setMode(type, _crtDbgModeFile) == -1) return 'unavailable';
      if (setFile(type, _crtDbgFileStderr) == -1) return 'unavailable';
    }
    return 'ok';
  } on Object {
    return 'unavailable';
  }
}

String _suppressProcessErrorBoxes() {
  if (!Platform.isWindows) return 'not-applicable';
  try {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final setErrorMode = kernel32
        .lookupFunction<Uint32 Function(Uint32), int Function(int)>(
          'SetErrorMode',
        );
    setErrorMode(_semFailcriticalerrors | _semNogpfaulterrorbox);
    return 'ok';
  } on Object {
    return 'unavailable';
  }
}

/// `_set_error_mode` modes (ucrtbase): route CRT assert() output to stderr
/// instead of the modal dialog.
const int _outToStderr = 1;

/// Release-CRT assert valve (Phase 32 correction, orchestrator-authorized
/// under user escalation): `_CrtSetReportMode`/`_CrtSetReportFile` above are
/// DEBUG-CRT exports that do not exist in release ucrtbase (lookup error 127,
/// recorded in 32-DECISIONS §F2 as crtRedirect=unavailable). The release
/// valve for assert() output is `_set_error_mode(_OUT_TO_STDERR)`: the assert
/// text lands in the captured stderr pipe instead of the modal dialog.
/// Guarded lookup: a missing export degrades honestly, never a failed cell.
String _routeAssertTextToStderr() {
  if (!Platform.isWindows) return 'not-applicable';
  try {
    final ucrt = DynamicLibrary.open('ucrtbase.dll');
    final setErrorMode = ucrt
        .lookupFunction<IntPtr Function(IntPtr), int Function(int)>(
          '_set_error_mode',
        );
    setErrorMode(_outToStderr);
    return 'ok';
  } on Object {
    return 'unavailable';
  }
}

// ---------------------------------------------------------------------------
// Cells. One factor per cell, minimal assembly, public surface only.
// ---------------------------------------------------------------------------

/// Waits for the core's SHUTDOWN on [events]. A timeout is recorded as a
/// non-zero cell exit with the reason on stderr — honest data for the harness.
Future<void> _awaitShutdown(Stream<MpvEventData> events) async {
  try {
    await events.firstWhere((e) => e is ShutdownEvent).timeout(_shutdownBound);
  } on TimeoutException {
    stderr.writeln(
      'f2-cell: no ShutdownEvent within ${_shutdownBound.inSeconds} s',
    );
    await stderr.flush();
    exit(1);
  }
}

/// Loads a looping local WAV on [parent] and waits until the core reports
/// playing through the owner's own event pump (event-driven convergence, no
/// polling — the marker follows the existing `_busyCore` shape).
Future<void> _busyCore(Mpv parent, String wavPath) async {
  final playing = parent
      .observeProperty('core-idle')
      .firstWhere((v) => v == false)
      .timeout(_playingBound);
  parent.setPropertyString('loop-file', 'inf');
  parent.command(['loadfile', wavPath]);
  await playing;
}

/// f1 `idle handshake via child, real dispose`: does the real-dispose
/// handshake chain alone corrupt an idle core?
Future<void> _f1() async {
  final parent = _create();
  final child = parent.createClient('f2-watch');
  parent.commandString('quit');
  await _awaitShutdown(child.events);
  child.dispose();
  parent.dispose();
}

/// f2 `busy handshake via child, real dispose`: the f1 assembly on a busy
/// core (loop-file=inf, the EOF→loop-restart window of the F2 crash site).
Future<void> _f2(String wavPath) async {
  final parent = _create();
  await _busyCore(parent, wavPath);
  final child = parent.createClient('f2-watch');
  parent.commandString('quit');
  await _awaitShutdown(child.events);
  child.dispose();
  parent.dispose();
}

/// f3 `busy handshake via owning pump, real dispose`: the f2 busy assembly,
/// but no child client — SHUTDOWN is consumed by the owning instance's own
/// live pump. f2 vs f3 isolates the child-client watch factor.
Future<void> _f3(String wavPath) async {
  final parent = _create();
  await _busyCore(parent, wavPath);
  parent.commandString('quit');
  await _awaitShutdown(parent.events);
  parent.dispose();
}

/// f4 `pure product path`: busy playing, then straight to `parent.dispose()`
/// — no quit, no handshake. The teardown rhythm no existing test ever ran.
Future<void> _f4(String wavPath) async {
  final parent = _create();
  await _busyCore(parent, wavPath);
  parent.dispose();
}

/// f5 `idle raw-terminate then fresh-instance churn`: instance A uses the
/// bb75ecc silent-pump construction (null the wakeup callback before any
/// event-producing command, then the bare `terminateDestroy` — the only
/// retained bare-teardown shape), then instance B churns fresh ta
/// allocations so silent corruption from A is detected here, in this same
/// isolated process, instead of in a later victim.
Future<void> _f5() async {
  final a = _create();
  a.bindings.setWakeupCallback(a.handle, nullptr, nullptr);
  a.bindings.terminateDestroy(a.handle);
  for (var round = 0; round < 25; round++) {
    final b = _create();
    for (var i = 0; i < 40; i++) {
      b.getPropertyAsync('demuxer-lavf-list').ignore();
    }
    b.dispose();
  }
}

Future<void> main(List<String> args) async {
  // Mitigation first, before any libmpv work, on every platform branch.
  final crt = _redirectCrtAssertsToStderr();
  final errmode = _suppressProcessErrorBoxes();
  final assertRoute = _routeAssertTextToStderr();
  // One mitigation line; the parent harness parses it into the F2-REPRO row
  // (the regex anchors only the crt=/errmode= prefix — the appended
  // seterrmode column records the release-CRT valve alongside them).
  print('F2-MITIG crt=$crt errmode=$errmode seterrmode=$assertRoute');
  if (args.isEmpty) {
    stderr.writeln('usage: dart run test/fixtures/f2_cell.dart <f1..f5> <busy.wav>');
    await stderr.flush();
    exit(1);
  }
  final wavPath = args.length > 1 ? args[1] : '';
  try {
    switch (args.first) {
      case 'f1':
        await _f1();
      case 'f2':
        await _f2(wavPath);
      case 'f3':
        await _f3(wavPath);
      case 'f4':
        await _f4(wavPath);
      case 'f5':
        await _f5();
      default:
        stderr.writeln('f2-cell: unknown cell ${args.first}');
        await stderr.flush();
        exit(1);
    }
  } on Object catch (error, stack) {
    stderr.writeln('f2-cell ${args.first} failed: $error\n$stack');
    await stderr.flush();
    exit(1);
  }
  // A cell that ends without dispose() (f5's bare teardown) leaves its
  // NativeCallable open, which keeps this isolate alive; exit explicitly so
  // the harness always sees a terminal exit code.
  await stdout.flush();
  exit(0);
}
