Replaces the v0.1.8-era ARCHITECTURE.md (dated 2026-11-29)

# Architecture Research

**Domain:** Brownfield Flutter libmpv 插件（三包 Dart workspace）——v0.1.10 新特性（THMB 缩略图、C-#5 异步拆除、C-#6 句柄守卫、FLKE 测试竞态）如何接入既有架构而不触碰受保护的 `RenderBackend` 生命周期
**Researched:** 2026-12-04
**Confidence:** HIGH（凡标 VERIFIED 的结论均逐行读自 vendored mpv v0.42.0 与本仓库）；社区反馈部分未采集，一律 CLAIMED / UNVERIFIED，见文末

> **标注约定**：**VERIFIED** = 本次逐行读到源码/文档（引用为 `path:line`，`native/mpv/` 下为 vendored mpv，其余为仓库相对路径）；**CLAIMED** = 第三方或既有知识中的说法，本次未取证；**UNVERIFIED** = 未能确认。
> **行号基准**：仓库 HEAD `897706d`（`feat/mpv-master-upgrade`）；`native/mpv` = 官方 v0.42.0 + 7 补丁。
> **路径更正**：任务描述中的 `DOCS/man/client.rst` 在 v0.42.0 树中不存在（全树无 `client.rst`）；client API 契约文本在 `native/mpv/include/mpv/client.h` 的 doc comment 里，`DOCS/man/libmpv.rst:1-16` 只是指路。下文一律引用 `client.h`。
> **采集状态**：外部来源（mpv issue tracker、Flutter engine、其他 libmpv binding、Dart SDK 文档）本次**未能联网取证**（运行被用量上限截断）。用户要求优先的「社区已报告问题」因此缺席，全部列入文末「未完成」，不得把本文当作社区证据。

## Standard Architecture

### System Overview

```
┌──────────────────────────── App（example / 下游） ────────────────────────────┐
│  PlaylistSection（example/lib/debug_playback_sections.dart，接入点）           │
├──────────────── packages/mpv_kit_video（Flutter 插件 + 原生胶水） ─────────────┤
│  ┌───────────────────┐ ┌──────────────────┐ ┌─────────────────────────────┐  │
│  │ MpvVideoController│ │ Anime4k /        │ │【新增】MpvThumbnails 便利层  │  │
│  │ （method channel，│ │ Anime4kAutoTier  │ │ ui.Image / ImageProvider /  │  │
│  │  已有先例）        │ │ （Flutter 层先例）│ │ widget；on-demand + 整表    │  │
│  └────────┬──────────┘ └────────┬─────────┘ │ 预生成 + 进度流               │  │
│           │ textureId（已是     │ Binding    └──────────────┬──────────────┘  │
│           │ 不透明 id）         │ 注入 seam                 │ MpvScreenshot    │
│  ┌────────┴──────────────────────────────────────────────┴────────────────┐  │
│  │ native plugin：instances_ 注册表 + VideoRenderer + RenderBackend       │  │
│  │ （受保护面：架构与状态机不动，仅缺陷级外科修复）                          │  │
│  └────────────────────────────────────────────────────────────────────────┘  │
├──────────────── packages/mpv_kit（纯 Dart，无 Flutter import） ───────────────┤
│  ┌──────────┐ ┌──────────┐ ┌────────────────────────┐ ┌───────────────────┐  │
│  │ Player   │ │ Mpv      │ │【新增】ThumbnailEngine │ │【新增】native lease│  │
│  │（修改：  │ │（修改：  │ │  + ThumbnailCache(LRU) │ │  registry（C-#6）  │  │
│  │ dispose  │ │ C-#5     │ │  + 单 FIFO 解码队列     │ └─────────┬─────────┘  │
│  │ 走异步） │ │ teardown）│ └───────────┬────────────┘           │            │
│  └────┬─────┘ └────┬─────┘              │                        │            │
│       │            │                    │                        │            │
│  ┌────┴────────────┴────────────────────┴────────────────────────┴─────────┐  │
│  │ MpvLibrary.open（Dart static 缓存 = 每 isolate 一份，不是每进程一份）     │  │
│  └────────────────────────────────┬─────────────────────────────────────────┘  │
├───────────────────────────────────┼───────────────────────────────────────────┤
│  libmpv（进程内一份）             │                                             │
│  ┌──────────────────────┐  ┌─────┴─────────────────────────────────────────┐  │
│  │ 播放 core（vo=libmpv）│  │ headless core × N（vo=null / ao=null / idle）  │  │
│  │ core/VO/demux/opener │  │ 缩略图专用，各线程属 mpv；Dart 只发命令、等事件  │  │
│  └──────────────────────┘  └───────────────────────────────────────────────┘  │
└───────────────────────────────────────────────────────────────────────────────┘
```

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| `ThumbnailEngine`【新增，`mpv_kit`】 | 拥有 headless `Mpv` 实例、单 FIFO 解码队列、并发上限、LRU 缓存、取消；输入 URI + 时间点 + 目标尺寸，输出 `MpvScreenshot` | 纯 Dart；每 worker 槽位一个 `Player(options: {'vo':'null','ao':'null',…})`；惰性创建 + 空闲超时自毁 |
| `ThumbnailCache`【新增，`mpv_kit`】 | 以 `(source, 时间桶, 尺寸)` 为键的内存 LRU，容量按字节计 | 纯 Dart `LinkedHashMap`，无需第三方依赖 |
| `MpvThumbnails` / `ImageProvider` / widget【新增，`mpv_kit_video`】 | `MpvScreenshot` → `ui.Image`；订阅 `Player.playlistEvents` 做按需 + 整表预生成与进度流 | 照抄 `Anime4kAutoTier` 形态：构造零副作用、`start()` 显式开启、注入 Binding seam（`packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:102-130, 435-443, 480-501`） |
| `Mpv`【修改，`mpv_kit`】 | C-#5：dispose 拆成「同步序言 → 线程外 core 拆除 → isolate 内尾声」；C-#6：native lease 计数 | `packages/mpv_kit/lib/src/core/mpv.dart:257-302` |
| `Player`【修改，`mpv_kit`】 | `dispose()` 改走异步拆除（签名不变，已是 `Future<void>`） | `packages/mpv_kit/lib/src/player/player.dart:1347-1401` |
| `MpvVideoController.create`【修改，`mpv_kit_video`】 | C-#6：发 `create` 前 acquire lease，回包/回滚后 release | `packages/mpv_kit_video/lib/src/video_controller.dart:171-261` |
| native plugin `Create` / `instances_`【修改，契约只增】 | 记录 lease id；未知/陈旧 id 走拒绝路径 | `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:322-399, 550`（linux/macos 同契约） |
| `VideoRenderer` / `RenderBackend` 生命周期【不动】 | 渲染线程 join、render context 释放、延迟释放契约 | `packages/mpv_kit_video/src/video_renderer.cc:299-322, 610-696`；`src/render_backend.h:76-108` |
| `removeById` 与 `playlist_test.dart`【修改】 | FLKE：消除「同步读排在未 awaited 的异步写之后」的隐式假设 | `packages/mpv_kit/lib/src/player/player.dart:1062-1128`；`test/playlist_test.dart:579-611` |

## Recommended Project Structure

```
packages/
├── mpv_kit/lib/src/
│   ├── core/
│   │   ├── mpv.dart                 # 【修改】C-#5 三段式 teardown；C-#6 lease 计数
│   │   └── native_lease.dart        # 【新增】Mpv ↔ 原生使用方之间的 pin/lease（纯 Dart）
│   ├── player/
│   │   ├── player.dart              # 【修改】dispose() 走异步拆除；removeById 读路径（可选）
│   │   ├── models.dart              # 【不动】MpvScreenshot（:857-897）即引擎输出类型
│   │   └── anime4k.dart             # 先例：能力在纯 Dart 层
│   └── thumbnail/                   # 【新增】与 player/ 平级：它不属于 Player 的播放状态
│       ├── thumbnail_engine.dart    # 队列、并发上限、取消、worker 生命周期
│       ├── thumbnail_cache.dart     # LRU（按字节）
│       └── thumbnail_request.dart   # 请求/结果/进度类型
├── mpv_kit/test/
│   ├── thumbnail_test.dart          # 【新增】真实 libmpv，vo=null（沿用 playlist_test 的 headless 形态）
│   └── playlist_test.dart           # 【修改】FLKE 根因加固
├── mpv_kit_video/lib/src/
│   ├── thumbnail/
│   │   ├── thumbnails.dart          # 【新增】Player + Engine 绑定、整表预生成、进度流
│   │   └── thumbnail_image.dart     # 【新增】ui.Image 转换、ImageProvider、widget
│   ├── anime4k/anime4k.dart         # 先例：门控 facade + AutoTier + Binding seam
│   └── video_controller.dart        # 【修改】create 加 lease
```

### Structure Rationale

- **`thumbnail/` 放在 `mpv_kit/lib/src/` 而非 `player/` 下：** 引擎不持有播放 `Player`，只持有自己的 headless 实例；把它塞进 `player/` 会诱导它读播放核心的状态。与 `Anime4k` 同理——能力（模式表、门控）在纯 Dart 层，Flutter 相关（`rootBundle`、`controller.reason`）才进 `mpv_kit_video`（`packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:1-4, 437-441`）。
- **`thumbnail_image.dart` 必须在 `mpv_kit_video`：** `dart:ui` 在纯 Dart 包里不可用；与 shader 资产解包只能放在 Flutter 层是同一条理由。
- **`native_lease.dart` 独立成文件：** 它是 `Mpv` 的生命周期原语，C-#6 只是第一个使用方；缩略图 worker 若日后要交给别的原生消费者也可复用。

## Architectural Patterns

### Pattern 1: 缩略图用专属 headless `Mpv` 实例 + 单 FIFO 队列（不要用子客户端）

**What:** 引擎自己 `mpv_create` 出 `vo=null / ao=null / idle=yes` 的独立 core，解码、seek、`screenshot-raw` 全在它的线程上做；Dart 侧只有一个队列和并发上限。

**When to use:** 任何「在不干扰播放的前提下，对任意时间点取帧」的需求。

**为什么子客户端不可行（VERIFIED）：**
- `mpv_create_client` 的新句柄只有「自己的事件队列、request_event 状态、log 状态、被观察属性集合、异步操作状态」，「其余一切共享」（`native/mpv/include/mpv/client.h:544-548`）。播放列表、当前文件、播放位置、解码器、唯一的 `mpctx->video_out` 都是 core 级状态；子客户端 seek 就是 seek 用户的播放。
- `screenshot-raw` 取的是这个 core 当前 VO 里的帧：`screenshot_get` 先查 `mpctx->video_out->config_ok`，再 `VOCTRL_SCREENSHOT`，失败则 `vo_get_current_frame`（`native/mpv/player/screenshot.c:345-382`；`video/out/vo.c:1467-1476`）。它不是「任意时间点的解码器」，无法在播放 core 上取别的时刻。
- 生命周期被绑死：子客户端必须先于 owner 被 `mpv_destroy`，否则 `mpv_terminate_destroy` 的 join 永不返回（`mpv.dart:146-151` 的注释；`native/mpv/player/client.c:548-583` 的循环以 `num_clients == 0` 为条件）。
- 子客户端唯一合理的用途是不干扰播放的只读查询（例如元数据），与缩略图无关。

**可行性证据（VERIFIED，源码级）：** `vo=null` 是真实 VO，`reconfig` 返回 0、`control` 不实现 `VOCTRL_SCREENSHOT`（`native/mpv/video/out/vo_null.c:61-64, 75-86`），于是走软件回退 `vo_get_current_frame`；仓库已有 headless 截图测试（`packages/mpv_kit/test/player_test.dart:198-209`、`stream_bridge_test.dart:129-139`）。同进程双 core 有先例（`packages/mpv_kit/test/mpv_test.dart:117-128`，第一个 core 存活时再 `Mpv.create`）。

**与 `Player.dispose` 的关系：** 引擎不引用播放 `Player` 的句柄，`Player.dispose()` 不需要等引擎。反向依赖要处理：`mpv_kit_video` 便利层订阅 `player.playlistEvents`，必须在 player dispose 前退订并等在途 tick（`Anime4kAutoTier.stop` 的形态，`anime4k.dart:610-627`）。

**与热重启的关系：** Dart static 重置而 native core 存活（`.planning/codebase/CONCERNS.md:155`）。引擎因此**不做 Dart static 单例**：由 app 持有，惰性创建，空闲超时即 `dispose` 掉 headless 实例——没有在途任务时就没有 core 可泄漏，把泄漏面压到「恰好在生成时重启」。

**Trade-offs:** 每个 headless core 带来 core/VO/demuxer/opener 线程与内存，直接顶在 Working Set < 250 MB 硬门禁上（`.planning/PROJECT.md` 硬门禁）→ 并发上限默认 1，上限可配；缩放交给 mpv（`vf=scale`，UNVERIFIED，见文末）而不是 Dart，避免 4K 一帧 33 MB 经 `mpv_node` 拷进 UI isolate 后再缩。

**Example:**
```dart
final engine = ThumbnailEngine(concurrency: 1);
final shot = await engine.generate(uri, const Duration(seconds: 42),
    maxEdge: 320, cancelToken: token); // → MpvScreenshot?
```

### Pattern 2: 三段式 teardown——同步序言 → 线程外 core 拆除 → isolate 内尾声

**What:** `Mpv.dispose()` 现有的关闭顺序原样保留，只把中间那一步（`mpv_terminate_destroy`）挪出平台线程。

**When to use:** C-#5。这是唯一不动 `RenderBackend` 生命周期能做到「平台线程有界阻塞」的改法。

**libmpv 的拆除契约（全部 VERIFIED，逐条对应源码）：**

1. `mpv_terminate_destroy` = `mp_destroy_client(ctx, true)`（`client.c:541-544`），依次做：
   - 同步发 `quit` 命令（`client.c:439-440`）——走 `mp_dispatch_lock`，要求 core 线程活着且在 `mp_dispatch_queue_process` 里（`client.c:517-518` 的注释；`misc/dispatch.c:364-399`）；
   - 标记 `destroying`、释放被观察属性（`client.c:442-454`）；中止本 client 的异步工作（`:456`）；
   - `mpv_wait_async_requests`——**无超时**地等到本句柄全部异步请求回复完（`:461`；实现 `:397-403`）；
   - 从 client 列表摘除、销毁 `wakeup` 条件变量与两把锁、`talloc_free(ctx)`（`:466-490`）——**句柄指针自此刻起失效**；
   - 最后一个强引用成为 terminator（`:492-505`）；设 `stop_play = PT_QUIT`、`terminate_core_thread = true`、`mp_thread_join(core_thread)`，再在**调用线程**上 `mp_destroy(mpctx)`（`:516-533`；`player/main.c:178-219`，AO/VO uninit 在这里）。
2. `mpv_destroy` = `mp_destroy_client(ctx, false)`：少一步 `quit`；它是最后一个强句柄时**同样会**终止 core 并阻塞（`:495-500`）。子客户端在 owner 存活时销毁才是不阻塞的。
3. 第二个 terminator 不阻塞：「If another mpv_handle already called mpv_terminate_destroy(), this call will not actually block」（`client.h:533-535`；`client.c:503-504`）。官方给出的异步销毁路径是「先发 `quit`，再对 `MPV_EVENT_SHUTDOWN` 作出反应」（`client.h:530-532`）——注意它只缩短 join，`mp_destroy` 仍在 terminator 线程上跑。
4. `mpv_wait_event`：同一句柄同时只允许一个线程调用（`client.h:1699-1704`）；返回的指针「valid until the next mpv_wait_event() call, or until the mpv_handle is destroyed」（`client.h:1713-1718`）。实现里 `wait_wakeup` 会**松开 `ctx->lock`** 等条件变量（`client.c:363-375, 962`），而拆除路径在 `:478-480` 销毁的正是这把条件变量和两把锁、`:485` 释放内存。**另一线程在 `mpv_wait_event` 阻塞期间销毁 = use-after-free**；timeout 为 0 只是「可从 render API 线程调用」（`client.h:1706-1707`），不是跨线程销毁的许可。
5. `mpv_set_wakeup_callback`：回调「will be called from foreign threads」，「must return as soon as possible」，「not allowed to call any client API functions inside of the callback」，可能重入，「Only one wakeup callback can be set」（`client.h:1737-1773`）。写与调用都在 `wakeup_lock` 下（`client.c:377-385`、`:348-360`）→ **`mpv_set_wakeup_callback(ctx, NULL, NULL)` 返回之后，wakeup 回调不可能再被调用**。现有序言在 `mpv.dart:277` 先做这一步是对的，而且仅这一步就足以让 wakeup 的 `NativeCallable` 提前关闭是安全的。
6. `mpv_wakeup`：置 `queued_wakeup` 并唤醒，下一次 `mpv_wait_event` 立即返回（`client.h:1722-1735`；`client.c:973-979`）。它是句柄调用，受第 4 条约束；`Mpv._drain` 用 timeout 0（`mpv.dart:756-778`），dispose 内部并不需要它。
7. 流桥：`mpv_kit_stream_shutdown` 返回后 `request_fn` 绝不再被调用，并释放所有在等的 mpv 线程（`native/patches/0006-…patch` 的 `stream_bridge.h` 契约与 `stream_bridge.c` 的 `abandoned()` / `mpv_kit_stream_shutdown`）。`stream_cb` 回调必须保持有效直到 `mpv_terminate_destroy` 返回（`native/mpv/include/mpv/stream_cb.h:68-74`）。
8. render context 必须先于 core 释放：core 销毁时仍存在 render context → **`abort()`**「Broken API use: mpv_render_context_free() not called」（`client.c:195-200`）。`mpv_render_context_free` 会 `while (in_use) mp_dispatch_queue_process(ctx->dispatch, INFINITY)` 等 VO 释放，并依赖 core 线程处理 `kill_video_async`（`native/mpv/video/out/vo_libmpv.c:261-296`）。两步**必须严格串行**，不能因为拆到不同线程而重叠。
9. VO 等宿主有界：`flip_page` 等 render / 等 present 各到同一个 **200 ms** 截止时间，超时记日志并丢帧（`vo_libmpv.c:526-577`；锁序与超时说明 `:39-59`）。
10. core 线程的 `mp_shutdown_clients`：等到没有 client 且没有 `outstanding_async`；2 秒后强制中止异步工作，但循环本身**没有总超时**（`client.c:548-583`）。

**「30 s」的更正（VERIFIED，源码分析，未实测）：** CONCERNS #5 写的是「a wedged demuxer/GPU wait can stall the platform thread for up to the 30 s stream-bridge read timeout」（`.planning/codebase/CONCERNS.md:15, 89-90`）。源码显示：`cmd_stop` 只置 `stop_play` 立即返回（`native/mpv/player/command.c:6706-6724`）；demuxer 的强制终止只是触发 cancel（`native/mpv/demux/demux.c:1197-1202`），core 在 `mp_idle` 里循环到 demuxer 线程真正退出（`player/loadfile.c:133-190`，`demuxer-termination-timeout` 默认 0.1 s，`options/options.c:1058`）；一个已被 Dart **claim**（`_b.begin` 返回 1）的读不会被 cancel 放弃，只会被 `shutdown` 放弃（patch 0006 `abandoned()`）。而 `Mpv.dispose()` 在 `terminateDestroy` 之前已对每座桥 `shutdown()`（`mpv.dart:280-283`）。所以 30 s 是「`stop` 到达 idle」以及**任何跳过或重排 bridge shutdown 的拆除**的上界，不是现有 `Mpv.dispose()` 的上界。现有顺序真正无界的点是第 1 条的 `mpv_wait_async_requests`、第 10 条的 join，以及 `cancel_open` 对 opener 线程的无超时 join（`loadfile.c:1325-1332`）。C-#5 的价值因此是「把不确定长度的 core 拆除移出平台线程」，而不是「修一个 30 s 的 bug」。

**从别的线程销毁时，客户端必须保证：**
- (G1) 销毁开始时没有任何线程在该句柄的任何 API 调用里，包括 `mpv_wait_event`（`client.h:525-526`：「it's not safe to call other functions concurrently on the same context」）；
- (G2) 注册给 core 的回调代码与数据在返回前一直有效（wakeup 已置空或未关闭；流桥已 `shutdown`；render context 已释放）；
- (G3) 子客户端先销毁；
- (G4) 调用线程可以无限期阻塞——API 层没有超时。

**Dart 侧为何可以做到 G1（VERIFIED）：** 现有设计里对句柄的访问全部来自创建它的 isolate，且 `mpv_wait_event` 一律 timeout 0；每个公共入口先过 `_ensureAlive`（`mpv.dart:732-735`）。Dart 单 isolate 内没有并发的在途调用，所以 `dispose()` 一旦把 `_disposed` 置真，就不可能再有 Dart 侧调用进入句柄；剩下的只有 native 回调，由 G2 覆盖。

**推荐做法：`Isolate.run` 一次性 helper（不要常驻 helper isolate）。**
- 序言（UI isolate，同步）：`_disposed = true` → 子客户端 → `setWakeupCallback(NULL)` → 每座桥 `shutdown()`（现有顺序，`mpv.dart:257-282`）。
- 中段：`await Isolate.run(() => terminate(addr, libPath))`。闭包只能捕获 `int`（`handle.address`）和 `String?`（`MpvLibrary.resolvedPath`），不能捕获 `this`（`Mpv` 持有 `NativeCallable`，不可发送——CLAIMED，Dart 语义，未在 SDK 源码取证）。helper 在自己的 isolate 里 `MpvLibrary.open(path:)`：缓存是 Dart static，**每 isolate 一份**（`packages/mpv_kit/lib/src/ffi/library.dart:32, 49`——文档写「进程内唯一的 libmpv 实例」，对「库只映射一次」成立，对「缓存对象」不成立）；`DynamicLibrary.open` 同一文件得到同一模块，符号地址一致。
- 尾声（UI isolate）：`_wakeup.close()`、桥 `close()`、pending 以错误完成、关闭观察流（`mpv.dart:284-301`）。`NativeCallable.close()` 须在创建它的 isolate 上调用（CLAIMED）。
- 公共 API 只增不破：保留 `void dispose()` 同步语义，新增 `Future<void> disposeAsync()`；`Player.dispose()` 已是 `Future<void>`（`player.dart:1347-1351`），内部改走异步路径（`player.dart:1380-1382`），调用方无感。
- 有界等待：序言完成后 native 已不可能再调用进 Dart（第 5、7 条），所以尾声可以**不等中段结束**就执行，给平台线程一个硬上界；中段的 helper 只持有两个整数/字符串，结束后自然退出。代价是 `Player.dispose()` 完成时 core 可能尚未消失——若采用，必须以显式 API（例如 `coreDisposed`）和文档说明，不能默默弱化契约。
- 失败回退：isolate 起不来（内存不足等）→ 退回同步路径。
- 不选「常驻 helper isolate」：dispose 是低频操作，为它维护一个有生命周期的常驻 isolate 不划算，还会把热重启时「helper 正卡在 native 调用里」变成新的未知数（UNVERIFIED）。
- 不选「只加超时、不移线程」：`mp_destroy` 仍在调用线程上执行。

**与插件自身 teardown 的交互（VERIFIED）：** `Player._dispose()` 先逐个 `await` dispose hook（`player.dart:1369-1376`）；controller 的 `dispose` 经 method channel 进入插件 `Stop()` → `renderer.reset()` → `~VideoRenderer` 置 `quit_` 并 join 渲染线程（`windows/mpv_kit_video_plugin.cpp:305-318, 403-410`；`src/video_renderer.cc:299-306`），render context 在渲染线程退出前释放（`video_renderer.cc:688-695`）。这个 join 留在平台线程上，属于受保护面，C-#5 **不碰**。它的上界 ≈ 在途那一帧的 GPU 等待（D3D11 `kWaitTimeoutMs = 1000`，`windows/d3d11_backend.cpp:46`；每帧两次等待）+ `mpv_render_context_free`。**更正**：`kMaxBackoff{5000}` 不是 join 的上界——`quit_` 在等待谓词里（`video_renderer.cc:622-635`），退避期会被立即唤醒（todo 文件 `2026-12-03-dispose-async-teardown-redesign.md:24-27` 的表述应据此修正）。顺序不变量「hook 先于 core」由 `Player._dispose()` 的 await 保证，C-#5 之后依然成立；若同时落地 Pattern 3 的 lease，这条不变量还会在 `Mpv` 层多一道保险。

**Example:**
```dart
void dispose() { _disposePrologue(); _terminateSync(); _disposeEpilogue(); }
Future<void> disposeAsync() async {
  _disposePrologue();
  final addr = handle.address, lib = MpvLibrary.resolvedPath;
  await Isolate.run(() => _terminateIn(addr, lib));
  _disposeEpilogue();
}
```

### Pattern 3: 边界只传不透明 id，`create` 窗口用 lease 钉住 core

**What:** method channel 上 `create` 之后的所有调用已经是 `textureId`（不透明）+ native `instances_` 注册表；补上 `create` 这一跳的有效性保证。

**When to use:** C-#6。

**现状（VERIFIED）：**
- 裸地址只在 `create` 出现：`'handle': player.mpv.handle.address`、`'symbols': [lib.lookup<Void>(s).address…]`（`video_controller.dart:186-190`）；native 在 `Create` 里解引用（`mpv_kit_video_plugin.cpp:350-351`；`linux/mpv_kit_video_plugin.cc:299, 321`；`macos/Classes/MpvKitVideoPlugin.mm:326, 356`）。`VideoRenderer` 把它存成 `const handle_`（`src/video_renderer.h:192`），但只在 `Start` 用一次（`video_renderer.cc:370`）。
- 其余方法都已按 `textureId` 查 `instances_`，查不到报 `no_texture`（`mpv_kit_video_plugin.cpp:252-255, 550`）；Dart 侧 `_live` 也是按 `textureId`（`video_controller.dart:152`）。
- 符号表不全 → `bad_symbols`（`:331-332`）。插件不链接 libmpv，只拿 Dart 解析好的地址（`src/mpv_api.h:1-3`）。

**为什么 dispose 之后会陈旧：** `mpv_terminate_destroy` 释放句柄内存（`client.c:485`）和整个 `mpctx`（`main.c:218`），那个 int 从此是悬空地址。窗口是真实存在的：`create` 是异步的（`video_controller.dart:186` await 通道），而 controller **成功之后**才注册 dispose hook（`:225`）；`Player.dispose()` → `mpv.dispose()` 同步释放 core（`player.dart:1380-1382`）。若 dispose 落在「消息已发出」与「native 用指针」之间，native 解引用已释放内存。今天没有任何守卫（`Mpv.handle` 是公开裸字段，`mpv.dart:137-138`）。

**为什么热重启之后会陈旧：** Dart static 重置（`MpvLibrary._bindings`、`MpvVideoController._live`、`_handlerInstalled`），而 native 的 `instances_`、渲染线程、core、纹理都在（`CONCERNS.md:155`）。此时旧 core 是**泄漏而非释放**，旧句柄地址指向的仍是有效内存，只是属于一个孤儿 core；符号地址稳定（同一模块）。热重启后的真实风险因此是：(i) 每次重启泄漏一整套 native 播放器（CONCERNS #3，已在 `video_controller.dart:203-206` 记录为 wontfix）；(ii) 旧 isolate 已发出、尚未处理的 `create`；(iii) **UNVERIFIED 假设**——孤儿 core 的 `wakeup_cb` 仍指向已死 isolate 的 `NativeCallable.listener` trampoline，该 core 之后一旦有事件就会调用已释放的代码（`client.c:348-360`）。(iii) 需要先做复现，确认前不得当作缺陷登记。

**设计（外科范围内，契约只增）：**
1. `mpv_kit` 新增 lease：`Mpv` 在创建时分配单调且不复用的 `nativeId`；提供 acquire/release（建议 `int acquireNativeLease()` / `void releaseNativeLease(int)`，命名阶段内定稿）。`Mpv.dispose()` 的异步路径在 lease 未清零时**有界等待**后才进入中段；lease 持有期间 core 不可能被释放。
2. `MpvVideoController.create` 在 `invokeMethod('create')` **之前** acquire，在回包或 `_rollback` 之后 release。这样「create 在途时 player dispose」从 UAF 变成有类型的失败。
3. 通道：`create` 增加 lease/native id 字段（只增）。**裸句柄地址无法彻底移除**——插件不链接 libmpv，没有 native 侧能把 id 解析成 `mpv_handle*` 的注册表；所以策略是「保留地址，但用 lease 让它在被解引用的那一刻可证明有效」，并由 native 按 id 记账、`dispose` 后永不复用。
4. 拒绝/降级路径与故障测试：在途 create + player dispose → create 以有类型错误失败、native 零解引用；对 native 不认识的 id 调 `dispose` → 干净 no-op（`video_controller.dart:266-272` 已吞掉）；热重启模拟（陈旧 `_live` 对 native 注册表）→ 走 `no_texture`。
5. id 碰撞：热重启后新 isolate 的计数器从头开始，而 native 可能仍留着旧 isolate 的同号实例 → id 必须带 per-isolate epoch（随机数或微秒时间戳 + 计数）。
6. 可选加固（需阶段研究）：`_installHandler()` 每个 isolate 只跑一次（`video_controller.dart:307-323`），可在此处发一个「认领/清扫孤儿」方法，让 native 对不属于本 isolate 的实例走既有 `Stop` + `UnregisterTexture` 路径。孤儿 core 仍存活，所以第 8 条的前提（core 线程在）成立；但这触及插件的 dispose 路径，是否仍算「缺陷级外科」须由用户裁定。
7. 不用 `NativeFinalizer` 解决热重启：Phase 29 已判定 wontfix，理由是「a finalizer would race the plugin's destructor ownership-move teardown」（`CONCERNS.md:13`）；finalizer 在 isolate 关闭时不保证运行（CLAIMED，未在 SDK 源码取证）。lease 注册表取代它覆盖在途窗口。
8. 其他 binding 的做法：media_kit 把方向反过来——native 只创建 surface，render context 在 Dart 侧用 FFI 创建，mpv 句柄从不过通道（CLAIMED，凭既有知识，本次未核实其源码）。它能彻底去掉裸指针，但会重排受保护的渲染创建路径，超出 v0.1.10 的外科许可，不推荐。

**Trade-offs:** lease 把一条靠 `Player._dispose()` 顺序维持的隐含不变量变成 `Mpv` 层的显式计数，代价是 `create` 多一次 acquire/release，以及 `dispose` 多一个可能等待的点。

**Example:**
```dart
final lease = player.mpv.acquireNativeLease();
try {
  final r = await _channel.invokeMapMethod<String, Object?>('create',
      {'lease': lease, 'handle': player.mpv.handle.address, 'symbols': syms,
       'renderer': requested.wireName});
} finally {
  player.mpv.releaseNativeLease(lease);
}
```

## Data Flow

### Request Flow

```
缩略图（新增）
[App: 列表项可见] → MpvThumbnails.generateFor(entry)
    → ThumbnailCache 命中？ → 直接返回
    → 否则入单 FIFO 队列 → worker 槽位（headless Player：loadfile(start=t) → 等就绪事件
      → screenshot-raw → MpvScreenshot）→ 写缓存 → 进度流
    → mpv_kit_video：MpvScreenshot → ui.Image → ImageProvider → widget

C-#5 拆除（修改后）
[Player.dispose()] → dispose hooks（controller：native 释放 render context，平台线程，有界）
    → 取消订阅 → Mpv 序言（_disposed / 子客户端 / 置空 wakeup / 流桥 shutdown）
    → [Isolate.run] mpv_terminate_destroy（线程外）∥ 尾声可在有界等待后先行
    → 关闭各状态流
```

### State Management

```
mpv core（唯一真值）
   │ 观察属性（合并：只保留最新值）
   ▼
MpvState<T>（投影，绝不作真值）   ← removeById 的教训：读真值要用与写入同序的路径
   │
   ├─ ThumbnailCache（Dart 自有的派生数据；键 = source + 时间桶 + 尺寸；可随时丢弃重建）
   └─ Mpv lease 计数（生命周期原语，不是播放状态）
```

### Key Data Flows

1. **缩略图取帧：** URI 与时间点从播放 `Player` 的播放列表投影读出，但解码发生在另一个 core；两条数据流只在 URI 处相交。
2. **C-#6 的 create：** 以前是「发地址 → native 用」两步之间无保障；以后是「acquire → 发地址 → native 用 → release」，`Mpv.dispose()` 看到 lease > 0 就不进入中段。
3. **C-#5 的关闭顺序不变量：** 置空 wakeup → 流桥 `shutdown` → 销毁 core → 关闭 `NativeCallable`，前两步在 UI isolate 同步完成，第三步在线程外，第四步回到 UI isolate。

## Scaling Considerations

| Scale | Architecture Adjustments |
|-------|--------------------------|
| 小播放列表（≤ 50 条）、按需取图 | 单 worker、并发 1、LRU 约 32–64 MB 即可；无需预生成 |
| 大列表（数千条）/ 整表预生成 | 仍保持单队列；并发上限可到 2，但每个 headless core 都是独立的线程组与内存，必须先量 Working Set 再放开；预生成要可取消、可暂停，滚出视口的条目让位 |
| 多 `Player` / 多窗口 | 引擎与 `Player` 无耦合，可全局共享一个；lease 是每个 `Mpv` 一份 |
| 开发期频繁热重启 | 引擎空闲自毁把泄漏面压到最小；孤儿清扫为可选项 |

### Scaling Priorities

1. **第一瓶颈——平台线程被同步 FFI 阻塞：** `mpv_terminate_destroy`（C-#5）与整帧像素经 `mpv_node` 拷入 UI isolate。前者由 Pattern 2 解决；后者靠让 mpv 在 headless core 里先缩放，Dart 只收小图。
2. **第二瓶颈——每个 headless core 的常驻成本：** 直接受 Working Set < 250 MB 硬门禁约束。默认并发 1，空闲超时自毁，任何提高并发的决定都要有基线测量。
3. **第三瓶颈——热重启孤儿：** dev-only，已记录；只有在 (iii) 被复现后才升级。

## Anti-Patterns

### Anti-Pattern 1: 用播放 core 的子客户端做缩略图

**What people do:** `player.mpv.createClient('thumb')` 然后 seek + `screenshot-raw`。
**Why it's wrong:** 子客户端共享整个 core 的播放状态与唯一 VO（`client.h:544-548`；`screenshot.c:353-381`），seek 的是用户的播放；还引入「必须先于 owner 销毁」的顺序约束。
**Do this instead:** 独立 headless core，见 Pattern 1。

### Anti-Pattern 2: 未 awaited 的异步写之后立刻做同步读，并假设 FIFO

**What people do:** 连发若干 `commandAsync`，紧接着 `getProperty`（或依赖它的 API，如 `removeById`），假设读到的是写入之后的状态。
**Why it's wrong:** 同步调用是 `mp_dispatch_lock` 请求，核心在每一轮循环开头先服务锁请求、再取队列项（`dispatch.c:282-286`）；官方契约也写明异步调用可与同步/异步调用任意重排，要保序就必须等异步调用报告完成（`client.h:127-129`）。这正是 FLKE 的根因（详见「Internal Boundaries」）。
**Do this instead:** 读之前 `await` 全部在途异步写；或让读本身走队列（`getPropertyAsync`），与写入同序。

### Anti-Pattern 3: core 与 render context 的拆除重叠

**What people do:** 为了「并行收尾」让 `Mpv.dispose()` 与 controller `dispose()` 同时进行。
**Why it's wrong:** core 先销毁 → `mp_clients_destroy` 直接 `abort()`（`client.c:195-200`）；render context 先释放但 core 线程已不处理 dispatch → `mpv_render_context_free` 在 `while (in_use)` 里永远等（`vo_libmpv.c:270-296`）。
**Do this instead:** 保持 `Player._dispose()` 先 await hooks 再拆 core；移出平台线程的只有 `mpv_terminate_destroy` 一步。

### Anti-Pattern 4: 跨生命周期边界传裸地址而不钉住被指对象

**What people do:** 把 FFI 地址当整数过通道，由接收方在有效期内解引用。
**Why it's wrong:** 发送与使用之间存在窗口，发送方随时可能 `dispose`；热重启后 Dart 侧簿记归零而 native 侧还在。
**Do this instead:** 不透明 id + 注册表（已有）+ lease 钉住（Pattern 3）；不要指望 finalizer 兜底热重启。

### Anti-Pattern 5: 靠 sleep / 重试掩盖调度竞态

**What people do:** 测试里 `await Future.delayed(...)` 或失败重跑。
**Why it's wrong:** 违背里程碑硬约束（禁止 sleep/重试式掩盖）；竞态仍在，只是概率降低。
**Do this instead:** 按官方契约建立顺序屏障（等异步写完成），并用事件/属性投影做条件等待（仓库已有 `_until` / `_pollUntil`，`playlist_test.dart:13-24`）。

## Integration Points

### External Services

| Service | Integration Pattern | Notes |
|---------|---------------------|-------|
| libmpv（v0.42.0 bundle，client API 2.6） | `MpvLibrary.open` → `Mpv` FFI；headless 实例走同一入口 | 每 isolate 一份 static 缓存（`library.dart:49`）；helper isolate 需显式传入 `resolvedPath` |
| mpv 调度队列（`misc/dispatch.c`） | 同步调用 = 锁请求；异步调用 = FIFO 队列项 | 两者之间**没有**顺序保证（`client.h:127-129`） |
| Flutter method channel `mpv_kit_video` | `create` 携带 lease id + 句柄地址 + 9 个符号地址；其余方法只带 `textureId` | 三平台同契约（`mpv_kit_video_plugin.cpp:3-16` 等） |
| Flutter 纹理注册表 | 插件侧 `RegisterTexture` / `UnregisterTexture`，所有权随 completion 回调转移 | 受保护面，不动 |
| Flutter 热重启 | 无回调；Dart static 归零、native 存活 | 孤儿清扫为可选项，须用户裁定 |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| `mpv_kit` ↔ `mpv_kit_video` | 纯 Dart API + 类型；Flutter 层订阅 `Player` 的状态流 | 能力与引擎在 `mpv_kit`；`dart:ui`、资产、`controller.reason` 相关的在 `mpv_kit_video`（先例 `anime4k.dart:1-4, 437-443`）。缩略图按同一刀法切：引擎输出 `MpvScreenshot`（`models.dart:857-897`，`data` 是 `List<int>`，`stride` 可大于 `width*4`），Flutter 层只做像素包装与 widget |
| Flutter facade ↔ 纯 Dart 能力 | 注入 Binding seam + `forTesting` 构造 + `idleForTesting` | 先例：`Anime4kBinding`（`anime4k.dart:102-130`）、`Anime4k.forTesting`（`:162-168`）、`Anime4kAutoTier.forTesting`（`:480-501`）、`idleForTesting`（`:558-560`）；构造零副作用、`start()` 才开启（`:437-443, 566-597`）；用 `_generation` 丢弃被取代的异步步骤（`:535, 569, 613`） |
| `Player` ↔ `Mpv` | `Player` 包装 `Mpv`；dispose hook 先于 core | `player.dart:1327-1334, 1369-1382` |
| `Mpv` ↔ native 插件 | lease 计数 + method channel | 新增边界；保证 create 窗口内 core 不被释放 |
| `ThumbnailEngine` ↔ 播放 `Player` | 只读 URI；无句柄共享 | 引擎 dispose 不依赖 `Player.dispose()`，反之亦然 |
| `Mpv` ↔ mpv 调度队列 | 同步读 / 异步写 | **FLKE 根因所在**（下节） |

**FLKE：dispatch 顺序与合并的确切机制（VERIFIED）**
- `mp_dispatch_queue_process` 的循环是 `if (lock_requests) 等待让出；else if (head) 取一项执行`（`dispatch.c:282-318`）。锁请求在每一轮开头被优先服务；某项执行期间到达的锁请求，会在该项结束后、剩余队列之前被服务。
- `mpv_get_property` / `mpv_set_property` / 同步 `mpv_command` 都是 `mp_dispatch_lock` 请求，在**调用线程**上执行（`client.c:1073-1078, 1119-1156, 1485-1503`）；`*_async` 走 `mp_dispatch_enqueue`，尾部追加，先进先出（`client.c:1086-1095, 1234-1253, 1519-1536`；`dispatch.c:126-160`）。
- `loadfile`、`playlist-remove`、`screenshot-raw`、`stop` 在 core 线程原地执行（`command.c:7901-7918, 7938-7941, 7884-7900, 7662-7664`）；`loadlist`、`screenshot`、`screenshot-to-file` 是 `spawn_thread`，进线程池，**不保序**，并计入 `outstanding_async`（`command.c:7919-7937, 7852-7883, 6013-6021`），而 `mp_shutdown_clients` 会等它归零。
- 属性事件合并：变化事件在 `mpv_wait_event` 时按最新值**惰性生成**（`client.h:1185-1187`；`client.c:956-958, 1799-1839`）；生产侧在 playloop 里读当前值并盖 `value_ts = change_ts`（`client.c:1683-1765`）。中间值丢失，次数不保留。
- 对到测试（`playlist_test.dart:579-611`）：连发三个未 awaited 的 `commandAsync`（`player.dart:875-876, 932-938`），随后 `removeById` 的头两个动作是同步读 `playlist` 与 `playlist/<i>/id`（`player.dart:1063, 1080, 1769-1790`）。注释写「mpv's dispatch queue is FIFO: removeById's live read observes the burst's effect」（`playlist_test.dart:596-597`）——对锁请求不成立。慢机器上的交错：锁请求先被服务，快照是 `[A]` → 下标 0 → `playlist-remove 0` 排在队尾 → B、C、D 执行后得到 `[B, D, A, C]` → 删掉的是 B → 结果 `[D, A, C]` → `after` 仍含 A → `gone = false`（`player.dart:1816-1827`）→ `removed` 为 false → `expect(removed, isTrue)`（`:601`）失败。快机器上 core 早已消化 B/C/D，读到 `[B, D, A, C]`，下标 3，通过。这是**所有平台都存在的真竞态**，只是在最慢的 macOS CI 腿上最容易暴露，没有任何平台相关机制。
- 让这类测试确定性的办法：(F1) 依赖读之前 `await Future.wait(burst)`——`loadfile` 原地执行、回复在其后发出（`client.c:1194-1211`；`command.c:6022-6027`），所以回复即生效，确定性成立；要保留「Dart 缓存落后于 live 快照」的原意，可改用**同步命令**制造确定性落后：同步 `mpv.command` 返回时事件排空尚未运行（`NativeCallable.listener` 投递，`mpv.dart:3-6, 744-747`），紧接着同步启动 `removeById`，其首次 live 读必然早于缓存更新（VERIFIED by code reading；须由阶段测试钉住）。(F2) 可选的产品加固：让 `removeById` 的读走 `getPropertyAsync`，与此前入队的异步写同序，顺带堵住 app 自己未 awaited 写入的同类竞态；`player.dart:1044-1055` 写的「single core dispatch hop」只对 mpv 内部变化成立，对 app 自己的未 awaited 命令并不成立。

## Sources

**仓库（VERIFIED，HEAD `897706d`）**
- `packages/mpv_kit/lib/src/core/mpv.dart`（:3-6, 25-31, 137-151, 257-302, 684-694, 732-778）；`lib/src/core/stream_bridge.dart`（:154, 177-198, 238-256, 278-291）；`lib/src/ffi/library.dart`（:32, 48-55, 89-141）；`lib/src/ffi/bindings.dart`（无 `isLeaf` 注解）
- `packages/mpv_kit/lib/src/player/player.dart`（:110-163, 875-876, 932-938, 1027-1128, 1274-1282, 1327-1401, 1761-1828）；`lib/src/player/models.dart:857-897`
- `packages/mpv_kit/test/playlist_test.dart`（:1-93, 579-611）；`test/player_test.dart:198-209`；`test/stream_bridge_test.dart:129-139`；`test/mpv_test.dart:117-128`
- `packages/mpv_kit_video/lib/src/video_controller.dart`（:136-153, 171-272, 307-323, 499-511）；`lib/src/anime4k/anime4k.dart`（:1-4, 102-168, 435-501, 535-560, 566-627）
- `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp`（:1-16, 252-255, 305-318, 322-410, 547-556）；`linux/mpv_kit_video_plugin.cc:4, 253-254, 273, 299, 321, 355, 408`；`macos/Classes/MpvKitVideoPlugin.mm:4, 326, 356`；`src/mpv_api.h:1-52`；`src/video_renderer.h:104-227`；`src/video_renderer.cc:291-442, 606-696`；`src/render_backend.h:1-122`；`windows/d3d11_backend.cpp:46`
- `.planning/PROJECT.md`；`.planning/codebase/CONCERNS.md`（:13, 15-16, 89-90, 107, 112, 155, 194）；`.planning/todos/pending/2026-12-03-dispose-async-teardown-redesign.md`；`.planning/todos/pending/2026-12-03-method-channel-stale-pointer-guard.md`；`.planning/milestones/v0.1.9-phases/29-bugcln/29-TRIAGE.md:30-32`

**vendored mpv v0.42.0 + 补丁（VERIFIED）**
- `native/mpv/include/mpv/client.h`（:99-139, 505-582, 1015-1045, 1176-1244, 1689-1784）；`native/mpv/include/mpv/stream_cb.h:48-50, 65-87`
- `native/mpv/player/client.c`（:62-161, 189-205, 348-403, 429-680, 906-979, 1072-1267, 1404-1536, 1549-1839, 2177-2210 未读段除外）
- `native/mpv/misc/dispatch.c:74-417`；`native/mpv/player/command.c`（:5938-6028, 6300-6311, 6648-6686, 6706-6724, 7652-7943）；`native/mpv/player/loadfile.c`（:64-238, 1278-1429, 2098-2172, 2312-2340）；`native/mpv/player/main.c:178-219`；`native/mpv/player/screenshot.c:345-391, 476-594`
- `native/mpv/video/out/vo_libmpv.c`（:39-59, 129-334, 510-577, 707-779）；`native/mpv/video/out/vo.c`（:897-905, 1467-1476）；`native/mpv/video/out/vo_null.c:35-105`；`native/mpv/demux/demux.c:1170-1222`；`native/mpv/options/options.c:675, 1058`
- `native/patches/0006-libmpv-asynchronous-stream-bridge.patch`（`stream_bridge.h` 与 `player/stream_bridge.c` 全文）

**未取证（CLAIMED，不得作为结论引用）**
- Dart：`NativeCallable` 不可跨 isolate 发送、`close()` 须在创建 isolate 调用、finalizer 在 isolate 关闭时不保证运行、`Isolate.run` 的开销与失败模式。
- Flutter engine：热重启对旧 isolate 的处理、`PersistentHandle` / `DartWrappable` 的 peer 生命周期。
- 其他 binding：media_kit 的 surface 方向反转设计；各 libmpv binding 与 mpv issue tracker 中关于拆除挂起/崩溃的报告。

## 未完成 / 留给阶段研究

- **社区报告采集（用户的首要要求，本次未做）：** mpv issue tracker 中 `mpv_terminate_destroy` / `mpv_wait_event` 挂起与崩溃的报告；Flutter engine 关于热重启与原生资源泄漏的 issue；Dart SDK 关于 `NativeCallable` 在 isolate 关闭后被调用、`NativeFinalizer` 生命周期的 issue；其他 libmpv binding（media_kit、python-mpv、libmpv-rs、mpv.js）的拆除模式。每条须记录日期，外部代码须经许可与安全核对。
- **Dart SDK / Flutter engine 文档取证：** `NativeFinalizer`、`Finalizable`、`NativeCallable.listener` 在 isolate 关闭时的确切语义；`Isolate.run` 的 spawn 成本、失败模式，以及卡在阻塞 native 调用时遇到热重启的行为。
- **实测数据：** 三平台上 `mpv_terminate_destroy` 的真实耗时分布（验证「通常快、尾部无界」的判断）；FLKE 交错的可重复复现（建议加调度探针而非 sleep），并给出最慢 macOS 腿上的证据。
- **缩略图依赖项在真实 v0.42.0 bundle 上的验证：** `vo=null` 下 `vf=scale` 是否作用于 `vo_get_current_frame` 取到的帧；取帧就绪的规范信号（候选 `MPV_EVENT_PLAYBACK_RESTART`，`events.dart` 是否已有对应子类未读；现有测试用 `position > 0`，`player_test.dart:198-209`）；`hwdec=no`、小缓存、`aid=no`/`sid=no` 等选项的效果；`bgr0`/`bgra` → `ui.PixelFormat` 的正确映射与 stride 填充处理。
- **热重启孤儿 core 的 wakeup 悬空假设（上文 (iii)）：** 需复现后再定性；孤儿清扫方案的可行性与许可范围待用户裁定。
- **C-#6 id/lease 的线格式与错误码：** 需在阶段内定稿，并与 `video_controller.dart:194-213` 的严格协议校验对齐。
- **C-#5 有界等待变体：** 是否采用、上界取值、对 `Player.dispose()` 完成语义的影响，需用户决定。

---
*Architecture research for: mpv_kit v0.1.10 — 播放列表缩略图、C-#5/C-#6 生命周期缺陷与 FLKE 的架构集成*
*Researched: 2026-12-04*
