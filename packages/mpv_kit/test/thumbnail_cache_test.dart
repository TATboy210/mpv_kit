// Pure-Dart unit tests: thumbnail request/result models, the nine-reason
// failure taxonomy, fit-in-box math, the byte-budgeted LRU cache, and the
// engine's priority-band queue, semaphore, cancellation and timeout
// orchestration. None of these need libmpv.
@TestOn('vm')
library;

import 'package:mpv_kit/src/player/models.dart' show MpvScreenshot;
import 'package:mpv_kit/src/thumbnail/thumbnail_models.dart';
import 'package:test/test.dart';

void main() {
  group('thumbnail models fit-in-box', () {
    test('scales down preserving aspect ratio (landscape)', () {
      expect(
        fitIntoBox(
          sourceWidth: 640,
          sourceHeight: 360,
          maxWidth: 320,
          maxHeight: 320,
        ),
        (320, 180),
      );
    });

    test('scales down preserving aspect ratio (portrait)', () {
      expect(
        fitIntoBox(
          sourceWidth: 360,
          sourceHeight: 640,
          maxWidth: 320,
          maxHeight: 320,
        ),
        (180, 320),
      );
    });

    test('never upscales (parity table e: min(scale, 1))', () {
      expect(
        fitIntoBox(
          sourceWidth: 240,
          sourceHeight: 180,
          maxWidth: 320,
          maxHeight: 320,
        ),
        (240, 180),
      );
    });

    test('a null side leaves that side unconstrained', () {
      expect(
        fitIntoBox(sourceWidth: 640, sourceHeight: 360, maxWidth: 320),
        (320, 180),
      );
      expect(
        fitIntoBox(sourceWidth: 640, sourceHeight: 360, maxHeight: 180),
        (320, 180),
      );
    });

    test('all sides unset returns the original size', () {
      expect(fitIntoBox(sourceWidth: 240, sourceHeight: 180), (240, 180));
    });

    test('rejects zero or negative sizes with ArgumentError', () {
      // Construction-time parameter validation, not failure-state semantics.
      expect(
        () => fitIntoBox(sourceWidth: 0, sourceHeight: 100),
        throwsArgumentError,
      );
      expect(
        () => fitIntoBox(sourceWidth: 100, sourceHeight: -1),
        throwsArgumentError,
      );
      expect(
        () => fitIntoBox(sourceWidth: 100, sourceHeight: 100, maxWidth: 0),
        throwsArgumentError,
      );
      expect(
        () => fitIntoBox(sourceWidth: 100, sourceHeight: 100, maxHeight: -5),
        throwsArgumentError,
      );
    });
  });

  group('thumbnail models failure state', () {
    test('nine-reason enum matches the D9 vocabulary exactly', () {
      final reasons = MpvThumbnailFailureReason.values
          .map((reason) => reason.name)
          .toSet();
      expect(reasons, <String>{
        'audioOnly',
        'noVideoTrack',
        'unsupportedContent',
        'networkStream',
        'seekFailure',
        'corruptOrDrm',
        'timeout',
        'cancelled',
        'disposed',
      });
    });

    test('failure construction never throws and toString carries context', () {
      for (final reason in MpvThumbnailFailureReason.values) {
        final failure = MpvThumbnailFailure(
          reason: reason,
          detail: 'probe $reason',
        );
        expect(failure.reason, reason);
        expect(failure.toString(), contains(reason.name));
        expect(failure.toString(), contains('probe'));
      }
      const bare = MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.corruptOrDrm,
      );
      expect(bare.detail, '');
      expect(bare.toString(), contains('corruptOrDrm'));
    });
  });

  group('thumbnail models progress', () {
    test('cancelled never counts as completed and only reduces total', () {
      const start = ThumbnailProgress(completed: 0, total: 3, failed: 0);
      final one = start.advance(success: true);
      expect(one.completed, 1);
      expect(one.total, 3);
      expect(one.failed, 0);
      final two = one.advance(success: false);
      expect(two.completed, 1);
      expect(two.failed, 1);
      // Pitfall 8 口径: a cancelled item leaves the expected set (total - 1);
      // completed stays monotonic and is never incremented for it.
      final three = two.cancelOne();
      expect(three.total, 2);
      expect(three.completed, 1);
      expect(three.failed, 1);
      // completed + failed == total after the cancellation.
      expect(three.completed + three.failed, three.total);
      expect(three.copyWith(total: 99).total, 99);
    });
  });

  group('thumbnail models result', () {
    test('success carries the existing MpvScreenshot plus key and elapsed', () {
      const shot = MpvScreenshot(
        width: 2,
        height: 2,
        stride: 8,
        format: 'rgba',
        data: <int>[0, 0, 0, 0, 0, 0, 0, 0],
      );
      const result = MpvThumbnailSuccess(
        screenshot: shot,
        cacheKey: 'a|t=1|box=2x2',
        elapsed: Duration(milliseconds: 5),
      );
      expect(result.screenshot.width, 2);
      expect(result.screenshot.format, 'rgba');
      expect(result.cacheKey, 'a|t=1|box=2x2');
      expect(result.elapsed, const Duration(milliseconds: 5));
    });

    test('failure is a MpvThumbnailResult through the sealed hierarchy', () {
      const MpvThumbnailResult result = MpvThumbnailFailure(
        reason: MpvThumbnailFailureReason.timeout,
      );
      expect(result, isA<MpvThumbnailFailure>());
    });
  });

  group('thumbnail models request', () {
    test('request defaults and engine time backfill', () {
      const request = ThumbnailRequest(source: 'a.mp4');
      expect(request.source, 'a.mp4');
      expect(request.timeMs, isNull);
      expect(request.maxWidth, isNull);
      expect(request.maxHeight, isNull);
      expect(request.priority, ThumbnailPriority.background);
      final backfilled = request.withResolvedTime(1000);
      expect(backfilled.resolvedTimeMs, 1000);
      expect(backfilled.timeMs, isNull);
      expect(backfilled.priority, ThumbnailPriority.background);
    });

    test('priority band order is visible > nearCursor > background', () {
      expect(
        ThumbnailPriority.visible.index,
        lessThan(ThumbnailPriority.nearCursor.index),
      );
      expect(
        ThumbnailPriority.nearCursor.index,
        lessThan(ThumbnailPriority.background.index),
      );
    });
  });
}
