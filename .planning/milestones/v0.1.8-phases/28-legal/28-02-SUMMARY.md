---
phase: 28-legal
plan: 02
subsystem: legal
tags: [legal, license, notice, anime4k, mit, reverse-engineering, compliance]

requires:
  - phase: 28-legal
    provides: "Plan 28-01 LEGAL-02/LEGAL-03 posture and license baselines"
  - phase: 27-resz
    provides: "Phase 27 RESZ investigation report (§4-§8) and 27-03-SUMMARY.md held on local/resz-report-full"
provides:
  - "Anime4K v4.0.1 MIT attribution in NOTICE verified against bundled LICENSE and MANIFEST.txt (LEGAL-01)"
  - "User-approved full §1-§8 Phase 27 RESZ investigation report and restored 27-03-SUMMARY.md with corrected status wording"
  - "Cleanup of temporary local/resz-report-full backup ref after durable commit"
affects: [28-03, rel-01, rel-02]

tech-stack:
  added: []
  patterns:
    - "D-03 spot-check gate before releasing local-only RE investigation notes"
    - "Durable commit verification before deleting temporary backup git ref"

key-files:
  created:
    - .planning/phases/27-resz/27-03-SUMMARY.md
  modified:
    - NOTICE
    - docs/reverse-engineering/04-resz-smooth-resize-investigation.md

key-decisions:
  - "Verified all 14 Anime4K v4.0.1 GLSL shaders + LICENSE against MANIFEST.txt sha256 and recorded Copyright (c) 2019 bloc97 (MIT License) in NOTICE"
  - "User explicitly approved Task 2 D-03 spot-check gate (§3 conclusions, §5/§7 hypothesis catalog & open items, §8 LEGAL statement, empty working-tree-vs-1c1a5a7 diff, 4 wording fixes, all-green P1-P5 red-line checklist)"
  - "Restored §4-§8 and 27-03-SUMMARY.md from local/resz-report-full, applied all 4 wording corrections, committed durably (c1df22d), and deleted local/resz-report-full (1d09da0)"

requirements-completed: [LEGAL-01]

# Metrics
duration: 10min
completed: 2026-12-03
status: complete
actuals:
  tokens: 18000
  tasks: 3
  commits: 2
plan_head_before: 6f31d328a61970c25bc295c573d7b91f76e3b32f
plan_head_after: c1df22df4096a1ef39c69742a48b28693b823157
---

# Phase 28 Plan 02: LEGAL-01 Anime4K MIT Attribution & Phase 27 Notes D-03 Release Gate Summary

**Verified bundled Anime4K v4.0.1 MIT shader assets in `NOTICE` and completed the user-approved D-03 spot-check release of Phase 27's full §1–§8 RESZ investigation report and `27-03-SUMMARY.md`.**

## Performance

- **Duration:** ~10 min
- **Completed:** 2026-12-03
- **Tasks:** 3/3 (including blocking `checkpoint:decision` Task 2 approved by user)
- **Files modified:** 3 (`NOTICE`, `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`, `.planning/phases/27-resz/27-03-SUMMARY.md`)

## Accomplishments

- **Task 1 (LEGAL-01 — Anime4K MIT Attribution):** Verified `packages/mpv_kit_video/assets/anime4k/LICENSE` (`MIT License`, `Copyright (c) 2019 bloc97`) and `MANIFEST.txt` (`sha256sum -c MANIFEST.txt` passed `OK` for all 14 `.glsl` files + `./LICENSE`). Appended the Anime4K v4.0.1 MIT attribution bullet to `NOTICE` without modifying lines 1–45.
- **Task 2 (D-03 Blocking Spot-Check Gate):** Presented §3 provenance conclusions + `best-effort provenance` / `identity != provenance` qualifiers, §5/§7 hypothesis catalog & open items, §8 LEGAL statement, empty `git diff local/resz-report-full` check, exact 4 wording diffs, and P1–P5 red-line checklist. User explicitly approved release.
- **Task 3 (D-03 Restore, Wording Fixes, Cleanup & Gates):** Restored `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` (§1–§8) and `.planning/phases/27-resz/27-03-SUMMARY.md` from `local/resz-report-full`, corrected stale draft/zero-push wording at report lines 4 & 435 and `27-03-SUMMARY.md` lines 44 & 125, committed durably (`c1df22d`), deleted `local/resz-report-full` (`1d09da0`), and verified all P1–P5 / D-01 / D-06 machine compliance gates green.

## Task Commits

| Task | Description | Commit |
| ---- | ----------- | ------ |
| 1 | Verify Anime4K shader license assets and append MIT attribution to `NOTICE` (LEGAL-01) | `6fcfbe2` |
| 2 | D-03 Spot-Check Gate on Phase 27 Investigation Report (§3, §7, §8) — user approved | (checkpoint) |
| 3 | Restore §4–§8 + `27-03-SUMMARY.md`, fix stale wording, delete `local/resz-report-full`, verify compliance gates | `c1df22d` |

## Compliance Gates Verified

- `NOTICE` contains `Anime4K` (>=1), `Copyright (c) 2019 bloc97` (1), and `packages/mpv_kit_video/assets/anime4k/LICENSE` (1).
- `git ls-files --error-unmatch` and empty `git diff HEAD` confirmed for both restored files prior to deleting `local/resz-report-full`.
- `git show-ref --verify --quiet refs/heads/local/resz-report-full` exits non-zero (deleted).
- P1 pseudocode negative regex: 0 hits.
- P2 binaries / Ghidra files tracked: 0 hits.
- P3 + D-01 `.planning/research/resz-evidence/` & `.planning/phases/28-legal/28-RE-POSTURE.md` tracked: 0 lines.
- P4 protected surface diff (`packages/mpv_kit_video/src`, `native/tests`, `native/patches`, `native/mpv`): 0 lines.
- Zero `git push` executed.

## Deviations from Plan

None - plan executed exactly as written.

## Self-Check: PASSED

- `NOTICE`: FOUND
- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`: FOUND
- `.planning/phases/27-resz/27-03-SUMMARY.md`: FOUND
- Commits `6fcfbe2` and `c1df22d`: FOUND in HEAD ancestry
