// Ten-segment probe cells: one segment x scenario measurement per process.
// The parent harness (dispose_probe_test.dart) spawns, forwards and asserts.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:mpv_kit/src/core/stream_bridge.dart' show StreamBridge;
import 'package:test/test.dart';

// Measurement shapes moved verbatim from the superseded in-process draft:
// one measurement per cell, several samples inside a measurement, no rerun
// of a scenario anywhere in this file.
const int idleSyncSamples = 10;
const int busySyncSamples = 10;
const int spawnSamples = 20;
const int pendingAsyncRequests = 200;

// Wide upper bounds that only cap a hang; a healthy run finishes far below
// them, so they delay a failure instead of ever manufacturing a pass.
const Duration _shutdownBound = Duration(seconds: 60);
const Duration _playingBound = Duration(seconds: 10);
const Duration _begunBound = Duration(seconds: 60);
const Duration _helperBound = Duration(seconds: 60);
const Duration _disposeBound = Duration(seconds: 120);

late final Directory _wavDir;
late final String _busyWavPath;

/// Cells whose assembly needs the looping busy WAV.
const Set<String> _busyCells = {
  'P-quit:busy',
  'P-SHUTDOWN:busy',
  'P-同步全拆:busy-after-handshake',
  'P-同步全拆:busy',
  'I-helper:busy',
};

Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);

// ---------------------------------------------------------------------------
// Assert-dialog mitigation, installed in this subprocess before any libmpv
// work (same guarded-lookup degradation contract as fixtures/f2_cell.dart).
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
// Shared assembly helpers (verbatim from the superseded draft).
// ---------------------------------------------------------------------------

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

/// Loads a looping local WAV on [parent] and waits until the core reports
/// playing through the independent [watch] client's event stream (event-driven
/// convergence, no polling — the child's own pump receives the core's
/// broadcast events).
Future<void> _busyCore(Mpv parent, Mpv watch) async {
  final playing = watch
      .observeProperty('core-idle')
      .firstWhere((v) => v == false)
      .timeout(_playingBound);
  parent.setPropertyString('loop-file', 'inf');
  parent.command(['loadfile', _busyWavPath]);
  await playing;
}

/// Creates an instance whose core is busy playing a looping local WAV. The
/// observing child stays alive; it is taken down by the owner's dispose
/// cascade in every scenario that uses this helper.
Future<Mpv> _createBusy() async {
  final parent = _create();
  final watch = parent.createClient('c5-probe-busy');
  await _busyCore(parent, watch);
  return parent;
}

/// Stuck-source shape from failure_injection_test.dart:137-163: reads never
/// answer, so the stream stays open until the bridge releases it at shutdown;
/// seek and close answer immediately. [begun] completes the moment the core's
/// read request arrives — the event-driven marker for "the demuxer thread is
/// now blocked inside the Dart read".
final class _BlockedSource implements MpvStreamSource {
  final begun = Completer<void>();

  @override
  int? get size => null;

  @override
  FutureOr<Uint8List> read(int maxBytes) {
    if (!begun.isCompleted) begun.complete();
    return Completer<Uint8List>().future;
  }

  @override
  int seek(int offset) => offset;

  @override
  FutureOr<void> close() {}
}

/// Records and prints exactly one evidence line per completed cell, e.g.
/// `C5-PROBE {"schema":"c5-probe-1","segment":"P-quit","scenario":"idle",...}`.
/// The key order is the contract: 32-02 / 32-06 ledger tooling excerpts the
/// line verbatim. Timing values only ever reach this line, never an
/// assertion. [disposeWallUs] is the cell's end-to-end wall; it defaults to
/// the largest sample for the segments whose sample already is that wall.
/// [helperWallUs] carries the helper variant's helper wall (null elsewhere).
void _probe(
  String segment,
  String scenario,
  List<int> samplesUs, {
  int? disposeWallUs,
  int? helperWallUs,
}) {
  var blockedUs = samplesUs.first;
  var blockedSumUs = 0;
  for (final s in samplesUs) {
    if (s > blockedUs) blockedUs = s;
    blockedSumUs += s;
  }
  final line = jsonEncode(<String, Object?>{
    'schema': 'c5-probe-1',
    'segment': segment,
    'scenario': scenario,
    'samplesUs': samplesUs,
    'platformThreadBlockedUs': blockedUs,
    'platformThreadBlockSumUs': blockedSumUs,
    'disposeWallUs': disposeWallUs ?? blockedUs,
    'helperWallUs': helperWallUs,
    'os': Platform.operatingSystem,
  });
  print('C5-PROBE $line');
}

/// One I-helper sample (verbatim from the superseded draft): replicate the
/// dispose prologue by nulling the wakeup callback BEFORE anything can arm
/// the pump (idle: no command was ever sent; busy: the callback is nulled
/// before loadfile, so the pump stays unarmed while the core plays), then run
/// `mpv_terminate_destroy` inside a one-shot helper isolate whose closure
/// captures only the int address and the String? path (sendability is proven
/// on the first sample — an unsendable capture throws here and fails
/// honestly). The blocking metric is max(prologue, spawn synchronous part,
/// epilogue ~= 0) and the wall runs from the prologue to the helper's return.
Future<void> _helperSample({required bool busy}) async {
  final parent = _create();
  final wall = Stopwatch()..start();
  final prologue = Stopwatch()..start();
  parent.bindings.setWakeupCallback(parent.handle, nullptr, nullptr);
  final prologueUs = prologue.elapsedMicroseconds;
  if (busy) {
    final watch = parent.createClient('c5-probe-helper');
    await _busyCore(parent, watch);
    // The child object is never touched again: once the helper destroys the
    // core its handle is gone, and entering native code would be a
    // use-after-free. Its NativeCallable lives until process end.
  }
  final addr = parent.handle.address;
  final path = MpvLibrary.resolvedPath;
  final spawn = Stopwatch()..start();
  final f = Isolate.run(() {
    final helper = Stopwatch()..start();
    final lib = MpvLibrary.open(path: path);
    lib.terminateDestroy(Pointer<MpvHandle>.fromAddress(addr));
    return helper.elapsedMicroseconds;
  });
  final spawnSyncUs = spawn.elapsedMicroseconds;
  final helperUs = await f.timeout(_helperBound);
  // Epilogue replica ~= 0: everything the real epilogue closes is private
  // (`_wakeup` is not reachable from the public surface) and the bare
  // instance owns nothing else, so the closable remainder is empty.
  const int epilogueUs = 0;
  _probe(
    'I-helper',
    busy ? 'busy' : 'idle',
    [prologueUs, spawnSyncUs, epilogueUs],
    disposeWallUs: wall.elapsedMicroseconds,
    helperWallUs: helperUs,
  );
}

// ---------------------------------------------------------------------------
// Handshake family. Idle cells use the provably-quiescent pump construction
// (A6 self-check family: SHUTDOWN arrives on an independent child client's
// own pump, client.c:576 broadcast — the owner's pump is provably quiescent
// in the idle case and stopped by the real dispose() prologue in the busy
// case). Cleanup after the timed slice goes through the real dispose path;
// only the P-残余 cell performs the bare residual terminate it measures.
// ---------------------------------------------------------------------------

Future<void> _pQuitIdle() async {
  final parent = _create();
  // dispose() prologue step 3 pulled forward: null the wakeup callback
  // before any event-producing command. Native can never call the
  // callback again, so the pump can never be armed — the provably
  // quiescent construction (F1 property).
  parent.bindings.setWakeupCallback(parent.handle, nullptr, nullptr);
  final watch = parent.createClient('c5-probe-shutdown');
  final wall = Stopwatch()..start();
  final sw = Stopwatch()..start();
  parent.commandString('quit');
  final quitUs = sw.elapsedMicroseconds;
  await watch.events
      .firstWhere((e) => e is ShutdownEvent)
      .timeout(_shutdownBound);
  watch.dispose();
  parent.dispose();
  _probe('P-quit', 'idle', [quitUs], disposeWallUs: wall.elapsedMicroseconds);
}

Future<void> _pShutdownIdle() async {
  final parent = _create();
  parent.bindings.setWakeupCallback(parent.handle, nullptr, nullptr);
  final watch = parent.createClient('c5-probe-shutdown');
  final wall = Stopwatch()..start();
  parent.commandString('quit');
  final sw = Stopwatch()..start();
  await watch.events
      .firstWhere((e) => e is ShutdownEvent)
      .timeout(_shutdownBound);
  final shutdownUs = sw.elapsedMicroseconds;
  watch.dispose();
  parent.dispose();
  _probe(
    'P-SHUTDOWN',
    'idle',
    [shutdownUs],
    disposeWallUs: wall.elapsedMicroseconds,
  );
}

Future<void> _pResidualIdle() async {
  final parent = _create();
  parent.bindings.setWakeupCallback(parent.handle, nullptr, nullptr);
  final watch = parent.createClient('c5-probe-shutdown');
  final wall = Stopwatch()..start();
  parent.commandString('quit');
  await watch.events
      .firstWhere((e) => e is ShutdownEvent)
      .timeout(_shutdownBound);
  // The child dies before terminate_destroy: mp_shutdown_clients waits
  // for every client, weak ones included (client.c:561-563).
  watch.dispose();
  final sw = Stopwatch()..start();
  parent.bindings.terminateDestroy(parent.handle);
  final residualUs = sw.elapsedMicroseconds;
  _probe(
    'P-残余',
    'idle',
    [residualUs],
    disposeWallUs: wall.elapsedMicroseconds,
  );
  // The handle is destroyed above; the Mpv object is never touched again
  // (its NativeCallable lives until process end — a probe-only cost).
}

Future<void> _pQuitBusy() async {
  final parent = await _createBusy();
  final watch = parent.createClient('c5-probe-shutdown');
  final wall = Stopwatch()..start();
  final sw = Stopwatch()..start();
  parent.commandString('quit');
  final quitUs = sw.elapsedMicroseconds;
  await watch.events
      .firstWhere((e) => e is ShutdownEvent)
      .timeout(_shutdownBound);
  watch.dispose();
  parent.dispose();
  _probe('P-quit', 'busy', [quitUs], disposeWallUs: wall.elapsedMicroseconds);
}

Future<void> _pShutdownBusy() async {
  final parent = await _createBusy();
  final watch = parent.createClient('c5-probe-shutdown');
  final wall = Stopwatch()..start();
  parent.commandString('quit');
  final sw = Stopwatch()..start();
  await watch.events
      .firstWhere((e) => e is ShutdownEvent)
      .timeout(_shutdownBound);
  final shutdownUs = sw.elapsedMicroseconds;
  watch.dispose();
  parent.dispose();
  _probe(
    'P-SHUTDOWN',
    'busy',
    [shutdownUs],
    disposeWallUs: wall.elapsedMicroseconds,
  );
}

Future<void> _pSyncBusyAfterHandshake() async {
  final parent = await _createBusy();
  final watch = parent.createClient('c5-probe-shutdown');
  final wall = Stopwatch()..start();
  parent.commandString('quit');
  await watch.events
      .firstWhere((e) => e is ShutdownEvent)
      .timeout(_shutdownBound);
  watch.dispose();
  // The F1 fix for busy teardown: the owner goes through the REAL
  // dispose() whose prologue (`_disposed = true` plus the drain cancel)
  // stops the pump before the destroy. The bare residual terminate after
  // SHUTDOWN does not exist for the busy state — it was the F1 window
  // itself and is recorded as unmeasurable-without-V1-contract for the
  // 32-03 ruling menu.
  final sw = Stopwatch()..start();
  parent.dispose();
  final disposeUs = sw.elapsedMicroseconds;
  _probe(
    'P-同步全拆',
    'busy-after-handshake',
    [disposeUs],
    disposeWallUs: wall.elapsedMicroseconds,
  );
}

// ---------------------------------------------------------------------------
// Synchronous full teardown baseline.
// ---------------------------------------------------------------------------

Future<void> _pSyncTeardownIdle() async {
  final samples = <int>[];
  for (var i = 0; i < idleSyncSamples; i++) {
    final mpv = _create();
    final sw = Stopwatch()..start();
    mpv.dispose();
    samples.add(sw.elapsedMicroseconds);
  }
  _probe('P-同步全拆', 'idle', samples);
}

Future<void> _pSyncTeardownBusy() async {
  final samples = <int>[];
  for (var i = 0; i < busySyncSamples; i++) {
    final mpv = await _createBusy();
    final sw = Stopwatch()..start();
    mpv.dispose();
    samples.add(sw.elapsedMicroseconds);
  }
  _probe('P-同步全拆', 'busy', samples);
}

// ---------------------------------------------------------------------------
// Pending async requests / cancel_open equivalent / spawn overhead.
// ---------------------------------------------------------------------------

Future<void> _pAsyncIdle() async {
  final mpv = _create();
  try {
    final replies = <Future<Object?>>[];
    for (var i = 0; i < pendingAsyncRequests; i++) {
      replies.add(mpv.getPropertyAsync('demuxer-lavf-list'));
    }
    final sw = Stopwatch()..start();
    mpv.waitAsyncRequests();
    final waitUs = sw.elapsedMicroseconds;
    // A missing property fails Future.wait with an MpvException here —
    // an honest failure, never a silent pass.
    await Future.wait(replies);
    _probe('P-async', 'idle', [waitUs]);
  } finally {
    mpv.dispose();
  }
}

Future<void> _hJoinStuckSource() async {
  final player = Player(
    options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes'},
  );
  try {
    final source = _BlockedSource();
    player.mpv.registerStreamProtocol('c5stuck', (uri) => source);
    unawaited(player.open('c5stuck://x').catchError((Object _) {}));
    // read() began: the demuxer thread is provably blocked inside the Dart
    // stream read — the stuck state the end-to-end dispose wall below
    // measures. Whether the wall touches the bound is data, not an
    // assertion; nothing about the timing is checked here.
    await source.begun.future.timeout(_begunBound);
    final sw = Stopwatch()..start();
    // The bridge shutdown() releases the waiting reader (patch 0006) and
    // the core chain continues through cancel_open / join inside the real
    // dispose().
    await player.dispose().timeout(_disposeBound);
    _probe('H-join', 'stuck-source', [sw.elapsedMicroseconds]);
  } finally {
    // dispose() is idempotent; this only does work when the body failed
    // before its own dispose (a script has no package:test teardown).
    await player.dispose();
  }
}

Future<void> _iSpawnIdle() async {
  final samples = <int>[];
  for (var i = 0; i < spawnSamples; i++) {
    final sw = Stopwatch()..start();
    await Isolate.run(() => 1);
    samples.add(sw.elapsedMicroseconds);
  }
  _probe('I-spawn', 'idle', samples);
}

// ---------------------------------------------------------------------------
// Bridged teardown segments: two bridges the probe holds itself, registered
// through the very call Mpv.registerStreamProtocol uses internally
// (stream_bridge_test.dart imports this member the same way). The timed
// slice differs per cell; the assembly is the draft's, verbatim.
// ---------------------------------------------------------------------------

Future<void> _pPrologueBridgedBlocked() async {
  final mpv = _create();
  final blocked = _BlockedSource();
  final b1 = StreamBridge.register(
    mpv.bindings,
    mpv.handle,
    'c5a',
    (uri) => uri == 'c5a://blocked' ? blocked : null,
  );
  final b2 = StreamBridge.register(
    mpv.bindings,
    mpv.handle,
    'c5b',
    (uri) => null,
  );
  mpv.command(['loadfile', 'c5a://blocked']);
  // read() began: the mpv thread is really blocked inside the Dart
  // stream read from here on.
  await blocked.begun.future.timeout(_begunBound);
  // Safety note (post-F1): with the core blocked inside the read no
  // further core events are generated, so the listener port queue is
  // empty when step 1 below nulls the callback; steps 1-4 then run in
  // one synchronous stretch without an isolate yield, so no drain
  // continuation can ever touch the freed handle.
  final s = Stopwatch()..start();
  mpv.bindings.setWakeupCallback(mpv.handle, nullptr, nullptr);
  final wakeupUs = s.elapsedMicroseconds;
  s.reset();
  b1.shutdown();
  final blockedBridgeUs = s.elapsedMicroseconds;
  s.reset();
  b2.shutdown();
  final idleBridgeUs = s.elapsedMicroseconds;
  s.reset();
  // Step 4 wraps the destroy; only the prologue replica is emitted as the
  // evidence line of this cell.
  mpv.bindings.terminateDestroy(mpv.handle);
  // Prologue replica: steps 1+2+3 in dispose()'s verbatim order — the
  // D2 bound / T-BLOCK prologue input for 32-03. This is a probe-held
  // replica, not a hook into dispose() internals.
  final prologueUs = wakeupUs + blockedBridgeUs + idleBridgeUs;
  _probe('P-prologue', 'bridged-blocked', [prologueUs]);
  // The handle is destroyed above; the bridge and source objects are
  // never touched again (their callables live until process end — a
  // probe-only cost).
}

Future<void> _pShutdownBlockedReaders() async {
  final mpv = _create();
  final blocked = _BlockedSource();
  final b1 = StreamBridge.register(
    mpv.bindings,
    mpv.handle,
    'c5a',
    (uri) => uri == 'c5a://blocked' ? blocked : null,
  );
  final b2 = StreamBridge.register(
    mpv.bindings,
    mpv.handle,
    'c5b',
    (uri) => null,
  );
  mpv.command(['loadfile', 'c5a://blocked']);
  await blocked.begun.future.timeout(_begunBound);
  // Same safety note as the prologue cell: the core is blocked inside the
  // read, the listener port queue is empty, steps 1-4 run synchronously.
  mpv.bindings.setWakeupCallback(mpv.handle, nullptr, nullptr);
  final s = Stopwatch()..start();
  b1.shutdown();
  final blockedBridgeUs = s.elapsedMicroseconds;
  s.reset();
  b2.shutdown();
  mpv.bindings.terminateDestroy(mpv.handle);
  _probe('P-shutdown', 'blocked-readers', [blockedBridgeUs]);
}

Future<void> _pShutdownIdleBridge() async {
  final mpv = _create();
  final blocked = _BlockedSource();
  final b1 = StreamBridge.register(
    mpv.bindings,
    mpv.handle,
    'c5a',
    (uri) => uri == 'c5a://blocked' ? blocked : null,
  );
  final b2 = StreamBridge.register(
    mpv.bindings,
    mpv.handle,
    'c5b',
    (uri) => null,
  );
  mpv.command(['loadfile', 'c5a://blocked']);
  await blocked.begun.future.timeout(_begunBound);
  // Same safety note as the prologue cell: the core is blocked inside the
  // read, the listener port queue is empty, steps 1-4 run synchronously.
  mpv.bindings.setWakeupCallback(mpv.handle, nullptr, nullptr);
  // Same order as the draft's assembly: the blocked bridge releases first
  // (un-timed here — it is the blocked-readers cell's measurement), then
  // the idle bridge's shutdown is the timed slice of this cell.
  b1.shutdown();
  final s = Stopwatch()..start();
  b2.shutdown();
  final idleBridgeUs = s.elapsedMicroseconds;
  mpv.bindings.terminateDestroy(mpv.handle);
  _probe('P-shutdown', 'idle-bridge', [idleBridgeUs]);
}

// ---------------------------------------------------------------------------
// Dispatch.
// ---------------------------------------------------------------------------

const Map<String, Future<void> Function()> _cells = {
  'P-quit:idle': _pQuitIdle,
  'P-SHUTDOWN:idle': _pShutdownIdle,
  'P-残余:idle': _pResidualIdle,
  'P-quit:busy': _pQuitBusy,
  'P-SHUTDOWN:busy': _pShutdownBusy,
  'P-同步全拆:busy-after-handshake': _pSyncBusyAfterHandshake,
  'P-同步全拆:idle': _pSyncTeardownIdle,
  'P-同步全拆:busy': _pSyncTeardownBusy,
  'P-async:idle': _pAsyncIdle,
  'H-join:stuck-source': _hJoinStuckSource,
  'I-spawn:idle': _iSpawnIdle,
  'I-helper:idle': _helperIdleCell,
  'I-helper:busy': _helperBusyCell,
  'P-prologue:bridged-blocked': _pPrologueBridgedBlocked,
  'P-shutdown:blocked-readers': _pShutdownBlockedReaders,
  'P-shutdown:idle-bridge': _pShutdownIdleBridge,
};

Future<void> _helperIdleCell() => _helperSample(busy: false);
Future<void> _helperBusyCell() => _helperSample(busy: true);

Future<void> main(List<String> args) async {
  // Mitigation first, before any libmpv work, on every platform branch.
  final crt = _redirectCrtAssertsToStderr();
  final errmode = _suppressProcessErrorBoxes();
  final assertRoute = _routeAssertTextToStderr();
  // One mitigation line; the parent harness buffers it (only C5-PROBE rows
  // are forwarded into the collection log). The trailing seterrmode field is
  // appended (the f2_repro harness regex only anchors the crt=/errmode=
  // prefix), recording the release-CRT valve alongside the older columns.
  print('F2-MITIG crt=$crt errmode=$errmode seterrmode=$assertRoute');
  final id = args.isEmpty ? '' : args.first;
  final cell = _cells[id];
  if (cell == null) {
    stderr.writeln(
      'usage: dart run test/fixtures/c5_probe_cell.dart <segment>:<scenario>',
    );
    await stderr.flush();
    exit(1);
  }
  if (_busyCells.contains(id)) {
    _wavDir = await Directory.systemTemp.createTemp('mpv_kit_c5_probe');
    _busyWavPath = _writeSilentWav(_wavDir, 'busy.wav');
  }
  try {
    await cell();
  } on Object catch (error, stack) {
    stderr.writeln('c5-cell $id failed: $error\n$stack');
    await stderr.flush();
    exit(1);
  } finally {
    if (_busyCells.contains(id)) {
      try {
        _wavDir.deleteSync(recursive: true);
      } on Object {
        // Best-effort cleanup; a locked file must not fail the cell.
      }
    }
  }
  // Cells that end in a bare terminateDestroy leave their NativeCallable
  // open, which keeps this isolate alive; exit explicitly so the harness
  // always sees a terminal exit code.
  await stdout.flush();
  exit(0);
}
