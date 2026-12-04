# RESZ-F1 A/B 帧时间阶梯实验设计归档（RESZ-03）

**状态（Status）：** 设计归档（Design Archive for Future `RESZ-F1`）— **本阶段零真机实验、零产品/测试代码改动**（per `27-CONTEXT.md` D-01 / D-02 / D-06）  
**日期（Date）：** 2026-12-02  
**归属阶段（Phase / Req）：** Phase 27 (`27-resz`) · `RESZ-03`（实测与实现均归未来 `RESZ-F1` 专门工程计划）  
**语言约定（Language）：** 中文正文 + 关键技术术语带英文原文（per D-05）  
**上游对齐（Upstream Provenance Alignment）：** 对齐 `27-01`（RESZ-02）验证事实与 `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` §1–§3；所有溯源陈述严守 `best-effort provenance` 与 `identity ≠ provenance` 限定语。

---

## 1. 目标、范围与 D-01/D-02 契约

### 1.1 文档定位：纯设计归档（Zero Execution in Phase 27）

本文档是 Phase 27 按 `RESZ-03` 要求交付给未来 **`RESZ-F1` 专门工程计划** 的「即拿即用」A/B 帧时间阶梯实验设计规范（A/B Frame-Time Ladder Experiment Design）。

- **D-01（实测移出 Phase 27）：** 按 2026-12-02 用户决定，Phase 27 为纯案头调查阶段——只收集技术细节、完成溯源验证并将设计规范与假说沉淀进文档/记忆；**不执行任何真机 A/B 阶梯测量，不修改 `packages/`、`example/`、`native/` 下任何受保护源码或测试台文件**（产品代码 `diff = 0`，机器实验时间 `= 0`）。实测没有取消，而是与后续工程改造一并后移至 `RESZ-F1`。
- **D-02（量化判据在 Phase 27 作废，三档定性判级作为参考线归档）：** 无实测即无通过/失败阈值判级。本文中记录的三档定性参考线（`<2ms` / `2-8ms` / `>8ms`）仅作为 **`RESZ-F1` 非绑定参考线（non-binding reference lines）** 归档，供 `RESZ-F1` 启动时按实机数据采纳或修订，不构成 Phase 27 的任何验收门禁。
- **D-04（架构层结论禁止提前入记忆）：** 在本文档定义的 A/B 阶梯于 `RESZ-F1` 真机跑出层级隔离结果之前，一切关于「卡顿（frame hitch）究竟来自 mpv 核心年代、Flutter 外部纹理环重分配（external texture ring reallocation）、`Player._autoTuneDemuxer` 还是原生 Win32 窗口呈现路径（native-window VO presentation path）」的推断**一律只能以「假说（hypothesis）」存在**，严禁作为架构结论写入持久记忆或驱动代码改造。
- **D-06（本地证据目录永不入库）：** `.planning/research/resz-evidence/` 仅作只读本地输入，严禁以 `git add -f` 或任何方式纳入 git 追踪；本文档也不复制任何反编译伪代码（decompiled pseudocode）或预构建二进制。

### 1.2 核心工程目的与已知溯源基线

`RESZ-F1` 在动任何一行产品代码之前，必须先用本文档的**「一次只变一个变量（change one variable at a time）」阶梯**把分辨率切换卡顿锁定到精确的架构层级，避免两类高恢复成本的陷阱：

1. **防范 PITFALLS RE-2（错层归因 / Wrong-Level Attribution）：** 独立 `mpv.exe` 与 `mpv_kit` 之间至少同时混淆了 5 个变量——呈现路径（Win32 HWND/swapchain VO vs Flutter 外部纹理桥 + ANGLE 合成）、mpv 核心版本、默认选项/自动调参、构建工具链与 Flutter 合成层。直接拿两者对比并得出「核心层/渲染层有差异」属于范畴错误。
2. **防范 PITFALLS RE-5（跨核心版本污染 / Comparison Contamination Across Cores）：** 根据 `27-01` 已完成的 RESZ-02 溯源链，必须以以下**已验证事实**作为 `RESZ-F1` 的设计输入（保留 `best-effort provenance` 与 `identity ≠ provenance` 限定）：
   - 预构建参考二进制 `mpv.exe`（`121,823,744` bytes，SHA-256 `b9eef8b7…99e8`）内嵌唯一版本串 `v0.41.0-1113-gfd9265a90`；
   - 其本地归档 `.7z` 经存活 Sigstore SLSA v1 attestation 验真（`gh attestation verify` exit 0），指向 `zhongfly/mpv-winbuild @ 139f1eed320e`（Daily Build `37927355727`，搭配 `shinchiro/mpv-winbuild-cmake @ b2856ee6deed`），由 **LLVM/Clang 23.1.1 + `lld` + `libc++`** 构建，且对 mpv 源码施加了**零私有补丁**（`run-37927355727.log:11477` `No patch step for 'mpv'`）；
   - 上游时间线已证伪「`mpv_kit` 落后于上游」：`fd9265a905` 比本仓库当前重基的官方 `v0.42.0` **更旧 339 个提交**；上游 Win32 resize 补丁 PR `#18842`（2026-11-19 合并）晚于 `fd9265a905` 与 `v0.42.0` 两个基线；此外 `#15099` 实为 Linux 内存泄漏问题，非分辨率切换问题（规范 resize 讨论为 `#7204` / `#12685`）。

---

## 2. 一次只变一个变量的 A/B 阶梯对照矩阵（核心版本 × 呈现路径 × 调参 × 后端释放）

### 2.1 六腿对照矩阵（Leg A → Leg D）

每相邻两腿之间**严格只改变一个自变量**；其余所有控制变量（测试机、GPU 电源计划、真实编码视频样本、窗口逻辑尺寸、Anime4K=OFF、`hwdec` 策略、轮次节奏）保持完全一致。

| Leg ID | 名称与角色 | mpv 核心版本（Core Vintage） | 呈现路径与后端（Presentation / Backend） | `autoTuneDemuxer` | 相对参照腿的**唯一变化变量** | 隔离目标与源码锚点 |
|---|---|---|---|---|---|---|
| **Leg A** | **新基线（Baseline）** | `mpv_kit` 当前官方 `v0.42.0` 重基 bundle（client API 2.6，7 补丁） | Flutter 外部纹理桥 + Vulkan `gpu-next`（默认，`MPV_KIT_VIDEO_API=vulkan`） | `true`（默认） | —（主对照基准） | 建立重基后 `v0.42.0` + Vulkan 默认路径的完整帧时间与重分配基线 |
| **Leg A'** | **核心嫌疑腿（Core-Suspect Leg，per ROADMAP SC2 & D-01）** | 同 Leg A（`v0.42.0` bundle） | 同 Leg A（Flutter + Vulkan `gpu-next`） | **`false`** | 仅将 `Player(autoTuneDemuxer: false)` 关闭 | 隔离 `packages/mpv_kit/lib/src/player/player.dart:113,186,356-385`：跨分辨率 `videoParams` 到达时 `_autoTuneDemuxer` 在 UI isolate 同步经 FFI 读写 `demuxer-max-bytes` / `demuxer-max-back-bytes` 对切换顿挫与 `settleMs` 的贡献 |
| **Leg A-d3d11** | **后端释放语义对照腿（Backend Release-Semantics Leg）** | 同 Leg A（`v0.42.0` bundle） | Flutter 外部纹理桥 + **`MPV_KIT_VIDEO_API=d3d11`**（`gpu` / D3D11 原生后端） | 同 Leg A（或与 Leg A' 配对均设 `false`，须在报告头显式注明） | 仅切换图形渲染后端（Vulkan → D3D11） | 在同一 Flutter 外部纹理桥内直接对比：Vulkan `packages/mpv_kit_video/src/vulkan_backend.cc:370-423`（`DestroyAll` 逐槽 `vkWaitSemaphores` 1s 上限等待 + 逐槽重造共享 KMT 图像，且 `packages/mpv_kit_video/src/video_renderer.cc:794-841` 持有 `mutex_` 阻塞 `AcquireFront()`）vs D3D11 `packages/mpv_kit_video/windows/d3d11_backend.cpp:279-315`（无 GPU wait，直接靠 COM `Release()` 延迟销毁旧槽位） |
| **Leg B** | **核心年代隔离腿（Core-Vintage Isolation Leg）** | **本地私建 `v0.41.0-1113`（`fd9265a905`）`libmpv`**（仅本地测量，GPL 私有构建绝不入库/不发布） | 同 Leg A（`mpv_kit` 当前胶水 + Flutter + Vulkan `gpu-next`） | 同 Leg A（若 Leg A' 已被证显著，则统一 `false`） | 仅将 `libmpv` 核心从 `v0.42.0` 换为 `fd9265a905` | 隔离核心年代差异（339 commits 窗口）：验证更旧的 `fd9265a905` 核心自身是否带来任何分辨率切换平滑度差异，避免跨核心误判（PITFALLS RE-5） |
| **Leg C** | **呈现路径隔离腿（Presentation-Path Isolation Leg）** | 同 Leg A（用本仓库**同一 `v0.42.0` vendored 源码**编译独立 `mpv` 可执行文件） | **独立原生 Win32 窗口（HWND / swapchain VO，`--vo=gpu-next`）**，无 Flutter 外部纹理桥 | N/A（原生 CLI `mpv` 无 Dart `Player` 层） | 仅剥离 Flutter 外部纹理桥 / ANGLE 合成与 `RenderBackend` 纹理环 | 直接量化「原生 Win32 HWND/swapchain VO vs Flutter 外部纹理环」在同一 `v0.42.0` 核心下的帧时间差（区分架构层瓶颈是否在呈现路径） |
| **Leg D** | **观测对照参考物（Observed Reference Artifact）** | 预构建 `zhongfly/mpv-winbuild` `mpv.exe`（`v0.41.0-1113-gfd9265a90`，Daily Build `37927355727`，LLVM/Clang 23.1.1，零 mpv 补丁） | 独立原生 Win32 窗口（同 Leg C 显式传入一致的 `--vo` / `--hwdec` / `--no-config` 选项集） | N/A | 相对 Leg C 同时包含构建工具链（LLVM/Clang 23.1.1 静态链接）、默认选项与 `fd9265a905` 核心差异 | 复现用户最初观察到的「丝滑」参考体感，并通过 **Leg C ↔ Leg D** 判定预构建产物与自建原生 `mpv` 之间是否存在额外构建选项/工具链差异 |

### 2.2 阶梯执行纪律与硬禁令

1. **禁止跨腿直比（Anti-RE-5）：** 严禁将 **Leg A 与 Leg D** 直接做两两对比后写下「`mpv_kit` 相比 `mpv.exe` 出现回归」或「`mpv.exe` 核心更丝滑」的结论；每一项层级结论必须由相邻单变量腿的差值（`A − A'`、`A − A-d3d11`、`A − B`、`A/A-d3d11 − C`、`C − D`）推导。
2. **Leg D 运行隔离红线（STACK Tier 5）：** 预构建 `mpv.exe` 来自外部第三方归档，在 `RESZ-F1` 阶段仅允许在**隔离 VM / Windows Sandbox 或用户显式授权的独立测试机**上执行测量，严禁在未授权的日常开发宿主机直接运行，且严禁将该二进制或 Leg B 私有 GPL `libmpv` 拷贝进 git 仓库或发布 bundle。
3. **显式死路禁令（PITFALLS RE-1）：** **明文禁止将「可复现重建 `zhongfly/mpv-winbuild` 二进制并做字节级比对（rebuild-and-byte-diff）」列入 `RESZ-F1` 的任何子任务。** LLVM/Clang 23.1.1 + MinGW LTO 静态构建受构建路径、LTO 排序、时间戳影响天然非确定性，本地重建永远不会字节一致，且 `27-01` 已通过 `run-37927355727.log:11477`（`No patch step for 'mpv'`）、Sigstore attestation 与静态 PE/Ghidra 审计确认零私有 mpv 补丁。

---

## 3. REAL-SWITCH 场景拆分与 Anime4K 关闭态不变量

### 3.1 强制分离两类用户场景（严禁混测）

经静态只读审查 `packages/mpv_kit_video/lib/src/mpv_video.dart:19-25,102-138,150-152,212-231`，`MpvVideo` 的默认布局 `BoxFit.contain` 走 `_buildFixedTarget(dpr)` 固定渲染目标路径——渲染表面尺寸始终等于容器逻辑框 × `dpr`，由 mpv 内部通过 `keepaspect` 做信箱（letterbox）适配；因此**单纯切文件不会触发 `controller.setSize`，也不会触发共享纹理环重分配（`allocCount` 增量为 `0`）**。只有当宿主窗口尺寸随视频变化，或使用非 `BoxFit.contain` 路径（`mpv_video.dart:153-209`，走 `videoParams` 流 + `_switchPending` 立即调用 `setSize` 或 `resizeDebounce = 80 ms`）时，才会进入 `VideoRenderer::RenderOnce` 的 `AllocTargets` 纹理环重分配路径（`video_renderer.cc:794-851`）。

据此，`RESZ-F1` 必须将测量严格拆分为两个独立场景，**禁止把两者的数据合并求均值**：

| 场景 ID | 场景名称 | 触发路径与代码锚点 | 预期 `allocCount` 行为 | 主要暴露的架构层级 |
|---|---|---|---|---|
| **Scenario S1** | **固定窗口跨分辨率切片（REAL-SWITCH Fixed-Window）** | `BoxFit.contain` 固定逻辑窗口（如 `960×540` 或 `1280×720`），不同分辨率与纵横比真实编码视频（竖屏 4K `2160×3840` ↔ 横屏 1080p `1920×1080`，以及 1080p ↔ 4K）来回切换（`mpv_video.dart:152,212-231`） | 每次切换增量应为 **`0`**（若非 `0` 说明存在意外尺寸抖动 bug） | mpv 核心切流/解码器重建、`Player._autoTuneDemuxer` 同步 FFI 调参、首帧 settle 延迟（`settleMs`）、最大帧间隔（`maxGapMs`）与黑帧/掉纹理计数（`black`/`missing`） |
| **Scenario S2** | **窗口自适应切换与实时拖拽缩放（Window-Adaptive Switch / Live Resize）** | 包含两个子形态：**S2a 窗口自适应切片**（切换视频时宿主窗口随新视频分辨率调用 `setSize`，或非 `BoxFit.contain` 触发 `_requestSize(..., immediate: true)`，模拟独立 `mpv.exe` 的 `autofit` / `vo_reconfig`）；**S2b 实时拖拽窗口缩放**（连续改变窗口尺寸触发 `MpvVideo.resizeDebounce` 80 ms → `setSize` → `RenderOnce` `AllocTargets`） | 每次尺寸变化增量 **`≥ 1`**（实时拖拽期间连续累加） | 共享纹理环重分配耗时（`allocCount`/`allocLastUs`/`allocMaxUs`/`allocTotalUs`）、Vulkan `DestroyAll` 逐槽 `vkWaitSemaphores`、`VideoRenderer::mutex_` 持锁阻塞 Flutter `AcquireFront()`、以及 Flutter `ResizeMeter` 栅格化长帧与掉帧率 |

### 3.2 Anime4K 关闭态硬不变量（per ROADMAP SC2 & D-01）

Phase 26（A4K）已将 Anime4K 着色器链集成进 `mpv_kit_video`。着色器冷/热编译可引入 `200–800 ms` 卡顿，每帧 CNN pass（尤其是 Mode C）也会显著挤占 16.67 ms 帧预算（PITFALLS Performance Traps）。因此 **`RESZ-F1` 全部测量腿必须遵守以下硬不变量**：

1. **开跑前断言（Pre-Run Read-Back Assertion）：** 在每一条 Leg（A / A' / A-d3d11 / B / C / D）启动正式计时前，必须对运行实例做属性 read-back，确认：
   - mpv 属性 `glsl-shaders` 为空列表（`[]` / 空字符串）；
   - Dart 侧 `Anime4kAutoTier` 未启用且未挂接自动模式切换器；
   - 原生 CLI 腿（Leg C / Leg D）显式传入 `--no-config --glsl-shaders=""`，防止宿主 `~/.config/mpv/mpv.conf` 残留用户私配着色器。
2. **违规即作废：** 若任意一轮采集日志中 `glsl-shaders` 非空，该轮数据必须标注 `INVALID (Anime4K contamination)` 并重开新 attempt，严禁混入汇总表。

### 3.3 统一媒体样本与环境控制不变量

为避免环境噪声淹没毫秒级帧时间差，所有 Leg 必须固定以下外部条件并在结果头完整登记：

- **统一真实编码媒体样本：** 使用同一组本地真实编码文件（至少一对竖屏 ↔ 横屏样本如 `2160×3840@60fps` 与 `1920×1080@25/60fps`，及一对同纵横比跨分辨率样本如 `1080p` ↔ `4K`）；严禁以 `lavfi` 合成源替代真实文件（`lavfi` 绕过真实 demuxer 与硬件解码器重建）。
- **硬解状态显式记账：** 保持默认零拷贝硬解（与真实用户场景一致），但**每条腿每次切换后必须 read-back 并记录 `hwdec-current`**（例如 `d3d11va` / `vulkan` / `no`），严禁将软解回退腿与硬解腿混比。
- **音频与选项对齐：** `real_file_switch_test.dart` 默认 `ao=null`、`keep-open=yes`、`idle=yes`、`terminal=no`（lines 350–353）；Leg C / Leg D 启动命令必须对齐 `ao=null`、`keep-open=yes`、`hwdec`、`vo` 与 `gpu-api`，避免音频设备重初始化耗时成为混淆变量。
- **电源、显示器与遮挡控制（吸取 Phase 24 W5 与 Phase 12 Modern Standby 教训）：** 测试机插电并锁定「高性能 / 最佳性能」电源计划，禁用显示器息屏、锁屏与 Modern Standby，被测窗口全程置顶无遮挡；任何触发显示器休眠或窗口最小化的尝试须标记为环境污染失效。

---

## 4. 面向 RESZ-F1 的既有测试台复用与精确增量清单（本阶段零修改）

本仓库已具备两套互补的 Windows 实测载体：`example/integration_test/real_file_switch_test.dart`（跨文件切换自动化探针）与 `example/lib/resize_lab.dart`（窗口拖拽 `ResizeMeter` 帧时间统计器），以及原生插件诊断通道 `mpv_kit_video_plugin.cpp` `stats`。**Phase 27 严格零改动**；以下逐行锁定 `RESZ-F1` 启用前必须实施的精确最小增量。

### 4.1 `example/integration_test/real_file_switch_test.dart` 既有契约与 4 项增量

**既有契约（只读核验）：**
- **环境变量入口（lines 14–17, 289–294, 312–319）：**
  - `MPV_KIT_SWITCH_PORTRAIT`：竖屏视频绝对路径；
  - `MPV_KIT_SWITCH_LANDSCAPE`：横屏视频绝对路径；
  - `MPV_KIT_SWITCH_ROUNDS`：切换轮数（可选，当前默认 `2`，每轮执行 `landscape -> portrait` 2 次切换；`RESZ-F1` 设为 `20`）。
- **既有 `REAL-SWITCH` JSON schema（lines 148–207, 298–306, 418–429）：**
  - 顶层字段：`backend`（`controller.backend.name`）、`reason`（`controller.reason`）、`warmup`（首帧冷启动对象，不计入正式统计断言）、`switches`（各次切换的 `_SwitchResult` 数组）、`stats`（测试结束时一次性拉取的插件生命周期计数器快照）；
  - 单次切换 `_SwitchResult` 字段：`file`、`settled`、`settleMs`、`frames`、`missing`、`black`、`maxGapMs`、`sizes`、`params`、`resizes`、`allocCount`、`allocUs`；
  - 注：`_sampleFrame`（lines 98–145）通过 `RenderRepaintBoundary.toImage()` + `toByteData(rawRgba)` 采样纹理区非黑像素占比，其读取本身会叠加入 `maxGapMs`（源码 line 26 已有注释说明），因此 `maxGapMs` 反映的是**含探针开销的帧采样最大间隙**，需与 `allocUs` 及 `ResizeMeter` 的 `rasterMaxUs` 交叉解读。
- **原生 `stats` 通道现状（`packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:235-255`）：**
  - 已暴露 `describes`、`nullDescribes`、`pixels`、`nullPixels`、`sync`、`shownW`、`shownH`、`shownChangeNs`、`nowNs`、`allocCount`、`allocLastUs`、`allocMaxUs`、`allocTotalUs`；
  - 当前 `real_file_switch_test.dart:298-306` 的 `_allocStats` 仅读取了 `allocCount` 与 `allocTotalUs` 两项。

**`RESZ-F1` 动手前必须补齐的 4 项最小增量（Phase 27 零改动）：**

| 增量编号 | 目标位置 | 改动规格 | 解决的缺陷 / 对应依据 |
|---|---|---|---|
| **Delta-1** | `example/integration_test/real_file_switch_test.dart:422-429` | 在 `REAL-SWITCH` 顶层 `summary` JSON 中追加 **`mpvVersion`**（读取 `player.mpv.tryGetProperty('mpv-version')`）、**`hwdecCurrent`**（`hwdec-current`）、**`autoTuneDemuxer`**（布尔配置值）与 **`glslShaders`**（`glsl-shaders` read-back 结果，断言为空） | 强制每条实测记录自携带 `mpv-version` 戳与 Anime4K=OFF 证据，根除跨核心版本污染（PITFALLS RE-5）与 A4K 串扰 |
| **Delta-2** | `example/integration_test/real_file_switch_test.dart:348-355` | 读取环境变量 `MPV_KIT_AUTO_TUNE_DEMUXER`（默认 `1`/`true`；设为 `0` 时传 `autoTuneDemuxer: false` 给 `Player(...)` 构造函数） | 支撑 **Leg A'**（核心嫌疑腿，ROADMAP SC2 & D-01），无需硬编码或分支代码 |
| **Delta-3** | `example/integration_test/real_file_switch_test.dart:148-207, 271-306` | 扩展 `_allocStats` 与 `_SwitchResult`，从原生 `stats` 通道透传已存在但未采集的 **`allocLastUs`**、**`allocMaxUs`**（单次重分配峰值耗时）以及切换前后的 **`shownChangeNs`** / **`nowNs`**（将原生纹理上屏时间点与 Dart 侧 `settleMs` 对齐到同一单调时钟） | 区分「多次小分配累计」与「单次长尖峰分配」，精确定位 `VideoRenderer::RenderOnce` `mutex_` 阻塞窗口 |
| **Delta-4** | `example/integration_test/real_file_switch_test.dart:335-339, 398-413` | 新增环境变量 `MPV_KIT_SWITCH_MODE=fixed|adaptive`（默认 `fixed` 保持现有 `BoxFit.contain` 固定 `960×540` 盒不变）；当设为 `adaptive` 时，在每次跨分辨率切换时同步更新容器尺寸（或改用非 `BoxFit.contain` / 显式触发与目标纵横比匹配的 `SizedBox` 尺寸变化），驱动真实 `setSize` → `AllocTargets` 路径 | 填补当前脚本只测 Scenario S1（`allocCount` 恒为 0）的缺口，让同一测试台可稳定复现并计量 **Scenario S2a** |

### 4.2 `example/lib/resize_lab.dart` 既有 `ResizeMeter` 契约与前置隐患标红

**既有契约（只读核验）：**
- **环境变量开关（lines 5–13, 25–30）：**
  - `MPV_EXAMPLE_FRAMELESS=1`：通过 `nativeapi` 隐藏原生标题栏并绘制 32px 自定义标题栏（隐含开启 `MPV_EXAMPLE_METRICS=1`）；
  - `MPV_EXAMPLE_VIDEO=0`：不挂载 `MpvVideo`（纯宿主窗口基线，用于剥离 Flutter 窗口框架自身拖拽开销）；
  - `MPV_EXAMPLE_METRICS=1`：启用 `ResizeMeter` 在每次拖拽结束（`1000 ms` settle 窗口）后打印一行 `RESIZE_METRICS` JSON；
  - `MPV_EXAMPLE_THREADS=separate` / `MPV_EXAMPLE_RENDERER=skia`：runner 侧线程模型与渲染器切换对照。
- **既有 `RESIZE_METRICS` JSON schema（lines 133–196）：**
  - 采集机制：`WidgetsBindingObserver.didChangeMetrics` 检测拖拽起止 + `SchedulerBinding.instance.addTimingsCallback` 收集 `FrameTiming`；
  - 输出字段：`session`、`samples`、`buildP50Us`、`buildP95Us`、`rasterP50Us`、`rasterP95Us`、`rasterMaxUs`、`totalP50Us`、`totalP95Us`、`jank30Ratio`（`totalSpan > 33333 us` 占比）、`jank60Ratio`（`totalSpan > 16667 us` 占比）。
  - 适用场景：作为 **Scenario S2b（实时拖拽缩放）** 与 **手动体感 Sanity Check** 的 Flutter 侧栅格化帧时间探针，与原生 `stats` 的 `allocMaxUs` 形成「引擎栅格化耗时 vs 原生渲染线程分配耗时」双侧印证。

> **前置阻塞隐患标红（`RESZ-F1` 启用前必查，Phase 27 零改动）：**  
> 经 `27-PATTERNS.md` §2 与源码逐行核验，当前 git 追踪的 **`example/lib/resize_lab.dart:20`** 写为：  
> `import 'package:material_ui/material_ui.dart';`  
> 而未追踪的 v0.1.2 历史原版 `.planning/v0.1.2/resize_lab.dart.bak:20` 为：  
> `import 'package:flutter/material.dart';`（两文件其余 195/196 行完全一致）。  
> **`RESZ-F1` 在编译或运行 `resize_lab.dart` 之前，必须先核查 `example/pubspec.yaml` 依赖并修复 `example/lib/resize_lab.dart:20` 的导入语句**，否则拖拽实验台将直接编译失败。Phase 27 严格遵守 D-01 / LCYC-01，本阶段不改动该文件。

---

## 5. 混合测量节奏（自动 20 轮统计 + 手动体感 Sanity Check，per D-01）

为兼顾统计显著性与真实视觉感知，`RESZ-F1` 采用**「自动 20 轮统计 + 手动体感 Sanity Check」混合节奏（hybrid cadence）**，禁止只凭单次快测或纯主观印象下结论。

### 5.1 自动统计段（Automated 20-Round Statistical Run）

1. **轮次与热身配置：**
   - 设置 `MPV_KIT_SWITCH_ROUNDS=20`（覆盖 `example/integration_test/real_file_switch_test.dart:17,289-294` 的默认值 `2`），每轮包含 `landscape -> portrait`（或 `1080p -> 4K`）双向共 2 次切换，总计 **40 次正式切换样本**；
   - 固定第 0 轮冷启动加载（`warmup`，`real_file_switch_test.dart:384-393`）单独记录、**绝不计入** 20 轮正式统计分位数与断言。
2. **核心聚合指标：**
   - **Scenario S1 & S2a（`REAL-SWITCH`）：** 从 40 次切换样本汇总 `settleMs`（`p50` / `p95` / `max`）、`maxGapMs`（`p50` / `p95` / `max`）、`black` 总帧数、`missing` 总帧数、`allocCount` 增量总和、`allocMaxUs` 峰值与 `allocTotalUs` 累计；同时校验 `sizes` 序列是否出现「从小到大阶梯式增长」的中间尺寸帧；
   - **Scenario S2b（`RESIZE_METRICS`）：** 在 `MPV_EXAMPLE_METRICS=1` 下同步采集 `ResizeMeter` 输出的 `buildP50Us`、`buildP95Us`、`rasterP50Us`、`rasterP95Us`、`rasterMaxUs`、`totalP50Us`、`totalP95Us`、`jank60Ratio`（`>16667 us`）与 `jank30Ratio`（`>33333 us`）。

### 5.2 手动体感 Sanity Check（Manual Perceptual Verification）

自动探针（如 `RepaintBoundary.toImage()` 逐帧回读）存在采样周期盲区，可能漏掉单帧黑闪、窗口边框滞后（window-edge lag）、letterbox 瞬时错位或微小撕裂。因此每条关键对照腿（至少覆盖 Leg A / A' / A-d3d11 / C / D）在自动 20 轮之外，必须补做：

- **3–5 次真实窗口边缘连续拖拽**（搭配 `MPV_EXAMPLE_METRICS=1` 记录每次拖拽的 `RESIZE_METRICS`）；
- **3–5 次手动连续跨分辨率切集**（模拟真实用户快切播放列表条目）；
- 逐次记录主观体感分级与对应 `maxGapMs` / `rasterMaxUs` / `allocMaxUs` 读数的对照映射，校验「机器数字」与「人眼体感」是否同向。

### 5.3 数据记录与污染处置纪律（沿用 Phase 12 / Phase 24 规范）

- **全量留痕，禁止 re-run to green：** 每一次测量尝试（`attempt 1`, `attempt 2`, ...）必须完整落盘原始输出，绝不允许因某次数字偏高而静默重跑并丢弃前次记录；
- **环境污染显式作废：** 若中途发生显示器息屏、窗口被系统弹窗遮挡、Modern Standby（Windows Event Log Kernel-Power 506/507）、或后台更新抢占 GPU/CPU，必须将该 attempt 标为 `INVALID` 并写明具体污染事件，再顺序增开 `--attempt N` 重新采集。

---

## 6. 三档定性判级参考线（D-02 归档）与层级归因判定表

### 6.1 D-02 非绑定三档参考线（Non-Binding Reference Lines for `RESZ-F1`）

> **D-02 契约声明：** Phase 27 不执行真机实测，因此量化判据在 Phase 27 **正式作废**（无 pass/fail 阈值门禁）。以下三档定性判级作为 **`RESZ-F1` 非绑定参考线** 归档，供 `RESZ-F1` 启动时结合实机基线数据决定**采纳或修订**。

| 参考档位 | 帧时间 / 重分配尖峰参考区间 | 定性描述 | 工程物理含义（对照 60 Hz = `16.67 ms` / 120 Hz = `8.33 ms`） |
|---|---|---|---|
| **Tier 1** | **`<2ms`** | **接近丝滑**（Near-seamless） | 仅占 60 Hz 单帧预算的 ~12%、120 Hz 单帧预算的 ~24%；与正常解码/合成抖动持平，人眼几乎不可感知 |
| **Tier 2** | **`2-8ms`** | **可感知**（Perceptible） | 逼近或覆盖 120 Hz 整帧预算，处于 60 Hz 半帧以内；快速切集或拖拽缩放瞬间可能出现轻微顿挫 |
| **Tier 3** | **`>8ms`** | **明显卡顿**（Noticeable hitch / jank） | 跨过 60 Hz 半帧阈值，极易在叠加合成与解码开销后突破 `16.67 ms` 引发掉帧、画面停顿或窗口滞后 |

*指标口径建议（留待 `RESZ-F1` 计划期锁定）：* 对原生纹理环分配成本建议直接以 `allocMaxUs`（换算 ms）对照上表；对端到端跨腿增量建议以相同测试台下 `ΔrasterP95Us` / `ΔrasterMaxUs` 或剔除探针固定开销后的 `ΔmaxGapMs` 评估。

### 6.2 层级归因决策表（Layer-Isolation Decision Table）

`RESZ-F1` 实测完成后，**仅允许依据下表的单变量相邻腿差值做架构层归因**（防止 PITFALLS RE-2 错层改造）：

| 相邻腿显著跳变 | 被隔离锁定的架构层 | 代码/机制落点 | `RESZ-F1` 对应工程改造方向（候选） |
|---|---|---|---|
| **`Leg A → Leg A'` 显著下降** | Dart 控制层自动调参（Demuxer Auto-Tune） | `packages/mpv_kit/lib/src/player/player.dart:113,186,356-385`（跨分辨率 `videoParams` 回调中同步 FFI 读写 `demuxer-max-bytes` / `demuxer-max-back-bytes`） | 将 `_autoTuneDemuxer` 异步化/延后至切流稳定后触发，或仅在跨高分辨率档位跃迁时按需写入 |
| **`Leg A → Leg A-d3d11` 显著下降**（尤其 S2 的 `allocMaxUs` 与 `rasterMaxUs`） | Vulkan 纹理环同步释放语义与持锁粒度 | `packages/mpv_kit_video/src/vulkan_backend.cc:370-423`（`DestroyAll` 逐槽 `vkWaitSemaphores` 等待 + 逐槽创建 KMT 共享图像）+ `packages/mpv_kit_video/src/video_renderer.cc:794-841`（持 `mutex_` 调用 `AllocTargets` 阻塞 `AcquireFront()`） | 锁外预分配新环再持锁原子交换、异步延迟释放退休环（deferred retirement）、双环预分配（dual-ring preallocation）或缩小锁临界区（注意受保护生命周期契约与 golden 审查门） |
| **`Leg A → Leg B` 显著下降** | mpv 核心年代回归（`v0.41.0-1113` → `v0.42.0`） | 上游 `fd9265a905..v0.42.0` 339 commits 窗口内变更 | 在 339 commits 区间做最小二分定位，评估针对性配置规避或审慎 backport（严守 PATCH-DRIFT 门禁） |
| **`Leg A / A-d3d11 → Leg C` 显著下降**（而 A/A'/A-d3d11/B 彼此接近） | Flutter 外部纹理桥 / ANGLE 合成与原生窗口 VO 架构差 | Flutter `ExternalTextureD3d` + ANGLE D3D11 绑定 + `MpvVideo` 布局协商 vs 原生 Win32 HWND/swapchain `vo_gpu_next` 直出 | 评估纹理尺寸平滑策略（如固定画布/按档分桶缓存避免频繁重分配）或重审原生窗口合成路线（参考 ADR 0003 / COMP 历史） |
| **`Leg C → Leg D` 显著下降** | 独立播放器构建选项 / 工具链 / 默认配置差 | `zhongfly/mpv-winbuild`（LLVM/Clang 23.1.1 静态构建、默认选项、`libplacebo` 配置）vs 本仓库自建 `v0.42.0` 原生 `mpv` | 逐项核对 `--vo` / `--hwdec` / `libplacebo` 缓存与编译标志差异；**禁止走 PITFALLS RE-1 可复现重建字节比对死路** |

> **D-04 硬约束重申：** 在上表尚未填入 `RESZ-F1` 真实测量数字之前，表中全部 5 行归因均属于**未经证实的「假说（hypotheses）」**。任何文档或持久记忆文件在 Phase 27 阶段严禁将其中任意一行写成既定结论。

---

## 7. 折入待办专项诊断腿：`resize-front` 与二控制器首帧卡顿病例（纯归档分析）

按 `27-CONTEXT.md` Folded Todos，本节将既有待办 `.planning/todos/pending/2026-10-27-diagnose-second-controller-first-frame-stall-in-resize-front.md` 折入为 `RESZ-F1` 的专项诊断腿（**Leg R-front**），**Phase 27 严格纯归档分析、零执行**。

### 7.1 涉及代码路径（纹理环 `keep_front` 重分配病例载体）

- **诊断入口：** `MPV_KIT_SMOKE_DIAG=resize-front`（`example/integration_test/impeller_smoke_modes.dart:16-20,586-671`）；
- **复现形态：** 在一个已经向合成器发布过前帧（`1280×720`）且纹理仍挂载于 Flutter Widget 树的 `MpvVideoController` 上调用 `controller.setSize(640, 360)`，迫使原生渲染线程走 `VideoRenderer::RenderOnce` 的 `keep_front` 保留旧前帧重分配路径（`video_renderer.cc:761-805` → `render_backend.h:66,83-89` `kKeepRetiredFront` → `VulkanContext::AllocateRing` `vulkan_backend.cc:391-423`）；随后卸载纹理、销毁控制器，并在**同一进程内**开启下一轮新控制器循环。

### 7.2 既有真机复现症状归档（Phase 12 RTX 4060 实测记录，未修复）

在 Phase 12 修复前（`12-04`）、修复后（`12-08`）与代码迁移后（`12-12`），RTX 4060 上无论 **Impeller 开启或关闭**，均稳定复现以下两项强关联症状：

1. **`resize-front` Round 2 30 秒超时：**
   - Round 1 完整通过至 `dispose-done`；
   - Round 2 在同进程新建第二个控制器上执行完 `set-size-1280-done` 后等待 30 s 超时，在 `example/integration_test/impeller_smoke_modes.dart:635` 抛出 `StateError: resize-front: no 1280x720 resize in round 2`；
   - 历史时间戳记录：`12-12 Impeller ON`（`t=2118 -> 32126 ms`）、`12-12 OFF`（`t=2384 -> 32473 ms`）、`12-08 ON`（`t=2244 -> 32290 ms`）、`12-08 OFF`（`t=2016 -> 32107 ms`）；
   - **关键线索：** 超时时刻跟踪标记显示 `resizeEvents=3`，证明新的原生 `resize` 事件已经到达 Dart 侧；因此 `impeller_smoke_modes.dart:629-632` 复合条件 `fps is num && fps > 0 && _resizeEvents > firstBaseline` 中未满足的一半极可能是 `estimated-vf-fps > 0`；进程存活不崩溃，测试结果判为 `inconclusive`（1/5 rounds）。
2. **`d05` part-2 像素探针关联病例：**
   - 同进程第二个控制器上的每次有效 `d05` 运行均读出 `nonBlackRatio=0.0`、`1266x683`、`probeTiming=before-first-frame`、`fpsAtProbe=null`、`timePosDelta=0.0`，`longestMountMs ≈ 32.1 s`（`12-12`: `32153` ON / `32128` OFF；`12-08`: `32154` / `32193`）；即便 100/100 soak 轮次全部完成，仍被归类为 `failed (pixel probe only)`。

### 7.3 `RESZ-F1` 专项诊断规程（Leg R-front，本阶段零执行）

`RESZ-F1` 在改造纹理环生命周期前，必须先跑通以下纯诊断步骤（遵守「记录全部 attempt、不重跑洗绿」纪律）：

1. **拆分复合就绪探针：** 在诊断分支中把 `impeller_smoke_modes.dart:629-632` 的等待拆分为独立观测项——每次轮询同时打印 `estimated-vf-fps`、原生 `stats` 通道的 `describes` / `nullDescribes` / `shownW×shownH` / `shownChangeNs`、以及 `resizeEvents` 计数；
2. **原生渲染线程打点：** 在 Round 2 `set-size-1280-done` 后核查第二个控制器的渲染线程是否真正进入 `RenderOnce`、通过 publish gate、触发 `FrameReady` 并完成首帧 swap，以及是否与 Round 1 的退休槽位（`retired_front_` / `FreeRetired`）释放存在残留交互；
3. **交叉验证 `d05` part-2：** 确认 `d05` part-2 的 `before-first-frame` / `fpsAtProbe=null` 是否命中完全相同的第二控制器条件；
4. **二选一裁决输出：** 根据证据明确判定属于 **(a) 测试台就绪探针缺陷**（`estimated-vf-fps` 不应用于同进程复用 `Player` 后的第二控制器首帧判定）还是 **(b) 产品侧二控制器首帧呈现阻塞缺陷**，作为 `RESZ-F1` 纹理环生命周期改动的前置风险清除项。

---

## 8. RESZ-F1 实测报告记录模板

未来执行 `RESZ-F1` 时，直接复制本节模板创建 `docs/perf/YYYY-MM-DD-resz-f1-ladder.md`（风格对齐 `docs/perf/2026-11-03-switch-resize.md`）。

```markdown
# RESZ-F1 — A/B Frame-Time Ladder & Layer-Isolation Measurements

**Date:** YYYY-MM-DD · **Machine:** Windows 11 x64, <GPU + Driver>, <CPU> ·
**Power Plan:** High Performance (AC, display sleep / Modern Standby disabled) ·
**Flutter:** <version> · **mpv_kit SHA:** `<commit>` ·
**Samples:** Portrait `<file, WxH@fps, codec>` / Landscape `<file, WxH@fps, codec>` / 4K `<file, WxH@fps, codec>` ·
**Cadence:** `MPV_KIT_SWITCH_ROUNDS=20` (40 formal switches + 1 excluded warmup) + 3–5 manual sanity checks per leg ·
**Anime4K Invariant:** VERIFIED OFF (`glsl-shaders == []`, `Anime4kAutoTier == disabled` on every leg).

## 1. Scenario S1 — Fixed-Window Cross-Resolution Switch (`BoxFit.contain`, `REAL-SWITCH`)

| Leg | `mpv-version` | `hwdec-current` | `autoTuneDemuxer` | `settleMs` (p50 / p95 / max) | `maxGapMs` (p50 / p95 / max) | `black` / `missing` | `allocCount` Δ | `allocMaxUs` | Manual Sanity | D-02 Reference Band (`<2ms` / `2-8ms` / `>8ms`) |
|---|---|---|---|---|---|---|---|---|---|---|
| Leg A (v0.42.0 + Vulkan) | | | `true` | | | | | | | |
| Leg A' (`autoTuneDemuxer: false`) | | | `false` | | | | | | | |
| Leg A-d3d11 (`MPV_KIT_VIDEO_API=d3d11`) | | | | | | | | | | |
| Leg B (local `v0.41.0-1113` libmpv) | | | | | | | | | | |
| Leg C (local `v0.42.0` standalone `mpv`) | | | N/A | | | | N/A | N/A | | |
| Leg D (prebuilt `mpv.exe`, isolated VM) | | | N/A | | | | N/A | N/A | | |

## 2. Scenario S2 — Window-Adaptive Switch (S2a) & Live Resize Drag (S2b, `RESIZE_METRICS`)

| Leg | `mpv-version` | `allocCount` Δ | `allocLastUs` / `allocMaxUs` / `allocTotalUs` | `rasterP50Us` / `rasterP95Us` / `rasterMaxUs` | `totalP50Us` / `totalP95Us` | `jank60Ratio` / `jank30Ratio` | Manual Drag Sanity | D-02 Reference Band |
|---|---|---|---|---|---|---|---|---|
| Leg A (v0.42.0 + Vulkan) | | | | | | | | |
| Leg A' (`autoTuneDemuxer: false`) | | | | | | | | |
| Leg A-d3d11 (`MPV_KIT_VIDEO_API=d3d11`) | | | | | | | | |
| Leg B (local `v0.41.0-1113` libmpv) | | | | | | | | |
| Leg C (local `v0.42.0` standalone `mpv`) | | N/A | N/A | N/A | N/A | N/A | | |
| Leg D (prebuilt `mpv.exe`, isolated VM) | | N/A | N/A | N/A | N/A | N/A | | |

## 3. Leg R-front — `resize-front` Second-Controller Diagnostic

| Impeller | Attempt | Round 1 (`dispose-done`) | Round 2 `resizeEvents` | Round 2 `estimated-vf-fps` | Native `describes` / `shownW×shownH` | Classification (Harness Probe vs Product Stall) |
|---|---|---|---|---|---|---|
| ON | 1 | | | | | |
| OFF | 1 | | | | | |

## 4. Raw JSON & Attempt Ledger (All Attempts Recorded — Zero Re-Run-To-Green)

| Attempt | Leg / Scenario | Raw Log Path (local / archived) | Status (`VALID` / `INVALID`) | Notes / Contamination Reason |
|---|---|---|---|---|
| 1 | | | | |

## 5. Layer-Isolation Verdict & RESZ-F1 Entry Sign-Off

- **Primary isolated layer (from single-variable deltas):** `<filled only after measurements>`
- **D-02 reference bands disposition:** `<adopted as-is (<2ms / 2-8ms / >8ms) | revised to ... with rationale>`
- **Gate Sign-Off:**
  - [ ] All required legs completed 20-round auto + manual sanity check with `mpv-version` stamped and Anime4K=OFF verified
  - [ ] Layer-isolation decision table populated without cross-core direct comparison (RE-5) or rebuild-byte-diff (RE-1)
  - [ ] `resize_lab.dart:20` import check & `real_file_switch_test.dart` Delta-1..4 verified prior to run
  - [ ] Approved to proceed with RESZ-F1 architecture engineering AND unlock updating persistent memory from `假说` to measured conclusion (lifting D-04 hold)
```

