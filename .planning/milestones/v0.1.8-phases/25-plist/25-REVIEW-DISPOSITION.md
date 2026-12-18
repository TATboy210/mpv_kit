# Phase 25 Review Dispositions

Source: `25-REVIEW.md` (0 BLOCKER / 2 WARNING / 3 INFO, 2026-12-01) — all 5 resolved in follow-up commit `639bfa4` (docs honesty + id-set collateral detection, +117/−31, 5 files).

| # | Severity | Finding | Disposition | Notes |
|---|----------|---------|-------------|-------|
| WR-01 | WARNING | `removeById` docs over-promise "never remove the wrong entry" (TOCTOU dispatch-hop window unprovable) | **fixed** `639bfa4` | Wording softened to honest guarantees across dartdoc/README/CHANGELOG; PLUS the reviewer's optional id-set collateral detection implemented (`_playlistRemoveIndex` + `_livePlaylistIds` — collateral removal degrades to benign false; `true` now means target gone AND no other known id vanished). Non-deterministic forced-insert variant covered by the wording per the review's own prescription. |
| WR-02 | WARNING | `playlistEntryId` documented as exact "id of the entry at [index]" but resolution is best-effort vs lagging snapshot; redirect backfill emits index −1 with non-null id | **fixed** `639bfa4` | dartdoc states best-effort semantics + redirect-backfill form; README dual-state paragraph carries the same caveat. Stronger alternative (null on missing fresh index) rejected per review — loses start-file association. Full id-semantics re-freeze = Phase 28. |
| IN-01 | INFO | Production diff engine named `diffPlaylistSnapshotsForTesting` / `@visibleForTesting` | **fixed** `639bfa4` | dartdoc states it is the production diff engine for playlistEvents, exposed as-is for tests (rename would churn api-freeze baseline). |
| IN-02 | INFO | playlist_test.dart:432 conditional `if` silently skips foreign-id assertion on count collision | **fixed** `639bfa4` | Now an unconditional explicit assertion with mpv per-core monotonic id rationale (playlist.c:86). |
| IN-03 | INFO | Live move cross-check omits `move(0, length)` end-move branch | **fixed** `639bfa4` | `move(0, 4)` to==length NULL-target append-to-end branch added. |

Post-fix gates: `dart analyze --fatal-infos` clean; pinned 0.42.0 suite 82/82 target / 216 passed full / 0 failed; line coverage 94.0% (≥80%).
