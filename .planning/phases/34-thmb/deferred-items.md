# Phase 34 Deferred Items (out-of-scope discoveries)

## dispose_probe_test.dart baseline failure — pre-existing, machine-environmental (logged by 34-02, Task 2)

- **Kind:** pre-existing test failure / native crash finding in subprocess cells
- **Found during:** 34-02 Task 2 full-suite regression gate
- **File:** `packages/mpv_kit/test/dispose_probe_test.dart` ("ten-segment subprocess probe")
- **Symptom:** measured-cells contract expects >= 12 forwarded C5-PROBE rows; runs collect 10-11
  because several probe cells crash natively on this Windows machine
  (`kind:"crash"`, `exitCode:-1073740791` (0xC0000409 STATUS_STACK_BUFFER_OVERRUN) on
  `I-helper:*` cells, Dart-side exit 1 on `P-prologue`/`P-shutdown`/`H-join` cells).
- **Not caused by 34-02:** proven by running the identical test at the pristine plan head
  `4970fc5` in a throwaway worktree (`.planning/tmp/p34-02-basewt`, removed after) — it fails
  there too with the same crash cells (`collected 11 C5-PROBE rows`, 5 C5-FINDING rows).
  34-02's diff (enum + optional screenshot param + docs) is not compiled into any code path
  those cells execute.
- **Disposition:** out of scope per file-set discipline (32-01 harness; 34-02 owns only
  `models.dart` / `player.dart` / `player_test.dart`). Not fixed, not skipped, file untouched.
- **Suggested owner:** 32-01 lifecycle maintainers / Windows real-machine verification leg.
  Crash evidence rows are in `.planning/tmp/p34-02-baseline-probe.log` (local, not committed).

## Corroboration (logged by 34-01, Task 3, 2026-12-13)

- The same `dispose_probe_test.dart` ten-segment failure reproduces during 34-01's full-suite
  regression gate, and reproduced identically with the 34-01 working tree stashed (single-run
  check; the 34-02 entry's throwaway-worktree proof at `4970fc5` is the authoritative baseline
  evidence). 34-01's diff is test-only (`thumbnail_test.dart`) + planning docs — lib/ zero-diff
  — so nothing it adds is compiled into any cell those probes execute. Same disposition: out of
  scope, not fixed, not skipped, file untouched.
- Gate-intent note (34-01 Task 2): the plan's literal gate `grep -c "verdict" ... | grep -qx
  "[1-9]"` cannot match a two-digit count; the file carries 28 verdict key occurrences — intent
  (≥1) satisfied, recorded here instead of distorting the test file.


## 34-09 fix cycle deferrals (logged 2026-12-17; each entry = 34-REVIEW.md finding, registered not fixed)

Scope ruling (orchestrator, 34-09): fix H1/H2/H3/M1/M2/M5 this cycle; the following 14 findings are
registered out-of-scope. Each line points at its 34-REVIEW.md section (file/issue detail lives there).

- **M3** (34-REVIEW M3 — thumbnail_compat.dart:192-205): compat facade still lazily builds one
  owned engine per `(format, quality)` — unbounded worker-core population via caller-driven
  quality values. Not fixed this cycle.
- **M4** (34-REVIEW M4 — thumbnail_compat.dart:685-693): relay temp file names remain predictable
  (`mpv_kit_thumb_$pid.<seq>.$ext`, CWE-377 face; security gate's SECURED posture unchanged).
  Not fixed this cycle.
- **L1** (34-REVIEW L1 — thumbnail_compat.dart:619-624): compat magic-failure detail interpolates
  `"$_format.name"` literally. Not fixed this cycle.
- **L2** (34-REVIEW L2 — thumbnail_widget.dart:12): stale "RED stub" header comment. Not fixed.
- **L3** (34-REVIEW L3 — thumbnail_models.dart:207-223): `ThumbnailProgress.advance/cancelOne/
  copyWith` are production-unused convenience members. Not fixed.
- **L4** (34-REVIEW L4 — thumbnail_provider.dart:112-117 + mpv_thumbnails.dart:373-380):
  eviction broadcast can precede key registration (8K+ over-budget self-evict window). Not fixed.
- **L5** (34-REVIEW L5 — thumbnail_cache.dart vs thumbnail_engine.dart:420): engine dispose still
  accepts late `_put` writes into the closed cache's private map. Not fixed. (Note: the 34-09 H3
  work fixed the `_lookup` stat-change accounting face, not this late-write face.)
- **L6** (34-REVIEW L6 — thumbnail_compat.dart:100-107, 167): `lastFailure` is a shared mutable
  diagnostic port across concurrent calls. Not fixed.
- **L7** (34-REVIEW L7 — thumbnail_cache.dart:47-64): `cacheKeyFor` does not fold Windows
  drive-letter case. Not fixed (as-documented per D3 scope).
- **L8** (34-REVIEW L8 — thumbnail_engine.dart + thumbnail_compat.dart): dispose race maps the
  `'closed'` main-load face to `seekFailure` instead of `disposed`. Not fixed.
- **L9** (34-REVIEW L9 — mpv_thumbnails.dart:163-166, 219-234): facade `_providers`/
  `_providersByEngineKey` grow unbounded over long sessions. Not fixed.
- **L10** (34-REVIEW L10 — thumbnail_engine.dart): different out-of-range explicit times share a
  clamped frame but cache under distinct keys. Not fixed.
- **L11** (34-REVIEW L11 — example/lib/debug_playback_sections.dart:638, 696-699): example block
  reads `playlist.value` without listening; `didChangeDependencies` rebuilds providers per
  dependency change (aggravates L9). Not fixed (THMB-09 human-verify carrier).
- **L12** (34-REVIEW L12 — mpv_thumbnails.dart:181-213): parent-close leaves the facade
  permanently deaf with no restart face and no owned-engine drain. Not fixed. (Note: 34-09 M2
  made parent-close stop the facade's own batches; the restart/ownership question itself remains.)

## S13 机器面收口（2026-12-18，社区/文档定性——34-DECISIONS §C 用户裁定「解决当前问题清单里的问题」）

Windows Shell 视频缩略图提取器在对照工具中的 `0x8004B200` 失败已定性为官方码
**`WTS_E_FAILEDEXTRACTION`**（"Shell item 不支持缩略图提取"——IShellItemImageFactory::GetImage
文档 + SIIGBF_THUMBNAILONLY 下解码器产不出预览帧即返回此码；Microsoft Learn）。
这正是 34-RESEARCH 记录的下游 app 弃用 Shell 通路的同一失败类（cache misses /
`WTS_E_FAILEDEXTRACTION`）。引擎直接解码不受影响；图像 sanity 片六字段双侧全过。
**处置：按「记录不门禁」收口——不是引擎缺陷，是 Windows Shell 侧的已知脆弱类，引擎的直接解码
正是对它的正解。** 无后续动作。（CI hosted 红形态的修复 = 34-gates apt 防护 + intel record-only +
path-3 Duration.zero，见 WINDOWS.md 行 21/22 与 34-gates 提交。）

## Mimosa 深扫分诊（2026-12-18，scan-2026-12-18T06-34-02.830Z-dcc6866bfa7d，seal sha256:6a3eb343…e68）

首次完整完成的深度扫描（此前 scanner_enobufs 系列不再复现；coverage = partial/动态派发调用图缺口，
按纪律不宣称项目整体安全）。**12 条 static finding 全部分诊为零产品面命中**：
- 11 条在 vendored mpv 上游树（`native/mpv/player/javascript/defaults.js` 代码/命令注入 =
  mpv 自带 JS 脚本功能的设计面；`native/mpv/TOOLS/*.py` 路径穿越 = 上游构建/文档脚本，开发期、
  不出货）——插件 API 从不把不可信输入送进这些面（P34 安全线已核 T-34-02/05/06）。
- 1 条在本仓 `tools/check_route_probe.py:494`（main→load_logs→read_contained，argv 路径）：
  开发期日志读取 CLI，「不可信数据=命令行参数」即操作者自己的输入——CWE-22 扫描器对 dev CLI 的
  经典误报类，advisory 标记需人工确认；确认 = 用途即读操作者给的路径，无出货面。不加 goto 防护
  （维持工具用途原样）。
**产品面（packages/ example/）零 finding。** P35 PERF 期引用本分诊即可，无需重扫（除非产品面再变）。
