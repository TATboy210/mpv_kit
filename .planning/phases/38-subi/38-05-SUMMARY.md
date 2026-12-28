---
phase: 38-subi
plan: 05
subsystem: testing
tags: [subtitles, memory, record-only, libass, directwrite, blur, sub-ass-override, sub-files, embedded_srt, conclusions, ladder, subi]

requires:
  - phase: 38-subi（plan 38-01）
    provides: "只读画面载体 test/fixtures/subtitles/embedded_srt.mkv（102,154 B，sha256 03104e92…）；PROOF / PATCH-DRIFT / golden / 通道套件留证原文"
  - phase: 38-subi（plan 38-02 / 38-03 / 38-04）
    provides: "共享助手 test/fixtures/subtitle_probe.dart（realBundleRequired / openAndWaitRestart / seekAndWaitRestart / writeTextFile / embeddedFixture）；P0–P7 证据行；U-A 裁定 a-prime"
  - phase: 37-rout-gsd-skill
    provides: "路由 Skill：门 1 / 门 2、测试卫生四条规则、三档标签、四段式停点呈报格式"
provides:
  - "P8（libass \\blur 重型 .ass 下的 Working Set / Private Bytes）与 P9（DirectWrite：30 次 create/dispose 的 Private Bytes / 句柄）的本机只记录测量 cell packages/mpv_kit/test/fixtures/mem_probe_cell.dart（de9b63e → 修正 89d9f8d；schema subi-mem-1；证据 evidence/mem-blur.txt、mem-directwrite.txt 不入库）"
  - "处置路线裁定留档（用户 2026-12-29 ladder-default；停点 (a) 未触发；内嵌变体结果引用）与后续阶段输入（Phase 39：sub-file 陷阱文档 + 创建时提醒；Phase 41：P8 真实尺寸重测、DirectWrite 句柄随访）"
  - ".planning/phases/38-subi/38-CONCLUSIONS.md（提交 7db6f6b）：Phase 38 全部 issue 的结论表——固定六列、13 行数据、逐行标签、F5 环境前缀 + file:line、阶梯落点、#19053 逐平台三段、CI 腿结论占位（已派发未归档）、停点 (a)、门禁与守卫留证、内存旋钮文档配方"
affects: [38-06, phase-39, phase-40, phase-41, REL, roadmap, requirements]

actuals:
  tokens: 9219      # chars/4 over the realized diff（cell 17,132 + 结论表 19,744 = 36,876 字符）。计划估 30,000 覆盖规划、三次实测、两次勘误与呈报；执行器的落盘 diff 很小。
  tasks: 3
  commits: 5        # MEASURED: git rev-list --count 41233ed..HEAD = 5——执行器 3 个（de9b63e / 89d9f8d / 7db6f6b）+ 编排者勘误 2 个（97b96d9 / adee361）
plan_head_before: 41233ed152b5486b4a7c043a2a8193a83cff92af
plan_head_after: 7db6f6bb7b74510fdc9d511f6a7bbb97be5db4dc

tech-stack:
  added: []
  patterns:
    - "内存观察 cell 的姿态：dart run 脚本（非 dart test）、一次一个 mode、按 PID 用 PowerShell Get-Process 采样、只打印 subi-mem-1 证据行与最小二乘斜率、不断言任何数值；证据行自带采样进程名（proc）与画面帧尺寸（video）"
    - "证据的有效性自检写在 cell 里：每次 open 之后读回 sid 所指的 track-list 条目必须是 type: sub 且 external: true，否则 exit 1——一个静默失效的挂载曾让 40 行「证据」全部无字幕"
    - "libmpv 创建时不要用 CLI 专用别名（OPT_CLI_ALIAS：script / script-opt / sub-file / audio-file / cover-art-file / external-file）：Mpv.create 把 option not found 记进 ignoredOptionsForTesting 后继续；要用运行时选项名（sub-files）或 open(url, options: …)（走 CLI 解析）"
    - "seek 探针的画面载体必须可精确 seek：lavfi 源不可 seek、底层 seek 落在任意帧甚至停在片尾——用 38-01 入库的 embedded_*.mkv"
    - "结论表每行：标签 + 环境前缀（本机 pin bundle: / CI 腿:）+ file:line + 阶梯落点；CI 已派发未归档的腿写 UNVERIFIED-因环境没跑（…run id…），不写结论词"

key-files:
  created:
    - packages/mpv_kit/test/fixtures/mem_probe_cell.dart（de9b63e → 89d9f8d；419 行）
    - .planning/phases/38-subi/38-CONCLUSIONS.md（7db6f6b；77 行）
  modified: []

key-decisions:
  - "处置路线 = 用户 2026-12-29 裁定 ladder-default：逐项按规划期推荐路线落点，结论表定稿；DirectWrite 维持文档路线，句柄随访放 Phase 41"
  - "停点 (a) 未触发（内嵌变体命中，但 R / R2 证明 Dart 轻推 / 同位置 seek 可恢复；用户未推翻）"
  - "用户认可编排者的三次勘误：e59a85a（P6 默认值 auto）、97b96d9（sub-file → sub-files）、adee361（载体 → embedded_srt.mkv、外挂轨自检、self 行帧尺寸）；门禁命令与判据全程未改"
  - "前两测无效如实记录：首测 de9b63e 全程无字幕轨（sub-file 是 CLI 别名）；第二测字幕挂上但 lavfi 不可 seek、37/40 行停在片尾；第三测 89d9f8d 有效（40/40 行 subText 非空、32 次自检通过）"
  - "P8 两条设计局限只记录不修（用户裁定 Phase 41 用真实尺寸重测）：160x90 下界量级；strip / yes 同进程、delta 混有进程级增长"
  - "U-B 已由用户 2026-12-29 裁定「先推送git到github」；编排者已推送并派发 CI（run 52370763709 / 52370771033，均在 89d9f8d）；归档前一切 CI 项保持 UNVERIFIED-因环境没跑"
  - "执行器没有写 STATE.md / ROADMAP.md / REQUIREMENTS.md、没有做记账提交、SUMMARY 写完不提交——归编排者"

patterns-established:
  - "任何门禁为红即停下汇报；门禁绿但证据行揭示测量无效（subText 全空 / 37 行为空）也停下汇报，由编排者诊断后裁定——本计划两次停点都由此而来"
  - "真实 bundle 探针命令：H=\"$PWD/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib\" 且 PATH 前置 + MPV_KIT_LIBMPV_PATH + MPV_KIT_REQUIRE_LIBMPV=1 在同一条 Bash 命令里导出；每次跑前后各记一次 tasklist 基线（PID 级 diff）"
  - "证据文件只写 .planning/phases/38-subi/evidence/（不入库）；提交只用计划原文的 gsd-tools query commit … --files …；门禁从计划文件原样复制"

# 计划声明 requirements: [SUBI-04, SUBI-05]，按模板原样抄录。SUBI-04 的 P8 / P9 在本计划完成（真实尺寸归 Phase 41）；SUBI-05 的结论表与阶梯留证在本计划完成。REQUIREMENTS.md 归编排者。
requirements-completed: [SUBI-04, SUBI-05]

coverage:
  - id: D1
    description: "mem_probe_cell.dart（P8 blur / P9 directwrite 只记录 cell）：sub-files 运行时选项、可 seek 画面载体 embedded_srt.mkv、外挂轨自检、self 行带 proc / video；blur 20 恰 40 sample + 2 summary + 1 delta 且 40/40 行 subText 非空；directwrite 30 30 sample + 1 summary；两份原始输出落在本机 evidence"
    requirement: SUBI-04
    verification:
      - kind: integration
        ref: "计划 38-05 任务 1 门 1–9（:152 / :155 / :158 / :161 / :164 / :167 / :170 / :173 / :176）第三测全部 exit 0；真实 pin bundle；dart analyze --fatal-infos No issues found!；提交 de9b63e + 89d9f8d"
        status: pass
      - kind: e2e
        ref: "CI 腿（cell 不在 CI 跑；本机 Windows 真机为唯一记录点）——因环境没跑（CI 已派发、尚未归档：native-verify run 52370763709 / flutter-plugin run 52370771033，均在 89d9f8d；待 38-06 归档）"
        status: unknown
    human_judgment: false
  - id: D2
    description: "处置路线裁定留档：用户 2026-12-29 ladder-default（原话、日期）、停点 (a) 未触发、内嵌变体（U-C = 方案 (4)）结果引用、三次勘误认可、U-B 原话、后续阶段输入"
    requirement: SUBI-05
    verification:
      - kind: other
        ref: "本 SUMMARY「处置路线裁定」小节存在且含选项 id / 原话 / 日期；行「停点 (a)：未触发」；行「内嵌变体（U-C 已裁定 = 方案 (4)）」——grep 核对 exit 0"
        status: pass
    human_judgment: true
    rationale: "裁定只能来自用户本人（gate=blocking-human）；执行器只记录编排者逐字转述的用户原话，不替用户判定"
  - id: D3
    description: "38-CONCLUSIONS.md 结论表：固定六列、13 行数据、逐行标签、F5 环境前缀 + file:line、阶梯落点、#19053 逐平台三段、「只关联 #19050」、七个约定 / 小节 token、零补丁、零 native 改动、HEAD 恰含结论表"
    requirement: SUBI-05
    verification:
      - kind: other
        ref: "node .planning/tmp/p38/run-plan-gates.cjs 38-05-PLAN.md --only=10,…,20：门 10–20 全部 exit 0（提交后官方运行）；提交 7db6f6b docs(38-subi): 结论表与阶梯留证（SUBI-05）"
        status: pass
      - kind: e2e
        ref: "CI 腿结论小节的 13 条 job 腿 + CHANNEL-SUITE 三平台——因环境没跑（CI 已派发、尚未归档：native-verify run 52370763709 / flutter-plugin run 52370771033，均在 89d9f8d；待 38-06 归档后改写）"
        status: unknown
    human_judgment: true
    rationale: "表的标签与阶梯列会被 Phase 39 / 40 / 41 直接继承；门只能证明形态（标签 / 前缀 / 方位格式），结论列是否与证据相符要人读；CI 腿结论归档前不得写成已验证"

duration: 3h33min（墙钟，含检查点等待与两次裁定）
completed: 2026-12-29
status: complete
---

# Phase 38 Plan 05: P8 / P9 内存观察 + 处置路线裁定 + 结论表 Summary

**P8（\blur 重型 .ass，160x90 headless 载体，下界量级）与 P9（30 次 Player create/dispose：私有内存不涨、句柄 185 → 242 是观察未判定）跑成只记录的测量 cell（首两测因 sub-file 别名陷阱与 lavfi 不可 seek 而无效、第三测有效），用户 2026-12-29 裁定 ladder-default（停点 (a) 未触发），Phase 38 全部 issue 收进带标签、带阶梯落点的结论表 38-CONCLUSIONS.md——零旋钮落地、零补丁。**

## Performance

- **Duration:** 约 3 h 33 min 墙钟（2026-12-28T16:22:37Z → 2026-12-28T19:55Z；其中任务 2 的检查点等待与编排者的两次勘误 / 诊断占大头，执行器自身活动约 1 h）
- **Started:** 2026-12-28T16:22:37Z（00:22:37 +0800，2026-12-29）
- **Completed:** 2026-12-28T19:55Z（03:55 +0800，2026-12-29）
- **Tasks:** 3 / 3
- **Files modified:** 2（全部新建：cell + 结论表）——与计划 `files_modified` 两个路径逐项相同

## Accomplishments

- **任务 1（提交 `de9b63e` → 修正 `89d9f8d`）**：`packages/mpv_kit/test/fixtures/mem_probe_cell.dart`（`dart run test/fixtures/mem_probe_cell.dart <blur|directwrite> <n>`，schema `subi-mem-1`，只记录、不断言）。第三测（有效）：`blur 20` 恰 40 sample + 2 summary + 1 delta，**40/40 行 `subText` 非空**；`directwrite 30` 30 sample + 1 summary；外挂轨自检 32/32 通过；`proc` = `dartvm`、`video` = `160x90`。9 道门全部 exit 0。
- **任务 2**：检查点呈报包（`.planning/tmp/p38/checkpoint-38-05-task2.md`，不入库）备齐材料 1–4；用户本人 2026-12-29 约 03:55 +0800 裁定 **`ladder-default`**，停点 (a) 未触发（用户未推翻执行器判定）。
- **任务 3（提交 `7db6f6b`）**：`.planning/phases/38-subi/38-CONCLUSIONS.md`——固定六列、13 行数据、逐行标签、F5 环境前缀 + `file:line`、阶梯落点（①–⑤ / 守卫）、`#19053` 逐平台三段、「只关联 #19050」、CI 腿结论（已派发未归档 + run id）、停点 (a)、门禁与守卫留证、内存旋钮文档配方；11 道门全部 exit 0。

## Task Commits

每个任务一次原子提交（任务 1 因首测无效多一次修正提交）；全部走计划原文 / 裁定原文的 `gsd-tools query commit … --files …`（钩子照常运行，无 `--no-verify`），`git show --name-only` 与文件清单逐项相同，无文件删除：

1. **Task 1: SUBI-04 — P8 / P9 内存观察 cell** - `de9b63e`（test(mpv_kit)，首测，测量无效）+ `89d9f8d`（test(mpv_kit)，修正，测量有效）
2. **Task 2: 处置路线确认 + 停点 (a)** - 无提交（决定；交付物是本 SUMMARY「处置路线裁定」小节）
3. **Task 3: 38-CONCLUSIONS.md** - `7db6f6b`（docs(38-subi)）

```text
7db6f6b docs(38-subi): 结论表与阶梯留证（SUBI-05）
89d9f8d test(mpv_kit): 修正内存观察 cell（sub-files 运行时选项、可 seek 画面载体 embedded_srt.mkv、外挂轨自检、帧尺寸入证据；SUBI-04，只记录，不落旋钮）
adee361 docs(phase-38): 勘误 38-05 任务 1 的画面载体（lavfi 不能精确 seek → 入库 embedded_srt.mkv；自检收紧为外挂轨；self 行带帧尺寸；重测 37/40 行停在片尾无字幕；编排者修正，判据不变，可否决）
97b96d9 docs(phase-38): 勘误 38-05 任务 1 的字幕挂载选项（sub-file 是命令行专用别名 → sub-files；首测 de9b63e 全程无字幕轨；编排者修正，判据不变，可否决）
de9b63e test(mpv_kit): SUBI-04 内存观察 cell P8/P9（只记录，不落旋钮）
```

**Plan metadata:** 无——按派发 objective，SUMMARY 与 STATE.md / ROADMAP.md / REQUIREMENTS.md 的记账提交归编排者（本文件以未跟踪形式留在 `.planning/phases/38-subi/`）。

`plan_head_before` = `41233ed152b5486b4a7c043a2a8193a83cff92af`（派发时 HEAD，落盘在 `.git/gsd-plan-head-before-38-05`）；`plan_head_after` = `7db6f6bb7b74510fdc9d511f6a7bbb97be5db4dc`；`git rev-list --count 41233ed..HEAD` = **5**（实测）——执行器 3 个 + 编排者勘误 2 个。

## Files Created/Modified

- `packages/mpv_kit/test/fixtures/mem_probe_cell.dart` - 独立 `dart run` cell（非 `dart test`；零测试框架导入、零 `// ignore:`、零固定时长等待、零新增 pub 依赖）。`_sample()` 用 `Process.runSync('powershell.exe', …)` 按 PID 取 `WorkingSet64` / `PrivateMemorySize64` / `Handles`（脚本为 Dart 原始字符串，只替换一个整数 PID）；`_baseOptions` 经 **`'sub-files'`**（运行时路径列表选项，`options.c:729`）挂载 `blur_heavy.ass`（20 条 0:00:00.00–0:00:02.00 全重叠、逐条不同 `\blur` / `\fs`）；画面载体 = **`embeddedFixture('embedded_srt.mkv', 102154)`**（38-01 入库、可精确 seek）；`_requireExternalSubtitleSelected()` 在每次 `openAndWaitRestart` 之后读回 `sid` 所指的 `track-list` 条目（经 `tryGetProperty('track-list')`，不读投影），非 `type: sub` + `external: true` 即抛 `StateError`；`self` 行是进程第一条 `SUBI-PROBE` 行，带 `proc` 与 `video`（`width`x`height`）；`blur <k>`：strip（`sub-ass-override=strip`）与 yes 两段各固定 k 次 seek → `sub-scale` 微调 → 带字幕截图 → `sub-text` → 采样，末尾恰一行 delta；`directwrite <n>`：n 次完整 Player 生灭后采样。419 行。
- `.planning/phases/38-subi/38-CONCLUSIONS.md` - Phase 38 结论表（见下「主表逐字复制」）。77 行。

本地证据（不入库，`.planning/phases/38-subi/evidence/`）：`mem-blur.txt`（11,507 B）、`mem-directwrite.txt`（4,582 B）——第三测原始输出；检查点呈报包 `.planning/tmp/p38/checkpoint-38-05-task2.md`（51,761 B，不入库）。

## 影响面留痕（ROUT-06；编排者派发前实跑并写进提示词，执行器原样粘贴——执行器自己不跑 MCP、不跑 `gh`）

```text
{"status":"ok","changed_files":["packages/mpv_kit/test/fixtures/mem_probe_cell.dart",".planning/phases/38-subi/38-CONCLUSIONS.md"],"changed_file_count":2,"unmatched_files":["packages/mpv_kit/test/fixtures/mem_probe_cell.dart",".planning/phases/38-subi/38-CONCLUSIONS.md"],"unmatched_files_total":2,"impacted_files":[],"impacted_file_count":0,"total_impacted":0,"truncated":false,"resolution":"all","unresolved_call_sites":0,"confidence":"target not indexed: no node matching 'mem_probe_cell.dart', so this 0 is not evidence that none exist"}
```

解读（编排者原话转述）：两个文件在派发时都不存在，索引里没有它们，工具报告零受影响文件——那个「0」说的是索引，不是「零影响」的证明；本计划关于影响面自己的证据是它的 `files_modified`（一个新 cell + 一份结论文档）加上门 7 / 门 8（手写 lib 零处出现内存旋钮；lib / native 除两份已授权纯格式化文件外零改动）。

## 任务 1 证据（P8 / P9；本机 pin bundle，headless `vo=null` + `ao=null`）

环境：`.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（2,521,600 B，mpv v0.42.0，与 38-02 同一份）；Dart 3.14.3；采样进程 **`dartvm`**（`self` 行 `proc`）；画面 **`160x90`**（`self` 行 `video`；`vo=null` 下字幕按帧尺寸栅格化）；外挂轨自检 blur 两段 + directwrite 30 次 = **32/32 通过**（内嵌 SRT 轨从未被选中）；残留进程相对开工基线新增 PID 0（17 → 17），无残留临时目录。

**self 行（原文；两份证据文件各自的第一条 `SUBI-PROBE` 行）**：

```text
SUBI-PROBE {"schema":"subi-mem-1","mode":"blur","kind":"self","pid":45188,"proc":"dartvm","dart":"3.14.3","os":"windows","libmpv":"D:\\mpv_kit\\.dart_tool\\hooks_runner\\shared\\mpv_kit_libs\\build\\v0.1.10\\windows-x64\\lib\\libmpv-2.dll","video":"160x90"}
SUBI-PROBE {"schema":"subi-mem-1","mode":"directwrite","kind":"self","pid":44216,"proc":"dartvm","dart":"3.14.3","os":"windows","libmpv":"D:\\mpv_kit\\.dart_tool\\hooks_runner\\shared\\mpv_kit_libs\\build\\v0.1.10\\windows-x64\\lib\\libmpv-2.dll","video":"160x90"}
```

**P8（`blur 20`）summary / delta 行（原文）**：

```text
SUBI-PROBE {"schema":"subi-mem-1","mode":"blur","kind":"summary","scenario":"strip","t":13257,"samples":20,"ws_first":285249536,"ws_min":285249536,"ws_max":286023680,"pb_first":273096704,"pb_min":269488128,"pb_max":273620992,"pb_slope_bps":-235519.388}
SUBI-PROBE {"schema":"subi-mem-1","mode":"blur","kind":"summary","scenario":"yes","t":13284,"samples":20,"ws_first":290394112,"ws_min":290394112,"ws_max":293040128,"pb_first":274214912,"pb_min":274214912,"pb_max":277303296,"pb_slope_bps":47205.977}
SUBI-PROBE {"schema":"subi-mem-1","mode":"blur","kind":"delta","ws_max_delta":7016448,"pb_max_delta":3682304}
```

P8 记录（计划步骤 9）：strip 段 `ws_max` 286,023,680（≈ 272.8 MiB）/ `pb_max` 273,620,992（≈ 261.0 MiB）；yes 段 `ws_max` 293,040,128（≈ 279.5 MiB）/ `pb_max` 277,303,296（≈ 264.5 MiB）；delta `ws_max_delta` 7,016,448 / `pb_max_delta` 3,682,304——**量级，本机 pin bundle，headless `vo=null` + 带字幕截图触发栅格化**；40/40 行 `subText` 非空（每行都是 20 条重叠事件的前 40 个码点）。**两条已知设计局限（用户裁定如实记录，Phase 41 用真实尺寸重测）**：(1) 160x90 → subtitles rasterize at frame size under `vo=null`, so the P8 magnitude is a lower bound far below 1080p playback（real-size measurement belongs to Phase 41 MEM / MEM-03）；(2) strip and yes run back-to-back in ONE Dart process, so process-level growth is inside `delta` — the no-subtitle first run already showed `ws_max_delta` 6,381,568 / `pb_max_delta` 8,212,480 with `pb` rising monotonically in both segments — `delta` must not be read as the pure `\blur` cost. 全部数值标 **VERIFIED（本机实测，160x90 下界）**，真实尺寸数值 **UNVERIFIED**；「DirectWrite provider 已编入」**VERIFIED**（`libass-9.dll` 字符串 `directwrite (with GDI)`，38-RESEARCH Q8）；「上游报告的泄漏」**CLAIMED**。

**P9（`directwrite 30`）summary 行（原文）**：

```text
SUBI-PROBE {"schema":"subi-mem-1","mode":"directwrite","kind":"summary","n":30,"t":22651,"pb_first":262238208,"pb_last":262520832,"pb_min":256999424,"pb_max":264572928,"pb_slope_b_per_iter":44642.299,"handles_first":185,"handles_last":242,"handles_slope_per_iter":1.982,"ws_first":268320768,"ws_last":291422208}
```

P9 记录（计划步骤 9；只写观察，不写「泄漏已确认」/「无泄漏」）：`pb_first` 262,238,208（≈ 250.1 MiB）→ `pb_last` 262,520,832（≈ 250.4 MiB），30 次 create/dispose 累计 +282,624 B，最小二乘斜率 **+44,642.299 B/次**；30 点在 257.0–264.6 MB 间锯齿（相邻步升 16 / 降 13，`pb_min` 256,999,424 / `pb_max` 264,572,928）。**私有内存：不呈线性增长**（依据：首末差 0.27 MiB、斜率 +44,642 B/次只相当于单点波动的 1%，而 30 点里 13 步回落）。`handles` 185 → **242**、`handles_slope_per_iter` **+1.982/次**、30 点单调不减——**是观察、未判定**（用户裁定：句柄随访放 Phase 41：≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照）。`ws` 268,320,768 → 291,422,208（≈ 255.9 → 277.9 MiB，单调上升）。

**前两测无效说明（原文数字只在此保留，均标无效）**：

- **(i) 首测 `de9b63e`（2026-12-29 00:32 +0800）——全程没有字幕轨。** `'sub-file'` 在 mpv 0.42.0 里是命令行专用别名（`native/mpv/options/options.c:730` `{"sub-file", OPT_CLI_ALIAS("sub-files-append")}`；`m_option.h:789-791` 只在 CLI / 配置文件 / profile 解析层解析），经 libmpv 创建时设置被 `Mpv.create`（`packages/mpv_kit/lib/src/core/mpv.dart:81-83`）记成 `sub-file (option not found)` 后静默忽略。执行器在首次汇报里标出 40/40 行 `subText` 为空；编排者只读诊断（同一 pin bundle）：`sid=no`、带字幕截图与不带相差 0 像素；P9 也没有创建过 ASS 库 / DirectWrite provider。**无效数字**：strip `ws_max` 276,262,912 / `pb_max` 270,778,368，yes `ws_max` 282,644,480 / `pb_max` 278,990,848，delta `ws_max_delta` 6,381,568 / `pb_max_delta` 8,212,480（两段 `pb` 都单调爬升）；directwrite `pb_first` 258,691,072 → `pb_last` 278,384,640、`pb_slope_b_per_iter` 649,035.12、`handles` 181 → 182。
- **(ii) 第二测（工作树改动，未提交；2026-12-29 00:58 +0800）——字幕挂上了，但 lavfi 画面载体不能精确 seek。** 门 4 按判据绿、`sid` 自检两段通过，但 40 行里 **37 行 `subText` 为空**（非空 3/40：strip 第 1 次、yes 第 1–2 次迭代）→ 执行器停下汇报。编排者只读诊断（`.planning/tmp/p38/diag-p8/diag_seek.dart`）：`av://lavfi:testsrc2` 请求 0.2 s 落在 1.10 / 0.50 / 0.63 s，请求 0.6 s 落到片尾 1.966667 s（`eof-reached=yes`），此后每次 seek 都停在片尾——字幕事件止于 2.00 s，`sub-text` 为空、带字幕截图与不带相差 0 像素（`subtitle_probe.dart:43-46` 自己的注释已写明 lavfi 不可 seek）。**无效数字**：strip `ws_max` 289,288,192 / `pb_max` 278,380,544，yes `ws_max` 303,140,864 / `pb_max` 293,441,536，delta 13,852,672 / 15,060,992。
- 两处都由编排者的计划勘误 `97b96d9`（`'sub-file'` → `'sub-files'` + 字幕轨自检）与 `adee361`（载体 → 入库 `embedded_srt.mkv`、自检收紧为外挂轨、self 行带帧尺寸）加上执行器的修正提交 `89d9f8d` 修正；**门禁命令与判据全程未改**；两次勘误与 `89d9f8d` 已由用户 2026-12-29 认可（可否决已过）。

**任务 1 的 9 道门**（计划行号 / 全局门号 → 第三测退出码）：门 1 :152 → 0；门 2 :155 → 0；门 3 :158 → 0；门 4 :161 → 0；门 5 :164 → 0；门 6 :167 → 0；门 7 :170 → 0（守护：手写 lib 零处 `sub-blur` / `sub-gauss` / `subBlur` / `subGauss`）；门 8 :173 → 0（守护：lib / native 相对 37d7f15 除两份纯格式化文件外零改动）；门 9 :176 → 0（提交 `--name-only` 恰为 cell）。`dart analyze --fatal-infos` 两次 `No issues found!`；两道计时门都远未碰到 `timeout`（cell 用时 blur ≈ 27 s、directwrite ≈ 23 s）。历史：首测门 3 红过一次（手写格式与格式器差两处，用 `--output=show` 只读看差异后 Edit 套用，未用 Bash 改源码），之后门 1–9 全绿；第二测门 1–4 绿、门 5 未跑（停下汇报）。

## 处置路线裁定（任务 2；`gate="blocking-human"`，无 `auto_select`）

- **用户选项 id**：`ladder-default`（严格阶梯默认路线）。
- **裁定日期**：2026-12-29（约 03:55 +0800，通过编排者的提问框逐项选择；编排者逐字转述，选项标签 = 用户原话）。
- **用户原话（编排者逐字转述）**：
  - ① 勘误 `e59a85a`（守卫测试的预期默认值 no → auto）→「认可（推荐）」
  - ② 38-05 的两份勘误（`97b96d9`、`adee361`）与第三测 `89d9f8d`→「认可，小项按推荐（推荐）」；该选项展示给用户的说明原文：「sub-file = 文档 + 创建时提醒（Phase 39 做）；P8 模糊内存 = 如实记录，Phase 41 用真实尺寸重测。今晚不再重测。」
  - ③ 38-05 任务 2：各社区 issue 的处置路线 →「ladder-default（推荐）」；说明原文：「保持严格阶梯，逐项按规划期推荐路线落点，结论表今天定稿；DirectWrite 维持文档路线，句柄随访放 Phase 41。」
- **U-B 裁定原文**（用户 2026-12-29；38-06 任务 1 还会正式记一次）：「先推送git到github」。
- **停点 (a)：未触发**——内嵌变体命中（38-02 `E-A` / `E-S`：`"before":3,"after":1,"hit":true`），但 Dart 规避可行（`R` `"option":"seek","value":"3.01,3.0","afterRecover":3`；`R2` `"option":"seek","value":"3.0","afterRecover":3`）；「Dart 规避不可行」不成立；用户没有推翻执行器的判定；没有四段呈报、没有携带任何未合并 PR（#19054 只关联 #19050；#18911 未合并）。
- **内嵌变体（U-C 已裁定 = 方案 (4)）**：与编排者预实测**一致**——38-02：`SUBI-PROBE {"schema":"subi-19022-1","probe":"E-A","variant":"embedded-ass","option":"sub-ass-override","value":"force","before":3,"after":1,"timePosAfter":3.0,"hit":true,"os":"windows"}`、`SUBI-PROBE {"schema":"subi-19022-1","probe":"E-S","variant":"embedded-srt","option":"sub-ass-override","value":"force","before":3,"after":1,"timePosAfter":3.0,"hit":true,"os":"windows"}`；38-03 内嵌 VTT：`SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":1,"subText":"VTT1 line","expected":"VTT1 line","exact":true,"metadataLeaked":false,"os":"windows"}`、`SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":2,"subText":"VTT2 line","expected":"VTT2 line","exact":true,"metadataLeaked":false,"os":"windows"}`、`SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":1,"subText":"VTT1 line","expected":"VTT1 line","exact":true,"metadataLeaked":false,"os":"windows"}`。38-02 / 38-03 都没有因「与预实测不一致」停下，结论表对应行不标「待复核」。
- **检查点上下文**（呈报包 `.planning/tmp/p38/checkpoint-38-05-task2.md`）贴了：38-01…38-04 的证据行原文（P0 4 行、P1 26 行、P2 5 行、P3 6 行、P5 5 行、P6 / P7 4 行、PROOF / PATCH-DRIFT / golden / 通道套件原文、U-A 裁定）、P8 / P9 的 evidence 数值（两份原始输出全文）、执行日上游复核原文（`.planning/tmp/p38/upstream-38-05.txt`，2026-12-29 00:15:27 +0800，HEAD 41233ed：PR #18911 / #19054 / #19057 全部 OPEN 未合并、head 未变；PR #18991 MERGED 2026-12-14 merge commit `412645e6e2cec228d6f3360e0e88f1f6bcdeddb1`；在册 issue 全部 OPEN）。
- 逐项落点 = 呈报包第 5 节「规划期的推荐路线」原样采纳，外加三条本次裁定的明确化（已写进结论表对应行）：「模糊内存」行写明两条设计局限与数值、真实尺寸 UNVERIFIED、Phase 41 重测；「DirectWrite」行写「私有内存不涨（pb 250.1 → 250.4 MiB，斜率 +44,642 B/次）；句柄 185 → 242（+1.982/次）是观察、未判定」、Phase 41 随访；sub-file 陷阱不进主表（见下节）。

## 后续阶段输入（2026-12-29 裁定）

- **Phase 39 = sub-file 陷阱：文档 + 创建时提醒。** 对已知的 CLI 专用别名打日志提示，不报错、不中断、不改行为；清单取自 `native/mpv/options/options.c` 的 `OPT_CLI_ALIAS` 项（2026-12-29 逐行核实：`script`（:561）、`script-opt`（:563）、`sub-file`（:730）、`audio-file`（:732）、`cover-art-file`（:734）、`external-file`（:740））。背景：这些别名只在 CLI / 配置文件 / profile 解析层解析（`m_option.h:789-791`），经 libmpv 创建时设置只会 `option not found` 并被 `Mpv.create` 记进 `ignoredOptionsForTesting`；运行时选项名是 `sub-files` 等，`open(url, options: {'sub-file': …})` 走 CLI 解析也可用。
- **Phase 41 = 两项重测 / 随访**：P8 模糊内存用 ≥720p/1080p 载体、两段分进程重测（MEM-03）；DirectWrite 句柄随访（≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照）。
- 这两条由编排者抄进 ROADMAP 的 Phase 39 / 41 段；不进结论表主表。

## 主表逐字复制（`.planning/phases/38-subi/38-CONCLUSIONS.md`）

| issue | 结论 | 证据 | 问题方位（file:line）| 阶梯落点（①–⑤）| 后续阶段 |
|---|---|---|---|---|---|
| #19022 | 命中 VERIFIED（内嵌 ASS / SRT 轨，暂停态改 sub-ass-override 后同屏 3 行只剩 1 行）；外挂 ASS / SRT 不复现 VERIFIED；Dart 轻推 / 同位置 seek 回位有效 VERIFIED；Phase 40 落地前为已知缺陷，不写成已修 | 本机 pin bundle: sub_redecode_probe_test.dart（38-02，提交 5825345）E-A `"before":3,"after":1,"hit":true`、E-S `"before":3,"after":1,"hit":true`；R `"option":"seek","value":"3.01,3.0","afterRecover":3`、R2 `"option":"seek","value":"3.0","afterRecover":3`；外挂 A / B / C / D / S 共 15 行 3 → 3；PR #19054 只关联 #19050（Fixes #19050，不关联 #19022），未合并、按裁定 ⑩ 不携带 | sub/sd_ass.c:1101-1106（HARD 更新重建字幕轨）→ sub/dec_sub.c:537-542（清掉预装标记）→ player/sub.c:118-122（从头重读）→ player/command.c:8461-8462 → sub/dec_sub.c:413（只从 cached_pkt_pos 重解码）、sub/dec_sub.c:327（更早的包已释放） | ① Dart 规避（HARD 更新后轻推 seek）+ ② 文档（已知限制） | Phase 40 |
| #19050 | 不复现 VERIFIED（外挂，暂停态）；播放中变体与内嵌变体未探（UNVERIFIED） | 本机 pin bundle: sub_redecode_probe_test.dart（38-02，提交 5825345）B 组 4 行 3 → 3（sub-ass no / yes、sub-ass-style-overrides 写入 / 清空，均为暂停态）、A 1 行 3 → 3、D 3 行 3 → 3；上游 #19050 称外挂同样触发（CLAIMED，本机未复现）；PR #19054 只关联 #19050（Fixes #19050，不关联 #19022），未合并、按裁定 ⑩ 不携带 | sub/sd_ass.c:1101-1106 → player/command.c:8461-8462 → sub/dec_sub.c:413、sub/dec_sub.c:327（报告的根因链；本机外挂未复现） | ① Dart 规避（随 #19022：只写变化项、重建字幕轨的选项先写、样式尽量在加载前设）+ ② 文档 | Phase 40 |
| #16580 | 命中 VERIFIED（sub-reload 重载主轨会换 sid；重载次轨会把它提升为主轨并清空 secondary-sid；内嵌轨上 sub-reload 报错） | 本机 pin bundle: sub_reload_probe_test.dart（38-02，提交 2736422）step 2 `"sid":3,"secondarySid":2`（主轨 1 → 3）；step 3 `"sid":4,"secondarySid":false`（次轨提升为主轨）；step 4 无参重载 tid 复用 4 → 4；step 5 内嵌轨 `"reloadError":"MpvException(command @ command_async): error running command"`；上游无修复 PR（CLAIMED，ADVISORY-patch-ladder.md:35） | player/command.c:6841（只重载 is_external 轨）、player/command.c:6871（新轨切为主轨）、player/loadfile.c:498-507（find_new_tid）、player/loadfile.c:903-914（mp_deselect_track） | ① Dart 规避（Phase 39 reloadSubtitle：重载后恢复两条选择；内嵌轨上 sub-reload 不可用，不照搬） | Phase 39 |
| #18676 | 命中 VERIFIED（外挂 PGS，暂停态 seek 到 4.0 s 读空）；文档配方「每次 seek 后 sub-reload」两半成立 VERIFIED；样本 DTS 全 0，不能评判 PR #18911 对真实 .sup 是否有效 | 本机 pin bundle: pgs_seek_probe_test.dart（38-03，提交 f46616f）seek `"at":4.0,"start":null,"hit":true`；sequential 对照 start 2.0 / end 6.0；reload `"start":2.0,"restored":true`；reseek `"at":14.5,"start":null`；reload-again `"start":14.0,"restored":true`；fixture `"bytes":1683,"segments":24,"dtsAllZero":true`；PR #18911 未合并（CLAIMED，编排者 2026-12-29 gh 复核），按裁定 ⑩ 不携带 | demux/demux_lavf.c:1934（AVSEEK_FLAG_BACKWARD）、demux/demux_lavf.c:1983（av_seek_frame）、sub/sd_lavc.c:613（get_times 观测点）；demux/demux_lavf.c:171-222 format_hacks 无 sup 条目（CLAIMED，38-RESEARCH Q6） | ② 文档配方「每次 seek 后 sub-reload」（再重载能恢复 = 配方成立；不带未合并 PR #18911） | 无（配方随 Phase 39 reloadSubtitle 落地一并写进文档） |
| #19053 | 已规避 VERIFIED（本库不暴露 sub-lines，手写 packages/*/lib 零处引用）；空轨读 sub-lines 的 UBSan 行为 UNVERIFIED（探针 tools/sub_lines_probe.c 已入库，等 CI 归档） | CI 腿: Linux-sanitizers(glibc) UNVERIFIED-因环境没跑（CI 已派发、尚未归档：native-verify run 52370763709 / flutter-plugin run 52370771033，均在 89d9f8d；待 38-06 归档 ci-runs.txt 后改写）；macOS(libSystem) UNVERIFIED（U7，本选项无记录点）；Windows(UCRT) UNVERIFIED（U7，本选项无记录点） | sub/dec_sub.c:628、sub/dec_sub.c:632（空轨时 res->entries 为 NULL 仍传给 qsort——UBSan 报 null pointer passed as argument 1 的方位；上游修复 PR #19057 未合并） | ① 已规避（不暴露 sub-lines；未合并 PR #19057 不携带） | 无（sanitizer 结论由 38-06 归档后回填本行） |
| #15172 | 不复现 VERIFIED（外挂 + 内嵌 WebVTT，文本级）；样式级 UNVERIFIED（阶段末真实窗口人工项）；上游称可能已不可复现（CLAIMED，2026-05-26 维护者评论） | 本机 pin bundle: sub_webvtt_probe_test.dart（38-03，提交 de1de73）external t=1.0 / 2.5 `"exact":true,"metadataLeaked":false`；embedded t=3.0 sid 1 → 2 → 1 三行 `"exact":true,"metadataLeaked":false`（38-01 入库 embedded_vtt.mkv，102,278 B）；bundle `-Dsubrandr=disabled`，SRV3 不可用，只测 VTT | 无源码方位（本仓库探针文本级不复现，无缺陷方位可定位；解码路径经 sub/sd_lavc.c，行号未核实） | ② 文档化已知限制（外挂 + 内嵌文本级记录；样式级留人工项） | 无（样式级 = 阶段末真实窗口人工项） |
| #18286 | 不是待修缺陷 VERIFIED（默认 SDR 路径：target-colorspace-hint 两边读回 auto，本库从不设置）；HDR 路径未探（UNVERIFIED，裁定不做） | 本机 pin bundle: sub_regression_guard_test.dart（38-03，提交 e99337a）p6-raw `"value":"auto"`、p6-player `"value":"auto"`；手写 packages/*/lib 零处引用该选项（38-03 门 11 exit 0）；报告者 2026-08-03 自行撤回（CLAIMED） | video/out/vo_gpu_next.c:262（选项表 auto = -1）、video/out/vo_gpu_next.c:275（.target_hint = -1）、video/out/vo_gpu_next.c:1495-1501（libmpv 下从不应用该提示）、DOCS/man/options.rst:7406-7415 | ② 文档化（只做默认路径回归确认，不作为待修缺陷） | 无 |
| 模糊内存 | 量级 VERIFIED（160x90 下界量级；headless vo=null）；两条设计局限：(1) 160x90 下载幕按帧尺寸栅格化，量级远低于 1080p 播放；(2) strip 与 yes 同进程先后运行，delta 混有进程级增长——ws_max_delta 7,016,448 B / pb_max_delta 3,682,304 B，对比无字幕对照进程（首测 de9b63e，因 sub-file 别名陷阱全程无字幕）的 ws 6,381,568 B / pb 8,212,480 B；真实尺寸数值 UNVERIFIED；libass 模糊临时内存「瞬态、按字形」与分配公式 VERIFIED（38-RESEARCH Q8） | 本机 pin bundle: mem_probe_cell.dart（38-05，提交 89d9f8d）`blur 20`：画面载体 embedded_srt.mkv 160x90 + 外挂 blur_heavy.ass，40/40 行 subText 非空、外挂轨自检 2/2 通过；strip summary `"ws_max":286023680,"pb_max":273620992,"pb_slope_bps":-235519.388`；yes summary `"ws_max":293040128,"pb_max":277303296,"pb_slope_bps":47205.977`；delta `"ws_max_delta":7016448,"pb_max_delta":3682304`；self `"proc":"dartvm","video":"160x90"`；前两测无效（de9b63e 无字幕轨；第二测 lavfi 不可 seek、37/40 行停在片尾），无效数字见 38-05-SUMMARY | ass_blur.c:192（tmp = ass_aligned_alloc(2 * stripe_width, 4 * size, false)）、ass_blur.c:238（ass_aligned_free(tmp)）——libass 0.17.5 本地副本，不在 vendored 树；mpv 侧只有旋钮 native/mpv/options/options.c:390-396 | ⑤ 文档配方（sub-blur / sub-gauss 保持默认 0；配方只进文档，不进 Player 默认值；跟踪 libass 0.17.6） | Phase 41（≥720p/1080p 载体 + 两段分进程重测；MEM-03） |
| DirectWrite | 只记录 VERIFIED（私有内存不涨：pb 250.1 → 250.4 MiB，斜率 +44,642 B/次）；句柄 185 → 242（+1.982/次）是观察、未判定；上游报告的泄漏 CLAIMED（本仓库未判定） | 本机 pin bundle: mem_probe_cell.dart（38-05，提交 89d9f8d）`directwrite 30`：每次迭代完整 Player 生灭、30/30 次外挂轨自检通过；summary `"pb_first":262238208,"pb_last":262520832,"pb_min":256999424,"pb_max":264572928,"pb_slope_b_per_iter":44642.299,"handles_first":185,"handles_last":242,"handles_slope_per_iter":1.982,"ws_first":268320768,"ws_last":291422208`；self `"proc":"dartvm","video":"160x90"`；首测（无字幕轨、未建 ASS 库）的 handles 181 → 182 / pb_slope +649,035.12 无效 | 无源码方位（DirectWrite provider 编入 libass-9.dll，本仓库不 vendor libass；本计划只做进程级采样，未定位到源码行） | ⑤ 文档（维持文档路线） | Phase 41（句柄随访：≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照） |
| #19009 | 只记录不处置 VERIFIED（本仓库探针 vo=null 结构上不覆盖；issue 自述 --vo=null 下不复现，CLAIMED） | 本机 pin bundle: 未探（38-RESEARCH Q8：内嵌 PGS + 反向 seek + --cache=yes 才触发；issue 自述 with --vo=null they all are [shown]）；issue OPEN（编排者 2026-12-29 gh 复核） | 无源码方位（未定位；issue 标题指向 sub/sd_lavc.c 的渲染 PTS 处理，行号未核实） | ② 只记录不处置 | 无 |
| #18532 | 守卫 VERIFIED（零时长 ASS 标记不丢首句 / 末句，FFmpeg 8.1.3）；CI 腿发行版 FFmpeg 上的读数 UNVERIFIED | 本机 pin bundle: sub_regression_guard_test.dart（38-03，提交 e99337a）p7-first t=1.0 `"subText":"First line"`、p7-final t=2.5 `"subText":"Final line"`；守卫 reason 写明 FFmpeg 9 assdec.c 零时长事件会丢首句，升级 FFmpeg 时在此变红 | 无源码方位（缺陷在 FFmpeg assdec.c，本仓库不 vendor FFmpeg；守卫 = packages/mpv_kit/test/sub_regression_guard_test.dart 的 P7） | 守卫 | 无（REL 升级 FFmpeg 时若变红先查版本） |
| #18856 | 守卫 VERIFIED（外挂 ASS 零时长 Dialogue 事件不丢首行，FFmpeg 8.1.3）；CI 腿发行版 FFmpeg 上的读数 UNVERIFIED | 本机 pin bundle: sub_regression_guard_test.dart（38-03，提交 e99337a）同一 P7 用例：p7-first t=1.0 `"subText":"First line"`、p7-final t=2.5 `"subText":"Final line"` | 无源码方位（缺陷在 FFmpeg assdec.c，本仓库不 vendor FFmpeg；守卫 = packages/mpv_kit/test/sub_regression_guard_test.dart 的 P7） | 守卫 | 无（REL 升级 FFmpeg 时若变红先查版本） |
| #18286（守卫 P6） | 守卫 VERIFIED（P6：target-colorspace-hint 钉 mpv 0.42.0 默认 auto，本库不设置；CI 腿上的读数 UNVERIFIED） | 本机 pin bundle: sub_regression_guard_test.dart（38-03，提交 e99337a）p6-raw / p6-player `"value":"auto"`；expect 断言具体值并带 reason，mpv 升级翻转默认时在此变红 | video/out/vo_gpu_next.c:262、video/out/vo_gpu_next.c:275、DOCS/man/options.rst:7406-7415 | 守卫 | 无 |

结论表的其余小节（「CI 腿结论」逐腿占位、「停点 (a)」、「门禁与守卫留证」、「内存旋钮文档配方」）见 `38-CONCLUSIONS.md` 原文。

## 任务 3 的 11 道门（提交后官方运行）

命令：`node D:/mpv_kit/.planning/tmp/p38/run-plan-gates.cjs D:/mpv_kit/.planning/phases/38-subi/38-05-PLAN.md --only=10,11,12,13,14,15,16,17,18,19,20`（工具退出码 0）。

| 全局门 | 计划行 | 门 | 退出码 |
|---|---|---|---|
| 10 | :260 | 结论表文件存在 | 0 |
| 11 | :263 | 表头逐字六列 | 0 |
| 12 | :266 | 数据行 ≥ 13（实测 13） | 0 |
| 13 | :269 | 每行含 VERIFIED / CLAIMED / UNVERIFIED | 0 |
| 14 | :272 | 证据列以环境前缀开头 + 问题方位带 file:line 或 无源码方位 | 0 |
| 15 | :275 | #19053 行含 Linux-sanitizers(glibc) / macOS(libSystem) / Windows(UCRT) | 0 |
| 16 | :278 | 含「只关联 #19050」 | 0 |
| 17 | :281 | 七个约定 / 小节 token | 0 |
| 18 | :284 | 守护：native/patches/0013-* 不存在 | 0 |
| 19 | :287 | 守护：native/patches / native/mpv 相对 37d7f15 零改动 | 0 |
| 20 | :290 | HEAD 主题 docs(38-subi): 且恰含结论表 | 0 |

提交前用同一工具对门 10–19 做过一次干跑（全部 exit 0）再提交；门 20 只在提交后运行。两次运行都全绿，没有一条门因重跑而变绿。

## Phase 38 全部提交清单（`git log --oneline 37d7f15..HEAD`）

```text
7db6f6b docs(38-subi): 结论表与阶梯留证（SUBI-05）
89d9f8d test(mpv_kit): 修正内存观察 cell（sub-files 运行时选项、可 seek 画面载体 embedded_srt.mkv、外挂轨自检、帧尺寸入证据；SUBI-04，只记录，不落旋钮）
adee361 docs(phase-38): 勘误 38-05 任务 1 的画面载体（lavfi 不能精确 seek → 入库 embedded_srt.mkv；自检收紧为外挂轨；self 行带帧尺寸；重测 37/40 行停在片尾无字幕；编排者修正，判据不变，可否决）
97b96d9 docs(phase-38): 勘误 38-05 任务 1 的字幕挂载选项（sub-file 是命令行专用别名 → sub-files；首测 de9b63e 全程无字幕轨；编排者修正，判据不变，可否决）
de9b63e test(mpv_kit): SUBI-04 内存观察 cell P8/P9（只记录，不落旋钮）
41233ed docs(phase-38): mark SUBI-06 and SUBI-07 complete after wave 3
d09a2d7 docs(phase-38): update tracking after wave 3
e99337a test(mpv_kit): 字幕回归守卫 P6 / P7（#18286 默认 SDR、#18532 / #18856 零时长事件；SUBI-06）
e59a85a docs(phase-38): 勘误 38-03 P6 守卫预期值（mpv 0.42.0 默认 = auto，非 no；编排者修正，可否决）
de1de73 test(mpv_kit): #15172 WebVTT 文本级记录探针 P5（外挂 + 内嵌；SUBI-04，只记录）
f46616f test(mpv_kit): #18676 外挂 PGS seek 探针 P3 与样本完整性断言（SUBI-02 / SUBI-07，只记录不处置）
c915ed0 docs(phase-38): update tracking after wave 2
623fd6f ci(native-verify): sanitizers job 记录 #19053 的 sub-lines 探针（SUBI-03，只记录不判定；U-A 裁定 A'）
45ed90e docs(phase-38): 勘误 38-04 的 MSVC 语法检查门命令（编排者修正，判据不变）
d57a676 docs(phase-38): update tracking after wave 2 plan 38-02
2736422 test(mpv_kit): #16580 sub-reload 探针 P2（SUBI-02，只记录不处置）
5825345 test(mpv_kit): #19022 / #19050 家族复现探针 P1（SUBI-02 / SUBI-04，只记录不处置）
94e88f0 test(mpv_kit): 字幕探针共享助手与 P0 前提钉死（SUBI-02 地基，ROUT-05）
8797ca2 docs(phase-38): mark SUBI-08 complete after wave 1
80756eb docs(phase-38): update tracking after wave 1
ca4bb57 test(mpv_kit): 入库合成字幕样本（PGS sub.sup 与三个内嵌 MKV）与来源说明（SUBI-07）
47acce0 fix(tools): check_patches.sh 排除本地 Mimosa 钩子目录 .mimosa（SUBI-08，不改门禁语义）
42a061a style(packages): 纯格式化——dart format core/mpv.dart 与 video_controller.dart（SUBI-01，零语义改动，含 mpv.dart 两处尾逗号增删）
ded7e41 docs(38): roadmap catch-up - Plans block (0/6 complete, waves 1/2/3/2/4/5) + dependency annotations; stop-point (a) PR mapping corrected in place (#19054 fixes #19050 only, not #19022); Phase 37 V-12 anchors re-checked n=21
60fd256 docs(38): create phase plan — 6 plans (waves 1/2/3/2/4/5), 16 tasks, 97 gates baselined at 3d19ba9; U-A = a-prime, U-C = option (4); round-4 independent check 0B/4W/9I applied by orchestrator
e194f40 docs(38): cache web-search fact behind the U-A sanitizer-probe rationale (research cache, matches 22 tracked siblings)
3d19ba9 docs(phase-37): complete phase execution
f30f057 docs(37): revision round 4 - fix 6 residues found by verify-r3 (skill rows 149/177/178 synced with PLAN, SUMMARY time-pos wording, UAT-claim markers), 17/17 gates green
b96c70d docs(37): revision round 3 - fix verifier-found evidence gaps (count 28, source mechanism, #18676 wording), archive U14 kill evidence
0b52e76 docs(37): record revision round 2 - evidence, ledger, security/validation notes
6fd7846 docs(37): adopt code-review round 2 findings + measured evidence - revise skill_text (revision round 2)
```

（其中 `3d19ba9` 及之前是 Phase 37 的提交；本计划自己的 = `de9b63e` / `97b96d9` / `adee361` / `89d9f8d` / `7db6f6b`。）

## Mimosa 钩子结论（原文）

执行器的 Write / Edit、全部 Bash、三次提交（`de9b63e` / `89d9f8d` / `7db6f6b`，经 `gsd-tools query commit … --files …` 的正常 `git commit`，无 `--no-verify`）都**没有被 Mimosa 拦截**。三次提交命令的输出里**没有任何扫描结论**——既不是「结论完整」，也不是 `scanner_enobufs`；每次只有 gsd-tools 的一条宿主配置警告 `warning: unknown config key(s) in .planning/config.json: quick_branch_template` 与 JSON `{ "committed": true, "hash": "…", "reason": "committed" }`。Mimosa 对这三次提交的判定对执行器不可见——**本 SUMMARY 不据此宣称项目安全**。

## UNVERIFIED 项与补跑责任

| UNVERIFIED 项 | 为什么没跑 | 补跑责任人 / 触发条件 |
|---|---|---|
| 全部 CI 腿（native-verify 13 条 job 腿、flutter-plugin CHANNEL-SUITE 三平台） | 本机只能记录；U-B 已由用户 2026-12-29 裁定「先推送git到github」，编排者 03:38:56 +0800 已推送 `a5ad2ce..89d9f8d` 并派发 run 52370763709 / 52370771033，写本 SUMMARY 时仍在跑 | 编排者归档 `evidence/ci-runs.txt` → 38-06 任务 2 逐腿改写结论表「CI 腿结论」与主表占位；红腿只记录上报 |
| #19053 Linux-sanitizers(glibc) 的 `SUBLINES-PROBE exit=<rc>` 与 UBSan 行为 | 同上（sanitizers job 只在 CI 跑） | 38-06 归档后回填主表 #19053 行 Linux 段（读法照 38-04：`exit=0` 且 `count=0` 才写「无 sanitizer 报告」）；macOS / Windows 段保持 UNVERIFIED（U7） |
| #19050 播放中变体、内嵌轨上的 sub-delay 矩阵 | 38-02 未设计 | 无（结论表如实标注 UNVERIFIED） |
| #15172 样式级（::cue 着色 / 字体） | `vo=null` 下没有渲染，`sub-text` 看不见 | 阶段末真实窗口人工项 |
| #18286 HDR 路径 | 裁定不做（需 HDR10+PGS 样本与 HDR 显示） | 无 |
| P8 真实尺寸（≥720p/1080p）数值；P9 句柄判定 | 160x90 下界；30 次迭代不足以判定句柄 | Phase 41（MEM-03 真实尺寸重测；DirectWrite 句柄随访 ≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照） |
| Mimosa 对本计划三次提交的判定 | 对执行器不可见 | 编排者会话的 hook-status 记录 |

## Decisions Made

- 处置路线由用户本人裁定（`ladder-default`），执行器只记录、不替用户选；停点 (a) 按计划判据判「未触发」，用户未推翻。
- 前两测无效时都**停下汇报**而不是自行加测或改判据：第一次是汇报里标出 `subText` 40/40 为空；第二次是门 4 绿但 `subText` 仅 3/40 非空 → 四段式停点呈报。两次都由编排者只读诊断后裁定修正路线。
- 实现细节（计划字面之外，判据与样本没动）：cell 的 `main()` 开头 `stdout.encoding = utf8`（字幕文本是中文，重定向到文件时默认会用系统代码页）；`self` 行的 `proc` 由单独一次 `Get-Process -Id` 调用取（`_sample()` 的脚本保持计划原文）；self 行按勘误在第一次成功 open + 自检之后发出；最小二乘斜率在退化拟合（< 2 个不同 x）时记 0.0；临时目录删除尽力而为。
- 其余均按计划原样执行。

## Deviations from Plan

**编排者指令的偏差（派发 objective 明确要求，记录在案）**——只跳过 execute-plan.md 的记账步骤，其余一步未跳：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 1 | 编排者指令 | **不更新 STATE.md / ROADMAP.md / REQUIREMENTS.md**（跳过 `roadmap update-plan-progress`、`state.advance-plan` / `update-progress` / `record-metric` / `add-decision` / `record-session`、`update_requirements`）——编排者在 wave 结束后统一写 | 无；由编排者完成 |
| 2 | 编排者指令 | **不做记账提交、SUMMARY 写完不提交**（跳过 execute-plan.md 的最终 metadata commit） | 无；本文件以未跟踪形式留在 `.planning/phases/38-subi/` |

**编排者勘误与裁定（停点呈报之后，记录在案；用户 2026-12-29 已认可）**：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 3 | **编排者勘误 `97b96d9`（可否决，已认可）** | 计划 :143 的 `'sub-file'` → `'sub-files'`，并要求 cell 在 `openAndWaitRestart` 之后自检字幕轨已选中 | 任务 1 重做：首测 `de9b63e` 的 P8 / P9 测量无效（全程无字幕轨）；门禁命令与判据未动 |
| 4 | **编排者勘误 `adee361`（可否决，已认可）** | 计划 :142 / :143 的画面载体 `_lavfi` → `embeddedFixture('embedded_srt.mkv', 102154)`；自检收紧为外挂轨（`type: sub` 且 `external: true`）；self 行多一键 `"video"` | 第二测无效（lavfi 不可 seek、37/40 行停在片尾）；修正提交 `89d9f8d`；门禁命令与判据未动 |
| 5 | **编排者说明（判据不变，可否决）** | CI 占位措辞：U-B 已裁定并已派发，计划里「未推送」的括注不再属实 → 结论表写 `UNVERIFIED-因环境没跑（CI 已派发、尚未归档：…run id…）`，保留 `CI 腿: ` 前缀与 `因环境没跑` token，不写结论词 | 结论表「CI 腿结论」逐腿「已派发未归档 + run id」 |

**执行器在计划字面之外做的实现决定（判据与样本都没动）**：

| # | 类别 | 内容 | 验证 |
|---|---|---|---|
| 6 | 实现决定 | `stdout.encoding = utf8`（证据文件必须是 UTF-8） | 两份证据文件 UTF-8 可读，`subText` 原文为中文 |
| 7 | 实现决定 | `self` 行的 `proc` 由单独一次 PowerShell 调用取；`_sample()` 脚本保持计划原文 | self 行 `proc":"dartvm"` |
| 8 | 实现决定 | 退化拟合（< 2 个不同 x）的斜率记 0.0 | verify 用 k=20 / n=30，未触发 |
| 9 | 门禁过程 | 首测门 3 红一次（手写格式差两处）→ 只读预览 + Edit 套用 → 绿；在任何真实 bundle 门之前 | 第三测门 3 exit 0 |
| 10 | 门禁过程 | 任务 3 提交前用同一工具干跑门 10–19，提交后官方运行门 10–20；两次全绿 | 门 10–20 exit 0 |
| 11 | 工具说明 | 本会话没有 `gsd_run` 启动器：Step 0 的 `git.base-branch --is-protected` 直接调 `node gsd-tools.cjs`；跨阶段缺陷账本 `gsd_run windows append` 不可用——本计划没有 stub / 跳过的测试 / 未跑的门，无需登记 | — |

**Rule 1–3 自动修复**：门禁运行中没有。两处测量无效都不是门禁红、而是证据行揭示的，均停下交编排者诊断后按裁定修正。

**Total deviations:** 2 项编排者指令 + 3 项编排者勘误 / 说明 + 6 项执行器记录在案的决定 / 说明（没有一项由执行器改了判据或样本；判据的唯一改动是编排者的勘误 `97b96d9` / `adee361`，且用户已认可）。
**Impact on plan:** 三个任务、全部门禁与验收项都完成；任务 1 经两次无效测量后第三次有效，前两次的数字只作为「无效」保留在本 SUMMARY。

## Issues Encountered

- **`sub-file` 是 CLI 专用别名**：经 libmpv 创建时设置被静默忽略（`Mpv.create` 记进 `ignoredOptionsForTesting`），首测全程无字幕轨。执行器在首次汇报里标出 `subText` 40/40 为空；编排者诊断定位到 `options.c:730` / `m_option.h:789-791`。用户裁定 Phase 39 做文档 + 创建时提醒。
- **lavfi 源不能精确 seek**：第二测门 4 绿但 37/40 行 `subText` 为空，执行器停下汇报；编排者诊断证明 seek 停在片尾。换入库 `embedded_srt.mkv` 后 40/40 非空。
- **Mimosa 判定对执行器不可见**——如实记录，不宣称项目安全。
- **本机 Git Bash 的 `grep` 实为 `ugrep` 包装**：全文一律用 `command grep`；排除 / 包含按计划用 git pathspec。
- **工作树里有不属于本计划的已跟踪文件改动 / 未跟踪项**（执行器没有碰、也不在任何提交里）：宿主的 `.claude/state/*`、`.planning/state.json`、`.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、`evidence/`。提交范围以显式文件清单 + `--name-only` 核对。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **38-06**：U-B 已裁定「先推送git到github」且已派发（run 52370763709 / 52370771033，均在 89d9f8d）；归档后逐腿改写 `38-CONCLUSIONS.md`「CI 腿结论」与主表占位（#19053 行只改 Linux 段；macOS / Windows 保持 UNVERIFIED（U7））；38-06 的收尾守护可直接复用门 18 / 19 的两条命令。
- **Phase 39**：sub-file 陷阱文档 + 创建时提醒（CLI 别名清单见「后续阶段输入」）；#16580 Dart 规避 `reloadSubtitle`（不能靠 tid 变化判断重载完成；重载次轨会提升为主轨并清空 `secondary-sid`）；#18676 配方「每次 seek 后 sub-reload」随文档落地。
- **Phase 40**：#19022 / #19050 Dart 规避（HARD 更新后轻推 seek；内嵌变体在落地前是已知缺陷）。
- **Phase 41**：P8 真实尺寸重测（≥720p/1080p 载体、两段分进程）；DirectWrite 句柄随访。
- **未验证 / 遗留**：全部 CI 腿（归档前 UNVERIFIED）；Mimosa 对执行器提交的判定不可见；`target-colorspace-hint-mode` 未读。
- 无 stub、无跳过的测试、无未跑的 `<automated>` 门（任务 1 的 9 道 + 任务 3 的 11 道全部实跑）。
- **威胁面扫描**：没有新增安全相关面——cell 是测试侧 `dart run` 脚本，唯一的外部输入是已入库、已复核的只读样本（`embedded_srt.mkv` 经 `embeddedFixture()`），PowerShell 命令串只插值一个整数 PID（计划威胁模型 T-38-17 / T-38-18）；无 Threat Flags。

## Self-Check: PASSED

- 文件在盘：`packages/mpv_kit/test/fixtures/mem_probe_cell.dart`、`.planning/phases/38-subi/38-CONCLUSIONS.md`、本 SUMMARY（均 FOUND）。
- 提交是 HEAD 的祖先：`de9b63e`、`89d9f8d`、`7db6f6b`（执行器的三个）与 `97b96d9`、`adee361`（编排者勘误）全部 FOUND。
- 三个执行器提交的文件清单恰为各自的一个文件（`--name-only`）；不含 `packages/*/lib/`、`native/`、`.github/`、`.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、`evidence/`。
- 任务 2 验收项：本 SUMMARY 含「处置路线裁定」小节（选项 id / 原话 / 日期）、行「停点 (a)：未触发」、行「内嵌变体（U-C 已裁定 = 方案 (4)）」。
- `.planning/STATE.md` / `ROADMAP.md` / `REQUIREMENTS.md`：执行器未触碰；SUMMARY 未提交（归编排者）。
- 残留进程：相对开工基线新增 PID 0。

---
*Phase: 38-subi*
*Completed: 2026-12-29*
