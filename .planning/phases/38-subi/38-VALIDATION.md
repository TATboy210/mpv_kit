---
phase: "38"
slug: "subi"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: validated
nyquist_compliant: false
wave_0_complete: true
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

**执行后状态（2026-12-31，validate-phase 覆盖审计）。** 上表的 ⬜ 是规划期快照，按「不回填历史」的规矩保留；执行后的真实状态如下：

| Task ID | 状态 | 证据 |
|---|---|---|
| `38-01 / T1` | ✅ green | `42a061a`；PROOF-A/B 四个退出码 0、numstat 7/6 与 3/3、golden 13 行 `rc=0` + 冻结清单 15 行 OK、通道套件 107 通过（38-01-SUMMARY） |
| `38-01 / T2` | ✅ green | `47acce0`；`PATCH-DRIFT OK base=b0841e8c… patches=7`（IN-08 `96a4fac` / IN-12 `edfd87d` 之后复跑仍绿） |
| `38-01 / T3` | ✅ green | `ca4bb57`；四个样本 sha256 / 字节数复核一致；`git ls-files '*make-sup.py*'` 与 `'*.exe' '*.dll'` 均为空 |
| `38-02 / T1` | ✅ green | `94e88f0`；P0 4 例（`subi-p0-1` 4 行） |
| `38-02 / T2` | ✅ green | `5825345`；P1 26 行（`subi-19022-1`） |
| `38-02 / T3` | ✅ green | `2736422`；P2 5 行（`subi-16580-1`，含 `5-embedded`） |
| `38-03 / T1` | ✅ green | `f46616f`；P3 6 行（`subi-18676-1`） |
| `38-03 / T2` | ✅ green | `de1de73`；P5 5 行（`subi-15172-1`） |
| `38-03 / T3` | ✅ green | `e99337a` → `d15e6d3`（按 FFmpeg 版本分流）→ `e8d27c2`（两个分支都断言末句）；本机 pin bundle 2 例通过；CI：Linux 腿（FFmpeg 7）首句在，FFmpeg 9.1 腿首句被丢而末句在（第 3 轮量到，第 4 轮起成为断言） |
| `38-04 / T1` | ✅ 裁定已记录 | U-A = A′（用户 2026-12-28），38-04-SUMMARY 三个锚点 |
| `38-04 / T2` | ✅ green | `623fd6f` → `b4ce5c2`（`-Wcomment` + `sub-file` 别名）→ `a74f693`（WR-01）→ `ea603d4`（IN-10）；本机 MSVC `/W4 /WX /Zs` 门 + 工作流锚点门；CI `sanitizers` 腿第 2 / 3 / 4 轮绿 |
| `38-05 / T1` | ✅ green | `de9b63e`（无效）→ `89d9f8d`（有效，40/40 行 `subText` 非空）；IN-05 `b8467b7` 之后两道计时门未重跑（该改动在 Windows 上是空操作），证据文件仍对应 `89d9f8d` 版 cell |
| `38-05 / T2` | ✅ 裁定已记录 | 用户 2026-12-29 `ladder-default`；停点 (a) 未触发 |
| `38-05 / T3` | ✅ green | `7db6f6b`；任务 3 的 11 道门（编排者独立复跑全局门 10–20 全绿） |
| `38-06 / T1` | ✅ 裁定已记录 | 用户 2026-12-29 `push`（「先推送git到github」） |
| `38-06 / T2` | ✅ green | `2e344f1`；11 道可运行门全绿（编排者独立复跑）；第 2–4 轮归档见 `38-CONCLUSIONS.md` 的 2026-12-31 更新 |

---

## Wave 0 Requirements

- [x] `packages/mpv_kit/test/fixtures/subtitle_probe.dart` — 共享助手（订阅先行的 `PlaybackRestartEvent`、缺库即失败头、WAV / ASS 写出、`subTextLines`、`trackRows`）— 38-02 任务 1（`94e88f0`；WR-03 / IN-09 修订 `aeaad10`）
- [x] `packages/mpv_kit/test/fixtures/pgs/sub.sup` + `README.md` — 合成 PGS 样本（1,683 B，sha256 `f621317a…`，DTS 全 0 的局限写明）— 38-01 任务 3（`ca4bb57`；审计复核 sha256 / 字节数一致）
- [x] `packages/mpv_kit/test/fixtures/subtitles/{embedded_ass,embedded_srt,embedded_vtt}.mkv` + `README.md` — 三个内嵌字幕样本（U-C 已裁定方案 (4)：仓库之外的便携版 ffmpeg 生成，只入库三个 MKV，逐个 sha256 / 字节数比对）— 38-01 任务 3（`ca4bb57`）
- [x] P0 前提钉死测试 `test/sub_probe_precondition_test.dart`（`mpv-version` 含 0.42.0、`keep-open-pause` 的运行期效果、`vo=null` 下 `sub-text` 拉取有效）— 38-02 任务 1（`94e88f0`；4 例通过）
- [x] `tools/sub_lines_probe.c` + `.github/workflows/native-verify.yml` sanitizers job 新增一步（U-A 已裁定方案 A′）— 38-04 任务 2（`623fd6f`；后续修订见上表）
- [x] CI 推送 / 派发（编排者）— 用户 2026-12-29 裁定 U-B = `push`；四轮 run：52370763709 / 52370771033、52920857502 / 52920862264、52925929781 / 52925934458、52928217507 / 52928222332（归档见 `38-CONCLUSIONS.md`）

*现有基础设施不能覆盖全部需求：仓库现有字幕相关 Dart 测试只碰 `sub-delay` / `sub-visibility`，没有任何字幕内容断言（`38-RESEARCH.md` Q2）。*

---

## Manual-Only Verifications

> 2026-12-31 更新：下表前两行原先「只能 CI / 需要推送」，现已由第 2–4 轮 CI 覆盖（归档见 `38-CONCLUSIONS.md`）；后两行已在本机 Windows 真机跑过（只记录）。仍然只能人工 / 后续阶段的项列在表后的「仍然人工」清单。

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| #19053 在 Linux sanitizers 上的行为 | SUBI-03 | 只能 CI：sanitizers job 只跑 `native/tests`（0 个字幕测试）；探针落点为方案 A′（U-A） | ✅ 已覆盖：第 2 / 3 / 4 轮 `sanitizers` 腿绿，探针跑到空轨读路径，UBSan 报 `dec_sub.c:628:9: null pointer passed as argument 1` 并中止（`SUBLINES-PROBE exit=1`）。macOS(libSystem) / Windows(UCRT) 两段按设计无记录点（U7） |
| 三平台通道套件与六条 CI Dart 腿的结论 | SUBI-01 | 需要推送 | ✅ 已覆盖：`flutter-plugin.yml` 第 2 / 3 / 4 轮三平台全绿；`native-verify.yml` 各 Dart 腿见 `38-CONCLUSIONS.md`（第 3 轮 Windows arm64 腿的缩略图 H1 失败与字幕无关，第 4 轮通过） |
| DirectWrite 引用泄漏（Private Bytes 斜率） | SUBI-04 | 只能本机 Windows 真机取可靠数字（DirectWrite provider 只在 Windows bundle）；CI 腿不跑 | ✅ 已跑（只记录）：`89d9f8d` 的 cell `directwrite 30` → pb 平、句柄 185 → 242 是观察未判定；句柄随访归 Phase 41 |
| libass 模糊临时内存量级 | SUBI-04 | 同上 | ✅ 已跑（只记录）：`89d9f8d` 的 cell `blur 20`（160x90 下界量级）；真实尺寸重测归 Phase 41 |

**仍然人工 / 后续阶段的项**（2026-12-31 覆盖审计）：

- #15172 样式级（`::cue` 着色 / 字体）——`sub-text` 看不见样式 → 阶段末真实窗口人工验收。
- 真实窗口下「用眼睛看」的字幕特效保真 / 模糊观感——探针在 `vo=null` 下运行 → 阶段末人工验收。
- #19050 播放中变体 / 内嵌变体——未探（结论表标 UNVERIFIED）→ Phase 40。
- P8 真实尺寸（≥720p/1080p）与 DirectWrite 句柄随访——Phase 41（MEM-03）。
- golden 全量——只有本机 Windows MSVC 一条路径，CI 无 golden 腿；任何触碰 `packages/mpv_kit_video/src` / `native/tests` 的改动后需本机重跑。
- SUBI-05 的阶梯落点 / 标签 / PR 关联是否正确——只能人读；下游 Phase 39/40/41 引用结论表前。
- P8 / P9 证据新鲜度：`evidence/mem-*.txt` 对应 `89d9f8d` 版 cell（IN-05 之后未重跑计时门）——已在结论表标注。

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

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 60s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** validated（PARTIAL）2026-12-31 —— 自动化覆盖见「覆盖审计」；未打勾的一项是 `nyquist_compliant`（本阶段含只能人工 / 后续阶段验证的项，按 GSD 口径保持 `false`）。

---

## 覆盖审计（2026-12-31，validate-phase）

需求级覆盖（审计员只读核对；本节由编排者写入）：

| 需求 | 状态 | 自动化验证 |
|---|---|---|
| SUBI-01 | PARTIAL → 归档后 COVERED | 38-01 的 11 道本机门（格式化 / PROOF / golden / 通道套件 / 提交形状）+ 四轮 CI（`38-CONCLUSIONS.md`）；golden 只有本机一条路径 |
| SUBI-02 | COVERED | P0 / P1 / P2 / P3 四个探针测试（本机 pin bundle + CI 三平台腿） |
| SUBI-03 | PARTIAL → 归档后 COVERED | C 探针 + `sanitizers` 腿（第 2 / 3 / 4 轮）；macOS / Windows 两段按设计无记录点 |
| SUBI-04 | PARTIAL | P5 / P6 / P1(#19050) + 内存 cell（只记录）；样式级、播放中变体、真实尺寸归人工 / 后续阶段 |
| SUBI-05 | PARTIAL | 结论表形状门 + 零补丁 / 零 vendored 改动守护；阶梯落点只能人读 |
| SUBI-06 | PARTIAL → 第 4 轮后 COVERED | P6 / P7 守卫（本机 + CI 各腿；FFmpeg ≥ 9 分支的末句断言自第 4 轮起生效） |
| SUBI-07 | COVERED | 样本完整性测试（不依赖 libmpv）+ 38-01 的 12 道门 |
| SUBI-08 | COVERED | `tools/check_patches.sh` 本身（本机 + CI `patch-drift` 腿） |

审计发现的缺口与处置：

- **G1**（CI 三条 Dart 测试步骤缺 `MPV_KIT_REQUIRE_LIBMPV` → 库加载失败时探针 / 守卫整体跳过而腿仍绿）：用户 2026-12-31 裁定「加上并推送，不单独跑轮」→ `d294bd1`；绿路径由下一次 CI 验证。
- **G2**（P7 的 FFmpeg ≥ 9 末句断言尚未在 FFmpeg ≥ 9 上执行过）：第 4 轮（run 52928217507，head `56ee9be`）的 macOS / Windows 腿验证；结果写进 `38-CONCLUSIONS.md`。
- **G3**（阶段归档停在第 1 轮）：本文件与 `38-CONCLUSIONS.md` 的 2026-12-31 更新即为处置。
- **G4**（`mem_probe_cell.dart` 改动后两道计时门未重跑）：在 `38-CONCLUSIONS.md` 的模糊内存 / DirectWrite 两行标注证据对应 `89d9f8d` 版 cell。

## Validation Audit 2026-12-31

| Metric | Count |
|---|---|
| Gaps found | 4 |
| Resolved | 2 |
| Escalated | 2 |
