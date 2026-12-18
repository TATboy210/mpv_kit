// Real-libmpv tests for the THMB playlist-thumbnail pipeline premises —
// the THMB-01 spike conclusions, fixed (Phase 34, plan 34-01; the SC1
// output gate closes here). Each proposition cites its 34-DECISIONS.md §A
// rows instead of hard-coding rationale — D12 (mode-A form), D13 (S2c
// ruling), D14 (S1 branch verdict), D15 (SC1 index) — consumed read-only
// by the engine plans 34-03..34-05. This file is the carrier for the
// THMB-02/06/08/09 engine test groups to come.
//
// Requires libmpv: set MPV_KIT_LIBMPV_PATH or have it on the loader path.
// Same posture as handle_lease_test.dart — the suite runs against a real
// library and fails loudly when one cannot be loaded; there is no silent
// skip on the mpv_kit side (CI sets MPV_KIT_REQUIRE_LIBMPV on the hosted
// legs, so a missing library is a failure there, never an invisible green).
@TestOn('vm')
library;

import 'dart:async';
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

/// 640x360 1 fps 4 s source (the S1/S2 geometry; repo precedent
/// api_surface_test.dart:13 uses the same av://lavfi: form). testsrc2
/// carries proper PTS, so `start=<t>` lands on second t (measured:
/// "playback restart complete @ 1.000000" on the v0.42.0 bundle), and its
/// animated pattern gives every second a distinct frame.
const _lavfiS1 = 'av://lavfi:testsrc2=size=640x360:rate=1:duration=4';

/// Portrait probe source: 640x360 top-red/bottom-blue, then a 90° clockwise
/// transpose — 360x640 with the red half on the right.
const _lavfiPortrait = 'av://lavfi:'
    'color=c=red:size=640x180:rate=1:duration=2[r];'
    'color=c=blue:size=640x180:rate=1:duration=2[b];'
    '[r][b]vstack,transpose=1,format=rgba';

/// Audio-only probe source (D9 classification basis: no video track).
const _lavfiAudioOnly = 'av://lavfi:sine=frequency=440:duration=2';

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
/// CI gates grep). One schema per proposition: `thmb-<prop>-1`.
/// THMB-PROBE {"schema":"thmb-spike-1","prop":"S1","verdict":"main-branch","w":160,"h":90,"format":"rgba","os":"windows"}
void probe(String schema, Map<String, Object?> row) {
  final full = <String, Object?>{
    'schema': schema,
    ...row,
    'os': Platform.operatingSystem,
  };
  print('THMB-PROBE ${jsonEncode(full)}');
}

/// The rgb triple at (x, y) of an rgba [shot] (rowBytes-aware).
List<int> _rgbAt(MpvScreenshot shot, int x, int y) {
  final i = y * shot.stride + x * 4;
  return [shot.data[i], shot.data[i + 1], shot.data[i + 2]];
}

/// Content digest of a [shot]: dimensions + a fixed-grid checksum over the
/// rgb samples. Deterministic for deterministic decodes — equality means
/// "same frame content", inequality means "different frame content".
int _digest(MpvScreenshot shot) {
  var acc = shot.width * 31 + shot.height;
  final stepX = (shot.width ~/ 16).clamp(1, shot.width);
  final stepY = (shot.height ~/ 16).clamp(1, shot.height);
  for (var y = 0; y < shot.height; y += stepY) {
    for (var x = 0; x < shot.width; x += stepX) {
      final rgb = _rgbAt(shot, x, y);
      acc = acc * 31 + rgb[0] + rgb[1] * 3 + rgb[2] * 7;
      acc &= 0x3FFFFFFF;
    }
  }
  return acc;
}

/// Full-plane byte equality of two shots (same geometry + same bytes).
bool _samePlane(MpvScreenshot a, MpvScreenshot b) {
  if (a.width != b.width || a.height != b.height || a.stride != b.stride) {
    return false;
  }
  for (var i = 0; i < a.data.length; i++) {
    if (a.data[i] != b.data[i]) return false;
  }
  return true;
}

/// mode-A load round (the §A mode-A form): set `start`, loadfile replace,
/// converge on PLAYBACK_RESTART (subscribe-first, never poll), then
/// screenshot-raw with both params explicit (Pitfall 1).
Future<MpvScreenshot> _loadAt(Mpv core, String uri, String t) async {
  final restarted = core.events
      .firstWhere((e) => e is PlaybackRestartEvent)
      .timeout(_timeout);
  core.setProperty('start', t);
  await core.commandAsync(['loadfile', uri, 'replace']).result;
  await restarted;
  final shot = MpvScreenshot.fromNode(
    await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
  );
  expect(shot, isNotNull, reason: 'mode-A load at t=$t must return a node');
  return shot!;
}

/// The engine-side stride contract (34-RESEARCH §2.3): positive and covering
/// the full rgba row. Throws [ArgumentError] on violation — the rejection
/// shape S4 pins when a negative stride turns out constructible.
void _requirePositiveStride(MpvScreenshot shot) {
  if (shot.stride <= 0 || shot.stride < shot.width * 4) {
    throw ArgumentError(
      'stride ${shot.stride} violates the positive >= w*4 contract '
      '(w=${shot.width})',
    );
  }
}

/// Alpha-channel distribution over the pixel plane (rowBytes-aware).
(int ff, int other, List<int> values) _alphaDistribution(MpvScreenshot shot) {
  var ff = 0;
  var other = 0;
  final values = <int>{};
  for (var y = 0; y < shot.height; y++) {
    for (var x = 0; x < shot.width; x++) {
      final a = shot.data[y * shot.stride + x * 4 + 3];
      if (a == 0xFF) {
        ff++;
      } else {
        other++;
        values.add(a);
      }
    }
  }
  return (ff, other, values.toList());
}

/// The convenience-layer red line as a pure function (34-RESEARCH §2.3):
/// force every alpha byte to 0xFF before the plane may enter
/// ImmutableBuffer. Must be idempotent — the S3 assertion pins that.
List<int> _forceAlpha(List<int> data, int stride, int height, int width) {
  final out = List<int>.of(data);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      out[y * stride + x * 4 + 3] = 0xFF;
    }
  }
  return out;
}

/// Minimal 8-bit mono 8 kHz PCM WAV (0.5 s of mid-level samples) — a real
/// local media file for the S5 reference so playlist safety semantics
/// (`load-unsafe-playlists`) stay out of the proposition's way.
List<int> _wavBytes() {
  const samples = 4000;
  const dataLen = samples;
  final out = <int>[];
  void str(String s) => out.addAll(s.codeUnits);
  void u32(int v) => out.addAll(
      [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);
  void u16(int v) => out.addAll([v & 0xFF, (v >> 8) & 0xFF]);
  str('RIFF');
  u32(36 + dataLen);
  str('WAVE');
  str('fmt ');
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(8000);
  u32(8000);
  u16(1);
  u16(8);
  str('data');
  u32(dataLen);
  out.addAll(List<int>.filled(samples, 0x80));
  return out;
}

/// Minimal uncompressed AVI (BGR24 bottom-up, 1 fps, solid-color frames) —
/// a real local decodable VIDEO file, the video-side analog of `_wavBytes`
/// (the H3 on-disk invalidation tests need a file whose content, size and
/// mtime can all change on disk). mpv decodes it via ffmpeg's AVI demuxer
/// ('DIB ' handler + BI_RGB) as rawvideo bgr24.
List<int> _aviBytes({
  required int width,
  required int height,
  required int frames,
  required (int, int, int) rgb,
}) {
  void u32(List<int> out, int v) => out.addAll(
      [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);
  void u16(List<int> out, int v) => out.addAll([v & 0xFF, (v >> 8) & 0xFF]);
  void tag(List<int> out, String s) => out.addAll(s.codeUnits);

  final rowBytes = width * 3; // widths used are divisible by 4
  final frameBytes = rowBytes * height;
  final (r, g, b) = rgb;

  final strl = <int>[];
  tag(strl, 'strh');
  u32(strl, 56);
  tag(strl, 'vids');
  tag(strl, 'DIB ');
  u32(strl, 0); // flags
  u16(strl, 0); // priority
  u16(strl, 0); // language
  u32(strl, 0); // initialFrames
  u32(strl, 1); // scale
  u32(strl, 1); // rate -> 1 fps
  u32(strl, 0); // start
  u32(strl, frames); // length
  u32(strl, 0); // quality
  u32(strl, 0); // sampleSize
  u32(strl, frameBytes); // suggestedBufferSize
  u16(strl, 0); // rcFrame.left
  u16(strl, 0); // rcFrame.top
  u16(strl, width); // rcFrame.right
  u16(strl, height); // rcFrame.bottom
  tag(strl, 'strf'); // BITMAPINFOHEADER
  u32(strl, 40);
  u32(strl, 40);
  u32(strl, width);
  u32(strl, height); // positive: bottom-up
  u16(strl, 1); // planes
  u16(strl, 24); // bitCount
  u32(strl, 0); // BI_RGB
  u32(strl, frameBytes); // sizeImage
  u32(strl, 0);
  u32(strl, 0);
  u32(strl, 0);
  u32(strl, 0);

  // hdrl LIST payload: 'avih' chunk + the strl LIST (the 'hdrl' type fourcc
  // itself is written once, by the wrapping LIST below).
  final hdrlPayload = <int>[];
  tag(hdrlPayload, 'avih');
  u32(hdrlPayload, 56);
  u32(hdrlPayload, 1000000); // usec per frame (1 fps)
  u32(hdrlPayload, 0); // maxBytesPerSec
  u32(hdrlPayload, 0); // paddingGranularity
  u32(hdrlPayload, 0x10); // AVIF_HASINDEX
  u32(hdrlPayload, frames); // totalFrames
  u32(hdrlPayload, 0); // initialFrames
  u32(hdrlPayload, 1); // streams
  u32(hdrlPayload, frameBytes); // suggestedBufferSize
  u32(hdrlPayload, width);
  u32(hdrlPayload, height);
  u32(hdrlPayload, 0);
  u32(hdrlPayload, 0);
  u32(hdrlPayload, 0);
  u32(hdrlPayload, 0); // reserved x4
  final strlList = <int>[];
  tag(strlList, 'LIST');
  u32(strlList, 4 + strl.length);
  tag(strlList, 'strl');
  strlList.addAll(strl);
  hdrlPayload.addAll(strlList);
  final hdrlList = <int>[];
  tag(hdrlList, 'LIST');
  u32(hdrlList, 4 + hdrlPayload.length);
  tag(hdrlList, 'hdrl');
  hdrlList.addAll(hdrlPayload);

  final moviPayload = <int>[];
  tag(moviPayload, 'movi');
  final offsets = <int>[];
  var pos = 4;
  for (var i = 0; i < frames; i++) {
    tag(moviPayload, '00dc');
    u32(moviPayload, frameBytes);
    for (var y = height - 1; y >= 0; y--) {
      for (var x = 0; x < width; x++) {
        moviPayload.addAll([b, g, r]); // bottom-up BGR rows
      }
    }
    offsets.add(pos);
    pos += 8 + frameBytes;
  }
  final moviList = <int>[];
  tag(moviList, 'LIST');
  u32(moviList, 4 + moviPayload.length);
  moviList.addAll(moviPayload);

  final idx1 = <int>[];
  tag(idx1, 'idx1');
  u32(idx1, 16 * frames);
  for (var i = 0; i < frames; i++) {
    tag(idx1, '00dc');
    u32(idx1, 0x10); // AVIIF_KEYFRAME
    u32(idx1, offsets[i]); // relative to the movi list data start
    u32(idx1, frameBytes);
  }

  final body = <int>[];
  tag(body, 'AVI ');
  body.addAll(hdrlList);
  body.addAll(moviList);
  body.addAll(idx1);
  final out = <int>[];
  tag(out, 'RIFF');
  u32(out, body.length);
  out.addAll(body);
  return out;
}

List<String> _playlistFilenames(Mpv core) {
  final playlist =
      (core.tryGetProperty('playlist') as List<Object?>?) ?? const <Object?>[];
  return playlist
      .whereType<Map<Object?, Object?>>()
      .map((m) => '${m['filename']}')
      .toList();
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
    // exact ordering this test fixes.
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
      // Evidence: THMB-PROBE {"schema":"thmb-spike-1",...} (emitted below; key order is the contract)
      probe('thmb-spike-1', {
        'prop': 'S1',
        'verdict': 'main-branch',
        'w': shot.width,
        'h': shot.height,
        'format': shot.format,
      });
      // Evidence: THMB-PROBE {"schema":"thmb-spike-1","prop":"S8","verdict":"rgba-available","format":"rgba","os":"windows"}
      probe('thmb-spike-1', {'prop': 'S8', 'verdict': 'rgba-available', 'format': shot.format});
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
      // Evidence: THMB-PROBE {"schema":"thmb-spike-1",...} (emitted below; key order is the contract)
      probe('thmb-spike-1', {
        'prop': 'S0-pin',
        'verdict': 'pinned',
        'checked': expected.length - missing.length,
        'missing': missing.isEmpty ? 'none' : missing.join(','),
      });
    });
  });

  group('S2a mode-A readiness — variant a (start + pause + PLAYBACK_RESTART)', () {
    test('screenshot after PLAYBACK_RESTART lands on second t for t in {1,2,3}',
        () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final digests = <int>[];
      for (final t in [1, 2, 3]) {
        final sw = Stopwatch()..start();
        final shot = await _loadAt(core, _lavfiS1, '$t');
        final elapsedMs = sw.elapsedMilliseconds;
        // mpv-authoritative position: the restart completes at the seek
        // target ("playback restart complete @ 1.000000", measured).
        final timePos = core.getProperty('time-pos') as num?;
        expect(timePos, isNotNull);
        expect(timePos!, closeTo(t, 0.05),
            reason: 'mode-A variant a: restart must complete at second $t');
        final digest = _digest(shot);
        // The per-second content identity: consecutive seconds must be
        // distinct frames of the animated source.
        if (digests.isNotEmpty) {
          expect(digest, isNot(digests.last),
              reason: 'frame content must differ across seconds');
        }
        digests.add(digest);
        // Evidence: THMB-PROBE {"schema":"thmb-s2a-1",...} (emitted below; key order is the contract)
        probe('thmb-s2a-1', {
          'variant': 'restart',
          't': t,
          'elapsedMs': elapsedMs,
          'timePos': '$timePos',
          'digest': digest,
          'verdict': 'match',
        });
      }
    });
  });

  group('S2a mode-A readiness — variant b (frames=1 + keep-open, signal probed)', () {
    // Research recipe variant (b) expected MPV_EVENT_END_FILE as the
    // readiness signal (34-RESEARCH §1.4). Measured finding on the
    // v0.42.0 bundle (2026-12-13 scratch probes): keep-open converts the
    // max-frames EOF into KEEP_PLAYING and NO END_FILE is emitted — the
    // frames=1 stop needs the same PLAYBACK_RESTART signal as variant (a).
    // The suppression is recorded in a verdict row; the variant's frame
    // correctness is pinned as cross-variant plane equality against the
    // variant-a reference at the same t.
    test('frames=1 round matches the variant-a reference frame per t', () async {
      final refCore = _createCore();
      addTearDown(refCore.dispose);
      final coreB = _createCore({'pause': 'no', 'frames': '1'});
      addTearDown(coreB.dispose);
      var endFileEvents = 0;
      final sub = coreB.events.listen((e) {
        if (e is EndFileEvent) endFileEvents++;
      });
      addTearDown(sub.cancel);
      for (final t in [1, 2, 3]) {
        final swRef = Stopwatch()..start();
        final ref = await _loadAt(refCore, _lavfiS1, '$t');
        final refMs = swRef.elapsedMilliseconds;
        final swB = Stopwatch()..start();
        // Subscribe first: on this bundle the signal is PLAYBACK_RESTART —
        // the keep-open EOF is silent (no END_FILE, measured).
        final restarted = coreB.events
            .firstWhere((e) => e is PlaybackRestartEvent)
            .timeout(_timeout);
        coreB.setProperty('start', '$t');
        await coreB.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
        await restarted;
        final shotB = MpvScreenshot.fromNode(
          await coreB.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
        );
        final elapsedMs = swB.elapsedMilliseconds;
        expect(shotB, isNotNull, reason: 'variant b t=$t: screenshot-raw must return a node');
        expect(
          _samePlane(shotB!, ref),
          isTrue,
          reason: 'variant b must land on the same frame as variant a at t=$t',
        );
        // Evidence: THMB-PROBE {"schema":"thmb-s2a-1",...} (emitted below; key order is the contract)
        probe('thmb-s2a-1', {
          'variant': 'frames1-restart',
          't': t,
          'elapsedMs': elapsedMs,
          'refElapsedMs': refMs,
          'verdict': 'match',
        });
      }
      // Evidence: THMB-PROBE {"schema":"thmb-s2a-1",...} (emitted below; key order is the contract)
      probe('thmb-s2a-1', {
        'variant': 'endfile-signal',
        'endFileEvents': endFileEvents,
        'trials': 3,
        'verdict': endFileEvents == 0
            ? 'endfile-suppressed-by-keep-open'
            : 'endfile-observed',
      });
    });
  });

  group('S2c mode-B seek-reuse readiness criteria (record-not-assert)', () {
    // Mode-B (seek on a resident core) has a real stale-frame window:
    // PLAYBACK_RESTART only proves the seek finished (client.h:1352), not
    // that the VO holds the target frame — screenshot-raw carries no pts.
    // D7 rules mode-B not implemented this phase; these rows record the
    // candidate readiness criteria's hit rates against mode-A reference
    // digests for a later re-eval. Outcome data is NEVER asserted to a
    // single value (X9-FINDING shape).
    //
    // Measured scope note (2026-12-13 scratch probes, this bundle): on the
    // av://lavfi matrix the seeks themselves do not land reliably — rate=1
    // jumps the position to the EOF frame (3.0) while the VO keeps the
    // stale pre-seek frame, rate=30 lands off-target (1.0 → 1.6) — so a
    // digest "hit" at t=1 is the stale frame coinciding with the target,
    // not a readiness win. On a real seekable file (WAV probe below) the
    // same seek command lands exactly (1.0 → 2.0 → 1.0). The lavfi matrix
    // therefore cannot validate mode-B frame identity at all; the
    // position-accurate real-file probe is the fair half of the record.
    test('hit rates and seek landing are recorded', () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final refDigest = <int, int>{};
      for (final t in [1, 2, 3]) {
        final shot = await _loadAt(core, _lavfiS1, '$t');
        refDigest[t] = _digest(shot);
      }
      final criteria = ['restart-immediate', 'time-pos-observe', 'double-shot-stable'];
      final hits = <String, int>{for (final c in criteria) c: 0};
      final trials = <String, int>{for (final c in criteria) c: 0};

      for (final hrSeek in ['exact', 'keyframes']) {
        // Reset to second 0 so every trial starts BELOW the target — the
        // time-pos criterion must observe the seek, not a stale position.
        await _loadAt(core, _lavfiS1, '0');
        for (final t in [1, 2, 3]) {
          final flag = hrSeek == 'exact' ? 'absolute+exact' : 'absolute+keyframes';
          // Subscribe first — both readiness signals before the seek fires.
          final restartSub = core.events.firstWhere((e) => e is PlaybackRestartEvent);
          final timePosSub = core
              .observeProperty('time-pos')
              .firstWhere((v) => v is num && v >= t - 0.01);
          await core.commandAsync(['seek', '$t', flag]).result;

          // Criterion (a): screenshot immediately after PLAYBACK_RESTART.
          var restartHit = 0;
          try {
            await restartSub.timeout(const Duration(seconds: 5));
            final shotA = MpvScreenshot.fromNode(
              await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
            );
            restartHit = shotA != null && _digest(shotA) == refDigest[t] ? 1 : 0;
          } on TimeoutException {
            restartHit = 0;
          }
          trials['restart-immediate'] = trials['restart-immediate']! + 1;
          hits['restart-immediate'] = hits['restart-immediate']! + restartHit;

          // Criterion (b): time-pos reaching t (observe — no polling), then
          // screenshot.
          var timePosHit = 0;
          try {
            await timePosSub.timeout(const Duration(seconds: 5));
            final shotB = MpvScreenshot.fromNode(
              await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
            );
            timePosHit = shotB != null && _digest(shotB) == refDigest[t] ? 1 : 0;
            // Criterion (c): two consecutive screenshots with no event in
            // between — identical planes mean the frame is stable.
            final shotB2 = MpvScreenshot.fromNode(
              await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
            );
            final stable =
                shotB != null && shotB2 != null && _samePlane(shotB, shotB2);
            trials['double-shot-stable'] = trials['double-shot-stable']! + 1;
            if (stable) hits['double-shot-stable'] = hits['double-shot-stable']! + 1;
          } on TimeoutException {
            timePosHit = 0;
          }
          trials['time-pos-observe'] = trials['time-pos-observe']! + 1;
          hits['time-pos-observe'] = hits['time-pos-observe']! + timePosHit;

          // Evidence: THMB-PROBE {"schema":"thmb-s2c-1",...} (emitted below; key order is the contract)
          probe('thmb-s2c-1', {
            'hrSeek': hrSeek,
            't': t,
            'restartHit': restartHit,
            'timePosHit': timePosHit,
            'landedPos': '${core.getProperty('time-pos')}',
            'verdict': 'recorded',
          });
        }
      }
      for (final hrSeek in ['exact', 'keyframes']) {
        // Evidence: THMB-PROBE {"schema":"thmb-s2c-1",...} (emitted below; key order is the contract)
        probe('thmb-s2c-1', {
          'hrSeek': hrSeek,
          'restartHits': hits['restart-immediate'],
          'timePosHits': hits['time-pos-observe'],
          'stableShots': hits['double-shot-stable'],
          'trials': 3,
          'verdict': 'hit-rate-recorded',
        });
      }
      // The fair half of the record: the same seek command on a real
      // seekable file lands exactly (positions only — the WAV is
      // audio-only, screenshot-raw has no video frame there).
      final dir = Directory.systemTemp.createTempSync('mpv_kit_s2c_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final wav = File('${dir.path}${Platform.pathSeparator}ref.wav');
      wav.writeAsBytesSync(_wavBytes());
      // Load without screenshot: the WAV is audio-only, screenshot-raw has
      // no video frame to return.
      final wavLoaded = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      core.setProperty('start', '0');
      await core.commandAsync(['loadfile', wav.path, 'replace']).result;
      await wavLoaded;
      // Evidence: THMB-PROBE {"schema":"thmb-s2c-1",...} (emitted below; key order is the contract)
      probe('thmb-s2c-1', {
        'realFile': 'wav-0.5s',
        'load0Pos': '${core.getProperty('time-pos')}',
        'verdict': 'recorded',
      });
      final positions = <String>[];
      for (final t in [0.2, 0.4, 0.2]) {
        final restarted = core.events
            .firstWhere((e) => e is PlaybackRestartEvent)
            .timeout(_timeout);
        await core.commandAsync(['seek', '$t', 'absolute+exact']).result;
        await restarted;
        positions.add('${core.getProperty('time-pos')}');
      }
      // Evidence: THMB-PROBE {"schema":"thmb-s2c-1",...} (emitted below; key order is the contract)
      probe('thmb-s2c-1', {
        'realFile': 'wav-0.5s',
        'seekTargets': '0.2,0.4,0.2',
        'landedPositions': positions.join(','),
        'verdict': 'real-file-position-accurate',
      });
      // Evidence: THMB-PROBE {"schema":"thmb-s2c-1",...} (emitted below; key order is the contract)
      probe('thmb-s2c-1', {
        'caveat': 'lavfi-seeks-unreliable(rate1-jumps-to-eof-stale-frame,rate30-off-target);'
            'start0-quirk-lands-second-1-on-lavfi-matrix',
        'verdict': 'recorded',
      });
    });
  });

  group('T0 track-list probe facts (engine 34-04 discovery path)', () {
    test('FILE_LOADED exposes video track dims and duration for the 640x360 source',
        () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final loaded =
          core.events.firstWhere((e) => e is FileLoadedEvent).timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
      await loaded;
      // FILE_LOADED is the pre-decode discovery point: dims/duration are
      // readable before any frame lands (34-RESEARCH compat envelope (c),
      // file-local-options RW basis).
      final tracks = (core.getProperty('track-list') as List<Object?>)
          .whereType<Map<Object?, Object?>>()
          .toList();
      final video = tracks.where((m) => m['type'] == 'video').toList();
      expect(video, isNotEmpty, reason: 'the lavfi source must have a video track');
      expect(video.first['demux-w'], 640);
      expect(video.first['demux-h'], 360);
      // Hardened (WINDOWS row 23/24, 2026-12-19): the duration face is
      // recorded, never asserted — the production discovery path reads it
      // via tryGetProperty (null-tolerant, thumbnail_engine.dart:1308) and
      // the D1/A7 preread fallback absorbs every misreport face. Observed
      // faces across environments: local 1.0-at-FILE_LOADED/3.0-after-RESTART
      // misreport (caveat below), hosted linux-x64 0.0, hosted linux-arm64
      // propertyUnavailable (throwing reads fail there). Readability of dims
      // is the contract this test pins; duration travels to the probe row.
      final duration = core.tryGetProperty('duration');
      expect(duration, anyOf(isNull, isA<num>()),
          reason: 'duration readability face — value recorded, never gated '
              '(misreport/unavailable faces absorbed by D1/A7 fallback)');
      // Measured caveat (2026-12-13, v0.42.0 bundle): the lavfi demuxer
      // misreports the graph duration as 1.0 while the 4 s source plays
      // through second 3 (S2a time-pos asserts) — a synthetic-source
      // artifact, not an mpv defect; real container files report the
      // container duration the D11 preread path relies on. The value is
      // recorded, the readability+positivity is what this test pins.
      // Evidence: THMB-PROBE {"schema":"thmb-track-1",...} (emitted below; key order is the contract)
      probe('thmb-track-1', {
        'source': 'lavfi-640x360',
        'videoTracks': video.length,
        'demuxW': video.first['demux-w'],
        'demuxH': video.first['demux-h'],
        'pixelAspect': '${video.first['demux-pixel-aspect']}',
        'duration': '$duration',
        'durationCaveat': 'lavfi-misreport-family: 1.0-local / 0.0-hosted-x64 / unavailable-hosted-arm64',
        'verdict': 'pinned',
      });
    });

    test('audio-only lavfi source has no video track and an audio track', () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final loaded =
          core.events.firstWhere((e) => e is FileLoadedEvent).timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiAudioOnly, 'replace']).result;
      await loaded;
      final tracks = (core.getProperty('track-list') as List<Object?>)
          .whereType<Map<Object?, Object?>>()
          .toList();
      final types = tracks.map((m) => '${m['type']}').toList();
      expect(types.contains('video'), isFalse,
          reason: 'audio-only source must not report a video track (D9 basis)');
      expect(types.contains('audio'), isTrue);
      // Evidence: THMB-PROBE {"schema":"thmb-track-1",...} (emitted below; key order is the contract)
      probe('thmb-track-1', {
        'source': 'lavfi-audio-only',
        'trackTypes': types.join(','),
        'verdict': 'no-video-track',
      });
    });
  });

  group('S3 rgba alpha channel distribution', () {
    test('alpha distribution recorded and the force-0xFF scan is idempotent',
        () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final restarted = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
      await restarted;
      final shot = MpvScreenshot.fromNode(
        await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
      );
      expect(shot, isNotNull);
      final (ff, other, values) = _alphaDistribution(shot!);
      // The red line (34-RESEARCH §2.3): the convenience layer forces 0xFF
      // before ImmutableBuffer regardless of the recorded distribution —
      // the scan helper must be idempotent on already-0xFF input.
      final forced =
          _forceAlpha(shot.data, shot.stride, shot.height, shot.width);
      final forcedTwice =
          _forceAlpha(forced, shot.stride, shot.height, shot.width);
      expect(forcedTwice, forced, reason: 'the alpha scan must be idempotent');
      // Evidence: THMB-PROBE {"schema":"thmb-s3-1",...} (emitted below; key order is the contract)
      probe('thmb-s3-1', {
        'pixels': ff + other,
        'alphaFF': ff,
        'alphaNonFF': other,
        'distinctNonFF': values.isEmpty ? 'none' : values.join(','),
        'verdict': 'distribution-recorded',
      });
    });
  });

  group('S4 stride shape', () {
    test('stride is positive and >= w*4 across probed sources', () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final sources = <String, String>{
        'baseline': _lavfiS1,
        'transpose': 'av://lavfi:testsrc2=size=640x360:rate=1:duration=2,transpose=1',
        'flip': 'av://lavfi:testsrc2=size=640x360:rate=1:duration=2,hflip,vflip',
      };
      final shapes = <String, List<int>>{};
      var negativeConstructible = false;
      for (final entry in sources.entries) {
        final restarted = core.events
            .firstWhere((e) => e is PlaybackRestartEvent)
            .timeout(_timeout);
        await core.commandAsync(['loadfile', entry.value, 'replace']).result;
        await restarted;
        final shot = MpvScreenshot.fromNode(
          await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
        );
        expect(shot, isNotNull, reason: '${entry.key}: screenshot-raw must return a node');
        shapes[entry.key] = [shot!.width, shot.height, shot.stride];
        if (shot.stride <= 0) negativeConstructible = true;
      }
      if (negativeConstructible) {
        // The engine must reject the failure state — pinned as the
        // _requirePositiveStride rejection shape.
        for (final e in shapes.entries) {
          if (e.value[2] <= 0) {
            expect(
              () => _requirePositiveStride(
                MpvScreenshot(
                  width: e.value[0],
                  height: e.value[1],
                  stride: e.value[2],
                  format: 'rgba',
                  data: const [],
                ),
              ),
              throwsArgumentError,
              reason: '${e.key}: a negative stride must be rejected',
            );
          }
        }
        // Evidence: THMB-PROBE {"schema":"thmb-s4-1",...} (emitted below; key order is the contract)
        probe('thmb-s4-1', {
          'shapes': shapes.entries
              .map((e) => '${e.key}:${e.value.join("x")}')
              .join(' '),
          'verdict': 'negative-stride-rejected',
        });
      } else {
        shapes.forEach((name, shape) {
          expect(shape[2], greaterThan(0), reason: '$name: stride must be positive');
          expect(shape[2], greaterThanOrEqualTo(shape[0] * 4),
              reason: '$name: stride must cover the full rgba row');
        });
        // Evidence: THMB-PROBE {"schema":"thmb-s4-1",...} (emitted below; key order is the contract)
        probe('thmb-s4-1', {
          'shapes': shapes.entries
              .map((e) => '${e.key}:${e.value.join("x")}')
              .join(' '),
          'verdict': 'stride-always-positive',
        });
      }
    });
  });

  group('S5 access-references=no reference isolation', () {
    test('a local .m3u reference is not followed when access-references=no', () async {
      final dir = Directory.systemTemp.createTempSync('mpv_kit_s5_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}${Platform.pathSeparator}ref.wav')
          .writeAsBytesSync(_wavBytes());
      final m3u = File('${dir.path}${Platform.pathSeparator}scan.m3u');
      m3u.writeAsStringSync('ref.wav\n');
      final core = _createCore(); // pinned: access-references=no
      addTearDown(core.dispose);
      final seen = <String>[];
      final sub = core.events.listen((e) => seen.add('${e.runtimeType}'));
      addTearDown(sub.cancel);
      // The playlist demuxer declines the file outright when references are
      // off (demux_playlist.c open_file returns -1 on the vendored v0.42.0),
      // so the load fails instead of following the entry — the terminal
      // event is END_FILE, never a FILE_LOADED of the referenced entry.
      final ended =
          core.events.firstWhere((e) => e is EndFileEvent).timeout(_timeout);
      await core.commandAsync(['loadfile', m3u.path, 'replace']).result;
      final endEvent = await ended as EndFileEvent;
      expect(seen.contains('FileLoadedEvent'), isFalse,
          reason: 'access-references=no must not follow the m3u reference');
      final filenames = _playlistFilenames(core);
      expect(
        filenames.any((f) => f.contains('ref.wav')),
        isFalse,
        reason: 'the referenced file must not appear in the playlist '
            '(got ${filenames.join(",")})',
      );
      // Evidence: THMB-PROBE {"schema":"thmb-s5-1",...} (emitted below; key order is the contract)
      probe('thmb-s5-1', {
        'accessReferences': 'no',
        'endFileReason': '${endEvent.reason}',
        'events': seen.join(','),
        'playlist': filenames.isEmpty ? 'empty' : filenames.join(','),
        'verdict': 'reference-isolation-enforced',
      });
    });

    test('on-branch behavior recorded (access-references=yes)', () async {
      final dir = Directory.systemTemp.createTempSync('mpv_kit_s5_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}${Platform.pathSeparator}ref.wav')
          .writeAsBytesSync(_wavBytes());
      final m3u = File('${dir.path}${Platform.pathSeparator}scan.m3u');
      m3u.writeAsStringSync('ref.wav\n');
      final core = _createCore({'access-references': 'yes'});
      addTearDown(core.dispose);
      final seen = <String>[];
      final sub = core.events.listen((e) => seen.add('${e.runtimeType}'));
      addTearDown(sub.cancel);
      // Record-not-assert: the on branch documents mpv's default semantics;
      // the engine pins `no` (the off test above is the gating assertion).
      final loaded =
          core.events.firstWhere((e) => e is FileLoadedEvent).timeout(_timeout);
      await core.commandAsync(['loadfile', m3u.path, 'replace']).result;
      try {
        await loaded;
      } on TimeoutException {
        // Evidence: THMB-PROBE {"schema":"thmb-s5-1",...} (emitted below; key order is the contract)
        probe('thmb-s5-1', {
          'accessReferences': 'yes',
          'events': seen.join(','),
          'playlist': _playlistFilenames(core).join(','),
          'verdict': 'recorded-on-branch-did-not-load',
        });
        return;
      }
      // Evidence: THMB-PROBE {"schema":"thmb-s5-1",...} (emitted below; key order is the contract)
      probe('thmb-s5-1', {
        'accessReferences': 'yes',
        'events': seen.join(','),
        'playlist':
            _playlistFilenames(core).isEmpty ? 'empty' : _playlistFilenames(core).join(','),
        'verdict': 'recorded-on-branch',
      });
    });
  });

  group('S6 portrait transpose (rotation pre-VO)', () {
    test('transposed portrait source screenshots with swapped w/h and upright content',
        () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final restarted = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiPortrait, 'replace']).result;
      await restarted;
      final shot = MpvScreenshot.fromNode(
        await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
      );
      expect(shot, isNotNull);
      // w/h swapped versus the 640x360 landscape source: the auto output
      // chain re-shapes the portrait frame before vo_null (34-RESEARCH §2.2).
      expect(shot!.width, 360, reason: 'portrait width must be the swapped value');
      expect(shot.height, 640, reason: 'portrait height must be the swapped value');
      // Content upright: after the 90° CW transpose the original top (red)
      // half occupies the right half of the portrait frame.
      final right = _rgbAt(shot, 270, 320);
      final left = _rgbAt(shot, 90, 320);
      expect((right[0] - 255).abs() <= 10 && right[1] <= 10 && right[2] <= 10, isTrue,
          reason: 'right half must be red (transposed top) — got $right');
      expect(left[0] <= 10 && (left[2] - 255).abs() <= 10, isTrue,
          reason: 'left half must be blue (transposed bottom) — got $left');
      // Open Q6 coverage gap, recorded verbatim: lavfi cannot inject the
      // container rotate metadata path — the transpose source proves the
      // re-shaping pipeline; the metadata path stays a recorded gap.
      // Evidence: THMB-PROBE {"schema":"thmb-s6-1",...} (emitted below; key order is the contract)
      probe('thmb-s6-1', {
        'w': shot.width,
        'h': shot.height,
        'contentVerdict': 'upright',
        'containerRotateMetadata': 'not-injectable-via-lavfi(gap-recorded)',
        'verdict': 'w-h-swapped',
      });
    });
  });

  group('S7 10-bit drift + color-range endpoints', () {
    test('10-bit vs 8-bit same-frame drift is recorded (record-not-assert)', () async {
      final core = _createCore();
      addTearDown(core.dispose);
      final restarted = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
      await restarted;
      final shot8 = MpvScreenshot.fromNode(
        await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
      );
      expect(shot8, isNotNull);
      final restarted10 = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync([
        'loadfile',
        'av://lavfi:testsrc2=size=640x360:rate=1:duration=4,format=yuv420p10le',
        'replace',
      ]).result;
      await restarted10;
      final shot10 = MpvScreenshot.fromNode(
        await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
      );
      expect(shot10, isNotNull);
      // Frame-0 center pixel numeric contrast — recorded, never asserted to
      // a single value (THMB-F2 defers the tone-map work).
      final a = _rgbAt(shot8!, shot8.width ~/ 2, shot8.height ~/ 2);
      final b = _rgbAt(shot10!, shot10.width ~/ 2, shot10.height ~/ 2);
      var maxDelta = 0;
      for (var i = 0; i < 3; i++) {
        final d = (a[i] - b[i]).abs();
        if (d > maxDelta) maxDelta = d;
      }
      // Evidence: THMB-PROBE {"schema":"thmb-s7-1",...} (emitted below; key order is the contract)
      probe('thmb-s7-1', {
        'bit8Center': a.join(','),
        'bit10Center': b.join(','),
        'maxChannelDelta': maxDelta,
        'verdict': 'drift-recorded',
      });
    });

    test('setrange limited/full endpoints are pinned (parity checklist (d))', () async {
      final core = _createCore();
      addTearDown(core.dispose);
      const sources = <String, List<String>>{
        'black': ['black', 'limited', 'full'],
        'white': ['white', 'limited', 'full'],
      };
      for (final entry in sources.entries) {
        for (final range in entry.value.skip(1)) {
          final uri =
              'av://lavfi:color=c=${entry.key}:size=320x180:rate=1:duration=2,'
              'setrange=$range,format=rgba';
          final restarted = core.events
              .firstWhere((e) => e is PlaybackRestartEvent)
              .timeout(_timeout);
          await core.commandAsync(['loadfile', uri, 'replace']).result;
          await restarted;
          final shot = MpvScreenshot.fromNode(
            await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
          );
          expect(shot, isNotNull, reason: '${entry.key}/$range: node expected');
          final rgb = _rgbAt(shot!, shot.width ~/ 2, shot.height ~/ 2);
          if (entry.key == 'black') {
            // Pure black must decode to the limited-range floor (16) or the
            // correct full value (0) — anything else is a range wash-out.
            expect(rgb[0], anyOf(0, 16),
                reason: 'black endpoint red must be 16 or 0 — got ${rgb.join(",")}');
            expect(rgb[1], anyOf(0, 16), reason: 'black endpoint green');
            expect(rgb[2], anyOf(0, 16), reason: 'black endpoint blue');
          } else {
            expect(rgb[0], anyOf(235, 255),
                reason: 'white endpoint red must be 235 or 255 — got ${rgb.join(",")}');
            expect(rgb[1], anyOf(235, 255), reason: 'white endpoint green');
            expect(rgb[2], anyOf(235, 255), reason: 'white endpoint blue');
          }
          // Evidence: THMB-PROBE {"schema":"thmb-s7-1",...} (emitted below; key order is the contract)
          probe('thmb-s7-1', {
            'source': entry.key,
            'range': range,
            'rgb': rgb.join(','),
            'verdict': 'endpoint-pinned',
          });
        }
      }
    });
  });

  group('S9 numeric guardrail (fallback-branch only)', () {
    test('working-set sampling skipped because S1 took the main branch', () {
      // S9 runs only when S1 records the fallback branch (full-size frames
      // + instantiateCodec target sizing would carry the decode load). The
      // main branch holds (thmb-spike-1 S1 row: 160x90), so the Working
      // Set sampling is skipped by verdict, not by omission.
      // Evidence: THMB-PROBE {"schema":"thmb-s9-1",...} (emitted below; key order is the contract)
      probe('thmb-s9-1', {
        's1Verdict': 'main-branch',
        'reason': 'fallback-branch-not-taken',
        'verdict': 'skipped-by-verdict',
      });
    });
  });

  group('S10 out-of-range start + clamp absorption (compat envelope (d))', () {
    test('start=60 beyond EOF is recorded and the clamp path grabs a frame',
        () async {
      // Out-of-range probe: 15x beyond the 4 s source. The start-seek
      // skips everything and hits EOF before any frame is displayed —
      // whether keep-open's last-frame retention still holds decides if
      // the D11 clamp is only a fast-fail optimization or a hard
      // requirement.
      {
        final core = _createCore({'pause': 'no', 'frames': '1'});
        addTearDown(core.dispose);
        // Both terminal shapes are raced: mpv either restarts (it would
        // have clamped the start itself) or ends the file (skipped to
        // EOF). Both sides resolve to a value — no unhandled async error.
        final restartOutcome = core.events
            .firstWhere((e) => e is PlaybackRestartEvent)
            .then<Object?>((_) => 'restart')
            .timeout(_timeout, onTimeout: () => 'restart-timeout');
        final endedOutcome = core.events
            .firstWhere((e) => e is EndFileEvent)
            .then<Object?>((_) => 'endfile')
            .timeout(_timeout, onTimeout: () => 'endfile-timeout');
        core.setProperty('start', '60');
        await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
        final outcome = await Future.any<Object?>([restartOutcome, endedOutcome]);
        String shotVerdict;
        try {
          final shot = MpvScreenshot.fromNode(
            await core.commandAsync(['screenshot-raw', 'video', 'rgba']).result,
          );
          shotVerdict =
              shot == null ? 'null-node' : 'frame-${shot.width}x${shot.height}';
        } on MpvException catch (e) {
          shotVerdict = 'screenshot-fails(${e.error.code})';
        }
        // Evidence: THMB-PROBE {"schema":"thmb-s10-1",...} (emitted below; key order is the contract)
        probe('thmb-s10-1', {
          'start': '60',
          'outcome': '$outcome',
          'screenshotAfter': shotVerdict,
          'verdict': 'recorded',
        });
      }
      // The clamp path (D11): preread duration on a probe round, clamp
      // t = min(t, dur - 0.5 s), reload — the load must succeed and yield
      // a frame. Measured caveat: the lavfi graph misreports duration as
      // 1.0 (T0 row), so the clamp lands at 0.5 on this synthetic source;
      // real containers report true durations (S2c WAV probe) and the
      // engine path targets those.
      {
        final core = _createCore();
        addTearDown(core.dispose);
        await _loadAt(core, _lavfiS1, '0');
        final duration = (core.tryGetProperty('duration') as num?) ?? 0.0;
        final clamped = (60.0).clamp(0.0, (duration - 0.5).clamp(0.0, 60.0));
        final shot = await _loadAt(core, _lavfiS1, '$clamped');
        final pos = core.getProperty('time-pos') as num;
        expect(pos, greaterThanOrEqualTo(clamped),
            reason: 'the clamped load must land at or past the clamped target');
        // Evidence: THMB-PROBE {"schema":"thmb-s10-1",...} (emitted below; key order is the contract)
        probe('thmb-s10-1', {
          'clampPath': 'duration-preread',
          'durationReported': '$duration',
          'clampedTo': '$clamped',
          'landedPos': '$pos',
          'frame': '${shot.width}x${shot.height}',
          'verdict': 'clamp-absorbed',
        });
      }
    });
  });

  group('S11 JPEG bytes relay (compat envelope (a))', () {
    test('screenshot-to-file .jpg relay: quality writability, magic, zero residue',
        () async {
      Mpv core = _createCore();
      var qualityPath = 'runtime-setOptionString';
      try {
        // A8 writability probe: per-request quality needs the option
        // writable at runtime; init injection is the recorded fallback.
        core.setOptionString('screenshot-jpeg-quality', '85');
      } on MpvException {
        qualityPath = 'init-injection';
        core.dispose();
        core = _createCore({'screenshot-jpeg-quality': '85'});
      }
      addTearDown(core.dispose);
      final restarted = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
      await restarted;
      var seq = 0;
      for (var round = 0; round < 5; round++) {
        final f = File('${Directory.systemTemp.path}'
            '${Platform.pathSeparator}mpv_kit_s11_$pid.${seq++}.jpg');
        try {
          await core
              .commandAsync(['screenshot-to-file', f.path, 'video']).result;
          final bytes = f.readAsBytesSync();
          expect(bytes, isNotEmpty,
              reason: 'round $round: JPEG bytes must be non-empty');
          expect(bytes[0], 0xFF, reason: 'round $round: JPEG SOI head byte 0');
          expect(bytes[1], 0xD8, reason: 'round $round: JPEG SOI head byte 1');
          expect(bytes[bytes.length - 2], 0xFF,
              reason: 'round $round: JPEG EOI tail byte -2');
          expect(bytes[bytes.length - 1], 0xD9,
              reason: 'round $round: JPEG EOI tail byte -1');
        } finally {
          // The relay delete covers every exit (success, write fail, read
          // fail, decode fail, dispose) — zero residue is the assertion
          // body, not an afterthought.
          if (f.existsSync()) f.deleteSync();
        }
      }
      final residue = Directory.systemTemp
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('mpv_kit_s11_'))
          .length;
      expect(residue, 0, reason: 'the relay must leave zero temporary residue');
      // Evidence: THMB-PROBE {"schema":"thmb-s11-1",...} (emitted below; key order is the contract)
      probe('thmb-s11-1', {
        'qualityPath': qualityPath,
        'rounds': 5,
        'residue': residue,
        'verdict': 'jpeg-magic-zero-residue',
      });
    });
  });

  group('S12 corrupt input -> typed failure (compat envelope (e))', () {
    test('truncated fake mp4 loadfile surfaces a catchable typed failure',
        () async {
      final dir = Directory.systemTemp.createTempSync('mpv_kit_s12_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}${Platform.pathSeparator}corrupt.mp4');
      // A plausible ftyp box header followed by nothing — the moov is
      // missing, the demuxer must fail, and the failure must surface as a
      // catchable typed shape (the future null conversion in 34-05), never
      // as an uncaught throw (this test completing is the zero-throw
      // proof).
      f.writeAsBytesSync(<int>[
        0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, // size + ftyp
        0x6D, 0x70, 0x34, 0x32, 0x00, 0x00, 0x00, 0x00, // mp42 brand
        ...List<int>.filled(256, 0x55),
      ]);
      final core = _createCore();
      addTearDown(core.dispose);
      final seen = <String>[];
      final sub = core.events.listen((e) => seen.add('${e.runtimeType}'));
      addTearDown(sub.cancel);
      Object? caught;
      EndFileEvent? endEvent;
      final ended =
          core.events.firstWhere((e) => e is EndFileEvent).timeout(_timeout);
      try {
        core.setProperty('start', '0');
        await core.commandAsync(['loadfile', f.path, 'replace']).result;
        endEvent = await ended as EndFileEvent;
      } on MpvException catch (e) {
        caught = e;
      }
      expect(
        caught != null || endEvent?.reason == EndFileReason.error,
        isTrue,
        reason: 'corrupt input must surface as a typed failure '
            '(caught=$caught, reason=${endEvent?.reason}, '
            'events=${seen.join(",")})',
      );
      // mpv must not have created sidecar files next to the corrupt input.
      expect(
        dir.listSync().where((e) => !e.path.endsWith('corrupt.mp4')).length,
        0,
        reason: 'zero temp residue besides the input itself',
      );
      // Evidence: THMB-PROBE {"schema":"thmb-s12-1",...} (emitted below; key order is the contract)
      probe('thmb-s12-1', {
        'failureShape': caught != null
            ? 'command-error(${(caught as MpvException).error.code})'
            : 'endfile-${endEvent?.reason}',
        'events': seen.join(','),
        'verdict': 'typed-failure-zero-throw',
      });
    });
  });

  group('THMB-02 engine-real: mode-A worker fetch rounds (default factory)', () {
    // The 34-04 deliverable: the engine's default-construction wiring is the
    // real worker — a lazily-created resident headless core (bare
    // Mpv.create, never a Player and never a createClient sub-client: X3)
    // running the D12 mode-A round per request and classifying every
    // negative face per D9. Each test drives the full engine path — queue,
    // dispatch, worker round, typed result — against the real v0.42.0
    // bundle; the zero-throw proof is the test body completing (fetch
    // resolves, it never throws a media error).
    //
    // Temp-file discipline (S4): mpv_kit_*_test prefix + explicit teardown.
    Directory thmbTempDirForTest() {
      final dir = Directory.systemTemp.createTempSync('mpv_kit_thmb04_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      return dir;
    }

    /// The S12-style truncated fake mp4 (ftyp box header, no moov).
    File writeCorruptMp4ForTest(Directory dir) {
      final f = File('${dir.path}${Platform.pathSeparator}corrupt.mp4');
      f.writeAsBytesSync(<int>[
        0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, // size + ftyp
        0x6D, 0x70, 0x34, 0x32, 0x00, 0x00, 0x00, 0x00, // mp42 brand
        ...List<int>.filled(256, 0x55),
      ]);
      return f;
    }

    /// A subtitle-only source: demuxes as a sub track with zero video and
    /// zero audio tracks — mpv ends the load with nothing-to-play, the D9
    /// noVideoTrack face (measured 2026-12-13: .ass -> END_FILE error -16
    /// NOTHING_TO_PLAY; anullsrc-family lavfi graphs carry an audio track,
    /// so they are the audioOnly face instead — plan-text correction).
    File writeSubOnlyAssForTest(Directory dir) {
      final f = File('${dir.path}${Platform.pathSeparator}subonly.ass');
      f.writeAsStringSync(
        '[Script Info]\nScriptType: v4.00+\n\n'
        '[V4+ Styles]\n\n'
        '[Events]\n'
        'Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,hi\n',
      );
      return f;
    }

    test('success round returns the fit-in-box rgba frame (D14 main branch)',
        () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final sw = Stopwatch()..start();
      final result = await engine
          .fetch(
            source: _lavfiS1,
            timeMs: 2000,
            maxWidth: 160,
            maxHeight: 160,
          )
          .timeout(_timeout);
      final elapsedMs = sw.elapsedMilliseconds;
      expect(result, isA<MpvThumbnailSuccess>(),
          reason: 'a well-formed local source must fetch successfully '
              '(got: $result)');
      final success = result as MpvThumbnailSuccess;
      // fitIntoBox(640x360, box 160x160) == (160, 90): mpv's vf=scale does
      // the downscale (X4 — the full-resolution frame never crosses FFI).
      expect(success.screenshot.width, 160, reason: 'fit-in-box width');
      expect(success.screenshot.height, 90, reason: 'fit-in-box height');
      expect(success.screenshot.format, 'rgba',
          reason: 'the round requests rgba explicitly (Pitfall 1)');
      expect(success.screenshot.stride, greaterThan(0),
          reason: 'S4: stride must be positive');
      expect(success.screenshot.stride,
          greaterThanOrEqualTo(success.screenshot.width * 4),
          reason: 'S4: stride must cover the full rgba row');
      expect(success.elapsed, greaterThan(Duration.zero));
      expect(success.cacheKey,
          cacheKeyFor(
            source: _lavfiS1,
            resolvedTimeMs: 2000,
            maxWidth: 160,
            maxHeight: 160,
          ),
          reason: 'the success carries the D3 key face for cancel()');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'success',
        'source': 'lavfi-640x360',
        'w': success.screenshot.width,
        'h': success.screenshot.height,
        'format': success.screenshot.format,
        'elapsedMs': elapsedMs,
        'verdict': 'main-branch',
      });
    });

    test('portrait source downscales with swapped w/h; never upscales',
        () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      // Portrait 360x640 into a 160-wide box -> (160, 284).
      final portrait = await engine
          .fetch(source: _lavfiPortrait, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(portrait, isA<MpvThumbnailSuccess>(),
          reason: 'portrait fetch must succeed (got: $portrait)');
      final pShot = (portrait as MpvThumbnailSuccess).screenshot;
      expect(pShot.width, 160, reason: 'portrait fit width');
      expect(pShot.height, 284, reason: 'portrait fit height (swapped face)');
      expect(pShot.width < pShot.height, isTrue,
          reason: 'portrait content: width < height');
      // Never upscale: 240x180 with a 320-wide box keeps the original size.
      final small = await engine
          .fetch(
            source: 'av://lavfi:testsrc2=size=240x180:rate=1:duration=4',
            timeMs: 1000,
            maxWidth: 320,
          )
          .timeout(_timeout);
      expect(small, isA<MpvThumbnailSuccess>(),
          reason: 'small-source fetch must succeed (got: $small)');
      final sShot = (small as MpvThumbnailSuccess).screenshot;
      expect(sShot.width, 240, reason: 'never upscale keeps source width');
      expect(sShot.height, 180, reason: 'never upscale keeps source height');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'portrait',
        'w': pShot.width,
        'h': pShot.height,
        'verdict': 'w-h-swapped',
      });
      probe('thmb-fetch-1', {
        'case': 'never-upscale',
        'w': sShot.width,
        'h': sShot.height,
        'verdict': 'original-size',
      });
    });

    test('audio-only source lands typed audioOnly (zero throw)', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final result = await engine
          .fetch(source: _lavfiAudioOnly, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'audio-only content must land typed, never thrown');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.audioOnly,
          reason: 'D9: no-video-track-plus-audio -> audioOnly '
              '(got: $result)');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'audio-only',
        'reason': 'audioOnly',
        'detail': result.detail.isEmpty
            ? 'none'
            : 'present',
        'verdict': 'typed-zero-throw',
      });
    });

    test('subtitle-only source lands typed noVideoTrack (zero throw)', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final dir = thmbTempDirForTest();
      final subOnly = writeSubOnlyAssForTest(dir);
      final result = await engine
          .fetch(source: subOnly.path, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'zero-media-track content must land typed, never thrown');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.noVideoTrack,
          reason: 'D9: no-video-track-no-audio -> noVideoTrack '
              '(got: $result)');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'no-video-track',
        'reason': 'noVideoTrack',
        'detail': result.detail.isEmpty
            ? 'none'
            : 'present',
        'verdict': 'typed-zero-throw',
      });
    });

    test('truncated fake mp4 lands typed corruptOrDrm (zero throw)', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final dir = thmbTempDirForTest();
      final corrupt = writeCorruptMp4ForTest(dir);
      final result = await engine
          .fetch(source: corrupt.path, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'corrupt input must land typed, never thrown');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.corruptOrDrm,
          reason: 'D9: unreadable-or-drm -> corruptOrDrm (got: $result)');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'corrupt-truncated',
        'reason': 'corruptOrDrm',
        'detail': result.detail.isEmpty
            ? 'none'
            : 'present',
        'verdict': 'typed-zero-throw',
      });
    });

    test('nonexistent path lands typed corruptOrDrm (zero throw)', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final missing =
          '${Directory.systemTemp.path}${Platform.pathSeparator}'
          'mpv_kit_thmb04_missing_$pid.mp4';
      final result = await engine
          .fetch(source: missing, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'a missing file must land typed, never thrown');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.corruptOrDrm,
          reason: 'D9: unreadable path -> corruptOrDrm (got: $result)');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'missing-path',
        'reason': 'corruptOrDrm',
        'detail': result.detail.isEmpty
            ? 'none'
            : 'present',
        'verdict': 'typed-zero-throw',
      });
    });

    test('network scheme lands typed networkStream with zero loadfile',
        () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      // The .invalid TLD guarantees no network traffic could ever resolve —
      // and the engine must reject the scheme BEFORE any loadfile anyway
      // (T-34-02 / thumbnail Out of Scope: no network streams). The
      // zero-loadfile half is asserted on the adapter observation port
      // below once the worker is wired.
      final result = await engine
          .fetch(
            source: 'http://thumbnails.example.invalid/video.mp4',
            timeMs: 1000,
            maxWidth: 160,
          )
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'a network scheme must land typed, never thrown');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.networkStream,
          reason: 'D9: non-file-scheme pre-load reject -> networkStream '
              '(got: $result)');
      // The zero-loadfile half on the adapter observation port: a direct
      // adapter (the same class the engine's default factory builds)
      // rejects the scheme before any loadfile — T-34-02.
      final adapter = MpvWorkerFetchAdapter();
      addTearDown(adapter.dispose);
      final direct = await adapter
          .fetch(
            const ThumbnailRequest(
              source: 'http://thumbnails.example.invalid/video.mp4',
              timeMs: 1000,
              maxWidth: 160,
            ),
          )
          .timeout(_timeout);
      expect(direct, isA<MpvThumbnailFailure>());
      expect((direct as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.networkStream);
      expect(adapter.loadfileCountForTesting, 0,
          reason: 'the pre-load reject must issue zero loadfile commands');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'network-scheme',
        'reason': 'networkStream',
        'loadfileCount': adapter.loadfileCountForTesting,
        'verdict': 'pre-load-reject',
      });
    });

    test('dispatch-net face: a worker factory that faults lands typed '
        'seekFailure, never a throw', () async {
      // The D9 兜底 face: dispatch internals must not leak — a broken
      // worker factory (or any dispatch fault) lands as the engine's typed
      // seekFailure classification through the public fetch face.
      final engine = ThumbnailEngine(
        workerFactory: (slot) => throw StateError('broken worker factory'),
      );
      addTearDown(engine.dispose);
      final result = await engine
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'a dispatch fault must land typed, never thrown');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.seekFailure,
          reason: 'D9 兜底: loadfile/seek/dispatch-family faults -> '
              'seekFailure (got: $result)');
      // The engine stays usable: a healthy follow-up engine still fetches.
      final healthy = ThumbnailEngine();
      addTearDown(healthy.dispose);
      final followUp = await healthy
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(followUp, isA<MpvThumbnailSuccess>(),
          reason: 'the fault face is per-request, not engine-poisoning');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'dispatch-net',
        'reason': 'seekFailure',
        'verdict': 'typed-zero-throw',
      });
    });

    test('worker core reads back the §4 pinned option set (Pitfall 3)',
        () async {
      // The adapter's own read-back port — the worker core is what must
      // carry the pinned headless shape (a test-built comparison instance
      // would only prove mpv accepts the options, not that the worker pins
      // them).
      final adapter = MpvWorkerFetchAdapter();
      addTearDown(adapter.dispose);
      final core = adapter.coreForTesting;
      expect(_pinnedValue(core, 'vo'), 'null');
      expect(_pinnedValue(core, 'ao'), 'null');
      expect(_pinnedValue(core, 'hwdec'), 'no');
      expect(_pinnedValue(core, 'demuxer-max-bytes'), '33554432');
      expect(_pinnedValue(core, 'demuxer-max-back-bytes'), '10485760');
      expect(_pinnedValue(core, 'pause'), 'yes');
      expect(_pinnedValue(core, 'keep-open'), 'always');
      expect(_pinnedValue(core, 'access-references'), 'no');
      expect(_pinnedValue(core, 'idle'), 'yes');
      expect(_pinnedValue(core, 'terminal'), 'no');
      // D2-R1 (34-08): the worker must never leave the decoder thread count
      // at mpv's auto (av_cpu_count()+1 capped at 16 — a 4K HEVC Main10
      // software-decode row measured ≈ +711–745 MB Working Set at the
      // default, +219–233 MB pinned at 2; 34-VALIDATION Numeric Acceptance
      // appendix). The pin is engine policy, distinct from the Player's
      // playback-first size tiers (decoderThreadsForTesting).
      expect(_pinnedValue(core, 'vd-lavc-threads'), '2');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'option-readback',
        'checked': 11,
        'verdict': 'pinned-worker-core',
      });
    });

    test('a superseded probe never memoizes another source\'s face (H1)',
        () async {
      // The H1 pollution construction, deterministic by construction: both
      // fetches are dispatched back-to-back in ONE synchronous Dart block,
      // so `loadfile s1` and `loadfile s2 (replace)` reach mpv microsoconds
      // apart — the still-loading s1 is aborted and round 1's probe
      // converges on ROUND 2's FILE_LOADED. A guard-free round then reads
      // the OTHER source's track face and memoizes it under s1 (the
      // pre-34-09 defect). Event-driven throughout: no sleep, no polling.
      final s1 = 'av://lavfi:testsrc2=size=640x360:rate=1:duration=4';
      final s2 = 'av://lavfi:testsrc2=size=240x180:rate=1:duration=2';
      final adapter = MpvWorkerFetchAdapter();
      addTearDown(adapter.dispose);
      final f1 = adapter
          .fetch(ThumbnailRequest(source: s1, timeMs: 1000, maxWidth: 320))
          .timeout(_timeout);
      final f2 = adapter
          .fetch(ThumbnailRequest(source: s2, timeMs: 1000, maxWidth: 320))
          .timeout(_timeout);
      final r2 = await f2;
      final r1 = await f1;
      expect(r2, isA<MpvThumbnailSuccess>(),
          reason: 'the superseding round fetches cleanly (got: $r2)');
      expect((r2 as MpvThumbnailSuccess).screenshot.width, 240,
          reason: 'round 2 serves its own geometry');
      expect(r1, isA<MpvThumbnailFailure>(),
          reason: 'the superseded round resolves typed, never throws '
              '(got: $r1)');
      final memo = adapter.probeMemoForTesting;
      final s1Face = memo[s1];
      if (s1Face != null) {
        expect(s1Face.$1, 640,
            reason: 'H1: memo[s1] must describe s1 — a superseded round '
                'must not memoize the face it raced (got: $s1Face)');
        expect(s1Face.$2, 360, reason: 's1 dims, not s2 dims');
      }
      // s1 face may be absent entirely (the guard drops the raced probe
      // before memoizing); if present it must be s1's own.
      final s2Face = memo[s2];
      expect(s2Face, isNotNull, reason: 'round 2 memoizes its own source');
      expect(s2Face!.$1, 240);
      expect(s2Face.$2, 180);
      // Duration is recorded but not pinned to a window: the lavfi sources
      // misreport it on synthetic graphs (the T0 note) — dims are the
      // exact cross-source discriminator, so the pollution assertion rides
      // on them (a raced face would carry 640x360 here).
      expect(s2Face.$3, greaterThan(0), reason: 'a usable duration face');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'superseded-probe-memo',
        's1Memo': s1Face?.toString() ?? 'absent',
        'verdict': 'memo-unpolluted',
      });
    });

    test('a superseded main-load round issues no late stop; the next round '
        'fetches cleanly (H1)', () async {
      // The H1 late-command construction: round 2 (memo hit, straight main
      // load on a 4K source) passes its identity guard, then parks inside
      // the screenshot-raw await (a ~33 MB node transfer — a real window).
      // We observe round 2's PLAYBACK_RESTART on the shared core, then
      // start round 3 on a DIFFERENT (also 4K, slow-first-decode) source.
      // A guard-free round 2 then issues its trailing `stop` while round 3
      // is probing — killing round 3's load so its PLAYBACK_RESTART never
      // arrives (the pre-34-09 hang face). Event-driven: the only waits
      // are event futures.
      final s4k =
          'av://lavfi:testsrc2=size=3840x2160:rate=1:duration=4';
      final s4kB =
          'av://lavfi:testsrc2=size=3840x2160:rate=1:duration=2';
      final adapter = MpvWorkerFetchAdapter();
      addTearDown(adapter.dispose);
      final core = adapter.coreForTesting;
      // Round 1: prime the memo (later rounds skip the probe -> straight
      // main load) and prove the source fetches.
      final r1 = await adapter
          .fetch(ThumbnailRequest(source: s4k, timeMs: 1000))
          .timeout(_timeout);
      expect(r1, isA<MpvThumbnailSuccess>(),
          reason: 'the 4K source fetches (memo primed)');
      final round2Restarted = Completer<void>();
      final sub = core.events.listen((e) {
        if (e is PlaybackRestartEvent && !round2Restarted.isCompleted) {
          round2Restarted.complete();
        }
      });
      final f2 = adapter.fetch(ThumbnailRequest(source: s4k, timeMs: 2000));
      await round2Restarted.future.timeout(_timeout);
      await sub.cancel();
      // Round 2 is past its identity guard, inside screenshot-raw. Start
      // round 3 now.
      final sw = Stopwatch()..start();
      final f3 = adapter
          .fetch(ThumbnailRequest(source: s4kB, timeMs: 1000))
          .timeout(_timeout);
      final r3 = await f3;
      final r3Elapsed = sw.elapsed;
      final r2 = await f2.timeout(_timeout);
      expect(r2, isA<MpvThumbnailSuccess>(),
          reason: 'round 2 still lands its own frame');
      expect(r3, isA<MpvThumbnailSuccess>(),
          reason: 'H1: round 3 must not be killed by round 2\'s late stop '
              '(got: $r3)');
      expect(r3Elapsed, lessThan(const Duration(seconds: 20)),
          reason: 'round 3 is bounded, not parked to the harness timeout');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'superseded-late-stop',
        'r3Ms': r3Elapsed.inMilliseconds,
        'verdict': 'next-round-clean',
      });
    });

    test('D11 clamp: out-of-range time still lands a frame', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      // 60000 ms is far beyond any duration the probe will report; the D11
      // clamp (min(t, dur - 500ms)) must absorb it and the round must land
      // a frame with zero failure states.
      final result = await engine
          .fetch(source: _lavfiS1, timeMs: 60000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailSuccess>(),
          reason: 'the clamp must absorb out-of-range times (got: $result)');
      final shot = (result as MpvThumbnailSuccess).screenshot;
      expect(shot.width, 160, reason: 'clamped round still fits the box');
      expect(shot.height, 90, reason: 'clamped round still fits the box');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'd11-clamp',
        'requestedMs': 60000,
        'w': shot.width,
        'h': shot.height,
        'verdict': 'clamp-absorbed',
      });
    });

    test('D1 default time (timeMs omitted) succeeds via the percent path',
        () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      // The engine default (D1): the worker duration preread resolves the
      // key face and the round sends the mpv-native percent syntax. The
      // resolved key is recorded, not asserted to a single value (the
      // lavfi graph misreports its duration — T0 note).
      final result = await engine
          .fetch(source: _lavfiS1, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailSuccess>(),
          reason: 'the D1 default must fetch successfully (got: $result)');
      final key = (result as MpvThumbnailSuccess).cacheKey;
      expect(key, contains('|t='), reason: 'the key carries the resolved t');
      expect(key, contains('|box=160x*'), reason: 'the key carries the box');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'd1-default',
        'resolvedKey': key,
        'verdict': 'percent-path',
      });
    });

    test('engine.invalidate drops the cache entry AND the probe memo (H3)',
        () async {
      // H3 联动裁定 (34-REVIEW): the invalidation and the memo move
      // together — an explicit invalidate() must make the next round
      // re-probe (two loadfiles: probe + main), not serve the memoized
      // dims/duration (one loadfile) behind a dropped cache entry.
      MpvWorkerFetchAdapter? adapter;
      final engine = ThumbnailEngine(workerFactory: (slot) {
        adapter = MpvWorkerFetchAdapter(slot: slot);
        return adapter!;
      });
      addTearDown(engine.dispose);
      int loadfiles() => adapter!.loadfileCountForTesting;
      final r1 = await engine
          .fetch(
            source: _lavfiS1,
            timeMs: 2000,
            maxWidth: 160,
            maxHeight: 160,
          )
          .timeout(_timeout);
      expect(r1, isA<MpvThumbnailSuccess>());
      expect(loadfiles(), 2, reason: 'first round: probe + main load');
      final r2 = await engine
          .fetch(
            source: _lavfiS1,
            timeMs: 2000,
            maxWidth: 160,
            maxHeight: 160,
          )
          .timeout(_timeout);
      expect(r2, isA<MpvThumbnailSuccess>());
      expect(loadfiles(), 2, reason: 'the cached hit runs no loadfile');
      engine.invalidate(_lavfiS1);
      final r3 = await engine
          .fetch(
            source: _lavfiS1,
            timeMs: 2000,
            maxWidth: 160,
            maxHeight: 160,
          )
          .timeout(_timeout);
      expect(r3, isA<MpvThumbnailSuccess>());
      expect(loadfiles(), 4,
          reason: 'H3: after invalidate the round re-probes — the probe '
              'memo was cleared together with the cache entry');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'invalidate-linkage',
        'loadfiles': loadfiles(),
        'verdict': 'cache-and-memo-cleared',
      });
    });

    test('on-disk (size, mtime) change re-probes: fresh dims, memo cleared '
        '(H3)', () async {
      // The H3 test face the review called out: modify the file ON DISK,
      // fetch again, and require the NEW file's dims — the probe memo must
      // not serve the old source's (dims, duration). The carrier is a
      // hand-built uncompressed AVI (the video analog of _wavBytes) so the
      // on-disk rewrite is real: different dimensions -> different size
      // (+ fresh mtime), and a fresh probe serves 320x180 where a stale
      // memo would fit 64x64.
      final dir = Directory.systemTemp.createTempSync('mpv_kit_thmb_h3_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final clip = File('${dir.path}${Platform.pathSeparator}clip.avi');
      clip.writeAsBytesSync(
        _aviBytes(width: 64, height: 64, frames: 4, rgb: (0, 0, 255)),
      );
      MpvWorkerFetchAdapter? adapter;
      final engine = ThumbnailEngine(workerFactory: (slot) {
        adapter = MpvWorkerFetchAdapter(slot: slot);
        return adapter!;
      });
      addTearDown(engine.dispose);
      final r1 = await engine
          .fetch(source: clip.path, timeMs: 1000, maxWidth: 16)
          .timeout(_timeout);
      expect(r1, isA<MpvThumbnailSuccess>(),
          reason: 'the hand-built uncompressed AVI must decode '
              '(rawvideo bgr24; got: $r1)');
      expect((r1 as MpvThumbnailSuccess).screenshot.width, 16);
      final loadfilesAfterR1 = adapter!.loadfileCountForTesting;
      // Replace on disk: 320x180 red — size AND mtime change.
      clip.writeAsBytesSync(
        _aviBytes(width: 320, height: 180, frames: 4, rgb: (255, 0, 0)),
      );
      // No box constraint: the served frame face comes from the probe dims.
      // Stale memo -> fitIntoBox(64x64, no box) -> 64-wide frame; fresh
      // probe -> 320-wide frame.
      final r2 = await engine
          .fetch(source: clip.path, timeMs: 1000)
          .timeout(_timeout);
      expect(r2, isA<MpvThumbnailSuccess>(),
          reason: 'the changed file must still fetch (got: $r2)');
      expect((r2 as MpvThumbnailSuccess).screenshot.width, 320,
          reason: 'H3: the changed file must be re-probed — the memo must '
              'not serve the old 64x64 dims');
      expect(adapter!.loadfileCountForTesting - loadfilesAfterR1, 2,
          reason: 'the round re-ran probe + main (memo cleared)');
      // Evidence: THMB-PROBE {"schema":"thmb-fetch-1",...} (emitted below; key order is the contract)
      probe('thmb-fetch-1', {
        'case': 'stat-change-reprobe',
        'width': r2.screenshot.width,
        'verdict': 'memo-cleared-on-disk-change',
      });
    });
  });

  group('THMB-06 engine-real: pregenerate progress stream + failure isolation',
      () {
    Directory thmbTempDir() {
      final dir = Directory.systemTemp.createTempSync('mpv_kit_thmb06_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      return dir;
    }

    File writeCorruptMp4(Directory dir) {
      final f = File('${dir.path}${Platform.pathSeparator}corrupt.mp4');
      f.writeAsBytesSync(<int>[
        0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, // size + ftyp
        0x6D, 0x70, 0x34, 0x32, 0x00, 0x00, 0x00, 0x00, // mp42 brand
        ...List<int>.filled(256, 0x55),
      ]);
      return f;
    }

    test('mixed table: progress events settle with the truthful triple and '
        'one failure never breaks the rest', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final dir = thmbTempDir();
      final corrupt = writeCorruptMp4(dir);
      // The plan's mixed source table: normal + audio-only + truncated
      // corrupt. Truthful accounting for this table: 1 success + 2 typed
      // failures of DIFFERENT reasons (the plan text's completed==1 /
      // failed==1 / total==2 arithmetic drops one of the two negative
      // sources — corrected here, recorded in the 34-04 SUMMARY).
      final requests = <ThumbnailRequest>[
        const ThumbnailRequest(
          source: _lavfiS1,
          timeMs: 2000,
          maxWidth: 160,
          maxHeight: 160,
        ),
        const ThumbnailRequest(
          source: _lavfiAudioOnly,
          timeMs: 1000,
          maxWidth: 160,
        ),
        ThumbnailRequest(
          source: corrupt.path,
          timeMs: 1000,
          maxWidth: 160,
        ),
      ];
      final events = await engine
          .pregenerate(requests)
          .toList()
          .timeout(_timeout);
      // Initial zero-progress event first.
      expect(events.first.total, 3, reason: 'initial total is the batch size');
      expect(events.first.completed, 0);
      expect(events.first.failed, 0);
      // completed 单调 across the whole sequence (Pitfall 8 口径).
      var lastCompleted = 0;
      for (final event in events) {
        expect(event.completed, greaterThanOrEqualTo(lastCompleted));
        lastCompleted = event.completed;
      }
      final last = events.last;
      expect(last.completed, 1, reason: 'the normal source succeeded');
      expect(last.failed, 2, reason: 'audio-only + corrupt landed typed');
      expect(last.total, 3, reason: 'no cancellations: total stays the batch size');
      expect(last.completed + last.failed, last.total,
          reason: 'the accounting invariant: every item resolved exactly once');
      // Failure isolation (THMB-06): the corrupt item was still processed
      // after the audio-only item failed — its typed face is observable by
      // the batch continuing to the end.
      expect(events.length, greaterThanOrEqualTo(4),
          reason: 'initial zero-progress + one event per resolved item');
      // THMB-03 CI half closeout: the normal item's frame is exactly the
      // fit-in-box result (mpv-internal scale, never upscaled).
      final success = await engine
          .fetch(
            source: _lavfiS1,
            timeMs: 2000,
            maxWidth: 160,
            maxHeight: 160,
          )
          .timeout(_timeout);
      expect(success, isA<MpvThumbnailSuccess>());
      expect((success as MpvThumbnailSuccess).screenshot.width, 160);
      expect(success.screenshot.height, 90);
      // Evidence: THMB-PROBE {"schema":"thmb-pregen-1",...} (emitted below; key order is the contract)
      probe('thmb-pregen-1', {
        'table': 'normal+audio-only+corrupt',
        'completed': last.completed,
        'total': last.total,
        'failed': last.failed,
        'events': events.length,
        'verdict': 'mixed-table-isolated',
      });
    });

    test('cancelled items are removed from total and never counted as '
        'completed or failed', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final requests = <ThumbnailRequest>[
        const ThumbnailRequest(source: _lavfiS1, timeMs: 2000, maxWidth: 160),
        const ThumbnailRequest(
          source: _lavfiAudioOnly,
          timeMs: 1000,
          maxWidth: 160,
        ),
        const ThumbnailRequest(
          source: _lavfiPortrait,
          timeMs: 1000,
          maxWidth: 160,
        ),
      ];
      final events = <ThumbnailProgress>[];
      final done = Completer<void>();
      final firstEvent = Completer<void>();
      final sub = engine.pregenerate(requests).listen(
        (event) {
          events.add(event);
          if (events.length == 1) {
            firstEvent.complete();
          }
        },
        onDone: done.complete,
      );
      // The zero-progress event proves the batch body started (its
      // cancellation epoch baseline is fixed) and the first round is in
      // flight — cancel BEFORE any fetch completes (real rounds take
      // hundreds of ms; this gap is microtasks).
      await firstEvent.future.timeout(_timeout);
      engine.cancelAll();
      await done.future.timeout(_timeout);
      await sub.cancel();
      final initialTotal = 3;
      final last = events.last;
      // The Pitfall-8 口径 invariants: cancelled 只减 total; completed only
      // counts successes; failed only counts typed failures.
      final cancelledCount = initialTotal - last.total;
      expect(cancelledCount, greaterThanOrEqualTo(1),
          reason: 'immediate cancelAll cancels at least the in-flight item');
      expect(last.completed + last.failed, last.total,
          reason: 'completed + failed == live total (no cancelled item '
              'counted in either)');
      expect(initialTotal, last.total + cancelledCount,
          reason: 'completed + failed + cancelled == initial batch size');
      var lastCompleted = 0;
      for (final event in events) {
        expect(event.completed, greaterThanOrEqualTo(lastCompleted));
        lastCompleted = event.completed;
      }
      // Evidence: THMB-PROBE {"schema":"thmb-pregen-1",...} (emitted below; key order is the contract)
      probe('thmb-pregen-1', {
        'table': 'cancel-face',
        'completed': last.completed,
        'total': last.total,
        'failed': last.failed,
        'cancelled': cancelledCount,
        'verdict': 'cancelled-never-completed',
      });
    });
  });

  group('THMB-05 engine-real: maxConcurrent=2 smoke with two real cores', () {
    test('two concurrent fetches run on two real cores, in-flight peak <= 2',
        () async {
      // The test-built factory registers every adapter (the same class the
      // default factory builds) behind a counting wrapper — the in-flight
      // peak observation needs no polling: the counter moves synchronously
      // at round start/end.
      final adapters = <MpvWorkerFetchAdapter>[];
      var inFlight = 0;
      var peak = 0;
      final engine = ThumbnailEngine(
        maxConcurrent: 2,
        workerFactory: (slot) {
          final adapter = MpvWorkerFetchAdapter(slot: slot);
          adapters.add(adapter);
          return _CountingWorker(adapter, () {
            inFlight++;
            if (inFlight > peak) peak = inFlight;
          }, () {
            inFlight--;
          });
        },
      );
      addTearDown(engine.dispose);
      final results = await Future.wait(<Future<MpvThumbnailResult>>[
        engine
            .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
            .timeout(_timeout),
        engine
            .fetch(
              source: 'av://lavfi:testsrc2=size=240x180:rate=1:duration=4',
              timeMs: 1000,
              maxWidth: 160,
            )
            .timeout(_timeout),
      ]);
      expect(results, everyElement(isA<MpvThumbnailSuccess>()),
          reason: 'both sources fetched successfully (got: $results)');
      expect(adapters.length, 2,
          reason: 'the D6 pool condition: two slots -> two lazy workers');
      expect(peak, lessThanOrEqualTo(2),
          reason: 'THMB-05: the real in-flight peak never exceeds '
              'maxConcurrent');
      expect(peak, 2, reason: 'two real cores ran concurrently');
      expect(inFlight, 0, reason: 'both rounds completed');
      // Evidence: THMB-PROBE {"schema":"thmb-conc-1",...} (emitted below; key order is the contract)
      probe('thmb-conc-1', {
        'maxConcurrent': 2,
        'peak': peak,
        'workers': adapters.length,
        'verdict': 'real-cores-bounded',
      });
    });
  });

  group('THMB-08 engine-real: four dispose paths + idle reclaim all reach '
      'aliveWorkerCount == 0', () {
    // The teardown contract is the Phase 32 `disposeAsync` + `coreDisposed`
    // bounded wait per core (Analog C, Don't Hand-Roll) — the engine never
    // writes its own timeout or kill logic. Each path asserts the engine's
    // internal count port (`aliveWorkerCount`) and prints one evidence row.
    test('path 1: after a successful fetch, dispose reaches zero', () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      final result = await engine
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailSuccess>(),
          reason: 'the success-path round must leave a live worker');
      expect(engine.aliveWorkerCount, 1,
          reason: 'the lazy worker is alive after a round');
      await engine.dispose().timeout(_timeout);
      expect(engine.aliveWorkerCount, 0, reason: 'THMB-08 path 1: zero');
      // Evidence: THMB-PROBE {"schema":"thmb-dispose-1",...} (emitted below; key order is the contract)
      probe('thmb-dispose-1', {
        'path': 'success-dispose',
        'aliveAfter': engine.aliveWorkerCount,
        'verdict': 'zero-survivors',
      });
    });

    test('path 2: after a typed round failure, dispose reaches zero',
        () async {
      final engine = ThumbnailEngine();
      addTearDown(engine.dispose);
      // The failure face: the probe load of a nonexistent path ends with
      // END_FILE(error) — the round lands typed corruptOrDrm with a live
      // worker (the core exists, the media failed).
      final result = await engine
          .fetch(
            source:
                '${Directory.systemTemp.path}${Platform.pathSeparator}'
                'mpv_kit_thmb08_missing_$pid.mp4',
            timeMs: 1000,
            maxWidth: 160,
          )
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'the failing round must land typed (got: $result)');
      expect(engine.aliveWorkerCount, 1,
          reason: 'the worker survives a failed round (a core cannot be '
              'force-killed mid-round)');
      await engine.dispose().timeout(_timeout);
      expect(engine.aliveWorkerCount, 0, reason: 'THMB-08 path 2: zero');
      // Evidence: THMB-PROBE {"schema":"thmb-dispose-1",...} (emitted below; key order is the contract)
      probe('thmb-dispose-1', {
        'path': 'failure-dispose',
        'aliveAfter': engine.aliveWorkerCount,
        'verdict': 'zero-survivors',
      });
    });

    test('path 3: after a round timeout, dispose reaches zero', () async {
      // Inject a request timeout that fires on the next event-loop turn:
      // Duration.zero makes Future.timeout deterministically win against a
      // real round on every platform — the round needs cross-thread mpv
      // command round-trips and cannot complete before the due timer (the
      // former 5 ms window was beatable on Apple Silicon: run 50104281282's
      // macos-15 leg finished the whole round inside it and landed
      // Success). The slot is released with the typed timeout while the
      // underlying round runs out unobserved (34-09 H1 guards make the
      // late round harmless); dispose then tears the core down through the
      // Phase 32 contract.
      final engine = ThumbnailEngine(
        requestTimeout: Duration.zero,
      );
      addTearDown(engine.dispose);
      final result = await engine
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailFailure>(),
          reason: 'the zero-length bound must time the round out '
              '(got: $result)');
      expect((result as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.timeout,
          reason: 'the timeout lands as the D9 timeout face');
      await engine.dispose().timeout(_timeout);
      expect(engine.aliveWorkerCount, 0, reason: 'THMB-08 path 3: zero');
      // Evidence: THMB-PROBE {"schema":"thmb-dispose-1",...} (emitted below; key order is the contract)
      probe('thmb-dispose-1', {
        'path': 'timeout-dispose',
        'aliveAfter': engine.aliveWorkerCount,
        'verdict': 'zero-survivors',
      });
    });

    test('path 4: parent-close face — idempotent dispose, post-dispose '
        'fetch lands typed disposed', () async {
      final engine = ThumbnailEngine();
      // NO addTearDown(engine.dispose): this test IS the dispose face.
      final result = await engine
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailSuccess>());
      // First dispose: the parent-close engine face (34-06's facade dispose
      // delegates here). Idempotency gate first-line convention.
      await engine.dispose().timeout(_timeout);
      expect(engine.aliveWorkerCount, 0, reason: 'THMB-08 path 4: zero');
      // Double dispose: the second call is a no-op (still zero, no throw).
      await engine.dispose().timeout(_timeout);
      expect(engine.aliveWorkerCount, 0);
      // Post-dispose fetch: the typed disposed face (D9 lifecycle), never a
      // throw.
      final lateResult = await engine
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(lateResult, isA<MpvThumbnailFailure>());
      expect((lateResult as MpvThumbnailFailure).reason,
          MpvThumbnailFailureReason.disposed,
          reason: 'dispose surfaces as the D9 disposed face');
      // Evidence: THMB-PROBE {"schema":"thmb-dispose-1",...} (emitted below; key order is the contract)
      probe('thmb-dispose-1', {
        'path': 'parent-close',
        'aliveAfter': engine.aliveWorkerCount,
        'doubleDispose': 'idempotent',
        'lateFetch': 'disposed',
        'verdict': 'zero-survivors',
      });
    });

    test('path 5: idle reclaim self-destructs the worker (callback wait)',
        () async {
      final workerDisposed = Completer<void>();
      final engine = ThumbnailEngine(
        idleTimeout: const Duration(milliseconds: 50),
        onWorkerDisposed: (slot) => workerDisposed.complete(),
      );
      addTearDown(engine.dispose);
      final result = await engine
          .fetch(source: _lavfiS1, timeMs: 1000, maxWidth: 160)
          .timeout(_timeout);
      expect(result, isA<MpvThumbnailSuccess>());
      expect(engine.aliveWorkerCount, 1, reason: 'the worker is alive');
      // Event-driven wait: the hook fires after the idle reclaim's teardown
      // completes (disposeAsync + coreDisposed) — no polling, no sleep.
      await workerDisposed.future.timeout(_timeout);
      expect(engine.aliveWorkerCount, 0, reason: 'THMB-08 idle path: zero');
      // Evidence: THMB-PROBE {"schema":"thmb-dispose-1",...} (emitted below; key order is the contract)
      probe('thmb-dispose-1', {
        'path': 'idle-reclaim',
        'aliveAfter': engine.aliveWorkerCount,
        'verdict': 'zero-survivors',
      });
    });
  });

  group('compat facade: thumbnailData (D10 envelope, 34-05)', () {
    // The P0 acceptance bar (34-RESEARCH 兼容包络): the downstream single
    // call site FlutterVideoThumbnailPlus.thumbnailData(video:,
    // imageFormat: jpeg, maxWidth: 320, maxHeight: 320, timeMs: 1000,
    // quality: 85) is mechanically replaceable by
    // MpvThumbnailCompat.thumbnailData(video:, maxWidth:, maxHeight:) —
    // jpeg/timeMs/quality are the D10 defaults. Semantics verbatim: a
    // Future<Uint8List?> that never throws, null on every failure (the
    // typed D9 reason stays observable via lastFailure); the JPEG is
    // written by mpv's bundled libjpeg through the screenshot-to-file
    // relay, so the Dart side only does temp-file IO and hand-written
    // byte validation (zero encoding/image dependencies — T-34-SC).
    //
    // The D3 cache key is frame identity (source|t|box — frozen ruling),
    // so the quality-passthrough evidence below runs on two facade
    // instances (one engine per (format, quality)) to give the encoder an
    // honest comparison instead of a D3 cache hit.

    /// The S12-shaped truncated fake mp4 (ftyp box header, no moov).
    File writeCorruptForTest(Directory dir) {
      final f = File('${dir.path}${Platform.pathSeparator}corrupt.mp4');
      f.writeAsBytesSync(<int>[
        0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70, // size + ftyp
        0x6D, 0x70, 0x34, 0x32, 0x00, 0x00, 0x00, 0x00, // mp42 brand
        ...List<int>.filled(256, 0x55),
      ]);
      return f;
    }

    test('D10 shape: 320 box returns jpeg bytes, SOF fit, never-upscale',
        () async {
      final compat = MpvThumbnailCompat();
      addTearDown(compat.dispose);
      final bytes = await compat
          .thumbnailData(video: _lavfiS1, maxWidth: 320, maxHeight: 320)
          .timeout(_timeout);
      expect(bytes, isNotNull,
          reason: 'the D10 envelope call must succeed on a well-formed '
              'local source');
      expect(bytes![0], 0xFF, reason: 'JPEG SOI head byte 0');
      expect(bytes[1], 0xD8, reason: 'JPEG SOI head byte 1');
      expect(bytes[bytes.length - 2], 0xFF, reason: 'JPEG EOI tail byte -2');
      expect(bytes[bytes.length - 1], 0xD9, reason: 'JPEG EOI tail byte -1');
      final dims = _sofDims(bytes);
      expect(dims, isNotNull,
          reason: 'the relay jpeg must carry an SOF frame header');
      expect(dims!.$1, lessThanOrEqualTo(320), reason: 'SOF width <= box');
      expect(dims.$2, lessThanOrEqualTo(320), reason: 'SOF height <= box');
      expect(compat.lastFailure, isNull,
          reason: 'a success must leave the diagnostic port empty');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'd10-shape',
        'bytes': bytes.length,
        'sof': '${dims.$1}x${dims.$2}',
        'magic': 'ffd8-ffd9',
        'verdict': 'jpeg-magic-fit',
      });
    });

    test('defaults: video-only call succeeds via timeMs=1000/format=jpeg',
        () async {
      final compat = MpvThumbnailCompat();
      addTearDown(compat.dispose);
      // The downstream call face with only the required argument: the
      // defaults must reproduce the envelope shape (jpeg bytes at t=1000 —
      // the black-first-frame avoidance default, verbatim with the plugin).
      final bytes =
          await compat.thumbnailData(video: _lavfiS1).timeout(_timeout);
      expect(bytes, isNotNull,
          reason: 'the default call face must succeed (timeMs=1000 and '
              'format=jpeg are the D10 defaults)');
      expect(bytes![0] == 0xFF && bytes[1] == 0xD8, isTrue,
          reason: 'the default format is jpeg (SOI magic)');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'defaults',
        'bytes': bytes.length,
        'verdict': 'default-params',
      });
    });

    test('failures convert to null with typed lastFailure (zero throw)',
        () async {
      final compat = MpvThumbnailCompat();
      addTearDown(compat.dispose);
      final dir = Directory.systemTemp.createTempSync('mpv_kit_compat_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final corrupt = writeCorruptForTest(dir);
      // Corrupt truncated input: the D9 corruptOrDrm face through the facade.
      final corruptBytes = await compat
          .thumbnailData(video: corrupt.path, maxWidth: 320, maxHeight: 320)
          .timeout(_timeout);
      expect(corruptBytes, isNull, reason: 'corrupt input -> null');
      expect(compat.lastFailure?.reason, MpvThumbnailFailureReason.corruptOrDrm,
          reason: 'D9: unreadable-or-drm -> corruptOrDrm '
              '(got: ${compat.lastFailure})');
      // Missing path: same unreadable face.
      final missing = '${dir.path}${Platform.pathSeparator}missing_$pid.mp4';
      final missingBytes =
          await compat.thumbnailData(video: missing).timeout(_timeout);
      expect(missingBytes, isNull, reason: 'missing path -> null');
      expect(compat.lastFailure?.reason, MpvThumbnailFailureReason.corruptOrDrm,
          reason: 'D9: unreadable path -> corruptOrDrm '
              '(got: ${compat.lastFailure})');
      // Network scheme: pre-load reject before any round runs (T-34-02).
      final netBytes = await compat
          .thumbnailData(video: 'http://thumbnails.example.invalid/v.mp4')
          .timeout(_timeout);
      expect(netBytes, isNull, reason: 'network scheme -> null');
      expect(compat.lastFailure?.reason,
          MpvThumbnailFailureReason.networkStream,
          reason: 'D9: non-file-scheme pre-load reject -> networkStream '
              '(got: ${compat.lastFailure})');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'failures',
        'reasons': 'corruptOrDrm,corruptOrDrm,networkStream',
        'verdict': 'null-never-throw',
      });
    });

    test('five-exit zero residue + quality passthrough record', () async {
      int residueCount() => Directory.systemTemp
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('mpv_kit_thumb_'))
          .length;
      // Exit 1 — success.
      final compat = MpvThumbnailCompat();
      addTearDown(compat.dispose);
      final ok = await compat
          .thumbnailData(video: _lavfiS1, maxWidth: 320, maxHeight: 320)
          .timeout(_timeout);
      expect(ok, isNotNull, reason: 'the success exit must produce bytes');
      expect(residueCount(), 0, reason: 'success exit: zero relay residue');
      // Exit 2 — failure (corrupt input; the relay never wrote or cleaned).
      final dir = Directory.systemTemp.createTempSync('mpv_kit_compat_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final bad = await compat
          .thumbnailData(video: writeCorruptForTest(dir).path)
          .timeout(_timeout);
      expect(bad, isNull, reason: 'the failure exit lands null');
      expect(residueCount(), 0, reason: 'failure exit: zero relay residue');
      // Exit 3 — dispose race: an in-flight round torn down mid-flight.
      final racer = MpvThumbnailCompat();
      final pending = racer.thumbnailData(
        video: _lavfiS1,
        maxWidth: 320,
        maxHeight: 320,
      );
      await racer.dispose();
      final raced = await pending.timeout(_timeout);
      expect(raced, isNull,
          reason: 'a round raced by dispose converts to null');
      expect(residueCount(), 0,
          reason: 'dispose-race exit: zero relay residue');
      // Quality passthrough (recorded-not-asserted — encoder behavior, per
      // plan): two facade instances so the D3 frame-identity cache cannot
      // serve the first encoding to the second request.
      final q50 = MpvThumbnailCompat();
      final q85 = MpvThumbnailCompat();
      addTearDown(q50.dispose);
      addTearDown(q85.dispose);
      final b50 = await q50
          .thumbnailData(
            video: _lavfiS1,
            maxWidth: 320,
            maxHeight: 320,
            quality: 50,
          )
          .timeout(_timeout);
      final b85 = await q85
          .thumbnailData(
            video: _lavfiS1,
            maxWidth: 320,
            maxHeight: 320,
            quality: 85,
          )
          .timeout(_timeout);
      expect(b50, isNotNull, reason: 'q50 round must succeed');
      expect(b85, isNotNull, reason: 'q85 round must succeed');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'quality-passthrough',
        'q50Bytes': b50!.length,
        'q85Bytes': b85!.length,
        'verdict': 'recorded-not-asserted',
      });
      probe('thmb-compat-1', {
        'case': 'residue',
        'exits': 'success,failure,dispose-race',
        'residue': residueCount(),
        'verdict': 'zero-residue',
      });
    });

    test('compat relay worker core reads back the pinned option set incl. '
        'vd-lavc-threads (H2/D2-R1)', () async {
      // The relay worker's own read-back port — the compat face must carry
      // the same headless shape as the real adapter (H2: 34-08's D2-R1 pin
      // landed only on MpvWorkerFetchAdapter; the hand-copied relay set
      // lacked `vd-lavc-threads`, leaving the 4K software-decode row at
      // mpv's auto ≈ +711–745 MB on a 16-logical-core machine).
      final compat = MpvThumbnailCompat();
      addTearDown(compat.dispose);
      final core = compat.relayWorkerCoreForTesting();
      addTearDown(core.dispose);
      expect(_pinnedValue(core, 'vo'), 'null');
      expect(_pinnedValue(core, 'ao'), 'null');
      expect(_pinnedValue(core, 'hwdec'), 'no');
      expect(_pinnedValue(core, 'vd-lavc-threads'), '2',
          reason: 'H2/D2-R1: the compat relay core must pin the decoder '
              'thread count exactly like the adapter core');
      expect(_pinnedValue(core, 'demuxer-max-bytes'), '33554432');
      expect(_pinnedValue(core, 'demuxer-max-back-bytes'), '10485760');
      expect(_pinnedValue(core, 'pause'), 'yes');
      expect(_pinnedValue(core, 'keep-open'), 'always');
      expect(_pinnedValue(core, 'access-references'), 'no');
      expect(_pinnedValue(core, 'idle'), 'yes');
      expect(_pinnedValue(core, 'terminal'), 'no');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'relay-worker-option-readback',
        'checked': 11,
        'verdict': 'pinned-relay-core',
      });
    });

    test('lifecycle: double dispose idempotent; post-dispose call -> null',
        () async {
      final compat = MpvThumbnailCompat();
      final bytes = await compat
          .thumbnailData(video: _lavfiS1, maxWidth: 160)
          .timeout(_timeout);
      expect(bytes, isNotNull, reason: 'the pre-dispose call succeeds');
      await compat.dispose();
      await compat.dispose(); // second dispose is a no-op
      final after = await compat
          .thumbnailData(video: _lavfiS1, maxWidth: 160)
          .timeout(_timeout);
      expect(after, isNull, reason: 'post-dispose call lands null');
      expect(compat.lastFailure?.reason, MpvThumbnailFailureReason.disposed,
          reason: 'the disposed face is typed on the diagnostic port '
              '(got: ${compat.lastFailure})');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'lifecycle',
        'verdict': 'dispose-idempotent-null',
      });
    });

    test('injected engine seam: fake failure -> null, fake jpeg -> bytes',
        () async {
      // The constructor seam (forTesting engines — the tests' own ownership;
      // the facade must NOT dispose an injected engine): proves the facade's
      // null conversion and byte validation independent of libmpv.
      final fakeEngine = ThumbnailEngine.forTesting(
        fetchFn: (request) async => const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.timeout,
          detail: 'injected fake failure',
        ),
      );
      addTearDown(fakeEngine.dispose);
      final failing = MpvThumbnailCompat(engine: fakeEngine);
      addTearDown(failing.dispose);
      final f =
          await failing.thumbnailData(video: _lavfiS1).timeout(_timeout);
      expect(f, isNull, reason: 'a typed failure converts to null');
      expect(failing.lastFailure?.reason, MpvThumbnailFailureReason.timeout,
          reason: 'the injected reason reaches the diagnostic port');
      final okEngine = ThumbnailEngine.forTesting(
        fetchFn: (request) async => MpvThumbnailSuccess(
          screenshot: const MpvScreenshot(
            width: 16,
            height: 16,
            stride: 64,
            format: 'jpeg',
            data: <int>[0xFF, 0xD8, 0x00, 0x01, 0xFF, 0xD9],
          ),
          cacheKey: 'fake',
          elapsed: Duration.zero,
        ),
      );
      addTearDown(okEngine.dispose);
      final succeeding = MpvThumbnailCompat(engine: okEngine);
      addTearDown(succeeding.dispose);
      final s =
          await succeeding.thumbnailData(video: _lavfiS1).timeout(_timeout);
      expect(s, isNotNull,
          reason: 'a jpeg-marked success delivers its bytes');
      expect(s![0], 0xFF, reason: 'the relay bytes pass through unchanged');
      // Evidence: THMB-PROBE {"schema":"thmb-compat-1",...} (emitted below; key order is the contract)
      probe('thmb-compat-1', {
        'case': 'injected-seam',
        'verdict': 'null-and-bytes',
      });
    });
  });

  group('S13 system-thumbnail parity (Windows-local evidence; hosted '
      'record-only)', () {
    // The quality acceptance bar (34-RESEARCH §System-thumbnail parity):
    // the same test clip goes through (1) the engine (the D10 facade, jpeg
    // <=320 @1000ms q85 — the envelope call) and (2) the Windows Shell's
    // same handler (IShellItemImageFactory::GetImage, the Explorer
    // cache-miss extraction path, ~256 tier) -> PNG; the six parity
    // checklist fields are recorded per clip with a side-by-side montage.
    // verdicts are acceptance evidence, NOT a gate red/green line (裁决
    // 边界逐字): mechanism-class engine fails halt (they would contradict
    // the S1/S6/S7 pinned conclusions), visual/sharpness differences are
    // recorded for user adjudication.
    //
    // Three-segment containment (缺一不可 — the gated windows CI leg is
    // structurally record-only by construction):
    //   guard 1 — non-Windows -> pending(hosted) record row, return;
    //   guard 2 — local media probe (the gitignored route_samples set is
    //             absent on a fresh checkout; the gated leg has no media
    //             download step) -> pending(no-local-media) record row,
    //             return — zero PowerShell calls, zero assertion failures;
    //   guard 3 — only with media present (this machine): the real
    //             capture. The PowerShell/artifact surface is strictly
    //             local-only (evidence/parity-windows/ stays out of git).
    test('three-guard capture: pending rows on hosted/no-media; fields with '
        'media', () async {
      // Guard 1 — hosted legs.
      if (!Platform.isWindows) {
        probe('thmb-parity-1', {
          'guard': '1-non-windows',
          'verdict': 'pending(hosted)',
        });
        return;
      }
      // Guard 2 — local media probe (the gitignored route_samples set).
      final samplesDir = _findRouteSamplesDir();
      final h264 = samplesDir == null
          ? null
          : File('${samplesDir.path}${Platform.pathSeparator}h264-8bit.mp4');
      if (h264 == null || !h264.existsSync()) {
        probe('thmb-parity-1', {
          'guard': '2-local-media',
          'missing': 'route_samples-h264',
          'verdict': 'pending(no-local-media)',
        });
        return;
      }

      // Guard 3 — local Windows with media: the real capture. Evidence
      // directory is the repo-root local dir (not committed, not ignored —
      // handled as an out-of-git local artifact per the plan prohibition).
      final repoRoot = samplesDir!.parent.parent.parent;
      final evidence = Directory(
        '${repoRoot.path}${Platform.pathSeparator}evidence'
        '${Platform.pathSeparator}parity-windows',
      )..createSync(recursive: true);
      final tmp = Directory.systemTemp.createTempSync('mpv_kit_s13_test');
      addTearDown(() {
        if (tmp.existsSync()) tmp.deleteSync(recursive: true);
      });

      // Portrait test clip: engine stills from the transpose lavfi source
      // (360x640) wrapped into a hand-written MJPG AVI (RIFF header + MJPG
      // fourcc + idx1 — local temp only, never committed). Frame order:
      // black / portrait red-right / white / gray at 1 fps, so t=1000ms
      // lands on the portrait frame while frame 0 (black) exposes any
      // extractor that takes the first frame (the no-contract face the
      // research documents for Windows).
      final core = _createCore();
      addTearDown(core.dispose);
      final graphs = <String>[
        'av://lavfi:color=c=black:size=360x640:rate=1:duration=1',
        _lavfiPortrait,
        'av://lavfi:color=c=white:size=360x640:rate=1:duration=1',
        'av://lavfi:color=c=gray:size=360x640:rate=1:duration=1',
      ];
      final stills = <List<int>>[];
      for (final graph in graphs) {
        final restarted = core.events
            .firstWhere((e) => e is PlaybackRestartEvent)
            .timeout(_timeout);
        await core.commandAsync(['loadfile', graph, 'replace']).result;
        await restarted;
        final still =
            File('${tmp.path}${Platform.pathSeparator}still_${stills.length}.jpg');
        await core
            .commandAsync(['screenshot-to-file', still.path, 'video']).result;
        stills.add(still.readAsBytesSync());
      }
      final fixture = File(
        '${tmp.path}${Platform.pathSeparator}portrait-mjpg.avi',
      );
      fixture.writeAsBytesSync(_mjpgAvi(stills, 360, 640, 1));

      // Engine side — the D10 envelope call per clip (mechanism faces: the
      // S1/S6-pinned pipeline must produce both jpegs; a null here halts).
      final compat = MpvThumbnailCompat();
      addTearDown(compat.dispose);
      final enginePortrait = await compat
          .thumbnailData(video: fixture.path, maxWidth: 320, maxHeight: 320)
          .timeout(_timeout);
      expect(enginePortrait, isNotNull,
          reason: 'mechanism face: the engine must produce the portrait '
              'parity jpeg (S1/S6 pinned the pipeline)');
      final engineH264 = await compat
          .thumbnailData(video: h264.path, maxWidth: 320, maxHeight: 320)
          .timeout(_timeout);
      expect(engineH264, isNotNull,
          reason: 'mechanism face: the engine must produce the h264 parity '
              'jpeg');
      final enginePortraitPath =
          '${evidence.path}${Platform.pathSeparator}engine-portrait.jpg';
      final engineH264Path =
          '${evidence.path}${Platform.pathSeparator}engine-h264.jpg';
      File(enginePortraitPath).writeAsBytesSync(enginePortrait!);
      File(engineH264Path).writeAsBytesSync(engineH264!);

      // Source dims for the aspect field (demux dims, T0 probe pattern).
      final (srcW1, srcH1) = await _probeDemuxDims(core, fixture.path);
      final (srcW2, srcH2) = await _probeDemuxDims(core, h264.path);

      // Shell side — one PowerShell call per clip, no retry (S5); a failure
      // records a fail field and the capture continues (the MJPG AVI may be
      // rejected by the Shell/MF extractor — the plan pre-authorizes the
      // covered-by-S6 record for the upright field in that face).
      final ps1 = _writeParityPs1(tmp);
      final capturePortrait = await _shellCapture(
        ps1,
        fixture.path,
        enginePortraitPath,
        '${evidence.path}${Platform.pathSeparator}shell-portrait.png',
        '${evidence.path}${Platform.pathSeparator}montage-portrait.png',
      );
      final captureH264 = await _shellCapture(
        ps1,
        h264.path,
        engineH264Path,
        '${evidence.path}${Platform.pathSeparator}shell-h264.png',
        '${evidence.path}${Platform.pathSeparator}montage-h264.png',
      );

      final md = <String>[
        '# S13 parity fields — engine (mpv_kit D10 facade) vs Windows Shell',
        '',
        'Generated: ${DateTime.now().toUtc().toIso8601String()}; schema '
            'thmb-parity-1; artifacts local-only (不入库，不进 golden).',
        '',
        '| clip | field | engine | shell |',
        '|---|---|---|---|',
      ];

      // Records one clip's six parity fields (key order = the parity
      // checklist (a)-(f)). Mechanism-class engine fails assert red (they
      // would contradict the S1/S6/S7 pinned conclusions -> 停下汇报);
      // shell-side differences and extraction failures are recorded only
      // (system behavior, not ours to fix; the MJPG AVI rejection face
      // pre-authorizes the covered-by-S6 upright record).
      void recordClip(
        String clip,
        int srcW,
        int srcH,
        List<int> engineJpeg,
        Map<String, Object?> capture,
      ) {
        final engineStats = capture['engine']! as Map<String, Object?>;
        final shellOk = capture['shellOk'] == true;
        final shellStats =
            shellOk ? capture['shell']! as Map<String, Object?> : null;
        final shellError = '${capture['error'] ?? ''}';
        final eDims = _sofDims(engineJpeg);
        String row(String field, String engine, String shell) {
          md.add('| $clip | $field | $engine | $shell |');
          return '$field: engine=$engine shell=$shell';
        }

        // (a) not-black — a mechanism check on the portrait clip only (its
        // frame 0 is black by construction, so luma > threshold at t=1000ms
        // proves the time-point face S2a/S10 pinned); the h264 clip's
        // content is not constructed for this, so its value is recorded.
        final nbE =
            '${_parityNotBlack(engineStats)}(${_lumaOf(engineStats)})';
        final nbS = shellOk
            ? '${_parityNotBlack(shellStats!)}(${_lumaOf(shellStats)})'
            : 'n/a(shell-extract-fail)';
        final notBlack = row('notBlack', nbE, nbS);
        if (clip.contains('portrait')) {
          expect(_parityNotBlack(engineStats), 'pass',
              reason: 'mechanism face (a) not-black: the t=1000ms frame must '
                  'be non-black — S2a/S10 pinned the time-point face '
                  '($notBlack)');
        }
        // (b) aspect fit.
        final afE = _parityAspectDims(srcW, srcH, eDims);
        final afS = shellOk
            ? _parityAspect(srcW, srcH, shellStats!)
            : 'n/a(shell-extract-fail)';
        final aspect = row('aspectFit', afE, afS);
        expect(afE, 'pass',
            reason: 'mechanism face (b) aspect fit — S1 pinned the fit face '
                '($aspect)');
        // (c) upright (portrait clip: red half on the right after transpose;
        // h264 clip: landscape dims preserved, content visual).
        final upE = clip.contains('portrait')
            ? _parityUprightPortrait(engineStats)
            : 'dims-visual';
        final upS = !shellOk
            ? 'covered-by-S6'
            : clip.contains('portrait')
                ? _parityUprightPortrait(shellStats!)
                : 'dims-visual';
        final upright = row('upright', upE, upS);
        if (clip.contains('portrait')) {
          expect(upE, 'pass',
              reason: 'mechanism face (c) upright — S6 pinned the w/h-swap '
                  'orientation ($upright)');
        }
        // (d) color-range endpoints — pinned on the lavfi range variants by
        // S7 (setrange limited/full); recorded here, covered-by-S7.
        row('colorRange', 'covered-by-S7',
            shellOk ? 'endpoints-recorded' : 'n/a(shell-extract-fail)');
        // (e) never-upscale / size tier.
        final nuE = _paritySizeTierDims(srcW, srcH, eDims, 320);
        final nuS = shellOk
            ? _paritySizeTier(srcW, srcH, shellStats!, 258)
            : 'n/a(shell-extract-fail)';
        final neverUpscale = row('neverUpscale', nuE, nuS);
        expect(nuE.startsWith('pass'), isTrue,
            reason: 'mechanism face (e) never-upscale / size tier '
                '($neverUpscale)');
        // (f) artifacts / sharpness — recorded-not-asserted (visual field,
        // user adjudication per the 裁决边界).
        row('artifacts', 'recorded-not-asserted(q85, ${engineJpeg.length}B)',
            shellOk
                ? 'recorded-not-asserted(256-tier png)'
                : 'fail($shellError)');
        // Evidence: THMB-PROBE {"schema":"thmb-parity-1",...} (emitted below;
        // key order is the contract — parity checklist order (a)-(f)).
        probe('thmb-parity-1', {
          'clip': clip,
          'src': '${srcW}x$srcH',
          'notBlack': shellOk ? _parityNotBlack(shellStats!) : 'shell-extract-fail',
          'aspectFit': shellOk ? _parityAspect(srcW, srcH, shellStats!) : 'shell-extract-fail',
          'upright': upS,
          'colorRange': 'covered-by-S7',
          'neverUpscale': shellOk ? _paritySizeTier(srcW, srcH, shellStats!, 258) : 'shell-extract-fail',
          'artifacts': 'recorded-not-asserted',
          'engineDims': eDims == null ? 'none' : '${eDims.$1}x${eDims.$2}',
          'shell': shellOk ? 'ok' : 'fail($shellError)',
          'verdict': 'recorded',
        });
      }

      recordClip('portrait-mjpg-avi', srcW1, srcH1, enginePortrait, capturePortrait);
      recordClip('h264-8bit', srcW2, srcH2, engineH264, captureH264);

      // Shell-pipeline sanity capture: the same handler against an IMAGE
      // (the engine portrait jpeg). The image thumbnailer face proves the
      // harness and the shell pipeline work on this machine — if the video
      // clips above record shell-extract-fail, the failure is isolated to
      // the video extractor (the fragility class the research documents as
      // the reason the downstream app moved off Shell extraction to direct
      // decode). Recorded-not-asserted; full six fields for the row.
      final (sanW, sanH) = _sofDims(enginePortrait) ?? (0, 0);
      final captureSanity = await _shellCapture(
        ps1,
        enginePortraitPath,
        enginePortraitPath,
        '${evidence.path}${Platform.pathSeparator}shell-sanity.png',
        '${evidence.path}${Platform.pathSeparator}montage-sanity.png',
      );
      recordClip('portrait-image-sanity', sanW, sanH, enginePortrait, captureSanity);

      File('${evidence.path}${Platform.pathSeparator}parity-fields.md')
          .writeAsStringSync('${md.join('\n')}\n');
      // Evidence: THMB-PROBE {"schema":"thmb-parity-1",...} (emitted below; key order is the contract)
      probe('thmb-parity-1', {
        'guard': '3-local-capture',
        'clips': 2,
        'evidence': 'evidence/parity-windows',
        'verdict': 'captured',
      });
    });
  });
}

/// Test-side observation wrapper for the THMB-05 concurrency smoke: counts
/// worker-round starts/ends synchronously so the in-flight peak is exact
/// without any polling (the S5 discipline).
final class _CountingWorker implements ThumbnailWorker {
  _CountingWorker(this._inner, this._onStart, this._onEnd);

  final MpvWorkerFetchAdapter _inner;
  final void Function() _onStart;
  final void Function() _onEnd;

  @override
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request) {
    _onStart();
    return _inner.fetch(request).whenComplete(_onEnd);
  }

  @override
  Future<(int?, MpvThumbnailFailure?)> probeDurationMs(String source) =>
      _inner.probeDurationMs(source);

  @override
  void invalidateProbeMemo(String source) => _inner.invalidateProbeMemo(source);

  @override
  Future<void> dispose() => _inner.dispose();
}

/// ---------------------------------------------------------------------------
/// S13 parity helpers (Windows-local evidence; the PowerShell/artifact
/// surface is strictly local-only — 不入库).
/// ---------------------------------------------------------------------------

/// Minimal JPEG SOF scan: (width, height) of the first SOF0/1/2 frame
/// header before SOS, or null when the stream carries none. Hand-written
/// byte walk — no image package (T-34-SC red line).
(int, int)? _sofDims(List<int> jpeg) {
  var i = 2; // past SOI
  while (i + 8 < jpeg.length) {
    if (jpeg[i] != 0xFF) return null;
    final marker = jpeg[i + 1];
    if (marker == 0xFF ||
        marker == 0x00 ||
        marker == 0x01 ||
        (marker >= 0xD0 && marker <= 0xD9)) {
      i += 2; // standalone markers carry no length
      continue;
    }
    if (i + 4 > jpeg.length) return null;
    final len = (jpeg[i + 2] << 8) | jpeg[i + 3];
    if (marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC) {
      if (i + 9 > jpeg.length) return null;
      final h = (jpeg[i + 5] << 8) | jpeg[i + 6];
      final w = (jpeg[i + 7] << 8) | jpeg[i + 8];
      return (w, h);
    }
    i += 2 + len;
  }
  return null;
}

/// Locates the gitignored route_samples media directory by walking up from
/// the test's working directory (robust to any invocation cwd).
Directory? _findRouteSamplesDir() {
  var dir = Directory.current;
  for (var i = 0; i < 5; i++) {
    final candidate = Directory(
      '${dir.path}${Platform.pathSeparator}'
      'example${Platform.pathSeparator}integration_test'
      '${Platform.pathSeparator}route_samples',
    );
    if (candidate.existsSync()) {
      return candidate;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      return null;
    }
    dir = parent;
  }
  return null;
}

/// Demux dims of a local media file (T0 probe pattern: FILE_LOADED is the
/// pre-decode discovery point).
Future<(int, int)> _probeDemuxDims(Mpv core, String path) async {
  final loaded = core.events
      .firstWhere((e) => e is FileLoadedEvent)
      .timeout(_timeout);
  await core.commandAsync(['loadfile', path, 'replace']).result;
  await loaded;
  final tracks =
      (core.tryGetProperty('track-list') as List<Object?>?) ?? const [];
  final video = tracks
      .whereType<Map<Object?, Object?>>()
      .where((m) => m['type'] == 'video')
      .toList();
  if (video.isEmpty) {
    return (0, 0);
  }
  final w = (video.first['demux-w'] as num?)?.round() ?? 0;
  final h = (video.first['demux-h'] as num?)?.round() ?? 0;
  return (w, h);
}

/// Builds a minimal MJPG AVI (RIFF 'AVI ' / hdrl / movi / idx1) from jpeg
/// frames — hand-written container bytes, local temp only. Index offsets are
/// relative to the 'movi' fourcc position (the MS AVI RIFF doc convention;
/// demuxers validate and fall back to sequential demuxing if an entry is
/// off). Odd-sized chunks are word-aligned with an excluded pad byte.
List<int> _mjpgAvi(List<List<int>> frames, int width, int height, int fps) {
  void u32(List<int> out, int v) => out.addAll(
      [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF]);
  void u16(List<int> out, int v) => out.addAll([v & 0xFF, (v >> 8) & 0xFF]);
  void cc(List<int> out, String s) {
    assert(s.length == 4, 'fourcc must be 4 ascii chars');
    out.addAll(s.codeUnits);
  }

  void chunk(List<int> out, String id, List<int> payload) {
    cc(out, id);
    u32(out, payload.length);
    out.addAll(payload);
    if (payload.length.isOdd) out.add(0x00); // word-align pad (excluded)
  }

  void listChunk(List<int> out, String type, List<int> body) {
    cc(out, 'LIST');
    u32(out, body.length + 4);
    cc(out, type);
    out.addAll(body);
  }

  final maxFrame = frames.map((f) => f.length).reduce((a, b) => a > b ? a : b);
  final avih = <int>[];
  u32(avih, 1000000 ~/ fps); // dwMicroSecPerFrame
  u32(avih, maxFrame * fps); // dwMaxBytesPerSec
  u32(avih, 0); // dwPaddingGranularity
  u32(avih, 0x10); // dwFlags: AVIF_HASINDEX
  u32(avih, frames.length); // dwTotalFrames
  u32(avih, 0); // dwInitialFrames
  u32(avih, 1); // dwStreams
  u32(avih, maxFrame); // dwSuggestedBufferSize
  u32(avih, width);
  u32(avih, height);
  for (var i = 0; i < 4; i++) {
    u32(avih, 0); // dwReserved[4]
  }

  final strh = <int>[];
  cc(strh, 'vids');
  cc(strh, 'MJPG');
  u32(strh, 0); // dwFlags
  u16(strh, 0); // wPriority
  u16(strh, 0); // wLanguage
  u32(strh, 0); // dwInitialFrames
  u32(strh, 1); // dwScale
  u32(strh, fps); // dwRate
  u32(strh, 0); // dwStart
  u32(strh, frames.length); // dwLength
  u32(strh, maxFrame); // dwSuggestedBufferSize
  u32(strh, 0xFFFFFFFF); // dwQuality
  u32(strh, 0); // dwSampleSize
  u16(strh, 0); // rcFrame.left
  u16(strh, 0); // rcFrame.top
  u16(strh, width); // rcFrame.right
  u16(strh, height); // rcFrame.bottom

  final strf = <int>[];
  u32(strf, 40); // biSize (BITMAPINFOHEADER)
  u32(strf, width); // biWidth
  u32(strf, height); // biHeight
  u16(strf, 1); // biPlanes
  u16(strf, 24); // biBitCount
  cc(strf, 'MJPG'); // biCompression
  u32(strf, width * height * 3); // biSizeImage
  u32(strf, 0); // biXPelsPerMeter
  u32(strf, 0); // biYPelsPerMeter
  u32(strf, 0); // biClrUsed
  u32(strf, 0); // biClrImportant

  final strl = <int>[];
  chunk(strl, 'strh', strh);
  chunk(strl, 'strf', strf);

  final hdrl = <int>[];
  chunk(hdrl, 'avih', avih);
  listChunk(hdrl, 'strl', strl);

  final movi = <int>[];
  final idx = <int>[];
  var rel = 4; // the first chunk's fourcc sits 4 bytes past 'movi'
  for (final f in frames) {
    idx.addAll('00dc'.codeUnits);
    u32(idx, 0x10); // AVIIF_KEYFRAME
    u32(idx, rel);
    u32(idx, f.length);
    rel += 8 + f.length + (f.length.isOdd ? 1 : 0);
    chunk(movi, '00dc', f);
  }

  final body = <int>[];
  cc(body, 'AVI ');
  listChunk(body, 'hdrl', hdrl);
  listChunk(body, 'movi', movi);
  chunk(body, 'idx1', idx);

  final riff = <int>[];
  cc(riff, 'RIFF');
  u32(riff, body.length);
  riff.addAll(body);
  return riff;
}

/// Writes the parity PowerShell capture script (local temp only — the
/// PowerShell surface is 零入库). Single-shot: engine stats are computed
/// first so the mechanism fields always have data; the shell extraction is
/// its own try block so an MJPG-AVI rejection becomes a clean shellOk=false
/// record instead of losing the engine evidence.
File _writeParityPs1(Directory dir) {
  final script = r'''
param(
  [string]$Media,
  [string]$OutPng,
  [string]$EngineJpg,
  [string]$Montage
)
$ErrorActionPreference = 'Stop'
function Get-ParityStats([System.Drawing.Bitmap]$bmp) {
  $w = $bmp.Width
  $h = $bmp.Height
  $sum = 0.0; $min = 255.0; $max = -1.0; $n = 0
  $lr = 0.0; $lg = 0.0; $lb = 0.0; $ln = 0
  $rr = 0.0; $rg = 0.0; $rb = 0.0; $rn = 0
  for ($y = 0; $y -lt $h; $y += 6) {
    for ($x = 0; $x -lt $w; $x += 6) {
      $c = $bmp.GetPixel($x, $y)
      $luma = 0.299 * $c.R + 0.587 * $c.G + 0.114 * $c.B
      $sum += $luma
      $n++
      if ($luma -lt $min) { $min = $luma }
      if ($luma -gt $max) { $max = $luma }
      if ($x -lt [int]($w / 2)) { $lr += $c.R; $lg += $c.G; $lb += $c.B; $ln++ }
      else { $rr += $c.R; $rg += $c.G; $rb += $c.B; $rn++ }
    }
  }
  if ($max -lt 0) { $max = 0 }
  if ($n -eq 0) { $n = 1 }
  if ($ln -eq 0) { $ln = 1 }
  if ($rn -eq 0) { $rn = 1 }
  return @{
    w = $w
    h = $h
    meanLuma = [math]::Round($sum / $n, 1)
    minLuma = [math]::Round($min, 0)
    maxLuma = [math]::Round($max, 0)
    leftMean = @([math]::Round($lr / $ln, 0), [math]::Round($lg / $ln, 0), [math]::Round($lb / $ln, 0))
    rightMean = @([math]::Round($rr / $rn, 0), [math]::Round($rg / $rn, 0), [math]::Round($rb / $rn, 0))
  }
}
$engineBmp = $null
$shellBmp = $null
try {
  Add-Type -AssemblyName System.Drawing
  $engineBmp = [System.Drawing.Image]::FromFile($EngineJpg)
  $engineStats = Get-ParityStats $engineBmp
  $shellStats = $null
  $shellError = ''
  try {
    # The extraction lives inside the C# helper: PowerShell's [ref] binding
    # to a COM-interface out parameter is unreliable (E_INVALIDARG faces),
    # while the pure C# marshaling of the same MS-documented pattern works.
    $interop = @'
using System;
using System.Runtime.InteropServices;
public static class ParityThumb {
  [StructLayout(LayoutKind.Sequential)]
  public struct SIZE { public int cx; public int cy; public SIZE(int x, int y) { cx = x; cy = y; } }
  [ComImport, Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  public interface IShellItemImageFactory {
    [PreserveSig] int GetImage(SIZE size, int flags, out IntPtr phbm);
  }
  [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
  private static extern int SHCreateItemFromParsingName(string pszPath, IntPtr pbc, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out IShellItemImageFactory ppv);
  public static IntPtr GetThumbnailHbitmap(string path, int cx, int cy, int flags) {
    Guid iid = new Guid("bcc18b79-ba16-442f-80c4-8a59c30c463b");
    IShellItemImageFactory factory;
    int hr = SHCreateItemFromParsingName(path, IntPtr.Zero, ref iid, out factory);
    if (hr != 0) Marshal.ThrowExceptionForHR(hr);
    IntPtr hbm;
    hr = factory.GetImage(new SIZE(cx, cy), flags, out hbm);
    if (hr != 0) Marshal.ThrowExceptionForHR(hr);
    Marshal.ReleaseComObject(factory);
    return hbm;
  }
  [DllImport("gdi32.dll")]
  public static extern bool DeleteObject(IntPtr hObject);
}
'@
    Add-Type -TypeDefinition $interop
    $hbm = [ParityThumb]::GetThumbnailHbitmap($Media, 256, 256, 8)
    $shellBmp = [System.Drawing.Image]::FromHbitmap($hbm)
    [ParityThumb]::DeleteObject($hbm) | Out-Null
    $hbm = [IntPtr]::Zero
    $shellBmp.Save($OutPng, [System.Drawing.Imaging.ImageFormat]::Png)
    $shellStats = Get-ParityStats $shellBmp
    if ($Montage -ne '') {
      $gap = 12
      $labelH = 24
      $w = $engineBmp.Width + $gap + $shellBmp.Width
      $h = [math]::Max($engineBmp.Height, $shellBmp.Height) + $labelH
      $canvas = New-Object System.Drawing.Bitmap -ArgumentList @($w, $h)
      $g = [System.Drawing.Graphics]::FromImage($canvas)
      $g.Clear([System.Drawing.Color]::White)
      $font = New-Object System.Drawing.Font -ArgumentList @('Arial', 10)
      $g.DrawString('engine (mpv_kit, bundled libjpeg q85)', $font, [System.Drawing.Brushes]::Black, 2, 2)
      $g.DrawString('shell (IShellItemImageFactory, 256 tier)', $font, [System.Drawing.Brushes]::Black, ($engineBmp.Width + $gap + 2), 2)
      $g.DrawImage($engineBmp, 0, $labelH, $engineBmp.Width, $engineBmp.Height)
      $g.DrawImage($shellBmp, ($engineBmp.Width + $gap), $labelH, $shellBmp.Width, $shellBmp.Height)
      $g.Dispose()
      $canvas.Save($Montage, [System.Drawing.Imaging.ImageFormat]::Png)
      $canvas.Dispose()
    }
  } catch {
    $shellError = "$_"
  }
  $row = @{ ok = $true; engine = $engineStats; shellOk = ($null -ne $shellStats); shell = $shellStats; error = $shellError }
  Write-Output ('PARITY-JSON ' + ($row | ConvertTo-Json -Compress -Depth 5))
} catch {
  Write-Output ('PARITY-JSON ' + (@{ ok = $false; engine = $null; shellOk = $false; shell = $null; error = "$_" } | ConvertTo-Json -Compress -Depth 5))
} finally {
  if ($null -ne $engineBmp) { $engineBmp.Dispose() }
  if ($null -ne $shellBmp) { $shellBmp.Dispose() }
}
''';
  final f = File('${dir.path}${Platform.pathSeparator}parity_shell.ps1');
  f.writeAsStringSync(script);
  return f;
}

/// One PowerShell capture call per clip — single shot, no retry (S5); any
/// failure is a recorded face, never a throw. Returns the parsed PARITY-JSON
/// row (engine stats always present; shellOk flags the shell half).
Future<Map<String, Object?>> _shellCapture(
  File ps1,
  String media,
  String engineJpgPath,
  String outPng,
  String montagePath,
) async {
  try {
    final res = await Process.run(
      'powershell.exe',
      [
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        ps1.path,
        media,
        outPng,
        engineJpgPath,
        montagePath,
      ],
      // Default (system) encodings: powershell.exe emits the console
      // codepage (GBK on this machine), not UTF-8 — an explicit utf8 decoder
      // throws mid-stream and would lose the whole capture row.
    ).timeout(_timeout);
    final out = '${res.stdout}';
    final match = RegExp(r'PARITY-JSON (.*)').firstMatch(out);
    if (match == null) {
      return {
        'ok': false,
        'engine': const <String, Object?>{},
        'shellOk': false,
        'shell': null,
        'error': 'no PARITY-JSON row (exit ${res.exitCode}): '
            '${res.stderr.toString().trim()}',
      };
    }
    return jsonDecode(match.group(1)!) as Map<String, Object?>;
  } on Object catch (e) {
    return {
      'ok': false,
      'engine': const <String, Object?>{},
      'shellOk': false,
      'shell': null,
      'error': 'powershell invocation failed: $e',
    };
  }
}

String _lumaOf(Map<String, Object?> stats) =>
    '${(stats['meanLuma'] as num?) ?? -1}';

String _parityNotBlack(Map<String, Object?> stats) {
  final luma = (stats['meanLuma'] as num?)?.toDouble() ?? -1.0;
  return luma > 10.0 ? 'pass' : 'fail';
}

String _parityAspectDims(int srcW, int srcH, (int, int)? dims) {
  if (dims == null) {
    return 'fail(no-sof)';
  }
  return _parityAspect(srcW, srcH,
      <String, Object?>{'w': dims.$1, 'h': dims.$2});
}

String _parityAspect(int srcW, int srcH, Map<String, Object?> stats) {
  final w = (stats['w'] as num?)?.toInt() ?? 0;
  final h = (stats['h'] as num?)?.toInt() ?? 0;
  if (w <= 0 || h <= 0 || srcW <= 0 || srcH <= 0) {
    return 'fail';
  }
  final src = srcW / srcH;
  final out = w / h;
  return ((out - src).abs() / src <= 0.02) ? 'pass' : 'fail';
}

/// The S6 orientation face re-measured on the encoded artifact: the red half
/// sits on the right after the transpose (engine stills are red-top/blue-
/// bottom pre-transpose).
String _parityUprightPortrait(Map<String, Object?> stats) {
  final left = stats['leftMean'] as List?;
  final right = stats['rightMean'] as List?;
  if (left == null || right == null || left.length < 3 || right.length < 3) {
    return 'fail';
  }
  double ch(List<Object?> l, int i) => (l[i] as num?)?.toDouble() ?? 0;
  final rightRedDominant = ch(right, 0) > ch(right, 2) + 30;
  final leftBlueDominant = ch(left, 2) > ch(left, 0) + 30;
  return (rightRedDominant && leftBlueDominant) ? 'pass' : 'fail';
}

String _paritySizeTierDims(int srcW, int srcH, (int, int)? dims, int cap) {
  if (dims == null) {
    return 'fail(no-sof)';
  }
  return _paritySizeTier(srcW, srcH,
      <String, Object?>{'w': dims.$1, 'h': dims.$2}, cap);
}

String _paritySizeTier(int srcW, int srcH, Map<String, Object?> stats, int cap) {
  final w = (stats['w'] as num?)?.toInt() ?? 0;
  final h = (stats['h'] as num?)?.toInt() ?? 0;
  if (w <= 0 || h <= 0) {
    return 'fail';
  }
  final longest = w > h ? w : h;
  if (longest > cap) {
    return 'fail(${w}x$h)';
  }
  final neverUpscaled = w <= srcW && h <= srcH;
  return neverUpscaled ? 'pass(${w}x$h)' : 'fail(upscaled-${w}x$h)';
}
