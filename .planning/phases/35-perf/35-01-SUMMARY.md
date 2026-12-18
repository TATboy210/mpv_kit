---
phase: 35-perf
plan: 01
subsystem: PERF-01 baseline + PERF-02 triage ledger
tags: [perf, baseline, working-set, private-bytes, dead-code-triage, ledger, blocking-checkpoint]
requires:
  - "35-PATTERNS.md (f284950) — 10/10 analogs + three planner risks"
  - "35-02..04-PLAN.md (d2b749c) — the plan set this plan opens"
  - "v0.1.1 BASELINE.md + docs/perf/2026-11-07-1080p-memory.md (gate caliber precedent)"
  - ".planning/phases/34-thmb/deferred-items.md (P34 14 deferred + Mimosa triage + dispose_probe)"
provides:
  - "35-DECISIONS.md D35-1..D35-5 (variance gate / caliber separation / L3 annotation route / thumbnail engine as gated candidate source / dispose_probe open)"
  - "35-BASELINE.md PERF-01: 3×600s independent collections × WS+PrivateBytes, variance 1.51% PASS (D35-1); 250 MB gate judged **FAIL under the user's SI ruling** (peaks 244.5/248.2/244.9 MiB vs 238.42 MiB, +6.1/9.8/6.5 MiB) — binary reading PASS retained as comparison column"
  - "35-TRIAGE.md PERF-02: methodology disclosure (stale graph re-verified per-candidate), §1 15-row disposition table, §2.1 deletion candidates = **0 (empty-list lawful close)**, §2.3 mpv_kit_video 补课 (no wholesale exclusion), §2.4 P34 14 rows chained (L3=annotation per D35-3), §3 dual api_freeze baseline rc=0, §4 barrel snapshots, late-finding discipline — **LOCKED per user ruling 「照单锁定（推荐）」**"
  - "Two checkpoint answers recorded verbatim (ledger lock + SI gate reading) — 35-02 authorization surface ready; 35-03 optimization elevated to mandatory path by the SI FAIL"
affects:
  - "35-02 (executes D35-3 annotation + re-green gates on the locked empty-deletion ledger)"
  - "35-03 (MANDATORY optimization path: ≥10 MiB reduction target from L5/L9/L10/L12 + attribution-window candidates; SI FAIL is its mandate)"
  - "35-04 (final Mimosa rescan + PERF-01 caliber re-test against this FAIL baseline)"
tech-stack:
  added: []
  patterns:
    - "checkpoint answers recorded verbatim into the gated artifacts (TRIAGE LOCKED block + BASELINE gate-ruling block) — the artifacts carry the ruling, not the chat log"
key-files:
  created:
    - .planning/phases/35-perf/35-DECISIONS.md
    - .planning/phases/35-perf/35-BASELINE.md
    - .planning/phases/35-perf/35-TRIAGE.md
  modified:
    - .planning/phases/35-perf/35-VALIDATION.md
decisions:
  - "D35-1..D35-5 as planned (planner rulings transcribed, zero new ruling freedom)"
  - "Gate reading = SI (user ruling 2026-12-18 「SI 读法（严格）」) → PERF-01 verdict FAIL recorded with stop-and-report fulfilled; binary PASS retained as comparison column"
  - "Ledger = locked as tabled (user ruling 「照单锁定（推荐）」) — empty deletion list is the lawful close"
metrics:
  duration: ~70min (executor 56min + checkpoint + closeout)
  completed: 2026-12-18
  tasks: 3
  files: 6
status: complete
actuals:
  tokens: 3000
  tasks: 3
  commits: 4   # 09fe4f6 rulings, d556bfe baseline, 9e8ea72 triage, closeout (this commit)
plan_head_before: 2d1e93b
plan_head_after: FILLED-AT-COMMIT-TIME
requirements-completed: [PERF-01, PERF-02]
coverage:
  - id: D1
    description: "D35-1..5 rulings in 35-DECISIONS.md"
    requirement: "PERF-01, PERF-02"
    verification:
      - kind: automated
        ref: "grep -c 'DECISION D35-' = 7 >= 5"
        status: pass
    human_judgment: false
  - id: D2
    description: "PERF-01 baseline + gate judgment"
    requirement: "PERF-01"
    verification:
      - kind: manual-real-machine
        ref: "35-BASELINE.md 3-run table + variance PASS 1.51% + SI-reading FAIL with user ruling recorded verbatim"
        status: pass
    human_judgment: true
    rationale: "gate reading is the user's adjudication — ruled SI (strict) → FAIL recorded, 35-03 elevated to mandatory"
  - id: D3
    description: "PERF-02 triage ledger"
    requirement: "PERF-02"
    verification:
      - kind: automated
        ref: "34-REVIEW ×22 >= 14; LOCKED present; thumbnail export rows ×8 >= 8"
        status: pass
    human_judgment: false
  - id: D4
    description: "Ledger line-by-line lock (deletion authorization)"
    requirement: "PERF-02"
    verification:
      - kind: human-decision
        ref: "35-TRIAGE.md LOCKED block — 「照单锁定（推荐）」 verbatim"
        status: pass
    human_judgment: true
    rationale: "S5 deletion authorization — answered by the user directly"
---

# Phase 35 Plan 01: PERF-01 基线 + PERF-02 台账锁定 Summary

**One-liner:** 基线三 run 双指标落档（方差 1.51% PASS；250 MB 门按用户 SI 裁定判 **FAIL**——峰值超门 6.1–9.8 MiB，停下汇报已履行，35-03 升格必做）；台账十五行处置 + 空删除表经用户「照单锁定」——35-02 授权面就绪，晚发现纪律武装。

## Performance

- **Duration:** ~70 min（执行器 56 min + 检查点 + 收口）
- **Tasks:** 3/3（Task 3 止于 blocking checkpoint，用户裁定后收口）
- **Files:** 6（三新建 + VALIDATION 回填 + 本 SUMMARY + LOCKED/裁定追加）

## Task Commits

1. **Task 1** — `09fe4f6` docs(35-01): D35-1..5 rulings（grep 7 ≥ 5）
2. **Task 2** — `d556bfe` docs(35-01): PERF-01 baseline（三 run 表 + 方差 + 归因节 + D2-R1 逐字转写）
3. **Task 3 呈报半边** — `9e8ea72` docs(35-01): PERF-02 triage — LOCKED PENDING
4. **收口** — 本提交（LOCKED 逐字 + SI 裁定入档 + SUMMARY + VALIDATION 回填）

## 基线数值（35-BASELINE.md 全文为准）

| run | Peak WS (MiB) | Private Bytes 峰值 | 判定 |
|---|---:|---:|---|
| run1 | 244.5 | 776.4 | SI 超门 +6.1 |
| run2 | 248.2 | 783.1 | SI 超门 +9.8 |
| run3 | 244.9 | 664.7 | SI 超门 +6.5 |

方差 (max−min)/median = **1.51% ≤ 5% PASS**（D35-1）；250 MB 门 = **FAIL**（用户 SI 裁定，逐字入档）。

## 台账要点（35-TRIAGE.md 全文为准）

- 删除候选 **0 条**（旧候选证伪 + analyzer 五范围零告警互证）→ 零删除合法收口
- §1 十五行：L3 注解（D35-3）/ 4 条 PERF-04 候选源 / 10 条关闭→登记 / DPP-1 开列
- §2.3 mpv_kit_video 补课完成（29 期整体排除已纠正，逐条分类）
- §3 冻结基线：两包 api_freeze rc=0
- **LOCKED：「照单锁定（推荐）」逐字入档**；晚发现纪律武装

## 检查点答案（逐字）

1. 台账锁定：「照单锁定（推荐）」
2. 250 MB 读法：「SI 读法（严格）」→ FAIL 判定 + 35-03 必做升格

## Deviations

1. 并行提交 `2d1e93b`（WINDOWS.md 行 21/22，协调方所落）穿插于执行器三提交之间——三提交未受影响；提交计数续测量从 `2d1e93b..HEAD`。
2. Task 2 verify 门 `^**Tree:` BRE 在 ugrep 别名下非法——GNU grep 3.0 通过并计数，照实记 VALIDATION（未改文档）。
3. GSD 状态动词（state.advance-plan 等）在执行器环境不可用——由本收口补齐（SUMMARY/状态推进在本提交内完成）。

## Self-Check: PASSED（D2 带用户 SI 裁定的 FAIL 判定——停下汇报已履行）

---
*Phase: 35-perf*
*Completed: 2026-12-18*
