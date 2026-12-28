---
phase: 38-subi
plan: 01
subsystem: testing
tags: [subtitles, dart-format, protected-surface, golden, channel-suite, patch-drift, check-patches, mimosa, pgs, sup, mkv, fixtures, subi]

requires:
  - phase: 37-rout-gsd-skill
    provides: "项目内路由 Skill（mpv-kit-task-router）：门 1 停点 (c)、门 2 通用形式、安全与合规路由、ROUT-06 影响面留痕规则"
provides:
  - "SUBI-01：两份保护面文件（core/mpv.dart、video_controller.dart）的独立纯格式化提交 42a061a（恰两份文件；PROOF 零语义；golden 13 套 rc=0；通道套件 +107 全过）"
  - "SUBI-08：tools/check_patches.sh 的 diff -r 排除本地未跟踪目录 .mimosa 并配理由注释（提交 47acce0），本地 PATCH-DRIFT 由红转绿：PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7"
  - "SUBI-07：合成 PGS 样本 test/fixtures/pgs/sub.sup（1,683 B，sha256 f621317a…）与三个合成内嵌字幕 MKV（embedded_ass / embedded_srt / embedded_vtt）+ 两份 README 入库（提交 ca4bb57）"
affects: [SUBI, phase-38-onward, 38-02, 38-03, 38-05, 38-06, REL, roadmap, requirements]

actuals:
  tokens: 2786       # chars/4 over the realized diff（五个文本文件的 unified diff 11,147 字符；四个二进制样本 308,898 B 不按文本计）。计划估 84,000 覆盖的是规划、影响面查询与证据整理；执行器的实际落盘 diff 很小。
  tasks: 3
  commits: 3         # MEASURED: git rev-list --count ded7e412c696ea6120168e342df25dad9a2c0b25..HEAD（42a061a / 47acce0 / ca4bb57）
  plan_head_before: ded7e412c696ea6120168e342df25dad9a2c0b25
  plan_head_after: ca4bb578255e5d9b3e655759213e519f1fd1620e

tech-stack:
  added: []
  patterns:
    - "保护面纯格式化的证明方式：先 --output=none 预检（改前红、改后绿）→ PROOF-A / PROOF-B（去全部空白 / 尾逗号后 cmp + 逗号计数）→ numstat 钉住改动规模 → golden 先重建再运行 + 冻结清单 + 通道套件 → 恰含两文件的 style 提交；git diff -w 不能证明纯格式化（Pitfall 1）"
    - "门禁脚本改动先跑红再改、改后跑绿，两份原始输出都留证（门 2 通用形式）；排除项必须配脚本规矩要求的理由注释"
    - "二进制 fixture 入库的最小约定（PATTERNS §3.8）：只复制复核过的产物、不手写二进制；sha256 + 字节数 + 与源文件 cmp 三重钉住；README 记来源 / 审查日期 / 规格 / 局限；.gitattributes 为 * -text 所以逐字节入库"
    - "三次提交都用 gsd-tools query commit --files <显式清单>；提交后用「与计划 files_modified 集合逐项相同」复核提交范围"

key-files:
  created:
    - packages/mpv_kit/test/fixtures/pgs/sub.sup（二进制，1,683 B）
    - packages/mpv_kit/test/fixtures/pgs/README.md
    - packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv（二进制，102,783 B）
    - packages/mpv_kit/test/fixtures/subtitles/embedded_srt.mkv（二进制，102,154 B）
    - packages/mpv_kit/test/fixtures/subtitles/embedded_vtt.mkv（二进制，102,278 B）
    - packages/mpv_kit/test/fixtures/subtitles/README.md
  modified:
    - packages/mpv_kit/lib/src/core/mpv.dart（纯 dart format 落盘：4 个 hunk，7 增 6 删，两处尾逗号一增一减，逗号总数 368 不变）
    - packages/mpv_kit_video/lib/src/video_controller.dart（纯 dart format 落盘：2 个 hunk，3 增 3 删，两处折行变化）
    - tools/check_patches.sh（第 14 行清单句改写；第 73-74 行注释后新增三行理由；diff -r 行追加 --exclude=.mimosa）

key-decisions:
  - "两份保护面文件只由 dart format 落盘、零手改；落盘前后 PROOF-A / PROOF-B 各退出 0 两次，numstat 恰为 7/6 与 3/3，与规划期实测一致——没有触发门 1 停点 (c)"
  - "golden 照路线图规定先重建（build_all.bat，13 个 BUILT、BUILD_DONE rc=0）再运行；现存 exe 本就不早于任何 .cc 源（verify 第 5 条落盘前即为绿），重建只是例行保证"
  - "Tracer 反馈门（任务 1 为 type=tracer；非自动模式、human_verify_mode=end-of-phase、verify 只含 automated）按第 3 行处置：提交后重跑第 1/2/3/5/7/8/9/10/11 条全部退出 0，不设检查点；未重跑第 4 条（计划规定它只在提交前有意义、提交后由第 11 条取代）与第 6 条（重建，本任务刚做过且第 5 条证明 exe 现时）"
  - "SUBI-08 的红运行原样输出为 Only in /d/mpv_kit/native/mpv: .mimosa（diff 打印脚本传入的绝对路径；计划里的 native/mpv: .mimosa 是同一行的简写），唯一的差异就是 .mimosa 目录，符合「改前一次红」的预期"
  - "三平台 CI 复验（flutter-plugin.yml）因未推送没有跑，如实记「因环境没跑（未推送）」，由 38-06 的阻塞检查点交用户决定（U-B）；本 SUMMARY 没有任何 CI 腿被写成通过"
  - "Mimosa 提交钩子：执行器的三次提交都没有被拦截，也没有收到 scanner_enobufs 之类的「结论不完整」提示；但 Mimosa 对执行器自己提交的判定对执行器不可见（仓库内可见的 hook-status 记录全部属于编排者会话）——因此只记「未被拦截、无可见结论」，不宣称项目安全"
  - "执行器没有写 STATE.md / ROADMAP.md / REQUIREMENTS.md、没有做记账提交、SUMMARY 写完不提交——这些归编排者（派发 objective 的明确指令，与 Phase 37 / 37-01 同一安排）"

patterns-established:
  - "Phase 38 起每个计划的任务都按路由 Skill 先定「路由」行、再过门 1 / 门 2 / 安全合规 / 测试卫生，再动手；执行器不跑 MCP、不跑 gh，影响面结果由编排者写进提示词、执行器原样粘进 SUMMARY"
  - "任何门禁为红即停下汇报、不重跑直到绿；验证结论区分「测过且通过」与「因环境没跑」"
  - "证据文件只写 .planning/phases/38-subi/evidence/（不入库）；提交范围以计划 files_modified 为准逐项核对"

requirements-completed: [SUBI-01, SUBI-07, SUBI-08]

coverage:
  - id: D1
    description: "SUBI-01：两份保护面文件以恰含两文件的 style 提交纯格式化落地（PROOF 零语义、numstat 7/6 与 3/3、golden 13 套 rc=0 + 冻结清单 15 行 OK、通道套件 +107 全过）；三平台 CI 腿因未推送未跑"
    requirement: SUBI-01
    verification:
      - kind: other
        ref: "dart format --output=none --set-exit-if-changed（改前 exit 1 / 改后 exit 0）| PROOF-A exit 0 ×2 | PROOF-B exit 0 ×2（逗号 368=368）| git diff --numstat 7/6 与 3/3 | git show --numstat 42a061a 7/6 与 3/3、--name-only 恰两文件"
        status: pass
      - kind: other
        ref: "build_all.bat BUILD_DONE rc=0（13 BUILT）| run_all.sh 13 行 rc=0 + ALL rc=0 | sha256sum -c golden-freeze-29.sha256 15 行 OK | flutter analyze --fatal-infos && flutter test（mpv_kit_video）+107 All tests passed!"
        status: pass
      - kind: e2e
        ref: "三平台通道套件 CI（.github/workflows/flutter-plugin.yml，ubuntu-24.04 / windows-2025 / macos-15）——因环境没跑（未推送）；待 38-06 任务 1 用户裁定推送后由编排者派发"
        status: unknown
    human_judgment: false
  - id: D2
    description: "SUBI-08：tools/check_patches.sh 的 diff -r 含 --exclude=.mimosa 并配理由注释（第 14 行清单句同步）；改前一次红、改后一次绿留证；.gitignore 未改；仓库零 .mimosa 跟踪文件"
    requirement: SUBI-08
    verification:
      - kind: other
        ref: "grep -c -- '--exclude=.mimosa' = 1 | 三句注释 grep 各命中 | bash -n exit 0 | 改前 CHECK-PATCHES FAIL + Only in …/native/mpv: .mimosa（rc=1）→ 改后 PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7（rc=0）| git ls-files 零 mimosa | .gitignore 相对 37d7f15 零改动"
        status: pass
    human_judgment: false
  - id: D3
    description: "SUBI-07：合成 PGS 样本 sub.sup（1,683 B，sha256 f621317a…）与三个合成内嵌字幕 MKV（102,783 / 102,154 / 102,278 B）入库，全部与编排者复核 / 实测过的源文件逐字节相同；两份 README 记录来源、规格、sha256、再生命令与局限；生成脚本、ffmpeg 二进制、源字幕文本都不在仓库"
    requirement: SUBI-07
    verification:
      - kind: other
        ref: "test -f ×5 | cmp ×4 全部 exit 0 | wc -c 1683 / 102783 / 102154 / 102278 | sha256sum 四个值逐字相符 | README 锚点 10 + 13 项全命中 | git ls-files '*make-sup.py*' 为空 | git ls-files '*.exe' '*.dll' 为空 | gsd-tools verify key-links all_verified:true（4/4）| git show --stat 四行 Bin 0 -> …、--name-only 恰 6 文件"
        status: pass
    human_judgment: false

duration: 19min
completed: 2026-12-28
status: complete
---

# Phase 38 Plan 01: SUBI 纯格式化 + 补丁门禁本地可用 + 字幕样本入库 Summary

**两份保护面文件以恰含两文件的 `style` 提交纯格式化落地（PROOF 零语义、golden 13 套 rc=0、通道套件 +107 全过），`check_patches.sh` 排除本地 `.mimosa` 后 PATCH-DRIFT 由红转绿，合成 PGS 样本与三个内嵌字幕 MKV 以 sha256 钉住入库；三平台 CI 腿因未推送未跑。**

## Performance

- **Duration:** 约 19 min（任务执行 16 min：2026-12-28T13:17:54Z → 13:34:04Z；余下为 SUMMARY 写作）
- **Started:** 2026-12-28T13:17:54Z（21:17:54 +0800）
- **Completed:** 2026-12-28T13:36Z（21:36 +0800；最后一次提交 ca4bb57 落在 13:32Z）
- **Tasks:** 3 / 3
- **Files modified:** 9（修改 3：`mpv.dart`、`video_controller.dart`、`check_patches.sh`；新建 6：`sub.sup` + 两份 README + 三个 MKV）——与计划 `files_modified` 九个路径逐项相同

## Accomplishments

- **SUBI-01**：`dart format` 落盘 `packages/mpv_kit/lib/src/core/mpv.dart`（4 个 hunk：新增 1 个空行、`onSourceError;` 一行缩进变化、`bindings.requestLogMessages(...)` 一行拆四行并在 `minLevel.toNativeUtf8(allocator: a)` 后加尾逗号、`_addIfOpen(` 四行并一行并删尾逗号；逗号总数 368 → 368）与 `packages/mpv_kit_video/lib/src/video_controller.dart`（2 个 hunk：`:218-219` 条件折行并一行、`:228` 的 `details: 'textureId: …'` 一行拆两行）；提交 `42a061a` 恰含这两份文件，numstat 7/6 与 3/3。
- **SUBI-01 本地门禁全绿**：golden 重建 13 个 `video_renderer_*.exe` 全部 `BUILT`、`BUILD_DONE rc=0`；`run_all.sh` 13 行 `rc=0` + `ALL rc=0`；`golden-freeze-29.sha256` 15 行 OK；`mpv_kit_video` 通道套件 `No issues found!` + `+107: All tests passed!`。三平台 CI 腿：因环境没跑（未推送）。
- **SUBI-08**：`tools/check_patches.sh` 第 75 行的 `diff -r` 追加 `--exclude=.mimosa`，第 14 行清单句与第 73 行起的理由注释同步（脚本自带规矩：新增排除项必须配理由注释）；改前一次红（`Only in /d/mpv_kit/native/mpv: .mimosa` + `CHECK-PATCHES FAIL`）、改后一次绿（`PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`）；提交 `47acce0`。
- **SUBI-07**：`packages/mpv_kit/test/fixtures/pgs/sub.sup`（1,683 B，sha256 `f621317a…`，与编排者复核过的 `.planning/tmp/p38/sub.sup` `cmp` 逐字节相同）与 `packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv` / `embedded_srt.mkv` / `embedded_vtt.mkv`（102,783 / 102,154 / 102,278 B，sha256 `cab38ae4…` / `03104e92…` / `350ca768…`，与编排者实测过的源文件 `cmp` 逐字节相同）入库，附两份英文 README（来源 / 审查日期 / 规格 / sha256 / 再生命令 / 局限 / 合规声明）；提交 `ca4bb57` 恰 6 个文件。本任务未运行任何脚本、未运行 ffmpeg、未加 pub 依赖。

## Task Commits

Each task was committed atomically:

1. **Task 1: Tracer — SUBI-01 两份保护面文件独立纯格式化提交** - `42a061a`（style）
2. **Task 2: SUBI-08 `tools/check_patches.sh` 加 `--exclude=.mimosa`** - `47acce0`（fix(tools)）
3. **Task 3: SUBI-07 合成 PGS 样本与三个内嵌字幕 MKV 建入库** - `ca4bb57`（test(mpv_kit)）

**Plan metadata:** 无——按派发 objective，SUMMARY 与 STATE.md / ROADMAP.md / REQUIREMENTS.md 的记账提交归编排者（执行器不提交 SUMMARY，见「与计划的偏差」）。

三次提交的原始信息（`git log --oneline ded7e41..HEAD`）：

```text
ca4bb57 test(mpv_kit): 入库合成字幕样本（PGS sub.sup 与三个内嵌 MKV）与来源说明（SUBI-07）
47acce0 fix(tools): check_patches.sh 排除本地 Mimosa 钩子目录 .mimosa（SUBI-08，不改门禁语义）
42a061a style(packages): 纯格式化——dart format core/mpv.dart 与 video_controller.dart（SUBI-01，零语义改动，含 mpv.dart 两处尾逗号增删）
```

提交范围复核：`git log --name-only --format= ded7e41..HEAD | sort -u` 的 9 个路径与计划 frontmatter `files_modified` 的 9 个路径**逐项相同**（`diff` 为空）；不含 `.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、证据文件、`make-sup.py`、任何 `.exe` / `.dll`、源字幕文本。三次提交都走了正常的 `git commit`（钩子照常运行，没有 `--no-verify`），提交后逐一核对无文件删除。

## Files Created/Modified

- `packages/mpv_kit/lib/src/core/mpv.dart` - `dart format` 落盘结果（零语义改动；两处尾逗号一增一减）
- `packages/mpv_kit_video/lib/src/video_controller.dart` - `dart format` 落盘结果（零语义改动；两处折行变化）
- `tools/check_patches.sh` - PATCH-DRIFT 门禁脚本：`diff -r` 新增 `--exclude=.mimosa`（只多排除一个未跟踪目录，不改门禁语义）并配理由注释
- `packages/mpv_kit/test/fixtures/pgs/sub.sup` - 合成 PGS 位图字幕样本（1,683 B，24 段；38-03 P3 探针的输入）
- `packages/mpv_kit/test/fixtures/pgs/README.md` - 样本来源、规格、DTS 全 0 的局限与合规说明
- `packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv` / `embedded_srt.mkv` / `embedded_vtt.mkv` - 内嵌 ASS / SRT / 两条 WebVTT 轨的合成 MKV（10 s，160x90；38-02 P1 内嵌变体与 38-03 P5 内嵌 VTT 探针的输入）
- `packages/mpv_kit/test/fixtures/subtitles/README.md` - 三个 MKV 的规格、sha256、生成命令、已实测行为、来源与局限

本地证据（不入库，`.planning/phases/38-subi/evidence/`，共 9 个文件）：`patch-drift-red.txt`、`patch-drift-green.txt`（计划点名）、`golden-build.txt`、`golden-run_all.txt`、`golden-freeze-29-check.txt`、`channel-suite.txt`（任务 1 各门禁原始输出）、`golden-run_all-tracer-rerun.txt`、`golden-freeze-29-check-tracer-rerun.txt`、`channel-suite-tracer-rerun.txt`（tracer 反馈门重跑的原始输出）。

## 影响面留痕（ROUT-06；编排者在任务 1 落盘前实跑并写进执行提示词，执行器原样粘贴——执行器自己不跑 MCP、不跑 `gh`）

### A. 影响面查询重跑（code-review-graph `get_impact_radius_tool`；repo_root `D:/mpv_kit`；参数 changed_files = 两份保护面文件，max_depth=1，detail_level=compact；HEAD `ded7e41`）

```text
{"status":"ok","summary":"Showing 5 of 5 impacted files (best-first).","changed_files":["packages/mpv_kit/lib/src/core/mpv.dart","packages/mpv_kit_video/lib/src/video_controller.dart"],"changed_file_count":2,"changed_files_omitted":0,"unmatched_files":[],"unmatched_files_total":0,"unmatched_files_truncated":false,"impacted_files":["packages/mpv_kit/lib/src/player/player.dart","packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart","packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart","packages/mpv_kit_video/test/video_controller_test.dart","packages/mpv_kit_video/lib/src/anime4k/anime4k.dart"],"impacted_file_count":5,"impacted_files_omitted":0,"total_impacted":5,"truncated":false,"resolution":"all","unresolved_call_sites":1189,"context_savings":{"estimated":true,"saved_tokens":17775,"saved_percent":99},"_graph":{"updated_at":"2026-12-28T18:30:50","age_seconds":9503,"built_at_sha":"b96c70d6aca104039f3616fb736a01e29fec7dda","built_on_branch":"feat/mpv-master-upgrade","head_sha":"ded7e412c696ea6120168e342df25dad9a2c0b25","head_matches_build":false}}
```

图谱现时性（编排者核对）：图谱构建于 `b96c70d`；其后到 HEAD `ded7e41` 共 5 个提交，
`git diff --stat b96c70d..HEAD -- packages/ native/ tools/ .github/ example/` 输出为空
（全部是 `.planning/` 文档提交），所以该结果对产品代码是现时的。与计划「影响面留痕」小节里
规划期（HEAD `616bf10`）的原文逐项相同：同样 5 个受影响文件、`unmatched_files: []`、
`unresolved_call_sites: 1189`。

### B. 上游状态复核（`gh` 经代理 `http://127.0.0.1:7897`；仓库 mpv-player/mpv）

| 对象 | state | isDraft | reviewDecision | changedFiles | mergedAt | closingIssuesReferences | updatedAt | title |
|---|---|---|---|---|---|---|---|---|
| PR #19054 | OPEN | false | ""（无） | 4 | null | #19050（仅此一个） | 2026-12-27T19:30:02Z | dec_sub: keep packets of visible subtitles for redecoding |
| PR #19057 | OPEN | false | ""（无） | 1 | null | #19053 | 2026-12-27T19:03:37Z | dec_sub: don't sort an empty list of lines |
| PR #18911 | OPEN | false | ""（无） | 1 | null | #18676 | 2026-12-27T07:30:33Z | demux_lavf: seek SUP files to a complete display set |
| PR #18991 | MERGED | false | ""（无） | 1 | 2026-12-14T21:43:28Z | （无） | 2026-12-14T21:43:32Z | sub/packer: use pool for packaged images |
| issue #19022 | OPEN | — | — | — | — | — | 2026-12-20T22:30:46Z | Embedded ASS subtitle events disappear when changing sub-ass-override during paused playback (libmpv 0.42.0) |

结论：与计划前提一致——#19054 只关联 #19050、不修 #19022；#19057 / #18911 两条修复 PR 均未合并；
严格补丁阶梯（未合并的上游 PR 不携带）的前提不变。

## SUBI-01 证据（任务 1，提交 `42a061a`）

环境：Dart SDK 3.14.3（stable）on windows_x64（`dart format` 3.1.14，与计划假设的格式器版本相同）；全部命令在仓库根的 Git Bash 里原样运行（单行）。

**预检（verify 第 1 条，落盘前）**——两份 `Changed` + `Formatted 2 files (2 changed)`，退出 1：

```text
Changed packages/mpv_kit/lib/src/core/mpv.dart
Changed packages/mpv_kit_video/lib/src/video_controller.dart
Formatted 2 files (2 changed) in 0.07 seconds.
precheck-exit=1
```

**PROOF 落盘前的 4 个退出码 + 落盘**：

```text
=== PROOF-A (BEFORE format) === PROOF-A-exit=0
=== PROOF-B (BEFORE format) === PROOF-B-exit=0
commas current=368 formatter=368
=== step 4: dart format（只对这两个路径）===
Formatted packages/mpv_kit/lib/src/core/mpv.dart
Formatted packages/mpv_kit_video/lib/src/video_controller.dart
Formatted 2 files (2 changed) in 0.07 seconds.
format-exit=0
```

**落盘后复跑 verify 第 1–5 条**：

```text
=== verify#1 (AFTER format) ===
Formatted 2 files (0 changed) in 0.06 seconds.
verify1-exit=0
=== verify#2 PROOF-A (AFTER) === PROOF-A-exit=0
=== verify#3 PROOF-B (AFTER) === PROOF-B-exit=0
commas after=368
=== verify#4 numstat (BEFORE commit) ===
7	6	packages/mpv_kit/lib/src/core/mpv.dart
3	3	packages/mpv_kit_video/lib/src/video_controller.dart
verify4-exit=0
=== verify#5 exe-not-older-than-cc (BEFORE rebuild) === verify5-exit=0
```

PROOF-A / PROOF-B 落盘前后的四个退出码：**0 / 0 / 0 / 0**；`mpv.dart` 逗号总数 368 不变。

原始 diff（`git diff`，提交前）——逐行只有空白 / 尾逗号变化，与计划描述的 4 + 2 个 hunk 逐一对应：

```diff
--- a/packages/mpv_kit/lib/src/core/mpv.dart
+++ b/packages/mpv_kit/lib/src/core/mpv.dart
@@ -155,6 +155,7 @@ final class Mpv {
   final _observers = <int, StreamController<Object?>>{};
+
   /// Invoked when a registered stream source's open/read/seek/close throws.
@@ -162,7 +163,7 @@ final class Mpv {
   void Function(String operation, Object error, StackTrace stackTrace)?
-      onSourceError;
+  onSourceError;
@@ -951,7 +952,10 @@ final class Mpv {
       (a) => _check(
-        bindings.requestLogMessages(handle, minLevel.toNativeUtf8(allocator: a)),
+        bindings.requestLogMessages(
+          handle,
+          minLevel.toNativeUtf8(allocator: a),
+        ),
         'request_log_messages($minLevel)',
@@ -1160,10 +1164,7 @@ final class Mpv {
   /// Adds [value] to [observer] unless teardown already closed it.
-  static void _addIfOpen(
-    StreamController<Object?>? observer,
-    Object? value,
-  ) {
+  static void _addIfOpen(StreamController<Object?>? observer, Object? value) {
     if (observer != null && !observer.isClosed) observer.add(value);
--- a/packages/mpv_kit_video/lib/src/video_controller.dart
+++ b/packages/mpv_kit_video/lib/src/video_controller.dart
@@ -215,8 +215,7 @@ final class MpvVideoController {
           backendName is! String ||
-          (!_gpuWireNames.contains(backendName) &&
-              backendName != 'software') ||
+          (!_gpuWireNames.contains(backendName) && backendName != 'software') ||
           (reason != null && reason is! String)) {
@@ -225,7 +224,8 @@ final class MpvVideoController {
           message: 'malformed create result',
-          details: 'textureId: ${textureId.runtimeType}, '
+          details:
+              'textureId: ${textureId.runtimeType}, '
               'backend: ${backendName.runtimeType}, '
               'reason: ${reason.runtimeType}',
```

**golden 本地门禁（先重建再运行）**——verify 第 6 条重建（`build_all.bat`，MSVC `/W4 /WX`，13 个 `video_renderer_*.exe`）：

```text
BUILT golden_sw
BUILT golden_vk
BUILT golden_vk_fallback
BUILT golden_vk_retire_twice
BUILT golden_sw_retire_twice
BUILT sw_hold_front_test
BUILT api_test
BUILT affinity_test
BUILT chain_test
BUILT linux_chain_test
BUILT bind_test
BUILT swap_test
BUILT fault_test
BUILD_DONE rc=0
verify6-exit=0 (cmd rc=0)
BUILT lines: 13  FAILED/errorC2/errorLNK lines: 0
=== verify#5 (AFTER rebuild) === verify5-exit=0
```

verify 第 7 条运行（`run_all.sh`，13 行 `rc=0` + 末行 `ALL rc=0`）：

```text
sw_hold_front_test rc=0   [sw-hold-retired-front-rapid-resize] acquire index=0 48x27 frame=3|HOLD ok scenarios=3|
affinity_test rc=0 AFFINITY ok sw|AFFINITY ok vk|
api_test rc=0 API vk scenarios ok|GOLDEN ok scenarios=10|
golden_sw rc=0 GOLDEN ok scenarios=12|
golden_vk rc=0 GOLDEN timing-info scenario=vk-gpu-timeout wait-ms=1000 backoff-ms=100 retry-ms=1100|GOLDEN ok scenarios=8|
golden_vk_fallback rc=0 GOLDEN ok scenarios=1|
golden_vk_retire_twice rc=0 GOLDEN ok scenarios=1|
golden_sw_retire_twice rc=0 GOLDEN ok scenarios=1|
chain_test rc=0 GOLDEN ok scenarios=5|
linux_chain_test rc=0 GOLDEN ok scenarios=10|LINUX-CHAIN ok|
bind_test rc=0 BIND ok|
swap_test rc=0 SWAP ok scenarios=10|
fault_test rc=0 GOLDEN ok scenarios=8|
ALL rc=0
verify7-exit=0 (run_all rc=0; rc=0 lines=13)
```

verify 第 8 条核对冻结清单（`golden-freeze-29.sha256`，15 行 OK）：

```text
native/tests/renderer_harness.h: OK
native/tests/video_renderer_golden_sw.cc: OK
native/tests/video_renderer_golden_vk.cc: OK
native/tests/video_renderer_golden_vk_fallback.cc: OK
native/tests/video_renderer_golden_vk_retire_twice.cc: OK
native/tests/video_renderer_golden_sw_retire_twice.cc: OK
native/tests/golden/sw.txt: OK
native/tests/golden/vk.txt: OK
native/tests/golden/vk_fallback.txt: OK
native/tests/golden/vk_retire_twice.txt: OK
native/tests/golden/sw_retire_twice.txt: OK
native/tests/golden/chain.txt: OK
native/tests/golden/linux_chain.txt: OK
native/tests/golden/api_override.txt: OK
native/tests/golden/fault.txt: OK
verify8-exit=0 OK-lines=15 FAILED-lines=0
```

**通道套件（33-01 先例，verify 第 9 条）**——输出末 5 行：

```text
00:14 +105: D:/mpv_kit/packages/mpv_kit_video/test/controller_channel_test.dart: create lease lifecycle (controlled reply) dispose past the bound: the lease wait is discarded and reported
LEASE-PROBE {"schema":"lease-exit-1","exit":"discard-and-report","outstanding":0,"os":"windows"}
00:24 +106: D:/mpv_kit/packages/mpv_kit_video/test/controller_channel_test.dart: create lease lifecycle (controlled reply) a create landing inside the dispose-hook drain window fails typed and rolls back (review MD-02)
LEASE-PROBE {"schema":"lease-exit-1","exit":"drain-window","outstanding":0,"os":"windows"}
00:24 +107: All tests passed!
verify9-exit=0 (rc=0)
（分析器：No issues found! (ran in 5.8s)）
```

**提交后复核（verify 第 10、11 条）**：

```text
=== verify#10 subject ===
style(packages): 纯格式化——dart format core/mpv.dart 与 video_controller.dart（SUBI-01，零语义改动，含 mpv.dart 两处尾逗号增删）
verify10-exit=0
=== verify#11 (by sha 42a061a65bacea801cd6f4ea4b66788e679d0557) ===
7	6	packages/mpv_kit/lib/src/core/mpv.dart
3	3	packages/mpv_kit_video/lib/src/video_controller.dart
verify11-exit=0
--- name-only ---
packages/mpv_kit/lib/src/core/mpv.dart
packages/mpv_kit_video/lib/src/video_controller.dart
post-commit deletion check: deletions=[]
git status --porcelain -- packages/mpv_kit/lib native packages/mpv_kit_video/src native/tests ':(exclude,glob)**/.mimosa/**' ':(exclude,glob)**/.claude/**' → 0 行
```

**Tracer 反馈门（提交后重跑）**：verify 第 1 / 2 / 3 / 5 / 7 / 8 / 9 / 10 / 11 条全部退出 0（第 7 条再次 13 行 `rc=0` + `ALL rc=0`；第 8 条再次 15 行 OK；第 9 条再次 `00:24 +107: All tests passed!`）。未重跑第 4 条（计划规定它只在提交前有意义，提交后由第 11 条取代）与第 6 条（重建；本任务刚重建过且第 5 条证明 exe 不早于任何 `.cc` 源）。`⚡ Tracer verified end-to-end — expanding`。

**三平台 CI 腿**：`flutter-plugin.yml`（ubuntu-24.04 / windows-2025 / macos-15）——**因环境没跑（未推送）**；本计划没有任何 CI 腿被写成通过，该项保持 MISSING，由 38-06 的阻塞检查点交用户决定（U-B）。

## SUBI-08 证据（任务 2，提交 `47acce0`）

**改前一次红**（`bash tools/check_patches.sh`，经本地代理；证据 `evidence/patch-drift-red.txt`）：

```text
CHECK-PATCHES: cloning mpv (blobless) ...
CHECK-PATCHES: base b0841e8c4d156b8403dc1876c4cbd9011eb583f3
CHECK-PATCHES: applied 7 patches
Only in /d/mpv_kit/native/mpv: .mimosa
CHECK-PATCHES FAIL: native/mpv differs from base(0.42.0) + patches
CHECK-PATCHES FAIL: base b0841e8c4d156b8403dc1876c4cbd9011eb583f3, 7 patches applied
red-rc=1
```

（`diff` 打印的是脚本传入的绝对路径；计划写的 `Only in native/mpv: .mimosa` 是同一行的简写。clone 与 7 个补丁的应用都成功，唯一的差异就是 `.mimosa` 目录——与 F11 / Pitfall 8 的预期一致。）

**改后一次绿**（证据 `evidence/patch-drift-green.txt`）：

```text
CHECK-PATCHES: cloning mpv (blobless) ...
CHECK-PATCHES: base b0841e8c4d156b8403dc1876c4cbd9011eb583f3
CHECK-PATCHES: applied 7 patches
PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7
v4-exit=0 (script rc=0)
```

**改动**（`git diff 37d7f15 -- tools/check_patches.sh`；用 Read 工具核对过，只有这三处；文件保持 LF、零 CR 字节）：

```diff
-# Exclusions: only .git and .gitignore. Anything else that would need
+# Exclusions: .git, .gitignore and .mimosa (see the diff -r line). Anything else
@@ -72,7 +72,10 @@
 # its own upstream .gitignore state committed as part of vendoring).
-if ! diff -r --exclude=.git --exclude=.gitignore "$tmp/mpv" "$root/native/mpv"; then
+# .mimosa is an untracked local hook-state directory generated by the host's
+# Mimosa plugin (git ls-files has no .mimosa entry), so excluding it cannot
+# hide drift in any committed file. CI checkouts never contain it.
+if ! diff -r --exclude=.git --exclude=.gitignore --exclude=.mimosa "$tmp/mpv" "$root/native/mpv"; then
```

**其余门禁**：verify 第 1 条 `grep -c` = 1（exit 0）；第 2 条三句注释各命中（exit 0）；第 3 条 `bash -n` exit 0；第 5 条 `git ls-files` 含 mimosa 的路径数 0（exit 0）；第 6 条 `.gitignore` 相对 37d7f15 零改动（exit 0）。提交 `--name-only` 恰为 `tools/check_patches.sh`（5 增 2 删）。

## SUBI-07 证据（任务 3，提交 `ca4bb57`）

**本任务未运行 ffmpeg**，也未运行任何脚本（只做了「复制 + 写说明」）。**`sub.sup`**：

```text
f621317ad8c2eb1a1a9be243e987a64df83c46c93d83b0a06b57969b48b98832 *packages/mpv_kit/test/fixtures/pgs/sub.sup
wc -c: 1683      cmp .planning/tmp/p38/sub.sup packages/mpv_kit/test/fixtures/pgs/sub.sup → exit 0
```

**三个 MKV**（`sha256sum` / `wc -c` / `cmp` 退出码）：

```text
cab38ae48c8a04b5b5f8430c42fd77f40635363330f5b7c8aec89452d9a44605 *packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv   102783 B   cmp exit 0
03104e92c1965b2b076718bf74e1ad9077b511a5e45e32070850cc57db6b7c12 *packages/mpv_kit/test/fixtures/subtitles/embedded_srt.mkv   102154 B   cmp exit 0
350ca768b5f47f6788ef38385bec85f2a0528c4a92cef35cea2e385378de032a *packages/mpv_kit/test/fixtures/subtitles/embedded_vtt.mkv   102278 B   cmp exit 0
```

**`git show --stat --format= HEAD -- packages/mpv_kit/test/fixtures/`**：

```text
 packages/mpv_kit/test/fixtures/pgs/README.md       |  44 +++++++++++
 packages/mpv_kit/test/fixtures/pgs/sub.sup         | Bin 0 -> 1683 bytes
 packages/mpv_kit/test/fixtures/subtitles/README.md |  86 +++++++++++++++++++++
 .../packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv       | Bin 0 -> 102783 bytes
 .../packages/mpv_kit/test/fixtures/subtitles/embedded_srt.mkv       | Bin 0 -> 102154 bytes
 .../packages/mpv_kit/test/fixtures/subtitles/embedded_vtt.mkv       | Bin 0 -> 102278 bytes
 6 files changed, 130 insertions(+)
```

**其余门禁**：verify 第 1 / 2 / 7 条存在性全部 exit 0；第 5 条 README 十个锚点（sha256、`18676`、`DTS`、`1,683`、`make-sup.py`、`2-6` / `8-12` / `14-18`、`2026-12-28`、`pgs_seek_probe_test`）全命中；第 10 条 README 十三个锚点（三个 sha256、三个字节数、`19022`、`15172`、`n8.1.4`、`LGPL`、`2026-12-28`、`sub_redecode_probe_test`、`sub_webvtt_probe_test`）全命中；第 6 条 `git ls-files -- '*make-sup.py*'` 无输出；第 11 条 `git ls-files -- '*.exe' '*.dll'` 无输出。两份 README 为 ASCII（UTF-8 子集）、无 BOM、LF、44 / 86 行（计划 artifacts 的 `min_lines: 15`）。

**`verify key-links`**（提交后运行）：`all_verified: true`，`verified: 4 / total: 4`（`tools/check_patches.sh` → `native/patches/UPSTREAM.md`；`pgs/README.md` → `pgs_seek_probe_test.dart`；`subtitles/README.md` → `sub_redecode_probe_test.dart` 与 `sub_webvtt_probe_test.dart`；四条都是 "Pattern found in source"）。`packages/mpv_kit/pubspec.yaml` 相对 37d7f15 零改动。

## Mimosa 提交钩子的结论

- 三次提交都是经 `gsd-tools query commit … --files …` 的正常 `git commit`（钩子照常运行，没有 `--no-verify`）；执行器的 `dart format`、两次 Edit、两次 Write、三次提交以及全部 Bash 命令都**没有被 Mimosa 拦截**，也没有收到 `scanner_enobufs` 之类的「结论不完整」提示。
- 仓库 `.git/hooks/pre-commit` 是 code-review-graph 的钩子（`code-review-graph update` + `detect-changes --brief`，`|| true` 不阻断），不是 Mimosa；Mimosa 的门禁是宿主层的 PreToolUse 钩子。
- 仓库内可见的 Mimosa `hook-status` 记录（`.mimosa/hook-status/`、`packages/*/.mimosa/`、`native/mpv/.mimosa/` 等）全部属于编排者会话 `sess_1bdc21ab…`；最新一条（`2026-12-28T13:16:49Z`，编排者对记忆文件的一次 Edit）为 `outcome: clear / coverage: complete / findingCount: 0 / hostState: hook_complete`——它早于执行器的三次提交，**不是**对这三次提交的判定。全部 status / state JSON 里 `scanner_enobufs` 出现 0 次。
- 结论如实记为：**执行器侧「未被拦截、无可见的不完整结论」；Mimosa 对这三次提交的判定对执行器不可见——本 SUMMARY 不据此宣称项目安全。**

## Decisions Made

- 两份保护面文件只由 `dart format` 落盘、零手改；PROOF-A / PROOF-B 与 numstat 都与规划期实测一致，没有触发门 1 停点 (c)。
- golden 照路线图规定先重建再运行；现存 exe（编排者 2026-12-28 重建）本就不早于任何 `.cc` 源，重建是例行保证而非修复。
- Tracer 反馈门按「提交后重跑 verify」处置并全部通过，详见 SUBI-01 证据小节。
- SUBI-08 的红运行输出为 `Only in /d/mpv_kit/native/mpv: .mimosa`（绝对路径形式），判定为计划所述的预期红。
- 三平台 CI 腿如实记「因环境没跑（未推送）」；Mimosa 结论按「不可见」如实记录。
- 其余均按计划原样执行。

## Deviations from Plan

**编排者指令的偏差（派发 objective 明确要求，记录在案）**——只跳过 execute-plan.md 的记账步骤，其余一步未跳：

| # | 偏差 | 内容 | 影响 |
|---|---|---|---|
| 1 | 编排者指令 | **不更新 STATE.md / ROADMAP.md / REQUIREMENTS.md**（跳过 `roadmap update-plan-progress`、`state.advance-plan` / `update-progress` / `record-metric` / `add-decision` / `record-session`、`update_requirements`）——计划的 `<prohibitions>` 禁止触碰它们，编排者在 wave 结束后统一写 | 无；由编排者完成 |
| 2 | 编排者指令 | **不做记账提交、SUMMARY 写完不提交**（跳过 execute-plan.md 的最终 metadata commit）——SUMMARY 与跟踪文件由编排者一起提交 | 无；本文件以未跟踪形式留在 `.planning/phases/38-subi/` |

**Rule 1–3 自动修复**：无。计划按原样执行，三次提交的命令与信息都与计划步骤逐字相同；三次提交的文件集合与计划 `files_modified` 逐项相同。

**Total deviations:** 2（均为编排者指令，非执行器自行处置）。
**Impact on plan:** 无——三个任务、全部门禁与验收项都按计划完成。

## Issues Encountered

- **工作树里有不属于本计划的已跟踪文件改动**（执行器没有碰、也不在任何提交里）：`.planning/ROADMAP.md`、`.planning/STATE.md`、`.planning/state.json`（编排者的记账改动），以及宿主在会话期间自动改写的 `.claude/state/*.jsonl` / `last-session-id.json`（`example/`、`packages/mpv_kit/`、`packages/mpv_kit_libs/`、`packages/mpv_kit_video/` 下）。计划任务 1 的状态检查用 `:(exclude,glob)**/.claude/**` 排除了宿主目录，实测输出 0 行；提交范围以显式文件清单 + 与计划 `files_modified` 的集合比对为准。
- **本机 Git Bash 的 `grep` 实为 `ugrep`**：以 `/` 开头的模式会被当成选项（`grep '/lib/'` 报 `invalid option -/`，带斜杠的正则也可能被误解析）。一次提交范围的 grep 扫描因此输出为空；已改用「与计划 `files_modified` 九个路径逐项比对（`diff` 为空）」复核，结论不受影响。提请后续执行者注意：带斜杠的模式用 `-F -e` 或先落到文件再比对。
- **Mimosa 判定对执行器不可见**（见上节）——按路由 Skill 规则如实记录，不宣称项目安全。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **38-02（SUBI-02 探针）可直接开始**：`test/fixtures/subtitles/embedded_ass.mkv` / `embedded_srt.mkv` 已入库，P1 的内嵌变体（E-A / E-S / R / R2）不需要 ffmpeg；编排者预实测结论（内嵌轨上 #19022 命中、`sub-reload` 报错、7.5 s 后 0 行属正常）已写进 `subtitles/README.md` 供探针对照。
- **38-03（SUBI-07 P3 / SUBI-04 P5）**：`test/fixtures/pgs/sub.sup` 已入库；`sup` demuxer 是否接受 DTS 全 0 的样本仍 UNVERIFIED（U6），由 P3 钉死——P3 若证明 demuxer 拒收，结论表 #18676 行写「样本不被接受、未覆盖」而不是换样本。`embedded_vtt.mkv` 供 P5 的内嵌 VTT 变体。
- **38-05 / 38-06**：阶段末「白名单外零 diff」门禁（基线 37d7f15）在本计划范围内的 `lib/` 改动只有两份纯格式化文件；PATCH-DRIFT 现在可以在本机真实运行（`--exclude=.mimosa`）。
- **未验证 / 遗留**：三平台 CI 腿（SUBI-01 的 CI 复验）因未推送未跑，等 38-06 任务 1 的 U-B 裁定；`.mimosa/` 目录的清理归 REL-13（本计划未动 `.gitignore`）。
- 无 stub、无跳过的测试、无未跑的 `<automated>` 门（唯一占位是计划自带的 `<MISSING>` CI 腿）。

## Self-Check: PASSED

2026-12-28T13:36:32Z 实测：

- 10 个文件在盘：`[ -f ]` 全部 FOUND——修改的 3 个（`mpv.dart`、`video_controller.dart`、`check_patches.sh`）、新建的 6 个（`sub.sup`、两份 README、三个 MKV）、本 SUMMARY。
- 3 个提交都是 HEAD 的祖先：`git merge-base --is-ancestor` 对 `42a061a65bacea801cd6f4ea4b66788e679d0557`、`47acce0ed76feab47383d28a0349bacca590c24a`、`ca4bb578255e5d9b3e655759213e519f1fd1620e` 全部 FOUND。
- 执行器没有触碰跟踪文件：`.planning/STATE.md`、`.planning/state.json`（mtime 21:05:49 +0800）、`.planning/ROADMAP.md`（21:12:09）、`.planning/REQUIREMENTS.md`（00:13:35）的修改时间都早于执行器开工时间 21:17:54 +0800；本 SUMMARY 以未跟踪形式留在 `.planning/phases/38-subi/`（未提交，按派发 objective 归编排者）。
- 提交范围与计划 `files_modified` 九个路径逐项相同；无文件删除；保护面状态检查 0 行。

---
*Phase: 38-subi*
*Completed: 2026-12-28*
