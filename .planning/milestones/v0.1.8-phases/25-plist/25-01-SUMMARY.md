---
phase: 25-plist
plan: 01
subsystem: api
tags: [dart, libmpv, playlist, player, models, api-freeze]

requires:
  - phase: 24-lcyc
    provides: Verified mpv 0.42.0 (client API 2.6) baseline and pinned real libmpv hook bundle
provides:
  - Player.insertAt, Player.insertNext, Player.insertPrevious, and Player.appendPlay using mpv 0.42 non-deprecated +play loadfile flags
  - Extended MpvPlaylistEntry with isCurrent, playing, honestly-null duration, value equality, and hostile-input safe parsing
  - Real-libmpv PLIST-01/PLIST-04 test suite (packages/mpv_kit/test/playlist_test.dart) and expanded models_test.dart coverage
  - Incremental API-freeze baseline update (4 Player methods appended; zero diff on existing signatures)
affects: [25-02, phase-28-legal-release]

actuals:
  tokens: 8293
  tasks: 2
  commits: 3
plan_head_before: 04392c9e98d75db87a384775d9bdd094030ae5dc
plan_head_after: 1b4a6899d422cde30eec6a61cbaf73bb7d4085f9

tech-stack:
  added: []
  patterns:
    - "Non-deprecated mpv 0.42 combined loadfile flags (insert-at+play, insert-next+play, append+play) and live playlist-current-pos clamping for insertPrevious"
    - "Honest-empty, never-throwing mpv_node parsing with int64 and (v * 1e6) overflow guards in _int, _finiteDuration, and _nonNegativeDuration"

key-files:
  created:
    - packages/mpv_kit/test/playlist_test.dart
  modified:
    - packages/mpv_kit/lib/src/player/player.dart
    - packages/mpv_kit/lib/src/player/models.dart
    - packages/mpv_kit/test/models_test.dart
    - packages/mpv_kit/test/api_freeze_test.dart

key-decisions:
  - "Kept insertPrevious synchronous up to returning the async command Future so disposed-player calls throw StateError consistently with insertAt/insertNext/appendPlay/add"
  - "Bounded _int, _finiteDuration, and _nonNegativeDuration against both non-finite doubles and signed int64/(v*1e6) overflow (absorbing plan-checker round-1 advisory)"

patterns-established:
  - "PLIST-01 command forms: structured mpv_command_node arrays with hardcoded 0.42 combined flags only (zero deprecated hyphenated flags)"
  - "PLIST-04 honest-empty model parsing: MpvPlaylistEntry.duration stays null on live libmpv 0.42 snapshots even when Player.duration > 0"

requirements-completed:
  - PLIST-01
  - PLIST-04

coverage:
  - id: D1
    description: "Player.insertAt, insertNext, insertPrevious, and appendPlay using mpv 0.42 non-deprecated +play flags without interrupting active playback"
    requirement: PLIST-01
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-01 insert and appendPlay (real libmpv)"
        status: pass
      - kind: unit
        ref: "packages/mpv_kit/test/api_freeze_test.dart#public API is frozen to the baseline plus the documented seams"
        status: pass
    human_judgment: false
  - id: D2
    description: "MpvPlaylistEntry extended with isCurrent, playing, honestly-null duration, value equality, and hostile-node safety"
    requirement: PLIST-04
    verification:
      - kind: unit
        ref: "packages/mpv_kit/test/models_test.dart#MpvPlaylistEntry"
        status: pass
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-04 MpvPlaylistEntry metadata (real libmpv)"
        status: pass
    human_judgment: false

duration: 43min
completed: 2026-12-01
status: complete
---

# Phase 25 Plan 01: Playlist Insert Methods & MpvPlaylistEntry Metadata Summary

**Non-interrupting `Player.insertAt`/`insertNext`/`insertPrevious`/`appendPlay` using mpv 0.42 combined `+play` flags and extended `MpvPlaylistEntry` (`isCurrent`, `playing`, honestly-null `duration`, value equality) verified on real libmpv 0.42.0**

## Performance

- **Duration:** 43 min
- **Started:** 2026-12-01T11:26:16Z
- **Completed:** 2026-12-01T12:09:27Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Added `Player.insertAt`, `Player.insertNext`, `Player.insertPrevious`, and `Player.appendPlay` in `packages/mpv_kit/lib/src/player/player.dart` using structured `mpv.commandAsync(['loadfile', ...]).result` calls and mpv 0.42 combined `+play` flags (`insert-at+play`, `insert-next+play`, `append+play`), with live `playlist-current-pos` clamping to `0` for `insertPrevious`.
- Created real-libmpv test suite `packages/mpv_kit/test/playlist_test.dart` (10 integration tests, 0 skipped) proving idle no-auto-play, negative/out-of-bounds append semantics, zero `StartFileEvent`/`EndFileEvent` interruption during active playback, per-method `+play` start semantics, `appendPlay` on empty/non-empty idle and active players, post-dispose `StateError`, and live `MpvPlaylistEntry` fields via M3U `#EXTINF` metadata.
- Extended `MpvPlaylistEntry` in `packages/mpv_kit/lib/src/player/models.dart` with `isCurrent`, `playing`, honestly-null `duration`, `==`, `hashCode`, and `toString()`, plus int64 and `(v * 1e6)` overflow guards in `_int`, `_finiteDuration`, and `_nonNegativeDuration`.
- Updated `packages/mpv_kit/test/api_freeze_test.dart` by appending only the 4 new `Player` methods (`appendPlay`, `insertAt`, `insertNext`, `insertPrevious`) with zero diff on existing signatures.
- Verification results across both libmpv environments:
  - `dart analyze --fatal-infos`: No issues found
  - `dart test test/playlist_test.dart test/api_freeze_test.dart` (bare env, host `mpv v0.41.0-689-g9e06c3248`): 11/11 passed across 5 consecutive runs (0 skipped)
  - `dart test test/models_test.dart test/playlist_test.dart test/api_freeze_test.dart` (pinned `v0.1.6-pre`, `mpv v0.42.0`): 49/49 passed across 3 consecutive runs (0 skipped)
  - Full `packages/mpv_kit` `dart test` (pinned `v0.1.6-pre`, `mpv v0.42.0`): 183 passed, 2 default-skipped (lifecycle RSS soak and format matrix), 0 failed
  - Full `packages/mpv_kit` `dart test` (bare env, host `mpv v0.41.0-689-g9e06c3248`): 170 passed, 15 skipped (patch-0006 stream-bridge tests skip on unpatched stock DLL + 2 default-skipped), 0 failed

## Task Commits

Each task was committed atomically:

1. **Task 1: 端到端 Tracer — PLIST-01 边看边加片四方法 + 真实 libmpv 逐方法 +play 语义验证** - `276256b` (feat)
2. **Task 2: PLIST-04 条目信息补齐 — MpvPlaylistEntry 扩展 isCurrent / playing / duration 与诚实为空解析 + 值相等单测** - `bb571d4` (feat)
3. **Spot-check fix: eliminate mpv startup IdleEvent race and seed playlist title via M3U** - `1b4a689` (fix)

## Files Created/Modified

- `packages/mpv_kit/lib/src/player/player.dart` - Added `insertAt`, `insertNext`, `insertPrevious`, and `appendPlay` with full dartdoc (async accept semantics, edge-index contract, non-deprecated 0.42 flags).
- `packages/mpv_kit/lib/src/player/models.dart` - Extended `MpvPlaylistEntry` with `isCurrent`, `playing`, `duration`, `==`, `hashCode`, `toString()`, lenient `fromNode`, and overflow-safe `_int`/`_finiteDuration`/`_nonNegativeDuration`.
- `packages/mpv_kit/test/playlist_test.dart` - New real-libmpv headless integration suite covering PLIST-01 and PLIST-04.
- `packages/mpv_kit/test/models_test.dart` - Expanded `MpvPlaylistEntry` unit tests (full fields, honest-empty, hostile types/numbers including `NaN`/`Inf`/`1e305`/`-5.0`, value equality).
- `packages/mpv_kit/test/api_freeze_test.dart` - Appended `appendPlay`, `insertAt`, `insertNext`, and `insertPrevious` to `_baseline[Player]`.

## Decisions Made

- Kept `insertPrevious` synchronous until returning `mpv.commandAsync(...).result`, matching `insertAt`/`insertNext`/`appendPlay`/`add` so calling any of them on a disposed `Player` synchronously throws `StateError`.
- Added signed int64 double-bound checks (`_minInt64Double` / `_maxInt64Double`) and post-multiply finiteness checks (`(v * 1e6).isFinite`) in `_int`, `_finiteDuration`, and `_nonNegativeDuration` to absorb plan-checker round-1 advisory (a) so values such as `1e305` return `null` instead of throwing.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Guarded `_int`, `_finiteDuration`, and `_nonNegativeDuration` against non-finite doubles and `(v * 1e6)` / int64 overflow**
- **Found during:** Task 2 (`MpvPlaylistEntry.fromNode` numeric helper hardening, absorbing plan-checker round-1 advisory)
- **Issue:** Existing `_int` called `d.round()` without checking `d.isFinite`, and `(v * 1e6).round()` overflows to `double.infinity` and throws `UnsupportedError` for large finite doubles such as `1e305`.
- **Fix:** Added finiteness and signed 64-bit integer double bounds (`_minInt64Double` / `_maxInt64Double`) plus post-multiply `us.isFinite` checks to `_int`, `_finiteDuration`, and `_nonNegativeDuration`, and added regression assertions in `models_test.dart`.
- **Files modified:** `packages/mpv_kit/lib/src/player/models.dart`, `packages/mpv_kit/test/models_test.dart`
- **Verification:** `dart test test/models_test.dart` passed with `1e305`, `1e20`, `NaN`, `±Infinity`, and negative duration inputs returning `null` without throwing.
- **Committed in:** `bb571d4` (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 missing critical numeric guard per plan-checker advisory)
**Impact on plan:** Directly hardens T-25-02 DoS mitigation without scope creep.

## Issues Encountered

Spot-check re-run without `MPV_KIT_LIBMPV_PATH` (resolving host `C:\libmpv-dev\mpv\libmpv-2.dll`, `mpv v0.41.0-689-g9e06c3248`, API 2.5) caught two real test bugs in `packages/mpv_kit/test/playlist_test.dart`:

1. **Startup `IdleEvent` race (`appendPlay starts the appended file on a non-empty idle playlist`)**: `Player.idle` initializes to `true` before mpv's core thread finishes `mp_clients_all_initialized` + `prepare_playlist` (`native/mpv/player/loadfile.c:2285-2295`), making `await _until(player.idle, (v) => v)` a no-op on a fresh `Player`. On script-enabled builds (`0.41.0-689`), `insertAt(0, wavA)` raced ahead of `prepare_playlist`, which then set `mpctx->playlist->current = wavA` while staying idle; subsequent `appendPlay(wavB)` hit mpv's `action.play && !mpctx->playlist->current` check (`command.c:6571`) and did not start playback. Product `appendPlay` (`loadfile <url> append+play`) is conformant; fixed test setup with `_newIdlePlayer()` awaiting the initial `IdleEvent`.
2. **`playlist/0/title` write support (`PLIST-04` test)**: `set_property('playlist/0/title', ...)` is implemented in mpv 0.42.0 (`command.c:3739-3755`) but returns `propertyUnavailable` on older `0.41.0-689`. Replaced `setProperty` seeding with loading a temporary `.m3u` playlist containing `#EXTINF:-1,Track Alpha` via `loadlist`, keeping every assertion intact (`title == 'Track Alpha'`, `isCurrent`, `playing`, `duration == null` while `Player.duration > 0`) across both 0.41 and 0.42.

Both fixes were committed in `1b4a689` and stress-verified (5/5 bare host runs + 3/3 pinned 0.42.0 runs + full suite on both DLLs).

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Wave 2 (`25-02-PLAN.md`) can now build `removeById`, `playlistPlayingIndex`, and `playlistEvents` full-snapshot diff directly on `MpvPlaylistEntry` value equality (`==`/`hashCode`) and `playing`/`isCurrent` fields, extending `packages/mpv_kit/test/playlist_test.dart` and `packages/mpv_kit/test/api_freeze_test.dart`.
- Zero regressions across the full `packages/mpv_kit` test suite (`183 passed, 2 default-skipped, 0 failed` on pinned `mpv 0.42.0`; `170 passed, 15 skipped, 0 failed` on bare host `mpv 0.41.0-689`).

## Self-Check: PASSED

- Verified files exist: `packages/mpv_kit/lib/src/player/player.dart`, `packages/mpv_kit/lib/src/player/models.dart`, `packages/mpv_kit/test/playlist_test.dart`, `packages/mpv_kit/test/models_test.dart`, `packages/mpv_kit/test/api_freeze_test.dart`.
- Verified commits are ancestors of `HEAD`: `276256b`, `bb571d4`, `1b4a689`.

---
*Phase: 25-plist*
*Completed: 2026-12-01*
