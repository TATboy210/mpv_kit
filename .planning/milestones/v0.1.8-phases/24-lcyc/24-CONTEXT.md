# Phase 24: LCYC 基线重验 - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning

<domain>
## Phase Boundary

在重基后的 v0.1.6-pre bundle（真 2.6 dylib）上证明统一 `RenderBackend` 生命周期状态机行为不变（LCYC-01 + LCYC-02）：golden 冻结字节级对比（重新生成数=0）、ADR 0004 reason 语法字节级重现、`MPV_KIT_VIDEO_API` 强制后端矩阵六目标、RTX 4060 真机 4K 30 分钟零丢帧 + 100 轮 resize/dispose soak 与 Phase 4/17 记录带对比、公共 API 反射冻结 + dispose 后 31 入口 StateError 套件 + 失败注入 + 1000-cycle lifecycle soak、patch-0003 shader-cache attach 在 gpu 与 gpu-next 双 renderer 断言。v0.1.3 时代等价结论不转移。这是整个降级的验收门，也是 Phase 25-28 不可漂移的基线。

</domain>

<decisions>
## Implementation Decisions

### 真机耐久执行方式
- **D-01:** 4K 30 分钟 + 100 轮 soak 由 **executor 在本机（RTX 4060）自动驱动**（先例：Phase 17 同类真机 run 即 executor 执行）；若环境阻塞（无交互桌面会话、GPU 被占用等）executor 返回 checkpoint，降级为 UAT 清单走 verify-work 人工流程 — **Reversibility:** reversible — 两种方式的证据形态相同（帧统计 + soak 日志），可互换

### 待办折叠
- **D-02:** 7 条 v3.0 遗留 todo **均不折入**本阶段。LCYC-02 的语义是"既有门禁等价重验"，RBE 缺口补填（第二控制器首帧停滞、d05 像素探针等）属新诊断工作，折入即 scope creep。全部留 pending；RBE 类（Nyquist 缺口 RBE-01/03/04/05/07/08 + 二控制器停滞）在 CONTEXT 记录为"已评审未折叠——未来渲染加固阶段最佳候选" — **Reversibility:** reversible

### delta 判定规则
- **D-03:** 对比带 delta 采用**数据门禁 + 记录在案**：任何与 Phase 4/17 记录带的偏离先按 expected-difference 记录（含证据），再宣布重定基线；不静默放行、不静默恶化、不把环境噪声写成回归（路线图 SC3 既定规则的重申）。重定基线的决定在 VERIFICATION.md 向用户呈报 — **Reversibility:** reversible — 记录制，原记录带永久保留

### Claude's Discretion
- 本地测试与 CI hosted 矩阵的执行顺序编排
- golden-freeze sha256 清单的实现形式（沿用既有清单或重建等价物）
- shader-cache attach 断言的证据形态（日志断言 vs 行为断言，或两者）
- soak 与耐久 run 的先后与交错
- UAT 降级触发的具体判据（何种环境阻塞够格）

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### 阶段与需求
- `.planning/REQUIREMENTS.md` — LCYC-01/LCYC-02 需求定义
- `.planning/ROADMAP.md` §Phase 24 — 五条 Success Criteria（golden 冻结 / reason 字节重现 / RTX 4060 真机重验 / API 冻结+StateError+注入+soak / patch-0003 双 renderer 断言）与验证分层（本地测试 / hosted CI / 真机）
- `.planning/phases/23-vendor/23-VERIFICATION.md` — 上游门禁的独立取证结论；**关键观察：23-03 CI 矩阵消费的是旧 v0.1.5 (2.7) bundle，真 2.6 dylib 运行时重验属本阶段**
- `.planning/phases/23-vendor/23-04-SUMMARY.md` — "Next Phase Readiness"：Phase 24 可对 0.42.0 core 重定基线；patch-0003 shader-cache 所有权前提已记入 UPSTREAM.md

### 行为等价的对照物
- Phase 4/17 记录带（docs/perf 基线 + VERIFICATION 记录）— 4K 30 分钟零丢帧带、avsync 带A/B 有效丢帧 1→0（261029-rcc FIFO 决策）
- `.planning/phases/23-vendor/23-02-SUMMARY.md` — native tests 已回 `c51ab53^`（`git diff c51ab53^ -- native/tests/` 为空）；golden 9 fixtures 未动
- `.planning/codebase/CONCERNS.md` — PickBackBuffer release 兜底（581-582）等已知缺陷在重验时的位置意识

### 上游研究
- `.planning/research/ARCHITECTURE.md` — 0.42.0 上 `mppl_video` 遮蔽消失 → patch-0003 shader-cache 回到自身所有（SC5 的前提）；renderer param 历史
- `.planning/research/PITFALLS.md` — 降级陷阱 VD-1..5 与本阶段的关系（已度过，验证时对照）

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- native/tests/ 全套（golden 9 fixtures + renderer harness + affinity/api/golden 测试）已回 0.42-era 命名 — 本阶段的主验证工具本身
- `tools/backend_matrix.sh` — BACKEND-MATRIX-SUMMARY 输出（native-verify.yml:527 起）
- 失败注入套件 + 1000-cycle soak（`-t lifecycle --run-skipped`）— Phase 1 固化的 lifecycle 资产
- bundles.dart 已钉 v0.1.6-pre — 本地/CI 测试自动消费真 2.6 dylib

### Established Patterns
- 验证分层：本地可跑（golden/API/StateError/注入）· hosted CI（强制矩阵六目标）· 真机 only（4K 30 分钟 + soak @ RTX 4060）
- `MPV_KIT_VIDEO_API` 强制后端永不回退（含 software）；强制失败即 render_init
- 记录带对比惯例：expected-difference 记录 → 重定基线（Phase 12 曾以 human UAT 接受三项）

### Integration Points
- bundles.dart pin（0754bc9）— 所有测试的 dylib 来源
- native-verify.yml 的六目标矩阵 + BACKEND-MATRIX-SUMMARY 断言
- docs/perf 基线文件（对比带数据源）

</code_context>

<specifics>
## Specific Ideas

- verifier 在 23-VERIFICATION.md 明确点名：真 2.6 dylib 的运行时重验"按 ROADMAP 设计属 Phase 24（整个降级的验收门）"——本阶段就是兑现这句话的地方
- 用户三个默认口径均按先例与既定规则（Phase 17 executor 真机先例 / LCYC-02 等价语义 / SC3 记录制）

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos (not folded)
- Phase 12 Nyquist 验证缺口（RBE-01/03/04/05/07/08）+ 二控制器首帧停滞/d05 探针 — 渲染生命周期域内但属新诊断工作；未来渲染加固阶段最佳候选
- Phase 12 review 跟进（WR-02..06/IN-01..06 等）— 多为文档/流程类，部分与 23-REVIEW-DISPOSITION 的 open 项同性质；留 pending
- macos_route_test 截图 oracle 强化 — CI 卫生项，留 pending
- GTX960 软渲染回退 / D3D11 慢于 Vulkan（D3D-08 议题）/ example HUD 增强 — 与本阶段无关，留 pending

None — discussion stayed within phase scope

</deferred>

---

*Phase: 24-lcyc*
*Context gathered: 2026-11-30*
