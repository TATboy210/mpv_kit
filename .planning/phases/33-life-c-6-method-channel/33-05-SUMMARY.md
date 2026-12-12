---
phase: 33-life-c-6-method-channel
plan: 05
subsystem: reproduction-instrument
tags: [flutter-plugin, method-channel, hot-restart, orphan-core, wakeup-callback, fault-injection, recording-contract, X9, LIFE-09]

# Dependency graph
requires:
  - phase: 33-life-c-6-method-channel (33-02)
    provides: mpv_kit 全套件绿的真实 libmpv 测试前提（Dart 腿资源面）；33-DECISIONS §A D5（X9 复现流程裁定）与 RULING HOSTED-LEGS（two-shard 现状）
  - phase: 32-life-c-5-mpv-dispose
    provides: f2_repro 子进程 harness 与缓解阀先例、C5-FINDING 记录契约、32-DECISIONS §F2 缓解降级与检出力注记先例
provides:
  - `packages/mpv_kit/test/fixtures/x9_cell.dart`：X9 孤儿核细胞——一次性 helper isolate 内创建真实 Mpv（wakeup 随构造注册）、不 dispose 即退出（Isolate.run 协议强杀，isolate 亡而 core 存活）；idle 阴性对照 / playing 阳性探针（loadfile 2 s lavfi，8 s wakeup 触发窗口）；崩溃对话框缓解阀逐字安装（kernel32 SetErrorMode + ucrtbase _set_error_mode，守护式降级）
  - `packages/mpv_kit/test/x9_orphan_core_test.dart`：子进程逐细胞收割 harness（.timeout 有界 90 s/细胞，挂死 kill 记 kind=timeout）+ X9-PROBE {"schema":"x9-cell-1"} / X9-FINDING {"schema":"x9-finding-1"} 记录契约（键序即契约；细胞崩溃是数据点不是套件失败）
  - 33-DECISIONS §X9：本机采集结局表 + `- RULING X9: known-limitation` 裁定行（2026-12-12，用户原话「推荐」）
  - CONCERNS.md 已知限制条目（C-#6 相邻处置区、非缺陷行语义）+ research SUMMARY X9 行复现结论标注
affects: [33-06（文档门禁）、33-07（托管 two-shard 取证——CI Dart 腿将产出逐腿 X9-PROBE/FINDING 对照行）]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 6434    # chars/4 over the realized 25737-byte diff (estimate 30000; instrument reused f2/c5 harness shapes verbatim, no exploration overhead)
  tasks: 2
  commits: 2      # MEASURED: git rev-list --count 7553f70..9a17f74

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "孤儿核构造模式：Isolate.run 协议退出强杀 helper——自然返回会被泄漏的 wakeup NativeCallable 钉住（f2_cell f5 教训），强制退出才使 isolate 真死而 core 存活"
    - "细胞侧触发窗口模式：never-completed Completer.future + 单次 .timeout 有界停靠（S7 有界等待语义域）——收割零定时器守卫（Timer(/delayed(/retry: 计数 0）只约束 harness 侧"
    - "记录契约复用：X9-PROBE/X9-FINDING 键序即契约、崩溃/挂起如实入行不使套件失败（C5-FINDING 先例）；缓解降级注记（crt=unavailable）随采集表落盘"

key-files:
  created:
    - packages/mpv_kit/test/fixtures/x9_cell.dart
    - packages/mpv_kit/test/x9_orphan_core_test.dart
  modified:
    - .planning/phases/33-life-c-6-method-channel/33-DECISIONS.md
    - .planning/codebase/CONCERNS.md
    - .planning/research/SUMMARY.md

key-decisions:
  - "RULING X9: known-limitation——用户原话「推荐」（采纳执行器推荐项，2026-12-12）：阳性探针（EOF 在 isolate 亡后到达）本机存活 exit 0，与「孤儿 core=泄漏非释放」的 wontfix 定性一致；检出力边界（单平台单次采集，无可检出崩溃≠安全）随 CONCERNS 条目与 §X9 如实落盘"
  - "孤儿机制用 Isolate.run 强制退出：NativeCallable.listener 会钉住自然返回的 isolate（f5 教训），只有协议强杀能构造「isolate 真死 + wakeup 注册仍在」的孤儿面"
  - "细胞侧触发窗口 = never-completed Completer + 单次 .timeout（8 s > 2 s 媒体时长）——S7 有界等待语义域，无轮询无固定 sleep；计划防计时器守卫按文只测 harness 文件"
  - "LIFE-09 保持 Pending：与 33-07 共享（shared-ID 门 #2388——本计划不结算），REQUIREMENTS.md 零改动"

requirements-completed: []  # LIFE-09 shared with 33-07 (shared-ID gate #2388) — stays Pending until the last declaring plan has its SUMMARY

# Coverage metadata (#1602)
coverage:
  - id: T1
    description: "X9 复现仪器落地：子进程逐细胞孤儿构造（helper isolate 泄漏退出）+ 记录契约 + 本机单次采集——两细胞均存活 exit 0，套件绿，§X9 采集表可逐行追溯 x9-run1.log"
    requirement: "LIFE-09"
    verification:
      - kind: unit
        ref: "command: 静态门全链（缓解阀 grep、两 schema token ≥1、failure-injection tag、Timer(/delayed(/retry: 计数 0、产品与保护面零 diff、evidence 零入库）——一次通过"
        status: pass
      - kind: unit
        ref: "command: cd packages/mpv_kit && dart analyze --fatal-infos —— 零问题（一次 Rule 3 修复后）"
        status: pass
      - kind: unit
        ref: "command: cd packages/mpv_kit && dart test test/x9_orphan_core_test.dart → .planning/phases/33-life-c-6-method-channel/evidence/x9-run1.log —— All tests passed! + 2 行 X9-PROBE（单次采集，未重跑）"
        status: pass
    human_judgment: false
  - id: T2
    description: "X9 定性闸门：阻塞检查点呈报（结局/假设/同类画像/检出力边界/平台边界/分支后果）→ 用户裁定 known-limitation → RULING X9 行 + CONCERNS 已知限制条目 + SUMMARY X9 标注落盘；零缺陷登记、零产品 diff"
    requirement: "LIFE-09"
    verification:
      - kind: other
        ref: "command: 计划 Task 2 verify 全链（RULING 行三值集合+日期正则、零令牌明文负 grep、known-limitation 分支 CONCERNS/SUMMARY 分发门、evidence 零入库、产品零 diff）—— RULING OK (known-limitation)"
        status: pass
    human_judgment: true
    rationale: "X9 定性是计划显式的用户裁定检查点（gate=blocking）——本机证据（两细胞存活）+ 检出力边界由执行器呈报，定性结论（known-limitation）由用户裁定（原话「推荐」= 采纳执行器推荐项）后落盘"

# Metrics
duration: 17min
completed: 2026-12-12
status: complete
plan_head_before: 7553f70e87a55d5ba95eb24806dacbe1d7c0e885
plan_head_after: 9a17f74f0322cb58e2ca28069511ad8c40d16365
---

# Phase 33 Plan 05: X9 孤儿核复现定性（仪器 + 记录契约 + 用户裁定）Summary

**X9 复现仪器落地并单次采集（两细胞均存活 exit 0，无可检出 native 崩溃），阻塞检查点呈报后用户裁定 known-limitation（原话「推荐」）——RULING X9 + CONCERNS 已知限制条目 + research SUMMARY X9 标注落盘；零缺陷登记、零产品改动**

## Performance

- **Duration:** 17 min（单执行会话，含一次阻塞检查点等待）
- **Started:** 2026-12-12T09:31Z
- **Completed:** 2026-12-12T09:49Z（本地 17:49，docs 提交）
- **Tasks:** 2
- **Files modified:** 5（+377/-1：两个新测试文件 341 行、DECISIONS +31、CONCERNS +4、SUMMARY 标注 1 行改）

## Accomplishments
- Task 1：`x9_cell.dart` + `x9_orphan_core_test.dart` 落地——一次性 helper isolate 子进程细胞（Isolate.run 协议强杀构造「isolate 亡而 core 存活」的孤儿面；idle 阴性对照 / playing 阳性探针，2 s lavfi + 8 s wakeup 触发窗口），缓解阀逐字安装（kernel32 + ucrtbase，守护式降级），X9-PROBE/X9-FINDING 记录契约（键序即契约、崩溃是数据不是失败）
- 本机单次采集（不重跑）：两细胞均 `exitCode:0, orphanLeaked:true` 存活——EOF 在 isolate 亡后到达阳性探针、8 s 窗口内无可检出 native 失败；套件 `All tests passed!`；缓解降级如实注记（`crt=unavailable`，release ucrtbase 无调试导出——32-DECISIONS §F2 先例）
- 33-DECISIONS §X9 采集表落盘（逐行可追 x9-run1.log；本任务零裁定行）
- Task 2（阻塞检查点）：呈报两细胞结局 + 机制假设原文 + media-kit#1477 同类画像（CLAIMED）+ 检出力边界 + 平台边界 + 三分支后果；用户裁定 **known-limitation**（原话「推荐」，采纳执行器推荐项）→ `- RULING X9:` 行落盘 + CONCERNS 已知限制条目（C-#6 相邻处置区，**非缺陷行**）+ research SUMMARY X9 行复现结论标注
- 裁定双边界均未越：确认缺陷前零缺陷登记（Summary Risk Table 零新行）；修复通道随 known-limitation 裁定关闭——本计划零产品改动（防护门全链通过）

## Task Commits

Each task was committed atomically:

1. **Task 1: X9 复现仪器——子进程细胞 + 记录契约 + §X9 采集表** - `693a1f2` (test)
2. **Task 2: X9 定性裁定落盘（known-limitation 分支三文件）** - `9a17f74` (docs)

## Files Created/Modified
- `packages/mpv_kit/test/fixtures/x9_cell.dart`（NEW）- 两场景孤儿细胞 + 崩溃对话框缓解阀逐字（+209）
- `packages/mpv_kit/test/x9_orphan_core_test.dart`（NEW）- 子进程收割 harness + 记录契约（+132）
- `.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md` - §X9 采集表 + RULING X9 行（+31）
- `.planning/codebase/CONCERNS.md` - 已知限制小节 + X9 条目（+4）
- `.planning/research/SUMMARY.md` - X9 行复现结论标注（+1/-1）
- 本地证据 `.planning/phases/33-life-c-6-method-channel/evidence/x9-run1.log`（有意未跟踪、未加忽略规则）

## Verification
- 静态门全链一次通过（缓解阀 grep / 双 schema token / failure-injection tag / 零 Timer·delayed·retry / 产品与保护面零 diff / evidence 零入库）
- `dart analyze --fatal-infos` 零问题；采集 run 全绿（2 行 X9-PROBE，单次不重跑）
- Task 2 verify 全链 `RULING OK (known-limitation)`（三值集合+日期正则、零令牌明文、分支分发门、零产品 diff）
- 零 golden / 零 native / 零构建 / 零依赖改动；api_freeze 未触碰（零产品改动）

## Decisions Made
- 孤儿机制 = Isolate.run 强制退出（NativeCallable 钉住 isolate 的 f5 教训——自然返回不成孤儿）
- 细胞侧触发窗口 = never-completed Completer + 单次 .timeout（S7 有界等待；收割守卫只约束 harness）
- RULING X9: known-limitation（用户原话「推荐」）——登记走已知限制语义，非缺陷行
- LIFE-09 保持 Pending（与 33-07 共享，shared-ID 门；REQUIREMENTS.md 零改动）

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `Future.never()` 不存在于 dart:async**
- **Found during:** Task 1 首次 `dart analyze --fatal-infos`（error: new_with_undefined_constructor）
- **Issue:** 细胞侧触发窗口初稿用了不存在的 `Future<void>.never()` 构造
- **Fix:** 改为 never-completed `Completer<void>().future` + 单次 `.timeout`——同一有界停靠语义，分析器零问题
- **Files modified:** packages/mpv_kit/test/fixtures/x9_cell.dart
- **Verification:** analyze 零问题 + 采集 run 全绿
- **Committed in:** 693a1f2（随 Task 1 提交）

---

**Total deviations:** 1 auto-fixed（blocking，测试仪器自身一行；零产品影响）
**Impact on plan:** 无——修复在 Task 1 内闭环，门禁全链随该提交通过。

## Issues Encountered
- 无阻塞问题。缓解降级（crt=unavailable）为已知本机常态、按先例如实注记，不构成问题。

## User Setup Required

None - no external service configuration required.（本地证据 x9-run1.log 留在 evidence/ 未跟踪目录，按计划「本地不提交、不加忽略规则」）

## Next Phase Readiness
- 33-06（文档门禁）：已知限制的 CHANGELOG/README 面可引用 CONCERNS X9 条目与 §X9
- 33-07（托管取证与推送闸门）：native-verify.yml 的 Dart 测试腿将执行 x9_orphan_core_test.dart 并产出逐腿 X9-PROBE/FINDING 行——known-limitation 定性的跨平台对照输入；LIFE-09 由最后一个声明方（33-07）结算
- RESIDUAL (33-04)（sync dispose 入口在途向量）仍待用户未来裁决——与 X9 裁定互不影响（X9 只关联回调面）

## Self-Check: PASSED

- SUMMARY 文件在案（.planning/phases/33-life-c-6-method-channel/33-05-SUMMARY.md）
- 五个关键文件在案（两测试文件 / DECISIONS / CONCERNS / research SUMMARY）
- 两个提交均为 HEAD 祖先（693a1f2、9a17f74）
- commits 实测 = 2（rev-list 7553f70..9a17f74）；零删除；plan_head_before=7553f70 / plan_head_after=9a17f74

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
