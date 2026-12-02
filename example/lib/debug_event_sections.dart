// Event-level sections: the live mpv event feed, requestEvent toggles, the
// hook lab (a sub-client that holds hooks and releases them on a timer), and
// log level / wakeup controls.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_widgets.dart';
import 'hud.dart';

/// Number of events kept in the feed; older ones are dropped first.
const _feedCapacity = 200;

/// Highest event id probed for names in the request-event section. mpv's
/// client API defines well under 32 ids; unknown ids print as such.
const _eventIdProbe = 32;

/// One-line summary of any mpv event.
///
/// Exhaustive over the sealed hierarchy: a new event type fails to compile
/// here instead of being silently dropped from the feed.
String describeEvent(MpvEventData e) => switch (e) {
  ShutdownEvent() => 'core shutdown',
  LogMessageEvent(:final prefix, :final level, :final text) =>
    '[$prefix] $level ${text.trimRight()}',
  GetPropertyReplyEvent(:final name, :final value) =>
    'get $name -> ${fmtValue(value, maxChars: 80)}',
  SetPropertyReplyEvent() => 'set-property reply err=${e.error}',
  CommandReplyEvent(:final result) =>
    'command reply -> ${fmtValue(result, maxChars: 80)}',
  StartFileEvent(:final playlistEntryId) => 'start-file entry=$playlistEntryId',
  EndFileEvent(:final reason, :final fileError) =>
    'end-file ${reason.name} err=$fileError',
  FileLoadedEvent() => 'file-loaded',
  IdleEvent() => 'idle',
  TickEvent() => 'tick',
  ClientMessageEvent(:final args) => 'client-message ${args.join(' ')}',
  VideoReconfigEvent() => 'video-reconfig',
  AudioReconfigEvent() => 'audio-reconfig',
  SeekEvent() => 'seek',
  PlaybackRestartEvent() => 'playback-restart',
  PropertyChangeEvent(:final name, :final value) =>
    'prop $name=${fmtValue(value, maxChars: 80)}',
  QueueOverflowEvent() => 'queue overflow',
  HookEvent(:final name, :final id) => 'hook $name id=$id',
  UnknownEvent(:final eventId) => 'unknown event $eventId',
};

/// Live feed of every event the main client delivers, with two filters for
/// the chatty kinds (property changes and log lines).
final class EventFeedSection extends StatefulWidget {
  /// Creates the feed bound to [ctx].
  const EventFeedSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<EventFeedSection> createState() => _EventFeedSectionState();
}

class _EventFeedSectionState extends State<EventFeedSection> {
  /// Bounded ring of formatted events; the panel timer redraws it.
  HudEventLog _feed = HudEventLog(_feedCapacity);
  StreamSubscription<MpvEventData>? _subscription;
  bool _hideProperties = true;
  bool _hideLogs = true;

  @override
  void initState() {
    super.initState();
    _subscription = widget.ctx.player.mpv.events.listen(_onEvent);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _onEvent(MpvEventData e) {
    if (_hideProperties && e is PropertyChangeEvent) return;
    if (_hideLogs && e is LogMessageEvent) return;
    _feed.add(e.runtimeType.toString(), describeEvent(e));
  }

  @override
  Widget build(BuildContext context) => DebugSection(
    title: '事件流 (${_feed.items.length})',
    initiallyExpanded: true,
    children: [
      FilterChip(
        label: const Text('隐藏属性变化', style: TextStyle(fontSize: 11)),
        selected: _hideProperties,
        onSelected: (v) => setState(() => _hideProperties = v),
      ),
      FilterChip(
        label: const Text('隐藏日志行', style: TextStyle(fontSize: 11)),
        selected: _hideLogs,
        onSelected: (v) => setState(() => _hideLogs = v),
      ),
      DebugButton('清空事件流', () async {
        setState(() => _feed = HudEventLog(_feedCapacity));
      }),
      SizedBox(
        width: 460,
        height: 220,
        child: ListView(
          reverse: true,
          children: [
            for (final e in _feed.items.reversed)
              Text(
                '${e.time.toIso8601String().substring(11, 23)} '
                '${e.kind}: ${e.message}',
                style: TextStyle(
                  fontSize: 10,
                  color: e.isError
                      ? const Color(0xFFFF6666)
                      : const Color(0xFFAAAAAA),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// Parses a non-negative event id typed by the user.
int _parseEventId(String text) {
  final id = int.tryParse(text);
  if (id == null || id < 0) throw FormatException('not an event id: $text');
  return id;
}

/// Enable and disable mpv event delivery by id, with the names mpv reports.
final class RequestEventSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const RequestEventSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    final names = [
      for (var id = 0; id < _eventIdProbe; id++) '$id=${mpv.eventName(id)}',
    ].join('  ');
    return DebugSection(
      title: 'requestEvent（事件 ID）',
      children: [
        SizedBox(
          width: 460,
          child: Text(names, style: const TextStyle(fontSize: 10)),
        ),
        DebugTextAction(
          hint: '要启用的事件 ID',
          label: '启用',
          onSubmit: (s) => ctx.run('requestEvent $s on', () {
            mpv.requestEvent(_parseEventId(s), enable: true);
          }),
        ),
        DebugTextAction(
          hint: '要禁用的事件 ID',
          label: '禁用',
          onSubmit: (s) => ctx.run('requestEvent $s off', () {
            mpv.requestEvent(_parseEventId(s), enable: false);
          }),
        ),
      ],
    );
  }
}

/// Hook lab. Creates a sub-client, registers hooks on it, and releases each
/// hook after the chosen hold time. A hook that is never continued blocks the
/// operation that raised it, so every hook is released by a timer, and any
/// still pending on close are released before the client is destroyed.
final class HookLabSection extends StatefulWidget {
  /// Creates the lab bound to [ctx].
  const HookLabSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<HookLabSection> createState() => _HookLabSectionState();
}

class _HookLabSectionState extends State<HookLabSection> {
  /// Hold times offered as buttons, in seconds. 0 releases immediately.
  static const _holdChoices = [0, 2, 5];

  Mpv? _client;
  StreamSubscription<MpvEventData>? _subscription;
  int _holdSeconds = 0;

  /// Hooks received but not yet continued, keyed by hook id.
  final _pendingIds = <int>{};
  final _timers = <Timer>[];

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    final client = _client;
    if (client != null) {
      for (final id in _pendingIds) {
        _release(client, id);
      }
    }
    unawaited(_subscription?.cancel());
    client?.dispose();
    super.dispose();
  }

  /// Continues hook [id] on [client]. Guarded because a timer can fire after
  /// the client was closed by a previous action.
  void _release(Mpv client, int id) {
    if (client.isDisposed) return;
    try {
      client.hookContinue(id);
    } on MpvException catch (e) {
      widget.ctx.log.add('error', 'hook_continue($id): $e');
    }
  }

  void _onHook(HookEvent e) {
    final client = _client;
    if (client == null) return;
    widget.ctx.log.add('hook', '${e.name} id=${e.id} hold=${_holdSeconds}s');
    if (_holdSeconds == 0) {
      _release(client, e.id);
      return;
    }
    setState(() => _pendingIds.add(e.id));
    _timers.add(
      Timer(Duration(seconds: _holdSeconds), () {
        if (!mounted) return;
        setState(() => _pendingIds.remove(e.id));
        _release(client, e.id);
      }),
    );
  }

  void _startClient() {
    if (_client != null) return;
    final client = widget.ctx.player.mpv.createClient('dbg-hooks');
    _client = client;
    _subscription = client.events.listen((e) {
      if (e is HookEvent) _onHook(e);
    });
  }

  void _stopClient() {
    final client = _client;
    if (client == null) return;
    for (final id in _pendingIds) {
      _release(client, id);
    }
    unawaited(_subscription?.cancel());
    client.dispose();
    setState(() {
      _client = null;
      _subscription = null;
      _pendingIds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final client = _client;
    return DebugSection(
      title: 'Hook 实验（子 client）',
      children: [
        Text(
          client == null
              ? 'no hook client'
              : 'client ${client.clientName}#${client.clientId} '
                    'pending=${_pendingIds.length}',
          style: const TextStyle(fontSize: 11),
        ),
        DebugButton(
          '启动 client',
          () => ctx.run('createClient', () {
            _startClient();
          }),
        ),
        DebugButton(
          '停止 client',
          () => ctx.run('client dispose', () {
            _stopClient();
          }),
        ),
        for (final hook in const [
          'on_load',
          'on_load_fail',
          'on_preloaded',
          'on_unload',
        ])
          DebugButton(
            '添加 hook $hook',
            () => ctx.run('hookAdd $hook', () {
              final current = _client;
              if (current == null) {
                throw const FormatException('start the hook client first');
              }
              current.hookAdd(hook);
            }),
          ),
        for (final seconds in _holdChoices)
          DebugButton(
            '延迟 ${seconds}s${seconds == _holdSeconds ? ' *' : ''}',
            () async => setState(() => _holdSeconds = seconds),
          ),
      ],
    );
  }
}

/// Log verbosity for mpv's own log lines, plus a wakeup that interrupts a
/// blocked wait in the event loop.
final class LogLevelSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const LogLevelSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) => DebugSection(
    title: '日志级别与唤醒',
    children: [
      for (final level in const [
        'no',
        'fatal',
        'error',
        'warn',
        'info',
        'v',
        'debug',
        'trace',
      ])
        DebugButton(
          '日志级别 $level',
          () => ctx.run('setLogLevel $level', () {
            ctx.player.setLogLevel(level);
          }),
        ),
      DebugButton(
        '唤醒',
        () => ctx.run('wakeup', () {
          ctx.player.mpv.wakeup();
        }),
      ),
    ],
  );
}
