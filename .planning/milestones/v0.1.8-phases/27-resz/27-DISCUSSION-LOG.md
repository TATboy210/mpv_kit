# Phase 27: RESZ 平滑分辨率切换调查 - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-12-02
**Phase:** 27-resz
**Areas discussed:** RESZ-03 实测范围, Ghidra 时间盒, REAL-SWITCH 节奏, 报告语言, 量化判据, 待办折叠, resz-evidence 事故处置

---

## RESZ-03 实测范围

| Option | Description | Selected |
|--------|-------------|----------|
| 实测移出 Phase 27 | 纯案头：溯源链 + Ghidra 静态比对 + 技术细节入记忆 + 报告；实测挪进 RESZ-F1 | ✓ |
| 留轻量可选腿 | 案头全做 + 只复用现成 resize_lab 做轻量对照（计划里标可选） | |
| 实验照跑 | 维持路线图现状，扩展 resize_lab 实测版本对照 | |

**User's choice:** 实测移出 Phase 27
**Notes:** 用户先以自由文本表达意图「这个阶段搜集相关的信息以及技术细节以及数据存进记忆，不需要执行动作」；首轮我按 best-judgment 先执行后被用户纠正「还没回答」，重问后确认选择。量化判据问题随之作废。

## Ghidra 时间盒

| Option | Description | Selected |
|--------|-------------|----------|
| 半天（4h）硬顶 | 超时交「带命名问题的疑点清单」报告 | ✓ |
| 一天 | 更大概率出结论但烧时间 | |
| 到有结论为止 | 无预算 | |

**User's choice:** 按推荐定（4h 硬顶）
**Notes:** 用户在灰区批量回答中勾选「Ghidra 时间盒按推荐定」。

## REAL-SWITCH 节奏

| Option | Description | Selected |
|--------|-------------|----------|
| 混合：自动 20 次 + 手动数次 | 跑步机出统计 + 真球场做体感 | ✓ |
| 自动定时 | 纯跑步机 | |
| 手动触发 | 纯真球场 | |

**User's choice:** 按推荐定（混合节奏）
**Notes:** 因 D-01 实测移出，此设计随阶梯实验设计一并归档给 RESZ-F1 采纳。

## 报告语言

| Option | Description | Selected |
|--------|-------------|----------|
| 中文正文 + 关键术语英文 | 仓库惯例英文但受众是用户本人 | ✓ |
| 英文 | 与仓库惯例一致 | |
| 双语 | 全量双语成本高 | |

**User's choice:** 未单独确认，按推荐执行（中文正文 + 关键术语带英文原文）
**Notes:** 用户批量回答未涉及此项且未反对推荐值；记录为 Claude discretion。

## 待办折叠

| Option | Description | Selected |
|--------|-------------|----------|
| 折叠 resize-front 卡顿诊断 | keep_front 重分配路径的真实病例，假说库输入 | ✓ |
| 不折叠 | 留在待办堆 | |

**User's choice:** 折叠（推荐）
**Notes:** 用户先问「resize-front 是什么？」，经解释（keep_front/AllocateRing 纹理环重分配实测形态）后选择折叠。

## resz-evidence 事故处置

| Option | Description | Selected |
|--------|-------------|----------|
| 历史彻底清除 | force push 重写分支历史 + 记录 by-SHA 残余 | ✓ |
| 仅移除跟踪 | 新提交删除，历史保留 | |
| 保留现状 | 接受入库（需改 README local-only 声明） | |

**User's choice:** 历史彻底清除
**Notes:** 事故：Phase 26 收官提交 6c79169 误将 12 件证据 force-add 入公开仓库；已按用户指令以 8a746bc force-push 清除；远端 by-SHA 直链残余（GitHub GC 时机不可控）如实记录于 CONTEXT D-06。用户追问「历史彻底清除对这个依赖有无影响」，已逐项确认依赖链零影响（pub.dev 包、v0.1.6-pre tag、bundle pin、CI 证据引用锚均在重写范围外）。

## Claude's Discretion

- 报告语言具体执行形态（中文正文 + 关键术语英文原文）
- 阶梯实验设计文档的具体结构与归档位置（RESZ-F1 输入）

## Deferred Ideas

- 6 条 reviewed-not-folded todos（GTX 960 D3D11 慢、Nyquist 缺口、HUD 面板等）——见 CONTEXT deferred 节
