/// Anime4K v4.0.1 门控 facade：后端能力校验、着色器资产解包校验与原子链切换。
///
/// 门控与资产解包只能位于 `mpv_kit_video`：`mpv_kit` 为纯 Dart 包，不具备
/// Flutter `rootBundle` 与 [MpvVideoController.reason] 渲染后端身份来源。
///
/// 软件渲染器（[MpvVideoBackend.software] 或 `reason` 首 token 为 `software`）
/// 以及未知/空 `reason` 均返回 typed unsupported [Anime4kStatus]，且绝不向 mpv
/// 写入 `glsl-shaders`（「无静默降级」教义，STAB-04）。
library;

import 'package:flutter/foundation.dart';
import 'package:mpv_kit/mpv_kit.dart';

import '../backend_api.dart';
import '../video_controller.dart';
import 'shader_store.dart';

/// Thrown when writing or clearing `glsl-shaders` does not match the immediate
/// live read-back from libmpv.
final class Anime4kApplyException implements Exception {
  /// Creates a read-back verification error.
  Anime4kApplyException(
    this.message, {
    required List<String> expectedPaths,
    required List<String> actualPaths,
  }) : expectedPaths = List<String>.unmodifiable(expectedPaths),
       actualPaths = List<String>.unmodifiable(actualPaths);

  /// Human-readable description of the mismatch.
  final String message;

  /// Shader chain paths that were written (empty when clearing).
  final List<String> expectedPaths;

  /// Shader chain paths observed from live `glsl-shaders` read-back.
  final List<String> actualPaths;

  @override
  String toString() =>
      'Anime4kApplyException: $message '
      '(expected: ${expectedPaths.length}, actual: ${actualPaths.length})';
}

/// Snapshot of Anime4K availability and active shader chain state.
@immutable
final class Anime4kStatus {
  /// Creates an [Anime4kStatus].
  const Anime4kStatus({
    required this.supported,
    this.activeMode,
    this.activeVariant,
    this.chainPaths = const <String>[],
    this.message,
  });

  /// Whether the active render backend supports GLSL user shaders.
  final bool supported;

  /// Active Anime4K mode when a known official chain is loaded, else `null`.
  final Anime4kMode? activeMode;

  /// Active Anime4K variant (`fast` = upstream low-end preset, `hq` = high-end
  /// preset) when a known official chain is loaded, else `null`.
  final Anime4kVariant? activeVariant;

  /// Read-only list of active shader paths (empty when off or unsupported).
  final List<String> chainPaths;

  /// Human-readable diagnostic message (e.g. why Anime4K is unsupported).
  final String? message;

  /// Whether a supported backend currently has a non-empty shader chain active.
  bool get isActive => supported && chainPaths.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Anime4kStatus &&
          supported == other.supported &&
          activeMode == other.activeMode &&
          activeVariant == other.activeVariant &&
          listEquals(chainPaths, other.chainPaths) &&
          message == other.message;

  @override
  int get hashCode => Object.hash(
    supported,
    activeMode,
    activeVariant,
    Object.hashAll(chainPaths),
    message,
  );

  @override
  String toString() =>
      'Anime4kStatus(supported: $supported, mode: $activeMode, '
      'variant: $activeVariant, shaders: ${chainPaths.length}, '
      'message: $message)';
}

/// Low-level property and renderer-identity channel used by [Anime4k].
///
/// Exposed for headless unit testing without a live libmpv render context.
@visibleForTesting
final class Anime4kBinding {
  /// Creates a binding around renderer metadata and `glsl-shaders` operations.
  const Anime4kBinding({
    required this.backend,
    required this.reason,
    required this.applyChain,
    required this.clearChain,
    required this.readChain,
  });

  /// Returns the frozen [MpvVideoBackend] enum value.
  final MpvVideoBackend Function() backend;

  /// Returns the ADR 0004 backend `reason` string.
  final String Function() reason;

  /// Atomically replaces `glsl-shaders` with [paths] via node-array write.
  final void Function(List<String> paths) applyChain;

  /// Clears `glsl-shaders` via empty node-array write.
  final void Function() clearChain;

  /// Reads back the live `glsl-shaders` node array as a list of paths.
  final List<String> Function() readChain;
}

/// High-level gated facade for enabling, switching, disabling, and inspecting
/// Anime4K v4.0.1 shader chains on a [Player] + [MpvVideoController] pair.
///
/// Pipeline executed on [enable]:
/// 1. Renderer gate (`controller.backend` + ADR 0004 `controller.reason` first
///    token via [Anime4kGate.resolve]); software or unknown renderers return a
///    typed unsupported [Anime4kStatus] without ever touching `glsl-shaders`.
/// 2. Asset materialisation and per-file SHA-256 verification via
///    [Anime4kShaderStore.ensureAll].
/// 3. Whole-chain atomic `MPV_FORMAT_NODE` array write via
///    [Player.setAnime4kChain].
/// 4. Immediate live `glsl-shaders` read-back confirmation (throws
///    [Anime4kApplyException] on mismatch so silent drops cannot slip past).
final class Anime4k {
  /// Creates an [Anime4k] facade bound to [player], [controller], and [store].
  ///
  /// When [store] is omitted, a default [Anime4kShaderStore] is created.
  Anime4k(
    Player player,
    MpvVideoController controller, [
    Anime4kShaderStore? store,
  ]) : _store = store ?? Anime4kShaderStore(),
       _binding = Anime4kBinding(
         backend: () => controller.backend,
         reason: () => controller.reason,
         applyChain: player.setAnime4kChain,
         clearChain: player.clearAnime4kChain,
         readChain: () => _readLiveShaders(player),
       );

  /// Creates an [Anime4k] facade with an injected [binding] for headless tests.
  @visibleForTesting
  Anime4k.forTesting({
    required Anime4kBinding binding,
    required Anime4kShaderStore store,
  }) : _binding = binding,
       _store = store;

  final Anime4kBinding _binding;
  final Anime4kShaderStore _store;

  /// Enables [mode] with [variant] (defaults to [Anime4kVariant.fast], D-02).
  ///
  /// On software or unknown renderers, returns an unsupported [Anime4kStatus]
  /// without loading assets or writing `glsl-shaders`.
  ///
  /// Propagates [Anime4kAssetException] if asset verification fails (before
  /// any property write) and throws [Anime4kApplyException] if live read-back
  /// does not match the applied chain.
  Future<Anime4kStatus> enable(
    Anime4kMode mode, {
    Anime4kVariant variant = Anime4kVariant.fast,
  }) async {
    final decision = _evaluateGate();
    if (!decision.supported) {
      return Anime4kStatus(supported: false, message: decision.reason);
    }

    final fileNames = Anime4kChain.forMode(mode, variant);
    final paths = await _store.ensureAll(fileNames);
    _binding.applyChain(paths);

    final live = _binding.readChain();
    if (!listEquals(live, paths)) {
      throw Anime4kApplyException(
        'glsl-shaders read-back mismatch after applying '
        '${mode.name}/${variant.name}',
        expectedPaths: paths,
        actualPaths: live,
      );
    }

    return Anime4kStatus(
      supported: true,
      activeMode: mode,
      activeVariant: variant,
      chainPaths: List<String>.unmodifiable(live),
    );
  }

  /// Clears active `glsl-shaders` on supported GPU backends and returns off.
  ///
  /// On software or unknown renderers, returns an unsupported [Anime4kStatus]
  /// without writing `glsl-shaders`.
  Future<Anime4kStatus> disable() async {
    final decision = _evaluateGate();
    if (!decision.supported) {
      return Anime4kStatus(supported: false, message: decision.reason);
    }

    _binding.clearChain();
    final live = _binding.readChain();
    if (live.isNotEmpty) {
      throw Anime4kApplyException(
        'glsl-shaders read-back non-empty after disable',
        expectedPaths: const <String>[],
        actualPaths: live,
      );
    }

    return const Anime4kStatus(supported: true);
  }

  /// Derives the current [Anime4kStatus] from the renderer gate and live
  /// `glsl-shaders` read-back.
  Anime4kStatus status() {
    final decision = _evaluateGate();
    if (!decision.supported) {
      return Anime4kStatus(supported: false, message: decision.reason);
    }

    final live = _binding.readChain();
    if (live.isEmpty) {
      return const Anime4kStatus(supported: true);
    }

    final matched = _matchKnownChain(live);
    return Anime4kStatus(
      supported: true,
      activeMode: matched?.$1,
      activeVariant: matched?.$2,
      chainPaths: List<String>.unmodifiable(live),
    );
  }

  Anime4kGateDecision _evaluateGate() =>
      _evaluateGateValues(_binding.reason(), _binding.backend());

  static Anime4kGateDecision _evaluateGateValues(
    String reason,
    MpvVideoBackend backend,
  ) {
    // Evaluate both independent signals: frozen enum and ADR 0004 first token
    // via backendApiName, then delegate to Anime4kGate.resolve so empty or
    // unknown reasons are rejected without guessing (STAB-04).
    if (backend == MpvVideoBackend.software ||
        backendApiName(reason, backend.name) == 'software') {
      return Anime4kGate.resolve(reason, MpvVideoBackend.software.name);
    }
    return Anime4kGate.resolve(reason, backend.name);
  }

  static List<String> _readLiveShaders(Player player) {
    final raw = player.mpv.tryGetProperty('glsl-shaders');
    if (raw is! List<Object?>) return const <String>[];
    return <String>[
      for (final item in raw)
        if (item is String) item,
    ];
  }

  static (Anime4kMode, Anime4kVariant)? _matchKnownChain(List<String> paths) {
    final fileNames = <String>[
      for (final path in paths) _basename(path),
    ];
    for (final entry in Anime4kChain.chains.entries) {
      if (listEquals(fileNames, entry.value)) {
        return entry.key;
      }
    }
    return null;
  }

  static String _basename(String path) {
    final slash = path.lastIndexOf('/');
    final backslash = path.lastIndexOf(r'\');
    final cut = slash > backslash ? slash : backslash;
    return cut < 0 ? path : path.substring(cut + 1);
  }
}
