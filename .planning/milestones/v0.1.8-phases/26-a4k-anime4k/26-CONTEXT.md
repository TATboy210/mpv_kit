# Phase 26: A4K Anime4K - Context

**Gathered:** 2026-12-01
**Status:** Ready for planning

<domain>
## Phase Boundary

Anime4K v4.0.1（MIT，final release）以「全后端可用 + 用户可开关/选模式」集成（A4K-01..05）：shader 资产随包分发（copy-to-cache + per-file sha256 清单 + LICENSE，绝不 runtime 下载/绝不跟踪 master）；typed 开关/模式 API（A/B/C + 二级 A+A/B+B/C+A × HQ/Fast，runtime 生效不重启、整链原子替换、每文件一条 glsl-shaders-append、切换前先清空）；软件后端 typed unsupported（Dart 层经 reason/backend 门控——mpv 会静默接受 sw renderer 的 glsl-shaders，延续「无静默降级」教义）；按分辨率/GPU 自动强度档（可独立回滚）；三后端验证矩阵（首个实现步骤）+ RTX 4060 hwdec 零拷贝集成测试（帧预算 60fps→16ms 参考 + 丢帧预算 + gpu-shader-cache-dir 显式设置 + 冷/热 hitch 测量）；example 面板切换/状态展示（含 unsupported）。SDR-only（HDR=A4K-F1）；按内容类型选模式=A4K-F2 不在本阶段。公共 API 只增不破（API-freeze 反射 + barrel 导出新类型）。

</domain>

<decisions>
## Implementation Decisions

### 自动档位默认态
- **D-01: 默认关**——自动档位是用户显式 opt-in 的功能（`autoTier: false` 之类的默认）；与全系主流播放器先例一致（mpv.net/IINA/VLC 均不默认开 shader 超分）；弱机零意外 GPU 负载。用户经 API 或 example 面板显式开启 — **Reversibility:** reversible — 改默认值是一行变更

### 手动模式默认变体
- **D-02: 默认 Fast**——手动选 A/B/C（及二级 A+A/B+B/C+A）时默认 Fast 变体；广兼容（集成显卡 60fps→16ms 预算更稳），用户可一键升 HQ。自动档开启时由档位机制（S/M/L/VL/UL）决定强度，本决策只约束手动路径 — **Reversibility:** reversible — 默认值一行变更

### Shader 文件集
- **D-03: 最小集 vs 全 36 文件 → 计划阶段按 A4K-02 模式清单定**（A4K-01 原文授权）。约束：二级模式（A+A/B+B/C+A）与 HQ/Fast 双变体必须在所选集合内全覆盖；研究推荐 14 文件子集——计划阶段须逐文件核对二级模式链的文件需求（restore 阶段第二层可能引入额外文件），不足则扩集。全程 sha256 清单 + LICENSE 随包 — **Reversibility:** reversible — 增删资产文件是资产目录操作

### 待办折叠
- **D-04: example HUD 增强 todo（0.9 匹配）不折入**——A4K-05 面板是 Anime4K 模式切换/状态显示的专项工作，HUD 增强是独立的诊断信息扩展，两者共用面板但不互相包含。留 pending — **Reversibility:** reversible

### Claude's Discretion
- 资产目录结构与 cache 布局（~~/ 展开禁用下的绝对路径方案）
- typed API 的具体签名与类型层次（Anime4kMode/Anime4kTier/Anime4kStatus 等）
- 自动档的 GPU 能力探测方式（设备名启发 vs Vulkan 信息）
- 面板 UI 细节（控件布局、状态行格式）
- 验证矩阵的 CI 编排（llvmpipe/lavapipe 分布）

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

- `.planning/REQUIREMENTS.md` — A4K-01..05 定义（v0.1.8 节）
- `.planning/ROADMAP.md` §Phase 26 — SC1-SC5（含「矩阵冒烟作为第一个实现步骤」、冷/热 hitch 测量、`gpu-shader-cache-dir` 显式设置）
- `.planning/research/STACK.md` — Anime4K v4.0.1 pin（MIT、36 文件、14 文件子集清单、GLSL 兼容性三后端源码级验证）、tarball sha256
- `.planning/research/FEATURES.md` — 官方模式链定义（A=Restore→Upscale→Upscale 等、二级模式、S-UL 档位、帧预算）
- `.planning/research/ARCHITECTURE.md` — shader 注入点（glsl-shaders 属性）、软件渲染器零 shader 处理（门控依据）、cache 所有权（0.42.0 上 patch 0003 回归自身所有）
- `.planning/research/PITFALLS.md` §A4K-1..7 — 静默无效、路径陷阱、逗号列表陷阱、cache 所有权切换
- `.planning/phases/24-lcyc/24-VERIFICATION.md` — 基线证明（reason 上报、shader-cache attach 双 renderer 在新基座成立）
- `.planning/phases/25-plist/25-PATTERNS.md` — player.dart 扩展模式先例（MpvState/_bind/测试 harness）

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `packages/mpv_kit_video/lib/src/` — renderer 门控的 backendApiName/reason 读取面（ADR 0004 语法）
- `packages/mpv_kit/lib/src/player/` — typed options 先例（MpvState 模式）
- example 调试面板（example/lib/hud.dart 或 debug 面板文件）— A4K-05 的宿主
- `gpu-shader-cache-dir` patch 0003 — 0.42.0 上 shader-cache 回归自身所有（24 阶段已验证 attach）
- Flutter asset 打包先例（example assets 或 mpv_kit_video 现有资产声明）

### Established Patterns
- 「无静默降级」教义：unsupported 必须 typed 可见（software 后端门控照此）
- 每文件一条 `glsl-shaders-append`（逗号列表陷阱规避）
- 原子整链替换（模式切换前先清空）
- API-freeze 反射测试 + barrel 导出（新增类型的既有流程）

### Integration Points
- `glsl-shaders` / `glsl-shaders-append` / `glsl-shaders-clear` 属性（mpv 0.42.0）
- `backendApiName(controller.reason)` — renderer 门控读取点
- `gpu-shader-cache-dir` 显式设置点（冷/热 hitch 测量依赖）
- example 面板（hud.dart/debug 面板）— A4K-05 UI

</code_context>

<specifics>
## Specific Ideas

- 用户对 Anime4K 的产品定位两次确认：**全后端可用是硬要求**（三个渲染后端都不能缺席），用户开关/模式选择是核心体验
- 自动档位与手动模式的交互已定：自动关（默认）→ 手动 Fast（默认）→ 用户可逐项改

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos (not folded)
- example HUD 增强 todo（0.9 匹配）——与 A4K-05 共用面板但不互相包含（D-04），留 pending
- 其余 6 条渲染域遗留——与 Anime4K 无关，留 pending

None — discussion stayed within phase scope

</deferred>

---

*Phase: 26-a4k-anime4k*
*Context gathered: 2026-12-01*
