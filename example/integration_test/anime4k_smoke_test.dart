// Single-backend Anime4K tracer smoke test (Phase 26, Plan 26-01, A4K-01).
//
// Proves the full chain on Windows Vulkan gpu-next:
//   vendored Flutter assets -> rootBundle -> copy-to-cache (per-file sha256)
//   -> node-array glsl-shaders write -> mpv shader load & live rendering
//   -> disable clear -> persistent gpu-shader-cache-dir populated.
//
// Run locally on Windows with RTX 4060:
//   cd example && flutter test integration_test/anime4k_smoke_test.dart -d windows
//
// Printing is the structured report channel:
// ignore_for_file: avoid_print, implementation_imports
library;

import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';
import 'package:mpv_kit_video/src/anime4k/shader_store.dart';

/// Upstream Mode A (Fast) 6-file chain (GLSL_Instructions.md @ v4.0.1).
const _modeAFast = <String>[
  'Anime4K_Clamp_Highlights.glsl',
  'Anime4K_Restore_CNN_M.glsl',
  'Anime4K_Upscale_CNN_x2_M.glsl',
  'Anime4K_AutoDownscalePre_x2.glsl',
  'Anime4K_AutoDownscalePre_x4.glsl',
  'Anime4K_Upscale_CNN_x2_S.glsl',
];

const _flowTimeout = Duration(seconds: 30);
const _shaderLoadTimeout = Duration(seconds: 15);
const _cacheWriteTimeout = Duration(seconds: 10);

String get _expectedReasonPrefix =>
    Platform.environment['MPV_KIT_EXPECT_REASON_PREFIX'] ??
    'vulkan (gpu-next) on ';

Future<void> _nextFrame() => Future.any<void>([
  WidgetsBinding.instance.endOfFrame,
  Future<void>.delayed(const Duration(milliseconds: 100)),
]);

bool _isShaderLog(LogMessageEvent e) {
  final text = e.text;
  final trimmed = text.trimLeft();
  // Skip libplacebo's numbered GLSL source dumps (`[  2] ...`).
  if (trimmed.startsWith('[')) return false;
  final lower = '${e.prefix} $text'.toLowerCase();
  return lower.contains('registering hook pass') ||
      lower.contains('loaded user shader') ||
      lower.contains('glsl-shaders') ||
      lower.contains('anime4k') ||
      ((e.level.toLowerCase() == 'error' || e.level.toLowerCase() == 'fatal') &&
          (lower.contains('glsl') ||
              lower.contains('shader') ||
              lower.contains('hook')));
}

bool _isAnime4kHookPassLog(LogMessageEvent e) {
  final lvl = e.level.toLowerCase();
  if (lvl == 'error' || lvl == 'fatal') return false;
  return e.text.contains('Registering hook pass: Anime4K-');
}

bool _isUserShaderLoadedLog(LogMessageEvent e) {
  final lvl = e.level.toLowerCase();
  if (lvl == 'error' || lvl == 'fatal') return false;
  return e.text.contains('Loaded user shader:');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    'anime4k tracer smoke: asset -> cache -> mpv load -> render -> disable',
    (tester) async {
      final texture = ValueNotifier<int?>(null);

      // Pump widget tree before runAsync so Flutter composes the external
      // texture reliably (same contract as d3d11_backend_test.dart).
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: ValueListenableBuilder<int?>(
              valueListenable: texture,
              builder: (context, id, child) => SizedBox(
                width: 640,
                height: 360,
                child: id == null ? null : Texture(textureId: id),
              ),
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        final videoEvents = <MpvVideoEventKind>[];
        final activationLogs = <LogMessageEvent>[];
        var recordingActivation = false;

        final player = Player(
          options: const {
            'vo': 'libmpv',
            'hwdec': 'no',
            'keep-open': 'yes',
            'idle': 'yes',
            'terminal': 'no',
            'ao': 'null',
          },
        );
        player.setLogLevel('debug');
        final logSub = player.logs.listen((e) {
          if (recordingActivation && _isShaderLog(e)) {
            activationLogs.add(e);
          }
        });

        final controller = await MpvVideoController.create(player);
        final eventSub = controller.events.listen(
          (e) => videoEvents.add(e.kind),
          onError: (Object _) {},
        );

        try {
          // (1) Identity first: must be Windows Vulkan gpu-next (or override).
          expect(
            controller.backend,
            MpvVideoBackend.vulkan,
            reason: 'tracer smoke requires a GPU zero-copy backend',
          );
          expect(
            controller.reason,
            startsWith(_expectedReasonPrefix),
            reason:
                'expected reason prefix "$_expectedReasonPrefix", '
                'got "${controller.reason}"',
          );

          // (2) Copy Mode A (Fast) assets into per-user cache with sha256 check.
          final store = Anime4kShaderStore();
          final cacheDir = store.resolveCacheDir();
          expect(
            cacheDir,
            isNotNull,
            reason: 'per-user Anime4K cache directory must resolve',
          );
          final shaderPaths = await store.ensureAll(_modeAFast);
          expect(shaderPaths, hasLength(_modeAFast.length));
          for (final p in shaderPaths) {
            expect(p, isNot(contains(r'\')), reason: 'forward-slash path only');
            expect(File(p).existsSync(), isTrue, reason: 'missing cached $p');
          }
          expect(
            await store.verifyCached(cacheDir!, assetNames: _modeAFast),
            isTrue,
            reason: 'cached Mode A (Fast) files must pass sha256 verification',
          );

          // (3) Phase 24 handoff: gpu-shader-cache-dir must be non-empty.
          final shaderCacheDirRaw = player.mpv.tryGetProperty(
            'gpu-shader-cache-dir',
          );
          expect(
            shaderCacheDirRaw,
            isA<String>(),
            reason: 'gpu-shader-cache-dir must be configured at create time',
          );
          final shaderCacheDir = shaderCacheDirRaw as String;
          expect(
            shaderCacheDir.isNotEmpty,
            isTrue,
            reason: 'gpu-shader-cache-dir must not be empty',
          );

          // (4) Open synthetic lavfi stream and verify frames flow.
          await player.open(
            'av://lavfi:testsrc2=size=640x360:rate=60:duration=60[out0]',
          );
          texture.value = controller.textureId;
          // Render at 1280x720 (2x) so conditional upscale hooks fire as well.
          await controller.setSize(1280, 720);

          final flowDeadline = DateTime.now().add(_flowTimeout);
          while (DateTime.now().isBefore(flowDeadline) &&
              player.mpv.tryGetProperty('estimated-vf-fps') == null) {
            await Future<void>.delayed(const Duration(milliseconds: 200));
            await _nextFrame();
          }
          final fpsBefore = player.mpv.tryGetProperty('estimated-vf-fps');
          expect(
            fpsBefore,
            isA<num>(),
            reason: 'VO must produce frames before enabling Anime4K shaders',
          );
          expect(
            (fpsBefore as num) > 0,
            isTrue,
            reason: 'estimated-vf-fps before shaders must be > 0 ($fpsBefore)',
          );

          // (5) Enable full chain via node-array setProperty (never string).
          recordingActivation = true;
          player.mpv.setProperty('glsl-shaders', shaderPaths);

          final readBackRaw = player.mpv.getProperty('glsl-shaders');
          expect(
            readBackRaw,
            isA<List<Object?>>(),
            reason: 'glsl-shaders read-back must be a node array',
          );
          final readBack = (readBackRaw as List<Object?>).cast<String>();
          expect(
            readBack,
            shaderPaths,
            reason: 'glsl-shaders read-back must match the 6 paths verbatim',
          );

          // (6) Wait for all 6 Anime4K user shaders to load and verify rendering continues.
          final loadDeadline = DateTime.now().add(_shaderLoadTimeout);
          while (DateTime.now().isBefore(loadDeadline) &&
              (activationLogs.where(_isUserShaderLoadedLog).length <
                      _modeAFast.length ||
                  !activationLogs.any(_isAnime4kHookPassLog))) {
            await Future<void>.delayed(const Duration(milliseconds: 200));
            await _nextFrame();
          }
          // Let several shaded frames render after load confirmation.
          for (var i = 0; i < 10; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            await _nextFrame();
          }

          final fpsWithShaders = player.mpv.tryGetProperty('estimated-vf-fps');
          expect(
            fpsWithShaders,
            isA<num>(),
            reason: 'estimated-vf-fps must remain readable with shaders active',
          );
          expect(
            (fpsWithShaders as num) > 0,
            isTrue,
            reason:
                'estimated-vf-fps must stay > 0 with shaders active '
                '($fpsWithShaders)',
          );

          final errorLogs = activationLogs
              .where(
                (e) =>
                    e.level.toLowerCase() == 'error' ||
                    e.level.toLowerCase() == 'fatal',
              )
              .toList();
          expect(
            errorLogs,
            isEmpty,
            reason:
                'unexpected shader errors: '
                '${errorLogs.map((e) => '[${e.prefix}][${e.level}] ${e.text.trim()}').join(' | ')}',
          );

          final hookPassLogs = activationLogs
              .where(_isAnime4kHookPassLog)
              .toList();
          final loadedShaderLogs = activationLogs
              .where(_isUserShaderLoadedLog)
              .toList();
          expect(
            hookPassLogs,
            isNotEmpty,
            reason:
                'must observe Anime4K hook pass registration logs during activation',
          );
          expect(
            loadedShaderLogs.length,
            greaterThanOrEqualTo(_modeAFast.length),
            reason:
                'expected at least ${_modeAFast.length} "Loaded user shader:" '
                'log lines, got ${loadedShaderLogs.length}',
          );

          // Print exact captured shader log lines for SUMMARY archival (26-04 input).
          for (final entry in activationLogs) {
            print(
              'A4K-LOG [${entry.prefix}][${entry.level}] ${entry.text.trim()}',
            );
          }

          // (7) Disable via empty node-array and confirm read-back is empty.
          recordingActivation = false;
          player.mpv.setProperty('glsl-shaders', const <String>[]);
          final afterDisableRaw = player.mpv.getProperty('glsl-shaders');
          expect(
            afterDisableRaw,
            isA<List<Object?>>(),
            reason: 'glsl-shaders read-back after disable must be a list',
          );
          expect(
            (afterDisableRaw as List<Object?>),
            isEmpty,
            reason: 'glsl-shaders must be empty after disable',
          );

          // (8) Verify gpu-shader-cache-dir populated after shader compilation.
          final cacheDirectory = Directory(shaderCacheDir);
          var cacheFiles = <File>[];
          final cacheDeadline = DateTime.now().add(_cacheWriteTimeout);
          while (DateTime.now().isBefore(cacheDeadline)) {
            if (cacheDirectory.existsSync()) {
              cacheFiles = cacheDirectory
                  .listSync(recursive: true)
                  .whereType<File>()
                  .toList();
              if (cacheFiles.isNotEmpty) break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 250));
          }
          expect(
            cacheFiles,
            isNotEmpty,
            reason:
                'gpu-shader-cache-dir ($shaderCacheDir) must contain entries '
                'after Vulkan shader compilation',
          );

          expect(
            videoEvents.where(
              (k) =>
                  k == MpvVideoEventKind.renderError ||
                  k == MpvVideoEventKind.deviceLost ||
                  k == MpvVideoEventKind.gpuTimeout,
            ),
            isEmpty,
            reason: 'unexpected video error events: $videoEvents',
          );

          print(
            'A4K-SMOKE ${jsonEncode({
              'backend': controller.backend.name,
              'reason': controller.reason,
              'assetCacheDir': cacheDir,
              'shaderCount': shaderPaths.length,
              'fpsBefore': fpsBefore,
              'fpsWithShaders': fpsWithShaders,
              'shaderLogCount': activationLogs.length,
              'gpuShaderCacheDir': shaderCacheDir,
              'gpuShaderCacheFiles': cacheFiles.length,
              'gpuShaderCacheSample': cacheFiles.take(5).map((f) => f.path.replaceAll(r'\', '/')).toList(),
            })}',
          );
        } finally {
          await logSub.cancel();
          await eventSub.cancel();
          await controller.dispose();
          await player.dispose();
        }
      });
    },
  );
}
