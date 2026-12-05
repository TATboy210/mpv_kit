---
phase: 31-flke-playlist
plan: 02
subsystem: testing
tags: [flke-01, flke-02, playlist-test, real-libmpv, dispatch-scheduling, occupier-probe, removeById, evidence-line]

# Dependency graph
requires:
  - phase: 31-flke-playlist
    provides: "31-DECISIONS.md section A RULING lines (31-01): D1 t1-sync+barrier, D2 occupier=demuxer-lavf-list count=200 rounds=20, D4 default-reporter, D5 in-file, D6 whole-file, S1 native-verify-only, S2 defer-other-tests-audit"
  - phase: 25
    provides: "Player.removeById / insertAt / add and the real-libmpv scaffold of packages/mpv_kit/test/playlist_test.dart"
provides:
  - "Rewritten case `coalesced property events: removal resolves the live snapshot, not the lagging Dart cache`: three synchronous burst commands, premise asserted (Dart cache at length 1, live list [b, d, a, c]), removeById true, live list [b, d, c]"
  - "Regression `reply barrier: the burst lands before the removal and the removal still hits the target`, covering the other real schedule (burst served before the read)"
  - "FLKE-02 dispatch scheduling probe (real libmpv): P1 occupier probe with FLKE-PROBE schema flke-probe-1, and the log-only natural interleaving histogram with schema flke-natural-1"
  - "Test helper _livePlaylist: one synchronous mpv_get_property read, not the Player.playlist projection"
affects: [31-03, 31-04, 31-05, FLKE-04, FLKE-05]

# Actuals (#2632) — pairs with the plan's `estimate` (38000 tokens) to calibrate future estimates.
# Same estimateTokens scale (chars / 4 over the realized diff), never a harness token count.
actuals:
  tokens: 2819    # chars / 4 over the added + removed lines of packages/mpv_kit/test/playlist_test.dart, 5269e13..2caa78a. This SUMMARY and the STATE / ROADMAP / REQUIREMENTS bookkeeping are not counted.
  tasks: 2
  commits: 2      # MEASURED: git rev-list --count 5269e13..HEAD at SUMMARY write; task commits only — the bookkeeping commit that carries this SUMMARY follows it
commits: 2
plan_head_before: 5269e13311a35fdb161fda76720d5c85e973cc71
plan_head_after: 2caa78a108aabf1fad07460a28389d20da8ccde5

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Live-list premise reads in tests: _livePlaylist(player) is one synchronous mpv_get_property (a dispatch lock request); the Player.playlist projection is only ever waited for through _until"
    - "Occupier probe: queue N slow async property reads first so the core thread is busy, queue the burst behind them, then read synchronously; the hard assertion falls on that first read only"
    - "Tagged evidence line: print('FLKE-PROBE ${jsonEncode(evidence)}') with a fixed key order; diagnostics go to the log, never into an expect"

key-files:
  created:
    - .planning/phases/31-flke-playlist/31-02-SUMMARY.md
  modified:
    - packages/mpv_kit/test/playlist_test.dart
    - .planning/STATE.md
    - .planning/ROADMAP.md
    - .planning/REQUIREMENTS.md

key-decisions:
  - "31-02 executed RULING D1 = t1-sync+barrier: the coalesced-events case keeps its name, seed and convergence segments but sends the burst as three synchronous commands (the same loadfile commands Player.insertAt and Player.add send) and asserts its premise; the queue-order comment is replaced by misc/dispatch.c:283-286 and client.h:127-129"
  - "31-02 executed RULING D2 = occupier=demuxer-lavf-list count=200 rounds=20: the hard assertion falls only on the first synchronous read of each round (length 1 and the target id); no callback counter, no later pre-burst read"
  - "31-02 executed RULING D5 = in-file: only packages/mpv_kit/test/playlist_test.dart changed; no flke_scheduling_test.dart was created"
  - "31-02: only the P1 probe and the natural histogram carry an explicit five-minute hang cap; every other test keeps the package:test default. The cap is not a retry, a wait or a convergence mechanism"
  - "31-02: the P1 evidence line is printed in a finally block, so a failing hard assertion still leaves enqueueReadUs and occupierTotalUs in the log (the plan's concurrency assumption asks for exactly that)"
  - "31-02: FLKE-01 is complete. FLKE-02 is delivered here as its reproduction half only; the hosted macOS-leg evidence half belongs to 31-05, so the shared-ID gate kept FLKE-02 Pending in REQUIREMENTS.md"

patterns-established:
  - "Assert the premise, not the queue: a test that depends on mpv ordering states the order it needs as an explicit expect with a reason, and reads the live list instead of the projection after any await"
  - "Two schedules, two tests: the read-before-burst schedule is forced by the occupier probe, the burst-before-read schedule by a reply barrier; together they cover both real schedules without assuming a third"

requirements-completed: [FLKE-01, FLKE-02]   # verbatim copy of the plan's `requirements` field. Scope of this plan: FLKE-01 complete; FLKE-02 reproduction half only — its macOS-leg evidence is 31-05's, which is why REQUIREMENTS.md keeps FLKE-02 Pending.

# Coverage metadata (#1602) — one entry per shipped deliverable.
coverage:
  - id: D1
    description: "Rewritten coalesced-events case: three synchronous burst commands, premise asserted (Dart cache at length 1, live list [b, d, a, c]), removeById true, live list [b, d, c], projection converges; the FIFO comment is gone and both source anchors are cited"
    requirement: FLKE-01
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#PLIST-03 removeById mpv concurrency races (real libmpv) coalesced property events: removal resolves the live snapshot, not the lagging Dart cache"
        status: pass
      - kind: other
        ref: "Task 1 <automated> static gate, run as written from the repo root: exit 0 (grep -c 'dispatch queue is FIFO' = 0; misc/dispatch.c:283-286 and client.h:127-129 present)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Reply-barrier regression: un-awaited burst, await Future.wait(burst), live list asserted [b, d, a, c] before removeById and [b, d, c] after it; the projection is only waited for, never read directly after the barrier"
    requirement: FLKE-01
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-02 dispatch scheduling probe (real libmpv) reply barrier: the burst lands before the removal and the removal still hits the target"
        status: pass
    human_judgment: false
  - id: D3
    description: "P1 occupier probe and its FLKE-PROBE line (schema flke-probe-1): 200 demuxer-lavf-list reads x 20 forced rounds, hard assertion on the first synchronous read only; pre == total == 20 in each of the four local runs on this one Windows machine"
    requirement: FLKE-02
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-02 dispatch scheduling probe (real libmpv) occupier forces the synchronous read ahead of the burst"
        status: pass
      - kind: other
        ref: "log line ^FLKE-PROBE {\"schema\":\"flke-probe-1\" with forced.pre == forced.total == 20, present in 4 of 4 local runs (Task 1 verify, tracer feedback gate, Task 2 verify run 1, Task 2 verify run 2)"
        status: pass
    human_judgment: true
    rationale: "Only this one Windows machine has run the probe (4 runs, 80 forced rounds). The plan carries unresolved FLAGGED ASSUMPTIONS for this deliverable (idempotency across repeated runs, preemption beyond the occupier margin), and the occupier margin plus demuxer-lavf-list availability on hosted macOS / Linux are unverified (A2, A3, A4). No test in this plan asserts any of that; 31-04 (100 local runs) and 31-05 (hosted CI) collect the evidence."
  - id: D4
    description: "Natural interleaving histogram (log only): 100 occupier-free rounds record how long the list was when the un-aided synchronous read landed; one state assertion per round, the tally is never expected, and the FLKE-PROBE line (schema flke-natural-1) is emitted once"
    verification:
      - kind: integration
        ref: "packages/mpv_kit/test/playlist_test.dart#FLKE-02 dispatch scheduling probe (real libmpv) natural interleaving histogram (log only)"
        status: pass
      - kind: other
        ref: "log line ^FLKE-PROBE {\"schema\":\"flke-natural-1\" with k = 100 and the four counts summing to 100 (Task 2 verify run 2)"
        status: pass
    human_judgment: false

# Metrics
duration: 24 min
completed: 2026-12-05
status: complete
---

# Phase 31 Plan 02: Deterministic Playlist Tests + Occupier Scheduling Probe Summary

**The coalesced-events case now asserts its own premise through three synchronous burst commands, a reply-barrier regression covers the other real schedule, and an occupier probe (200 `demuxer-lavf-list` reads x 20 forced rounds) forces the synchronous read ahead of the burst on real libmpv and prints a `FLKE-PROBE` evidence line — test file only, zero product-code change.**

## Performance

- **Duration:** 24 min wall clock, 2026-12-05T09:07:00Z → 2026-12-05T09:30:40Z (measured just before this SUMMARY was written). It includes one transient provider interruption between Task 1's first verify run and its commit; no work was lost, the state was re-confirmed (the test file's mtime predates the verify log) and that log was kept as evidence rather than re-run.
- **Timeline (UTC):** 09:07:00 plan start · 09:17:50 Task 1 verify run 1 (26 passed) · 09:21:09 Task 1 commit `adf7528` · 09:21:42 tracer feedback gate re-run (26 passed) · 09:24:37 Task 2 verify run 1 (27 passed, 1 failed: the new histogram test's evidence print) · 09:25:55 Task 2 verify run 2 after the fix (28 passed) · 09:26:41 Task 2 commit `2caa78a`
- **Tasks:** 2
- **Files modified:** 1 tracked file, `packages/mpv_kit/test/playlist_test.dart` (+244 / −5 against `5269e13`), plus this SUMMARY and the STATE / ROADMAP / REQUIREMENTS bookkeeping.

## Accomplishments

- **Task 1 (tracer) — rewritten case + P1 occupier probe.** Commit `adf7528`.
  - `coalesced property events: removal resolves the live snapshot, not the lagging Dart cache` keeps its name, seed and convergence segments. The three un-awaited writes and the two comment lines claiming a FIFO dispatch queue are replaced by three synchronous `player.mpv.command([...])` calls (`loadfile … insert-at 0`, `loadfile … append`, `loadfile … insert-at 1` — the commands `Player.insertAt` / `Player.add` send), followed by two premise assertions with `reason:`: the Dart cache is still at length 1 and the live list is `[b, d, a, c]`. Then `removeById` returns true, the live list is `[b, d, c]`, and the projection converges through `_until`.
  - New helper `_livePlaylist(Player)`: one synchronous `mpv_get_property` (a dispatch lock request), parsed the way the product's own binding parses the node; it is not the `Player.playlist` projection.
  - New group `FLKE-02 dispatch scheduling probe (real libmpv)` with `occupier forces the synchronous read ahead of the burst`: 200 `getPropertyAsync('demuxer-lavf-list')` occupier reads, then the three-command burst, then one synchronous read — all in one synchronous stretch. The hard assertion (length 1, first id equals the target id) falls on that read only; after `Future.wait([...burst, ...slow])` the live list must be `[b, d, a, c]`; each round disposes its player. It prints one `FLKE-PROBE` line with schema `flke-probe-1`.
- **Task 2 (auto) — reply-barrier regression + natural histogram.** Commit `2caa78a`.
  - `reply barrier: the burst lands before the removal and the removal still hits the target`: the burst stays un-awaited, `await Future.wait(burst)` is the barrier, the live list is asserted `[b, d, a, c]`, `removeById` returns true, the live list is `[b, d, c]`, and the projection is only waited for.
  - `natural interleaving histogram (log only)`: 100 occupier-free rounds; each records the length the un-aided synchronous read saw (1–4), with a single state assertion per round. The tally is logged and never expected. It prints one `FLKE-PROBE` line with schema `flke-natural-1`.
- **Zero product-code change relative to `67a4b48`** (the plan's authoring base) and relative to `5269e13` (the plan base): the diff under `packages/*/lib` is empty and `packages/mpv_kit/test/api_freeze_test.dart` is untouched. No workflow, pubspec or dependency change. Outside `.planning`, the only file that differs from `67a4b48` is `packages/mpv_kit/test/playlist_test.dart`.

## Task Commits

Each task was committed atomically, test file only:

1. **Task 1: Tracer — 按裁定改写原用例，并用 occupier 探针确定性构造「同步读先于突发写入」** — `adf7528` (test)
2. **Task 2: 回归屏障用例（突发先于读）与自然交错直方图（只记录）** — `2caa78a` (test)

**Plan metadata:** the bookkeeping commit that carries this SUMMARY (`docs(31-02): complete …`). Its hash cannot be written inside the file it commits; the executor's return reports it.

**Tracer feedback gate:** interactive run, `human_verify_mode = end-of-phase`, tracer `<verify>` is `<automated>`-only and the task carries no `gate` attribute, so the gate re-ran the tracer's two verify commands on the committed tree before Task 2 started: analyzer `No issues found!`, `00:03 +26: All tests passed!`, static gate exit 0. No checkpoint was synthesized.

## Files Created/Modified

- `packages/mpv_kit/test/playlist_test.dart` — imports `dart:convert` and `dart:math show max, min`; `_livePlaylist`; constants `_occupierReads = 200`, `_forcedRounds = 20`, `_naturalRounds = 100`; the rewritten case; the new FLKE-02 group with three tests; exactly two explicit timeouts. 28 tests in the file (25 before).
- `.planning/phases/31-flke-playlist/31-02-SUMMARY.md` — this file.
- `.planning/STATE.md`, `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md` — bookkeeping written by the GSD tooling. ROADMAP: Phase 31 at 2/5 plans executed, 31-02 checked. STATE: plan 3 of 5, stopped at 31-02 complete with 31-03 next, one metric row (24 min, 2 tasks, 1 file), four decisions, session line. REQUIREMENTS: FLKE-01 marked complete (checkbox and traceability table); FLKE-02 left Pending by the shared-ID gate, because 31-05 also declares it.
- Not created, by RULING D5 = in-file: `packages/mpv_kit/test/flke_scheduling_test.dart`.

## RULING Branches Executed (read from 31-DECISIONS.md)

| RULING | Line | Branch executed |
|---|---|---|
| D1 | 36 | `t1-sync+barrier` — T1-sync replaces the original case (Task 1); T1-barrier kept as the reply-barrier regression (Task 2) |
| D2 | 37 | `occupier=demuxer-lavf-list count=200 rounds=20` — property used verbatim, count 200 (at or below the 500 limit of the 1000-slot client event ring) |
| D4 | 38 | `default-reporter` — evidence is a plain `print` line; zero workflow change |
| D5 | 39 | `in-file` — new group inside `playlist_test.dart`; no separate file |
| D6, S1, S2 | 40–42 | Bind 31-04 / 31-05 and the scope: no other test file was read for a cache-read audit |

No "needs replan" alternative was selected on any of D4, S1, S2 or D2; the precondition held (pinned `libmpv-2.dll` present and non-empty, `test -s` exit 0, no `dart test` run before the first change).

## Evidence — this one Windows machine only

All numbers in this section come from one Windows x64 host (Dart SDK 3.14.0, pinned bundle v0.1.9, `mpv v0.42.0`). They say nothing about macOS or Linux.

The two lines, verbatim, from the final passing run (Task 2 verify run 2, `00:04 +28: All tests passed!`, on the tree committed as `2caa78a`):

```
FLKE-PROBE {"schema":"flke-probe-1","forced":{"pre":20,"total":20},"occupier":200,"enqueueReadUs":{"min":666,"max":2830},"occupierTotalUs":{"min":37729,"max":57667},"os":"windows"}
FLKE-PROBE {"schema":"flke-natural-1","k":100,"len":{"1":1,"2":41,"3":2,"4":56},"os":"windows"}
```

The P1 line of every local run (the probe ran four times; the histogram printed once):

| Run | End (UTC) | Tree | Result | `forced` | `enqueueReadUs` min–max | `occupierTotalUs` min–max |
|---|---|---|---|---|---|---|
| Task 1 verify run 1 | 09:17:50 | working tree = `adf7528` | 26 passed | pre 20, total 20 | 680–4255 | 38786–70195 |
| Tracer feedback gate re-run | 09:21:42 | `adf7528` | 26 passed | pre 20, total 20 | 711–4270 | 39517–70105 |
| Task 2 verify run 1 (failed, see deviation 1) | 09:24:37 | pre-fix working tree | 27 passed, 1 failed | pre 20, total 20 | 910–4311 | 41803–81712 |
| Task 2 verify run 2 (after the fix) | 09:25:55 | = `2caa78a` | 28 passed | pre 20, total 20 | 666–2830 | 37729–57667 |

- `forced.pre == forced.total == 20` in all four runs: 80 of 80 forced rounds read the pre-burst snapshot (length 1, target id).
- `enqueueReadUs` is the Dart-side time from the first enqueue to just after the synchronous read; `occupierTotalUs` is the time until every occupier and burst reply had arrived. In every run the largest `enqueueReadUs` was below the smallest `occupierTotalUs` (4255 < 38786, 4270 < 39517, 4311 < 41803, 2830 < 37729). These are per-run minima and maxima over 20 rounds, not paired samples.
- Natural histogram, final run, 100 rounds: read length 1 → 1 round, 2 → 41, 3 → 2, 4 → 56. Without the occupier the un-aided read landed after the whole burst 56 times, after one of the three commands 41 times, after two 2 times, and before the burst once. This is a single sample of control data and is not asserted.
- `os` is `"windows"` on both lines.

Scratch logs (gitignored, `.planning/tmp/`): `p31-02-t1-run1.log`, `p31-02-t1-run2.log`, `p31-02-t2-run1-failed.log`, `p31-02-t2-run2-passed.log`; the plan's own paths `p31-02-t1.log` and `p31-02-t2.log` hold the latest run of each task's command.

## Static Guard Results (plan's commands, final tree `2caa78a`)

| Gate | Value | HEAD baseline |
|---|---|---|
| `dispatch queue is FIFO` in `playlist_test.dart` | 0 | 1 |
| `misc/dispatch.c:283-286` | 3 lines | 0 |
| `client.h:127-129` | 2 lines | 0 |
| `timeout: const Timeout(` in `playlist_test.dart` | exactly 2 (P1 and the histogram) | 0 |
| `delayed(` | 5 (limit 5) | 5 |
| `retry:` | 0 | 0 |
| `Timer(` | 0 | 0 |
| `_pollUntil(` | 12 (limit 12) | 12 |
| `@TestOn('vm')` | 1; no skip mechanism (`skip:`, `markTestSkipped(` = 0) | 1 / 0 |
| `getPropertyAsync('demuxer-lavf-list')` | 1 | 0 |

`dart analyze --fatal-infos`: `No issues found!` on every run. `dart format`: 0 changes. Line endings LF before and after.

## What Is Not Verified

- **Occupier margin and `demuxer-lavf-list` availability on hosted macOS / Linux (A2, A3, A4).** The probe has run only on this one Windows machine. On another platform the property may be missing (then `getPropertyAsync` completes with `MpvException`, `Future.wait` throws and the test fails) or the margin may be too small under thread preemption (then the hard assertion fails on a length of 2–4). Both fail honestly and are never retried; a failure leaves `enqueueReadUs` and `occupierTotalUs` in its `FLKE-PROBE` line.
- **The ~5% local failure rate of the old test.** That figure (27/500 = 5.4%) is the research's measurement, not something this plan re-measured. "Green" here therefore does not mean the old test "was already stable", and four green local runs do not by themselves establish that the new tests are stable. Repeatability is 31-04's local 100-run ledger and 31-05's hosted CI run.
- **Repeatability and concurrency assumptions.** The plan's FLAGGED ASSUMPTIONS stand as written: idempotency across repeated runs and behavior under parallel-isolate preemption are supported by evidence collected later, not proven here.
- **The S2 un-audited scope.** The five direct cache reads after an await in `player_test.dart:76, 167, 186-188`, `stream_bridge_test.dart:201` and `audio_devices_test.dart:17` remain un-audited (RULING S2 = defer-other-tests-audit).
- **Product behavior under the forced interleaving.** No test in this plan asserts `removeById` against the occupier; that is 31-03's T4 under RULING D3.

## Decisions Made

- **Evidence line printed in a `finally` block (P1).** The plan's concurrency assumption says a failing hard assertion "fails honestly and leaves `enqueueReadUs` and `occupierTotalUs` in the evidence line". An `expect` that throws would skip a print placed after the loop, so the print sits in `finally`. There is no `catch` anywhere: a missing libmpv still fails loudly at player construction, and a failure with no samples prints `null` for the empty ranges.
- **Evidence maps built in a local, printed once.** `jsonEncode` of a local `<String, Object?>` map preserves the plan's key order as the literal's insertion order.
- **`import 'dart:math' show max, min`** — not named by the plan; added for the evidence ranges. It stays inside the only file RULING D5 allows.
- **Histogram tally keyed by strings** — see deviation 1.
- **`.planning/WINDOWS.md` was not modified.** The one deviation was fixed inside its own task before the task commit and leaves nothing open, and the dispatch limited this run's files to the test file plus SUMMARY / STATE / ROADMAP.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Histogram evidence line was not JSON-encodable**
- **Found during:** Task 2 (first run of Task 2's `<automated>` command)
- **Issue:** the tally was a `Map<int, int>` passed straight to `jsonEncode`. `jsonEncode` rejects non-String map keys, so the new histogram test threw `Converting object to an encodable object failed: _Map len:4` at its final print — after all 100 rounds had passed their state assertion. The P1 line was unaffected (all of its keys are strings).
- **Fix:** the tally is keyed by strings (`"1".."4"`), which yields `"len":{"1":…,"2":…,"3":…,"4":…}` — the only valid encoding of the plan's `len` object.
- **Files modified:** `packages/mpv_kit/test/playlist_test.dart`
- **Verification:** Task 2's command re-run after the change: exit 0, `00:04 +28: All tests passed!`, both schema lines present. The failing log is kept as `.planning/tmp/p31-02-t2-run1-failed.log`.
- **Committed in:** `2caa78a` (part of the Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 bug).
**Impact on plan:** none on scope. The final code matches the evidence format the plan specifies; no assertion was weakened, no wait was added and no command was re-run unchanged to obtain a pass.

## Issues Encountered

- The first Task 2 verify run failed on the new histogram test's evidence print (deviation 1). Diagnosed from the log, fixed in the new test, re-verified once after the change.
- A transient provider error ended one turn between Task 1's first verify run and its commit. The resumed state was confirmed against git (HEAD, working tree, file-versus-log mtimes) and the existing log was kept as evidence. The later tracer-gate re-run is the protocol's own post-commit sample, not a repeat of that run.
- Formatting: hand-written layout differed from `dart format` in three places (one `expect` with a short reason, the P1 `test(` header, the barrier `test(` header). Each was read from the formatter's read-only `--output=show` output and applied through the Edit tool; the formatter never wrote the file.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Ready for 31-03 (FLKE-04 under RULING D3 = `H2 retry-ordered=yes`).
- For 31-03, reusable as is from this plan: `_livePlaylist`, `_basenames`, `_occupierReads = 200`, and the P1 seed / occupier / burst stretch. T4 is the same stretch with `await player.removeById(targetId)` in place of the hard assertion.
- Gates 31-03 must keep: `timeout: const Timeout(` stays at exactly 2; `delayed(` at or below 5, `_pollUntil(` at or below 12, `retry:` 0, `Timer(` 0 in `playlist_test.dart`. A comment that contains any of those literals counts against the gate.
- Under the current product the forced interleaving makes `removeById` remove the wrong entry (research probe Q3, 20/20 locally). That is expected and is what T4 must show red before H2 lands.
- Not blockers, but open by design: hosted-platform margin (A2–A4) and repeatability (FLKE-05) wait on 31-04 and 31-05.

---
*Phase: 31-flke-playlist*
*Completed: 2026-12-05*

## Self-Check: PASSED

- Created files exist: `.planning/phases/31-flke-playlist/31-02-SUMMARY.md` and `packages/mpv_kit/test/playlist_test.dart` (modified); `packages/mpv_kit/test/flke_scheduling_test.dart` confirmed absent (RULING D5 = in-file).
- Task commits exist and are ancestors of HEAD: `adf7528` (Task 1), `2caa78a` (Task 2).
- Evidence: the two `FLKE-PROBE` lines quoted in the Evidence section match the preserved passing log `.planning/tmp/p31-02-t2-run2-passed.log` byte for byte; the four `flke-probe-1` rows of the table match their own run logs (`forced`, `enqueueReadUs` and `occupierTotalUs` values).
- Static values quoted above, re-measured on `2caa78a`: FIFO comment 0, `misc/dispatch.c:283-286` 3, `client.h:127-129` 2, explicit timeouts 2, `delayed(` 5, `retry:` 0, `Timer(` 0, `_pollUntil(` 12, `@TestOn('vm')` 1, occupier read 1.
- Frontmatter: all required keys present; `status: complete`; `plan_head_after` equals HEAD at SUMMARY write; `requirements-completed` is a verbatim copy of the plan's `requirements` field with the scope note beside it.
- Acceptance criteria of both tasks were executed as written and logged PASS. Task 1: verify commands exit 0 before the commit (analyzer `No issues found!`, `00:14 +26: All tests passed!`, static gate 0) and again in the tracer feedback gate after it. Task 2: exit 0 after the single fix (`00:04 +28: All tests passed!`, both schema lines, static gates).
- Stubs, skipped tests, unrun verify commands: none. Threat surface: nothing beyond the plan's threat model.
