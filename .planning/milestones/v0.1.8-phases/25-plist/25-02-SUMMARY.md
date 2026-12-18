---
phase: 25-plist
plan: 02
subsystem: api
tags: [dart, libmpv, playlist, removeById, playlistEvents, api-freeze, docs]

requires:
  - phase: 25-plist
    plan: 01
    provides: MpvPlaylistEntry value equality (==/hashCode) with isCurrent/playing/honestly-null duration, insertAt/insertNext/insertPrevious/appendPlay on mpv 0.42 +play flags, the _newIdlePlayer() test helper, and the api_freeze baseline rows for the four insert methods
provides:
  - sealed MpvPlaylistEvent hierarchy (EntriesAdded/EntriesRemoved/Reordered/EntryUpdated/CurrentChanged/PlayingChanged) with value equality and unmodifiable snapshot lists
  - Player.playlistPlayingIndex (playlist-playing-pos binding) and Player.playlistEvents (full-snapshot diff + StartFile/EndFile correlation with EndFileReason carry and redirect backfill)
  - Player.removeById — race-safe id-keyed removal with live id->index resolution, pre-command playlist/<idx>/id re-verification, post-removal live verify + reconcile, bounded single retry, benign never-throw mismatch handling
  - @visibleForTesting seams diffPlaylistSnapshotsForTesting and applyPlaylistMoveForTesting (authoritative playlist-move paradox model)
  - Real-libmpv test suite: four concurrency races, two-state semantics, live move cross-check, D-01 open() verification
  - PLIST-05 documentation: README ## Playlist, MIGRATING mapping, dartdoc contracts, CHANGELOG ## 0.1.8
affects: [phase-28-legal-release]

actuals:
  tokens: 48000
  tasks: 3
  commits: 4
plan_head_before: 1b4a6899d422cde30eec6a61cbaf73bb7d4085f9
plan_head_after: 639bfa4442d83bcd22b76433bf8e29917acb83f0

tech-stack:
  added: []
  patterns:
    - "Full-snapshot diff projection: playlistEvents are computed by diffing complete mpv playlist snapshots (id-keyed, positional fallback for id-less entries) and replacing the baseline wholesale — never incrementally mutating a Dart-owned list"
    - "removeById safety chain: fresh live read -> id->index -> playlist/<idx>/id re-verify -> command -> post-removal live verify -> _reconcileFromLive(); every benign mismatch returns false; at most one bounded retry (relies on mpv dispatch FIFO so the live read observes previously queued commands)"
    - "ShutdownEvent ordering discipline: reset projection baselines BEFORE MpvState._reset() because sync:true controllers fire listeners synchronously"

key-files:
  created: []
  modified:
    - packages/mpv_kit/lib/src/player/models.dart
    - packages/mpv_kit/lib/src/player/player.dart
    - packages/mpv_kit/test/api_freeze_test.dart
    - packages/mpv_kit/test/models_test.dart
    - packages/mpv_kit/test/playlist_test.dart
    - packages/mpv_kit/README.md
    - docs/MIGRATING_FROM_MEDIA_KIT.md
    - packages/mpv_kit/CHANGELOG.md

key-decisions:
  - "removeById reads catch non-StateError MpvException (tryGetProperty only suppresses propertyUnavailable/propertyNotFound) and return benign null/false — absorbing plan-checker round-1 advisory (a)"
  - "ShutdownEvent resets _prevPlaylist/_prevCurrentPos/_prevPlayingPos/_activePlayingEntryId/_lastEndReason BEFORE s._reset() so sync controller listeners never emit shutdown-instant diff events — absorbing plan-checker round-1 advisory (b)"
  - "diff flags-only playlist flips emit no events: current/playing markers have their own carriers (CurrentChanged/PlayingChanged); EntryUpdated compares filename/title/duration only"
  - "eof-advance race test uses A=1.2s/B=2s rather than the plan's uniform 0.4s: mpv applies queued commands even mid-eof-transition, and the wider window keeps assertions deterministic under CI jitter while removeA still fires inside the observed transition"

patterns-established:
  - "playlistEvents test pattern: subscribe an early events list, submit the command, then _pollUntil on the list — mpv may drain a playlist property notification BEFORE the command reply, so firstWhere after `await insertAt` misses the event (verified by instrumentation)"
  - "Real-libmpv redirect-event tests seed m3u entries via insertAt (never loaded) so the Dart projection provably observes the pre-redirect state; direct open(m3u) can coalesce the intermediate state away"

requirements-completed:
  - PLIST-02
  - PLIST-03
  - PLIST-05

coverage:
  - id: D1
    description: "PLIST-03 core: MpvPlaylistEvent sealed hierarchy, playlistPlayingIndex/playlistEvents snapshot diff with event correlation, removeById safe removal, move-paradox seam, api-freeze additive baseline"
    requirement: PLIST-03
    verification:
      - kind: unit
        ref: "packages/mpv_kit/test/api_freeze_test.dart#public API is frozen to the baseline plus the documented seams"
        status: pass
      - kind: unit
        ref: "packages/mpv_kit/test/models_test.dart#Player.diffPlaylistSnapshotsForTesting"
        status: pass
      - kind: unit
        ref: "packages/mpv_kit/test/models_test.dart#Player.applyPlaylistMoveForTesting (playlist-move paradox)"
        status: pass
    human_judgment: false
  - id: D2
    description: "PLIST-03 verification on real libmpv: removeById basics + id scoping, four concurrency races (eof advance, end-file redirect, autocreate-playlist, coalesced events), two-state playlistEvents/playlistPlayingIndex, playlist-move live cross-check, dispose lifecycle"
    requirement: PLIST-03
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-03 removeById basics and id scoping (real libmpv)"
        status: pass
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-03 removeById mpv concurrency races (real libmpv)"
        status: pass
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#SC3 playlistEvents / playlistPlayingIndex two-state (real libmpv)"
        status: pass
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-05 playlist-move paradox live cross-check (real libmpv)"
        status: pass
    human_judgment: false
  - id: D3
    description: "PLIST-02 D-01 open() replace semantics verified on real libmpv and documented; PLIST-05 docs: README ## Playlist, MIGRATING mapping tables, dartdoc contracts, CHANGELOG ## 0.1.8"
    requirement: PLIST-02
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-02 open() D-01 replace semantics (real libmpv)"
        status: pass
      - kind: other
        ref: "grep gates: CHANGELOG ^## 0.1.8=1, README ^## Playlist=1 + autocreate-playlist + unshufflePlaylist, MIGRATING playlist-move, player.dart autocreate-playlist (all pass); dart analyze --fatal-infos clean; full suite line coverage 94.1% >= 80%"
        status: pass
    human_judgment: false
  - id: D4
    description: "PLIST-05 semantic-contract completeness (move paradox, m3u/loadlist/HLS, loop-shuffle three-concept map, unshuffle single restore, async ordering, instance-scoped ids) reads correctly for downstream Flutter users"
    requirement: PLIST-05
    verification: []
    human_judgment: true
    rationale: "Doc semantics for human readers cannot be proven by greps; the verifier should skim README ## Playlist and MIGRATING_FROM_MEDIA_KIT.md for accuracy"

duration: 58min
completed: 2026-12-01
status: complete
---

# Phase 25 Plan 02: Race-Safe Removal, Two-State Playlist Events & Documentation Closeout Summary

**`Player.removeById` with verified id-keyed removal across four real-libmpv concurrency races, `playlistEvents` full-snapshot diff distinguishing current-pos from playing-pos, `playlist-move` paradox unit + live cross-check, and complete PLIST-05 documentation with 94.1% line coverage**

## Performance

- **Duration:** 58 min (31 min plan execution + 27 min review follow-up)
- **Started:** 2026-12-01T12:13:09Z
- **Completed:** 2026-12-01T13:10:55Z
- **Tasks:** 3 (+ 1 review follow-up commit)
- **Files modified:** 8

## Accomplishments

- Delivered the PLIST-03 core in `models.dart` + `player.dart`: sealed `MpvPlaylistEvent` with six immutable subclasses (value equality, `List.unmodifiable` snapshots), `playlistPlayingIndex` bound to `playlist-playing-pos` through `_bind` (dispose/QueueOverflow lifecycle included), broadcast `playlistEvents` powered by pure full-snapshot diffs (id-keyed with positional fallback for id-less entries, never throwing, never mutating a Dart-owned list), `StartFileEvent`/`EndFileEvent` correlation carrying `EndFileReason` (including the redirect backfill when `playlist-playing-pos` already reports idle), and `removeById` with the full safety chain (fresh live read → id->index → `playlist/<idx>/id` re-verify → command → post-removal live verify → `_reconcileFromLive()`; benign `MpvException` catches per checker advisory (a); baselines reset before state resets on `ShutdownEvent` per advisory (b)).
- Added `@visibleForTesting` seams `diffPlaylistSnapshotsForTesting` and `applyPlaylistMoveForTesting` and appended `playlistEvents`/`playlistPlayingIndex`/`removeById` to the api-freeze `Player` baseline (zero diff on existing signatures; two new seams registered).
- Built the test suites: 56 model unit tests (event value semantics + sealed-switch exhaustiveness, snapshot-diff cases including merged redirect and same-id metadata updates, all `playlist-move` paradox cases with `RangeError` bounds) and 25 real-libmpv integration tests (removeById basics + cross-instance id scoping + post-dispose `StateError`; the four mandated concurrency races; two-state semantics proving `playlist-current-pos` writes emit `CurrentChanged` only while `playlistPlayingIndex` stays; stop carrying `EndFileReason.stop`; m3u redirect `EntriesRemoved`+`EntriesAdded`; dispose closing both streams; live move cross-check matching the pure model; D-01 `open()` replace without sibling expansion).
- Completed PLIST-02/PLIST-05 documentation: dartdoc contracts for `open`/`openPlaylist`/`move`/`jump`/`shufflePlaylist`/`unshufflePlaylist`/loop trio/`removeById`/dual-state states, README `## Playlist` section, MIGRATING_FROM_MEDIA_KIT playlist rows + loop/shuffle three-concept map + paradox callouts, and CHANGELOG `## 0.1.8` listing every new public symbol.
- Verification across both libmpv environments:
  - `dart analyze --fatal-infos`: No issues found
  - Targeted suites (pinned `v0.1.6-pre` mpv 0.42.0): 82/82 passed (models + playlist + api_freeze)
  - Targeted suites (bare host mpv v0.41.0-689): 82/82 passed
  - `dart test test/playlist_test.dart` stability: 3/3 consecutive green runs on each environment (25/25 tests each)
  - Full `packages/mpv_kit` suite (pinned 0.42.0): 216 passed, 2 default-skipped (lifecycle RSS soak + format matrix), 0 failed; line coverage **94.1%** (1528/1624) ≥ 80% gate
  - Full suite (bare 0.41.0-689): 203 passed, 15 skipped (stock-DLL stream-bridge + 2 default), 0 failed

## Task Commits

Each task was committed atomically:

1. **Task 1: PLIST-03 核心实现 — MpvPlaylistEvent 密封层次 + playlistPlayingIndex / playlistEvents 全量快照 diff + removeById 安全删除 + 纯函数缝隙** - `af0c09f` (feat)
2. **Task 2: PLIST-03 + PLIST-02 全面测试套件 — 悖论 move 单测、四类真实 libmpv 竞态、双状态 playlistEvents 与 open() 语义验证** - `212f776` (test)
3. **Task 3: PLIST-02 + PLIST-05 语义文档、CHANGELOG 补全与全套件 + 80% 覆盖率终验收口** - `bb13cb5` (docs)
4. **Review follow-up (25-REVIEW.md: 0 BLOCKER / 2 WARNING / 3 INFO)** - `639bfa4` (docs)

## Files Created/Modified

- `packages/mpv_kit/lib/src/player/models.dart` - sealed `MpvPlaylistEvent` + 6 subclasses, `_listContentEquals` helper, `EndFileReason` import.
- `packages/mpv_kit/lib/src/player/player.dart` - `playlistPlayingIndex` state + binding, `_playlistEvents` controller + `playlistEvents` getter + dispose close, projection baselines, snapshot-diff listener chain, `StartFileEvent`/`EndFileEvent`/`ShutdownEvent` extensions, `removeById` + helpers, two `@visibleForTesting` seams, full playlist dartdoc.
- `packages/mpv_kit/test/api_freeze_test.dart` - baseline + 3 members, seams + 2.
- `packages/mpv_kit/test/models_test.dart` - three new unit groups (event semantics, snapshot diff, move paradox).
- `packages/mpv_kit/test/playlist_test.dart` - five new integration groups + `double`-seconds WAV helper + `_newIdlePlayerWithOptions`/`_subDir`/`_basenames` helpers.
- `packages/mpv_kit/README.md` - `## Playlist` section.
- `docs/MIGRATING_FROM_MEDIA_KIT.md` - playlist API rows, semantics callouts, loop/shuffle map.
- `packages/mpv_kit/CHANGELOG.md` - `## 0.1.8` entry.

## Decisions Made

- Absorbed plan-checker round-1 advisories: `removeById` snapshot/id reads catch non-`StateError` `MpvException` (only `propertyUnavailable`/`propertyNotFound` are suppressed by `tryGetProperty`) and route to benign reconcile `false`; `ShutdownEvent` resets the projection baselines before `s._reset()` so sync listeners never observe the reset as a change.
- `MpvPlaylistEntryUpdated` compares `filename`/`title`/`duration` only — `current`/`playing` flag flips are carried exclusively by the typed position events, avoiding double signaling; id-less entries cannot yield `Reordered` (positional keys are identical across snapshots) and instead honestly report per-position updates.
- `removeById` returns `true` only for its own verifiable removal; accepted-but-not-applied commands stop immediately (never loop), and the single bounded retry requires a fresh snapshot with the id still present.
- Test-design facts pinned by instrumentation: mpv may drain a `playlist` property notification before the `loadfile` command reply (tests must collect events via an early listener + poll, not `firstWhere` after the await), and m3u-redirect event tests must seed the entry un-loaded (`insertAt`) so the projection provably observes it before the redirect removes it.
- eof-advance race uses A=1.2s/B=2s (not the plan's uniform 0.4s) so the transition window survives CI scheduling jitter; `removeA` still fires inside the observed `playlist-playing-pos` transition, which is the race the plan targets.

## Deviations from Plan

None - plan executed exactly as written. (Parameter-level test adjustments above are recorded under Decisions; both checker advisories were absorbed as planned hardening.)

## Review Follow-Up (25-REVIEW.md — 0 BLOCKER / 2 WARNING / 3 INFO, commit `639bfa4`)

- **WR-01 (warning, fixed):** the absolute "never remove the wrong entry" guarantee was over-promised — mpv 0.42 has no id-taking remove, so the `playlist/<idx>/id` re-check compresses but cannot close the TOCTOU window (a redirect expansion or another client's `stop`+`open` landing in the single dispatch hop can remove whatever entry shifted into the resolved index). Wording softened in removeById dartdoc, README and CHANGELOG, keeping every other guarantee word (never throw, benign reconcile, bounded retry). Additionally implemented the review's optional id-set collateral detection in `_playlistRemoveIndex`: when any *non-target* known id vanishes in the same hop, the result downgrades to a benign `false`; `true` now means "target gone AND no other known entry disappeared in that hop". The plain-stop variant (playlist emptied, command errors) remains covered by the existing MpvException benign path; the detection branch itself is not deterministically forceable in a test (the interleave sits inside one dispatch hop) — covered by wording, as the review itself prescribed for that variant.
- **WR-02 (warning, fixed):** `MpvPlaylistCurrentChanged.playlistEntryId` / `MpvPlaylistPlayingChanged.playlistEntryId` dartdoc now documents best-effort semantics: resolution against the most recently observed snapshot (can briefly reflect the entry that previously held the index under redirect shifts / coalesced notifications), the PlayingChanged fallback to the `start-file` id, and the redirect backfill's `index == -1` + non-null replaced-entry id form. README two-state paragraph carries the same caveat. The stronger guarantee (nulling when the fresh snapshot lacks the index, dropping the start-file correlation) was explicitly rejected per the review's trade-off note; full id-semantics re-freeze belongs to Phase 28.
- **IN-01 (info, absorbed):** `diffPlaylistSnapshotsForTesting` dartdoc now states it is the production diff engine for `playlistEvents` exposed verbatim for testing (renaming rejected — would drift the api-freeze baseline).
- **IN-02 (info, absorbed):** the cross-instance foreign-id test premise is now an unconditional explicit assertion (mpv per-core monotonic ids) instead of a silently-skippable conditional; the foreign-id assertions always execute.
- **IN-03 (info, absorbed):** the live `playlist-move` cross-check now includes `move(0, 4)` (`to == length`, mpv's NULL-target append-to-end branch) alongside the unit-level coverage.

Post-fix gates: `dart analyze --fatal-infos` clean; pinned mpv 0.42.0 targeted suites 82/82; full suite 216 passed / 2 default-skipped / 0 failed; line coverage 94.0% (>= 80%).

## Issues Encountered

- `playlist` property notifications can be coalesced over intermediate states by mpv (e.g. an m3u redirect replacing the entry before the projection ever observes it) and can be drained before the submitting command's reply. Both are projection-honest behaviours of the "mpv is the only authority" design; tests were shaped to seed observable pre-states and poll for events rather than race them. Verified with temporary instrumentation, removed before commit.
- `playlist-playing-pos` on a fresh idle player never leaves -1, so a `firstWhere(PlayingChanged)` registered at construction would time out; the end-reason test subscribes after the file is loaded (start-file/`stop()` transitions are then deterministic).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Phase 25 is fully closed: PLIST-01..05 delivered, API-freeze baseline includes all six plan-01/02 Player additions with zero drift, and the 94.1% line coverage keeps headroom over the 80% gate for Phase 26 (Anime4K) work on the same package.
- `removeById`/`playlistEvents` are release-ready for Phase 28's legal/release closeout; entry ids remain instance-scoped and documented as such (no persistence path added).

## Self-Check: PASSED

- Verified files exist: `packages/mpv_kit/lib/src/player/models.dart`, `packages/mpv_kit/lib/src/player/player.dart`, `packages/mpv_kit/test/api_freeze_test.dart`, `packages/mpv_kit/test/models_test.dart`, `packages/mpv_kit/test/playlist_test.dart`, `packages/mpv_kit/README.md`, `docs/MIGRATING_FROM_MEDIA_KIT.md`, `packages/mpv_kit/CHANGELOG.md`.
- Verified commits are ancestors of HEAD: `af0c09f`, `212f776`, `bb13cb5`, `639bfa4`.

---
*Phase: 25-plist*
*Completed: 2026-12-01*
