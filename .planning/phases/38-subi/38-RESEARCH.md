# Phase 38: SUBI 社区字幕问题验证与根治 - Research

**Researched:** 2026-12-28（本机 Windows 11 中文版，Dart SDK 3.14.3，Flutter 3.50.3，Python 3.12.8）
**Domain:** vendored mpv 0.42.0 字幕子系统（`sub/`、`player/command.c`、`demux/demux_lavf.c`）× libass 0.17.5 × Dart FFI 真实 bundle 探针测试 × 本仓库 CI / 门禁
**Confidence:** **HIGH**（源码级结论 = 本轮亲手读到 `path:line`；命令级结论 = 本轮亲手跑出输出）。运行期「命中 / 不复现」结论在本研究里**全部仍是 UNVERIFIED**——本研究只读、不写探针、不改产品代码；它们由执行期探针钉死。

**证据标注（本里程碑三档，`ROADMAP.md:748`）：** **VERIFIED** = 本轮亲手读到文件行或亲手跑出命令输出（带 `path:line` 或命令输出）；**CLAIMED** = 有来源陈述（ROADMAP / REQUIREMENTS / SUMMARY / ADVISORY / issue / PR 正文 / 编排者证据）而本轮未独立复核；**UNVERIFIED** = 没有人确认过，执行期必须实测。与角色定义的三档并行：VERIFIED ↔ `[VERIFIED: path:line]`，CLAIMED ↔ `[CITED: …]`，UNVERIFIED ↔ `[ASSUMED]`。
路径未注明时：`native/mpv/` 下的行号相对 `D:/mpv_kit/native/mpv/`；`packages/…`、`tools/…`、`.github/…` 相对仓库根 `D:/mpv_kit`。

<user_constraints>
## User Constraints

> 本里程碑不做 CONTEXT.md（用户 2026-12-27 裁定）。以下为用户已锁定、本研究**不得重开**的决策，逐字引自 `.planning/REQUIREMENTS.md`（行号在括号里），等价于 CONTEXT.md 的 `## Decisions`。

### Locked Decisions

- ⑤（`.planning/REQUIREMENTS.md:161`）授权对保护面内 `core/mpv.dart` 与 `video_controller.dart` 做纯格式化（零语义；含 `mpv.dart` 两处尾逗号增删）；
- ⑥（`:162`）vendored mpv 补丁阶梯：Dart 规避优先 → 已合并上游提交 backport → 未合并 PR 必须停下问用户 → libass 层只调旋钮 + 文档；
- ⑦（`:163`）内存旋钮只写文档配方、由 App 按需开启，不进 `Player` 默认 options；
- ⑧（`:164`）PGS 样本 = 人工审查社区脚本后，在独立空目录用 `python -I` 运行；脚本不入库，合成样本入库；
- ⑩（`:166`）补丁阶梯**定稿（2026-12-27，专项调研 `.planning/research/ADVISORY-patch-ladder.md` 后与用户详细讨论）= 保持严格阶梯**：未合并的上游 PR 一律不携带（命中且 Dart 规避不了时停下呈报，由用户逐次决定）；backport 的前提 = 上游已正式合并 **且** 本仓库真实 bundle 探针实测命中；其余问题走 Dart 规避 + 文档。调研依据：针对 4 个字幕问题的 3 个修复 PR（#19054 / #19057 / #18911）均为外部首次贡献者提交、零维护者评审、上游 CI 从未运行；`native/tests` 没有任何字幕测试，「CI 全绿」不能证明字幕补丁正确；IINA / Homebrew / Flathub / mpv-android 均不携带未合并补丁；
- **SUBI-01**（`:182`）独立纯格式化提交（用户已授权）：仅 `packages/mpv_kit/lib/src/core/mpv.dart` 与 `packages/mpv_kit_video/lib/src/video_controller.dart` 的 `dart format` 结果，零语义改动，先于任何 `lib/` 功能改动落地；golden 全量与三平台 CI 复验；提交信息注明「纯格式化」
- **SUBI-02**（`:183`）探针先行三项，各一个可在真实 bundle 上复现的探针测试，结论表「命中 / 不复现 + 证据 + 问题方位（file:line）」：mpv#19022（改「重建字幕轨」的选项后同屏重叠事件丢失）、#16580（`sub-reload` 移动 sid）、#18676（外挂 PGS seek 后当前字幕不显示）
- **SUBI-03**（`:184`）mpv#19053（空轨读 `sub-lines` 的 `qsort(NULL, 0)`）在 Linux CI sanitizers 上探针并记录各平台行为；结论只用于文档（本里程碑不暴露 `sub-lines` getter），不阻塞后续阶段
- **SUBI-04**（`:185`）其余项逐项探针：#15172（WebVTT 元数据 cue 漏画面）、HDR 叠加色域（#18286——调研核实：报告者已自行撤回，只做默认路径回归确认，不作为待修缺陷）、libass 0.17.5 模糊临时内存、Windows 上 DirectWrite 引用泄漏（Private Bytes 是否随渲染线性增长）；#19050 与 #19022 同族，处置随 SUBI-02 的 #19022 结论；#19009 只记录不处置；#18991（上游已合并、未进 0.42.0）只在 MEM 阶段实测命中其针对的问题时按阶梯 backport
- **SUBI-05**（`:186`）每项处置按阶梯执行并留证：Dart 层规避 → 文档化已知限制 → 上游**已合并**提交 backport 为 `native/patches/0013-*.patch`（GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`、六目标 CI + sanitizers 全绿）→ 修复只在**未合并** PR：停下呈报等用户定 → libass 层只调旋钮 + 文档。阶梯**定稿 = 严格阶梯**（用户 2026-12-27，调研 `.planning/research/ADVISORY-patch-ladder.md` 后裁定）：未合并 PR 一律不携带；backport 须同时满足「上游已合并」与「本仓库探针实测命中」。逐项路线（调研给出，执行以探针结论为准）：#19053 = 不暴露 `sub-lines`，已规避；#16580 = 上游无修复 PR，只能 Dart 规避（SUBT-05）；#19022 / #19050 = 先探针，Dart 侧「只写变化项、重建字幕轨的选项先写、样式尽量在加载前设」；#18676 = 先探针，文档配方「拖动后 `sub-reload`」，不带未合并的 PR #18911；PR #18991 = 仅实测命中时 backport
- **SUBI-06**（`:187`）已知不受影响项留回归守卫：#18532 / #18856（仅 FFmpeg 9）、#18286（默认 SDR 路径）
- **SUBI-07**（`:188`）PGS 位图字幕样本（用户 2026-12-27 裁定 A）：人工审查社区脚本 `make-sup.py`（内嵌于 mpv#18676 正文；35 行，仅 `import struct`，在当前目录写 `sub.sup`——编排者已通读）后，在独立空目录用 `python -I` 运行；脚本不入库；合成的小体积 `.sup` 样本作为测试 fixture 入库
- **SUBI-08**（`:189`）补丁门禁本地可用性（补丁阶梯调研顺带发现，2026-12-27）：`tools/check_patches.sh:75` 的 `diff -r` 只排除 `.git` / `.gitignore`，而 Mimosa 钩子会在 `native/mpv/` 下生成未跟踪的 `.mimosa/`（约 5 KB，仅 hook-state / hook-status）→ 本地 PATCH-DRIFT 误报 "Only in native/mpv: .mimosa"（CI 干净检出不受影响）；处置 = 门禁脚本增加 `--exclude=.mimosa`（不改门禁语义），改后本地跑一次 `PATCH-DRIFT OK base=b0841e8… patches=7` 留证；各目录下的 `.mimosa/` 是否清理归入 REL-13

### 常设约束（来源：`.claude/skills/mpv-kit-task-router/SKILL.md`「安全与合规路由」「测试卫生路由」；`ROADMAP.md:753-756`）

- 保护面（`RenderBackend` 生命周期、平台原生图形后端、golden、`packages/mpv_kit_video/src/`、`native/tests/`、两份保护面 Dart 文件）除已授权的纯格式化外**只读**；纯格式化之外的任何触碰 = 门 1 停点 (c)。
- PotPlayer 禁止逆向（`D:\PotPlayer\License.txt:513`【CLAIMED】），REA 不用于任何 PotPlayer 二进制。
- 第三方脚本：先人工审查全文 → 再在独立空目录用 `python -I` 运行 → 脚本不入库（合成的小体积产物可作 fixture 入库）。
- 外部下载只进隔离目录、只读方式查看；不在隔离目录外执行任何下载物。
- Mimosa 结论不完整（`scanner_enobufs`）时不得宣称项目安全。
- `gh` 只经本地代理 `https_proxy=http://127.0.0.1:7897`，且只能在编排者处运行；子 agent 不得声称自己跑过 `gh` / code-review-graph / Mimosa。
- 不推送、不打 tag、不发布；推送需要用户决定。
- 禁止掩盖：不得用 sleep / retry / 重跑直到绿；验证结论区分「测过且通过」与「因环境没跑」。

### Out of Scope（本阶段不做）

- 不暴露 `sub-lines` getter（裁定 ①）；不做内存旋钮落地（裁定 ⑦，Phase 41）；不携带未合并 PR（裁定 ⑩）；不升级 libass（= 改 `deps.sh` pin = 需用户重新裁定）；各目录 `.mimosa/` 清理归 Phase 43（REL-13）。
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description（摘要，逐字条文见上） | Research Support（本研究给出的可执行输入） |
|----|-------------|------------------|
| SUBI-01 | 两份保护面文件独立纯格式化提交 + golden 全量 + 三平台 CI | Q1：13 / 6 行 diff 逐行核对、一条命令的空白 / 尾逗号证明、golden 重建与门禁命令、通道套件命令、CI 触发与推送前提 |
| SUBI-02 | #19022 / #16580 / #18676 三个复现探针 | Q2 地基（真实 bundle 定位与现有等待模式）、Q3 样本、Q4 / Q5 / Q6 观测点与断言；`## Validation Architecture` P0–P3 |
| SUBI-03 | #19053 在 Linux CI sanitizers 上探针 | Q7：源码位置、现有 sanitizers job 的边界、不触保护面的落点方案与代价 |
| SUBI-04 | #15172 / #18286 / 模糊临时内存 / DirectWrite / #19050 / #19009 | Q8：各项的判别方法、旋钮名、测量命令；P5–P10 |
| SUBI-05 | 逐项按阶梯处置并留证 | Q11：结论表形态、每一级的留证物、停点 (a) 呈报的预备事实 |
| SUBI-06 | #18532 / #18856 / #18286 回归守卫 | Q10：守卫形态、落点、断言；P6 / P7 |
| SUBI-07 | PGS 样本（审查 → `python -I` → 不入库脚本 → 入库样本） | Q6：脚本审查记录、本轮实跑的大小与 sha256、样本局限 |
| SUBI-08 | `check_patches.sh` 增 `--exclude=.mimosa` 并本地留证 | Q9：第 75 行原文、确切改法、本地运行前提（脚本自己 clone） |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

> 来源：根 `CLAUDE.md`（45 行，code-review-graph 用法）与 `.claude/CLAUDE.md`（440 行，项目指令）。编排者已声明 `.planning/PROJECT.md` 代码地图过期（`.claude/CLAUDE.md` 即由它生成）——**其中路径与行号不作证据**，只摘可执行指令。

| # | 指令（出处） | 对 Phase 38 的含义 |
|---|---|---|
| C1 | `CLAUDE.md:19-23`：不得只凭图谱输出改代码；图谱与源码不一致时**源码为准**；空结果 ≠ 不存在 | ROUT-06 影响面查询由编排者做；本研究全部以源码为准 |
| C2 | `.claude/CLAUDE.md:14`：公共 API 冻结——不破坏既有签名；只增可选 API 并在 CHANGELOG 注明 | 探针只加测试文件与 fixture，不改 `lib/`；Phase 38 零 API 变化 |
| C3 | `:15`：每项改动尽量小、可独立回滚；拒绝大范围重写 | SUBI-01 = 单独一个提交；SUBI-08 = 单行 + 注释；探针每个 issue 一个文件 |
| C4 | `:17-18`：FFmpeg 保持 LGPL 构建；禁止 nonfree 依赖进 bundle；**真实插件行为必须在 CI runner 上验证；mock channel 不能替代** | 探针必须在六个 Dart CI 腿真跑；`MPV_KIT_REQUIRE_LIBMPV=1` 让缺库变失败而不是跳过 |
| C5 | `:133-135`：代码是 `dart format` 输出（2 空格、80 列、多行参数列表带尾逗号）；**CI 不跑 `dart format --set-exit-if-changed` 门禁**（格式是期望不是强制） | SUBI-01 的「纯格式化」要自带证明（Q1），不能指望 CI 兜底 |
| C6 | `:138-141`：全部库包开 strict analyzer 模式（`strict-casts` / `strict-inference` / `strict-raw-types`）；手写代码里**没有** `// ignore:` / `// ignore_for_file:`（仅生成文件用） | 新测试文件必须 `dart analyze --fatal-infos` 干净且零 ignore |
| C7 | `:172-174`：被忽略的 future 必须显式 `unawaited(...)`（`unawaited_futures` 开）；等待必须有界（`.timeout(...)`），库与测试代码里不得无界 await | 探针里所有 `firstWhere` / `commandAsync(...).result` 都要 `.timeout(...)`（现有 `_until` 10 s 先例） |
| C8 | `:167-168`：`dispose()` 幂等；无裸 `catch (e)`；清理路径窄捕获后 rethrow | 探针用 `addTearDown(player.dispose)` 先例 |
| C9 | `:141`、`:195`：无 `TODO` / `FIXME` / `HACK` 标记 | 探针注释不写 TODO |
| C10 | `:196-197`：生成文件不手改；改生成器后 gen + format 双跑字节一致 | Phase 38 不碰生成文件 |
| C11 | `:187-189`：模块级 `///` 与理由性注释多为中文；新注释跟随所在文件语言，不翻译既有注释 | `packages/mpv_kit/test/*.dart` 以英文为主（`:188`）→ 新探针注释用英文 |
| C12 | `:213-218`：C 测试用 C11、`warning_level=3`、`werror=true`；返回 0 过 / 1 败 / 77 跳过（meson skip）；文件头写明测试证明什么 | 若 Q7 选「`tools/` 下独立 C 探针」方案，须沿用同一约定（但它**不**进 `native/tests/`） |
| C13 | `:370-377`：进程内单一 libmpv 映射（`MpvLibrary._bindings` 静态缓存；换库需新进程）；插件从不加载 libmpv；流请求阻塞 demuxer 线程 | 探针不能在同一测试进程里换 libmpv；「双 DLL」陷阱见 Pitfall 2 |
| C14 | `:423-431`：GSD 工作流强制——不经 GSD 命令不得直接改仓库（用户明确要求绕过时除外） | 本研究只写了本文件；执行期一切改动经 PLAN 任务 |
| C15 | `:416`「No project skills found」是地图过期产物——`.claude/skills/mpv-kit-task-router/SKILL.md` 存在但 LOCAL 未跟踪 | 每个 PLAN 首任务与改码任务的 `read_first` 第一项固定为该文件（ROUT-06 落地写法第 2 条，`SKILL.md:18`、`:133`） |
| C16 | `.claude/CLAUDE.md:52`、`:309`：写死「7 patches / seven downstream patches」 | Phase 38 不落补丁则不动；若停点 (a) 被用户裁定为 backport 已合并提交（本阶段无此候选：#18991 归 Phase 41），这两处与 `UPSTREAM.md:60`、`SECURITY.md:38` 同步 |

## Standard Stack

**零新增依赖。** 本阶段只写测试（`package:test` 1.31.1 / `flutter_test`，已在工作区）、fixture 文本文件与一个 1.7 KB 的二进制样本，以及 `tools/` / `.github/` 下的门禁与 CI 改动。任何新增 pub 依赖都违反裁定，回到用户处。

### 工具与环境（本轮实测）

| 工具 | 版本（实测输出） | 用途 | 可用 |
|---|---|---|---|
| Dart SDK | `Dart SDK version: 3.14.3 (stable) (Tue Dec 8 00:01:08 2026 -0800) on "windows_x64"` | `dart format` / `dart test` | ✓ |
| Flutter | `Flutter 3.50.3 • channel stable`（`/d/flutter/bin/flutter`）；CI 钉 `FLUTTER_VERSION: 3.50.0`（`.github/workflows/flutter-plugin.yml:15`；`.claude/CLAUDE.md:40` 写 3.47.6 已过期） | `mpv_kit_video` 通道套件 | ✓ |
| Python | `Python 3.12.8`（`/d/python/python`） | `python -I make-sup.py` | ✓ |
| GNU patch / diff / git | `GNU patch 2.7.6` / `diff (GNU diffutils) 3.12` / `git version 2.54.0.windows.1` | `tools/check_patches.sh` | ✓ |
| PowerShell | `5.1.26100.10248`，`Get-Counter` 接受英文计数器名（zh-CN 系统实测 OK） | Private Bytes 测量 | ✓ |
| ffmpeg / ffprobe | **不在 PATH**（`command -v` 空；`where.exe` 无结果） | 造带内嵌字幕轨的容器 | ✗（见 Q3：不需要；需要时的替代路径已写） |
| 真实 libmpv（pin v0.1.10） | `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`，sha256 `2369795556b27f8e6d34057a2d5e828d5c80d8730f2b320ea7f07c62e0c78914`，与同目录 `MANIFEST.txt` 的 `./lib/libmpv-2.dll` 行一致；`SOURCE.txt` = `mpv: 0.42.0`、flavor gpl | 全部探针 | ✓ |
| code-review-graph / `gh` / Mimosa | 仅编排者 | 影响面查询、上游复核、提交钩子 | 子 agent 不可用（`SKILL.md:21`） |

### libmpv 的三处来源（必须分清）

| 来源 | 位置 | 谁用 |
|---|---|---|
| pin 的发布 bundle（v0.1.10，本机） | `<repo>/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/<bundleTag>/<target>/lib/`（`packages/mpv_kit_libs/hook/build.dart:72-75`：`input.outputDirectoryShared.resolve('$bundleTag/')`；目标名 `packages/mpv_kit_libs/lib/src/bundle.dart:25-30`） | 本机探针；`flutter-plugin.yml:81-104`（只跑 `mpv_kit_video` 通道套件） |
| CI 六条 Dart 腿的 **verify 构建** | `native-verify.yml` jobs `linux`（:40，矩阵 `ubuntu-24.04` / `ubuntu-24.04-arm`）、`macos`（:738，`macos-15` / `macos-15-intel` record-only）、`windows`（:829，`windows-2025` CLANG64 / `windows-11-arm` CLANGARM64）；`MPV_KIT_LIBMPV_PATH` 指向 runner 上刚编出的 `prefix/lib/…`（:118、:805、:958）；`MESON_ARGS`（:17-22）= `-Dlibmpv=true -Dcplayer=false -Dgpl=false … -Dtests=false … -Dsubrandr=disabled --buildtype=release` | `dart test`（`packages/mpv_kit`，:117-145 / :803-811 / :955-971） |
| sanitizers 构建 | `native-verify.yml:687-737`：同一 `native/mpv` 以 `-Db_sanitize=address,undefined` 重编到 `prefix/`，**只跑 `native/tests`**（:727-736），不跑 `dart test` | 目前无人用它跑字幕代码（Q7） |

**结论：** 本机用 pin 的 bundle；CI 的「真实 bundle」= 同源码的 verify 构建（字幕路径与发布 bundle 相同，`-Dgpl=false` 只影响 GPL 组件）。两者都要跑；结论表分别记录。

## Architecture Patterns

### 探针数据流（概念图）

```
                 ┌── 测试进程（dartvm.exe）────────────────────────────────────┐
 fixture ──►  Dart 探针测试 ──► Player/Mpv（FFI） ──► libmpv 核心（mpv 0.42.0）
 (WAV 载体     │  • open(wav, play:false)                 │  • demux（lavf/mkv）
  + .ass/.srt  │  • sub-add <ext sub>  / 内嵌轨            │  • sub/dec_sub.c 包缓存
  /.vtt/.sup)  │  • seek(t, exact) + 等 PlaybackRestart     │  • sub/sd_ass.c ⇄ libass 0.17.5
              │  • setProperty(HARD 项)                    │  • sub/sd_lavc.c（位图）
              │  • tryGetProperty('sub-text' | 'sub-start' │        ▲
              │      | 'sub-end' | 'sid' | 'secondary-sid' │        │ 命令 / 属性只在核心线程求值
              │      | 'track-list')                       │        ▼
              └── 断言：命中 = 改前 N 行 → 改后 M<N；轻推后恢复 N ──► 结论表（命中 / 不复现 + file:line）
                                   │
                                   └── 失败 → 门 2：命中才修 → 阶梯（Dart 规避 → 文档 → 已合并 backport → 停点 (a)）
```

### 推荐结构（只增不改产品代码）

```
packages/mpv_kit/test/
├── probe_support_test.dart        # 不存在此名；辅助函数放 fixtures/（见下）
├── fixtures/
│   ├── pgs/sub.sup                # SUBI-07 合成样本（1,683 B，sha256 见 Q6）+ README.md（来源 / 局限）
│   └── subtitle_probe.dart        # 共享助手：realBundleRequired()、writeSilentWav()、writeAss()、
│                                  #   waitPlaybackRestart()、subTextLines()、trackRows()
├── sub_redecode_probe_test.dart   # P1：#19022 / #19050 家族（外挂 ASS / SRT / sub-delay 矩阵 / 轻推 / 对照）
├── sub_reload_probe_test.dart     # P2：#16580
├── pgs_seek_probe_test.dart       # P3：#18676（+ P10 #19009 只记录）
├── sub_webvtt_probe_test.dart     # P5：#15172（外挂 VTT）
├── sub_regression_guard_test.dart # P6：#18286 默认 SDR 路径；P7：#18532 / #18856 零时长事件
└── (P8 / P9 内存观察：不是 dart test，见 Validation Architecture)
tools/
└── sub_lines_probe.c              # 仅当 Q7 选方案 A'：#19053 的 C 探针（不进 native/tests/）
```

### Pattern 1：探针 = 「订阅先行 → 动作 → 等事件 → 读属性」

**What:** 任何会触发 `playback-restart` 的动作（`loadfile`、`seek`）之前先订阅 `PlaybackRestartEvent`，动作后 `await` 它，再读属性。
**When:** 所有需要「mpv 已把 seek / 重建做完」的观测点。
**Example（先例）：** `packages/mpv_kit/test/thumbnail_test.dart:376-380`：

```dart
final restarted = core.events
    .firstWhere((e) => e is PlaybackRestartEvent)
    .timeout(_timeout);
await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
await restarted;
```

### Pattern 2：属性用拉取（`tryGetProperty` / `getProperty`），不用观察流

**What:** `sub-text` / `sub-start` / `sub-end` 是按 `mpctx->playback_pts` 即时求值的拉取属性（`native/mpv/player/command.c:3514-3524`、`:3541-3544`），与 TICK 无关；TICK 只决定**观察者**何时收到变更通知（`command.c:4940-4944`）。
**When:** 探针断言一律直接读值；`Player.subtitleText`（`_bind('sub-text')`，`packages/mpv_kit/lib/src/player/player.dart:230`）是观察流，多一层去重与时序，不作为探针观测点。

### Pattern 3：缺库即失败，不静默跳过

**What:** 探针文件头沿用 `packages/mpv_kit_video/test/controller_channel_test.dart:33-40` 的写法：`MPV_KIT_REQUIRE_LIBMPV` 已设且 `MpvLibrary.open()` 抛 `MpvLibraryNotFound` → `fail(...)`。
**When:** 每个新探针文件。`packages/mpv_kit/test/player_test.dart:51-58`、`:625`、`:695` 只对两个用例 `skip`，且不认 `MPV_KIT_REQUIRE_LIBMPV`——不要照抄它的 skip 写法。

### Pattern 4：外挂文本字幕代替内嵌轨（#19022 家族）

**What:** 把 `.ass` / `.srt` / `.vtt` 当文本在测试里写到临时目录，`sub-add <path> select`。外挂文本字幕在 demux 层是 `fully_read`（`native/mpv/demux/demux_lavf.c:168-169`、`:217`），整轨预载后同样经 `update_pkt_cache` 释放旧包（`native/mpv/sub/dec_sub.c:325-329`），HARD 变更后同样从 `cached_pkt_pos` 重解码（`dec_sub.c:410-418`）——根因链与内嵌轨相同。
**When:** #19022 / #19050 / #16580 / #18532 家族。零二进制 fixture、六条 CI 腿与本机都能跑。内嵌 MKV 变体只在「外挂变体不复现」时才补（需要 ffmpeg，见 Q3）。

### Anti-Patterns to Avoid

- **用 `sub-lines` 当观测点：** 空轨读它就是 #19053 本身（`dec_sub.c:628`、`:632`）；除 P4 专用探针外一律不读。
- **用位图轨读 `sub-text`：** 位图字幕恒返回空串（`DOCS/man/input.rst:3348-3351`；`sd_lavc` 驱动无 `get_text`，`native/mpv/sub/sd_lavc.c:784-792`）。
- **用截图 / golden 断言字幕：** 三平台字体 provider 不同，像素不可比（`SKILL.md:117`）。
- **用 `av://lavfi:` 做「固定时间点精确 seek」：** lavfi 源在 demuxer 缓存里不可 seek（`player_test.dart:21-24`）；精确 seek 用 PCM WAV（`player_test.dart:25-49` 的 `_writeSilentWav` 先例）。
- **把 `dart format` 的 stdout 直接当结果：** `--output=show` 会把 `Formatted 1 file (1 changed) in 0.03 seconds.` 一并打到 stdout，须 `head -n -1` 再 diff（Q1 实测）。

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| 等 mpv 完成 seek / 重建 | `sleep` / 轮询 `time-pos` | 订阅先行的 `PlaybackRestartEvent`（thumbnail_test.dart 先例）；`observeProperty('core-idle').firstWhere((v) => v == false)`（`mpv_test.dart:574-576`） | sleep 是被禁止的掩盖手段（`ROADMAP.md:756`）；轮询有竞态 |
| 判定「有字幕在显示」 | 自己解析 ASS / 比像素 | `sub-text`（文本轨）/ `sub-start` + `sub-end`（位图轨，`tryGetProperty` → null = 无） | 手册定义（`input.rst:3375-3400`）；`getProperty` 对不可用属性会抛（`packages/mpv_kit/lib/src/core/mpv.dart:749-768`） |
| 可 seek 的载体媒体 | 手写 MKV/EBML 复用器 | PCM WAV（Dart 里 49 行即可写出，`player_test.dart:25-49`）；需要内嵌轨时才用 ffmpeg（CI 的 `macos` / `windows` job 已装；`linux` job 未装） | MKV 手写极易出错且不可审；WAV 已是仓库先例 |
| 字幕样本内容 | 复刻报告者的 `r113_complex.mkv`（第三方附件） | 自写 3–4 条重叠 `Dialogue` 的 `.ass` 文本（本轮给出时间表） | 第三方附件不入库（编排者规则） |
| `.sup` 样本 | 自己写 PGS 编码器 | 裁定 ⑧ 的 `make-sup.py` 产物（本轮已生成，Q6） | 用户已裁定路径；PGS 段编码细节多 |
| 「纯格式化」的证明 | 肉眼看 diff | 去空白 / 去尾逗号后的 `cmp`（Q1 给出一条命令） | 重新排版会被 `git diff -w` 当作改动（Q1 实测） |
| Private Bytes 测量 | 自写采样循环 | PowerShell `Get-Process -Id <pid>` 循环（Q8 给出命令） | 本机已有、无需依赖 |
| #19053 的 sanitizer 运行 | 把探针塞进 `native/tests/`（保护面） | `tools/` 下的独立 C 探针 + sanitizers job 加一步（Q7 方案 A'） | 不触保护面；Dart VM 在 ASan 下未经验证 |

**Key insight:** Phase 38 的全部「新代码」都是测试与 fixture；价值在**观测点选对、样本自产、等待事件驱动**，三者都有仓库先例可照抄，没有任何一项需要新库或原生改动。

## Common Pitfalls

### Pitfall 1：`git diff -w` 不能证明「纯格式化」
**What goes wrong:** 重新排版（一行 ↔ 多行）在 `-w` 下仍显示为增删行（本轮实测：`git diff --no-index -w --ignore-blank-lines` 对 `mpv.dart` 显示 `5 insertions(+), 5 deletions(-)`，对 `video_controller.dart` 显示 `3 insertions(+), 3 deletions(-)`）。
**Why it happens:** `-w` 只忽略行内空白差异，不忽略换行位置变化。
**How to avoid:** 用「去掉全部空白（`mpv.dart` 再去逗号）后 `cmp`」证明（Code Examples 的 `PROOF-A/B`），并把该命令写进 SUBI-01 的 verify。
**Warning signs:** verify 里出现「diff 很小所以是格式化」这类目测结论。

### Pitfall 2：本机有两份不同的 `libmpv-2.dll`（双 DLL）
**What goes wrong:** `PATH` 前置了错误目录，或 `MPV_KIT_LIBMPV_PATH` 指向旧拷贝，探针跑在非 pin 的库上。
**Why it happens:** `.dart_tool/lib/libmpv-2.dll`（2026-11-07，sha256 `58fa9d07…`）与 pin 的 hook 缓存 `…/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（2026-12-19，sha256 `23697955…`）同尺寸（2,521,600 B）不同哈希（本轮 `sha256sum` 实测）。
**How to avoid:** 只用 hook 缓存路径；`MPV_KIT_LIBMPV_PATH` 一旦设定就不回退（`packages/mpv_kit/lib/src/ffi/library.dart:38`、`:82`、`:104`）；探针开头断言 `getProperty('mpv-version')` 含 `0.42.0` 并打印 sha256（P0）。
**Warning signs:** `mpv-version` / client API 版本不是 bundle 的（`PITFALLS.md:82`）。

### Pitfall 3：`MPV_KIT_REQUIRE_LIBMPV` 只被 5 个测试文件认
**What goes wrong:** 新探针在缺库环境被静默跳过，CI 绿但没跑。
**Why it happens:** `player_test.dart` 用 `_libmpvMissing ? 'libmpv not available' : null` 且只挂在两个用例上；`MPV_KIT_REQUIRE_LIBMPV` 的「缺库即失败」逻辑只在 `library_test.dart:85-95`、`failure_injection_test.dart:74-76`、`stream_bridge_test.dart:102-105`、`thumbnail_test.dart`、`controller_channel_test.dart:33-40`。
**How to avoid:** 每个探针文件复制 Pattern 3。

### Pitfall 4：`sub-reload` / `sub-add` 是异步命令
**What goes wrong:** `await commandAsync(['sub-reload', …]).result` 后立刻读 `sid` 读到旧值。
**Why it happens:** 两条命令都是 `.spawn_thread = true` + `.abort_on_playback_end = true`（`native/mpv/player/command.c:7754-7773`、`:7821-7826`）；命令线程完成后 `track-list` 变更事件随后才到。
**How to avoid:** await 结果后再 `_until(player.tracks, …)` 或直接 `tryGetProperty('track-list')` 轮询到新 tid 出现（有界）。

### Pitfall 5：keep-open 在 EOF 置用户 pause 标志
**What goes wrong:** 播放中的探针跑到 EOF 后 `pause` 变 yes 且后续 `loadfile` 不清，测量窗口失真。
**Why it happens:** `Player` 默认 `keep-open: yes`（`packages/mpv_kit/lib/src/player/player.dart:129`）；`handle_keep_open` 在 `keep_open_pause` 为真时 `set_pause_state(mpctx, true)` 写用户 pause（`native/mpv/player/playloop.c:990-1011`、`:1005`；`set_pause_state` 写 `opts->pause = user_pause`，`:164-168`；默认 `keep_open_pause = true`，`native/mpv/options/options.c:632`、`:1074`）。
**How to avoid:** 暂停态探针（`open(play: false)`）天然不受影响；播放态探针传 `keep-open-pause: no`（手册：`DOCS/man/options.rst:3476-3479`「instead of pausing … just stop at end of file and continue playing forward when you seek backwards」）并把它的实际效果钉进 P0。**`keep-open-pause: no` 的运行期效果仍是 UNVERIFIED**（本研究只读到源码与手册）。

### Pitfall 6：CI 六条腿的 `linux` job 没有 ffmpeg CLI
**What goes wrong:** 计划里写「CI 用 ffmpeg 现造样本」，`linux` / `linux-arm` 腿失败。
**Why it happens:** `native-verify.yml:61-70` 的 apt 列表只有 `-dev` 库；ffmpeg CLI 只在 `hwdec-samples`（:224-237）、`macos`（:757 `brew install … ffmpeg …`）、`windows`（:875 / :883 MSYS2 `ffmpeg:p`）安装。
**How to avoid:** 探针 fixture 全部是「入库的小文件」或「测试运行时写的文本 / WAV」；需要 ffmpeg 的变体走 `hwdec-samples` 式的 artifact 传递（Q3）。

### Pitfall 7：本地 golden 可执行文件早于 HEAD 的测试源
**What goes wrong:** 直接跑 `run_all.sh` 用的是旧二进制。
**Why it happens:** `build/phase24/goldens/*.exe` 时间 2026-12-03；`6cda92d`（2026-12-04 02:07:59 +0800）改了 `native/tests/video_renderer_fault_test.cc`。
**How to avoid:** SUBI-01 门禁先 `build/phase24/goldens/build_all.bat` 再 `run_all.sh`。

### Pitfall 8：`native/mpv/.mimosa/` 未跟踪且未 ignore
**What goes wrong:** 本地 `check_patches.sh` 必红；`git status` 多一行 `?? native/mpv/.mimosa/`。
**Why it happens:** 本轮 `git status --porcelain -- native/mpv` 输出恰为 `?? native/mpv/.mimosa/`；仓库零 mimosa 跟踪文件；`.gitignore` 无 mimosa 条目。
**How to avoid:** SUBI-08 的 `--exclude=.mimosa` + 注释（Q9）；不要把它加进 `.gitignore`（清理归 REL-13）。

### Pitfall 9：`getProperty` 对不可用属性抛异常
**What goes wrong:** 位图轨没有当前字幕时 `getProperty('sub-start')` 抛 `MpvException(propertyUnavailable)`。
**Why it happens:** `mpv.dart:749-768` 的 `_check`；只有 `tryGetProperty`（`:771-785`）把 `propertyUnavailable` / `propertyNotFound` 转成 null；`getPropertyString`（`:787-800`）在指针为 null 时返回 null。
**How to avoid:** 可能不可用的属性一律 `tryGetProperty` / `getPropertyString`。

### Pitfall 10：0.42.0 的 `update_pkt_cache` 两次叠加 `sub-delay`（本轮新发现）
**What goes wrong:** 正 `sub-delay` 下缓存包被提前 `delay` 秒释放，使 HARD 变更后的丢失窗口比 `sub-delay = 0` 时更大；负延迟则相反。
**Why it happens:** `sub_read_packets` 先做 `video_pts = pts_to_subtitle(sub, video_pts)`（`native/mpv/sub/dec_sub.c:350`，已减 delay），末尾再把同一 `video_pts` 传给 `update_pkt_cache`（`:402`），而后者又加一次 `sub_delay`（`:321`）。未合并 PR #19054 的第一个 commit（`3ec745ad42`「dec_sub: don't apply --sub-delay twice」）正是删掉这一行（`C:/Users/REDACTED/AppData/Local/Temp/p38-upstream-20261228/pr-19054.diff`，方法层面理解，不复用）。正常播放不受影响（包已解码进 ASS 轨，释放只影响重解码窗口）。
**How to avoid:** P1 的 sub-delay 矩阵（0 / +0.5 / −0.29）把这一条单独记成结论；它不影响「命中」判定，但影响 Phase 40 文档里对规避前提的描述。

## Code Examples

### CE-1 SUBI-01：一条命令证明「diff 逐行只有空白 / 尾逗号变化」（本轮实跑通过）

```bash
# 在仓库根；$F 是 dart format --output=show 的结果（去掉末尾的 "Formatted 1 file ..." 汇总行）
dart format --output=show packages/mpv_kit_video/lib/src/video_controller.dart | head -n -1 > "$F"
cmp <(tr -d ' \t\r\n' < packages/mpv_kit_video/lib/src/video_controller.dart) <(tr -d ' \t\r\n' < "$F")   # PROOF-A：退出 0
dart format --output=show packages/mpv_kit/lib/src/core/mpv.dart | head -n -1 > "$F"
cmp <(tr -d ' \t\r\n,' < packages/mpv_kit/lib/src/core/mpv.dart) <(tr -d ' \t\r\n,' < "$F")            # PROOF-B：退出 0
echo "$(tr -cd ',' < packages/mpv_kit/lib/src/core/mpv.dart | wc -c) $(tr -cd ',' < "$F" | wc -c)"       # 368 368：一增一减
# 落盘后再跑一次预检应为退出 0：
dart format --output=none --set-exit-if-changed packages/mpv_kit/lib/src/core/mpv.dart packages/mpv_kit_video/lib/src/video_controller.dart
```

### CE-2 SUBI-01：golden 本地门禁与通道套件

```bash
cmd //c "D:\\mpv_kit\\build\\phase24\\goldens\\build_all.bat"      # 13 个 video_renderer_*.exe（/W4 /WX）
bash build/phase24/goldens/run_all.sh                                # 13 行 rc=0 + "ALL rc=0"
sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256   # 15 行 OK
cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test                   # 同 flutter-plugin.yml:116-117
```

### CE-3 真实 bundle 上跑现有测试（本轮实跑：`+1: All tests passed!`，exit 0，无残留进程）

```bash
cd /d/mpv_kit
H=/d/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib
export PATH="$H:$PATH" MPV_KIT_LIBMPV_PATH="$(cygpath -w "$H/libmpv-2.dll")" MPV_KIT_REQUIRE_LIBMPV=1   # 同一条命令里导出
cd packages/mpv_kit && timeout 180 dart test test/player_test.dart --name "delays, loops and adjustments round-trip"
```

### CE-4 探针骨架（签名 / 调用形态；非实现）

```dart
// Player/Mpv 侧可用的原语（packages/mpv_kit/lib/src/player/player.dart、core/mpv.dart）
Player(options: const {'vo': 'null', 'ao': 'null', 'keep-open-pause': 'no', 'sub-auto': 'no'});
await player.open(wavPath, play: false);                                  // player.dart:801
await player.mpv.commandAsync(['sub-add', assPath, 'select']).result;     // player.dart:1264 的底层
await player.seek(Duration(seconds: 3), exact: true);                     // player.dart:893（absolute+exact）
player.mpv.setProperty('sub-ass-override', 'force');                      // mpv.dart:707（同步；HARD 重建在返回前完成）
final text = player.mpv.getPropertyString('sub-text') ?? '';              // mpv.dart:787；多事件以 '\n' 连接
final start = player.mpv.tryGetProperty('sub-start');                     // mpv.dart:771；null = 当前无字幕
final sid = player.mpv.getProperty('sid');                                // int tid，或 false（= no，player.dart:1967）
final rows = (player.mpv.getProperty('track-list') as List).cast<Map<String, Object?>>();  // :1980 的 _maps 同形
// 等 playback-restart：Pattern 1（thumbnail_test.dart:376-380）
```

### CE-5 Private Bytes / Working Set 测量（命令语法本机实跑通过；对 dartvm 的采样循环是设计）

```powershell
# 进程按 PID 取（Get-Counter 的实例名在多个 dart.exe 并存时是 dart / dart#1 … 不可靠）
$p = Get-Process -Id <pid>; "{0:N2},{1:N2},{2}" -f ($p.WorkingSet64/1MB), ($p.PrivateMemorySize64/1MB), $p.Handles
# 可选交叉核对（本机 zh-CN 系统接受英文计数器名，实测返回 63.77 MiB）：
(Get-Counter '\Process(powershell)\Private Bytes').CounterSamples[0].CookedValue / 1MB
```

### CE-6 SUBI-08：本地 PATCH-DRIFT 留证（脚本自己 clone；需网络与 GNU patch，二者本机都有）

```bash
cd /d/mpv_kit && https_proxy=http://127.0.0.1:7897 http_proxy=http://127.0.0.1:7897 bash tools/check_patches.sh 2>&1 | tee .planning/phases/38-subi/evidence/patch-drift-local.txt
# 期望末行：PATCH-DRIFT OK base=b0841e8… patches=7
```

### CE-7 #19053 的 C 探针形态（仅 Q7 方案 A'；不进 native/tests/）

```c
// tools/sub_lines_probe.c — 只用 libmpv 客户端 API：mpv_create → mpv_set_option_string("vo","null")
// → mpv_set_option_string("sub-file", <空 .ass>) → mpv_initialize → mpv_command("loadfile <wav>") →
// 等 MPV_EVENT_PLAYBACK_RESTART → mpv_get_property("sub-lines", MPV_FORMAT_NODE, &node) → 打印 node.count → 退出码 0/1/77
// 编译：cc -fsanitize=address,undefined … -L"$PWD/prefix/lib" -lmpv（与 sanitizers job 的 libmpv 同套 sanitizer 标志）
```

## Validation Architecture

> `workflow.nyquist_validation` 未显式关闭（init JSON `nyquist_validation_enabled: true`），本节必写。编排者据本节生成 VALIDATION.md。

### Test Framework

| Property | Value |
|---|---|
| Framework | `package:test` 1.31.1（`packages/mpv_kit/test/`，`dart test`）；`flutter_test`（`packages/mpv_kit_video/test/`） |
| Config file | `packages/mpv_kit/dart_test.yaml`（tags `format` / `failure-injection` / `lifecycle`）；`analysis_options.yaml` 每包一份 |
| Quick run command | `cd packages/mpv_kit && dart test test/<probe>_test.dart`（CE-3 的三条 env 先导出） |
| Full suite command | CI 写法：`cd packages/mpv_kit && dart analyze --fatal-infos && dart test`（`native-verify.yml:810`），coverage 门 ≥80%（`:130`） |
| CI 覆盖点 | 六条 Dart 腿（`linux`×2、`macos`×2、`windows`×2）跑 `dart test`；`flutter-plugin.yml` 三平台只跑 `mpv_kit_video` |

### 探针总表（fixture / 观测点 / 判据 / 运行环境）

| ID | 对应 | Fixture（全部自产） | 观测点（拉取属性） | 命中 / 通过判据 | 运行环境 |
|---|---|---|---|---|---|
| **P0** 前提钉死 | ROUT-05 | 2 s WAV（`_writeSilentWav`）+ 3 行重叠 `.ass` | `mpv-version`、`pause`、`core-idle`、`sub-text` | (a) `mpv-version` 含 `0.42.0`；(b) `keep-open-pause: no` 下播到 EOF 后 `pause == false`，默认下 `pause == true`（钉死规避）；(c) 暂停 + 精确 seek + 等 restart 后 `sub-text` 非空（钉死 `vo=null` 拉取有效） | 本机 + 六腿 |
| **P1-A** #19022（外挂 ASS，暂停） | SUBI-02 | 10 s WAV + `.ass`：3 条重叠 Dialogue 0.5–7.5 s（记 A/B/C） | `sub-text`（行数 = `\n`+1）、`sub-text/ass-full` | **命中** = seek 3 s 后 `sub-text` = 3 行 → `sub-ass-override no→force` 后 < 3 行（预期 1 行，`dec_sub.c:413` 只从 `cached_pkt_pos` 重解码） | 本机 + 六腿 |
| **P1-B** #19050（报告场景 = 播放中；**本阶段的探针在暂停态量**） | SUBI-04 | 同上，`sub-ass yes→no→yes` 或 `sub-ass-style-overrides` 交替 | `sub-text` 行数 | 命中 = 行数下降；同 P1-A 记录。编排者预实测与 38-02 的 B 都是暂停态（公共前置：暂停、已 seek 到 3.0 s）；「播放中」变体没有探（UNVERIFIED），结论表照此标注 | 本机 + 六腿 |
| **P1-C** 对照（不应丢） | — | 同 P1-A | `sub-text` | `sub-font-size` 45→35→65、`sub-pos` 100→95→65 后行数不变（源码依据：`options.c:384`、`osd.c:49`，仅 `UPDATE_OSD`） | 本机 + 六腿 |
| **P1-D** sub-delay 矩阵 | SUBI-04（新发现 Pitfall 10） | 同 P1-A，`sub-delay` ∈ {0, +0.5, −0.29} | `sub-text` 行数 | 记录正延迟是否使丢失更早 / 更多（只记录，不改判据） | 本机 + 六腿 |
| **P1-N** 轻推 | ROADMAP:847 UNVERIFIED | 同 P1-A | `sub-text` | 有效 = 同位置 `seek 3 absolute+exact` 后恢复 3 行；同时记录 `time-pos` 是否变化 | 本机 + 六腿 |
| **P1-S** SRT 变体 | #19050「SRT 同样」(CLAIMED) | 同 P1-A 但 `.srt` | `sub-text` | 记录 | 本机 + 六腿 |
| **P2** #16580 | SUBI-02 | WAV + 两个外挂 `.ass`（X、Y） | `sid`、`secondary-sid`、`track-list`（`id` / `selected` / `main-selection` / `external-filename`） | **命中** = 见 Q5 步骤 4/5 的期望值（重载主轨：sid→新 tid、secondary 不变；重载次轨：次轨成主轨、`secondary-sid`→no、原主轨被取消选中；新 tid = 现存最大 sub tid + 1） | 本机 + 六腿 |
| **P3** #18676 | SUBI-02 / SUBI-07 | 20 s WAV + `fixtures/pgs/sub.sup`（字幕 2–6 / 8–12 / 14–18 s） | `sub-start` / `sub-end`（`tryGetProperty`）、`sub-text`（恒空，作反证） | **命中** = seek 到 4.0 s 并等 restart 后 `sub-start == null`（对照：不 seek、从头顺播进 3.0 s 后暂停时 `sub-start == 2.0`）；**配方验证** = 命中后 `sub-reload` → `sub-start == 2.0`（报告者陈述，CLAIMED） | 本机 + 六腿 |
| **P4** #19053 | SUBI-03 | 空 `.ass`（只有 `[Script Info]`）或未选轨 | `sub-lines` 节点数组长度 | Linux sanitizers：UBSan 报 `null pointer passed as argument 1`（`dec_sub.c:628`）并 `halt_on_error=1` 中止 = 命中；六条普通腿：不崩且返回空数组 = 「无可见影响」 | **只能 CI**（sanitizers job）；普通行为六腿 |
| **P5** #15172 | SUBI-04 | 外挂 `.vtt`：含 `NOTE` / `STYLE` 块、cue id、两条正常 cue | `sub-text` | 外挂路径不漏（上游评论称外挂不复现，CLAIMED）→ 只作记录；**内嵌 MKV 变体本轮无法造样本**（需 ffmpeg）→ UNVERIFIED | 本机 + 六腿（外挂） |
| **P6** #18286 默认 SDR | SUBI-06 | 无（属性默认值） | `target-colorspace-hint`、`target-colorspace-hint-mode` | `getPropertyString('target-colorspace-hint') == 'auto'`（mpv 0.42.0 默认值；2026-12-29 编排者勘误：原写 `no`，系误读——`vo_gpu_next.c:262` 选项表 + `:275` 默认 `-1`、`options.rst:7415`、本机真实 bundle 实测 `auto`；可否决）；`packages/*/lib` 非生成代码零引用（本轮 grep 实测） | 本机 + 六腿 |
| **P7** #18532 / #18856 | SUBI-06 | 外挂 `.ass`：零时长 `Dialogue` 标记 @ 0:00:00.00 + 两条定时行（0.5–1.5 / 2.0–3.0）+ WAV | `sub-text` | 通过 = 1.0 s 处含 "First line"、2.5 s 处含 "Second line"（FFmpeg 8.1.3 不复现，`native/build/ffmpeg.sh:10`） | 本机 + 六腿 |
| **P8** 模糊临时内存 | SUBI-04 | `\blur` 重型 `.ass`（本轮给时间表） | Working Set / Private Bytes 采样 | **只记录量级**；旋钮见 Q8 | 本机 Windows（真机）；可选 CI |
| **P9** DirectWrite 引用泄漏 | SUBI-04 | 带 ASS 字幕的实例反复 create/dispose N 次 | Private Bytes 随次数的斜率 | 只记录是否线性增长 | **本机 Windows 真机**（DirectWrite provider 只在 Windows bundle：`libass-9.dll` 含 `directwrite (with GDI)` 字符串，本轮实测） |
| **P10** #19009 | SUBI-04 | 内嵌 PGS + 反向 seek | — | **只记录不处置**：issue 自述 `--vo=null` 下不复现（CLAIMED）→ 本仓库探针（`vo=null`）结构上不覆盖；记录到结论表 | 无 |
| **P11** SUBI-01 | — | 两份保护面文件 | PROOF-A / PROOF-B + golden 13 套 + 通道套件 | 见 CE-1 / CE-2 | 本机；三平台 CI 需推送（用户决定） |
| **P12** SUBI-08 | — | `tools/check_patches.sh:75` | 脚本末行 | `PATCH-DRIFT OK base=b0841e8… patches=7` | 本机（需网络 + 代理） |

### Sampling Rate
- **Per task commit:** 该任务对应的探针文件 `dart test test/<file>`（CE-3 env）+ `dart analyze --fatal-infos`。
- **Per wave merge:** `cd packages/mpv_kit && dart test`（全套）+ `flutter test`（`mpv_kit_video`）。
- **Phase gate:** 六条 CI 腿绿（需推送）+ sanitizers job 绿 + 本机 golden / PATCH-DRIFT 留证。

### Wave 0 Gaps
- [ ] `packages/mpv_kit/test/fixtures/subtitle_probe.dart` — 共享助手（Pattern 1 / 3、WAV / ASS 写出、`subTextLines`、`trackRows`）
- [ ] `packages/mpv_kit/test/fixtures/pgs/sub.sup` + `README.md` — 从本轮临时产物复制（Q6 的 sha256 作为完整性断言）
- [ ] `tools/sub_lines_probe.c`（仅 Q7 方案 A'）+ `.github/workflows/native-verify.yml` sanitizers job 新增一步
- [ ] CI 推送 / 派发（编排者，需用户决定）

### 只能人工或只能 CI 的项
- **只能 CI：** P4 的 sanitizer 行为；三平台通道套件与六腿 `dart test`（需推送）。
- **只能本机 Windows 真机：** P9 DirectWrite；P8 的可靠数字。
- **本机做不到：** 任何需要 ffmpeg 的 fixture（内嵌 ASS 轨的 MKV、内嵌 VTT 的 MKV、HDR10+PGS 样本）；#18286 的 HDR 路径本身（裁定只做默认路径回归）。

## 路由行草案（ROUT-06）

> 列同 `SKILL.md:144-149`。`read_first` 第一项：每个 PLAN 的第一个任务、以及每个改产品代码 / 测试或需做处置选择的任务，固定为 `D:/mpv_kit/.claude/skills/mpv-kit-task-router/SKILL.md`（下表标 ★）。影响面查询（`get_impact_radius_tool`，限定 `packages/`）由编排者在 T1 实际改动前重跑并留痕。

| # | 任务 | 任务类型 | skill | agent | 工具 | 执行者 | 证据标注 | 门 | 可能停点 |
|---|---|---|---|---|---|---|---|---|---|
| T0 ★ | 读路由 Skill + 复核本研究的 VERIFIED 行号（抽样 5 处） | 文档 / 计划 | 本 Skill | gsd-planner → gsd-executor | Read / Grep | 执行器 | file:line | 门 1 ✓ | — |
| T1 ★ | **SUBI-01** 纯格式化独立提交（先 `--output=none` 预检 → PROOF-A/B → 落盘 → PROOF 复跑 → golden 重建 + `run_all.sh` + `sha256sum -c` → 通道套件 → 提交信息注明「纯格式化」） | 保护面内、用户授权（裁定 ⑤）的纯格式化 | 本 Skill 门 1 (c) | gsd-executor（写）；gsd-verifier（验收） | `dart format`；CE-1 / CE-2；code-review-graph（编排者）；三平台 CI（编排者派发，需用户推送决定） | 执行器：format + 本地门禁；编排者：影响面查询留痕 + CI 派发 | PROOF 退出码 + 13 行 `rc=0` + `ALL rc=0` + 15 行 sha256 OK + 通道套件通过数；CI 腿未推送则标 UNVERIFIED | 门 1 ✓；门 2 ✓（预检即先验证再改） | **(c)** diff 含任何非空白 / 非尾逗号变化，或 golden 出现非预期变动（Showstopper） |
| T2 | **SUBI-08** `tools/check_patches.sh` 加 `--exclude=.mimosa` + 理由注释；本地跑出 `PATCH-DRIFT OK … patches=7` 留证 | 门禁脚本改动（`tools/`，非保护面） | 本 Skill 门 2 通用形式 | gsd-executor | Read / Edit；`bash tools/check_patches.sh`（经代理） | 执行器 | 改前一次红（`Only in native/mpv: .mimosa`）+ 改后一次绿的原始输出 | 门 2 ✓（先跑红再改） | — |
| T3 ★ | **SUBI-07** 建库 PGS fixture：复制本轮产物 → `fixtures/pgs/sub.sup` + README；测试断言 sha256 | 第三方脚本产物的入库 | 本 Skill 安全与合规路由 | gsd-executor | sha256sum；Write | 执行器（脚本审查记录 = 本研究的 Q6 + 编排者通读） | sha256 `f621317a…` + 1,683 B | 安全与合规 ✓ | — |
| T4 ★ | **P0 前提钉死**：共享助手 + `mpv-version` / keep-open-pause / `vo=null` 下 `sub-text` 拉取 | 真实 bundle 测试 | 本 Skill 测试卫生路由 | gsd-executor | CE-3 env；`dart test` | 执行器跑并清理残留进程 | 「测过且通过」逐项列出；没跑的腿标 UNVERIFIED | 测试卫生 | — |
| T5 ★ | **P1 #19022 / #19050 家族**（A/B/C/D/N/S） | 社区缺陷复现探针 | 本 Skill 门 2 + 测试卫生 | gsd-executor | 同上；`gh` 启动日复核（编排者） | 执行器写 / 跑探针；编排者复核上游 | 命中 / 不复现 + 证据 + `file:line`（`dec_sub.c:321`、`:327`、`:413`；`sd_ass.c:1101-1107`） | 门 2 ✓；门 1 ✓ | **(a)** 命中且 Dart 规避不可行时停下呈报 |
| T6 ★ | **P2 #16580** | 同上 | 同上 | gsd-executor | 同上 | 同上 | 重载前后 `sid` / `secondary-sid` / `track-list` 原值 + `command.c:6871`、`loadfile.c:897-901`、`:903-914` | 门 2 ✓；门 1 ✓ | 不触发 (a)（上游无修复 PR，`ADVISORY-patch-ladder.md:35`） |
| T7 ★ | **P3 #18676** | 复现探针 + 第三方样本合规 | 本 Skill 门 2 + 安全与合规 + 测试卫生 | gsd-executor | `tryGetProperty('sub-start')` | 同上 | `sub-start` 三态（顺播 / seek / sub-reload 后）+ `demux_lavf.c:171-222`（无 `sup` 特判）、`:1934`、`:1983` | 门 2 ✓；门 1 ✓ | **(a)** 命中时按阶梯只做文档配方「拖动后 `sub-reload`」；用户不接受该配方 → 停下呈报 |
| T8 ★ | **P4 #19053**：C 探针 + sanitizers job 新步（方案 A'）；或在普通六腿记录「无可见影响」 | CI 改动（`.github/`，非保护面） | 本 Skill 门 1 | gsd-executor（写探针）；编排者（派发） | `cc -fsanitize=address,undefined`；CI 日志 | 执行器写；编排者派发并归档日志 | sanitizer 日志原文（命中 = UBSan 报告 + 中止） | 门 1（CI 改动需用户确认，见 U1） | — |
| T9 ★ | **P5 / P6 / P7**（#15172 外挂、#18286 默认 SDR、#18532 / #18856 守卫） | 复现探针 / 回归守卫 | 本 Skill 门 2 + 测试卫生 | gsd-executor | 同上 | 执行器 | 各自判据 | 门 2 ✓ | — |
| T10 | **P8 / P9** 内存观察（Windows 真机） | 内存 / 性能测量 | 本 Skill 门 1 停点 (b)（Phase 41 的停点；本阶段只记录不处置） | gsd-executor | CE-5 PowerShell | 执行器测量；只记录 | 前后数值 + 场景；不做旋钮 | 门 1 ✓（裁定 ⑦：只写文档配方） | 不触发 (b)（本阶段不落地旋钮） |
| T11 ★ | **SUBI-05** 结论表 + 逐项阶梯留证 + 更正 `ROADMAP.md:841`（`#19054` 只关联 #19050） | 文档 / 处置选择 | 本 Skill 门 2 阶梯 | gsd-executor（文档）；编排者（路线图更正） | Read / Edit | 规划链路 | 每项：命中 / 不复现 + 证据 + 阶梯落点 | 门 1 ✓ | **(a)** 若 T5 / T7 命中且需用户定 |
| T12 | CI 派发与结果归档（六腿 + sanitizers + 三平台通道套件） | CI | 本 Skill | 编排者 | `gh`（经代理） | 编排者（用户推送决定后） | run id + 各腿结论；没跑的标 UNVERIFIED | 门 1（推送 = 用户决定） | (d) 不适用（不打 tag） |

## UNVERIFIED 清单（执行期必须实测钉死，不得写成已知有效）

| # | 项 | 由谁钉死 | 现有依据 |
|---|---|---|---|
| U1 | `keep-open-pause: no` 的运行期效果 | P0 | 源码 `playloop.c:1005`、手册 `options.rst:3476-3479`（VERIFIED 读到）；效果未实测 |
| U2 | `vo=null` 下暂停 + 精确 seek 后 `sub-text` 是否反映重建结果 | P0、P1 | 拉取属性按 `playback_pts` 求值（`command.c:3514-3524`，VERIFIED）；运行期未测 |
| U3 | #19022 / #19050 在本 bundle 是否命中（外挂 ASS / SRT 变体） | P1 | 根因链源码同构（VERIFIED）；报告者 `results.json`（CLAIMED） |
| U4 | 「同位置 exact seek 轻推」是否恢复 | P1-N | 仅 issue 作者步骤（CLAIMED） |
| U5 | #16580 的运行期值（新 tid 编号、`secondary-sid` 变化） | P2 | 源码推断（VERIFIED 行号）；未运行 |
| U6 | #18676 在本 bundle 的 FFmpeg 8.1.3 上是否命中；`sub-reload` 配方是否有效 | P3 | 报告者在 FFmpeg 8.1.1/8.1.2 上复现（CLAIMED）；`make-sup.py` 产物能否被本 bundle 的 `sup` demuxer 接受未测（demuxer 存在：`avformat-62.dll` 含 `"sup"` + `"raw H…"` 字符串，VERIFIED） |
| U7 | #19053 在 glibc / UCRT / libSystem 上的实际行为；UBSan 是否报并中止 | P4 | 结构 VERIFIED（`dec_sub.c:628`、`:632`）；报告者称无 UBSan 无可见影响（CLAIMED） |
| U8 | #15172 在本 bundle 是否仍可复现（需内嵌 VTT 的 MKV） | 无样本 | 上游 2026-05-26 评论称 VTT 上已无法复现（CLAIMED） |
| U9 | libass 0.17.5 模糊临时内存的运行期量级 | P8 | 分配公式 VERIFIED（`ass_blur.c:187-192`）；数值未测 |
| U10 | DirectWrite 引用泄漏是否在本 bundle 线性增长 | P9 | 测量命令语法本机通过；数值未测 |
| U11 | Dart VM 能否在 ASan 拦截器下运行（Q7 方案 A） | 仅 CI | 通用 dlopen + ASan 知识（`[CITED: stackoverflow.com/questions/77070717]`，MEDIUM）；Dart 未验证 |
| U12 | 三平台通道套件与六腿 `dart test` 对本阶段改动的结论 | 推送后 CI | 需用户推送决定 |
| U13 | `check_patches.sh` 改后本地末行是否恰为 `PATCH-DRIFT OK base=b0841e8… patches=7` | T2 | 脚本逻辑 VERIFIED；未运行（本研究无网络命令授权） |
| U14 | 清理挂起进程的具体命令 | T4 首个集成测试 | `tasklist` 基线 diff 本轮实测可用；`taskkill /PID <pid> /T /F` 未运行 |
| U15 | `.sup` 样本对真实蓝光（非零 DTS）的代表性 | 永久局限 | DTS 全 0（本轮解析实测）；第三方质疑（`ADVISORY-patch-ladder.md:107`） |

## 需要用户裁定的问题

> 门 1 四类（补丁阶梯第 ③ 级 / 内存副作用 / 保护面改动授权 / 不可逆发布）本阶段**当前没有**需要立刻裁定的问题：T5 / T7 是否触发停点 (a) 取决于探针结果；内存旋钮不落地（裁定 ⑦）；保护面只做已授权的纯格式化（裁定 ⑤）；不发布。下面是**常规选择之外**、因涉及 CI 工作流或推送而需用户点头的项，以及停点 (a) 的预备事实。

### U-A：#19053 的 sanitizer 探针落点（涉及改 `.github/workflows/native-verify.yml`）
- **问题：** SUBI-03 要求「在 Linux CI sanitizers 上探针」，但现有 sanitizers job 只跑 `native/tests`（0 个字幕测试），而 `native/tests/` 属保护面。探针放哪里、要不要改 CI 工作流？
- **已核实事实：** sanitizers job（`native-verify.yml:687-737`）已把 ASan+UBSan 的 libmpv 装到 `prefix/`，随后只 `meson test` `native/tests`（:727-736）；`-Dtests=false`（:20、:718）使上游自带的任何测试都不编；`native/tests/meson.build` 的 `test()` 列表零字幕项（本轮 grep）。`.github/` 不在保护面清单内，但它是门禁工作流。
- **可选方案与后果：**
  1. **方案 A'（推荐）：** 新建 `tools/sub_lines_probe.c`（CE-7 形态，C11，返回 0/1/77 约定）+ sanitizers job 在「Native tests under sanitizers」之后加一步：用同一套 `-fsanitize=address,undefined` 编译并链接 `prefix/lib/libmpv.so.2`，`LD_LIBRARY_PATH=prefix/lib:deps/lib`，`UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1`。代价：一个新文件 + 一步 CI；探针与被测库同为 instrumented，不依赖 Dart。风险：CI 改动需一次派发验证。
  2. **方案 A：** 同一 job 里 `dart-lang/setup-dart` + `dart test test/sub_lines_probe_test.dart`，`LD_PRELOAD=$(gcc -print-file-name=libasan.so)`。代价：Dart VM 在 ASan 拦截器下运行**未经验证**（U11）；Dart-only workspace 在该 job 还要 `sed` 掉 Flutter 成员（先例 `native-verify.yml:124`）。不推荐作为首选。
  3. **方案 B：** 独立工作流 `.github/workflows/subtitle-sanitizers.yml`，复用 `deps-verify-linux-ubuntu-24.04-<hash>` 缓存键。代价：多一份工作流要维护；隔离风险。
  4. **方案 D：** 把探针加进 `native/tests/`。代价：**触碰保护面 → 门 1 停点 (c)**，需显式授权；不推荐。
  5. **方案 E（零 CI 改动）：** 只在六条普通 Dart 腿读空轨 `sub-lines` 并记录「不崩 / 返回空」。代价：拿不到 sanitizer 结论，只能写「无 UBSan 时无可见影响」，SUBI-03 的字面要求未满足。
- **建议：** 方案 A'；若用户不接受改 CI，退到方案 E 并把 SUBI-03 结论如实降级为「仅普通构建行为」。

### U-B：SUBI-01 的「三平台 CI 复验」需要推送
- **问题：** `flutter-plugin.yml` 由 `push: branches: [main]` / `pull_request` / `workflow_dispatch` 触发（:7-10），三者都以提交在远端为前提；常设约束「不推送」。
- **已核实事实：** 本地可完成全部本机门禁（PROOF、golden、通道套件）；CI 腿只能由编排者在用户决定推送后派发。
- **可选方案与后果：** (1) 用户批准一次推送 → CI 腿 VERIFIED；(2) 不推送 → 结论表该腿写「因环境没跑（未推送）」，SUBI-01 不因此阻塞后续探针任务，但 Success Criterion 1 的「三平台 CI 复验绿」在推送前不能标完成。
- **建议：** 计划里把 T12 设为显式的「等待用户推送决定」检查点，不自行推送；探针任务不依赖它。

### U-C：需要 ffmpeg 的 fixture 变体（内嵌 ASS 的 MKV、内嵌 VTT 的 MKV）
- **问题：** #19022 的内嵌轨变体与 #15172 的内嵌 VTT 都需要 ffmpeg 复用；本机无 ffmpeg；CI 只有 `hwdec-samples` / `macos` / `windows` job 有。
- **已核实事实：** 外挂文本字幕走同一条根因链（Pitfall 1 的 `dec_sub.c` 行号，VERIFIED）；上游 #19050 称外挂同样触发、SRT 同样（CLAIMED）；#15172 的上游评论称外挂 VTT **不**复现（2025-12-05，CLAIMED）。
- **可选方案与后果：** (1) 推荐：P1 以外挂 ASS / SRT 为判据，内嵌变体只在外挂**不复现**时再议；(2) 为内嵌变体新增 `hwdec-samples` 式的 ffmpeg 造样 job 并以 artifact 传给六腿 → 多一个 job、`linux` 腿要加下载步，成本明显；(3) 接受 #15172 内嵌路径永远 UNVERIFIED（上游亦称可能已不可复现）。
- **建议：** (1) + (3)；#15172 只做外挂 VTT 记录并标注局限。

### U-D（告知，不需裁定）：`tools/check_patches.sh` 的改动范围与回滚
- 改动 = 第 75 行追加 `--exclude=.mimosa` + 第 14 行与第 73-74 行注释同步（脚本自带的规矩：「Anything else that would need excluding must be added here with an explicit justification comment」，`tools/check_patches.sh:14-16`）。回滚 = `git revert` 该单文件提交。`tools/` 不在保护面清单。

### 停点 (a) 呈报的预备事实（若 T5 / T7 命中且 Dart 规避不可行时直接套用四段格式）

- **问题：** 命中 #19022 / #18676，唯一根因修复在未合并 PR（#19054 / #18911），是否携带？
- **已核实事实（VERIFIED，本轮）：** PR #19054 仍 OPEN、0 review、CI 未运行，且 12-27 后扩大为 2 commit / 4 文件（+129/−5），只 `Fixes #19050`、不关联 #19022（编排者 2026-12-28 取证）；它现在捆绑**两个**修复（可见包保留 + `sub-delay` 二次叠加，后者在 0.42.0 确实存在：`dec_sub.c:321` + `:350`）；新版本能否干净应用 v0.42.0 未重验。PR #18911 OPEN、改所有 `.sup` 的 seek 行为、有第三方质疑、样本 DTS=0。本仓库 `native/tests` 零字幕测试；`-Dtests=false` 使上游测试在本 CI 不编。Dart 规避的候选：#19022 = diff 写入 + HARD 先写 + 暂停态轻推（轻推有效性 U4）；#18676 = 文档配方「拖动后 `sub-reload`」（有效性 U6，且 `sub-reload` 自带 #16580 副作用，`command.c:6871`）。
- **可选方案与后果：** 严格阶梯（裁定 ⑩）：Dart 规避 + 文档，不携带；或用户逐次授权携带（无先例、需自审自测、rebase 时重落地）。不做 = 问题留在用户端。
- **建议：** 不自行放行；按裁定 ⑩ 默认走 Dart 规避 + 文档，等用户逐次决定。

## 需要编排者补取的证据（子 agent 不能跑 `gh` / code-review-graph）

| 目的 | 命令（`gh` 须在同一条 Bash 命令里 `export https_proxy=http://127.0.0.1:7897`） | 何时 |
|---|---|---|
| T1 影响面留痕（ROUT-06，Phase 38 实际改动时重跑） | `get_impact_radius_tool(changed_files=[packages/mpv_kit/lib/src/core/mpv.dart, packages/mpv_kit_video/lib/src/video_controller.dart], max_depth=1, detail_level=compact)` | T1 落盘前 |
| 执行日上游复核（PR 是否仍 OPEN / 是否再扩大 / 是否合并） | `gh pr view 19054 --json state,mergeable,headRefOid,additions,deletions,changedFiles,reviewDecision`；同 19057、18911、18991；`gh issue view 19022 --json state,comments` | T5 / T7 启动日 |
| PR #19054 新 head 能否干净应用 v0.42.0（仅当停点 (a) 需要呈报时） | `gh pr diff 19054 > <隔离目录>/pr-19054.diff` 后，在 `.planning/tmp/` 的纯净 v0.42.0 浅克隆里 `git apply --check --verbose`（只做方法验证，不入库） | 停点 (a) 前 |
| 推送 / CI 派发后的结果归档 | `gh run list --workflow native-verify.yml --limit 3`；`gh run view <id> --json jobs` | 用户批准推送后 |
| Mimosa 提交钩子结论是否完整 | 编排者在提交时观察（`scanner_enobufs` 则不得宣称安全） | T1 / T2 提交时 |

## 逐项作答 Q1–Q12（证据与定位）

### Q1 SUBI-01 纯格式化提交的可验证事实 — 全部 VERIFIED（本轮实跑）
- **Dart SDK：** `Dart SDK version: 3.14.3 (stable) (Tue Dec 8 00:01:08 2026 -0800) on "windows_x64"`。**formatter 配置：** `packages/mpv_kit/analysis_options.yaml` 与 `packages/mpv_kit_video/analysis_options.yaml` 都**没有** `formatter:` 段，仓库根无 `analysis_options.yaml` → 用 SDK 默认：`--page-width`「defaults to "80"」、`--trailing-commas`「automate (default)」（`dart format --help --verbose`）。
- **format-dirty 预检：** `dart format --output=none --set-exit-if-changed <file>` 两份都是 `Changed …` + `Formatted 1 file (1 changed)`，**退出码 1**。
- **`mpv.dart` diff（`diff -U0`，4 个 hunk，13 行增删）：** `@@ -157,0 +158 @@` 新增空行；`@@ -165 +166 @@` `      onSourceError;` → `  onSourceError;`；`@@ -954 +955,4 @@` `bindings.requestLogMessages(handle, minLevel.toNativeUtf8(allocator: a)),` 拆成 4 行并在 `minLevel.toNativeUtf8(allocator: a)` 后**加**尾逗号；`@@ -1163,4 +1167 @@` `_addIfOpen(` 四行签名并成一行、**删**尾逗号。逗号总数 368 → 368（一增一减）。去全部空白后 `cmp` 在第 28808 字节起不同；去全部空白**和逗号**后 `cmp` 退出 0（sha256 前缀 `717263f02f84bffe`）。
- **`video_controller.dart` diff（2 个 hunk，6 行增删）：** `@@ -218,2 +218 @@` 条件折行并成一行；`@@ -228 +227,2 @@` `details: 'textureId: …'` 拆成两行。去全部空白后 `cmp` 退出 0（sha256 前缀 `93266790e66080ef`）。
- **基线：** HEAD `616bf10`；`git rev-parse HEAD:<path>` = `2a39333fb00ab4939a8430035c591bd522eff804`（mpv.dart）、`a53ccab097d77eeb18875caa487db41f5bcf76bf`（video_controller.dart）；两文件零 CR 字节；`.gitattributes` = `* -text`；`git status` 对两文件为空。→ 与 `.planning/research/SUMMARY.md:153` 的 CLAIMED（13 行 / 6 行 / 两处尾逗号）**逐项相符，本轮升级为 VERIFIED**。
- **一条命令的证明：** CE-1（`tr -d ' \t\r\n'` / `tr -d ' \t\r\n,'` + `cmp`）。注意 `git diff -w --ignore-blank-lines` **不够**（Pitfall 1）。
- **golden 本地门禁：** `build/phase24/goldens/run_all.sh`（13 个 `video_renderer_*`，末行 `ALL rc=0`，每行 `name rc=…`）；二进制由 `build_all.bat`（MSVC `/W4 /WX`，`vcvars64 -vcvars_ver=14.44`）产出，现存 exe 时间 2026-12-03、早于 `6cda92d`（2026-12-04 02:07:59 +0800，改 `native/tests/video_renderer_fault_test.cc`）→ 先重建；冻结清单 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`（15 行，`sha256sum -c`）。golden 测的是 `packages/mpv_kit_video/src/*.cc` 与 `native/tests/*.cc`，与 Dart 文件无编译关系 → 对 SUBI-01 是路线图规定的保护面复验（`ROADMAP.md:746`、`:828`），预期零变化。
- **`mpv_kit_video` 通道套件：** `cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`（`.github/workflows/flutter-plugin.yml:116-117`；文件级 = `test/controller_channel_test.dart` + `test/video_controller_test.dart`）。本机 Flutter 3.50.3。
- **三平台 CI：** `.github/workflows/flutter-plugin.yml`，`on: push: branches: [main]` / `pull_request` / `workflow_dispatch`（:7-11），矩阵 `ubuntu-24.04` / `windows-2025` / `macos-15`（:21-29）；libmpv 来自 hook 下载的 pin bundle（「Locate the hook-bundle libmpv」:81-104，设 `MPV_KIT_LIBMPV_PATH`、PATH、`MPV_KIT_REQUIRE_LIBMPV=1`；Windows 用 `cygpath -w`）。**需推送**（用户决定，U-B）。
- **33-01 先例：** `.planning/milestones/v0.1.10-phases/33-life-c-6-method-channel/33-01-SUMMARY.md:53` 与 `:162`：「`video_controller.dart` 基线（本计划之前）即 format-dirty，且两处偏差恰落在 … 严格校验区内——执行 format 会改写被 prohibition 逐字保护的校验行换行」。当时记的 `:207-208` / `:217` 因 33-01 自身插入代码已漂到本轮的 `:218-219` / `:228`（同一两处）。

### Q2 真实 bundle 测试基础设施 — VERIFIED（含一次实跑）
- **DLL 定位：** `README.md:89-101`（默认靠 hook；显式 `MPV_KIT_LIBMPV_PATH` 且目录必须在 PATH；Git Bash 下 PATH 条目用 POSIX 形式）；`library.dart:38`（非空 `MPV_KIT_LIBMPV_PATH` 是唯一候选）、`:82`（显式路径永不回退）、`:104`；`packages/mpv_kit_libs/hook/build.dart:72-75`（缓存目录 = `<shared>/build/<bundleTag>/<target>/`）。**本机 pin bundle：** `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（sha256 与 `MANIFEST.txt` 一致，`SOURCE.txt` = mpv 0.42.0 gpl）→ SKILL.md:115 / :179 的「本机 hook 缓存子目录名」UNVERIFIED 项**钉死为 `v0.1.10/windows-x64/lib`**（随 `bundleTag` 变，REL 后要改）。**双 DLL：** `.dart_tool/lib/libmpv-2.dll` 是另一份（Pitfall 2）。
- **现有等待模式：** `PlaybackRestartEvent` 订阅先行（`thumbnail_test.dart:376-380`、`:131-139`）；`observeProperty('core-idle').firstWhere((v) => v == false)`（`mpv_test.dart:574-576`）；`IdleEvent`（`playlist_test.dart:66-72`）；`_until(MpvState, predicate)`（`player_test.dart:15-17`，10 s 上限）；`Player(options: const {'vo': 'null', 'ao': 'null'})`（`:65`）。现有字幕相关 Dart 测试只碰 `sub-delay` / `sub-visibility`（`player_test.dart:133-149`、`api_surface_test.dart:188`），**没有任何字幕内容断言**。
- **keep-open 规避在本仓库测试里的写法：** `keep-open: no` 作为 `Player(options:)` 传入的先例在 `playlist_test.dart:513`；`keep-open: always` 在 `thumbnail_test.dart:35`、`:419`。`keep-open-pause: no` 目前**零先例** → P0 钉死。机制：`playloop.c:990-1011`、`:1005`、`:164-168`；`options.c:632`、`:1074`；`player.dart:129`。
- **实跑命令（CE-3）与结果：** `dart test test/player_test.dart --name "delays, loops and adjustments round-trip"` → `00:00 +1: All tests passed!`，`exit=0`；运行前后 `dart.exe`/`dartvm.exe`/`flutter_tester`/`mpv_kit_example` 进程数 15 → 15，新增 PID 为空。注意 `dart test` **没有** `--no-pub` 选项（本轮误用得退出码 64）；`packages/mpv_kit` 不依赖 `mpv_kit_libs`（`pubspec.yaml` 只有 `ffi` / `meta`），不会触发 bundle hook。
- **副产物提醒：** 运行前后 `git status` 的已修改跟踪文件（`.planning/config.json` 23:44、`.planning/state.json` 23:47、`*/.claude/state/runtime-reactive.jsonl`）均为 GSD 宿主 / IDE 钩子所写，早于或独立于本研究，**不是** Phase 38 的改动。

### Q3 探针样本从哪来 — VERIFIED（仓库与 bundle 事实）+ 处方
- **仓库现有可复用媒体：零。** `git ls-files` 在 `native/mpv/` 之外没有任何 `.mkv/.mp4/.ass/.srt/.vtt/.sup/.wav`；`native/mpv/test/samples/` 只有上游的 `.srt` 文本样本（`sdh_*.srt`、`sub.srt`），属 vendored 树只读。`tools/make_format_samples.sh` 需要 `ffmpeg` CLI（:5）且产物不入库（`MPV_KIT_FORMAT_SAMPLES`，`format_matrix_test.dart`）。本机 `.planning/tmp/thmb-03/media/p01–p16.mp4` 是 Phase 34 的未跟踪临时物，不可入库、来源不需追究——不用。
- **`lavfi://` 在本 bundle：** 可用作**载体**（`av://lavfi:testsrc2`、`sine` 等，现有测试已用；bundle `avfilter-11.dll` 含 `testsrc2` / `nullsrc` / `anullsrc` / `sine` 字符串），**不能产生字幕流**：libavfilter 没有 `subtitles` / `ass` / `drawtext` 滤镜（本轮对 `avfilter-11.dll` 做字符串扫描，三者 0 命中；FFmpeg 为 `ffmpeg.sh` 的 LGPL 构建）。且 lavfi 源不可精确 seek（`player_test.dart:21-24`）。
- **bundle 的字幕能力（pin v0.1.10 Windows，DLL 字符串实测）：** `avformat-62.dll` 含 demuxer `sup`（`"sup|raw H…"`）、`ass`、`srt`、`webvtt`、`sami`、`realtext`、`microdvd`、`subviewer`、`jacosub`、`mpl2`、`pjs`、`stl`、`vplayer`、`aqtitle`、`ttml`、`matroska`；`avcodec-62.dll` 含 `hdmv_pgs_subtitle` / `pgssub`、`webvtt`、`subrip`、`mov_text`、`dvbsub`、`dvdsub`。→ PGS / VTT / ASS / SRT 探针在本 bundle 都有所需解码器。
- **能否用外挂替代内嵌：** 能，且推荐。文本外挂轨 `fully_read`（`demux_lavf.c:168-169`、`:217`）整轨预载后仍走同一条包缓存 / 重解码链（Pitfall 1 行号），根因同构（VERIFIED）；上游 #19050 作者称外挂同样触发、SRT 同样（CLAIMED）；未合并 PR #19054 自带的测试样本是一个 `.ass` 文件（`test/samples/sub_redecode.ass`，编排者取证）→ 上游复现也是独立 `.ass`。#16580 本身就是外挂轨行为（`command.c:6841` 只允许外挂轨重载）。#18676 本身就是外挂 `.sup`。
- **处方（谁生成、怎么合规）：**
  - 文本样本（`.ass` / `.srt` / `.vtt`）：由测试在 `Directory.systemTemp` 写出（先例 `_writeSilentWav`），内容自写（不抄第三方文本）。
  - 载体：PCM WAV（测试写出）或 `av://lavfi:`；需要精确 seek 的探针用 WAV。
  - PGS：裁定 ⑧ 产物入库（Q6）。
  - 内嵌 MKV 变体：本机不可能；CI 需 ffmpeg job → U-C。
  - 来源合规：零第三方文件入库；报告者 `r113_complex.mkv` 不入库、不运行其 `probe.py`。

### Q4 探针 #19022 的观测点与触发清单 — VERIFIED（源码）
- **`sub-text` 在 `vo=null` 下：** 它是拉取属性，`mp_property_sub_text` 用 `pts = mpctx->playback_pts`（`command.c:3514`）调 `sub_get_text(sub, pts, type)`（`:3520`；`dec_sub.c:443-457`）；`playback_pts` 由 `handle_playback_time` 每轮 playloop 从 `video_pts` / 音频 pts 更新（`playloop.c:1131-1151`），暂停时仍是有效值。**结论：读值不依赖 TICK、不依赖 VO**；TICK 只管观察者通知（`command.c:4940-4944`）。→ `ROADMAP.md:847` 的 UNVERIFIED 项在源码层面可以回答「拉取有效」，但**运行期仍由 P0 钉死**（U2）。
- **`sub-text/ass-full` 在 0.42.0 存在：** `command.c:3503-3504`（`SD_TEXT_TYPE_ASS_FULL`），手册 `input.rst:3365-3367`。`sub-text` 多事件以 `\n` 连接（`sd_ass.c:869-928`，`:920` `append(b, '\n')`）→ **行数就是观测量**。
- **重建字幕轨的触发清单（`UPDATE_SUB_HARD`，本轮逐行读到）：** `sub-ass`（`options.c:318`）、`embeddedfonts`（`:332`）、`sub-ass-style-overrides`（`:333-334`）、`sub-ass-styles`（`:335-336`）、`sub-lavc-o`（`:352`）、`sub-ass-override`（`:390-396`）、`secondary-sub-ass-override`（`:397-403`）、`sub-font-provider`（`sub/osd.c:73`）、`sub-fonts-dir`（`osd.c:75`）。另有 `UPDATE_SUB_FILT`：`teletext-page`（`options.c:349`）。两者都会触发 `sub_redecode_cached_packets`（`command.c:8460-8463`：「Used with UPDATE_SUB_HARD and UPDATE_SUB_FILT」，`dec_sub.c:409`）。
- **不重建（仅 `UPDATE_OSD`）：** `sub-pos`（`options.c:384`，共享块 `.change_flags = UPDATE_OSD` `:416`）、`sub-scale`（`:386`）、`sub-visibility`（`:388`）、`sub-delay`（`:382`）、`sub-font-size`（`osd.c:49`，`sub_style_conf` 的 `UPDATE_OSD` `:117`）、`sub-blur`（`osd.c:68`）、`sub-gauss`（`options.c:316`，子选项块 `UPDATE_OSD` `:374`）。→ 报告者「改 `sub-font-size` / `sub-pos` 不丢事件」与源码一致。
- **根因链（0.42.0 行号）：** 选项变更回调同步执行（`command.c:8401-8419`）→ `sub_control(SD_CTRL_UPDATE_OPTS)`（`:8460`）→ `sd_ass.c:1101-1107`：`reset(sd)` + `assobjects_destroy` + `assobjects_init`（空 ASS 轨）→ `command.c:8461-8462` `sub_redecode_cached_packets` → `dec_sub.c:410-418` 从 `cached_pkt_pos`（`:413`）起重解码；更早的包已在 `update_pkt_cache` 释放（`:327`）。位图轨不受影响：`sd_lavc` 的 `control` 不处理 `SD_CTRL_UPDATE_OPTS`（`sd_lavc.c:747-779` 返回 `CONTROL_UNKNOWN`）→ 不重解码。
- **Dart 侧 API：** `Mpv.setProperty(String, Object?)`（`core/mpv.dart:707`）、`setPropertyString`（`:723`）、`setPropertyAsync`（`:804`）、`setOptionValue(MpvOption<T>, T)`（`:917`）；`MpvOptions.subAssOverride`（`generated/options.dart:4884`）、`subAssStyleOverrides`（`:4919`）、`subFontProvider`（`:5180`）、`subFontSize`（`:5189`）、`subPos`（`:5344`）、`subDelay`（`:5063`）、`keepOpenPause`（`:3156`）；读：`getProperty`（`:749`）、`tryGetProperty`（`:771`）、`getPropertyString`（`:787`）；`Player.seek(to, exact: true)`（`player.dart:893`）。

### Q5 探针 #16580 — VERIFIED（源码）
- **`sub-reload` 实现：** `cmd_track_reload`（`command.c:6825-6874`）：只重载 `t->is_external && t->external_filename` 的轨（`:6841`）；`mp_remove_track`（`:6854` → `loadfile.c:928-944`：先 `mp_deselect_track`，从数组移除，**不重编号**）；`mp_add_external_file`（`:6855`，新 tid = `find_new_tid` = 同类型现存最大 `user_tid` + 1，`loadfile.c:498-507`）；`mp_switch_track(mpctx, nt->type, nt, 0)`（`:6871`）→ `mp_switch_track_n(…, order = 0, …)`（`loadfile.c:897-901`）→ **新轨恒成为主轨**（order 0）。不带参数时 `id = -1`（`command.c:7821`）→ `mp_track_by_tid(…, -1)` = 当前主字幕轨（`loadfile.c:917-921`）。
- **对 `secondary-sid` 的影响（sweep 查询的源码答案）：** 被重载的轨若当前是次轨，`mp_deselect_track`（`loadfile.c:903-914`）对其所在 order 调 `mp_switch_track_n(…, NULL)` 并 `mark_track_selection(…, -1)`；随后 `:6871` 把新轨切到 order 0，原主轨在 `mp_switch_track_n` 里被取消选中（`loadfile.c:852-855` `current->selected = false`）。结果：`sid` = 新 tid，`secondary-sid` = no，原主轨落选——与 #16580 描述一致。被重载的是主轨时：`secondary-sid` 不变，`sid` = 新 tid。
- **属性读值：** `sid` / `secondary-sid` GET（`command.c:2053-2070`）= `current_track[order]->user_tid`，无则 `-2`（`OPT_TRACKCHOICE` 的 `no`，`options/m_option.h:706-707`）；Dart 侧 `_trackId` 把 bool `false` 映成 null（`player.dart:1967`），探针直接用 `getProperty('sid')` 看 int / false。
- **探针最小步骤与断言：**
  1. `open(wav, play:false)`；`sub-add X.ass select` → `sid == 1`；`sub-add Y.ass auto` → 轨 2 未选中；`setProperty('secondary-sid', 2)` → 读 `secondary-sid == 2`、`track-list` 两条 `selected` 皆 true、`main-selection` 0 / 1。
  2. `await commandAsync(['sub-reload', '1']).result`；等 `track-list` 出现 tid 3 → **命中判据**：`sid == 3`、`secondary-sid == 2`、tid 1 消失、tid 3 的 `external-filename` == X 的路径。
  3. `await commandAsync(['sub-reload', '2']).result`；等 tid 4 → **命中判据**：`sid == 4`、`secondary-sid == false`、tid 3 `selected == false`、tid 4 `external-filename` == Y。
  4. （可选）`commandAsync(['sub-reload'])` 无参 → 同步骤 2 行为。
- **预期新 tid 编号（源码推断，运行期由 P2 钉死）：** `ADVISORY-patch-ladder.md:196` 的 UNVERIFIED #14「sub-reload 后新 tid 的编号规律」在源码层面可以回答：**单调递增、不复用**（`find_new_tid` 取现存最大 + 1，`loadfile.c:498-507`）。

### Q6 探针 #18676 + SUBI-07 — VERIFIED（脚本实跑）+ 源码
- **脚本审查记录：** 来源 `C:/Users/REDACTED/AppData/Local/Temp/p38-upstream-20261228/issue-18676.json` 的 body 内 ```python 围栏块；围栏内 31 行（25 行非空；`REQUIREMENTS.md:188` 写「35 行」是编排者的计数，以围栏为准）。逐行通读：仅 `import struct`；唯一 I/O 是 `open("sub.sup", "wb")`（写当前目录）；无网络、无子进程、无 `exec` / `eval` / `__import__`、无环境变量读取；纯字节拼接。围栏块带 3 空格的 Markdown 缩进，去掉后与落盘脚本**字节一致**（node 比对）。
- **实跑：** 脚本目录 `C:\Users\REDACTED\AppData\Local\Temp\p38-sup-script-2tnq1n\make-sup.py`（1,301 B，仅此一文件，无 `__pycache__`）；输出目录 `C:\Users\REDACTED\AppData\Local\Temp\p38-sup-out-al8SsD\`（运行前为空）；`cd <输出目录> && timeout 60 python -I <脚本目录>/make-sup.py` → `exit=0`。产物 **`sub.sup` 1,683 字节，sha256 `f621317ad8c2eb1a1a9be243e987a64df83c46c93d83b0a06b57969b48b98832`**；输出目录运行后只有 `sub.sup`。
- **产物结构（自写 `python -I -c` 解析，按 `PG` + PTS + DTS + kind + size 逐段走通，消费字节数 = 文件大小）：** 24 段 = 6×PCS(0x16) + 6×WDS(0x17) + 3×PDS(0x14) + 3×对象数据(0x15) + 6×END(0x80)；PTS（ms）= {2000, 6000, 8000, 12000, 14000, 18000}；**DTS 全为 0**。字幕档期 2–6 s / 8–12 s / 14–18 s，各跟一个清除集。
- **位图字幕的观测点：** `sub-text` 对位图轨恒空（`input.rst:3348-3351`；`sd_lavc` 驱动表 `sd_lavc.c:784-792` 无 `get_text`，`dec_sub.c:453-454` 因而返回 NULL → `command.c:3521-3522` 置空串）。**用 `sub-start` / `sub-end`**：属性存在（`command.c:4848-4855`；手册 `input.rst:3375-3400`「If no current subtitle is present null is returned」）；实现 `get_times`（`sd_lavc.c:613-630`）用 `get_current(priv, pts)`（`:462-480`，取 `pts+1e-6` 落在 `[sub->pts, sub->endpts)` 的队列项）返回 `{start: current->pts, end: current->endpts}`；无则 `MP_NOPTS_VALUE` → 属性 UNAVAILABLE → `tryGetProperty` 得 null。`secondary-sid` / `sub-visibility` 与「是否在显示」无关。
- **`.sup` 的 demux 路径与「seek 到字幕中间不显示」：** 0.42.0 的 `format_hacks[]`（`demux_lavf.c:171-222`）**没有** `sup` 条目——既不 `fully_read`，也没有任何 seek 特判（PR #18911 新增 `{"sup", .sup_seek_preroll = true}` + `no_cache_seeking` + 回退一个索引项，方法层面理解）。seek 走通用 `demux_seek_lavf`（`:1915`）：非 `SEEK_FORWARD` 时 `AVSEEK_FLAG_BACKWARD`（`:1934`）→ `av_seek_frame`（`:1983`）。报告者日志显示外挂 `.sup` 的 seek 以 flags 0（无 BACKWARD）直达目标、落在 2.0 s 那个 display set 的末段之后，解码器拿不到完整的 PCS 开头 → 直到 6.0 s 的清除集才被再次喂数（CLAIMED，issue 正文）；PR #18911 的注释「The SUP index can point inside a display set. Start one entry earlier.」与之吻合（CLAIMED）。libavformat 对同一时间戳多个索引项取哪一个属 FFmpeg 内部细节，本研究**未读 FFmpeg 源码**（`[ASSUMED]`）。
- **样本 DTS = 0 的局限（记录在案）：** 真实蓝光 `.sup` 每个 PES 带非零 DTS；第三方质疑「Samples with zero DTS values are mangled」（`ADVISORY-patch-ladder.md:107`）。本样本足以复现 #18676 的结构（报告者即用它复现，CLAIMED），但**不能**用来验证 PR #18911 对真实 `.sup` 是否有效，也不能代表 MEM 阶段的内存画像。
- **处方：** 把本轮产物复制为 `packages/mpv_kit/test/fixtures/pgs/sub.sup`（README 记来源、sha256、大小、档期、DTS 局限、审查日期与审查人）；P3 用 `tryGetProperty('sub-start')` 作观测点；脚本本体留在系统临时目录（或 `.planning/tmp/p38/`，git 忽略），不入库。

### Q7 #19053（SUBI-03）— VERIFIED（源码 + CI 定义）；落点方案需用户裁定（U-A）
- **源码位置：** `sub_get_lines`（`dec_sub.c:622-637`）：`if (sub->sd->driver->get_lines) { res = …get_lines(sd); qsort(res->entries, res->num_entries, …)` —— 两次 `qsort` 在 `:628` 与 `:632`；`sd_ass.c:1031-1067` 的 `get_lines` 用 `talloc_zero(NULL, struct sub_lines)`（`:1035`），空轨时 `entries == NULL`、`num_entries == 0` → `qsort(NULL, 0, …)`。只有 `sd_ass` / `sd_sbr` 实现 `get_lines`，位图轨属性 UNAVAILABLE。
- **现有 sanitizers job 的边界：** `native-verify.yml:687-737` 只编译 ASan+UBSan libmpv 并 `meson test` `native/tests`；`native/tests/meson.build` 的 `test()` 列表（render_vk_smoke ×4、stream_bridge、video_renderer_golden_* ×4、sw_hold_front、swap、api、affinity、chain、fault、linux_chain、bind）**零字幕项**；`native/tests/` 属保护面；`MESON_ARGS` / sanitizers 的 meson 行都 `-Dtests=false`（:20、:718）→ 即便上游合并 #19054 自带的 `libmpv-test-sub-redecode` 也不会在本 CI 编译。
- **能否真的跑到 sanitizer 构建：** 能，但必须改 CI。推荐方案 A'（`tools/sub_lines_probe.c` + sanitizers job 加一步，见 U-A）；Dart-under-ASan（方案 A）因 U11 不作首选。全部方案的代价见 U-A。

### Q8 SUBI-04 的其余项
- **#15172（WebVTT 元数据 cue）：** issue 复现条件是 **MKV 内嵌** 的 YouTube VTT（yt-dlp `--embed-subs`）并在轨间切换；2025-12-05 评论称「外挂字幕不发生」（`--write-subs`），2026-05-26 维护者评论称「Though I can't reproduce it with vtt either. Maybe this is no longer a problem there too?」（均 CLAIMED，`issue-15172.json`）。**判别方法：** 外挂 `.vtt`（含 `NOTE` / `STYLE` 块与 cue id）在 1.0 s / 2.5 s 处 `sub-text` 应恰为 cue 文本——只能证明外挂路径干净；内嵌路径无样本（U-C）。bundle `-Dsubrandr=disabled`（`native/build/build.sh:110`），SRV3 不可用，只能 VTT。解码路径：MKV/WebVTT 文本轨不经 `sd_ass` 而经 `sd_lavc`（`webvtt` 解码器在 `avcodec-62.dll` 中，本轮字符串实测）→ `avcodec_decode_subtitle2`（`sd_lavc.c:395`）把 ASS rect 追加为事件。
- **#18286 HDR 叠加（只做默认 SDR 路径回归确认）：** 报告者 2026-08-03 自行撤回（「I just confirmed that what you said is correct; graphic effects and subtitles also require HDR mapping…」，`issue-18286.json`，CLAIMED）；维护者立场是 PGS/DVB 字幕本就按视频色彩空间制作。**做法：** P6 = 在真实 bundle 读 `target-colorspace-hint` 为 `auto`（mpv 0.42.0 默认值；2026-12-29 编排者勘误：原写 `no`，系误读，依据见上表 P6 行；且 `vo_gpu_next.c:1495-1501` 在 libmpv 下（`!p->libmpv`）从不应用该提示——「默认 SDR 路径不受影响」的结论因此多一条源码依据；可否决）+ 源码守卫「`packages/*/lib` 非生成代码零引用」（本轮 grep：仅 `generated/catalog.dart:4087-4097` 与 `generated/options.dart:5606-5624` 命中）。HDR 路径本身不探（需 HDR10+PGS 样本与 HDR 显示，裁定不做）。
- **libass 0.17.5「模糊临时内存」：** 量级公式 VERIFIED（本地副本 `.planning/tmp/v0111-pre/libass-0.17.5/src/libass-0.17.5/libass/ass_blur.c:173-238`，`ass.h:27` `LIBASS_VERSION 0x01705000`）：`ass_gaussian_blur` 每次调用 `tmp = ass_aligned_alloc(2 * stripe_width, 4 * size, false)`（`:192`，int16 → **8 × size 字节**，`size` = 模糊扩展后字形位图的 `end_w × end_h`，`:181-188`），调用结束 `ass_aligned_free(tmp)`（`:231`、`:238`），并可能 `ass_realloc_bitmap` 扩位图（`:230`）；唯一调用点 `ass_bitmap.c:76`（字形栅格化 → 结果进位图缓存）。**即：瞬态、按每个被模糊字形的渲染次数分配，不是每帧。** 具体数值未测（U9）。**旋钮：** **没有 `sub-ass-blur` 这个选项**（`options.c` / `osd.c` / `dec_sub.c` / `vo_gpu_next.c` 中 blur 相关只有 `sub-blur`、`sub-gauss`、`sub-ass-vsfilter-blur-compat`(REMOVED)、`background-blur-radius`）。`--sub-blur=<0..20.0>`「Gaussian blur factor applied to the sub font border. 0 means no blur applied (default)」（`options.rst:3105-3107`；`osd.c:68`；Dart `MpvOptions.subBlur` `options.dart:4996`）；`--sub-gauss=<0.0-3.0>`「Apply Gaussian blur to image subtitles (default 0)… Never applied to text subtitles」（`options.rst:3003-3010`；`options.c:316`；`subGauss` `:5220`）。脚本内 `\blur` / `\be` 的唯一开关是 `sub-ass-override=strip`（`options.c:390-396`）。**文档配方（裁定 ⑦）：** 保持 `sub-blur = 0`、`sub-gauss = 0`；特效字幕的 `\blur` 由脚本决定，无法单独关闭。
- **Windows DirectWrite 引用泄漏的测量：** 本 bundle 的 `libass-9.dll` 含 `directwrite (with GDI)` 字符串（Windows provider 已编入，VERIFIED）。**命令（CE-5）：** `Get-Process -Id <pid>` 取 `WorkingSet64` / `PrivateMemorySize64` / `Handles`（**本机实跑通过**：`WS_MiB=72.38 PB_MiB=60.68 Handles=650`）；`Get-Counter '\Process(<name>)\Private Bytes'` 在本机 zh-CN 系统接受英文名（实跑返回 `63.77 MiB`），但多实例时实例名含 `#N` 不可靠 → **按 PID 采样**。采样循环（测试用 `pid` 打印自身 PID，PowerShell 每 200 ms 取一次、N 次 create/dispose 为 X 轴、Private Bytes 为 Y 轴、看斜率）是**设计**，未运行。注意 `dart test` 的实际 VM 进程是 `dartvm.exe` 子进程（本机 tasklist 实测同时存在 `dart.exe` 与 `dartvm.exe`）。
- **#19009（只记录不处置）：** issue 标题「sub/sd_lavc: ignore the rendering PTS without a playback PTS」，内嵌 PGS + 反向 seek（`seek 55 absolute`）后到 pre-seek 位置前不显示；issue 自述「with --vo=null they all are [shown]」（`issue-19009.json`，CLAIMED）→ 本仓库探针（`vo=null`）结构上不覆盖；记录：症状、触发条件（内嵌位图轨 + 反向 seek + `--cache=yes`）、对本库的影响（有渲染后端时可能受影响）、处置 = 不处置。
- **#19050：** 随 P1-B / P1-S 记录，处置随 #19022 结论。

### Q9 SUBI-08 — VERIFIED（读脚本）
- **第 75 行原文：** `if ! diff -r --exclude=.git --exclude=.gitignore "$tmp/mpv" "$root/native/mpv"; then`。第 73-74 行注释：「Exclusions: .git (the clone's metadata) and .gitignore (vendored tree has its own upstream .gitignore state committed as part of vendoring).」；第 14-16 行：「Exclusions: only .git and .gitignore. Anything else that would need excluding must be added here with an explicit justification comment -- silent exclusions defeat the gate.」
- **确切改法：** 第 75 行改为 `if ! diff -r --exclude=.git --exclude=.gitignore --exclude=.mimosa "$tmp/mpv" "$root/native/mpv"; then`；第 73-74 行注释追加一句理由（例：`.mimosa is an untracked local hook-state directory generated by the host's Mimosa plugin (never tracked: git ls-files has no .mimosa entry), so excluding it cannot hide drift in any committed file; CI checkouts never contain it.`）；第 14 行同步为「Exclusions: .git, .gitignore and .mimosa (see the diff -r line)」。不改门禁语义：`--exclude=.mimosa` 只匹配名为 `.mimosa` 的文件 / 目录，而仓库零 `.mimosa` 跟踪文件（本轮 `git ls-files | grep -c -i '\.mimosa'` = 0）。
- **本地留证：** 脚本**自己 clone**（`tools/check_patches.sh:36-57`：`git -c core.autocrlf=false clone --quiet --filter=blob:none --no-checkout https://github.com/mpv-player/mpv.git "$tmp/mpv"`，再 fetch tag `v0.42.0` 并 checkout），用 GNU `patch -p1` 按 `native/patches/0*.patch` 名序应用（`:65-67`），`diff -r` 对比（`:75`），成功末行 `PATCH-DRIFT OK base=$(git … rev-parse HEAD) patches=${#patches[@]}`（`:81`）。前提 = 网络（github.com；经本地代理更稳，CE-6）+ GNU patch 2.7.6 / diff 3.12 / git 2.54（本机都有）；**不需要**预置纯净 v0.42.0。本研究未运行（CE-6 的结果 U13）。
- **改动范围与回滚：** 单文件、三处文本；`git revert` 即回滚。

### Q10 SUBI-06 回归守卫 — 处方
- **#18532 / #18856（FFmpeg 9 `libavformat/assdec.c` 零时长事件 → 首句丢失）：** 本 bundle FFmpeg `8.1.3`（`native/build/ffmpeg.sh:10`）；#18532 报告者实测 8.1.2 不复现、9.0.2 复现；#18856 在 FFmpeg master 复现且指出 `assdec.c` 在两版相同（CLAIMED）。**守卫形态 = P7：** 外挂 `.ass`（零时长 `Dialogue` 标记 + 两条定时行）+ WAV；暂停态精确 seek 到 1.0 s / 2.5 s 各读 `sub-text`；断言分别含 "First line" / "Second line"。落点 `sub_regression_guard_test.dart`。它守的是「FFmpeg 升级到 9 时首句丢失」——REL 若升级 FFmpeg，此测试变红。
- **#18286 默认 SDR 路径：** P6（Q8）。

### Q11 SUBI-05 阶梯落地方式 — 处方
- **每一级的留证物：**

| 阶梯级 | 留证物（放进 `.planning/phases/38-subi/38-CONCLUSIONS.md` 或 38-SUMMARY） | 本阶段候选 |
|---|---|---|
| ① Dart 规避 | 规避描述 + 支撑探针（改前命中 / 改后恢复）+ 副作用记录；落地任务归 Phase 39（#16580）或 Phase 40（#19022） | #19022 / #19050（diff 写入、HARD 先写、轻推）；#16580（重载后恢复两条选择）；#19053（不暴露 `sub-lines`） |
| ② 文档化已知限制 | 限制条目：症状、触发、观测值、上游链接、复查条件 | #18676（「拖动后 `sub-reload`」配方）；#15172（若只能记外挂）；#19009；libass 两项 |
| ③ 已合并提交 backport | `native/patches/0013-*.patch`（GNU patch、无 CRLF）+ `UPSTREAM.md`（来源提交、合并日期、本仓库探针命中证据）+ 六目标 CI + sanitizers 绿 | **本阶段无**（#18991 归 Phase 41，且只在 MEM 实测命中时） |
| ④ 未合并 PR → 停下呈报 | 停点呈报四段（问题 / 已核实事实 / 可选方案与后果 / 建议）+ 用户裁定原文 | 若 P1 / P3 命中且 Dart 规避不可行 |
| ⑤ libass 只调旋钮 + 文档 | 配方文档（旋钮名、默认值、副作用）+ 跟踪 0.17.6 | 模糊内存（`sub-blur` / `sub-gauss` = 0）、DirectWrite |
| 门禁 | `PATCH-DRIFT OK base=b0841e8… patches=7` 原始输出 | T2 |

- **结论表形态（放在 `38-SUMMARY.md` 的固定小节，Phase 39 / 40 直接引用）：** 每行 = `issue | 结论（命中 / 不复现 / 仅记录 / UNVERIFIED-因环境没跑）| 证据（探针文件 + 观测值 + 运行环境：本机 pin bundle / CI 腿名）| 问题方位（file:line）| 阶梯落点（①–⑤）| 后续阶段`。Phase 38 结束时 10 行：#19022、#19050、#16580、#18676、#19053、#15172、#18286、模糊内存、DirectWrite、#19009（#18532 / #18856 另列「守卫」两行）。
- **停点 (a) 呈报需预备的「已核实事实」：** 见 U-D 下方清单。

### Q12 路由行草案 — 见 `## 路由行草案`（T0–T12）

## Sources

### Primary（HIGH）
- vendored mpv 0.42.0（`D:/mpv_kit/native/mpv/`）：`sub/dec_sub.c`、`sub/sd_ass.c`、`sub/sd_lavc.c`、`sub/osd.c`、`player/command.c`、`player/loadfile.c`、`player/playloop.c`、`options/options.c`、`options/m_option.h`、`demux/demux_lavf.c`、`DOCS/man/input.rst`、`DOCS/man/options.rst`、`test/samples/*`、`native/tests/meson.build`
- libass 0.17.5 本地副本（`.planning/tmp/v0111-pre/libass-0.17.5/src/libass-0.17.5/libass/`：`ass_blur.c`、`ass_bitmap.c`、`ass_render.h`、`ass.h`）——来源为前一调研的 tarball 解压，非 `deps.sh` 缓存
- 仓库：`packages/mpv_kit/lib/src/{core/mpv.dart, player/player.dart, ffi/library.dart, generated/options.dart}`、`packages/mpv_kit/test/{player_test, thumbnail_test, mpv_test, playlist_test, api_surface_test, library_test}.dart`、`packages/mpv_kit/{pubspec.yaml, analysis_options.yaml, dart_test.yaml}`、`packages/mpv_kit_video/analysis_options.yaml`、`packages/mpv_kit_video/test/controller_channel_test.dart`、`packages/mpv_kit_libs/hook/build.dart`、`packages/mpv_kit_libs/lib/src/{bundle.dart, bundles.dart}`、`tools/check_patches.sh`、`tools/make_format_samples.sh`、`.github/workflows/{flutter-plugin, native-verify}.yml`、`build/phase24/goldens/{run_all.sh, build_all.bat}`、`.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`、`.planning/milestones/v0.1.10-phases/33-life-c-6-method-channel/33-01-SUMMARY.md`、`README.md`、`CLAUDE.md`、`.claude/CLAUDE.md`、`.claude/skills/mpv-kit-task-router/SKILL.md`
- 本轮命令输出：`dart --version` / `dart format --output=none|show` / `diff` / `cmp` / `sha256sum` / `git rev-parse` / `git log` / `python -I`（make-sup 与 DLL 字符串扫描）/ `dart test`（CE-3）/ `tasklist` / `powershell Get-Process|Get-Counter`

### Secondary（MEDIUM）
- 编排者 2026-12-28 上游取证（`C:/Users/REDACTED/AppData/Local/Temp/p38-upstream-20261228/`：README-evidence.md、issue-*.json、pr-*.diff）——状态表 VERIFIED（编排者），正文 CLAIMED
- ASan + dlopen 通用知识：[StackOverflow 77070717](https://stackoverflow.com/questions/77070717/)、[GCC bug 55354](https://gcc.gnu.org/bugzilla/show_bug.cgi?id=55354)（`[CITED]`，已存入 research-store，MEDIUM）
- `.planning/research/{ADVISORY-patch-ladder, SUMMARY, PITFALLS, FEATURES}.md`、`.planning/ROADMAP.md:819-852`、`.planning/REQUIREMENTS.md:153-189`

### Tertiary（LOW / CLAIMED）
- issue / PR 正文中的现象描述与复现步骤（#19022 的 `results.json`、#18676 的表格、#15172 的评论、#19009 的 `--vo=null` 陈述）

## Metadata

**Confidence breakdown：** Standard stack HIGH（全部本机实测版本）；Architecture HIGH（探针形态全部映射到仓库先例与源码行）；Pitfalls HIGH（10 条中 9 条本轮实测或逐行读到，Pitfall 10 为源码新发现）；运行期命中结论 LOW（零探针运行，全部 UNVERIFIED）。
**Research date：** 2026-12-28 **Valid until：** 源码行号随 `native/mpv` 不变长期有效；上游 PR 状态 7 天内需复核。

---

## 裁定更新与探针事实补录（2026-12-28，编排者追加；这一节不是调研者写的）

> 本节**追加在文末**，上文各行号不变。性质是「用户裁定记录 + 运行期预实测结果 + 基线重测记录」，供第 4 轮计划修订与执行期引用。实测都在本机 pin bundle（mpv v0.42.0 / FFmpeg 8.1.3 / Windows）上用**临时**探针脚本完成：脚本不入库，输出文件在 git-ignored 的 `.planning/tmp/p38/`（sha256 见 (B)）。这些是「预实测」，用来钉死前提、设计探针；**不替代** 38-02 / 38-03 计划里要入库的探针测试（入库测试才是 SUBI 的正式证据）。上文 UNVERIFIED 表的措辞保持调研当时的样子，现状以 (C) 为准。

### (A) 用户裁定（原话：「三个决定：U-A、U-B、U-C 这部分按照你推荐的来吧，要求更加简洁更加高效」「③ 上限门的选择 选择提供指导并重试（建议）」）

| 项 | 状态 | 内容 |
|---|---|---|
| Phase 37 UAT（9 项） | **已裁定：委托编排者自检** | 用户：「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」。Phase 37 已按代裁关闭（`f30f057` / `3d19ba9`）。**委托只针对 Phase 37**；Phase 38 收尾时要用眼睛看的验收项（真实窗口下的字幕特效还原、模糊观感）**没有**被委托，仍须用户亲自做。 |
| U-A | **已裁定：方案 A′** | 用户采纳推荐。`tools/sub_lines_probe.c` + sanitizers job 加一步；探针与被测库同为 instrumented、不依赖 Dart → U11（Dart 在 ASan 下运行）不再需要验证。接入点：38-04 任务 2。 |
| U-B | **仍未裁定** | 推荐是「不自行推送，推送做成显式检查点」。推送是对外且不可逆的动作，常设约束是「没有用户明确决定不推送」；而推荐的内容本身就是「等用户决定」，所以「按你推荐的来」**不构成推送授权**。现状：本地领先远端 32 个提交（2026-12-28 实测 `git rev-list --count origin/feat/mpv-master-upgrade..HEAD`），未推送。等用户一个字（推 / 不推）。 |
| U-C | **已裁定：方案 (4)**（上文 (1)–(3) 之外新增） | 实测结论与上文预期相反（见 (C) U3：**外挂不复现、内嵌命中**），所以内嵌变体必须测。做法：编排者把一份便携版 ffmpeg 放在**仓库之外**的隔离目录 `D:/mpv_kit-tools/ffmpeg-btbn/`（BtbN 构建，二进制内嵌版本串 `n8.1.4-49-gaa9f7a5289`，LGPL；zip 的 sha256 `eec1c2bc65c4f85934c548ec9c2fb8e6056d2d60e9c850b696a394484504d3a2` 与发布页 `checksums.sha256` 相符——这是对发布方清单的完整性核对，**不是签名验证**），只用来生成合成样本；三个约 100 KB 的内嵌字幕 MKV 由 38-01 任务 3 入库；内嵌变体在本机实测（探针键 `E-A` / `E-S`）。上文 (1) 的前提「外挂不复现」成立，但结论反转：(3)「内嵌路径永远 UNVERIFIED」作废。 |
| U-D | 已告知 | 无需裁定。 |
| 上限门 | **已裁定：提供指导并重试** | 第 4 轮 = 先按检查器指导意见 + 探针事实修订，再独立复审一次。 |

### (B) 证据文件（`.planning/tmp/p38/` 下；git-ignored，本机证据，不入库）

| 文件 | sha256 | 字节 | 内容 |
|---|---|---|---|
| `probe0/p0-v2.out` | `138ed0ad319414b285d7186564d969e1fb236ebb084fc6b78bc0e3105783bafc` | 2,530 | U1（keep-open 暂停）、U2（`vo=null` 下 `sub-text`） |
| `probe0/probe-all-20261228.out` | `27f5b04631745464a37281e20b9ebac5fb4d27a313c0c6754eb2c89f9e35fdfb` | 16,848 | U3 外挂 28 条、U6（#18676 全套）、`sub-reload` 前后位置 |
| `probe1/probe-mkv-20261228.out` | `4c74807bee3629a039c11b9fe098c5e4ec0eab356fd984848d8c9ea5ceea3838` | 50,975 | U3 内嵌（60 秒临时样本）、U8（#15172） |
| `fixtures/probe-small-20261228.out` | `068a67945273b0bd710a5f7723fc4ad6829a63e6ba8f5c0c82f0d5c3c018f326` | 40,053 | U3 内嵌（**入库的 10 秒样本**）、U8 |
| `probe1/probe-recipes-20261228.out` | `fda5503323f165bca0b997c2c17022cdd3b5a361e87f4f580a5a7ff2c105c532` | 1,515 | U4（#19022 内嵌的恢复配方；分组档期样本） |
| `probe0/u14-rerun-20261228.out` | `5fcc7db3c6cb2430fc5cf37cdd78ef7409c40d11cacac288d685d5c20e8775ea` | 5,759 | U14（PowerShell 选择性清理配方） |
| `probe0/u14-taskkill-20261228.out` | `077f5b65140448a4535c690870b9e833b4af4fcc289ec95b4390530badb499f6` | 3,551 | U14（Git Bash `taskkill //PID … //T //F`） |
| `probe0/check-patches.out` | `545c6858ba8da1da5ba5a67a93b0dd57e5dec297e3aa59bd1e4d93cf5863083e` | 327 | U13 改前的红（`CHECK-PATCHES FAIL`，只差 `.mimosa`） |
| `probe0/golden-build.txt` / `golden-run.txt` / `golden-freeze.txt` | `4c3c33ade37b4766fdf92457149dde58fce406d12bdfa23f524fff51d3a07f18` / `8ff1ee97779b704465d95ff83a489f72b65a7e9f1e7fa8e1241b43082f573217` / `c7e4e1149b6c3dc4ae25e7d5ac94b51a9ec557861738405dadedd1243bfc77a9` | 316 / 741 / 635 | 保护面 golden 重建：13 个 exe 全部 rc=0；15 个冻结文件全部 OK |
| `sub.sup` | `f621317ad8c2eb1a1a9be243e987a64df83c46c93d83b0a06b57969b48b98832` | 1,683 | PGS 样本（38-01 任务 3 入库为 `fixtures/pgs/sub.sup`） |
| `fixtures/embedded_ass.mkv` / `embedded_srt.mkv` / `embedded_vtt.mkv` | `cab38ae48c8a04b5b5f8430c42fd77f40635363330f5b7c8aec89452d9a44605` / `03104e92c1965b2b076718bf74e1ad9077b511a5e45e32070850cc57db6b7c12` / `350ca768b5f47f6788ef38385bec85f2a0528c4a92cef35cea2e385378de032a` | 102,783 / 102,154 / 102,278 | 三个内嵌字幕样本（38-01 任务 3 入库） |

### (C) UNVERIFIED 清单现状（逐条对应上文表格）

| # | 现状 | 实测值（本机 pin bundle；都是一次运行，未做重复性测试） |
|---|---|---|
| U1 | **已实测** | `keep-open-pause` 默认 `yes`。默认值下：到 EOF 时 `pause` **不是立刻**置位，388 ms 后才置位；EOF 暂停态下 seek 回退后 `pause` 仍是 yes，**不会自动续播**（`resumedAfterSeekBack: no`）。设成 `no`：4 秒内 `pause` 始终未置位；seek 回退后直接续播（`resumedAfterSeekBack: yes`）。→ 测试里「到 EOF 后读 `pause`」必须轮询，不能读一次；「seek 回退后是否还在播」取决于这个选项。 |
| U2 | **已实测有效** | `vo=null` + 暂停 + 精确 seek 后 `sub-text` 反映重建结果：3.0 s → 3 行，8.0 s → 0 行（空档），1.0 s → 3 行，再 3.0 s → 3 行。 |
| U3 | **外挂：不复现；内嵌：命中** | **外挂**（`overlap` / `stagger` 两份样本 × ASS / SRT × seek / play 两种到达方式）：12 条 `A+N`（HARD 改写 `sub-ass-override=force`，`sub-delay` 取 0 / 0.5 / −0.29）+ 8 条 `B` + 8 条 `C`，共 28 条全部 `hit:false`——改写前后都是 3 行。上文「外挂走同一条根因链、外挂为判据」的推断**不成立**，P1 的判据必须换成内嵌轨。**内嵌** MKV（ASS 与 SRT 各 4 种）：暂停态 seek 到 3.0 s 后做 HARD 改写 → **3 行变 1 行**（只剩最后一行 `C: charlie line`）；顺播到 3.1 s 暂停后改写 → 同样 1 行；60 秒样本上 seek 到 50.0 s / 59.2 s（靠近结尾）后改写 → **3 行变 0 行**（整条字幕消失）。改写后再 seek 30 s 仍是 1 行；seek 回 3.0 s 读回 3 行但**顺序变成 C / A / B**。**入库的 10 秒样本**：seek / play 两种 4 / 4 命中（3 → 1）；far / neareof 两种在 10 秒样本上落到片尾 9.9 s（该处本来就没字幕）→ 不适用，所以入库探针只测 seek / play。两点保留：(i) 对照项 `sub-font-size` 是在已经打坏之后量的，读数同样 1 行——**被污染**，不能说明字号单独会不会触发；(ii) 另一份分组档期样本上，顺播进入下一组档期后读回完整 3 行（12.767 s）——损伤会在顺播越过后续档期后自愈，机制未查。`sub-reload` 对内嵌轨**报错**（手册写明只对外挂有效，`DOCS/man/input.rst:749-753`）。 |
| U4 | **已实测** | #19022 内嵌（已打坏、只剩 1–2 行时）**能恢复** 3 行的配方：`nudge_3.01_then_3.0`、`seek_0_then_3`、`sid_no_then_1`、`seek_forward_4`、`seek_back_2.5`、`seek_back_2.99`（「同位置精确 seek 轻推」确实有效，但轻推前后要真有位移：先到 3.01 再回 3.0）；**不能恢复**（仍是 2 行）：`play_0.6s_then_pause`、`hard_toggle_again`、`sub_delay_0.001`、`sub_visibility_toggle`。#18676 外挂 PGS 的 6 种配方全部无效（见 U6）。 |
| U5 | **部分** | 两轨重载的新编号（tid 1 → 3、tid 2 → 4）仍只是源码推断（`find_new_tid`，`loadfile.c:498-507`），未测。附带实测：**单轨**重载后 tid 仍是 1（`sub-reload` 记录里轨号 1）。 |
| U6 | **已实测：命中；`sub-reload` 有效但 seek 后再坏** | 冷态暂停下 8 次精确 seek（3.0 / 9.0 / 15.0 / 5.0 / 1.0 / 12.0 / 17.0 / 9.0 s）→ `sub-start` / `sub-end` **全是 null**；按样本档期（2–6 / 8–12 / 14–18 s），其中只有 1.0 s 应为 null → 命中。对照（不 seek，顺播到目标点再暂停）：2.7 / 3.6 s → {2, 6}，6.5 s → null，8.6 s → {8, 12}，13.0 / 18.5 s → null，全部正确。6 种恢复配方（`start-at-9.0`、`same-position-exact-seek`、`nudge-8.99`、`nudge-9.01`、`keyframe-seek-9.0`、`play-0.4s-then-pause`）全部 null、无效。`sub-reload`：不报错，恢复 {8, 12}；**不挪位置**（重载前 / 重载后立刻 / 1 秒后 / 再 seek 9.0 s 都是 8.999875，`ao=null`；wasapi 下全是 9.000000）；轨号仍是 1；`track-list` 重载前后逐字段相同（PGS 轨 `image` 仍是 false）。**重载后再 seek**：3.0 s → null（应为 {2, 6}，又坏了）；15.0 s → null（应为 {14, 18}）；9.0 s（重载时所在的档期）→ {8, 12}。→ 配方「拖动后 `sub-reload`」成立；重载只救回当前所在的档期，再拖到别的档期还要再重载（seek 回重载时所在的档期则不用）。`make-sup.py` 产物被本 bundle 的 demuxer 正常接受（`hdmv_pgs_subtitle`）。附带发现：`ao=null` 下**播放过之后**再精确 seek，`time-pos` 比目标低 0.15–0.18 秒（9.0 → 8.818630 / 8.845189，3.0 → 2.845314），冷态 seek 准确（8.999875），原因未明；wasapi 下无此现象 → 命中判据不能依赖 `time-pos`。Dart 侧推论（源码读到、**未测**）：单轨重载后 `track-list` 内容相同，`MpvState._set`（`player.dart:23-47`）与 mpv 的属性观察都会去重 → `player.tracks` **不会发事件**；所以 38-03 任务 1 改成「订阅先行 `observeProperty('sub-start')`」（`core/mpv.dart:848-885`）等变化——这是编排者推导的事件驱动设计，执行期首测，测不通就停下报告。 |
| U7 | 仍未测 | 需要 CI sanitizers（U-A 已裁定 A′，待推送后派发）。 |
| U8 | **已实测：不复现** | 内嵌 VTT 的 MKV（两条轨，档期 0.5–59.5 s）：轨 1 ↔ 2 切换正确，seek 到 20 s 再切回轨 1、回到 3 s 都正确；`sub-reload` 报错。一份合成样本、一次运行。 |
| U9 / U10 | 仍未测 | P8 / P9 内存观察尚未运行（Phase 38 执行期）。 |
| U11 | **不再需要** | 方案 A′ 不在 ASan 下运行 Dart。 |
| U12 | 仍待用户决定 | 推送后才能跑 CI。 |
| U13 | **改前基线已实测** | `bash tools/check_patches.sh` 末两行：`CHECK-PATCHES FAIL: native/mpv differs from base(0.42.0) + patches` / `Only in native/mpv: .mimosa` → **只差 `.mimosa`**（base `b0841e8c…`，7 个补丁全部应用）。改后的绿待 38-01 任务 2 执行时测。 |
| U14 | **已实测** | 造 4 个假挂起进程（3 个名字匹配计划的选择规则 + 1 个不相关）+ 1 个无关睡眠进程：PowerShell 选择性清理配方杀掉 6 个（dart 进程 23 → 17，幸存者是 IDE / MCP 的 dart 进程和无关睡眠进程）；Git Bash 下 `taskkill //PID <pid> //T //F` 杀掉 dart.exe 启动器及其 dartvm.exe 子进程（19 → 17），旁观进程未受影响。披露：该证据文件里步骤 [4] 的一次行内清理失败，原因是**编排者自己的行内命令**在 ID 列表末尾多写了一个逗号（`Stop-Process` 拒绝），不是计划里的配方有问题；更正后收尾 15 个。 |
| U15 | 不变 | 永久局限（DTS 全 0）。 |

### (D) 基线重测记录（2026-12-28，HEAD `3d19ba9`）

- **做法**：把六份计划的每条 `<automated>` 命令去掉注解后**原样执行**，把退出码与注解里的 `HEAD=` 比对（命令的 git 比较基线仍是计划正文里的 `37d7f15`，没有改）。
- **结果**：97 条 `<automated>` 门，92 条带注解。88 条实测**全部一致**；另 4 条标注「仅 push 分支」的门单独带 `--push=1` 跑了一次（38-06 第 1 / 2 / 3 / 12 条，退出码都是 1，与注解一致）。5 条无注解门不参与比对：38-01 第 6 / 7 / 9 条是常绿的构建门（退出 0），38-01 第 12 条与 38-06 第 5 条是 `<MISSING>` 占位（退出 127）。
- **重测期间发现并改正的问题**（编排者直接改了计划，已向第 4 轮检查器披露）：
  1. **2 条注解口径写错**（38-01 第 13 条及对应验收行、38-04 第 5 条）：把 `grep -c` 的「计数」写进了 `HEAD=`，而其余门都按「退出码」记 → 改成 `HEAD=error:1 EXPECT==0`。
  2. **3 条门在「红」的状态下会写文件**：38-01 第 16 条在排除项没落地时留下一个空的 `patch-drift-green.txt`；38-05 第 4 / 5 条在 cell 文件不存在时写下 94 字节的「Could not find file」假证据 → 都加了 `|| exit 1` 前置判断（第 16 条另加 `mkdir -p`），红的时候直接退出、不落文件。
  3. **38-05 第 6 条**：文件不存在时实际退出 2（`test: : integer expected`），注解写的是 1。早先一次重测「对得上」只是因为上一条留下的假文件还在——等于拿脏数据核对。命令改成先判 `-s`，现在文件缺失稳定退出 1。
  4. **148 处注解里的提交号**从 `37d7f15` / `0b52e76` 刷新为 `3d19ba9`（注解的含义是「在哪个提交上量的」）。
  5. 重测留下的垃圾（`.planning/phases/38-subi/evidence/` 下三个文件）已删除，目录已确认不存在。
- **校验器**：`verify plan-structure` × 6、`frontmatter validate --schema plan` × 6（`valid=true`）、`verify key-links` × 6、`check verify-failure-directions 38`（96 条 ok + 2 条 sentinel）全部退出 0。**`check verify-command-paths 38` 退出 0，但 97 条全是 `not_applicable`**：这个检查器只认两种命令形状（以 `cd <目录> &&` 开头，或 `flutter test <路径>` 这类前缀；见 `C:/Users/REDACTED/.zcode/gsd-core/bin/lib/verify-command-grounding.cjs:545-566`），本阶段的测试命令都包在 `out="$(… && cd packages/mpv_kit && …)"` 里，对不上任何一种 → **等于没检查**。「命令能按写的样子跑起来」的真正证据是上面这次逐条重测。

### (E) 独立检查第 4 轮与套用记录（2026-12-28，编排者追加）

- **第 4 轮独立检查**（`gsd-plan-checker`；提示词里披露了「编排者在第 3 轮之后直接改过计划」。结果原文 `.planning/tmp/p38/checker-result-4.md`，回执在 `.planning/phases/38-subi/.gsd-returns/`）：**0 阻断 / 4 警告 / 9 提示**。检查员的建议是「四条都是小改，可由编排者直接套用后再进入执行」。
- **4 条警告与处置**（编排者套用，全部落进计划）：
  1. **38-04 的 C 探针可能空转**（最要紧的一条）：选项里没有 `keep-open`，2 秒载波在 `ao-null-untimed=yes` 下毫秒级就播完（`native/mpv/audio/out/ao_null.c:63-70` 的 `drain()` 直接清空缓冲），文件播完进 idle 走 `native/mpv/player/loadfile.c:192-235` 的 `uninit_demuxer()` 把全部轨道拆掉，此后读 `sub-lines` 只得到「属性不可用」（`native/mpv/player/command.c:3566-3574`）——探针却照样返回 0，被记成「无 sanitizer 报告」。→ 加 `keep-open=yes`（verify 第 3 条加锚点门）；`sid` 读不到、或 `sub-lines` 读取返回负值 = 没到达空轨读路径 → 打印 `count=-1 … rc=<负值>` 并返回 **77**；结论表与归档的读法写进 38-04 / 38-05 / 38-06（77 = 未覆盖，不得写成「无 sanitizer 报告」）。`keep-open=yes` 下 EOF 之后字幕轨是否仍在、客户端读到的是不是空轨——**没人测过**，77 姿态就是这条时序的保险。
  2. **38-02 把 P2 说成「已预实测」**：实际只测过两件事（单条外挂轨 `sub-reload` 成功且 tid 不变；内嵌轨 `sub-reload` 报错）。两轨重载后的 `sid` / `secondary-sid` / 新 tid 是源码推断（U5、Q5）→ 计划改为：P2 步骤 2–4 = 第一份运行期证据，只记录；「一致 / 不一致 → 停下」的判定只适用于 P1 与 P2 步骤 5。
  3. **38-02 的 B 标题写「播放中」，判据却按暂停态**：→ 改为「B（#19050，暂停态、同一位置的交替写入）」，写明播放中变体未探（UNVERIFIED）；上文探针总表 P1-B 行同步标注，38-05 结论表的 `#19050` 行照此写。
  4. **38-04 任务 1 的门缺 `[VALIDATED: bash -n exit 0]` 记录行** → 实跑 `bash -n`（退出 0）后补上。
- **9 条提示**：INFO 2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 已套用——「Dart 文件里提到 `sub-lines` 不加引号」的提醒补进 38-02 / 38-03 / 38-05，38-04 任务 2 第 10 条（内容门）的 `native/tests` 段加 `.claude` 排除；38-05 / 38-06 对 VALIDATION 的行号引用改为小节名（该文件在阶段内还会追加，行号会漂）；VALIDATION 里 38-05 任务 3 的门数更正为 11、38-06 的构成更正为「5 条仅 push + 1 条 MISSING + 6 条常设守护」；truth 5 收窄到门实际核对的范围，evidence 门扩到仓库根 `evidence/`；38-06 `<output>` 写明 no-push 的预期；38-03 的 `demux_lavc.c` → `demux_lavf.c:807-811`、`reload-again` 加 `startBefore`、订阅后初始值 `expect` 为 null；估算刷新（38-01 62k → 84k、38-02 56k → 68k、38-03 38k → 49k、38-04 20k → 22k，都在 100k 预算内）；38-04 任务 2 第 4 条由裸 `grep -c` 改成 `test "$(…)" = 1`（原来只能发现「计数为 0」，发现不了重复添加）；38-04 `<done>` 去掉 A′ 下不会发生的分支描述。INFO 1（同波次耦合已声明）不需改。
- **顺手改正（检查员没提）**：38-03 的顺播对照在 frontmatter truth 与探针总表 P3 行里仍是旧写法「从 1.5 s 播到 3.0 s」，正文早已更正为「不 seek、从头播进 3 秒后暂停」→ 两处改成一致。
- **套用后的复验（编排者自测）**：97 条门逐条原样重跑，退出码与注解**全部一致**（含这次改过命令的 3 条：38-04 任务 2 第 4 / 10 条、38-06 任务 2 第 10 条；4 条「仅 push 分支」单独跑）；95 条可运行命令 `bash -n` 全部退出 0 且都有记录行；`verify plan-structure` × 6、`frontmatter validate --schema plan` × 6、`verify key-links` × 6 全部退出 0；`check verify-failure-directions 38` = 96 ok + 2 sentinel、0 阻断 / 0 警告；`check verify-command-paths 38` 仍全部 `not_applicable`（没有覆盖）；`estimate-check` 六份都在预算内。
- **如实披露**：套用修改之后**没有再做第 5 轮独立检查**（用户要求「更加简洁更加高效」，检查员也建议直接套用后进入执行）——改后状态只有编排者自己的复验。执行授权前要不要补一轮独立检查，由用户决定。
- **U-B 仍无裁定**：38-06 任务 1 是 `blocking-human` 检查点，执行到那里会停下等用户回答 `no-push` / `push`。
