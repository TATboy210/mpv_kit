/// Anime4K v4.0.1 门控 facade：后端能力校验、着色器资产解包校验与原子链切换。
///
/// 门控与资产解包只能位于 `mpv_kit_video`：`mpv_kit` 为纯 Dart 包，不具备
/// Flutter `rootBundle` 与 [MpvVideoController.reason] 渲染后端身份来源。
///
/// 软件渲染器（[MpvVideoBackend.software] 或 `reason` 首 token 为 `software`）
/// 以及未知/空 `reason` 均返回 typed unsupported [Anime4kStatus]，且绝不向 mpv
/// 写入 `glsl-shaders`（「无静默降级」教义，STAB-04）。
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mpv_kit/mpv_kit.dart';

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

  /// Monotonically incremented on every manual [enable] / [disable] invocation.
  ///
  /// Used both to drop superseded async [enable] calls after `ensureAll` and to
  /// let [Anime4kAutoTier] observe manual facade calls even across empty states
  /// or async disk-unpack boundaries.
  int _opSeq = 0;

  /// Enables [mode] with [variant] (defaults to [Anime4kVariant.fast], D-02).
  ///
  /// On software or unknown renderers, returns an unsupported [Anime4kStatus]
  /// without loading assets or writing `glsl-shaders`.
  ///
  /// Propagates [Anime4kAssetException] if asset verification fails (before
  /// any property write) and throws [Anime4kApplyException] if live read-back
  /// does not match the applied chain. If a newer [enable] or [disable] call
  /// supersedes this one while assets are being unpacked, this call aborts
  /// without overwriting the newer state and returns the current [status].
  Future<Anime4kStatus> enable(
    Anime4kMode mode, {
    Anime4kVariant variant = Anime4kVariant.fast,
  }) async {
    final seq = ++_opSeq;
    final decision = _evaluateGate();
    if (!decision.supported) {
      return Anime4kStatus(supported: false, message: decision.reason);
    }

    final fileNames = Anime4kChain.forMode(mode, variant);
    final paths = await _store.ensureAll(fileNames);

    // Abort if superseded by a newer enable()/disable() while awaiting I/O.
    if (_opSeq != seq) {
      return status();
    }
    final postDecision = _evaluateGate();
    if (!postDecision.supported) {
      return Anime4kStatus(supported: false, message: postDecision.reason);
    }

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
    ++_opSeq;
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
  ) => Anime4kGate.resolve(reason, backend.name);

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

/// Pure strategy selecting an Anime4K `(mode, variant)` tier from source
/// resolution and GPU device capability, or `null` to keep Anime4K disabled.
///
/// ## Tier vocabulary
///
/// Upstream Anime4K v4.0.1 defines exactly two executable presets:
/// - [Anime4kVariant.fast] — upstream low-end preset (first stage M, final S);
/// - [Anime4kVariant.hq] — upstream high-end preset (first stage VL, final M).
///
/// Upstream's `S / M / L / VL / UL` labels describe the single-stage CNN cost
/// model (~2x cost per step), not extra executable preset families; all 12
/// official chains live inside the vendored 14-file S/M/VL covering set (no
/// `L` or `UL` files exist in the official chains).
///
/// ## Conservative rules (correctness over auto-tier availability, T-26-04)
///
/// 1. **Unknown / invalid source resolution** (`width` or `height` is `null` or
///    `<= 0`) → `null` (keep disabled).
/// 2. **4K+ source** (`height >= 2160` or `width >= 3840`, covering landscape
///    4K, portrait 4K, DCI 4K, and 8K) → `null` (keep disabled; upscaling a 4K
///    source burns GPU budget with minimal benefit).
/// 3. **GPU capability heuristic** from the ADR 0004 `reason` head
///    (`api (renderer) on <device>`):
///    - Integrated / Apple / software rasterizers (`Intel UHD`, `Intel HD
///      Graphics`, `Intel Iris` / `Iris Xe`, `AMD Radeon(TM) Graphics` /
///      `Vega`, `Apple` GPU — macOS renders via MoltenVK→IOSurface where
///      VideoToolbox is hwdec only, `llvmpipe`, `lavapipe`, `SwiftShader`,
///      `Microsoft Basic Render Driver`, `cpu`) → [Anime4kVariant.fast].
///    - Discrete GPU markers (`GeForce`, `Radeon RX`, `Intel Arc`) →
///      [Anime4kVariant.hq].
///    - Unrecognised / empty device name → [Anime4kVariant.fast] (conservative).
/// 4. **Secondary-mode gate (`< 2x` upscale ratio)**: secondary modes
///    ([Anime4kMode.aa], [Anime4kMode.bb], [Anime4kMode.ca]) are never selected
///    when target dimensions are unknown or when the aspect-preserving fit
///    scale `min(targetW / width, targetH / height) < 2.0`. Even at `>= 2x`,
///    only discrete GPUs ([Anime4kVariant.hq]) opt into [Anime4kMode.aa];
///    integrated/unknown GPUs remain on primary [Anime4kMode.a] +
///    [Anime4kVariant.fast].
abstract final class Anime4kAutoPolicy {
  static final RegExp _reasonHeadPattern = RegExp(
    r'^[a-z0-9-]+\s+\([^)]+\)\s+on\s+(.+)$',
  );
  static final RegExp _integratedOrSoftPattern = RegExp(
    r'\b(apple|uhd|iris|vega|llvmpipe|lavapipe|swiftshader|softpipe|cpu)\b'
    r'|\bhd\s+graphics\b'
    r'|basic\s+render'
    r'|radeon(?:\(tm\))?\s+graphics\b',
  );
  static final RegExp _discreteGpuPattern = RegExp(
    r'\bgeforce\b|\bradeon(?:\(tm\))?\s+rx\b|\barc\b',
  );

  /// Extracts the `<device>` name from an ADR 0004 backend [reason] string.
  ///
  /// Drops any `; trail ...` candidate-failure clauses and any ADR 0005
  /// ` via <carrier>` suffix. If [reason] is already a plain device name,
  /// returns it trimmed.
  static String extractDeviceName(String reason) {
    final head = reason.split(';').first.trim();
    if (head.isEmpty) return '';
    final match = _reasonHeadPattern.firstMatch(head);
    var device = match != null ? match.group(1)!.trim() : head;
    final viaIdx = device.toLowerCase().indexOf(' via ');
    if (viaIdx >= 0) {
      device = device.substring(0, viaIdx).trim();
    }
    return device;
  }

  /// Classifies [deviceHint] (raw device name or ADR 0004 `reason`) into
  /// [Anime4kVariant.hq] for known discrete GPUs or [Anime4kVariant.fast] for
  /// integrated, Apple/MoltenVK, software-rasterizer, and unknown devices.
  static Anime4kVariant classifyVariant(String deviceHint) {
    final normalized = extractDeviceName(deviceHint).toLowerCase();
    if (normalized.isEmpty) return Anime4kVariant.fast;
    if (_integratedOrSoftPattern.hasMatch(normalized)) {
      return Anime4kVariant.fast;
    }
    if (_discreteGpuPattern.hasMatch(normalized)) {
      return Anime4kVariant.hq;
    }
    return Anime4kVariant.fast;
  }

  /// Pure strategy function mapping source dimensions and [deviceHint] (plus
  /// optional target display dimensions) to `(mode, variant)` or `null`.
  static (Anime4kMode, Anime4kVariant)? select({
    int? width,
    int? height,
    required String deviceHint,
    int? targetWidth,
    int? targetHeight,
  }) {
    if (width == null || height == null || width <= 0 || height <= 0) {
      return null;
    }
    // 4K+ source (landscape, portrait, DCI 4K, 8K): keep Anime4K disabled.
    if (height >= 2160 || width >= 3840) {
      return null;
    }

    final variant = classifyVariant(deviceHint);

    // Secondary modes only qualify when both target dimensions are known,
    // the aspect-preserving fit scale is >= 2x on both axes, and the GPU is
    // discrete (hq).
    if (variant == Anime4kVariant.hq &&
        targetWidth != null &&
        targetHeight != null &&
        targetWidth > 0 &&
        targetHeight > 0) {
      if (targetWidth >= width * 2 && targetHeight >= height * 2) {
        return (Anime4kMode.aa, variant);
      }
    }

    return (Anime4kMode.a, variant);
  }
}

/// Opt-in automatic Anime4K tier controller driven by `Player.videoParams`.
///
/// ## Ownership & opt-in guarantee (D-01)
///
/// Auto-tier lives in `mpv_kit_video` (never on `Player` in `mpv_kit`) because
/// renderer gating requires [MpvVideoController.backend] and `.reason`
/// (`mpv_kit` is pure Dart and has no render-backend identity). Constructing
/// [Anime4kAutoTier] performs **zero** subscriptions and **zero** `glsl-shaders`
/// writes; automation only begins after an explicit call to [start].
///
/// ## Independent rollback & permanent user override
///
/// - [start] snapshots the live `glsl-shaders` chain (the manual baseline).
/// - If external code writes a non-empty `glsl-shaders` value that differs
///   from what [Anime4kAutoTier] last applied (or from the pre-start snapshot
///   before the first auto apply), automation permanently disables itself
///   ([isOverridden] becomes `true`) and never writes `glsl-shaders` again
///   (mirroring `Player._autoTuneDemuxer`).
/// - [stop] cancels the `videoParams` subscription, waits for any in-flight
///   tick, and restores the pre-start manual chain snapshot (or clears
///   `glsl-shaders` if none was active before [start]) unless the user took
///   manual override.
/// - Transient errors during a tick (e.g. player dispose race) are swallowed
///   for that tick without tearing down the subscription, so the next event
///   retries cleanly without leaving a partial chain.
final class Anime4kAutoTier {
  /// Creates an opt-in [Anime4kAutoTier] controller (inactive until [start]).
  Anime4kAutoTier(
    this._facade,
    Player player,
    MpvVideoController controller, {
    (int, int)? Function()? targetSizeProvider,
  }) : _videoParamsStream = player.videoParams.stream,
       _currentVideoParams = (() => player.videoParams.value),
       _gateResolver = (() =>
           Anime4k._evaluateGateValues(controller.reason, controller.backend)),
       _deviceHintProvider = (() =>
           Anime4kAutoPolicy.extractDeviceName(controller.reason)),
       _targetSizeProvider = targetSizeProvider,
       _applyChain = player.setAnime4kChain,
       _clearChain = player.clearAnime4kChain,
       _readChain = (() => Anime4k._readLiveShaders(player));

  /// Creates an [Anime4kAutoTier] with injectable streams/channels for
  /// headless unit testing without libmpv or a render context.
  @visibleForTesting
  Anime4kAutoTier.forTesting({
    required Anime4k facade,
    required Stream<MpvVideoParams?> videoParamsStream,
    MpvVideoParams? Function()? currentVideoParams,
    Anime4kGateDecision Function()? gateResolver,
    String Function()? deviceHintProvider,
    (int, int)? Function()? targetSizeProvider,
    void Function(List<String> paths)? applyChain,
    void Function()? clearChain,
    List<String> Function()? readChain,
  }) : _facade = facade,
       _videoParamsStream = videoParamsStream,
       _currentVideoParams = currentVideoParams ?? (() => null),
       _gateResolver = gateResolver ?? facade._evaluateGate,
       _deviceHintProvider =
           deviceHintProvider ??
           (() => Anime4kAutoPolicy.extractDeviceName(facade._binding.reason())),
       _targetSizeProvider = targetSizeProvider,
       _applyChain = applyChain ?? facade._binding.applyChain,
       _clearChain = clearChain ?? facade._binding.clearChain,
       _readChain = readChain ?? facade._binding.readChain;

  /// Pure strategy seam pinned by unit tests (mirrors
  /// `Player.demuxerQueueBudgetForTesting`).
  @visibleForTesting
  static (Anime4kMode, Anime4kVariant)? selectTierForTesting({
    int? width,
    int? height,
    required String deviceHint,
    int? targetWidth,
    int? targetHeight,
  }) => Anime4kAutoPolicy.select(
    width: width,
    height: height,
    deviceHint: deviceHint,
    targetWidth: targetWidth,
    targetHeight: targetHeight,
  );

  final Anime4k _facade;
  final Stream<MpvVideoParams?> _videoParamsStream;
  final MpvVideoParams? Function() _currentVideoParams;
  final Anime4kGateDecision Function() _gateResolver;
  final String Function() _deviceHintProvider;
  final (int, int)? Function()? _targetSizeProvider;
  final void Function(List<String> paths) _applyChain;
  final void Function() _clearChain;
  final List<String> Function() _readChain;

  StreamSubscription<MpvVideoParams?>? _sub;
  Future<void>? _inFlightTick;
  MpvVideoParams? _pendingParams;
  bool _hasPendingParams = false;

  int _generation = 0;
  int _lastFacadeOpSeq = 0;
  bool _running = false;
  bool _overridden = false;

  List<String> _manualSnapshot = const <String>[];
  List<String>? _lastAppliedChain;
  (Anime4kMode, Anime4kVariant)? _lastAppliedTier;
  (int?, int?, int?, int?)? _lastHandledParams;
  Anime4kStatus? _advisoryStatus;

  /// Whether auto-tier is actively subscribed and managing `glsl-shaders`.
  bool get isRunning => _running;

  /// Whether an external `glsl-shaders` write permanently disabled auto-tier.
  bool get isOverridden => _overridden;

  /// Last unsupported-renderer advisory observed on a tick, if any.
  Anime4kStatus? get lastAdvisoryStatus => _advisoryStatus;

  /// Last `(mode, variant)` tier applied by auto-tier, or `null` when off.
  (Anime4kMode, Anime4kVariant)? get lastAppliedTier => _lastAppliedTier;

  /// Completes when any currently scheduled tick finishes (headless test seam).
  @visibleForTesting
  Future<void> get idleForTesting => _inFlightTick ?? Future<void>.value();

  /// Opts into automatic tier selection.
  ///
  /// Idempotent when already running, and a no-op once permanently disabled by
  /// an external user override ([isOverridden]).
  void start() {
    if (_running || _overridden) return;
    _running = true;
    _generation++;
    _lastFacadeOpSeq = _facade._opSeq;
    _lastAppliedChain = null;
    _lastAppliedTier = null;
    _lastHandledParams = null;

    final decision = _gateResolver();
    if (decision.supported) {
      _advisoryStatus = null;
      try {
        _manualSnapshot = List<String>.unmodifiable(_readChain());
      } on Object {
        _manualSnapshot = const <String>[];
      }
    } else {
      _manualSnapshot = const <String>[];
      _advisoryStatus = Anime4kStatus(
        supported: false,
        message: decision.reason,
      );
    }

    _sub = _videoParamsStream.listen(_enqueueTick);

    final initial = _currentVideoParams();
    if (initial != null) {
      _enqueueTick(initial);
    }
  }

  /// Stops automatic tier selection and, when [rollback] is `true` (default),
  /// independently restores `glsl-shaders` to the pre-[start] manual chain
  /// snapshot (or clears it when empty).
  ///
  /// Pass `rollback: false` when immediately following up with an explicit
  /// manual [Anime4k.enable] or [Anime4k.disable] call to avoid an
  /// intermediate rollback write.
  ///
  /// If an external user override took control ([isOverridden] or observed on
  /// live read-back — including a manual `disable()`/`clearAnime4kChain()`),
  /// the user's manual state is left untouched.
  Future<void> stop({bool rollback = true}) async {
    final wasRunning = _running;
    _running = false;
    _generation++;
    _hasPendingParams = false;
    _pendingParams = null;

    try {
      await _cancelSubscription();

      final inflight = _inFlightTick;
      if (inflight != null) {
        try {
          await inflight;
        } on Object {
          // Benign swallow: tick failure must not block rollback.
        }
      }

      if (rollback && wasRunning && !_overridden) {
        final decision = _gateResolver();
        if (decision.supported) {
          try {
            final live = _readChain();
            final expected = _lastAppliedChain ?? _manualSnapshot;
            final externallyModified =
                _facade._opSeq != _lastFacadeOpSeq ||
                !listEquals(live, expected);
            if (externallyModified) {
              _overridden = true;
            } else if (_manualSnapshot.isEmpty) {
              if (live.isNotEmpty) {
                _clearChain();
              }
            } else if (!listEquals(live, _manualSnapshot)) {
              _applyChain(_manualSnapshot);
            }
          } on StateError {
            // Player disposed before stop(): nothing left to roll back.
          } on MpvException {
            // libmpv rejected rollback read/write during teardown.
          }
        }
      }
    } finally {
      _lastAppliedTier = null;
      _lastAppliedChain = null;
      _lastHandledParams = null;
      _manualSnapshot = const <String>[];
    }
  }

  void _markOverridden() {
    _overridden = true;
    _running = false;
    _generation++;
    unawaited(_cancelSubscription());
  }

  void _enqueueTick(MpvVideoParams? params) {
    if (!_running || _overridden) return;
    if (_inFlightTick != null) {
      _pendingParams = params;
      _hasPendingParams = true;
      return;
    }
    final gen = _generation;
    _inFlightTick = _drainTicks(params, gen);
  }

  Future<void> _drainTicks(MpvVideoParams? initial, int gen) async {
    MpvVideoParams? current = initial;
    try {
      while (_running && !_overridden && _generation == gen) {
        await _runSingleTick(current, gen);
        if (!_hasPendingParams ||
            !_running ||
            _overridden ||
            _generation != gen) {
          break;
        }
        current = _pendingParams;
        _pendingParams = null;
        _hasPendingParams = false;
      }
    } finally {
      _inFlightTick = null;
    }
  }

  Future<void> _runSingleTick(MpvVideoParams? params, int gen) async {
    try {
      if (!_running || _overridden || _generation != gen) return;

      final decision = _gateResolver();
      if (!decision.supported) {
        _advisoryStatus = Anime4kStatus(
          supported: false,
          message: decision.reason,
        );
        return;
      }
      _advisoryStatus = null;

      // Override detection (mirrors Player._autoTuneDemuxer): compare live
      // glsl-shaders strictly against the expected baseline (last auto chain,
      // or pre-start manual snapshot before first auto write). Also detect any
      // direct manual facade.enable()/disable() call via _facade._opSeq so
      // manual clearing (live == []) permanently disables automation.
      final live = _readChain();
      final expected = _lastAppliedChain ?? _manualSnapshot;
      if (_facade._opSeq != _lastFacadeOpSeq || !listEquals(live, expected)) {
        _markOverridden();
        return;
      }

      final target = _targetSizeProvider?.call();
      final paramsKey = (params?.width, params?.height, target?.$1, target?.$2);
      if (_lastHandledParams == paramsKey) {
        return;
      }

      final selection = Anime4kAutoPolicy.select(
        width: params?.width,
        height: params?.height,
        deviceHint: _deviceHintProvider(),
        targetWidth: target?.$1,
        targetHeight: target?.$2,
      );

      if (selection == null) {
        if (live.isNotEmpty) {
          _clearChain();
          final verified = _readChain();
          if (verified.isNotEmpty) {
            throw Anime4kApplyException(
              'glsl-shaders read-back non-empty after auto-tier disable',
              expectedPaths: const <String>[],
              actualPaths: verified,
            );
          }
        }
        _lastAppliedTier = null;
        _lastAppliedChain = const <String>[];
        _lastHandledParams = paramsKey;
        return;
      }

      final (mode, variant) = selection;
      if (_lastAppliedTier == selection &&
          _lastAppliedChain != null &&
          listEquals(live, _lastAppliedChain)) {
        _lastHandledParams = paramsKey;
        return;
      }

      // Unpack/verify assets asynchronously BEFORE touching glsl-shaders, then
      // re-validate lifecycle generation, gate, and live baseline synchronously
      // so concurrent manual writes or stop() races are never clobbered.
      final fileNames = Anime4kChain.forMode(mode, variant);
      final paths = await _facade._store.ensureAll(fileNames);

      if (!_running || _overridden || _generation != gen) return;

      final postDecision = _gateResolver();
      if (!postDecision.supported) {
        _advisoryStatus = Anime4kStatus(
          supported: false,
          message: postDecision.reason,
        );
        return;
      }

      final liveAfterAwait = _readChain();
      final expectedAfterAwait = _lastAppliedChain ?? _manualSnapshot;
      if (_facade._opSeq != _lastFacadeOpSeq ||
          !listEquals(liveAfterAwait, expectedAfterAwait)) {
        _markOverridden();
        return;
      }

      _applyChain(paths);
      final verified = _readChain();
      if (!listEquals(verified, paths)) {
        throw Anime4kApplyException(
          'glsl-shaders read-back mismatch after applying '
          '${mode.name}/${variant.name}',
          expectedPaths: paths,
          actualPaths: verified,
        );
      }
      _lastAppliedTier = selection;
      _lastAppliedChain = List<String>.unmodifiable(verified);
      _lastHandledParams = paramsKey;
    } on Object {
      // 调参失败（如 dispose 竞态）只跳过本次 tick；下一次事件再试。
    }
  }

  Future<void> _cancelSubscription() async {
    final future = _sub?.cancel();
    _sub = null;
    if (future != null) {
      await future;
    }
  }
}
