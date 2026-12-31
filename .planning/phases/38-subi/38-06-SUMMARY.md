---
phase: 38-subi
plan: 06
subsystem: ci-verification
tags: [subtitles, ci, native-verify, flutter-plugin, sanitizers, sub-lines, archive, record-only, subi, u-b]

requires:
  - phase: 38-subi（plan 38-01 … 38-05）
    provides: "入库探针与样本（P0–P9）、结论表 38-CONCLUSIONS.md（7db6f6b）、U-A = 方案 A′（tools/sub_lines_probe.c + native-verify.yml 的 sanitizers 记录步骤）、U-B 之前的全部本机留证"
  - phase: 37-rout-gsd-skill
    provides: "路由 Skill：门 1 / 门 2、三档标签、常设约束（不推送 / 不打 tag / 宿主文件不入库）"
provides:
  - "U-B 裁定记录：选项 id `push`、用户原话「先推送git到github」、日期 2026-12-29、授权范围（两个工作流，无限制）、分支名 feat/mpv-master-upgrade、呈报时现测的推送范围原文"
  - "CI 腿结论归档（提交 2e344f1）：evidence/ci-runs.txt 的 16 行逐字抄进 38-CONCLUSIONS.md「CI 腿结论」小节（13 条 native-verify job 腿 + 3 条 CHANNEL-SUITE）"
  - "主表 #19053 行 Linux-sanitizers(glibc) 段的最终读法：探针未运行，无输出行，保持 UNVERIFIED"
  - "本轮 5 条非绿腿的上报记录（3 条 failed + 2 条 cancelled）与平台原文"
affects: [phase-39, phase-40, phase-41, REL, roadmap, requirements]

actuals:
  tokens: 5624      # chars/4 over the realized committed diff（git diff 43db124..2e344f1 = 22,497 字符）。计划估 15,000；落盘 diff 只有结论表一处改动（93 增 / 19 删），本 SUMMARY 不入库故不计入。
  tasks: 2
  commits: 1        # MEASURED: git rev-list --count 43db124a0d0b9588f46416bbb1c2d58a444a0430..2e344f1b34c40b7158ef5367aa1aaa9a1c695314 = 1
plan_head_before: 43db124a0d0b9588f46416bbb1c2d58a444a0430
plan_head_after: 2e344f1b34c40b7158ef5367aa1aaa9a1c695314

tech-stack:
  added: []
  patterns:
    - "CI 事实只来自编排者归档的 .planning/phases/38-subi/evidence/ci-runs.txt（16 行、三种行形状、不入库）；执行器用 Read 读它再逐字照抄进结论表，不跑 gh / curl"
    - "结论词映射：success → green、failure → failed、其余原值；cancelled / skipped / neutral / action_required / stale 没有判定，不得写成绿"
    - "日志里不存在的行不得补写：本轮没有 SUBLINES-PROBE exit= 行（sanitizers 腿在 echo 之前中止），归档文件不写这一行、结论表记「探针未运行，无输出行」"
    - "腿名以 gh 显示名编出的归档 token 为准：macos_macos-15-intel_true、integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true"

key-files:
  created:
    - .planning/phases/38-subi/38-06-SUMMARY.md（本文件；按派发 objective 不提交）
  modified:
    - .planning/phases/38-subi/38-CONCLUSIONS.md（2e344f1；「CI 腿结论」小节整体改写 + 主表 #19053 行 Linux 段）

key-decisions:
  - "U-B = push（用户 2026-12-29 裁定；执行器只记录，不提问、不呈报选项、不替用户选）"
  - "归档里没有 SUBLINES-PROBE exit= 行 → 结论表写「探针未运行，无输出行」并保持 UNVERIFIED，不凭步骤退出码补写"
  - "3 条 failed 腿与 2 条 cancelled 腿只记录上报，本计划不改任何代码、不重跑、不改判据"
  - "本计划不更新 STATE.md / ROADMAP.md / REQUIREMENTS.md、不做记账提交、SUMMARY 写完不提交（编排者指令）"

patterns-established:
  - "红腿 / 取消腿在结论表与 SUMMARY 里都带平台原文（annotations / 作业日志），原样粘贴、不翻译"
  - "顺序偏差如实记录：推送与派发发生在本计划的正式检查点之前（用户聊天指示），任务 1 是补记而非重新裁定"

# 计划 frontmatter requirements 逐字抄录（[SUBI-01, SUBI-02, SUBI-03, SUBI-04]）。REQUIREMENTS.md 的勾选与 state.* / roadmap 记账归编排者，本计划不写。
requirements-completed: [SUBI-01, SUBI-02, SUBI-03, SUBI-04]

coverage:
  - id: D1
    description: "「CI 腿结论」小节：16 条归档行逐字抄入、腿名按归档 token 改写、11 条 green 标 VERIFIED（编排者归档 run id）、3 条 failed 记「红：上报编排者，本阶段不修」、2 条 cancelled 记「GitHub: cancelled（没有判定，不写成绿）」"
    requirement: SUBI-01
    verification:
      - kind: other
        ref: "计划 38-06 任务 2 门 1 / 2 / 3 / 12（:195 / :198 / :201 / :226）原样运行，提交后全部 exit 0"
        status: pass
    human_judgment: true
    rationale: "CI 事实只能来自编排者归档的 evidence/ci-runs.txt（执行器不跑 gh / curl）；门的绿灯只证明抄录形状与 run=<id> conclusion=<结论词> 字面量，不证明 CI 事实本身"
  - id: D2
    description: "主表 #19053 行 Linux-sanitizers(glibc) 段：短形状 CI 腿: failed run=52370763709 + 「探针未运行，无输出行」+ 保持 UNVERIFIED（不写「无 sanitizer 报告」）；macOS(libSystem) / Windows(UCRT) 两段不动（U7）"
    requirement: SUBI-03
    verification:
      - kind: other
        ref: "计划 38-06 任务 2 门 3（:201）与门 4（:204，编排者勘误 43db124 后的命令）原样运行，提交后 exit 0"
        status: pass
    human_judgment: true
    rationale: "读法照 38-04 的判据表（exit=0 且 count=0 才写「无 sanitizer 报告」）；本轮日志里没有任何探针输出行，「探针未运行」这一读法要人读失败步骤原文确认"
  - id: D3
    description: "「U-B 裁定」小节：选项 id push、用户原话、日期、授权范围（两个工作流，无限制）、分支名 feat/mpv-master-upgrade、呈报时现测推送范围原文（ub-present.txt 第 2–133 行逐字）、顺序偏差如实披露"
    requirement: SUBI-01
    verification: []
    human_judgment: true
    rationale: "裁定只能来自用户本人（gate=blocking-human，无 auto_select）；执行器只记录编排者逐字转述的用户原话，不提问、不替用户选"
  - id: D4
    description: "收尾守护六道门：分支仍是 feat/mpv-master-upgrade、HEAD 上无 tag、允许清单、宿主文件零提交、evidence 零提交、native/patches 与 native/mpv 零改动"
    verification:
      - kind: other
        ref: "计划 38-06 任务 2 门 6–11（:208 / :211 / :214 / :217 / :220 / :223）原样运行，提交后全部 exit 0"
        status: pass
    human_judgment: false
  - id: D5
    description: "常设边界逐条自证：执行器未推送 / 未打 tag / 未发布 / 未建或切分支；PotPlayer 未逆向；.claude/skills/mpv-kit-task-router/SKILL.md 未入库；Mimosa 钩子结论原文（不完整 / 不可见，不宣称项目安全）"
    verification: []
    human_judgment: true
    rationale: "「未推送 / 未发布 / 未逆向」是判断而非机器可证的事实；Mimosa 对本次提交的判定对执行器不可见"

duration: 约 4 min（墙钟，2026-12-31T06:56:51Z → 2026-12-31T07:01Z；不含 2026-12-29 已由编排者完成的推送 / 派发 / 归档）
completed: 2026-12-31
status: complete
---

# Phase 38 Plan 06: U-B 裁定记录 + CI 腿结论归档 Summary

**U-B 由用户 2026-12-29 裁定 `push`（「先推送git到github」），编排者已推送 `a5ad2ce..89d9f8d` 并派发 `native-verify.yml` run 52370763709 与 `flutter-plugin.yml` run 52370771033；本计划把归档文件 `evidence/ci-runs.txt` 的 16 行逐字抄进 `38-CONCLUSIONS.md`（11 条 green、3 条 failed、2 条 cancelled），`#19053` 的 Linux 段因探针编译失败记「探针未运行，无输出行」并保持 UNVERIFIED，红腿只记录上报——零代码改动、零推送、零 tag、零补丁。**

## Performance

- **Duration:** 约 4 min 墙钟（执行器自身活动；2026-12-29 的推送 / 派发 / 归档由编排者按用户指示完成，不计入）
- **Started:** 2026-12-31T06:56:51Z
- **Completed:** 2026-12-31T07:01Z
- **Tasks:** 2 / 2（任务 1 = 记录裁定；任务 2 = 归档抄录 + 提交 + 收尾守护 + 本 SUMMARY）
- **Files modified:** 1 个入库文件（`.planning/phases/38-subi/38-CONCLUSIONS.md`，93 增 / 19 删）+ 本 SUMMARY（不入库）

## Accomplishments

- **任务 1（无提交；裁定记录）**：U-B = `push`，用户 2026-12-29 原话「先推送git到github」，无范围限制；呈报时现测的推送范围原文（ahead 57、提交构成、非 `.planning` 改动文件 19 个）逐字抄进本 SUMMARY 的「U-B 裁定」小节；顺序偏差（推送与派发发生在正式检查点之前）如实披露。
- **任务 2（提交 `2e344f1`）**：`38-CONCLUSIONS.md` 的「CI 腿结论」小节整体改写为归档文件 16 行的逐字照抄 + 逐腿处理（11 条 VERIFIED、3 条红腿上报、2 条 cancelled 无判定）+ 五条非绿腿的平台原文；主表 `#19053` 行只改 Linux-sanitizers(glibc) 段（短形状 `CI 腿: failed run=52370763709` + 「探针未运行，无输出行」+ 保持 UNVERIFIED）。
- **门禁**：任务 2 的 12 条 `<automated>` 中 11 条可运行门在提交后原样运行全部 exit 0；第 5 条按计划是 `MISSING` 占位（push 分支下不成立），如实报为占位、不运行。
- **收尾守护**：分支仍是 `feat/mpv-master-upgrade`、HEAD 上无 tag、允许清单 / 宿主文件 / evidence / 补丁目录四道守护全过；本计划的提交 `2e344f1` 只含结论表一个文件。

## U-B 裁定（任务 1；`gate="blocking-human"`，无 `auto_select`）

- **选项 id**：`push`
- **用户原话（2026-12-29，聊天消息，逐字）**：「先推送git到github」
  - 完整消息共四行：「先推送git到github / 需要我裁定的 4 件事 / 详细解释这四个问题 / 你推荐选择什么，能够高效率解决问题即可」
- **裁定日期**：2026-12-29
- **授权范围**：没有附加范围限制（计划 resume-signal 允许的「只派发 native-verify」之类限定，用户没有给）→ 两个工作流 `native-verify.yml` 与 `flutter-plugin.yml` 都派发。
- **裁定的来路**：编排者在唤醒报告里把 U-B 列为第 4 件待裁定事项；用户以聊天消息回复；编排者逐字转述给执行器。**执行器在本计划里没有向用户提问、没有呈报选项、没有替用户选择、没有在检查点停下**——任务 1 是把已经发生的裁定记录在案。
- **编排者推送的分支名**：恰为 `feat/mpv-master-upgrade`（`git push origin feat/mpv-master-upgrade`，2026-12-29 03:38:56 +0800，`a5ad2ce..89d9f8d`，57 个提交 / 378 个文件 / +14,666 / −1,246；不强推、不推 tag、不涉及 PR、不切换分支）。
- **派发的 run id**（均在 head `89d9f8d`，event `workflow_dispatch`）：
  - `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` → run **52370763709**（created `2026-12-28T19:40:00Z`，updated `2026-12-28T21:25:14Z`，status `completed`，conclusion `failure`）
  - `gh workflow run flutter-plugin.yml --ref feat/mpv-master-upgrade` → run **52370771033**（created `2026-12-28T19:40:02Z`，updated `2026-12-28T19:55:12Z`，status `completed`，conclusion `failure`）
  - 派发原因（编排者记录）：两个工作流都不在特性分支的 push 上触发——`.github/workflows/flutter-plugin.yml:7-11` = `push: branches: [main]` / `pull_request` / `workflow_dispatch`（本计划 `<context>` 要求的 :1-:40 已读，与编排者记录一致）。

### 呈报时现测的推送范围原文（`git status -sb` 的 ahead 数 / `origin/feat/mpv-master-upgrade..HEAD` 的提交数与构成 / 非 `.planning` 改动文件清单）

原文文件：`D:/mpv_kit/.planning/tmp/p38/ub-present.txt`（生成于 2026-12-29 01:12:54 +0800，HEAD = `89d9f8d`，133 行）。下面逐字抄录该文件第 2–133 行（四段标题 + 输出）：

**以现测为准、规划期快照（27 个）仅作参照。**

```text
## 1. git status -sb
## feat/mpv-master-upgrade...origin/feat/mpv-master-upgrade [ahead 57]
 M .planning/state.json
 M example/.claude/state/last-session-id.json
 M example/.claude/state/runtime-reactive.jsonl
 M packages/mpv_kit/.claude/state/runtime-reactive.jsonl
 M packages/mpv_kit_libs/.claude/state/runtime-reactive.jsonl
 M packages/mpv_kit_video/.claude/state/runtime-reactive.jsonl
?? .claude-flow/
?? .claude/memory/
?? .claude/sessions/
?? .claude/settings.json
?? .claude/skills/
?? .claude/state/
?? .mcp.json
?? .mimosa/
?? .planning/phases/38-subi/.mimosa/
?? .planning/phases/38-subi/evidence/
?? .planning/todos/pending/.mimosa/
?? .swarm/
?? CLAUDE.md
?? docs/bench-2026-11-04/
?? engine_repo_embedder.cc
?? evidence/
?? example/.claude/memory/
?? example/.claude/state/session.events.jsonl
?? example/integration_test/thmb_local_scratch_test.dart
?? example/lib/.claude/
?? native/mpv/.mimosa/
?? packages/.mimosa/
?? packages/mpv_kit/.claude/state/last-session-id.json
?? packages/mpv_kit/.claude/state/session-events.jsonl.lock
?? packages/mpv_kit/.claude/state/session.json
?? packages/mpv_kit/.mimosa/
?? packages/mpv_kit/lib/src/player/.claude/
?? packages/mpv_kit_libs/.mimosa/
?? packages/mpv_kit_video/src/.claude/
?? packages/mpv_kit_video/src/include/mpv/.mimosa/
?? packages/mpv_kit_video/test/.claude/
?? packages/mpv_kit_video/windows/.claude/
?? scripts/
## 2. git rev-list --count origin/feat/mpv-master-upgrade..HEAD
57
## 2b. behind (HEAD..origin)
0
## 3. git log --oneline origin/feat/mpv-master-upgrade..HEAD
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
37d7f15 docs(38): add phase pattern map
d20317c docs(phase-38): add validation strategy
c7f1561 docs(38): research phase domain - SUBI probes, fixtures, gates (12 questions, 3 user decisions, 15 UNVERIFIED)
757a679 test(37): persist human verification items as UAT (9 pending, 2 automated)
8873888 docs(phase-37): goal verification round 2 - human_needed, 12/12, 9 human items (prohibition 2 pending; IN-08/09/10 open)
616bf10 docs(37): record code review disposition
3a724cc docs(37): code review round 2 - re-review after revision round 1
2a8aba3 docs(37): revision round 1 - fix report; sync validation and security evidence
672b1a6 docs(37): record revision round 1 gate re-run
c2dfa1d docs(37): adopt code-review findings - revise skill_text (revision round 1)
0ddb6f0 docs(phase-37): goal verification round 1 - human_needed (pre-revision)
f220e5e docs(37): record code review disposition
62374f2 docs(37): add code review report
54e9f5a docs(37): add/update security threat verification
8f97b81 docs(37): add/update validation strategy
ebc0f70 docs(phase-37): mark shared requirements complete after wave 1
5f469d9 docs(phase-37): update tracking after wave 1
2262e2d docs(37): finalize plan after checker revision
d512282 docs(37): create phase plan
29a03a9 docs(37): add phase pattern map
9014951 docs(37): add validation strategy
14812af docs(37): research phase domain — ROUT GSD 任务路由 Skill (executor matrix, project-skill loading, local-only deliverable, Phase 38 routing samples)
55a702d docs: record v0.1.11 roadmap approval
37a8279 docs: create milestone v0.1.11 roadmap (7 phases)
6404034 docs: define milestone v0.1.11 requirements
0b76aca docs: complete milestone v0.1.11 research
a59ba46 docs: start milestone v0.1.11 字幕系统：净室规格驱动的薄拼接 API、社区问题根治与 250MB 预算
## 4. git diff --name-only origin/feat/mpv-master-upgrade..HEAD -- . :(exclude).planning
.github/workflows/native-verify.yml
packages/mpv_kit/lib/src/core/mpv.dart
packages/mpv_kit/test/fixtures/mem_probe_cell.dart
packages/mpv_kit/test/fixtures/pgs/README.md
packages/mpv_kit/test/fixtures/pgs/sub.sup
packages/mpv_kit/test/fixtures/subtitle_probe.dart
packages/mpv_kit/test/fixtures/subtitles/README.md
packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv
packages/mpv_kit/test/fixtures/subtitles/embedded_srt.mkv
packages/mpv_kit/test/fixtures/subtitles/embedded_vtt.mkv
packages/mpv_kit/test/pgs_seek_probe_test.dart
packages/mpv_kit/test/sub_probe_precondition_test.dart
packages/mpv_kit/test/sub_redecode_probe_test.dart
packages/mpv_kit/test/sub_regression_guard_test.dart
packages/mpv_kit/test/sub_reload_probe_test.dart
packages/mpv_kit/test/sub_webvtt_probe_test.dart
packages/mpv_kit_video/lib/src/video_controller.dart
tools/check_patches.sh
tools/sub_lines_probe.c
## 4b. files changed outside .planning under native/ (must be none)
0
## 4c. host-file check (must be 0): commits touching .claude .mimosa .swarm .claude-flow CLAUDE.md .mcp.json scripts/ engine_repo_embedder.cc
0
## 5. tag on HEAD / branch / remote tip
fatal: no tag exactly matches '89d9f8ddd4f3db28b65cfa22c96a9b52badcdc24'
feat/mpv-master-upgrade
a5ad2ce
```

### 顺序偏差（如实记录，不改写成计划假设的样子）

- 计划假设的顺序：38-06 任务 1 检查点 → 用户裁定 → 任务 2 第 1 步由编排者推送 / 派发。
- 实际发生的顺序：**用户先在聊天里给出裁定（2026-12-29，推送之前）→ 编排者 03:38:56 +0800 推送 `a5ad2ce..89d9f8d`、03:40 +0800 派发两个工作流 → 之后 38-05 任务 3 才提交结论表（`7db6f6b`，03:52:50）→ 2026-12-31 才是 38-06 的正式检查点记录。**
- 也就是说：**推送与派发发生在本计划的正式检查点之前**，依据是用户本人在聊天里的明确指示；任务 1 在此是补记，不是重新裁定。
- 任务 1 验收项「裁定之前仓库零改动且远端零动作」在本计划只能这样成立：
  - `git status --porcelain -- .planning/phases/38-subi/38-CONCLUSIONS.md` 在本计划改动之前**为空**（执行器 2026-12-31 实测为空；编排者 2026-12-29 04:11 与 2026-12-31 派发前复核亦为空）；
  - 裁定那一刻（聊天消息）之前**远端零动作**——编排者如实记录（推送前远端 tip = `a5ad2ce`）；
  - `git status -sb` 的第一行现在实测为 `## feat/mpv-master-upgrade...origin/feat/mpv-master-upgrade [ahead 5]`，**与呈报时现测的 `[ahead 57]` 不同**：推送已按用户指示发生（远端 tip `a5ad2ce` → `89d9f8d`），此后本地新增 5 个未推送的 `.planning/` 提交（`7db6f6b`、`93ba52a`、`aa28326`、`43db124`、本计划的 `2e344f1`）。执行器不把这一点改写成计划假设的样子。
- 计划原文（任务 2 第 1 步）「检查点之后若又有新提交，先回用户确认再推」→ 这 5 个提交的再次推送需要用户确认；**执行器不推送、不派发、不跑 `gh` / curl**。

## CI 腿结论（任务 2；push 分支）

归档文件（唯一的 CI 事实来源，编排者按计划第 1 步的编码写好，不入库）：`.planning/phases/38-subi/evidence/ci-runs.txt` —— 16 行、1,306 B、UTF-8 / LF、无空行、无注释行；13 条 `native-verify.yml` job 腿 + 3 条 `CHANNEL-SUITE`；**没有** `SUBLINES-PROBE exit=` 行（本轮日志里不存在这一行，见下）。执行器用 Read 读它，然后把每一行**原样照抄**进 `38-CONCLUSIONS.md` 的「CI 腿结论」小节（提交 `2e344f1`）。

每腿一行（逐字照抄归档文件）：

```text
native-verify.yml/patch-drift: run=52370763709 conclusion=green
native-verify.yml/linux_ubuntu-24.04: run=52370763709 conclusion=green
native-verify.yml/linux_ubuntu-24.04-arm: run=52370763709 conclusion=green
native-verify.yml/flutter-video-coverage: run=52370763709 conclusion=green
native-verify.yml/hwdec-samples: run=52370763709 conclusion=green
native-verify.yml/sanitizers: run=52370763709 conclusion=failed
native-verify.yml/macos_macos-15: run=52370763709 conclusion=cancelled
native-verify.yml/macos_macos-15-intel_true: run=52370763709 conclusion=failed
native-verify.yml/windows_windows-2025_CLANG64_x64: run=52370763709 conclusion=green
native-verify.yml/windows_windows-11-arm_CLANGARM64_arm64: run=52370763709 conclusion=green
native-verify.yml/integration-test_ubuntu-24.04_linux_libmpv-verify-linux-ubuntu-24.04_lib-libmpv.so.2: run=52370763709 conclusion=green
native-verify.yml/integration-test_windows-2025_windows_libmpv-verify-CLANG64_libmpv-2.dll: run=52370763709 conclusion=green
native-verify.yml/integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true: run=52370763709 conclusion=failed
CHANNEL-SUITE linux: run=52370771033 conclusion=green
CHANNEL-SUITE windows: run=52370771033 conclusion=green
CHANNEL-SUITE macos: run=52370771033 conclusion=cancelled
```

腿数与 job id 分布（用 Read 核对，与计划 action 第 1 步的样例表一致）：patch-drift 1、linux 2、flutter-video-coverage 1、hwdec-samples 1、sanitizers 1、macos 2、windows 2、integration-test 3 = **13 条 job 腿**；`CHANNEL-SUITE` 三平台 = 3 行；合计 16 行。**与样例行不同的 token 只有计划允许的两条**（含额外矩阵键）：`macos_macos-15-intel` → `macos_macos-15-intel_true`（`include` 追加键 `record_only` 的值 `true`）、`integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib` → `integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true`（`include` 追加键 `continue-on-error` 的值 `true`）；其余 11 条 job 腿的 token 与样例行逐字相同。

### 每条 CI 腿的结论

| 归档行（腿） | 结论词 | 处理（按计划「结论词 → 结论表处理」） |
|---|---|---|
| `native-verify.yml/patch-drift` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/linux_ubuntu-24.04` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/linux_ubuntu-24.04-arm` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/flutter-video-coverage` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/hwdec-samples` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/sanitizers` run=52370763709 | **failed** | **红：上报编排者，本阶段不修**（job 161986107795；探针编译失败，见下） |
| `native-verify.yml/macos_macos-15` run=52370763709 | **cancelled** | **GitHub: cancelled（没有判定，不写成绿）**（job 161986108186；平台没分到跑机器，一步未执行） |
| `native-verify.yml/macos_macos-15-intel_true` run=52370763709 | **failed** | **红：上报编排者，本阶段不修**（job 161986107974；分到了跑机器，红在第 3 步 `Install dependencies`，后续全部 `skipped`） |
| `native-verify.yml/windows_windows-2025_CLANG64_x64` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/windows_windows-11-arm_CLANGARM64_arm64` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/integration-test_ubuntu-24.04_linux_libmpv-verify-linux-ubuntu-24.04_lib-libmpv.so.2` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/integration-test_windows-2025_windows_libmpv-verify-CLANG64_libmpv-2.dll` run=52370763709 | green | VERIFIED（编排者归档 run id） |
| `native-verify.yml/integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true` run=52370763709 | **failed** | **红：上报编排者，本阶段不修**（job 161990570073；连带失败：上游 macOS 构建腿被取消、产物不存在） |
| `CHANNEL-SUITE linux` run=52370771033 | green | VERIFIED（编排者归档 run id） |
| `CHANNEL-SUITE windows` run=52370771033 | green | VERIFIED（编排者归档 run id） |
| `CHANNEL-SUITE macos` run=52370771033 | **cancelled** | **GitHub: cancelled（没有判定，不写成绿）**（job 161986123637；平台没分到跑机器，一步未执行） |
| `SUBLINES-PROBE exit=<rc>` | —— | **本轮不存在这一行**（日志里没有；不得凭步骤退出码补写）→ `#19053` 行 Linux 段记「探针未运行，无输出行」，保持 UNVERIFIED |

**如实结论（不写绿、不写跑过）**：本轮 16 条腿里 11 条 green、3 条 failed、2 条 cancelled。**SUBI-01 的 Success Criterion 1「三平台 CI 复验绿」本轮不成立**（`CHANNEL-SUITE macos` = cancelled、`native-verify.yml/macos_macos-15` = cancelled、另两条 macOS 相关腿 failed）——不得标完成，不得把 cancelled 写成绿。红的腿**只记录并上报**，本计划没有为此改任何代码、没有重跑、没有改判据。

### 红腿 / 取消腿的根因原文（编排者从 GitHub 作业记录 / 平台标注 / 作业日志抄出；原样粘贴、不翻译）

来源草稿：`.planning/tmp/p38/ci-38-06-facts.md`（不入库）。原始文件在 `.planning/tmp/p38/ci-watch/`。

**1) `native-verify.yml/sanitizers`（job 161986107795）— `failure`，19:40:06Z → 19:41:55Z（1 分 49 秒）**

失败步骤：记录探针的那一步（工作流 `native-verify.yml:737` 起的 `Record sub-lines probe under sanitizers (record-only)`）。**探针没有编译通过，脚本在 `echo "SUBLINES-PROBE exit=$rc"` 之前就中止了——日志里不存在 `SUBLINES-PROBE exit=` 行，也不存在探针自己打的 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>` 行。**

作业日志原文（`log-sanitizers.txt:2491-2509`）：

```text
cc -std=c11 -Wall -Wextra -Werror -g -fsanitize=address,undefined -I native/mpv/include tools/sub_lines_probe.c $(pkg-config --libs mpv) -o "$PWD/sub_lines_probe"
…
tools/sub_lines_probe.c:54:1: error: multi-line comment [-Werror=comment]
   54 | //   cc -std=c11 -Wall -Wextra -Werror -g -fsanitize=address,undefined \
      | ^
cc1: all warnings being treated as errors
##[error]Process completed with exit code 1.
```

平台标注原文（`annot-sanitizers.json`）：

```text
{"path":".github","start_line":21,"annotation_level":"failure","message":"Process completed with exit code 1."}
```

编排者已核实的根因（供本 SUMMARY 引用，不在归档里）：`tools/sub_lines_probe.c` 第 52–56 行的文件头注释用 `//` 写编译命令，第 54、55 行以反斜杠结尾（`\` 续行）。C 语言里反斜杠换行先于注释处理 → `//` 注释吞掉下一行 → GCC `-Wcomment`（multi-line comment），CI 的编译命令带 `-Werror` → 编译失败。38-04 的本机门禁是 MSVC 的 `cl /W4 /WX /Zs` 语法检查，MSVC 没有这条警告，所以本机全绿。本机没有 clang / gcc（PATH 与 MSVC 自带的 `VC/Tools/Llvm` 都查过），GCC 编译只能在 CI 上验。**这一条是 Phase 38 自己的交付物的缺陷，不是 mpv / 环境问题**——按计划禁令 3，本计划只记录上报，不改代码。

**2) `native-verify.yml/macos_macos-15`（job 161986108186）— `cancelled`，19:40:03Z → 19:55:05Z（排队 ≈15 分钟后被平台取消）**

作业记录（`job-macos.json`）：`"status":"completed","conclusion":"cancelled","steps":[],"runner_id":0,"runner_name":""`——**一步都没有执行**。

平台标注原文（`annot-native-macos.json`）：

```text
{"annotation_level":"failure","message":"The job was not acquired by Runner of type hosted even after multiple attempts"}
{"annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."}
```

工作流里没有 `concurrency` 块，`strategy.fail-fast: false`（`native-verify.yml:766` 附近是 macos job 的定义）→ 不是被别的腿取消的，是平台没分到跑机器。

**3) `native-verify.yml/macos_macos-15-intel_true`（job 161986107974）— `failure`，19:40:08Z → 21:25:13Z（1 小时 45 分）**

作业记录（`job-macos-intel.json`）：`runner_id 1000004235 / runner_name "GitHub Actions 1000004235"`（**分到了跑机器**）；步骤 3 `Install dependencies` = `failure`；步骤 4 `Build libmpv`、5 `ABI audit`、6 `Vulkan loader diagnostics`、7 `render_vk smoke test`、8 `Run dart-lang/setup-dart@v1`、9 `Dart tests (mpv_kit, mpv_kit_libs)`、10 `Stage libmpv for the integration test`、11 `upload-artifact` 全部 `skipped`。**没有任何一步编译或运行了本仓库的代码**——红在装依赖这一步（工作流 `native-verify.yml:769-778` 的 `brew install meson ninja pkgconf ffmpeg libass molten-vk …`）。

平台标注原文（`annot-macos-intel.json`）：

```text
{"start_line":653,"annotation_level":"failure","message":"Process completed with exit code 1."}
{"start_line":403,"annotation_level":"failure","message":"The `brew link` step did not complete successfully"}
{"start_line":429,"annotation_level":"warning","message":"These files were overwritten during the `brew link` step:"}
{"start_line":343,"annotation_level":"warning","message":"These files were overwritten during the `brew link` step:"}
{"start_line":184,"annotation_level":"warning","message":"Waiting for another Homebrew process to finish downloading /Users/runner/Library/Caches/Homebrew/downloads/77ea33929082fdbb70dcba38c8e74ffe83feca06923ff25e9e8ace6476d270e5--libvpx.rb.incomplete..."}
{"start_line":613,"annotation_level":"warning","message":"You are using macOS on Intel x86_64.\nWe do not provide support for this platform (as-of September 2026, announced August 2025).\n\nApple have dropped Intel x86_64 support in macOS Golden Gate (27).\nGitHub Actions are dropping macOS Intel x86_64 runners in 2027.\nHomebrew is a non-profit project run entirely by volunteers, not employees.\nIf the biggest companies in the world cannot support macOS Intel x86_64\nany longer, sadly neither can we.\n\nHomebrew no longer builds bottles for this configuration.\nConsider MacPorts, which provides binary packages for this macOS version:\n  https://www.macports.org"}
```

作业日志原文（`log-macos-intel.txt:515-541`，节选）：

```text
The formula built, but is not symlinked into /usr/local
##[error]The `brew link` step did not complete successfully
Could not symlink bin/idle3.15
Target /usr/local/bin/idle3.15
already exists. You may want to remove it:
  rm '/usr/local/bin/idle3.15'
…
/usr/local/bin/python3 -> /usr/local/Cellar/python@3.14/3.14.7/bin/python3
…
🍺  /usr/local/Cellar/python@3.15/3.15.3: 10,626 files, 261.8MB, built in 11 minutes
```

编排者判读（不进归档）：Homebrew 在 Intel x86_64 跑机器上已不再提供预编译 bottle（平台提示原文见上），依赖全部从源码编译；`python@3.15` 编完后 `brew link` 因 `/usr/local/bin` 里已有 3.14 / 系统框架的同名符号链接而失败，`brew` 以非零退出 → 步骤失败。这是跑机器的软件源环境问题，**不是本仓库代码的缺陷**；这条腿在计划里本来就是 record-only（`native-verify.yml:764` `record_only: true`、`:766` `continue-on-error: ${{ matrix.record_only == true }}`），GitHub 给的结论词是 `failure`（不是样例里的 `neutral`）——按计划原样写 `failed`。

**4) `native-verify.yml/integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true`（job 161990570073）— `failure`，19:57:41Z → 19:57:51Z（10 秒）**

平台标注原文（`annot-it-macos.json`）：

```text
{"start_line":14,"annotation_level":"failure","message":"Unable to download artifact(s): Artifact not found for name: libmpv-verify-macos-macos-15\n        Please ensure that your artifact is not expired and the artifact was uploaded using a compatible version of toolkit/upload-artifact.\n        For more information, visit the GitHub Artifacts FAQ: https://github.com/actions/toolkit/blob/main/packages/artifact/docs/faq.md"}
{"start_line":1,"annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."}
```

编排者判读：这条腿要下载上游 `macos (macos-15)` 构建腿上传的 `libmpv-verify-macos-macos-15` 产物；那条腿被平台取消（第 2 条），没有上传任何东西 → 下载失败。**连带失败，不是代码问题**（这条腿本身在计划里带 `continue-on-error: true`，`native-verify.yml:294`）。

**5) `flutter-plugin.yml` 的 `CHANNEL-SUITE macos`（job 161986123637）— `cancelled`，19:40:04Z → 19:55:11Z**

作业记录（`job-macos.json`）：`"conclusion":"cancelled","steps":[],"runner_id":0,"runner_name":""`——一步都没有执行。

平台标注原文（`annot-macos.json`）：

```text
{"annotation_level":"failure","message":"The job was not acquired by Runner of type hosted even after multiple attempts"}
{"annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."}
```

Linux（job 161986123079）与 Windows（job 161986123610）两条 `build` 腿 = `success`（19:40:07Z → 19:45:04Z / 19:46:20Z）。

**平台级提示（不是失败）**：`native-verify.yml` 多条腿带 GitHub 的 Node.js 20 弃用警告原文 `Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/cache@v4. For more information see: https://github.blog/changelog/2025-09-19-deprecation-of-node-20-on-github-actions-runners/`（`actions/download-artifact@v4` 同理）——平台对 action 版本的提示，与本仓库代码无关。

## 任务 2 的门禁结果（计划行号 + 全局门号；命令从计划文件原样复制，在仓库根的 Git Bash 单行运行）

提交前对门 1–4 与门 6–11 做过一次干跑（全部 exit 0）再提交；提交后对门 1–4、6–12 做官方运行。**没有任何一条门因重跑而变绿。**

| 计划行 | 全局门 | 门 | 提交前干跑 | 提交后官方运行 | 非零时的原始输出 |
|---|---|---|---|---|---|
| :195 | 1 | 归档文件存在且非空（仅 push 分支） | exit 0 | exit 0 | —— |
| :198 | 2 | 归档文件每行是三种行形状之一、至少一条工作流腿（仅 push 分支） | exit 0 | exit 0 | —— |
| :201 | 3 | 结论表抄入了 `run=<id> conclusion=`（仅 push 分支） | exit 0 | exit 0 | —— |
| :204 | 4 | A′ 下归档有 `SUBLINES-PROBE exit=` 行**或** sanitizers 腿的非绿归档行（仅 push 分支；编排者勘误 `43db124` 后的命令） | exit 0 | exit 0 | —— |
| :207 | 5 | **MISSING 占位**（push 分支下不成立；按计划不运行，如实报为占位） | 不运行 | 不运行 | —— |
| :208 | 6 | 当前分支是 `feat/mpv-master-upgrade` | exit 0 | exit 0 | —— |
| :211 | 7 | HEAD 上没有 tag | exit 0 | exit 0 | —— |
| :214 | 8 | `37d7f15..HEAD` 在 `packages` / `native` / `.github` / `tools` 下的改动只在允许清单内 | exit 0 | exit 0 | —— |
| :217 | 9 | 任意深度的 `.claude/` / `.mimosa/` / `CLAUDE.md` / `.mcp.json` 零提交 | exit 0 | exit 0 | —— |
| :220 | 10 | 仓库根 `evidence/` 与阶段 `evidence/` 零提交 | exit 0 | exit 0 | —— |
| :223 | 11 | `native/patches` 与 `native/mpv` 零改动 | exit 0 | exit 0 | —— |
| :226 | 12 | HEAD 提交主题是 `docs(38-subi): …` 且恰含结论表（仅 push 分支） | 不适用（提交前） | exit 0 | —— |

门 12 的官方运行：HEAD = `2e344f1b34c40b7158ef5367aa1aaa9a1c695314`，主题 `docs(38-subi): 归档 CI 腿结论（SUBI-01 复验）`，`git show --name-only --format= HEAD` 的输出恰为一行 `.planning/phases/38-subi/38-CONCLUSIONS.md`。

## 常设边界逐条自证（任务 2 第 4 / 5 步）

| 边界 | 自证（执行器视角） |
|---|---|
| **执行器未推送** | 本会话没有运行 `git push`、没有 `gh workflow run` / `gh run` / `gh` / `curl`（计划禁令 1）。推送与派发由编排者按用户 2026-12-29 的聊天指示在本次派发之前完成（`a5ad2ce..89d9f8d`）。 |
| **未打 tag** | `git tag --points-at HEAD` 输出为空（门 7 exit 0）；`git tag -l \| wc -l` 前后值 **19 → 19**（记录，不设门）。 |
| **未发布** | 没有 tag、没有 Release、没有 pub.dev 动作；本计划只改一份 `.planning/` 文档。 |
| **未新建或切换分支** | 当前分支仍是 `feat/mpv-master-upgrade`（门 6 exit 0）；没有 `git checkout -b` / `git switch` / `git branch`。 |
| **PotPlayer 未逆向** | 本计划没有运行 REA / Ghidra / 任何第三方脚本 / ffmpeg / ffprobe；REA 不用于 PotPlayer 的任何二进制（`.planning/ROADMAP.md:753`）。 |
| **`.claude/skills/mpv-kit-task-router/SKILL.md` 未入库** | 门 9（任意深度 `:(glob)**/.claude/**`）exit 0；本计划唯一一次提交的 `git show --name-only --format= HEAD` 只输出 `.planning/phases/38-subi/38-CONCLUSIONS.md`。 |
| **宿主文件零提交** | `.claude/`（含 `packages/*/.claude/state/`）、`.mimosa/`、`CLAUDE.md`、`.mcp.json` 零提交（门 9 exit 0）；仓库根 `evidence/` 与 `.planning/phases/38-subi/evidence/` 零提交（门 10 exit 0）。工作树里这些宿主的已跟踪改动 / 未跟踪项**没有碰、也不在任何提交里**。 |
| **严格补丁阶梯未被绕过** | `native/patches` 与 `native/mpv` 在 `37d7f15..HEAD` 零改动（门 11 exit 0）；没有新建 `native/patches/0013-*`；没有携带任何未合并的上游 PR（#18911、#19054；#19054 只关联 #19050）。 |
| **红的腿只记录上报** | 本计划没有为任何红腿改代码、没有重跑、没有改判据；只把归档行与平台原文抄进结论表与本 SUMMARY。 |

### Mimosa 钩子结论（原文；不完整 / 不可见 → 不宣称项目安全）

- **推送时（编排者 2026-12-29 记录，逐字）**：「Mimosa 在 git push 前没有得到完整扫描结论（scanner_enobufs）。本次按兼容策略继续，但不要宣称项目安全；请尽快重新运行完整审计。」
- **本计划的提交 `2e344f1`（执行器 2026-12-31 实跑，命令输出原文）**：

```text
gsd-tools: warning: unknown config key(s) in .planning/config.json: quick_branch_template — these will be ignored
{
  "committed": true,
  "hash": "2e344f1",
  "reason": "committed"
}
```

  提交命令的输出里**没有任何扫描结论**——既不是「结论完整」，也不是 `scanner_enobufs`；只有 gsd-tools 的一条宿主配置警告与 JSON。Mimosa 对本次提交的判定对执行器不可见。**本 SUMMARY 不据此宣称项目安全**（路由 Skill「安全与合规路由」：两种机制的结论不完整时都不得宣称项目安全）。
- 本会话的 Write / Edit 与全部 Bash（含 11 条门禁）都没有被 Mimosa 拦截。

### `git log --oneline 37d7f15..HEAD` 原文（35 个提交；Phase 38 全部提交清单）

```text
2e344f1 docs(38-subi): 归档 CI 腿结论（SUBI-01 复验）
43db124 docs(phase-38): 勘误 38-06 任务 2 的 SUBLINES-PROBE 归档行与门 4（探针编译失败时日志没有 exit= 行 → 不得补写、允许缺这一行，门 4 改认 sanitizers 腿的非绿归档行；编排者修正，判据意图不变，可否决）
aa28326 docs(phase-38): mark SUBI-05 complete after wave 4
93ba52a docs(phase-38): update tracking after wave 4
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

（`3d19ba9` 及之前是 Phase 37 的提交；本计划自己的 = `2e344f1`；38-05 的 = `de9b63e` / `97b96d9` / `adee361` / `89d9f8d` / `7db6f6b`；编排者在推送之后新产生的 = `93ba52a` / `aa28326` / `43db124`。）

### `plan_head_before` / `plan_head_after` / 提交数（实测）

- `plan_head_before` = `43db124a0d0b9588f46416bbb1c2d58a444a0430`（派发时 HEAD；落盘在 `.git/gsd-plan-head-before-38-06`）
- `plan_head_after` = `2e344f1b34c40b7158ef5367aa1aaa9a1c695314`
- `git rev-list --count 43db124..HEAD` = **1**（实测）；`git diff --name-only 43db124 HEAD` 只有 `.planning/phases/38-subi/38-CONCLUSIONS.md` 一个文件。
- `git rev-list --count origin/feat/mpv-master-upgrade..HEAD` = **5**（推送之后的 5 个本地提交，全部只在 `.planning/` 下，**未推送**）：`7db6f6b`、`93ba52a`、`aa28326`、`43db124`、`2e344f1`。

### 残留进程检查（测试卫生路由第 4 条）

`powershell.exe -NoProfile` 只读列举（2026-12-31）：`dart_like=25`（与编排者派发前复核的 25 个宿主 dart 常驻进程一致），其中与 `flutter_tools` 字符串匹配的两条是 `D:\flutter\bin\cache\dart-sdk\bin\dart.exe --packages=… "D:\flutter\bin\cache\flutter_tools.snapshot" "daemon"`（PID 29492）与对应的 `dartvm.exe`（PID 34180）——IDE / 宿主的 Flutter daemon，不是测试残留；**没有** `dart test` / `dart run` / `flutter_tester` / `mpv_kit_example` 残留（本计划没有跑任何测试或构建）。

## Task Commits

每个任务按计划走；本计划只有一次提交，用计划原文的 `gsd-tools query commit … --files …`（钩子照常运行，无 `--no-verify`、无 `git add -A`、无 `git commit -a`）：

1. **Task 1: U-B 检查点（记录裁定）** - 无提交（决定；交付物是本 SUMMARY 的「U-B 裁定」小节）
2. **Task 2: 按裁定归档 CI 腿结论 + 收尾守护 + 常设边界自证** - `2e344f1`（docs(38-subi)）

```text
2e344f1 docs(38-subi): 归档 CI 腿结论（SUBI-01 复验）
```

提交命令（计划第 3 步原文）：

```text
node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs query commit "docs(38-subi): 归档 CI 腿结论（SUBI-01 复验）" --files .planning/phases/38-subi/38-CONCLUSIONS.md
```

提交后核对：`git show --name-only --format= HEAD` = `.planning/phases/38-subi/38-CONCLUSIONS.md`（恰一个文件）；`git show --first-parent --diff-filter=D --name-only HEAD` 为空（无文件删除）；`git diff --numstat 43db124 HEAD` = `93 19 .planning/phases/38-subi/38-CONCLUSIONS.md`。

**Plan metadata:** 无——按派发 objective，SUMMARY 与 STATE.md / ROADMAP.md / REQUIREMENTS.md 的记账提交归编排者（本文件以未跟踪形式留在 `.planning/phases/38-subi/`）。

## Files Created/Modified

- `.planning/phases/38-subi/38-CONCLUSIONS.md` - 「CI 腿结论」小节整体改写：归档文件 16 行逐字照抄（```text 代码块）+ 腿名改写说明 + 逐腿处理（11 条 VERIFIED / 3 条红腿上报 / 2 条 cancelled 无判定）+ 五条非绿腿的作业日志与平台标注原文 + 「本轮没有 `SUBLINES-PROBE exit=` 行」的如实说明；主表 `#19053` 行只改证据列的 Linux-sanitizers(glibc) 段（`CI 腿: failed run=52370763709（native-verify.yml/sanitizers）` + 「探针未运行，无输出行」+ 保持 UNVERIFIED），macOS(libSystem) / Windows(UCRT) 两段与结论列不动。151 行（原 78 行）。
- `.planning/phases/38-subi/38-06-SUMMARY.md` - 本文件（不入库）。

本机证据（不入库）：`.planning/phases/38-subi/evidence/ci-runs.txt`（16 行，编排者写）；`.planning/tmp/p38/ub-38-06-record.txt`、`ub-present.txt`、`ci-38-06-facts.md`、`ci-watch/`（编排者草稿）。

## Decisions Made

- U-B = `push` 由用户本人裁定（2026-12-29「先推送git到github」）；执行器只记录、不提问、不替用户选、不在检查点停下（resume signal 已由用户在派发前给出）。
- 归档里没有 `SUBLINES-PROBE exit=` 行 → 结论表与本 SUMMARY 都记「探针未运行，无输出行」，`#19053` 行 Linux 段保持 UNVERIFIED，**不写**「无 sanitizer 报告」，不凭步骤退出码补写这一行。
- 3 条 failed 腿与 2 条 cancelled 腿只记录上报；`cancelled` / `neutral` 一律不写成绿；SUBI-01 的「三平台 CI 复验绿」本轮不成立，不得标完成。
- 结论表的改动范围严格按派发 objective F：只改「CI 腿结论」小节、主表里的 `CI 腿: …` 短形状与 `#19053` 行的 Linux 段；`38-05` 的主表其余内容、「运行环境约定（F5）」、「停点 (a)」、「门禁与守卫留证」、「内存旋钮文档配方」一字未动。
- 其余均按计划原样执行。

## Deviations from Plan

**编排者指令的偏差（派发 objective 明确要求，记录在案）**——只跳过 execute-plan.md 的记账步骤与本计划第 1 步，其余一步未跳：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 1 | 编排者指令 | **不更新 STATE.md / ROADMAP.md / REQUIREMENTS.md**（跳过 `roadmap update-plan-progress`、`state.advance-plan` / `update-progress` / `record-metric` / `add-decision` / `record-session`、`update_requirements`）——编排者在阶段收尾统一写 | 无；由编排者完成 |
| 2 | 编排者指令 | **不做记账提交、SUMMARY 写完不提交**（跳过 execute-plan.md 的最终 metadata commit） | 无；本文件以未跟踪形式留在 `.planning/phases/38-subi/` |
| 3 | 编排者指令（顺序偏差，如实） | **任务 2 第 1 步（核对推送范围 → `git push` → 派发两个工作流 → 轮询 → 按编码写 `evidence/ci-runs.txt`）在本次派发之前已由编排者按用户本人的聊天指示完成**（2026-12-29 03:38:56 +0800 推送、03:40 +0800 派发）；执行器从第 2 步（抄录）开始，第 1 步的产物（归档文件）已在盘并由执行器用 Read 复核 | 无；计划第 1 步的执行者是编排者，不是执行器 |
| 4 | **编排者勘误 `43db124`（可否决）** | 改了 `38-06-PLAN.md` 的 4 处（6 行）：第 162 行（`SUBLINES-PROBE exit=` 行缺失情形的编码说明）、第 185 行（`#19053` Linux 段：日志里没有这一行时写「探针未运行，无输出行」并贴失败步骤原文，保持 UNVERIFIED）、第 204–206 行（第 4 条门的命令 / `<fails_when>` / `[VALIDATED]` 标注）、第 232 行（验收项括注） | 执行器照勘误后的计划文本执行；门 4 用勘误后的命令（exit 0）；判据意图不变 |

**执行器在计划字面之外做的实现决定（判据与归档文件都没动）**：

| # | 类别 | 内容 | 验证 |
|---|---|---|---|
| 5 | 实现决定 | 「CI 腿结论」小节用 ```text 代码块逐字照抄 16 行（计划的「每腿一行、逐字照抄归档行」按此落地），处理说明另起列表；主表只改 `#19053` 行的证据列 Linux 段 | 门 3（`run=[0-9]+ conclusion=`）exit 0；`git diff` 只有两个 hunk（第 23 行的表格行 + 第 35–52 行的 CI 小节） |
| 6 | 工具说明 | 本会话没有 `gsd_run` 启动器；本计划的 11 条可运行门都是纯 shell / git 命令、不依赖它，提交用计划原文的 `node …/gsd-tools.cjs query commit`；跨阶段缺陷账本 `gsd_run windows append` 不可用——本计划没有 stub、没有跳过的测试、没有未跑的 `<automated>`（第 5 条是计划规定的 MISSING 占位），无需登记 | —— |
| 7 | 门禁过程 | 提交前对门 1–4、6–11 干跑一次（全绿）再提交；提交后对门 1–4、6–12 官方运行（全绿） | 两次都全绿，没有一条门因重跑而变绿 |

**Rule 1–3 自动修复**：门禁运行中没有。5 条非绿 CI 腿都不是门禁红，而是 CI 事实；按计划禁令 3 只记录上报，不改代码。

**Total deviations:** 4 项编排者指令 / 勘误 + 3 项执行器记录在案的决定（没有一项由执行器改了判据、样本或归档文件；判据的唯一改动是编排者的勘误 `43db124`，可否决）。
**Impact on plan:** 两个任务、11 条可运行门与全部验收项都完成；任务 1 的顺序偏差如实记录，不改写成计划假设的样子。

## Issues Encountered

- **`sanitizers` 腿红在探针编译**（`-Werror=comment`，`tools/sub_lines_probe.c:54`）——Phase 38 自己的交付物缺陷，38-04 的本机 MSVC 语法门看不见这条警告；本计划只记录上报，不改代码、不重跑（计划禁令 3）。
- **两条 macOS 腿被平台取消**（`native-verify.yml/macos_macos-15`、`CHANNEL-SUITE macos`）：`The job was not acquired by Runner of type hosted even after multiple attempts`——一步都没跑，不得写成跑过或绿。
- **`macos_macos-15-intel_true` 腿红在装依赖**（Homebrew 在 Intel 跑机器上不再提供 bottle、`brew link python@3.15` 失败），后续步骤全部 `skipped`——环境问题，不是本仓库代码的缺陷。
- **`integration-test` 的 macOS 腿连带失败**（上游 macOS 构建腿被取消，产物不存在）。
- **归档里没有 `SUBLINES-PROBE exit=` 行**——按勘误 `43db124` 处理：归档不写这一行、结论表记「探针未运行，无输出行」、门 4 改认 sanitizers 腿的非绿归档行（exit 0）。
- **Mimosa 对本次提交的判定对执行器不可见**——如实记录，不宣称项目安全。
- **本机 Git Bash 的 `grep` 实为 `ugrep` 包装**：自己的检索用 `command grep`；门禁命令照计划原文运行（11 条全部 exit 0）。
- **工作树里有不属于本计划的已跟踪文件改动 / 未跟踪项**（宿主的 `.claude/state/*`、`.planning/state.json`、`.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、`evidence/` 等）——执行器没有碰、也不在任何提交里；提交范围以显式文件清单 + `--name-only` 核对。
- **执行期间出现的并发改动（不是执行器做的，不在任何提交里）**：`tools/sub_lines_probe.c` 在 **2026-12-31 15:02:00 +0800**（执行器会话进行中；执行器开工时该文件是干净的）出现未暂存的工作树改动——`git diff --stat` = 10 增 / 6 删，内容是文件头注释改成单行编译命令并写明 `//` + 反斜杠续行触发 GCC `-Wcomment`（并注明「CI run 52370763709 failed on exactly that」），以及 `sub-file` → `sub-files` 运行时选项名。执行器**没有**写这个文件、**没有**暂存、**没有**提交、**没有**回滚它；`git show --name-only --format= HEAD` 仍只有结论表一个文件。它不影响本计划已跑的门（门 8 / 11 核对的是 `37d7f15..HEAD` 的**已提交**范围，与工作树无关），但编排者需要知道：派发前提「此刻工作树上只有我一个执行器」在本会话期间不成立，该改动应由用户 / 编排者处置。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **38-06 完成**：CI 腿结论已逐腿归档（16 行，run id 可追溯）并抄进 `38-CONCLUSIONS.md`；收尾守护六道门全过。
- **SUBI-01 的 Success Criterion 1「三平台 CI 复验绿」本轮不成立**（`CHANNEL-SUITE macos` = cancelled、`native-verify.yml/macos_macos-15` = cancelled、另两条 macOS 相关腿 failed）——不得标完成；是否重跑 / 等平台容量 / 另起计划由用户与编排者裁定。
- **`sanitizers` 探针的编译失败是 Phase 38 自己的交付物缺陷**（`tools/sub_lines_probe.c` 第 52–56 行的 `//` 注释 + 反斜杠续行触发 GCC `-Wcomment`）——需另起计划修，本计划不改代码；修好后 `#19053` 行的 Linux 段才能从「探针未运行，无输出行」改写。
- **5 个未推送的本地提交**（`7db6f6b`、`93ba52a`、`aa28326`、`43db124`、`2e344f1`，全部只在 `.planning/` 下）：再次推送需要用户确认（计划原文「检查点之后若又有新提交，先回用户确认再推」）；执行器不推送。
- **Phase 39 / 40 / 41 的输入不变**（见 `38-05-SUMMARY.md`「后续阶段输入」与「Next Phase Readiness」）。
- 无 stub、无跳过的测试、无未跑的可运行门（第 5 条是计划规定的 MISSING 占位）。
- **威胁面扫描**：没有新增安全相关面——本计划只改一份 `.planning/` 文档（无网络端点、无认证路径、无文件访问模式变化、无 schema 变更）；威胁模型 T-38-21 / T-38-22 / T-38-23 / T-38-SC 的处置按计划（未推送、未跑 `gh`、归档文件不入库、红腿不写成绿）；无 Threat Flags。

## Self-Check: PASSED

- 文件在盘：`.planning/phases/38-subi/38-CONCLUSIONS.md`（FOUND，151 行）、`.planning/phases/38-subi/38-06-SUMMARY.md`（FOUND，本文件）、`.planning/phases/38-subi/evidence/ci-runs.txt`（FOUND，16 行）。
- 提交是 HEAD：`2e344f1`（FOUND，`git merge-base --is-ancestor 2e344f1 HEAD` 成立；HEAD = `2e344f1b34c40b7158ef5367aa1aaa9a1c695314`）。
- 提交的文件清单恰为一个文件（`--name-only`）；不含 `packages/*/lib/`、`native/`、`.github/`、`tools/`、`.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、任何 `evidence/` 路径。
- 任务 1 验收项：本 SUMMARY 含「U-B 裁定」小节（选项 id `push` / 用户原话「先推送git到github」/ 日期 2026-12-29 / 授权范围 / 分支名 `feat/mpv-master-upgrade` / 呈报时现测推送范围原文 / 「以现测为准、规划期快照（27 个）仅作参照」/ 顺序偏差披露）。
- 任务 2 验收项：16 条归档行逐腿一行在结论表与本 SUMMARY 里；`#19053` 行只改 Linux 段；门 1–4、6–12 全部 exit 0（第 5 条 MISSING 占位，如实报为占位）；分支 / tag / 允许清单 / 宿主 / evidence / 补丁六道守护全过；红的腿只记录上报。
- `.planning/STATE.md` / `ROADMAP.md` / `REQUIREMENTS.md`：执行器未触碰；SUMMARY 未提交（归编排者）。
- 残留进程：`dart test` / `dart run` / `flutter_tester` / `mpv_kit_example` 零残留（25 个 dart 常驻进程是 IDE / 宿主）。

---
*Phase: 38-subi*
*Completed: 2026-12-31*
