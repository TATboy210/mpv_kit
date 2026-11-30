# Phase 24: LCYC 基线重验 - Research

**Researched:** 2026-11-30
**Domain:** behavioral-equivalence re-verification of the unified RenderBackend lifecycle state machine on libmpv 0.42.0 (client API 2.6), mpv_kit v0.1.6-pre bundle
**Confidence:** HIGH (all test assets located and read in-repo this session; community signals carry URLs; band values quoted from the Phase 17 record)

## User Constraints (from CONTEXT.md, verbatim)

### 真机耐久执行方式
- **D-01:** 4K 30 分钟 + 100 轮 soak 由 **executor 在本机（RTX 4060）自动驱动**（先例：Phase 17 同类真机 run 即 executor 执行）；若环境阻塞（无交互桌面会话、GPU 被占用等）executor 返回 checkpoint，降级为 UAT 清单走 verify-work 人工流程 — **Reversibility:** reversible — 两种方式的证据形态相同（帧统计 + soak 日志），可互换

### 待办折叠
- **D-02:** 7 条 v3.0 遗留 todo **均不折入**本阶段。LCYC-02 的语义是"既有门禁等价重验"，RBE 缺口补填（第二控制器首帧停滞、d05 像素探针等）属新诊断工作，折入即 scope creep。全部留 pending；RBE 类（Nyquist 缺口 RBE-01/03/04/05/07/08 + 二控制器停滞）在 CONTEXT 记录为"已评审未折叠——未来渲染加固阶段最佳候选" — **Reversibility:** reversible

### delta 判定规则
- **D-03:** 对比带 delta 采用**数据门禁 + 记录在案**：任何与 Phase 4/17 记录带的偏离先按 expected-difference 记录（含证据），再宣布重定基线；不静默放行、不静默恶化、不把环境噪声写成回归（路线图 SC3 既定规则的重申）。重定基线的决定在 VERIFICATION.md 向用户呈报 — **Reversibility:** reversible — 记录制，原记录带永久保留

### Claude's Discretion
- 本地测试与 CI hosted 矩阵的执行顺序编排
- golden-freeze sha256 清单的实现形式（沿用既有清单或重建等价物）
- shader-cache attach 断言的证据形态（日志断言 vs 行为断言，或两者）
- soak 与耐久 run 的先后与交错
- UAT 降级触发的具体判据（何种环境阻塞够格）

### Deferred (OUT OF SCOPE)
Phase 12 Nyquist 缺口（RBE-01/03/04/05/07/08）、二控制器首帧停滞、d05 探针、Phase 12 review 跟进（WR-02..06/IN-01..06）、macos_route_test 截图 oracle 强化、GTX960 软渲染回退 / D3D-08 / example HUD 增强 — 均留 pending，不折入。

<phase_requirements>

## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| LCYC-01 | 统一 RenderBackend 生命周期接口与 golden 测试通过重基**零改动**（golden 冻结字节级对比，重基前后一致；为让 CI 变绿而重新生成的 golden 数 = 0） | SC1 mapping: 9 fixtures + 冻结集清单 + 本机 golden runner（§SC1） |
| LCYC-02 | 新基线上重验既有门禁：4K 30 分钟零丢帧 + 100 轮 resize/dispose soak + 公共 API 反射冻结测试 + dispose 后 StateError 套件（+ ROADMAP SC2/SC4/SC5 的 reason 矩阵、失败注入、1000-cycle、双 renderer shader-cache） | SC2–SC5 mappings（§SC2–§SC5）+ sequencing（§Sequencing） |
</phase_requirements>

## Summary

Phase 24 is a **re-verification, not new construction**: every gate it needs already exists as a test asset in the repo, all of them ran green on the pre-23 stack, and the phase's job is to re-run them against the real 2.6 dylib and record deltas against the Phase 4/17 bands under D-03 rules. The SC→asset mapping below is complete: each SC has named files, commands, and the exact assertion each makes today. Two mapping-level surprises the planner must handle: (1) the "31 入口" StateError count is a Phase 1-era figure — the current calls list in `mpv_test.dart` has **29** entries because IN-02 made `errorString`/`eventName` guard-free since Phase 3 (SC4 should assert the current table and record the count as an expected difference, not chase 31); (2) the only automated shader-cache assertion (`render_d3d11_smoke_cache`) is **gpu-next and Windows only** — SC5's "gpu AND gpu-next" requirement has a real gap for the gpu renderer that needs an evidence-form decision (explicitly given as Claude's discretion in CONTEXT).

Bundle consumption is already solved locally: the mpv_kit_libs build hook cache at `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.6-pre/` holds the verified windows-x64 extraction (archive + `windows-x64.ok` stamp, present on this machine as of Nov 30 15:03), so plain `flutter test`/`dart test` runs consume the real 2.6 dylib with no download step. `tools/pinned_bundle_identity.sh` (Phase 17.1-06 precedent) is the identity-proof tool for the RTX session. The `gh release download` truncation quirk from 23-03 is an intermittent client-path issue — the rule is curl + `sha256sum -c SHA256SUMS` on any fresh download.

Sequencing: run cheap local suites first (no GPU, no CI wait), then trigger one hosted CI pass of all three workflows on the branch head (which now consumes the new pin everywhere — including the macOS first-run cell that ran the old 2.7 bundle during 23-03), and do the RTX 4060 session **last** with pre-flight identity/short probes so the expensive 30-minute endurance runs execute exactly once per backend under the Phase 17 hands-off/window-in-front discipline.

**Primary recommendation:** Verify in five tiers — (T0) pinned-bundle identity + local Dart suites + local golden runner rebuild; (T1) hosted CI full matrix (one pass, three workflows); (T2) RTX pre-flight (identity + PROBE matrix + ≤60 s bench smoke); (T3) RTX soaks then 4K endurance once each; every delta vs the Phase 17 band recorded per D-03 before any re-baseline claim.

## SC Mapping (per-SC test assets, what each asserts today)

### SC1 — Golden freeze byte-identical, regenerations = 0

| Asset | Path | What it asserts | Where it runs |
|-------|------|-----------------|---------------|
| 9 golden fixtures | `native/tests/golden/{sw,vk,vk_fallback,vk_retire_twice,sw_retire_twice,chain,linux_chain,api_override,fault}.txt` [VERIFIED: ls of native/tests/golden/] | Byte-exact per-line traces of the plugin renderer state machine (each fixture header defines its line vocabulary; "each line is compared exactly", "they change only in reviewed commits" — api_override.txt header) | Local runner + CI meson |
| Frozen binaries | `video_renderer_golden_{sw,vk,vk_fallback,vk_retire_twice,sw_retire_twice}.cc` — meson.build registers each with `files('golden/<name>.txt')` and the recurring comment "a separate binary because the golden set above is frozen" [VERIFIED: native/tests/meson.build] | The frozen five scenarios; new scenarios must go to NEW binaries (established pattern — Phase 24 adds none) | meson test (CI 6 targets), local MSVC runner |
| Golden-freeze manifests | `.planning/milestones/v3.0-phases/{12-renderbackend-seam/evidence/golden-freeze.sha256, 14-windows-native-d3d11-backend/evidence/golden-freeze-14.sha256 + golden-freeze-14-rcc.sha256, 17-fallback-hardening-uhd-regression/evidence/golden-freeze-17.sha256}` [VERIFIED: read this session] | Each manifest pins exactly **5 files**: `renderer_harness.h`, `video_renderer_golden_sw.cc`, `video_renderer_golden_vk.cc`, `golden/sw.txt`, `golden/vk.txt`. golden-freeze-17.sha256 header: "Only native/tests/video_renderer_golden_vk.cc changed (vk-gpu-timeout judged as device wait + engine backoff...)"; its values: `4dd9194e… *renderer_harness.h`, `d6a33115… *video_renderer_golden_sw.cc`, `5c2cb3be… *video_renderer_golden_vk.cc`, `4aa10846… *golden/sw.txt`, `29267e0b… *golden/vk.txt` (quoted verbatim from the file). The other 7 fixtures are NOT in any manifest — their freeze is review-history-based | Discretion item: "沿用既有清单或重建等价物". Recommend: re-hash all 9 fixtures + harness + 5 golden .cc into one Phase 24 re-freeze manifest (supersedes the 5-line 17 manifest), since SC1's wording covers the whole golden face |
| Local runner | `build/phase17/goldens/{build_all.bat, run_all.sh}` + prebuilt .exe [VERIFIED: files exist this session; run_all.sh lines 1-40 read] | run_all.sh runs all 13 renderer tests with meson args (`--slack-ms=250`), one line each, `ALL rc=0` tail. **Binaries are stale (compiled from pre-Phase-23 plugin sources) — `build_all.bat` rebuild against current sources is REQUIRED before SC1 evidence** (precedent: 17-01 did exactly this copy-to-phase17-and-add-fault_test) | Local, RTX 4060 host, no display needed; vk scenarios use the machine's real Vulkan 1.3 device headlessly (precedent: `local-17-01-fault.log` = "17-01 local MSVC 14.44 /W4 /WX run, RTX 4060 host", all rc=0) |
| CI meson | `.github/workflows/native-verify.yml` — verify-tier jobs build patched libmpv then run native/tests on **6 targets**: ubuntu-24.04, ubuntu-24.04-arm, macos-15, macos-15-intel, windows-2025, windows-11-arm [VERIFIED: runner lists at workflow lines 44/628/714] | Same golden + fault + swap + bind + affinity + chain suites under sanitizers too | Hosted CI |

Key nuance for "zero changes": golden tests link a **fake libmpv** (`renderer_harness.h`; meson.build: "Neither libmpv nor a Vulkan loader is linked") — the vendor swap cannot touch them directly. What the swap DID touch is the plugin sources they compile (`packages/mpv_kit_video/src/{video_renderer.cc, vulkan_backend.cc}` — param rename back). SC1 proves the state machine's observable traces are byte-identical through that rename. Phase 23 already restored `native/tests/` to `c51ab53^` byte-identical (`git diff c51ab53^ -- native/tests/` empty, per 23-VERIFICATION Required Artifacts), so the fixtures side of the comparison is already proven; the *runtime* side is what Phase 24 re-runs.

### SC2 — ADR 0004 reason grammar byte-reproduction + forced-backend matrix

| Asset | Path | What it asserts |
|-------|------|-----------------|
| Reason grammar golden | `native/tests/golden/api_override.txt` (12 scenarios: api-unset/empty/software/vulkan/vulkan-unavailable/unknown/case/overlong/renderer-intersection/reread…) run by `video_renderer_api_test.cc` | Byte-exact `reason` strings. Grammar: head = `api (renderer) on device` (e.g. `start ok backend=vulkan reason="vulkan (gpu-next) on <device>"`), trails `"<candidate> unavailable: <why>"` per candidate in chain order; forced-API exclusions read `excluded by MPV_KIT_VIDEO_API=<api>` [VERIFIED: file read this session, lines 25-109 quoted] |
| ADR 0004 | `docs/adr/0004-render-backend-reporting.md` — Decision 1: `MpvVideoBackend { vulkan, software }` frozen, `.vulkan` = GPU zero-copy backend, concrete API = first token of `MpvVideoController.reason`; Decision 4: `MPV_KIT_VIDEO_API` forces, no fallback [VERIFIED: header read] | Enum pin lives in `packages/mpv_kit_video/test/video_controller_test.dart` (pins `MpvVideoBackend.values` to `['vulkan','software']`) |
| Forced-backend matrix | `tools/backend_matrix.sh` — cells: linux `opengl:render vulkan:render software:render` (xvfb prefix), windows `d3d11:render software:render vulkan:unavailable`, macos `vulkan:render software:render`; per cell runs `example/integration_test/texture_probe_test.dart` with `MPV_KIT_VIDEO_API=<api> MPV_KIT_EXPECT_BACKEND=<expect>`, asserts exit 0 + `PROBE {"api":"<api>"` (or `PROBE-UNAVAILABLE`) in the log; last line `BACKEND-MATRIX-SUMMARY platform=<os> cells=<n> ok=<m>` [VERIFIED: script lines 1-80 read] | Hosted windows `vulkan:unavailable` is an *asserted absence* (WARP only); the real Windows Vulkan cell is RTX-only (17-04 precedent) |
| Probe test | `example/integration_test/texture_probe_test.dart` — `PROBE {json}` line, hwdec=no, non-black pixel probe before/after resize, resize keeps texture id, second controller gets same backend, `MPV_KIT_EXPECT_BACKEND=render\|unavailable` (unavailable asserts `render_init` with the forced api's own reason) [VERIFIED: header/env surface read] | |
| CI matrix + API fixture | `native-verify.yml` integration-test job (3 platforms) — `MPV_KIT_EXPECT_LIBMPV_API: '2.6'` at line 400 [VERIFIED: 23-VERIFICATION Truth #4 + workflow read]; BACKEND-MATRIX-SUMMARY asserted at the :527 step | macOS **first-run cell uses the pinned bundle** (`env -u MPV_KIT_LIBMPV_PATH`, workflow :330-342) — this is the exact cell that consumed old v0.1.5/2.7 during the 23-03 gate run; re-running CI on the current head (pin already flipped to v0.1.6-pre, commit 0754bc9) makes this cell consume the real 2.6 dylib. Windows/Linux cells stage the branch-build artifact (same-commit 0.42.0 source) |
| RTX matrix rows | Phase 17 band (`docs/perf/fallback-uhd-regression.md` VER-02): expected reasons verbatim registered in `rtx-prep.txt`, asserted `expect_match=yes`: `d3d11 (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU; vulkan/gpu-next unavailable: excluded by MPV_KIT_VIDEO_API=d3d11` / `vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU` / `software (sw) on cpu; ...` [VERIFIED: quoted from band doc] | Re-run the three `matrix-rtx-*` cells; byte-compare reason strings vs 17-04's registered expectations |

### SC3 — RTX 4060 endurance + soak vs Phase 4/17 bands

| Asset | Path | What it asserts |
|-------|------|-----------------|
| Endurance harness | `example/integration_test/uhd_endurance_test.dart` — env `MPV_KIT_BENCH_{SIZE,SECONDS,LABEL,RENDER,SOURCE}`; `MPV_KIT_BENCH_RENDER=1` really renders every frame (BENCH line carries `"rendered": true`); output `BENCH <label> {json}` [VERIFIED: env surface + print line read] | 4K (3840x2160 × 1800 s) zero-drop gates |
| Soak harness | `example/integration_test/backend_soak_test.dart` — 100 resize/dispose rounds, 250 ms apart, sizes alternate 1280x720/640x360, ≥30 s padding; asserts rounds==100, seconds ≥30, deviceLost==0, renderErrors<10, idleSoak==0; `MPV_KIT_SOAK_MEMORY=rss` asserts flat RSS; deliberately records `lastControllerFrame` instead of waiting (open finding NOT leaked into the verdict — D-02 boundary) [VERIFIED: header read] | 100-round soak per forced backend |
| Memory rule | `example/integration_test/soak_memory.dart` (+ `example/test/soak_memory_test.dart`, pre-registered `2296c9a` before any measurement): 11 checkpoints (round 0, every 10th; fewer = `insufficient`, never flat); `late = c10 − c6`; **growth iff late > 32 MiB, or last four steps each rise ≥1 MiB and late > 8 MiB** [VERIFIED: quoted from band doc §Pre-registered memory rule] | Thresholds must NOT change post-measurement (Phase 17 rule) |
| VRAM sampler/verdict | `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/tools/{vram_sample.ps1, vram_verdict.dart}` (1 s CIM sampler; verdict joins checkpoint timestamps) [VERIFIED: tools dir exists] | Per-run VRAM flat verdict on soaks |
| Session wrapper | `…/17-…/tools/rtx_run.sh` — gate+ledger: refuses to start on failed gate (desktop unlocked, AC power, repo disk ≥5632 MiB, no leftover example, no ≥10% GPU engine processes besides dwm, product code == registered sha), logs never overwritten, `--attempt <n>` for user-approved repeats [VERIFIED: band doc §RTX 4060 session + 17-04 PLAN truths] | Copy/adapt for Phase 24 (17 path lives under `.planning/milestones/v3.0-phases/…` now — the doc's `.planning/phases/…` path is the pre-reorganization spelling) |
| Identity proof | `tools/pinned_bundle_identity.sh TARGET [APP_LIB_DIR]` — 6 checks ending in `PINNED-IDENTITY tag=<tag> target=<target> stamp=match archive=match manifest=ok libs=<n> … libmpv_sha256=<hash>`; "Used by the pinned-only steps of flutter-plugin.yml (Phase 17.1) and by the RTX check of Plan 17.1-06" [VERIFIED: script header lines 1-40 read] | Proves the RTX run used the pinned v0.1.6-pre files |
| Phase 4 band | `docs/perf/2026-10-24-uhd-endurance.md` — 4K PASS: frame-drop-count **0**, decoder-frame-drop-count **0**, total-avsync-change −0.0333 s bounded, avsync peak 4.74e-05 s, vo-delayed-frame-count avg/max 0/0, estimated-vf-fps 30.0, renderErrors/deviceLost 0/false. Vintage: hook build v0.1.0-dev.3 = **mpv v0.41.0-1113-gfd9265a905** [VERIFIED: quoted] | Metric set origin |
| Phase 17 band | `docs/perf/fallback-uhd-regression.md` — 4K 1800 s rendered: d3d11 attempt3 / vulkan / hevc-d3d11 all frameDropCountFinal **0**, decoderDrops 0, voDelayedMax 0, avsyncPeakAbs 1.48e-05/1.98e-05 s, renderErrors 0, deviceLost false, example-in-front 1774-1777 of 1775-1779 rows; **attempts 1/2 (window covered) FAILED with 3 and 5 drops** — the band's zero-drop claim is conditioned on hands-off + window-in-front. Soaks: d3d11/vulkan/software RSS flat (+12.6/+13.4/+7.9 MiB), VRAM flat, 100/39.2s / 100/38.4s / 100/30.9s. Vintage: Phase 16 release bundle, `libmpv-2.dll` sha256 `e63ccc2a6d89f431206654b81f125d69c28c656f66da319412e9b278b8ed9d3c`, Flutter 3.47.8, driver 617.42 [VERIFIED: quoted] | Like-for-like comparison target (same machine; note the doc's own warning that Phase 4→17 was *not* like-for-like — Phase 17 rows are the correct like-for-like base) |

### SC4 — API freeze + StateError suite + failure injection + 1000-cycle soak

| Asset | Path | What it asserts |
|-------|------|-----------------|
| API reflection freeze | `packages/mpv_kit/test/api_freeze_test.dart` — `dart:mirrors` over `Mpv`/`Player`; public surface must equal the `_baseline` maps + exactly the documented `*ForTesting` seams (Mpv: `nativeEntriesForTesting`, `ignoredOptionsForTesting`; Player: `stateStreamsForTesting`, `demuxerQueueBudgetForTesting`, `decoderThreadsForTesting`). Needs **no libmpv** [VERIFIED: full file read] | Zero drift of the frozen public API |
| StateError suite | `packages/mpv_kit/test/mpv_test.dart:248-310` `group('post-dispose guard')` — "every public Mpv entry point throws StateError without a native entry": the calls array has **29 entries** (initialize, clientName, clientId, timeNs, createClient, loadConfigFile, setOptionString, setOption, command, commandString, commandAsync, setProperty, setPropertyString, deleteProperty, getProperty, tryGetProperty, getPropertyString, setPropertyAsync, getPropertyAsync, observeProperty, getOptionValue, setOptionValue, registerStreamProtocol, requestLogMessages, requestEvent, hookAdd, hookContinue, wakeup, waitAsyncRequests); in-file comment: "errorString/eventName are guard-free since Phase 3 (IN-02)". Plus post-dispose observer-stream and sync-listener-dispose tests. Requires libmpv (`MPV_KIT_LIBMPV_PATH`) [VERIFIED: lines 240-334 read; count made this session] | **ROADMAP/PROJECT.md say "31 入口"** — that is the Phase 1 figure; 31 − 2 (IN-02 guard removal) = 29 today. Assert the current 29 and record the count delta as expected-difference (D-03); do not "restore" 31 |
| Failure injection (Dart) | `packages/mpv_kit/test/failure_injection_test.dart` — 9 tests: read/seek/close-throwing stream sources contained, throwing observer/events/state listeners don't stop others, throwing dispose hook doesn't skip later hooks or the core, close-failure-before-stream-close, original error surfaced on re-open [VERIFIED: test list grep] | Tagged `failure-injection` in `packages/mpv_kit/dart_test.yaml` (not skipped by default — only `lifecycle` is) [VERIFIED: dart_test.yaml read] |
| Failure injection (native) | `native/tests/video_renderer_fault_test.cc` + `native/tests/golden/fault.txt` — 7 scenarios (create-device-lost-next-api, create-every-gpu-candidate-fails, runtime-device-lost-then-recreate, runtime-timeout-storm with `gpu_timeout` on failures 1,2,4 and 100→3200 ms backoff + 5000 ms cap, alloc-fails-then-backoff-recovers, alloc-fails-resize-retries-at-once, alloc-fails-persist-recreate-same-backend); boundary per 17 decision: **chain advances only during creation; a running controller never switches backend** [VERIFIED: scenario table quoted from band doc VER-01] | meson (CI) + local MSVC runner |
| 1000-cycle lifecycle soak | `packages/mpv_kit/test/lifecycle_test.dart` — skipped by default; run exactly `dart test test/lifecycle_test.dart -t lifecycle --run-skipped` from `packages/mpv_kit`; @Timeout 5 min; 20 warm-up cycles then 1000 create/dispose cycles, every state stream must reach `done` (5 s bound each), RSS growth < 64 MiB via `ProcessInfo.currentRss`; uses `vo=null, ao=null`; needs libmpv [VERIFIED: full file read] | Process-wide RSS ⇒ must be the only suite loaded in that invocation |

### SC5 — patch-0003 shader-cache attach on gpu AND gpu-next

| Asset | Path | What it asserts |
|-------|------|-----------------|
| Patch 0003 | `native/patches/0003-libmpv_vk-persistent-shader-cache.patch` — touches **only** `video/out/vulkan/libmpv_vk.c`; attaches a `pl_cache` to the imported pl_gpu (SPIR-V compilation + pipeline objects); files use vo_gpu_next's layout (`shader_<key>` in `--gpu-shader-cache-dir`), "so both renderers can share a cache" [VERIFIED: patch header + diff headers read] | The attach itself |
| Automated cache test | `render_d3d11_smoke_cache` meson test (Windows-only): `render_d3d11_smoke.c` args `[gpu-next\|gpu] [--cache-dir=<dir>]` — comment: "--cache-dir persistent shader cache test (**gpu-next only**)"; two runs on one cache dir: second must read first's files, write none of its own, and log ≥1 `cache_load_obj` with non-zero size; cache files are `shader_<16 hex>` (vo_gpu_next.c layout); sets `gpu-shader-cache=yes` + `gpu-shader-cache-dir` [VERIFIED: lines 18-25, 200-259, 350-424 read] | **Gap: the gpu renderer has NO automated cache assertion today.** SC5's "gpu 与 gpu-next 双 renderer 断言" requires either extending the smoke to a `gpu --cache-dir` variant (new binary/scenario — code work) or a log-based attach assertion on a gpu renderer run (discretion: "日志断言 vs 行为断言，或两者") |
| Ownership premise | `.planning/research/ARCHITECTURE.md:95` — "On 0.42.0 the mppl_video shadow **disappears** — 0003 is again the only cache on *both* paths, which is the v0.1.4-era behavior" [VERIFIED: line quoted] | What SC5 proves is prerequisite to Phase 26 shader-cache ownership |

## Bundle Consumption (verified path)

**Pin (source of truth):** `packages/mpv_kit_libs/lib/src/bundles.dart` [VERIFIED: full file read]
- `const bundleTag = 'v0.1.6-pre';` (line 18)
- URL: `Uri.https('github.com', '/TATboy210/mpv_kit/releases/download/$bundleTag/libmpv-$target.tar.gz')` (lines 21-24)
- Pins (lines 28-35, quoted verbatim): `linux-arm64 c5d2122572516a82faaf4b645105ff23ca0498c2911432ed6f3897c7ab1651c4`, `linux-x64 6e55db4567a48aa2101d2cb809cccd010a91a59e2df06e60893a75edf20d0fac`, `macos-arm64 2f6797834f688b439910e659b771837702d3be82fa4cb6ac1c2fad4cc113d920`, `macos-x64 21b6afc915298b2b296f022a17c4c61ac1f02c6bdcddc1338bbdf471e6170cc0`, `windows-arm64 aaf83448d94bbed4837e1c4d8dd0a9420d359f9c79458339eb1b8fdfa9402566`, `windows-x64 41c28eaecf2ca5dc12add03a58bd0b47aeabf2925799b1332c86e6b642e7f798`

**Hook mechanics:** `packages/mpv_kit_libs/hook/build.dart` — order: (1) user define `libmpv_bundle` (path to tar.gz or extracted dir; extracted dirs verified against their `MANIFEST.txt`), (2) pinned release asset via `resolvePinnedBundle` (sha256 of archive + per-file MANIFEST verification; extracted to `outputDirectoryShared/<tag>/`; `<target>.ok` stamp holds the pinned hash; `pruneStaleBundles` removes older tag dirs only after successful install). If neither applies: no asset, mpv_kit falls back to `MPV_KIT_LIBMPV_PATH` / system libmpv [VERIFIED: build.dart read in full].

**Where bundles land locally (empirically verified on this machine):** `<repo>/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.6-pre/` — contains `libmpv-windows-x64.tar.gz` (26,087,995 B), extracted `windows-x64/` (full DLL closure incl. `lib/libmpv-2.dll`, `libshaderc_shared.dll`, `libplacebo-387.dll`, …), and `windows-x64.ok` (64-hex stamp). Timestamped Nov 30 15:03 — **the real 2.6 dylib is already cached; plain `flutter test` / `dart test` on this machine consumes it with no download.** [VERIFIED: directory listing this session]

**Consuming for a specific run:**
- Dart tests needing libmpv (`mpv_test`, `player_test`, `lifecycle_test`, …): set `MPV_KIT_LIBMPV_PATH` to the extracted DLL (`D:\mpv_kit\.dart_tool\hooks_runner\shared\mpv_kit_libs\build\v0.1.6-pre\windows-x64\lib\libmpv-2.dll`) and put that lib dir on `PATH` for the dependency closure (Phase 4 doc's exact command shape: `MPV_KIT_LIBMPV_PATH="$LIB/libmpv-2.dll" PATH="$PATH:$LIB"`). `MpvLibrary` is **strict**: an explicit path is never fallen back from — it loads or throws `MpvLibraryNotFound` (`packages/mpv_kit/lib/src/ffi/library.dart:14,27,38,82,104`).
- Flutter example runs: the hook supplies the bundle automatically (pin already flipped); no env needed. Windows note from native-verify.yml:272-283: Windows searches the exe directory before PATH, and the hook puts pinned-bundle DLLs there — same-name dependency DLLs shadow foreign closures, which is exactly why the hook path is the single consistent closure.
- RTX session identity gate: `bash tools/pinned_bundle_identity.sh windows-x64 [example/build/windows/x64/runner/Debug]` → require the `PINNED-IDENTITY tag=v0.1.6-pre … stamp=match archive=match manifest=ok` line with `libmpv_sha256` = the MANIFEST hash of libmpv-2.dll (compute at run time from the cached MANIFEST; the *archive* pin is 41c28eae… above).

**Fresh download fallback (gh truncation trap):** 23-03-SUMMARY:193 — "`gh release download` truncated 5 of 8 assets at byte-identical offsets across two attempts (e.g. 9361472/16968158); curl fetched the same files complete… all 8 assets pass `sha256sum -c` (exit 0)". 23-04-SUMMARY:183 — the quirk "did NOT materialize" on the next try: it is **intermittent**. Rule: download with `curl -L -o <file> https://github.com/TATboy210/mpv_kit/releases/download/v0.1.6-pre/libmpv-windows-x64.tar.gz`, then verify against the release `SHA256SUMS` (`sha256sum -c`). Prior verified copies also exist at `.planning/tmp/23-04-dl/` (SHA256SUMS + tarball) and `.planning/tmp/23-04-extract/` (MANIFEST-verified extraction).

## Community Signals (with URLs)

| Signal | Finding | Impact on Phase 24 |
|--------|---------|--------------------|
| mpv #15099 lineage (gpu-next loop memory growth) | [Open issue](https://github.com/mpv-player/mpv/issues/15099): looping playback, vo=gpu-next, endless RAM growth; originally NVIDIA+OpenGL (Linux, driver-related; reporter on 0.35.1, not present in 0.32); guidocella (Jan 23, 2026) no longer reproduces on latest NVIDIA driver — suspects a driver fix via "explicit scheduling points inserted into a buffer populating loop"; a Windows libmpv/OpenGL variant was "a different leak fixed by #17303". No mpv fix commit identified; issue still open | ROADMAP SC3 explicitly names this lineage for the re-baseline. Our Windows endurance cells run Vulkan/D3D11 render APIs (not OpenGL) and our loop run is 1800 s (not 20 h) — exposure is low, but record VRAM/RSS curves honestly; any late-phase growth on the HEVC loop or soaks is an expected-difference record under D-03, and the HEVC loop source makes a direct (bounded) comparison possible |
| mpv 0.42 embedder regressions | No mpv_render_context_create / libmpv render regression tied to 0.42 surfaced ([client-api-changes.rst](https://github.com/mpv-player/mpv/blob/master/DOCS/client-api-changes.rst) is authoritative). Vendored tree confirms API 2.6 vs 2.5 is **purely additive**: `add MPV_RENDER_API_TYPE_D3D11 render API backend, along with MPV_RENDER_PARAM_D3D11_INIT_PARAMS and MPV_RENDER_PARAM_D3D11_FBO, and a new render_d3d11.h header` [VERIFIED: native/mpv/DOCS/client-api-changes.rst quoted this session]. Debian's 0.41→0.42 migration block is packaging-stage, not a runtime signal ([tracker](https://tracker.debian.org/mpv)) | Supports the premise that reason grammar / render param semantics re-baseline cleanly; 2.6 D3D11 additions are exactly what patch 0001 rides on |
| 0.42 release surface | [9to5Linux coverage](https://9to5linux.com/mpv-0-42-video-player-released-with-amd-frame-rate-conversion-filter): AMD frame-rate conversion filter, Wayland session/color management — display-stack features not in mpv_kit's render path (Windows/macOS/linux-xvfb) | No watch item; record as "reviewed, not applicable" |
| mpv-winbuild/zhongfly 0.42-era build breaks | No 0.42-specific build break found ([zhongfly CI runs](https://github.com/zhongfly/mpv-winbuild/actions) green through 0.42-era commits). Nearest signal is a master-branch post-0.42 eof-close behavior [discussion #17902](https://github.com/mpv-player/mpv/discussions/17902) — master-only, not 0.42 | We consume their CI model; nothing actionable for 0.42.0 |
| Flutter external-texture resolution-switch jank | media_kit history: [Windows resize crash #17](https://github.com/media-kit/media-kit/issues/17) (surface resize crash, partially Flutter bugs, fixed), [black-screen reports #1048](https://github.com/media-kit/media-kit/issues/1048)/[#1125](https://github.com/media-kit/media-kit/issues/1125), and a PR "keep a size fixed through setSize across videoParams changes" — the exact failure mode mpv_kit's texture-ring resize path handles; [Alibaba external-texture optimization writeup](https://medium.com/hackernoon/rendering-external-texture-an-flutter-optimization-by-alibaba-c5ed143af747) documents resize-rerender jank class | Watchlist only: the soak (rapid resize, texture id kept) and switch_resize/texture_probe tests already assert this class on our stack. **Flutter version moved 3.47.8 (Phase 17 band) → 3.50.1 (this machine, verified today)** — Impeller/texture behavior may differ; record Flutter version in every Phase 24 evidence row (expected-difference candidate #1 if probe/soak timings shift) |
| MoltenVK/macOS IOSurface lifecycle | No new embedder-relevant MoltenVK lifecycle issue surfaced in this pass | Phase 13 heritage, low priority per mandate — recorded, no action |

## Sequencing (local / hosted CI / RTX, avoiding duplicate endurance)

**T0 — local, no display, no GPU contention, minutes (run first):**
1. `bash tools/check_patches.sh` (network replay; PATCH-DRIFT OK base=b0841e8c… patches=7 — 23-VERIFICATION precedent) + `dart run tools/pin_bundles.dart --check` + `dart test test/bundle_test.dart` in mpv_kit_libs (27 tests).
2. `dart test test/api_freeze_test.dart` (mirrors; no libmpv).
3. Rebuild local golden runner: copy `build/phase17/goldens/{build_all.bat,run_all.sh}` → `build/phase24/goldens/`, add nothing (no new scenarios — D-02), rebuild all 13 binaries `/W4 /WX`, run → `ALL rc=0` (17-01 precedent). Compare all 9 fixture outputs byte-identical; write the Phase 24 re-freeze manifest (discretion).
4. `MPV_KIT_LIBMPV_PATH=<hook cache dll> dart test` full mpv_kit suite + `dart test test/lifecycle_test.dart -t lifecycle --run-skipped` (isolated invocation) + `failure_injection_test`.
5. `pinned_bundle_identity.sh windows-x64` — identity proven BEFORE any flutter build.

**T1 — hosted CI, one pass of all three workflows on the branch head (longest wall-clock: libmpv builds; start it early, in parallel with T0):**
- `native-verify.yml`: patch-drift, 6-target verify builds + meson tests (goldens, fault, swap/bind/affinity/chain, `render_d3d11_smoke_cache` on windows), sanitizers, flutter-video-coverage, integration-test matrix (windows d3d11/software + d3d11_device_lost + hwdec negative; linux opengl/vulkan/software matrix + ubuntu opengl soak `MALLOC_ARENA_MAX=1`; **macos first-run cell now on the v0.1.6-pre bundle** — the 23-03 vintage gap closes here), `BACKEND-MATRIX-SUMMARY` 8/8.
- `flutter-plugin.yml`: INT-1/INT-2 pinned-only runs with `PINNED-IDENTITY` lines.
- `macos-route.yml`.
- Gate rule: all three runs same head sha; record run IDs in evidence (23-03 pattern).

**T2 — RTX pre-flight (same session as T3, cheap, no endurance started yet):**
- Gates via the session wrapper (adapt `rtx_run.sh`; registry: `rtx-runs.txt` style ledger).
- `pinned_bundle_identity.sh windows-x64 example/build/windows/x64/runner/Debug` (app copy byte-identical).
- `matrix-rtx-d3d11 / -vulkan / -software` (texture_probe, seconds each) — reason strings byte-compared vs 17-04 registered expectations.
- Optional 60-second bench smoke (`MPV_KIT_BENCH_SECONDS=60 MPV_KIT_BENCH_RENDER=1`) to validate the harness path before burning the 30-minute runs.

**T3 — RTX endurance (once each; ~35-40 min wall total for soaks + 2×30 min endurance + optional HEVC run):**
Order within session: soaks first (d3d11/vulkan/software, ~30-40 s each, `--vram`), then `uhd4k-1800-d3d11`, `uhd4k-1800-vulkan`, then (recommended — it is part of the 17 band) `uhd4k-hevc-1800-d3d11` under `MPV_KIT_REQUIRE_HWDEC=d3d11va`; `hwdec-require` positive + negative legs. **Discipline: hands-off, example window in front, no GPU contention — the Phase 17 band's zero-drop claim is conditioned on exactly this (attempts 1/2 failed with the window covered). A Phase 24 drop under occlusion is an environment fact, not a regression (D-03: 不把环境噪声写成回归).** If a run must repeat: `--attempt <n>` ledger entry + user approval, per 17-04.

**Anti-goal:** never run 4K endurance before T2 proves identity+matrix+harness; a failed endurance run consumes 30 minutes and a re-run needs a ledger row — the sequencing exists so the expensive runs happen at most once per backend.

## Watchlist (expected-difference candidates for the Phase 4/17 band comparison)

| # | Item | Old band | New run | Handling |
|---|------|----------|---------|----------|
| W1 | **Flutter version** | 3.47.8 stable (17 band) | 3.50.1 stable on this machine [VERIFIED today] | Record per-run; any probe/soak timing shift is expected-difference, not regression |
| W2 | **libmpv vintage** | P4: mpv v0.41.0-1113-gfd9265a905 (dev.3); P17: Phase 16 release bundle DLL sha e63ccc2a… (2.7-era master-snapshot) | v0.1.6-pre official 0.42.0, archive pin 41c28eae…, client API 2.6 | Version strings in logs differ by design; HWDEC-IDENTITY / PINNED-IDENTITY lines carry the proof |
| W3 | **GPU driver** | 617.42 | 32.0.16.1742 = 617.42 (same) [VERIFIED today] | No delta — state it |
| W4 | **#15099 lineage** | not observed in 17 band | watch soak late-window + HEVC loop RSS/VRAM | Any growth → D-03 record with evidence; not silent, not panic |
| W5 | **Occlusion sensitivity** | P17 d3d11 attempts 1/2 = 3/5 drops with window covered; attempt 3 = 0 hands-off | enforce hands-off; if drops occur, check "example in front" rows first | Recorded band condition; do not re-baseline off a covered-window run |
| W6 | **StateError count** | "31 入口" (PROJECT.md/ROADMAP/Phase 1 docs) | 29 guarded calls today (IN-02, errorString/eventName guard-free since Phase 3) | Assert 29 + api_freeze baseline; record count delta as expected-difference (do not edit guards back in) |
| W7 | **avsyncPeakAbs** | no threshold; any increase = "worse" (P17 method), microsecond scale vs 33.3 ms frame | same method | Compare per-row like P17's table |
| W8 | **gpu renderer shader-cache** | no automated gpu-cache assertion exists | SC5 needs both renderers | Evidence-form decision (discretion): extend smoke to `gpu --cache-dir` variant, or log-assertion from a gpu renderer run with `gpu-shader-cache=yes` |
| W9 | **golden runner binaries** | build/phase17 binaries pre-date Phase 23 plugin-source changes | must rebuild (build/phase24) before comparing | Stale binary output is not SC1 evidence |
| W10 | **macOS CI cell vintage** | 23-03 ran pinned v0.1.5 (2.7) in the `env -u MPV_KIT_LIBMPV_PATH` cell | now consumes v0.1.6-pre (2.6) | This re-run is the SC2 evidence on real-2.6 for that cell |
| W11 | **ubuntu soak allocator** | `MALLOC_ARENA_MAX=1` measurement-env choice (b34a402) — RSS record meaningful only with it | keep the workflow env as-is | Do not reinterpret default-allocator numbers |

## Common Pitfalls / Known Traps (carried forward)

- **gh download truncation** — intermittent; curl + `sha256sum -c SHA256SUMS` on every fresh asset download (23-03:193; 23-04:183).
- **POSIX PATH form in Git Bash on Windows** — `RUNNER_TEMP`/Windows paths must go through `cygpath -u` for bash tools (backend_matrix.sh does this for its logdir); `MPV_KIT_LIBMPV_PATH` for Dart wants the **backslash form** (17 session recipe); `libmpv_bundle` user_define wants `cygpath -m` (forward-slash mixed) form (native-verify.yml:289, 17 recipe).
- **`lifecycle` tag skip** — plain `dart test` silently skips the 1000-cycle soak; the exact invocation is `dart test test/lifecycle_test.dart -t lifecycle --run-skipped`, alone in its process (RSS is process-wide).
- **Windows exe-directory DLL shadowing** — Windows loads DLLs from the exe dir before PATH; mixing staged artifacts and pinned-bundle closures in one app dir causes "The specified procedure could not be found" (native-verify.yml:272-283). One closure per app dir.
- **Hosted windows vulkan cell is an asserted absence** — `PROBE-UNAVAILABLE` is a pass of the *absence assertion*, not of the Vulkan backend; the real cell is RTX-only.
- **17 doc path drift** — band doc references `.planning/phases/17-…/tools/rtx_run.sh`; current tree is `.planning/milestones/v3.0-phases/17-…/tools/`.
- **meson/ninja not on this machine's PATH** [VERIFIED: probe this session] — local native tests run via the MSVC build_all.bat runner (17-01 precedent), not meson; the meson path is CI's.

## Environment Availability (probed this session)

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Flutter | example flutter tests (T2/T3) | Yes | 3.50.1 stable | — |
| Dart | packages/mpv_kit tests | Yes | 3.14.0 | — |
| RTX 4060 Laptop GPU | SC3 endurance/soak | Yes | driver 617.42 (32.0.16.1742) — same as band | — |
| v0.1.6-pre windows-x64 dylib | all real-dylib runs | Yes | hook cache populated Nov 30 15:03 (stamp + archive + extraction) | curl re-download + SHA256SUMS |
| gh CLI | CI run verification, release assets | Yes | on PATH (`C:\Program Files\GitHub CLI\gh`) | gh API via curl |
| curl | download fallback | Yes | mingw64 | — |
| meson/ninja | native meson tests locally | **No** | — | local MSVC runner (build_all.bat); meson runs in hosted CI |
| msys2 CLANG64 | local libmpv build (smoke tests) | Not found at D:\msys64 or C:\msys64 | — | smoke tests run in hosted CI only |

**Missing with fallback only:** meson/ninja + local libmpv build for smoke tests → covered by CI. Nothing blocking: every SC has an executable path today.

## Open Questions

1. **SC5 gpu-renderer cache evidence form** — extend `render_d3d11_smoke.c` with a `gpu --cache-dir` scenario (new scenario in a non-frozen binary: allowed pattern) vs log-based assertion vs both. What we know: patch 0003 explicitly claims both-renderer cache sharing (vo_gpu_next layout); the existing test is gpu-next/Windows only. Recommendation: planner picks the minimal form; a log assertion on a hosted-windows `gpu` smoke run may suffice for SC5's "attach" while Phase 26 owns behavioral cache ownership.
2. **Re-freeze manifest scope** — existing manifests cover 5 files; SC1 wording covers the golden face broadly (9 fixtures + binaries). Recommendation: Phase 24 writes one new manifest covering all 9 fixtures + harness + 5 golden .cc (supersession chain 12→14→14-rcc→17→24), using the same 5-line format.
3. **HEVC 4K run inclusion** — the 17 band contains `uhd4k-hevc-1800-d3d11` under `MPV_KIT_REQUIRE_HWDEC=d3d11va`; ROADMAP SC3 names only "4K 30 分钟零丢帧 + 100 轮 soak". Recommendation: include it (band completeness; it is the only run exercising the zero-copy decode path at 4K on the new dylib) — but it is the planner's cost/scope call.
4. **Whether SC3 compares to P4 band rows at all** — P4 ran a non-rendered variant on a 0.41-era dylib; P17's rendered rows are the like-for-like base. Recommendation: compare against P17 rows primarily; cite P4 for the metric-gate definitions only.

## Sources

### Primary (HIGH confidence — read in-repo this session)
- `.planning/phases/24-lcyc/24-CONTEXT.md`, `research-inputs.md`, `.planning/ROADMAP.md` §Phase 24, `.planning/REQUIREMENTS.md` (LCYC rows), `.planning/phases/23-vendor/23-VERIFICATION.md`
- `native/tests/meson.build`, `native/tests/golden/*` (9 fixtures), `native/tests/render_d3d11_smoke.c` (cache sections), `native/tests/render_vk_smoke.c`, `native/patches/0003-…patch`
- `packages/mpv_kit/test/{api_freeze,lifecycle,mpv,failure_injection}_test.dart`, `packages/mpv_kit/dart_test.yaml`, `packages/mpv_kit_libs/{hook/build.dart, lib/src/{bundle,bundles}.dart}`, `packages/mpv_kit/lib/src/ffi/library.dart` (env contract)
- `tools/{backend_matrix.sh, pinned_bundle_identity.sh}`, `.github/workflows/{native-verify,flutter-plugin}.yml`
- Band docs: `docs/perf/{fallback-uhd-regression.md, 2026-10-24-uhd-endurance.md}`; Phase 17 evidence dir + `rtx_run.sh` tooling + `golden-freeze-17.sha256`
- Empirical: hook cache listing, environment probes (flutter/dart/driver), `build/phase17/goldens/{build_all.bat,run_all.sh}`, `evidence/local-17-01-fault.log`

### Secondary (MEDIUM confidence — official changelog via vendored tree, cross-checked)
- `native/mpv/DOCS/client-api-changes.rst` (API 2.6 = D3D11 render API additions, verbatim quote)

### Tertiary (LOW-MEDIUM confidence — community, URLs in §Community Signals)
- mpv #15099 (open; NVIDIA+OpenGL lineage; guidocella Jan 2026 update), client-api-changes.rst on master, 9to5Linux 0.42 coverage, Debian tracker, media-kit issues #17/#1048/#1125, zhongfly CI runs

## Metadata

**Confidence breakdown:**
- SC→asset mapping: HIGH — every file opened this session; counts/commands quoted
- Bundle consumption: HIGH — pin read, hook read, cache verified present on this machine
- Community signals: MEDIUM — primary issue read directly (#15099); others search-level with URLs
- Sequencing: HIGH — every command shape is a Phase 4/17/23 precedent

**Research date:** 2026-11-30
**Valid until:** ~2026-12-30 (repo-side facts stable; re-verify Flutter/driver only if machine changes)
