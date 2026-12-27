# API Coverage — Phase 37 ROUT GSD 任务路由 Skill

No external API integration: Phase 37 only writes one local, untracked Markdown skill (.claude/skills/mpv-kit-task-router/SKILL.md) that routes tasks; it calls no external API and changes no product code.

检测器实测（`gsd-core/bin/lib/api-coverage.cjs --json`，scope = ROADMAP「Phase 37」小节 + 37-01-PLAN 全文）：

- 规划期全量检测（2026-12-27，PLAN 定稿提交 `d512282` 之后、本文件写入之前）：`{"detected":false,"signals":[]}`（未被跳过，scope 已读；检测器退出码 1 = 「无接入」判定）。
- 写入本声明之前 `check api-coverage.verify-pre 37 --raw`：`{"block": false, "passed": true, "coverage_present": false, "detected": false, "message": "api-coverage: no external-API integration detected; coverage matrix not required"}`。
- 写入本声明之后复测（2026-12-27）：`{"block": false, "passed": true, "coverage_present": true, "matrix": "COVERAGE.md", "none_declared": true, "detected": false, "message": "api-coverage: COVERAGE.md declares no external API integration — matrix not required"}`（声明被识别为「无接入」声明，矩阵不需要）。

本声明保留在案，作为「本阶段无外部接入面」的明确决定；`workflow.api_coverage_gate` 未关闭，封存期的 `check api-coverage.verify-pre` 以本文件通过。Skill 定稿文本（PLAN 的 `skill_text` 块）在执行期由 V-11a 单独过同一检测器（断言 `detected === false`）。
