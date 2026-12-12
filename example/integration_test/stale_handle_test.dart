// Real-plugin integration test (LIFE-07/08/09): exercises the actual native
// plugin path — no method-channel mocks. Every raw call below goes through
// `const MethodChannel('mpv_kit_video')` directly at the real plugin; there
// is no mock method-call handler and no mock messenger anywhere in this
// file. Runs on CI via native-verify.yml's integration-test job on the
// Linux and Windows runners only (two-shard basis, RULING HOSTED-LEGS in
// 33-DECISIONS §A; the macOS shard is pending(GAP-H2) — restoring it is a
// user-authorized .github change) with the verify-tier libmpv artifacts,
// and locally via
//   flutter test integration_test/stale_handle_test.dart -d <target>
// with MPV_KIT_LIBMPV_PATH set (see README "Local libmpv for tests").
//
// Contract — three defense groups, one harness:
//   1. LIFE-08 zero handle: the raw channel sends create with handle: 0 and
//      real symbol addresses; every platform must reject it typed
//      (bad_args) before any texture exists, so "no new texture" is
//      constructive.
//   2. LIFE-08 dispose exemption (33-03): dispose of an unknown texture id
//      is a clean no-op (Success), while setSize on the same id still fails
//      typed (no_texture) — the exemption is dispose-only.
//   3. LIFE-07/09 simulated hot restart: a deterministic sequence (research
//      §5.2), never a timed race — create in flight while the owner gives
//      up waiting and tears down, then a create on the stale address. Both
//      end typed (StateError / bounded settle) before the channel is
//      touched: zero native dereference, zero textures. A 0xC0000005 turns
//      the leg red, which is the honest zero-dereference signal.
//
// Evidence lines follow the INTEGRATION {json} convention of
// real_plugin_test.dart (key order is the contract), schema stale-handle-1,
// one line per defense:
//   INTEGRATION {"schema":"stale-handle-1","defense":"...","code":"...","outcome":"...","os":"..."}
//
// Library guard (S8): a missing libmpv is a skip locally and a failure when
// MPV_KIT_REQUIRE_LIBMPV is set (CI).
//
// Printing is the report channel:
// ignore_for_file: avoid_print
library;

import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

/// The real channel: direct sends at the real plugin, never a mock handler.
const _raw = MethodChannel('mpv_kit_video');

/// A texture id nothing registered: beyond every real id the plugin hands
/// out, stable across platforms.
const int _unknownTextureId = 999999;

/// Shared player options (real_plugin_test shape): real render VO, software
/// audio, idle so no media has to be opened.
const Map<String, String> _playerOptions = {
  'vo': 'libmpv',
  'hwdec': 'auto-safe',
  'keep-open': 'yes',
  'idle': 'yes',
  'terminal': 'no',
  'ao': 'null',
};

/// Upper bound for each teardown / settle step in the sequence group
/// (real_plugin_test convention: bounded waits, never polling).
const Duration _stepTimeout = Duration(seconds: 30);

bool _libmpvAvailable() {
  try {
    MpvLibrary.open();
    return true;
  } on MpvLibraryNotFound {
    return false;
  }
}

/// One evidence row per defense. Key order is the contract; the compact
/// shape is kept verbatim in the comment at every call site.
void _evidence(String defense, String code, String outcome, {String? message}) {
  print('INTEGRATION ${jsonEncode(<String, Object?>{
        'schema': 'stale-handle-1',
        'defense': defense,
        'code': code,
        'outcome': outcome,
        'os': Platform.operatingSystem,
        '?message': message,
      })}');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  final available = _libmpvAvailable();

  // One testWidgets for the whole file: a second testWidgets in an
  // integration file hangs from the "did not complete" state (Phase 04
  // lesson), so the three defense groups below run as sequential sections
  // inside this single harness — same shape as real_plugin_test.dart.
  testWidgets(
      'stale handles: zero-handle / dispose-noop / hot-restart sequence',
      (tester) async {
    if (!available) {
      if (Platform.environment['MPV_KIT_REQUIRE_LIBMPV'] != null) {
        fail(
          'libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not '
          'be loaded — set MPV_KIT_LIBMPV_PATH (see README)',
        );
      }
      return; // Local machine without a library: honest skip.
    }
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox.shrink(),
    ));
    await tester.runAsync(() async {
      // ---------------------------------------------------------------
      // Group 1 — LIFE-08 zero handle: the raw channel (real plugin) sends
      // create with handle: 0 and real symbol addresses. Every platform
      // must reject it typed (bad_args) before any texture exists, so "no
      // new texture" is constructive. A3: the message wording is recorded
      // verbatim in the evidence row, never folded onto one string across
      // platforms.
      // ---------------------------------------------------------------
      PlatformException? zeroHandleError;
      await expectLater(
        _raw.invokeMapMethod<String, Object?>('create', <String, Object?>{
          'handle': 0,
          'symbols': <int>[1, 2, 3, 4, 5, 6, 7, 8, 9],
          'renderer': 'auto',
        }),
        throwsA(isA<PlatformException>().having(
          (e) {
            zeroHandleError = e; // verbatim record for the evidence row
            return e.code;
          },
          'code',
          'bad_args',
        )),
      );
      // INTEGRATION {"schema":"stale-handle-1","defense":"zero-handle","code":"bad_args","outcome":"rejected-typed","os":"windows","message":"symbols/handle"}
      _evidence('zero-handle', 'bad_args', 'rejected-typed',
          message: zeroHandleError?.message);

      // ---------------------------------------------------------------
      // Group 2 — LIFE-08 dispose exemption (33-03): dispose of an unknown
      // texture id is exempt from the unknown-id gate — a clean Success
      // no-op — while setSize on the same id still fails typed
      // (no_texture). The exemption is dispose-only; this is the behavioral
      // surface of that edge (the reverse face of the unknown-id gate).
      // ---------------------------------------------------------------
      // Success == the send completes without an exception: the plugin's
      // Success reply decodes to null, and a gate rejection would surface
      // as PlatformException(no_texture) instead.
      await _raw.invokeMethod<void>(
        'dispose',
        {'textureId': _unknownTextureId},
      );
      // INTEGRATION {"schema":"stale-handle-1","defense":"dispose-noop","code":"ok","outcome":"no-op","os":"windows"}
      _evidence('dispose-noop', 'ok', 'no-op');

      await expectLater(
        _raw.invokeMethod<void>(
          'setSize',
          {'textureId': _unknownTextureId, 'width': 8, 'height': 8},
        ),
        throwsA(isA<PlatformException>()
            .having((e) => e.code, 'code', 'no_texture')),
      );
      // INTEGRATION {"schema":"stale-handle-1","defense":"setSize-still-no-texture","code":"no_texture","outcome":"rejected-typed","os":"windows"}
      _evidence('setSize-still-no-texture', 'no_texture', 'rejected-typed');

      // ---------------------------------------------------------------
      // Group 3 — LIFE-07/09 simulated hot restart: a deterministic
      // sequence (research §5.2), never a timed race. A real hot restart
      // cannot run inside `flutter test`, so the sequence is: create in
      // flight, owner gives up waiting and tears down, then a create on
      // the stale address. Assertions lock only the invariants (A4
      // ruling): every settle is bounded, the process stays alive and the
      // test keeps running — a hang fails via the bounds, a crash turns
      // the leg red. No single outcome is asserted: wherever the in-flight
      // create lands (controller / StateError / PlatformException) is
      // recorded in the evidence row's outcome field.
      // ---------------------------------------------------------------

      // (s1) Baseline: a real controller on a real texture proves the
      // guards did not hurt the healthy path. Its success is the proof —
      // any failure here turns the test red.
      final p1 = Player(options: _playerOptions);
      final c1 = await MpvVideoController.create(p1);

      // (s2) In-flight create × owner teardown: initiate the create, do
      // not await it, then tear the owner down in order. The create lease
      // (33-01) makes the teardown wait for the round trip — bounded by the
      // create-scale bound, the wait discarded with a report on timeout —
      // so the interleaving is constructed, not raced.
      //
      // The recorder attaches BEFORE the teardown starts (the 33-02 unit
      // matrix lesson): the in-flight create can fail typed during the
      // teardown's event turns, and an unlistened error future would
      // surface as an unhandled zone error instead of the recorded
      // outcome. The recorder converts the settle into a value, so the
      // A4 outcome recording below is the single handler of the landing.
      final p2 = Player(options: _playerOptions);
      final f2 = MpvVideoController.create(p2);
      final f2Settled = f2.then<Object?>(
        (c2) => c2,
        onError: (Object e) => e,
      );
      await p2.dispose().timeout(_stepTimeout);
      var inFlightOutcome = 'unknown';
      var inFlightCode = 'unknown';
      final landed = await f2Settled.timeout(_stepTimeout);
      if (landed is MpvVideoController) {
        inFlightOutcome = 'controller';
        inFlightCode = 'ok';
        await landed.dispose();
      } else if (landed is StateError) {
        inFlightOutcome = 'state-error';
        inFlightCode = 'StateError';
      } else if (landed is PlatformException) {
        inFlightOutcome = 'platform-error';
        inFlightCode = landed.code;
      }
      // Reaching this line after both bounded awaits is the invariant
      // assertion: f2 settled (bounded), the process is alive, the test
      // continues.
      // INTEGRATION {"schema":"stale-handle-1","defense":"in-flight-dispose","code":"StateError","outcome":"state-error","os":"windows"}
      _evidence('in-flight-dispose', inFlightCode, inFlightOutcome);

      // (s3) Stale-address create: after the owner is gone, create must be
      // typed-rejected at the first property touch
      // (_applyShaderCacheDir -> tryGetProperty -> _ensureAlive) — before
      // anything reaches the channel: zero native dereference, zero
      // textures. Never asserted to crash: the address points at valid
      // (leaked) memory, a behavioral flaw is not a use-after-free
      // (Pitfall 7; the orphan-core characterization is 33-05's scope).
      await p1.dispose().timeout(_stepTimeout);
      await expectLater(
        MpvVideoController.create(p1),
        throwsA(isA<StateError>()),
      );
      // INTEGRATION {"schema":"stale-handle-1","defense":"stale-address","code":"StateError","outcome":"rejected-typed-before-channel","os":"windows"}
      _evidence('stale-address', 'StateError', 'rejected-typed-before-channel');

      // Idempotent teardown of everything still alive (real_plugin_test
      // convention): every controller is also a player dispose hook, and
      // both dispose entries are idempotent second calls.
      await c1.dispose();
      await p1.dispose();
    });
  });
}
