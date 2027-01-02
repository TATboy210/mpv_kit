/// Player 高层的强类型数据模型（由 mpv node 解析，宽松容错）。
library;

import '../core/errors.dart';
import '../core/events.dart' show EndFileReason;

/// `track-list` 中的轨道类型。
enum MpvTrackType {
  /// Video track.
  video,

  /// Audio track.
  audio,

  /// Subtitle track.
  sub,

  /// A type this binding does not know.
  unknown,
}

/// mpv 的 sub-add 加载模式，三者互斥。
enum MpvSubtitleAddMode {
  /// 加载并立即选中，即使同一文件已经加载。
  select('select'),

  /// 只添加，不强制切轨，交给 mpv 的默认选择机制。
  auto('auto'),

  /// 匹配到相同外挂路径就选中已有轨，否则加载并选中。
  /// 复用时不会重读文件，也不会更新标题或语言。
  cached('cached');

  const MpvSubtitleAddMode(this.value);

  /// sub-add 命令的 flags 参数。
  final String value;
}

/// 字幕导航请求的处理结果。
enum MpvSubtitleNavigationResult {
  /// mpv 已接收命令。字幕尚未解码或目标事件不可用时可能没有移动。
  requested,

  /// 未选中主字幕轨，未发命令。
  noSubtitleTrack,

  /// 尚无播放时间（例如未打开媒体），未发命令。
  noPlaybackTime,
}

/// 一条音/视/字幕轨道（`track-list/N`）。
final class MpvTrack {
  /// Creates a track description.
  const MpvTrack({
    required this.id,
    required this.type,
    this.title,
    this.lang,
    this.codec,
    this.selected = false,
    this.isDefault = false,
    this.external = false,
    this.forced = false,
    this.image = false,
    this.externalFilename,
    this.width,
    this.height,
    this.channels,
    this.isAlbumArt = false,
    this.raw = const {},
  });

  /// 解析一条 track-list 节点。
  factory MpvTrack.fromNode(Map<String, Object?> m) => MpvTrack(
    id: _int(m['id']) ?? -1,
    type: switch (m['type']) {
      'video' => MpvTrackType.video,
      'audio' => MpvTrackType.audio,
      'sub' => MpvTrackType.sub,
      _ => MpvTrackType.unknown,
    },
    title: m['title'] as String?,
    lang: m['lang'] as String?,
    codec: m['codec'] as String?,
    selected: m['selected'] == true,
    isDefault: m['default'] == true,
    external: m['external'] == true,
    forced: m['forced'] == true,
    image: m['image'] == true,
    externalFilename: m['external-filename'] as String?,
    width: _int(m['demux-w']),
    height: _int(m['demux-h']),
    channels: _int(m['demux-channel-count']),
    isAlbumArt: m['albumart'] == true,
    raw: m,
  );

  /// Track id, as used by `vid`/`aid`/`sid`.
  final int id;

  /// Kind of track.
  final MpvTrackType type;

  /// Title, if the file or entry provides one.
  final String? title;

  /// Language tag (e.g. `eng`), if known.
  final String? lang;

  /// Codec name (e.g. `h264`, `aac`).
  final String? codec;

  /// Whether the track is currently selected.
  final bool selected;

  /// Whether the file marks the track as default.
  final bool isDefault;

  /// Whether the track comes from an external file.
  final bool external;

  /// mpv 的 forced_track 标记，例如只翻译外语对白的强制字幕。
  final bool forced;

  /// 静图轨标记。识别 PGS 位图字幕请看 [codec]（hdmv_pgs_subtitle）。
  final bool image;

  /// track-list 的 external-filename 原值。无外挂文件名时该键缺席。
  /// 对 memory:// 轨道可能包含完整的字幕内容。
  final String? externalFilename;

  /// Width in pixels, if known.
  final int? width;

  /// Height in pixels, if known.
  final int? height;

  /// Audio channel count, if known.
  final int? channels;

  /// 视频轨实为音频文件内嵌的封面图（`albumart`）。音乐播放时 mpv 默认把
  /// 封面当作一帧静止画面显示（`audio-display=embedded-first`）。
  final bool isAlbumArt;

  /// 完整原始字段（mpv 提供的所有键）。
  final Map<String, Object?> raw;
}

/// `playlist/N`。
final class MpvPlaylistEntry {
  /// Creates a playlist entry.
  const MpvPlaylistEntry({
    required this.filename,
    this.title,
    this.current = false,
    this.id,
    this.playing = false,
    this.duration,
  });

  /// Parses one `playlist` node without throwing on missing or malformed
  /// fields.
  ///
  /// Missing or non-string `filename` becomes `''`; missing or non-string
  /// `title` becomes `null`; non-boolean `current`/`playing` become `false`;
  /// missing, negative, non-finite, or overflowing `duration` becomes `null`.
  factory MpvPlaylistEntry.fromNode(Map<String, Object?> m) => MpvPlaylistEntry(
    filename: m['filename'] is String ? m['filename'] as String : '',
    title: m['title'] is String ? m['title'] as String : null,
    current: m['current'] == true,
    playing: m['playing'] == true,
    duration: _nonNegativeDuration(m['duration']),
    id: _int(m['id']),
  );

  /// File name or URL as added to the playlist.
  final String filename;

  /// Title (`playlist/N/title`), or `null` when mpv does not provide one.
  final String? title;

  /// Whether this entry is the current playlist entry (`playlist/N/current`,
  /// matching `playlist-current-pos`).
  ///
  /// Distinct from [playing], which is only `true` during the
  /// `start-file`..`end-file` playback window.
  final bool current;

  /// Alias for [current] (`playlist/N/current`, matching
  /// `playlist-current-pos`).
  ///
  /// Distinct from [playing], which reflects `playlist-playing-pos`.
  bool get isCurrent => current;

  /// Whether this entry is actively playing (`playlist/N/playing`, matching
  /// `playlist-playing-pos`).
  ///
  /// Only `true` while mpv is loading, playing, or unloading this entry
  /// (`start-file`..`end-file`); `false` while idle or when only
  /// `playlist-current-pos` points here.
  final bool playing;

  /// Entry duration, when the input node carries a finite non-negative duration
  /// in seconds.
  ///
  /// mpv 0.42's `playlist/N` property node does not include a `duration` key,
  /// so this field is honestly `null` in live libmpv snapshots and is never
  /// fabricated from `Player.duration`. Read `Player.duration` for the
  /// currently loaded file's duration.
  final Duration? duration;

  /// Opaque, instance-scoped playlist entry id (`playlist/N/id`).
  ///
  /// Automatically assigned and unique only for the lifetime of a single mpv
  /// core instance; do not persist across sessions or compare across instances.
  final int? id;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistEntry &&
      other.filename == filename &&
      other.title == title &&
      other.current == current &&
      other.playing == playing &&
      other.duration == duration &&
      other.id == id;

  @override
  int get hashCode =>
      Object.hash(filename, title, current, playing, duration, id);

  @override
  String toString() =>
      'MpvPlaylistEntry($filename'
      '${title == null ? '' : ', title: $title'}'
      '${current ? ', current' : ''}'
      '${playing ? ', playing' : ''}'
      '${duration == null ? '' : ', duration: $duration'}'
      '${id == null ? '' : ', id: $id'}'
      ')';
}

/// 播放列表投影事件（`Player.playlistEvents` 流的基本单位）。
///
/// Every event is derived from a **full mpv playlist snapshot diff** (or from
/// the `playlist-current-pos` / `playlist-playing-pos` properties and the
/// `start-file` / `end-file` events that correlate with them). mpv remains the
/// only authority: the Dart side never keeps a mutable playlist copy, so
/// consumers must treat these events as a projection to react to, not as a
/// list to maintain incrementally.
sealed class MpvPlaylistEvent {
  /// Allows subclass construction; this base class is never instantiated.
  const MpvPlaylistEvent();
}

/// 播放列表出现了新条目（全量快照 diff 得出的新 `id` 批次）。
final class MpvPlaylistEntriesAdded extends MpvPlaylistEvent {
  /// Creates the event; [entries] and [snapshot] are copied unmodifiable.
  MpvPlaylistEntriesAdded({
    required List<MpvPlaylistEntry> entries,
    required List<MpvPlaylistEntry> snapshot,
  }) : entries = List.unmodifiable(entries),
       snapshot = List.unmodifiable(snapshot);

  /// The entries that appeared, in playlist order.
  final List<MpvPlaylistEntry> entries;

  /// The full post-change snapshot the diff was computed from.
  final List<MpvPlaylistEntry> snapshot;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistEntriesAdded &&
      _listContentEquals(other.entries, entries) &&
      _listContentEquals(other.snapshot, snapshot);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(entries), Object.hashAll(snapshot));

  @override
  String toString() =>
      'MpvPlaylistEntriesAdded(${entries.length} entr'
      '${entries.length == 1 ? 'y' : 'ies'}, snapshot: ${snapshot.length})';
}

/// 播放列表删除了条目（全量快照 diff 得出的消失 `id` 批次）。
final class MpvPlaylistEntriesRemoved extends MpvPlaylistEvent {
  /// Creates the event; [entries] and [snapshot] are copied unmodifiable.
  MpvPlaylistEntriesRemoved({
    required List<MpvPlaylistEntry> entries,
    required List<MpvPlaylistEntry> snapshot,
  }) : entries = List.unmodifiable(entries),
       snapshot = List.unmodifiable(snapshot);

  /// The entries that disappeared, in their previous playlist order.
  final List<MpvPlaylistEntry> entries;

  /// The full post-change snapshot the diff was computed from.
  final List<MpvPlaylistEntry> snapshot;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistEntriesRemoved &&
      _listContentEquals(other.entries, entries) &&
      _listContentEquals(other.snapshot, snapshot);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(entries), Object.hashAll(snapshot));

  @override
  String toString() =>
      'MpvPlaylistEntriesRemoved(${entries.length} entr'
      '${entries.length == 1 ? 'y' : 'ies'}, snapshot: ${snapshot.length})';
}

/// 播放列表相对顺序变化（条目集合不变、次序变化）。
final class MpvPlaylistReordered extends MpvPlaylistEvent {
  /// Creates the event; [snapshot] is copied unmodifiable.
  MpvPlaylistReordered({required List<MpvPlaylistEntry> snapshot})
    : snapshot = List.unmodifiable(snapshot);

  /// The full post-change snapshot (the new order).
  final List<MpvPlaylistEntry> snapshot;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistReordered &&
      _listContentEquals(other.snapshot, snapshot);

  @override
  int get hashCode => Object.hashAll(snapshot);

  @override
  String toString() => 'MpvPlaylistReordered(${snapshot.length} entries)';
}

/// 同一条目（相同 `id`）的元数据被更新。
final class MpvPlaylistEntryUpdated extends MpvPlaylistEvent {
  /// Creates the event.
  const MpvPlaylistEntryUpdated({required this.previous, required this.entry});

  /// The entry as it appeared in the previous snapshot.
  final MpvPlaylistEntry previous;

  /// The entry as it appears now.
  final MpvPlaylistEntry entry;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistEntryUpdated &&
      other.previous == previous &&
      other.entry == entry;

  @override
  int get hashCode => Object.hash(previous, entry);

  @override
  String toString() =>
      'MpvPlaylistEntryUpdated(${previous.filename} -> ${entry.filename})';
}

/// 播放列表光标移动（`playlist-current-pos` / `playlist-pos`）。
///
/// Deliberately distinct from [MpvPlaylistPlayingChanged]: moving the cursor
/// (even by writing `playlist-current-pos` directly) does not switch playback.
final class MpvPlaylistCurrentChanged extends MpvPlaylistEvent {
  /// Creates the event.
  const MpvPlaylistCurrentChanged({
    required this.previousIndex,
    required this.index,
    this.playlistEntryId,
  });

  /// Cursor index before the change, -1 when there was none.
  final int previousIndex;

  /// Cursor index now, -1 when the playlist is empty.
  final int index;

  /// Best-effort opaque instance-scoped id of the entry at [index].
  ///
  /// Resolved against the player's most recently observed playlist snapshot
  /// when the event was built. While a fresher `playlist` property is still
  /// in flight (redirect index shifts, coalesced notifications) it can
  /// briefly correspond to the entry that *used to* sit at [index]. Null
  /// when the projection has no entry there (empty playlist / out of
  /// range) or the snapshot predates id assignment. Ids are valid only for
  /// the lifetime of the emitting player instance (see
  /// [MpvPlaylistEntry.id]).
  final int? playlistEntryId;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistCurrentChanged &&
      other.previousIndex == previousIndex &&
      other.index == index &&
      other.playlistEntryId == playlistEntryId;

  @override
  int get hashCode => Object.hash(previousIndex, index, playlistEntryId);

  @override
  String toString() =>
      'MpvPlaylistCurrentChanged($previousIndex -> $index'
      '${playlistEntryId == null ? '' : ', id: $playlistEntryId'})';
}

/// 实际播放位置变化（`playlist-playing-pos` 与 `start-file`/`end-file`）。
///
/// `playlist-playing-pos` is only non-negative while mpv is loading, playing
/// or unloading an entry (`start-file`..`end-file`); -1 outside that window.
/// [endReason] carries the `end-file` reason (e.g.
/// [EndFileReason.redirect] for an m3u expansion) that preceded the position
/// change, when one is known.
final class MpvPlaylistPlayingChanged extends MpvPlaylistEvent {
  /// Creates the event.
  const MpvPlaylistPlayingChanged({
    required this.previousIndex,
    required this.index,
    this.playlistEntryId,
    this.endReason,
  });

  /// Playing index before the change, -1 when nothing was playing.
  final int previousIndex;

  /// Playing index now, -1 when playback left the playing window (including
  /// end-file, stop and playlist end).
  final int index;

  /// Best-effort opaque instance-scoped id of the playing entry.
  ///
  /// Resolved against the player's most recently observed playlist
  /// snapshot, with a fallback to the id recorded from the `start-file`
  /// that opened the playing window. Two honest caveats: the snapshot may
  /// lag the core (redirect index shifts, coalesced notifications), so the
  /// id can briefly correspond to the entry that *used to* be at [index];
  /// and the `end-file(redirect)` backfill event carries `index == -1`
  /// together with the id of the entry the redirect just replaced — a
  /// non-null id therefore does not imply a valid [index]. Null when
  /// neither source knows it. Ids are valid only for the lifetime of the
  /// emitting player instance (see [MpvPlaylistEntry.id]).
  final int? playlistEntryId;

  /// The `end-file` reason recorded immediately before this change, when
  /// known (e.g. [EndFileReason.redirect], [EndFileReason.eof],
  /// [EndFileReason.stop]).
  final EndFileReason? endReason;

  @override
  bool operator ==(Object other) =>
      other is MpvPlaylistPlayingChanged &&
      other.previousIndex == previousIndex &&
      other.index == index &&
      other.playlistEntryId == playlistEntryId &&
      other.endReason == endReason;

  @override
  int get hashCode =>
      Object.hash(previousIndex, index, playlistEntryId, endReason);

  @override
  String toString() =>
      'MpvPlaylistPlayingChanged($previousIndex -> $index'
      '${playlistEntryId == null ? '' : ', id: $playlistEntryId'}'
      '${endReason == null ? '' : ', endReason: $endReason'})';
}

/// `chapter-list/N`。
final class MpvChapter {
  /// Creates a chapter.
  const MpvChapter({required this.time, this.title});

  /// Parses one `chapter-list` node.
  factory MpvChapter.fromNode(Map<String, Object?> m) => MpvChapter(
    time: _duration(m['time']) ?? Duration.zero,
    title: m['title'] as String?,
  );

  /// Start time of the chapter.
  final Duration time;

  /// Title, if the file or entry provides one.
  final String? title;
}

/// `video-params`：解码后视频的几何与色彩参数。
final class MpvVideoParams {
  /// Creates video parameters.
  const MpvVideoParams({
    this.width,
    this.height,
    this.pixelFormat,
    this.primaries,
    this.gamma,
    this.rotate = 0,
    this.aspect,
    this.raw = const {},
  });

  /// Parses the `video-params` node.
  factory MpvVideoParams.fromNode(Map<String, Object?> m) => MpvVideoParams(
    width: _int(m['w']),
    height: _int(m['h']),
    pixelFormat: m['pixelformat'] as String?,
    primaries: m['primaries'] as String?,
    gamma: m['gamma'] as String?,
    rotate: _int(m['rotate']) ?? 0,
    aspect: (m['aspect'] as num?)?.toDouble(),
    raw: m,
  );

  /// Width in pixels, if known.
  final int? width;

  /// Height in pixels, if known.
  final int? height;

  /// Pixel format (e.g. `yuv420p`, `nv12`).
  final String? pixelFormat;

  /// Color primaries (e.g. `bt.709`, `bt.2020`).
  final String? primaries;

  /// 传输特性，例如 `pq`（HDR10）、`hlg`、`bt.1886`。
  final String? gamma;

  /// Rotation in degrees from the file's metadata.
  final int rotate;

  /// Display aspect ratio (width / height), if known.
  final double? aspect;

  /// All raw fields of the mpv node.
  final Map<String, Object?> raw;
}

/// `audio-params`：解码后（滤镜前）的音频格式。
final class MpvAudioParams {
  /// Creates audio parameters.
  const MpvAudioParams({
    this.format,
    this.sampleRate,
    this.channels,
    this.channelCount,
    this.raw = const {},
  });

  /// Parses the `audio-params` node.
  factory MpvAudioParams.fromNode(Map<String, Object?> m) => MpvAudioParams(
    format: m['format'] as String?,
    sampleRate: _int(m['samplerate']),
    channels: m['channels'] as String?,
    channelCount: _int(m['channel-count']),
    raw: m,
  );

  /// Sample format (e.g. `floatp`, `s16`, `s32`).
  final String? format;

  /// Sample rate in Hz.
  final int? sampleRate;

  /// Channel layout (e.g. `stereo`, `5.1`).
  final String? channels;

  /// Number of channels.
  final int? channelCount;

  /// All raw fields of the mpv node.
  final Map<String, Object?> raw;
}

/// 一个音频输出设备（`audio-device-list/N`）。
final class MpvAudioDevice {
  /// Creates a device description.
  const MpvAudioDevice({required this.name, required this.description});

  /// Parses an `audio-device-list` entry.
  factory MpvAudioDevice.fromNode(Map<String, Object?> m) => MpvAudioDevice(
    name: m['name'] as String? ?? '',
    description: m['description'] as String? ?? '',
  );

  /// Value for `audio-device` (e.g. `auto`, `wasapi/{guid}`).
  final String name;

  /// Human-readable name shown by the system.
  final String description;

  @override
  bool operator ==(Object other) =>
      other is MpvAudioDevice &&
      other.name == name &&
      other.description == description;

  @override
  int get hashCode => Object.hash(name, description);

  @override
  String toString() => 'MpvAudioDevice($name: $description)';
}

/// One seekable range of the demuxer cache (a `seekable-ranges` entry of
/// `demuxer-cache-state`): seeking inside it needs no new read from the
/// source.
final class MpvSeekableRange {
  /// Creates a range from [start] to [end].
  const MpvSeekableRange({required this.start, required this.end});

  /// Start of the cached range.
  final Duration start;

  /// End of the cached range.
  final Duration end;

  @override
  bool operator ==(Object other) =>
      other is MpvSeekableRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'MpvSeekableRange($start..$end)';
}

/// Demuxer cache state (`demuxer-cache-state`): how much is buffered ahead,
/// how many bytes the packet queue holds and which ranges are seekable.
///
/// Optional fields are null when mpv leaves the key out (no value yet, or
/// not applicable such as [fileCacheBytes] without `cache-on-disk`).
final class MpvDemuxerCacheState {
  /// Creates a cache state; [seekableRanges] defaults to none.
  const MpvDemuxerCacheState({
    this.cacheEnd,
    this.readerPts,
    this.cacheDuration,
    this.forwardBytes = 0,
    this.totalBytes = 0,
    this.fileCacheBytes,
    this.rawInputRate,
    this.eof = false,
    this.underrun = false,
    this.idle = false,
    this.bofCached = false,
    this.eofCached = false,
    this.seekableRanges = const [],
  });

  /// mpv itself caps `seekable-ranges` at 10 (`MAX_SEEK_RANGES`); the node
  /// is still external input, so keep at most this many.
  static const maxSeekableRanges = 64;

  /// Parses a `demuxer-cache-state` node; null for anything but a map
  /// (the property is unavailable while no file is loaded).
  ///
  /// Never throws: missing keys, wrong types, negative byte counts and
  /// non-finite times become null/0, and inverted ranges are dropped.
  static MpvDemuxerCacheState? fromNode(Object? v) {
    // Any map: readNode yields Map<String, Object?>, hand-built ones may not.
    if (v is! Map<Object?, Object?>) return null;
    final ranges = <MpvSeekableRange>[
      if (v['seekable-ranges'] case final List<Object?> list)
        for (final r in list.take(maxSeekableRanges))
          if (r case {'start': final Object? s, 'end': final Object? e})
            if ((_finiteDuration(s), _finiteDuration(e)) case (
              final start?,
              final end?,
            ) when end >= start)
              MpvSeekableRange(start: start, end: end),
    ]..sort((a, b) => a.start.compareTo(b.start));
    return MpvDemuxerCacheState(
      cacheEnd: _finiteDuration(v['cache-end']),
      readerPts: _finiteDuration(v['reader-pts']),
      cacheDuration: _finiteDuration(v['cache-duration']),
      forwardBytes: _nonNegativeInt(v['fw-bytes']) ?? 0,
      totalBytes: _nonNegativeInt(v['total-bytes']) ?? 0,
      fileCacheBytes: _nonNegativeInt(v['file-cache-bytes']),
      rawInputRate: _nonNegativeInt(v['raw-input-rate']),
      eof: v['eof'] == true,
      underrun: v['underrun'] == true,
      idle: v['idle'] == true,
      bofCached: v['bof-cached'] == true,
      eofCached: v['eof-cached'] == true,
      seekableRanges: List.unmodifiable(ranges),
    );
  }

  /// Timestamp of the end of the cached data (`cache-end`).
  final Duration? cacheEnd;

  /// Timestamp the decoder has read up to (`reader-pts`).
  final Duration? readerPts;

  /// Buffered duration ahead of [readerPts] (`cache-duration`).
  final Duration? cacheDuration;

  /// Bytes of packets queued ahead of the reader (`fw-bytes`).
  final int forwardBytes;

  /// Bytes held by the packet queue, forward and back (`total-bytes`).
  final int totalBytes;

  /// Bytes written to the disk cache (`file-cache-bytes`), when enabled.
  final int? fileCacheBytes;

  /// Estimated source read rate in bytes per second (`raw-input-rate`).
  final int? rawInputRate;

  /// Whether the demuxer reached the end of the file (`eof`).
  final bool eof;

  /// Whether the reader ran out of data (`underrun`).
  final bool underrun;

  /// Whether the demuxer is not reading ahead right now (`idle`).
  final bool idle;

  /// Whether the start of the file is cached (`bof-cached`).
  final bool bofCached;

  /// Whether the end of the file is cached (`eof-cached`).
  final bool eofCached;

  /// Seekable cached ranges, sorted by start (`seekable-ranges`).
  final List<MpvSeekableRange> seekableRanges;

  @override
  bool operator ==(Object other) =>
      other is MpvDemuxerCacheState &&
      other.cacheEnd == cacheEnd &&
      other.readerPts == readerPts &&
      other.cacheDuration == cacheDuration &&
      other.forwardBytes == forwardBytes &&
      other.totalBytes == totalBytes &&
      other.fileCacheBytes == fileCacheBytes &&
      other.rawInputRate == rawInputRate &&
      other.eof == eof &&
      other.underrun == underrun &&
      other.idle == idle &&
      other.bofCached == bofCached &&
      other.eofCached == eofCached &&
      _sameRanges(other.seekableRanges, seekableRanges);

  @override
  int get hashCode => Object.hash(
    cacheEnd,
    readerPts,
    cacheDuration,
    forwardBytes,
    totalBytes,
    fileCacheBytes,
    rawInputRate,
    eof,
    underrun,
    idle,
    bofCached,
    eofCached,
    Object.hashAll(seekableRanges),
  );

  @override
  String toString() =>
      'MpvDemuxerCacheState(ahead: $cacheDuration, '
      'fw: $forwardBytes B, total: $totalBytes B, '
      'ranges: ${seekableRanges.length})';

  static bool _sameRanges(List<MpvSeekableRange> a, List<MpvSeekableRange> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// 循环方式：`loop-file` / `loop-playlist` 的组合（对应 media_kit 的
/// `PlaylistMode.single` / `loop` / `none`）。
enum MpvLoopMode {
  /// Play the playlist once.
  none,

  /// Repeat the current file (`loop-file=inf`).
  file,

  /// Repeat the whole playlist (`loop-playlist=inf`).
  playlist,
}

/// 响度均衡（`replaygain`）：使用文件中的 ReplayGain 标签。
enum MpvReplayGain {
  /// Ignore ReplayGain tags.
  off('no'),

  /// Per-track gain.
  track('track'),

  /// Per-album gain (consistent loudness within an album).
  album('album');

  const MpvReplayGain(this.value);

  /// mpv value of `replaygain`.
  final String value;
}

/// Largest IEEE 754 double strictly below `2^63` (signed 64-bit int bound).
const _maxInt64Double = 9223372036854774784.0;
const _minInt64Double = -9223372036854775808.0;

int? _int(Object? v) => switch (v) {
  final int i => i,
  final double d
      when d.isFinite && d >= _minInt64Double && d <= _maxInt64Double =>
    d.round(),
  _ => null,
};

/// 秒（double）→ Duration。
Duration? _duration(Object? v) => switch (v) {
  final num n => Duration(microseconds: (n * 1e6).round()),
  _ => null,
};

/// 有限秒数 → Duration；NaN/inf 或微秒换算溢出（`round()` 会抛错）返回 null。
Duration? _finiteDuration(Object? v) {
  if (v is! num || !v.isFinite) return null;
  final us = v * 1e6;
  if (!us.isFinite || us < _minInt64Double || us > _maxInt64Double) return null;
  return Duration(microseconds: us.round());
}

/// 有限非负秒数 → Duration；缺失、负值、NaN/inf 或微秒换算溢出均返回 null。
Duration? _nonNegativeDuration(Object? v) {
  if (v is! num || !v.isFinite || v < 0) return null;
  final us = v * 1e6;
  if (!us.isFinite || us > _maxInt64Double) return null;
  return Duration(microseconds: us.round());
}

/// 非负整数；负数（只可能来自损坏的 node）与 NaN/inf 返回 null。
int? _nonNegativeInt(Object? v) => switch (v) {
  final int i when i >= 0 => i,
  final double d when d.isFinite && d >= 0 => d.round(),
  _ => null,
};

/// 供 Player 使用的公开转换函数。
Duration? secondsToDuration(Object? v) => _duration(v);

/// A failed or aborted load (`end-file` with reason `error`).
final class MpvPlaybackError {
  /// Creates an error for a failed playlist entry.
  const MpvPlaybackError({
    required this.error,
    required this.message,
    required this.playlistEntryId,
  });

  /// Typed mpv error, e.g. [MpvError.loadingFailed].
  final MpvError error;

  /// `mpv_error_string` of the error.
  final String message;

  /// Playlist entry that failed (`playlist-entry-id`).
  final int playlistEntryId;

  @override
  String toString() => 'MpvPlaybackError(${error.name}: $message)';
}

/// Image adjustments of the `brightness`/`contrast`/... properties, each an
/// integer in -100..100 (0 = unchanged).
enum MpvVideoAdjustment {
  /// Brightness (`brightness`).
  brightness('brightness'),

  /// Contrast (`contrast`).
  contrast('contrast'),

  /// Saturation (`saturation`).
  saturation('saturation'),

  /// Gamma (`gamma`).
  gamma('gamma'),

  /// Hue (`hue`).
  hue('hue');

  /// Creates an adjustment bound to its mpv [property].
  const MpvVideoAdjustment(this.property);

  /// mpv property name.
  final String property;
}

/// Pixel format of a raw screenshot (`screenshot-raw`'s second command
/// parameter). The four words are verbatim from the mpv argument table
/// (`native/mpv/player/command.c`, `format` OPT_CHOICE, default `bgr0`).
enum MpvScreenshotFormat {
  /// 8-bit BGRX, 4 bytes per pixel. The fourth byte is undefined padding,
  /// not an alpha channel (see [MpvScreenshot.format]).
  bgr0,

  /// 8-bit BGRA, 4 bytes per pixel.
  bgra,

  /// 8-bit RGBA, 4 bytes per pixel.
  rgba,

  /// 16-bit RGBA (little endian), 8 bytes per pixel.
  rgba64;

  /// The wire string sent as the `screenshot-raw` format parameter.
  /// Exhaustive on purpose: a newly added enum value without a mapping
  /// here is a compile-time error, never a silent free-form string.
  String get wireName => switch (this) {
    MpvScreenshotFormat.bgr0 => 'bgr0',
    MpvScreenshotFormat.bgra => 'bgra',
    MpvScreenshotFormat.rgba => 'rgba',
    MpvScreenshotFormat.rgba64 => 'rgba64',
  };
}

/// Uncompressed screenshot from `screenshot-raw`.
final class MpvScreenshot {
  /// Creates a screenshot from raw pixel data.
  const MpvScreenshot({
    required this.width,
    required this.height,
    required this.stride,
    required this.format,
    required this.data,
  });

  /// Parses the node returned by `screenshot-raw`; null if malformed.
  static MpvScreenshot? fromNode(Object? node) {
    if (node is! Map<String, Object?>) return null;
    final w = _int(node['w']), h = _int(node['h']), s = _int(node['stride']);
    final data = node['data'];
    if (w == null || h == null || s == null || data is! List<int>) return null;
    return MpvScreenshot(
      width: w,
      height: h,
      stride: s,
      format: node['format'] as String? ?? 'bgr0',
      data: data,
    );
  }

  /// Width in pixels.
  final int width;

  /// Height in pixels.
  final int height;

  /// Bytes per row (may exceed `width * 4`).
  final int stride;

  /// Pixel format, as requested via [Player.screenshot]'s `format`
  /// parameter: `bgr0` (8-bit BGRX), `bgra` (8-bit BGRA), `rgba`
  /// (8-bit RGBA) or `rgba64` (16-bit RGBA, little endian).
  ///
  /// The fourth byte of `bgr0` rows is an undefined padding byte — it is
  /// NOT an alpha channel, and `bgr0` data must not be treated as
  /// pre-multiplied BGRA. Prefer [MpvScreenshotFormat.rgba] when the bytes
  /// feed a consumer that interprets the fourth byte.
  final String format;

  /// Pixel rows, `stride * height` bytes.
  final List<int> data;
}

/// Snapshot of codec and stream facts for the current file (as shown in a
/// "media info" dialog). Fields are null when mpv does not know them.
final class MpvMediaInfo {
  /// Creates a media info snapshot.
  const MpvMediaInfo({
    this.path,
    this.fileFormat,
    this.fileSize,
    this.duration,
    this.videoCodec,
    this.width,
    this.height,
    this.fps,
    this.videoBitrate,
    this.pixelFormat,
    this.hwdec,
    this.audioCodec,
    this.audioSampleRate,
    this.audioChannels,
    this.audioBitrate,
  });

  /// Path or URL of the file.
  final String? path;

  /// Container format (`file-format`).
  final String? fileFormat;

  /// File size in bytes.
  final int? fileSize;

  /// Duration of the file.
  final Duration? duration;

  /// Video codec description (`video-codec`).
  final String? videoCodec;

  /// Width in pixels, if known.
  final int? width;

  /// Height in pixels, if known.
  final int? height;

  /// Container frame rate.
  final double? fps;

  /// Bits per second.
  final int? videoBitrate;

  /// Pixel format (e.g. `yuv420p`, `nv12`).
  final String? pixelFormat;

  /// Active hardware decoder, null for software decoding.
  final String? hwdec;

  /// Audio codec description (`audio-codec`).
  final String? audioCodec;

  /// Audio sample rate in Hz.
  final int? audioSampleRate;

  /// Audio channel count.
  final int? audioChannels;

  /// Bits per second.
  final int? audioBitrate;
}

/// Reads an int-ish mpv value.
int? nodeInt(Object? v) => _int(v);

/// Element-wise value equality for the unmodifiable lists carried by
/// [MpvPlaylistEvent]s.
bool _listContentEquals(List<Object?> a, List<Object?> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
