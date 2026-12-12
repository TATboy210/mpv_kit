---
phase: 33-life-c-6-method-channel
plan: 02
subsystem: lifecycle
tags: [handle-lease, controlled-reply, create-exits, dispose-matrix, joint-acceptance, lease-probe, LIFE-07, c6]

# Dependency graph
requires:
  - phase: 33-life-c-6-method-channel (33-01)
    provides: "MpvCreateLease 原语（acquire/release/waitIdle/outstanding，经 barrel 导出）、create 两点接线（acquire 先于 invoke、release 覆盖出口 1-5）、dispose 两入口检查点（disposeAsync 序言后有界等待 / dispose 序言后上报续行）、controller_channel_test.dart :130-151 受控回包先例"
provides:
  - "controller_channel_test.dart 新 group `create lease lifecycle (controlled reply)`：五出口租约归零（Nyquist 每出口一布尔）+ 两种 dispose 先后交错（wait-satisfied / discard-and-report），每用例一行 LEASE-PROBE {\"schema\":\"lease-exit-1\"} 证据"
  - "handle_lease_test.dart 新 group `create lease x teardown entries (real libmpv)`：D3 两入口 × 租约状态矩阵四用例（wait-then-proceed / discard-and-report / sync-report-proceed / player-barrier-lease），每用例一行 LEASE-PROBE {\"schema\":\"lease-entry-1\"} 证据"
  - "[Rule 2, 用户授权] handle_lease.dart waitIdle 改为 async 载体——修复 33-01 的具化类型陷阱（Future.wait 的 Future<List<void>> 藏在 Future<void> 签名下，使 disposeAsync 的 .timeout(onTimeout:) 在每个非空快照上抛 TypeError）+ 专用回归故障测试"
  - "33-01 Task 3 覆盖缺口闭合：mpv.dart 改动后未重跑的通道套件已由本计划三门禁复跑（既有 mid-create 用例回归已被抓住并修复）"
affects: [33-03-native-zero-handle, 33-04-integration, 33-07-hosted-evidence]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
# Same estimateTokens scale (chars/4 over the realized diff), never a harness token count.
actuals:
  tokens: 10739    # chars/4 over git diff 8b71fa9..HEAD -- packages/ = 42958 chars (3 files, 677+/195-)
  tasks: 2
  commits: 4       # MEASURED: git rev-list --count 8b71fa919712e5a99b5ace80b91af9b89822eda9..HEAD = 4

commits: 4         # breakdown: 2× 33-02 (78e2033, c73aa9f) + 2× 32-03 docs backfills (0bede66, 244098c) that landed on the branch during the checkpoint halt — the two 33-02 task commits are this plan's
plan_head_before: 8b71fa919712e5a99b5ace80b91af9b89822eda9
plan_head_after: c73aa9f99990a1b8f45ec0dddf4eb04b367880db   # at SUMMARY write; closing metadata commit follows

# Tech tracking
tech-stack:
  added: []   # 里程碑硬约束保持：零新增依赖；jsonEncode/Completer/pumpEventQueue 全为既有 SDK 与 flutter_test 设施
  patterns:
    - "Controlled-reply determinism upgrade: expectLater attached BEFORE the gate release, so the create's typed failure never sits unlistened across the disposed-wait's event turns (no unhandled zone error)"
    - "Pump-to-park determinism: pumpEventQueue() between player.dispose() and the gate release parks the teardown at the lease wait, making the plan's 「此刻 mpv 已序言」 premise true without timed waits"
    - "Reified-type pin: runtime-type vs runtime-type comparison against a reference async carrier (the VM does not equate a void type literal with a runtimeType — probed)"

key-files:
  created: []
  modified:
    - packages/mpv_kit_video/test/controller_channel_test.dart
    - packages/mpv_kit/test/handle_lease_test.dart
    - packages/mpv_kit/lib/src/core/handle_lease.dart   # Rule 2 fix (user-authorized), 33-01 file

key-decisions:
  - "checkpoint 裁定（用户，Option A）：33-01 waitIdle 缺陷在原语上修复——async 载体使具化类型成为真 Future<void>，签名/快照语义/dartdoc 永不抛语义零变化；修复 + 回归故障测试 + Task 1 测试按红→绿完成合并为 Task 1 提交（orchestrator 指令，33-02 提交信息，回归归因入提交体）"
  - "具化类型断言用 runtime-type 对 runtime-type 比较：实测 (async fn)().runtimeType == Future<void> 为 false（void 类型字面量与 runtimeType 不相等），而同具化实例的两个 runtimeType 相等——探针脚本 .planning/tmp/p33-02-typecheck.dart"
  - "用例六的确定性两件套：expectEarlier-attach（expectLater 先于 gate 放行挂监听，杜绝 unhandled zone error 窗口）+ pumpEventQueue 排空（teardown 确定性停泊在租约等待，先于放行）——均为零定时等待设备（pumpEventQueue 是文件既有排空惯例）"

patterns-established:
  - "LEASE-PROBE evidence rows: lease-exit-1 (schema,exit,outstanding,os) and lease-entry-1 (schema,entry,scenario,os) — key order is the contract, compact token comment in source for CI greps (32-04 Deviation #3 lesson)"
  - "D3 matrix case names are the behavior enum: wait-then-proceed / discard-and-report / sync-report-proceed / player-barrier-lease"

requirements-completed: [LIFE-07]

# Coverage metadata (#1602) — one entry per shipped deliverable.
coverage:
  - id: D1
    description: "controller_channel_test.dart group `create lease lifecycle (controlled reply)`：五出口（success/assembly/protocol/native-error/channel）各一条租约归零用例 + 两种 dispose 先后（wait-satisfied/discard-and-report）终局于 StateError，7 行 LEASE-PROBE lease-exit-1 证据"
    requirement: LIFE-07
    verification:
      - kind: integration
        ref: "command: Task 1 verify gate（group 名 + 源 token ≥7 + outstanding/MissingPluginException/StateError grep + 产品零触碰 + 用量门 delayed≤2/Timer=0/retry=0 + flutter analyze --fatal-infos + flutter test 33/33 全绿 + 日志 ≥7 行 lease-exit-1）"
        status: pass
    human_judgment: false
  - id: D2
    description: "handle_lease_test.dart group `create lease x teardown entries (real libmpv)`：D3 矩阵四用例（disposeAsync wait-then-proceed / disposeAsync discard-and-report / sync dispose report-and-proceed / Player 级 player-barrier-lease 联合验收），4 行 LEASE-PROBE lease-entry-1 证据，真实 libmpv"
    requirement: LIFE-07
    verification:
      - kind: unit
        ref: "command: Task 2 verify gate（group 名 + 四 scenario 名 + 源 token ≥4 + coreDisposed + 用量门 Timer/delayed/retry/sleep 全 0 + 产品 lib 零 diff + dart analyze --fatal-infos + dart test 9/9 全绿 + 日志 ≥4 行 lease-entry-1）"
        status: pass
    human_judgment: false
  - id: D3
    description: "[Rule 2, 用户授权] waitIdle async 载体修复（具化类型陷阱）+ 回归故障测试（runtime-type 双向 pin + 非空快照上的逐字 .timeout(onTimeout:) 形状）"
    requirement: LIFE-07
    verification:
      - kind: unit
        ref: "tests/packages/mpv_kit/test/handle_lease_test.dart#waitIdle reifies as Future<void> — the D3 bound cannot TypeError（红：修复前 TypeError 日志 .planning/tmp/p33-02-t1.log 首跑 + 最小复现 .planning/tmp/p33-02-repro.dart；绿：handle_lease_test 9/9）"
        status: pass
    human_judgment: false
  - id: D4
    description: "33-01 Task 3 覆盖缺口闭合：两包全套件在最终树复跑（mpv_kit dart test +259 ~2、mpv_kit_video flutter test +91 全绿，analyzer 双清）——mpv.dart 改动后未重跑的通道套件缺口由此闭合"
    requirement: LIFE-07
    verification:
      - kind: unit
        ref: "command: 全套件 sweep（.planning/tmp/p33-02-t2-full-kit.log + p33-02-t2-full-video.log，两包 analyzer --fatal-infos 干净）"
        status: pass
    human_judgment: false

# Metrics
duration: 3 sessions (checkpoint halt + authorization + completion)
completed: 2026-12-12
status: complete
---

# Phase 33 Plan 02: Controlled-Reply Exit Coverage + mpv-Layer Dispose × Lease Matrix + Player-Level Joint Acceptance Summary

**五出口租约归零与两种 dispose 交错在受控回包下全部有确定性证据、D3 两入口 × 租约状态矩阵与 Player 级联合验收（hook 先于拆除、destroy 后于租约清零）在真实 libmpv 上固化——证明层同时抓住并（经用户授权）修复了 33-01 的 waitIdle 具化类型陷阱，33-01 Task 3 的通道套件覆盖缺口闭合**

## Performance

- **Duration:** 3 sessions（07:15Z 红态首跑 + 检查点停报；用户裁定 Option A 后续跑至收口）
- **Started:** 2026-12-12T07:15:20Z
- **Completed:** 2026-12-12
- **Tasks:** 2（Task 1 含授权修复插段）
- **Files modified:** 3（Task 1 提交含 3 文件；Task 2 提交含 1 文件）

## Accomplishments

- `controller_channel_test.dart` 新 group `create lease lifecycle (controlled reply)`：出口 1-5 各一条租约归零用例（成功返回 / 装配失败 `_rollback` 通道 dispose 恰 1 次 + 同步 dispose 上报续行交错 / 四畸形形状循环 render_init / `bad_args` "symbols/handle" 原样穿透 / MissingPluginException 通道级失败）+ 用例六（放行在 dispose 完成前，租约等待被清租约满足）与用例七（放行在 120000µs bound 超时后，弃置上报，新 create 于 `_applyShaderCacheDir` 处 StateError 先于 acquire 与通道）——每条断言 `MpvCreateLease.outstanding` 为 0 并打印 `LEASE-PROBE {"schema":"lease-exit-1",…,"outstanding":0}`（键序即契约、紧凑 token 注释进源码 8 处）
- `handle_lease_test.dart` 新 group `create lease x teardown entries (real libmpv)`：用例一 disposeAsync × wait-then-proceed（同步段内 release，三元组断言：不崩/有界/coreDisposed 完成）；用例二 disposeAsync × discard-and-report（对被测 bound 自身的时间性等待——全矩阵唯一一处）；用例三同步 dispose × report-and-proceed（isDisposed 立即为真、租约不因拆除自动清零、release 后归零）；用例四 Player 级联合验收（挂起 hook × 在途租约：挂起期间 isDisposed 为假 + outstanding 为 1，位置事件释放后同一同步段清租约，次序证据 hook 完成 → 租约清零 → 序言/拆除 → 完成）——4 行 `LEASE-PROBE {"schema":"lease-entry-1"}`（源码 5 处紧凑 token）
- **[Rule 2, 用户授权 Option A] waitIdle 具化类型陷阱修复**：`handle_lease.dart` waitIdle 改为 `async` 函数（`await Future.wait(…)` 后返回）——修复前非空快照返回 `Future<List<void>>`（`Future.wait` 具化类型）藏在 `Future<void>` 签名下，`mpv.dart:350` 的 `.timeout(onTimeout:)` 在调用时刻即抛 `TypeError: type '() => Null' is not a subtype of type '(() => FutureOr<List<void>>)?' of 'onTimeout'`；修复后具化类型为真 `Future<void>`，签名/快照语义/dartdoc 永不抛语义零变化，dartdoc 追加装载体理由段。回归故障测试双向 pin：runtime-type 对参考 async 载体相等 + 对 `Future.wait` 载体不等 + 非空快照上逐字 `.timeout(onTimeout: () {})` 形状完成
- 全门禁绿：Task 1 verify 门一次通过（33/33、7 证据行、产品零触碰、用量门 delayed=2/Timer=0/retry=0）；Task 2 verify 门一次通过（9/9、4 证据行、用量门 Timer/delayed/retry/sleep 全 0、产品 lib 零 diff）；两包 analyzer --fatal-infos 干净 + 全套件 `+259 ~2` / `+91` 全绿

## Task Commits

Each task was committed atomically:

1. **Task 1: 出口覆盖 group（受控回包）+ waitIdle 修复（Rule 2, 授权）+ 回归故障测试** - `78e2033` (test；合并提交 per orchestrator 裁定：红→绿完成单元，回归归因入提交体)
2. **Task 2: mpv 层 D3 矩阵（真实 libmpv）+ Player 级联合验收** - `c73aa9f` (test)

**Plan metadata:** closing docs commit（见执行器返回）

## TDD Compliance

- **RED（先红）**：Task 1 首跑（`78e2033` 之前）暴露 33-01 产品缺陷——3 处 [E]（既有 mid-create 用例 + 用例六/七），失败原因为 `TypeError: type '() => Null' is not a subtype of type '(() => FutureOr<List<void>>)?' of 'onTimeout'`，逐字最小复现 `.planning/tmp/p33-02-repro.dart`（`runtime type: Future<List<void>>`）；原样日志 `.planning/tmp/p33-02-t1.log`（本地不入库）。**GREEN**：修复 + 回归测试 + 用例组同提交（`78e2033`），三门禁全绿。**REFACTOR**：无独立重构提交（回归测试断言经探针修正一次——`runtimeType == Future<void>` 字面量比较在 VM 上恒 false，改为 runtime-type 对 runtime-type，探针 `.planning/tmp/p33-02-typecheck.dart` 留档）。
- Task 2 非独立红→绿计划任务（矩阵用例针对已修复行为），门禁一次通过。

## Files Created/Modified

- `packages/mpv_kit_video/test/controller_channel_test.dart` — 新 group 七用例 + dart:convert import + `// ignore_for_file: avoid_print`（证据行打印豁免，real_plugin_test 先例）+ 全文件 dart format 重排（基线即 format-dirty；-w 语义不变）+ format 分裂行的一处 brace 修复（`curly_braces_in_flow_control_structures`，语义不变）
- `packages/mpv_kit/lib/src/core/handle_lease.dart` — waitIdle async 载体修复 + dartdoc 装载体理由段（Rule 2，+14/−8）
- `packages/mpv_kit/test/handle_lease_test.dart` — 回归故障测试 + D3 矩阵 group 四用例 + `_createPlayer`/`_asyncVoidCarrier`/`_lavfi60` 辅助 + 三 import
- 本地（不入库，`.planning/tmp/` gitignored）：`p33-02-t1.log`（首跑红态 + 终态全绿）、`p33-02-t1-fix.log`、`p33-02-t2.log`、`p33-02-t1-full-kit.log` / `p33-02-t1-full-video.log` / `p33-02-t2-full-kit.log` / `p33-02-t2-full-video.log`（四份全套件日志）、`p33-02-repro.dart` / `p33-02-typecheck.dart`（两份探针）

## Decisions Made

- **checkpoint 裁定执行（用户 Option A）**：修复落原语而非调用方——未来所有 waitIdle 调用方对具化类型陷阱免疫；orchestrator 指令把修复 + 回归测试 + Task 1 用例组合并为一个红→绿完成提交（Task 1 提交信息 + 回归归因入提交体），与 31-03「fix + fifth test same green commit」先例同型
- **runtime-type pin 的实现**：探针实证 VM 不把 `Future<void>` 类型字面量与 runtimeType 判等（`== `为 false），改为与参考 async 载体的 runtimeType 判等 + 与 `Future.wait` 载体的 runtimeType 判不等——双向锁定具化类型
- **用例六确定性设备**：`pumpEventQueue()`（文件既有排空惯例）使 teardown 停泊在租约等待；`expectLater` 先于 gate 放行挂监听——create 的有类型失败不再跨事件轮无人监听（Phase 3「被弃 reply future 不产生未处理异步错误」性质的对偶面）

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical, 用户授权 Option A] 修复 33-01 waitIdle 具化类型陷阱**
- **Found during:** Task 1 首跑（红态）
- **Issue:** `handle_lease.dart` waitIdle 非空分支返回 `Future.wait(<Future<void>>[…])`，具化类型 `Future<List<void>>` 藏在 `Future<void>` 签名下——`mpv.dart:350` disposeAsync 的 `.timeout(onTimeout: …)` 参数运行时子型检查失败，每个非空快照即抛 TypeError（不用等超时触发）；连带回归既有 mid-create 用例（33-01 Task 3 只重跑 mpv_kit 套件未重跑通道套件，故当时被掩盖）
- **Fix:** waitIdle 改 async 载体（用户裁定 Option A——修在原语）；+ 回归故障测试双向 pin
- **Files modified:** packages/mpv_kit/lib/src/core/handle_lease.dart、packages/mpv_kit/test/handle_lease_test.dart
- **Verification:** 最小复现逐字证实 + 修复后 handle_lease_test 9/9、controller_channel_test 33/33、两包全套件绿
- **Committed in:** 78e2033（Task 1 提交体含 33-01 回归归因与覆盖缺口闭合说明）

**2. [Rule 1 - Bug] Task 1 用例六的竞态形状修正（测试侧，计划前提的确定性实现）**
- **Found during:** Task 1 修复后首跑（用例六红：create 成功返回而非 StateError——`player.dispose()` 到 `disposeAsync` 隔着多个微任务跳，`gate.complete()` 抢先恢复 create）
- **Issue:** 计划用例六前提「此刻 mpv 已序言」在字面语句序列下不确定；且 createFuture 的错误在 `await disposed` 的多个事件轮内无人监听 → unhandled zone error
- **Fix:** `pumpEventQueue()` 排空使 teardown 确定性停泊在租约等待 + `expectLater` 先于放行挂监听
- **Files modified:** packages/mpv_kit_video/test/controller_channel_test.dart（用例六内）
- **Verification:** 用例六绿（wait-satisfied 行落盘），全套件 33/33
- **Committed in:** 78e2033（Task 1 提交内）

---

**Total deviations:** 2 auto-fixed（1 missing-critical/授权产品修复、1 测试侧竞态修正）
**Impact on plan:** 修复是计划禁令触发的停报检查点的授权后续（33-01 文件 +14/−8，外科级）；测试修正是计划前提的确定性落实。零测试迁就实现——断言面逐字保持。

## Issues Encountered

- `runtimeType == Future<void>` 在 VM 上恒 false（void 类型字面量与 runtimeType 不判等）——探针实证后改用 runtime-type 对 runtime-type 比较；探针脚本留档
- Task 1 verify 门的 porcelain 零输出检查被会话期 harness 生成的 `.claude/` 运行时状态目录（`packages/mpv_kit/lib/src/player/.claude/` 等，orchestrator 绑定纪律明定的 never-stage 噪声类）击穿——porcelain 检查按 `.claude/`、`.mimosa/` 两类过滤后复跑（门禁语义不变：产品文件零改动），与 33-01「grep 经 command grep」环境适配同型
- 环境 grep 为 ugrep 包装——全部门禁 grep 以 `command grep`（GNU grep）执行（33-01 门路径注记同款适配）

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **33-03（native 零句柄）**：出口 4 用例已验证 `bad_args` 码经 codec 原样穿透（A3 首条）——三平台 native 落地的字面对照面就绪；`"symbols/handle"` 同文目标不变
- **33-04（integration 禁 mock）**：本计划的受控回包交错（用例六/七）是 integration 序列模拟的直接蓝本；waitIdle 修复后 `.timeout(onTimeout:)` 路径可安全复用
- **33-05（X9 复现）/33-07（托管取证）**：无新阻塞；RULING HOSTED-LEGS two-shard 姿态不受影响
- **Blockers/Concerns**: 无——产品零触碰防护门在两任务 verify 时点均绿（handle_lease.dart 的授权修复在 Task 1 时点已入 HEAD）；api_freeze 零变化（修复零公共面变化，api_freeze_test.dart 未动）

## WINDOWS Ledger

未追加条目：waitIdle 缺陷已在本计划内修复并复绿（非 open stub/skipped-test/unrun-verify）；两处偏差均已在上方 Deviations 节落盘，无未运行的 verify、无跳过的测试、无遗留 stub。

## Self-Check: PASSED

- 3/3 modified files verified on disk
- 2/2 task commits verified as ancestors of HEAD（78e2033、c73aa9f）；ledger base 8b71fa9 → rev-list count 4 at SUMMARY write（其中 2× 为检查点停报期间落branch的 32-03 docs 回填 0bede66/244098c，非本计划提交——breakdown 见 frontmatter）
- Gates re-verified: Task 1 verify 门（filtered-porcelain 环境适配后）TASK1-GATE-OK；Task 2 verify 门 TASK2-GATE-OK 一次通过；计划级验证清扫复过（两包 analyzer 干净 + 全套件 +259 ~2 / +91 全绿、产品零触碰、用量门全基线）
- 无 stub、无跳过测试、无未运行 verify；`.planning/tmp/` 日志与探针为 gitignored 本地证据（by design）

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
