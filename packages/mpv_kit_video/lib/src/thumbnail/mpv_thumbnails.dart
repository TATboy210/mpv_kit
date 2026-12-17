/// MpvThumbnails — the thumbnail convenience facade for apps (Phase 34,
/// THMB-07/THMB-06; plan 34-06 Task 3; decided in 34-DECISIONS.md §A D5).
///
/// 边界声明（裁定）：本文件保持零 `import 'dart:ui'`（verify 门锚定
/// `^import 'dart:ui'` 计数 == 0；散文提及 dart:ui 不撞计数门）——像素到
/// `ui.Image` 的解码链只存在于 `thumbnail_image.dart` / `thumbnail_provider.dart`，
/// widget 仅类型引用。app 持有门面、门面持有引擎（无 static 单例——热重启
/// static 归零而 core 存活；RESEARCH Anti-Patterns 逐字）。
///
/// **构造零副作用（裁定收紧点——比 Anime4k 构造绑定闭包更严）**：公共构造仅存
/// 引用——不建 engine、不订阅 `playlistEvents`、不 IO（RESEARCH Pitfall 10：
/// 构造副作用与热重启孤儿）。[start] 才惰性建 engine（缺省时）+ 订阅
/// `player.playlistEvents` + 接通 evictions → provider evict 联动。
///
/// Orchestration map (THMB-05 公平性带序的便捷层半边；Architecture Diagram
/// 便捷层五步):
///
/// - `EntriesAdded` → 新条目按需取帧 `priority: visible`（暖引擎 LRU，可见
///   widget 的 provider fetch 随即命中）+ 其余条目整表 `priority: background`
///   预生成；
/// - `CurrentChanged` → 光标附近带（[nearCursorRadius]，缺省 ±2 条目）
///   `priority: nearCursor` 预生成；
/// - 带序即引擎派发序：visible < nearCursor < background（THMB-05）。
///
/// 进度流（THMB-06 便捷层消费面）：[progress] 经自身 broadcast controller
/// **透传**引擎 `pregenerate` 流的 `{completed, total, failed}`——取消不计
/// completed 的记账在引擎侧，门面零改写。
///
/// `_opSeq` 作废计数（Anime4k 形态移植）：[start] 与父级 `playlistEvents`
/// 流关闭（player dispose/重启）时递增；在途编排回调捕获序号，序号不匹配即
/// 丢弃——父级关闭后旧编排不得再触碰新纪元。
///
/// Freeze-invisible by the `MpvCreateLease` precedent: [MpvThumbnails] and
/// [ThumbnailEngineFace] are exported by the package barrel, but they add zero
/// members to `Mpv` or `Player` — the api-freeze reflection test only reflects
/// those two classes (never add these types to its `_baseline` keys).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mpv_kit/mpv_kit.dart';

import 'thumbnail_provider.dart';

/// The narrow engine face the convenience layer consumes (S8 注入缝).
///
/// `ThumbnailEngine` 是 `final class`（库外禁 implements）——本接口以**组合适配**
/// 承载真实引擎（[_RealEngineAdapter] 逐方法委派），测试的手写假引擎直接
/// implements 本接口（零 mock 包、零 libmpv）。面 = 34-03 冻结契约的子集：
/// fetch / pregenerate / evictions / dispose + `cancelAll`（34-09 M2：便捷层
/// 只在**自己所有**的引擎上消费 cancelAll——注入引擎的他人请求不得被牵连，
/// owning 语义见 `MpvThumbnails` 的批次停止路径）。
abstract interface class ThumbnailEngineFace {
  /// One fetch round (engine face never throws media errors — typed result).
  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority,
  });

  /// One pregenerate batch (single-subscription progress stream).
  Stream<ThumbnailProgress> pregenerate(
    List<ThumbnailRequest> requests, {
    ThumbnailPriority priority,
  });

  /// Engine LRU eviction broadcast (keys for [MpvThumbnailProvider.handleEviction]).
  Stream<String> get evictions;

  /// Cancels every outstanding engine request — queued jobs are dropped and
  /// in-flight rounds settle typed `cancelled` (34-09 M2: consumed by the
  /// facade only for engines it owns; an injected engine's other requests
  /// must not be touched).
  void cancelAll();

  /// Idempotent teardown.
  Future<void> dispose();
}

/// Composition adapter over the real [ThumbnailEngine] (34-03 frozen face) —
/// zero behavior of its own, every member a delegation.
final class _RealEngineAdapter implements ThumbnailEngineFace {
  _RealEngineAdapter(this._engine);

  final ThumbnailEngine _engine;

  @override
  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) => _engine.fetch(
    source: source,
    timeMs: timeMs,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    priority: priority,
  );

  @override
  Stream<ThumbnailProgress> pregenerate(
    List<ThumbnailRequest> requests, {
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) => _engine.pregenerate(requests, priority: priority);

  @override
  Stream<String> get evictions => _engine.evictions;

  @override
  void cancelAll() => _engine.cancelAll();

  @override
  Future<void> dispose() => _engine.dispose();
}

/// 播放列表缩略图便捷门面（D5 命名定稿；app 持有、禁 static 单例）。
final class MpvThumbnails {
  /// Creates the facade bound to [player]. 构造零副作用（裁定收紧点）——仅存
  /// 引用。缺省 engine 时 [start] 惰性创建并**由本门面持有**（[dispose] 关闭）；
  /// 注入 [engine] 时所有权在外（app 持有、app 自行 dispose——本门面 [dispose]
  /// 不关它，doc 照 Task 1 所有权移交惯例一致化）。
  MpvThumbnails(Player player, {ThumbnailEngine? engine})
    : _player = player,
      _injectedEngine = engine,
      _injectedFace = null,
      _playlistEvents = null,
      nearCursorRadius = 2;

  /// Test seam (Anime4k.forTesting precedent): injects the playlist event
  /// source and an engine face so orchestration tests run on hand-written
  /// fakes with zero libmpv. The injected [engine] is treated as
  /// facade-owned ([dispose] calls it — the THMB-08 便捷层半边 assertion
  /// surface). [nearCursorRadius] bounds the CurrentChanged band.
  @visibleForTesting
  MpvThumbnails.forTesting({
    required Stream<MpvPlaylistEvent> playlistEvents,
    required ThumbnailEngineFace engine,
    this.nearCursorRadius = 2,
  }) : _player = null,
       _injectedEngine = null,
       _injectedFace = engine,
       _playlistEvents = playlistEvents;

  final Player? _player;
  final ThumbnailEngine? _injectedEngine;
  final ThumbnailEngineFace? _injectedFace;
  final Stream<MpvPlaylistEvent>? _playlistEvents;

  /// 光标附近带半径（条目数；CurrentChanged 的 nearCursor 预生成范围）。
  final int nearCursorRadius;

  ThumbnailEngineFace? _engineFace;
  bool _ownsEngine = false;
  bool _started = false;
  bool _disposed = false;
  int _opSeq = 0;

  StreamSubscription<MpvPlaylistEvent>? _eventsSub;
  StreamSubscription<String>? _evictionsSub;

  /// 本门面自己在途的 pregenerate 订阅（34-09 M2 的批次停止半边）：
  /// "本门面正在流式消费什么"的单一归属——dispose / parent-close 取消它们，
  /// 引擎侧生成器在下一个进度 yield 处终止（在途一回合自然收尾是引擎的
  /// 不可强杀既定语义），后续条目不再取帧。
  final List<StreamSubscription<ThumbnailProgress>> _batchSubs =
      <StreamSubscription<ThumbnailProgress>>[];
  final StreamController<ThumbnailProgress> _progress =
      StreamController<ThumbnailProgress>.broadcast();

  /// provider 路由记账（单一归属照 handle_lease 纪律）：`_providers` 是
  /// "哪个 provider 活着"的唯一事实；`_providersByEngineKey` 是"引擎缓存键
  /// → provider"的唯一事实（成功时登记——只有成功帧会进引擎 LRU 也才可能
  /// 被逐出）。provider 内部的 `_keysByEngineKey` 只管自己的 ImageCache evict
  /// 解析——两处记账职责不同、互不重复。
  final Map<MpvThumbnailKey, MpvThumbnailProvider> _providers =
      <MpvThumbnailKey, MpvThumbnailProvider>{};
  final Map<String, MpvThumbnailProvider> _providersByEngineKey =
      <String, MpvThumbnailProvider>{};

  /// 最近一次 `EntriesAdded` 交付的全量快照（事件负载原样持有、零增量维护
  /// ——projection 纪律保持；CurrentChanged 只带 index，带内条目名从这里
  /// 解析）。
  List<MpvPlaylistEntry> _lastSnapshot = const [];

  /// 进度流（THMB-06 便捷层消费面）：broadcast 透传引擎 `pregenerate` 的
  /// `{completed, total, failed}`；dispose 后关闭（listener 必收到 done）。
  Stream<ThumbnailProgress> get progress => _progress.stream;

  /// Starts the facade：幂等（已 start / 已 dispose 直接返回）→ 惰性建 engine
  /// （缺省时）→ 订阅 `playlistEvents`（broadcast getter，player.dart:673 形状）
  /// → evictions 流接 provider evict 联动（Pitfall 11）。递增 `_opSeq` 开启
  /// 新纪元（作废此前在途编排）。
  void start() {
    if (_started || _disposed) {
      return;
    }
    _started = true;
    _opSeq++;
    final injectedFace = _injectedFace;
    if (injectedFace != null) {
      // forTesting seam: the injected face is facade-owned (dispose asserts
      // fire — the THMB-08 便捷层半边 observation port).
      _ownsEngine = true;
      _engineFace = injectedFace;
    } else {
      _engineFace = _attachDefaultEngine();
    }
    final face = _engineFace!;
    final seq = _opSeq;
    _evictionsSub = face.evictions.listen((cacheKey) {
      if (_disposed || seq != _opSeq) {
        return;
      }
      _providersByEngineKey.remove(cacheKey)?.handleEviction(cacheKey);
    });
    final events = _playlistEvents ?? _player!.playlistEvents;
    _eventsSub = events.listen(
      _onPlaylistEvent,
      onDone: () {
        // 父级关闭（player dispose/重启）：关闭订阅即作废在途编排——递增
        // 纪元号，旧回调不得再触碰新纪元（Anime4k `_opSeq` 形态移植）。
        // M2 (34-09): 纪元号只丢进度事件，批本体仍在解码——同时停掉本
        // 门面自己的批次（owning 语义见 [_stopOwnBatches]）。
        _opSeq++;
        _stopOwnBatches();
      },
    );
  }

  /// Creates (or wraps) an on-demand [MpvThumbnailProvider] wired to the
  /// engine fetch face with `priority: visible`（可见区按需带）。The provider
  /// is registered for eviction routing; each provider instance is cheap and
  /// ImageCache dedups by key equality.
  MpvThumbnailProvider providerFor({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
  }) {
    final key = MpvThumbnailKey(
      source: source,
      timeMs: timeMs,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
    final provider = MpvThumbnailProvider(key: key, fetch: _fetchForProvider);
    _providers[key] = provider;
    return provider;
  }

  /// Idempotent teardown（幂等闸首行 + finally 收流，video_controller :538-551
  /// 逐字形状——THMB-08 路径四的便捷层半边）：退订两个流、关闭持有的 engine
  /// （所有权规则见 [MpvThumbnails] 构造 doc）、清空路由记账、关闭进度流
  /// （listener 必收到 done）。注入引擎且所有权在外时不关 engine。
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    try {
      await _eventsSub?.cancel();
      _eventsSub = null;
      await _evictionsSub?.cancel();
      _evictionsSub = null;
      _stopOwnBatches();
      if (_ownsEngine) {
        await _engineFace?.dispose();
      }
    } finally {
      _providers.clear();
      _providersByEngineKey.clear();
      _closeProgress();
    }
  }

  /// Stops the batches THIS facade started (34-09 M2 owning semantics):
  /// every own batch subscription is cancelled — the engine-side generator
  /// then terminates at its next progress yield, so at most the one
  /// in-flight round completes (the engine's documented un-killable-round
  /// face) and no further items decode. An engine the facade OWNS is
  /// additionally `cancelAll`ed: its outstanding rounds settle typed
  /// `cancelled`. An INJECTED engine is never `cancelAll`ed here — its
  /// ownership is the caller's and the call would take down the caller's
  /// unrelated requests; only this facade's own batches stop (the
  /// minimal-correct semantics the engine API admits: the engine exposes
  /// per-key cancel, not per-batch handles, so subscription cancel is the
  /// injection-safe stop).
  void _stopOwnBatches() {
    for (final sub in _batchSubs) {
      sub.cancel();
    }
    _batchSubs.clear();
    if (_ownsEngine) {
      _engineFace?.cancelAll();
    }
  }

  /// Closes [_progress] unless already closed, retrying once in a microtask
  /// if a dispatch was still unwinding (video_controller `_closeEvents` 形状;
  /// dispose is re-enterable from a synchronous progress listener).
  void _closeProgress() {
    if (_progress.isClosed) {
      return;
    }
    try {
      unawaited(_progress.close());
    } on StateError {
      scheduleMicrotask(() {
        if (!_progress.isClosed) {
          unawaited(_progress.close());
        }
      });
    }
  }

  ThumbnailEngineFace _attachDefaultEngine() {
    final engine = _injectedEngine;
    _ownsEngine = engine == null; // 注入即外部所有权；缺省创建即门面持有
    return _RealEngineAdapter(engine ?? ThumbnailEngine());
  }

  void _onPlaylistEvent(MpvPlaylistEvent event) {
    if (_disposed || _engineFace == null) {
      return;
    }
    final seq = _opSeq;
    switch (event) {
      case MpvPlaylistEntriesAdded(:final entries, :final snapshot):
        _lastSnapshot = snapshot;
        // 可见区按需：新条目 visible 暖取（widget provider 随即 LRU 命中）。
        for (final entry in entries) {
          unawaited(_warmFetch(entry.filename, seq));
        }
        // 其余整表 background 预生成（引擎在途去重吸收重复键）。
        final newSources = entries.map((e) => e.filename).toSet();
        final rest = [
          for (final e in snapshot)
            if (!newSources.contains(e.filename)) e,
        ];
        _runBatch(rest, ThumbnailPriority.background, seq);
      case MpvPlaylistCurrentChanged(:final index):
        // 光标附近带 nearCursor 预生成（THMB-05 公平性带的便捷层编排）。
        if (index < 0 || _lastSnapshot.isEmpty) {
          return;
        }
        final lo = (index - nearCursorRadius).clamp(0, _lastSnapshot.length - 1);
        final hi = (index + nearCursorRadius).clamp(0, _lastSnapshot.length - 1);
        _runBatch(_lastSnapshot.sublist(lo, hi + 1), ThumbnailPriority.nearCursor, seq);
      case _:
        // EntriesRemoved / Reordered / EntryUpdated / PlayingChanged：无编排
        // （移除条目的缓存由引擎 LRU 预算自然老化——THMB-04 面）。
        break;
    }
  }

  Future<void> _warmFetch(String source, int seq) async {
    final face = _engineFace;
    if (face == null || _disposed || seq != _opSeq) {
      return;
    }
    // timeMs: null = 引擎默认（D1 percent-10，34-04 解析）。
    await face.fetch(source: source, priority: ThumbnailPriority.visible);
  }

  void _runBatch(
    List<MpvPlaylistEntry> entries,
    ThumbnailPriority priority,
    int seq,
  ) {
    if (entries.isEmpty) {
      return;
    }
    final face = _engineFace;
    if (face == null || _disposed) {
      return;
    }
    final requests = [
      for (final entry in entries)
        ThumbnailRequest(source: entry.filename),
    ];
    // 透传保真：门面零改写引擎记账（THMB-06）；序号不匹配即丢弃（作废）。
    // 订阅入册 [_batchSubs]（M2, 34-09）——dispose / parent-close 经
    // [_stopOwnBatches] 取消，批不再推进。
    late final StreamSubscription<ThumbnailProgress> sub;
    sub = face.pregenerate(requests, priority: priority).listen(
      (p) {
        if (!_disposed && seq == _opSeq) {
          _progress.add(p);
        }
      },
      onError: (Object error) {
        if (!_disposed && seq == _opSeq) {
          _progress.addError(error);
        }
      },
      onDone: () {
        _batchSubs.remove(sub);
      },
    );
    _batchSubs.add(sub);
  }

  Future<MpvThumbnailResult> _fetchForProvider(MpvThumbnailKey key) async {
    final face = _engineFace;
    if (face == null || _disposed) {
      return MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.disposed,
        detail: 'MpvThumbnails not started (call start() first)',
      );
    }
    final result = await face.fetch(
      source: key.source,
      timeMs: key.timeMs,
      maxWidth: key.maxWidth,
      maxHeight: key.maxHeight,
      priority: ThumbnailPriority.visible,
    );
    switch (result) {
      case MpvThumbnailSuccess(:final cacheKey):
        if (!_disposed) {
          final provider = _providers[key];
          if (provider != null) {
            _providersByEngineKey[cacheKey] = provider;
          }
        }
      case MpvThumbnailFailure():
        break;
    }
    return result;
  }
}
