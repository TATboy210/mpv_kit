// RTX 4060 real 4K HEVC zero-copy hwdec + Anime4K shaders integration test
// (Phase 26, Plan 26-04, A4K-04).
//
// Sibling of hwdec_zero_copy_test.dart (never modifies it — its CI contract is
// frozen). Opens a real encoded 4K sample (default `hevc-10bit-2160p.mp4` from
// `integration_test/route_samples/` with `loop-file=inf`; never lavfi raw video)
// and verifies:
//   (1) Strict leg identity: `A4K_HWDEC_LEG` (`d3d11` | `vulkan`) must match
//       process env `MPV_KIT_VIDEO_API` (video_renderer.cc only reads process
//       env) and `controller.reason` must start with
//       `MPV_KIT_EXPECT_REASON_PREFIX` (default `d3d11 (gpu) on ` or
//       `vulkan (gpu-next) on `, preventing T-26-07 leg-mismatch false greens).
//   (2) Hard zero-copy requirement via `MPV_KIT_REQUIRE_HWDEC` (`d3d11va` or
//       `vulkan`): prints `HWDEC-REQUIRE {json}` (`ok` / `fail`) BEFORE other
//       assertions on both `first-frame` and `end` reports. Missing hardware or
//       non-zero-copy decode fails loudly — never skips.
//   (3) Explicit `gpu-shader-cache-dir` cold/hot hitch measurement for Anime4K
//       Mode A Fast (`Anime4kMode.a`, `Anime4kVariant.fast`):
//       - coldHitchMs: fresh empty `gpu-shader-cache-dir` first enable -> active
//         shader pass + `estimated-vf-fps > 0`
//       - hotHitchMs: warm cache `disable()` -> `enable()` same chain -> active
//         shader pass + `estimated-vf-fps > 0`
//   (4) 60-second steady-state measurement window with Mode A Fast active and
//       `loop-file=inf`: samples `estimated-vf-fps`, computes
//       `measuredAvgFrameMs` against `frameBudgetMsRef = 16` (60fps ref;
//       recorded with `frameBudgetExceeded` boolean, non-fatal), enforces VO
//       drop budget inside the window (`frameDrops <= 2`), and re-verifies
//       `classifyHwdec` == `zeroCopy` at window end so shaders never cause
//       fallback to copy-back or software decode.
//   (5) Emits one structured `HWDEC-RUN {json}` line (`schema: a4k-hwdec-run-1`).
//
// Printing is the structured report channel:
// ignore_for_file: avoid_print
library;

import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'hwdec_probe.dart';

const _sampleAssetDir = 'integration_test/route_samples/';
const _defaultSample = 'hevc-10bit-2160p.mp4';
const _samplesDefine = String.fromEnvironment('MPV_KIT_HWDEC_SAMPLES');
const _requireDefine = String.fromEnvironment(requireHwdecVariable);

const _readyTimeout = Duration(seconds: 30);
const _switchTimeout = Duration(seconds: 30);
const _defaultWindowSeconds = 60;
const _frameBudgetMsRef = 16;
const _maxWindowVoDrops = 2;

String _sampleName() {
  final raw = _samplesDefine.isNotEmpty
      ? _samplesDefine
      : (Platform.environment['MPV_KIT_HWDEC_SAMPLES'] ?? _defaultSample);
  final first = raw
      .split(',')
      .map((s) => s.trim())
      .firstWhere((s) => s.isNotEmpty, orElse: () => _defaultSample);
  return first;
}

String? _requiredHwdec() {
  if (_requireDefine.isNotEmpty) return _requireDefine;
  final env = Platform.environment[requireHwdecVariable];
  return (env == null || env.trim().isEmpty) ? null : env.trim();
}

int _windowSeconds() {
  final raw = Platform.environment['A4K_HWDEC_WINDOW_SEC'];
  if (raw != null && raw.trim().isNotEmpty) {
    final sec = int.tryParse(raw.trim());
    if (sec != null && sec > 0) return sec;
  }
  return _defaultWindowSeconds;
}

String _expectedReasonPrefixFor(String leg) {
  final override = Platform.environment['MPV_KIT_EXPECT_REASON_PREFIX'];
  if (override != null && override.isNotEmpty) return override;
  return switch (leg) {
    'd3d11' => 'd3d11 (gpu) on ',
    'vulkan' => 'vulkan (gpu-next) on ',
    _ => '$leg ',
  };
}

int? _intProperty(Player player, String name) {
  final v = player.mpv.tryGetProperty(name);
  return v is int ? v : null;
}

double _round2(double v) => double.parse(v.toStringAsFixed(2));

Future<void> _nextFrame() => Future.any<void>([
  WidgetsBinding.instance.endOfFrame,
  Future<void>.delayed(const Duration(milliseconds: 100)),
]);

int _countAnime4kVoPasses(Player player) {
  final raw = player.mpv.tryGetProperty('vo-passes');
  if (raw is! Map<Object?, Object?>) return 0;
  var count = 0;
  for (final group in raw.values) {
    if (group is! List<Object?>) continue;
    for (final entry in group) {
      if (entry is Map<Object?, Object?>) {
        final desc = entry['desc'];
        if (desc is String && desc.contains('Anime4K-')) {
          count++;
        }
      }
    }
  }
  return count;
}

Future<String> _stageSample(String name, Directory tempDir) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final assets = manifest.listAssets().toSet();
  final key = '$_sampleAssetDir$name';
  if (!assets.contains(key)) {
    fail(
      'sample asset $key is missing from example bundle '
      '(never skip hwdec zero-copy tests)',
    );
  }
  final bytes = await rootBundle.load(key);
  final file = File('${tempDir.path}/$name')
    ..writeAsBytesSync(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
  return file.path.replaceAll(r'\', '/');
}

Future<int> _openAndWaitForFrame(Player player, String path) async {
  final watch = Stopwatch()..start();
  await player.open(path);
  final deadline = DateTime.now().add(_readyTimeout);
  while (DateTime.now().isBefore(deadline)) {
    await _nextFrame();
    await Future<void>.delayed(const Duration(milliseconds: 25));
    final params = player.videoParams.value;
    final fps = player.mpv.tryGetProperty('estimated-vf-fps');
    if ((params?.width ?? 0) > 0 &&
        (params?.height ?? 0) > 0 &&
        fps is num &&
        fps > 0) {
      return watch.elapsedMilliseconds;
    }
  }
  fail('$path: no decoded and rendered frame within $_readyTimeout');
}

Future<void> _waitForShadersActiveAndFlowing(
  Player player,
  String phaseLabel,
) async {
  final deadline = DateTime.now().add(_switchTimeout);
  while (DateTime.now().isBefore(deadline)) {
    await _nextFrame();
    final passes = _countAnime4kVoPasses(player);
    final fps = player.mpv.tryGetProperty('estimated-vf-fps');
    if (passes > 0 && fps is num && fps > 0) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail(
    '$phaseLabel: Anime4K passes did not become active with live fps within '
    '$_switchTimeout (voPasses=${_countAnime4kVoPasses(player)}, '
    'fps=${player.mpv.tryGetProperty('estimated-vf-fps')})',
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  final leg = (Platform.environment['A4K_HWDEC_LEG'] ?? '')
      .trim()
      .toLowerCase();

  testWidgets('anime4k hwdec zero-copy + Mode A Fast: $leg', (tester) async {
    final texture = ValueNotifier<int?>(null);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder<int?>(
            valueListenable: texture,
            builder: (context, id, child) => SizedBox(
              width: 1280,
              height: 720,
              child: id == null ? null : Texture(textureId: id),
            ),
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      // (1) Strict process-env leg validation before creating Player/Controller
      // (video_renderer.cc reads MPV_KIT_VIDEO_API from process env only).
      expect(
        leg == 'd3d11' || leg == 'vulkan',
        isTrue,
        reason: 'A4K_HWDEC_LEG must be "d3d11" or "vulkan" (got "$leg")',
      );
      final envApi = (Platform.environment['MPV_KIT_VIDEO_API'] ?? '')
          .trim()
          .toLowerCase();
      expect(
        envApi,
        leg,
        reason:
            'MPV_KIT_VIDEO_API ("$envApi") must be explicitly set and match '
            'A4K_HWDEC_LEG ("$leg") — prevents T-26-07 leg-mismatch false green',
      );

      final requiredHwdec = _requiredHwdec();
      final reqErr = hwdecRequirementError(requiredHwdec);
      if (reqErr != null) {
        fail(reqErr);
      }

      final expectedPrefix = _expectedReasonPrefixFor(leg);
      final sample = _sampleName();
      final windowSec = _windowSeconds();
      final tempDir = Directory.systemTemp.createTempSync('a4k_hwdec_${leg}_');
      final explicitCacheDir = Directory('${tempDir.path}/shader-cache')
        ..createSync(recursive: true);
      final explicitCacheDirPath = explicitCacheDir.path.replaceAll(r'\', '/');

      final samplePath = await _stageSample(sample, tempDir);
      final videoEvents = <MpvVideoEventKind>[];

      // Use Player default hwdec list (never 'hwdec': 'no') + loop-file=inf so
      // the short 4K HEVC sample continuously drives the 60s steady-state window.
      // Explicit fresh empty gpu-shader-cache-dir ensures coldHitchMs compiles
      // genuinely cold without touching the user's global cache.
      final player = Player(
        options: {
          'vo': 'libmpv',
          'keep-open': 'yes',
          'loop-file': 'inf',
          'idle': 'yes',
          'terminal': 'no',
          'ao': 'null',
          'gpu-shader-cache-dir': explicitCacheDirPath,
        },
      );

      final requestedRenderer =
          MpvVideoRenderer.tryParse(
            Platform.environment['MPV_KIT_VIDEO_RENDERER'],
          ) ??
          MpvVideoRenderer.auto;
      final controller = await MpvVideoController.create(
        player,
        renderer: requestedRenderer,
      );
      final eventSub = controller.events.listen(
        (e) => videoEvents.add(e.kind),
        onError: (Object _) {},
      );

      final requireFailures = <String>[];

      try {
        // Assert controller identity FIRST before opening media (T-26-07).
        expect(
          controller.backend,
          MpvVideoBackend.vulkan,
          reason:
              '[$leg] expected GPU zero-copy backend (MpvVideoBackend.vulkan '
              'per ADR 0004), got ${controller.backend}',
        );
        expect(
          controller.reason,
          startsWith(expectedPrefix),
          reason:
              '[$leg] controller.reason prefix mismatch: expected '
              '"$expectedPrefix", got "${controller.reason}"',
        );

        final cacheDirProp = player.mpv.tryGetProperty('gpu-shader-cache-dir');
        expect(
          cacheDirProp,
          isA<String>(),
          reason: '[$leg] gpu-shader-cache-dir must be readable string',
        );
        expect(
          (cacheDirProp as String).isNotEmpty,
          isTrue,
          reason: '[$leg] gpu-shader-cache-dir must be non-empty',
        );

        final requestedHwdecList = hwdecOptionText(
          player.mpv.tryGetProperty('hwdec'),
        );

        // (2) Open real encoded 4K HEVC sample and verify zero-copy at first frame.
        texture.value = controller.textureId;
        await controller.setSize(1280, 720);
        final firstFrameMs = await _openAndWaitForFrame(player, samplePath);

        final firstReport = await awaitHwdecReport(
          player.mpv.tryGetProperty,
          test: 'anime4k_hwdec',
          sample: sample,
          at: 'first-frame',
          reason: controller.reason,
          requested: requestedHwdecList,
        );
        print(firstReport.line);

        if (requiredHwdec != null && requiredHwdec.isNotEmpty) {
          final failure = checkHwdecRequirement(requiredHwdec, firstReport);
          print(hwdecRequireLine(requiredHwdec, firstReport, failure));
          if (failure != null) {
            requireFailures.add(failure);
            expect(requireFailures, isEmpty, reason: requireFailures.join('\n'));
          }
        }

        // (3) Cold & hot hitch measurements with Mode A Fast on explicit cache dir.
        final facade = Anime4k(player, controller);

        // Cold hitch: explicitCacheDir is empty -> first enable compiles cold.
        final coldWatch = Stopwatch()..start();
        final coldStatus = await facade.enable(
          Anime4kMode.a,
          variant: Anime4kVariant.fast,
        );
        expect(
          coldStatus.supported && coldStatus.isActive,
          isTrue,
          reason: '[$leg] cold Mode A Fast enable failed: $coldStatus',
        );
        await _waitForShadersActiveAndFlowing(player, '$leg/cold');
        coldWatch.stop();
        final coldHitchMs = coldWatch.elapsedMilliseconds;

        // Let a few shaded frames render so compiled shaders flush to disk.
        for (var i = 0; i < 6; i++) {
          await _nextFrame();
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }

        // Hot hitch: warm cache disable() -> enable() same Mode A Fast chain.
        final offStatus = await facade.disable();
        expect(
          offStatus.supported && !offStatus.isActive,
          isTrue,
          reason: '[$leg] disable before hot hitch failed: $offStatus',
        );
        for (var i = 0; i < 3; i++) {
          await _nextFrame();
          await Future<void>.delayed(const Duration(milliseconds: 30));
        }

        final hotWatch = Stopwatch()..start();
        final hotStatus = await facade.enable(
          Anime4kMode.a,
          variant: Anime4kVariant.fast,
        );
        expect(
          hotStatus.supported && hotStatus.isActive,
          isTrue,
          reason: '[$leg] hot Mode A Fast enable failed: $hotStatus',
        );
        await _waitForShadersActiveAndFlowing(player, '$leg/hot');
        hotWatch.stop();
        final hotHitchMs = hotWatch.elapsedMilliseconds;

        // Allow 1 second settle after switch before starting 60s steady window.
        for (var i = 0; i < 10; i++) {
          await _nextFrame();
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }

        // (4) 60-second steady-state measurement window with Mode A Fast active.
        // `loop-file=inf` resets mpv's per-playback drop counters to 0 on each
        // loop restart, so accumulate non-negative deltas monotonically across
        // polls to prevent loop resets from masking drops or yielding negatives.
        var prevDrops = _intProperty(player, 'frame-drop-count') ?? 0;
        var prevDecoderDrops =
            _intProperty(player, 'decoder-frame-drop-count') ?? 0;
        var prevVoDelayed =
            _intProperty(player, 'vo-delayed-frame-count') ?? 0;
        var windowFrameDrops = 0;
        var windowDecoderDrops = 0;
        var windowVoDelayed = 0;

        void sampleCounters() {
          final curDrops = _intProperty(player, 'frame-drop-count');
          if (curDrops != null) {
            windowFrameDrops +=
                curDrops >= prevDrops ? (curDrops - prevDrops) : curDrops;
            prevDrops = curDrops;
          }
          final curDec = _intProperty(player, 'decoder-frame-drop-count');
          if (curDec != null) {
            windowDecoderDrops += curDec >= prevDecoderDrops
                ? (curDec - prevDecoderDrops)
                : curDec;
            prevDecoderDrops = curDec;
          }
          final curDel = _intProperty(player, 'vo-delayed-frame-count');
          if (curDel != null) {
            windowVoDelayed +=
                curDel >= prevVoDelayed ? (curDel - prevVoDelayed) : curDel;
            prevVoDelayed = curDel;
          }
        }

        final fpsSamples = <double>[];
        final windowWatch = Stopwatch()..start();
        final windowEnd = DateTime.now().add(Duration(seconds: windowSec));
        var nextSampleAt = DateTime.now();

        while (DateTime.now().isBefore(windowEnd)) {
          await _nextFrame();
          sampleCounters();
          final now = DateTime.now();
          if (!now.isBefore(nextSampleAt)) {
            final fpsRaw = player.mpv.tryGetProperty('estimated-vf-fps');
            if (fpsRaw is num && fpsRaw > 0) {
              fpsSamples.add(fpsRaw.toDouble());
            }
            nextSampleAt = now.add(const Duration(seconds: 1));
          }
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        windowWatch.stop();
        sampleCounters();
        final dropsEnd = _intProperty(player, 'frame-drop-count') ?? 0;

        // Re-verify zero-copy hwdec at the end of the 60s shader window.
        final endReport = await awaitHwdecReport(
          player.mpv.tryGetProperty,
          test: 'anime4k_hwdec',
          sample: sample,
          at: 'end',
          reason: controller.reason,
          requested: requestedHwdecList,
        );
        print(endReport.line);

        if (requiredHwdec != null && requiredHwdec.isNotEmpty) {
          final failure = checkHwdecRequirement(requiredHwdec, endReport);
          print(hwdecRequireLine(requiredHwdec, endReport, failure));
          if (failure != null) requireFailures.add(failure);
        }

        // Disable shaders cleanly after window measurement.
        final finalOff = await facade.disable();
        expect(
          finalOff.supported && !finalOff.isActive,
          isTrue,
          reason: '[$leg] final disable failed: $finalOff',
        );

        final avgFps = fpsSamples.isEmpty
            ? 0.0
            : fpsSamples.reduce((a, b) => a + b) / fpsSamples.length;
        final measuredAvgFrameMs = avgFps > 0 ? _round2(1000.0 / avgFps) : 0.0;
        final frameBudgetExceeded = measuredAvgFrameMs > _frameBudgetMsRef;

        final cacheFiles = explicitCacheDir.existsSync()
            ? explicitCacheDir
                  .listSync(recursive: true)
                  .whereType<File>()
                  .length
            : 0;
        final renderErrors = videoEvents
            .where((k) => k == MpvVideoEventKind.renderError)
            .length;
        final deviceLost = videoEvents
            .where((k) => k == MpvVideoEventKind.deviceLost)
            .length;

        final runJson = <String, Object?>{
          'schema': 'a4k-hwdec-run-1',
          'leg': leg,
          'api': endReport.api,
          'reason': controller.reason,
          'hwdecCurrent': endReport.hwdecCurrent,
          'hwdecOutcome': endReport.outcome.wire,
          'sample': sample,
          'mode': Anime4kMode.a.name,
          'variant': Anime4kVariant.fast.name,
          'firstFrameMs': firstFrameMs,
          'windowSeconds': _round2(windowWatch.elapsedMilliseconds / 1000.0),
          'fpsSamples': fpsSamples.length,
          'avgFps': _round2(avgFps),
          'frameBudgetMsRef': _frameBudgetMsRef,
          'measuredAvgFrameMs': measuredAvgFrameMs,
          'frameBudgetExceeded': frameBudgetExceeded,
          'frameDrops': windowFrameDrops,
          'totalFrameDrops': dropsEnd,
          'decoderDrops': windowDecoderDrops,
          'voDelayed': windowVoDelayed,
          'coldHitchMs': coldHitchMs,
          'hotHitchMs': hotHitchMs,
          'cacheDir': cacheDirProp,
          'cacheFiles': cacheFiles,
          'renderErrors': renderErrors,
          'deviceLost': deviceLost,
        };
        final runLine = 'HWDEC-RUN ${jsonEncode(runJson)}';
        print(runLine);

        // Enforce hard requirement failures first (VER-03 / A4K-04).
        expect(
          requireFailures,
          isEmpty,
          reason: requireFailures.join('\n'),
        );
        expect(
          firstReport.outcome,
          HwdecOutcome.zeroCopy,
          reason: '[$leg] first-frame must be zero-copy: ${firstReport.line}',
        );
        expect(
          endReport.outcome,
          HwdecOutcome.zeroCopy,
          reason: '[$leg] window-end must remain zero-copy: ${endReport.line}',
        );
        expect(
          fpsSamples,
          isNotEmpty,
          reason: '[$leg] no positive fps samples captured: $runLine',
        );
        expect(
          measuredAvgFrameMs,
          greaterThan(0),
          reason: '[$leg] measuredAvgFrameMs must be > 0: $runLine',
        );
        expect(
          coldHitchMs,
          greaterThanOrEqualTo(0),
          reason: '[$leg] coldHitchMs must be non-negative: $runLine',
        );
        expect(
          hotHitchMs,
          greaterThanOrEqualTo(0),
          reason: '[$leg] hotHitchMs must be non-negative: $runLine',
        );
        expect(
          windowFrameDrops,
          lessThanOrEqualTo(_maxWindowVoDrops),
          reason:
              '[$leg] 60s window VO frame drops ($windowFrameDrops) exceeded '
              'budget (<= $_maxWindowVoDrops): $runLine',
        );
        expect(renderErrors, 0, reason: '[$leg] renderErrors > 0: $runLine');
        expect(deviceLost, 0, reason: '[$leg] deviceLost > 0: $runLine');
      } finally {
        texture.value = null;
        await _nextFrame();
        await eventSub.cancel();
        await controller.dispose();
        await player.dispose();
        try {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        } on Object {
          // Best-effort temp cleanup on Windows file handles.
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
