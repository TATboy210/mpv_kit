# Phase 29: 死代码与潜伏 bug 清理 - Discussion Log

> **Audit trail only.**

**Date:** 2026-12-03
**Phase:** 29-bugcln
**Areas discussed:** 保护面张力, SC3 行为边界, 修复分级, todos 归宿

---

## 保护面张力

| Option | Description | Selected |
|--------|-------------|----------|
| 允许外科修复 | #4/#5 缺陷级修复 + golden 重验；架构零触碰 | ✓ |
| 严格剔除 | 不修，documented-wontfix/filed | |

**User's choice:** 允许外科修复
**Notes:** 核心张力——最有价值的缺陷（#4 PickBackBuffer 坏帧、#5 dispose 卡死）恰在保护面内。用户许可「只修缺陷级问题，架构设计零触碰」。

## SC3 行为边界

| Option | Description | Selected |
|--------|-------------|----------|
| 分段措辞 | 死代码移除零行为变化；缺陷修复逐条带测试 | ✓ |
| 严格零变化 | 全阶段零行为变化（缺陷不能真修） | |

**User's choice:** 分段措辞（推荐）

## 修复分级

| Option | Description | Selected |
|--------|-------------|----------|
| 按建议分级 | 真修 6-8 / wontfix 3-4 / filed 3-4，计划阶段逐条复审 | ✓ |
| 只清不修 | 全部 wontfix/filed | |

**User's choice:** 按建议分级（推荐）

## todos 归宿

| Option | Description | Selected |
|--------|-------------|----------|
| 并入清算 | 7 条按性质 file/closed | ✓ |
| 不动 | 留 pending | |

**User's choice:** 并入清算（推荐）
