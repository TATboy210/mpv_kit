# Phase 31: FLKE playlist 测试竞态根因加固 - Research

**Researched:** 2026-12-04
**Domain:** libmpv client API 的 core dispatch 调度语义（lock request 与 async command 的服务次序）× Dart FFI 测试竞态
**Confidence:** HIGH — 根因有源码级证据，并在本机真实 libmpv（mpv v0.42.0）上动态复现；社区对照已完成（33 条查询，打开 18 条原文）。macOS / Linux 上的数值尚未实测。

**证据标注（每条结论带其一）：** **VERIFIED** = 本次直接读到源码或运行得到（附 `path:line` 或探针编号）；**CLAIMED** = 第三方 / 社区陈述（附 URL）；**UNVERIFIED** = 未确认，阶段内必须实测。

<user_constraints>
## User Constraints

本阶段没有 CONTEXT.md（用户跳过 discuss-phase），所以没有阶段级锁定决策；本报告给出的取舍都只是建议，planner 须用 `checkpoint:decision` 呈报（见 §Decisions Needed）。以下里程碑约束对每个阶段成立，视为锁定（**VERIFIED** REQUIREMENTS.md:7-14 原文）：

- 保护面（统一 `RenderBackend` 生命周期 + 平台原生图形后端 + golden 测试）：延续外科修复许可——架构与状态机不变，缺陷级外科改动每项配故障测试 + golden 重新验证。
- 公共 API 只增不破；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结。
- 零新增第三方依赖；任何外部代码先查社区反馈，过许可核对 + 安全审查后再入库。
- 依赖测试：新用到的每条 libmpv 命令 / 属性都在真实 v0.42.0 bundle 上、三平台 CI 中实测，mock 不能替代。
- 禁止 sleep / retry / 重跑直到绿。
- 发布：门禁全绿即自动执行；任何失败立即停下汇报，绝不推红（pub.dev 发布不可撤回）。
- PATCH-DRIFT 字节级门禁与 sha256+MANIFEST bundle 流程不变。

**OUT OF SCOPE（本阶段不做）：** 保护面（统一 `RenderBackend` 生命周期、平台原生后端、golden 测试）零触碰；`Mpv.dispose()` 异步拆除与 method channel lease 属于 Phase 32 / 33；不新增 mpv 补丁（PATCH-DRIFT 门禁不变）；不往 libmpv 加测试钩子。

### Project Constraints (from CLAUDE.md)
CLAUDE.md 只有 code-review-graph MCP 工具的使用指引。本会话没有这组 MCP 工具，按该文件「图与源码不一致时以源码为准」的规则直接读源码；没有其它编码约定、测试规则或安全要求。
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description（REQUIREMENTS.md:94-98 原文） | Research Support |
|----|-------------|------------------|
| FLKE-01 | 「coalesced property events」用例（`packages/mpv_kit/test/playlist_test.dart`）在读播放列表前建立显式顺序屏障，断言对两种调度次序都成立；删除「dispatch queue is FIFO」注释并引用 mpv 真实调度次序（`misc/dispatch.c` 先服务锁请求再取命令队列） | §2 源码次序、§3.3 屏障与断言设计（T1-sync、T1-barrier，本机 200/200）、§3.4 |
| FLKE-02 | 用调度探针（不用 sleep / retry）在真实 libmpv 上可重复构造出「同步读先于突发写入被服务」的交错，并在最慢的 macOS CI 腿上留证 | §3.1–§3.2 occupier 探针（本机 20/20、200/200、300/300）、§5.1 留证方式 |
| FLKE-03 | mpv 上游关于属性事件合并与命令回复顺序的 issue 定向检索完成并记录日期；结论与源码证据一致或解释差异 | §1（33 条查询、18 条原文、逐条对照） |
| FLKE-04 | 产品加固（是否做由阶段裁定）：`Player.removeById` 的快照读与写入同序，应用自身未 await 的写入不会导致删错条目 | §2.4 产品影响实测（5%–17% 删错）、§4 选项对比与推荐 H2、H2 模拟 400/400 |
| FLKE-05 | 该用例本机重复 ≥ 100 次零失败，六目标 CI 一次全绿、无需重跑 | §5.2–§5.3；现有用例本机失败率实测约 5%，修复前不可能满足 |
</phase_requirements>

## Summary

竞态根因已确认并细化。`mpv_get_property` 走 `mp_dispatch_lock`，而 core 线程在 `mp_dispatch_queue_process` 的每一轮循环里都是「先看 `lock_requests`、再取 `queue->head`」，并且当它正停在循环内的睡眠点时 `locked == false`，请求方**无需 core 线程做任何事**就能直接拿到锁（**VERIFIED** `native/mpv/misc/dispatch.c:283-286, 313, 389-395`）。所以紧跟在未 await 的 `commandAsync` 之后发出的同步读，读到的是「前若干条已执行」的任意前缀状态，而不是全部写入之后的状态；`client.h` 也只承诺「异步调用可与同步 / 异步调用任意重排，要保证次序就必须等其完成」（**VERIFIED** `native/mpv/include/mpv/client.h:127-129`）。原假设「读到 `[A]` 而不是 `[B, D, A, C]`，于是删掉 B / D」成立，并且要细化成四种前缀：读到 `[A]` 会删 B，读到 `[B, A]` 会删 D，读到 `[B, A, C]` 或 `[B, D, A, C]` 才正确（**VERIFIED** §2.3）。

动态复现完成。在本机 Windows x64 + 钉住的 v0.1.9 bundle（`mpv v0.42.0`）上，按原用例的精确前提交替 500 次，`removeById` 删错条目 27 次（5.4%），同步读越过突发写入的比率 46%（**VERIFIED** 探针 A0 / C0 / C0b，§2.4）。这纠正了「本机快、只见得到一种次序」的印象：现有用例在本机就有约 5% 的失败率，FLKE-05 的「连续 100 次零失败」在修复前不可能满足。确定性复现的关键是 **occupier**：先不入队等待地排入 200 条较慢的 async 属性读，让 core 线程停留在 dispatch item 内，再排突发写入，然后同步读——读到突发前快照 20/20，连现有 `removeById` 的多步同步读也被确定性地带偏（删错 20/20）（**VERIFIED** 探针 Q1 / Q3 / W）。另一条同样有源码依据的结论：`await Future.wait(burst)` 这种回复屏障只保证 core 状态（600/600 正确），**不保证**按属性事件更新的 Dart 缓存已经追平（600 次里 43 次仍落后，比率随机器状态变化），所以屏障后的断言必须读实时列表（**VERIFIED** 探针 X / Y，规则 4）。

**Primary recommendation:** 原用例改成「同步命令突发 + 断言 Dart 缓存落后」的确定性前提（T1-sync），另保留 `await Future.wait(burst)` 屏障版作回归（T1-barrier，屏障后只读实时列表、不读缓存）；新增 occupier 探针组（硬断言 + `FLKE-PROBE` 证据行）；落地 FLKE-04 的 H2（有序 async 快照读 + 同步复核后入队），纯 Dart 私有改动、公共面零变化。

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| dispatch 次序（lock request vs 命令队列） | libmpv core（C，`misc/dispatch.c`） | — | 次序由 mpv 决定，Dart 侧只能选择「同序路径」（async）或「插队路径」（sync） |
| 属性变更通知的合并 | libmpv core（`player/client.c` `send_client_property_changes`） | — | 每个 playloop 迭代重读一次值并比较，多次变更合成一个事件 |
| `removeById` 的 id→index→删除 | Dart 高层 `Player`（`player.dart`） | libmpv（`playlist-remove <index>`，无按 id 删除） | 消除「调用方自己的未 await 写入」只能靠 Dart 侧改读路径；mpv 0.42.0 没有原子方案 |
| 测试前提的确定性 | Dart 测试（`packages/mpv_kit/test`） | — | occupier、屏障、断言都在测试代码里，不改产品公共面 |
| CI 留证 | hosted CI job log（`native-verify.yml` macOS job） | 阶段 evidence 目录 | 探针 `print` 行在默认 reporter 下可见，零 workflow 改动 |

<standard_stack>
## Standard Stack

零新增依赖（里程碑硬约束）。本阶段只用仓库已有的东西：

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| `package:test` | 1.32.0（`pubspec.lock` 解析值） | `dart test` 真实 libmpv 测试 | 仓库全部 Dart 测试的既有框架 |
| `package:ffi` | 2.2.0 | `Mpv` 的 FFI 绑定（`mpv.dart`、`bindings.dart`） | 既有；探针不直接碰 FFI |
| libmpv `mpv_command_node_async` / `mpv_get_property` / `mpv_get_property_async` / `playlist-remove` / `loadfile` | v0.42.0（client API 2.6） | 探针与 H2 用到的全部 libmpv 面 | 均为既有调用；`demuxer-lavf-list` 是测试新用到的属性，由六条腿的探针完成三平台实测 |

**备选 occupier**（`getPropertyAsync('options')`；裸 `Mpv` 上的 `playlist-shuffle` + 大列表）的取舍见 §3.2。

**Installation:** 无。
</standard_stack>

**Version verification（VERIFIED）：** 上述版本取自 `.dart_tool/package_config.json`（`test-1.32.0`、`ffi-2.2.0`）与本机 `dart --version`（3.14.0）；本阶段不安装任何包，所以 **Package Legitimacy Audit 不适用**（没有新增 npm / PyPI / crates 依赖）。

## 1. 社区 sweep（FLKE-03，2026-12-04）

**执行方式（VERIFIED）：** GitHub REST `search/issues`，经本地代理 `http://127.0.0.1:7897`，`gh` 2.94.0 + 环境变量 token（未打印、未写入任何文件）。33 条查询（第一批 19 条 `per_page=20`、第二批 14 条 `per_page=15`，按 created 倒序），命中清单在 `evidence/sweep-2026-12-04/search-hits.json`；实际打开正文与评论 18 条（mpv 13 条、actions/runner-images 5 条），全文在同目录 `opened-items.json`。另有 4 条全站跨 binding 查询（`"mpv_command_async" "mpv_get_property" race` 等）无相关命中。

**没有找到的（重要的阴性结果）：** 直接描述「同步读被先于排队中的 async 命令服务」的上游 issue 为 0 条（查询 b3、b6、b7、d3 的 `total_count=0`）；专门报告 `mp_dispatch` 公平性 / 饥饿的 issue 也没有（d6 为 0 条，d1 / d2 / d4 的命中都是崩溃栈或 #9385）。这个机制目前只有 `client.h` 契约与源码本身作为依据。

### 1.1 mpv 上游（13 条，均已打开原文；陈述本身为 CLAIMED）

| # | 标题（状态，日期） | 报告与结论 | 与源码证据对照 |
|---|---|---|---|
| [#1253](https://github.com/mpv-player/mpv/issues/1253) | Ambiguity of notification in client API（closed 2014-11-08） | 维护者：事件总是入队，属性通知「once the event queue is empty」才追加，「redundant notifications are skipped」；「Property change events can be returned in any order, while events preserve ordering」 | **一致**：`client.c:1683-1765` 每轮重读值并 `equal_mpv_value` 比较，`playloop.c:56` 在进 dispatch 循环前调用 |
| [#3267](https://github.com/mpv-player/mpv/issues/3267) | playlist-count not updating properly when observed（closed 2016-06-20） | `playlist-remove` / `loadfile append` 不触发 `playlist-count` 通知，当天修复；报告者：「I checked with get_property that playlist-count was correctly updated」 | **一致**：通知依赖命令里的显式 `mp_notify`（`command.c:6576, 6666`）；同步实时读是权威，通知可以落后 |
| [#4089](https://github.com/mpv-player/mpv/issues/4089) | incorrect execution order of … mpv_command and a following mpv_set_property（closed 2017-01-31） | `loadfile` 的 per-file `pause=yes` 在装载时才生效，覆盖了随后的 set_property；「If I use mpv_command_async and mpv_set_property_async the behavior is flaky」 | **解释差异**：机制是 per-file 选项延迟应用，不是 dispatch 重排；共同点是「命令被接受 ≠ 效果已生效」（同 `player.dart:797-799` 的 open 契约） |
| [#7339](https://github.com/mpv-player/mpv/issues/7339) | MPV_EVENT_PROPERTY_CHANGE event does not occur with playlist-move（closed 2020-01-09） | `playlist-move` 不发属性变更事件，当天修复 | **一致**：通知是逐命令显式触发的 |
| [#7122](https://github.com/mpv-player/mpv/issues/7122) | observing frame based properties … is broken（closed 2020-01-15） | 报告者观察到 macOS 与 Linux 上属性通知路径的「execution order differs」，触发一个 bug；维护者重写通知机制后关闭，并称「probably just a coincidence」 | **平台相关的先例**：同一机制在不同平台呈现不同次序；该重写已包含在 v0.42.0 |
| [#6162](https://github.com/mpv-player/mpv/issues/6162) | CPU cycles are massively wasted on playlist-pos change in large playlists（closed 2020-06-19） | 大播放列表下 O(n) 访问导致的性能问题 | **无关**（不是次序问题）；对探针的启示：`Player` 观察着 `playlist`，别在 `Player` 上用大播放列表当 occupier |
| [#9385](https://github.com/mpv-player/mpv/issues/9385) | mpv hangs with certain (unusual) FLAC files（open 2021-11-03） | 调用栈停在 `mpv_get_property → mp_dispatch_lock → pthread_cond_wait`：core 忙时同步调用一直等 | **一致**：`dispatch.c:379-390` 同步调用在 core 持有 `locked` 或不在处理循环时阻塞 |
| [#10082](https://github.com/mpv-player/mpv/issues/10082) | Improves playlist management through IPC（open 2022-04-11） | 「retrieving the playlist content, iterating it until finding the entry with the same id and sending the deletion command with the loop index … If meanwhile the playlist has changed, the result will not be the expected one」；2026-05-20 仍有人问是否有解 | **一致且直接相关**：这正是 `removeById` 的 id→index→index 命令模式，上游确认它有竞态且 v0.42.0 无解 |
| [#15253](https://github.com/mpv-player/mpv/issues/15253) | libmpv is very hard to work with（open 2024-11-03） | 同步调用可阻塞任意时长；`MPV_EVENT_COMMAND_REPLY` 与 `MPV_EVENT_PROPERTY_CHANGE` 的相对次序「appears to actually be random」 | **解释差异**：说的是回复与属性事件的次序（与 `playlist_test.dart:671-673` 的注释一致），不是同步读越过排队命令；方向相同——除「等完成」外没有次序保证 |
| [#15307](https://github.com/mpv-player/mpv/issues/15307) | Race condition in `end-file` event?（closed 2024-11-14） | `end-file` 处理时 `playlist-pos` 尚未变 -1；维护者：「Pretty sure this was always racey」 | **相关但方向相反**：离散事件与实时属性值不原子；本阶段是读「超前」而不是「落后」 |
| PR [#15471](https://github.com/mpv-player/mpv/pull/15471) | w32_common: guard recursive call to mp_dispatch_queue_process（merged 2024-12-09） | VO 自己的 dispatch 队列的递归防护 | **无关**（已排除）：不是 core 队列的次序 |
| PR [#17305](https://github.com/mpv-player/mpv/pull/17305) | mp.input: allow async completions …（merged 2026-02-24） | Lua 控制台补全的异步化 | **无关**（已排除）：搜索词误命中 |
| PR [#18267](https://github.com/mpv-player/mpv/pull/18267) | command: add support for using playlist entry id for several playlist management commands（open 2026-07-15） | 给 `playlist-remove` / `playlist-move` / `loadfile` / `loadlist` / `playlist-play-index` 加按 entry id 寻址，「resolves a race condition when the playlist is changed by another client while one client is finding the index of a specific item. Fixes: #10082」；维护者要求先合 #17458 | **解释差异并指明方向**：上游承认该竞态并准备在命令层解决，但 PR 仍未合并、不在 v0.42.0 里——v0.42.0 上只能在 Dart 侧做有序读 |

**上游历史核对（VERIFIED，GitHub API）：** `misc/dispatch.c` 自 2024-01-01 起只有两次非功能性提交（`90a84e97f3` 2025-01-20、`1c49cfdb97` 2025-03-01）；`player/client.c` 自 2025-10-01 起的三次提交都与次序无关；Release `v0.42.0` 发布于 2026-11-05。所以「先服务锁请求」的行为在 master 上至今未变，不存在等上游修复的选项。

### 1.2 托管 macOS runner 性能波动（5 条，均已打开；只作一般信号）

| # | 标题（状态，日期） | 内容 | 结论 |
|---|---|---|---|
| [#12545](https://github.com/actions/runner-images/issues/12545) | [macOS] macos-15 (x86) runner is excruciatingly slow（open 2025-07-08） | 2025-10-09 评论：「ARM based runners are passing pretty consistently while the Intel one is fairly consistently failing」，而「tests pass on my 2019 MBP」；2025-11-11：「macos-15-intel is too slow to be usable」 | **最贴合的信号**：macos-15-intel 上时序敏感测试会失败，而本地与 ARM runner 通过 |
| [#13358](https://github.com/actions/runner-images/issues/13358) | macos-15-intel slow, always 100% CPU?（closed 2025-12-15） | `PerfPowerServices` 常驻 100% CPU（macOS 15 已知 bug），镜像修复已于 2025-12-15 铺开 | **不是本次 flake 的成因**（早于 2026-12 的两次 flake），但说明该腿的有效算力曾被占 |
| [#14181](https://github.com/actions/runner-images/issues/14181) | macos-15-arm64 … large performance regression in test execution（closed 2026-06-30） | 镜像 `20260527.0100.1` 上进程创建密集的测试慢约 22×，未修复即关闭 | macOS 托管性能可随镜像变化一个数量级；CI 上不能依赖绝对时间余量 |
| [#13302](https://github.com/actions/runner-images/issues/13302) | [macOS] macos-15 (very slow …)（closed 2025-11-14，duplicate） | Xcode 模拟器性能 | 无关（已排除） |
| [#13349](https://github.com/actions/runner-images/issues/13349) | Performance has degraded（closed 2025-12-25） | Ubuntu runner | 无关（已排除） |

**与源码结论的对账：** 没有任何一条社区陈述与 `dispatch.c` / `client.c` 的证据矛盾；#4089、#15253、#15307 描述的是相邻但不同的机制（§1.1 已逐条说明），#18267 / #10082 则直接印证产品侧的风险。

## 2. 根因确认

### 2.1 mpv v0.42.0 的真实调度次序（VERIFIED，逐行读取）

| 位置 | 事实 |
|---|---|
| `player/client.c:1485-1503` | `mpv_get_property` → `run_locked(ctx, getproperty_fn, &req)`（1501） |
| `player/client.c:1073-1078` | `run_locked`：`mp_dispatch_lock(ctx->mpctx->dispatch);` → 执行 → `mp_dispatch_unlock` |
| `player/client.c:1086-1095, 1260-1263, 1519-1536` | `mpv_command_node_async` 与 `mpv_get_property_async` 都走 `run_async` → `mp_dispatch_enqueue(ctx->mpctx->dispatch, fn, fn_data)`（1093），即 dispatch 队列里的异步 item |
| `player/client.c:1163-1170, 1119-1156` | 同步 `mpv_command_node`：`lock_core`（1139）后在**调用线程**上执行命令，`unlock_core`（1150）后才等完成 |
| `misc/dispatch.c:126-160` | `mp_dispatch_append` 追加到 `tail`（142-147），`mp_cond_broadcast`（151）；core 队列没有 `wakeup_fn` / `onlock_fn`（**VERIFIED** grep：`player/main.c:282` 只 `mp_dispatch_create`，两个 setter 只被 `ao_wasapi.c:355`、`f_decoder_wrapper.c:1421`、`stream_curl.c:336`、`vo.c:301` 调用） |
| `misc/dispatch.c:272-323` | `mp_dispatch_queue_process` 的循环：`if (queue->lock_requests) {` → `mp_cond_wait`（283-285）**先于** `} else if (queue->head) {`（286）；执行 item 前 `queue->locked = true`（297），`item->fn(item->fn_data)`（300），结束后 `queue->locked = false`（304）并 broadcast（306）；空闲时停在 `mp_cond_timedwait_until`（312-314），此时 `locked == false` |
| `misc/dispatch.c:364-399` | `mp_dispatch_lock`：`queue->lock_requests += 1`（373）后只等 `while (!queue->in_process \|\| queue->locked)`（389）为假，随即 `queue->locked = true`（395）——**core 线程停在 313 的睡眠点时不需要被唤醒** |
| `player/playloop.c:54-70` | `mp_wait_events`：先 `mp_client_send_property_changes`（56），再 `mp_dispatch_queue_process(mpctx->dispatch, mpctx->sleeptime)`（64） |
| `player/command.c:6542-6578, 6648-6668, 7901-7918, 7939` | `loadfile` 没有 `spawn_thread`，`cmd_loadfile` 在 item 内同步 `playlist_insert_at`（6565）；`playlist-remove` 按 index 取条目（6653-6654）后 `playlist_remove`（6665） |
| `player/command.c:6576, 8363-8371`；`player/client.c:742-747, 1667-1680, 779-795, 1683-1765, 956-958` | 命令末尾的 `mp_notify(MP_EVENT_CHANGE_PLAYLIST)`（`command.c:4971-4973` 把它映射到 `playlist` 等属性）**只把观察中的属性标脏**（`change_ts += 1`）；事件要等下一次 `mp_wait_events` 开头（`playloop.c:56`）重读比较后才生成，并且只在事件环为空时才由 `mpv_wait_event` 返回（956-958「never queued」） |

由此得到的四条规则（**VERIFIED**，由以上各行直接推出）：
1. 同步读看到的永远是「最后一个已执行完的 dispatch item 之后」的状态，排在队列里的 async item 一概不可见；它不会等这些 item。
2. 如果同步读的请求在某个 item 执行期间到达，它在该 item 结束后、下一个 item 开始前被服务。
3. async item 之间严格 FIFO；`mpv_get_property_async` 与 async 命令同队列、同次序。
4. 命令回复在该 item 内入队（`client.c:1194-1211` → `append_event` 736 行唤醒客户端），但它引发的属性变更事件要等 core 回到下一轮 `mp_wait_events` 才生成。所以「回复已到」保证的是 core 状态，**不保证** Dart 侧按属性事件更新的缓存已经追平（动态证据见 §2.4 探针 X）。

### 2.2 `client.h` 承诺与不承诺（VERIFIED，`native/mpv/include/mpv/client.h:127-129` 原文）

> Asynchronous calls may be reordered in arbitrarily with other synchronous and asynchronous calls. If you want a guaranteed order, you need to wait until asynchronous calls report completion before doing the next call.

承诺：async 回复通过 `mpv_wait_event` 返回（108-114）；同步调用要等到 core 就绪，「can take an unbounded time」（102-106）。不承诺：同步调用相对此前排队的 async 调用的先后；属性通知与命令回复的相对次序（§1.1 #1253、#15253）。

### 2.3 失败交错逐步推演

用例（**VERIFIED** `playlist_test.dart:579-611`）：`[A]` 已被投影观察到后，591-595 行发出三条**未 await** 的 `commandAsync`（`insertAt(0,B)`、`add(C)`、`insertAt(1,D)`，见 `player.dart:875-876, 932-938`），598 行立即 `await player.removeById(targetId)`。`removeById`（`player.dart:1062-1128`）的前两步都是同步读：`_readLivePlaylistSnapshot()`（1783-1790，`mpv.tryGetProperty('playlist')`）与 `_tryReadPlaylistId(index)`（1769-1775），然后才在 1806 行入队 `commandAsync(['playlist-remove', index])`。

| 第一次同步读看到 | 状态来源 | A 的下标 | 复核 `playlist/<i>/id` | `playlist-remove` 落在突发之后 | 结果 |
|---|---|---|---|---|---|
| `[A]` | 突发一条都没执行 | 0 | 仍读到 A | 删掉移到 0 的 B | `removed=false`，列表 `[D, A, C]` |
| `[B, A]` | 已执行第 1 条 | 1 | 仍读到 A | 删掉移到 1 的 D | `removed=false`，列表 `[B, A, C]` |
| `[B, A, C]` | 已执行第 1、2 条 | 2 | 读到 A | 删掉的正是 A | 正确 |
| `[B, D, A, C]` | 全部执行 | 3 | 读到 A | 删掉 A | 正确 |

复核那一步自己也是同步读，同样可能越过剩余的突发，所以它只是在部分前缀下把结果救回来。删错之后 1819 行发现目标 id 还在，返回 `(accepted: true, gone: false)`，于是 `expect(removed, isTrue)`（601 行）失败——产品没有「说谎的 true」，但确实删了错条目。**结论：原假设成立，并细化为四种前缀。** 596-597 行的注释「mpv's dispatch queue is FIFO: removeById's live read observes the burst's effect」对锁请求不成立；这个假设最早记在 Phase 25 的设计里（**VERIFIED** `25-02-SUMMARY.md:31`「relies on mpv dispatch FIFO so the live read observes previously queued commands」）。

### 2.4 动态复现（VERIFIED，本机 Windows x64，真实 libmpv）

环境：钉住的 bundle `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/libmpv-2.dll`（内嵌 `mpv v0.42.0`），`dart test`（JIT），`-j 1`。探针源码与原始日志在 `evidence/probe-2026-12-04/`（`probe_test.dart` … `probe10_test.dart`、`run*.log`）；现有测试文件原样运行一次的日志在 `evidence/local-runs/01-playlist_test-run1.log`（25 passed，15.8 s）。所有数字只代表这台机器；macOS / Linux 数值 **UNVERIFIED**。

| 探针 | 做什么 | K | 结果 |
|---|---|---|---|
| A | 复用 player：突发 3 条未 await 写入后立刻同步读 | 500 | 读到长度 4:218、3:165、2:98、**1:19**；入队 3 条平均 74 µs（最大 3488），同步读平均 60 µs |
| A0 | **原用例的精确前提**（新建 player、await insert、等投影）后同步读 | 200 | 长度 4:108、3:20、2:65、**1:7** → 读越过突发 46% |
| C | 突发未 await + 现有 `removeById` | 300 | 正确 248；**删 D 43、删 B 9（17.3%）** |
| C0 + C0b | **原用例精确序列**重复 | 200 + 300 | 正确 188 + 285；**删 D 9 + 13、删 B 3 + 2 → 27/500 = 5.4%** |
| E | 突发未 await + `await getPropertyAsync('playlist')` | 300 | 长度 4：**300/300**（async 读严格排在突发之后） |
| G | `await Future.wait(burst)` 之后 Dart 缓存的长度（复用 player、裸 `Mpv` 突发） | 300 | 长度 4：**300/300** |
| X | **原用例形状**（新建 player、`Player` API 突发）：`await Future.wait(burst)` 之后读缓存，再 `removeById` | 200 | `removed=true` 且 `[b, d, c]`：**200/200**；但缓存此刻长度仍是 1 的有 **2/200**（规则 4：屏障保证 core 状态，不保证缓存） |
| Y | 同 X 的第二次采样，记录缓存落后发生在哪些轮 | 400 | 实时读 `[b, d, a, c]`、`removed=true`、`[b, d, c]`：**400/400**；缓存落后 **41/400**——第 224 轮之前的 223 轮里 0 轮，之后 176 轮里 40 轮（约 23%）。比率随机器状态变化，不能当成「偶发」 |
| H | 三条**同步** `command` 之后缓存长度，再 `removeById` | 200 | 缓存长度 1 且正确删除：**200/200** |
| B2 / B3 | occupier（1 条 / 20 条 `getPropertyAsync('demuxer-lavf-list')`）+ 突发 + 同步读 | 300 / 200 | 读到突发前长度 1：**300/300、200/200** |
| Q1 | occupier 200 条 + 突发 + 两次同步读 + 按 index 删除（现有 `removeById` 的步骤复刻） | 20 | 两次读都在突发前（下标 0、id 相符）**20/20**，结果 `[D, A, C]` **20/20** |
| Q3 | occupier 200 条 + 突发 + 现有 `removeById` | 20 | `removed=false`、`[D, A, C]`：**20/20**（产品缺陷被确定性触发） |
| H2 | §4 推荐读路径的模拟：自然竞态 / occupier 强制 | 200 + 200 | 全部正确删除 **400/400** |
| W | 两条背靠背同步读的间隔 = 单个 occupier item 的 core 侧耗时 | — | 约 160–400 µs / 条；200 条总 wall 37–46 ms，Dart 入队 1.4–2.6 ms |
| S / T | 备选 occupier 耗时 | — | `demuxer-lavf-list` 同步读平均 1850 µs；`playlist-shuffle` 在 2000 / 20000 / 100000 条时 435 / 3323 / 6217 µs |
| V | `playlist-shuffle`（20000 条）当 occupier（裸 `Mpv`） | 12 | 突发前 **12/12**；播放列表只有 1 条时（shuffle 近乎零耗时）读到 1 与 4 交替出现 |
| D / CPU | 空闲 core 上单独一次同步读的延迟；空闲 CPU | 20 × 2 | 平均 125–149 µs，最大 236 µs；3 s 空闲仅用 0.02–0.06 s CPU（core 不空转） |

探针 `probe6_test.dart` 的测试 U 无效（复原步骤多删了一条，已在该文件头注明），以 V 为准；探针 Q1 / U 里的「occupier 未完成」计数是空检（`.then` 回调不可能在同步段内运行），不能当作非空通过条件。

## 3. 复现设计（FLKE-02）

### 3.1 候选机制对比

| 候选 | 能否确定性构造「同步读先于突发」 | 侵入性 | 结论 |
|---|---|---|---|
| (a) 仅测试：N 条未 await 写入后立刻同步读，断言「可以读到突发前」 | **否**。读到的是任意前缀（A / A0），本机也有 54% 直接读到全部写入之后；硬断言会 flaky | 无 | 只保留为**只记录不断言**的自然分布直方图 |
| (a′) occupier：先排入较慢的 async item 占住 core，突发排在其后 | **是**。规则 2 保证同步读在当前 item 之后、突发之前被服务；余量 = 剩余 occupier 工作量 | 无（纯测试代码） | **推荐** |
| (b) Dart 层接缝（scheduler hook / `@visibleForTesting` 闸门） | **否**。竞态发生在 Dart 线程与 mpv core 线程之间，由 OS 调度决定；Dart 事件循环的闸门管不到，只能模拟旧快照，不是真实 libmpv | 中：产品代码加接缝，`api_freeze_test.dart` 的 `_seams` 要扩（**VERIFIED** `api_freeze_test.dart:28-37`） | 不采用 |
| (c) 同步命令制造「Dart 缓存落后于 mpv」 | 构造的是**另一侧**（写入全部生效），缓存落后确定性成立（H 200/200） | 无 | 用于原用例的前提（§3.3），不用于复现坏次序 |

### 3.2 推荐探针 P1「同步读先于突发」（occupier，已在本机验证 20/20）

放在 `playlist_test.dart` 的新 group 里（六条腿都会跑，零 workflow 改动）。每轮迭代：

1. `_seeded`：新建空闲 player，`insertAt(0, A)`，等投影观察到 `[A]`（同原用例 581-587 行），取 `targetId`。
2. **同一个同步段内、不 await**：先排入 200 条 `player.mpv.getPropertyAsync('demuxer-lavf-list')`（occupier，每条 core 侧约 200 µs，共约 40 ms），再排入三条突发写入，然后 `snap = player.mpv.getProperty('playlist')`——与 `removeById` 第一读是同一个调用。
3. 硬断言：`snap.length == 1 && snap[0].id == targetId`（读到突发前快照）。
4. `await Future.wait(burst)` 后同步读实时列表，断言为 `[B, D, A, C]`。
5. K = 20 轮全部成立；打印一行 `FLKE-PROBE {"forced":{"pre":20,"total":20},"enqueueReadUs":{"max":…},"natural":{…}}`。

- **为什么不会空通过：** 第 3 步的断言只在「突发已入队却还没执行」时成立；如果突发没入队、读发生在突发之后，或 occupier 太短，长度会是 2–4，测试响亮失败。第 4 步证明突发确实先于读入队。不要用 `.then` 计数做「occupier 未完成」检查（空检，见 §2.4）。
- **余量：** 本机 200 条时 core 侧约 40 ms，Dart 从首条入队到发出锁请求约 2 ms（冷启动首轮 10 ms，仍成立）。Dart 侧每条入队约 10–50 µs、core 侧每条约 200 µs，两边在慢 runner 上同向放大，比值基本不变；CI 上多个测试 isolate 并行时 Dart 线程可能被抢占超过余量，届时硬断言失败并在证据行里留下 `enqueueReadUs`，属于如实暴露而不是掩盖。要更宽可提到 500 条，但 client 事件环缓冲只有 1000 个槽（**VERIFIED** `client.c:284`、`reserve_reply` `client.c:715-726`），不要超过 500。
- **为什么不算 sleep / retry：** occupier 是真实的属性读，没有任何定时等待；每轮只尝试一次，失败即失败。
- **备选 occupier：** `getPropertyAsync('options')`（同步读平均 1650 µs）。`playlist-shuffle` + 20000 条播放列表也成立（V 12/12），但需要大列表，且 `Player` 观察着 `playlist` 会让每次变更都重读整张表，只适合裸 `Mpv`。
- **里程碑依赖测试约束：** `demuxer-lavf-list` 是测试新用到的属性，六条腿跑这个探针本身就是三平台实测；属性不存在时 `getPropertyAsync` 以 `MpvException` 完成，测试直接失败。

### 3.3 原用例的屏障与「两种次序都成立」的断言（FLKE-01）

| 写法 | 步骤 | 确定的前提 | 本机 |
|---|---|---|---|
| **T1-sync（推荐替换原用例）** | 用 `player.mpv.command([...])` 同步执行三条突发；断言 `player.playlist.value.length == 1`（缓存落后）；`await player.removeById(targetId)`；断言 `true`；等投影收敛到 `[b, d, c]` | mpv 已是 `[B, D, A, C]`，Dart 缓存仍是 `[A]`——同步段内事件循环不可能运行，所以缓存落后是确定的。这正是原用例名称（lagging Dart cache）要检验的前提 | H 200/200 |
| T1-barrier（保留为「先 await 再删」的回归） | 保留未 await 的 async 突发；`await Future.wait(burst)`；**同步读实时列表**断言 `[b, d, a, c]`；`removeById`；断言 `true` 与实时列表 `[b, d, c]`；投影用 `_until` 等收敛 | 三条回复都已到达 ⇒ 三条变更都已执行（规则 3、4） | X 200/200；Y 400/400 |
| T1-ordered（T1-barrier 的等价写法，二选一） | 把 `await Future.wait(burst)` 换成 `await player.mpv.getPropertyAsync('playlist')`：这个读排在突发之后，返回值就是删除前的权威快照 | 同上；只依赖 async FIFO，不依赖回复语义 | E 300/300；H2 自然竞态 200/200 |

- **屏障之后不能同步读 Dart 缓存：** 规则 4——属性事件晚于回复生成；Dart 侧只有 listener 回调排空事件时才同步更新缓存（**VERIFIED** `mpv.dart:154` 同步广播、`player.dart:1434-1437` `state._set(parse(v))`）。G 300/300、X 198/200、Y 359/400 说明「追平」是常态而非保证，且比率随机器状态变化（Y 后半段约 23%）；屏障后直接断言 `player.playlist.value` 的用例本机就会 flaky。屏障后的断言一律用实时读（`player.mpv.getProperty('playlist')`），缓存只能经 `_until` 等待。
- **对两种次序都成立的断言：** 设删除命令作用在突发前的 `[A]` 上，终态是 `[B, D, C]`（`[A]` → `[]` → `[B]` → `[B, C]` → `[B, D, C]`）；作用在突发后的 `[B, D, A, C]` 上，终态同样是 `[B, D, C]`。所以只要 id→index 的解析与命令实际作用的状态一致，终态断言对两种次序都成立：目标 id 不在实时列表、B / D / C 的 id 都还在、`removed == true`、投影收敛到 `[b, d, c]`。只有「删除前的中间态」断言依赖屏障选定的次序（T1-barrier 固定为突发后）。原用例没有屏障，于是出现第三种结果——解析落在突发前、命令落在突发后（§2.3 的删错）——它不属于任何一种合法次序，终态断言因此失败。不要断言属性事件的个数或相对次序（§1.1 #1253、#15253）。
- **注释替换：** 引用 `misc/dispatch.c:283-286`（锁请求先于 `queue->head`）与 `client.h:127-129`，不再出现「dispatch queue is FIFO」。
- T1-sync 里「缓存落后」的解释（listener 回调只在事件循环上送达）是 **CLAIMED**（Dart FFI 文档语义），可观测事实是 **VERIFIED**（H 200/200）。

### 3.4 互补探针 P2「突发先于读」

P2 就是 T1-barrier 的屏障后同步读（断言 `[b, d, a, c]`），不需要另写用例：确定性成立（规则 3、4），X 200/200、Y 400/400。P1 覆盖「读先于突发」，T1-barrier 覆盖「突发先于读」，两者合起来覆盖两种次序。

<architecture_patterns>
## Architecture Patterns

### System Architecture Diagram（同步读如何越过排队的 async 写入）

```
Dart isolate 线程                                 mpv core 线程：mp_dispatch_queue_process 循环
----------------------------------------------    ---------------------------------------------
commandAsync(loadfile…) ×3（未 await）─enqueue──▶ dispatch 队列 tail ─┐
getProperty('playlist') ─lock_requests += 1──▶ 每轮循环：lock_requests > 0 ? ─是─▶ cond_wait（同步读立即执行）
                                                 │否                         同步读看到的是「最后一个已执行 item 之后」
                                                 ├─▶ queue->head ─▶ item->fn()（loadfile / playlist-remove）
                                                 └─▶ 都没有 ─▶ 睡在 timedwait（locked 仍为 false，无需唤醒）
occupier 探针：先入队 200 条较慢的 async 属性读 → core 停在某个 item 内 → 突发排在其后 →
               同步读在该 item 结束后、突发之前被服务（确定性）
```

追踪主用例：从左上角的突发入队开始，沿 `lock_requests` 分支到同步读，再沿 `queue->head` 到三条 `loadfile` 的执行，可以看到读发生在写之前。项目结构不变（只改 `packages/mpv_kit/test/playlist_test.dart` 与 `player.dart` 的私有方法）。

### Pattern 1: occupier 强制交错（测试侧）
**What:** 用真实但较慢的 async 属性读占住 core 线程，把待测的同步读夹在 occupier 与突发之间。
**When to use:** 需要在真实 libmpv 上确定性地展示「同步读先于排队写入」时；硬断言放在第一次读上。

### Pattern 2: 有序读 + 同步段（产品侧）
**What:** 需要与先前写入同序的快照时用 `getPropertyAsync` 并 await；随后的复核与入队放在没有 await 的同步段里。
**When to use:** 任何「先解析下标、再发 index 命令」的 read-then-command 序列（`removeById`，以及将来任何按 index 操作的 API）。
</architecture_patterns>

<code_examples>
## Code Examples

两段代码都取自本会话已在本机真实 libmpv 上运行过的探针（源码在 `evidence/probe-2026-12-04/`）；搬进 `packages/mpv_kit/test/` 时由 executor 负责最终形态。

### P1 探针核心（探针 Q1，20/20）
```dart
// Source: probe5_test.dart（本会话探针）
const slowCount = 200;
final slow = <Future<Object?>>[
  for (var j = 0; j < slowCount; j++)
    player.mpv.getPropertyAsync('demuxer-lavf-list'),
];
final burst = <Future<Object?>>[
  player.mpv.commandAsync(['loadfile', wavB, 'insert-at', 0]).result,
  player.mpv.commandAsync(['loadfile', wavC, 'append']).result,
  player.mpv.commandAsync(['loadfile', wavD, 'insert-at', 1]).result,
];
// 与 removeById 第一读是同一个调用，且与入队处在同一个同步段。
final snap = player.mpv.getProperty('playlist') as List;
expect(snap.length, 1);                        // 读到突发前快照
expect((snap[0] as Map)['id'], targetId);
await Future.wait([...burst, ...slow]);
expect(_basenames(player.mpv.getProperty('playlist') as List),
    ['b.wav', 'd.wav', 'a.wav', 'c.wav']);     // 突发确实先于读入队
```

### H2 读路径骨架（探针 H2 的模拟，400/400）
```dart
// Source: probe4_test.dart 的 _hardenedRemoveById（本会话探针）
final Object? raw;
try {
  raw = await p.mpv.getPropertyAsync('playlist'); // 有序读：排在先前入队的写入之后
} on MpvException {
  return false;
}
final list = raw as List;
final index = list.indexWhere((e) => (e as Map)['id'] == id);
if (index < 0) return false;
final knownIds = _ids(list);
// 同步段：复核与入队之间不 await。
if (p.mpv.tryGetProperty('playlist/$index/id') != id) return false;
await p.mpv.commandAsync(['playlist-remove', index]).result;
final after = p.mpv.getProperty('playlist') as List; // 删后校验沿用现有逻辑
```

产品实现与这段模拟的差异：产品在这段之前先保留现有的同步首读（已 dispose 时抛 `StateError`、未知 id 直接返回 false）；`await` 上的 `StateError` 视为 dispose 竞态返回 false；复核不符按良性未命中处理（`_reconcileFromLive()` + false）。
</code_examples>

## 4. `Player.removeById` 加固选项（FLKE-04）

| 选项 | 改动面 | 残留竞态窗口 | 风险 | 测试 |
|---|---|---|---|---|
| H0 不做，只改文档 | 0 | 调用前未 await 的写入（最常见的写法）→ 实测删错 5%–17% | 缺陷保留 | — |
| H1 全 async：`await getPropertyAsync('playlist')` → `await getPropertyAsync('playlist/i/id')` → remove | 纯 Dart 私有方法 | 两次 await 的间隙里（同一批事件 drain 中的同步监听器）入队的写入 | 中：两次额外往返，dispose 竞态要逐处处理 | 强制交错 + dispose |
| **H2 有序快照 + 同步复核（推荐）** | 纯 Dart 私有方法 | 挡不住的只剩「调用 `removeById` 之后才入队」或「await 期间入队、恰好落在复核与删除之间执行」的写入（并发写入，与 dartdoc 既有的诚实限制同类） | 低 | 模拟 400/400 |
| H3 删后再校验并恢复 | 需要重插条目 | 已经删错（用户可见） | 高（条目 id 与参数丢失） | 不推荐 |

**H2 的形状：** 保留现有的第一步同步快照 `_readLivePlaylistSnapshot()`（已 dispose 时照旧抛 `StateError`；id 不在其中时照旧直接返回 false——id 不会被复用，缺失不可能被后续写入改变）。只在 id 存在时插入一次**有序快照** `await mpv.getPropertyAsync('playlist')`（`on MpvException` → `_reconcileFromLive()` + false；`on StateError` → false，dispose 与在途读竞态），用它重新解析下标；然后在同一个同步段里先 `_tryReadPlaylistId(index)` 复核、再入队 `playlist-remove`；复核不符说明 await 期间有并发写入入队，按良性未命中处理（`_reconcileFromLive()` + false，不重试）；删后校验、collateral 检测与 `_reconcileFromLive()` 保持不变。「先同步读、再做有序读」是设计推演；探针模拟并验证的是核心的「有序读 + 同步复核」（400/400）。

- **为什么能挡住调用方自己的未 await 写入：** 有序读排在所有先前入队的 async item 之后（规则 3，E 300/300）；复核与入队之间没有 await，保留了现有实现「一个 hop」的性质。
- **必须保留的不变量：** 每条返回路径都调用 `_reconcileFromLive()`（**VERIFIED** `player.dart:1067-1120` 各分支、`1817`）。现有 6 处用例在 `await removeById(...)` 之后直接读 `player.playlist.value`（**VERIFIED** `playlist_test.dart:404, 413, 446, 449, 543, 573`），靠的是它而不是属性事件（规则 4）。H2 多了一次 await，更容易在重构时漏掉；T4 用例要加一条「返回后缓存等于实时列表」的断言。
- **公共面：** `Future<bool> removeById(int id)` 签名与文档语义不变；`api_freeze_test.dart` 不需要改（不新增公共或 `@visibleForTesting` 成员）。dispose 后调用仍在第一个 mpv 调用处抛 `StateError`（`mpv.dart:732-735` 的 `_ensureAlive`），既有用例 `playlist_test.dart:453-457` 不受影响。
- **代价：** 多一次事件循环往返，延迟数值 **UNVERIFIED**（实现时实测并写入记录）；dartdoc（`player.dart:1044-1061`）、README、CHANGELOG 要把「single core dispatch hop」的措辞改成准确描述。
- **为什么是产品行为问题而不只是测试问题：** 产品文档写的是「racing mpv's own playlist changes safely」，但应用自己 fire-and-forget 的插入是最常见的排队来源；上游 #10082 / PR #18267 表明这是 mpv 命令层的已知缺口，v0.42.0 上只能在 Dart 侧用同序读规避。

**推荐：做 H2。** 这是用户裁定项（ROADMAP 阶段级待裁定 (b)），planner 以 `checkpoint:decision` 呈报；若用户选 H0，理由与 5%–17% 的实测残留风险须写入阶段记录。测试侧的修复（T1-sync / T1-barrier）不依赖 FLKE-04 的结论：两种写法下调用 `removeById` 时队列里都没有未执行的写入，现有实现也能删对；选 H0 只是让 Q3 那种确定性删错（20/20）继续作为产品缺陷存在，不能进测试。

## 5. 证据与稳定性方案（FLKE-02 的 macOS 腿、FLKE-05）

### 5.1 macOS 腿留证（不加重试）

- 探针的 `FLKE-PROBE` 行用 `print` 输出。`dart test` 的默认 reporter 在非 TTY 下会显示通过用例的打印内容（**VERIFIED**，本机重定向运行可见），所以 `native-verify.yml` 的 `macos` job（矩阵 `macos-15`、`macos-15-intel`，`dart test` 一步，**VERIFIED** `native-verify.yml:677-741`）不需要改 workflow。
- 证据行的内容：强制探针 `pre/total`、每轮 `enqueueReadUs`、occupier 条数、自然分布直方图（只记录：K=100，按前缀长度计数）——后者是「慢腿上自然交错更常见」的对照数据，不参与断言。
- 落盘：把两个 macOS job 的日志片段（含 run id、job id、attempt）复制到 `.planning/phases/31-flke-playlist/evidence/ci/`，做法同 Phase 24 的 `ci-runs.txt`。
- 多少次算够：SC2 只要求「留有可复核的证据记录」，一次全绿运行里两条 macOS 腿的 `pre == total` 即满足；之后每次 CI 自然累积，不需要为取证重跑。

### 5.2 本机 ≥ 100 次（FLKE-05）

```bash
cd /d/mpv_kit/packages/mpv_kit
export MPV_KIT_LIBMPV_PATH="D:/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/libmpv-2.dll"
export PATH="/d/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib:$PATH"
for i in $(seq 1 100); do dart test test/playlist_test.dart > /dev/null 2>&1; echo "run=$i exit=$?"; done
```

整文件一次约 16 s（**VERIFIED** 实测 15.8 s），100 次约 27 分钟；逐行结果追加到 `evidence/local-100/`，验收条件是 100 行 `exit=0`。注意两点：修复前该用例本机失败率约 5%，100 次全过的概率约 0.4%，所以这项只能在修复后采集；100 次全过只能把残留失败率在 95% 置信下压到约 3% 以下，更强的保证来自每轮运行里 20 次强制交错迭代。

### 5.3 六目标 CI 一次全绿

`native-verify.yml` 的六条腿都跑完整 `packages/mpv_kit` 测试：linux ×2（`coverage:test_with_coverage`，106-138 行）、macos ×2（732-741）、windows ×2（849-865）；这些步骤没有 retry（**VERIFIED**）。`release.yml` 的六个目标也跑 `dart test -x format`（179-180、261-262、364-365 行），那是 v0.1.8 / v0.1.9 两次 flake 发生的地方，属于 Phase 36 的发布链，本阶段以 `native-verify` 的一次运行为准，并用 `gh run view <id> --json attempt,conclusion` 证明 attempt 为 1。

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `package:test` 1.32.0（`dart test`，VM，真实 libmpv） |
| Config file | `packages/mpv_kit/dart_test.yaml`（仅 tag：`lifecycle` 默认 skip） |
| Quick run command | `cd packages/mpv_kit && dart test test/playlist_test.dart`（约 16 s） |
| Full suite command | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test` |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? |
|--------|----------|-----------|-------------------|---|---|---|
| FLKE-01 | 「dispatch queue is FIFO」注释消失，改引 `misc/dispatch.c` | 静态检查 | `grep -c "dispatch queue is FIFO" packages/mpv_kit/test/playlist_test.dart; grep -c "misc/dispatch.c" packages/mpv_kit/test/playlist_test.dart` | 第一个输出 0，第二个 ≥ 1 | 本地 | ✅ |
| FLKE-01 | T1-sync：同步突发后缓存落后，`removeById` 用实时快照 | 真实 libmpv 测试 | `dart test test/playlist_test.dart -N "<T1-sync 用例名>"` | 断言缓存长度 1、`removed` 为 true、实时列表 `[b, d, c]` | 本地 + 六目标 CI | ❌ Wave 0（改写现有用例） |
| FLKE-01 | T1-barrier（含 P2）：`await Future.wait(burst)` 后同步读为 `[b, d, a, c]`，`removeById` 为 true | 真实 libmpv 测试 | 同 group | 屏障后实时读 `[b, d, a, c]`、`removed` 为 true、实时列表 `[b, d, c]`；不断言缓存 | 本地 + 六目标 CI | ❌ Wave 0 |
| FLKE-02 | P1：occupier 强制「同步读先于突发」 | 真实 libmpv 测试 | 同 group | 20 轮全部读到长度 1；日志出现 `FLKE-PROBE {"forced":{"pre":20,"total":20}…}` | 本机；证据取自 native-verify `macos-15` / `macos-15-intel` job log | ❌ Wave 0 |
| FLKE-03 | 检索记录与逐条对照 | 文档检查 | `ls .planning/phases/31-flke-playlist/evidence/sweep-2026-12-04/` | `search-hits.json`、`opened-items.json` 存在；本文件 §1 每条都有对照列 | 案头 | ✅ |
| FLKE-04 | H2：调用方未 await 的写入不致删错 | 真实 libmpv 测试 | `dart test test/playlist_test.dart -N "<T4 用例名>"` + `dart test test/api_freeze_test.dart` | occupier + 突发 + `removeById` 返回 true、实时列表 `[b, d, c]`、无 collateral、返回后缓存等于实时列表；api_freeze 绿 | 本地 + 六目标 CI | ❌ Wave 0（取决于 D3） |
| FLKE-05 | 本机连续 ≥ 100 次零失败 | 脚本循环 | §5.2 | `evidence/local-100/` 里 100 行 `exit=0` | 本机 Windows 真实 libmpv | ❌ Wave 0 |
| FLKE-05 | 六目标 CI 一次全绿、无重跑 | CI | `gh run view <id> --json attempt,conclusion,jobs` | attempt 为 1 且全部 success | hosted CI | ✅（现有 workflow） |

### Sampling Rate
- **Per task commit:** `dart test test/playlist_test.dart`
- **Per wave merge:** `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`
- **Phase gate:** 全套件绿 + `native-verify` 一次全绿（attempt 1）后再进 `/gsd:verify-work`

### Nyquist 采样要点
- FLKE-01 / FLKE-02 的最小信号是一个整数：同步读到的列表长度（1 = 突发前，4 = 突发后）。
- FLKE-04 的最小信号是 `removeById` 的布尔返回值加上三个 basename。
- FLKE-05 的最小信号是退出码；进程级 100 次的检出力有限（见 §5.2），真正的检出力来自用例内部的 20 轮强制交错。
- 诊断输出（自然分布、耗时）只写日志，不进入任何断言，避免把时序噪声变成 flaky。

### Wave 0 Gaps
- [ ] `playlist_test.dart`：改写原用例（T1-sync），新增 T1-barrier 与 FLKE 探针 group（P1、T4）
- [ ] `evidence/local-100/`、`evidence/ci/`：本机循环与 CI 摘录的落盘目录
- [ ] 测试框架本身无需安装（现有 `dart test` 覆盖）

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| 与写入同序的属性读 | 自建 Dart 侧排序层或「待写入计数」屏障 | `Mpv.getPropertyAsync`（与 `commandAsync` 同一 dispatch 队列，规则 3） | mpv 已经保证 async item 之间 FIFO；自建层会复制一份不保证正确的次序模型 |
| 测试里的「等待写入生效」 | `Future.delayed` / 轮询直到列表变长 | `await Future.wait(burst)`（回复在 item 内发出）或同步 `command` | sleep 与轮询重试正是里程碑禁止的掩盖手段 |
| 强制交错 | 给 libmpv 打测试补丁或加 native 钩子 | occupier（较慢的 async 属性读） | 改 libmpv 会破坏 PATCH-DRIFT 门禁，且 CI 用的就是发布构建 |
| 按 id 删除 | 自己维护 index 缓存或「删除后恢复」 | 现有 id→index 复核链 + 有序读 | 上游 PR #18267 才是根治，v0.42.0 没有 |

## Common Pitfalls

| # | 陷阱 | 会出什么问题 | 怎么避免 / 早期信号 |
|---|---|---|---|
| 1 | 把屏障当成「缓存落后」的前提 | `await Future.wait(burst)` 之后缓存通常已经追平（G 300/300、Y 359/400），用例不再检验原本要检验的东西 | 要检验落后缓存就用同步命令突发并显式断言缓存长度（T1-sync）；用例名写「lagging cache」却没有缓存断言即是信号 |
| 2 | 硬断言落在第二次及以后的同步读上 | 只有第一次读被 occupier 确定性保护；occupier 只有 1 条时后续读会与 core 抢跑（C2 里 22% 反而删对了） | 断言放在第一次读；要多步都确定就用 200 条（Q1 两次读 20/20）；信号：用例里 `getProperty` 的次数多于探针设计 |
| 3 | occupier 余量太薄 | 1 条 occupier 只有约 1.8 ms，本机最坏情况只剩约 2–3 倍余量；CI 上 Dart 线程被抢占就会读到突发后状态 | 200 条（约 40 ms），上限 500 条（事件环缓冲 1000 槽，`client.c:284`）；把 `enqueueReadUs` 打进证据行，`max` 接近 occupier 总时长即是信号 |
| 4 | 断言属性事件的个数或次序 | 通知按 playloop 迭代合并（规则 4），回复与通知的相对次序不固定 | 只断言最终状态与不变量 |
| 5 | 屏障后同步读 Dart 缓存 | 属性事件晚于回复生成，`await Future.wait(burst)` 之后缓存可能仍是旧值（X 2/200、Y 41/400，且随机器状态变化） | 屏障后一律实时读；缓存只经 `_until` 等待，或经 `removeById` 返回（它在返回前 `_reconcileFromLive()`） |
| 6 | 在 Windows 上用带管道符的 `-n "A\|B"` | `dart.bat` 经 cmd 解析，管道符被当成 shell 管道，命令立即失败（**VERIFIED**，exit 255） | 多个用例分开调用，或用不含 `\|` 的正则 |
| 7 | 用 `.then` 计数判断「occupier 是否完成」 | 同步段内事件循环不运行，计数恒等于总数，检查永远通过 | 以读到的快照本身作为证明 |

**Anti-Patterns：** 给测试加 `retry`、`sleep` 或「跑到绿为止」（违反里程碑硬约束，也会把真实的时序问题藏起来）；为了测试在 `Player` / `Mpv` 上加公共或 `@visibleForTesting` 成员（打破 API-freeze 基线，本设计不需要）；在 `Player` 上用大播放列表当 occupier（观察着的 `playlist` 每次变更都要整表重读）。

## Decisions Needed（供 planner，均建议 `checkpoint:decision`）

| # | 决策 | 建议 | 理由 |
|---|---|---|---|
| D1 | 原用例的屏障写法 | T1-sync 替换原用例，另保留 T1-barrier 作回归 | 只有同步突发能确定性地建立「缓存落后」前提（H 200/200）；回复屏障只保证 core 状态，缓存不一定追平（Y 400/400 正确，但 41 次缓存落后） |
| D2 | 探针机制 | (a′) occupier = 200 条 `getPropertyAsync('demuxer-lavf-list')`，K = 20，硬断言 + `FLKE-PROBE` 行 | 唯一在本机确定性成立且不侵入产品代码的机制 |
| D3 | FLKE-04 做不做、哪个选项 | 做 H2 | 纯 Dart 私有改动、公共面零变化、模拟 400/400；不做则须把 5%–17% 的实测残留风险写入记录 |
| D4 | 证据格式 | 默认 reporter 的 `FLKE-PROBE` 日志行，摘录到 `evidence/ci/`；不改 workflow | 零改动即可复核；是否另外写 step summary 或上传 artifact 属于可选增强 |
| D5 | 新测试放哪里 | `playlist_test.dart` 内新 group | 六条腿本来就跑完整文件，符合 SC5 的表述 |
| D6 | 本机 100 次的范围 | 整个 `playlist_test.dart` | 比单跑一个用例更接近 CI 的运行方式 |

## Open Questions (RESOLVED)

| # | 问题 | 已知 | 不清楚 | 建议 | 处置（RESOLVED，2026-12-05 规划修订时逐行记录；只记处置，不改上面的研究结论） |
|---|---|---|---|---|---|
| 1 | occupier 在 macOS / Linux CI 上的实际余量 | 本机 200 条约 40 ms，Dart 入队约 2 ms | 慢 runner 与并行 isolate 下的数值（A2、A3） | 首次 CI 运行后按 `FLKE-PROBE` 行核对；不足则调到 500 条，不加重试 | RESOLVED（已承载，数值待实测）：闸门 A 的 D2 行向用户披露 A2–A4；31-05 从六条腿的 `FLKE-PROBE` 行取实测值入账。余量不足时硬断言在对应腿上如实失败、停下汇报；要不要改 occupier 条数由用户裁定（条数由 RULING D2 锁定，「不加重试」不变），不在阶段内自行调常量 |
| 2 | H2 的延迟成本 | 多一次事件循环往返 | 具体数值（A5） | 实现时在本机量一次并写入任务记录 | RESOLVED（已承载）：31-03 Task 1 的用例四在真实 libmpv 上量 20 次并输出 `flke-latency-1` 证据行，`medianUs` 与 `maxUs` 记入 31-03 SUMMARY——RULING D3 为 H2 时执行，H0 时没有这项成本 |
| 3 | 「六目标 CI」是否包含 `release.yml` 的六个目标 | SC5 的表述与 `native-verify.yml` 的六条腿一致；发布 CI 属于 Phase 36 | 两次历史 flake 都发生在发布 CI，是否要在本阶段也取证一次 | 以 `native-verify` 为准；发布链在 Phase 36 自然覆盖 | RESOLVED（交用户裁定）：这是范围决定，planner 不自行采用——31-01 闸门 A 以 S1 呈报；`native-verify-only` 按本阶段计划执行，`include-release-needs-replan` 则 31-02 不开工、回到规划 |
| 4 | 本机约 5% 失败率与「本机从不失败」的印象不一致 | 原序列 500 次重复删错 27 次（A6） | 其它机器与整套件并行运行下的比率 | 在 `checkpoint:decision` 中告知用户，避免把修复后的 100 次全过误读为「原本就稳定」 | RESOLVED（已承载）：31-01 闸门 A 呈报时附带本机约 5% 失败率的修正说明（Task 2 的必告事项） |
| 5 | 屏障后缓存落后的比率为何随时间变化 | Y 的 41 次落后里 40 次落在第 224 轮之后；机制已由源码确认（规则 4） | 机器状态如何影响两个线程的相对快慢 | 不影响设计（屏障后不读缓存）；只作记录，CI 上如出现同类现象按此解释 | RESOLVED（无设计影响）：屏障后不读缓存的规则不依赖这个比率；只作记录，CI 上出现同类现象按规则 4 解释 |
| 6 | 其它测试文件里「await 之后直接读缓存」的断言是否有同类风险 | `playlist_test.dart` 的 6 处直接读缓存都紧跟 `await removeById(...)`（安全，靠 `_reconcileFromLive()`） | `player_test.dart:76, 167, 186-188`、`stream_bridge_test.dart:201`、`audio_devices_test.dart:17` 未逐条审计 | 不纳入本阶段；若 CI 再出现同类 flake，先按规则 4 排查 | RESOLVED（交用户裁定）：同为范围决定——31-01 闸门 A 以 S2 呈报；`defer-other-tests-audit` 记为本阶段已知未审计的范围，`audit-now-needs-replan` 则 31-02 不开工、回到规划 |

## Assumptions Log

| # | Claim | 标注 | Section | Risk if Wrong |
|---|---|---|---|---|
| A1 | `NativeCallable.listener` 的回调只在事件循环上送达，所以同步段内缓存不可能更新 | 可观测事实 VERIFIED（H 200/200）；机制解释 CLAIMED | §3.3 | T1-sync 的「缓存落后」断言若不成立会变成硬失败，不会静默通过 |
| A2 | occupier 在 macOS / Linux CI 上的 core 侧耗时与 Dart 侧入队成本同向放大 | UNVERIFIED | §3.2 | 余量不足时硬断言失败并留下耗时证据，需要调大 occupier |
| A3 | 并行测试 isolate 造成的线程抢占不会超过约 40 ms 余量 | UNVERIFIED | §3.2 | P1 在 CI 上失败；届时按证据行判断，不得加重试 |
| A4 | `demuxer-lavf-list` 在 Linux / macOS 的 verify 构建上存在 | UNVERIFIED（Windows bundle 上 VERIFIED） | §3.2 | 属性缺失时探针直接失败，可改用 `options` |
| A5 | H2 引入的一次额外往返延迟可忽略 | UNVERIFIED | §4 | 若实测明显，需在记录中写明并评估可接受性 |
| A6 | 本机约 5% 的失败率可以外推到其它机器 | UNVERIFIED（仅本机实测） | §2.4 | 不影响设计，只影响对历史「本机从不失败」印象的修正幅度 |
| A7 | 托管 macOS runner（尤其 macos-15-intel）算力波动大，是时序敏感测试最易失败的腿 | CLAIMED（runner-images #12545、#13358、#14181） | §1.2 | 若不成立，SC2 的「最慢腿」表述需要按实测调整，探针设计不变 |
| A8 | 用 `stop` 复位播放列表会与随后的同步命令抢跑（`PT_CLEAR_PLAYLIST` 由 core 异步处理） | UNVERIFIED（仅源码推理） | 探针 | 探针一律用同步 `playlist-remove` 复位；若推理有误也只是多做了几次删除 |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Dart SDK | `dart test` / analyze | ✓ | 3.14.0（`/d/flutter/bin/dart`） | — |
| 真实 libmpv（Windows x64） | 所有真实 libmpv 测试 | ✓ | 钉住 bundle v0.1.9，`mpv v0.42.0`（内嵌标识），44 个文件的闭包 | — |
| GitHub API（代理 `127.0.0.1:7897`） | FLKE-03 sweep | ✓ | 认证后 core 5000/h、search 30/min | 不可达时如实记录，社区结论保持 CLAIMED |
| macOS / Linux 真机 | 六目标证据 | ✗ | — | hosted CI |
| macOS 本机 | 最慢腿实测 | ✗ | — | hosted `macos-15-intel` |

**Missing dependencies with no fallback:** 无（本阶段不需要新增任何依赖）。
**Missing dependencies with fallback:** macOS / Linux 的数值全部来自 hosted CI。

## Security Domain

`security_enforcement` 为 true，但本阶段不新增依赖、不引入网络面、不涉及认证 / 会话 / 加密，ASVS V2 / V3 / V4 / V6 均不适用；V5 输入验证方面，探针使用的属性名是字面量，测试数据是本地生成的 WAV。需要守住的只有两条既有约束：token 只从环境变量读取、不写入任何文件（本次 sweep 已如此执行）；外部来源的内容（issue 原文）只作参考，不复制任何代码入库。

## State of the Art

`playlist-remove` 只能按 index 是 v0.42.0 的现状；上游 PR #18267（2026-07-15 提出，2026-12-04 仍未合并）给 `playlist-remove` / `playlist-move` / `loadfile` 等命令加按 entry id 寻址。合并并进入我们的基座后，`removeById` 可以改成单条原子命令；在那之前 H2 是 v0.42.0 上的唯一办法。

## Sources

- **Primary（HIGH，本次直接读取或运行）：** vendored mpv v0.42.0 的 `misc/dispatch.c`、`player/client.c`、`player/playloop.c`、`player/command.c`、`include/mpv/client.h`、`osdep/threads-*.h`、`player/main.c`；`packages/mpv_kit/lib/src/player/player.dart`、`core/mpv.dart`、`core/node.dart`、`player/models.dart`；`packages/mpv_kit/test/playlist_test.dart`、`api_freeze_test.dart`、`dart_test.yaml`；`.github/workflows/native-verify.yml`、`release.yml`；`.planning/WINDOWS.md`（id 5）
- **本机证据：** `.planning/phases/31-flke-playlist/evidence/probe-2026-12-04/`（探针源码 + `run*.log`，含 `run9.log`、`run10.log`）；`evidence/local-runs/01-playlist_test-run1.log`
- **Secondary（MEDIUM，社区原文已打开，陈述按 CLAIMED 对待）：** `evidence/sweep-2026-12-04/search-hits.json`（33 条查询的命中清单）与 `opened-items.json`（18 条正文与评论全文）；GitHub API 的 commits / Release 查询
- **Tertiary（LOW）：** 无。未打开的命中只有搜索摘要，未用于任何结论。

## Metadata

**Confidence breakdown:** 根因 HIGH（逐行读取 + 本机 500 次原序列重复、occupier 强制复现、回复屏障 600 次）；社区对照 HIGH（检索完成、18 条原文已读，陈述本身 CLAIMED）；探针设计 HIGH（本机）/ MEDIUM（macOS、Linux 数值待 CI）；FLKE-04 方案 MEDIUM-HIGH（模拟 400/400，真实实现待阶段内完成）。

**Research date:** 2026-12-04　**Valid until:** 2027-01-03（稳定基座；若上游 PR #18267 合并需重新评估 §4）
