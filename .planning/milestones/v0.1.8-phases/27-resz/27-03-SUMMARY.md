---
phase: 27-resz
plan: 03
subsystem: technical-synthesis-and-memory
tags: [resz, resz-04, synthesis, architecture-comparison, hypotheses, persistent-memory, legal-01-pregate, desk-research]

# Dependency graph
requires:
  - phase: 27-resz
    provides: "27-01 RESZ-02 verified provenance chain & report §1-§3 (docs/reverse-engineering/04-resz-smooth-resize-investigation.md)"
  - phase: 27-resz
    provides: "27-02 RESZ-03 archived A/B ladder design (.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md)"
provides:
  - "Completed investigation report §1-§8 at docs/reverse-engineering/04-resz-smooth-resize-investigation.md (architecture comparison citing 8 read-only protected source files, D-04 labeled hypothesis catalog H1-H4, folded-todo resize-front case, RESZ-F1 candidate fix directions A/B/C + autoTuneDemuxer lever, open items, PITFALLS RE-4 source classification & Phase 28 LEGAL-01/LEGAL-03 gate)"
  - "In-place rewritten external persistent memory file mpv-kit-resz-smooth-resize-investigation.md strictly separating verified provenance/source facts from 假说-labeled causal hypotheses (D-04) and superseding stale 2026-11-29 guesses"
  - "Phase 27 desk-only compliance pre-audit passing all D-04, D-05, D-06, LCYC-01, and LEGAL-01/LEGAL-03 red lines with zero product code diff and zero git push"
affects: [28-legal, resz-f1]

# Actuals (#2632) & Commit Ledger (#3968)
actuals:
  tokens: 11661
  tasks: 3
  commits: 1
commits: 1
plan_head_before: b7bebe434302f11950fb6313c42de8ef426f04d7
plan_head_after: 1c1a5a71ecf868874efa96893a8f9123d0ff9d5e

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "D-04 strict fact-vs-hypothesis separation across both tracked RE report and external persistent memory (supersede stale guesses in place)"
    - "Clean-room behavioral-spec-only documentation gated by negative decompiler/C++ regex audit and Phase 28 LEGAL-01/LEGAL-03 review"

key-files:
  created: []
  modified:
    - docs/reverse-engineering/04-resz-smooth-resize-investigation.md

key-decisions:
  - "Completed docs/reverse-engineering/04-resz-smooth-resize-investigation.md §4-§8 with exact read-only line anchors across all 8 protected reference files (render_backend.h, vulkan_backend.cc, video_renderer.h, video_renderer.cc, d3d11_backend.cpp, mpv_kit_video_plugin.cpp, mpv_video.dart, player.dart) while maintaining zero product code diff"
  - "Enforced D-04 hypothesis discipline strictly across report §5-§6 and external persistent memory: all architectural attributions (H1 core vintage, H2 texture-ring reallocation & resize-front case, H3 Flutter debounce/ANGLE pipeline, H4 autoTuneDemuxer FFI writes) remain explicitly labeled 假说 until RESZ-F1 executes 27-RESZ-F1-LADDER-DESIGN.md"
  - "Superseded stale 2026-11-29 memory guesses in place (removed #15099 resize guess, replaced with #7204/#12685, PR #18842 timeline guardrail, and Daily Build 37927355727 + Sigstore SLSA v1 provenance settlement) while preserving GUARD MUTATION anchors (identity != provenance, 18842)"
  - "Kept §1-§3 draft on feat/mpv-master-upgrade while holding §4-§8 and 27-03-SUMMARY.md locally on local/resz-report-full until Phase 28 LEGAL-01 / LEGAL-03 D-03 spot-check approval"

patterns-established:
  - "Live baseline re-measurement before in-place external memory rewrite so GUARD MUTATION invariants stay empirically verified"

requirements-completed: [RESZ-04]

# Metrics
duration: 13min
completed: 2026-12-02
status: complete
---

# Phase 27 Plan 03: RESZ-04 Technical Synthesis, Persistent Memory Update & LEGAL-01 Pre-Gate Summary

**Completed `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` (§4–§8), superseded stale guesses in place inside external persistent memory `mpv-kit-resz-smooth-resize-investigation.md` under strict D-04 fact-vs-`假说` discipline, and cleared the phase-wide desk-only hygiene, protected-surface zero-diff, D-06 evidence isolation, and LEGAL-01/LEGAL-03 clean-room pre-audit.**

## Performance

- **Duration:** 13 min
- **Started:** 2026-12-02T14:38:34Z
- **Completed:** 2026-12-02T14:51:15Z
- **Tasks:** 3 / 3
- **Files modified (in repo):** 1 (`docs/reverse-engineering/04-resz-smooth-resize-investigation.md`, now 437 lines / 81,589 bytes)
- **External deliverable updated (outside repo, not in `files_modified`):** `C:/Users/REDACTED/.zcode/cli/memories/projects/mpv_kit-b10fc94a5282b63c/memory/mpv-kit-resz-smooth-resize-investigation.md` (70 lines / 12,087 bytes)
- **Product code diff:** 0 (`packages/`, `example/`, `native/` untouched)

## Accomplishments

- **Task 1 (Report §4–§8 completion → `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`):**
  - Updated the report header metadata to reflect Plan 27-01 (§1–§3) + Plan 27-03 (§4–§8) while preserving `Status: draft / pending Phase 28 LEGAL-01 review gate`.
  - Authored **§4** side-by-side architecture comparison (standalone `mpv.exe` native Win32 `HWND`/swapchain/DWM path vs `mpv_kit` `libmpv` external texture ring + in-process Flutter ANGLE/D3D11 consumption citing doc 03 §5–§6) and anchored all 8 read-only protected reference files with freshly verified line numbers (`render_backend.h:63-67,78-108,169-184`, `vulkan_backend.cc:370-423,541-550`, `video_renderer.h:160-169`, `video_renderer.cc:756-851`, `d3d11_backend.cpp:279-316`, `mpv_kit_video_plugin.cpp:235-264`, `mpv_video.dart:19-25,62,69,102-138,150-231`, `player.dart:102-113,168,186,356-385`).
  - Authored **§5** strictly D-04 labeled hypothesis catalog (`【假说 H1】`..`【假说 H4】`, 25 total `假说` annotations across report), explicitly documenting PR `#18842` postdating both `fd9265a905` and `v0.42.0` ("不是落后于上游"), `#15099` → `#7204` / `#12685` correction, and archiving the folded-todo `MPV_KIT_SMOKE_DIAG=resize-front` (`impeller_smoke_modes.dart:16-20,586-671`) Round 2 30 s timeout & `d05` part-2 `nonBlackRatio=0.0` `before-first-frame` case (desk-only, zero execution).
  - Authored **§6** RESZ-F1 candidate fix directions (**Direction A** texture-ring reallocation optimization, **Direction B** dual-ring preallocation with 8K ~930 MB/ring VRAM tradeoff, **Direction C** native-window presentation path connecting ADR 0003/COMP, plus Dart-side `_autoTuneDemuxer` deferral lever) gated behind `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` execution and LCYC-01 protection.
  - Authored **§7** open items, limitations & unclassified assumptions table (`best-effort provenance`, `identity ≠ provenance`, Tier 5 omission, Tier 6 Ghidra 12.2 2h19m41s / 2700s bounded Q1–Q4 unresolved items, D-01/D-02/D-04 deferral, `resize-front` Leg R-front, `resize_lab.dart:20` import red-flag, RESZ-02/03/04 assumptions) and **§8** PITFALLS RE-4 source/license classification table (`public-source`, `gha-log-archive`, `static-strings-pe`, `ghidra-structural`, `in-repo-source` × `fact`/`behavioral-spec`) + explicit Phase 28 **LEGAL-01 / LEGAL-03** review gate.
- **Task 2 (External persistent memory in-place rewrite under D-04):**
  - Live-measured pre-rewrite baselines on `C:/Users/REDACTED/.zcode/cli/memories/projects/mpv_kit-b10fc94a5282b63c/memory/mpv-kit-resz-smooth-resize-investigation.md` (matching `@f4d9da7`: `best-effort provenance=0`, `identity ≠ provenance=1`, `b2856ee6=0`, `7204=0`, `12685=0`, `18842=1`, `假说=1`, `04-resz-smooth-resize-investigation=0`, `27-RESZ-F1-LADDER-DESIGN=0`, `likely the same upstream issue=1`).
  - Rewrote the body in place (preserving YAML frontmatter `name`, `metadata`), superseding 2026-11-29 guesses (`#15099` resize guess eliminated: `0` hits; `37941083740` and `37921161855` refined to `37927355727` + Sigstore SLSA v1), separating verified provenance/source facts (§2) from strictly `【假说】`-labeled causal hypotheses and RESZ-F1 candidate directions (§3, `假说=12`), preserving GUARD MUTATION anchors (`identity ≠ provenance=2`, `18842=2`), and linking both Phase 27 deliverables plus D-06/LEGAL-03/RE-1 red lines (§4).
- **Task 3 (Phase 27 desk-only hygiene, protected-surface zero-diff & LEGAL-01 pre-gate audit):**
  - Verified all three Phase 27 deliverables exist and pass all automated positive and negative gates.
  - Confirmed zero repo root `ghidra-work-resz` directory (`! test -d ghidra-work-resz`; scratch remains strictly outside repo at `D:/ghidra-work-resz/`).
  - Confirmed `git status --porcelain -- packages/ example/ native/ ':!**.claude/**' ':!**.mimosa/**'` is empty (LCYC-01 / D-01 zero product/test code diff).
  - Confirmed D-06 evidence hygiene: `git ls-files .planning/research/resz-evidence/` and `git status --porcelain -- .planning/research/resz-evidence/` are both empty, and `.planning/research/resz-evidence/binary-identity.txt` SHA-256 `19fd5f0971227b559e1f80b8a9df91bab57fbf6edf52d83289a4b3ccf847e704` matches the `19fd5f0971227b55` read-only anchor.
  - Confirmed zero tracked `.exe`/`.7z`/`.gpr`/`.rep/` files across `git ls-files`, zero decompiler markers or C/C++ fenced blocks in the report (case-insensitive negative regex exit 1), zero TODO/FIXME/stub tokens, and zero `git push`.

## Task Commits

Each tracked task change was committed atomically on local branch `feat/mpv-master-upgrade` (zero `git push` per Phase 28 LEGAL-01 gate):

1. **Task 1: Report §4–§8 completion** — `1c1a5a7` (`docs(27-03): complete RESZ investigation report §4-§8 (architecture comparison, hypotheses & RESZ-F1 directions)`)
2. **Task 2: External persistent memory in-place rewrite** — outside-repo deliverable (`C:/Users/REDACTED/.zcode/cli/memories/projects/mpv_kit-b10fc94a5282b63c/memory/mpv-kit-resz-smooth-resize-investigation.md`), zero repo diff
3. **Task 3: Phase-wide hygiene & LEGAL-01 pre-gate audit** — verification-only, zero flaws found, zero repo diff

*(Metadata commit note: `.planning/` is gitignored per `.gitignore:9`; `gsd_run query commit` on `.planning/` files respects `skipped_gitignored` without raw `git add -f`.)*

## Files Created/Modified

- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` — Modified (updated header plan status, appended §4–§8; 437 lines, 81,589 bytes; ready for Phase 28 LEGAL-01/LEGAL-03 review gate).
- `C:/Users/REDACTED/.zcode/cli/memories/projects/mpv_kit-b10fc94a5282b63c/memory/mpv-kit-resz-smooth-resize-investigation.md` — Rewritten in place (outside repo, not tracked in git; 70 lines, 12,087 bytes).

## Decisions Made

- Kept all architecture-layer attributions (`H1`–`H4`) and candidate RESZ-F1 directions strictly labeled `假说` across both the tracked report and external persistent memory (D-04).
- Preserved D-06 local-only evidence isolation and held all Phase 27 commits locally on `feat/mpv-master-upgrade` pending Phase 28 LEGAL-01 / LEGAL-03 review gates.

## Deviations from Plan

None — plan executed exactly as written.

## Known Stubs

None — `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` §1–§8 and external persistent memory `mpv-kit-resz-smooth-resize-investigation.md` contain zero stubs, placeholders, or TODO/FIXME markers.

## Phase 28 LEGAL-01 / LEGAL-03 Handoff Checklist

- [x] `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` complete (§1–§8), Chinese prose + English technical terms (D-05), behavioral-spec only, zero pseudocode / C/C++ fenced blocks, zero GPL script excerpts, explicitly marked `pending Phase 28 LEGAL-01 review gate`
- [x] `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` complete (§1–§8), design-archive-only handoff to future `RESZ-F1`
- [x] External persistent memory `mpv-kit-resz-smooth-resize-investigation.md` updated in place under strict D-04 fact-vs-`假说` separation (`likely the same upstream issue` = 0, `假说` = 12)
- [x] Product & protected-surface code diff = 0 (`packages/`, `example/`, `native/` clean excluding `.claude/` & `.mimosa/`)
- [x] D-06 `.planning/research/resz-evidence/` untracked, unstaged, read-only anchor `19fd5f0971227b55` intact
- [x] Zero binaries (`.exe`/`.7z`) or Ghidra project files (`.gpr`/`.rep/`) tracked in git; zero `ghidra-work-resz` directory in repo root
- [x] Phase 27 disposition verified: §1-§3 draft on dev branch; §4-§8 and 27-03-SUMMARY.md held locally on `local/resz-report-full` until Phase 28 LEGAL-01 / LEGAL-03 approval

## Self-Check: PASSED

- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`: FOUND (437 lines)
- `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md`: FOUND (290 lines)
- `C:/Users/REDACTED/.zcode/cli/memories/projects/mpv_kit-b10fc94a5282b63c/memory/mpv-kit-resz-smooth-resize-investigation.md`: FOUND (70 lines)
- `.planning/phases/27-resz/27-03-SUMMARY.md`: FOUND
- Task 1 commit `1c1a5a7`: FOUND (ancestor of HEAD)
- Automated gates: Task 1 PASSED, Task 2 PASSED, Task 3 PASSED
- Hard red lines verified: zero product code diff, D-06 evidence untracked & read-only, zero binaries/pseudocode, D-04 hypothesis discipline intact, zero `git push`, zero raw `git add -f`.
