/// `Player` — 面向应用的高层播放器，构建在 [Mpv] 之上。
///
/// Every piece of state is a [MpvState]: a current value plus a change stream,
/// backed by one `mpv_observe_property`. For anything not modelled here use
/// [Player.mpv] directly — the full client API stays available.
library;

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io' show Platform;
import 'dart:math' show min;

import 'package:meta/meta.dart';

import '../core/errors.dart';
import '../core/events.dart';
import '../core/handle_lease.dart';
import '../core/mpv.dart';
import 'hwdec_defaults.dart';
import 'models.dart';
import 'resume_options.dart';

/// 一个随 mpv 属性同步的值。
final class MpvState<T> {
  MpvState._(this._initial) : _value = _initial;

  final T _initial;
  T _value;
  final _controller = StreamController<T>.broadcast(sync: true);

  /// 当前值。
  T get value => _value;

  /// 值变化流（不重放当前值）。
  Stream<T> get stream => _controller.stream;

  void _set(T v) {
    // A late `ShutdownEvent` (or a dispose-ordering race) must not add to a
    // closed controller: that throws into the event loop.
    if (_controller.isClosed || v == _value) return;
    _value = v;
    _controller.add(v);
  }

  void _reset() => _set(_initial);

  Future<void> _close() => _controller.close();
}

/// 高层播放器。
///
/// Commands fall in two groups: playback (open, seek, playlist) and
/// rendering/audio adjustments (delays, filters, image adjustments). Both
/// are thin, documented wrappers over mpv properties and commands, so the
/// behaviour is mpv's own (see `mpv(1)` for each property).
final class Player {
  // OPT_CLI_ALIAS resolves append actions only in mpv's CLI parser. At
  // creation libmpv needs the actual list option, without "-append".
  static const _cliOnlyAliases = {
    'script': 'scripts',
    'script-opt': 'script-opts',
    'sub-file': 'sub-files',
    'audio-file': 'audio-files',
    'cover-art-file': 'cover-art-files',
    'external-file': 'external-files',
  };

  /// 创建播放器。[options] 在 `mpv_initialize` 前生效（如 `hwdec`、`vo`）。
  ///
  /// Defaults: `vo=libmpv` (rendered by mpv_kit_video), a per-platform
  /// zero-copy-first `hwdec` list (see below), `keep-open=yes` (stay on the
  /// last frame at EOF), `idle=yes`.
  ///
  /// `hwdec` 是按平台的有序列表，零拷贝候选在前、`-copy` 条目与
  /// `auto-safe` 在后，见 hwdec_defaults.dart 与 ADR 0006（用户传入的
  /// `hwdec` 始终优先）。Windows 首选 `vulkan`（Vulkan Video 零拷贝，
  /// 4K 60fps 无每帧 GPU→CPU 拷贝），其次 `d3d11va`（D3D11 后端上零拷贝，
  /// Vulkan 后端上无 interop 被跳过）。Vulkan Video 是 Turing/RDNA2 起
  /// 的驱动特性：GTX 960 这类老卡上它会失败，此时落到 `d3d11va-copy` ——
  /// NVDEC/UVD 仍在硬件解码，只是解出的帧拷到系统内存再交给 gpu-next
  /// （每帧 ~12MB 往返，4K30 下 ~370MB/s，远小于软解的 CPU 开销）。
  /// 没有这档，interop 不匹配会让 mpv 静默落回纯软解，4K 必卡。
  /// 最后 `auto-safe` 兜底（无硬解能力时交回 mpv 的保守选择）。
  ///
  /// `hwdec-codecs` 从 mpv 默认列表里去掉 `ffv1`（mpv #18255）：FFmpeg
  /// 的 Vulkan FFV1 hwaccel 生成非法 SPIR-V，驱动复位后 mpv 得到
  /// `VK_ERROR_DEVICE_LOST`。ffv1 是纯帧内无损编码，多线程软解足够。
  /// 其余编码与顺序照抄 native/mpv/video/decode/vd_lavc.c 的
  /// `hwdec_conf` 默认值，player_test 对照运行中 libmpv 的默认值钉住
  /// 这份列表。上游修好该 hwaccel 后删掉此项即回到 mpv 默认；用户可经
  /// [options] 覆盖（例如 `all`）。
  ///
  /// 其余默认项面向 4K/8K 满帧播放（各项含义见行内注释），全部可被
  /// [options] 覆盖：
  /// - `video-sync=audio`（mpv 默认，显式固定）：实测对照中 display-*
  ///   模式与渲染桥的异步发布链不合拍——mpv 按显示相位等 flip，而
  ///   report_swap 由 Flutter 合成器的节奏驱动，两拍对不齐时帧全部
  ///   积压（4060 上 20 秒积压 603 帧）。audio 时钟调度没有这个相位
  ///   约束，同机实测 delayed=0、avdiff 微秒级。display-* 要可用需要
  ///   渲染桥按 display 相位回报 vsync（未来项）。
  /// - `video-timing-offset=0.02`：audio 同步模式的兜底保障——默认
  ///   0.05 会让 render API 客户端被限到 ~20fps（mpv 文档明说）。
  /// - 缓存组：100Mbps（≈12.5MB/s）4K 源默认 150MB 缓冲只有 12 秒，
  ///   放大到 400MB/100MB 回看；`hysteresis-bytes` 治高码率的读停-读停
  ///   抖动；`stream-buffer-size` 从 128KB 提到 4M 减少 IO 粒度。
  /// - `hwdec-extra-frames=6`：auto 恒等于 6（不开插帧时），显式固定
  ///   免受 req_frames 推导影响，4K HEVC/AV1 池稳定。
  /// - `dither=no` / `hdr-compute-peak=no`：目标固定是 SDR 8bit 纹理，
  ///   8bit 蓝噪声抖动视觉无损、HDR peak 检测 pass 无意义（HDR→SDR
  ///   tone-map 仍照做，只是省掉逐帧峰值统计）。mpv #17626 的 gpu-next
  ///   8K HDR 渲染尖峰与掉帧正出在逐帧峰值检测上，这个全局默认已覆盖
  ///   8K；按宽度的逐文件规则只会重写已设好的值（且不得动用户的值），
  ///   故不另加。
  ///
  /// [autoTuneDemuxer] (default true) lets the player resize the demuxer
  /// queue to the frame size of each file (see
  /// [demuxerQueueBudgetForTesting]); pass false to keep the configured
  /// `demuxer-max-bytes` / `demuxer-max-back-bytes` unchanged.
  ///
  /// [resume] (default null, libmpv defaults) configures libmpv's
  /// resume-playback position memory; see [MpvResumeOptions]. Keys in
  /// [options] override the values it produces.
  factory Player({
    Map<String, String> options = const {},
    String? libraryPath,
    bool autoTuneDemuxer = true,
    // Typed resume-playback settings (libmpv position memory). Applied before
    // [options], so an explicit raw option of the same name still wins.
    MpvResumeOptions? resume,
  }) {
    for (final name in options.keys) {
      final option = _cliOnlyAliases[name];
      if (option != null) {
        developer.log(
          'Player ignores the CLI-only alias "$name". '
          'Use "$option" at creation instead.',
          name: 'mpv_kit',
          level: 900,
        );
      }
    }
    final mpv = Mpv.create(
      libraryPath: libraryPath,
      options: {
        'vo': 'libmpv',
        // 按平台的零拷贝优先列表（hwdec_defaults.dart，ADR 0006）。
        'hwdec': platformDefaultHwdec(),
        // mpv #18255：FFmpeg Vulkan FFV1 hwaccel 的着色器让 GPU 掉成
        // VK_ERROR_DEVICE_LOST；ffv1 纯帧内无损，多线程软解足够。其余照抄
        // vd_lavc.c 的 hwdec_conf 默认值。
        'hwdec-codecs': 'h264,vc1,hevc,vp8,vp9,av1,prores,prores_raw,dpx,apv',
        'keep-open': 'yes',
        'idle': 'yes',
        'terminal': 'no',
        // --- 4K/8K 满帧参数包（见上方 doc 注释） ---
        'video-sync': 'audio',
        'video-timing-offset': '0.02',
        'demuxer-max-bytes': '400MiB',
        'demuxer-max-back-bytes': '100MiB',
        'demuxer-hysteresis-bytes': '32MiB',
        'stream-buffer-size': '4MiB',
        // mpv 0.42 changed this from a total count to extra frames beyond
        // what the decoder needs, and made it a choice ("auto" sizes it from
        // the VO's frame retention). "auto" keeps memory bounded and is the
        // upstream default.
        'hwdec-extra-frames': 'auto',
        // 0.42's libcurl backend is on by default when built with FFmpeg
        // 8.1.3. Keep the pre-0.42 network behavior (TLS/proxy/redirect
        // handling) unless the app opts in with --curl-enabled=yes.
        'curl-enabled': 'no',
        'dither': 'no',
        // mpv #17626：gpu-next 逐帧 HDR 峰值检测在 8K HDR 上造成渲染尖峰
        // 与掉帧；这个全局 no 已覆盖 7680 宽以上的源，无需按分辨率另设。
        'hdr-compute-peak': 'no',
        'deband': 'no',
        // Typed resume settings first, so raw [options] override them.
        ...?resume?.toOptions(),
        ...options,
      },
    );
    return Player._(
      mpv,
      autoTuneDemuxer,
      userDecoderThreads: options.containsKey('vd-lavc-threads'),
      userHwdecExtraFrames: options.containsKey('hwdec-extra-frames'),
    );
  }

  /// 包装一个已存在的 [Mpv]（例如测试中使用 `vo=null`）。
  ///
  /// [autoTuneDemuxer] has the same meaning as in [Player.new].
  Player.wrap(Mpv mpv, {bool autoTuneDemuxer = true})
    : this._(mpv, autoTuneDemuxer);

  Player._(
    this.mpv,
    this._demuxerAutoTune, {
    bool userDecoderThreads = false,
    bool userHwdecExtraFrames = false,
  }) {
    mpv.onSourceError = _reportSourceError;
    _bind('pause', paused, (v) => v == true);
    _bind('idle-active', idle, (v) => v == true);
    _bind('eof-reached', completed, (v) => v == true);
    _bind('paused-for-cache', buffering, (v) => v == true);
    _bind('cache-buffering-state', bufferingPercent, (v) => nodeInt(v) ?? 0);
    _bind('seeking', seeking, (v) => v == true);
    // UHD-01: demuxer 队列按帧尺寸自适应（首次知晓 video-params 与分辨率
    // 变化时重算;用户显式设置过则永久让位）。见 _autoTuneDemuxer。
    _subs.add(videoParams.stream.listen(_autoTuneDemuxer));
    // `time-pos` 按渲染帧粒度通知（60Hz 片源即 60 事件/秒），每个事件
    // 都要 node 解码 + broadcast；UI 进度条不需要帧级精度——100ms 节流，
    // 位移 >250ms（seek/拖动）时直通保持跟手。其余 state 保持即时。
    //
    // 节流路径全程零分配（PERF-04）：微秒整数比较替代 Duration 算术，
    // 单调 Stopwatch 替代 DateTime.now()；Duration 只在真正 emit 时构造。
    final posThrottleClock = Stopwatch()..start();
    var lastPosEmitUs = 0;
    _subs.add(
      mpv.observeProperty('time-pos').listen((v) {
        final seconds = v is num ? v.toDouble() : null;
        // 属性不可用（idle/无文件）视作位置 0,与旧行为一致；NaN/Inf 会令
        // 旧路径 round() 抛错,现归零（Phase 3 解析容错的语义）。
        final us = seconds == null || !seconds.isFinite
            ? 0
            : (seconds * 1e6).round();
        final nowUs = posThrottleClock.elapsedMicroseconds;
        final jumped = (us - position._value.inMicroseconds).abs() > 250000;
        if (!jumped && nowUs - lastPosEmitUs < 100000) return;
        lastPosEmitUs = nowUs;
        position._set(Duration(microseconds: us));
      }),
    );
    _bind('duration', duration, (v) => secondsToDuration(v) ?? Duration.zero);
    _bind(
      'demuxer-cache-duration',
      bufferedAhead,
      (v) => secondsToDuration(v) ?? Duration.zero,
    );
    _bind('volume', volume, (v) => (v as num?)?.toDouble() ?? 100);
    _bind('mute', muted, (v) => v == true);
    _bind('speed', speed, (v) => (v as num?)?.toDouble() ?? 1);
    _bind('media-title', title, (v) => v as String?);
    _bind('path', path, (v) => v as String?);
    _bind(
      'track-list',
      tracks,
      (v) => _maps(v).map(MpvTrack.fromNode).toList(),
    );
    _bind('vid', videoTrack, _trackId);
    _bind('aid', audioTrack, _trackId);
    _bind('sid', subtitleTrack, _trackId);
    _bind('sub-text', subtitleText, (v) => v as String? ?? '');
    _bind('sub-visibility', subtitlesVisible, (v) => v != false);
    _bind(
      'sub-delay',
      subtitleDelay,
      (v) => secondsToDuration(v) ?? Duration.zero,
    );
    _bind(
      'audio-delay',
      audioDelay,
      (v) => secondsToDuration(v) ?? Duration.zero,
    );
    _bind(
      'playlist',
      playlist,
      (v) => _maps(v).map(MpvPlaylistEntry.fromNode).toList(),
    );
    _bind('playlist-pos', playlistIndex, (v) => (v as int?) ?? -1);
    _bind(
      'playlist-playing-pos',
      playlistPlayingIndex,
      (v) => nodeInt(v) ?? -1,
    );
    // `inf` / a count / `no` (false): any value but `no` loops.
    _bind('loop-file', loopFile, (v) => v != false && v != 'no');
    _bind('loop-playlist', loopPlaylist, (v) => v != false && v != 'no');
    _bind(
      'chapter-list',
      chapters,
      (v) => _maps(v).map(MpvChapter.fromNode).toList(),
    );
    _bind('chapter', chapter, (v) => nodeInt(v) ?? -1);
    _bind(
      'video-params',
      videoParams,
      (v) => v is Map<String, Object?> ? MpvVideoParams.fromNode(v) : null,
    );
    _bind('hwdec-current', hwdecCurrent, (v) => v as String?);
    _bind(
      'demuxer-cache-time',
      bufferedPosition,
      (v) => secondsToDuration(v) ?? Duration.zero,
    );
    _bind('metadata', metadata, _stringMap);
    _bind(
      'audio-params',
      audioParams,
      (v) => v is Map<String, Object?> ? MpvAudioParams.fromNode(v) : null,
    );
    _bind('audio-device', audioDevice, (v) => v as String? ?? 'auto');
    // 两个来源任一变化都要重算告警（新文件装载/硬解建立/失败回退）。
    _subs.add(videoParams.stream.listen((_) => _updateDecodeWarning()));
    _subs.add(hwdecCurrent.stream.listen((_) => _updateDecodeWarning()));
    // `position`（自定义节流解析）与 `decodeWarning`（派生状态）不走
    // `_bind`，但同样必须在 dispose/ShutdownEvent 时被关闭/重置——
    // 未登记的状态流永远收不到 `done`，是确认的生命周期缺陷。
    _states
      ..add(position)
      ..add(decodeWarning);
    // 播放列表投影：`playlist` 全量快照 diff + `playlist-current-pos` /
    // `playlist-playing-pos` 双位置状态跟踪（实现见
    // _emitPlaylistSnapshotDiff / _onPlaylistCurrentPosChanged /
    // _onPlaylistPlayingPosChanged）。
    _subs.add(playlist.stream.listen(_emitPlaylistSnapshotDiff));
    _subs.add(playlistIndex.stream.listen(_onPlaylistCurrentPosChanged));
    _subs.add(playlistPlayingIndex.stream.listen(_onPlaylistPlayingPosChanged));
    _subs.add(mpv.events.listen(_onEvent));
    _initFileTunes(
      userDecoderThreads: userDecoderThreads,
      userHwdecExtraFrames: userHwdecExtraFrames,
    );
  }

  // --- UHD-01: 帧尺寸自适应的 demuxer 队列预算 ---------------------------

  /// 帧尺寸推导的 demuxer 队列预算(字节)。
  ///
  /// 公式(单测钉死,勿改语义):
  /// ```text
  /// frameBytes = w × h × 1.5                    (YUV420P 规划单位)
  /// fwd = min(400MiB, 64 × frameBytes)          (64 帧读前,pack 上限承袭 v1)
  /// if frameBytes ≥ 32MiB: fwd = min(fwd, 256MiB)   (巨帧条款)
  /// fwd = max(fwd, 150MiB)                      (下限 = mpv 默认值)
  /// back = clamp(fwd / 4, 32MiB, 100MiB)
  /// ```
  ///
  /// 设计目标:4K(12.4MiB/帧)得到与 v1 完全相同的 400MiB/100MiB(零回归
  /// 面);1080p 得到 ≈199MiB——仍覆盖 demuxer-readahead-secs=1s 在 60fps
  /// 下的 ≈187MiB;8K(49.8MiB/帧)命中巨帧条款收缩到 256MiB/64MiB,
  /// 与 633MiB 渲染环 + 解码池合计时约束总提交内存(v1 Phase 4 的 8K
  /// 提交耗尽即源于固定 400/100 与环的叠加,见
  /// docs/perf/2026-10-24-uhd-endurance.md)。
  ///
  /// 下限:demuxer 队列装的是所有流的压缩包而不是原始帧,低分辨率源
  /// (如 640x360 只得 21MiB)配高码率/无损音频时会饿死预读,故不低于
  /// mpv 自身的默认 150MiB。本地文件只预读 `demuxer-readahead-secs`,
  /// 实测队列只占数 MiB,这个下限不增加常驻内存。
  ///
  /// 尺寸未知/非法返回 null(不调参)。
  @visibleForTesting
  static ({int fwd, int back})? demuxerQueueBudgetForTesting(int w, int h) {
    if (w <= 0 || h <= 0) return null;
    const fwdCap = 400 << 20,
        giantThreshold = 32 << 20,
        giantCap = 256 << 20,
        backMin = 32 << 20,
        backMax = 100 << 20,
        fwdFloor = 150 << 20;
    final frameBytes = (w * h * 1.5).round();
    var fwd = 64 * frameBytes;
    if (fwd > fwdCap) fwd = fwdCap;
    if (frameBytes >= giantThreshold && fwd > giantCap) fwd = giantCap;
    if (fwd < fwdFloor) fwd = fwdFloor;
    var back = fwd ~/ 4;
    if (back < backMin) back = backMin;
    if (back > backMax) back = backMax;
    return (fwd: fwd, back: back);
  }

  /// 我们最后一次应用的预算(用户覆盖检测的基准之一);null = 尚未调过。
  ({int fwd, int back})? _lastAppliedBudget;

  /// 构造参数 `autoTuneDemuxer` 的初值；检测到用户覆盖后置 false。
  bool _demuxerAutoTune;

  /// videoParams 变化时按帧尺寸重算 demuxer 队列;用户显式设置过则永久
  /// 让位。绝不抛错进流(调参失败只跳过本次)。
  void _autoTuneDemuxer(MpvVideoParams? params) {
    if (_disposed || !_demuxerAutoTune || params == null) return;
    final w = params.width, h = params.height;
    final budget = demuxerQueueBudgetForTesting(w ?? 0, h ?? 0);
    if (budget == null) return;
    if (_lastAppliedBudget == budget) return; // 同分辨率的重复事件
    // 用户覆盖检测:当前值既不是 pack 默认(400MiB/100MiB)也不是我们上
    // 次设的值,即用户动过 —— 永久停用自适应。
    const packFwd = 400 << 20, packBack = 100 << 20;
    final curFwd = mpv.tryGetProperty('demuxer-max-bytes');
    final curBack = mpv.tryGetProperty('demuxer-max-back-bytes');
    final last = _lastAppliedBudget;
    final ours =
        (curFwd is int) &&
        (curFwd == packFwd || (last != null && curFwd == last.fwd));
    final oursBack =
        (curBack is int) &&
        (curBack == packBack || (last != null && curBack == last.back));
    if (!ours || !oursBack) {
      _demuxerAutoTune = false;
      return;
    }
    try {
      mpv.setProperty('demuxer-max-bytes', budget.fwd);
      mpv.setProperty('demuxer-max-back-bytes', budget.back);
      _lastAppliedBudget = budget;
    } on Object {
      // 调参失败(如 dispose 竞态)只跳过;下一次事件再试。
    }
  }

  // --- 软解线程数：按分辨率限制解码内存 ----------------------------------

  /// 软解线程数(`vd-lavc-threads`)按帧尺寸取值;0 = mpv 自动。
  ///
  /// mpv 的自动值是 min(核数+1, 16),FFmpeg 帧线程每线程多占一帧,于是
  /// 解码内存随核数增长。实测(16 线程 x64,dev.4,软解,AOT,峰值
  /// RSS / 最大解码速度):
  /// ```text
  /// 2160x3840 60fps: 16 线程 484MiB/152fps,8 线程 303MiB/115fps
  /// 1920x1080 25fps: 16 线程 153MiB/634fps,4 线程  82MiB/334fps
  /// ```
  /// 故 1080p 及以下取 4(1080p60 仍有 5 倍余量),4K(4096x2304)及更大
  /// 取 8。8K 曾保持自动(16 线程),dev.6 实测(8K HEVC Main10 50fps,
  /// 16 线程 x64,`hwdec=no`,峰值 RSS / 20 s 内解码推进的片长):
  /// ```text
  /// 16 线程: 3433MiB / 20.56s    12 线程: 2908MiB / 20.06s
  /// 10 线程: 2700MiB / 19.68s     8 线程: 2213MiB / 18.94s
  /// ```
  /// 8K 软解早已是内存带宽瓶颈:12→16 线程只多 2% 吞吐却多占 525MiB,
  /// 8 线程少占 1.2GiB 仅慢约 8%,故 8K 与 4K 同样取 8——软解帧线程数
  /// 是 8K 内存耗尽的主要可控项。永不超过 mpv 自动值,少核机器不会因此
  /// 多开线程。硬解时 mpv 改用 `hwdec-threads`,此值只在回退软解时生效。
  ///
  /// 尺寸未知/非法返回 null(不调参)。
  @visibleForTesting
  static int? decoderThreadsForTesting(int w, int h, int cores) {
    if (w <= 0 || h <= 0) return null;
    final px = w * h;
    final cap = px > 1920 * 1088 ? 8 : 4;
    return min(cap, min(cores + 1, 16));
  }

  /// 我们最后一次设置的线程数;null = 尚未设置(此时 mpv 默认是 0)。
  int? _appliedThreads;
  var _threadTune = false;
  String? _appliedExtraFrames;
  var _extraFramesTune = false;

  /// 本构建上 `hwdec-extra-frames` 的 “auto” 实际取值：0.42 是字符串
  /// `auto`；旧版二进制退回数字 `6`（见 Mpv._optionValueCompat），两者
  /// 语义等价。auto-tune 以它判断“当前仍是 auto 状态”。
  String get _extraFramesAutoValue =>
      mpv.compatOptionFallbacks['hwdec-extra-frames'] ?? 'auto';

  /// 在专用弱子客户端上注册 `on_preloaded` hook:文件已打开、轨道已知、
  /// 解码器尚未创建——`vd-lavc-threads` 只在解码器创建时读取,这是唯一
  /// 能按本文件尺寸生效的时机。独立客户端让本 hook 与用户自己在
  /// [mpv] 上注册的 hook 互不混淆;弱客户端不延长核心寿命,随 [mpv]
  /// 一起销毁。用户以任何方式设过该选项(构造参数或已有核心上的非 0
  /// 值)则不注册。
  /// 文件级默认调参：软解线程数 + 1080p 的 hwdec 额外帧。
  ///
  /// 两者都必须在 `on_preloaded`（解码器创建前）写入；用户显式设置过的
  /// 项永不覆盖。只有一个可调项时也共用同一个弱客户端，避免多注册一个
  /// hook 客户端。
  void _initFileTunes({
    required bool userDecoderThreads,
    required bool userHwdecExtraFrames,
  }) {
    final tuneThreads =
        !userDecoderThreads && mpv.tryGetProperty('vd-lavc-threads') == 0;
    // mpv 0.42 的 `auto` 按 VO 队列推导 surface pool；1080p + 8 槽 ring
    // 下比固定 2 帧多约 50 MiB Working Set（P0 实测）。旧版 libmpv 没有
    // 该选项时 tryGetProperty 返回 null，不注册；退回值（6）语义上等价
    // 于 auto，同样注册调参。
    final tuneExtraFrames =
        !userHwdecExtraFrames &&
        mpv.tryGetProperty('hwdec-extra-frames')?.toString() ==
            _extraFramesAutoValue;
    if (!tuneThreads && !tuneExtraFrames) return;
    try {
      final client = mpv.createClient('mpv_kit_file_tunes', weak: true);
      client.hookAdd('on_preloaded');
      _subs.add(
        client.events.listen((e) {
          if (e is HookEvent) _onPreloaded(client, e);
        }),
      );
      _threadTune = tuneThreads;
      _extraFramesTune = tuneExtraFrames;
    } on MpvException {
      // 无法创建客户端或 hook(旧 libmpv):不调参,行为同 dev.4。
    }
  }

  /// 1080p 及以下固定 2 个额外 hwdec 帧；更高分辨率保留 mpv 的 `auto`。
  static const _hwdecExtraFramesHd = 2;

  void _onPreloaded(Mpv client, HookEvent e) {
    try {
      if (_disposed ||
          (!_threadTune && !_extraFramesTune) ||
          e.name != 'on_preloaded') {
        return;
      }
      var w = 0, h = 0;
      for (final t in _maps(mpv.tryGetProperty('track-list'))) {
        if (t['type'] != 'video' || t['albumart'] == true) continue;
        final tw = nodeInt(t['demux-w']) ?? 0, th = nodeInt(t['demux-h']) ?? 0;
        if (tw * th > w * h) (w, h) = (tw, th);
      }
      if (_threadTune) {
        // 运行中被用户改过(既非默认 0 也非我们上次的值):永久让位。
        final current = mpv.tryGetProperty('vd-lavc-threads');
        if (current != 0 && current != _appliedThreads) {
          _threadTune = false;
        } else {
          final threads = decoderThreadsForTesting(
            w,
            h,
            Platform.numberOfProcessors,
          );
          if (threads != null && threads != current) {
            mpv.setProperty('vd-lavc-threads', threads);
            _appliedThreads = threads;
          }
        }
      }
      if (_extraFramesTune) {
        final raw = mpv.tryGetProperty('hwdec-extra-frames');
        final current = raw?.toString() == _extraFramesAutoValue
            ? null
            : raw?.toString();
        if (current != null && current != _appliedExtraFrames) {
          _extraFramesTune = false; // 运行中被用户改过
        } else {
          final target = w > 0 && h > 0 && w * h <= 1920 * 1088
              ? '$_hwdecExtraFramesHd'
              : _extraFramesAutoValue;
          if (target != raw?.toString()) {
            mpv.setProperty('hwdec-extra-frames', target);
            _appliedExtraFrames = target;
          }
        }
      }
    } on Object {
      // 调参失败只跳过本文件;绝不能卡住加载。
    } finally {
      // 必须放行:未 continue 的 hook 会让加载永远停在这里。
      try {
        client.hookContinue(e.id);
      } on Object {
        // 客户端已随 dispose 销毁:mpv 已自行放行。
      }
    }
  }

  /// 底层 mpv 客户端：完整 client API（任意属性/命令/选项/hook）。
  final Mpv mpv;

  final _subs = <StreamSubscription<Object?>>[];
  final _states = <MpvState<Object?>>[];

  /// One re-read per bound property, used after an event-queue overflow.
  final _resync = <void Function()>[];
  final _errors = StreamController<MpvPlaybackError>.broadcast();
  final _logs = StreamController<LogMessageEvent>.broadcast();
  final _overflows = StreamController<void>.broadcast();
  final _playlistEvents = StreamController<MpvPlaylistEvent>.broadcast();
  final _disposeHooks = <Future<void> Function()>[];
  var _disposed = false;

  // --- Playlist projection baselines -------------------------------------
  // mpv 始终是唯一权威：这里只保存上一帧**全量快照**用于纯 diff，每次
  // `playlist` 更新都整体替换基线，绝不做增量就地修改（Dart 层绝不持有
  // 可变播放列表副本）。
  List<MpvPlaylistEntry> _prevPlaylist = const [];
  int _prevCurrentPos = -1;
  int _prevPlayingPos = -1;

  /// `playlist/N/id` of the entry mpv is currently loading/playing/unloading,
  /// recorded from `start-file` and cleared by its matching `end-file`.
  int? _activePlayingEntryId;

  /// Reason of the most recent `end-file`; consumed by the next
  /// `playlist-playing-pos` change so [MpvPlaylistPlayingChanged] can carry
  /// the accurate [EndFileReason].
  EndFileReason? _lastEndReason;

  // --- Playback state ----------------------------------------------------
  /// Whether playback is paused (`pause`).
  final paused = MpvState<bool>._(true);

  /// Whether no file is loaded (`idle-active`).
  final idle = MpvState<bool>._(true);

  /// Whether the end of the file was reached (`eof-reached`; stays
  /// on the last frame with the default `keep-open=yes`).
  final completed = MpvState<bool>._(false);

  /// Playback waits for the network cache (`paused-for-cache`).
  final buffering = MpvState<bool>._(false);

  /// Cache fill while [buffering], 0–100 (`cache-buffering-state`).
  final bufferingPercent = MpvState<int>._(0);

  /// A seek is in progress (`seeking`).
  final seeking = MpvState<bool>._(false);

  /// Current playback position (`time-pos`).
  final position = MpvState<Duration>._(Duration.zero);

  /// Duration of the current file (`duration`), zero if unknown.
  final duration = MpvState<Duration>._(Duration.zero);

  /// Demuxer cache ahead of the playback position
  /// (`demuxer-cache-duration`).
  final bufferedAhead = MpvState<Duration>._(Duration.zero);

  /// Volume in percent (`volume`), 100 is unchanged.
  final volume = MpvState<double>._(100);

  /// Whether audio is muted (`mute`).
  final muted = MpvState<bool>._(false);

  /// Playback speed factor (`speed`).
  final speed = MpvState<double>._(1);

  /// Title of the current file (`media-title`).
  final title = MpvState<String?>._(null);

  /// Path or URL of the current file (`path`).
  final path = MpvState<String?>._(null);

  // --- Tracks and subtitles ----------------------------------------------
  /// Every track of the current file (`track-list`).
  final tracks = MpvState<List<MpvTrack>>._(const []);

  /// Selected track ids (`vid`/`aid`/`sid`), null when disabled.
  final videoTrack = MpvState<int?>._(null);

  /// Selected audio track id (`aid`), null when disabled.
  final audioTrack = MpvState<int?>._(null);

  /// Selected subtitle track id (`sid`), null when disabled.
  final subtitleTrack = MpvState<int?>._(null);

  /// Text of the current subtitle line (`sub-text`), empty between lines.
  final subtitleText = MpvState<String>._('');

  /// Whether subtitles are shown (`sub-visibility`).
  final subtitlesVisible = MpvState<bool>._(true);

  /// Subtitle delay (`sub-delay`); positive shows them later.
  final subtitleDelay = MpvState<Duration>._(Duration.zero);

  /// Audio delay (`audio-delay`); positive delays audio.
  final audioDelay = MpvState<Duration>._(Duration.zero);

  // --- Playlist and chapters ---------------------------------------------
  /// Playlist entries (`playlist`).
  final playlist = MpvState<List<MpvPlaylistEntry>>._(const []);

  /// Index of the current playlist entry (`playlist-pos`), -1 if none.
  ///
  /// This is the playlist **cursor** (`playlist-current-pos`), not the
  /// actually playing entry — writing `playlist-current-pos` moves it
  /// without switching playback. For the playing window see
  /// [playlistPlayingIndex] and [playlistEvents]
  /// ([MpvPlaylistCurrentChanged] vs [MpvPlaylistPlayingChanged]).
  final playlistIndex = MpvState<int>._(-1);

  /// Index of the entry mpv is loading / playing / unloading
  /// (`playlist-playing-pos`), -1 whenever nothing is inside that
  /// `start-file`..`end-file` window.
  ///
  /// Deliberately distinct from [playlistIndex] (`playlist-pos` mirrors
  /// `playlist-current-pos`), which follows the playlist cursor even while
  /// nothing plays — a paused load or a bare cursor move updates
  /// [playlistIndex] but not this state. See [playlistEvents].
  final playlistPlayingIndex = MpvState<int>._(-1);

  /// Derived playlist change events: full-snapshot diffs of the `playlist`
  /// property ([MpvPlaylistEntriesAdded], [MpvPlaylistEntriesRemoved],
  /// [MpvPlaylistReordered], [MpvPlaylistEntryUpdated]) plus the two
  /// position states distinguished — cursor moves
  /// ([MpvPlaylistCurrentChanged], `playlist-current-pos`) versus actual
  /// playback ([MpvPlaylistPlayingChanged], `playlist-playing-pos`
  /// correlated with `start-file` / `end-file`, carrying the
  /// [EndFileReason] of a preceding end).
  ///
  /// mpv is the only authority: these events are a projection computed by
  /// diffing complete snapshots, never an incrementally maintained list.
  /// Entry ids ([MpvPlaylistEntry.id]) are opaque and valid only for this
  /// [Player] instance's lifetime. The stream is closed on [dispose].
  Stream<MpvPlaylistEvent> get playlistEvents => _playlistEvents.stream;

  /// Whether the current file repeats (`loop-file`).
  final loopFile = MpvState<bool>._(false);

  /// Whether the playlist repeats (`loop-playlist`).
  final loopPlaylist = MpvState<bool>._(false);

  /// Chapters of the current file (`chapter-list`).
  final chapters = MpvState<List<MpvChapter>>._(const []);

  /// Current chapter index, -1 before the first chapter / without chapters.
  final chapter = MpvState<int>._(-1);

  // --- Video -------------------------------------------------------------
  /// Parameters of the decoded video (`video-params`), null without
  /// video.
  final videoParams = MpvState<MpvVideoParams?>._(null);

  /// 实际生效的硬解后端（如 `vulkan`、`d3d11va`），软解时为 null/`no`。
  final hwdecCurrent = MpvState<String?>._(null);

  /// 静默软解告警：>1080p 的视频却没走硬件解码时给出一条人话说明，
  /// 否则 null。Vulkan render context 只能消费 Vulkan hwdec 的帧，
  /// `auto-safe` 尾巴（d3d11va/vaapi…）与它 interop 不匹配时 mpv 初始化
  /// hwdec 失败会**静默**回退软解——4K 吃力、8K 无解，默认只在 mpv 日志
  /// 里可见；这条状态把它变成可观察的。
  final decodeWarning = MpvState<String?>._(null);

  /// Absolute position up to which the demuxer has cached data
  /// (`demuxer-cache-time`); zero when nothing is cached.
  final bufferedPosition = MpvState<Duration>._(Duration.zero);

  // --- Audio -------------------------------------------------------------
  /// 当前文件/流的元数据标签（`metadata`），键名保持文件原样（如
  /// `title`、`artist`、`album`；不同容器的大小写不同，例如 ID3 为
  /// `ARTIST`）。网络电台的 ICY 标题也在这里更新（`icy-title`）。
  final metadata = MpvState<Map<String, String>>._(const {});

  /// Decoded audio format (`audio-params`), null without audio.
  final audioParams = MpvState<MpvAudioParams?>._(null);

  /// Audio output devices of the active audio driver
  /// (`audio-device-list`).
  ///
  /// Observed from the first access only: listing devices starts the audio
  /// drivers' hotplug monitoring, which players that never show a device
  /// picker should not pay for.
  late final MpvState<List<MpvAudioDevice>> audioDevices = () {
    final state = MpvState<List<MpvAudioDevice>>._(const []);
    if (_disposed) {
      // A first read after teardown hands out a state that no dispose pass
      // can reach (it is never registered in _states), so close it here.
      unawaited(state._close());
      return state;
    }
    _bind(
      'audio-device-list',
      state,
      (v) => _maps(v).map(MpvAudioDevice.fromNode).toList(),
    );
    return state;
  }();

  /// Demuxer cache state (`demuxer-cache-state`): bytes queued, buffered
  /// duration and seekable ranges; null while no file is loaded.
  ///
  /// Observed from the first access only: mpv updates it several times a
  /// second during playback, which players without a cache display should
  /// not pay for.
  late final MpvState<MpvDemuxerCacheState?> demuxerCacheState = () {
    final state = MpvState<MpvDemuxerCacheState?>._(null);
    if (_disposed) {
      // Same as audioDevices: unreachable by dispose, so close it here.
      unawaited(state._close());
      return state;
    }
    _bind('demuxer-cache-state', state, MpvDemuxerCacheState.fromNode);
    return state;
  }();

  /// Selected audio output device (`audio-device`), `auto` by default.
  final audioDevice = MpvState<String>._('auto');

  /// Files that failed to load (`end-file` with reason `error`).
  ///
  /// Also carries stream-source-level failures (a registered
  /// [MpvStreamSource] whose open/read/seek/close threw, with the original
  /// exception type and message embedded in [MpvPlaybackError.message]) and
  /// property-observation/parse failures (OBS-01/OBS-02). A source-level
  /// open/read failure is additionally reported as a playback-level
  /// `end-file` error; a seek failure surfaces without ending playback.
  Stream<MpvPlaybackError> get errors => _errors.stream;

  /// mpv log messages at or above the level set with [setLogLevel].
  Stream<LogMessageEvent> get logs => _logs.stream;

  /// Fires when mpv's event queue for this client overflowed
  /// (`MPV_EVENT_QUEUE_OVERFLOW`).
  ///
  /// mpv then dropped discrete events such as `start-file`/`end-file`,
  /// hooks and client messages; property values ([MpvState]s) and pending
  /// command replies are not lost, and the [Player] re-reads every bound
  /// property when this fires so the state is current again. Treat event
  /// history since the previous notification as incomplete. Log messages
  /// have their own buffer and drop there (oldest first) without this
  /// event.
  Stream<void> get eventQueueOverflows => _overflows.stream;

  // --- Opening -----------------------------------------------------------

  /// 打开媒体（替换当前播放）。[options] are per-file options (e.g.
  /// `{'sub-file': path}`), [start] the initial position.
  ///
  /// **D-01 decision — `open` keeps replace semantics.** The previous
  /// playlist is cleared and exactly this file plays. mpv's default
  /// `autocreate-playlist=no` is left untouched, so opening a local file
  /// never silently expands into its sibling files. To opt into that mpv
  /// behaviour, pass the existing option:
  /// `Player(options: {'autocreate-playlist': 'same'})` (or `'filter'`).
  /// There is deliberately no separate API parameter for it: it is an mpv
  /// option already reachable through the existing [options] map, and a
  /// dedicated parameter would grow the frozen public surface without adding
  /// capability.
  ///
  /// Asynchronous ordering contract: the returned [Future] completes once
  /// mpv **accepts** the `loadfile` command, not when the file starts
  /// playing and not when the `playlist` property has settled.
  Future<void> open(
    String url, {
    bool play = true,
    Duration? start,
    Map<String, String>? options,
  }) async {
    mpv.setProperty('pause', !play);
    await mpv.commandAsync({
      // 0.42 client API 2.6: the canonical key is "_name"; "name" is still
      // accepted, but "_name" avoids colliding with a command argument named
      // "name".
      '_name': 'loadfile',
      'url': url,
      'flags': 'replace',
      if (start != null || options != null)
        'options': {...?options, if (start != null) 'start': _seconds(start)},
    }).result;
  }

  /// Replaces the playlist with [urls] and starts playing [startIndex].
  ///
  /// Every entry is submitted before the first reply is awaited, so mpv can
  /// coalesce the `playlist` property notification instead of the drain
  /// reparsing the whole list once per URL (the previous O(N^2) pattern).
  /// If one append fails, the later entries are already queued (unlike a
  /// per-URL await); the first error is still thrown. This method does not
  /// wait for the `playlist` property to settle.
  ///
  /// **Playlist files (`m3u`/`pls`)**: passing a single playlist file path,
  /// e.g. `openPlaylist([m3uPath])`, appends it as one entry and starts it;
  /// mpv then expands it through a demuxer redirect (`EndFileReason.redirect`)
  /// into its entries — the playlist grows to the file's contents and the
  /// original single entry disappears (observable as
  /// [MpvPlaylistEntriesRemoved] + [MpvPlaylistEntriesAdded] on
  /// [playlistEvents]). The alternative is the raw
  /// `mpv.command(['loadlist', m3uPath, 'replace'])`, which parses the list
  /// directly and avoids the redirect bounce; the redirect form keeps
  /// `playlist-path` provenance on the entries and works with the same code
  /// path as any media open. Note:
  ///  - HLS `.m3u8` is a *streaming* format, not a playlist: `open` it as a
  ///    single (streaming) entry; `loadlist` on it is wrong.
  ///  - Playlist files are assumed UTF-8 (mpv's own behaviour).
  ///  - Relative entry paths resolve against the playlist file's directory
  ///    for local files. Through a `custom://` stream bridge mpv cannot
  ///    resolve relative paths — convert them to absolute URLs in Dart.
  Future<void> openPlaylist(
    List<String> urls, {
    int startIndex = 0,
    bool play = true,
  }) async {
    if (urls.isEmpty) {
      stop();
      return;
    }
    RangeError.checkValidIndex(startIndex, urls, 'startIndex');
    mpv.setProperty('pause', !play);
    // `stop` clears the playlist; appended entries do not start playback
    // on their own, so the chosen entry is started explicitly.
    mpv.command(['stop']);
    final appends = <Future<Object?>>[];
    try {
      for (final url in urls) {
        appends.add(mpv.commandAsync(['loadfile', url, 'append']).result);
      }
    } on Object {
      for (final f in appends) {
        f.ignore();
      }
      rethrow;
    }
    await Future.wait(appends);
    mpv.command(['playlist-play-index', startIndex]);
  }

  /// 追加到播放列表末尾。
  Future<void> add(String url) =>
      mpv.commandAsync(['loadfile', url, 'append']).result;

  // --- Transport ---------------------------------------------------------
  /// Resumes playback.
  void play() => mpv.setProperty('pause', false);

  /// Pauses playback.
  void pause() => mpv.setProperty('pause', true);

  /// Toggles pause.
  void playOrPause() => mpv.command(['cycle', 'pause']);

  /// Stops playback and clears the playlist (`stop`).
  void stop() => mpv.command(['stop']);

  /// 跳转到绝对位置；[exact] 为 true 时逐帧精确（较慢）。
  Future<void> seek(Duration to, {bool exact = false}) => mpv.commandAsync([
    'seek',
    _seconds(to),
    exact ? 'absolute+exact' : 'absolute+keyframes',
  ]).result;

  /// Seeks by [delta] relative to the current position.
  Future<void> seekRelative(Duration delta, {bool exact = false}) =>
      mpv.commandAsync([
        'seek',
        _seconds(delta),
        exact ? 'relative+exact' : 'relative',
      ]).result;

  /// Steps one frame forward (pauses), or backward with [backward].
  void frameStep({bool backward = false}) =>
      mpv.command([backward ? 'frame-back-step' : 'frame-step']);

  /// Loops between [a] and [b] (`ab-loop-a`/`ab-loop-b`); null clears a
  /// point.
  void setAbLoop(Duration? a, Duration? b) {
    mpv.setProperty('ab-loop-a', a == null ? 'no' : _seconds(a));
    mpv.setProperty('ab-loop-b', b == null ? 'no' : _seconds(b));
  }

  // --- Playlist ----------------------------------------------------------
  /// Inserts [url] at playlist [index] (`loadfile` with `insert-at` or
  /// `insert-at+play`).
  ///
  /// When [play] is `false` (the default), this does not start playback even if
  /// the playlist was previously empty, and inserting while playing does not
  /// interrupt the current entry. When [play] is `true` and nothing is
  /// currently playing, mpv immediately starts playing [url] (even if other
  /// entries were already queued).
  ///
  /// Per mpv's `loadfile` specification, a negative [index] or one past the end
  /// of the playlist appends the entry to the end.
  ///
  /// The returned [Future] completes once mpv accepts the command, not when the
  /// resulting `playlist` property update has been observed.
  Future<void> insertAt(int index, String url, {bool play = false}) =>
      mpv.commandAsync([
        'loadfile',
        url,
        play ? 'insert-at+play' : 'insert-at',
        index,
      ]).result;

  /// Inserts [url] immediately after the current playlist entry (`loadfile`
  /// with `insert-next` or `insert-next+play`).
  ///
  /// When [play] is `false` (the default), this does not start playback while
  /// idle and does not interrupt active playback. When [play] is `true` and
  /// nothing is currently playing, mpv immediately starts playing [url].
  ///
  /// The returned [Future] completes once mpv accepts the command, not when the
  /// resulting `playlist` property update has been observed.
  Future<void> insertNext(String url, {bool play = false}) => mpv.commandAsync([
    'loadfile',
    url,
    play ? 'insert-next+play' : 'insert-next',
  ]).result;

  /// Inserts [url] immediately before the current playlist entry.
  ///
  /// mpv 0.42 has no dedicated previous-insertion flag; this reads the live
  /// `playlist-current-pos` property, clamps missing or negative values (such
  /// as an empty playlist) to `0`, and submits `loadfile` with `insert-at` (or
  /// `insert-at+play` when [play] is `true`).
  ///
  /// When [play] is `false` (the default), this does not start playback while
  /// idle and does not interrupt active playback. When [play] is `true` and
  /// nothing is currently playing, mpv immediately starts playing [url].
  ///
  /// The returned [Future] completes once mpv accepts the command, not when the
  /// resulting `playlist` property update has been observed.
  Future<void> insertPrevious(String url, {bool play = false}) {
    final cur = nodeInt(mpv.tryGetProperty('playlist-current-pos'));
    final target = cur == null || cur < 0 ? 0 : cur;
    return mpv.commandAsync([
      'loadfile',
      url,
      play ? 'insert-at+play' : 'insert-at',
      target,
    ]).result;
  }

  /// Appends [url] to the end of the playlist (`loadfile` with `append+play`).
  ///
  /// If nothing is currently playing (even if the playlist already contains
  /// queued entries), mpv immediately starts playing [url]. If playback is
  /// already active, [url] is appended without interrupting the current entry.
  ///
  /// The returned [Future] completes once mpv accepts the command, not when the
  /// resulting `playlist` property update has been observed.
  Future<void> appendPlay(String url) =>
      mpv.commandAsync(['loadfile', url, 'append+play']).result;

  /// Plays the next playlist entry.
  void next() => mpv.command(['playlist-next']);

  /// Plays the previous playlist entry.
  void previous() => mpv.command(['playlist-prev']);

  /// Plays playlist entry [index] (`playlist-play-index`).
  ///
  /// Even when [index] is the entry already playing, mpv deterministically
  /// restarts it from the beginning (unlike writing `playlist-pos`, which
  /// may not restart). Pass -1 to stop with an empty playlist.
  void jump(int index) => mpv.command(['playlist-play-index', index]);

  /// Moves playlist entry [from] to position [to] (`playlist-move`).
  ///
  /// **`playlist-move` paradox** (mpv's own documentation): [to] names the
  /// *target entry*, not the final index. When [from] < [to], the moved
  /// entry paradoxically lands at [to] - 1 — it is inserted *before* the
  /// entry that was at [to]. With `[A, B, C, D]`:
  ///
  /// - `move(0, 2)` -> `[B, A, C, D]` (A lands at index 1, not 2)
  /// - `move(0, 1)` -> `[A, B, C, D]` (adjacent forward move is a no-op)
  /// - `move(0, 4)` -> `[B, C, D, A]` (moving to the end: pass `to ==
  ///   length`; `move(0, 3)` would land A at index 2, before D)
  /// - `move(2, 0)` -> `[C, A, B, D]` (backwards lands exactly at [to])
  /// - `move(1, 0)` -> `[B, A, C, D]` (adjacent backward move swaps)
  ///
  /// The pure model of these semantics is
  /// [applyPlaylistMoveForTesting]; assert UI logic against it, or observe
  /// the resulting order through [playlistEvents] ([MpvPlaylistReordered]).
  /// The command resolves when mpv accepts it, not when the order has been
  /// observed.
  void move(int from, int to) => mpv.command(['playlist-move', from, to]);

  /// Removes playlist entry [index].
  void remove(int index) => mpv.command(['playlist-remove', index]);

  /// Removes the playlist entry with [id] (`playlist/N/id`), racing mpv's
  /// own playlist changes safely.
  ///
  /// mpv has no id-taking `playlist-remove` form, so this resolves
  /// [id] -> index from an ordered live `playlist` snapshot (see below),
  /// re-checks `playlist/<index>/id` immediately before sending the command,
  /// and re-reads the live snapshot afterwards to verify the removal and to
  /// reconcile the Dart projection ([playlist], [playlistIndex],
  /// [playlistPlayingIndex]) with mpv.
  ///
  /// Concurrent mpv changes (eof advancing to the next entry, an
  /// `end-file(redirect)` rewriting the list mid-flight,
  /// `--autocreate-playlist` expansion, coalesced property notifications) and
  /// stale or foreign ids — ids are opaque and only valid for this player's
  /// lifetime, never across instances or sessions — never throw: every
  /// mismatch reconciles from the fresh live snapshot and returns `false`.
  ///
  /// Ordered against the caller's own writes. A synchronous property read is
  /// a lock request, which mpv serves before the head of its dispatch queue
  /// (`misc/dispatch.c:283-286`), so it runs ahead of the async playlist
  /// writes this caller queued earlier and never awaited — the usual way
  /// [insertAt] and [add] are used. The call therefore opens with one such
  /// read, which only tells whether [id] exists at all, and takes the index
  /// from one async property read instead: queued like those writes and
  /// served after every one of them, it resolves against a list that already
  /// holds the caller's un-awaited writes. The per-index re-check and the
  /// `playlist-remove` command are then sent in one synchronous stretch, and
  /// the single bounded retry resolves its index the same way.
  ///
  /// Honest removal limit: the ordered read covers only the writes that were
  /// queued before this call. A write queued after it is not covered: if it
  /// lands between the ordered read's reply and the re-check, the re-check
  /// catches a shifted target and the call returns `false`; if it lands
  /// between the re-check and the command — as can a concurrent rewrite
  /// such as a redirect expansion or another client's `stop` + `open` — the
  /// command can still remove whichever entry shifted into [index], and mpv
  /// offers no way to close that window. Two guards shrink the blast
  /// radius — after the command, any *other* known id vanishing from the
  /// live playlist downgrades the result to a benign `false` (collateral
  /// detection), and the projection converges to mpv's truth either way —
  /// but "the wrong entry is never touched" is not an absolute promise.
  /// `true` therefore means: [id] is gone afterwards *and* no other known
  /// entry vanished with it. At most one bounded retry is made, so a
  /// pathological core can never loop here. Calling this on a disposed
  /// [Player] throws [StateError] like every other command (the synchronous
  /// first read checks that); a dispose that races the rest of the call
  /// turns it into a benign `false` instead.
  ///
  /// Asynchronous ordering contract: the returned [Future] completes only
  /// after one ordered property reply (the snapshot read), mpv's acceptance
  /// of the command, and the post-removal live verification — later than
  /// [insertAt]/[add], which resolve on acceptance alone, because ordering
  /// against the caller's earlier writes and verifying the result are the
  /// point of this method.
  Future<bool> removeById(int id) async {
    final first = _readLivePlaylistSnapshot();
    if (first == null) {
      // The live read failed benignly (an exotic property error): converge
      // the projection and report the miss without ever removing blindly.
      _reconcileFromLive();
      return false;
    }
    var index = _indexOfPlaylistId(first, id);
    var knownIds = _livePlaylistIds(first);
    if (index < 0) {
      // Unknown id (never existed, already gone, or another instance's):
      // benign — converge the projection and report false.
      _reconcileFromLive();
      return false;
    }
    // Ordered snapshot. The first read above is a lock request, served
    // before the queue head (misc/dispatch.c:283-286), so it ran ahead of
    // the playlist writes the caller queued before this call and never
    // awaited. This read is an async item on the same client queue, which
    // appends at the tail and serves from the head (misc/dispatch.c:142-147),
    // so it lands behind every async item already queued and resolves
    // id -> index against the list those writes produced.
    final ordered = await _readOrderedPlaylistSnapshot();
    if (ordered == null || _disposed || mpv.isDisposed) {
      // Benign read failure, or dispose raced the in-flight read: before
      // the reply, which fails the pending request, or after it, from a
      // synchronous events listener inside the same drain. Nothing is sent
      // to a dead handle.
      _reconcileFromLive();
      return false;
    }
    index = _indexOfPlaylistId(ordered, id);
    knownIds = _livePlaylistIds(ordered);
    if (index < 0) {
      // A write queued ahead of the ordered read removed the entry: benign.
      _reconcileFromLive();
      return false;
    }
    // No await from the reply to the enqueue: the per-index re-check and
    // the command share one synchronous stretch. A mismatch means a write
    // was enqueued while the ordered read was in flight and moved the
    // entry: benign miss, not attempted again.
    if (_tryReadPlaylistId(index) != id) {
      _reconcileFromLive();
      return false;
    }
    final outcome = await _playlistRemoveIndex(index, id, knownIds);
    if (outcome.gone) return true;
    if (outcome.accepted) {
      // mpv accepted the removal but the result is not clean — [id] is
      // still in the list, or another known entry vanished with the same
      // command (a concurrent write landed after the ordered snapshot:
      // between the re-check and the command, or one that only removed a
      // different entry). Stop immediately — never loop — and report the
      // benign miss; the projection already converged inside
      // _playlistRemoveIndex.
      return false;
    }
    // The command failed benignly (an MpvException, or dispose raced the
    // in-flight command). One bounded retry from an ordered snapshot, so
    // the same ordering invariant holds as for the first attempt, only if
    // the id survived the race.
    if (_disposed || mpv.isDisposed) return false;
    final retrySnapshot = await _readOrderedPlaylistSnapshot();
    // Same liveness clause as after the first ordered read: the reply may
    // have been followed by a dispose before this continuation ran.
    if (retrySnapshot == null || _disposed || mpv.isDisposed) {
      _reconcileFromLive();
      return false;
    }
    final retryIndex = _indexOfPlaylistId(retrySnapshot, id);
    if (retryIndex < 0) {
      // mpv removed the entry during the race: benign.
      _reconcileFromLive();
      return false;
    }
    if (_tryReadPlaylistId(retryIndex) != id) {
      _reconcileFromLive();
      return false;
    }
    return (await _playlistRemoveIndex(
      retryIndex,
      id,
      _livePlaylistIds(retrySnapshot),
    )).gone;
  }

  /// Removes every entry except the one playing.
  void clearPlaylist() => mpv.command(['playlist-clear']);

  /// Shuffles the playlist (`playlist-shuffle`); [unshufflePlaylist]
  /// restores the original order. Emits [MpvPlaylistReordered] on
  /// [playlistEvents] once the new order is observed.
  void shufflePlaylist() => mpv.command(['playlist-shuffle']);

  /// Restores the order from before the most recent [shufflePlaylist].
  ///
  /// mpv's unshuffle is a **single-step restore** backed by one saved
  /// snapshot: only the last shuffle is undone. Calling it without a prior
  /// shuffle, or a second time after a successful restore, has no effect
  /// (it does not toggle between two orders).
  void unshufflePlaylist() => mpv.command(['playlist-unshuffle']);

  /// Repeats the current file (`loop-file`; `inf`, not a repeat count).
  ///
  /// Three-concept mapping: [MpvLoopMode.none]/[MpvLoopMode.file] here ↔
  /// `loop-file` in mpv ↔ media_kit's `PlaylistMode.none`/`single`. There is
  /// no high-level wrapper for count-based looping (`loop-playlist=N` /
  /// `loop-file=N`); set it directly via `mpv.setProperty('loop-file', N)`
  /// when needed.
  void setLoopFile(bool loop) =>
      mpv.setProperty('loop-file', loop ? 'inf' : 'no');

  /// Sets [loopFile] / [loopPlaylist] at once (media_kit's PlaylistMode).
  ///
  /// Mapping: [MpvLoopMode.none] -> both off, [MpvLoopMode.file] ->
  /// `loop-file=inf` (a looping file takes precedence in [loopMode]),
  /// [MpvLoopMode.playlist] -> `loop-playlist=inf`. Direct counterpart of
  /// media_kit's `setPlaylistMode`.
  void setLoopMode(MpvLoopMode mode) {
    setLoopFile(mode == MpvLoopMode.file);
    setLoopPlaylist(mode == MpvLoopMode.playlist);
  }

  /// Current loop mode, derived from [loopFile] and [loopPlaylist]
  /// (a looping file takes precedence). See [setLoopMode] for the
  /// media_kit/mpv mapping and [setLoopPlaylist] for the count-based
  /// caveat.
  MpvLoopMode get loopMode => loopFile.value
      ? MpvLoopMode.file
      : loopPlaylist.value
      ? MpvLoopMode.playlist
      : MpvLoopMode.none;

  /// Repeats the whole playlist (`loop-playlist`; `inf`, not a repeat
  /// count — map of media_kit's `PlaylistMode.loop`). For
  /// `loop-playlist=N` set the property directly via `mpv.setProperty`.
  void setLoopPlaylist(bool loop) =>
      mpv.setProperty('loop-playlist', loop ? 'inf' : 'no');

  /// Seeks to chapter [index].
  void setChapter(int index) => mpv.setProperty('chapter', index);

  // --- Audio -------------------------------------------------------------
  /// Sets the volume in percent (100 is unchanged).
  void setVolume(double v) => mpv.setProperty('volume', v);

  /// Mutes or unmutes audio.
  void setMute(bool m) => mpv.setProperty('mute', m);

  /// Sets the playback speed factor.
  void setSpeed(double s) => mpv.setProperty('speed', s);

  /// Positive values delay audio relative to video.
  void setAudioDelay(Duration d) => mpv.setProperty('audio-delay', _sec(d));

  /// Sends audio to [device], a name from [audioDevices] (`auto` follows
  /// the system default). Takes effect immediately.
  void setAudioDevice(String device) =>
      mpv.setPropertyString('audio-device', device);

  /// Applies ReplayGain tags of the file (`replaygain`).
  void setReplayGain(MpvReplayGain mode) =>
      mpv.setPropertyString('replaygain', mode.value);

  /// Audio filter chain in mpv `--af` syntax (e.g. an equalizer
  /// `lavfi=[superequalizer=...]`); null or empty removes all filters.
  void setAudioFilters(String? filters) =>
      mpv.setPropertyString('af', filters ?? '');

  // --- Tracks and subtitles ----------------------------------------------

  /// 选择轨道；传 null 关闭该类型（`no`）。
  void selectTrack(MpvTrackType type, int? id) =>
      mpv.setProperty(switch (type) {
        MpvTrackType.video => 'vid',
        MpvTrackType.audio => 'aid',
        MpvTrackType.sub || MpvTrackType.unknown => 'sid',
      }, id ?? 'no');

  /// 加载外挂字幕。默认选中，传 `select: false` 只添加（auto）。
  ///
  /// 显式 [mode] 优先于 [select]，不组合 auto+cached。
  /// [MpvSubtitleAddMode.cached] 命中时复用已有轨，忽略新标题和语言。
  /// memory:// 后接受信任的原始文本，无需 URL 编码，载荷会复制进内存。
  /// 仅传 [lang] 时以空串占位，保留 mpv 从文件名等信息推断的标题。
  /// 命令回复不返回轨道 id，界面应等待 [tracks] 更新后再高亮新轨。
  Future<void> addSubtitle(
    String url, {
    bool select = true,
    String? title,
    String? lang,
    MpvSubtitleAddMode? mode,
  }) {
    final flags =
        mode ?? (select ? MpvSubtitleAddMode.select : MpvSubtitleAddMode.auto);
    return mpv.commandAsync([
      'sub-add',
      url,
      flags.value,
      if (title != null || lang != null) title ?? '',
      ?lang,
    ]).result;
  }

  /// 移除外挂字幕。轨道不存在、是内嵌轨或已调用 [dispose] 时抛出 [StateError]。
  ///
  /// 同步命令返回后，[subtitleTrack] 与 [tracks] 要到属性通知时才会更新。
  void removeSubtitle(int id) {
    _externalSubtitle(id, 'sub-remove');
    mpv.command(['sub-remove', id]);
  }

  // 直接取实时轨道，避免上一条命令的 track-list 通知还没送达。
  Iterable<Map<String, Object?>> _subtitleRows() =>
      _maps(mpv.getProperty('track-list')).where((t) => t['type'] == 'sub');

  Map<String, Object?> _externalSubtitle(int id, String command) {
    final track = _subtitleRows().where((t) => t['id'] == id).firstOrNull;
    if (track == null) throw StateError('no subtitle track with id $id');
    if (track['external'] != true) {
      throw StateError(
        'subtitle track $id is not external; '
        '$command only works on external subtitle files',
      );
    }
    return track;
  }

  /// 重载指定外挂字幕，省略 [id] 时重载当前主字幕。无选中轨且未传 id、
  /// 轨道不存在或不是外挂时抛出 [StateError]。
  ///
  /// mpv 先卸载再重新读盘添加，文件内容可变，原来传给 [addSubtitle] 的
  /// title 不会保留。用返回的轨道 id 更新界面，id 可能改变也可能复用。
  /// 同一文件多次加载时，取外部文件名相同的最后一条轨。
  /// 重载期间请勿同时切换文件或选择字幕。
  Future<int> reloadSubtitle([int? id]) async {
    final entry = _playingEntryForReload();
    final primary = mpv.getProperty('sid');
    final target = id ?? _trackId(primary);
    if (target == null) throw StateError('no subtitle track selected');
    final track = _externalSubtitle(target, 'sub-reload');
    final filename = track['external-filename'];
    if (filename is! String || filename.isEmpty) {
      throw StateError('subtitle track $target has no external filename');
    }
    final secondary = mpv.getProperty('secondary-sid');

    void checkEntry() {
      if (entry == null || _playingEntryForReload() != entry) {
        throw StateError('playback changed during subtitle reload');
      }
    }

    checkEntry();
    await mpv.commandAsync(['sub-reload', target]).result;
    checkEntry();

    // 同 id 重载可能根本没有 track-list 通知，优先读取当前值。
    int? claim(Iterable<Map<String, Object?>> rows) => nodeInt(
      rows
          .where(
            (t) => t['external'] == true && t['external-filename'] == filename,
          )
          .lastOrNull?['id'],
    );
    var rows = _subtitleRows();
    var replacement = claim(rows);
    if (replacement == null) {
      try {
        await tracks.stream
            .where(
              (ts) => ts.any(
                (t) =>
                    t.type == MpvTrackType.sub &&
                    t.external &&
                    t.externalFilename == filename,
              ),
            )
            .timeout(const Duration(seconds: 10))
            .first;
      } on TimeoutException {
        throw StateError('timed out waiting for subtitle track $target');
      }
      checkEntry();
      rows = _subtitleRows();
      replacement = claim(rows);
    }
    if (replacement == null) {
      throw StateError(
        'reloaded subtitle track could not be claimed '
        'by external filename (track $target)',
      );
    }

    // mpv #16580 会把重载的次轨提升成主轨。先恢复主轨，再恢复次轨，
    // 两个槽都用重载后的 id；不要把旧文件的选择写到下一项。
    void restore(String property, Object? previous) {
      final wanted = previous == target ? replacement : previous;
      if (wanted is int && !rows.any((t) => t['id'] == wanted)) return;
      final current = mpv.getProperty(property);
      // sub-reload 切换实际轨道但不一定更新 options/sid。直接写回
      // 未变化的选项不会触发切轨，先把选项与实际轨道对齐。
      final option = mpv.getProperty('options/$property');
      if (current == wanted && option == wanted) return;
      checkEntry();
      if (current != wanted && option == wanted) {
        mpv.setProperty(property, current == false ? 'no' : current);
      }
      mpv.setProperty(property, wanted == false ? 'no' : wanted);
      if (mpv.getProperty(property) != wanted) {
        throw StateError('could not restore $property after subtitle reload');
      }
    }

    restore('sid', primary);
    restore('secondary-sid', secondary);
    return replacement;
  }

  int? _playingEntryForReload() {
    final pos = nodeInt(mpv.tryGetProperty('playlist-playing-pos'));
    return pos == null || pos < 0 ? null : _tryReadPlaylistId(pos);
  }

  /// 重新扫描外挂文件，默认保留手选轨道。传 false 允许 mpv 重新选轨。
  Future<void> rescanExternalFiles({bool keepSelection = true}) =>
      mpv.commandAsync([
        'rescan-external-files',
        keepSelection ? 'keep-selection' : 'reselect',
      ]).result;

  /// Shows or hides subtitles without deselecting the track.
  void setSubtitlesVisible(bool visible) =>
      mpv.setProperty('sub-visibility', visible);

  /// Positive values show subtitles later.
  void setSubtitleDelay(Duration d) => mpv.setProperty('sub-delay', _sec(d));

  /// 按需读取当前字幕事件的 ASS 文本，非完整脚本。无字幕时返回 null。
  String? get subtitleAssText {
    final text = mpv.getPropertyString('sub-text/ass');
    return text == null || text.isEmpty ? null : text;
  }

  /// 按字幕事件跳转播放位置（sub-seek）。1 为下一句，-1 为上一句，
  /// 0 回到当前句。落点有小幅偏移，精确定位请用 [seek]。
  /// 内嵌字幕尚未读入或启用 sub-ass-prune-delay 时可能无法跳转。
  /// 越界行为由 mpv 决定，requested 只表示已请求。
  Future<MpvSubtitleNavigationResult> seekToSubtitle(int count) =>
      _navigateSubtitle('sub-seek', count);

  /// 调整 sub-delay 让目标字幕对齐当前画面（sub-step），播放位置不变。
  /// [count] 可为负数。越界行为与 [seekToSubtitle] 一样由 mpv 决定。
  Future<MpvSubtitleNavigationResult> stepSubtitle(int count) =>
      _navigateSubtitle('sub-step', count);

  Future<MpvSubtitleNavigationResult> _navigateSubtitle(
    String command,
    int count,
  ) async {
    // Idle mpv reports sid=auto even though there is no playback timeline.
    if (mpv.tryGetProperty('time-pos') == null) {
      return MpvSubtitleNavigationResult.noPlaybackTime;
    }
    if (mpv.getProperty('sid') is! int) {
      return MpvSubtitleNavigationResult.noSubtitleTrack;
    }
    await mpv.commandAsync([command, count]).result;
    return MpvSubtitleNavigationResult.requested;
  }

  // --- Video -------------------------------------------------------------

  /// Sets an image adjustment to [value] in -100..100.
  void setVideoAdjustment(MpvVideoAdjustment adjustment, int value) =>
      mpv.setProperty(adjustment.property, value.clamp(-100, 100));

  /// Rotation in degrees (multiples of 90), on top of the file's own.
  void setRotation(int degrees) =>
      mpv.setProperty('video-rotate', degrees % 360);

  /// Display aspect ratio override (e.g. 16 / 9); null restores the file's.
  void setAspectRatio(double? ratio) =>
      mpv.setProperty('video-aspect-override', ratio ?? -1.0);

  /// Deinterlacing (`deinterlace`): true forces it on, false off.
  void setDeinterlace(bool enable) => mpv.setProperty('deinterlace', enable);

  /// Hardware decoding mode, e.g. `auto-safe`, `vulkan`, `no`. Takes effect
  /// for the next decoder (mpv reinitialises the current one).
  void setHardwareDecoding(String mode) => mpv.setPropertyString('hwdec', mode);

  // --- Anime4K -----------------------------------------------------------

  /// Atomically replaces the active `glsl-shaders` chain via an
  /// `MPV_FORMAT_NODE` array (separator-free, whole-list replace).
  ///
  /// Every entry in [shaderPaths] must be an absolute forward-slash path
  /// (`config=no` disables `~~/` expansion). Switching chains replaces the
  /// entire list in one call (implicitly clearing the previous chain).
  ///
  /// Software renderers silently ignore `glsl-shaders`; callers must check
  /// [Anime4kGate.resolve] first (or use the `mpv_kit_video` facade).
  void setAnime4kChain(List<String> shaderPaths) =>
      mpv.setProperty('glsl-shaders', shaderPaths);

  /// Clears `glsl-shaders` by writing an empty `MPV_FORMAT_NODE` array
  /// (whole-list replace, without action-string commands).
  void clearAnime4kChain() => mpv.setProperty('glsl-shaders', const <String>[]);

  /// Current frame as raw pixels (`screenshot-raw`). With
  /// [includeSubtitles] the subtitles are drawn in (video resolution).
  ///
  /// [format] selects the pixel layout; the default
  /// [MpvScreenshotFormat.bgr0] matches mpv's own default. Note that the
  /// fourth byte of `bgr0` rows is undefined padding — see
  /// [MpvScreenshot.format].
  Future<MpvScreenshot?> screenshot({
    bool includeSubtitles = false,
    MpvScreenshotFormat format = MpvScreenshotFormat.bgr0,
  }) async {
    // The format string is screenshot-raw's second command parameter
    // (after flags); it is sent explicitly even for the default so the
    // request is fully specified.
    final node = await mpv.commandAsync([
      'screenshot-raw',
      includeSubtitles ? 'subtitles' : 'video',
      format.wireName,
    ]).result;
    return MpvScreenshot.fromNode(node);
  }

  /// Writes the current frame to [file]; the extension picks the format
  /// (`.png`, `.jpg`, `.webp`).
  Future<void> screenshotToFile(String file, {bool includeSubtitles = false}) =>
      mpv.commandAsync([
        'screenshot-to-file',
        file,
        includeSubtitles ? 'subtitles' : 'video',
      ]).result;

  /// Codec and stream facts of the current file.
  MpvMediaInfo mediaInfo() {
    Object? p(String name) => mpv.tryGetProperty(name);
    final vp = videoParams.value;
    return MpvMediaInfo(
      path: p('path') as String?,
      fileFormat: p('file-format') as String?,
      fileSize: nodeInt(p('file-size')),
      duration: secondsToDuration(p('duration')),
      videoCodec: p('video-codec') as String?,
      width: vp?.width,
      height: vp?.height,
      fps: (p('container-fps') as num?)?.toDouble(),
      videoBitrate: nodeInt(p('video-bitrate')),
      pixelFormat: vp?.pixelFormat,
      hwdec: switch (p('hwdec-current')) {
        final String s when s != 'no' && s.isNotEmpty => s,
        _ => null,
      },
      audioCodec: p('audio-codec') as String?,
      audioSampleRate: nodeInt(p('audio-params/samplerate')),
      audioChannels: nodeInt(p('audio-params/channel-count')),
      audioBitrate: nodeInt(p('audio-bitrate')),
    );
  }

  // --- Diagnostics -------------------------------------------------------

  /// Enables [logs] at [level] (`no`, `fatal`, `error`, `warn`, `info`,
  /// `v`, `debug`, `trace`).
  void setLogLevel(String level) => mpv.requestLogMessages(level);

  // --- Lifetime ----------------------------------------------------------

  /// Runs [hook] at the start of [dispose], before the mpv core is
  /// destroyed. Render contexts (mpv_kit_video) use this: libmpv requires
  /// them to be freed first.
  void addDisposeHook(Future<void> Function() hook) => _disposeHooks.add(hook);

  /// Undoes [addDisposeHook].
  void removeDisposeHook(Future<void> Function() hook) =>
      _disposeHooks.remove(hook);

  /// 释放 mpv 与全部状态流。Idempotent.
  ///
  /// 并发调用共享同一个 teardown future（IN-05）：每个调用方都观察到同一
  /// 结果——包括 hook 抛错时的同一个错误对象。teardown 结束后，它的错误
  /// 已经抛给参与竞速的调用方，之后的幂等调用正常完成。从 teardown 内部
  /// （hook 或事件监听器里）重入的调用拿到的是同一个共享 future：不要
  /// await 它——teardown 正在等待那个 hook,await 自己会死锁（Phase 1 固化
  /// 的重入模式是 `unawaited(dispose())`,不受影响）。各阶段相互隔离：某个
  /// dispose hook、订阅取消或流关闭抛错时，后续阶段仍然执行，原生核心
  /// （`mpv_terminate_destroy`）一定会被销毁。全部阶段跑完后才把收集到的
  /// 错误抛给调用方：单个错误原样重抛，多个错误合并为 [StateError]。
  Future<void> dispose() {
    final inFlight = _disposeFuture;
    if (inFlight == null) return _disposeFuture = _dispose();
    return _disposeDone ? Future<void>.value() : inFlight;
  }

  Future<void>? _disposeFuture;
  var _disposeDone = false;

  Future<void> _dispose() async {
    try {
      if (_disposed) return;
      _disposed = true;
      final errors = <Object>[];
      Future<void> stage(Future<void> Function() body) async {
        try {
          await body();
        } on Object catch (error) {
          errors.add(error);
        }
      }

      // Copy: hooks may remove themselves while running.
      final hooks = List.of(_disposeHooks);
      _disposeHooks.clear();
      // Phase 33 review (MD-02): from here until disposeAsync returns the
      // hook table is drained while the core still reports alive — a video
      // controller create landing in this stretch cannot fail through the
      // core gate, so MpvDisposeHookDrain marks the window and the landing
      // is refused typed instead of losing its hook into the drained table
      // (zombie controller, leaked render context). Cleared in the finally
      // once disposeAsync has returned.
      MpvDisposeHookDrain.begin(this);
      try {
        for (final hook in hooks) {
          // A render context hook must still free the context before the core,
          // so hooks stay first even though they are individually isolated.
          await stage(hook);
        }
        for (final s in _subs) {
          await stage(s.cancel);
        }
        await stage(() async {
          // Phase 32 (C-#5): the destroy step goes through the bounded async
          // teardown entry (see Mpv.disposeAsync for the completion window —
          // returning does not mean the core has vanished; Mpv.coreDisposed
          // is the explicit wait, which the Phase 33 lease builds on).
          await mpv.disposeAsync();
        });
      } finally {
        MpvDisposeHookDrain.end(this);
      }
      await stage(_errors.close);
      await stage(_logs.close);
      await stage(_overflows.close);
      await stage(_playlistEvents.close);
      // Registered states — including position/decodeWarning — close here, so
      // every listener receives `done`.
      for (final state in _states) {
        await stage(state._close);
      }
      if (errors.isEmpty) return;
      if (errors.length == 1) throw errors.single;
      throw StateError(
        'Player.dispose() failed in ${errors.length} teardown stages:\n'
        '${errors.map((error) => '  $error').join('\n')}',
      );
    } finally {
      _disposeDone = true;
    }
  }

  // --- Internals ---------------------------------------------------------

  /// Every state stream this player owns.
  ///
  /// Test seam: proves teardown closes every controller, including the ones
  /// not created through the standard property-binding path.
  @visibleForTesting
  Iterable<Stream<Object?>> get stateStreamsForTesting =>
      _states.map((state) => state.stream);

  void _bind<T>(String name, MpvState<T> state, T Function(Object?) parse) {
    _states.add(state);
    _resync.add(() {
      Object? raw;
      try {
        raw = mpv.tryGetProperty(name);
      } on Object catch (e, st) {
        _reportObservationFailure('property resync failed ($name)', e, st);
        return;
      }
      try {
        state._set(parse(raw));
      } on Object catch (e, st) {
        _reportObservationFailure(
          'property resync parse failed ($name)',
          e,
          st,
        );
      }
    });
    _subs.add(
      mpv.observeProperty(name).listen(
        (v) {
          try {
            state._set(parse(v));
          } on Object catch (e, s) {
            // A parser meeting an unexpected node shape keeps the last good
            // value; the failure is observable instead of escaping into the
            // event drain (OBS-02).
            _reportObservationFailure('property parse failed ($name)', e, s);
          }
        },
        onError: (Object e, StackTrace s) => _reportObservationFailure(
          'property observation failed ($name)',
          e,
          s,
        ),
      ),
    );
  }

  /// Routes an observation/parse failure into `Player.errors` with the
  /// original identity embedded (OBS-02).
  void _reportObservationFailure(String what, Object e, StackTrace _) {
    if (_errors.isClosed) return;
    _errors.add(
      MpvPlaybackError(
        error: MpvError.generic,
        message: '$what: ${e.runtimeType}: $e',
        playlistEntryId: -1,
      ),
    );
  }

  /// 按当前 video-params 与 hwdec-current 重算 [decodeWarning]。
  ///
  /// 阈值取 1920×1088（1080p 按 16 对齐后的宏块高度）：软解兜得住的
  /// 上限；超过且没走硬解（`hwdec-current` 为 null/`no`）才告警。
  /// 无视频时清空告警（音频-only 文件不算异常）。
  void _updateDecodeWarning() {
    final params = videoParams.value;
    if (params == null ||
        (params.width ?? 0) * (params.height ?? 0) <= 1920 * 1088) {
      decodeWarning._set(null);
      return;
    }
    final hz = hwdecCurrent.value;
    if (hz != null && hz != 'no') {
      decodeWarning._set(null);
      return;
    }
    decodeWarning._set(
      '${params.width}×${params.height} 软解播放（hwdec=${hz ?? 'no'}）：'
      '该驱动未建立 Vulkan Video 硬解，4K 可能掉帧、8K 无法满帧',
    );
  }

  /// Maps a stream-source failure reported by the bridge into
  /// `Player.errors` with the original exception identity embedded
  /// (OBS-01). The mpv-facing error codes stay in the bridge.
  void _reportSourceError(String operation, Object error, StackTrace _) {
    if (_errors.isClosed) return;
    final code = switch (operation) {
      'open' => MpvError.loadingFailed,
      'seek' =>
        error is UnsupportedError ? MpvError.unsupported : MpvError.generic,
      _ => MpvError.generic,
    };
    _errors.add(
      MpvPlaybackError(
        error: code,
        message:
            'stream source $operation failed: '
            '${error.runtimeType}: $error',
        playlistEntryId: -1,
      ),
    );
  }

  void _onEvent(MpvEventData e) {
    switch (e) {
      case StartFileEvent(:final playlistEntryId):
        _activePlayingEntryId = playlistEntryId;
        _lastEndReason = null;
        // `jump(sameIndex)` deterministically restarts the current entry
        // without moving `playlist-playing-pos`: surface the restart as a
        // PlayingChanged so consumers still see the new file for the same
        // index.
        final playing = playlistPlayingIndex.value;
        if (!_playlistEvents.isClosed &&
            playing >= 0 &&
            _playlistEntryIdAt(playlist.value, playing) == playlistEntryId) {
          _playlistEvents.add(
            MpvPlaylistPlayingChanged(
              previousIndex: playing,
              index: playing,
              playlistEntryId: playlistEntryId,
            ),
          );
        }
      case EndFileEvent():
        // Same late-event guard as the logs branch below: teardown may have
        // closed the controller while this event was still draining.
        if (e.reason == EndFileReason.error && !_errors.isClosed) {
          _errors.add(
            MpvPlaybackError(
              error: MpvError.fromCode(e.fileError),
              message: mpv.errorString(e.fileError),
              playlistEntryId: e.playlistEntryId,
            ),
          );
        }
        // Every end reason annotates the playing-position projection: it
        // reaches consumers either via the redirect backfill below or with
        // the following `playlist-playing-pos` change (to -1 when playback
        // really ended).
        _lastEndReason = e.reason;
        if (e.playlistEntryId == _activePlayingEntryId) {
          _activePlayingEntryId = null;
        }
        // A redirect replaces the loading entry with its expansion while
        // `playlist-playing-pos` may jump straight to the first expanded
        // entry or lag behind. Backfill a PlayingChanged when the playing
        // position already reports idle so the redirect is never lost; when
        // it lags, the later -1 notification carries `_lastEndReason`.
        if (e.reason == EndFileReason.redirect &&
            playlistPlayingIndex.value == -1 &&
            !_playlistEvents.isClosed) {
          _playlistEvents.add(
            MpvPlaylistPlayingChanged(
              previousIndex: _prevPlayingPos,
              index: -1,
              playlistEntryId: e.playlistEntryId,
              endReason: EndFileReason.redirect,
            ),
          );
        }
      case LogMessageEvent():
        if (!_logs.isClosed) _logs.add(e);
      case QueueOverflowEvent():
        // Discrete events were dropped. Property values are generated on
        // demand, not queued, so re-reading every bound property restores
        // the latest state instead of leaving the app behind.
        for (final reread in _resync) {
          reread();
        }
        // mpv sends at most one per full drain of the queue, so this cannot
        // flood listeners.
        if (!_overflows.isClosed) _overflows.add(null);
      case ShutdownEvent():
        // Reset the projection baselines BEFORE the state resets: MpvState
        // controllers are sync:true, so each _reset fires its listeners
        // synchronously and they must not observe the reset values as
        // changes against stale baselines (that would emit bogus
        // shutdown-instant diff events).
        _prevPlaylist = const [];
        _prevCurrentPos = -1;
        _prevPlayingPos = -1;
        _activePlayingEntryId = null;
        _lastEndReason = null;
        for (final s in _states) {
          s._reset();
        }
      default:
        break;
    }
  }

  // --- Playlist projection internals -------------------------------------

  /// Emits [MpvPlaylistEvent]s by diffing the previous full snapshot against
  /// the new one, then replaces the baseline wholesale. Never mutates a
  /// Dart-owned list in place — mpv is the only authority.
  void _emitPlaylistSnapshotDiff(List<MpvPlaylistEntry> list) {
    final events = diffPlaylistSnapshotsForTesting(
      previous: _prevPlaylist,
      current: list,
    );
    _prevPlaylist = List.unmodifiable(list);
    if (_playlistEvents.isClosed) return;
    for (final event in events) {
      _playlistEvents.add(event);
    }
  }

  void _onPlaylistCurrentPosChanged(int index) {
    if (index == _prevCurrentPos) return;
    final previous = _prevCurrentPos;
    _prevCurrentPos = index;
    if (_playlistEvents.isClosed) return;
    _playlistEvents.add(
      MpvPlaylistCurrentChanged(
        previousIndex: previous,
        index: index,
        playlistEntryId: _playlistEntryIdAt(playlist.value, index),
      ),
    );
  }

  void _onPlaylistPlayingPosChanged(int index) {
    if (index == _prevPlayingPos) return;
    final previous = _prevPlayingPos;
    _prevPlayingPos = index;
    final entryId =
        _playlistEntryIdAt(playlist.value, index) ??
        (index >= 0 ? _activePlayingEntryId : null);
    if (_playlistEvents.isClosed) return;
    _playlistEvents.add(
      MpvPlaylistPlayingChanged(
        previousIndex: previous,
        index: index,
        playlistEntryId: entryId,
        endReason: index < 0 ? _lastEndReason : null,
      ),
    );
  }

  static int? _playlistEntryIdAt(List<MpvPlaylistEntry> list, int index) =>
      index >= 0 && index < list.length ? list[index].id : null;

  /// The production diff engine behind [playlistEvents], exposed verbatim
  /// for testing under the repository's `*ForTesting` seam convention.
  ///
  /// Pure snapshot diff. Compares the previous full playlist snapshot with
  /// the current one by
  /// entry id (entries without an id fall back to their list position; this
  /// never throws), producing at most one [MpvPlaylistEntriesRemoved], one
  /// [MpvPlaylistEntriesAdded], one [MpvPlaylistReordered] (when the
  /// surviving entries' relative order changed) and per-entry
  /// [MpvPlaylistEntryUpdated]s for same-id metadata changes
  /// (`filename`/`title`/`duration` — the `current`/`playing` flags have
  /// their own carriers in [MpvPlaylistCurrentChanged] and
  /// [MpvPlaylistPlayingChanged]). Event order: removed, added, reordered,
  /// updated.
  @visibleForTesting
  static List<MpvPlaylistEvent> diffPlaylistSnapshotsForTesting({
    required List<MpvPlaylistEntry> previous,
    required List<MpvPlaylistEntry> current,
  }) {
    if (previous.length == current.length &&
        _listContentEquals(previous, current)) {
      return const [];
    }
    // Namespaced keys keep id-less entries (keyed by position) from ever
    // colliding with real ids.
    String key(MpvPlaylistEntry e, int position) =>
        e.id != null ? 'id:${e.id}' : 'pos:$position';
    final previousKeys = <String>[
      for (var i = 0; i < previous.length; i++) key(previous[i], i),
    ];
    final currentKeys = <String>[
      for (var i = 0; i < current.length; i++) key(current[i], i),
    ];
    final previousKeySet = previousKeys.toSet();
    final currentKeySet = currentKeys.toSet();
    final previousByKey = <String, MpvPlaylistEntry>{
      for (var i = 0; i < previous.length; i++) previousKeys[i]: previous[i],
    };
    final events = <MpvPlaylistEvent>[];
    final removed = <MpvPlaylistEntry>[
      for (var i = 0; i < previous.length; i++)
        if (!currentKeySet.contains(previousKeys[i])) previous[i],
    ];
    if (removed.isNotEmpty) {
      events.add(
        MpvPlaylistEntriesRemoved(entries: removed, snapshot: current),
      );
    }
    final added = <MpvPlaylistEntry>[
      for (var i = 0; i < current.length; i++)
        if (!previousKeySet.contains(currentKeys[i])) current[i],
    ];
    if (added.isNotEmpty) {
      events.add(MpvPlaylistEntriesAdded(entries: added, snapshot: current));
    }
    // Relative order of the surviving (common) entries.
    final commonInPrevious = previousKeys
        .where(currentKeySet.contains)
        .toList(growable: false);
    final commonInCurrent = currentKeys
        .where(previousKeySet.contains)
        .toList(growable: false);
    if (!_listContentEquals(commonInPrevious, commonInCurrent)) {
      events.add(MpvPlaylistReordered(snapshot: current));
    }
    // Same-id metadata updates.
    for (var i = 0; i < current.length; i++) {
      final k = currentKeys[i];
      final before = previousByKey[k];
      if (before == null) continue;
      final now = current[i];
      if (before.filename != now.filename ||
          before.title != now.title ||
          before.duration != now.duration) {
        events.add(MpvPlaylistEntryUpdated(previous: before, entry: now));
      }
    }
    return List.unmodifiable(events);
  }

  /// Authoritative model of mpv's `playlist-move` semantics (vendored
  /// `player/command.c` / `playlist.c`: index2 names the *target entry*, not
  /// the final position — the moved entry paradoxically lands before index2
  /// when index1 < index2).
  ///
  /// `[A, B, C, D]`: `move(0, 2)` -> `[B, A, C, D]` (A lands at 1, not 2);
  /// `move(0, 1)` is a no-op; moving to the end requires `to == length`;
  /// `move(2, 0)` -> `[C, A, B, D]` (backwards lands exactly at index2).
  /// A [from] outside the list throws [RangeError]; a [to] past the end (or
  /// negative) clamps to the end.
  @visibleForTesting
  static List<T> applyPlaylistMoveForTesting<T>(
    List<T> items,
    int from,
    int to,
  ) {
    if (from < 0 || from >= items.length) {
      throw RangeError.index(from, items, 'from');
    }
    final targetIndex = (to >= 0 && to < items.length) ? to : items.length;
    final result = List<T>.of(items);
    if (from == targetIndex) return result;
    result
      ..insert(targetIndex, result[from])
      ..removeAt(from >= targetIndex ? from + 1 : from);
    return result;
  }

  // --- removeById helpers -------------------------------------------------

  static int _indexOfPlaylistId(List<MpvPlaylistEntry> list, int id) =>
      list.indexWhere((e) => e.id == id);

  /// Reads `playlist/<index>/id`; null on any read failure (benign — only
  /// `propertyUnavailable`/`propertyNotFound` are suppressed by
  /// `tryGetProperty`, everything else must not escape here).
  int? _tryReadPlaylistId(int index) {
    try {
      return nodeInt(mpv.tryGetProperty('playlist/$index/id'));
    } on MpvException {
      return null;
    }
  }

  /// Reads and parses the live `playlist` node.
  ///
  /// Null when the read fails for a reason `tryGetProperty` does not
  /// suppress (only `propertyUnavailable`/`propertyNotFound` become null
  /// there). A disposed [Mpv] still throws [StateError] through unchanged —
  /// the documented lifecycle contract shared with every other command.
  List<MpvPlaylistEntry>? _readLivePlaylistSnapshot() {
    try {
      final raw = mpv.tryGetProperty('playlist');
      return _maps(raw).map(MpvPlaylistEntry.fromNode).toList();
    } on MpvException {
      return null;
    }
  }

  /// Reads and parses the live `playlist` node through one ordered async
  /// read (`mpv_get_property_async`).
  ///
  /// Where the read lands is the point. A synchronous read is a lock
  /// request, which every dispatch-loop turn serves before the queue head
  /// (`misc/dispatch.c:283-286`), so it runs ahead of the async playlist
  /// writes the caller queued earlier. This read is an async item on the
  /// same client queue, which appends at the tail and serves from the head
  /// (`misc/dispatch.c:142-147`), so it lands behind every async item the
  /// caller already enqueued, awaited or not; the API itself orders nothing
  /// between async and other calls (`client.h:127-129`).
  ///
  /// Null means a benign read failure, or [Mpv.dispose] racing the
  /// in-flight read (pending requests are failed with [StateError]).
  Future<List<MpvPlaylistEntry>?> _readOrderedPlaylistSnapshot() async {
    try {
      final raw = await mpv.getPropertyAsync('playlist');
      return _maps(raw).map(MpvPlaylistEntry.fromNode).toList();
    } on MpvException {
      return null;
    } on StateError {
      return null;
    }
  }

  /// Outcome of one `playlist-remove <index>` attempt: [accepted] = mpv
  /// accepted the command; [gone] = [id] is verifiably absent from a fresh
  /// live snapshot afterwards *and* no other id from [knownIds] (the ids
  /// known to exist in the ordered snapshot that resolved [index]) vanished
  /// with the same command — a collateral disappearance signals a concurrent
  /// rewrite (redirect expansion, another client's `stop`/`open`) landing
  /// after that snapshot; when it lands between the per-index re-check and
  /// the command, the removal may have hit whatever entry shifted into
  /// [index].
  Future<({bool accepted, bool gone})> _playlistRemoveIndex(
    int index,
    int id,
    Set<int> knownIds,
  ) async {
    try {
      await mpv.commandAsync(['playlist-remove', index]).result;
    } on MpvException {
      // Benign: the index went stale (mpv rewrote the list first) or the
      // core rejected the command. Never escapes to user code.
      return (accepted: false, gone: false);
    } on StateError {
      // dispose raced the in-flight command: safe no-op.
      return (accepted: false, gone: false);
    }
    if (_disposed || mpv.isDisposed) return (accepted: true, gone: false);
    final after = _readLivePlaylistSnapshot();
    _reconcileFromLive();
    if (after == null) return (accepted: true, gone: false);
    if (after.any((e) => e.id == id)) return (accepted: true, gone: false);
    // Collateral detection: entries appearing is fine (a concurrent append
    // or expansion), but a non-target id disappearing means the list was
    // rewritten after the snapshot that resolved [index] — report the miss
    // instead of a lying `true`.
    final afterIds = _livePlaylistIds(after);
    final collateral = knownIds.any(
      (sid) => sid != id && !afterIds.contains(sid),
    );
    return (accepted: true, gone: !collateral);
  }

  /// Non-null entry ids of a live snapshot (id-less entries cannot be
  /// tracked across snapshots and are skipped).
  static Set<int> _livePlaylistIds(List<MpvPlaylistEntry> snapshot) => {
    for (final e in snapshot)
      if (e.id != null) e.id!,
  };

  /// Re-reads the live playlist projection trio (`playlist`,
  /// `playlist-pos`, `playlist-playing-pos`) into the bound [MpvState]s so
  /// the Dart projection converges with mpv after a race. Benign: any read
  /// or parse failure keeps the last good value (the OBS-02 discipline used
  /// by every property observation).
  void _reconcileFromLive() {
    if (_disposed || mpv.isDisposed) return;
    void reread<T>(String name, MpvState<T> state, T Function(Object?) parse) {
      Object? raw;
      try {
        raw = mpv.tryGetProperty(name);
      } on Object {
        return;
      }
      try {
        state._set(parse(raw));
      } on Object {
        // Benign: the periodic observation delivers a good value later.
      }
    }

    reread(
      'playlist',
      playlist,
      (v) => _maps(v).map(MpvPlaylistEntry.fromNode).toList(),
    );
    reread('playlist-pos', playlistIndex, (v) => nodeInt(v) ?? -1);
    reread(
      'playlist-playing-pos',
      playlistPlayingIndex,
      (v) => nodeInt(v) ?? -1,
    );
  }

  /// `vid`/`aid`/`sid`: a track id, or `no`/false when disabled.
  static int? _trackId(Object? v) => v is bool ? null : nodeInt(v);

  static String _seconds(Duration d) => '${d.inMicroseconds / 1e6}';

  static double _sec(Duration d) => d.inMicroseconds / 1e6;

  static Map<String, String> _stringMap(Object? v) => v is Map<String, Object?>
      ? Map.unmodifiable({
          for (final MapEntry(:key, :value) in v.entries)
            if (value != null) key: '$value',
        })
      : const {};

  static Iterable<Map<String, Object?>> _maps(Object? v) =>
      v is List<Object?> ? v.whereType<Map<String, Object?>>() : const [];

  /// Element-wise value equality for the playlist projection snapshots.
  static bool _listContentEquals(List<Object?> a, List<Object?> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
