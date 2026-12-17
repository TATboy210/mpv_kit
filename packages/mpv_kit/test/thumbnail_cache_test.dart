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
import 'package:mpv_kit/src/thumbnail/thumbnail_engine.dart';
import 'package:mpv_kit/src/thumbnail/thumbnail_models.dart';
import 'package:test/test.dart';

/// Builds a pixel payload counting as [bytes] for the LRU budget accounting.
MpvScreenshot _screenshot(int bytes) => MpvScreenshot(
  width: 1,
  height: 1,
  stride: bytes,
  format: 'rgba',
  data: List<int>.filled(bytes, 0),
);

/// Builds a success result carrying the payload.
MpvThumbnailSuccess _shot(int bytes) => MpvThumbnailSuccess(
  screenshot: _screenshot(bytes),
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

  group('thumbnail engine concurrency', () {
    test('in-flight fetches never exceed maxConcurrent', () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(
        fetchFn: fake.call,
        maxConcurrent: 2,
      );
      final futures = <Future<MpvThumbnailResult>>[
        for (final source in <String>['r1', 'r2', 'r3', 'r4', 'r5'])
          engine.fetch(source: source, timeMs: 1),
      ];
      await fake.waitStarted(2);
      fake.autoRelease();
      final results = await Future.wait(futures).timeout(
        const Duration(seconds: 2),
      );
      expect(results, everyElement(isA<MpvThumbnailSuccess>()));
      expect(
        fake.peak,
        lessThanOrEqualTo(2),
        reason: 'the semaphore bounds concurrent worker rounds',
      );
      expect(fake.peak, 2, reason: 'both slots stay busy while queued');
      expect(fake.calls, hasLength(5));
    });

    test('default maxConcurrent is 1 (X5 ruling pinned on the API face)',
        () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      final first = engine.fetch(source: 'a', timeMs: 1);
      final second = engine.fetch(source: 'b', timeMs: 1);
      await fake.waitStarted(1);
      expect(
        fake.peak,
        1,
        reason: 'the second request must wait for the first to finish',
      );
      fake.release(0);
      await fake.waitStarted(2);
      fake.releaseAll();
      await Future.wait(<Future<MpvThumbnailResult>>[first, second]).timeout(
        const Duration(seconds: 2),
      );
      expect(fake.peak, 1);
    });

    test('priority bands: visible jumps the background queue, in-band FIFO',
        () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      final bg1 = engine.fetch(source: 'bg1', timeMs: 1);
      final bg2 = engine.fetch(
        source: 'bg2',
        timeMs: 1,
        priority: ThumbnailPriority.background,
      );
      final vis = engine.fetch(
        source: 'vis1',
        timeMs: 1,
        priority: ThumbnailPriority.visible,
      );
      await fake.waitStarted(1);
      fake.release(0); // let the first background round finish
      await fake.waitStarted(2);
      expect(
        fake.calls[1],
        'vis1',
        reason: 'the visible band jumps the queued background band',
      );
      fake.autoRelease(); // bg2 dispatches after vis: ungate it too
      await Future.wait(<Future<MpvThumbnailResult>>[bg1, bg2, vis]).timeout(
        const Duration(seconds: 2),
      );
      expect(
        fake.calls,
        <String>['bg1', 'vis1', 'bg2'],
        reason: 'background band keeps in-band FIFO order (bg1 before bg2)',
      );
    });
  });

  group('thumbnail engine timeout + cancel', () {
    test('a request past the timeout lands typed, and the slot is released',
        () async {
      final fake = _ControlledFetch(autoCompletes: {'next': true});
      final engine = ThumbnailEngine.forTesting(
        fetchFn: fake.call,
        requestTimeout: const Duration(milliseconds: 40),
      );
      final stuck = await engine.fetch(source: 'stuck', timeMs: 1).timeout(
        const Duration(seconds: 2),
      );
      expect(stuck, isA<MpvThumbnailFailure>());
      expect(
        (stuck as MpvThumbnailFailure).reason,
        MpvThumbnailFailureReason.timeout,
        reason: 'the timeout is a typed D9 failure, never a thrown exception',
      );
      // The slot was released: a follow-up request is dispatched and completes.
      final next = await engine.fetch(source: 'next', timeMs: 1).timeout(
        const Duration(seconds: 2),
      );
      expect(next, isA<MpvThumbnailSuccess>());
      await engine.dispose();
    });

    test('cancel(key) lands typed cancelled; cancelled never completes',
        () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      final key = cacheKeyFor(source: 'gated', resolvedTimeMs: 1);
      final future = engine.fetch(source: 'gated', timeMs: 1);
      await fake.waitStarted(1);
      engine.cancel(key);
      final result = await future.timeout(const Duration(seconds: 2));
      expect(result, isA<MpvThumbnailFailure>());
      expect(
        (result as MpvThumbnailFailure).reason,
        MpvThumbnailFailureReason.cancelled,
      );
      fake.releaseAll();
      await engine.dispose();
    });

    test('cancel of a queued job removes its key from the pending map (M1)',
        () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      // The in-flight job holds the only slot; the second job stays queued
      // (never dispatched: no `_run`, so `_settle` can never settle it).
      final inFlight = engine.fetch(source: 'in-flight', timeMs: 1);
      await fake.waitStarted(1);
      final queuedKey = cacheKeyFor(source: 'queued', resolvedTimeMs: 1);
      final queued = engine.fetch(source: 'queued', timeMs: 1);
      expect(
        engine.pendingKeysForTesting,
        contains(queuedKey),
        reason: 'the queued job is registered under its key while it waits',
      );
      engine.cancel(queuedKey);
      final result = await queued.timeout(const Duration(seconds: 2));
      expect(
        (result as MpvThumbnailFailure).reason,
        MpvThumbnailFailureReason.cancelled,
      );
      expect(
        engine.pendingKeysForTesting,
        isNot(contains(queuedKey)),
        reason: 'M1: a cancelled queued job must leave the key map — the '
            'cancel path bypasses _settle, so without the removal the job '
            '(completer + request) stays registered until engine GC',
      );
      fake.releaseAll();
      await inFlight.timeout(const Duration(seconds: 2));
      await engine.dispose();
    });

    test('pregenerate: cancelAll accounts cancelled as total-only (Pitfall 8)',
        () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      final events = <ThumbnailProgress>[];
      final done = Completer<void>();
      final sub = engine
          .pregenerate(<ThumbnailRequest>[
            const ThumbnailRequest(source: 'p1', timeMs: 1),
            const ThumbnailRequest(source: 'p2', timeMs: 1),
            const ThumbnailRequest(source: 'p3', timeMs: 1),
          ])
          .listen(events.add, onDone: done.complete);
      await fake.waitStarted(1);
      engine.cancelAll();
      fake.release(0); // let the in-flight round unwind
      await done.future.timeout(const Duration(seconds: 2));
      await sub.cancel();
      expect(events.first.total, 3, reason: 'initial total is the batch size');
      // completed 单调 across the whole sequence.
      var lastCompleted = 0;
      for (final event in events) {
        expect(event.completed, greaterThanOrEqualTo(lastCompleted));
        lastCompleted = event.completed;
      }
      final last = events.last;
      expect(last.completed, 0, reason: 'nothing finished before cancelAll');
      expect(last.failed, 0);
      expect(last.total, 0, reason: 'cancelled 只减 total');
      // Pitfall 8 口径: completed + failed + cancelled == 初始 total.
      expect(last.completed + last.failed + 3, 3);
      expect(
        fake.calls,
        <String>['p1'],
        reason: 'nothing new is fetched after cancelAll',
      );
      await engine.dispose();
    });
  });

  group('thumbnail engine dedup + lifecycle', () {
    test('pregenerate maps a malformed item to seekFailure with a '
        'parameter-shape detail (M5)', () async {
      final items = <MpvThumbnailResult>[];
      final engine = ThumbnailEngine.forTesting(
        fetchFn: (_) async => throw StateError('must never be reached'),
        onPregenerateItemResultForTesting: items.add,
      );
      final events = await engine
          .pregenerate(const [
            ThumbnailRequest(source: '', timeMs: 1), // empty source
            ThumbnailRequest(source: 'ok', timeMs: -5), // negative time
          ])
          .toList()
          .timeout(const Duration(seconds: 2));
      expect(
        events.last.failed,
        2,
        reason: 'both malformed items land typed and count as failed',
      );
      expect(items, hasLength(2), reason: 'the per-item result port fired');
      for (final item in items) {
        expect(item, isA<MpvThumbnailFailure>());
        final failure = item as MpvThumbnailFailure;
        expect(
          failure.reason,
          MpvThumbnailFailureReason.seekFailure,
          reason: 'M5: a parameter-shape reject is a load/seek-family face '
              '(D9 坏索引 row — the round cannot even begin), not the '
              'disposed engine-lifecycle state (got: $failure)',
        );
        expect(
          failure.detail,
          startsWith('parameter-shape:'),
          reason: 'the detail names the real error family, not engine state',
        );
      }
      await engine.dispose();
    });

    test('engine cache invalidates a real-file frame on (size, mtime) change '
        '(H3 production wiring)', () async {
      // H3 asserts the PRODUCTION construction point: the engine's cache
      // must be born with the real D3 (size, mtime) probe (forTesting
      // redirects into the same constructor body, so this face pins the
      // wiring the shipped engine uses — the pre-34-09 cache tests proved
      // the mechanism only via an injected statFn that the engine never
      // passed).
      final dir = Directory.systemTemp.createTempSync('mpv_kit_h3_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final clip = File('${dir.path}${Platform.pathSeparator}clip.bin');
      clip.writeAsBytesSync(List<int>.filled(64, 1));
      var fetchCalls = 0;
      final evicted = <String>[];
      final engine = ThumbnailEngine.forTesting(
        fetchFn: (request) async {
          fetchCalls++;
          return MpvThumbnailSuccess(
            screenshot: const MpvScreenshot(
              width: 4,
              height: 1,
              stride: 16,
              format: 'rgba',
              data: <int>[
                0, 0, 0, 255, 0, 0, 0, 255, 0, 0, 0, 255, 0, 0, 0, 255,
              ],
            ),
            cacheKey: 'h3-$fetchCalls',
            elapsed: Duration.zero,
          );
        },
      );
      final evictionsSub = engine.evictions.listen(evicted.add);
      addTearDown(evictionsSub.cancel);
      final r1 = await engine
          .fetch(source: clip.path, timeMs: 1000)
          .timeout(const Duration(seconds: 2));
      expect(r1, isA<MpvThumbnailSuccess>());
      expect(fetchCalls, 1);
      // Rewrite on disk: size 64 -> 128 bytes (and a fresh mtime).
      clip.writeAsBytesSync(List<int>.filled(128, 2));
      final r2 = await engine
          .fetch(source: clip.path, timeMs: 1000)
          .timeout(const Duration(seconds: 2));
      expect(r2, isA<MpvThumbnailSuccess>());
      expect(fetchCalls, 2, reason: 'H3: the (size, mtime) invalidation '
          'must be live in the engine cache — a stale hit would skip the '
          'fetch');
      expect(evicted,
          [cacheKeyFor(source: clip.path, resolvedTimeMs: 1000)],
          reason: 'the stat invalidation broadcasts (the documented 三源统一 '
              'eviction face) so convenience layers evict their ImageCache '
              'entries');
      await engine.dispose();
    });

    test('concurrent engine fetches of one key call the fetch fn once',
        () async {
      final fake = _ControlledFetch();
      final engine = ThumbnailEngine.forTesting(
        fetchFn: fake.call,
        maxConcurrent: 2,
      );
      final first = engine.fetch(source: 'same', timeMs: 7);
      final second = engine.fetch(source: 'same', timeMs: 7);
      await fake.waitStarted(1);
      fake.releaseAll();
      final r1 = await first.timeout(const Duration(seconds: 2));
      final r2 = await second.timeout(const Duration(seconds: 2));
      expect(
        fake.calls,
        hasLength(1),
        reason: 'cache in-flight dedup works through the engine path',
      );
      expect(identical(r1, r2), isTrue, reason: 'one result object');
      await engine.dispose();
    });

    test('dispose is idempotent; the second call is a no-op', () async {
      final fake = _ControlledFetch(autoCompletes: {'x': true});
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      await engine.fetch(source: 'x', timeMs: 1);
      await engine.dispose().timeout(const Duration(seconds: 2));
      await engine.dispose().timeout(const Duration(seconds: 2));
      expect(engine.aliveWorkerCount, 0);
    });

    test('idle worker self-destructs after idleTimeout (injected hook)',
        () async {
      final workerDisposed = Completer<void>();
      final fake = _ControlledFetch(autoCompletes: {'x': true});
      final engine = ThumbnailEngine.forTesting(
        fetchFn: fake.call,
        idleTimeout: const Duration(milliseconds: 30),
        onWorkerDisposed: (slot) => workerDisposed.complete(),
      );
      await engine.fetch(source: 'x', timeMs: 1);
      expect(engine.aliveWorkerCount, 1, reason: 'lazy worker created');
      await workerDisposed.future.timeout(const Duration(seconds: 2));
      expect(engine.aliveWorkerCount, 0, reason: 'idle reclaim ran');
      await engine.dispose();
    });

    test('idleTimeout zero disables self-destruct entirely', () async {
      final workerDisposed = Completer<void>();
      final fake = _ControlledFetch(autoCompletes: {'x': true});
      final engine = ThumbnailEngine.forTesting(
        fetchFn: fake.call,
        onWorkerDisposed: (slot) => workerDisposed.complete(),
      );
      await engine.fetch(source: 'x', timeMs: 1);
      expect(engine.aliveWorkerCount, 1);
      // Bounded negative observation: no destruction arrives.
      await expectLater(
        workerDisposed.future.timeout(const Duration(milliseconds: 150)),
        throwsA(isA<TimeoutException>()),
      );
      expect(engine.aliveWorkerCount, 1, reason: 'never destroyed');
      await engine.dispose();
    });

    test('pregenerate isolates failures: one bad item does not break the rest',
        () async {
      final fake = _ControlledFetch(
        autoCompletes: <String, bool>{'p1': true, 'p2': true, 'p3': true},
        failures: <String, MpvThumbnailFailureReason>{
          'p2': MpvThumbnailFailureReason.corruptOrDrm,
        },
      );
      final engine = ThumbnailEngine.forTesting(fetchFn: fake.call);
      final events = await engine
          .pregenerate(<ThumbnailRequest>[
            const ThumbnailRequest(source: 'p1', timeMs: 1),
            const ThumbnailRequest(source: 'p2', timeMs: 1),
            const ThumbnailRequest(source: 'p3', timeMs: 1),
          ])
          .toList()
          .timeout(const Duration(seconds: 2));
      final last = events.last;
      expect(last.completed, 2, reason: 'p1 and p3 succeeded');
      expect(last.failed, 1, reason: 'p2 landed as a typed failure');
      expect(last.total, 3);
      expect(fake.calls, <String>['p1', 'p2', 'p3']);
      await engine.dispose();
    });
  });
}

bool _sameMoment(FileStat a, FileStat b) =>
    a.modified.millisecondsSinceEpoch == b.modified.millisecondsSinceEpoch;

/// Controllable fake fetch fn for the engine groups: records call order,
/// counts the in-flight peak, and gates every call until the test releases it
/// (unless the source is marked auto-complete or mapped to a typed failure).
/// Convergence is event-driven — start signals are pre-created completers
/// resolved when the nth call begins; no sleeps, no polling, no sinks.
final class _ControlledFetch {
  _ControlledFetch({
    Map<String, bool> autoCompletes = const {},
    Map<String, MpvThumbnailFailureReason> failures = const {},
  }) : _autoCompletes = autoCompletes,
       _failures = failures;

  final Map<String, bool> _autoCompletes;
  final Map<String, MpvThumbnailFailureReason> _failures;
  final List<String> calls = <String>[];
  final List<Completer<void>> gates = <Completer<void>>[];
  final List<Completer<void>> _starts = <Completer<void>>[];
  bool _releaseEverything = false;
  int active = 0;
  int peak = 0;

  /// Releases every existing gate now and stops gating future calls, so
  /// rounds dispatched after this point complete without further test steps.
  void autoRelease() {
    _releaseEverything = true;
    releaseAll();
  }

  /// Resolves once the [nth] fetch call has begun (already-resolved when the
  /// call started before this await).
  Future<void> waitStarted(int nth) {
    while (_starts.length < nth) {
      _starts.add(Completer<void>());
    }
    return _starts[nth - 1].future.timeout(const Duration(seconds: 2));
  }

  Future<MpvThumbnailResult> call(ThumbnailRequest request) async {
    calls.add(request.source);
    _resolveStarted(calls.length);
    active++;
    if (active > peak) peak = active;
    try {
      if (_releaseEverything || (_autoCompletes[request.source] ?? false)) {
        return _resultFor(request);
      }
      final gate = Completer<void>();
      gates.add(gate);
      await gate.future;
      return _resultFor(request);
    } finally {
      active--;
    }
  }

  void _resolveStarted(int nth) {
    while (_starts.length < nth) {
      _starts.add(Completer<void>());
    }
    _starts[nth - 1].complete();
  }

  MpvThumbnailResult _resultFor(ThumbnailRequest request) {
    final reason = _failures[request.source];
    if (reason != null) {
      return MpvThumbnailFailure(reason: reason, detail: 'fake failure');
    }
    return MpvThumbnailSuccess(
      screenshot: _screenshot(10),
      cacheKey: '',
      elapsed: Duration.zero,
    );
  }

  void release(int index) {
    if (index < gates.length && !gates[index].isCompleted) {
      gates[index].complete();
    }
  }

  void releaseAll() {
    for (final gate in gates) {
      if (!gate.isCompleted) gate.complete();
    }
  }
}
