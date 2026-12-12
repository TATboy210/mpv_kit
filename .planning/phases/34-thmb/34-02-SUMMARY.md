---
phase: 34-thmb
plan: "02"
subsystem: mpv_kit/player-api
tags: [thmb-10, screenshot, public-api, additive-only, api-freeze]
requires:
  - "native/mpv/player/command.c screenshot-raw format OPT_CHOICE table (:7893-7897) — vocabulary ground truth"
provides:
  - "MpvScreenshotFormat enum (bgr0/bgra/rgba/rgba64 + exhaustive wireName lookup) exported via mpv_kit.dart barrel"
  - "Player.screenshot({bool includeSubtitles = false, MpvScreenshotFormat format = MpvScreenshotFormat.bgr0}) — additive optional named param"
  - "MpvScreenshot.format doc: four-format vocabulary + bgr0 padding-byte warning (THMB-10 doc-correction body)"
affects:
  - "34-04 thumbnail engine does NOT consume this enum (engine always passes the explicit rgba string; red line independent)"
tech-stack:
  added: []
  patterns:
    - "exhaustive switch getter (no default) so a new enum value without a wire mapping is a compile-time error"
key-files:
  created: []
  modified:
    - packages/mpv_kit/lib/src/player/models.dart
    - packages/mpv_kit/lib/src/player/player.dart
    - packages/mpv_kit/test/player_test.dart
decisions:
  - "wireName as exhaustive switch getter (not constructor field) per plan letter: new-value-without-mapping is a compile error, never a free-form string into the command surface"
  - "format sent explicitly even at the default (bgr0 == mpv server default 0): fully specified request, zero behavior drift"
  - "MpvScreenshotFormat deliberately NOT registered into api_freeze _baseline (33-PATTERNS Pitfall 8 red line: registering a new type would expand the frozen surface)"
  - "bgr0 padding-byte warning placed on MpvScreenshot.format (the doc consumers actually read); enum value docs reference it"
metrics:
  duration: ~35 min
  completed: 2026-12-12
status: complete
actuals:
  tokens: 1700   # chars/4 over the realized diff of the plan's three product files (6571 chars, +107/-3)
  tasks: 2
  commits: 2     # 34-02's own commits; rev-list over the shared branch counts 3 (34-01's dd6b198 interleaved, see notes)
commits: 2
plan_head_before: 4970fc5fa15f10fac66637a85480cd34e1c865ff
plan_head_after: ee7021d95429e2856ef09f55cf4562954d370a48
---

# Phase 34 Plan 02: THMB-10 screenshot format param + bgr0 doc fix Summary

**One-liner:** `Player.screenshot()` gains an additive optional `format` param backed by the `MpvScreenshotFormat` enum (command.c vocabulary verbatim, exhaustive wireName lookup), plus the THMB-10 documentation fix: `MpvScreenshot.format` now lists all four formats and warns that `bgr0`'s fourth byte is undefined padding, not pre-multiplied BGRA.

## What Was Built

- **models.dart:** `enum MpvScreenshotFormat { bgr0, bgra, rgba, rgba64 }` placed adjacent to `MpvScreenshot`; vocabulary and order verbatim from `native/mpv/player/command.c:7893-7897` (format OPT_CHOICE, default 0=bgr0). Per-value docs carry the byte layout; `String get wireName` is an exhaustive switch with **no default fallback** — a future enum value without a mapping is a compile-time error, never a free-form string into the command face. `MpvScreenshot.format` doc rewritten: all four formats listed + the warning that `bgr0`'s fourth byte is an undefined padding byte, NOT an alpha channel, and must not be treated as pre-multiplied BGRA (THMB-10's documentation-correction body, per 34-RESEARCH §1.1 table note).
- **player.dart:** `screenshot` signature extended additively: `({bool includeSubtitles = false, MpvScreenshotFormat format = MpvScreenshotFormat.bgr0})`. The command argument list is now `['screenshot-raw', flagsString, format.wireName]` — format is screenshot-raw's second command parameter (after flags) per the command.c argument table. The flags ternary (subtitles/video priority) is untouched; `screenshotToFile` and the Player default options pack (:111-124) are byte-identical to before.
- **player_test.dart:** new `group('screenshot format (THMB-10)')` adjacent to the existing screenshot test: rgba round-trip (`shot.format == 'rgba'`), four-enum round-trip loop (returned format string matches `format.wireName` for every value; buffer is exactly `stride * height` bytes), rgba64 sample-width doubling (`stride >= width * 8` — held against the real v0.42.0 bundle first try, no guess-adjustment needed), and the default-behavior pin (no-arg call still `bgr0`; `includeSubtitles: true` unaffected).

## TDD Record

- **RED:** new group written first; compile error (`MpvScreenshotFormat` undefined, no `format` named param), exit 1. Log at `.planning/tmp/p34-02-red.log` (local, deliberately not committed — 31/32/33 precedent).
- **GREEN:** enum + param + doc fix, all 5 screenshot tests green in one pass.

## Verification Gate Results

| Gate | Result |
|------|--------|
| `dart test test/player_test.dart --plain-name "screenshot"` | PASS — 5/5 (1 existing + 4 new) |
| `grep -c "MpvScreenshotFormat" lib/src/player/models.dart` → `[2-9]` | PASS — 6 |
| `grep -c "MpvScreenshotFormat" lib/src/player/player.dart` → `[1-9]` | PASS — 2 |
| `grep -c "bgra" lib/src/player/models.dart` → `[1-9]` | PASS — 3 |
| `dart analyze --fatal-infos` (both tasks) | PASS — No issues found |
| `dart test test/api_freeze_test.dart` | PASS — All tests passed |
| `git diff --stat -- test/api_freeze_test.dart \| wc -l` → `0` | PASS — file byte-identical, untouched |
| `dart test` (full suite) | **PARTIAL** — see Deviations #1/#2; suite minus two non-owned files: PASS `+248 ~17, All tests passed!` |
| Product surface zero-diff beyond Task 1's two files | PASS |

## api_freeze Zero-Drift Proof (Task 2 deliverable)

The zero-diff argument holds and is now recorded:

- `publicMembers(Type)` reflects only class declarations (non-constructor members) of `Mpv` and `Player`. An **optional named parameter** changes `screenshot`'s signature without adding a declaration — the reflected member-name set is identical → `_baseline` matches unchanged.
- `MpvScreenshotFormat` is a new **top-level enum** in models.dart — not a member of `Mpv`/`Player`, so it is structurally invisible to the reflection. Per the 33-PATTERNS Pitfall 8 red line it is deliberately **not** added to `_baseline` (registering a new type would expand the frozen surface to that type). `_seams` and the Phase-32 extension-seams constant are byte-identical.
- Evidence: `dart test test/api_freeze_test.dart` green on first run after Task 1; `git diff --stat -- test/api_freeze_test.dart` = 0 lines; `git diff --stat HEAD -- packages/mpv_kit/` shows only the runtime-noise `.claude/state` file, zero product drift.

## Deviations from Plan

### 1. [Scope-boundary, pre-existing] Full-suite tail gate blocked by a pre-existing dispose-probe failure

- **Found during:** Task 2 full-suite regression gate
- **Issue:** `dart test` fails in `test/dispose_probe_test.dart` ("ten-segment subprocess probe"): measured-cells contract needs >= 12 C5-PROBE rows, machine collects 10-11 because five probe cells crash natively (P-prologue:bridged-blocked, P-shutdown:blocked-readers, P-shutdown:idle-bridge, H-join:stuck-source Dart exit 1; I-helper:idle/busy exit `-1073740791` / 0xC0000409 STATUS_STACK_BUFFER_OVERRUN).
- **Proof it is not 34-02:** the identical test at the **pristine plan head `4970fc5`** in a throwaway worktree (`.planning/tmp/p34-02-basewt`, removed after) fails the same way (11 rows, 5 C5-FINDING rows, same crash cells). 34-02's diff (enum + optional param + docs) is not in any executed cell path. This is a worsening recurrence of the known WINDOWS ledger #6/#8 F3 family (32-01 era collected 14/16 rows on this same machine).
- **Disposition:** out of scope per file-set discipline (32-01 harness; 34-02 owns only models.dart / player.dart / player_test.dart). Not fixed, not skipped, file untouched. Recorded in `.planning/phases/34-thmb/deferred-items.md` (committed `ee7021d`) and WINDOWS.md ledger entry **#16** (kind: unrun-verify, open).
- **Suite state:** `dart test` over all suite files except `dispose_probe_test.dart` and 34-01's in-flight `thumbnail_spike_test.dart` is green: `+248 ~17: All tests passed!` (17 skips = lifecycle soak tags, skip-by-default as designed).

### 2. [Parallel-wave, informational] 34-01's file appeared mid-gate-run

- **Found during:** Task 2 full-suite run
- **Issue:** `test/thumbnail_spike_test.dart` (34-01's file, committed by their Task 1 `dd6b198` while 34-02 was executing) failed to load mid-iteration — expected TDD churn of the parallel executor.
- **Disposition:** excluded from 34-02's suite run (never touched, per file-set discipline). This is wave-interleaving reality on a shared branch, not a defect.

### 3. [Process] STATE.md / ROADMAP.md not executor-updated

- `gsd_run` SDK handlers are unavailable in this environment, and `.planning/state.json` (the wave's shared flow state) was already dirty at spawn — it and STATE.md/ROADMAP.md are the orchestrator's post-wave reconciliation surface in this parallel design. The mandated deliverable (`34-02-SUMMARY.md`, this file) is complete; position/metric bookkeeping routes to the orchestrator.

### Red state

Recorded per plan (`红态只记录进 SUMMARY、不单独提交`): RED log at `.planning/tmp/p34-02-red.log`, never committed.

## Auth Gates

None.

## Known Stubs

None — every path is fully wired (enum → wireName → command argv → real libmpv round-trip verified).

## Threat Flags

None new. The plan's trust-boundary mitigation is implemented as designed: caller input is constrained to the four-word `wireName` lookup — no free-form string reaches the screenshot-raw command face. Zero new network endpoints, auth paths, or file-access surface.

## Notes

- Shared-branch interleaving: `git rev-list --count 4970fc5..ee7021d` = 3 because 34-01's `dd6b198` (their Task 1) landed between my two commits. 34-02's own commits are exactly `6e9205d` (Task 1) and `ee7021d` (Task 2 docs).
- `plan_head_after` anchors my last plan-owned commit `ee7021d`; the final docs commit (this SUMMARY + WINDOWS.md) follows it.
- Protected surface audit: `core/` zero-diff (no commit touches it); api_freeze `_baseline`/`_seams` untouched (run-never-edit honored); goldens untouched (run-only).

## Self-Check: PASSED

- models.dart enum + doc fix: FOUND (committed `6e9205d`)
- player.dart optional param: FOUND (committed `6e9205d`)
- player_test.dart new group: FOUND (committed `6e9205d`); tests green against real libmpv
- deferred-items.md: FOUND (committed `ee7021d`)
- `6e9205d` ancestor of HEAD: yes; `ee7021d` ancestor of HEAD: yes
