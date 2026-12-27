---
phase: 33-life-c-6-method-channel
plan: 04
subsystem: integration-verification
tags: [flutter-plugin, method-channel, integration-test, native-verify, stale-handle, LIFE-08, LIFE-09, lease, fast-fail, forensic]

# Dependency graph
requires:
  - phase: 33-life-c-6-method-channel (33-01/33-02/33-03)
    provides: lease 原语与受控回包出口覆盖（33-01/33-02）；三平台零句柄守卫与 dispose 豁免的结构层（33-03，bad_args "symbols/handle" + dispose no-op）；33-DECISIONS §A 的 D3/D4 行与 RULING HOSTED-LEGS
provides:
  - `example/integration_test/stale_handle_test.dart`：真实插件三防线 integration（零句柄 bad_args、dispose no-op + setSize-still-no-texture 反面、LIFE-07/09 序列模拟 typed 落回），`INTEGRATION {json}` schema `stale-handle-1` 五证据行契约
  - native-verify.yml 现役两腿（linux/windows）integration 步骤显式加行（A2、two-shard basis；macos 死分支零触碰）
  - C-#6 修复：`disposeAsync` 的 create-lease 等待改用 create-scale 界 `_createLeaseBoundUs`（10 s）——stale_handle 集成崩溃（同核在途 create × 拥有方拆除的确定性静默 fast-fail）的根因修复（用户授权）
  - 33-DECISIONS §A D3-ADDENDUM + RESIDUAL (33-04)：D2 同步入口残余风险留档待裁决
affects: [33-05（X9 复现定性——本计划不动孤儿核路径）、33-06（文档门禁）、33-07（托管 two-shard 取证与推送闸门）]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 9010     # chars/4 over the realized 36039-byte diff (estimate 36000 was pre-FINDING; the arc added the authorized product fix + forensics)
  tasks: 2
  commits: 4       # MEASURED: git rev-list --count 81a7b4c..f98c3eb

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "integration 单 harness 模式：一文件恰一个 testWidgets（Phase 04 教训——第二个 testWidgets 起 'did not complete'），三防线为顺序 section"
    - "落回记录器先挂模式：在途 future 在发起拆除前先 `.then(onError:)→value`（33-02 单元矩阵教训逐字）——typed 落回发生在拆除等待的事件轮次中，无监听 future 会成为 unhandled zone error"
    - "取证分层结论模式：WER LocalDumps / 外部 comsvcs / 进程内 VEH+SIGABRT 三路全盲 ≠ 无根因——差分矩阵（software-vulkan × same-core-cross-core × solo-paired）+ 静态读码可闭案"

key-files:
  created:
    - example/integration_test/stale_handle_test.dart
  modified:
    - packages/mpv_kit/lib/src/core/mpv.dart
    - packages/mpv_kit_video/test/controller_channel_test.dart
    - .github/workflows/native-verify.yml
    - .planning/phases/33-life-c-6-method-channel/33-DECISIONS.md
    - .planning/phases/33-life-c-6-method-channel/deferred-items.md

key-decisions:
  - "三 group 实现为单 testWidgets 内顺序 section（Phase 04 教训：integration 文件内多 testWidgets 会挂；全库 22 个 integration 文件恰一个 testWidgets 的既存约定）——计划验证门不查 group( 计数，行为面等价"
  - "FINDING→修复回路经用户授权（根因静态定案 + 修复方案逐字批准）：计划 fails_when 预设的「0xC0000005 形态腿红即停下汇报」被走满——三轮取证（WER 双键 / comsvcs full+mini / FFI VEH+SIGABRT）全部不可见后按静态路径闭案"
  - "D3-ADDENDUM：create-lease 等待界从 _coreDisposedBoundUs（120 ms，拆除时延量纲）改界 _createLeaseBoundUs（10 s，create 回合量纲）；「zero new constants」属性修订附依据；等待形状（.timeout discard-and-report）保持"
  - "同步 Mpv.dispose() 入口零改动：D2 report-and-proceed 是已决裁定，残余风险（player.mpv.dispose() 在途向量）记 RESIDUAL (33-04) 留未来裁决"
  - "macos 分支（:342 区）零触碰：GAP-H2 解耦后的死分支，加行会伪装 shard 恢复；恢复 = 用户授权的 .github 决定，呈报项随 33-07"

patterns-established:
  - "证据行键序契约：INTEGRATION {\"schema\":\"stale-handle-1\",\"defense\":…,\"code\":…,\"outcome\":…,\"os\":…[,\"message\":…]}——每防线 ≥1 行、本地段合计 ≥5 行；outcome 记录制（A4）非单一化断言"
  - "A2 加行形状：新 integration 文件在 integration-test job 现役 case 分支内逐文件显式加行，env 约定逐字照抄所在 step（linux 带 xvfb-run -a 与 LD_LIBRARY_PATH、windows 在 cd example 块内）"

requirements-completed: []  # LIFE-08 shared with 33-07; LIFE-09 shared with 33-05/33-07 (shared-ID gate #2388) — stays Pending until all declaring plans have SUMMARYs

# Coverage metadata (#1602)
coverage:
  - id: D1
    description: "C-#6 修复：disposeAsync 的 create-lease 等待改界 create-scale（_createLeaseBoundUs=10 s，discard-and-report 形状保持）——同核在途 create × 拥有方拆除不再撕裂核心（typed StateError 落回、零进程死亡、零 golden/native/build 牵连）"
    requirement: "LIFE-07"
    verification:
      - kind: integration
        ref: "command: cd example && flutter test integration_test/stale_handle_test.dart -d windows ×2 全绿（.planning/tmp/p33-04-t1-green1.log / -green2.log 本地；修复前 5/5 确定性 exit 79 死亡）"
        status: pass
      - kind: unit
        ref: "command: packages/mpv_kit dart test 全套件 259 passed / 2 skipped + dart test test/api_freeze_test.dart 绿（私有常量零公共面）"
        status: pass
      - kind: unit
        ref: "command: packages/mpv_kit_video flutter analyze --fatal-infos 零问题 + flutter test controller_channel_test.dart video_controller_test.dart 38 passed（10 s 边界格 discard-and-report 绿）"
        status: pass
    human_judgment: false
  - id: D2
    description: "stale_handle_test.dart 三防线真实插件 integration 落地：本机 Windows 段五证据行齐（bad_args \"symbols/handle\" 逐字 / dispose-noop ok / setSize no_texture / in-flight-dispose StateError state-error / stale-address StateError before-channel）"
    requirement: "LIFE-08"
    verification:
      - kind: integration
        ref: "command: 计划 Task 1 verify 静态门全链（no-mock 头、schema token ≥5、mock/定时器计数 0、产品树零 diff）+ 本机 Windows run ×2（同 D1 日志）"
        status: pass
    human_judgment: false
  - id: D3
    description: "native-verify.yml 现役两腿加行：stale_handle_test.dart 恰 2 行（linux 带 xvfb-run -a 前缀、windows 在 cd example 块内），macos 死分支与 integration matrix 零触碰、workflow 相对 7fcc4ed 零删除行、flutter-plugin.yml 零 diff"
    requirement: "LIFE-08"
    verification:
      - kind: other
        ref: "command: 计划 Task 2 verify 结构门全链（RULING HOSTED-LEGS 在案 + grep 计数 + 删除行捕获门）"
        status: pass
    human_judgment: false
  - id: D4
    description: "托管腿（33-07 的 linux/windows integration 两腿）对 stale_handle_test.dart 的三平台行为取证；macOS hosted 行 pending(GAP-H2)；同步 dispose 入口残余风险的裁决"
    verification: []
    human_judgment: true
    rationale: "本机仅 Windows 一腿——Linux hosted 行为由 33-07 托管 two-shard 承载、macOS 行 pending(GAP-H2)（RULING HOSTED-LEGS two-shard basis，恢复 shard 是用户授权的 .github 决定）；本计划不宣称三平台 hosted 已验证。同步入口残余风险（RESIDUAL 33-04）的裁决同样在本计划范围外"

# Metrics
duration: 86min
completed: 2026-12-12
status: complete
plan_head_before: 81a7b4cec9cccf9d9888c9d26048023ce04e2ef9
plan_head_after: f98c3eb2b34e0c2571b2aec1fbdd288923ba2212
---

# Phase 33 Plan 04: stale-handle 集成覆盖 + workflow 两腿加行 + create-scale 修复 Summary

**真实插件三防线 integration（零句柄 bad_args / dispose no-op + setSize 反面 / LIFE-07·09 序列 typed 落回）+ workflow 现役两腿加行；途中发现并经授权修复 C-#6 根因（create-lease 等待误用 120 ms 拆除量纲界，改 10 s create 量纲界）——崩溃 5/5 复现转双绿**

## Performance

- **Duration:** 86 min（单执行会话，含 FINDING 取证弧与授权修复）
- **Started:** 2026-12-12T08:01Z（本地 16:01，首个红腿日志）
- **Completed:** 2026-12-12T09:27Z（本地 17:27，docs 提交）
- **Tasks:** 2（计划任务；另含授权修复回路）
- **Files modified:** 6（+358/-20：新 integration 测试 +256、mpv.dart +36/-20、controller 注释 +2/-2、workflow +2、DECISIONS +4、deferred-items 新建入册 +52）

## Accomplishments
- Task 1：`stale_handle_test.dart` 三防线落地并本机 Windows 双绿——①零句柄原始通道 create → `bad_args` "symbols/handle" 逐字（33-03 Windows 守卫的行为证明）；②未知 textureId dispose 干净 no-op + setSize 仍 `no_texture`（豁免仅限 dispose 的反面）；③LIFE-07/09 序列（在途 create × 拥有方拆除 → typed StateError 落回；陈旧地址 create 在 `_applyShaderCacheDir` 的 `_ensureAlive` 处 StateError，先于通道发送）——五证据行 schema `stale-handle-1` 齐、零 mock、零定时器、进程存活
- Task 2：native-verify.yml 现役两腿各加一行（linux `xvfb-run -a` 前缀照抄、windows 在 `cd example` 块内）；macos 死分支零触碰；全部结构门（恰 2 行/删除行捕获/matrix 零 macos/flutter-plugin 零 diff）一次通过
- **FINDING → 根因 → 授权修复**（见下两段）：stale_handle 集成崩溃（本计划 Task 1 首跑发现）闭环——`6bb69b9` 修复 + 双绿验证
- 33-DECISIONS §A D3-ADDENDUM 与 RESIDUAL (33-04) 落盘；deferred-items.md 全弧线取证台账入册
- 零 golden / 零 native / 零构建改动（全部差异：mpv_kit Dart 一文件、mpv_kit_video 测试注释、example 新测试、workflow 两行、.planning 文档）

## FINDING → Root Cause（两段）

**发现与取证弧。** Task 1 首跑即触发计划 fails_when 预设的形态：group ③ s2（同核在途 create × 拥有方拆除）处进程确定性死亡——exit 79、无 WER 记录、无断言文本，5/5 连续复现（2 次计划文件 + 2 次 park + 1 次 FFI 变体）。按计划纪律停下汇报、不改测试迁就。三轮经授权取证全部对死亡不可见：WER LocalDumps 双键（`flutter_tester.exe` + `mpv_kit_example.exe`，进程名经看门狗证实）零转储零事件；外部 `comsvcs.dll` MiniDump（full 与 fast-mini）对健康进程也写不出文件（工具级静默阻断）；进程内 FFI 自转储（VEH first-chance + ucrtbase `_set_abort_behavior`/SIGABRT 转换）安装成功但 veh-hits.log 零派发行。scratch 诊断二分给出的差分矩阵：vulkan 死 / software 活（typed StateError 落回完整工作）、同核死 / 跨核过、单 player 同核死——死亡在 dispose 发起后 1–2 s 内、非 Dart 线程、非 SEH 类。

**静态闭案。** 三路取证全盲后由静态读码定案：`disposeAsync` 的 create-lease 等待被 `_coreDisposedBoundUs`（120000 µs = 120 ms）封顶——这是 Phase 32 度量**核心拆除时延**的常数，却套在一个必须覆盖**完整 create 回合**的等待上；真实 vulkan `mpv_render_context_create` 冷启动 1–2 s，120 ms 确定性放弃等待 → discard-and-report → `quit`/`terminate_destroy` 在插件工作线程仍处于该核心的 `mpv_render_context_create` 内部时开火 → libmpv 内部静默 fast-fail（工作线程）。每一项观察都被解释：vulkan 死/software 活（ms 级 create，lease 早已清零）、同核死/跨核过、死亡时点、静默终止类（非 Dart 线程 → VEH trampoline 不可见；fast-fail → WER 绕过）。Phase 32 C5 helper-cell 的 `ta.c:291` canary 断言（exit 0xC0000409）属同一 mpv ta-堆损坏家族——佐证在案、未触碰（out of scope）。

## The Fix

`6bb69b9`（用户逐字授权，Dart 侧单文件）：`disposeAsync` 的 create-lease 等待改界新私有常量 `_createLeaseBoundUs = 10000000`（10 s）；等待形状保持 `.timeout(onTimeout: discard-and-report)`（日志措辞改述新边界）；why 注释入码。持有 destroy 至 lease 清零同时保证 typed 落回的通道 `_release` 回滚面对 **LIVE core** 完成——按构造消除「回滚 vs 已拆核心」第二多米诺。同步 `Mpv.dispose()` 入口零改动（D2 report-and-proceed 是已决裁定）——其 `player.mpv.dispose()` 在途死亡向量记 `RESIDUAL (33-04)` 留未来裁决；`Player.dispose` 不受影响（走 `disposeAsync`、被本修复覆盖）。

## Task Commits

Each task was committed atomically:

1. **Task 1: stale_handle_test.dart 三 group + 本机 Windows 段全绿** - `01e1a8c` (test)
2. **Task 2: native-verify.yml 现役两腿 integration 步骤加行（A2，two-shard basis）** - `f67e60e` (ci)

**授权修复回路（FINDING 闭环）：**
1. **fix(mpv): create-lease wait on a create-scale bound (the why-comment)** - `6bb69b9` (fix)
2. **docs(33-04): D3 create-scale bound addendum + sync-entry residual note** - `f98c3eb` (docs)

## Files Created/Modified
- `example/integration_test/stale_handle_test.dart`（NEW）- 三防线 integration + stale-handle-1 证据行契约（+256）
- `packages/mpv_kit/lib/src/core/mpv.dart` - create-lease 等待改界 create-scale + why 注释（+36/-20）
- `packages/mpv_kit_video/test/controller_channel_test.dart` - 边界注释更名（+2/-2）
- `.github/workflows/native-verify.yml` - 现役两腿加行（+2/-0）
- `.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md` - D3-ADDENDUM + RESIDUAL (33-04)
- `.planning/phases/33-life-c-6-method-channel/deferred-items.md`（NEW，随 docs 入册）- 全弧线取证台账 + RESOLVED 决案条目

## Verification（修复后终态）
- 集成 ×2 双绿：EXIT=0、`All tests passed!`、5 证据行齐（`p33-04-t1-green1.log` / `-green2.log` 本地）
- `packages/mpv_kit`：analyze --fatal-infos 零问题；`dart test` 259 passed / 2 skipped（C5 已知 cell 原样）；`api_freeze_test` 绿（私有常量零公共面）
- `packages/mpv_kit_video`：analyze --fatal-infos 零问题；controller/video 两套件 38 passed（10 s 边界格绿）
- Task 1/Task 2 计划门禁全链复跑通过；**零 golden / 零 native / 零构建改动**

## Decisions Made
- 三 group = 单 testWidgets 顺序 section（Phase 04 教训 + 全库 22 文件既存约定；验证门不查 group 计数）
- 落回记录器拆除前挂接（Rule 1，33-02 教训逐字）：修复生效后 typed 落回发生在拆除等待的事件轮次中，无监听 future 即 unhandled zone error——修监听窗而非迁就，outcome 仍记录制
- 取证三路全盲后按静态路径闭案（用户授权修复）：差分矩阵 + 量纲错配读码，零产品猜改
- LIFE-08/LIFE-09 保持 Pending：LIFE-08 与 33-07 共享、LIFE-09 与 33-05/33-07 共享（共享 ID 门），REQUIREMENTS.md 本计划零改动

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] s2 落回记录器的监听窗（unhandled zone error 窗口）**
- **Found during:** 授权修复后的首次集成运行（进程死亡消失后暴露）
- **Issue:** 计划 action 字面结构 `发起 f2 → await p2.dispose() → try { await f2 }` 存在无监听窗：修复生效后 typed 落回发生在 dispose 等待的事件轮次中，f2 在监听器挂上**之前**已失败 → unhandled zone error → 测试红（33-02 单元矩阵同款教训的 integration 复现）
- **Fix:** 记录器在拆除发起**前**挂接——`f2.then<Object?>((c) => c, onError: (e) => e)`，settle 转 value；outcome 仍按 A4 记录制（controller/state-error/platform-error），未单一化断言
- **Files modified:** example/integration_test/stale_handle_test.dart（s2 段）
- **Verification:** analyze 零问题 + 集成双绿（五证据行含 in-flight-dispose StateError/state-error）
- **Committed in:** 01e1a8c（随 Task 1 提交）

---

**Total deviations:** 1 auto-fixed (1 test-side listener-window bug；授权修复回路本身经 gate 走满、非偏差——计划 fails_when 预设的停下汇报流程)
**Impact on plan:** 修复回路使 C-#6 的真实插件死亡面提前至本计划闭环（原属 33-07 之后才发现的风险）；产品改动面 = 单 Dart 文件的等待边界常量与注释，逐字按授权方案

## Issues Encountered
- 取证三路全盲（WER 双键 / comsvcs full+mini / FFI VEH+SIGABRT）曾使闭案一度无 dump 可依——以差分矩阵 + 静态读码收口；全弧线台账在 deferred-items.md
- comsvcs MiniDump 对健康进程也写不出文件（工具级静默阻断，疑 Defender/ASR）——本机后续取证需走 VS 调试器或 procdump（未安装）

## User Setup Required

None - no external service configuration required.（本机注册表残留两个 HKCU LocalDumps 键（flutter_tester.exe / mpv_kit_example.exe → .planning/tmp/dumps）与 `D:\mpv_kit\.planning\tmp\watchdog*.ps1` 脚本——诊断用，未获删除授权，留置待用户处置）

## Next Phase Readiness
- 33-05（X9 复现定性）前提就绪：本计划零触碰孤儿核路径；C5 helper-cell 的 ta.c:291 家族签名与本根因互证，定性时可直接引用 33-DECISIONS D3-ADDENDUM
- 33-06（文档门禁）：dispose no-op 行为变化、lease 语义、create-scale bound 的 CHANGELOG/README 面待其执行
- 33-07（托管取证与推送闸门）：stale_handle_test.dart 已被现役两腿显式携带——单次托管 run 产出两腿证据行；呈报项含 macOS shard 恢复（用户授权的 .github 决定）；LIFE-08 共享 ID 由最后一个声明方结算
- RESIDUAL (33-04)（sync dispose 入口在途向量）待用户未来裁决

## Self-Check: PASSED

- SUMMARY 文件在案（.planning/phases/33-life-c-6-method-channel/33-04-SUMMARY.md）
- 六个关键文件在案（integration 测试 / mpv.dart / controller 测试 / workflow / DECISIONS / deferred-items）
- 四个提交均为 HEAD 祖先（6bb69b9、01e1a8c、f67e60e、f98c3eb）
- commits 实测 = 4（rev-list 81a7b4c..f98c3eb）；零删除行；plan_head_before=81a7b4c / plan_head_after=f98c3eb

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
