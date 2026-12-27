---
phase: 35-perf
plan: 02
subsystem: PERF-03 deletion close-out + re-green gates
tags: [perf, dead-code, visibleForTesting, api-freeze, re-green-gates, golden, zero-deletion]
requires:
  - "35-TRIAGE.md LOCKED ledger (user ruling 2026-12-18 「照单锁定（推荐）」 — the only deletion authorization, list EMPTY)"
  - "35-DECISIONS.md D35-3 (L3 annotation route — this plan is its execution half)"
  - "29-TRIAGE §3 (:126/:134/:136 — execution authority / mechanical consequence / late-finding precedent shapes)"
  - "34-07 Task 3 (four-gate command chain precedent, extended to three packages)"
provides:
  - "L3 landed: @visibleForTesting on ThumbnailProgress.advance/cancelOne/copyWith (commit 4f6b270) — zero deletion, zero API change, zero dependency change (meta already direct dep); member-name set byte-identical (api_freeze ×2 zero drift)"
  - "35-TRIAGE §3.0 zero-deletion execution record (Executed by / and nothing else / no deletions — locked list empty) + §3.1 four-gate evidence + hosted pending(push-gate) handover"
  - "PERF-03 re-green: analyzer --fatal-infos × 3 packages rc=0; tests 333(+17 skipped)/107/27; integration local leg real plugin+playback rc=0 (vulkan gpu-next RTX 4060, SOAK 30 resize/0 errors/0 device lost); golden run-only ALL rc=0 + sha256 15 rows OK"
  - "35-VALIDATION PERF-03 row green; 35-03/35-04 can take over on the re-greened tree"
affects:
  - "35-03 (consumes L5/L9/L10/L12 candidate-source flags from the same locked ledger; surgical mpv_kit_video rows + fault-injection + golden re-verify)"
  - "35-04 (hosted legs re-check after push = PERF-03 closure condition; final-tree golden re-verify)"
tech-stack:
  added: []
  patterns:
    - "named-gate protocol: environmental pre-existing failure excluded from pass criteria, single-run result recorded as-is (dispose_probe = WINDOWS #16 baseline, D35-5 owner 32-01)"
    - "empty-locked-list execution = zero-deletion lawful close; gates still run as tree-state proof (not ritual) — 34-period zero-change-reverify ruling continued"
key-files:
  created:
    - .planning/phases/35-perf/35-02-SUMMARY.md
  modified:
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart
    - .planning/phases/35-perf/35-TRIAGE.md
    - .planning/phases/35-perf/35-DECISIONS.md
    - .planning/phases/35-perf/35-VALIDATION.md
decisions:
  - "Task 2 zero-deletion branch taken as LOCKED: deletion-candidate table EMPTY (readTarGz falsified — already deleted in 29-05; L3 = annotation route per D35-3); gates run anyway as tree-state proof"
  - "Annotation form = anime4k.dart:163 seam precedent (doc line + @visibleForTesting + signature); doc line carries D35-3/34-REVIEW L3 provenance and the analyzer-signal promise"
metrics:
  duration: ~15min (single dispatch run, no checkpoints — autonomous plan)
  completed: 2026-12-18
  tasks: 3
  files: 5
status: complete
actuals:
  tokens: 9000
  tasks: 3
  commits: 3   # 4f6b270 annotation, 0218884 gate evidence/docs, closeout (this commit)
plan_head_before: 4d816cfba6a040a292f4aaf840c2d7d7669f3295
---

# Phase 35 Plan 02: PERF-03 Deletion Close-out + Re-green Gates Summary

L3 @visibleForTesting annotation landed (zero deletion / zero API / zero dependency) + locked empty deletion ledger closed out + PERF-03 re-green four gates all green with dispose_probe named-exclusion and hosted-legs pending(push-gate) honestly disclosed.

## What Was Built

### Task 1 — L3 annotation route (D35-3 execution half)

`packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart` (+11 lines, commit `4f6b270`):
- `@visibleForTesting` on `ThumbnailProgress.advance` / `cancelOne` / `copyWith` (the :207-223 face), each with a doc line: test-only surface per 35-DECISIONS D35-3 (34-REVIEW L3) — production-zero-consumption, future production use gets an analyzer signal (`invalid_use_of_visible_for_testing_member`).
- Added `import 'package:meta/meta.dart';` (absent in this file; meta ^1.19.0 already a direct dep at pubspec.yaml:17 — zero dependency change; import ordering matches thumbnail_engine.dart/thumbnail_compat.dart siblings).
- Verification: `grep -c "@visibleForTesting"` = 3; `dart analyze --fatal-infos` No issues found (test/ same-package consumption legal — thumbnail_cache_test.dart:153-168 consumer untouched); `dart test test/thumbnail_cache_test.dart` +36 All passed; `dart test test/api_freeze_test.dart` +1 All passed — `_seams`/`_extensionSeamsPhase32`/`_baseline` byte-untouched, member-name set zero drift.
- Doc backfill: 35-DECISIONS.md EXECUTION NOTE D35-3 (dated, ruling line unchanged — monotonic audit trail); 35-TRIAGE §2.4 L3 row disposition → 「注解已执行（35-02 Task 1, commit `4f6b270`）」.

### Task 2 — locked-row deletion: zero-deletion branch (lawful close)

Locked list is EMPTY (user ruling 「照单锁定（推荐）」, 2026-12-18): the only deletion-shaped near-miss `readTarGz` was FALSIFIED at ledger time (already deleted in plan 29-05), and the one production-zero-consumption face (L3) went the annotation route instead of deletion. Per-row pre-deletion re-verification N/A (zero rows); lock-time HEAD `d556bfe` → execution HEAD `4f6b270` moved only via this plan's Task 1 annotation commit (1 file, 11 insertions, 0 deletions) — the deletion set cannot have gone stale.

Recorded at **35-TRIAGE §3.0**: Executed by + start HEAD `4d816cf` + Authority = LOCKED answer verbatim + **and nothing else**; "no deletions — locked list empty"; mechanical consequences none (29-TRIAGE :134 form — nothing to disclose); late-finding discipline armed (:136 form — analyzer surfaced zero unused warnings during execution, no post-lock dead symbol found). No candidates invented.

### Task 3 — PERF-03 re-green four gates (each run once; logs `.planning/tmp/35-perf/gates-3502/`, gitignored)

| gate | result |
|------|--------|
| analyzer --fatal-infos × 3 packages | mpv_kit / mpv_kit_video / mpv_kit_libs all rc=0 "No issues found!" |
| three-package tests | mpv_kit `+333 ~17` (explicit 24-file list, dispose_probe excluded) / mpv_kit_video `+107` / mpv_kit_libs `+27` — all rc=0 |
| integration local leg | `flutter test integration_test/real_plugin_test.dart -d windows` rc=0 — real plugin, real playback, hook-built v0.1.9 libmpv (MPV_KIT_LIBMPV_PATH convention per 34-07); INTEGRATION `{"libmpvApi":"2.6","mpvVersion":"mpv v0.42.0","backend":"vulkan","reason":"vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU","elapsedMs":211,"fps":30.0}`; SOAK `{"resizeEvents":30,"cycles":10,"renderErrors":0,"deviceLost":0}` |
| golden run-only | `bash build/phase24/goldens/run_all.sh` last line **ALL rc=0**; `sha256sum -c golden-freeze-29.sha256` rc=0, **all 15 checksum rows OK** (file lines 1-2 are `#` comments, skipped by sha256sum); zero non-`: OK` output lines; build/ and native/ untouched (run-only) |
| api_freeze 2nd run (post-deletion record; deletions = 0) | mpv_kit +1, mpv_kit_video backend_api +2 — both rc=0, zero drift |

**dispose_probe named-gate (excluded from pass criteria, WINDOWS #16 既有基线 — 34-03-SUMMARY:93 protocol form):** single run, rc=1, "collected 11 C5-PROBE rows" — identical signature to the 34-01/34-02 corroborated baseline (10-11 rows, native crash cells on this Windows machine). Excluded from the pass judgment, recorded as-is; no rerun, no cherry-picking. D35-5: owner 32-01 maintainers, phase-35 action none.

**Hosted legs honest disclosure (pending, push-gate):** the three-platform hosted CI legs (real-libmpv tests + integration on linux/windows/macOS runners) were NOT run — branch unpushed (pushing is the user's authorization surface; 34-period honesty discipline: hosted legs zero-run for unpushed branches). **Handover line: hosted legs green after push = PERF-03 closure condition, re-checked at 35-04 wrap-up** (carried in 35-VALIDATION Environment-Gated note + 35-TRIAGE §3.1).

## Deviations from Plan

**1. [Rule 1 - Bug] VALIDATION PERF-03 row edit transiently merged the PERF-04 row header**
- **Found during:** Task 4 (VALIDATION backfill)
- **Issue:** the Edit's old_string included the PERF-04 row header while new_string omitted it, merging the two rows (PERF-04 header lost, row count 5→5 but cell structure corrupted)
- **Fix:** split back into two rows via exact anchor; verified `^| PERF-0` count = 5 rows × 9 cells each (PERF-01..05 intact)
- **Files modified:** .planning/phases/35-perf/35-VALIDATION.md (net effect: only the intended PERF-03 status cells)
- **Commit:** 0218884 (landed post-fix)

No other deviations — plan executed exactly as written (empty-list branch taken as LOCKED; zero product-code changes beyond the three annotation lines; zero new dependencies; golden/build/native/.github untouched).

## Known Stubs

None — the plan adds annotations and records only; no unwired data paths introduced.

## Hosted-leg handover (for 35-04)

- Push `feat/mpv-master-upgrade` (user authorization surface).
- After push: hosted CI legs (real-libmpv tests + integration, linux/windows/macOS) must go green — that completes PERF-03; 35-04 SUMMARY carries the closure line (35-VALIDATION:78 Environment-Gated note).

## Self-Check: PASSED

- thumbnail_models.dart annotation present (grep count 3, commit `4f6b270` in HEAD ancestry).
- 35-TRIAGE §3.0 "Executed by"/"and nothing else" present; §3.1 gate table present; §2.4 L3 disposition updated.
- 35-DECISIONS EXECUTION NOTE D35-3 present (ruling line unchanged).
- 35-VALIDATION PERF-03 = ✅ green; PERF-04/05 rows intact.
- All gate logs exist under `.planning/tmp/35-perf/gates-3502/` (gitignored, not committed).
- Product-face diff `4d816cf..HEAD -- packages native build .github` = exactly `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart`.
