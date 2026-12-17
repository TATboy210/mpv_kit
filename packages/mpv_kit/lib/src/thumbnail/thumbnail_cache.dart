/// Byte-budgeted LRU cache + in-flight dedup + local-file invalidation for
/// thumbnail frames (Phase 34, THMB-04; decided in 34-DECISIONS.md §A D2/D3).
///
/// 本文件是 thumbnail 目录内唯一允许 dart:io 的文件——本地文件的失效判据
/// （size + mtime）经 FileStat 读取；零 Flutter import。其余两个 thumbnail
/// 文件（models / engine）保持零文件面，引擎本体可在任何平台无阻塞加载。
///
/// Freeze-invisible by the `MpvCreateLease` precedent (33-DECISIONS §A D1):
/// this class is exported by the package barrel, but it adds zero members to
/// `Mpv` or `Player` — the api-freeze reflection test only reflects those two
/// classes, so a new class stays invisible to the frozen assertions.
///
/// Contract (34-DECISIONS.md §A):
///
/// - D2: the default byte budget is 67108864 (64 MiB), injectable per
///   instance. The `_bytes` counter is the single accounting point — the one
///   owner of the "how many cached bytes" fact (handle_lease 纪律：互斥状态
///   必须单一归属)；every insertion, eviction and invalidation moves it.
/// - D3: the key is `cacheKeyFor` — normalized source, the engine-resolved
///   time point, and the target box. `MpvPlaylistEntry.id` is **not** an
///   input (ruling 2026-12-04: opaque, instance-scoped). Non-file URI keys
///   skip the invalidation check (the probe returns null → documented skip).
/// - 失败态永不入缓存：a fetch failure is returned to the caller and
///   discarded — nothing is stored, no eviction is broadcast, so the next
///   get retries the fetch. 失败可重试性由调用方决定.
/// - LRU order is the plain insertion order of a `LinkedHashMap`: a hit
///   re-inserts the key at the newest end; eviction walks from the oldest
///   end until the budget fits. An entry larger than the whole budget is
///   never cached and is broadcast on [evictions] (it "evicts itself").
/// - In-flight dedup: concurrent gets of one key share one fetch future
///   (putIfAbsent semantics); after completion the entry is served from the
///   LRU and the in-flight slot is released.
/// - 与 Flutter ImageCache 的分层关系（Don't Hand-Roll 表逐字）：引擎层 LRU
///   是唯一真值，框架 `ImageCache` 只是便捷层兜底——两套 LRU 会互相漂移。
library;

import 'dart:async';
import 'dart:io';

import 'thumbnail_models.dart';

/// The production (size, mtime) stat probe (D3) — what the engine's cache
/// construction injects (34-09 H3: the D3 invalidation is a cache-key
/// contract, so the production constructor wires it; the pre-34-09 engine
/// constructed its cache without a probe and the whole invalidation path
/// sat dead). Any read failure (missing file, odd scheme, permission face)
/// lands null → the invalidation check is skipped for that source, exactly
/// the documented non-file behavior. Lives here because this file is the
/// only thumbnail-layer dart:io import point (the engine file stays
/// dart:io-free and cannot name `FileStat`).
FileStat? thumbnailStatProbe(String path) {
  try {
    return File(path).statSync();
  } on Object {
    return null;
  }
}

/// D3 缓存键组成：`规范化 source|t=<解析后时间点>|box=<maxW>x<maxH>`。
///
/// 规范化 = 反斜杠统一为正斜杠 + 去掉前导 `./`；盒两边可为 null（`*`）。
/// `MpvPlaylistEntry.id` 不是入参（裁定 2026-12-04）——同一源、同一时间点、
/// 同一目标盒的两条播放列表条目共享同一键。
String cacheKeyFor({
  required String source,
  required int resolvedTimeMs,
  int? maxWidth,
  int? maxHeight,
}) {
  final normalized = _normalize(source);
  final box = '${maxWidth ?? '*'}x${maxHeight ?? '*'}';
  return '$normalized|t=$resolvedTimeMs|box=$box';
}

String _normalize(String source) {
  var normalized = source.replaceAll(r'\', '/');
  while (normalized.startsWith('./')) {
    normalized = normalized.substring(2);
  }
  return normalized;
}

final class _CacheEntry {
  const _CacheEntry(
    this.value,
    this.bytes,
    this.source,
    this.statSize,
    this.statModifiedMs,
  );

  final MpvThumbnailSuccess value;
  final int bytes;
  final String source;
  final int? statSize;
  final int? statModifiedMs;
}

/// Thumbnail frame LRU cache（字节预算 + 在途去重 + 本地文件失效）。
///
/// [maxBytes] 的 D2 默认值 67108864（64 MiB）；[fetchFn] 是未命中时的取帧
/// 缝（注入即纯 Dart 可测——真实 worker 取帧由引擎接线）；[statFn] 是失效
/// 探针：对非 file 路径返回 null 即跳过失效检查（D3 documented），返回
/// null 探针不存在时整条失效判据关闭（引擎默认构造不注入探针，生产接线
/// 由 34-04+ 完成）。
class ThumbnailCache {
  /// Creates a cache with the D2 byte budget and injectable fetch/stat seams.
  ThumbnailCache({
    int maxBytes = 67108864,
    Future<MpvThumbnailResult> Function(
      String source,
      int timeMs,
      int? maxWidth,
      int? maxHeight,
    )?
    fetchFn,
    FileStat? Function(String path)? statFn,
  }) : _maxBytes = maxBytes,
       _fetchFn = fetchFn,
       _statFn = statFn;

  final int _maxBytes;
  final Future<MpvThumbnailResult> Function(
    String source,
    int timeMs,
    int? maxWidth,
    int? maxHeight,
  )?
  _fetchFn;
  final FileStat? Function(String path)? _statFn;

  /// Insertion order = LRU order（RESEARCH Pattern 2 骨架）。
  final Map<String, _CacheEntry> _lru = <String, _CacheEntry>{};
  final Map<String, Future<MpvThumbnailResult>> _inFlight =
      <String, Future<MpvThumbnailResult>>{};
  final StreamController<String> _evictions =
      StreamController<String>.broadcast();
  bool _closed = false;

  /// The single accounting point for cached bytes（D2）：every insert, evict
  /// and invalidation is the only writer.
  int _bytes = 0;

  /// Broadcast of every key leaving the cache，三源统一：LRU 预算逐出、
  /// (size, mtime) 失效、超预算单条目自弃。Convenience layers (34-06) use
  /// it to evict matching provider keys (RESEARCH Pitfall 11).
  Stream<String> get evictions => _evictions.stream;

  /// Synchronous hit check（引擎「fetch 命中查 LRU」的入口）：returns the
  /// cached success, refreshing the key to most-recently-used, or null on
  /// miss/invalidation. Does not consult [fetchFn].
  MpvThumbnailResult? peek(String key) => _lookup(key);

  /// Returns the cached value, joins the in-flight fetch, or triggers one.
  ///
  /// [fetchFn] overrides the constructor seam for this call — the engine
  /// routes each job's round through its slot worker this way (D6 pool
  /// condition); concurrent same-key callers dedup onto whichever closure
  /// started first (one key is one piece of content, so the worker choice
  /// is not observable in the result).
  ///
  /// Success results are cached (budgeted); failures are returned and never
  /// stored — the next get retries (失败可重试性由调用方决定).
  Future<MpvThumbnailResult> get({
    required String source,
    required int resolvedTimeMs,
    int? maxWidth,
    int? maxHeight,
    Future<MpvThumbnailResult> Function(
      String source,
      int timeMs,
      int? maxWidth,
      int? maxHeight,
    )?
    fetchFn,
  }) {
    final key = cacheKeyFor(
      source: source,
      resolvedTimeMs: resolvedTimeMs,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
    final hit = _lookup(key);
    if (hit != null) {
      return Future<MpvThumbnailResult>.value(hit);
    }
    return _inFlight.putIfAbsent(
      key,
      () => _load(key, source, resolvedTimeMs, maxWidth, maxHeight, fetchFn),
    );
  }

  /// Explicit invalidation of every key of [source]（34-06 门面在文件变更
  /// 事件时可用）；each dropped key is broadcast on [evictions].
  void invalidate(String source) {
    final prefix = '${_normalize(source)}|';
    for (final key in _lru.keys.toList()) {
      if (!key.startsWith(prefix)) continue;
      final entry = _lru.remove(key);
      if (entry == null) continue;
      _bytes -= entry.bytes;
      _broadcast(key);
    }
  }

  /// Closes the evictions stream. Idempotent; called by the engine dispose.
  void close() {
    if (_closed) return;
    _closed = true;
    _evictions.close();
  }

  MpvThumbnailResult? _lookup(String key) {
    final entry = _lru.remove(key);
    if (entry == null) return null;
    if (_statChanged(entry)) {
      // (size, mtime) invalidation (D3): the entry leaves the cache here.
      // 34-09 H3 completion: settle the byte accounting (the pre-fix face
      // dropped the map entry but never paid back `_bytes` — a permanent
      // overcount driving premature evictions) and broadcast the eviction —
      // the documented 三源统一 face ("LRU 预算逐出、(size, mtime) 失效、
      // 超预算单条目自弃") names the stat face as a broadcast source, and
      // the convenience layers must see the invalidation to evict their
      // ImageCache entries.
      _bytes -= entry.bytes;
      _broadcast(key);
      return null;
    }
    _lru[key] = entry; // refresh to most-recently-used
    return entry.value;
  }

  bool _statChanged(_CacheEntry entry) {
    final probe = _statFn;
    if (probe == null) return false;
    if (entry.statSize == null || entry.statModifiedMs == null) return false;
    final stat = probe(entry.source);
    if (stat == null) return false; // non-file path -> skip (D3 documented)
    return stat.size != entry.statSize ||
        stat.modified.millisecondsSinceEpoch != entry.statModifiedMs;
  }

  Future<MpvThumbnailResult> _load(
    String key,
    String source,
    int resolvedTimeMs,
    int? maxWidth,
    int? maxHeight,
    Future<MpvThumbnailResult> Function(
      String source,
      int timeMs,
      int? maxWidth,
      int? maxHeight,
    )?
    fetchFnOverride,
  ) async {
    try {
      final fetch = fetchFnOverride ?? _fetchFn;
      MpvThumbnailResult result;
      if (fetch == null) {
        result = const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'ThumbnailCache has no fetchFn wired',
        );
      } else {
        try {
          result = await fetch(source, resolvedTimeMs, maxWidth, maxHeight);
        } on Object catch (error) {
          // Never-throw contract: a throwing fetchFn lands typed (D9). An
          // unexpected throw while reading media is closest to corruptOrDrm.
          result = MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.corruptOrDrm,
            detail: error.toString(),
          );
        }
      }
      if (result is MpvThumbnailSuccess) {
        _put(key, source, result);
      }
      return result;
    } finally {
      unawaited(_inFlight.remove(key));
    }
  }

  void _put(String key, String source, MpvThumbnailSuccess value) {
    final bytes = value.screenshot.data.length;
    final putStat = _statFn?.call(source);
    // Drop a stale entry for the same key first (single accounting: the byte
    // counter must never double-count a key).
    final existing = _lru.remove(key);
    if (existing != null) {
      _bytes -= existing.bytes;
    }
    // An entry larger than the whole budget is never cached — it evicts
    // itself (D2) and is broadcast so consumers can react.
    if (bytes > _maxBytes) {
      _broadcast(key);
      return;
    }
    // Evict from the oldest end until the new entry fits.
    while (_bytes + bytes > _maxBytes && _lru.isNotEmpty) {
      final oldest = _lru.keys.first;
      final entry = _lru.remove(oldest);
      if (entry == null) break;
      _bytes -= entry.bytes;
      _broadcast(oldest);
    }
    _lru[key] = _CacheEntry(
      value,
      bytes,
      source,
      putStat?.size,
      putStat?.modified.millisecondsSinceEpoch,
    );
    _bytes += bytes;
  }

  void _broadcast(String key) {
    if (!_closed) {
      _evictions.add(key);
    }
  }
}
