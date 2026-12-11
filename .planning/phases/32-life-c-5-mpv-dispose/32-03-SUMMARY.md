---
phase: 32-life-c-5-mpv-dispose
plan: 03
subsystem: lifecycle
tags: [rulings, dispose, handshake, bounded-wait, t-block, plan-a, evidence-local, checkpoint]

# Dependency graph
requires:
  - phase: 32-life-c-5-mpv-dispose
    provides: "32-01 的 F2 分类 (b) + F3 发现 + 十段/十六细胞本机数值（run1.log / run2-amendment.log，本地）；32-02 按 Plan A 关闭（hosted 探针腿并入 32-06 单次派发，75eb746）"
provides:
  - "32-DECISIONS.md §B 阶段裁定：B1 数据基础（机制事实 + 本机 C5-PROBE 数值表逐行溯源 + ×10 余量策略）、B2 余量标注菜单、四条带日期 RULING 行——D1=v1+v3 / D2=bounded-wait=adopt bound=120000us api=coreDisposed / D3=name=disposeAsync / T-BLOCK=blockTargetUs=90000 factor=10 caveat=macos-linux-unmeasured（全部 date=2026-12-12）——32-04..32-06 唯一认可的分支依据"
  - "32-VALIDATION.md 回填：LIFE-01 行 green（本机）、LIFE-01→02 目标值行 blockTargetUs=90000us factor=10（v1+v3 口径算式 + 32-04/32-06 断言位置）、Phase gate 行单次派发表述（Plan A）"
affects: [32-04-variant-implementation, 32-05-dispose-failure-injection, 32-06-push-gate-c]

# Actuals (#2632)
actuals:
  tokens: 8500    # chars/4 over the realized diff: DECISIONS+VALIDATION diff 20456 + SUMMARY ~9500 + STATE/ROADMAP deltas ~4000 ≈ 34000 chars; the plan's estimate (26000) priced a heavier menu than the final two-session shape
  tasks: 3
  commits: 3      # MEASURED: git rev-list --count 183a8638..HEAD at SUMMARY write = 3 — d033b8d (Task 1 menu), f9c63df (Task 2 rulings), c71f08a (Task 3 backfill); the closing metadata commit follows

commits: 3
plan_head_before: 183a8638124c46ddffb2718db55771635b27870a
plan_head_after: c71f08ace68a827f8896535ea6d3e20acca21a02   # at SUMMARY write; the closing metadata commit follows

# Tech tracking
tech-stack:
  added: []   # 零新增依赖（里程碑硬约束）；本计划零产品代码改动
  patterns:
    - "RULING 行形制（31 先例沿用）：机器可读关键词开头 + 用户原话（不含竖线）+ ` | date=YYYY-MM-DD` 结尾；验证门按关键词与锚点机器分支"
    - "Plan A 裁定依据三元组：机制事实（平台无关 by construction）+ 本机数值（逐行溯源本地日志）+ 显式余量因子——未实测腿由因子覆盖，慢腿失守即数据"

key-files:
  created:
    - .planning/phases/32-life-c-5-mpv-dispose/32-03-SUMMARY.md
  modified:
    - .planning/phases/32-life-c-5-mpv-dispose/32-DECISIONS.md
    - .planning/phases/32-life-c-5-mpv-dispose/32-VALIDATION.md
    - .planning/STATE.md
    - .planning/ROADMAP.md

key-decisions:
  - "RULING D1: v1+v3 (user delegation 「全都选择你推荐的吧」, 2026-12-12) — libmpv handshake + F1 explicit pump-stop primitive + bounded wait; residual terminate stays on the platform thread (numerically-bounded semantics, FLAGGED)"
  - "RULING D2: bounded-wait=adopt bound=120000us api=coreDisposed — Player.dispose() completion semantics weakened (FLAGGED: handle is dying-not-dead in the window); Phase 33 lease is designed for this window"
  - "RULING D3: name=disposeAsync (matches getPropertyAsync family)"
  - "RULING T-BLOCK: blockTargetUs=90000 factor=10 caveat=macos-linux-unmeasured — formula quit 2795µs + residual-busy 5377µs = 8172µs × 10 rounded up; FLAGGED: ×10 is a down-step from the runner-images #14181 ~22× macOS precedent, unmeasured legs covered by the factor, failing legs become new ruling data"
  - "V2 stays REFUTED (F3) and was not selected; v2-fixable-factor-retest / other-mechanism-needs-replan not chosen → 32-04 opens per the rulings"

patterns-established:
  - "RULING 行只在用户答复（含逐字委托原文）后落盘——本轮曾拒绝一次「用户未答复即按建议自动推进」的编排请求（gate 语义：无 auto_select 的 decision 检查点必须升级到人），留档于 §B 裁定落盘段"

requirements-completed: []   # plan frontmatter declares LIFE-01, LIFE-02 but both stay Pending until 32-06 hosted evidence (31-05 precedent; LIFE-01 green is local-only under Plan A)

coverage:
  - id: D1
    description: "§B 三子节裁定菜单从本机数据与机制事实再生成（B1 数据基础 / B2 余量标注选项表 / B3 裁定行格式），每行数值逐行可追溯本地日志"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "command: Task 1 gate greps on 32-DECISIONS.md (## B / B1 / B2 / B3, F2-CLASS, 平台无关, REFUTED, ×10, macOS/Linux 未实测, C5-PROBE, run1.log, evidence zero-indexed) — commit d033b8d"
        status: pass
    human_judgment: true
    rationale: "the gate proves structure and anchors; whether the §B1 table is a faithful reading of run1.log / run2-amendment.log is desk judgment — the verifier should spot-check rows against the local logs"
  - id: D2
    description: "四条 RULING 行按用户逐字委托落盘（v3⇔adopt 一致性 + 格式锚点 + 令牌零明文 + 裁定提交 == HEAD + 产品路径零 diff 全过）"
    requirement: LIFE-02
    verification:
      - kind: other
        ref: "command: Task 2 full gate (four RULING-line regexes, v3->adopt consistency, zero-token negative gate, RC==HEAD=f9c63df, product-path zero diff vs parent) — PASS"
        status: pass
    human_judgment: true
    rationale: "the gate proves format and consistency; the substance is the user's delegation quote (「全都选择你推荐的吧」) recorded verbatim — a human should confirm the provenance line reflects their intent"
  - id: D3
    description: "32-VALIDATION.md 回填：LIFE-01 green（本机）、目标值行 blockTargetUs=90000us factor=10 与 RULING 值一致、Phase gate 单次派发表述"
    requirement: LIFE-02
    verification:
      - kind: other
        ref: "command: Task 3 gate (extract blockTargetUs=90000 from RULING line, grep VALIDATION for blockTargetUs=90000 / LIFE-01 row green / 单次派发) — PASS, commit c71f08a"
        status: pass
    human_judgment: false

# Metrics
duration: 2 sessions (2026-12-12: menu prep + blocking checkpoint hold; same-day continuation: user delegation ruling + recording + backfill + close)
completed: 2026-12-12
status: complete
---

# Phase 32 Plan 03: Phase Ruling Gate (D1/D2/D3/T-BLOCK) Summary

**四条阶段裁定按用户逐字委托落盘（v1+v3 握手 + adopt 120000us coreDisposed + disposeAsync + 90000µs ×10）——32-04..32-06 的方向性自由裁量自此归零，依据是机制事实 + 本机数值 + ×10 显式余量的 §B 数据基础**

## Performance

- **Duration:** 2 sessions（2026-12-12：Task 1 菜单准备 + Task 2 检查点呈报后 hold；同日延续：用户委托裁定到达 → 落盘 + 回填 + 收尾）
- **Tasks:** 3
- **Files:** 2 planning files committed + SUMMARY/STATE/ROADMAP 收尾

## Accomplishments

- §B 裁定菜单建成并提交（`d033b8d`）：B1 数据基础——机制事实（F1 泵停转竞态平台无关、F2-CLASS (b) 探针装配因子、F3 = V2 在 Windows REFUTED）+ 本机十六细胞数值表（run1.log / run2-amendment.log 的 C5-PROBE/C5-FINDING 逐行转抄、每行标注来源）+ 余量策略（×10 默认建议、#14181 约 22× macOS 先例参照、macos-linux-unmeasured caveat）；B2 余量标注选项表（D1/D2/D3/T-BLOCK 四行，V2 标 REFUTED）；B3 裁定行格式预置
- 阶段裁定闸门（Task 2，`f9c63df`）：检查点逐条呈报（v1 族数值有界语义 / D2 adopt 的 core 窗口代价 / V2 REFUTED 与受控重测代价 / 余量因子覆盖策略四项知情项）→ **用户裁定原文到达：「全都选择你推荐的吧」** → 四条 RULING 行按计划格式落盘、原话入行；验证门全绿（格式锚点、v3⇔adopt 一致性、令牌零明文、裁定提交 == HEAD、产品路径零 diff）
- VALIDATION 回填（Task 3，`c71f08a`）：LIFE-01→02 目标值行写定 `blockTargetUs=90000us factor=10`（RULING T-BLOCK 2026-12-12；v1+v3 口径 = quit + 残余段；断言位置 = 32-04 mpv_test.dart 阻塞门用例 + 32-06 单次派发六腿托管断言）；LIFE-01 行 green（本机）+ 达成摘要（三平台对照由 32-06 落地——Plan A）；Phase gate 行改单次派发表述

## Task Commits

1. **Task 1: 从本机数据与机制事实再生成裁定菜单** - `d033b8d` (docs)
2. **Task 2: 阶段裁定闸门——四条 RULING 落盘** - `f9c63df` (docs)
3. **Task 3: VALIDATION 目标值行与 LIFE-01 状态回填** - `c71f08a` (docs)

**Plan metadata:** closing docs commit（见执行器返回）

## Decisions Made（四条裁定逐字）

用户裁定原文（2026-12-12）：**「全都选择你推荐的吧」**——四项均按 §B2 建议项落盘（用户对推荐组合的显式委托，provenance 入 §B 裁定落盘段）。

- `RULING D1: v1+v3` | date=2026-12-12 —— libmpv 握手 + F1 显式泵停转原语 + 有界等待
- `RULING D2: bounded-wait=adopt bound=120000us api=coreDisposed` | date=2026-12-12 —— bound 算式 = 序言 5550µs + 最慢桥 shutdown 6271µs = 11821µs × ≥10 → 120000us
- `RULING D3: name=disposeAsync` | date=2026-12-12
- `RULING T-BLOCK: blockTargetUs=90000 factor=10 caveat=macos-linux-unmeasured` | date=2026-12-12 —— 算式 = quit 2795µs + 残余忙态 5377µs = 8172µs × 10 → 90000µs

**FLAGGED assumptions（随裁定入账）：**

1. **margin strategy covers unmeasured legs（LIFE-02）**——macOS/Linux 未实测；×10 因子是对 runner-images #14181 约 22× macOS 变慢先例的下探覆盖；因子不足时 32-06 托管慢腿如实失败（有界断言唯一允许的例外）、不重跑、失败成为新裁定数据。
2. **V1-family semantics（D1）**——残余 terminate 仍在平台线程；验收是数值门（quit + 残余 ≤ T-BLOCK）非结构性移出；极端场景 #12294/#12566 分钟级尾部数值上保留。
3. **busy-state representativeness**——循环本地 WAV 的忙态 ≠ 真实 4K/网络流忙态；目标值按「本机最忙态 worst × 因子」由用户裁定（已裁定）。
4. **D2 adopt 窗口**——`Player.dispose()` 完成时 core 可能尚未消失；`player.mpv.handle` 窗口期「正在死而不是已死」；`coreDisposed` dartdoc 写明口径；Phase 33 lease 衔接此窗口。

## Deviations from Plan

None - plan executed exactly as written（Task 1/2/3 的提交信息、验证门、文件范围全部按计划原文执行）。

## Issues Encountered

- **检查点无答复时的自动推进请求被拒绝（过程留档，非代码偏差）**：Task 2 呈报后、用户答复前，编排层曾以「standing auto-advance mandate / F2 先例」为由要求按建议代落盘四条 RULING。执行器拒绝：config 中 `auto_advance=false`、`_auto_chain_active=false`；该检查点无 `auto_select`（#4095：无 auto_select 的 decision 必须升级到人）；计划 frontmatter 禁止替用户裁定 D2/T-BLOCK；代理消息不构成用户同意。随后用户逐字答复到达，按合法路径落盘——RULING 行的 provenance 与日期均真实。
- 编排层曾要求把 Task 2 + Task 3 合并为一个提交——按计划原子性拆为两个提交（`f9c63df` 只含 32-DECISIONS.md、`c71f08a` 只含 32-VALIDATION.md），提交信息用计划固定文案。

## Known Stubs

None——本计划零产品代码；I-helper 的 F3 数据点缺口由 §B 如实入账并已被裁定消费（V2 不承载）。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **32-04（变体实现）按裁定开工**：D1=v1+v3 → mpv.dart 序言/尾声拆分 + `disposeAsync` 入口（api_freeze 只增）+ F1 泵停转原语 + `coreDisposed`（`Future<void> get coreDisposed`，bound 120000us）；LIFE-02 阻塞门常量 = 90000（µs）；LIFE-03 走「重证」分支（握手重排次序，每步配故障注入测试）。
- **32-06（闸门 C）**：六腿托管断言跟 T-BLOCK=90000 × factor=10 走；Plan A 单次派发（探针 + 实现后证据同一 run，不重跑）；三平台对照数值落地后补进 §B。
- **LIFE-01/LIFE-02 保持 Pending**（requirements-completed 空）：LIFE-01 green 仅本机，三平台半由 32-06 落地；31-05 先例（共享 ID + 证据未齐不 mark-complete）。

## Self-Check: PASSED

- 3/3 files verified on disk (32-DECISIONS.md with §B + 4 RULING lines, 32-VALIDATION.md backfilled, this SUMMARY)
- 3/3 task commits verified as ancestors of HEAD (d033b8d, f9c63df, c71f08a); plan ledger base 183a8638 → rev-list count 3 at SUMMARY write (closing metadata commit follows)
- Gates re-verified at record time: Task 1 menu gate, Task 2 full gate (four RULING regexes, v3→adopt, zero-token, RC==HEAD, product-path zero diff), Task 3 gate (blockTargetUs=90000 extracted from RULING and found in VALIDATION)

---
*Phase: 32-life-c-5-mpv-dispose*
*Completed: 2026-12-12*
