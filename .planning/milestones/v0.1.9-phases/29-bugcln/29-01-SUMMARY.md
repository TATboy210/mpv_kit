---
phase: 29-bugcln
plan: 01
subsystem: planning-ledgers
tags: [triage, dead-code, bugcln, checkpoint, report-only]
requires:
  - .planning/codebase/CONCERNS.md
  - .planning/phases/23-vendor/23-REVIEW-DISPOSITION.md
  - code-review-graph HTTP MCP (127.0.0.1:5566)
provides:
  - .planning/phases/29-bugcln/29-TRIAGE.md (section 1: 28-row graded table, USER-LOCKED 2026-12-03; section 2: dead-code candidate report DC-1..DC-3; section 3: reserved for 29-05)
  - lock decision gating plans 29-02..29-05 (D-03)
affects:
  - 29-02 (C-#4 fix) / 29-03 (C-#10, C-#12, WR-01, C-#11 comment) / 29-04 (IN-03, MIM-431, IN-02r) / 29-05 (DC-1..DC-3 deletions + ledger annotations)
tech-stack:
  added: []
  patterns:
    - code-review-graph dead_code via HTTP MCP + mandatory grep re-verification (T-29-02) + dart analyze cross-check
    - 23-REVIEW-DISPOSITION table format for graded dispositions
key-files:
  created:
    - .planning/phases/29-bugcln/29-TRIAGE.md
    - .planning/phases/29-bugcln/29-01-SUMMARY.md
  modified: []
decisions:
  - "User locked the graded triage table item-by-item as tabled (option lock-as-tabled, 2026-12-03): fix=7 / fixed-already=6 / wontfix=4 / filed=8 / closed=1 / stays-pending=1 / vendored-excluded=1 across 28 rows; no amendments; C-#5 stays filed (promotion path not exercised)"
  - "Dead-code report produced by graph-first path (flagged assumption held: HTTP MCP reachable); net deletion candidates locked at DC-1 readTarGz, DC-2 compare_pixel, DC-3 unnecessary import — nothing else"
  - "Literal 59197f8 product-diff gate documented as environmentally pre-dirty (machine telemetry); intent gate byte-proven clean (hash 6b5f0ae6... identical before/after)"
metrics:
  duration: ~3h06m wall (17:23–20:29 local, includes interactive checkpoint dwell; active executor work well under that)
  completed: 2026-12-03
  tasks: 2
status: complete
actuals:
  tokens: ~7000   # chars/4 over files actually changed (29-TRIAGE.md 22893 B + this SUMMARY); plan estimate 42000 also budgeted graph-probing/analysis not visible in any diff
  tasks: 2
  commits: 0      # MEASURED: rev-list bdb2e18..HEAD = 0 — no commits made; .planning/ is gitignored by a PRE-EXISTING UNCOMMITTED .gitignore edit (line 9) and gsd_run/gsd-tools unavailable; recorded as the intentional skip path, NOT silent
commits: 0
plan_head_before: bdb2e18c77cec4a392a50f4b79ecbd3f78294389
plan_head_after: bdb2e18c77cec4a392a50f4b79ecbd3f78294389
---

# Phase 29 Plan 01: Triage Ledger (dead-code report + graded dispositions) Summary

**One-liner:** Dead-code candidate report (graph MCP + grep re-verification; 3 net deletion candidates DC-1..DC-3) plus the complete 28-row graded defect triage table, user-locked item-by-item at the blocking checkpoint (lock-as-tabled, no amendments) — zero product code touched, byte-proven.

## Task Results

| Task | Name | Result |
| ---- | ---- | ------ |
| 1 | Dead-code candidate report (BUGCLN-01 scoping, report-only) | DONE — 29-TRIAGE.md §2: producing method disclosed (graph-first via HTTP MCP v2.4.0 @ 127.0.0.1:5566, session b0e2daaf..., plus find_large_functions + get_impact_radius; grep reference-count re-verification mandatory because graph was ~4 days stale, built 23c49f7 vs HEAD bdb2e18); query log verbatim for 29-05 reproduction; 3 net deletion candidates (DC-1 readTarGz tar.dart:78 refs=1 unexported; DC-2 compare_pixel check_route_probe.py:132 refs=1, same file as 29-04's MIM-431 fix — sequencing noted; DC-3 unnecessary import anime4k_smoke_test.dart:22); all other hits excluded with reasons (49 false positives incl. tear-offs/cross-package/FFI-mirror/RAII/framework-override; mpv_kit_video protected surface excluded in full; 1 vendored accidental match) |
| 2 | Graded triage table + user lock (D-03 blocking checkpoint) | DONE+LOCKED — §1: 28 rows covering 26 source items (counts fix=7 / fixed-already=6 / wontfix=4 / filed=8 / closed-by-27=1 / stays-pending=1 / vendored-excluded=1); every row's citation re-verified live at HEAD, zero adjustments; user answered **"locked" (lock-as-tabled), 2026-12-03, no amendments, C-#5 stays filed**; lock record verbatim in §1 footer |

## Verification Record

- Task 2 `<automated>` verify: **exit 0** (58 pipe-lines ≥ 28; fixed-by-28 / wontfix / filed all present).
- Task 2 acceptance criteria: 28 section-1 rows, all disposition classes with per-row evidence pointers, checkpoint answer recorded verbatim in §1 footer, no row undispositioned, no downstream plan executed before lock.
- Task 1 `<automated>` verify components: ledger non-empty + `^## 2` present: PASS. Literal compound gate `git diff --quiet 59197f8 -- packages tools example` exits 1 — **environmentally pre-dirty, not plan-caused** (see Deviations #1); intent-preserving gates all clean.
- Zero product diff, byte-proven: telemetry-excluded product diff EMPTY vs HEAD and vs 59197f8; full `git diff 59197f8 -- packages tools example` content-hash identical before/after execution (`6b5f0ae614ad67667930a48032b45cc15c57dc1e`); `git log 59197f8..HEAD -- packages tools example` empty; `git status --porcelain` hash identical before/after.

## Deviations from Plan

**1. [Gate-environment note, Rule 3-adjacent] Task 1 literal verify gate exit 1 on pre-existing telemetry**
- **Found during:** Task 1 verify
- **Issue:** the 59197f8 baseline already carried 5 uncommitted machine-written telemetry modifications under `packages/**/.claude/state/` + `example/.claude/state/` (24 insertions) and a line-ending `.gitignore` rewrite — the plan's flagged assumption of a clean baseline did not hold in this session.
- **Fix:** none applied (out of scope per the pre-existing-condition boundary; not committed, not reverted — no stash/checkout/clean used). Intent gate substituted: telemetry-excluded product diff EMPTY + before/after content hashes byte-identical. Full documentation: 29-TRIAGE.md §2.8.
- **Files modified:** none (documentation pointer only)

**2. [Process] Commits skipped — gitignored metadata + SDK unavailable**
- `.planning/` is ignored by a PRE-EXISTING UNCOMMITTED `.gitignore` edit (working-tree line 9 `.planning/`; committed HEAD `.gitignore` only ignores `.planning/tmp/`, and today's `docs(29)` history does track `.planning/`). Plain `git add` refuses the ledger (verified via dry-run); force-adding gitignored content is forbidden by protocol. `gsd_run`/`gsd-tools` are not on PATH in this session, so the SDK commit verb (which owns the skipped_gitignored path) could not be invoked either. **Both artifact files are on disk uncommitted; the orchestrator should commit them after resolving the `.gitignore` ambiguity** (e.g. commit the working-tree `.gitignore` change intentionally, or restore the committed version that tracks `.planning/`).

**3. [Observation, no action] Graph server full-scope count discrepancy** — `refactor_tool` reports 4683 for the broad `packages/mpv_kit_video/` pattern vs 282 summed over its five subdirectory queries (trailing-slash probe reproduces per-dir numbers). Server-side counting artifact of graph v2.4.0; both numbers recorded in 29-TRIAGE.md §2 query log; the protected-surface disposition is invariant.

**4. [Process] gsd state verbs unavailable** — ROADMAP `update-plan-progress`, STATE `advance-plan`/`record-metric`/`add-decision`/`record-session`, REQUIREMENTS `mark-complete`, and WINDOWS `append` could not run (no `gsd_run`/`gsd-tools` binary). **Skipped for the orchestrator.** Requirement IDs BUGCLN-01/BUGCLN-02 remain intentionally unmarked: they span the whole phase (deletions + annotations happen in 29-05; gate re-runs in later plans), so completion belongs at phase end, not plan end.

## Authentication Gates

None occurred (local graph server and Dart toolchain required no credentials).

## Known Stubs

None — this plan writes ledgers only; no product code, no placeholders in product surface. Section 3 of 29-TRIAGE.md is an intentional reserved-empty placeholder for plan 29-05's records (documented in the plan output spec).

## Handoff Notes for Downstream Plans

- 29-02/29-03/29-04: execute fix rows exactly as locked (see §1 footer lock record; D-01 golden gate per 29-PATTERNS applies to C-#4/C-#10/C-#12).
- 29-05: delete DC-1..DC-3 and nothing else; record evidence in 29-TRIAGE.md §3; sequence DC-2 after 29-04's check_route_probe.py edit (same file); annotate CONCERNS.md rows, 23-REVIEW-DISPOSITION.md WR/IN rows, and todo files per the locked dispositions; C-#5/C-#6/C-#9 + 5 filed todos get new todo-file/annotation tracking per §1.
- IN-01 residual clause (§1): v0.1.9 release MUST repeat the stable-promotion step (release.yml:419 `--prerelease` trigger remains).

## Self-Check: PASSED

Run 2026-12-03 against the working tree: 29-TRIAGE.md non-empty with the verbatim lock record (`"locked" (option lock-as-tabled)`, 2026-12-03, amendments none) and the C-#5-stays-filed clause; exactly 28 section-1 rows and exactly 7 `| fix |` rows (C-#4, C-#10, C-#12, WR-01, IN-03, MIM-431, IN-02r); section 3 reserved placeholder present; 29-01-SUMMARY.md non-empty; HEAD unchanged at bdb2e18 (zero new commits — by design, see Deviations #2); product tree clean vs HEAD (telemetry-excluded) with the full-diff hash stable at `6b5f0ae614ad67667930a48032b45cc15c57dc1e`. Initial check flagged "7 fix rows" with an over-constrained anchor pattern; re-verified with the plain `| fix |` pattern — exactly 7. No missing items.
