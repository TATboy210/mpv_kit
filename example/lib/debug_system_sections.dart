// System-level sections: client identity, library loading and API version,
// error-code table and deliberate failures, hwdec defaults, the Node codec
// round trip, secure default options, and player dispose hooks.
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_widgets.dart';

/// Client identity and handle. Useful when correlating log lines with clients.
final class IdentitySection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const IdentitySection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    final ns = mpv.timeNs;
    return DebugSection(
      title: '客户端标识',
      initiallyExpanded: true,
      children: [
        SizedBox(
          width: 460,
          child: Text(
            'clientName=${mpv.clientName}\n'
            'clientId=${mpv.clientId}\n'
            'handle=0x${mpv.handle.address.toRadixString(16)}\n'
            'bindings=${mpv.bindings.runtimeType}\n'
            'isDisposed=${mpv.isDisposed}\n'
            'timeNs=$ns (${fmtDuration(Duration(microseconds: ns ~/ 1000))})',
            style: const TextStyle(fontSize: 11),
          ),
        ),
        DebugButton(
          '刷新 (timeNs)',
          () => ctx.run('timeNs', () {
            ctx.log.add('value', 'timeNs=${mpv.timeNs}');
          }),
        ),
      ],
    );
  }
}

/// Which libmpv was loaded, its API version, and how the loader got there.
final class LibrarySection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const LibrarySection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    final (major, minor) = MpvLibrary.apiVersion(mpv.bindings);
    final attempts = [
      for (final e in MpvLibrary.lastOpenAttempts.entries)
        '${e.key}: ${e.value}',
    ];
    return DebugSection(
      title: '库与 API 版本',
      children: [
        SizedBox(
          width: 460,
          child: Text(
            'resolvedPath=${MpvLibrary.resolvedPath ?? '-'}\n'
            'apiVersion=$major.$minor (requires major ${MpvLibrary.requiredMajor})\n'
            'defaultNames=${MpvLibrary.defaultNames.join(', ')}\n'
            'lastOpenAttempts=${attempts.isEmpty ? '(none: first candidate loaded)' : attempts.join(' | ')}',
            style: const TextStyle(fontSize: 11),
          ),
        ),
        DebugButton(
          '输出库信息',
          () => ctx.run('library info', () {
            ctx.log.add('value', 'apiVersion=$major.$minor');
          }),
        ),
      ],
    );
  }
}

/// Table of every MpvError code with libmpv's own text, plus buttons that
/// trigger real failures so the MpvException path can be seen.
final class ErrorsSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const ErrorsSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final mpv = ctx.player.mpv;
    return DebugSection(
      title: '错误码（MpvError 表）',
      children: [
        SizedBox(
          width: 460,
          height: 160,
          child: ListView(
            children: [
              for (final error in MpvError.values)
                Text(
                  '${error.code}  ${error.name}: ${mpv.errorString(error.code)}',
                  style: const TextStyle(fontSize: 10),
                ),
            ],
          ),
        ),
        DebugButton(
          '读取不存在的属性',
          () => ctx.run('getProperty no-such-property', () {
            mpv.getProperty('no-such-property-xyz');
          }),
        ),
        DebugButton(
          '把 volume 设为文本',
          () => ctx.run('setProperty volume "abc"', () {
            mpv.setProperty('volume', 'abc');
          }),
        ),
        DebugButton(
          'setOptionString 非法值',
          () => ctx.run('setOptionString volume=abc', () {
            mpv.setOptionString('volume', 'abc');
          }),
        ),
      ],
    );
  }
}

/// Platform hwdec defaults from hwdec_defaults.dart, with a button to apply
/// the current platform's list to the live player.
final class HwdecSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const HwdecSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final player = ctx.player;
    return DebugSection(
      title: '硬解默认值',
      children: [
        SizedBox(
          width: 460,
          child: Text(
            'platform=${defaultHwdecFor(Platform.operatingSystem)}\n'
            'windows=${defaultHwdecFor('windows')}\n'
            'linux=${defaultHwdecFor('linux')}\n'
            'macos=${defaultHwdecFor('macos')}\n'
            'windows+d3d11=${defaultHwdecForBackend('windows', 'd3d11')}\n'
            'windows+vulkan=${defaultHwdecForBackend('windows', 'vulkan')}\n'
            'hwdec-current=${fmtValue(player.mpv.tryGetProperty('hwdec-current'))}',
            style: const TextStyle(fontSize: 11),
          ),
        ),
        DebugButton(
          '应用平台硬解',
          () => ctx.run(
            'setHardwareDecoding ${defaultHwdecFor(Platform.operatingSystem)}',
            () {
              player.setHardwareDecoding(
                defaultHwdecFor(Platform.operatingSystem),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Sample value used for the Node codec round trip: scalars, a list, and a
/// nested map, covering every type the writer handles.
const _nodeSample = <String, Object?>{
  'name': 'mpv_kit',
  'count': 3,
  'ratio': 0.5,
  'flags': [true, false],
  'nested': {'k': 'v'},
};

/// Round-trips a Dart value through the native mpv_node encoder and decoder
/// (writeNode then readNode) and reports whether the result matches.
final class NodeSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const NodeSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) => DebugSection(
    title: 'Node 编解码 (writeNode / readNode)',
    children: [
      DebugButton(
        '往返编解码示例',
        () => ctx.run('node round trip', () {
          // The native nodes live in the arena and are freed when
          // `using` returns, so the decode happens inside the closure.
          final back = using<Object?>(
            (arena) => readNode(writeNode(_nodeSample, arena)),
          );
          final same =
              fmtValue(back, maxChars: 4000) ==
              fmtValue(_nodeSample, maxChars: 4000);
          ctx.log.add('value', 'round trip equal=$same -> $back');
        }),
      ),
    ],
  );
}

/// The options every Player starts with (`Mpv.secureDefaultOptions`), shown
/// read-only. They turn off config files, scripts, ytdl and default bindings.
final class SecureDefaultsSection extends StatelessWidget {
  /// Creates the section.
  const SecureDefaultsSection({super.key});

  @override
  Widget build(BuildContext context) => DebugSection(
    title: '安全默认选项 (Mpv.secureDefaultOptions)',
    children: [
      SizedBox(
        width: 460,
        child: Text(
          [
            for (final e in Mpv.secureDefaultOptions.entries)
              '${e.key}=${e.value}',
          ].join('\n'),
          style: const TextStyle(fontSize: 11),
        ),
      ),
    ],
  );
}

/// Adds and removes a dispose hook on the player. The hook runs when the
/// player is disposed, so it only logs to the console, not to the panel.
final class DisposeHookSection extends StatefulWidget {
  /// Creates the section bound to [ctx].
  const DisposeHookSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<DisposeHookSection> createState() => _DisposeHookSectionState();
}

class _DisposeHookSectionState extends State<DisposeHookSection> {
  /// Stable instance: removeDisposeHook matches by identity.
  final Future<void> Function() _hook = _onDispose;
  bool _added = false;

  static Future<void> _onDispose() async {
    debugPrint('mpv_kit_example: player dispose hook ran');
  }

  @override
  void dispose() {
    if (_added) widget.ctx.player.removeDisposeHook(_hook);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    return DebugSection(
      title: '销毁 hook (addDisposeHook)',
      children: [
        Text('已注册=$_added', style: const TextStyle(fontSize: 11)),
        DebugButton(
          '添加 hook',
          () => ctx.run('addDisposeHook', () {
            ctx.player.addDisposeHook(_hook);
            setState(() => _added = true);
          }),
        ),
        DebugButton(
          '移除 hook',
          () => ctx.run('removeDisposeHook', () {
            ctx.player.removeDisposeHook(_hook);
            setState(() => _added = false);
          }),
        ),
      ],
    );
  }
}
