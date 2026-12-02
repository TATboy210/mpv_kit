// Anime4K overlay panel (A4K-05): interactive mode selector (6 official modes
// + off), Fast/HQ variant toggle, opt-in Auto Tier switch (D-01), and live
// status line (showing real facade read-back and red unsupported banner on
// software backends).
//
// The data layer ([Anime4kPanelModel]) is split from the widget so widget
// tests can run on fabricated snapshots with zero libmpv dependency.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

/// Human-readable short label for an [Anime4kMode].
String anime4kModeLabel(Anime4kMode mode) => switch (mode) {
  Anime4kMode.a => 'A',
  Anime4kMode.b => 'B',
  Anime4kMode.c => 'C',
  Anime4kMode.aa => 'A+A',
  Anime4kMode.bb => 'B+B',
  Anime4kMode.ca => 'C+A',
};

/// Immutable data snapshot rendered by [Anime4kPanel].
@immutable
final class Anime4kPanelModel {
  /// Creates an [Anime4kPanelModel].
  const Anime4kPanelModel({
    required this.supported,
    this.activeMode,
    this.activeVariant,
    this.chainCount = 0,
    this.message,
    this.autoOn = false,
  });

  /// Whether the active render backend supports GLSL user shaders.
  final bool supported;

  /// Currently loaded Anime4K mode from live `glsl-shaders` read-back, or null
  /// when disabled/unsupported/custom.
  final Anime4kMode? activeMode;

  /// Currently loaded Anime4K variant (`fast` / `hq`), or null when disabled.
  final Anime4kVariant? activeVariant;

  /// Number of active shader files in `glsl-shaders` (non-zero with null
  /// [activeMode] indicates a custom non-preset GLSL shader chain).
  final int chainCount;

  /// Diagnostic or unsupported reason text from the renderer gate / facade.
  final String? message;

  /// Whether opt-in [Anime4kAutoTier] is currently active.
  final bool autoOn;

  /// Whether any shader chain (official Anime4K or custom) is active.
  bool get isActive => supported && (activeMode != null || chainCount > 0);

  /// Formatted status line reflecting the live facade state (never send intent).
  String get statusLine {
    if (!supported) {
      final detail = message;
      return detail == null || detail.isEmpty
          ? 'unsupported'
          : 'unsupported: $detail';
    }
    final autoTag = autoOn ? ' [auto]' : '';
    final mode = activeMode;
    if (mode == null) {
      return chainCount > 0 ? 'custom ($chainCount)$autoTag' : 'off$autoTag';
    }
    final variant = activeVariant ?? Anime4kVariant.fast;
    return '${anime4kModeLabel(mode)} (${variant.name})$autoTag';
  }

  /// Captures live status from [facade] and [autoTier].
  ///
  /// Tolerates mid-poll dispose errors by returning [previous] (or a safe
  /// unsupported fallback when no prior snapshot exists).
  static Anime4kPanelModel capture(
    Anime4k? facade,
    Anime4kAutoTier? autoTier, {
    Anime4kPanelModel? previous,
  }) {
    if (facade == null) {
      return previous ??
          const Anime4kPanelModel(
            supported: false,
            message: 'renderer not ready',
          );
    }
    try {
      final status = facade.status();
      final running = autoTier?.isRunning ?? false;
      final advisory = autoTier?.lastAdvisoryStatus;
      return Anime4kPanelModel(
        supported: status.supported,
        activeMode: status.activeMode,
        activeVariant: status.activeVariant,
        chainCount: status.chainPaths.length,
        message: status.message ?? advisory?.message,
        autoOn: running,
      );
    } on Object {
      return previous ??
          const Anime4kPanelModel(supported: false, message: 'unavailable');
    }
  }

  /// Deterministic snapshot for widget tests — no libmpv or controller needed.
  ///
  /// When [reason] is provided and [supported] is omitted, backend support is
  /// derived via [Anime4kGate.resolve] so software reasons naturally produce
  /// `supported == false`.
  factory Anime4kPanelModel.fabricated({
    bool? supported,
    Anime4kMode? mode,
    Anime4kVariant? variant,
    int chainCount = 0,
    bool autoOn = false,
    String? reason,
    String? message,
  }) {
    final bool resolvedSupported;
    String? resolvedMessage = message;

    if (supported != null) {
      resolvedSupported = supported;
    } else if (reason != null) {
      final trimmed = reason.trim();
      final backendName = trimmed.startsWith('software')
          ? 'software'
          : 'vulkan';
      final decision = Anime4kGate.resolve(trimmed, backendName);
      resolvedSupported = decision.supported;
      resolvedMessage ??= decision.supported
          ? null
          : (trimmed.isNotEmpty ? trimmed : decision.reason);
    } else {
      resolvedSupported = true;
    }

    if (!resolvedSupported) {
      resolvedMessage ??= (reason != null && reason.trim().isNotEmpty)
          ? reason.trim()
          : 'software renderer does not support GLSL shaders';
    }

    return Anime4kPanelModel(
      supported: resolvedSupported,
      activeMode: resolvedSupported ? mode : null,
      activeVariant: resolvedSupported && mode != null
          ? (variant ?? Anime4kVariant.fast)
          : null,
      chainCount: resolvedSupported ? chainCount : 0,
      message: resolvedMessage,
      autoOn: autoOn,
    );
  }
}

/// Interactive Anime4K control overlay.
///
/// Returns a [Positioned] widget so it mounts as a direct [Stack] child beside
/// the HUD overlay. Use the default constructor with an [Anime4kPanelModel]
/// snapshot and callbacks for pure/testable rendering, or [Anime4kPanel.live]
/// to bind directly to a [Player] + [MpvVideoController] pair.
final class Anime4kPanel extends StatefulWidget {
  /// Creates a controlled [Anime4kPanel] driven by [model] and callbacks (or
  /// optional [facade] / [autoTier] fallbacks).
  const Anime4kPanel({
    super.key,
    required this.visible,
    required Anime4kPanelModel this.model,
    this.facade,
    this.autoTier,
    this.onSelectMode,
    this.onDisable,
    this.onToggleAuto,
  }) : _livePlayer = null,
       _liveController = null;

  /// Creates a self-polling [Anime4kPanel] bound to a live [player] and
  /// [controller].
  const Anime4kPanel.live({
    super.key,
    required this.visible,
    required Player player,
    required MpvVideoController? controller,
  }) : model = null,
       facade = null,
       autoTier = null,
       onSelectMode = null,
       onDisable = null,
       onToggleAuto = null,
       _livePlayer = player,
       _liveController = controller;

  /// Whether the full control panel is shown (collapsed hint when false).
  final bool visible;

  /// Externally supplied snapshot (non-null for the default constructor).
  final Anime4kPanelModel? model;

  /// Optional facade used when [onSelectMode]/[onDisable] are not injected.
  final Anime4k? facade;

  /// Optional auto-tier controller used when [onToggleAuto] is not injected.
  final Anime4kAutoTier? autoTier;

  /// Invoked when the user selects one of the 6 Anime4K modes with a variant.
  final FutureOr<void> Function(Anime4kMode mode, Anime4kVariant variant)?
  onSelectMode;

  /// Invoked when the user selects `Off`.
  final FutureOr<void> Function()? onDisable;

  /// Invoked when the user toggles the Auto Tier switch (D-01 opt-in).
  final FutureOr<void> Function(bool enabled)? onToggleAuto;

  final Player? _livePlayer;
  final MpvVideoController? _liveController;

  @override
  State<Anime4kPanel> createState() => _Anime4kPanelState();
}

final class _Anime4kPanelState extends State<Anime4kPanel> {
  static const _mono = TextStyle(
    fontFamily: 'monospace',
    fontSize: 12,
    height: 1.25,
  );
  static const _head = TextStyle(
    fontFamily: 'monospace',
    fontSize: 11,
    color: Color(0xFF7EC8E3),
  );
  static const _errorColor = Color(0xFFFF6666);
  static const _normalColor = Color(0xFFAAAAAA);
  static const _accentColor = Color(0xFF7EC8E3);

  late Anime4kVariant _selectedVariant;
  Anime4k? _liveFacade;
  Anime4kAutoTier? _liveAutoTier;
  Anime4kPanelModel _liveModel = const Anime4kPanelModel(
    supported: false,
    message: 'renderer not ready',
  );
  String? _actionError;
  Timer? _pollTimer;
  int _inFlightActions = 0;
  int _rebindGen = 0;

  bool get _isLive => widget._livePlayer != null;
  Anime4k? get _effectiveFacade => widget.facade ?? _liveFacade;
  Anime4kAutoTier? get _effectiveAutoTier => widget.autoTier ?? _liveAutoTier;

  Anime4kPanelModel get _effectiveModel => widget.model ?? _liveModel;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.model?.activeVariant ?? Anime4kVariant.fast;
    if (_isLive) {
      _rebindLive();
      _pollTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _refreshLive(fromPoll: true),
      );
    }
  }

  @override
  void didUpdateWidget(covariant Anime4kPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextVariant = widget.model?.activeVariant;
    if (nextVariant != null &&
        nextVariant != oldWidget.model?.activeVariant &&
        _inFlightActions == 0) {
      _selectedVariant = nextVariant;
    }
    if (_isLive &&
        (widget._liveController != oldWidget._liveController ||
            widget._livePlayer != oldWidget._livePlayer)) {
      unawaited(_liveAutoTier?.stop());
      _rebindLive();
    }
  }

  void _rebindLive() {
    _rebindGen++;
    _actionError = null;
    final player = widget._livePlayer;
    final controller = widget._liveController;
    if (player == null || controller == null) {
      _liveFacade = null;
      _liveAutoTier = null;
      _liveModel = const Anime4kPanelModel(
        supported: false,
        message: 'renderer not ready',
      );
      return;
    }
    final facade = Anime4k(player, controller);
    final autoTier = Anime4kAutoTier(facade, player, controller);
    _liveFacade = facade;
    _liveAutoTier = autoTier;
    _liveModel = Anime4kPanelModel.capture(facade, autoTier);
  }

  void _refreshLive({bool fromPoll = false}) {
    if (!mounted || !_isLive) return;
    // Do not let the 1s background poll clobber _selectedVariant while an
    // explicit user mode/variant switch is awaiting async asset unpacking.
    if (fromPoll && _inFlightActions > 0) return;
    final captured = Anime4kPanelModel.capture(
      _liveFacade,
      _liveAutoTier,
      previous: _liveModel,
    );
    setState(() {
      _liveModel = captured;
      if (_inFlightActions == 0 && captured.activeVariant != null) {
        _selectedVariant = captured.activeVariant!;
      }
    });
  }

  void _syncAfterAction() {
    if (!mounted) return;
    if (_isLive) {
      _refreshLive();
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    unawaited(_liveAutoTier?.stop());
    super.dispose();
  }

  Future<void> _handleSelectMode(Anime4kMode mode) async {
    final variant = _selectedVariant;
    final custom = widget.onSelectMode;
    final gen = _rebindGen;
    _inFlightActions++;
    try {
      if (custom != null) {
        await custom(mode, variant);
        return;
      }
      final facade = _effectiveFacade;
      if (facade == null) return;
      final autoTier = _effectiveAutoTier;
      if (autoTier != null && autoTier.isRunning) {
        // Stop auto-tier without rolling back to the stale pre-start chain,
        // avoiding an intermediate shader recompile right before enable().
        await autoTier.stop(rollback: false);
      }
      await facade.enable(mode, variant: variant);
      if (gen == _rebindGen) {
        _actionError = null;
      }
    } on Object catch (e) {
      if (gen == _rebindGen) {
        _actionError = '$e';
      }
    } finally {
      _inFlightActions--;
      if (gen == _rebindGen) {
        _syncAfterAction();
      }
    }
  }

  Future<void> _handleDisable() async {
    final custom = widget.onDisable;
    final gen = _rebindGen;
    _inFlightActions++;
    try {
      if (custom != null) {
        await custom();
        return;
      }
      final facade = _effectiveFacade;
      if (facade == null) return;
      final autoTier = _effectiveAutoTier;
      if (autoTier != null && autoTier.isRunning) {
        // Stop auto-tier without restoring an earlier manual chain right before
        // clearing glsl-shaders.
        await autoTier.stop(rollback: false);
      }
      await facade.disable();
      if (gen == _rebindGen) {
        _actionError = null;
      }
    } on Object catch (e) {
      if (gen == _rebindGen) {
        _actionError = '$e';
      }
    } finally {
      _inFlightActions--;
      if (gen == _rebindGen) {
        _syncAfterAction();
      }
    }
  }

  Future<void> _handleSelectVariant(Anime4kVariant variant) async {
    if (_selectedVariant == variant) return;
    setState(() => _selectedVariant = variant);
    final activeMode = _effectiveModel.activeMode;
    if (activeMode != null) {
      await _handleSelectMode(activeMode);
    }
  }

  Future<void> _handleToggleAuto(bool enabled) async {
    final custom = widget.onToggleAuto;
    final gen = _rebindGen;
    _inFlightActions++;
    try {
      if (custom != null) {
        await custom(enabled);
        return;
      }
      final autoTier = _effectiveAutoTier;
      if (autoTier == null) return;
      if (enabled) {
        autoTier.start();
      } else {
        await autoTier.stop();
      }
      if (gen == _rebindGen) {
        _actionError = null;
      }
    } on Object catch (e) {
      if (gen == _rebindGen) {
        _actionError = '$e';
      }
    } finally {
      _inFlightActions--;
      if (gen == _rebindGen) {
        _syncAfterAction();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) {
      return const Positioned(
        right: 8,
        top: 26,
        child: IgnorePointer(
          child: Text(
            'F8: A4K',
            style: TextStyle(color: Color(0x88FFFFFF), fontSize: 11),
          ),
        ),
      );
    }

    final model = _effectiveModel;
    final statusColor = model.supported ? _normalColor : _errorColor;
    final actionError = _actionError;

    return Positioned(
      right: 8,
      top: 28,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(6),
        ),
        child: DefaultTextStyle(
          style: _mono.copyWith(color: Colors.white),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ANIME4K (F8)', style: _head),
              const SizedBox(height: 4),
              Text(
                model.statusLine,
                style: _mono.copyWith(color: statusColor),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (actionError != null) ...[
                const SizedBox(height: 4),
                Text(
                  actionError,
                  key: const Key('a4k_action_error'),
                  style: _mono.copyWith(color: _errorColor),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final mode in Anime4kMode.values)
                    _chipButton(
                      label: anime4kModeLabel(mode),
                      selected: model.supported && model.activeMode == mode,
                      onTap: () => unawaited(_handleSelectMode(mode)),
                    ),
                  _chipButton(
                    label: 'Off',
                    selected: model.supported && !model.isActive,
                    onTap: () => unawaited(_handleDisable()),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Variant', style: _mono.copyWith(color: _normalColor)),
                  _chipButton(
                    label: 'Fast',
                    selected: _selectedVariant == Anime4kVariant.fast,
                    onTap: () =>
                        unawaited(_handleSelectVariant(Anime4kVariant.fast)),
                  ),
                  _chipButton(
                    label: 'HQ',
                    selected: _selectedVariant == Anime4kVariant.hq,
                    onTap: () =>
                        unawaited(_handleSelectVariant(Anime4kVariant.hq)),
                  ),
                  const SizedBox(width: 4),
                  Text('Auto', style: _mono.copyWith(color: _normalColor)),
                  SizedBox(
                    height: 24,
                    child: Switch(
                      key: const Key('a4k_auto_switch'),
                      value: model.autoOn,
                      onChanged: (v) => unawaited(_handleToggleAuto(v)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? _accentColor.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected
                ? _accentColor
                : Colors.white.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: _mono.copyWith(
            color: selected ? _accentColor : Colors.white,
          ),
        ),
      ),
    ),
  );
}
