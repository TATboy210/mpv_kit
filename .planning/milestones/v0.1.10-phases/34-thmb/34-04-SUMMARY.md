---
phase: 34-thmb
plan: 04
subsystem: mpv_kit thumbnail real-libmpv worker
tags: [thumbnail, libmpv, mode-A, screenshot-raw, D9, pregenerate, dispose-to-zero, THMB-PROBE]
requires:
  - "34-01 (34-DECISIONS §A/§B rows: D12 mode-A form, D14 S1 main branch, D11 clamp, D9 taxonomy — consumed read-only)"
  - "34-03 (frozen engine API face: ThumbnailEngine/FetchFn/aliveWorkerCount seams + fitIntoBox/cacheKeyFor)"
provides:
  - "MpvWorkerFetchAdapter — the real worker behind the default ThumbnailWorkerFactory: resident headless core (bare Mpv.create secureDefaults + pinned §4 set), D12 mode-A round with vf+start riding loadfile file-local options, D9 classification, probe memo (dims+duration per source)"
  - "THMB-02 negative paths end-to-end: audioOnly / noVideoTrack (.ass NOTHING_TO_PLAY face) / corruptOrDrm ×2 / networkStream pre-load reject (zero loadfile port) / seekFailure 兜底 net — each with a reason assertion + zero-throw proof"
  - "D1 percent-10 default unblocked: worker duration preread (probeDurationMs) resolves the key face; engine.fetch(timeMs: null) succeeds via the mpv-native percent syntax with the A7 absolute fallback"
  - "THMB-08: four dispose paths + idle reclaim all assert aliveWorkerCount == 0 (thmb-dispose-1 ×5); teardown = Phase 32 disposeAsync + coreDisposed per core, zero hand-rolled timeout/kill"
  - "THMB-06 real face: mixed-table pregenerate progress (truthful triple 1/3/2), failure isolation, cancelled 只减 total invariants"
  - "THMB-05 real half: maxConcurrent=2 smoke — two real cores, in-flight peak == 2 (thmb-conc-1)"
affects: ["34-05 (compat facade consumes the never-throw face)", "34-07 (numeric gates consume the measured round shape; example integration)", "34-06 already consumed the frozen face (wave 3)"]
tech-stack:
  added: []            # zero new dependencies (T-34-SC honored)
  patterns:
    - "loadfile file-local options carry vf+start (measured basis: a runtime vf set between loads fires a chain-reinit PLAYBACK_RESTART of the still-loaded probe file and races the stale VO frame; the options face is 7/7 deterministic)"
    - "manual event subscriptions (listen + cancel in finally, onDone/onError complete the race) — pending firstWhere futures on the sync broadcast stream complete with StateError at stream close and would turn teardown into a throwing path"
    - "round-identity guard: a superseded (timed-out) round re-checks its seq before issuing screenshot/stop — a late stop would kill the next round's playback"
    - "END_FILE(reason: stop) faces ignored by every race — they are the replace face, never a genuine failure"
    - "probe memo (dims+duration per source, cap 32 clear-on-overflow): repeat rounds of one source run ONE loadfile instead of two"
key-files:
  created: []
  modified:
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart (MpvWorkerFetchAdapter + default factory wiring + D1 null-time queue/re-key + onWorkerDisposed hook + _FnWorker slimming)
    - packages/mpv_kit/test/thumbnail_test.dart (engine-real / THMB-06 / THMB-05 / THMB-08 groups: 19 new tests, 37 total)
key-decisions:
  - "Round form deviation (measured, Rule 1): the plan's probe-stop-then-load face retained the last VO frame (keep-open=always) and a runtime vf set between loads (a) fired a chain-reinit restart that stole the main race's signal and (b) raced file-local option inheritance — replaced by loadfile file-local options (start + vf born with the file), 7/7 deterministic across same-source/different-t, different-source/different-box, clear and restore faces; probe rows archived locally (.planning/tmp/p34-04-red.log + scratch probes, deleted before commit)"
  - "Duration read moved post-PLAYBACK_RESTART (T0 measured note): the FILE_LOADED face reads null/1.0 non-deterministically on synthetic sources (portrait graph reads 0 — would misclassify unsupportedContent); the restart face is consistently populated; real containers report true durations on both faces"
  - "noVideoTrack end-to-end face: the plan's suggested anullsrc variant carries an audio track (audioOnly) — the .ass subtitle-only file (demuxed, zero media tracks, NOTHING_TO_PLAY) is the honest noVideoTrack face on this bundle; classification keys fileError==MpvError.nothingToPlay.code on END_FILE(error)"
  - "Plan-text arithmetic correction (Rule 1): the mixed-table test's literal completed==1/failed==1/total==2 drops one of the two negative sources — truthful triple (1, 3, 2) asserted with the Pitfall-8 invariants"
  - "thumbfast speed candidates (vd-lavc-fast/threads/skiploopfilter/sws-scaler/msg-level) NOT adopted — no spike comparison data; conservative default stands (34-07 numeric gates may revisit)"
metrics:
  duration: 58 min
  completed: 2026-12-13
  tasks: 3
  files: 2
status: complete
commits: 4
plan_head_before: 56a868facc4befc5dd71135b48a1e35bfb7f3dff
plan_head_after: baf9b45 (git rev-list --count 56a868f..HEAD = 7; 3 of those are the concurrent 34-06 executor's commits interleaved on the same branch — 34-04 owns 9ddde9e, 19a8f3c, 99658a3, baf9b45)
actuals:
  tokens: 20700        # chars/4 over the realized diff (82949 chars: engine ~1000 lines rewritten + 19 tests added)
  tasks: 3
  commits: 4
---

# Phase 34 Plan 04: THMB Real-Libmpv Engine (mode-A worker + pregenerate + 4-path dispose) Summary

**One-liner:** The 34-03 orchestration skeleton is wired to a real headless libmpv worker — `MpvWorkerFetchAdapter` runs the D12 mode-A round per request with the vf chain and start position riding loadfile file-local options, classifying every D9 face typed; THMB-02 negative paths, THMB-06 pregenerate progress, THMB-08 dispose-to-zero (four paths + idle) and THMB-05 real-concurrency are all CI-measured on the real v0.42.0 bundle in 37 green tests.

## Per-task commits

| Task | Name | Commit | Files |
| ---- | ---- | ------ | ----- |
| 1 | MpvWorkerFetchAdapter — real worker + mode-A round + D9 negatives end-to-end (THMB-02) | 9ddde9e | thumbnail_engine.dart, thumbnail_test.dart |
| 2 | Pregenerate mixed-table progress + failure isolation + real maxConcurrent=2 smoke (THMB-06/05/03 CI half) | 19a8f3c | thumbnail_test.dart |
| 3 | THMB-08 four dispose paths + idle reclaim zero survivors | 99658a3 | thumbnail_test.dart |
| — | D9 seekFailure 兜底 face end-to-end (plan-verification closure) | baf9b45 | thumbnail_test.dart |

## Gate results (run before each commit)

| Gate | Command | Result |
|---|---|---|
| Task 1 RED | `dart test test/thumbnail_test.dart --plain-name "engine-real"` | **9 tests / 0 passed** — all failing on the planned face (`disposed` instead of typed results); log archived `.planning/tmp/p34-04-red.log` (local, gitignored) |
| Task 1 tests | `dart test test/thumbnail_test.dart` | **28/28 green** (18 spike + 10 engine-real) |
| Task 1 negative gates | `grep -rn "createClient" lib/src/thumbnail/ \| wc -l` / `grep -rn "Isolate\." …` | **0 / 0** PASS |
| Task 1 evidence gate | `grep -c "THMB-PROBE" test/thumbnail_test.dart` | **40** (matches [2-9][0-9]) PASS |
| Task 1 analyze | `dart analyze --fatal-infos` | No issues found |
| Task 1 protected surface | `git diff -- core/ player/ ffi/ api_freeze_test.dart .github` | **empty (zero-diff)** |
| Task 2 tests | `dart test test/thumbnail_test.dart` | **31/31 green**; analyze clean |
| Task 3 tests | `dart test test/thumbnail_test.dart` | **36/36 green**; analyze clean |
| Task 3 full suite | `dart test` (one-shot, 不重跑) | **317 passed / 17 skipped / 1 failed** — the only failure is `dispose_probe_test.dart` (WINDOWS #16 baseline: ten-segment subprocess collection below the 12-row floor on this machine, proven pre-existing at pristine head by 34-02, corroborated by 34-01/34-03; excluded from gate accounting per the named-gate protocol; file untouched) |
| Task 3 teardown gate | `grep -rn "terminateDestroy\|Isolate\.kill\|\.kill(" lib/src/thumbnail/` | **0** — zero hand-rolled teardown logic; the only `Timer(` is the S5-documented idle reclaim (34-03 boundary) |
| api freeze | `dart test test/api_freeze_test.dart` | **passed** (zero drift) |
| Final | `dart test test/thumbnail_test.dart` | **37/37 green**; analyze clean |

## What Was Built

- **MpvWorkerFetchAdapter** (`@visibleForTesting`, in thumbnail_engine.dart — barrel face unchanged, api_freeze zero drift): one lazily-created resident headless core per adapter (D6), bare `Mpv.create(secureDefaults: true)` + the §4 pinned set (D2 budgets; optionNotFound tolerance inherited). Round (D12 form): probe load → FILE_LOADED track-list dims → PLAYBACK_RESTART drain → duration (post-restart, T0 basis) → D9 pre-classification → fitIntoBox → main loadfile **carrying `start=<t>` + `vf=scale=w=W:h=H` as file-local options** → PLAYBACK_RESTART race (END_FILE(reason: stop) = the replace face, ignored) → `screenshot-raw video rgba` (both params explicit, Pitfall 1) → S4 stride check → trailing stop. Engine-default requests send `start=10%` (D1 mpv-native resolver) with the A7 absolute-seconds single fallback; explicit requests are D11-clamped against the probed duration. networkStream pre-check rejects non-file schemes before ANY loadfile (T-34-02; zero-loadfile observation port). Rounds never throw; a superseded (timed-out) round re-checks its identity before issuing further commands; manual subscriptions cancelled in `finally`.
- **Engine wiring**: the default `workerFactory` builds the real adapter; `timeMs: null` requests now queue under a provisional key and re-key onto the resolved D3 face after the worker's duration preread (the WINDOWS #17/#18/#19 stubs are closed); `onWorkerDisposed` observation hook on the default constructor (THMB-08 idle-path callback wait); the worker-dispose hook fires engine-side through the single `_disposeWorker` exit (both dispose paths).
- **Tests** (19 new, 37 total in thumbnail_test.dart): success round (160x90 fit-in-box, rgba, stride, D3 key), portrait swap + never-upscale, D9 negatives ×6, D11 clamp, D1 default, worker option read-back (Pitfall 3), mixed-table pregenerate + cancel face, maxConcurrent=2 real smoke (test-built factory + counting wrapper — peak == 2), THMB-08 five zero-survivor paths. THMB-PROBE rows emitted by 34-04: thmb-fetch-1 ×11 lines (success/portrait+never-upscale/five D9 negatives/option read-back/D11 clamp/D1 default/dispatch-net), thmb-pregen-1 ×2, thmb-conc-1 ×1, thmb-dispose-1 ×5 — 49 THMB-PROBE tokens total in the file (measured `grep -c`, gate range [20-99]), alongside the 34-01 spike schemas (thmb-spike-1/s2a/s2c/track/s3-s12).

## Deviations from Plan

### Auto-fixed issues (Rules 1-3)

**1. [Rule 1 - Bug] Round form redesigned onto loadfile file-local options (vf + start)**
- **Found during:** Task 1 GREEN (measured failures: screenshot returned the probe's stale 640x360 frame; a probe load misclassified corruptOrDrm on a `stop` END face)
- **Issue:** The plan's probe-stop-then-load face with a runtime vf set between loads (a) retains the last VO frame across the stop (keep-open=always), (b) a runtime `vf` set on the still-loaded probe file fires a chain-reinit PLAYBACK_RESTART that steals the main race's restart signal, and (c) the replacement file's chain races file-local option inheritance — the screenshot grabbed the stale frame (360x640 measured). Separately, pending `firstWhere` futures on the sync broadcast events stream completed with StateError at stream close, turning teardown into a throwing path.
- **Fix:** vf + start ride the loadfile file-local options argument (`loadfile uri replace 0 'start=…,vf=scale=…'` — the 0.38+ 4-arg signature; the repo's matrix is 0.41/0.42) so the file's chain is born scaled; races use manual subscriptions (listen + cancel in `finally`, onDone/onError completing the race) and ignore END_FILE(reason: stop) (the replace face). Verified 7/7 deterministic across same-source/different-t, different-source/different-box, clear and restore faces (scratch probes deleted before commit; log archived locally).
- **Files modified:** thumbnail_engine.dart
- **Commit:** 9ddde9e

**2. [Rule 1 - Bug] Duration read moved post-PLAYBACK_RESTART**
- **Found during:** Task 1 GREEN (portrait source + a repeat s1 probe read duration 0 at FILE_LOADED — non-deterministic null/1.0/0 faces; the portrait graph would have misclassified unsupportedContent)
- **Issue:** The FILE_LOADED duration face is unreliable on synthetic sources (T0 note corroborated: FILE_LOADED reads null or 1.0 while the restart face is consistently populated).
- **Fix:** The probe reads the duration after its restart drain; only positivity matters (D9 face + D11 clamp). Real containers report true durations on both faces (S2c WAV probe).
- **Files modified:** thumbnail_engine.dart
- **Commit:** 9ddde9e

**3. [Rule 1 - Bug] Engine fetchFn closure dropped the original `timeMs`**
- **Found during:** Task 1 GREEN (the success round keyed t=100 — the adapter read every engine-dispatched round as engine-default because the closure set only `resolvedTimeMs`)
- **Issue:** The adapter distinguishes the D1-default face by `request.timeMs == null`; the closure never carried it.
- **Fix:** The closure passes `timeMs: request.timeMs` through; the adapter's key face matches the engine's (t=2000 measured).
- **Files modified:** thumbnail_engine.dart
- **Commit:** 9ddde9e

**4. [Rule 1 - Bug] Plan-text arithmetic correction (mixed table)**
- **Found during:** Task 2
- **Issue:** The plan's Test 1 expectation `completed==1 && failed==1 && total==2` drops one of the two negative sources of the specified three-item table (normal + audio-only + corrupt both fail typed).
- **Fix:** Truthful triple asserted: completed==1, failed==2, total==3, with the Pitfall-8 invariants (completed monotonic; completed+failed == total) and failure isolation (the corrupt item processed after the audio-only failure). Recorded here per the deviation ledger.
- **Files modified:** thumbnail_test.dart
- **Commit:** 19a8f3c

**5. [Rule 3 - Blocking] noVideoTrack end-to-end source re-grounded**
- **Found during:** Task 1 RED design (empirical probes, scratch cells deleted)
- **Issue:** The plan's suggested zero-track source ("lavfi anullsrc 变体") carries an audio track on the real bundle (the audioOnly face); every attempted zero-track candidate (empty m3u, srt, ssa, nullsink, empty file) fails with UNKNOWN_FORMAT/NOTHING_TO_PLAY error faces.
- **Fix:** The subtitle-only .ass file is the honest noVideoTrack face: demuxed, zero video and zero audio tracks, mpv ends with NOTHING_TO_PLAY (fileError -16) — the classification maps `fileError == MpvError.nothingToPlay.code` to noVideoTrack and every other error face to corruptOrDrm. `.planning/WINDOWS.md` row 18/19 faces likewise resolved by the wired default.
- **Files modified:** thumbnail_engine.dart, thumbnail_test.dart
- **Commit:** 9ddde9e

**6. [Rule 3 - Blocking] THMB-06 cancel test gating**
- **Found during:** Task 2
- **Issue:** The plan's "立即 cancelAll" lands before the async* batch body starts (its epoch baseline is captured on a later microtask), so the cancel was absorbed as the baseline and the batch ran to completion.
- **Fix:** The test waits for the zero-progress event (event-driven — the batch body has started and the first round is in flight), then cancels; no polling.
- **Files modified:** thumbnail_test.dart
- **Commit:** 19a8f3c

## Auth Gates

None — no authentication was required anywhere in the plan.

## Known Stubs

None — every plan truth has a fixed assertion; no placeholder/TODO patterns in the modified files. The probe memo's file-change staleness edge is a documented limitation (results remain protected by the D3 (size, mtime) invalidation; the memo covers dims/duration only), not a stub. WINDOWS.md rows 17/18/19 are marked closed with resolution references (9ddde9e).

## Threat Flags

None — no security-relevant surface beyond the plan's threat model: T-34-02 (networkStream pre-load reject + access-references=no pinned + read-back asserted, zero loadfile port), T-34-06 (secureDefaults on the worker core, read-back asserted), T-34-04 (mpv-internal scaling via vf, D2 budgets, never-upscale, concurrency default 1), T-34-01 (option read-back pinned; thumbnail/ zero shared-sub-client construction), T-34-SC (zero new dependencies).

## Self-Check: PASSED

- `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart` — FOUND (MpvWorkerFetchAdapter + default factory wiring; analyze clean)
- `packages/mpv_kit/test/thumbnail_test.dart` — FOUND (37 tests, one-shot green; THMB-PROBE tokens 49)
- Commits 9ddde9e / 19a8f3c / 99658a3 / baf9b45 — all ancestors of HEAD (verified below)
- Protected surface zero-diff (core/player/ffi/api_freeze/.github/goldens untouched); 34-DECISIONS.md untouched (禁改 honored)
- WINDOWS.md rows 17/18/19 → closed with resolution refs; row 16 (dispose_probe baseline) untouched/open, file untouched
