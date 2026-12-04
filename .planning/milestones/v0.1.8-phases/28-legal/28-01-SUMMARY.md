---
phase: 28-legal
plan: 01
subsystem: legal-compliance
tags: [legal, licensing, gpl, mit, notice, re-posture, governance]
dependency_graph:
  requires:
    - 27-resz (27-VERIFICATION.md P1-P5 signed red lines)
  provides:
    - Accurate README license pointer to NOTICE (LEGAL-02, D-02)
    - Clean release.yml header comment matching GPL-3.0+ tier (LEGAL-02)
    - Local-only RE posture governance document at .planning/phases/28-legal/28-RE-POSTURE.md (LEGAL-03, D-01)
  affects:
    - packages/mpv_kit/README.md
    - .github/workflows/release.yml
tech-stack:
  added: []
  patterns:
    - Single-source-of-truth license pointer (README -> NOTICE)
    - Local-only governance doc under .planning/ (untracked per D-01)
key-files:
  created:
    - .planning/phases/28-legal/28-RE-POSTURE.md (local-only, untracked per D-01)
  modified:
    - packages/mpv_kit/README.md
    - .github/workflows/release.yml
decisions:
  - D-01: Kept 28-RE-POSTURE.md strictly local and untracked in git
  - D-02: Replaced false LGPL-2.1-or-later README claim with single-sentence MIT/GPL-3.0-or-later pointer to NOTICE
metrics:
  duration: "~2m"
  completed_date: "2026-12-03"
status: complete
actuals:
  tokens: 1500
  tasks: 2
  commits: 1
plan_head_before: 8b4034138a9426694956e19b4277a6dbbca06710
plan_head_after: 14d77713f5812dfa3162a67423a48a5eebdbeaeb
---

# Phase 28 Plan 01: LEGAL-02 License Cleanup & LEGAL-03 Local RE Posture Summary

Replaced the inaccurate LGPL-2.1-or-later license claim in `packages/mpv_kit/README.md` with a single-sentence MIT/GPL-3.0-or-later pointer to `NOTICE`, removed the contradicting stale `no GPL libraries` audit comment in `.github/workflows/release.yml`, and formalized the three LEGAL-03 RE postures plus Phase 27 P1-P5 signed red lines in the local-only governance document `.planning/phases/28-legal/28-RE-POSTURE.md`.

## Tasks Completed

| Task | Name | Commit | Files | Verification |
| --- | --- | --- | --- | --- |
| 1 | Fix README license section (D-02) and clean release.yml stale audit comment (LEGAL-02) | `14d7771` | `packages/mpv_kit/README.md`, `.github/workflows/release.yml` | PASS (`LGPL=0`, `GPL-3.0-or-later=1`, `NOTICE=1`, `no GPL libraries=0`, protected diff empty) |
| 2 | Author local-only RE posture governance document (LEGAL-03, D-01) | *(local-only, untracked per D-01)* | `.planning/phases/28-legal/28-RE-POSTURE.md` | PASS (`test -f`, `P[1-5] >= 5`, `git ls-files == 0`) |

## Deviations from Plan

None - plan executed exactly as written.

## Verification & Compliance

- **Task 1 automated verify:** Passed (`grep -ci 'LGPL'` == 0, `grep -c 'GPL-3.0-or-later'` == 1, `grep -c 'NOTICE'` == 1, `grep -c 'no GPL libraries'` == 0).
- **Task 2 automated verify:** Passed (`28-RE-POSTURE.md` exists, contains P1-P5 red lines, `git ls-files .planning/phases/28-legal/28-RE-POSTURE.md` == 0).
- **Protected surface check:** `git diff -- packages/mpv_kit_video/src native/tests native/patches native/mpv` is empty.
- **Scoped status:** Only `packages/mpv_kit/README.md` and `.github/workflows/release.yml` were modified and committed (`14d7771`).

## Self-Check: PASSED

- `packages/mpv_kit/README.md`: FOUND
- `.github/workflows/release.yml`: FOUND
- `.planning/phases/28-legal/28-RE-POSTURE.md`: FOUND (local-only, untracked)
- Commit `14d7771`: FOUND (ancestor of HEAD)
