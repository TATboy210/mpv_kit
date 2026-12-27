# mpv_kit

## What This Is

libmpv 的 Dart/Flutter 绑定工程：`mpv_kit` 提供纯 Dart FFI 的完整客户端 API 与高层 `Player`，`mpv_kit_video` 经统一的 `RenderBackend` 生命周期接口把 mpv 画面零拷贝渲染到 Flutter 纹理（Windows D3D11 / Vulkan、Linux OpenGL / Vulkan、macOS MoltenVK→IOSurface，auto 回退链终点为软件渲染），`mpv_kit_libs` 以构建钩子分发 sha256 校验过的 libmpv（默认 GPL-3.0+ full，自建可选 LGPL）。面向需要在 Windows、Linux、macOS 的 x64 与 arm64 上做高质量本地播放的 Flutter 应用。

## Core Value

以尽可能小的源码改动，换取可验证的稳定性与 4K/8K UHD 长时间满帧播放能力——不崩溃、不泄漏、不积压。

## Current Milestone: v0.1.11 字幕系统：净室规格驱动的薄拼接 API、社区问题根治与 250MB 预算

**Goal:** 不主动造码、只做代码之间的基础拼接：把 mpv 0.42.0 的原生字幕能力以薄拼接 API 暴露给 Flutter（mpv_kit 是 Flutter 依赖，开放 API 即可），字幕开启状态下运存 < 250 MiB；社区反馈的字幕问题先验证是否存在、命中才修；简化现有字幕相关代码；门禁全绿后发布 v0.1.11 并把 pub 页面完善到诚实上限。

**Target features:**
- **ROUT GSD 任务路由 Skill**：结合现有 skill 与 GSD agent 设计项目内专用任务路由（按任务类型路由 skill + agent + 工具：code-review-graph / gh 社区取证 / 文档级行为观察 / Context7），内置「关键技术细节必须提问」与「先验证再修」两道门；安排为首阶段首个任务并在后续阶段实际使用
- **SUBI 社区字幕问题验证与根治**：逐项验证 mpv#19022（暂停时改 sub-ass-override 丢 ASS 事件）/ #16580（sub-reload 移动 sid）/ #18676（外挂 PGS seek 后不显示）/ #19053（sub-lines 空列表 qsort）/ #15172（WebVTT 元数据 cue 漏画面）/ HDR 叠加色域 / libass 0.17.5 模糊临时内存——命中才修，优先采用社区已验证的方案，安全前提下入库；处置按补丁阶梯（见里程碑约束）；每个问题定位到 file:line
- **SUBT 轨道管理**（2026-12-27 用户裁定：双字幕不纳入、推迟到 Future）：MpvTrack 补 forced / image / external-filename；sub-add 带 title / lang / 标志位（含 memory:// 内存字幕）；sub-remove / sub-reload / rescan-external-files；CLEAN 并入本组 + 结案报告；字幕选择面板**不在本库范围**（属 App 侧，用户 2026-12-27 裁定留到软件规划阶段考虑；本库只提供其所需的数据与 API 及语言名常量表）
- **SUBS 同步与导航（Tier 1；2026-12-27 用户裁定纳入）**：sub-delay（符号约定 + 跨 open 保持行为实测）；sub-step / sub-seek 逐条导航；sub-text 与 sub-text/ass 按需读取供复制与 App 侧翻译接入。**不纳入**（推迟）：sub-speed 状态绑定、sub-start / sub-end 时间边界、`sub-lines` 全量清单 getter（编排者核实它是**整轨**属性且挂在 `MPV_EVENT_TICK` 的属性更新名单上——只能显式 getter、永不绑定）
- **SUBY 样式 + 加载策略**：零逻辑 `SubtitleStyle` 值对象映射到 sub-* 选项；sub-ass-override 档位枚举（mpv 五档 no / yes / scale / force / strip，与 PotPlayer 四档的映射见文档）；启动期类型化配置 sub-auto / subs-fallback 用枚举 + 选项映射、slang / sub-file-paths / sub-codepage 走既有 options（2026-12-27 用户裁定）；过滤器不纳入（SDH / regex 推迟；Windows 上 regex 静默无效只做文档标注）；特效字幕保真：默认配置不覆盖字幕自带设计（vendored 0.42.0 默认 `sub-ass-override=scale`、内嵌字体开、hinting 关），`SubtitleStyle` 只下发显式设置的字段；**第三方外挂字幕支持**（2026-12-27 源码核实 + 用户裁定）：默认 `sub-auto=fuzzy`（mpv 默认是 `exact`，中文命名后缀找不到）、`Player` 默认按系统语言写 `slang` 并带上该语言的全部别名（mpv 自动挑选也认 `chs` / `jp` / `kr` 这类后缀）、**字幕语言表覆盖界面 8 种语言做全**（中文简 / 繁、英语、西班牙语、法语、日语、韩语、马来语、越南语，与 Simple Player 界面语言一致；后缀别名 + 中文名 / 英文名 / 本地文字；用户明确授权，属「Dart 侧智能逻辑」唯一例外）、每种语言完整验证（文件名识别 / 自动挑选 / 旧编码 / 文字取回 / 出图，只加测试不改 mpv）；`subs-fallback` / `subs-with-matching-audio` 保持 mpv 默认；字体包不做（用户裁定「不需要单独的字体包，直接读取 .ass 文件即可」——mpv 默认已自动读取 `.ass` 内嵌字体与 MKV 附件字体；`sub-fonts-dir` 只留文档配方）
- **CLEAN 现有字幕代码简化**：原候选「生成选项表中的已废弃 / 已替换别名」与「`selectTrack` 的 unknown→sid 映射」的前提已被研究证伪（2026-12-27，编排者核实）——4 个别名是 mpv 仍生效的 `OPT_REPLACED` 别名且位于生成文件（公共 API，只增不破）；unknown→sid 被 `api_surface_test.dart:184-186` 钉住，改动即行为变更。剩余可做项 = `addSubtitle` 的 flags 一行（与 SUBT 的签名扩展是同一处代码）；2026-12-27 用户裁定：并入 SUBT + 结案报告，不单列阶段
- **MEM 250MB 字幕开启硬门**：1080p + SRT 与 ASS 两场景 Working Set 与 Private Bytes 均 < 250 MiB；PGS 位图字幕、重特效 ASS、内嵌字体的 ASS / MKV 三种场景单独记录增量（不设门）；250MiB 硬门只针对不带外置字体目录的配置（2026-12-27 用户裁定）；只用 mpv 原生旋钮（sub-glyph-limit / sub-bitmap-max-size / sub-ass-prune-delay / embeddedfonts）调优，不写新代码；旋钮只写文档配方由 App 按需开启、不进 Player 默认 options；推荐配方下仍不达标或副作用不可接受 → 停下交副作用表（2026-12-27 用户裁定）
- **REL v0.1.11 发布 + pub 页面**：三包描述 ≤180 字符、各加 example、`dart format`、mpv_kit_video 依赖下界改为真实最低版 → 分数目标（2026-12-27 用户裁定）：mpv_kit 160 / mpv_kit_libs 160（已授权对保护面内 `core/mpv.dart`、`video_controller.dart` 做纯格式化，独立提交先于功能改动）；mpv_kit_video 150，macOS SwiftPM 先做可行性验证、托管 macOS runner 全绿才采用（→ 160）否则回到 150；tag → Release stable + Latest → bundle pin → pub.dev 三包 0.1.11

**Milestone constraints（v0.1.11，用户 2026-12-27 裁定）：**
- PotPlayer 净室边界 = **仅可观测行为面**：只读语言 ini / 命令行文档 / 扩展 API 文档 / 目录结构；`D:\PotPlayer\License.txt:513` 明文禁止逆向 / 反汇编 / 反编译，REA 不用于任何 PotPlayer 二进制
- API 厚度 = **薄拼接 + 值对象**：只补裸选项表达不了的缺口 + 一个零逻辑 `SubtitleStyle`；其余走已有 `MpvOptions`（延续 D-01 先例）
- 250MB 口径 = **字幕开启硬门**（双指标 Working Set + Private Bytes）；超预算只调 mpv 原生选项
- **构建配方不改**（native/build/deps.sh + build.sh）：`sub-filter-jsre`（MuJS）与 SRV3 / YouTube 字幕（subrandr）不可用，文档标注即可
- pub 分数 = **诚实上限**：mpv_kit_video 不加 Android / iOS 空壳声明，移动端渲染后端另立里程碑（编排者核实：pana 平台分是 0 / 10 / 20 三档、与平台数量无关，mpv_kit_video 10/20 的成因是 macOS 插件没有 SwiftPM 而非 Android / iOS 未声明——原「诚实上限 150」的成因表述作废，2026-12-27 裁定：保护面两文件授权格式化、SwiftPM 先做可行性验证全绿才采用）
- 范围裁定（2026-12-27）：纳入轨道管理、同步与导航 Tier 1、`SubtitleStyle`、sub-text/ass 按需读取；不纳入双字幕、全量清单 getter（`sub-lines`）、SDH / regex 过滤器、sub-start / sub-end 状态（推迟到 Future）
- vendored mpv 补丁阶梯（2026-12-27 **定稿 = 严格阶梯**，专项调研 `.planning/research/ADVISORY-patch-ladder.md` 后与用户详细讨论裁定）：Dart 规避优先 → 上游已合并提交 backport（且本仓库探针实测命中）→ 未合并 PR 一律不携带、命中且 Dart 规避不了时停下问用户 → libass 层只调旋钮 + 文档
- 产品方向（2026-12-27，用户原话要点，已入长期记忆）：点开即用、像游戏主机一样丝滑；看电影时画面只显示一条字幕——选语言或选外挂、一点即切换；字幕组特效字幕必须保真；专门的字幕选择面板属 App 侧、留到软件规划阶段考虑（不在本库范围）
- 收尾要求（2026-12-27）：整个任务完成后清除过程产生的临时文件；新版本技术细节完整写入长期记忆，信息不失真
- 保护面唯一例外（2026-12-27 授权）：`core/mpv.dart` 与 `video_controller.dart` 纯格式化（零语义）；macOS SwiftPM 仅做可行性验证、全绿才采用
- 范围排除：在线字幕搜索 / 翻译 / Whisper（Tier 3，所有播放器都做在 App 侧）；字幕编辑器 / TTS / 合并字幕 / 两点同步（mpv 无对应能力，需外挂解析与写入）；只读的字幕全量清单（`sub-lines`）2026-12-27 裁定不纳入、推迟
- 保护面（v3.0 统一 `RenderBackend` 生命周期 + 平台原生图形后端 + golden 测试）只读；公共 API 只增不破
- 发布：门禁全绿后走发布链，但不可逆链（tag → Release → pin → pub.dev）启动前照例停下要用户 go；任何失败立即停下汇报，绝不推红

## Previous Milestone: v0.1.10 稳定性加固、播放列表缩略图与效率清算（shipped 2026-12-19）

**Goal:** 清掉 v0.1.9 遗留的两类稳定性债务（playlist 测试竞态 flake、C-#5 / C-#6 生命周期缺陷），交付 Flutter 可直接调用的播放列表缩略图，并用清理阶段降低运行占用；全部门禁转绿后发布 v0.1.10。

**Delivered:** Phase 31（FLKE playlist flake 根因加固，verified 7/7）、Phase 32（LIFE C-#5 dispose 异步拆除，`Mpv.disposeAsync()` + create lease）、Phase 33（LIFE C-#6 method channel 陈旧句柄守卫 + vulkan 确定性崩溃根因修复）、Phase 34（THMB 缩略图引擎 + 便捷层 + 兼容门面；SI 门 FAIL 根因为 worker 16 线程解码，钉死 `vd-lavc-threads=2`）、Phase 35（PERF 基线 + 归因：SI 根因 = 工具链漂移，零删除）、Phase 36（REL v0.1.10：tag `4cae09e`、Release stable + Latest + 8 资产 + SHA256SUMS 7/7、pin `c34cdfe`、pub.dev 三包 0.1.10）。**未做（v0.1.11 不承接）：** SI 出货面采样 FAIL 以用户裁定「方案 a」记为工具链归因已知态；dispose_probe WINDOWS #16（本机环境）、macos-15-intel record-only、example 缩略图亲验（个人项）。

## Previous Milestone: v0.1.9 死代码清算与 Context7 安全验证（shipped 2026-12-04）

**Goal:** 全库死代码与已知缺陷清算（保护面零触碰）+ Context7 与全部外部来源的数据/代码安全审计落地（SECURITY.md threats_open=0）；门禁复绿后发布 v0.1.9（GitHub Release 挂 Releases 页面 + pub.dev 三包，逐次批准）。

**Delivered:** Phase 29（28 行分级台账：7 项修复 + 3 项死代码删除；明星修复 `PickBackBuffer` 环耗尽返回 -1 哨兵、事件空指针守卫、插件拆除期 `PostMessageW` 泄漏；golden 重冻仅 `fault.txt` 变动）+ Phase 30（Context7 影响面证据链 + 外部数据面完整性矩阵；SECURITY.md 公开入仓 threats_open=0）；Release v0.1.9 stable + Latest（8 资产 + SHA256SUMS）、bundle pin、pub.dev 三包 0.1.9。**未做（v0.1.10 承接）：** C-#5/C-#6 filed；`playlist_test.dart` PLIST-03 flake 第二次出现。

## Previous Milestone: v0.1.8 mpv 0.42.0 重基、Anime4K 与平滑分辨率切换调查（shipped 2026-12-03）

**Goal:** vendored mpv 从 master 快照（v0.42.0-228-g35efcf53d，client API 2.7）换回官方 v0.42.0 正式版，在保持 v3.0 统一 `RenderBackend` 生命周期状态机行为不变的前提下重放全部补丁；保留并改进播放列表 API；Anime4K 以「全后端可用 + 用户可开关/选模式」方式集成；对预编译构建的「丝滑分辨率切换」特性做哈希验证 + REA/Ghidra 深度逆向调查并沉淀技术细节记忆（实现不在本里程碑，后续专门工程计划）；全程许可合规。

**Target features:**
- **VENDOR-01 重基**：`native/mpv` → 官方 v0.42.0（本地源码 `C:\Users\REDACTED\Downloads\mpv-0.42.0\mpv-0.42.0`），8 补丁重放，PATCH-DRIFT 字节级门禁恢复绿，client API 2.7→2.6 差异逐项核对
- **LCYC-01 状态机保留**：统一 `RenderBackend` 生命周期接口 + `Player`/`Mpv` dispose 生命周期在重基后 golden 冻结零改动
- **PLIST-01 播放列表**：保留 typed playlist events（`playlistEntryId` 等），新增高层 playlist API（加载/插入/跳转/移除/导航 + 事件流），只增不破
- **A4K-01 Anime4K**：全后端可用（Vulkan gpu-next / D3D11 gpu / GL gpu），用户可开启/关闭/选择模式（A/B/C 档位），shader 资产分发 + API
- **RESZ-01 平滑分辨率切换调查**（只调查不实现）：哈希验证预编译构建对应开源仓库（已起步：SHA256 `b9eef8b7…99e8`，内嵌 `v0.41.0-1113-gfd9265a90`，检出 mpv-winbuild 构建标记）；GPL 允许范围内的 REA + Ghidra（`D:\ghidra_12.2_PUBLIC`）深度逆向；系统性搜集技术细节 → 持久记忆；实现延后到未来专门工程计划
- **LEGAL-01 合规**：Anime4K MIT 署名、mpv-winbuild GPL 构建逆向合规、NOTICE 更新、不新增 DRM 组件、bundle 策略不变

## Previous Milestone: v0.1.1 简化与低内存（shipped 2026-11-07）

**Goal:** 在不破坏公共 API 与零拷贝渲染路径的前提下，先测量、后删除/合并冗余，降低 1080p 运行内存与 bundle 体积，发布 0.1.1。

**Target features:**
- P0 基线：example + 本地 1080p + 默认硬解 10 分钟 Working Set、事件重复率、六目标体积（只测量）
- P1 前端去冗：模型值相等/去重、昂贵状态懒观察、内部重复分配清理
- P2 后端等价简化：release 剔除诊断探针、合并重复实现；仅按 P0 证据调整帧环
- P3 构建体积：Linux/macOS strip 复核、LTO/gc-sections、六目标 ≤ dev.10
- P4 API/文档/CHANGELOG：零新增 API，记录已知风险
- P5 发布 0.1.1：发布前一次 CI、GitHub Release + pin、pub.dev（逐次批准）

**Hard gate:** example 应用 + 本地 1080p + 默认硬解 + 稳定播放 10 分钟的 Windows Working Set 必须 < 250 MB；超标不发布。

**Milestone constraints:** 公共 API 只增不破；不改零拷贝/帧生命周期/纹理注册；保留 GPL full 光盘栈、FFmpeg 网络协议、decoder/demuxer/BSF 与图形后端；不 backport 未合并上游 PR；不做频繁 CI。详见 `.planning/v0.1.1/PLAN.md`。

## Current State (after v3.0, 2026-10-31)

**Milestone v3.0 统一渲染生命周期与平台原生图形后端 已交付并以 `override_closeout` 关闭。** Phase 12–17.1，共 54 个计划，2026-10-26 → 2026-10-31。需求 29/31 完成；D3D-08（用户决定不切换，Windows 仍 Vulkan 优先，d3d11 为第二选择与强制项）与 HWD-03（无 Linux GPU 硬件，仅有 DRM_DISPLAY_V2 接线）为有意的部分完成，未改写为绿。

**已交付：**
- 统一 `RenderBackend` 接口（Phase 12）：Vulkan/软件后端迁移后常量与 reason 字符串零改动；ADR 0004 的 reason 语法与 `MPV_KIT_VIDEO_API` 强制变量；`report_swap`/`context_free` 只在渲染线程。
- Windows 原生 D3D11 后端（Phase 14，无 ANGLE，`pe_audit.py` CI 门禁）：上游 D3D11 render API 补丁 0010、gpu-next D3D11 分支、每控制器独立设备、d3d11va 真零拷贝（RTX 4060 `hwdec-current=d3d11va`）。
- Linux OpenGL 后端（Phase 15）：EGL 独立上下文 + 导出纹理 blit + `FlTextureGL`，仅在 llvmpipe 上验证。
- macOS 路线 ADR 0005：保留 MoltenVK→IOSurface；ADR 0006 按平台的 hwdec 默认列表（行为变更，用户 `hwdec` 仍优先）。
- 故障注入 + 强制后端矩阵 + RTX 4060 4K 30 分钟（Phase 17）；Phase 17.1 发布并钉住 bundle。
- **发布：** GitHub Release `v0.1.0-dev.4`（tag 在 `47cbbf2`，六个 LGPL bundle，含 Windows D3D11 与 Linux OpenGL），`bundles.dart` 钉到 dev.4；`mpv_kit` / `mpv_kit_libs` / `mpv_kit_video` 0.1.0-dev.4 于 2026-10-31 发布到 pub.dev（pub 源码含 tag 之后的 WR-01 修复 `d891f3b`，bundle 相同）。INT-1/INT-2（过期 pin）已对 git/path、托管 CI、RTX 4060 与 pub.dev 消费者关闭。

**收尾类型 override_closeout：** 5 个阶段的 verification 因后续提交而过期（用户选择不重跑）；7 个 todo 与 1 个 deferred 项已确认带入下一里程碑；一个 debug 会话原样保留。

**未验证 / 已知限制：** 真实 Linux GPU（NVIDIA/AMD/Intel、Wayland、GL device loss）与真实 Apple GPU 无证据；GTX 960M 上 d3d11 有效丢帧约 3.5% 对 Vulkan 约 0.5%（原因未解释）；d3d11 在示例窗口被遮挡时 4K 偶有少量 VO 丢帧；d05 像素探针 0.0 / 第二控制器首帧停滞（RBE-01 人工项）仍未定位。

**Next milestone:** TBD（v0.1.2 候选：原生分配模板去冗、LTO、mpv #15099 跟踪）。

## Previous State (after v2.0 close-out, 2026-10-25)

**Milestone v2.0 closed by user decision as a simple close-out.** 2 of 5 phases
complete (7, 8), Phase 9 partially delivered, Phase 10 halted with evidence
landed, Phase 11 never started. 6 of 10 requirements delivered; 4 explicitly
deferred. Nothing was rewritten to look complete.

**What shipped:** vendor advance to mpv 0.41.0-1115 with exact provenance and a
green gpu-next regression; the example debug cockpit (five-group HUD, event
overlay, drag-and-drop); frame-size-derived demuxer budgets with runtime
auto-tune (UHD-01); a per-path REA of Flutter 3.47.8's external-texture
consumption plus ADR 0003.

**What did not:** 8K 30-minute endurance (UHD-02), the native composition path
(COMP-02) and its latency-budget parameterisation (COMP-03). D-05 — whether the
Impeller consumption path survives the 30 s + 100-round workload — is still
unsettled: an unexplained soak abort was observed once and never reproduced.

**Next milestone:** (v2.0 时) not yet defined；已由 v3.0 承接。

## Requirements

### Validated

<!-- 现有代码已经提供并被依赖的能力（来自 .planning/codebase/ 映射）。 -->

- ✓ 纯 Dart FFI 封装的 libmpv 客户端 API：typed events、`mpv_node` 转换、异步回复、子客户端、属性观察 — existing
- ✓ 高层 `Player` 与 `MpvState<T>`，每个状态对应一个 `mpv_observe_property` — existing
- ✓ 从 mpv 文档与运行期选项表生成的属性/命令/选项目录与 typed `MpvOptions` — existing
- ✓ Flutter 插件零拷贝 Vulkan 渲染：Windows D3D11 共享纹理、Linux GL memory object、macOS IOSurface/MoltenVK，自动软件回退 — existing
- ✓ 自定义流协议桥（patch 0006），Dart 异步应答 mpv demuxer 线程 — existing
- ✓ LGPL 预构建 libmpv 的下载、sha256/MANIFEST 校验与原生资产打包钩子 — existing
- ✓ 七项下游补丁（Vulkan render backend、Vulkan hwdec、shader cache、gpu-next Vulkan、renderer 上报、stream bridge、音频设备枚举修复） — existing
- ✓ 六目标 CI 构建、ABI 审计、ASan/UBSan 与 80% 行覆盖率门禁（Linux） — existing
- ✓ `Player`/`Mpv` 的 dispose 在 hook 抛错、重入调用、重复调用下仍完成核心销毁并关闭全部流；1000 次 create/dispose soak 通过 — Phase 1
- ✓ dispose 后 31 个公共 `Mpv` 入口抛 `StateError` 且不进入 native；API 冻结由反射测试约束 — Phase 1
- ✓ 失败注入回归套件（抛错监听器/dispose hook/流源 read·seek·close）、1000-cycle soak 与 CI tag 接线 — Phase 1
- ✓ `MpvVideoController.create` 原子化：畸形/新版本插件响应抛 `PlatformException(code: render_init)`（绝不 TypeError、绝不静默降级 software），携带 textureId 时释放 native 上下文，后续步骤失败回滚路由表/hook/native 上下文并可重试 — Phase 2
- ✓ 控制器 dispose 异常安全：native 通道抛错时事件流仍关闭（监听器收到 done）且错误可见；dispose 竞态中的在途 resize/ICC 失败被丢弃，活控制器上同等失败仍抛出 — Phase 2
- ✓ 100 轮 resize/dispose 交错与 100 次 create/dispose 循环 soak：Dart 记账层零泄漏（STAB-01 分句），并发 `Player.dispose` 单次 teardown、双调用方共享同一结果（IN-05 关闭） — Phase 2
- ✓ 三个 Dart 包全部纳入 80% 行覆盖率门禁；`flutter-video-coverage` 任务用 linux 任务构建的 libmpv 构件跑通 channel 测试（单一构建来源） — Phase 2
- ✓ 流源 open/read/seek/close 失败经 `Player.errors` 暴露并保留原始异常类型与消息；seek 失败不终止播放；demuxer 语义不变 — Phase 3
- ✓ 属性观察/解析失败路由 `Player.errors`；事件排空故障免疫（坏事件/抛错监听器不中断后续事件）；被弃 reply future 不再产生未处理异步错误 — Phase 3
- ✓ Windows/macOS 回退原因诚实化（D3D11 HRESULT、Metal 探测、CreateImage 空引用守卫） — Phase 3
- ✓ 可重复基准（decode 微基准 + 真机播放/循环/resize 集成基准）与改动前基线记录 — Phase 4
- ✓ 每个属性事件单次 mpv_node 解码（计数器证明）+ time-pos 节流路径零分配；decode-double −38%、decode-map −49% — Phase 4
- ✓ 4K 3840x2160 连续 30 分钟：零丢帧、avsync 峰值 4.7e-05、累计漂移 −0.033s 有界、无积压 — Phase 4
- ✓ 4K/8K UHD：4K 30 分钟达成；8K 经用户确认撤下（无 8K 视频测试条件）——探索中发现的提交内存耗尽崩溃已记录（CONCERNS.md/docs/perf），供将来支持 8K 时参考 — Phase 4
- ✓ 补丁漂移 CI 门禁：base+patches == vendor 字节级成立（补丁集重生成：0004+0005 合并、0008 集成修正新增）— Phase 5
- ✓ 仓库卫生：bt/ 22 个 DLL 出库、pubspec.lock 入库并有文档化政策 — Phase 5
- ✓ 版本/部署目标/SDK 一致性检查器 + 全部漂移修复（podspec 12.0、sdk ^3.10.0 ×5、README 精确版本、ADR-0002 重写）— Phase 5
- ✓ 发布自证（SHA256SUMS ↔ tar ↔ MANIFEST）+ pin 新鲜度 CI 检查 — Phase 5
- ✓ 真实插件 integration test（无 mock，create→渲染一帧→dispose）本地真机通过并接入三平台 CI runner（Linux xvfb/Windows/macOS，构件复用不重建）— Phase 6
- ✓ MPV_KIT_REQUIRE_LIBMPV 显式失败守卫：CI 中缺库/错库响亮失败，静默 skip 消灭 — Phase 6
- ✓ 六目标矩阵完整且无未授权 continue-on-error（审计脚本守卫防削减）— Phase 6
- ✓ 未知选项记录可见化（`ignoredOptionsForTesting` + developer.log）、库解析回落可观测（`MpvLibrary.resolvedPath`/`lastOpenAttempts`）、shader-cache 容忍精简构建 — Phase 3

### Validated in v2.0

- ✓ vendor 推进至 mpv v0.41.0-1115-gb2c255c13（blob 归因+全树 diff=0 精确识别；PATCH-DRIFT 字节级绿；v1 0008 错误归因被证实为上游两提交）— REBASE-01 / Phase 7
- ✓ gpu-next 回归：seek 恢复显式测试、全套件、基准绿；4K 30 分钟复验因宿主磁盘满受阻（环境，非代码回归）— REBASE-02 / Phase 7
- ✓ example 调试座舱：五组属性 HUD（F9 切换、事件流叠加、合成路径行）+ 拖拽播放（视频白名单、非视频提示）— HUD-01/02、DND-01 / Phase 8
- ✓ demuxer 队列按帧尺寸推导 + 运行时自动调参（1080p/4K/8K 公式矩阵有单测；8K 60 s 全 v1 门禁绿，v1 曾在 ≤40 s 崩溃）— UHD-01 / Phase 9
- ✓ Windows 外部纹理消费路径的静态取证：两种表面类型都经 ANGLE，DXGI 资源归 mpv_kit 自己的 D3D11 设备，无 fence/keyed mutex；Impeller 仅去掉 Ganesh 每次 resolve 的 flush/reset — COMP-01 / Phase 10
- ✓ ADR 0003 记录路线判定：3.47.8 上「无 ANGLE」不可验证；Impeller 不等于绕过 — Phase 10

### Validated in v3.0

- ✓ 统一 `RenderBackend` 生命周期接口，现有 Vulkan/软件后端迁移且无回归（golden 冻结零改动、常量审计 ok、RTX 4060 4K 与 Phase 4 持平、渲染线程亲和、`MPV_KIT_VIDEO_API`）— RBE-01..08 / Phase 12（RBE-01 的 d05 像素探针 0.0 为人工待办，用户 UAT 接受）
- ✓ macOS 路线 ADR 0005（保留 MoltenVK→IOSurface）、macOS 经 `RenderBackend` 行为不变、VideoToolbox 在 MoltenVK 上零拷贝（hosted macos-15 VM 证据）— MAC-01/02、HWD-04 / Phase 13
- ✓ Windows 原生 D3D11 后端（无 ANGLE、PE 审计门禁、补丁 0010、gpu/gpu-next 变体、独立设备 + 共享纹理环 + fence、device lost 映射）— D3D-01..07 / Phase 14
- ✓ Linux OpenGL 后端（EGL 独立上下文、导出纹理、`render_gl_smoke`、auto 链 vulkan/gpu-next → opengl/gpu → vulkan/gpu → software；仅 llvmpipe）— GLX-01..04 / Phase 15
- ✓ 按平台 hwdec 默认列表（ADR 0006）、Windows d3d11va 真零拷贝（RTX 4060）、`hwdec-current` 断言与软件解码路径 — HWD-01/02/05 / Phase 16
- ✓ 回退链故障注入、`MPV_KIT_VIDEO_API` 强制后端 CI 矩阵、`MPV_KIT_REQUIRE_HWDEC` 守卫、RTX 4060 上 d3d11/Vulkan 各 4K 30 分钟（前台零丢帧）与 100 轮 resize/dispose soak — VER-01..04 / Phase 17
- ✓ 发布并钉住含 D3D11/OpenGL 的 bundle（`v0.1.0-dev.4`），三包 0.1.0-dev.4 发布到 pub.dev，INT-1/INT-2 关闭 — Phase 17.1
- ✓ 严格 `MpvLibrary.open`（显式路径/`MPV_KIT_LIBMPV_PATH` 失败即抛）、stamp 仅在 MANIFEST 库齐全时可信（WR-01）、Linux pinned-only 消费者路径 CI — quick 261028-moj / 261031-wrf

### Validated in v0.1.8

- ✓ vendored mpv 换回官方 v0.42.0 正式版并重放补丁集（7 个），PATCH-DRIFT 字节级门禁绿，client API 2.7→2.6 — VENDOR-01.. / Phase 23
- ✓ 统一 `RenderBackend` 生命周期状态机 + `Player`/`Mpv` dispose 重基后行为不变，golden 冻结重新验证（`golden-freeze-24`）— LCYC-01.. / Phase 24
- ✓ 高层播放列表 API（加载/插入/跳转/移除/导航 + 事件流），只增不破 — PLIST-01.. / Phase 25
- ✓ Anime4K 集成：全后端可用 + 用户开关/档位（MIT 署名入 NOTICE）— A4K-01.. / Phase 26
- ✓ 平滑分辨率切换调查：哈希验证 + Sigstore 证明 + 行为规格报告 + RESZ-F1 阶梯设计归档（只调查不实现）— RESZ-01..04 / Phase 27
- ✓ 许可审计与 NOTICE 更新；Release v0.1.8 stable + pin + pub.dev 三包 0.1.8 — LEGAL-01.. / REL-01.. / Phase 28

### Validated in v0.1.9

- ✓ 死代码与潜伏 bug 清算：28 行分级台账，7 项修复 + 3 项死代码删除，golden 重冻（仅 `fault.txt` 变动）— BUGCLN-01..02 / Phase 29
- ✓ Context7 影响面证据链 + 外部数据面完整性核验；SECURITY.md 公开入仓 threats_open=0 — CTX7SEC-01..02 / Phase 30
- ✓ Release v0.1.9 stable + Latest + pin + pub.dev 三包 0.1.9 — 2026-12-04

### Validated in v0.1.10

- ✓ playlist 测试竞态 flake 根因加固 — FLKE-01..05 / Phase 31
- ✓ C-#5 dispose 异步拆除（`Mpv.disposeAsync()` 有界拆除 + create lease）— LIFE-01..06 / Phase 32
- ✓ C-#6 method channel 陈旧句柄守卫（零句柄三防线 + vulkan 崩溃根因修复）— LIFE-07..10 / Phase 33
- ✓ 播放列表缩略图：`mpv_kit` 引擎 + `mpv_kit_video` 便捷层 + 兼容门面 — THMB-01..08 / Phase 34
- ✓ 死代码 / 无用代码清理台账 + 基线实测（零删除合法关闭；SI 根因归因 = 工具链漂移）— PERF-01..05 / Phase 35
- ✓ Release v0.1.10：GitHub Release stable + Latest + pin + pub.dev 三包 0.1.10 — REL-01..05 / Phase 36

### Active

<!-- v0.1.11 范围：详见 REQUIREMENTS.md。 -->

- [ ] GSD 任务路由 Skill（项目内，全阶段使用）（v0.1.11）
- [ ] 社区字幕问题逐项验证 → 命中才修（v0.1.11）
- [ ] 字幕薄拼接 API：轨道管理与双字幕 / 同步与导航 / 样式值对象 / 加载策略 / 过滤器（v0.1.11）
- [ ] 现有字幕代码简化（先验证再精简）（v0.1.11）
- [ ] 250MB 字幕开启硬门（仅原生选项调优）（v0.1.11）
- [ ] Release v0.1.11 + pub 页面完善（mpv_kit / mpv_kit_libs 160，mpv_kit_video 150）（v0.1.11）

<!-- 历史 v3.1 Active 已被 v0.1.1（P0-P5）取代交付；更早候选见下方旧列表。 -->

<!-- 以下为更早的候选（未纳入 v3.1）；v3.0 遗留见 todos/pending。 -->

- [ ] **稳定的呈现纹理句柄（Describe）**：quick 261030-umq 测得每次运行 7440/7440 次句柄变化，Flutter 的单句柄缓存每帧未命中（bind 约 0.44–0.52 ms/帧）
- [ ] d3d11va-zero-copy 与 d3d11va-copy/Vulkan 的 A/B；MMCSS 线程调度
- [ ] 延后的发布门禁（deferred publish gate）
- [ ] GTX 960M 上 d3d11 慢于 Vulkan 的探查；之后重新评估 **D3D-08**（Windows auto 链 d3d11 优先）
- [ ] 真实 Linux GPU 证据（vaapi 互操作，关闭 **HWD-03**；NVIDIA/AMD/Intel、Wayland、GL device loss）与真实 Apple GPU 证据
- [ ] 已确认带入的 7 个 todo：第二控制器首帧停滞 / d05 像素探针、示例 HUD 增强、GTX960 + 核显笔记本 4K 回退软件、Phase 12 review 跟进与 Nyquist 缺口、macOS route 单次截图 oracle、d3d11 慢于 Vulkan（Maxwell）

### Deferred from v2.0（继续延后，用户 2026-10-26 决定）

- UHD-02：8K 7680x4320 × 30 分钟门禁（仅跑到 60 s 全绿）
- COMP-02：原生合成路径实施 + ANGLE 运行时回退 + `backend`/`reason`/HUD 上报
- COMP-03：compositor 延迟预算实测参数化（现为 `CompositorLatency() == 4`）+ 100 轮交错 soak

### Deferred (v2.0 close-out)

- **D-05 未 settle**：Impeller 在 30 s + 100 轮负载下是否可行从未被证伪也从未被证实；10-05 的 soak 中止未复现、未解释。
- **Phase 10 未完成**：10-08/10-09/10-06 放弃；`10-VERIFICATION.md` 保持 `gaps_found`，ADR 0003 保持 `inconclusive`。
- **Phase 11 未开始**：路线（上推 issue / 升级绕过 / 自改 ANGLE）只有记录，没有实施。


### Out of Scope

- **移动端（Android/iOS/web）** — 本阶段明确不做；渲染互操作与 bundle 目标都未覆盖。
- **破坏性公共 API** — 所有改动必须向后兼容；v3.1 经用户决定（2026-11-01）允许只增不破的新增 API。
- ~~版本发布节点、CHANGELOG、pub 发布流程~~ — 已被取代：v3.0 的 Phase 17.1 经用户明确决定发布 GitHub Release `v0.1.0-dev.4` 并将三包发布到 pub.dev（2026-10-30/31）。后续版本发布仍须用户逐次明确批准。
- **display-sync/vsync 回报、HDR** — 继续暂缓（播放列表 v0.1.8、缩略图 v0.1.10 已交付；字幕纳入 v0.1.11 范围）。
- **在线字幕搜索 / 翻译 / Whisper 自动字幕（v0.1.11）** — 所有播放器都做在 App 侧 HTTP/ML，不属于渲染引擎；mpv_kit 只以 `sub-add memory://` 提供 App 侧接入点。
- **字幕浏览器 / 编辑器 / TTS 朗读 / 合并字幕 / 两点同步（v0.1.11）** — mpv 0.42.0 只暴露当前与前瞻窗口事件，这些功能需要外挂解析器与 UI，违背「不主动造码」。
- **mpv_kit_video 的 Android / iOS 平台声明（v0.1.11）** — 不为 pub 分数加空壳实现；移动端渲染后端另立里程碑（诚实上限 150 分）。
- **libmpv bundle 构建配方改动（v0.1.11）** — 不改 `native/build/*`；`sub-filter-jsre` 与 SRV3 字幕因此不可用，文档标注即可。
- **新增第三方依赖（v0.1.10 默认）** — 缩略图优先用自带 libmpv 后台解码，保持许可与供应链面不变；确需引入时先过许可核对 + 安全审查再议。
- **DRM 解密组件（libdvdcss / libaacs / libbdplus）** — 法律风险最高的三类组件，禁止进入 bundle（LEGAL-01 立场）。
- **构建体积优化（strip 复核 / LTO / gc-sections）** — v0.1.10 清理阶段聚焦运行期效率与内存占用；体积方向用户未选，留待后续。
- **RESZ 平滑分辨率切换的实现** — 仍是未来的专门工程计划（RESZ-F1 阶梯设计已归档）。
- **Windows 默认切到 d3d11 优先（D3D-08）** — v3.0 用户决定保持 Vulkan 优先（GTX 960M 有效丢帧 d3d11 约 3.5% vs Vulkan 约 0.5%）；待慢速原因解释后再议（见 Active）。
- **nvdec、gpu-next over GL（补丁 0011）、device lost 原地重建、原生 Metal 后端** — 明确延后（REQUIREMENTS Future：HWD-F1/GLX-F1/RBE-F1/MAC-F1）。
- **推倒重写现有渲染路径** — v3.0 允许新增平台后端与统一接口，但现有 Vulkan/软件路径行为不变、每个新后端可独立回滚（2026-10-26 修订，原为「大规模渲染架构重写」）；该约束继续适用。
- **Windows ANGLE 路线** — 用户明确禁止：mpv_kit 自己的渲染链路不得经 ANGLE/EGL（Flutter 引擎内部消费 DXGI 句柄时使用 ANGLE 不在我们控制范围内）。

## Context

- 仓库当前在 `feat/mpv-master-upgrade` 分支（PR #1 待合并；`main` 仍钉 dev.3）。v2.0 期间 vendored mpv 推进到 `v0.41.0-1115-gb2c255c13`；v3.0 新增上游 D3D11 render API 补丁 0010 及 gpu-next D3D11 分支，Windows bundle 加入 shaderc + 共享 SPIRV-Cross，Linux bundle 打开 GL/EGL。
- 里程碑 v2.0 以 `override_closeout` 关闭：Phase 9/10/11 未完成部分写入 `MILESTONES.md` 的 Known Gaps / Deferred，不回填为绿。
- 现有文档：`docs/ARCHITECTURE.md`、`docs/ARCHITECTURE-diagrams.md`、`docs/adr/0001`–`0006`（0004 后端上报、0005 macOS 路线、0006 hwdec 默认值）、`docs/reverse-engineering/`（01/02/03）。
- 代码库映射位于 `.planning/codebase/`（STACK、ARCHITECTURE、STRUCTURE、CONVENTIONS、TESTING、INTEGRATIONS、CONCERNS），缺陷与脆弱点以 `CONCERNS.md` 为准。
- 真机验证目前只有 Windows x64（RTX 4060，另有 GTX 960M + HD 530 笔记本）；Linux 仅 llvmpipe/lavapipe，macOS 仅 hosted macos-15 VM（MoltenVK）。
- 本地 `bt/` 下的 `libmpv-2.dll` **带 patch 0006**（导出 `mpv_kit_stream_*`）。Windows 没有 rpath，直接把它设为 `MPV_KIT_LIBMPV_PATH` 会因依赖 DLL 不在搜索路径而静默回落到 PATH 上的 stock 库；要跑流源测试必须同时把 `bt/` 加进 PATH。Phase 1 曾因此错误地把 3 条可执行测试记为「环境受限」。
- v2.0 之前的已知问题（多数已在 v1.0 修复）集中在：`Player.dispose` 非异常安全、`Mpv` 方法在 dispose 后仍可调用、属性事件重复解码、`MpvVideoController.create` 解析失败无回滚、流源错误被吞、`bt/` 38MB DLL 入库、`pubspec.lock` 被忽略、SDK 约束不一致。
- 探索阶段曾误判"Linux/macOS `create` 必然失败"与"系统 libmpv 不支持 `gpu-shader-cache-dir`"；经源码复核均为误报，现状可用但缺少测试与可读错误。
- **v0.1.10 起点（2026-12-04）**：v0.1.9 已发布（Release stable + Latest、bundle pin `v0.1.9`、pub.dev 三包 0.1.9）；阶段目录已归档到 `.planning/milestones/v0.1.8-phases/`（23–28）与 `.planning/milestones/v0.1.9-phases/`（29–30），golden 冻结清单现位于 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`。
- **已知稳定性债务（v0.1.10 的起点）**：`playlist_test.dart`「coalesced property events」用例在 v0.1.8 / v0.1.9 两次发布 CI 的最慢 macOS 腿上各 flake 一次（重跑即绿），根因是对「mpv 调度队列 FIFO」的隐式假设；C-#5 `Mpv.dispose()` 在创建它的 isolate 上同步调用 `mpv_terminate_destroy`，拆除时长不定——现有 `dispose()` 先关流桥再销毁，30 s 流桥读超时并不是它的上界，真正无上界的是 `mpv_wait_async_requests`、核心线程 join 与 `cancel_open` join（源码分析，各段耗时未实测）；C-#6 method channel 以 int 传递裸 mpv 句柄与 9 个符号地址，dispose / hot restart 后是陈旧地址（热重启后旧 core 是泄漏而非释放，地址指向孤儿 core 的有效内存；插件不链接 libmpv，该地址无法彻底移除）。
- **缩略图基座**：`Player.screenshot()`（`screenshot-raw`）与 `MpvScreenshot` 已存在；`MpvPlaylistEntry` 无缩略图字段；高层播放列表 API 在 `packages/mpv_kit/lib/src/player/player.dart`。
- **缩略图可行性（源码级证据，阶段内仍须实测）**：`screenshot-raw` 要求存在 `config_ok` 的 VO（`native/mpv/player/screenshot.c:353-354`）；`vo=null` 是真实 VO（`video/out/vo_null.c`，reconfig 返回 0），未实现 `VOCTRL_SCREENSHOT` 时回退到软件截图 `vo_get_current_frame`（取最后入队帧，seek 后保留、reconfig 时清空）；仓库已有 `vo=null` 下截图的测试（`packages/mpv_kit/test/player_test.dart:198-209`、`stream_bridge_test.dart:131-137`）。→ 后台第二个 `Mpv` 实例（`vo=null` / `ao=null`）解码到时间点后 `screenshot-raw` 可行，零新依赖；同进程双实例有先例（`packages/mpv_kit/test/mpv_test.dart:117-128`）；`MpvLibrary.open` 的缓存是 Dart static（每个 isolate 一份，只保证库只映射一次）；包内目前没有任何 isolate 用法。`MpvScreenshot` 字段为 `width/height/stride/format/data`（默认 `bgr0`，`data` 是 `stride*height` 字节拷贝）；`Player.screenshot()` 失败抛 `MpvException` 而非返回 null。
- **flake 根因线索（静态分析，阶段内须动态验证）**：`mpv_get_property` 走 `mp_dispatch_lock`（`native/mpv/player/client.c:1073-1078`），核心先服务 `lock_requests` 再处理命令队列（`native/mpv/misc/dispatch.c:283-286`）；因此 `removeById` 的同步实时读可能先于突发写入被服务，看到突发前的列表 `[A]` 而非 `[B, D, A, C]`，算出下标 0/1 并删掉 B/D，`expect(removed, isTrue)`（`playlist_test.dart:601`）失败。`native-verify.yml` 的 macOS（macos-15 / macos-15-intel）、Windows、Linux job 都跑完整 `playlist_test.dart`，无超时与重试；该文件缺 libmpv 时直接失败不跳过。
- **example 接入点与 Flutter 层先例**：`PlaylistSection`（`example/lib/debug_playback_sections.dart:452`，逐条目循环约 487–494 行）；`mpv_kit_video` 的 Flutter 层功能先例是 `Anime4kAutoTier`（`packages/mpv_kit_video/lib/src/anime4k/anime4k.dart`）。
- **效率与死代码的既有结论**：v0.1.1 留下 1080p Working Set 基线与 < 250 MB 硬门禁（`.planning/v0.1.1/BASELINE.md`、`docs/perf/2026-11-07-1080p-memory.md`）；Phase 29 的死代码扫描把 `mpv_kit_video` 整体当保护面排除、未分类，产品代码内 TODO/FIXME 为零。
- **发布流程残留**：`release.yml` 的 publish job 仍无条件 `--prerelease`，转正须手工 `gh release edit <tag> --prerelease=false --latest`；`SECURITY.md` 的 SC-3 行仍写 `v0.1.8` pin（v0.1.10 发布阶段随 pin 一并更新）。
- **v0.1.11 起点（2026-12-27）**：v0.1.10 已发布（tag `4cae09e`、pin `c34cdfe`、pub.dev 三包 0.1.10，`phase complete --phase 36` → is_last_phase）；阶段目录 31–36 归档到 `.planning/milestones/v0.1.10-phases/`。字幕面现状：`Player` 只有 `subtitleTrack / subtitleText / subtitlesVisible / subtitleDelay / selectTrack / addSubtitle / setSubtitlesVisible / setSubtitleDelay`；`MpvTrack` 缺 `forced / image / external-filename / main-selection`；生成的 `MpvOptions` 已含 92 个 `sub-*` / `secondary-sub-*` / `slang` / `subs-*` 常量。bundle 配方（`native/build/deps.sh`）：libass 0.17.5 + harfbuzz 14.6 + freetype 2.14.3 + uchardet 0.0.8，字体 DirectWrite / CoreText / fontconfig；`-Djavascript=disabled`、`-Dsubrandr=disabled`；mpv 0.42.0 的 `sub-filter-regex` 在 Windows 不编译（`meson.build:332 posix = not win32`）。内存旋钮（原生，无需代码）：`sub-glyph-limit` / `sub-bitmap-max-size`（`sd_ass.c:290 ass_set_cache_limits`）、`sub-ass-prune-delay`（默认 -1 = 整个 ASS track 驻留）。无字幕基线 244.5–248.2 MiB（P35）。预研文档（本地，不入库）：`.planning/tmp/v0111-pre/` 三份——mpv 0.42.0 字幕源码全图、社区字幕 issue 研究（mpv#19022 / #16580 / #18676 / #19053 / #15172 等）、PotPlayer 字幕行为规格（74 项，Tier 1=27 / 2=23 / 3=23，PP-S-19 未入排名表；仅来自 `D:\PotPlayer\Language\*.ini`、`CmdLine64.txt`、`Extension/api.txt` 等纯文本资源，零二进制分析）。pub 分数：mpv_kit_video 100/160（描述过长 −10、无 example −10、格式化 −10、依赖下界 `^0.1.2` 降级分析 82 错 −20、macOS 插件无 SwiftPM −10——非「Android/iOS 未声明」，见里程碑约束）；mpv_kit / mpv_kit_libs 130/160（各差描述 / example / 格式化）。

## Constraints

- **Compatibility**: Windows 10+、macOS 12+（实际 bundle 目前需 macOS 15）、Linux glibc 2.35+；x64 与 arm64 六个桌面目标。
- **API**: 公共 API 只增不破（破坏性变更禁止；新增 API 自 v3.1 起允许）。
- **Change size**: 每项改动尽量小、可独立回滚；拒绝大范围重写。
- **Platform**: 不做移动端与 web。
- **License**: FFmpeg 保持 LGPL；默认发布 bundle 为 GPL-3.0+ full（ADR 0007），自建可用 `MPV_KIT_FLAVOR=lgpl`；禁止 nonfree 依赖进入 bundle。
- **Verification**: 真实插件行为必须在 CI runner 上验证；mock channel 不能替代。
- **Graphics (v3.0)**: mpv_kit 自己的 Windows 渲染链路不得经 ANGLE/EGL/WGL-GL（`pe_audit.py` CI 门禁）；新后端须可独立回滚，auto 链为 平台原生 → Vulkan → 软件。
- **Release**: 发布 tag 只打在门禁全绿的候选上。v0.1.10 起（用户 2026-12-04 授权）门禁全绿即自动发布：tag → Release → bundle pin → pub.dev 三包；任何失败立即停下汇报，绝不推红。取代 v3.0 的「逐次明确 go」规则。
- **Protected surface（v3.0 起，用户硬约束）**: 统一 `RenderBackend` 生命周期、平台原生图形后端与 golden 测试不得删除或改动架构；仅允许缺陷级外科修复，且每项配故障测试 + golden 重新验证（Phase 29 起的许可，v0.1.10 延续）。

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| 本里程碑只优化现有源码，不加新功能 | 用户要求"基于原先源码尽可能小改动大收益"（v0.1.1） | ✓ v0.1.1（已被取代：v0.1.8 / v0.1.10 起按里程碑目标新增功能） |
| 公共 API 冻结 | 降低回归面，避免与优化工作纠缠 | ✓ v3.0 / v0.1.1（用户 2026-11-01 起改为「只增不破」） |
| 不设发布节点 | 用户明确版本发布不着急（v0.1.1） | ✓ v0.1.1（已被取代：Phase 17.1 起恢复发布节点，见下方 D-04 被取代一行） |
| 只覆盖六个桌面目标 | 移动端渲染与 bundle 工作量大，且不在当前目标内 | — Pending |
| 性能改动必须先有基准数据 | 防止"优化"退化为重构 | — Pending |
| 生命周期不变量用「失败注入 + soak」固化，而不是只写文档 | 退出码与流关闭是可观测证据 | ✓ Phase 1 |
| 同步广播控制器的关闭必须走一个派发安全的助手 | 在监听器内重入 dispose 是真实可达路径 | ✓ Phase 1 |
| 验证结论必须区分「测过且通过」与「因环境没跑」 | Phase 1 曾把可执行测试误判为环境受限，导致 4 条真值长期悬空 | ✓ Phase 1 |
| create 响应的 backend 字段严格校验（garbage 抛错而非静默 software 降级） | 同仓库插件/Dart 对里任何其他值都是协议断裂,STAB-04 要求它可见 | ✓ Phase 2 |
| 重入 dispose 与并发 dispose 在调用时刻不可区分,一律共享 in-flight future;hook 内 await dispose 列为禁止模式 | 死锁不可恢复,而早返回语义可恢复;unawaited 重入模式(Phase 1 固化)不受影响 | ✓ Phase 2 |
| 覆盖率任务消费 linux 构建的 libmpv 构件,不重复构建 | 单一构建来源(BUILD-01 方向);构件缺失时 download 步骤先响亮失败 | ✓ Phase 2 |
| seek 失败上抛但不终止播放 | mpv 语义允许瞬时 seek 失败;只有 open/read 终止播放 | ✓ Phase 3 |
| 用户监听器抛错仍进 zone(不吞用户代码),只保证排空存活 | Dart 同步控制器标准语义;Player 自身监听器已全 containment | ✓ Phase 3 |
| errorString/eventName 移除 post-dispose 守卫(IN-02) | 纯查找不触 handle;处置文件明确授权 Phase 3 重定基线 | ✓ Phase 3 |
| 基线必须先于一切优化提交 | ROADMAP criterion 1 的"改动前基线";计划顺序强制 | ✓ Phase 4 |
| 8K 崩溃是数据不是环境噪声,门禁不放松 | 可复现 3 次 + WER 证据;放松门禁等于隐藏稳定性缺陷 | ✓ Phase 4 |
| 基准 libmpv 用 hook 构建(dev.3),bt/ 旧 DLL 不可用于渲染基准 | bt/(10 月 15 日预重基)的 render_context_create 报 not implemented,静默落 software | ✓ Phase 4 |
| 补丁集从 vendor 树重生成而非接受语义门禁 | 旧 0004 含 5 个仅存在于 vendor 的手工重排 hunk,逐字应用永不等于 vendor;排除列表会掩盖真实漂移 | ✓ Phase 5 |
| pubspec.lock 提交(非忽略) | workspace + 应用 + BUILD-02 复现性;CI 解析可重现 | ✓ Phase 5 |
| Git Bash 下 PATH 条目必须 POSIX 形式 | D:/... 条目不被转换,依赖解析失败静默回落(实测) | ✓ Phase 5 |
| 合成问题用证据改写,不用口号 | 3.47.8 的 Windows Impeller 是 GLES-over-ANGLE;「启用 Impeller = 无 ANGLE」被二进制证据证伪 | ✓ Phase 10 |
| `inconclusive` 不得写成「不可行」 | D-05 未跑完时,失败归因于 harness 缺陷而渲染器;结论必须与证据强度匹配 | ✓ Phase 10 |
| 里程碑收尾允许 `override_closeout` | 用户决定简单收尾;未完成阶段记为未交付,不补跑、不改写已有验证结论 | ✓ v2.0 close |
| Phase 12 判 human_needed 的三项由用户 UAT 接受（SC1 第二控制器像素探针 0.0 转待办；RTX 4060 渲染 600 s 零掉帧代替 30 分钟渲染；CR-01 修复后不重跑真机） | 根因与重构无关、行为与基线一致；单独排查更高效 | ✓ Phase 12 |
| mpv_kit 自身链路不经 ANGLE；Flutter 自己的 ANGLE 合成器保留（引擎所有） | GTX 960 + 核显笔记本退回软件渲染（dropped 1046、avsync 23.7 s），由 Phase 14 D3D11 后端解决 | ✓ v3.0（D3D11 后端 + PE 审计门禁；该笔记本现走 Vulkan 或 d3d11，不再软件） |
| 公共 `MpvVideoBackend` 枚举不变，真实 API 经 `reason` 首 token 上报（ADR 0004），wire 名严格校验 | 公共 API 冻结；新后端只增加 wire 名与候选项 | ✓ Phase 12 |
| `MPV_KIT_VIDEO_API` 强制后端且永不回退（含 software） | CI 要能分别验证各后端；强制失败即 `render_init` | ✓ Phase 12/17 |
| 搬迁提交不改任何常量与 reason；golden 先于搬迁冻结 | 行为不变可被 diff 证明 | ✓ Phase 12 |
| Windows 保持 Vulkan 优先，d3d11 为第二选择与强制项（D-08 / D3D-08 未切换） | 用户 2026-10-29 选 keep；GTX 960M 上 d3d11 有效丢帧约 3.5% vs Vulkan 约 0.5% | ⚠️ Revisit（慢速原因解释后） |
| FIFO 深度 2 就绪队列，`report_swap` 在发布时上报（261029-rcc） | 旧「取帧时 swap」在 RTX 4060 上丢弃 123/128 帧；FIFO 转为实际显示帧，A/B 有效丢帧 1→0 | ✓ quick 261029-rcc |
| 上游 D3D11 render API 以 backport 补丁 0010 引入，不自定义 ABI | 自定义 ABI 与上游 PR #17764 下次 rebase 必然冲突 | ✓ Phase 14 |
| 每个 D3D11 控制器独立 `ID3D11Device` + 共享纹理环 + fence 后发布，隔离期保持 4 | 不依赖 keyed mutex；与 Flutter 设备解耦 | ✓ Phase 14 |
| macOS 保留 MoltenVK→IOSurface（ADR 0005，accepted） | 成本/弃用风险比较后不新增 macOS 候选；原生 Metal 等 libplacebo 支持后重评（MAC-F1） | ✓ Phase 13 |
| Linux GL 用独立 EGL 上下文 + 导出纹理 blit，不入 Flutter share group；nvdec 与 gpu-next over GL 延后 | 隔离故障域；LGPL 安全 | ✓ Phase 15（仅 llvmpipe 验证） |
| `Player` hwdec 默认改为按平台有序列表（ADR 0006），记为行为变更；用户 `hwdec` 优先 | 零拷贝候选在前 | ✓ Phase 16 |
| 严格 `MpvLibrary.open`：显式路径/`MPV_KIT_LIBMPV_PATH` 失败即抛，不再静默回落 | 防止回落到 PATH 上的 stock 库掩盖错误 | ✓ quick 261028-moj |
| 运行中的控制器不切换后端；device lost = 一个事件并停止渲染（RBE-F1 原地重建延后） | 确定状态优先于隐式恢复 | ✓ Phase 17 |
| 发布 tag 只打在经两次门禁（PR gate + 演练）的候选上并需用户明确 go（否决 b524b3a，批准 47cbbf2） | 先做 umq 再发布，避免发出未完成的候选 | ✓ Phase 17.1 |
| D-04「不发布 pub.dev」被取代：三包 0.1.0-dev.4 发布到 pub.dev，先 dry-run 再单独确认 | 用户 2026-10-30 决定；pub 消费者才能拿到 D3D11/OpenGL | ✓ Phase 17.1（pub 源码含 tag 之后的 WR-01，bundle 相同） |
| `MPV_KIT_REQUIRE_HWDEC` 守卫与 hook stale-stamp 修复（stamp 需 MANIFEST 库齐全） | 静默 skip / 空 bundle 曾掩盖失败 | ✓ Phase 17 / 17.1 / 261031-wrf |
| 里程碑以 `override_closeout` 收尾：过期验证不重跑，todo 带入下一里程碑 | 用户选择；如实记录而非补绿 | ✓ v3.0 close |
| vendored mpv 换回官方 v0.42.0 正式版并重放补丁集（7 个），以 PATCH-DRIFT 字节级门禁为准 | master 快照不可复现、溯源弱；正式版 + 补丁可字节级验证 | ✓ v0.1.8 |
| RESZ 平滑分辨率切换只调查不实现：RE 派生代码不进发布产物，证据目录永不入库 | 合规红线 + 用户决定；实测移到 RESZ-F1 | ✓ v0.1.8 |
| 死代码清算遇保护面：授予缺陷级外科修复许可，每项配故障测试 + golden 重新验证 | 最有价值的缺陷多在保护面内；行为不变须由 golden 重新证明 | ✓ v0.1.9 |
| SECURITY.md 公开入仓（纯事实供应链声明）；RE 姿态文档仅本地 | 两者性质不同：事实声明 vs RE 活动描述 | ✓ v0.1.9 |
| v0.1.10：延续外科修复许可处理 C-#5 / C-#6，架构与状态机不变 | 两项缺陷都在受保护的 dispose 生命周期与通道契约内 | ✓ Phase 32 / 33 |
| v0.1.10：C-#5 变体先实测再裁定（libmpv 握手 / 一次性 helper isolate / 有界等待）；验收指标是「平台线程最长连续阻塞时间」数值 | 各段耗时从未测量，握手能否把阻塞压到有界只是推断；「dispose 变成了 Future」不是可观测证据 | ✓ Phase 32（Plan A：`Mpv.disposeAsync()` 有界拆除；LIFE-01/02 achieved-on-3-of-6-legs 裁定 a） |
| v0.1.10：C-#6 保留通道句柄地址 + lease 守卫，不改为不透明 id 注册表（用户 2026-12-04 裁定） | 插件不链接 libmpv，没有 native 侧能把 id 解析回句柄；lease 能保证地址被解引用那一刻有效 | ✓ Phase 33 |
| v0.1.10：热重启孤儿 core 先复现定性，确认是缺陷才做最小外科修复（用户 2026-12-04 裁定） | 「孤儿 core 的 wakeup 回调指向已死 isolate」只是未验证假设；清扫会触及插件 dispose 路径 | ✓ Phase 33（X9 孤儿核：known-limitation，RULING X9） |
| v0.1.10：缩略图 = 按需 + 整表预生成；引擎在 `mpv_kit`，便捷层在 `mpv_kit_video` | 纯 Dart 引擎可在现有真 libmpv CI 中测试；Flutter 层只做图像转换与 widget | ✓ Phase 34（+ 兼容门面 D10） |
| v0.1.10：清理阶段 = 死代码 + 实测效率优化，先基线后动手 | 性能改动必须先有基准数据（既有决策） | ✓ Phase 35（零删除合法关闭；SI 根因 = 工具链漂移） |
| v0.1.10：门禁全绿后自动发布，任何失败即停、绝不推红 | 用户 2026-12-04 授权，取代「逐次批准」规则；pub.dev 发布不可撤回 | ✓ Phase 36（v0.1.10 已发布；不可逆链启动前经用户 go） |

| v0.1.11：PotPlayer 净室边界 = 仅可观测行为面，REA 不用于任何 PotPlayer 二进制（用户 2026-12-27 裁定） | `D:\PotPlayer\License.txt:513` 明文禁止逆向 / 反汇编 / 反编译；纯文本资源已产出 74 项行为规格（经逐项重数为 74，非 78） | — Pending |
| v0.1.11：字幕 API = 薄拼接 + 值对象（只补裸选项表达不了的缺口 + 零逻辑 `SubtitleStyle`） | 延续 D-01 先例：mpv 选项能表达的，不另开 API 参数；用户要求不主动造码 | — Pending |
| v0.1.11：250MB 口径 = 字幕开启硬门（SRT + ASS 双场景，Working Set + Private Bytes 双指标）；超预算只调 mpv 原生选项 | 无字幕基线已到 244.5–248.2 MiB，字幕开启是真实风险面 | — Pending |
| v0.1.11：libmpv bundle 构建配方不改 | 现有配方已含 libass 0.17.5 + uchardet；改动会触发六目标重建 + 供应链门 + 保护面全量复验 | — Pending |
| v0.1.11：pub 分数取诚实上限（mpv_kit_video 150，不加 Android / iOS 空壳声明） | 为分数生成的空壳代码违背「不画蛇添足」 | — Pending |
| v0.1.11：GSD 任务路由 Skill 项目内安装（`.claude/skills/`）、全阶段使用 | 随仓库版本化；首任务创建，后续阶段回写改进 | — Pending |
| v0.1.11：范围以 PotPlayer 字幕清单的 Tier 1（mpv 可直接交付）为对齐目标；在线搜索 / 翻译 / Whisper 排除 | Tier 3 需要外部服务 / ML，不属于渲染引擎 API | — Pending |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-12-27 at v0.1.11 milestone start (pre-research complete; requirements and roadmap pending)*
