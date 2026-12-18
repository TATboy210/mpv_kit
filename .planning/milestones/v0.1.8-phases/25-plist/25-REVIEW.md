---
phase: 25-plist
reviewed: 2026-12-01T00:00:00Z
depth: deep
files_reviewed: 8
files_reviewed_list:
  - packages/mpv_kit/lib/src/player/player.dart
  - packages/mpv_kit/lib/src/player/models.dart
  - packages/mpv_kit/test/playlist_test.dart
  - packages/mpv_kit/test/models_test.dart
  - packages/mpv_kit/test/api_freeze_test.dart
  - packages/mpv_kit/README.md
  - docs/MIGRATING_FROM_MEDIA_KIT.md
  - packages/mpv_kit/CHANGELOG.md
findings:
  critical: 0
  warning: 2
  info: 3
  total: 5
  necessity: 0
status: issues_found
---

# Phase 25: Code Review Report (PLIST 播放列表 API)

**Reviewed:** 2026-12-01
**Depth:** deep
**Files Reviewed:** 8
**Status:** issues_found

## Summary

对 `1b4a689..HEAD`（25-01 的 276256b / bb571d4 / 1b4a689 + 25-02 的 af0c09f / 212f776 / bb13cb5）做了全文精读，并把每条计划契约对照仓库内 vendor 的 mpv 源码（`native/mpv`，0.43-dev 快照）逐一验证：

- **mpv 唯一权威、Dart 只持投影**：成立。Dart 侧仅存 `_prevPlaylist`（上一帧全量快照，整体替换，`player.dart:553`）、`_prevCurrentPos`/`_prevPlayingPos`、`_activePlayingEntryId`、`_lastEndReason`，无任何权威播放列表副本；`_emitPlaylistSnapshotDiff`（`player.dart:1569-1579`）每次整体替换基线后再发事件。
- **ShutdownEvent 顺序契约**：成立。`player.dart:1545-1558` 先重置 `_prevPlaylist/_prevCurrentPos/_prevPlayingPos` 基线再 `s._reset()`；sync 广播控制器下重置监听器（`_emitPlaylistSnapshotDiff` 等）看到的 diff 为空，不会产生关机瞬间伪事件。
- **命令形态**：成立。代码只使用 `insert-at` / `insert-at+play` / `insert-next` / `insert-next+play` / `append+play`；对 `player.dart` grep `append-play|insert-prev|insert-next-play|insert-at-play` 零命中（vendor 文档 `DOCS/man/input.rst:575-583` 明确这些连字符拼写是 0.42 前的弃用形式；`insert-prev` 标志在 mpv 中不存在，`insertPrevious` 用钳位后的 `insert-at` 实现，符合契约）。
- **`insertPrevious` 钳位**：成立（`player.dart:968-977`）；vendor `command.c:3632-3651` 证实 `playlist-current-pos` 在无 cursor 时返回 -1、SET 仅移动 `pl->current` 不触发播放。
- **双状态区分**：成立。`playlist-current-pos` 与 `playlist-playing-pos` 在 vendor `command.c:3632-3680` 分别读 `pl->current` 与 `mpctx->playing`，是真实不同的两个状态；CurrentChanged/PlayingChanged 各自绑定正确。
- **duration 诚实 null**：成立。vendor `command.c:3721-3734`（`do_playlist_entry`）的 playlist/N 节点键只有 filename/current/playing/title/id/playlist-path，确无 duration 键；`fromNode` 不从 `Player.duration` 伪造。
- **`applyPlaylistMoveForTesting` 悖论模型**：与 vendor `common/playlist.c:144-163` 逐行核对一致（先按目标条目位置插入、再按 `from >= target ? from+1 : from` 删除；`to` 越界/负值时 mpv 以 NULL target 落到表尾，模型钳位到 `length` 完全一致；`entry == at` 时 mpv no-op，模型 `from == targetIndex` 返回副本一致）。
- **API 只增不破**：`api_freeze_test.dart` 在全套件中通过（含两个新 seam）；全部新公共符号均有 `///` dartdoc；CHANGELOG `## 0.1.8` 列全符号（备注：`packages/mpv_kit/pubspec.yaml` 仍为 0.1.7——与本项目"版本号由独立 release 提交提升（见 23c49f7）"的既有流程一致，仅作观察，不计入发现）。
- **异步排序契约**：`open`/`insertAt`/`insertNext`/`insertPrevious`/`appendPlay`/`move` 的 dartdoc 与 README"Async ordering contract"一致声明"mpv 接受命令时 resolve"；`removeById` 明确为例外（后验完成后才 resolve）。
- **id 不透明、实例作用域**：vendor `common/playlist.c:86` 证实 id 为每核单调计数器（`++pl->id_alloc`，从 1 起、核内不复用）——`removeById` 的核内后验可靠，跨实例数值可能碰撞，dartdoc/README/CHANGELOG 均已警示。

**实测门禁（本机复跑，pinned v0.1.6-pre / libmpv 0.42.0）**：`dart analyze --fatal-infos lib test` 零告警；`models_test.dart` 56/56；`playlist_test.dart` 25/25 且连续 3 次稳定；全套件 216 passed / 2 skipped / 0 failed。

结构性的确认（non-findings）：`_playlistEvents` 为异步广播控制器，所有 `add` 路径均有 `isClosed` 守卫（`player.dart:1575/1585/1602/1485/1523`）；`tryGetProperty` 仅吞 `propertyUnavailable/propertyNotFound`（`mpv.dart:463-476`），dispose 的 StateError 按既有生命周期契约向上传播，与 removeById 文档一致。 necessity 评估（已读 rubric）：所有防御均针对真实 mpv 并发状态或跨信任边界（mpv node）的外部数据，无不必要的"不可能状态守卫"，`necessity: 0`。

## Warnings

### WR-01: removeById「绝不删错条目」的绝对化契约存在不可消除的 TOCTOU 残窗（文档过度承诺）

**File:** `packages/mpv_kit/lib/src/player/player.dart:1040-1042`（dartdoc），对照 `player.dart:1069`（命令前校验）与 `player.dart:1761`（命令执行）；`packages/mpv_kit/README.md:96-97`；`packages/mpv_kit/CHANGELOG.md:15-16`
**Category:** correctness/documentation

**Issue:** 三处公共文档把 removeById 的保证写成绝对："never throw and never remove the wrong entry"。机制层面 mpv 0.42 不存在按 id 删除的命令（vendor `command.c:7939-7941` 只有 `index`/`current` 形式），因此"校验 playlist/<index>/id → 发命令"之间存在固有的 TOCTOU 窗口：在 `_tryReadPlaylistId(index)`（`player.dart:1069`）返回之后、核心线程执行 `playlist-remove <index>`（`player.dart:1761`）之前，核心可处理一次 `transfer_playlist`（vendor `loadfile.c:1199-1211`，redirect 用展开条目原地替换当前条目）或另一客户端的 `stop`（vendor `misc.c:369` 清空列表），使该 index 指向无辜条目。后验（`player.dart:1771-1774`）只检查目标 id 是否消失：在 stop 竞态交错中目标 id 确实已消失，本次调用返回 `true`，但本次命令删除的是错误条目——这正是文档声称不可能发生的结果。"绝不抛错 / benign reconcile / 有界重试"三条均成立且经测试证实；唯独"绝不删错"一条按现有机制不可证明。竞态窗口为单次核心派发跳，概率极低，但写进冻结公共 API 的文档就必须可证明。

**Fix:** 收敛措辞而非机制（机制已是 mpv 允许的最优）。在 dartdoc/README/CHANGELOG 中改为："mpv 只有按 index 的删除命令，命令前二次校验把竞态窗口压缩到一次核心派发跳；若 redirect/stop 恰落在该窗口内，命令仍可能删除位移后占据该 index 的条目——投影最终必然收敛，但不应把『绝不删错』当作绝对保证"。可选增强：利用已有的 `first`/`after` 两份快照按 id 集合做差，发现"目标之外还有 id 消失"时（redirect 交错中目标仍在列表 → 本就会返回 false）把该情形在 dartdoc 中注明可检测；对 stop 交错（目标也消失）只能靠措辞兜底。

### WR-02: CurrentChanged/PlayingChanged 的 `playlistEntryId` 在投影滞后时可能是"曾位于该索引"的旧条目，与字段文档"位于该索引的条目 id"不符

**File:** `packages/mpv_kit/lib/src/player/player.dart:1590`（CurrentChanged 按 `playlist.value` 旧快照取 id）、`player.dart:1599-1601`（PlayingChanged 回退到 `_activePlayingEntryId`）、`player.dart:1524-1531`（redirect backfill：`index: -1` 却携带已消失 m3u 条目的 id）；字段文档 `packages/mpv_kit/lib/src/player/models.dart:336-339`、`models.dart:380-381`
**Category:** correctness/documentation

**Issue:** 已知实测事实（测试注释 `playlist_test.dart:662-663` 亦承认）：mpv 对 `playlist-pos` / `playlist-playing-pos` 的属性通知可能先于 `playlist` 节点通知到达（命令应答也可能晚于属性通知被核心消费）。此时 `_playlistEntryIdAt(playlist.value, index)` 用的是**滞后的旧快照**——若恰逢 redirect 位移索引，事件会把"原先位于该索引的条目 id"当作新索引的 `playlistEntryId` 发出；redirect backfill 事件则给出 `index: -1` + 非 null id，而 `models.dart:380-381` 写明该字段是"id of the entry at [index], null when unknown"（索引 -1 处并无条目）。索引本身正确、id 是尽力关联，但这个将在 Phase 28 冻结发布的新 API，其字段契约没有标注"可能短暂反映旧快照/回退关联"的语义，消费者用 id 做跨事件关联时会错认条目且无法分辨。

**Fix:** 在 `MpvPlaylistCurrentChanged.playlistEntryId` 与 `MpvPlaylistPlayingChanged.playlistEntryId` 的 dartdoc 中补一句诚实契约："id 是从**最近一次观测到的 playlist 快照**解析的尽力关联值；在 `playlist` 属性仍在途（redirect 位移、合并通知）时可能短暂对应原先位于该索引的条目，backfill 事件（`index == -1`）中的 id 是刚结束条目的关联 id 而非索引处的条目"；README 对应段落补同样提示。如需更强保证，可在 `_onPlaylistPlayingPosChanged` 命中新快照无该索引时显式置 null 而非回退 `_activePlayingEntryId`（权衡：会丢失 start-file 关联信息，二选一需明确决策）。

## Info

### IN-01: 生产 diff 引擎以 `...ForTesting` 命名并标注 `@visibleForTesting`

**File:** `packages/mpv_kit/lib/src/player/player.dart:1628-1632`（`diffPlaylistSnapshotsForTesting` 声明）、`player.dart:1569-1573`（生产调用点 `_emitPlaylistSnapshotDiff`）

**Issue:** `diffPlaylistSnapshotsForTesting` 是 `playlistEvents` 的**生产实现**，却按测试缝隙命名/标注（`applyPlaylistMoveForTesting` 是真测试面向的纯模型，命名合理）。dartdoc 第 1616 行"Pure snapshot diff powering [playlistEvents]"已如实披露生产用途，且该命名沿用本仓库既有 seam 模式（`demuxerQueueBudgetForTesting` 同样被生产调用）并被 `api_freeze_test.dart:34-35` 钉住——判定为有意设计，但对外阅读 0.1.8 公共面的消费者仍可能误以为它只是测试工具、进而误判删改安全性。

**Fix:** 保持现状可接受；最低成本是在该成员 dartdoc 首行补一句"This is the production diff engine for playlistEvents, exposed verbatim for testing"（一句即可，不必改名——改名会漂移 api_freeze 基线）。

### IN-02: 跨实例 id 测试用条件分支包裹核心断言，存在将来被静默跳过的陷阱

**File:** `packages/mpv_kit/test/playlist_test.dart:432`

**Issue:** `if (p2List.first.id != staleId) { ...全部断言... }`——mpv 的 id 是每核从 1 起的单调计数（vendor `common/playlist.c:86`）。当前配置（p1 两条目 → staleId=2；p2 一条目 → id=1）使分支恒真、断言必跑；但将来任何把 p1 改成单条目的编辑会让 `staleId == p2 首条目 id` 恒成立，整段"外来 id 不得删错"断言被静默跳过而测试仍显示通过。

**Fix:** 把前提改成显式断言而非静默跳过：例如给 p1 追加占位条目使 `staleId` 恒大于 p2 的最大可能 id，或将条件改为 `expect(p2List.first.id, isNot(staleId), reason: ...)` 前置失败，保证断言永远被执行。

### IN-03: playlist-move 真机对照漏测 `to == length`（移到表尾）这一最难用例

**File:** `packages/mpv_kit/test/playlist_test.dart:812-815`

**Issue:** 真机交叉验证只跑了 `move(0,2)`、`move(0,1)`、`move(2,0)`；`move(0, 4)`（`to == length` 表尾情形，mpv 侧走 `e2 == NULL → 追加表尾` 的独立分支，vendor `common/playlist.c:153`）只在纯模型单测（`models_test.dart:1046-1059`）覆盖，从未对照过真实 mpv。这正是 dartdoc/README 反复强调、最容易用错的分支。

**Fix:** 在 `expectMove` 序列中补一行 `await expectMove(0, 4);`（套件已有 `_pollUntil` 稳定模式，成本一行）。

---

_Reviewed: 2026-12-01_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_
