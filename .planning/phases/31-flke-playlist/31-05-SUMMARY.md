---
phase: 31-flke-playlist
plan: 05
subsystem: testing
tags: [flke-02, flke-05, native-verify, ci-evidence, push-gate, approved, six-target-ci, macos-leg, evidence-ledger, one-shot]

# Dependency graph
requires:
  - phase: 31-flke-playlist
    provides: "31-04: push gate record (31-DECISIONS.md section C), gate-time tip f4b8f44242962205e99545634e41915717e4d4f6, committed FLKE-05 local credential evidence/local-100/runs.txt (attempt=1 @ 95472fe…, 100/100 exit=0); RULING PUSH answered hold 2026-12-10, then approved @f4b8f44242962205e99545634e41915717e4d4f6 on 2026-12-11 (committed 9c74e55)"
  - phase: 31-flke-playlist
    provides: "31-02/31-03: the dispatch-scheduling probe and FLKE-01..04 groups in packages/mpv_kit/test/playlist_test.dart (three FLKE-PROBE schemas per whole-file run); gate A rulings S1 native-verify-only, D2 occupier=demuxer-lavf-list count=200 rounds=20, D4 default-reporter"
provides:
  - "FLKE-05's CI half: one approved fast-forward push (886bb35..9c74e55) followed by exactly one native-verify.yml dispatch — run 48589215323, attempt=1, conclusion=success, headSha = pushed tip, all 12 jobs success including all six Dart-test legs; no rerun anywhere"
  - "FLKE-02's macOS-leg evidence: committed append-only ledger evidence/ci/ci-runs.txt with the verbatim flke-probe-1 lines from macos (macos-15) and macos (macos-15-intel) — forced.pre == forced.total == 20 (RULING D2 rounds) on both slowest legs — plus all six legs' flke-probe-1 / flke-natural-1 / flke-latency-1 lines and verify=/remote= read-only reconciliation rows"
  - "Hosted answers to the flagged assumptions: A2/A3 (occupier margin on macOS/Linux) and A4 (demuxer-lavf-list availability there) hold on real data — enqueue-read max 18080 us vs occupier min 38155 us on the worst leg (macos-15-intel), >2x headroom on every leg"
affects: [verify-phase, phase-31-close, FLKE-02, FLKE-05]

# Actuals (#2632) — pairs with the plan's `estimate` (26000 tokens) to calibrate future estimates.
# Same estimateTokens scale (chars/4 over the realized diff), never a harness token count.
actuals:
  tokens: 8650    # chars/4 over the realized diff (added+removed chars): ledger (4789) + this SUMMARY (21960) + STATE (+3700/-1799) + ROADMAP (+686/-105) + REQUIREMENTS (+918/-635) = 34592 chars; the plan's estimate (26000) assumed one CI session — the actual span covered the hold stop plus the approved session
  tasks: 2
  commits: 5      # MEASURED: git rev-list --count dc97793…..HEAD at SUMMARY write = 5 — f2241b3 (hold-session bookkeeping), 055b164 (orchestrator phase gates), 9c74e55 (the user's approval ruling), 1d3c017 (Task 1 ledger), 4bca24f (Task 2 appendix); the closing metadata commit that carries this SUMMARY follows it

commits: 5
plan_head_before: dc97793c1329d8a51e0418e5e4ca06a278ba0456
plan_head_after: 4bca24f526c35d78abe41c9d2cfee52dffb8797b   # at SUMMARY write; the closing metadata commit follows (hash in the executor's return)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "One-shot CI credential: exactly one fast-forward push after a recorded approved-sha ruling, exactly one workflow dispatch, attempt must be 1, conclusion read once, every job row and every evidence line excerpted verbatim into an append-only ledger, then verify=/remote= read-only reconciliation rows — any failure would have been recorded verbatim and stopped, never re-run"

key-files:
  created:
    - .planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt
    - .planning/phases/31-flke-playlist/31-05-SUMMARY.md
  modified:
    - .planning/REQUIREMENTS.md
    - .planning/STATE.md
    - .planning/ROADMAP.md

key-decisions:
  - "Executed on the 2026-12-11 approval: RULING PUSH = approved @f4b8f44242962205e99545634e41915717e4d4f6 (user verbatim 「批准推送」 + sha-echo, committed 9c74e55); the gate re-walk asserts passed first (approved sha is a HEAD ancestor; f4b8f44..9c74e55 touches only .planning/), then one push, one dispatch"
  - "Ledger hygiene: only ci-runs.txt committed (by explicit path, two commits); the 3.5 MB run log stays in gitignored .planning/tmp/p31-ci.log, never committed; zero token-shaped strings in the ledger (negative-grep gates pass)"
  - "FLKE-02 and FLKE-05 flipped to Complete in REQUIREMENTS.md via requirements ready-ids + mark-complete after both halves were evidenced; sub-bullet notes rewritten from the hold/Pending state to the achieved state"

patterns-established:
  - "Gate-approval hand-off: a hold ruling parks the plan as stop-and-report; a later approved-sha ruling re-opens it with the same preconditions (ancestor check, planning-only span, branch/refspec/HEAD identity, clean product status, proxy + gh liveness) re-asserted read-only before the single push"

requirements-completed: [FLKE-02, FLKE-05]   # verbatim copy of this plan's `requirements` frontmatter field; both are genuinely complete: requirements mark-complete was run after the CI evidence landed (checkboxes + traceability flipped to Complete)

# Coverage metadata (#1602) — one entry per shipped deliverable.
coverage:
  - id: D1
    description: "Approved push executed exactly once: fast-forward 886bb35..9c74e55 on feat/mpv-master-upgrade (no force, no tag), after the gate re-walk asserts (approved sha ancestor of HEAD, zero non-.planning/ paths in f4b8f44..9c74e55, branch == refspec == HEAD, pathspec-excluded product status clean, gh keyring login, proxy ls-remote reachable)"
    requirement: FLKE-05
    verification:
      - kind: other
        ref: "git merge-base --is-ancestor f4b8f44… HEAD = exit 0; git log --format= --name-only f4b8f44..9c74e55 non-.planning/ path count = 0; git branch --show-current = feat/mpv-master-upgrade and rev-parse branch == rev-parse HEAD"
        status: pass
      - kind: other
        ref: "git -c http.proxy=http://127.0.0.1:7897 push origin feat/mpv-master-upgrade -> '886bb35..9c74e55  feat/mpv-master-upgrade', exit 0; T=$(git rev-parse HEAD) = 9c74e5552a0cccbf7676f62da5bb901d1093a59b"
        status: pass
    human_judgment: false
  - id: D2
    description: "One-shot CI condition (FLKE-05 CI half): exactly one dispatch of native-verify.yml; run 48589215323 with attempt=1, conclusion=success, headSha equal to the pushed tip; all 12 jobs success including the six Dart-test legs (linux x2, macos x2, windows x2)"
    requirement: FLKE-05
    verification:
      - kind: other
        ref: "gh workflow run executed once (exit 0); gh run view 48589215323 -> {\"attempt\":1,\"conclusion\":\"success\",\"headSha\":\"9c74e5552a0cccbf7676f62da5bb901d1093a59b\"}; per-job --jq TSV lists 12 jobs, conclusion=success on every line, including linux (ubuntu-24.04), linux (ubuntu-24.04-arm), macos (macos-15), macos (macos-15-intel), windows (windows-2025, CLANG64, x64), windows (windows-11-arm, CLANGARM64, arm64)"
        status: pass
      - kind: other
        ref: "Task 1 <automated> verify command 1 exit 0 (header attempt=1 conclusion=success; >=6 success Dart-leg job rows; >=2 flke-probe-1 lines; both macOS legs carry \"pre\":20,\"total\":20 with K=20 extracted from RULING D2; zero token-shaped strings)"
        status: pass
    human_judgment: false
  - id: D3
    description: "FLKE-02 macOS-leg evidence: verbatim FLKE-PROBE lines from the two slowest legs recorded in the committed ledger — macos (macos-15): enqueueReadUs 138-2695 us vs occupierTotalUs 13405-26268 us; macos (macos-15-intel): 723-18080 us vs 38155-106422 us; forced.pre == forced.total == 20 on both"
    requirement: FLKE-02
    verification:
      - kind: other
        ref: "ledger greps: '^job=macos (macos-15) line=FLKE-PROBE ' containing \"pre\":20,\"total\":20 count >= 1, same for macos-15-intel (inside Task 1 verify command 1, exit 0)"
        status: pass
    human_judgment: false
  - id: D4
    description: "Append-only evidence ledger committed with read-only reconciliation: 1 workflow header + 12 job rows + 16 FLKE-PROBE evidence lines (all six legs x three schemas) + verify= (gh run view re-read equals header) + remote= (ls-remote tip equals header sha); Task 2 <automated> verify exit 0"
    requirement: FLKE-05
    verification:
      - kind: other
        ref: "Task 2 <automated> verify command exit 0 (>=6 distinct legs with FLKE-PROBE lines; >=2 flke-natural-1 lines; verify= and remote= rows present and well-formed; zero token-shaped strings); reconciliation checks: run-view {attempt:1,success,9c74e55…} == header, ls-remote 9c74e5552a0cccbf7676f62da5bb901d1093a59b == header sha"
        status: pass
    human_judgment: false

# Metrics
duration: 2 sessions (2026-12-10 hold stop 5 min + 2026-12-11 approved execution ~25 min incl. CI wait)
completed: 2026-12-11
status: complete
---

# Phase 31 Plan 05: Six-Target CI One-Shot Green + macOS-Leg Evidence Summary

**One approved fast-forward push (`886bb35..9c74e55`), one native-verify dispatch, one read-only conclusion — run 48589215323 came back attempt=1, conclusion=success, all 12 jobs green including all six Dart-test legs, and the verbatim macOS `flke-probe-1` lines (`"pre":20,"total":20` on macos-15 and macos-15-intel) are committed in `evidence/ci/ci-runs.txt`: FLKE-05 and FLKE-02 are achieved, no rerun anywhere.**

## Performance

- **Duration:** two sessions — 2026-12-10: hold ruling → stop-and-report executed (5 min, commit `f2241b3`); 2026-12-11: approval → push → dispatch → CI wait → evidence → bookkeeping (~25 min active + CI wait)
- **Timeline (UTC):** 12-10 15:11 hold-branch session (precondition asserts, zero outward actions, hold SUMMARY committed `f2241b3`) · user approved push on 12-11 (`approved @f4b8f44…`, committed `9c74e55`) · 12-11 session: gate re-walk asserts all green · push once (`886bb35..9c74e55`, exit 0) · `gh workflow run` once (exit 0) · run 48589215323 created 12-10T16:09:45Z with headSha == T on first probe · one background `gh run watch --exit-status` · run completed attempt=1 success · 16:2x: conclusion re-verified read-only, full log pulled to gitignored temp (3.5 MB, 22565 lines), ledger written (19 lines) · `1d3c017` (Task 1) · verify 1 + verify 2 exit 0 · six-leg excerpts + verify=/remote= reconciliation appended (33 lines) · `4bca24f` (Task 2) · Task 2 verify exit 0 · bookkeeping.
- **Tasks:** 2
- **Files:** 1 evidence ledger created (33 lines) + 3 bookkeeping files + this SUMMARY. Zero product, test, workflow or README/CHANGELOG change.

## Accomplishments

- **Task 1 (auto) — approved push + one-shot CI + macOS evidence into the ledger.** All five precondition asserts re-run read-only and green before any outward action: `RULING PUSH: approved @f4b8f44242962205e99545634e41915717e4d4f6 | date=2026-12-11` (31-DECISIONS.md line 106), `git merge-base --is-ancestor` exit 0, zero non-`.planning/` paths in `f4b8f44..HEAD`, branch `feat/mpv-master-upgrade` with `rev-parse branch == rev-parse HEAD`, pathspec-excluded product status empty, `gh auth status` keyring login (token masked, never printed), proxy `ls-remote` reachable. Push executed exactly once: fast-forward `886bb35..9c74e55`, no force, no tags. Dispatch executed exactly once: `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` exit 0. Run 48589215323 located on the first probe with headSha == T and attempt=1; watched once in the background; conclusion read once: `{"attempt":1,"conclusion":"success","headSha":"9c74e5552a0cccbf7676f62da5bb901d1093a59b"}`. Full log pulled to gitignored `.planning/tmp/p31-ci.log`; the two macOS jobs' FLKE-PROBE lines excerpted verbatim with `command grep -a` + the plan's awk; ledger written (header + all 12 job rows + 6 macOS evidence lines) and committed `1d3c017`.
- **Task 2 (auto) — six-leg appendix + read-only reconciliation.** The other four legs' FLKE-PROBE lines appended verbatim (16 evidence lines total: flke-probe-1, flke-natural-1, flke-latency-1 on every leg). `verify=` row appended after re-reading `gh run view` and confirming attempt/conclusion/headSha equal the ledger header; `remote=` row appended after `ls-remote` confirmed the remote tip equals the header sha. Committed `4bca24f`.
- **The flagged assumptions are answered by real hosted data.** On every one of the six legs all 20 forced interleavings hit the pre-burst snapshot (`"pre":20,"total":20`), and the occupier margin holds everywhere — enqueue-read max 18080 us (macos-15-intel) against occupier min 38155 us on that leg, >2x headroom; `demuxer-lavf-list` exists on all hosted verify builds (the probe ran and produced data on all six).

## Task Commits

1. **Task 1: 推送批准的分支尖端、派发一次 native-verify、只读一次结论并入账** — `1d3c017` (docs: `evidence/ci/ci-runs.txt` only, 19 lines)
2. **Task 2: 六条腿的 FLKE-PROBE 摘录与只读对账** — `4bca24f` (docs: ledger append-only update, +14 lines)
3. **Hold-session bookkeeping (same plan, 2026-12-10):** `f2241b3` — the stop-and-report SUMMARY + STATE/ROADMAP/REQUIREMENTS while the ruling was hold

**Plan metadata:** the closing metadata commit carrying this SUMMARY + STATE + ROADMAP + REQUIREMENTS follows; its hash is reported in the executor's return. The measured plan span (`dc97793..4bca24f`) additionally contains two orchestrator-side commits: `055b164` (phase gates — validation audit, security verdict, advisory review) and `9c74e55` (the approval ruling itself).

## Files Created/Modified

- `.planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt` — the phase's CI credential: 33 lines, append-only across the two commits (never overwritten): 1 `workflow=` header, 12 `job=… job_id=… conclusion=success` rows (every job of the run), 16 verbatim `job=… line=FLKE-PROBE {…}` evidence rows, `verify=` and `remote=` reconciliation rows. No token-shaped strings (gated).
- `.planning/tmp/p31-ci.log` (3.5 MB, gitignored, untracked) — the full run log; never committed, kept only as local scratch.
- `.planning/REQUIREMENTS.md` — FLKE-02/FLKE-05 checkboxes + traceability flipped to Complete via `requirements ready-ids` + `mark-complete`; sub-bullet notes rewritten to the achieved state.
- `.planning/STATE.md`, `.planning/ROADMAP.md` — position/metrics/session and plan-progress updates for the completed phase.

## RULING Branches Executed (read from 31-DECISIONS.md)

| RULING | Line | Branch executed |
|---|---|---|
| PUSH | 100 then 106 | `hold` (2026-12-10) → stop-and-report executed first; then `approved @f4b8f44242962205e99545634e41915717e4d4f6` (2026-12-11, user verbatim 「批准推送」 + sha-echo, committed `9c74e55`) → single push + single dispatch executed under the recorded approval |
| S1 (gate A) | 41 | `native-verify-only` — the six-target evidence is the single native-verify run 48589215323 |
| D2 (gate A) | 37 | `occupier=demuxer-lavf-list count=200 rounds=20` — the committed macOS lines carry `"pre":20,"total":20` |

## The Six-Leg Evidence (verbatim rows committed in `evidence/ci/ci-runs.txt`)

| Leg | forced (rounds) | enqueueReadUs | occupierTotalUs | margin |
|---|---|---|---|---|
| macos (macos-15) | pre=20, total=20 | 138–2695 | 13405–26268 | ~5–49x |
| macos (macos-15-intel) | pre=20, total=20 | 723–18080 | 38155–106422 | ~2.1–146x |
| linux (ubuntu-24.04) | pre=20, total=20 | 262–1003 | 10808–24607 | ~10.8–94x |
| linux (ubuntu-24.04-arm) | pre=20, total=20 | 233–4102 | 16747–47703 | ~4.1–205x |
| windows (windows-2025, CLANG64, x64) | pre=20, total=20 | 368–1319 | 14435–32069 | ~10.9–87x |
| windows (windows-11-arm, CLANGARM64, arm64) | pre=20, total=20 | 264–1267 | 12844–29441 | ~10.2–112x |

Each leg also committed its `flke-natural-1` histogram (k=100) and `flke-latency-1` samples (20 per leg; hosted medians 291.5–932.5 us, worst max 3923 us) — A5's cross-platform latency data now covers six hosted legs plus the local Windows host.

## Verification

| Check | Result |
|---|---|
| Task 1 `<automated>` verify 1 | exit 0: header `attempt=1 conclusion=success`; ≥6 success Dart-leg job rows; ≥2 `flke-probe-1` lines; both macOS legs carry `"pre":20,"total":20` (K=20 from RULING D2); 0 token-shaped strings in ledger + decisions |
| Task 1 `<automated>` verify 2 | exit 0: ledger `approved=` == ruling-approved `f4b8f44…`; ledger `sha=` `9c74e55…` is its descendant; `git merge-base --is-ancestor` + `git diff --quiet <A> <S> -- . ':(exclude).planning/**'` both clean |
| Task 2 `<automated>` verify | exit 0: 6 distinct legs with FLKE-PROBE lines; 6 `flke-natural-1` lines (≥2 required); `verify=` and `remote=` rows well-formed; 0 token-shaped strings |
| One-shot invariants | exactly one push, exactly one `gh workflow run`, exactly one `gh run watch`, attempt=1, zero reruns, zero re-dispatches, zero code changes during the run |

## Decisions Made

- **Two-session execution honored the gate instead of bypassing it.** The 12-10 hold was executed as a real stop (zero outward actions); the 12-11 approval re-opened the plan with every precondition re-asserted read-only before the single push — the approved sha, not the current tip, remained the authorization anchor.
- **Ledger written by scripted assembly from machine-extracted rows** (gh TSV + `command grep -a` + the plan's awk) so every job row and evidence line is verbatim from the run, not retyped.
- **Watch parked on one background command** per the orchestrator split; conclusion was never polled to green-chase — read once at completion, then re-verified read-only.

## Deviations from Plan

None - plan executed exactly as written. The hold session was the plan's own precondition branch; the approved session ran Task 1 steps 1-7 and Task 2 verbatim, with the only sequencing concession being the orchestrator-directed background watch park between dispatch and conclusion.

## Issues Encountered

- **Non-gating annotation observed, recorded without action:** the watch stream showed an annotation line `X 0 tests passed, 1 failed.` under `integration-test (windows-2025, windows, …)`; that job's authoritative conclusion is `success` and the run's conclusion is `success`. The six Dart legs are the acceptance targets and are all green. Recorded here for the verifier; no rerun, no investigation-forcing action taken.
- **Job count note:** the coordinator's summary said "13 jobs"; `gh run view --json jobs` returns 12 for this run and all 12 are recorded in the ledger. The ledger records what the API returns, per the plan.

## What Is Not Verified

- The `integration-test (windows-2025, …)` annotation's cause (see Issues) — not investigated; the job and run conclusions are both success, and FLKE-05's acceptance is defined on the six Dart legs.
- macOS leg coverage of the `hwdec-samples`/`sanitizers` internals — out of this plan's scope; those jobs' conclusions are recorded, their internals are Phase 17/12 gates, not re-verified here.
- No security claim is made anywhere in this SUMMARY.

## Requirements

- **Claimed by the plan's frontmatter:** `requirements: [FLKE-02, FLKE-05]`.
- **FLKE-02 — Complete.** Reproduction half (31-02, local Windows) + the slowest-macOS-leg evidence (this plan): verbatim `flke-probe-1` rows for macos-15 and macos-15-intel committed with `pre == total == 20`.
- **FLKE-05 — Complete.** Local half (31-04: 100-run ledger `f4b8f44`, 100/100 `exit=0`) + CI half (this plan: one dispatch, attempt=1, all six Dart legs success, no rerun, ledger `1d3c017` + `4bca24f`).
- `requirements ready-ids` returned both IDs ready; `mark-complete` flipped both checkboxes and traceability rows; the sub-bullet notes were rewritten from the hold/Pending wording to the achieved wording.

## User Setup Required

None outstanding. The GitHub path used the existing keyring login (`gh auth status`, token masked); the token was never printed, written, or passed via `GH_TOKEN`; the local proxy `127.0.0.1:7897` carried git and gh traffic as planned.

## Known Stubs

None. No stub, skipped test, TODO/FIXME, or placeholder was introduced; the ledger contains no token-shaped strings (negative-greps pass inside both verify gates). No broken-windows entry: nothing is left open behind this plan.

## Next Phase Readiness

- **Phase 31 is functionally complete:** all five plans executed, FLKE-01..05 all Complete in REQUIREMENTS.md, the phase's CI and macOS evidence committed. Ready for `/gsd:verify-work 31` — the full suite was green at `f4b8f44`/`9c74e55` locally, and the hosted six-target run is green at `9c74e55` with attempt=1.
- **The branch is now pushed:** `origin/feat/mpv-master-upgrade` == `9c74e55`; future phases (32 LIFE, 33 channel guard, 34 THMB, 35 PERF, 36 REL) build on this tip; no pending outward action remains from Phase 31.
- **The dispatch pattern is reusable:** the one-shot ledger pattern (single push + single dispatch + attempt=1 + append-only verbatim ledger + read-only reconciliation) is what Phase 36's REL-04 release chain gates build on.

---

*Phase: 31-flke-playlist*
*Completed: 2026-12-11*

## Self-Check: PASSED

Checks actually run:

- **Created files on disk:** `evidence/ci/ci-runs.txt` exists (33 lines: 1 header + 12 job rows + 16 evidence rows + verify= + remote=) and is committed across `1d3c017` + `4bca24f` (diff-filter shows no deletions; only ci-runs.txt in both commits). This SUMMARY exists.
- **Task commits are ancestors of HEAD:** `1d3c017`, `4bca24f` (and `f2241b3`). `commits` measured: `git rev-list --count dc97793..HEAD` = 5 at SUMMARY write (f2241b3 hold bookkeeping, 055b164 orchestrator gates, 9c74e55 approval ruling, 1d3c017, 4bca24f); the closing metadata commit follows (plan ledger `.git/gsd-plan-head-before-31-05` = `dc97793…`).
- **Verify commands:** Task 1 verify 1 and verify 2 exited 0 (run verbatim after `1d3c017`); Task 2 verify exited 0 (run verbatim after `4bca24f`).
- **One-shot invariants re-checked at close:** exactly one push (git reflog/output `886bb35..9c74e55`), exactly one dispatch, `gh run view` attempt=1 success headSha=`9c74e55…`; `evidence/ci/ci-runs.txt` untouched after `4bca24f` (git status clean for the file); `.planning/tmp/p31-ci.log` gitignored and untracked.
- **Bookkeeping:** REQUIREMENTS FLKE-02/FLKE-05 `[x]` + traceability Complete (via mark-complete); STATE/ROADMAP updated for the completed phase; `.planning/state.json` and `**/.claude/**` / `**/.mimosa/**` never staged.
- **Machine readability:** frontmatter carries `status: complete`, measured `commits: 3`, `requirements-completed: [FLKE-02, FLKE-05]` (genuinely complete; mark-complete was run), four coverage entries all `human_judgment: false` with passing verification refs.
