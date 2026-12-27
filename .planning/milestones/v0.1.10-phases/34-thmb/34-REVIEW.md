# Phase 34 Code Review Report（第三道门禁：正确性/缺陷评审）

- **Reviewed:** 2026-12-17T00:00:00+08:00（会话内时间，见提交 hash）
- **Depth:** deep（逐面深读 17 文件 + 跨文件竞态推演）
- **Diff base:** `fe8b0c0..HEAD`（HEAD=8c0bcaf），产品面 = `packages/ example/`，+8368/−3
- **Files Reviewed:** 17（列表见文末）
- **结论计数:** **0 C / 3 H / 5 M / 12 L**
- **裁定:** H1–H3 为**阻塞收口**项（需修复周期）；M1–M5 强烈建议同周期修复；L 不阻塞。
- 独立性声明：本评审独立于 Nyquist（f153502 VALIDATED）与 security（8c0bcaf SECURED 7/7）结论，聚焦正确性/缺陷/生命周期，不重复其威胁面。基线登记项（dispose_probe_test WINDOWS #16、windows CI 0xc0000135、S13 shell 0x8004B200、debug ListTile 断言 169999b）不在本面内，未重复报告。今日单跑证据（`.planning/tmp/thmb-03/gates-3408/`）只读引用，未重跑。

---

## Summary

17 个产品面文件全量深读。核心机制（band 队列/信号量/超时/取消/字节 LRU/在途去重/probe memo/compat 中继/stride 拷贝/provider 联动/门面编排/example 块）在主路径上是正确的：D9 永不抛、Pitfall-8 记账、SOF 扫描无越界/死循环、五出口临时文件删除、三态 widget、example 双拆除路径均验证成立。但发现 **3 个高危缺陷**，全部属于「文档契约已承诺、实现未完全兑现」的形态：

1. **H1 — 被超车回合（superseded round）的身份守卫不完整**：类文档承诺「superseded round 在发出任何后续命令前重查身份」（thumbnail_engine.dart:719-721），实现只在 `_mainLoad` 的 screenshot-raw 之前守卫一次；probe 阶段完全无身份守卫（可致 probe memo 跨源污染），stop 命令前无重查（可杀死下一回合的播放）。
2. **H2 — compat 中继 worker 缺 `vd-lavc-threads=2` 钉入**：34-08 D2-R1 只修了 `MpvWorkerFetchAdapter._workerOptions`；`_CompatRelayWorker._workerOptions`（thumbnail_compat.dart:393-404）仍是 mpv 默认 auto（16 核机器 4K 行 ≈ +711–745 MB）——正是 34-08 数值验收 FAIL 归因的同一缺陷，在 compat P0 替换面上原样存在，且其文档注释「the same headless shape the real adapter pins」已失真。
3. **H3 — D3 (size, mtime) 失效判据在生产路径未接线**：引擎构造的 cache 不注入 `statFn`（thumbnail_engine.dart:159），`_statChanged` 恒 false；`ThumbnailCache.invalidate` 无任何生产调用方；34-04-SUMMARY.md:139 却声称 memo 陈旧面「由 D3 失效保护」——该披露不成立。

无 C 级发现：未发现崩溃、数据损坏（除 H1 的错误帧形状）、注入或鉴权面缺口。

---

## High（阻塞收口）

### H1: superseded round 身份守卫不完整 — 迟到 stop 杀死下一回合 + probe memo 跨源污染

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart:1262-1267`（守卫只挡 screenshot-raw 前）；`1049-1197`（`_probeFile` 全程无身份守卫）；`841-855` / `976-979`（memo 写入无守卫）；同型：`thumbnail_compat.dart:605-607`（守卫）、`637`（stop 无重查）、`447-456`（memo 写入）。

**Issue:** 引擎超时释放槽位后同一 slot worker 被下一回合复用（`_roundSeq++`）。两条真实竞态：

1. **迟到 stop**：旧回合 R 已越过守卫、正 `await screenshot-raw` 结果（或 relay 面正 `await readAsBytes`，窗口更宽——磁盘 IO）时超时触发 → 下一回合 R+1 在同一 core 上 loadfile replace → R 随后无条件发 `stop`（engine:1267 / compat:637 均无 `round == _roundSeq` 重查）→ 杀死 R+1 的播放 → R+1 的 PLAYBACK_RESTART 永不到来 → 挂满 30 s 引擎超时或取到错帧。类文档 719-721 行「re-checks its identity before issuing any further command」与实现不符（stop 即 further command）。
2. **memo 污染**：R 超时挂在 `_probeFile` 的 `winner.future`；R+1 对**不同源** loadfile replace → R 的订阅捕获 R+1 的 FILE_LOADED → R 读取的是 S2 的 track-list/duration → `_probeMemo[S1] = (S2 的 dims, S2 的 duration)`（engine:851、compat:452 均无身份检查）→ S1 后续所有回合用错 dims（错 vf 盒）与错 duration（错 D11 钳制、错 D1 默认点），直到 memo 溢出整表清除或 worker dispose。测试面零覆盖：thumbnail_test.dart 无任何 `_roundSeq`/superseded 用例。

**Fix:**
```dart
// fetch/_probeFile/_mainLoadAndRelay 内：每个 await 之后、每条命令之前都重查
if (round != _roundSeq) return <typed superseded face>;
// memo 写入加守卫：
if (round == _roundSeq) _probeMemo[request.source] = probeData;
// stop 前重查（两处）：
if (round == _roundSeq) {
  await core.commandAsync(['stop']).result;
}
```
并补一条 TDD 用例：注入 30 s 慢 probe fake + 同 worker 二号不同源请求，断言 memo[S1] 不被 S2 面污染、超车后无迟到 stop。

### H2: compat 中继 worker 未钉 `vd-lavc-threads=2`（D2-R1 只落了一个 worker 群体）

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart:393-404`（`_workerOptions` 无该键）；对照 `thumbnail_engine.dart:763-775`（adapter 已钉）；文档失真：`thumbnail_compat.dart:390-392`。

**Issue:** 34-08 数值验收 FAIL 的根因修复（commit 8595eff）只改了 `MpvWorkerFetchAdapter._workerOptions`；compat 门面自建引擎的 `_CompatRelayWorker` 选项集不含 `vd-lavc-threads`，4K HEVC Main10 软解行回到 mpv auto（16 核 ≈ +711–745 MB/行）——compat 是 P0 机械替换面（flutter_video_thumbnail_plus 落点），真实可达。34-08 计划文本只写了 adapter，说明这是计划口径漏洞而非有意豁免；同文件文档「the same headless shape the real adapter pins」因此失真。读回断言（thumbnail_test.dart:1468-1497）也只覆盖 adapter，relay worker 无对应测试。

**Fix:** `_CompatRelayWorker._workerOptions` 增 `'vd-lavc-threads': '2'`，同步修文档注释；为 relay worker 增同型读回断言（Pitfall 3 形状）。建议顺带把两个 `_workerOptions` 收敛为单一常量（消除本缺陷的复制漂移温床，见 M 面复制问题）。

### H3: D3 (size, mtime) 失效判据在生产路径未接线 — 披露与实现不符

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart:159`（`ThumbnailCache(maxBytes: cacheMaxBytes)` 不传 `statFn`）；`packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart:100-113, 178-187, 204-212`（statFn 注入缝与 `invalidate` 无生产调用方）；披露矛盾：`.planning/phases/34-thmb/34-04-SUMMARY.md:139`。

**Issue:** D3 决策行（34-DECISIONS.md:18）把 `invalidation=local-file-size+mtime` 定为缓存键契约；cache 单测（thumbnail_cache_test.dart:379-453）用注入 statFn 验证了机制，但**引擎（生产唯一 cache 构造点）从不注入 statFn**，`_statChanged` 恒 false，mtime 失效全路径死置；`invalidate(source)`（文件变更事件入口）在 lib 全域零调用。后果：磁盘文件被替换后，旧缩略图与 probe memo 无限期陈旧。34-04-SUMMARY:139「results remain protected by the D3 (size, mtime) invalidation」在当前接线为**假**——这是披露充分性问题的实质：memo 陈旧有 class-doc 披露（engine:729-734），但其声称的保护层不存在。协调方问「是否该失效」——应当：文件变更/失效事件应同时清 memo。

**Fix:** 引擎构造注入默认 statFn（`ThumbnailCache(maxBytes:…, statFn: (p) => File::statSync 安全包装，非 file 路径返回 null)`）；`ThumbnailEngine` 增 `invalidate(String source)` 直通（cache.invalidate + 逐 worker 清 `_probeMemo[source]`），并经 34-06 门面/文件变更事件接线；修 34-04-SUMMARY 的失真行或在本阶段 SUMMARY 记录修订。

---

## Medium（强烈建议同周期修复，不单独阻塞）

### M1: 取消的 queued 作业在 `_jobsByKey` 永久滞留（无界泄漏）

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart:597-611`（`_cancelJob` 不清 `_jobsByKey`）、`403-414`（`dispose` 只结算 `_queue`，清不到已出队条目）。

**Issue:** `_settle` 负责摘除 key 注册，但 cancel 路径不经 `_settle`：queued 作业被 cancel 后已从队列移除，`_run` 永不执行、`_settle` 永不调用 → 作业（completer + request）在 `_jobsByKey` 中滞留到引擎 GC。对 in-flight 取消者是「transient 滞留至回合结束」，对 queued 取消者是**永久**滞留；pregenerate+cancelAll 大批次反复触发的长会话无界增长。无功能破坏（resolved 守卫挡住重取消），纯记账泄漏。

**Fix:** `_cancelJob` 内补与 `_settle` 相同的 key 摘除（或让 `_cancelJob` 委托 `_settle(job, cancelled)`），一行级修复。

### M2: 门面父级关闭/注入引擎后，在途 batch 继续取帧（face 无 cancel，dispose 语义只覆盖自有引擎）

**File:** `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart:53-74`（`ThumbnailEngineFace` 无 cancel）、`205-212`（parent-close onDone 只 `_opSeq++`）、`327-356`（`_runBatch` 订阅不持有、不取消）、`240-258`（dispose 不停 batch）。

**Issue:** `_opSeq` 失效只丢**进度事件**，不停止 batch 本体：player 关闭后引擎仍活着（自有引擎路径），整表 background 预生成把剩余全部条目解码完；`MpvThumbnails(player, engine: 注入)` 路径（生产可用，`_ownsEngine=false`）连 facade.dispose 也不停——引擎所有权在外、face 又无 cancel，batch 必然跑完全表。类文档「cancel 不被便捷层消费——dispose 路径由引擎 drain 语义覆盖」只对自有引擎成立；测试用 fake engine 无法暴露（fake 的 pregenerate 是受控流）。

**Fix:** face 增 `cancelAll()`；`onDone`（parent-close）与 `dispose()` 中对引擎调 `cancelAll`（自有/注入路径都停 fetch），`_runBatch` 订阅入册随 dispose 取消。

### M3: compat 门面按 `(format, quality)` 无界创建自有引擎

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart:192-205`。

**Issue:** 每个 (format, quality) 组合惰性建一个 `ThumbnailEngine`——各自 64 MiB LRU 预算上限 + 首用即驻留的 headless core。quality 来自调用方（下游常有滑杆 0–100）：扫一遍质量值 = 最多 ~101 个引擎 × 1 个驻留 worker core，无上限、无逐出、dispose 前不回收。D6「app 持有、显式 dispose」语义被无界人口放大。

**Fix:** 引擎键按 format 收敛（quality 走每回合 `_applyQualityOption`，本来就是运行时写）或对 `_ownedEngines` 设上限（如 LRU ≤4 个，逐出时 dispose）；至少文档披露边界并在 dispose 断言中覆盖多引擎。

### M4: temp 文件名可预测（CWE-377 面，进程内静态序号 + pid）

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart:685-693`。

**Issue:** `mpv_kit_thumb_$pid.${_tempSeq++}.$ext` 完全可预测，`Directory.systemTemp` 为共享目录；mpv 以写模式打开该路径，无 O_EXCL/随机成分。Windows %TEMP% 与 Android cache 目录均按用户/应用隔离，实际攻击面低（security 门 SECURED 口径内），但同机低权进程预置同名文件/符号链接仍可致 relay 写错目标或互踩。另注：**isolate 群共享 pid 但各有静态 `_tempSeq`**，多 isolate 并发取帧可同名互写。

**Fix:** 改 `Directory.systemTemp.createTemp('mpv_kit_thumb_')`（Dart 随机后缀）或文件名掺随机字节；删除逻辑改目录级清扫。

### M5: pregenerate 把 ArgumentError 归类为 `disposed`（D9 词表误标）

**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart:333-340`。

**Issue:** 批内畸形条目（空 source/负时间——ArgumentError）落入逐条隔离 catch 后被打成 `MpvThumbnailFailureReason.disposed`（生命周期态）。九类词表里没有 validation 面，「disposed」误导诊断（并非引擎 dispose）。外层 `_round` 的 catch-all 用 seekFailure 也有同样的近似归类，但批面 `disposed` 最刺眼。

**Fix:** 短期在 detail 前缀区分（`parameter-shape: ...`）；正解是 D9 追加一类或在门面层把构造期校验前置过滤（pregenerate 前逐条 `_validateArgs`，失败条目计入 failed 且 detail 带真实错误）。

---

## Low（不阻塞）

### L1: compat magic 失败 detail 的字符串插值错误
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart:619-624`。`'relay bytes failed the "$_format.name" magic check '` 中 `$_format` 后 `.name` 是字面量 → 产出 `"ThumbnailFormat.jpeg.name"` 而非 `"jpeg"`。修法：`'${_format.name}'`。

### L2: thumbnail_widget.dart 仍是「RED stub」陈旧注释
**File:** `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_widget.dart:12`。实现已是 GREEN 全量，头注 `RED stub: ... fill in GREEN` 失真。删除或改写。

### L3: `ThumbnailProgress.advance/cancelOne/copyWith` 生产零消费
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart:207-223`。仅测试使用；pregenerate 直接构造 `ThumbnailProgress`。公开导出面上的未用便利层，标注 `@visibleForTesting` 或删除。

### L4: 逐出广播先于 key 注册送达（联动窗口遗漏）
**File:** `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_provider.dart:112-117` + `mpv_thumbnails.dart:373-380`。cache `_put` 内广播（μ1）先于 fetch future 复苏/注册（μ2）：**本帧即被逐出**（超预算自弃）时 facade/provider 两侧 map 尚未登记 → ImageCache 不联动。仅 8K+ 超预算帧可达；修法为注册后回查在途逐出或 sync 广播。

### L5: 引擎 dispose 后 cache 关闭仍接受晚到写入
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart:248-288` vs `thumbnail_engine.dart:420`。dispose 后超时回合迟到的 `_put` 仍写入 `_lru`（仅广播被 `_closed` 挡）——死引擎私有 map 滞留字节至 GC。修法：`_closed` 时 `_put` 直接返回。

### L6: `lastFailure` 为跨并发调用共享的可变诊断口
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart:100-107, 167`。并发 `thumbnailData` 互踩，doc「most recent null return」在并发下歧义。文档标注或改 per-call 通道。

### L7: cacheKeyFor 未归一 Windows 大小写/`..` 段
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart:47-64`。`C:\A.mp4` 与 `c:\a.mp4` 同文件不同键 → 重复解码/重复占预算。按 D3 范围属「as-documented」，建议补大小写折叠（仅 Windows 盘符路径）。

### L8: dispose 竞态下 in-flight 回合把 `closed` 面误标 `seekFailure`
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart:1252-1257`；同型 `thumbnail_compat.dart:596-601`。`_mainLoad` 的 `'closed'` → null → 调用方归类 seekFailure；`_probeFile` 同面正确映射 disposed。统一为 disposed。

### L9: 门面 `_providers` / `_providersByEngineKey` 无界增长
**File:** `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart:163-166, 219-234`。逐出/失效才移除；大库长会话缓慢累积（条目小）。建议与 provider 生命周期挂钩或在 playlist 变更时清理已消失的 source。

### L10: D11 越界显式时间的不同 t 共享同一钳后帧但缓存键不同
**File:** `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart:869-877`。t=3_600_000 与 t=7_200_000 对 2 分钟文件都取 119.5 s 帧，却存两份键/两次解码。可在 `_cache.get` 键面直接用钳后值（键一致 → 在途去重吸收）。

### L11: example 块 build 读 `playlist.value` 无监听，格子刷新依赖进度事件间接 setState
**File:** `example/lib/debug_playback_sections.dart:638`。播放列表增删后若恰无进度事件，Wrap 不刷新。THMB-09 人验载体可接受；建议 `ValueListenableBuilder` 包裹。另 `didChangeDependencies` 每次依赖变化都 `providerFor` 重建（696-699），加剧 L9 的 map 增长。

### L12: 门面 parent-close 后永久失聪且无法重启（start 幂等闸）
**File:** `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart:181-213`。onDone 只递增 `_opSeq`；`_started` 恒真使再次 `start()` 静默无效，且不回收自有引擎/不退订 evictions。若这是有意生命周期（app 必须重建门面），请在类文档明示；否则提供 `restart()` 或在 onDone 完成自有引擎排空。

---

## 已核对为「成立」的高风险面（供收口引用，非缺陷）

- `_sofDims` 手写扫描：所有读取有 `i+8 < len` / `i+9 <= len` 守卫，`i` 单调递增（`len` 为无符号 16 位，`i += 2 + len` ≥ +2），无越界、无死循环；SOF 集合判定（排除 C4/C8/CC）正确。
- 临时文件五出口删除：success / 写失败 / 读失败 / 超时取消（后台回合仍走 finally）/ dispose 全覆盖（进程死亡除外，可接受）；S11 测试验证三出口零残留。
- stride 行拷贝（thumbnail_image.dart:133-144）：`data.length >= stride*h` 前置守卫，读上界 `(h-1)*stride + (w-1)*4 + 2 < h*stride`，无越界；alpha 0xFF 红线成立；`format != 'rgba'` fail-closed。
- cancel/timeout 后失败态不入缓存（cache:248-251），迟到成功仍入缓存且不重计进度——与类文档口径一致。
- probe memo 溢出整表清（32 上限）是无 LRU 的抖动面（有文档披露）；主要缺陷在 H3 的失效层缺失。
- example 块双拆除路径（toggle off / page dispose）正确：progress 订阅取消、facade dispose、cell listener 摘除齐全。

## 34-08 钉入专项（协调方重点 6）

- adapter 读回断言 11 项完整（含 `vd-lavc-threads: '2'`，thumbnail_test.dart:1468-1497），文档注释「threads adopted per D2-R1」一致（engine:749-762）。
- **不完整处即 H2**：同一钉入未落到 `_CompatRelayWorker`，其读回断言为零；两处 `_workerOptions` 值集分叉是复制漂移的直接证据。
- S0 spike 读回（thumbnail_test.dart:281-318）对 optionNotFound 容忍（记录不失败）——与 create 容忍契约一致，成立。

## 阻塞判定汇总

| ID | 一句话 | 阻塞 |
|----|--------|------|
| H1 | superseded round 守卫不完整（迟到 stop / memo 污染） | **是** |
| H2 | relay worker 缺 vd-lavc-threads=2（34-08 修复面遗漏一半） | **是** |
| H3 | D3 mtime 失效未接线 + 披露失真 | **是** |
| M1 | `_jobsByKey` 取消滞留泄漏 | 否（建议同修） |
| M2 | 门面 batch 在 parent-close/注入引擎后不停 | 否（建议同修） |
| M3 | compat 自有引擎无界人口 | 否 |
| M4 | temp 文件名可预测 | 否 |
| M5 | ArgumentError→disposed 误标 | 否 |
| L1–L12 | 见上 | 否 |

**收口路径建议：** H1–H3 一个修复周期内完成（H1 带 TDD 竞态用例；H2 带读回断言；H3 带引擎 invalidate 直通 + SUMMARY 修订行），M1/M2/M5 与之同批（均为小改动），M3/M4 与全部 L 可转 deferred-items 登记。

---

**Reviewed files (17):**
packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart; thumbnail_cache.dart; thumbnail_compat.dart; thumbnail_models.dart; lib/mpv_kit.dart; src/player/models.dart; src/player/player.dart; test/thumbnail_test.dart; test/thumbnail_cache_test.dart; test/player_test.dart; packages/mpv_kit_video/lib/src/thumbnail/thumbnail_image.dart; thumbnail_provider.dart; thumbnail_widget.dart; mpv_thumbnails.dart; lib/mpv_kit_video.dart; test/thumbnail_video_test.dart; example/lib/debug_playback_sections.dart

_Reviewer: gsd-code-reviewer（独立于 Nyquist/security 门禁结论）_
_Depth: deep — 单次派发完成，未重跑门禁证据_
