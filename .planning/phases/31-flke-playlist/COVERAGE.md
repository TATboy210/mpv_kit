# API Coverage — Phase 31 FLKE playlist 测试竞态根因加固

No external API integration: 本阶段不接入任何外部 API/SDK/服务——唯一的「API」是 packages/mpv_kit 自己的 Dart 类 `Player`；libmpv 是既有的钉住原生依赖（零新增依赖），`gh` 只是读取 CI 证据的本机 CLI。

检测器实测（`gsd-core/bin/lib/api-coverage.cjs --json`，scope = ROADMAP「Phase 31」小节 + 31-01 … 31-05 五份 PLAN 全文）：

- 规划中第一次全量检测：`{"detected":true}`，唯一信号是 `(surface)+api`——31-02 里的措辞「Player API」被当成 `<Service> API`；它指的是第一方的 `Player` 类，属于检测器误报。已把那两处措辞改成「`Player` 方法」。
- 定稿复测：`{"detected":false,"signals":[]}`（未被跳过，scope 已读）。
- 规划修订后复测（2026-12-05，按 checker 反馈修订：前置条件按 pathspec 收窄到产品内容、闸门 A 增两项范围裁定 S1 / S2 等）：scope 同上重建后仍为 `{"detected":false,"signals":[]}`（未被跳过，scope 已读）；`check api-coverage.verify-pre` 仍为 `passed: true`、`none_declared: true`。
- 规划打磨后复测（2026-12-05，按第二轮 checker 的 INFO 建议打磨：100 次循环命令移入任务动作、两个多用例的显式超时与相应防护门、D2 的重新规划关键词等，接入面没有任何变化）：scope 同上重建后仍为 `{"detected":false,"signals":[]}`（未被跳过，scope 已读）；`check api-coverage.verify-pre` 仍为 `passed: true`、`none_declared: true`。

本声明保留在案，作为「本阶段无外部接入面」的明确决定；`workflow.api_coverage_gate` 未关闭，封存期的 `check api-coverage.verify-pre` 以本文件通过（规划时实跑：`passed: true`、`none_declared: true`）。
