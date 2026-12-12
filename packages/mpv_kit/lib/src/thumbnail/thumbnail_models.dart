// STUB (RED stage of 34-03 Task 1): compiling declarations with a
// deliberately wrong fitIntoBox body so the planned behavior tests can fail
// on their assertions. Replaced by the real implementation in GREEN.
library;

import '../player/models.dart';

enum ThumbnailPriority { visible, nearCursor, background }

enum MpvThumbnailFailureReason {
  audioOnly,
  noVideoTrack,
  unsupportedContent,
  networkStream,
  seekFailure,
  corruptOrDrm,
  timeout,
  cancelled,
  disposed,
}

final class ThumbnailRequest {
  const ThumbnailRequest({
    required this.source,
    this.timeMs,
    this.maxWidth,
    this.maxHeight,
    this.priority = ThumbnailPriority.background,
    this.resolvedTimeMs,
  });

  final String source;
  final int? timeMs;
  final int? maxWidth;
  final int? maxHeight;
  final ThumbnailPriority priority;
  final int? resolvedTimeMs;

  ThumbnailRequest withResolvedTime(int resolvedTimeMs) => ThumbnailRequest(
    source: source,
    timeMs: timeMs,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    priority: priority,
    resolvedTimeMs: resolvedTimeMs,
  );
}

sealed class MpvThumbnailResult {
  const MpvThumbnailResult();
}

final class MpvThumbnailSuccess extends MpvThumbnailResult {
  const MpvThumbnailSuccess({
    required this.screenshot,
    required this.cacheKey,
    required this.elapsed,
  });

  final MpvScreenshot screenshot;
  final String cacheKey;
  final Duration elapsed;
}

final class MpvThumbnailFailure extends MpvThumbnailResult {
  const MpvThumbnailFailure({required this.reason, this.detail = ''});

  final MpvThumbnailFailureReason reason;
  final String detail;

  @override
  String toString() =>
      'MpvThumbnailFailure(${reason.name}${detail.isEmpty ? '' : ': $detail'})';
}

final class ThumbnailProgress {
  const ThumbnailProgress({
    required this.completed,
    required this.total,
    required this.failed,
  });

  final int completed;
  final int total;
  final int failed;

  ThumbnailProgress advance({required bool success}) => ThumbnailProgress(
    completed: completed + (success ? 1 : 0),
    total: total,
    failed: failed + (success ? 0 : 1),
  );

  ThumbnailProgress cancelOne() => ThumbnailProgress(
    completed: completed,
    total: total - 1,
    failed: failed,
  );

  ThumbnailProgress copyWith({int? completed, int? total, int? failed}) =>
      ThumbnailProgress(
        completed: completed ?? this.completed,
        total: total ?? this.total,
        failed: failed ?? this.failed,
      );
}

(int, int) fitIntoBox({
  required int sourceWidth,
  required int sourceHeight,
  int? maxWidth,
  int? maxHeight,
}) {
  // STUB: identity — scaling not implemented yet (RED).
  return (sourceWidth, sourceHeight);
}
