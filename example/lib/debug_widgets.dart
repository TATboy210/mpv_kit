// Shared building blocks for the debug panel: the action context every button
// runs through, collapsible sections, buttons, text-input actions, catalog
// filtering and value formatting. Kept separate from debug_panel.dart so the
// section files can import them without a circular dependency.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'hud.dart';

/// Shared handles every debug section works through.
final class DebugContext {
  /// Creates a context bound to one [player] and an optional [video]
  /// controller (null until the native renderer finished creating).
  DebugContext({
    required this.player,
    required this.video,
    required this.log,
    required this.onChanged,
  });

  /// The player under test.
  final Player player;

  /// The video output controller, or null if it failed or is still starting.
  final MpvVideoController? video;

  /// Destination for action results, playback errors and forwarded events.
  final HudEventLog log;

  /// Requests a rebuild of the panel after an action changed visible state.
  final void Function() onChanged;

  /// Runs [body] as one named action and logs the outcome.
  ///
  /// Success logs `ok <label>`. Failures are logged as `error` instead of
  /// propagating, so each API can be probed in isolation:
  /// - [Exception]: MpvException, FormatException and friends.
  /// - [ArgumentError]: rejected by `MpvOption.check` or an argument guard.
  /// - [UnsupportedError]: the libmpv build lacks a feature (for example the
  ///   stream bridge).
  ///
  /// Other `Error` subtypes are not caught; they are programming bugs and
  /// should stay visible.
  Future<void> run(String label, FutureOr<void> Function() body) async {
    try {
      await body();
      log.add('ok', label);
    } on ArgumentError catch (e) {
      log.add('error', '$label rejected: $e');
    } on UnsupportedError catch (e) {
      log.add('error', '$label unsupported: $e');
    } on Exception catch (e) {
      log.add('error', '$label: $e');
    }
    onChanged();
  }
}

/// Formats a [Duration] as seconds with two decimals; `-` when absent.
String fmtDuration(Duration? d) =>
    d == null ? '-' : '${(d.inMicroseconds / 1e6).toStringAsFixed(2)}s';

/// Renders any mpv value for a read-out, truncated to [maxChars] so one large
/// node (track lists, metadata maps) cannot blow up a row.
String fmtValue(Object? value, {int maxChars = 240}) {
  final text = '$value';
  return text.length <= maxChars ? text : '${text.substring(0, maxChars)}…';
}

/// Turns user text into the most specific Dart value: `true`/`false`, an int,
/// a double, or the raw string. Used so the typed `setProperty` / `setOption`
/// overloads can be exercised with whatever the user types.
Object parseLooseValue(String text) => switch (text) {
  'true' => true,
  'false' => false,
  _ => int.tryParse(text) ?? double.tryParse(text) ?? text,
};

/// Filters a catalog by an already-lowercased [query] against the name and
/// the summary. An empty query returns [all] unchanged (no copy).
List<MpvCatalogEntry> filterCatalog(List<MpvCatalogEntry> all, String query) {
  if (query.isEmpty) return all;
  return [
    for (final entry in all)
      if (entry.name.contains(query) ||
          entry.summary.toLowerCase().contains(query))
        entry,
  ];
}

/// A titled, collapsible group of [children] laid out as a wrapping row.
final class DebugSection extends StatelessWidget {
  /// Creates a section. [initiallyExpanded] keeps the transport group open by
  /// default; everything else starts collapsed to keep the panel scannable.
  const DebugSection({
    super.key,
    required this.title,
    required this.children,
    this.initiallyExpanded = false,
  });

  /// Section heading shown on the collapsed tile.
  final String title;

  /// Buttons and text actions placed in a [Wrap].
  final List<Widget> children;

  /// Whether the section starts expanded.
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    title: Text(title, style: const TextStyle(fontSize: 13)),
    initiallyExpanded: initiallyExpanded,
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
    children: [Wrap(spacing: 6, runSpacing: 6, children: children)],
  );
}

/// Scrollable column of sections, used as the body of section-style pages.
final class SectionList extends StatelessWidget {
  /// Creates a scroll view over [children].
  const SectionList({super.key, required this.children});

  /// Sections to stack vertically.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    children: children,
  );
}

/// A small outlined button whose [onPressed] result is fire-and-forget.
final class DebugButton extends StatelessWidget {
  /// Creates a button labelled [label] that runs [onPressed] on tap.
  const DebugButton(this.label, this.onPressed, {super.key});

  /// Visible text; kept short because the panel is narrow.
  final String label;

  /// Async action. The widget does not await it; results reach the log
  /// through [DebugContext.run].
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: () => unawaited(onPressed()),
    style: OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    ),
    child: Text(label, style: const TextStyle(fontSize: 12)),
  );
}

/// A fixed-width text field followed by a submit button. Submitting an empty
/// string is ignored so a stray tap does not send an empty argument to mpv.
final class DebugTextAction extends StatefulWidget {
  /// Creates an input whose trimmed, non-empty text goes to [onSubmit].
  const DebugTextAction({
    super.key,
    required this.hint,
    required this.label,
    required this.onSubmit,
  });

  /// Placeholder text inside the field.
  final String hint;

  /// Caption of the submit button.
  final String label;

  /// Receives the trimmed text; typically a [DebugContext.run] call.
  final Future<void> Function(String text) onSubmit;

  @override
  State<DebugTextAction> createState() => _DebugTextActionState();
}

class _DebugTextActionState extends State<DebugTextAction> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    unawaited(widget.onSubmit(text));
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 220,
        child: TextField(
          controller: _controller,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            hintText: widget.hint,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      const SizedBox(width: 6),
      OutlinedButton(
        onPressed: _submit,
        style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
        child: Text(widget.label, style: const TextStyle(fontSize: 12)),
      ),
    ],
  );
}

/// Search field above a catalog list. [onChanged] receives the lowercased,
/// trimmed query so callers can pass it straight to [filterCatalog].
final class CatalogFilter extends StatelessWidget {
  /// Creates a filter field bound to [controller].
  const CatalogFilter({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  /// Owned by the caller; the field does not dispose it.
  final TextEditingController controller;

  /// Placeholder such as `160 properties - filter`.
  final String hint;

  /// Called with the normalised query on every edit.
  final void Function(String query) onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
    child: TextField(
      controller: controller,
      style: const TextStyle(fontSize: 12),
      decoration: InputDecoration(hintText: hint, isDense: true),
      onChanged: (s) => onChanged(s.trim().toLowerCase()),
    ),
  );
}
