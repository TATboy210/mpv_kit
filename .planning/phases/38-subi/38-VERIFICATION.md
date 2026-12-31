---
phase: 38-subi
verified: 2026-12-31T10:42:39Z
status: human_needed
score: 35/36 must-haves verified
covered_files:
  - ".github/workflows/native-verify.yml"
  - ".planning/phases/38-subi/38-01-PLAN.md"
  - ".planning/phases/38-subi/38-01-SUMMARY.md"
  - ".planning/phases/38-subi/38-02-PLAN.md"
  - ".planning/phases/38-subi/38-02-SUMMARY.md"
  - ".planning/phases/38-subi/38-03-PLAN.md"
  - ".planning/phases/38-subi/38-03-SUMMARY.md"
  - ".planning/phases/38-subi/38-04-PLAN.md"
  - ".planning/phases/38-subi/38-04-SUMMARY.md"
  - ".planning/phases/38-subi/38-05-PLAN.md"
  - ".planning/phases/38-subi/38-05-SUMMARY.md"
  - ".planning/phases/38-subi/38-06-PLAN.md"
  - ".planning/phases/38-subi/38-06-SUMMARY.md"
  - ".planning/phases/38-subi/38-CONCLUSIONS.md"
  - ".planning/phases/38-subi/38-SECURITY.md"
  - "packages/mpv_kit/lib/src/core/mpv.dart"
  - "packages/mpv_kit/test/fixtures/mem_probe_cell.dart"
  - "packages/mpv_kit/test/fixtures/pgs/README.md"
  - "packages/mpv_kit/test/fixtures/pgs/sub.sup"
  - "packages/mpv_kit/test/fixtures/subtitle_probe.dart"
  - "packages/mpv_kit/test/fixtures/subtitles/README.md"
  - "packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv"
  - "packages/mpv_kit/test/fixtures/subtitles/embedded_srt.mkv"
  - "packages/mpv_kit/test/fixtures/subtitles/embedded_vtt.mkv"
  - "packages/mpv_kit/test/pgs_seek_probe_test.dart"
  - "packages/mpv_kit/test/sub_probe_precondition_test.dart"
  - "packages/mpv_kit/test/sub_redecode_probe_test.dart"
  - "packages/mpv_kit/test/sub_regression_guard_test.dart"
  - "packages/mpv_kit/test/sub_reload_probe_test.dart"
  - "packages/mpv_kit/test/sub_webvtt_probe_test.dart"
  - "packages/mpv_kit_video/lib/src/video_controller.dart"
  - "tools/check_patches.sh"
  - "tools/sub_lines_probe.c"
covered_digest: "v4:sha256:cdbdd8121a928eb961409fcada1c8abb719dbf35f4ac57ffe1343cc9bdc957fa"
behavior_unverified: 1
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: "35/36 must-haves verified"
  previous_verified: "2026-12-31T10:16:20Z"
  delta_commit: "94f1b1b"
  gaps_closed: []
  gaps_remaining: []
  regressions: []
  resolved_observations:
    - "F6（第 4 轮绿腿计数 16 → 15）"
    - "F7 / U5（run 级结论由推导改为观测）"
    - "F9（安全审计范围补到 a054c06）"
    - "U6（第 4 轮 Linux 腿日志归档；FFmpeg 版本更正为 6.1）"
    - "U7（第 2–4 轮 Intel 腿原始日志归档）"
behavior_unverified_items:
  - truth: "38-02 零掩盖（条款 c）：缺库且 MPV_KIT_REQUIRE_LIBMPV=1 时测试失败而不是跳过"
    test: "在一个 MPV_KIT_LIBMPV_PATH 指向不存在路径（或删掉 bundle lib）的环境里，设 MPV_KIT_REQUIRE_LIBMPV=1 后跑 packages/mpv_kit/test/sub_probe_precondition_test.dart（或任一探针 / 守卫文件）"
    expected: "realBundleRequired() 在 MpvLibraryNotFound 分支上抛 StateError（'libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not be loaded'），dart test 以非零退出码失败；同一环境下不设该变量时整组 skip 且 dart test 仍退出 0（对照组）"
    why_human: "代码与接线都在（subtitle_probe.dart:25-38 抛 StateError；native-verify.yml 的 linux / macos / windows 三条 Dart 测试步骤已加 MPV_KIT_REQUIRE_LIBMPV: '1'，提交 d294bd1），但这条路径从未被执行过：本机 pin bundle 始终能加载 libmpv（走 return null 分支），而第 4 轮 CI 的 head 56ee9be 早于 d294bd1——三轮 CI 腿都是「设了变量但库加载成功」，throw 分支零覆盖。grep 只能证明符号存在与 env 已注入，无法证明「缺库时真的失败而不是跳过」。用户 2026-12-31 裁定不单独跑轮，绿路径由下一次 CI 验证。"
human_verification:
  - test: "真实窗口（带 vo 的 GUI 播放）下检查 ASS 特效字幕的保真度：播一份含 \\blur / \\be / 渐变 / 边框等特效的外挂 .ass，逐条对照脚本作者预期的画面"
    expected: "特效与无特效字幕在真实窗口里一致渲染；本阶段所有探针都在 vo=null 下跑，只拿到属性值（sub-text / sub-start），没有任何一条自动化证据覆盖画面"
    why_human: "vo=null 不渲染；自动化只能读属性，画面保真度只能人看。fixtures/subtitles/README.md:79-81 明写「vo=null shows no rendering, so nothing here verifies styling」"
  - test: "真实窗口下检查 embedded_vtt.mkv 两条内嵌 WebVTT 轨的 ::cue 样式级表现：切 sid 1（T1，::cue(.t1) 黄色衬线）与 sid 2（T2，::cue(.t2) 青色等宽），看颜色 / 字体是否按 STYLE 块生效，以及 NOTE / STYLE 块与 cue id 是否漏进画面"
    expected: "颜色与字体按 ::cue 生效；画面只有 cue 正文，没有元数据。P5 只在文本级核实过（5 行 exact:true / metadataLeaked:false）"
    why_human: "sub-text 是纯文本属性，读不到样式；38-03 计划与 38-CONCLUSIONS.md 的 #15172 行都把样式级标为「阶段末真实窗口人工项」"
  - test: "真实窗口下检查重模糊 ASS（\\blur）的观感，以及文档配方里 sub-blur / sub-gauss 旋钮若被 App 打开时的可见副作用"
    expected: "模糊观感符合预期；旋钮的可见副作用可接受（裁定 ⑦：旋钮只进文档配方、不进 Player 默认值，副作用表要交人判断）"
    why_human: "P8 只在 160x90 headless 载体上量了进程级 Working Set / Private Bytes 量级（mem-blur.txt 44 行），没有任何画面证据；真实尺寸与观感都未测"
  - test: "真实窗口下确认 #18676 的现象与配方：播外挂 PGS sub.sup，暂停后拖动到字幕档期内（4.0 s）→ 画面上当前字幕是否消失；再执行一次 sub-reload → 是否恢复；再拖到别处（14.5 s）→ 是否又消失；再 sub-reload → 是否恢复"
    expected: "与 P3 的属性级读数一致（seek 读空 / reload 恢复 / reseek 读空 / reload-again 恢复）。P3 读的是 sub-start（get_times，sd_lavc.c:613），不是画面"
    why_human: "位图字幕没有文本，sub-text 恒空；探针只能读 sub-start / sub-end，画面是否真的不显示只能人看"
  - test: "真实窗口下确认 #19022 内嵌变体的命中与 Dart 规避的观感：播内嵌 ASS / SRT 轨（embedded_ass.mkv / embedded_srt.mkv），暂停在 3.0 s，改 sub-ass-override → 同屏 3 行是否只剩 1 行；再轻推 seek（3.01 → 3.0）或同位置单次 seek → 3 行是否回来"
    expected: "与 P1 的属性级读数一致（E-A / E-S before:3 → after:1 hit:true；R / R2 afterRecover:3）。这条观感决定 Phase 40 的样式应用策略（SUBY-03）"
    why_human: "P1 在 vo=null 下用 subTextLines() 数行，行数回来了不等于画面正确；规避配方（只写变化项、重建字幕轨的选项先写）的可见效果要人确认"
  - test: "人工复核 11 条判断层禁令中「执行器行为面」无法从仓库观察的部分（清单见正文「Prohibitions（must-NOT）判定」小节的 ⚠️ 行）"
    expected: "确认执行器在执行期没有运行 gh / curl / code-review-graph / Mimosa、没有运行 ffmpeg / ffprobe、没有自行 push 或派发工作流、没有自行编辑 ROADMAP.md / REQUIREMENTS.md / STATE.md、没有对 PotPlayer 二进制做逆向"
    why_human: "这些禁令断言的是「某个 agent 当时没做某事」，仓库里不留可观察痕迹；git 只能证明结果（分支未变、零 tag、零宿主文件提交、样本未改写），不能证明过程。本轮验证是自治运行，LLM 判定不具权威性，按 ADR-550 D4 标 unverified-prohibition — human review recommended"
  - test: "（⚠️ PRESENT_BEHAVIOR_UNVERIFIED 真理 T-02-4 条款 c）在一个 MPV_KIT_LIBMPV_PATH 指向不存在路径的环境里，设 MPV_KIT_REQUIRE_LIBMPV=1 后跑任一探针 / 守卫文件；并做一次不设该变量的对照"
    expected: "设了变量 → realBundleRequired() 抛 StateError、dart test 非零退出；不设变量 → 整组 skip 且 dart test 仍退出 0（这正是覆盖审计缺口 G1 要堵的「静默跳过」）。当前状态下这条不变量零执行覆盖"
    why_human: "代码存在且已接线（subtitle_probe.dart:25-38 + native-verify.yml 三条 Dart 步骤的 MPV_KIT_REQUIRE_LIBMPV: '1'，提交 d294bd1），但从未被执行：本机 libmpv 恒可加载、第 4 轮 CI 的 head 56ee9be 早于 d294bd1。符号存在 + env 注入 ≠ 「缺库时真的失败而不是跳过」。用户 2026-12-31 裁定不单独跑轮 → 记为「已修、未由 CI 验证」"
---

# Phase 38: SUBI 社区字幕问题验证与根治 — Verification Report

**Phase Goal:** 社区报告的每一个字幕问题都在真实 v0.42.0 bundle 上先验证、命中才修：每项有「命中 / 不复现 + 证据 + file:line」结论，处置按严格补丁阶梯执行并留证；第一个落地的改动是两份保护面文件的独立纯格式化提交，先于任何 `lib/` 功能改动。本阶段的探针结论直接决定 Phase 39 的 `reloadSubtitle` 形态与 Phase 40 的样式应用策略。

**Verified:** 2026-12-31T10:42:39Z
**Status:** human_needed
**Re-verification:** Yes — 增量复核（delta re-verification）：基线 = 本文件初验版（`verified: 2026-12-31T10:16:20Z`，`status: human_needed`，35/36）；本轮只复核提交 `94f1b1b` 改动的三份文档（`38-CONCLUSIONS.md` / `38-SECURITY.md` / `ROADMAP.md`），未重跑任何探针、门禁或扫描器

## 验证范围与方法（ disclosed adaptation ）

本轮按编排者派发边界执行：**只写本报告，不提交，不修改任何其它文件**；不运行 `gh`、不运行 ffmpeg / ffprobe、不运行真实 bundle 的 `dart test` / `dart run`。执行的只读检查：

- `git`（提交形状、文件清单、守护门、numstat、对象级比对）
- `dart format --output=none --set-exit-if-changed`（两份保护面文件，退出 0，未改动文件）
- `dart analyze --fatal-infos`（`packages/mpv_kit`，`No issues found!`，exit 0）
- `gsd-tools query verify.artifacts` / `verify.key-links` / `verification.fingerprint`
- 直接读取本机归档的**原始运行输出**（`.planning/phases/38-subi/evidence/*`）与**原始 CI 作业日志**（`.planning/tmp/p38/ci-watch{2,3,4}/log*.txt`），与 `38-CONCLUSIONS.md` / 各 SUMMARY 的引用逐字比对

**未做的事（重要）**：没有在本进程重跑任何真实 bundle 探针。因此本报告对「探针运行期结果」的判定依据是**我直接读到的原始日志与 CI 作业日志**，不是执行器叙述；这一点在「未验证 / 无法验证」小节单列。

---

## 增量复核（delta re-verification，2026-12-31）

**基线与范围**：基线是本文件初验版（`verified: 2026-12-31T10:16:20Z`，`status: human_needed`，35/36）。此后仓库**只有提交 `94f1b1b`**（`docs(38-subi): 验证器指出的三处记录修正…`，2026-12-31 18:27 +0800），且只改三份规划文档：`38-CONCLUSIONS.md`（+5/−3）、`38-SECURITY.md`（+16/−1）、`ROADMAP.md`（+1/−1）——`git show --numstat 94f1b1b` 与 `--stat` 汇总 `3 files changed, 22 insertions(+), 5 deletions(-)` 一致。本轮 HEAD = `94f1b1b`，分支仍是 `feat/mpv-master-upgrade`，远端 head 仍是 `d294bd1`（`git rev-list --left-right --count origin/feat/mpv-master-upgrade...HEAD` = `0 5`）。**没有任何实现文件改动**（见下指纹对照）。

**本轮实际执行的只读检查**（边界：不运行 `gh` / ffmpeg / ffprobe / 真实 bundle 的 `dart test` / `dart run`；只写本文件，不提交、不改其它文件）：

- `git`：`show --stat` / 全量 `show` diff / `rev-list` / `diff --name-only` / `ls-files` / `log` / `tag` / `rev-parse` / `rev-list --left-right --count`
- `node`（只读解析本机保存的原始快照）：`.planning/tmp/p38/ci-intel/run-*.json`、`ci-intel/jobs-*.json`、`ci-intel.txt`、`ci-watch*/run-*.txt`、`.planning/phases/38-subi/evidence/ci-runs*.txt`
- `grep` / `sed`：三份文档与日志的只读核对
- `gsd-tools query verification.fingerprint`（两次，见下）

**初验跑过、本轮未重跑的检查**：`dart format --output=none --set-exit-if-changed`、`dart analyze --fatal-infos`、`gsd-tools query verify.artifacts` / `verify.key-links`、`tools/check_patches.sh` 实跑、真实 bundle 探针 / 守卫 / mem cell。理由：覆盖输入（19 个实现文件 + 12 份 PLAN/SUMMARY）的指纹与初验**逐字相同**（见下），即这些检查的对象字节未变；本轮只复核文档层修正。

**四处修正的判定**

| # | 修正（编排者编号） | 本报告对应观察 | 判定 | 证据（本轮独立复核） |
|---|---|---|---|---|
| 1 | 第 4 轮计数「除 Intel 腿外 16 条全绿」→「16 条腿里 15 条绿」 | F6 | ✓ 接受（括号歧义已由 `5065772` 消除） | `evidence/ci-runs-round4.txt` 17 行 = 13 条 `native-verify.yml/` job 腿（12 green + Intel failed）+ 3 条 `CHANNEL-SUITE`（green）+ 1 条 `SUBLINES-PROBE exit=1` 记录行；`grep -c 'conclusion=green'` = **15**；`ci-intel/jobs-52928217507.json` 共 **13** 个 job（12 `completed/success` + `macos (macos-15-intel, true)` `completed/failure`）；`ROADMAP.md:875` 同步改为「16 条腿里 15 条绿」 |
| 2 | run 级结论改为实测 + 第 2–4 轮 Intel 腿日志归档 | F7 / U5 / U7 | ✓ 接受 | `ci-intel/run-52928217507.json` = `"status":"completed","conclusion":"success"`（`headSha 56ee9be`）；`run-52920857502.json` / `run-52925929781.json` = `completed/failure`；`ci-intel.txt` 末行 `18:05:16 iter=99 pending=0 52920857502=[completed failure] 52925929781=[completed failure] 52928217507=[completed success]`；另五个快照 `ci-watch/run-52370763709.txt`（`failure`）、`ci-watch/run-52370771033.txt`（`failure`）、`ci-watch2/run-52920862264.txt`（`success`）、`ci-watch3/run-52925934458.txt`（`success`）、`ci-watch4/run-52928222332.txt`（`success`）→ 文档里 8 个 run 级结论全部与保存的快照一致。三条 Intel 日志均含 `##[error]The `brew link` step did not complete successfully` 与 `The formula built, but is not symlinked into /usr/local`；round-4 Intel job 的 steps = `Install dependencies=failure`，`Build libmpv` / `ABI audit` / `Dart tests (mpv_kit, mpv_kit_libs)` 等全部 `skipped`；三段耗时 2h37m / 2h19m / 1h47m 与 `startedAt`→`completedAt` 一致 |
| 3 | 第 4 轮 Linux 腿 FFmpeg 版本更正（libavformat 60.16.100 = FFmpeg 6.x，不是 7） | U6 | ✓ 接受（更正正确，日志已补齐） | `ci-watch4/log4-linux.txt:3220` `SUBI-PROBE {"schema":"subi-guard-1","probe":"p7-first","t":1.0,"subText":"First line","expectedContains":"First line","ffmpeg":"6.1.1-3ubuntu5","ffmpegMajor":6,"dropsFirstLine":false,"os":"linux"}`；`:3221` `p7-final` `"subText":"Final line"`；`:1353` `Run-time dependency libavformat found: YES 60.16.100`；apt 行 `libavformat60 amd64 7:6.1.1-3ubuntu5`（Debian epoch `7:` + upstream 6.1.1）；`:3244` `🎉 371 tests passed, 2 skipped.` |
| 4 | `38-SECURITY.md` 新增「范围补充」+ 第二条审计行 | F9 | ✓ 接受（范围缺口已补；L1 表述已由 `5065772` 精确化） | `38-SECURITY.md:85-95` + `:104`；本轮复算：`git rev-list --count 046eb69..a054c06` = 26（15 实现 + 11 文档）；非 `.planning` 改动文件恰 **9** 个（`native-verify.yml`、`tools/sub_lines_probe.c`、`tools/check_patches.sh`、`packages/mpv_kit/test/` 下 6 个）；`git ls-files 'native/patches/0013-*'` = 0；`git diff --name-only 046eb69 HEAD -- native` = 0；宿主文件 / evidence 提交 0；`git tag --points-at HEAD` = 0；手写 `packages/*/lib` 零处 `sub-lines`、零处内存旋钮；`pubspec.yaml` ×3 / `dart_test.yaml` / `analysis_options.yaml` / `.gitignore` 零改动；`threats_open` 仍是 0 |

**上一轮指出的两处措辞问题（`5065772` 已修，本轮确认关闭）**

1. `38-SECURITY.md:92`：原文「全部 `.dart`（含未跟踪）零处带引号的 `sub-lines`」已改为「全部 `.dart`（含未跟踪，**排除 `generated/`**）零处带引号的 `sub-lines`（`packages/mpv_kit/lib/src/generated/catalog.dart` 的选项目录条目是生成代码、不是手写引用；38-04 门 11 的内容段本来就是这么排除的）；仓库内唯一**手写**读者仍是 `tools/sub_lines_probe.c`」。**本轮复核成立**：`grep -rn --include=*.dart -e 'sub-lines' -e "sub-lines" .` = **1 处**（`packages/mpv_kit/lib/src/generated/catalog.dart:474` 的 `MpvCatalogEntry('sub-lines', 'The list of subtitle lines in memory.', writable: false)`，generated 文档条目、本阶段零改动；`:479` / `:480` 是 `secondary-sub-lines` 及其描述），排除 `generated/` 后 = **0 处**；代码目录（`packages` / `tools` / `.github` / `example`）内读 `sub-lines` 的手写代码仍只有 `tools/sub_lines_probe.c`（`:239` `mpv_get_property(mpv, "sub-lines", MPV_FORMAT_NODE, &node)`），`.github/workflows/native-verify.yml:742` 只是步骤名、`packages/mpv_kit/CHANGELOG.md:191` 是变更日志文字。这与本报告 F11 / 02-P2 / 04-P4 的既有判定一致（generated 条目不是 getter、不是读路径）。
2. `38-CONCLUSIONS.md:211`：原括号「12 条 native-verify job 腿 + 3 条 `CHANNEL-SUITE`」已改为「13 条 native-verify job 腿里 12 条绿 + 3 条 `CHANNEL-SUITE` 全绿；第 13 条 job 腿就是 record-only 的 Intel 腿」。**本轮复核成立**：`evidence/ci-runs-round4.txt` 17 行 = **13** 条 `native-verify.yml/` job 腿（其中 **12** 条 `conclusion=green`，第 8 行 `macos_macos-15-intel_true` = `conclusion=failed`）+ 1 条 `SUBLINES-PROBE exit=1` 记录行 + **3** 条 `CHANNEL-SUITE`（全 green）；`grep -c 'conclusion=green'` = **15**。总构成（16 条腿）与绿腿构成（15 条绿）两种读法现在一致，F14 关闭。

**本轮顺带更正的本报告自身错误**：SUBI-06 行原写「第 2 轮 Linux FFmpeg 7」——第 2 轮 Linux 腿同样是 `libavformat 60.16.100`（`ci-watch2/log-linux__ubuntu_24_04__.txt:1353` `Run-time dependency libavformat found: YES 60.16.100`；其 p7 行没有 `ffmpeg` 字段，因为版本分流是 `d15e6d3` 才加的），即 FFmpeg 6.1，与被 `94f1b1b` 更正的结论表同源错误；该行已改为「第 2 轮 Linux 腿 FFmpeg 6.1（libavformat 60.16.100）+ 第 4 轮 Linux 腿 FFmpeg 6.1（`ffmpeg-version` = `6.1.1-3ubuntu5`）」。两个 FFmpeg 分支的运行期证据都在，truth 判定不变。

**覆盖输入指纹（本轮重算，CLI 输出逐字复制）**

- 声明清单 = 初验的 19 个实现文件 **+ 本轮实际复核的两份被改文档**（`.planning/phases/38-subi/38-CONCLUSIONS.md`、`.planning/phases/38-subi/38-SECURITY.md`）。`.planning/ROADMAP.md` 按 #4623 是 repo-wide 规划文档（`.planning` 的直接子文件），**不进入摘要**，故不列入；CLI 自动并入 12 份 `*-PLAN.md` / `*-SUMMARY.md`，报告自身被过滤。
- 对照运行（仅 19 个实现文件 = 初验同一输入）：`covered_files` **31** 条、`covered_digest` = `v4:sha256:4374b8130bb98d352f9501784d534022344e9d8220376a7a5963e41ed4048d8f` —— **与初验逐字相同**，覆盖输入零漂移。
- 本报告采用（19 + 2）：`covered_files` **33** 条、`covered_digest` = `v4:sha256:cdbdd8121a928eb961409fcada1c8abb719dbf35f4ac57ffe1343cc9bdc957fa`（已写入 frontmatter）。

**未变的判定**：`status` 仍是 `human_needed`（5 条真实窗口人工项 + 11 条判断层禁令的执行器行为面 + 1 条 behavior-unverified 真理 T-02-4 条款 c 全部未变）；`score` 仍是 35/36；22 个 artifact、17 条 key link、8 条 SUBI 需求、36 条禁令的判定不受文档修正影响。

**第二次增量复核（2026-12-31，提交 `5065772`）**：本轮只复核该提交改动的两份文档各一行——`38-SECURITY.md:92` 与 `38-CONCLUSIONS.md:211` 的措辞修正，两处均与上一轮核实的事实一致（带引号 `sub-lines` 的 `.dart` 命中：全部 = 1 处 `packages/mpv_kit/lib/src/generated/catalog.dart:474`、排除 `generated/` = 0 处；`evidence/ci-runs-round4.txt` = 13 条 `native-verify.yml/` job 腿（12 green + Intel failed）+ 3 条 `CHANNEL-SUITE`（3 green）+ 1 条 `SUBLINES-PROBE exit=1` 记录行），故本报告不再把这两条列为未决观察（SECURITY 过宽表述与 F14 均已关闭）；覆盖输入指纹经 CLI 重算：`covered_files` **33** 条、`covered_digest` = `v4:sha256:cdbdd8121a928eb961409fcada1c8abb719dbf35f4ac57ffe1343cc9bdc957fa`（19 个实现文件对照运行仍为 `v4:sha256:4374b8130bb98d352f9501784d534022344e9d8220376a7a5963e41ed4048d8f` / 31 条，覆盖输入零漂移），`status` 仍是 `human_needed`、`human_verification` 清单逐字未变。

**编排者对本报告的一处措辞修订（2026-12-31，第二次增量复核之后）**：观察 F13 原写死「`90d1bf8`、`f9564aa`、`047425d`、`a054c06`、`94f1b1b` 五个纯文档提交未推送……`= 0 5`」，而未推送提交的数量随每次提交变化（写死即过时），故改为自述式（以 `git log --oneline origin/feat/mpv-master-upgrade..HEAD` 为准），文末结论段的对应表述同步改写。**只改这两处措辞**，其余内容逐字未动；`status`、`human_verification` 清单、`covered_files` / `covered_digest` 均未变（本次编辑只动本报告自身，不属于覆盖输入）。

---

## Goal Achievement

### Observable Truths — A. ROADMAP Success Criteria（路线图契约，5 条）

| # | Truth | Status | Evidence |
|---|---|---|---|
| SC1 | 第一项落地是独立纯格式化提交：仅两份保护面文件的 `dart format` 结果（零语义，含 `mpv.dart` 两处尾逗号增删），提交信息注明「纯格式化」，先于任何 `lib/` 功能改动；golden 全量与三平台 CI 复验绿 | ✓ VERIFIED | 提交 `42a061a`：`style(packages): 纯格式化——dart format core/mpv.dart 与 video_controller.dart（SUBI-01，零语义改动，含 mpv.dart 两处尾逗号增删）`；`git show --name-only` 恰两份文件；`git show --numstat` = `7 6 …/mpv.dart`、`3 3 …/video_controller.dart`；`git log 37d7f15..HEAD -- packages/*/lib` **只有这一条**提交，且它是 `packages/native/.github/tools` 范围内时间最早的一条。零语义由本轮独立复算（见下「PROOF 复算」）。golden：`evidence/golden-build.txt` 13 行 `BUILT` + `BUILD_DONE rc=0`；`evidence/golden-run_all.txt` 13 行 `rc=0` + 末行 `ALL rc=0`；`evidence/golden-freeze-29-check.txt` 15 行 `OK`；通道套件 `evidence/channel-suite.txt` = `No issues found!` + `00:24 +107: All tests passed!`。三平台 CI：第 4 轮 `CHANNEL-SUITE linux/windows/macos: run=52928222332 conclusion=green`（归档逐字核对） |
| SC2 | 探针先行三项各有可在真实 bundle 上运行的复现探针测试，结论表写明「命中 / 不复现 + 证据 + 问题方位（file:line）」 | ✓ VERIFIED | 三个探针文件存在且实质（`sub_redecode_probe_test.dart` 399 行 / `sub_reload_probe_test.dart` 347 行 / `pgs_seek_probe_test.dart` 350 行）；本机原始输出 `evidence/p1-verify2.txt`（26 行 `subi-19022-1`，十个 probe 键 A/B/C/D/N/S/E-A/E-S/R/R2 齐）、`evidence/p2-verify2-rerun-authorized.txt`（5 行 `subi-16580-1`）、`evidence/p3-verify2.txt`（6 行 `subi-18676-1`，六键 fixture/sequential/seek/reload/reseek/reload-again 齐），三份末行均 `All tests passed!`；第 4 轮三条 CI 腿日志里六个 schema 的行数与本机**完全一致**（4/26/5/6/5/4）；结论表 #19022 / #16580 / #18676 三行均带「命中 / 不复现 + 证据 + file:line」 |
| SC3 | 其余项逐项有探针记录与归宿（#19053 Linux sanitizers 记录各平台行为、结论只用于文档不阻塞；#15172 / #18286 / libass 模糊内存 / DirectWrite 各有探针；#19050 随 #19022；#19009 只记录不处置） | ✓ VERIFIED | #19053：第 4 轮 sanitizers 作业日志原文（`ci-watch4/log4-sanitizers_.txt:2515-2530`）`../native/mpv/sub/dec_sub.c:628:9: runtime error: null pointer passed as argument 1, which is declared to never be null` + 栈 + `SUBLINES-PROBE exit=1`，与结论表逐字一致；macOS(libSystem) / Windows(UCRT) 两段按 U7 如实标 UNVERIFIED。#15172 = P5（5 行）；#18286 = P6 守卫；模糊内存 = P8（`evidence/mem-blur.txt` 44 行 = 40 sample + 2 summary + delta + self）；DirectWrite = P9（`evidence/mem-directwrite.txt` 32 行 = 30 sample + summary + self）；#19050 归 #19022 行；#19009 = 结论表第 28 行「只记录不处置」 |
| SC4 | 每项处置按严格阶梯执行并留证；仓库里零未合并 PR 补丁，PATCH-DRIFT 保持绿 | ✓ VERIFIED | 结论表 13 行全部有「阶梯落点（①–⑤）」列；`git ls-files -- 'native/patches/0013-*'` 为空；`git diff --name-only 37d7f15 -- native/patches native/mpv` 为空；`native/patches/` 仍只有 7 个既有补丁 + `UPSTREAM.md`（未改）；PATCH-DRIFT：`evidence/patch-drift-green.txt` 末行 `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`，IN-08 / IN-12 之后又跑过两次（`.planning/tmp/p38/check-patches-after-in08.txt`、`check-patches-r2.txt`，同为 `PATCH-DRIFT OK …patches=7`），四轮 CI 的 `patch-drift` 腿全 green；未合并 PR（#19054 / #19057 / #18911）在仓库里只以注释/README 文字出现（`fixtures/pgs/README.md:28`），无补丁内容；停点 (a) 未触发并留证 |
| SC5 | 已知不受影响项有回归守卫；PGS 样本可用且来源合规；`tools/check_patches.sh` 本地误报已消除并跑出 `PATCH-DRIFT OK` 留证 | ✓ VERIFIED | 守卫 `sub_regression_guard_test.dart`（157 行）P6 断言具体值 `'auto'`（裸 `Mpv` 与 `Player` 两边）、P7 按 FFmpeg 版本分流且**两个分支都断言末句存在**（WR-05）。两个分支都有运行期证据：FFmpeg < 9 分支 = 本机 `evidence/guard-verify9b.txt`（p7-first `"subText":"First line"`）+ 第 2 轮 Linux 腿（`ci-watch2/log-linux__ubuntu_24_04__.txt`）；FFmpeg ≥ 9 分支 = 第 4 轮 macOS / Windows x64 / Windows arm64 三条腿（`"ffmpeg":"9.1","ffmpegMajor":9,"dropsFirstLine":true`，p7-first `"subText":""`，p7-final `"subText":"Final line"`）。PGS 样本：1,683 字节、sha256 `f621317ad8c2eb1a1a9be243e987a64df83c46c93d83b0a06b57969b48b98832`、`PG` 魔数、24 段、DTS 全 0，与 `.planning/tmp/p38/sub.sup` `cmp` 逐字节相同；仓库零 `make-sup.py`；README 写明来源 / 2026-12-28 人工审查 / `python -I` / 脚本不入库 / 局限。SUBI-08：`tools/check_patches.sh:91` 的 `diff -r` 含 `--exclude=.mimosa`、`:14` 清单句与 `:75-90` 理由 + IN-08 门（被跟踪的 `.mimosa` → FAIL）；改前红 `evidence/patch-drift-red.txt`（`Only in /d/mpv_kit/native/mpv: .mimosa` + `CHECK-PATCHES FAIL`）、改后绿见上 |

**Score（SC 部分）:** 5/5

#### PROOF 复算（本轮独立复算，不依赖 SUMMARY）

```
$ for f in packages/mpv_kit/lib/src/core/mpv.dart packages/mpv_kit_video/lib/src/video_controller.dart; do
    git show 42a061a^:$f | tr -d '[:space:]' | sed -E 's/,([])}])/\1/g' > /tmp/a.txt
    git show 42a061a:$f  | tr -d '[:space:]' | sed -E 's/,([])}])/\1/g' > /tmp/b.txt
    cmp -s /tmp/a.txt /tmp/b.txt && echo IDENTICAL || echo DIFFERS
  done
=== packages/mpv_kit/lib/src/core/mpv.dart ===
bytes a/b: 38280 / 38280
RESULT: IDENTICAL after stripping whitespace + trailing commas
=== packages/mpv_kit_video/lib/src/video_controller.dart ===
bytes a/b: 17659 / 17659
RESULT: IDENTICAL after stripping whitespace + trailing commas

comma count pre/post: mpv.dart 368 / 368 ; video_controller.dart 145 / 145
current comma count mpv.dart: 368

$ dart format --output=none --set-exit-if-changed packages/mpv_kit/lib/src/core/mpv.dart packages/mpv_kit_video/lib/src/video_controller.dart
Formatted 2 files (0 changed) in 0.05 seconds.
exit=0
```

### Observable Truths — B. PLAN must_haves.truths（31 条）

| # | Truth（摘要） | Status | Evidence |
|---|---|---|---|
| T-01-1 | SUBI-01：`dart format --set-exit-if-changed` 退出 0；PROOF-A/B 各退出 0；`mpv.dart` 逗号 368 不变；提交前后 numstat 7/6 与 3/3 | ✓ VERIFIED | 见上「PROOF 复算」+ `git show --numstat --format= 42a061a` = `7 6 …`、`3 3 …` |
| T-01-2 | SUBI-01：golden 先重建再运行（13 个 `rc=0` + `ALL rc=0`）；冻结清单 15 行 OK；通道套件通过；三平台 CI 复验 | ✓ VERIFIED | `golden-build.txt` / `golden-run_all.txt` / `golden-freeze-29-check.txt` / `channel-suite.txt` 见 SC1；CI 复验由第 4 轮 `CHANNEL-SUITE` 三平台 green 满足（该 truth 原文的「推送前 UNVERIFIED」已被 U-B=push 解除） |
| T-01-3 | SUBI-01：纯格式化是独立提交（`style`、主题含「纯格式化」、恰两份文件；阶段内无其它 `lib/` 改动） | ✓ VERIFIED | 见 SC1；`git log 37d7f15..HEAD -- packages/*/lib` 只有 `42a061a` |
| T-01-4 | SUBI-08：`diff -r` 行含 `--exclude=.mimosa`；`:14` 清单句与 `:73` 起理由同步；改前红 / 改后绿两份原始输出进 SUMMARY；`.gitignore` 未改；零 `.mimosa` 跟踪文件 | ✓ VERIFIED | `check_patches.sh:91`、`:14`、`:75-90`；`git diff --name-only 37d7f15..HEAD -- .gitignore` 为空；`git ls-files \| grep -c '\.mimosa'` = 0；红/绿原始输出在 `evidence/patch-drift-red.txt` / `patch-drift-green.txt`。**注**：红输出原文是 `Only in /d/mpv_kit/native/mpv: .mimosa`（绝对路径），计划写的字面串 `Only in native/mpv: .mimosa` 不是逐字子串——语义满足，字面不同（ℹ️ Info，见「Anti-Patterns / Findings」F4） |
| T-01-5 | SUBI-07：`sub.sup` 入库——1,683 字节、sha256 `f621317…`、与编排者复核过的 `.planning/tmp/p38/sub.sup` 逐字节相同；README 写明来源 / 审查日期 2026-12-28 / sha256 / 字节数 / 档期 2-6 / 8-12 / 14-18 s / DTS 全 0 局限 / 脚本不入库；生成脚本不在仓库任何路径 | ✓ VERIFIED | `wc -c` = 1683；`sha256sum` = `f621317ad8c2eb1a1a9be243e987a64df83c46c93d83b0a06b57969b48b98832`；`cmp` 与 `.planning/tmp/p38/sub.sup` → IDENTICAL；`head -c 2` = `PG`；README 44 行含全部要求项；`git ls-files \| grep -i make-sup` 为空 |
| T-01-6 | SUBI-07（U-C）：三个内嵌 MKV 入库（102,783 / 102,154 / 102,278 字节 + 各自 sha256），与编排者实测过的同名文件逐字节相同；README 写明规格（10 s、160×90、0.5–7.5 s）、生成工具（仓库外便携 ffmpeg n8.1.4，LGPL v3）、命令行、sha256、局限；ffmpeg / ffprobe 二进制与源字幕文本不入库 | ✓ VERIFIED | 三个文件字节数与 sha256 与计划逐字相同（`cab38ae4…` / `03104e92…` / `350ca768…`）；三个都与 `.planning/tmp/p38/fixtures/` 下同名文件 `cmp` → IDENTICAL；`git ls-files packages \| grep -E '\.(ass\|srt\|vtt\|sup)$'` 只有 `sub.sup`；README 86 行含规格 / 工具 / 命令行 / 局限 / 合规 |
| T-01-7 | 零掩盖：golden / 通道套件 / PATCH-DRIFT 任一为红时执行器停下汇报、不重跑直到绿；本计划三次提交都不含宿主文件 | ✓ VERIFIED | `git log 37d7f15..HEAD --name-only -- .claude .mimosa CLAUDE.md .mcp.json evidence .planning/phases/38-subi/evidence` 为空（零提交）；`evidence/*-tracer-rerun.txt` 是提交后 tracer 反馈门（38-01-SUMMARY:47/:357 记明首次即绿、第 4/6 条按计划不重跑），不是「重跑直到绿」 |
| T-02-1 | 探针地基：`subtitle_probe.dart`（不导入测试框架）+ `sub_probe_precondition_test.dart` 存在；`dart analyze --fatal-infos` 零告警；P0 钉死四项（`mpv-version` 含 0.42.0；默认 options 下 EOF 后 `pause` 读回 `yes`；`keep-open-pause: no` 读回 `no`；`vo=null` + 暂停 + 精确 seek + 等 restart 后 `sub-text` 行数 ≥ 1；证据行 `subi-p0-1` ≥ 4 行） | ✓ VERIFIED | 助手 227 行、只 import `dart:async/convert/io/typed_data` + `package:mpv_kit`（无 `package:test`）；`dart analyze --fatal-infos`（本轮在 HEAD 跑）= `No issues found!`；`evidence/p0-verify3.txt` 4 行原文：`{"probe":"mpv-version","version":"mpv v0.42.0"}` / `{"probe":"keep-open-default","keepOpenPause":"yes","pauseAtEof":"yes"}` / `{"probe":"keep-open-no","keepOpenPause":"no","pauseAtEof":"no"}` / `{"probe":"vo-null-subtext","lines":3}`，末行 `00:04 +4: All tests passed!` |
| T-02-2 | P1（#19022 / #19050 家族）：`sub_redecode_probe_test.dart` 在真实 bundle 上跑通并打出 ≥ 10 行 `subi-19022-1`，十个 probe 键各至少一行；命中判据 = HARD 变化前 3 行 → 变化后 < 3 行且 `time-pos` 仍在目标点；每行观测值原样进 SUMMARY；与编排者预实测不一致即停下报告 | ✓ VERIFIED | `evidence/p1-verify2.txt` 26 行、十个键齐（`A`/`N`/`B`×4/`C`×12/`D`×3/`S`/`E-A`/`R`/`E-S`/`R2`）；`hit:true` 恰 4 行（E-A / R / E-S / R2，全为内嵌变体）；外挂 A/B/C/D/S 共 15 行全 `3 → 3`；结论表 #19022 行引用的 E-A `"before":3,"after":1,"hit":true`、E-S 同、R `"value":"3.01,3.0","afterRecover":3`、R2 `"value":"3.0","afterRecover":3` 与原始行逐字一致。与预实测的一致性判定见 38-02-SUMMARY:245（预实测 28 条 / 8-8 vs 执行 15 行 / 4 行 hit——按「外挂不复现、内嵌命中、轻推回位有效」的实质判定为情形 (i) 一致；行数差异源于探针形状不同，见 F5） |
| T-02-3 | P2（#16580）：`sub_reload_probe_test.dart` 跑通并打出 ≥ 4 行 `subi-16580-1`（步骤 1 基线、2 重载主轨、3 重载次轨、5 内嵌轨上的 `sub-reload`；步骤 4 无参可选）；重载前后 `sid` / `secondary-sid` 与 `track-list` 明细进 SUMMARY；步骤 2/3 只记录不判定；步骤 5 与预实测不一致才停下 | ✓ VERIFIED | `evidence/p2-verify2-rerun-authorized.txt` 5 行原文：step 1 `"sid":1,"secondarySid":2`；step 2 `"sid":3,"secondarySid":2`；step 3 `"sid":4,"secondarySid":false`；step 4 `trackIds` 前后相同、`"reloadError":null`；step 5 `"reloadError":"MpvException(command @ command_async): error running command"`；末行 `00:05 +2: All tests passed!`。结论表 #16580 行引用与原始行逐字一致 |
| T-02-4 | 零掩盖：零分析器抑制注释、零延时等待（等待一律订阅先行 + 有界）；`dart_test.yaml` 未加任何 tag；缺库且 `MPV_KIT_REQUIRE_LIBMPV=1` 时测试失败而不是跳过；CI 六条 Dart 腿在推送前一律 UNVERIFIED | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | 条款 a/b/d ✓（`grep -e '// *ignore' -e ignore_for_file` 零命中；`grep -e 'Future\.delayed' -e 'sleep(' -e 'Timer(' -e retry` 在 8 个探针/助手文件里零命中；`git diff --name-only 37d7f15..HEAD -- packages/mpv_kit/dart_test.yaml` 为空；CI 腿已归档）。**条款 c 未被任何运行覆盖**：`subtitle_probe.dart:25-38` 的 throw 分支存在、`native-verify.yml` 三条 Dart 步骤已注入 `MPV_KIT_REQUIRE_LIBMPV: '1'`（d294bd1），但本机 libmpv 恒可加载、第 4 轮 head `56ee9be` 早于 `d294bd1` → 该不变量零执行覆盖。详见 frontmatter `behavior_unverified_items` 与 `human_verification` 第 7 项 |
| T-02-5 | 阶梯边界：探针只记录、不改任何产品代码；仓库零 `native/patches/0013-*`；停点 (a) 的判定在 38-05；U-C 已裁定；`test/fixtures/` 下样本零改动 | ✓ VERIFIED | 38-02 的三次提交（`94e88f0` / `5825345` / `2736422`）只新增 `packages/mpv_kit/test/**` 四个文件；`git ls-files -- 'native/patches/0013-*'` 为空；`git diff --name-only 37d7f15..HEAD -- packages/mpv_kit/test/fixtures` 只含 38-01 入库的 6 个样本文件（38-02 之后零改动）；停点 (a) 判定在 38-05 留证 |
| T-03-1 | P3（#18676 / SUBI-07）：先做样本完整性断言（1,683 字节、`PG` 魔数、24 段逐段走通且消费字节数 = 文件大小、DTS 全 0），再在真实 bundle 上打 ≥ 6 行 `subi-18676-1`，六键各至少一行；顺播对照 `sub-start` 2.0；seek 命中判据（暂停态 seek 到 4.0 s 等 restart 后 `sub-start` 为 null）；配方两半（reload / reseek / reload-again） | ✓ VERIFIED | 完整性断言在 `pgs_seek_probe_test.dart:60-127`（`expect(bytes.length, 1683)`、`expect(offset, bytes.length)`、`expect(segments, 24)`、`expect(typeCounts, {0x16:6,0x17:6,0x14:3,0x15:3,0x80:6})`、`expect(ptsMs, {2000,6000,8000,12000,14000,18000})`，DTS 只记录不断言）；`evidence/p3-verify2.txt` 6 行原文：`fixture "bytes":1683,"segments":24,"dtsAllZero":true` / `sequential "start":2.0,"end":6.0` / `seek "at":4.0,"start":null,"hit":true` / `reload "start":2.0,"restored":true` / `reseek "at":14.5,"start":null` / `reload-again "start":14.0,"restored":true`；末行 `00:03 +3: All tests passed!` |
| T-03-2 | P5（#15172）：外挂 VTT（1.0 s / 2.5 s）+ 内嵌 `embedded_vtt.mkv`（3.0 s 切 sid 1→2→1）共 ≥ 4 行 `subi-15172-1`；只记录；样式级留给阶段末真实窗口人工项 | ✓ VERIFIED | `evidence/p5-verify6.txt` 5 行原文：external t=1.0 / 2.5 `"exact":true,"metadataLeaked":false`；embedded t=3.0 sid 1 / 2 / 1 三行 `"exact":true,"metadataLeaked":false`；末行 `00:00 +2: All tests passed!`。样式级按设计转人工项（human_verification #2） |
| T-03-3 | P6 / P7（SUBI-06）：断言型回归守卫——两边 `target-colorspace-hint` 默认都读回 `auto`，且手写 `lib/` 零处引用该选项；零时长 `Dialogue` 标记 + 两条定时行的外挂 ASS 在 1.0 s / 2.5 s 的 `sub-text` 分别含 `First line` / `Final line`；≥ 4 行 `subi-guard-1` | ✓ VERIFIED | `sub_regression_guard_test.dart:97,103` `expect(rawValue, 'auto')` / `expect(playerValue, 'auto')`（具体值 + `reason:`）；P7 分流 `:116` `dropsFirstLine = major != null && major >= 9`，`:134-138` 两分支分别断言「不在」/「在」，`:150-154` **两分支都断言末句存在**；手写 `packages/*/lib` 零处 `target-colorspace-hint`（只有 generated `options.dart` / `catalog.dart` 的文档条目，且这两个文件本阶段零改动）；`evidence/guard-verify9b.txt` 4 行原文 `p6-raw "value":"auto"` / `p6-player "value":"auto"` / `p7-first t=1.0 "subText":"First line"` / `p7-final t=2.5 "subText":"Final line"`，末行 `All tests passed!` |
| T-03-4 | 零掩盖与零依赖：三份测试文件零抑制注释、零延时等待；`dart_test.yaml` / `pubspec.yaml` / `analysis_options.yaml` 相对 37d7f15 零改动；本机 pin bundle 与 CI 六腿结论分开记录 | ✓ VERIFIED | 三个配置文件 `git diff --name-only 37d7f15..HEAD` 全部为空；零抑制 / 零延时见 T-02-4；结论表 13 行的证据列前缀全部是 `本机 pin bundle:` 或 `CI 腿:`（见「结论表结构核对」） |
| T-04-1 | U-A 已由用户 2026-12-28 裁定 = a-prime；裁定原文（选项 id + 用户原话 + 日期）记进 SUMMARY「U-A 裁定」小节；执行器只走 A′ 分支 | ✓ VERIFIED | `38-04-SUMMARY.md:88-92`：「裁定日期：2026-12-28」「选项 id：`a-prime`」「用户原话（一字不改…）：`三个决定：U-A、U-B、U-C  这部分按照你推荐的来吧，要求更加简洁更加高效`」；产物只有 `tools/sub_lines_probe.c` + `native-verify.yml` 一步，无六腿 Dart 探针 |
| T-04-2 | SUBI-03（A′）：`tools/sub_lines_probe.c` 只用 libmpv 客户端接口（`mpv_create` → `vo=null` / `ao=null` / `ao-null-untimed=yes` / `idle=yes` / `keep-open=yes` / `sub-file=<空 .ass>` → `mpv_initialize` → `loadfile` → 等 `MPV_EVENT_PLAYBACK_RESTART` → 读 `sid` → `mpv_get_property("sub-lines", MPV_FORMAT_NODE, …)` → 打印 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>`）；C11；文件头写明用途 / 输出行格式 / 编译与运行命令 / 退出码姿态（读到数据恒 0；没到空轨读路径 77；自身跑不起来才 1）；本机 MSVC `/W4 /WX /Zs` 语法检查通过 | ✓ VERIFIED | 探针 283 行；`#include <mpv/client.h>` 是唯一 mpv 头；文件头 1-60 行写明用途 / 输出行 / 退出码表（0 / 77 / 1）/ build 行；`printf("SUBLINES-PROBE count=%d sid=%" PRId64 " rc=%d\n", count, sid, rc)`；CI 上以更严的 `-std=c11 -Wall -Wextra -Werror` 编译并运行通过（第 2–4 轮 sanitizers 腿 green）——比 MSVC `/Zs` 更强的编译证据。**MSVC `/W4 /WX /Zs` 本身本轮未重跑**（见「未验证」U4）。`sub-files` 运行时选项名（非 `sub-file` CLI 别名）已在 b4ce5c2 修正 |
| T-04-3 | SUBI-03（A′）：`native-verify.yml` 的 `sanitizers` job 新增步骤「Record sub-lines probe under sanitizers (record-only)」——`env:` 四项与同 job 一致、同一套 `-fsanitize=address,undefined` 编译并链接 `prefix/` 的 libmpv、探针退出码与 sanitizer 输出只记录不判定（`set +e` 只包住探针调用；编译失败仍让步骤失败）；文件仍是合法 YAML；`native/tests/` 零改动 | ✓ VERIFIED | `git diff 37d7f15..HEAD -- .github/workflows/native-verify.yml` 显示该步骤：`timeout-minutes: 15`、四项 env（`PKG_CONFIG_PATH` / `LD_LIBRARY_PATH` / `ASAN_OPTIONS` / `UBSAN_OPTIONS`）、编译行在 `set +e` **之前**、`timeout -k 10 120` 包探针、`rc=$?`、`set -e`、`echo "SUBLINES-PROBE exit=$rc"`（末命令是 echo → 步骤恒绿 = 只记录不判定）；`git diff --name-only 37d7f15..HEAD -- native/tests` 为空；YAML 合法性由「GitHub 四轮成功解析并运行该工作流」外生证明 |
| T-04-4 | 边界：手写 `packages/*/lib` 零处 `sub-lines`（不暴露 getter，裁定 ①）；仓库内读 `sub-lines` 的代码只有 `tools/sub_lines_probe.c`；sanitizer 真实结论在推送前一律 UNVERIFIED | ✓ VERIFIED | `grep -rn 'sub-lines' packages/*/lib/` 只命中 generated `catalog.dart:474/479/480`（`MpvCatalogEntry` 文档条目，`writable: false`；`options.dart` 无 `subLines` 常量；两个 generated 文件本阶段零改动）；全仓库读 `sub-lines` 的代码只有 `tools/sub_lines_probe.c`（+ 工作流步骤名 + vendored `native/mpv/player/command.c`）；Dart 探针零处 `sub-lines`（`grep -rn 'sub-lines' packages/mpv_kit/test/` 为空）；sanitizer 结论已由第 2–4 轮归档 |
| T-04-5 | 记录范围：每个 U-A 选项都写明它让哪一部分保持 UNVERIFIED——A′ 只拿 Linux sanitizers（glibc）一处结论，macOS（libSystem）/ Windows（UCRT）与六条普通腿的记录保持 UNVERIFIED（U7）；非 A′ 选项与 a-prime-plus-six 的六腿部分不在本计划集内产出任何文件 | ✓ VERIFIED | 结论表 #19053 行证据列逐平台三段：Linux-sanitizers(glibc) VERIFIED（原文引用）+ `macOS(libSystem) UNVERIFIED（U7，本选项无记录点）` + `Windows(UCRT) UNVERIFIED（U7，本选项无记录点）`；38-04 计划/ SUMMARY 的 U-A 小节记录了其余选项的 UNVERIFIED 范围；仓库无任何非 A′ 产物 |
| T-05-1 | P8 / P9 用独立 cell（`dart run test/fixtures/mem_probe_cell.dart <mode> <n>`）在真实 bundle 上跑；cell 自己按 PID 用 PowerShell `Get-Process` 采样 `WorkingSet64` / `PrivateMemorySize64` / `Handles`，只打印 `subi-mem-1` 证据行与最小二乘斜率，不断言任何数值；`blur 20` 产出恰 40 行 sample + strip / yes 两段 summary；`directwrite 30` 产出 30 次 create/dispose 的逐次采样 | ✓ VERIFIED | `mem_probe_cell.dart` 430 行；imports 只有 `dart:convert` / `dart:io` / `package:mpv_kit` / `subtitle_probe.dart`（无测试框架）；`Process.runSync('powershell.exe', …)` + `Get-Process -Id __PID__` + `WorkingSet64, PrivateMemorySize64, Handles`；`_slope()` 最小二乘；零 `expect(` / 零 `assert(`；usage 行 `dart run test/fixtures/mem_probe_cell.dart <blur\|directwrite> <n>`。原始输出：`evidence/mem-blur.txt` 44 行 = 40 `kind":"sample"` + 2 `kind":"summary"`（strip / yes）+ 1 `self` + 1 `delta`；`evidence/mem-directwrite.txt` 32 行 = 30 `kind":"sample"`（`i`=1..30）+ `self` + `summary` |
| T-05-2 | 原始输出逐字落在本机 `evidence/mem-blur.txt` 与 `mem-directwrite.txt`（不入库）；SUMMARY 记录量级与斜率，DirectWrite 行写「是否线性增长」的观察，不写结论性判定 | ✓ VERIFIED | 两个文件存在且**未被跟踪**（`git log … -- evidence` 为空、`git status` 显示 `?? .planning/phases/38-subi/evidence/`）；结论表引用的 8 个 blur 键值与 10 个 directwrite 键值在原始文件里各出现恰 1 次（如 `"ws_max":286023680`、`"pb_max_delta":3682304`、`"pb_slope_b_per_iter":44642.299`、`"handles_slope_per_iter":1.982`）；DirectWrite 行写「句柄 185 → 242（+1.982/次）是观察、未判定」 |
| T-05-3 | 裁定 ⑦：内存旋钮只进文档配方（`sub-blur` / `sub-gauss` 保持默认 0）；手写 `packages/*/lib` 零处出现这两个旋钮 | ✓ VERIFIED | `grep -rn -e sub-blur -e sub-gauss -e subBlur -e subGauss packages/*/lib/` 只命中 generated `options.dart:4996/5220`（`MpvOption` 常量，本阶段零改动）与 `catalog.dart:2057/2107`；手写 lib 零命中；`player.dart` 相对 37d7f15 零改动；文档配方写在结论表「内存旋钮文档配方」小节（含 `native/mpv/DOCS/man/options.rst:3105-3107` / `:3003-3010` / `options.c:390-396` 行号） |
| T-05-4 | 处置路线由用户在阻塞检查点确认（逐项阶梯落点 + 停点 (a)）；U-C 已裁定；裁定原文进 SUMMARY | ✓ VERIFIED | `38-05-SUMMARY.md:113`「用户本人 2026-12-29 约 03:55 +0800 裁定 **`ladder-default`**，停点 (a) 未触发（用户未推翻执行器判定）」；结论表「停点 (a)」小节写明未触发及依据数值（E-A / E-S 命中但 R / R2 `afterRecover:3` → Dart 规避可行）；结论表 13 行均有阶梯落点列 |
| T-05-5 | `38-CONCLUSIONS.md` 存在：固定六列、≥ 13 行数据、逐行 VERIFIED / CLAIMED / UNVERIFIED 标签、本机 pin bundle 与 CI 腿分开记、含「只关联 #19050」、每个数据行证据列以 `本机 pin bundle: ` 或 `CI 腿: ` 开头、问题方位列带 `file:line` 或 `无源码方位`、`#19053` 行证据列逐平台三段；`native/patches/0013-*` 不存在、`native/mpv` 与 `native/patches` 相对 37d7f15 零改动 | ✓ VERIFIED | 结构核对（脚本）：表头 `\| issue \| 结论 \| 证据 \| 问题方位（file:line）\| 阶梯落点（①–⑤）\| 后续阶段 \|`；数据行 13 行、每行 7 个 `\|`（= 6 列）；每行证据列前缀均为 `本机 pin bundle:` 或 `CI 腿:`（第 5 行 #19053 为 `CI 腿:`）；每行至少一个标签（VERIFIED / CLAIMED / UNVERIFIED）；`只关联 #19050` 出现 3 次；`无源码方位` 5 次、`file:line` 形式引用 14 处；#19053 行三段平台齐全。零补丁 / 零 vendored 改动见 SC4 |
| T-06-1 | U-B 由用户在阻塞检查点裁定（`no-push` / `push`）；执行器在任何分支下都不推送、不派发 | ✓ VERIFIED | `38-06-SUMMARY.md:115-119`：「选项 id：`push`」「用户原话（2026-12-29，聊天消息，逐字）：「先推送git到github」」；执行器自身零推送（38-06 的提交只有结论表一个文件；`git log` 中推送相关动作由编排者按裁定执行并留档） |
| T-06-2 | U-B 检查点陈述了推送的完整实测作用域（`origin/feat/mpv-master-upgrade..HEAD` 全部提交；含现测 ahead 数 / 提交数 / 构成原文） | ✓ VERIFIED | `38-06-SUMMARY.md:110`「呈报时现测的推送范围原文（ahead 57、提交构成、非 `.planning` 改动文件 19 个）」；本轮复算：`git rev-list --count a5ad2ce..89d9f8d` = **57**；`git diff --name-only a5ad2ce..89d9f8d \| grep -v '^\.planning/' \| wc -l` = **19** —— 与记录逐字相符 |
| T-06-3 | `push` 分支：每个 job 的归档行写进本机 `evidence/ci-runs.txt`（不入库）；执行器逐字抄进 SUMMARY，并用 Edit 更新结论表「CI 腿结论」小节（每腿一行照抄归档行形状；`CHANNEL-SUITE` 三平台、13 条 job 腿、A′ 下的 `SUBLINES-PROBE exit=<rc>`）；红腿只记录上报，不在本计划修 | ✓ VERIFIED | 四份归档文件与结论表四个代码块**逐字相同**（`diff` 全部 IDENTICAL）：`ci-runs.txt`(16 行) ↔ 结论表 38-53；`ci-runs-round2.txt`(17) ↔ 146-162；`ci-runs-round3.txt`(15) ↔ 170-184；`ci-runs-round4.txt`(17) ↔ 192-208。归档文件未被跟踪（本轮增量复核重跑该比对：四块仍逐字 IDENTICAL；行号因 `94f1b1b` 在第 139 行插入 run 级结论段而后移 2 行）。红腿如实记 `conclusion=failed`（Intel 腿四轮）、`cancelled`（第 1 轮两条 macOS）、`skipped`（第 3 轮 integration-test） |
| T-06-4 | `no-push` 分支：每一处 CI 结论保持「因环境没跑（未推送）」 | ✓ VERIFIED（不适用） | U-B = `push`，该分支未进入；结论表保留第 1 轮历史事实并声明「第 2 轮起这些腿的结果以本节为准」 |
| T-06-5 | 收尾守护全部成立：当前分支仍是 `feat/mpv-master-upgrade`、HEAD 上没有 tag、Phase 38 的提交范围只含允许清单内的文件、`.claude/` / `.mimosa/` / `CLAUDE.md` / `.mcp.json` / `evidence/` 零提交 | ✓ VERIFIED | `git rev-parse --abbrev-ref HEAD` = `feat/mpv-master-upgrade`；`git tag --points-at HEAD` 为空、范围内逐提交查 tag 为空；`git diff --name-only 37d7f15..HEAD -- packages native .github tools` = 19 个文件，全部在允许清单内（两份纯格式化文件、`packages/mpv_kit/test/**`、`tools/check_patches.sh`、`tools/sub_lines_probe.c`、`.github/workflows/native-verify.yml`）；宿主文件 / evidence 零提交（见 T-01-7） |

**Score（truths 部分）:** 30/31 verified + 1 present-behavior-unverified

### 汇总

**Score:** 35/36 truths verified（5/5 roadmap SC + 30/31 plan truths），1 present-behavior-unverified

---

## Required Artifacts（22 个，三级核对）

`gsd-tools query verify.artifacts` 对六份计划全部 `all_passed: true`（9 + 4 + 3 + 2 + 2 + 2 = 22，退出码 0）。CLI 只证明「存在 + 最小行数 + contains 锚点」，下表补 Level 3（接线）与 Level 4（数据流）。

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `packages/mpv_kit/lib/src/core/mpv.dart` | `dart format` 落盘结果（零语义） | ✓ VERIFIED | 逗号 368 不变；去空白 + 去尾逗号后与 `42a061a^` 逐字节相同（38,280 B）；`dart format` 退出 0；含 `onSourceError;` |
| `packages/mpv_kit_video/lib/src/video_controller.dart` | `dart format` 落盘结果 | ✓ VERIFIED | 逗号 145 不变；去空白 + 去尾逗号后逐字节相同（17,659 B）；`dart format` 退出 0；含 `textureId` |
| `tools/check_patches.sh` | PATCH-DRIFT 门禁 + 本地排除项 | ✓ VERIFIED | `:91` `diff -r --exclude=.git --exclude=.gitignore --exclude=.mimosa`；`:14` 清单句；`:75-90` 理由 + IN-08 门；实跑 `PATCH-DRIFT OK … patches=7`（三次） |
| `packages/mpv_kit/test/fixtures/pgs/sub.sup` | 合成 PGS 样本（1,683 B，24 段） | ✓ VERIFIED | 1,683 B / sha256 `f621317…` / `PG` 魔数 / 与编排者副本 `cmp` IDENTICAL；被 `pgs_seek_probe_test.dart` 读（key-link） |
| `packages/mpv_kit/test/fixtures/pgs/README.md` | 样本来源 / 规格 / 局限 / 合规 | ✓ VERIFIED | 44 行；含 sha256、1,683 字节、档期 2-6/8-12/14-18 s、DTS 全 0、2026-12-28 审查、`python -I`、脚本不入库 |
| `packages/mpv_kit/test/fixtures/subtitles/embedded_ass.mkv` | 内嵌 ASS 轨合成样本 | ✓ VERIFIED | 102,783 B / `cab38ae4…` / 与编排者副本 IDENTICAL；被 `sub_redecode_probe_test.dart` 经 `embeddedFixture('embedded_ass.mkv', 102783)` 读 |
| `packages/mpv_kit/test/fixtures/subtitles/embedded_srt.mkv` | 内嵌 SRT 轨合成样本 | ✓ VERIFIED | 102,154 B / `03104e92…` / IDENTICAL；经 `embeddedFixture(…, 102154)` 读 |
| `packages/mpv_kit/test/fixtures/subtitles/embedded_vtt.mkv` | 内嵌两条 WebVTT 轨合成样本 | ✓ VERIFIED | 102,278 B / `350ca768…` / IDENTICAL；经 `embeddedFixture(…, 102278)` 读 |
| `packages/mpv_kit/test/fixtures/subtitles/README.md` | 三个 MKV 的规格 / sha256 / 生成命令 / 来源 / 局限 | ✓ VERIFIED | 86 行；三处 sha256 + 字节数、160×90 / 10 s / 0.5–7.5 s、ffmpeg n8.1.4 LGPL v3 + zip sha256、两条完整命令行、局限与合规 |
| `packages/mpv_kit/test/fixtures/subtitle_probe.dart` | 探针共享助手（缺库即失败头、WAV/ASS 写出、内嵌样本只读、订阅先行 restart 等待、有界 until、属性读法、证据行） | ✓ VERIFIED | 227 行；`realBundleRequired()`（含 `MPV_KIT_REQUIRE_LIBMPV` throw）、`writeSilentWav`、`writeTextFile`、`writeOverlapAss`、`embeddedFixture`（字节数 + EBML 魔数逐次校验）、`openAndWaitRestart` / `seekAndWaitRestart`（订阅先行 + 30 s 上界 + `restarted.ignore()`）、`until`（10 s 上界）、`subTextLines`、`subStartEnd`、`trackRows`、`probeRow`；被 5 个测试 + mem cell import |
| `packages/mpv_kit/test/sub_probe_precondition_test.dart` | P0 前提钉死 | ✓ VERIFIED | 131 行；4 行 `subi-p0-1`（原始输出核对）；4 个 probe 键齐 |
| `packages/mpv_kit/test/sub_redecode_probe_test.dart` | P1 复现探针 | ✓ VERIFIED | 399 行；26 行 `subi-19022-1`；十个 probe 键齐；`import 'fixtures/subtitle_probe.dart';` |
| `packages/mpv_kit/test/sub_reload_probe_test.dart` | P2 复现探针 | ✓ VERIFIED | 347 行；5 行 `subi-16580-1`（步骤 1–5）；`import 'fixtures/subtitle_probe.dart';` |
| `packages/mpv_kit/test/pgs_seek_probe_test.dart` | P3 探针 + 样本完整性断言 | ✓ VERIFIED | 350 行；6 行 `subi-18676-1`；完整性断言 group 不带 skip；`'test/fixtures/pgs/sub.sup'` 包根相对路径 |
| `packages/mpv_kit/test/sub_webvtt_probe_test.dart` | P5 外挂 + 内嵌 VTT 文本级探针 | ✓ VERIFIED | 199 行；5 行 `subi-15172-1`；external 2 行 + embedded 3 行；`leakMarkers` 随行记录（IN-07） |
| `packages/mpv_kit/test/sub_regression_guard_test.dart` | P6 / P7 断言型守卫 | ✓ VERIFIED | 157 行；4 行 `subi-guard-1`；P6 具体值断言 + reason；P7 版本分流 + 两分支都断言末句（WR-05） |
| `tools/sub_lines_probe.c` | #19053 的 C 探针 | ✓ VERIFIED | 283 行；只用 `<mpv/client.h>`；`SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>`；退出码表 0 / 77 / 1；`sub-files` 运行时选项名；CI 上 `-Werror` 编译通过并运行 |
| `.github/workflows/native-verify.yml` | sanitizers job 的记录型步骤 + G1 门 | ✓ VERIFIED | 步骤名 `Record sub-lines probe under sanitizers (record-only)`；`set +e` 只包探针调用；`timeout -k 10 120`；三条 Dart 步骤加 `MPV_KIT_REQUIRE_LIBMPV: '1'`；Windows 步骤 `shell: pwsh` → `shell: bash`（假绿修复） |
| `packages/mpv_kit/test/fixtures/mem_probe_cell.dart` | P8 / P9 只记录 cell | ✓ VERIFIED | 430 行；无测试框架、零断言；PowerShell `Get-Process` 采样；`_slope()` 最小二乘；`import 'subtitle_probe.dart'`；`Player.screenshot(includeSubtitles: true)` 触发 libass 栅格化 |
| `.planning/phases/38-subi/38-CONCLUSIONS.md` | 结论表（Phase 39/40 唯一引用来源） | ✓ VERIFIED | 240 行；六列 / 13 行数据 / 逐行标签 / F5 前缀 / file:line / 阶梯落点 / CI 腿结论四轮 / 停点 (a) / 门禁留证 / 旋钮配方 |
| `.planning/phases/38-subi/evidence/ci-runs.txt` | CI 腿结论的本机归档 | ✓ VERIFIED | 存在（16 行，`conclusion=` 形状）；**未入库**（`?? .planning/phases/38-subi/evidence/`）；结论表 38-53 与之逐字相同 |

**无 STUB / 无 MISSING / 无 ORPHANED。**

### Key Link Verification（17 条，全部 WIRED）

`gsd-tools query verify.key-links` 六份计划全部 `all_verified: true`（4 + 4 + 4 + 2 + 2 + 1 = 17，退出码 0）。

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `tools/check_patches.sh` | `native/patches/UPSTREAM.md` | PATCH-DRIFT 门禁（base + 7 补丁字节级一致） | ✓ WIRED | `PATCH-DRIFT OK` 命中；实跑三次绿 |
| `fixtures/pgs/README.md` | `test/pgs_seek_probe_test.dart` | README「用途」节点名 P3 探针 | ✓ WIRED | `pgs_seek_probe_test[.]dart` 命中 |
| `fixtures/subtitles/README.md` | `test/sub_redecode_probe_test.dart` | README「用途」节点名 P1 内嵌变体 | ✓ WIRED | `sub_redecode_probe_test[.]dart` 命中 |
| `fixtures/subtitles/README.md` | `test/sub_webvtt_probe_test.dart` | README「用途」节点名 P5 内嵌 VTT | ✓ WIRED | `sub_webvtt_probe_test[.]dart` 命中 |
| `sub_redecode_probe_test.dart` | `fixtures/subtitle_probe.dart` | `import 'fixtures/subtitle_probe.dart';` | ✓ WIRED | 源码命中；助手 13 个公开成员被实际调用 |
| `sub_reload_probe_test.dart` | `fixtures/subtitle_probe.dart` | 同上（`until` / `trackRows` / `probeRow`） | ✓ WIRED | 源码命中 |
| `sub_redecode_probe_test.dart` | `native/mpv/sub/dec_sub.c` | 根因链锚点 `:321/:327/:350/:413` | ✓ WIRED | 锚点在 vendored 树命中（探针只观测） |
| `sub_redecode_probe_test.dart` | `fixtures/subtitles/README.md` | `embeddedFixture('embedded_ass.mkv', 102783)` / `('embedded_srt.mkv', 102154)` | ✓ WIRED | 源码命中；字节数与样本实测一致 |
| `pgs_seek_probe_test.dart` | `fixtures/pgs/sub.sup` | `'test/fixtures/pgs/sub.sup'` → 完整性断言 + `sub-add` + `tryGetProperty('sub-start')` | ✓ WIRED | 源码命中；`dart test` cwd = 包根 |
| `pgs_seek_probe_test.dart` | `fixtures/subtitle_probe.dart` | `subStartEnd()` / `seekAndWaitRestart()` / `until()` / `probeRow()` | ✓ WIRED | 源码命中 |
| `sub_regression_guard_test.dart` | `lib/src/player/player.dart` | 守卫读 `Player` 默认 options 不得设 `target-colorspace-hint` | ✓ WIRED | `target-colorspace-hint` 命中；`player.dart` 相对 37d7f15 零改动 |
| `sub_webvtt_probe_test.dart` | `fixtures/subtitles/README.md` | `embeddedFixture('embedded_vtt.mkv', 102278)` | ✓ WIRED | 源码命中 |
| `tools/sub_lines_probe.c` | `.github/workflows/native-verify.yml` | sanitizers job 新步骤用 `-fsanitize=address,undefined` 编译并运行 | ✓ WIRED | pattern 在**目标**命中（工作流）；CI 三轮实跑留下 `SUBLINES-PROBE exit=1` |
| `tools/sub_lines_probe.c` | `native/mpv/include/mpv/client.h` | `#include <mpv/client.h>` + `-I native/mpv/include` | ✓ WIRED | 源码命中 |
| `fixtures/mem_probe_cell.dart` | `fixtures/subtitle_probe.dart` | 复用 `realBundleRequired` / `openAndWaitRestart` / `seekAndWaitRestart` / `probeRow` | ✓ WIRED | 源码命中 |
| `fixtures/mem_probe_cell.dart` | `lib/src/player/player.dart` | `Player.screenshot(includeSubtitles: true)`（player.dart:1321） | ✓ WIRED | 源码命中 |
| `evidence/ci-runs.txt` | `38-CONCLUSIONS.md` | 「CI 腿结论」每腿一行照抄归档行 | ✓ WIRED | `run=[0-9]+ conclusion=` 命中；四轮逐字 `diff` IDENTICAL |

### Data-Flow Trace（Level 4）

| Artifact | Data Variable | Source | Produces Real Data | Status |
|---|---|---|---|---|
| `sub_redecode_probe_test.dart` | `before` / `after` / `timePosAfter` / `afterRecover` | `player.mpv.getPropertyString('sub-text')` → `subTextLines()`（真实 libmpv 属性） | 是 | ✓ FLOWING |
| `sub_reload_probe_test.dart` | `sid` / `secondarySid` / `trackIds` / `selected` / `externalBasename` | `player.tracks.value`（`track-list` 事件投影）+ `getPropertyString('sid'/'secondary-sid')` | 是 | ✓ FLOWING |
| `pgs_seek_probe_test.dart` | `start` / `end` / `timePos` | `tryGetProperty('sub-start'/'sub-end')` + `player.position` | 是 | ✓ FLOWING |
| `sub_webvtt_probe_test.dart` | `subText` / `exact` / `metadataLeaked` | `getPropertyString('sub-text')` 与本文件自写 expected 比对 | 是 | ✓ FLOWING |
| `sub_regression_guard_test.dart` | `rawValue` / `playerValue` / `first` / `last` | `getPropertyString('target-colorspace-hint' / 'sub-text' / 'ffmpeg-version')` | 是 | ✓ FLOWING |
| `mem_probe_cell.dart` | `ws` / `pb` / `handles` / 斜率 | PowerShell `Get-Process -Id <pid>` → `WorkingSet64` / `PrivateMemorySize64` / `Handles` | 是 | ✓ FLOWING |
| `tools/sub_lines_probe.c` | `count` / `sid` / `rc` | `mpv_get_property("sub-lines", MPV_FORMAT_NODE, …)` | 是 | ✓ FLOWING |
| `38-CONCLUSIONS.md` | 13 行结论的证据列 | 本机 `evidence/*` 原始输出 + 四份 `ci-runs*.txt` + CI 作业日志 | 是 | ✓ FLOWING |
| `evidence/ci-runs*.txt` | 每腿 `run=<id> conclusion=<词>` | 编排者 `gh` 归档（`ci-watch*.txt` 的 candidate archive lines） | 是 | ✓ FLOWING |

无 STATIC / DISCONNECTED / HOLLOW_PROP。

---

## Behavioral Spot-Checks

本轮按边界**未运行**真实 bundle 的 `dart test` / `dart run`；下表是本轮实际执行的只读检查，以及「用归档的原始运行输出代替重跑」的证据位置。

| Behavior | Command | Result | Status |
|---|---|---|---|
| 两份保护面文件 format-clean | `dart format --output=none --set-exit-if-changed packages/mpv_kit/lib/src/core/mpv.dart packages/mpv_kit_video/lib/src/video_controller.dart` | `Formatted 2 files (0 changed) in 0.05 seconds.` / exit=0 / `git status` 无改动 | ✓ PASS |
| 探针 / 守卫 / 助手在 HEAD 上分析器干净 | `cd packages/mpv_kit && dart analyze --fatal-infos` | `Analyzing mpv_kit...` / `No issues found!` / exit=0 | ✓ PASS |
| 纯格式化零语义 | `git show 42a061a^:$f \| tr -d '[:space:]' \| sed -E 's/,([])}])/\1/g'` 与 `42a061a:$f` 同法后 `cmp` | 两文件均 IDENTICAL（38,280 B / 17,659 B） | ✓ PASS |
| 提交形状 | `git show --name-only --format= 42a061a` / `--numstat` | 恰两份文件；`7 6` / `3 3` | ✓ PASS |
| 零补丁 / 零 vendored 改动 | `git ls-files -- 'native/patches/0013-*'`；`git diff --name-only 37d7f15 -- native/patches native/mpv` | 两处均空 | ✓ PASS |
| 宿主文件 / evidence 零提交 | `git log 37d7f15..HEAD --name-only -- .claude .mimosa CLAUDE.md .mcp.json evidence .planning/phases/38-subi/evidence` | 空 | ✓ PASS |
| 无 tag / 分支未变 | `git tag --points-at HEAD`；范围内逐提交查 tag；`git rev-parse --abbrev-ref HEAD` | 空 / 空 / `feat/mpv-master-upgrade` | ✓ PASS |
| 手写 lib 零 `sub-lines` / 零内存旋钮 / 零 `target-colorspace-hint` | `grep -rn … packages/*/lib/`（排除 generated） | 三项均只命中 generated `options.dart` / `catalog.dart`（本阶段零改动） | ✓ PASS |
| 探针零 sleep / 零抑制注释 / 零 `sub-lines` 观测点 | `grep -n -e 'Future\.delayed' -e 'sleep(' -e 'Timer(' -e retry -e '// *ignore' -e ignore_for_file -e sub-lines`（8 个探针/助手文件 + `packages/mpv_kit/test/`） | 零命中（`check_patches.sh:51` 的 "retry" 是既有注释里的 git fetch 措辞，非测试重试） | ✓ PASS |
| PATCH-DRIFT 门禁在 HEAD 绿 | 归档 `.planning/tmp/p38/check-patches-after-in08.txt` / `check-patches-r2.txt`（IN-08 / IN-12 之后） | `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`（各一次） | ✓ PASS（本轮未重跑；见「未验证」U2） |
| P1 / P2 / P3 / P5 / P0 / 守卫在真实 bundle 上的运行期结果 | **本轮未重跑**；读 `evidence/p1-verify2.txt` / `p2-verify2-rerun-authorized.txt` / `p3-verify2.txt` / `p5-verify6.txt` / `p0-verify3.txt` / `guard-verify9b.txt` | 六份末行均 `All tests passed!`；行数 26 / 5 / 6 / 5 / 4 / 4 与结论表引用逐字一致 | ? SKIP（重跑被边界禁止；原始输出已核） |
| 探针在 CI 三平台腿上的运行期结果 | **本轮未重跑**；读 `.planning/tmp/p38/ci-watch4/log4-{macos,windows×2}.txt` | 六个 schema 行数与本机一致（4/26/5/6/5/4）；`🎉 371 tests passed, 2 skipped.`（三条腿同）；`Analyzing mpv_kit_libs... No issues found!` | ? SKIP（同上） |

### Probe Execution（Step 7c）

`find scripts -path '*/tests/probe-*.sh'` → 无命中；PLAN / SUMMARY 里没有 `probe-*.sh` 形式的可运行门禁脚本。本阶段的「探针」是 Dart 测试文件与一个 C 探针：

| Probe | Command | Result | Status |
|---|---|---|---|
| `tools/sub_lines_probe.c`（#19053） | 需 Linux + `-fsanitize=address,undefined` + instrumented libmpv；本轮环境（Windows / Git Bash）无法运行，边界亦禁止 | 第 4 轮 CI 原始日志 `ci-watch4/log4-sanitizers_.txt:2502-2530`：`SUBLINES-STEP write carrier.wav and empty.ass` → `SUBLINES-STEP loadfile carrier.wav replace` → `SUBLINES-STEP read sid` → `SUBLINES-STEP read sub-lines` → UBSan 报 `dec_sub.c:628:9: runtime error: null pointer passed as argument 1, which is declared to never be null`（栈 `#0 sub_get_lines dec_sub.c:628` → `#1 mp_property_sub_lines player/command.c:3582` → … → `#7 mpv_get_property player/client.c:1501` → `#8 probe tools/sub_lines_probe.c:239` → `#9 main tools/sub_lines_probe.c:280`）→ `SUBLINES-PROBE exit=1`；**没有** `SUBLINES-PROBE count=` 行（探针被 UBSan 中止） | ? SKIP（本进程未运行；CI 原始日志已核） |

---

## Requirements Coverage

计划 frontmatter 声明的 requirement ID 并集 = `SUBI-01…SUBI-08`（38-01: 01/07/08；38-02: 02/04；38-03: 02/04/06/07；38-04: 03；38-05: 04/05；38-06: 01/02/03/04）。`REQUIREMENTS.md` 映射到 Phase 38 的正是这 8 条 → **无孤儿、无遗漏**。

| Requirement | Source Plan | Description（摘要） | Status | Evidence |
|---|---|---|---|---|
| SUBI-01 | 38-01, 38-06 | 独立纯格式化提交（两份保护面文件、零语义、先于任何 `lib/` 功能改动；golden 全量 + 三平台 CI 复验；提交信息注明「纯格式化」） | ✓ SATISFIED | SC1 / T-01-1..3 / T-06-3；`42a061a` + PROOF 复算 + golden 三份证据 + 第 4 轮 `CHANNEL-SUITE` 三平台 green。`REQUIREMENTS.md:182` 已勾选 |
| SUBI-02 | 38-02, 38-03, 38-06 | 探针先行三项（#19022 / #16580 / #18676），各一个真实 bundle 复现探针，结论表「命中 / 不复现 + 证据 + file:line」 | ✓ SATISFIED | SC2 / T-02-2 / T-02-3 / T-03-1；结论表第 19 / 21 / 22 行 |
| SUBI-03 | 38-04, 38-06 | #19053 在 Linux CI sanitizers 上探针并记录各平台行为；结论只用于文档、不阻塞 | ✓ SATISFIED | SC3 / T-04-2..5；第 4 轮 UBSan 原文 + `SUBLINES-PROBE exit=1`；macOS / Windows 两段如实 UNVERIFIED（U7）；`sub-lines` getter 未暴露 |
| SUBI-04 | 38-02, 38-03, 38-05, 38-06 | 其余项逐项探针（#15172、#18286、libass 模糊临时内存、DirectWrite 泄漏；#19050 随 #19022；#19009 只记录；#18991 只在实测命中时 backport） | ✓ SATISFIED（含如实标注的 UNVERIFIED 子范围） | SC3 / T-02-2 / T-03-2 / T-03-3 / T-05-1..2；结论表第 20 / 24 / 25 / 26 / 27 / 28 行。子范围：#15172 样式级 → 人工项；#19050 播放中变体与内嵌变体未探（UNVERIFIED）；模糊内存真实尺寸 UNVERIFIED（→ Phase 41）；DirectWrite 句柄增长「观察、未判定」（→ Phase 41）；#18991 未命中故不 backport |
| SUBI-05 | 38-05 | 每项处置按严格阶梯执行并留证（Dart 规避 → 文档化 → 已合并 backport 为 `0013-*.patch` → 未合并 PR 停下呈报 → libass 旋钮 + 文档） | ✓ SATISFIED | SC4 / T-05-4 / T-05-5；13 行阶梯落点列；零 `0013-*`、零 vendored 改动；停点 (a) 未触发并留证；`ladder-default` 用户裁定留档 |
| SUBI-06 | 38-03 | 已知不受影响项留回归守卫（#18532 / #18856 仅 FFmpeg 9、#18286 默认 SDR 路径） | ✓ SATISFIED | SC5 / T-03-3；P6 / P7 断言型守卫，两个 FFmpeg 分支都有运行期证据（本机 FFmpeg 8.1.3 + 第 2 轮 Linux 腿 FFmpeg 6.1（libavformat 60.16.100）+ 第 4 轮 Linux 腿 FFmpeg 6.1（`ffmpeg-version` = `6.1.1-3ubuntu5`） + 第 4 轮三条 FFmpeg 9.1 腿）。P7 按用户 2026-12-31 裁定分流——这是对 38-03 禁令「不得为让守卫通过而改判据」的一次**用户裁定的修正**，两个方向都仍是断言（不是弱判据） |
| SUBI-07 | 38-01, 38-03 | PGS 位图字幕样本（裁定 A）：人工审查 `make-sup.py` 后在独立空目录 `python -I` 运行；脚本不入库；合成 `.sup` 作为 fixture 入库 | ✓ SATISFIED | SC5 / T-01-5 / T-03-1；1,683 B / sha256 / `PG` / 24 段 / DTS 全 0；与编排者副本 `cmp` IDENTICAL；零 `make-sup.py`；README 记来源 / 审查日期 / 局限 |
| SUBI-08 | 38-01 | 补丁门禁本地可用性：`diff -r` 加 `--exclude=.mimosa`（不改门禁语义），改后本地跑出 `PATCH-DRIFT OK base=b0841e8… patches=7` 留证 | ✓ SATISFIED | SC5 / T-01-4；`check_patches.sh:14/:75-90/:91`；红/绿两份原始输出；`.gitignore` 未改；零 `.mimosa` 跟踪文件；IN-08 / IN-12 两次加固后仍绿 |

**8/8 SATISFIED**（`REQUIREMENTS.md:420-427` 八行均为 `Complete`，与本轮核实一致）。

---

## Prohibitions（must-NOT）判定 — 36 条，全部 `verification: judgment`

按 ADR-550 D4：本轮是**自治运行**，因此记录**非权威**的 LLM-judge 判定，并对无法从仓库观察的条目打 `unverified-prohibition — human review recommended` 标记。36 条中 **25 条可从仓库 / git / grep 客观判定为「未违反」**，**11 条含无法独立核实的执行器行为面**（⚠️）。

| # | 禁令（摘要） | 判定 | 证据 / 标记 |
|---|---|---|---|
| 01-P1 | 不得对 `lib/` 做纯格式化以外的任何改动 | ✓ 未违反 | 范围内 `packages/*/lib` 只有 `42a061a` 一条提交；去空白 + 去尾逗号后逐字节相同 |
| 01-P2 | PGS 生成脚本、ffmpeg/ffprobe 二进制、源字幕文本不得入库 | ✓ 未违反 | `git ls-files` 零 `make-sup.py`、零 ffmpeg/ffprobe 二进制、零 `.ass/.srt/.vtt`（只有 `sub.sup` 与三个 `.mkv`） |
| 01-P3 | 不得把 `.mimosa` 写进 `.gitignore` / 不得跟踪 `.mimosa` / 不得加 `.mimosa` 之外的排除项 | ✓ 未违反 | `.gitignore` 零改动；零 `.mimosa` 跟踪；`diff -r` 排除项恰为 `.git` / `.gitignore` / `.mimosa` |
| 01-P4 | 不得对 PotPlayer 二进制做逆向 | ⚠️ 部分不可核实 | 阶段 diff 零 PotPlayer 相关文件（可观测面未违反）；「未做逆向」这一过程不可观察 → `unverified-prohibition — human review recommended` |
| 01-P5 | 不得新建/切换分支、不推送、不打 tag、不发布 | ⚠️ 部分不可核实 | 分支仍 `feat/mpv-master-upgrade`、零 tag（可观测面未违反）；推送确实发生过（U-B = push，由编排者按用户裁定执行）——「执行器未推送」不可独立核实 → 标记 |
| 01-P6 | 不得把宿主文件带进任何提交 | ✓ 未违反 | 零提交含 `.claude/` / `.mimosa/` / `CLAUDE.md` / `.mcp.json` / `evidence/` |
| 01-P7 | 不得用 sleep / retry / 重跑直到绿；门禁红 → 立即停下汇报 | ✓ 未违反 | 探针零 sleep / 零 `Future.delayed` / 零 `Timer`；38-01 的 `*-tracer-rerun.txt` 是提交后 tracer 反馈门（首次即绿）；38-02 唯一一次重跑经停点呈报 + 编排者裁定授权（`p2-verify2-rerun-authorized.txt` 文件名即授权） |
| 02-P1 | 不得携带未合并上游 PR（#19054 / #19057 / #18911）或落 `0013-*` | ✓ 未违反 | 零 `0013-*`；仓库内这三个 PR 号只出现在注释 / README 文字里 |
| 02-P2 | 不得暴露 `sub-lines` getter；探针不得用 `sub-lines` 当观测点 | ✓ 未违反 | 手写 lib 零引用；Dart 探针零 `sub-lines`；`options.dart` 无 `subLines` 常量 |
| 02-P3 | 不得用 sleep / 延时 / retry / 重跑直到绿；前提不成立时停下报告，不改判据 | ✓ 未违反 | 同 01-P7；38-02 任务 3 首次红 → 停下呈报 → 裁定只加一处事件驱动有界等待 → 授权重跑一次；判据 / schema / 样本未动（38-02-SUMMARY:292/:338） |
| 02-P4 | 不得改 `packages/*/lib/`、`native/`、`.github/`、`dart_test.yaml`、`pubspec.yaml`、`analysis_options.yaml` | ✓ 未违反 | 38-02 三次提交只新增 `packages/mpv_kit/test/**`；这些文件全程零改动 |
| 02-P5 | 执行器不得运行 `gh` / code-review-graph / Mimosa，也不得声称自己跑过 | ⚠️ 不可核实 | 仓库不留痕迹；SUMMARY 声明未跑（38-02-SUMMARY:296 起「上游状态复核」由编排者做）→ `unverified-prohibition — human review recommended` |
| 02-P6 | 不得新建/切换分支、不推送、不打 tag、不发布；不得把宿主文件带进提交 | ✓ 未违反（可观测面） | 分支 / tag / 宿主文件三项均核过 |
| 02-P7 | 不得运行 ffmpeg / ffprobe 或任何第三方脚本；不得改写 / 重新生成 fixtures 样本 | ⚠️ 部分不可核实 | 样本零改写（六个样本与编排者副本 `cmp` IDENTICAL，且 38-01 之后零改动）✓；「未运行过 ffmpeg」不可观察 → 标记 |
| 03-P1 | 不得削弱回归守卫：P6 / P7 必须断言具体值、不得加会 skip 的 tag、不得为让守卫通过而改样本或判据 | ✓ 未违反 | `expect(rawValue, 'auto')` / `expect(first, contains(_firstLine))` / `expect(first, isNot(contains(_firstLine)))` / `expect(last, contains(_finalLine))`（两分支）；`dart_test.yaml` 零改动；样本零改动。P7 版本分流是**用户 2026-12-31 裁定**（非执行器自行改判据），且两个方向都仍是断言 |
| 03-P2 | 不得为校验 sha256 新增任何 pub 依赖 | ✓ 未违反 | `packages/mpv_kit/pubspec.yaml` 零改动；完整性断言只用字节数 + 结构魔数 |
| 03-P3 | 不得把本机 pin bundle 的结论写成 CI 六腿的结论（也不得反过来） | ✓ 未违反 | 13 行证据列前缀全部是 `本机 pin bundle:` 或 `CI 腿:`，两者不混写 |
| 03-P4 | 不得携带未合并上游 PR（含 #18911）；不得改 `packages/*/lib/`、`native/`、`.github/` | ✓ 未违反 | 零 `0013-*`；38-03 三次提交只新增 `packages/mpv_kit/test/**` 三个文件 |
| 03-P5 | 不得用 sleep / 延时 / retry / 重跑直到绿；不得运行 `gh` / code-review-graph / Mimosa；不得推送 / 打 tag / 发布 / 建分支；不得把宿主文件带进提交 | ⚠️ 部分不可核实 | sleep / 分支 / tag / 宿主文件四项已核 ✓；`gh` / Mimosa / 推送三项不可观察 → 标记 |
| 03-P6 | 不得运行 ffmpeg / ffprobe；不得改写 / 重新生成 fixtures 样本 | ⚠️ 部分不可核实 | 样本零改写 ✓；ffmpeg 运行不可观察 → 标记 |
| 04-P1 | 不得偏离用户已给出的裁定（a-prime）：只执行 A′ | ✓ 未违反 | 产物只有 `tools/sub_lines_probe.c` + 工作流一步；无 a-prime-plus-six / E / A / B / D 的任何文件 |
| 04-P2 | 不得让新步骤把探针退出码 / sanitizer 输出当门禁；不得让 `set +e` 包住编译行 | ✓ 未违反 | 编译行在 `set +e` 之前；`set +e` 只包 `timeout -k 10 120 "$PWD/sub_lines_probe"`；末命令是 `echo`（步骤恒绿）；第 2–4 轮 `sanitizers` 腿在探针 `exit=1` 下仍 green |
| 04-P3 | 不得把探针放进 `native/tests/`；不得改 `native/tests/`、`native/patches/`、`native/mpv/`、`packages/*/lib/` | ✓ 未违反 | `git diff --name-only 37d7f15..HEAD -- native/tests` 为空；vendored / patches 零改动 |
| 04-P4 | 不得暴露 `sub-lines` getter；除本探针外任何代码不得读 `sub-lines` | ✓ 未违反 | 同 02-P2 |
| 04-P5 | 不得推送 / 派发工作流；不得新建/切换分支、打 tag、发布；不得把宿主文件带进提交 | ⚠️ 部分不可核实 | 分支 / tag / 宿主文件 ✓；「执行器未推送 / 未派发」不可观察（实际推送由编排者按 U-B 裁定执行）→ 标记 |
| 04-P6 | 非 A′ 选项不在本计划集内产出任何文件；不在六条普通 Dart 腿新加读 `sub-lines` 的 Dart 探针 | ✓ 未违反 | 无非 A′ 产物；`packages/mpv_kit/test/` 零 `sub-lines` |
| 05-P1 | 不得把任何内存旋钮写进 `Player` 默认值或任何手写 lib 代码 | ✓ 未违反 | 手写 `packages/*/lib` 零 `sub-blur` / `sub-gauss` / `subBlur` / `subGauss`；`player.dart` 零改动 |
| 05-P2 | cell 不得对内存数值做断言或设阈值；不得用固定时长等待；不得引入测试框架或任何新 pub 依赖 | ✓ 未违反 | `mem_probe_cell.dart` 零 `expect(` / 零 `assert(`；零 `Future.delayed` / `sleep`；imports 无 `package:test`；pubspec 零改动 |
| 05-P3 | 不得在检查点之前写结论表的阶梯落点；不得把 CLAIMED 写成 VERIFIED；不得把「因环境没跑」的项写成已验证 | ✓ 未违反 | 13 行标签体系核过：#19053 的 macOS / Windows 两段如实 UNVERIFIED；#19050 的播放中 / 内嵌变体如实 UNVERIFIED；模糊内存真实尺寸如实 UNVERIFIED；DirectWrite 句柄「观察、未判定」；上游陈述一律 CLAIMED |
| 05-P4 | 不得携带未合并上游 PR（含 #18911、#19054）；不得新建 `0013-*`；不得改 `native/`、`packages/*/lib/`、`.github/` | ✓ 未违反 | 同 02-P1 / 04-P3 |
| 05-P5 | 不得编辑 ROADMAP.md / REQUIREMENTS.md / STATE.md；不得推送 / 打 tag / 发布 / 建分支；不得把 `.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、`evidence/` 带进提交 | ⚠️ 部分不可核实 | 提交内容 ✓（零宿主文件 / 零 evidence）；但 `ROADMAP.md` / `REQUIREMENTS.md` 在阶段内**确实被改过**（`046eb69`、`047425d` 等记账提交）——38-05-SUMMARY:49 声明「执行器没有写 STATE.md / ROADMAP.md / REQUIREMENTS.md、没有做记账提交…归编排者」，此归属无法从 git 独立核实 → 标记 |
| 06-P1 | 执行器不得 `git push`、不得 `gh workflow run` / `gh run` / `curl` | ⚠️ 不可核实 | 仓库不留痕迹 → `unverified-prohibition — human review recommended` |
| 06-P2 | 不得打 tag、不得发布、不得新建/切换分支、不得强推、不得推任何 tag | ✓ 未违反（可观测面） | 零 tag；分支未变；无强推 / 推 tag 的可观察痕迹 |
| 06-P3 | 不得把红的 CI 腿写成绿、把没跑写成跑过；红的腿不得在本计划里改代码去凑绿 | ✓ 未违反 | 四轮归档与结论表逐字相同；Intel 腿四轮均如实记 `failed`；第 1 轮两条 macOS 如实记 `cancelled`（并写明「没有判定，不写成绿」）；第 3 轮 `integration-test` 如实记 `skipped`；红腿之后的代码改动是探针缺陷修复与用户裁定的 P7 分流（两个方向都仍是断言），不是「凑绿」 |
| 06-P4 | 不得把 `.claude/`（含 `.claude/skills/`）、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、`evidence/` 带进任何提交；不得编辑 ROADMAP / REQUIREMENTS / STATE | ⚠️ 部分不可核实 | 提交内容 ✓；编辑归属同 05-P5 → 标记 |
| 06-P5 | PotPlayer 禁止逆向；Mimosa 结论不完整时不得宣称项目安全 | ✓ 未违反（后半）/ ⚠️（前半） | `38-SECURITY.md:15` 明确写「**不是全量漏洞扫描，不对「项目整体安全」下结论**…Mimosa 的 pre-push 扫描两次都没有得到完整结论（`scanner_enobufs`…），因此本文件不写「项目安全」」✓；PotPlayer 逆向不可观察 → 标记 |

**汇总：25 条判定为「未违反」（有仓库 / git / grep 证据）；11 条含 `unverified-prohibition — human review recommended` 标记（01-P4、01-P5、02-P5、02-P7、03-P5、03-P6、04-P5、05-P5、06-P1、06-P4、06-P5）。** 这 11 条已并入 frontmatter `human_verification` 的第 6 项。

---

## Anti-Patterns / Findings

| # | File | Line | Pattern | Severity | Impact |
|---|---|---|---|---|---|
| F1 | （阶段全部 19 个实现文件） | — | 债务标记 `TBD` / `FIXME` / `XXX` | 无（零命中） | 债务标记门通过 |
| F2 | （阶段全部 19 个实现文件） | — | `TODO` / `HACK` / `PLACEHOLDER` | 无（零命中） | — |
| F3 | （8 个探针 / 助手 / cell 文件） | — | 分析器抑制注释 `// ignore:` / `ignore_for_file` | 无（零命中） | — |
| F4 | `tools/check_patches.sh` → `evidence/patch-drift-red.txt` | — | 计划写的字面串 `Only in native/mpv: .mimosa` 与实际输出 `Only in /d/mpv_kit/native/mpv: .mimosa` 不是逐字子串（绝对路径前缀） | ℹ️ Info | 语义满足（改前红、改后绿、`.mimosa` 误报已消除）；仅字面措辞差异 |
| F5 | `38-02-SUMMARY.md` | 245 | 预实测「外挂 28 条 / 内嵌 8-8 命中」与执行期「外挂 15 行 / 4 行 hit:true」行数不同 | ℹ️ Info | 执行器按实质（外挂不复现、内嵌命中、轻推回位有效）判定为「一致（情形 (i)）」并留档；行数差异源于探针形状不同（预实测是临时脚本、入库探针是固定键集）。计划停点条件是「结果不一致 → 停下报告」，此处未触发停点、编排者未推翻 |
| F6 | `38-CONCLUSIONS.md` | 211（原 209） | **已解决（`94f1b1b`）**：原文「除 Intel 腿外 16 条全绿」已改为「**16 条腿里 15 条绿**（12 条 native-verify job 腿 + 3 条 `CHANNEL-SUITE`）」；`ROADMAP.md:875` 同步改为「16 条腿里 15 条绿」 | ✓ RESOLVED | 本轮复算：`evidence/ci-runs-round4.txt` 17 行 = 13 条 `native-verify.yml/` job 腿（12 green + Intel failed）+ 3 条 `CHANNEL-SUITE`（green）+ 1 条 `SUBLINES-PROBE exit=1` 记录行；`grep -c 'conclusion=green'` = **15**；`ci-intel/jobs-52928217507.json` 共 **13** 个 job（12 `completed/success` + `macos (macos-15-intel, true)` `completed/failure`）。括号构成歧义见 F14 |
| F7 | `38-CONCLUSIONS.md` | 211（原 209） | **已解决（`94f1b1b`）**：run 级结论由推导改为观测，并新增「run 级结论（2026-12-31 18:05 观测，`gh run view --json status,conclusion`）」一段 | ✓ RESOLVED | 本轮独立复核保存的快照：`ci-intel/run-52928217507.json` = `"status":"completed","conclusion":"success"`（`headSha 56ee9be`）；`ci-intel/run-52920857502.json` / `run-52925929781.json` = `completed/failure`；`ci-intel.txt` 末行 `18:05:16 iter=99 pending=0 52920857502=[completed failure] 52925929781=[completed failure] 52928217507=[completed success]`。文档里 8 个 run 级结论（native-verify 4 个 + flutter-plugin 4 个）与 3 个 ci-intel JSON + 5 个 `ci-watch*/run-*.txt` 快照全部一致。初验 F7 指出的「运行中快照」是 16:14 / 16:28 的旧快照，现已被 18:04–18:05 的完成态快照取代 |
| F8 | `evidence/ci-runs*.txt`（3 条 `CHANNEL-SUITE` 行） | — | 归档 token 未按 38-06 规定的机械编码（`<workflow 文件名>/<job id>_<矩阵值>`）：实际写成 `CHANNEL-SUITE linux`（无 workflow 前缀、语义标签）；`ci-watch.txt` 的 candidate 行是 `flutter-plugin.yml/build_ubuntu-24.04_linux` | ℹ️ Info | 3 条腿无法机械回溯到 job id；但 run id 与结论词可核（`jobs-52928222332.txt` / `ci-watch.txt` 三 job 全 `success`）。结论表已在第 1 轮小节写明「13 条 native-verify.yml job 腿 + 3 条 CHANNEL-SUITE」 |
| F9 | `38-SECURITY.md` | 85-95 / 104（原 15） | **已解决（`94f1b1b`）**：新增「范围补充（2026-12-31，编排者）」一节（覆盖 `046eb69..a054c06` 的 15 个实现提交）+ 第二条审计行 | ✓ RESOLVED | 本轮独立复算该节全部 L1 断言：`git rev-list --count 046eb69..a054c06` = 26（15 实现 + 11 文档）；非 `.planning` 改动文件恰 **9** 个且全在测试 / 工具 / 工作流；`git ls-files 'native/patches/0013-*'` = 0；`git diff --name-only 046eb69 HEAD -- native` = 0；宿主文件 / evidence 提交 0；`git tag --points-at HEAD` = 0；手写 `packages/*/lib` 零处 `sub-lines`、零处内存旋钮；`pubspec.yaml` ×3 / `dart_test.yaml` / `analysis_options.yaml` / `.gitignore` 零改动；`threats_open` 仍是 0。**上一轮指出的「全部 `.dart`（含未跟踪）零处带引号的 `sub-lines`」过宽表述已由 `5065772` 修正**（改为排除 `generated/`），本轮复核成立：全部 `.dart` = 1 处（`generated/catalog.dart:474` 文档条目）、排除 `generated/` = 0 处；不影响任何威胁处置 |
| F10 | `38-CONCLUSIONS.md` | 26 / 27 | 内存两行如实标注「证据文件对应 `89d9f8d` 版 cell（IN-05 `b8467b7` 的非 Windows 守卫在 Windows 上是空操作，之后两道计时门未重跑）」（覆盖审计 G4） | ℹ️ Info | 本轮核实 `b8467b7` 的改动是 `if (!Platform.isWindows) { … exit(77); }`，插在 `realBundleRequired()` 之前 → 在测量所用的 Windows 宿主上确为空操作，记录的数值对当前 cell 仍然适用 |
| F11 | `packages/mpv_kit/lib/src/generated/catalog.dart` | 474 / 479 / 480 | `MpvCatalogEntry('sub-lines', …, writable: false)` 被动文档条目 | ℹ️ Info | 不是 getter、不是读路径（`options.dart` 无 `subLines` 常量；手写 lib 零引用）；两个 generated 文件本阶段零改动。裁定 ①「不暴露 `sub-lines` getter」成立 |
| F12 | 工作树 | — | `M .planning/state.json`、`M example/.claude/state/last-session-id.json`、`M packages/*/.claude/state/runtime-reactive.jsonl` + 若干未跟踪宿主目录（`.claude/`、`.mimosa/`、`CLAUDE.md`、`.mcp.json`、`evidence/` 等） | ℹ️ Info | GSD 宿主状态文件，非本轮验证产生（本轮只跑只读命令与 `dart analyze`）；它们未被提交，符合宿主文件零提交守护 |
| F13 | 本地未推送的提交 | — | 本地有若干**纯文档**提交未推送；数量与哈希以 `git log --oneline origin/feat/mpv-master-upgrade..HEAD` 为准（数量随每次提交变化，报告里不再写死）。初验时远端 head 为 `d294bd1`，本轮复核时远端 head 未变 | ℹ️ Info | 不影响目标达成判断；如实记录。**本轮未推送、未提交任何东西**（只写本报告） |
| F14 | `38-CONCLUSIONS.md` | 211 | **已解决（`5065772`）**：原括号「12 条 native-verify job 腿 + 3 条 `CHANNEL-SUITE`」的构成歧义已消除，现措辞为「13 条 native-verify job 腿里 12 条绿 + 3 条 `CHANNEL-SUITE` 全绿；第 13 条 job 腿就是 record-only 的 Intel 腿」 | ✓ RESOLVED | 本轮复核：`evidence/ci-runs-round4.txt` = 13 条 `native-verify.yml/` job 腿（12 green + 第 8 行 Intel `conclusion=failed`）+ 1 条 `SUBLINES-PROBE exit=1` 记录行 + 3 条 `CHANNEL-SUITE`（全 green）；`grep -c 'conclusion=green'` = 15。总构成与绿腿构成两种读法现在一致；结论本身与 `jobs-52928217507.json`（13 个 job）一致 |

**无 🛑 Blocker。**

---

## 未验证 / 无法验证（Explicitly Not Verified）

| # | 项目 | 为什么无法验证 | 影响 |
|---|---|---|---|
| U1 | 真实 bundle 探针 / 守卫 / mem cell 的**独立重跑** | 派发边界明确禁止（本轮是目标验证，不是执行验证） | 探针运行期结果依据**本轮直接读到的原始输出**（`evidence/p*.txt`）与**原始 CI 作业日志**（`ci-watch4/log4-*.txt`）判定，不是执行器叙述；行数与引用值逐字核对过。但没有本进程的执行证据 |
| U2 | `tools/check_patches.sh` 的本轮重跑 | 脚本会 clone 上游 base 到临时目录（网络 + 写临时文件），超出「只读」边界 | 依据三次既有绿输出（含 IN-08 / IN-12 之后两次）+ 四轮 CI `patch-drift` 腿全 green |
| U3 | `tools/sub_lines_probe.c` 的本进程运行 | 需 Linux + `-fsanitize=address,undefined` + instrumented libmpv；本机是 Windows | 依据第 4 轮 CI 原始日志（UBSan 原文 + 栈 + `SUBLINES-PROBE exit=1`） |
| U4 | 38-04 的 MSVC `/W4 /WX /Zs` 语法检查 | 本机 Git Bash 无 `cl`；边界亦未授权 | 已被更强的 CI 证据覆盖：Linux 上 `-std=c11 -Wall -Wextra -Werror` 编译通过并运行（第 2–4 轮） |
| U5 | native-verify run 52928217507 的 **run 级** `conclusion=success` | **已解决**：`ci-intel/run-52928217507.json`（18:05 快照）= `"status":"completed","conclusion":"success"` | 不再是「推导」：run 级结论已观测，并与 `ci-intel.txt` 末行、13 个 job（12 success + Intel record-only failure）一致 |
| U6 | 第 4 轮 **Linux 腿**的 P7 读数（本行原写「FFmpeg 7」，本轮更正为 FFmpeg 6.1） | **已解决**：`ci-watch4/log4-linux.txt` 已归档 | `:3220` p7-first `"subText":"First line"`（`"ffmpeg":"6.1.1-3ubuntu5","ffmpegMajor":6,"dropsFirstLine":false`）、`:3221` p7-final `"subText":"Final line"`、`:1353` `Run-time dependency libavformat found: YES 60.16.100`、`:3244` `🎉 371 tests passed, 2 skipped.`；FFmpeg < 9 分支现有本机 8.1.3 + 第 2 轮 Linux 6.1 + 第 4 轮 Linux 6.1 三处运行期证据 |
| U7 | 第 4 轮 **Intel 腿**的 `conclusion=failed` 原始日志 | **已解决**：`ci-intel/log-intel-{52920857502,52925929781,52928217507}.txt` 已归档（不入库） | 三份日志均含 `##[error]The `brew link` step did not complete successfully` 与 `The formula built, but is not symlinked into /usr/local`；round-4 Intel job 的 steps = `Install dependencies=failure`，`Build libmpv` / `ABI audit` / `Dart tests (mpv_kit, mpv_kit_libs)` 等全部 `skipped`；耗时 2h37m / 2h19m / 1h47m 与 `startedAt`→`completedAt` 一致。**注意**：本表的 U7 指 Intel 腿日志；`38-CONCLUSIONS.md` 的 #19053 行写的「（U7，本选项无记录点）」是 38-04 自己的 U7 编号（macOS / Windows 无记录点），两者不是同一项，后者仍为 UNVERIFIED |
| U8 | 11 条判断层禁令的执行器行为面 | 仓库不留痕迹（见 Prohibitions 表 ⚠️ 行） | 已打 `unverified-prohibition — human review recommended` 标记并进 `human_verification` 第 6 项 |
| U9 | G1（`MPV_KIT_REQUIRE_LIBMPV=1`）的绿路径 / throw 路径 | 用户 2026-12-31 裁定「加上并推送，不单独跑轮」；`d294bd1` 晚于第 4 轮 head `56ee9be` | 记为「**已修、未由 CI 验证**」（不是「已验证」）；作为 T-02-4 的 behavior-unverified 项 + `human_verification` 第 7 项 |
| U10 | 上游 issue / PR 的当前状态（#19009 OPEN、#19054 / #19057 / #18911 未合并、#18991 已合并） | 边界禁止运行 `gh` | 全部以 CLAIMED 标注（结论表已如实标注），本轮不复核 |

**已知事实（按派发说明，不作为缺口重复报告）**：Intel 腿四轮均 failed 于第 3 步 `Install dependencies`（Homebrew 在 Intel 跑机器上不再提供预编译包；后续步骤全部 skipped，没有编译或运行本仓库代码）；第 3 轮 Windows arm64 缩略图 H1（`thumbnail_test.dart:1716`，`video track reported duration 0 (D9)`）与字幕无关、第 1/2/4 轮通过，记为偶发；`#19053` 在 Linux sanitizers 上 VERIFIED、macOS(libSystem) / Windows(UCRT) 按设计无记录点（U7）；P7 守卫按 FFmpeg 版本分流是用户 2026-12-31 裁定；覆盖审计 `status: validated` / `nyquist_compliant: false`（PARTIAL）；安全审计 `threats_open: 0` 且明确不是「项目安全」的结论；`evidence/` 按设计不入库。

**第 4 轮「2 skipped」的核实**：三条腿的 `🎉 371 tests passed, 2 skipped.` 里的 2 个 skip 是既有的、与字幕无关的用例——`test/format_matrix_test.dart: format matrix (skipped)`（`Skip: MPV_KIT_FORMAT_SAMPLES not set`）与 `test/lifecycle_test.dart: (suite) (skipped)`（`Skip: RSS soak: run explicitly with dart test test/lifecycle_test.dart -t lifecycle --run-skipped`）。六个字幕 schema（`subi-p0-1` 4 行 / `subi-19022-1` 26 行 / `subi-16580-1` 5 行 / `subi-18676-1` 6 行 / `subi-15172-1` 5 行 / `subi-guard-1` 4 行）在三条腿上全部产出，与本机行数一致 → **字幕探针 / 守卫在第 4 轮没有 skip**。

---

## 后续阶段输入（本阶段已交付、Phase 39/40/41 直接引用）

- **Phase 39（SUBT-05 `reloadSubtitle`）**：#16580 命中 VERIFIED——重载主轨换 sid（1 → 3）、重载次轨把它提升为主轨并清空 `secondary-sid`（`"sid":4,"secondarySid":false`）、内嵌轨上 `sub-reload` 报错不可用。处置 = ① Dart 规避（重载后恢复两条选择；内嵌轨不照搬）。#18676 的文档配方「每次 seek 后 `sub-reload`」两半成立（reload / reload-again 都 `restored: true`），随 `reloadSubtitle` 文档一并落地。
- **Phase 40（SUBY-03 应用策略）**：#19022 内嵌变体命中 VERIFIED（E-A / E-S `3 → 1`），Dart 轻推 / 同位置单次 seek 回位有效（R / R2 `afterRecover: 3`）；#19050 外挂不复现、播放中变体与内嵌变体未探。FFmpeg ≥ 9 零时长 `Dialogue` 标记丢首句（末句仍在）需文档化为已知限制。
- **Phase 41（MEM-03 / MEM-08）**：PGS 样本（`fixtures/pgs/sub.sup`，DTS 全 0 的局限已记录）；模糊内存需 ≥720p/1080p 载体 + strip / yes 两段分进程重测；DirectWrite 句柄随访需 ≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照。
- **Phase 43（REL-13 / UPSTREAM.md）**：零 `0013-*.patch`（补丁数写死处无需更新）；各目录 `.mimosa/` 清理归 REL-13。

---

## Gaps Summary

**无缺口（`gaps` 为空）。** 36 条 must-have truths 中 35 条 VERIFIED、1 条 PRESENT_BEHAVIOR_UNVERIFIED（38-02 零掩盖条款 c：缺库 + `MPV_KIT_REQUIRE_LIBMPV=1` → 失败而不是跳过——代码与接线都在、从未被执行过，用户裁定由下一次 CI 验证）；22 个 artifact 全部三级通过；17 条 key link 全部 WIRED；8 条 SUBI 需求全部 SATISFIED；无债务标记、无 STUB、无 ORPHANED、无未合并 PR 补丁、零 vendored 改动。

状态为 `human_needed` 而非 `passed`，原因有三：(1) 阶段末真实窗口里「用眼睛看」的 5 项（特效保真 / WebVTT `::cue` 样式级 / `\blur` 模糊观感 / PGS 真实显示 / #19022 内嵌命中与 Dart 规避的观感）按设计是人工验收项——所有探针都在 `vo=null` 下跑，只拿到属性值，没有任何画面证据；(2) 11 条判断层禁令的执行器行为面无法从仓库观察，按 ADR-550 D4 打 `unverified-prohibition — human review recommended` 标记；(3) 1 条 behavior-unverified 真理（T-02-4 条款 c / 覆盖审计缺口 G1）需人工或下一次 CI 确认。初验的 2 条 ⚠️ Warning 级观察（run 级 `success` 结论在本机归档中无据；「16 条全绿」计数应为 15 条绿腿）已由提交 `94f1b1b` 的修正 + 本轮增量复核**解决**（F6 / F7 / U5 / U6 / U7）；仍需编排者知悉的只剩 1 条「已修、未由 CI 验证」（G1）与 1 条 ℹ️ Info（F13：本地有未推送的纯文档提交，数量以 `git log --oneline origin/feat/mpv-master-upgrade..HEAD` 为准）。

---

_Verified: 2026-12-31T10:42:39Z_
_Verifier: Claude (gsd-verifier)_
_本报告未提交；提交由编排者负责。_
