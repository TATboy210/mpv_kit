# Phase 38 — Review Fix Ledger

审查报告：`38-REVIEW.md`（提交 `52968c8`，0 Critical / 4 Warning / 9 Info）。
处置依据：用户 2026-12-31 裁定「Warning 全修 + 低风险 Info（推荐）」——WR-01…04 与 IN-02 / 03 / 05 / 06 / 07 / 08 / 09 修代码或文字，
IN-01 只补注释，IN-04 按审查建议不改字符串。全部改动都在测试 / 工具 / CI 步骤里，零产品代码、零保护面。
同一轮另有两处**不属于审查发现**的改动来自第二轮 CI（用户 2026-12-31 裁定）：
`a3c4ee3` 修掉 Windows `Dart tests` 步骤的退出码掩盖（假绿）、`d15e6d3` 让 P7 守卫按 FFmpeg 版本分流。
第二轮复审（`38-REVIEW.md` 提交 `7962b89`：0 Critical / 1 Warning / 5 Info；第一轮 13 条里 12 条确认 fixed、IN-04 按裁定不改、无回退）
新增 WR-05 与 IN-10…14，用户 2026-12-31 裁定「全修」并「修完推送、再跑一轮」——见下方第二轮条目。

## Fixed Issues

### WR-01: `tools/sub_lines_probe.c` 丢弃了文件头自称「required」的 `keep-open=yes` 等五个选项写入的返回值

提交 `a74f693`。五个选项（`vo` / `ao` / `ao-null-untimed` / `idle` / `keep-open`）改成一个表 + 循环，逐个检查 `mpv_set_option_string` 的返回值，失败即 `FAIL("%s: %s", …)`；`sub-files` 的检查保持原样。验证：38-04 门 3（MSVC `/W4 /WX /Zs`）exit 0；GCC 编译只能在 CI 验（第三轮）。

### WR-02: 新加的 record-only 步骤没有任何墙钟上界，探针挂死时 `SUBLINES-PROBE exit=$rc` 永远不会被记录

提交 `a3c4ee3`。探针调用包进 `timeout 120 …`，并在步骤注释里写明 `124 = 探针被 timeout 杀死 = 无数据（不是结果）`；步骤另加 `timeout-minutes: 15` 作第二道上界。四个锚点（`set +e` / `SUBLINES-PROBE exit=$rc` / `-fsanitize=address,undefined` / `UBSAN_OPTIONS`）不变，38-04 门 6 / 7 exit 0。读法补充：`exit=124` 与 `exit=77` 一样归「未覆盖」。

### WR-03: `openAndWaitRestart` / `seekAndWaitRestart` 在 `open` / `seek` 抛错时把 `restarted` 未来丢在一边，30 秒后变成未处理的异步错误

提交 `aeaad10`（助手）与 `0448291`（`sub_reload_probe_test.dart` 的 `settled` / `changed`）。在 `await open/seek/commandAsync` 之前加 `future.ignore()`，之后 `await` 仍照常抛。验证：真实 bundle 上 P0（4 个）、P2（2 个）测试通过。

### WR-04: `sub_reload_probe_test.dart` 步骤 4 的观察窗口谓词与它自己声称的含义相反，超时无法区分「未变」与「已变」

提交 `0448291`。**没有采用审查建议的「把谓词反过来」**：`sub-reload` 的卸载 / 重加 / 切换各自发一次 `track-list` 事件（`loadfile.c:954` / `:542` / `:886`），中间态与基线不同，反向谓词会在中间态就命中，把「最终未变」误记成「窗口内变了」。改为把两个正交事实写进证据行：`windowTimedOut`（窗口是否跑完）与 `finalSameAsBefore`（最终快照是否等于基线），并把 `_changeWindow` 的文档改成与代码一致。步骤 5 同步补上这两个字段。验证：真实 bundle 上 P2 通过，步骤 4 行 `windowTimedOut:false, finalSameAsBefore:true`。

### IN-01: `sub-lines` 的 `MPV_FORMAT_NODE_MAP` 分支与 `count = -1` 回退在当前 vendored mpv 上不可达（死分支）

提交 `a74f693`。分支保留（对将来的 mpv 改动是防御），注释写明它在当前树上不可达及其依据。

### IN-02: 文件头 keep-open 段落说「会在仍然 exit 0 的情况下什么都没测到」，与代码和自己的退出码表矛盾

提交 `a74f693`。改成与代码一致的说法：会返回 77（未覆盖）。

### IN-03: `wait_playback_restart` 把 SHUTDOWN 与超时都报成 "timeout"

提交 `a74f693`。SHUTDOWN 返回 `-2`，调用方分开报 `mpv shut down before MPV_EVENT_PLAYBACK_RESTART`；超时仍是 `-1` / `timeout waiting for …`。

### IN-05: `mem_probe_cell.dart` 的 PowerShell 采样没有平台守卫，非 Windows 宿主会以 `ProcessException` 崩在 `_sample` / `_processName` 里

提交 `b8467b7`。参数校验之后加 `if (!Platform.isWindows) { … exit(77); }`。Windows 上是空操作，所以 38-05 的两道计时门（4 / 5）没有重跑，证据文件保持与 `89d9f8d` 的 cell 对应。

### IN-06: `_SubStartWatch.errors` 只收不看，观察流上的错误不会进证据行

提交 `5b347c3`。`reload` 与 `reload-again` 两行加 `observeErrors`（字符串列表）。验证：真实 bundle 上 P3（3 个）通过，两行均为 `observeErrors:[]`。

### IN-07: 内嵌样本的泄漏标记是泛化猜测，`metadataLeaked: false` 的否定强度被高估

提交 `612a4c3`。标记集随证据行一起记录（`leakMarkers`）。验证：真实 bundle 上 P5（2 个）通过，四行都带 `leakMarkers`。

### IN-08: `--exclude=.mimosa` 是必要且安全的，但脚本没有强制它所依赖的「未跟踪」前提

提交 `96a4fac`。在 `diff` 之前把前提变成门禁：`native/mpv` 下任意深度只要有被跟踪的 `.mimosa` 路径就 `CHECK-PATCHES FAIL` 并退出 1（纯 bash + `git ls-files`，不依赖 grep）。验证：经代理实跑 `bash tools/check_patches.sh` → `PATCH-DRIFT OK base=b0841e8c… patches=7`。

### IN-09: `probeRow` 无条件追加 `os`，会静默覆盖调用方自带的同名键

提交 `aeaad10`。`os` 只在行内没有时补上；文档注释写明行内不得自带 `schema`。

### WR-05: P7 守卫的 FFmpeg ≥ 9 分支只剩一个否定断言，「字幕根本没读到」也会绿

提交 `e8d27c2`。第三轮 CI（run 52925929781）在 macOS arm64、Windows x64、Windows arm64 三条 FFmpeg 9.1 的腿上量到末句存在（`p7-final` = `Final line`），于是**两个分支都断言末句存在**（FFmpeg ≥ 9 用 `_p7Ffmpeg9FinalReason`）：首句被丢而末句在 = assdec 的已知行为；整轨读不到 = 末句断言变红。证据行去掉 `asserted` 字段。

### IN-10: 探针文件头的退出码表没有跟上 WR-01 / IN-03 新增的两条 exit 1 路径

提交 `ea603d4`。退出码表的 `1` 条目补上「任一选项写入被拒」与「core 在 PLAYBACK_RESTART 之前 shutdown」，并写明 sanitizer 中止也落在这里。

### IN-11: 探针步骤的 `timeout 120` 没有 `-k`，注释也只覆盖 0 / 77 / 1 / 124

提交 `e25e11c`。改为 `timeout -k 10 120 …`（SIGTERM 后 10 秒 SIGKILL，忽略 SIGTERM 的挂死也会结束并留下 `exit=` 行），注释补上 137。四个锚点不变，38-04 门 6 / 7 exit 0。

### IN-12: `check_patches.sh` 的 `.mimosa` 门只匹配「`.mimosa` 目录下的路径」

提交 `edfd87d`。`case` 模式补上 `native/mpv/.mimosa|*/.mimosa`（被跟踪的普通文件也会触发门，而不会被 `diff --exclude=.mimosa` 静默排除）。验证：经代理实跑 `bash tools/check_patches.sh` → `PATCH-DRIFT OK base=b0841e8c… patches=7`。

### IN-13: `observeErrors` 只在成功路径进证据行（IN-06 的残留）

提交 `28184e5`。两个观察窗口各加 `on Object catch (err)`：先打一行带 `error` 与 `observeErrors` 的证据行，再 `rethrow`。验证：真实 bundle 上 P3 三个测试通过。

### IN-14: `_p7Reason` 的指示在 FFmpeg 9 升级路径上已经不可达

提交 `e8d27c2`。`_p7Reason` 改为「FFmpeg < 9 保留首句；这里变红意味着行为变了——先查 FFmpeg 版本，再查本库」。

## Skipped Issues

### IN-04: CI 追加的 `SUBLINES-PROBE exit=$rc` 与探针自己的 `SUBLINES-PROBE count=…` 共用同一前缀

不改。审查本身指出本阶段的门禁要求 `SUBLINES-PROBE exit=$rc` 必须被记录，所以字符串不动；修在消费端——归档与结论表按 `exit=`（CI 标记）与 `count=`（探针数据）区分，不按前缀计数。`evidence/ci-runs.txt` 的三种行形状已经这样区分。

---

## 验证（本机，2026-12-31）

- `dart analyze --fatal-infos`（`packages/mpv_kit`）：`No issues found!`；六个改动过的 Dart 文件 `dart format --output=none --set-exit-if-changed` 干净。
- 真实 bundle（pin v0.1.10，Windows x64，`MPV_KIT_REQUIRE_LIBMPV=1`）：`sub_probe_precondition_test` 4 通过、`sub_reload_probe_test` 2 通过、`pgs_seek_probe_test` 3 通过、`sub_webvtt_probe_test` 2 通过、`sub_regression_guard_test` 2 通过（`ffmpeg 8.1.3 / ffmpegMajor 8 / dropsFirstLine false`，行为与修改前一致）；测试后 `flutter_tester` / `mpv_kit_example` 零残留。
- 计划门禁：38-02 全部 13 道 exit 0；38-03 全部 12 道 exit 0；38-04 全部 11 道 exit 0（含 MSVC 语法门与工作流锚点门）；38-05 轻量门 1 / 2 / 3 / 6 / 7 / 8 exit 0（计时门 4 / 5 未重跑，见 IN-05；门 9 是提交形状门）；38-06 收尾守护门 6–11 exit 0；`tools/check_patches.sh` 绿。
- **本机验不了的**：改动后的探针在 GCC `-Wall -Wextra -Werror -fsanitize=address,undefined` 下的编译（本机无 gcc / clang），以及 P7 守卫的 FFmpeg ≥ 9 分支（pin bundle 是 FFmpeg 8.1.3）——两者都只能由第三轮 CI 验证。
- Mimosa：九个提交都走 `gsd-tools query commit … --files …`（无 `--no-verify`），提交输出里没有任何扫描结论；不据此宣称项目安全。

## 第二轮修订的验证（本机，2026-12-31）

- `dart analyze --fatal-infos`：`No issues found!`；两个改动的 Dart 文件 `dart format --output=none --set-exit-if-changed` 干净（0 changed）。
- 真实 bundle：`sub_regression_guard_test` 2 通过（pin bundle FFmpeg 8.1.3 → `dropsFirstLine false`，首句 / 末句都在）、`pgs_seek_probe_test` 3 通过（`observeErrors: []`）。
- 计划门禁：38-03 全部 12 道 exit 0；38-04 门 1–10 exit 0（门 11 提交后 exit 0）；38-06 收尾守护门 6–11 exit 0；`tools/check_patches.sh` 绿。
- **本机验不了的**：FFmpeg ≥ 9 分支上的末句断言（本机是 FFmpeg 8.1.3）与 `timeout -k` 的实际行为——由第四轮 CI 验证（用户 2026-12-31 裁定再跑一轮）。
- 第三轮 CI 的另一条红腿与字幕无关：Windows arm64 腿的缩略图 H1 测试（`video track reported duration 0 (D9)`，前两轮通过），并导致 `integration-test` 被整体跳过（`needs: [linux, windows, hwdec-samples]`）；第四轮一并观察它是否偶发。
