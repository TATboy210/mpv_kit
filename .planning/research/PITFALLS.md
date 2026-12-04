Replaces the v0.1.8-era PITFALLS.md (dated 2026-11-29)

# Pitfalls Research

**Domain:** 在既有 Flutter/libmpv 插件（mpv_kit，里程碑 v0.1.10）上新增播放列表缩略图、加固生命周期（C-#5 异步拆除、C-#6 method channel 守卫）、修复测试 flake，并做「先测量后清理」
**Researched:** 2026-12-04
**Confidence:** 本地源码结论 HIGH（逐行读取 vendored mpv v0.42.0 与仓库代码）；社区事故 MEDIUM-LOW（检索通道受限，仅 thumbfast 源码与 Dart 官方 API 文档为直接读取，见文末 Sources 与「未完成」）

**标注约定：** VERIFIED = 本次直接读到源码/文档；CLAIMED = 第三方报告或仓库文档转述；UNVERIFIED = 未能确认，阶段内必须实测。
**里程碑区域缩写：** THMB（缩略图）/ FLKE（playlist flake）/ C-#5（dispose 异步拆除）/ C-#6（method channel 守卫）/ CLN（清理与效率）。

---

## Critical Pitfalls

### THMB-1: `screenshot-raw` 只会给全分辨率帧，整帧在 mpv 与 Dart 之间被复制多份

**What goes wrong:**
`cmd_screenshot_raw` 返回 `stride * height` 字节（`native/mpv/player/screenshot.c:563-594`，VERIFIED），没有任何缩小参数。4K 一份就是 3840×2160×4 ≈ 31.6 MiB，8K ≈ 126 MiB。链路上至少有：mpv 内的转换后 `mp_image` → 命令结果 node → 事件内 node 拷贝 → Dart 侧 `Uint8List.fromList(...)`（`packages/mpv_kit/lib/src/core/node.dart:43-45`，VERIFIED 为一次完整拷贝）→ Flutter 层的通道交换与新 `Uint8List` → `ui.ImmutableBuffer`。按 5–6 份估算，单个 4K 缩略图瞬时占用 150–190 MiB，并发 4 个即 600–750 MiB；8K 再乘 4。这会直接击穿 < 250 MB Working Set 门禁，并重演 v1 Phase 4 的提交内存耗尽（PROJECT.md）。

**Why it happens:**
`Player.screenshot()` 是现成基座，最省事的实现就是对第二个实例直接调用它。mpv 也没有内建缩略图机制：v0.42.0 手册里 `thumbnail` 只出现在 OSC 的「thumbnailer script」协议中（`DOCS/man/osc.rst:772-799`，VERIFIED），没有原生缩略图命令。社区最常用的 thumbfast 走的是编码输出（`--ovc=rawvideo --of=image2 --o=<file>`，VERIFIED），而 `encode_lavc_init` 只在 CLI 前端 `player/main.c:434` 被调用（VERIFIED，全树仅此一处初始化），libmpv 嵌入方用不了这条路。

**How to avoid:**
- 缩小必须发生在 mpv 内部、帧离开 mpv 之前：给缩略图实例加视频滤镜链（`scale` + `pad` 到固定盒 + `format=bgra`），这样 `vo_get_current_frame` 拿到的就是缩略图尺寸的帧，跨 FFI 的字节数从数十 MiB 降到约 0.2 MiB（320×180×4）。thumbfast 的滤镜链可直接作为参考（`scale=w=..:h=..:force_original_aspect_ratio=decrease,pad=...,format=bgra`，VERIFIED 其写法）。
- 解码本身仍是全分辨率：另加 `vd-lavc-threads`、`vd-lavc-fast`、`vd-lavc-skiploopfilter` 一类选项压低解码开销。thumbfast 用 `--vd-lavc-threads=2 --vd-lavc-fast --vd-lavc-skiploopfilter=all`（VERIFIED 其用法）；这些选项在 v0.42.0 bundle 上是否存在、取值是否有效属于 UNVERIFIED，按里程碑约束必须在三平台真实 libmpv 上实测。
- 并发上限按「在途像素字节」而不是按个数设；缩略图阶段的验收应包含「整表预生成期间进程峰值增量」数值。
- 不要为规避此问题引入 `--o=` 编码路径或新依赖：前者对 libmpv 不可用（VERIFIED），后者违反依赖策略。

**Warning signs:**
生成一张 4K 缩略图时 Working Set 或提交量出现数十 MiB 的瞬时台阶；UI isolate 在 `Uint8List.fromList` 处掉帧；`MpvScreenshot.data` 长度等于 `width*height*4` 而非缩略图尺寸；ASan/内存剖析显示同一帧多次分配。

**Phase to address:** THMB（首个阶段即定下「mpv 内缩放」契约，并用测试断言返回帧尺寸）。

---

### THMB-2: 缩略图实例用 `Player` 创建，继承 400MiB demuxer、`vo=libmpv` 与平台 hwdec 默认值

**What goes wrong:**
`Player` 的选项包（`packages/mpv_kit/lib/src/player/player.dart:118-156`，VERIFIED）包含 `vo=libmpv`、`hwdec=platformDefaultHwdec()`、`keep-open=yes`、`idle=yes`、`demuxer-max-bytes=400MiB`、`demuxer-max-back-bytes=100MiB`、`demuxer-hysteresis-bytes=32MiB`、`stream-buffer-size=4MiB`，并且 `autoTuneDemuxer` 下限为 150MiB（`player.dart:329-346`，VERIFIED）。每个缩略图 worker 若按 `Player` 创建，就各自带上一套大缓冲；`vo=libmpv` 在没有 render context 时视频无法初始化，而 `screenshot-raw` 在 `config_ok` 为假时直接失败（`screenshot.c:353-354`，VERIFIED）；render.h 还写明每个 core 同时只能有一个 `mpv_render_context`（`include/mpv/render.h:118`，VERIFIED）。

**Why it happens:**
`Player` 是公开且方便的高层入口；缩略图 API 挂在 playlist 上，实现者自然复用同一个类。

**How to avoid:**
缩略图引擎只用裸 `Mpv.create(...)` 并显式固定选项：`vo=null`、`ao=null`、`hwdec=no`、小 `demuxer-max-bytes`/`demuxer-readahead-secs`、`keep-open`/`idle` 按池的生命周期显式设定，且保留 `secureDefaults`。`vo=null` 是真实 VO（`video/out/vo_null.c`，`reconfig` 返回 0，`control` 只处理 `VOCTRL_GET_DISPLAY_FPS`，VERIFIED），因此走软件截图回退。把「缩略图实例的选项集」做成单一常量来源并用测试钉住，防止有人顺手改成 `Player`。

**Warning signs:**
缩略图日志出现 `No render context set`；`screenshot-raw` 以 `MpvException` 失败；进程常驻内存随 worker 数线性上涨数百 MiB；`hwdec-current` 在缩略图实例上非空。

**Phase to address:** THMB

---

### THMB-3: 拿到的是 seek 之前的旧帧、关键帧或黑帧

**What goes wrong:**
软件截图取的是「最后一次入队给 VO 的帧」（`vo_get_current_frame` 返回 `in->current_frame->current`，`video/out/vo.c:1467-1476`，VERIFIED）。seek 命令返回时新帧往往还没解码并入队，此时截图得到的是上一个时间点的画面；整表预生成连续 seek 时，表现就是「缩略图与条目错位」。`hr-seek=no` 则会落到关键帧（手册 `DOCS/man/options.rst:395-411`，VERIFIED），在长 GOP 片源上偏出数秒。片头淡入的 t=0 画面本身是黑的。

**Why it happens:**
`cmd_screenshot_raw` 开头的 `vo_wait_frame` 只等「正在渲染/已排队」的帧完成（`vo.c:897-903`，VERIFIED），不等 seek 后的新帧；调用方误把「seek 命令已回复」当成「目标帧已就绪」。

**How to avoid:**
- 引擎必须等到「seek 完成且之后有一帧入队」的证据再截图；候选信号（如 `seeking` 属性、playback-restart 类事件、时间戳属性）在 v0.42.0 上的名字与语义属于 UNVERIFIED，阶段内实测后固定下来。
- 默认用精确 seek（`hr-seek=yes`），只在明确需要速度时才用关键帧 seek，并在 API 上区分两种精度。thumbfast 的做法是：时长 ≥ 30 s 才允许先 `absolute+keyframes`，随后补一次 `absolute+exact`（VERIFIED）。
- 对「黑帧/空帧」不要静默返回：要么返回带标记的结果，要么向后偏移一个很小的步长重取一次（有界，一次为限）。黑帧判定阈值阶段内定。
- 用一个「每帧颜色都不同」的合成测试片断言缩略图时间戳，防止错位回归。

**Warning signs:**
同一文件连续两张缩略图完全相同；缩略图显示的是开头画面；用户报告「缩略图对不上」。测试只用单一纯色片时无法发现。

**Phase to address:** THMB

---

### THMB-4: 解码、CPU、GPU 与主播放争抢

**What goes wrong:**
第二个 mpv 实例与主 `Player` 同进程，争抢 CPU 核、磁盘/网络带宽与硬件解码器。若缩略图实例启用 hwdec，硬解设备被反复创建，且截图路径要先把硬解帧下载成内存帧，下载失败时命令直接失败（`screenshot.c:384-391`，VERIFIED：`mp_image_hw_download` 失败返回 NULL）。

**Why it happens:**
默认解码线程数按机器核数分配；每个实例各自预读；hwdec 看起来「更快」。

**How to avoid:**
缩略图实例固定 `hwdec=no`（thumbfast 默认亦为关闭，VERIFIED），限制解码线程与预读，设置全局并发上限（建议起步值 1–2，按测量调整），并在主播放处于缓冲或丢帧时暂停预生成。调度器要有取消语义：条目移出列表、播放列表整体替换、`Player.dispose()` 都要能中止在途任务。

**Warning signs:**
预生成期间主播放 `frame-drop-count` 上升或出现 `avsync` 增大；GPU 占用在缩略图期间出现尖峰；`screenshot-raw` 间歇性失败。

**Phase to address:** THMB

---

### THMB-5: 无头 mpv 实例泄漏

**What goes wrong:**
每个 worker 是一个完整的 mpv core（多线程、demuxer、解码器池）。`idle=yes` 加 `keep-open=yes` 时实例到 EOF 不会自行退出，只有显式 `dispose()` 才回收。一旦取消路径、异常路径或 widget 被丢弃时漏掉释放，实例就永久驻留。几十次之后进程内存与线程数失控。

**Why it happens:**
缩略图是后台任务，没有 widget 生命周期兜底；`Player.screenshot()` 失败抛 `MpvException`（`player.dart:1276-1282`，VERIFIED），异常分支最容易被漏写清理。

**How to avoid:**
引擎拥有 worker 池并对外只暴露 `Future` 与 `dispose()`；worker 的创建与销毁只经池；每个代码路径（成功、`MpvException`、超时、取消、父 `Player` 关闭）都要在测试里断言「存活 mpv 实例计数归零」。给引擎加可观测的存活计数（测试可见即可）。worker 复用而非每张新建：thumbfast 复用同一子进程并只在输出尺寸变化时重启（VERIFIED）。

**Warning signs:**
反复打开/关闭播放列表后进程线程数持续增长；Working Set 单调上升；关闭窗口后仍有 mpv 线程。

**Phase to address:** THMB（并与 C-#5 的拆除语义对齐：异步拆除后「dispose 返回」不再等于「core 已消失」）

---

### C5-1: `NativeCallable`/wakeup 回调在 core 仍存活时被关闭，或 core 已销毁后回调仍在

**What goes wrong:**
Dart 官方文档写明：`NativeCallable.listener` 未关闭会让创建它的 isolate 一直存活；`close()` 之后 native 再调用 `nativeFunction` 是未定义行为（api.dart.dev `NativeCallable.listener`，VERIFIED）。mpv 侧 `wakeup_client` 会在任意线程、持有 `wakeup_lock` 时调用回调（`player/client.c:348-358`，VERIFIED）。异步拆除一旦改变「先置空 wakeup → 销毁 core → 再 `close()`」的次序，就是 use-after-free。

**Why it happens:**
把 `mpv_terminate_destroy` 挪到别处之后，「何时才算 core 真的不再调用回调」不再与 Dart 方法返回同步。另外 `mpv_set_wakeup_callback` 在注册非空回调时会立刻在调用线程同步调用一次（`client.c:377-385`，VERIFIED），重新注册回调的写法会在意料之外的线程上触发排空。

**How to avoid:**
- 保持四步次序（置空 wakeup → 每座桥 `shutdown()` → 销毁 core → `close()` NativeCallable），或在 golden 与故障测试下重新逐步证明新次序。
- `close()` 只在「core 确定不再调用回调」之后执行；若采用上游文档的异步方案（`quit` → 等 `MPV_EVENT_SHUTDOWN` → 再 `mpv_terminate_destroy`，`include/mpv/client.h:528-535`，VERIFIED），SHUTDOWN 到达后仍需先完成销毁再关回调。
- 不重新注册 wakeup 回调；如确需在另一个 isolate 排空事件，必须先在该 isolate 建立好回调再让旧回调失效，且两者不并存。
- 新增故障测试：core 销毁期间/之后由测试注入一次迟到 wakeup，断言无崩溃、无未处理异常。

**Warning signs:**
退出或关闭播放器时出现偶发访问冲突（尤其在 release 构建下）；`NativeCallable` 关闭后仍有事件排空日志；ASan 报 use-after-free。

**Phase to address:** C-#5

---

### C5-2: core 先于 render context 被销毁

**What goes wrong:**
插件原生侧在 `dispose` 里「立刻释放 render context」，注释写明 Dart 在该调用返回后马上销毁 core（`windows/mpv_kit_video_plugin.cpp:307-319`，VERIFIED）。`Player._dispose()` 先串行等待全部 dispose hook（渲染 context），再调用 `mpv.dispose()`（`player.dart:1356-1382`，VERIFIED）。如果 C-#5 让 core 销毁在另一个线程提前开始，而 hook 的 `invokeMethod('dispose')` 还在路上，render context 就会在 core 消失后调用 `mpv_render_context_*`。

**Why it happens:**
`invokeMethod` 是异步平台消息；异步化后「谁先完成」不再由代码顺序决定。

**How to avoid:**
异步拆除的起点必须晚于「全部 hook 完成」这一屏障，且该屏障要写进 golden 与故障测试（注入一个延迟的 `dispose` hook，断言 core 销毁尚未开始）。同时注意公开可达的 `player.mpv.dispose()` 会绕过 hook 直接销毁 core，而 render 线程仍在轮询：这一点与 C-#6 的注册表一并处理（见 C6-1）。

**Warning signs:**
关闭带视频的 Player 时原生崩溃；渲染线程日志在 core 销毁后仍出现 `mpv_render_context_update` 调用。

**Phase to address:** C-#5（与 C-#6 联合验收）

---

### C5-3: 拆除卡死——dispatch lock、线程 join 与流桥顺序

**What goes wrong:**
`mpv_terminate_destroy` 的实际步骤（`player/client.c:432-538`，VERIFIED）：发 `quit` → 中止异步请求 → `mpv_wait_async_requests` → 把本 client 移出并 `talloc_free(ctx)` → 若需终止则 `mp_dispatch_lock`（注释写明「要求 core 线程仍然活着」）→ 通知 core 线程退出 → `mp_thread_join` → `mp_destroy`。`mp_shutdown_clients` 只在等待 2 s 后强制中止异步工作（`client.c:548-573`，VERIFIED）。core 线程卡在长命令、网络流或 GPU 等待时，`dispatch lock` 与 `join` 都会无限期阻塞。注意 `mpv_handle` 在 join 之前就已被释放，此后任何对该句柄的调用都是悬空访问。

**Why it happens:**
上游文档给出的是「`quit` + `MPV_EVENT_SHUTDOWN`」，但它只解决「等待其它 client」这一段，最后的 `join` 仍然阻塞调用线程。

**How to avoid:**
- 阶段先量化：在真实 libmpv 上测出 `quit`→SHUTDOWN→`terminate_destroy` 各段耗时，再决定 join 是否必须离开平台线程。
- 若必须离开：句柄地址以 int 交给 helper isolate/线程，期间 Dart 侧必须已经进入「拒绝一切调用」状态（`_disposed = true` 保持为 `dispose()` 的第一个同步动作，以维持「dispose 后公共入口抛 `StateError`」的冻结契约）；流桥必须在此之前全部 `shutdown()`，否则另一个 isolate 的 Dart 回应不了 mpv 线程的读请求。
- helper 侧所需能力（跨 isolate 传地址、重新 `DynamicLibrary.open`、helper 自身被卡住时的处置）属于 UNVERIFIED，阶段内专项验证；对「join 永不返回」要有有界等待与可见的上报路径，而不是让 `Player.dispose()` 的 Future 永不完成。
- 事件循环饥饿：`mpv_wait_async_requests` 等同步 FFI 仍留在 UI isolate 的话，阻塞并未消除——验收要用「平台线程最长连续阻塞时间」数值，而不是「dispose 变成了 Future」。

**Warning signs:**
关闭播放器时窗口冻结；`Player.dispose()` 的 Future 挂起；关闭含 Dart 流协议源的播放时卡 30 s。

**Phase to address:** C-#5

---

### C6-1: 经 method channel 传递裸句柄——dispose 之后、竞态之中无人能识别陈旧指针

**What goes wrong:**
`create` 把 `player.mpv.handle.address` 与 9 个符号地址作为 int 发给原生侧（`packages/mpv_kit_video/lib/src/video_controller.dart:186-190`，VERIFIED）。原生侧 Windows 的 `ToInt` 对非整数返回 0，`Create` 只检查参数存在、不检查句柄为 0（`mpv_kit_video_plugin.cpp:43-47, 323-351`，VERIFIED）；macOS 检查了 `longLongValue == 0`，Linux 的 `IntArg` 对非 int 返回 0。零值或垃圾句柄会原样进入 `mpv_render_context_create`，其第一步就解引用该句柄（`video/out/vo_libmpv.c:173-183` 的 `mp_client_get_global(mpv)`，VERIFIED 源码；崩溃本身为据此推断）。已 dispose 的 Player、热重启后的新 isolate、或 `create` 在途时被 dispose，都会把陈旧地址送进来。

**Why it happens:**
通道两端都没有「这个地址是否仍然有效」的信息；校验只覆盖响应格式，不覆盖请求里的指针。

**How to avoid:**
- 改为不透明 id 的实例注册表：Dart 侧在 `Mpv` 存活时登记、在 `dispose()` 的同步首段注销；原生只接受 id。id 用小的自增整数加代际号，而不是地址。
- `Mpv.dispose()` 的注销发生在任何 core 销毁之前，使「先销毁 core、后到 `create`」变成可拒绝的 `PlatformException`，而不是解引用。
- 原生三平台统一补「句柄/地址为 0 即 `bad_args`」的防线（Windows 当前缺失），并统一三端的整数解码行为。
- 注册表必须覆盖公开可达的 `player.mpv.dispose()` 路径（绕过 dispose hook 的那条）。

**Warning signs:**
热重启或快速开关播放时在 `mpv_render_context_create` 内崩溃；`create` 抛出与句柄无关的 TypeError 或 `render_init`。

**Phase to address:** C-#6

---

### C6-2: Flutter 热重启后原生实例与 mpv core 全部残留

**What goes wrong:**
仓库自身的缺陷台账记录：没有 `reassemble`/热重启处理，也没有 `NativeFinalizer`；Dart statics 在热重启时重置，而原生 mpv core、渲染线程与纹理持续存在，每次热重启泄漏一整套（`.planning/codebase/CONCERNS.md` 第 13 行，CLAIMED 为仓库文档的记录；本次未运行验证）。新 isolate 的注册表为空，旧实例无人认领。

**Why it happens:**
C-#6 的注册表若只存在于 Dart statics，热重启后同样被清空，旧 id 永远不会被注销。

**How to avoid:**
注册表的原生部分在 `create` 之外提供一个显式的「会话开始/重置」入口，由 Dart 侧启动时调用，用来释放上一会话遗留的实例；旧 core 的 `mpv_terminate_destroy` 不一定需要在该入口里同步完成（见 C5-3），但至少要让旧实例不再可被寻址。不要在 `Mpv` 上加 `NativeFinalizer` 作为替代：仓库台账已记录它会与插件的析构所有权迁移竞争（CLAIMED）。

**Warning signs:**
开发期连续热重启数次后进程内存与线程数明显增长。

**Phase to address:** C-#6

---

### FLKE-1: 测试依赖「mpv 调度队列 FIFO」这一实现定义的次序

**What goes wrong:**
`playlist_test.dart:579-611` 发出三条未等待的 playlist 写入后，立刻 `await player.removeById(targetId)`，并注释「mpv's dispatch queue is FIFO」。实际机制（VERIFIED）：同步的 `mpv_get_property` 走 `mp_dispatch_lock`（`player/client.c:1073-1078`）；`mp_dispatch_queue_process` 每轮循环先看 `lock_requests`，有则等待，之后才取 `queue->head`（`misc/dispatch.c:283-286`）；`mp_dispatch_lock` 则等到目标线程进入处理循环且 `locked` 为假（`dispatch.c:365-390`）。因此同步读可以在排队的异步命令之前被服务。慢机器上两种次序都会出现，`expect(removed, isTrue)` 只在其中一种下成立。

**Why it happens:**
把观察到的常见次序当成了契约；本机快，永远只见到一种次序。

**How to avoid:**
- 用例改为对两种次序都成立的不变量断言（目标 id 最终不在列表、其它条目未被误删、投影收敛），或者用确定性的方式构造「Dart 缓存落后于 mpv」的前提（直接操作 `mpv`、暂停事件送达），不要靠「未 await 的突发」碰运气。
- 产品侧的并发保护（命令前复核、附带消失检测、至多一次有界重试）要有自己的确定性测试，不与该用例耦合。
- 删除「FIFO」注释，改为引用 `dispatch.c` 的真实次序。

**Warning signs:**
同一用例只在最慢的 CI 腿上失败、重跑即绿；本地无法复现。

**Phase to address:** FLKE

---

### CLN-1: 把实际可达的代码当作死代码删除

**What goes wrong:**
只被 FFI 回调、`@pragma('vm:entry-point')`、测试、example 或文档引用的符号，在静态分析里显示为未使用；删掉后 release/AOT 构建或真实 libmpv 路径才出错。公共 API 受冻结测试约束，本就不允许删除。

**Why it happens:**
死代码扫描默认只看包内引用；Phase 29 又把 `mpv_kit_video` 整体排除、未分类（PROJECT.md）。

**How to avoid:**
每条删除项在台账里写明证据（全仓 grep 范围含 example/test、导出清单、冻结测试结果）；拿不准的标注「保留，原因 X」而不是删除；删除后必须跑三平台真实 libmpv 依赖测试与 integration test，而不只是 analyzer。

**Warning signs:**
某条「未使用」的符号出现在公共导出、plugin 注册或 FFI 绑定表里。

**Phase to address:** CLN

---

## Technical Debt Patterns

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| 缩略图直接复用 `Player` + `Player.screenshot()` | 零新代码 | 每实例 500MiB 级预算、全分辨率帧、hwdec 争抢（THMB-1/2） | never |
| 在测试里加 `retry`、`sleep` 或重跑直到绿 | CI 立刻变绿 | 竞态被掩盖，下次在发布腿复发；与里程碑「禁止 sleep/重试式掩盖」冲突 | never |
| 让 `Mpv.dispose()` 直接返回 `Future` 并把同步契约改掉 | 异步化写起来简单 | 破坏「dispose 后入口抛 `StateError`」的冻结契约与重入语义 | never——保持同步首段 |
| 注册表只放 Dart statics | 实现最小 | 热重启后旧实例永久失去归属（C6-2） | never |
| 把 `mpv_terminate_destroy` 整体丢给 helper 而不加时间上界 | UI 不再卡 | `dispose()` Future 可能永不完成且不可观测 | never |
| 缩略图默认对网络地址也启用 | 功能更全 | 带宽争抢、不可 seek 的流长时间挂起 | 仅当用户显式开启，并有超时 |
| 用 Working Set 单一指标判断优化效果 | 采集简单 | 受共享页与系统修剪影响，结论不稳 | 仅配合 Private Bytes/提交量一起看 |

---

## Integration Gotchas

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| libmpv `screenshot-raw` | 以为默认参数取 `video`；实际 `flags` 默认值为 2（`subtitles`，`player/command.c:7884-7900`，VERIFIED） | 始终显式传 `video` |
| libmpv `screenshot-raw` 的 `bgr0` | 把填充字节 X 当作 alpha 使用；手册写明 X 未定义（`DOCS/man/input.rst:1541-1566`，VERIFIED） | 请求 `bgra`，或在转换时强制写 0xFF |
| libmpv 软件截图的尺寸 | `convert_image` 按显示尺寸（`mp_image_params_get_dsize`）输出，非方形像素会被拉伸（`screenshot.c:432-473`，VERIFIED） | 缩略图统一经 `scale`+`pad` 固定盒，或接受拉伸并在 UI 层保持比例 |
| `vo=null` 的 `vo-null-fps` | 忘了它的 `flip_page` 会按设定帧率睡眠（`vo_null.c:41-54`，VERIFIED） | 缩略图实例不设置该选项，并保持暂停 |
| `mpv_set_wakeup_callback` | 注册非空回调时会被同步立即调用一次（VERIFIED） | 注册前先让 Dart 侧状态就绪 |
| Windows 原生 `ToInt` | 非整数输入静默变成 0，而句柄为 0 不报错 | 统一为「非法即 `bad_args`」 |
| 流协议源（patch 0006） | 先销毁 core 再 `shutdown()` 流桥，mpv 线程永远等不到 Dart | 保持「每座桥先 `shutdown()`」的次序；Dart 回应只能在创建它的 isolate 发生 |
| Dart `NativeCallable.listener` | 不关闭（isolate 常驻）或过早关闭（未定义行为） | 与 core 生命周期一一对应，并由故障测试固定 |

---

## Performance Traps

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|----------------|
| 全分辨率 `screenshot-raw` 跨 FFI | 单张缩略图数十 MiB 瞬时分配、UI 掉帧 | mpv 内 `scale` 到缩略图尺寸（THMB-1） | 1080p 起可见，4K/8K 时击穿 250 MB 门禁 |
| 每个 worker 继承 `Player` 选项包 | 常驻内存随 worker 数线性上涨 | 裸 `Mpv.create` + 小预算（THMB-2） | 第 2 个 worker 起 |
| 精确 seek 从关键帧解码到目标点 | 长 GOP 片源单张缩略图耗时数百毫秒 | 有界超时 + 关键帧模式可选 + 并发上限 | GOP > 2–4 s 的高码率片源 |
| 无界缩略图缓存 | 播放列表越长内存越高 | LRU 按字节计费并设上限；缩略图尺寸统一 | 列表 > 数百条 |
| 同步 FFI 留在 UI isolate | `mpv_wait_async_requests`、属性读取阻塞帧 | 量化平台线程最长连续阻塞时间 | 关闭/seek 期间 |
| 整表预生成与主播放并发 | 主播放丢帧、avsync 增大 | 主播放吃紧时让路（THMB-4） | 高分辨率主播放 + 多 worker |

---

## Security Mistakes

| Mistake | Risk | Prevention |
|---------|------|------------|
| 缩略图实例关闭 `secureDefaults`（`load-scripts=no`、`config=no`、`ytdl=no` 等，`mpv.dart:111-118`） | 播放列表条目里的 URL 触发外部脚本或读取用户配置 | 缩略图实例强制 `secureDefaults = true`，并在测试中断言 |
| 对任意网络地址做缩略图 | 把内网/不可 seek 的流交给后台 worker，长时间占用带宽与实例 | 默认仅本地文件；网络地址需显式开启并有超时（thumbfast 默认对网络禁用，VERIFIED） |
| 仍然经 method channel 传裸地址 | 陈旧地址即任意指针解引用（C6-1） | 不透明 id 注册表 |
| 热重启遗留实例可被再次寻址 | 对已失去 Dart 属主的核心调用渲染 API | 会话重置入口（C6-2） |

---

## UX Pitfalls

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| 缩略图与条目错位或显示片头黑帧 | 用户不信任缩略图 | 等待 seek 后新帧证据；黑帧带标记（THMB-3） |
| 纯音频/无视频轨条目一直转圈 | 看起来像卡死 | 识别 `vid`/轨道情况，直接给占位图；thumbfast 默认对音频禁用（VERIFIED） |
| 网络条目缩略图长时间不出 | 列表迟迟不完整 | 默认不对网络地址生成，或给出独立超时 |
| 预生成时主播放卡顿 | 播放体验变差 | 让路策略与并发上限 |
| HDR 片源缩略图发灰/过暗 | 缩略图与画面观感不一致 | thumbfast 对 bt.2020 加 tone-map 滤镜链（VERIFIED 其写法）；是否默认启用阶段内定 |
| `bgr0` 的 X 字节被当作 alpha | 缩略图出现随机透明区域 | 用 `bgra` 或强制不透明 |

---

## "Looks Done But Isn't" Checklist

- [ ] **THMB:** 常缺「返回帧已是缩略图尺寸」的断言 — 验证 `MpvScreenshot.width/height` 等于目标盒而非源分辨率
- [ ] **THMB:** 常缺存活实例计数归零 — 验证成功/异常/取消/父级 dispose 四条路径后计数为 0
- [ ] **THMB:** 常缺 seek 后帧就绪证据 — 验证用逐帧异色的合成片断言时间戳
- [ ] **THMB:** 常缺真实 libmpv 三平台依赖测试 — 验证每个新用到的选项/命令都在真实 v0.42.0 bundle 上跑过
- [ ] **C-#5:** 常缺「平台线程最长连续阻塞」数值 — 验证含 Dart 流协议源与卡住 demuxer 的故障注入
- [ ] **C-#5:** 常缺迟到 wakeup 的故障测试 — 验证 `NativeCallable` 关闭前后注入回调无崩溃
- [ ] **C-#5:** 常缺延迟 dispose hook 下的次序证明 — 验证 core 销毁不早于 hook 完成，golden 重验
- [ ] **C-#6:** 常缺 Windows 的零句柄防线 — 验证三平台对 0/非法 id 一致返回 `bad_args`
- [ ] **C-#6:** 常缺热重启后的陈旧实例处理 — 验证第二次会话 `create` 不触达旧 core
- [ ] **FLKE:** 常缺对两种调度次序都成立的断言 — 验证用例在人为拖慢下仍通过
- [ ] **CLN:** 常缺每条删除项的证据链接 — 验证台账含 grep 范围、冻结测试与真实 libmpv 测试结果

---

## Recovery Strategies

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| 全分辨率帧链路已上线（THMB-1） | MEDIUM | 加缩放滤镜链即可修正数据路径，缓存键要含尺寸并失效旧缓存 |
| 无头实例泄漏（THMB-5） | LOW | 引擎统一 `dispose()` 入口并补计数测试；已泄漏进程需重启应用 |
| 回调次序错误导致的崩溃（C5-1） | HIGH | 回退次序到已证明的四步，再以故障测试重做 |
| 陈旧句柄崩溃（C6-1） | MEDIUM | 先补原生零值防线作为止血，再做注册表 |
| 误删可达代码（CLN-1） | LOW | 按 git 历史恢复并在台账记录原因 |
| flake 被 retry 掩盖（FLKE-1） | LOW | 移除 retry，重写为次序无关断言 |

---

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| THMB-1 全分辨率帧 | THMB | 测试断言返回帧尺寸；峰值内存数值 |
| THMB-2 选项包继承 | THMB | 缩略图实例选项集的钉死测试；`hwdec-current` 为空 |
| THMB-3 旧帧/关键帧/黑帧 | THMB | 逐帧异色合成片的时间戳断言 |
| THMB-4 资源争抢 | THMB | 预生成期间主播放丢帧计数不升 |
| THMB-5 实例泄漏 | THMB | 四条路径后存活计数归零 |
| C5-1 回调生命周期 | C-#5 | 迟到 wakeup 故障测试 + golden 重验 |
| C5-2 render context 次序 | C-#5 / C-#6 | 延迟 hook 故障测试 |
| C5-3 拆除卡死 | C-#5 | 平台线程最长阻塞数值；卡住 demuxer 注入 |
| C6-1 裸句柄 | C-#6 | dispose 后 `create` 被拒绝的故障测试 |
| C6-2 热重启 | C-#6 | 第二会话不触达旧 core 的故障测试 |
| FLKE-1 调度次序假设 | FLKE | 人为拖慢下用例仍通过；无 retry |
| CLN-1 死代码误删 | CLN | 台账证据 + 真实 libmpv 测试 |

补充的次序建议：FLKE 先行（它决定后续所有真实 libmpv 验证的可信度）；C-#5 与 C-#6 联合设计（两者共享 `Mpv.dispose()` 的同步首段与注册表注销时机）；THMB 依赖 C-#5/C-#6 的拆除与寻址契约定型后再接入 worker 池；CLN 最后，且先测基线。

---

## 未完成 / 留给阶段研究

- **GitHub 事故检索未完成：** mpv、Flutter/engine、Dart SDK issue tracker 的社区事故未能直接读取（检索通道限流或连接被拒）。本次唯一直接读取的社区来源是 thumbfast 的 README 与 `thumbfast.lua`，以及 Dart 官方 `NativeCallable.listener` API 文档。各阶段启动时应补做定向检索（`screenshot-raw` 黑帧/旧帧、`mpv_terminate_destroy` 挂起、`NativeCallable` 关闭后调用、Flutter 热重启与 FFI、Windows `EncodableValue` 的 64 位整数支持）。
- **Windows `EncodableValue` 的 int64 支持：** 仓库的 `ToInt` 同时处理 `int32_t` 与 `int64_t`（VERIFIED），但当前 Flutter 版本的 C++ wrapper 在何种情况下把 Dart 的 int 解码为哪一种、是否存在精度截断，属于 UNVERIFIED。改用小的自增 id 可绕开该问题。
- **跨 isolate 能力：** `Pointer`/地址跨 isolate 传递、helper isolate 中重新打开动态库、helper 被卡住时的处置，均 UNVERIFIED。
- **seek 完成信号的属性/事件名**（v0.42.0 上）UNVERIFIED。
- **缩略图选项在 v0.42.0 bundle 上的存在性：** `vd-lavc-fast`、`vd-lavc-skiploopfilter`、`sws-scaler`、`sws-allow-zimg` 等（仅 VERIFIED 于 thumbfast 的用法）。
- **C5-3 的异步方案分段耗时**未实测；`quit` → SHUTDOWN → `terminate_destroy` 是否足以把平台线程阻塞压到有界范围待定。
- **黑帧判定阈值、HDR tone-map 是否默认开启、缓存上限数值、并发上限数值**均未定。
- **测量类陷阱**（基线漂移、Working Set 与 Private Bytes 的差异、共享 runner 噪声、「无证据优化」）只给出了方向性建议，未找到可引用的社区来源；CLN 阶段需自行建立重复采样与方差门槛。
- **flake 相关的社区来源**（托管 macOS runner 性能波动、retry-until-green 的危害）未检索到可引用来源；FLKE 阶段以本文件 FLKE-1 的源码级机制为准。
- **安全相关：** 手册 `DOCS/man/options.rst:455-461` 一带提到自动扫描/缩略图生成场景下的播放列表加载安全，具体选项与语义未读全，THMB 阶段需核对后再决定缩略图实例是否加载播放列表类输入。
- 研究摘要未写入 research-store 缓存。

---

## Sources

- `native/mpv/player/screenshot.c`、`video/out/vo_null.c`、`video/out/vo.c`、`player/client.c`、`misc/dispatch.c`、`include/mpv/client.h`、`include/mpv/render.h`、`video/out/vo_libmpv.c`、`player/command.c`、`player/main.c`（vendored mpv v0.42.0，本地源码，VERIFIED，2026-12-04 读取）
- `native/mpv/DOCS/man/options.rst`、`DOCS/man/input.rst`、`DOCS/man/osc.rst`（VERIFIED）
- `packages/mpv_kit/lib/src/core/mpv.dart`、`core/node.dart`、`core/stream_bridge.dart`、`player/player.dart`、`player/models.dart`；`packages/mpv_kit/test/playlist_test.dart`（VERIFIED）
- `packages/mpv_kit_video/lib/src/video_controller.dart`、`src/mpv_api.h`、`windows/mpv_kit_video_plugin.cpp`、`linux/mpv_kit_video_plugin.cc`、`macos/Classes/MpvKitVideoPlugin.mm`（VERIFIED）
- `.planning/PROJECT.md`、`.planning/codebase/CONCERNS.md`、`.planning/todos/pending/2026-12-03-*.md`（仓库文档，CLAIMED）
- thumbfast README 与 `thumbfast.lua`（MPL-2.0，仅阅读未引入任何代码）：https://github.com/po5/thumbfast 、https://raw.githubusercontent.com/po5/thumbfast/master/thumbfast.lua （VERIFIED，2026-12-04 读取）
- Dart API 文档 `NativeCallable.listener`：https://api.dart.dev/dart-ffi/NativeCallable/NativeCallable.listener.html （VERIFIED，2026-12-04 读取）
- 未读成功的检索结果中出现的 mpv issue #18259（libmpv 渲染 API 下硬解画面发黑）：https://github.com/mpv-player/mpv/issues/18259 （UNVERIFIED，仅见于搜索摘要）

---
*Pitfalls research for: mpv_kit v0.1.10（缩略图 / flake / C-#5 / C-#6 / 清理）*
*Researched: 2026-12-04*
