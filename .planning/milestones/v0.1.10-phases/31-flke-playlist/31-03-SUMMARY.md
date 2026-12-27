---
phase: 31-flke-playlist
plan: 03
subsystem: player
tags: [flke-04, removeById, playlist, ordered-snapshot, dispatch-scheduling, real-libmpv, dispose-race, dartdoc, readme, changelog]

# Dependency graph
requires:
  - phase: 31-flke-playlist
    provides: "31-DECISIONS.md RULING lines (31-01): gate B D3 = H2 retry-ordered=yes and CHANGELOG = new-0.1.10-section; gate A D5 = in-file"
  - phase: 31-flke-playlist
    provides: "31-02: _livePlaylist, _basenames, _occupierReads = 200 and the P1 seed / occupier / burst stretch in packages/mpv_kit/test/playlist_test.dart"
  - phase: 25
    provides: "Player.removeById and the real-libmpv scaffold of packages/mpv_kit/test/playlist_test.dart"
provides:
  - "Player.removeById resolves its index from one ordered snapshot read queued behind every async item the caller already enqueued (RULING D3 = H2 retry-ordered=yes); the caller's own un-awaited insertAt / add calls no longer make it remove the wrong entry"
  - "Private Player._readOrderedPlaylistSnapshot() in packages/mpv_kit/lib/src/player/player.dart"
  - "FLKE-04 group in packages/mpv_kit/test/playlist_test.dart: five real-libmpv cases and the log-only evidence line schema flke-latency-1"
  - "removeById dartdoc, README paragraphs and a new ## 0.1.10 CHANGELOG entry that describe the ordering contract as implemented"
affects: [31-04, 31-05, FLKE-04, FLKE-05, removeById]

# Actuals (#2632) — pairs with the plan's `estimate` (42000 tokens) to calibrate future estimates.
# Same estimateTokens scale (chars / 4 over the realized diff), never a harness token count.
actuals:
  tokens: 4657    # chars / 4 (18630 chars) over the added + removed lines of the four files in 6462934..5bf932a: player.dart, playlist_test.dart, README.md, CHANGELOG.md. This SUMMARY and the STATE / ROADMAP / REQUIREMENTS bookkeeping are not counted.
  tasks: 2
  commits: 2      # MEASURED: git rev-list --count 6462934..HEAD at SUMMARY write; task commits only — the bookkeeping commit that carries this SUMMARY follows it
commits: 2
plan_head_before: 6462934be43ed1f14a091c23afcd79386d8a4bc2
plan_head_after: 5bf932a1e2d3770a913e07d3bd1dc44d39dc4662

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Ordered snapshot read: an async property read is queued behind the caller's earlier async items, where a synchronous read would be served ahead of them (misc/dispatch.c:283-286, 142-147)"
    - "Liveness clause in the same synchronous stretch as the per-index re-check and the playlist-remove enqueue, after every await inside removeById"
    - "Premise evidence by an extra ordered read: a test queues one read right behind the writes it needs to observe and ahead of the call under test, so the reply carries the intermediate list"

key-files:
  created:
    - .planning/phases/31-flke-playlist/31-03-SUMMARY.md
  modified:
    - packages/mpv_kit/lib/src/player/player.dart
    - packages/mpv_kit/test/playlist_test.dart
    - packages/mpv_kit/README.md
    - packages/mpv_kit/CHANGELOG.md
    - .planning/STATE.md
    - .planning/ROADMAP.md
    - .planning/REQUIREMENTS.md

key-decisions:
  - "31-03 executed RULING D3 = H2 retry-ordered=yes: removeById keeps its synchronous first read, then resolves the index from one ordered snapshot read; the per-index re-check and the command share one synchronous stretch; the bounded retry read is ordered too"
  - "31-03 executed RULING CHANGELOG = new-0.1.10-section: a new ## 0.1.10 section sits above ## 0.1.9; the released 0.1.8 and 0.1.9 text is unchanged (zero deleted lines against 67a4b48)"
  - "31-03 executed RULING D5 = in-file: the FLKE-04 group lives in playlist_test.dart right after the FLKE-02 group; no flke_scheduling_test.dart was created and 31-DECISIONS.md needed no change"
  - "31-03 deviation (Rule 2): the plan-prescribed H2 shape let a StateError escape removeById when a synchronous events listener disposed the handle after the ordered reply was delivered; reproduced on real libmpv, fixed by a liveness clause after each awaited ordered read, covered by a fifth test in the same green commit"
  - "31-03: the flke-latency-1 median of the even 20-sample count is the mean of the two middle order statistics, so medianUs is printed as a float (x.0 when whole); the numbers are log-only data from one Windows host"

patterns-established:
  - "Re-check and command share one synchronous stretch: there is no await between the per-index re-check and the playlist-remove enqueue"
  - "Every await added to a method that promises not to throw gets a dispose-race audit: name the dispose schedule that can land before its continuation and cover it with a real-libmpv case"
  - "Docs cite what the source line actually says: client.h:127-129 for the absence of ordering between async and other calls, misc/dispatch.c:283-286 for lock requests before the queue head, misc/dispatch.c:142-147 for the tail append that makes queued items first-in-first-out"

requirements-completed: [FLKE-04]   # verbatim copy of the plan's `requirements` field.

# Coverage metadata (#1602) — one entry per shipped deliverable.
coverage:
  - id: D1
    description: "Ordered snapshot read in Player.removeById (RULING D3 = H2 retry-ordered=yes): under an occupier-forced un-awaited burst the call returns true, the live list is [b, d, c], the projection read right after the return is [b, d, c], and the three burst ids survive; the same case failed before the change"
    requirement: FLKE-04
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-04 removeById ordered snapshot (real libmpv) removeById resolves behind the caller's un-awaited burst (occupier forced)"
        status: pass
      - kind: other
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && dart test (real libmpv): 00:09 +239 ~2: All tests passed!"
        status: pass
    human_judgment: false
  - id: D2
    description: "Benign outcomes that need no ordered read and dispose races: a second call for a removed id returns false with the list unchanged; dispose in the same turn returns false; a handle disposed from a synchronous events listener as the ordered reply arrives returns false and nothing is thrown"
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-04 removeById ordered snapshot (real libmpv) removeById twice: the second call is a benign miss"
        status: pass
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-04 removeById ordered snapshot (real libmpv) removeById racing dispose in the same turn returns false"
        status: pass
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-04 removeById ordered snapshot (real libmpv) removeById is benign when a listener disposes the handle as the ordered reply arrives"
        status: pass
    human_judgment: false
  - id: D3
    description: "Public surface unchanged: api_freeze_test.dart is byte-identical to 67a4b48 and passes; removeById keeps its signature and Future<bool>; no new public or @visibleForTesting member"
    verification:
      - kind: other
        ref: "git diff --quiet 67a4b48 -- packages/mpv_kit/test/api_freeze_test.dart (exit 0) and dart test test/api_freeze_test.dart (00:00 +1: All tests passed!)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Contract docs aligned with the implementation: removeById dartdoc, two README paragraphs and a new ## 0.1.10 CHANGELOG entry state that the index comes from an ordered read behind the caller's un-awaited writes, name the residual window, cite misc/dispatch.c and no longer say one core dispatch hop; the CHANGELOG is append-only"
    verification:
      - kind: other
        ref: "Task 2 <automated> static gate, run as written from the repo root: exit 0 (player.dart misc/dispatch.c 5 lines and un-awaited 1 line; README un-awaited 2 lines and 'dispatch hop' 0; CHANGELOG ## 0.1.10 on top, +7 / -0 against 67a4b48)"
        status: pass
    human_judgment: true
    rationale: "The gates check that the citations and the word un-awaited are present and that the old wording is gone. Whether the prose is accurate to the implemented ordering and to what remains uncovered is a reading judgment; the deviation and the two added doc sentences should be read by a person."
  - id: D5
    description: "Latency evidence (log only): 20 insert-then-remove rounds on one idle player print one FLKE-PROBE line with schema flke-latency-1, medianUs and maxUs; no timing enters an expectation"
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-04 removeById ordered snapshot (real libmpv) ordered-snapshot latency samples (log only)"
        status: pass
      - kind: other
        ref: "log line ^FLKE-PROBE {\"schema\":\"flke-latency-1\" present in .planning/tmp/p31-03-t1.log and in .planning/tmp/p31-03-full.log"
        status: pass
    human_judgment: false

# Metrics
duration: 26 min
completed: 2026-12-05
status: complete
---

# Phase 31 Plan 03: Ordered removeById Snapshot Read + Contract Docs Summary

**`Player.removeById` now resolves its index from one ordered snapshot read queued behind every async playlist write the caller already enqueued, so the application's own un-awaited `insertAt` / `add` calls no longer make it remove the wrong entry (RULING D3 = H2 retry-ordered=yes); an occupier-forced real-libmpv case was red before the change and is green after it, the dartdoc, README and a new `## 0.1.10` CHANGELOG entry describe the contract as implemented, the public surface is unchanged and the full suite is green.**

## Performance

- **Duration:** 26 min wall clock (25 min 28 s measured just before this SUMMARY was written), 2026-12-05T09:38:11Z → 2026-12-05T10:03:39Z.
- **Timeline (UTC):** 09:38:11 plan start · 09:50:43–09:50:49 RED run (exit 1, 1 failed) · 09:52:50–09:52:57 first GREEN run against the plan-prescribed shape (4 passed, 1 failed: the listener-dispose case, see deviation 1) · 09:53:38–09:53:55 run after the liveness clause (33 passed, freeze gate 1 passed) · 09:54:41 Task 1 verify (exit 0, 34 passed) · 09:56:53 Task 1 commit `1e12e73` · 09:59:32–09:59:51 Task 2 full-suite gate (239 passed, 2 pre-existing skips) · 10:01:16 Task 2 commit `5bf932a`.
- **Tasks:** 2
- **Files modified:** 4 tracked files outside `.planning/` — `packages/mpv_kit/lib/src/player/player.dart`, `packages/mpv_kit/test/playlist_test.dart`, `packages/mpv_kit/README.md`, `packages/mpv_kit/CHANGELOG.md` (+314 / −52 against the plan base `6462934`) — plus this SUMMARY and the STATE / ROADMAP / REQUIREMENTS bookkeeping.
- **Environment:** one Windows x64 host, Dart SDK 3.14.0 (stable), pinned bundle v0.1.9 (`mpv v0.42.0`), real libmpv through the plan's own `MPV_KIT_LIBMPV_PATH` / `PATH` prefix.

## Accomplishments

- **Task 1 — ordered snapshot read (H2), one green commit `1e12e73`, tests and implementation together.**
  - `removeById` keeps its synchronous first read and the unknown-id fast path byte for byte (a disposed player still throws `StateError` at the first mpv call; an unknown id still returns `false` without any ordered read).
  - The index is resolved from one ordered snapshot read (`await mpv.getPropertyAsync('playlist')`), which is queued behind every async item the caller already enqueued. The per-index re-check and the `playlist-remove` enqueue then share one synchronous stretch.
  - RULING `retry-ordered=yes`: the bounded retry read is ordered as well.
  - New private `_readOrderedPlaylistSnapshot()`; `null` on `MpvException` and on `StateError`.
  - New group `FLKE-04 removeById ordered snapshot (real libmpv)` with five cases (four planned, one added by deviation 1).
- **Task 2 — contract docs, commit `5bf932a`, comments and documentation only.** `removeById` dartdoc, both README paragraphs and a new `## 0.1.10` CHANGELOG entry describe the ordering as implemented; the single "core dispatch hop" wording is gone from `player.dart` and the README; the released `## 0.1.8` and `## 0.1.9` text is unchanged.
- **Public surface unchanged.** `packages/mpv_kit/test/api_freeze_test.dart` is byte-identical to `67a4b48` and passes; the only new member is private; `removeById` keeps `Future<bool> removeById(int id)`.
- **Protected surface untouched.** Outside `.planning/`, exactly four files differ from the plan base `6462934` (the four listed above). No file under `packages/mpv_kit_video`, `packages/mpv_kit_libs`, `native/`, `example/`, `.github/`, any pubspec or any golden / render-backend file was touched. Zero new dependencies.

## Task Commits

Each task was committed atomically through the GSD commit verb with the project's pre-commit hook active:

1. **Task 1: 按 RULING D3 落地 `removeById` 的有序快照读（H2）** — `1e12e73` (fix, tests + implementation in one green commit)
2. **Task 2: `removeById` 契约文档对齐实现并过全套件门** — `5bf932a` (docs: `player.dart` comments, `README.md`, `CHANGELOG.md` only)

**Plan metadata:** the bookkeeping commit that carries this SUMMARY (`docs(31-03): complete …`). Its hash cannot be written inside the file it commits; the executor's return reports it.

## Files Created/Modified

- `packages/mpv_kit/lib/src/player/player.dart` — Task 1: the resolution block and the retry read of `removeById` (private code path only) and the new private `_readOrderedPlaylistSnapshot()`; Task 2: the `removeById` dartdoc, the inline comment after the command, the `_playlistRemoveIndex` doc comment and its collateral-detection comment.
- `packages/mpv_kit/test/playlist_test.dart` — `_entriesOf` (parses a `playlist` node that arrived as an async reply), `_latencySamples = 20`, and the FLKE-04 group after the FLKE-02 group. 33 tests in the file (28 before). Exactly two explicit timeouts, both left by 31-02.
- `packages/mpv_kit/README.md` — the "Remove by id, not by index" paragraph and the "Async ordering contract" paragraph.
- `packages/mpv_kit/CHANGELOG.md` — new `## 0.1.10` section at the top (+7 lines, no removed line).
- `.planning/phases/31-flke-playlist/31-03-SUMMARY.md` — this file.
- `.planning/STATE.md`, `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md` — bookkeeping written by the GSD tooling, plus one hand-written line. ROADMAP: Phase 31 at 3/5 plans executed, 31-03 checked, status still In Progress. STATE: plan 4 of 5, stopped at 31-03 complete with 31-04 next and its blocking-human push gate, one metric row (26 min, 2 tasks, 4 files), five decisions, and the Operator Next Steps bullet brought up to date by hand (it still pointed at 31-02). REQUIREMENTS: FLKE-04 marked complete on both surfaces; no sibling plan declares it, so the shared-ID gate let it through.
- Not modified, by ruling: `.planning/phases/31-flke-playlist/31-DECISIONS.md` (D3 is `H2 retry-ordered=yes`, so no `NOTE retry-window` line is required; D3 is not H0, so no H0 record). Not created, by RULING D5 = in-file: `packages/mpv_kit/test/flke_scheduling_test.dart`.

## RULING Branches Executed (read from 31-DECISIONS.md)

| RULING | Line | Branch executed |
|---|---|---|
| D3 (gate B) | 68 | `H2 retry-ordered=yes` — H2 implemented, and the bounded retry read is ordered as well |
| CHANGELOG (gate B) | 69 | `new-0.1.10-section` — new `## 0.1.10` section above `## 0.1.9`; released text untouched |
| D5 (gate A) | 39 | `in-file` — the FLKE-04 group is inside `playlist_test.dart` |

Each line reads `… 用户选择「… (Recommended)」 | date=2026-12-05`: the user chose the recommended option at the 31-01 gate B checkpoint (D3, CHANGELOG) and at the gate A checkpoint (D5) on 2026-12-05. The precondition held: `test -s …/v0.1.9/windows-x64/lib/libmpv-2.dll` exit 0, checked read-only, with no `dart test` run before the first change.

## TDD Record (Task 1, `tdd="true"`)

The plan's own rule applies: 「红态只记录、不单独提交」 and 「提交（测试与实现同一个绿色提交）」. No red state is committed.

### RED — against the unchanged product

`player.dart` was identical to HEAD (`git diff --quiet` exit 0 immediately before the run); only the test file carried the new group.

Command, from `packages/mpv_kit` under the plan's environment prefix: `dart test test/playlist_test.dart -N "un-awaited burst"` — exit 1, 2026-12-05T09:50:43Z → 09:50:49Z. Output, verbatim:

```
00:00 +0: loading test/playlist_test.dart
00:00 +0: (setUpAll)
00:00 +0: FLKE-04 removeById ordered snapshot (real libmpv) removeById resolves behind the caller's un-awaited burst (occupier forced)
00:00 +0 -1: FLKE-04 removeById ordered snapshot (real libmpv) removeById resolves behind the caller's un-awaited burst (occupier forced) [E]
  Expected: true
    Actual: <false>
  the index must be resolved from a read queued behind the un-awaited burst, not from the synchronous first read, which still saw [a] alone
  
  package:matcher                expect
  test\playlist_test.dart 906:7  main.<fn>.<fn>
  
00:00 +0 -1: (tearDownAll)
00:00 +0 -1: Some tests failed.

Failing tests:
  test/playlist_test.dart: FLKE-04 removeById ordered snapshot (real libmpv) removeById resolves behind the caller's un-awaited burst (occupier forced)

Consider enabling the flag chain-stack-traces to receive more detailed exceptions.
For example, 'dart test --chain-stack-traces'.
```

- **Target test:** `FLKE-04 removeById ordered snapshot (real libmpv) removeById resolves behind the caller's un-awaited burst (occupier forced)`. One test discovered, one failed.
- **Expected:** `removed` is `true`. **Actual:** `false`, on the planned assertion `expect(removed, isTrue)`.
- **Why it failed (the intended reason):** the old implementation resolved index 0 from the synchronous first read, which the occupier forced ahead of the burst; `playlist-remove 0` then hit the burst entry that had shifted into index 0 and the target survived.
- **Semantic assessment:** a valid RED. The file loaded, `setUpAll` and `tearDownAll` ran, and the failure is the planned behavior failing on the planned assertion — not a compile, fixture or unrelated failure.
- **Machine classifier:** `gsd_run check tdd-red-evidence` was not run. The `dart test` reporter is not one of its supported report formats, this project has no `.gsd/tdd-evidence/` directory (no earlier plan used it) and this run's file scope does not include it. The record kept instead is the verbatim log above, mirrored in the gitignored scratch files `.planning/tmp/p31-03-t1-red.log` and `.planning/tmp/p31-03-t1-red-evidence.json`. The assessment is the semantic one the dispatch asked for, not a machine verdict.

### GREEN — after the plan-prescribed H2 shape, before the commit

First run of the new group against the prescribed implementation (`dart test test/playlist_test.dart -N "FLKE-04"`, exit 1): the burst case passed, and so did the twice-miss case, the same-turn dispose case and the latency case. The fifth case failed with a `StateError` thrown out of `removeById`; that is deviation 1 below, and its output is quoted there. After the liveness clause was added, the same command shape passed for the whole file (33 passed) and the freeze gate passed.

### Regression — existing `removeById` cases and the freeze gate

All seven cases the plan names still pass, plus the two 31-02 cases that call `removeById`:

| Case | Result |
|---|---|
| `removes the exact middle entry by id and keeps the rest` | pass |
| `unknown ids return false without throwing` | pass |
| `a foreign instance id is benign and never removes anything` | pass |
| `removeById throws StateError after dispose` | pass (the synchronous first read is still first) |
| `eof advance: concurrent removals neither throw nor remove wrongly` | pass |
| `end-file(redirect): stale m3u entry id is benign and expansion survives; openPlaylist auto-expands too` | pass |
| `autocreate-playlist: removal targets the sibling-shifted entry precisely` | pass |
| 31-02 `coalesced property events: removal resolves the live snapshot, not the lagging Dart cache` | pass |
| 31-02 `reply barrier: the burst lands before the removal and the removal still hits the target` | pass |
| `api_freeze_test.dart` — `public API is frozen to the baseline plus the documented seams` | pass (`00:00 +1: All tests passed!`) |

## The Product Change, Exactly

Private members of `Player` only, in `packages/mpv_kit/lib/src/player/player.dart`:

1. **Unchanged first block.** `_readLivePlaylistSnapshot()` synchronously; `null` means reconcile and `false`; an id that is not in that snapshot means reconcile and `false`, with no ordered read.
2. **Ordered resolution.** `final ordered = await _readOrderedPlaylistSnapshot();`. It re-resolves `index` and `knownIds` from the ordered snapshot; `index < 0` means reconcile and `false`.
3. **One synchronous stretch.** `_tryReadPlaylistId(index)` is re-checked and, on a match, `_playlistRemoveIndex(index, id, knownIds)` is called with no await in between. A mismatch is a benign miss (reconcile, `false`), not attempted again.
4. **Outcome handling unchanged.** `gone` → `true`; accepted-but-unclean → `false`.
5. **Ordered retry (`retry-ordered=yes`).** The bounded retry read is `await _readOrderedPlaylistSnapshot()`; its null check, `retryIndex` resolution, synchronous re-check and `_playlistRemoveIndex` call are as before.
6. **New `_readOrderedPlaylistSnapshot()`** — `await mpv.getPropertyAsync('playlist')`, parsed like `_readLivePlaylistSnapshot()`; `null` on `MpvException` and on `StateError`.
7. **Liveness clause (deviation 1).** Each null check after an awaited ordered read also tests `_disposed || mpv.isDisposed`, so a handle that died between the reply and the continuation produces a benign `false` instead of a `StateError` from the re-check.

No new public or `@visibleForTesting` member; no field added to `Player`.

## What H2 Still Does Not Cover

The ordered read covers only the writes that were queued **before** the `removeById` call. The plan's FLAGGED ASSUMPTION (edge probe unclassified, FLKE-04) stands as written:

- A write enqueued **after** the call is not covered.
- A write enqueued **during the await** that executes between the re-check and the command is not covered.

Both degrade the *result* to a benign `false` — the re-check catches a shifted target, and collateral detection catches a call after which another known id vanished — but in the second window the entry that shifted into the index may already have been removed. "The wrong entry is never touched" is not an absolute promise, and the dartdoc and README say so. The same holds for mpv's own rewrites (a redirect expansion, another client's `stop` + `open`).

## Evidence — this one Windows machine only

All numbers come from one Windows x64 host (Dart SDK 3.14.0, pinned bundle v0.1.9, `mpv v0.42.0`). They say nothing about macOS or Linux.

### Latency (research assumption A5) — log-only data from 20 samples on one host

The `flke-latency-1` line from the final full-suite run (Task 2 gate, on the tree committed as `5bf932a`), verbatim:

```
FLKE-PROBE {"schema":"flke-latency-1","samples":[885,684,650,666,656,750,1163,800,843,701,813,674,646,648,601,627,584,680,737,665],"medianUs":677.0,"maxUs":1163,"os":"windows"}
```

`medianUs` = 677.0, `maxUs` = 1163. The line is printed by a test that asserts only that each of the 20 removals returned `true`; the timings are logged and never expected. It is one sample of 20 rounds on one host, not a latency result for other machines.

The same line in every run of this plan:

| Run | Tree | `medianUs` | `maxUs` | Notes |
|---|---|---|---|---|
| First GREEN run, prescribed shape | working tree before `1e12e73` | 698.0 | 1021 | group filter only |
| After the liveness clause | = `1e12e73` | 575.0 | 671 | whole file |
| Task 1 verify | = `1e12e73` | 568.0 | 836 | whole file + freeze gate |
| Task 2 full-suite gate | = `5bf932a` | 677.0 | 1163 | whole package |

So the extra round trip cost a median of roughly 0.57–0.70 ms and a maximum of 0.67–1.16 ms per call on this host. A5 ("the extra round trip is negligible") is supported on this host by this log-only data and remains unmeasured elsewhere.

### The 31-02 probe lines, unchanged in meaning

`flke-probe-1` reported `forced.pre == forced.total == 20` in every run of this plan (Task 1 verify: `enqueueReadUs` 629–1724, `occupierTotalUs` 37500–63112; full-suite gate: 732–1715 and 40389–69961). The probe does not call `removeById`, so it is not affected by H2.

### Test 3 — kept

`removeById racing dispose in the same turn returns false` did what the plan specified: `removeById(idA)` and `player.dispose()` in one synchronous turn, and `await pending` was `false`, in the first GREEN run and in every later run. The plan flagged it as an unverified assumption and asked for it to be deleted if it did not return `false`; it did, so it stays. No product code was changed and no wait was added for it.

Scratch logs (gitignored, `.planning/tmp/`): `p31-03-t1-red.log`, `p31-03-t1-red-evidence.json`, `p31-03-t1-h2-prescribed.log` (the failing prescribed-shape run), `p31-03-t1-runC-playlist.log`, `p31-03-t1-runC-freeze.log`, the plan's own `p31-03-t1.log` and `p31-03-full.log`.

## Full-Suite Gate and Static Gates

**Full suite (Task 2 `<automated>`, run as written from the repo root, real libmpv): exit 0.**

```
Analyzing mpv_kit...
No issues found!
00:09 +239 ~2: All tests passed!
```

The two skips predate this plan and are in files it does not touch: `format_matrix_test.dart` (`format matrix`, skipped unless `MPV_KIT_FORMAT_SAMPLES` is set) and the stream-bridge case (`stream_bridge_test.dart`, skipped because the pinned libmpv has no patch 0006). `playlist_test.dart` and `api_freeze_test.dart` contain no skip mechanism.

| Gate | Value on `5bf932a` | Baseline `67a4b48` |
|---|---|---|
| `_readOrderedPlaylistSnapshot` in `player.dart` | 3 lines | 0 |
| `removeById` signature line | unchanged (`Future<bool> removeById(int id)`) | — |
| `@visibleForTesting` lines added | 0 | — |
| `api_freeze_test.dart` vs `67a4b48` | byte-identical (`git diff --quiet` exit 0), test passes | — |
| `delayed(` in `playlist_test.dart` | 5 (limit 5) | 5 |
| `retry:` | 0 | 0 |
| `Timer(` | 0 | 0 |
| `_pollUntil(` | 12 (limit 12) | 12 |
| `timeout: const Timeout(` | exactly 2 (P1 and the histogram, both from 31-02) | 0 |
| `misc/dispatch.c` in `player.dart` | 5 lines | 0 |
| `un-awaited` in `player.dart` | 1 line | 0 |
| `dispatch hop` in `player.dart` (case-insensitive) | 0 | 3 |
| `misc/dispatch.c` in `README.md` | 1 line | 0 |
| `un-awaited` in `README.md` | 2 lines | 0 |
| `dispatch hop` in `README.md` (case-insensitive) | 0 | 1 |
| `## 0.1.10` in `CHANGELOG.md` | 1, first line of the file | 0 |
| `CHANGELOG.md` vs `67a4b48` | +7 lines, 0 deleted lines | — |

`dart analyze --fatal-infos`: `No issues found!` before each of the two commits and in the full-suite gate. `dart format` (read-only check) reports no change in any line this plan wrote. Line endings are LF before and after for all five Dart / Markdown files.

## Decisions Made

- **Liveness clause placed in `removeById`, not in the helper.** It has to sit in the same synchronous stretch as the re-check and the enqueue; a check inside the helper would still leave one microtask boundary before the re-check.
- **How the burst ids are obtained.** The plan asks the burst case to assert that the burst entries' ids are still in the live list, but by the time `removeById` returns the pre-removal list is gone. The test queues one extra ordered read right behind the burst and ahead of everything `removeById` queues; its reply carries the post-burst, pre-removal list. `_entriesOf` parses that node the way `_livePlaylist` parses a directly read one. `_livePlaylist` itself is unchanged.
- **The cache is read before `Future.wait`.** "Read immediately after the return" is taken literally: `cacheAfterReturn` is captured right after `await player.removeById(...)` and before any further await, so the assertion depends on `removeById`'s own `_reconcileFromLive()` and not on a later property notification.
- **The twice-miss case seeds three entries**, so "the list is unchanged" is a real statement (`[a, c]` before and after the second call, live and projection).
- **Median of an even count.** 20 samples: the median is the mean of the two middle order statistics, so `medianUs` is printed as a float.
- **Documentation beyond the four sites the plan names** (Task 2), each a comment or dartdoc line in `player.dart` or its README mirror:
  - the opening sentence now says the index comes from "an ordered live `playlist` snapshot (see below)" instead of "the freshest live `playlist` snapshot", in the dartdoc and in the README;
  - the "rewritten inside the hop" phrase in `_playlistRemoveIndex`'s collateral comment became "rewritten after the snapshot that resolved [index]";
  - the `removeById` dartdoc gained one sentence stating that a dispose which races the rest of the call yields a benign `false`; this is true of the implementation and is covered by two tests;
  - citations follow what each source line says. `client.h:127-129` is cited for the absence of ordering between async and other calls (that is what the header states), and the first-in-first-out property of queued items is additionally anchored to the tail append at `misc/dispatch.c:142-147`. The plan asked for `client.h:127-129` next to the FIFO statement; both citations are present.
- **The README does not carry the dispose sentence.** The README never described dispose races for `removeById`; the plan asked its two paragraphs to mirror the ordering conclusions, and they do.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing error handling] A `StateError` could escape `removeById` when a listener disposed the handle as the ordered reply arrived**
- **Found during:** Task 1 (first GREEN run of the new group, against the implementation exactly as the plan prescribes, before the commit)
- **Issue:** the prescribed shape awaits the ordered read and then calls `_tryReadPlaylistId(index)`. `mpv.dart` explicitly supports dispose being re-entered from a synchronous `events` listener (`_closeIfOpen`'s own comment). In that schedule the reply is delivered, the listener disposes the handle inside the same drain, and the continuation then meets a dead handle: `_tryReadPlaylistId` catches only `MpvException`, so `StateError` left `removeById` for user code. That contradicts the plan's threat T-31-10 mitigation for the dispose race ("不挂起、不向用户代码抛错"). Observed output, verbatim:

  ```
  00:00 +3 -1: FLKE-04 removeById ordered snapshot (real libmpv) removeById is benign when a listener disposes the handle as the ordered reply arrives [E]
    Bad state: Mpv has been disposed
    package:mpv_kit/src/core/mpv.dart 733:20        Mpv._ensureAlive
    package:mpv_kit/src/core/mpv.dart 466:5         Mpv.tryGetProperty
    package:mpv_kit/lib/src/player/player.dart 1785:26  Player._tryReadPlaylistId
    package:mpv_kit/lib/src/player/player.dart 1102:9   Player.removeById
    ===== asynchronous gap ===========================
    test\playlist_test.dart 991:14                  main.<fn>.<fn>
  ```

- **Fix:** the null check after each awaited ordered read (first attempt and retry) also tests `_disposed || mpv.isDisposed` and returns a benign `false` after `_reconcileFromLive()`. It sits in the same synchronous stretch as the re-check and the enqueue, so nothing is sent to a dead handle. The retry path has the same clause for the same reason.
- **Files modified:** `packages/mpv_kit/lib/src/player/player.dart` (two `if` conditions and their comments); `packages/mpv_kit/test/playlist_test.dart` (one added test).
- **Test:** `removeById is benign when a listener disposes the handle as the ordered reply arrives` — a synchronous `events` listener calls `player.mpv.dispose()` on the `playlist` reply; the test asserts `false`, no throw, and asserts its own premise (`player.mpv.isDisposed`). No sleep, no retry annotation, no timer, no explicit timeout. The plan describes four cases in the FLKE-04 group; there are five because of this fix.
- **Verification:** the case failed with the output above before the clause, and passed after it; the whole file (33 passed), the freeze gate, Task 1's verify command (exit 0) and the full suite (239 passed) are green on the committed tree.
- **Committed in:** `1e12e73` (part of the Task 1 commit; it cannot be reverted separately)

---

**Total deviations:** 1 auto-fixed (1 missing error handling).
**Impact on plan:** the prescribed H2 shape is implemented as written — same reads, same order, same synchronous stretch, same retry extension — with one extra clause on each of two `if` conditions and one extra test. No assertion was weakened, no wait was added, no public member was added, and no command was re-run unchanged to obtain a pass. If the orchestrator judges the clause out of scope, the removal is the two `|| _disposed || mpv.isDisposed` clauses and that one test; doing so reopens the throw path shown above.

## Issues Encountered

- The prescribed implementation threw on the listener-dispose schedule (deviation 1). Diagnosed from the stack trace and from `mpv.dart`'s drain and dispose code, fixed with the liveness clause, and re-verified once after the change.
- `dart format` (Dart 3.14.0) wants to join one line this plan did not touch: `clearAnime4kChain` in `player.dart` (commit `2d50c68f`, 2026-12-02). It predates this plan, is outside this plan's hunks and was left alone. It is recorded here because this run's file scope does not include `deferred-items.md`.
- No assertion failed for any reason other than the two documented above.

## What Is Not Verified

- **A6 — the local failure rate on other machines.** The roughly 5% local rate of the old test is the research's measurement on this host; nothing here says how it behaves elsewhere.
- **A2–A4 — occupier margin and `demuxer-lavf-list` availability on hosted macOS / Linux.** The burst case uses the same 200-read occupier as 31-02's probe. It has run only on this Windows machine. On another platform the property may be missing or the margin too small; either makes the case fail honestly, and it is never retried.
- **A5 — latency anywhere but this host,** and it is log-only data from 20 samples per run.
- **The S2 un-audited scope.** The five direct cache reads after an await in `player_test.dart:76, 167, 186-188`, `stream_bridge_test.dart:201` and `audio_devices_test.dart:17` remain un-audited (RULING S2 = defer-other-tests-audit).
- **Repeatability.** Each test of the new group passed in three whole-file runs and one whole-package run on this host. That is not a stability result; the 100 local runs are 31-04's and the hosted run is 31-05's.
- **The graph-based impact review.** The plan suggests `review-changes` or `security-review` before the H2 commit. The code-review-graph MCP tools and its CLI are not available in this session, so the review was source-based only: `removeById` has no production caller (tests and one docs mention), no production code awaited `getPropertyAsync` before this change, and the only callers of the changed private helpers are inside `removeById`.

## Requirements

- **Claimed by the plan's frontmatter:** `requirements: [FLKE-04]`.
- **FLKE-04** (`REQUIREMENTS.md`): 产品加固（是否做由阶段裁定）：`Player.removeById` 的快照读与写入同序，应用自身未 await 的写入不会导致删错条目.
- **Delivered:** the ruling was made (RULING D3 = `H2 retry-ordered=yes`) and executed. `removeById`'s snapshot read is ordered with the caller's writes, and the real-libmpv burst case shows that the application's own un-awaited writes no longer make it remove the wrong entry. The limit of that guarantee is the residual window described above, which the dartdoc, README and CHANGELOG state. `REQUIREMENTS.md` now shows FLKE-04 as Complete (checkbox and traceability table).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 31-04 (FLKE-05: full-suite gate, 100 local runs ledger, then the push gate).
- **31-04 has a blocking push gate for the user:** a `checkpoint:decision` with `gate="blocking-human"`, at which the user approves the push by the reviewed tip sha or defers. It is not auto-approvable.
- For the orchestrator before dispatching 31-04:
  - the branch tip now carries a product change (`1e12e73`) plus a docs commit (`5bf932a`); `player.dart`, `playlist_test.dart`, `README.md` and `CHANGELOG.md` are the only non-`.planning/` files that differ from `6462934`;
  - deviation 1 (the liveness clause and the fifth test) is part of `1e12e73` and should be part of what the user reviews at the push gate;
  - `playlist_test.dart` has 33 tests and prints one `flke-latency-1` line per run, so the 100-run ledger will contain 100 of them; `medianUs` is a float;
  - the full suite takes about 10 s here and reports `+239 ~2`; the two skips are pre-existing;
  - `31-DECISIONS.md` was not changed by this plan.

---
*Phase: 31-flke-playlist*
*Completed: 2026-12-05*

## Self-Check: PASSED

- Created files exist: `.planning/phases/31-flke-playlist/31-03-SUMMARY.md`; `packages/mpv_kit/test/flke_scheduling_test.dart` confirmed absent (RULING D5 = in-file).
- Modified files exist: `packages/mpv_kit/lib/src/player/player.dart`, `packages/mpv_kit/test/playlist_test.dart`, `packages/mpv_kit/README.md`, `packages/mpv_kit/CHANGELOG.md`.
- Task commits exist and are ancestors of HEAD: `1e12e73` (Task 1), `5bf932a` (Task 2).
- Evidence: the RED output, the error output of the run against the prescribed shape, and the four `flke-latency-1` lines quoted above match the logs under `.planning/tmp/` (`p31-03-t1-red.log`, `p31-03-t1-h2-prescribed.log`, `p31-03-t1-runC-playlist.log`, `p31-03-t1.log`, `p31-03-full.log`).
- Static values in the gate table were re-measured on `5bf932a`; `git diff --name-only 6462934 HEAD` lists exactly the four permitted files.
- Frontmatter: all required keys present; `status: complete`; `plan_head_after` equals HEAD at SUMMARY write; `commits` is the measured count 2; `requirements-completed` is a verbatim copy of the plan's `requirements` field.
- Both tasks' `<automated>` verify commands were run as written and exited 0; every acceptance criterion was executed and logged PASS.
- Stubs, skipped tests, unrun verify commands: none. Threat surface: nothing beyond the plan's threat model. `.planning/WINDOWS.md` was not modified (the one deviation is closed inside its own task, and this run's file scope does not include it).
