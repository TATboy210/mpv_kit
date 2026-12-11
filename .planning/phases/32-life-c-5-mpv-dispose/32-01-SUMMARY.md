---
phase: 32-life-c-5-mpv-dispose
plan: 01
subsystem: testing
tags: [f2, reproduce-first, subprocess-isolation, ffi, libmpv, dispose, c5-probe, f3-helper-abort, windows, evidence-local]

# Dependency graph
requires:
  - phase: 32-life-c-5-mpv-dispose
    provides: "32-RESEARCH.md anchors (§2.4 序言后零回调 / §4 变体 / §5.1 分段定义) + 32-PATTERNS.md 证据行与挂死防线形制 + 钉住 bundle v0.1.9（.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib）+ 两份保留崩溃现场（F1 crash-run-wer-retry.log、F2 busy-handshake-ta-assert-partial.log）——rescope 后 reproduce-first 计划的全部输入"
  - phase: 31-flke-playlist
    provides: "执行先例：C5-PROBE/FLKE-PROBE 证据行 house format、一次采集纪律、evidence 本地不提交约定、blocking checkpoint 裁定留痕格式"
provides:
  - "F2 子进程隔离复现矩阵（packages/mpv_kit/test/f2_repro_test.dart + test/fixtures/f2_cell.dart）：五细胞各产一行 F2-REPRO {schema f2-repro-1}，一次运行 5/5 全部 exit 0 干净（本地 evidence/probe-2026-12-11/f2-matrix.log）；断言对话框缓解（ucrtbase _CrtSetReportMode/_CrtSetReportFile + kernel32 SetErrorMode）带守卫 lookup 与 unavailable/not-applicable 诚实降级"
  - "F2 现场分类落盘 32-DECISIONS.md §F2：`- F2-CLASS: (b) factor=inprocess-bare-residual-terminate-sequencing` + `- F2-ESCALATE: not-required class=(b)`——五个矩阵细胞全干净排除 (a)/(c)，F2 ta-canary 归因于「quit SHUTDOWN 握手后立即裸 terminateDestroy 与仍在运行的退出链重叠」的探针装配因子"
  - "十段探针的子进程逐场景重构（dispose_probe_test.dart spawn harness + fixtures/c5_probe_cell.dart，测量定义从被取代的草稿逐字搬运）：崩溃容忍采集循环 + 逐细胞 120 s 边界，逐字转发 C5-PROBE 行（键序契约不变）"
  - "被授权的一次全新采集（run1.log，本地）：14/16 细胞测得双口径数值（≥12 行门过），三个桥接细胞（D2-bound/T-BLOCK 输入）首先采得：P-prologue 5550µs / P-shutdown blocked 4912µs / P-shutdown idle 33µs"
  - "F3 发现落盘 32-DECISIONS.md §F3：`- F3: helper-isolate-terminate-abort … reproducible=yes busy-side=hang-killed-at-cell-bound-120s`——I-helper:idle 两次隔离运行同签名 abort（exit 3、stderr 空），I-helper:busy 挂死 120 s kill；V2 helper 承载在本机 Windows 被实测否定，32-03 D1 菜单数据边界收窄"
affects: [32-02-push-gate-a, 32-03-d1-ruling-menu, 32-05-dispose-failure-injection, 32-06-close]

# Actuals (#2632)
actuals:
  tokens: 22269    # chars/4 over the realized diff at SUMMARY write: code+DECISIONS diff 54667 + STATE/ROADMAP delta 8715 + WINDOWS.md ledger delta 3490 + this SUMMARY 22205 = 89077 chars; the plan's estimate (56000) did not price the checkpoint stop or the authorized second collection
  tasks: 4
  commits: 3      # MEASURED: git rev-list --count 5fa95f7b3e06c66edd9d38a4c00c49a30205e437..HEAD at SUMMARY write = 3 — 0518656 (Task 1 matrix), 5bdd100 (Task 2 classification), c25a62f (Task 4 harness+fixture+DECISIONS incl. Task 3's not-required line); the closing metadata commit that carries this SUMMARY follows it

commits: 3
plan_head_before: 5fa95f7b3e06c66edd9d38a4c00c49a30205e437
plan_head_after: c25a62f8d36edbb0ff555437aa43023dce610021   # at SUMMARY write; the closing metadata commit follows (hash in the executor's return)

# Tech tracking
tech-stack:
  added: []   # 里程碑硬约束保持：零新增依赖；ucrtbase/kernel32 是系统库既有导出（release ucrtbase 缺调试导出，降级如实记录）
  patterns:
    - "Subprocess-per-cell probe: every dangerous measurement runs in its own `dart run` subprocess (Process.start + exitCode.timeout cell cap + sigkill + bounded pipe drain); a crash corrupts only that cell and lands in the evidence row as data"
    - "Crash-tolerant collection loop: per-cell failures are accumulated and asserted once at the end, so a crashing cell can never starve the cells behind it (user ruling 2026-12-12)"
    - "Guarded FFI mitigation: every ucrtbase/kernel32 symbol resolves through a guarded lookup; missing export -> honest `unavailable` row value, never a failed cell, never a fabricated ok"
    - "Evidence-row contracts: F2-REPRO {schema f2-repro-1} and C5-PROBE {schema c5-probe-1} key order is the contract; timing/exit codes only ever reach evidence rows, never expectations"

key-files:
  created:
    - packages/mpv_kit/test/f2_repro_test.dart
    - packages/mpv_kit/test/fixtures/f2_cell.dart
    - packages/mpv_kit/test/fixtures/c5_probe_cell.dart
    - .planning/phases/32-life-c-5-mpv-dispose/32-DECISIONS.md
  modified:
    - packages/mpv_kit/test/dispose_probe_test.dart
    - .planning/STATE.md
    - .planning/ROADMAP.md
    - .planning/WINDOWS.md

key-decisions:
  - "F2 classified (b) probe-assembly factor by elimination: all five matrix cells clean falsifies both the handshake-chain class (a) and the product-path class (c); the named factor is the bare terminateDestroy right after the quit SHUTDOWN handshake racing the still-running exit chain (the construction the crashed ten-segment process had and the matrix cells do not)"
  - "Task 3 (b) branch consumed no user round: - F2-ESCALATE: not-required class=(b) rides the Task 4 commit; the reproduce-first escalation point stays armed for (c) only"
  - "F3 recorded as a reproducible finding, not repaired: the user ruled option 3 (instrument reorder + one fresh collection) precisely to gather the second datapoint; the two I-helper cells are decision data for 32-03, and zero product edits were made"

patterns-established:
  - "32-DECISIONS.md is the phase's single sanctioned decision source: marker lines (- F2-CLASS / - F2-ESCALATE / - F3 / later - RULING) are consumed verbatim by gates and later plans; no CONTEXT.md exists in this phase"
  - "Mitigation degradation honesty: crtRedirect=unavailable on this host (release ucrtbase lacks the debug-CRT exports, lookup error 127, verified by an out-of-repo diagnostic); errorMode=ok (process-local SEM flags) — assert text cannot be captured locally, GP-fault dialogs suppressed"

requirements-completed: []   # plan frontmatter declares LIFE-01, but LIFE-01 requires three-platform data + the 32-03 variant ruling; only the local Windows leg landed here — left Pending deliberately (31-05 precedent)

coverage:
  - id: D1
    description: "F2 子进程复现矩阵：五细胞（f1 空闲握手经子客户端+真实 dispose / f2 忙态同装配 / f3 活泵对照 / f4 纯产品路径 / f5 裸拆除+churn）各产一行 F2-REPRO，缓解落地且降级诚实"
    requirement: LIFE-01
    verification:
      - kind: integration
        ref: "command: dart test test/f2_repro_test.dart (gate-1 form, real libmpv) — 5 F2-REPRO rows, per-cell grep >=1, RC=0"
        status: pass
    human_judgment: false
  - id: D2
    description: "F2 现场分类落盘 32-DECISIONS.md §F2（F2-CLASS 标记行 + 五条 F2-REPRO 逐字引用 + 逐条对照 + f5 检出力边界 + 上游可报告性判断）"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "command: gate greps on 32-DECISIONS.md (marker-line regex set, F2-REPRO/上游/f5 presence, evidence untracked, .gitignore unchanged vs 093a154)"
        status: pass
    human_judgment: true
    rationale: "the attribution itself is a judgment on crash evidence — the gate proves structure and verbatim citations, not that the elimination chain is the right reading; the verifier should sanity-check §F2 against the two crash logs"
  - id: D3
    description: "十段探针子进程逐场景重构 + 被授权的一次全新采集：14/16 细胞测得双口径 C5-PROBE 数值（≥12 行门过），崩溃容忍循环使 I-helper 崩溃/挂死不饿死其余测量"
    requirement: LIFE-01
    verification:
      - kind: integration
        ref: "command: dart test test/dispose_probe_test.dart -> evidence/probe-2026-12-11/run1.log (grep count 14 >= 12; analyzer --fatal-infos clean; structure gates: 1x15-min harness annotation, 0 in fixture, zero delayed/Timer/retry/DateTime.now)"
        status: pass
    human_judgment: false
  - id: D4
    description: "F3 发现 + 第二数据点结论落盘（§F3 标记行：I-helper:idle 两次同签名 abort = 可复现；I-helper:busy 挂死 120 s kill）+ D1 菜单影响（V2 承载本机实测否定）"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "evidence/probe-2026-12-11/run1.log lines 17-48 (accumulated failures verbatim) + 32-DECISIONS.md §F3 marker line"
        status: pass
    human_judgment: true
    rationale: "exit-3 abort mechanism is undetermined (no stderr on this host); calling it reproducible is a judgment from two identical isolated datapoints — the verifier/user weighs the V2-carrier implication at the 32-03 gate"

# Metrics
duration: 2 sessions (2026-12-11: matrix + classification + first collection + checkpoint stop; 2026-12-12 ruling session: reorder + authorized fresh collection + close)
completed: 2026-12-12
status: complete
---

# Phase 32 Plan 01: F2 Reproduce-First Investigation + Ten-Segment Subprocess Collection Summary

**F2 classified (b) probe-assembly factor via a clean 5-cell subprocess matrix; the ten-segment probe rebuilt as subprocess-per-scenario collected 14/16 cells, exposing the V2 helper-isolate carrier as a reproducible abort (F3) for the 32-03 D1 menu**

## Collection History（用户裁定留痕）

- **首次采集（2026-12-11，计划内一次采集）**：串行 harness 在第 13/16 细胞 `I-helper:idle` 处停下——exit 3（CRT abort）、stderr 空、零测量行；执行器按计划停下汇报（不修码重跑），旧 run1.log 保留为失败现场，现名 `evidence/probe-2026-12-11/run1-crashed-first-collection.log`（11/16 行）。
- **用户裁定（2026-12-12）：授权仪器级重排（未达细胞先采、I-helper 置尾）+ 一次全新采集，明确突破采集一次纪律；旧 run1.log 保留为失败现场**
- **被授权的全新采集**：写入 `evidence/probe-2026-12-11/run1.log`（cell 顺序：桥接三细胞最先 → 握手/拆除细胞 → I-helper 两细胞最后；崩溃容忍循环，I-helper 崩溃/挂死不饿死任何细胞）；14/16 细胞测得数值，≥12 行门通过；两份日志均本地不提交。

## Performance

- **Duration:** 2 sessions（见上）
- **Tasks:** 4（Task 1 tracer / Task 2 分类 / Task 3 升级闸门 (b) 分支无用户轮次 / Task 4 proceed 分支）
- **Files:** 4 code/docs files committed + 2 planning files updated + 2 local logs

## Accomplishments

- F2 子进程复现矩阵一次建成并通过（`0518656`）：五因子细胞全部隔离运行，5/5 F2-REPRO 证据行齐全，全部 exit 0 干净（48 s）——(a) 握手链与 (c) 产品路径两个类被数据证伪
- F2 归类落盘且可追溯（`5bdd100`）：`32-DECISIONS.md` §F2 的 F2-CLASS 标记行 + 五条证据逐字引用 + 检出力边界 + 上游可报告性判断 + 缓解降级诚实记录
- 十段探针完成子进程逐场景重构（`c25a62f`）：草稿测量定义逐字搬运进 `c5_probe_cell.dart`，harness 崩溃容忍 + 逐细胞 120 s 边界 + 证据行逐字转发
- 被授权采集完成：14/16 细胞双口径数值（见下表），三个桥接细胞（D2-bound/T-BLOCK 输入）置首采得
- F3 发现两个数据点落定并入账 §F3：I-helper:idle **可复现 abort**（两次同签名 exit 3）、I-helper:busy **挂死**（120 s kill）——V2 承载在本机被实测否定

## Task Commits

1. **Task 1 (tracer): F2 子进程隔离复现矩阵** - `0518656` (test)
2. **Task 2: F2 分类与决策数据落盘** - `5bdd100` (docs)
3. **Task 3: F2 升级闸门（(b) 分支 not-required，无用户轮次）** - 无独立提交，随 Task 4 入库（计划规定）
4. **Task 4: ten-segment 子进程逐场景 harness + 授权采集** - `c25a62f` (test)

**Plan metadata:** closing docs commit（见执行器返回）

## 16-Cell Collection Table（授权采集 run1.log，2026-12-12 会话）

| # | cell | 结果 | 数值（µs） |
|---|------|------|-----------|
| 1 | P-prologue:bridged-blocked | 测得 | 5550（disposeWall 5550） |
| 2 | P-shutdown:blocked-readers | 测得 | 4912 |
| 3 | P-shutdown:idle-bridge | 测得 | 33 |
| 4 | P-quit:idle | 测得 | 1567（disposeWall 50392） |
| 5 | P-SHUTDOWN:idle | 测得 | 50054（disposeWall 66930） |
| 6 | P-残余:idle | 测得 | 1945（disposeWall 67979） |
| 7 | P-quit:busy | 测得 | 2178（disposeWall 26322） |
| 8 | P-SHUTDOWN:busy | 测得 | 10217（disposeWall 25221） |
| 9 | P-同步全拆:busy-after-handshake | 测得 | 5136（disposeWall 26866） |
| 10 | P-同步全拆:idle | 测得 | max 14595 / sum 29566（10 样本） |
| 11 | P-同步全拆:busy | 测得 | max 14925 / sum 42819（10 样本） |
| 12 | P-async:idle | 测得 | 64642 |
| 13 | H-join:stuck-source | 测得 | 23210 |
| 14 | I-spawn:idle | 测得 | max 31957 / sum 48414（20 样本） |
| 15 | I-helper:idle | **崩溃（两次同签名）** | exit 3、stderr 空、0 行——F3 数据点 |
| 16 | I-helper:busy | **挂死** | 120 s 细胞边界 kill、exit -9、0 行——F3 数据点 |

**门状态（按用户 2026-12-12 step 3 的重解释如实记录）：** 行数门 14 ≥ 12 **通过**；analyzer --fatal-infos 干净；结构门全过（harness 恰好 1 处 15 分钟外层封顶、fixture 0 处、零定时等待/retry/DateTime.now）。`All tests passed!` 未出现——崩溃容忍 harness 在采集完 16 个细胞后对累积的 I-helper 失败断言失败（设计行为：缺行 = 该段数值缺失如实入账，绝不让全套件对缺失段报绿）。这正是授权采集要买的 F3 一致性数据点（「crash-again = reproducible finding」）。

## F3 发现（32-03 D1 菜单输入）

**F3: helper-isolate-terminate-abort — 可复现。**

- `I-helper:idle`（唤醒回调置空后，helper isolate 内 `MpvLibrary.open(path: resolvedPath)` + `terminateDestroy` 裸句柄——32-RESEARCH §4.2 的 V2 推荐载体）：两次隔离运行**同签名 abort（exit 3、stderr 空、零测量行）**——首次采集与授权采集各一次，可复现，非间歇
- `I-helper:busy`（回调置空先于 loadfile、忙态播放中 helper terminate_destroy）：**挂死**，120 s 细胞挂起边界 sigkill（exit -9）、零测量行（单次数据点）
- 机制未定性：exit 3 = CRT abort 非 Dart 异常（sendability 合同满足——send 失败会在父 isolate 抛错走 exit 1）；stderr 为空与本机缓解降级一致（release `ucrtbase.dll` 缺调试 CRT 导出，错误 127；`errorMode=ok` 抑制了对话框）
- **该构造在 bb75ecc 时代的宿主进程崩溃中从未被执行到**（两次崩溃发生在更早用例）——子进程隔离让它第一次真实运行并暴露

**D1 菜单含义（用户在 32-03 门槛裁定，本计划零产品改动）：**

1. **V2（helper isolate 承载第 5 步）在本机 Windows 被实测否定**：idle 态必崩、忙态必挂——RESEARCH §4.2「V2 是唯一对 core 卡死有硬上界的承载」的主张不成立（helper 自己到不了完成点）。除非 F3 定性后发现可修复的用法因子，V2 单独承载不可行
2. **V1（libmpv 握手）可测且矩阵干净**：f1/f2/f3 单次干净支持「握手链本身可测」，但 (b) 因子（SHUTDOWN 后裸残余拆除）要求残余段永久保持子进程隔离采集，且单次采集的间歇性注记保留
3. **V3（有界等待）可组合**：序言输入已采得——P-prologue（blocked reader 下序言复刻）5550µs、P-shutdown blocked 4912µs / idle 33µs；T-BLOCK 目标值可在 32-03 据此定
4. **数据边界**：忙段数值（P-同步全拆 busy、busy-after-handshake、H-join、P-SHUTDOWN busy）均为本机单次采集，hosted 三平台腿归 32-02；I-helper 两段数值缺口随 F3 进 32-03 菜单

## Files Created/Modified

- `packages/mpv_kit/test/f2_repro_test.dart` — F2 矩阵 harness（新建，提交 0518656）
- `packages/mpv_kit/test/fixtures/f2_cell.dart` — 五因子细胞 + 缓解（新建，提交 0518656）
- `.planning/phases/32-life-c-5-mpv-dispose/32-DECISIONS.md` — §F2 分类 + §F3 发现（新建，提交 5bdd100 + c25a62f）
- `packages/mpv_kit/test/dispose_probe_test.dart` — 草稿整体重构为 spawn harness（untracked 草稿替换，提交 c25a62f）
- `packages/mpv_kit/test/fixtures/c5_probe_cell.dart` — 段实现（新建，提交 c25a62f）
- `.planning/STATE.md` / `.planning/ROADMAP.md` / `.planning/WINDOWS.md` — 收尾更新（随最终元数据提交）
- 本地（不入库）：`evidence/probe-2026-12-11/{f2-matrix.log, run1-crashed-first-collection.log, run1.log}`

## Decisions Made

- F2 分类 = (b) 探针装配因子（elimination 排除法；因子点名 inprocess-bare-residual-terminate-sequencing；单次采集间歇性 caveat 如实记录）
- Task 3 (b) 分支不占用用户轮次（计划设计）；(c) 分支的阻塞检查点保持未触发
- 授权重采按裁定执行：重排（桥接先、I-helper 尾）+ 崩溃容忍循环 + 一次全新采集；测量定义零改动
- F3 记为发现而非修复对象：两次同签名 abort = 可复现；修复路径属 32-03 用户裁定
- run1.log 命名：失败现场 `run1-crashed-first-collection.log`、授权采集 `run1.log`（本节「Collection History」留痕裁定原文）

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] fixture 的 addTearDown 在 dart run 脚本上下文不存在**
- **Found during:** Task 4（首次采集之前）
- **Issue:** 草稿的 `addTearDown(mpv.dispose)` / `addTearDown(player.dispose)` 依赖 package:test 上下文；细胞脚本是 `dart run` 直跑，addTearDown 会抛错
- **Fix:** 改为 try/finally 清理（dispose 幂等）
- **Files modified:** packages/mpv_kit/test/fixtures/c5_probe_cell.dart
- **Verification:** 授权采集 14/16 细胞全部通过完成断言
- **Committed in:** c25a62f

**2. [Rule 3 - Blocking] 导入清单按 analyzer 门收敛**
- **Found during:** Task 1 / Task 4（首次 analyze）
- **Issue:** 计划给出的导入清单含各文件实际未使用的条目（harness 的 dart:async / package:mpv_kit、fixture 的 package:ffi / dart:typed_data）——unused import 是 warning，`dart analyze --fatal-infos` 门必红
- **Fix:** 只保留实际使用的导入（另：harness 的 WAV 生成逐字节对齐草稿已验证形状——执行时先按记忆转写错了 2 行，对齐草稿后修正）
- **Files modified:** 两个 harness + 两个 fixture
- **Verification:** dart analyze --fatal-infos 全绿（三次：Task 1 后、重排后、收尾）
- **Committed in:** 0518656 / c25a62f

### Authorized Deviations（用户裁定，非自动修复）

**3. [用户授权] 仪器级重排 + 崩溃容忍循环 + 一次全新采集**
- **Found during:** Task 4 首次采集失败后的检查点
- **Issue:** 串行停止设计让 I-helper:idle 崩溃饿死了其后 4 个细胞；计划文本的「采集一次」与「All tests passed!」门为串行设计所写
- **Fix:** 细胞重排（桥接先、I-helper 尾）+ 失败累积到末尾统一断言 + 用户显式授权的一次全新采集（裁定原文见 Collection History 节）
- **Files modified:** packages/mpv_kit/test/dispose_probe_test.dart
- **Verification:** 14/16 细胞测得、行数门过、结构门过
- **Committed in:** c25a62f

**4. [设计内] `All tests passed!` 门在 F3 场景下的重解释**
- **Found during:** 授权采集收尾
- **Issue:** 崩溃容忍 harness 对累积 I-helper 失败在末尾断言失败——`All tests passed!` 不会出现，计划原文该门为「每个细胞都完成」的世界所写
- **处置:** 按用户裁定 step 3 的重解释执行：行数门（≥12）为完整性门槛；I-helper 崩溃/挂死是授权要买的数据点，缺失段如实入账（本表 + §F3 + WINDOWS.md 台账 #6），绝不让全套件对缺失段报绿
- **Committed in:** 不适用（处置记录，无代码）

---

**Total deviations:** 2 auto-fixed（2 blocking）+ 2 用户授权/设计内处置
**Impact on plan:** 全部为让门禁与裁定可执行的最小处置；零产品代码改动；测量定义零重写（搬运 + 隔离）

## Issues Encountered

- 首次采集在 I-helper:idle exit 3 处停下（串行设计）→ 检查点 → 用户裁定 option 3（见 Collection History）
- 授权采集中 I-helper:idle 同签名复现 + I-helper:busy 挂死 → F3 入账（非 issue，是发现）
- crtRedirect=unavailable：release ucrtbase 缺 `_CrtSetReportMode`/`_CrtSetReportFile`（lookup 错误 127，仓外诊断脚本证实）；errorMode=ok——本机断言文本不可摘录，崩溃细胞仍经 exitCode/crashed 入行
- 簿记：`.git/gsd-plan-head-before-32-01` 台账在此前崩溃执行尝试中留下过期基线（1538fba），首次提交前修正为本计划真实基线 5fa95f7

## Known Stubs

None — 两个 I-helper 细胞是完整实现（测量目标自身的 native 行为崩溃/挂死），不是占位；缺口作为 F3 数据点记录在 §F3 与 WINDOWS.md #6。

## User Setup Required

None — no external service configuration required.

## Next Phase Readiness

- **32-02（推送闸门 A）**：本地证据状态明确——`evidence/probe-2026-12-11/` 三份日志在案（f2-matrix.log、run1-crashed-first-collection.log、run1.log），全部本地不提交；推送闸门与 CI 台账按 32-02 计划执行，C5-PROBE 行的键序契约未变
- **32-03（D1 裁定闸门）**：§F2 F2-CLASS (b) + §F3 F3 可复现两个标记行就位——V2 否定、V1 附条件可测、V3 序言数值（5550/4912/33µs）齐备；T-BLOCK 目标值的本机输入已采得，忙段数值的 hosted 三平台腿归 32-02
- **Blockers/Concerns**: I-helper abort 机制未定性（本机无断言文本摘录能力）；F2 (b) 归因带单次采集 caveat；两条腿的 ten-segment 数值缺口留在 WINDOWS.md #6

## Self-Check: PASSED

- 9/9 files verified on disk (4 committed code/docs files, SUMMARY, 3 local evidence logs — the two I-helper cells' missing rows are the recorded F3 datapoints, not missing files)
- 3/3 task commits verified as ancestors of HEAD (0518656, 5bdd100, c25a62f); plan ledger base 5fa95f7b → rev-list count 3 at SUMMARY write (closing metadata commit follows)
- Gates re-verified: Task 1 matrix log exactly 5 F2-REPRO rows; Task 4 collection log exactly 14 C5-PROBE rows (≥ 12 bar); 32-DECISIONS.md carries all three marker lines (F2-CLASS (b) / F2-ESCALATE not-required / F3); evidence untracked; .gitignore unchanged vs 093a154; analyzer --fatal-infos clean after the reorder

---
*Phase: 32-life-c-5-mpv-dispose*
*Completed: 2026-12-12*

## Amendment (2026-12-12): I-helper cell outcomes as recorded findings

**动机。** F2 分类落定（(b) 探针装配因子）后，子进程隔离的 ten-segment 采集暴露了 F3：I-helper 两细胞（V2 的 helper-isolate 承载，32-RESEARCH §4.2）在本机必崩/必挂——`I-helper:idle` 两次同签名 abort（exit 3、stderr 空），`I-helper:busy` 挂死 120 s 边界 kill。原 harness 把这类结局累积成套件失败（run1 末行 `Some tests failed.`），hosted 三平台腿将因此必红。用户裁定（计划修订 `93fe27d`，checker PASS）：I-helper 细胞的结局是一等记录数据——探针必须修复到 hosted 腿全绿，F3 作为逐腿数据照常捕获。

**契约（本修订的两条语义）。**

- **C5-FINDING 证据行**：凡细胞以非零退出、被 120 s exitCode.timeout 杀死、或 spawn 失败收场，harness 在转发该细胞的残余 C5-PROBE 行之后 print 恰好一行 `C5-FINDING ` + jsonEncode 有序表，键顺序 schema/cell/kind/exitCode/stderrTail/os（kind ∈ crash｜timeout｜spawn-error；timeout 优先于 crash——120 s 封顶触发即 timeout）。与 C5-PROBE/F2-REPRO 同一形制纪律：键顺序即契约、只进日志不进断言。
- **测得细胞契约（最终断言收窄为两条）**：(i) 转发的 `C5-PROBE {"schema":"c5-probe-1"` 行 ≥ 12；(ii) 除 I-helper 两细胞外的每个细胞 exit 0。I-helper 细胞照常运行、绝不 skip——通过产 C5-PROBE 行、崩溃/挂起产 C5-FINDING 行，静默丢弃禁止（崩溃细胞没有对应的 C5-FINDING 行才是 harness 缺陷）。红色测量细胞仍然套件失败。本修订不放松任何其它纪律：harness 注解恰好 1 处 15 分钟、fixture 0、零定时等待/retry/DateTime.now、零产品改动、F2-REPRO 契约一字不动、run1.log 凭据不覆盖不重跑。

**本机验证结果（`run2-amendment.log`，一次运行，5:22 wall）。** `dart analyze --fatal-infos` 干净（No issues found）；`dart test test/dispose_probe_test.dart` 全绿（`All tests passed!`）；14 行 C5-PROBE（全部 14 个非 I-helper 细胞测得，≥12 门过）+ 2 行 C5-FINDING（I-helper 结局在案）。零产品改动门按计划 Task 1 的既有排除惯用法执行（`':(exclude)**/.claude/**'`）：字面路径内唯一 diff 是三个会话机制自有的 tracked `.claude/state` 运行时文件（spawn 时已在、非本任务产物），排除后静默：

- `C5-FINDING {"schema":"c5-finding-1","cell":"I-helper:idle","kind":"timeout","exitCode":-9,"stderrTail":"","os":"windows"}`
- `C5-FINDING {"schema":"c5-finding-1","cell":"I-helper:busy","kind":"crash","exitCode":1,"stderrTail":"…c5_probe_cell.dart:255:20 / 651:5 <asynchronous suspension>…","os":"windows"}`

**F3 的逐次数据注记（如实）：** 本机本次结局与 run1 不同签名——`I-helper:idle` 这次未快速 abort 而是挂过 120 s 边界（timeout/-9；run1 两次为快速 abort exit 3），`I-helper:busy` 这次是 exit 1 的 Dart 侧崩溃（fixture helper 闭包栈，run1 为挂死 -9）。机制仍未定性；这正坐实了修订把结局改为逐腿逐次记录数据的动机——固定签名断言会把结局波动误报成套件红。

**hosted 腿预期。** 每腿 C5-PROBE 行为 14 条（I-helper 在该腿崩溃/挂起）或 16 条（通过）——≥12 门两种都满足，套件在所有腿上通过。32-02 的推送闸门与 32-03 的 D1 菜单把逐平台 I-helper 结局（C5-FINDING 行原文）作为 F3 数据点消费。本修订提交 `fix(32-01)` 只含 `dispose_probe_test.dart` 与本 SUMMARY（hash 见执行器返回）。
