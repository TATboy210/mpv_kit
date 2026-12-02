# Phase 27: RESZ 平滑分辨率切换调查 - Context

**Gathered:** 2026-12-02
**Status:** Ready for planning

<domain>
## Phase Boundary

纯案头调查阶段（零产品代码、零真机实验）：RESZ-02 溯源验证链（上游 commit
describe 核对 + zhongfly 仓库配方 pin + 运行日志交叉验证 + Ghidra 结构比对）+
RESZ-04 技术细节系统性沉淀持久记忆 + 调查报告落盘 `docs/reverse-engineering/`。
RESZ-03 的真机 A/B 帧时间阶梯实测**移出本阶段**，归入未来 RESZ-F1
专门工程计划（本阶段交付阶梯实验设计文档作为 RESZ-F1 的输入）。
本阶段产品代码 diff = 0，机器实验时间 = 0。
RESZ-04 报告在 Phase 28 LEGAL-01 审查门之前完成——它是里程碑最后一个技术活动；
其提交/发布被 LEGAL-01 门控。

</domain>

<decisions>
## Implementation Decisions

### 实测范围
- **D-01: RESZ-03 真机 A/B 帧时间阶梯实测移出 Phase 27**——用户原话「这个阶段搜集相关的信息以及技术细节以及数据存进记忆，不需要执行动作」；本阶段交付阶梯实验**设计**（版本列对照 × REAL-SWITCH 场景 × autoTuneDemuxer 腿 × A4K 关闭态 + 混合节奏：自动 20 次 + 手动体感数次）归档为 RESZ-F1 输入文档，不执行 — **Reversibility:** reversible — 实测没有取消，只是时间位置后移；RESZ-F1 计划时直接取用
- **D-02: 量化判据作废**——随 D-01：无实测即无阈值判级；三档定性判级（<2ms 接近丝滑 / 2-8ms 可感知 / >8ms 明显卡顿）设计随实验设计一并归档给 RESZ-F1 采纳或修订

### 调查深度与门控
- **D-03: Ghidra 结构比对 4 小时硬顶**——工具阶梯最后一层的时间盒定为 4h，超时交付「带命名问题的疑点清单」形式报告（前一层的版本字符串/构建日志/配方 pin 已把范围收窄，Ghidra 大概率是确认性收尾）— **Reversibility:** reversible
- **D-04: 架构层结论禁止入记忆**——沿用路线图规则：无阶梯实测，架构层归因（core vintage vs 纹理环重分配 vs 原生窗口路径的层级）不允许作为结论入记忆，只允许标注「假说」的成因猜想 + 溯源事实 — **Reversibility:** reversible
- **D-05: 报告语言 = 中文正文 + 关键术语带英文原文**（frame hitch / texture ring / keep_front 等）——仓库惯例英文但报告受众是用户本人与未来 RESZ-F1 计划（Claude 推荐、用户未反对）— **Reversibility:** reversible

### 证据姿态（本阶段新增）
- **D-06: 证据目录永不入库**——2026-12-02 事故：Phase 26 收官提交 6c79169 曾误将
  `.planning/research/resz-evidence/` 12 件 force-add 入公开仓库，已按用户指令以
  8a746bc force-push 清除分支历史；GitHub by-SHA 直链残余如实记录（平台 GC 时机不可控；
  内容全为公开来源材料，敏感性≈0）。姿态自此强制：**证据目录永不 `git add -f` 入库**，
  LEGAL-03（Phase 28）将把本姿态正式成文 — **Reversibility:** one-way — 历史已被重写，
  by-SHA 残余不可撤销；教训是永久性姿态而非可回滚决定

### Folded Todos
- 「Diagnose second-controller first-frame stall in resize-front and d05」（0.60，
  testing）——折入作为假说库输入：resize-front 诊断模式（`MPV_KIT_SMOKE_DIAG=resize-front`）
  实测的 keep_front 重分配路径（`VulkanContext::AllocateRing` 保留槽位）正是纹理环重分配
  假说的代码路径，该待办记录的二控制器首帧卡顿症状是真实病例。纯归档分析，零执行。
- 其余 6 条（GTX 960 D3D11 慢、Nyquist 缺口、HUD 面板等）reviewed-not-folded，见 deferred。

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### RESZ-01 证据档案（本阶段核心输入）
- `.planning/research/resz-evidence/README.md` — 证据索引 + 「identity ≠ provenance」
  总限定语 + provenance 修正（fd9265a905 实为 37921161855/37927355727 所构建，非 37941083740）
- `.planning/research/resz-evidence/binary-identity.txt` — SHA256 `b9eef8b7…99e8` +
  内嵌 `v0.41.0-1113-gfd9265a90` + 布局
- `.planning/research/resz-evidence/recipe-commits-2026-10-09.json` — 构建配方 pin
  （HEAD `139f1eed320e`）
- `.planning/research/resz-evidence/run-37921161855.log` / `run-37927355727.log` —
  两个实际构建 run 的完整日志（交叉验证输入）
- `.planning/research/resz-evidence/release-2026-10-09-fd9265a905.purged.txt` —
  负向证据（release 已清空，live checksum 永久不可能）

### 调查目标与契约
- `.planning/ROADMAP.md` §Phase 27 — SC1-SC4（SC2 已由 D-01 修正为「交付阶梯设计」）
- `.planning/REQUIREMENTS.md` §RESZ — RESZ-01..04 定义 + RESZ-F1 登记项
- `C:\Users\REDACTED\.zcode\cli\memories\projects\mpv_kit-b10fc94a5282b63c\memory/mpv-kit-resz-smooth-resize-investigation.md` —
  待更新的既有记忆文件（RESZ-04 的记忆载体）

### 实验设计输入（RESZ-F1 归档用）
- `.planning/v0.1.2/resize_lab.dart.bak` — v0.1.2 实验台原版
- `example/lib/resize_lab.dart` — 现存活体副本
- `example/integration_test/impeller_smoke_modes.dart` resize-front 模式 —
  keep_front 重分配路径的实测形态（折入待办的载体）
- `D:\ghidra_12.2_PUBLIC` — Ghidra 12.2 本地安装（RESZ-02 工具阶梯最后一层）

</canonical_refs>

<specifics>
## Specific Ideas

- 用户原始指令（2026-11-29）：「这个功能不着急，你先系统性的搜集一下技术细节存成记忆，
  之后用专门的工程计划设计此功能」——RESZ-F1 延后是用户既定方向，不是本阶段的新决定
- 用户 2026-12-02 追加：本阶段「不需要执行动作」——纯案头，零真机实验
- 事故教训的原始语境：用户对公开仓库的法律边界高度敏感（LEGAL-01..03 的动机源头）；
  证据入库属于姿态违规而非仅惯例越界

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos (not folded)
- 「GTX 960 + iGPU laptop falls back to software rendering; 4K60 unusable」— 与 RESZ
  无关，留 pending
- 「Find why D3D11 renders slower than Vulkan on the GTX 960M…」— 与 RESZ 无关，留 pending
- 「Harden the macos_route_test.dart single-capture screenshot oracle」— CI/测试域，留 pending
- 「Fill Phase 12 Nyquist validation gaps (RBE-01/03/04/05/07/08)」— 测试域，留 pending
- 「Phase 12 code review and UI review follow-ups」— 遗留 review 项，留 pending
- 「Example demo: larger top-left HUD panel showing more diagnostics」— D-04 先例
  （Phase 26 已明确不折入），留 pending

None — discussion stayed within phase scope

</deferred>

---

*Phase: 27-resz*
*Context gathered: 2026-12-02*
