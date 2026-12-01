// Multi-backend Anime4K v4.0.1 matrix integration test (Phase 26, Plan 26-04, A4K-04).
//
// Selects the render leg exclusively from the environment triplet:
//   MPV_KIT_VIDEO_API           (default: vulkan; also d3d11 / opengl / software)
//   MPV_KIT_VIDEO_RENDERER      (optional: gpu-next / gpu / software / auto)
//   MPV_KIT_EXPECT_REASON_PREFIX (optional; defaults to '<api> (<renderer>) on '
//                                 or 'software (' for the software gate leg)
//
// GPU legs verify:
//   (1) controller.reason starts with the expected leg prefix (T-26-07 guard);
//   (2) all 12 official (Anime4kMode, Anime4kVariant) chains via Anime4k facade:
//       - facade.enable() returns supported + active,
//       - player.mpv.tryGetProperty('glsl-shaders') matches the exact ordered
//         chain verbatim (zero tolerance for partial chains),
//       - mpv/libplacebo shader-load logs appear with zero shader errors,
//       - rendering stays alive (estimated-vf-fps > 0; functional gate only,
//         never a performance threshold on CPU rasterizers),
//       - facade.disable() clears glsl-shaders back to [];
//   (3) gpu-shader-cache-dir is non-empty and populated on disk after compile
//       (Phase 24 behavior-assertion handoff);
//   (4) one structured `A4K-MATRIX {json}` line per chain.
//
// Software leg (`MPV_KIT_VIDEO_API=software`) verifies:
//   - controller.backend == MpvVideoBackend.software & reason prefix matches,
//   - Anime4k.enable/disable/status return typed unsupported naming software,
//   - glsl-shaders is never written (remains empty).
//
// Printing is the structured report channel:
// ignore_for_file: avoid_print
library;

import 'dart:convert';
import 'dart:io' show Directory, File, Platform;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

const _gpuFlowTimeout = Duration(seconds: 30);
const _cpuFlowTimeout = Duration(seconds: 90);
const _gpuChainTimeout = Duration(seconds: 30);
const _cpuChainTimeout = Duration(seconds: 120);
const _gpuCacheWriteTimeout = Duration(seconds: 10);
const _cpuCacheWriteTimeout = Duration(seconds: 30);

String get _envApi =>
    (Platform.environment['MPV_KIT_VIDEO_API'] ?? '').trim().toLowerCase();

String get _envRenderer =>
    (Platform.environment['MPV_KIT_VIDEO_RENDERER'] ?? '').trim().toLowerCase();

bool get _isSoftwareLeg => _envApi == 'software';

String get _effectiveApi => _envApi.isEmpty ? 'vulkan' : _envApi;

String get _effectiveRenderer {
  if (_isSoftwareLeg) return 'sw';
  if (_envRenderer.isNotEmpty) return _envRenderer;
  return switch (_effectiveApi) {
    'opengl' => 'gpu',
    _ => 'gpu-next',
  };
}

String get _legName =>
    _isSoftwareLeg ? 'software' : '$_effectiveApi/$_effectiveRenderer';

String get _expectedReasonPrefix {
  final override = Platform.environment['MPV_KIT_EXPECT_REASON_PREFIX'];
  if (override != null && override.isNotEmpty) return override;
  if (_isSoftwareLeg) return 'software (';
  return '$_effectiveApi ($_effectiveRenderer) on ';
}

Duration _chainTimeoutFor(bool isCpuRasterizer) {
  final raw = Platform.environment['MPV_KIT_A4K_CHAIN_TIMEOUT_SEC'];
  if (raw != null && raw.trim().isNotEmpty) {
    final sec = int.tryParse(raw.trim());
    if (sec != null && sec > 0) return Duration(seconds: sec);
  }
  return isCpuRasterizer ? _cpuChainTimeout : _gpuChainTimeout;
}

bool _isCpuRasterizerReason(String reason) {
  final lower = reason.toLowerCase();
  return lower.contains('llvmpipe') ||
      lower.contains('lavapipe') ||
      lower.contains('swiftshader') ||
      lower.contains('softpipe');
}

Future<void> _nextFrame() => Future.any<void>([
  WidgetsBinding.instance.endOfFrame,
  Future<void>.delayed(const Duration(milliseconds: 100)),
]);

String _basename(String path) {
  final slash = path.lastIndexOf('/');
  final backslash = path.lastIndexOf(r'\');
  final cut = slash > backslash ? slash : backslash;
  return cut < 0 ? path : path.substring(cut + 1);
}

List<String> _readLiveShaders(Player player) {
  final raw = player.mpv.tryGetProperty('glsl-shaders');
  if (raw is! List<Object?>) return const <String>[];
  return <String>[
    for (final item in raw)
      if (item is String) item,
  ];
}

bool _isShaderRelevantLog(LogMessageEvent e) {
  final trimmed = e.text.trimLeft();
  // Skip libplacebo's numbered GLSL source dumps (`[  2] ...`).
  if (trimmed.startsWith('[')) return false;
  final lower = '${e.prefix} ${e.text}'.toLowerCase();
  return lower.contains('registering hook pass') ||
      lower.contains('loaded user shader') ||
      lower.contains('glsl-shaders') ||
      lower.contains('anime4k') ||
      lower.contains('user shader') ||
      lower.contains('writing shader cache file') ||
      lower.contains('trying to load shader from disk') ||
      ((e.level.toLowerCase() == 'error' || e.level.toLowerCase() == 'fatal') &&
          (lower.contains('glsl') ||
              lower.contains('shader') ||
              lower.contains('hook')));
}

bool _isErrorOrFatal(LogMessageEvent e) {
  final lvl = e.level.toLowerCase();
  return lvl == 'error' || lvl == 'fatal';
}

bool _isAnime4kHookPassLog(LogMessageEvent e) =>
    !_isErrorOrFatal(e) && e.text.contains('Registering hook pass: Anime4K-');

bool _isUserShaderLoadedLog(LogMessageEvent e) =>
    !_isErrorOrFatal(e) && e.text.contains('Loaded user shader:');

bool _isGlslPropertyAppliedLog(LogMessageEvent e) =>
    !_isErrorOrFatal(e) &&
    e.text.contains('Set property: glsl-shaders=[') &&
    e.text.contains('-> 1');

bool _isGpuShaderCacheLog(LogMessageEvent e) =>
    !_isErrorOrFatal(e) &&
    (e.text.contains('Writing shader cache file:') ||
        e.text.contains('Trying to load shader from disk...'));

/// Counts active Anime4K user shader passes reported by mpv's `vo-passes`.
///
/// Works on both `vo_gpu` (`user shader: Anime4K-...`) and `vo_gpu_next`.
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

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('anime4k matrix: $_legName', (tester) async {
    final texture = ValueNotifier<int?>(null);

    // Pump before runAsync so Flutter reliably composes the external texture
    // (same contract as d3d11_backend_test.dart and anime4k_smoke_test.dart).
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
      final chainLogs = <LogMessageEvent>[];
      var recordingActivation = false;

      final player = Player(
        options: const {
          'vo': 'libmpv',
          'hwdec': 'no',
          'keep-open': 'yes',
          'loop-file': 'inf',
          'idle': 'yes',
          'terminal': 'no',
          'ao': 'null',
        },
      );
      player.setLogLevel('debug');
      final logSub = player.logs.listen((e) {
        if (recordingActivation && _isShaderRelevantLog(e)) {
          chainLogs.add(e);
        }
      });

      final requestedRenderer =
          MpvVideoRenderer.tryParse(_envRenderer) ?? MpvVideoRenderer.auto;
      final controller = await MpvVideoController.create(
        player,
        renderer: requestedRenderer,
      );
      final eventSub = controller.events.listen(
        (e) => videoEvents.add(e.kind),
        onError: (Object _) {},
      );

      try {
        // (1) Identity gate: verify leg reason prefix before anything else
        // (T-26-07: catches env-triplet drift immediately and names the leg).
        expect(
          controller.reason,
          startsWith(_expectedReasonPrefix),
          reason:
              '[$_legName] reason prefix mismatch: expected '
              '"$_expectedReasonPrefix", got "${controller.reason}"',
        );

        final facade = Anime4k(player, controller);

        // (3) Software gate leg: Anime4K MUST return typed unsupported and
        // never write glsl-shaders (PITFALLS A4K-1).
        if (_isSoftwareLeg) {
          expect(
            controller.backend,
            MpvVideoBackend.software,
            reason:
                '[$_legName] software leg must report MpvVideoBackend.software',
          );

          final initialStatus = facade.status();
          expect(
            initialStatus.supported,
            isFalse,
            reason: '[$_legName] status() must report unsupported on software',
          );
          expect(
            initialStatus.isActive,
            isFalse,
            reason: '[$_legName] status().isActive must be false on software',
          );
          expect(
            (initialStatus.message ?? '').toLowerCase(),
            contains('software'),
            reason:
                '[$_legName] unsupported message must name software renderer '
                '(got "${initialStatus.message}")',
          );

          var checkedChains = 0;
          for (final variant in Anime4kVariant.values) {
            for (final mode in Anime4kMode.values) {
              final status = await facade.enable(mode, variant: variant);
              expect(
                status.supported,
                isFalse,
                reason:
                    '[$_legName] enable(${mode.name}/${variant.name}) must '
                    'return unsupported on software',
              );
              expect(
                status.isActive,
                isFalse,
                reason:
                    '[$_legName] enable(${mode.name}/${variant.name}) must '
                    'not be active on software',
              );
              expect(
                status.chainPaths,
                isEmpty,
                reason:
                    '[$_legName] enable(${mode.name}/${variant.name}) must '
                    'return empty chainPaths on software',
              );
              expect(
                (status.message ?? '').toLowerCase(),
                contains('software'),
                reason:
                    '[$_legName] enable(${mode.name}/${variant.name}) message '
                    'must name software renderer (got "${status.message}")',
              );
              expect(
                _readLiveShaders(player),
                isEmpty,
                reason:
                    '[$_legName] glsl-shaders must remain unwritten on '
                    'software after enable(${mode.name}/${variant.name})',
              );
              checkedChains++;
            }
          }

          final disabled = await facade.disable();
          expect(
            disabled.supported,
            isFalse,
            reason: '[$_legName] disable() must return unsupported on software',
          );
          expect(
            (disabled.message ?? '').toLowerCase(),
            contains('software'),
            reason:
                '[$_legName] disable() message must name software renderer '
                '(got "${disabled.message}")',
          );
          expect(
            _readLiveShaders(player),
            isEmpty,
            reason: '[$_legName] glsl-shaders must remain empty after disable',
          );

          print(
            'A4K-MATRIX ${jsonEncode(<String, Object?>{
              'leg': _legName,
              'reason': controller.reason,
              'softwareGateOk': true,
              'checkedChains': checkedChains,
              'readBackOk': true,
              'message': initialStatus.message,
            })}',
          );
          return;
        }

        // GPU legs (Vulkan gpu-next / D3D11 gpu / OpenGL gpu).
        expect(
          controller.backend,
          MpvVideoBackend.vulkan,
          reason:
              '[$_legName] GPU matrix leg must report GPU zero-copy backend '
              '(MpvVideoBackend.vulkan per ADR 0004), got ${controller.backend}',
        );

        final isCpuRasterizer = _isCpuRasterizerReason(controller.reason);
        final isGpuNext = controller.reason.contains('(gpu-next)');
        final flowTimeout = isCpuRasterizer ? _cpuFlowTimeout : _gpuFlowTimeout;
        final chainTimeout = _chainTimeoutFor(isCpuRasterizer);
        final cacheWriteTimeout = isCpuRasterizer
            ? _cpuCacheWriteTimeout
            : _gpuCacheWriteTimeout;

        // (4a) Phase 24 handoff: gpu-shader-cache-dir property must be non-empty.
        final shaderCacheDirRaw = player.mpv.tryGetProperty(
          'gpu-shader-cache-dir',
        );
        expect(
          shaderCacheDirRaw,
          isA<String>(),
          reason:
              '[$_legName] gpu-shader-cache-dir must be set at create time '
              '(got $shaderCacheDirRaw)',
        );
        final shaderCacheDir = shaderCacheDirRaw as String;
        expect(
          shaderCacheDir.isNotEmpty,
          isTrue,
          reason: '[$_legName] gpu-shader-cache-dir must not be empty',
        );

        // Open synthetic lavfi stream (320x180 -> 640x360 exact 2x upscale so
        // conditional hooks fire while keeping CPU rasterizer cost bounded).
        await player.open(
          'av://lavfi:testsrc2=size=320x180:rate=30:duration=600[out0]',
        );
        texture.value = controller.textureId;
        await controller.setSize(640, 360);

        final flowDeadline = DateTime.now().add(flowTimeout);
        while (DateTime.now().isBefore(flowDeadline)) {
          final fps = player.mpv.tryGetProperty('estimated-vf-fps');
          if (fps is num && fps > 0) break;
          await Future<void>.delayed(const Duration(milliseconds: 200));
          await _nextFrame();
        }
        final fpsBefore = player.mpv.tryGetProperty('estimated-vf-fps');
        expect(
          fpsBefore is num && fpsBefore > 0,
          isTrue,
          reason:
              '[$_legName] VO must produce frames before Anime4K matrix '
              '(estimated-vf-fps=$fpsBefore)',
        );

        // (2) 12-chain loop via product facade (Anime4k).
        final seenFiles = <String>{};
        var totalHookPassLogs = 0;
        var totalLoadedShaderLogs = 0;
        var totalGpuShaderCacheLogs = 0;
        var totalVoPassesObserved = 0;
        var chainsPassed = 0;

        for (final variant in Anime4kVariant.values) {
          for (final mode in Anime4kMode.values) {
            final label = '$_legName:${mode.name}/${variant.name}';
            final expectedFiles = Anime4kChain.forMode(mode, variant);
            final newFiles = <String>[
              for (final f in expectedFiles)
                if (!seenFiles.contains(f)) f,
            ];

            chainLogs.clear();
            recordingActivation = true;

            final status = await facade.enable(mode, variant: variant);
            expect(
              status.supported,
              isTrue,
              reason: '[$label] enable() must report supported',
            );
            expect(
              status.isActive,
              isTrue,
              reason: '[$label] enable() must report active',
            );
            expect(
              status.activeMode,
              mode,
              reason: '[$label] activeMode mismatch',
            );
            expect(
              status.activeVariant,
              variant,
              reason: '[$label] activeVariant mismatch',
            );

            // Independent live read-back check (zero tolerance for partial chains).
            final readBackRaw = player.mpv.tryGetProperty('glsl-shaders');
            expect(
              readBackRaw,
              isA<List<Object?>>(),
              reason: '[$label] glsl-shaders read-back must be a node array',
            );
            final readBack = (readBackRaw as List<Object?>).cast<String>();
            final readBackBasenames = [for (final p in readBack) _basename(p)];
            final readBackOk =
                listEquals(readBack, status.chainPaths) &&
                listEquals(readBackBasenames, expectedFiles);
            expect(
              readBackOk,
              isTrue,
              reason:
                  '[$label] glsl-shaders read-back mismatch (partial chain '
                  'prohibited): expected=$expectedFiles, '
                  'actualBasenames=$readBackBasenames, '
                  'statusPaths=${status.chainPaths}',
            );

            // Wait within per-chain deadline for shader-load confirmation
            // and live rendering (functional gate only; never a perf gate).
            final chainDeadline = DateTime.now().add(chainTimeout);
            var logSeen = false;
            var voPassesAtCheck = 0;
            num? fpsAtCheck;

            while (DateTime.now().isBefore(chainDeadline)) {
              await _nextFrame();

              final propApplied = chainLogs.any(_isGlslPropertyAppliedLog);
              final hookPassCount = chainLogs
                  .where(_isAnime4kHookPassLog)
                  .length;
              final loadedCount = chainLogs
                  .where(_isUserShaderLoadedLog)
                  .length;
              final gpuCacheLogCount = chainLogs
                  .where(_isGpuShaderCacheLog)
                  .length;
              voPassesAtCheck = _countAnime4kVoPasses(player);

              if (isGpuNext) {
                // vo_gpu_next caches parsed pl_hook entries in p->user_hooks by
                // path across switches within one render context, so new files
                // emit Registering hook pass + Loaded user shader on first load,
                // while chains composed of already-parsed files emit the
                // cplayer Set property: glsl-shaders=[...] -> 1 line.
                logSeen = newFiles.isEmpty
                    ? propApplied
                    : (propApplied &&
                          hookPassCount > 0 &&
                          loadedCount >= newFiles.length);
              } else {
                // vo_gpu (d3d11/opengl gpu) parses shaders silently unless an
                // error occurs, then exposes executed user shader passes in
                // vo-passes (`user shader: Anime4K-...`) and logs cache I/O via
                // shader_cache.c; require property apply + active Anime4K pass
                // (or shader cache log).
                logSeen =
                    propApplied &&
                    (voPassesAtCheck > 0 || gpuCacheLogCount > 0);
              }

              final fpsRaw = player.mpv.tryGetProperty('estimated-vf-fps');
              if (fpsRaw is num && fpsRaw > 0) {
                fpsAtCheck = fpsRaw;
              }

              if (logSeen && fpsAtCheck != null) {
                break;
              }
              await Future<void>.delayed(const Duration(milliseconds: 150));
            }

            // Pump a couple of frames so the active chain renders at least once
            // before disabling (bounded so CPU rasterizers stay fast).
            for (var i = 0; i < (isCpuRasterizer ? 2 : 4); i++) {
              await _nextFrame();
              await Future<void>.delayed(const Duration(milliseconds: 50));
            }
            final fpsAfterRender = player.mpv.tryGetProperty(
              'estimated-vf-fps',
            );
            if (fpsAfterRender is num && fpsAfterRender > 0) {
              fpsAtCheck = fpsAfterRender;
            }
            if (voPassesAtCheck == 0) {
              voPassesAtCheck = _countAnime4kVoPasses(player);
            }

            recordingActivation = false;

            final errorLogs = chainLogs.where(_isErrorOrFatal).toList();
            expect(
              errorLogs,
              isEmpty,
              reason:
                  '[$label] unexpected shader error/fatal logs: '
                  '${errorLogs.map((e) => '[${e.prefix}][${e.level}] ${e.text.trim()}').join(' | ')}',
            );
            expect(
              logSeen,
              isTrue,
              reason:
                  '[$label] shader-load confirmation not observed within '
                  '$chainTimeout (isGpuNext=$isGpuNext, '
                  'voPasses=$voPassesAtCheck, newFiles=$newFiles, '
                  'captured=${chainLogs.take(10).map((e) => '[${e.prefix}][${e.level}] ${e.text.trim()}').join(' | ')})',
            );
            expect(
              fpsAtCheck != null && fpsAtCheck > 0,
              isTrue,
              reason:
                  '[$label] rendering stalled (estimated-vf-fps=$fpsAtCheck)',
            );

            totalHookPassLogs += chainLogs.where(_isAnime4kHookPassLog).length;
            totalLoadedShaderLogs += chainLogs
                .where(_isUserShaderLoadedLog)
                .length;
            totalGpuShaderCacheLogs += chainLogs
                .where(_isGpuShaderCacheLog)
                .length;
            totalVoPassesObserved += voPassesAtCheck;
            seenFiles.addAll(expectedFiles);

            // Disable and verify read-back is empty.
            final disabled = await facade.disable();
            expect(
              disabled.supported,
              isTrue,
              reason: '[$label] disable() must report supported',
            );
            expect(
              disabled.isActive,
              isFalse,
              reason: '[$label] disable() must report inactive',
            );
            expect(
              disabled.chainPaths,
              isEmpty,
              reason: '[$label] disable() must return empty chainPaths',
            );
            final afterDisable = _readLiveShaders(player);
            expect(
              afterDisable,
              isEmpty,
              reason:
                  '[$label] glsl-shaders must be empty after disable '
                  '(got $afterDisable)',
            );

            chainsPassed++;
            print(
              'A4K-MATRIX ${jsonEncode(<String, Object?>{
                'leg': _legName,
                'mode': mode.name,
                'variant': variant.name,
                'chainLen': expectedFiles.length,
                'readBackOk': readBackOk,
                'logSeen': logSeen,
                'voPasses': voPassesAtCheck,
                'fpsAtCheck': fpsAtCheck,
                'cacheDirNonEmpty': shaderCacheDir.isNotEmpty,
              })}',
            );
          }
        }

        expect(
          chainsPassed,
          12,
          reason: '[$_legName] all 12 Anime4K chains must run (no skipping)',
        );
        expect(
          seenFiles.length,
          14,
          reason: '[$_legName] all 14 vendored shader files must be exercised',
        );
        if (isGpuNext) {
          expect(
            totalHookPassLogs,
            greaterThan(0),
            reason:
                '[$_legName] expected Registering hook pass: Anime4K- logs '
                'across 12 chains',
          );
          expect(
            totalLoadedShaderLogs,
            greaterThanOrEqualTo(14),
            reason:
                '[$_legName] expected >= 14 Loaded user shader: logs across '
                'all 14 unique Anime4K files (got $totalLoadedShaderLogs)',
          );
        } else {
          expect(
            totalVoPassesObserved,
            greaterThan(0),
            reason:
                '[$_legName] expected active Anime4K user shader passes in '
                'vo-passes on gpu renderer',
          );
        }

        // (4b) Cache behavior assertion (Phase 24 handoff): after compiling
        // shaders, gpu-shader-cache-dir must contain on-disk entries.
        final cacheDirectory = Directory(shaderCacheDir);
        var cacheFiles = <File>[];
        final cacheDeadline = DateTime.now().add(cacheWriteTimeout);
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
              '[$_legName] gpu-shader-cache-dir ($shaderCacheDir) must contain '
              'compiled shader cache entries after 12-chain run',
        );

        expect(
          videoEvents.where(
            (k) =>
                k == MpvVideoEventKind.renderError ||
                k == MpvVideoEventKind.deviceLost ||
                k == MpvVideoEventKind.gpuTimeout,
          ),
          isEmpty,
          reason: '[$_legName] unexpected video error events: $videoEvents',
        );

        print(
          'A4K-MATRIX-SUMMARY ${jsonEncode(<String, Object?>{
            'leg': _legName,
            'reason': controller.reason,
            'chainsPassed': chainsPassed,
            'uniqueShaders': seenFiles.length,
            'totalHookPassLogs': totalHookPassLogs,
            'totalLoadedShaderLogs': totalLoadedShaderLogs,
            'totalGpuShaderCacheLogs': totalGpuShaderCacheLogs,
            'totalVoPassesObserved': totalVoPassesObserved,
            'gpuShaderCacheDir': shaderCacheDir,
            'gpuShaderCacheFiles': cacheFiles.length,
          })}',
        );
      } finally {
        texture.value = null;
        await _nextFrame();
        await logSub.cancel();
        await eventSub.cancel();
        await controller.dispose();
        await player.dispose();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 25)));
}
