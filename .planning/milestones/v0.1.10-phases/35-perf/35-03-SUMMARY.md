---
phase: 35-perf
plan: 03
subsystem: PERF-04 conditional optimization close-out (SI-FAIL mandated path)
tags: [perf, attribution-window, candidate-adjudication, zero-change-closure, toolchain-drift, si-gate, dual-metric]
requires:
  - "35-TRIAGE.md LOCKED ledger §1 (PERF-04 flag rows L5/L9/L10/L12) + §2.3 (mpv_kit_video surgical-row consumption face)"
  - "35-BASELINE.md (SI gate FAIL user ruling 2026-12-18 「SI 读法（严格）」 — the mandating fact; baseline tree numbers = retest comparison base)"
  - "35-DECISIONS.md D35-1/D35-2/D35-4 (variance gate / caliber separation / optimization triple gate)"
  - ".planning/v0.1.1/BASELINE.md §2.4 + §3 and v0.1.1/PLAN.md:89 (candidate-close wording precedent + confirmed-fix full-cycle precedent + discipline verbatim)"
provides:
  - "35-TRIAGE §7 optimization adjudication appendix: every candidate one row, two-state, zero missing — L5/L9/L10/L12 closed 「不作用于本基线场景（零代码改动）」with numeric evidence lines; mpv_kit_video surgical rows consumed as ZERO rows (§2.3 conclusion verbatim); attribution findings 6a/6b/6c adjudicated"
  - "35-BASELINE §7 attribution window record — where the ~10.5-14.2 MiB increment went: toolchain face +15.6 MiB (C1' A/B, identical source+DLL bytes), composite repo delta −4.7 MiB (negative), JIT static-load face +10.3 upper bound not manifesting at app level, playback machinery face −1.9 MiB (zero regression)"
  - "35-BASELINE §8 re-test waiver (no confirmed candidates — re-test waived) + 35-VALIDATION PERF-04 row green"
  - "Root-cause handover for the user (via coordinator): SI gate unreachable through PERF-04-eligible in-tree changes; the gate miss is toolchain-drift-attributed (Flutter/Dart 3.50.2→3.50.3); toolchain pin/rollback or gate-reading revision = user decision face"
affects:
  - "35-04 (final-tree Mimosa rescan + golden re-verify run on THIS unchanged product tree — zero product-face change in 35-03 keeps the rescan precondition intact)"
  - "user ruling face: SI gate attainability decision (toolchain face numbers in 35-BASELINE §7.3)"
tech-stack:
  added: []
  patterns:
    - "attribution window by exclusion probes: throwaway-worktree A/B build (v0.1.1 tag × current toolchain × sha-pinned historical DLL bytes) isolates the toolchain face at app level; headless component probes (probe_8k shape) split static-load vs playback-machinery faces under a shared DLL"
    - "zero-change closure with evidence-backed waiver: re-test waived because the re-test object (product tree) is byte-identical to the baseline tree — the baseline runs ARE the current-tree numbers"
key-files:
  created:
    - .planning/phases/35-perf/35-03-SUMMARY.md
  modified:
    - .planning/phases/35-perf/35-TRIAGE.md
    - .planning/phases/35-perf/35-BASELINE.md
    - .planning/phases/35-perf/35-VALIDATION.md
decisions:
  - "Adjudication = zero confirmed candidates: L5/L9/L10/L12 are engine/facade runtime faces structurally absent from the pure-playback baseline window (35-BASELINE §5.3 + B3 playback-machinery face −1.9 MiB measured); v0.1.1 §2.4 close wording shape used verbatim in spirit"
  - "Attribution instrumentation: headless probes carry mpv_kit barrel only (plain dart run cannot load dart:ui → mpv_kit_video face covered at app level by the C1' build instead); C1' fetched the tag-pinned v0.1.0-dev.9 bundle (sha-verified) — matching the historical 234.0 app's exact DLL bytes, which makes the C1'-vs-234.0 delta a clean toolchain isolation"
  - "No engine-operation supplementary window (B4) was run: even a fully confirmed L5/L9/L10/L12 fix cannot move the playback-window gate (faces absent from that window by construction) — the dispatch explicitly permits closure on this proof; time spent went to the decisive app-level C1' A/B instead"
metrics:
  duration: ~1h05min (single dispatch run, no checkpoints — autonomous plan; includes 2×600 s app sampling + 2×300 s headless playback probes + 2 build cycles)
  completed: 2026-12-18
  tasks: 3
  files: 4
status: complete
actuals:
  tokens: 14000
  tasks: 3
  commits: 2   # 1e4c130 adjudication+attribution record, closeout (this commit; waiver text rode 1e4c130 — one Edit wrote BASELINE §7+§8 together; noted as a commit-granularity deviation)
plan_head_before: 4a705f6ed8b7dd273f53e9ab1b06c19f343680af
---

# Phase 35 Plan 03: PERF-04 Conditional Optimization Close-out Summary

SI-FAIL-mandated optimization path closed as **zero-change lawful close**: the attribution window proved the baseline's SI-gate miss is toolchain-drift-attributed (+15.6 MiB on identical source + identical DLL bytes), the repo's own changes since v0.1.1 are net-negative (−4.7 MiB), and no in-tree candidate reaches the ≥10 MiB target — every ledger candidate closed with numeric evidence, zero code changed, re-test honestly waived.

## What Was Built

### Task 1 — candidate adjudication (attribution window first)

**Attribution window (35-BASELINE §7, methodology fixed before collection, D35-1/D35-2 discipline):**

- **Headless component probes** (JIT `dart run`, 1 s RSS ticks, both trees on the SAME v0.1.9 DLL via `MPV_KIT_LIBMPV_PATH`+PATH, same media/window):

| probe | current tree | v0.1.1 tree | delta |
|---|---:|---:|---:|
| bare (VM floor) | 213.4 MiB | — | — |
| import (mpv_kit barrel) | 242.5 | 232.2 | **+10.3** |
| wire (Player init) | 251.5 | — | — |
| play 300 s 1080p vo=null/ao=null | 358.6 | 350.2 | +8.4 |
| play − import (playback machinery face) | 116.1 | 118.0 | **−1.9** |

  Both trees OPEN identically (`hwdec=d3d11va-copy`, `hwdec-extra-frames=2`, `vd-lavc-threads=4`) — the v0.1.1 P0 fixes are fully intact on the current tree; the playback-path wiring face is actually LIGHTER on the current tree (−1.9 MiB).

- **C1' app-level exclusion probe** (the decisive measurement): v0.1.1 tag tree (`dd58bfa`) example release rebuilt with the CURRENT Flutter 3.50.3 toolchain; its hook fetched the tag-pinned v0.1.0-dev.9 bundle with sha256-pin verification — i.e. the exact DLL bytes the historical 234.0 MiB app shipped. Same sampler (`p35-sample.ps1`), 600 s, dual metric, 2 runs:

| config | peak WS | mean last 5 min | ≥SI-line samples |
|---|---|---|---|
| current tree baseline (locked, 3 runs) | 244.5 / 248.2 / 244.9 (med **244.9**) | 236.9 / 238.9 / 239.6 | 27/64/39 per 120 |
| C1' = v0.1.1 tree × current toolchain (2 runs) | 253.6 / 245.6 (med **249.6**) | 244.7 / 232.9 | 95, 7 per 120 |
| v0.1.1 tree × historical toolchain (locked record) | **234.0** | 225.7 | 0/120 |

- **Derived faces (all numeric-line-cited in 35-BASELINE §7.3):**
  1. **Toolchain face = +15.6 MiB** (median; +19.6/+11.6 run-wise) — only free variable is the Flutter/Dart toolchain (bundled engine + AOT runtime). This is the SI-gate miss root cause.
  2. **Composite repo face since v0.1.1 = −4.7 MiB** — P31-34 code + example additions + DLL evolution (dev.9→v0.1.9) TOGETHER are a net WS reduction. Identity check: +10.9 = +15.6 − 4.7. ✓
  3. app.so AOT snapshot: 4.85 → 6.90 MB on disk (+2.05 MB) — the Dart code growth does NOT manifest at app-level WS (tree-shaking + untouched pages).
  - Honest variance note: the C1' pair spread is 3.2% (vs baseline's 1.51%); the SIGN of both faces is robust (all 5 runs ordered consistently), magnitudes carry wider error bars at n=2.

**Adjudication (35-TRIAGE §7 — zero missing rows, zero third state):**

| candidate | ruling |
|---|---|
| L5 (late `_put` into disposed engine's cache) | closed — not applicable to the baseline scenario (engine runtime face; zero engine ops in the window; B3 −1.9 MiB); zero code change |
| L9 (facade provider maps unbounded) | closed — same evidence chain; zero code change |
| L10 (clamped-time duplicate cache keys) | closed — same evidence chain; zero code change |
| L12 (parent-close deaf facade) | closed — same evidence chain; restart/ownership stays registered as-is; zero code change |
| mpv_kit_video surgical rows | consumed as ZERO rows (§2.3 conclusion verbatim: "no candidate requires it in this ledger"); protected surface untouched |
| finding 6a toolchain face | confirmed as the root-cause face — NOT a code-optimization candidate (toolchain pin/rollback = user decision face); escalated via coordinator |
| finding 6b JIT static-load face +10.3 | NOT confirmed as an app-level lever (composite −4.7 at AOT app level); zero code change |
| finding 6c playback machinery face −1.9 | zero regression, nothing to fix |

**§7.2 close-out line: `no confirmed candidates — zero code change`.** Proven reduction 0 MiB vs the ≥10 MiB expectation; the gap and its root-cause face are reported honestly (dispatch honesty boundary followed — no unverified changes made to chase the number, no caliber loosening).

### Task 2 — zero-change branch (lawful close)

- packages/ example/lib diff vs baseline tree `09fe4f6`: only 35-02's L3 annotation (+11 lines, zero behavior) — `git diff 09fe4f6..HEAD -- packages example/lib tools native` verified.
- Analyzer gates run as tree-state proof: `dart analyze --fatal-infos` (mpv_kit) + `flutter analyze --fatal-infos` (mpv_kit_video) → **No issues found** × 2.
- Fault-injection tests / golden re-verify / api_freeze third run: no object exists (no surgical action taken; no public seam added; protected surfaces byte-untouched) — the verification obligations attach to executed changes, and none were executed.

### Task 3 — re-test waiver + gates backfill

- 35-BASELINE §8: `no confirmed candidates — re-test waived` citing the §7.2 close-out line; the waiver is evidence-backed — the re-test object (product tree at HEAD `4a705f6`) is byte-identical (product face) to the tree the locked baseline 3 runs measured, so the baseline numbers ARE the current-tree numbers; no regression-judgment object exists.
- 35-VALIDATION PERF-04 row backfilled ✅ green with the full numeric chain.
- api_freeze third re-run not applicable (zero public-face change; `_seams`/`_extensionSeamsPhase32`/`_baseline` untouched this plan).

## Deviations from Plan

1. **[Doc-structure] Adjudication appendix landed as §7, not §5** — the plan text said "§5 优化裁定附录", but the ledger's §5 was already occupied by the 35-01 checkpoint record. §7 keeps monotonic numbering; the plan's verify grep gates (`## 5` ≥1, PERF-04 ≥3) unaffected. Pointer documented in 35-TRIAGE §7 preamble.
2. **[Instrument] Headless probes carry the mpv_kit barrel only** (plain `dart run` cannot load dart:ui → `mpv_kit_video`'s face is covered at app level by the C1' build instead of an import-mode probe). The plan's context named `thumbnail_engine.dart` as the likely touch point; no touch happened (zero candidates), so the narrowed probe face had no adjudication cost.
3. **[Commit granularity] The Task 3 waiver text (BASELINE §8) rode the adjudication commit `1e4c130`** (one Edit wrote §7+§8 together); the dispatch's three-commit cadence therefore maps to two commits: adjudication+attribution (`1e4c130`) and closeout+SUMMARY (this commit). Substance unchanged.
4. **[Attribution design, within dispatch latitude] A dedicated thumbnail-engine-operation window (B4) was not run** — the dispatch permits closing L5/L9/L10/L12 as "不作用于本基线场景" on the structural proof (§5.3 + code paths + B3), and even a confirmed fix there cannot move the playback-window gate; measurement time went to the decisive app-level C1' A/B instead.
5. **[Environment] `gsd_run` unavailable in this environment** (checker recorded the same) — ROADMAP/STATE orchestration verbs skipped; closeout rides the dispatch's commit cadence and this SUMMARY. The WINDOWS.md broken-windows ledger append (`gsd_run windows append`) was likewise unavailable; no stubs/skipped-tests/unrun-verifies were introduced (zero product code changed), so nothing was lost to the ledger.

## Instrument failures (honestly discarded, appendix at 35-BASELINE §7.4)

- dev.9 bundle download stalled twice (hook 60 s timeout; external curl 420 s at ~0.7 KB/s) — first build failed, zero samples produced; later build's hook retry succeeded with pin verification (instrument availability recovery, not number re-running).
- One sampler invocation discarded with a wrong exe path (zero samples collected).
- Three probe compile failures (dart:ui on plain VM; v011 probe import/STATIC_FACE drift) — fixed instrument, failed runs produced no data.

## Known Stubs

None — zero product code changed; no test skipped; no verify left unrun (both executed verify gates + analyzers green).

## Self-Check: PASSED

- Files: 35-TRIAGE.md §7 present (grep `## 7. PERF-04` OK); 35-BASELINE.md §7/§8 present; 35-VALIDATION.md PERF-04 row ✅; this SUMMARY present.
- Commits: `1e4c130` (adjudication) verified ancestor of HEAD; closeout commit = this commit.
- Product face: `git diff 09fe4f6..HEAD -- packages example/lib tools native` = only the 35-02 L3 annotation (+11) — zero 35-03 product change.
- Scratch hygiene: all probes/CSVs/logs under `.planning/tmp/35-perf/` (gitignored); throwaway worktree `wt-v011` removed (`git worktree list` = main repo only); no stray measurement processes.
