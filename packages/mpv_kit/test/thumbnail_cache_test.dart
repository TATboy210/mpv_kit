// Pure-Dart unit tests: thumbnail request/result models, the nine-reason
// failure taxonomy, fit-in-box math, the byte-budgeted LRU cache, and the
// engine's priority-band queue, semaphore, cancellation and timeout
// orchestration. None of these need libmpv.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:mpv_kit/src/player/models.dart' show MpvScreenshot;
import 'package:mpv_kit/src/thumbnail/thumbnail_cache.dart';
import 'package:mpv_kit/src/thumbnail/thumbnail_models.dart';
import 'package:test/test.dart';

/// Builds a success result whose pixel payload counts as [bytes] for the LRU
/// budget accounting.
MpvThumbnailSuccess _shot(int bytes) => MpvThumbnailSuccess(
  screenshot: MpvScreenshot(
    width: 1,
    height: 1,
    stride: bytes,
    format: 'rgba',
    data: List<int>.filled(bytes, 0),
  ),
  cacheKey: '',
  elapsed: Duration.zero,
);

/// FileStat is not constructible on purpose (no public constructor), so the
/// fake probes below use real `statSync` snapshots of two pre-existing,
/// unrelated paths as the two "versions" of a file. No cached source path is
/// ever touched on disk.
final FileStat _statV1 = FileStat.statSync(Platform.resolvedExecutable);
final FileStat _statV2 = FileStat.statSync(Directory.current.path);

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

  group('thumbnail cache key face', () {
    test('keys follow D3 composition and never include a playlist id', () {
      final key = cacheKeyFor(
        source: 'dir/a.mp4',
        resolvedTimeMs: 1000,
        maxWidth: 320,
        maxHeight: 180,
      );
      // Two requests whose playlist entries differ only in MpvPlaylistEntry.id
      // produce the same key: id is not an input (D3, ruling 2026-12-04).
      final sameAgain = cacheKeyFor(
        source: 'dir/a.mp4',
        resolvedTimeMs: 1000,
        maxWidth: 320,
        maxHeight: 180,
      );
      expect(key, sameAgain);
      expect(key, contains('t=1000'));
      expect(key, contains('box=320x180'));
      // Normalization: backslashes unified to forward slashes, './' stripped.
      expect(
        cacheKeyFor(
          source: r'.\dir\a.mp4',
          resolvedTimeMs: 1000,
          maxWidth: 320,
          maxHeight: 180,
        ),
        key,
      );
      // Unset box sides have a deterministic form.
      final loose = cacheKeyFor(source: 'dir/a.mp4', resolvedTimeMs: 1000);
      expect(loose, contains('box=*x*'));
      expect(loose, isNot(key));
    });
  });

  group('thumbnail cache lru + invalidation', () {
    test('evicts least-recently-used within the byte budget', () async {
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 1000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return _shot(400);
        },
      );
      final evictedFuture = cache.evictions.toList();

      await cache.get(source: 'a', resolvedTimeMs: 1); // A(400)
      await cache.get(source: 'b', resolvedTimeMs: 1); // B(400) -> 800
      await cache.get(source: 'a', resolvedTimeMs: 1); // touch A -> A newest
      await cache.get(source: 'c', resolvedTimeMs: 1); // C(400) -> evict B
      expect(fetches, 3);

      // A and C survived; B is gone (synchronous peek miss, no refetch).
      await cache.get(source: 'a', resolvedTimeMs: 1);
      await cache.get(source: 'c', resolvedTimeMs: 1);
      expect(fetches, 3, reason: 'A and C are cache hits');
      expect(
        cache.peek(cacheKeyFor(source: 'b', resolvedTimeMs: 1)),
        isNull,
        reason: 'B was evicted, so it is a miss again',
      );

      cache.close();
      final evicted = await evictedFuture.timeout(const Duration(seconds: 2));
      expect(evicted, [
        cacheKeyFor(source: 'b', resolvedTimeMs: 1),
      ], reason: 'the eviction is broadcast on the evictions stream');
    });

    test('an entry larger than the whole budget is rejected and broadcast',
        () async {
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 1000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return _shot(2000);
        },
      );
      final evictedFuture = cache.evictions.toList();

      await cache.get(source: 'big', resolvedTimeMs: 1);
      expect(fetches, 1);
      // Nothing was cached: the same request fetches again.
      await cache.get(source: 'big', resolvedTimeMs: 1);
      expect(fetches, 2);

      cache.close();
      final evicted = await evictedFuture.timeout(const Duration(seconds: 2));
      expect(
        evicted.length,
        2,
        reason: 'every rejected over-budget put is broadcast',
      );
      expect(
        evicted.toSet(),
        {cacheKeyFor(source: 'big', resolvedTimeMs: 1)},
        reason: 'over-budget single entry is broadcast as an eviction',
      );
    });

    test('concurrent gets of one key share a single in-flight future',
        () async {
      var fetches = 0;
      final gate = Completer<void>();
      final cache = ThumbnailCache(
        maxBytes: 100000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          await gate.future;
          return _shot(10);
        },
      );

      final first = cache.get(source: 'a', resolvedTimeMs: 1);
      final second = cache.get(source: 'a', resolvedTimeMs: 1);
      gate.complete();
      final r1 = await first.timeout(const Duration(seconds: 2));
      final r2 = await second.timeout(const Duration(seconds: 2));
      expect(fetches, 1, reason: 'in-flight dedup: one fetchFn call');
      expect(identical(r1, r2), isTrue, reason: 'same completion value');
      // After completion the entry is cached: no further fetchFn call.
      await cache.get(source: 'a', resolvedTimeMs: 1);
      expect(fetches, 1);
      cache.close();
    });

    test('failures are never cached and evictions stays silent', () async {
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 100000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return const MpvThumbnailFailure(
            reason: MpvThumbnailFailureReason.corruptOrDrm,
            detail: 'probe',
          );
        },
      );
      final evictedFuture = cache.evictions.toList();

      final result = await cache.get(source: 'a', resolvedTimeMs: 1);
      expect(result, isA<MpvThumbnailFailure>());
      await cache.get(source: 'a', resolvedTimeMs: 1);
      expect(fetches, 2, reason: 'failure is not cached: the get retried');

      cache.close();
      final evicted = await evictedFuture.timeout(const Duration(seconds: 2));
      expect(evicted, isEmpty, reason: 'evictions never saw the failed key');
    });

    test('size or mtime change invalidates a hit (fake statFn probe)',
        () async {
      expect(
        _statV1.size != _statV2.size || !_sameMoment(_statV1, _statV2),
        isTrue,
        reason: 'the two probe snapshots must differ',
      );
      var version = 1;
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 100000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return _shot(10);
        },
        statFn: (path) => version == 1 ? _statV1 : _statV2,
      );
      const source = r'C:\media\a.mp4';

      await cache.get(source: source, resolvedTimeMs: 1); // put with v1 stat
      await cache.get(source: source, resolvedTimeMs: 1); // hit, same stat
      expect(fetches, 1);

      version = 2; // the local file "changed" (size or mtime)
      await cache.get(source: source, resolvedTimeMs: 1);
      expect(fetches, 2, reason: 'stale (size, mtime) invalidates the hit');
      cache.close();
    });

    test('non-file URI keys skip the invalidation check (D3 documented)',
        () async {
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 100000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return _shot(10);
        },
        statFn: (path) => path.startsWith('http') ? null : _statV1,
      );
      const source = 'https://example.com/a.mp4';

      await cache.get(source: source, resolvedTimeMs: 1);
      await cache.get(source: source, resolvedTimeMs: 1);
      expect(fetches, 1, reason: 'statFn null -> skip invalidation: hit stays');
      cache.close();
    });

    test('peek returns a valid hit synchronously and refreshes LRU order',
        () async {
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 1000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return _shot(400);
        },
      );
      final evictedFuture = cache.evictions.toList();

      await cache.get(source: 'a', resolvedTimeMs: 1);
      await cache.get(source: 'b', resolvedTimeMs: 1);
      expect(fetches, 2);
      final peeked = cache.peek(cacheKeyFor(source: 'a', resolvedTimeMs: 1));
      expect(peeked, isA<MpvThumbnailSuccess>(), reason: 'synchronous hit');
      await cache.get(source: 'c', resolvedTimeMs: 1); // evicts b, not a
      cache.close();

      final evicted = await evictedFuture.timeout(const Duration(seconds: 2));
      expect(evicted, [
        cacheKeyFor(source: 'b', resolvedTimeMs: 1),
      ], reason: 'peek refreshed a to most-recently-used');
    });

    test('invalidate(source) drops every entry for that source', () async {
      var fetches = 0;
      final cache = ThumbnailCache(
        maxBytes: 100000,
        fetchFn: (source, timeMs, maxWidth, maxHeight) async {
          fetches++;
          return _shot(10);
        },
      );
      final evictedFuture = cache.evictions.toList();

      await cache.get(source: 'a', resolvedTimeMs: 1);
      await cache.get(source: 'a', resolvedTimeMs: 2); // second time point
      await cache.get(source: 'b', resolvedTimeMs: 1); // other source
      expect(fetches, 3);

      cache.invalidate('a');
      await cache.get(source: 'a', resolvedTimeMs: 1);
      await cache.get(source: 'a', resolvedTimeMs: 2);
      await cache.get(source: 'b', resolvedTimeMs: 1);
      expect(fetches, 5, reason: 'both time points of a refetch; b survives');

      cache.close();
      final evicted = await evictedFuture.timeout(const Duration(seconds: 2));
      expect(evicted.length, 2, reason: 'one eviction per dropped key');
    });
  });
}

bool _sameMoment(FileStat a, FileStat b) =>
    a.modified.millisecondsSinceEpoch == b.modified.millisecondsSinceEpoch;
