---
phase: 38-subi
reviewed: 2026-12-31T07:27:04Z
depth: standard
files_reviewed: 11
files_reviewed_list:
  - .github/workflows/native-verify.yml
  - tools/check_patches.sh
  - tools/sub_lines_probe.c
  - packages/mpv_kit/test/fixtures/subtitle_probe.dart
  - packages/mpv_kit/test/fixtures/mem_probe_cell.dart
  - packages/mpv_kit/test/sub_probe_precondition_test.dart
  - packages/mpv_kit/test/sub_redecode_probe_test.dart
  - packages/mpv_kit/test/sub_reload_probe_test.dart
  - packages/mpv_kit/test/pgs_seek_probe_test.dart
  - packages/mpv_kit/test/sub_webvtt_probe_test.dart
  - packages/mpv_kit/test/sub_regression_guard_test.dart
findings:
  critical: 0
  warning: 4
  info: 9
  total: 13
  necessity: 0
status: issues_found
---

# Phase 38: Code Review Report

**Reviewed:** 2026-12-31T07:27:04Z
**Depth:** standard
**Files Reviewed:** 11
**Status:** issues_found

## Summary

审查范围是编排者给的显式 11 文件清单（Tier 1 `--files`），深度 `standard`：每个文件全文读取，并按语言做跨文件核对。

**审查方式（只读）**：不运行 `gh` / ffmpeg / ffprobe / 任何第三方脚本，不修改任何实现文件；所有结论都靠读源码证明。为了证伪或证实候选发现，额外读了（只读、不在送审清单内）：

- `packages/mpv_kit/lib/src/core/mpv.dart`、`core/node.dart`、`ffi/library.dart`、`player/player.dart`、`player/models.dart`
- `native/mpv/player/client.c`、`player/command.c`、`options/m_option.c`、`options/m_option.h`、`options/m_property.c`、`misc/node.c`、`options/options.c`
- `pubspec.yaml`（`sdk: ^3.10.0`）、`pubspec.lock`（`test: 1.32.0`）、pub cache 里的 `test_core-0.6.20/lib/src/runner/engine.dart`
- `tools/check_patches.sh` 的工作树事实（`native/mpv/.mimosa` 存在、`git ls-files native/mpv/.mimosa` 为 0 行）

**已读 necessity 判据**：`$HOME/.zcode/gsd-core/references/necessity-review.md` 可读，已按它分类。结论是本次**没有 necessity 发现**（`necessity: 0`）——唯一候选（`sub_lines_probe.c:230-232` 的 `MPV_FORMAT_NODE_MAP` / `count=-1` 分支）按判据「Unreachable code is category 3 (Code Quality, dead code). Necessity is code that runs, but defends against nothing」归入 Info（死分支），不计入 `necessity:`。

**总体判断**：11 个文件里没有 Critical。探针 / cell / 守卫的「只记录、不判定」姿态是一致的，`expect` 只钉前提不钉结论这条纪律在 7 个 Dart 文件里都守住了；等待全部是事件驱动 + 有界，没有固定时长 `Future.delayed` / `sleep`；PowerShell 命令串只插值整数 PID（`script.replaceFirst('__PID__', '$pid')` 的替换值是 `dart:io` 的 `int pid`，且 `String.replaceFirst` 不解释替换串里的 `$`），没有引入测试框架依赖、没有新 pub 依赖、没有 `// ignore:`。

**被证伪的候选发现（不写进 findings，理由留档）**：

1. *「`sid` 在无字幕轨时返回 `-2` 且 `rc == 0`，所以 `sub_lines_probe.c:210-215` 的 `rc < 0` 分支永不触发、`sid=-2` 违反输出契约」* —— **证伪**。`native/mpv/player/command.c:2053` 的 `mp_property_switch_track` 对 `M_PROPERTY_GET_NODE` 落到 `mp_property_generic_option`（`command.c:434`，只处理 `GET_TYPE`/`GET`/`SET`，其余返回 `M_PROPERTY_NOT_IMPLEMENTED`）；`m_property.c` 的 `M_PROPERTY_GET_NODE` 回退到 `GET` + `m_option_get_node`；`sid` 是 `OPT_TRACKCHOICE` = `OPT_CHOICE(field, {"no", -2}, {"auto", -1})`（`m_option.h:706-708`），`choice_get`（`m_option.c`）对 `no` 产出 `MPV_FORMAT_FLAG`，对 `auto` 产出 `MPV_FORMAT_STRING`；`client.c:1009` 的 `conv_node_to_format` 只做 INT64↔DOUBLE，于是 `MPV_FORMAT_INT64` 请求得到负状态。**文件头「reading sid returned a negative status」是正确的**，不改。
2. *「`sub-lines` 在空轨上可能返回 `node.u.list == NULL`，`count` 会变成 `-1`」* —— **证伪**。`command.c` 的 `mp_property_sub_lines` 走 `node_init(node, MPV_FORMAT_NODE_ARRAY, NULL)`，`misc/node.c:19-30` 对 ARRAY/MAP 恒 `talloc_zero` 出 `u.list`，空轨读出 `count=0` 正确。
3. *「`sub-files` 的路径表分隔符会把 Windows 盘符 `C:` 切开」* —— **证伪**。`m_option.c:47-51`：`HAVE_DOS_PATHS` 下 `OPTION_PATH_SEPARATOR` 是 `;`，`OPT_PATHLIST` 用它（`m_option.h:678-680`）。
4. *「`MpvState.stream` 不重放当前值，`until()` 有竞态窗口」* —— **证伪**。`player.dart:33-34` 确实不重放，但 `until()` 的 `ok(state.value)` 与 `state.stream.firstWhere(ok)` 在同一个同步表达式里求值（`firstWhere` 同步 `listen`），中间没有 `await`，Dart 单线程下不可能漏事件。
5. *「`setUpAll` / `tearDownAll` 在整组 `skip:` 时不跑，`late Directory tmp` 会 LateInitializationError」* —— **证伪**。`test_core-0.6.20/lib/src/runner/engine.dart:345-352`：只有**本组** `group.metadata.skip` 为真才跳过本组的 `setUpAll`；6 个测试文件的 `setUpAll` / `tearDownAll` 注册在**根组**（无 skip），根组照跑。
6. *「`setUp` 抛错时 `tearDown(() => player.dispose())` 会以 LateInitializationError 掩盖真实错误」* —— **证伪**。package:test 会把 setUp 与 tearDown 的错误都收进同一个 `LiveTest`，原错误仍被打印。
7. *「`_writeAndRead` 的『写是同步的』注释不成立」* —— **证伪**。`client.c` 的 `mpv_set_property` 走 `run_locked(ctx, setproperty_fn, &req)`，同步。
8. *「`--exclude=.mimosa` 是死代码 / 会掩盖已提交的 PATCH-DRIFT」* —— **证伪**（见 IN-08 的正面结论）：`native/mpv/.mimosa` 在工作树里真实存在且 `git ls-files native/mpv/.mimosa` 为 0 行，本地跑 `check_patches.sh` 没有这条排除就会红。

**未审查 / 审查不到的部分（如实列出）**：

- `packages/mpv_kit/lib/src/core/mpv.dart`、`packages/mpv_kit_video/lib/src/video_controller.dart`：编排者裁定的用户授权纯 `dart format`，本阶段保护面，不提任何改动。`git diff --stat` 显示 `mpv.dart` 13 行、`video_controller.dart` 6 行，与 38-01 的 PROOF-A/B 一致；我没有做语义复核（不在范围内）。
- `packages/mpv_kit/test/fixtures/pgs/sub.sup`、`test/fixtures/subtitles/embedded_{ass,srt,vtt}.mkv` 及两份 README：二进制样本 + 说明，编排者排除。样本的字节数 / 结构由 `pgs_seek_probe_test.dart:59-120` 与 `subtitle_probe.dart:113-135` 在运行期自检，我没有独立重算 sha256。
- `native/`、`native/patches/`、`packages/*/lib` 其余部分相对 `757a679` 零改动（`git diff --stat` 确认）。
- 我**没有编译** `tools/sub_lines_probe.c`（本机无 gcc / clang，MSVC 语法门是 38-04 的门 3；CI run 52920857502 已证明 `-Wall -Wextra -Werror` 下编译干净），也**没有运行**任何 Dart 测试或 cell（只读审查 + 边界禁止跑第三方脚本）。因此所有「运行期会怎样」的判断都来自源码推导，不是实测。
- `.planning/tmp/p38/review-38-input.md` 里的两条已知缺陷（`-Wcomment` 反斜杠注释、`sub-file` CLI 别名）已确认在最终态修好：`sub_lines_probe.c:54-57` 的编译命令是单行且注释明确写了「One line on purpose」，`git grep -n -E '//.*[/]$' -- tools/sub_lines_probe.c` 语义上零命中（第 57 行以 `-o sub_lines_probe` 结尾），`sub_lines_probe.c:189-192` 用的是运行时名 `sub-files`。

## Narrative Findings (AI reviewer)

### Critical Issues

无。

## Warnings

### WR-01: `tools/sub_lines_probe.c` 丢弃了文件头自称「required」的 `keep-open=yes` 等五个选项写入的返回值

**File:** `tools/sub_lines_probe.c:184-188`（对照 192-194 的已检查写法、42-50 的文件头）
**Issue:** 第 184-188 行连续五次 `mpv_set_option_string`（`vo` / `ao` / `ao-null-untimed` / `idle` / `keep-open`）的返回值全部丢弃，而第 192 行的 `sub-files` 却检查了。文件头第 42-50 行把 `keep-open=yes` 写成硬前提（`keep-open=yes is required.`），理由是「without keep-open the file finishes within milliseconds; mpv goes idle and uninit_demuxer() tears every track down」——但代码里没有任何一行验证这个前提真的生效。

为什么这重要：这是**只记录、不判定**的仪器，它唯一的一行输出会被 SUMMARY 逐字引用。选项写入失败在日志里**完全不可见**（没有 `SUBLINES-STEP` 行、没有 `FAIL:` 行），于是「按文件头描述的配置测到了空轨读路径」与「配置根本没生效」在证据里长得一模一样。我顺着源码追过失败方向：缺 `keep-open` 时 EOF 后 `playback_initialized` 转假、`mp_property_switch_track` 的 GET 返回选项值 `-1`（auto）→ `choice_get` 产出 `MPV_FORMAT_STRING` → `conv_node_to_format(INT64, STRING)` 失败 → 负状态 → 落到 77（not covered），**不会**伪造 `count=0` / exit 0；缺 `ao-null-untimed` 则 PLAYBACK_RESTART 更早到达、读到的仍是空轨，`count=0` 不变。所以最坏后果是「静默降级为 not covered / 或在未验证配置下记录」，不是假阳性——但对一份证据链来说，「前提未验证」本身就是要修的缺口。

**Fix:** 与 192-194 行同构地检查每一个：

```c
    const struct { const char *name, *value; } opts[] = {
        { "vo", "null" }, { "ao", "null" }, { "ao-null-untimed", "yes" },
        { "idle", "yes" }, { "keep-open", "yes" },
    };
    for (size_t i = 0; i < sizeof opts / sizeof opts[0]; i++) {
        int err = mpv_set_option_string(mpv, opts[i].name, opts[i].value);
        if (err < 0)
            FAIL("%s: %s", opts[i].name, mpv_error_string(err));
    }
```

（最小改法也可以是逐行 `if (mpv_set_option_string(mpv, "keep-open", "yes") < 0) FAIL(...)`；关键是至少把文件头声明为 required 的那一条变成可观察的失败。）

### WR-02: 新加的 record-only 步骤没有任何墙钟上界，探针挂死时 `SUBLINES-PROBE exit=$rc` 永远不会被记录

**File:** `.github/workflows/native-verify.yml:737-750`
**Issue:** 步骤的判定语义本身是对的：编译在 `set +e` **之前**，所以编译失败必然让步骤失败；`set +e` 只包住探针调用（746-749），`rc=$?` 与 `echo "SUBLINES-PROBE exit=$rc"`（750）一定执行，探针的非零退出**不会**变成门禁——「数据不被当门禁、失败不被当数据」都成立。位置也对（`Native tests under sanitizers` 之后、`macos:` job 之前），env 与相邻步骤四条完全一致（`PKG_CONFIG_PATH` / `LD_LIBRARY_PATH` / `ASAN_OPTIONS: detect_leaks=0:halt_on_error=1` / `UBSAN_OPTIONS: print_stacktrace=1:halt_on_error=1`）。

缺的是上界。探针内部的等待确实有界（`sub_lines_probe.c:159-176` 的 deadline 循环 + `mpv_wait_event(mpv, 0.25)`），但 `mpv_initialize`（195）、`mpv_command`（201）、`mpv_get_property`（210 / 221）、`mpv_terminate_destroy`（259）都是**无界阻塞调用**，跑在 ASan+UBSan 的 debug libmpv 上。步骤自身没有 `timeout-minutes`，探针调用也没有 `timeout` 包裹，job 也没有 `timeout-minutes`（job 级不在本步骤范围内，不提）。一旦 core 卡死，GitHub 的默认 job 上界（6 小时）会把 runner 一直占住，而**第 750 行的记录行永远不会出现**——这正好违反本步骤自己的契约「`SUBLINES-PROBE exit=$rc` 一定被记录」。

**Fix:** 给步骤加一个上界（不动步骤以外任何东西）：

```yaml
      - name: Record sub-lines probe under sanitizers (record-only)
        timeout-minutes: 15
```

或者把上界放在调用处，让超时成为一个可记录的「无数据」码：

```bash
          set +e
          timeout 120 "$PWD/sub_lines_probe" "$RUNNER_TEMP/subi"
          rc=$?
          set -e
          echo "SUBLINES-PROBE exit=$rc"   # 124 = 探针被 timeout 杀死 = 无数据
```

### WR-03: `openAndWaitRestart` / `seekAndWaitRestart` 在 `open` / `seek` 抛错时把 `restarted` 未来丢在一边，30 秒后变成未处理的异步错误

**File:** `packages/mpv_kit/test/fixtures/subtitle_probe.dart:148-152`、`:163-167`（同样形状：`packages/mpv_kit/test/sub_reload_probe_test.dart:155-157`、`:203-205`）
**Issue:** 两个助手都是「先订阅、再发命令、最后 await」：

```dart
  final restarted = player.mpv.events
      .firstWhere((e) => e is PlaybackRestartEvent)
      .timeout(probeTimeout);
  await player.open(path, play: play);   // 这里抛错时，restarted 再也没人 await
  await restarted;
```

订阅先行的顺序是对的（`Mpv.events` 是 `StreamController.broadcast(sync: true)`，`mpv.dart:155`，不重放）。问题在失败路径：`player.open` 抛错（`loadfile` 被拒、样本路径失效等）时 `restarted` 被**遗弃**；`Future.timeout` 不会取消底层的 `firstWhere` 订阅，30 秒（`probeTimeout`，`subtitle_probe.dart:16`）后它以 `TimeoutException` 完成，而没有任何监听者 → 变成未处理的异步错误。package:test 会把它记为「测试结束后抛出的未捕获错误」，于是**一次探针失败会额外产出一条 30 秒后到达、与失败原因无关的套件级错误**，真实原因被噪声盖住。`sub_reload_probe_test.dart` 的 `settled`（155-157）与 `changed`（203-205）同理：`commandAsync` 只捕 `MpvException`，任何别的异常（比如 dispose 竞态下的 `StateError`）都会把 5 秒窗口的 future 丢在一边。

顺带核实过一处**不成立**的担心：`Future.timeout` 内部对源 future 注册了 `onError`（且用 `timer.isActive` 守卫），所以「窗口超时后底层 `firstWhere` 在 player dispose 时以 `StateError: No element` 完成」这条路径**不会**产生未处理错误——只有「future 从未被 await」这一条会。`pgs_seek_probe_test.dart:191-211` / `:233-247` 的 `w1` / `w2` 因为有 `finally { await w1.cancel(); }` 且 `initial` / `restored` 是惰性 getter，不受影响。

**Fix:** 一行，把遗弃的等待标成已处理（之后 `await restarted` 仍然照常抛）：

```dart
  final restarted = player.mpv.events
      .firstWhere((e) => e is PlaybackRestartEvent)
      .timeout(probeTimeout);
  restarted.ignore(); // open/seek 抛错时不得在 30 s 后变成未处理异步错误
  await player.open(path, play: play);
  await restarted;
```

`sub_reload_probe_test.dart` 的 `settled` / `changed` 同样各加一行 `.ignore()`。

### WR-04: `sub_reload_probe_test.dart` 步骤 4 的观察窗口谓词与它自己声称的含义相反，超时无法区分「未变」与「已变」

**File:** `packages/mpv_kit/test/sub_reload_probe_test.dart:154-168`（对照 33-36 的 `_changeWindow` 文档与 167 的行内注释）
**Issue:** 步骤 4 等的是「与基线**相同**」的 track-list：

```dart
        final settled = p.tracks.stream
            .firstWhere((l) => _sameAs(l, before4))
            .timeout(_changeWindow);
```

而 `_changeWindow`（33-36）写的是「Running out of it is a recorded observation ("unchanged"), never a failure」，第 167 行行内注释写的是「Unchanged within the window; recorded below as such」。这两个说法与代码不符：

- 列表**未变且 mpv 推了事件** → `_sameAs` 成立 → 立即 resolve（正确）；
- 列表**未变且 mpv 没推事件** → 5 秒超时（这才是注释说的「unchanged」）；
- 列表**变了** → 事件内容与基线不同 → `_sameAs` 恒假 → **同样 5 秒超时**。

也就是说超时这个可观察结果同时覆盖「未变」和「已变」两种相反事实，而注释只承认前者。更要紧的是：**证据行里没有任何字段记录窗口是否跑完**——`_row16580` 的 `extra` 只有 `trackIdsBefore` 与 `reloadError`（183），`hit` 由 `s4` / `before4` 的快照算出（174-184）。所以「unchanged」这句判断在数据里**不可核对**，只能靠读者自己去比 `trackIds` 与 `trackIdsBefore`；而且在「已变」这一支，探针白等 5 秒。

**Fix:** 把谓词反过来，让超时只表示「未变」，并把窗口结果写进证据行：

```dart
        final changed = p.tracks.stream
            .firstWhere((l) => !_sameAs(l, before4))
            .timeout(_changeWindow);
        // ...
        var timedOut4 = false;
        try {
          await changed;
        } on TimeoutException {
          timedOut4 = true; // 窗口内没有任何 track-list 变化 = "unchanged"
        }
        // ...
          extra: {'trackIdsBefore': before4.trackIds, 'reloadError': error4,
                  'unchangedInWindow': timedOut4},
```

（步骤 5 的 `changed` 谓词已经是 `!_sameAs`，只需同样补一个 `unchangedInWindow` 字段即可。）

## Info

### IN-01: `sub-lines` 的 `MPV_FORMAT_NODE_MAP` 分支与 `count = -1` 回退在当前 vendored mpv 上不可达（死分支）

**File:** `tools/sub_lines_probe.c:230-232`
**Issue:** 代码按 client.h 契约只对 list 格式读 union 成员，这是对的；但 `sub-lines` 的实现（`native/mpv/player/command.c` 的 `mp_property_sub_lines`，`M_PROPERTY_GET` 分支）无条件 `node_init(node, MPV_FORMAT_NODE_ARRAY, NULL)`，而 `misc/node.c:19-30` 对 ARRAY/MAP 恒 `talloc_zero` 出非空 `u.list`。所以 `node.format == MPV_FORMAT_NODE_MAP` 与 `node.u.list == NULL` 两条在当前树上都不可能发生，`count = -1` 也永远不会和 `EXIT_OK` 一起出现（文件头第 22-23 行把 `-1` 定义为「the empty-track read path was not reached」，与 exit 0 组合会自相矛盾——只是它出不来）。按 necessity 判据，这属于「Unreachable code = category 3（dead code）」，不是 necessity 发现，故不计入 `necessity:`。

**Fix:** 可以只留 ARRAY 判断并把注释改成「`sub-lines` 恒为 NODE_ARRAY（command.c `mp_property_sub_lines`）」；若要保留对将来 mpv 改类型的防御，那就在注释里写明它是防御性的、不是当前树上的可达分支。

### IN-02: 文件头 keep-open 段落说「会在仍然 exit 0 的情况下什么都没测到」，与代码和自己的退出码表矛盾

**File:** `tools/sub_lines_probe.c:42-50`（对照 34-38 的退出码表、221-226 的 `EXIT_SKIP` 分支）
**Issue:** 第 44-48 行写：「without keep-open the file finishes within milliseconds; mpv goes idle and uninit_demuxer() tears every track down, after which sub-lines is merely "unavailable" and the probe would have measured nothing **while still exiting 0**」。但代码里 `sub-lines` 不可用（负状态）走的是 `return EXIT_SKIP`（222-226），文件头自己的表也写「77 NOT covered — … or sub-lines is unavailable (negative status)」。文件头是这份仪器输出的解释契约，读者会拿它判读 CI 的 `exit=`。

**Fix:** 把「while still exiting 0」改成与代码一致的说法，例如「and the probe would return 77 (not covered) instead of a measurement」。

### IN-03: `wait_playback_restart` 把 SHUTDOWN 与超时都报成 "timeout"

**File:** `tools/sub_lines_probe.c:204-205`（对照 157-177）
**Issue:** `wait_playback_restart` 在 `MPV_EVENT_SHUTDOWN`（167-168）与 deadline 到期（176）两种情况都返回 `-1`，调用方只有一句 `FAIL("timeout waiting for MPV_EVENT_PLAYBACK_RESTART")`。core 主动 shutdown（不是超时）时，日志会把原因写成 timeout，读者会去查一个不存在的超时。

**Fix:** 让 SHUTDOWN 返回 `-2` 并分开报：`if (wait_playback_restart(mpv, 10.0) == -2) FAIL("mpv shut down before MPV_EVENT_PLAYBACK_RESTART");`（或把两行合成 `FAIL("no MPV_EVENT_PLAYBACK_RESTART (timeout or shutdown)")`）。

### IN-04: CI 追加的 `SUBLINES-PROBE exit=$rc` 与探针自己的 `SUBLINES-PROBE count=…` 共用同一前缀

**File:** `.github/workflows/native-verify.yml:750`（探针侧：`tools/sub_lines_probe.c:212`、`:223`、`:233`）
**Issue:** 探针的数据行是 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>`，CI 追加的是 `SUBLINES-PROBE exit=<rc>`——两条不同 schema 的行共用 `SUBLINES-PROBE` 前缀。按 `SUBLINES-PROBE` 计数或取「第一行」的消费者会把 CI 标记当成探针数据（或漏掉数据行）。**本阶段的门禁要求这条 `SUBLINES-PROBE exit=$rc` 必须被记录，所以不改这个字符串**。

**Fix:** 修在消费端：解析时按 `count=`（探针数据）与 `exit=`（CI 标记）区分，不要按前缀计数。若要在日志里自解释，可在步骤里 `set -x` 之前加一行注释说明两种行形状。

### IN-05: `mem_probe_cell.dart` 的 PowerShell 采样没有平台守卫，非 Windows 宿主会以 `ProcessException` 崩在 `_sample` / `_processName` 里

**File:** `packages/mpv_kit/test/fixtures/mem_probe_cell.dart:84-105`、`:110-124`（入口 `:387-400`）
**Issue:** `_sample` / `_processName` 直接 `Process.runSync('powershell.exe', [...])`。cell 按设计是 Windows-only（DirectWrite + PowerShell，证据行里 `"os":"windows"`），但 `main` 只校验 mode / n，不校验平台；在 Linux / macOS 宿主上会以 `ProcessException` 走 `mem-cell <mode> failed: ...` + `exit(1)`，而退出码 1 在本 cell 的约定里意味着「测量失败」，不是「此宿主不适用」。命令串本身是安全的（只插值整数 PID，`Process.runSync` 直接 exec 不经 shell，无注入面）。

**Fix:** 在 `main` 的参数校验之后加一行：

```dart
  if (!Platform.isWindows) {
    stderr.writeln('mem-cell is Windows-only (PowerShell Get-Process sampling)');
    await stderr.flush();
    exit(77);
  }
```

### IN-06: `_SubStartWatch.errors` 只收不看，观察流上的错误不会进证据行

**File:** `packages/mpv_kit/test/pgs_seek_probe_test.dart:304-328`（`errors` 字段 312、`onError: errors.add` 306）
**Issue:** `_sub = _changes.listen(_onValue, onError: errors.add)` 把观察流上的错误收进 `errors`，但 `errors` 之后没有任何一行读它（`_row` 里没有、`expect` 的 reason 里也没有）。`mpv_observe_property` 失败（`mpv.dart:875-878` 会 `controller.addError` 并 close）或解码失败的事件（`mpv.dart:1116-1122` 会 `observer.addError`）因此从证据里消失，可见症状只剩 `initial` 抛出的裸 `TimeoutException`。对一份 record-only 的探针，静默丢错等于把「观察没建立起来」和「属性一直不可用」混为一谈。

**Fix:** 把 `errors` 写进该轮的行里（`pgs_seek_probe_test.dart:213-220` / `:249-255` 的 `probeRow` 调用的 `extra` 或直接加一个键），例如 `'observeErrors': errors.map((e) => e.toString()).toList()`；至少把它塞进 `expect(initial, isNull, reason: ...)` 的 reason。

### IN-07: 内嵌样本的泄漏标记是泛化猜测，`metadataLeaked: false` 的否定强度被高估

**File:** `packages/mpv_kit/test/sub_webvtt_probe_test.dart:71-73`（用于 `:115-148` 的三行）
**Issue:** 外挂样本的标记是精确的（`_noteLine` 原文、`::cue`、`color: yellow`），但内嵌样本的 `_embeddedLeakMarkers = ['::cue', 'color:', 'NOTE', 'STYLE']` 是在「内嵌 STYLE 块的内容不在本文件里」（注释 71-72）的前提下猜的四个通用子串。`metadataLeaked` 只是一个 `markers.any(text.contains)`（193），所以 `false` 的实际含义是「这四个子串都没出现」，不等于「没有元数据泄漏」——例如一个只泄漏 `STYLE` 块里 `font-family` 之类内容的实现会被记成 `false`。

**Fix:** 把标记集本身写进证据行，让否定强度可判读：`'leakMarkers': markers`（`sub_webvtt_probe_test.dart:186-194` 的 map 里加一行）；或按 `test/fixtures/subtitles/README.md` 的实际 STYLE 文本补一个精确标记。

### IN-08: `--exclude=.mimosa` 是必要且安全的，但脚本没有强制它所依赖的「未跟踪」前提

**File:** `tools/check_patches.sh:73-78`
**Issue:** 正面结论（按审查重点 4 核实）：这条排除**只影响未跟踪的宿主钩子目录，不会掩盖真实的 PATCH-DRIFT**。证据：`native/mpv/.mimosa/` 在工作树里真实存在（`hook-state/` + `hook-status/`，两个 session json），`git ls-files native/mpv/.mimosa` 为 **0 行**，`git ls-files .mimosa` 也为 0 行；`diff -r` 不看 `.gitignore`，所以没有这条排除时本地跑 `check_patches.sh` 会因「Only in …/native/mpv: .mimosa」直接红——排除是 load-bearing 的。比较的左侧是刚 clone 的上游 mpv，上游没有 `.mimosa`，所以排除不可能吞掉上游侧的任何东西；右侧被排除的只可能是本地未跟踪目录。

残留风险（所以是 Info 而不是「无发现」）：注释把安全性建立在「`git ls-files` has no `.mimosa` entry」这个**当前事实**上，而脚本里没有任何一行验证它；并且 GNU `diff --exclude=PATTERN` 是**按 basename 在每一层递归匹配**的，一旦有人把某个 `.mimosa` 提交进 `native/mpv` 的任意子目录，那里的漂移会被静默排除——正是文件头自己警告的「silent exclusions defeat the gate」。

**Fix:** 在 `diff` 之前加一行把前提变成门禁（不影响未跟踪的当前状态）：

```bash
if git -C "$root" ls-files --error-unmatch native/mpv/.mimosa >/dev/null 2>&1; then
  echo "CHECK-PATCHES FAIL: .mimosa is tracked under native/mpv — the exclusion would hide drift" >&2
  exit 1
fi
```

### IN-09: `probeRow` 无条件追加 `os`，会静默覆盖调用方自带的同名键

**File:** `packages/mpv_kit/test/fixtures/subtitle_probe.dart:212-219`
**Issue:** `{'schema': schema, ...row, 'os': Platform.operatingSystem}` 把 `os` 放在 `...row` **之后**，键序契约（`schema` → 行自身键 → `os`）因此是固定的；代价是任何自带 `os` 的行都会被平台值覆盖，而自带 `schema` 的行会覆盖 schema。当前 7 个调用方都没有这两个键（`mem_probe_cell.dart` 用了自己的 `_row`，其 `os` 来自 `_selfFacts()`，不受影响），所以现在没有实际错误——但这份助手的键序是被 SUMMARY 逐字引用的契约，未来的调用方很容易踩到。

**Fix:** 明确「平台值只在调用方没给时补上」：`if (!full.containsKey('os')) full['os'] = Platform.operatingSystem;`（同样可对 `schema` 做一次断言），或在文档注释里写明「行内不得自带 `schema` / `os`」。

---

_Reviewed: 2026-12-31T07:27:04Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
