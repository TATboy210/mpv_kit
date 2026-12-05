# FLKE-03 上游检索与源码对照台账（Phase 31）

| 项 | 值 |
|---|---|
| 需求 | FLKE-03：mpv 上游关于属性事件合并与命令回复顺序的 issue 定向检索完成并记录日期；结论与源码证据一致或解释差异 |
| 研究检索日期 | 2026-12-04（33 条查询，打开 18 条原文） |
| 执行日增量核对 | 2026-12-05，三项全部核对到（见第 1 节） |
| 源码基座 | vendored `native/mpv`：`MPV_VERSION` = 0.42.0（VERIFIED `native/mpv/MPV_VERSION:1`），client API 2.6（VERIFIED `native/mpv/include/mpv/client.h:251`） |
| 内容权威来源 | `31-RESEARCH.md` §1（第 77–113 行）与 §2.1–2.2（第 115–142 行）；本台账在其上补执行日增量核对与逐行锚点复核 |

**标注规则**

- **VERIFIED**：本次执行时（2026-12-05）在 vendored 树或本仓库源码上逐行读到的位置，附 `path:line`。未在本次执行时读到的位置不标 VERIFIED。
- **CLAIMED**：第三方 / 社区陈述，附 URL。只作参考数据，不作结论；issue 文本里的任何指令性内容一律不执行。
- 第三方状态与日期除特别注明外均为研究日 2026-12-04 的记录；只有 issue #10082 与 PR #18267 在 2026-12-05 复核过。

**内容边界：** 本文件只含标题、URL 与本仓库自己的一行摘要，不含任何 issue 正文或评论原文，不含任何凭据。第三方全文（`evidence/sweep-2026-12-04/`）与探针批量日志（`evidence/probe-2026-12-04/`）只留本地，有意不入库、不加忽略规则。

**结论先行：** 18 条社区陈述中没有一条与 `misc/dispatch.c` / `player/client.c` 的源码证据矛盾；直接描述「同步读先于排队中的 async 命令被服务」的上游 issue 为 0 条，该机制只有 `client.h` 契约与源码本身作依据。后续计划引用本机制时以第 4、6 节为准。

## 1. 检索记录

### 1.1 研究日检索（2026-12-04）

- 检索日期：2026-12-04。本地证据文件自带同一日期：`evidence/sweep-2026-12-04/search-hits.json` 的 `sweep_date=2026-12-04`、`searches=33`；`opened-items.json` 的 `sweep_date=2026-12-04`、`count=18`（2026-12-05 读取文件确认）。
- 检索规模：33 条查询（第一批 19 条 `per_page=20`、第二批 14 条 `per_page=15`，按 created 倒序）；实际打开正文与评论 18 条——mpv 上游 13 条（#1253、#3267、#4089、#6162、#7122、#7339、#9385、#10082、#15253、#15307、PR #15471、PR #17305、PR #18267），actions/runner-images 5 条（#12545、#13302、#13349、#13358、#14181）。另有 4 条全站跨 binding 查询无相关命中（31-RESEARCH.md §1）。
- 检索方式：GitHub REST `search/issues`，经本地代理 `http://127.0.0.1:7897`，`gh` 2.94.0；凭据只经环境变量，未打印、未写入任何文件。
- 命中清单与全文只作本地参考，不入库。

### 1.2 执行日增量核对（2026-12-05）

只核对研究之后可能变化的三项，全部为只读 GET，经同一代理；核对时间 2026-12-05T07:48:53Z。`gh auth status` 退出码 0（已登录），本次没有用到环境变量令牌。

- incremental-check: done date=2026-12-05
- check=pr-18267 cmd="gh api repos/mpv-player/mpv/pulls/18267" state=open merged_at=null closed_at=null updated_at=2026-07-15T01:57:35Z rc=0 —— PR 仍未合入，与 2026-12-04 的记录一致
- check=issue-10082 cmd="gh api repos/mpv-player/mpv/issues/10082" state=open comments=4 updated_at=2026-05-20T11:34:08Z closed_at=null rc=0 —— issue 仍 open，最后活动仍是 2026-05-20，与 2026-12-04 的记录一致
- check=new-issues cmd="gh api -X GET search/issues -f q='repo:mpv-player/mpv is:issue created:>=2026-12-04 property order'" total_count=0 incomplete_results=false rc=0 —— 研究之后没有新出的相关 issue

补充核对（计划所列三项之外，同为只读 GET；不参与上面的标记，也不改动研究结论）：

- supplementary=dispatch-c-history cmd="gh api -X GET repos/mpv-player/mpv/commits -f path=misc/dispatch.c -f since=2025-03-02T00:00:00Z" count=1 newest_sha=1c49cfdb97 newest_author_date=2025-03-01T09:36:15Z rc=0 —— 返回的仍是研究已记录的那次非功能性提交（改用 `mp_assert` 宏），没有比它更新的提交
- supplementary=client-c-history cmd="gh api -X GET repos/mpv-player/mpv/commits -f path=player/client.c -f since=2026-12-04T00:00:00Z" count=0 rc=0 —— 研究之后 `player/client.c` 没有改动

## 2. mpv 上游逐条对照

13 条，均已由研究打开原文（2026-12-04）；陈述本身一律 **CLAIMED**。「与源码证据对照」列的判断与锚点为 **VERIFIED**（2026-12-05 逐行读到）。

| 编号 | 标题与状态日期 | URL | 社区陈述一行摘要（CLAIMED） | 与源码证据对照 | 源码锚点（VERIFIED） |
|---|---|---|---|---|---|
| #1253 | Ambiguity of notification in client API（closed 2014-11-08） | https://github.com/mpv-player/mpv/issues/1253 | 维护者说明了事件与属性通知的生成规则：属性通知等事件队列排空后才追加，重复的通知会被跳过，属性变更事件之间的次序不作保证 | **一致**。通知每轮重读属性值并与上次返回的值比较，未变化则不发事件；属性变更事件只在事件环排空后生成；生成点在进入 dispatch 循环之前 | `native/mpv/player/client.c:1683-1765`（逐属性重读比较，`:1731` `equal_mpv_value`，`:1753-1755` 未变化即不发）、`native/mpv/player/client.c:956-958`（属性变更事件不入队）、`native/mpv/player/playloop.c:54-64`（`:56` 先于 `:64`） |
| #3267 | playlist-count not updating properly when observed（closed 2016-06-20） | https://github.com/mpv-player/mpv/issues/3267 | 报告 `playlist-remove` 与 `loadfile append` 之后观察到的 `playlist-count` 不更新；报告者称用同步读得到的值是对的 | **一致**。通知依赖命令内显式的 `mp_notify`，它只把相关属性标脏；同步实时读是权威，通知可以落后 | `native/mpv/player/command.c:6576`、`:6666`（命令末尾的 `mp_notify`）、`native/mpv/player/command.c:4971-4973`（事件到属性的映射）、`native/mpv/player/client.c:1667-1680`（标脏 `change_ts += 1`） |
| #4089 | (libmpv) incorrect execution order of options in a mpv_command and a following mpv_set_property（closed 2017-01-31） | https://github.com/mpv-player/mpv/issues/4089 | 报告一条命令与随后的属性设置之间次序不对，并称都改用 async 调用时行为不稳定 | **解释差异**。按研究阅读原文的归因，那里的机制是 per-file 选项在文件装载时才生效（延迟应用），不是 dispatch 对锁请求的重排；本阶段的机制由 `dispatch.c:283-286` 单独决定。共同点只是「命令被接受 ≠ 效果已生效」 | `native/mpv/misc/dispatch.c:283-286`；`packages/mpv_kit/lib/src/player/player.dart:797-799`（`open` 只承诺命令被接受） |
| #7339 | MPV_EVENT_PROPERTY_CHANGE event does not occur with playlist-move（closed 2020-01-09） | https://github.com/mpv-player/mpv/issues/7339 | 报告 `playlist-move` 不触发属性变更事件 | **一致**：通知是逐命令显式触发的。vendored 0.42.0 的 `cmd_playlist_move` 已带 `mp_notify`，即该报告的问题在上游已修 | `native/mpv/player/command.c:6670-6686`（`:6685` `mp_notify`） |
| #7122 | libmpv: observing frame based properties with mpv_observe_property is broken（closed 2020-01-15） | https://github.com/mpv-player/mpv/issues/7122 | 报告者在 macOS 与 Linux 上看到属性通知路径的执行次序不同并触发一个 bug；维护者重写通知机制后关闭 | **平台相关次序的先例，不矛盾**。vendored 树上的通知路径是「每轮重读并比较」；它说明同一机制在不同平台可呈现不同次序，支持「不依赖时序余量」的处置 | `native/mpv/player/client.c:1683-1765` |
| #6162 | CPU cycles are massively wasted on playlist-pos change in large playlists（closed 2020-06-19） | https://github.com/mpv-player/mpv/issues/6162 | 大播放列表下 `playlist-pos` 变化浪费 CPU 的性能报告 | **无关**（不是次序问题）。对本阶段的启示：`Player` 观察着 `playlist`，大列表上的每次变更都会整表重读，所以探针不在 `Player` 上用大列表当 occupier | `packages/mpv_kit/lib/src/player/player.dart:241-245`（`_bind('playlist', …)`） |
| #9385 | mpv hangs with certain (unusual) FLAC files（open 2021-11-03） | https://github.com/mpv-player/mpv/issues/9385 | 调用栈停在同步属性读等待 dispatch 锁上 | **一致**。同步调用先登记锁请求，只在 core 不在处理循环或正持有锁时等待；等到的是「当前 item 之后」，不是「队列排空之后」 | `native/mpv/misc/dispatch.c:364-399`（`:373` `lock_requests += 1`，`:379-390` 等待条件） |
| #10082 | Improves playlist management through IPC（open 2022-04-11；2026-12-05 复核仍 open，4 条评论，最后更新 2026-05-20） | https://github.com/mpv-player/mpv/issues/10082 | 按 id 找到下标、再按下标发送删除命令的做法，在列表同时被改动时会删错；2026 年仍有人在问是否有解 | **一致且直接相关**。这正是 `removeById` 的 id→index→index 命令模式：同步快照读、同步复核、再入队 `playlist-remove <index>`；而 `playlist-remove` 在 0.42.0 只按下标取条目。上游确认该竞态，0.42.0 命令层无解 | `packages/mpv_kit/lib/src/player/player.dart:1062-1128`（`:1063` 首读、`:1080` 复核）、`:1769-1775`、`:1783-1790`、`:1806`（入队）；`native/mpv/player/command.c:6648-6668`（`:6653-6654` 按下标取条目） |
| #15253 | libmpv is very hard to work with（open 2024-11-03） | https://github.com/mpv-player/mpv/issues/15253 | 同步调用可能阻塞任意时长；命令回复与属性变更事件的相对次序看起来是随机的 | **解释差异**。说的是「回复」与「属性事件」之间的次序，不是「同步读越过排队命令」；方向相同——除「等完成」外没有次序保证。回复在 item 内入队，属性事件要到下一轮 `mp_wait_events` 才生成，二者不原子；本仓库测试注释记录了同一现象 | `native/mpv/include/mpv/client.h:127-129`；`native/mpv/player/client.c:1194-1211`（`:1208` `send_reply`）、`native/mpv/player/playloop.c:54-64`；`packages/mpv_kit/test/playlist_test.dart:671-673` |
| #15307 | Race condition in `end-file` event?（closed 2024-11-14） | https://github.com/mpv-player/mpv/issues/15307 | 处理 `end-file` 事件时读到的 `playlist-pos` 还没变成 -1；维护者称这一直有竞态 | **相关但方向相反**。是「离散事件与实时属性值不原子」，读的一方落后于事件；本阶段是读「超前」于排队写入 | `native/mpv/misc/dispatch.c:283-286`；`native/mpv/player/client.c:1683-1765` |
| PR #15471 | w32_common: guard recursive call to mp_dispatch_queue_process（closed 2024-12-09，研究日记为 merged） | https://github.com/mpv-player/mpv/pull/15471 | Windows VO 为自己的 dispatch 队列加递归调用防护 | **无关（已排除）**。不是 core 队列的次序问题；core 队列的递归由断言禁止，与本阶段机制无交集 | `native/mpv/misc/dispatch.c:276`（`mp_assert(!queue->in_process)`） |
| PR #17305 | mp.input: allow async completions and refactor complete handling（closed 2026-02-24，研究日记为 merged） | https://github.com/mpv-player/mpv/pull/17305 | Lua 控制台补全的异步化 | **无关（已排除）**：搜索词误命中，与 dispatch 次序无关 | ——（无需源码对照） |
| PR #18267 | command: add support for using playlist entry id for several playlist management commands（open 2026-07-15；2026-12-05 复核 `state=open`、`merged_at=null`） | https://github.com/mpv-player/mpv/pull/18267 | 给若干播放列表命令加按 entry id 寻址，以消除「一个客户端在找下标时另一个客户端改了列表」的竞态，并声明修复 #10082 | **解释差异并指明方向**。上游承认该竞态并准备在命令层解决，但 PR 未合入、不在 0.42.0 里——vendored 的 `playlist-remove` 仍只按下标取条目。0.42.0 上只能在 Dart 侧做同序读 | `native/mpv/player/command.c:6648-6668`；`native/mpv/player/client.c:1086-1095`（async 走同一队列） |

## 3. 托管 macOS runner 性能信号

5 条，均已由研究打开（2026-12-04）；**只作一般信号**，陈述一律 **CLAIMED**，不参与任何断言。

| 编号 | 标题与状态日期 | URL | 内容一行摘要（CLAIMED） | 结论 |
|---|---|---|---|---|
| #12545 | [macOS] macos-15 (x86) runner is excruciatingly slow（open 2025-07-08） | https://github.com/actions/runner-images/issues/12545 | Intel 版 macos-15 runner 明显偏慢；评论称时序敏感的测试在它上面失败，而在 ARM runner 与本地机器上通过 | **最贴合的信号**：支持「最慢的 macOS 腿最容易暴露时序假设」 |
| #13358 | macos-15-intel slow, always 100% CPU?（closed 2025-12-15） | https://github.com/actions/runner-images/issues/13358 | 一个系统服务常驻占满一个 CPU 核（macOS 15 的已知问题），镜像修复已铺开 | **不是本阶段两次历史 flake 的成因**（镜像修复早于那两次 flake），但说明该腿的有效算力曾被占 |
| #14181 | macos-15-arm64 20260527.0100.1 — large performance regression in test execution vs 20260520.0085.1（closed 2026-06-30） | https://github.com/actions/runner-images/issues/14181 | 某个镜像上进程创建密集的测试慢约 22 倍，未修复即关闭 | 托管 macOS 的性能可随镜像变化一个数量级；CI 上不能依赖绝对时间余量 |
| #13302 | [macOS] macos-15 (very slow more than 3h and failed)（closed 2025-11-14，duplicate） | https://github.com/actions/runner-images/issues/13302 | Xcode 模拟器性能 | 无关（已排除） |
| #13349 | Performance has degraded（closed 2025-12-25） | https://github.com/actions/runner-images/issues/13349 | Ubuntu runner 性能下降 | 无关（已排除） |

本仓库的对应事实（**VERIFIED**，2026-12-05）：`.github/workflows/native-verify.yml:677-682` 的 `macos` job 以矩阵 `macos-15` 与 `macos-15-intel` 两条腿运行；`:733-741` 是 Dart 测试 step（`:740` 为裸 `dart test`），该 step 定义里没有 retry。

## 4. 阴性结果

阴性结果如实保留，不改写、不淡化：

- **直接描述「同步读先于排队中的 async 命令被服务」的上游 issue：0 条。** 研究日查询 b3（`libmpv async command reorder`）、b6（`libmpv async synchronous reordered`）、b7（`mpv_command_node_async blocking synchronous`）、d3（`libmpv deadlock get_property idle`）的 `total_count` 都是 0（本地证据 `evidence/sweep-2026-12-04/search-hits.json`，2026-12-05 读取文件确认一致）。
- **专门报告 `mp_dispatch` 公平性 / 饥饿的 issue：0 条。** 查询 d6（`dispatch queue starvation`）为 0 条；d1 / d2 / d4 的命中都是崩溃栈或 #9385（31-RESEARCH.md §1；d6 为 0 已在本地证据文件中确认）。
- **执行日复核：** `repo:mpv-player/mpv is:issue created:>=2026-12-04 property order` → `total_count=0`（2026-12-05，见第 1 节）。
- **含义：** 这个机制没有任何社区陈述作旁证。它的依据只有两处——契约与源码本身：

| 依据 | 位置 | 内容 |
|---|---|---|
| 契约（VERIFIED） | `native/mpv/include/mpv/client.h:127-129` | async 调用可与其它同步、异步调用任意重排；要有保证的次序，必须等 async 调用报告完成 |
| 源码（VERIFIED） | `native/mpv/misc/dispatch.c:283-286` | `mp_dispatch_queue_process` 每轮循环先判断 `lock_requests`，之后才轮到 `queue->head` |
| 源码（VERIFIED） | `native/mpv/misc/dispatch.c:373`、`:389-395` | `mp_dispatch_lock` 登记锁请求后只等 core 进入处理循环且未持有锁，随即取得锁 |
| 源码（VERIFIED） | `native/mpv/player/client.c:1073-1078`、`:1086-1095` | 同步调用走 `run_locked`（`:1075` `mp_dispatch_lock`）；异步调用走 `run_async`（`:1093` `mp_dispatch_enqueue`） |

因此台账与后续计划引用这个机制时，只能引上述位置，不得写成「上游 issue 已报告」。

## 5. 对账结论

### 5.1 逐条分类合计（18 条）

| 分类 | 条数 | 编号 |
|---|---|---|
| 一致 | 5 | #1253、#3267、#7339、#9385、#10082 |
| 解释差异 | 3 | #4089、#15253、PR #18267 |
| 相关但方向相反 | 1 | #15307 |
| 平台相关次序的先例 | 1 | #7122 |
| 无关（已排除） | 3 | #6162、PR #15471、PR #17305 |
| 只作一般信号（runner 性能） | 5 | runner-images #12545、#13358、#14181、#13302、#13349 |

**没有任何一条社区陈述与 `misc/dispatch.c` / `player/client.c` 的证据矛盾。**

### 5.2 相邻但不同的机制（逐条写明差异）

| 编号 | 它说的是 | 本阶段的机制 | 差异 |
|---|---|---|---|
| #4089 | 命令被接受后，其效果（per-file 选项）在装载时才生效 | 同步读在已排队的 async 写入之前被服务 | 前者是「效果延迟」，后者是「读插队」；共同点只是「被接受 ≠ 已生效」（`packages/mpv_kit/lib/src/player/player.dart:797-799`、`native/mpv/misc/dispatch.c:283-286`） |
| #15253 | 命令回复与属性变更事件的相对次序不固定 | 同步读与排队命令的相对次序不固定 | 前者是两类事件之间（`native/mpv/player/client.c:1194-1211` 对 `native/mpv/player/playloop.c:54-64`），后者是调用之间（`native/mpv/misc/dispatch.c:283-286`）；方向相同——只有「等完成」才有次序（`native/mpv/include/mpv/client.h:127-129`） |
| #15307 | 读到的事件与实时属性值不原子（读落后于事件） | 读超前于排队写入 | 方向相反；两者都源于「属性值每轮重读、不与事件原子」（`native/mpv/player/client.c:1683-1765`） |

### 5.3 印证产品侧风险的两条

- **#10082（CLAIMED）** 与源码一致（VERIFIED `packages/mpv_kit/lib/src/player/player.dart:1062-1128`、`native/mpv/player/command.c:6648-6668`）：`removeById` 的「同步解析下标 + 按下标删除」正是上游确认有竞态的模式。
- **PR #18267（CLAIMED）** 指明方向：上游打算在命令层解决，但 2026-12-05 复核仍是 `state=open`、`merged_at=null`，不在 0.42.0 里。

### 5.4 与本仓库既有表述的对账

- `packages/mpv_kit/test/playlist_test.dart:596-597` 的注释假设 dispatch 队列对同步读也是 FIFO。VERIFIED `native/mpv/misc/dispatch.c:283-286` 表明这对 `mp_dispatch_lock` 请求不成立：core 每轮先让锁请求通过，再取队列头。该假设与源码证据不符，由 FLKE-01 处理（删除该注释并改引真实调度次序）。
- 两条同步路径的第一读都是 `mpv.tryGetProperty`（VERIFIED `packages/mpv_kit/lib/src/player/player.dart:1783-1790`、`:1769-1775`），即走 `mpv_get_property` → `run_locked`（VERIFIED `native/mpv/player/client.c:1485-1503`、`:1073-1078`）。

### 5.5 上游现状（2026-12-05）

- `misc/dispatch.c` 在上游 master 上的最新提交仍是 `1c49cfdb97`（非功能性），其后没有新提交；`player/client.c` 自 2026-12-04 起没有改动（第 1 节补充核对）。
- 所以「先服务锁请求」的行为没有变，**不存在等上游修复的选项**；FLKE-04 的处置只能在 Dart 侧做同序读（async 读与 async 命令同队列、先进先出：VERIFIED `native/mpv/player/client.c:1086-1095`、`native/mpv/misc/dispatch.c:142-147`）。

### 5.6 执行时逐行复核的源码锚点

计划与研究引用的位置在 2026-12-05 的 vendored 树上逐行复核，**全部成立、行号无出入**，后续计划引用的位置不需要调整。

| 锚点 | 读到的内容 | 与计划 / 研究所引 |
|---|---|---|
| `native/mpv/misc/dispatch.c:283-286` | `if (queue->lock_requests)` → `mp_cond_wait`，之后才是 `else if (queue->head)` | 一致 |
| `native/mpv/misc/dispatch.c:297`、`:300`、`:304`、`:306`、`:312-314` | 执行 item 前 `locked = true`，执行 `item->fn`，结束后 `locked = false` 并 broadcast；空闲时停在 `mp_cond_timedwait_until` | 一致 |
| `native/mpv/misc/dispatch.c:373`、`:389`、`:395` | `lock_requests += 1`；只等 `!in_process || locked`；`locked = true` | 一致 |
| `native/mpv/misc/dispatch.c:142-147`、`:151` | 新 item 追加到 `tail`，随后 `mp_cond_broadcast`（async 之间先进先出） | 一致 |
| `native/mpv/include/mpv/client.h:127-129` | 任意重排契约 | 一致 |
| `native/mpv/player/client.c:1073-1078` | `run_locked`：`mp_dispatch_lock` → 执行 → `mp_dispatch_unlock` | 一致 |
| `native/mpv/player/client.c:1086-1095` | `run_async`：`reserve_reply` 后 `mp_dispatch_enqueue`（`:1093`） | 一致 |
| `native/mpv/player/client.c:1485-1503`、`:1519-1536` | `mpv_get_property` 走 `run_locked`（`:1501`）；`mpv_get_property_async` 走 `run_async`（`:1535`） | 一致 |
| `native/mpv/player/client.c:284` | `int num_events = 1000;`（事件环 1000 槽） | 一致 |
| `native/mpv/player/client.c:715-726` | `reserve_reply`：每个 async 请求预留一个回复槽，环满返回 `MPV_ERROR_EVENT_QUEUE_FULL` | 一致 |

## 6. 对本阶段的约束

由以上对照得到、31-02..31-05 都要遵守的三条约束（每条都有 VERIFIED 依据）：

1. **不断言属性事件的个数或相对次序。** 通知每轮重读比较、可合并，未变化不发事件（`native/mpv/player/client.c:1683-1765`）；属性变更事件只在事件环排空后生成（`native/mpv/player/client.c:956-958`）；命令回复在 item 内入队（`native/mpv/player/client.c:1194-1211`），与属性事件不原子。只断言最终状态与不变量。
2. **屏障后只读实时列表，不读 Dart 缓存。** Dart 缓存只由属性事件监听更新（`packages/mpv_kit/lib/src/player/player.dart:1433-1437`）；「回复已到」只保证 core 状态。缓存只能经等待收敛，或经 `removeById` 返回前的 `_reconcileFromLive()`（`packages/mpv_kit/lib/src/player/player.dart:1817`、`:1842-1862`）。动态佐证见 31-RESEARCH.md §2.4 探针 X / Y（本次未重跑）。
3. **按 id 删除的竞态在 0.42.0 命令层无解。** `playlist-remove` 只按下标取条目（`native/mpv/player/command.c:6653-6654`）；同步读走锁请求、不等队列排空（`native/mpv/misc/dispatch.c:283-286`、`:373-395`）；契约只承诺「等完成才有次序」（`native/mpv/include/mpv/client.h:127-129`）。唯一同序路径是 async（`native/mpv/player/client.c:1086-1095`）。

另有一条对探针设计的数值约束：事件环只有 1000 槽、每个 async 请求预留一个回复槽（`native/mpv/player/client.c:284`、`:715-726`），occupier 条数不得超过 500。

**范围声明：** 本台账只记录「检索完成并记录日期；结论与源码证据一致或解释差异」。社区陈述全部保持 CLAIMED，结论只以 `misc/dispatch.c`、`player/client.c`、`include/mpv/client.h` 的源码证据为准。
