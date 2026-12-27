---
phase: 33-life-c-6-method-channel
verified: 2026-12-12T15:32:20Z
status: passed
score: 8/8 must-haves verified
behavior_unverified: 0
overrides_applied: 2
overrides:
  - must_have: "LIFE-07/08/09 的托管（hosted）取证维庘：windows hosted 租约证据、integration 两腿 stale-handle 托管行、macOS hosted 行为对照——按 two-shard basis 与 LIFE-ATTAIN 裁定收口，INFRA-UNMEASURED 注记如实保留"
    reason: "本阶段唯一派发 run 48962727631（attempt=1，零 rerun）：windows ×2 红腿于 native render_vk smoke 0xc0000135 STATUS_DLL_NOT_FOUND（runner-image 类第三次确定性复发，WINDOWS #14 在档，阶段零 native/ 触碰且经闸门审计）、integration-test job 因上游 windows 构建失败 skipped（stale-handle 托管行 = 0）、macOS shard 已按 RULING HOSTED-LEGS 解耦（GAP-H2）；本机 Windows 真实插件段（5 证据行）+ linux ×2 hosted lease-entry ×8 是现有全部行为证据。用户已以「LIFE-ATTAIN: a」（原文「推荐」，2026-12-12 逐字落盘 33-DECISIONS §B）裁定 LIFE-07/08/09 Complete with hosted-pending annotations（32 期 LIFE-01/02「a」先例），infra 修复归 RULING INFRA: defer（用户授权的 .github 改动 + 重走推送闸门 + 新派发）"
    accepted_by: "user（RULING LIFE-ATTAIN: a + RULING HOSTED-LEGS + RULING INFRA: defer，裁定原文「推荐」逐字在 33-DECISIONS.md §B/§X9）"
    accepted_at: "2026-12-12T12:06:00Z"
  - must_have: "判定级禁令的阶段性人审——六个计划 must_haves.prohibitions（judgment-tier，19 条）的收尾确认"
    reason: "终验抽样证据面全部实测成立（零定时等待/零 retry 计数 0、33-02 零产品改动且 waitIdle 载体修复系 Rule 2 用户授权、受控回包不出单元层（integration mock 计数 0）、豁免仅限 dispose、ToInt 归一与 MpvApi::Load/bad_symbols 零触碰、X9 确认前未登记缺陷、golden 只运行不修改、VALIDATION hosted 行未标 green、push 闸门 held + 单次派发零 rerun、CHANGELOG 只增不删）；其余禁令按 ADR-550 D4 路由由用户收尾确认——用户以「选项 1：确认收官（推荐）」确认"
    accepted_by: "user（确认原文「选项 1：确认收官（推荐）」，2026-12-12 逐字）"
    accepted_at: "2026-12-12T15:35:16Z"
covered_files:
  - ".github/workflows/native-verify.yml"
  - ".planning/phases/33-life-c-6-method-channel/33-01-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-01-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/33-02-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-02-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/33-03-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-03-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/33-04-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-04-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/33-05-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-05-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/33-06-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-06-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/33-07-PLAN.md"
  - ".planning/phases/33-life-c-6-method-channel/33-07-SUMMARY.md"
  - ".planning/phases/33-life-c-6-method-channel/evidence/ci/ci-runs.txt"
  - ".planning/phases/33-life-c-6-method-channel/evidence/golden-2026-12-12/golden-run1.log"
  - ".planning/phases/33-life-c-6-method-channel/evidence/x9-run1.log"
  - "example/integration_test/stale_handle_test.dart"
  - "packages/mpv_kit/CHANGELOG.md"
  - "packages/mpv_kit/README.md"
  - "packages/mpv_kit/lib/mpv_kit.dart"
  - "packages/mpv_kit/lib/src/core/handle_lease.dart"
  - "packages/mpv_kit/lib/src/core/mpv.dart"
  - "packages/mpv_kit/lib/src/player/player.dart"
  - "packages/mpv_kit/test/fixtures/x9_cell.dart"
  - "packages/mpv_kit/test/handle_lease_test.dart"
  - "packages/mpv_kit/test/x9_orphan_core_test.dart"
  - "packages/mpv_kit_video/CHANGELOG.md"
  - "packages/mpv_kit_video/README.md"
  - "packages/mpv_kit_video/lib/src/video_controller.dart"
  - "packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc"
  - "packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm"
  - "packages/mpv_kit_video/test/controller_channel_test.dart"
  - "packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp"
covered_digest: "v4:sha256:92ee9e32006b7d93790a807623a6dca799d69c90d3f9e234fd4f5887ad273dbf"
---

# Phase 33: LIFE C-#6 method channel 陈旧句柄守卫 — Verification Report

**Phase Goal:** 经 method channel 传递的 mpv 句柄地址与 9 个符号地址在被解引用那一刻可证明有效：`MpvVideoController.create` 在途期间持有 lease，「create 在途期间 dispose」成为有类型的失败且 native 侧零解引用，三平台插件统一拒绝零句柄，dispose / hot restart 后的陈旧句柄走有类型的拒绝路径——架构与状态机不变，通道契约只增。
**Verified:** 2026-12-12T15:32:20Z
**Status:** passed（8/8 must-haves 全部 VERIFIED；两项人审维度经用户裁定转为 PASSED (override)——Override 1 = 托管取证维度（RULING LIFE-ATTAIN: a / HOSTED-LEGS / INFRA defer），Override 2 = 判定级禁令块人审（用户确认原文「选项 1：确认收官（推荐）」）；无 gap）
**Re-verification:** Yes — after user confirmation 「选项 1：确认收官（推荐）」 (2026-12-12)

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1a（LIFE-07）：`MpvVideoController.create` 继续经通道传句柄地址；lease 在首个存活门触达之后、通道发送之前 acquire，最外层 finally release 覆盖全部五类出口（成功/装配回滚/协议校验/native 错误/通道级失败） | ✓ VERIFIED | `video_controller.dart:202` acquire（`_applyShaderCacheDir` :191 之后、`invokeMapMethod('create')` :204 之前——首个属性触达即陈旧 create 的类型化拒绝点）、`:298` 最外层 finally release；本验证运行实测：`flutter test controller_channel_test.dart + video_controller_test.dart` → 39 全绿，lease-exit-1 证据行 7 条齐（success/assembly/protocol/native-error/channel/wait-satisfied/discard-and-report，每行 `"outstanding":0`） |
| 2 | SC1b（LIFE-07）：`Mpv.dispose()` 两入口按 D3 契约处理在途租约——disposeAsync 序言后有界等待（`_createLeaseBoundUs` 10 s，D3-ADDENDUM），超时弃置上报继续拆除、绝不抛；同步 dispose 序言后 destroy 前计数上报续行（report-and-proceed） | ✓ VERIFIED | `mpv.dart:278-284` 同步入口计数上报、`:360-371` `MpvCreateLease.waitIdle(this).timeout(_createLeaseBoundUs, onTimeout: developer.log level 900)`、`:545` 常量 10000000；`Timer(`/`Future.delayed`/`NativeFinalizer` 在 lease 路径计数 0；本验证运行实测：`dart test handle_lease_test.dart + api_freeze_test.dart` → 11 全绿，lease-entry-1 ×4（wait-then-proceed / discard-and-report / sync-report-proceed / player-barrier-lease）逐行在案；linux ×2 hosted 腿同 4 场景 ×8 行（run 48962727631 台账逐字在案，ci-runs.txt:24-35） |
| 3 | SC1c（LIFE-07）：「create 在途期间 dispose」是有类型的失败且 native 侧零解引用——故障测试证明（真实插件） | ✓ VERIFIED | 本验证运行实测：`flutter test integration_test/stale_handle_test.dart -d windows`（真实插件 + 真实 libmpv，vulkan gpu-next / RTX 4060）→ exit 0，`in-flight-dispose` 行 `StateError/state-error` + 进程存活（0xC0000005 会让进程死、腿红）；33-04 的五连确定性崩溃已静态定因（120 ms 核拆除界误用于 create 回合）并经用户授权修复（6bb69b9 → 10 s create-scale 界，D3-ADDENDUM 落盘），修复后双绿在案；MD-02 drain-window 洞已由 243869e 关闭（truth #4 内单独取证） |
| 4 | SC1d：与 Phase 32 联合验收——「全部 dispose hook 完成」屏障先于异步拆除起点（hooks stay first）；review MD-02 的 drain-window 洞（hz≤0 + 非 d3d11 下落回 create 装配成 zombie）已关闭 | ✓ VERIFIED | `player.dart:1421-1425` hooks 循环先于 subs 与 `mpv.disposeAsync()`（'hooks stay first' 注释 :1423 原样），MD-02 修复以 `MpvDisposeHookDrain.begin/end`（:1419/:1437，copy+clear 后进窗、disposeAsync 返回后出窗）补标记而非改次序；`video_controller.dart:255` `isDisposed \|\| isDraining → StateError` 先于 `_live` 注册；`handle_lease_test.dart` player-barrier-lease 行（hook 屏障同时守住 core 与租约）本验证运行绿 + linux ×2 hosted 同行绿；`controller_channel_test.dart:989` drain-window 用例（243869e 新增）本验证运行绿（`"exit":"drain-window","outstanding":0`） |
| 5 | SC2a（LIFE-08）：三平台插件统一拒绝零句柄并返回 `bad_args`——Windows 缺失的检查已补上，三平台逐字同码同文 | ✓ VERIFIED | 三平台源码逐字核对（本验证运行）：windows `mpv_kit_video_plugin.cpp:331` `ToInt(*handle)==0 → bad_args "symbols/handle"`（ToInt 归一 :44 之后、首个 cast :355 之前、api.Load :335 之前）、linux `mpv_kit_video_plugin.cc:311-313`、macos `MpvKitVideoPlugin.mm:333-334`（`longLongValue==0` 同 gate 同文）；本机 Windows 行为实测（零句柄行 `bad_args/rejected-typed` + `?message:"symbols/handle"` 逐字）；hosted 行为（linux/macOS 腿）INFRA-UNMEASURED——按 RULING LIFE-ATTAIN: a / HOSTED-LEGS two-shard 收口（见 Overrides #1） |
| 6 | SC2b（LIFE-08）：对未知 / 陈旧 id 的 `dispose` 是干净 no-op（Success），豁免仅限 dispose——setSize 等仍 `no_texture` | ✓ VERIFIED | 三平台源码核对：windows `:256`（dispose → Success，其余 → no_texture）、linux `:256-260`、macos `:291-294`，三处均在 `instances_` 查找闸门错误分支内、仅 dispose 分支；本机 Windows 行为实测双反面行：`dispose-noop ok/no-op` + `setSize-still-no-texture no_texture/rejected-typed`；`no_texture` 字面量三文件各恰 1 处（豁免未扩散）；hosted 行为 INFRA-UNMEASURED（同 Overrides #1 口径） |
| 7 | SC3（LIFE-09）：模拟热重启后，旧 isolate 发出的在途 `create` 被有类型地拒绝：不产生纹理、零解引用——故障测试证明 | ✓ VERIFIED | 本机 Windows 行为实测（真实插件）：`stale-address` 行 `StateError/rejected-typed-before-channel`（陈旧地址在首个属性触达 StateError、先于通道发送——零解引用的构造性证明）+ `in-flight-dispose` 行 StateError + 零新纹理 + 进程存活；X9 孤儿核单次采集（`evidence/x9-run1.log`，RULING X9: known-limitation）两细胞 exit 0 存活 + hosted 对照数据点如实入账（linux-arm playing crash -6 / macos idle crash -6——known-limitation 定性数据，检出力边界已在 33-DECISIONS §X9 写明）；hosted integration 行为 INFRA-UNMEASURED（同 Overrides #1 口径） |
| 8 | SC4（LIFE-10）：每项触及保护面的改动配故障测试 + golden 复验；架构与状态机不变；通道契约只增；API-freeze 反射对既有签名零变化 | ✓ VERIFIED | golden 本机门禁：`sha256sum -c golden-freeze-29.sha256` 本验证运行全 15 行 OK（EXIT=0）+ `evidence/golden-2026-12-12/golden-run1.log` 末行 `ALL rc=0`（13 套件）；api_freeze：`api_freeze_test.dart` 相对 7fcc4ed 零 diff（本验证运行 `git diff 7fcc4ed HEAD --stat` 18 文件清单中不含该文件）且本验证运行单跑绿；Mpv/Player 零新成员（MpvDisposeHookDrain 沿 lease 先例 Expando 于 barrel 已导出库内）；两包 CHANGELOG 相对 7fcc4ed 删除行 = 0（实测）；`video_controller.dart` 严格协议校验（`textureId is! int \|\| backendName is! String` → render_init，:216-231）原样、D2 零新线格式码；player.dart 的 MD-02 修复（+41 行含 drain 标记与注释）不触冻结面（api_freeze 全套件内绿）；故障测试面 = handle_lease_test（D3 矩阵 + 载体回归）+ controller_channel lease group（7+1 用例）+ stale_handle_test（三防线）+ x9 仪器对 |

**Score:** 8/8 truths verified（全部 VERIFIED；两项 override 均非 scored-truth 级失败——Override 1 = 托管取证维度（LIFE truths 的行为面已由本机 Windows + linux ×2 hosted 证据承载），Override 2 = 判定级禁令人审项（非 scored truth，不影响分数），见 Overrides 节）

### Overrides (2026-12-12，用户裁定「LIFE-ATTAIN: a」+ 用户确认「选项 1：确认收官（推荐）」)

1. **Override 1 — LIFE-07/08/09 的托管取证维度**
   - **must_have:** windows hosted 租约证据、integration 两腿 stale-handle 托管行、macOS hosted 行为对照
   - **事实面:** 本阶段唯一派发 run 48962727631（attempt=1，零 rerun，headSha=be649bd）：windows ×2 红于 render_vk smoke 0xc0000135（Dart 未达，零 Dart 输出）、integration-test job skipped（stale-handle 托管行 = 0）、macos-15-intel brew 红、macos-15 绿（4 行 lease 红利 + X9 数据点，记录不门禁）；linux ×2 全绿（lease-entry ×8）。
   - **裁定面:** `- RULING LIFE-ATTAIN: a`（用户原文「推荐」，33-DECISIONS.md §B）——LIFE-07/08/09 Complete with hosted-pending annotations，32 期 LIFE-EVIDENCE「achieved-on-3-of-6-legs」同一收口形态；`- RULING HOSTED-LEGS`（two-shard basis，macOS pending(GAP-H2) 记录不门禁）；`- RULING INFRA: defer`（WINDOWS #14 在档——补齐 = 用户授权 .github 改动 + 重走推送闸门 + 新派发）。
   - **accepted_by:** user（裁定原文逐字落盘）；**accepted_at:** 2026-12-12（落盘提交 eea7c8a 链内）
   - **效果:** hosted 维度缺口不构成 gap（用户已裁定达成）；LIFE-08/09 truths 按「本机 Windows 行为 + 三平台逐字同码」计 VERIFIED，hosted 注记如实保留于 REQUIREMENTS/VALIDATION/本报告。

2. **Override 2 — 判定级禁令的阶段性人审**（原 Human Verification Required 第 1 项）
   - **must_have:** 判定级禁令的阶段性人审——六个计划 must_haves.prohibitions（judgment-tier，19 条）的收尾确认
   - **reason:** 终验抽样证据面全部实测成立（零定时等待/零 retry 计数 0、33-02 零产品改动且 waitIdle 载体修复系 Rule 2 用户授权并有 dartdoc 记录、受控回包不出单元层（integration `setMockMethodCallHandler` 计数 0）、豁免仅限 dispose 三平台一致、ToInt 归一与 `MpvApi::Load`/`bad_symbols` 零触碰、X9 确认前未登记缺陷、golden 只运行不修改（sha256 全 OK）、VALIDATION hosted 行未标 green（pending(hosted) 诚实注记）、push 闸门 held + 单次派发零 rerun（台账 attempt=1）、CHANGELOG 只增不删（删除行 0））；其余禁令按 ADR-550 D4 路由由用户收尾确认——用户以「选项 1：确认收官（推荐）」确认（32 期同项「选项 1」先例）。
   - **accepted_by:** user（确认原文「选项 1：确认收官（推荐）」，2026-12-12 逐字）；**accepted_at:** 2026-12-12T15:35:16Z
   - **效果:** 人审项关闭；本项非 scored truth，不影响 8/8 分数。

### Deferred Items

无 — SC1–SC4 无一项被推迟到后续里程碑阶段定义（Phase 34 THMB / 35 PERF / 36 REL 均不承载本阶段遗留防线）。登记型残留（MD-03 / 同步入口残余 / MD-01 shard 缺陷）属「待未来用户裁定」的已登记边界，见 Residuals 节——它们不是本阶段 must-have 的组成部分（D3-ADDENDUM 契约内行为已被测试覆盖）。

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `packages/mpv_kit/lib/src/core/handle_lease.dart` | lease 原语（acquire/release/waitIdle/outstanding）+ MpvDisposeHookDrain（MD-02） | ✓ VERIFIED | 171 行实质实现；Expando 记账、幂等 release、async 载体 waitIdle（含具化类型陷阱 dartdoc）；CLI verify.artifacts 7 计划 17/17 `exists=true, passed=true, issues=[]` |
| `packages/mpv_kit/lib/src/core/mpv.dart` | 两入口租约检查点 + `_createLeaseBoundUs` | ✓ VERIFIED | :278-284 同步计数上报、:360-371 有界等待、:545 常量 10 s（D3-ADDENDUM 唯一使用点） |
| `packages/mpv_kit/lib/src/player/player.dart` | hook 屏障保留 + drain 标记（MD-02 修复） | ✓ VERIFIED | :1421-1425 hooks 先行、:1419/:1437 begin/end、'hooks stay first' 注释原样 |
| `packages/mpv_kit/lib/mpv_kit.dart` | barrel 只增导出 | ✓ VERIFIED | `export 'src/core/handle_lease.dart';` 单行 + dartdoc 注释，零删除 |
| `packages/mpv_kit_video/lib/src/video_controller.dart` | create 两点接线 + drain-window 拒绝 + 协议校验原样 | ✓ VERIFIED | :202 acquire / :255 isDisposed\|\|isDraining StateError / :298 finally release；:216-231 协议校验逐字 |
| `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` | 零句柄守卫 + dispose 豁免 + 契约注释 | ✓ VERIFIED | :331 守卫（ToInt 后 cast 前）、:256 豁免、:15 注释 |
| `packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc` / `macos/Classes/MpvKitVideoPlugin.mm` | 同上两件 | ✓ VERIFIED | linux :311/:256-260、macos :333/:291-294 + :14 注释 |
| `packages/mpv_kit/test/handle_lease_test.dart` | 记账四用例 + 载体回归 + D3 矩阵四用例 | ✓ VERIFIED | lease-entry-1 ×4 本验证运行逐行产出 |
| `packages/mpv_kit_video/test/controller_channel_test.dart` | lease-exit group（7 用例）+ drain-window 用例 | ✓ VERIFIED | lease-exit-1 ×8 行（7 出口 + drain-window）本验证运行逐行产出 |
| `example/integration_test/stale_handle_test.dart` | 真实插件三防线单 testWidgets + stale-handle-1 五证据行契约 | ✓ VERIFIED | 本验证运行 exit 0、5 行逐字；`setMockMethodCallHandler` 计数 0（原始通道直发） |
| `packages/mpv_kit/test/x9_orphan_core_test.dart` + `fixtures/x9_cell.dart` | X9 子进程仪器（记录契约：崩溃是数据点非套件失败） | ✓ VERIFIED | `run test/fixtures/x9_cell.dart` 子进程收割 :66；evidence/x9-run1.log 两细胞 exit 0 在案 |
| `.github/workflows/native-verify.yml` | 现役两腿恰 2 加行 | ✓ VERIFIED | :334（linux，带 `cd example &&` 重复前缀 = MD-01 已登记缺陷，见 Residuals）/ :353（windows，cd 块内裸命令正确）；删除行 0、macos 死分支零触碰 |
| `.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md` | §A D1..D5 + D3-ADDENDUM + RESIDUAL ×2 + §X9 RULING + §B 三 RULING | ✓ VERIFIED | 全部标记行逐字在案（本报告逐行读过）；`- DECISION D[1-5]:` 5 行 + RULING X9/HOSTED-LEGS/PUSH/LIFE-ATTAIN/INFRA 各 1 行、`\| date=2026-12-12` 结尾 |
| `packages/mpv_kit*/CHANGELOG.md` / `README.md` | 0.1.10 节只增 + README 契约句 | ✓ VERIFIED | 删除行 0（实测）；C-#6 fixed 收口六修复提交号在 CONCERNS |

CLI 汇总：7 个含 `must_haves.artifacts` 的计划 17/17 工件 `exists=true, passed=true, issues=[]`（all_passed=true ×7）。

### Key Link Verification

自动 `verify.key-links` 对全部散文式 `via` 描述返回 false（该 verb 按字面模式 grep，无法匹配机制描述——32 期同结论）。逐一手动复核实质接线：

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `video_controller.dart` | `handle_lease.dart` | `MpvCreateLease.acquire/release` + `MpvDisposeHookDrain.isDraining` | WIRED | :202/:298/:255 实测；经 `package:mpv_kit/mpv_kit.dart` barrel import |
| `mpv.dart` | `handle_lease.dart` | `MpvCreateLease.outstanding/waitIdle` | WIRED | import :21、:278、:360 实测 |
| `mpv_kit.dart` | `handle_lease.dart` | barrel `export` | WIRED | 导出行实测（diff 只增） |
| `player.dart` | `handle_lease.dart` | `MpvDisposeHookDrain.begin/end` | WIRED | :1419/:1437 实测 |
| `controller_channel_test.dart` | 租约记账 | 受控回包驱动七出口 | WIRED | lease-exit-1 ×8 行本验证运行实测 |
| `handle_lease_test.dart` | `mpv.dart`/`player.dart` | 真实 libmpv D3 矩阵 | WIRED | lease-entry-1 ×4 行本验证运行实测（含 10 s 真实时钟 discard 用例） |
| 三平台插件 | `bad_args` 契约 | 逐字同码同文 | WIRED | windows/linux/macos 三处 grep 逐字核对 |
| `stale_handle_test.dart` | 真实插件通道 | 原始 `MethodChannel('mpv_kit_video')` 直发、零 mock | WIRED | 本验证运行 5 证据行 = 真实插件回应（bad_args/no_texture/StateError 码值全部真实） |
| `native-verify.yml` | `stale_handle_test.dart` | :334/:353 两腿加行 | WIRED（linux 行带 MD-01 缺陷——已登记，Residuals #2） | 行内容实测 |
| `ci-runs.txt` | 测试输出 schema | lease-entry-1/X9-PROBE/X9-FINDING/stale-handle 键序 | WIRED | 台账行与测试源码 schema 逐字段一致（本报告逐行读过 44 行） |
| `x9_orphan_core_test.dart` | `x9_cell.dart` | `dart run test/fixtures/x9_cell.dart <cell>` | WIRED | :66 实测 |
| `33-DECISIONS.md` | VALIDATION/REQUIREMENTS | 裁定行 → Complete 注记回填 | WIRED | LIFE-ATTAIN: a ↔ REQUIREMENTS `- [x]` + traceability「Complete (33-07; … INFRA-UNMEASURED …)」逐字对账 |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| lease-exit-1 / lease-entry-1 证据行 | `MpvCreateLease.outstanding` 计数 | 真实租约记账（acquire/release 实际执行后的观测口） | 是（本验证运行 + linux hosted 腿逐行） | ✓ FLOWING |
| stale-handle-1 五证据行 | `PlatformException.code` / `StateError` | 真实插件 native 守卫与真实 libmpv 核（无 mock——mock 计数 0） | 是（本验证运行，vulkan gpu-next 真实 GPU） | ✓ FLOWING |
| X9-PROBE / X9-FINDING | 子进程 exitCode / 崩溃栈尾 | 真实 libmpv 子进程结局（含 hosted 崩溃数据点原文） | 是（x9-run1.log + ci-runs.txt 逐字） | ✓ FLOWING |
| golden 门禁 | 13 套件 rc + 15 文件 sha256 | 真实 native 套件运行 + 冻结清单比对 | 是（ALL rc=0 + 本验证运行 sha256 -c 全 OK） | ✓ FLOWING |

无静态回退、无硬编码字面量充当数据源、无 mock 冒充行为证据（受控回包仅存在于单元层且只持回包不放——其断言对象是 Dart 记账，不是 native 行为）。

### Behavioral Spot-Checks

全部由本验证运行第一手执行（非 SUMMARY 转述）：

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| lease 记账 + D3 矩阵 + api_freeze | `dart test test/handle_lease_test.dart test/api_freeze_test.dart`（packages/mpv_kit） | `00:10 +10: All tests passed!`（10 用例，含 10 s 真实时钟 discard 用例）+ api_freeze +1 绿；lease-entry-1 ×4 行产出 | ✓ PASS |
| 七出口租约归零 + drain-window + video_controller | `flutter test test/controller_channel_test.dart test/video_controller_test.dart`（packages/mpv_kit_video） | `00:22 +39: All tests passed!`；lease-exit-1 ×8 行产出（含 drain-window MD-02 行） | ✓ PASS |
| 真实插件三防线 integration | `flutter test integration_test/stale_handle_test.dart -d windows`（example） | exit 0；`stale-handle-1` 五证据行逐字（zero-handle bad_args "symbols/handle" / dispose-noop ok / setSize-still-no-texture no_texture / in-flight-dispose StateError / stale-address StateError）；进程存活（真实 vulkan） | ✓ PASS |
| golden 冻结清单 | `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` | 全 15 行 OK，EXIT=0 | ✓ PASS |
| golden 运行证据（当日，nyquist 审计复测同绿） | `evidence/golden-2026-12-12/golden-run1.log` 末行 | `ALL rc=0`（13 套件）+ 15 OK 行 | ✓ PASS |

### Probe Execution

| Probe | Command | Result | Status |
| ----- | ------- | ------ | ------ |
| （无 `scripts/*/tests/probe-*.sh` 惯例探针；阶段未声明探针脚本） | `find scripts -path '*/tests/probe-*.sh'` | 零命中 | N/A |

本阶段的「探针形」门禁即上表五个 spot-check（C5-PROBE/LEASE-PROBE/INTEGRATION/X9-PROBE 证据行惯例），已全部第一手复跑。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| LIFE-07 | 33-01/33-02/33-04/33-07 | create 租约 + dispose 两入口契约 + 在途×拆除 typed 失败零解引用 | ✓ SATISFIED | Truths #1-4；REQUIREMENTS `- [x]` + traceability `Complete (33-07; linux ×2 hosted lease-entry ×8 + Windows local double-green; windows hosted INFRA-UNMEASURED — WINDOWS #14)` |
| LIFE-08 | 33-03/33-04/33-07 | 三平台零句柄 bad_args（Windows 补齐）+ dispose no-op | ✓ SATISFIED | Truths #5-6；traceability `Complete (33-03/33-04 + 33-07; … hosted integration 两腿 INFRA-UNMEASURED — skipped by upstream leg)` |
| LIFE-09 | 33-04/33-05 | 热重启后在途 create typed 拒绝 | ✓ SATISFIED | Truth #7；traceability `Complete (33-04 + 33-07; Windows local …; hosted INFRA-UNMEASURED)` |
| LIFE-10 | 33-06 | 保护面改动配故障测试 + golden；架构不变；契约只增；api_freeze 零变化 | ✓ SATISFIED | Truth #8；REQUIREMENTS `Complete`（golden 本地门禁，托管腿不承载本条） |

无孤儿需求（REQUIREMENTS traceability 将 Phase 33 映射到 LIFE-07..10 恰 4 条，与各计划 `requirements:` 字段一致；ROADMAP 覆盖行声明 33/33 无孤儿无重复）。

### Decision Coverage

未评估（按 gate 语义干净跳过）——本阶段无 CONTEXT.md（33-DECISIONS.md 即阶段唯一认可决策源，为其设计使然）；该文件的 D1..D5 五条 DECISION 行 + 五条 RULING 行（X9/HOSTED-LEGS/PUSH/LIFE-ATTAIN/INFRA）+ D3-ADDENDUM + RESIDUAL ×2 已逐行核实存在且被下游计划/验证门按行首标记形制消费（SECURITY T-33-04 交叉印证）。

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| `packages/mpv_kit/test/handle_lease_test.dart` | LIFE-07 | 10 | 0 | 无 | Value/Behavioral（计数归零、超时分支语义、屏障双守住） | ✓ PROVES |
| `packages/mpv_kit/test/api_freeze_test.dart` | LIFE-10 | 1 | 0 | 无（反射断言基线） | Value（成员集相等） | ✓ PROVES |
| `packages/mpv_kit_video/test/controller_channel_test.dart` lease group | LIFE-07 | 8（7 出口 + drain-window） | 仅 libmpv 缺失条件位（本机不触发） | 无 | Value（`outstanding:0` 逐出口布尔） | ✓ PROVES |
| `example/integration_test/stale_handle_test.dart` | LIFE-07/08/09 | 1（三防线顺序 section） | 0 | 无（零 mock、零写文件） | Behavioral（真实插件码值 + 进程存活） | ✓ PROVES |
| `packages/mpv_kit/test/x9_orphan_core_test.dart` | X9 定性（记录契约） | 1 | 0 | 无 | Recording（崩溃=数据点，`containsAll` 契约） | ✓ PROVES（按 RULING X9 契约语义） |

**Disabled tests on requirements:** 0（`skip: skip` = libmpv 可用性条件位，本机 libmpv 在、全绿运行；`dart_test.yaml` lifecycle 标签默认跳过 = 32 期既有 soak 纪律，显式单跑且 33-06 门禁已跑绿——均有文件内注释说明，非需求规避）
**Circular patterns detected:** 0
**Insufficient assertions:** 0

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| `packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc` | :56/:109-119 | `placeholder` 字样 | ℹ️ Info | GlInterop 占位纹理是既有真实渲染机制（预存在代码，非本阶段改动行；阶段 diff 仅 +6 行守卫/豁免/注释）——非 stub |
| `.github/workflows/native-verify.yml` | :334 | `cd example` 重复前缀（MD-01） | ⚠️ Warning（已登记，保护面交用户） | linux stale-handle 腿从未执行（latent）；RULING INFRA: defer 收口，Residuals #2 |

**Debt-marker gate:** 阶段触碰文件 `TBD`/`FIXME`/`XXX` 计数 0（实测 grep）——无 BLOCKER。

### Residuals & Honest Boundaries（登记在案，非 gap——按协调框架不计入 must-have 失败）

1. **Windows hosted INFRA-UNMEASURED** — 0xc0000135 runner-image 类第三次确定性复发（WINDOWS #14 在档，阶段零 `native/` 触碰且经推送闸门审计）；补齐路径 = 用户授权 .github 修复 + 重走闸门 + 新派发（RULING INFRA: defer）。
2. **MD-01 linux integration shard 缺陷**（`f67e60e` 引入）— :334 重复 `cd example` 使 linux stale-handle 腿确定性失败、从未在任何处执行；registration-only（`972907d`），与 RULING INFRA defer / GAP-H2 shard 恢复捆绑，属保护面交用户；修复形态已在 33-REVIEW MD-01 给出（去重第二前缀）。
3. **Integration 托管 stale-handle 行 = 0** — integration-test job 因上游 windows 构建失败 skipped；本机 Windows 段（5 行）是唯一 stale-handle 行为证据（RULING LIFE-ATTAIN: a 收口，Overrides #1）。
4. **macOS hosted pending(GAP-H2)** — shard 与 macOS 解耦（RULING HOSTED-LEGS）；本 run macos-15 绿腿 4 行 lease 红利 + X9 数据点照常入账（记录不门禁）。
5. **MD-03 beyond-bound 残留** — 超出 `_createLeaseBoundUs`（10 s）被弃置的 create 落回时重新打开 destroy-vs-create-worker 与 rollback-vs-torn-down-core 两窗（RESIDUAL (33-04b) 注册于 33-DECISIONS §A + deferred-items.md；加固候选留待未来裁定；界内行为已被 wait-then-proceed/discard-and-report 用例覆盖）。
6. **同步入口残留**（RESIDUAL (33-04)）— 同步 `dispose()` 在租约未清时 report-and-proceed（D3 契约原文），native 侧 Create vs 平台线程 destroy 重叠窗在同步路径无法从 Dart 关闭；dartdoc 与 33-DECISIONS 如实留档，是否加固属未来拆除契约裁定。
7. **X9 孤儿核 = known-limitation**（RULING X9，用户原文「推荐」）— 本机/hosted 数据点入账，检出力边界写明；CONCERNS 已知限制条目非缺陷行语义。
8. **dispose_probe_test 行数波动** — phase-32-era 既有（counterfactual worktree @`afa5444` 同签名复现，WINDOWS #6 家族；测量细胞在负载下机器敏感，非本阶段回归——`972907d` 前后代码树双验）；LIFE-10 的点名门禁（lease+矩阵+api_freeze、两视频套件、两 analyzer）本验证运行全绿。
9. **Mimosa 全项目安全审计 = Phase 35 scope**（33-SECURITY standing caveat）——本阶段 SECURED 判定仅覆盖其自declared威胁面（26 条威胁全 mitigate、threats_open: 0）。

### Human Verification Required

（原第 1 项「判定级禁令的阶段性人审」已经用户确认「选项 1：确认收官（推荐）」（2026-12-12 逐字）转为 PASSED (override)——Override 2，见 Overrides 节；原项文本留档如下。无 ⚠️ PRESENT_BEHAVIOR_UNVERIFIED truth——`behavior_unverified: 0`，每条 truth 的行为面均有第一手运行证据。）

### 1. 判定级禁令的阶段性人审（judgment-tier，19 条 / 6 计划）— CLOSED by Override 2

**Test:** 逐条确认六个计划 `must_haves.prohibitions`（33-02 ×3、33-03 ×3、33-04 ×3、33-05 ×3、33-06 ×3、33-07 ×2，加上述各条的子句）未被本阶段违反——重点：零定时等待/零 retry、33-02 零产品改动（waitIdle 载体修复系 Rule 2 用户授权）、mock 不出单元层、豁免仅限 dispose、ToInt/MpvApi::Load 零触碰、X9 确认前不登记缺陷、golden 只运行不修改、VALIDATION hosted 行未标 green、push 闸门 + 单次派发零 rerun、CHANGELOG 只增。
**Expected:** 用户确认（或指出违例）——自动验证的抽样证据面全部实测成立（每条对应证据已在上文各节给出），按 ADR-550 D4 该确认属阶段末人审检查点，不能由自动验证替代。
**Why human:** judgment-tier 禁令的收尾确认是判定性的（「是否构成违例」含解释空间），32 期同项即经用户裁定「选项 1」关闭——同一形制的阶段末检查点。**结局：用户确认「选项 1：确认收官（推荐）」（2026-12-12），项关闭。**

## Gaps Summary

无 gap。8/8 must-haves VERIFIED，全部关键接线第一手复核，五项行为 spot-check 全绿（含真实插件 integration 于真实 vulkan GPU），golden 冻结清单复验全 OK，api_freeze 零变化，CHANGELOG/协议面只增。两项人审维度经用户裁定关闭为 PASSED (override)：Override 1 = 托管取证维度（RULING LIFE-ATTAIN: a / HOSTED-LEGS / INFRA defer，2026-12-12 落盘）；Override 2 = 判定级禁令块人审（用户确认原文「选项 1：确认收官（推荐）」，2026-12-12）——32 期收口先例的同一形制。REQUIREMENTS LIFE-07..10 全部 Complete（hosted 维度 INFRA-UNMEASURED 注记如实保留），WINDOWS #14 与三条登记型残留（MD-01 / MD-03 / 同步入口）去向在案，阶段通过。

---

_Verified: 2026-12-12T15:32:20Z（初验）；Override 2 确认落盘 2026-12-12T15:35:16Z_
_Verifier: Claude (gsd-verifier)_
