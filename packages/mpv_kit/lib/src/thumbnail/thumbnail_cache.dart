// STUB (RED stage of 34-03 Task 2): compiling declarations with deliberately
// missing LRU / dedup / invalidation behavior so the planned behavior tests
// can fail on their assertions. Replaced by the real implementation in GREEN.
library;

import 'dart:io';

import 'thumbnail_models.dart';

class ThumbnailCache {
  ThumbnailCache({
    this.maxBytes = 67108864,
    this.fetchFn,
    this.statFn,
  });

  final int maxBytes;
  final Future<MpvThumbnailResult> Function(
    String source,
    int timeMs,
    int? maxWidth,
    int? maxHeight,
  )? fetchFn;
  final FileStat? Function(String path)? statFn;

  Stream<String> get evictions => const Stream<String>.empty();

  Future<MpvThumbnailResult> get({
    required String source,
    required int resolvedTimeMs,
    int? maxWidth,
    int? maxHeight,
  }) async {
    final fetch = fetchFn;
    if (fetch == null) {
      return const MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.disposed,
        detail: 'no fetchFn wired',
      );
    }
    return fetch(source, resolvedTimeMs, maxWidth, maxHeight);
  }

  void invalidate(String source) {}

  void close() {}
}

String cacheKeyFor({
  required String source,
  required int resolvedTimeMs,
  int? maxWidth,
  int? maxHeight,
}) => source;
