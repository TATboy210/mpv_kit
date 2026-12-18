# Phase 25: PLIST 播放列表 API - Context

**Gathered:** 2026-12-01
**Status:** Ready for planning

<domain>
## Phase Boundary

纯 Dart 增量（packages/mpv_kit/lib/src/player/ 为主，零 native/零 FFI 符号新增）：PLIST-01 边看边加片（insertAt/insertNext/insertPrevious/appendPlay，+play 语义）；PLIST-02 open() 语义显式决策与文档；PLIST-03 removeById（id→index 解析 + 竞态防护）；PLIST-04 MpvPlaylistEntry 补 title/duration/isCurrent；PLIST-05 文档补全（move 悖论/m3u/loop-shuffle 映射/unshuffle）。**mpv 是播放状态唯一权威，Dart 只持投影与意图，从不持权威副本。**（ROADMAP SC1-SC5 含验证要求：真实 libmpv 测试、mpv 并发变更竞态用例、悖论 move 单测、API-freeze 反射零变化 + 新符号全文档 + CHANGELOG。）

</domain>

<decisions>
## Implementation Decisions

### open() 语义
- **D-01: 保持 replace（现状不动）**——`open(path)` 清列表换播单文件；`--autocreate-playlist` 自助用法写入文档（PLIST-02 的"不暴露"理由：autocreate 是 mpv 侧既有选项，下游经既有 options 面即可启用，新增 API 面无增量价值且扩大冻结面）。不选 B（暴露参数：多一个 API 面无增量价值）、否决 C（改默认 = 破坏现有行为） — **Reversibility:** reversible — 未来想暴露只是加一个可选参数

### 其余四项（按里程碑需求阶段已批准定义）
- **D-02:** insert 系列（PLIST-01）、removeById（PLIST-03）、条目元数据（PLIST-04）、文档补全（PLIST-05）按 REQUIREMENTS.md v0.1.8 已批准的定义执行，无追加变更
- **D-03:** 已知技术事实随需求走：mpv `playlist/N` 属性**不含 duration 字段** → PLIST-04 的 duration 预期多数场景诚实为空（仅个别路径可获得），按 PLIST-04 原文"属性缺失时诚实为空、不编造"执行；StateError 口径、playlistEvents 双状态区分（current-pos vs playing-pos）、id 不透明/实例作用域按 ROADMAP SC3/SC5 执行 — **Reversibility:** reversible

### Claude's Discretion
- 新方法的具体签名与放置文件（player.dart vs 独立文件）
- playlistEvents 流的实现机制（快照 diff 的内部结构）
- 竞态测试的 mpv 并发变更注入方式（eof 前进 / end-file redirect / autocreate / coalesced 事件）
- 文档落点（dartdoc 内嵌 vs README 段落）
- 测试与 CI 编排（真实 libmpv 用例的分布）

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

- `.planning/REQUIREMENTS.md` — PLIST-01..05 定义（v0.1.8 节）
- `.planning/ROADMAP.md` §Phase 25 — SC1-SC5（含竞态 reconcile、双状态区分、悖论 move 单测、API-freeze + CHANGELOG 要求）
- `.planning/phases/24-lcyc/24-VERIFICATION.md` — 基线已重验成立的证明（本阶段全部工作落在该基座上）
- `.planning/research/FEATURES.md` — playlist 原语映射（`playlist-play-index` 为正确跳转原语、`playlist-current-pos` 写入"vaguely useful"）、media_kit API 形状
- `.planning/research/ARCHITECTURE.md` — PLIST 集成架构（纯 Dart、零 FFI、现有命令面清点）
- `.planning/research/PITFALLS.md` §PL-1..5 — id 非命令目标、全量快照 diff 防竞态、playlist-move 悖论、autocreate-playlist 决策
- `packages/mpv_kit/lib/src/player/player.dart` — 现有 playlist 面（openPlaylist/next/previous/jump/move/remove/clearPlaylist/shufflePlaylist/loopMode）与 MpvState.stream 机制
- `packages/mpv_kit/lib/src/player/models.dart` — MpvPlaylistEntry/MpvLoopMode 既有模型
- `packages/mpv_kit/test/player_test.dart` — 真实 libmpv 测试先例（本阶段新用例的形态模板）

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `player.dart` 既有 playlist 方法组（:814-860）+ `MpvState` broadcast 流（:22-46）— insert 系列与事件流的宿主
- `MpvPlaylistEntry`（models.dart:104，filename + playlistEntryId）— 元数据扩展的基座
- typed `StartFile/EndFile` 事件（events.dart，playlistEntryId/InsertId/InsertNumEntries）— id 关联既有
- `mpv_command`/`mpv_command_node`/`mpv_command_async` 绑定齐全 — 零新增 FFI 符号
- `player_test.dart` 真实 libmpv 测试基建 — 新用例直接落这里

### Established Patterns
- 全量快照 diff + reconcile（ROADMAP SC2 指定）
- API-freeze 反射测试（新签名需入基线 + CHANGELOG）
- media_kit 命名对齐（MpvLoopMode 既有先例）
- 诚实为空原则（PLIST-04：属性缺失不编造）

### Integration Points
- `loadfile <url> insert-at/insert-next/insert-prev/append-play` 命令（0.42.0 已 vendored，input.rst 有文档）
- `playlist` / `playlist-playing-pos` 属性观察（_bind 机制，player.dart:240-247）
- `--autocreate-playlist` 选项（0.42.0 存在，文档引用即可）

</code_context>

<specifics>
## Specific Ideas

- 用户对播放列表的需求边界在大白话轮已精确圈定（采纳建议：insert 系列 + open 决策 + removeById + 元数据 + 文档；否决 loop-N）
- media_kit 是 Flutter 生态事实标准——API 形状对齐它的既有先例（MpvLoopMode 已然如此）

</specifics>

<deferred>
## Deferred Ideas

### Reviewed Todos (not folded)
- 7 条 v3.0 遗留 todo 再次匹配但全部为渲染域遗留（与播放列表 API 无关）——留 pending

None — discussion stayed within phase scope

</deferred>

---

*Phase: 25-plist*
*Context gathered: 2026-12-01*
