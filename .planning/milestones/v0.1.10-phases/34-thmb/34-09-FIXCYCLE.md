# Phase 34 Fix Cycle 34-09（34-REVIEW.md 修复周期执行报告）

- **Date:** 2026-12-17（会话内时间；提交链见下）
- **Input:** `34-REVIEW.md`（0 C / 3 H / 5 M / 12 L，HEAD 基线 b1ce830）
- **Scope:** H1、H2、H3、M1、M2、M5 六条修复；M3、M4、L1–L12 共 14 条登记不修（`deferred-items.md` 追加小节，带日期逐条指向 34-REVIEW 对应条目）
- **TDD:** 每条修复先 RED 后 GREEN；RED 证据 verbatim 落 `.gsd/tdd-evidence/34-09/`（red-*-run.txt + red-*-record.json，GREEN 对应 green-*.txt）
- **原子提交:** 每条一个 `fix(34-09): <finding-id> <一句话>`，多文件一并列入

## 提交链（b1ce830 → HEAD）

| Commit | Finding | 一句话 |
|--------|---------|--------|
| `c5231af` | M1 | cancel removes the _jobsByKey registration (queued job no longer leaks) |
| `60dd3b1` | M5 | malformed pregenerate items map to seekFailure with parameter-shape detail |
| `a34d5be` | H2 | compat relay worker pins vd-lavc-threads=2 via shared mpvPinnedWorkerOptions |
| `1468fe4` | H3 | wire the D3 (size,mtime) probe into the production cache; invalidation clears the probe memo |
| `9a5ffcd` | H1 | round identity guards after every await (stop included); raced probe faces never memoized |
| `084623e` | M2 | facade dispose/parent-close stops own batches; owned engine cancelAll; injected engine untouched |

## 逐条：finding → 修法 → 提交 → 测试证据

### H1 — superseded round 身份守卫不完整（迟到 stop 杀下一回合 + probe memo 跨源污染）

**修法（thumbnail_engine.dart + thumbnail_compat.dart 同型面一并修）:**
- `MpvWorkerFetchAdapter`：`fetch` 与 `probeDurationMs` 都在入口自增 `_roundSeq`（身份 = 操作序，两条引擎路径同一守卫）；`_probeFile` 返回后先重查 `round != _roundSeq` —— 被超车即返回 typed face（seekFailure + `superseded while probing` detail），**不写 memo、不发主 loadfile**；`_mainLoad` 在 `stop` 前补重查（screenshot 前的既有守卫保留；screenshot await 是真实窗口——大 node 传输）。
- `_CompatRelayWorker` 同型三处：probe 后守卫、memo 写入守卫、relay `stop` 前重查（readAsBytes 是磁盘 IO 窗口）。
- 类文档（library doc + adapter doc + relay doc）「re-checks its identity before issuing any further command」改为与实现一致的准确表述：**每个 await 之后、每条后续命令（screenshot 与 stop 在内）之前重查身份；被超车回合的探测面绝不入 memo**。
- 新增 `@visibleForTesting` 观察口：`MpvWorkerFetchAdapter.probeMemoForTesting`（memo 只读视图）。

**测试（真实 libmpv、事件驱动、零 sleep/轮询）：**
- Test A「a superseded probe never memoizes another source's face」：两个 fetch 在**同一同步块**内先后派发（`loadfile s1` 与 `loadfile s2 replace` 相隔微秒级到达 mpv，s1 载入中止）→ 旧回合的 probe 收敛到**第二回合的 FILE_LOADED**。RED verbatim：`Expected: <640> / Actual: <240> … got: (240, 180, 1000)` —— memo[S1] 拿到了 S2 的 dims，污染面实锤；GREEN：`s1Memo: absent`（被超车回合的探测面整体丢弃）。
- Test B「a superseded main-load round issues no late stop」：4K 源 memo 命中回合（直入主 load）越过守卫后停在 screenshot-raw 的 ~33 MB node 传输窗口内，经 core.events 观察到其 PLAYBACK_RESTART 后再派发第二个 4K 新源回合。RED：第三回合 30 s 超时（迟到 stop 杀掉其 probe 载入，PLAYBACK_RESTART 永不到来）；GREEN：第三回合 110 ms 正常出图、时长有界（`r3Ms: 110`）。
- 诚实披露：Test B 是竞态构造，窗口靠 4K 截图传输（先于 stop）与 4K 首帧解码（后于 stop）拉开；本会话内 1 红 1 绿各一次通过。engine 级 timeout 驱动的同型用例不可达（requestTimeout 对下一回合同样生效，无法断言其成功），adapter 级两条已覆盖被超车/迟到命令两个面。

**提交:** `9a5ffcd`。**状态: fixed: requires human verification**（竞态语义类——Tier 1/2 只证结构与语法，逻辑正确性建议人验复核 Test A/B 的构造假设）。

### H2 — compat relay worker 缺 `vd-lavc-threads=2`

**修法（结构性防漂移优先）:**
- 新文件 `lib/src/thumbnail/worker_options.dart`：单一常量 `mpvPinnedWorkerOptions`（§4 全集 + D2-R1 钉值；D2-R1 完整论证文档随常量迁移）。**不被 barrel 导出**（barrel 按文件清单导出，新文件未列入）→ 零公共 API 面 → api_freeze 不动（本周期逐次验证通过）。
- `MpvWorkerFetchAdapter._workerOptions` 与 `_CompatRelayWorker._workerOptions` 均改为该常量的 const 别名 —— 「两份手抄选项集」这一漂移类别被消除。
- compat 侧失真文档（「the same headless shape the real adapter pins」）改写为如实描述：pre-fix 手抄副本缺 `vd-lavc-threads`，共享常量是结构性修复（引用 D2-R1）。
- 新增最小观察口：`MpvThumbnailCompat.relayWorkerCoreForTesting()`（34-02 起看板缝只增先例；throwaway worker 的真实 `_ensureCore`）。

**测试:** RED = `relayWorkerCoreForTesting` 不存在（compile RED，record 披露）；GREEN = relay core 11 项读回全过（`vd-lavc-threads` 读回 `'2'`，verdict `pinned-relay-core`）。adapter 侧既有 11 项读回回归通过。

**提交:** `a34d5be`。**状态: fixed**（读回断言为确定性验证）。

### H3 — D3 (size, mtime) 失效在生产路径恒关

**修法:**
- 生产接线：引擎构造 cache 时注入 `statFn: thumbnailStatProbe`（新顶层函数，居 thumbnail_cache.dart —— thumbnail 目录 dart:io 唯二 import 点不破；引擎文件保持零 dart:io）。forTesting 构造体同一 body，生产构造点被同一测试钉住。
- **联动清 memo（34-REVIEW H3 裁定：应当，且联动）**：引擎侧每源 (size, mtime) 指纹表；`fetch()` 在任何 queue/peek 面之前跑 sensor —— 指纹变化即逐 worker 清 `_probeMemo[source]`（`ThumbnailWorker` 接口新增 `invalidateProbeMemo`，三实现各 1–3 行；接口成员为 additive、doc 注明无 memo 实现可 no-op）。只靠 cache 查找面的 stat 失效不够：不同 box 键不存在旧条目、stat 面不触发，而 memo 仍会喂旧 dims —— 引擎指纹是 memo 域的正确归属。
- 公共直通 `ThumbnailEngine.invalidate(String source)`（cache.invalidate + 逐 worker 清 memo），供 34-06 门面/文件变更事件后续接线。
- cache `_lookup` 的 stat 失效面补齐两处既有缺陷（H3 面内的正确性收口）：`_bytes` 此前不回扣（计数永久虚高 → 提前逐出）；失效不广播（文档「三源统一」早已把 (size,mtime) 失效列为逐出广播源，实现缺失）。广播接通后便捷层 ImageCache 联动同样受益。

**测试（3 条，含生产路径）:**
- 纯 Dart（forTesting 同构造 body + 真实临时文件 + 计数 fake）：改盘（64→128 字节）→ 二次 fetch 必须重新取帧。RED verbatim：`Expected: <2> / Actual: <1>`（旧条目 stale hit 跳过 fetch —— 生产路径 statFn 缺失实锤）；GREEN：fetchCalls==2 且逐出广播收到该键。
- 真实 libmpv（factory spy adapter + lavfi）：`invalidate(source)` 后 loadfile 2→(命中 2)→4 —— memo 与缓存条目同时清（RED compile：`invalidate` 不存在）。
- 真实 libmpv（手搭未压缩 AVI，`_aviBytes` —— `_wavBytes` 的视频侧先例）：64x64 蓝帧 → 改盘为 320x180 红帧（size+mtime 变）→ 无 box 再 fetch。RED 面即 review 原文（旧 memo 喂 64 宽）；GREEN：`width: 320, verdict: memo-cleared-on-disk-change`，loadfile 差值 2（probe+main 重跑）。AVI 经 mpv 实测解码（rawvideo bgr24, 4 s, `demux-w: 64`）。

**提交:** `1468fe4`。**状态: fixed: requires human verification**（失效/联动逻辑建议人验复核，尤其 statFn 对非 file 面的 null-skip 行为）。

### M1 — `_cancelJob` 不摘 `_jobsByKey`

**修法:** `_cancelJob` 补与 `_settle` 相同的键摘除（单一记账归属同形）；新增 `@visibleForTesting Set<String> get pendingKeysForTesting`。
**测试:** 纯 Dart forTesting：in-flight 占槽 + queued 作业 → `cancel(key)` → 键表即不含该键。RED compile（seam 缺失）；GREEN `+1: All tests passed`，全 cache 套件 36 过。
**提交:** `c5231af`。**状态: fixed**。

### M2 — 门面 dispose 后整表预生成继续跑完

**修法（owning 语义，doc 注明）:**
- `ThumbnailEngineFace` 增 `cancelAll()`（additive 接口成员）；`_RealEngineAdapter` 逐字委派。
- 门面 `_batchSubs` 入册自己发起的每个 pregenerate 订阅（onDone 自摘）；新增 `_stopOwnBatches()`：取消自有批次订阅（引擎侧生成器在下一个进度 yield 处终止——在途一回合自然收尾是引擎不可强杀既定语义）+ **自有引擎**才 `cancelAll()`（在途/排队回合 typed cancelled）。**注入引擎绝不 cancelAll**（所有权在外，cancelAll 会伤及调用方无关请求；引擎 API 只有按键 cancel、无批次句柄，订阅取消即注入安全的停批语义——已写入门面 doc）。
- `dispose()` 与 parent-close `onDone` 都走 `_stopOwnBatches()`（onDone 原先只 `_opSeq++`——只丢进度事件不停批本体，即 M2 缺陷本体）。

**测试（纯假引擎、真 async* 生成器镜像引擎语义、确定性）:** `_GatedBatchEngine`（gate→取帧→yield；finally 在订阅取消解栈时完成 batchDone）。RED verbatim：parent-close 后 `Expected: <1> / Actual: <3>`（三回合全部解码完）；`cancelAllCalls` 0≠1（face 无此成员）。GREEN：两条批轮次恰为 1、cancelAll 恰一次；全 video 套件 15 过（既有 parent-close/dispose 测试零改动全绿）。
**提交:** `084623e`。**状态: fixed**。

### M5 — pregenerate 把 ArgumentError 畸形条目误标 `disposed`

**修法（D9 九类词表核对后落桶）:** D9 六媒体类 + 三生命周期类中**无 validation 桶**（先读词表再选）——显式映射：`on ArgumentError` → `seekFailure` + `detail` 前缀 `parameter-shape: `（D9 seekFailure 行的「坏索引」覆盖负时间点这类参数面；回合根本无法开始）；通用兜底 catch 与 `_run` 的防御网同形归 `seekFailure`。映射理由与 pre-fix「disposed 撒谎」（引擎活着）写入 pregenerate 与库 doc。
**观察口:** `onPregenerateItemResultForTesting` 构造回调（@visibleForTesting，`onWorkerDisposed` 同位先例；进度流形状冻结，per-item reason 原本不可观测）。
**测试:** 纯 Dart：空 source + 负 timeMs 两项 → failed==2 且逐项 reason==seekFailure、detail 以 `parameter-shape:` 开头；fetchFn 断言从未触达。RED compile（seam 缺失）；GREEN 全套件过。
**提交:** `60dd3b1`。**状态: fixed**。

## 34-04-SUMMARY 失实声明更正记录（append-only；34-04-SUMMARY.md 未改写一字）

> **更正（2026-12-17，34-09 修复周期）：** `34-04-SUMMARY.md:139`（Known Stubs 节）所称 probe memo 陈旧面「results remain protected by the D3 (size, mtime) invalidation」**在当时不成立** —— 引擎构造的 cache 未注入 statFn（thumbnail_engine.dart 生产构造点），`_statChanged` 恒 false，D3 失效全路径死置，memo 亦无失效联动。该失实由 34-REVIEW H3 评审发现；本周期提交 `1468fe4` 修复（生产 statFn 注入 + 指纹联动清 memo + `invalidate()` 直通），并以三条测试（含改盘重探的 320 宽新帧断言）钉住。34-04-SUMMARY 按只追加纪律不改写原文，本条为权威更正记录。

## 验证与门禁（单跑，本机 D: 主 checkout —— `workflow.use_worktrees=false`，未建 worktree）

- `packages/mpv_kit`: `dart analyze --fatal-infos` → **No issues found**；`dart test` 全套件单跑 → **333 passed / 17 skipped / 1 failed**，唯一失败 `dispose_probe_test.dart`（WINDOWS #16 既有基线，deferred-items 34-02/34-01 在案；named-gate 协议不计账、未重跑择优）；`dart test test/api_freeze_test.dart` → **passed**。
- `packages/mpv_kit_video`: `flutter analyze --fatal-infos` → **No issues found**；`flutter test` → **107 passed**。
- 零新增依赖（T-34-SC 复核：pubspec 未触碰）。红线遵守：未 push；`.github/`、`native/`、`build/` 未触碰；golden 零触碰（本周期未跑 golden，渲染面零改动——编排器收尾复跑）；历史 SUMMARY/VALIDATION 只读，NOT-VALIDATED 的 34-VALIDATION 未动。

## 偏离披露

1. **H1 范围含 compat 同型面**（thumbnail_compat.dart 三处守卫）：任务指令块只点名 thumbnail_engine.dart，但 REVIEW H1 的 File 行以「同型」列出 compat 的 stop/memo 缺口 —— H2 的教训（34-08 只钉一半）即此形态，故一并修入 H1 提交；adapter 级测试覆盖模式，compat 侧为结构性对称修复（Tier 1 验证 + 既有 compat 套件回归）。
2. **H3 附带修复 cache `_lookup` 的字节记账与逐出广播缺口**：同属 D3 失效路径（字节不回扣 = 计数虚高；文档「三源统一」承诺 stat 面广播而实现缺失），非独立 scope 扩张，已随 H3 提交。
3. **RED 形态混杂**：H3/M1/M5/H2 的观察口类修复为 compile-stage RED（seam 本身是计划行为的一部分）；H1/H3-T1/M2 为 runtime RED（verbatim 日志在手）。全部照实记录于 red-*-record.json（分类器无 Dart 适配器的语义判定披露自 34-04 起为家规）。
4. **Test A 的时长断言放宽为 >0**：lavfi 合成源的 duration 面不稳（T0 已注），污染判别改骑 dims（跨源精确判别）；RED 面不受影响（dims 断言命中）。

_Fixer: gsd-code-fixer（单次派发完成）_
