---
phase: 29-bugcln
plan: 02
subsystem: video-renderer
tags: [bugcln, surgical-fix, pickbackbuffer, golden-gate, refreeze, tracer, protected-surface]
requires:
  - .planning/phases/29-bugcln/29-TRIAGE.md (C-#4 row, USER-LOCKED)
  - .planning/codebase/CONCERNS.md (Top-5 action 4, the verbatim prescribed fix)
  - .planning/phases/24-lcyc/evidence/golden-freeze-24.sha256 (superseded baseline)
provides:
  - "C-#4 fixed: PickBackBuffer exhausted-ring `return -1` sentinel + RenderOnce SkipFrame/kFailed degradation (packages/mpv_kit_video/src/video_renderer.cc)"
  - "Ring-exhaustion fault scenario `fallback-ring-exhaustion-skips-frame` (fault_test, 8 scenarios) with additive golden section"
  - ".planning/phases/29-bugcln/evidence/golden-freeze-29.sha256 (supersession manifest, local-only evidence dir)"
affects:
  - 29-03..29-05 (D-01 pattern proven end-to-end on the protected surface; fault.txt re-freeze precedent)
tech-stack:
  added: []
  patterns:
    - "surgical fix + full Phase 24 LCYC golden gate re-run (build_all.bat /W4 /WX rebuild + run_all.sh 13 suites + sha256 freeze manifest + Dart gates)"
    - "test-side white-box seam: access-flipped header read in ONE test TU + mutex-ordered ring poke + render-thread heal hook (MakeRenderer EventFn) — no product-code seam, renderer_harness.h byte-identical"
key-files:
  created:
    - .planning/phases/29-bugcln/evidence/golden-freeze-29.sha256 (local-only, NOT committed per evidence-dir convention)
  modified:
    - packages/mpv_kit_video/src/video_renderer.cc
    - native/tests/video_renderer_fault_test.cc
    - native/tests/golden/fault.txt
decisions:
  - "Exhaustion degrade wording fixed as `ring exhausted` (sibling error-trail style: `SkipFrame(); *error = ...; return RenderResult::kFailed;`), placed after the resize block and BEFORE the pipelined Wait so a negative sentinel can never reach a slot-indexed backend call (Wait(-1)/FrameFor(-1)/Render(-1))"
  - "Flagged assumption RESOLVED — no injection knob exists: the ring invariant is structural (7 state markers for 8 images on the full ring; the fallback ring never sets a waiting frame), so exhaustion is unreachable via the public API; the seam went into the TEST FILE (video_renderer_fault_test.cc), not renderer_harness.h — the harness stays byte-identical to the freeze row"
  - "Heal rides the render thread (EventFn hook fires on the degradation's own event and disarms), so the golden recovery never races the 100 ms backoff; scenario registered LAST so a leaked arm cannot reach another scenario"
  - "fault.txt committed together with Task 2's fault_test.cc as one atomic green unit (plan listed the fixture under Task 3's files); Task 3's remaining artifact (manifest) is local-only per the plan's own instruction — Task 3 therefore has no code commit, only the gate + manifest"
  - "Hardware-tier decision: NO RTX hardware session for this fix — the degrade path sits in RenderOnce's failure family, which the golden suite observes end-to-end (fault_test drives the real video_renderer.cc through the fake libmpv); recorded per PATTERNS either-way rule"
metrics:
  duration: ~20m wall (12:55–13:15 UTC 2026-12-03)
  completed: 2026-12-03
  tasks: 3
status: complete
actuals:
  tokens: ~6000   # chars/4 over the realized diff: my 3-file diff 11788 B + manifest 2956 B + this SUMMARY; plan estimate 82000 also budgeted the edge-probe and multi-iteration native build loops that the pre-read analysis made unnecessary (trace derived on paper, golden matched on the first run)
  tasks: 3
  commits: 2      # MEASURED at SUMMARY write: rev-list 3db7638..HEAD; the docs(29-02) commit carrying this SUMMARY follows separately and is reported in the completion output
commits: 2
plan_head_before: 3db76389cbe7fe6c5b8079221a15de0c70a7fb7a
plan_head_after: 5b63164 (last task commit at SUMMARY write; docs commit follows)
---

# Phase 29 Plan 02: #4 PickBackBuffer Surgical Fix (W2 Tracer) Summary

**One-liner:** Exhausted-ring degradation for the #4 defect — PickBackBuffer returns a `-1` sentinel instead of release-handing out the busy displayed buffer, RenderOnce joins the sibling failure family (SkipFrame + `render_error` "ring exhausted" + backoff), proven by a deterministic ring-exhaustion fault scenario with zero image violations, under a full 13-suite golden gate and a documented fault.txt re-freeze (supersession manifest, 14/15 rows byte-identical).

## Baseline Precondition (Task 1 `<precondition>`)

`bash build/phase24/goldens/run_all.sh` **rc=0, 13 suites, `ALL rc=0`** recorded at 12:55 UTC 2026-12-03 BEFORE any edit.

## Task Results

| Task | Name | Commit | Result |
| ---- | ---- | ------ | ------ |
| 1 | Surgical fix — PickBackBuffer sentinel + RenderOnce degrade | 21104de | DONE — `assert(false); return 0;` (581-582) replaced by commented `return -1;` (exhausted ring = dropped frame, never a busy buffer); RenderOnce `back < 0` branch joins the sibling style at 860-865 (`SkipFrame()` first — vo_libmpv frame-consumption contract kept — `*error = "ring exhausted"`, `RenderResult::kFailed`); explanatory comment block above the scan loop preserved byte-identical |
| 2 | Ring-exhaustion fault scenario (D-02 evidence) | 5b63164 | DONE — `fallback-ring-exhaustion-skips-frame` registered 8th; reaches the real 8K fallback ring via `alloc_fail_first = 1` (full ring 8 fails once, fallback ring 5 succeeds — NOT `alloc_fail_width`, which would fail the fallback allocation too); trace proves skip + ONE `event render_error ring exhausted` + no `render buf=` line on the exhausted frame + zero `golden::Images()` violations (auto-checked in main for every scenario) + backoff retry renders + `recovered` + compositor takes the next frame; `GOLDEN ok scenarios=8` rc=0 run TWICE; fault.txt purely additive (+32 / -0) |
| 3 | Full golden gate + deliberate re-freeze | (no code commit — see Deviations #1) | DONE — build_all.bat 13x BUILT rc=0 (no /WX fallbacks); run_all.sh 13x rc=0 `ALL rc=0` (/tmp/gate-29-02.log); `dart test test/api_freeze_test.dart` exit 0; `dart test test/mpv_test.dart` exit 0 (+28 All tests passed); golden-freeze-29.sha256 = full-scope re-pin of the same 15-file set, supersession header names the changed rows + reason, `sha256sum -c` 15x `: OK` exit 0, row-scope diff vs freeze-24 EMPTY, 14/15 rows byte-identical (only fault.txt: fa72689e→d31f2498) |

## Architecture Zero-Touch Proof (D-01, recorded per plan)

- Every video_renderer.cc hunk sits inside the gated region: old-start lines **581** (PickBackBuffer fallback) and **852** (RenderOnce insert) — `[560, 880]` gate exit 0.
- `git diff 59197f8 -- packages/mpv_kit_video/src` touches **only** video_renderer.cc; **render_backend.h / mpv_api.h / video_renderer.h diff = 0 lines** (interface shapes, lifecycle semantics, method-channel contract untouched).
- Ring invariants untouched — one rule changed (the exhausted-ring REACTION): the invariant comment ("Never the frame being displayed, …") above the scan loop is preserved verbatim; ring_size_/quarantine arithmetic (video_renderer.cc:325-329) byte-identical.
- Nearest-architecture distances: the sentinel return sits ~90 lines below the RenderBackend virtual boundary usage in RenderOnce; no virtual, header, or channel shape appears in any hunk.
- renderer_harness.h: **byte-identical to the freeze-24 row** (hash e332bc… matches) — the seam lives entirely in the fault-test TU.

## The Test-Side Seam (flagged-assumption resolution, recorded per plan)

The plan's FLAGGED ASSUMPTION (harness knob to force ring exhaustion) resolved to **no knob exists**: the invariant is structural — full ring 8 has at most 7 distinct busy markers (front, queued, in use, quarantine×4); fallback ring 5 has at most 4 (ready_depth_=1 never sets queued_). Exhaustion is unreachable through the public API by construction, so the scenario must break the invariant deliberately. The minimal seam is **test-side only**, in `video_renderer_fault_test.cc`:

- The TU reads `video_renderer.h` once with access control disabled (`#define private public` scoped around one include; standard headers are pre-included unflipped so only the renderer's own private section opens; mpv_api.h/render_backend.h declare no private members). MSVC keeps declaration-order member layout, and the golden suite runs the poked code end-to-end.
- `ExhaustFallbackRing` pins queued_=1, in_use_=2, quarantine_[0..1]={3,4} under the renderer's own mutex, keeping the real front (slot 0) — the exact buffer the pre-fix code handed out.
- Preconditions asserted in-scenario (allocs ring=5 ok; ring_size_==5; quarantine_count_==2) before the poke; a wrong ring fails the scenario loudly instead of poking garbage.
- The heal (`ArmRingHeal`/`HealRingIfArmed`) restores the snapshotted ring on the RENDER THREAD — MakeRenderer's EventFn fires it on the degradation's own event and disarms — so the recovery the golden shows cannot lose a race against the 100 ms backoff. Scenario registered LAST so a leaked arm cannot reach any other scenario.

## Verification Record

- Task 1 `<automated>`: **exit 0** post-fix (sentinel count 1 ≥ 1; `assert(false` count 0; hunks @581/@852 within [560,880]; git-capture `|| exit 1` proven live — the gate failed pre-fix exactly as its fails_when predicts). `[VALIDATED: bash -n exit 0]`.
- Task 2 `<automated>`: **exit 0** (scenario-name line count 15 ≥ 15; `ring-exhaust` present). `[VALIDATED: bash -n exit 0]`.
- Task 3 `<automated>`: **exit 0** composite re-run (gate=0 with `ALL rc=0`, freeze=0 with 15/15 OK). `[VALIDATED: bash -n exit 0; gate semantics proven in Phase 24]`.
- Golden fixture authored by derivation from video_renderer.cc first, then verified against the real binary — matched on the FIRST run; second run green (determinism).
- Dart gates: api_freeze_test + mpv_test both `All tests passed` exit 0.
- msync: fault_test rebuild uses the exact golden-gate flags (cl /W4 /WX /std:c++17, build_all.bat toolchain, VS 2026 vcvars 14.44); video_renderer.cc standalone /W4 /WX compile rc=0 at Task 1 before expansion.

## Hardware-Tier Decision (PATTERNS either-way rule)

No RTX hardware session invoked: the fix touches RenderOnce's failure family — a runtime path the golden suite DOES observe (the fault test drives the real renderer through the fake libmpv and pins the exact degrade trace; the vo_libmpv frame-consumption contract (T-29-05) is covered by SkipFrame's render call + ReportSwaps(1) and the scenario's survival/recovery assertion). Recorded per the phase rule even though no fix-specific hardware gap exists.

## Deviations from Plan

**1. [Task-boundary] fault.txt committed in Task 2's commit, not Task 3's.**
- **Found during:** Task 2.
- **Issue:** the plan's Task 2 `<action>` updates fault.txt and its acceptance criteria require the additive fixture lines, while Task 3's `<files>` lists fault.txt; committing the fixture only at Task 3 would leave Task 2's commit red (test binary fails against a fixture without the new section).
- **Fix:** fault_test.cc + fault.txt committed together at 5b63164 as one atomic green unit; Task 3's remaining artifact (golden-freeze-29.sha256) is local-only evidence per the plan's own instruction, so Task 3 produced no code commit — its gate evidence lives here and in /tmp/gate-29-02.log.
- **Files modified:** native/tests/golden/fault.txt (committed 5b63164 instead of the Task 3 commit).

**2. [Rule 3 - unblocking] Task 2 trigger knob corrected during authoring.**
- **Found during:** Task 2 scenario design.
- **Issue:** the plan's natural-path wording ("quarantine covering every free slot on the 8K fallback ring") plus the CONCERNS citation led first to `alloc_fail_width`, which also fails the fallback-ring allocation — that knob can never reach the fallback ring.
- **Fix:** `alloc_fail_first = 1` (full ring 8 fails once, fallback ring 5 succeeds — the real 8K fallback path), then the seam pins the free slots. No product change; scenario comment records the reasoning.
- **Files modified:** native/tests/video_renderer_fault_test.cc only.

**3. [Environment] gsd_run/gsd-tools unavailable in this shell** — STATE.md/ROADMAP.md verb updates skipped, following the 29-01 precedent (documented there as the same skip); this SUMMARY is the completion record and the final docs commit follows the repo's `docs(29-0x)` convention.

## Auth Gates

None occurred.

## Known Stubs

None — no placeholder/TODO/mock data paths were introduced; the degrade branch is production error handling and the seam is a fully functional test mechanism.

## Threat Model Check

- T-29-03 (fixture/manifest tampering): mitigated as planned — refreeze is deliberate, supersession header names the single changed row + reason, full-scope re-pin with empty row-scope diff, 13-suite gate green BEFORE the refreeze, non-additive fault.txt diff would have stopped the task (proven 0 deletions).
- T-29-04 (busy-buffer handout): closed by the fix itself; zero image violations asserted by the scenario; golden gate proves no regression across all 13 suites.
- T-29-05 (vo_libmpv contract): SkipFrame issues the render call + swap; the scenario's survival assertions (retry renders, `recovered`, compositor acquire) prove mpv advances.
- No new security-relevant surface outside the plan's register.

## Self-Check: PASSED

- Files: video_renderer.cc (committed 21104de), video_renderer_fault_test.cc + fault.txt (committed 5b63164), evidence/golden-freeze-29.sha256 (on disk, 15/15 OK) — all FOUND.
- Commits 21104de and 5b63164 are ancestors of HEAD — FOUND.
- RESULT: Self-Check PASSED.
