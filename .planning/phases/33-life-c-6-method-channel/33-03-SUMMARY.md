---
phase: 33-life-c-6-method-channel
plan: 03
subsystem: native-plugin
tags: [flutter-plugin, method-channel, win32, linux, macos, cpp, objc, bad_args, dispose, LIFE-08]

# Dependency graph
requires:
  - phase: 33-life-c-6-method-channel (33-01/33-02)
    provides: lease 原语（handle_lease.dart）+ controller 通道覆盖；33-DECISIONS §A 的 D4 行（zero-handle=bad_args message="symbols/handle"，守卫文本的唯一依据）
provides:
  - Windows 零句柄守卫：`ToInt(*handle) == 0` → `bad_args` "symbols/handle"，落点 ToInt 归一（:44）之后、首个 reinterpret_cast（:355）之前，与 Linux :305-308 / macOS :327 逐字同码同文
  - 三平台 dispose 豁免（闸门错误分支内、仅 dispose）：unknown/stale textureId → Success 干净 no-op；setSize/setIccProfile/stats/debugFrameProbe 的 no_texture 保持
  - 三处插件文件头通道契约注释只增行（`unknown/stale textureId -> Success (clean no-op, LIFE-08)`）
affects: [33-04（真实插件 integration 行为证明：零句柄 bad_args + dispose no-op）、33-06（通道契约文档）、33-07（Linux/macOS 编译与托管三平台腿）]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 1077      # chars/4 over the realized 4308-byte diff of the three product files
  tasks: 2
  commits: 2        # MEASURED: git rev-list --count 4f97be6..4217317

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "零检查落点模式：归一函数之后、指针 cast 之前（ToInt(*handle) == 0 复用既有 bad_args 词汇，逐字同文）"
    - "闸门豁免模式：共用 instances_ 查找闸门的错误分支内加方法名先行分支（仅 dispose），其余方法语义不变"

key-files:
  created: []
  modified:
    - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
    - packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc
    - packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm

key-decisions:
  - "Task 2 验证门的 Windows 防护锚点由计划字面的 7fcc4ed 修正为 Task 1 完成态提交 5321793（Rule 3：字面命令在 Task 1 落地后必然非零、永不满足；fails_when 与验收准则明示真实意图是「相对 Task 1 完成态零 diff」）"
  - "豁免/守卫注释含 em dash（—）：Windows 文件 :184-185 已有同类注释先例，MSVC 本机编译门全绿实证零风险"
  - "LIFE-08 保持 Pending（共享 ID 门）：33-04 与 33-07 也声明 LIFE-08，全部声明方 SUMMARY 在案前不标 Complete"

patterns-established:
  - "三平台统一拒绝模式：Windows 新守卫与 Linux `if (!handle)` / macOS `handle.longLongValue == 0` 到达形态一致（bad_args + \"symbols/handle\"）"
  - "dispose no-op 语义注释形状：守卫行尾 `// unknown/stale textureId: clean no-op (LIFE-08) — unknown/stale textureId -> Success` + 文件头契约行，三平台同构"

requirements-completed: []  # LIFE-08 shared with 33-04/33-07 (shared-ID gate #2388) — stays Pending until all declaring plans have SUMMARYs

# Coverage metadata (#1602)
coverage:
  - id: D1
    description: "Windows 零句柄守卫落地：ToInt(*handle) == 0 恰 1 处、ToInt 定义之后首个 cast 之前、bad_args \"symbols/handle\" 逐字同文恰 2 处、本机 flutter build windows --debug 通过"
    requirement: "LIFE-08"
    verification:
      - kind: other
        ref: "command: 计划 Task 1 verify 结构门全链（grep 计数 + 次序门 TI=44 < Z=331 < RC=355 + mpv_api.h 对 7fcc4ed 零 diff）"
        status: pass
      - kind: integration
        ref: "command: cd example && flutter build windows --debug（日志 .planning/tmp/p33-03-t1-build.log 本地）"
        status: pass
    human_judgment: false
  - id: D2
    description: "三平台 dispose 豁免的结构落地（闸门错误分支内仅 dispose → Success；setSize/setIccProfile/stats/debugFrameProbe 的 no_texture 保持 1；Linux respond_success=5、macos isEqualToString:@\"dispose\"=2、两平台既有零检查在案）——行为证明归 33-04（计划设计的分层归属）"
    requirement: "LIFE-08"
    verification:
      - kind: other
        ref: "command: 计划 Task 2 verify 结构门（grep 计数三平台 + windows 插件对 Task 1 提交 5321793 零 diff）"
        status: pass
    human_judgment: false
  - id: D3
    description: "通道契约注释只增：三处插件文件头在既有 dispose 行之后各追加一行 unknown/stale textureId -> Success (clean no-op, LIFE-08)，既有行零改动"
    requirement: "LIFE-08"
    verification:
      - kind: other
        ref: "command: grep -l 三文件各 1 行 + 各文件 unknown/stale textureId 恰 2 行（守卫注释 + 契约注释）+ git diff 逐行复核零删除"
        status: pass
    human_judgment: false
  - id: D4
    description: "Linux/macOS 的编译证明与三平台端到端行为证明（零句柄 bad_args 与 dispose no-op 的真实插件证据）"
    verification: []
    human_judgment: true
    rationale: "Linux/macOS 本机不可编译——计划设计的诚实边界（Task 2 action c）；编译与行为证明由 33-04 的真实插件 integration（无 mock，三平台腿）与 33-07 的托管 run 承载，本计划不宣称三平台已验证"

# Metrics
duration: 15min
completed: 2026-12-12
status: complete
plan_head_before: 4f97be674aea87878e24f80817d56ffb419391e9
plan_head_after: 4217317df01542a754122df3eae6ff41a602bc08
---

# Phase 33 Plan 03: Windows 零句柄 bad_args 补齐 + 三平台 dispose 豁免 + 契约注释 Summary

**Windows 入口补齐与 Linux/macOS 逐字同码同文的零句柄守卫（ToInt 归一后、cast 前），三平台闸门同形豁免 dispose（unknown/stale id → 干净 no-op），通道契约注释只增，Windows 本机编译门全绿**

## Performance

- **Duration:** 15 min
- **Started:** 2026-12-12T07:40Z
- **Completed:** 2026-12-12T07:50Z
- **Tasks:** 2
- **Files modified:** 3（+17/-1 行：windows +5/-1、linux +6/-0、macos +6/-0）

## Accomplishments
- Windows 零句柄检查补齐（LIFE-08 前半，D4）：`if (ToInt(*handle) == 0) return result->Error("bad_args", "symbols/handle");` 落在 :327 presence 检查之后、:328 addrs 之前，`ToInt` 本身零改动；同检查捕获非 int 变体（String/null/bool 经 ToInt 静默归 0）——与 Linux :305-308 / macOS :326-330 逐字同码同文，次序门实测 ToInt@44 < 守卫@331 < cast@355
- 三平台 dispose 豁免（LIFE-08 后半）：共用 `instances_` 闸门的「查无此 id」错误分支内加 dispose 先行分支——Windows `if (m == "dispose") return result->Success();`、Linux `fl_method_call_respond_success(call, nullptr, nullptr); return;`、macOS `result(nil); return;`；setSize/setIccProfile/stats/debugFrameProbe 的 `no_texture` 三平台计数保持 1（结构证明非 dispose 路径未动）；dispose 命中 id 的既有主体零触碰
- 通道契约注释只增：三处文件头在既有 `//   dispose {textureId: int}` 行之后各追加一行 `unknown/stale textureId -> Success (clean no-op, LIFE-08)`（既有注释行一个字符未动，git diff 零删除行复核）
- 防护面零触碰：`git diff --quiet 7fcc4ed -- packages/mpv_kit_video/src/mpv_api.h` 退出 0（符号守卫/bad_symbols 路径零改动）；ToInt/IntArg 归一规则零改动；陈旧非零地址零新增 native 校验（用户裁定不重开）
- Windows 本机编译门：`cd example && flutter build windows --debug` 通过（BUILD OK，日志 `.planning/tmp/p33-03-t1-build.log` 本地）

## Task Commits

Each task was committed atomically:

1. **Task 1: Windows 零句柄检查（ToInt 归一后、cast 前）+ dispose 豁免 + 契约注释 + 本机编译门** - `5321793` (fix)
2. **Task 2: Linux + macOS dispose 豁免 + 契约注释只增（零检查已有）** - `4217317` (fix)

**Plan metadata:** (见最终 docs 提交)

## Files Created/Modified
- `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` - 零句柄守卫 + dispose 豁免 + 文件头契约注释行（+5/-1）
- `packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc` - dispose 豁免（闸门内）+ 文件头契约注释行（+6/-0，已有零检查 :305-308 零触碰）
- `packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm` - dispose 豁免（`!texture` 分支内）+ 文件头契约注释行（+6/-0，已有零检查 :327 零触碰）

## Decisions Made
- 守卫文本从 33-DECISIONS §A D4 行提取核对（`message="symbols/handle"`），不硬编码记忆——precondition grep 在案
- 豁免/守卫注释按计划原文含 em dash（—）——Windows 文件 :184-185 已有同类注释且构建历史绿，本机编译门再次实证
- LIFE-08 未标 Complete：共享 ID 门（33-04/33-07 同声明该 ID 且无 SUMMARY），REQUIREMENTS.md 本计划零改动

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Task 2 验证门的 Windows 防护锚点修正（7fcc4ed → Task 1 提交 5321793）**
- **Found during:** Task 2（验证命令评估时）
- **Issue:** 计划 Task 2 verify 的 `git diff --quiet 7fcc4ed -- packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` 在 Task 1 落地后必然非零退出（工作树已含 Task 1 的 +5/-1 改动）——按字面执行该门**永不满足**，计划不可执行；而 fails_when 与验收准则明示真实意图是「Windows 插件相对 **Task 1 完成态**零 diff（Task 2 不触碰 Task 1 成果）」，7fcc4ed 锚点只是计划编写/验证时（Task 1 之前）的当时基线
- **Fix:** 锚点改为 Task 1 完成态提交 `5321793`（`git diff --quiet 5321793 -- windows 插件`），防护语义与计划意图逐字一致；其余全部子句按计划原文执行并全绿
- **Files modified:** 无产品文件改动（仅验证命令的锚点参数）
- **Verification:** 修正后 Task 2 结构门 STRUCT OK 全链通过；windows 插件相对 5321793 零 diff 在案
- **Committed in:** 4217317（随 Task 2 提交验证；已登记 WINDOWS.md #13，planner 下次修订批准或改形）

---

**Total deviations:** 1 auto-fixed (1 blocking anchor correction)
**Impact on plan:** 验证命令锚点修正使计划可执行且防护意图保持；产品代码面零偏差——三平台 diff 与计划 prescribed 形状逐字一致

## Issues Encountered
None——两任务的全部 verify 门一次通过（Task 1 结构门 + 编译门、Task 2 结构门各一次跑绿，零重试）

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- 33-04 的 integration 行为证明的前提已就位：三平台 native 守卫与豁免形状在案（`ToInt(*handle) == 0` → bad_args、dispose unknown id → Success）
- 诚实边界（计划 verbatim）：本计划是结构层——零句柄 bad_args 与 dispose no-op 的行为证据在 33-04（integration 无 mock）与 33-07（托管三平台腿）；Linux/macOS 编译由 33-07 托管腿承载，不得宣称三平台已验证
- golden 渲染面零牵连由 33-06 的本地门禁复验收口（本计划改动面只有插件入口参数校验分支与契约注释，渲染路径零触碰）
- LIFE-08 保持 Pending：33-04/33-07 同声明，全部 SUMMARY 在案后由最后一个声明方经共享 ID 门结算

## Self-Check: PASSED

- SUMMARY 文件在案（.planning/phases/33-life-c-6-method-channel/33-03-SUMMARY.md）
- 三个产品文件在案（windows/linux/macos 插件）
- 两个任务提交均为 HEAD 祖先（5321793、4217317）
- commits 实测 = 2（rev-list 4f97be6..4217317）

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
