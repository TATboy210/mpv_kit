---
phase: 38-subi
plan: 03
subsystem: testing
tags: [subtitles, probe, regression-guard, real-bundle, libmpv, pgs, hdmv_pgs_subtitle, sub-start, sub-reload, webvtt, target-colorspace-hint, assdec, mpv-18676, mpv-15172, mpv-18286, mpv-18532, mpv-18856, subi]

requires:
  - phase: 38-subi（plan 38-01）
    provides: "只读样本 test/fixtures/pgs/sub.sup（1,683 B，sha256 f621317a…8832）与 test/fixtures/subtitles/embedded_vtt.mkv（102,278 B，sha256 350ca768…032a）；两份 README 规格"
  - phase: 38-subi（plan 38-02）
    provides: "共享助手 test/fixtures/subtitle_probe.dart（realBundleRequired / openAndWaitRestart / seekAndWaitRestart / until / subStartEnd / subTextLines / embeddedFixture / probeRow）；P0 钉死的两条前提（keep-open-pause: no 的运行期效果、vo=null 暂停 + 精确 seek 后 sub-text 可读）"
  - phase: 37-rout-gsd-skill
    provides: "项目内路由 Skill：门 2「先验证再修」、测试卫生四条规则、三档标签与四段式停点呈报格式"
provides:
  - "P3 #18676 探针（SUBI-02 / SUBI-07）：入库 PGS 样本的完整性断言（1,683 字节、24 段、类型计数、PTS 集合、DTS 全 0 记录为局限）+ 真实 bundle 六行证据——命中（暂停态 seek 到 4.0 s 读空；顺播对照 2.0 / 6.0）；「每次 seek 后 sub-reload」配方两半都成立（reload 读回 2.0；reseek 到 14.5 s 又读空；reload-again 读回 14.0——第二半是第一份证据）；停点 (a) 候选 / 配方呈报归 38-05（提交 f46616f，本机 pin bundle VERIFIED）"
  - "P5 #15172 文本级记录探针（SUBI-04）：外挂 VTT 两行 + 内嵌两轨 VTT 三行，全部 exact == true 且 metadataLeaked == false——文本级干净，与编排者预实测一致；样式级留阶段末真实窗口人工项（提交 de1de73，本机 pin bundle VERIFIED）"
  - "P6 / P7 回归守卫（SUBI-06，断言型）：target-colorspace-hint 在裸 Mpv.create 与 Player 两边都读回 auto（mpv 0.42.0 的真实默认值，经编排者勘误 e59a85a 由 no 改为 auto）；零时长 ASS 标记不丢首句 / 末句（FFmpeg 8.1.3）；四行 subi-guard-1（提交 e99337a，本机 pin bundle VERIFIED）"
affects: [SUBI, 38-05, 38-06, phase-39, roadmap, requirements]

actuals:
  tokens: 5834      # chars/4 over the realized diff（三个新文件共 23,336 字符，全部已提交）。计划估 49,000 覆盖规划、预实测与证据整理；执行器实际落盘很小。
  tasks: 3
  commits: 4         # MEASURED: git rev-list --count c915ed0d8b87c099ce2dc59fe9b9b935498c782e..HEAD = 4——其中 3 个是本计划的任务提交（f46616f / de1de73 / e99337a），第 4 个是停点裁定期间编排者插入的勘误提交 e59a85a（不属于本计划的任务提交）
  plan_head_before: c915ed0d8b87c099ce2dc59fe9b9b935498c782e
  plan_head_after: e99337a0f8bb4dfd653f93edb00a06480689c0fb

tech-stack:
  added: []
  patterns:
    - "位图字幕轨的观测点只有 sub-start / sub-end（tryGetProperty，null = 当前无字幕）；sub-text 对位图轨恒空，只作反证记录；认 PGS 轨看 codec == hdmv_pgs_subtitle，不看 image（那是静图标志）"
    - "单轨 sub-reload 的完成信号 = 订阅先行的 observeProperty('sub-start')：先取走初始推送（命中后为 null，expect 钉成前提），发命令，再等之后出现的第一个非 null 值（10 秒有界）；超时是观测结果（restored: false），不是失败；不等 track-list 变化、不等新 tid（单轨重载 tid 复用）"
    - "守卫与探针姿态相反：守卫用 expect 断言具体值并带 reason:（写明变红时去哪里同步）；证据行先打印再断言，红运行也能留下实际读到的值"
    - "门禁前自检：每份新文件先过 dart format --output=none --set-exit-if-changed 与 dart analyze --fatal-infos；格式器的布局用 Write / Edit 手工套用，不用 Bash 改源码；任何门禁为红即停下汇报，重跑只由编排者授权"
    - "Future<void> f() => until(state, ...) 这种写法会让 until<T> 的 T 被返回上下文推成 void、lambda 参数失去类型——写成 async { await until(...); }"

key-files:
  created:
    - packages/mpv_kit/test/pgs_seek_probe_test.dart（提交 f46616f；schema subi-18676-1，probe = fixture / sequential / seek / reload / reseek / reload-again）
    - packages/mpv_kit/test/sub_webvtt_probe_test.dart（提交 de1de73；schema subi-15172-1，variant = external / embedded）
    - packages/mpv_kit/test/sub_regression_guard_test.dart（提交 e99337a；schema subi-guard-1，probe = p6-raw / p6-player / p7-first / p7-final）
  modified: []

key-decisions:
  - "P3 的「等 sub-reload 完成」按计划用订阅先行的 observeProperty('sub-start')（编排者按源码推的写法、此前未测）：实测两次重载都在 10 秒窗口内等到非 null 值（restored: true），没有出现「超时后直读却有值」的停点——这种写法的第一份运行期证据"
  - "P3 只钉前提：样本完整性、样本被 demuxer 接受（按 codec 认轨，10 秒不出现即 fail 并写明「不覆盖、不换样本」）、顺播对照读回 2.0（探针看得见字幕）、第一次 reload 订阅后的初始推送为 null；seek / reload / reseek / reload-again 的结果只记录"
  - "任务 3 verify 第 2 条（门 9）首次运行即红：裸 Mpv.create 读到的 target-colorspace-hint 是 auto，计划当时钉的是 no → 按派发约束停下报告（不重跑、不改判据、不提交）→ 编排者勘误 e59a85a（mpv 0.42.0 默认 = auto，可否决）并授权重跑一次 → 全绿 → 提交 e99337a"
  - "P5 内嵌子探针切换 sid 后的等待谓词写成 t.type == sub && t.id == N && t.selected：embedded_vtt.mkv 有音频轨 tid 1 且始终选中，计划字面的 t.id == 1 && t.selected 会立刻为真、读到切换前的旧值"
  - "dart format 不是本计划的门禁；三份文件按 --output=none 预检的结果用 Write / Edit 手工套用格式器的布局（未用 Bash 改文件）"
  - "执行器没有写 STATE.md / ROADMAP.md / REQUIREMENTS.md、没有做记账提交、SUMMARY 写完不提交——归编排者（派发 objective 的明确指令）"

patterns-established:
  - "真实 bundle 探针命令：H=\"$PWD/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib\" 且 PATH 前置 + MPV_KIT_LIBMPV_PATH + MPV_KIT_REQUIRE_LIBMPV=1 在同一条 Bash 命令里导出；门禁命令从计划文件原样复制、在仓库根作为一次 Bash 调用运行；每次跑测试前后各记一次 tasklist 基线（PID 级 diff）"
  - "证据文件只写 .planning/phases/38-subi/evidence/（不入库）；提交范围以计划 files_modified 为准逐项核对，提交只用计划原文的 gsd-tools query commit … --files …"
  - "任何门禁为红即停下汇报、不自行重跑；重跑只能由编排者裁定授权（本计划任务 3 的先例：停点呈报 → 勘误 + 裁定 → 仅此一次）"

# 计划声明 requirements: [SUBI-02, SUBI-04, SUBI-06, SUBI-07]，按模板原样抄录。四条需求在本计划各自的落点：
# SUBI-02 的第三项探针（P3 #18676）完成，处置归 38-05；SUBI-04 的 #15172 文本级完成，P8 / P9 归 38-05；
# SUBI-06 的两项守卫完成；SUBI-07 的样本经完整性断言与 demuxer 接受验证可用。REQUIREMENTS.md 归编排者。
requirements-completed: [SUBI-02, SUBI-04, SUBI-06, SUBI-07]

coverage:
  - id: D1
    description: "P3 #18676 探针：顺播对照 + 暂停态 seek 命中 + sub-reload 配方两半（reload / reseek / reload-again），六行 subi-18676-1；处置（停点 (a) 候选 / 配方呈报）归 38-05"
    requirement: SUBI-02
    verification:
      - kind: integration
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && timeout 240 dart test test/pgs_seek_probe_test.dart（真实 pin bundle；No issues found!；00:03 +3: All tests passed!；6 行 subi-18676-1，六个 probe 键齐）"
        status: pass
      - kind: e2e
        ref: "CI 六条 Dart 腿（native-verify.yml）——因环境没跑（未推送）"
        status: unknown
    human_judgment: false
  - id: D2
    description: "P5 #15172 文本级记录探针：外挂 VTT 两行 + 内嵌两轨 VTT 三行（sid 1 → 2 → 1），全部 exact / 无元数据泄漏；样式级（::cue 着色 / 字体）sub-text 看不见，留阶段末真实窗口人工项"
    requirement: SUBI-04
    verification:
      - kind: integration
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && timeout 240 dart test test/sub_webvtt_probe_test.dart（真实 pin bundle；00:00 +2: All tests passed!；5 行 subi-15172-1，external / embedded 两个 variant 都出现）"
        status: pass
      - kind: e2e
        ref: "CI 六条 Dart 腿——因环境没跑（未推送）"
        status: unknown
    human_judgment: true
    rationale: "探针只记录不判定；「文本级干净」是从证据行（exact / metadataLeaked）读出的结论；样式级没有任何测试可断言，只能由人在真实窗口确认"
  - id: D3
    description: "P6 / P7 回归守卫（断言型）：target-colorspace-hint 在裸 Mpv 与 Player 两边都为 auto（mpv 0.42.0 默认）；零时长 ASS 标记不丢首句 / 末句；手写 lib/ 零处引用该选项；三个配置文件相对 37d7f15 零改动"
    requirement: SUBI-06
    verification:
      - kind: integration
        ref: "cd packages/mpv_kit && dart analyze --fatal-infos && timeout 240 dart test test/sub_regression_guard_test.dart（真实 pin bundle；编排者授权的第二次运行：No issues found!；00:02 +2: All tests passed!；4 行 subi-guard-1）；git grep 手写 lib 零引用 exit 0；git diff 三个配置文件相对 37d7f15 为空 exit 0"
        status: pass
      - kind: e2e
        ref: "CI 六条 Dart 腿（发行版 FFmpeg，PATTERNS F5）——因环境没跑（未推送）"
        status: unknown
    human_judgment: false
  - id: D4
    description: "SUBI-07 入库 PGS 样本可用：字节数 1,683 + PG 魔数 + 24 段逐段走通（类型计数、PTS 集合、消费字节数 = 文件大小）的完整性断言通过，且被本机 bundle 的 sup demuxer 接受（10 秒内出现已选中的 hdmv_pgs_subtitle 轨）"
    requirement: SUBI-07
    verification:
      - kind: unit
        ref: "test/pgs_seek_probe_test.dart#P3 #18676 sample integrity sub.sup is the committed 1683-byte, 24-segment PGS sample（不需要 libmpv、不带 skip）"
        status: pass
      - kind: integration
        ref: "同 D1 的真实 bundle 运行：fixture 行 {\"probe\":\"fixture\",\"bytes\":1683,\"segments\":24,\"dtsAllZero\":true}"
        status: pass
    human_judgment: false

duration: 30min
completed: 2026-12-29
status: complete
---

# Phase 38 Plan 03: P3 / P5 / P6-P7 探针与守卫 Summary

**P3 #18676 在真实 pin bundle 上命中（暂停态 seek 到 4.0 s 读空、顺播对照 2.0 / 6.0），文档配方候选「每次 seek 后 `sub-reload`」两半都成立（重载读回当前档期；重载后 seek 到别处又读空；再重载一次读回新档期 14.0——第一份证据），P5 #15172 外挂 + 内嵌 WebVTT 文本级干净（5 行全部 exact / 无元数据泄漏），P6 / P7 守卫以断言形态入库（`target-colorspace-hint` 两边都是 mpv 0.42.0 的真实默认值 `auto`、零时长标记不丢首句）——任务 3 的首次门禁红经停点呈报、编排者勘误后授权重跑一次转绿；零产品代码改动、零新依赖、零 tag。**

## Performance

- **Duration:** 约 30 min 墙钟（2026-12-28T15:38:35Z → 16:08Z；其中约 11 min 是任务 3 红门禁后等待裁定的停顿，执行器实际工作约 20 min）
- **Started:** 2026-12-28T15:38:35Z（23:38:35 +0800）
- **Completed:** 2026-12-29T00:08 +0800（16:08Z；最后一次提交 e99337a 落在 2026-12-29T00:07:13+08:00）
- **Tasks:** 3 / 3
- **Files modified:** 3（全部新建测试文件，全部已提交）——与计划 `files_modified` 三个路径逐项相同

## Accomplishments

- **任务 1（提交 `f46616f`）**：`test/pgs_seek_probe_test.dart`，3 个用例（样本完整性 1 + 真实 bundle 2）、六行 `subi-18676-1`，六个 probe 键齐。真实 bundle：`dart analyze --fatal-infos` → `No issues found!`，`00:03 +3: All tests passed!`，无 `~N` 跳过。三个 vendored 锚点（`demux_lavf.c:1934` / `:1983`、`sd_lavc.c:613`）仍命中（门 4 exit 0）。首次运行即绿。
- **任务 2（提交 `de1de73`）**：`test/sub_webvtt_probe_test.dart`，2 个用例、五行 `subi-15172-1`（外挂 2 + 内嵌 3）。`00:00 +2: All tests passed!`。首次运行即绿。
- **任务 3（提交 `e99337a`）**：`test/sub_regression_guard_test.dart`，2 个用例、四行 `subi-guard-1`。verify 第 2 条（门 9）首次运行红（裸 `Mpv.create` 读到 `auto`，计划当时钉的是 `no`）→ 停点呈报 → 编排者勘误 `e59a85a` 并授权重跑一次：`00:02 +2: All tests passed!`，门 8–12 全绿。

## Task Commits

每个任务一次原子提交；三次提交都走计划原文的 `gsd-tools query commit … --files …`（钩子照常运行，无 `--no-verify`），`git show --name-only` 与计划的文件清单逐项相同，无文件删除：

1. **Task 1: P3 — #18676 外挂 PGS 探针 + 样本完整性断言** - `f46616f`（test(mpv_kit)）— `test/pgs_seek_probe_test.dart`
2. **Task 2: P5 — #15172 WebVTT 文本级记录探针** - `de1de73`（test(mpv_kit)）— `test/sub_webvtt_probe_test.dart`
3. **Task 3: P6 / P7 — 回归守卫** - `e99337a`（test(mpv_kit)）— `test/sub_regression_guard_test.dart`

```text
e99337a test(mpv_kit): 字幕回归守卫 P6 / P7（#18286 默认 SDR、#18532 / #18856 零时长事件；SUBI-06）
de1de73 test(mpv_kit): #15172 WebVTT 文本级记录探针 P5（外挂 + 内嵌；SUBI-04，只记录）
f46616f test(mpv_kit): #18676 外挂 PGS seek 探针 P3 与样本完整性断言（SUBI-02 / SUBI-07，只记录不处置）
```

**Plan metadata:** 无——按派发 objective，SUMMARY 与 STATE.md / ROADMAP.md / REQUIREMENTS.md 的记账提交归编排者（本文件以未跟踪形式留在 `.planning/phases/38-subi/`，未提交）。

`plan_head_before` = `c915ed0d8b87c099ce2dc59fe9b9b935498c782e`（派发时 HEAD，与编排者提示词一致，落盘在 `.git/gsd-plan-head-before-38-03`）；`plan_head_after` = `e99337a0f8bb4dfd653f93edb00a06480689c0fb`；`git rev-list --count c915ed0..HEAD` = **4**（实测）——其中 3 个是本计划的任务提交，另 1 个是裁定期间编排者插入的勘误提交 `e59a85a`（只改 `.planning/` 下四个文档，不属于本计划的任务提交）。

## Files Created/Modified

- `packages/mpv_kit/test/pgs_seek_probe_test.dart` - P3 探针：样本完整性用例（不带 skip 的独立 group，`dart:typed_data` 逐段走 `PG` + 大端 PTS / DTS / 类型 / 长度）；真实 bundle 两个用例（顺播对照；seek → `sub-reload` → reseek → reload-again，后两次重载用订阅先行的 `_SubStartWatch`）
- `packages/mpv_kit/test/sub_webvtt_probe_test.dart` - P5 记录探针：自写外挂 `metadata.vtt`（`WEBVTT` / `NOTE` / `STYLE` / 带 id 的 cue / 无 id 的 cue）两个时间点；38-01 入库的 `embedded_vtt.mkv`（只读，经 `embeddedFixture('embedded_vtt.mkv', 102278)`）在 3.0 s 切 `sid` 1 → 2 → 1
- `packages/mpv_kit/test/sub_regression_guard_test.dart` - P6 / P7 断言型守卫：裸 `Mpv.create` 与 `Player` 对照读 `target-colorspace-hint`（两边钉 `auto`，`reason:` 原样保留）；自写外挂 `zero_marker.ass`（零时长标记 + 两条定时行）在 1.0 s / 2.5 s 断言含 `First line` / `Final line`

本地证据（不入库，`.planning/phases/38-subi/evidence/`，本计划新增 17 个文件）：`p3-verify2.txt`、`p5-verify6.txt`、`guard-verify9.txt`（任务 3 首次红运行）、`guard-verify9b.txt`（裁定授权的第二次运行）、三份 `*-formatted-preview*.txt`（格式器布局预览）与六份 `tasklist` 基线（`p3-` / `p5-` / `guard-tasklist-before / -after`，以及续跑的 `guard-tasklist-before-b / -after-b`）。

## 门禁结果汇总（12 条 + 一次授权重跑）

全部命令从计划文件原样复制、在仓库根作为一次 Bash 调用运行；基线在 HEAD `c915ed0`（写任何文件之前）逐条实跑，12 条全部与各自的 `HEAD=` 标注一致。

| 门 | 计划行 | 任务 | 基线（`c915ed0`） | 执行期 | 备注 |
|---|---|---|---|---|---|
| 1 | :161 | 1 | 1（absent） | **0** | |
| 2 | :164 | 1 | 1（`Does not exist`） | **0** | 首次运行即绿 |
| 3 | :167 | 1 | 1 | **0** | |
| 4 | :170 | 1 | 0 | **0** | 三个锚点仍命中 |
| 5 | :206 | 2 | 1（absent） | **0** | |
| 6 | :209 | 2 | 1（`Does not exist`） | **0** | 首次运行即绿 |
| 7 | :212 | 2 | 1 | **0** | |
| 8 | :246 | 3 | 1（absent） | **0** | |
| 9 | :249 | 3 | 1（`Does not exist`） | **1 → 0** | 首次红（P6 读 `auto`）→ 编排者勘误 + 授权重跑一次 → 绿 |
| 10 | :252 | 3 | 1 | **0** | 文件改动后重跑 |
| 11 | :255 | 3 | 0 | **0** | 手写 `lib/` 零引用 |
| 12 | :258 | 3 | 0 | **0** | 三个配置文件相对 37d7f15 零改动 |

门 2（:164）原文：

```text
Analyzing mpv_kit...
No issues found!
00:00 +0: loading test/pgs_seek_probe_test.dart
00:00 +0: (setUpAll)
00:00 +0: P3 #18676 sample integrity sub.sup is the committed 1683-byte, 24-segment PGS sample
SUBI-PROBE {"schema":"subi-18676-1","probe":"fixture","bytes":1683,"segments":24,"dtsAllZero":true,"os":"windows"}
00:00 +1: P3 #18676 (real libmpv) sequential control: no seek, play into the 2-6 s window, pause, read
SUBI-PROBE {"schema":"subi-18676-1","probe":"sequential","start":2.0,"end":6.0,"timePos":3.107523437500003,"os":"windows"}
00:03 +2: P3 #18676 (real libmpv) paused seek into the 2-6 s window, then sub-reload, reseek, reload again
SUBI-PROBE {"schema":"subi-18676-1","probe":"seek","at":4.0,"start":null,"timePos":4.0,"hit":true,"subTextLines":0,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"reload","start":2.0,"timePos":4.0,"sidBefore":1,"sidAfter":1,"restored":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"reseek","at":14.5,"start":null,"timePos":14.499875000000001,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"reload-again","startBefore":null,"start":14.0,"timePos":14.499875000000001,"restored":true,"os":"windows"}
00:03 +3: (tearDownAll)
00:03 +3: All tests passed!
```

门 6（:209）原文：

```text
Analyzing mpv_kit...
No issues found!
00:00 +0: loading test/sub_webvtt_probe_test.dart
00:00 +0: (setUpAll)
00:00 +0: P5 #15172 (real libmpv) external metadata.vtt at 1.0 s and 2.5 s
SUBI-PROBE {"schema":"subi-15172-1","variant":"external","t":1.0,"subText":"Cue one text","expected":"Cue one text","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"external","t":2.5,"subText":"Cue two text","expected":"Cue two text","exact":true,"metadataLeaked":false,"os":"windows"}
00:00 +1: P5 #15172 (real libmpv) embedded_vtt.mkv at 3.0 s: sid 1 -> 2 -> 1
SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":1,"subText":"VTT1 line","expected":"VTT1 line","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":2,"subText":"VTT2 line","expected":"VTT2 line","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":1,"subText":"VTT1 line","expected":"VTT1 line","exact":true,"metadataLeaked":false,"os":"windows"}
00:00 +2: (tearDownAll)
00:00 +2: All tests passed!
```

门 9（:249）**首次运行（红）**原文：

```text
Analyzing mpv_kit...
No issues found!
00:00 +0: loading test/sub_regression_guard_test.dart
00:00 +0: (setUpAll)
00:00 +0: P6 / P7 regression guards (real libmpv) P6 #18286: target-colorspace-hint defaults to no on a bare Mpv and on Player
SUBI-PROBE {"schema":"subi-guard-1","probe":"p6-raw","value":"auto","os":"windows"}
00:00 +0 -1: P6 / P7 regression guards (real libmpv) P6 #18286: target-colorspace-hint defaults to no on a bare Mpv and on Player [E]
  Expected: 'no'
    Actual: 'auto'
     Which: is different.
            Expected: no
              Actual: auto
                      ^
             Differ at offset 0
  resync with the mpv default if an mpv upgrade flips it; this library never sets it
  
  package:matcher                           expect
  test\sub_regression_guard_test.dart 72:7  main.<fn>.<fn>
  
00:00 +0 -1: P6 / P7 regression guards (real libmpv) P7 #18532 / #18856: a zero-duration marker does not drop the first line
SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-first","t":1.0,"subText":"First line","expectedContains":"First line","os":"windows"}
SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-final","t":2.5,"subText":"Final line","expectedContains":"Final line","os":"windows"}
00:00 +1 -1: (tearDownAll)
00:00 +1 -1: Some tests failed.

Failing tests:
  test/sub_regression_guard_test.dart: P6 / P7 regression guards (real libmpv) P6 #18286: target-colorspace-hint defaults to no on a bare Mpv and on Player
```

门 9（:249）**裁定授权的重跑（绿）**原文：

```text
Analyzing mpv_kit...
No issues found!
00:00 +0: loading test/sub_regression_guard_test.dart
00:00 +0: (setUpAll)
00:00 +0: P6 / P7 regression guards (real libmpv) P6 #18286: target-colorspace-hint defaults to auto (the mpv default) on a bare Mpv and on Player
SUBI-PROBE {"schema":"subi-guard-1","probe":"p6-raw","value":"auto","os":"windows"}
SUBI-PROBE {"schema":"subi-guard-1","probe":"p6-player","value":"auto","os":"windows"}
00:00 +1: P6 / P7 regression guards (real libmpv) P7 #18532 / #18856: a zero-duration marker does not drop the first line
SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-first","t":1.0,"subText":"First line","expectedContains":"First line","os":"windows"}
SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-final","t":2.5,"subText":"Final line","expectedContains":"Final line","os":"windows"}
00:00 +2: (tearDownAll)
00:00 +2: All tests passed!
```

## P3 结论（任务 1，提交 `f46616f`）

环境：本机 pin bundle `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（mpv v0.42.0——38-02 P0 已钉；FFmpeg 8.1.3，`native/build/ffmpeg.sh:10`【VERIFIED · 本轮读到】）；全部命令在仓库根的 Git Bash 里原样运行。

六行证据原文（含 `timePos` 原值）：

```text
SUBI-PROBE {"schema":"subi-18676-1","probe":"fixture","bytes":1683,"segments":24,"dtsAllZero":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"sequential","start":2.0,"end":6.0,"timePos":3.107523437500003,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"seek","at":4.0,"start":null,"timePos":4.0,"hit":true,"subTextLines":0,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"reload","start":2.0,"timePos":4.0,"sidBefore":1,"sidAfter":1,"restored":true,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"reseek","at":14.5,"start":null,"timePos":14.499875000000001,"os":"windows"}
SUBI-PROBE {"schema":"subi-18676-1","probe":"reload-again","startBefore":null,"start":14.0,"timePos":14.499875000000001,"restored":true,"os":"windows"}
```

**结论：命中。** 暂停态精确 seek 到 4.0 s（在 2–6 s 档期内）并等 `playback-restart` 后 `sub-start == null`（`hit: true`）；对照——完全不 seek、从头播进 3 s 后暂停——读回 `start 2.0 / end 6.0`，说明探针的观测点本身有效。`subTextLines: 0` 是反证：`sub-text` 对位图轨恒空，不适用于位图轨。

**配方「每次 seek 后 `sub-reload`」两半（本机 pin bundle = VERIFIED；CI 六腿 = UNVERIFIED）：**

| 半 | 证据行 | 读数 | 成立？ |
|---|---|---|---|
| 第一半（`reload`） | `"probe":"reload","start":2.0,"timePos":4.0,"sidBefore":1,"sidAfter":1,"restored":true` | 命中后无参 `sub-reload` → `sub-start` 读回 2.0（当前档期恢复）；`sid` 前后都是 1；`time-pos` 4.0 不变（重载不挪位置） | **成立** |
| 第二半（`reseek` → `reload-again`） | `"probe":"reseek","at":14.5,"start":null` → `"probe":"reload-again","startBefore":null,"start":14.0,"timePos":14.499875000000001,"restored":true` | 重载后 seek 到 14.5 s（14–18 s 档期内）又读空——重载不是一劳永逸；紧接着再 `sub-reload` 一次 → 读回 14.0，`time-pos` 不变 | **成立**（`startBefore` 为 null 且 `start` = 14.0，正是计划写明的成立判据） |

第二半是**第一份证据**（编排者预实测只做了第一半，`reload-again` 没测过）。处置落点：**命中 → 标「停点 (a) 候选 / 配方呈报」**，处置归 38-05；按严格补丁阶梯不带任何未合并的上游 PR（#18911 未合并；同理 PR #19054 只关联 #19050）。

**「订阅先行 `observeProperty('sub-start')`」写法的第一份运行期证据**：两次重载都在 10 秒有界窗口内等到初始推送之后的第一个非 null 值（两行 `restored: true`），没有出现「超时后直接读 `sub-start` 其实有值」的停点；第一次重载订阅后的初始推送确为 null（`expect` 钉成前提，通过）。按计划没有等 `track-list` 变化、没有等新 tid（单轨重载 tid 复用：`loadfile.c:498-507` 的 `find_new_tid`【CLAIMED · 38-RESEARCH，本轮未重读】）。

**与编排者预实测对照**（全部一致）：

| 观测点 | 预实测（编排者 2026-12-28） | 本次 | 一致 |
|---|---|---|---|
| 顺播对照 | 读回 2.0 / 6.0 | `start 2.0 / end 6.0` | 是 |
| 暂停态 seek | 一律读空 | 4.0 s → `null` | 是 |
| `sub-reload` 后 | 当前档期恢复、`sid` 1 → 1、不挪位置 | 2.0、1 → 1、`timePos` 4.0 不变 | 是 |
| 重载后 seek 到别处 | 读空（3.0 s 处） | 14.5 s 处 `null`（另一档期） | 是 |
| `reload-again` | 未测 | 14.0 | —（第一份证据） |

**问题方位**：`native/mpv/demux/demux_lavf.c:171-222`（`format_hacks[]` 无 `sup` 条目，既不 `fully_read` 也无 seek 特判）【CLAIMED · 38-RESEARCH Q6，本轮未重读】；`:1934`（`AVSEEK_FLAG_BACKWARD`）与 `:1983`（`av_seek_frame`）【VERIFIED · 门 4 锚点 exit 0，本轮实跑】；观测点实现 `native/mpv/sub/sd_lavc.c:613`（`get_times`）【VERIFIED · 门 4】。

**样本局限**：`dtsAllZero: true`——样本每段 DTS 都是 0，与真实蓝光 `.sup` 不同（`fixtures/pgs/README.md`）。它足以复现 #18676 的结构，**不能**用来评判 PR #18911 对真实 `.sup` 是否有效，也不代表 MEM 阶段的内存画像。

**`timePos` 说明（只记录、不解释）**：本次没有出现预实测里「播放过之后再精确 seek 会偏低 0.15–0.18 秒」的读数——两个 seek 用例从头到尾没有播放，冷态精确 seek 读回 4.0 与 14.499875 都是准的；唯一播放过的顺播对照在暂停时读到 3.107523437500003（暂停点在 3 s 之后，不是 seek）。命中判据只看 `sub-start`。

**停点核对**（计划任务 1 步骤 3 / 6 / 7）：样本 10 秒内被 demuxer 接受（按 `codec == hdmv_pgs_subtitle` 认轨，不看 `image`）；顺播对照读回 2.0；`reload` 读回 2.0——三个停点都没有触发。

## P5 结论（任务 2，提交 `de1de73`）

五行证据原文（外挂两行 + 内嵌三行）：

```text
SUBI-PROBE {"schema":"subi-15172-1","variant":"external","t":1.0,"subText":"Cue one text","expected":"Cue one text","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"external","t":2.5,"subText":"Cue two text","expected":"Cue two text","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":1,"subText":"VTT1 line","expected":"VTT1 line","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":2,"subText":"VTT2 line","expected":"VTT2 line","exact":true,"metadataLeaked":false,"os":"windows"}
SUBI-PROBE {"schema":"subi-15172-1","variant":"embedded","t":3.0,"sid":1,"subText":"VTT1 line","expected":"VTT1 line","exact":true,"metadataLeaked":false,"os":"windows"}
```

- **外挂路径**（自写 `metadata.vtt`：`WEBVTT` 头、一个 `NOTE` 块、一个 `STYLE` 块、带 id `cue-one` 的 cue、无 id 的 cue）：1.0 s 与 2.5 s 两行都 `exact == true`（恰为 cue 正文，cue id 没有漏进来）且 `metadataLeaked == false`（`sub-text` 不含 NOTE / STYLE 的文字）→ **不漏**。
- **内嵌路径**（38-01 入库的 `embedded_vtt.mkv`，两条内嵌 VTT 轨，只读、零改动）：3.0 s 处 `sid` 1 → 2 → 1 三次读数恰为各轨的 cue 正文 `VTT1 line` / `VTT2 line` / `VTT1 line`，无元数据 → **文本级不漏**。上游的复现条件是 MKV 内嵌 VTT 并在轨间切换（38-RESEARCH Q8，CLAIMED）——本探针正是在内嵌两轨样本上做了 1 → 2 → 1 的切换。
- **结论表该行**：「外挂 + 内嵌文本级干净（VERIFIED · 本机 pin bundle FFmpeg 8.1.3）；样式级待阶段末真实窗口人工项」。CI 六腿 UNVERIFIED（未推送）。
- **与编排者预实测一致**（内嵌三条读数恰为各轨 cue 正文、无元数据），**不标「命中候选」**。
- **局限**：样式级（`::cue` 着色、字体）`sub-text` 看不见，本计划不下结论——`vo=null` 下没有任何渲染，`embedded_vtt.mkv` 里的 `::cue(.t1)` / `::cue(.t2)` 样式是给真实窗口检查用的（`fixtures/subtitles/README.md`）。

## P6 / P7 结论（任务 3，提交 `e99337a`）

四行证据原文（本机 pin bundle FFmpeg 8.1.3 = VERIFIED；CI 六腿 = UNVERIFIED）：

```text
SUBI-PROBE {"schema":"subi-guard-1","probe":"p6-raw","value":"auto","os":"windows"}
SUBI-PROBE {"schema":"subi-guard-1","probe":"p6-player","value":"auto","os":"windows"}
SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-first","t":1.0,"subText":"First line","expectedContains":"First line","os":"windows"}
SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-final","t":2.5,"subText":"Final line","expectedContains":"Final line","os":"windows"}
```

**P6（#18286 默认 SDR 路径）**：`target-colorspace-hint` 在裸 `Mpv.create(options: {'vo': 'null', 'ao': 'null'})` 读回 **`auto`**，在 `Player(options: {'vo': 'null', 'ao': 'null'})` 也读回 **`auto`**——两边都是 mpv 0.42.0 自己的默认值，本库从不设置该选项（源码侧守卫：门 11，手写 `packages/*/lib/**` 零处引用，只有 `generated/catalog.dart:4087` / `generated/options.dart:5607` 命中【VERIFIED · 本轮 `git grep`】）。守卫以 `expect(value, 'auto', reason: 'resync with the mpv default if an mpv upgrade flips it; this library never sets it')` 断言具体值，mpv 升级翻转默认时在这里变红。

- **默认值的依据**【VERIFIED · 本轮读到】：`native/mpv/video/out/vo_gpu_next.c:262` 选项表 `{"target-colorspace-hint", OPT_CHOICE(target_hint, {"auto", -1}, {"no", 0}, {"yes", 1})}`；`:275` `.target_hint = -1`；手册 `native/mpv/DOCS/man/options.rst:7406-7415`「`--target-colorspace-hint=<auto|yes|no>` … (Default: `auto`)」。
- **libmpv 下的事实**【VERIFIED · 本轮读到】：`native/mpv/video/out/vo_gpu_next.c:1495-1501`——注释「libmpv: the target's color space is fixed by the API user; there is no swapchain to hint, so render like an SDR target unless target-* options say otherwise」与 `bool target_hint = !p->libmpv && (...)`：在 libmpv 下该提示**从不应用**（目标色域由 API 用户固定）。对本库而言，这个选项的取值没有运行期效果；守卫钉的是「mpv 默认、本库不碰」。
- **勘误说明**：计划 / 调研原写默认 `no`（38-RESEARCH Q8 与探针总表，当时是零真机运行的源码级判断）；本机真实 bundle 首次运行读回 `auto`，与源码、手册一致——红的原因是预期值写错，不是环境或上游变了。编排者以 `e59a85a` 勘误（可否决），判据意图不变。
- `target-colorspace-hint-mode` **没有读**，不在结论内。
- Player 侧的读数在首次（红）运行里没有读到——`expect` 在裸 `Mpv.create` 那一处就失败了；`p6-player` 行来自裁定授权的重跑。

**P7（#18532 / #18856 零时长事件）**：自写外挂 `zero_marker.ass`（`[Events]` 里零时长标记 `Dialogue: 0,0:00:00.00,0:00:00.00,Default,,0,0,0,,` + `0:00:00.50 → 0:00:01.50 First line` + `0:00:02.00 → 0:00:03.00 Final line`）：暂停态精确 seek 到 1.0 s 的 `sub-text` 含 `First line`，2.5 s 含 `Final line`——零时长标记没有丢掉首句。守卫的 `reason:` 写明「FFmpeg 9 的 `assdec.c` 零时长事件会丢首句（#18532 / #18856）；REL 升级 FFmpeg 时这里变红 = 守卫生效，先查 FFmpeg 版本再查本库」。CI 六腿用的是发行版 `-dev` 库（PATTERNS F5），版本 UNVERIFIED——某条腿上变红时结论表该腿写「守卫红（FFmpeg 版本待查）」而不是放宽判据。

**零掩盖 / 零依赖**：三份测试文件零分析器抑制注释、零延时等待（门 3 / 7 / 10 exit 0）；`dart_test.yaml` / `pubspec.yaml` / `analysis_options.yaml` 相对 37d7f15 零改动（门 12 exit 0；样本完整性只用字节数 + 结构魔数，sha256 由 38-01 的 `sha256sum` 留证）；本计划的三次提交不含 `test/fixtures/` 下的任何文件（逐提交 `--name-only` 核对）。

## 影响面留痕与上游状态复核（ROUT-06；编排者在派发前实跑并写进提示词，执行器原样粘贴——执行器自己不跑 MCP、不跑 `gh`）

### A. 上游状态复核（编排者 2026-12-28 23:26:51 +0800 经 `gh` 通过本地代理）

- **PR #18911**（修 #18676）：state OPEN，mergeable MERGEABLE，head `1fb4296ae6e5925e40aabb30e9b3f179e50a3a26`，1 file changed，+16/−0，mergedAt null，updatedAt 2026-12-27T07:30:33Z → **未合并**；按严格补丁阶梯**不携带**（计划禁令 4）。
- **相关 issue** 同时重读：#18676 OPEN（0 comments）、#15172 OPEN（5）、#18286 OPEN（7）、#18532 OPEN（2）、#18856 OPEN（1）——没有一个关闭，也没有哪个带来改变本计划的上游新修复。

### B. 影响面留痕（code-review-graph `get_impact_radius_tool`；图谱建于 `c915ed0` = HEAD；changed_files = 本计划的三个新文件）

```text
{"status":"ok","summary":"Showing 0 of 0 impacted files (best-first).","changed_files":["packages/mpv_kit/test/pgs_seek_probe_test.dart","packages/mpv_kit/test/sub_webvtt_probe_test.dart","packages/mpv_kit/test/sub_regression_guard_test.dart"],"changed_file_count":3,"changed_files_omitted":0,"unmatched_files":["packages/mpv_kit/test/pgs_seek_probe_test.dart","packages/mpv_kit/test/sub_webvtt_probe_test.dart","packages/mpv_kit/test/sub_regression_guard_test.dart"],"unmatched_files_total":3,"unmatched_files_truncated":false,"impacted_files":[],"impacted_file_count":0,"impacted_files_omitted":0,"total_impacted":0,"truncated":false,"resolution":"all","unresolved_call_sites":0,"confidence":"target not indexed: no node matching 'pgs_seek_probe_test.dart', so this 0 is not evidence that none exist"}
```

解读（编排者，原样转述、不扩展）：三个文件在派发时还不存在，所以没有任何东西索引它们，工具报告零受影响文件——那个「0」说的是索引，不是「零影响」的证明；本计划关于影响面自己的证据是它的 `files_modified`（只有三个新测试文件）加上门 11 / 门 12（手写 `lib/` 零处引用 `target-colorspace-hint`；三个配置文件相对 37d7f15 零改动）。测试文件是叶子节点；每条 CI 腿都保持 UNVERIFIED，直到用户的推送裁定（计划 38-06）。

## Mimosa 提交钩子的结论

- 执行器的 Write / Edit、三次 `gsd-tools query commit`（正常 `git commit`，钩子照常运行，没有 `--no-verify`）以及全部 Bash 命令都**没有被 Mimosa 拦截**，也没有收到 `scanner_enobufs` 之类的「结论不完整」提示。
- Mimosa 对执行器这三次提交的判定对执行器**不可见**（提交命令的输出里只有 gsd-tools 的一条配置键警告 `quick_branch_template`，没有任何扫描结论行）。
- 结论如实记为：**执行器侧「未被拦截、无可见的不完整结论」；Mimosa 对这三次提交的判定不可见——本 SUMMARY 不据此宣称项目安全。**

## 进程清理（ROUT-05 规则 4）

三次真实 bundle 运行（门 2、门 6、门 9 的授权重跑）与门 9 的红运行，前后 `tasklist | grep -i -E 'dartvm|dart\.exe'` 的 PID 级 `comm -13` 差集**全部为空**：第一段会话 17 → 17；续跑那段 19 → 19（机器上的常驻数在两次会话之间由 17 变成 19，属于 IDE / 宿主的 MCP 服务，不属于本任务，一个都没有动）。红运行也没有留下残留进程。只在本计划的测试失败 / 挂起后才会用、且本次没有用到的清理命令（PID 级，按本计划的测试文件名过滤）：`Get-CimInstance Win32_Process -Filter "Name='dartvm.exe' OR Name='dart.exe'" | Where-Object { $_.CommandLine -match 'pgs_seek_probe_test|sub_webvtt_probe_test|sub_regression_guard_test' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }`。

## Decisions Made

- **P3**：`expect` 只钉前提（完整性、样本被接受、顺播对照 2.0、第一次 reload 订阅后的初始推送为 null），四个读数只记录；`sub-reload` 的完成信号按计划用订阅先行的 `observeProperty('sub-start')`，实现成一个小类 `_SubStartWatch`（取走初始推送；`restored` = 初始推送之后的第一个非 null 值；10 秒有界；两种结果都写进证据行的 `restored` 键）。实测这种写法可用——第一份运行期证据。
- **P3 样本完整性**：逐段走 `PG` + 大端 PTS / DTS / 类型 / 长度，`expect` 钉字节数、段数、类型计数、PTS 集合（90 kHz → ms）与「消费字节数 = 文件大小」；DTS 全 0 只记录（`dtsAllZero`），不作失败条件。
- **P5**：只记录；`exact` / `metadataLeaked` 由读到的 `sub-text` 算出，不 `expect`。
- **任务 3 门禁红 → 停下呈报**（不重跑、不改判据、不提交）；编排者勘误 `e59a85a`（P6 预期值 `no` → `auto`，依据如上，可否决）并授权重跑一次 → 全绿 → 提交 `e99337a`。执行器自己没有重跑过任何门禁。
- 其余均按计划原样执行；三次真实 bundle 门禁的结果：任务 1 首次绿、任务 2 首次绿、任务 3 首次红 + 编排者授权的一次重跑绿。

## Deviations from Plan

**编排者指令的偏差（派发 objective 明确要求，记录在案）**——只跳过 execute-plan.md 的记账步骤，其余一步未跳：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 1 | 编排者指令 | **不更新 STATE.md / ROADMAP.md / REQUIREMENTS.md**（跳过 `roadmap update-plan-progress`、`state.advance-plan` / `update-progress` / `record-metric` / `add-decision` / `record-session`、`update_requirements`）——编排者在 wave 结束后统一写 | 无；由编排者完成 |
| 2 | 编排者指令 | **不做记账提交、SUMMARY 写完不提交**（跳过 execute-plan.md 的最终 metadata commit） | 无；本文件以未跟踪形式留在 `.planning/phases/38-subi/` |

**编排者勘误与授权（停点呈报之后，记录在案；判据意图不变）**：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 3 | **编排者勘误 `e59a85a`（可否决）** | P6 守卫的预期值 **`no` → `auto`**：原位改 4 个文件 7 行、行数不变（38-03-PLAN.md 的 :22 / :240 / :269、38-RESEARCH.md 的 :359 / :538、38-PATTERNS.md 的 :441、ROADMAP.md 的 :863），门禁命令一条未动（`verify plan-structure` 复查为 valid）。依据：`native/mpv/video/out/vo_gpu_next.c:262` 选项表（auto = -1、no = 0、yes = 1）、`:275` 的 `.target_hint = -1`；`native/mpv/DOCS/man/options.rst:7406-7415` 末尾「(Default: auto)」；本机真实 bundle 读回 `auto`（`evidence/guard-verify9.txt`）；新事实 `vo_gpu_next.c:1495-1501`——libmpv 下该提示从不应用。判据仍是断言具体值 + `reason:`，禁令 1 不放宽 | 执行器据此把两处 `expect(…, 'no', …)` 改为 `'auto'`（`_p6Reason` 原样保留）、测试名改为 `defaults to auto (the mpv default)`；P7、样本、tag、三个配置文件都没动；提交 `e99337a` |
| 4 | **编排者授权的门 9 重跑一次** | 原因同上（计划 :249 命令整条原样重跑，输出存 `evidence/guard-verify9b.txt`），随后门 10（:252，文件变了）也重跑 | 重跑绿：exit 0、`All tests passed!`、无 `~N`、4 行 `subi-guard-1`、`p6-raw` 与 `p6-player` 都是 `auto`；执行器自己没有重跑过任何门禁 |

**执行器在计划字面之外做的实现决定（判据与样本都没动）**：

| # | 类别 | 内容 | 验证 |
|---|---|---|---|
| 5 | 实现决定（任务 2） | 内嵌子探针切换 `sid` 后的等待谓词写成 `t.type == MpvTrackType.sub && t.id == N && t.selected`；计划字面 `t.id == 1 && t.selected` 在 `embedded_vtt.mkv` 上会被始终选中的音频轨 tid 1 立刻满足、读到切换前的旧值 | 门 6 exit 0；三行内嵌读数各为其轨正文 |
| 6 | 实现决定 | 任务 1 / 2 的 Player options 用 `{'vo': 'null', 'ao': 'null', 'keep-open-pause': 'no'}`（ROUT-05 规则 2 已钉死的规避；两份探针都不到达 EOF，对读数没有影响）；任务 3 按计划字面用 `{'vo': 'null', 'ao': 'null'}` | 三次真实 bundle 门禁 |
| 7 | 实现决定（证据行键） | 计划键之外多记：`restored`（reload / reload-again 行，两种结果都写）、`subTextLines`（seek 行的反证）、`t` / `subText` / `expectedContains`（P7 行）；内嵌行的 `sid` 放在 `t` 之后 | 证据行原文见上 |
| 8 | 实现决定（任务 1） | 订阅先行等待实现为 `_SubStartWatch` 小类：`restored` 定义为「初始推送之后的第一个非 null 值」（第二半若 `startBefore` 非 null 也能正确等到之后的值或超时后直读） | 两次 `restored: true` |
| 9 | 门禁前自检 | 每份文件在跑门禁之前先过 `dart format --output=none --set-exit-if-changed` 与 `dart analyze --fatal-infos`：任务 2 的 analyze 在**任何门禁运行之前**报出 4 个执行器自己写出来的编译 / lint 问题（`Future<void> f() => until(...)` 把 `until<T>` 推成 `void`；`use_null_aware_elements`），当场修掉；格式器布局用 Write / Edit 手工套用 | 没有一条门禁因为重跑而变绿 |
| 10 | 工具说明 | 本会话没有 gsd-run 启动器：Step 0 的 `git.base-branch --is-protected` 走五个名字的正则回退（`feat/mpv-master-upgrade` → 不受保护）；跨阶段缺陷账本 `gsd_run windows append` 同样不可用——本计划没有 stub / 跳过的测试 / 未跑的门，无需登记 | — |

**Rule 1–3 自动修复**：门禁运行中没有。唯一一处代码错误（第 9 条）是门禁前的自检 analyze 报出来的，在任何门禁运行之前就已修掉。

**Total deviations:** 2 项编排者指令 + 2 项编排者勘误 / 授权 + 6 项执行器记录在案的决定 / 说明（没有一项由执行器改了判据或样本；判据的唯一一次改动是编排者的勘误 `e59a85a`）。
**Impact on plan:** 三个任务、全部门禁与验收项都按计划完成；任务 3 的判据勘误与一次重跑都由编排者裁定授权。

## Issues Encountered

- **任务 3 首次门禁红**：P6 裸 `Mpv.create` 读到 `auto`，计划当时钉的是 `no`。停下呈报（四段格式）→ 编排者勘误 `e59a85a` + 授权重跑一次 → 绿。红运行与绿运行都没有留下残留进程（PID 差集为空）。
- **调研的 P6 预期值有误**（零真机运行的源码级判断写成 `no`，实为 `auto`）：已由编排者在四个文档里原位勘误；本 SUMMARY 的 P6 小节按勘误后的判据记录，并写明勘误来源。
- **Mimosa 判定对执行器不可见**（见上节）——按路由 Skill 规则如实记录，不宣称项目安全。
- **本机 Git Bash 的 `grep` 实为 `ugrep` 包装**：全文一律用 `command grep`；排除 / 包含按计划用 git pathspec。
- **Bash 输出编码**：一次把 `sed` 输出接 `cut -c` 截断了多字节字符，整段输出被按 GBK 解码成乱码（只是显示问题，哈希与文件内容不受影响）；此后不再对含中文的输出做字节级截断。
- **工作树里有不属于本计划的未跟踪项**（执行器没有碰、也不在任何提交里）：`native/mpv/.mimosa/`、`packages/mpv_kit/lib/src/player/.claude/`、宿主的 `.claude/` / `.mimosa/` / `CLAUDE.md` / `.mcp.json` 等。提交范围以显式文件清单 + 与计划 `files_modified` 的集合比对为准。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **38-05 的输入**：P3 = **命中**，停点 (a) 候选 / 配方呈报——「每次 seek 后 `sub-reload`」两半在本机 pin bundle 上都成立（第二半是第一份证据），不带未合并的 PR #18911，样本 DTS 全 0 的局限写明；P5 = 外挂 + 内嵌文本级干净，样式级留阶段末真实窗口人工项；P6 / P7 = 守卫绿（P6 钉的是 mpv 0.42.0 的真实默认 `auto`，经勘误 `e59a85a`），#18286 仍只做默认路径回归确认、不作为待修缺陷。
- **Phase 39 的输入**：`sub-reload` 能恢复当前档期但不是一劳永逸——任何「seek 后重载」类的 Dart 侧便利都必须在**每一次** seek 之后重载；单轨重载 tid 复用，判断重载完成要靠 `sub-start` 这类属性变化，不能靠 tid 或 `track-list`。
- **未验证 / 遗留**：CI 六条 Dart 腿（推送归 38-06 的 U-B 裁定；P7 守卫在发行版 FFmpeg 上的读数尤其要分开记）；P5 的样式级（真实窗口人工项）；`target-colorspace-hint-mode` 未读；Mimosa 对执行器提交的判定不可见。
- 无 stub、无跳过的测试、无未跑的 `<automated>` 门（12 条全部实跑；门 9 另有一次授权重跑）。
- **威胁面扫描**：没有新增安全相关面——三个文件全在测试侧，唯一的外部输入是已入库、已复核的只读样本（`sub.sup` 经 `sub-add`、`embedded_vtt.mkv` 经 `embeddedFixture()`），都在计划的威胁模型边界内；无 Threat Flags。

## Self-Check: PASSED

- 文件在盘：`packages/mpv_kit/test/pgs_seek_probe_test.dart`、`packages/mpv_kit/test/sub_webvtt_probe_test.dart`、`packages/mpv_kit/test/sub_regression_guard_test.dart` 全部 FOUND。
- 提交是 HEAD 的祖先：`f46616f`、`de1de73`、`e99337a` 全部 FOUND（`git merge-base --is-ancestor`）。
- 三个提交的文件清单与计划 `files_modified` 逐项相同；不含 `test/fixtures/`、`packages/*/lib/`、`native/`、`.github/`、三个配置文件、`.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、证据文件（`git show --name-only` + 路径过滤为空）。
- `.planning/STATE.md` / `ROADMAP.md` / `REQUIREMENTS.md` 在工作树里没有执行器的改动。

---
*Phase: 38-subi*
*Completed: 2026-12-29*
