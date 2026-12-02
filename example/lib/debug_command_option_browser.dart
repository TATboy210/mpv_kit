// Catalog-driven browsers for mpv commands and options, plus a typed-options
// demo (MpvOptions constants, generic getOptionValue, MpvOption.check).
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_widgets.dart';

/// Commands the panel refuses to run: `quit` family terminates the core,
/// `run`/`subprocess` spawn external processes, and the watch-later writer
/// modifies user state on disk. Listed so the refusal is visible in the row.
const refusedCommands = {
  'quit',
  'quit-watch-later',
  'run',
  'subprocess',
  'write-watch-later-config',
};

/// Searchable list of every documented command (mpvCommands).
final class CommandBrowser extends StatefulWidget {
  /// Creates the browser bound to [ctx].
  const CommandBrowser({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<CommandBrowser> createState() => _CommandBrowserState();
}

class _CommandBrowserState extends State<CommandBrowser> {
  final _filter = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = filterCatalog(mpvCommands, _query);
    return Column(
      children: [
        CatalogFilter(
          controller: _filter,
          hint: '${mpvCommands.length} 个命令 - 搜索',
          onChanged: (q) => setState(() => _query = q),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => _CommandRow(
              key: ValueKey(items[i].name),
              ctx: widget.ctx,
              entry: items[i],
            ),
          ),
        ),
      ],
    );
  }
}

/// Splits [args] on whitespace and prefixes the command [name]. Empty tokens
/// are dropped so a trailing space does not add an empty argument.
List<String> _tokens(String name, String args) => [
  name,
  for (final token in args.split(RegExp(r'\s+')))
    if (token.isNotEmpty) token,
];

/// One command: arguments in a text field, sent via `command` (list form),
/// `commandString` (single string), or `commandAsync` (cancellable).
final class _CommandRow extends StatefulWidget {
  const _CommandRow({super.key, required this.ctx, required this.entry});

  final DebugContext ctx;
  final MpvCatalogEntry entry;

  @override
  State<_CommandRow> createState() => _CommandRowState();
}

class _CommandRowState extends State<_CommandRow> {
  /// The in-flight async command, so the abort button can cancel it.
  MpvAsyncCommand? _pending;

  /// Starts an async command and logs its result when it completes.
  Future<void> _runAsync(String name, String args) async {
    final command = widget.ctx.player.mpv.commandAsync(_tokens(name, args));
    setState(() => _pending = command);
    try {
      final result = await command.result;
      widget.ctx.log.add('value', 'async $name -> ${fmtValue(result)}');
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final mpv = ctx.player.mpv;
    final name = widget.entry.name;
    final refused = refusedCommands.contains(name);
    return ExpansionTile(
      dense: true,
      tilePadding: const EdgeInsets.symmetric(horizontal: 6),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      title: Text(
        refused ? '$name（已拒绝）' : name,
        style: TextStyle(
          fontSize: 12,
          color: refused ? const Color(0xFFFF8080) : null,
        ),
      ),
      subtitle: Text(
        widget.entry.summary,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10),
      ),
      children: [
        if (refused)
          const Text(
            '此处不提供：该命令会结束核心、执行外部程序或写入用户状态。',
            style: TextStyle(fontSize: 11, color: Color(0xFFFFCC66)),
          )
        else ...[
          DebugTextAction(
            hint: '参数，空格分隔',
            label: '命令',
            onSubmit: (args) => ctx.run('command $name $args', () {
              mpv.command(_tokens(name, args));
            }),
          ),
          DebugTextAction(
            hint: '参数，空格分隔',
            label: '字符串命令',
            onSubmit: (args) => ctx.run('commandString $name $args', () {
              mpv.commandString('$name $args');
            }),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              DebugButton(
                '异步执行（无参数）',
                () => ctx.run('commandAsync $name', () => _runAsync(name, '')),
              ),
              if (_pending != null)
                DebugButton(
                  '中止异步命令',
                  () => ctx.run('abort async $name', () {
                    _pending?.abort();
                  }),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Searchable list of every documented option (mpvOptions), plus a typed demo
/// above it. The list reads and writes through string-typed [MpvOption]s built
/// from the catalog name, because the typed constants in `MpvOptions` cannot
/// be enumerated at runtime.
final class OptionBrowser extends StatefulWidget {
  /// Creates the browser bound to [ctx].
  const OptionBrowser({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<OptionBrowser> createState() => _OptionBrowserState();
}

class _OptionBrowserState extends State<OptionBrowser> {
  final _filter = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = filterCatalog(mpvOptions, _query);
    return Column(
      children: [
        OptionTypedSection(ctx: widget.ctx),
        CatalogFilter(
          controller: _filter,
          hint: '${mpvOptions.length} 个选项 - 搜索',
          onChanged: (q) => setState(() => _query = q),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => _OptionRow(
              key: ValueKey(items[i].name),
              ctx: widget.ctx,
              entry: items[i],
            ),
          ),
        ),
      ],
    );
  }
}

/// Runtime option handle for a catalog name. Its type only decides how
/// [Mpv.getOptionValue] reads the value; a string is the most general choice.
MpvOption<String> _stringOption(String name) =>
    MpvOption<String>(name, MpvOptionType.string);

/// One option: read it as a string, write it as a string, or write it with
/// the typed `setOption` overload.
final class _OptionRow extends StatefulWidget {
  const _OptionRow({super.key, required this.ctx, required this.entry});

  final DebugContext ctx;
  final MpvCatalogEntry entry;

  @override
  State<_OptionRow> createState() => _OptionRowState();
}

class _OptionRowState extends State<_OptionRow> {
  String _shown = '-';

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final mpv = ctx.player.mpv;
    final name = widget.entry.name;
    return ExpansionTile(
      dense: true,
      tilePadding: const EdgeInsets.symmetric(horizontal: 6),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      title: Text(name, style: const TextStyle(fontSize: 12)),
      subtitle: Text(
        widget.entry.summary,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10),
      ),
      children: [
        Text('值: $_shown', style: const TextStyle(fontSize: 11)),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            DebugButton(
              '读取',
              () => ctx.run('getOptionValue $name', () {
                final value = mpv.getOptionValue(_stringOption(name));
                setState(() => _shown = fmtValue(value));
              }),
            ),
          ],
        ),
        DebugTextAction(
          hint: '字符串值',
          label: '按字符串设置',
          onSubmit: (s) => ctx.run('setOptionValue $name', () {
            mpv.setOptionValue(_stringOption(name), s);
          }),
        ),
        DebugTextAction(
          hint: '类型化值：true / 42 / 1.5 / 文本',
          label: '按类型设置',
          onSubmit: (s) => ctx.run('setOption $name', () {
            mpv.setOption(name, parseLooseValue(s));
          }),
        ),
      ],
    );
  }
}

/// Typed option handles with a declared range or choice list. The range and
/// choices are enforced by MpvOption.check before anything reaches mpv.
const _volumeRanged = MpvOption<double>(
  'volume',
  MpvOptionType.real,
  min: 0,
  max: 130,
);

/// Video sync modes accepted by this demo; anything else is rejected locally.
const _videoSyncChoice = MpvOption<String>(
  'video-sync',
  MpvOptionType.choice,
  choices: ['audio', 'display-resample', 'desync'],
);

/// Section with typed reads of [MpvOptions] constants and two validation
/// demos. The demos go through setOptionValue, so the check error is shown.
final class OptionTypedSection extends StatelessWidget {
  /// Creates the typed-options section bound to [ctx].
  const OptionTypedSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    return DebugSection(
      title: '类型化选项 (MpvOptions)',
      children: [
        DebugButton(
          '音量',
          () => ctx.run('read volume', () {
            _logOption(ctx, MpvOptions.volume);
          }),
        ),
        DebugButton(
          '静音',
          () => ctx.run('read mute', () {
            _logOption(ctx, MpvOptions.mute);
          }),
        ),
        DebugButton(
          '倍速',
          () => ctx.run('read speed', () {
            _logOption(ctx, MpvOptions.speed);
          }),
        ),
        DebugButton(
          '缓存秒数',
          () => ctx.run('read cache-secs', () {
            _logOption(ctx, MpvOptions.cacheSecs);
          }),
        ),
        DebugButton(
          '硬解',
          () => ctx.run('read hwdec', () {
            _logOption(ctx, MpvOptions.hwdec);
          }),
        ),
        DebugButton(
          'OSD 级别',
          () => ctx.run('read osd-level', () {
            _logOption(ctx, MpvOptions.osdLevel);
          }),
        ),
        DebugButton(
          '音量 200（范围校验演示）',
          () => ctx.run('setOptionValue volume 200', () {
            // 200 is outside 0..130: expect an ArgumentError from check().
            mpv.setOptionValue(_volumeRanged, 200);
          }),
        ),
        DebugButton(
          '音量 50（合法值）',
          () => ctx.run('setOptionValue volume 50', () {
            mpv.setOptionValue(_volumeRanged, 50);
          }),
        ),
        DebugButton(
          'video-sync bogus（枚举校验演示）',
          () => ctx.run('setOptionValue video-sync bogus', () {
            mpv.setOptionValue(_videoSyncChoice, 'bogus');
          }),
        ),
        DebugButton(
          'video-sync audio（合法值）',
          () => ctx.run('setOptionValue video-sync audio', () {
            mpv.setOptionValue(_videoSyncChoice, 'audio');
          }),
        ),
      ],
    );
  }
}

/// Reads a typed option and logs it. Generic so each `MpvOption<T>` keeps its
/// Dart type through getOptionValue (double, bool, String).
void _logOption<T extends Object>(DebugContext ctx, MpvOption<T> option) {
  final value = ctx.player.mpv.getOptionValue(option);
  ctx.log.add('value', '${option.name} (${option.type.name}) = $value');
}
