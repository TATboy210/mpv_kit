---
schema_version: 1
open_count: 17
waived_count: 0
fixed_count: 2
total_count: 19
last_updated: 2026-12-12T21:12:11.787Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 10 | deviation | example/integration_test/impeller_smoke_test.dart | 226 | 10-02 harness part-1 readiness gate is unsatisfiable: it requires a resize event that only setSize produces, so the D-05 workload never runs | open |  | 2026-10-24T17:52:23.481Z |  |
| 2 | 10 | unrun-verify | .planning/phases/10-composition-spike/10-07-PLAN.md |  | 10-07 Task 2 (single-point fix + 10-round proof) not executed: Task 1 diagnosis is not-reproduced; soak abort did not recur | open |  | 2026-10-25T05:15:18.779Z |  |
| 3 | 12 | unrun-verify | .planning/phases/12-renderbackend-seam/12-06-PLAN.md |  | 12-06 Task 2 CI gate (integration-test reason regex on 52341e1) not awaited at user request | fixed |  | 2026-10-26T13:34:09.399Z | 2026-10-27T02:04:54.892Z |
| 4 | 24 | unrun-verify | .planning/milestones/v0.1.8-phases/24-lcyc/evidence/ci-runs.txt | 22 | macOS integration-test cell (BACKEND-MATRIX platform=macos + W10 first-run v0.1.6-pre) never ran: hosted-runner infra cancel x2 (GAP-H2); open for Phase 24 VERIFICATION | open |  | 2026-11-30T18:05:47.291Z |  |
| 5 | 26 | unrun-verify | .github/workflows/native-verify.yml | 473 | GAP-H2-recurrence (26-04): native-verify run 46702119232 on 352606d had macos (macos-15) build job 142838220726 infra-cancelled (runner_name empty, steps=0), skipping dependent integration-test job 142848972092 including the 3 Linux A4K steps (lavapipe/llvmpipe/software); retries stopped per escalation rule, open for Phase 26 VERIFICATION | fixed | Closed by 3d127e5 (integration-test decoupled from macos builds) + workflow_dispatch run 46828916093 on headSha 3d127e5: 12/12 jobs success incl. integration-test (ubuntu-24.04) job 143298399795 with all 3 Linux A4K legs executed green (vulkan/gpu-next chainsPassed=12 cacheFiles=288; opengl/gpu chainsPassed=12 cacheFiles=408; software softwareGateOk=true typed reason) and integration-test (windows-2025) job 143298474636 (BACKEND-MATRIX d3d11/software ok, vulkan typed unavailable, REQUIRE-HWDEC-NEGATIVE ok exit=1). macos-15-intel attempt-1 single playlist concurrency test flake (playlist_test.dart:601) passed on --failed rerun (228/2 skip). | 2026-12-02T04:22:48.518Z | 2026-12-02T08:05:00.000Z |
| 6 | 32 | unrun-verify | packages/mpv_kit/test/fixtures/c5_probe_cell.dart |  | 32-01 ten-segment collection: the two I-helper cells produced no measurement in the authorized fresh collection (evidence/probe-2026-12-11/run1.log, 14/16 cells >= the 12-line gate bar) - I-helper:idle aborted exit 3 with empty stderr on BOTH isolated runs (reproducible F3, 32-DECISIONS.md section F3) and I-helper:busy hung to the 120 s cell cap (exit -9); the two cells are recorded decision data for the 32-03 D1 menu (V2 helper carrier broken on Windows), not a defect to fix in this phase | open |  | 2026-12-11T08:18:16.234Z |  |
| 7 | 32 | deviation | packages/mpv_kit/lib/src/core/mpv.dart |  | 32-04 api_freeze zero-deletion gate vs the single-line _seams[Mpv] literal: instance-member seam registration would reformat the literal and trip the deletion-line guard - the two observation ports (disposePlatformBlockUsForTesting, pumpStoppedForTesting) landed as same-library extension members (MpvDisposeObservationForTesting), invisible to the class-reflection freeze; registered additively as _extensionSeamsPhase32 beside _seams; the RULING-grepped names are byte-identical; open for the 32-06 close (and the planner's next revision) to ratify or re-shape | open |  | 2026-12-11T13:45:00.000Z |  |
| 8 | 32 | deviation | packages/mpv_kit/test/fixtures/c5_probe_cell.dart |  | 32-04 authorized mitigation correction (user escalation, orchestrator-verified): _CrtSetReportMode/_CrtSetReportFile are DEBUG-CRT-only exports (error 127, recorded crtRedirect=unavailable) - the release valve _set_error_mode(_OUT_TO_STDERR) was added to every libmpv-loading entry (c5_probe_cell.dart, f2_cell.dart, mpv_test.dart; F2-MITIG gains a seterrmode column); first in-vivo capture of the ta.c:291 canary assert text in the I-helper:idle stderrTail, no dialog; evidence run3-amendment.log local-only; planner ratifies next revision | open |  | 2026-12-11T13:45:00.000Z |  |
| 9 | 32 | deviation | packages/mpv_kit/test/failure_injection_test.dart |  | 32-05 Rule 2: crash-dialog mitigation valves (kernel32 SetErrorMode SEM_FAILCRITICALERRORS\|SEM_NOGPFAULTERRORBOX + ucrtbase _set_error_mode(_OUT_TO_STDERR), guarded lookups with honest degradation) installed in failure_injection_test.dart main() - the entry now hosts the dispose-period fault-injection group that deliberately provokes the teardown fault window, so a native crash (finding semantics) must surface as a fast exit + captured stderr, never a modal dialog; extends the #8 precedent's entry set (3 libmpv-loading entries -> 4); suite unattended green x3 | open |  | 2026-12-11T14:13:32.000Z |  |
| 10 | 32 | deviation | .planning/phases/32-life-c-5-mpv-dispose/evidence/golden-2026-12-11/golden-run1.log |  | 32-05 Rule 3: the plan's action (both golden-gate outputs into one golden-run1.log, sha256 appended after run_all) and its verify gate (tail -n 1 == ALL rc=0) are mutually unsatisfiable in naive append order - the log was composed as [sha256 segment][run_all segment] with per-segment source comments so the tail-line gate holds; both segments verbatim from single runs, no rerun, no baseline change; evidence stays local-only untracked | open |  | 2026-12-11T14:13:32.000Z |  |
| 11 | 32 | unrun-verify | .planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt |  | 32-06 single dispatch run 48805988907 (attempt=1, conclusion=failure, zero rerun): LIFE-01/LIFE-02 three-platform evidence incomplete - linux ×2 green with full data (block gate idle 1251/796µs busy 30102/30273µs ≤ 90000µs PASS, 14 C5-PROBE + 2 C5-FINDING rows each), macos (macos-15) red at the T-BLOCK busy gate (Expected ≤ 90000 / Actual <108780>, 1.21× over the ×10 factor - the caveat=macos-linux-unmeasured design bought its first hosted datum, slow-runner class per runner-images #14181 ~22× precedent), macos-15-intel red at brew setup (python@3.15 link exit 1, zero Dart output), windows ×2 red at native mpv_kit_native_tests 0xc0000135 STATUS_DLL_NOT_FOUND 8/21 suites (zero Dart output, runner-infra class - 31's green run used the same workflow, phase touched nothing in native/); first macOS F3 datapoints recorded (I-helper:idle crash -6 SIGABRT, I-helper:busy crash 1 - V2 carrier also crashes on macOS); achievement ruling routes to the user; follow-up = user-authorized fix cycle (T-BLOCK re-target from the 108780µs datum + re-walked gate C + NEW dispatch) | open |  | 2026-12-11T17:04:35.000Z |  |
| 12 | 32 | unrun-verify | .planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt |  | 32-06 authorized follow-up dispatch run 48841230651 (attempt=1, conclusion=failure, zero rerun; T-BLOCK re-target 200000µs factor=25 landed as 588e25e before the re-walked gate C): LIFE-01/LIFE-02 three-platform evidence STILL incomplete - macos-15-intel SUCCESS with the FIRST macOS block datapoints under 200000µs (idle 1735µs / busy 34850µs PASS; brew self-healed) and linux ×2 SUCCESS (idle 981/858µs busy 30579/29764µs PASS) - macOS busy varies an order of magnitude between runs (34850 vs the red-leg 108780) confirming the caveat's runner-variance warning, both values PASS under the new target; macos (macos-15) CANCELLED with the WINDOWS #4/#5 infra signature (steps=0, runner_name empty, cancelled without starting - zero Dart output); windows ×2 DLL_NOT_FOUND 0xc0000135 8/21 suites DETERMINISTIC recurrence (runner-image drift: run 48589215323 green on the same workflow two days prior; phase touched nothing in native/ or .github - zero Dart output); macOS F3 datapoints recurred same-signature (I-helper idle crash -6, busy crash 1); ledger two sections (red-leg preserved + follow-up purpose=plan-a-follow-up, 145 rows); achievement ruling routes to the user together with the protected-surface .github/workflows fix options (windows dependency-DLL staging, macos runner cancel) - never self-executed | open |  | 2026-12-11T18:16:36.000Z |  |
| 13 | 33 | deviation | .planning/phases/33-life-c-6-method-channel/33-03-PLAN.md | 148 | 33-03 Task 2 verify's windows-guard anchor (git diff --quiet 7fcc4ed -- packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp) is unsatisfiable once Task 1 lands - the working tree already carries Task 1's +5/-1, so the literal gate can never pass; executor corrected the anchor to the Task 1 completion commit 5321793 per the fails_when/acceptance-criterion intent (zero diff relative to the Task 1 completion state, i.e. Task 2 must not touch Task 1's landed guard); every other clause ran verbatim and passed; product code zero deviation (three-platform diff verbatim per plan); open for planner ratification next revision | open |  | 2026-12-12T07:52:00.000Z |  |
| 14 | 33 | unrun-verify | .planning/phases/33-life-c-6-method-channel/evidence/ci/ci-runs.txt |  | 33-07 single dispatch run 48962727631 (attempt=1, conclusion=failure, zero rerun) on pushed tip be649bd (approved 6080ba7, gate ruling recorded in 33-DECISIONS §B): LIFE-07 hosted lease evidence obtained on linux x2 ONLY (8 lease-entry-1 rows, 4 scenarios per leg; macos-15 bonus 4 os=macos rows recorded-not-gated per RULING HOSTED-LEGS pending(GAP-H2)); LIFE-08/LIFE-09 stale-handle hosted rows NOT obtained - windows x2 red at the native mpv_kit_native_tests render_vk smoke step, 8/21 suites FAIL exit 3221225781 / 0xc0000135 STATUS_DLL_NOT_FOUND (render_vk_smoke render_vk_smoke_drm render_vk_smoke_gpu render_vk_smoke_gpu_drm stream_bridge render_d3d11_smoke render_d3d11_smoke_gpu render_d3d11_smoke_cache; Ok 10/Fail 8/Skipped 3; native build succeeded; Dart tests never reached, zero windows Dart output) = deterministic recurrence of the WINDOWS #11/#12 runner-image class (48589215323 green on the same workflow 2026-12-09; phase 33 pushed zero native/ or tools/ changes - gate-audited); integration-test job skipped (needs windows build) so BOTH integration shards never ran; macos-15-intel red at brew link (zero Dart output, 32-06 #11 same class); macos-15 SUCCESS (first green macos Dart leg incl. X9 idle crash -6 + 4 lease rows, recorded-not-gated); X9 hosted datapoints: linux x2 all cells exit 0 (two passes each), linux-arm playing cell crash -6 (libmpv.so+0xc67a8), macos-15 idle cell crash -6 (mp_play_files/core_thread) - F3-family, RULING X9 known-limitation context; ledger ci-runs.txt local untracked with leg-red + gaph2-datapoint rows; follow-up = user ruling on LIFE-07/08/09 attainment (two-shard gate unmet: windows x2 red, integration x2 skipped) + protected-surface .github fix options (windows dependency-DLL staging per 32-06 #12, macos shard restoration) - never self-executed | open |  | 2026-12-12T12:06:00.000Z |  |
| 15 | 33 | unrun-verify | .planning/phases/infra-ci-2026-12/evidence/ci/ci-runs.txt |  | infra-ci-2026-12 authorized fix dispatch run 48995073537 (attempt=1, conclusion=failure, zero rerun) on pushed tip fe8b0c0 (approved 1c9df4d, RULING PUSH in infra-ci-2026-12 DECISIONS section): FIFTH datapoint for the windows 0xc0000135 class and FIRST fix attempt - WINDOWS #12 staging option (commit 1c9df4d, ntldd -R closure to stage-native/ + PATH prepend) executed and validated mechanically (114 DLLs staged, stage-native wired into the test process PATH per run log) yet the signature is byte-identical (8/21 suites render_vk_smoke* + stream_bridge + render_d3d11_smoke* FAIL 0xc0000135 STATUS_DLL_NOT_FOUND, Ok 10/Fail 8/Skipped 3, Dart tests never reached, both arch legs) - CONCLUSION: the missing DLL is outside the ntldd-resolvable closure (unresolved imports are silently dropped by the staging grep filter), the #12-registered mechanism is INERT for this failure class; closure diff vs green run 48589215323 shows only a benign libcurl/TLS-family shrink (upstream msys2 change); integration-test skipped again (needs windows) so LIFE-08/09 hosted rows, MD-01 linux stale_handle first-run, and the restored macos-15 shard mechanic all remain UNEXERCISED; linux x2 lease rows x8 green (gated), macos-15 Dart green recorded-not-gated (4 lease + 2 X9 rows), macos-15-intel brew link red same infra class; ledger ci-runs.txt local untracked with full verbatim rows + next-probe options; follow-up = user ruling on the diagnostic dispatch option (name the missing DLL via import-table dump step) or alternative fix - never self-executed | open |  | 2026-12-13T00:00:00.000Z |  |
| 16 | 34 | unrun-verify | packages/mpv_kit/test/dispose_probe_test.dart |  | 34-02 Task 2 full-suite tail gate (dart test -> All tests passed) unobtained on this Windows real machine: dispose_probe ten-segment collection degrades below the 12-row floor (10-11 C5-PROBE rows collected) with five crash cells (P-prologue:bridged-blocked, P-shutdown:blocked-readers, P-shutdown:idle-bridge, H-join:stuck-source Dart exit 1; I-helper:idle/busy exit -1073740791 0xC0000409 STATUS_STACK_BUFFER_OVERRUN) - worsening recurrence of the #6/#8 F3 family, now beyond the two I-helper cells recorded at 32-01 (which collected 14/16 rows on this machine 2026-12-11); proven NOT caused by 34-02: identical failure at pristine plan head 4970fc5 in a throwaway worktree (collected 11 rows, 5 C5-FINDING rows, same crash cells), while 34-02's diff (enum + optional screenshot param + docs) is not in any executed cell path; suite minus dispose_probe_test.dart and 34-01's in-flight thumbnail_spike_test.dart is green +248 ~17 (lifecycle soak skip-by-default); 34-02 file-set discipline forbids touching the 32-01 harness - recorded in .planning/phases/34-thmb/deferred-items.md; owner = 32-01 lifecycle maintainers / Windows real-machine verification leg | open |  | 2026-12-12T19:20:47.000Z |  |
| 17 | 34 | stub | packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart | 437 | Default-construction engine has no wired worker (plan-mandated null delegation): fetch/pregenerate land typed disposed until 34-04 fills MpvWorkerFetchAdapter via ThumbnailWorkerFactory | closed | resolved by 34-04 commit 9ddde9e: the default workerFactory wires MpvWorkerFetchAdapter (real resident headless core, D12 mode-A round) — default-construction fetch/pregenerate now fetch for real; THMB-08 zero-survivor + D1 default tests green | 2026-12-12T20:35:27.488Z |  |
| 18 | 34 | stub | packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart |  | facade sends timeMs:null (D1 engine default) — committed engine resolves typed disposed until 34-04 duration preread; same resolution as row 17 | closed | resolved by 34-04 commit 9ddde9e: worker duration preread (probeDurationMs) resolves the D1 default — engine.fetch with timeMs omitted succeeds via the percent path (thmb-fetch-1 d1-default row) | 2026-12-12T21:12:02.484Z |  |
| 19 | 34 | stub | packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart |  | public-ctor default path lazily creates engine with null factory - fetches land typed disposed until 34-04 wires the default factory | closed | resolved by 34-04 commit 9ddde9e: ThumbnailEngine default factory now wires the real worker, so the facade lazily-created default engine fetches for real | 2026-12-12T21:12:11.787Z |  |
| 20 | 34 | unrun-verify | .github/workflows/native-verify.yml |  | WINDOWS #15 CLOSED — authorized full-dir fix dispatch run 50104281282 (attempt=1, judged once, zero rerun; workflow_dispatch on pushed tip 32be08a per 34-DECISIONS §C delegated ruling 「自动推进任务，我睡觉去了」): fix bfdb72a = wholesale MSYS2 runtime DLL staging ($MSYSTEM_PREFIX/bin/*.dll, both staging blocks) + objdump delay-import dump diagnostic, replacing the closure-by-import-scan (row 15: incomplete by construction); RESULT: windows-2025 CLANG64 x64 GREEN and windows-11-arm CLANGARM64 arm64 GREEN — first windows native-test legs green since 48589215323, the 0xc0000135 8/21-suite signature is gone; patch-drift/sanitizers/hwdec-samples green; remaining reds are NEW hosted shapes recorded as row 21 (linux apt external 403, macos-15-intel brew known class, macos-15 render-load drift); integration-test + flutter-video-coverage skipped (downstream of red builds, so P34 hosted integration shards still unexercised) | closed | resolved by bfdb72a verified green in run 50104281282 (both windows arch legs) | 2026-12-18T01:20:00.000Z | 2026-12-18T01:20:00.000Z |
| 21 | 34 | unrun-verify | .github/workflows/native-verify.yml |  | run 50104281282 remaining hosted reds (attempt=1, zero rerun; NOT #15 — windows legs green per row 20): (a) linux (ubuntu-24.04) red at "Install dependencies": apt fetch of packages.microsoft.com/ubuntu/24.04/prod InRelease → 403 Forbidden "repository is no longer signed" — EXTERNAL Microsoft-repo failure on runner image 20261129.29, zero relation to the workflow change (the step's own package list was never reached); (b) macos-15-intel red at "Install dependencies": brew class same as rows 14/15 (gaph2-datapoint family); (c) macos-15 red: native render "[libmpv_render] Loading failed." with MoltenVK VK_ERROR_FEATURE_NOT_PRESENT warnings during meson suites — NEW image-drift shape (macos-15 Dart was green in 48995073537), needs its own authorized diagnostic cycle; P34 hosted integration shards therefore still pending — any re-dispatch is a NEW authorized cycle (one dispatch per gate honored) | open |  | 2026-12-18T01:20:00.000Z |  |
| 22 | 34 | unrun-verify | .github/workflows/native-verify.yml |  | mitigation-verify cycle run 50240731125 (attempt=1, judged; third authorized dispatch 2026-12-18): apt guard VERIFIED (both linux legs passed Install dependencies — the 403 flake is gone); macos-15 Dart leg GREEN (path-3 Duration.zero fix verified — was the 348/1 leg); windows x64+arm64 GREEN again (#15 fix stable across two consecutive runs); NEW datapoints: (a) patch-drift red = check_matrix.py self-audit KeyError (the 34-gates macos matrix include-form change was made without updating the audit reader — orchestrator miss, fixed same-day: audit now parses include-form + asserts record_only flags + audits JOB-level continue-on-error with the intel exception documented; local rc=0); (b) linux x2 Dart tests 348/1 = dispose_probe_test I-helper cells (idle timeout exit -9 / busy crash exit 1) — the #6/#8/#16 flaky subprocess family surfacing on hosted linux for the first time (last linux Dart green fe8b0c0 predated the entire P34 face; P34 diff touches no probe/cell/ffi code; local quiet-run proven environmental at pristine head per #16); recorded open for a dedicated dispose_probe-hardening cycle | open |  | 2026-12-18T02:30:00.000Z |  |
| 22 | 34 | unrun-verify | .github/workflows/native-verify.yml |  | RESOLVED in run 50255155132 (same-day verification cycle, attempt=1, **conclusion=SUCCESS** — the milestone's first fully-green native-verify): patch-drift GREEN (check_matrix.py include-form+job-level audit fix verified on CI); linux x2 Dart GREEN (dispose_probe flake did NOT recur — row 22a one-off datapoint stands); windows x64+arm64 GREEN (third consecutive — #15 permanently closed); macos-15 GREEN (path-3 fix verified); **integration-test x3 GREEN (linux/macos/windows) — the P34 hosted integration shards ran and passed for the first time (previously skipped 3 runs)**; flutter-video-coverage GREEN; sole red = macos-15-intel record-only (Homebrew Tier 3 brew link, by-design non-gating) | closed | resolved by c6343cd verified in 50255155132 (verdict success) | 2026-12-18T02:30:00.000Z | 2026-12-18T09:05:00.000Z |
| 23 | 35 | unrun-verify | .github/workflows/native-verify.yml |  | P35 annotation-tree hosted leg run 50307077566 (attempt=1, judged; dispatch after phase complete 16d03d3): windows x64+arm64 GREEN (3rd+ consecutive), macos-15 GREEN, patch-drift/sanitizers GREEN — **the 11-line L3 annotation introduces zero hosted regression on three platforms**; NEW environmental datapoint: linux ubuntu-24.04 x64 Dart tests 348/1 — `thumbnail_test.dart` T0 track-list probe "FILE_LOADED exposes video track dims and duration" reads lavfi duration **0.0** (Expected >0) — the documented lavfi duration-misreport quirk (34-01: FILE_LOADED 1.0 / RESTART 3.0 vs real 4.0) worsening under the runner image 20261129.29 distro-ffmpeg (SAME image as the row-21 apt 403; Dart also drifted 3.14.3→3.14.4 on the image); NOT the annotation (same commit passes windows/macos/linux-arm); integration+coverage skipped downstream; macos-15-intel record-only red as designed. Engine impact = none by design: D1 percent-path + A7 duration-preread fallback absorb misreported duration (34-04 worker preread); candidate for a T0 test-shape hardening (assert dims + tolerate duration<=0 with fallback-path coverage) in a future authorized cycle | open |  | 2026-12-18T14:10:00.000Z |  |
| 24 | 36 | unrun-verify | .github/workflows/native-verify.yml |  | Release-gate cycle 50240731125-family (three dispatches @51963ff, attempt=1 each, judged 2026-12-19): flutter-plugin SUCCESS (INT-1/INT-2/ANGLE — 35-04 hosted handover line CLOSED); release dry-run **publish=skipped assertion PASSED** (REL-03 mechanism proof — publish face inert without tag); native 7/11 gating jobs green. RED set (all environmental/structural, zero product attribution; GATE: RED + stop-and-report per ROADMAP:728, 36-03 not started): (a) linux-arm64 T0 lavfi-duration 0.0 in BOTH release + native runs (row 23 family extended to arm64 — deterministic on arm64 ffmpeg; x64 T0 did NOT recur this round, flake signature on x64); (b) release macos-arm64 infra-cancel zero steps (hosted pool external, P33 :234 precedent); (c) release macos-x64-intel sample-generation step brew python@3.15 link conflict (row 22 Tier 3 family; product build 4 steps ALL success — red is SI-sample helper only). Dispositions registered: T0 test-shape hardening candidate (tolerate duration<=0; engine A7/D1 fallback absorbs by design) + intel sample step exclusion candidate + arm64 infra re-roll on next dispatch — all user-ruling face | open |  | 2026-12-19T08:30:00.000Z |  |
| 24 | 36 | unrun-verify | .github/workflows/native-verify.yml |  | RESOLVED — hardening mini-cycle (c5a4422f: T0 duration probe → tryGetProperty null-tolerant record-not-assert per the production contract thumbnail_engine.dart:1308 + D1/A7 fallback; release.yml intel sample steps scoped off Tier 3) verified by re-verification cycle attempt=1: **native-verify 50358906072 SUCCESS** (linux x64+arm64 green incl. arm64 T0 fix; windows x2; macos-15; patch-drift; **integration x3 green**; coverage green; sole red = intel record-only) + **release 50358914686 SUCCESS — six-target matrix ALL GREEN first time** (incl. macos-x64 intel sample-step isolation + linux-arm64) + publish=skipped mechanism proof. Release-gate conditions satisfied: six-target CI green + golden/gates green (35-04) + P31-35 VERIFICATIONs passed + SI item RED-user-override per user 「方案 a」 | closed | resolved by c5a4422f verified in 50358906072/50358914686 | 2026-12-19T08:30:00.000Z | 2026-12-19T14:55:00.000Z |

````json
[
  {
    "id": 1,
    "kind": "deviation",
    "phase": "10",
    "file": "example/integration_test/impeller_smoke_test.dart",
    "line": 226,
    "description": "10-02 harness part-1 readiness gate is unsatisfiable: it requires a resize event that only setSize produces, so the D-05 workload never runs",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-10-24T17:52:23.481Z",
    "resolved_at": null,
    "milestone": "v2.0"
  },
  {
    "id": 2,
    "kind": "unrun-verify",
    "phase": "10",
    "file": ".planning/phases/10-composition-spike/10-07-PLAN.md",
    "line": null,
    "description": "10-07 Task 2 (single-point fix + 10-round proof) not executed: Task 1 diagnosis is not-reproduced; soak abort did not recur",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-10-25T05:15:18.779Z",
    "resolved_at": null,
    "milestone": "v2.0"
  },
  {
    "id": 3,
    "kind": "unrun-verify",
    "phase": "12",
    "file": ".planning/phases/12-renderbackend-seam/12-06-PLAN.md",
    "line": null,
    "description": "12-06 Task 2 CI gate (integration-test reason regex on 52341e1) not awaited at user request",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-10-26T13:34:09.399Z",
    "resolved_at": "2026-10-27T02:04:54.892Z",
    "milestone": "v3.0"
  },
  {
    "id": 4,
    "kind": "unrun-verify",
    "phase": "24",
    "file": ".planning/milestones/v0.1.8-phases/24-lcyc/evidence/ci-runs.txt",
    "line": 22,
    "description": "macOS integration-test cell (BACKEND-MATRIX platform=macos + W10 first-run v0.1.6-pre) never ran: hosted-runner infra cancel x2 (GAP-H2); open for Phase 24 VERIFICATION",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-30T18:05:47.291Z",
    "resolved_at": null,
    "milestone": "v0.1.8"
  },
  {
    "id": 5,
    "kind": "unrun-verify",
    "phase": "26",
    "file": ".github/workflows/native-verify.yml",
    "line": 473,
    "description": "GAP-H2-recurrence (26-04): native-verify run 46702119232 on 352606d had macos (macos-15) build job 142838220726 infra-cancelled (runner_name empty, steps=0), skipping dependent integration-test job 142848972092 including the 3 Linux A4K steps (lavapipe/llvmpipe/software); retries stopped per escalation rule, open for Phase 26 VERIFICATION",
    "status": "fixed",
    "reason": "Closed by 3d127e5 (integration-test decoupled from macos builds) + workflow_dispatch run 46828916093 on headSha 3d127e5: 12/12 jobs success incl. integration-test (ubuntu-24.04) job 143298399795 with all 3 Linux A4K legs executed green (vulkan/gpu-next chainsPassed=12 cacheFiles=288; opengl/gpu chainsPassed=12 cacheFiles=408; software softwareGateOk=true typed reason) and integration-test (windows-2025) job 143298474636 (BACKEND-MATRIX d3d11/software ok, vulkan typed unavailable, REQUIRE-HWDEC-NEGATIVE ok exit=1). macos-15-intel attempt-1 single playlist concurrency test flake (playlist_test.dart:601) passed on --failed rerun (228/2 skip).",
    "recorded_at": "2026-12-02T04:22:48.518Z",
    "resolved_at": "2026-12-02T08:05:00.000Z",
    "milestone": "v0.1.8"
  },
  {
    "id": 6,
    "kind": "unrun-verify",
    "phase": "32",
    "file": "packages/mpv_kit/test/fixtures/c5_probe_cell.dart",
    "line": null,
    "description": "32-01 ten-segment collection: the two I-helper cells produced no measurement in the authorized fresh collection (evidence/probe-2026-12-11/run1.log, 14/16 cells >= the 12-line gate bar) - I-helper:idle aborted exit 3 with empty stderr on BOTH isolated runs (reproducible F3, 32-DECISIONS.md section F3) and I-helper:busy hung to the 120 s cell cap (exit -9); the two cells are recorded decision data for the 32-03 D1 menu (V2 helper carrier broken on Windows), not a defect to fix in this phase",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T08:18:16.234Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 7,
    "kind": "deviation",
    "phase": "32",
    "file": "packages/mpv_kit/lib/src/core/mpv.dart",
    "line": null,
    "description": "32-04 api_freeze zero-deletion gate vs the single-line _seams[Mpv] literal: instance-member seam registration would reformat the literal and trip the deletion-line guard - the two observation ports (disposePlatformBlockUsForTesting, pumpStoppedForTesting) landed as same-library extension members (MpvDisposeObservationForTesting), invisible to the class-reflection freeze; registered additively as _extensionSeamsPhase32 beside _seams; the RULING-grepped names are byte-identical; open for the 32-06 close (and the planner's next revision) to ratify or re-shape",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T13:45:00.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 8,
    "kind": "deviation",
    "phase": "32",
    "file": "packages/mpv_kit/test/fixtures/c5_probe_cell.dart",
    "line": null,
    "description": "32-04 authorized mitigation correction (user escalation, orchestrator-verified): _CrtSetReportMode/_CrtSetReportFile are DEBUG-CRT-only exports (error 127, recorded crtRedirect=unavailable) - the release valve _set_error_mode(_OUT_TO_STDERR) was added to every libmpv-loading entry (c5_probe_cell.dart, f2_cell.dart, mpv_test.dart; F2-MITIG gains a seterrmode column); first in-vivo capture of the ta.c:291 canary assert text in the I-helper:idle stderrTail, no dialog; evidence run3-amendment.log local-only; planner ratifies next revision",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T13:45:00.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 9,
    "kind": "deviation",
    "phase": "32",
    "file": "packages/mpv_kit/test/failure_injection_test.dart",
    "line": null,
    "description": "32-05 Rule 2: crash-dialog mitigation valves (kernel32 SetErrorMode SEM_FAILCRITICALERRORS|SEM_NOGPFAULTERRORBOX + ucrtbase _set_error_mode(_OUT_TO_STDERR), guarded lookups with honest degradation) installed in failure_injection_test.dart main() - the entry now hosts the dispose-period fault-injection group that deliberately provokes the teardown fault window, so a native crash (finding semantics) must surface as a fast exit + captured stderr, never a modal dialog; extends the #8 precedent's entry set (3 libmpv-loading entries -> 4); suite unattended green x3",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T14:13:32.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 10,
    "kind": "deviation",
    "phase": "32",
    "file": ".planning/phases/32-life-c-5-mpv-dispose/evidence/golden-2026-12-11/golden-run1.log",
    "line": null,
    "description": "32-05 Rule 3: the plan's action (both golden-gate outputs into one golden-run1.log, sha256 appended after run_all) and its verify gate (tail -n 1 == ALL rc=0) are mutually unsatisfiable in naive append order - the log was composed as [sha256 segment][run_all segment] with per-segment source comments so the tail-line gate holds; both segments verbatim from single runs, no rerun, no baseline change; evidence stays local-only untracked",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T14:13:32.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 11,
    "kind": "unrun-verify",
    "phase": "32",
    "file": ".planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt",
    "line": null,
    "description": "32-06 single dispatch run 48805988907 (attempt=1, conclusion=failure, zero rerun): LIFE-01/LIFE-02 three-platform evidence incomplete - linux ×2 green with full data (block gate idle 1251/796µs busy 30102/30273µs ≤ 90000µs PASS, 14 C5-PROBE + 2 C5-FINDING rows each), macos (macos-15) red at the T-BLOCK busy gate (Expected ≤ 90000 / Actual <108780>, 1.21× over the ×10 factor - the caveat=macos-linux-unmeasured design bought its first hosted datum, slow-runner class per runner-images #14181 ~22× precedent), macos-15-intel red at brew setup (python@3.15 link exit 1, zero Dart output), windows ×2 red at native mpv_kit_native_tests 0xc0000135 STATUS_DLL_NOT_FOUND 8/21 suites (zero Dart output, runner-infra class - 31's green run used the same workflow, phase touched nothing in native/); first macOS F3 datapoints recorded (I-helper:idle crash -6 SIGABRT, I-helper:busy crash 1 - V2 carrier also crashes on macOS); achievement ruling routes to the user; follow-up = user-authorized fix cycle (T-BLOCK re-target from the 108780µs datum + re-walked gate C + NEW dispatch)",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T17:04:35.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 12,
    "kind": "unrun-verify",
    "phase": "32",
    "file": ".planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt",
    "line": null,
    "description": "32-06 authorized follow-up dispatch run 48841230651 (attempt=1, conclusion=failure, zero rerun; T-BLOCK re-target 200000µs factor=25 landed as 588e25e before the re-walked gate C): LIFE-01/LIFE-02 three-platform evidence STILL incomplete - macos-15-intel SUCCESS with the FIRST macOS block datapoints under 200000µs (idle 1735µs / busy 34850µs PASS; brew self-healed) and linux ×2 SUCCESS (idle 981/858µs busy 30579/29764µs PASS) - macOS busy varies an order of magnitude between runs (34850 vs the red-leg 108780) confirming the caveat's runner-variance warning, both values PASS under the new target; macos (macos-15) CANCELLED with the WINDOWS #4/#5 infra signature (steps=0, runner_name empty, cancelled without starting - zero Dart output); windows ×2 DLL_NOT_FOUND 0xc0000135 8/21 suites DETERMINISTIC recurrence (runner-image drift: run 48589215323 green on the same workflow two days prior; phase touched nothing in native/ or .github - zero Dart output); macOS F3 datapoints recurred same-signature (I-helper idle crash -6, busy crash 1); ledger two sections (red-leg preserved + follow-up purpose=plan-a-follow-up, 145 rows); achievement ruling routes to the user together with the protected-surface .github/workflows fix options (windows dependency-DLL staging, macos runner cancel) - never self-executed",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-11T18:16:36.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 13,
    "kind": "deviation",
    "phase": "33",
    "file": ".planning/phases/33-life-c-6-method-channel/33-03-PLAN.md",
    "line": 148,
    "description": "33-03 Task 2 verify's windows-guard anchor (git diff --quiet 7fcc4ed -- packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp) is unsatisfiable once Task 1 lands - the working tree already carries Task 1's +5/-1, so the literal gate can never pass; executor corrected the anchor to the Task 1 completion commit 5321793 per the fails_when/acceptance-criterion intent (zero diff relative to the Task 1 completion state, i.e. Task 2 must not touch Task 1's landed guard); every other clause ran verbatim and passed; product code zero deviation (three-platform diff verbatim per plan); open for planner ratification next revision",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-12T07:52:00.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 14,
    "kind": "unrun-verify",
    "phase": "33",
    "file": ".planning/phases/33-life-c-6-method-channel/evidence/ci/ci-runs.txt",
    "line": null,
    "description": "33-07 single dispatch run 48962727631 (attempt=1, conclusion=failure, zero rerun) on pushed tip be649bd (approved 6080ba7, gate ruling recorded in 33-DECISIONS §B): LIFE-07 hosted lease evidence obtained on linux x2 ONLY (8 lease-entry-1 rows, 4 scenarios per leg; macos-15 bonus 4 os=macos rows recorded-not-gated per RULING HOSTED-LEGS pending(GAP-H2)); LIFE-08/LIFE-09 stale-handle hosted rows NOT obtained - windows x2 red at the native mpv_kit_native_tests render_vk smoke step, 8/21 suites FAIL exit 3221225781 / 0xc0000135 STATUS_DLL_NOT_FOUND (render_vk_smoke render_vk_smoke_drm render_vk_smoke_gpu render_vk_smoke_gpu_drm stream_bridge render_d3d11_smoke render_d3d11_smoke_gpu render_d3d11_smoke_cache; Ok 10/Fail 8/Skipped 3; native build succeeded; Dart tests never reached, zero windows Dart output) = deterministic recurrence of the WINDOWS #11/#12 runner-image class (48589215323 green on the same workflow 2026-12-09; phase 33 pushed zero native/ or tools/ changes - gate-audited); integration-test job skipped (needs windows build) so BOTH integration shards never ran; macos-15-intel red at brew link (zero Dart output, 32-06 #11 same class); macos-15 SUCCESS (first green macos Dart leg incl. X9 idle crash -6 + 4 lease rows, recorded-not-gated); X9 hosted datapoints: linux x2 all cells exit 0 (two passes each), linux-arm playing cell crash -6 (libmpv.so+0xc67a8), macos-15 idle cell crash -6 (mp_play_files/core_thread) - F3-family, RULING X9 known-limitation context; ledger ci-runs.txt local untracked with leg-red + gaph2-datapoint rows; follow-up = user ruling on LIFE-07/08/09 attainment (two-shard gate unmet: windows x2 red, integration x2 skipped) + protected-surface .github fix options (windows dependency-DLL staging per 32-06 #12, macos shard restoration) - never self-executed",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-12T12:06:00.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 15,
    "kind": "unrun-verify",
    "phase": "33",
    "file": ".planning/phases/infra-ci-2026-12/evidence/ci/ci-runs.txt",
    "line": null,
    "description": "infra-ci-2026-12 authorized fix dispatch run 48995073537 (attempt=1, conclusion=failure, zero rerun) on pushed tip fe8b0c0 (approved 1c9df4d, RULING PUSH in infra-ci-2026-12 DECISIONS section): FIFTH datapoint for the windows 0xc0000135 class and FIRST fix attempt - WINDOWS #12 staging option (commit 1c9df4d, ntldd -R closure to stage-native/ + PATH prepend) executed and validated mechanically (114 DLLs staged, stage-native wired into the test process PATH per run log) yet the signature is byte-identical (8/21 suites render_vk_smoke* + stream_bridge + render_d3d11_smoke* FAIL 0xc0000135 STATUS_DLL_NOT_FOUND, Ok 10/Fail 8/Skipped 3, Dart tests never reached, both arch legs) - CONCLUSION: the missing DLL is outside the ntldd-resolvable closure (unresolved imports are silently dropped by the staging grep filter), the #12-registered mechanism is INERT for this failure class; closure diff vs green run 48589215323 shows only a benign libcurl/TLS-family shrink (upstream msys2 change); integration-test skipped again (needs windows) so LIFE-08/09 hosted rows, MD-01 linux stale_handle first-run, and the restored macos-15 shard mechanic all remain UNEXERCISED; linux x2 lease rows x8 green (gated), macos-15 Dart green recorded-not-gated (4 lease + 2 X9 rows), macos-15-intel brew link red same infra class; ledger ci-runs.txt local untracked with full verbatim rows + next-probe options; follow-up = user ruling on the diagnostic dispatch option (name the missing DLL via import-table dump step) or alternative fix - never self-executed",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-13T00:00:00.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 16,
    "kind": "unrun-verify",
    "phase": "34",
    "file": "packages/mpv_kit/test/dispose_probe_test.dart",
    "line": null,
    "description": "34-02 Task 2 full-suite tail gate (dart test -> All tests passed) unobtained on this Windows real machine: dispose_probe ten-segment collection degrades below the 12-row floor (10-11 C5-PROBE rows collected) with five crash cells (P-prologue:bridged-blocked, P-shutdown:blocked-readers, P-shutdown:idle-bridge, H-join:stuck-source Dart exit 1; I-helper:idle/busy exit -1073740791 0xC0000409 STATUS_STACK_BUFFER_OVERRUN) - worsening recurrence of the #6/#8 F3 family, now beyond the two I-helper cells recorded at 32-01 (which collected 14/16 rows on this machine 2026-12-11); proven NOT caused by 34-02: identical failure at pristine plan head 4970fc5 in a throwaway worktree (collected 11 rows, 5 C5-FINDING rows, same crash cells), while 34-02's diff (enum + optional screenshot param + docs) is not in any executed cell path; suite minus dispose_probe_test.dart and 34-01's in-flight thumbnail_spike_test.dart is green +248 ~17 (lifecycle soak skip-by-default); 34-02 file-set discipline forbids touching the 32-01 harness - recorded in .planning/phases/34-thmb/deferred-items.md; owner = 32-01 lifecycle maintainers / Windows real-machine verification leg",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-12T19:20:47.000Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 17,
    "kind": "stub",
    "phase": "34",
    "file": "packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart",
    "line": 437,
    "description": "Default-construction engine has no wired worker (plan-mandated null delegation): fetch/pregenerate land typed disposed until 34-04 fills MpvWorkerFetchAdapter via ThumbnailWorkerFactory",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-12T20:35:27.488Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 18,
    "kind": "stub",
    "phase": "34",
    "file": "packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart",
    "line": null,
    "description": "facade sends timeMs:null (D1 engine default) — committed engine resolves typed disposed until 34-04 duration preread; same resolution as row 17",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-12T21:12:02.484Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  },
  {
    "id": 19,
    "kind": "stub",
    "phase": "34",
    "file": "packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart",
    "line": null,
    "description": "public-ctor default path lazily creates engine with null factory - fetches land typed disposed until 34-04 wires the default factory",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-12-12T21:12:11.787Z",
    "resolved_at": null,
    "milestone": "v0.1.10"
  }
]
````
