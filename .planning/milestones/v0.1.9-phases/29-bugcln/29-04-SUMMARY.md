---
phase: 29-bugcln
plan: 04
subsystem: tooling-ci
tags: [bugcln, in-03, mim-431, in-02r, codegen-counter, path-containment, concurrency-group, wave-2]
requires:
  - .planning/phases/29-bugcln/29-TRIAGE.md (IN-03 / MIM-431 / IN-02r rows, USER-LOCKED — this plan's authorization)
  - .planning/phases/29-bugcln/29-PATTERNS.md (dual-caliber detail; no-analog concurrency note)
  - .planning/phases/23-vendor/23-REVIEW-DISPOSITION.md (IN-03:11, MIM-431 hand-off, IN-02:10 residual)
provides:
  - "IN-03 fixed: gen_options.dart single-caliber count — body built first, header emitted from the final post-filter member count; regenerated options.dart header 833→817, diff confined to the one count line"
  - "MIM-431 fixed: check_route_probe.py argv paths cwd-confined + existence-checked before any open() (read_contained/load_logs), exit-2 rejection contract with ROUTE-PARITY REJECT lines, self-test cases 14→16"
  - "IN-02r fixed: release.yml publish job carries group release-publish-<tag-ref-name> with cancel-in-progress: false (queue-don't-cancel), job-level only — build jobs stay ungrouped"
affects:
  - 29-05 (DC-2 compare_pixel deletion in the same file — sequence after this plan as coordinated)
  - "future release-hygiene: IN-01 residual (--prerelease on v0.1.9) and C-#8b (trigger rescope) remain wontfix/filed per locked triage"
tech-stack:
  added: []
  patterns:
    - "repo's first GitHub Actions concurrency group (PATTERNS 'No Analog Found' row closed): job-level scope, cancel-in-progress REQUIRED false, group keyed by github.ref_name so per-tag queues are independent"
    - "containment-by-validation-function: read_contained() returns (text, reject-line) tuples; main() routes through load_logs() so both argv paths validate before any open; cross-drive/UNC paths rejected via the relpath ValueError branch (Windows)"
key-files:
  created: []
  modified:
    - tools/gen_options.dart
    - packages/mpv_kit/lib/src/generated/options.dart
    - tools/check_route_probe.py
    - .github/workflows/release.yml
decisions:
  - "Generator route = plan-mandated build-body-first: members accumulate into a `body` StringBuffer, then the header StringBuffer is composed AFTER the loop from the final `count` — the emitted text order is byte-preserved and `names.length` disappears from the generator (grep count 0)"
  - "Regeneration base = the shipping pinned hook bundle (.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.8/windows-x64/lib), NOT the plan-precondition bt/ DLL — bt/ is the stale Oct-15 pre-rebase v0.41.0 tree (.gitignore:15-17, triage C-#13); binary-grep proven 0.42.0 vintage before use, matching the HEAD provenance stamp"
  - "Containment rule = resolved-path-stays-under-cwd (os.path.abspath + relpath lexical check), existence via isfile, rejection follows the exit-2 usage contract with a ROUTE-PARITY REJECT line naming the path and the rule; rule documented in the docstring per the plan's flagged assumption (edge probe unresolved — cwd-confinement is the intended rule, docstring lets a future caller tighten it)"
  - "Containment cases live in a separate CONTAINMENT_CASES table (scenario tuple shape preserved: (head, pre12, want_rc, [prefixes]) with PATHS in the head/pre12 slots) routed through load_logs(); both tables counted in the single ok line so --self-test remains the one verification command"
  - "release.yml edit additive-only at the publish job (6 added lines, single hunk at old-start 375): block-style YAML matching the file's two-space convention, honest comment (queue-don't-cancel rationale + build-parallelism scoping), no trigger/permission change"
metrics:
  duration: ~10m wall (13:13–13:23 UTC 2026-12-03)
  completed: 2026-12-03
  tasks: 3
status: complete
actuals:
  tokens: ~2500   # chars/4 over the realized diff: 9974 B across the 4 task files + this SUMMARY; plan estimate 49000 budgeted investigation loops the per-file pattern map pre-answered
  tasks: 3
  commits: 3      # MEASURED at SUMMARY write: rev-list 232365b..HEAD = 3; the docs(29-04) commit carrying this SUMMARY follows separately
commits: 3
plan_head_before: 232365b071d892da35fc2085ca12a10523087857
plan_head_after: 8f3076caabe4813c3cc312cd608fff56043fdaee
---

# Phase 29 Plan 04: IN-03 + MIM-431 + IN-02r Tool/CI Fixes (W2 Parallel) Summary

**One-liner:** Three locked triage rows fixed with per-item machine gates — the options generator now counts one caliber (header 817 == its 817 static consts, regenerated diff confined to the count line), the route-probe tool validates argv paths (cwd-confined + existing) before any open() with exit-2 rejections proven by two new self-test cases (14→16), and the release publish job serializes per tag with explicit queue-don't-cancel concurrency while the build jobs stay parallel.

## Task Results

| Task | Name | Commit | Result |
| ---- | ---- | ------ | ------ |
| 1 | IN-03 — generator single caliber + regenerate options.dart | 4d207d6 | DONE — `gen_options.dart` restructured: `body` StringBuffer accumulates members (count++ per surviving option), header composed after the loop with `$count`, stdout line reports the same variable; `names.length` grep count 0. Regenerated against the pinned v0.1.8 hook-bundle libmpv (0.42.0) via gen+format; diff = exactly `833` → `817` on the header line (numstat `1 1`); OPTIONS-DETERMINISTIC double-run byte-identical; options_test.dart 3/3 green ("every generated option exists in this libmpv"); dart analyze clean |
| 2 | MIM-431 — probe path containment + self-test cases | e24b870 | DONE — `read_contained()` validates before open (abspath+relpath under cwd, isfile, cross-drive ValueError → outside-root); `load_logs()` validates BOTH paths before any read; main() rewired, --self-test dispatch stays first; docstring documents the rule; exit contract 0/1/2 intact, evaluate() byte-untouched. Self-test `cases=16` exit 0; `/nonexistent/...` now exits 2 with `ROUTE-PARITY REJECT outside-root` (HEAD: traceback exit 1); e2e: legit cwd-contained logs exit 0 with intact verdicts, second-path escape rejected |
| 3 | IN-02r — publish-job concurrency group | 8f3076c | DONE — `concurrency: {group: release-publish-${{ github.ref_name }}, cancel-in-progress: false}` inside the publish job after `permissions:`; exactly one `concurrency:` line repo-wide, no workflow-level group (YAML-parse proven); additive-only diff (6 lines, one hunk at old-start 375 ≥ 370) |

## Verification (all three plan gates re-run at completion)

- **Gate 1 [HEAD=16 EXPECT==0]**: header 817 − static consts 817 = 0; numstat `1 1`; `names.length` = 0 — PASS
- **Gate 2 [HEAD=14 EXPECT>=15] [HEAD=1 EXPECT==2]**: cases=16; nonexistent-path exit 2 with ROUTE-PARITY rejection line — PASS
- **Gate 3 [HEAD=0 EXPECT>=1]**: exactly one `concurrency:` line, `cancel-in-progress: false` present, all hunks at old-start ≥ 370 — PASS
- Dart: `dart test test/options_test.dart` → All tests passed; `dart analyze` (packages/mpv_kit) → No issues found
- Zero-touch: `git diff 232365b -- packages/mpv_kit_video/src native/tests native/patches native/mpv` EMPTY; product tree change limited to the declared generated artifact (options.dart); pre-existing uncommitted machine telemetry (.claude/state/*.jsonl ×5) untouched

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Task 1 regeneration base: plan precondition pointed at the wrong libmpv**
- **Found during:** Task 1 (generation run)
- **Issue:** The precondition named `bt/libmpv-2.dll`, but bt/ is the stale Oct-15 **pre-rebase v0.41.0** tree (.gitignore:15-17 comment; triage row C-#13 flags exactly this confusion risk). Regenerating against it emitted 747 options with a `mpv v0.41.0` stamp — a 657+/5195− wrong-base diff, tripping the plan's own STOP clause ("If the regeneration changes anything else, STOP — the generator base moved").
- **Fix:** Restored options.dart via file-scoped `git checkout -- <file>` (sanctioned specific-file path), switched to the shipping pinned bundle `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.8/windows-x64/lib/libmpv-2.dll` — binary-grep proven `mpv v0.42.0` (1 hit) with zero v0.41.0 hits, matching the HEAD provenance stamp and the 23-04 regeneration precedent — then regenerated: 817 options, count-line-only diff.
- **Files modified:** packages/mpv_kit/lib/src/generated/options.dart (final state byte-equivalent to a correct-base regeneration)
- **Commit:** 4d207d6

### Documented Micro-Deviations

**2. Task 2 self_test loop gained a runner indirection** — the plan's diff-region guidance listed main/validation/docstring/CASES regions. The self_test harness loop needed restructuring (`(evaluate, CASES), (load_logs, CONTAINMENT_CASES)` pairs) because the ≥15 gate requires the ok-line count to include AND run the new containment cases; there is no way to route path-shaped scenarios through the text-only `evaluate` dispatch without it. `evaluate()` itself is byte-untouched (verified: diff hunks confined to docstring/import, CASES/validation/self_test, main). Required by the gate, zero verdict-logic change.

**3. Task 1 precondition note** — the precondition asserted `bt/` on PATH "in POSIX form"; met literally, but the correct base per the plan's own intent (regenerate the current 0.42.0 catalog) is the hook bundle; see deviation 1. The README's POSIX-PATH prepend rule was applied to the bundle lib dir instead (`PATH="<bundle-lib>:$PATH"` + explicit `MPV_KIT_LIBMPV_PATH`, the 23-04 proven invocation form).

## Auth Gates

None — no authentication-gated steps in this plan.

## Known Stubs

None — no placeholder/unwired code introduced.

## Threat Model Disposition (T-29-10/11/12)

All three mitigations landed as planned and are proven by their own gates: T-29-10 (path traversal) closed by containment + self-test evidence; T-29-11 (publish race) closed by the queue-don't-cancel group; T-29-12 (generator drift) guarded by the count-line-only diff gate + options_test re-proof. No new trust-boundary surface introduced (threat scan: none beyond the plan's register).

## Self-Check: PASSED

Commits 4d207d6 / e24b870 / 8f3076c all ancestors of HEAD; all 4 task files + this SUMMARY found on disk; SUMMARY not gitignored (plain add works — .gitignore ambiguity resolved by orchestrator commit 7e95080).
