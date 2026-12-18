# Phase 35: PERF 死代码清理与实测效率 - Pattern Map

**Mapped:** 2026-12-18
**Files analyzed:** 10（Phase 35 无「新建产品源文件」——交付物按 PERF-01..05 拆为 10 个工作产物：基线采样脚本 + 基线文档 + 分级台账 + 死代码定位 + 导出清单证据 + 冻结测试证据 + 删除执行/复绿 + golden 复验门 + 优化项（条件性）+ Mimosa 重扫记录）
**Analogs found:** 10 / 10（7 个 exact，3 个 role-match——本阶段的方法先例全部在仓内：v0.1.1 P0 测量、29-TRIAGE 台账、32 期 C5 数值门、34 期 scratch 数值驱动；无「机制无先例」文件，唯「方差门槛数学」无仓内数值先例，见 No Analog Found）

**分支核对:** `feat/mpv-master-upgrade` @ `c6343cd`（2026-12-18，34-gates 收口提交；Phase 34 已 completed，本文件在此最终树上产出——这正是 Phase 35 要求的「最终代码树」基点）。
**Tracked-source gate (#3645):** 全部模拟路径经 `git ls-files` 逐个核验。**四个镜像/scratch 陷阱已排除：**
1. `.planning/tmp/thmb-03/tool/thmb_numeric_driver.dart`（34 期数值驱动，PERF-01 最强脚本先例）——被 `.gitignore:12`（`.planning/tmp/`）忽略，**untracked**。只作形状先例引用（其头注自称「LOCAL SCRATCH collection tooling, never committed」），**绝不能作为模拟/编辑对象写入计划**；v0.1.1 的 `.planning/tmp/p0-sample.ps1` / `probe_8k.dart` / `p0-events.dart` 同类（BASELINE.md:171 按名引用，均 untracked scratch）。
2. `.claude/skills/refactor-safely/SKILL.md` 与 `review-changes`——磁盘存在但 **untracked**（`git status` `?? .claude/skills/`）。ROADMAP:695 明确授权其为候选定位工具，但工具**用法**先例的可 tracked 载体是 29-TRIAGE §2 的产出方法披露（见 §3）。
3. `.mimosa/`（finding-ledger/history/hook-state/hook-status/reports）——**untracked 本机扫描态**。PERF-05 的 tracked 记录面只有 planning 文档（deferred-items.md Mimosa 节形态），扫描产物引用 seal sha256 + scan id 即可。
4. `build/phase24/goldens/run_all.sh`——**untracked 本机门禁脚本**（34-PATTERNS S11 纪律沿用：只写命令不列为模拟对象）；tracked 校验面是 `native/tests/golden/*.txt` 与 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`（两者均 **tracked，已核验**——注意：ROADMAP:682 引用的 sha256 门禁目标就是这个 tracked 路径，`build/phase24/goldens/` 下另有本机副本，两者勿混）。
另：根 `CLAUDE.md`（code-review-graph MCP 工具指引）也 **untracked**——其中「graph 可能陈旧，source wins」（CLAUDE.md:23）与 29-TRIAGE T-29-02 陈旧图警示（:55）同纪律。

## File Classification

| 交付物 | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| PERF-01 基线采样脚本（Windows scratch，不入库） | utility（测量工具） | batch（定时采样窗口对） | `.planning/tmp/thmb-03/tool/thmb_numeric_driver.dart`（形状，untracked）+ `packages/mpv_kit/test/mpv_test.dart:508-543`（32 期数值门形态，tracked） | role-match |
| PERF-01 基线落盘文档 | config（证据文档） | — | `.planning/v0.1.1/BASELINE.md`（方法+结果+归因+残差全节）+ `docs/perf/2026-11-07-1080p-memory.md`（docs 面） | exact |
| PERF-02 分级台账 | config（ledger） | — | `.planning/milestones/v0.1.9-phases/29-bugcln/29-TRIAGE.md`（§1 分级表 + §2 死代码报告 + §3 执行证据） | exact |
| PERF-02 死代码候选定位（工具链） | utility（分析） | — | `.claude/skills/refactor-safely/SKILL.md`（untracked 工具用法）+ 29-TRIAGE.md:55 产出方法披露（tracked 纪律面） | role-match |
| PERF-02 导出清单证据 | config | — | `packages/mpv_kit/lib/mpv_kit.dart` + `packages/mpv_kit_video/lib/mpv_kit_video.dart`（自身） | exact |
| PERF-02 冻结测试证据 | test | — | `packages/mpv_kit/test/api_freeze_test.dart`（`_baseline`/`_seams`/`_extensionSeamsPhase32`） | exact |
| PERF-03 删除执行 + 复绿门 | service（删除） | — | 29-TRIAGE.md §3（执行+证据表）+ ROADMAP SC3 门清单（:682） | exact |
| PERF-03 golden 复验门 | config（门禁） | — | `native/tests/golden/*.txt` + `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`（均 tracked）+ run_all.sh 命令面（untracked） | exact（34-PATTERNS S11 沿用） |
| PERF-04 优化项（条件性，仅基线证实） | service（优化） | — | `.planning/v0.1.1/BASELINE.md` §3（hwdec-extra-frames 修复，前后数值）+ §2.4（候选关闭先例）+ `.planning/v0.1.1/PLAN.md:89`（纪律原文） | exact |
| PERF-05 Mimosa 末次重扫 + 记录 | config（审计记录） | — | `.planning/phases/34-thmb/deferred-items.md` Mimosa 节（:84-95，基线引用）+ `.planning/phases/31-flke-playlist/31-SECURITY.md:54`（honesty note 形态）+ 29-TRIAGE.md MIM 行（:19,:41，处置形态） | role-match |

---

## Pattern Assignments

### 1. PERF-01 基线采样脚本（utility，Windows scratch，不入库）

**Analog A（最近一次的双指标采样驱动——形状先例，untracked）：** `.planning/tmp/thmb-03/tool/thmb_numeric_driver.dart`。其头注自证 32 期数值门血统（:1-12 逐字）：

```dart
// THMB-03 Windows numeric sampling driver (plan 34-07 Task 2; POST-FIX
// RE-COLLECTION per plan 34-08 / D2-R1) — LOCAL SCRATCH collection tooling,
// never committed; log archived under .planning/tmp/.
//
// 32-phase numeric gate form (32-04 c5-block-1 shape): the threshold comment
// states the computation source; single collection, no re-run-to-best; both
// paired windows are collected in ONE run of this driver.
```

**采样器惯例（:67-72 逐字——外部 PowerShell 流 + 毫秒级节拍 + 峰值/最新双值）：**

```dart
Future<Process> _startWsSampler(int pid) => Process.start('powershell', [
  '-NoProfile',
  '-Command',
  'while(\$true){ Write-Output (Get-Process -Id $pid).WorkingSet64; '
      'Start-Sleep -Milliseconds 250 }',
]);
```

**单次采集 + 诚实失败记录惯例（:106-112 逐字——误配 run 被丢弃并记入附录，不静默重跑）：**

```dart
  // hwdec=auto-copy models the real app decode path (Player defaults route
  // d3d11 hwdec; run 1 of this driver used hwdec=no — a harness
  // misconfiguration that put the BASELINE alone at 289 MB, over the 250 MB
  // gate before thumbnails contributed anything; that run is discarded and
  // recorded in the appendix as the misconfigured attempt, this is the
  // corrected single collection).
```

**移植方式：** PERF-01 采样器 = v0.1.1 形态（`Get-Process` `WorkingSet64` + `PrivateMemorySize64` 每 5 s × 600 s，BASELINE.md:18-20 逐字见 §2）为**门禁口径**（10 分钟窗、与历史可比），thmb 驱动的 250 ms 高频节拍为**归因窗**可选增强。**两指标都要采**（PERF-01 逐字：Working Set 与 Private Bytes / 提交量）。**重复采样并设方差门槛**：同一配置 ≥ N 次独立采集（不是窗内细分），方差门槛数值是阶段级待裁定（ROADMAP:696）——仓内无先例数学，见 No Analog Found。脚本落 `.planning/tmp/`（gitignore 内，与两期先例一致，绝不入库）。

**Analog B（tracked 的数值门断言形态）：** `packages/mpv_kit/test/mpv_test.dart:508-514`（C5 组头注释逐字——门限注释写明计算来源 + 唯一数值断言纪律）：

```dart
  group('C5 async dispose (real libmpv)', () {
    // LIFE-02 numeric gate (RULING T-BLOCK, 32-DECISIONS.md §B, recorded
    // 2026-12-12): blockTargetUs=90000 µs = quit 2795 µs + residual-busy
    // 5377 µs (P-同步全拆:busy-after-handshake) = 8172 µs × factor 10,
    // rounded up; the factor covers the unmeasured macOS/Linux legs
    // (caveat=macos-linux-unmeasured). This is the only numeric assertion
    // allowed in Phase 32; "dispose became a Future" is not evidence.
```

**移植方式：** 若 PERF-01 基线有可断言面（如本机重复采样的方差复验用例），证据行照 `C5-PROBE {"schema":"c5-block-1",...}` 形态（:532-542，jsonEncode 紧凑 token、键序即契约）；否则基线只落文档（§2 形态），不强行造测试断言。**D2-R1 历史警示**（驱动头注 :19-24 逐字）：「The former absolute process-WS gates (250 MB SI / 262144000 binary) are CONTEXT-ONLY since D2-R1: the process floor (Dart runtime + libmpv ≈ 260 MB, measured on a worker-only 360p-only process) is platform, not core-attributable」——THMB 期已实证**进程地板 ≈ 260 MB 会吃掉 250 MB 绝对门**；PERF-01 的 250 MB 硬门是 **example app 级**门（v0.1.1 口径，HUD 计入），不是 per-core 增量门——planner 勿把 D2-R1 的增量预算口径与本门混同，但须把「进程地板 vs 绝对门」的张力写进基线文档的归因节（thmb 驱动头注是唯一实测过该地板的记录，untracked，引用需转写入 tracked 文档）。

### 2. PERF-01 基线落盘文档（config，证据文档）

**Analog A（完整先例——方法/结果/归因/修复/残差五节）：** `.planning/v0.1.1/BASELINE.md`。头部门禁与树口径（:1-7 逐字）：

```markdown
# v0.1.1 P0 Baseline — 1080p Working Set and Attribution

**Status:** P0 complete; P1 fix confirmed (2026-11-07)
**Gate:** example app + local 1080p + default hardware decode + 10 min stable → Windows Working Set < 250 MB (hard gate)
**Tree:** `89761501b5eb82328932a52f72ef7b7c1a9f7d3f`
**Machine:** Windows 11 x64, NVIDIA RTX 4060 Laptop, 32 GiB RAM
**Flutter:** 3.47.9 stable / Dart 3.13.7
```

**方法节（:12-27 摘录逐字）：**

```markdown
- **App:** `example` release build (`flutter build windows --release`), HUD visible,
  `MPV_KIT_EXAMPLE_AO=null`.
- **Sampling:** `Get-Process` `WorkingSet64` and `PrivateMemorySize64` every 5 s
  for 600 s, via `.planning/tmp/p0-sample.ps1`. Working Set is the gate metric;
  private memory is recorded for attribution only.
```

**结果表形态（:35-39 逐字——峰值/最小/后 5 分钟均值/越门样本数四列是门禁判读面）：**

```markdown
| Bundle | Peak WS | Min WS | Mean last 5 min | First 10 / last 10 | Samples ≥250 MB |
|---|---:|---:|---:|---:|---:|
| 0.42 GPL full, before fix | **294.1 MiB** | 259.5 | 282.9 | 269.2 / 284.8 | **120 / 120** |
| 0.42 GPL full, after fix | **234.0 MiB** | 204.7 | 225.7 | 213.6 / 229.0 (+15.5) | **0 / 120** |
```

**归因结论写法（:52-55 逐字——排除法归因是 P0 的方法论核心）：**

```markdown
**Conclusion:** the demuxer cache is not the cause (never approaches its
199.5/49.9 MiB cap), and the 0.42 headless decode/demux path is identical to
dev.9. The regression is in the **Vulkan zero-copy render path**.
```

**候选关闭先例（:82-84 逐字——SC4「未被基线证实的候选关闭且零代码改动」的直系先例）：**

```markdown
**Conclusion:** model value-equality/lazy-observer work is **not** a meaningful
memory lever for this scenario. Do not implement it in v0.1.1 (avoid speculative
changes). Only `tracks` had one duplicate in 60 s.
```

**Analog B（docs 面）：** `docs/perf/2026-11-07-1080p-memory.md`——BASELINE 的对外文档镜像（Date/Tree/Machine 头 :3-8、Gate 引用块 :10-15、Fix 节 :80-88、Residual unknowns 节 :109-117）。**移植方式：** Phase 35 基线文档按 BASELINE 五节结构落 `.planning/phases/35-perf/`（阶段证据）；是否镜像一份进 `docs/perf/`（如 `2026-12-XX-1080p-baseline.md`）是 planner 二选一——34 期只在 planning 落档 + WINDOWS/REQUIREMENTS 注记，v0.1.1 则两处都有；头注必须带 **Tree: 完整 sha**（最终树证明）+ Machine + Flutter 版本四行（:3-7 形状）。

### 3. PERF-02 分级台账（config，ledger）

**Analog（直系先例——29 期同一需求的产出）：** `.planning/milestones/v0.1.9-phases/29-bugcln/29-TRIAGE.md`。分级表头与来源披露（:1-10 摘录逐字）：

```markdown
# Phase 29: Triage Ledger (dead-code candidates + graded dispositions)

**Produced by:** plan 29-01 (Task 1 + Task 2 write-phase), 2026-12-03
**Status:** Section 1 PRESENTED — awaiting the user's item-by-item lock at the
29-01 Task 2 blocking checkpoint (D-03). ...

| id | severity | finding | disposition | evidence / notes |
```

**死代码删除候选行的列契约（:61-65 表头逐字——flags 三列就是 PERF-02「逐条相对保护面分类」的载体）：**

```markdown
| id | symbol | file:line | refs (repo-wide grep) | flags: protected? / public-API? / test-seam? | evidence | proposed action |
```

**删除候选实证例（DC-1 行 :63 摘录逐字——graph + grep + impact radius 三证合一）：**

```markdown
| DC-1 | `readTarGz` | packages/mpv_kit_libs/lib/src/tar.dart:78 | 1 (definition only) | no / no (libs barrel exports only `bundleTag` from bundles.dart — tar.dart is not exported) / no | graph dead_code; grep 1 ref; `readTar` itself is live (bundle.dart); impact radius ...: 1 node / 1 file affected, none via readTarGz | delete in plan 29-05 |
```

**移植方式：** Phase 35 台账 = 29-TRIAGE 结构 + 三处 Phase-35 特有增量：
1. **补课节**：29 期 §2.3（:94-96 逐字）「**Every hit is protected surface (BUGCLN-01 zero-touch):** ... `lib/` (5 hits incl. `MpvVideoBackend` at video_controller.dart:20 — the ADR-0004-frozen enum = API freeze). ... No deletion candidate is taken from this scope — listed and excluded with reason per BUGCLN-01.」——**这就是「P29 把 mpv_kit_video 整体当保护面排除、未分类」的原文出处**；Phase 35 台账必须有一节逐条把 mpv_kit_video 候选分类为「外科级」或「剔除并注明理由」（ROADMAP SC2 :681 逐字见保护面纪律节），不能再整体排除。
2. **34-REVIEW 14 条 deferred 逐条链入**（见 §P34 遗产清单）：每条作台账行， disposition 列按「删除 / 外科级 / 关闭（注明理由）」分级；L3 是唯一「生产零消费」型删除候选，其余 L/M 多为缺陷面或健壮性面（不是死代码，分类为「关闭→后续阶段/todo」或「外科级」需逐条论证）。
3. **用户锁定检查点**：29-TRIAGE :45 的「**LOCKED** — Checkpoint answer recorded verbatim」形态（清单先呈报、用户逐条锁定后才执行删除）是 PERF-02→PERF-03 的合法次序——删除动作必须有已锁定的清单授权，与 29 期「deletion belongs to plan 29-05 after checkpoint approval」（:55）同构。

### 4. PERF-02 死代码候选定位工具链（utility）

**Analog A（工具用法——untracked skill，ROADMAP:695 授权）：** `.claude/skills/refactor-safely/SKILL.md` 步骤节（:10-17 逐字）：

```markdown
1. Call `refactor_tool` with `mode="suggest"` for refactoring candidates, or `mode="dead_code"` for unreferenced code.
3. Call `apply_refactor_tool` with the returned `refactor_id` to apply the rename.
4. Before a large refactor, call `get_impact_radius_tool` and `get_affected_flows_tool` to see the dependents and critical paths involved.
5. Call `find_large_functions_tool` to find functions worth splitting.
6. After the change, call `detect_changes_tool` to confirm the impact matches the plan.
```

**Analog B（tracked 的证据纪律——台账证据以 grep/导出清单/冻结测试为准，skill 只是辅助）：** 29-TRIAGE.md:55 产出方法披露（摘录逐字）：

```markdown
**Producing method (mandatory disclosure):** primary = code-review-graph **HTTP MCP** server ... Cross-checks: `git grep -E "\b<sym>\b"` reference counts over ALL tracked files (repo-wide, stronger than the planned packages/+tools/+example/ window), plus `dart analyze` ... per package. ... the graph is stale: `built_at_sha 23c49f7f`, `head_sha bdb2e18c`, `head_matches_build: false`, age ≈ 4.0 days (threat **T-29-02**: stale-graph candidates are re-verified against the current tree before listing).
```

**假阳性类型学（29 期实测四类——PERF-02 分类必须逐条对照，:80-90 摘录）：**
- graph misparse：`MpvNodeUnion.Int32`——`@Int32()` ffi 注解被当未调函数（:80「report-only-excluded (false positive)」）；
- cast edge 不可见：`MpvEventCommand`（events.dart:154 cast，:83）；
- **tear-off edge 不可见**：`_onWakeup`（mpv.dart:744，「definition + `NativeCallable.listener(_onWakeup)` tear-off」:84）——**这正是 CLN-1「FFI 回调」类的具体面孔**；`_onRequest`（stream_bridge.dart:258，:85）；
- 跨包边不可见：`_autoTuneDemuxer`（player.dart:339，消费者在 mpv_kit_video/anime4k.dart，:86）。

**移植方式：** 候选定位 = refactor_tool dead_code（含 example/lib 与 tools/ scope 查询）→ 每候选 `git grep -E "\b<sym>\b"` 全仓（含 example / test，PERF-02 逐字要求）→ impact radius → `dart analyze`（`--fatal-infos` 是 PERF-03 门，候选期即可用同一口径）→ 全部记入台账「mandatory disclosure」节（graph session id、built_at_sha、陈旧警示）。**注意：** vendored `native/mpv/` 不进 graph（29-TRIAGE :55 逐字「the vendored `native/mpv/` tree is forgotten from the graph」），扫描天然只覆盖项目代码——PERF-05 的 Mimosa 面另行覆盖 native 树。

### 5. PERF-02 导出清单证据（config）

**Analog（两包 barrel 自身）：** `packages/mpv_kit/lib/mpv_kit.dart`（:45-52 摘录——thumbnail 四行导出是 P34 新增的公共面）：

```dart
export 'src/thumbnail/thumbnail_cache.dart';
export 'src/thumbnail/thumbnail_compat.dart';
export 'src/thumbnail/thumbnail_engine.dart';
export 'src/thumbnail/thumbnail_models.dart';
```

`packages/mpv_kit_video/lib/mpv_kit_video.dart`（:12-20 逐字）：

```dart
export 'package:mpv_kit/mpv_kit.dart';

export 'src/anime4k/anime4k.dart';
export 'src/anime4k/shader_store.dart';
export 'src/mpv_video.dart';
export 'src/thumbnail/mpv_thumbnails.dart';
export 'src/thumbnail/thumbnail_image.dart';
export 'src/thumbnail/thumbnail_provider.dart';
export 'src/thumbnail/thumbnail_widget.dart';
export 'src/video_controller.dart';
```

**移植方式：** 导出清单证据 = 两 barrel 全文快照入台账（`show`/`hide` 收窄也逐字记：`node.dart show readNode, writeNode`、`stream_bridge.dart show MpvMemoryStreamSource, MpvStreamOpener, MpvStreamSource`、`models.dart hide secondsToDuration, nodeInt`）+ 每个删除候选相对导出面的 flag（29-TRIAGE DC-1 行的「libs barrel exports only bundleTag — tar.dart is not exported」论证形状）。**关键联动**：`thumbnail_models.dart` 是 **wholesale 导出**（无 show/hide）→ 其全部公共成员都在导出面上——L3 三成员（:207-223）因此是「公开导出面上的未用便利层」（34-REVIEW L3 原话），删除 = 公共 API 收缩（见 Shared S3 红线）。

### 6. PERF-02 冻结测试证据（test）

**Analog（api_freeze 自身——当前 HEAD 行号已核对，相对 34-PATTERNS 有漂移）：** `packages/mpv_kit/test/api_freeze_test.dart`——`_seams` :28、`_extensionSeamsPhase32` :51、`_baseline` :57、反射循环 :208-221。**零漂移论证面**（34-PATTERNS §10 沿用）：反射只测 `Mpv`/`Player` 两类，thumbnail 新类不在 `_baseline` 键内天然不可见。**移植方式：** 台账的「冻结测试结果」证据列 = `dart test test/api_freeze_test.dart`（PERF-03 复绿门前置跑一次 + 删除后再跑一次，两行结果都入账）；**若删除触及 ForTesting 缝**（如给 L3 加 `@visibleForTesting` 注解——不动成员名集合，`_baseline` 零改动；但**新增**缝必须照 `_seams` :28 / `_extensionSeamsPhase32` :51 只增先例登记）。红线沿用：绝不删除/改写 `_seams`/`_baseline` 既有行。

### 7. PERF-03 删除执行 + 复绿门（service）

**Analog（执行节先例——每删一条证据一行）：** 29-TRIAGE.md §3。执行权威声明（:126 摘录逐字）：

```markdown
**Executed by:** plan 29-05 Task 1, 2026-12-03, start HEAD `9321448` ... Authority: section 2.1 (checkpoint-approved DC-1..DC-3, locked 2026-12-03, "and nothing else"). Every candidate was re-verified against the CURRENT tree before removal ... plus a live `get_impact_radius_tool` ... per candidate.
```

**机械后果披露先例（:134 逐字——删符号连带删孤儿 import 是同一删除的一部分）：**

```markdown
**Mechanical consequence (in-scope, Rule 1):** DC-1's deletion left `import 'dart:io';` (tar.dart:10) with zero remaining users (`gzip` :79 and `File` :78 were its only users in the file) — removing the unused import is required to keep `dart analyze` clean and is part of the DC-1 deletion, recorded here for evidence completeness.
```

**晚发现纪律（:136 逐字）：**

```markdown
**Late findings:** none — ... Any dead symbol discovered after this point is a late finding: annotate here, do NOT delete (needs a new checkpoint).
```

**复绿门清单 = ROADMAP SC3 :682 逐字：**「analyzer（`--fatal-infos`）、三包测试、三平台真实 libmpv 测试与 integration test 复绿；golden 复验零非许可改动（本地门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）」。**移植方式：** 每个 plan 的删除任务 = 逐条重验（当前树 grep + impact radius）→ 删除 → 机械后果披露 → 四门复绿证据逐字入账。**CLN-1 阶段注意原文**（ROADMAP:692 逐字，见保护面纪律节）：「删后跑三平台真实 libmpv 测试与 integration test，**而不只是 analyzer**」——analyzer 绿不足以放行，这是 29 期没有的加严（29 期删的是非 FFI/非测试面符号；35 期候选面更宽）。

### 8. PERF-03 golden 复验门（config）

**Analog（34-PATTERNS S11 全文沿用，tracked 面已按当前 HEAD 复核）：** tracked 校验面 = `native/tests/golden/*.txt`（api_override/chain/fault/linux_chain/sw 等）+ `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`；命令面 = `bash build/phase24/goldens/run_all.sh` + `sha256sum -c`（run_all.sh 为 untracked 本机脚本，只写命令）。32 期复验证据形态先例：32-05 执行记录「run_all.sh 13 套件 ALL rc=0 + sha256sum -c 全 15 行 OK（evidence/golden-2026-12-11/ 本地不提交、忽略规则零改动）」。**移植方式：** 删除动作后 + 阶段收尾各复验一次（SC3 与里程碑门禁 :724「golden / 门禁复验以 Phase 35 结束时的最终代码树为准」）；golden 证据目录落 `.planning/phases/35-perf/evidence/`（gitignore 内，不提交——32 期先例）。

### 9. PERF-04 优化项（service，条件性——仅基线证实后）

**Analog A（「先测量后动手」纪律原文）：** `.planning/v0.1.1/PLAN.md:89`（逐字）：

```markdown
- 只做 P0 证实的项；不做“看起来更整洁”的重写。
```

**Analog B（基线证实的修复 + 前后数值——v0.1.1 P1 全流程）：** BASELINE.md §3（:129-146 摘录逐字）：

```markdown
**Confirmed:** mpv 0.42 `hwdec-extra-frames=auto` in the Vulkan zero-copy path
adds ~50 MiB Working Set at 1080p with the Windows 8-slot frame ring.

**Fix (implemented in `Player`):**
- Reuse the existing `on_preloaded` weak-client hook (same place as the software
  thread cap).
- For video pixel area ≤ 1920×1088, set `hwdec-extra-frames=2`; above 1080p keep
  `auto`.
- A user-provided `hwdec-extra-frames` option or a runtime change is never
  overridden.

**Post-fix result:** the full 600 s example + HUD + 0.42 GPL full run peaks at
**234.0 MiB** ... down from 294.1 MiB before the fix. **The hard gate passes.**
```

**Analog C（候选关闭——同量级的反面先例）：** BASELINE.md §2.4（:82-84，已引于 §3）+ `docs/perf/2026-11-07-1080p-memory.md:77-78`（「Model value-equality and lazy-observer work were not implemented: they are not a meaningful memory lever for this scenario.」）。

**移植方式：** 每个优化候选四步：基线证实（§1 采样器归因窗）→ 若证实：外科改动 + 前后数值 + PERF-01 口径复测无回归（PERF-04 逐字）→ 若不证实：台账关闭行（零代码改动，§2.4 形状）。**候选来源**：34 数值驱动的归因梯队（thmb_ladder_driver.dart 的 H1/H2/H4/HA 逐假设单进程隔离法——untracked，形状引用）、P34 deferred 的内存面项（L5 死引擎私有 map 滞留字节、L9 无界增长——健壮性/内存交叉面，是否纳入优化范围是阶段级待裁定 ROADMAP:696「是否把缩略图引擎纳入优化范围」）。**优化若触及 mpv_kit_video**：只允许外科级（保护面纪律，见下）+ 故障注入测试 + golden 重验。

### 10. PERF-05 Mimosa 末次重扫 + 记录（config）

**Analog A（本轮分诊 = PERF-05 的基线引用）：** `deferred-items.md` Mimosa 节（:84-95 摘录逐字）：

```markdown
## Mimosa 深扫分诊（2026-12-18，scan-2026-12-18T06-34-02.830Z-dcc6866bfa7d，seal sha256:6a3eb343…e68）

首次完整完成的深度扫描（此前 scanner_enobufs 系列不再复现；coverage = partial/动态派发调用图缺口，
按纪律不宣称项目整体安全）。**12 条 static finding 全部分诊为零产品面命中**：
...
**产品面（packages/ example/）零 finding。** P35 PERF 期引用本分诊即可，无需重扫（除非产品面再变）。
```

**关键时点推理（planner 必须采纳）：** 该节末句的免重扫条件是「除非产品面再变」——**PERF-03 的删除就是产品面变化**，故末次重扫必须在删除动作完成后执行（那时点重扫才覆盖最终树）。这与 ROADMAP SC5（:684 逐字「Mimosa 完整审计已重新运行（v0.1.9 提交前扫描未完成 `scanner_enobufs`），结果如实记录」）与 31-SECURITY.md:54 的挂起声明闭合：

```markdown
**Scope note (honesty):** this verdict covers the phase's threat register and its code-level mitigations as of HEAD `f2241b3`. It is NOT a claim that the whole repository is secure — the milestone-level Mimosa deep scan remains incomplete (`scanner_enobufs`, full re-run planned in Phase 35), ...
```

**Analog B（处置行形态）：** 29-TRIAGE.md MIM 行两例——MIM-431（:19，「HIGH (static advisory) ... fix | Plan 29-04: ...」）与 MIM-vendored（:41 逐字）：

```markdown
| MIM-vendored | HIGH (static advisory) | 11 of 12 Mimosa findings sit in native/mpv/ (TOOLS/*.py, player/javascript/defaults.js) | wontfix-excluded | Vendored upstream tree = protected surface (BUGCLN-01); not in the release-audit surface; Mimosa report itself marks them vendored-upstream. Listed and excluded with reason per BUGCLN-01 "触及保护面的清单条目全部剔除并注明理由". |
```

**移植方式：** PERF-05 = 重扫（scan id + seal sha256 落档）→ 逐 finding 分诊（vendored/native 树排除理由沿用 MIM-vendored 形状；tools/ dev-CLI 误报类沿用 34 期 `check_route_probe.py:494` 分诊形状）→ 结果节末尾照 deferred-items :95 的「P36 期引用本分诊即可」句式给下一阶段留引用面。**扫描产物**（`.mimosa/reports/`）不提交，tracked 记录只有分诊文档。**覆盖口径诚实纪律**（deferred-items :88 逐字）：「coverage = partial/动态派发调用图缺口，按纪律不宣称项目整体安全」——末次重扫的记录同样不得宣称整体安全。

---

## Shared Patterns

### S0. 保护面纪律（逐字收录——本阶段所有分类动作的上位约束）
**Source:** `.planning/ROADMAP.md`
**Apply to:** PERF-02 台账每一行 + PERF-03/04 全部改动 + PERF-05 分诊

里程碑约束原文（ROADMAP:476 摘录逐字）：

> **保护面（用户硬约束）**：统一 `RenderBackend` 生命周期、平台原生图形后端与 golden 测试不得删除、不得改架构与状态机；仅允许缺陷级外科修复——Phase 32 / 33 在许可内施工，Phase 35 只能把 `mpv_kit_video` 的候选分类为「外科级」或剔除并注明理由。每项外科改动配故障注入测试 + golden 重新验证；本地 golden 门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`。公共 API 只增不破（API-freeze 反射测试对既有签名零变化）；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结。

SC2 原文（ROADMAP:681 摘录）：

> 候选逐条相对保护面分类——`mpv_kit_video` 内只允许「外科级」或「剔除并注明理由」。

阶段注意原文（ROADMAP:691-696 逐字摘录）：

> - 清理对象与发布门禁的内存数值都必须是最终代码树上的（清单才能覆盖被 Phase 31–34 变成不可达的代码）。
> - 误删风险（CLN-1）：只被 FFI 回调、`@pragma('vm:entry-point')`、测试、example 或文档引用的符号不可删；删后跑三平台真实 libmpv 测试与 integration test，而不只是 analyzer。
> - 不用 Working Set 单一指标判断优化效果（同时看 Private Bytes / 提交量）；构建体积优化（strip / LTO / gc-sections）不在范围（Out of Scope）。

**CLN-1 四类的当前仓内实况（映射时已核验）：**
- **FFI 回调类**：实存——`_onWakeup`（`core/mpv.dart:744`，NativeCallable.listener tear-off）与 `_onRequest`（`core/stream_bridge.dart:258`）正是 29 期 graph 假阳性两行（29-TRIAGE :84-85）；任何 dead_code 工具命中它们 = 已知假阳性，照单排除。
- **`@pragma('vm:entry-point')` 类**：**当前全仓 packages/ example/ native/ 零命中**（`git grep -rn "vm:entry-point"` 已核验为空）——此类别现阶段为空集，但台账扫描时必须留一步复验（未来 P34 面或后续提交可能引入）。
- **测试引用类**：实存且已锁定一个具体冲突——见 S3 红线。
- **example / 文档引用类**：29 期 Scope D 先例（77 hits 全活：框架 override 假阳性 62 + grep 验活 15，29-TRIAGE :108）；文档引用 = CHANGELOG/README/docs 提及的符号（29 期曾以「definition + CHANGELOG mention」计 refs=2，:77-78）。

### S1. 双指标口径（WS 门 + Private Bytes 归因）
**Source:** ROADMAP:693（逐字见 S0）+ BASELINE.md:18-20（「Working Set is the gate metric; private memory is recorded for attribution only」）+ BASELINE.md:43（「Private memory (not the gate): dev.9 ~530–600 MiB; 0.42 ~570–650 MiB」）
**Apply to:** PERF-01 采样脚本 + PERF-04 前后数值
门禁判读只用 WS；Private Bytes / 提交量随每窗采集、只进归因节。**禁止**用 Private Bytes 单独宣布优化成功，也禁止只报 WS。

### S2. 数值证据行 + 门限注释（32 期形态）
**Source:** `mpv_test.dart:508-514`（计算来源注释）+ `:532-542`（C5-PROBE 紧凑行）+ thmb_numeric_driver.dart:1-12（「single collection, no re-run-to-best」）+ 34 期误配丢弃先例（:106-112）
**Apply to:** PERF-01 基线数值 + PERF-04 前后数值
每数值行带：计算来源注释（门限怎么来的）、单次采集声明、误配/废弃 run 丢弃并记附录（不静默重跑）、键序即契约的紧凑 token。**里程碑红线沿用**：禁 sleep / retry / 重跑直到绿——方差门槛的「重复采样」是**独立多次采集取分布**，与「重跑直到过门」不同：每次采集都如实入账，门槛在采集前定死（裁定面）。

### S3. L3 删除候选的分类红线（CLN-1 × 公共 API 只增不破 的交叉张力）⚠ planner 必裁
**Source:** `thumbnail_models.dart:207-223`（advance/cancelOne/copyWith）+ `mpv_kit.dart:52`（wholesale 导出）+ 34-REVIEW.md:119-120 + ROADMAP:476/692
**Apply to:** PERF-02 台账 L3 行
实证（git grep 已核验）：三成员生产零消费，唯一消费者是 `packages/mpk_kit/test/thumbnail_cache_test.dart:153-168`（引擎直接构造 `ThumbnailProgress`，thumbnail_engine.dart:356/:364/:418）。**两条上位约束在此交叉：** (a) CLN-1 逐字——「只被 …测试… 引用的符号不可删」；(b) 里程碑约束——「公共 API 只增不破」（成员在 wholesale 导出面上，删除 = API 收缩）。34-REVIEW L3 自己给的出口（:120 逐字）：「标注 `@visibleForTesting` 或删除」。**planner 裁定面**：@visibleForTesting 注解路线（零删除、零 API 变化、CLN-1 合规——34 期 `Anime4k.forTesting` 同款缝先例 `anime4k.dart:157-160`）vs 删除路线（需在台账「注明理由」并接受 API 收缩论证）。本文件不裁定，只把张力与两条路线的先例都摆给 planner。

### S4. 台账三证合一（graph + 全仓 grep + analyzer/冻结）
**Source:** 29-TRIAGE.md:55（mandatory disclosure + T-29-02 陈旧图警示）+ :92（「`dart analyze packages/mpv_kit`: **No issues found** — corroborates the all-false-positive classification」）+ ROADMAP:695（「台账证据仍以全仓 grep 含 example / test、导出清单、冻结测试结果为准」）
**Apply to:** PERF-02 每个候选行
工具命中只是线索；**入账证据** = 全仓 grep（含 example/test）refs 计数 + 导出清单 flag + analyzer/冻结结果。graph 陈旧（head_matches_build: false）时逐候选对当前树重验（29-TRIAGE §3 :126 同款）。

### S5. 用户锁定检查点（清单呈报 → 逐条锁定 → 才执行）
**Source:** 29-TRIAGE.md:4（「Section 1 PRESENTED — awaiting the user's item-by-item lock」）+ :45（「**LOCKED** — Checkpoint answer recorded verbatim: "locked" (option `lock-as-tabled`)」）+ :55（「deletion belongs to plan 29-05 after checkpoint approval」）
**Apply to:** PERF-02→PERF-03 次序
删除动作的合法授权 = 锁定的台账行（「and nothing else」边界）；台账锁定后发现的死符号 = late finding：只注记不删（:136 逐字见 §7）。

### S6. Perf 文档树口径证明
**Source:** BASELINE.md:5（「**Tree:** `89761501b5eb82328932a52f72ef7b7c1a9f7d3f`」完整 sha）+ ROADMAP:691（逐字见 S0）+ :724（「golden / 门禁复验以 Phase 35 结束时的最终代码树为准」）
**Apply to:** PERF-01 文档 + PERF-04 复测 + 阶段收尾
每份数值文档头注带完整 commit sha；「最终树」的三种时点要分开记账：**基线树**（P31-34 完成后、35 删除前——c6343cd 即此树）、**删除后树**（PERF-03 复绿门对象）、**收尾树**（golden 复验 + PERF-05 末次重扫 + Phase 36 发布门对象）。PERF-04 的「复测对比 PERF-01 无回归」把基线树数值作为对照基准。

---

## P34 遗产清单（Phase 35 必须消费的本期新事实）

1. **P34 新增产品面进入最终树**：`packages/mpv_kit/lib/src/thumbnail/` 四文件（thumbnail_engine/cache/compat/models.dart）+ `packages/mpv_kit_video/lib/src/thumbnail/` 四文件（mpv_thumbnails/thumbnail_image/thumbnail_provider/thumbnail_widget.dart）+ `player/models.dart` 增量（MpvScreenshotFormat、screenshot format 参数）+ 两 barrel 的 thumbnail 导出行（mpv_kit.dart:49-52、mpv_kit_video.dart:16-19）——**全部是 PERF-02 死代码扫描对象与 PERF-01 基线测量对象**（基线若含 example 缩略图操作即被计入；引擎是否纳入优化范围 = 待裁定）。这些文件是 Phase 31–34 中「变成不可达/新增」的代码，29 期扫描时不存在——清单必须重扫而不复用 29 期结果。
2. **34-REVIEW 14 条 deferred**（`.planning/phases/34-thmb/deferred-items.md:35-71`，每条链回 34-REVIEW.md 分节）：**L3（advance/cancelOne/copyWith 生产零消费，deferred-items:49-50）是 PERF-02 台账的直接删除候选**——但受 S3 红线双重约束（测试引用类 + 公共导出面）。其余 13 条按台账分类：M3/M4/L1/L2/L6/L7 等 defect/doc 面 → 「关闭」或「外科级」论证行（不是死代码）；L5/L9/L10/L12 内存/生命周期面 → PERF-04 候选来源（是否纳入 = 待裁定「是否把缩略图引擎纳入优化范围」）；L4/L8/L11 → 关闭行。**逐条链入台账，不允许静默丢弃。**
3. **dispose_probe 易态家族**（WINDOWS.md #16（:33 行，本机 5 崩溃细胞 + 10-11 行采集低于 12 行地板，已被 throwaway-worktree 证明与 34-02 无关）+ WINDOWS.md 行 22（:39 行，run 50240731125 的 linux ×2 Dart 348/1 = 同家族首次在 hosted linux 显形，「recorded open for a dedicated dispose_probe-hardening cycle」））：**非死代码、非产品面**——PERF-35 台账可作为「测试基建加固候选」登记（deferred-items :3-32 两节是登记文本先例），是否在 35 期处置由 planner 裁定；若不动，保持 open 归 32-01 维护者（WINDOWS #16 原文）。
4. **Mimosa 深扫已完成并分诊**（deferred-items:84-95，scan-2026-12-18T06-34-02.830Z-dcc6866bfa7d，seal sha256:6a3eb343…e68）：12 条 static finding 全部零产品面命中（11 vendored + 1 dev-CLI 误报）——**本轮分诊是 PERF-05 的基线引用**；PERF-05 的末次重扫必须在 35 期删除动作完成后（免重扫条件「除非产品面再变」被删除动作触发；见 §10）。同时注意 `.mimosa/` 为 untracked 本机态，tracked 引用面只有 scan id + seal + 分诊文档。

---

## No Analog Found

| 交付物 | Role | Data Flow | Reason / Planner 指引 |
|------|------|-----------|------------------------|
| PERF-01 方差门槛数学（重复采样的分布/阈值判据） | config（裁定面） | batch | **仓内零先例**：v0.1.1 是单次 600 s 采集 + 双 bundle 对照（不设方差判据）；32 期 T-BLOCK 用 factor=10/25 覆盖未知波动 + caveat 标注（「macOS busy 两 run 差一个量级（34850 vs 108780）= runner 波动实证」，ROADMAP:588）——**量级级波动有实证，方差门槛数值无先例**。这是 ROADMAP:696 明列的阶段级待裁定（「方差门槛」）。planner 可参照的最近似形状：C5 factor 法（先实测 → 乘余量因子 → caveat 写明未测腿）与 thmb 驱动的「双窗配对同 run 采集」（同进程内配对消进程间方差）。**风险吸收建议**：门槛裁定先用少数重复采集（如 ≥3）实测分布再定数值，并把 caveat 写法照抄 32 期。 |

其余 10 个交付物全部有仓内先例；本阶段无「机制无先例」文件。

---

## Metadata

**Analog search scope:** `.planning/v0.1.1/`、`.planning/milestones/v0.1.9-phases/29-bugcln/`、`.planning/phases/{31-flke-playlist,34-thmb}/`、`.planning/tmp/thmb-03/tool/`（untracked，形状引用）、`packages/mpv_kit/{lib/src/thumbnail,test,lib}`、`packages/mpv_kit_video/lib/`、`docs/perf/`、`.claude/skills/`（untracked，工具用法）、`.planning/ROADMAP.md`、`.planning/REQUIREMENTS.md`、`.planning/WINDOWS.md`、`native/tests/golden/`
**Files scanned:** 约 30 个（git ls-files 5 批 + git grep 6 次 + wc/head 4 次 + 全文/分段 Read 11 次）
**Reads consumed:** `34-PATTERNS.md` 全文、ROADMAP（:460-589、:655-739）、REQUIREMENTS PERF 行、`deferred-items.md` 全文、`29-TRIAGE.md` 全文、`BASELINE.md` 全文、`docs/perf/2026-11-07-1080p-memory.md` 全文、WINDOWS.md（:1-45）、`thmb_numeric_driver.dart` 全文、`thmb_ladder_driver.dart` 头部、`mpv_test.dart`（:500-560）、`thumbnail_models.dart`（:195-234）、`api_freeze_test.dart` 关键行、两 barrel 全文、`34-REVIEW.md`（:112-141）、CLAUDE.md 全文、refactor-safely SKILL.md 全文
**Tracked-source gate:** 模拟面全部 tracked；四个 untracked 陷阱（thmb scratch 驱动、p0 采样脚本、skills、.mimosa/）已排除出模拟/编辑对象面并逐一注明（见文件头 Tracked-source gate 节）；golden 双路径（tracked 证据 sha vs untracked 本机 runner）已精确区分。
**Line drift note:** 相对 34-PATTERNS（af05625 映射），`api_freeze_test.dart` 行号整体漂移（`_seams` :31→:28、`_extensionSeamsPhase32` :47→:51、`_baseline` :74→:57——P34 落地所致）；本文件行号全部按 `c6343cd` HEAD 重新核对。`mpv_test.dart` C5 组 :508-543 与 34-PATTERNS 一致（无漂移）。
**Pattern extraction date:** 2026-12-18
**Planner 输入衔接:** 阶段级待裁定三件（ROADMAP:696 逐字）：(a) `mpv_kit_video` 死代码候选相对保护面的分类（只允许外科级）——本文件供分类纪律与 29 期整体排除的反面先例；(b) 方差门槛——No Analog Found 节给了最近似形状与风险吸收建议；(c) 是否把缩略图引擎纳入优化范围——deferred L5/L9/L10/L12 与 thmb 梯队假设是候选来源清单。S3 的 L3 双约束裁定（@visibleForTesting vs 删除）也需 planner 定稿。本文件只供形状与先例，不定裁定。
