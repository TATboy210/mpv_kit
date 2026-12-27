---
phase: 34-thmb
plan: 07
subsystem: example PlaylistSection thumbnails + THMB-03 numeric acceptance + protection-surface gates
tags: [thumbnail, example, playlist, human-verification, numeric-acceptance, working-set, vd-lavc-threads, golden-gate, api-freeze, lifecycle-soak, showstopper]
requires:
  - "34-06 (MpvThumbnails facade + MpvThumbnailView three-state widget — the example consumption face)"
  - "34-04 (real mode-A ThumbnailEngine: fetch/pregenerate + MpvWorkerFetchAdapter pinned worker option set)"
  - "34-DECISIONS.md §A D2 (budget row — the numeric backfill target)"
  - "build/phase24/goldens/run_all.sh (untracked run-only gate) + .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256"
provides:
  - "example PlaylistSection ThumbnailBlock: MpvThumbnails facade consumption (on-demand cells + whole-table pregenerate progress text) — THMB-09 example half (commit 371a902)"
  - "THMB-03 Windows numeric acceptance record in 34-VALIDATION.md — verdict FAIL, stop-and-report (D2 NOT confirmed, no revision line appended)"
  - "Root-cause attribution (hypothesis ladder, diagnostic only): worker pins hwdec=no and no vd-lavc-threads -> mpv default 16 frame threads -> one 4K HEVC Main10 software-decode round ≈ +710~745 MB; threads=2 ≈ +219~233 MB"
  - "Protection-surface gate sweep, single run at 371a902: golden 13 suites ALL rc=0 + 15/15 sha OK; both packages analyze clean; mpv_kit 325/17/1 (only dispose_probe, WINDOWS #16 baseline); mpv_kit_video 105; api_freeze zero drift; lifecycle soak green"
affects:
  - "Phase 34 closeout — blocked on the user ruling for THMB-03 (fix plan -> single re-collection -> independent gates -> native-verify dispatch -> /gsd:verify-work)"
  - "34-DECISIONS.md D2 — a dated revision line is pending the user ruling (NOT appended by this plan)"
tech-stack:
  added: []            # zero new dependencies (T-34-SC honored)
  patterns:
    - "32-phase numeric gate form: threshold comment states the computation source; paired windows in ONE driver run; single collection, no re-run-to-best"
    - "hypothesis ladder: one process per rung (Working Set only accumulates inside a process), one hypothesis per rung, scratch replica validated against the real engine before thread-spectrum rungs"
    - "instrumented device check: pre-stated criterion written before the final run, fatal hit-test warnings, FlutterError collector, paired liveness windows (control / on-demand / sweep / control-after)"
key-files:
  created:
    - .planning/phases/34-thmb/34-07-SUMMARY.md
  modified:
    - example/lib/debug_playback_sections.dart
    - .planning/phases/34-thmb/34-VALIDATION.md
decisions:
  - "STOP-AND-REPORT honored: THMB-03 numeric verdict is FAIL; this plan changes nothing under packages/ and appends no D2 revision line (plan rule: the ruling belongs to the user; re-tuning and re-measuring are not done inside this task)"
  - "The example human-check was executed as an agent-driven instrumented run on the real device (not the user's own eyes) — recorded as such, the user's own check stays open"
  - "Scratch instruments (numeric driver, ladder driver, integration-test instrument) are kept LOCAL under .planning/tmp/thmb-03/tool/ for the fix plan's re-collection; never committed"
metrics:
  duration: "~13h wall (06:17-19:20 +08:00), of which ~11.5h was the subagent quota outage; orchestrator in-session takeover ≈ 1h"
  completed: 2026-12-13
  tasks: 3
  files: 2
status: blocked
actuals:
  tokens: 2700         # chars/4 over the realized tracked diff (10731 chars, +302 lines in one file); .planning records excluded
  tasks: 3             # executed; Task 2 ends in the mandated stop-and-report
  commits: 1           # MEASURED: git rev-list --count 3a8cb89..HEAD
plan_head_before: 3a8cb89cc17e9f9a01cafbeb6a3c9da74960a07a
plan_head_after: 371a902a7ee80100da45b2c7bfb252a5f41e9e4a
requirements-completed: [THMB-09]
requirements-blocked: [THMB-03]
coverage:
  - id: D1
    description: "example PlaylistSection ThumbnailBlock — MpvThumbnails facade consumption, on-demand cells, whole-table pregenerate progress"
    requirement: "THMB-09"
    verification:
      - kind: integration
        ref: "cd example && flutter analyze --fatal-infos && flutter test (151 passed with MPV_KIT_LIBMPV_PATH set; 130 passed / 21 opt-in skips without)"
        status: pass
      - kind: automated_ui
        ref: ".planning/tmp/thmb-03/human-verify-run4-final.log (instrumented run on the real Windows device, EXIT=0)"
        status: pass
    human_judgment: true
    rationale: "The plan's human-check names a human watching real playback; the agent's instrumented run covers the same four observation points but is not the user's own check"
  - id: D2
    description: "THMB-03 Windows numeric acceptance — pregenerate-window Working Set increment vs the D2 budget"
    requirement: "THMB-03"
    verification:
      - kind: other
        ref: ".planning/tmp/thmb-03/numeric.log (single collection) -> 34-VALIDATION.md '## Numeric Acceptance (THMB-03)'"
        status: fail
    human_judgment: true
    rationale: "Over-budget numbers are a stop-and-report condition; the D2 budget revision is the user's ruling"
  - id: D3
    description: "Protection-surface gate sweep (golden / both packages / api_freeze / lifecycle soak), single run"
    verification:
      - kind: other
        ref: ".planning/tmp/thmb-03/gates/gate-summary.txt"
        status: pass
    human_judgment: false
---

# Phase 34 Plan 07: example 接入 + THMB-03 数值验收 + 保护面复验 Summary

**One-liner:** example PlaylistSection 缩略图块已接入并在真机上五行核验全过（16/16 出图、失败行显因不崩、进度 16/16、主播放配对连续性）；**THMB-03 数值验收 FAIL**（预生成窗口 Working Set 增量 816,738,304 B，是 D2 预算 111,149,056 B 的 7.35×），根因已对源码归因（worker 未设 `vd-lavc-threads` → 16 帧线程的 4K 软解工作集），按计划规则停下汇报；保护面门禁单跑全绿（mpv_kit 全套件唯一失败为既有 `dispose_probe_test` 基线）。

**计划状态：`blocked`** —— success criteria 中「THMB-03 数值验收达标」未满足；修复要改 `packages/`，超出本计划「只动 example 与 .planning 文档」的范围，待用户裁定。

## 执行形态披露（谁做的）

- **Task 1 的接入提交**由 34-07 executor 子代理完成（`371a902`，2026-12-13 06:41 +08:00）。
- executor 随后以 **`[1310][您已达到每周/每月使用上限，您的限额将在 2026-12-17 22:53:35 重置。]`** 终止（发生在 Task 2 数值采集之后）。**子代理（executor / Nyquist / security / code-review / verifier）在 2026-12-17 22:53:35 之前不可用。**
- 此后的全部工作（T1 真机核验、T2 归因阶梯与附录、T3 门禁单跑、本 SUMMARY）由**编排器在本会话内直接执行**。因此：本计划**没有**独立门禁代理的 Nyquist / security / code-review 结论，也没有 verifier 结论——编排器自审不等于独立审计，这点不作掩饰。

## Performance

- **Duration:** 墙钟约 13 h（06:17 → 19:20 +08:00），其中约 11.5 h 为子代理配额中断；编排器现场续作约 1 h（18:22 → 19:20）
- **Tasks:** 3（均已执行；Task 2 按规则止于停下汇报）
- **Files modified（入库）:** 1（`example/lib/debug_playback_sections.dart`，+302 行）；另回填 `.planning/phases/34-thmb/34-VALIDATION.md`

## Accomplishments

- example PlaylistSection 缩略图块：持有 `MpvThumbnails`（app-holds，构造零副作用 → `start()`），三态 widget 条目渲染，整表预生成进度文本行，拆除路径 `dispose()`。
- THMB-09 example 面真机核验：最终仪器 run4 五行全过，证据冻结（sha256 入 `evidence-freeze.sha256`）。
- THMB-03：单次采集判定 **FAIL**；根因经假说阶梯归因并落到 mpv 源码行；数值、环境、门限来源、作废采集、归因、D2 回填结论全部入 `34-VALIDATION.md` 附录。
- 保护面门禁单跑留档；VALIDATION Per-Task Map 状态列与 Manual-Only 三行已回填。

## Task Commits

1. **Task 1: example PlaylistSection 缩略图接入** — `371a902` (feat) —— 仅 `example/lib/debug_playback_sections.dart`（+302）
2. **Task 2: THMB-03 数值验收** — 无入库提交（按设计：数值与结论只落 `.planning/` 文档；`34-DECISIONS.md` 未改）
3. **Task 3: 保护面门禁复验** — 无入库提交（只运行不修改）

**Plan metadata:** `3a8cb89` (docs: 34-05 parity 计划收口 = 本计划前头)

## Files Created/Modified

- `example/lib/debug_playback_sections.dart` — `ThumbnailBlock`（PlaylistSection 内）：`MpvThumbnails(widget.ctx.player)` + `start()`，`_box = (320, 180)`，96×54 单元格经 `MpvThumbnailView` 三态渲染，进度文本 `预生成 N/16（失败 M）`，`dispose` 路径调 `thumbs.dispose()`
- `.planning/phases/34-thmb/34-VALIDATION.md` — 新增 `## Numeric Acceptance (THMB-03)` 附录；Per-Task Map Status / File Exists 列、Wave 0 清单、Manual-Only 三行状态回填
- `.planning/phases/34-thmb/34-07-SUMMARY.md` — 本文件

---

## Task 1：example 接入 + 真机核验记录（THMB-09 example 半边）

### 构建门

| 门 | 命令 | 结果 |
|---|---|---|
| 构建门 | `cd example && flutter analyze --fatal-infos` | No issues found! |
| 接入面 | `grep -c "MpvThumbnails" lib/debug_playback_sections.dart` | **6** |
| 既有测试回归 | `cd example && flutter test` | **+130 ~21: All tests passed!**（21 = `debug_api_smoke_test.dart` 的 opt-in libmpv smoke 组，未设 `MPV_KIT_LIBMPV_PATH` 时按既有逻辑显式 skip） |
| 既有测试回归（opt-in 面） | 同上 + `MPV_KIT_LIBMPV_PATH=<hook 构建的 libmpv-2.dll>` | **+151: All tests passed!**（零 skip） |
| 零 integration 文件 / 零 `.github` / 零 `packages` | `git diff --name-only 3a8cb89..HEAD -- example/integration_test .github native packages` | **空**；相关路径无非工具状态的未跟踪文件 |

### 真机核验（真实插件，真实播放，未 mock）

**形态：** 代理驱动的仪器化运行——`integration_test` scratch 仪器驱动真实 example（Windows 桌面，vulkan gpu-next，RTX 4060），不是用户亲眼的人工验证。主播放停在首条 4K 片并以 `MpvLoopMode.file` 循环（4 s 的 360p 片在 keep-open 下到 EOF 会进用户暂停态，会让连续性判据空转）。证据（本地，不提交）：`.planning/tmp/thmb-03/t1-run4-final.log`（`00:59 +1: All tests passed!`，EXIT=0，sha256 `8dfff78f…a14c6`）、`human-verify-run4-final.log`（sha256 `d370f040…c04bc`）、截图 `shots/t1-on-demand.png`（`bcf1b41f…14ad`）、`shots/t1-failure-row.png`（`b8d2ff0b…268a`）。

| 观察点 | 判据 | 实测（run4） | 结果 |
|---|---|---|---|
| 1 可见条目出图 | 开启后可见格全部进入 ready | ready **16** / loading 0 / failure 0（期望 16）；fetch 窗口 9,946 ms | ✅ |
| 2 单条失败显示原因不崩 | 追加不存在的 `missing.mp4` 后恰 1 个 failure 格，显示 typed 原因，应用存活 | failures **1**（期望 1）；文本 `thumbnail failed: corruptOrDrm (probe load ended (error, fileError -13))`；播放列表 17 条 | ✅ |
| 3 整表预生成进度推进 | 进度文本单调递增到 16/16 | `预生成 1/16（失败 0）` → 5 → 7 → 8 → 10 → 12 → 13 → 14 → 15 → **`16/16（失败 0）`**，7,229 ms；扫完 ready 16 | ✅ |
| 4 主播放无可感知卡顿 | 见下「连续性判据」 | 对照 84 样本 / 1 停滞（1.19%）；按需窗口 33 样本 / **0** 停滞；预生成窗口 23 / **0**；对照后 35 / **0**；VO 与解码丢帧**全程 0** | ✅ |
| 拆除 | 关闭后 0 格、应用存活 | ready 0 / failure 0，`app_alive: true` | ✅ |

**连续性判据（liveness）：** (a) 每个缩略图窗口的停滞样本占比 ≤ 对照 + 0.10，且无连续 ≥ 2 个停滞样本；(b) 丢帧只记录、不设门。各窗口：对照 12,030 ms 内播放位置推进 11,601 ms；按需窗口 9,949 ms 内推进 8,567 ms；预生成窗口 7,235 ms 内推进 5,700 ms。截图中的 HUD 交叉核对：`paused=false, pos=4.005/10.00s, hwdec=vulkan, 3840x2160, dropped=0`。

**诚实边界：**
- 判据写定于 run1–3 的仪器迭代之后、run4 数据之前——对 run4 是事前声明，对整个迭代序列不是。
- **单次运行。** 被作废的 run3（粗粒度记账）曾在缩略图窗口内记录到单次 VO 丢帧（5 s 对照内为 0），run4 全程为 0。丢帧面存在运行间波动的迹象，样本 1 次，不下「零丢帧」结论。
- 仪器字段 `control_window_ms=46940` 是两个对照对象 stopwatch 生命期之和（到配对判定才停表），不是采样窗口；实际采样对照时长 = 12,030 + 8,185 = 20,215 ms（84 个样本）。
- 框架错误仅一种：383 次既有 debug-only ListTile 背景色断言（`169999b`，2026-12-02 引入，与缩略图无关）。
- 外观项：失败原因文本在 54 px 单元格内溢出。
- 被作废的 run2 / run3（测试失败路径）在输出结束后 `flutter test` 宿主进程未退出，已手动终止；不作为产品结论。

**四次运行全披露：**

| 运行 | 结果 | 作废原因 |
|---|---|---|
| run1 | 作废 | 点「追加」未命中（被 ListView 裁剪）→ 追加未发生；286 次框架断言转储 |
| run2 | 作废 | 失败文本读取为空（key 在 `Text` 自身）；主播放处于 keep-open 暂停态 → 连续性判据空转 |
| run3 | 作废（仪器缺陷） | 粗粒度丢帧记账漏掉逐文件计数器复位；`expect()` 早于恢复 `FlutterError.onError` → 绑定断言；拆除步骤一次未解释的点击未命中 |
| run4 | **采用** | 判据先行、复位感知记账、点击未命中设为致命、`expect` 前恢复处理器 → All tests passed |

（各次日志与截图：`t1-run1-discarded-tap-miss.log`、`human-verify-run{1,2}-discarded.log`、`human-verify-run3.log`、`t1-run2-discarded-paused-main.log`、`t1-run3-instrument-defects.log`、`shots/*-run{1,2,3}.png`。）

### 用户亲验指引（可选，步骤即上表观察点）

1. `cd example && flutter run -d windows`
2. F10（底栏「API 调试面板 (F10)」）→ 展开「播放列表与章节」→「打开列表」（加载 route_samples 16 条）
3. 点「缩略图 开」：可见条目逐格从占位变为缩略图；滚动时继续出图
4. 「要追加的 URL」填一个不存在的路径（如 `missing.mp4`）→「追加」：该行显示 `thumbnail failed: …`，应用不崩，其余条目照常
5. 观察进度行 `预生成 N/16（失败 0）` 走到 16/16，同时主播放画面与 HUD `dropped` 无异常
6. 点「缩略图 关」：格子清空，应用存活

（预期噪音：调试面板的 ListTile 背景色断言会刷调试控制台，既有问题。）

---

## Task 2：THMB-03 数值验收 —— **FAIL，停下汇报**

完整附录见 `34-VALIDATION.md` → `## Numeric Acceptance (THMB-03)`。摘要：

| 窗口 | Working Set 峰值 | 解码丢帧 | VO 丢帧 | 时长 |
|---|---|---|---|---|
| baseline（主播放循环，无缩略图引擎） | 342,593,536 | 0 | 0 | 20.0 s |
| pregenerate（同一播放 + 整表预生成 16/16） | **1,159,331,840** | 0 | 0 | 4.222 s |

- **增量 816,738,304 B（779.0 MiB）> D2 预算 111,149,056 B（106 MiB），7.35×** → ❌
- 绝对峰值 1,159,331,840 B > 250,000,000 B（SI）/ 262,144,000 B（二进制）→ ❌
- 丢帧率 0.0/s ≤ 0.0/s → ✅
- **判定 `verdict: fail`**。单次采集，未重跑择优；首次运行因驱动把主播放误设为 `hwdec=no` 作废并留档（量级一致：增量 828,956,672 B）。

**疑似原因（已归因）：** 增量主体是 **worker 对 4K HEVC Main10 的软件解码工作集**。worker 钉住 `hwdec=no` 且未设 `vd-lavc-threads` → mpv 默认 `threads=0` → `av_cpu_count()+1`、上限 16（`native/mpv/common/av_common.c:205-223`；选项声明 `native/mpv/video/decode/vd_lavc.c:118`；应用点 `:816`）。本机 16 逻辑处理器 → 16 帧线程。

| `vd-lavc-threads` | 首个 4K 回合增量（相对 360p 平台） | 4K 回合中位 | 360p 回合中位 |
|---|---|---|---|
| 默认（16） | ≈ +711 ~ +745 MB | 1045 ~ 1158 ms | 97 ~ 119 ms |
| 4 | ≈ +299 ~ +313 MB | 1055 ms | 未采 |
| **2** | ≈ +219 ~ +233 MB | 1226.5 ms | 未采 |
| 1 | +242,016,256 B（实测前值 281,636,864 → 峰值 523,653,120） | 1833 ~ 1987 ms | 79.5 ~ 85 ms |

被阶梯否定的假说：全分辨率截图（缩到 320×180 不改变量级）、主播放（无主播放的 worker-only 进程同样复现）、多源累加（后 3 个 4K 源合计只再涨约 90 MB）。

**真实应用交叉核对（同批采集，非验收数值）：** example 停驻 619,520,000 B → 按需出图峰值 1,411,039,232 B（+791,519,232 B）→ 整表预生成峰值 1,507,520,512 B（+888,000,512 B）→ 关闭后 684,666,880 B。即：真实应用里打开含 4K HEVC 片的播放列表缩略图，进程内存上涨约 0.8 GB。

### 停下汇报记录与待裁定事项

本计划**未**改 `packages/`，**未**向 `34-DECISIONS.md` 追加 D2 修订行，**未**自行调参重测。需要用户裁定：

1. **D2 预算模型缺「解码项」。** 106 MiB 只含 LRU + demuxer。解码工作集随分辨率 × 位深 ×（帧线程数 + 参考帧数）缩放；**即使线程上限 = 1，一行 4K Main10 仍 +242,016,256 B（预算的 2.18×）——单靠线程上限无法把 4K Main10 压回 106 MiB。**
2. **绝对 250 MB 读法在进程级不可达。** worker-only 进程只跑 360p 时峰值已 292–296 MB；研究原文的主语是「每个 headless core」，应理解为单核可归因增量而非宿主进程整体。
3. **研究前提修正。** 研究预判「全分辨率 4K 帧击穿门禁」并以缩图为对策；实测缩图无效，真正的驱动项是解码工作集。

**建议处置（供裁定，未实施）：**

- **方案 A（推荐）：** 另立修复计划——在 `MpvWorkerFetchAdapter._workerOptions` 钉入 `vd-lavc-threads=2`（mpv 侧选项，零新依赖；4K 回合约慢 17%，360p 无惩罚），同时 D2 追加带日期修订行（不改写原行）：预算加入解码项，并把绝对门读法明确为单核可归因增量；修复后验收对**单次重采**，并用同一仪器复跑 example 观察面。
- **方案 B：** 维持 106 MiB——worker 对超过阈值分辨率的源直接返回 typed failure（这些行无缩略图）。产品取舍。
- **方案 C：** worker 走硬解——研究已列为 Out of Scope。

---

## Task 3：保护面门禁复验（单跑，HEAD `371a902`，2026-12-13 18:58–19:04）

| # | 门禁 | 命令 | 结果 |
|---|---|---|---|
| G1 | golden 本机门禁（只运行） | `bash build/phase24/goldens/run_all.sh` | 13 套件全 rc=0，末行 **`ALL rc=0`** |
| G1 | 冻结清单 | `sha256sum -c …/golden-freeze-29.sha256`（仓库根） | **15/15 OK**，非 OK 行 0 |
| G2 | mpv_kit analyze | `dart analyze --fatal-infos` | No issues found! |
| G2 | mpv_kit 全套件 | `dart test` | **325 passed / 17 skipped / 1 failed** —— 唯一失败 `dispose_probe_test.dart` ten-segment（collected 10 C5-PROBE rows < 12 行下限）= **WINDOWS #16 既有基线**（34-01 266/17/1、34-04 317/17/1、34-05 324/17/1 逐计划复现；本阶段未触碰该文件），按本阶段既定 named-gate 协议不计入门禁账 |
| G3 | mpv_kit_video analyze | `flutter analyze --fatal-infos` | No issues found! |
| G3 | mpv_kit_video 全测试 | `flutter test` | **+105: All tests passed!** |
| G4 | api_freeze | `dart test test/api_freeze_test.dart` | **+1: All tests passed!**（零漂移）；mpv_kit_video 无 api_freeze 测试文件（沿 33-06 形态） |
| G5 | lifecycle soak 单跑 | `dart test test/lifecycle_test.dart -t lifecycle --run-skipped` | **+1: All tests passed!**（00:13） |

- **门禁前后保护路径 `git status` 逐行一致**（只运行未修改）；计划前头以来 tracked diff 仅 `example/lib/debug_playback_sections.dart`。
- golden_vk 行内的 `GOLDEN timing-info scenario=vk-gpu-timeout wait-ms=999 backoff-ms=110 retry-ms=1109` 是测试每次必打的信息行（`native/tests/video_renderer_golden_vk.cc:387`），该套件 rc=0、`GOLDEN ok scenarios=8`。
- 全套件运行前做过一次前置检查 `dart test test/mpv_test.dart`（+32，libmpv 加载冒烟，确认本 shell 下 `dart test` 能加载库）——是另一文件，不是任何门禁的重跑。
- **计划 Task 3 的 `<automated>` 链在本机形式上为红**：链中 `dart test … | tail -1 | grep -q "All tests passed"` 因上述既有失败不成立（日志末两行为 `Some tests failed.` 与提示行）。与 34-01/34-04/34-05 同一情形，如实记录，不重跑。
- S13 parity 记录在本次全套件中逐字段复现（`evidence/parity-windows/parity-fields.md` 被重写，内容与 34-05 记录一致）：图像片六字段双侧通过；视频片 shell 侧 `shell-extract-fail`（`0x8004B200`）——**该机面仍待用户裁定**。

### hosted 缺口清单（如实）

- S13 的 Linux/macOS parity = `pending(hosted)`，记录不门禁；macOS CI recorded-not-gated。
- **Phase 34 的提交尚未推送**（origin 在 `fe8b0c0`）——hosted CI 腿对 Phase 34 零运行，VALIDATION 中的 green 均为本机 Windows 证据。
- Windows CI `0xc0000135`（WINDOWS #15）未解。
- `dispose_probe_test` WINDOWS #16 基线未解（`deferred-items.md`）。

### native-verify 交接行

**阶段门禁本地面未全绿（THMB-03 数值验收 FAIL）——native-verify 派发与 `/gsd:verify-work` 暂不交接。** 待用户裁定 → 修复计划 → 验收对单次重采通过后，再按「单次 native-verify 派发（attempt 1 判定，不重跑）→ `/gsd:verify-work`」交接。独立门禁代理（Nyquist / security / code-review / verifier）在 2026-12-17 22:53:35 前不可用。

## Decisions Made

无超出计划的决策。D2 修订行、`packages/` 改动均属用户裁定面，本计划未动。

## Deviations from Plan

### Auto-fixed Issues

**1. [流程] 编排器接替 executor 与门禁代理**
- **Found during:** Task 2 之后（executor 以配额错误 `[1310]` 终止）
- **Issue:** 计划默认由 executor 执行、独立代理跑 Nyquist / security / code-review / verifier；子代理在 2026-12-17 22:53:35 前全部不可用
- **Fix:** 编排器在本会话内直接完成 T1–T3 的剩余工作；独立门禁结论留空并如实披露（未以自审冒充）
- **未提交**（无入库改动）

**2. [Rule 1 - 仪器] Task 1 人工验证以代理仪器化运行执行**
- **Issue:** 计划的 `<human-check>` 指向人眼真播验证
- **Fix:** 以真实设备上的仪器化运行覆盖同一组观察点并留截图与数据行；记为「代理仪器化核验」，用户亲验列为待办并给出步骤

**3. [Rule 1 - 卫生] 门禁运行环境整理**
- 门禁前把两份 scratch 驱动移出 `packages/mpv_kit/tool/`、把 scratch 仪器移出 `example/integration_test/`（均为未跟踪文件）——保证 `dart analyze --fatal-infos` 与 example 的 tracked 树洁净；scratch 源保留在 `.planning/tmp/thmb-03/tool/` 供修复计划重采复用

**Total deviations:** 3（1 流程 + 2 Rule 1）
**Impact on plan:** 无范围蔓延；入库改动仍只有 `371a902` 一个文件。

## Issues Encountered

- **子代理配额耗尽**（每周/每月上限，2026-12-17 22:53:35 重置）——见上。
- **被作废运行的残留进程：** run2 / run3 的 `flutter test` 进程树在输出结束后仍存活并继续向其（已改名归档的）日志写入；两棵进程树已终止，最终证据在终止前已另存并校验 sha256。
- **mpv keep-open 暂停态**（`native/mpv/player/playloop.c:990-1010`，EOF 时 `set_pause_state(mpctx, true)`）：短片段到 EOF 后主播放进入用户暂停态，会让「主播放连续性」判据空转——仪器改用 4K 片文件循环并在 stall 判定中显式处理暂停样本。
- **逐文件丢帧计数器在循环缝复位：** 增量必须带复位处理地累加（run3 的粗粒度记账缺陷）。

## User Setup Required

无外部服务配置。**需要用户裁定一项：** THMB-03 的处置（上方「建议处置」方案 A/B/C）。

## Next Phase Readiness

**阻塞于 THMB-03 裁定。** 裁定后的路径：修复计划（worker 选项钉入 + 对应 read-back 测试与 `thumbnail_engine.dart` 文档注释更新 + D2 修订行）→ 验收对单次重采 + example 仪器复跑 → 独立门禁（配额恢复后）→ verifier → native-verify 单次派发 → `/gsd:verify-work` → `phase complete`。其后 P35 PERF → P36 REL。

## Threat Model Check

| Threat | 结果 |
|---|---|
| T-34-04（DoS：预生成窗口内存/丢帧） | **门禁本体被触发**：丢帧门通过，峰值增量门 FAIL（7.35×）→ 按处置「超标停下汇报不调参重跑」执行 |
| T-34-SC（Tampering：零新增依赖） | 零安装、零 pubspec 改动 |

## Known Stubs

无。

## Self-Check: BLOCKED —— THMB-03 数值验收 FAIL（停下汇报记录在场）

- Files exist：`example/lib/debug_playback_sections.dart`（`MpvThumbnails` ×6，analyzer 零问题）；`34-VALIDATION.md` 附录标题 `Numeric Acceptance (THMB-03)` 恰 1 处；本 SUMMARY 在位。
- Commit 在 HEAD：`371a902`（`git rev-list --count 3a8cb89..HEAD` = 1）；`plan_head_before` = `3a8cb89…`，`plan_head_after` = `371a902…`。
- Task 1 `<automated>`：通过。Task 2 `<automated>`：通过（记录与判定在场，判定为 fail）。Task 3 `<automated>`：golden / sha / 两包 analyze / mpv_kit_video test 通过；`dart test` 末行检查因既有 `dispose_probe_test` 失败不成立（见上）。
- `must_haves`：「THMB-03 数值结论在 250 MB Working Set 门禁内」**未满足**；其余四条满足。
- THMB-09：example 半边完成；CI 腿 hosted 未跑（分支未推送）；用户亲验待办——`requirements-completed` 只表示本计划的 example 半边交付。

---
*Phase: 34-thmb*
*Completed: 2026-12-13（计划状态 blocked，见上）*
