// Real-libmpv spike tests for the THMB playlist-thumbnail pipeline premises
// (Phase 34 THMB-01 / plan 34-01; the conclusions these tests fix are
// recorded in 34-DECISIONS.md §A and consumed read-only by the engine plans
// 34-03..34-05 — mode-A form, S1 branch verdict and the S2c ruling live
// there, so this file cites §A rows instead of hard-coding rationale).
//
// Requires libmpv: set MPV_KIT_LIBMPV_PATH or have it on the loader path.
// Same posture as handle_lease_test.dart — the suite runs against a real
// library and fails loudly when one cannot be loaded; there is no silent
// skip on the mpv_kit side (CI sets MPV_KIT_REQUIRE_LIBMPV on the hosted
// legs, so a missing library is a failure there, never an invisible green).
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

/// The §4 pinned option set (34-RESEARCH §4; D2 budgets): a bare headless
/// core created per probe — never a Player (inherits vo=libmpv and the
/// 400 MiB demuxer pack) and never a createClient sub-client (shares the
/// video_out/demuxer — X3 red line). 32 MiB demuxer budget per D2.
const _coreOptions = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'hwdec': 'no',
  'demuxer-max-bytes': '33554432',
  'demuxer-max-back-bytes': '10485760',
  'pause': 'yes',
  'keep-open': 'always',
  'access-references': 'no',
  'idle': 'yes',
  'terminal': 'no',
};

/// Variant probes pass option overrides on top of the pinned set (e.g.
/// `pause: 'no'` for the mode-A frames=1 variant) — the pinned set stays
/// the single source of the headless shape.
Mpv _createCore([Map<String, String> overrides = const {}]) =>
    Mpv.create(options: {..._coreOptions, ...overrides});

/// 640x360 1 fps 4 s source (the S1 geometry; repo precedent
/// api_surface_test.dart:13 uses the same av://lavfi: form).
const _lavfiS1 = 'av://lavfi:testsrc2=size=640x360:rate=1:duration=4';

const _timeout = Duration(seconds: 30);

/// Canonical read-back string for a pinned option. `mpv_get_property_string`
/// is the primary source — measured 2026-12-13 on the v0.42.0 bundle: `vo`
/// reads back as `null` via the string form while the node form returns the
/// object list `[{{name: null, ...}}]`, and booleans/choices all come back
/// in their canonical yes/no/always spelling. Node fallback normalizes
/// booleans to yes/no and unwraps single-element lists (the hwdec shape).
String? _pinnedValue(Mpv core, String name) {
  final s = core.getPropertyString(name);
  if (s != null) return s;
  final v = core.tryGetProperty(name);
  if (v == null) return null;
  if (v is bool) return v ? 'yes' : 'no';
  if (v is List && v.isNotEmpty) return '${v.first}';
  return '$v';
}

/// Prints one probe evidence row (house format, LEASE-PROBE shape; key
/// order is the contract and the compact token in this source is what the
/// CI gates grep):
/// THMB-PROBE {"schema":"thmb-spike-1","prop":"S1","verdict":"main-branch","w":160,"h":90,"format":"rgba","os":"windows"}
void spikeProbe(String prop, String verdict, Map<String, Object?> extra) {
  final row = jsonEncode(<String, Object?>{
    'schema': 'thmb-spike-1',
    'prop': prop,
    'verdict': verdict,
    ...extra,
    'os': Platform.operatingSystem,
  });
  print('THMB-PROBE $row');
}

void main() {
  group('S1 vf-scale applies to screenshot-raw (S8 rgba format availability)', () {
    // S1 verdict — MAIN BRANCH, measured on the real v0.42.0 bundle
    // (2026-12-13 scratch probes, red log archived in .planning/tmp/, x9
    // precedent): the source chain (34-RESEARCH §1.2 — screenshot_get →
    // vo_null VOCTRL NOTIMPL → software fallback → vo_get_current_frame =
    // last frame enqueued to the VO, which has already traversed the full
    // vf chain) holds at runtime. One ordering constraint the probe
    // surfaced is fixed here: the vf chain must be in place BEFORE the
    // frame is enqueued — vf set before loadfile reads back 160x90, while
    // vf set after PLAYBACK_RESTART does not re-filter the already-held
    // frame (even across VIDEO_RECONFIG, 640x360 stays). The engine
    // therefore pins vf per request before its loadfile round (34-03), the
    // exact ordering this test固化s.
    test('vf=scale set before loadfile reaches the screenshot-raw frame', () async {
      final core = _createCore();
      addTearDown(core.dispose);
      // Pitfall 3 read-back: the pinned headless shape must be observable
      // before any loadfile — a Player option pack would betray itself here.
      expect(_pinnedValue(core, 'vo'), 'null');
      expect(_pinnedValue(core, 'demuxer-max-bytes'), '33554432');
      core.setProperty('vf', 'scale=w=160:h=90');
      // Subscribe first: playback-restart may arrive before loadfile returns.
      final restarted = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
      await restarted;
      // Both screenshot-raw params explicit every time (Pitfall 1: flags
      // defaults to subtitles, format defaults to bgr0).
      final shot = MpvScreenshot.fromNode(
        await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
      );
      expect(shot, isNotNull, reason: 'screenshot-raw must return a node');
      // S8: the third param `rgba` is available in the v0.42.0 bundle —
      // the format string round-trips as requested.
      expect(shot!.format, 'rgba');
      // Main branch: the vf=scale output IS the screenshot frame.
      expect(shot.width, 160, reason: 'vf=scale must size the screenshot');
      expect(shot.height, 90, reason: 'vf=scale must size the screenshot');
      // Evidence: THMB-PROBE {"schema":"thmb-spike-1","prop":"S1","verdict":"main-branch","w":160,"h":90,"format":"rgba","os":"windows"}
      spikeProbe('S1', 'main-branch', {
        'w': shot.width,
        'h': shot.height,
        'format': shot.format,
      });
      // Evidence: THMB-PROBE {"schema":"thmb-spike-1","prop":"S8","verdict":"rgba-available","format":"rgba","os":"windows"}
      spikeProbe('S8', 'rgba-available', {'format': shot.format});
    });
  });

  group('S0 §4 option pin read-back (Pitfall 3)', () {
    test('pinned headless core reads back the §4 option set', () {
      final core = _createCore();
      addTearDown(core.dispose);
      final expected = <String, String>{
        'vo': 'null',
        'ao': 'null',
        'hwdec': 'no',
        'demuxer-max-bytes': '33554432',
        'demuxer-max-back-bytes': '10485760',
        'pause': 'yes',
        'keep-open': 'always',
        'access-references': 'no',
        'idle': 'yes',
        'terminal': 'no',
      };
      // A bundle older than v0.42.0 (or a feature-compiled-out build)
      // reports optionNotFound at create time and the read-back returns
      // null — that is recorded, not failed (the create path tolerates the
      // same way). Everything that IS present must read back exactly.
      final missing = <String>[];
      expected.forEach((name, want) {
        final got = _pinnedValue(core, name);
        if (got == null) {
          missing.add(name);
          return;
        }
        expect(got, want, reason: 'pinned option $name must read back');
      });
      spikeProbe('S0-pin', 'pinned', {
        'checked': expected.length - missing.length,
        'missing': missing.isEmpty ? 'none' : missing.join(','),
      });
    });
  });
}
