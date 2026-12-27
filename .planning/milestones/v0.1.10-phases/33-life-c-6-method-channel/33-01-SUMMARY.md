---
phase: 33-life-c-6-method-channel
plan: 01
subsystem: lifecycle
tags: [handle-lease, create-in-flight, dispose-guard, method-channel, expando, api-freeze, LIFE-07, c6, decisions-record]

# Dependency graph
requires:
  - phase: 32-life-c-5-mpv-dispose
    provides: "disposeAsync/_disposePrologue 拆除载体与「hooks stay first」屏障（player.dart :1408-1425 预埋锚点）、coreDisposed bound 口径（_coreDisposedBoundUs=120000，RULING D2）、32-DECISIONS RULING 行形制先例"
  - phase: 01-foundation
    provides: "api_freeze 反射冻结测试（Mpv/Player 成员集门禁）、_ensureAlive disposed-之后拒绝原语、严格协议校验（video_controller.dart :194-213）"
provides:
  - "packages/mpv_kit/lib/src/core/handle_lease.dart：final class MpvCreateLease（acquire/release 幂等/waitIdle 快照等待/outstanding 计数观测）——lease 记账独立成文件，经 mpv_kit barrel 只增导出，Mpv/Player 零新成员"
  - "video_controller.dart create 两点：acquire 在首个属性触达之后、通道发送之前；release 在覆盖全部五类出口的最外层 try/finally"
  - "mpv.dart 两入口检查点：disposeAsync 序言后、握手前对租约有界等待（120000µs，超时弃置上报续拆）；dispose 序言后计数上报续行（destroy 三元之前）"
  - "33-DECISIONS.md §A：D1..D5 五条 planner 定稿决策行（机器可读 `- DECISION D<n>:` 形制）+ RULING HOSTED-LEGS 行（two-shard basis、run 48841230651 佐证）——后续计划验证门从此动态提取依据"
  - "handle_lease_test.dart：记账/快照等待/幂等/跨实例隔离四用例（真实 libmpv）"
affects: [33-02-unit-fault-tests, 33-03-native-zero-handle, 33-04-integration, 33-05-x9-repro, 33-07-hosted-evidence]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 7539    # chars/4 over the realized diff: git diff 4314e12..HEAD = 30158 chars over 6 files (371+/70-)
  tasks: 3
  commits: 3      # MEASURED: git rev-list --count 4314e129790dd12f0a3589941a3641ebaf6efc43..HEAD = 3

commits: 3
plan_head_before: 4314e129790dd12f0a3589941a3641ebaf6efc43
plan_head_after: 02d7944588daadd8aa6ee97d614e730313773d26   # at SUMMARY write; closing metadata commit follows

# Tech tracking
tech-stack:
  added: []   # 里程碑硬约束保持：零新增依赖；Expando/Completer/Future.wait/StreamConfirmation 全为 dart:async 既有设施
  patterns:
    - "Instance-keyed lease accounting via Expando<List<MpvCreateLease>> keyed by the Mpv instance — per-core isolation without any registry on the frozen classes"
    - "Snapshot wait primitive: waitIdle captures List.of at call time; later acquires are outside coverage — safe because the teardown sets _disposed before waiting, so fresh creates fail typed before reaching acquire"
    - "Every-exit release: outermost try/finally around the whole create round trip; channel-level _release/_rollback stay in place as orthogonal actions"

key-files:
  created:
    - packages/mpv_kit/lib/src/core/handle_lease.dart
    - packages/mpv_kit/test/handle_lease_test.dart
    - .planning/phases/33-life-c-6-method-channel/33-DECISIONS.md
  modified:
    - packages/mpv_kit/lib/mpv_kit.dart
    - packages/mpv_kit/lib/src/core/mpv.dart
    - packages/mpv_kit_video/lib/src/video_controller.dart

key-decisions:
  - "D1 落点偏离研究草图并落盘：lease 住 mpv_kit（依赖方向 mpv_kit_video→mpv_kit 单向，mpv.dart 必须查租约）而非 mpv_kit_video；barrel 只增导出 = api_freeze 零变化的合规面（观测口 outstanding 在 lease 类上，无需 _extensionSeamsPhase33）"
  - "D2 有类型失败 = create 续延的 StateError（_ensureAlive），零新线格式错误码——通道契约词汇零增"
  - "D3 按入口拆分：disposeAsync 序言后有界等待（120000µs 同库常量直用，超时弃置上报）、dispose 序言后上报续行（同步入口不能等待）——落点三件套理由（无 await 前缀不变式 / hook-loss 窗口 / 落回 create 必撞 StateError）写入 33-DECISIONS §A 与 dartdoc"
  - "跳过 Task 2 的 dart format 条目（计划自带条件「如仓库惯例有 format 步骤则照做」）：video_controller.dart 在基线（本计划之前）即 format-dirty，且两处偏差恰落在 :194-213 严格校验区内——执行 format 会改写被 prohibition 逐字保护的校验行换行；保持外科 diff（插入代码手工按 dart 风格排版；mpv.dart 同查：既有偏差全在非本次区域）"

patterns-established:
  - "Create-in-flight lease: acquire before any channel traffic, release in the outermost finally covering all five exits (Pitfall 1); the lease is pure Dart bookkeeping, orthogonal to the channel-level texture release"
  - "Machine-readable decision record: `- DECISION D<n>: keywords — rationale | date=` lines in 33-DECISIONS.md §A, consumed by later gates via greps, not hardcoded"

requirements-completed: [LIFE-07]

coverage:
  - id: D1
    description: "lease 原语独立成文件（handle_lease.dart：acquire/release 幂等/waitIdle 快照/outstanding）+ barrel 只增导出 + api_freeze 零变化（api_freeze_test.dart 与 player.dart 相对 7fcc4ed 零 diff）"
    requirement: LIFE-07
    verification:
      - kind: unit
        ref: "command: Task 1 verify gate (DECISION 行形状 grep + 四成员 grep + NativeFinalizer/Timer(/Future.delayed==0 + barrel export grep + api_freeze/player.dart 零 diff + dart analyze --fatal-infos + dart test handle_lease/api_freeze 全绿)"
        status: pass
    human_judgment: false
  - id: D2
    description: "33-DECISIONS.md §A：恰好五条 - DECISION D[1-5]: 机器可读决策行 + RULING HOSTED-LEGS 行（含 run 48841230651 与 32-06 achieved-on-3-of-6-legs 先例引用）"
    requirement: LIFE-07
    verification:
      - kind: other
        ref: "command: grep -n '^- DECISION D[1-5]:' 计数==5 + D1/D3/D4 关键词形状正则 + RULING 前缀正则 + 48841230651 grep（Task 1 verify gate 内）"
        status: pass
    human_judgment: false
  - id: D3
    description: "create 两点接线：MpvCreateLease.acquire(player.mpv) 恰好 1 处且落在 _applyShaderCacheDir 之后 invoke 之前；lease.release() 恰好 1 处在最外层 finally；严格校验字样计数 1 不变；既有通道/控制器测试全绿（含 mid-create 回滚用例的 StateError 期望在 lease 时序下保持）"
    requirement: LIFE-07
    verification:
      - kind: integration
        ref: "command: Task 2 verify gate (S=191<A=202<C=204 次序门 + 计数门 + NativeFinalizer==0 + flutter analyze --fatal-infos + flutter test controller_channel/video_controller 31 用例全绿)"
        status: pass
    human_judgment: false
  - id: D4
    description: "dispose 两入口检查点：disposeAsync 序言后握手前 await MpvCreateLease.waitIdle(this).timeout(_coreDisposedBoundUs, onTimeout 弃置上报)；dispose 序言后 destroy 前 outstanding(this)>0 上报续行；六步次序与四行编排逐字不动；健康路径全套件绿（c5-block-1 数值门照常产出）"
    requirement: LIFE-07
    verification:
      - kind: integration
        ref: "command: Task 3 verify gate (PL=335<W=350<HS=370 与 PL1=272<P=278<DY=285 次序门 + NativeFinalizer/Future.delayed==0 + dart analyze --fatal-infos + dart test 全套件 +254 ~2 全绿)"
        status: pass
    human_judgment: false
  - id: D5
    description: "TDD RED 证据：实现前目标测试编译失败（Undefined name 'MpvCreateLease' ×19，exit 1，产品零改动），原样日志留档 .planning/tmp/p33-01-red.log（本地不入库）；提交里没有红态测试"
    requirement: LIFE-07
    verification:
      - kind: other
        ref: "evidence: .planning/tmp/p33-01-red.log + 本 SUMMARY 的 TDD Compliance 节（语义评估：缺失的 MpvCreateLease 即计划断言的对象，编译失败即红）"
        status: pass
    human_judgment: true
    rationale: "machine classifier: not run — no Dart adapter（gsd_run check tdd-red-evidence 不支持 dart test 输出格式，2026-12-05 已验证，31-03/32-04 仓库先例）；编译失败即红的语义判断属执行器评估，验证者应对照日志与计划断言复核"

# Metrics
duration: 11 min
completed: 2026-12-12
status: complete
---

# Phase 33 Plan 01: Lease Primitive + Create Two-Point + Dispose Checkpoints + §A Decision Lines Summary

**create-in-flight lease primitive (`MpvCreateLease`) lands as its own lifecycle file with barrel export, the controller create round trip acquires before any channel traffic and releases across all five exits, both dispose entries gain the D3 checkpoints (bounded snapshot wait / report-and-proceed), and the five planner decision lines D1-D5 plus RULING HOSTED-LEGS are on disk machine-readable in 33-DECISIONS.md §A — with api_freeze and player.dart byte-untouched**

## Performance

- **Duration:** 11 min（06:56:52Z → 07:07:55Z，单会话）
- **Started:** 2026-12-12T06:56:52Z
- **Completed:** 2026-12-12T07:07:55Z
- **Tasks:** 3
- **Files modified:** 6（3 新建 + 3 修改）

## Accomplishments

- `packages/mpv_kit/lib/src/core/handle_lease.dart` 新建：`final class MpvCreateLease`（私有构造），`Expando<List<MpvCreateLease>>` 按 `Mpv` 实例记账——`acquire` 追加并返回句柄、`release` 幂等（`_released` 旗标，移出列表并 complete 私有 Completer）、`waitIdle` 快照等待（`List.of` 取调用时刻快照，空则立即完成）、`outstanding` 计数观测；dartdoc 写明四条约束（经 barrel 导出但零 Mpv/Player 成员 / 实例键单一归属 / 快照语义与拆除序不变式 / 无 native-finalizer 兜底、零定时器——sdk#64897 与用户裁定）并互引 `_ensureAlive`（disposed-之后门 vs dispose-进行中窗口的正交互补）
- barrel `export 'src/core/handle_lease.dart';` 按字母序插入 errors 之前 + library doc 只增一条 bullet——`Mpv`/`Player` 零新成员，api_freeze 反射面零变化（测试零改动即绿 = 冻结零变化的直接证明）
- `video_controller.dart` create 两点：`MpvCreateLease.acquire(player.mpv)` 插在 `_applyShaderCacheDir`（首个属性触达，陈旧 create 在此已被 StateError 类型化拒绝）之后、`invokeMapMethod` 之前；既有主体（invoke → 严格校验 → 装配 → on Object 回滚）原样包进最外层 `try { … } finally { lease.release(); }`——出口 1（成功）/ 2（装配失败回滚）/ 3（协议校验失败）/ 4（native 错误）/ 5（通道级失败）每一条都经过 finally；`_release(textureId)`/`_rollback` 保持原位（通道动作与租约操作正交）；create dartdoc 追加租约语义段（引用 §A D2/D3）
- `mpv.dart` 两入口检查点：`disposeAsync` 在 `final prologueUs = …` 之后、`// --- RULING D1 (v1)` 握手段之前插入 `await MpvCreateLease.waitIdle(this).timeout(const Duration(microseconds: _coreDisposedBoundUs), onTimeout: 弃置上报)`（零新常量，32 RULING D2 口径）；`dispose()` 在 `_disposePrologue()` 之后、destroy 三元之前插入 `outstanding(this) > 0` 的 developer.log 上报续行；六步次序与四行编排逐字不动；dartdoc 双双追加租约段（窗口口径 + 弃置语义 + 联合验收：hook 屏障已先于本入口完成、destroy 只在租约清零后开始）
- `33-DECISIONS.md` §A 落盘：五条 `- DECISION D<n>:` 机器可读决策行（D1 落点偏离研究草图的依赖方向论证 / D2 零新线格式码 / D3 按入口拆分与落点三件套 / D4 逐字同码同文 / D5 X9 复现与定性流程）+ `- RULING HOSTED-LEGS: two-shard basis (linux+windows); macos hosted pending(GAP-H2)` 行（run 48841230651 佐证 + 32-06 achieved-on-3-of-6-legs 同型收口）
- `handle_lease_test.dart` 新建：四条真实 libmpv 用例（计数 0→1→2→1→0 含幂等双释放、空租约立即完成、快照等待——不 await 先同步释放再 await 完成、跨实例隔离），文件头照 mpv_test.dart 的真实库前提惯例（缺库响亮失败、无静默 skip）
- 全部门禁绿：mpv_kit `dart analyze --fatal-infos` + 全套件 `+254 ~2: All tests passed!`（c5-block-1 数值门照常产出，C5-FINDING 两行是 32 已记录的 F3 数据点）；mpv_kit_video `flutter analyze --fatal-infos` + 通道/控制器 31 用例全绿——既有 mid-create 用例（gate 持包 → player.dispose → 放行 → StateError）在 lease 新时序（dispose 有界等待 → 超时弃置上报 → 拆除 → 放行 → 装配撞 _ensureAlive）下保持同一断言

## Task Commits

Each task was committed atomically:

1. **Task 1: 33-DECISIONS.md §A（D1-D5 定稿落盘）+ handle_lease.dart 原语（红→绿）+ barrel 导出 + api_freeze 零变化证明** - `18a322b` (feat)
2. **Task 2: video_controller.dart create 两点——acquire 先于 invoke、release 覆盖出口 1-5** - `8136e9e` (feat)
3. **Task 3: mpv.dart 两入口检查点——disposeAsync 序言后有界等待、dispose 序言后上报续行** - `02d7944` (feat)

**Plan metadata:** closing docs commit（见执行器返回）

## TDD Compliance（Task 1, tdd="true"）

- **RED（先红）**：在 `handle_lease.dart` 落地前运行 `dart test test/handle_lease_test.dart`——exit 1，`Failed to load "test/handle_lease_test.dart"`，失败原因为 `Undefined name 'MpvCreateLease'`（19 处：acquire/release/waitIdle/outstanding 全部调用点）——目标测试被发现、按计划的断言失败（实现前类不存在，编译失败即红）、产品零改动。原样日志留档 `.planning/tmp/p33-01-red.log`（本地不入库）。
- **机器分类器：not run — no Dart adapter**（`gsd_run check tdd-red-evidence` 不支持 `dart test` 输出格式，2026-12-05 已验证；沿 31-03/32-04 仓库先例）。RED 以原样日志 + 语义评估（缺失的 `MpvCreateLease` 即计划断言的对象）代替机器判定。
- **GREEN**：实现 + barrel 导出同一提交（`18a322b`），`dart analyze --fatal-infos` 干净在前，`dart test test/handle_lease_test.dart test/api_freeze_test.dart` 全绿（+5）。**REFACTOR**：无独立重构提交（实现即 Task 1 的最终形态，无行为变化后的再整理）。

## Files Created/Modified

- `packages/mpv_kit/lib/src/core/handle_lease.dart` — 新建：MpvCreateLease 原语（113 行）
- `packages/mpv_kit/lib/mpv_kit.dart` — barrel 导出行 + doc bullet（+4 行）
- `packages/mpv_kit/test/handle_lease_test.dart` — 新建：四用例记账单元（78 行）
- `packages/mpv_kit_video/lib/src/video_controller.dart` — create 两点 + dartdoc（+91/−70，含 try 包裹的整体 +2 缩进）
- `packages/mpv_kit/lib/src/core/mpv.dart` — 两入口检查点 + import + dartdoc（+54 行）
- `.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md` — 新建：§A 五条 DECISION 行 + RULING HOSTED-LEGS 行
- 本地（不入库，`.planning/tmp/` gitignored）：`p33-01-red.log`（RED 证据）、`p33-01-t1.log` / `p33-01-t2.log` / `p33-01-t3.log`（三门禁全绿日志）

## Decisions Made

- **D1-D5 按 planner 定稿落盘**（33-DECISIONS §A，五项裁定者均为 planner，非执行自由发挥）：落点/命名/契约组合/同文/复现流程全部与研究 §Decisions Needed 的倾向一致，偏离研究草图处（lease 落点 mpv_kit_video → mpv_kit）已带依赖方向论证入行
- **RULING HOSTED-LEGS 同行落盘**：GAP-H2 two-shard 基础（linux+windows）+ macos hosted pending 记录不门禁，恢复 shard 属用户授权的受保护 `.github` 改动、本阶段绝不自行执行
- **跳过 Task 2 的 dart format 条目**（计划自带条件「如仓库惯例有 format 步骤则照做」）：`video_controller.dart` 在本计划之前即 format-dirty，且两处偏差（:207-208 条件折行、:217 details 换行）恰落在 prohibition 逐字保护的严格校验区内——执行 format 必然改写这些行；条件判为不照做，插入代码手工按 dart 风格排版（`flutter analyze --fatal-infos` 干净）。`mpv.dart` 同查：既有 format 偏差全在非本次插入区域（:157/:930/:1139 一带），同样不动
- **`grep` 经 `command grep` 执行**：环境中 grep 可能为 ugrep 包装，三门禁的全部 grep 以 `command grep` 解析原生二进制（门禁语义不变，32-01 门路径注记同款环境适配）

## Deviations from Plan

None - plan executed exactly as written.（Task 2 的 dart format 条目按计划自带条件评估后不执行，见 Decisions Made——这是条件内的裁定，不是偏离；三个任务的 verify 门与验收准则全部一次通过，零 auto-fix。）

## Issues Encountered

- mpv.dart 的 `Timer(` 全文计数为 1——定位为既有 Phase-01 排空定时器（`_drainTimer = Timer(Duration.zero, …)`，基线 4314e12 的 :1003，本次 diff 零引入）：计划级验证的「零定时器」指新增代码，本计划的三个产品文件 diff 中 `Timer(`/`Future.delayed`/`NativeFinalizer` 计数均为 0；Task 3 的 verify 门（planner 在 HEAD=7fcc4ed 实测后拟定）亦未对 mpv.dart 设 Timer( 门，与此一致
- `flutter test` 首次运行触发 workspace 依赖解析（`Got dependencies`）——解析后全绿，非测试失败

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **33-02（单元故障测试）**：接线三点已就位——受控回包可直接驱动「create 在途 × dispose」的两种先后交错（gate 持包不放 + dispose 驱动 + 放行），`outstanding` 是现成的租约计数观测口（在 lease 类上，冻结面外）；既有 mid-create 用例已预演了 lease 时序的回归期望
- **33-03（native 零句柄）/33-04（integration）**：D2 定稿（零新线格式码）锁定错误路径不经严格校验；D4 的 `bad_args` "symbols/handle" 同文目标是三平台 native 落点的字面依据
- **33-05（X9 复现）**：D5 行已给出复现落盘（packages/mpv_kit/test/ + helper isolate 子进程）与定性流程（user-checkpoint、concerns-only-if-confirmed）
- **33-07（托管取证）**：RULING HOSTED-LEGS 行已锁定 two-shard 基础与 macOS pending(GAP-H2) 的记录不门禁姿态
- **Blockers/Concerns**: 无——api_freeze 与 player.dart 零 diff、严格校验逐字、hook 屏障（player.dart :1408-1415「so hooks stay first」:1413）逐字未触

## Self-Check: PASSED

- 6/6 files verified on disk（3 created + 3 modified）
- 3/3 task commits verified as ancestors of HEAD（18a322b、8136e9e、02d7944）；ledger base 4314e12 → rev-list count 3 at SUMMARY write（closing metadata commit follows）
- Gates re-verified: Task 1/2/3 verify gates 一次通过（各含 analyzer + 全绿测试 + 结构/次序/防护 grep）；计划级验证清扫复过（防护门：api_freeze + player.dart 相对 7fcc4ed 零 diff、malformed create result == 1、hook 屏障在案、DECISION 行计数 5）
- 无 stub、无跳过测试、无未运行 verify；零未跟踪残留（`.planning/tmp/` 日志为 gitignored 本地证据，by design）

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
