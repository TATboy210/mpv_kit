---
phase: 38-subi
reviewed: 2026-12-31T07:57:02Z
depth: standard
files_reviewed: 9
files_reviewed_list:
  - tools/sub_lines_probe.c
  - .github/workflows/native-verify.yml
  - tools/check_patches.sh
  - packages/mpv_kit/test/fixtures/subtitle_probe.dart
  - packages/mpv_kit/test/fixtures/mem_probe_cell.dart
  - packages/mpv_kit/test/sub_reload_probe_test.dart
  - packages/mpv_kit/test/pgs_seek_probe_test.dart
  - packages/mpv_kit/test/sub_webvtt_probe_test.dart
  - packages/mpv_kit/test/sub_regression_guard_test.dart
findings:
  critical: 0
  warning: 1
  info: 5
  total: 6
  necessity: 0
status: issues_found
---

# Phase 38-subi: 代码审查报告（第二轮 / 复审）

**Reviewed:** 2026-12-31T07:57:02Z
**Depth:** standard
**Files Reviewed:** 9
**Status:** issues_found

## Summary

本轮是 `38-subi` 的**第二次**审查：复审第一轮（提交 `52968c8`，0 Critical / 4 Warning / 9 Info）之后的九个修复提交
（`a74f693` / `a3c4ee3` / `aeaad10` / `0448291` / `5b347c3` / `612a4c3` / `b8467b7` / `96a4fac` / `d15e6d3`）。
送审清单是编排者给的 9 个源文件（`d15e6d3` 之后只多了台账提交 `c0e67ab`，这 9 个文件相对 `d15e6d3` 零改动），深度 `standard`：
每个文件全文读取，并按语言做跨文件核对。

**总体判断**：第一轮 13 条里 **12 条 fixed、1 条（IN-04）按裁定仍 open**，没有一条 regressed。
本轮新发现 **0 Critical / 1 Warning / 5 Info**；唯一值得在合并前处理的是 P7 守卫的 FFmpeg ≥ 9 分支——
它在版本分流之后只剩一个**否定**断言，字幕「根本没读到」时同样会绿。其余五条是契约文字 / 边界形状的收尾。

**审查方式（只读）**：不运行 `gh` / ffmpeg / ffprobe / 任何第三方脚本，不修改任何实现文件；所有结论靠读源码 +
下述几项只读的本机核对。为了证伪或证实候选发现，额外读了（只读、不在送审清单内）：
`native/mpv/misc/node.c`、`native/mpv/player/command.c`（`mp_property_sub_lines` / `mp_property_ffmpeg` /
`track-list` 事件映射）、`native/mpv/player/loadfile.c`、`packages/mpv_kit/lib/src/player/models.dart`、
`packages/mpv_kit/lib/src/core/mpv.dart`、`packages/mpv_kit/lib/src/player/player.dart`、
`.github/workflows/flutter-plugin.yml`（被注释引用的先例）。

**本机实际跑过的核对（可复现）**：

- 38-04 门 3 的 MSVC 语法门（本机 `cl` 存在，但 shell 没有 vcvars/`INCLUDE`，所以把两个 include 目录显式补上，
  标志位与文件头第 59 行完全一致，`/Zs` 不产出目标文件）：
  `cl -nologo -std:c11 -W4 -WX -Zs -I"D:\vs community\VC\Tools\MSVC\14.44.35207\include" -I"C:\Program Files (x86)\Windows Kits\10\Include\10.0.26100.0\ucrt" -Inative/mpv/include tools/sub_lines_probe.c`
  输出 `sub_lines_probe.c`，退出码 `0` → **WR-01 的选项表 + 循环在 MSVC `/W4 /WX` 下干净**。
- `dart format --output=none --set-exit-if-changed`（六个改动过的 Dart 文件，只读）：
  `Formatted 6 files (0 changed) in 0.04 seconds.`
- `tools/check_patches.sh` 新增的 `.mimosa` 门是否空转：`git ls-files -- native/mpv` 共 **905** 行，其中含 `mimosa` 的 **0** 行；
  按脚本第 81-85 行的 `case` 逐行模拟，门不触发 → **门不是空转**（`native/mpv` 不是 submodule，目录下没有嵌套 `.git`）。
- `-Wcomment` 风险面：按字节判定 `tools/sub_lines_probe.c` **没有任何一行以反斜杠结尾**（第 57 行的编译命令以
  `-o sub_lines_probe` 结尾），`b4ce5c2` 修掉的 GCC `-Werror=comment` 隐患没有回潮。
- 代码注释里的两处源码依据复核成立：`misc/node.c` 对 `MPV_FORMAT_NODE_MAP` / `MPV_FORMAT_NODE_ARRAY`
  恒 `talloc_zero` 出非空 `u.list`；`command.c:3583-3597` 的 `mp_property_sub_lines` 无条件
  `node_init(node, MPV_FORMAT_NODE_ARRAY, NULL)`（IN-01 的「防御性」注释属实）。
- WR-04 的取舍依据复核成立：`loadfile.c` 在加轨 / 删轨处 `mp_notify(mpctx, MP_EVENT_TRACKS_CHANGED, NULL)`、
  在切轨处 `mp_notify(mpctx, MP_EVENT_TRACK_SWITCHED, NULL)`，`command.c:4933-4934` 把这两个事件映射到 `track-list`
  → `sub-reload` 的卸载 / 重加 / 切换**各自**都会推一次 `track-list`，中间态与基线不同，反向谓词确实会提前命中。
- `probeRow` 的 17 个调用点（`sub_probe_precondition_test.dart` 4、`pgs_seek_probe_test.dart` 6、
  `sub_regression_guard_test.dart` 4、`sub_reload_probe_test.dart` 1、`sub_webvtt_probe_test.dart` 1、
  `sub_redecode_probe_test.dart` 1）**没有任何一行自带 `os` 或 `schema`** → IN-09 的条件分支今天不改变任何输出。
- `Mpv.create` 默认 `initialize: true`（`mpv.dart:46`、`:103`），所以 P7 在 `Player(options: _plain)` 之后立刻读
  `ffmpeg-version` 是合法的；`ffmpeg-version` = `mp_property_ffmpeg` → `av_version_info()`（`command.c:4035`、
  `:4890`），版本解析的对象没有认错。

**已读 necessity 判据**：`$HOME/.zcode/gsd-core/references/necessity-review.md` 可读，已按它分类。
本轮 **`necessity: 0`**：唯一候选（`probeRow` 的 `if (!row.containsKey('os'))`）被防的状态既不被类型也不被部署拓扑排除，
且它正是第一轮 IN-09 要求的改法，按判据的 `Unproven lapse` 不成立（详见「被证伪的候选发现」）。

### 第一轮 13 条的逐条裁定

| 第一轮编号 | 结论 | 依据（本轮核对到的位置） |
|---|---|---|
| WR-01 五个选项写入的返回值被丢弃 | **fixed** | `tools/sub_lines_probe.c:189-200`：表 + 循环，逐个 `mpv_set_option_string` 失败即 `FAIL("%s: %s", …)`；`sub-files`（:204-206）保持原样；本机 MSVC `/W4 /WX /Zs` 退出码 0 |
| WR-02 record-only 步骤没有墙钟上界 | **fixed**（残留见 IN-11） | `.github/workflows/native-verify.yml:738`（`timeout-minutes: 15`）+ `:751`（`timeout 120 …`）；`set +e`（:750）/ `rc=$?`（:752）/ `set -e`（:753）/ `echo "SUBLINES-PROBE exit=$rc"`（:754）四个锚点未动；编译仍在 `set +e` 之前（:746），失败仍让步骤失败 |
| WR-03 `open` / `seek` 抛错时遗留 `restarted` 未来 | **fixed** | `packages/mpv_kit/test/fixtures/subtitle_probe.dart:154`、`:170`；`packages/mpv_kit/test/sub_reload_probe_test.dart:163`、`:220`；四处 `.ignore()` 之后 `await` 仍照常抛 |
| WR-04 步骤 4 谓词与自述相反、超时不可区分 | **fixed**（取舍成立） | `sub_reload_probe_test.dart:158-198`（`windowTimedOut` :195 / `finalSameAsBefore` :196）与 `:217-244`（:241 / :242）；`_changeWindow` 文档（:33-39）已与代码一致；不反转谓词的理由在 vendored 源码里成立（见上） |
| IN-01 `MPV_FORMAT_NODE_MAP` / `count=-1` 死分支 | **fixed**（按建议只补注释） | `tools/sub_lines_probe.c:242-251`：注释写明 MAP 臂与 NULL 回退是防御性的、当前树只有 ARRAY 臂可达；依据经复核成立 |
| IN-02 文件头 keep-open 段落与退出码表矛盾 | **fixed** | `tools/sub_lines_probe.c:42-50` 现为「…the probe would measure nothing and return 77 (not covered)」 |
| IN-03 SHUTDOWN 与超时都报 "timeout" | **fixed** | `tools/sub_lines_probe.c:168-169`（SHUTDOWN 返回 `-2`）、`:216-220`（`-2` 与 `< 0` 分开 `FAIL`）；`wait_playback_restart` 的文档注释（:155-157）同步 |
| IN-04 `SUBLINES-PROBE exit=` 与 `count=` 共用前缀 | **still open（按裁定不改）** | `native-verify.yml:754` 仍是 `SUBLINES-PROBE exit=$rc`，探针数据行仍在 `tools/sub_lines_probe.c:227` / `:238` / `:252`；消费端按 `exit=` 与 `count=` 区分——本轮复核该字符串未被改动，符合台账 |
| IN-05 `mem_probe_cell` 非 Windows 宿主崩在 `_sample` | **fixed** | `packages/mpv_kit/test/fixtures/mem_probe_cell.dart:401-411`：参数校验之后 `if (!Platform.isWindows) { … exit(77); }`，与用法错误同一退出码约定 |
| IN-06 `_SubStartWatch.errors` 只收不看 | **fixed（部分路径仍无行，见 IN-13）** | `packages/mpv_kit/test/pgs_seek_probe_test.dart:223`（`reload`）、`:259`（`reload-again`）两行都带 `observeErrors` |
| IN-07 内嵌样本的泄漏标记是泛化猜测 | **fixed** | `packages/mpv_kit/test/sub_webvtt_probe_test.dart:193-197`：标记集随行一起记录（`leakMarkers`），否定强度可判读 |
| IN-08 `--exclude=.mimosa` 的「未跟踪」前提没有被强制 | **fixed**（残留见 IN-12） | `tools/check_patches.sh:78-90`：`diff`（:91）之前把前提变成门禁；本机复核门非空转（905 行跟踪文件、0 行含 mimosa、模拟不触发） |
| IN-09 `probeRow` 无条件追加 `os` 会覆盖调用方 | **fixed** | `packages/mpv_kit/test/fixtures/subtitle_probe.dart:213-227`：`if (!row.containsKey('os'))` + 文档写明行内不得自带 `schema`；17 个调用点无一自带 `os` / `schema` |

**没有 regressed 的条目**：九个修复提交没有把任何一条已修好的行为改回，也没有任何一处修复破坏了另一条修复的前提。

## Narrative Findings (AI reviewer)

## Warnings

### WR-05: P7 守卫的 FFmpeg ≥ 9 分支只剩一个否定断言，「字幕根本没读到」也会绿

**File:** `packages/mpv_kit/test/sub_regression_guard_test.dart:128-147`（配合 `:110`、`:118`）
**Issue:** 版本分流之后，`< 9` 分支仍是正向断言（`:131` `expect(first, contains(_firstLine))`），
而 `≥ 9` 分支只剩**一个否定断言**（`:129` `expect(first, isNot(contains(_firstLine)))`），
末句在 `≥ 9` 上被 `if (!dropsFirstLine)`（`:145-147`）整段跳过、只记录（`:141-143` 的 `asserted: false`）。
`first` 来自 `getPropertyString('sub-text') ?? ''`（`:118`），所以在 `≥ 9` 腿上，下面三种**语义完全不同**的状态在断言上完全同形、
一律通过：

1. 首句被 assdec 丢掉（这正是要钉住的已知上游行为）；
2. 这条外挂 ASS 轨在 t=1.0 根本没产出任何文本（`sub-text` 恒 `''`）；
3. 末句也被一起丢掉（末句在 `≥ 9` 无断言）。

`until(p.tracks, …)`（`:113-116`）只保证「存在被选中的 sub 轨」，不保证 ASS 事件真的被解出来；
`seekAndWaitRestart`（`:117`）只保证 playback-restart，不保证 subtitle 已上屏。
第二轮 CI 的旁证（同一轮里 P0 在这些腿上 `sub-text` 读到 3 行）住在**另一个测试文件**里，
P0 绿并不覆盖 P7 自己的样本（零时长标记 ASS）与自己的采样位置——一旦 P7 自身的前提坏掉，这个守卫没有任何正向信号能发现。

**为什么这重要**：这个文件开宗明义是「an mpv or FFmpeg upgrade that … must turn this file red here」（`:1-9`）。
用户裁定的「两个方向都仍是断言、不是跳过」在形式上成立，但 `≥ 9` 方向的断言强度是「读到的字符串里没有 `First line`」——
它对「读到空串」与「读不到」不做区分，这正是本轮要防的假通过；FFmpeg 9 的两条腿（macOS / Windows）现在只守住了
「首句被丢」这一个方向的一半（末句完全无守）。

**Fix:** 在 `≥ 9` 分支补一个**与 assdec 丢句行为无关**的正向对照（最小改法二选一）：

```dart
// (a) 立即可用：同一 ASS 去掉零时长标记的那一行，作为「这条腿读得到字幕」的对照
final control = writeTextFile(tmp, 'control.ass', _zeroMarkerAss.replaceFirst(
  'Dialogue: 0,0:00:00.00,0:00:00.00,Default,,0,0,0,,\n', ''));
// 新开一个 Player 打开 control.ass -> seek 1.0 s -> expect(sub-text, contains(_firstLine))
// 对照读不出首句 = 这条腿根本读不到字幕，守卫必须红，且 reason 要写明是「读不到」而不是「被丢」
```

或 (b) 等第三轮 CI 把 `p7-final` 在 FFmpeg 9 两条腿上的读数归档之后，去掉 `:145-147` 的 `if (!dropsFirstLine)`、
在两个分支都断言末句（并把 `:143` 的 `asserted` 恒置 true）。在 (b) 落地之前，
把 `:129` 从 `isNot(contains(_firstLine))` 收紧成 `isEmpty` **不能**替代正向对照——整轨读不到时同样读出空串。

## Info

### IN-10: 探针文件头的退出码表没有跟上 WR-01 / IN-03 新增的两条 exit 1 路径

**File:** `tools/sub_lines_probe.c:39-40`
**Issue:** 表里 exit 1 只写了「mpv_create, mpv_initialize or loadfile failed, or MPV_EVENT_PLAYBACK_RESTART did not arrive within 10 s」。
修复之后另有两条路径也返回 1：五个选项写入任一被拒（`:196-200`，WR-01 新增的 `FAIL`）与 core 先 shutdown
（`:217-218`，IN-03 新增的 `FAIL("mpv shut down before MPV_EVENT_PLAYBACK_RESTART")`）；
`sub-files` 被拒（`:204-206`）本来也不在表里。这份文件头是读者判读 CI `SUBLINES-PROBE exit=` 的解释契约，
IN-02 修的正是同一类「文件头自述与代码不符」。
**Fix:** 只改文字（不动代码）：把第 39-40 行改成「the probe itself could not run: mpv_create, an option write
(`vo` / `ao` / `ao-null-untimed` / `idle` / `keep-open` / `sub-files`), mpv_initialize or loadfile failed, or
MPV_EVENT_PLAYBACK_RESTART did not arrive within 10 s (timeout or core shutdown)」。

### IN-11: 探针步骤的 `timeout 120` 没有 `-k`，注释也只覆盖 0 / 77 / 1 / 124

**File:** `.github/workflows/native-verify.yml:747-754`
**Issue:** WR-02 的两道上界都加上了（`:738` 步骤级 `timeout-minutes: 15`、`:751` `timeout 120 …`），
`set +e` → `rc=$?` → `set -e` → `echo` 的形状未变，所以「探针挂死 → 记录行一定出现」在通常情况下成立。残留两点：

1. coreutils 的 `timeout` 不带 `-k/--kill-after` 时，超时后只发 SIGTERM 并**继续等子进程退出**；
   探针若处在屏蔽 / 忽略 SIGTERM 的挂死状态，`timeout` 无法把它变成 124，记录行仍然不会出现，
   此时唯一兜底是步骤级 15 分钟——而步骤级超时会把一个 **record-only** 步骤变成红 job（把「无数据」变成门禁）。
2. 注释（`:747-749`）只解释了 0 / 77 / 1 / 124；`timeout` 自身找不到命令（127）、被 OOM killer 杀掉（137）等
   都会落到「其他」，读者需要知道那同样归「未覆盖」。

本机没有 Linux 宿主，GNU `timeout` 的 `-k` 语义我**无法实测**，只能按 coreutils 文档判读。
**Fix:** 两处都在本步骤内，不动工作流的其他内容：
`timeout -k 10 120 "$PWD/sub_lines_probe" "$RUNNER_TEMP/subi"`；注释补一行「其他退出码（如 127 / 137）同样按未覆盖处理」。

### IN-12: `check_patches.sh` 的 `.mimosa` 门只匹配「`.mimosa` 目录下的路径」

**File:** `tools/check_patches.sh:81-85`（对照 `:91` 的 `diff -r --exclude=.mimosa`）
**Issue:** `case` 的两个模式都要求 `.mimosa` 后面还有 `/`（`native/mpv/.mimosa/*`、`*/.mimosa/*`），
因此一个**被跟踪的普通文件** `native/mpv/.mimosa`（或 `native/mpv/<sub>/.mimosa`）不会让门变红；
而 `diff --exclude=.mimosa` 是按 basename 在每一层匹配，**会**把这样的文件静默排除。
门的目的是「把排除所依赖的未跟踪前提变成门禁」，这一种形状漏了。目录形状（今天宿主插件真实产生的那种）已覆盖；
本机复核门非空转（905 行跟踪文件、0 行含 mimosa）。
**Fix:** 模式补一个无尾 `/` 的分支：

```bash
    native/mpv/.mimosa|native/mpv/.mimosa/*|*/.mimosa|*/.mimosa/*) printf '%s\n' "$f" ;;
```

### IN-13: `observeErrors` 只在成功路径进证据行（IN-06 的残留）

**File:** `packages/mpv_kit/test/pgs_seek_probe_test.dart:191-224`（同样形状 `:237-260`）
**Issue:** IN-06 描述的症状是「观察流上的错误从证据里消失，可见症状只剩 `initial` 抛出的裸 `TimeoutException`」。
修复把 `observeErrors` 写进了 `reload`（`:223`）与 `reload-again`（`:259`）两行，但这两行都在
`try { … } finally { await w1.cancel(); }` **之后**（`:209-224`）：`await w1.initial`（`:194`）超时
或 `expect(initial, isNull)`（`:196-202`）失败时，异常穿过 `finally` 直接结束用例，`probeRow` 根本不会执行——
也就是「观察没建立起来」这条最需要 `errors` 的路径上，证据里仍然只有一条裸 TimeoutException。
**Fix:** 把 `initial` 的等待包进 `catch`，无论如何先出一行再判定（保持「只记录、不判定」）：

```dart
      Object? initial;
      String? watchError;
      try {
        initial = await w1.initial;
      } on TimeoutException {
        watchError = 'sub-start observer never pushed (errors: ${w1.errors})';
      }
      // 先 probeRow({… 'initial': initial, 'observeErrors': [for (final e in w1.errors) e.toString()]})
      expect(watchError, isNull, reason: watchError ?? '');
      expect(initial, isNull, reason: '…');
```

### IN-14: `_p7Reason` 的指示在 FFmpeg 9 升级路径上已经不可达

**File:** `packages/mpv_kit/test/sub_regression_guard_test.dart:30-33`（配合 `:110`、`:128-132`）
**Issue:** `_p7Reason` 写「if this goes red during a REL FFmpeg upgrade the guard did its job — check the FFmpeg version first」。
版本分流之后，升级到 FFmpeg 9 会让 `dropsFirstLine`（`:110`）变真、走到 `:129` 的另一个断言，
**这条 reason 永远不会在 FFmpeg 9 升级时变红**；它现在只在「版本 < 9（或读不出版本）却丢了首句」时出现。
文件头（`:8-12`）已改成与代码一致，但这条 reason 文本没跟上——与 IN-02 同一类「自述与代码不符」。
**Fix:** 把这句话限定到它还成立的场合：「…if this goes red on FFmpeg < 9 (or an unreadable version) something other than
the known FFmpeg 9 behaviour changed; check the FFmpeg version first, then this library」。

## 被证伪的候选发现（不写进 findings，理由留档）

1. *「`probeRow` 的 `if (!row.containsKey('os'))` 是无实例化的防御（necessity）」* —— **证伪**。被防的状态（未来调用方自带 `os`）
   既不被类型系统也不被部署拓扑排除；按判据的 `Unproven lapse` 只到 Info，且这正是第一轮 IN-09 要求的改法。
2. *「`timeout 120` 会把 sanitizer 的真实结果截断成 124」* —— **证伪**。探针自身有界（`wait_playback_restart(mpv, 10.0)`），
   120 s 对 ASan + UBSan debug 构建的 `mpv_initialize` + loadfile 有 10 倍余量；被截断只可能是真挂死，那本来就该记 124。
3. *「Windows 步骤换成 `shell: bash` 会让 `dart` 解析到别的 SDK / `cygpath` 不存在」* —— **就本机能验证的部分证伪**。
   Git Bash 提供 `cygpath`（本机 `cygpath -u 'D:\a\mpv_kit\mpv_kit'` → `/d/a/mpv_kit/mpv_kit`）；
   被引用的先例 `.github/workflows/flutter-plugin.yml:109-117` 确实存在，并写明 GitHub 用
   `bash --noprofile --norc -eo pipefail`，所以 `-e` 生效、每条命令都是门禁——正是要修的「只有最后一条命令的退出码算数」。
   步骤内每条命令都能在 Git Bash 里跑（`cygpath` / `sed -i.bak` / `rm -rf` / `dart`），`export PATH` 仍然是**前插** `stage`，
   与 pwsh 版 `$env:PATH = "…\stage;$env:PATH"` 语义一致。**未验证的部分**见下。
4. *「`windowTimedOut` + `finalSameAsBefore` 仍不能区分中间态」* —— **证伪**。四个组合可区分：
   (false, true) = 窗口内出现过与基线相同的事件且最终相同；(true, true) = 窗口内没有与基线相同的事件且最终相同；
   (true, false) = 最终已变；(false, false) = 曾与基线相同但最终不同；并且行内 `trackIds` / `trackIdsBefore` 可复核。
5. *「`_ffmpegMajor` 会把版本号认错」* —— **证伪**（就 `av_version_info()` 的两种形状而言）。
   `RegExp(r'(\d+)\.\d+')` 对 `8.1.3` 取 8、对 `n8.1.3` 同样取 8；`command.c:4035` 确认该属性就是 `av_version_info()`。
   残留的形状（`N-…-g…` 这类没有小数点的快照版本串）解析为 `null`，按代码注释（`:108-110`）留在严格一侧——
   这意味着「FFmpeg ≥ 9 的快照构建」会走 `< 9` 断言而变红；行内已经带 `ffmpeg` / `ffmpegMajor`，读者能自己判读，
   故不单列发现。

## 未审查 / 审查不到的部分（如实列出）

- **GCC `-Wall -Wextra -Werror -fsanitize=address,undefined` 编译**（本机无 gcc / clang）：只做了静态核对
  （无行尾反斜杠、无未使用变量、`opts[]` 为常量初始化、失败路径仍只经 `FAIL` 宏 `return`）。这一项只能由 CI 验。
- **`dart analyze --fatal-infos`**：`packages/mpv_kit/.dart_tool/package_config.json` 不存在，跑它需要 `dart pub get`
  （会改动工作树 / 联网），边界禁止；只跑了只读的 `dart format --output=none --set-exit-if-changed`。
- **任何运行期行为**：没有跑 Dart 测试 / cell / 探针 / ffmpeg / ffprobe，也没有运行 `gh`。
  第三轮 CI（run 52925929781 / 52925934458，head `c0e67ab`）的结果我看不到——
  **P7 的 FFmpeg ≥ 9 分支在 macOS / Windows 腿上的实际读数、以及 `p7-final` 在那两条腿上的值，只能由它验**。
  阶段归档的 CI 结论行里只记录了第一轮 run `52370763709`，没有第二轮 / 第三轮的 run 号，
  所以代码注释里引用的 run `52920857502` 读数（`sub_regression_guard_test.dart:34-40`）在本仓库内无法独立复核。
- **windows 腿上 `shell: bash` 的实际解析**（Git Bash 还是 `msys2/setup-msys2` 装的 `bash`）、`dart` 是否解析到 setup-dart 的 SDK、
  以及 `stage/` 里的 msys2 DLL 与 Git Bash `/usr/bin` 的先后——只能在 CI 上验。
- **GNU `timeout` 的 `-k` 语义**：本机无 Linux 宿主，无法实测（IN-11 按 coreutils 文档判读）。
- **范围外观察（不作为发现、不计入计数）**：`.planning/phases/38-subi/38-CONCLUSIONS.md:29-30` 仍写「升级 FFmpeg 时在此变红」，
  而 `d15e6d3` 之后 FFmpeg ≥ 9 的升级不再让守卫变红（它会切到另一个断言）。`.planning/` 属规划产物、不在送审清单内，
  我没有改它。
- 两份保护面 Dart 文件（`mpv.dart` / `video_controller.dart`）是用户授权的纯格式化，不在范围内，未读、未提任何改动。
- 本阶段的补丁阶梯是严格的：未建议 backport 未合并的上游 PR，未建议新建 `native/patches/*`；
  内存旋钮 / 探针 / cell 的「只记录、不判定」姿态未提阈值。

---

_Reviewed: 2026-12-31T07:57:02Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
