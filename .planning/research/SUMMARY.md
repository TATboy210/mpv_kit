# mpv_kit v0.1.10 研究综合（Research Summary）
本文件取代 v0.1.8 时期的旧版 SUMMARY.md（日期 2026-11-29）：旧版对应已交付的 v0.1.8 milestone，其阶段建议与结论不再作为 v0.1.10 路线图的输入。

**Project:** mpv_kit —— libmpv 的 Dart/Flutter 绑定工程（`mpv_kit` 纯 Dart FFI + 高层 `Player`、`mpv_kit_video` 零拷贝纹理渲染插件、`mpv_kit_libs` libmpv 分发）
**Domain:** 已发布的 Flutter 桌面 libmpv 插件的维护型 milestone（稳定性加固 + 一项新能力 + 工程清理 + 自动发布）
**Researched:** 2026-12-04（STACK / FEATURES / ARCHITECTURE / PITFALLS 四路并行，加 PROJECT.md 的 v0.1.10 目标与约束）
**Confidence:** MEDIUM（源码级结论强；但本轮无真实 libmpv 实测、无社区 sweep，PERF 与 REL 基本未被研究）

**证据标注（沿用各研究文件的原标注）：** **VERIFIED** = 本轮直接读到一手来源（vendored mpv v0.42.0、仓库代码 HEAD `897706d`、本机 Flutter SDK 源码、pub.dev API JSON、mpv 官方手册），只表示「读到了」，不表示「在真实 bundle 上跑过」。**CLAIMED** = 第三方转述或仓库文档转述。**UNVERIFIED** = 未确认，须阶段内实测。

**用户裁定（2026-12-04，优先于本文件中任何相反表述）：** ① C-#6 **保留通道句柄地址 + lease 守卫**，不改为不透明 id 注册表——正文中「不透明 id」「per-isolate epoch」「原生只接受 id」等表述（Executive Summary、Architecture 的组件表与 Key patterns、Critical Pitfalls 第 4 条、Phase 3 的 Delivers）都是研究建议，已被取代；以 REQUIREMENTS.md 的 LIFE-07..10 与 ROADMAP.md 的 Phase 33 为准。② 热重启孤儿 core 先复现定性，确认是缺陷才做最小外科修复。③ 缩略图附加项（悬停预览 / HDR→SDR / HiDPI / 可观测统计）留到 v0.1.10.x。阶段号对应：本文件的 Phase 1–6 即路线图的 Phase 31–36。

## Executive Summary

mpv_kit v0.1.10 是在一个已发布、受「保护面」约束的 Flutter 桌面 libmpv 插件上做的收口型 milestone，不是新领域。六个工作区是 FLKE（playlist 测试竞态）、LIFE C-#5（`Mpv.dispose()` 异步拆除）、LIFE C-#6（method channel 陈旧指针守卫）、THMB（播放列表缩略图）、PERF（死代码与实测效率清理）与 REL（自动发布）。研究最一致的核心结论是 **v0.1.10 不需要新增任何 Dart、native 或 pub 依赖**（STACK，VERIFIED）：缩略图用自带的 libmpv 0.42.0（client API 2.6）另起 headless `Mpv`（`vo=null` / `ao=null`）解码并 `screenshot-raw`，缩放在 mpv 内完成，像素经 `ui.ImageDescriptor.raw` 变成 `ui.Image` 并交给 Flutter `ImageCache`；pub 上的候选包因缺桌面平台、依赖系统 FFmpeg / Media Foundation、SDK 下限高于本仓库或已下架被逐个排除。ARCHITECTURE 另给出三条有源码级证据（VERIFIED）支撑的做法：缩略图必须用独立 headless core，而不是播放 core 的子客户端；拆除只把 `mpv_terminate_destroy` 这一步移出平台线程，`RenderBackend` 与 render context 的先后不动；通道边界只传不透明 id，并用 lease 让句柄在被解引用那一刻可证明有效。

风险集中在三处。第一，FLKE 的根因已在源码层面查清（VERIFIED，尚待动态复现）：同步的 `mpv_get_property` 是 `mp_dispatch_lock` 请求，mpv 每一轮先服务锁请求、再取命令队列（`misc/dispatch.c:282-318`），官方契约也写明异步调用可与其他调用任意重排（`include/mpv/client.h:127-129`）；测试注释里的「dispatch queue is FIFO」对锁请求不成立，`removeById` 的同步读因此可能读到突发写入之前的列表并删错条目。这是所有平台都存在的真竞态，只是在最慢的 macOS CI 腿上最容易暴露，修法是显式顺序屏障或对两种次序都成立的断言，禁止 sleep / retry 掩盖。第二，C-#5 的变体（libmpv 握手、`Isolate.run` 一次性 helper、有界等待）三位 researcher 倾向不同，必须先在真实 libmpv 上实测各段耗时再裁定；C-#6 的里程碑目标写的是「不再传裸句柄」，但插件不链接 libmpv，裸地址实际上无法彻底移除，目标措辞需要修订。第三，THMB 有几个前提尚未实测，尤其 `vf=scale` 在 `vo=null` 下是否作用于截图帧（UNVERIFIED），它决定缩略图管线是否需要 isolate。据此建议的顺序是 FLKE → C-#5 → C-#6 → THMB → PERF → REL：先修缺陷，再上新能力，最后做工程化与发布。

**覆盖缺口（必须向下传递）：** 本轮四位 researcher 全部报告 community-issue sweep（mpv / Flutter / Dart issue tracker）无法执行——网络被阻断（`gh`、`curl`、`WebFetch` 到 GitHub 均被拒）且 provider 用量触顶。因此凡源自社区来源的陈述一律为 CLAIMED，必须在阶段级重新执行该 sweep。它直接影响三件事：FLKE 的里程碑目标明确要求「对照 mpv 上游社区反馈」；依赖策略要求外部代码「先查社区反馈」；C-#5 / C-#6 的事故画像目前只有源码分析、没有社区佐证。

## Key Findings

### Recommended Stack

v0.1.10 的依赖面与 v0.1.9 完全相同，`pubspec.yaml` 预期只改版本号（STACK）。要定的不是「加什么包」，而是四个内部选型；STACK 已给出倾向，其中 (c) 的前提尚未实测。

**Core technologies:**
- 自带 libmpv（mpv 0.42.0，client API 2.6）: 后台解码指定时间点并输出像素 — 进程内已有、许可链路不变；`screenshot-raw [<flags> [<format>]]` 支持 `bgr0` / `bgra` / `rgba` / `rgba64` 四种格式（VERIFIED：`native/mpv/player/command.c:7884-7897`、`DOCS/man/input.rst:1541-1573`）。
- 第二个 headless `Mpv`（`vo=null` / `ao=null`）: 缩略图 worker 的宿主 — 纯 Dart + 同步 FFI，事件经 `NativeCallable<MpvWakeupFn>.listener` 回到创建它的 isolate；同进程双实例已有测试先例（`packages/mpv_kit/test/mpv_test.dart:117-128`）。
- `dart:ui` 图像 API: 原始像素 → `ui.Image` — `ImmutableBuffer.fromUint8List` → `ImageDescriptor.raw(rowBytes: MpvScreenshot.stride, pixelFormat: rgba8888)` → `instantiateCodec()`；Flutter 3.38.0 框架自身已在用同一套 API（VERIFIED：本机 Flutter SDK 源码 3.38.0 标签下的 `packages/flutter/lib/src/painting/image_provider` dart 文件，经 `git show` 读取）。
- Flutter `ImageCache` + 自定义 `ImageProvider`: 解码后 `ui.Image` 的 LRU、在途去重、内存压力清理 — 框架自带（VERIFIED：`packages/flutter/lib/src/painting/image_cache.dart:86-520`）；`ImageProvider` 只覆写 `loadImage`，`loadBuffer` / `DecoderBufferCallback` 自 v3.7.0-1.4.pre 起 `@Deprecated`（VERIFIED）。
- 既有 `package:ffi` ^2.2.0、`package:meta` ^1.19.0、`package:crypto` ^3.0.8: 现有 FFI 用法、测试钩子、可选的缓存键摘要 — 不新增 API 依赖；`package:path` 只在 example，不得进入 `packages/*`。
- 既有 Flutter `MethodChannel`: C-#6 的不透明 id 与 lease 记账 — 纯 Dart 侧改动加三平台插件「契约只增」，不需要新的通道库。

**四个内部选型（STACK）：** (a) 缩略图来源 = 自带 libmpv 后台实例；(b) 像素 → `ui.Image` 走 `ImageDescriptor.raw`；(c) 不引入 isolate 或后台线程，让 mpv 在截图前用 `vf=scale` 缩小帧（约 320×180 的帧只有约 230 KB）——**`vf` 在 `vo=null` 下是否作用于 `screenshot-raw` 帧属 UNVERIFIED，是 (c) 的前提**；(d) 只做内存缓存，不做磁盘缓存（磁盘缓存需要 `path_provider` 或新的平台代码）。

**关键版本约束：**
- 下限 Flutter 3.38.0 / Dart ^3.10.0。本机 3.50.1 / Dart 3.14.0 的结果不代表下限行为，下限核对用 `git -C D:/flutter show 3.38.0:<path>` 或 CI 矩阵。
- 不得在 `packages/*` 使用 `TargetPixelFormat` 显式参数与 `decodeImageFromPixelsSync`（框架在 3.38.0 未引用，存在性 UNVERIFIED）；不用 `decodeImageFromPixels`（文档自述吞掉异步错误）。
- 旧版 libmpv 是否接受 `screenshot-raw` 的第三个参数 UNVERIFIED；引擎应对命令失败回退到默认 `bgr0` 并在 Dart 侧 swizzle。

**明确不用（STACK；候选包现状 VERIFIED 于 pub.dev API，2026-12-04）：** `video_thumbnail` 及全部 fork、`flutter_video_thumbnail`（无桌面平台，后者 `license:unknown`）、`stream_thumbnail` 与 `fc_native_video_thumbnail`（Linux 依赖系统 FFmpeg，要求 Dart ^3.12.0 / Flutter >=3.44.0）、`ffmpeg_kit_flutter`（已 `discontinued` 并下架）、`ffmpeg_kit_flutter_new`（Full GPL 个人 fork）、`media_kit`（完整播放器，自带第二份 libmpv）、`fvp`、`image` 包、`path_provider`、`flutter_cache_manager`、`sqflite`，以及 `packages/*` 内的 `Isolate` / `Isolate.run` / `compute`（C-#5 是否破例使用一次性 helper isolate 见 X1）和 `mpv_kit_video` 原生插件内加线程。pub.dev `advisories` 为空只表示「无记录」，不是审计通过。

### Expected Features

缩略图范围已由用户确认：按需单条 + 整表预生成；引擎在 `mpv_kit`，只返回缩放后的原始像素与宽高；`ui.Image` / `ImageProvider` / widget 全在 `mpv_kit_video`（FEATURES；API 名字以阶段设计为准）。thumbfast 的行为与 mpv 手册为直接阅读（VERIFIED），跨播放器惯例、thumbfast issue 正文与 pub.dev 流行度未取证（UNVERIFIED / CLAIMED）。

**Must have (v0.1.10):**
- TS-01 按需取图 + TS-02 时间点（固定比例默认、可配置） — 功能核心；`thumbnail()` 永不抛，失败走 `null` 或类型化失败态。
- TS-03 fit-in-box 保宽高比 — 没有它缩略图就是坏的。
- TS-04 内存缓存（预算 + LRU + 文件变化失效） — 整表预生成的前提；缓存键不能用 `MpvPlaylistEntry.id`（不透明、仅实例内有效）。
- TS-05 并发上限 + 同键去重、TS-06 取消与超时、TS-10 公平性（可见区按需 > 光标附近预生成 > 其余） — 不卡 UI 的前提。
- TS-07 类型化状态（加载中 / 就绪 / 失败）、TS-08 边缘情况（audio-only、无视频轨、图片、网络流、不可 seek、损坏 / DRM） — 列表不因一条坏文件整体失败；DRM 只产生失败态，不加任何组件。
- TS-09 整表预生成 + 进度流 `{completed, total, failed}` — 用户已定范围；取消的不计入完成。
- TS-11 引擎 `dispose()` 关闭全部后台实例 — 对应 C-#5 债务：缩略图会把「销毁阻塞」从 1 个实例放大到 N 个。
- DF-04 Flutter 便捷层（`ui.Image` / `ImageProvider` / 现成 widget，跟随 `playlistEvents`） — 「Flutter 可直接调用」的落点。
- 真实 libmpv 三平台依赖测试（`screenshot-raw`、`--start`、seek、`--access-references`） — 里程碑硬约束，mock 不能替代。
- DF-02 mpv 侧缩放 — **综合修正**：FEATURES 把它排在 P2，但 PITFALLS THMB-1 把「全分辨率帧跨 FFI」列为 Critical（估算单个 4K 缩略图瞬时占用 150–190 MiB，击穿 250 MB 门禁），STACK (c) 与 ARCHITECTURE 的 Scaling Priorities 也以它为第一瓶颈，本文件将其提为 P1。

**Should have（v0.1.10.x，验证后再加）：** DF-06 悬停预览（静态缩略图跑通后）、DF-07 HDR 转 SDR（实测确认偏色后）、DF-05 HiDPI、DF-03 可观测统计（命中率、耗时、失败原因分布）。

**Defer / 不做：** v2+ 再议 AF-03 磁盘缓存、AF-06 首个非黑帧、AF-07 预览条 / sprite 图集；一律不做 AF-01 默认对网络流取图、AF-02 默认硬解、AF-04 往 `MpvPlaylistEntry` 加缩略图字段、AF-05 用正在播放的 `Player` 截图、AF-08 向 UI 抛异常、AF-09 静态缩略图用两段式 seek。

### Architecture Approach

缩略图沿用 `Anime4kAutoTier` 的切法：能力与引擎在 `mpv_kit`（纯 Dart，无 Flutter import），`dart:ui`、资产与 widget 在 `mpv_kit_video`。新增的 `thumbnail/` 与 `player/` 平级，因为引擎不持有播放 `Player`，只读 URI。C-#5 与 C-#6 都落在 `Mpv` 这一层，并共享 `Mpv.dispose()` 的同步首段。

**Major components:**
1. `ThumbnailEngine`【新增，`packages/mpv_kit/lib/src/thumbnail/`】 — 拥有 headless 实例、单 FIFO 解码队列、并发上限、取消；输入 URI + 时间点 + 目标尺寸，输出 `MpvScreenshot`。
2. `ThumbnailCache`【新增，`mpv_kit`】 — 按字节计的内存 LRU（纯 Dart `LinkedHashMap`）；可随时丢弃重建的派生数据。
3. `MpvThumbnails` / `ImageProvider` / widget【新增，`packages/mpv_kit_video/lib/src/thumbnail/`】 — `MpvScreenshot` → `ui.Image`；订阅 `playlistEvents` 做按需 + 整表预生成与进度流；构造零副作用、`start()` 才开启、注入 Binding seam。
4. `Mpv`【修改】 — C-#5 三段式 teardown；C-#6 lease 计数（`native_lease.dart` 独立成文件，作为生命周期原语）。
5. `Player`【修改】 — `dispose()`（已是 `Future<void>`）内部改走异步拆除，调用方无感；`removeById` 读路径可选加固（FLKE 的 F2）。
6. `MpvVideoController.create` 与 native 插件 `Create` / `instances_`【修改，契约只增】 — lease acquire / release、按 id 记账、零句柄 `bad_args` 防线（三平台同契约）。
7. `VideoRenderer` / `RenderBackend` 生命周期【不动】 — 受保护面，只允许缺陷级外科修复。

**Key patterns（事实依据为 ARCHITECTURE 的 VERIFIED 源码引用，方案本身是建议）：**
- **独立 headless core + 单 FIFO 队列。** 子客户端与 owner「其余一切共享」，播放列表、解码器与唯一的 `video_out` 都是 core 级状态，seek 就是 seek 用户的播放（`include/mpv/client.h:544-548`、`player/screenshot.c:345-382`）。
- **三段式 teardown。** 同步序言（`_disposed = true` → 子客户端 → `setWakeupCallback(NULL)` → 每座流桥 `shutdown()`）→ 线程外 `mpv_terminate_destroy` → isolate 内尾声。`mpv_set_wakeup_callback(ctx, NULL, NULL)` 返回之后 wakeup 回调不可能再被调用；另一线程在 `mpv_wait_event` 阻塞期间销毁句柄是 use-after-free。
- **不透明 id + lease。** `create` 之前 acquire，回包或 `_rollback` 之后 release；`Mpv.dispose()` 见 lease > 0 就有界等待后再进入中段。id 必须带 per-isolate epoch，因为热重启后新 isolate 的计数器从头开始。
- **mpv core 是唯一真值**，`MpvState<T>` 只是投影；读真值要用与写入同序的路径（`removeById` 的教训）。
- **引擎不做 Dart static 单例。** 热重启时 Dart static 归零而 native core 存活，所以由 app 持有、惰性创建、空闲超时自毁。
- **`_ensureAlive` 让跨线程销毁的前提成立。** 所有句柄访问都来自创建它的 isolate 且 `mpv_wait_event` 一律 timeout 0，`_disposed` 置真后不可能再有 Dart 侧调用进入句柄。

### Critical Pitfalls

1. **THMB-1 / THMB-2 全分辨率帧与 `Player` 选项包继承** — 缩略图实例只用裸 `Mpv.create` 并钉死选项（`vo=null`、`ao=null`、`hwdec=no`、小 demuxer 预算、`secureDefaults = true`），缩放在帧离开 mpv 之前完成；并发按「在途像素字节」设；验收含「整表预生成期间进程峰值增量」数值。
2. **THMB-3 取到 seek 之前的旧帧、关键帧或黑帧** — 软件截图取的是最后一次入队给 VO 的帧，seek 回复不等于目标帧就绪；就绪判据 UNVERIFIED，阶段内实测后固定；默认精确 seek；用逐帧异色合成片断言时间戳。
3. **C5-1 / C5-2 / C5-3 拆除期的崩溃与卡死** — 保持四步次序，或用故障测试重新逐步证明；异步拆除的起点必须晚于「全部 dispose hook 完成」屏障；helper 必须有界等待与可见上报；验收用「平台线程最长连续阻塞时间」数值，而不是「dispose 变成了 Future」。
4. **C6-1 / C6-2 裸句柄与热重启残留** — 不透明 id + 原生记账 + 三平台零句柄 `bad_args` 防线（Windows 当前缺失）；注册表须覆盖公开可达的 `player.mpv.dispose()`；不用 `NativeFinalizer` 兜底。
5. **FLKE-1 调度次序假设与 CLN-1 误删可达代码** — 前者改成对两种次序都成立的断言并删除「FIFO」注释；后者每条删除项在台账写明证据（全仓 grep 范围含 example / test、导出清单、冻结测试结果），删后跑三平台真实 libmpv 测试与 integration test，而不只是 analyzer。

**通用红线：** 禁止 sleep / retry / 重跑直到绿（里程碑硬约束）；PITFALLS 记录 `screenshot-raw` 的 `flags` 默认值为 2（`subtitles`）而非 `video`（VERIFIED：`player/command.c:7884-7900`），引擎须始终显式传 `video`；`bgr0` 的填充字节 X 未定义，须请求 `rgba` 并强制 alpha = `0xFF`；每个 headless core 的线程组与内存直接顶在 Working Set < 250 MB 硬门禁上。

### 跨研究文件的分歧与修正（必须在阶段级裁定）

| # | 议题 | 各文件立场（保留原证据标注） | 本文件建议 |
|---|------|------------------------------|------------|
| X1 | C-#5 变体 | STACK：先走纯 Dart 的 libmpv `quit` → `MPV_EVENT_SHUTDOWN` 握手使阻塞有界（能否有界 UNVERIFIED），isolate 或原生线程仅在握手被证伪后再议，并把 `packages/*` 内的 `Isolate` 列为不用；ARCHITECTURE：握手只缩短 join，`mp_destroy` 仍在 terminator 线程上执行（VERIFIED），唯一不动 `RenderBackend` 就能约束平台线程阻塞的做法是 `Isolate.run` 一次性 helper；PITFALLS C5-3：先实测各段耗时，再决定 join 是否必须离开平台线程，helper 侧能力 UNVERIFIED | 按 PITFALLS 的顺序裁定：Phase 2 第一步在三平台真实 libmpv 上实测，用数据在握手、helper、有界等待之间做选择（见 Phase 2） |
| X2 | C-#6 能否去掉裸地址 | PROJECT.md、STACK、PITFALLS：不透明 id 注册表取代裸句柄与 9 个符号地址，原生只接受 id；ARCHITECTURE：插件不链接 libmpv，没有 native 侧能把 id 解析成 `mpv_handle*`，裸地址无法彻底移除（VERIFIED：`src/mpv_api.h:1-3`） | 以 ARCHITECTURE 的源码事实为准：保留地址，用 lease 让它在被解引用那一刻可证明有效；里程碑目标措辞需修订（见 Phase 3） |
| X3 | 缩略图 worker 宿主 | ARCHITECTURE 组件表写每个槽位一个 `Player(options: {'vo':'null','ao':'null'})`；PITFALLS THMB-2：用 `Player` 创建会继承 `vo=libmpv`、`demuxer-max-bytes=400MiB` 与平台 hwdec 默认值（VERIFIED：`player.dart:118-156`），列为 never | 裸 `Mpv.create` + 单一常量来源的选项集，并用测试钉住 |
| X4 | mpv 侧缩放的优先级 | FEATURES：DF-02 排 P2、验证后再加；STACK (c)、PITFALLS THMB-1（Critical）、ARCHITECTURE Scaling Priorities：第一瓶颈 | 提为 P1（见 Expected Features） |
| X5 | 默认并发 | FEATURES：建议 2；ARCHITECTURE：默认 1（每个 headless core 都顶在 Working Set < 250 MB 硬门禁上）；PITFALLS：起步 1–2、按测量调整 | 默认 1，上限可配，提高并发必须有基线测量 |
| X6 | 缓存键 | FEATURES：规范化路径 + 文件大小 + mtime；ARCHITECTURE：source + 时间桶 + 尺寸；STACK：媒体标识 + 时间点 + 尺寸 + 引擎实例 | Phase 4 定稿；三者一致排除 `MpvPlaylistEntry.id` |
| X7 | 「30 s」的定性 | PROJECT.md 与 CONCERNS #5：`Mpv.dispose()` 最坏被 30 s 流桥读超时卡住；ARCHITECTURE：30 s 是「`stop` 到 idle」以及任何跳过或重排 bridge shutdown 的拆除的上界，不是现有 `Mpv.dispose()` 的上界，真正无界的点是 `mpv_wait_async_requests`、join 与 `cancel_open`（VERIFIED；已实测——2026-12-12 本机十段/十六细胞采集在案，`evidence/probe-2026-12-11/run1.log` 授权采集：P-async 64642µs、H-join:stuck-source 23210µs、P-同步全拆:busy-after-handshake 5377µs 逐行可溯，对照 32-01-SUMMARY 的 16-Cell Collection Table 与 Amendment；hosted 三平台对照由 32-06 单次派发落地后补进 32-DECISIONS §B）；`kMaxBackoff{5000}` 也不是渲染线程 join 的上界 | Phase 2 修正 CONCERNS 与 todo 文件的表述；C-#5 的价值是「把不定长度的 core 拆除移出平台线程」 |
| X8 | `MpvLibrary.open` 缓存粒度 | PROJECT.md：进程级缓存；ARCHITECTURE 与 STACK：Dart static，每 isolate 一份，文档里「进程内唯一」只对「库只映射一次」成立（VERIFIED：`ffi/library.dart:32, 49`） | helper isolate 必须显式传入 `MpvLibrary.resolvedPath` |
| X9 | 热重启后的句柄性质 | PROJECT.md：悬空指针；ARCHITECTURE：旧 core 是泄漏而非释放，地址指向孤儿 core 的有效内存，真实风险是每次重启泄漏一整套（已记录为 wontfix）、旧 isolate 已发出未处理的 `create`，以及「孤儿 core 的 `wakeup_cb` 指向已死 isolate」这一 UNVERIFIED 假设 | 第三项先复现再定性，确认前不登记为缺陷（复现=2026-12-12 本机 两细胞均存活 exit 0——X9 复现仪器 33-05，单平台单次采集，无可检出崩溃≠安全；定性=known-limitation；托管对照=33-07 单次派发 run 48962727631 attempt=1 headSha be649bd：linux-24.04 X9-PROBE ×4 exit 0、linux-arm playing 与 macos-15 idle 各一行 X9-FINDING crash -6（F3 家族）——证实检出力边界，裁定语义不变） |
| X10 | FLKE 修法 | PITFALLS FLKE-1：断言改为对两种次序都成立；ARCHITECTURE：F1（读之前 `await Future.wait(burst)`，或改用同步命令制造确定性落后；VERIFIED by code reading，须由阶段测试钉住）+ F2（`removeById` 的读走 `getPropertyAsync`，可选的产品加固） | F1 与「次序无关断言」合并落地；F2 是否做由 Phase 1 裁定 |

## Implications for Roadmap

建议六个阶段与六个工作区一一对应（仓库阶段编号预计从 31 起接续）。顺序：**FLKE → C-#5 → C-#6 → THMB → PERF → REL**。

### Phase 1: FLKE — playlist 测试竞态根因加固
**Rationale:** 根因已有源码级证据、改动面最小；它决定后续所有真实 libmpv 验证的可信度（PITFALLS 的次序建议）；flake 已连续两次出现在发布 CI 的最慢 macOS 腿上，不先修，REL 的「门禁全绿」就只能靠重跑。它的教训（显式顺序屏障）与缩略图引擎的 `loadfile` → 等就绪 → `screenshot-raw` 是同一类问题。
**Delivers:** 对两种调度次序都成立的确定性用例；删除「FIFO」注释并引用 `dispatch.c` 的真实次序；在最慢 macOS CI 腿上的可重复证据（建议加调度探针，不用 sleep）；可选的 `removeById` 产品加固。
**Avoids:** FLKE-1；Anti-Pattern 5（sleep / 重试掩盖）。
**阶段级待裁定：** (a) 用例写法取 `await Future.wait(burst)` 还是改用同步命令制造「Dart 缓存落后于 mpv」的确定性前提；(b) 是否落地 F2（`removeById` 的读改走 `getPropertyAsync`，顺带堵住 app 自己未 awaited 写入的同类竞态）；(c) 复现与证据的采集方式。

### Phase 2: LIFE C-#5 — `Mpv.dispose()` 异步拆除
**Rationale:** 唯一方案未定的工作区，尽早做以留出返工余量；THMB 的引擎 `dispose()` 要关闭 N 个 headless 实例，C-#5 未先解决则最坏阻塞按实例数放大（TS-11，硬依赖）；它定义的 `Mpv.dispose()` 形状是 C-#6 lease 的挂载点。改动在外科修复许可范围内。
**Delivers:** 三平台真实 libmpv 上 `quit` → `MPV_EVENT_SHUTDOWN` → `mpv_terminate_destroy` 各段耗时；选定变体的实现（保留同步 `void dispose()`，新增返回 `Future` 的入口，ARCHITECTURE 暂名 `disposeAsync()`，只增不破）；故障注入（迟到 wakeup、卡住的 demuxer、Dart 流协议源、延迟的 dispose hook）+ golden 复验；「平台线程最长连续阻塞时间」数值。
**Avoids:** C5-1 / C5-2 / C5-3；Anti-Pattern 3（core 与 render context 拆除重叠）；「helper 不设时间上界」「改掉同步契约」两项债务。
**阶段级待裁定：** (a) **C-#5 变体**——libmpv 握手（STACK 倾向）、`Isolate.run` 一次性 helper（ARCHITECTURE 推荐），还是二者加有界等待，裁定依据是第一步的实测数据；(b) 是否采用有界等待、上界取值，以及采用后 `Player.dispose()` 完成时 core 可能尚未消失所需的显式 API（如 `coreDisposed`）与文档【需用户决定】；(c) 文档修正——「30 s」的定性与 `kMaxBackoff{5000}`（见 X7）。

### Phase 3: LIFE C-#6 — method channel 陈旧指针守卫
**Rationale:** 排在 C-#5 之后，因为 lease 的「未清零则有界等待」挂在异步拆除的中段之前；与 C-#5 共用设计契约并联合验收（C5-2 的「hook 先于 core」屏障）。native 侧改动在受保护面内，逐项配故障测试 + golden 重新验证。
**Delivers:** 带 per-isolate epoch 的不透明 id 与原生记账；`create` 前 acquire、回包或回滚后 release（方法名阶段内定稿）；三平台统一的零句柄 `bad_args` 防线（Windows 当前缺失）；故障测试（在途 `create` + `player dispose` → 有类型失败且 native 零解引用；对未知 id 调 `dispose` → 干净 no-op；热重启模拟 → `no_texture`）。
**Avoids:** C6-1 / C6-2；Anti-Pattern 4；Security Mistakes 中「仍经通道传裸地址」。
**阶段级待裁定：** (a) 目标措辞——裸地址无法彻底移除，改为「保留地址 + lease + id 记账 + 零值防线」【需用户确认】；(b) **热重启孤儿清扫是否仍属缺陷级外科修复**【须用户裁定】——在 `_installHandler()` 处发「认领 / 清扫孤儿」方法会触及插件的 dispose 路径；(c) 「孤儿 core 的 `wakeup_cb` 指向已死 isolate」先复现再定性，确认前不登记为缺陷；(d) id / lease 的线格式与错误码，须与 `video_controller.dart:194-213` 的严格协议校验对齐。

### Phase 4: THMB — 播放列表缩略图
**Rationale:** 唯一的用户可见新能力，也是最大的阶段；硬依赖 Phase 2（TS-11），相对 Phase 3 只是次序偏好（PITFALLS 建议拆除与寻址契约定型后再接 worker 池）。阶段第一个目标必须是真实 bundle spike，因为它决定整个管线的形状。
**Delivers:** 第一步 spike（三平台）：`vf=scale` 在 `vo=null` 下是否作用于 `screenshot-raw` 帧、就绪判据、`rgba` 的 alpha 字节、负 stride、`--access-references=no` 的实际效果、竖拍旋转、HDR 源是否偏色。随后：`mpv_kit` 的 `ThumbnailEngine` + `ThumbnailCache`（按需、整表预生成、进度流、取消与超时、并发上限、LRU）；`mpv_kit_video` 的便捷层与 widget；example 的 `PlaylistSection` 接入；`thumbnail_test.dart` 真实 libmpv 测试；四条路径（成功、`MpvException`、超时 / 取消、父级 `Player` 关闭）后存活实例计数归零；预生成期间主播放丢帧计数不升。
**Addresses:** TS-01 ~ TS-11、DF-04、DF-02（提为 P1）；DF-03 / DF-05 / DF-06 / DF-07 留到 v0.1.10.x；全部 AF-* 不做。
**Avoids:** THMB-1 ~ THMB-5；Anti-Pattern 1（用播放 core 的子客户端）；Security Mistakes（关闭 `secureDefaults`、默认对任意网络地址取图）。
**阶段级待裁定：** (a) worker 宿主——裸 `Mpv.create`（建议）还是 `Player`（见 X3）；(b) 默认并发（建议 1，上限可配，见 X5）；(c) 默认时间点比例、缓存预算、黑帧判定阈值、缓存键组成（见 X6）；(d) API 命名（FEATURES 的 `PlaylistThumbnails` 与 ARCHITECTURE 的 `ThumbnailEngine` / `MpvThumbnails` 不一致）；(e) 是否给 `Player.screenshot()` 增加可选 `format` 参数（只增不破）。

### Phase 5: PERF — 死代码清理与实测效率优化
**Rationale:** 放在 THMB 之后（PITFALLS：CLN 最后、先测基线）：清理对象与发布门禁的内存数值都必须是最终代码树上的，清单也能覆盖被前四个阶段变成不可达的代码。优化只在基线测量证实后进行（PROJECT.md 既有决策）。若想知道前四个阶段各自引入了多少占用变化，可在 Phase 2 开始前先采一次参考测量（可选，不构成阶段）。
**Delivers:** 新基线（Working Set + Private Bytes / 提交量，重复采样并设方差门槛）；分级台账（删除项、理由、证据），含 Phase 29 整体排除、未分类的 `mpv_kit_video`；复测结果；硬门禁 Working Set < 250 MB。
**Avoids:** CLN-1（误删只被 FFI 回调、`@pragma('vm:entry-point')`、测试、example 或文档引用的符号）；Performance Traps 中「只用 Working Set 单一指标判断优化效果」。
**阶段级待裁定：** `mpv_kit_video` 死代码候选相对保护面的分类（只允许外科级）；方差门槛；是否把缩略图引擎纳入优化范围。

### Phase 6: REL — v0.1.10 自动发布
**Rationale:** 最后一个阶段，依赖前五个阶段全绿；门禁全绿即自动执行，任何失败立即停下汇报、绝不推红（pub.dev 发布不可撤回）。
**Delivers:** `release.yml` 的 publish job 去掉无条件 `--prerelease`，转正不再依赖手工 `gh release edit <tag> --prerelease=false --latest`；`SECURITY.md` 的 SC-3 行随 pin 更新（目前仍写 `v0.1.8`）；三包版本号 0.1.9 → 0.1.10；逐步门控、失败即停的发布链：tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包。
**Avoids:** 把不可撤回的 pub.dev 发布暴露在前序步骤可能失败的位置上。

### Phase Ordering Rationale

- **依赖链：** Phase 3 依赖 Phase 2；Phase 4 硬依赖 Phase 2、软依赖 Phase 1 与 Phase 3；Phase 5 与 Phase 6 依赖各自之前的全部阶段。Phase 2 对 Phase 1 只是软依赖（验证可信度）。
- **分组：** C-#5 与 C-#6 都落在 `Mpv` 层并共享 `Mpv.dispose()` 的同步首段与注销时机，应共用一份设计契约；若路线图合并为一个阶段，保持内部先后 C-#5 → C-#6。
- **风险前置：** 方案未定的 C-#5 排第二，前提未实测的 THMB spike 排在其阶段之首，两者都留出最大的返工余量。
- **执行方式** 沿用 PROJECT.md 约束：优先专业 skill agent（flutter-expert、dart-add-unit-test、seeded-determinism-and-golden-vectors、security-review、dependency-hygiene）。

### Research Flags

需要 `--research-phase` 的阶段：
- **Phase 2（C-#5）：** 变体未定；跨 isolate 能力（地址传递、helper 内重新 `DynamicLibrary.open`、helper 卡住时的处置）UNVERIFIED；Dart 的 `NativeCallable` / `Isolate.run` 语义只有 CLAIMED。
- **Phase 3（C-#6）：** Flutter engine 对热重启的处理、`NativeFinalizer` 生命周期、Windows `EncodableValue` 的 int64 解码均未取证；线格式与错误码未定稿。
- **Phase 4（THMB）：** 前提未实测项最多；thumbfast issue 区正文、mpv 上游关于 `screenshot-raw` / `vo=null` 的 issue、其他播放器的选帧惯例、Flutter `ImageCache` / `ImageProvider` 官方文档均未取证。

轻量补查即可（机制与修法已有源码级证据）：
- **Phase 1（FLKE）：** 只需补做 mpv 上游社区 sweep 与动态复现设计。

标准模式、可跳过 research-phase：
- **Phase 5（PERF）：** 方法在仓库内已有（v0.1.1 P0–P2「先测量后动手」），但本轮没有产出候选清单与基线数值，阶段必须从基线与清单开始。
- **Phase 6（REL）：** 沿用仓库既有 `release.yml`，本轮未被研究，阶段内直接读该文件与 PROJECT.md 记录的残留项。

**所有阶段共同承担的缺口——社区 sweep 必须在阶段级重跑：**
- Phase 1：mpv 上游关于属性事件合并与命令回复顺序的 issue（里程碑目标明确要求对照）；托管 macOS runner 的性能波动。
- Phase 2：mpv issue tracker 中 `mpv_terminate_destroy` / `mpv_wait_event` 挂起与崩溃的报告；Dart SDK 中 `NativeCallable` 在 isolate 关闭后被调用、`NativeFinalizer` 生命周期的 issue；其他 libmpv binding（media_kit、python-mpv、libmpv-rs、mpv.js）的拆除模式。
- Phase 3：Flutter engine 关于热重启与原生资源泄漏的 issue。
- Phase 4：thumbfast 的 issue #154、#163（目前仅见于搜索摘要，CLAIMED）；mpv 上游关于 `screenshot-raw` / `vo=null` 的 issue；Jellyfin / Plex 的选帧惯例；ffmpeg / ffmpegthumbnailer 的默认取帧比例。
- 每条社区陈述记录日期；任何外部代码先过许可核对 + 安全审查再入库。

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | 「零新增依赖」基于本机 Flutter SDK 源码、vendored mpv 0.42.0 与 pub.dev API JSON（VERIFIED）；缩略图管线细节为 MEDIUM（`vf=scale`、alpha 字节、负 stride 等 UNVERIFIED） |
| Features | MEDIUM | thumbfast 行为与 mpv 手册为直接阅读（VERIFIED）；跨播放器惯例、thumbfast issue 正文、pub.dev 流行度未取证 |
| Architecture | HIGH（源码级） | 结论逐行读自 vendored mpv v0.42.0 与仓库 HEAD `897706d`；但没有任何一项在真实 libmpv 上运行验证，Dart / Flutter engine 语义只有 CLAIMED |
| Pitfalls | HIGH（本地源码）/ MEDIUM-LOW（社区事故） | 社区事故检索未完成；测量类陷阱只有方向性建议，无可引用来源 |

**Overall confidence:** MEDIUM —— 源码级证据扎实，但真实 bundle 实测为零、社区 sweep 缺失、C-#5 变体未定，且 PERF 与 REL 两个工作区基本没有被研究。

### Gaps to Address

- **社区 sweep 缺失（共享缺口）：** 四位 researcher 均因网络阻断 + provider 用量触顶未能执行 mpv / Flutter / Dart issue tracker 的检索，社区来源的陈述全部为 CLAIMED。处理：各阶段启动时按上面 Research Flags 的清单做定向补查，补查前不得把社区陈述当作结论。
- **THMB 前提未实测：** `vf=scale` 在 `vo=null` 下是否作用于截图帧（Phase 4 第一个 spike；若被证伪，回退为全尺寸 `rgba` + `instantiateCodec(targetWidth:, targetHeight:)`，这是唯一可能推翻「零 isolate」结论的分支）；worker 就绪判据；`rgba` / `bgra` 的 alpha 字节取值；负 stride 与 `ImageDescriptor.raw(rowBytes:)`；HDR / 10-bit 与竖拍旋转；`--access-references=no` 在 v0.42.0 bundle 上的实际效果。处理：三平台真实 libmpv spike 后固定为测试。
- **C-#5 未定量：** 各段耗时未测，握手能否把阻塞压到有界范围是推断；跨 isolate 能力 UNVERIFIED。处理：Phase 2 第一步实测，再裁定变体。
- **C-#6 未定性：** 孤儿 core 的 `wakeup_cb` 悬空是 UNVERIFIED 假设，需先复现；孤儿清扫的许可范围待用户裁定。
- **FLKE 未动态验证：** 交错的可重复复现与最慢 macOS 腿上的证据尚未产出。处理：Phase 1 用调度探针而非 sleep 来构造次序。
- **PERF 无清单、无基线：** 本轮只有方法级指引（CLN-1、测量陷阱），没有死代码候选清单与基线数值；Phase 29 把 `mpv_kit_video` 整体排除、未分类。处理：Phase 5 从基线测量与清单开始。
- **REL 未被研究：** 处理：阶段内读 `release.yml`，以 PROJECT.md 记录的残留项（无条件 `--prerelease`、手工转正、`SECURITY.md` SC-3 的 `v0.1.8`）为起点。
- **数值未定：** 默认时间点比例（常见 10% 属 UNVERIFIED 惯例）、黑帧判定阈值、缓存上限、并发上限、HDR tone-map 是否默认开启、`ImageCache` 默认上限常量。处理：各自阶段内按实测定稿。
- **文档漂移：** PROJECT.md 的 Key Decisions 曾残留 v0.1.1 时期的 Pending 行（「不设发布节点」「不加新功能」「公共 API 冻结」），与 v0.1.10 已确认的目标冲突；已在需求定义时标注为被取代，路线图以 v0.1.10 的四行为准。任务描述里提到的 mpv 手册 client 文档（DOCS/man 下的 client rst）在 v0.42.0 树中不存在，client API 契约文本在 `native/mpv/include/mpv/client.h`。

## Sources

### Primary (HIGH confidence — VERIFIED，本轮直接阅读)
- vendored mpv v0.42.0 + 补丁（`D:/mpv_kit/native/mpv`）: 以下路径均相对该目录——include/mpv/client.h、render.h、stream_cb.h、player/client.c、player/command.c、player/screenshot.c、player/loadfile.c、player/main.c、misc/dispatch.c、video/out/vo_null.c、vo.c、vo_libmpv.c、demux/demux.c、DOCS/man 下的 options / input / osc 三份 rst 手册，以及 `native/patches/0006-libmpv-asynchronous-stream-bridge.patch` — 拆除契约、调度次序、`screenshot-raw`、选项语义。
- 仓库代码（HEAD `897706d`，`feat/mpv-master-upgrade`）: packages/mpv_kit 下的 lib/src/core（mpv、node、stream_bridge）、lib/src/player（player、models）、lib/src/ffi/library.dart 与 test 目录全部测试；packages/mpv_kit_video 下的 lib/src/video_controller、lib/src/anime4k/anime4k、三平台插件入口源码（windows / linux / macos）与 src 下的 video_renderer、render_backend、mpv_api。
- 本机 Flutter SDK 源码 `D:/flutter`（3.50.1，`git show 3.38.0`）: `dart:ui` 的 painting 库源文件、packages/flutter/lib/src/painting 下的 image_provider、image_stream、image_cache、binding。
- pub.dev API（2026-12-04）: `/api/packages/<name>`、`/score`、`/advisories`，覆盖 14 个候选包及 `path_provider`、`flutter_cache_manager`。
- thumbfast `thumbfast.lua`（master，2026-12-04 读取，MPL-2.0，未复制任何代码）; Dart API 文档 `NativeCallable.listener`（api.dart.dev）。

### Secondary (MEDIUM confidence — CLAIMED)
- WebSearch 摘要（2026-12-04）: FFmpegKit 退役时间线、`video_thumbnail` 的 open issue 数、media-kit 仓库归档。
- thumbfast issues #154、#163 与 `mpv-easy/mpv-thumbfast` README — 仅搜索摘要。
- 仓库文档转述: `.planning/PROJECT.md`、`.planning/codebase/CONCERNS.md`、`.planning/todos/pending/2026-12-03-*.md`。
- 既有知识、未取证: Dart 的 `NativeCallable` 跨 isolate 与 `close()` 语义、finalizer 在 isolate 关闭时的行为、`Isolate.run` 的开销与失败模式；media_kit 的 surface 方向反转设计。

### Tertiary (LOW confidence — UNVERIFIED)
- mpv issue #18259（libmpv 渲染 API 下硬解画面发黑）— 仅见于未读成功的检索结果。
- 见 Confidence Assessment → Gaps to Address 的全部条目。

---
*Research completed: 2026-12-04*
*Ready for roadmap: yes*
