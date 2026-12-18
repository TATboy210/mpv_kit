# Phase 23: VENDOR 换基座 - Context

**Gathered:** 2026-11-29
**Status:** Ready for planning

<domain>
## Phase Boundary

把 vendored mpv 从 master 快照（`v0.42.0-228-g35efcf53d`，client API 2.7）换回官方 v0.42.0 release：整树替换、7 补丁恢复（PATCH-DRIFT 字节级绿）、renderer 选择回退 0.42 私有参数语义、CI fixture 翻转 2.6、目录再生成、bundle 重新 pin（预发布形态）；并行轨道执行 RESZ-01 证据抢救（时间盒：zhongfly run `37941083740` 日志 ~2027-01 过期）。生命周期接口与 golden 测试零改动（LCYC-01 属 Phase 24 验证，本阶段不得破坏）。

</domain>

<decisions>
## Implementation Decisions

### Bundle 发布
- **D-01:** 新 bundle 以**预发布 tag** 形态发布并 pin：Phase 23 产出 → CI 全程跑发布形态 → Phase 28 转正（正式 Release）+ pub.dev。不在 Phase 23 发正式 Release（避免后续阶段补基座时发布物过时），也不用 CI 临时产物（那会改变下载钩子路径并推迟 bundle 质量风险） — **Reversibility:** reversible — pin 指向与 release 转正都是一次元数据操作

### Vendor 来源
- **D-02:** **树入 git**：本地 Downloads 源码一次性复制入 `native/mpv` 提交；官方 tarball sha256（`bcfebbfa…70dd`）记入 `native/patches/UPSTREAM.md` 作溯源；CI 从 git 拿树、不联网下载源码。不改成构建时下载模型 — **Reversibility:** costly — PATCH-DRIFT 字节级门禁、check_patches.sh、六目标 CI 全部建立在"完整树在 git + 补丁重放 == 树"之上，改下载模型等于重构整个门禁体系

### 版本兼容姿态
- **D-03:** client API 期望**维持现状**：运行时只记录 stamp 到日志/`lastOpenAttempts`，不拦截 ≠2.6 的库；CI 断言精确 2.6（`MPV_KIT_EXPECT_LIBMPV_API` 同提交翻转）。"严格 open"哲学继续只管文件路径解析，不管版本号 — **Reversibility:** reversible — 后续加运行时检查是纯增量

### 待办折叠
- **D-04:** 4 条 v3.0 遗留 todo（GTX960 软渲染回退 / D3D11 慢于 Vulkan / 二控制器首帧停滞 / example HUD 增强）**均不折入**本阶段——关键词误命中，属 D3D-08/渲染 bug/HUD 议题，留 pending

### Claude's Discretion
- bundle 预发布 tag 命名（延续现有 bundle tag 惯例）
- 目录再生成（gen_catalog/gen_options）执行时机与 diff 审查深度
- 0004 大形态恢复的验证方法（golden + reason 语法对比）
- RESZ-01 归档文件明细与 `.planning/research/resz-evidence/` 内部组织
- 并行轨道（RESZ-01）与主线的具体交错点

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### 里程碑与需求
- `.planning/REQUIREMENTS.md` — VENDOR-01..06 + RESZ-01 需求定义（含 sha256 pin、同提交翻转约束）
- `.planning/ROADMAP.md` §Phase 23 — 阶段目标与验收标准
- `.planning/research/ARCHITECTURE.md` — client API 2.6/2.7 头文件 diff、3 个 render-param 调用点清单（vulkan_backend.cc:518 / opengl_backend.cc:306 / d3d11_backend.cpp:244）、补丁逐个映射、`2290e99^` 恢复路径
- `.planning/research/STACK.md` — tarball sha256、7 补丁目标集、UPSTREAM.md 记录的 2026-11-07 0.42.0 rebase 状态
- `.planning/research/PITFALLS.md` §VD-1..5 — 降级陷阱（0004 半移植静默失败、gpu 默认静默回退、fixture 漏翻）
- `.planning/research/SUMMARY.md` — 跨维度共识与阶段排序

### 补丁与上游溯源
- `native/patches/UPSTREAM.md` — vendor 基线记录、补丁集状态、0.42.0 时代 rebase 历史
- `native/patches/0004-render-backend-reporting.md`（docs/adr/ 同名 ADR 索引）— renderer 上报语义；0004 需恢复大形态（gpu-next DRM 注册 + renderer 选择参数）
- `docs/adr/0004-render-backend-reporting.md` — reason 语法契约（冻结）

### RESZ 并行轨道
- `C:\Users\REDACTED\Downloads\mpv-x86_64-20261009-git-fd9265a905\` — 预编译构建（SHA256 `b9eef8b7…99e8`，内嵌 v0.41.0-1113-gfd9265a90）
- zhongfly/mpv-winbuild run `37941083740` — 待抢救的构建日志（~2027-01 过期）
- `.planning/v0.1.2/resize_lab.dart.bak` — RESZ-03 将扩展的既有实验台（Phase 27 用，此处仅归档意识）

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `native/build/{build,deps,package}.sh` + `check_patches.sh` — 现成构建/校验链，deps pin 已是 0.42.0 兼容值
- `2290e99^` git 历史 — 0.42-era 补丁集（0001/0004/0008 的旧版）可直接恢复
- `MpvLibrary.resolvedPath` / `lastOpenAttempts`（packages/mpv_kit/lib/src/ffi/library.dart）— D-03 的 stamp 记录机制已存在
- GitHub Actions 六目标 release 工作流 — 预发布 tag 复用现有发布流水线

### Established Patterns
- PATCH-DRIFT 字节级（GNU patch -p1，base+patches==vendor）— 本阶段必须恢复绿
- strict `MpvLibrary.open`（显式路径/`MPV_KIT_LIBMPV_PATH` 失败即抛）— 行为不变
- bundle sha256+MANIFEST 校验链 — 预发布 tag 沿用

### Integration Points
- 3 个 native renderer-param 调用点（见 ARCHITECTURE.md 研究清单）
- CI fixture `native-verify.yml` 的 `MPV_KIT_EXPECT_LIBMPV_API`
- `packages/mpv_kit_libs` hook 的 bundle pin（bundles.dart）
- `tools/gen_catalog.dart` / `tools/gen_options.dart` 生成管线（对 0.42.0 DOCS/man 重跑）

</code_context>

<specifics>
## Specific Ideas

- 用户明确要求"换回 v0.42.0 正式版"而非继续追 master——动机含维护性与可控性；本地 Downloads 源码为首选来源（tarball 指纹仅作一致性校验）
- 用户对 bundle/兼容性话题偏好"先解释清楚再决策"；本阶段 CONTEXT 已按此风格记录

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos (not folded)
- GTX960+核显笔记本退回软件渲染（D3D-08 议题，用户已选 keep Vulkan 优先）— 留 pending
- D3D11 慢于 Vulkan 根因探查（Maxwell）— 留 pending
- 二控制器首帧停滞诊断（d05 像素探针）— 留 pending
- example HUD 增强 — 留 pending（A4K-05 面板是另一回事）

None — discussion stayed within phase scope

</deferred>

---

*Phase: 23-VENDOR 换基座*
*Context gathered: 2026-11-29*
