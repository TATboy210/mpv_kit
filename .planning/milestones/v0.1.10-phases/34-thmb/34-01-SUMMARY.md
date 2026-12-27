---
phase: 34-thmb
plan: 01
subsystem: testing
tags: [libmpv, screenshot-raw, vo-null, thumbnail, spike, lavfi, headless-core, THMB-PROBE]

# Dependency graph
requires:
  - phase: 33 (LIFE C-#6 lease / real-libmpv test posture)
    provides: handle_lease_test.dart posture (header, _create, LEASE-PROBE evidence rows), Mpv.create contract, disposeAsync/coreDisposed teardown contracts
  - phase: 34-RESEARCH (34-01 plan head 4970fc5)
    provides: §1 screenshot mechanism chain, §3 readiness modes, §4 pinned option set, S1-S12 spike matrix, D1-D11 planner decisions
provides:
  - thumbnail_test.dart — the fixed spike carrier (S1-S12 propositions, THMB-PROBE rows per proposition); carrier for THMB-02/06/08/09 engine groups
  - 34-DECISIONS.md §A (D1-D11 planner-final machine-readable rows) + §B spike rows (D12 mode-A form, D13 S2c ruling, D14 S1 branch, D15 SC1 index)
  - Measured engine guidance: vf=scale reaches screenshot-raw under vo=null (160x90) with vf pinned BEFORE loadfile; mode-A readiness = PLAYBACK_RESTART (both variants); keep-open suppresses END_FILE at the frames=1 stop; lavfi-seek unreliability (mode-B not enabled per D7); real seekable files land exactly; compat envelope S10-S12 verdicts (mpv lands last frame on out-of-range start, JPEG quality runtime-writable, corrupt input = typed END_FILE error)
affects: [34-03 engine primitives, 34-04 real-libmpv engine, 34-05 compat facade + S13 parity, 34-06 convenience layer, 34-07 example integration + numeric acceptance]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
# Same estimateTokens scale (chars/4 over the realized diff), never a harness token count.
actuals:
  tokens: 26800   # chars/4 over the realized diff (~107k chars: thumbnail_test.dart ~950 lines + 34-DECISIONS §A/§B + deferred corroboration)
  tasks: 3
  commits: 4      # measured by task commit list: dd6b198, a040f0a, a25f11f, f4b5e77

# Tech tracking
tech-stack:
  added: []       # zero new dependencies (milestone red line upheld)
  patterns:
    - THMB-PROBE evidence rows (schema thmb-<prop>-1, key order = contract, evidence comment above each probe call — LEASE-PROBE house shape)
    - mode-A load round helper (_loadAt: set start → loadfile replace → subscribe-first PLAYBACK_RESTART → screenshot-raw video rgba, both params explicit)
    - record-not-assert for S2c/S7 (X9-FINDING shape; hit rates + landing positions recorded, never asserted to a single value)
    - scratch-probe-then-fix discipline (untracked scratch cells deleted after; red logs archived local .planning/tmp/)

key-files:
  created:
    - packages/mpv_kit/test/thumbnail_test.dart (converged from thumbnail_spike_test.dart; 18 tests, one-shot green)
    - .planning/phases/34-thmb/34-DECISIONS.md (§A D1-D11 + §B D12-D15)
  modified:
    - packages/mpv_kit/test/thumbnail_spike_test.dart (created in Task 1/2, deleted at Task 3 convergence — rename detected by git as 76% similarity)
    - .planning/phases/34-thmb/deferred-items.md (34-02's pre-existing dispose_probe entry corroborated)

key-decisions:
  - "D12 mode-A form: loadfile(replace) + file-local start + pinned pause + PLAYBACK_RESTART readiness; vf must be set before loadfile (runtime vf after restart does not re-filter the held frame — even across VIDEO_RECONFIG); frames=1 variant is latency-parity (14-16 ms) and plane-equal but its specced END_FILE signal is suppressed by keep-open"
  - "D13 S2c ruling: mode-B not enabled (D7 stands) — lavfi matrix seeks are unreliable (rate=1 jumps to EOF position with stale VO frame; rate=30 lands off-target; the t=1 'hits' were stale-frame coincidences); a real seekable file (WAV) lands exactly 0.2/0.4/0.2"
  - "D14 S1 verdict: main branch — vf=scale output IS the screenshot-raw frame under vo=null (160x90 measured); fallback branch (instantiateCodec target sizing) not taken, S9 skipped-by-verdict"
  - "D15 SC1 closure: all twelve propositions have a fixed assertion or record row; S13 parity belongs to 34-05"

metrics:
  duration: 58 min
  completed: 2026-12-13
status: complete
commits: 4
plan_head_before: 4970fc5fa15f10fac66637a85480cd34e1c865ff
plan_head_after: f4b5e77 (git rev-list --count 4970fc5..HEAD = 7; 3 of those are the concurrent 34-02 executor's commits interleaved on the same branch — 34-01 owns dd6b198, a040f0a, a25f11f, f4b5e77)
---

# Phase 34 Plan 01: THMB-01 Spike S1-S12 + Decisions §A Summary

**THMB-01 spike closed on the real v0.42.0 bundle: vf=scale reaches screenshot-raw under vo=null (main branch, 160x90), mode-A readiness = PLAYBACK_RESTART for both variants, and the P0 compat envelope (S10-S12) is verified — all fixed as 18 one-shot-green tests in thumbnail_test.dart with decisions D1-D15 machine-readable in 34-DECISIONS.md.**

## Per-task commits

| Task | Name | Commit | Files |
| ---- | ---- | ------ | ----- |
| 1 | 34-DECISIONS §A (D1-D11) + spike carrier + S1/S8 + option pin | dd6b198 | 34-DECISIONS.md, thumbnail_spike_test.dart |
| 2 | S2a/S2c readiness + T0 track-list + S3-S7 pixel face | a040f0a | thumbnail_spike_test.dart |
| 3 | S10/S11/S12/S9 + convergence to thumbnail_test.dart + §B rows | a25f11f | thumbnail_test.dart (renamed), 34-DECISIONS.md |
| — | deferred-items corroboration (docs) | f4b5e77 | deferred-items.md |

## Gate results (run before each commit)

- Task 1: `--plain-name "S1"` PASS, `--plain-name "S8"` PASS, `git diff --stat -- lib/` = 0 PASS, THMB-PROBE token ≥1 PASS; analyze clean; tracer gate re-run end-to-end PASS (⚡ expanding).
- Task 2: full spike suite PASS, THMB-PROBE count PASS, verdict-count intent ≥1 PASS (28 occurrences; the plan's literal `[1-9]` regex cannot match two digits — recorded in deferred-items), lib/ zero-diff PASS, analyze clean.
- Task 3: thumbnail_test.dart one-shot PASS (18 tests), spike file absent PASS, THMB-PROBE count 30 PASS, `DECISION D` count PASS, D12 present PASS, lib/ zero-diff PASS, analyze clean. Full package suite: 266 passed / 17 skipped / 1 failed — the 1 is `dispose_probe_test.dart` ten-segment probe, **pre-existing** (34-02 logged it with a throwaway-worktree baseline proof at 4970fc5; 34-01 corroborated via a stash-based single run — test-only diff, nothing compiled into those cells). Out of scope per the scope-boundary rule; logged in deferred-items.md.

## Spike conclusions (what the phase's first objective decided)

1. **S1 main branch holds** — `vf=scale` output is the `screenshot-raw` frame under `vo=null` (w=160 h=90 format=rgba measured). Ordering constraint fixed: the vf chain must be pinned **before** loadfile; runtime vf set after PLAYBACK_RESTART does not re-filter the already-held frame (640x360 stays, even across VIDEO_RECONFIG). Scratch red log archived locally (`p34-01-red.log`, x9 precedent).
2. **Mode-A form (D12)** — variant a (start + pinned pause + PLAYBACK_RESTART) is the engine default; variant b (frames=1 + keep-open) is latency-parity (14-16 ms per round) and plane-equal per t, but its specced END_FILE readiness signal does not fire (keep-open converts the max-frames EOF to KEEP_PLAYING silently; the 2 observed END_FILE events were replacement-stops). Both variants converge on PLAYBACK_RESTART.
3. **S2c ruling (D13, D7 stands)** — mode-B (seek reuse) is not enabled: on the lavfi matrix seeks do not land (rate=1: position jumps to the EOF frame with a stale VO frame; rate=30: 1.0 target lands at 1.6; the t=1 "hits" were stale-frame coincidences), so frame identity is unverifiable there; a real seekable file (WAV probe) lands exactly (0.2/0.4/0.2). A later re-eval must use real seekable media.
4. **Pixel mechanism face** — S3 alpha 230400/230400 at 0xFF (force-0xFF red line stands; scan idempotency pinned); S4 stride always positive and ≥ w*4 (baseline/transpose/flip: 2560/1472/2560 — negative stride not constructible); S5 access-references=no refuses the m3u outright (END_FILE error, no FILE_LOADED, reference absent from playlist — demux_playlist.c open_file returns -1, confirmed in vendored source); S6 w/h swapped 360x640 + upright content (container-rotate metadata gap recorded per Open Q6); S7 10-bit drift 0 at the sampled frame + setrange endpoints pinned (black ∈ {0,16}, white ∈ {235,255}).
5. **Compat envelope (S10-S12)** — out-of-range start=60: mpv lands on the last frame itself (RESTART + frame available — keep-open retention holds); the D11 clamp still absorbs (duration preread → clamped load grabs a frame). JPEG relay: `screenshot-jpeg-quality` is runtime-writable (A8 closed), FF D8/FF D9 magic verified, five-outlet finally deletes, zero residue. Corrupt input: typed END_FILE(error), zero uncaught throw, zero sidecar residue — the 34-05 null-conversion basis.
6. **Measured caveats recorded** — lavfi graph duration misreports 1.0 at FILE_LOADED and 3.0 after RESTART on a 4 s source (real containers report true durations — WAV 4.0 — so D11's preread path is sound on real files); sws color quirks on some primaries (green round-trips as [1,128,1] while red/white are exact) noted in scratch logs; S2a/S2c frame identity therefore anchored on cross-variant plane equality + mpv-authoritative time-pos instead of absolute yuv color asserts.

## Deviations from Plan

### Auto-fixed issues (Rules 1-3)

**1. [Rule 1 - Bug] S2a variant-b readiness signal falsified and redesigned**
- **Found during:** Task 2 (scratch probes P4/Q3)
- **Issue:** The plan's variant-b recipe expected MPV_EVENT_END_FILE as the readiness signal; on the real bundle keep-open suppresses it (test hung waiting for an event that never fires), and the original concat-graph color source had non-advancing PTS (start=1 skipped everything and showed the last frame).
- **Fix:** Both variants converge on PLAYBACK_RESTART (variant b = frames=1 + keep-open + RESTART); frame identity anchored on cross-variant plane equality + mpv's restart position (time-pos closeTo t) + per-second digest distinctness instead of absolute yuv color asserts (green round-trips as [1,128,1] — unreliable); S2c redesigned onto reference digests + real-file position probe after the seek-landing anomalies were measured.
- **Files modified:** thumbnail_test.dart (S2a/S2c groups, evidence rows)
- **Commit:** a040f0a, a25f11f

**2. [Rule 3 - Blocking] S5 confound removal**
- **Found during:** Task 2
- **Issue:** The plan's ".m3u pointing to a second lavfi file" could not isolate access-references: av:// URIs in playlists are "unsafe" without --load-unsafe-playlists (the on-branch hung), and playlist-count alone cannot distinguish declined-vs-expanded.
- **Fix:** Referenced entry made a real local file (pure-Dart minimal WAV bytes, zero deps); off-branch asserts no FILE_LOADED + reference absent from playlist + END_FILE(error); on-branch recorded (loaded, entry = ref.wav).
- **Files modified:** thumbnail_test.dart (S5 group)
- **Commit:** a040f0a

### Process notes (not deviations in outcome)

- `gsd_run` is unavailable in this execution environment — STATE/ROADMAP/REQUIREMENTS updates were applied by direct edits with the same content the SDK verbs would write; WINDOWS.md ledger population skipped (optional, best-effort).
- A concurrent 34-02 executor committed to the same branch during this plan (6e9205d, ee7021d, 557fb6a) — plan-head ledger 4970fc5 preserved; my commits are the four listed above; no protected-surface overlap (their lib/ commit is their plan's business; my lib/ diff stayed zero).
- Task 1's S1 test ordering follows the measured constraint (vf before loadfile) instead of the plan's literal load→restart→set-vf sequence — the red log for the literal sequence is archived locally; this is the red→green discipline the plan itself prescribes.

## Auth gates

None — no authentication was required anywhere in the plan.

## Known Stubs

None — every proposition has either a fixed assertion or a record row; no placeholder/TODO patterns in the created files.

## Threat Flags

None — no security-relevant surface beyond the plan's threat model (S11/S12 temp-file handling is T-34-03, mitigated by the five-outlet finally + zero-residue asserts; access-references isolation is T-34-02, asserted enforced).

## Self-Check: PASSED

- `packages/mpv_kit/test/thumbnail_test.dart` — FOUND (18 tests, one-shot green, analyze clean)
- `.planning/phases/34-thmb/34-DECISIONS.md` — FOUND (15 DECISION rows + notes; grep "DECISION D" = 17 lines incl. header references)
- `packages/mpv_kit/test/thumbnail_spike_test.dart` — correctly ABSENT (convergence rename detected by git, 76% similarity)
- Commits dd6b198 / a040f0a / a25f11f / f4b5e77 — all ancestors of HEAD (f4b5e77)
- lib/ zero-diff, .github untouched, no goldens touched, no isolate introduced, no new dependencies
