---
phase: 26-a4k-anime4k
plan: 04
subsystem: testing
tags: [anime4k, matrix, vulkan, d3d11, opengl, software-gate, hwdec, zero-copy, ci, rtx-4060]

# Dependency graph
requires:
  - phase: 26-a4k-anime4k
    plan: 01
    provides: Vendored Anime4K v4.0.1 14-file assets, Anime4kShaderStore, and libplacebo shader-load log anchors
  - phase: 26-a4k-anime4k
    plan: 02
    provides: Pure-Dart Anime4kMode/Variant/Chain 12-chain table and Player node-array glsl-shaders setters
  - phase: 26-a4k-anime4k
    plan: 03
    provides: Gated Anime4k facade (enable/disable/status) and CHANGELOG 0.1.8 section
provides:
  - Env-driven 12-chain multi-backend Anime4K matrix test (example/integration_test/anime4k_matrix_test.dart) verified locally across Vulkan gpu-next (12/12), D3D11 gpu (12/12), and software gate (12/12 rejected, glsl-shaders unwritten)
  - Three Linux A4K CI steps wired into .github/workflows/native-verify.yml (lavapipe vulkan gpu-next, llvmpipe opengl gpu, software gate) and dispatched on SHA 352606d (run 46702119232: 9/11 jobs green; integration-test skipped due to macos-15 build job infra-cancellation — GAP-H2 recurrence)
  - RTX 4060 4K 10-bit HEVC zero-copy hwdec + Anime4K Mode A Fast integration test (example/integration_test/anime4k_hwdec_test.dart, a4k-hwdec-run-1) verified across both d3d11/d3d11va and vulkan/vulkan legs with 0 VO drops across 60s and cold/hot hitch records
  - Unified packages/mpv_kit_video/CHANGELOG.md 0.1.8 measurement archive covering Task 1, Task 2, and Task 3
affects: [26-05, 26-VERIFICATION]

actuals:
  tokens: 14054
  tasks: 3
  commits: 3
plan_head_before: e563fe5253e9b3c2b0c49552b17058b2b2e7105c
plan_head_after: c100008ba34305f40d5c5c774e3c845fe847997d

tech-stack:
  added: []
  patterns:
    - Env-triplet leg pinning (MPV_KIT_VIDEO_API + MPV_KIT_VIDEO_RENDERER + MPV_KIT_EXPECT_REASON_PREFIX) with controller.reason prefix assertion first (T-26-07 guard)
    - Dual-renderer shader-activation oracle: libplacebo Registering hook pass + Loaded user shader on gpu-next, mpv vo-passes (user shader: Anime4K-...) + shader_cache logs on vo_gpu
    - Monotonic loop-safe VO/decoder drop accumulation across loop-file=inf restarts with explicit fresh gpu-shader-cache-dir for authentic cold vs hot hitch measurement

key-files:
  created:
    - example/integration_test/anime4k_matrix_test.dart
    - example/integration_test/anime4k_hwdec_test.dart
  modified:
    - .github/workflows/native-verify.yml
    - packages/mpv_kit_video/CHANGELOG.md

key-decisions:
  - "Added vo-passes (`user shader: Anime4K-...`) and shader_cache debug log verification for vo_gpu legs (d3d11/gpu and opengl/gpu) alongside libplacebo hook-pass/loaded-shader logs for gpu-next legs, proving active shader pass execution across both renderers"
  - "Used an explicit fresh empty temp gpu-shader-cache-dir per anime4k_hwdec_test run (honored by MpvVideoController._applyShaderCacheDir) so coldHitchMs measures genuine cold compilation without mutating the user's global shader cache"
  - "Accumulated frame-drop-count / decoder-frame-drop-count / vo-delayed-frame-count monotonically across loop-file=inf counter resets so drops in earlier loops can never be masked or yield negative deltas"
  - "GAP-H2 recurrence on native-verify run 46702119232: macos (macos-15) build job 142838220726 infra-cancelled (runner_name empty, steps=0), causing dependent integration-test job 142848972092 (including the 3 Linux A4K steps) to skip with 0 steps; retries stopped per escalation rule and logged honestly as open unrun-verify in WINDOWS.md and STATE.md for Phase 26 VERIFICATION"

patterns-established:
  - "A4K-MATRIX {json} and A4K-MATRIX-SUMMARY {json} structured matrix telemetry across all 12 chains"
  - "a4k-hwdec-run-1 HWDEC-RUN {json} schema pairing HWDEC-REQUIRE hard-fail gating with cold/hot hitch and 60s steady-state drop budgets"

requirements-completed: [A4K-04]

coverage:
  - id: D1
    description: "Env-driven 12-chain Anime4K multi-backend matrix test verified locally on RTX 4060 across Vulkan gpu-next (12/12), D3D11 gpu (12/12), and software gate (12/12 rejected)"
    requirement: A4K-04
    verification:
      - kind: integration
        ref: "example/integration_test/anime4k_matrix_test.dart -d windows (vulkan/gpu-next 12/12, d3d11/gpu 12/12, software gate 12/12; flutter analyze 0 issues)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Three Linux A4K CI legs wired in native-verify.yml (lavapipe vulkan gpu-next, llvmpipe opengl gpu, software) and dispatched on SHA 352606d"
    requirement: A4K-04
    verification:
      - kind: other
        ref: "grep counts (anime4k_matrix_test=3, MPV_KIT_VIDEO_API: software=2) + python3 -I yaml.safe_load yml-ok"
        status: pass
      - kind: integration
        ref: "native-verify.yml run 46702119232 on 352606d: 9/11 jobs green, macos (macos-15) build job 142838220726 infra-cancelled (runner_name='', steps=0) -> integration-test job 142848972092 skipped (steps=0, 3 Linux A4K steps did not execute; GAP-H2 recurrence)"
        status: unknown
    human_judgment: true
    rationale: "Hosted runner pool infra-cancelled macos (macos-15) build job 142838220726 with 0 steps (GAP-H2 recurrence), skipping the dependent integration-test matrix (including the 3 Linux A4K steps). Retries stopped per escalation rule; user/VERIFICATION disposition required (re-dispatch after macos-15 runner recovery or decouple Linux integration-test from macos build)."
  - id: D3
    description: "RTX 4060 4K 10-bit HEVC zero-copy hwdec + Anime4K Mode A Fast integration test verified on d3d11/d3d11va and vulkan/vulkan with 0 VO drops across 60s, cold/hot hitch records, negative guard verification, and unified CHANGELOG 0.1.8 update"
    requirement: A4K-04
    verification:
      - kind: integration
        ref: "example/integration_test/anime4k_hwdec_test.dart -d windows (d3d11/d3d11va PASS 0 drops 1485ms/127ms; vulkan/vulkan PASS 0 drops 384ms/60ms; negative MPV_KIT_REQUIRE_HWDEC=vaapi FAIL with HWDEC-REQUIRE fail line)"
        status: pass
    human_judgment: false

duration: 45min
completed: 2026-12-02
status: complete
---

# Phase 26 Plan 04: Multi-Backend Matrix, Linux CI Legs, and RTX 4060 hwdec+Shaders Summary

**Delivered the env-driven 12-chain Anime4K matrix test (passing 12/12 on RTX 4060 `vulkan/gpu-next`, 12/12 on `d3d11/gpu`, and 12/12 rejected on `software`), wired three Linux A4K CI legs in `native-verify.yml` (dispatched on `352606d` run `46702119232`: 9/11 jobs green, `integration-test` skipped due to `macos-15` build infra-cancel GAP-H2 recurrence), and proved 60 s 4K 10-bit HEVC zero-copy + Mode A Fast coexistence with 0 VO drops on both RTX 4060 `d3d11va` and `vulkan` legs**

## Performance

- **Duration:** ~45 min active execution (spanning push-gate pause and CI wait)
- **Started:** 2026-12-01T16:55:45Z
- **Completed:** 2026-12-02T04:17:41Z
- **Tasks:** 3 (Task 1 PASS, Task 2 wired+dispatched with GAP-H2 infra-cancel recurrence on `integration-test`, Task 3 PASS)
- **Files modified:** 4 (2 created, 2 modified)

## Accomplishments

- Built `D:/mpv_kit/example/integration_test/anime4k_matrix_test.dart` consuming the `Anime4k` product facade and env triplet (`MPV_KIT_VIDEO_API`, `MPV_KIT_VIDEO_RENDERER`, `MPV_KIT_EXPECT_REASON_PREFIX`) with strict `controller.reason` identity gating, zero-tolerance whole-chain `glsl-shaders` read-back equality, renderer-specific shader-load/pass verification (`libplacebo` hook-pass/loaded-shader logs on `gpu-next`; `vo-passes` + `shader_cache` logs on `vo_gpu`), live `estimated-vf-fps > 0` checks, disable clear checks, Phase 24 `gpu-shader-cache-dir` disk-entry assertions, and the software renderer unsupported gate.
- Verified all three local RTX 4060 matrix legs end-to-end (`vulkan/gpu-next` × 12 chains, `d3d11/gpu` × 12 chains, `software` × 12 chains rejected with `glsl-shaders` untouched).
- Wired three Linux CI steps into `D:/mpv_kit/.github/workflows/native-verify.yml` (`A4K matrix (linux, lavapipe vulkan gpu-next)`, `A4K matrix (linux, llvmpipe opengl gpu)`, `A4K software gate (linux)`), passed static YAML/count validation, pushed `feat/mpv-master-upgrade` (`04392c9..352606d`) after explicit user authorization, and dispatched `native-verify.yml` run `46702119232` on `headSha=352606d99f6502cef250893b646b2eff6e10a8b6`.
- Built `D:/mpv_kit/example/integration_test/anime4k_hwdec_test.dart` (`a4k-hwdec-run-1`) opening real encoded 4K 10-bit HEVC (`integration_test/route_samples/hevc-10bit-2160p.mp4` + `loop-file=inf`, zero lavfi hwdec assertions), asserting `controller.reason` prefix + `HWDEC-REQUIRE` zero-copy at both `first-frame` and 60 s `end`, measuring genuine cold vs hot switch hitch on an explicit empty `gpu-shader-cache-dir`, and enforcing `frameDrops <= 2` across the 60 s window; unified all Task 1/2/3 evidence into `D:/mpv_kit/packages/mpv_kit_video/CHANGELOG.md` 0.1.8.

## Task Commits

Each task was committed atomically:

1. **Task 1: `anime4k_matrix_test.dart` — env-driven 12-chain matrix + local RTX 4060 three legs** - `bfa4adc` (test)
2. **Task 2: `native-verify.yml` — add Linux A4K matrix legs (lavapipe, llvmpipe, software)** - `352606d` (ci)
3. **Task 3: `anime4k_hwdec_test.dart` + unified `CHANGELOG.md` 0.1.8 measurements** - `c100008` (test)

## Verification Evidence

### Task 1: Local RTX 4060 Three-Leg Matrix (`example/integration_test/anime4k_matrix_test.dart`)

- `flutter analyze integration_test/anime4k_matrix_test.dart`: `No issues found!`
- **Leg 1 — `vulkan/gpu-next`** (`vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU`, 7 s):
  - All 12 chains (`a/b/c/aa/bb/ca` × `fast/hq`) `readBackOk=true`, `logSeen=true`, `fpsAtCheck=~30.0`, `cacheDirNonEmpty=true`; `voPasses` per chain: fast `20/20/12/24/24/16`, hq `38/38/21/46/46/29` (total `334`).
  - Summary: `{"leg":"vulkan/gpu-next","chainsPassed":12,"uniqueShaders":14,"totalHookPassLogs":122,"totalLoadedShaderLogs":14,"totalVoPassesObserved":334,"gpuShaderCacheDir":"C:\\Users\\REDACTED\\AppData\\Local/mpv_kit/shader-cache","gpuShaderCacheFiles":699}`.
- **Leg 2 — `d3d11/gpu`** (`d3d11 (gpu) on NVIDIA GeForce RTX 4060 Laptop GPU`, 6 s):
  - All 12 chains `readBackOk=true`, `logSeen=true`, `fpsAtCheck=~30.0`, `cacheDirNonEmpty=true`; identical `voPasses` counts (total `334`).
  - Summary: `{"leg":"d3d11/gpu","chainsPassed":12,"uniqueShaders":14,"totalGpuShaderCacheLogs":123,"totalVoPassesObserved":334,"gpuShaderCacheDir":"C:\\Users\\REDACTED\\AppData\\Local/mpv_kit/shader-cache","gpuShaderCacheFiles":699}`.
- **Leg 3 — `software`** (`software (sw) on cpu`, 0 s):
  - `{"leg":"software","softwareGateOk":true,"checkedChains":12,"readBackOk":true,"message":"software renderer does not support GLSL shaders"}`.

### Task 2: Hosted CI (`native-verify.yml` run `46702119232` on `352606d99f6502cef250893b646b2eff6e10a8b6`)

- Static checks: `grep -c 'anime4k_matrix_test'` = `3` (>= 3); `grep -c 'MPV_KIT_VIDEO_API: software'` = `2` (>= 2); `python3 -I` `yaml.safe_load` = `yml-ok`.
- Authorized push: `04392c9..352606d feat/mpv-master-upgrade -> feat/mpv-master-upgrade` (17 commits).
- Dispatched run: `46702119232` (`https://github.com/TATboy210/mpv_kit/actions/runs/46702119232`), `headSha == 352606d99f6502cef250893b646b2eff6e10a8b6`, `status=completed`, `conclusion=failure`.
- Job breakdown (direct GitHub API audit):
  - **9/11 jobs `success`:** `sanitizers` (10 steps), `windows (windows-11-arm)` (14 steps), `hwdec-samples` (8 steps), `patch-drift` (7 steps), `macos (macos-15-intel)` (13 steps), `linux (ubuntu-24.04)` (15 steps), `windows (windows-2025)` (14 steps), `linux (ubuntu-24.04-arm)` (15 steps), `flutter-video-coverage` (10 steps).
  - **1/11 job `cancelled` (GAP-H2 recurrence):** `macos (macos-15)` (build job id `142838220726`, `runner_name=""`, `steps=0`, `2026-12-01T17:21:10Z` -> `17:36:26Z` — 15m16s hosted-runner provisioning timeout, identical signature to Phase 24 GAP-H2).
  - **1/11 job `skipped`:** `integration-test` (job id `142848972092`, `steps=0`) because `integration-test` declares `needs: [linux, windows, macos, hwdec-samples]`.
- **Open infra gap (unmasked):** Because `integration-test` was skipped as a dependent of `macos (macos-15)`, the three wired Linux A4K steps (`A4K matrix (linux, lavapipe vulkan gpu-next)`, `A4K matrix (linux, llvmpipe opengl gpu)`, `A4K software gate (linux)`) **did not execute** in run `46702119232`. Per the escalation rule (GAP-H2 recurrence), retries were stopped and the unrun verify is logged in `.planning/WINDOWS.md` and `.planning/STATE.md` for Phase 26 VERIFICATION.

### Task 3: Local RTX 4060 4K 10-bit HEVC Zero-Copy + Anime4K Mode A Fast (`example/integration_test/anime4k_hwdec_test.dart`)

- `flutter analyze integration_test/anime4k_hwdec_test.dart`: `No issues found!`
- **D3D11 leg (`d3d11 (gpu)` + `d3d11va` zero-copy, `hevc-10bit-2160p.mp4` 30 fps native cadence):**
  - `HWDEC-REQUIRE`: `first-frame` `result="ok"` (`d3d11va`, `pixelformat=d3d11`, `hwPixelformat=p010`, `zero-copy`); `end` `result="ok"` (`d3d11va`, `zero-copy`).
  - `HWDEC-RUN`: `{"schema":"a4k-hwdec-run-1","leg":"d3d11","api":"d3d11","hwdecCurrent":"d3d11va","hwdecOutcome":"zero-copy","sample":"hevc-10bit-2160p.mp4","mode":"a","variant":"fast","firstFrameMs":434,"windowSeconds":60.03,"fpsSamples":58,"avgFps":30.0,"frameBudgetMsRef":16,"measuredAvgFrameMs":33.33,"frameBudgetExceeded":true,"frameDrops":0,"totalFrameDrops":0,"decoderDrops":0,"voDelayed":0,"coldHitchMs":1485,"hotHitchMs":127,"cacheDir":"C:/Users/REDACTED/AppData/Local/Temp/a4k_hwdec_d3d11_cf2eafbb/shader-cache","cacheFiles":20,"renderErrors":0,"deviceLost":0}`.
- **Vulkan leg (`vulkan (gpu-next)` + `vulkan` zero-copy, `hevc-10bit-2160p.mp4` 30 fps native cadence):**
  - `HWDEC-REQUIRE`: `first-frame` `result="ok"` (`vulkan`, `pixelformat=vulkan`, `hwPixelformat=p010`, `zero-copy`); `end` `result="ok"` (`vulkan`, `zero-copy`).
  - `HWDEC-RUN`: `{"schema":"a4k-hwdec-run-1","leg":"vulkan","api":"vulkan","hwdecCurrent":"vulkan","hwdecOutcome":"zero-copy","sample":"hevc-10bit-2160p.mp4","mode":"a","variant":"fast","firstFrameMs":277,"windowSeconds":60.03,"fpsSamples":58,"avgFps":30.0,"frameBudgetMsRef":16,"measuredAvgFrameMs":33.33,"frameBudgetExceeded":true,"frameDrops":0,"totalFrameDrops":0,"decoderDrops":0,"voDelayed":0,"coldHitchMs":384,"hotHitchMs":60,"cacheDir":"C:/Users/REDACTED/AppData/Local/Temp/a4k_hwdec_vulkan_b33c997e/shader-cache","cacheFiles":51,"renderErrors":0,"deviceLost":0}`.
- **Negative guard verification (`MPV_KIT_REQUIRE_HWDEC=vaapi` on `d3d11` leg):**
  - Printed `HWDEC-REQUIRE {"schema":"hwdec-require-1","required":"vaapi",...,"hwdecCurrent":"d3d11va","outcome":"zero-copy","result":"fail",...}` and exited non-zero in 1 s.
- Note on `frameBudgetExceeded: true`: `hevc-10bit-2160p.mp4` is encoded at 30 fps (`33.33 ms/frame` source cadence), so `measuredAvgFrameMs = 33.33` reflects exact 30.00 fps steady presentation with 0 drops rather than frame-time overruns against the 60 fps (`16 ms`) reference.

## Files Created/Modified

- `D:/mpv_kit/example/integration_test/anime4k_matrix_test.dart` - Env-driven 12-chain Anime4K multi-backend matrix test (`vulkan/gpu-next`, `d3d11/gpu`, `opengl/gpu`, `software` gate) with `A4K-MATRIX` structured output.
- `D:/mpv_kit/.github/workflows/native-verify.yml` - Added `A4K matrix (linux, lavapipe vulkan gpu-next)`, `A4K matrix (linux, llvmpipe opengl gpu)`, and `A4K software gate (linux)` steps to `integration-test`.
- `D:/mpv_kit/example/integration_test/anime4k_hwdec_test.dart` - RTX 4060 real 4K 10-bit HEVC zero-copy + Anime4K Mode A Fast 60 s test (`a4k-hwdec-run-1`) with explicit cache cold/hot hitch and hard `MPV_KIT_REQUIRE_HWDEC` gating.
- `D:/mpv_kit/packages/mpv_kit_video/CHANGELOG.md` - Appended verified Task 1, Task 2 (including GAP-H2 recurrence disclosure), and Task 3 RTX 4060 measurement data to `## 0.1.8`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed `vo_gpu` shader-load oracle in `anime4k_matrix_test.dart`**
- **Found during:** Task 1 (`d3d11/gpu` leg)
- **Issue:** `vo_gpu` (`native/mpv/video/out/gpu/video.c`) parses user shaders silently without emitting `libplacebo`'s `Registering hook pass:` / `Loaded user shader:` lines or file-open logs, causing the initial `d3d11/gpu` run to time out waiting for a file-open log even though shaders compiled and ran.
- **Fix:** Added `_countAnime4kVoPasses(player)` inspecting mpv's `vo-passes` property (`user shader: Anime4K-...`, identical 334 total passes across both `vulkan/gpu-next` and `d3d11/gpu`) plus `shader_cache.c` debug log matching (`Writing shader cache file:` / `Trying to load shader from disk...`), and set an explicit 25-minute `testWidgets` timeout for CPU rasterizer legs.
- **Files modified:** `example/integration_test/anime4k_matrix_test.dart`
- **Commit:** `bfa4adc`

**2. [Rule 1 - Bug] Fixed negative `frameDrops` delta across `loop-file=inf` counter resets in `anime4k_hwdec_test.dart`**
- **Found during:** Task 3 (first RTX 4060 dry run)
- **Issue:** `loop-file=inf` resets mpv's `frame-drop-count` back to `0` on each loop restart, so simple `dropsEnd - dropsStart` produced negative values (`-12` on d3d11, `-4` on vulkan) and could mask mid-window drops occurring before a loop boundary.
- **Fix:** Accumulated non-negative counter deltas monotonically on every 100 ms poll (`cur >= prev ? cur - prev : cur`), plus fast-failed immediately after printing `HWDEC-REQUIRE` fail on `first-frame`.
- **Files modified:** `example/integration_test/anime4k_hwdec_test.dart`
- **Commit:** `c100008`

### Environment / Infrastructure Events

- **GAP-H2 recurrence (`native-verify.yml` run `46702119232`, `352606d`):** `macos (macos-15)` build job `142838220726` was cancelled by GitHub Actions hosted-runner infrastructure (`runner_name=""`, `steps=0`) after 15m16s in queue, causing the dependent `integration-test` job `142848972092` (including all 3 Linux A4K steps) to be skipped with 0 steps. Recorded honestly as an open `unrun-verify` entry in `.planning/WINDOWS.md` and a blocker in `.planning/STATE.md` rather than masked or retried in a loop.

## Issues Encountered

- Direct `gh` and `git push` to `github.com` required `HTTPS_PROXY=http://127.0.0.1:7897` due to the host's local proxy/hosts configuration (same finding as Plan 26-01).
- On RTX 4060, background GPU apps (`Deskrawl.exe`, `TaskBarHero.exe`, `simple_player_flutter.exe`, ~32% baseline GPU load) were present during Task 3, yet both `d3d11/d3d11va` and `vulkan/vulkan` 4K 10-bit HEVC + Mode A Fast legs achieved 0 VO drops, 0 decoder drops, and 0 delayed frames across 60 s.

## User Setup Required

None beyond the explicit push authorization already granted for Task 2.

## Next Phase Readiness

- Plan `26-05` (example Anime4K control panel) can proceed immediately on top of `c100008`.
- For Phase 26 VERIFICATION, the single remaining CI gap is `GAP-H2-recurrence`: `integration-test` (Linux `lavapipe` / `llvmpipe` / `software` A4K legs) was skipped on run `46702119232` due to `macos (macos-15)` build infra-cancellation `142838220726` (retries stopped per escalation rule; disposition is a user/VERIFICATION decision — e.g. re-dispatch once `macos-15` runner pool recovers or decouple `integration-test` linux from `macos` build).

---
*Phase: 26-a4k-anime4k*
*Completed: 2026-12-02*

## Self-Check: PASSED

