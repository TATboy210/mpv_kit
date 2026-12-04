# Phase 28: LEGAL 合规与发布 - Context

**Gathered:** 2026-12-03
**Status:** Ready for planning

<domain>
## Phase Boundary

许可合规清偿与发布收尾：LEGAL-01（Anime4K MIT 署名入 NOTICE + Phase 27 notes 审查门：
抽查承重节后放行 §4-§8 与修正过时措辞）、LEGAL-02（README 虚假 LGPL 声明修正 +
release.yml 过期审计注释清理）、LEGAL-03（RE 姿态文档固化——本地治理文档）、
REL-01（全门禁绿后 GitHub Release：bundle 重新 pin + SHA256SUMS 自证）、
REL-02（pub.dev 三包发布）。**每个对外发布动作（打 tag / 推 pin / pub publish）
用户逐次批准，未获批准的一个都不发生；顺序 REL-01 → REL-02。**

</domain>

<decisions>
## Implementation Decisions

### RE 姿态文档形态
- **D-01: 姿态文档仅本地**——LEGAL-03 的治理文档保存在 `.planning/`（不入库、不公开）；
  正式固化 Phase 27 用户签认的 P1-P5 红线（GPL/伪代码隔离、零二进制零宿主执行、
  D-06 证据隔离、案头零 diff、D-04 记忆纪律 + LEGAL 门）与「逆向派生代码不进任何
  发布产物、预构建二进制不再分发、调查证据仅本地保存」三条姿态。用户明确拒绝公开
  入仓（否决了 cleanroom 公开惯例建议）——尊重其对公开面的保守选择。执行仍由既有
  机器门强制（保护面 diff、git ls-files 证据门、伪代码负检）— **Reversibility:** reversible

### README 许可修正口径
- **D-02: 一句话指向 NOTICE**——`packages/mpv_kit/README.md` 第 198-200 行的虚假
  "LGPL-2.1-or-later" 声明替换为指向 NOTICE 的单行（MIT packages；分发的二进制为
  GPL-3.0-or-later——完整清单见 NOTICE）。单一事实源原则，README 不内嵌三方清单。
  附带清理 `.github/workflows/release.yml` 过期审计注释 — **Reversibility:** reversible

### Phase 27 notes 审查门执行形式
- **D-03: 抽查承重节**——LEGAL-01 审查 = 细审 §3（溯源结论与 best-effort provenance
  限定）、§7（假说目录与 D-04 纪律）、§8（LEGAL-01/03 声明）三节 + 编排者汇报其余各节
  概要；通过后执行三项放行动作：(a) 修正报告 4/435 行与 27-03-SUMMARY 44/125 行的
  过时「零推送」措辞；(b) 从 `local/resz-report-full` 恢复 §4-§8 全文与 SUMMARY 入库；
  (c) 删除临时备份引用 — **Reversibility:** reversible

### 发布门禁（路线图既定，本阶段重申不重开）
- REL-01 → REL-02 严格顺序（pub 发布的源码必须已含新 pin 的 bundles.dart）；
  tag 只打在门禁全绿候选上且需用户明确 go；pin 推送与 pub publish 各自单独确认
  （pub 先 dry-run）。批准路线图 ≠ 批准任何发布。

### Claude's Discretion
- 姿态文档的具体章节结构与存放文件名（.planning/ 内）
- NOTICE Anime4K 条目的措辞（标准 MIT 署名格式：版权行 + 许可指认）
- release.yml 审计注释清理的边界（只删过时审计语义，不动功能行）

### Folded Todos
（无——todos 与本阶段无关，全部留 pending）

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### 许可现状（LEGAL-01/02 的修改对象）
- `NOTICE` — 既有准确许可声明（GPL-3.0-or-later 组合二进制段已存在；Anime4K 条目在此追加）
- `packages/mpv_kit/README.md` 第 198-200 行 — 虚假 LGPL 声明（LEGAL-02 修正对象）
- `packages/mpv_kit_video/assets/anime4k/LICENSE` + `MANIFEST.txt` — Phase 26 随 shader
  分发的 MIT LICENSE（LEGAL-01 复核对象，不重做分发）
- `.github/workflows/release.yml` — 过期审计注释清理对象

### Phase 27 审查门输入（LEGAL-01）
- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` — 报告全文（本地工作区
  为 81.6KB §1-§8 全文；分支上为 49.1KB §1-§3——D-03 放行后统一）
- `local/resz-report-full` — git 备份引用（1d09da0，含 §4-§8 提交 1c1a5a7 与 SUMMARY ef11aad）
- `.planning/phases/27-resz/27-VERIFICATION.md` — verifier 5/5 + 用户裁决审计链
- `.planning/phases/27-resz/27-03-SUMMARY.md` — 本地保留的 SUMMARY（44/125 行过时措辞修正对象）

### 发布流程先例（REL-01/02）
- `.planning/ROADMAP.md` §Phase 28（发布门禁段）+ §Phase 23 SC4-SC5（v0.1.6-pre 预发布
  8 资产 + bundles.dart 工具化 pin 流程先例）
- `.planning/REQUIREMENTS.md` §Release（REL-01/02）
- `bundles.dart` pin 工具化流程（Phase 23 建立，不手改）

### 姿态红线来源（LEGAL-03 固化对象）
- `.planning/phases/27-resz/27-VERIFICATION.md` — P1-P5 用户签认记录（2026-12-02）
- C:\Users\REDACTED\.zcode\cli\memories\projects\mpv_kit-b10fc94a5282b63c\memory\mpv-kit-drm-legal-analysis.md —
  DRM 风险分析记忆（libdvdcss/libaacs/libbdplus = 最高风险项；LEGAL-02 口径的法务背景）

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `NOTICE` 既有条目结构（mpv/GPL 段落格式）— Anime4K 条目照此格式追加
- `tools/` pin 工具（Phase 23 建立）— REL-01 bundle 重新 pin 直接复用
- `.github/workflows/release.yml` 既有发布管线（tag→资产→SHA256SUMS）— REL-01 只换版本号
- v0.1.6-pre 预发布先例（8 资产、SHA256 本地验证流程）

### Established Patterns
- 逐次批准协议：每个对外动作单独 AskUserQuestion 留痕（本里程碑已运行 6+ 次）
- `pub publish --dry-run` 先行（REL-02 既有约定）
- 保护面零触碰：本阶段若触 release.yml/packages README 之外的文件需重新确认

### Integration Points
- `bundles.dart` ← pin 工具输出（REL-01 前置）
- pub.dev 三包（mpv_kit / mpv_kit_video / mpv_kit_libs）版本号 0.1.8 同步
- GitHub Release v0.1.8 资产清单（对齐 v0.1.6-pre 先例 + 新 bundle）

</code_context>

<specifics>
## Specific Ideas

- 用户对公开面的保守选择（D-01 否决公开姿态文档）延续其一贯法律敏感风格——
  对外文本只保留事实性声明（NOTICE/README），治理性承诺留本地
- Phase 27 报告的过时措辞（「零推送」）在 LEGAL-01 放行时一并修正，不留到 29

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos (not folded)
- 7 条 todos（resize-front 卡顿、HUD 面板、GTX 960 等）与本阶段无关，留 pending
  （resize-front 一条已在 Phase 27 折入并处理）

None — discussion stayed within phase scope

</deferred>

---

*Phase: 28-legal*
*Context gathered: 2026-12-03*
