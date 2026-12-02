// Media and output sections of the debug panel: media info and screenshots,
// demuxer cache state, raw track dumps, and the video output controller
// (resize, refresh rate, ICC profile, renderer names).
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_widgets.dart';

/// Media info, screenshots and metadata read-outs.
final class MediaInfoSection extends StatefulWidget {
  /// Creates the media group bound to [ctx].
  const MediaInfoSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<MediaInfoSection> createState() => _MediaInfoSectionState();
}

class _MediaInfoSectionState extends State<MediaInfoSection> {
  /// Text of the last one-shot query (media info, screenshot, save result).
  String _report = '(press a button to query)';

  void _show(String text) => setState(() => _report = text);

  Future<void> _showMediaInfo() async {
    _show(_formatMediaInfo(widget.ctx.player.mediaInfo()));
  }

  Future<void> _showScreenshot() async {
    final shot = await widget.ctx.player.screenshot();
    _show(
      shot == null
          ? 'screenshot: null (no frame yet)'
          : 'screenshot ${shot.width}x${shot.height} stride=${shot.stride} '
                'format=${shot.format} bytes=${shot.data.length}',
    );
  }

  Future<void> _saveScreenshot() async {
    // Timestamped name in the temp dir so repeated presses do not overwrite.
    final file =
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'mpv_kit_debug_${DateTime.now().millisecondsSinceEpoch}.png';
    await widget.ctx.player.screenshotToFile(file);
    _show('saved $file');
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final p = ctx.player;
    final vp = p.videoParams.value;
    final ap = p.audioParams.value;
    return DebugSection(
      title: '媒体信息与截图',
      initiallyExpanded: true,
      children: [
        DebugButton(
          '媒体信息 (mediaInfo)',
          () => ctx.run('mediaInfo', _showMediaInfo),
        ),
        DebugButton('原始截图', () => ctx.run('screenshot', _showScreenshot)),
        DebugButton(
          '截图保存到文件',
          () => ctx.run('screenshotToFile', _saveScreenshot),
        ),
        SizedBox(
          width: 460,
          child: Text(
            'videoParams: ${vp == null ? '-' : '${vp.width}x${vp.height} '
                      '${vp.pixelFormat}'}\n'
            'audioParams: ${ap == null ? '-' : '${ap.format} '
                      '${ap.sampleRate}Hz'}\n'
            'metadata: ${p.metadata.value.length} keys\n'
            'bufferedAhead=${fmtDuration(p.bufferedAhead.value)} '
            'bufferedPosition=${fmtDuration(p.bufferedPosition.value)}\n'
            'decodeWarning=${p.decodeWarning.value ?? '-'}',
            style: const TextStyle(fontSize: 11),
          ),
        ),
        SizedBox(
          width: 460,
          child: Text(_report, style: const TextStyle(fontSize: 11)),
        ),
      ],
    );
  }

  /// One line per field; absent fields print as `-`.
  static String _formatMediaInfo(MpvMediaInfo i) => [
    'path ${i.path ?? '-'}',
    'format ${i.fileFormat ?? '-'} size ${i.fileSize ?? '-'}',
    'duration ${fmtDuration(i.duration)}',
    'video ${i.videoCodec ?? '-'} ${i.width ?? '-'}x${i.height ?? '-'} '
        '${i.fps ?? '-'}fps ${i.pixelFormat ?? '-'} '
        'bitrate=${i.videoBitrate ?? '-'}',
    'hwdec ${i.hwdec ?? '-'}',
    'audio ${i.audioCodec ?? '-'} ${i.audioSampleRate ?? '-'}Hz '
        '${i.audioChannels ?? '-'}ch bitrate=${i.audioBitrate ?? '-'}',
  ].join('\n');
}

/// Demuxer cache read-out parsed from `demuxer-cache-state`, including the
/// seekable ranges the demuxer currently holds.
final class MediaCacheSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const MediaCacheSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final raw = ctx.player.mpv.tryGetProperty('demuxer-cache-state');
    final cache = MpvDemuxerCacheState.fromNode(raw);
    if (cache == null) {
      return const DebugSection(
        title: '解复用缓存',
        children: [Text('demuxer-cache-state 不可用（未加载文件或尚未就绪）')],
      );
    }
    final ranges = [
      for (final r in cache.seekableRanges) '${r.start}-${r.end}',
    ];
    return DebugSection(
      title: '解复用缓存',
      initiallyExpanded: true,
      children: [
        SizedBox(
          width: 460,
          child: Text(
            'totalBytes=${cache.totalBytes} forwardBytes=${cache.forwardBytes}\n'
            'cacheDuration=${cache.cacheDuration} cacheEnd=${cache.cacheEnd}\n'
            'readerPts=${cache.readerPts} rawInputRate=${cache.rawInputRate}\n'
            'eof=${cache.eof} underrun=${cache.underrun} idle=${cache.idle}\n'
            'bofCached=${cache.bofCached} eofCached=${cache.eofCached}\n'
            'seekableRanges=${ranges.isEmpty ? '-' : ranges.join(', ')}',
            style: const TextStyle(fontSize: 11),
          ),
        ),
      ],
    );
  }
}

/// Raw node of every track, as mpv reports it. Track fields the typed model
/// does not cover (for example `demux-*` and `codec-profile`) show up here.
final class TrackDetailsSection extends StatelessWidget {
  /// Creates the section bound to [ctx].
  const TrackDetailsSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final tracks = ctx.player.tracks.value;
    return DebugSection(
      title: '轨道详情（原始数据）(${tracks.length})',
      children: [
        for (final t in tracks)
          SizedBox(
            width: 460,
            child: Text(
              '${t.type.name} #${t.id}: ${fmtValue(t.raw, maxChars: 600)}',
              style: const TextStyle(fontSize: 10),
            ),
          ),
      ],
    );
  }
}

/// Video output controller: the read-only state, resize and refresh entry
/// points, ICC profile loading, and renderer-name parsing. Shows a notice when
/// no controller exists.
final class ControllerSection extends StatelessWidget {
  /// Creates the controller group bound to [ctx].
  const ControllerSection({super.key, required this.ctx});

  /// Shared action context; [DebugContext.video] may be null.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final v = ctx.video;
    if (v == null) {
      return const DebugSection(
        title: '视频控制器（无）',
        children: [Text('没有 MpvVideoController：创建失败或仍在初始化')],
      );
    }
    final override =
        Platform.environment[MpvVideoController.rendererOverrideVariable];
    return DebugSection(
      title: '视频控制器',
      initiallyExpanded: true,
      children: [
        SizedBox(
          width: 460,
          child: Text(
            'textureId=${v.textureId} backend=${v.backend.name} '
            'broken=${v.isBroken}\nreason=${v.reason}\n'
            'renderers=${MpvVideoRenderer.values.map((r) => r.wireName).join(', ')}\n'
            '${MpvVideoController.rendererOverrideVariable}=${override ?? '-'}',
            style: const TextStyle(fontSize: 11),
          ),
        ),
        for (final (w, h) in const [(1280, 720), (1920, 1080), (3840, 2160)])
          DebugButton(
            '设置尺寸 ${w}x$h',
            () => ctx.run('setSize ${w}x$h', () => v.setSize(w, h)),
          ),
        for (final hz in const [60.0, 144.0])
          DebugButton(
            '刷新率 ${hz.toInt()}Hz',
            () => ctx.run(
              'syncDisplayRefreshRate $hz',
              () => v.syncDisplayRefreshRate(hz),
            ),
          ),
        DebugButton(
          '清除 ICC',
          () => ctx.run('setIccProfile null', () => v.setIccProfile(null)),
        ),
        DebugTextAction(
          hint: 'ICC 配置文件路径',
          label: '设置 ICC',
          onSubmit: (path) => ctx.run('setIccProfile $path', () async {
            final bytes = await File(path).readAsBytes();
            await v.setIccProfile(bytes);
          }),
        ),
        DebugButton(
          '解析渲染器名 (tryParse)',
          () => ctx.run('MpvVideoRenderer.tryParse', () {
            ctx.log.add(
              'value',
              'tryParse(gpu-next) = ${MpvVideoRenderer.tryParse('gpu-next')}',
            );
          }),
        ),
      ],
    );
  }
}
