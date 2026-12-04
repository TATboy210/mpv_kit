---
phase: 27-resz
plan: 02
subsystem: experiment-design-archive
tags: [resz, resz-03, resz-f1, a-b-ladder, real-switch, resize-lab, resize-front, desk-research]

# Dependency graph
requires:
  - phase: 24-lcyc
    provides: "Rebased official v0.42.0 baseline and frozen RenderBackend lifecycle contract"
  - phase: 27-resz
    provides: "27-01 RESZ-02 verified provenance facts (fd9265a905 = v0.41.0+1113, Sigstore SLSA v1 attestation to zhongfly/mpv-winbuild @ 139f1eed320e Daily Build 37927355727, LLVM/Clang 23.1.1, zero mpv patches)"
provides:
  - "RESZ-03 archived A/B frame-time ladder experiment design specification (.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md, §1-§8) ready for future RESZ-F1 execution"
  - "Six-leg one-variable-at-a-time control matrix (Leg A / A' / A-d3d11 / B / C / D) with explicit RE-1 rebuild-and-byte-diff prohibition"
  - "S1/S2 scenario split (BoxFit.contain fixed-window vs window-adaptive/live-resize), Anime4K=OFF hard invariant, exact 4-item harness delta list for real_file_switch_test.dart, and resize_lab.dart:20 import blocker flag"
  - "Hybrid cadence spec (20 automated rounds + 3-5 manual sanity checks), D-02 non-binding three-tier reference lines (<2ms / 2-8ms / >8ms), folded-todo resize-front diagnostic leg (Leg R-front), and copyable RESZ-F1 report template"
affects: [27-03, 28-legal, resz-f1]

# Actuals (#2632) & Commit Ledger (#3968)
actuals:
  tokens: 6131
  tasks: 2
  commits: 0
commits: 0
plan_head_before: 4edd3f6b6ed7af9b93e2666201f6a51a3f086b3d
plan_head_after: 4edd3f6b6ed7af9b93e2666201f6a51a3f086b3d

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "One-variable-at-a-time A/B ladder design separating core vintage, presentation path, demuxer auto-tune, and GPU backend release semantics"
    - "D-01/D-02 design-archive-only handoff to RESZ-F1 with zero live execution and non-binding reference bands"

key-files:
  created:
    - .planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md
  modified: []

key-decisions:
  - "Archived RESZ-03 as a zero-execution design specification for future RESZ-F1 per D-01/D-02, aligned with 27-01 provenance facts (fd9265a905 older than v0.42.0 by 339 commits; LLVM/Clang 23.1.1; zero mpv patches; best-effort provenance & identity != provenance qualifiers)"
  - "Structured the ladder into six single-variable legs (A baseline, A' autoTuneDemuxer=false, A-d3d11 release-semantics contrast, B local v0.41.0-1113 libmpv, C local v0.42.0 standalone mpv, D isolated-VM prebuilt mpv.exe) and explicitly prohibited RE-1 rebuild-and-byte-diff"
  - "Mandated Scenario S1 (BoxFit.contain fixed-window switch, allocCount delta=0) vs Scenario S2 (window-adaptive switch & live drag resize, allocCount delta>=1) separation, Anime4K=OFF read-back invariant, 4 exact RESZ-F1 harness deltas on real_file_switch_test.dart, and flagged example/lib/resize_lab.dart:20 material_ui import check"
  - "Archived D-02 three-tier qualitative reference lines (<2ms / 2-8ms / >8ms) strictly as non-binding RESZ-F1 reference lines (not Phase 27 pass/fail gates), incorporated folded todo resize-front as diagnostic Leg R-front, and enforced D-04 hold on architecture conclusions until RESZ-F1 measurements populate the layer-isolation table"

patterns-established:
  - "RESZ-F1 measurement handoff contract: self-stamped REAL-SWITCH JSON (mpv-version, hwdec-current, autoTuneDemuxer, glsl-shaders=[]) + ResizeMeter RESIZE_METRICS + no re-run-to-green attempt ledger"

requirements-completed: [RESZ-03]

# Metrics
duration: 8min
completed: 2026-12-02
status: complete
---

# Phase 27 Plan 02: RESZ-03 A/B Frame-Time Ladder Experiment Design Archive Summary

**Authored the complete §1–§8 RESZ-F1 A/B frame-time ladder experiment design archive at `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` (Chinese prose + English technical terms per D-05), locking a six-leg one-variable-at-a-time matrix, S1/S2 scenario split, Anime4K=OFF invariant, exact harness deltas, 20-round hybrid cadence, D-02 non-binding `<2ms / 2-8ms / >8ms` reference lines, folded-todo `resize-front` diagnostic leg, and copyable report template — with zero live experiments and zero product/test code changes.**

## Performance

- **Duration:** 8 min
- **Started:** 2026-12-02T14:26:00Z
- **Completed:** 2026-12-02T14:34:00Z
- **Tasks:** 2 / 2
- **Files created:** 1 (`.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md`, 290 lines, 24,526 chars)
- **Product code diff:** 0 (`packages/`, `example/`, `native/` untouched)

## Accomplishments

- **Task 1 (§1–§4 — D-01/D-02 contract, six-leg A/B matrix, S1/S2 scenario split, Anime4K=OFF invariant & harness deltas):**
  - Declared pure design-archive status (`RESZ-03` → `RESZ-F1`) under D-01, D-02, D-04, and D-06, aligned with `27-01` verified provenance facts (`v0.41.0-1113-gfd9265a90`, Sigstore SLSA v1 attestation to `zhongfly/mpv-winbuild @ 139f1eed320e` Daily Build `37927355727`, LLVM/Clang 23.1.1, zero mpv patches, 339 commits older than `v0.42.0`).
  - Specified the six-leg one-variable-at-a-time matrix: **Leg A** (`v0.42.0` + Vulkan `gpu-next` + `autoTuneDemuxer: true`), **Leg A'** (`Player(autoTuneDemuxer: false)` isolating `player.dart:113,186,356-385`), **Leg A-d3d11** (`MPV_KIT_VIDEO_API=d3d11` contrasting `d3d11_backend.cpp:279-315` COM-deferred release vs `vulkan_backend.cc:370-423` `DestroyAll` per-slot `vkWaitSemaphores` + `video_renderer.cc:794-841` `mutex_` lock), **Leg B** (local private `v0.41.0-1113` `libmpv`), **Leg C** (local `v0.42.0` standalone Win32 HWND/swapchain `mpv`), and **Leg D** (isolated-VM-only prebuilt `mpv.exe`), with an explicit PITFALLS RE-1 prohibition against rebuild-and-byte-diff.
  - Separated **Scenario S1** (`BoxFit.contain` fixed-window switch via `mpv_video.dart:152,212-231`, expected `allocCount` delta = 0) from **Scenario S2** (window-adaptive switch S2a & live drag resize S2b via `resizeDebounce` 80 ms → `setSize` → `AllocTargets`), locked the **Anime4K=OFF** pre-run read-back invariant (`glsl-shaders == []`, `Anime4kAutoTier` off), and listed 4 exact `RESZ-F1` deltas on `example/integration_test/real_file_switch_test.dart` (`mpv-version` stamp, `MPV_KIT_AUTO_TUNE_DEMUXER=0`, `allocLastUs`/`allocMaxUs`/`shownChangeNs`, `MPV_KIT_SWITCH_MODE=fixed|adaptive`) plus the red-flagged `example/lib/resize_lab.dart:20` (`package:material_ui/material_ui.dart` vs `.bak`'s `package:flutter/material.dart`) pre-run check.
- **Task 2 (§5–§8 — hybrid cadence, D-02 three-tier reference lines, folded-todo `resize-front` leg & result template):**
  - Specified the mixed cadence: automated `MPV_KIT_SWITCH_ROUNDS=20` (40 formal switches + 1 excluded warmup) aggregating `settleMs`/`maxGapMs` p50/p95/max + `allocCount`/`allocMaxUs`/`allocTotalUs` + `RESIZE_METRICS` `rasterP50Us`/`rasterP95Us`/`rasterMaxUs`/`jank60Ratio`/`jank30Ratio`, paired with 3–5 manual window-drag / switch sanity checks per key leg and strict Phase 12/24 no-re-run-to-green attempt logging.
  - Archived D-02 non-binding three-tier qualitative reference lines (`<2ms` 接近丝滑 / `2-8ms` 可感知 / `>8ms` 明显卡顿) and the five-row Layer-Isolation Decision Table mapping each single-variable delta to its exact architecture layer and candidate `RESZ-F1` fix, while re-affirming D-04 (all attributions stay `假说` until populated by `RESZ-F1` data).
  - Archived the folded todo (`2026-10-27-diagnose-second-controller-first-frame-stall-in-resize-front.md`) and `MPV_KIT_SMOKE_DIAG=resize-front` (`impeller_smoke_modes.dart:16-20,586-671`) as diagnostic **Leg R-front** (Round 2 30s timeout after `set-size-1280-done` with `resizeEvents=3` and `d05` part-2 `nonBlackRatio=0.0` / `fpsAtProbe=null` correlation; protocol to decouple `estimated-vf-fps` from native presented-frame counters).
  - Delivered a copyable `RESZ-F1` measurement report template (§8, styled after `docs/perf/2026-11-03-switch-resize.md`) with environment/invariant header, S1/S2/R-front tables, raw JSON attempt ledger, and RESZ-F1 engineering + D-04 memory-unlock sign-off gate.

## Task Commits

- **Git commit status:** `skipped (.planning gitignored)` — `gsd_run query commit` returned `{"committed": false, "skipped": true, "hash": null, "reason": "skipped_gitignored"}` because `.gitignore:9` ignores `.planning/`. Per protocol (`<final_commit>` & Red Line 7), no raw `git add -f` was used; the deliverable lives cleanly on disk at `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` with `commits: 0` and zero tracked code changes.

## Files Created/Modified

- `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` — Created and completed §1–§8 (290 lines, 24,526 chars; Chinese prose + English technical terms per D-05; design archive for `RESZ-F1`).

## Decisions Made

- Kept all protected product and harness files strictly read-only (`packages/`, `example/`, `native/` diff = 0), documenting the 4 `real_file_switch_test.dart` deltas and the `resize_lab.dart:20` import check as explicit `RESZ-F1` pre-run tasks.
- Preserved `.planning/` gitignore posture without force-staging (`skipped_gitignored`), leaving commit handling to the orchestrator/project policy.

## Deviations from Plan

None — plan executed exactly as written.

## Known Stubs

None — `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` §1–§8 is complete; the empty metric cells inside §8 are intentionally part of the copyable blank report template for future `RESZ-F1` execution.

## Verification & Compliance Gates

- **Task 1 `<automated>` gate:** PASSED (`^## 1.`..`^## 4.`, `REAL-SWITCH`, `autoTuneDemuxer`, `Anime4K`, `mpv-version`, `resize_lab.dart` all present; `git status --porcelain -- packages/ example/ native/ ':!**.claude/**' ':!**.mimosa/**'` empty).
- **Task 2 `<automated>` gate:** PASSED (`^## 5.`..`^## 8.`, `20`, `<2ms`, `2-8ms`, `>8ms`, `resize-front`, `RESZ-F1` all present; `git ls-files .planning/research/resz-evidence/` empty; product tree clean).
- **Hard red lines:** Zero product/test code changes, zero `.planning/research/resz-evidence/` tracking, zero binaries/pseudocode, zero `git push`, zero machine experiments, zero raw `git add -f`.

## Next Phase Readiness

- Plan `27-03` (Wave 2 — RESZ-04 technical synthesis, report §4–§8, and external persistent memory D-04 update) can now cite `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` as the archived RESZ-F1 experimental input alongside `27-01`'s provenance chain.

## Self-Check: PASSED

- `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md`: FOUND (290 lines)
- `.planning/phases/27-resz/27-02-SUMMARY.md`: FOUND
- Commits: `0` (docs-only under gitignored `.planning/`; `gsd_run query commit` returned `skipped_gitignored`, honored per protocol)
- Hard red lines verified: product/test tree clean, D-06 evidence directory untracked, zero binaries tracked, zero `git push`.
