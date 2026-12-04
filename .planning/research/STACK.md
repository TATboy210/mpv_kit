# Stack Research

Replaces the v0.1.8-era STACK.md (dated 2026-11-29).

**Domain:** Flutter 桌面 libmpv 插件 — v0.1.10 新增能力的依赖面（THMB 播放列表缩略图、FLKE 测试竞态、LIFE C-#5/C-#6 生命周期加固、PERF 清理）
**Researched:** 2026-12-04
**Confidence:** HIGH（「零新增依赖」这一结论）/ MEDIUM（缩略图管线中标注为 UNVERIFIED 的细节）

证据标注：**VERIFIED** = 本次直接读到一手来源（本机 SDK 源码、vendored mpv 0.42.0 源码、仓库代码、pub.dev API JSON）；**CLAIMED** = 第三方转述，注明日期；**UNVERIFIED** = 未能确认，需阶段内实测。

环境限制（影响可信度，如实记录）：本机到 GitHub 的三条路径全部不可用（`gh` 指向拒绝连接的 `127.0.0.1:443` 代理、`curl` 直连 `api.github.com` 被拒、`WebFetch` 对 `github.com` 报 `ECONNREFUSED`，reader MCP 限流），`ctx7` 未安装且禁止自动下载。因此 **GitHub 仓库活跃度（最近提交、open issue 数）全部 UNVERIFIED**；pub.dev API 可达，包元数据以它为准。按用户要求未下载、未执行任何二进制，故 libmpv 相关结论均为源码级。

## 结论先行

**v0.1.10 不需要新增任何 Dart、native 或 pub 依赖。** 四项特性全部落在既有栈上：自带 libmpv 0.42.0（client API 2.6）、`dart:ffi` + `package:ffi`、Flutter SDK 自带的 `dart:ui` 图像 API 与 `ImageCache`。真正需要决定的不是「加什么包」，而是四个内部选型：

| 问题 | 决定 | 一句话理由 |
|------|------|-----------|
| (a) 缩略图来源 | 第二个 headless `Mpv`（`vo=null`/`ao=null`）+ `screenshot-raw ... rgba` | 候选 pub 包要么不支持桌面，要么把解码交给系统 FFmpeg / Media Foundation，覆盖面远小于自带 bundle 的 FFmpeg 8.1 |
| (b) 像素 → `ui.Image` | `ui.ImmutableBuffer.fromUint8List` → `ui.ImageDescriptor.raw` → `instantiateCodec`；自定义 `ImageProvider` 只覆写 `loadImage` | 3.38.0 框架自身已使用同一套 API；`rowBytes` 直接对应 `MpvScreenshot.stride` |
| (c) isolate 还是后台线程 | 都不要；让 mpv 在截图前用 `vf=scale` 缩小帧 | 解码与格式转换本来就在 mpv 自己的线程上；帧先缩小后 UI isolate 只需拷贝约 230 KB |
| (d) 内存 LRU 还是磁盘缓存 | 内存；解码后的 `ui.Image` 交给 Flutter `ImageCache` | 磁盘缓存需要 `path_provider` 或新平台代码，且引入未测量的 I/O 子系统 |

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| 自带 libmpv（`mpv_kit_libs` 分发） | mpv 0.42.0，client API 2.6（VERIFIED：`native/mpv/MPV_VERSION`、`include/mpv/client.h:251`） | 后台解码指定时间点并输出像素 | 进程内已有、三平台 x64/arm64 已验证、许可链路（GPL 二进制单独分发）不变。`screenshot-raw [<flags> [<format>]]` 支持 `bgr0`/`bgra`/`rgba`/`rgba64` 四种格式（VERIFIED：`player/screenshot.c:569-570`、`player/command.c:7884-7897`、`DOCS/man/input.rst:1541-1573`） |
| `Mpv`（`packages/mpv_kit/lib/src/core/mpv.dart`） | 0.1.9 | 第二个 headless 实例的宿主 | 已是纯 Dart + 同步 FFI；事件经 `NativeCallable<MpvWakeupFn>.listener` 回到创建它的 isolate（`mpv.dart:29`）。同进程双实例已有测试先例 |
| `dart:ui` 图像 API（Flutter SDK 自带） | 以 3.38.0 为下限，本机 3.50.1 / Dart 3.14.0 | BGRA/RGBA 原始像素 → `ui.Image` | 零依赖；3.38.0 框架自身已使用 `ui.ImmutableBuffer`、`ui.TargetImageSize`、`allowUpscaling`（VERIFIED：`git show 3.38.0:packages/flutter/lib/src/painting/{image_provider,binding}.dart`） |
| Flutter `ImageCache` + `ImageProvider` | 同上 | 解码后 `ui.Image` 的 LRU、在途去重、内存压力清理 | 框架自带 LRU：`maximumSize` / `maximumSizeBytes`、`_pendingImages` 去重、`_liveImages`、`clear()`、`evict()`（VERIFIED：`packages/flutter/lib/src/painting/image_cache.dart:86-520`） |
| Flutter `MethodChannel`（既有插件通道） | 同上 | C-#6 不透明 id 注册表 | 纯 Dart 侧改动：以递增 id 查表取代裸句柄与 9 个符号地址；不需要新通道库 |

### Supporting Libraries

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `package:ffi`（已在 `mpv_kit`） | ^2.2.0 | `using` / `toNativeUtf8` 等现有用法 | 既有；不新增 API 依赖 |
| `package:meta`（已在 `mpv_kit`） | ^1.19.0 | `@visibleForTesting`、`@protected` | 引擎的并发上限 / 缓存命中率测试钩子 |
| `package:crypto`（已在 `mpv_kit_video`） | ^3.0.8 | 可选：缩略图缓存 key 的摘要 | 只有 key 需要「媒体路径 + 时间点 + 尺寸」压缩成定长时才用；否则直接用值对象做 key |
| `package:path` | 仅 example 有（^1.9.1） | example 侧拼接路径 | 不得进入 `packages/*`；引擎只接收调用方给的字符串路径 |
| `flutter_test` / `test` | 既有 | 故障注入、golden、真 libmpv 依赖测试 | 既有 CI（`native-verify.yml`、`flutter-plugin.yml`）足够，不需要新测试框架 |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| 本机 Flutter SDK 源码（`D:/flutter`，git tag 3.38.0–3.50.1 齐全） | 核对 API 在下限版本是否存在 | `git -C D:/flutter show 3.38.0:<path>`；`dart:ui` 本体不在 git，但框架源码能证明哪些参数在下限可用 |
| pub.dev API（`https://pub.dev/api/packages/<name>`、`/score`、`/advisories`） | 版本、发布日期、平台、许可、下架状态 | 只取 JSON，不下载归档 |
| 既有真 libmpv 三平台 CI | 落实「每条新命令 / 属性 / 选项都要在真实 v0.42.0 上实测」 | 本文件列出的所有 UNVERIFIED 项都在这里闭环 |

## Installation

```bash
# 无需执行任何 pub add。v0.1.10 的依赖面与 v0.1.9 完全相同：
#   mpv_kit:        ffi ^2.2.0, meta ^1.19.0
#   mpv_kit_libs:   code_assets ^2.2.0, crypto ^3.0.8, hooks ^2.2.0
#   mpv_kit_video:  crypto ^3.0.8, flutter, mpv_kit ^0.1.2, mpv_kit_libs ^0.1.2

# 阶段内复核某 API 是否在下限 Flutter 3.38.0 已存在（只读）：
git -C D:/flutter show 3.38.0:packages/flutter/lib/src/painting/image_provider.dart | grep -n "TargetPixelFormat\|decodeImageFromPixelsSync"
#   → 无输出 = 框架在下限版本未使用，不得在 packages/* 中引用

# 复核候选包现状（只取元数据）：
curl -s -H "Accept: application/json" https://pub.dev/api/packages/video_thumbnail
curl -s -H "Accept: application/json" https://pub.dev/api/packages/video_thumbnail/score
```

`pubspec.yaml` 预期改动：零（仅版本号 0.1.9 → 0.1.10）。

## 四个问题的具体评估

### (a) 零依赖 libmpv 方案 vs 第三方 pub 包

pub.dev API 于 2026-12-04 实测（VERIFIED）。许可一栏来自 pub.dev 的 `license:` 标签。

| 包 | 最新版 / 发布日 | 桌面平台 | 许可 | 维护状态 | 结论 |
|----|----------------|---------|------|---------|------|
| `video_thumbnail` | 0.5.6 / 2025-05-14 | 无（仅 android、ios） | MIT | SDK 约束 `>=2.16.0 <3.0.0`；140/160 分 | 不可用 |
| `video_thumbnail_gdx_plus` | 0.5.9 / 2026-07-28 | 无（仅 android、ios） | UNVERIFIED | 4 个版本集中在 4 天内 | 不可用 |
| `get_video_thumbnail` | 0.9.1 / 2026-08-29 | 无（android、ios、web） | UNVERIFIED | — | 不可用 |
| `video_thumbnail_gen` | 0.6.3 / 2026-06-09 | 无（仅 android、ios） | UNVERIFIED | — | 不可用 |
| `flutter_video_thumbnail` | 0.0.2 / 2025-06-13 | 无（仅 android、ios） | **`license:unknown`** | 仅 2 个版本，同日发布 | 不可用，且许可无法核对 |
| `stream_thumbnail`（GetStream） | 0.3.0 / **2026-12-03** | android、ios、windows、linux、macos、web | MIT | 共 4 个版本（首个 2026-07-21） | 不采用，见下 |
| `fc_native_video_thumbnail` | 4.0.0 / 2026-10-16 | android、ios、windows、linux、macos | BSD-3-Clause | 35 个版本 | 不采用，见下 |
| `ffmpeg_kit_flutter`（含 `-min`、`-full_gpl`） | 6.0.3 / 2023-09-18 | android、ios、macos（无 Windows/Linux） | 包标签 LGPL-3.0 | **pub.dev `discontinued: true`，`is:unlisted`** | 已官方下架 |
| `ffmpeg_kit_flutter_new` | 5.0.0 / 2026-11-20；6.0.0-beta.2 / 2026-12-01 | android、ios、windows、linux、macos | 包标签 LGPL-3.0，但描述写明 "with Full GPL" | 45 个版本，个人发布者 | 不采用 |
| `media_kit` + `media_kit_video` | 1.2.6 / 2025-12-13；2.0.1 / 2025-12-02 | 全平台 | MIT | 二进制包 `media_kit_libs_macos_video` 停在 2023-09-27 | 不采用 |
| `fvp` | 0.40.0 / 2026-11-06 | android、ios、windows、linux、macos、ohos、elinux | 包标签 BSD-3-Clause | 69 个版本，活跃 | 不适用 |

逐项理由：

- **`video_thumbnail` 及其 fork**（`gdx_plus`、`get_video_thumbnail`、`video_thumbnail_gen`、`flutter_video_thumbnail`）：pubspec 的 `flutter.plugin.platforms` 全部没有 windows/linux/macos（VERIFIED）。Flutter 桌面端调用会直接 `MissingPluginException`。这是硬性排除，与维护状态无关。原包约 87 个 open issue、2025 年 5 月后无发布属 CLAIMED（搜索摘要，2026-12-04）；发布日期本身 VERIFIED。
- **`stream_thumbnail`**：唯一同时具备五桌面/移动平台的新包，但（pub.dev 页面原文，VERIFIED）"Linux requires FFmpeg and libwebp development packages on the build machine"、"Windows requires the Media Feature Pack for decoding"、"Videos are read from single-file containers only, not playlists such as HLS or DASH"、WebP "not yet supported on Windows"。即 Linux 上链接构建机的系统 FFmpeg（运行期依赖用户机器的库版本），Windows 上走 Media Foundation（编解码与容器覆盖面远小于自带 bundle）。且要求 Dart ^3.12.0 / Flutter >=3.44.0，高于本仓库下限 `^3.10.0` / 3.38.0。最新版发布于研究前一天。
- **`fc_native_video_thumbnail`**："Linux requires FFmpeg (libavformat, libavcodec, libavutil, and libswscale) and libjpeg to be installed on the system"（VERIFIED）；功能矩阵中 Seeking 在 Windows 不支持（VERIFIED），即无法指定缩略图时间点；同样要求 Dart ^3.12.0 / Flutter >=3.44.0。
- **`ffmpeg_kit` 系**：Arthenica 原版在 pub.dev 已标记 discontinued 并下架（VERIFIED）。上游「2025-01-06 退役、2025 年 4 月移除二进制」属 CLAIMED（Taner Sener 的 Medium 文章，搜索摘要）。`ffmpeg_kit_flutter_new` 是 Full GPL 二进制的个人维护 fork（45 个版本，两周内从 4.7.2 到 6.0.0-beta.2）；它还会在进程里再放一份 FFmpeg，与 bundle 内 FFmpeg 8.1 重复且符号冲突风险未评估。
- **`media_kit`**：它是完整的 libmpv 播放器（自带另一份 libmpv，`media_kit` 直接依赖 `http`、`uuid`、`image`、`synchronized`、`safe_local_storage` 等 11 个包，VERIFIED），与 mpv_kit 定位重叠；引入后同进程存在两份 libmpv。核心包近 12 个月无发布（最近 2025-12-13，VERIFIED）。arm64 覆盖与捆绑的 libmpv 版本 UNVERIFIED。
- **`fvp`**：是 `video_player` 的后端（基于 libmdk / mdk-sdk，构建期从可配置 URL 下载 SDK 归档，VERIFIED：pub.dev 页面），不是缩略图库，且与 mpv_kit 互斥。mdk 本体许可页面未说明，UNVERIFIED。

**安全公告**：对上述 14 个包查询 `https://pub.dev/api/packages/<name>/advisories`，全部返回 `{"advisories":[]}` 且 `advisoriesUpdated` 为 1970-01-01（VERIFIED）。这只表示 pub.dev **没有记录**公告，不是「通过审计」。任何外部代码仍须按项目约束先过许可核对 + 安全审查；本次结论是不引入，因此无需进入该流程。

**许可面不变**：自带 libmpv 方案只运行已分发的 GPL 二进制，Dart 包保持 MIT，不新增 NOTICE 条目。

### (b) Dart/Flutter 图像 API：当前签名与线程模型

以下签名为本机 Flutter 3.50.1 的 `dart:ui`（`D:/flutter/bin/cache/pkg/sky_engine/lib/ui/painting.dart`，VERIFIED，行号在括号内）：

```dart
enum PixelFormat { rgba8888, bgra8888, rgbaFloat32, rFloat32 }          // (1913)
static Future<ImmutableBuffer> ImmutableBuffer.fromUint8List(Uint8List) // (8875) 拷贝一份数据
factory ImageDescriptor.raw(ImmutableBuffer buffer,
    {required int width, required int height, int? rowBytes,
     required PixelFormat pixelFormat})                                 // (8983) 同步，"no expensive work"
Future<Codec> ImageDescriptor.instantiateCodec(
    {int? targetWidth, int? targetHeight,
     TargetPixelFormat targetFormat = TargetPixelFormat.dontCare})       // (9030)
void decodeImageFromPixels(Uint8List pixels, int width, int height,
    PixelFormat format, ImageDecoderCallback callback,
    {int? rowBytes, int? targetWidth, int? targetHeight,
     bool allowUpscaling = true,
     TargetPixelFormat targetFormat = TargetPixelFormat.dontCare})       // (2690)
Image decodeImageFromPixelsSync(Uint8List, int, int, PixelFormat)       // (2755)
```

推荐链路：`ImmutableBuffer.fromUint8List(bytes)` → `ImageDescriptor.raw(buffer, width:, height:, rowBytes: screenshot.stride, pixelFormat: PixelFormat.rgba8888)` → `instantiateCodec()`（需要按 DPI 再缩小时传 `targetWidth`/`targetHeight`，引擎在解码时缩放）→ `codec.getNextFrame()` → `ImageInfo`。

关键事实：

- **像素布局对得上**：mpv `rgba` 为 "R8G8B8A8 (where R is the LSB)"，即内存字节序 R、G、B、A（`input.rst:1556-1557`，VERIFIED），与 `PixelFormat.rgba8888` 一致，无需 swizzle。
- **不能用默认的 `bgr0`**：手册写明 "The contents of the padding X are undefined"（`input.rst:1553`，VERIFIED），而 `PixelFormat` 文档写 "Premultiplied alpha is used"（`painting.dart:1916`，VERIFIED）。把 `bgr0` 当 `bgra8888` 用，alpha 字节未定义，缩略图可能被当成半透明或全透明（推断，需实测）。现有 `Player.screenshot()` 不传格式参数，走默认 `bgr0`（`player.dart:1276-1282`，VERIFIED）；`MpvScreenshot` 的文档只列了 `bgr0`/`rgba64`（`models.dart:891`），落后于 0.42.0 的四种格式。缩略图引擎应直接走 `mpv.commandAsync(['screenshot-raw', 'video', 'rgba'])`，或给 `Player.screenshot()` 增加可选 `format` 参数（只增不破）。
- **`rgba`/`bgra` 的 alpha 字节是否为 0xFF**：UNVERIFIED（转换由 `convert_image` → `mp_sws_scale` 完成，`screenshot.c:432-473`，libswscale 源码不在本机）。引擎应在一次遍历里强制写入 `0xFF`（约 230 KB 的帧耗时可忽略），并在真实 bundle 测试里断言。
- **stride**：手册写明 stride 可以是负数（`input.rst:1570`，VERIFIED）；`ImageDescriptor.raw(rowBytes:)` 对负值的行为 UNVERIFIED。引擎需在进入 Flutter 层前拒绝或翻转负 stride。
- **线程模型**：`ImageDescriptor.raw` 是同步且"无耗时工作"的调用（`painting.dart:8982`）；`_instantiateCodec` 是同步的 external native 调用（`painting.dart:9136-9144`），即在**调用它的 isolate（UI isolate）线程**上执行；`ImmutableBuffer.fromUint8List` 经 `_futurize` 异步返回但会拷贝整段数据（`painting.dart:8873`，VERIFIED）。原始图像需要缩放时引擎内部是否转到工作线程：UNVERIFIED（引擎 C++ 源码不在本机且 GitHub 不可达）。这正是 (c) 选择「让 mpv 先缩小」的原因：即使全程在 UI isolate，数据量也只有约 230 KB。
- **不要用 `decodeImageFromPixels`**：文档自述 "This function swallows asynchronous errors"（`painting.dart:2650`），回调式、无 `Future`、不处理错误、调用方需自行 `dispose`；官方注释建议改用 `instantiateImageCodec`/`ImageDescriptor`（"better error handling"）。`decodeImageFromPixelsSync` 无 `rowBytes`、无目标尺寸，且框架在四个版本（3.38.0/3.44.0/3.47.8/3.50.1）中都未引用，**无法证明它在下限 3.38.0 存在**（VERIFIED：框架源码 grep 无结果）。
- **自定义 `ImageProvider`**：覆写 `loadImage(T key, ImageDecoderCallback decode)`（`image_provider.dart:676`），`ImageDecoderCallback = Future<ui.Codec> Function(ui.ImmutableBuffer buffer, {ui.TargetImageSizeCallback? getTargetSize})`（`:208-211`）。`loadBuffer` 与 `DecoderBufferCallback` 自 v3.7.0-1.4.pre 起 `@Deprecated`（`:186-195`、`:652-658`）。由于 `decode` 只接受**已编码**字节，原始像素提供方应忽略它，自行构造 `Codec`，返回 `MultiFrameImageStreamCompleter({codec:, scale:, debugLabel:})`（`image_stream.dart:998-1004`，与 `MemoryImage` 同款，`image_provider.dart:1752-1758`）或 `OneFrameImageStreamCompleter(Future<ImageInfo>, {informationCollector})`（`image_stream.dart:928-931`）。`obtainKey` 返回 `SynchronousFuture`（`image_provider.dart:635-638`）。key 必须是含「媒体标识 + 时间点 + 尺寸 + 引擎实例」的值对象。
- **只用下限已证明存在的 API**：`TargetPixelFormat` 在四个框架版本中均未被引用，不得在 `packages/*` 中使用（保留默认值即可，不显式传参）。

### (c) isolate 还是后台线程

**都不引入。** 依据：

1. **重活本来就不在 Dart isolate 上**。`Player.screenshot()` 走 `commandAsync`（`mpv_command_async`），命令在 mpv core 线程执行，像素格式转换（`convert_image` → `mp_sws_scale`）也在那里完成；Dart 侧只收到回复事件。libmpv 文档："The client API is generally fully thread-safe, unless otherwise noted"（`client.h:136`，VERIFIED）。
2. **在截图前让 mpv 缩小帧**：给后台实例设 `vf=scale=...`（只缩不放），`screenshot-raw` 拿到的就是约 320×180 的帧，`data` 约 230 KB。此时 UI isolate 上的工作只是两次小拷贝加一次小图解码，无需 isolate 或线程。注意：`vf` 在 `vo=null` 下是否作用于截图帧属 **UNVERIFIED**（文档查询因 shell 报错未完成，须按里程碑约束在真实 v0.42.0 三平台实测；这是整个 (c) 结论的前提）。
3. **若不缩小而全尺寸拷贝**（1080p 约 8.3 MB、4K 约 33 MB 的节点拷贝 + 缓冲区拷贝）才需要考虑线程，而纯 Dart 没有创建线程的手段，只剩 isolate 或受保护面内的原生代码。
4. **isolate 的代价与风险**：`packages/` 内目前零 isolate 用法；`Mpv` 与 `StreamBridge` 都持有 `NativeCallable.listener`（`mpv.dart:29`、`stream_bridge.dart:154`），必须在创建它的 isolate 上关闭；`ui.Image` 不能跨 isolate 传递，图像构造仍回到 UI isolate；`MpvLibrary._bindings` 是 Dart `static`（`library.dart:49`），按 isolate 而非按进程缓存——新 isolate 会重新 `DynamicLibrary.open`（OS 层返回同一映射）再 `mpv_create` 一个独立 core，功能可行但增加一层需要验证的边界。example 的 `pubspec.yaml` 里已有一条社区事故记录：`nativeapi` 0.5.10 因引用 Dart 3.14 stable 不存在的 `Isolate.create` 而被破坏（VERIFIED：注释原文），说明 isolate API 面并非完全稳定。
5. **异步顺序**：libmpv 文档 "Asynchronous calls may be reordered in arbitrarily with other synchronous and asynchronous calls"（`client.h:127-128`，VERIFIED）。引擎对同一后台实例的 `loadfile` → 等待帧就绪 → `screenshot-raw` 必须显式等待回复或事件，不能依赖调用顺序——这与 FLKE 要消除的「调度队列 FIFO」隐式假设是同一类问题。

**C-#5（`Mpv.dispose()` 同步 `mpv_terminate_destroy` 阻塞）不需要新依赖**。`client.h` 写明 "The first call on any mpv_handle will block until the core is destroyed"（`:529`）以及 `MPV_EVENT_SHUTDOWN` 时 "the client should react to this and quit with mpv_destroy() as soon as"（`:1254`，均为 VERIFIED 的片段）。可行的纯 Dart 方向是：先按现有顺序清掉 wakeup 与流桥，再让 core 自行退出、等到 `MPV_EVENT_SHUTDOWN`（带超时）后才调用销毁，使阻塞有界；公共 `void dispose()` 签名不变，另加返回 `Future` 的入口（只增不破）。**该握手能否把阻塞压到有界时间：UNVERIFIED**，须读全 `client.h:518-542` 与 `player/client.c` 的 `mp_shutdown_clients`，并做故障注入。isolate 或原生线程都是更重的方案，仅当握手方案被证伪时再议。

**C-#6** 同样零依赖：不透明 id 注册表是 Dart 侧查表改动，原生侧只接收 id。

### (d) 内存 LRU 还是磁盘缓存

**v0.1.10 只做内存缓存，不做持久化磁盘缓存。**

- 解码后的 `ui.Image` 交给 Flutter `ImageCache`：它已是带条数与字节上限的 LRU，提供在途请求去重、监听引用计数、`clear()` / `clearLiveImages()` / `evict()`；超过 `maximumSizeBytes` 的图像不入缓存（`image_cache.dart:318`，VERIFIED）。默认上限常量的具体数值 UNVERIFIED（未读到 `_kDefaultSize` / `_kDefaultSizeBytes` 的值）。
- `mpv_kit` 引擎层只需在途请求合并 + 并发上限 + 取消；字节级 LRU 仅作「同一张图被再次请求时免重新解码」的小缓存，且必须与 `ImageCache` 的预算合计，避免同一张缩略图存两份。
- 不做磁盘缓存的理由：(1) 需要缓存目录，而 `path_provider`（2.1.6，2026-06-15，publisher flutter.dev，环境 `^3.10.0` / `>=3.38.0`，VERIFIED）是新的第三方依赖，带来 6 个包；`packages/*` 目前没有任何取缓存目录的手段。(2) `flutter_cache_manager`（3.5.0）依赖 `sqflite`、`rxdart`、`http`、`uuid`、`clock`、`path_provider`（VERIFIED），对缩略图而言过重，且桌面端 `sqflite` 还需额外的原生 sqlite。(3) 持久化引入编码格式、失效策略、配额回收、原子写、损坏文件与隐私（用户媒体缩略图落盘）等一整套未测量的 I/O，与「先测量后动手」的清理阶段相悖。(4) mpv 侧缩小后单张生成成本很低，持久化只在跨重启时有收益。
- 未来的扩展点（不在本里程碑）：mpv 已有 `screenshot-to-file`（`Player.screenshotToFile`），可让**调用方**传入缓存目录，mpv_kit 自身不依赖 `path_provider`。

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| 自带 libmpv 后台实例 | `stream_thumbnail` | 仅当产品决定放弃自带 bundle 的格式覆盖、且愿意把 SDK 下限提到 Dart 3.12 / Flutter 3.44、并接受 Linux 依赖系统 FFmpeg 时 |
| 自带 libmpv 后台实例 | `fc_native_video_thumbnail` | 同上；且 Windows 无法指定时间点，基本不适用 |
| 自带 libmpv 后台实例 | `ffmpeg_kit_flutter_new` | 需要转码/剪辑等非播放功能时再议；须先过 GPL 与供应链审查 |
| `ImageDescriptor.raw` 链路 | `decodeImageFromPixels` | 仅用于一次性、可吞错的调试代码 |
| mpv 侧 `vf=scale` 预缩小 | Dart 手写缩放循环 | 仅当真实 bundle 实测证明 `vf` 在 `vo=null` 下不作用于截图帧 |
| UI isolate + 小数据量 | 后台 isolate | 仅当 (c) 的前提被证伪、且 C-#5 的握手方案也不足以消除阻塞时 |
| Flutter `ImageCache` + 引擎小字节缓存 | 磁盘缓存 | 用户明确提出跨重启秒开需求、并同意引入 `path_provider` 或自有平台通道时 |
| libmpv `quit` → `MPV_EVENT_SHUTDOWN` 握手 | 原生线程 / isolate 执行销毁 | 握手方案经故障注入证伪之后 |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| `video_thumbnail` 及全部 fork、`flutter_video_thumbnail` | 无桌面平台实现；`flutter_video_thumbnail` 许可为 `license:unknown`，无法完成许可核对 | 自带 libmpv |
| `ffmpeg_kit_flutter`（Arthenica 原版） | pub.dev 已 `discontinued` + 下架 | 不用 |
| `ffmpeg_kit_flutter_new` | Full GPL 二进制的个人 fork；与 bundle 内 FFmpeg 重复 | 不用 |
| `media_kit` | 完整播放器，自带第二份 libmpv，直接依赖 11 个包 | 不用 |
| `fvp` / mdk-sdk | `video_player` 后端，与 mpv_kit 互斥；构建期下载 SDK 归档 | 不用 |
| `image` 包 | 像素缩放可由 mpv 或引擎完成，编码不需要 | `vf=scale` / `ImageDescriptor.instantiateCodec(targetWidth:)` |
| `path_provider`、`flutter_cache_manager`、`sqflite`、任何缓存库 | v0.1.10 不做磁盘缓存 | Flutter `ImageCache` + 引擎内存缓存 |
| `Isolate` / `Isolate.run` / `compute`（在 `packages/*` 内） | 首次引入 isolate，`NativeCallable.listener` 生命周期与 `ui.Image` 跨 isolate 限制带来新的验证面 | mpv 自身线程 + 小数据量 |
| 在 `mpv_kit_video` 原生插件里加线程 | 属受保护面，仅允许缺陷级外科修复 | libmpv 握手 |
| `decodeImageFromPixels` / `decodeImageFromPixelsSync` | 吞异步错误；后者无 `rowBytes` 且下限版本存在性未证明 | `ImmutableBuffer` + `ImageDescriptor.raw` |
| `ImageProvider.loadBuffer` / `DecoderBufferCallback` | v3.7.0-1.4.pre 起 `@Deprecated` | `loadImage` + `ImageDecoderCallback` |
| `TargetPixelFormat` 显式参数 | 框架在 3.38.0 未引用，存在性未证明 | 省略该参数 |
| 把 `bgr0` 直接当 `bgra8888` | 填充字节未定义，而引擎按预乘 alpha 解释 | `screenshot-raw ... rgba` 并强制 alpha = 0xFF |
| 修改公共 `Mpv.dispose()` 的同步签名或既有关闭顺序 | 违反「公共 API 只增不破」与受保护面约束 | 新增返回 `Future` 的入口 |

## Stack Patterns by Variant

**若真实 bundle 实测确认 `vf=scale` 在 `vo=null` 下作用于截图帧（预期）：**
- 后台实例：`vo=null`、`ao=null`、`hwdec=no`、`pause`，`vf=scale` 只缩不放，`start` 定位时间点。
- 引擎输出 `Uint8List` + `width`/`height`/`stride`，格式固定 `rgba`，alpha 强制 0xFF。
- 因为数据量小，全程留在 UI isolate，不需要并发原语以外的任何东西。

**若实测证明 `vf` 不作用于截图帧：**
- 回退为全尺寸 `rgba` 捕获 + `ImageDescriptor.raw(...).instantiateCodec(targetWidth:, targetHeight:)` 由引擎缩放；此时 4K 帧的节点拷贝约 33 MB，需要先测量 UI isolate 停顿，再决定是否值得引入 isolate。
- 这是唯一可能推翻「零 isolate」结论的分支，应作为阶段内的第一个 spike。

**若 C-#5 的 `MPV_EVENT_SHUTDOWN` 握手实测不足以让阻塞有界：**
- 再评估「句柄地址交给一次性 helper isolate 销毁」的方案；在此之前不要动 isolate。

**若调用方需要跨重启缓存：**
- API 预留可选的调用方目录参数，配合既有 `screenshotToFile`；mpv_kit 不自行解析目录。

## Version Compatibility

| Package A | Compatible With | Notes |
|-----------|-----------------|-------|
| `dart:ui` 图像 API（`ImmutableBuffer`、`ImageDescriptor.raw`、`instantiateCodec`、`TargetImageSize`、`allowUpscaling`） | Flutter 3.38.0 起（VERIFIED：该 tag 的框架源码已使用） | 与 `mpv_kit_video` 声明的 `flutter: ">=3.38.0"` 一致 |
| `TargetPixelFormat`、`decodeImageFromPixelsSync` | 3.50.1 存在；3.38.0 存在性 UNVERIFIED | 不得在 `packages/*` 使用 |
| `ImageProvider.loadImage` + `ImageDecoderCallback` | Flutter 3.38.0 | `loadBuffer` / `DecoderBufferCallback` 已弃用 |
| `screenshot-raw <flags> <format>` 四格式 | mpv 0.42.0（client API 2.6） | 旧版 libmpv 是否接受第三参数 UNVERIFIED；引擎应对命令失败回退到默认 `bgr0` 并在 Dart 侧 swizzle |
| `stream_thumbnail`、`fc_native_video_thumbnail` | Dart ^3.12.0 / Flutter >=3.44.0 | 高于本仓库下限，且不应引入 |
| `ffmpeg_kit_flutter_new` | Dart ^3.11.0 / Flutter >=3.41.0 | 同上 |
| `path_provider` 2.1.6 | Dart ^3.10.0 / Flutter >=3.38.0 | 与本仓库兼容，但 v0.1.10 不引入 |
| 本机 Flutter 3.50.1 / Dart 3.14.0 | 高于包下限 | 本地验证结果不代表 3.38.0 行为；下限验证用 `git show 3.38.0:<path>` 或 CI 矩阵 |

## Sources

- 本机 Flutter SDK 源码 `D:/flutter`（3.50.1）：`bin/cache/pkg/sky_engine/lib/ui/painting.dart`（`PixelFormat`、`ImmutableBuffer`、`ImageDescriptor`、`decodeImageFromPixels`、`instantiateImageCodecWithSize`）、`packages/flutter/lib/src/painting/{image_provider,image_stream,image_cache,binding}.dart`；`git show 3.38.0` 的框架源码 — **VERIFIED（一手）**。
- 仓库代码 `D:/mpv_kit`：`packages/mpv_kit/lib/src/{core/mpv.dart,core/stream_bridge.dart,ffi/library.dart,player/player.dart,player/models.dart}`、四个 `pubspec.yaml`、`example/pubspec.yaml` — **VERIFIED（一手）**。
- vendored mpv 0.42.0 `D:/mpv_kit/native/mpv`：`MPV_VERSION`、`include/mpv/client.h`、`player/screenshot.c`、`player/command.c`、`DOCS/man/input.rst` — **VERIFIED（一手）**。
- pub.dev API（2026-12-04 实测）：`/api/packages/<name>`、`/score`、`/advisories`，覆盖 `video_thumbnail`、`video_thumbnail_gdx_plus`、`get_video_thumbnail`、`video_thumbnail_gen`、`stream_thumbnail`、`fc_native_video_thumbnail`、`flutter_video_thumbnail`、`ffmpeg_kit_flutter`（及 `-min`、`-full_gpl`）、`ffmpeg_kit_flutter_new`、`media_kit`、`media_kit_video`、`media_kit_libs_{windows_video,linux,macos_video}`、`fvp`、`path_provider`、`flutter_cache_manager` — **VERIFIED（一手 JSON）**。
- pub.dev 包页面（`stream_thumbnail`、`fc_native_video_thumbnail`、`fvp` 的 README 原文）— **VERIFIED（页面文本）**。
- WebSearch 摘要：FFmpegKit 退役时间线、`video_thumbnail` open issue 数、media-kit 仓库归档 — **CLAIMED（第三方转述，2026-12-04）**。
- Context7 — 不可用（无 MCP、无 CLI、禁止自动下载），已由本机 SDK 源码替代。

## 未完成 / 留给阶段研究

全部因运行中断或 GitHub 不可达未能完成，按对路线图的影响排序：

1. **`vf=scale` 在 `vo=null` 下是否作用于 `screenshot-raw` 帧**（`DOCS/man/vf.rst` 查询因 shell 引号报错失败）。这是 (c)「不需要 isolate」的前提，应作为缩略图阶段的第一个真实 bundle spike，三平台各跑一次。
2. **C-#5 握手语义**：只读到 `client.h` 的片段（`:512`、`:529`、`:532`、`:1254`），未读全 `mpv_terminate_destroy` 文档段与 `player/client.c` 的 `mp_shutdown_clients`；「等 `MPV_EVENT_SHUTDOWN` 后销毁可使阻塞有界」是推断。
3. **`rgba`/`bgra` 的 alpha 字节取值**（libswscale 源码不在本机）。
4. **Flutter 引擎对原始图像的缩放在哪个线程执行**（引擎 C++ 源码不可得）。
5. **`ImageCache` 默认上限常量的数值**，以及 `node.dart` 对 `MPV_FORMAT_BYTE_ARRAY` 的解码结果是否已是 `Uint8List`（`MpvScreenshot.data` 类型是 `List<int>`）。
6. **GitHub 仓库活跃度**：所有候选包的最近提交日期、open issue 数、archived 状态均未核实；`mdk-sdk` 的许可、`ffmpeg_kit_flutter_new` 二进制的实际许可与安全公告亦未核实。
7. **HDR / 10-bit 来源的缩略图色彩**：软件截图路径是否做 tone mapping 未查（`vf=format` 的 tone-mapping 选项、`vf.rst`）。
8. **竖拍视频的旋转**：`video-params/rotate` 在 0.42.0 的字段名与缩略图朝向处理未查。
9. **media_kit 的 arm64 覆盖与捆绑 libmpv 版本**。
10. FLKE 竞态涉及的上游 issue 与 `dispatch.c` 顺序语义不在本次范围内，未查。

---
*Stack research for: mpv_kit v0.1.10 — 缩略图、生命周期加固与清理的依赖面*
*Researched: 2026-12-04*
