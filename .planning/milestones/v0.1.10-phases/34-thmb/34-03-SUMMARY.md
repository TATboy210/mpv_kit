---
phase: 34-thmb
plan: 03
subsystem: mpv_kit thumbnail orchestration
tags: [thumbnail, pure-dart, lru-cache, priority-queue, semaphore, tdd]
requires:
  - "34-01 (34-DECISIONS.md §A D1..D11 rows — D2/D3/D5/D6/D9 consumed here)"
  - "packages/mpv_kit/lib/src/player/models.dart (MpvScreenshot reuse)"
provides:
  - "ThumbnailEngine public API face (frozen contract for 34-04/34-05/34-06): fetch/pregenerate/cancel/cancelAll/dispose/evictions + forTesting/aliveWorkerCount seams"
  - "ThumbnailCache: byte-budgeted LRU + in-flight dedup + (size,mtime) invalidation + evictions broadcast"
  - "thumbnail_models: ThumbnailRequest / sealed MpvThumbnailResult / D9 nine-reason failure enum / ThumbnailProgress / ThumbnailPriority / fitIntoBox"
  - "cacheKeyFor: D3 key composition (normalized source | t=<resolved> | box=<w>x<h>, id excluded)"
affects:
  - "34-04 (real mode-A worker fills ThumbnailWorkerFactory; duration preread backfills timeMs=null resolution)"
  - "34-05 (MpvThumbnailCompat consumes fetch never-throw face)"
  - "34-06 (MpvThumbnails consumes pregenerate progress + evictions stream)"
tech-stack:
  added: []            # zero new dependencies (T-34-SC honored)
  patterns:
    - "SplayTreeMap<(band,seq),_Job> priority-band queue — single accounting point (handle_lease discipline)"
    - "LinkedHashMap insertion order as LRU order (RESEARCH Pattern 2)"
    - "Completer-counted semaphore + Future.timeout (S5: no timers for correctness waits)"
    - "sealed class + final class subtypes (MpvPlaylistEvent precedent)"
    - "@visibleForTesting .forTesting constructor seam (Anime4k.forTesting precedent)"
key-files:
  created:
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart
    - packages/mpv_kit/test/thumbnail_cache_test.dart
  modified:
    - packages/mpv_kit/lib/mpv_kit.dart (barrel: 3 export lines + doc bullets, additive only)
decisions:
  - "ArgumentError for parameter-shape misuse on engine.fetch (fitIntoBox validation class); unservable requests (no time point / no worker wired) land typed disposed — never a media-error throw"
  - "cache.get gained an optional per-call fetchFn override (Rule 2): per-slot worker routing under the D6 pool condition"
  - "ThumbnailCache.peek() added (Rule 2): the sync hit-check half of the 'fetch 命中查 LRU' engine flow"
  - "ThumbnailCache.close() added (Rule 2): close_sinks lint under analyze --fatal-infos"
  - "statFn probe type is FileStat?-returning (Rule 3 plan-text fix): the plan's own 'null skips invalidation' semantics require it"
metrics:
  duration: 27min
  completed: 2026-12-12T20:35:40Z
  tasks: 3
  files: 5
status: complete
actuals:
  tokens: 19100        # chars/4 over the realized diff (76382 bytes, 1976 insertions, 5 files)
  tasks: 3
  commits: 6           # MEASURED: git rev-list --count 04cc0a6..HEAD
plan_head_before: 04cc0a62cfcfb98dcffdc224fe86fb40a11062c3
plan_head_after: 343b7587ace0fde2809fc28f1df4bebd4a386716
---

# Phase 34 Plan 03: THMB Pure-Dart Primitives (engine/cache/models) Summary

**One-liner:** Priority-band thumbnail engine with byte-budgeted LRU cache and the D9 nine-reason typed-failure face — queue/semaphore/cancel/timeout orchestration proven green in 33 pure-Dart tests with zero libmpv, real frame-fetch deferred to 34-04 behind `ThumbnailWorkerFactory`.

## What Was Built

Three new files in `packages/mpv_kit/lib/src/thumbnail/` + one barrel edit + one pure-Dart test file (33 tests, ms-level, no libmpv):

- **thumbnail_models.dart** — `ThumbnailRequest` (D1 time semantics + `withResolvedTime` engine backfill), `sealed MpvThumbnailResult` → `MpvThumbnailSuccess` (reuses existing `MpvScreenshot` + D3 `cacheKey` + elapsed) / `MpvThumbnailFailure` (toString with context, shader_store shape), `MpvThumbnailFailureReason` nine-value D9 vocabulary verbatim with per-value classification rule docs, `ThumbnailProgress` with Pitfall-8 accounting helpers (`advance`/`cancelOne`/`copyWith`), `ThumbnailPriority` band order, top-level integer-exact `fitIntoBox` (never-upscales `min(scale,1)`, null-side unconstrained, half-up rounding, `ArgumentError` param validation).
- **thumbnail_cache.dart** — the only dart:io import in the thumbnail directory (FileStat invalidation). `LinkedHashMap` insertion order = LRU order; `_bytes` single accounting point (handle_lease wording); eviction sources unified on a broadcast `evictions` stream (budget walk from oldest end / over-budget single entry self-eviction / explicit `invalidate(source)`); in-flight dedup via `putIfAbsent` + completion removal; failures never cached; `cacheKeyFor` D3 composition (backslash→slash, leading `./` stripped, `box=*x*` for unset sides, id not an input); `peek()` sync hit check; `close()` for the engine dispose.
- **thumbnail_engine.dart** — `final class ThumbnailEngine` (D5 name): single-accounting `SplayTreeMap<(band,seq),_Job>` queue (visible<nearCursor<background, in-band FIFO), Completer-counted semaphore ≤ `maxConcurrent` (default 1, X5), per-round `Future.timeout` → typed `timeout` failure with immediate slot release (underlying round runs out unobserved; late success still caches), `cancel(cacheKey)`/`cancelAll()` with a cancellation epoch so `pregenerate` stops fetching and settles accounting, `pregenerate` as per-item-isolated single-subscription progress stream, lazy per-slot workers (D6), idempotent `dispose()` (gate-first-line convention) draining queued jobs typed `disposed`, exactly one Dart Timer (idle reclaim, injectable, zero=disabled, S5 boundary documented), `@visibleForTesting aliveWorkerCount` + `forTesting(fetchFn:, maxConcurrent:, requestTimeout:, idleTimeout:, onWorkerDisposed:)` seams (Anime4k.forTesting precedent). `evictions` is a passthrough of the cache stream.
- **barrel (mpv_kit.dart)** — three export lines in alphabetical position + `[MpvCreateLease]`-style doc bullets; `_baseline`/`_seams` untouched; api_freeze test green (zero reflection drift).

## RED/GREEN Evidence (all 3 tasks tdd="true")

- **Task 1 RED** (commit `4647325`): target `thumbnail models fit-in-box scales down preserving aspect ratio (landscape)` failed on its planned equality assertion (identity stub returned (640,360) vs expected (320,180)); 13 tests / 5 fail. Classifier: **RED_EVIDENCE_OK** (`target_test_failed`). Evidence: `.gsd/tdd-evidence/34-03/red-task1-record.json`. One earlier run discarded as a load failure (missing `MpvScreenshot` import); the test was made to compile before recording.
- **Task 1 GREEN** (`e7ca1f0`): real models; 13/13 green; flutter/dart:ui boundary gates green. Rule 1 test fix inside: progress-cancel total expectation (3−1=2, not 1).
- **Task 2 RED** (`993b0f1`): target `thumbnail cache lru + invalidation evicts least-recently-used within the byte budget` failed on planned LRU/eviction assertions (stub caches nothing, fetches=6, silent evictions); 21 tests / 7 fail. Classifier: **RED_EVIDENCE_OK**. Evidence: `.gsd/tdd-evidence/34-03/red-task2-record.json`. One earlier run discarded as compile failure (non-nullable statFn probe), fixed per Rule 3 below.
- **Task 2 GREEN** (`d92e249`): real cache; 22/22 green; dart:io exactly once (cache), models zero; `analyze --fatal-infos` clean (one `unawaited()` wrap for `Map.remove`'s discarded Future).
- **Task 3 RED** (`ac14280`): target `thumbnail engine concurrency in-flight fetches never exceed maxConcurrent` failed on its planned peak assertion (pass-through stub peak 5 vs ≤2); 33 tests / 10 fail. Classifier: **RED_EVIDENCE_OK**. Evidence: `.gsd/tdd-evidence/34-03/red-task3-record.json`. One earlier run discarded as compile failure (stub final field + helper type mismatch). The dispose-idempotency test passes accidentally on the no-op stub (does not affect the RED verdict).
- **Task 3 GREEN** (`343b758`): real engine + barrel; 33/33 green; analyze --fatal-infos clean; barrel export count gate (3) green; **api_freeze_test passed** (zero drift); full suite 299 passed with only the known baseline failure.

The dart test runner has no TAP/JUnit reporter, so a deterministic parser adapter (`.gsd/tdd-evidence/34-03/dart2tap.cjs`, self-ignored) transforms the runner's own `--reporter json` event stream into TAP for the classifier; raw runner JSON preserved alongside every record. No reports were fabricated.

## Verification (plan gates)

| Gate | Command | Result |
|---|---|---|
| Cache/models tests | `dart test test/thumbnail_cache_test.dart` | **33/33 green** (ms-level, no libmpv) |
| Flutter boundary | `grep -rn "dart:ui\|package:flutter" lib/src/thumbnail/ \| wc -l` | **0** |
| Nine-reason enum count | `grep -c MpvThumbnailFailureReason thumbnail_models.dart` | **3** (in [2-9]) |
| dart:io in cache exactly once | `grep -c "import 'dart:io'" thumbnail_cache.dart` | **1** |
| dart:io absent in models/engine | `grep -n "^import 'dart:io"` (anchored) | **0 / 0** |
| Static analysis | `dart analyze --fatal-infos` | **No issues found** |
| Barrel count | `grep -c "export 'src/thumbnail/" lib/mpv_kit.dart` | **3** |
| API freeze | `dart test test/api_freeze_test.dart` | **passed** (zero drift; `_baseline`/`_seams` byte-identical) |
| Full suite | `dart test` | **299 passed, 17 skipped, 1 failed** — the only failure is `dispose_probe_test.dart` (WINDOWS #16 baseline, see below) |
| Protected surface | `git diff 04cc0a6..HEAD -- core/ player/ ffi/ api_freeze_test.dart thumbnail_test.dart dispose_probe_test.dart` | **empty (zero-diff)** |

**Named-gate exclusion:** `dispose_probe_test.dart` "ten-segment subprocess probe" fails on this machine's subprocess cells (0xC0000409 native crashes) — pre-existing, proven at pristine plan head `4970fc5` by 34-02 in a throwaway worktree and corroborated by 34-01 with a zero-diff tree (`.planning/phases/34-thmb/deferred-items.md`). Excluded from gate accounting per the named-gate protocol; file untouched, not fixed, not skipped.

## D-Line Consumption Proof (D2/D3/D5/D6/D9 → code/docs)

| Decision row | Consumed at |
|---|---|
| D2 (64 MiB LRU / budgets) | `thumbnail_cache.dart:15,84,92` (`maxBytes = 67108864`); `thumbnail_engine.dart:108,114,136` (`cacheMaxBytes = 67108864`) |
| D3 (key = normalized source \| t=<resolved> \| box; id excluded; non-file no-invalidation) | `thumbnail_cache.dart:19-20,45,47-55` (`cacheKeyFor`); invalidation skip: `thumbnail_cache.dart:263-264` (`stat == null` → skip); id-exclusion asserted in `thumbnail_cache_test.dart` key-face group |
| D5 (engine class = ThumbnailEngine) | `thumbnail_engine.dart:101` (`final class ThumbnailEngine`); barrel doc bullets name the 34-05/34-06 consumers |
| D6 (single resident worker, lazy, idle timer injectable zero=disabled, no static singleton) | `thumbnail_engine.dart:22` (no-static-singleton doc), `:41` (idle-self-destruct D6 line), `:516` (`_ensureWorker` lazy per-slot), `:534-538` (`idleTimeout <= Duration.zero` disables; single `_idleTimer`), `:437` slot-lazy dispatch |
| D9 (nine-reason enum + classification) | `thumbnail_models.dart:55-85` (nine values verbatim, per-value rule docs); mapping at `thumbnail_engine.dart` (`timeout`/`cancelled`/`disposed` typed landings), `thumbnail_cache.dart` (`corruptOrDrm` for throwing fetchFn) |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] statFn probe must return `FileStat?` (plan text bug)**
- **Found during:** Task 2 RED
- **Issue:** Plan action wrote `FileStat Function(String path)? statFn`, but the plan's own invalidation semantics ("statFn 对非 file 路径返回 null → 跳过") require a nullable return; non-nullable form does not compile against the mandated test.
- **Fix:** `FileStat? Function(String path)? statFn` in `ThumbnailCache`.
- **Files:** `thumbnail_cache.dart`
- **Commit:** `993b0f1`

**2. [Rule 2 - Critical] `ThumbnailCache.get` per-call fetchFn override**
- **Found during:** Task 3 design
- **Issue:** The cache's constructor-level fetchFn closure would route every round through one worker; at `maxConcurrent > 1` concurrent rounds would serialize into a single core (D6 pool condition defeated).
- **Fix:** optional `fetchFn` parameter on `get()`; the engine passes a per-job closure so each round uses its slot worker. Concurrent same-key callers still dedup onto the first closure (one key = one content).
- **Files:** `thumbnail_cache.dart`, used by `thumbnail_engine.dart`
- **Commit:** `343b758`

**3. [Rule 2 - Critical] `ThumbnailCache.peek()` + `ThumbnailCache.close()`**
- **Found during:** Task 2/3
- **Issue:** The engine flow "fetch 命中查 LRU" needs a synchronous hit check (plan key_links); `close_sinks` lint under `analyze --fatal-infos` requires the evictions controller to be closable.
- **Fix:** added `peek(key)` (sync hit + MRU refresh + invalidation) and `close()` (idempotent; called from engine dispose); one small peek test appended.
- **Files:** `thumbnail_cache.dart`, `thumbnail_cache_test.dart`
- **Commits:** `d92e249`, `343b758`

**4. [Rule 2 - Critical] Engine parameter-shape validation + `onWorkerDisposed` hook**
- **Found during:** Task 3
- **Issue:** Empty source / negative time / non-positive box sizes would otherwise reach the queue; the idle-self-destruct behavior needs an injectable observation hook per the plan's "worker 生命周期经注入的 hook 观测".
- **Fix:** `_validateArgs` guard (ArgumentError — the fitIntoBox validation class, documented in the header; `pregenerate` isolates even these per item); `onWorkerDisposed` parameter on `forTesting`. `_libraryPath` is stored but intentionally unread until 34-04 (targeted `// ignore: unused_field`, house style per `core/mpv.dart:1111`).
- **Files:** `thumbnail_engine.dart`
- **Commit:** `343b758`

**5. [Rule 1 - Bug] Test-side fixes during GREEN**
- Progress-cancel total expectation (3 items − 1 cancelled = 2, not 1) — Task 1 (`e7ca1f0`).
- Eviction-cascade expectations: re-putting an evicted key cascades a second eviction, and each rejected over-budget put broadcasts — assertions reworked to `peek`/set equality — Task 2 (`d92e249`).
- `releaseAll()` misses gates created by later-dispatched rounds; cap/band tests now use `autoRelease()` — Task 3 (`343b758`).

### Environmental constraint (not a deviation)

`dart:io FileStat` has no public constructor (only `statSync`/`stat` statics), so the fake invalidation probes use real `statSync` snapshots of two pre-existing, unrelated paths (the VM executable and the process cwd) as the two "versions" of a file; the cached source path is never touched on disk. Asserted distinct at test start.

## Auth Gates

None.

## Known Stubs

| Stub | File | Reason | Resolution |
|---|---|---|---|
| Default-construction engine has no wired worker (plan-mandated "默认 null 委派"): fetch/pregenerate land typed `disposed` with explanatory detail | `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart` (~:437) | Intentional per plan Task 3 ("本任务只定义接口与默认 null 委派"); the orchestration face is exercised via `forTesting` exactly as specified | **34-04** fills `MpvWorkerFetchAdapter` + `ThumbnailWorkerFactory` (also unblocks the D1 percent-10 default for `timeMs: null`) |

Recorded in the cross-phase defect register (`.planning/WINDOWS.md` row 17, open). This does not block the plan's goal: the pure-Dart orchestration contract is fully testable through the `forTesting` seam, which is precisely this plan's scope.

## Threat Model Check

All four register rows honored: T-34-01 (zero `Mpv` construction code in thumbnail/ — engine imports only `dart:async`/`dart:collection`/`package:meta` + sibling thumbnail files; negative boundary gate re-verified), T-34-04 (D2 byte budget + X5 default-1 semaphore + over-budget self-eviction, all under test), T-34-05 (typed-failure contract asserted at the API face: timeout/cancel/disposed/never-cached tests), T-34-SC (zero new pubspec dependencies; all test doubles hand-written; mockito/mocktail absent). No new trust-boundary surface beyond the plan's `<threat_model>` — no Threat Flags section required.

## Self-Check: PASSED

- Files exist: all 5 `key-files` verified on disk (`ls` + analyzer compiles them).
- Commits exist and are ancestors of HEAD: `4647325`, `e7ca1f0`, `993b0f1`, `d92e249`, `ac14280`, `343b758` (measured `git rev-list --count 04cc0a6..HEAD` = 6).
- Ledger `gsd-plan-head-before-34-03` = `04cc0a6…` matches the prompt's stated plan head.
- api_freeze green; protected surface zero-diff; `.gsd/tdd-evidence/34-03/` self-ignored (`git check-ignore` OK).
