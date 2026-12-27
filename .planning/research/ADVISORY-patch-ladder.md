# ADVISORY: vendored mpv 打补丁的处理阶梯（patch ladder）

> 调研员取证报告，**不做决定、不改代码**。取证日期 **2026-12-27**（上游状态全部为当日经 GitHub API 一手读取；时间戳为 UTC）。
> 读者是非技术用户：大白话结论在 Summary 与第 7 节，证据细节在各节表格。
> 证据等级：**VERIFIED** = 本轮亲手读到 / 测到；**CLAIMED** = 第三方陈述（上游 issue / PR 作者、README 等）；**UNVERIFIED** = 没拿到证据，完整清单见第 8 节。
> 行号相对 `native/mpv/`。对背景的两处更正：`sub-ass-override` 实际在 `options/options.c:390-396`（332-334 是 `embeddedfonts` 与 `sub-ass-style-overrides`）；「不 backport 未合并上游 PR」在当前工作树的 `.planning/PROJECT.md:78`（文件有未提交改动，:73 已偏移；:32 是 v0.1.11 的临时阶梯）。

## Summary

- **修复在 upstream 还不存在于任何正式版。** 3 个候选修复 PR 全部 open、未合并；提交者都是首次贡献者；维护者 **零评论**；上游 CI **一次都没跑过**（workflow 停在「等待批准」）。master 上 `sub/dec_sub.c`、`demux/demux_lavf.c` 与 v0.42.0 **逐字节相同**，`sub-reload` 那一行也原样在 —— 所以「等下个正式版」不会自动带来这些修复，除非 PR 先被合并。
- **技术上带得动。** 4 个 diff（3 个未合并 PR + 1 个已合并提交）对 v0.42.0 全部干净应用（0 冲突、0 fuzz、0 offset），各只动 1 个文件，都不与现有 7 个补丁重叠，并且能在本仓库门禁的复现流程里叠加上去。
- **真实代价是「当唯一的审查者和测试者」。** 上游没人审、CI 没跑，3 份 PR 都在正文里声明由 AI 辅助完成；而本仓库 CI 的 sanitizer 任务里 **没有任何字幕测试**，现有 Dart 测试也只测字幕延迟 / 可见开关 —— 「CI 全绿」证明不了字幕补丁是对的，除非先补测试。
- **同行怎么做。** Homebrew、Flathub、mpv-android：mpv 零补丁。zhongfly（原 shinchiro 系）：默认构建零补丁，未合并 PR 只在手动输入 PR 号时临时套用并写进发布说明。IINA：与本仓库同模式（官方 0.42.0 tarball + 按 PR 号命名的补丁目录），但现存 4 个补丁全是 **已合并** 提交的 backport（唯一例外是一行构建修复，加入两天后合并）。
- **一句话：** 带不带未合并 PR，不是「技术上行不行」（行），而是「本仓库愿不愿意在没有上游背书时，自己审查、自己测试、自己长期跟踪」。

## 1. Upstream Status（问题 A）

### 1.1 修复 PR 与已合并提交（2026-12-27，全部 VERIFIED）

| 对象 | 状态 | 创建 (UTC) | 最近更新 (UTC) | 作者（与仓库关系） | 改动 | 维护者评论 / review | 上游 CI | 关联 issue |
|---|---|---|---|---|---|---|---|---|
| PR #19054 `dec_sub: keep packets of visible subtitles for redecoding` | open，未合并，1 commit | 2026-12-26 22:51 | 2026-12-26 22:51（创建后无活动） | cloakedkeys（NONE；在 mpv 共提 5 个 PR，0 合并） | 1 文件 `sub/dec_sub.c`，+19 / −2 | 0 条评论、0 review、未指定 reviewer | **未运行**：check-run 0 个；`build`、`lint` 两个 workflow 状态均为 `action_required` | #19050（open）；**没有**关联 #19022 |
| PR #19057 `dec_sub: don't sort an empty list of lines` | open，未合并，1 commit | 2026-12-26 22:51 | 2026-12-26 22:51 | cloakedkeys（同上） | 1 文件 `sub/dec_sub.c`，+3 / −0 | 0 | 同上，`action_required` | #19053（open） |
| PR #18911 `demux_lavf: seek SUP files to a complete display set` | open，未合并，2 commits | 2026-11-27 05:15 | 2026-12-27 07:30（作者把 master 合入自己的分支） | SHR1F（NONE；共提 2 个 PR，0 合并） | 1 文件 `demux/demux_lavf.c`，+16 / −0 | 维护者 0 条；有 1 条非维护者的技术质疑（cubicibo，2026-12-03，见 3.4） | **从未执行**：旧 head 的两个 run 为 `failure` 且 **0 个 job**（2026-11-27 创建、30 天后才更新）；新 head `action_required` | #18676（open） |
| PR #18991 `sub/packer: use pool for packaged images` | **已合并**，2026-12-14 21:43 | 2026-12-14 18:05 | 2026-12-14 21:43 | kasper93（MEMBER，维护者本人） | 1 文件 `sub/packer.c`，+7 / −14 | 0 review、0 评论（提交 3 小时 38 分后合并） | 跑过：34 个检查，31 成功 / 2 失败（两个 macOS Intel 任务）/ 1 跳过 | 无关联 issue（正文：晚帧每帧整幅拷贝导致渲染变慢） |

说明：对照样本 —— 维护者或常客的近期 PR（#19013、#19025、#19061、#18896）各有 33–35 个 check-run。三个候选 PR 为 0，且 run 状态是 `action_required`（等维护者批准才执行）。这是 GitHub 对首次贡献者的常规机制（**由状态推断，仓库设置未直接读取**）。

### 1.2 关联 issue（全部 VERIFIED）

| Issue | 要点 | 状态 | 创建 | 作者 | 评论 | 被哪个 mpv PR 引用 |
|---|---|---|---|---|---|---|
| #19022 | libmpv 0.42.0 / Windows：暂停时把 `sub-ass-override` 从 no 改成 force，3 条同屏 ASS 事件丢 2 条；对当前位置做 absolute+exact seek 立即恢复；**加载前设置则不触发**（以上为报告者陈述） | open | 2026-12-20 | raysattler | 0（标签 os:win） | 无 |
| #19050 | 同根因的通用报告：mpv master（Linux / WSL2）按 `u` 后 4 条重叠行只剩 1 条；`sub-ass`、`embeddedfonts` 同样触发；SRT 同样 | open | 2026-12-26 | cloakedkeys | 0 | #19054 |
| #16580 | `sub-reload` 后 `sid` 变成重载的那条、`secondary-sid` 变 no | open，已约 17 个月 | 2025-07-25 | verygoodlee | 1 条非维护者给的 Lua 规避脚本；维护者 0 | 无（仅被另一仓库 QuantumMPV#74 提及） |
| #18676 | 外挂 PGS (.sup) seek 到字幕中间不显示，直到下一条；报告者称 seek 后 `sub-reload` 可恢复 | open | 2026-10-24 | kryspal | 0 | #18911 |
| #19053 | 空字幕轨读 `sub-lines` 时 `qsort(NULL, 0)`；报告者称不加 UBSan 时看不到影响 | open | 2026-12-26 | cloakedkeys | 0 | #19057 |

### 1.3 master 今天是否已含修复（VERIFIED，`cmp`；master 领先 v0.42.0 共 306 个提交）

| 文件 | master 对 v0.42.0 | 含义 |
|---|---|---|
| `sub/dec_sub.c` | 逐字节相同 | #19022 / #19050、#19053 在 master 上仍在；#19054、#19057 没进 master |
| `demux/demux_lavf.c` | 逐字节相同 | #18676 在 master 上仍在；#18911 没进 master |
| `player/command.c` | 差 42 行，但 `mp_switch_track(mpctx, nt->type, nt, 0);` 原样在（master:6905） | #16580 行为未变，也没有任何 mpv PR 引用它 |
| `sub/packer.c` | 差 21 行，已含 `mp_image_pool` | #18991 已进 master，**没进 v0.42.0** |

### 1.4 正式版发布日期（VERIFIED，来自 Releases API；只陈述事实）

| 正式版 | 发布时间 (UTC) | 距上一版 |
|---|---|---|
| v0.38.0 | 2024-04-17 | 148 天（v0.37.0 为 2023-11-21） |
| v0.39.0 | 2024-09-23 | 159 天 |
| v0.40.0 | 2025-03-25 | 183 天 |
| v0.41.0 | 2025-12-21 | 271 天 |
| v0.42.0（本仓库基线） | 2026-11-05 00:56 | 319 天；今天距它 52 天 |

事实：历史间隔在 148–319 天之间，且最近两版间隔在变长。下一版日期未知。**即使发版，也只有在这些 PR 先合并时才会带上修复**（见 1.3）。

## 2. Applicability（问题 B）

方法（VERIFIED，全程只读、不改仓库文件）：在隔离临时目录 `git clone --depth 1 --branch v0.42.0`（HEAD `b0841e8c…`，与 `UPSTREAM.md` 记录一致，`MPV_VERSION` = `0.42.0`），取 `repos/…/pulls/<n>` 的 diff，分别用 `git apply --check` 与 GNU patch 2.7.6 `--dry-run -p1`（门禁同款工具）验证。

| diff | hunk 数 | 文件 | `git apply --check` | GNU patch dry-run | offset / fuzz | 触碰 0001–0012 也改过的文件？ |
|---|---|---|---|---|---|---|
| PR #19054 | 5 | `sub/dec_sub.c` | 通过（exit 0） | 通过 | 0 / 0 | 否 |
| PR #19057 | 2 | `sub/dec_sub.c` | 通过 | 通过 | 0 / 0 | 否 |
| PR #18911 | 4 | `demux/demux_lavf.c` | 通过 | 通过 | 0 / 0 | 否 |
| PR #18991（已合并） | 3 | `sub/packer.c` | 通过 | 通过 | 0 / 0 | 否 |

- **重叠核实：** 7 个自有补丁的文件头清单里没有 `sub/`、`demux/` 下的任何文件（0006 只新增 `player/stream_bridge.c` 并改 `stream/stream_cb.c`）；这 3 个文件以及 `player/command.c`、`sub/sd_ass.c`、`options/options.c` 在 vendored 树与纯净 v0.42.0 之间 `cmp` 逐字节相同。
- **叠加实测：** 在沙箱副本里先按门禁流程复现「v0.42.0 + 7 补丁」，结果与 `native/mpv` 逐字节一致（仅多一个未跟踪的本地目录 `native/mpv/.mimosa/`）；再依次叠加 4 个 diff，全部成功、无 `.rej`。
- **顺序敏感（只在这两个都带时相关）：** 先 #19054 后 #19057，#19057 的两个 hunk 各 offset 17 行（无 fuzz）；先 #19057 后 #19054，0 offset。若两个都带，把 #19057 排在前面可避免 offset，或带完后重新生成补丁。
- **限制：** 只证明「能干净贴上」，**没有编译、没有运行**。#18911 调用 `avformat_index_get_entry`（FFmpeg API），本仓库 FFmpeg 8.1.3 是否提供未验证。

## 3. Mechanism & Cost（问题 C）

### 3.1 携带一个 `0013-*.patch` 要经过的环节（现状出处均为 VERIFIED）

| 环节 | 现状 | 带新补丁的具体代价 |
|---|---|---|
| 门禁 PATCH-DRIFT | `tools/check_patches.sh:59-81`：所有 `0*.patch` 按文件名序 GNU `patch -p1`，结果须与 `native/mpv` 逐字节一致；`native-verify.yml:7-11, 27-32` 每次 push / PR 运行 | 新补丁被 `0*.patch` 自动纳入；必须同时改动 vendored 树里的源文件；补丁文件须 LF（`.gitattributes` 为 `* -text`，现有补丁 CR 字节均为 0） |
| 六目标 CI | `native-verify.yml`：linux、macos、windows 各两个目标，加 patch-drift、sanitizers 等 | 每次都从 `native/mpv` 重编 libmpv；平台编译问题会在这里暴露 |
| sanitizers | `native-verify.yml:687-737`：ASan + UBSan 调试构建 `native/mpv` 并跑 `native/tests` | **`native/tests` 里 0 个字幕测试**（只有 render_*_smoke、video_renderer_*、stream_bridge_test）；Dart 测试只碰 `sub-delay`、`sub-visibility`、截图开关（`player_test.dart:133-149, 263`）。**字幕补丁在 sanitizer 下只会被编译，不会被执行** |
| 出货二进制 | `release.yml:15-19`：打 `v*` tag 才触发；六目标各跑 `deps.sh` → `build.sh:98`（从 `native/mpv` 编译，:100 `-Dgpl=true`）→ 打包（每包 `MANIFEST.txt` + `SHA256SUMS`）→ `gh release create` | 补丁**只有发新 tag 时**才进入用户拿到的二进制；会出现「源码已带、已发布 bundle 未带」的过渡期（当前 pin = `v0.1.10`） |
| libs pin 与 MANIFEST | `packages/mpv_kit_libs/lib/src/bundles.dart:17`：`bundleTag = 'v0.1.10'` + 6 个 sha256；`tools/pin_bundles.dart <tag>` 重新生成；`hook/build.dart:55-57` 校验 bundle 自带 MANIFEST | 新 tag 后重跑 pin，6 个哈希全变 |
| 下次上游 rebase | 先例（`UPSTREAM.md`）：0009 / 0010 在 2026-11-07 rebase 时因上游已含而删除；0001 / 0004 需逐个重落地 | **已合并**的补丁会在 rebase 时自然消失；**未合并**的要重新贴 —— 可能冲突、可能上游以另一种形式合并（需删）、可能 PR 被关闭（需删或自己接管） |
| 回滚 | — | 删补丁文件 + 还原 vendored 文件，门禁自动证明还原正确；但已发布的二进制要再发一版才收得回 |

历史先例核实（VERIFIED）：本仓库以前**没有**带过未合并的上游 PR —— 补丁 0009 回移的 4 个提交（270367e8af7e、1f7ad6d31270、b6cab8fa0cc1、5ce308b5730e）于 2026-10-11 至 10-16 已在 master，补丁 2026-10-25 才加入（`git log a2f7c0d`）；补丁 0010 于 2026-10-27 引入（`git log 4f4e49d`），而 PR #17764 早在 2026-10-15 已合并。

### 3.2 记录义务（靠人记，没有工具强制）

写死「7 个补丁」的位置：`native/patches/UPSTREAM.md`（主台账，:60 的门禁输出 `patches=7`（:210 是历史记录 `patches=8`））、`SECURITY.md:38`、`.claude/CLAUDE.md:52` 与 `:309`。`tools/check_consistency.dart`、`check_matrix.py`、`pin_bundles.dart` 都不校验补丁数。新增补丁时建议一并记入：来源 PR 号、钉住的 head SHA、原作者、取回日期、审查记录、删除条件（建议，非现状）。

### 3.3 许可证（文本为 VERIFIED，结论是基于文本的推断，不是法律意见）

- `native/mpv/Copyright`：mpv 整体默认 GPLv2+，`-Dgpl=false` 时为 LGPLv2.1+；"All new contributions must be LGPLv2.1+ licensed."
- `native/mpv/DOCS/contribute.md:40-58`："By sending your changes, you agree to license your contributions according to the requirements of this project."；"If you take 3rd party code, authorship and copyright must be properly acknowledged."；"These license statements are legally binding."
- 本仓库以 `-Dgpl=true` 出货，GPL 构建包含 LGPLv2.1+ 代码没有许可障碍；义务是**署名** —— IINA 的做法是用 `format-patch` 头保留原作者（`From: Kacper Michajłów` 等，VERIFIED）。
- AI 相关：3 个 PR 正文都带 "AI disclosure"；mpv 政策（`DOCS/contribute.md:283-308`）允许 AI 辅助，但要求披露、且提交者必须自己理解改动。

### 3.4 逐个补丁的内容观察（读 diff 所得，VERIFIED；不是完整代码审查）

- **#19057：** 在 `sub_get_lines` 加 `if (!res->num_entries) goto done;`。根因链对得上：`sub/sd_ass.c` 的 `get_lines` 用 `talloc_zero` 分配，空轨时 `entries == NULL`，再到 `dec_sub.c:628/632` 传给 `qsort`。
- **#19054：** 新增 `first_cached_pkt` 与 `free_old_pkts()`，删掉 `dec_sub.c:327` 的 `TA_FREEP`，`sub_redecode_cached_packets` 改从 `first_cached_pkt` 起重解码。改的是**每帧执行**的 `update_pkt_cache` 路径；会多保留「仍在屏幕上的包」。读后未见明显空指针路径（`cached_pkts[i]` 置空点只有 :140 与 :327），但未做完整审查、未运行。
- **#18911：** 给 `sup` 格式加 `sup_seek_preroll` 标记，对**所有** `.sup` 设 `no_cache_seeking = true`，seek 后再回退一个索引项并 `avio_seek` + `avformat_flush`。副作用面大（所有 .sup 的 seek 都不再走 mpv 缓存 seek）。**有一条非维护者质疑**（cubicibo，2026-12-03）："Every correct .SUP file has non-zero DTS values. Samples with zero DTS values are mangled"；而 #18676 与 PR 作者的样本是脚本生成、DTS = 0（`struct.pack(">II", ms * 90, 0)`）。PR 自己也写了 "Known limit"。**对真实蓝光 .sup 是否有效存疑。**
- **#18991：** `sub/packer.c` 改用 `mp_image_pool`，维护者本人提交，属现行阶梯第 2 级「已合并提交 backport」；属性能而非性正确性。

## 4. Downstream Precedents（问题 D，均为 VERIFIED 一手读取）

| 分发者 | mpv 基线 | 携带未合并上游 PR？ | 下游补丁目录 | 成文政策 |
|---|---|---|---|---|
| Homebrew（`Formula/m/mpv.rb`） | v0.42.0 tarball，sha256 与本仓库相同 | 否 | 无（"patch" 出现 0 次） | 无 |
| Flathub（`io.mpv.Mpv`） | git tag v0.42.0 @ `b0841e8c`；libass 0.17.5 | 否 | 无（7 个模块文件 "patch" 均 0 次；只替换 metainfo XML 这个打包元数据文件） | 无 |
| mpv-android | 未取证 | 否 | 无 `.patch` / `.diff`；`buildscripts/scripts/mpv.sh` 是纯 meson 构建；4 个构建脚本 "patch" 0 次 | 无 |
| zhongfly/mpv-winbuild（1031 星） | mpv master（README 称每小时检查更新） | **默认否，可选是**：手动触发 workflow 时输入 `prs`（PR 号，逗号分隔），运行时下载 PR patch 并 `git am --3way`；已合并或有冲突的 PR 被跳过；发布说明列出所带 PR（`mpv.yml:54-55, 142-146, 328-339, 594, 669`） | `patch/` 3 个全是依赖库；`patch_pr/` 只有 1 个给构建脚本加 `PATCH_COMMAND` 的元补丁（2023-08-03）；`mpv-winbuild-cmake` 18 个 `.patch` 全是依赖库，mpv 本体 0 个 | README 无补丁政策（LGPL 版仅 "use at your own risk"） |
| IINA（`iina/deps-buildscripts`） | 官方 v0.42.0 tarball + sha256（与本仓库相同）；`build-mpv.sh:44-46` 下载校验 → 解压 → `apply_patches` | 现存 4 个补丁对应 PR **全部已合并**（#18767、#18788、#18790、#18818；合并于 2026-11-07 与 11-14；均不在 v0.42.0 内）。**唯一例外**：`18818-*.patch`（1 行，+1/−1，macOS 构建修复）按提交作者时间 2026-11-12 02:39 加入，当时 PR 才创建 2 小时，11-14 才合并 | `patches/mpv/`，按 PR 号命名，`format-patch` 保留原作者 | readme 无补丁政策文字 |

补充（media-kit）：`libmpv-darwin-build` 的 `patches/` 有 3 个 mpv 自有平台补丁（audiounit 共享会话、objc 编译、移除 libass）+ 6 个 ffmpeg / ltmain 补丁；`libmpv-android-video-build` 有 `patches/mpv/mpv_lavc_set_java_vm.patch`；`libmpv-win32-video-cmake` 18 个依赖补丁、mpv 本体 0 个。未见以上游 PR 形式回移的迹象（所用 mpv 版本未取证）。

**小结：** 被调查的 6 家里，没有一家「默认携带未合并 PR」。最接近本仓库处境的先例是 IINA：同基线、同补丁机制，带的是**已合并**提交的 backport（即 #18991 那一级）。

## 5. Dart Workarounds（问题 E）

机制链（VERIFIED，读源码）：运行期改 HARD 类选项 → `player/command.c:8455-8467`（`mp_option_run_callback`）→ 对每个当前字幕轨 `sub_control(SD_CTRL_UPDATE_OPTS)` → `sub/sd_ass.c:1101-1106`（`clear_once = true; reset(sd)` → `:1007-1014` `ass_flush_events`；`:293-300` 释放整条 ASS 轨；`:248` 重建空轨）→ 回到 `command.c:8460-8462` 调 `sub_redecode_cached_packets`（`dec_sub.c:409-418`）只从 `cached_pkt_pos` 起重解码，而更早的重叠包已在 `dec_sub.c:325-330` 释放。

HARD 项完整清单（VERIFIED）：`sub-ass` :318、`embeddedfonts` :332、`sub-ass-style-overrides` :333-334、`sub-ass-styles` :335-336、`sub-lavc-o` :352、`sub-ass-override` :390-396、`secondary-sub-ass-override` :397-403。SRT 走同一条路（转换器保留但 ASS 轨被重建；#19050 称 SRT 同样受影响，CLAIMED）。

| 缺陷 | 规避做法 | 成立条件 | 残留风险 | 用户体验代价 | 现有 API 落点 |
|---|---|---|---|---|---|
| #19022 / #19050 | (a) 只写发生变化的 HARD 项；(b) HARD 项尽量在 `loadfile` 前写；(c) 暂停态改 HARD 后对当前位置做一次 `absolute+exact` seek「轻推」 | (a) `options/m_config_core.c:802` 值未变不算 changed；(b) 加载前没有当前字幕轨，回调空转（`command.c:8456-8458`），issue 作者称加载前设置不触发（CLAIMED）；(c) seek 后 MKV 默认 `subtitle-preroll=index`、回看 10 秒（无索引 1 秒）会重新解码之前的重叠事件（`demux/demux_mkv.c:257-273`）；`mp_seek`（`player/playloop.c:293`）对「同位置」不做短路，是一次真实 seek | **轻推是否真能恢复：CLAIMED**（来自 #19022 作者步骤，本仓库未复现）。播放中改样式：轻推带来一次可见的 seek 停顿，不轻推则已开始的行要到下一条才回来；非 MKV 容器 / 外挂文件的 preroll 行为未核实；开始时间早于 preroll 窗口的长事件仍可能缺失 | 每次运行期改样式 = 一次 seek（重解码当前帧、字幕重绘）；网络源可能触发重新请求（UNVERIFIED） | `player.dart:893` `seek(to, exact: true)`；`core/mpv.dart:804` `setPropertyAsync`；`options.dart:4884` `subAssOverride` |
| #18676 | 文档标注 + 提供「seek 后 `sub-reload`」的便捷路径 | 上游报告者称 seek 后 `sub-reload` 可恢复（CLAIMED，#18676 表格最后一行）；`sub-reload` 只对外挂轨有效（`command.c:6841`），不带参数时作用于当前主字幕轨（`loadfile.c:915-919`） | `sub-reload` 自带 #16580 的副作用；对真实蓝光 .sup 是否同样可恢复未核实 | 用户要手动点一次「重载字幕」；轨 id 会变 | `catalog.dart:804` 只有目录条目，无封装方法 |
| #16580 | `reloadSubtitle()` 先记下「它是主轨还是次轨、另一轨是谁」，重载后把 `sid` / `secondary-sid` 设回去，并向调用方回报新 id | 重载后新轨必然成为主轨（`command.c:6871`）；随后先 `set sid <旧主轨>`（此时新轨被取消选中）再 `set secondary-sid <新轨>` 可恢复（`loadfile.c:800-893`）—— **源码推断，未运行** | 两次额外切轨 = 两次字幕解码器重建；窗口期内主字幕短暂变成重载的那条；新 tid 的编号规律未核实 | 双字幕本就推迟到 Future（`PROJECT.md:18`）；v0.1.11 只需保证「重载主轨后回报新 sid」 | — |
| #19053 | 不暴露、不观察、不读取 `sub-lines` | 属性只在被观察 / 读取时才求值（`command.c:3566-3606`）；mpv_kit 自身不设置 `term-status-msg`（生成表之外 0 处） | App 若自己观察 `sub-lines` 仍会触发；libmpv 下 `terminal` / `term-status-msg` 是否会展开未核实 | 无（`sub-lines` 已裁定不纳入） | `catalog.dart:474` 仅目录条目 |

## 6. Comparison Table（问题 F）

| 策略 | 修复彻底度 | 风险 | 维护成本 | 时间成本 | 与既有规矩的冲突 | 对出货二进制 | 可逆性 | 何时适用（条件建议） |
|---|---|---|---|---|---|---|---|---|
| ① 严格阶梯（现状） | 中：根因修复只来自已合并提交；未合并的靠 Dart 规避，只保护走 mpv_kit API 的调用，且规避有前提（MKV preroll、真实 seek） | 低到中：不引入未经上游审查的代码；规避手段自带副作用 | 低：无额外补丁，下次 rebase 无额外工作；规避代码要自带测试并在上游修好后清理 | 低到中：Dart 代码 + 测试 | 无（就是现行规矩） | 无变化（若 backport #18991 则六目标重编） | 高：删 Dart 代码即可 | 若最看重「出货二进制 = 官方源码 + 自有补丁」的可解释性 |
| ② 预授权携带未合并 PR（加硬门） | 高：#19054 / #19057 是根因修复，所有调用路径（含 App 直接用 libmpv）都受益 | 中到高：上游未审、CI 未跑、AI 生成；本仓库成为唯一审查者；#18911 另有第三方质疑且改变所有 .sup 的 seek 行为 | 中：逐个跟踪 PR 状态（合并 / 关闭 / 改写）；每次 rebase 逐个重落地；文档计数 4 处要改 | 高：代码审查 + 回归测试 + PATCH-DRIFT + 六目标 CI + 发版 + pin | **有**：需改写 `PROJECT.md:78` 与 `:32`（「未合并 PR 必须停下问」改为「满足硬门时可携带」） | 六目标全部变化，需新 tag + pin | 中到高：删补丁 + 还原 vendored 树，门禁自动验证；已发布二进制要再发一版才收回 | 若愿意把「补丁小、有测试、能追责」写成规则并长期执行；建议逐个 PR 勾选，而非整类放行 |
| ③ 一律不打补丁（只 Dart 规避 + 文档） | 低到中：#19053 可彻底规避；#19022 / #16580 / #18676 只是绕开 | 低 | 低 | 低 | 无 | 无变化 | 高 | 若 v0.1.11 不想承担任何二进制变化，且接受「已知问题」写进文档 |
| ④ 等上游正式版后再升级 | 取决于 PR 是否先合并：目前 0 / 3 合并，#16580 连 PR 都没有；master 上相关文件与 v0.42.0 相同 | 中：整棵树升级 = 全量 rebase（上次 0.42.0 rebase 涉及补丁重写，见 `UPSTREAM.md`） | 高：每次升级集中爆发 | 高且不可控：日期取决于上游（历史间隔 148–319 天） | 无 | 全部变化 | 中：回退到旧 tag | 若这些问题对用户不痛，可以先记进已知问题，下次升级顺带解决 |
| ⑤ 自己写等价修复、以本仓库名义向上游提 PR，同时作为自有补丁携带 | 高 | 中到高：同样无人审查；上游若以不同形式合并，rebase 时要丢弃或重写；先例 RFC #18258 当天被维护者关闭（署名 / 流程问题） | 高：同时维护上游 PR 与本地补丁 | 最高 | 字面不冲突（不是回移他人未合并 PR），实质与②相同 | 全部变化 | 中到高 | 若某个缺陷**没有**现成 PR（如 #16580），且愿意走上游流程；对已有 PR 的 #19054 / #19057，更省力的是去评审 / 补测试推动上游合并，而不是再提一个 |
| ⑥ 把触发缺陷的入口从 API 面移除 | 仅对 #19053 彻底（已裁定不暴露）；其余是回避不是修复；#18676 无法移除（seek 是核心入口） | 低 | 低 | 低 | **有**：与 v0.1.11 已纳入的 `sub-reload`（`PROJECT.md:18`）和 `sub-ass-override` 档位（`:20`）冲突 | 无变化 | 高 | 若只针对 #19053 单独适用；对 #19022 意味着样式只能启动前设置，功能缩水明显 |

**② 可加的硬门（供讨论勾选，均未实现）：**

1. 只收「**本仓库已复现**」的缺陷（与 SUBI 的「命中才修」一致）。
2. diff 规模上限：例如 1 个文件、增删合计不超过约 30 行、不新增文件、不改 `meson.build`、公共头文件与导出符号。按此尺子：#19057（3 行）、#18911（16 行）、#18991（21 行）、#19054（21 行）都在线内。
3. 书面审查记录：谁读的、结论、残留疑问（因为上游没审过）。
4. 回归测试：不带补丁时测试必须失败、带上必须通过 —— 没有这一条，「CI 全绿」不算证据（见 3.1）。
5. PATCH-DRIFT + 六目标 + sanitizers 全绿。
6. 把 PR 的 head SHA 钉进 `UPSTREAM.md`；PR 关闭或 head 变化时让 CI **变红强制重审**。比「自动删除」更稳妥：自动删除等于修复悄悄消失，没人会知道。
7. 同时携带的未合并补丁数量上限（例如不超过 3 个），把 rebase 成本封顶。
8. 每次上游发版 / rebase 时逐个复审。
9. 署名：`format-patch` 保留原作者，并在 `NOTICE` / `UPSTREAM.md` 记录来源。

**逐候选的适配参考（不是决定）：**

| 候选 | 规模 | 上游成熟度 | 规避可行性 | 备注 |
|---|---|---|---|---|
| #19053 → PR #19057 | +3 / −0，1 文件 2 hunk | 1 天，零审查，CI 未跑 | 高：不暴露 `sub-lines`（已裁定） | 报告者称无 UBSan 时无可见影响（CLAIMED）；价值与风险都最低 |
| #19022 / #19050 → PR #19054 | +19 / −2，1 文件 5 hunk | 1 天，零审查，CI 未跑 | 中：Dart 三招，有前提与副作用 | 根因修复，但改的是每帧执行的路径 |
| #18676 → PR #18911 | +16 / −0，1 文件 4 hunk | 1 个月，零维护者回应，CI 未跑，1 条技术质疑 | 中：`sub-reload` 恢复（CLAIMED） | 改变所有 .sup 的 seek 行为；对真实 .sup 是否有效存疑 —— 在这几个候选里，它的证据最弱、影响面最大 |
| #16580 | 无 PR，issue 约 17 个月无维护者回应 | — | 高：重载后重读 / 恢复 `sid`；不暴露次轨重载 | 只能靠 Dart 规避或策略⑤ |
| #18991（已合并） | +7 / −14，1 文件 3 hunk | 维护者本人提交，2026-12-14 已合并 | 不需要 | 现行阶梯第 2 级，直接适用 |

## 7. Open Questions for the User

1. **规矩改不改**：`PROJECT.md:78`「不 backport 未合并上游 PR」与 `:32`「未合并 PR 必须停下问」，是保持逐例询问，还是改成「满足硬门时可携带」？
2. **硬门取哪几条**（上节 1–9）：尤其是 diff 上限的数值、是否要求先在本仓库复现、选「CI 变红强制重审」还是「自动删除」。
3. **四个候选各走哪条路**：请逐个勾选（参考上面的适配表）。#18911 是否先放一放？
4. **过渡期是否可接受**：源码带补丁、已发布 bundle 暂未带；v0.1.11 是否愿意为字幕修复承担六目标重编 + pin 更新？
5. **谁来审查**：上游没人审过，本仓库这边由谁（本人，或 AI 审查后本人确认）对补丁正确性签字？
6. **Dart 规避的副作用**：暂停态「同位置 exact seek」对网络源的影响需要实测后再定；播放中改样式的停顿是否可接受？
7. **是否为字幕路径补回归测试**：无论选哪条策略，目前都是空白。
8. **#18676 是否先复现**：并决定是否把 `sub-reload` 作为官方规避（它本身带 #16580 的副作用）。

## 8. UNVERIFIED 清单

1. 四个候选缺陷均**未在本仓库运行期复现**，全部是源码级「同构、可能受影响」判断，依赖上游报告。
2. 「同位置 exact seek 轻推可恢复重叠事件」的运行期效果与副作用（网络源 I/O、停顿、非 MKV 容器的 preroll 行为）。MKV 默认回看窗口为源码级 VERIFIED。
3. 「写相同值不触发重建」的完整调用链：`m_config_core.c:802` 的 changed 判定是 VERIFIED，到回调分发的一步是推断。
4. #18676「seek 后 `sub-reload` 可恢复」是上游报告者陈述（CLAIMED）；PR #18911 对真实蓝光 .sup（非零 DTS）是否有效，存在第三方质疑，未实测。
5. #19053 在六目标上的实际后果（报告者称不加 UBSan 时无可见影响，CLAIMED）。
6. PR #18911 旧 head 的 workflow run「`failure` 且 0 个 job」的成因（推断为等待批准 30 天后过期）。
7. 「首次贡献者需维护者批准才跑 CI」由 `action_required` 状态推断，仓库设置未直接读取。
8. zhongfly 默认自动构建的触发方式（README 称每小时检查；其 workflow 文件中未找到 schedule 触发）。
9. media-kit 各构建仓库所用的 mpv 版本。
10. IINA 是否在别处（PR 模板、内部文档）有成文补丁政策；`18818-*.patch` 的实际推送时间（只有提交作者时间）。
11. #18911 所用的 `avformat_index_get_entry` 在本仓库 FFmpeg 8.1.3 中是否可用。
12. 携带 #19054 后的内存 / 性能影响（多保留可见包）未实测。
13. libmpv 下 `terminal` / `term-status-msg` 是否会展开 `sub-lines`。
14. `sub-reload` 后新 tid 的编号规律（推断为追加编号）。
15. mpv 下一个正式版的日期（只陈述了历史间隔）。
16. 许可证「可合法移植」是基于文本的推断，不是法律意见。
17. PR #18991 的两个失败检查（macOS Intel 任务）与补丁本身是否有关。
18. 本报告的补丁观察（3.4）不是完整代码审查；四个 diff 只做了「能否贴上」的验证，未编译、未运行。

## 9. Sources

**上游（GitHub API，2026-12-27）**

- PR：https://github.com/mpv-player/mpv/pull/19054 、/19057 、/18911 、/18991 （`pulls/<n>`、`pulls/<n>/files`、`/commits`、`/comments`、`/reviews`、`issues/<n>/timeline`、`commits/<sha>/check-runs`、`actions/runs?head_sha=`）
- Issue：https://github.com/mpv-player/mpv/issues/19022 、/19050 、/16580 、/18676 、/19053
- Releases / compare：`repos/mpv-player/mpv/releases`、`compare/v0.42.0...master`（领先 306）、`compare/v0.42.0...<merge_sha>`
- 历史先例：PR #17764（2026-10-15 合并，本仓库补丁 0010 于 2026-10-27 引入，`git log 4f4e49d`）；RFC #18258（2026-07-13 当天由维护者关闭）

**下游**

- `zhongfly/mpv-winbuild`（`README.md`、`.github/workflows/mpv.yml`、`patch_pr/` 及其提交历史）、`zhongfly/mpv-winbuild-cmake`（`packages/mpv.cmake`、补丁清单）
- `iina/deps-buildscripts`（`readme.md`、`build.sh`、`buildscripts/build-mpv.sh`、`versions.env:100-102`、`patches/mpv/` 及其提交历史）
- `Homebrew/homebrew-core` `Formula/m/mpv.rb`；`flathub/io.mpv.Mpv` `modules/*.yaml`
- `mpv-android/mpv-android` `buildscripts/`；`media-kit/libmpv-darwin-build`、`libmpv-android-video-build`、`libmpv-win32-video-cmake`

**本仓库**

- `tools/check_patches.sh`、`native/patches/UPSTREAM.md`、`.planning/PROJECT.md:18, 20, 32, 78`
- `.github/workflows/native-verify.yml`、`release.yml`、`native/build/build.sh:98, 100`
- `packages/mpv_kit_libs/lib/src/bundles.dart:17`、`hook/build.dart`、`SECURITY.md:38`、`.claude/CLAUDE.md:52, 309`
- 源码行号见第 5 节；`native/mpv/Copyright`、`DOCS/contribute.md:40-58, 283-308`

**本轮隔离取证目录（均在 git 忽略的 `D:\mpv_kit\.planning\tmp\v0111-pre\adv-ladder\` 下，可删）**

- `r-clone-20261227-184305\mpv`：纯净 v0.42.0 浅克隆
- `r-diffs-20261227-184327\pr-{19054,19057,18911,18991}.diff`
- `r-work-20261227-184435`、`r-work2-20264527-184501`、`r-work3-20261227-184519`：沙箱副本（门禁复现 + 叠加实验）
- `r-master-20261227-185530\master__*`：master 上 4 个文件的当日副本

**复现要点（只读）**

```bash
git -c core.autocrlf=false clone --depth 1 --branch v0.42.0 https://github.com/mpv-player/mpv <空目录>
gh api repos/mpv-player/mpv/pulls/19054 -H "Accept: application/vnd.github.v3.diff" > pr-19054.diff
git -C <克隆目录> apply --check --verbose pr-19054.diff
patch --dry-run --no-backup-if-mismatch -p1 -d <克隆目录> < pr-19054.diff
```

## 附录：给非技术用户的三条最重要事实

1. **这些修复目前谁都没背书。** 三个 PR 都是外部贡献者提的（两个才提了一天，一个提了一个月），mpv 维护者一条评论都没留，自动测试一次都没获准运行；而且 mpv 开发版（master）里这几处代码与 v0.42.0 完全相同。所以等官方新版本并不会自动解决问题：只有这些 PR 先被接受，下一个版本才会带上修复；#16580 则连一个修复 PR 都没有。
2. **贴上去很容易，证明它是对的很难。** 四个补丁都能干净地贴到本仓库的 mpv 上，改动都很小，也不碰现有补丁；但本仓库的自动测试里没有任何一条会真正跑到「字幕显示」这条路径，所以「测试全绿」不等于「补丁修对了」—— 要带，就得先有人读代码、先补一条能暴露问题的测试。
3. **同行里没有「默认带未合并补丁」的先例。** Homebrew、Flathub、mpv-android 完全不带补丁；zhongfly 默认不带、只在有人手动填 PR 号时临时带；和本仓库最像的 IINA 带的也都是 mpv 已经正式收下的修复。本仓库过去两次带上游修复（0009、0010），同样都是在上游合并之后。
