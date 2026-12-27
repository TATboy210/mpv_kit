---
phase: 31-flke-playlist
plan: 01
subsystem: testing
tags: [flke-03, flke-04, playlist, removeById, mpv-dispatch-order, sweep-ledger, gate-decisions, checkpoint-decision, docs-only]

# Dependency graph
requires: []   # the plan declares depends_on: [] — first plan of v0.1.10, on the post-v0.1.9 tree
provides:
  - "FLKE-03 sweep ledger 31-FLKE-03-SWEEP.md: research search dated 2026-12-04 (33 queries, 18 originals opened), execution-day incremental check dated 2026-12-05, per-item CLAIMED + URL vs VERIFIED path:line comparison, negative result kept, three constraints for 31-02..31-05"
  - "Phase 31 decision record 31-DECISIONS.md: nine dated RULING lines (D1, D2, D4, D5, D6, S1, S2, D3, CHANGELOG), every one decided by the user at a blocking checkpoint — the only decision source 31-02..31-05 execute from"
affects: [31-02, 31-03, 31-04, 31-05, FLKE-01, FLKE-02, FLKE-04, FLKE-05]

# Actuals (#2632) — pairs with the plan's `estimate` (30000 tokens) to calibrate future estimates.
# Same estimateTokens scale (code units / 4 over the realized diff), never a harness token count.
actuals:
  tokens: 11375    # estimateTokens (code units / 4) over 31-FLKE-03-SWEEP.md + 31-DECISIONS.md + this SUMMARY; plan estimate 30000 also budgeted the checkpoint round-trips, which leave no diff
  tasks: 3
  commits: 3       # MEASURED: git rev-list --count c15c8c59..HEAD at SUMMARY write; task commits only — the bookkeeping commit that carries this SUMMARY follows it
commits: 3
plan_head_before: c15c8c590759e6dcea2884156674b77cd6c3ddf9
plan_head_after: 48bf6fb1e077a48dc2b335abb5ead045ff195f7b

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "RULING-line decision record: one machine-readable keyword line per ruling, terminated by ' | date=YYYY-MM-DD', the user's label kept verbatim; downstream plans branch on the keyword"
    - "sweep ledger with dual tagging: every community statement CLAIMED + URL, every source statement VERIFIED + path:line; conclusions rest on source only"
    - "execution-day freshness check recorded through an ASCII marker line that the plan's verify command gates"

key-files:
  created:
    - .planning/phases/31-flke-playlist/31-FLKE-03-SWEEP.md
    - .planning/phases/31-flke-playlist/31-DECISIONS.md
    - .planning/phases/31-flke-playlist/31-01-SUMMARY.md
  modified:
    - .planning/STATE.md
    - .planning/ROADMAP.md
    - .planning/REQUIREMENTS.md

key-decisions:
  - "31-01 gate A, RULING D1 = t1-sync+barrier: T1-sync replaces the original playlist_test case (three synchronous burst commands, asserts that the Dart cache lags mpv) and T1-barrier is kept as a regression; decided by the user at the blocking checkpoint, 2026-12-05"
  - "31-01 gate A, RULING D2 = occupier=demuxer-lavf-list count=200 rounds=20: the hard assertion falls only on the first synchronous read and the probe emits an FLKE-PROBE evidence line; margin on hosted macOS/Linux (A2, A3) and property availability there (A4) are unverified; user ruling 2026-12-05"
  - "31-01 gate A, RULING D4 = default-reporter: FLKE-PROBE lines are excerpted from the native-verify macOS job logs into evidence/ci/, zero workflow change; user ruling 2026-12-05"
  - "31-01 gate A, RULING D5 = in-file: the new FLKE-02 group goes into packages/mpv_kit/test/playlist_test.dart after the PLIST-03 group; user ruling 2026-12-05"
  - "31-01 gate A, RULING D6 = whole-file: the local 100 runs cover the whole playlist_test.dart; user ruling 2026-12-05"
  - "31-01 gate A, RULING S1 = native-verify-only: the six-target CI evidence is one native-verify.yml run; release.yml belongs to Phase 36 and is not evidenced this phase; user ruling 2026-12-05"
  - "31-01 gate A, RULING S2 = defer-other-tests-audit: the five direct cache reads after an await in player_test.dart:76,167,186-188, stream_bridge_test.dart:201 and audio_devices_test.dart:17 stay a known un-audited scope, not audited this phase; user ruling 2026-12-05"
  - "31-01 gate B, RULING D3 = H2 retry-ordered=yes: Player.removeById keeps its synchronous first read, then takes one ordered snapshot read (await getPropertyAsync('playlist')) with the re-check and the playlist-remove enqueue in the same synchronous stretch, and the same ordering invariant extends to the bounded retry read (planner's extension, accepted); private-only, API surface unchanged; latency (A5) to be measured by 31-03; user ruling 2026-12-05"
  - "31-01 gate B, RULING CHANGELOG = new-0.1.10-section: a new ## 0.1.10 section above ## 0.1.9; the released 0.1.8 and 0.1.9 text stays untouched (append-only release history); the version bump itself belongs to Phase 36; user ruling 2026-12-05"

patterns-established:
  - "Decision record as the single decision source for a phase without CONTEXT.md: later plans execute only from the RULING lines and their verify commands branch on the keyword"
  - "Community sweep as reference data only: CLAIMED + URL for statements, VERIFIED + path:line for source, raw third-party text never enters a tracked file"

requirements-completed: [FLKE-03]

# Coverage metadata (#1602) — one entry per shipped deliverable.
coverage:
  - id: D1
    description: "FLKE-03 sweep ledger 31-FLKE-03-SWEEP.md: six sections, research search dated 2026-12-04 (33 queries, 18 originals opened), execution-day incremental check dated 2026-12-05 (PR #18267 unmerged, issue #10082 open, 0 new upstream issues), per-item CLAIMED + URL vs VERIFIED path:line comparison, negative result kept"
    requirement: FLKE-03
    verification:
      - kind: other
        ref: "Task 1 <automated> verify, run verbatim from the repo root (command grep): exit 0, re-run at 48bf6fb"
        status: pass
    human_judgment: false
  - id: D2
    description: "Phase 31 decision record 31-DECISIONS.md: sections A and B with nine dated RULING lines (D1, D2, D4, D5, D6, S1, S2, D3, CHANGELOG), each decided by the user at a blocking checkpoint (Gate A = Task 2, Gate B = Task 3)"
    verification:
      - kind: other
        ref: "Task 2 <automated> verify, run verbatim from the repo root (command grep): exit 0, re-run at 48bf6fb"
        status: pass
      - kind: other
        ref: "Task 3 <automated> verify, run verbatim from the repo root (command grep): exit 0 before the Task 3 commit and again at 48bf6fb"
        status: pass
      - kind: other
        ref: "exact whole-line equality of the two Gate B RULING lines (bash string comparison; grep -F -x count 1 each)"
        status: pass
    human_judgment: false

# Metrics
duration: 56 min
completed: 2026-12-05
status: complete
---

# Phase 31 Plan 01: FLKE-03 Sweep Ledger + Gate A/B Rulings Summary

**FLKE-03 sweep ledger landed with a 2026-12-05 incremental re-check (PR #18267 unmerged, issue #10082 open, 0 upstream issues describe the mechanism, all source anchors re-verified on vendored mpv 0.42.0) and all nine Phase 31 rulings recorded as dated RULING lines that the user decided at two blocking checkpoints — zero product-code change.**

## Performance

- **Duration:** 56 min wall clock, 2026-12-05T07:47:26Z → 2026-12-05T08:44:10Z (includes the Gate A and Gate B checkpoint waits)
- **Timeline (UTC):** 07:47:26 plan start · 08:02:02 Task 1 commit · 08:18:56 Task 2 commit (Gate A answered) · 08:37:50 Task 3 commit (Gate B answered) · 08:44:10 verification complete
- **Tasks:** 3
- **Files modified:** 2 tracked planning files (plus this SUMMARY and the STATE / ROADMAP / REQUIREMENTS bookkeeping)

## Accomplishments

- **Task 1 (auto) — FLKE-03 ledger.** `31-FLKE-03-SWEEP.md` with six sections: the 2026-12-04 research search (33 queries, 18 originals opened — 13 mpv upstream, 5 runner-images), an execution-day incremental check dated 2026-12-05 (`- incremental-check: done date=2026-12-05`), a per-item comparison in which every community statement is CLAIMED with a URL and every source statement is VERIFIED with `path:line`, the negative result, the reconciliation, and three constraints for the rest of the phase. Commit `93ca969`.
- **Task 2 (checkpoint:decision, Gate A) — test and evidence design.** Section A of `31-DECISIONS.md` holds the recommendation table, the keyword sets and seven RULING lines (D1, D2, D4, D5, D6, S1, S2). Every one was decided by the user at the blocking checkpoint and is dated 2026-12-05; none chose a replan alternative. Commit `0975fd5`.
- **Task 3 (checkpoint:decision, Gate B) — product hardening and CHANGELOG.** Section B holds the two-row table, the planner's retry-read extension note, the keyword table and two RULING lines (D3, CHANGELOG). Both were decided by the user at the blocking checkpoint and are dated 2026-12-05. Commit `48bf6fb`.
- **Zero product-code change relative to 67a4b48** (`packages`, `tools`, `example`, `native`, `.github`, excluding `**/.claude/**` runtime files): the diff is empty at `48bf6fb`.

## Task Commits

Each task was committed atomically:

1. **Task 1: FLKE-03 检索与对照台账落盘** — `93ca969` (docs)
2. **Task 2: 闸门 A — 测试与证据设计裁定** — `0975fd5` (docs)
3. **Task 3: 闸门 B — 产品加固裁定与 CHANGELOG 策略** — `48bf6fb` (docs)

**Plan metadata:** the bookkeeping commit that carries this SUMMARY (`docs(31-01): complete …`). Its hash cannot be written inside the file it commits; the executor's return reports it.

## Files Created/Modified

- `.planning/phases/31-flke-playlist/31-FLKE-03-SWEEP.md` — FLKE-03 upstream sweep and source-comparison ledger (161 lines)
- `.planning/phases/31-flke-playlist/31-DECISIONS.md` — Phase 31 decision record: file header + section A (42 lines, Task 2) + section B (27 lines, Task 3); nine RULING lines
- `.planning/phases/31-flke-playlist/31-01-SUMMARY.md` — this summary
- `.planning/STATE.md`, `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md` — bookkeeping only (plan progress, decisions, FLKE-03 marked complete)

## Decisions Made

All nine rulings were decided by the user at a blocking `checkpoint:decision` — seven at Gate A (Task 2), two at Gate B (Task 3). The keyword is the machine-readable prefix of the RULING line; the label is the option the user selected, verbatim.

| # | RULING | Keyword | User's chosen label (verbatim) | Checkpoint | Date |
|---|---|---|---|---|---|
| 1 | D1 | `t1-sync+barrier` | 「T1-sync + T1-barrier (Recommended)」 | Gate A | 2026-12-05 |
| 2 | D2 | `occupier=demuxer-lavf-list count=200 rounds=20` | 「demuxer-lavf-list × 200 (Recommended)」 | Gate A | 2026-12-05 |
| 3 | D4 | `default-reporter` | 「三项全部按建议 (Recommended)」 | Gate A | 2026-12-05 |
| 4 | D5 | `in-file` | 「同文件 + 整个文件 (Recommended)」 | Gate A | 2026-12-05 |
| 5 | D6 | `whole-file` | 「同文件 + 整个文件 (Recommended)」 | Gate A | 2026-12-05 |
| 6 | S1 | `native-verify-only` | 「三项全部按建议 (Recommended)」 | Gate A | 2026-12-05 |
| 7 | S2 | `defer-other-tests-audit` | 「三项全部按建议 (Recommended)」 | Gate A | 2026-12-05 |
| 8 | D3 | `H2 retry-ordered=yes` | 「H2 + 接受重试读延伸 (Recommended)」 | Gate B | 2026-12-05 |
| 9 | CHANGELOG | `new-0.1.10-section` | 「新增 0.1.10 节 (Recommended)」 | Gate B | 2026-12-05 |

- **No replan ruling.** None of the four replan keywords (`workflow-change-needs-replan`, `include-release-needs-replan`, `audit-now-needs-replan`, `mechanism-change-needs-replan`) appears in the record, so 31-02 is not held back by a replan.
- **Gate B mapping check.** The user's two labels are the plan's `h2-new-section` option: D3 = `H2 retry-ordered=yes` (H2 with the retry-read extension accepted), CHANGELOG = `new-0.1.10-section`. This was confirmed against the plan's `<options>` and keyword text before the lines were recorded; there was no mismatch.
- **What D3 means.** H2: `removeById` keeps its synchronous first read (disposed player still throws `StateError`, unknown id still returns `false`); when the id exists it takes one ordered snapshot read (`await mpv.getPropertyAsync('playlist')`), re-resolves the index, then re-checks and enqueues `playlist-remove` in one synchronous stretch. `retry-ordered=yes`: the same ordering invariant extends to the bounded retry read after a benign command failure. This is the planner's extension of the research shape, and the user accepted it. Private-only; the public API surface is unchanged.
- The Gate A presentation itself (the "about 5% real local failure rate" correction and the origin of S1 / S2) was the previous executor's checkpoint return. This continuation did not re-verify that presentation; the facts are recorded here so they are not lost.

## FLKE-03 Ledger Result (as of 2026-12-05)

- **PR #18267** (playlist commands addressed by entry id; would fix #10082): `state=open`, `merged_at=null` — not merged and not in 0.42.0. The vendored `playlist-remove` still takes an index only (`native/mpv/player/command.c:6648-6668`).
- **Issue #10082:** open, 4 comments, last updated 2026-05-20.
- **Negative result kept:** no upstream issue describes "a synchronous read served ahead of queued async commands" — 0 hits for queries b3, b6, b7, d3 (2026-12-04) and `total_count=0` for `created:>=2026-12-04 property order` (2026-12-05). The mechanism rests on the `client.h:127-129` contract and the source alone; nothing may cite it as "reported upstream".
- **Source anchors re-verified line by line on the vendored 0.42.0 tree, no line-number drift:** `misc/dispatch.c:283-286` (lock requests are served before the queue head), `:373`, `:389-395`; `include/mpv/client.h:127-129`; `player/client.c:1073-1078` (`run_locked`), `:1086-1095` (`run_async`, `:1093` `mp_dispatch_enqueue`), `:284` (1000-slot event ring), `:715-726` (`reserve_reply`).
- **18 community statements, none contradicting the source evidence:** 5 consistent, 3 explained differences (#4089, #15253, PR #18267), 1 relevant with the opposite direction (#15307), 1 platform-ordering precedent (#7122), 3 irrelevant or excluded (#6162, PR #15471, PR #17305), 5 runner performance signals (general signal only, not used in any assertion).
- **No "wait for upstream" option exists on this base:** the latest upstream commit touching `misc/dispatch.c` is still the non-functional `1c49cfdb97`, and `player/client.c` has no commits since 2026-12-04.

## Measured Local Defect Rates — This Machine Only

These numbers come from the research probes of 2026-12-04 (Windows x64, real libmpv 0.42.0, `31-RESEARCH.md` §2.4). They were **not** re-run by this plan, and they say nothing about other machines (assumption A6 is unverified).

| Scenario | Wrong removals | Probe |
|---|---|---|
| The original test's exact sequence, repeated | 27/500 = **5.4%** | C0 + C0b |
| Reused player: un-awaited burst, then the current `removeById` | 52/300 = **17.3%** | C |
| Occupier-forced (200 `getPropertyAsync('demuxer-lavf-list')` + burst) | **20/20**, deterministic | Q3 |
| Simulation of the H2 core (ordered read + synchronous re-check) | 0/400 wrong | H2 |

**Reading:** the existing test and the existing `removeById` were not stable on this machine. A later "100 green runs" result after the fix must not be read as "it was already stable".

## Not Verified (Carried Forward)

- **A5 — latency of the extra event-loop round trip** that H2 adds to `removeById`. Never measured; 31-03 measures it on real libmpv and records `medianUs` / `maxUs`.
- **A6 — defect rates on other machines.** Only this machine was measured.
- **A2 / A3 / A4 — occupier margin on hosted macOS and Linux, and whether `demuxer-lavf-list` exists on those verify builds.** Disclosed with ruling D2. If the margin is insufficient the hard assertion fails honestly on that leg and the run stops and reports; no retry is added.
- **The complete H2 product shape** (synchronous first read, then the ordered read). The probe validated only the core "ordered read + synchronous re-check" (400/400). The full shape is a design derivation that 31-03 proves with TDD on real libmpv.
- **The retry-read extension** (ruling D3 `retry-ordered=yes`). It has no dynamic probe validation at all. 31-03 must prove it as well, and must stop and report if it cannot — the milestone forbids sleep, retry and rerun-until-green.

## Known Un-audited Scope (Ruling S2)

`defer-other-tests-audit` leaves these assertions — a direct cache read after an `await` — un-audited in this phase. They are listed in the plan and are **not** claimed safe:

- `packages/mpv_kit/test/player_test.dart:76, 167, 186-188`
- `packages/mpv_kit/test/stream_bridge_test.dart:201`
- `packages/mpv_kit/test/audio_devices_test.dart:17`

For contrast, the six direct cache reads in `playlist_test.dart` (lines 404, 413, 446, 449, 543, 573) all follow `await removeById(...)`, which reconciles from the live list before returning.

## Verification

All three `<automated>` commands were run exactly as written from the repo root; the only substitution is `command grep` for `grep`, because plain `grep` is a shell function wrapping ugrep on this host.

| Check | Result |
|---|---|
| Task 1 `<automated>` verify | exit 0 (re-run at `48bf6fb`) |
| Task 2 `<automated>` verify | exit 0 (re-run at `48bf6fb`) |
| Task 3 `<automated>` verify | exit 0 before the Task 3 commit, and again at `48bf6fb` |
| Exact equality of the two Gate B RULING lines | both equal to the expected strings; no trailing whitespace |
| RULING lines in `31-DECISIONS.md` | 9 total, 9 dated 2026-12-05, 0 replan keywords |
| Ledger structure | 6 sections; 18 GitHub URLs; section 2 = 13 rows, section 3 = 5 rows; 0 rows without a URL |
| Token-shaped strings in the two record files | 0 and 0 |
| Product code vs 67a4b48 | no diff |
| `.gitignore` vs 67a4b48 / evidence files tracked | unchanged / 0 |
| Commits and files since the plan base `c15c8c59` | 3 commits, 2 files, +230 lines, 0 deletions |

Content rules, confirmed by reading both record files in full: they carry titles, URLs and this repository's own one-line summaries only — no issue or comment bodies, no credentials. The raw third-party text and the probe logs stay under the untracked `evidence/` directory.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `jq` is not installed on this host — the ROADMAP progress guard parses with node**
- **Found during:** plan close-out, `update_roadmap` step (after Task 3)
- **Issue:** execute-plan.md guards the `roadmap update-plan-progress` result with `jq -er '.reason//""'`. `jq` is absent (`jq: command not found`), so the guard as written cannot tell a completed update from a `missing_phase_details` decline.
- **Fix:** the same guard with node as the JSON parser — stop on empty output, on a JSON parse failure, or on `reason == missing_phase_details`; otherwise continue. Nothing was installed.
- **Files modified:** none (invocation only)
- **Verification:** ROADMAP progress row and plan checkbox, see Self-Check
- **Committed in:** n/a (no file change)

---

**Total deviations:** 1 auto-fixed (1 blocking).
**Impact on plan:** tooling only. No plan artifact's content changed, and the guard's accept / reject logic is the same.

## Issues Encountered

- **First commit attempt for Task 3 exited 1 before staging anything.** Inside one combined guard + commit shell call, the `gsd_run` wrapper's node process reported `Cannot find module 'C:\Users\REDACTED\.zcode\gsd-tools.cjs'` — the module path arrived without `gsd-core/bin/`. Root cause not established: the same function definition ran correctly in four other shell calls before and after, and nothing in the repository changed (index empty, HEAD still `0975fd5`). **Resolved** by re-running the identical guards and committing through the documented equivalent form `node …/gsd-core/bin/gsd-tools.cjs query commit …` — `48bf6fb`, one file, 27 insertions. No partial state was left.

## Authentication Gates

None in this continuation. Task 1's incremental check used the existing `gh` login; the ledger records `gh auth status` exit 0 and that the token environment variable was not used.

## Known Stubs

None. Both record files are complete; a scan for TODO / FIXME / placeholder wording found 0 hits.

No broken-windows entry was appended: this plan leaves no stub, skipped test or unrun verify behind.

## User Setup Required

None — no external service configuration is needed from the user. The plan's `user_setup` entry (GitHub, read-only, for the incremental check) was already satisfied on this machine. No `31-USER-SETUP.md` was generated, which matches the project's precedent: no such file exists for any earlier plan that declared `user_setup`.

## Notes (Plan-Prescribed, Not Deviations)

- `evidence/` is intentionally untracked. Nothing under it was committed and no ignore rule was added (`.gitignore` and `.git/info/exclude` are untouched).
- `.planning/state.json` is the SDK-owned projection; it is not part of this plan's commits.
- `.planning/STATE.md` also carries the orchestrator's `state.begin-phase` transition (uncommitted before this plan); it is committed together with this plan's STATE update, as instructed.

## Next Phase Readiness

- **Ready for 31-02** (wave 2). The ruling half of 31-02's precondition is satisfied by the record: D4 `default-reporter`, S1 `native-verify-only`, S2 `defer-other-tests-audit`, D2 `occupier=… count=200` (not above 500), and no replan keyword. The other half — the pinned bundle's libmpv being present — is 31-02's own read-only precondition check.
- **31-03** executes the H2 branch (`H2 retry-ordered=yes`), including the ordered retry read, and measures the A5 latency.
- **CHANGELOG:** 31-03 adds a new `## 0.1.10` section; the released 0.1.8 and 0.1.9 text stays as it is.
- **Requirements:** FLKE-03 is completed by this plan. FLKE-01 / FLKE-02 / FLKE-04 / FLKE-05 stay open for 31-02 … 31-05.
- **Open blockers from this plan:** none. The unverified items above travel with 31-02, 31-03 and 31-05.

## Self-Check

`## Self-Check: PASSED`

- **Created files on disk:** `31-FLKE-03-SWEEP.md` (23,222 B), `31-DECISIONS.md` (11,889 B) and this SUMMARY.
- **Task commits are ancestors of HEAD:** `93ca969`, `0975fd5`, `48bf6fb`. `check evaluation-scope --plan 31-01 --commits-only` resolves on this branch with exactly those three commits.
- **Verify commands at `48bf6fb`:** Task 1, Task 2 and Task 3 `<automated>` all exit 0.
- **Bookkeeping applied by the GSD tooling and reviewed in the diff:**
  - `STATE.md`: plan counter 1 → 2 of 5, `completed_plans: 1`, per-plan metric row (56 min, 3 tasks, 2 files), nine `[Phase 31]` decision lines, session hand-off pointing at `31-02-PLAN.md`. The Phase 31 "Operator Next Steps" bullet was refreshed by hand to match.
  - `ROADMAP.md` via `roadmap update-plan-progress 31` (`updated: true`, 5 plans / 1 summary, In Progress): "1/5 plans executed", `31-01-PLAN.md` ticked, progress row `1/5 | In Progress`.
  - `REQUIREMENTS.md`: the FLKE-03 checkbox and traceability row are now Complete (2 lines).
- **Machine readability:** the frontmatter parses with the GSD frontmatter parser (`status: complete`, `commits: 3`, `requirements-completed: [FLKE-03]`, 9 key decisions, 2 coverage entries), and `uat classify-coverage` accepts both coverage entries. All five files are LF-only with no trailing whitespace.
- **Token-shaped strings:** 0 in all five files.

The bookkeeping commit that carries this SUMMARY follows this check; its hash is reported in the executor's return.

---
*Phase: 31-flke-playlist*
*Completed: 2026-12-05*
