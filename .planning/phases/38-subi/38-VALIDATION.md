---
phase: "38"
slug: "subi"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-28"
---

# Phase 38 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> 来源：`38-RESEARCH.md` `## Validation Architecture`（探针总表 P0–P12、Sampling Rate、Wave 0 Gaps、只能人工或只能 CI 的项）。运行期「命中 / 不复现」的**正式**结论由执行期入库的探针测试钉死。2026-12-28 的预实测结果（外挂不复现、内嵌命中、#18676 命中、`sub-reload` 配方等）记录在 `38-RESEARCH.md` 文末「裁定更新与探针事实补录」，**不替代**入库探针。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `package:test` 1.31.1（`packages/mpv_kit/test/`，`dart test`）；`flutter_test`（`packages/mpv_kit_video/test/`，SUBI-01 的通道套件复验）；C 探针（SUBI-03；U-A 已裁定方案 A′：`tools/sub_lines_probe.c` 用 CI 同一套 `-fsanitize=address,undefined` 编译并链接 instrumented libmpv，不在 ASan 下运行 Dart） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（tags `format` / `failure-injection` / `lifecycle`）；`analysis_options.yaml` 每包一份（strict 模式，零 `// ignore:`） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/<probe>_test.dart`（先在同一条 Bash 命令里导出真实 bundle 的三条 env：`PATH` 前置 hook 缓存 lib 目录、`MPV_KIT_LIBMPV_PATH`、`MPV_KIT_REQUIRE_LIBMPV=1`——`38-RESEARCH.md` CE-3） |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`（CI 写法 `.github/workflows/native-verify.yml:810`，coverage 门 ≥ 80% `:130`）；另 `cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test` |
| **Estimated runtime** | ~30 seconds / 探针文件（估计值，UNVERIFIED——在 P0 实测后回填；真实 bundle 探针不得用 sleep 等待） |

---

## Sampling Rate

- **After every task commit:** Run 该任务对应的探针文件 `dart test test/<file>` + `dart analyze --fatal-infos`
- **After every plan wave:** Run `cd packages/mpv_kit && dart test`（全套）+ `flutter test`（`packages/mpv_kit_video`）
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** ~60 seconds（全套运行时长以 Wave 1 首次全量实测为准）

---

## Per-Task Verification Map

> 任务 ID 写作「计划 / 任务序号」（如 `38-01 / T1`）；16 个任务全部有 `<automated>` verify 或本身是 `blocking-human` 检查点（2 个）。各任务的完整命令见对应 PLAN 的 `<verify>`。

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command（要点） | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|---------------------------|-------------|--------|
| `38-01 / T1` | 38-01 | 1 | SUBI-01 | T-38-01、T-38-05 | 两份保护面文件只做纯格式化：PROOF-A / PROOF-B（去全部空白 / 尾逗号后 `cmp` + 逗号计数）证明零语义；numstat `mpv.dart` 7/6、`video_controller.dart` 3/3；单独的 `style(…纯格式化…)` 提交，恰两份文件 | shell gate + PROOF + golden | `dart format --output=none --set-exit-if-changed`、PROOF 两条、golden 13 个 exe（`build/phase24/goldens/run_all.sh`）、通道套件、`git show --numstat` | 两份 Dart 文件已存在；golden 已存在 | ⬜ pending |
| `38-01 / T2` | 38-01 | 1 | SUBI-08 | T-38-02 | `tools/check_patches.sh` 只增加 `--exclude=.mimosa` 一个排除项并配理由注释；仓库零 mimosa 跟踪文件 | shell gate | 改前红 / 改后绿各一次 `bash tools/check_patches.sh`（经代理），末行 `PATCH-DRIFT OK base=<40 位 sha> patches=7`；`git ls-files` 零 mimosa | 已存在（`tools/check_patches.sh`） | ⬜ pending |
| `38-01 / T3` | 38-01 | 1 | SUBI-07 | T-38-03 | 复核过的合成 PGS 样本 + 三个实测过的合成内嵌字幕 MKV 入库；逐个 `cmp` + sha256 + 字节数比对；生成脚本、ffmpeg、源字幕文本都不入库 | shell gate | `cmp .planning/tmp/p38/sub.sup …`、`sha256sum`、README 锚点（`for t in … grep -q -F`）、`git ls-files '*make-sup.py*'` 为空 | ❌ W0（样本在本机 `.planning/tmp/p38/`，本任务落库） | ⬜ pending |
| `38-02 / T1` | 38-02 | 2 | SUBI-02（前提钉死） | T-38-06 … T-38-09 | 共享助手 + P0 前提测试：缺库即失败、等待全部有界、无 sleep / `Future.delayed` / `// ignore:`；助手不依赖 `package:test` | dart test | `dart test test/sub_probe_precondition_test.dart`（`subi-p0-1` 证据行 ≥ 4）+ 禁用写法 grep | ❌ W0 | ⬜ pending |
| `38-02 / T2` | 38-02 | 2 | SUBI-02、SUBI-04 | T-38-08 | P1 探针只观测、零产品改动；`expect` 只钉前提、不钉结论；十个探针键（A / B / C / D / N / S / E-A / E-S / R / R2） | dart test | `dart test test/sub_redecode_probe_test.dart`（`subi-19022-1` 行 ≥ 10）；`native/patches/0013-*` 为空；源码锚点行核对 | ❌ W0 | ⬜ pending |
| `38-02 / T3` | 38-02 | 2 | SUBI-02 | T-38-08 | P2 探针 #16580：`sub-reload` 对 `sid` / `secondary-sid` 的影响（外挂两轨 + 内嵌变体） | dart test | `dart test test/sub_reload_probe_test.dart`（`subi-16580-1` 行 ≥ 4，含 `"step":"5-embedded"`） | ❌ W0 | ⬜ pending |
| `38-03 / T1` | 38-03 | 3 | SUBI-02、SUBI-07 | T-38-11、T-38-12 | P3 探针 #18676：命中判据只看 `sub-start`；重载后等变化用「订阅先行 `observeProperty('sub-start')`」（编排者推导、**未测**，首测不通即停下报告）；按 `codec` 认 PGS 轨 | dart test | `dart test test/pgs_seek_probe_test.dart`（`subi-18676-1` 行 ≥ 6，六个探针键 fixture / sequential / seek / reload / reseek / reload-again） | ❌ W0 | ⬜ pending |
| `38-03 / T2` | 38-03 | 3 | SUBI-04 | T-38-11 | P5 探针 #15172：外挂 VTT 两个时间点 + 内嵌 VTT（variant = embedded） | dart test | `dart test test/sub_webvtt_probe_test.dart`（`subi-15172-1` 行 ≥ 4） | ❌ W0 | ⬜ pending |
| `38-03 / T3` | 38-03 | 3 | SUBI-06 | T-38-10 | P6 / P7 回归守卫：`expect` 断言具体值并带 `reason:`；`dart_test.yaml` / `pubspec.yaml` / `analysis_options.yaml` 零改动 | dart test | `dart test test/sub_regression_guard_test.dart`（`subi-guard-1` 行 ≥ 4） | ❌ W0 | ⬜ pending |
| `38-04 / T1` | 38-04 | 2 | SUBI-03 | T-38-13 | SUMMARY 记录 U-A 裁定：选项 id（`a-prime`）、用户原话、日期 | doc gate | `38-04-SUMMARY.md` 三个锚点 | ❌ | ⬜ pending |
| `38-04 / T2` | 38-04 | 2 | SUBI-03 | T-38-13 … T-38-16 | `tools/sub_lines_probe.c`（C11，返回 0/1/77）+ sanitizers job 新步骤（`set +e` 只包探针调用、`SUBLINES-PROBE exit=$rc`、同一套 sanitizer 标志与 `UBSAN_OPTIONS`）；手写 `packages/*/lib` 零处 `sub-lines`；保护面与 `tools/` 之外零改动 | shell gate + yaml 解析 + MSVC 语法检查 | `cl -nologo -std:c11 -W4 -WX -Zs`、`python -I` yaml 解析、`awk` 步骤块锚点、`git diff --name-only` 守护 | ❌ W0 | ⬜ pending（sanitizer 真实运行只能 CI，推送前「因环境没跑」） |
| `38-05 / T1` | 38-05 | 4 | SUBI-04 | T-38-17、T-38-18 | 内存观察 cell：只记录、不落旋钮；固定迭代次数、`timeout` 包住、无 sleep；PowerShell 命令串只替换一个 PID 占位 | `dart run`（非 `dart test`）+ PowerShell 采样 | `dart run test/fixtures/mem_probe_cell.dart blur 20`（sample ≥ 40 / summary ≥ 2 / delta ≥ 1）、`… directwrite 30`（sample ≥ 30 / summary ≥ 1）；两份原始输出 ≥ 2000 字节；手写 lib 零 `sub-blur` / `sub-gauss` | ❌ W0 | ⬜ pending |
| `38-05 / T2` | 38-05 | 4 | SUBI-02 … SUBI-07 的处置 | T-38-20 | 处置路线确认 + 停点 (a)（条件触发）：`gate="blocking-human"`、无 `auto_select`；探针命中且 Dart 规避不可行时由用户逐次决定 | 人工检查点 | —（无自动门；裁定记录进 SUMMARY） | — | ⬜ pending |
| `38-05 / T3` | 38-05 | 4 | SUBI-05 | T-38-19 | 结论表：13 行数据、六列表头、逐行 VERIFIED / CLAIMED / UNVERIFIED 标签、环境前缀 + `file:line`、「只关联 #19050」措辞；提交恰为该文件 | shell gate（11 条）+ awk | 见 38-05 `<verify>` 任务 3 | ❌ | ⬜ pending |
| `38-06 / T1` | 38-06 | 5 | SUBI-01（CI 腿） | T-38-21 | U-B 检查点：是否推送一次以复验 CI 腿——`gate="blocking-human"`，等用户一个字；未裁定 = no-push 分支 | 人工检查点 | —（无自动门） | — | ⬜ pending（**等用户裁定**） |
| `38-06 / T2` | 38-06 | 5 | SUBI-01、SUBI-03、SUBI-05 | T-38-21 … T-38-23 | 按裁定归档 CI 结论（push）或保持 `<MISSING>`（no-push）；收尾守护：零新分支、零 tag、零补丁、零 vendored mpv 改动、保护面只含两份纯格式化文件、宿主文件与证据目录不入库 | shell gate（12 条：5 条仅 push 分支（第 1–4、12 条）+ 1 条 `<MISSING>` 占位（第 5 条）+ 6 条常设守护） | 见 38-06 `<verify>` 任务 2 | ❌（push 分支） | ⬜ pending |

探针编号 ↔ 需求 ↔ 文件（来自 `38-RESEARCH.md` 探针总表）：

| 探针 | 需求 | 文件（研究推荐结构） | 运行环境 |
|---|---|---|---|
| P0 前提钉死 | ROUT-05 | `test/fixtures/subtitle_probe.dart` + `test/sub_probe_precondition_test.dart` | 本机 + 六条 CI Dart 腿 |
| P1-A/B/C/D/N/S（#19022 / #19050 家族，外挂）+ E-A / E-S（内嵌）+ R / R2（恢复） | SUBI-02、SUBI-04 | `test/sub_redecode_probe_test.dart` | 本机 + 六腿 |
| P2（#16580） | SUBI-02 | `test/sub_reload_probe_test.dart` | 本机 + 六腿 |
| P3（#18676） | SUBI-02、SUBI-07 | `test/pgs_seek_probe_test.dart` + `test/fixtures/pgs/sub.sup` | 本机 + 六腿 |
| P4（#19053） | SUBI-03 | `tools/sub_lines_probe.c`（U-A 已裁定 A′） | 只能 CI（sanitizers job） |
| P5（#15172 外挂 VTT + 内嵌 VTT） | SUBI-04 | `test/sub_webvtt_probe_test.dart` | 本机 + 六腿 |
| P6（#18286 默认 SDR）、P7（#18532 / #18856 守卫） | SUBI-06 | `test/sub_regression_guard_test.dart` | 本机 + 六腿 |
| P8（模糊临时内存）、P9（DirectWrite） | SUBI-04 | 非 `dart test`：`test/fixtures/mem_probe_cell.dart` + PowerShell 按 PID 采样 | 本机 Windows 真机 |
| P11（SUBI-01 纯格式化） | SUBI-01 | PROOF-A / PROOF-B + golden 13 套 + 通道套件 | 本机；三平台 CI 需推送 |
| P12（SUBI-08） | SUBI-08 | `bash tools/check_patches.sh`（经代理） | 本机（需网络） |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit/test/fixtures/subtitle_probe.dart` — 共享助手（订阅先行的 `PlaybackRestartEvent`、缺库即失败头、WAV / ASS 写出、`subTextLines`、`trackRows`）— 38-02 任务 1
- [ ] `packages/mpv_kit/test/fixtures/pgs/sub.sup` + `README.md` — 合成 PGS 样本（1,683 B，sha256 `f621317a…`，DTS 全 0 的局限写明）— 38-01 任务 3；样本已在本机 `.planning/tmp/p38/sub.sup`，2026-12-28 复核 sha256 一致
- [ ] `packages/mpv_kit/test/fixtures/subtitles/{embedded_ass,embedded_srt,embedded_vtt}.mkv` + `README.md` — 三个内嵌字幕样本（U-C 已裁定方案 (4)：仓库之外的便携版 ffmpeg 生成，只入库三个 MKV，逐个 sha256 / 字节数比对）— 38-01 任务 3；三个文件已在本机 `.planning/tmp/p38/fixtures/`，sha256 与 PLAN 清单一致
- [ ] P0 前提钉死测试 `test/sub_probe_precondition_test.dart`（`mpv-version` 含 0.42.0、`keep-open-pause` 的运行期效果、`vo=null` 下 `sub-text` 拉取有效）— 38-02 任务 1。预实测已钉（`38-RESEARCH.md` (C) U1 / U2：EOF 后 `pause` 延迟 388 ms 才置位 → 必须轮询；默认 `keep-open-pause=yes` 下 seek 回退不续播、设 `no` 则直接续播）；入库测试仍要跑一遍
- [ ] `tools/sub_lines_probe.c` + `.github/workflows/native-verify.yml` sanitizers job 新增一步（U-A 已裁定方案 A′）— 38-04 任务 2
- [ ] CI 推送 / 派发（编排者）— **U-B 仍未裁定**（等用户一个字；未裁定 = no-push 分支，CI 项保持 MISSING）

*现有基础设施不能覆盖全部需求：仓库现有字幕相关 Dart 测试只碰 `sub-delay` / `sub-visibility`，没有任何字幕内容断言（`38-RESEARCH.md` Q2）。*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| #19053 在 Linux sanitizers 上的行为 | SUBI-03 | 只能 CI：sanitizers job 当前只跑 `native/tests`（0 个字幕测试）；探针落点已裁定为方案 A′（U-A），需推送后才能派发 | 推送后由编排者派发，归档 sanitizer 日志原文；命中 = UBSan 报 `null pointer passed as argument 1`（`sub/dec_sub.c:628` / `:632`）并中止 |
| 三平台通道套件与六条 CI Dart 腿的结论 | SUBI-01 | 需要推送；U-B 仍未裁定（常设约束：没有用户明确决定不推送） | 用户裁定推送后编排者派发 `flutter-plugin.yml` / `native-verify.yml`，归档 run id 与各腿结论；未推送则记「因环境没跑（未推送）」 |
| DirectWrite 引用泄漏（Private Bytes 斜率） | SUBI-04 | 只能本机 Windows 真机取可靠数字（DirectWrite provider 只在 Windows bundle）；CI 腿不跑 | 38-05 任务 1 的 cell 打印自身 `dartvm.exe` PID → PowerShell `Get-Process -Id <pid>` 采样，N 次 create/dispose 为 X 轴；只记录是否线性增长 |
| libass 模糊临时内存量级 | SUBI-04 | 同上 | 38-05 任务 1 的 cell 在 `\blur` 重型 `.ass` 场景下采样 Working Set / Private Bytes；只记录量级，旋钮 `sub-blur` / `sub-gauss` 默认 0 不落地（裁定 ⑦） |

> 原「内嵌 ASS 轨的 MKV、内嵌 VTT 的 MKV 变体」一行已移出本表：U-C 已裁定方案 (4)，内嵌变体改为入库探针（`sub_redecode_probe_test` 的 `E-A` / `E-S`、`sub_webvtt_probe_test` 的 embedded variant），在本机与六条 CI Dart 腿上运行，不再是只能人工 / CI 的项。

---

## 裁定与基线重测记录（2026-12-28，编排者追加）

- **裁定**（原话与细节见 `38-RESEARCH.md` 文末 (A)）：U-A = 方案 A′；U-C = 方案 (4)；上限门 = 提供指导并重试（第 4 轮）；Phase 37 UAT 委托编排者自检（**仅限 Phase 37**，已关闭）。**U-B 仍未裁定**——推送是对外且不可逆的动作，等用户一个字。
- **预实测对验证策略的影响**（细节见 `38-RESEARCH.md` 文末 (C)）：
  1. #19022 / #19050 家族在**外挂**轨上 28 条全部不复现，在**内嵌**轨上命中（暂停态 seek 后 HARD 改写：3 行 → 1 行；60 秒样本靠近结尾处 3 行 → 0 行）→ P1 判据以入库的内嵌样本为准（10 秒样本上 seek / play 两种 4 / 4 命中）。
  2. #18676 在本 bundle 命中（8 次冷态精确 seek 全部读空）；`sub-reload` 能恢复当前档期、不挪位置，但 seek 到别的档期又读空。
  3. 单轨 `sub-reload` 后 `track-list` 内容不变 → `player.tracks` 不发事件 → 38-03 任务 1 的等待改为订阅先行 `observeProperty('sub-start')`（**未测**）。
  4. `ao=null` 下播放过之后再精确 seek，`time-pos` 偏低 0.15–0.18 秒 → 命中判据不能依赖 `time-pos`。
  5. 预实测里的对照项 `sub-font-size` 是在内嵌轨**已经被 HARD 打坏之后**量的，读数被污染。入库探针的 C 对照是独立 Player、从未打坏的状态开始量（38-02 任务 2 第 3 步），不受影响；但「内嵌轨只改字号 / 位置会不会丢行」此前没有干净数据 → 38-02 任务 2 的 C 增加一行内嵌变体（`variant: "embedded-ass"`），执行期出第一份证据。
- **基线重测**（HEAD `3d19ba9`；细节见 `38-RESEARCH.md` 文末 (D)）：六份计划 97 条 `<automated>` 门、92 条带注解，逐条原样执行后**全部与注解一致**（4 条「仅 push 分支」的门单独测）。重测期间改正：2 条注解口径、3 条红态会写文件的门、1 条文件缺失时退出码与注解不符的门；148 处注解提交号刷新。
- **校验器**：`verify plan-structure` × 6、`frontmatter validate --schema plan` × 6、`verify key-links` × 6、`check verify-failure-directions 38` 全部退出 0。`check verify-command-paths 38` 对本阶段 97 条门全部 `not_applicable`（检查器只认 `cd … &&` 开头或 `flutter test <路径>` 前缀两种形状）→ 该检查对本阶段**没有覆盖**，命令可运行性以上面的逐条重测为准。`check verify-failure-directions 38`：95 条 ok + 2 条 sentinel（`<MISSING>` 占位），0 阻断 / 0 警告。
- **仍未覆盖 / 保留**：入库探针一个都还没跑（上表全部 ⬜）；sanitizer 结论与 CI 腿结论在推送前一律 UNVERIFIED；`status` 保持 `draft`，待 `/gsd-validate-phase 38`。
- **独立检查第 4 轮与套用**（细节见 `38-RESEARCH.md` 文末 (E)）：`gsd-plan-checker` 给出 0 阻断 / 4 警告 / 9 提示；4 条警告与 8 条提示由编排者直接套用——38-04 的 C 探针加 `keep-open=yes`，没到达空轨读路径时返回 77（= 未覆盖，不得写成「无 sanitizer 报告」）；38-02 的 P2 两轨重载从「已预实测」收窄为「第一份运行期证据、只记录」；B 用例改标暂停态（#19050 的播放中变体未探）；38-04 任务 1 的门补上 `bash -n` 记录行。**套用后没有再做第 5 轮独立检查**，改后状态只有编排者复验（下一条）。
- **套用后的复验**（HEAD `3d19ba9`）：97 条门逐条原样重跑，退出码与注解全部一致（含改过命令的 38-04 任务 2 第 4 / 10 条、38-06 任务 2 第 10 条）；95 条可运行命令 `bash -n` 全部退出 0；`verify plan-structure` × 6、`frontmatter validate --schema plan` × 6、`verify key-links` × 6 全部退出 0；`check verify-failure-directions 38` 96 ok + 2 sentinel、0 阻断 / 0 警告；`check verify-command-paths 38` 仍全部 `not_applicable`（对本阶段没有覆盖）。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
