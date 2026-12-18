---
phase: 24-lcyc
plan: 01
subsystem: testing
tags: [golden-freeze, libmpv-0.42.0, client-api-2.6, v0.1.6-pre-bundle, ci-matrix, shader-cache, LCYC]

requires:
  - phase: 23-vendor
    provides: v0.1.6-pre bundle pin (bundles.dart → 41c28eae…), native/tests/ restored byte-identical to c51ab53^, branch 5 commits ahead of origin (incl. options.dart 0.42.0 regen)
provides:
  - golden-freeze-24.sha256: 15-file full-scope re-freeze manifest superseding golden-freeze-17 (4/5 shared rows byte-identical; GAP-H1 documents the harness row)
  - T0 local baseline evidence: identity gate green (libs=44, libmpv_sha256=387bda7e…), 13/13 golden runner rc=0 on fresh phase24 binaries, api_freeze + full suite (29-entry StateError) + failure-injection + 1000-cycle soak all green on the real 2.6 dylib
  - T1 same-sha CI evidence: flutter-plugin + macos-route SUCCESS, native-verify 12/13 jobs green (windows/linux integration matrices ok=3 each, six-target verify incl. macOS goldens), macOS integration-test cell lost to hosted-runner infra ×2 (GAP-H2)
  - SC5 dual-renderer shader-cache evidence (gpu-next behavioral + gpu log side, minimal form)
  - D-03 ledger (expected-differences.md): W2/W6/W9/W8/W10 + GAP-H1/GAP-H2
affects: [24-02 RTX real-machine wave, Phase 24 VERIFICATION, Phase 26 shader-cache ownership]

tech-stack:
  added: []
  patterns:
    - "same-sha CI gate with dynamic equality (gh run view --json headSha == dispatch-time git rev-parse HEAD)"
    - "evidence-local-only execution (all .planning/ + build/ outputs gitignored; zero production commits, 23-01 precedent)"

key-files:
  created:
    - .planning/phases/24-lcyc/evidence/golden-freeze-24.sha256
    - .planning/phases/24-lcyc/evidence/t0-local-gates.log
    - .planning/phases/24-lcyc/evidence/t0-golden-run.log
    - .planning/phases/24-lcyc/evidence/ci-runs.txt
    - .planning/phases/24-lcyc/evidence/sc5-shader-cache.md
    - .planning/phases/24-lcyc/evidence/expected-differences.md
    - build/phase24/goldens/build_all.bat
    - build/phase24/goldens/run_all.sh
    - .planning/phases/24-lcyc/24-01-SUMMARY.md
  modified: []

key-decisions:
  - "GAP-H1: golden-freeze-17's renderer_harness.h row is stale (reviewed 0.1.0-dev.8 commit d8f3009, 2026-11-03, grew FakeInterop::RetainFrame a Frame* param AFTER the 17 freeze) — 24 manifest supersedes truthfully with 4/5 shared rows byte-identical; rebase boundary itself proven clean (native/tests/ == c51ab53^ byte-zero); user accepted at push authorization"
  - "GAP-H2: native-verify macOS integration-test cell cancelled twice by hosted-runner infra (runner_name empty, steps=0) — retry escalation rule met, retries stopped; recorded as open blocker, never masked"
  - "All evidence deliberately local-only (.planning/ and build/ gitignored in the working tree): zero production commits, per the 23-01 precedent"
  - "Push executed under explicit user authorization (push-green-only): 5 commits fast-forwarded 0754bc9..04392c9; all 3 workflows dispatched on that sha with dynamic equality verified before and after polling"

patterns-established:
  - "Never-overwrite evidence ledger append-only discipline (ci-runs.txt header carries authorization + sha + diff --stat conclusion before run rows)"
  - "Adapted verify commands for Windows spawn traps: sed -b for CRLF-preserving edits, real temp file for ugrep -f (no /proc fds), backslash-free patterns"

requirements-completed: [LCYC-01]

coverage:
  - id: D1
    description: "Pinned v0.1.6-pre identity gate + four local Dart gate suites green on the real 2.6 dylib (api_freeze, full suite with 29-entry post-dispose StateError group, failure-injection 9/9, isolated 1000-cycle soak with RSS < 64 MiB)"
    requirement: LCYC-01
    verification:
      - kind: other
        ref: "command: bash tools/pinned_bundle_identity.sh windows-x64 → PINNED-IDENTITY tag=v0.1.6-pre … manifest=ok libs=44 libmpv_sha256=387bda7e… exit 0 (evidence/t0-local-gates.log:2)"
        status: pass
      - kind: unit
        ref: "command: dart test test/api_freeze_test.dart → All tests passed! exit 0 (t0-local-gates.log T0.4a)"
        status: pass
      - kind: unit
        ref: "command: dart test (full suite) → 170 passed, 2 skipped (lifecycle tag), exit 0 (t0-local-gates.log T0.4b)"
        status: pass
      - kind: unit
        ref: "command: dart test test/failure_injection_test.dart → +9 All tests passed! exit 0 (t0-local-gates.log T0.4c)"
        status: pass
      - kind: unit
        ref: "command: dart test test/lifecycle_test.dart -t lifecycle --run-skipped → +1 All tests passed! exit 0, isolated process (t0-local-gates.log T0.5)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Golden runner rebuilt from current plugin sources (MSVC /W4 /WX, 13 tests) and all 13 renderer tests byte-collide the frozen fixtures: 13× rc=0, ALL rc=0 (SC1 local side; W9 stale-binary rule honored)"
    requirement: LCYC-01
    verification:
      - kind: other
        ref: "command: cmd //c build/phase24/goldens/build_all.bat → 13× BUILT, BUILD_DONE rc=0 (evidence/t0-golden-run.log T0.2)"
        status: pass
      - kind: other
        ref: "command: bash build/phase24/goldens/run_all.sh → 13 rc=0 lines, ALL rc=0 (t0-golden-run.log T0.3)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Re-freeze manifest golden-freeze-24.sha256 pins all 15 files (harness + 5 golden .cc + 9 fixtures), sha256sum -c 15/15 OK, git double-zero gate holds (regenerations = 0); 4/5 rows shared with golden-freeze-17 byte-identical — the harness row exception is diagnosed and ledgered as GAP-H1 (reviewed post-freeze change d8f3009, not a rebase regression)"
    requirement: LCYC-01
    verification:
      - kind: other
        ref: "command: sha256sum -c .planning/phases/24-lcyc/evidence/golden-freeze-24.sha256 → 15× ': OK'"
        status: pass
      - kind: other
        ref: "command: git diff c51ab53^ -- native/tests/ (empty) + git status --porcelain -- native/tests/ (empty) → native-tests-clean"
        status: pass
      - kind: other
        ref: "command: grep -cF -f golden-freeze-17.rows golden-freeze-24.sha256 → 4 (GAP-H1 documents the 5th row)"
        status: pass
    human_judgment: false
  - id: D4
    description: "One same-sha hosted CI pass of three workflows on 04392c9: flutter-plugin SUCCESS (PINNED-IDENTITY windows libs=44 / linux libs=35, INT-1/INT-2 pinned-only green, 36 tests passed ×3 zero-skip), macos-route SUCCESS (ROUTE-SC2 pixel=proven), native-verify 12/13 jobs green (windows+linux BACKEND-MATRIX ok=3 each, six verify targets incl. macOS golden suites) — macOS integration-test cell infra-cancelled ×2 (GAP-H2), macOS matrix row absent"
    requirement: LCYC-01
    verification:
      - kind: other
        ref: "evidence/ci-runs.txt: 3× workflow= rows, distinct sha count=1, all headSha == dispatch-time HEAD"
        status: pass
      - kind: other
        ref: "evidence/ci-runs.txt: BACKEND-MATRIX-SUMMARY platform=windows cells=3 ok=3 + platform=linux cells=3 ok=3; platform=macos ABSENT (GAP-H2 infra cancel)"
        status: pass
    human_judgment: true
    rationale: "The macOS integration-test cell never ran (hosted-runner infra cancellation ×2, runner never provisioned). Whether to re-attempt after infra recovery and how to weigh 12/13 green is a user/VERIFICATION disposition — executor escalation rule stopped retries and the gap is recorded, not masked."
  - id: D5
    description: "SC5 dual-renderer shader-cache evidence at the minimal authorized form: gpu-next behavioral side (render_d3d11_smoke_cache OK, two-pass contract, cache_load_obj hits=4) + gpu log side (render_d3d11_smoke_gpu OK + v0.1.6-pre release-run gpu variant PASS + patch-0003 context-layer argument)"
    requirement: LCYC-01
    verification:
      - kind: other
        ref: "evidence/ci-runs.txt: render_d3d11_smoke_cache OK 0.78s + pass 2 cache hits = 4 (native-verify windows verify job 141971257443)"
        status: pass
      - kind: other
        ref: "evidence/sc5-shader-cache.md: release run 46348453507 gpu variant [smoke] active renderer: gpu → non-black 1.0000 → PASS"
        status: pass
    human_judgment: false
  - id: D6
    description: "W10 macOS first-run cell vintage closure — cell infra-cancelled; compensated by flutter-plugin macos-15 job consuming the pinned v0.1.6-pre macos-arm64 dylib under MPV_KIT_REQUIRE_LIBMPV=1 (36 tests passed) + macos-route head-green; the exact first-run integration cell remains PENDING hosted-infra"
    requirement: LCYC-01
    verification:
      - kind: other
        ref: "evidence/ci-runs.txt flutter-plugin macos-15 section: MPV_KIT_LIBMPV_PATH=.../v0.1.6-pre/macos-arm64/lib/libmpv.2.dylib, 36 tests passed"
        status: pass
      - kind: other
        ref: "evidence/expected-differences.md GAP-H2: macOS integration-test cell PENDING hosted-infra (open)"
        status: unknown
    human_judgment: true
    rationale: "The originally-planned first-run cell evidence does not exist (infra cancellation ×2). Partial compensation is recorded; completing the cell needs an infra-recovery rerun — a user/verification decision."

# Metrics
duration: 4h 15m wall (T0 ~30 min active + CI waits + user-side attempt-2 rerun)
completed: 2026-12-01
status: complete
actuals:
  tokens: 38000
  tasks: 3
  commits: 0
plan_head_before: 04392c9e98d75db87a384775d9bdd094030ae5dc
plan_head_after: 04392c9e98d75db87a384775d9bdd094030ae5dc
commits: 0
---

# Phase 24 Plan 01: LCYC-01 Golden 冻结零改动基线重验 Summary

**真 2.6 dylib 本地基线全绿（身份门 + 13/13 golden 字节对撞 + 四组 Dart 门禁）+ 15 文件再冻结清单（重新生成数 = 0）+ 同 sha CI 三 workflow 派发（flutter-plugin/macos-route 绿，native-verify 12/13 绿、macOS cell 感染 hosted-runner 基础设施故障 ×2 记为开放缺口）**

## Performance

- **Duration:** 4h 15m wall (2026-11-30T13:48:42Z → 18:04:08Z; T0 active ~30 min, remainder CI wall-clock + the user-driven attempt-2 rerun)
- **Started:** 2026-11-30T13:48:42Z
- **Completed:** 2026-11-30T18:04:08Z (UTC; local 2026-12-01)
- **Tasks:** 3 (Task 1 tracer verified end-to-end; Task 2 manifest; Task 3 push-gated CI close-out)
- **Files modified:** 0 tracked (9 local evidence/tooling files created, all gitignored by design)

## Accomplishments

- T0 baseline on the pinned real 2.6 dylib fully green: six-check identity gate (`PINNED-IDENTITY tag=v0.1.6-pre target=windows-x64 stamp=match archive=match manifest=ok libs=44 libmpv_sha256=387bda7e…`, exit 0), fresh `build/phase24` MSVC /W4 /WX rebuild of 13 renderer tests with 13×rc=0 / `ALL rc=0` against the frozen fixtures (SC1 local side, W9 stale-binary rule honored), and all four Dart gates green (api_freeze; full suite 170 passed/2 expected skips with the current 29-entry post-dispose StateError group asserted as-is per W6; failure-injection 9/9; isolated-process 1000-cycle soak, RSS < 64 MiB).
- SC1 manifest side: `golden-freeze-24.sha256` — 15-file full-scope re-pin (harness + 5 golden .cc + 9 fixtures), `sha256sum -c` 15/15 OK, 2-line supersession header (supersedes golden-freeze-17 ← 14-rcc ← 14 ← 12), git double-zero gate (`git diff c51ab53^ -- native/tests/` empty + worktree clean) → **regenerations = 0**. 4/5 rows shared with the 17 manifest byte-identical; the harness row exception diagnosed to reviewed commit d8f3009 and ledgered (GAP-H1) per the plan's own mismatch protocol — fixtures untouched, protected surface untouched.
- T1 same-sha CI: pushed 5 commits fast-forward (0754bc9..04392c9) under explicit user authorization; dispatched native-verify / flutter-plugin / macos-route on that exact sha with dynamic equality (headSha == dispatch-time HEAD) verified before and after polling. flutter-plugin SUCCESS — INT-1 windows `PINNED-IDENTITY … libs=44 app_copy=same libmpv_sha256=387bda7e…` + INT-2 linux `libs=35` + `PROBE {"api":"opengl"…nonBlackRatio:1.0}` + `36 tests passed.` ×3 (zero-skip); macos-route SUCCESS — `ROUTE-IDENTITY backend=vulkan … via MoltenVK`, `ROUTE-SC2 pixel=proven channel=toImage`; native-verify 12/13 green — windows integration `BACKEND-MATRIX-SUMMARY cells=3 ok=3`, linux `cells=3 ok=3`, six verify targets all green including macOS golden suites, `render_d3d11_smoke`/`_gpu`/`_cache` all OK with the two-pass cache contract (`pass 2 cache hits (cache_load_obj, size > 0) = 4`).
- SC5 dual-renderer shader-cache evidence written at the minimal authorized form (gpu-next behavioral + gpu log side incl. the v0.1.6-pre release-run three-variant loop with the gpu variant PASS); W8 discretion record filed.
- D-03 ledger seeded: W2 (dylib vintage 387bda7e/0.42.0 vs band e63ccc2a), W6 (StateError 29 vs 31 — IN-02, do not re-add guards), W9 (fresh phase24 binaries only), W8 (SC5 evidence-form discretion), W10 (macOS first-run cell pending infra, compensated evidence recorded), GAP-H1 (17-manifest harness row stale), GAP-H2 (macOS infra cancellation).

## Task Commits

Each task's outputs were committed per protocol assessment — **all three tasks produced exclusively gitignored local evidence** (working-tree `.gitignore` ignores `build/` and `.planning/`), so per the 23-01 "零 commit 落实" precedent and the executor's no-force-add rule, commits are **skipped** (documented, not failed):

1. **Task 1: 真 2.6 dylib 端到端基线证明** - skipped (all outputs gitignored: `build/phase24/goldens/*`, `evidence/t0-*.log`, `expected-differences.md`)
2. **Task 2: golden-freeze-24.sha256 再冻结清单** - skipped (`.planning/phases/24-lcyc/evidence/golden-freeze-24.sha256` gitignored)
3. **Task 3: T1 hosted CI 同 sha 三 workflow + SC2/SC5 证据收口** - skipped (`ci-runs.txt`, `sc5-shader-cache.md` gitignored); the task's push itself was user-authorized and executed separately from commits

**Plan metadata:** doc commit attempted via SDK — recorded below (expected skip: paths gitignored).

_Measured (plan_head_before ledger): `git rev-list --count 04392c9..HEAD` = 0 — legitimate: this plan is evidence/docs-only; no tracked file was modified (protected read-only surface untouched: `packages/mpv_kit_video/src/**`, `native/tests/**`, `bindings.dart` — zero changes)._

## Files Created/Modified

- `.planning/phases/24-lcyc/evidence/golden-freeze-24.sha256` - 15-file re-freeze manifest (supersedes 17; GAP-H1 header note)
- `.planning/phases/24-lcyc/evidence/t0-local-gates.log` - never-overwrite T0 Dart/identity gate log (4× "All tests passed")
- `.planning/phases/24-lcyc/evidence/t0-golden-run.log` - never-overwrite golden runner build+run log (BUILD_DONE rc=0, ALL rc=0)
- `.planning/phases/24-lcyc/evidence/ci-runs.txt` - never-overwrite CI ledger: authorization header, 3× workflow= rows (distinct sha=1), matrix/smoke/PINNED/ROUTE evidence lines, GAP rows
- `.planning/phases/24-lcyc/evidence/sc5-shader-cache.md` - SC5 dual-renderer evidence (gpu-next behavioral + gpu log side)
- `.planning/phases/24-lcyc/evidence/expected-differences.md` - D-03 ledger: W2/W6/W9/W8/W10 + GAP-H1/GAP-H2
- `build/phase24/goldens/{build_all.bat,run_all.sh}` - phase17 runner copies, one line changed each (CRLF preserved in the .bat), gitignored by design

## Decisions Made

- GAP-H1 disposition: keep the truthful 15-row manifest with an exception-carrying header rather than asserting 5/5; supersede golden-freeze-17. User accepted at push authorization.
- GAP-H2 disposition: two consecutive infra cancellations triggered the retry escalation rule — retries stopped inside this plan; the gap is a STATE blocker for VERIFICATION, not a silent completion or an unauthorized retry loop.
- Evidence locality: all plan outputs are deliberately gitignored local artifacts (`.planning/`, `build/`), matching the 23-01 precedent; zero production commits (docs-only plan).
- SC5 evidence form: minimal form (gpu-next behavioral + gpu log side), protected read-only surface respected; behavioral gpu-cache assertion ownership moves to Phase 26.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking, command-shape] Windows spawn-path adaptations for the plan's verify one-liners**
- **Found during:** Task 1 (runner prep) and Task 2 (manifest verify)
- **Issue:** Git Bash sed halves `\\` and strips CRLF (the documented #4254 spawn trap) — the one-line `phase17→phase24` edit initially failed and would have shipped an LF-only .bat; `grep -cF -f <(…)` fails on this machine (`grep` is ugrep, cannot read `/proc` fds)
- **Fix:** re-copied with `sed -b -i` and a backslash-free pattern (CR count verified 51, diff vs phase17 original exactly the one OUT line); shared-row compare via a real temp file (`.planning/tmp/golden-freeze-17.rows`) — semantics identical to the plan's command
- **Files modified:** build/phase24/goldens/build_all.bat (method only), .planning/tmp/golden-freeze-17.rows (helper)
- **Verification:** on-disk byte diff = 1 line (CRLF preserved); ledger counts unchanged in meaning
- **Committed in:** n/a (gitignored local files)

**2. [Plan-vs-reality, documented per the plan's own mismatch rule] Task 2 shared-row expectation 5 → 4 (GAP-H1)**
- **Found during:** Task 2
- **Issue:** the plan asserted all 5 rows shared with golden-freeze-17 would be byte-identical; `renderer_harness.h` hashes `e332bcee…` vs the 17-pin `4dd9194e…`
- **Diagnosis:** drift source = reviewed commit d8f3009 (2026-11-03, release 0.1.0-dev.8, AFTER the 17 freeze archive 5f9a928) which grew `FakeInterop::RetainFrame` a `Frame*` parameter; the rebase window itself is clean (c51ab53's 0.43-dev migration renamed back by 9299dd7; HEAD harness blob == c51ab53^ blob `8a454bb`)
- **Fix:** no regeneration (frozen set untouched); truthful manifest header + GAP-H1 ledger entry; reported to user at the push checkpoint and accepted
- **Files modified:** golden-freeze-24.sha256 (header truth), expected-differences.md (GAP-H1)
- **Verification:** blob chain 5f9a928:0a27dba → c51ab53^:8a454bb → HEAD:8a454bb; double-zero gate green
- **Committed in:** n/a (gitignored)

---

**Total deviations:** 2 auto-handled (1 command-shape fix, 1 plan-authoring gap ledgered and user-accepted) + 1 environment event (GAP-H2, below).
**Impact on plan:** LCYC-01 substantively proven; the only unverifiable-by-automation surface is the macOS integration-test cell (infra, not test, failure).

## Issues Encountered

- **GAP-H2 (open, recorded as STATE blocker):** native-verify's macOS integration-test job was cancelled twice by the hosted runner pool (attempt-2 job 141971256224: `runner_name=""`, `steps=0`, 15:44:42Z→15:59:43Z; attempt-1 same signature). The run's conclusion is `failure` and is recorded truthfully in ci-runs.txt — 12/13 jobs green on sha 04392c9 (all six verify targets incl. macOS goldens, sanitizers, coverage, patch-drift, hwdec-samples, windows+linux integration matrices ok=3). The macOS `BACKEND-MATRIX-SUMMARY` row and the W10 first-run v0.1.6-pre consumption cell are PENDING hosted-infra. Compensation recorded: flutter-plugin's macos-15 job consumed the pinned v0.1.6-pre macos-arm64 dylib strictly (`36 tests passed`), and macos-route is head-green (`ROUTE-SC2 pixel=proven`). Matches the known "macOS 仅 hosted VM" limitation in PROJECT.md.
- native-verify was re-run once (attempt 2) on the user's side after the attempt-1 failure; per the escalation rule no further retries were made.

## Known Stubs

None — no code was written by this plan; all deliverables are evidence artifacts. The macOS cell gap is carried as an open blocker (not a stub and not silently closed).

## Authentication Gates

None — gh was pre-authenticated (TATboy210, workflow scope).

## User Setup Required

None — no external service configuration required.

## Next Phase Readiness

- **24-02 (RTX real-machine wave) is ready to run**: all its inputs exist — T0 identity + local gates green, SC1 local + CI-meson sides green (regenerations = 0), SC4 local gates green on the real 2.6 dylib, SC2 windows/linux CI matrix rows green, SC5 dual-side evidence filed, D-03 ledger (W2/W6/W9 + GAP-H1) in place for the band comparison.
- **Open item carried for Phase 24 VERIFICATION:** GAP-H2 — macOS integration-test cell (BACKEND-MATRIX platform=macos + W10 first-run v0.1.6-pre evidence) pending hosted-runner infra recovery; disposition (re-attempt vs accept 12/13 + compensation) is a user decision, presented via VERIFICATION.md per D-03.
- Uncommitted local example deltas (`example/lib/main.dart`, `example/pubspec.yaml`, untracked `debug_*.dart`) remain local-only per the user's authorization; they are NOT part of any pushed commit.

---
*Phase: 24-lcyc*
*Completed: 2026-12-01*
