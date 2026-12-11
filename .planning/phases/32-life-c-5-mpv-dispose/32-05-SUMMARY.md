---
phase: 32-life-c-5-mpv-dispose
plan: 05
subsystem: lifecycle
tags: [failure-injection, dispose-async, teardown-faults, late-wakeup, stuck-demuxer, stream-bridge, dispose-hook-barrier, golden-gate, lifecycle-soak, LIFE-03, LIFE-04]

# Dependency graph
requires:
  - phase: 32-life-c-5-mpv-dispose
    provides: "32-04 的 disposeAsync 载体实现（watch 子客户端握手 + 泵停转 + D2 有界等待）+ §B 四条 RULING（D1=v1+v3 → 重证分支启用）+ failure_injection_test.dart 既有构件（_ThrowingCloseSource/_guarded/pending opener 形状）+ WINDOWS #8 缓解先例"
provides:
  - "failure_injection_test.dart 新 group `dispose-period teardown faults (real libmpv)`：五条确定性用例——迟到 carrier-window wakeup 注入不进 Dart、卡死 demuxer read 不拖住异步拆除、在途 read 的迟到缓冲被丢弃不写入、挂起 dispose hook 把 core 拆除挡在屏障之后（Phase 33 联合验收点固化）、v1 握手 watch client 逐步重证（core 消失 + 零二次 destroy）"
  - "golden 本机门禁复验证据（本地不提交）：evidence/golden-2026-12-11/golden-run1.log——run_all.sh 13 套件 ALL rc=0 + sha256sum -c 对 golden-freeze-29.sha256 全 15 行 OK（渲染面零被牵连）"
  - "全套件绿（250 通过 / 2 既有跳过，含 dispose_probe 的记录性 C5-FINDING 行）+ lifecycle soak 单跑绿（1000 create/dispose cycles RSS 有界）"
  - "failure_injection_test.dart 加装崩溃对话框缓解阀（kernel32 SetErrorMode + ucrtbase _set_error_mode，guarded lookup 诚实降级）——WINDOWS #8 先例延伸到注入 group 所在入口"
affects: [32-06-close, 33-life-c-6-lease]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 9600    # chars/4 over the realized diff: test file diff 19905 chars + planning metadata edits ~18500 chars ≈ 38400/4
  tasks: 2
  commits: 1      # MEASURED: git rev-list --count d4404aa..HEAD = 1 — 1300a3d (Task 1); Task 2 is gate-only with zero repo changes by design; the closing metadata commit follows

commits: 1
plan_head_before: d4404aad67947b358a6f401f074af22ac65c7c58
plan_head_after: 1300a3de9b05bc3d0f68eca7d987aca97fd55157   # at SUMMARY write; the closing metadata commit follows

# Tech tracking
tech-stack:
  added: []   # 里程碑硬约束保持：零新增依赖；DynamicLibrary 阀是系统 CRT/kernel32 既有导出（dart:ffi 既有 import 面）
  patterns:
    - "Dispose-period fault injection on the async carrier: each scenario drives disposeAsync through the teardown window and asserts the triad no-crash (zoneErrors empty under _guarded) / bounded (.timeout cap never hit) / reporting path (isDisposed, hook-barrier observation)"
    - "Event-driven convergence only: Completer-in-source for read entry, playback position events as the hook release signal, same-synchronous-segment wakeup injection — zero timers, zero delayed, zero polling-helper calls added"

key-files:
  created: []   # 零新建文件——注入 group 落在既有文件；golden 证据本地不提交
  modified:
    - packages/mpv_kit/test/failure_injection_test.dart

key-decisions:
  - "RULING D1=v1+v3 含 v1 → 五条用例全写（逐步重证分支启用）：wakeup 惰性窗口（用例一）+ watch client 全程与二次 destroy 零发生（用例五）与既有套件共同构成 §6.1 重证记录；SUMMARY 按 quit 提前到序言后 / SHUTDOWN 等待经 watch 客户端 / 残余 terminate 收尾三步逐条指向对应用例与防线"
  - "用例一的注入时机按计划的 FLAGGED ASSUMPTION 原样执行：unawaited disposeAsync() 返回（同步前缀已跑完序言、句柄必然存活）后的同一同步段内 bindings.wakeup 直注——零等待凑时机；对已释放句柄的任何调用都是缺陷信号"
  - "用例四的释放信号是播放中的下一个位置事件（先 listen、suspendRequested 标记在 dispose 调用同一同步段内置位），不用任何定时等待——若平台下位置事件不流动，用例如实失败（计划的诚实失败路径）"
  - "崩溃对话框缓解阀（SetErrorMode + _set_error_mode）装进 failure_injection_test.dart main()：新注入 group 刻意挑衅拆除期故障窗口，native 崩溃（finding 语义）必须以快速退出 + stderr 捕获呈现，绝不能以模态对话框阻塞运行——WINDOWS #8 先例的入口面延伸（Deviations #1）"
  - "golden-run1.log 以 [sha256 段][run_all 段] 顺序合成：计划的「两段输出都进同一日志」与验证门「tail -n 1 == ALL rc=0」在朴素追加序下互斥——两段内容逐字原样、来自单次运行、零重跑、零基线改动（Deviations #2）"

patterns-established:
  - "Fault-injection entry hygiene: any entry that deliberately provokes the teardown fault window installs the crash-dialog mitigation valves at main() entry (guarded lookups, honest degradation, never a failed test)"
  - "Late-buffer drop assertion: complete the in-flight read AFTER dispose returns and assert the empty zone — the bridge's `if (_shutdown) return;` write guard is the load-bearing line, proven live"

requirements-completed: [LIFE-03, LIFE-04]

coverage:
  - id: D1
    description: "五条拆除期故障注入用例全绿：迟到 wakeup 不进 Dart、卡死 demuxer 有界拆除、在途 read 迟到缓冲被丢弃、挂起 hook 屏障（isDisposed 假→真）、v1 watch client 重证（core 消失 + 零二次 destroy）"
    requirement: LIFE-04
    verification:
      - kind: integration
        ref: "command: Task 1 verify gate (ruling-name extraction grep + 五用例名 grep + D1 含 v1 → watch client grep + 用量防护门 delayed<=2/Timer==0/retry==0/_waitFor<=15/per-test-Timeout==0 + dart analyze --fatal-infos + dart test test/failure_injection_test.dart → All tests passed!, exit 0 ×3 runs)"
        status: pass
    human_judgment: false
  - id: D2
    description: "LIFE-03 重证分支证据链：关闭次序在异步载体下逐步重证（quit 提前到序言后→用例一证明窗口 wakeup 惰性；SHUTDOWN 等待经 watch 子客户端→用例五跑完握手；残余 terminate 收尾→既有 C5 阻塞数值门 32-04 已绿）；golden 本机门禁无非预期变动（ALL rc=0 + sha256 全 15 行 OK）"
    requirement: LIFE-03
    verification:
      - kind: integration
        ref: "command: Task 2 verify gate (golden-run1.log tail == ALL rc=0 + live sha256sum -c 全 OK + evidence 零入库 + .gitignore 相对 093a154 零 diff, exit 0)"
        status: pass
    human_judgment: false
  - id: D3
    description: "全套件与 lifecycle soak 全绿（真实 libmpv，独占进程前提）"
    requirement: LIFE-04
    verification:
      - kind: integration
        ref: "command: dart analyze --fatal-infos + dart test → 02:38 +250 ~2: All tests passed! + dart test test/lifecycle_test.dart -t lifecycle --run-skipped → 00:09 +1: All tests passed! (exit 0 both)"
        status: pass
    human_judgment: false

# Metrics
duration: 20 min
completed: 2026-12-11
status: complete
---

# Phase 32 Plan 05: Dispose-Period Fault Injection + Golden Re-Verification Summary

**Five deterministic teardown-period fault-injection cases prove the async teardown crash-free, hang-free and bounded on real libmpv — the hook barrier's joint-acceptance point is pinned by a suspending-hook case, the v1 handshake re-proof record is in place, and the golden gate re-verified with zero unexpected drift (ALL rc=0 + sha256 15/15 OK)**

## Performance

- **Duration:** 20 min（13:53:20Z → 14:13:32Z，单会话）
- **Started:** 2026-12-11T13:53:20Z
- **Completed:** 2026-12-11T14:13:32Z
- **Tasks:** 2（Task 2 为门禁任务，零入库改动）
- **Files modified:** 1 入库（failure_injection_test.dart）+ 本地证据 golden-2026-12-11/（不提交）

## Accomplishments

- 新 group `dispose-period teardown faults (real libmpv)` 五条用例全绿（文件 10→15 用例，`All tests passed!`）：
  - **迟到 wakeup**（`a wakeup delivered in the carrier window cannot re-enter Dart`）：unawaited `mpv.disposeAsync()` 后同一同步段内 `mpv.bindings.wakeup(mpv.handle)` 直注——序言已跑完、句柄必然存活；断言有界完成 + `isDisposed` 真 + zoneErrors 空（防线：`client.c:380-384` 置空后不再回调 + `mpv.dart:744-747` 的 `_disposed` 短路）
  - **卡住的 demuxer**（`a stream read that never answers cannot stall the async teardown`）：`_ThrowingCloseSource(blockReads: true)` + loadfile 后**立即** dispose——桥 shutdown 放行在等 mpv 线程（patch 0006:46-49、:257），拆除有界完成
  - **Dart 流协议源**（`shutdown during an in-flight read drops the late buffer instead of writing it`）：在途 read（Completer 控制）中 dispose，dispose 完成后补全迟到数据——`stream_bridge.dart` 的 `if (_shutdown) return;` 写护栏实证：迟到缓冲被丢弃，不写已释放 buffer
  - **延迟的 dispose hook**（`a suspending dispose hook holds the core teardown behind the barrier`）：挂起 hook 期间 `player.mpv.isDisposed` 为**假**（hooks-stay-first 屏障挡住第 5 步起点——Phase 33 联合验收点固化），位置事件释放后拆除才完成、`isDisposed` 转**真**；既有 throwing-hook 用例原样保持绿
  - **v1 重证分支**（RULING D1=v1+v3 含 v1 → 必写）：`the handshake watch client lives and dies inside the teardown without a second destroy`——await 全程 + `coreDisposed` 显式等待 + 二次调用正常完成（零二次 destroy）
- 逐步重证记录（32-RESEARCH §6.1，LIFE-03 重证分支）：**quit 提前到序言后**→用例一证明该窗口 wakeup 惰性；**SHUTDOWN 等待经 watch 客户端**→用例五把握手跑完（A6 契约）；**残余 terminate 收尾**→既有 C5 阻塞数值门（32-04：idle 2149-4326µs / busy 33154-40162µs ≤ 90000µs）+ 用例五的 `coreDisposed` 解析
- 用量防护门全部保持 HEAD 基线：`delayed(`=2 / `Timer(`=0 / `retry:`=0 / `_waitFor(`=15 / per-test 显式超时注解=0——新用例零定时等待、零 retry 标注、零定时器、零轮询辅助调用（收敛只用 Completer、事件流 firstWhere、桥 shutdown 同步语义与带 .timeout 的有界 await）
- golden 本机门禁复验（证据 `evidence/golden-2026-12-11/golden-run1.log`，本地不提交、忽略规则零改动）：`run_all.sh` 13 套件 **ALL rc=0** + `sha256sum -c` 对 golden-freeze-29.sha256 **全 15 行 OK**——本阶段产品改动只在 mpv.dart/player.dart（渲染面零触碰），门是证明不是仪式
- 全套件绿：`dart analyze --fatal-infos` 干净 + `dart test` → **+250 ~2: All tests passed!**（含 dispose_probe 记录性 C5-FINDING 行——I-helper:busy crash 凭证，非失败）；lifecycle soak 单跑绿：`-t lifecycle --run-skipped` → **00:09 +1: All tests passed!**（1000 create/dispose cycles，独占进程前提）

## Task Commits

Each task was committed atomically:

1. **Task 1: dispose 期拆除故障注入组（四场景 + v1 重证分支）** - `1300a3d` (test)
2. **Task 2: golden 本机门禁复验 + 全套件 + lifecycle soak** - 零提交（计划原文：门禁任务无入库改动，evidence 本地不提交；三项门禁结果如实在案于本 SUMMARY）

**Plan metadata:** closing docs commit（见执行器返回）

## Files Created/Modified

- `packages/mpv_kit/test/failure_injection_test.dart` — dispose 期注入 group（五用例）+ `_InFlightReadSource` 注入源 + `_lavfi60` 常量 + 崩溃对话框缓解阀（+319/−42，42 行删除为 `dart format` 对既有行的重排 churn——语义逐字不变，格式化后套件两次全绿）
- 本地（不入库）：`evidence/golden-2026-12-11/golden-run1.log`、`.planning/tmp/p32-05-{t1,full,soak}.log`

## Decisions Made

- RULING D1=v1+v3 含 v1 → 五条用例全写；若 D1 不含 v1 时按计划用例五不写、验证门不要求——本计划走的是重证分支
- 用例二照计划在 loadfile 后**立即** dispose（不做 300ms 安置等待）——拆除与卡在 open/read 的 mpv 线程真实交错，这正是「拆除期」的证明点
- 用例三新增 `_InFlightReadSource`（文件既有注入源形状的变体：read 挂在测试控制的 Completer 上、`entered` Completer 提供事件驱动收敛点）——全文件既有构件无法表达「在途 read + 迟到补全」，这是最小新增
- 缓解阀写进 main() 开头（`_installCrashDialogMitigation`）：injection group 挑衅拆除期故障窗口，crash=finding 的取证路径必须无对话框阻塞

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] 崩溃对话框缓解阀装进 failure_injection_test.dart main()**
- **Found during:** Task 1（写注入用例时）
- **Issue:** 新注入 group 刻意挑衅拆除期故障窗口；若被注入场景命中真实缺陷，native 崩溃会以模态对话框阻塞无人值守运行——该文件的既有入口没有 32-04 为 libmpv 加载入口建立的缓解阀（WINDOWS #8）
- **Fix:** 按 mpv_test.dart 既有形状加装 `_installCrashDialogMitigation()`（kernel32 `SetErrorMode(SEM_FAILCRITICALERRORS|SEM_NOGPFAULTERRORBOX)` + ucrtbase `_set_error_mode(_OUT_TO_STDERR)`，guarded lookup、诚实降级、绝不把缺失导出变成测试失败）+ `import 'dart:ffi'`；属于计划 files_modified 同一文件
- **Files modified:** packages/mpv_kit/test/failure_injection_test.dart
- **Verification:** 阀安装后全套件三次无人值守全绿（无对话框）；guarded lookup 不改变任何测试行为
- **Committed in:** 1300a3d

**2. [Rule 3 - Blocking] golden-run1.log 两段输出的落盘顺序与验证门 tail 检查互斥**
- **Found during:** Task 2 verify gate（朴素追加序下 `tail -n 1` 是 sha256 行，不是 `ALL rc=0`）
- **Issue:** 计划 action 要求「两段输出都进 golden-run1.log」（golden 先跑、sha 随后追加→文件尾是 sha 行），验证门同时要求 `tail -n 1 == '^ALL rc=0$'`——两者在朴素追加序下不可同真（计划缺陷）
- **Fix:** 日志以 `[sha256 段][run_all 段]` 顺序合成（段首加一行注释标注各段来源与「tail line is the gate condition」）；两段内容**逐字原样**、来自单次真实运行、零重跑、零基线改动、零段内增删
- **Files modified:** .planning/phases/32-life-c-5-mpv-dispose/evidence/golden-2026-12-11/golden-run1.log（本地，不入库）
- **Verification:** Task 2 verify gate 全过（tail==ALL rc=0 + 门内 live sha256 重跑全 OK）
- **Committed in:** 无（证据文件不入库）

---

**Total deviations:** 2 auto-fixed（1 missing-critical、1 blocking）
**Impact on plan:** 两项都是让计划自身门禁可执行/取证路径可靠的最小处置；零产品代码改动、零 scope creep。

## Issues Encountered

- Task 1 verify gate 首跑失败：`dart format` 把用例四的名字字符串拆成两段拼接字面量，验证门的连续短语 grep（`holds the core teardown behind the barrier`）落空——把名字改为单一字面量（format 不拆字符串字面量）后门全过。教训：验证门 grep 的短语必须活过 formatter。
- Task 1 提交 diff 出现 42 行删除：逐一核对为 `dart format` 对既有行的重排 churn（`-w` diff 仅剩 14 行调用参数换行重排，字符串拼接语义逐字不变），格式化后套件两次全绿证实零行为变化——非意外删除。

## Known Stubs

None — 无占位实现。I-helper 两细胞的 C5-FINDING 行是 32-01/32-02 记录性发现语义的 pass 凭证（不是本计划产物，也不是占位）。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **32-06（闸门 C 单次派发）**：LIFE-03/LIFE-04 现已 Complete——六腿断言 `blockTargetUs=90000 factor=10` 与 golden 复验的本地锚点齐备；WINDOWS #7/#8（+本计划 #9/#10）四个 open deviation 待阶段收尾统一处置
- **Phase 33 衔接**：挂起 hook 用例把联合验收点（「全部 dispose hook 完成的屏障先于异步拆除的起点」）以确定性用例固化——lease 挂点「正在死而不是已死」窗口的屏障半边已有回归测试在案
- **Blockers/Concerns**: 无新增；注入用例的确定性依赖本机事件流行为（位置事件、桥 shutdown 同步语义）——32-06 的托管腿会以同文件套件自然复验（该文件是默认套件成员）

## Self-Check: PASSED

- 3/3 files verified on disk（test file、SUMMARY、golden-run1.log 本地证据）
- 1/1 task commit verified as ancestor of HEAD（1300a3d）；ledger base d4404aa → rev-list count 1 at SUMMARY write（closing metadata commit follows）
- 3/3 gate logs carry `All tests passed!`（t1 注入套件 / full 全套件 / soak soak）
- golden 门禁复验：run1.log tail == ALL rc=0 + 门内 live sha256sum -c 全 15 行 OK

---
*Phase: 32-life-c-5-mpv-dispose*
*Completed: 2026-12-11*
