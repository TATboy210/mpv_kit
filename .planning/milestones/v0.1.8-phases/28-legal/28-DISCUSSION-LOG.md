# Phase 28: LEGAL 合规与发布 - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.

**Date:** 2026-12-03
**Phase:** 28-legal
**Areas discussed:** RE 姿态文档落点与公开性, README 虚假声明修正口径, LEGAL-01 报告审查形式

---

## RE 姿态文档落点与公开性

| Option | Description | Selected |
|--------|-------------|----------|
| 仅本地 | .planning/ 不入库不公开，对外无承诺文本 | ✓ |
| 入仓公开 | docs/reverse-engineering/ 守门 README，cleanroom 惯例免责声明 | |

**User's choice:** 仅本地
**Notes:** 用户否决了编排者的 cleanroom 公开建议——延续其法律敏感风格：对外只留事实性声明（NOTICE/README），治理承诺留本地。P1-P5 红线的机器门仍强制执行。

## README 虚假声明修正口径

| Option | Description | Selected |
|--------|-------------|----------|
| 指向 NOTICE | 一句话指向 NOTICE，单一事实源 | ✓ |
| 内嵌清单 | README 内嵌完整三方许可清单 | |

**User's choice:** 指向 NOTICE（推荐）

## LEGAL-01 报告审查形式

| Option | Description | Selected |
|--------|-------------|----------|
| 抽查承重节 | 细审 §3/§7/§8 + 其余编排者汇报，2-3 轮 | ✓ |
| 逐节汇报 | 8 节逐节点头，最严 | |
| 自读全批 | 用户自读全文后一次批 | |

**User's choice:** 抽查承重节（推荐）

## Claude's Discretion

- 姿态文档章节结构与文件名、NOTICE Anime4K 条目措辞、release.yml 注释清理边界

## Deferred Ideas

- 7 条无关 todos 留 pending
