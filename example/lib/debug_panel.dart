// Debug panel for the example window (F10 or the bug button in the controls
// bar). The panel is a set of pages, one per group of mpv_kit APIs, with a
// shared status header and a bounded log at the bottom. Action results,
// playback errors, mpv log lines and video-controller events all land in the
// log.
//
// The panel is created when opened and disposed when closed, so its stream
// subscriptions and refresh timer never outlive the view.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_command_option_browser.dart';
import 'debug_event_sections.dart';
import 'debug_media_sections.dart';
import 'debug_playback_sections.dart';
import 'debug_property_browser.dart';
import 'debug_stream_sections.dart';
import 'debug_system_sections.dart';
import 'debug_widgets.dart';
import 'hud.dart';

/// Capacity of the log ring; the oldest entries are dropped first.
const _logCapacity = 160;

/// Refresh period of the status header and the section read-outs. Panel-only:
/// the player pushes its own state through MpvState streams.
const _refreshPeriod = Duration(milliseconds: 500);

/// Panel width in logical pixels; the panel is docked to the right edge.
const _panelWidth = 520.0;

/// Height of the log area at the bottom of the panel.
const _logHeight = 180.0;

/// Background behind the panel. Mostly opaque so mpv's picture does not hurt
/// the legibility of the small monospace text.
const _panelColor = Color(0xF2101218);

/// Top-level pages of the debug panel. Each page groups one area of the
/// mpv_kit API surface.
enum DebugPage {
  /// Transport, A-B loop, playlist and tracks.
  playback('播放'),

  /// Audio, video rendering options and the video output controller.
  audioVideo('音视频'),

  /// Media info, screenshots, demuxer cache and raw track dumps.
  media('媒体'),

  /// Every documented property, with get, set, observe and delete.
  properties('属性'),

  /// Every documented command, sent through every command entry point.
  commands('命令'),

  /// Every documented option, plus typed options and validation demos.
  options('选项'),

  /// Live event feed, event ids, hooks, log level.
  events('事件'),

  /// Custom stream protocols, sub-clients and config files.
  streams('流与客户端'),

  /// Identity, library, error codes, hwdec, node codec, dispose hooks.
  system('系统');

  /// Creates a page with the chip label [label].
  const DebugPage(this.label);

  /// Text shown on the page's chip.
  final String label;
}

/// Right-docked debug overlay. Owns the log, the event subscriptions and the
/// shared [DebugContext]; each page owns its own input widgets.
final class DebugPanel extends StatefulWidget {
  /// Creates a panel bound to [player] and the optional [video] controller.
  /// [onClose] is called when the header close button is pressed.
  const DebugPanel({
    super.key,
    required this.player,
    required this.video,
    required this.onClose,
  });

  /// The player under test.
  final Player player;

  /// The video output controller, or null if it is not available yet.
  final MpvVideoController? video;

  /// Invoked by the header close button; the parent removes the panel.
  final VoidCallback onClose;

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel> {
  final _log = HudEventLog(_logCapacity);
  final _subs = <StreamSubscription<Object?>>[];
  late final DebugContext _ctx;
  Timer? _refreshTimer;
  DebugPage _page = DebugPage.playback;

  @override
  void initState() {
    super.initState();
    _ctx = DebugContext(
      player: widget.player,
      video: widget.video,
      log: _log,
      onChanged: _refresh,
    );
    final p = widget.player;
    // Forward the player-level streams into the log. mpv log lines only flow
    // after a level is requested on the Events page; mpv's default is silent.
    _subs
      ..add(
        p.errors.listen(
          (e) => _log.add('playback', '${e.error.name}: ${e.message}'),
        ),
      )
      ..add(
        p.logs.listen(
          (e) => _log.add('mpv', '[${e.prefix}] ${e.text.trimRight()}'),
        ),
      )
      ..add(
        p.eventQueueOverflows.listen(
          (_) => _log.add('overflow', 'mpv event queue'),
        ),
      );
    final v = widget.video;
    if (v != null) {
      _subs.add(
        v.events.listen(
          (e) => _log.add('video', '${e.kind.name} ${e.message}'),
        ),
      );
    }
    _refreshTimer = Timer.periodic(_refreshPeriod, (_) => _refresh());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  /// Rebuilds the panel if it is still mounted. Called by the timer and by
  /// [DebugContext.run] after each action; late completions after close are
  /// dropped here instead of throwing.
  void _refresh() {
    if (mounted) setState(() {});
  }

  /// Builds the body for [page]. Section pages scroll; browser pages manage
  /// their own filter field and list.
  Widget _pageBody(DebugPage page, DebugContext ctx) => switch (page) {
    DebugPage.playback => SectionList(
      children: [
        TransportSection(ctx: ctx),
        AbLoopSection(ctx: ctx),
        PlaylistSection(ctx: ctx),
        TracksSection(ctx: ctx),
      ],
    ),
    DebugPage.audioVideo => SectionList(
      children: [
        AudioSection(ctx: ctx),
        VideoSection(ctx: ctx),
        ControllerSection(ctx: ctx),
      ],
    ),
    DebugPage.media => SectionList(
      children: [
        MediaInfoSection(ctx: ctx),
        MediaCacheSection(ctx: ctx),
        TrackDetailsSection(ctx: ctx),
      ],
    ),
    DebugPage.properties => PropertyBrowser(ctx: ctx),
    DebugPage.commands => CommandBrowser(ctx: ctx),
    DebugPage.options => OptionBrowser(ctx: ctx),
    DebugPage.events => SectionList(
      children: [
        EventFeedSection(ctx: ctx),
        RequestEventSection(ctx: ctx),
        HookLabSection(ctx: ctx),
        LogLevelSection(ctx: ctx),
      ],
    ),
    DebugPage.streams => SectionList(
      children: [
        StreamProtocolSection(ctx: ctx),
        ClientLabSection(ctx: ctx),
        ConfigSection(ctx: ctx),
      ],
    ),
    DebugPage.system => SectionList(
      children: [
        IdentitySection(ctx: ctx),
        LibrarySection(ctx: ctx),
        ErrorsSection(ctx: ctx),
        HwdecSection(ctx: ctx),
        NodeSection(ctx: ctx),
        SecureDefaultsSection(),
        DisposeHookSection(ctx: ctx),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0,
    bottom: 0,
    right: 0,
    width: _panelWidth,
    child: Container(
      color: _panelColor,
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontFamily: 'monospace',
        ),
        child: Column(
          children: [
            _Header(
              player: widget.player,
              video: widget.video,
              onClose: widget.onClose,
            ),
            _PageBar(
              selected: _page,
              onSelected: (page) => setState(() => _page = page),
            ),
            Expanded(child: _pageBody(_page, _ctx)),
            SizedBox(
              height: _logHeight,
              child: _LogView(events: _log.items),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Horizontal strip of page chips. Scrolls sideways because the nine labels
/// do not fit a 520 px panel.
final class _PageBar extends StatelessWidget {
  const _PageBar({required this.selected, required this.onSelected});

  final DebugPage selected;
  final void Function(DebugPage page) onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: Row(
      children: [
        for (final page in DebugPage.values)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: ChoiceChip(
              label: Text(page.label, style: const TextStyle(fontSize: 11)),
              selected: page == selected,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => onSelected(page),
            ),
          ),
      ],
    ),
  );
}

/// Status header: live player flags plus the video backend, refreshed by the
/// panel timer. Reads properties only, never writes.
final class _Header extends StatelessWidget {
  const _Header({
    required this.player,
    required this.video,
    required this.onClose,
  });

  final Player player;
  final MpvVideoController? video;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = player;
    final v = video;
    final renderer = v == null ? '-' : '${v.backend.name} tex=${v.textureId}';
    final status = [
      'paused=${p.paused.value}',
      'idle=${p.idle.value}',
      'buffering=${p.buffering.value}(${p.bufferingPercent.value}%)',
      'seeking=${p.seeking.value}',
      'completed=${p.completed.value}',
      'pos=${fmtDuration(p.position.value)}/${fmtDuration(p.duration.value)}',
      'hwdec=${p.hwdecCurrent.value ?? '-'}',
      'renderer=$renderer',
    ].join('  ');
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
      color: const Color(0xFF14161F),
      child: Row(
        children: [
          const Text('调试', style: TextStyle(color: Color(0xFF7EC8E3))),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              status,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          ),
          IconButton(
            tooltip: '关闭调试面板 (F10)',
            icon: const Icon(Icons.close, size: 16),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// Bottom log view, newest entry at the bottom. Render and device errors are
/// drawn in red, matching the HUD event overlay.
final class _LogView extends StatelessWidget {
  const _LogView({required this.events});

  final List<HudEvent> events;

  @override
  Widget build(BuildContext context) => ListView(
    // reverse + reversed children keeps the newest entry at the bottom
    // without having to scroll to it.
    reverse: true,
    padding: const EdgeInsets.all(6),
    children: [
      for (final e in events.reversed)
        Text(
          '${e.time.toIso8601String().substring(11, 19)} '
          '${e.kind} ${e.message}',
          style: TextStyle(
            fontSize: 11,
            color: e.isError
                ? const Color(0xFFFF6666)
                : const Color(0xFFAAAAAA),
          ),
        ),
    ],
  );
}
