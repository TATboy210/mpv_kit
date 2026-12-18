---
phase: 25-plist
verified: 2026-12-01T13:17:34Z
status: passed
score: 12/12 must-haves verified
covered_files:
  - .planning/phases/25-plist/25-01-PLAN.md
  - .planning/phases/25-plist/25-01-SUMMARY.md
  - .planning/phases/25-plist/25-02-PLAN.md
  - .planning/phases/25-plist/25-02-SUMMARY.md
  - docs/MIGRATING_FROM_MEDIA_KIT.md
  - packages/mpv_kit/CHANGELOG.md
  - packages/mpv_kit/README.md
  - packages/mpv_kit/lib/src/player/models.dart
  - packages/mpv_kit/lib/src/player/player.dart
  - packages/mpv_kit/test/api_freeze_test.dart
  - packages/mpv_kit/test/models_test.dart
  - packages/mpv_kit/test/playlist_test.dart
covered_digest: "v4:sha256:dab91d7f992d7036ecac60dee02d555f82887f2eecb62add218c1fab70c2c8be"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 25: PLIST 播放列表 验证报告

**Phase Goal:** 应用能以 typed、只增不破的高层 API 管理播放列表：边看边加片不打断当前播放、按编号安全删片、跳转导航、条目信息补齐、语义文档补全；mpv 始终是播放状态的唯一权威，Dart 只持投影与意图，从不持权威副本。
**Verified:** 2026-12-01T13:17:34Z
**Status:** passed
**Re-verification:** No — initial verification
**验证者独立声明:** 本报告不采信任何 SUMMARY 文字叙述。全部证据由验证者本人在本机独立重新推导：两套 libmpv 环境的测试由验证者亲自运行（82/82 × 2）、静态分析亲自运行（零告警）、覆盖率亲自计算（94.0%）、静态门禁亲自 grep、实现代码逐段通读、文档全文审阅。被测工作树与 HEAD `639bfa4` 在全部 8 个实现文件上完全一致（`git status --porcelain` 为空），即所测即所交。

## Goal Achievement

### Observable Truths

| # | Truth（合并 ROADMAP SC1-SC5 与两份 PLAN must_haves） | Status | Evidence |
| --- | --- | --- | --- |
| 1 | SC1/PLIST-01：insertAt/insertNext/insertPrevious 默认不播、边看边加片不打断当前播放；+play 语义逐方法经真实 libmpv 验证；appendPlay 空闲立即播 / 播放中仅追加 | ✓ VERIFIED | 验证者亲跑：裸环境（host DLL 0.41.0-689）与钉定环境（v0.1.6-pre 真 2.6 dylib）`dart test test/playlist_test.dart test/models_test.dart test/api_freeze_test.dart` 各 82/82 全绿；PLIST-01 组含逐方法 +play 用例（`insertAt(play:true)`/`insertNext(play:true)`/`insertPrevious(play:true)` 启播、`appendPlay` 空/非空空闲双场景、播放中追加不中断、dispose 后 StateError） |
| 2 | SC1 边缘索引：insertAt 负/越界索引按 mpv 规范追加末尾；insertPrevious 将 cur=-1 钳制到 0 | ✓ VERIFIED | player.dart:968-977 `final target = cur == null \|\| cur < 0 ? 0 : cur;` + playlist_test.dart:143-149（负索引/越界追加注释与断言）；实现经真实 libmpv 全绿 |
| 3 | SC2/PLIST-03：removeById 删除前实时 id→index 解析 + `playlist/$idx/id` 二次校验 + 删除后重读校验 + 全量 reconcile；四类 mpv 并发变更（eof 前进、end-file(redirect)、autocreate-playlist、coalesced 事件）与过期/跨实例 id 均 benign 返回 false，绝不抛错绝不删错；id-set collateral detection（`_playlistRemoveIndex` + `_livePlaylistIds`）落地；最多单次有界重试 | ✓ VERIFIED | player.dart:1062-1128 执行流 + :1750-1816 辅助（collateral 检测 player.dart:1801-1808 逐行核实）；四类竞态测试 + 基础组 + dispose StateError 共 12 个用例两环境全绿；dartdoc/README/CHANGELOG 均诚实披露 TOCTOU dispatch-hop 窗口（WR-01 修复后措辞） |
| 4 | SC2/PL-5：playlist-move 悖论语义有纯函数单测（前进落在 index2-1、相邻前进空操作、to==length 移末尾、后退落在 index2、相邻后退互换、围绕 current、RangeError 边界）+ 真实 libmpv 对照 | ✓ VERIFIED | models_test.dart `Player.applyPlaylistMoveForTesting (playlist-move paradox)` 组（14 处引用）+ 真机对照测试 `mpv actual order matches applyPlaylistMoveForTesting exactly`（含 `move(0, 4)` 末尾分支，IN-03 修复）两环境全绿；纯函数实现 player.dart:1725-1740 与 vendored 语义一致 |
| 5 | SC3：playlistEvents 双状态真实区分 `playlist-current-pos`（MpvPlaylistCurrentChanged）与 `playlist-playing-pos`（MpvPlaylistPlayingChanged，关联 StartFile/EndFile 携带 EndFileReason 含 redirect backfill）；dispose 正常关闭两条流；ShutdownEvent 先重置投影基线再重置状态 | ✓ VERIFIED | player.dart:246-251（`playlist-playing-pos` 经 `_bind`）、:292-294（三流订阅）、:1495-1550（StartFile/EndFile 关联 + redirect backfill）、:1563-1576（ShutdownEvent 先基线后状态）；SC3 组 5 个真机用例全绿——含关键用例「写 `playlist-current-pos` 只发 CurrentChanged 而 playlistPlayingIndex 保持不动」 |
| 6 | SC3：异步排序契约（接受时 resolve 非生效时）写入文档；playlistEntryId 记为不透明、实例作用域、best-effort 语义（WR-02 修复后措辞，含 redirect backfill `index == -1` 形态） | ✓ VERIFIED | models.dart:337-347 与 :388-400 best-effort dartdoc；player.dart:930-931/984-986/1020-1021/1058-1061 各方法 dartdoc 明示接受时 resolve；README 双状态段落携带同样告诫；MpvPlaylistEntry.id dartdoc 声明实例作用域不得持久化 |
| 7 | SC4/PLIST-04：MpvPlaylistEntry 新增 isCurrent/playing/duration 且属性缺失时诚实为空、绝不编造（真机上 duration==null 即使 Player.duration>0）；既有构造参数与字段含义零变更；值相等 ==/hashCode/toString | ✓ VERIFIED | models.dart:104-196 逐行核实（`_nonNegativeDuration` 只解析节点显式携带值；isCurrent => current 别名；既有 4 参数构造不变）；真机用例「populates title, isCurrent, playing, and id while keeping duration honestly null even when Player.duration is non-zero」两环境全绿 |
| 8 | SC4 边缘：异常/残缺 mpv 节点解析绝不抛错（缺失字段、类型错误、NaN/Inf/负秒数、1e305 溢出均回落 null/false） | ✓ VERIFIED | models.dart:769-797（int64 双界 `_minInt64Double`/`_maxInt64Double` + 乘后 isFinite 检查）；models_test.dart MpvPlaylistEntry 组覆盖 NaN/Inf/-5.0/字符串/1e305 全部通过 |
| 9 | SC4/PLIST-02：open() 单文件 D-01 显式决策——保持 replace、默认不自动建本地列表、经既有 `options: {'autocreate-playlist': 'same'}` 自助启用、不新增独立参数的理由记录在 dartdoc 与 README | ✓ VERIFIED | player.dart:783-799 dartdoc（D-01 决策 + 不暴露理由 + 异步契约）；README Playlist 首段；真机用例「open replaces the playlist and never auto-scans sibling files」全绿 |
| 10 | SC5/PLIST-05：文档补全——playlist-move 悖论语义、openPlaylist([m3uPath]) 自动展开 vs loadlist、HLS .m3u8 单条目、UTF-8 与 custom:// 相对路径、loop/shuffle 三概念映射表、unshufflePlaylist 单次还原语义 | ✓ VERIFIED | README `## Playlist` 全文审阅（悖论表 5 行、m3u/loadlist/HLS/UTF-8/custom:// 段、三概念表、unshuffle 单步还原说明、异步契约段）；MIGRATING_FROM_MEDIA_KIT.md 映射行 :28-36 + 语义段 :38-56 + 三概念表 :58-70，全文语义与已验证实现一致；grep 门禁全过（0.1.8=1、Playlist=1、autocreate=2、unshuffle=2、playlist-move=2、player.dart autocreate=3） |
| 11 | SC5：API-freeze 既有签名零变化（`git diff` 证实纯追加：baseline +7 成员、seams +2，零删改）；新增符号全有 `///` 文档与 CHANGELOG `## 0.1.8` 条目列全所有符号 | ✓ VERIFIED | api_freeze_test.dart diff 仅 9 行纯插入（appendPlay/insertAt/insertNext/insertPrevious/playlistEvents/playlistPlayingIndex/removeById + 2 seams）；反射测试两环境通过（baseline ∪ seams == 反射面精确匹配）；CHANGELOG 0.1.8 全文审阅——列出全部 7 个 Player 新成员 + 6 个事件类 + 3 个 entry 字段 + D-01 决策 + duration 诚实为 null 行为 |
| 12 | 收口门禁：dart analyze --fatal-infos 零告警；mpv_kit 全套件通过且行覆盖率 >= 80% | ✓ VERIFIED | 验证者亲跑 `dart analyze --fatal-infos` → No issues found；钉定环境全套件 `dart test --coverage-path` → 216 passed / 2 default-skipped / 0 failed，行覆盖率 **94.0% (1535/1633)** 独立 awk 计算 ≥ 80% 通过 |

**Score:** 12/12 truths verified (0 present, behavior-unverified)

### Behavioral Spot-Checks

行为依赖型真值（状态转换/竞态/生命周期不变量）全部有通过的行为测试作为证据——以下均为验证者本人运行的命令，非 SUMMARY 转述。

| Behavior | Command | Result | Status |
| --- | --- | --- | --- |
| SC1-SC5 目标套件（裸 host DLL 0.41.0-689） | `dart test test/playlist_test.dart test/models_test.dart test/api_freeze_test.dart` | 82/82 passed, 0 skipped | ✓ PASS |
| SC1-SC5 目标套件（钉定 v0.1.6-pre 真 2.6 dylib，PATH + MPV_KIT_LIBMPV_PATH 双设） | 同上（带环境变量前缀） | 82/82 passed, 0 skipped | ✓ PASS |
| mpv_kit 全套件（钉定 dylib） | `dart test --coverage-path=coverage/lcov.info` | 216 passed, 2 default-skipped, 0 failed | ✓ PASS |
| 80% 行覆盖率门禁 | `awk -F: '/^LF:/…' coverage/lcov.info` | 94.0% (1535/1633) | ✓ PASS |
| 静态分析零告警 | `dart analyze --fatal-infos` | No issues found | ✓ PASS |
| 静态门禁：非注释代码 4 方法计数 | `grep -v '^\s*//' player.dart \| grep -Ec '\b(insertAt\|insertNext\|insertPrevious\|appendPlay)\('` | 4 (>=4) | ✓ PASS |
| 静态门禁：弃用标志零出现（player.dart + 全部测试） | `grep -E '(append-play\|insert-prev\|insert-next-play\|insert-at-play)'` | 0 matches | ✓ PASS |

### Probe Execution

无阶段声明的 `scripts/*/tests/probe-*.sh`；本阶段验证载体即 dart test 真实 libmpv 套件（已在上表执行）。SKIPPED (no probe files declared)。

### Required Artifacts

13/13 artifacts 全部存在、非 stub、已接线（gsd-tools verify.artifacts：25-01 5/5、25-02 8/8，all_passed=true）。

| Artifact | Expected | Status | Details |
| --- | --- | --- | --- |
| `packages/mpv_kit/lib/src/player/player.dart` | insert 四方法 + removeById/playlistPlayingIndex/playlistEvents + 缝隙 + dartdoc | ✓ VERIFIED | 逐段通读核实； WIRED（barrel 导出、api_freeze 反射命中、测试全用） |
| `packages/mpv_kit/lib/src/player/models.dart` | MpvPlaylistEvent 密封层次 6 子类 + MpvPlaylistEntry 扩展 | ✓ VERIFIED | sealed class + 6 final class 值相等齐全；WIRED |
| `packages/mpv_kit/test/playlist_test.dart` | 25 个真机测试（PLIST-01/02/03/04/05/SC3 全组） | ✓ VERIFIED | 两环境 25/25；0 skipped |
| `packages/mpv_kit/test/models_test.dart` | 事件值语义 + 快照 diff + move 悖论单测组 | ✓ VERIFIED | 3 个新组存在且全绿 |
| `packages/mpv_kit/test/api_freeze_test.dart` | 纯追加 7 成员 + 2 seams | ✓ VERIFIED | git diff 纯插入证实；反射通过 |
| `packages/mpv_kit/README.md` | `## Playlist` 完整语义节 | ✓ VERIFIED | 全文审阅，内容与实现一致 |
| `docs/MIGRATING_FROM_MEDIA_KIT.md` | playlist 行 + 悖论 + 三概念表 | ✓ VERIFIED | :28-70 核实 |
| `packages/mpv_kit/CHANGELOG.md` | `## 0.1.8` 列全符号 | ✓ VERIFIED | 全文审阅 |

### Key Link Verification

gsd-tools verify.key-links：25-01 3/3、25-02 3/3，all_verified=true。

| From | To | Via | Status | Details |
| --- | --- | --- | --- | --- |
| player.dart | core/mpv.dart | `commandAsync(['loadfile', ...])` + `tryGetProperty('playlist-current-pos')` | ✓ WIRED | Pattern found in source（player.dart:932-988, 969） |
| player.dart | player/models.dart | `_bind('playlist', ...)` 经 MpvPlaylistEntry.fromNode | ✓ WIRED | player.dart:242-245 + models.dart:122 |
| test/playlist_test.dart | lib/mpv_kit.dart | 公共 barrel 导入 | ✓ WIRED | Pattern found in source |
| player.dart | player/models.dart | playlistEvents 产出 6 类 MpvPlaylistEvent | ✓ WIRED | player.dart:1587-1597 + models.dart:206-424 |
| player.dart | core/events.dart | StartFile/EndFile 关联到 PlayingChanged | ✓ WIRED | player.dart:1495-1550 |
| player.dart | core/mpv.dart | removeById 读 playlist / playlist/$idx/id + playlist-remove | ✓ WIRED | player.dart:1750-1787 |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| --- | --- | --- | --- | --- |
| playlist / playlistIndex / playlistPlayingIndex | mpv 属性节点 | `mpv.observeProperty` 实时绑定（:242-251） | 是——真实 libmpv 快照 | ✓ FLOWING |
| playlistEvents | 全量快照 diff | `_emitPlaylistSnapshotDiff`（:1587-1597）逐帧整体替换基线 | 是——无本地增量维护 | ✓ FLOWING |
| MpvPlaylistEntry.duration | mpv playlist/N 节点 | `_nonNegativeDuration(m['duration'])` | 是——真机节点无该键时诚实 null（有真机断言） | ✓ FLOWING |
| removeById 结果 | 实时 playlist 快照 | `_readLivePlaylistSnapshot()` 每次 `tryGetProperty('playlist')` | 是——绝不基于 Dart 缓存删除 | ✓ FLOWING |

「mpv 唯一权威、Dart 不持权威副本」禁令经代码级核实：`_prevPlaylist` 仅作 diff 基线且 `List.unmodifiable` 整体替换（:549-553, :1592），removeById 任何路径都先读实时快照，无任何增量就地修改。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| --- | --- | --- | --- | --- |
| PLIST-01 | 25-01 | 边看边加片四方法 +play 语义正确 | ✓ SATISFIED | Truth 1/2；真机逐方法测试全绿 |
| PLIST-02 | 25-02 | open() 行为显式决策 + 文档（含不暴露理由） | ✓ SATISFIED | Truth 9/10；dartdoc/README/真机用例 |
| PLIST-03 | 25-02 | removeById id→index + 删后校验 + reconcile 防删错 | ✓ SATISFIED | Truth 3/4；四类竞态真机全绿 + collateral 检测 |
| PLIST-04 | 25-01 | MpvPlaylistEntry title/duration/isCurrent 诚实为空 | ✓ SATISFIED | Truth 7/8；真机 + 单测 |
| PLIST-05 | 25-02 | 文档补全（move 悖论/m3u/loop-shuffle 映射/unshuffle） | ✓ SATISFIED | Truth 6/10/11；README/MIGRATING/dartdoc/CHANGELOG |

无孤儿需求：REQUIREMENTS.md Traceability 将 Phase 25 恰好映射到 PLIST-01..05，与两份 PLAN frontmatter 的 requirements 并集完全一致，无未认领条目。

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| --- | --- | --- | --- | --- |
| （无） | — | — | — | 8 个改动文件 debt marker（TBD/FIXME/XXX）0 处；placeholder/coming-soon/not-yet-implemented 0 处；empty-return stub 0 处 |

25-REVIEW-DISPOSITION.md 全部 5 项（WR-01/WR-02 WARNING、IN-01/02/03 INFO）在 639bfa4 落地，验证者逐项核实：WR-01 诚实措辞 + collateral 检测代码（player.dart:1801-1808）、WR-02 best-effort dartdoc（models.dart:337-347, 388-400）+ README 告诫、IN-01 生产引擎 dartdoc 声明（player.dart:1634-1636）、IN-02 无条件断言、IN-03 `move(0, 4)` 真机分支。

### Human Verification Required

无。所有 12 条真值均有验证者独立运行的通过行为测试或可核实的静态证据；25-02 SUMMARY 中唯一 human_judgment 条目（D4 文档对人类读者的可读性/准确性）已由验证者按其请求全文审阅 README `## Playlist` 与 MIGRATING_FROM_MEDIA_KIT.md，全部语义断言与已验证的实现行为一致（悖论表 == applyPlaylistMoveForTesting == 真机对照；TOCTOU 措辞 == dartdoc == collateral 实现；双状态告诫 == CurrentChanged/PlayingChanged 实现），无需升级为人工项。

### Gaps Summary

无缺口。Phase 25 目标完全达成：12/12 真值验证通过、13/13 artifact 实质且接线、6/6 key link 全通、5/5 需求覆盖、零反模式、零弃用命令形式、API-freeze 纯增量、覆盖率 94.0% 超门禁 14 个百分点、两套 libmpv 环境（host 0.41.0-689 与钉定 0.42.0 真 2.6 dylib）全绿。受保护面（`packages/mpv_kit_video`、`native/tests`）零触碰（`git diff 04392c9 -- packages/mpv_kit_video native/tests` 仅有工具自身的 .claude 状态日志，已提交 diff 为空）。

---

_Verified: 2026-12-01T13:17:34Z_
_Verifier: Claude (gsd-verifier)_
