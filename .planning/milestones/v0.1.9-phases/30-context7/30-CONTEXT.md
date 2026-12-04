# Phase 30: Context7 数据与代码安全性验证 - Context

**Gathered:** 2026-12-03
**Status:** Ready for planning

<domain>
## Phase Boundary

供应链安全审计收尾（v0.1.9 发布前最后一阶段）：CTX7SEC-01 Context7 影响面证据链
（检索记录与代码对照——零 Context7 派生代码入库确认 + master 专属语义误入检查：
参数 23 / MPV_RENDER_PARAM_ACTIVE_RENDERER / PR #18842 行为在 0.42.0 基座上零引用）+
CTX7SEC-02 外部数据面安全核验汇总（vendor tarball sha256 双源核对、zhongfly 产物
Sigstore/哈希链、hook 下载链 sha256+MANIFEST、Anime4K 资产 sha256）+
SECURITY.md 落地（threats_open=0）。

</domain>

<decisions>
## Implementation Decisions

### SECURITY.md 公开性
- **D-01: 公开入仓**（Claude 推荐、用户默许）——SECURITY.md 是纯事实性供应链声明
  （威胁面清单 + 每项验证证据指认 + threats_open=0 状态），不含任何 RE 活动描述
  （与 28-legal 姿态文档的本质区别——那份用户明确选了本地）。仓库获得标准安全
  信号文件，pub.dev 消费者可见 — **Reversibility:** reversible

### 审计深度
- **D-02: 标准深度**——全仓 grep master 语义误入（`ACTIVE_RENDERER`、`param 23`
  渲染参数形态、PR #18842 行为特征）+ Context7 派生代码零入库确认（唯一记录使用点
  = 24-lcyc/research-inputs.md 的 origin 注记，性质是文档非代码）+ 外部源完整性
  证据汇总表。git 全历史考古不纳入（Context7 使用窗口有界于 v0.1.8 里程碑，
  且发布的是当前树而非历史）— **Reversibility:** reversible

### Claude's Discretion
- 证据汇总表的组织形式（单文件矩阵 vs 分节）
- SECURITY.md 的章节结构（标准 GitHub 安全文件惯例）
- 检索缓存 JSON（.planning/research/.cache/）的处置（引用即可，不入库）

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Context7 使用记录（CTX7SEC-01 审计对象）
- `.planning/phases/24-lcyc/research-inputs.md` — 唯一记录在案的 Context7 使用点
  （origin 注记：master 分支内容 → 逐行验证于 vendored 0.42.0 树，master-only
  差异明确排除）
- `.planning/research/.cache/*.json` — 检索响应缓存（local-only）
- `.planning/phases/27-resz/27-CONTEXT.md` D-02 — RESZ 报告对 Context7 数据的
  处置先例（exclude-or-use-verified）

### 外部源完整性证据（CTX7SEC-02 汇总对象）
- `.planning/research/resz-evidence/README.md` + binary-identity.txt — zhongfly 产物链
- `.planning/phases/27-resz/27-01-SUMMARY.md` — Sigstore SLSA v1 attestation PASSED
  （`gh attestation verify` exit 0 → 139f1eed320e）
- `native/mpv/UPSTREAM.md` + `tools/check_patches.sh` — vendor tarball sha256
  双源核对 + PATCH-DRIFT 门（base b0841e8… patches=7）
- `packages/mpv_kit_libs/lib/src/bundles.dart` + `tools/pin_bundles.dart --check` —
  hook 下载链 sha256 pin（v0.1.8 targets=6）
- `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` — 资产 sha256 15/15 OK
- `.planning/phases/29-bugcln/evidence/gate-sweep-29.log` — 全门禁 sweep 记录（local-only）

### SECURITY.md 目标态
- REQUIREMENTS.md §CTX7SEC-02 —「SECURITY.md 以 threats_open=0 状态落地」
- GitHub 安全文件惯例（SECURITY.md 标准结构）

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `research-inputs.md` 的 origin 注记范式（来源 → 验证方式 → 排除项）——
  SECURITY.md 威胁面条目的同构格式
- `check_patches.sh` 的双源核对输出（tarball sha256 vs 官方清单）
- `pin_bundles.dart --check`（PINS OK targets=6）作为 hook 链的持续验证命令

### Established Patterns
- 证据表格式：id | 来源 | 验证命令 | 期望输出 | 实际输出 | 状态（Phase 27/28 惯例）

### Integration Points
- SECURITY.md 入仓后在 pub.dev 包页面显示（平台级安全信号）
- Phase 29 VERIFICATION 的 4 项环境受限观察——其中 2 项的备注指针可在 SECURITY.md
  之外独立记录（不混入）

</code_context>

<specifics>
## Specific Ideas

- 本阶段是 v0.1.9 发布前最后一阶段——SECURITY.md 与发布门禁解耦（文档工作），
  但其 threats_open=0 结论是发布姿态的组成部分

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 30-context7*
*Context gathered: 2026-12-03*
