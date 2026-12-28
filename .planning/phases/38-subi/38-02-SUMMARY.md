---
phase: 38-subi
plan: 02
subsystem: testing
tags: [subtitles, probe, real-bundle, libmpv, keep-open-pause, sub-text, sub-reload, sub-ass-override, mpv-19022, mpv-19050, mpv-16580, subi]

requires:
  - phase: 38-subi（plan 38-01）
    provides: "内嵌字幕 MKV 样本 test/fixtures/subtitles/embedded_ass.mkv（102,783 B）与 embedded_srt.mkv（102,154 B），只经 embeddedFixture() 读取；tools/check_patches.sh 的 .mimosa 排除"
  - phase: 37-rout-gsd-skill
    provides: "项目内路由 Skill：测试卫生路由四条规则（真实 bundle 三条 env 同一条命令、keep-open 规避先实测钉死、属性值断言、失败后 PID 级清理）与三档标签"
provides:
  - "探针地基：packages/mpv_kit/test/fixtures/subtitle_probe.dart（被测试文件相对导入的共享助手，不导入测试框架）——公开面 realBundleRequired / writeSilentWav / writeTextFile / writeOverlapAss / embeddedFixture / openAndWaitRestart / seekAndWaitRestart / until / subTextLines / subStartEnd / trackRows / probeRow / probeTimeout，38-03 / 38-05 直接引用（提交 94e88f0）"
  - "P0 前提钉死（SUBI-02 地基，ROUT-05）：mpv v0.42.0；默认 keep-open 在 EOF 置 pause=yes；keep-open-pause: no 下 EOF 后 pause 保持 no（2 s 观察窗内未翻转）；vo=null 暂停 + 精确 seek 后 sub-text 可读（3 行）；sub-add 接受原生分隔符路径（提交 94e88f0，本机 pin bundle VERIFIED）"
  - "P1 #19022 / #19050 家族探针（SUBI-02 / SUBI-04）：外挂 ASS / SRT 全部不复现（15 行）；内嵌 ASS / SRT 轨命中（3 → 1）；轻推回位有效；同位置单次 seek 也恢复（第一份证据）；内嵌轨只改字号 / 位置不丢行（第一份干净证据）——与编排者预实测一致，停点 (a) 候选已标记、未在本计划处置（提交 5825345）"
  - "P2 #16580 探针（SUBI-02）：命中——重载主轨 sid 1 → 3 且 secondary-sid 不变；重载次轨后次轨提升为主轨（sid 4）、secondary-sid → no、原主轨落选；无参重载当前主轨时 tid 被复用（4 → 4）、列表内容不变但 tracks 投影仍收到事件；内嵌轨上 sub-reload 报错且轨道集合不变——前四步与源码推断（U5）相符，是第一份运行期证据；不触发停点 (a)（提交 2736422）"
affects: [SUBI, 38-03, 38-05, 38-06, phase-39, phase-40, roadmap, requirements]

actuals:
  tokens: 9419      # chars/4 over the realized diff（四个新文件共 37,676 字符，全部已提交）。计划估 68,000 覆盖规划、预实测与证据整理；执行器实际落盘很小。
  tasks: 3
  commits: 3         # MEASURED: git rev-list --count 8797ca2310c05272d14e908de35f4e009e2fa877..HEAD（94e88f0 / 5825345 / 2736422）
  plan_head_before: 8797ca2310c05272d14e908de35f4e009e2fa877
  plan_head_after: 2736422ef4a38af61f7acb0cf87031ca4955860d

tech-stack:
  added: []
  patterns:
    - "被测试文件相对导入的测试助手（仓库首例）：test/fixtures/subtitle_probe.dart 带 library; 与文件头说明，不导入 package:test、不带 @TestOn；调用方写 import 'fixtures/subtitle_probe.dart';（放在 package: 组之后单独一行）"
    - "探针 = 记录仪器：expect 只钉前提（before == 3、前提回读），结论以 SUBI-PROBE {json} 证据行记录；证据行键序固定（schema、行内键、os 最后），原样进 SUMMARY"
    - "player.tracks / paused 等 MpvState 是事件投喂的投影（player.dart:222-226）：同步写属性之后不能立刻读投影，必须先 until(...) 等到事件（有界）；live 读（getProperty）与投影读不要混在同一次快照里"
    - "观察「没有变化」用订阅先行的有界窗口（.timeout），超时即观测结果，不是失败；观察「回到原样」同理（等一条与之前相同的投影）"
    - "缺库即失败头：realBundleRequired() 窄捕获 MpvLibraryNotFound，认 MPV_KIT_REQUIRE_LIBMPV（已设 → 抛 StateError 让运行失败；未设 → 返回跳过原因）；verify 用「汇总行无 ~N 跳过计数」守住"

key-files:
  created:
    - packages/mpv_kit/test/fixtures/subtitle_probe.dart（提交 94e88f0；公开面被 38-03 / 38-05 引用）
    - packages/mpv_kit/test/sub_probe_precondition_test.dart（提交 94e88f0；schema subi-p0-1）
    - packages/mpv_kit/test/sub_redecode_probe_test.dart（提交 5825345；schema subi-19022-1）
    - packages/mpv_kit/test/sub_reload_probe_test.dart（提交 2736422；schema subi-16580-1）
  modified: []

key-decisions:
  - "P0 (b1) 读 pause 之前先用 until(player.paused, (p) => p) 等到观测到的翻转，而不是 completed 之后只读一次——路由 Skill 测试卫生规则 2 的证据注记写明默认配置下该标志在 eof-reached 之后约 0.4 s 才置位，只读一次会在错误时刻量；等待是事件驱动且有界的"
  - "P0 (b2) 在 EOF 读到 pause=no 之后再对 paused 观察流做 2 s 有界负向观察（订阅先行、超时 = 未翻转）：默认配置的翻转会晚到，单次读到 no 证明不了「一直是 no」"
  - "P1 的 hit 只在 time-pos 与目标点 3.0 s 相差 ≤ 0.01 s 时按 after < before 计算，否则记 null——本次 26 行的 timePosAfter 全是 3.0，没有 null"
  - "P2 步骤 4（无参 sub-reload）与步骤 5（内嵌轨）不依赖「新 tid 出现」：按源码 find_new_tid（loadfile.c:498-507）步骤 4 重加的轨会拿回同一个 tid、列表内容不变；两步都用订阅先行的 5 s 有界窗口等「变化」或「回到原样」，超时是观测结果（实测步骤 4 的窗口在 1 s 内收到事件，步骤 5 等满 5 s）"
  - "任务 3 verify 第 2 条首次运行即红 → 按派发约束停下报告（不重跑、不改判据、不提交）；编排者裁定采纳方案 (1)（步骤 1 补事件驱动有界等待，记为编排者批准的偏差）并授权重跑一次 → 第二次全绿 → 提交 2736422"
  - "dart format 不是本计划的门禁；三份文件按 --output=none 预检的结果用 Edit 手工套用格式器的布局变化（未用 Bash 改文件）"
  - "执行器没有写 STATE.md / ROADMAP.md / REQUIREMENTS.md、没有做记账提交、SUMMARY 写完不提交——归编排者（派发 objective 的明确指令）"

patterns-established:
  - "真实 bundle 探针命令：H=\"$PWD/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib\" 且 PATH 前置 + MPV_KIT_LIBMPV_PATH + MPV_KIT_REQUIRE_LIBMPV=1 在同一条 Bash 命令里导出；每次跑测试前后各记一次 tasklist 基线（PID 级 diff）"
  - "证据文件只写 .planning/phases/38-subi/evidence/（不入库）；提交范围以计划 files_modified 为准逐项核对"
  - "任何门禁为红即停下汇报、不自行重跑；重跑只能由编排者裁定授权（本计划任务 3 的先例：停点呈报 → 裁定 → 仅此一次）"

# 计划声明 requirements: [SUBI-02, SUBI-04]，按模板原样抄录。两条需求在本计划只完成各自的一部分：
# SUBI-02 还需 38-03 的 P3（#18676），SUBI-04 还需 38-03 的 P5 与 38-05 的 P8 / P9；REQUIREMENTS.md 归编排者。
requirements-completed: [SUBI-02, SUBI-04]

coverage:
  - id: D1
    description: "探针地基：共享助手 fixtures/subtitle_probe.dart + P0 前提钉死（mpv v0.42.0、默认 keep-open 在 EOF 置 pause、keep-open-pause: no 下不置、vo=null 下 sub-text 可读）；六条 CI Dart 腿因未推送未跑"
    requirement: SUBI-02
    verification:
      - kind: integration
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && timeout 240 dart test test/sub_probe_precondition_test.dart（真实 pin bundle；No issues found!；00:04 +4: All tests passed!；4 行 subi-p0-1；提交后 tracer 重跑再次全绿）"
        status: pass
      - kind: e2e
        ref: "CI 六条 Dart 腿（native-verify.yml，linux ×2 / macos ×2 / windows ×2）——因环境没跑（未推送）"
        status: unknown
    human_judgment: false
  - id: D2
    description: "P1 #19022 / #19050 家族探针：外挂 6 组不复现、内嵌 2 组命中（3 → 1）、R 轻推回位 / R2 单次 seek 恢复、内嵌对照不丢行；与编排者预实测一致，停点 (a) 候选已标记未处置"
    requirement: SUBI-04
    verification:
      - kind: integration
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && timeout 240 dart test test/sub_redecode_probe_test.dart（真实 pin bundle；00:00 +9: All tests passed!；26 行 subi-19022-1，十个 probe 键齐）；六个 vendored 锚点核对 exit 0；git ls-files 'native/patches/0013-*' 为空"
        status: pass
      - kind: e2e
        ref: "CI 六条 Dart 腿——因环境没跑（未推送）"
        status: unknown
    human_judgment: false
  - id: D3
    description: "P2 #16580 探针：两轨重载对 sid / secondary-sid 的影响（步骤 1–4，与源码推断相符）与内嵌轨上 sub-reload 的范围确认（步骤 5：报错、轨道集合不变，与预实测一致）"
    requirement: SUBI-02
    verification:
      - kind: integration
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && timeout 240 dart test test/sub_reload_probe_test.dart（真实 pin bundle；编排者授权的第二次运行：No issues found!；00:05 +2: All tests passed!；5 行 subi-16580-1 含 \"step\":\"5-embedded\"）；四个 vendored 锚点 exit 0"
        status: pass
      - kind: e2e
        ref: "CI 六条 Dart 腿——因环境没跑（未推送）"
        status: unknown
    human_judgment: false

duration: 39min
completed: 2026-12-28
status: complete
---

# Phase 38 Plan 02: 探针地基 + P0 / P1 / P2 Summary

**探针共享助手与 P0 四项前提在真实 pin bundle 上钉死（mpv v0.42.0、默认 EOF 置 pause / `keep-open-pause: no` 不置、`vo=null` 下 `sub-text` 3 行），P1 的 26 行证据与编排者预实测一致（外挂不复现、内嵌 3 → 1 命中、轻推与单次 seek 都恢复，停点 (a) 候选已标记未处置），P2 的 5 行证据显示 #16580 命中且与源码推断相符（重载次轨会把它提升为主轨、`secondary-sid` 归 no；内嵌轨上 `sub-reload` 报错）——任务 3 的首次门禁红经停点呈报、编排者裁定后授权重跑一次转绿。**

## Performance

- **Duration:** 约 39 min（2026-12-28T13:46:59Z → 14:26Z；其中任务 3 含一次红门禁 + 停点呈报 + 裁定后的授权重跑）
- **Started:** 2026-12-28T13:46:59Z（21:46:59 +0800）
- **Completed:** 2026-12-28T14:26Z（22:26 +0800；最后一次提交 2736422 落在 14:23Z）
- **Tasks:** 3 / 3
- **Files modified:** 4（全部新建：助手 + 三份测试，全部已提交）——与计划 `files_modified` 四个路径逐项相同

## Accomplishments

- **任务 1（tracer，提交 `94e88f0`）**：`test/fixtures/subtitle_probe.dart`（仓库第一份「被测试文件相对导入」的助手：`library;` 头、不导入测试框架、不带 `@TestOn`；13 个公开成员、常量 `probeTimeout`）与 `test/sub_probe_precondition_test.dart`（四个用例、四行 `subi-p0-1`）。真实 bundle：`dart analyze --fatal-infos` → `No issues found!`，`00:04 +4: All tests passed!`，无 `~N` 跳过。提交后 tracer 反馈门重跑第 1–4 条全部 exit 0。
- **任务 2（提交 `5825345`）**：`test/sub_redecode_probe_test.dart`，9 个用例、26 行 `subi-19022-1`，十个 probe 键齐；六个 vendored 锚点（`dec_sub.c:321 / :327 / :350 / :413`、`sd_ass.c:1101 / :1105`）仍命中；`native/patches/` 零 `0013-*`。结果与编排者预实测一致（外挂不复现、内嵌命中、轻推回位），并多出两条第一份证据（R2、内嵌对照）。
- **任务 3（提交 `2736422`）**：`test/sub_reload_probe_test.dart`，2 个用例、5 行 `subi-16580-1`（步骤 1–5）。verify 第 2 条首次运行红（步骤 1 前提：`selected` 读到 `[true, false]`）→ 停点呈报 → 编排者裁定（步骤 1 在写 `secondary-sid` 后补事件驱动有界等待，记为编排者批准的偏差）→ 授权重跑一次：`00:05 +2: All tests passed!`，四条门禁全绿。四个 vendored 锚点（`command.c:6841 / :6871`、`loadfile.c:498 / :903`）仍命中。

## Task Commits

每个任务一次原子提交；三次提交都走计划原文的 `gsd-tools query commit … --files …`（钩子照常运行，无 `--no-verify`），`git show --name-only` 与计划的文件清单逐项相同，无文件删除：

1. **Task 1: Tracer — 探针地基** - `94e88f0`（test(mpv_kit)）— `test/fixtures/subtitle_probe.dart`、`test/sub_probe_precondition_test.dart`
2. **Task 2: P1 — #19022 / #19050 家族探针** - `5825345`（test(mpv_kit)）— `test/sub_redecode_probe_test.dart`
3. **Task 3: P2 — #16580 探针** - `2736422`（test(mpv_kit)）— `test/sub_reload_probe_test.dart`

```text
2736422 test(mpv_kit): #16580 sub-reload 探针 P2（SUBI-02，只记录不处置）
5825345 test(mpv_kit): #19022 / #19050 家族复现探针 P1（SUBI-02 / SUBI-04，只记录不处置）
94e88f0 test(mpv_kit): 字幕探针共享助手与 P0 前提钉死（SUBI-02 地基，ROUT-05）
```

**Plan metadata:** 无——按派发 objective，SUMMARY 与 STATE.md / ROADMAP.md / REQUIREMENTS.md 的记账提交归编排者（本文件以未跟踪形式留在 `.planning/phases/38-subi/`，未提交）。

`plan_head_before` = `8797ca2310c05272d14e908de35f4e009e2fa877`（派发时 HEAD，与编排者提示词一致）；`plan_head_after` = `2736422ef4a38af61f7acb0cf87031ca4955860d`；`git rev-list --count` = **3**（实测）。

## Files Created/Modified

- `packages/mpv_kit/test/fixtures/subtitle_probe.dart` - 共享助手：缺库即失败头 `realBundleRequired()`、`writeSilentWav` / `writeTextFile` / `writeOverlapAss`、只读取用的 `embeddedFixture`（字节数 + EBML 魔数逐次校验）、订阅先行的 `openAndWaitRestart` / `seekAndWaitRestart`、有界 `until`、`subTextLines` / `subStartEnd` / `trackRows`、证据行 `probeRow`、常量 `probeTimeout`（30 s）
- `packages/mpv_kit/test/sub_probe_precondition_test.dart` - P0 前提钉死（四个用例，schema `subi-p0-1`）
- `packages/mpv_kit/test/sub_redecode_probe_test.dart` - P1 复现探针（A / B / C 外挂 + 内嵌 / D / N / S / E-A / E-S / R / R2，schema `subi-19022-1`）
- `packages/mpv_kit/test/sub_reload_probe_test.dart` - P2 复现探针（步骤 1–5，schema `subi-16580-1`）

本地证据（不入库，`.planning/phases/38-subi/evidence/`，本计划新增 14 个文件）：`p0-verify3.txt`、`p0-verify3-tracer-rerun.txt`、`p1-verify2.txt`、`p2-verify2.txt`（任务 3 首次红运行）、`p2-verify2-rerun-authorized.txt`（裁定授权的第二次运行）与九份 `tasklist` 基线（`p0-tasklist-before / -after / -after-tracer-rerun`、`p1-tasklist-before / -after`、`p2-tasklist-before / -after`、`p2-tasklist-before-rerun / -after-rerun`）。

## P0 钉死（任务 1，提交 `94e88f0`）

环境：本机 pin bundle `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（2,521,600 B，sha256 `2369795556b27f8e6d34057a2d5e828d5c80d8730f2b320ea7f07c62e0c78914`，与上一级 `MANIFEST.txt:51` 一致——开工前只读核对；`packages/mpv_kit/.dart_tool/lib/libmpv-2.dll` 本机不存在）；Dart SDK 3.14.3；全部命令在仓库根的 Git Bash 里原样运行（单行）。

四项观测原值（证据 `evidence/p0-verify3.txt`，提交后 tracer 重跑 `evidence/p0-verify3-tracer-rerun.txt` 的四行与之逐字相同）：

| # | 前提 | 观测原值 | 标签 |
|---|---|---|---|
| a | `mpv-version` 含 `0.42.0` | `mpv v0.42.0` | **VERIFIED · 本机 pin bundle（2026-12-28）**；CI 六腿 UNVERIFIED（未推送） |
| b1 | 默认 keep-open：EOF 后 `pause` | 回读 `keep-open-pause` = `yes`；EOF 后 `pause` = `yes` | **VERIFIED · 本机 pin bundle**；CI 六腿 UNVERIFIED（未推送） |
| b2 | `keep-open-pause: no`：EOF 后 `pause` | 回读 `keep-open-pause` = `no`；EOF 后 `pause` = `no`，其后 2 s 观察窗内 `paused` 观察流未翻转 | **VERIFIED · 本机 pin bundle**（ROUT-05 规则 2 的规避由此钉死，U1 关闭）；CI 六腿 UNVERIFIED（未推送） |
| c | `vo=null` + 暂停 + 精确 seek + 等 `PlaybackRestartEvent` 后 `sub-text` | `lines` = `3`（外挂 `overlap.ass` 三条重叠事件同屏；`sub-add` 接受了原生分隔符路径） | **VERIFIED · 本机 pin bundle**（U2 关闭）；CI 六腿 UNVERIFIED（未推送） |

```text
SUBI-PROBE {"schema":"subi-p0-1","probe":"mpv-version","version":"mpv v0.42.0","os":"windows"}
SUBI-PROBE {"schema":"subi-p0-1","probe":"keep-open-default","keepOpenPause":"yes","pauseAtEof":"yes","os":"windows"}
SUBI-PROBE {"schema":"subi-p0-1","probe":"keep-open-no","keepOpenPause":"no","pauseAtEof":"no","os":"windows"}
SUBI-PROBE {"schema":"subi-p0-1","probe":"vo-null-subtext","lines":3,"os":"windows"}
```

门禁原文（verify 第 3 条，首次运行）：`Analyzing mpv_kit...` / `No issues found!` / `00:04 +4: All tests passed!`，exit 0；`subi-p0-1` 行数 4。verify 第 1 / 2 / 4 条（存在性、助手不导入 `package:test/test.dart`、两份文件零 `ignore_for_file` / `// ignore:` / `Future.delayed` / `.sleep(`）全部 exit 0。`dart_test.yaml` / `pubspec.yaml` / `analysis_options.yaml` 相对 37d7f15 零改动（`git diff --stat` 为空）。

## 进程清理（U14，ROUT-05 规则 4）

运行前后的 `tasklist | grep -i -E 'dartvm|dart\.exe'` 基线对比（PID 级 `comm -13` diff）：

| 时点 | dart.exe + dartvm.exe 进程数 | 相对前一次新增 PID |
|---|---|---|
| P0 跑前（`p0-tasklist-before.txt`，13:54:35Z） | 17 | — |
| P0 跑后 | 17 | 0 |
| P0 tracer 重跑后 | 17 | 0 |
| P1 跑前 / 跑后 | 17 / 17 | 0 |
| P2 首次（红）运行跑前 / 跑后 | 17 / 17 | 0 |
| P2 裁定授权重跑跑前 / 跑后 | 17 / 17 | 0 |
| 全部结束时 | 17 | 0（相对开工基线） |

绿色运行与那次红运行都没有留下 `dart.exe` / `dartvm.exe`；本机常驻的 17 个属于 IDE 与工具链（语言服务、tooling daemon、MCP 服务），一个都没有动。

只在本计划的测试失败 / 挂起后使用的清理命令（PID 级，按本计划的测试文件名过滤命令行，不按进程名批量杀；38-03 / 38-05 复用时换成各自的文件名）：

```powershell
Get-CimInstance Win32_Process -Filter "Name='dartvm.exe' OR Name='dart.exe'" |
  Where-Object { $_.CommandLine -match 'sub_probe_precondition_test|sub_redecode_probe_test|sub_reload_probe_test' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
```

（Git Bash 下的等价写法：先按上面的过滤列出 PID，再 `taskkill //PID <pid> //T //F`——一条 `dart …` 命令是 `dart.exe` 启动器 + `dartvm.exe` 子进程，两个都要杀。）

## P1 结论（任务 2，提交 `5825345`）

证据 `evidence/p1-verify2.txt`：`00:00 +9: All tests passed!`，exit 0，26 行 `subi-19022-1`。公共前置（外挂：10 s WAV + 外挂字幕、暂停、精确 seek 3.0 s；内嵌：38-01 的 MKV 默认轨）的 `before` 全部为 3；26 行的 `timePosAfter` 全部是 `3.0`（没有一行需要记 null）。

证据行原文（逐行，未改动）：

```text
SUBI-PROBE {"schema":"subi-19022-1","probe":"A","variant":"ass","option":"sub-ass-override","value":"force","before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"N","variant":"ass","option":"seek","value":"3.0","before":3,"after":3,"timePosAfter":3.0,"hit":false,"afterNudge":3,"timePosChanged":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"B","variant":"ass","option":"sub-ass","value":"no","before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"B","variant":"ass","option":"sub-ass","value":"yes","before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"B","variant":"ass","option":"sub-ass-style-overrides","value":"FontName=Arial","before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"B","variant":"ass","option":"sub-ass-style-overrides","value":"","before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"ass","option":"sub-font-size","value":45,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"ass","option":"sub-font-size","value":35,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"ass","option":"sub-font-size","value":65,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"ass","option":"sub-pos","value":100,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"ass","option":"sub-pos","value":95,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"ass","option":"sub-pos","value":65,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"embedded-ass","option":"sub-font-size","value":45,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"embedded-ass","option":"sub-font-size","value":35,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"embedded-ass","option":"sub-font-size","value":65,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"embedded-ass","option":"sub-pos","value":100,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"embedded-ass","option":"sub-pos","value":95,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"C","variant":"embedded-ass","option":"sub-pos","value":65,"before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"D","variant":"ass","option":"sub-ass-override","value":"force","before":3,"after":3,"timePosAfter":3.0,"hit":false,"delay":0.0,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"D","variant":"ass","option":"sub-ass-override","value":"force","before":3,"after":3,"timePosAfter":3.0,"hit":false,"delay":0.5,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"D","variant":"ass","option":"sub-ass-override","value":"force","before":3,"after":3,"timePosAfter":3.0,"hit":false,"delay":-0.29,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"S","variant":"srt","option":"sub-ass-override","value":"force","before":3,"after":3,"timePosAfter":3.0,"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"E-A","variant":"embedded-ass","option":"sub-ass-override","value":"force","before":3,"after":1,"timePosAfter":3.0,"hit":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"R","variant":"embedded-ass","option":"seek","value":"3.01,3.0","before":3,"after":1,"timePosAfter":3.0,"hit":true,"afterRecover":3,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"E-S","variant":"embedded-srt","option":"sub-ass-override","value":"force","before":3,"after":1,"timePosAfter":3.0,"hit":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-19022-1","probe":"R2","variant":"embedded-ass","option":"seek","value":"3.0","before":3,"after":1,"timePosAfter":3.0,"hit":true,"afterRecover":3,"os":"windows"}
```

逐变体结论（「命中」= HARD 变化前 `sub-text` 3 行 → 变化后 < 3 行且 `time-pos` 仍在 3.0 s ± 0.01 s；问题方位 = 报告的根因链，行号以 38-RESEARCH.md Q4 为准；六个锚点行由 verify 第 4 条实测仍命中）：

| 变体 | 实测 | 命中 / 不复现 | 问题方位（file:line） | 标签 |
|---|---|---|---|---|
| A 外挂 ASS，暂停，`sub-ass-override` → `force` | 3 → 3 | **不复现** | 不适用（未命中）；报告的链：`sd_ass.c:1101-1107` → `command.c:8461-8462` → `dec_sub.c:410-418`（`:413`）、`:327` | VERIFIED · 本机 pin bundle（2026-12-28）；CI 六腿 UNVERIFIED（未推送） |
| B `sub-ass` no → yes、`sub-ass-style-overrides` 写入 → 清空（**暂停态**） | 3 → 3 → 3 → 3 | **不复现** | 同上 | VERIFIED · 本机 pin bundle；**#19050 的播放中变体未探（UNVERIFIED）**，38-05 结论表照此标注 |
| C 对照（外挂 ASS）：`sub-font-size` 45 / 35 / 65、`sub-pos` 100 / 95 / 65 | 6 行全 3 → 3 | 不丢（符合预期） | 这些选项只 `UPDATE_OSD`（38-RESEARCH Q4：`options.c:384`、`osd.c:49`） | VERIFIED · 本机 pin bundle |
| C 对照（**内嵌 ASS 轨**，独立 Player、从未打坏） | 6 行全 3 → 3 | **不丢**——「内嵌轨只改字号 / 位置会不会丢行」的第一份干净证据（不参与与预实测的一致性判定） | 同上 | VERIFIED · 本机 pin bundle |
| D `sub-delay` ∈ {0, +0.5, −0.29}（seek 前写入，外挂 ASS）再 HARD | 3 → 3 ×3 | 不复现；正延迟没有使丢失更早 / 更多（外挂轨上本就不丢；Pitfall 10 的两次叠加在外挂轨上不可见，内嵌轨未做延迟矩阵） | `dec_sub.c:321` / `:350`（Pitfall 10） | VERIFIED · 本机 pin bundle |
| N 轻推（A 之后同位置再 seek 一次） | `afterNudge` 3，`timePosChanged` false | A 本就未命中，N 在外挂轨上只是记录，不构成「恢复」证据 | — | VERIFIED · 本机 pin bundle |
| S 外挂 SRT | 3 → 3 | **不复现** | 同 A | VERIFIED · 本机 pin bundle |
| **E-A 内嵌 ASS 轨** | **3 → 1** | **命中** | `sd_ass.c:1101-1106`（重建清掉预装标记 `dec_sub.c:537-542`，demuxer 从头重读 `player/sub.c:118-122`）→ `command.c:8461-8462` → `dec_sub.c:413`（只从 `cached_pkt_pos` 重解码；更早的包已在 `:327` 释放） | VERIFIED · 本机 pin bundle；CI 六腿 UNVERIFIED（未推送） |
| **E-S 内嵌 SRT 轨** | **3 → 1** | **命中** | 同 E-A | VERIFIED · 本机 pin bundle；CI 六腿 UNVERIFIED（未推送） |
| R 轻推回位（E-A 命中后 3.01 s → 3.0 s） | `afterRecover` 3 | 回位有效 | — | VERIFIED · 本机 pin bundle（与预实测一致） |
| R2 同位置单次 seek（E-A 命中后只 seek 3.0 s） | `afterRecover` 3 | **也恢复**——编排者未单独验证过（预实测 UNVERIFIED），这是第一份证据 | — | VERIFIED · 本机 pin bundle；CI 六腿 UNVERIFIED（未推送） |

**与编排者预实测的一致性判定**（预实测 2026-12-28，同一 pin bundle：外挂 ASS / SRT 28 条记录不复现、内嵌 8/8 命中、轻推后回位）：本次外挂 15 行（A 1 + B 4 + C 6 + D 3 + S 1）全部 3 → 3；E-A / E-S 命中（3 → 1）；所有外挂与 E-A / E-S 用例 `before == 3`；所有 `timePosAfter` = 3.0 → **一致（计划的情形 (i)）**。

> **停点 (a) 候选：#19022 内嵌变体命中，唯一根因修复在未合并 PR #19054（GitHub 上只关联 #19050）。** 不在本计划呈报或处置，由 38-05 的阻塞检查点统一呈报。

守护门：verify 第 4 条六个锚点（`dec_sub.c:321 sub_delay` / `:327 TA_FREEP` / `:350 pts_to_subtitle` / `:413 cached_pkt_pos`、`sd_ass.c:1101 UPDATE_SUB_HARD` / `:1105 assobjects_destroy`）逐行实测仍命中，exit 0；verify 第 5 条 `git ls-files -- 'native/patches/0013-*'` 为空，exit 0。内嵌样本只读：三个 MKV 与 `sub.sup` 在 P1 提交前的 sha256 与 38-01 记录逐字相同（`cab38ae4…` / `03104e92…` / `350ca768…` / `f621317a…`），`git status --porcelain -- packages/mpv_kit/test/fixtures/` 无已跟踪文件改动。

## P2 结论（任务 3，提交 `2736422`）

证据 `evidence/p2-verify2-rerun-authorized.txt`（编排者裁定授权的第二次运行）：`No issues found!`，`00:05 +2: All tests passed!`，exit 0，5 行 `subi-16580-1`（步骤 1–5）。首次运行（`evidence/p2-verify2.txt`）是红的，经过见本节末「首次门禁红与裁定」。

证据行原文（逐行，未改动；`trackIds` / `selected` / `externalBasename` 三列与 `track-list` 顺序对齐，id 写作 `<type>:<id>`，因为 mpv 的轨道 id 按类型编号）：

```text
SUBI-PROBE {"schema":"subi-16580-1","step":"1-baseline","sid":1,"secondarySid":2,"trackIds":["audio:1","sub:1","sub:2"],"selected":[true,true,true],"externalBasename":[null,"X.ass","Y.ass"],"hit":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-16580-1","step":"2-reload-main","sid":3,"secondarySid":2,"trackIds":["audio:1","sub:2","sub:3"],"selected":[true,true,true],"externalBasename":[null,"Y.ass","X.ass"],"hit":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-16580-1","step":"3-reload-secondary","sid":4,"secondarySid":false,"trackIds":["audio:1","sub:3","sub:4"],"selected":[true,false,true],"externalBasename":[null,"X.ass","Y.ass"],"hit":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-16580-1","step":"4-reload-current","sid":4,"secondarySid":false,"trackIds":["audio:1","sub:3","sub:4"],"selected":[true,false,true],"externalBasename":[null,"X.ass","Y.ass"],"hit":true,"trackIdsBefore":["audio:1","sub:3","sub:4"],"reloadError":null,"os":"windows"}
SUBI-PROBE {"schema":"subi-16580-1","step":"5-embedded","sid":1,"secondarySid":false,"trackIds":["video:1","audio:1","sub:1"],"selected":[true,true,true],"externalBasename":[null,null,null],"hit":null,"reloadError":"MpvException(command @ command_async): error running command","trackIdsBefore":["video:1","audio:1","sub:1"],"os":"windows"}
```

逐步结论（重载前后 `sid` / `secondary-sid` 原值与轨道明细）。步骤 2–4 是**第一份运行期证据**，没有预实测可比，只写「实测值 + 与源码推断相符 / 不符」，不做停下判定；问题方位 = 38-RESEARCH Q5 的源码链，四个锚点由 verify 第 4 条实测仍命中：

| 步骤 | 实测 | 与源码推断（U5：`find_new_tid` = 现存最大 tid + 1，`loadfile.c:498-507`） | 标签 | 问题方位（file:line） |
|---|---|---|---|---|
| 1 基线 | `sid` 1、`secondary-sid` 2；`[audio:1, sub:1, sub:2]`，`selected` 全 true；`[—, X.ass, Y.ass]`；`hit` false（前提） | 前提成立（Q5 步骤 1 的期望值逐项相符） | VERIFIED · 本机 pin bundle（2026-12-28）；CI 六腿 UNVERIFIED（未推送） | — |
| 2 重载主轨（`sub-reload 1`） | `sid` 1 → **3**，`secondary-sid` 2 → **2**（不变）；`[audio:1, sub:2, sub:3]`，`selected` 全 true；`[—, Y.ass, X.ass]`；`hit` true | **相符**：新 tid 3 = 现存最大（2）+ 1；tid 1 消失；`secondary-sid` 不变；sub:3 = X.ass | VERIFIED · 本机 pin bundle；CI 六腿 UNVERIFIED | `command.c:6841`（只重载 `is_external` 的轨）、`:6871`（新轨切为主轨 `mp_switch_track(…, 0)`）、`loadfile.c:498-507`（`find_new_tid`）、`:903-914`（`mp_deselect_track`） |
| 3 重载次轨（`sub-reload 2`） | `sid` 3 → **4**，`secondary-sid` 2 → **false**；`[audio:1, sub:3, sub:4]`，`selected` `[true, false, true]`；`[—, X.ass, Y.ass]`；`hit` true | **相符，且与 #16580 的描述一致**：次轨被提升为主轨（sid 4）、`secondary-sid` 归 no、原主轨 sub:3 落选、sub:4 = Y.ass；新 tid 4 = 现存最大（3）+ 1 | VERIFIED · 本机 pin bundle；CI 六腿 UNVERIFIED | 同上（`:903-914` 清掉次轨槽位、`:6871` 把新轨切到主轨、`loadfile.c:852-855` 原主轨 `selected = false`） |
| 4 无参重载（= 当前主轨 tid 4） | `sid` 4 → **4**，`secondary-sid` false → false；列表与重载前**逐项相同**（`trackIdsBefore` = `trackIds`）；`reloadError` null；`hit` true | **相符于 `find_new_tid` 的定义，但 tid 被复用**：移除 tid 4 后现存最大 sub tid 是 3 → 新 tid 又是 4。Q5 的简化说法「单调递增、不复用」在「被重载的轨自己就是最大 tid」时不成立——复用的是编号（按源码轨是卸载再重加，Q5） | VERIFIED · 本机 pin bundle（第一份证据）；CI 六腿 UNVERIFIED | `command.c:7821`（无参 → `id = -1` → 当前主字幕轨，`loadfile.c:917-921`）、`loadfile.c:498-507` |
| 5 内嵌轨（`sub-reload 1`） | 报错 **`MpvException(command @ command_async): error running command`**；5 s 观察窗内 `track-list` 无变化（前后都是 `[video:1, audio:1, sub:1]`，`sid` 1、`secondary-sid` false）；`hit` null（不适用） | **与编排者预实测一致**（报错、轨道集合不变）；没有出现「内嵌轨上 `sub-reload` 成功」的停下条件 | VERIFIED · 本机 pin bundle；CI 六腿 UNVERIFIED | `command.c:6841`（`is_external && external_filename` 才重载）；手册 `input.rst:749-753`「Works on external subtitle files only」 |

**结论**：#16580 在本机 pin bundle 上**命中**（VERIFIED · 2026-12-28；CI 六腿 UNVERIFIED）——`sub-reload` 重载主轨会换 tid（1 → 3），重载次轨会把次轨提升为主轨并清空 `secondary-sid`、让原主轨落选；上游无修复 PR，不触发停点 (a)（ADVISORY-patch-ladder.md:35，CLAIMED）；处置归 Phase 39 的 `reloadSubtitle` 形态（SUBT-05，Dart 规避）。

**给 38-03 / Phase 39 的两条附带观测（本计划顺带量到，没有专门探）**：

- 步骤 4 的 5 s 窗口**在 1 s 内**就等到了一条与重载前内容相同的 `track-list` 事件（用例 1 在 `00:00 +1` 结束，整个运行的 `00:05` 全是步骤 5 的窗口）。也就是说，重载结果与重载前逐项相同时，`player.tracks` 投影**仍然会收到事件**（卸载、重加、切换各自都会通知：`loadfile.c:954` / `:542` / `:886`）。38-VALIDATION.md 里「单轨 `sub-reload` 后 `track-list` 内容不变 → `player.tracks` 不发事件」的说法在两轨情形下不成立；单轨情形本计划没有量，仍是 UNVERIFIED——38-03 任务 1 若要用 `player.tracks` 等 `sub-reload` 完成，建议先在自己的样本上钉一次。VERIFIED（两轨情形，本机 pin bundle）。
- 无参 `sub-reload` 重载「自己就是最大 tid 的主轨」时 tid 不变（4 → 4）：Phase 39 的 `reloadSubtitle` 不能靠「tid 变了」判断重载完成。VERIFIED（本机 pin bundle）。

**首次门禁红与裁定**：verify 第 2 条第一次运行 exit 1（`00:05 +1 -1: Some tests failed.`，证据 `evidence/p2-verify2.txt`）——步骤 1 在 `setProperty('secondary-sid', 2)` 之后立刻读 `trackRows()`，第二条 sub 轨读到 `selected: false`：

```text
  Expected: [true, true]
   Actual: [true, false]
    Which: at location [1] is <false> instead of <true>
  precondition: main and secondary must both read selected (got [true, false])
  test\sub_reload_probe_test.dart 98:9  main.<fn>.<fn>
```

执行器按派发约束停下呈报（不重跑、不改判据、不提交）。编排者只读核实后裁定采纳方案 (1)：`tracks` 是 `_bind('track-list', …)` 的事件投喂投影（`player.dart:222-226`），同步写之后立刻读 = 旧快照；`loadfile.c:874` 对任何槽位都置 `track->selected = true`、通知在其后（`:886`）；计划禁令 4 本就要求每个等待事件驱动且有界，步骤 1 漏写等待是计划文本的疏漏。于是只在步骤 1 加了 `await until(p.tracks, _bothSubsSelected)`（助手默认 10 s 上限），授权重跑一次 → 四条门禁全绿 → 提交。没有加 `Future.delayed` / sleep / 循环重试，证据行的 schema、键与 `expect` 的含义都没动，样本没动。

## 影响面留痕与上游状态复核（ROUT-06；编排者在派发前实跑并写进提示词，执行器原样粘贴——执行器自己不跑 MCP、不跑 `gh`）

### A. 上游状态复核（`gh` 经代理 `http://127.0.0.1:7897`；仓库 mpv-player/mpv；2026-12-28 21:09 +0800 实跑，同日复用于本计划）

| 对象 | state | isDraft | reviewDecision | changedFiles | mergedAt | closingIssuesReferences | updatedAt | title |
|---|---|---|---|---|---|---|---|---|
| PR #19054 | OPEN | false | ""（无） | 4 | null | #19050（仅此一个） | 2026-12-27T19:30:02Z | dec_sub: keep packets of visible subtitles for redecoding |
| PR #19057 | OPEN | false | ""（无） | 1 | null | #19053 | 2026-12-27T19:03:37Z | dec_sub: don't sort an empty list of lines |
| PR #18911 | OPEN | false | ""（无） | 1 | null | #18676 | 2026-12-27T07:30:33Z | demux_lavf: seek SUP files to a complete display set |
| PR #18991 | MERGED | false | ""（无） | 1 | 2026-12-14T21:43:28Z | （无） | 2026-12-14T21:43:32Z | sub/packer: use pool for packaged images |
| issue #19022 | OPEN | — | — | — | — | — | 2026-12-20T22:30:46Z | Embedded ASS subtitle events disappear when changing sub-ass-override during paused playback (libmpv 0.42.0) |

结论：与计划前提一致——#19054 **只关联 #19050**（SUMMARY 里一律这样写，不写成它修 #19022）；#19057 / #18911 两条修复 PR 均未合并；严格补丁阶梯（未合并的上游 PR 不携带）的前提不变。

### B. 影响面留痕（code-review-graph `get_impact_radius_tool`；repo_root `D:/mpv_kit`；max_depth=1，detail_level=compact；changed_files = 本计划的四个新文件）

```text
{"status":"ok","summary":"Showing 0 of 0 impacted files (best-first).","changed_file_count":4,"changed_files_omitted":0,"unmatched_files":["packages/mpv_kit/test/fixtures/subtitle_probe.dart","packages/mpv_kit/test/sub_probe_precondition_test.dart","packages/mpv_kit/test/sub_redecode_probe_test.dart","packages/mpv_kit/test/sub_reload_probe_test.dart"],"unmatched_files_total":4,"unmatched_files_truncated":false,"impacted_files":[],"impacted_file_count":0,"total_impacted":0,"truncated":false,"resolution":"all","unresolved_call_sites":0,"confidence":"target not indexed: no node matching 'subtitle_probe.dart', so this 0 is not evidence that none exist"}
```

解读（编排者）：四个文件在 HEAD 都还不存在（`unmatched_files` 4 个），所以没有既有的受影响文件；工具自己注明「目标尚未索引，这个 0 不是不存在的证明」——对纯新增的测试 / 助手文件这是自然结果，唯一的消费方是本计划与 38-03 的探针测试 themselves。

## Mimosa 提交钩子的结论

- 执行器的 Write / Edit、三次 `gsd-tools query commit`（正常 `git commit`，钩子照常运行，没有 `--no-verify`）以及全部 Bash 命令都**没有被 Mimosa 拦截**，也没有收到 `scanner_enobufs` 之类的「结论不完整」提示。
- 仓库内可见的 Mimosa `hook-status` 记录只有两份：`.mimosa/hook-status/sess_1bdc21ab…`（编排者会话，最新一条 2026-12-28T13:57:17Z，`outcome: clear / coverage: complete / findingCount: 0`）与一份 2026-11-25 的旧记录；**没有一份属于执行器会话**，所以 Mimosa 对执行器这三次提交的判定对执行器不可见。全部 status JSON 里 `scanner_enobufs` 出现 0 次。
- 结论如实记为：**执行器侧「未被拦截、无可见的不完整结论」；Mimosa 对这三次提交的判定不可见——本 SUMMARY 不据此宣称项目安全。**

## Decisions Made

- P0 (b1) 在读 `pause` 之前先事件驱动地等到 `paused` 翻转（路由 Skill 规则 2 的证据注记：默认配置下该标志在 `eof-reached` 之后约 0.4 s 才置位，单次读会量错时刻）；(b2) 在读到 `no` 之后再做 2 s 有界负向观察。两条都是「量得更准」，判据（`yes` / `no`）没有动。
- P1 的 `hit` 由 `time-pos` 守着（偏离 3.0 s 超过 0.01 s 记 null）；C 的 `sub-pos` 序列把起点 100 也显式写了一次（与 `sub-font-size` 的三次写入对称，多一行证据）。
- P2 的步骤 4 / 5 用订阅先行的 5 s 有界窗口观察「变化」或「回到原样」：按源码 `find_new_tid`（`loadfile.c:498-507`，本轮读到原文），步骤 4 重加的主轨会拿回同一个 tid、`track-list` 内容不变，等「新 tid 出现」会白等到超时。
- 任务 3 门禁红 → 停下呈报（不重跑、不改判据、不提交）；编排者裁定后按裁定只加一处等待、授权重跑一次 → 全绿 → 提交。
- 其余均按计划原样执行；三次真实 bundle 门禁的结果：任务 1 首次绿、任务 2 首次绿、任务 3 首次红 + 编排者授权的一次重跑绿——执行器自己没有重跑过任何门禁。

## Deviations from Plan

**编排者指令的偏差（派发 objective 明确要求，记录在案）**——只跳过 execute-plan.md 的记账步骤，其余一步未跳：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 1 | 编排者指令 | **不更新 STATE.md / ROADMAP.md / REQUIREMENTS.md**（跳过 `roadmap update-plan-progress`、`state.advance-plan` / `update-progress` / `record-metric` / `add-decision` / `record-session`、`update_requirements`）——编排者在 wave 结束后统一写 | 无；由编排者完成 |
| 2 | 编排者指令 | **不做记账提交、SUMMARY 写完不提交**（跳过 execute-plan.md 的最终 metadata commit） | 无；本文件以未跟踪形式留在 `.planning/phases/38-subi/` |
| 3 | **编排者批准的偏差** | **步骤 1 在写 `secondary-sid` 后补事件驱动有界等待（原因：`tracks` 是事件投喂投影；依据：`player.dart:222-226`、`loadfile.c:874`、计划禁令 4）**——`packages/mpv_kit/test/sub_reload_probe_test.dart` 里 `setProperty('secondary-sid', 2)` 与读 `trackRows` 之间新增 `await until(p.tracks, _bothSubsSelected)`（助手默认 10 s 上限）；提交 `2736422` | 无；判据、证据行 schema、样本都没动。首次门禁因此红一次，重跑由裁定授权、仅此一次 |

**执行器在计划字面之外做的实现决定（判据与样本都没动）**：

| # | 类别 | 内容 | 验证 |
|---|---|---|---|
| 4 | 实现决定（P0 b1） | `await until(player.completed, (c) => c)` 之后、读 `pause` 之前加 `await until(player.paused, (p) => p)`；计划字面是「再读一次」 | verify 第 3 条 exit 0；`pauseAtEof` = `yes` |
| 5 | 实现决定（P0 b2） | 读到 `pause` = `no` 之后加 2 s 有界负向观察（`paused` 观察流订阅先行，超时 = 未翻转） | verify 第 3 条 exit 0 |
| 6 | 计划验收项措辞 | 验收项「本计划的提交不含 `packages/mpv_kit/test/fixtures/` 下的任何文件」按字面核对**不成立**：计划自己把助手放在 `test/fixtures/subtitle_probe.dart` 并在任务 1 提交（94e88f0）。按验收项括号里的本意「没有提交动过样本目录」核对成立：`git log --oneline ca4bb57..HEAD -- packages/mpv_kit/test/fixtures/subtitles/ packages/mpv_kit/test/fixtures/pgs/` 输出为空；四个样本 sha256 不变 | 样本零改动（sha256 实测） |

**Rule 1–3 自动修复**：无（门禁运行中没有）。唯一一处代码错误——助手里把含运行期参数的列表写成了 `const`——是第一次 `dart analyze` 报出的编译错误，在任何门禁运行之前就已改为 `final`，不涉及门禁。

**Total deviations:** 2 项编排者指令 + 1 项编排者批准的偏差 + 3 项执行器记录在案的决定 / 事实（没有一项改了判据或样本）。
**Impact on plan:** 三个任务、全部门禁与验收项都按计划完成；任务 3 的一处等待是编排者裁定的偏差，由裁定授权的一次重跑验证。

## Issues Encountered

- **任务 3 首次门禁红**：步骤 1 的前提读数是 `track-list` 事件投影的旧快照（见「P2 结论」末）。停下呈报 → 编排者裁定 → 只加一处有界等待 → 授权重跑一次全绿。红运行与绿运行都没有留下残留进程（PID diff 为空）。
- **工作树里有不属于本计划的已跟踪文件改动**（执行器没有碰、也不在任何提交里）：`packages/*/.claude/state/runtime-reactive.jsonl`（宿主在会话期间自动改写）以及编排者的 `.planning/` 记账文件。提交范围以显式文件清单 + 与计划 `files_modified` 的集合比对为准。
- **本机 Git Bash 的 `grep` 实为 `ugrep`**：带 `-c` 的管道在末尾会以 1 退出；统计一律改为先落文件再 `command grep -c`，结论不受影响。
- **Mimosa 判定对执行器不可见**（见上节）——按路由 Skill 规则如实记录，不宣称项目安全。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **38-03 可直接引用助手**：`subtitle_probe.dart` 已入库（94e88f0），`subStartEnd()`（位图字幕观测点）、`embeddedFixture()`、`until()`、`probeRow()` 都在；P0 钉死的两条前提（`keep-open-pause: no` 的运行期效果、`vo=null` 下 `sub-text` 拉取有效）可以在 38-03 / 38-05 写成已知有效——仅限本机 pin bundle，CI 六腿仍 UNVERIFIED。P2 顺带量到「两轨重载结果与之前相同时 `player.tracks` 仍发事件」，与 38-VALIDATION.md 里单轨情形的说法不同，38-03 任务 1 的等待方式请先在自己的样本上钉一次。
- **38-05 的输入**：P1 的 26 行证据与停点 (a) 候选标记（内嵌命中、唯一根因修复在未合并 PR #19054，只关联 #19050）；P2 的 5 行（#16580 命中，与源码推断相符，不触发停点 (a)）；B 是暂停态（#19050 播放中变体未探）。
- **Phase 39 的输入**：`reloadSubtitle` 不能靠 tid 变化判断重载完成（无参重载最大 tid 的主轨时 tid 复用）；重载次轨会提升为主轨并清空 `secondary-sid`。
- **未验证 / 遗留**：CI 六条 Dart 腿（推送归 38-06 的 U-B 裁定）；#19050 的播放中变体；内嵌轨上的 `sub-delay` 矩阵；Mimosa 对执行器提交的判定不可见。
- 无 stub、无跳过的测试、无未跑的 `<automated>` 门。

## Self-Check: PASSED

2026-12-28T14:27Z 实测：

- 4 个文件在盘：`[ -f ]` 全部 FOUND（助手、P0、P1、P2 四个测试侧文件）。
- 3 个提交都是 HEAD 的祖先：`git merge-base --is-ancestor` 对 `94e88f0349434863403234a47f17c8a370939fca`、`5825345865f9ae156cb827aa7b29442872ad391d`、`2736422ef4a38af61f7acb0cf87031ca4955860d` 全部 FOUND。
- 执行器没有触碰跟踪文件：`.planning/STATE.md`（mtime 21:05:49 +0800）、`.planning/ROADMAP.md`（21:41:31）、`.planning/REQUIREMENTS.md`（21:41:55）的修改时间都早于执行器开工时间 21:46:59 +0800；本 SUMMARY 以未跟踪形式留在 `.planning/phases/38-subi/`（未提交，按派发 objective 归编排者）。
- 三次提交的文件集合与计划 `files_modified` 四个路径逐项相同；无文件删除；不含 `.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、证据文件，也不含 `packages/*/lib/`、`native/`、`.github/`、`pubspec.yaml`、`analysis_options.yaml`、`dart_test.yaml`、`test/fixtures/*.mkv`、`test/fixtures/pgs/sub.sup`。
- 残留进程：相对开工基线新增 PID 为 0。

---
*Phase: 38-subi*
*Completed: 2026-12-28*
