# Phase 24: LCYC 基线重验 - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.

**Date:** 2026-11-30
**Phase:** 24-lcyc
**Areas discussed:** 真机耐久执行方式, 待办折叠, delta 判定规则（全部按默认口径采纳）

---

## 真机耐久执行方式

| Option | Description | Selected |
|--------|-------------|----------|
| executor 自动驱动本机 | 先例 Phase 17；环境阻塞时降级 UAT | ✓ |
| UAT 人工清单 | verify-work 流程人工跑 | |

**User's choice:** 按默认确认（executor 自动驱动）
**Notes:** 用户对默认口径整体确认（AskUserQuestion "按默认确认"）

---

## 待办折叠

| Option | Description | Selected |
|--------|-------------|----------|
| 不折叠（LCYC-02 等价语义，RBE 补填属新工作） | 7 条全部留 pending | ✓ |
| 折叠 RBE/review 类 | 扩大本阶段 scope | |

**User's choice:** 按默认确认（不折叠）
**Notes:** RBE 类记录为未来渲染加固阶段候选

---

## delta 判定规则

| Option | Description | Selected |
|--------|-------------|----------|
| 数据门禁 + 记录制（SC3 既定） | expected-difference 记录 → 重定基线，VERIFICATION 呈报 | ✓ |
| 需用户逐项确认重定基线 | 更强人工介入 | |

**User's choice:** 按默认确认（数据门禁 + 记录制）
**Notes:** 路线图 SC3 规则重申

---

## Claude's Discretion

- 本地/CI 执行编排、golden 清单形式、shader-cache 断言证据形态、soak 编排、UAT 降级判据

## Deferred Ideas

- 无新增（讨论按默认口径收口；7 条 reviewed-not-folded 见 CONTEXT.md）
