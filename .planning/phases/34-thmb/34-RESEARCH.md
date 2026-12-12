# Phase 34: THMB 播放列表缩略图 - Research

**Researched:** 2026-12-13
**Domain:** headless libmpv 帧抓取管线（`screenshot-raw` × `vo=null` × vf 链）× `dart:ui` 原始像素 → `ui.Image` 管线 × 纯 Dart 并发/缓存原语（LRU、并发上限、可取消）× 三平台真实 bundle spike 设计
**Confidence:** HIGH — 截图机制、缩放/旋转/stride 面、仓库先例、验证基建全部为本会话逐行源码证据（vendored mpv v0.42.0 + 仓库 HEAD，附 `path:line` 与逐字引用）；外部 sweep 已按裁定日期补齐（2026-12-13，CLAIMED 级，全文存本地 `evidence/thmb-sweep/`）；**运行时前提（`vf=scale` 是否作用于 `vo=null` 截图帧、就绪判据、alpha 字节、竖拍旋转、HDR 偏色）保持 UNVERIFIED——那是 THMB-01 spike 的产出，本报告给出机制级源码链路与可执行 spike 矩阵**。

**证据标注（每条结论带其一）：** **VERIFIED** = 本次直接读到源码或官方文档（附 `path:line`，路径相对 `D:/mpv_kit/native/mpv` 或仓库根）；**CLAIMED** = 第三方/社区陈述（附 URL + 抓取日期，原文存本地 sweep 目录，不入库）；**UNVERIFIED** = 未确认，阶段内必须实测（= THMB-01 spike 内容）。

<user_constraints>
## User Constraints

本阶段没有 CONTEXT.md。以下约束来自 ROADMAP.md Phase 34「阶段注意」与「Showstoppers」（`.planning/ROADMAP.md` Phase 34 节逐字）、REQUIREMENTS.md 里程碑约束与用户裁定（2026-12-04，不重开），不得重开：

- **用户裁定（2026-12-04，不重开）：** 缩略图范围 = **按需单条 + 整表预生成**；缩略图引擎在 `mpv_kit`、便捷层（`ui.Image`/`ImageProvider`/widget）在 `mpv_kit_video`。悬停预览 / HDR→SDR / HiDPI / 可观测统计留到 v0.1.10.x（THMB-F1..F4）。**ZERO 新增第三方依赖**（bundle pub 三包之外零依赖，STACK 已逐个排除候选包）。
- **引擎宿主钉死（X3 裁定形态）：** 缩略图实例只用裸 `Mpv.create` 并钉死选项（`vo=null`、`ao=null`、`hwdec=no`、小 demuxer 预算、`secureDefaults = true`），**不经 `Player`**（会继承 `vo=libmpv`、`demuxer-max-bytes=400MiB` 与平台 hwdec 默认值，SUMMARY X3）；不经播放中的 `Player` 或其子客户端。
- **`screenshot-raw` 参数纪律：** `flags` 默认值是 `subtitles`（=2）而非 `video`，引擎须始终显式传 `video` 并请求 `rgba`。
- **旧帧/黑帧风险：** 软件截图取最后一次入队给 VO 的帧，seek 回复不等于目标帧就绪——就绪判据 spike 后固定，用逐帧异色合成片断言时间戳。
- **禁止 isolate（`packages/*` 内）：** 不引入 isolate；回退分支同样不得引入；若实测表明非 isolate 不可，**停下汇报而不是破约束**（里程碑 Showstoppers）。
- **引擎不做 Dart static 单例：** 热重启时 static 归零而 native core 存活；由 app 持有、惰性创建、空闲超时自毁。
- **并发默认 1（SUMMARY X5）：** 每个 headless core 的线程组与内存直接顶在 **Working Set < 250 MB 硬门禁**上，提高并发必须有基线测量。
- **阶段级待裁定：** 默认时间点比例、缓存预算、黑帧判定阈值、缓存键组成（SUMMARY X6）、API 命名（`PlaylistThumbnails` 与 `ThumbnailEngine` / `MpvThumbnails` 两种叫法待统一）。
- **里程碑硬约束（v0.1.10，REQUIREMENTS.md）：** 公共 API 只增不破（THMB-10 `Player.screenshot()` 只增可选 `format` 参数）；禁止 sleep / retry / 重跑直到绿；PATCH-DRIFT 字节级门禁不变；验证分层 = `thumbnail_test.dart` 真实 libmpv 测试在三平台 CI runner（mock 不能替代）；内存峰值增量与主播放丢帧数值在 Windows 真机；便捷层为 `flutter test` + example `PlaylistSection` 人工验证。
- **保护面（mpv-kit-protected-surface）：** v3.0 `RenderBackend` 生命周期 + native 后端 + golden 测试不可触碰——**缩略图引擎必须是 libmpv 的正交消费者（独立 headless 实例），永不触及渲染路径**；golden 本机门禁照常复验（`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）。
- **不做（REQUIREMENTS Out of Scope）：** 往 `MpvPlaylistEntry` 加缩略图字段、默认对网络流取图、缩略图默认硬解、用正在播放的 `Player` 截图、取图失败向 UI 抛异常；DRM 只产生失败态，不新增任何解密组件；不做磁盘缓存（THMB-F5 需 `path_provider`，与零依赖冲突）。
- **参考仓库学习边界（用户指定，MIT 已确认）：** `flutter_video_thumbnail_plus` 仅限 approach 级学习（API 参数形状、seek-then-grab 语义、null-vs-typed 错误分类、临时目录约定、四平台原生 retriever 对照）——**零逐字代码复用**；我们的引擎是 libmpv 基，结构上免除其 per-platform retriever 代码（一个引擎、全平台）。
- **Showstoppers（任一出现立即停下汇报）：** golden 复验非预期变动；必须改 `RenderBackend` 架构/状态机；必须新增第三方依赖、长期 isolate 或原生线程；某条新依赖的 libmpv 命令/属性在真实 bundle 三平台无法实测通过；唯一可行「修复」是 sleep/retry/重跑直到绿；任何门禁为红。
- **卫生（33 先例沿用）：** 第三方全文不复制入库（sweep 证据仅本地保留、不跟踪）；`GITHUB_PERSONAL_ACCESS_TOKEN` 可能存在于 env——从不打印、从不上命令行；本阶段目录内只提交 RESEARCH.md 本身，不提交 evidence/、state.json、`**/.claude/**`。
- **P0 兼容包络（steering 2026-12-13，验收栏）：** 下游 app 移除 `flutter_video_thumbnail_plus` 后经「简单适配」必须继续工作——包络 = 单调用 `thumbnailData(video, jpeg, 320×320, timeMs:1000, quality:85) → Future<Uint8List?>`（永不穿透 UI）；JPEG ≤320 最长边、1000ms 避黑首帧、越界时长收敛末帧、null-on-failure 全部由引擎吸收（详见「兼容包络」节与 D10/D11）。

### Project Constraints (from CLAUDE.md)
CLAUDE.md 只有 code-review-graph MCP 工具使用指引（本会话无该组工具，按「图与源码不一致时以源码为准」直接读源码）；无其它编码约定。
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description（REQUIREMENTS.md:117-126 原文摘引） | Research Support |
|----|-------------|------------------|
| THMB-01 | 三平台真实 bundle spike：`vf=scale` 在 `vo=null` 下是否作用于 `screenshot-raw` 帧、目标帧就绪判据、`rgba` alpha 字节、负 stride、`--access-references=no` 效果、竖拍旋转、HDR 是否偏色；结论固化为测试 | §1 截图机制源码链路（软件回退 = VO 最后入队帧 = vf 链后）、§2 缩放/旋转/stride/alpha 机制面、§Spike 设计 S1..S12 全矩阵（S10-S12 = 兼容包络三命题） |
| THMB-02 | `mpv_kit` 纯 Dart 引擎：URI+时间点+目标尺寸 → 缩放后 `MpvScreenshot`（`rgba`）；永不抛、失败返回类型化失败态；独立 headless `Mpv`（`vo=null`/`ao=null`/`hwdec=no`） | §4 选项钉死清单、§Architecture Patterns 引擎形态、Don't Hand-Roll（MpvScreenshot 已有解析器） |
| THMB-03 | 保宽高比 fit-in-box、帧在 mpv 内缩小；预生成期间进程峰值增量与主播放丢帧计数不升（数值写入验收） | §2 mpv 内缩放机制（vf=scale + Dart 侧 fit-in-box 数学）、Pitfall 2/6、Validation（Windows 真机数值） |
| THMB-04 | 按字节预算内存 LRU、同键在途去重、文件变化失效；缓存键不含 `MpvPlaylistEntry.id`；不做磁盘缓存 | §Architecture Patterns 缓存形态（纯 Dart LinkedHashMap LRU + mtime/size 失效）、Decisions D3 |
| THMB-05 | 并发上限（默认 1 可配）、取消与超时、公平性（可见区按需 > 光标附近预生成 > 其余） | §Architecture Patterns 优先级带 + 取消/超时形态；X5 裁定默认 1 |
| THMB-06 | 整表预生成与进度流 `{completed, total, failed}`；单条失败不影响其余；DRM 只产生失败态 | §Architecture Patterns 预生成编排；Pitfall 9（取消不计入 completed） |
| THMB-07 | `mpv_kit_video` 便捷层：`ui.Image` 转换、`ImageProvider`、现成 widget（跟随 `playlistEvents`，构造零副作用、`start()` 才启动）；只用 Flutter 3.38.0 已证明存在的 `dart:ui` API | §5 dart:ui API 链（3.38.0 tag 框架用法 VERIFIED + 本机 sky_engine 签名）、A2 下限核对门 |
| THMB-08 | 成功 / `MpvException` / 超时取消 / 父级 `Player` 关闭四条路径后存活后台实例计数为 0 | §Architecture Patterns 引擎 dispose（Phase 32 `disposeAsync`/`coreDisposed` 契约 + 33 lease 先例）、Validation 映射 |
| THMB-09 | `screenshot-raw`（显式 `video` flag + `rgba`）、`--start`、seek、`--access-references=no` 逐条真实 v0.42.0 bundle 三平台 CI 实测；example `PlaylistSection` 接入 | §1/§3/§4 机制与参数纪律、Spike S2/S5、Validation（CI 腿自动携带 `dart test` 文件） |
| THMB-10 | `Player.screenshot()` 新增可选 `format` 参数（只增不破）并修正文档（`bgr0` 填充字节未定义，不能直接当预乘 BGRA 使用） | §1 参数表逐字（bgr0/bgra/rgba/rgba64）、models.dart `MpvScreenshot.format` 现有解析、api_freeze 只增登记路径 |
</phase_requirements>

## Summary

THMB 的全部「前提未实测项」浓缩为一个问题：**`vf=scale` 缩小后的帧，是不是 `screenshot-raw` 在 `vo=null` 下抓到的帧？** 本轮把 v0.42.0 的截图路径逐行读完，得到机制级答案：**是（源码链路成立，运行时仍需 spike 确认）**。`screenshot_get`（`player/screenshot.c:345-443`）先检查 `mpctx->video_out->config_ok`——vo_null 的 `reconfig` 恒返回 0、`query_format` 恒返回 1（`video/out/vo_null.c:60-66`），经 `vo.c:618` 的 `vo->config_ok = *ret >= 0` 置位，守卫通过；随后 `vo_control(VOCTRL_SCREENSHOT)` 在 vo_null 上返回 `VO_NOTIMPL`（vo_null 的 `control` 只处理 `VOCTRL_GET_DISPLAY_FPS`，缺省 `return VO_NOTIMPL;`，`vo_null.c:84-92`）→ 落入软件回退 `"Falling back to software screenshot."` → `vo_get_current_frame(mpctx->video_out)`（screenshot.c:371-377）——它返回的是 **`vo->in->current_frame`，即最后一次入队给 VO 的帧（vo.c:1467-1476 逐字），而入队给 VO 的帧必然已经流过完整 vf 链**。所以 `vf=scale` 的输出就是截图帧；运行时确认 + 六个伴生前提交给 THMB-01 spike（§Spike 设计）。

第二条主线是**就绪判据**：`screenshot_get` 内部的 `vo_wait_frame`（screenshot.c:348；vo.c:897-904：等待 `!frame_queued && !rendering`）只保证「有一帧在 VO」，不保证「是目标时间点那一帧」。`screenshot-raw` 的返回节点只有 `w/h/stride/format/data` 五个键、**不含 pts**（screenshot.c:570-580 逐字），客户端无法从结果判断帧的时间戳。据此本研究给出两种取帧模式：**模式 A（默认建议）= `loadfile <uri> replace` + `--start=<t>` + `--pause=yes`**——VO 上没有任何旧帧，第一帧入队即在目标位置（`--start` 属 absolute 位置、默认走 hr-seek 精确），`vo_wait_frame` 语义恰好够用，无 stale-frame 窗口；**模式 B = 复用 core + `seek`**——`MPV_EVENT_PLAYBACK_RESTART`（client.h:1352「The main purpose is allowing the client to detect when a seek request is finished」）只说明 seek 完成，不保证 VO 已换帧，存在真实 stale-frame 窗口，只有 spike S2c 实测出可靠就绪判据后才可作为快速路径启用。断言手段用逐帧异色合成源（仓库已有 `av://lavfi:testsrc2=...` 真实测试先例，`api_surface_test.dart:13`）。

第三条主线是**结构与数字**：引擎沿用 `Anime4kAutoTier` 的切法（能力在 `mpv_kit` 纯 Dart、`dart:ui` 面在 `mpv_kit_video`），缓存是纯 Dart `LinkedHashMap` 字节 LRU + 在途去重，并发默认 1（X5），整表预生成 {completed,total,failed} 进度流，四条结束路径后存活实例归零（复用 Phase 32 的 `disposeAsync`/`coreDisposed` 拆除契约与 33 的 lease 记账先例）。外部 sweep 补齐了裁定要求的清单：thumbfast #154/#163 全文抓到——两者都是 thumbfast「另起 mpv 子进程」架构的 spawn 失败（我们用进程内 FFI core，天然免疫该故障类）；mpv #17518（2026-04 合并）把 thumbfast API 标准化为 osc thumbnailer api——生态方向佐证；ffmpegthumbnailer README 主源确认默认取帧比例 = **10%**；thumbfast.lua 主源 mined 出 canonical recipe 全貌（选项形状 + 编码模式出口，approach 级）。参考仓库 `flutter_video_thumbnail_plus`（MIT）按裁定仅取 approach 级知识，零代码复用。

第四条主线是 **P0 兼容包络（steering 2026-12-13：验收栏 = flutter_video_thumbnail_plus 直接替换）**：下游唯一调用面（jpeg 320×320 @1000ms q85 → `Uint8List?`，永不穿透）逐参数全部有 mpv 原生机制承接——JPEG 编码是 bundle 内建 libjpeg（`screenshot-to-file` + 扩展名选格式 + `--screenshot-jpeg-quality`，image_writer.c:35,86-103 逐字），越界时间点由引擎钳制吸收（D11），失败由类型化失败态转 null。API 形状提案（D10）签名近似使 app 替换为机械包装层改动；mfplat delay-load 探针在 app 侧成为死代码（记录为简化红利，非本阶段工作）。spike 按包络聚焦（S10-S12）。

**Primary recommendation:** spike 先行（§Spike 设计 S1..S12，结论固化为 `thumbnail_test.dart`）→ 按本报告结构落地：`mpv_kit` 新增 `src/thumbnail/`（`ThumbnailEngine` + 纯 Dart LRU + 单 FIFO 优先级队列，裸 `Mpv.create` 钉死选项、默认并发 1、永不抛、`dispose()` 走 Phase 32 拆除契约），`mpv_kit_video` 新增 `src/thumbnail/`（`MpvScreenshot` → `ui.ImageDescriptor.raw(rowBytes:, pixelFormat: rgba8888)` → `instantiateCodec()`，`ImageProvider` 覆写 `loadImage`，widget 跟随 `playlistEvents`、构造零副作用 `start()` 才启动），`Player.screenshot()` 只增可选 `format` 参数；mode-A（`loadfile + --start + pause`）为默认取帧路径，mode-B（seek 复用）仅 spike 证实后启用。

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| 帧解码、mpv 内缩放、RGBA 转换 | libmpv headless core（`vf=scale` + `screenshot-raw` 内建 `convert_image`） | — | 帧离开 mpv 之前缩小是 P1 瓶颈对策（X4；全分辨率 4K 帧 ≈150-190 MiB 击穿 250 MB 门禁） |
| 取帧编排（loadfile/seek/就绪/超时/取消） | `mpv_kit` 纯 Dart 引擎（`src/thumbnail/`） | — | 与 UI/Flutter 完全解耦；barrel 只增导出 |
| LRU 缓存、在途去重、并发上限、公平性、进度流 | `mpv_kit` 引擎 + 纯 Dart `LinkedHashMap` | — | 引擎层返回原始像素，缓存决策不依赖 Flutter `ImageCache`（后者只在便捷层兜底） |
| 像素 → `ui.Image`、`ImageProvider`、widget、进度流接线 | `mpv_kit_video`（`src/thumbnail/`） | Flutter `ImageCache` | `dart:ui` import 只允许在此包；跟随 `playlistEvents` 编排按需 + 预生成 |
| `Player.screenshot()` 可选 `format` 参数（THMB-10） | `mpv_kit` `player.dart`（只增） | api_freeze `_baseline` 登记 | 参数表 `bgr0/bgra/rgba/rgba64` 逐字（command.c:7893-7897）；文档修正 `bgr0` 填充字节 |
| 渲染路径 / `RenderBackend` / 纹理 | **不触碰**（保护面） | — | 引擎是 libmpv 正交消费者；零 native 插件改动、零 golden 清单变动 |
| 生命周期收口（N 个 headless core 拆除） | `mpv_kit` 引擎 `dispose()` | Phase 32 `disposeAsync`/`coreDisposed` 契约 | THMB-08 四路径归零；33 的 `_createLeaseBoundUs` 有界等待先例可循 |

<standard_stack>
## Standard Stack

**零新增依赖**（里程碑硬约束）。本阶段不安装任何包，只用仓库已有之物：

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| libmpv（vendored v0.42.0，client API 2.6） | bundle v0.1.9 钉住 | headless 解码 + `vf=scale` + `screenshot-raw rgba` | 进程内已有；许可链路不变；`screenshot-raw` 支持四格式（VERIFIED `player/command.c:7884-7897`） |
| `Mpv.create`（`packages/mpv_kit`） | 本仓 0.1.9 | headless 实例宿主（`secureDefaults` + init 选项 + `optionNotFound` 容错，VERIFIED `core/mpv.dart:42-109`） | 同进程双实例已有测试先例（`mpv_test.dart:154`） |
| `package:ffi` ^2.2.0 | 既有 | FFI 绑定表零新增符号 | 既有 |
| `dart:ui` `ImmutableBuffer`/`ImageDescriptor.raw`/`instantiateCodec` | Flutter >= 3.38.0（pubspec 下限） | 原始像素 → `ui.Image` | 框架在 3.38.0 tag 已使用同一 API 链（VERIFIED `git grep 3.38.0 -- packages/flutter/lib/src/painting/image_provider.dart:1639,1719` `ui.ImmutableBuffer.fromUint8List`） |
| Flutter `ImageProvider`/`ImageCache` | Flutter >= 3.38.0 | 便捷层解码缓存与 LRU 兜底 | 框架自带；`loadBuffer` 自 3.7 已 `@Deprecated` → 覆写 `loadImage` |
| `package:test` 1.32.0 / `flutter_test` / `integration_test` | 仓库解析值 | 引擎真实 libmpv 测试 / 便捷层单测 / example 集成 | 既有全套 |

**Installation:** 无。**Package Legitimacy Audit 不适用**（无新增 npm/PyPI/crates/pub 依赖；参考仓库 `flutter_video_thumbnail_plus` 为 MIT 已确认、仅 approach 级学习、零代码入库）。

**Version verification（VERIFIED 本会话）：** `packages/mpv_kit/pubspec.yaml` environment `sdk: ^3.10.0`，依赖仅 `ffi: ^2.2.0`；`packages/mpv_kit_video/pubspec.yaml` environment `sdk: ^3.10.0` + `flutter: ">=3.38.0"`（注释：mpv_kit_libs build hook 需要 Dart 3.10 / Flutter 3.38）；两包 `version: 0.1.9`。本机 SDK：Dart/Flutter 3.50.2 stable（`flutter --version` 2026-12-13）——下限行为核对用 `git -C D:/flutter show 3.38.0:<path>` 或 CI 矩阵（A2）。
</standard_stack>

## 1. `screenshot-raw` 在 `vo=null` 下的截图机制（research 问题 1）

### 1.1 命令参数表（VERIFIED `player/command.c:7884-7897`，逐字）

```
{ "screenshot-raw", cmd_screenshot_raw,
    {
        {"flags", OPT_CHOICE(v.i,
            {"video", 0},
            {"scaled", 1},
            {"subtitles", 2},
            {"osd", 4},
            {"window", 1|2|4}),
            OPTDEF_INT(2)},          ← 默认是 subtitles，不是 video（红线）
         {"format", OPT_CHOICE(v.i,
            {"bgr0", 0},
            {"bgra", 1},
            {"rgba", 2},
            {"rgba64", 3}),
            OPTDEF_INT(0)},          ← 默认 bgr0；引擎显式请求 "rgba"
    },
},
```

**spawn 线程接线（VERIFIED `command.c:7848-7898` 逐字段）：** 三个截图命令里 `screenshot`（:7870）与 `screenshot-to-file`（:7883）都带 `.spawn_thread = true`（+ to-file 另有 `.can_abort = true, .abort_on_playback_end = true`），**`screenshot-raw`（:7884-7898）不带**——它在 core 命令路径上同步执行。对本引擎无影响：Dart 侧经既有 `commandAsync`（`mpv_command_node_async`，bindings.dart:590 已绑定）发出，isolate 永不阻塞；core 侧在命令路径内完成抓帧后经 wakeup 回到 Dart。

### 1.2 软件回退链路（VERIFIED，逐字引用）

`player/screenshot.c:345-377`（`screenshot_get`）：

```c
if (!mpctx->video_out || !mpctx->video_out->config_ok)
    return NULL;
vo_wait_frame(mpctx->video_out); // important for each-frame mode
...
if (!use_sw)
    vo_control(mpctx->video_out, VOCTRL_SCREENSHOT, &ctrl);
image = ctrl.res;
...
if (!image) {
    use_sw = true;
    MP_VERBOSE(mpctx->screenshot_ctx, "Falling back to software screenshot.\n");
    image = vo_get_current_frame(mpctx->video_out);
}
```

三个环节逐一钉死：

| 环节 | 证据 | 结论 |
|---|---|---|
| `config_ok` 守卫在 vo=null 下通过 | `vo_null.c:60-62` `reconfig` 恒 `return 0`；`query_format` 恒 `return 1`（:57-59）；`vo.c:618` `vo->config_ok = *ret >= 0;` | vo_null 接受一切参数/格式 → config_ok=1 |
| `VOCTRL_SCREENSHOT` 在 vo_null 上失败 | `vo_null.c:84-92` `control` 只处理 `VOCTRL_GET_DISPLAY_FPS`，缺省 `return VO_NOTIMPL;`；驱动无 `VO_CAP_ROTATE90`/`VO_CAP_VFLIP`（driver 表 `vo_null.c:93-103` 无 `.caps` 字段） | 恒走软件回退（`--screenshot-sw` 默认 false 也会回退，`options/options.c:931` `OPT_BOOL(screenshot_sw)`） |
| 软件帧的来源 | `vo.c:1467-1476`（逐字）：`if (vo->in->current_frame) r = mp_image_new_ref(vo->in->current_frame->current);` | **最后一次入队给 VO 的帧**；入队帧已流过完整 vf 链 → `vf=scale` 的输出即截图帧（机制级 VERIFIED；运行时确认 = spike S1） |

硬件帧防护：`screenshot.c:384-391` `IMGFMT_IS_HWACCEL` → `mp_image_hw_download`——引擎钉 `hwdec=no` 后此路径不触发（软件解码恒系统内存帧）。

### 1.3 `screenshot-raw` 返回节点（VERIFIED `screenshot.c:557-588`）

`cmd_screenshot_raw`：`formats[] = {IMGFMT_BGR0, IMGFMT_BGRA, IMGFMT_RGBA, IMGFMT_RGBA64}`；结果节点**只有五个键**（逐字）：`w`（`img->w`）、`h`、`stride`（`img->stride[0]`）、`format`（格式名字符串）、`data`（`MPV_FORMAT_BYTE_ARRAY`，size = `img->stride[0] * img->h`，`talloc_steal(ba, img)`）。**没有 pts、没有色彩信息键** → 目标帧的时间戳断言只能来自合成源的内容（§3），色域/偏色观察只能来自 spike S7 的像素对照。

Dart 侧解析器已存在且形状吻合：`MpvScreenshot.fromNode`（VERIFIED `packages/mpv_kit/lib/src/player/models.dart:857-886`）解析 `w/h/stride/format/data`，doc 逐字「Bytes per row (may exceed `width * 4`)」——stride ≥ w*4 已是既有契约，负 stride 是 spike S4 的显式探针（见 §2.3）。

### 1.4 一次性解码语义（`--start` × `--frames=1` × keep-open，VERIFIED）

这是「canonical recipe」（thumbfast 等生态实践，§6）与 mode-A 共同的 mpv 原生基座：

- **`--frames=<number>`**（VERIFIED `DOCS/man/options.rst:1864-1871` 逐字）：「Play/convert only first ``<number>`` video frames, then quit.」「``--frames=0`` loads the file, but immediately quits before initializing playback. (Might be useful for scripts which just want to determine some file properties.)」——`--frames=0` 即免费的一次性探测原语（读取时长/轨道属性后立即退出，不进播放初始化）。
- 终止机制（VERIFIED `player/playloop.c:914-915` 逐字）：`if (mpctx->max_frames >= 0 && !mpctx->stop_play) mpctx->stop_play = AT_END_OF_FILE; // force EOF even if audio left`；装载期 `mpctx->max_frames = opts->play_frames`（`loadfile.c:1897`）。
- **keep-open 帧保留**（VERIFIED `player/playloop.c:990-1010`）：`handle_keep_open` 在 `AT_END_OF_FILE + keep_open=yes` 时转 `KEEP_PLAYING`，且若 VO 尚无帧则 `seek_to_last_frame(mpctx)`（:998-1000）——`--frames=1 --keep-open=always` 终止后 **VO 上保留着那唯一一帧**，`screenshot-raw` 随取随有；`keep_open_pause`（:1005-1008）自动置暂停。

由此得到 **mode-A 的两个等价变体**（spike S2a 双测，取时延更稳者为默认）：(a) `--start=<t> --pause=yes` 等 `PLAYBACK_RESTART`；(b) `--start=<t> --frames=1 --keep-open=always`（无 pause 选项）等 `MPV_EVENT_END_FILE`。变体 (b) 是社区 recipe 的原生形态：mpv 自己解码到「恰好目标位置的第一帧」就停，无需客户端判断就绪——**判定信号是离散的 END_FILE 事件，而不是「播放中」的推断**。

### 1.5 `vf=scale` 的真实实现 = lavfi 桥（VERIFIED）

v0.42.0 **没有原生 `vf_scale.c`**（`video/filter/` 目录仅有 `vf_format/vf_sub/vf_gpu/vf_vavpp/vf_d3d11vpp/vf_vdpaupp/vf_amf/vf_fingerprint/vf_vapoursynth` + refqueue，无 scale）。用户滤波器（含 `scale`）经 `mp_create_user_filter`（VERIFIED `filters/user_filters.c:148-156`：`MP_OUTPUT_CHAIN_VIDEO → obj_list = &vf_obj_list`）解析——`vf_obj_list` 挂 `vf_lavfi`/`vf_lavfi_bridge` 与 `get_lavfi_filters`（:144），即 **`vf=scale=w:h` 落到 libavfilter 的 scale 滤镜**（sws 后端，受 `--sws-scaler` 控制——与 §2.1 的 `mp_sws_enable_cmdline_opts` 同一选项族）。推论：scale 的参数词汇 = ffmpeg scale 滤镜词汇（`force_original_aspect_ratio` 等可用）；spike S1 断言不受实现路由影响。

**客户端 API 绑定面（VERIFIED `packages/mpv_kit/lib/src/ffi/bindings.dart`）：** 引擎所需的全部 client 符号已在绑定表——`mpv_initialize`（:496）、`mpv_set_option`/`mpv_set_option_string`（:547/:552）、`mpv_command`/`mpv_command_node`/`mpv_command_ret`/`mpv_command_string`（:561-580）、`mpv_command_async`/`mpv_command_node_async`（:588/:595）、`mpv_get_property`/`mpv_get_property_string`（:635/:640）、`mpv_observe_property`（:656）、`mpv_set_wakeup_callback`（:414）、`mpv_terminate_destroy`（:502）、`mpv_free`/`mpv_free_node_contents`（:479/:540）。**零新绑定**——引擎只用高层 `Mpv` API（`commandAsync`/`setProperty`/`observe`）组装命令字符串，无裸符号工作。

## 2. mpv 侧缩放、尺寸、旋转、stride、alpha（research 问题 2 + spike 机制面）

### 2.1 `screenshot-raw` 的输出尺寸 = display size（VERIFIED）

`screenshot_get_rgb` → `convert_image`（`screenshot.c:475-483, 424-458`）：无条件把帧转到请求格式，尺寸取 `mp_image_params_get_dsize`（`video/mp_image.c:785-801` 逐字：crop + 像素纵横比 `p_w/p_h`，**不含 rotate**），`p.w = d_w; p.h = d_h;` 后 `mp_sws_scale`；若源参数已等于目标参数则短路 `mp_image_new_ref(image)`（保留源 stride，含 padding——这是 stride > w*4 的一个来源）。缩放质量选项经 `mp_sws_enable_cmdline_opts(sws, global)`（screenshot.c:468）——`--sws-scaler` 等 mpv 选项对缩略图路径生效。

**fit-in-box 的落法（研究结论）：** 尺寸数学在 Dart 侧做（给定 target 盒子与 `width/height` 或 dsize 比例，算出精确整数 `w:h`），mpv 侧用 `vf=scale=w=<W>:h=<H>` 精确缩小；不依赖 `force_original_aspect_ratio`（少一层 filter 参数面）。`vf=scale` 在用户滤波链，先于自动链（旋转插入也在输出链，见 §2.2）到达 VO。

### 2.2 竖拍旋转（机制 VERIFIED，运行时确认 = spike S6）

vo_null 无 `VO_CAP_ROTATE90`（§1.2）→ `check_vo_caps` 只告警（`vo.c:577-586`）→ 实际旋转由输出链的自动滤波器完成：`filters/f_auto_filters.c:234-287` `rotate_process`——当 `!(info->rotate90 && !(rotate % 90))` 时插入 ffmpeg `rotate` 滤镜（逐字 `"angle", …, "ow", "rotw(%f)", "oh", "roth(%f)"`，并 `MP_INFO(... "Inserting rotation filter.\n")`）。**竖拍素材在到达 vo_null 前已在软件里转正**，截图帧因此应为「转正后」的横竖形状（w/h 互换）。运行时用 `av://lavfi:transpose` 类合成源断言（S6）。

### 2.3 stride 与 alpha（机制面 VERIFIED，取值 UNVERIFIED = spike S3/S4）

- **stride：** `convert_image` 走 `mp_image_alloc` 时 stride = 对齐后行宽（≥ w*4，正数）；短路路径 `mp_image_new_ref` 保留源 stride（可能带 padding，理论上负 stride 只在源帧翻转时出现）。Dart 侧 `ImageDescriptor.raw(rowBytes:)` 要求正数——引擎按契约处理 `stride >= w*4` 并把负 stride 视为 spike 探针项：**S4 实测记录 v0.42.0 bundle 上是否可构造出负 stride；不可构造即在测试中固化为「stride 恒正且 ≥ w*4」的断言。**
- **alpha：** 视频帧转 RGBA 后 alpha 字节的取值没有任何契约保证（ffmpeg rgba 转换通常填 255，但经过某些滤镜/色彩路径不保证）——SUMMARY 红线「强制 alpha = 0xFF」继续成立：引擎在 `mpv_kit_video` 侧写入 `ImmutableBuffer` 前扫一遍 alpha 通道置 `0xFF`（或按 spike S3 实测结果决定是否可跳过；默认做，成本 O(n) 一次遍历）。

### 2.4 HDR / 10-bit（运行时观察 = spike S7，偏色处置延后 THMB-F2）

`convert_image` 不做 tone-mapping；10-bit 源 → rgba 的转换经 sws 直转，高亮/色域映射缺失可能偏色。spike 用 `format=yuv420p10le` 合成源记录偏色事实（数值对照），**不在本阶段修**（THMB-F2 v0.1.10.x）。

## 3. 就绪判据与两种取帧模式（research 问题 1 的核心难点）

**事实基座（VERIFIED）：**
- `vo_wait_frame`（`vo.c:897-904`）：等待 `while (in->frame_queued || in->rendering)` 退出——「有一帧已入队并完成渲染提交」的判据，与时间点无关。
- `MPV_EVENT_SEEK`（client.h:1345）：「Happens when a seek was initiated. Playback stops. Usually it will resume with MPV_EVENT_PLAYBACK_RESTART as soon as the seek is finished.」
- `MPV_EVENT_PLAYBACK_RESTART`（client.h:1352）：「There was a discontinuity of some sort (like a seek), and playback was reinitialized. Usually happens on start of playback and after seeking. **The main purpose is allowing the client to detect when a seek request is finished.**」——**它不保证 VO 已持有目标帧**。
- `screenshot-raw` 结果无 pts（§1.3）。
- 位置语法：`--start` 支持绝对秒与百分比（如 `10%`），absolute 位置默认走 hr-seek 精确 seek（`DOCS/man/options.rst` `--hr-seek` 默认 `absolute`）。

**模式 A（默认建议）：每请求 `loadfile` + `--start=<t>`，两个等价变体（§1.4）。**
变体 (a)：init 已设 `--pause=yes` → 等 `MPV_EVENT_PLAYBACK_RESTART`（首帧解码并已走完输出链的自然信号）→ 截图。变体 (b)（社区 recipe 的原生形态）：`--frames=1 --keep-open=always`（无 pause）→ mpv 自己解码到「目标位置第一帧」即停（`AT_END_OF_FILE` 强制 + keep-open 帧保留 + `seek_to_last_frame` 兜底，playloop.c:914-915,990-1010）→ 等 `MPV_EVENT_END_FILE`（**离散事件，无需推断「就绪」**）→ 截图。两变体共同点：首帧入队前 VO 无旧帧，`vo_wait_frame` 语义恰好够用，**无 stale-frame 窗口（结构上不可能抓到旧帧）**；代价 = 每张缩略图一次 demux open（本地文件典型几十~几百 ms，网络流本阶段本就非默认范围）。百分比时间点（默认比例，Decisions D1）直接用 `--start=10%` 由 mpv 解析（A7 有回退案）。spike S2a 双变体对照后取时延/稳定性更优者定稿。

**模式 B（可选快速路径，spike 证实前不启用）：复用 core + `seek <t> absolute+exact`。**
stale-frame 窗口真实存在：seek 回复/`PLAYBACK_RESTART` 到达时 VO 可能仍持上一位置帧（`vo_wait_frame` 立即返回，因为此刻 `frame_queued=false`）。候选就绪判据（spike S2c 逐一实测）：(a) `PLAYBACK_RESTART` 后轮询 `time-pos >= t`（仍不等价于 VO 换帧）；(b) `MPV_EVENT_VIDEO_RECONFIG`（client.h:17，seek 不触发除非参数变化——仅对换文件有用）；(c) 连续两次 `screenshot-raw` 比较像素差（代价翻倍）。**没有任何客户端可见的「VO 帧时间戳」属性**——这正是 spike 要用逐帧异色源实测出可用判据的原因；判据不可靠则 mode-B 弃用，mode-A 是完备回退（无新依赖、无 isolate）。

**黑帧/首帧问题（ROADMAP 阶段注意）：** 默认时间点比例避免 0 秒（黑帧/片头）；黑帧判定阈值是阶段级待裁定（D4），v0.1.10 只做「默认比例避开」+ 失败态，不做首帧非黑选帧（AF-06 v2+）。

## 4. 选项钉死清单（X3：裸 `Mpv.create`，逐字对照 Player 继承面）

`Mpv.create` 契约（VERIFIED `core/mpv.dart:42-47`）：`factory Mpv.create({String? libraryPath, Map<String, String> options = const {}, bool secureDefaults = true, bool initialize = true})`。`secureDefaults=true` 注入逐字（`mpv.dart:112-119`）：`config=no, load-scripts=no, ytdl=no, input-default-bindings=no, input-vo-keyboard=no, osc=no`——外部代码执行面全关，缩略图引擎直接受益。选项不存在时 `optionNotFound` 容错跳过（`mpv.dart:62-70`），老 bundle 兼容免费获得。

引擎钉死选项集（建议初值，阶段内定稿进测试断言）：

| 选项 | 值 | 理由（对照 Player 继承面） |
|---|---|---|
| `vo` | `null` | Player 默认 `vo=libmpv`（VERIFIED `player/player.dart:122`）会拉起渲染 API 通道——禁 |
| `ao` | `null` | 纯解码，零音频输出 |
| `hwdec` | `no` | Player 默认按平台零拷贝优先 hwdec 列表（player.dart:58-64）；缩略图禁硬解（Out of Scope）+ 免 hw-download 分支（§1.2） |
| `demuxer-max-bytes` / `demuxer-max-back-bytes` | 小预算（建议 128KiB 量级起步，D2 裁定） | Player 保持 400MiB 不变（player.dart:106 注释逐字「unchanged」）；headless core 顶 Working Set < 250 MB 门禁；**生态先例：thumbfast worker 用 `--demuxer-readahead-secs=0 --demuxer-max-bytes=128KiB`**（§6） |
| `pause` | `yes` | mode-A 变体 (a) 装载即暂停（§3） |
| `keep-open` | `always` | 变体 (b) `--frames=1` 终止后帧保留（§1.4 keep-open 帧保留链）；(a) 下兼作 EOF 防护 |
| `access-references` | `no` | options.rst:458-470（逐字）：「Disabling this is helpful if the file is automatically scanned (e.g. thumbnail generation)…will prevent it…also disables ordered chapters, mov reference files, opening of archives」——THMB-01 显式 spike 项 S5 |
| `screenshot-sw` | 不设 | 默认即软件回退路径（vo_null 恒 VO_NOTIMPL，§1.2）；设 `yes` 也无害，由测试钉行为而非选项 |

**解码速度/安静度候选（thumbfast recipe 逐项 mined，§6；采用与否 = D 决策，全部 init 选项、`Mpv.create` 容错免费）：** `vd-lavc-fast=yes`、`vd-lavc-threads=2`、`vd-lavc-skiploopfilter=all`（跳过环路滤波——缩略图质量换解码速度）、`sws-scaler`（fast-bilinear vs 默认 bilinear——spike S1 顺带对比）、`msg-level=all=no` + `terminal=no`（options.rst:5479-5484 逐字「``--terminal=no`` disables any use of the terminal…completely silences any message output」——libmpv 下日志走 log callback，安静度选项防宿主控制台噪声）。`--frames=0`（§1.4）是免费的一次性属性探测原语（读时长/轨道后立即退出），供 mode-A 计算绝对时间点或失败预判（audio-only 提前分流）。

**引擎永不复用播放 core 的子客户端**：`Mpv.createClient`（`mpv.dart:222`）共享 core 级 video_out 与 demuxer（SUMMARY 已引 `client.h:544-548`、`screenshot.c:345-382`）——seek 会 seek 用户的播放，Anti-Pattern 1，禁止。

## 5. 仓库先例与 dart:ui 链（research 问题 4）

| 先例 | 证据 | 对本阶段的输入 |
|---|---|---|
| 同进程双 headless `Mpv` | `test/mpv_test.dart:154` `final mpv2 = Mpv.create(...)` | N 实例引擎与 THMB-08 计数的测试基建现成 |
| 合成视频源 | `test/api_surface_test.dart:13` `const _lavfi = 'av://lavfi:testsrc2=size=320x240:rate=30:duration=2';`（真实 libmpv 上跑通） | spike 逐帧异色源的基础；`rate=1`/逐时间点配色即可断言时间戳 |
| 能力/便捷层切分 | `src/player/anime4k.dart`（mpv_kit 纯 Dart）+ `mpv_kit_video/lib/src/anime4k/`（类型 + 应用面） | `src/thumbnail/` 同构：引擎在 `mpv_kit/lib/src/thumbnail/`，`ui.Image` 面在 `mpv_kit_video/lib/src/thumbnail/` |
| barrel 只增导出 | `lib/mpv_kit.dart:16-34` export 列表 | 新增 `export 'src/thumbnail/…'` = 公共 API 只增的合规面 |
| api_freeze 机制 | `test/api_freeze_test.dart:28-75` `_seams`/`_extensionSeamsPhase32`/`_baseline`（`coreDisposed`/`disposeAsync` 有追加先例） | 引擎新类是新 Type，`_baseline` 零变化（反射只测 Mpv/Player）；`Player.screenshot` 加可选命名参数 = 既有签名零改动 |
| `playlistEvents` 面板 | `player.dart:673` `Stream<MpvPlaylistEvent> get playlistEvents`；`MpvPlaylistEntry` 字段 = `filename/title/current/playing/duration/id`（`models.dart:105-128`） | 便捷层跟随此流编排；缓存键禁用 `id`（裁定）——`filename` + 文件变化判据是键的候选组成（D3） |
| dart:ui 链 | 3.38.0 tag 框架使用 `ui.ImmutableBuffer.fromUint8List`（`git grep 3.38.0 -- .../image_provider.dart:1639,1719`）；本机 sky_engine `ImageDescriptor.raw(buffer, {required width, required height, int? rowBytes, required pixelFormat})` + `descriptor.instantiateCodec(...)`（`D:/flutter/bin/cache/pkg/sky_engine/lib/ui/painting.dart:8983-8989, 2727`） | `MpvScreenshot` → 拷贝进 `Uint8List`（顺带 alpha=0xFF）→ `ImmutableBuffer.fromUint8List` → `ImageDescriptor.raw(rowBytes: stride, pixelFormat: rgba8888)` → `instantiateCodec()`（fallback 分支才传 `targetWidth/targetHeight`）。**3.38.0 下限的引擎侧签名核对是 A2 门**（SUMMARY 曾验证：下限核对用 `git -C D:/flutter show 3.38.0:<path>` 或 CI 矩阵） |
| 禁用的 dart:ui API | SUMMARY：`TargetPixelFormat` 显式参数与 `decodeImageFromPixelsSync` 3.38.0 存在性 UNVERIFIED；`decodeImageFromPixels` 文档自述吞异步错误 | 不用三者；`ImageDescriptor.raw` 链是已证明路径 |

## 6. 外部 sweep（裁定清单，2026-12-13 执行，原文存 `.planning/tmp/thmb-sweep/` 本地不入库）

| # | 来源（状态，日期） | 结论与置信 |
|---|---|---|
| 1 | thumbfast #154（**open**，2025-08-03）「White thumbnail "ERROR! cannot create mpv subprocess"」 | CLAIMED：thumbfast 架构 = mpv `subprocess` **另起独立 mpv 进程**做缩略图；该故障类（子进程 spawn/env）我们的进程内 FFI core 天然不存在。裁定要求的「仅见于搜索摘要」项已补全文 |
| 2 | thumbfast #163（**open**，2026-01-15）「mpv.net v7.1.2 (libmpv 0.41) thumbnail generation fails…white overlay」 | CLAIMED：subprocess 在宿主 env 变化下断裂的具体案例（PATH 传递）；佐证 #154 同类。**学习点：thumbfast 与本引擎同为「独立 headless mpv + vo=null + screenshot-raw」形态，跨宿主的环境脆弱性只在进程模型，不在命令组合** |
| 3 | mpv #17518（**closed/merged 2026-04-17**）「osc: define and add support for "thumbnailer" api」 | CLAIMED：mpv 生态把 thumbfast API 标准化为 `user-data/thumbnailer` 属性协议——方向佐证「缩略图 = 独立 headless 管线」是 mpv 官方生态的收敛形态；与我们的 in-process 变体无冲突 |
| 4 | mpv #11857（**open**，2023-06-29）「Screenshots are scaled for non-square pixel sources」 | CLAIMED：非方像素源截图被缩放的既有上游讨论——与本报告 §2.1 的 dsize（p_w/p_h）机制互相印证；spike S1 对非方像素源加一条观察 |
| 5 | ffmpegthumbnailer README（master，raw 抓取 2026-12-13） | **VERIFIED（主源直读）**：`-t: time to seek to (percentage or absolute time hh:mm:ss) (default: 10%)`——默认取帧比例 10% 是工具界事实惯例，输入 Decisions D1 |
| 6 | thumbfast `thumbfast.lua`（master raw 抓取 2026-12-13，958 行，MPL-2.0——**仅 approach 级阅读，零代码入库**） | **canonical recipe 全貌 mined（worker 子进程的选项形状）**：`--no-config --msg-level=all=no --idle --pause --keep-open=always --really-quiet --no-terminal --load-scripts=no --osc=no --ytdl=no --load-stats-overlay=no --load-osd-console=no --load-auto-profiles=no --no-sub --no-audio --start=<t> --hr-seek=yes|no --demuxer-readahead-secs=0 --demuxer-max-bytes=128KiB --vd-lavc-skiploopfilter=all --vd-lavc-software-fallback=1 --vd-lavc-fast --vd-lavc-threads=2 --hwdec=auto|no --vf=scale=w:h,pad=...,format=bgra --sws-scaler=fast-bilinear --video-rotate=<rot>`；HDR 分支在 vf 链加 `zscale=transfer=linear,…,tonemap=…,zscale=transfer=bt709`（THMB-F2 的生态解法即 vf 级 tone-map）。**关键机制差异：thumbfast 的抓帧出口不是 screenshot-raw，而是编码模式**（`--ovc=rawvideo --of=image2 --ofopts=update=1 --o=<file>`——mpv 自身把帧编码进 image2 文件流，宿主脚本经 `--input-ipc-server` socket seek 后读文件）。两条出口并存：编码模式适合其「常驻 worker + 预览条连续刷新」形态；本引擎裁定已定 `screenshot-raw`（单帧、内存返回、无文件面）——其选项形状（demuxer 预算、vd-lavc 提速族、hr-seek、安静度）全部可平移 |
| 7 | mpv #11640「Fully hardware-accelerated thumbnail api support」（closed 2023-04-29） | **抓取被 rate limit 拒（2026-12-13，API 配额）**——仅标题级 CLAIMED，正文未读；与 #17518（closed 2026-04-17，thumbnailer api 已标准化）方向一致：上游从「hw-accel thumbnail api」诉求收敛到「thumbfast 式协议」。不阻塞；正文若需可凭 keyring token 在执行期补抓 |
| 8 | mpv 时间轴缩略图需求史：#6919（closed 2019-09-09）、#3940（closed 2016-12-25） | 标题级 CLAIMED（同轮检索命中，正文未读）——mpv 社区对缩略图预览的需求自 2016 持续存在并最终以 thumbfast/osc api 形态收口；需求侧背景，不产生本阶段约束 |

**Flutter 插件 API 形状对照（secondary，仅人体工学比较——standing input 逐字形状，MIT 已确认）：**

| `flutter_video_thumbnail_plus`（API 形状） | 本引擎对应物 | 关系 |
|---|---|---|
| 静态 `thumbnailFile/thumbnailData({video, headers, thumbnailPath, imageFormat: png\|jpg\|webp, maxHeight/maxWidth (0=unbounded), timeMs, quality=10})` | `ThumbnailEngine.fetch({source, time, box})` → `MpvThumbnailResult`（像素不落盘；`quality` 无对应——raw 像素无编码步骤） | 人体工学参考：目标尺寸/时间点/失败语义三个参数面一致 |
| `String?` / `Uint8List?` **null-on-failure** | `MpvThumbnailFailure` 类型化失败态（`reason` 枚举，D9） | 采纳其「失败不抛」取向，但比 null 更可诊断（六类原因可观测） |
| 4 平台各一份原生 retriever（MediaMetadataRetriever / AVAssetImageGenerator / MF+WIC，webp 在 Windows 回退 PNG） | 一个 libmpv headless 引擎，零平台代码 | 结构免除：无 per-platform 面，无格式回退表（rgba 恒定） |
| `headers` 参数（网络流取图） | 无对应（默认不对网络流取图，Out of Scope） | 不采纳 |

**Jellyfin / Plex 选帧惯例**：裁定清单内、本轮未取证（省到 §Open Questions Q5）——默认比例已有 ffmpegthumbnailer 10% 主源，不阻塞 D1。

## Spike 设计（THMB-01，阶段第一个目标；结论逐条固化为 `thumbnail_test.dart` 测试）

**载体：** `packages/mpv_kit/test/thumbnail_spike_test.dart`（spike 期）→ 结论固化后收敛为 `test/thumbnail_test.dart`；真实 libmpv（`MPV_KIT_LIBMPV_PATH` 惯例），`dart test` 本机 Windows + 三平台 CI（native-verify 覆盖跑自动携带，§Validation）。合成源全部 `av://lavfi:...`（仓库先例 api_surface_test.dart:13）。

| # | 命题 | 方法（可执行） | 通过判据 / 失败去向 |
|---|---|---|---|
| S1 | `vf=scale` 在 `vo=null` 下作用于 `screenshot-raw` 帧 | headless core 钉 §4 选项；load `av://lavfi:testsrc2=size=640x360:rate=1:duration=4`（pause）+ `--start=2`；设 `vf=scale=w=160:h=90`；`screenshot-raw video rgba` | 结果 `w==160 && h==90` → **主分支成立**；若 `w==640`（vf 未作用）→ **回退分支**：全尺寸 `rgba` + `instantiateCodec(targetWidth:, targetHeight:)`，走裁定记录（ROADMAP SC1），管线其余不变（无 isolate 仍成立：解码帧在 mpv 内、拷贝发生在 Dart） |
| S2a | mode-A 就绪判据（两个变体） | `rate=1` 源逐秒异色（testsrc2 每秒图案可辨识；或 lavfi `gradients=n=4:duration=4`）；**变体 (a)** `--start=<t> --pause=yes` + 等 `PLAYBACK_RESTART` → screenshot；**变体 (b)** `--start=<t> --frames=1 --keep-open=always` + 等 `MPV_EVENT_END_FILE` → screenshot（§1.4 keep-open 帧保留链）→ 像素哈希比对第 t 秒期望色 | 每 t ∈ {1,2,3} 两变体各自像素匹配 → 取时延/稳定性更优者为 mode-A 默认形态固化为测试；两变体均为 mpv 原生语义（变体 b 是社区 recipe 的原生形态） |
| S2c | mode-B（seek 复用）就绪判据 + hr-seek 对照 | 同源 load `--start=0`；`seek 2 absolute+exact`（`--hr-seek` 默认 absolute=精确）；分别测：(a) `PLAYBACK_RESTART` 后立即截图；(b) + `time-pos>=t` 轮询；(c) 连续两次截图像素差；thumbfast 用 `--hr-seek=no`（关键帧快 seek）换预览时延——记录精确/关键帧两档的抓帧正确率差 | 记录各判据命中率（本机 + CI 三平台）；**全不可靠 → mode-B 弃用**（mode-A 完备）；可靠者 + hr-seek 档位固化为快速路径测试 |
| S3 | `rgba` alpha 字节 | S1 结果 data 平面按 stride 扫描 alpha 通道（每 4 字节第 4 位） | 记录分布（预期 0xFF）；无论结果，便捷层默认强制 0xFF 后再入 `ImmutableBuffer`（红线不赌） |
| S4 | stride 形状 | 断言 `stride >= w*4 && stride > 0`；另对 `transpose`/翻转类源探针负 stride 可构造性 | 可构造 → 引擎拒绝该失败态；不可构造 → 「stride 恒正 ≥ w*4」固化为断言 |
| S5 | `--access-references=no` | 构造引用型输入（.m3u 指向本地第二文件 + 观察是否加载引用项；或 mov reference 文件）；选项 on/off 对照 | on=加载引用、off=不加载 → 固化为测试；网络 URL 变体**不实测**（Out of Scope 默认不对网络流取图；本地引用足以证明语义） |
| S6 | 竖拍旋转 | lavfi 链 `testsrc2=...,transpose=1`（元数据旋转不可经 lavfi 注入时用转置源 + 对照说明）；截图 w/h 应互换 | w/h 互换 + 内容转正 → 固化；不符 → 记录事实、引擎按实际行为适配（仍无 isolate） |
| S7 | HDR/10-bit 偏色 | `av://lavfi:testsrc2=...,format=yuv420p10le` 截图 rgba，与 8-bit 同帧像素对照 | 偏色事实记录（数值）→ THMB-F2 延后依据；不阻塞 |
| S8 | `screenshot-raw` 第三参 `rgba` 在 v0.42.0 bundle 可用 | S1 已隐式覆盖（SUMMARY 的旧 UNVERIFIED 项） | 命令成功即闭项 |
| S9 | 数值护栏（回退分支专用） | 若 S1 走回退：640x360 全尺寸帧 → `instantiateCodec(targetWidth:)` 解码路径的峰值增量（Windows 真机 Working Set 采样） | 增量 < 预算（D2）→ 回退分支可行；否则停下汇报（Showstopper 候选，交用户裁定） |
| S10 | **越界时间点收敛（兼容包络 (d)，P0）** | 4s lavfi 源，请求 `--start=60 --frames=1 --keep-open=always`（越界 15 倍）：记录 END_FILE 原因、截图是否返回（null？末帧？）；对照 `duration` 属性预读（loadfile 后 FILE_LOADED 时点）+ 钳制 `min(t, dur−0.5s)` 路径 | 记录 mpv 真实行为；**引擎无论 S10 结果如何都吸收钳制（D11）**——app 零越界分支；若 keep-open 末帧保底成立则钳制仅作快速失败优化 |
| S11 | **JPEG 字节中继（兼容包络 (a)，P0）** | `setOptionString('screenshot-jpeg-quality','85')`（运行时选项名可写性验证）→ `screenshot-to-file <systemTemp>/x.jpg` → 读字节 → 删除 → 重复 5 次零残留 | JPEG 字节非空、JPEG 魔数（FF D8）+ 尾标（FF D9）校验、尺寸 ≤ 包络断言；选项名若运行时不可写则改 init 时注入（记录）；临时文件零残留断言 |
| S12 | **损坏文件 null（兼容包络 (e)，P0）** | 截断的假 mp4 字节文件 → mode-A loadfile → 失败态 | `MpvThumbnailFailure`（corrupt 类）→ 门面 null；零抛出、零临时文件残留 |
| S13 | **系统缩略图 parity（Windows 真执行；Linux/macOS designed-for-hosted pending）** | 同一测试片经本引擎 vs Windows Shell 同一 handler（PowerShell `IShellItemImageFactory::GetThumbnail` 256 档 → PNG）；逐 parity 字段（非黑/转正/宽高比/伪影/range 端点）记录 + side-by-side artifact 存 `evidence/parity-windows/`（本地不入库） | 逐字段 pass/fail 表 + 拼图；字段级 fail → 缺陷处置进计划，观感差异记录后交用户裁定（详见 §System-thumbnail parity） |

**spike 产出门（SC1）：** 上表每行一条结论 + 固化测试；`vf=scale` 证伪 ≠ 阶段失败（回退分支是路线图钦定路径）；「非 isolate 不可」= 停下汇报（用户裁定，里程碑 Showstoppers）。

## mpv 原生机制映射（PRIMARY：每条需求 → mpv 命令/属性/选项 + vendored file:line）

> 主参照 = vendored mpv v0.42.0（钉住的 bundle 就是引擎能做什么的 ground truth）。Flutter 插件 API 形状只作人体工学对照（§6 表，secondary）。

| 需求 | mpv 原生机制（命令/属性/选项） | vendored 证据（file:line） | 本引擎用法 |
|---|---|---|---|
| THMB-01 抓帧可行性 | `screenshot-raw <flags> <format>`；`vo=null` 软件回退链 | `command.c:7884-7898`（参数表）；`screenshot.c:345-377`（config_ok 守卫 → `vo_wait_frame` → VOCTRL 失败 → "Falling back to software screenshot." → `vo_get_current_frame`）；`vo_null.c:57-92`（reconfig/query_format 恒可 + control 缺省 VO_NOTIMPL）；`vo.c:618,1467-1476` | headless core 上的唯一抓帧出口；结果五键 `w/h/stride/format/data`（screenshot.c:570-580），无 pts |
| THMB-02 引擎宿主 | `mpv_create` + init 选项族（`vo/ao/hwdec/demuxer-max-bytes/keep-open/access-references/pause/frames`…） | client API 契约 `include/mpv/client.h`；`Mpv.create` 绑定 `mpv_initialize`/`mpv_set_option_string`（bindings.dart:496,:552） | 每 worker 一个 `Mpv.create(secureDefaults: true)`；零新绑定（§1.5 绑定清单） |
| THMB-03 mpv 内缩放 | `vf=scale=w=<W>:h=<H>`（lavfi 桥 → libavfilter scale，sws 后端）；`--sws-scaler` 质量档；`screenshot-raw` 内建 `convert_image`（dsize 归一 + `mp_sws_scale`） | `video/filter/` 无 vf_scale.c（目录清单）；`filters/user_filters.c:148-156,144`（mp_create_user_filter → vf_obj_list → lavfi bridge）；`screenshot.c:424-458`（convert_image）；`mp_image.c:785-801`（dsize） | fit-in-box 数学在 Dart，精确 w:h 传给 `vf=scale`；回退分支 = 全尺寸 rgba + `instantiateCodec(targetWidth:,targetHeight:)` |
| THMB-04 缓存 | mpv 侧零机制——纯 Dart 面（mpv 只产出像素） | — | `LinkedHashMap` 字节 LRU + 在途去重 + 文件变化失效（mtime/size） |
| THMB-05 并发/取消 | worker core 数与 `Mpv.dispose`/`disposeAsync` 拆除契约 | `core/mpv.dart:262-271,301-432,447-467`（Phase 32 落地现行）；`include/mpv/client.h`（wakeup callback 语义） | 并发默认 1（X5）；超时/取消是 Dart 队列面，core 拆除走既有契约 |
| THMB-06 失败隔离 | mpv 命令失败面（`loadfile` 错误、`screenshot-raw` 返回 `cmd->success=false` → 节点为空）+ 属性探测 `--frames=0`（装载即退，音频轨/视频轨判据） | `screenshot.c:567-570`（`if (!img) { cmd->success = false; return; }`）；`options.rst:1864-1869`（frames=0 逐字）；`loadfile.c:2075-2079` | 每条目 try→typed 失败；`--frames=0` 预判 audio-only（`track-list` 属性亦可，零解码成本） |
| THMB-07 像素 → UI | （mpv 侧无）`screenshot-raw` 的 `MPV_FORMAT_BYTE_ARRAY` 是唯一像素载体 | `screenshot.c:580-588`（byte array 构造 + talloc_steal） | `ImmutableBuffer.fromUint8List → ImageDescriptor.raw(rowBytes:, rgba8888) → instantiateCodec()`（§5 dart:ui 链） |
| THMB-08 实例归零 | `mpv_terminate_destroy`（经 Phase 32 `disposeAsync` 有界契约）；`mpv_set_wakeup_callback(ctx,NULL,NULL)` 序言 | bindings.dart:502；`core/mpv.dart` 拆除契约 | 引擎 `dispose()` 逐 core `disposeAsync` + `coreDisposed` 有界等待（33 D3-ADDENDUM 先例） |
| THMB-09 逐项实测 | `screenshot-raw`（显式 `video`+`rgba`）、`--start`、`seek absolute+exact`、`--access-references=no`、`--frames`/`--keep-open` | §1.1/§1.4/§3 全链；`options.rst:458-470`（access-references 逐字）、`:1864-1871`（frames 逐字） | spike S1-S12 逐项在真实 bundle 三平台固化 |
| THMB-10 screenshot format | `screenshot-raw` 第二参 `{bgr0,bgra,rgba,rgba64}`（默认 bgr0）；`bgr0` 填充字节未定义 | `command.c:7893-7897`（format 表逐字） | `Player.screenshot({format})` 只增可选参数 + 文档修正 |

**mpv 原生「one-shot decode」配方（grounded，非发明）：** `mpv --no-config` 等效（`secureDefaults` 已给 config=no）+ `vo=null ao=null hwdec=no --start=<t> --frames=1 --keep-open=always`（§1.4 终止/保留链）→ END_FILE → `screenshot-raw video rgba` → `stop`。thumbfast 同形（§6 #6：`--start --hr-seek --keep-open=always --idle --pause`），差别只在出口（编码模式 vs screenshot-raw）与进程形态（子进程 vs 进程内 FFI core）。

## 兼容包络（P0 验收栏）：flutter_video_thumbnail_plus 直接替换

**验收栏（steering 2026-12-13）：** 下游 app 移除 `flutter_video_thumbnail_plus` 后，缩略图经「简单适配」必须继续工作。包络 = 下游唯一调用面（`D:\simple_player_flutter\lib\kernel\services\windows_thumbnail_provider.dart`，Windows-only provider）：

```dart
// 下游全部缩略图调用（单文件、单调用——完整兼容面）
FlutterVideoThumbnailPlus.thumbnailData(
  video: filePath, imageFormat: ImageFormat.jpeg,
  maxWidth: 320, maxHeight: 320, timeMs: 1000, quality: 85,
) // → Future<Uint8List?>；app 包 try/on Exception → null
```

**逐参数映射（mpv 原生机制为准）：**

| 下游参数/语义 | mpv 原生机制 | vendored 证据 | 适配点归属 |
|---|---|---|---|
| (a) `imageFormat: jpeg` + `quality: 85` → JPEG 字节 | `screenshot-to-file <tmp>.jpg`：扩展名选格式（`image_writer_format_from_ext(mp_get_ext(...))` 覆盖 `screenshot-format`）+ `--screenshot-jpeg-quality=85`（libjpeg 编码内建） | `screenshot.c:488-492`（ext 覆盖逐字：`int format = image_writer_format_from_ext(mp_get_ext(bstr0(filename))); if (format) opts.format = format;`）；`video/image_writer.c:35`（`#include <jpeglib.h>`——vendored 构建内建 JPEG）、`:53-82`（formats 表 jpg/jpeg/png/webp/jxl/avif；默认 `jpeg_quality=90`）、`:86-103`（`jpeg-quality` OPT_INT 0-100） | **引擎吸收**：兼容门面内部走 screenshot-to-file 临时文件中继（§bytes relay），JPEG 由 mpv 写，零新依赖（libjpeg 在 bundle 内） |
| (b) `maxWidth/maxHeight: 320` → 最长边 ≤320 保宽高比 | `vf=scale=w=<W>:h=<H>`（Dart 算 fit-in-box，最长边=320）或回退分支 `instantiateCodec(targetWidth:,targetHeight:)` | §2.1 / §1.5（lavfi 桥） | 引擎吸收（fit-in-box 数学在 Dart 侧，两分支共用） |
| (c) `timeMs: 1000` → seek 后抓帧（避黑首帧） | mode-A `--start=<t>`（变体 a/b，§1.4）；每请求时间点经 `file-local-options/start`（RW）写入常驻 core，无需重建实例 | `DOCS/man/input.rst:4230-4251`（`options/<name>` RW、`file-local-options/<name>` RW 逐字行 :4240-4241）；`options/options.c:608`（`{"start", OPT_REL_TIME(play_start)}` 无 init-only 锁） | 引擎吸收（默认时间点 1000ms 与下游一致；D1 的比例模式仅作为引擎自身的默认值语义并存——见 D11） |
| (d) 超时长视频收敛到末帧（Media Foundation 行为，app 依赖） | `--start` 越过 EOF 的行为 = spike S10 实测；机制候选：越界 start → `AT_END_OF_FILE`（`--frames=1`）+ keep-open `seek_to_last_frame`（playloop.c:998-1000）保底末帧；防御性回退 = 先读 `duration` 属性再钳制 `t = min(timeMs, duration−ε)` | `playloop.c:990-1010`（keep-open 帧保留链）；`--frames=0` 零解码装载（options.rst:1867-1869）供时长预读 | **引擎吸收钳制**（D11）：app 不写任何越界分支 |
| (e) 失败 → null（永不穿透 UI） | `cmd->success=false` → 空/无节点（screenshot.c:567-570）；引擎侧一切失败 → 类型化失败态，兼容门面转 `null` | §1.3 / THMB-02 裁定（永不抛） | 引擎吸收（与 2026-12-04 裁定逐字同向） |

**App 侧简化红利（如实记录，属下游适配说明）：** 下游的 `mfplat.dll` delay-load 探针（`isMediaFoundationAvailable`）存在**仅因**该插件依赖 Windows Media Foundation——mpv 自带全部解码器（bundle 内 ffmpeg），无 MF 依赖，该守卫在替换后成为死代码（app 侧可删，非本阶段工作）。下游磁盘缓存（`ThumbnailDiskCache`）位于 provider **之上**（I7 边界）——引擎保持 cache-free 于磁盘面（裁定：不做磁盘缓存），两层职责不变。

**bytes relay 设计（screenshot-to-file → 字节，零新依赖）：**
1. 临时目录：`Directory.systemTemp`（dart:io——`packages/mpv_kit/lib/src/ffi/library.dart:6` 已 import，无 path_provider）。
2. 每请求唯一文件名（时间戳+计数+pid 组合），写 `.jpg`/`.png`/`.webp` 后缀（后缀即格式选择，§ext 覆盖）。
3. 引擎读全字节 → 立即删除（`try/finally` 覆盖——THMB-08 四路径下临时文件零残留，计数口一并断言）。
4. 质量参数直达 `--screenshot-jpeg-quality`（jpeg）/`--screenshot-webp-quality`（webp，image_writer.c:93）；png 无质量参数（`--screenshot-png-compression` 是压缩率）——门面按格式分派。
5. 失败语义：写文件/读字节任何失败 → 类型化失败态（门面转 null）。

**API 形状提案（「简单适配」= 签名近似 + 语义等同；D10 裁定）：**

```dart
// mpv_kit 兼容门面（签名近似 flutter_video_thumbnail_plus，机械替换的落点）
Future<Uint8List?> thumbnailData({
  required String video,        // ← 下游 video: filePath
  int? maxWidth,                // ← fit-in-box 最长边约束（0/unset = 不缩）
  int? maxHeight,
  int timeMs = 1000,            // ← 默认与下游调用一致（避黑首帧）
  int quality = 85,             // ← jpeg/webp 直达 mpv 质量选项
  ThumbnailFormat format = ThumbnailFormat.jpeg, // jpeg|png|webp
}); // 永不抛；失败 → null（类型化失败态在引擎核心 API 上可观测）

// mpv_kit 引擎核心 API（裁定形态，不变）：URI+时间点+目标尺寸 → MpvScreenshot（rgba）
```

双出口关系：核心 API（`MpvScreenshot` rgba 像素，内存返回，THMB-02 裁定本体）供 `mpv_kit_video` 的 `ui.Image` 层；兼容门面（编码字节）供 app 直接替换，内部复用同一 worker/mode-A 管线，仅出口改 `screenshot-to-file` 中继。**spike 与验收按包络聚焦：jpeg ≤320 @1s + 越界收敛 + 损坏文件 null，不放大面。**

### System Architecture Diagram

```
app（example PlaylistSection / 应用列表页）
│  构造零副作用，start() 才启动（裁定）
▼
mpv_kit_video：MpvThumbnails（便捷层，src/thumbnail/）
│  1. 跟随 player.playlistEvents（按需 + 整表预生成编排）
│  2. 优先级入队：可见区按需 > 光标附近 > 其余
│  3. 进度流 {completed, total, failed}（取消不计入 completed）
│  4. MpvScreenshot → 拷贝+alpha=0xFF → ImmutableBuffer
│     → ImageDescriptor.raw(rowBytes: stride, rgba8888) → instantiateCodec()
│     → ui.Image → ImageProvider / widget（ImageCache 兜底 LRU）
│（dart:ui 只在此包；纯展示，永不抛——失败走类型化状态）
▼
mpv_kit：ThumbnailEngine（src/thumbnail/，纯 Dart，无 Flutter import）
│  1. 键去重（同键在途复用同一 Future）
│  2. 并发信号量（默认 1，可配）+ 单 FIFO 优先级队列 + 取消/超时
│  3. ThumbnailCache：字节预算 LRU（LinkedHashMap）+ mtime/size 失效
│  4. 取帧：mode-A loadfile+--start+pause → PLAYBACK_RESTART
│     → screenshot-raw video rgba → stop；（mode-B seek 复用，spike 后定）
│  5. 永不抛：一切失败 → MpvThumbnailFailure（reason 枚举）
│  6. dispose()：关闭 N 个 headless core（disposeAsync + coreDisposed
│     有界等待——Phase 32 契约；33 的 _createLeaseBoundUs 先例）
▼
libmpv（vendored v0.42.0）：每 worker 一个 headless core
   Mpv.create(secureDefaults) + {vo=null, ao=null, hwdec=no,
   demuxer-max-bytes=小, keep-open=yes, access-references=no}
   → vf=scale → vo_null（config_ok=1）→ screenshot_get 软件回退
   → vo_get_current_frame（vf 链后）→ convert_image（dsize+rgba）
   → mpv_byte_array {w,h,stride,format,data}
   ⟂ 保护面：RenderBackend/纹理/播放 core —— 全程不触碰
```

### Recommended Project Structure

```
packages/mpv_kit/
├── lib/src/thumbnail/
│   ├── thumbnail_engine.dart    # ThumbnailEngine：队列/并发/取消/超时/mode-A
│   ├── thumbnail_cache.dart     # 字节 LRU + 在途去重 + 文件变化失效
│   ├── thumbnail_compat.dart    # 兼容门面 thumbnailData（D10：screenshot-to-file 中继 → Uint8List?）
│   └── thumbnail_models.dart    # 请求/失败态/进度（MpvThumbnailFailure 等）
├── lib/mpv_kit.dart             # + export 行（只增）
└── test/
    ├── thumbnail_test.dart      # 真实 libmpv（spike 结论固化处）
    └── thumbnail_cache_test.dart# 纯 Dart 单测（LRU/去重/失效，无 libmpv）
packages/mpv_kit_video/
├── lib/src/thumbnail/
│   ├── mpv_thumbnails.dart      # 便捷层门面：playlistEvents 编排 + start()
│   ├── thumbnail_image.dart     # MpvScreenshot → ui.Image（alpha/stride 处理）
│   ├── thumbnail_provider.dart  # ImageProvider（loadImage 覆写）
│   └── thumbnail_widget.dart    # 现成 widget（加载/就绪/失败三态）
└── test/thumbnail_video_test.dart # flutter_test（假引擎注入，无 libmpv 强制）
example/lib/debug_playback_sections.dart  # PlaylistSection 接入（THMB-09）
```

**Pattern 1: mode-A 取帧回合（引擎核心循环）**
```dart
// 骨架：每张缩略图一个回合；worker core 常驻复用，文件不复用
await _core.commandAsync(['loadfile', uri, 'replace']);  // init 选项已含 --start/--pause
await _firstPlaybackRestart(_core);                      // §3 mode-A 判据（spike S2a 固化）
final shot = MpvScreenshot.fromNode(
    await _core.commandAsync(['screenshot-raw', 'video', 'rgba']).result);
await _core.commandAsync(['stop']);                      // 卸载释放 demuxer
// shot == null / 异常 / 超时 → MpvThumbnailFailure（永不抛）
```

**Pattern 2: 字节 LRU + 在途去重（纯 Dart，mpv_kit 内）**
```dart
final _lru = LinkedHashMap<String, _Entry>();            // 迭代序 = LRU 序
int _bytes = 0;
_Entry? _get(String k) { final e = _lru.remove(k); if (e != null) _lru[k] = e; return e; }
void _put(String k, MpvScreenshot s) { /* 超预算则 from first 逐出；bytes += s.data.length */ }
Future<MpvScreenshot> _fetch(String k) =>
    _inFlight.putIfAbsent(k, () => _decodeAndCache(k));  // 同键去重；完成后落 _inFlight.remove
```

**Anti-Patterns to Avoid**
- **用播放 `Player` 或 `createClient` 子客户端取帧**——共享 video_out/demuxer，seek 会 seek 用户播放（Anti-Pattern 1，裁定钉死裸 `Mpv.create`）。
- **thumbfast 式子进程**（#154/#163 的故障类）——进程内 FFI core 零 env 依赖。
- **全分辨率帧跨 FFI 再缩**（X4 提级 P1 的原因）——缩放必须发生在 mpv 内（vf=scale 主分支）或 `instantiateCodec(targetWidth:)`（回退分支），绝不手写像素缩放。
- **`packages/*` 内 isolate / compute**——里程碑红线；停下汇报而非破约束。
- **static 单例引擎**——热重启 static 归零而 core 存活；app 持有 + `dispose()` 显式关闭。
- **缓存键含 `MpvPlaylistEntry.id`**——不透明、仅实例内有效（裁定 + X6）。

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| 解码 + 缩放 + 格式转换 | Dart 像素循环 / 自写 swizzle 缩放 | libmpv `vf=scale` + `screenshot-raw` 内建 `convert_image`（sws） | sws 二十年边界处理；mpv 内缩放是内存门禁的 P1 对策 |
| 原始像素 → `ui.Image` | PNG/JPEG 编码再走 `ImageDescriptor.encoded`、`decodeImageFromPixels` | `ImmutableBuffer.fromUint8List` → `ImageDescriptor.raw(rowBytes:, rgba8888)` → `instantiateCodec()` | raw 路径零编解码损耗；`decodeImageFromPixels` 文档自述吞异步错误；PNG 编码纯属倒退 |
| 图像内存缓存兜底 | 在便捷层重写第二套字节 LRU | mpv_kit 引擎 LRU（唯一真值）+ Flutter `ImageCache` 自然兜底 | 两套 LRU 会互相漂移；引擎层缓存是需求本体（THMB-04），ImageCache 只是 UI 层附赠 |
| 同步/互斥/取消原语 | 定制锁、布尔散落 | 单 FIFO 队列 + `SynchronousFuture`/`Completer` 记账 + `SplayTreeMap` 优先级带（纯 Dart） | 与 33 lease 教训同形：互斥状态必须单一归属 |
| core 拆除 | 每实例自写超时/弃置逻辑 | Phase 32 `disposeAsync` + `coreDisposed`（有界等待契约，`mpv.dart:301-432,447-456`） | THMB-08 的四路径归零直接复用已验收契约 |
| 时间点定位 | 手算字节偏移 / 两段式 seek（AF-09 不做） | `--start=<t|%>`（mpv hr-seek 精确语义） | mpv 已实现精确 seek；两段式 seek 被裁定不做 |

**Key insight:** 这个阶段的「发明面」几乎为零——解码/缩放/转换/seek 都是 libmpv 现役能力，像素→Image 是 Flutter 现役 API，拆除契约是 Phase 32 现役代码。真正的工程量在**编排可靠性**：就绪判据（spike）、失败分类的完备性（六类失败源）、以及 N 实例下的内存纪律。

## Common Pitfalls

| # | 陷阱 | 会出什么问题 | 怎么避免 / 早期信号 |
|---|---|---|---|
| 1 | `screenshot-raw` 不显式传 `video` + `rgba` | 默认 `flags=2`（subtitles）+ `format=0`（bgr0）：抓到带字幕帧、`bgr0` 填充字节 X 未定义（不能当预乘 BGRA 用——THMB-10 文档修正的本体） | 两参数每次显式传（§1.1 逐字表）；测试断言 `format=='rgba'` |
| 2 | mode-B 就绪判据想当然（`PLAYBACK_RESTART` = 帧已换） | 抓到 seek 前旧帧 → 缩略图错位且稳定复现率低（时序性 flake） | mode-A 默认（结构性无旧帧）；mode-B 只在 S2c 实测可靠后启用；测试用逐帧异色源断言 |
| 3 | `Player` 选项包继承（X3） | headless core 拉起 `vo=libmpv` 渲染通道、400MiB demuxer、平台 hwdec → Working Set 击穿 250 MB 门禁 | 裸 `Mpv.create` + §4 选项集 + 测试钉住（创建后读回 `vo`/`demuxer-max-bytes` 断言） |
| 4 | alpha 字节赌 0xFF | 半透明缩略图（黑块/穿透） | 默认强制 0xFF（成本一次遍历）；S3 记录实测分布供未来优化 |
| 5 | stride 当 `w*4` 用 | 行错位/花屏（padding 帧或异常帧） | 一律按 `stride` 逐行拷贝；`stride >= w*4 && >0` 断言；负 stride = spike S4 探针 |
| 6 | 并发 > 1 起步 | N core × 线程组 + demuxer → 峰值/丢帧超标（X5 裁定默认 1 的原因） | 默认 1；提并发必须附 Windows 真机前后数值（THMB-03 验收形态） |
| 7 | 单条失败打崩整表预生成 | audio-only/图片/DRM/损坏条目抛异常 → 预生成中断 | 每条目隔离 try→`MpvThumbnailFailure`；进度流 `{completed,total,failed}` 继续（THMB-06）；永不抛是引擎契约 |
| 8 | 取消/超时的条目计入 completed | 进度流提前 100% 或永不 100% | 状态机区分 done/failed/cancelled；cancelled 只减 total 口径写入测试（Pitfall 与 TS-09 对齐：取消不计入完成） |
| 9 | 引擎 dispose 不等 core 消失 | N 个 `terminate_destroy` 在平台线程叠加阻塞（C-#5 债务放大形态）；四路径存活计数 > 0 | 复用 `disposeAsync`/`coreDisposed` 有界等待（33 D3-ADDENDUM 的 `_createLeaseBoundUs` 形态）；THMB-08 四路径计数测试 |
| 10 | 便捷层在构造时启动引擎/订阅 | 构造副作用 + 热重启孤儿风险（裁定：构造零副作用、`start()` 才启动） | 门面 `start()` 内惰性建 worker + 订阅 `playlistEvents`；`dispose()` 退订并关引擎 |
| 11 | `ui.Image` 在 `Image.dispose` 前 widget 树重建泄漏 | 内存缓外泄漏 | `ImageProvider` 标准生命周期（Flutter `ImageCache` 管 evict）；引擎 LRU 驱逐时 evict 对应 provider 键 |
| 12 | `access-references` 忘设 | 缩略图扫描 playlist 文件时拉起网络 URL（与 Out of Scope「默认不对网络流取图」相撞） | §4 选项集钉死 + S5 固化测试 |
| 13 | 下限 Flutter API 赌本机 3.50 行为 | 3.38.0 下限上 `ImageDescriptor.raw` 形状漂移 → CI 红 | A2 门：planner 在计划里写下限核对步骤（`git -C D:/flutter show 3.38.0:<path>` 或 CI 矩阵）；只用 SUMMARY 已证明的 API 面 |

## Decisions Needed（供 planner；裁定名建议 `checkpoint:decision`）

| # | 决策 | 裁定者 | 选项与依据 |
|---|---|---|---|
| D1 | 默认时间点比例 | planner（阶段级待裁定清单逐字） | `--start=10%`（ffmpegthumbnailer 默认 10%，VERIFIED 主源）为建议；拒绝 0 秒黑帧；百分比由 mpv 解析 |
| D2 | 缓存字节预算与 demuxer 预算 | planner | 建议 64 MiB LRU 预算 / 32 MiB demuxer-max-bytes 初值，Windows 真机峰值数值回填后定稿（250 MB 门禁内） |
| D3 | 缓存键组成（X6 三案归一） | planner | 建议：规范化 source 字符串 + 时间桶（模式定稿）+ 目标尺寸 + 本地文件（size,mtime）失效判据；排除 `MpvPlaylistEntry.id`（裁定）；非文件 URI 无失效判据（文档化） |
| D4 | 黑帧判定阈值 | planner | v0.1.10 建议「不做黑帧检测，默认比例避开」；阈值字段预留在失败态/选项（AF-06 v2+） |
| D5 | API 命名 | planner（两种叫法待统一） | 引擎 `ThumbnailEngine`（ARCHITECTURE 案）+ 便捷层 `MpvThumbnails`（FEATURES 案）；`PlaylistThumbnails` 若选需在 doc 注明与 FEATURES 的对应 |
| D6 | worker 宿主形态 | planner | 建议**单常驻 headless core**（懒创建、空闲超时自毁、并发 1 天然串行）+ 每回合 loadfile/stop；多 core 池仅在并发可配 > 1 时按需建 |
| D7 | mode-B（seek 复用）去留 | planner（依 spike S2c） | 默认不做；S2c 全平台可靠才启用为同文件快速路径 |
| D8 | `Player.screenshot({MpvScreenshotFormat format})` 参数形状 | planner | enum（`bgr0/bgra/rgba/rgba64`，command.c 逐字词汇）vs String；建议 enum + 默认保持现行为（video/bgr0 → 只增不破）；api_freeze `_baseline` 只增登记 |
| D9 | `MpvThumbnailFailure.reason` 分类枚举 | planner | 建议枚举覆盖 THMB-06 六类：audioOnly / noVideoTrack / unsupportedContent(图片) / networkStream(非默认拒绝) / seekFailure / corruptOrDrm（外加 timeout/cancelled/disposed）——null-vs-typed 学习映射（§6 #6） |
| D10 | 兼容门面 API 形状（P0 验收栏） | planner | 建议签名近似 `thumbnailData({video, maxWidth, maxHeight, timeMs=1000, quality=85, format}) → Future<Uint8List?>`（§兼容包络提案）——「签名近似 + 语义等同」使 app 替换为机械包装层改动；命名可按包内惯例微调（如 `MpvThumbnails.thumbnailData`），参数词汇保持逐字对应 |
| D11 | 越界时间点钳制归属与默认时间点 | planner | 建议：引擎一律钳制 `t = min(timeMs, duration−ε)`（S10 实测 + `duration` 预读，ε≈0.5s 或半帧）——app 零越界分支；引擎自身默认值（THMB 规则 = 默认时间点比例 D1 的 10%）与兼容门面默认（timeMs=1000，对齐下游）并存于两层 API |

## Open Questions

| # | 问题 | 状态 | 说明 |
|---|---|---|---|
| 1 | `vf=scale` 运行时确认（S1） | UNVERIFIED（= spike 主命题） | 机制链路已源码钉死（§1.2）；证伪即回退分支，非阻塞 |
| 2 | mode-A 的 `PLAYBACK_RESTART` 是否在所有平台上先于/伴随首帧入队 | UNVERIFIED（S2a） | 机制上 `vo_wait_frame` 兜底「未入队则等待」；S2a 断言内容正确性 |
| 3 | 负 stride 在 v0.42.0 bundle 可否构造（S4） | UNVERIFIED | 探针 + 断言二选一固化 |
| 4 | 整表预生成的真实内存/丢帧数值 | UNVERIFIED（= THMB-03 Windows 真机验收） | spike S9 只测回退分支峰值；整表数值在实现后按验收采 |
| 5 | Jellyfin / Plex 选帧惯例 | 未取证（裁定清单内，非阻塞） | D1 已有 ffmpegthumbnailer 10% 主源；如需生态对照可在执行期补 |
| 6 | 竖拍旋转的 S6 合成源注入方式（lavfi transpose vs 容器 rotate 元数据） | 执行期定 | transpose 源验证「转正管线」已够；容器元数据路径若 lavfi 无法注入则记录为已知覆盖缺口 |

### Open Questions — planner resolution dispositions（planner 增补，2026-12-13，计划集 `b853411` 后修订轮）

> 上表为研究员原文（不改写）；本节由 planner 追加每行的处置去向，使审计 trail 与计划结构一一对应。执行结论按各计划落盘（thumbnail_test.dart 固化断言 / 34-DECISIONS.md 追加行 / SUMMARY 记录行），不在本文件回填。

| # | Resolution disposition（planner，2026-12-13） | Resolving plan/task |
|---|---|---|
| 1 | **Routed to spike S1**——主命题闭环，主/回退分支结论固化 + §A 分支行（34-01 Task 1 判据、Task 3 收口） | 34-01 T1/T3 |
| 2 | **Routed to spike S2a**——双变体像素断言 + 耗时记录，更优者固化为引擎默认形态并追加 §A 行；`vo_wait_frame` 兜底语义保持为机制依据 | 34-01 T2（S2a）/ T3（§A 追加） |
| 3 | **Routed to spike S4**——探针 + 断言二选一固化：可构造 → 引擎拒绝失败态断言；不可构造 → 「stride 恒正 ≥ w*4」断言（verdict 记录行二选一落盘） | 34-01 T2（S4） |
| 4 | **Routed to S9 条件测量 + Windows 真机数值验收**——S9 仅回退分支峰值记录；整表数值 = THMB-03 验收本体，成对数值入 `34-VALIDATION.md` 数值附录（单次采集纪律，超标停下汇报） | 34-01 T3（S9）/ 34-07 T2 |
| 5 | **Ruled non-blocking（planner 裁定）**——D1 以 ffmpegthumbnailer 10% 主源定稿（`34-DECISIONS.md` §A D1 行）；生态对照留执行期可选补查，不做计划任务 | 34-DECISIONS.md §A D1 |
| 6 | **Routed to 34-01 T2 Test 8 覆盖缺口路径**——transpose 源固化 w/h 互换断言为主判据；lavfi 无法注入容器 rotate 元数据时按 Open Q6 原文记录为已知覆盖缺口（记录行，不阻塞主分支） | 34-01 T2 Test 8 |

## Assumptions Log

| # | Claim | 标注 | Section | Risk if Wrong |
|---|---|---|---|---|
| A1 | `vf=scale` 输出帧 = `vo_get_current_frame` 抓到的帧（vo=null 软件回退） | VERIFIED（源码链路）+ UNVERIFIED（运行时，spike S1 闭项） | §1.2 / Summary | 主分支证伪 → 回退分支（钦定路径），管线形状略变（解码端多一次 Dart 拷贝），无 isolate 仍成立 |
| A2 | `ImageDescriptor.raw(rowBytes:, pixelFormat:)`/`instantiateCodec` 在 Flutter **3.38.0 下限**的签名与本地 3.50.2 一致 | 本机 sky_engine 3.50.2 VERIFIED；3.38.0 框架用法 VERIFIED（git grep tag）；下限引擎签名 CLAIMED（SUMMARY 先前验证转述） | §5 / Pitfall 13 | 下限 CI 红；计划内置下限核对门（git show 3.38.0 / CI 矩阵）后消除 |
| A3 | `PLAYBACK_RESTART` + `vo_wait_frame` 组合在 mode-A 下保证首帧为目标时间帧 | UNVERIFIED（S2a） | §3 | 判据失效 → 换轮询 `time-pos` 或逐帧比对（仍在无 isolate 面内） |
| A4 | lavfi transpose 合成源可代表竖拍旋转路径（S6） | ASSUMED（rotate 元数据注入法未验证） | Open Q6 | 覆盖缺口记录，不阻塞主分支 |
| A5 | `av://lavfi:testsrc2` 在三平台 CI bundle 的可构造性与本机一致 | VERIFIED（仓库同源先例跑在真实 bundle 上，api_surface_test.dart:13；CI 覆盖跑携带） | §Spike | 合成源不可用 → 改用仓库内 fixture 文件（若有）或降级为单一平台验证 + 记录 |
| A6 | mpv_kit 新测试文件被 CI 自动携带（`coverage:test_with_coverage` 目录扫描，native-verify.yml:124） | VERIFIED（步骤读定；对照 integration 文件是逐文件列出的 :342-343,:361-362） | §Validation | 若未来 workflow 改为白名单，需加行——计划 verify 门 grep workflow |
| A7 | percent 位置语法（`--start=10%`）在 v0.42.0 支持 | CLAIMED（options.rst 位置语法节；未本会话直读该节全文） | §3 / D1 | 失败回退为 Dart 侧先读 `duration` 再算绝对秒（引擎本就持有 duration 面，成本为零） |
| A8 | `--screenshot-jpeg-quality` 等运行时选项名在 worker core 上可写（`setOptionString` 运行时路径）；不可写则 init 时随 `Mpv.create` 选项注入 | image_writer.c:86-103 选项表 VERIFIED（机制存在）；运行时可写性 UNVERIFIED（S11 首条断言） | §兼容包络 / S11 | init 注入路径同样零成本（每 worker 一次性），失败态仅是落点切换 |
| A9 | 越界 `--start` 在 keep-open 下可经 `seek_to_last_frame` 保底末帧（否则钳制路径兜底） | 机制链 VERIFIED（playloop.c:990-1010）；真实越界行为 UNVERIFIED（S10） | 兼容包络 (d) / D11 | 钳制路径独立于 S10 结果成立（D11 无论 S10 如何都吸收）——风险仅为钳制的 ε 取值 |
| A10 | 下游兼容面 = `windows_thumbnail_provider.dart` 单文件单调用（steering 提供的完整包络） | VERIFIED（steering 逐字转述，下游文件本会话未直接读取） | §兼容包络 | 若下游存在未提供的其它缩略图调用点，包络需补测——planner 应在 D10 落点核对该文件全文 |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Dart SDK + 真实 libmpv（Windows 本机） | 引擎 spike/单测（`dart test`） | ✓ | Dart 3.14.x / bundle v0.1.9 钉住（`MPV_KIT_LIBMPV_PATH` 惯例） | — |
| Flutter SDK（本机） | mpv_kit_video 便捷层 `flutter test` | ✓ | 3.50.2 stable（下限 3.38.0 由 CI/矩阵核对，A2） | — |
| 真实 libmpv 三平台 CI | THMB-01/09（`thumbnail_test.dart` 门禁腿） | ✓（linux+windows 门禁腿；macOS recorded-not-gated，GAP-H2 + RULING HOSTED-LEGS 先例） | native-verify 覆盖跑自动携带（A6） | macOS 行记录不门禁（33 收口形态） |
| Windows 真机数值采样 | THMB-03 峰值/丢帧数值验收 | ✓（本机即 Windows 真机，RTX 4060 惯例） | Working Set 采样惯例（32/33 先例） | — |
| 网络代理（127.0.0.1:7897） | sweep 补查（已按裁定清单完成） | ✓（curl 可用；WebFetch 不可用——ECONNRESET） | 2026-12-13 已抓 thumbfast #154/#163、mpv #17518/#11857、ffmpegthumbnailer README | Jellyfin/Plex 惯例未取证（Q5，非阻塞） |

**Missing dependencies with no fallback:** 无（零新增依赖；所有运行时未知项都是 spike/验收的产出对象，不是环境缺失）。
**Missing dependencies with fallback:** macOS 托管证据 = recorded-not-gated 先例（pending(GAP-H2) 记录不门禁）。

<validation_architecture>
## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `package:test` 1.32.0（`dart test`，VM，真实 libmpv——引擎侧 `thumbnail_test.dart`）；`flutter_test`（mpv_kit_video 便捷层，假引擎注入）；`integration_test`（example `PlaylistSection`，真实插件+真实播放，禁 mock）；Windows 真机数值采样脚本（峰值/丢帧，32 期惯例） |
| Config file | `packages/mpv_kit/dart_test.yaml`（`lifecycle` 默认 skip、`failure-injection` 正常跑——缩略图测试不落在这两个 tag，默认全跑）；`packages/mpv_kit_video/` 无 dart_test.yaml（默认全跑）；CI `MPV_KIT_REQUIRE_LIBMPV=1` 缺库硬失败（flutter-plugin.yml:95） |
| Quick run command | `cd packages/mpv_kit && dart test test/thumbnail_test.dart`；`cd packages/mpv_kit && dart test test/thumbnail_cache_test.dart`；`cd packages/mpv_kit_video && flutter test test/thumbnail_video_test.dart` |
| Full suite command | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`；`cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`；`cd example && flutter test integration_test/<thmb 接入文件>.dart -d <target>`（本地）+ golden 本机门禁 |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? |
|--------|----------|-----------|-------------------|---|---|---|
| THMB-01 | spike 命题闭环（S1-S12，含兼容包络 S10-S12）并固化为测试 | 真实 libmpv（合成源逐帧断言） | `cd packages/mpv_kit && dart test test/thumbnail_test.dart` | S1 尺寸断言 / S2 帧内容哈希 / S3-S4 stride+alpha 断言 / S5 引用隔离 / S6 w/h 互换 / S7 记录行 / S10 越界收敛 / S11 JPEG 魔数+零残留 / S12 损坏→null | 本机 Windows + CI linux/windows 腿（A6 自动携带）；macOS recorded-not-gated | ❌ Wave 0 |
| THMB-02 | 引擎输入→`MpvScreenshot` + 兼容门面字节，永不抛、typed 失败 | 真实 libmpv（含负路径：audio-only lavfi 源、损坏输入、不存在路径） | 同上 | 成功帧断言 + 每类失败一条 `MpvThumbnailFailure.reason` 断言 + 「零抛出」包裹断言 + 门面 null 转换断言（D10 形状） | 同上 | ❌ Wave 0 |
| THMB-03 | mpv 内 fit-in-box 缩放；预生成期间峰值/丢帧不升 | 真实 libmpv（尺寸断言）+ Windows 真机数值采样 | `dart test test/thumbnail_test.dart`（尺寸）；数值脚本（32 期 Working Set/丢帧惯例，结果写入阶段验收记录） | 结果 w/h == fit-in-box；峰值增量与丢帧计数数值入验收（基准 vs 预生成窗口） | 尺寸=CI；数值=Windows 真机 | ❌ Wave 0（尺寸）/ 数值=实现后采样 |
| THMB-04 | LRU 字节预算、在途去重、文件变化失效、键不含 id | 纯 Dart 单测（无 libmpv，ms 级） | `cd packages/mpv_kit && dart test test/thumbnail_cache_test.dart` | 逐出序断言 / 去重单 Future 断言 / mtime 失效断言 | 本机 + CI（覆盖跑） | ❌ Wave 0 |
| THMB-05 | 并发默认 1 可配、取消/超时、公平性带 | 纯 Dart 单测（假 core 注入）+ 真实并发冒烟 | `dart test test/thumbnail_cache_test.dart`（队列原语）+ `dart test test/thumbnail_test.dart`（并发冒烟） | 同时在途计数 ≤ 上限断言 / 取消后失败态 / 优先级带次序 | 同上 | ❌ Wave 0 |
| THMB-06 | 整表预生成 + `{completed,total,failed}`；单条失败隔离 | 真实 libmpv（混合源表：正常 + audio-only + 损坏） | `dart test test/thumbnail_test.dart` | 进度流事件序列断言（cancelled 不计入 completed）；失败条目不影响其余 | 本机 + CI 腿 | ❌ Wave 0 |
| THMB-07 | 便捷层 `ui.Image`/`ImageProvider`/widget；构造零副作用 | `flutter_test`（假引擎注入，无 libmpv 依赖） | `cd packages/mpv_kit_video && flutter test test/thumbnail_video_test.dart` | 像素→`ui.Image` 尺寸断言 / provider 三态 / 构造零副作用 + `start()` 才订阅断言 | 本机 + CI 单元腿（flutter-plugin.yml） | ❌ Wave 0 |
| THMB-08 | 四路径后存活后台实例计数 = 0 | 真实 libmpv（成功/异常/超时取消/父级关闭四场景） | `dart test test/thumbnail_test.dart` | 每路径一条「存活 core 计数 == 0」断言（引擎内部计数口） | 本机 + CI 腿 | ❌ Wave 0 |
| THMB-09 | `screenshot-raw`(video+rgba)/`--start`/seek/`access-references=no` 三平台真实实测；PlaylistSection 接入 | 真实 libmpv CI（THMB-01 固化测试即载体）+ example 集成 | 同 THMB-01；`cd example && flutter test integration_test/<文件>.dart -d <target>` | CI 腿绿 + example 人工验证记录（验证分层逐字：便捷层为 flutter test + 人工） | CI linux/windows；example 本机 Windows + 人工 | ❌ Wave 0 |
| THMB-10 | `Player.screenshot()` 可选 `format` 只增 + 文档修正 | 既有真实 libmpv 测试扩展 + api_freeze | `cd packages/mpv_kit && dart test test/player_test.dart`（新 group）+ `dart test test/api_freeze_test.dart` | `rgba` 请求 → `format=='rgba'` 往返；api_freeze 绿（`_baseline` 只增登记） | 本机 + CI | ⚠️ 文件存在，新 group = Wave 0 |

### Sampling Rate
- **Per task commit:** 改动文件的直接测试（上表 quick 命令）
- **Per wave merge:** 两包 `analyze --fatal-infos` + 全测试；golden 本机门禁（`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）——保护面零改动仍复验（裁定）
- **Phase gate:** 全套件绿 + golden 绿 + native-verify 一次全绿（attempt 1 不重跑）+ Windows 真机数值入验收 → `/gsd:verify-work`

### Nyquist 采样要点
- THMB-01 spike 的最小信号 = 每命题**一个离散判据**（尺寸对/帧哈希对/stride 正/alpha 分布值/引用是否加载/w-h 是否互换/偏色数值）——全是可 diff 的离散值，不测时序概率。
- THMB-06 最小信号 = 进度流事件序列（`completed/total/failed` 三元组单调性），一条混合源表即可。
- THMB-08 最小信号 = 每路径一个整数（存活计数 == 0）。
- 数值验收（THMB-03）沿用 32 期「平台线程阻塞 µs」的数值门形态：基准值 + 门限 + 单次采集纪律。

### Wave 0 Gaps
- [ ] `packages/mpv_kit/lib/src/thumbnail/`（engine/cache/models 三文件）— THMB-02/04/05 原语（先于测试可编译；barrel +export 行）
- [ ] `packages/mpv_kit/test/thumbnail_test.dart` — spike 固化 + THMB-02/06/08/09（真实 libmpv）
- [ ] `packages/mpv_kit/test/thumbnail_cache_test.dart` — THMB-04/05 纯 Dart 原语
- [ ] `packages/mpv_kit_video/lib/src/thumbnail/`（门面/转换/provider/widget）+ `test/thumbnail_video_test.dart` — THMB-07
- [ ] `packages/mpv_kit/test/player_test.dart` 新 group + `api_freeze_test.dart` `_baseline` 登记 — THMB-10
- [ ] `example` PlaylistSection 接入 + integration/人工验证记录 — THMB-09（若加 integration 文件，**native-verify.yml :342-343/:361-362 需逐文件加行**——integration 是白名单式，A6 对照）
- [ ] 测试框架无需安装（现有 dart test / flutter test / integration_test 覆盖）
</validation_architecture>

## Security Domain

`security_enforcement` 为 true（config.json），ASVS Level 1。本阶段不引入网络面、不涉及认证/会话/加密；V2/V3/V4/V6 不适用。**V5（输入验证）相关面：** (1) **URI 是不受信输入**——引擎按 §4 钉死选项集创建 worker，`loadfile` 只接受 URI 字符串，mpv 不从文件名解析选项（`--` 前缀防护由 mpv 语义承担）；`access-references=no`（options.rst:458-470 逐字）切断「缩略图扫描经 playlist/引用文件打开网络 URL」的面——与 Out of Scope「默认不对网络流取图」组合后，网络访问只能由 app 显式发起。(2) **`secureDefaults = true`**（`mpv.dart:112-119` 逐字六项）保证 headless core 上 Lua/ytdl/OSC/config 全关——外部代码执行面为零。(3) **DRM 只产生失败态**，零解密组件（裁定）。(4) 便捷层 widget 不接受任意 builder 注入原生路径。既有卫生沿用：token 不打印不上命令行；第三方全文仅存本地 sweep 目录（`.planning/tmp/thmb-sweep/`，gitignored）、不入库不提交；libmpv 命令参数不拼接不可信字符串（URI 经 mpv loadfile 参数传递，非 shell）。句柄/进程内地址无跨进程暴露面；通道零新增。

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| 缩略图 = 每平台原生 retriever（MediaMetadataRetriever / AVAssetImageGenerator / MF+WIC，flutter_video_thumbnail_plus 形状） | 单一 libmpv headless 引擎（本阶段形态） | 本仓库裁定（2026-12-04） | 四平台 native 代码面归零；一个引擎全平台；零新依赖 |
| thumbfast = mpv **子进程**跑独立 mpv | 本引擎 = 进程内 FFI headless core | thumbfast 2018 起 / 本仓库 2026 | 免疫 #154/#163 的 spawn/env 故障类；共享进程预算受 250 MB 门禁约束（并发默认 1 的根源） |
| mpv 无 thumbnailer 协议 | osc thumbnailer api 基于 thumbfast API 标准化（#17518 merged 2026-04-17） | 2026-04 | 生态收敛佐证；本引擎是消费方之外的等价能力（库形态），无需跟随其属性协议 |
| `ImageProvider.loadBuffer` | `loadImage`（3.7+ loadBuffer 已 `@Deprecated`） | Flutter 3.7 | 便捷层覆写 `loadImage`（SUMMARY VERIFIED） |

**Deprecated/outdated:** `decodeImageFromPixels`（文档自述吞异步错误）；`loadBuffer`/`DecoderBufferCallback`（弃用）；bgr0 当预乘 BGRA 用（填充字节未定义——THMB-10 修正文档本体）；磁盘缓存（THMB-F5 与零依赖冲突，v2+）；两段式 seek（AF-09 不做）。

## System-thumbnail parity（系统缩略图对齐——质量验收基线）

**定位（steering 2026-12-13）：** 缩略图输出的质量栏 = OS 系统缩略图同档（Windows Explorer 为基线；Linux/macOS 在其具备能力处对齐）。**对齐的是输出质量，不是系统缓存的使用**——下游 app 曾刻意放弃 Windows Shell 缓存缩略图（`fc_native_video_thumbnail` 因缓存未命中/特殊容器上的 `WTS_E_FAILEDEXTRACTION` 被否决）转向 Media Foundation 直接解码；本引擎（libmpv 直接解码、不进 shell 缓存）与该架构选择同构——直接解码类做的是「自己产出与系统同档质量的帧」，不是「读系统的缓存」。

### 三系统行为枚举（2026-12-13 经代理抓取；标注即置信）

| 系统 | 行为 | 来源与标注 |
|---|---|---|
| Windows Shell 视频缩略图（Media Foundation 基） | 缓存优先：先查 thumbcache，未命中或 mtime 更新才调 extractor（VERIFIED 逐字「When a thumbnail is needed, Windows first checks the thumbnail cache for the image. The thumbnail extractor is called if the image is not found in the cache. It is also called when the last modified time…is later」）；离散尺寸档 **32/96/256/1024 px**（VERIFIED 逐字清单 + 「These values are subject to change」）；**不 pad 非方图**（VERIFIED 逐字「If an image is not square, you should not pad it yourself」）→ 保宽高比、随视图尺寸档输出；帧位置：**MS 该文档未规定视频帧选择**——实际行为为起始附近早期帧（跳过劣质首帧不保证），**CLAIMED**（社区一致观察，官方无帧位契约） | learn.microsoft.com `win32/shell/thumbnail-providers`（IThumbnailProvider/Thumbnail Cache and Sizing 节，抓取 2026-12-13 存本地 sweep） |
| Linux（freedesktop 规范 + tumbler/KDE 生成器） | **存储规范**（VERIFIED 主源直读）：缓存 `$XDG_CACHE_HOME/thumbnails/{normal,large,x-large,xx-large,fail}`；尺寸档逐字「Normal: …must not exceed 128x128 pixel」/ large=256 / x-large=512 / xx-large=1024；创建侧逐字「four suggested sizes…128x128, 256x256, 512x512, 1024x1024 pixel…if a program uses another size…loads one of the two versions and scales them down」，且小于建议尺寸的图「use the smaller one found in the cache」（**不放大**）；失败写入 `fail/`（失败也缓存）。**帧选择规范不管**——由生成器定：ffmpegthumbnailer 默认 **10%**（本报告已 VERIFIED 主源）；KDE ffmpegthumbs 的帧位策略 **CLAIMED**（实现为可配置百分比类取帧；GitHub API 抓取被 rate limit 拒，2026-12-13） | specifications.freedesktop.org `thumbnail-spec/latest/{directory,creation}.html`（抓取 2026-12-13 存本地 sweep）；KDE 项 flagged CLAIMED |
| macOS Finder QuickLook | **CLAIMED**（Apple 文档 JSON 端点未直读成功，API 名为准）：`QLThumbnailGenerator` 产出「representative」时间点的缩略图；底层 `AVAssetImageGenerator` 默认请求 `kCMTimeZero`（首帧）并带 requestedTimeToleranceBefore/After——即默认靠首帧/早帧 + 容差；poster-frame（`AVAsset.posterFrame`）是资产级元数据，QuickLook 并不依赖它。尺寸随请求 maxDimension（质量档随 macOS 版本），保宽高比 | developer.apple.com `quicklookthumbnailing/QLThumbnailGenerator`、`avfoundation/AVAssetImageGenerator`（API 形状为训练知识级，**未本会话直读**——CLAIMED flagged） |

**三系统共性（对齐基线的提炼）：** 离散尺寸档（≥128px 起，最高 1024px）+ 保宽高比不 pad + 失败进 fail 缓存（不抛）+ 帧位取「非黑代表帧」（百分比-in 或早帧，无系统契约，各生成器自定）。我们的 320px 包络落在 normal/large 档之间，属所有系统的常规档位。

### Parity checklist（每项必须在 spike 可检）

| # | 项 | 系统行为 | 我们的机制 | spike 检查点 |
|---|---|---|---|---|
| (a) | **代表帧非黑**（系统避开空白首帧） | Windows 早帧 / ffmpegthumbnailer 10%-in / QuickLook 首帧+容差 | 兼容门面默认 `timeMs=1000`（避黑首帧，与下游现状一致）；引擎自身默认 = 时间点比例（D1，10% 惯例）。**是否改用 %-policy 更优 = D11 follow-up flag（本节只登记，不改裁定）**——三系统里 Linux 系用 %-in、Windows/macOS 用早帧，两派并存说明无唯一正确解 | S2a/S2c 的逐帧异色源断言 + S13 对比图目检（非黑） |
| (b) | **保宽高比最长边 fit**（不 pad） | Windows 逐字不 pad；freedesktop 尺寸档内缩放 | fit-in-box 数学在 Dart（§2.1），两分支共用；输出尺寸 ≤ 包络盒 | S1 尺寸断言（w/h 恰为 fit 结果）+ S13 对比图目检 |
| (c) | **竖拍转正** | 系统缩略图一律显示转正后画面 | lavfi 自动链 pre-VO 插入 rotate 滤镜（§2.2，`f_auto_filters.c:285` "Inserting rotation filter."）——**这就是 parity 机制本身**：帧在 mpv 内已转正，截图即系统同向 | S6 w/h 互换 + 内容转正断言 |
| (d) | **color-range 正确**（TV vs PC range 不洗白/不压黑） | 系统解码器按容器/流标志转换 | mpv 软件链按 `mp_image_params_guess_csp`（screenshot.c:441 调用）+ sws 按 `--sws-*` 选项族转换；`yuvj`/full-range 标志由 ffmpeg demuxer/decoder 传播到 imgfmt 描述 | S7 扩展一格：同一 lavfi 源加 `setrange` 变体（limited vs full）→ 截图端点像素值对照（纯黑应为 16/0 或 0/0，纯白 235/255）——固化为测试 |
| (e) | **不放大**（320 档低于典型源） | freedesktop 逐字「use the smaller one」；系统档内只缩不放 | fit-in-box 数学天然 `min(scale, 1)`（Dart 侧保证，永不 upscale） | 断言：小于 320 的合成源输出 = 源尺寸（一条测试即可） |
| (f) | **该尺寸档的锐度/编码质量**（JPEG q85 档位） | 系统 JPEG/QL 质量与 Explorer 档视觉同档 | mpv 内建 libjpeg q85（兼容门面）+ mpv 内缩放（sws，非最近邻糊化）；sws-scaler 档位可调（§4 候选） | S13 对比图目检 + S11 魔数/尺寸断言；锐度评价记录在案（主观字段如实标注） |

### Spike delta（S13，并入 THMB-01 矩阵）

**Windows（本机真 runner，执行）：** 同一测试片（含竖拍 + 暗首帧 + 常规段落的合成源组合）分别经 (1) 本引擎（兼容门面，jpeg ≤320 @1000ms）与 (2) **Windows Shell 同一 handler**（PowerShell + `IShellItemImageFactory::GetThumbnail`（SIIGBF_THUMBNAILMEDIUM≈256 档）→ HBITMAP 存 PNG——这是 Explorer 缓存未命中时走 MF extractor 的同一代码路径）取证 → 双图存 `evidence/parity-windows/`（本地不入库）→ 逐 parity 字段记录（非黑/转正/宽高比/无块状伪影/端点 range 值）+ side-by-side 拼图 artifact。**产出 = 逐字段 pass/fail 记录 + 拼图；不入 golden、不入库。**

**Linux/macOS（designed-for-hosted，无本地 runner 则 pending）：** 设计同形——Linux 取 tumbler/ffmpegthumbnailer 产物（或 ffmpegthumbnailer CLI 直接对比）+ freedesktop 档尺寸对照；macOS 取 `qlmanage -t -s 320`（QuickLook CLI，同 handler）对比。两格仅在存在对应本地 runner 时执行；否则标记 `pending(hosted)` 记录不门禁（与本阶段 hosted 缺口收口形态一致）。

**裁决边界：** parity 检查是**验收取证**不是门禁红绿线——字段级 fail（如 range 洗白、竖拍未转正）按缺陷处置进计划；锐度/观感差异记录后由用户裁定，不自动返工。

## Estimated Costs（计划参考，非承诺）

| 项 | 估量 | 依据 |
|---|---|---|
| spike（S1-S12，含兼容包络三命题）+ 固化测试 | 1-2 个 plan：spike 测试文件 + 结论落盘 | THMB-01 是钦定第一目标；每命题一个离散断言，合成源基建现成（lavfi 先例） |
| 引擎（engine/cache/models + barrel） | 1-2 个 plan：~400-600 行纯 Dart + 纯 Dart 缓存单测 | 单 FIFO 队列/LRU/信号量均为小原语；拆除复用 Phase 32 契约 |
| 兼容门面（thumbnailData + bytes relay） | 0.5-1 个 plan：~100-150 行（screenshot-to-file 中继 + 魔数/残留断言） | D10/D11 落点；JPEG 由 mpv 写，Dart 侧只有临时文件 IO |
| 便捷层（转换/provider/widget/门面） | 1 个 plan：~300-450 行 + flutter_test 假引擎 | dart:ui 链四个调用点；`Anime4k` 分层同构 |
| THMB-10 + 文档修正 | 0.5 个 plan：player.dart 一个可选参数 + doc 行 + api_freeze 登记 | 参数词汇逐字在案（command.c） |
| example 接入 + 数值验收 + golden 复验 | 1 个 plan：PlaylistSection 行级接入 + Windows 真机采样 + golden 门禁 | 数值是验收内容（峰值/丢帧前后对照） |
| CI 派发 | 随尾单次 native-verify（引擎测试自动携带；若加 integration 文件需白名单加行） | A6 / 33 推送闸门纪律沿用 |

## Research sources

### Primary（HIGH，本会话直接读取，附 path:line）
- vendored mpv v0.42.0（`D:/mpv_kit/native/mpv` 相对路径）：`player/command.c:7848-7898`（三截图命令参数表逐字：screenshot/screenshot-to-file 带 `.spawn_thread = true`（+ to-file `.can_abort/.abort_on_playback_end`），`screenshot-raw` 无 spawn 线程；flags 默认 2/format 默认 0）；`player/screenshot.c:345-443`（screenshot_get 全路径：config_ok 守卫、vo_wait_frame、VOCTRL 尝试、软件回退逐字、hw-download）、`424-458`（convert_image：dsize+sws+短路 new_ref）、`475-483`（screenshot_get_rgb）、`557-588`（cmd_screenshot_raw：五键结果节点逐字 + `cmd->success=false` 空帧路径）；`video/out/vo_null.c:57-103`（query_format/reconfig/control 逐字 + driver 表无 caps）；`video/out/vo.c:618`（config_ok 置位）、`577-586`（check_vo_caps 仅告警）、`897-904`（vo_wait_frame 逐字）、`1467-1476`（vo_get_current_frame 逐字）；`video/mp_image.c:785-801`（get_dsize：crop+aspect 无 rotate）；`filters/f_auto_filters.c:234-287`（rotate_process：lavfi rotate 插入逐字）；`filters/user_filters.c:144-156` + `filters/user_filters.h:17-19`（mp_create_user_filter → vf_obj_list → lavfi bridge——`vf=scale` 的真实路由）+ `video/filter/` 目录清单（**无 vf_scale.c**）；`player/playloop.c:914-915`（max_frames→AT_END_OF_FILE 逐字）、`:990-1010`（handle_keep_open：KEEP_PLAYING + `seek_to_last_frame` + keep_open_pause 逐字）；`player/loadfile.c:1897`（max_frames 装载）、`:2075-2079`（frames=0 立即终止）；`include/mpv/client.h:1325-1356`（VIDEO_RECONFIG/SEEK/PLAYBACK_RESTART 事件 doc 逐字）；`options/options.c:931`（screenshot-sw）；`DOCS/man/options.rst:458-470`（access-references 逐字）、`:1724-1731`（video-rotate）、`:1864-1871`（--frames 逐字）、`:5479-5484`（--terminal 逐字）
- 仓库代码（feat/mpv-master-upgrade 现行）：`packages/mpv_kit/lib/src/core/mpv.dart:42-133`（Mpv.create 契约 + secureDefaultOptions 逐字 + optionNotFound 容错）、`:222`（createClient）；`packages/mpv_kit/lib/src/player/models.dart:105-128`（MpvPlaylistEntry 字段）、`:857-886`（MpvScreenshot/fromNode 逐字）；`packages/mpv_kit/lib/src/player/player.dart:56-122`（Player 默认选项包 vo=libmpv/demuxer 注释）、`:1314-1325`（screenshot 现行实现）；`packages/mpv_kit/lib/mpv_kit.dart:16-34`（barrel export 清单）；`packages/mpv_kit/test/api_freeze_test.dart:28-75`（_seams/_extensionSeamsPhase32/_baseline）；`packages/mpv_kit/test/mpv_test.dart:154`（双实例先例）；`packages/mpv_kit/test/api_surface_test.dart:13`（lavfi 合成源先例逐字）；`packages/mpv_kit/dart_test.yaml`（tag skip 逐字）；`packages/mpv_kit{,_video}/pubspec.yaml`（environment/version）
- 测试与 CI 基建：`.github/workflows/native-verify.yml:108-136`（Dart 覆盖跑 = 目录扫描自动携带，`dart test -t failure-injection` 为附加聚焦）、`:230-260`（integration matrix，GAP-H2 macos recorded-not-gated 注释逐字）、`:342-343,:361-362`（integration 白名单逐文件）；`.github/workflows/flutter-plugin.yml:95,:106-108`（REQUIRE_LIBMPV=1 + 单元腿）；`example/lib/debug_playback_sections.dart:452-520`（PlaylistSection 现行）
- Flutter SDK：`git -C D:/flutter grep 3.38.0 -- packages/flutter/lib/src/painting/image_provider.dart`（:1639,:1719 `ui.ImmutableBuffer.fromUint8List`）；`D:/flutter/bin/cache/pkg/sky_engine/lib/ui/painting.dart:8983-8989,2707-2730`（`ImageDescriptor.raw` 签名 + instantiateCodec 用法，本机 3.50.2）
- 兼容包络面（vendored）：`native/mpv/video/image_writer.c:35`（`#include <jpeglib.h>`）、`:53-82`（formats 表 + `jpeg_quality=90` 默认）、`:86-103`（`jpeg-quality`/`webp-quality`/`png-compression` 选项表）、`player/screenshot.c:488-492`（`screenshot-to-file` 扩展名选格式覆盖逐字）；`DOCS/man/input.rst:4230-4251`（`options/<name>` RW、`file-local-options/<name>` RW）、`options/options.c:608`（`start` OPT_REL_TIME 无 init-only 锁）；`packages/mpv_kit/lib/src/ffi/bindings.dart:414-656`（client 符号绑定清单）、`packages/mpv_kit/lib/src/ffi/library.dart:6`（dart:io 已 import → `Directory.systemTemp` 零依赖可用）

### Secondary（MEDIUM — CLAIMED，抓取 2026-12-13，原文存 `.planning/tmp/thmb-sweep/` 本地不入库）
- GitHub API 经代理 127.0.0.1:7897（token 未打印、未上命令行）：thumbfast #154/#163（全文）、mpv-player/mpv #17518（全文）、mpv #11857（标题）、mpv #11640（**rate limit 拒抓，仅标题级**）、mpv thumbnail/时间轴缩略图检索结果集（#6919/#3940 标题级）
- ffmpegthumbnailer README master（raw.githubusercontent 直读）：`-t` 默认 10% 逐字
- thumbfast `thumbfast.lua` master（raw 直读，958 行，MPL-2.0；approach 级阅读）：子进程选项形状 `:462-475`（`--no-config --msg-level=all=no --idle --pause --keep-open=always --no-terminal … --start --hr-seek --demuxer-max-bytes=128KiB --vd-lavc-* --hwdec --vf --sws-scaler --video-rotate --ovc=rawvideo --of=image2 --o=`）、vf 构造 `:323-371`（`scale=w:h,pad,format=bgra` + HDR `zscale…tonemap`）、subprocess 封装 `:66-81`
- OS 系统缩略图基线（2026-12-13 抓取，存本地 sweep）：learn.microsoft.com `win32/shell/thumbnail-providers`（缓存优先/mtime 失效/32-96-256-1024 档/不 pad 逐字——primary 直读）；specifications.freedesktop.org `thumbnail-spec/latest/{directory,creation}.html`（128/256/512/1024 档 + `fail/` 目录 + 不放大逐字——primary 直读）；Apple `QLThumbnailGenerator`/`AVAssetImageGenerator` 与 KDE `ffmpegthumbs` 帧位策略（**CLAIMED**：Apple 文档 JSON 端点未直读成功、KDE API rate limit 拒——均已 flagged）
- 下游兼容面：`D:\simple_player_flutter\lib\kernel\services\windows_thumbnail_provider.dart`（steering 提供的完整调用面，逐字参数表见「兼容包络」节）
- `flutter_video_thumbnail_plus`：approach 级 standing input（MIT 已确认；零代码入库）

### Tertiary（LOW）
- Jellyfin / Plex 选帧惯例（裁定清单内未取证，Open Q5）；sky_engine 在 3.38.0 下限的引擎侧签名（A2，CLAIMED 转述 SUMMARY）

## Metadata

**Confidence breakdown:** 截图机制/参数表/尺寸旋转面 HIGH（逐行源码 + 逐字引用，零社区依赖）；仓库先例与验证基建 HIGH（现行代码与 workflow 直读）；外部 sweep MEDIUM（CLAIMED，全文在案 + 日期）；运行时前提（S1/S2/S3/S4/S6/S7）UNVERIFIED——本报告的全部价值在于把它们收敛为一个可执行、可判定的 spike 矩阵，而不是留给执行期即兴发挥。

**Research date:** 2026-12-13　**Valid until:** 2027-01-12（vendored v0.42.0 与 bundle 钉住期内稳定；mpv 上游若变更 screenshot-raw 语义或 Flutter 落地新 dart:ui 图像 API 需重评 §1/§5）

## RESEARCH COMPLETE

**Phase:** 34 - THMB 播放列表缩略图
**Confidence:** HIGH（机制面 + 兼容包络机制面）/ UNVERIFIED（运行时前提——由 THMB-01 spike 产出）
**Key findings:** ① `vo=null` 下 `screenshot-raw` 恒走软件回退，抓的是 `vo_get_current_frame` = **vf 链后的最后入队帧**——`vf=scale` 作用于截图帧的机制链路源码钉死（screenshot.c:371-377 + vo.c:1467-1476 + vo_null.c control VO_NOTIMPL），运行时确认 = spike S1，证伪即路线图钦定回退分支；② 就绪判据是真正的难点：`screenshot-raw` 结果**无 pts**，`PLAYBACK_RESTART` 只证 seek 完成——mode-A 双变体（`--pause` 等 RESTART / `--frames=1 --keep-open=always` 等 END_FILE，后者是社区 recipe 的 mpv 原生形态）结构性无 stale-frame 窗口；每请求时间点经 `file-local-options/start`（RW）写入常驻 core；mode-B（seek 复用）仅 spike S2c 实测可靠后启用；③ **P0 兼容包络全部有 mpv 原生承接**：JPEG = bundle 内建 libjpeg（`screenshot-to-file` + 扩展名选格式 + `--screenshot-jpeg-quality`，image_writer.c:35,86-103 逐字）+ `Directory.systemTemp` 中继（dart:io 已在 mpv_kit）；越界时间点引擎钳制吸收（D11）；兼容门面签名近似使 app 替换为机械改动（D10），mfplat 探针成死代码（app 侧红利）；④ 参数红线逐字在案：`flags` 默认 2=subtitles 必须显式传 `video`、format 显式 `rgba`、`bgr0` 填充字节未定义（THMB-10 文档修正本体）；⑤ 结构零发明：解码/缩放（lavfi 桥 scale）/转换（convert_image）/JPEG 是 libmpv 现役能力，像素→`ui.Image` 是 `ImageDescriptor.raw(rowBytes:, rgba8888)` 现役链（3.38.0 框架用法 VERIFIED），拆除复用 Phase 32 契约——工程量全在编排可靠性（就绪/失败分类/N 实例内存纪律）；⑥ 外部 sweep 补齐：thumbfast #154/#163 全文（其子进程架构的 spawn 失败——我们进程内 FFI core 免疫）、#17518 thumbnailer api 标准化、thumbfast.lua canonical recipe mined（demuxer 128KiB/vd-lavc 提速族/hr-seek 选项形状可平移）、ffmpegthumbnailer 默认 10%（D1 输入）；`flutter_video_thumbnail_plus`（MIT）降为人体工学对照（§6 表），零代码复用。
