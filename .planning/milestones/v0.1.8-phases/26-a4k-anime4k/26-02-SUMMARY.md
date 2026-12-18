---
phase: 26-a4k-anime4k
plan: 02
subsystem: player
tags: [anime4k, glsl-shaders, mpv-node-array, pure-dart, api-freeze, headless-test]

# Dependency graph
requires:
  - phase: 26-a4k-anime4k
    plan: 01
    provides: Upstream-verified 14-file Anime4K v4.0.1 covering set and exact 12-chain table
provides:
  - Pure-Dart Anime4K typed API in mpv_kit (Anime4kMode, Anime4kVariant, Anime4kChain, Anime4kGate, Anime4kGateDecision)
  - Atomic node-array glsl-shaders setters on Player (setAnime4kChain, clearAnime4kChain)
  - Headless vo=null libmpv read-back test suite proving write, atomic replace, clear, and post-dispose StateError
  - Updated api_freeze_test _baseline[Player] and mpv_kit CHANGELOG.md 0.1.8 entry
affects: [26-03, 26-04, 26-05]

actuals:
  tokens: 5664
  tasks: 2
  commits: 2
plan_head_before: 88be08eb3b463049401c93f2651ae6de5a646f0e
plan_head_after: 2d50c68fe3705ca0d9453f72a75bbefa95ef09f4

tech-stack:
  added: []
  patterns:
    - Separator-free `mpv.setProperty('glsl-shaders', List<String>)` MPV_FORMAT_NODE array write and empty-list clear
    - Pure-Dart renderer gate (`Anime4kGate.resolve`) rejecting software and unknown renderers without guessing (STAB-04)

key-files:
  created:
    - packages/mpv_kit/lib/src/player/anime4k.dart
    - packages/mpv_kit/test/anime4k_chain_test.dart
    - packages/mpv_kit/test/anime4k_api_test.dart
  modified:
    - packages/mpv_kit/lib/mpv_kit.dart
    - packages/mpv_kit/lib/src/player/player.dart
    - packages/mpv_kit/test/api_freeze_test.dart
    - packages/mpv_kit/CHANGELOG.md

key-decisions:
  - "Encoded all 12 chains from 26-01-SUMMARY.md's upstream GLSL_Instructions.md @ v4.0.1 verification (AutoDownscalePre_x2/x4 precede 2nd Restore in A+A/B+B/C+A; C+A is 6 files using Restore_CNN_M for HQ and Restore_CNN_S for Fast)"
  - "Fixed tier terminology in dartdoc: fast = upstream low-end preset (manual default, D-02), hq = high-end preset; S/M/L/VL/UL is upstream cost-model vocabulary"
  - "Verified vo=null headless probe accepts MPV_FORMAT_NODE array writes to glsl-shaders and returns exact List<Object?> read-back"

patterns-established:
  - "Whole-chain atomic replacement via MPV_FORMAT_NODE array eliminates separator-splitting bugs and partial-chain windows under concurrent calls"

requirements-completed: [A4K-02]

duration: 17min
completed: 2026-12-01
status: complete
---

# Phase 26 Plan 02: Typed Anime4K API, 12-Row Const Chain Table, and Headless Read-Back Summary

**Implemented pure-Dart Anime4K enums, the upstream-verified 12-row const chain table, pure renderer gate (`Anime4kGate.resolve`), and atomic `MPV_FORMAT_NODE` array setters on `Player` (`setAnime4kChain` / `clearAnime4kChain`), verified with headless `vo=null` libmpv read-back tests and `api_freeze_test`**

## Performance

- **Duration:** 17 min
- **Started:** 2026-12-01T16:01:10Z
- **Completed:** 2026-12-01T16:18:14Z
- **Tasks:** 2
- **Files modified:** 7 (3 created, 4 modified)

## Accomplishments

- Created `packages/mpv_kit/lib/src/player/anime4k.dart` (pure Dart, zero Flutter/IO deps) containing `Anime4kMode`, `Anime4kVariant`, `Anime4kChain` (12 upstream-verified v4.0.1 chains + `validateNoRepeat`), and `Anime4kGate` / `Anime4kGateDecision`, and exported it from `packages/mpv_kit/lib/mpv_kit.dart`.
- Verified all 12 chains via table-driven unit tests in `packages/mpv_kit/test/anime4k_chain_test.dart` (8/8 passing): exact 14-file union, zero duplicates per chain, exact lengths (A/B=6, C=5, A+A/B+B=7, C+A=6), verbatim Mode A Fast template, corrected secondary-mode `AutoDownscalePre` ordering, and `Anime4kGate.resolve` coverage (GPU allow, software enum/token reject, empty/unknown no-guess reject).
- Added `Player.setAnime4kChain(List<String>)` and `Player.clearAnime4kChain()` to `packages/mpv_kit/lib/src/player/player.dart` using separator-free `MPV_FORMAT_NODE` array writes to `glsl-shaders`, appended both to `_baseline[Player]` in `packages/mpv_kit/test/api_freeze_test.dart`, and added the `## 0.1.8` entry to `packages/mpv_kit/CHANGELOG.md`.
- Verified `vo=null` headless probe and semantics in `packages/mpv_kit/test/anime4k_api_test.dart` (4/4 passing): node-array write/read-back, atomic chain replacement without residue, empty read-back after clear, and `StateError` after `dispose()`.
- Confirmed full `packages/mpv_kit` test suite passes with zero regressions (215 passed, 15 skipped, 0 failed) and all four negative grep gates return 0 matches.

## Task Commits

Each task was committed atomically:

1. **Task 1: anime4k.dart — enums + 12-row const chain table + typed gate function** - `c4eb087` (feat)
2. **Task 2: Player setter group (node-array write/clear) + freeze append + headless read-back** - `2d50c68` (feat)

## Files Created/Modified

- `packages/mpv_kit/lib/src/player/anime4k.dart` - Pure-Dart `Anime4kMode`, `Anime4kVariant`, `Anime4kChain` (12-row const table), `Anime4kGateDecision`, and `Anime4kGate.resolve`.
- `packages/mpv_kit/lib/mpv_kit.dart` - Exported `src/player/anime4k.dart`.
- `packages/mpv_kit/lib/src/player/player.dart` - Added `setAnime4kChain` and `clearAnime4kChain` node-array setters.
- `packages/mpv_kit/test/anime4k_chain_test.dart` - Table-driven 12-chain and `Anime4kGate` unit tests (8 tests).
- `packages/mpv_kit/test/anime4k_api_test.dart` - Headless `vo=null` libmpv probe, atomic replace, clear, and post-dispose `StateError` tests (4 tests).
- `packages/mpv_kit/test/api_freeze_test.dart` - Appended `clearAnime4kChain` and `setAnime4kChain` to `_baseline[Player]`.
- `packages/mpv_kit/CHANGELOG.md` - Added Anime4K typed API bullets under `## 0.1.8`.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Initial run of `anime4k_api_test.dart` failed the post-dispose `StateError` check because `player.dispose()` is asynchronous and was not awaited; adding `await player.dispose()` resolved it immediately.

## Next Phase Readiness

- Plan 26-03 (`mpv_kit_video` facade, auto-tier, and barrel export) can directly consume `Anime4kMode`, `Anime4kVariant`, `Anime4kChain.forMode`, `Anime4kGate.resolve`, `Player.setAnime4kChain`, and `Player.clearAnime4kChain`.

---
*Phase: 26-a4k-anime4k*
*Completed: 2026-12-01*

## Self-Check: PASSED
