---
phase: 31-flke-playlist
plan: 04
subsystem: testing
tags: [flke-05, playlist-test, local-100-runs, ledger, push-gate, hold, evidence-policy, docs-only]

# Dependency graph
requires:
  - phase: 31-flke-playlist
    provides: "31-02/31-03 final code tree: deterministic playlist tests and the FLKE-04 ordered removeById snapshot read (H2), full suite green at 5bf932a; RULING D5 = in-file, D6 = whole-file"
provides:
  - "FLKE-05 local half: append-only exit-code ledger .planning/phases/31-flke-playlist/evidence/local-100/runs.txt — one attempt= header (tested sha 95472fe…, utc 2026-12-05T11:05:58Z, os=windows, whole test/playlist_test.dart) + 100 run rows all exit=0, zero non-zero rows, collected once on the final code tree after the fix"
  - "Push gate record: 31-DECISIONS.md section C with the presentation facts, the evidence-policy pre-check, the gate-time tip sha, and RULING PUSH: hold | date=2026-12-10 with the user's verbatim answer"
affects: [31-05, FLKE-05, FLKE-02, push-gate, verify-phase]

# Actuals (#2632) — pairs with the plan's `estimate` (24000 tokens) to calibrate future estimates.
# Same estimateTokens scale (chars/4 over the realized diff), never a harness token count.
actuals:
  tokens: 5900    # chars/4 over runs.txt (5012 B) + section C (+2458) + STATE delta (+2328/−1370) + REQUIREMENTS delta (+205) + this SUMMARY (~12000); measured pre-SUMMARY subtotal 11373 chars
  tasks: 2
  commits: 1      # MEASURED: git rev-list --count 95472fe..HEAD at SUMMARY write = 1 (f4b8f44, the Task 1 ledger commit); Task 2 has no separate commit — its ruling line lands in the bookkeeping commit that carries this SUMMARY, which follows it

commits: 1
plan_head_before: 95472fe83f5e6dd82570175bb506cb22da1c5dce
plan_head_after: f4b8f44242962205e99545634e41915717e4d4f6

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Append-only run ledger with a self-guarding collector: the attempt= header records the tested sha, start UTC, platform and target; one run= row per run with the exit code; a re-run on a completed ledger prints DONE already-collected, on a failed ledger prints REFUSED, and the first non-zero exit stops the loop with FAILED — no rerun, no row deletion, no overwrite"
    - "Push gate as a recorded decision: per-file listing for every product-path commit, local gate numbers, risk disclosure and the user's verbatim answer preserved beside the RULING line; the approved/hold tip sha is the only authorization 31-05 may act on"

key-files:
  created:
    - .planning/phases/31-flke-playlist/evidence/local-100/runs.txt
    - .planning/phases/31-flke-playlist/31-04-SUMMARY.md
  modified:
    - .planning/phases/31-flke-playlist/31-DECISIONS.md
    - .planning/STATE.md
    - .planning/ROADMAP.md
    - .planning/REQUIREMENTS.md

key-decisions:
  - "RULING PUSH = hold (user, 2026-12-10, verbatim: 「暂缓推动，把gsd任务全部完成，并检查可运行与安全后再考虑推送」; orchestrator interpretation: hold): no push, no gh workflow run, no outward action in this phase; the push is to be reconsidered only after the full GSD pipeline including the verify-phase runnability and security checks completes; any commit after the gate-time tip f4b8f44 that touches anything outside .planning/ voids this gate's presentation and the gate must be walked again"
  - "Loop target executed per RULING D6 = whole-file and D5 = in-file: the loop ran exactly once over test/playlist_test.dart on the final code tree (attempt=1 @ 95472fe), ended DONE rows=100, and the ledger's self-guards were never triggered"
  - "Evidence policy held: only evidence/local-100/runs.txt was committed (by explicit path); evidence/local-100/logs/ (100 per-run logs) stays intentionally untracked with no ignore-rule change, and the sibling evidence directories were never staged"

patterns-established:
  - "Ledger-first completion check: when a background command's exit report is not delivered, read the ledger and decide from it instead of re-running the collector"
  - "Gate-time sha recorded in the decision file at presentation time, with the ruling line appended only after the user answers, both committed together at plan close"

requirements-completed: [FLKE-05]   # verbatim copy of the plan's `requirements` field. Scope: FLKE-05 LOCAL half only — the ledger is the local credential. The CI half (hosted native-verify run, attempt=1, all jobs success) is uncollected under RULING PUSH = hold, so REQUIREMENTS.md keeps FLKE-05 Pending and requirements mark-complete was not run.

# Coverage metadata (#1602) — one entry per shipped deliverable.
coverage:
  - id: D1
    description: "FLKE-05 local half: 100 consecutive zero-failure runs of test/playlist_test.dart on the final code tree, recorded line-by-line in an append-only ledger (1 attempt= header + 100 exit=0 rows, 0 non-zero rows, 945 s header-to-last) and committed as the plan's credential"
    requirement: FLKE-05
    verification:
      - kind: other
        ref: "Task 1 <automated> full-suite gate, run verbatim from the repo root on real libmpv: dart analyze --fatal-infos + dart test -> No issues found! / 00:08 +239 ~2: All tests passed!, exit 0 (run at 95472fe pre-loop and re-run at f4b8f44 as the verify)"
        status: pass
      - kind: other
        ref: "Task 1 <automated> ledger-count gate, run verbatim: exit 0 (latest attempt=1 has 100 exit=0 rows, 0 non-zero rows, logs/ not in the index, .gitignore unchanged vs 67a4b48); independently re-confirmed by the orchestrator at 2026-12-05T11:29Z"
        status: pass
      - kind: integration
        ref: "bulk-log cross-check: all 100 logs under evidence/local-100/logs/ end '+33: All tests passed!' and each carries FLKE-PROBE {\"schema\":\"flke-probe-1\" with forced.pre == forced.total == 20 (logs intentionally untracked; cross-check done locally, not committed)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Push gate: presentation materials prepared (26-commit pending list with per-file product breakdown, local gate numbers, evidence-policy pre-check), section C appended to 31-DECISIONS.md, checkpoint returned, user answered, RULING PUSH line recorded"
    requirement: FLKE-05
    verification:
      - kind: other
        ref: "Task 2 <automated> verify, run verbatim after the ruling landed: exit 0 (C section present, dated RULING PUSH hold line, 0 token-shaped strings in decisions+ledger, 0 forbidden evidence paths in origin..HEAD, approved-sha ancestor branch skipped by design on hold)"
        status: pass
    human_judgment: true
    rationale: "The ruling itself is a human decision at a blocking-human gate; automation proves only that the record's format, hygiene and evidence-policy invariants hold. Whether the push is eventually made, and when, stays with the user."

# Metrics
duration: 5d wall (4 executor sessions, 2 transport interruptions; active work ~1h incl. the 15m45s loop)
completed: 2026-12-10
status: complete
---

# Phase 31 Plan 04: Local 100-Run FLKE-05 Ledger + Push Gate (Hold) Summary

**FLKE-05's local half is achieved and committed: `test/playlist_test.dart` ran 100 consecutive times with zero failures on the final code tree (append-only ledger `f4b8f44`, attempt=1 @ `95472fe`, 945 s), the full suite stayed green on the real libmpv before and after collection — and at the blocking push gate the user answered hold (2026-12-10): no push, no workflow dispatch this phase.**

## Performance

- **Duration:** 5 days wall clock (2026-12-05T11:03:19Z → 2026-12-10T15:10Z) across 4 executor sessions, including 2 transport interruptions with zero work lost; active execution roughly 1 h, of which the 100-run loop is 15 min 45 s.
- **Timeline (UTC):** 12-05 11:03:19 plan start · 11:04–11:05:42 full-suite gate green on `95472fe` · 11:05:58 loop launched (attempt=1 header) · 11:06:07–11:21:43 the 100 runs, all exit=0 · ~11:26 completion confirmed from the ledger and the loop's own output file (`DONE rows=100`) · 11:28:27 Task 1 commit `f4b8f44` · 11:28:46–11:29:08 verify command 1 exit 0 · 11:29 verify command 2 exit 0, then the session died on a provider quota error (results already on disk; the orchestrator independently re-confirmed the ledger gate) · 12-10 14:57 session 3 resumed, state confirmed, gate materials built · 15:00:06 section C appended, CHECKPOINT REACHED returned · 15:02 user answered hold · 15:04 RULING line appended, Task 2 verify exit 0 (15:04:51) · 15:10 bookkeeping, this SUMMARY, closing commit.
- **Tasks:** 2
- **Files:** 1 product-adjacent evidence file committed (`runs.txt`), 1 decision file extended, 4 bookkeeping files (STATE / ROADMAP / REQUIREMENTS / this SUMMARY). Zero product, test, README or CHANGELOG change: the diff under `packages/`, `native/`, `tools/`, `.github/` relative to `95472fe` is empty.

## Accomplishments

- **Task 1 (auto) — full-suite gate + local 100-run ledger.** The full suite (`dart analyze --fatal-infos` + `dart test`) is green on the real libmpv v0.42.0 pinned bundle: `No issues found!`, `00:08 +239 ~2: All tests passed!` (239 passed, 2 pre-existing skips) — run on `95472fe` before collection and re-run as verify command 1 on `f4b8f44` after it. The loop command ran exactly once, as one background command, character-for-character as the plan writes it. It self-guarded the ledger (no prior rows existed, so attempt=1 opened with header `attempt=1 sha=95472fe83f5e6dd82570175bb506cb22da1c5dce utc=2026-12-05T11:05:58Z os=windows file=test/playlist_test.dart`), wrote one `run=` row per run, and finished with `DONE rows=100`: 100 rows, all `exit=0`, zero non-zero rows, first row 11:06:07Z, last row 11:21:43Z — 945 s header-to-last, 8–11 s per run, mean 9.45 s. Commit `f4b8f44` carries `runs.txt` alone (101 lines, +101/−0, message `docs(31-04): local 100-run ledger for playlist_test (FLKE-05)`).
- **Bulk-log cross-check (local only, not committed):** all 100 logs under `evidence/local-100/logs/` end `+33: All tests passed!`; every log contains the `FLKE-PROBE {"schema":"flke-probe-1"}` line with `forced.pre == forced.total == 20` (100/100), plus the natural histogram (`flke-natural-1`) and latency (`flke-latency-1`) lines — i.e. inside every one of the 100 runs, all 20 forced interleavings read the pre-burst snapshot.
- **Task 2 (checkpoint:decision, gate="blocking-human") — push gate answered hold.** Presentation materials prepared and returned at the checkpoint: the full pending-commit list (`origin/feat/mpv-master-upgrade..HEAD`, 26 commits), per-file listings for every commit touching `packages/` / `native/` / `tools/` / `.github/` (exactly 4 commits, all only under `packages/mpv_kit/`; zero change in `native/`, `tools/`, `.github/`), the pathspec-excluded product `git status` (empty), the local gate numbers, and the evidence-policy pre-check (the only `evidence/` path in the pending range is `local-100/runs.txt`; forbidden-path count 0). Section `## C. 推送闸门（2026-12-10）` was appended to `31-DECISIONS.md` with the gate-time tip (40-hex `f4b8f44242962205e99545634e41915717e4d4f6`, short `f4b8f44`), the list summary and the gate numbers. The user answered on 2026-12-10; the RULING line and the verbatim answer were appended and the Task 2 verify command exits 0.

## Task Commits

1. **Task 1: 全套件门 + 本机连续 100 次零失败台账** — `f4b8f44` (docs: `evidence/local-100/runs.txt` only)
2. **Task 2: 推送闸门——裁定 hold** — no separate commit by design: the ruling line lands in the bookkeeping commit that carries this SUMMARY (`docs(31-04): …`, following this file)

**Plan metadata:** the bookkeeping commit that carries this SUMMARY, `31-DECISIONS.md` (section C + RULING PUSH hold), `STATE.md`, `ROADMAP.md` and `REQUIREMENTS.md`. Its hash cannot be written inside the file it commits; the executor's return reports it.

## Files Created/Modified

- `.planning/phases/31-flke-playlist/evidence/local-100/runs.txt` — the FLKE-05 local credential: 1 `attempt=` header + 100 `run=` rows, LF-only, append-only, committed by explicit path.
- `.planning/phases/31-flke-playlist/31-DECISIONS.md` — new section C: presentation facts, pre-checks, gate-time sha, RULING PUSH hold line and the user's verbatim answer (+~2.5k chars, 0 deletions).
- `.planning/STATE.md`, `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md` — bookkeeping: plan counter 4 → 5 of 5, metric row, two decision lines, session hand-off (stopped_at names the hold and 31-05's stop-and-report), ROADMAP 31-04 ticked 4/5, FLKE-05 keeps its checkbox unchecked with a half-state note (local half done with the commit hash; CI half uncollected under hold).
- `.planning/phases/31-flke-playlist/31-04-SUMMARY.md` — this file.
- **Not modified, by evidence policy:** `.gitignore`, `.git/info/exclude`, everything under `evidence/` except `runs.txt`. `evidence/local-100/logs/` (100 logs, ~2.9 MB) is intentionally untracked, with no ignore-rule change — the plan's stated exception to the "no untracked generated files" commit-protocol rule, recorded here as required. The sibling directories (`evidence/local-runs/`, `evidence/probe-2026-12-04/`, `evidence/sweep-2026-12-04/`) also stay untracked.

## RULING Branches Executed (read from 31-DECISIONS.md)

| RULING | Line | Branch executed |
|---|---|---|
| D5 (gate A) | 39 | `in-file` — the loop target is inside `packages/mpv_kit/test/playlist_test.dart` |
| D6 (gate A) | 40 | `whole-file` — the loop covers the whole `test/playlist_test.dart`; the loop command's two occurrences of `test/playlist_test.dart` kept as written |
| PUSH (Task 2) | section C | `hold` — user verdict 2026-12-10, verbatim: 「暂缓推动，把gsd任务全部完成，并检查可运行与安全后再考虑推送」; no push, no `gh workflow run`, no outward action |

## The Gate Record (what the user decided on)

- **Pending push set:** 26 commits (`897706d` → `f4b8f44`). Product-path commits, exact numstat: `adf7528` playlist_test.dart +158/−11; `2caa78a` playlist_test.dart +92/−0; `1e12e73` player.dart +60/−16 and playlist_test.dart +181/−0; `5bf932a` CHANGELOG.md +9/−0, README.md +17/−11, player.dart +47/−25. The other 22 commits touch only `.planning/`.
- **Local gates at the gate:** full suite green (239 passed / 2 pre-existing skips, before and after collection); ledger 1 header + 100 `exit=0` rows / 0 failures, ~15 min 45 s, ~9.5 s per run.
- **Evidence-policy pre-check:** clean — only `evidence/local-100/runs.txt` under `evidence/` in the pending range; 0 files under the local-only evidence directories.
- **Disclosed risks (A2–A4, untested on hosted macOS/Linux):** occupier margin (200 reads ≈ 37–46 ms locally) may not survive slow runners or parallel isolates — the hard assertion fails honestly on that leg; `demuxer-lavf-list` may not exist on those verify builds — the probe fails directly, no skip. The two multi-case tests carry 5-minute hang caps (hosted-macOS ~22× slowdown precedent, runner-images #14181); the cap is not a retry and is never re-run. Any failure or infra cancel (WINDOWS.md items 4–5 precedents) would be recorded honestly without rerun. Dispatch method: pushing the feature branch triggers nothing (all four workflows' push triggers are `main`/tag only); 31-05 would dispatch `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` exactly once, attempt must be 1 with all jobs success. Hold consequence: FLKE-02 macOS-leg evidence and FLKE-05 CI evidence stay uncollected. Post-approval note: only workflow-owned `.planning/`-only doc commits may follow the approved sha.
- **The decision:** hold. Recorded as `RULING PUSH: hold | date=2026-12-10` with the verbatim answer and the interpretation beside it. No push, no dispatch, no tag, no force, no history rewriting occurred in this plan.

## Verification

| Check | Result |
|---|---|
| Task 1 `<automated>` 1 (full-suite gate) | exit 0 at `f4b8f44`: `No issues found!` / `00:08 +239 ~2: All tests passed!` |
| Task 1 `<automated>` 2 (ledger-count gate) | exit 0: attempt=1 has 100 `exit=0` rows, 0 non-zero rows, `logs/` unindexed, `.gitignore` unchanged vs `67a4b48`; re-confirmed independently by the orchestrator 2026-12-05T11:29Z |
| Task 2 `<automated>` (ruling gate) | exit 0 at 2026-12-10T15:04:51Z, on the hold form (approved-sha ancestor branch skipped by design) |
| Acceptance criteria | all five executed as written and PASS (full-suite green; ledger present with header; ≥100 `exit=0` rows in the latest attempt, 0 non-zero anywhere; header records sha/attempt/UTC/target; only `runs.txt` committed, `logs/` unindexed, `.gitignore` undiffed) |
| Plan-level verification | ledger ≥100 × `exit=0` with header sha ✓; C section with dated RULING PUSH line ✓; 0 local-only evidence paths in origin..HEAD ✓; this plan executed no push and no dispatch ✓ |

## Decisions Made

- **Ledger-first completion check.** The harness does not deliver a background command's exit to the executor; when the loop's report did not arrive live, the ledger was read first (exactly what the plan prescribes) and the decision (`DONE rows=100`, 100/100 `exit=0`) was made from it plus the loop's own output file. The loop was never launched a second time.
- **Preserved the pre-loop gate log.** Verify command 1 rewrites `.planning/tmp/p31-04-full.log`, so the pre-loop run's log was copied to `p31-04-full-gate-preloop.log` (gitignored scratch) before the verify re-ran it — both runs' outputs remain inspectable.
- **Commit body carries the loop facts.** The `f4b8f44` message records the header sha, the 100/100 result, the wall time and the intentionally-untracked logs, so the credential is self-describing in history.
- **Duration string honesty.** The STATE metric row records the 5-day/4-session wall shape (two transport interruptions) rather than a flattering single-session number.

## Deviations from Plan

None - plan executed exactly as written. The loop command ran once, verbatim; both Task 1 verify commands and the Task 2 verify command ran verbatim and exited 0; no sleep, retry, timed polling or rerun-to-green was used anywhere; the ledger was never rewritten, reordered or deleted from.

## Issues Encountered

- **Two transport interruptions, zero work lost.** (1) After Task 1's two verify commands had already exited 0, the session died on a provider quota error ("Start Plan 余额不足") mid-verification; the session switched accounts and the results were already on disk — the orchestrator independently re-confirmed the ledger gate at 11:29Z. (2) A resume attempt was stopped by the orchestrator seconds after sending, before any tool call. Neither produced a partial state: HEAD never moved except by the recorded commits.
- **`.planning/state.json` and `**/.claude/state/*` runtime churn** appears modified in every session (SDK/harness-owned). Never staged, per the standing constraint; they remain uncommitted.

## What Is Not Verified

- **FLKE-05's CI half** — the six-target native-verify run (attempt=1, all jobs success) is uncollected: the push gate was answered hold. FLKE-05 therefore remains Pending in REQUIREMENTS.md; the plan's own success criterion ("对外动作停在闸门") is met, but the CI evidence does not exist yet.
- **FLKE-02's macOS-leg evidence** — same gate, same consequence: no hosted run, so no `FLKE-PROBE` lines from `macos-15` / `macos-15-intel` job logs have been excerpted into `evidence/ci/`.
- **A2–A4** — occupier margin and `demuxer-lavf-list` availability on hosted macOS/Linux: untested, and they cannot be tested without the dispatch the user deferred.
- **Detection power (the plan's flagged assumption, carried faithfully):** 100 process-level green runs bound the residual failure rate to ≲3% at 95% confidence (pre-fix local failure rate ≈5% would have failed such a run with ≈99.6% probability) — the stronger evidence is the 20 forced interleavings inside each of the 100 runs, all of which hit the pre-burst snapshot.
- **Timeout margins on hosted legs** — the 5-minute caps on the P1 probe and the natural histogram are untested against hosted-macOS slowdown; untested, not claimed sufficient.
- **One machine** — every number above is Windows x64 on this host (Dart SDK 3.14.0, pinned bundle v0.1.9, mpv v0.42.0). Nothing here speaks for macOS, Linux or other hardware.
- **31-05's precondition is now unmet by design:** it requires an approved sha; hold means it stops-and-reports. When the user later approves, the gate must be re-walked if the branch tip has moved past `f4b8f44` with anything outside `.planning/`.

## Requirements

- **Claimed by the plan's frontmatter:** `requirements: [FLKE-05]`.
- **FLKE-05** (`REQUIREMENTS.md`): 该用例本机重复 ≥ 100 次零失败，六目标 CI 一次全绿、无需重跑.
- **Delivered:** the local half, in full — 100 consecutive zero-failure runs on the final code tree, recorded in a verifiable append-only ledger and committed (`f4b8f44`). **Not delivered:** the CI half — uncollected under RULING PUSH = hold. `REQUIREMENTS.md` keeps FLKE-05 Pending with a half-state note; `requirements mark-complete` was deliberately not run.

## User Setup Required

None — no external service configuration is required. The gate used only existing local credentials (git credential manager; an existing `gh` keyring login, verified read-only with the token masked and never printed or written).

## Known Stubs

None. No stub, skipped test, TODO/FIXME placeholder or unrun verify was introduced; the ledger and decision record carry no token-shaped strings (verified by scan). No broken-windows entry was appended: this plan leaves nothing open behind it. `.planning/WINDOWS.md` was not touched.

## Next Phase Readiness

- **31-05 is gated, not runnable:** its precondition requires an approved sha from this gate; RULING PUSH = hold means 31-05 stops-and-reports when executed. No push, no `gh workflow run` happened in this phase, and none may happen until the user revisits the gate.
- **The user's direction for the phase (recorded for the orchestrator and later plans, verbatim):** 「暂缓推动，把gsd任务全部完成，并检查可运行与安全后再考虑推送」— finish the remaining GSD pipeline first (including the verify-phase runnability/regression and security checks), then reconsider the push.
- **When the user reconsiders:** re-walk the gate if the tip has moved past `f4b8f44` with any commit outside `.planning/` (the C section states this expiry rule); otherwise 31-05 pushes the then-tip (asserting every commit since the approved sha touches only `.planning/`), dispatches native-verify exactly once, and collects the FLKE-05 CI half plus the FLKE-02 macOS-leg excerpts.
- **For the verify phase:** the full suite is green on `f4b8f44`; the two pre-existing skips are pre-Phase-31; `playlist_test.dart` has 33 tests and prints three `FLKE-PROBE` lines per whole-file run.

---

*Phase: 31-flke-playlist*
*Completed: 2026-12-10*

## Self-Check: PASSED

- **Created files on disk:** `evidence/local-100/runs.txt` (5,012 B, 101 lines, LF-only; committed content byte-identical to disk via `git show HEAD:… | cmp`) and this SUMMARY. `evidence/local-100/logs/` holds exactly 100 files named `a1-run-NNN.log`, intentionally untracked and unindexed (`git ls-files` count 0).
- **Task commits are ancestors of HEAD:** `f4b8f44`. `commits` measured, not narrated: `git rev-list --count 95472fe..HEAD` = 1 at SUMMARY write; the bookkeeping commit that carries this SUMMARY follows it (plan ledger `.git/gsd-plan-head-before-31-04` = `95472fe…`).
- **Verify commands:** Task 1's two `<automated>` commands exited 0 on 2026-12-05 (11:28:46–11:29:08Z); Task 2's `<automated>` exited 0 on 2026-12-10T15:04:51Z after the hold line landed.
- **Decision record:** `31-DECISIONS.md` has exactly one `## C` section and exactly one `- RULING PUSH: hold | date=2026-12-10` line matching the gate regex; token-shaped strings: 0 across the decision file, the ledger, STATE and REQUIREMENTS.
- **Bookkeeping:** STATE frontmatter `stopped_at` names 31-04 complete with hold and 31-05's stop-and-report; plan counter 5 of 5; two `[Phase 31]` decision lines; metric row. ROADMAP 31-04 ticked 4/5 via `roadmap update-plan-progress` (re-run after this SUMMARY landed on disk). REQUIREMENTS FLKE-05 checkbox stays unchecked with the half-state note. `.planning/state.json` and `**/.claude/state/*` untouched and unstaged (SDK-owned).
- **Machine readability:** frontmatter carries `status: complete`, measured `commits: 1`, `requirements-completed: [FLKE-05]` with the scope note, and both coverage entries with `human_judgment` set explicitly.
