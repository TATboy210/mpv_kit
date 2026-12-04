---
phase: 26-a4k-anime4k
verified: 2026-12-02T07:53:23Z
status: passed
score: 9/9 must-haves verified
covered_files:
  - ".github/workflows/native-verify.yml"
  - ".planning/phases/26-a4k-anime4k/26-01-PLAN.md"
  - ".planning/phases/26-a4k-anime4k/26-01-SUMMARY.md"
  - ".planning/phases/26-a4k-anime4k/26-02-PLAN.md"
  - ".planning/phases/26-a4k-anime4k/26-02-SUMMARY.md"
  - ".planning/phases/26-a4k-anime4k/26-03-PLAN.md"
  - ".planning/phases/26-a4k-anime4k/26-03-SUMMARY.md"
  - ".planning/phases/26-a4k-anime4k/26-04-PLAN.md"
  - ".planning/phases/26-a4k-anime4k/26-04-SUMMARY.md"
  - ".planning/phases/26-a4k-anime4k/26-05-PLAN.md"
  - ".planning/phases/26-a4k-anime4k/26-05-SUMMARY.md"
  - ".planning/phases/26-a4k-anime4k/26-REVIEW-DISPOSITION.md"
  - "example/integration_test/anime4k_hwdec_test.dart"
  - "example/integration_test/anime4k_matrix_test.dart"
  - "example/integration_test/anime4k_smoke_test.dart"
  - "example/lib/anime4k_panel.dart"
  - "example/lib/hud.dart"
  - "example/lib/main.dart"
  - "example/pubspec.yaml"
  - "example/test/anime4k_panel_test.dart"
  - "packages/mpv_kit/CHANGELOG.md"
  - "packages/mpv_kit/lib/mpv_kit.dart"
  - "packages/mpv_kit/lib/src/player/anime4k.dart"
  - "packages/mpv_kit/lib/src/player/player.dart"
  - "packages/mpv_kit/test/anime4k_api_test.dart"
  - "packages/mpv_kit/test/anime4k_chain_test.dart"
  - "packages/mpv_kit/test/api_freeze_test.dart"
  - "packages/mpv_kit_video/CHANGELOG.md"
  - "packages/mpv_kit_video/README.md"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_AutoDownscalePre_x2.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_AutoDownscalePre_x4.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Clamp_Highlights.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_M.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_S.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_Soft_M.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_Soft_S.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_Soft_VL.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_VL.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_CNN_x2_M.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_CNN_x2_S.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_CNN_x2_VL.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_Denoise_CNN_x2_M.glsl"
  - "packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_Denoise_CNN_x2_VL.glsl"
  - "packages/mpv_kit_video/assets/anime4k/LICENSE"
  - "packages/mpv_kit_video/assets/anime4k/MANIFEST.txt"
  - "packages/mpv_kit_video/lib/mpv_kit_video.dart"
  - "packages/mpv_kit_video/lib/src/anime4k/anime4k.dart"
  - "packages/mpv_kit_video/lib/src/anime4k/shader_store.dart"
  - "packages/mpv_kit_video/pubspec.yaml"
  - "packages/mpv_kit_video/test/anime4k_auto_tier_test.dart"
  - "packages/mpv_kit_video/test/anime4k_gate_test.dart"
  - "packages/mpv_kit_video/test/anime4k_store_test.dart"
  - "packages/mpv_kit_video/third_party/README.md"
covered_digest: "v4:sha256:0b9a3b8a37d6a2a27b24aaee47f5347e6c0bfb0bb7442b0ea753d85f245dee06"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 4
  total: 4
  not_honored: []
re_verification:
  previous_status: gaps_found
  previous_score: 8/9
  gaps_closed:
    - "SC4 / A4K-04：三后端验证矩阵（Vulkan gpu-next / D3D11 gpu / OpenGL gpu，含 CI lavapipe/llvmpipe 与 software 义务腿）全部 12 链编译+渲染冒烟阶段内实跑收口 —— commit 3d127e5 解耦 integration-test 与 macos 构建后，workflow_dispatch run 46828916093（headSha 3d127e5 = 当前 HEAD）12/12 jobs 全绿，三条 Linux A4K 腿（lavapipe vulkan gpu-next / llvmpipe opengl gpu / software）在 integration-test (ubuntu-24.04) job 143298399795 中实跑通过（验证者经 gh api 独立拉取原始作业日志核验）"
  gaps_remaining: []
  regressions: []
---

# Phase 26: A4K Anime4K Verification Report

**Phase Goal:** Anime4K v4.0.1（MIT，final release）以「全后端可用 + 用户可开关/选模式」方式集成：shader 资产随包分发（copy-to-cache + per-file sha256 清单 + LICENSE）、typed 开关/模式 API（A/B/C + 二级 A+A/B+B/C+A × HQ/Fast，runtime 生效、整链原子替换）、按分辨率/GPU 自动强度档（可独立回滚、默认关）、软件后端 typed unsupported、三后端验证矩阵与 RTX 4060 hwdec 零拷贝集成测试、example 面板。SDR-only；公共 API 只增不破；受保护面零触碰。
**Verified:** 2026-12-02T07:53:23Z
**Status:** passed
**Re-verification:** Yes — after gap closure

**独立验证声明:** 本报告不采信任何 SUMMARY 叙述。首轮验证中验证者亲自通读全部核心实现与测试源码，独立重跑资产 `sha256sum -c MANIFEST.txt`（15/15 OK）、全部负面 grep 门（全 0 匹配）、受保护面 `git diff 639bfa4..HEAD`（完全为空）、`packages/mpv_kit_video` 静态分析与全部单测（84/84 PASS）、`packages/mpv_kit` 静态分析与链表/冻结/真 libmpv headless 测试（13/13 PASS）、`example` 分析与面板/HUD 测试（17/17 PASS）、`tools/check_matrix.py` 与 YAML 校验、以及直接查询 GitHub API 核验 CI run `46702119232` 的真实作业状态。

**再验证声明（本轮）:** 针对唯一缺口 Truth #6 / SC4 / A4K-04，验证者独立复核：`git log --since`（首轮 verified 时间戳后仅 `.github/workflows/native-verify.yml` 一个实现文件变更，即 gap-closure 提交 `3d127e5`）；`git show 3d127e5`（integration-test `needs` 从 `[linux, windows, macos, hwdec-samples]` 解耦为 `[linux, windows, hwdec-samples]`，macos shard 暂时移除并留恢复注释）；经 `gh run view 46828916093 --json` 核验 run 实态（completed/success/headSha=3d127e5/attempt=2/workflow_dispatch，12/12 jobs success）；经 `gh api .../jobs/143298399795/logs` 与 `.../jobs/143298474636/logs` 独立拉取并 grep 原始作业日志核验三条 Linux A4K 腿与 Windows integration 腿的真实执行标记；attempt-1 job 143280840181 日志核验 macos-15-intel 单测 flake 与 rerun 结果。其余 8 条已通过 truths 按 Step 0 再验证模式执行快速回归（存在 + 基本一致性）：受保护面 diff 仍为空、`api_freeze` 仍 `+2/-0`、资产 15/15 SHA-256 OK、workflow YAML/check_matrix 全绿且零债务标记、决策覆盖门重跑 4/4。

## Goal Achievement

### Observable Truths

合并 ROADMAP §Phase 26 Success Criteria (SC1–SC5) 与五份计划（`26-01`..`26-05`）frontmatter `must_haves` 并按 26-PATTERNS §0 已固化前提修正核验：

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1 / A4K-01：Anime4K v4.0.1 的 14 个 `.glsl`（含 B+B Fast 必需的 `Anime4K_Restore_CNN_Soft_S.glsl`）+ `LICENSE` + `MANIFEST.txt` 作为 Flutter assets 随包分发进 `mpv_kit_video`，逐字节与 `MANIFEST.txt` 一致；provenance 入 `third_party/README.md`；Dart 源码零 http(s) URL（绝不 runtime 下载、绝不跟踪 master） | ✓ VERIFIED | 独立重跑 `sha256sum -c MANIFEST.txt` 15/15 OK（14 `.glsl` + MIT `LICENSE`），第 7 行为 `Anime4K_Restore_CNN_Soft_S.glsl`；`packages/mpv_kit_video/pubspec.yaml:18,32-33` 含 `crypto: ^3.0.8` 与 `assets/anime4k/`；`third_party/README.md:10` 含 `v4.0.1` 与 zip sha256；Dart 源码 `grep -rniE "https?://"` = 0 匹配（仅 2 个上游 Unlicense `.glsl` 注释第 24 行保留原样 `<https://unlicense.org>`）。再验证快速回归：源码零变更（`git log --since` 仅 workflow 文件），15/15 复验通过 |
| 2 | SC1 / A4K-01 + WR-01/WR-02：`Anime4kShaderStore` 经 package-asset key 解包至每用户绝对正斜杠 cache 目录（支持 Windows 含空格路径），拒绝相对与 `~~` 路径（抛 `Anime4kAssetException`）；内存字节与 `.tmp` 落盘均先验 SHA-256 再 `rename` 发布，失败回滚仅清理本调用 `.tmp` 不误删并发已发布缓存 | ✓ VERIFIED | 逐行审阅 `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart`（:87-104 `defaultCacheDir`、:136-159 `resolveCacheDir`、:242-281 先验 mem+disk SHA 后 rename + 仅删 `staged`、:315-326 `_validateAssetName`）；独立运行 `anime4k_store_test.dart` 17/17 PASS（含 WR-01 并发发布保护、WR-02 相对/`~~` 拒绝、含空格 Windows 路径、截断重拷、盘上 `MANIFEST.txt` 实检）。再验证：文件自首轮验证后零变更，CI linux 腿日志中 `gpu-shader-cache-dir` 落盘 288/408 个文件为该 store 的真实运行证据 |
| 3 | SC1 / A4K-01：Windows Vulkan `gpu-next` 单后端 tracer 冒烟打通资产→cache→node-array `glsl-shaders`→mpv 加载渲染→disable 清空，并首次行使 Phase 24 移交的 `gpu-shader-cache-dir` 非空与落盘行为断言 | ✓ VERIFIED | 审阅 `example/integration_test/anime4k_smoke_test.dart`（:132-357 全 8 步强断言：reason 前缀、store ensureAll+verifyCached、`gpu-shader-cache-dir` 非空、lavfi 60fps、node-array 写入与 read-back、6/6 `Loaded user shader:` + `Registering hook pass: Anime4K-`、disable 读回为空、磁盘 cache 条目）；RTX 4060 实跑于 `88be08e` 通过并被 26-04 `anime4k_matrix_test` 12/12 覆盖（注：review 修复 `97aa58f` 后已由 17 项 store 单测覆盖，且本轮 CI 于当前 HEAD 实跑同栈矩阵腿全绿，详见 Human Verification 观察 #3） |
| 4 | SC2 / A4K-02：`mpv_kit` 纯 Dart typed API（`Anime4kMode` 6 值、`Anime4kVariant` fast/hq、`Anime4kChain` 12 行 const 表精确覆盖 14 文件且单链零重复、`Anime4kGate.resolve` 双信号拒 software/未知不猜）+ `Player.setAnime4kChain`/`clearAnime4kChain` 仅经 `MPV_FORMAT_NODE` 数组原子替换/清空；全部负面 grep 门为 0 | ✓ VERIFIED | 审阅 `packages/mpv_kit/lib/src/player/anime4k.dart` 与 `player.dart:1255-1273`（按 ROADMAP §Phase 26 与 26-PATTERNS §0 前提修正：node-array 整链原子替换取代旧「per-file append/逗号」措辞）；独立运行 `anime4k_chain_test.dart` 8/8 PASS + 真实 libmpv `anime4k_api_test.dart` 4/4 PASS（vo=null 探针、原子替换零残留、清空为空、dispose 后 StateError）；负面门（`append-play`/`glsl-shaders-append`/`glsl-shaders-clear`/`glsl-shader-bind`/`setPropertyString.*glsl-shaders`/`glslShaders`/`join(`）在 player+anime4k+core 实跑全为 0 匹配。再验证：源码零变更；CI 12 链 `readBackOk=true` 与 chainLen（a=6/b=6/c=5/aa=7/bb=7/ca=6）逐项吻合该链表 |
| 5 | SC2 & SC3 / A4K-02 & A4K-03：`Anime4k` 门控 facade（软件后端或未知 reason 返回 typed unsupported 绝不写 `glsl-shaders`、手动默认 `fast` D-02、写入后同步 read-back 确认、`_opSeq` 并发守卫 WR-03）与 `Anime4kAutoTier`/`Anime4kAutoPolicy`（住 `mpv_kit_video`，`Player` 零改动；默认关 D-01；保守 GPU/分辨率策略表含 `fast`/`hq` 映射与宽高比 >=2x 门控 IN-02；严格覆盖检测含手动 `disable()`/`clearAnime4kChain()` CR-01、跨 `await ensureAll` 后同步重查 CR-02、`stop({rollback})` 捕获 `StateError`+`MpvException` 且 `finally` 清理 WR-04、tick 异常 benign swallow） | ✓ VERIFIED | 逐行通读 `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart`（817 行，含 `c2e8a91` 全部修复）；独立运行 `packages/mpv_kit_video` `flutter analyze` 0 issues + `flutter test` 84/84 PASS（含 `anime4k_gate_test.dart` 16/16 与 `anime4k_auto_tier_test.dart` 15/15 覆盖全部状态转换、并发、覆盖与回滚不变量）；`grep -rnE "autoTier\|AutoTier" packages/mpv_kit/lib/src/player/player.dart` = 0 匹配。再验证：源码零变更；CI software 腿 `softwareGateOk=true` + typed 拒绝消息为 facade 双信号拒绝路径的真实运行证据 |
| 6 | SC4 / A4K-04：三后端验证矩阵（Vulkan `gpu-next` / D3D11 `gpu` / OpenGL `gpu`，CI 含 `lavapipe`/`llvmpipe` + `software` 义务腿）全部 12 链编译+渲染冒烟阶段内实跑收口，零部分链 + `gpu-shader-cache-dir` 落盘 | ✓ VERIFIED | **已实跑收口（首轮缺口已关闭）。** 本机 RTX 4060 三腿（vulkan/gpu-next 12/12、d3d11/gpu 12/12、software 12/12 拒绝）先前轮已实跑通过。托管 CI 缺口经用户指示以 `3d127e5` 修复（integration-test 与 macos 构建解耦：`needs: [linux, windows, hwdec-samples]`，macos shard 暂时移除并留恢复注释）后，`workflow_dispatch` run `46828916093`（headSha=`3d127e5c0f3f79e0768b93bf638f9132fc6c9ec0` = 当前 HEAD，attempt 2）**completed/success，12/12 jobs 全绿**。验证者经 `gh api` 独立拉取 integration-test (ubuntu-24.04) job `143298399795` 原始日志核验三条 Linux A4K 腿真实执行：① `A4K-MATRIX-SUMMARY {"leg":"vulkan/gpu-next","reason":"vulkan (gpu-next) on llvmpipe (LLVM 20.1.2, 256 bits)","chainsPassed":12,"uniqueShaders":14,"totalVoPassesObserved":334,"gpuShaderCacheDir":"/home/runner/.cache/mpv_kit/shader-cache","gpuShaderCacheFiles":288}`；② `A4K-MATRIX-SUMMARY {"leg":"opengl/gpu","reason":"opengl (gpu) on llvmpipe (LLVM 20.1.2, 256 bits)","chainsPassed":12,"uniqueShaders":14,"gpuShaderCacheFiles":408}`（三后端矩阵中唯一覆盖 OpenGL `gpu`/`llvmpipe` 的腿）；③ `A4K-MATRIX {"leg":"software",...,"softwareGateOk":true,"checkedChains":12,"readBackOk":true,"message":"software renderer does not support GLSL shaders"}`，reason 字符串显示其余三腿均经 `MPV_KIT_VIDEO_API=software` 显式排除（无静默降级）；12 链 × fast/hq 全部 `readBackOk=true` 且 chainLen 逐项吻合模式表（a=6, b=6, c=5, aa=7, bb=7, ca=6）。Windows integration 腿 job `143298474636` 同 run 实跑：`BACKEND-MATRIX-SUMMARY platform=windows cells=3 ok=3`（d3d11 render ok / software render ok / vulkan typed unavailable ok）、HWDEC-RUN 全样本 `playedToEnd=true frameDrops=0 renderErrors=0 deviceLost=0`、`REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=d3d11 exit=1`（GPU-less runner 上按设计硬失败）。`.planning/WINDOWS.md` Ledger #5 已标记 `fixed`。注：macos-15-intel attempt-1 单个 Phase 25 时序敏感测试 flake（rerun 后通过）记录为轻微观察项，非本阶段缺口（见 Known Carried-Forward Observations） |
| 7 | SC4 / A4K-04：RTX 4060 真实编码 4K 10-bit HEVC（`hevc-10bit-2160p.mp4` + `loop-file=inf`，零 lavfi 硬解断言）零拷贝 hwdec（`d3d11va` + `vulkan`）+ Mode A Fast 60 s 集成测试，显式 env 三元组 + reason 前缀门 + `MPV_KIT_REQUIRE_HWDEC` 硬门 + 帧预算参考（16ms）+ 丢帧预算（<=2）+ 显式空 `gpu-shader-cache-dir` 冷/热 hitch 实测入档 | ✓ VERIFIED | 审阅 `example/integration_test/anime4k_hwdec_test.dart`（:213-568：env 校验、reason 前缀门、`hevc-10bit-2160p.mp4` 16 MiB 实盘存在且于 `example/pubspec.yaml:79` 声明、首帧/60 s 末双次 `classifyHwdec`、`HWDEC-REQUIRE` 优先打印、单调跨循环丢帧累计、显式空 cache 目录冷/热 hitch）；双腿实测与反腿 `vaapi` 硬失败记录归档于 `packages/mpv_kit_video/CHANGELOG.md:47-62`（d3d11va 0 drops 1485ms/127ms；vulkan 0 drops 384ms/60ms；路径已脱敏 IN-06）。再验证：源码零变更；同 run 的 Windows integration 腿 HWDEC-RUN 全样本 `playedToEnd=true, frameDrops=0, renderErrors=0, deviceLost=0` 为真实 GPU-less 环境补充证据（真机零拷贝证据仍以 RTX 4060 本机实测为准） |
| 8 | SC5 / A4K-05：`example` Anime4K 面板支持全部 7 模式（A/B/C/A+A/B+B/C+A/Off）+ Fast/HQ 切换（默认 Fast）+ 显式 Auto 开关（D-01）+ 真实 facade 状态行（含 `custom (N)` 与软件后端红色 `0xFFFF6666` `unsupported`）；`main.dart` 在检查点解决 WIP 后仅 <=3 处最小挂载且不耦合 `debugOpen`；`hud.dart` 仅新增 `render['a4k']` key（D-04 未折入 HUD todo）；零 `debug_` 依赖 | ✓ VERIFIED | 审阅 `example/lib/anime4k_panel.dart`（含 `a46aa66` WR-05/IN-01 全部修复：独立 `_actionError` 红行、`_rebindGen` 清理、`stop(rollback: false)` 无闪烁交接、`_inFlightActions` 轮询保护）、`main.dart`（Task 1 Option A 提交 `169999b` 固化 LF 并恢复 `sdk: ^3.10.0`，`169999b..HEAD` 仅 `+9/-0 <= 30`，独立于 `debugOpen`、F8 快捷键）、`hud.dart`（`+14/-0` 仅 `render['a4k']`）；`grep -rn "debug_" example/lib/anime4k_panel.dart example/test/anime4k_panel_test.dart` = 0；独立运行 `flutter analyze lib test` 0 issues + `anime4k_panel_test.dart` & `hud_test.dart` 17/17 PASS |
| 9 | SC5 / 跨计划约束：公共 API 只增不破（`api_freeze_test` 既有签名零变更 + barrel 导出新类型 + `MpvVideoBackend` 枚举不变 + CHANGELOG 齐全）；受保护面零触碰；`26-REVIEW-DISPOSITION.md` 9/9 审查项全部清零 | ✓ VERIFIED | `git diff 639bfa4..HEAD -- packages/mpv_kit/test/api_freeze_test.dart` 实测仅纯追加 `clearAnime4kChain`/`setAnime4kChain`（+2/-0），反射测试 PASS；`mpv_kit.dart:25` 与 `mpv_kit_video.dart:12-13` barrel 导出齐全（`backend_api.dart` 未导）；`video_controller_test.dart` 冻结枚举通过；`git diff 639bfa4..HEAD -- packages/mpv_kit_video/src native/tests native/patches native/mpv` 实测完全为空（**再验证复测于当前 HEAD `3d127e5` 仍为空——受保护面零触碰**）；`c2e8a91`/`97aa58f`/`a46aa66` 对应全部 2B+7W+4I 修复均经代码核实与回归测试全绿 |

**Score:** 9/9 truths verified (0 present, behavior-unverified)

### Decision Coverage

由 `gsd-tools query check.decision-coverage-verify` 独立执行（`26-CONTEXT.md`；再验证轮重跑复核）：

- **Honored:** 4/4（D-01 自动档默认关、D-02 手动默认 Fast、D-03 14 文件覆盖集计划期定案并核实 `Restore_CNN_Soft_S.glsl`、D-04 HUD 增强 todo 不折入）
- **Not honored:** 0
- **Gate message:** `All trackable CONTEXT.md decisions are honored by shipped artifacts.`

### Deferred Items

按 Step 9b 核查 Phase 27–30 路线图（`roadmap.analyze`）：
- Phase 27（RESZ 调查，产品代码 diff=0）、Phase 28（LEGAL 与发布，要求全部门禁先绿）、Phase 29（BUGCLN）、Phase 30（CTX7SEC）均**未**认领 A4K-04 的 Linux CI 三腿矩阵执行。
- 首轮 Truth #6 的托管 CI 未执行项**未**归入 `deferred`、保持为真实 gap；**本轮该 gap 已通过实跑关闭，无遗留 defer 需求**。唯一跨阶段遗留（Phase 25 `playlist_test.dart:601` 时序敏感 flake 的测试加固）属 Phase 29（BUGCLN）清理范畴候选，见 Known Carried-Forward Observations。

### Required Artifacts

机械说明：`gsd-tools query verify.artifacts` 对 5 份 PLAN 返回 `total: 0`（PLAN frontmatter 中 `artifacts` 为字符串列表而非 `{path, provides}` 对象），`verify.key-links` 因 Dart 使用 `package:` URI 报未命中。验证者已对全部核心产物执行人工 3 级（存在/实质/接线）与 4 级（数据流）核查：

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `packages/mpv_kit_video/assets/anime4k/`（14 `.glsl` + `LICENSE` + `MANIFEST.txt`） | 14 个上游 v4.0.1 着色器 + MIT LICENSE + SHA-256 清单 | ✓ VERIFIED | 存在、逐字节校验 15/15 OK（`sha256sum -c`，再验证轮复测）、含 `Restore_CNN_Soft_S.glsl`；wired 至 `pubspec.yaml:32-33` |
| `packages/mpv_kit_video/pubspec.yaml` & `third_party/README.md` | `assets/anime4k/` 声明、`crypto: ^3.0.8`、anime4k provenance 行 | ✓ VERIFIED | 实读核实；`flutter test` 与 `flutter analyze` 全绿 |
| `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart` | `Anime4kShaderStore` + `Anime4kAssetException`（绝对正斜杠、先验 SHA 后 rename、并发隔离清理） | ✓ VERIFIED | 375 行实质实现，barrel 导出，由 `anime4k.dart` 与 `anime4k_smoke_test.dart` 消费；17/17 单测通过；CI 实跑 cache 落盘 288/408 文件佐证 |
| `packages/mpv_kit/lib/src/player/anime4k.dart` | `Anime4kMode` / `Anime4kVariant` / `Anime4kChain` 12 链表 / `Anime4kGate` | ✓ VERIFIED | 268 行纯 Dart 实质实现，barrel 导出，由 `anime4k.dart` (video) 与 `anime4k_matrix_test.dart` 消费；8/8 单测通过；CI 12 链 chainLen 逐项吻合 |
| `packages/mpv_kit/lib/src/player/player.dart` | `setAnime4kChain` / `clearAnime4kChain`（node-array） | ✓ VERIFIED | :1255-1273 实读确认；`api_freeze_test` + 4/4 真 libmpv read-back 通过；0 `AutoTier` 引用 |
| `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart` | `Anime4k` 门控 facade + `Anime4kAutoPolicy` + `Anime4kAutoTier` + `Anime4kStatus` | ✓ VERIFIED | 817 行实质实现（含 CR-01/CR-02/WR-03/WR-04/WR-07/IN-02 修复），barrel 导出，由面板与矩阵测试消费；31/31 单测通过；CI software 腿 typed 拒绝实跑佐证 |
| `packages/mpv_kit/test/api_freeze_test.dart` | `_baseline[Player]` 纯追加 2 成员 | ✓ VERIFIED | `git diff` 实测 +2/-0（再验证轮于 `3d127e5` 复测不变），反射测试通过 |
| `packages/mpv_kit/CHANGELOG.md` & `packages/mpv_kit_video/{CHANGELOG.md,README.md}` | `## 0.1.8` 条目、README Anime4K 节、路径脱敏、零禁用拼写 | ✓ VERIFIED | 全文审阅核实，负面 grep 门 0 匹配 |
| `example/integration_test/anime4k_smoke_test.dart` | Windows Vulkan `gpu-next` 单后端 tracer 冒烟 | ✓ VERIFIED | 368 行实质实现（含 1 条已登记的 `unnecessary_import` info，见 Anti-Patterns） |
| `example/integration_test/anime4k_matrix_test.dart` | env 定腿 12 链三后端矩阵 + software 门控 + cache 断言 | ✓ VERIFIED | 719 行实质实现，本地 RTX 3 腿已实跑；**Linux CI 3 腿已于 run `46828916093` 实跑全绿**（job 143298399795 原始日志逐标记核验） |
| `example/integration_test/anime4k_hwdec_test.dart` | RTX 4060 4K HEVC 零拷贝 + Mode A Fast 60 s + 冷/热 hitch | ✓ VERIFIED | 585 行实质实现，消费 16 MiB `hevc-10bit-2160p.mp4`，双腿 + 反腿已实跑 |
| `.github/workflows/native-verify.yml` | 三条 Linux A4K 步骤（lavapipe / llvmpipe / software）+ 超时 | ✓ VERIFIED | :232 `timeout-minutes: 90`、:477/:491/:506 三条 A4K Linux 步骤（30m/30m/15m）静态校验通过（`3d127e5` 后复验 YAML `yml-ok` + `check_matrix.py` 全绿 + 零债务标记）；**:238 `needs: [linux, windows, hwdec-samples]` 解耦 macos 构建（GAP-H2 修复，macos shard 暂时移除并在 :253 留恢复注释），run `46828916093` 中三腿实跑全绿** |
| `example/lib/anime4k_panel.dart` & `example/test/anime4k_panel_test.dart` | 数据/widget 分离面板 + 9 项 fabricated widget 测试 | ✓ VERIFIED | 596 行面板 + 361 行测试（含 WR-05/IN-01 修复），零 `debug_` 依赖，9/9 PASS |
| `example/lib/main.dart` & `example/lib/hud.dart` | main.dart 3 处挂载（+9/-0，F8）+ hud.dart `render['a4k']`（+14/-0） | ✓ VERIFIED | 实读与 `git diff` 核实，独立于 `debugOpen`，`hud_test.dart` 8/8 无回归 |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `packages/mpv_kit_video/pubspec.yaml` | `shader_store.dart` | `assets/anime4k/` → `packages/mpv_kit_video/assets/anime4k/<file>` | ✓ WIRED | `pubspec.yaml:32-33` 与 `shader_store.dart:61,165,230` 匹配，由 `anime4k_store_test` + `anime4k_smoke_test` 证实 |
| `assets/anime4k/MANIFEST.txt` | `<cacheDir>/mpv_kit/anime4k/v4.0.1/<file>` | `ensureAll` 先验 mem+disk SHA-256 再 rename | ✓ WIRED | `shader_store.dart:187-282`，17/17 单测覆盖；CI 落盘 cache 目录非空（288/408 文件）佐证 |
| `mpv_kit_video/lib/src/anime4k/anime4k.dart` | `mpv_kit/lib/src/player/anime4k.dart` | `Anime4kGate.resolve` + `Anime4kChain.forMode` | ✓ WIRED | `anime4k.dart:200,284,299,769` 直接组合无重复逻辑 |
| `mpv_kit_video/lib/src/anime4k/anime4k.dart` | `player.dart` & `mpv.dart` | `setAnime4kChain`/`clearAnime4kChain` → `mpv.setProperty('glsl-shaders', List<String>)` + `tryGetProperty('glsl-shaders')` | ✓ WIRED | `anime4k.dart:157-159,286-293` → `player.dart:1266-1272` |
| `Anime4kAutoTier` | `Player.videoParams` | 订阅 `player.videoParams.stream` + `value` | ✓ WIRED | `anime4k.dart:467-468,591-596` |
| `example/lib/anime4k_panel.dart` | `packages/mpv_kit_video/lib/mpv_kit_video.dart` | `Anime4k` enable/disable/status + `Anime4kAutoTier` start/stop(rollback) | ✓ WIRED | `anime4k_panel.dart:13,95-105,307-311,364-366,397-399,436-438` |
| `example/lib/main.dart` | `example/lib/anime4k_panel.dart` | `import` + `Stack` 直子 `Anime4kPanel.live` + `F8` `SingleActivator` | ✓ WIRED | `main.dart:17,74,202-203,247-251`（独立于 `debugOpen`） |
| `example/lib/hud.dart` | `Anime4k.status()` | `HudSnapshot.capture` 的 `render['a4k']` key | ✓ WIRED | `hud.dart:116-129` |
| `anime4k_matrix_test.dart` | `.github/workflows/native-verify.yml` | `MPV_KIT_VIDEO_API` / `MPV_KIT_VIDEO_RENDERER` / `MPV_KIT_EXPECT_REASON_PREFIX` | ✓ WIRED (EXECUTED) | 环境变量契约逐项对齐（:477-510），且**已在 run `46828916093` ubuntu 腿实跑闭环**：日志 `A4K-MATRIX`/`A4K-MATRIX-SUMMARY` 标记三腿全绿、software 腿 typed 排除字符串与 env 契约一致 |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `example/lib/anime4k_panel.dart` | `_liveModel` / `model.statusLine` | `Anime4kPanelModel.capture` → `facade.status()` → `player.mpv.tryGetProperty('glsl-shaders')` + `Anime4kGate.resolve(controller.reason, controller.backend.name)` | 是（真实 live read-back，非发送意图；无静态假值） | ✓ FLOWING |
| `example/lib/hud.dart` | `render['a4k']` | `Anime4k(player, controller).status()` → live `glsl-shaders` read-back | 是（实时反映 `off` / `<mode>/<variant>` / `custom(N)` / `unsupported`） | ✓ FLOWING |
| `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart` | `Anime4kAutoTier` 选档流 | `player.videoParams.stream` → `Anime4kAutoPolicy.select` → `_store.ensureAll` → `_applyChain` → `_readChain` 校验 | 是（全链实时读写与同步回读验证） | ✓ FLOWING |

### Behavioral Spot-Checks

以下全部命令均由验证者本人现场独立执行并采集结果（不采信 SUMMARY 转述；首轮结果保留，再验证轮新增行置底）：

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| 14 `.glsl` + `LICENSE` 逐字节 SHA-256 校验 | `cd packages/mpv_kit_video/assets/anime4k && sha256sum -c MANIFEST.txt` | 15/15 `: OK`（含 `Anime4K_Restore_CNN_Soft_S.glsl`；再验证轮复测 15/15） | ✓ PASS |
| `mpv_kit_video` 静态分析与全量单测（store / gate / auto-tier / controller / backend） | `cd packages/mpv_kit_video && flutter analyze && flutter test` | `No issues found!`; `84/84 All tests passed!` | ✓ PASS |
| `mpv_kit` 静态分析、12 链表、门控与 API 反射冻结 | `cd packages/mpv_kit && dart analyze && dart test test/anime4k_chain_test.dart test/api_freeze_test.dart` | `No issues found!`; `9/9 All tests passed!` | ✓ PASS |
| `mpv_kit` 真实 libmpv headless read-back（写入/原子替换/清空/dispose StateError） | `cd packages/mpv_kit && dart test test/anime4k_api_test.dart` | `4/4 All tests passed!`（0 skipped，真实运行） | ✓ PASS |
| `example` 分析（lib+test）与面板/HUD widget 测试 | `cd example && flutter analyze lib test && flutter test test/anime4k_panel_test.dart test/hud_test.dart` | `No issues found!`; `17/17 All tests passed!` | ✓ PASS |
| 负面门禁（`append-play` / `glsl-shaders-append` / `glsl-shaders-clear` / `glsl-shader-bind` / `setPropertyString.*glsl-shaders` / `glslShaders` / `join(` / `autoTier` in player / `debug_` in panel / Dart URLs） | 逐项 `grep -rn` | 全部 0 匹配 | ✓ PASS |
| 受保护面零触碰（`639bfa4..HEAD`） | `git diff --stat 639bfa4..HEAD -- packages/mpv_kit_video/src native/tests native/patches native/mpv` | 输出完全为空（再验证轮于 `3d127e5` 复测仍为空） | ✓ PASS |
| CI 矩阵脚本与 YAML 语法审计 | `python3 -I -c "import yaml; yaml.safe_load(...)" && python3 tools/check_matrix.py` | `yml-ok`; `CHECK-MATRIX: all targets present, no unauthorized continue-on-error`（再验证轮于 `3d127e5` 复测全绿） | ✓ PASS |
| 托管 CI run `46702119232` 作业实态直查（历史轮） | `gh run view 46702119232 --repo TATboy210/mpv_kit --json ...` | `headSha=352606d...`, `conclusion=failure`, 9/11 success, `macos (macos-15)` `cancelled` (steps=0), `integration-test` `skipped` (steps=0) | ✗ FAIL (infra GAP-H2) — 已由 `3d127e5` 修复并经下述 run 闭合 |
| **[再验证]** 托管 CI run `46828916093` run 实态直查 | `gh run view 46828916093 --repo TATboy210/mpv_kit --json status,conclusion,headSha,attempt,event,jobs` | `completed` / `success` / `headSha=3d127e5c0f3f79e...`（=当前 HEAD）/ `attempt=2` / `workflow_dispatch`；12/12 jobs 全部 `success`（含 `integration-test (ubuntu-24.04)` id 143298399795 与 `integration-test (windows-2025)` id 143298474636） | ✓ PASS |
| **[再验证]** Linux A4K 三腿真实执行（原始作业日志） | `gh api repos/TATboy210/mpv_kit/actions/jobs/143298399795/logs` + grep `A4K-MATRIX` | `vulkan/gpu-next`（lavapipe/llvmpipe LLVM 20.1.2）SUMMARY chainsPassed=12 uniqueShaders=14 voPasses=334 cacheFiles=288；`opengl/gpu`（llvmpipe）SUMMARY chainsPassed=12 uniqueShaders=14 cacheFiles=408；`software` `softwareGateOk=true checkedChains=12 readBackOk=true` + typed `"software renderer does not support GLSL shaders"`，reason 显示其余三腿经 `MPV_KIT_VIDEO_API=software` 显式排除；12 链 × fast/hq 全 `readBackOk=true`、chainLen a=6/b=6/c=5/aa=7/bb=7/ca=6 | ✓ PASS |
| **[再验证]** Windows integration 腿真实执行（原始作业日志） | `gh api repos/TATboy210/mpv_kit/actions/jobs/143298474636/logs` + grep | `BACKEND-MATRIX-SUMMARY platform=windows cells=3 ok=3`（d3d11 render ok / software render ok / vulkan typed unavailable ok）；HWDEC-RUN 全样本（h264-8bit/hevc-8bit/hevc-10bit × d3d11/software × 两种 hwdec 请求）`playedToEnd=true frameDrops=0 renderErrors=0 deviceLost=0`；`REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=d3d11 exit=1`（GPU-less runner 按设计硬失败） | ✓ PASS |
| **[再验证]** macos-15-intel attempt-1 flake 取证 | `gh api .../runs/46828916093/attempts/1/jobs` + job 143280840181 logs | attempt-1 `macos (macos-15-intel)` job `failure`：`playlist_test.dart` PLIST-03 "coalesced property events: removal resolves the live snapshot" 单测失败（`227 tests passed, 1 failed, 2 skipped`）；attempt-2 rerun 后该 job `success`（228 passed / 2 skipped，Phase 25 测试文件未变更） | ℹ️ INFO（flake 观察项，非缺口） |

### Probe Execution

无阶段声明的 `scripts/*/tests/probe-*.sh` 脚本；本阶段采用上述单元测试、真 libmpv headless 测试、RTX 4060 集成测试与 GitHub API 实态查询（含再验证轮的原始作业日志取证）作为验证载体。SKIPPED (no probe files declared)。

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|------------|--------|---------|----------|-----------------|---------|
| `packages/mpv_kit_video/test/anime4k_store_test.dart` | A4K-01 | 17 | 0 | No | Behavioral + Value（真实磁盘 MANIFEST、SHA-256、并发暂存不误删、路径拒绝） | PASS |
| `packages/mpv_kit/test/anime4k_chain_test.dart` | A4K-02 | 8 | 0 | No | Value（12 链逐文件、14 文件精确并集、无重复、门控四路） | PASS |
| `packages/mpv_kit/test/anime4k_api_test.dart` | A4K-02 | 4 | 0（条件守卫 `_libmpvMissing`；本机全跑） | No | Behavioral（真实 libmpv 写入/替换/清空/dispose StateError） | PASS |
| `packages/mpv_kit/test/api_freeze_test.dart` | A4K-02/A4K-05 | 1 | 0 | No | Value（`dart:mirrors` 反射全量比对基线+seams） | PASS |
| `packages/mpv_kit_video/test/anime4k_gate_test.dart` | A4K-02/A4K-03 | 16 | 0 | No | Behavioral（双信号拒写、read-back 校验、WR-03 并发 `_opSeq`） | PASS |
| `packages/mpv_kit_video/test/anime4k_auto_tier_test.dart` | A4K-03 | 15 | 0 | No | Behavioral + Value（21 行策略表、D-01 零写、CR-01/CR-02 覆盖与竞态、WR-04 回滚、benign swallow） | PASS |
| `example/test/anime4k_panel_test.dart` | A4K-05 | 9 | 0 | No | Behavioral + Value（7 模式按钮、软件红色 `0xFFFF6666`、默认 Fast、Auto 回调、WR-05/IN-01） | PASS |
| `example/test/hud_test.dart` | A4K-05 | 8 | 0 | No | Value（既有 5 组无回归） | PASS |
| `example/integration_test/anime4k_{smoke,matrix,hwdec}_test.dart` | A4K-01/A4K-04 | 3 suites | 0（首轮 GAP-H2 未跑的 Linux CI 腿已于 run `46828916093` 实跑收口） | No | Behavioral（真 GPU 12 链 + 60 s 4K HEVC 零拷贝 + CI llvmpipe/lavapipe 矩阵） | PASS |

- **Disabled tests on requirements:** 0（`anime4k_api_test.dart:76` 为既有环境缺失守卫，本机实际 4/4 执行通过）
- **Circular patterns detected:** 0
- **Insufficient assertions:** 0
- **Known flake:** `packages/mpv_kit/test/playlist_test.dart:601`（Phase 25 时序敏感并发测试，Phase 26 未触碰该文件）在 macos-15-intel 最慢 runner 上 attempt-1 出现 1 例竞态窗口失败，同 run rerun `--failed` 后通过（228 passed / 2 skipped），且 macos-15-ARM/windows/ubuntu 同 run 全绿 —— 记录为轻微观察项（见 Known Carried-Forward Observations），不构成需求测试缺口。

### Requirements Coverage

核对 `REQUIREMENTS.md` Traceability 表中映射到 Phase 26 的全部需求 ID 与各 PLAN frontmatter `requirements` 字段：

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| A4K-01 | `26-01-PLAN.md` | Anime4K v4.0.1 shader 资产随包分发（copy-to-cache + per-file sha256 + LICENSE） | ✓ SATISFIED | 14 `.glsl` + `LICENSE` + `MANIFEST.txt` 15/15 OK；`Anime4kShaderStore` 17/17 单测通过；Dart 零 URL；RTX tracer 冒烟通过 |
| A4K-02 | `26-02-PLAN.md` | 用户开关 + 模式 API（A/B/C + 二级 × HQ/Fast，整链原子替换，软件后端 typed unsupported） | ✓ SATISFIED | `anime4k.dart`（12 链表 + `Anime4kGate`）+ `Player` node-array setter + `Anime4k` 门控 facade；`anime4k_chain_test` 8/8 + 真 libmpv `anime4k_api_test` 4/4 + `anime4k_gate_test` 16/16；负面门全 0 |
| A4K-03 | `26-03-PLAN.md` | 自动档位（按源分辨率/GPU 选强度档、默认关、可独立回滚、覆盖停用） | ✓ SATISFIED | `Anime4kAutoPolicy` + `Anime4kAutoTier`（默认关 D-01、`fast`/`hq` 定案、独立回滚、CR-01/CR-02/WR-04 已修复），15/15 单测通过，`Player` 零改动 |
| A4K-04 | `26-04-PLAN.md` | 三后端验证矩阵（Vulkan gpu-next / D3D11 gpu / GL gpu，CI 含 llvmpipe/lavapipe）+ RTX 4060 hwdec 零拷贝与冷/热 hitch | ✓ SATISFIED | **首轮 BLOCKED 项已闭合：** 本机 RTX 4060 三矩阵腿（vulkan 12/12、d3d11 12/12、software 12/12）+ 双 4K HEVC 零拷贝腿（0 drops、冷热 hitch 入档）通过；`3d127e5` 解耦后 run `46828916093`（headSha 3d127e5）12/12 jobs 全绿，Linux CI 三腿（`lavapipe vulkan gpu-next` 12 链 cache=288、`llvmpipe opengl gpu` 12 链 cache=408、`software` 门控 typed ok）于 job 143298399795 实跑收口（原始日志逐标记核验），Windows integration 腿（BACKEND-MATRIX 3/3 + HWDEC-RUN 全绿 + REQUIRE-HWDEC-NEGATIVE 按设计 exit=1）于 job 143298474636 实跑收口 |
| A4K-05 | `26-05-PLAN.md` | example 面板 UI（模式切换/状态显示/软件后端 unsupported 展示）+ 公共 API 只增不破 | ✓ SATISFIED | `example/lib/anime4k_panel.dart` + `main.dart` (+9/-0, F8) + `hud.dart` (`render['a4k']`)；17/17 widget 测试与 `api_freeze_test` 全绿 |

- **Orphaned requirements:** 0（`REQUIREMENTS.md` 映射到 Phase 26 的 5 项 ID `A4K-01..05` 全部由 26-01..26-05 认领并逐一核验，无遗漏无孤儿）。

### Anti-Patterns Found

对全部 Phase 26 新增/修改源码与测试文件扫描债务标记（`TBD`/`FIXME`/`XXX`/`TODO`/`HACK`/`PLACEHOLDER`）、空实现与分析告警；再验证轮对 gap-closure 提交 `3d127e5` 唯一改动的 `.github/workflows/native-verify.yml` 复扫（0 债务标记，GAP-H2 注释为恢复指引而非未完成工作）：

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `example/integration_test/anime4k_smoke_test.dart` | 22 | `unnecessary_import`（`package:mpv_kit_video/src/anime4k/shader_store.dart` 在 26-03 barrel 导出后冗余；已登记 `deferred-items.md`） | Info | 仅 `example` 全量 `flutter analyze` 报 1 条 info，不影响 `example/lib` 与 `example/test`（0 issues）及编译运行 |
| `packages/mpv_kit/README.md`（预存跨阶段项） | — | `dart run tools/check_consistency.dart` 报既有 `mpv-version-readme-foreign`（README header 提及 `"0.1.5"`）；本阶段相关的 `sdk-constraints` 与 `readme-dart-floor` 均为 `ok` | Info | 非 Phase 26 引入，保留记录（属 Phase 28 LEGAL-02/README 清理范围） |

- **Blocker debt markers (`TBD`/`FIXME`/`XXX`):** 0
- **Stub / hollow implementations:** 0

### Human Verification Required

**首轮 #1 项（GAP-H2 处置决定）已由用户指示的行动闭环，本节其余项降级为非门禁观察项**（理由：example 面板逻辑面已由 9/9 + 8/8 fabricated widget 测试与 17/17 analyze 全绿覆盖，且 Phase 23/25 的 example UI 先例均未设门禁 UAT；RTX 复测为可选风险决策且本轮已获当前 HEAD 的 CI 实跑补充证据——详见各条目说明与 Known Carried-Forward Observations）。

### 1. GAP-H2 复现与三条 Linux A4K CI 腿（含 OpenGL/llvmpipe）处置决定 — ✅ RESOLVED（已闭环）

**Test:** 在 GitHub Actions `macos-15` runner 池恢复后，于当前 HEAD 触发 `native-verify.yml` `workflow_dispatch`（或先将 Linux `integration-test` 作业与 `macos` 构建作业解耦），确认三条 Linux A4K 步骤实际执行且全部 `success`；或由用户以显式 `overrides:` 接受该待 infra 缺口。
**Resolution:** 用户选择解耦路径：commit `3d127e5` 将 `integration-test` 的 `needs` 改为 `[linux, windows, hwdec-samples]`（macos shard 暂时移除并在 workflow 内留恢复注释），随后 `workflow_dispatch` run `46828916093`（headSha `3d127e5` = 当前 HEAD）completed/success、12/12 jobs 全绿，三条 Linux A4K 腿在 integration-test (ubuntu-24.04) job `143298399795` 中实跑通过（验证者经 `gh api` 独立拉取原始日志核验，见 Behavioral Spot-Checks）。`.planning/WINDOWS.md` Ledger #5 已标记 `fixed`（resolved_at 2026-12-02T08:05:00Z）。无需 override。
**Why human:** hosted-infra 恢复时间不可程序化预测；解耦 vs 等待 vs 接受是范围/风险决定（由用户作出）。

### 2. A4K-05 example 面板实时交互与软件后端视觉 UAT（保留为非门禁观察项）

**Test:** 本机 Windows 启动 `example` 应用打开一段 720p/1080p 视频，按 `F8` 打开 Anime4K 面板：依次切换 `A` / `B` / `C` / `A+A` / `B+B` / `C+A` / `Off` 与 `Fast` / `HQ`，再开启/关闭 `Auto` 开关；随后以 `MPV_KIT_VIDEO_API=software` 重新启动并按 `F8` 查看面板及 `F9` HUD 的 `render.a4k` 行。
**Expected:** 播放期间切换模式/变体即时生效且不重启播放、画面无异常撕裂、面板文字无裁切/溢出、状态行与 HUD `render.a4k` 一致反映真实 mpv 状态；软件后端下状态行以红色（`#FF6666`）显示 `unsupported: software renderer does not support GLSL shaders` 且 `glsl-shaders` 未被写入。
**Why human:** 视觉布局、实时着色器画面切换观感、按键交互流畅度无法仅凭 fabricated widget 测试验证。软件后端 typed 拒绝路径已由 CI software 腿（`softwareGateOk=true` + 同款 typed 消息）实跑佐证；面板逻辑面由 9/9 + 8/8 widget 测试覆盖。

### 3. Review 修复提交后的 RTX 4060 集成复测确认（可选风险决策，保留为非门禁观察项）

**Test:** 评估是否在 `c2e8a91`/`97aa58f`/`a46aa66` 之后追加运行一次本机 RTX 4060 `example/integration_test/anime4k_matrix_test.dart`（Vulkan + D3D11 + software）。
**Expected:** 若追加运行则刷新 HEAD 上的真机集成日志；若不追加则明示接受现有回归覆盖。
**Why human:** 原有 RTX 4060 集成证据产出于 review 修复之前；是否再投入一次真机验证属于发布前风险权衡。本轮已新增当前 HEAD（`3d127e5`，包含全部 review 修复）的托管 CI 实跑证据：三条 Linux A4K 腿全绿（完整行使 facade/store/chain 栈）+ Windows BACKEND-MATRIX/HWDEC-RUN 全绿，真机 RTX 特有部分（d3d11va/vulkan 零拷贝 hwdec）仍以首轮本机实测为准。

### Known Carried-Forward Observations

- **GAP-H2（Phase 24 延续 → Phase 26 复现 → 本轮已修复关闭）：** Phase 24 中 `native-verify.yml` 的 macOS `integration-test`（MoltenVK-IOSurface）因 `macos-15` 基础设施取消未跑（用户已在 Phase 24 接受补偿处置；`WINDOWS.md` Ledger #4 仍为 `open`，属 Phase 24 范畴，非本轮处理对象）；Phase 26 run `46702119232` 中同一基础设施故障复现于 `macos (macos-15)` 构建阶段，级联跳过 `integration-test` 整组。**修复：** `3d127e5` 按「Linux/Windows integration shard 独立于 macos 构建」解耦（macos shard 暂时移除，workflow 内注释注明 runner-pool 恢复后恢复 `needs` + macos shard），run `46828916093` 实跑收口，Ledger #5 标记 `fixed`。Ledger #4 的 macOS cell 与 #5 同根因，若后续恢复 macos shard 时可一并收口。
- **macos-15-intel 单测 flake（轻微观察项，非缺口）：** run `46828916093` attempt-1 中 `macos (macos-15-intel)` job 因 Phase 25 时序敏感并发测试 `packages/mpv_kit/test/playlist_test.dart:601`（PLIST-03 "coalesced property events: removal resolves the live snapshot"，真实 libmpv 竞态窗口）失败一次（227 passed / 1 failed / 2 skipped）。机制：`removeById` 设计上在竞态时返回 benign false 而非误删（`player.dart:1095-1103` "Stop immediately — never loop"）；该测试前提假设 mpv 命令队列严格 FIFO，在最慢 runner（macos-15-intel）上交错窗口变宽。同代码 `gh run rerun --failed` 后通过（228 passed / 2 skipped，该测试转绿），且 macos-15-ARM / windows / ubuntu 同 run 全绿、Phase 25 期间两套本地环境亦全绿。**定性：时序敏感测试 flake，非平台缺陷、非受保护面回归；Phase 26 未为此改动任何代码。** 候选加固（测试重试/放宽时序前提）建议纳入 Phase 29（BUGCLN）清理范围，不构成本阶段 blocker。
- **W12（Phase 24 soak-vulkan VRAM 观察）：** Phase 26 未执行 100 轮 resize/dispose VRAM soak（不在 A4K-04 范围内）；RTX 4060 60 s 4K HEVC 零拷贝 + Mode A Fast 稳态窗口双腿均为 `frameDrops=0`、`renderErrors=0`、`deviceLost=0`，本轮 CI Windows 腿 HWDEC-RUN 全样本亦 `frameDrops=0, renderErrors=0, deviceLost=0`，未在任何环境观测到 W12 类异常。

### Gaps Summary

**无遗留缺口 —— 唯一首轮缺口已实跑关闭，Phase 26 判定 `passed`（9/9 must-haves verified）。**

首轮唯一实质缺口（Truth #6 / SC4 / A4K-04：托管 CI 三条 Linux A4K 腿 wired-but-unrun）已按用户指示关闭：commit `3d127e5` 将 `native-verify.yml` 的 `integration-test` 作业与 `macos` 构建作业解耦（消除 GAP-H2 级联路径，macos shard 暂时移除并留恢复注释），随后 `workflow_dispatch` run `46828916093`（headSha `3d127e5c0f3f79e0768b93bf638f9132fc6c9ec0` = 当前 HEAD，attempt 2）**completed/success、12/12 jobs 全绿**。验证者未采信转述，而是经 `gh api` 独立拉取原始作业日志逐标记核验：三条 Linux A4K 腿（`lavapipe vulkan gpu-next` 12 链 + 14 unique shaders + voPasses 334 + cache 288 文件；`llvmpipe opengl gpu` 12 链 + cache 408 文件——三后端矩阵中唯一覆盖 OpenGL `gpu` 渲染器的腿；`software` typed 拒绝门 `softwareGateOk=true` 且其余三腿经 env 显式排除、无静默降级）真实执行并全绿，12 链 × fast/hq 全部 `readBackOk=true` 且 chainLen 与模式表逐项吻合；Windows integration 腿（BACKEND-MATRIX 3/3、HWDEC-RUN 全样本零丢帧零渲染错误零 deviceLost、REQUIRE-HWDEC-NEGATIVE 在 GPU-less runner 上按设计 exit=1）同 run 实跑收口。`.planning/WINDOWS.md` Ledger #5 已标记 `fixed`。

快速回归确认无回归：首轮 verified 时间戳后唯一实现文件变更即 `3d127e5`（workflow 解耦），其余 8 条已通过 truths 的支撑源码零变更；受保护面（v3.0 unified RenderBackend lifecycle + platform-native graphics backends，HARD-protected）`git diff 639bfa4..HEAD` 复测仍完全为空；`api_freeze` 仍纯追加 `+2/-0`；资产 15/15 SHA-256 复测 OK；workflow YAML + `check_matrix.py` 于 `3d127e5` 复测全绿且零债务标记；决策覆盖门重跑 4/4 honored。

无新实质缺口。两项轻微观察（均非缺口、不阻塞）：① macos-15-intel attempt-1 单个 Phase 25 时序敏感测试 flake（`playlist_test.dart:601`），同 run rerun `--failed` 后通过、其余三平台同 run 全绿、Phase 26 零代码改动，候选加固建议纳入 Phase 29（BUGCLN）；② 首轮遗留的 example 面板视觉 UAT 与可选 RTX 复测风险决策保留为非门禁观察项（逻辑面已由 widget 测试覆盖、CI 已补当前 HEAD 实跑证据）。首轮给出的 override 建议不再需要（缺口以实跑证据关闭而非以 override 接受）。

---

_Verified: 2026-12-02T07:53:23Z_
_Verifier: Claude (gsd-verifier)_
