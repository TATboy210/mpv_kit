// Playback sections of the debug panel: transport, A-B loop, audio, video
// rendering options, tracks, and playlist/chapters. Each button maps to one
// Player API call. Results reach the log through DebugContext.run.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

import 'debug_widgets.dart';

/// Seek step for the relative seek buttons.
const _seekStep = Duration(seconds: 10);

/// Volume step, in mpv's 0-130 scale.
const _volumeStep = 10.0;

/// Upper bound of mpv's volume scale when boosting.
const _volumeMax = 130.0;

/// Step for audio and subtitle delay buttons.
const _delayStep = Duration(milliseconds: 100);

/// Step for the video colour adjustments (mpv range is -100..100).
const _adjustStep = 10;

/// Chinese label for a colour adjustment, shown on its buttons.
String _adjustLabel(MpvVideoAdjustment adj) => switch (adj) {
  MpvVideoAdjustment.brightness => '亮度',
  MpvVideoAdjustment.contrast => '对比度',
  MpvVideoAdjustment.saturation => '饱和度',
  MpvVideoAdjustment.gamma => '伽马',
  MpvVideoAdjustment.hue => '色调',
};

/// Chinese label for a track type, shown on track buttons.
String _trackTypeLabel(MpvTrackType type) => switch (type) {
  MpvTrackType.video => '视频',
  MpvTrackType.audio => '音频',
  MpvTrackType.sub => '字幕',
  MpvTrackType.unknown => '未知',
};

/// Transport controls, open helpers and playback speed.
final class TransportSection extends StatelessWidget {
  /// Creates the transport group bound to [ctx].
  const TransportSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final p = ctx.player;
    return DebugSection(
      title: '传输与打开',
      initiallyExpanded: true,
      children: [
        DebugTextAction(
          hint: '文件路径或 URL',
          label: '打开',
          onSubmit: (s) => ctx.run('open $s', () => p.open(s)),
        ),
        DebugTextAction(
          hint: '要暂停打开的文件',
          label: '暂停打开',
          onSubmit: (s) =>
              ctx.run('open paused $s', () => p.open(s, play: false)),
        ),
        DebugButton('从 30 秒处重开', () => _reopenAt30s(ctx)),
        DebugButton('播放', () => ctx.run('play', p.play)),
        DebugButton('暂停', () => ctx.run('pause', p.pause)),
        DebugButton('播放/暂停', () => ctx.run('playOrPause', p.playOrPause)),
        DebugButton('停止', () => ctx.run('stop', p.stop)),
        DebugButton(
          '后退 10 秒',
          () => ctx.run(
            'seekRelative -10s',
            () => p.seekRelative(Duration.zero - _seekStep),
          ),
        ),
        DebugButton(
          '前进 10 秒',
          () => ctx.run('seekRelative +10s', () => p.seekRelative(_seekStep)),
        ),
        DebugButton(
          '精确跳到 0 秒',
          () =>
              ctx.run('seek exact 0', () => p.seek(Duration.zero, exact: true)),
        ),
        DebugButton('下一帧', () => ctx.run('frameStep', () => p.frameStep())),
        DebugButton(
          '上一帧',
          () => ctx.run('frameStep back', () => p.frameStep(backward: true)),
        ),
        for (final speed in const [0.5, 1.0, 2.0])
          DebugButton(
            '倍速 x$speed',
            () => ctx.run('speed $speed', () => p.setSpeed(speed)),
          ),
        DebugButton(
          '字幕显示开关',
          () => ctx.run(
            'subtitlesVisible toggle',
            () => p.setSubtitlesVisible(!p.subtitlesVisible.value),
          ),
        ),
        DebugButton(
          '单文件循环 ${p.loopFile.value ? '开' : '关'}',
          () => ctx.run(
            'setLoopFile toggle',
            () => p.setLoopFile(!p.loopFile.value),
          ),
        ),
        DebugButton(
          '列表循环 ${p.loopPlaylist.value ? '开' : '关'}',
          () => ctx.run(
            'setLoopPlaylist toggle',
            () => p.setLoopPlaylist(!p.loopPlaylist.value),
          ),
        ),
      ],
    );
  }

  /// Reopens the current file from 30 s. Does nothing if no file is loaded.
  static Future<void> _reopenAt30s(DebugContext ctx) =>
      ctx.run('open @30s', () async {
        final path = ctx.player.path.value;
        if (path == null) return;
        await ctx.player.open(path, start: const Duration(seconds: 30));
      });
}

/// A-B loop: the markers are kept locally and applied with setAbLoop.
final class AbLoopSection extends StatefulWidget {
  /// Creates the A-B loop group bound to [ctx].
  const AbLoopSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<AbLoopSection> createState() => _AbLoopSectionState();
}

class _AbLoopSectionState extends State<AbLoopSection> {
  Duration? _a;
  Duration? _b;

  Future<void> _setA() async {
    setState(() => _a = widget.ctx.player.position.value);
  }

  Future<void> _setB() async {
    setState(() => _b = widget.ctx.player.position.value);
  }

  Future<void> _clear() async {
    setState(() {
      _a = null;
      _b = null;
    });
    widget.ctx.player.setAbLoop(null, null);
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final p = ctx.player;
    return DebugSection(
      title: 'A-B 循环  (A=${fmtDuration(_a)} B=${fmtDuration(_b)})',
      children: [
        DebugButton('设置 A 为当前位置', () => ctx.run('set A', _setA)),
        DebugButton('设置 B 为当前位置', () => ctx.run('set B', _setB)),
        DebugButton(
          '应用循环',
          () => ctx.run('setAbLoop A B', () => p.setAbLoop(_a, _b)),
        ),
        DebugButton('清除循环', () => ctx.run('clear A-B', _clear)),
      ],
    );
  }
}

/// Volume, mute, audio delay, ReplayGain, audio filters and output device.
final class AudioSection extends StatelessWidget {
  /// Creates the audio group bound to [ctx].
  const AudioSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final p = ctx.player;
    return DebugSection(
      title: '音频',
      children: [
        DebugButton(
          '音量 -10',
          () => ctx.run(
            'setVolume -10',
            () => p.setVolume(
              (p.volume.value - _volumeStep).clamp(0.0, _volumeMax).toDouble(),
            ),
          ),
        ),
        DebugButton(
          '音量 +10',
          () => ctx.run(
            'setVolume +10',
            () => p.setVolume(
              (p.volume.value + _volumeStep).clamp(0.0, _volumeMax).toDouble(),
            ),
          ),
        ),
        DebugButton(
          '静音切换',
          () => ctx.run('setMute', () => p.setMute(!p.muted.value)),
        ),
        DebugButton(
          '音频延迟 -100ms',
          () => ctx.run(
            'audioDelay -100ms',
            () => p.setAudioDelay(p.audioDelay.value - _delayStep),
          ),
        ),
        DebugButton(
          '音频延迟 +100ms',
          () => ctx.run(
            'audioDelay +100ms',
            () => p.setAudioDelay(p.audioDelay.value + _delayStep),
          ),
        ),
        DebugButton(
          '音频延迟归零',
          () => ctx.run('audioDelay 0', () => p.setAudioDelay(Duration.zero)),
        ),
        for (final mode in MpvReplayGain.values)
          DebugButton(
            'ReplayGain ${mode.name}',
            () => ctx.run(
              'setReplayGain ${mode.name}',
              () => p.setReplayGain(mode),
            ),
          ),
        DebugTextAction(
          hint: 'af 滤镜链',
          label: '设置 af',
          onSubmit: (s) =>
              ctx.run('setAudioFilters $s', () => p.setAudioFilters(s)),
        ),
        DebugButton(
          '清除 af',
          () => ctx.run('setAudioFilters null', () => p.setAudioFilters(null)),
        ),
        for (final device in p.audioDevices.value)
          DebugButton(
            '输出设备 ${device.description.isEmpty ? device.name : device.description}',
            () => ctx.run(
              'setAudioDevice ${device.name}',
              () => p.setAudioDevice(device.name),
            ),
          ),
      ],
    );
  }
}

/// Video rendering options: rotation, aspect, deinterlace, hwdec and the
/// colour adjustments. Adjustment values are tracked locally because mpv's
/// setter takes an absolute value and the panel has no getter for them.
final class VideoSection extends StatefulWidget {
  /// Creates the video group bound to [ctx].
  const VideoSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<VideoSection> createState() => _VideoSectionState();
}

class _VideoSectionState extends State<VideoSection> {
  /// Last value sent per adjustment; starts at mpv's neutral 0.
  Map<MpvVideoAdjustment, int> _adjust = {
    for (final a in MpvVideoAdjustment.values) a: 0,
  };

  Future<void> _nudge(MpvVideoAdjustment adj, int delta) async {
    // Clamp to mpv's -100..100 range before sending so the local copy always
    // matches what mpv accepted.
    final next = ((_adjust[adj] ?? 0) + delta).clamp(-100, 100).toInt();
    setState(() => _adjust = {..._adjust, adj: next});
    widget.ctx.player.setVideoAdjustment(adj, next);
  }

  Future<void> _resetAdjustments() async {
    final p = widget.ctx.player;
    setState(() => _adjust = {for (final a in MpvVideoAdjustment.values) a: 0});
    for (final a in MpvVideoAdjustment.values) {
      p.setVideoAdjustment(a, 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctx = widget.ctx;
    final p = ctx.player;
    return DebugSection(
      title: '视频渲染',
      children: [
        for (final degrees in const [0, 90, 180, 270])
          DebugButton(
            '旋转 $degrees°',
            () => ctx.run('setRotation $degrees', () => p.setRotation(degrees)),
          ),
        DebugButton(
          '宽高比 自动',
          () => ctx.run('setAspectRatio null', () => p.setAspectRatio(null)),
        ),
        DebugButton(
          '宽高比 16:9',
          () => ctx.run('setAspectRatio 16:9', () => p.setAspectRatio(16 / 9)),
        ),
        DebugButton(
          '宽高比 4:3',
          () => ctx.run('setAspectRatio 4:3', () => p.setAspectRatio(4 / 3)),
        ),
        DebugButton(
          '去隔行 开',
          () => ctx.run('deinterlace on', () => p.setDeinterlace(true)),
        ),
        DebugButton(
          '去隔行 关',
          () => ctx.run('deinterlace off', () => p.setDeinterlace(false)),
        ),
        for (final mode in const ['auto', 'auto-copy', 'no'])
          DebugButton(
            '硬解 $mode',
            () => ctx.run(
              'setHardwareDecoding $mode',
              () => p.setHardwareDecoding(mode),
            ),
          ),
        for (final adj in MpvVideoAdjustment.values) ...[
          DebugButton(
            '${_adjustLabel(adj)} -$_adjustStep',
            () => ctx.run(
              '${adj.name} -$_adjustStep',
              () => _nudge(adj, -_adjustStep),
            ),
          ),
          Text('${_adjustLabel(adj)}=${_adjust[adj] ?? 0}'),
          DebugButton(
            '${_adjustLabel(adj)} +$_adjustStep',
            () => ctx.run(
              '${adj.name} +$_adjustStep',
              () => _nudge(adj, _adjustStep),
            ),
          ),
        ],
        DebugButton(
          '重置颜色',
          () => ctx.run('reset colour adjustments', _resetAdjustments),
        ),
      ],
    );
  }
}

/// Track selection, track disabling, subtitle file and subtitle delay.
final class TracksSection extends StatelessWidget {
  /// Creates the tracks group bound to [ctx].
  const TracksSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final p = ctx.player;
    return DebugSection(
      title: '轨道与字幕',
      children: [
        for (final t in p.tracks.value)
          DebugButton(
            '${_trackTypeLabel(t.type)} #${t.id}${t.selected ? '*' : ''} '
                    '${t.lang ?? ''} ${t.codec ?? ''}'
                .trim(),
            () => ctx.run(
              'selectTrack ${t.type.name} #${t.id}',
              () => p.selectTrack(t.type, t.id),
            ),
          ),
        DebugButton(
          '关闭视频',
          () => ctx.run(
            'selectTrack video off',
            () => p.selectTrack(MpvTrackType.video, null),
          ),
        ),
        DebugButton(
          '关闭音频',
          () => ctx.run(
            'selectTrack audio off',
            () => p.selectTrack(MpvTrackType.audio, null),
          ),
        ),
        DebugButton(
          '关闭字幕',
          () => ctx.run(
            'selectTrack sub off',
            () => p.selectTrack(MpvTrackType.sub, null),
          ),
        ),
        DebugTextAction(
          hint: '字幕文件或 URL',
          label: '添加字幕',
          onSubmit: (s) => ctx.run('addSubtitle $s', () => p.addSubtitle(s)),
        ),
        DebugTextAction(
          hint: '字幕，不自动选中',
          label: '添加（不选中）',
          onSubmit: (s) => ctx.run(
            'addSubtitle $s select=false',
            () => p.addSubtitle(s, select: false),
          ),
        ),
        DebugButton(
          '字幕延迟 -100ms',
          () => ctx.run(
            'subDelay -100ms',
            () => p.setSubtitleDelay(p.subtitleDelay.value - _delayStep),
          ),
        ),
        DebugButton(
          '字幕延迟 +100ms',
          () => ctx.run(
            'subDelay +100ms',
            () => p.setSubtitleDelay(p.subtitleDelay.value + _delayStep),
          ),
        ),
        DebugButton(
          '字幕延迟归零',
          () => ctx.run('subDelay 0', () => p.setSubtitleDelay(Duration.zero)),
        ),
      ],
    );
  }
}

/// Playlist editing, loop modes and chapter jumps.
final class PlaylistSection extends StatelessWidget {
  /// Creates the playlist group bound to [ctx].
  const PlaylistSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final p = ctx.player;
    return DebugSection(
      title: '播放列表与章节',
      children: [
        DebugTextAction(
          hint: '要追加的 URL',
          label: '追加',
          onSubmit: (s) => ctx.run('add $s', () => p.add(s)),
        ),
        DebugTextAction(
          hint: 'a.mp4;b.mp4（openPlaylist）',
          label: '打开列表',
          onSubmit: (s) => ctx.run(
            'openPlaylist',
            () => p.openPlaylist([
              for (final part in s.split(';'))
                if (part.trim().isNotEmpty) part.trim(),
            ]),
          ),
        ),
        DebugButton('上一个', () => ctx.run('previous', p.previous)),
        DebugButton('下一个', () => ctx.run('next', p.next)),
        DebugButton('随机排序', () => ctx.run('shuffle', p.shufflePlaylist)),
        DebugButton('取消随机', () => ctx.run('unshuffle', p.unshufflePlaylist)),
        DebugButton('移动 0→1', () => ctx.run('move 0 1', () => p.move(0, 1))),
        DebugButton('清空列表', () => ctx.run('clearPlaylist', p.clearPlaylist)),
        for (final (i, entry) in p.playlist.value.indexed) ...[
          DebugButton(
            '#$i${entry.current ? '*' : ''} '
            '${entry.title ?? entry.filename}',
            () => ctx.run('jump $i', () => p.jump(i)),
          ),
          DebugButton('删除 #$i', () => ctx.run('remove $i', () => p.remove(i))),
        ],
        for (final mode in MpvLoopMode.values)
          DebugButton(
            '循环 ${mode.name}',
            () =>
                ctx.run('setLoopMode ${mode.name}', () => p.setLoopMode(mode)),
          ),
        for (final (i, chapter) in p.chapters.value.indexed)
          DebugButton(
            '章节 $i ${chapter.title ?? fmtDuration(chapter.time)}',
            () => ctx.run('setChapter $i', () => p.setChapter(i)),
          ),
        ThumbnailBlock(ctx: ctx),
      ],
    );
  }
}

/// Thumbnail probe block (Phase 34, THMB-09 example half): per-entry
/// three-state cells over the [MpvThumbnails] facade plus the pregenerate
/// driver.
///
/// 应用形态照 D6 app-holds 语义：the block owns the facade instance, the
/// facade constructor stays dormant（构造零副作用——no engine, no
/// subscription, no IO）, the enable toggle calls [MpvThumbnails.start], and
/// both teardown paths（toggle off / page dispose）call [MpvThumbnails.dispose].
/// Entries render from `ctx.player.playlist.value`（no new MpvPlaylistEntry
/// fields — the 2026-12-04 ruling）through the 34-06 three-state widget.
///
/// 整表预生成：adding one entry fires `EntriesAdded`; the facade then warms
/// the new entry at visible priority and background-pregenerates the rest of
/// the table, streaming `{completed, total, failed}` into the progress line.
///
/// 验证分层（THMB-09 逐字）：this block is the human-verification carrier on
/// the local Windows machine — no integration file, no mock. The automated
/// half lives in mpv_kit's `thumbnail_test.dart` (CI three-platform legs).
final class ThumbnailBlock extends StatefulWidget {
  /// Creates the thumbnail block bound to [ctx].
  const ThumbnailBlock({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  State<ThumbnailBlock> createState() => _ThumbnailBlockState();
}

class _ThumbnailBlockState extends State<ThumbnailBlock> {
  /// App-held facade; null until started（app-holds，无 static 单例）.
  MpvThumbnails? _thumbs;

  /// Pregenerate progress subscription, cancelled on every teardown path.
  StreamSubscription<ThumbnailProgress>? _progressSub;

  /// Latest `{completed, total, failed}` reading, shown as a text line.
  String _progress = '';

  /// Cache box for the probe cells（320x180 与兼容包络同档；20 条目 ≈ 4.6 MiB，
  /// 远低于 D2 的 64 MiB LRU 预算）.
  static const _box = (w: 320, h: 180);

  /// Cell display size in logical pixels.
  static const _cellWidth = 96.0;
  static const _cellHeight = 54.0;

  Future<void> _toggle() async {
    if (_thumbs != null) {
      await _teardown();
      return;
    }
    // 构造零副作用：engine 创建与订阅都发生在 start()（裁定收紧点）。
    final thumbs = MpvThumbnails(widget.ctx.player);
    thumbs.start();
    _progressSub = thumbs.progress.listen(
      (p) {
        if (mounted) {
          setState(() {
            _progress = '预生成 ${p.completed}/${p.total}（失败 ${p.failed}）';
          });
        }
      },
    );
    if (mounted) setState(() => _thumbs = thumbs);
  }

  Future<void> _teardown() async {
    await _progressSub?.cancel();
    _progressSub = null;
    final thumbs = _thumbs;
    if (mounted) {
      setState(() {
        _thumbs = null;
        _progress = '';
      });
    }
    await thumbs?.dispose();
  }

  Future<void> _drivePregenerate(String source) => widget.ctx.run(
    '整表预生成驱动 add $source',
    () => widget.ctx.player.add(source),
  );

  @override
  void dispose() {
    // 页面/section 拆除路径（D6 app-holds 的另一半）：app 持有 → app 关闭。
    unawaited(_progressSub?.cancel());
    unawaited(_thumbs?.dispose());
    _thumbs = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final thumbs = _thumbs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DebugButton(
              thumbs == null ? '缩略图 开' : '缩略图 关',
              () => widget.ctx.run('缩略图开关', _toggle),
            ),
            if (_progress.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(_progress, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
        if (thumbs != null) ...[
          DebugTextAction(
            hint: '新条目路径（追加后整表预生成推进）',
            label: '整表预生成',
            onSubmit: _drivePregenerate,
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (i, entry) in widget.ctx.player.playlist.value.indexed)
                _ThumbnailCell(
                  key: ValueKey('thumb-$i-${entry.filename}'),
                  ctx: widget.ctx,
                  facade: thumbs,
                  source: entry.filename,
                  index: i,
                  boxWidth: _box.w,
                  boxHeight: _box.h,
                  cellWidth: _cellWidth,
                  cellHeight: _cellHeight,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One playlist entry's thumbnail cell: resolves the facade provider for
/// [source] and renders the 34-06 three-state widget（loading 占位 / ready
/// `ui.Image` / failure 原因文本）。A tap re-triggers the on-demand fetch —
/// the facade's provider fetch face always carries visible priority, and the
/// engine's in-flight dedup + LRU make a repeat of an already-ready cell
/// cheap（THMB-04/05 语义）。
final class _ThumbnailCell extends StatefulWidget {
  const _ThumbnailCell({
    super.key,
    required this.ctx,
    required this.facade,
    required this.source,
    required this.index,
    required this.boxWidth,
    required this.boxHeight,
    required this.cellWidth,
    required this.cellHeight,
  });

  final DebugContext ctx;
  final MpvThumbnails facade;
  final String source;
  final int index;
  final int boxWidth;
  final int boxHeight;
  final double cellWidth;
  final double cellHeight;

  @override
  State<_ThumbnailCell> createState() => _ThumbnailCellState();
}

class _ThumbnailCellState extends State<_ThumbnailCell> {
  ThumbnailViewState _state = const ThumbnailViewStateLoading();
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(_ThumbnailCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) _resolve();
  }

  /// Resolves a fresh provider instance for the current source. Resolution
  /// itself is the on-demand fetch（provider loadImage → facade fetch at
  /// visible priority）；ImageCache dedups ready cells by key equality.
  void _resolve() {
    final oldStream = _stream;
    final oldListener = _listener;
    final provider = widget.facade.providerFor(
      source: widget.source,
      maxWidth: widget.boxWidth,
      maxHeight: widget.boxHeight,
    );
    final stream = provider.resolve(
      createLocalImageConfiguration(
        context,
        size: Size(widget.cellWidth, widget.cellHeight),
      ),
    );
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (ImageInfo info, bool synchronousCall) {
        // 快照语义：image.dispose 归属 provider/ImageCache 生命周期
        //（Pitfall 11 标准通道），cell 绝不自行 dispose。
        final image = info.image;
        void apply() {
          if (!mounted) return;
          setState(() {
            _state = ThumbnailViewStateReady(
              image: image,
              width: image.width,
              height: image.height,
            );
          });
        }

        if (synchronousCall) {
          // 缓存命中的同步交付发生在 build 相位内——延迟到帧尾重建。
          WidgetsBinding.instance.addPostFrameCallback((_) => apply());
        } else {
          apply();
        }
      },
      onError: (Object error, StackTrace? stackTrace) {
        // 失败零穿透：typed 失败对象原样进快照，widget 显示原因文本。
        final failure = error is MpvThumbnailFailure ? error : null;
        if (!mounted) return;
        setState(() {
          _state = ThumbnailViewStateFailure(
            reason:
                failure?.reason ?? MpvThumbnailFailureReason.corruptOrDrm,
            detail: failure?.detail ?? '$error',
          );
        });
      },
    );
    _listener = listener;
    _stream = stream;
    stream.addListener(listener);
    if (oldStream != null && oldListener != null) {
      oldStream.removeListener(oldListener);
    }
  }

  @override
  void dispose() {
    final stream = _stream;
    final listener = _listener;
    if (stream != null && listener != null) {
      stream.removeListener(listener);
    }
    _stream = null;
    _listener = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => widget.ctx.run(
        '缩略图按需 #${widget.index}',
        () => _resolve(),
      ),
      child: SizedBox(
        width: widget.cellWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            MpvThumbnailView(
              state: _state,
              width: widget.cellWidth,
              height: widget.cellHeight,
            ),
            Text(
              '#${widget.index} '
              '${widget.source.replaceAll('\\', '/').split('/').last}',
              style: const TextStyle(fontSize: 11),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}
