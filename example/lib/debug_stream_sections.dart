// Stream and client sections: custom protocols (registerStreamProtocol),
// sub-clients (createClient, weak clients, recursive disposal), and config
// files (loadConfigFile).

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_stream_source.dart';
import 'debug_widgets.dart';

/// Registers the two debug protocols and plays from them. Each protocol can be
/// registered once per core; a second press is rejected by mpv and logged,
/// which is the documented contract.
final class StreamProtocolSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const StreamProtocolSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    final player = ctx.player;
    return DebugSection(
      title: '流协议 (registerStreamProtocol)',
      children: [
        const SizedBox(
          width: 460,
          child: Text(
            '每个核心中，每个协议只能注册一次。内存音：内存中的 WAV；文件：可 seek 的本地路径读取器。',
            style: TextStyle(fontSize: 10, color: Color(0xFFAAAAAA)),
          ),
        ),
        DebugButton(
          '注册 $toneProtocol',
          () => ctx.run('registerStreamProtocol $toneProtocol', () {
            mpv.registerStreamProtocol(toneProtocol, openDebugTone);
          }),
        ),
        DebugButton(
          '播放 $toneProtocol://tone',
          () => ctx.run(
            'open $toneProtocol://tone',
            () => player.open('$toneProtocol://tone'),
          ),
        ),
        DebugButton(
          '注册 $fileProtocol',
          () => ctx.run('registerStreamProtocol $fileProtocol', () {
            mpv.registerStreamProtocol(fileProtocol, openDebugFile);
          }),
        ),
        DebugTextAction(
          hint: '本地文件路径',
          label: '播放文件',
          onSubmit: (path) => ctx.run(
            'open $fileProtocol://$path',
            () => player.open('$fileProtocol://$path'),
          ),
        ),
      ],
    );
  }
}

/// A sub-client that lives beside the main core. Shows name/id, property and
/// command access through the child, weak clients, and recursive disposal.
final class ClientLabSection extends StatefulWidget {
  /// Creates the section bound to [ctx].
  const ClientLabSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<ClientLabSection> createState() => _ClientLabSectionState();
}

class _ClientLabSectionState extends State<ClientLabSection> {
  Mpv? _child;
  bool _weak = false;

  @override
  void dispose() {
    // Disposing a client also disposes everything created from it.
    _child?.dispose();
    super.dispose();
  }

  void _create() {
    if (_child != null) return;
    final child = widget.ctx.player.mpv.createClient('dbg-client', weak: _weak);
    setState(() => _child = child);
  }

  void _destroy() {
    final child = _child;
    if (child == null) return;
    child.dispose();
    setState(() => _child = null);
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final child = _child;
    return DebugSection(
      title: '子 client (createClient)',
      children: [
        Text(
          child == null
              ? 'no child client'
              : 'child ${child.clientName}#${child.clientId} '
                    'disposed=${child.isDisposed}',
          style: const TextStyle(fontSize: 11),
        ),
        DebugButton(
          '弱引用: ${_weak ? '开' : '关'}',
          () async => setState(() => _weak = !_weak),
        ),
        DebugButton(
          '创建子 client',
          () => ctx.run('createClient', () {
            _create();
          }),
        ),
        DebugButton(
          '子 client：读取 volume',
          () => ctx.run('child getProperty volume', () {
            final c = _requireChild(_child);
            ctx.log.add('value', 'child volume = ${c.getProperty('volume')}');
          }),
        ),
        DebugButton(
          '子 client：show-text',
          () => ctx.run('child show-text', () {
            _requireChild(_child)
                .commandString('show-text "hello from a sub-client" 2000');
          }),
        ),
        DebugButton(
          '子 client：设置 osd-level 1',
          () => ctx.run('child setProperty osd-level', () {
            _requireChild(_child).setProperty('osd-level', 1);
          }),
        ),
        DebugButton(
          '子 client：创建嵌套 client',
          () => ctx.run('child createClient (nested)', () {
            final nested = _requireChild(_child).createClient('dbg-nested');
            ctx.log.add(
              'value',
              'nested ${nested.clientName}#${nested.clientId}',
            );
          }),
        ),
        DebugButton(
          '销毁子 client',
          () => ctx.run('child dispose', () {
            _destroy();
          }),
        ),
      ],
    );
  }

  /// Returns [child] or throws a logged [FormatException] when no child
  /// exists yet, so the caller's button reports the precondition.
  Mpv _requireChild(Mpv? child) {
    if (child == null) throw const FormatException('create a child first');
    return child;
  }
}

/// Loads a config file with options and key bindings into the core.
final class ConfigSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const ConfigSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    return DebugSection(
      title: '配置文件 (loadConfigFile)',
      children: [
        DebugTextAction(
          hint: 'mpv.conf 格式的文件路径',
          label: '加载',
          onSubmit: (path) => ctx.run('loadConfigFile $path', () {
            mpv.loadConfigFile(path);
          }),
        ),
      ],
    );
  }
}
