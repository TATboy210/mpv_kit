# Phase 29: 死代码与潜伏 bug 清理 - Context

**Gathered:** 2026-12-03
**Status:** Ready for planning

<domain>
## Phase Boundary

v0.1.9 首阶段：全库死代码清扫（code-review-graph `dead_code` 辅助 + 人工复核）与已知缺陷
逐条清算——CONCERNS.md 12 项（#2 已被 Phase 28 顺手修复）+ 23-REVIEW-DISPOSITION 5 项
open + Mimosa 审计移交 1 项（tools/check_route_probe.py:431）+ 7 条 pending todos。
每条归宿为 fixed（带修复提交与测试）/ documented-wontfix（带理由）/ filed（带跟踪位置），
无一悬空。保护面（统一 RenderBackend 生命周期、平台原生后端、golden 测试）架构设计零触碰；
保护面内的缺陷级外科修复经用户许可（D-01）+ golden 重验执行。清理完成后 PATCH-DRIFT、
api_freeze、bundle_test 与受影响包测试复绿。

</domain>

<decisions>
## Implementation Decisions

### 保护面内的真实缺陷
- **D-01: 允许外科修复**——保护面内的缺陷级问题（#4 PickBackBuffer release 兜底坏帧、
  #5 dispose 同步销毁卡死）允许**缺陷级外科修复**（一行/小范围加固，不改架构设计），
  每条修复必须附带 golden 全套重验（LCYC 门）证明零回归。保护面的架构设计、接口形态、
  生命周期语义仍绝对零触碰。用户原话依据：「一定要能正常工作」——坏帧/卡死正是
  「不正常工作」。#4 有现成修法（CONCERNS 建议 4：返回 -1 跳帧降级）；#5 属设计级
  改动（异步销毁重设计），默认 filed 到专门计划，计划阶段可由用户晋升为修 —
  **Reversibility:** reversible — 外科修复是局部加固，golden 门保证可回退验证

### SC3 措辞分段
- **D-02: 分段行为边界**——「行为零变化」限定于**死代码移除部分**（零行为变化可证）；
  **缺陷修复部分**逐条带测试证明改进（修的是坏行为）。替代原 SC3 的笼统「行为零变化」
  措辞（那个措辞会让缺陷无法真修）— **Reversibility:** reversible

### 修复范围分级
- **D-03: 按建议分级 + 计划阶段用户复审**——编排者建议分级：真修（小而可测）≈6-8 项
  （#4、#10 events null-check、#12 PostMessageW 泄漏、WR-01 UPSTREAM 台账行、
  IN-03 gen_options 口径、check_route_probe.py:431 路径收容、IN-02 残余 publish
  concurrency 组、#13 bt/ 注释说明）；wontfix 带理由 ≈3-4 项（#7 vendored 树负担、
  #11 PATH 变更为有意行为补注释、#8 残余 legacy v2.0/v3.0 doc tags、#3 hot-restart
  NativeFinalizer dev-only）；filed ≈3-4 项（#5 dispose 异步化、#6 method channel
  陈旧指针守卫、#9 mobile 平台、GTX 960 D3D11 调查等）；已被 Phase 28 顺手修复的
  （#2 README、IN-01 prerelease、WR-02 CHANGELOG、IN-02 的 timeout 部分）直接标
  fixed-by-28。**最终分级表在计划阶段逐条呈用户复审后锁定** — **Reversibility:** reversible

### todos 并入
- **D-04: 7 条 todos 并入清算**——resize-front 已在 Phase 27 处理（标 closed）；
  其余 6 条按性质 file 到对应未来位置（GTX 960 D3D11 调查、Nyquist 缺口、macos
  screenshot oracle、HUD 面板、Phase 12 follow-ups、D3D11-vs-Vulkan），
  不在本阶段实施 — **Reversibility:** reversible

### Claude's Discretion
- 死代码清扫的具体执行顺序（dead_code 报告 → 人工复核 → 分批删除）
- wontfix 条目的 CONCERNS/文档标注格式
- filed 条目的跟踪位置选择（CONCERNS 表状态列 / Future Requirements / todo 留档）

### Folded Todos
- 7 条 todos 并入（D-04）：resize-front→closed；GTX 960 D3D11→filed；Nyquist RBE 缺口→filed；
  macos oracle→filed；HUD 面板→留 pending（example 增强，非缺陷）；Phase 12 follow-ups→filed；
  D3D11-vs-Vulkan→filed

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### 清算对象清单
- `.planning/codebase/CONCERNS.md` — 12 项已知缺陷（#2 已由 14d7771 修复；#4 的现成修法在
  建议第 4 条；#8 的 pin/header 部分已被 Phase 28 解决，残余 trigger/tags/tags 注释）
- `.planning/phases/23-vendor/23-REVIEW-DISPOSITION.md` — WR-01/WR-02/IN-01/IN-02/IN-03
  5 项 open（WR-02/IN-01 已被 Phase 28 解决，需标 fixed-by-28）
- `C:\Users\REDACTED\.mimosa\security-scans\project-019a85669086c9c40c8c3f00\scan-2026-12-02T17-56-34.133Z-6c552b82364e\report.md` —
  Mimosa 深度审计（12 条建议，11 条 vendored 上游不进发布面；check_route_probe.py:431 移交本阶段）
- `tools/check_route_probe.py:431` — Mimosa 移交的路径收容修复对象

### 门禁与保护面
- `.planning/phases/24-lcyc/24-VERIFICATION.md` — golden 冻结基线（D-01 外科修复的重验标准）
- `.planning/ROADMAP.md` §Phase 29（SC 已按 D-02 分段措辞修正）+ §v0.1.9 里程碑约束
- `.planning/REQUIREMENTS.md` §BUGCLN（BUGCLN-01/02）

### 记忆与保护面规则
- C:\Users\REDACTED\.zcode\cli\memories\projects\mpv_kit-b10fc94a5282b63c\memory\mpv-kit-protected-surface.md —
  硬约束原文与「一定要能正常工作」依据

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- code-review-graph MCP 已建图（scope 到 packages/，vendored 树主导需绕开）——
  `refactor_tool mode=dead_code` + `find_large_functions` 辅助定位
- Phase 24 golden 测试套件（dispose/resize soak、8K endurance）——D-01 修复的重验工具
- CONCERNS 建议第 4 条已含 #4 的完整修法与测试要求（ring exhaustion fault test）

### Established Patterns
- 外科修复 + golden 重验 = Phase 24 建立的 LCYC 门模式
- REVIEW-DISPOSITION 表格格式（severity/finding/disposition/notes）用于逐条归宿记录
- Mimosa 报告的 findings.json 结构可直接 grep 定位移交条目

### Integration Points
- `tools/check_patches.sh`（PATCH-DRIFT 门）——死代码清扫若触及 native/ 需复跑
- `packages/*/test/` 各套件——修复的测试落点
- `.planning/WINDOWS.md` 破窗台账——wontfix/filed 条目的备选归宿

</code_context>

<specifics>
## Specific Ideas

- 用户对外科修复的许可措辞：「保护面架构设计零触碰，只修缺陷级问题」——计划里每条
  保护面内修复都要标注「架构零触碰证明」（改动行与架构接口的距离）
- #4 修复的验收已存在：CONCERNS 建议 4 的原文（skip-this-frame semantics +
  ring exhaustion fault test）直接进计划

</specifics>

<deferred>
## Deferred Ideas

- #5 dispose 异步化重设计 → filed 到未来专门工程计划（本阶段默认；计划阶段可晋升）
- #9 mobile 平台 → filed（平台范围决策属未来里程碑）
- GTX 960 D3D11-vs-Vulkan 调查 → filed（硬件特定调查，非缺陷清算）

</deferred>

---

*Phase: 29-bugcln*
*Context gathered: 2026-12-03*
