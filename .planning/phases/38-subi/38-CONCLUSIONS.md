# Phase 38 结论表（SUBI-01…08）

生成：2026-12-29，计划 38-05 任务 3。处置路线 = 用户本人 2026-12-29 裁定 `ladder-default`（严格阶梯默认路线；原话与日期见 `38-05-SUMMARY.md`「处置路线裁定」）。本表是 Phase 39 / 40 / 41 直接引用的唯一来源；每一行结论带标签、带运行环境、带阶梯落点。**2026-12-31 编排者补充第 2–4 轮 CI 归档与守卫修订后的状态**（用户 2026-12-31 的三次裁定：修注释并推送重跑 / 守卫按 FFmpeg 版本分流 / 全修审查发现并再跑一轮；可否决）。

## 标注约定

- **VERIFIED** = 本仓库探针或本机命令实测（探针文件、提交号、证据行原文）。
- **CLAIMED** = 上游 issue / PR 或他方陈述，本仓库未实测（写明来源与日期）。
- **UNVERIFIED** = 因环境没跑（无样本 / 无 sanitizer 工具链 / 裁定不做 / macOS(libSystem) 与 Windows(UCRT) 无记录点）。2026-12-31 起 CI 腿已归档，「CI 已派发尚未归档」不再是理由。

## 运行环境约定（F5）

证据列以 `本机 pin bundle:` 或 `CI 腿:` 开头，两者绝不混写。本机 pin bundle = `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（mpv v0.42.0，FFmpeg 8.1.3，Windows x64 真机）。CI 腿共跑了四轮（head `89d9f8d` / `b4ce5c2` / `c0e67ab` / `56ee9be`），逐腿归档行与处理见「CI 腿结论」小节；**第 4 轮是最终态**。

## 主表

| issue | 结论 | 证据 | 问题方位（file:line）| 阶梯落点（①–⑤）| 后续阶段 |
|---|---|---|---|---|---|
| #19022 | 命中 VERIFIED（内嵌 ASS / SRT 轨，暂停态改 sub-ass-override 后同屏 3 行只剩 1 行）；外挂 ASS / SRT 不复现 VERIFIED；Dart 轻推 / 同位置 seek 回位有效 VERIFIED；Phase 40 落地前为已知缺陷，不写成已修 | 本机 pin bundle: sub_redecode_probe_test.dart（38-02，提交 5825345）E-A `"before":3,"after":1,"hit":true`、E-S `"before":3,"after":1,"hit":true`；R `"option":"seek","value":"3.01,3.0","afterRecover":3`、R2 `"option":"seek","value":"3.0","afterRecover":3`；外挂 A / B / C / D / S 共 15 行 3 → 3；PR #19054 只关联 #19050（Fixes #19050，不关联 #19022），未合并、按裁定 ⑩ 不携带 | sub/sd_ass.c:1101-1106（HARD 更新重建字幕轨）→ sub/dec_sub.c:537-542（清掉预装标记）→ player/sub.c:118-122（从头重读）→ player/command.c:8461-8462 → sub/dec_sub.c:413（只从 cached_pkt_pos 重解码）、sub/dec_sub.c:327（更早的包已释放） | ① Dart 规避（HARD 更新后轻推 seek）+ ② 文档（已知限制） | Phase 40 |
| #19050 | 不复现 VERIFIED（外挂，暂停态）；播放中变体与内嵌变体未探（UNVERIFIED） | 本机 pin bundle: sub_redecode_probe_test.dart（38-02，提交 5825345）B 组 4 行 3 → 3（sub-ass no / yes、sub-ass-style-overrides 写入 / 清空，均为暂停态）、A 1 行 3 → 3、D 3 行 3 → 3；上游 #19050 称外挂同样触发（CLAIMED，本机未复现）；PR #19054 只关联 #19050（Fixes #19050，不关联 #19022），未合并、按裁定 ⑩ 不携带 | sub/sd_ass.c:1101-1106 → player/command.c:8461-8462 → sub/dec_sub.c:413、sub/dec_sub.c:327（报告的根因链；本机外挂未复现） | ① Dart 规避（随 #19022：只写变化项、重建字幕轨的选项先写、样式尽量在加载前设）+ ② 文档 | Phase 40 |
| #16580 | 命中 VERIFIED（sub-reload 重载主轨会换 sid；重载次轨会把它提升为主轨并清空 secondary-sid；内嵌轨上 sub-reload 报错） | 本机 pin bundle: sub_reload_probe_test.dart（38-02，提交 2736422）step 2 `"sid":3,"secondarySid":2`（主轨 1 → 3）；step 3 `"sid":4,"secondarySid":false`（次轨提升为主轨）；step 4 无参重载 tid 复用 4 → 4；step 5 内嵌轨 `"reloadError":"MpvException(command @ command_async): error running command"`；上游无修复 PR（CLAIMED，ADVISORY-patch-ladder.md:35） | player/command.c:6841（只重载 is_external 轨）、player/command.c:6871（新轨切为主轨）、player/loadfile.c:498-507（find_new_tid）、player/loadfile.c:903-914（mp_deselect_track） | ① Dart 规避（Phase 39 reloadSubtitle：重载后恢复两条选择；内嵌轨上 sub-reload 不可用，不照搬） | Phase 39 |
| #18676 | 命中 VERIFIED（外挂 PGS，暂停态 seek 到 4.0 s 读空）；文档配方「每次 seek 后 sub-reload」两半成立 VERIFIED；样本 DTS 全 0，不能评判 PR #18911 对真实 .sup 是否有效 | 本机 pin bundle: pgs_seek_probe_test.dart（38-03，提交 f46616f）seek `"at":4.0,"start":null,"hit":true`；sequential 对照 start 2.0 / end 6.0；reload `"start":2.0,"restored":true`；reseek `"at":14.5,"start":null`；reload-again `"start":14.0,"restored":true`；fixture `"bytes":1683,"segments":24,"dtsAllZero":true`；PR #18911 未合并（CLAIMED，编排者 2026-12-29 gh 复核），按裁定 ⑩ 不携带 | demux/demux_lavf.c:1934（AVSEEK_FLAG_BACKWARD）、demux/demux_lavf.c:1983（av_seek_frame）、sub/sd_lavc.c:613（get_times 观测点）；demux/demux_lavf.c:171-222 format_hacks 无 sup 条目（CLAIMED，38-RESEARCH Q6） | ② 文档配方「每次 seek 后 sub-reload」（再重载能恢复 = 配方成立；不带未合并 PR #18911） | 无（配方随 Phase 39 reloadSubtitle 落地一并写进文档） |
| #19053 | 已规避 VERIFIED（本库不暴露 sub-lines，手写 packages/*/lib 零处引用）；**空轨读 sub-lines 的 UBSan 行为 VERIFIED（Linux-sanitizers，命中）**：探针跑到空轨读路径，UBSan 报空指针并中止 | CI 腿: green run=52928217507（native-verify.yml/sanitizers，第 4 轮；第 2 / 3 轮 run=52920857502 / 52925929781 同样命中）— Linux-sanitizers(glibc) 原文：`SUBLINES-STEP read sub-lines` → `../native/mpv/sub/dec_sub.c:628:9: runtime error: null pointer passed as argument 1, which is declared to never be null`（栈：`mp_property_sub_lines` `player/command.c:3582` → `sub_get_lines` `sub/dec_sub.c:628` → `mpv_get_property` `player/client.c:1501` → `probe` `tools/sub_lines_probe.c`）→ `SUBLINES-PROBE exit=1`（`UBSAN_OPTIONS=halt_on_error=1` 下探针被中止，**没有**打出自己的 `SUBLINES-PROBE count=` 行——按 38-04 的读法记「探针自行中止，无输出行」，不是「无 sanitizer 报告」）；macOS(libSystem) UNVERIFIED（U7，本选项无记录点）；Windows(UCRT) UNVERIFIED（U7，本选项无记录点） | sub/dec_sub.c:628、sub/dec_sub.c:632（空轨时 res->entries 为 NULL 仍传给 qsort——UBSan 实测报 null pointer passed as argument 1；上游修复 PR #19057 未合并） | ① 已规避（不暴露 sub-lines；未合并 PR #19057 不携带） | 无（结论只用于文档；本里程碑不暴露 sub-lines getter） |
| #15172 | 不复现 VERIFIED（外挂 + 内嵌 WebVTT，文本级）；样式级 VERIFIED（38-UAT.md:30–35，指定黄、青色实际均为白字）；上游称可能已不可复现（CLAIMED，2026-05-26 维护者评论） | 本机 pin bundle: sub_webvtt_probe_test.dart（38-03，提交 de1de73）external t=1.0 / 2.5 `"exact":true,"metadataLeaked":false`；embedded t=3.0 sid 1 → 2 → 1 三行 `"exact":true,"metadataLeaked":false`（38-01 入库 embedded_vtt.mkv，102,278 B）；bundle `-Dsubrandr=disabled`，SRV3 不可用，只测 VTT | 路径参考 sub/lavc_conv.c:244–267、sub/sd_ass.c:387，未定位样式差异的根因 | ② 文档化已知限制（文本与切轨通过，未呈现预期颜色） | Phase 40 记录样式限制 |
| #18286 | 不是待修缺陷 VERIFIED（默认 SDR 路径：target-colorspace-hint 两边读回 auto，本库从不设置）；HDR 路径未探（UNVERIFIED，裁定不做） | 本机 pin bundle: sub_regression_guard_test.dart（38-03，提交 e99337a）p6-raw `"value":"auto"`、p6-player `"value":"auto"`；手写 packages/*/lib 零处引用该选项（38-03 门 11 exit 0）；报告者 2026-08-03 自行撤回（CLAIMED） | video/out/vo_gpu_next.c:262（选项表 auto = -1）、video/out/vo_gpu_next.c:275（.target_hint = -1）、video/out/vo_gpu_next.c:1495-1501（libmpv 下从不应用该提示）、DOCS/man/options.rst:7406-7415 | ② 文档化（只做默认路径回归确认，不作为待修缺陷） | 无 |
| 模糊内存 | 量级 VERIFIED（160x90 下界量级；headless vo=null）；两条设计局限：(1) 160x90 下载幕按帧尺寸栅格化，量级远低于 1080p 播放；(2) strip 与 yes 同进程先后运行，delta 混有进程级增长——ws_max_delta 7,016,448 B / pb_max_delta 3,682,304 B，对比无字幕对照进程（首测 de9b63e，因 sub-file 别名陷阱全程无字幕）的 ws 6,381,568 B / pb 8,212,480 B；真实尺寸数值 UNVERIFIED；libass 模糊临时内存「瞬态、按字形」与分配公式 VERIFIED（38-RESEARCH Q8）；证据文件 `evidence/mem-blur.txt` 对应 `89d9f8d` 版 cell（IN-05 `b8467b7` 的非 Windows 守卫在 Windows 上是空操作，之后两道计时门未重跑） | 本机 pin bundle: mem_probe_cell.dart（38-05，提交 89d9f8d）`blur 20`：画面载体 embedded_srt.mkv 160x90 + 外挂 blur_heavy.ass，40/40 行 subText 非空、外挂轨自检 2/2 通过；strip summary `"ws_max":286023680,"pb_max":273620992,"pb_slope_bps":-235519.388`；yes summary `"ws_max":293040128,"pb_max":277303296,"pb_slope_bps":47205.977`；delta `"ws_max_delta":7016448,"pb_max_delta":3682304`；self `"proc":"dartvm","video":"160x90"`；前两测无效（de9b63e 无字幕轨；第二测 lavfi 不可 seek、37/40 行停在片尾），无效数字见 38-05-SUMMARY | ass_blur.c:192（tmp = ass_aligned_alloc(2 * stripe_width, 4 * size, false)）、ass_blur.c:238（ass_aligned_free(tmp)）——libass 0.17.5 本地副本，不在 vendored 树；mpv 侧只有旋钮 native/mpv/options/options.c:390-396 | ⑤ 文档配方（sub-blur / sub-gauss 保持默认 0；配方只进文档，不进 Player 默认值；跟踪 libass 0.17.6） | Phase 41（≥720p/1080p 载体 + 两段分进程重测；MEM-03） |
| DirectWrite | 只记录 VERIFIED（私有内存不涨：pb 250.1 → 250.4 MiB，斜率 +44,642 B/次）；句柄 185 → 242（+1.982/次）是观察、未判定；上游报告的泄漏 CLAIMED（本仓库未判定）；证据文件 `evidence/mem-directwrite.txt` 同样对应 `89d9f8d` 版 cell | 本机 pin bundle: mem_probe_cell.dart（38-05，提交 89d9f8d）`directwrite 30`：每次迭代完整 Player 生灭、30/30 次外挂轨自检通过；summary `"pb_first":262238208,"pb_last":262520832,"pb_min":256999424,"pb_max":264572928,"pb_slope_b_per_iter":44642.299,"handles_first":185,"handles_last":242,"handles_slope_per_iter":1.982,"ws_first":268320768,"ws_last":291422208`；self `"proc":"dartvm","video":"160x90"`；首测（无字幕轨、未建 ASS 库）的 handles 181 → 182 / pb_slope +649,035.12 无效 | 无源码方位（DirectWrite provider 编入 libass-9.dll，本仓库不 vendor libass；本计划只做进程级采样，未定位到源码行） | ⑤ 文档（维持文档路线） | Phase 41（句柄随访：≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照） |
| #19009 | 只记录不处置 VERIFIED（本仓库探针 vo=null 结构上不覆盖；issue 自述 --vo=null 下不复现，CLAIMED） | 本机 pin bundle: 未探（38-RESEARCH Q8：内嵌 PGS + 反向 seek + --cache=yes 才触发；issue 自述 with --vo=null they all are [shown]）；issue OPEN（编排者 2026-12-29 gh 复核） | 无源码方位（未定位；issue 标题指向 sub/sd_lavc.c 的渲染 PTS 处理，行号未核实） | ② 只记录不处置 | 无 |
| #18532 | 守卫 VERIFIED，**按 FFmpeg 版本分流**（用户 2026-12-31 裁定）：FFmpeg < 9 首句 / 末句都在；**FFmpeg ≥ 9 首句被 assdec.c 丢掉、末句仍在**（CI 实测） | 本机 pin bundle: sub_regression_guard_test.dart（38-03 `e99337a` → `d15e6d3` 版本分流 → `e8d27c2` 两个分支都断言末句）p7-first t=1.0 `"subText":"First line"`、p7-final t=2.5 `"subText":"Final line"`（FFmpeg 8.1.3）。CI 腿: 第 4 轮 run=52928217507 —— `linux_ubuntu-24.04`（`ffmpeg-version` = `6.1.1-3ubuntu5`，FFmpeg 6.1）首句在（该腿 `p7-first` = `First line`、`p7-final` = `Final line`）；`macos_macos-15` / `windows_windows-2025_CLANG64_x64` / `windows_windows-11-arm_CLANGARM64_arm64`（FFmpeg 9.1）`"ffmpeg":"9.1","ffmpegMajor":9,"dropsFirstLine":true`，p7-first `"subText":""`（断言「不在」）、p7-final `"subText":"Final line"`（断言「在」）——三条腿 371 通过 / 0 失败 | 无源码方位（缺陷在 FFmpeg assdec.c，本仓库不 vendor FFmpeg；守卫 = packages/mpv_kit/test/sub_regression_guard_test.dart 的 P7） | 守卫（两种行为都钉住） | Phase 40 / 43（文档化已知限制：FFmpeg ≥ 9 上零时长标记会丢首句；库层改不了 FFmpeg 的 assdec） |
| #18856 | 守卫 VERIFIED，按 FFmpeg 版本分流（同 #18532 行）：FFmpeg < 9 不丢首句；FFmpeg ≥ 9 丢首句、末句仍在（CI 实测） | 本机 pin bundle: sub_regression_guard_test.dart 同一 P7 用例（提交同 #18532 行）：p7-first `"subText":"First line"`、p7-final `"subText":"Final line"`（FFmpeg 8.1.3）。CI 腿: 第 4 轮 run=52928217507 的三条 FFmpeg 9.1 腿 p7-first `"subText":""`、p7-final `"subText":"Final line"` | 无源码方位（缺陷在 FFmpeg assdec.c，本仓库不 vendor FFmpeg；守卫 = packages/mpv_kit/test/sub_regression_guard_test.dart 的 P7） | 守卫（两种行为都钉住） | Phase 40 / 43（同 #18532 行） |
| #18286（守卫 P6） | 守卫 VERIFIED（P6：target-colorspace-hint 钉 mpv 0.42.0 默认 auto，本库不设置；CI 腿上同样读回 auto） | 本机 pin bundle: sub_regression_guard_test.dart（38-03，提交 e99337a）p6-raw / p6-player `"value":"auto"`；CI 腿: 第 4 轮 run=52928217507 的 macOS / Windows x64 / Windows arm64 三条腿 p6-raw / p6-player 均 `"value":"auto"`；expect 断言具体值并带 reason，mpv 升级翻转默认时在此变红 | video/out/vo_gpu_next.c:262、video/out/vo_gpu_next.c:275、DOCS/man/options.rst:7406-7415 | 守卫 | 无 |

## CI 腿结论

U-B = `push`（用户 2026-12-29 原话「先推送git到github」，无范围限制；记录见 `38-06-SUMMARY.md`「U-B 裁定」）。编排者 2026-12-29 03:38:56 +0800 推送 `a5ad2ce..89d9f8d`（57 个提交，不强推、不推 tag、不建 PR、不切分支），03:40 +0800 派发两条工作流（head 均为 `89d9f8d`）：`native-verify.yml` run **52370763709**、`flutter-plugin.yml` run **52370771033**；两条 run 均已结束（status `completed`，conclusion `failure`）。下列每腿一行、**逐字照抄**本机归档 `.planning/phases/38-subi/evidence/ci-runs.txt`（16 行，UTF-8 / LF，不入库；13 条 `native-verify.yml` job 腿 + 3 条 `CHANNEL-SUITE`；**没有** `SUBLINES-PROBE exit=` 行——见下）：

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

**腿名以归档 token 为准**（38-05 的占位腿名按归档改写）：`macos_macos-15-intel` → `macos_macos-15-intel_true`（`include` 追加键 `record_only` 的值 `true`）、`integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib` → `integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true`（`include` 追加键 `continue-on-error` 的值 `true`）；其余 11 条 job 腿的 token 与计划样例行一致（patch-drift 1、linux 2、flutter-video-coverage 1、hwdec-samples 1、sanitizers 1、macos 2、windows 2、integration-test 3 = 13 条 job 腿）。

**结论词 → 处理**（F5：CI 腿与本机 pin bundle 分开记；红的腿只记录上报，本阶段不改任何代码去让它变绿；`cancelled` / `skipped` / `neutral` 等没有判定的值不得写成绿）：

- **VERIFIED（编排者归档 run id）** — 11 条 `green`：`native-verify.yml/patch-drift` run=52370763709、`native-verify.yml/linux_ubuntu-24.04` run=52370763709、`native-verify.yml/linux_ubuntu-24.04-arm` run=52370763709、`native-verify.yml/flutter-video-coverage` run=52370763709、`native-verify.yml/hwdec-samples` run=52370763709、`native-verify.yml/windows_windows-2025_CLANG64_x64` run=52370763709、`native-verify.yml/windows_windows-11-arm_CLANGARM64_arm64` run=52370763709、`native-verify.yml/integration-test_ubuntu-24.04_linux_libmpv-verify-linux-ubuntu-24.04_lib-libmpv.so.2` run=52370763709、`native-verify.yml/integration-test_windows-2025_windows_libmpv-verify-CLANG64_libmpv-2.dll` run=52370763709、`CHANNEL-SUITE linux` run=52370771033、`CHANNEL-SUITE windows` run=52370771033。
- **红：上报编排者，本阶段不修** — `native-verify.yml/sanitizers: run=52370763709 conclusion=failed`（job 161986107795）。记录探针的那一步（工作流 `native-verify.yml:737` 起的 `Record sub-lines probe under sanitizers (record-only)`）失败，脚本在 `echo "SUBLINES-PROBE exit=$rc"` 之前中止——日志里既没有 `SUBLINES-PROBE exit=` 行，也没有探针自己打出的 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>` 行。作业日志原文（`log-sanitizers.txt:2491-2509`）：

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

- **红：上报编排者，本阶段不修** — `native-verify.yml/macos_macos-15-intel_true: run=52370763709 conclusion=failed`（job 161986107974；**分到了跑机器**，红在第 3 步 `Install dependencies`，后续 `Build libmpv` / `ABI audit` / `Vulkan loader diagnostics` / `render_vk smoke test` / `Dart tests (mpv_kit, mpv_kit_libs)` 等全部 `skipped`——没有任何一步编译或运行本仓库的代码）。作业日志原文（`log-macos-intel.txt:515-541`，节选）：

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

  平台标注原文（`annot-macos-intel.json`）：

```text
{"start_line":653,"annotation_level":"failure","message":"Process completed with exit code 1."}
{"start_line":403,"annotation_level":"failure","message":"The `brew link` step did not complete successfully"}
{"start_line":429,"annotation_level":"warning","message":"These files were overwritten during the `brew link` step:"}
{"start_line":343,"annotation_level":"warning","message":"These files were overwritten during the `brew link` step:"}
{"start_line":613,"annotation_level":"warning","message":"You are using macOS on Intel x86_64.\nWe do not provide support for this platform (as-of September 2026, announced August 2025).\n\nApple have dropped Intel x86_64 support in macOS Golden Gate (27).\nGitHub Actions are dropping macOS Intel x86_64 runners in 2027.\nHomebrew is a non-profit project run entirely by volunteers, not employees.\nIf the biggest companies in the world cannot support macOS Intel x86_64\nany longer, sadly neither can we.\n\nHomebrew no longer builds bottles for this configuration.\nConsider MacPorts, which provides binary packages for this macOS version:\n  https://www.macports.org"}
```

- **红：上报编排者，本阶段不修** — `native-verify.yml/integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true: run=52370763709 conclusion=failed`（job 161990570073；连带失败：上游 `macos (macos-15)` 构建腿被平台取消、没有上传任何产物）。平台标注原文（`annot-it-macos.json`）：

```text
{"start_line":14,"annotation_level":"failure","message":"Unable to download artifact(s): Artifact not found for name: libmpv-verify-macos-macos-15\n        Please ensure that your artifact is not expired and the artifact was uploaded using a compatible version of toolkit/upload-artifact.\n        For more information, visit the GitHub Artifacts FAQ: https://github.com/actions/toolkit/blob/main/packages/artifact/docs/faq.md"}
{"start_line":1,"annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."}
```

- **GitHub: cancelled（没有判定，不写成绿）** — `native-verify.yml/macos_macos-15: run=52370763709 conclusion=cancelled`（job 161986108186；作业记录 `"status":"completed","conclusion":"cancelled","steps":[],"runner_id":0,"runner_name":""`——一步都没有执行）。平台标注原文（`annot-native-macos.json`）：

```text
{"annotation_level":"failure","message":"The job was not acquired by Runner of type hosted even after multiple attempts"}
{"annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."}
```

- **GitHub: cancelled（没有判定，不写成绿）** — `CHANNEL-SUITE macos: run=52370771033 conclusion=cancelled`（job 161986123637；作业记录 `"conclusion":"cancelled","steps":[],"runner_id":0,"runner_name":""`——一步都没有执行）。平台标注原文（`annot-macos.json`）：

```text
{"annotation_level":"failure","message":"The job was not acquired by Runner of type hosted even after multiple attempts"}
{"annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."}
```

- **`SUBLINES-PROBE exit=<rc>` 行**：本轮归档里**没有**这一行（`sanitizers` 腿在打印这一行之前就失败，见上）；归档文件不得凭步骤退出码补写这一行。探针自己打出的 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>` 行同样不存在。#19053 行的 Linux-sanitizers(glibc) 段照 38-04 的读法记「探针未运行，无输出行」并保持 UNVERIFIED，**不写**「无 sanitizer 报告」；macOS(libSystem) / Windows(UCRT) 两段保持 UNVERIFIED（U7，本选项无记录点）。
- **平台级提示（不是失败）**：`native-verify.yml` 多条腿带 GitHub 的 Node.js 20 弃用警告原文 `Node.js 20 is deprecated. The following actions target Node.js 20 but are being forced to run on Node.js 24: actions/cache@v4. For more information see: https://github.blog/changelog/2025-09-19-deprecation-of-node-20-on-github-actions-runners/`（`actions/download-artifact@v4` 同理）——平台对 action 版本的提示，与本仓库代码无关。

### 第 2–4 轮（2026-12-31 编排者补充归档；第 4 轮为最终态）

四轮一览（每一轮都由用户 2026-12-31 的裁定触发；推送与派发由编排者执行，不强推、不推 tag、不建 PR、不切分支）：

| 轮次 | head | native-verify | flutter-plugin | 触发原因 | 结果 |
|---|---|---|---|---|---|
| 1 | `89d9f8d` | 52370763709 | 52370771033 | U-B = push（2026-12-29） | 12 绿 / 4 非绿（见上） |
| 2 | `b4ce5c2` | 52920857502 | 52920862264 | 探针两处缺陷修复（注释续行 + `sub-file` 别名） | `sanitizers` 绿、#19053 命中；macOS 腿红在 P7（FFmpeg 9 丢首句）；Windows 腿假绿 |
| 3 | `c0e67ab` | 52925929781 | 52925934458 | 审查修订九个提交 + P7 版本分流 + Windows 步骤改 `bash -e` | 除 Windows arm64 缩略图 H1 偶发失败与被跳过的 `integration-test` 外全绿 |
| 4 | `56ee9be` | 52928217507 | 52928222332 | 复审修订五个提交（WR-05 末句断言 / IN-11 `timeout -k` 等） | **除 Intel 腿外全绿** |

run 级结论（2026-12-31 18:05 观测，`gh run view --json status,conclusion`）：native-verify 52370763709 `failure`、52920857502 `failure`、52925929781 `failure`、**52928217507 `success`**；flutter-plugin 52370771033 `failure`、52920862264 `success`、52925934458 `success`、52928222332 `success`。第 4 轮 native-verify 的 `success` 是本阶段第一次：Intel 腿是 record-only（`continue-on-error`），它红不让 run 变红。

归档文件（不入库）：`evidence/ci-runs-round2.txt`、`evidence/ci-runs-round3.txt`、`evidence/ci-runs-round4.txt`——编码与 `evidence/ci-runs.txt` 相同（UTF-8 / LF、三种行形状）。Intel 腿（`macos_macos-15-intel_true`）：第 2 / 3 / 4 轮均 `failed`（都红在第 3 步 `Install dependencies`，与第 1 轮同一处 Homebrew 问题）。

**第二轮**（head `b4ce5c2`）逐字归档：

```text
native-verify.yml/patch-drift: run=52920857502 conclusion=green
native-verify.yml/linux_ubuntu-24.04: run=52920857502 conclusion=green
native-verify.yml/linux_ubuntu-24.04-arm: run=52920857502 conclusion=green
native-verify.yml/flutter-video-coverage: run=52920857502 conclusion=green
native-verify.yml/hwdec-samples: run=52920857502 conclusion=green
native-verify.yml/sanitizers: run=52920857502 conclusion=green
native-verify.yml/macos_macos-15: run=52920857502 conclusion=failed
native-verify.yml/macos_macos-15-intel_true: run=52920857502 conclusion=failed
native-verify.yml/windows_windows-2025_CLANG64_x64: run=52920857502 conclusion=green
native-verify.yml/windows_windows-11-arm_CLANGARM64_arm64: run=52920857502 conclusion=green
native-verify.yml/integration-test_ubuntu-24.04_linux_libmpv-verify-linux-ubuntu-24.04_lib-libmpv.so.2: run=52920857502 conclusion=green
native-verify.yml/integration-test_windows-2025_windows_libmpv-verify-CLANG64_libmpv-2.dll: run=52920857502 conclusion=green
native-verify.yml/integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true: run=52920857502 conclusion=failed
SUBLINES-PROBE exit=1
CHANNEL-SUITE linux: run=52920862264 conclusion=green
CHANNEL-SUITE windows: run=52920862264 conclusion=green
CHANNEL-SUITE macos: run=52920862264 conclusion=green
```

处理：`sanitizers` 腿 green —— 探针跑到空轨读路径，UBSan 报 `dec_sub.c:628:9` 空指针并中止，`SUBLINES-PROBE exit=1`（#19053 命中，详见主表该行）。`macos_macos-15` failed —— P7 守卫红：macOS 腿的 libmpv 链的是 libavformat 63.16.100（FFmpeg 9），`p7-first` 读到 `subText:""`；同一轮 `linux_ubuntu-24.04`（libavformat 60.16.100）读到 `First line`。`integration-test` macOS 腿 failed —— 连带：上游 macOS 构建腿失败、没有上传产物。**Windows x64 / arm 两条腿的 green 是假绿**：该步骤跑在 `pwsh` 下，只有最后一条命令的退出码算数，日志里是 `370 tests passed, 1 failed`（同一个 P7 失败）——已由 `a3c4ee3` 改成 `shell: bash`。`CHANNEL-SUITE` 三平台 green。

**第三轮**（head `c0e67ab`）逐字归档：

```text
native-verify.yml/patch-drift: run=52925929781 conclusion=green
native-verify.yml/linux_ubuntu-24.04: run=52925929781 conclusion=green
native-verify.yml/linux_ubuntu-24.04-arm: run=52925929781 conclusion=green
native-verify.yml/flutter-video-coverage: run=52925929781 conclusion=green
native-verify.yml/hwdec-samples: run=52925929781 conclusion=green
native-verify.yml/sanitizers: run=52925929781 conclusion=green
native-verify.yml/macos_macos-15: run=52925929781 conclusion=green
native-verify.yml/macos_macos-15-intel_true: run=52925929781 conclusion=failed
native-verify.yml/windows_windows-2025_CLANG64_x64: run=52925929781 conclusion=green
native-verify.yml/windows_windows-11-arm_CLANGARM64_arm64: run=52925929781 conclusion=failed
native-verify.yml/integration-test: run=52925929781 conclusion=skipped
SUBLINES-PROBE exit=1
CHANNEL-SUITE linux: run=52925934458 conclusion=green
CHANNEL-SUITE windows: run=52925934458 conclusion=green
CHANNEL-SUITE macos: run=52925934458 conclusion=green
```

处理：`sanitizers` green（同样 `SUBLINES-PROBE exit=1`）；`macos_macos-15` green（P7 版本分流后按 FFmpeg 9 断言「首句被丢」）；`windows_windows-2025_CLANG64_x64` green（`bash -e` 之后是真绿）；`windows_windows-11-arm_CLANGARM64_arm64` failed —— **与字幕无关**：`thumbnail_test.dart:1716` 的缩略图 H1 用例（4K lavfi 源探测报 `video track reported duration 0 (D9)`），第 1 / 2 / 4 轮该用例通过；`integration-test` 整作业 skipped —— `needs: [linux, windows, hwdec-samples]` 里 windows 矩阵有一条腿失败，依赖作业被整体跳过。

**第四轮**（head `56ee9be`，最终态）逐字归档：

```text
native-verify.yml/patch-drift: run=52928217507 conclusion=green
native-verify.yml/linux_ubuntu-24.04: run=52928217507 conclusion=green
native-verify.yml/linux_ubuntu-24.04-arm: run=52928217507 conclusion=green
native-verify.yml/flutter-video-coverage: run=52928217507 conclusion=green
native-verify.yml/hwdec-samples: run=52928217507 conclusion=green
native-verify.yml/sanitizers: run=52928217507 conclusion=green
native-verify.yml/macos_macos-15: run=52928217507 conclusion=green
native-verify.yml/macos_macos-15-intel_true: run=52928217507 conclusion=failed
native-verify.yml/windows_windows-2025_CLANG64_x64: run=52928217507 conclusion=green
native-verify.yml/windows_windows-11-arm_CLANGARM64_arm64: run=52928217507 conclusion=green
native-verify.yml/integration-test_ubuntu-24.04_linux_libmpv-verify-linux-ubuntu-24.04_lib-libmpv.so.2: run=52928217507 conclusion=green
native-verify.yml/integration-test_windows-2025_windows_libmpv-verify-CLANG64_libmpv-2.dll: run=52928217507 conclusion=green
native-verify.yml/integration-test_macos-15_macos_libmpv-verify-macos-macos-15_libmpv.2.dylib_true: run=52928217507 conclusion=green
SUBLINES-PROBE exit=1
CHANNEL-SUITE linux: run=52928222332 conclusion=green
CHANNEL-SUITE windows: run=52928222332 conclusion=green
CHANNEL-SUITE macos: run=52928222332 conclusion=green
```

处理：**16 条腿里 15 条绿**（13 条 native-verify job 腿里 12 条绿 + 3 条 `CHANNEL-SUITE` 全绿；第 13 条 job 腿就是 record-only 的 Intel 腿），native-verify 整个 run 的结论是 `success`（Intel 腿 `continue-on-error: ${{ matrix.record_only == true }}`，它红在 Homebrew 装依赖、不让 run 变红）。`sanitizers` green —— 步骤带 `timeout -k 10 120`，探针照常留下 `SUBLINES-PROBE exit=1`（IN-11 生效）；P7 的末句断言在三条 FFmpeg 9.1 腿（macOS arm64 / Windows x64 / Windows arm64）上执行并通过（`p7-final "subText":"Final line"`，三条腿各 371 通过 / 0 失败）；Windows arm64 这次通过 → 第三轮的缩略图 H1 失败记为偶发；`integration-test` 三条腿（Linux / macOS / Windows）与 `CHANNEL-SUITE` 三平台全部 green。

**Intel 腿（`macos_macos-15-intel_true`，record-only）**：第 1 / 2 / 3 / 4 轮均 `failed`，红在第 3 步 `Install dependencies`（Homebrew 在 Intel x86_64 跑机器上不再提供预编译包，`brew link python@3.15` 失败；后续 `Build libmpv` / `Dart tests` 全部 skipped——没有编译或运行本仓库的代码；第 2–4 轮分别耗时 2 小时 37 分 / 2 小时 19 分 / 1 小时 47 分）。三轮的作业日志原文都是 `##[error]The \`brew link\` step did not complete successfully` / `The formula built, but is not symlinked into /usr/local`（日志在 `.planning/tmp/p38/ci-intel/log-intel-<run>.txt`，不入库）。用户 2026-12-31 裁定：不改工作流、如实记录。

**与第 1 轮的关系**：上面第一轮的 `sanitizers failed` / `macos cancelled` / `CHANNEL-SUITE macos cancelled` 是历史事实，保留不改；第 2 轮起这些腿的结果以本节为准。

## 停点 (a)

**未触发**（执行器按计划判据判定；用户 2026-12-29 未推翻）。依据（38-02 `sub_redecode_probe_test.dart`，本机 pin bundle，证据行原文）：内嵌变体**命中**——E-A `"before":3,"after":1,"hit":true`、E-S `"before":3,"after":1,"hit":true`；但 Dart 规避**可行**——R（HARD 更新后轻推 3.01 s → 3.0 s）`"afterRecover":3`、R2（同位置单次 seek 3.0 s）`"afterRecover":3`。「Dart 规避不可行」不成立，因此没有四段呈报、没有携带任何未合并 PR（#19054 只关联 #19050；#18911 未合并）。#18676 同理：P3 命中，但配方「每次 seek 后 sub-reload」两半成立（reload / reload-again 都 `restored: true`），不带 PR #18911。

## 门禁与守卫留证

（全部本机 pin bundle；PROOF / PATCH-DRIFT / golden / 通道套件原文摘自 38-01 SUMMARY，2026-12-28）

- **PROOF-A / PROOF-B**（两份保护面文件纯格式化的零语义证明，提交 `42a061a`）：落盘前后四个退出码 0 / 0 / 0 / 0；`commas current=368 formatter=368`、`commas after=368`；numstat `7 6 packages/mpv_kit/lib/src/core/mpv.dart`、`3 3 packages/mpv_kit_video/lib/src/video_controller.dart`。
- **golden**：`sha256sum -c golden-freeze-29.sha256` 15 行 OK（`verify8-exit=0 OK-lines=15 FAILED-lines=0`）；`run_all.sh` 13 行 `rc=0` + `ALL rc=0`。
- **通道套件**（mpv_kit_video）：`00:24 +107: All tests passed!`（本机）；三平台 CI 腿见「CI 腿结论」。
- **补丁门禁**（38-01，提交 `47acce0`，`tools/check_patches.sh` 加 `--exclude=.mimosa` 后）：`PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`。
- **阶段守护**（38-05 任务 3 门 18 / 19，2026-12-29）：`git ls-files -- 'native/patches/0013-*'` 为空；`git diff --name-only 37d7f15 -- native/patches native/mpv` 为空——零补丁、零 vendored 改动，严格阶梯未被绕过。
- **内存旋钮守护**（38-05 任务 1 门 7，2026-12-29）：手写 `packages/*/lib/**`（排除 generated）零处出现 `sub-blur` / `sub-gauss` / `subBlur` / `subGauss`。
- **sub-lines 守护**（38-03 门 10、38-04 门）：手写 `packages/*/lib` 零处 `sub-lines`；全仓库唯一读 `sub-lines` 的代码是 `tools/sub_lines_probe.c`。

## 内存旋钮文档配方

裁定 ⑦：**配方只进文档，不进 `Player` 默认值**（手写 `packages/*/lib` 零处出现下列旋钮——门禁见上）。本机 vendored mpv 0.42.0 的行号 2026-12-29 逐行核实：

- `--sub-blur=<0..20.0>`（默认 0；`native/mpv/DOCS/man/options.rst:3105-3107`）：Gaussian blur factor applied to the sub font border；0 means no blur applied (default)。
- `--sub-gauss=<0.0-3.0>`（默认 0；`native/mpv/DOCS/man/options.rst:3003-3010`）：Apply Gaussian blur to image subtitles；Never applied to text subtitles。
- 脚本内 `\blur` / `\be` 没有单独开关，唯一开关是 `sub-ass-override=strip`（`native/mpv/options/options.c:390-396` 的 `strip` 档，`UPDATE_SUB_HARD`）——它会剥掉全部 ASS 样式，与特效字幕保真不可兼得。
- 做法：`sub-blur` / `sub-gauss` 保持默认 0，特效字幕的 `\blur` 由脚本决定；跟踪 libass 0.17.6。

## 2027-01-02 窗口验收补充

用户接受实测结果及已知限制。以下为 Windows pin 包 gpu-next / D3D11 窗口观察，具体步骤及本机证据索引见 38-UAT.md:9–13。

- **Phase 39 · #18676（VERIFIED，38-UAT.md:44–49）**：顺播能显示，暂停跳至 4 s 后位图消失，回跳到 2 s 并播放至 2.5 s 仍然不显示。20 s 灰底载体在 4 s、14.5 s 各执行一次 `sub-reload`，两次均在当前位置恢复。文档须区分回跳和重载。沿用 DTS 全零样本的适用范围。
- **Phase 40 · #19022（VERIFIED，38-UAT.md:51–56）**：内嵌 ASS 和 SRT 在 3 s 时切换 `scale → force` 均只剩 C 行。轻推至 3.01 s 再返回，三行内容恢复，画面行序从 C/B/A 变 B/A/C，ASS 字号也随模式变化。尽量在加载前设置，运行时避免重复写入。恢复行数不能证明排版相同。
- **Phase 40 · WebVTT 与 ASS（VERIFIED，38-UAT.md:23–42）**：#15172 元数据泄漏未复现，另有上表所列颜色限制。外挂 ASS 淡入淡出、移动、缩放及模糊可见。20 个模糊事件中画内可见 01–09，Phase 41 仍需按计划单独测内存。
