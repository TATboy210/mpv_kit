// STUB (RED stage of 34-03 Task 3): compiling declarations with deliberately
// missing queue/semaphore/cancel/timeout orchestration so the planned behavior
// tests can fail on their assertions. Replaced by the real implementation in
// GREEN.
library;

import 'dart:async';

import 'package:meta/meta.dart';

import 'thumbnail_models.dart';

/// The real frame-fetch function a worker provides (34-04 fills
/// `MpvWorkerFetchAdapter`); the pure-Dart tests inject hand-written fakes.
typedef ThumbnailFetchFn =
    Future<MpvThumbnailResult> Function(ThumbnailRequest request);

/// Lazy worker interface; the real headless-core worker lands in 34-04 (D6).
abstract interface class ThumbnailWorker {
  Future<MpvThumbnailResult> fetch(ThumbnailRequest request);

  Future<void> dispose();
}

typedef ThumbnailWorkerFactory = ThumbnailWorker Function(int slot);

final class ThumbnailEngine {
  ThumbnailEngine({
    String? libraryPath,
    int maxConcurrent = 1,
    int cacheMaxBytes = 67108864,
    Duration requestTimeout = const Duration(seconds: 30),
    Duration idleTimeout = const Duration(seconds: 30),
    ThumbnailWorkerFactory? workerFactory,
  }) : _fetchFn = null;

  @visibleForTesting
  ThumbnailEngine.forTesting({
    required ThumbnailFetchFn fetchFn,
    int maxConcurrent = 1,
    Duration requestTimeout = const Duration(seconds: 30),
    Duration idleTimeout = Duration.zero,
    void Function(int slot)? onWorkerDisposed,
  }) : _fetchFn = fetchFn;

  final ThumbnailFetchFn? _fetchFn;

  Future<MpvThumbnailResult> fetch({
    required String source,
    int? timeMs,
    int? maxWidth,
    int? maxHeight,
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) {
    final fetchFn = _fetchFn;
    if (fetchFn == null) {
      return Future<MpvThumbnailResult>.value(
        const MpvThumbnailFailure(
          reason: MpvThumbnailFailureReason.disposed,
          detail: 'no worker wired',
        ),
      );
    }
    return fetchFn(
      ThumbnailRequest(
        source: source,
        timeMs: timeMs,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        priority: priority,
      ),
    );
  }

  Stream<ThumbnailProgress> pregenerate(
    List<ThumbnailRequest> requests, {
    ThumbnailPriority priority = ThumbnailPriority.background,
  }) async* {
    yield ThumbnailProgress(
      completed: 0,
      total: requests.length,
      failed: 0,
    );
  }

  void cancel(String cacheKey) {}

  void cancelAll() {}

  Stream<String> get evictions => const Stream<String>.empty();

  Future<void> dispose() async {}

  @visibleForTesting
  int get aliveWorkerCount => 0;
}
