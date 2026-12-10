# Phase 32: LIFE C-#5 `Mpv.dispose()` 异步拆除 - Research

**Researched:** 2026-12-11
**Domain:** libmpv core 拆除路径（`mpv_terminate_destroy` 的真实步骤与无上界点）× Dart isolate/FFI 生命周期（`Isolate.run` / `NativeCallable` / sendability）× 三个拆除变体的安全包络
**Confidence:** HIGH — 拆除链每一步有 vendored mpv v0.42.0 源码级证据（逐行读取）与 Dart SDK 3.14.2 本地源码/官方文档双重印证；社区 sweep 已完成（mpv 13 条查询、dart-lang/sdk 9 条查询、4 个 binding 源码全文打开）。**分段耗时数值全部 UNVERIFIED——那是 LIFE-01 要产出的数据，本报告只定义测什么。**

**证据标注（每条结论带其一）：** **VERIFIED** = 本次直接读到源码或官方文档（附 `path:line`）；**CLAIMED** = 第三方/社区陈述（附 URL，全文存 `evidence/sweep-2026-12-11/`）；**UNVERIFIED** = 未确认，阶段内必须实测（这正是 LIFE-01 的内容）。

<user_constraints>
## User Constraints

本阶段没有 CONTEXT.md（`has_context: false`）。以下约束来自 ROADMAP Phase 32 「阶段注意」与 REQUIREMENTS.md 里程碑约束，逐字保留、不得重开：

- **变体裁定顺序（数据先于决策）：** 第一步必须是 LIFE-01 的分段实测（三平台真实 libmpv 上 `quit` → `MPV_EVENT_SHUTDOWN` → `mpv_terminate_destroy`、流桥 `shutdown()`、各 join 的分段耗时），变体在「libmpv 握手 / 一次性 helper isolate / 有界等待」之间由这组数据裁定。验收指标是「dispose 期间平台线程最长连续阻塞时间」的**数值**——「dispose 变成了 Future」不是可观测证据。
- **外科修复许可范围：** 本阶段触及保护面（`Mpv`/`Player` 的 dispose 生命周期在 golden 冻结内，manifest `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`）。架构与状态机不变；每项改动配故障测试 + golden 重新验证；`RenderBackend` 与 render context 的拆除先后**不动**——只把 `mpv_terminate_destroy` 这一步移出平台线程。
- **关闭次序：** `_disposed` → 子客户端 → null wakeup → 每座流桥 `shutdown()` → `terminate_destroy` → 关闭 `NativeCallable` **保持**，或用故障注入逐步重新证明（LIFE-03）。
- **屏障：** 异步拆除的起点必须晚于「全部 dispose hook 完成」屏障（与 Phase 33 联合验收）。
- **helper 约束（若选用 helper）：** 必须有界等待与可见上报；必须是一次性的，不得留作长期 isolate；必须显式传入 `MpvLibrary.resolvedPath`（缓存是 Dart static，每 isolate 一份，SUMMARY X8）；不用 `NativeFinalizer` 兜底。
- **同步契约不变：** 既有同步 `dispose()` 契约不变（api_freeze 反射测试对既有签名零变化）；新增返回 `Future` 的异步拆除入口（名称阶段内定稿）从 barrel 导出、有 `///` 文档与 CHANGELOG 条目。
- **里程碑硬约束（v0.1.10，REQUIREMENTS.md:7-14）：** 公共 API 只增不破；零新增第三方依赖；禁止 sleep / retry / 重跑直到绿；PATCH-DRIFT 字节级门禁不变。
- **Out of Scope 的唯一例外（REQUIREMENTS.md:168）：** `packages/*` 内长期 isolate / 后台线程禁止，C-#5 的一次性 helper isolate 由 LIFE-01 实测裁定，属唯一例外。
- **安全与卫生：** 零新增依赖、无包管理器安装、许可清洁；`GITHUB_PERSONAL_ACCESS_TOKEN` 可能存在于 env——从不打印、从不上命令行；第三方全文不复制入库（evidence 目录仅本地保留、不跟踪）；本阶段目录内只提交 RESEARCH.md 本身，不提交 evidence/、state.json、`**/.claude/**`、`**/.mimosa/**`。
- **阶段级待裁定【需用户决定】：** 是否采用有界等待、上界取值，以及采用后 `Player.dispose()` 完成时 core 可能尚未消失所需的显式 API（如 `coreDisposed`）与文档。研究给出决策菜单与数据，不替用户裁定。

### Project Constraints (from CLAUDE.md)
CLAUDE.md 只有 code-review-graph MCP 工具使用指引（本会话无该组工具，按「图与源码不一致时以源码为准」直接读源码）；无其它编码约定。
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description（REQUIREMENTS.md:104-109 原文摘引） | Research Support |
|----|-------------|------------------|
| LIFE-01 | 三平台真实 libmpv 上分段实测 `Mpv.dispose()` 各段耗时（`quit` → `MPV_EVENT_SHUTDOWN` → `mpv_terminate_destroy`、流桥 `shutdown()`、各 join）并落盘，据此在「libmpv 握手 / 一次性 helper isolate / 有界等待」之间裁定变体 | §2.2 拆除链七段分解（每段一行源码依据）、§5 分段实测设计（探针方案、测量点、落盘格式） |
| LIFE-02 | 不定长度的 core 拆除不再长时间占用创建它的 isolate；验收指标是「dispose 期间平台线程最长连续阻塞时间」数值（目标值由 LIFE-01 实测后确定） | §2.2 无上界点清单（`mpv_wait_async_requests`/join/`cancel_open`）、§4 各变体对该指标的承诺上界、§5 指标测量方法 |
| LIFE-03 | 关闭次序保持，或用故障注入逐步重新证明；golden 复验无非预期变动 | §2.1 六步次序逐行核实（`mpv.dart:257-302`）、§6 次序保持/重证方案 + golden 门禁 |
| LIFE-04 | 迟到 wakeup、卡住的 demuxer、Dart 流协议源、延迟的 dispose hook 四类场景在拆除期不崩溃、不卡死、有界返回 | §6 四类场景逐项的现有防线（源码依据）与故障注入设计 |
| LIFE-05 | 既有同步 `dispose()` 契约不变；新增返回 `Future` 的异步拆除入口（名称阶段内定稿）；若采用有界等待，另提供显式等待 core 完全释放的入口并写入文档 | §7 api_freeze 基线核实（`dispose` 在 baseline，:51）、新增入口三件套（barrel `mpv_kit.dart:15` / `///` 文档 / CHANGELOG） |
| LIFE-06 | 「最坏 30 s」的定性修正为与源码一致（30 s 是「stop 到 idle」及跳过流桥 shutdown 的拆除上界；无上界点为 `mpv_wait_async_requests` / join / `cancel_open`） | §2.3 逐条对账：CONCERNS #5 原文 vs `stream_bridge.dart:186-198` / `mpv.dart:280-283` / patch 0006 / `client.c:397-403,530` / `loadfile.c:1331` / `options.c:1058` |
</phase_requirements>

## Summary

现有 `Mpv.dispose()` 的次序本身没有缺陷——六步（`_disposed` → 子客户端递归 → null wakeup → 每座流桥 `shutdown()` → `terminate_destroy`/`destroy` → 关 `NativeCallable`）与 libmpv 的线程契约严丝合缝（**VERIFIED** `packages/mpv_kit/lib/src/core/mpv.dart:257-302`）。缺陷只在一点：第 5 步 `mpv_terminate_destroy` 在**创建它的 isolate（平台线程）上同步执行一段不定长度的 C 代码**。逐行分解 vendored v0.42.0：它先同步发 `quit`（`client.c:440`），再等全部异步请求完成（`client.c:461` → `mpv_wait_async_requests`，内部 `wait_wakeup(ctx, INT64_MAX)` **无超时**，`client.c:397-403`），随后 `mp_thread_join(core_thread)`（`client.c:530`，**无超时**）与 `mp_destroy(mpctx)`（`client.c:532`，`main.c:178-220` 的整条 uninit 链——音频/视频输出反初始化、demuxer 终止、包缓存释放）。core 线程卡在长命令、网络流或 GPU 等待时，lock 与 join 都无限期阻塞。**CONCERNS #5 的「最坏 30 s」定性需要修正（LIFE-06）：** 30 s 是流桥 `openTimeout`/`readTimeout`（`stream_bridge.dart:186-198`）的数值，只约束「stop 到 idle」和任何**跳过或重排 bridge shutdown** 的拆除；现有 `Mpv.dispose()` 在 `terminate_destroy` 之前已对每座桥 `shutdown()`（`mpv.dart:280-283`），patch 0006 契约保证「`mpv_kit_stream_shutdown()` 返回后 `request_fn` 绝不再被调用、所有在等 mpv 线程立即放行」（**VERIFIED** `native/patches/0006-…patch:46-49,257`），所以卡在 Dart 流上的读不是现有拆除的上界——真正的无上界点是 `mpv_wait_async_requests`、core 线程 join 与 `cancel_open` 对 opener 线程的无超时 join（**VERIFIED** `loadfile.c:1325-1343`）。

官方给出的异步销毁路径是「先发 `quit`，再对 `MPV_EVENT_SHUTDOWN` 作出反应」（**VERIFIED** `client.h:529-532`），但握手只缩短 join：`mp_shutdown_clients` 在 core 线程上只把「等 2 s 后强制中止异步工作」（`client.c:553,570-573`）与 demuxer 终止（`demuxer-termination-timeout` 默认 0.1 s，`options.c:1058`）作为上界，而 `mp_destroy` 的 uninit 链仍在**调用 `terminate_destroy` 的那条线程**上执行（**VERIFIED** `main.c:178-220`）——mpv 上游自己承认退出时的清理代价随数据规模无界（#12294「several minutes to quit…written to swap」、#12566 packet pool fast-quit 提案至今 open，**CLAIMED**）。跨 isolate 能力（roadmap 标 UNVERIFIED）本轮已全部定性：libmpv client API「generally fully thread-safe, unless otherwise noted」（**VERIFIED** `client.h:136`），唯一硬禁令是「destroy 期间不得并发调用同一 context」（`client.h:523-524`）——序言之后 Dart 侧零句柄访问（`_disposed` + `_ensureAlive`，`mpv.dart:732-735`）与「序言后无任何 native→Dart 回调」（wakeup 已置空 + 流桥已 shutdown）共同满足它；`Isolate.run` 把「不回调 Dart 的昂贵 C 函数」移出 mutator 线程是 Dart 官方推荐做法（**VERIFIED** sdk#35766 更新 2023-12-18 + 本地 SDK `isolate.dart:155-228`）；卡死 helper **不可 kill**（`Isolate.kill` 只能中断 Dart 代码，**VERIFIED** sdk#46680 维护者答复），只能弃置——helper 只捕获两个 int/String，弃置代价为零。

**Primary recommendation:** 按 roadmap 铁律，第一步做 LIFE-01 七段实测探针（§5）：同步路径分解计时 + 握手探针（`quit` → SHUTDOWN 延迟 + 残余 `terminate_destroy`）+ helper 探针（`Isolate.run` 开销 + helper 墙钟），三平台落盘 `evidence/`；实测前不选变体。实现面无论选哪个变体都共用同一形状——**保留六步序言不动、只把第 5 步移走**：新增 `Future<void> disposeAsync()`（名字阶段内定稿），同步 `dispose()` 保持签名与语义；有界等待若被采用，提供显式 `coreDisposed` 类入口并成文（用户裁定项）。禁 `NativeFinalizer` 兜底（sdk#64897 开放崩溃 + 台账 CLAIMED 析构竞争，双理由）。

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| core 拆除各步耗时的分布 | libmpv core（C，`player/client.c`、`player/main.c`） | — | 每段耗时由 mpv 内部决定（demuxer 终止、包缓存规模、GPU 等待），Dart 侧只能测量与规避 |
| 「哪条线程跑 terminate_destroy」 | Dart `Mpv` 层（`mpv.dart`） | dart:isolate（helper 变体时） | 线程归属是 Dart 侧的选择；libmpv 契约只要求「destroy 期间无并发调用」（`client.h:523-524`） |
| 拆除期回调安全（wakeup / 流桥 request） | Dart 序言（null wakeup + `shutdown()`） | libmpv patch 0006 契约 | 序言返回后 native 不可能再回调进 Dart——这是把第 5 步移走的前提 |
| dispose hook 屏障（hook 先于 core） | Dart 高层 `Player`（`player.dart:1409-1421`） | — | `Player._dispose()` await 全部 hook 后才进 `mpv.dispose()`；异步化不得移动这条边界 |
| 故障注入与验收数值 | Dart 测试（`packages/mpv_kit/test`） | 三平台 hosted CI | 探针与故障场景都在测试代码里；macOS/Linux 数值来自 native-verify 六腿 |
| `NativeFinalizer` 兜底 | 禁用 | — | sdk#64897 开放崩溃 + 台账「与插件析构所有权迁移竞争」（CLAIMED）；用户裁定不使用 |

<standard_stack>
## Standard Stack

零新增依赖（里程碑硬约束）。本阶段不安装任何包，只用仓库已有之物 + Dart SDK 内建 API：

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| `package:test` | 1.32.0（`pubspec.lock` 解析值） | 分段探针与故障注入测试 | 仓库全部 Dart 测试的既有框架 |
| `package:ffi` | 2.2.0 | 既有 FFI 绑定（`bindings.dart` 的 `terminateDestroy`/`destroy`/`waitEvent`） | 既有，不改绑定表 |
| libmpv（vendored v0.42.0，client API 2.6） | bundle v0.1.9 钉住 | 被测对象：`mpv_terminate_destroy`/`quit`/`MPV_EVENT_SHUTDOWN`/`mpv_wait_async_requests` 全部为既有符号，无新增命令/属性 → 依赖测试约束不新增项 | 三平台 bundle 已在 CI |
| `dart:isolate` `Isolate.run`（helper 变体时） | Dart SDK 3.14.2（本机 VERIFIED） | 一次性 helper：在新 isolate 上跑 `terminate_destroy` | Dart 官方对「不回调 Dart 的昂贵 C 函数」的推荐做法（sdk#35766 2023-12-18 更新）；SDK 内建，非第三方依赖 |

**Installation:** 无。**Package Legitimacy Audit 不适用**（无新增 npm/PyPI/crates/pub 依赖）。

**Version verification（VERIFIED）：** `dart --version` = 3.14.2 stable（本机，2026-12-11）；`test-1.32.0`/`ffi-2.2.0` 取自 `.dart_tool/package_config.json`（31-RESEARCH 已核对，本阶段无改动）；bundle 路径 `D:/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/` 存在（44 文件，`libmpv-2.dll` 在位，本会话 `ls` 核实）。
</standard_stack>

## 1. 社区 sweep（2026-12-11，全部原文存 `evidence/sweep-2026-12-11/`，陈述按 CLAIMED 对待）

**执行方式（VERIFIED）：** GitHub REST `search/issues` + 仓库内容 raw 抓取，经本地代理 `http://127.0.0.1:7897`，`gh` + keyring 登录 token（未打印、未写入文件、未上命令行）。mpv 上游 14 条查询、dart-lang/sdk 9 条查询；命中与全文 JSON 都在 evidence 目录。`jq` 不在 PATH，用 node 解析。

### 1.1 mpv 上游（issue tracker）

| # | 标题（状态，日期） | 报告与结论（CLAIMED） | 与源码证据对照 |
|---|---|---|---|
| [#4891](https://github.com/mpv-player/mpv/issues/4891) | libmpv freeze when constantly creating and destroying multiple videos（closed 2017-09-18） | 反复 create/destroy 后冻结，停在 `mpv_terminate_destroy`；维护者怀疑是 win32 原生 pthreads wrapper，未修复即关闭 | **一致且是最贴近的事故画像**：`client.c:530` 的 join / `dispatch lock` 无超时；报告环境（Windows, mpv 0.27）与本仓库不同平台版本，仅作机制佐证 |
| [#12294](https://github.com/mpv-player/mpv/issues/12294) | Avoid free() on quit（closed 2023-08-29） | 「mpv take several minutes to quit because most of its memory was inactive and written to swap, which it has to read back to free」 | **一致**：退出清理随数据规模无界；落在 `mp_destroy` 的 `talloc_free(mpctx)` 链（`main.c:220`），即握手变体残余段 |
| [#12563](https://github.com/mpv-player/mpv/issues/12563) | Instant quit（closed 2023-10-04） | `demuxer-max-bytes=20GiB` + 大播放列表下 `q` 不能即时退出 | **一致**：同上，包缓存规模决定退出耗时 |
| [#12566](https://github.com/mpv-player/mpv/issues/12566) | demux/packet_pool: add fast quit mode（**open** 2023-10-05） | 「Iterating over all of them and deallocating takes a significant amount of time, especially if this memory gets swapped out」；提案跳过退出时逐包释放 | **一致且上游无解**：fast-quit 至今未合并 → v0.42.0 上 `mp_destroy` 段仍然数据依赖，握手/等 SHUTDOWN 不能消除它 |
| [#16409](https://github.com/mpv-player/mpv/issues/16409) | `mpv_destroy()` is called by `run_script()` after a client has potentially already called it（closed 2025-05-31，当天修复） | 双重 destroy 危险；维护者随后更新文档（6c6e813）：cplugin 句柄不得调 `mpv_destroy`/`mpv_terminate_destroy` | **相关**：句柄释放后任何使用都是 UAF（`client.c:485` 先 `talloc_free(ctx)` 再 join，`client.c:529-530` 注释也承认）；对应本仓库「close NativeCallable 必须在 destroy 之后、序言后零句柄访问」的次序约束 |
| [#14472](https://github.com/mpv-player/mpv/issues/14472) | libmpv: leaking 1 handle with each new mpv instance（closed 2024-07-01） | 每次 `mpv_create`+`terminate_destroy` 循环泄漏 1 个 core 线程句柄（win32-threads 构建线程句柄未关）；定位到 win32-threads 特性 | **相关（副作用类）**：create/destroy 循环在 Windows 上的泄漏历史；本仓库 1000 轮 lifecycle soak（`lifecycle_test.dart`）是现成回归防线 |
| [#9385](https://github.com/mpv-player/mpv/issues/9385) | mpv hangs with certain FLAC files（**open** 2021-11-03） | 栈停在 `mpv_get_property → mp_dispatch_lock → pthread_cond_wait` | **一致**（31-RESEARCH 已收录）：同步调用可被 core 无限拖延——`quit` 命令本身也是同步命令（`client.c:440` `mpv_command`），理论上同风险，握手探针必须实测 |
| [#8509](https://github.com/mpv-player/mpv/issues/8509) | libmpv: mpv_render_context_free crash（closed 2021-01-24） | render context 拆除顺序崩溃 | **相邻**：对应 C5-2「core 先于 render context 销毁」——本阶段不动 render 侧（保护面），Phase 33 lease 才覆盖 |

**没找到的（重要阴性结果）：** 以 `mpv_terminate_destroy hang` / `mpv_destroy hang` / `shutdown+libmpv+slow` 为主题的**开放**事故报告为 0 条——除 #12566 的数据规模类退出慢与 #4891 的历史冻结外，tracker 里没有「terminate_destroy 本身挂死」的在案缺陷。也就是说：无界风险是**契约与结构事实**（`INT64_MAX` 等待 + 无超时 join），不是高频事故报告；测试环境（本地合成 WAV、无网络流）下实测数值大概率很小，**这正是需要数值说话、而不是按最坏情况选型的原因**。

### 1.2 Dart SDK（issue tracker + 官方文档）

| # | 标题（状态，日期） | 内容（陈述 CLAIMED，文档语义 VERIFIED） | 对本阶段的意义 |
|---|---|---|---|
| [#35766](https://github.com/dart-lang/sdk/issues/35766) | dart:ffi asynchronous C execution（**open** 2019，**2023-12-18 更新**） | 「The recommended way to do this is to use `Isolate.run`」——对**不回调 Dart 的昂贵 C 函数**，官方推荐 `Isolate.run(() { callVeryExpensiveCFunction(); ... })` | helper 变体的官方背书；前提「不回调 Dart」由序言保证（wakeup 置空 + 流桥 shutdown 后无任何 native→Dart 回调，**VERIFIED** §2.4） |
| [#46680](https://github.com/dart-lang/sdk/issues/46680) | Isolate.kill() doesn't kill infinite loop in dart:ffi code（closed 2021-07-22） | 维护者 rmacnak-google：「`Isolate.kill` is not expected to work if the target isolate is blocked in foreign code. It can only interrupt Dart code.」 | **helper 卡住时的处置定论**：不可 kill、只能弃置；helper 必须一次性、只持有可发送的最小状态，弃置代价 = 0 |
| [#64897](https://github.com/dart-lang/sdk/issues/64897) | VM crash in RunAndCleanupFinalizersOnShutdown…（**open** 2026-11-10，`area-vm,crash`） | `Isolate.kill(immediate)` 与 finalizer 注册竞态可崩整个进程 | **禁 `NativeFinalizer` 兜底的第二理由**（第一理由是台账 CLAIMED「与插件析构所有权迁移竞争」，PITFALLS:202）；两理由叠加，该禁令在源码层成立 |
| [#61887](https://github.com/dart-lang/sdk/issues/61887) | Native callables: Allow closing natively（**open** 2025-10-31） | native 侧无法 `close()` 一个 NativeCallable；只能从 Dart 关 | 现有次序「`terminate_destroy` 返回后才 `_wakeup.close()`」（`mpv.dart:283-284`）是唯一正确形态；异步化后 close 时机由 Dart 侧掌控 |
| [#61272](https://github.com/dart-lang/sdk/issues/61272) / [#61316](https://github.com/dart-lang/sdk/issues/61316) | High number of FFI callbacks can cause deadlocks / Fix deadlock in NativeCallable.listener（closed 2025-08，已修复） | 大量 listener 回调下的 VM 死锁，2025-08 修复 | 仅作环境卫生记录：Dart 3.14.2 含修复；本仓库每实例 1 个 wakeup listener + 每桥 1 个 request listener，规模小 |

### 1.3 其他 libmpv binding 的拆除模式（源码全文在 `evidence/sweep-2026-12-11/`）

| Binding | 拆除做法（源码 VERIFIED，抓取 2026-12-11） | 与本仓库对照 |
|---|---|---|
| **media_kit**（Dart） `media_kit/lib/src/player/native/player/real.dart:98-121` | `dispose()` 内 `NativeReferenceHolder.remove(ctx)` → `stop` → **`Future.delayed(5 s)` 后在同一条 UI isolate 上调 `mpv_terminate_destroy(ctx)`**，无任何完成跟踪 | 「延迟 5 秒」只是把阻塞**推迟**出 dispose 的返回路径，阻塞仍然落在平台线程上，且不可观测、不可等待——不满足 LIFE-02 的数值验收，**不采纳**；其教训是「魔法数字延迟 + 无上报」恰是本阶段要避免的形态 |
| **python-mpv**（Python） `mpv.py:53-73` | 专用事件线程跑 `mpv_wait_event`；`terminate()` 拒绝在事件线程上调用（UserWarning：「quit() → wait_for_shutdown() → 从主线程 terminate()」），否则在**调用线程**上 `_mpv_terminate_destroy` + join 自己的事件线程 | 官方握手法（quit → SHUTDOWN）在真实 binding 中的成熟用法（V1 变体的先例）；注意其 terminate 仍在主线程阻塞，握手只是缩短它 |
| **libmpv-rs**（Rust） `ParadoxSpiral/libmpv-rs src/mpv.rs` | `impl Drop for Mpv` → 同步 `mpv_terminate_destroy`；`unsafe impl Send/Sync for Mpv`（句柄可跨线程移动，完全信赖 client API 线程安全） | 最朴素形态：谁持有谁销毁、不试图移线程；佐证「句柄地址跨线程传给 destroy 调用」在 binding 层是常规操作（配合 `client.h:136`） |
| **fvp**（Dart，wang-bin） `lib/src/global.dart` / `lib/src/controller.dart`（本会话抓取，`dispose`/`terminate` 出现次数均为 0） | Dart 层**完全没有**销毁入口——mpv 句柄完全由 native 插件持有与释放（新版基于 mdk-sdk） | 另一个极端：销毁下沉 native。与本仓库「句柄在 Dart、保护面在 Dart」的架构不兼容，仅作谱系记录 |
| **mpv.js**（JS，Kagami/mpv.js，446 stars，最后推送 2024-01-17 但内容为 2017 era） | PPAPI pepper 插件，mpv 跑在插件进程内 | 架构性淘汰（PPAPI 已死），无参照价值，排除 |

**sweep 纪律对账：** 每条 CLAIMED 都附 URL 且全文已打开存 evidence；未复制任何第三方代码入库；未把社区陈述当作设计依据——设计依据只有 `client.h` 契约与 vendored 源码。

## 2. 源码级现状（ground truth，全部本会话逐行读取）

### 2.1 现有 `Mpv.dispose()` 六步次序（VERIFIED `packages/mpv_kit/lib/src/core/mpv.dart:257-302`）

```dart
void dispose() {
  if (_disposed) return;            // 258
  _disposed = true;                 // 259 —— 之后任何 Dart 侧入口都被 _ensureAlive 拒绝（:732-735）
  _drainTimer?.cancel();            // 260-262 停掉事件排空的续接 timer
  for (final c in _children.toList()) { c.dispose(); }   // 267-269 子客户端递归（core 需要零客户端才能终止）
  _parent?._children.remove(this);  // 270-271
  bindings.setWakeupCallback(handle, nullptr, nullptr);  // 277 —— 句柄仍存活时置空回调
  for (final b in _streamBridges) { b.shutdown(); }      // 280-282 —— 放行所有等 Dart 流的 mpv 线程
  (_owner ? bindings.terminateDestroy : bindings.destroy)(handle);  // 283 —— 本阶段要移走的一步
  _wakeup.close();                  // 284 —— core 没了才能关回调（ffi.dart:509-512：close 后再调用 = UB）
  for (final b in _streamBridges) { b.close(); }         // 285-287
  /* 289-301：_pending 全部以 StateError 完成（future.ignore() 防未处理错误）、关闭 observers 与 events */
}
```

关键事实：
- **`handle` 是公开裸字段**（`mpv.dart:137-138`），dispose 后即悬空（`client.c:485` 释放句柄内存）——这就是 Phase 33 lease 的挂载点，本阶段不改。
- **wakeup 设计：** `NativeCallable<MpvWakeupFn>.listener`（`mpv.dart:29`），回调在拥有 isolate 的事件循环上排空 `mpv_wait_event(0)`（`_drain`，`mpv.dart:756-778`，timeout 0 永不阻塞，`client.h:1706` 允许）。
- **`waitAsyncRequests` 已暴露**为公共方法（`mpv.dart:690-694`）——探针可直接用它做有界等待实验，无需新增绑定。
- 子客户端注释已写明硬约束（**VERIFIED** `mpv.dart:146-152`）：`mpv_terminate_destroy` 会等全部客户端（含 weak）消失（`client.c:561-563`），而只有本 isolate 能销毁它们——**所以子客户端必须在第 5 步之前销毁，这条次序在异步变体里同样不可移动**。

### 2.2 `mpv_terminate_destroy` 的真实步骤分解（VERIFIED，`native/mpv/player/client.c:429-534`）

| 段 | 位置 | 内容 | 上界性质 |
|---|---|---|---|
| ① quit | `client.c:440` | `if (terminate) mpv_command(ctx, {"quit", NULL})` —— **同步命令**，走 `mp_dispatch_lock` | core 忙时受 dispatch 排队（同 #9385 机制） |
| ② abort | `client.c:456` | `abort_async(mpctx, ctx, 0, 0)` —— 触发本 client 全部在途工作的 cancel | 触发本身 O(n)，快 |
| ③ **等待异步请求** | `client.c:461` → `mpv_wait_async_requests`（397-403） | `while (ctx->reserved_events || ctx->async_counter) wait_wakeup(ctx, INT64_MAX);` | **无上界**：有未回复的异步请求（尤其正被 demuxer/流桥拖住的）就无限等 |
| ④ 句柄释放 | `client.c:466-489` | 从 client 表摘除、`talloc_free(ctx)`（485） | 快；此后句柄地址悬空（注释 514-515 明言 have_terminator 保 mpctx 活） |
| ⑤ 请求 core 停 | `client.c:519-527` | `mp_dispatch_lock`（**注释 517-518：要求 core 线程仍活着**）→ `stop_play = PT_QUIT` → `terminate_core_thread = true` → `mp_wakeup_core` | core 卡死时 lock 无上界（同 ①） |
| ⑥ **join core 线程** | `client.c:530` | `mp_thread_join(mpctx->core_thread)` | **无上界**：core 线程要先走完 `mp_shutdown_clients`（client.c:609）——其内部「等 2 s 后强制 abort_async」（553,570-573）与 demuxer 终止循环（`loadfile.c` `kill_demuxers_reentrant`，`demuxer-termination-timeout` 默认 0.1 s，`options.c:1058`）有界，但强制 abort 之后的实际退出仍取决于驱动状态 |
| ⑦ mp_destroy | `client.c:532` → `main.c:178-220` | `mp_shutdown_clients`（幂等直通）→ uninit IPC/音频输出/视频输出 → `mp_clients_destroy` → osd/input/clipboard → `uninit_libav` → `talloc_free(mpctx)` | **数据依赖**：视频输出反初始化含 GPU 等待；包缓存逐包释放随 demuxer 缓存规模线性（上游 #12294/#12566：极端分钟级） |

`cancel_open`（**VERIFIED** `loadfile.c:1325-1343`）：触发 `open_cancel` 后 `if (mpctx->open_active) mp_thread_join(mpctx->open_thread);`（1331）——对 opener 线程的 join **无超时**；在 `uninit_playback`/`loadfile` 收尾路径上被调用（1349, 1364, 1398, 1428, 2329）。opener 线程若卡在忽略 cancel 的 C 代码（DNS、慢盘），这一步独立无上界。

**「二次 terminate 不阻塞」条款（VERIFIED `client.h:532-535`）：**「If another mpv_handle already called mpv_terminate_destroy(), this call will not actually block. It will destroy the mpv_handle, and exit immediately」——本仓库子客户端 dispose 用的是 `mpv_destroy`（`mpv.dart:283` 三元，非 owner），不依赖此条款。

### 2.3 「最坏 30 s」逐条对账（LIFE-06 修正依据，全部 VERIFIED）

| 来源主张 | 源码事实 |
|---|---|
| CONCERNS #5：「a wedged demuxer/GPU wait can stall the platform thread for up to the 30 s stream-bridge read timeout」（`.planning/codebase/CONCERNS.md:15,89-90`） | 30 s 的出处是 `StreamBridge.openTimeout`/`readTimeout`（**VERIFIED** `stream_bridge.dart:186-198`，两个 `@visibleForTesting static Duration = 30 s`）。它们约束**播放期间**每条 open/read/seek 的 Dart 侧回答时限 |
| 隐含推理「dispose 会被 30 s 流桥读卡住」 | 不成立：`Mpv.dispose()` 在 `terminate_destroy` **之前**对每座桥 `shutdown()`（`mpv.dart:280-283`）；`shutdown()` 调 native `mpv_kit_stream_shutdown`，patch 0006 契约「Only mpv_kit_stream_shutdown() releases begun requests early: after it…request_fn is never called after mpv_kit_stream_shutdown() returns」（**VERIFIED** `native/patches/0006-…patch:46-49`），mpv 线程的等待谓词 `while (req->state != REQ_DONE && !abandoned(req))`（patch:257）在 shutdown 后立即放行。**已被 `_b.begin` claim 的读也由 shutdown 放行**——cancel 放不掉、只有 shutdown 放得掉（patch:81,214-228） |
| 30 s 真正约束的场景 | 「`stop` 到 idle」：stuck 的 open 在 30 s `openTimeout` 后以 `loading_failed` 失败（`stream_bridge.dart:181-187` 注释明言「an opener that never answers freezes stop/loadfile until dispose」）；以及任何**跳过或重排 bridge shutdown** 的拆除路径——这就是 30 s 数值的正确归属（与 SUMMARY X7、ARCHITECTURE 更正一致） |
| 现有拆除的真正无上界点 | §2.2 段 ③`mpv_wait_async_requests`、段 ⑥`mp_thread_join`、`cancel_open` 的 `mp_thread_join(open_thread)`（`loadfile.c:1331`）、段 ⑦ 的数据依赖清理（`main.c:178-220`） |

**结论（feeds LIFE-06）：** 修 CONCERNS #5、todo 文件与 SUMMARY 的表述为「30 s 是 stop→idle 与跳过流桥 shutdown 拆除的上界；无上界点是 `mpv_wait_async_requests`/join/`cancel_open`」；C-#5 的价值是「把不定长度的 core 拆除移出平台线程」，不是「修 30 s bug」。另据 ARCHITECTURE（**VERIFIED** 源码分析）：`kMaxBackoff{5000}` 也不是渲染线程 join 上界——`quit_` 在等待谓词里，退避期会被立即唤醒；该表述同样属于本阶段文档修正范围（todo 文件 :24-27）。

### 2.4 流桥 shutdown 语义与「序言后零回调」安全论证（VERIFIED）

1. `mpv_set_wakeup_callback(ctx, NULL, NULL)` 返回后，mpv 不可能再调 wakeup 回调（`client.c:380-384`：置空即 `if (ctx->wakeup_cb)` 恒假；反之注册**非空**回调会在调用线程上被**立即**同步调用一次——所以拆除路径绝不能「重新注册」回调，PITFALLS C5-1 已记录）。
2. 每座桥 `shutdown()` 返回后，`request_fn` 绝不再被调用、所有在等 mpv 线程放行（patch 0006:46-49）。
3. 已投递到 `NativeCallable.listener` 端口但未执行的旧事件：回调体 `_onWakeup` 首行检查 `_disposed`（`mpv.dart:745`）→ 直返；`_drain` 循环条件也带 `_disposed`。
4. 因此**序言（步骤 1-4）返回之后，native 不可能再进入任何 Dart 回调**——这是把第 5 步移到任何其他线程/isolate 的完整安全前提。Dart 侧并发禁令由 `_disposed` + `_ensureAlive`（`mpv.dart:732-735`）满足：序言后 Dart 侧零句柄访问。

### 2.5 `Player._dispose()` 屏障（VERIFIED `packages/mpv_kit/lib/src/player/player.dart:1395-1440`）

`_dispose()` 分阶段（`stage()` 包错误隔离）：**先 await 全部 dispose hook**（1409-1415，注释「A render context hook must still free the context before the core, so hooks stay first」）→ 取消订阅 → `mpv.dispose()`（1419-1421）→ 关流 → 关状态。`dispose()` 用 `_disposeFuture` 去重（1386-1390）。**与 Phase 33 的联合验收点就在这里：异步拆除的起点（离开平台线程的那一步）必须仍然位于 1414 行「全部 hook await 完」之后**——变体实现不得把 hook 等待并行化。

### 2.6 `MpvLibrary.open` 缓存粒度与 helper 的前提（VERIFIED `packages/mpv_kit/lib/src/ffi/library.dart:49,55,89-109`）

- `_bindings` 与 `resolvedPath` 都是 **Dart static**（49, 55）——每 isolate 一份。类文档「进程内唯一的 libmpv 实例」只对「库只映射一次」成立（SUMMARY X8 的修正）。
- `open({path})` 的缓存优先（90-100）：helper isolate 里缓存是 null，会按 env `MPV_KIT_LIBMPV_PATH` → 平台默认名重新解析——**若父 isolate 用显式 `libraryPath` 创建而 env 未设，helper 会解析到不同的候选**。所以 helper 必须显式传入 `MpvLibrary.resolvedPath`（非空时），空则说明父 isolate 走的默认解析，helper 重走默认解析可达同一库。
- Windows 的 `_prependWindowsSearchPath` 是进程全局副作用（`SetEnvironmentVariableW`，library.dart:176-190，documented-wontfix CONCERNS #11）——helper 重跑无害（`startsWith` 守卫），且保证依赖闭包在 helper 里同样可解析。

## 3. 跨 isolate 能力核查（roadmap 标 UNVERIFIED 的三项，本轮逐项定性）

### 3.1 句柄地址交给另一 isolate 的 destroy 调用，契约上安全吗？

**VERIFIED，安全**，依据三条：
1. 「The client API is generally fully thread-safe, unless otherwise noted.」（**VERIFIED** `native/mpv/include/mpv/client.h:136`）——`mpv_terminate_destroy` 无 per-function 线程限制条款；libmpv-rs 的 `unsafe impl Send/Sync for Mpv`（§1.3）是 binding 层的同类实践。
2. 唯一禁令是「Since mpv_destroy() is called somewhere on the way, it's not safe to call other functions concurrently on the same context」（**VERIFIED** `client.h:523-524`）——序言后 Dart 侧零句柄访问（`_disposed`/`_ensureAlive`，§2.4）与「native 侧对该句柄的其余调用者」两项都满足；native 侧（mpv_kit_video 插件）对句柄的访问由 Phase 33 lease 管，不在本阶段。
3. `mpv_wait_event` 的单线程规则（**VERIFIED** `client.h:1699`「Only one thread is allowed to call this on the same mpv_handle at a time」）不构成障碍：helper **不调** `wait_event`（destroy 路径不取事件）；拥有 isolate 的 `_drain` 也已在序言后停摆（`_disposed`）。

**sendability（Dart 侧）：** 闭包能带进 helper 的只有 `int`（`handle.address`）与 `String?`（`MpvLibrary.resolvedPath`）。不能捕获 `this`：`Mpv.bindings` 持 `DynamicLibrary`，而 SendPort 异常清单明确列出 `DynamicLibrary`、`Finalizable`、`NativeFinalizer`、「Objects with native resources (subclasses of e.g. NativeFieldWrapperClass1)」不可发送（**VERIFIED** api.dart.dev `SendPort.send` + 本地 SDK `isolate.dart:200-208`「if the state includes objects that can't be sent between isolates, a runtime failure」）。`Pointer` 本身只是 int 包装可发送，但按 ARCHITECTURE 惯例只传 `address`（int）更干净。

### 3.2 拥有 isolate 在 helper 运行期间退出，会发生什么？

- **机制（VERIFIED）：** Dart isolate 相互独立，无父子级联死亡语义；`Isolate.run` 的结果经 `Isolate.exit` 传送（**VERIFIED** 本地 SDK `isolate.dart:831-834`「reassigned to the receiving isolate without copying」、`isolate.dart:197-198`）。父 isolate 死亡时结果无人接收，但 helper 自身的运行与 mpv core 的拆除继续进行——它只持有两个值，拆完自然退出。
- **边角（CLAIMED，需阶段探针确认）：** 无人等待的 helper 的最终退出与资源回收（helper 退出即 VM 回收其堆；mpv core 已被它释放）。「拥有 isolate 死亡而 helper 仍卡在 C 里」的场景与 Flutter 平台主 isolate 的存活期（进程同生命周期）不相交，仅在测试 isolate 场景出现——探针方案进 §5。
- **结论：** 「owning isolate exits while helper runs」不产生 libmpv 层危险（destroy 期间无并发调用依然成立——死 isolate 不再调用任何东西）；唯一后果是调用方永远拿不到完成信号，这正是「有界等待 + 可见上报」要覆盖的。

### 3.3 `NativeCallable` 生命周期（VERIFIED 本地 SDK `D:/flutter/bin/cache/dart-sdk/lib/ffi/ffi.dart:372-530` + api.dart.dev）

- `listener`：「can be invoked from any thread」；参数经 SendPort 投递到**创建它的 isolate 事件循环**异步执行；只支持 void 返回；「The Isolate that created the callback will be kept alive until close is called」。
- `close()`：「Further calls to existing [nativeFunction]s will result in undefined behavior」；「Subsequent calls to [close] will be ignored」；「It is safe to call [close] inside the [callback]」。
- `isolateLocal`：「It will abort the process if invoked on any other thread」——本仓库全部回调都用 listener（`mpv.dart:29`、`stream_bridge.dart:154`），正确。
- `keepIsolateAlive` 默认 true（519-523）：helper 变体里 helper **不创建**任何 NativeCallable（destroy 不回调），无泄漏面；拥有 isolate 的 wakeup callable 在尾声 `close()`（`mpv.dart:284` 次序不变）。
- **对「close 时机」的结论：** close 必须晚于「core 确定不再调它」。现有次序（destroy 返回后才 close）在同步路径上天然成立；异步路径上有两处安全选项——(a) 等 helper 完成后 close（保守，次序与现状逐字对应）；(b) 序言后立即 close（由 §2.4 的「序言后零回调」保证安全）。**推荐 (a) 作为默认**（次序保持，LIFE-03 的「保持」分支），(b) 仅在故障测试重证后作为有界等待变体的组成部分（LIFE-03 的「重证」分支）。

### 3.4 helper 卡住时的处置（定论，VERIFIED sdk#46680）

「`Isolate.kill` is not expected to work if the target isolate is blocked in foreign code. It can only interrupt Dart code.」（dart-lang/sdk 维护者，2021-07-22）——**卡在 `mpv_terminate_destroy` 里的 helper 不可 kill**。处置只能是：弃置（不等待、让其随 C 调用最终返回而自灭）+ 可见上报。因此 helper 必须是一次性的（roadmap 约束）：弃置的残留成本 = 一个持两个 int/String 的 isolate 存活至 C 调用返回，且永不复用。**任何「杀 helper」的设计都是 never**；「弃置 + 上报」应写进实现契约。

### 3.5 `NativeFinalizer` 为什么必须禁用（双重理由）

1. **本仓库台账（CLAIMED）：** 「不要在 `Mpv` 上加 `NativeFinalizer` 作为替代：仓库台账已记录它会与插件的析构所有权迁移竞争」（PITFALLS:202；29-TRIAGE 保护面约束）。用户裁定也已锁定「不用 `NativeFinalizer` 兜底」。
2. **SDK 现状（VERIFIED）：** sdk#64897（open，2026-11-10，`area-vm,crash`）：isolate 被杀时注册 finalizer 可致 `RunAndCleanupFinalizersOnShutdown` 进程级崩溃；sdk#61887（open）：callable 不能从 native 侧关。dispose 恰是「句柄释放时序被刻意编排」的路径，finalizer 的非确定性回调时机与之正交。

## 4. 三个变体：机制、安全包络、裁定所需数据

> 三个变体**不互斥**：V3（有界等待）是任何 V1/V2 之上的调用方契约策略；V1 与 V2 是「第 5 步在哪条线程跑」的两种答案。roadmap 要求由 LIFE-01 数据裁定；本节给出每个变体「承诺把平台线程阻塞压到什么上界、残余风险是什么、需要哪些数据才能选它」。

### 4.1 V1 libmpv 握手（`quit` → `MPV_EVENT_SHUTDOWN` → `terminate_destroy`）

- **机制：** 拥有 isolate 先发 `quit`（同步命令或 `commandString`），等待自己的事件流上出现 `MPV_EVENT_SHUTDOWN`（core 线程的 `mp_shutdown_clients` 每轮广播，**VERIFIED** `client.c:576`），然后执行 `terminate_destroy`——此时 core 已在退出流程中，段 ⑥ join 的等待主体已在等待期间流逝。
- **官方依据：** `client.h:529-532`「If you want asynchronous destruction, just run the "quit" command, and then react to the MPV_EVENT_SHUTDOWN event」；`MPV_EVENT_SHUTDOWN` 文档「the client should react to this and quit with mpv_destroy() as soon as possible」（`client.h:1250-1256`）。python-mpv 是成熟先例（§1.3）。
- **平台线程阻塞上界：** `quit`（同步命令，core 忙时可排队）+ SHUTDOWN 等待（**事件等待在 isolate 事件循环上进行，不阻塞线程**——现有事件泵是 wakeup + timeout-0 排空）+ 残余 `terminate_destroy`（段 ③④⑤⑦：`wait_async_requests` 应已归零、join 应近零、`mp_destroy` 仍数据依赖）。**关键残余：段 ⑦ 与段 ③ 的无界性没有被消除，只是大概率变小**——SHUTDOWN 到达时 core 线程仍在跑退出链，`mp_destroy` 的包缓存释放仍在拥有 isolate 上执行（#12294/#12566 证明极端分钟级）。
- **裁定所需数据：** ① quit 的分发耗时（core 忙/闲两种状态）；② quit→SHUTDOWN 延迟（含卡住 demuxer 场景）；③ SHUTDOWN 之后的残余 `terminate_destroy` 耗时。**若 ③ 在三平台都 << 有界目标，V1 单独成立**；若 ⑦ 占大头，V1 必须与 V3 组合或让位给 V2。
- **注意：** SHUTDOWN 之后**不能再**走 `mpv_destroy`（文档要求尽快 destroy——但那是给「只想脱离」的客户端的；本仓库要终止 core，仍需 `terminate_destroy`）。握手探针需验证 SHUTDOWN 后 `terminate_destroy` 不违反「二次调用不阻塞」条款的实际行为。

### 4.2 V2 一次性 helper isolate（`Isolate.run` 把第 5 步整体移走）

- **机制：** 序言（现有 1-4 步不动）→ `await Isolate.run(() => _terminateIn(addr, resolvedPath))` → 尾声（close callable、pending 完成、流关闭，现有 284-301 原样）。helper 内 `MpvLibrary.open(path: resolvedPath)` 后调 `bindings.terminateDestroy(Pointer.fromAddress(addr))`——只捕获 int + String（§3.1 sendability）。
- **官方依据：** sdk#35766（2023-12-18）：「The recommended way to do this is to use `Isolate.run`」，适用前提「不回调 Dart 的 C 函数」由序言保证（§2.4）。
- **平台线程阻塞上界：** 序言（µs–ms 级，纯 Dart + 2 个 FFI 调用）+ `Isolate.run` 的一次性 spawn 开销 + 尾声（µs 级）。**与 mpv 状态完全解耦**——哪怕 core 卡死，平台线程阻塞仍是常数。这是唯一在「core 卡死」这一最坏场景下仍给数值硬上界的变体。
- **残余风险与约束：** ① helper 卡死不可 kill（§3.4）→ 弃置 + 上报契约；② `disposeAsync()` 的 Future 在 helper 卡死时**永不完成**（或必须有界包装——进入 V3）；③ helper 用 `MpvLibrary.open(path: resolvedPath)` 重建绑定（§2.6）；④ spawn 开销三平台待测（Windows 进程内线程创建 vs macOS/Linux，无 fork 语义差异——Dart isolate 是 VM 内新线程 + 堆快照/sendport 消息，预期 ms 级，**UNVERIFIED，探针实测**）；⑤ 闭包意外捕获导致的 send 失败是运行期错误（isolate.dart:204-208）——探针必须先跑通最小闭包。
- **裁定所需数据：** spawn 开销 + helper 墙钟（三平台、core 忙/闲、卡 demuxer 注入场景）。「dispose 变快了」不算数——验收数是平台线程连续阻塞（= 序言 + spawn + 尾声），不是 Future 完成时间。

### 4.3 V3 有界等待（调用方契约策略，叠加在 V1/V2 之上）

- **机制：** 序言完成后，不等（或只等至多 T）第 5 步结束就执行尾声——由 §2.4，「序言后零回调」使尾声提前**安全**。`Player.dispose()`（已是 `Future<void>`）可在 T 内等待；超时后 `disposeAsync()` 仍返回，core 的死亡在后台继续。
- **代价（为什么需要用户裁定）：** `Player.dispose()` 完成时 core 可能尚未消失——`player.mpv.handle` 地址在窗口期内是「正在死而不是已死」；需要显式 `coreDisposed` 类 API（`Future<void> coreDisposed` 或等价）+ 文档 + 与 Phase 33 lease 的衔接（lease 未清零时 dispose 的有界等待挂点就在序言后）。**采用与否、T 取值、API 形态 = 阶段级待裁定（需用户决定）。**
- **裁定所需数据：** 序言耗时数值（V3 的 T 必须覆盖序言 + lease 等待）；以及 V1/V2 数据（决定第 5 步放哪）。

### 4.4 裁定矩阵与决策菜单

| 维度 | V1 握手 | V2 helper | V3 有界等待 |
|---|---|---|---|
| 平台线程最坏阻塞 | 段③+⑦残余（数据依赖，可能分钟级极端） | 序言 + spawn + 尾声（与 core 状态解耦） | 同所选承载变体 + T |
| 是否消除段③④⑥⑦的不确定性 | 只缩短 ⑥ | 全部移出平台线程 | 不改变，只是不再等 |
| 实现面积 | 新增握手编排（quit + SHUTDOWN 监听 + 状态机），次序被改写 → LIFE-03 走「重证」分支 | 最小侵入（六步序言/尾声原样，仅第 5 步换载体），次序「保持」分支 | 在 V1/V2 之上加等待与 `coreDisposed` API |
| 已知先例 | python-mpv；client.h 官方路径 | sdk#35766 官方推荐；media_kit 的反例（5 s 延迟不可观测） | 无直接先例，纯契约决策 |
| 失效模式 | quit 同步排队（core 忙）；SHUTDOWN 不来的卡死面 | helper 卡死不可 kill → 弃置；Future 不完成 → 需 V3 或文档化 | 超时后 core 仍活着 → 契约弱化必须显式 |
| 依赖数据 | quit 分发 / SHUTDOWN 延迟 / 残余 terminate_destroy | spawn 开销 / helper 墙钟 | 序言耗时 |

**给 planner 的菜单（不替用户裁定）：**
- **D-变体（数据裁定，非用户主观选择）：** LIFE-01 数据齐后按 §4.1–4.3 的「裁定所需数据」逐项对照；V2 是唯一在「core 卡死」场景下有硬上界的承载，V1 在「正常退出」场景下可能已够——若数据如此，可组合「V1 握手（加速正常路径）+ V2 helper（承载最坏路径）」或「V2 + V3」，由数据定。
- **D-有界等待【需用户决定】：** 是否采用、T 取值、`coreDisposed` API 形态与文档（LIFE-05 第三句）。
- **D-命名（阶段内定稿）：** `disposeAsync()` 是 ARCHITECTURE 暂名；候选 `disposeAsync` / `disposeAsyncCore` / `closeAsync`，定稿后 barrel + `///` + CHANGELOG 三件套。

## 5. LIFE-01 分段实测设计（第一步，数据先于裁定）

### 5.1 分段定义与测量点

探针在 `packages/mpv_kit/test/` 新文件（建议 `dispose_probe_test.dart`，避免污染 lifecycle tag 的 RSS 前提；不 skip，让六腿 CI 自然跑）。**每段用 `Stopwatch` 记录并输出一行 `C5-PROBE {…}` JSON**（默认 reporter 非 TTY 下 print 可见，31-RESEARCH §5.1 已验证的做法）：

| 段 | 测什么 | 怎么测 |
|---|---|---|
| P-序言 | `_disposed` → 子客户端 → null wakeup → 每桥 `shutdown()` 的墙钟 | 直接 Stopwatch 包住（现状代码路径） |
| P-quit | `mpv_command("quit")` 的分发耗时（在 `terminate_destroy` 内部，用 `commandString('quit')` 先行等价测量） | 空闲 core + 忙 core（播放 4K 负载/occupier）两种状态 |
| P-SHUTDOWN | `quit` → 事件流收到 `MPV_EVENT_SHUTDOWN` 的延迟 | 订阅 `mpv.events`，等 `ShutdownEvent`；**事件等待不阻塞线程**（timeout-0 泵），延迟数值如实记录 |
| P-残余 | SHUTDOWN 后 `terminate_destroy` 的墙钟（V1 残余段） | 收到 SHUTDOWN 后 Stopwatch 包 `terminateDestroy` |
| P-同步全拆 | 现状 `terminate_destroy` 总墙钟（分解参照） | Stopwatch 包 `bindings.terminateDestroy` |
| P-async | `mpv_wait_async_requests` 有在途请求时的行为（有界性证据） | 发 N 条 `getPropertyAsync` 后 `waitAsyncRequests()` 计时（现有公共方法，`mpv.dart:690-694`） |
| H-join | `cancel_open` 场景的等价观测 | 不直接测 C 内部 join；用「loadfile 网络流/慢流 + 立即 dispose」端到端测量并记录是否触顶 |
| I-spawn | `Isolate.run(() => 1)` 的空载开销 | Stopwatch，三平台各 N 次 |
| I-helper | helper 变体端到端：序言 + `Isolate.run(terminate)` + 尾声；**平台线程连续阻塞 = 序言+spawn+尾声**，helper 墙钟单列 | 与 P-同步全拆 同场景对照 |
| 场景注入 | 卡住 demuxer（`--demuxer-max-bytes` + 大文件 或占住 read 的 Dart 流源不 answer→shutdown 放行对照）、迟到 wakeup（dispose 后发 wakeup）、延迟 hook（`addDisposeHook` 慢 hook） | 故障注入组，进 §6 |

**验收指标定义（LIFE-02）：** 「dispose 期间平台线程最长连续阻塞时间」= dispose 调用栈内**单段同步执行**（无可 await 边界）的最长墙钟。helper 变体下 = max(序言, spawn, 尾声)；同步基线 = `terminate_destroy` 单段。探针必须**同时输出两种口径**（平台线程阻塞 vs dispose 完成墙钟），防止把「Future 化」当证据。

### 5.2 落盘与三平台

- 本机 Windows x64：`evidence/probe-2026-12-XX/` 存探针源码 + 原始 `run*.log`（**本地目录，不提交**；仅 RESEARCH.md/计划文档入库）。
- 三平台：`native-verify.yml` 六腿（**VERIFIED** `.github/workflows/native-verify.yml`：linux ×2 :28/:45、coverage :160、macos 矩阵 :256、windows 腿）自然携带探针；跑完摘录含 run id/job id 的日志行到 `evidence/ci/ci-runs.txt`（31 的做法）。
- **禁止 sleep/retry**：每场景一次测量、失败即失败；数值是记录不是断言（除「平台线程阻塞 ≤ 目标值」这条 LIFE-02 断言外，目标值由 LIFE-01 数据定后写入计划）。

### 5.3 环境事实（VERIFIED 本会话）

| 项 | 值 |
|---|---|
| 分支 | `feat/mpv-master-upgrade` @ `59b3504`（Phase 31 收尾提交），本阶段继续在此分支 |
| Dart | 3.14.2 stable（`/d/flutter/bin/dart`） |
| bundle | `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/`（44 文件，`libmpv-2.dll` 在位）；`MPV_KIT_LIBMPV_PATH` + PATH 前置（WINDOWS.md 惯例） |
| CI 基线 | native-verify run 48589215323 全绿（attempt 1）为当前基线 |
| 代理 | `HTTPS_PROXY=http://127.0.0.1:7897`（gh keyring 登录）；`jq` 缺失用 node；二进制日志用 `command grep -a` |

## 6. 关闭次序保持与故障注入（LIFE-03 / LIFE-04）

### 6.1 次序保持 vs 重证

- **变体不动次序（V2 helper、无界等待形态）→「保持」分支：** 六步序言逐字不变，仅第 5 步换载体；`api_freeze_test.dart` 零改动 + 现有 `mpv_test.dart`/`failure_injection_test.dart`/`stream_bridge_test.dart` 全绿即为证明；golden 门禁复验。
- **变体重排次序（V1 握手把 quit 提前、或 V3 提前 close callable）→「重证」分支：** 每一步重排配一条故障注入测试证明「该步提前后安全」（依据 §2.4 的论证逐条对应）；`api_freeze_test.dart` 对既有成员零变化，新增成员进 `_seams`/baseline（**VERIFIED** `api_freeze_test.dart:28-37` `_seams` 常量 + :51 `Mpv.dispose` 在 baseline——新增公共方法必须显式登记，反射测试会拒绝未登记成员）。
- **golden 门禁（本机）：** `bash build/phase24/goldens/run_all.sh`（12 个 renderer 测试，`ALL rc=0` 才绿，**VERIFIED** 脚本内容）+ `sha256sum -c` 对 `golden-freeze-29.sha256`（**VERIFIED** 文件在 `29-bugcln/evidence/`）。

### 6.2 四类故障场景与现有防线

| 场景 | 现有防线（VERIFIED） | 注入设计 |
|---|---|---|
| 迟到 wakeup | 序言 null 回调后 mpv 不再调（`client.c:380-384`）；已入队事件被 `_onWakeup` 的 `_disposed` 短路（`mpv.dart:745`） | dispose 序言后经另一线程直接调 `mpv_wakeup`（bindings 层），断言不崩、`_drain` 不进 handle |
| 卡住的 demuxer | core 线程退出链自带 2 s 强制 abort（`client.c:553,570-573`）+ demuxer 终止 0.1 s 预算（`options.c:1058`）；注入下实测这三段的真实墙钟 | Dart 流源 read 永不 answer + `loadfile` 后 dispose：断言 bridge shutdown 放行（patch 0006）、P-同步全拆数值记录、helper 变体下平台线程不受影响 |
| Dart 流协议源 | `shutdown()` 在 `terminate_destroy` 前放行全部等待者（`mpv.dart:280-282` + patch 0006:46-49）；`_handleRead` 的 `_shutdown` 检查保证不写已释放 buffer（`stream_bridge.dart:388`） | 同上场景 + `_handleRead` 在途时 shutdown：断言 buffer 不再被写（`stream_bridge_test.dart` 已有基建，571 行 failure_injection 补 dispose 期变体） |
| 延迟的 dispose hook | `Player._dispose()` await 全部 hook 才进 `mpv.dispose()`（`player.dart:1409-1421`）；hook 抛错不阻断（`failure_injection_test.dart:329` 已有「throwing dispose hook does not skip later hooks or the core」） | 慢 hook（真实定时完成）+ 异步拆除：断言「第 5 步起点晚于全部 hook」保持（Phase 33 联合验收点）；hook 内调 `player.mpv.dispose()` 的重入路径不变 |

## 7. API 冻结与新增入口（LIFE-05）

- **既有签名零变化：** `void dispose()`（`mpv.dart:257`）与 `Future<void> Player.dispose()`（`player.dart:1386`）不动；`api_freeze_test.dart` 的 baseline（`dispose` 在 `Mpv` 基线 :51、`Player` 基线 :104）不改成员集。
- **新增入口三件套：** barrel 导出（`packages/mpv_kit/lib/mpv_kit.dart:15` 已导出 `src/core/mpv.dart`，新公共方法自动可见，但需在 README/API 文档点出）、`///` dartdoc（写明与同步 `dispose()` 的关系、core 何时消失、helper 卡死时的弃置语义）、`packages/mpv_kit/CHANGELOG.md` 条目（现顶部为 0.1.10 段，追加）。
- **`_seams` 登记：** 若实现需要新的 `@visibleForTesting` 观测口（如注入点、计时钩子），必须加进 `api_freeze_test.dart:28-37` 的 `_seams`（只增允许）。
- **有界等待时的显式入口：** 命名随 D-命名裁定；dartdoc 必须写明「返回 ≠ core 已消失」与等待口径。

<validation_architecture>
## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `package:test` 1.32.0（`dart test`，VM，真实 libmpv） |
| Config file | `packages/mpv_kit/dart_test.yaml`（tag：`lifecycle` 默认 skip——RSS soak 单跑；`failure-injection` 正常跑） |
| Quick run command | `cd packages/mpv_kit && dart test test/dispose_probe_test.dart`（新探针，预计 < 60 s） |
| Full suite command | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test` + `dart test test/lifecycle_test.dart -t lifecycle --run-skipped` |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? |
|--------|----------|-----------|-------------------|---|---|---|
| LIFE-01 | 七段探针（P-quit/P-SHUTDOWN/P-残余/P-同步全拆/P-async/I-spawn/I-helper）三平台数值落盘 | 真实 libmpv 探针 | `dart test test/dispose_probe_test.dart` | 每场景一行 `C5-PROBE {…}` JSON；`evidence/` 有本机 log + CI 摘录 | 本机 + 六腿 CI | ❌ Wave 0 |
| LIFE-01→02 | 平台线程最长连续阻塞 ≤ 目标值（目标值 = LIFE-01 后写入计划） | 真实 libmpv 测试（变体实现后） | `dart test test/mpv_test.dart -N "<async dispose>"` + 探针 | 实现内 Stopwatch 输出的阻塞数值 ≤ 目标；「dispose 变 Future」不算证据 | 本机 + 六腿 CI | ❌ Wave 0 |
| LIFE-03 | 关闭次序保持或逐步重证 | 真实 libmpv 测试 + golden 门禁 | 现有 `mpv_test.dart`/`stream_bridge_test.dart`/`failure_injection_test.dart` 全绿；`bash build/phase24/goldens/run_all.sh` + `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` | 全部 rc=0 / sha256 OK；重排时每步一条新故障测试 | 本机（golden 是本地门禁）+ CI 测试腿 | ✅（重排分支 ❌ Wave 0） |
| LIFE-04 | 迟到 wakeup / 卡住 demuxer / Dart 流源 / 延迟 hook 四场景不崩溃、不卡死、有界返回 | 故障注入测试 | `dart test test/failure_injection_test.dart` + 新 dispose 期注入 group | 四条新用例断言：不崩（无 unhandled error）、有界（无超时的 await 完成）、报告路径触发 | 本机 + 六腿 CI | ❌ Wave 0（补 dispose 期变体） |
| LIFE-05 | 同步契约不变 + 新增异步入口三件套 | 反射冻结测试 + 静态检查 | `dart test test/api_freeze_test.dart`；`grep -c "disposeAsync" packages/mpv_kit/CHANGELOG.md`；dartdoc 由 analyzer `--fatal-infos` 的 doc 规则兜底 | api_freeze 绿（既有成员零变化、新成员已登记）；CHANGELOG ≥ 1 处；barrel 导出可见 | 本地 | ✅（api_freeze 现成）+ ❌（新入口 Wave 0） |
| LIFE-06 | 「30 s」定性修正落地 CONCERNS/todo/SUMMARY | 文档检查 | `grep -c "mpv_wait_async_requests" .planning/codebase/CONCERNS.md`（修正后 ≥ 1） | CONCERNS #5、todo `2026-12-03-…md`、SUMMARY X7 的表述与 §2.3 一致 | 案头 | ❌ Wave 0 |

### Sampling Rate
- **Per task commit:** `dart test test/dispose_probe_test.dart`（或改动文件的直接测试）
- **Per wave merge:** `dart analyze --fatal-insos && dart test` + lifecycle soak（单跑）
- **Phase gate:** 全套件绿 + golden 本机门禁绿 + native-verify 一次全绿（attempt 1，不重跑）后再进 `/gsd:verify-work`

### Nyquist 采样要点
- LIFE-01/LIFE-02 的最小信号是**每段一个毫秒/微秒数**（Stopwatch.elapsedMicroseconds），JSON 行落盘可 diff。
- LIFE-03 的最小信号是次序敏感用例的布尔结果 + golden sha256 的 OK/FAIL。
- LIFE-04 的最小信号是四条注入用例的完成（有界）与无 unhandled error。
- 数值只记录不断言（除 LIFE-02 的目标值断言）；防止时序噪声变 flaky。

### Wave 0 Gaps
- [ ] `test/dispose_probe_test.dart` — LIFE-01 七段探针 + `C5-PROBE` 证据行
- [ ] `failure_injection_test.dart` 补 dispose 期注入 group — LIFE-03 重证 / LIFE-04
- [ ] `evidence/probe-…/`、`evidence/ci/` — 本机与三平台落盘目录（本地不提交）
- [ ] `api_freeze_test.dart` `_seams` 增补（若实现带新观测口）— LIFE-05
- [ ] CONCERNS/todo/SUMMARY 修正 — LIFE-06
- [ ] 测试框架无需安装（现有 `dart test` 覆盖）
</validation_architecture>

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| 「把 C 调用移出当前线程」的机制 | 自建 `Thread` 绑定、native 插件加线程（保护面禁止）、常驻 worker isolate | `Isolate.run`（SDK 内建，sdk#35766 官方推荐） | 常驻 isolate 引入生命周期管理 + 热重启未知数；`Isolate.run` 一次性语义天然匹配「一次性 helper」约束 |
| 等待 core 死亡的信号 | 自己拼轮询/延时 | `MPV_EVENT_SHUTDOWN`（事件流，现有 `events` 广播）+ `Isolate.run` 完成即销毁的事实 | SHUTDOWN 是 libmpv 的官方握手事件（`client.h:529-532`）；自拼轮询违反禁 sleep 约束 |
| 兜底防止「没人 dispose」 | `NativeFinalizer` | 无兜底：`Player`/`Mpv` 生命周期由 app 显式负责（现有架构），泄漏由 lifecycle soak 监控 | sdk#64897 开放崩溃 + 台账 CLAIMED 析构竞争 + 用户裁定，三重理由 |
| helper 卡死的处置 | `Isolate.kill`、超时杀进程 | 弃置 + 上报（一次性 isolate，持两个值，C 调用返回后自灭） | `Isolate.kill` 不能中断阻塞在 native 代码的 isolate（sdk#46680 维护者定论） |
| 测量平台线程阻塞 | 采样 profiler、外部观测 | dispose 栈内 `Stopwatch` 分段 + `C5-PROBE` 行 | 精确到段、零侵入、CI 可见；外部 profiler 在 CI 上不可得 |

**Key insight:** 本阶段全部机制问题都已有「官方组件」可组合——libmpv 给了握手契约与线程安全承诺，Dart 给了 `Isolate.run` 与 `NativeCallable` 语义；要设计的只剩「数据裁定的组合方式」与「契约文档」，没有需要手搓的原语。

## Common Pitfalls

| # | 陷阱 | 会出什么问题 | 怎么避免 / 早期信号 |
|---|---|---|---|
| 1 | 把「dispose 变成了 Future」当验收证据 | Future 完成时间包含 helper 墙钟/SHUTDOWN 延迟——平台线程可能早已空闲，也可能（同步路径）仍在阻塞 | 验收数只有「平台线程最长连续阻塞」；探针双口径输出（§5.1） |
| 2 | 用 `Isolate.kill` 处理卡死的 helper | 杀不掉（native 阻塞不可中断，sdk#46680），且 `Isolate.kill(immediate)` 与 finalizer 竞态可崩进程（sdk#64897） | 弃置 + 上报契约写进实现与 dartdoc |
| 3 | helper 闭包捕获 `this` 或 `MpvLibrary` | send 失败（`DynamicLibrary` 等不可发送，api.dart.dev SendPort.send 异常清单）→ 运行期 `IsolateSpawnException` 族错误 | 闭包只带 `int addr` + `String? path`；探针第一条先验证最小闭包能发 |
| 4 | helper 里裸 `MpvLibrary.open()`（不带 `path:`） | helper 的 static 缓存为空 → 走 env/默认名解析，父 isolate 用显式路径时会加载**不同的 libmpv**（错误 127/126 类失败或静默错库） | 显式传 `MpvLibrary.resolvedPath`；空则文档化「父走默认解析」（§2.6） |
| 5 | 尾声提前（close callable）却没有重证 | close 后 native 再调 = UB（ffi.dart:509-512）；提前 close 必须以「序言后零回调」论证 + 故障测试重证 | 默认保守次序（helper 完成后再 close）；重排走 LIFE-03 重证分支 |
| 6 | 在拆除路径重新注册 wakeup 回调 | `mpv_set_wakeup_callback` 注册非空回调会在调用线程上**立即同步调用一次**（`client.c:382-384`）——在意料之外的线程上触发排空 | 拆除只置空、永不重注册（PITFALLS C5-1 原文） |
| 7 | 把 `quit` 当「非阻塞信号」 | `quit` 是同步命令（`client.c:440` `mpv_command`），core 忙时走 dispatch 排队，可被长命令拖延（#9385 机制） | 探针 P-quit 在忙/闲两种 core 状态下实测；文档如实写 quit 的分发性质 |
| 8 | 握手后忘记仍有残余 `mp_destroy` | SHUTDOWN 到达 ≠ `mp_destroy` 的数据依赖清理消失（#12294/#12566）——握手单用的变体在极端场景仍分钟级阻塞平台线程 | 残余段实测（P-残余）；数据决定握手是否必须与 helper/有界等待组合 |
| 9 | 测试里对 lifecycle tag 的 RSS 前提踩线 | `lifecycle_test.dart` 靠「本套件独占进程」前提测 RSS（dart_test.yaml 注释）；新探针混进默认套件会破坏它 | 新探针独立文件、不加 `lifecycle` tag、不加任何定时等待 |
| 10 | 把子客户端销毁移到第 5 步之后或并行化 | core 需要零客户端才能终止（`client.c:561-563`）；只有创建 isolate 能销毁子客户端（`mpv.dart:146-152` 注释）——并行化 = 永久挂起 | 六步序言原样保留；hook 屏障（`player.dart:1409-1421`）不动 |

**Anti-Patterns：** sleep/retry 掩盖时序（里程碑禁止）；常驻 helper isolate（roadmap 禁止）；`NativeFinalizer` 兜底（三重理由，§3.5）；为测 dispose 在 `Mpv` 上加非观测类公共成员（api_freeze 拒绝）；动 `RenderBackend`/render-context 拆除先后（保护面）。

## Decisions Needed（供 planner；D-变体由数据裁定，其余建议 `checkpoint:decision`）

| # | 决策 | 裁定者 | 理由与数据入口 |
|---|---|---|---|
| D1 | 变体组合（V1 / V2 / V1+V2 / V2+V3） | **数据裁定（LIFE-01 后）**，非用户主观 | §4.4 矩阵 + §5.1 探针数值；V2 是唯一对「core 卡死」有硬上界的承载，V1 加速正常路径；组合形态由数据定 |
| D2 | 有界等待：采用与否、T 取值 | **用户（阶段级待裁定）** | 代价 = `Player.dispose()` 完成时 core 可能未死；需要 `coreDisposed` 类显式 API + 文档；LIFE-05 第三句 |
| D3 | 异步入口命名（ARCHITECTURE 暂名 `disposeAsync()`） | 阶段内定稿（planner） | 只增不破；barrel + `///` + CHANGELOG 三件套 |
| D4 | 观测口与 `_seams` 增补范围 | planner | 最小集合：计时/注入所需的 `@visibleForTesting` 成员；`api_freeze_test.dart:28-37` 登记 |
| D5 | 探针文件与证据落盘格式 | planner | 独立文件不加 `lifecycle` tag；`C5-PROBE` JSON 行；evidence 本地不提交 |

## Open Questions (RESOLVED / 待实测)

| # | 问题 | 状态 | 说明 |
|---|---|---|---|
| 1 | 跨 isolate 传裸句柄地址是否安全 | **RESOLVED（VERIFIED）** | `client.h:136` 全面线程安全 + `:523-524` 唯一禁令由序言满足；libmpv-rs `Send/Sync` 先例；§3.1 |
| 2 | 拥有 isolate 退出时 helper 会怎样 | **RESOLVED（机制）/ CLAIMED（边角）** | isolate 相互独立（`isolate.dart` 类文档无级联死亡语义）；「无人等待的 helper 的最终回收」边角用探针确认（§5.1 I-helper 组） |
| 3 | helper 卡死怎么办 | **RESOLVED（VERIFIED）** | 不可 kill（sdk#46680）；弃置 + 上报；§3.4 |
| 4 | `NativeCallable` 在 isolate 关闭后被调用的行为 | **RESOLVED（VERIFIED）** | listener 保活 isolate 至 close（ffi.dart:519-523）；close 后调用 = UB（:509-512）；本设计序言后 native 零回调路径，不触及该 UB |
| 5 | 「最坏 30 s」定性 | **RESOLVED（VERIFIED）** | §2.3 逐条对账，feeds LIFE-06 |
| 6 | 三平台各段真实耗时、SHUTDOWN 延迟、spawn 开销 | **UNVERIFIED（= LIFE-01 的工作）** | §5 探针；macOS/Linux 数值来自 hosted CI 腿 |
| 7 | 卡住 demuxer / 忙 core 时各段的真实上界 | **UNVERIFIED** | §5 场景注入组；数值决定 D1 |
| 8 | `quit` 在忙 core 上的分发延迟是否可行 | **UNVERIFIED** | P-quit 双状态测量；若极慢，握手变体仅作为 helper 的前置优化而非独立承载 |

## Assumptions Log

| # | Claim | 标注 | Section | Risk if Wrong |
|---|---|---|---|---|
| A1 | `Isolate.run` 的 spawn 开销在三平台都是 ms 级、dispose 探针可忽略 | UNVERIFIED（Dart 官方无数值承诺） | §4.2/§5.1 | 若 macOS 腿 spawn 过慢，V2 的「平台线程阻塞」数值虽不受影响，但 dispose 墙钟变长，需在数据里单列 |
| A2 | 无人等待的 helper 会在 C 调用返回后自然退出并被回收 | CLAIMED（isolate 独立性推论，无文档明言） | §3.2 | 若有泄漏式残留，弃置语义需改为「上报 + 等待」；探针 I-helper 确认 |
| A3 | 探针场景（合成 WAV、无网络流）下的段耗时数值显著小于极端值 | UNVERIFIED | §5 | 不影响机制结论；只影响 D1 的数据判读（若本机数值全零也要跑 CI 腿确认） |
| A4 | `mpv_command("quit")` 与 `commandString('quit')` 对 core 的作用等价（探针用后者先行测量 P-quit） | UNVERIFIED（源码上同为同步命令路径，未运行验证） | §5.1 | 数值口径偏差；用真实 `terminate_destroy` 内部路径的 P-同步全拆对照兜底 |
| A5 | Dart 3.14.2 的 `NativeCallable`/`Isolate.run` 语义与下限 Flutter 3.38.0/Dart ^3.10.0 一致 | UNVERIFIED（本机 3.14.2 取证；`NativeCallable.isolateGroupBound` 为新构造器，本设计不使用） | §3.3 | 若下限 SDK 行为有差异，实现需条件分支；里程碑下限核对用 CI 矩阵 |
| A6 | 握手变体下 SHUTDOWN 事件能穿过现有事件泵（`_drain` 在 dispose 序言后停摆，握手探针需在 `_disposed` 前或用专门 client 收事件） | UNVERIFIED（设计推演，待探针） | §4.1 | 探针需用独立子客户端（`createClient`）收 SHUTDOWN，避免与拥有 isolate 的停摆泵竞争；不成立则握手编排要重新设计 |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Dart SDK | `dart test` / `Isolate.run` / analyze | ✓ | 3.14.2 stable（`/d/flutter/bin/dart`） | — |
| 真实 libmpv（Windows x64） | 全部探针与测试 | ✓ | 钉住 bundle v0.1.9（44 文件，`libmpv-2.dll` 在位） | — |
| 真实 libmpv（macOS/Linux） | 三平台数值 | ✗（本机） | — | hosted `native-verify.yml` 六腿（现有 workflow，零改动） |
| GitHub API（代理 127.0.0.1:7897） | 本 sweep | ✓ | gh keyring 登录；token 不打印不上命令行 | 不可达时社区结论保持 CLAIMED（本轮已完成，无需复跑） |
| golden 本机门禁 | LIFE-03 | ✓ | `build/phase24/goldens/run_all.sh`（12 测试）+ `golden-freeze-29.sha256` | — |

**Missing dependencies with no fallback:** 无（零新增依赖）。
**Missing dependencies with fallback:** macOS/Linux 数值全部来自 hosted CI（31 已验证该路径，attempt-1 纪律沿用）。

## Security Domain

`security_enforcement` 为 true（config.json），ASVS Level 1。本阶段不引入网络面、不涉及认证/会话/加密；V2/V3/V4/V6 不适用。V5（输入验证）相关：探针使用的属性/命令均为字面量、测试数据为本地生成；新增公共 API 不接受外部输入。需要守住的既有约束：token 只从 env 读取、不写入文件不上命令行（本轮已如此）；第三方内容（issue 全文、binding 源码抓取）只存 evidence 本地目录、不复制入库、evidence 不提交；evidence 目录 `evidence/sweep-2026-12-11/` 中抓取的外部文件在读取后仅作证据留存，不参与构建。

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `Isolate.spawn` 手工管道做后台 FFI | `Isolate.run`（Dart 2.19+）为官方推荐 async C 执行方式 | sdk#35766 更新 2023-12-18 | helper 变体的标准载体 |
| `Isolate.kill` 作为超时兜底 | 不可中断 native 阻塞（SDK 定论） | sdk#46680 关闭 2021-07-22 | 弃置 + 上报是唯一处置 |
| media_kit 式「延迟 5 s 再销毁」 | 无完成跟踪的延迟销毁被视为反模式（本阶段显式避免） | — | 验收指标（阻塞数值）直接否决该形态 |
| mpv 上游退出清理 | #12566 fast-quit 提案（2023 起）仍 open | — | v0.42.0 上 `mp_destroy` 段保持数据依赖，变体设计必须覆盖它 |

**Deprecated/outdated：** `mpv.js`（PPAPI，死）；`mpv_destroy()` 文档语义（cplugin 句柄禁调，2025-05 文档更新 6c6e813）——本仓库不使用 cplugin 路径，无影响。

## Estimated Costs（计划参考，非承诺）

| 项 | 估量 | 依据 |
|---|---|---|
| LIFE-01 探针编写 + 本机采集 | 1 个 plan（≈0.5–1 天）：探针文件 ~300 行 + 本机多轮采集 log | 31 的探针先例（Q1/W/X 系列）规模相当 |
| 三平台 CI 采集与摘录 | 一次 native-verify 派发 + 日志摘录（无 workflow 改动） | 六腿自然携带，31 §5.1 做法复用 |
| 变体实现（V2 最小面积） | 序言/尾声不动，新增 helper 函数 + `disposeAsync` 编排 + dartdoc/CHANGELOG/barrel：1–2 个 plan | 改动面 ≈ `mpv.dart` 单文件 + `player.dart` 一处调用 |
| V1 握手（若数据选中） | 状态机编排 + 每步重证故障测试：+1 plan | 次序被改写，LIFE-03 走重证分支 |
| LIFE-04 注入组 + golden 复验 | 1 个 plan：四条注入用例 + `run_all.sh` + sha256 复验 | 现有 failure_injection/stream_bridge 基建直接扩展 |
| LIFE-06 文档修正 | 随实现 plan 一并：CONCERNS #5 / todo / SUMMARY X7 三处表述 | 修正内容已在本文件 §2.3 定稿 |

## Research sources

### Primary（HIGH，本会话直接读取/运行）
- vendored mpv v0.42.0：`player/client.c:377-403,429-636`（teardown 全链）、`player/main.c:178-220`（`mp_destroy`）、`player/loadfile.c:125-200,1325-1343`（demuxer 终止与 `cancel_open`）、`options/options.c:675,1058`（`demuxer-termination-timeout` 默认 0.1）、`include/mpv/client.h:136,500-536,1240-1256,1680-1773`（线程契约/握手文档/SHUTDOWN/wait_event/wakeup）
- 仓库代码：`packages/mpv_kit/lib/src/core/mpv.dart`（全文）、`packages/mpv_kit/lib/src/core/stream_bridge.dart`（全文）、`packages/mpv_kit/lib/src/ffi/library.dart`（全文）、`packages/mpv_kit/lib/src/player/player.dart:1366-1440`、`native/patches/0006-libmpv-asynchronous-stream-bridge.patch`（:46-49,81,214-257,388,408）
- Dart SDK 3.14.2 本地源码：`D:/flutter/bin/cache/dart-sdk/lib/ffi/ffi.dart:372-530`（NativeCallable）、`D:/flutter/bin/cache/dart-sdk/lib/isolate/isolate.dart:155-228,831-834`（Isolate.run/exit）；api.dart.dev `NativeCallable`（class/listener/send 文档）
- 测试与门禁基建：`packages/mpv_kit/dart_test.yaml`、`test/api_freeze_test.dart:24-115`、`test/lifecycle_test.dart`、`test/failure_injection_test.dart`（用例清单）、`build/phase24/goldens/run_all.sh`、`.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`
- 规划输入：`.planning/ROADMAP.md` Phase 32（`gsd_run query roadmap.get-phase 32 --pick section`）、`.planning/REQUIREMENTS.md:102-114,168-169`、`.planning/todos/pending/2026-12-03-dispose-async-teardown-redesign.md`、`.planning/milestones/v0.1.9-phases/29-bugcln/29-TRIAGE.md:31`、`.planning/codebase/CONCERNS.md:15,89-107,123`、`.planning/research/SUMMARY.md`（X1/X7/X8）、`.planning/research/ARCHITECTURE.md`（Pattern 2 与 30 s 更正）、`.planning/research/PITFALLS.md`（C5-1/C5-2/C5-3）

### Secondary（MEDIUM，社区原文已打开，陈述按 CLAIMED 对待）
- `evidence/sweep-2026-12-11/`：mpv 上游 q1-q16 命中清单 + issue-4891/12294/12563/12566/16409/14472/9385 全文与评论；dart-lang/sdk q21-q25 命中清单 + sdk-issue-35766/46680/61272/61316/64897/61887 全文与评论（#46680 的 rmacnak-google 答复为 kill 语义的权威出处）
- binding 源码抓取：`media-kit-real.dart`（media_kit real.dart）、`python-mpv.py`（jaseg/python-mpv mpv.py）、`libmpv-rs-mpv.rs.txt`（ParadoxSpiral/libmpv-rs）、`fvp-global.dart`/`fvp-controller.dart`（wang-bin/fvp，dispose 零出现）

### Tertiary（LOW）
- 无。未打开的命中只有搜索摘要，未用于任何结论。

## Metadata

**Confidence breakdown:** 拆除链分解与 30 s 修正 HIGH（逐行源码 + patch 契约）；跨 isolate 能力 HIGH（client.h 契约 + 本地 SDK 源码双源）；变体机制与安全包络 HIGH（机制）/ UNVERIFIED（数值——正是 LIFE-01）；社区对照 MEDIUM（全文已读、陈述 CLAIMED、与源码逐条对账一致）。

**Research date:** 2026-12-11　**Valid until:** 2027-01-10（稳定基座；若上游 #12566 合并或 Dart SDK 变更 NativeCallable 语义需重评 §3/§4）
