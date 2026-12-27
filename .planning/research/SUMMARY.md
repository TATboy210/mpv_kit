# mpv_kit v0.1.11 研究综合（Research Summary）

本文件取代 v0.1.10 时期的旧版 SUMMARY.md（日期 2026-12-12）：旧版对应已交付的 v0.1.10 milestone（Phase 31–36，shipped 2026-12-19），其阶段建议、用户裁定与结论不再作为 v0.1.11 路线图的输入。本版综合 2026-12-27 四路并行研究（STACK / FEATURES / ARCHITECTURE / PITFALLS）与编排者在研究员返回后亲读一手来源核实的 8 条事实；阶段号从 **Phase 37** 起接续。四份研究文件与 `<orchestrator_verified_facts>` 冲突之处以核实事实为准，并在「跨研究文件的分歧与修正」中显式列出。

**Project:** mpv_kit —— libmpv 的 Dart/Flutter 绑定工程（`mpv_kit` 纯 Dart FFI + 高层 `Player`、`mpv_kit_video` 零拷贝纹理渲染插件、`mpv_kit_libs` libmpv 分发）
**Domain:** 已发布的 Flutter 桌面 libmpv 插件的增量里程碑：字幕薄拼接 API（纯 Dart 层）+ 社区问题根治 + 内存硬门 + 发布；非 greenfield，现有栈已验证
**Researched:** 2026-12-27（STACK / FEATURES / ARCHITECTURE / PITFALLS 四路并行，加 PROJECT.md 的 v0.1.11 目标与约束）
**Confidence:** MEDIUM —— 源码级结论强且有编排者核实兜底，但**零真机运行**、MEM 形势未测、多项范围与保护面事项尚待用户裁定

**证据标注（沿用四份文件的原标注）：** **VERIFIED** = 研究员本轮直接读到一手来源（vendored mpv 0.42.0、libass 0.17.5 tag、仓库 Dart、pana 源码 tag 0.23.19、GitHub REST API、pub.dev 实时页面；STACK 细分为 VERIFIED-亲读 / VERIFIED-源码图，FEATURES 另有 VERIFIED(输入) = 编排者预研文档）；**CLAIMED** = 第三方转述（issue / PR 标题、搜索摘要）或由已核实事实推断；**UNVERIFIED** = 未确认，须阶段内实测；**继承** = 来自预研文档 / PROJECT.md；**编排者实测** = 编排者在既往 milestone 实测；**编排者核实** = 编排者在研究员返回后亲读一手来源核实（本文件的事实基线）。**VERIFIED 只表示「读到了」**：本轮全部结论都是源码级，没有任何一项在真实 bundle 上运行验证（唯一的本地执行是不写文件的 `dart format --output=none`）。

**用户裁定基线（PROJECT.md，2026-12-27，优先于本文件任何相反表述）：** PotPlayer 净室边界 = 仅可观测行为面，REA 不用于任何 PotPlayer 二进制；API 厚度 = 薄拼接 + 一个零逻辑 `SubtitleStyle`，其余走已有 `MpvOptions`；250MB 口径 = 字幕开启硬门（Working Set + Private Bytes 双指标），超预算只调 mpv 原生选项；构建配方不改（`native/build/deps.sh` + `build.sh`；jsre 与 SRV3 不可用，文档标注即可）；pub 分数 = 诚实上限（不加 Android / iOS 空壳）；范围排除 Tier 3（在线搜索 / 翻译 / Whisper）与字幕浏览器 / 编辑器 / TTS / 合并字幕；保护面（`RenderBackend` 生命周期 + 平台原生图形后端 + golden）只读、公共 API 只增不破；不可逆链（tag → Release → pin → pub.dev）启动前停下要用户 go，任何失败立即停。据此本文件**不推荐**新增 Dart / 原生依赖、改动 `native/build/*`、在渲染后端新增代码；凡触碰保护面的建议一律标注「需用户明确授权」。

## Executive Summary

mpv_kit v0.1.11 是在一个已发布、受保护面约束的 Flutter 桌面 libmpv 插件上做的**加法型**里程碑，不是新领域。被调查的播放器与引擎（mpv 系、IINA、VLC、MPC-HC、PotPlayer）无一例外把字幕的解析、排版、光栅化与合成全部留在引擎内部，对外只暴露选项 / 命令 / 属性三条通道；在线搜索、翻译、Whisper、字幕编辑器则一律放在引擎之外（FEATURES；跨播放器形态为 VERIFIED(输入)，MPC-HC 一列为 CLAIMED）。研究最一致的结论是 **运行时零新增依赖**（STACK，VERIFIED）：每项目标能力都由冻结 bundle 内的 mpv 0.42.0 + libass 0.17.5 + FFmpeg 8.1.3 + uchardet 0.0.8 提供，并经既有 `MpvOptions` / `commandAsync` / `observeProperty → Player._bind` 可达。Dart 侧只有四类改动：`_bind` 追加观察与状态字段、命令薄包装、`MpvTrack` 补四个字段（含 `mainSelection`）、一个零逻辑 `SubtitleStyle`；`mpv_kit_video` 与 `native/` 零改动（ARCHITECTURE (d)：字幕在 libmpv 内合成为帧之后才到达 `RenderBackend`，VERIFIED）。

建议顺序 **ROUT → SUBI → SUBT → SUBS → SUBY → MEM → REL**（CLEAN 是否单列待裁定），基线阶段号 Phase 37–43。SUBI 排第二，因为三项验证结论直接塑造后续阶段：mpv#19022（重建字幕轨的硬更新选项丢同屏重叠事件，代码同构、受影响）决定 `SubtitleStyle` 的应用顺序；#16580（`sub-reload` 把主字幕切走、`secondary-sid` 变 no）决定 `reloadSubtitle` 的守卫；#19053（空轨读 `sub-lines` 的 `qsort(NULL, 0)`）决定全量清单 getter 能否做。编排者核实的几条事实改变了 API 形态：`sub-lines` 是**整轨**而非前瞻窗口、且挂在 `MPV_EVENT_TICK` 的属性更新名单上，所以无论 #19053 是否真崩都**只能做按需 getter、永不绑定**；主、次字幕轨的 `selected` 同为 true，必须补 `track-list` 的 `main-selection` 才能区分主次；libass 的 `ass_prune_events` 会真删已播事件，启用 MEM 主旋钮 `sub-ass-prune-delay` 后清单退化为尾段，字幕清单与 250 MiB 调优因此互相耦合；pana 平台分是 0 / 10 / 20 三档、与平台数量无关，mpv_kit_video 的 10/20 源于 macOS 插件没有 SwiftPM，唯一杠杆是 macOS SwiftPM（触碰 macOS 原生构建布局，需用户授权）。

风险集中在四处。第一，250 MiB 硬门余量只有 1.8–5.5 MiB（无字幕基线 244.5–248.2 MiB），而 libass 默认缓存上限、双字幕的第二个 renderer、字体 provider 地板都从未测量——研究判断「大概率旋钮救不回来」但没有任何实测，因此 MEM 必须先测地板、再调旋钮，旋钮带不可接受的可见副作用时停下交用户裁定，不得自行放宽口径。第二，运行期改硬更新选项会丢字幕（#19022 / #19050），上游修复 PR 未合并、携带即无先例，需要预先约定命中时的处理阶梯（Dart 规避 → 已合并提交 backport → 未合并 PR 要用户 go → libass 层只旋钮）。第三，`sub-add` / `sub-reload` / `rescan-external-files` 都带隐式选择副作用且 `sub-add` 不返回轨道 id，包装层必须恢复两条选择并恒传 `keep-selection`。第四，发布链不可逆，且找回 pana 格式分的 `dart format` 会触碰保护面内两个文件：**需求定稿前有 A–H 八项（加研究补充的 I–J 两项）必须先问用户**，见「待用户裁定的关键技术细节」。

## Key Findings

### Recommended Stack

依赖面与 v0.1.10 完全相同；`pubspec.yaml` 预期只改三包版本号（0.1.10 → 0.1.11）、description 缩到 60–180 字符、`mpv_kit_video` 的两条依赖下界，**零新增条目**（STACK）。要定的不是「加什么包」，而是能力 → 原语的落点与几条运行期约束。

**Core technologies:**
- 自带 libmpv（`mpv_kit_libs` 分发，vendored `native/mpv`，0.42.0 / client API 2.6）: 全部字幕原语的提供方（选项 / 命令 / 属性、外挂发现、二级字幕、时间线属性） — 进程内已有、六目标已验证；0.42.0 就是上游最新 release（VERIFIED）。
- libass 0.17.5: 唯一的文本字幕渲染器（mpv 无替代路径），连同配方内的 harfbuzz 14.6.0 / freetype 2.14.3 / fribidi 1.0.17 — 满足 `sub-ass-prune-delay` 所需的 ≥ 0x01703010；同为上游最新 release，但 master 领先 65 个未发布提交（DirectWrite 引用泄漏、模糊 scratch 复用、shaper 堆溢出等修复）→ **只作决策点**，升级 = 改 `deps.sh` pin = 需用户重新裁定。
- FFmpeg 8.1.3（LGPL）: 文本字幕 demux + 解码为 ASS 事件、位图字幕解码、iconv 码表转换 — 字幕面不存在任何「仅 FFmpeg 9 才有」的能力（VERIFIED）；FFmpeg 9.0 反有 ASS 回归（mpv#18532 / #18856，本 bundle 不受影响）。
- uchardet 0.0.8 + iconv（配方已 `-Duchardet=enabled -Diconv=enabled`）: `sub-codepage=auto` 的编码探测 — Windows 上 iconv 来源与码表覆盖 UNVERIFIED。
- Dart ^3.10.0 / Flutter >=3.38.0（既有 FFI 绑定层）: 薄拼接 API 的载体 — 生成的 `MpvOptions` 已含约 90 个字幕相关常量，`mpvCommands` / `mpvProperties` 已列全部所需命令与属性，生成文件零改动。
- 既有 `package:ffi` ^2.2.0 / `package:meta` ^1.19.0 / `package:crypto` ^3.0.8 / `code_assets` ^2.2.0 / `hooks` ^2.2.0: 现有 FFI、`@immutable`、sha256 校验、构建钩子 — 本 milestone 零新增；任何新条目都应视为违反裁定，回到用户处。

**冻结配方造成的缺口（文档标注，不改配方）：** `sub-filter-jsre`（`-Djavascript=disabled`，全平台不可用）；Windows 无 `sub-filter-regex`（`posix = not win32`）——**选项仍被接受但静默无效**，API 不得把「设置成功」当「生效」；SRV3 / YouTube 字幕（`-Dsubrandr=disabled`）；Lua 便利层（轨循环、次优语言选择全由 Dart 薄 API 承担）；libunibreak 断行库（回退行为 UNVERIFIED）。SDH 过滤（`sub-filter-sdh` / `-harder` / `-enclosures`）无构建依赖，六目标可用。

**关键版本与评分约束：**
- mpv 0.42.0 之后 master 有 305 个提交，`sub/` 下的后续改动主要落在 `native/mpv/sub/packer.c`（该文件 0.42.0 已含；未含的是 #18991 镜像池化**改动**——已合并上游，现役 7 个补丁均不触及此文件）；SUBI 关心的 #19054 / #19057 / #19043 / #19009 / #18990 截至 2026-12-26 全部 open（VERIFIED）。
- `mpv_kit_video` 依赖下界：`mpv_kit` 现声明 `^0.1.2`，而 Anime4K API 自 0.1.8、`ThumbnailEngine` 自 0.1.10 → 至少 `^0.1.10`；若 0.1.11 的 example 用到新字幕 API 则 `^0.1.11`，以 `flutter pub downgrade && flutter analyze` 实测为准，且 mpv_kit 必须先于 mpv_kit_video 发布。`mpv_kit_libs`：`mpv_kit_video/lib` 对其零 import，下界由 bundle pin 决定而非 API → REL 阶段裁定。
- pana 评分模型 160 分（conventions 30 / documentation 20 / platform 20 / static analysis 50 / dependencies 40；实时页面仍是该口径，帮助页已改写为六类，发布当日复核）。static analysis 是阶梯函数：无错误 30 → 无警告 40 → **无 lint 且无格式问题** 50。

**REL 工具链（SDK 自带或全局工具，不进 pubspec）：** `dart format --output=none --set-exit-if-changed .`（仓库目前**没有任何** Dart 格式门禁）；`flutter pub downgrade` + `flutter analyze`；pana（`dart pub global run pana <目录副本>`，pana 会修改被分析目录，须先拷贝）；`gh` CLI（经 `https_proxy=http://127.0.0.1:7897`）；`.claude/skills/`（项目内 skill 目录，已有 4 个先例）。

**明确不用（STACK）：** Dart 字幕解析包（`subtitle` 等）与 Dart 编码转换 / 探测包、MuJS / `sub-filter-jsre`、Windows 上的 `sub-filter-regex`、自绘字幕渲染器（`TextPainter` / `CustomPainter` 叠加层）、0.42.0 不存在的原语（`sub-overlay`、`sub-paths`、属性 `sub-codecs`、公开事件 `TRACK_SWITCHED` / `TRACKS_CHANGED`、`sub-add` 的 `memory` 标志、写 `sub-text`）、4 个已替换的旧选项名（`sub-ass-force-style` 等，是活的 `OPT_REPLACED` 别名）、播放中高频写硬更新选项、为「顺手修」升级 libass / harfbuzz / FFmpeg、为分数添加 Android / iOS 声明。

### Expected Features

PotPlayer 行为清单共 **74 项**（PP-S-01..74；编排者核实 6），Tier 1 = 排名表的 27 项加 PP-S-19（正文 direct、未入排名表）。Tier 1 的 27 项**没有任何一项受 Windows 构建限制**，全部映射到 mpv 原语（FEATURES 对照表 28 行）。

**Must have（table stakes + v0.1.11 交付，按 REQ 组）：**
- **SUBT** — `MpvTrack` 补 `forced` / `image` / `externalFilename` / `mainSelection`（P1，所有字幕 UI、二级字幕、重载的前置）；`addSubtitle(url, {select, title, lang, flags, cached})` 只增命名参数（含 `memory://` 内存字幕，App 侧翻译 / Whisper 的唯一写入接入点）；`removeSubtitle` / `reloadSubtitle([id])` / `rescanExternalFiles({keepSelection})`（有加必有减）；二级字幕 `secondarySubtitleTrack` + `selectSecondarySubtitleTrack(int?)` + delay / pos / scale / visibility 绑定（主字幕的 `sub-pos` / `sub-scale` 绑定同样缺失，一并补）。
- **SUBS（待裁定 B）** — S1 延迟 ± / 复位 / 直接输入（`subtitleDelay` 已有，新增 `secondary-sub-delay` 绑定）；S3 逐条导航 `seekToSubtitle` / `stepSubtitle`（`sub-seek` / `sub-step`，PP-S-53）；S5 文本输出（`subtitleText` 已有，仅文档 + `sub-text/ass` 按需 getter）。S4 时间线（`subtitleStart` / `subtitleEnd` + `getSubtitleLines()`）与 S2 `subtitleSpeed` 待裁定 A。
- **SUBY** — 唯一的零逻辑 `SubtitleStyle`（字段 → `sub-*` 选项，PP-S-34 / 35 / 36 / 40）；`sub-ass-override` 档位枚举（mpv 五档 no / yes / scale / force / strip ↔ PotPlayer 四档，PP-S-37）；启动期类型化配置 `sub-auto` / `sub-file-paths` / `slang` / `subs-fallback` / `sub-codepage`（PP-S-13 / 14 / 18，形态待裁定 C）；SDH 过滤配方（PP-S-33）；regex 仅非 Windows。
- **SUBI** — 7 项社区问题逐项「先验证、命中才修」：mpv#19022、#16580、#18676、#19053、#15172、HDR 叠加色域、libass 0.17.5 模糊临时内存。
- **MEM** — 1080p + SRT、1080p + ASS 两场景 Working Set 与 Private Bytes 均 < 250 MiB；PGS 增量单独记录；只用原生旋钮。
- **REL** — 三包 0.1.11 + pub 页面：描述 ≤ 180 字符、各加 example、`dart format`、下界改真实最低版 → mpv_kit / mpv_kit_libs 160、mpv_kit_video 诚实 150（均以裁定 D / E 为前提）。
- **ROUT / CLEAN** — ROUT：项目内任务路由 Skill，首阶段首个任务；CLEAN：研究的两个候选前提均被证伪，建议降级（待裁定 F）。

**Table stakes（用户对「libmpv 后端字幕功能」的默认预期，缺了会被当成残缺）：** 轨道枚举与选择（含语言 / 标题 / forced / 位图标记）、加载 / 追加外挂字幕、移除外挂字幕、显示 / 隐藏、同步延迟 ± / 复位、基础样式、当前字幕文本（供 UI、复制、翻译接入）、同名自动加载 + 语言优先、非 UTF-8 编码（中文市场硬需求）。

**Should have (competitive):**
- 双字幕（任意轨作次字幕，独立 delay / pos / scale / visibility） — 被调查对象里只有 mpv 系与 IINA 有，Flutter 包全无；位图轨作次字幕固定位置且与主字幕重叠，文档写明「双字幕只有文本轨可靠」。
- `memory://` 内存字幕 — 翻译 / Whisper / 网络取回的字幕直接喂引擎，零临时文件、零解析；载荷上限与探测行为待实测。
- 逐条导航 `sub-seek` / `sub-step` — 语言学习的「跳到下一句 / 上一句」。
- 字幕时间线 `sub-lines`（复杂度 HIGH、优先级 P2）与当前事件边界 `sub-start` / `sub-end` — 前者只能显式 getter，纳入与否待裁定 A；后者通知挂 TICK。
- ASS 样式覆盖档位（含「只覆盖字体名」= force + `sub-ass-style-overrides` 仅 FontName）、SDH 过滤、位图字幕原生渲染与缩放选项、编码自动识别 + 强制覆盖 — 全部是 mpv 原生能力的薄包装。

**Defer:**
- v1.x（验证后加）: 时间线 S4（若 v0.1.11 不纳入）、`subtitleSpeed` 状态绑定、循环便捷 `nextSubtitleTrack` / `nextSecondarySubtitleTrack`、运行期切换 `sub-ass-override` 的守卫（触发：#19022 命中）、自动重载（App 侧文件监视 + `reloadSubtitle()` 配方）。
- v2+ / 不做: Tier 2 的 Dart 侧选择逻辑助手（外挂优先、`&&` 语言表达式——属「造码」）；jsre 与 SRV3；Tier 3 全部；ab-loop 助手。
- **必须从交付面剔除的 Tier 1 子部分**（mpv 无对应能力，承诺即做不到）: 自动监视字幕文件变化（PP-S-04b）、「只在两条之间循环」（PP-S-22）、按文件编码对话框 UI（PP-S-18）、跨文件保持延迟（PP-S-47）、第二描边 / Scale XY / Charset 字段（PP-S-36）、单个字体文件选择器（PP-S-42）、歌词专用渲染（PP-S-72）、写系统剪贴板（PP-S-58，Flutter 侧 `Clipboard`）、对文本字幕的 forced 过滤（PP-S-17，位图专用）、位图次字幕的重定位与避让（PP-S-19 / 20）。

**Anti-features（常被要求但不该进引擎）：** 在线字幕搜索 / 下载 / 上传、翻译、Whisper、字幕浏览器 / 编辑器、TTS、合并字幕、两点同步、应用同步到文件 / 另存 / 转格式、Dart 侧解析或 Flutter 自绘字幕层、为 jsre / SRV3 改构建配方。引擎只留两个接入点：写入 = `addSubtitle('memory://…', title:, lang:)`，读取 = `subtitleText` 流（及若纳入的 `getSubtitleLines()`）。

### Architecture Approach

字幕能力全部经 mpv 既有的三条通道生效：**选项**（`MpvOptions` / `setProperty`）、**命令**（`commandAsync`）、**属性**（`observeProperty` → `Player._bind`）。Dart 侧的四类改动全部落在 `packages/mpv_kit`；`mpv_kit_video`（barrel 只做 `export 'package:mpv_kit/mpv_kit.dart'`，新 API 自动透出，无需便捷层）、`mpv_kit_libs` 与 `native/` 零改动（ARCHITECTURE，VERIFIED）。

**Major components:**
1. `Mpv`（`core/mpv.dart`） — FFI client API；以 `MPV_FORMAT_NODE` 观察属性，`_drain` 分块排空事件 — **零改动**。
2. `Player._bind` / `MpvState` — 属性 → 状态字段 + 变化流，`_set` 有 `v == _value` 去重，事件队列溢出时 `_resync` 重读 — **修改**：追加 `_bind` 行与状态字段（`secondary-*`、`subtitlePosition` / `subtitleScale` 等）。
3. `Player` 命令包装 — 薄包装 mpv 命令（现有 `selectTrack` / `addSubtitle` / `setSubtitleDelay`） — **修改** `addSubtitle` 签名；**新增** `removeSubtitle` / `reloadSubtitle` / `rescanExternalFiles` / `stepSubtitle` / `seekSubtitle` / `selectSecondarySubtitleTrack` 等（命名需求阶段定）。
4. `MpvTrack`（`player/models.dart`） — `track-list/N` 模型，`raw` 已保留全部键 — **修改**：补四个字段（全部可选命名参数、默认 `false` / `null`、构造函数保持 `const`、`fromNode` 缺键不抛）。
5. `SubtitleStyle`（新文件 `player/subtitle_style.dart`，`mpv_kit.dart` 加一行 export） — 字段 → 选项名的纯映射，**唯一新值对象**、内部无任何判断分支 — `const` 构造 + `final` 字段 + `Map<String,String> toOptions()`，对齐 `MpvResumeOptions`（无 copyWith / `==`），不引入 `dart:ui`。
6. 生成的 `options.dart` / `catalog.dart` — 已含全部字幕选项常量与命令 / 属性目录 — **零改动**（若加 `@Deprecated` 只能经 `tools/gen_options.dart`，不手改生成文件）。
7. `native/`（vo_gpu_next / vo_gpu / libmpv_sw / vo_libmpv） — 字幕位图在 libmpv 内合成为 overlay 或 CPU 混合进帧 — **零改动**；`vo_libmpv` 从不绘制 OSD。

**Key patterns（事实依据为 ARCHITECTURE 的 VERIFIED 源码引用，方案本身是建议）：**
- **三通道分工（Pattern 1）：** 能用 `MpvOptions` 表达的不加 API 参数；状态用 `_bind`；动作用 `commandAsync`。
- **昂贵或可选的观察用 `late final` 懒绑定（Pattern 2）：** 先例 `demuxerCacheState` / `audioDevices`；`sub-lines` 不满足「绑定」前提，直接做拉取。
- **类型化值对象 = `const` 构造 + `toOptions()`，raw options 后置覆盖（Pattern 3）：** `SubtitleStyle` 照 `MpvResumeOptions`，应用次序沿用 `resume?.toOptions()` 先于用户 raw options。
- **先验证再修（Pattern 4）：** 每个 community issue 一个探针测试，命中才修，优先社区已验证的补丁。
- **TICK 事实：** TICK 事件对新客户端默认关闭（Dart 永远看不到）；属性通知与事件开关无关；mpv 侧每次 TICK 重读并做 `MPV_FORMAT_NODE` 递归深比较去重（`client.c:1683-1765`、`node.c:123-171`），成本落在 mpv 核心线程；TICK 每显示帧一次、无视频或暂停时每 50 ms。已绑定的 TICK 属性总数控制在 ≤ 5。
- **API 冻结登记：** 每个新公共成员追加到 `_baseline[Player]`（`api_freeze_test.dart`），`*ForTesting` 同步进 `_seams`，只增不删不改；`SubtitleStyle` 是顶层类，走 CHANGELOG + `api_surface_test`。
- **不要设置 `blend-subtitles`**（默认 no；mpv#19042 旋转错位，CLAIMED）；MEM 场景保持 `sub-ass=yes`（`sub-ass=no` 会为每个字幕解码器额外常驻一份 `shadow_track`）。

**Anti-patterns:** Dart 侧解析字幕或 Flutter 叠加层渲染；给 `Player` 加「智能」逻辑（二级字幕自动选语言、外挂优先内嵌——属 App 侧）；急绑定 `sub-lines`；为字幕新增原生代码或依赖；在文档或示例里使用 REPLACED 别名选项。

### Critical Pitfalls

1. **改「重建字幕轨」的选项会丢同屏重叠事件（mpv#19022 / #19050，受影响）** — `UPDATE_SUB_HARD` → `assobjects_destroy + assobjects_init` 后只重放缓存包，而上一包在其字幕仍可见时已被释放（`dec_sub.c:325-330`，VERIFIED）。规避：`SubtitleStyle.apply` 只写 diff、HARD 项先写、`sub-font-provider` / `sub-fonts-dir` 只放启动选项、暂停态 HARD 变更后同位置 exact seek 轻推（CLAIMED，待 SUBI 验证）；原生修复 = backport PR #19054（未合并 → 裁定 G）。
2. **250 MiB 硬门余量仅 1.8–5.5 MiB** — libass 默认位图缓存 128 MiB + 合成缓存 64 MiB、字形缓存 10000、二级字幕再起一个完整 renderer、provider 初始化地板均未测。规避：MEM 先测地板，再按 ① `sub-ass-prune-delay` ② `sub-glyph-limit` / `sub-bitmap-max-size`（连同 OSD 对应项）③ `embeddedfonts=no` ④ blur / gauss = 0 的顺序逐项列副作用；绝不静默放宽口径（裁定 H）。
3. **`sub-lines` 是整轨、且在 TICK 名单上** — 每次读取遍历全部事件并转纯文本（`sd_ass.c:1031-1065`）+ 两次 `qsort`（`dec_sub.c:621-637`；空轨 = `qsort(NULL, 0)`，mpv#19053，平台行为 UNVERIFIED：不得写成「会崩溃」也不得写成「一定安全」）。规避：只做按需 getter、永不 `_bind`；未选轨或空轨时不读；`sub-start` / `sub-end` 用 `Duration?`（PTS 0 合法，不可用 = null）。
4. **`sub-add` / `sub-reload` / `rescan-external-files` 的隐式选择副作用** — `sub-add` 默认切主 `sid`、三条模式标志互斥（`auto+cached` 落回 `select`）、不返回轨道 id；`sub-reload` 删除后重加并强制切主轨、`secondary-sid` 变 no（mpv#16580，无原生修复可 backport）；rescan 默认 `reselect` 会切走用户手选的轨；把主轨设为 `secondary-sid` 报 `Track %d is already selected.`；主次轨 `selected` 同为 true。规避：`addSubtitle(select: false)` + 调用方设 `secondary-sid`（「加为二级 = 两步」）；`reloadSubtitle` 记录并恢复 `sid` / `secondary-sid`、按 `externalFilename` 认领新轨；rescan 恒传 `keep-selection`；UI 用 `mainSelection` 判主次。
5. **测试空真：keep-open 置用户 pause、短片段、字体 provider 差异、双 DLL** — EOF 时 `handle_keep_open` 写的是用户 pause 标志且后续 `loadfile` 不清；三平台字体 provider 不同 → golden 不能比对字幕文本；裸 `dart test` 解析到宿主机 libmpv 而非 pin 的 bundle（后三者编排者实测）。规避：`keep-open-pause: no`（行为 CLAIMED 待实测）或长片段 + loop，测量窗口内断言 `pause == false && core-idle == false`；字幕断言一律用属性值（固定时间点 exact seek + 等 playback-restart）；bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`；`sub-seek` 测试用可 seek WAV（lavfi 不可精确 seek）。
6. **命中上游缺陷后给 vendored mpv 打补丁** — `native/mpv` 必须字节级等于「上游 tag + `native/patches/0*.patch` 按名序 GNU `patch -p1`」（PATCH-DRIFT 每次 push 运行）；先例 0009 / 0010 只覆盖**已合并上游提交**的 backport（属历史先例：两者已在 2026-11-07 的 0.42.0 rebase 时因上游已含而删除，现役补丁 7 个 = 0001–0004 / 0006 / 0007 / 0012，编号缺口刻意保留，`UPSTREAM.md`），携带未合并 PR 无先例且违背 PROJECT.md:73；下一个空号 0013；libass 层问题因配方冻结只能旋钮 + 文档。规避：按裁定 G 的阶梯执行；任何新补丁须 GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`、六目标 CI + sanitizers 全绿后才可打 tag。
7. **公共 API 只增不破 × `api_freeze_test` × 不可逆发布** — 生成的别名常量与 `selectTrack` 的 unknown→sid 都是公共面，CLEAN 不能删（裁定 F）；pub.dev 版本号不可复用；发布顺序 mpv_kit → mpv_kit_libs → mpv_kit_video（v0.1.10 实际顺序），pin 提交先 push 再发 libs，每包先 `--dry-run`，Release 创建时即带 `--latest`，`git push <target>` 会带上全部祖先（编排者实测），任何失败立即停、绝不推红。

### 跨研究文件的分歧与修正

| # | 议题 | 各文件立场（保留原证据标注） | 本文件结论 |
|---|------|------------------------------|------------|
| X1 | `sub-lines` 的语义与能否绑定 | 预研文档 / 能力图与 STACK 时间线行写「前瞻窗口」；STACK「变体」只说「#19053 真崩才不作为观察属性」；FEATURES / ARCHITECTURE / PITFALLS 读到整轨（VERIFIED） | 以编排者核实 1 为准：整轨、O(事件总数)、在 TICK 更新名单 → 无论 #19053 是否真崩都**只做按需 getter**；PITFALLS 缺口「sd_sbr 未查」由此闭合（只有 sd_ass / sd_sbr 实现 get_lines，位图无） |
| X2 | `sub-start` / `sub-end` 的绑定策略 | ARCHITECTURE (b)：mpv 侧已做深比较去重（`client.c:1683-1765`，VERIFIED），不需要 Dart 节流，建议直接 `_bind`；PITFALLS：可空 + 仅首次订阅才 observe；FEATURES：沿用 `time-pos` 的 100 ms 节流先例 | 设计项、非用户裁定：建议懒绑定（`late final`，ARCHITECTURE Pattern 2 与 PITFALLS 一致）且不加 Dart 节流（源码证据最强的一方）；仅在裁定 A 纳入时间线时才需定 |
| X3 | `MpvTrack` 补几个字段 | STACK 结论表「三个字段」；STACK 集成表 / PROJECT.md：forced / image / external-filename；ARCHITECTURE 另列 `dependent` 等可选标志 | 以编排者核实 2 为准：必须四项（含 `mainSelection`），其余标志位可选，需求阶段定 |
| X4 | `memory://` 是否需要 percent-encode | STACK：「`memory://<percent-encoded 数据>`」；PITFALLS：前缀后为原始字节、不解码 `%`（`stream_memory.c:21-40`，VERIFIED） | 以 PITFALLS 的源码直读为准，STACK 的表述作废；载荷上限等仍 UNVERIFIED |
| X5 | 做 macOS SwiftPM 后 mpv_kit_video 的分数 | STACK Alternatives：「做则理论 170」 | 以编排者核实 5 为准：160（150 + 平台分 10 → 20） |
| X6 | 三包发布顺序 | STACK：mpv_kit → mpv_kit_libs → mpv_kit_video；PITFALLS：「顺序固定 libs → kit → video」 | 以仓库发布记录为准：v0.1.10 实际顺序为 mpv_kit → mpv_kit_libs → mpv_kit_video（`36-GATE.md:183,187-188`，综合时只读核对），STACK 正确；PITFALLS 的「pin 提交先 push 再发 libs」等硬约束仍然成立 |
| X7 | SUBI 与 SUBT 的先后 | PITFALLS：SUBI 必须先于 SUBT / SUBY；ARCHITECTURE (f)：三项探针先行，SUBT 可与 SUBI 部分并行 | 阶段边界按 PITFALLS，同时把 #19022 / #16580 / #19053 三个探针排在 Phase 38 最前（两种立场兼容） |
| X8 | issue / PR 状态与 pub 评分细则的证据强度 | STACK：issue 状态多数 CLAIMED；FEATURES：未重抓；PITFALLS：issue / PR 为 gh API 一手，但 pub 评分沿用编排者数字未核对 | issue / PR 以 PITFALLS 的 gh API 一手为准；pub 评分以 STACK（pana 源码 + 实时页）为准 |
| X9 | PotPlayer 清单计数 | FEATURES：「74 项 vs 78 项不自洽」 | 以编排者核实 6 为准：74 项，Tier 1=27 / 2=23 / 3=23，PP-S-19 未入排名表；「78」作废 |
| X10 | CLEAN 的两个候选 | PROJECT.md：「已废弃 / 已替换别名…先验证问题存在」；FEATURES / ARCHITECTURE：别名是活别名、倾向 `@Deprecated`；`selectTrack` 映射被测试钉住 | 以编排者核实 F 为准：两个候选的前提均被证伪 → 是否降级由用户裁定（F） |

**PROJECT.md 需在需求阶段更正的措辞（裁定本身不变）：**
- SUBS「绑定 sub-start / sub-end / sub-lines 时间线状态」→ `sub-lines` 不可绑定，只能是显式 getter（核实 1）；`sub-start` / `sub-end` 建议懒绑定。
- Out of Scope 理由「字幕浏览器 / 编辑器…（mpv 无对应能力，需外挂解析器）」→ 对文本字幕，列出全量事件不需要外挂解析器（`sub-lines` 整轨）；编辑 / 存盘 / 合并 / 两点同步仍需要。
- CLEAN「生成选项表中的已废弃 / 已替换别名」→ 它们是活的 `OPT_REPLACED` 别名（公共 API）。
- REL「mpv_kit 160 / mpv_kit_video 150」→ 以裁定 E（格式化）与 D（SwiftPM）为前提。
- SUBT「MpvTrack 补 forced / image / external-filename」→ 需补第四项 `main-selection`。

## 待用户裁定的关键技术细节（需求阶段必问）

A–H 为编排者指定的必问清单（不得删减），I–J 为综合四份研究文件后的补充。每条写明问题、已核实的事实、可选方案与各自后果、编排者建议；本文件不替用户做决定，裁定结果对阶段编号的影响见「Phase Ordering Rationale」的偏移表。

- **A. 全量字幕清单 getter（`sub-lines`，超出 PotPlayer Tier 1）是否纳入 v0.1.11**
  - 已核实的事实（核实 1、3）：`sub-lines` 是**整轨**而非前瞻窗口——`sd_ass.c:1031-1065` 每次 get_lines 遍历全部 `track->n_events`，`command.c:3582-3596` 整体转 node；它与 `sub-text` / `sub-start` / `sub-end` 同在 `MPV_EVENT_TICK` 的属性更新名单里（`command.c:4936-4944`）→ 做成持续 observe 的绑定属性会在每个播放循环整轨重解析 + 深比较，**无论如何只能做按需 getter**。`sub_get_lines` 无条件两次 `qsort`，空轨 = `qsort(NULL, 0)`（mpv#19053；各平台 CRT 实际行为 UNVERIFIED；修复 PR #19057 未合并）。只有 `sd_ass` 与 `sd_sbr` 实现 get_lines（SRT 与 ASS 系文本字幕；位图字幕无 → 属性 UNAVAILABLE）。libass 0.17.5 的 `ass_prune_events`（`ass.c:1389-1421`）在 `prune_delay >= 0` 时每帧删除 `Start + Duration < deadline` 的事件（`ass_render.c:3439-3440`）；mpv 的 `sub-ass-prune-delay` 默认 -1（`options.c:342, 366`）→ 启用后 `sub-lines` 退化为「尚未播到的尾段」。
  - 可选方案与后果：(a) 不纳入，推迟到 v1.x——SUBS 不依赖 #19053；MEM 可自由启用 `sub-ass-prune-delay`（长 ASS 轨的主旋钮）；代价是 PROJECT.md 的「时间线状态」目标推迟，`getSubtitleLines()` 不进 API（裸 `getProperty('sub-lines')` 仍可达，但同样踩 #19053 且无文档保证）。(b) 纳入显式 getter（永不绑定；未选轨 / 空轨不读）——+1 阶段（SUBS-T）；依赖 SUBI 先验证 #19053；与 MEM 互斥：保持默认 -1 保完整清单（MEM 少一个主旋钮），或启用 prune 并文档声明「清单为尚未播到的尾段」且 MEM 调优结论须等 prune 实测。
  - 编排者建议：未给倾向；研究倾向（FEATURES：复杂度 HIGH、用户价值 MEDIUM、优先级 P2、列入 v1.x）为 (a)。
- **B. 「同步与导航」拆两问**
  - 已核实的事实：S1（延迟 ± / 复位 / 直接输入，PP-S-45 / 46 / 47 / 51）与 S3（`sub-step` / `sub-seek`，PP-S-53）属 Tier 1（27 项对齐目标里的 5 项）；S5 文本输出 `subtitleText` 已有。`sub-step` 改 `sub-delay`、画面不动，`sub-seek` 精确 seek 到事件边界；无字幕轨或无 PTS 时两者静默无操作（`command.c:6390-6438`，VERIFIED）。S2（`sub-speed` 状态绑定，PP-S-49）属 Tier 2，但 PROJECT.md 的 SUBS 目标点名了 `sub-speed`；S4 时间线无 Tier 1 对应。
  - 可选方案与后果：Q1 纳入 → SUBS 独立小阶段（约 +2–3 个 plan；测试需可 seek WAV）；不纳入 → 「看齐 PotPlayer」少一块，Phase 40 取消（裸 `player.mpv.command(['sub-seek', 1])` 与 `MpvOptions.subSpeed` 始终可达，能力不丢失）。Q2 全量清单见 A。S2 建议随 A 一并取舍；`sub-text/ass`（PROJECT.md 点名）建议做按需 getter 而非绑定。
  - 编排者建议：Q1（S1 / S3 / S5）纳入；Q2 由用户按 A 裁定。
- **C. 「最多一个零逻辑值对象」与「启动期类型化配置」的关系**
  - 已核实的事实：PROJECT.md 同时要求「一个零逻辑 `SubtitleStyle`」与「启动期类型化配置 sub-auto / sub-file-paths / slang / subs-fallback / sub-codepage」，里程碑约束写明「只补裸选项表达不了的缺口 + 一个零逻辑 SubtitleStyle」。这些启动期选项全部已在生成的 `MpvOptions` 中（VERIFIED）；choice 型（`sub-auto` 四档、`subs-fallback` 三档）与 string / list 型（`sub-codepage`、`slang`、`sub-file-paths`）都可用现有机制表达。
  - 可选方案与后果：(a) 枚举 + 选项映射——choice 型用 wire-value enum（先例 `MpvReplayGain`），string / list 型走既有 `options` map；不新增值对象，符合「最多一个」；(b) 再立一个值对象——违反里程碑约束，除非用户修改裁定；(c) 不做类型化、仅文档——PROJECT.md 目标落空。附：`sub-ass-override` 的档位枚举按先例不算值对象；「只覆盖字体名」= force + `sub-ass-style-overrides` 仅含 FontName，走文档配方不进枚举。
  - 编排者建议：(a)，需确认。裁定后变化：(a) → Phase 41 不变；(b) → Phase 41 多一个值对象并需修订 PROJECT.md；(c) → REQ-SUBY 削减。
- **D. macOS SwiftPM 支持（mpv_kit_video 150 → 160 的唯一杠杆）**
  - 已核实的事实（核实 4）：pana 平台分三档——无平台 0；`(hasWebPlatform && !isWasmReady) || isDarwinLegacyNativeBuild` → 10；其余 20（tag 0.23.19，`multi_platform.dart:172-186`），**与支持的平台数量无关**。mpv_kit_video 10/20 的成因 = macOS 插件没有 `macos/mpv_kit_video/Package.swift`；补 Android / iOS 声明不改变分数。唯一杠杆是 macOS SwiftPM 支持，需改动 macOS 原生构建布局（`macos/Classes/` → SwiftPM 包目录、共享渲染器头文件搜索路径、`Package.swift` 链接设置）；用户本机为 Windows，只能靠托管 macOS runner 验证；可行性与工作量未研究。
  - 可选方案与后果：(a) 不做——诚实上限 150（与 PROJECT.md 一致），零风险；(b) REL 前先做可行性验证——独立小阶段，托管 macOS runner 全绿才采用，不绿则维持 150（只损失时间）；(c) 直接做——最快拿到 160，但触碰保护面边缘且失败会拖累 REL。(b)(c) 都触碰 macOS 原生构建布局 → **需用户明确授权**。
  - 编排者建议：未给倾向；研究倾向为 (b)（有退路、不赌 REL）。裁定后变化：(a) → 无额外阶段；(b) → MEM 与 REL 之间插入「SPM 可行性验证」；(c) → 同位置插入「SPM 实现」。
- **E. 是否授权对保护面内 2 个 Dart 文件做纯格式化**
  - 已核实的事实（核实 5）：`dart format` 影响 mpv_kit 21 个文件（lib 8 / test 13）、mpv_kit_video 10 个（lib 5 / test 5）、mpv_kit_libs 2 个（lib 1 / test 1）；pana 只计 lib（8 / 5 / 1 与 pana 页面 issue 数相等）。保护面内文件：`packages/mpv_kit_video/lib/src/video_controller.dart`（格式化后 6 行差异、去空白后逐字符相同）与 `packages/mpv_kit/lib/src/core/mpv.dart`（13 行差异；除空白外仅两处尾逗号增删）。仓库目前没有任何 Dart 格式门禁。
  - 可选方案与后果：(a) 授权两文件——独立纯格式提交尽早落地（先于字幕功能改动）+ CI 格式门禁 + golden 复验；mpv.dart 的两处尾逗号严格说不是空白，授权措辞需涵盖「零语义变化」；(b) 不授权——两文件保持原样，mpv_kit 封顶 150、mpv_kit_video 再少 10（即 140），PROJECT.md 的 REL 目标需下调（mpv_kit_libs 的待格式化文件不在保护面内，仍可 160）；(c) 只授权 `video_controller.dart`——mpv_kit_video 保住 150，mpv_kit 仍 150。
  - 编排者建议：未给倾向；研究倾向（STACK）为 (a)，但按保护面规则先向用户确认。裁定后变化：(a)/(c) → 格式提交前置为 Phase 38 首任务，REL 只留其余项；(b) → REL 目标改写。
- **F. CLEAN 是否降级**
  - 已核实的事实：CLEAN 的两个候选已被研究证伪——4 个「已废弃别名」（`subAssForceStyle` / `subAssHinting` / `subAssLineSpacing` / `subAssShaper`，`options.dart:4851, 4858, 4874, 4910`）是活的 `OPT_REPLACED` 别名（重定向 + 首次使用弃用警告，`m_option.h:779-786`）且在生成文件里（公共 API，只增不破 → 不能删）；`selectTrack` 的 unknown→sid 映射（`player.dart:1260`）被 `api_surface_test.dart:184-186` 钉住，改动 = 可观测行为变更。「先验证问题存在」这一步两候选都未通过。
  - 可选方案与后果：(a) 降级为 SUBT 内同一行的 `addSubtitle` flags 简化（与签名扩展是同一处代码，`player.dart:1264-1265`）+ CLEAN 结案报告（记录证伪证据），不单列阶段；(b) 在 (a) 之上经 `tools/gen_options.dart` 给 4 个别名加 `@Deprecated`（加法、不删常量；需改生成器并 gen + format 双跑字节一致；下游会收到弃用告警）；(c) 保留独立 CLEAN 阶段（含 ARCHITECTURE (g) 的文档级候选）。
  - 编排者建议：(a)。裁定后变化：(a)/(b) → 无独立阶段，SUBT 收尾多一项；(c) → SUBY 之后插入 CLEAN 阶段，后续编号后移 1。
- **G. SUBI 命中只能靠给 vendored mpv 打补丁修复的缺陷时的处理阶梯**
  - 已核实的事实：补丁机制 = `native/mpv` 必须字节级等于「上游 tag + `native/patches/0*.patch` 按名序 GNU `patch -p1`」（`tools/check_patches.sh:59-81`，CI patch-drift 每次 push）；出货二进制就是 vendored 树（`build.sh:98`）。未合并的上游 PR（#19054 修 #19022 / #19050、#19057 修 #19053、#18911 修 #18676）无先例、需用户 go；已合并提交（如 #18991 packer 池化）可按 `native/patches` 0009 / 0010 先例 backport（下一个空号 0013）；libass 层问题因配方冻结只能用旋钮 + 文档 + 跟踪 0.17.6。新补丁会改变出货二进制 → 需六目标重编与更新 `mpv_kit_libs` pin（配方文件不动，但产物变化）。
  - 需要一条预先裁定——建议阶梯：① Dart 层可规避 → 不碰原生；② 上游**已合并** → backport 为 `0013-*.patch`（符合先例，仍须六目标 CI + sanitizers + 覆盖率全绿）；③ 修复只存在于**未合并** PR → 停下呈报「等待上游 vs 临时携带」并取得 go；④ libass 层 → 只旋钮 + 文档。
  - 裁定后变化：若用户预授权 ③（例如「PR 处于 upstream 审议中即可携带」）→ Phase 38 可一次完成；否则 Phase 38 在 ③ 处有停点，等待期间不得启动依赖该结论的守卫设计。
- **H. 250 MiB 字幕开启硬门的风险**
  - 已核实的事实：无字幕基线 244.5–248.2 MiB（继承，Phase 35 双指标），余量 1.8–5.5 MiB；libass 默认缓存上限（位图 128 MiB + 合成 64 MiB、字形 10000；mpv 旋钮默认 0 = 「用 libass 默认」）、双字幕的第二个完整 renderer、字体 provider（DirectWrite / CoreText / fontconfig）初始化地板均未测量；研究判断「大概率旋钮救不回来」但**没有任何实测**。旋钮的可见副作用：`sub-bitmap-max-size` / `sub-glyph-limit` 调小 → 缓存驱逐、重栅格化 CPU 升高（不丢字）；`sub-ass-prune-delay` → 反向播放 / 回退 seek 到已修剪事件的渲染与 `sub-seek` 失效、`sub-lines` 缩水；`embeddedfonts=no` → 引用内嵌字体的样式回退系统字体；`sub-font-provider=none` → 缺字 / 方块。
  - 需要预先约定：MEM 阶段先测后调（地板 → 按序旋钮 → 副作用入表）；若旋钮带不可接受的可见副作用仍不达标，停下来把副作用表交给用户裁定（放宽口径 / 接受副作用 / 调非字幕类原生选项），不得自行放宽；不达标则 REL 不得启动。
  - 随附的研究子问题（需求阶段一并问）：(i) 旋钮落地位置——进 `Player` 默认 options（改变所有用户的渲染与行为基线）还是只写文档配方由 App 按需开启；(ii) 与裁定 A 的互斥（prune-delay）；(iii) 缩略图 worker 若被实测证实解码默认字幕轨，加 `sid=no` 触碰 34-09 冻结纪律，是否允许；(iv) 是否纳入 #18991 packer backport（已合并、先例内）以压 Working Set 抖动。
- **I.（研究补充）ROUT 路由的工具可得性与执行者**
  - 已核实的事实（核实 7）：GSD 阶段 agent（gsd-executor / gsd-planner / gsd-project-researcher 等）**没有 MCP 工具**（无 code-review-graph、REA、Context7、Mimosa）；这些工具只在编排者主会话或 Explore / general-purpose 类 agent 可用。本机不存在名为 `code-review-graph` 的 skill（STACK，UNVERIFIED 其来源）；Context7 在研究员会话不可用；Mimosa 预提交扫描结论不完整（`scanner_enobufs`，编排者实测）；REA 不得用于任何 PotPlayer 二进制；`gh` 需经本地代理。
  - 可选方案与后果：(a) 路由表每行写明「执行者」——MCP 取证由编排者执行并把结果写进 agent 提示词，子 agent 回退到读源码，code-review-graph 不另建项目内 skill；(b) 另建项目内 skill 包装 code-review-graph（引入一个来源未核实的外部 skill）；(c) 路由表移除子 agent 不可得的工具。
  - 研究倾向：(a)；只影响 Phase 37 的路由表内容，不改阶段编号。
- **J.（研究补充）PGS 位图字幕样本的来源**
  - 已核实的事实（PITFALLS）：仓库只有 SRT / ASS / mov_text 生成器（`tools/make_format_samples.sh:88-92`），FFmpeg 无 PGS 编码器；mpv#18676 附件 `make-sup.py` 属第三方脚本，未审查、未运行；MEM 要求 PGS 增量单独记录，SUBI 的 #18676 / #19009 也需要 PGS。
  - 可选方案与后果：(a) 在隔离目录用 `python -I` 运行第三方脚本生成样本——先审查、脚本不入库（产物是否入库需定）；(b) 改用带许可的现成样本入库——增加仓库资产与许可核对；(c) 不测 PGS——违反 MEM 目标，不可接受。
  - 研究倾向：(a)，但「是否允许运行第三方脚本」属安全前置，须用户点头。

## Implications for Roadmap

基线七个阶段与工作区一一对应（CLEAN 降级时不单列），顺序：**Phase 37 ROUT → 38 SUBI → 39 SUBT → 40 SUBS → 41 SUBY → 42 MEM → 43 REL**。裁定 A / B / D / F 会增减阶段，见各阶段的「裁定后变化」与偏移表。

### Phase 37: ROUT — 项目内任务路由 Skill
**Rationale:** PROJECT.md 指定为首阶段首个任务，后续每个阶段都实际使用；它把「关键技术细节必须提问」与「先验证再修」两道门固化为流程，是 Pitfall 5 / 6 / 7 的预防阶段。
**Delivers:** `.claude/skills/` 下的项目内 Skill（先例 4 个：`debug-issue` / `explore-codebase` / `refactor-safely` / `review-changes`）：任务类型 → skill + agent + 工具 + **执行者**的路由表（核实 7）；两道门的检查清单与停点格式（裁定 G 的补丁阶梯、H 的内存停点、保护面改动的授权、发布的 go 门）；工具缺失时的回退（子 agent 读源码；Mimosa 结论不完整 → 不得宣称安全）；gh 社区取证经代理；REA 仅限文档级行为观察。
**Addresses / Avoids:** ROUT（REQ-ROUT-*）、裁定 I；Pitfall 5（把 keep-open / 双 DLL / bundle PATH 的测试卫生写进路由）、Pitfall 6（不可逆 / 高成本动作先问）、Pitfall 7。

### Phase 38: SUBI — 社区字幕问题逐项验证与根治
**Rationale:** 三项结论是后续阶段的输入：#19022 决定 `SubtitleStyle` 的应用顺序（Phase 41）、#16580 决定 `reloadSubtitle` 的守卫（Phase 39）、#19053 决定全量清单 getter 能否做（裁定 A）；PITFALLS 要求 SUBI 先于 SUBT / SUBY，与 ARCHITECTURE「三项探针先行」兼容（分歧 X7）。
**Delivers:** 真实 bundle 上的探针测试 + 「命中 / 不复现」结论表（7 项：mpv#19022、#16580、#18676、#19053、#15172、HDR 叠加色域 #18286、libass 0.17.5 模糊临时内存；附带观察 #19050、#19009、#18991、DirectWrite 泄漏）；每项处置 = Dart 规避 / 文档化已知限制 / 原生 backport（按裁定 G 阶梯）；已知「不受影响」项留回归守卫（#18532 零时长事件、#18286 默认 SDR 路径）。若裁定 E = 授权，**首任务**为独立纯格式提交 + CI 格式门禁 + golden 复验，先于任何 `lib/` 改动。
**Addresses / Avoids:** SUBI（REQ-SUBI-*）；Pitfall 1、3（#19053 探针先在 Linux CI sanitizers 上跑）、5（`keep-open-pause: no`、PATH 前置、属性断言不用 golden）、6。

### Phase 39: SUBT — 轨道管理与双字幕
**Rationale:** `MpvTrack` 补字段是 SUBS / SUBY 的消费面前置，`secondary-sid` 是 `sub-step secondary` 的前提；全部是模型 / 命令 / 属性层包装，零原生改动。
**Delivers:** `MpvTrack` + `forced` / `image` / `externalFilename` / `mainSelection`（四项，核实 2）；`addSubtitle(url, {select, title, lang, flags, cached})` 只增命名参数（含 `memory://`；首个 spike 钉死载荷上限、无扩展名探测、异步时序）；`removeSubtitle` / `reloadSubtitle([id])`（#16580 守卫：记录并恢复 `sid` / `secondary-sid`，按 `externalFilename` 认领新轨）/ `rescanExternalFiles({keepSelection})`；二级字幕状态与选择 + delay / pos / scale / visibility 绑定（主字幕 `sub-pos` / `sub-scale` 一并补）；新成员登记 `_baseline`；安全文档（`addSubtitle` 受信输入）。裁定 F = (a)/(b) 时，同一行的 `addSubtitle` flags 简化与 CLEAN 结案报告在本阶段收尾。
**Addresses / Avoids:** SUBT（REQ-SUBT-*）、条件式 CLEAN；Pitfall 4、5、7；Dart 绑定层陷阱（`fromNode` 缺键不抛、`Duration` 与 `double` 的分工、`track-list` 事件上不做重活、异步命令 `await` ≠ 完成、dispose / `open()` 过渡期不调用 `sub-add`）。

### Phase 40: SUBS — 同步与导航（Tier 1 范围，待裁定 B）
**Rationale:** 依赖 Phase 39；与 Phase 41 都改 `player.dart` 构造函数与 `api_freeze` 基线，并行会产生合并冲突 → 串行、同一执行者。保留为独立小阶段是为了 REQ 组边界与不同的测试 fixture；路线图若要压缩阶段数可并入 Phase 39（FEATURES 的建议）。
**Delivers（裁定 B = 纳入）:** `seekToSubtitle(count, {secondary})` / `stepSubtitle(count, {secondary})`（无字幕轨或未播放时 mpv 静默无操作 → API 先检查并返回明确结果）；`sub-delay` 符号与 `sub-speed` 方向的文档与 fixture；S5 文本输出文档 + `sub-text/ass` 按需 getter；测试用可 seek WAV + `memory://` SRT（lavfi 不可精确 seek）。
**Addresses / Avoids:** SUBS（REQ-SUBS-*）；Pitfall 3、5；`sub-step` ≠ `sub-seek`；不可用 = `Duration?` 的 null 而非 `Duration.zero`。
**裁定后变化:** B = 不纳入 → 本阶段取消；A = 纳入 → 其后插入「SUBS-T 时间线」条件阶段。

### Phase 41: SUBY — 样式 + 加载策略 + 过滤器
**Rationale:** 依赖 Phase 38 的 #19022 结论（应用顺序与文档）与 Phase 39 的 `MpvTrack`；`SubtitleStyle` 是独立文件，可提前起草但排在其后合并。
**Delivers:** `SubtitleStyle`（零逻辑；字段清单见 ARCHITECTURE (c)；不含 `sub-pos` / `sub-scale` / `sub-delay` / `sub-visibility`，这些走运行期绑定）；`sub-ass-override` 档位枚举 + 与 PotPlayer 四档的映射文档；启动期类型化配置（裁定 C）；diff-only 应用、HARD 项先写、`sub-font-provider` / `sub-fonts-dir` 只在启动期；SDH 配方（六目标）、regex 仅非 Windows、Windows 上选项被静默接受的警示、`secondary-sub-ass-override` 默认 `strip` 的文档；`sub-auto` 读取未传入目录的安全文档；组合矩阵测试 no / yes / scale / force × SRT / ASS（mpv#14800 / #15773）。
**Addresses / Avoids:** SUBY（REQ-SUBY-*）；Pitfall 1、5；`sub-pos` > 100 裁切（用 `sub-margin-y`）；路径列表用 NODE 数组整体写入；装载期选项运行期改无效（需 rescan / reload）。

### Phase 42: MEM — 250 MiB 字幕开启硬门
**Rationale:** 测的是最终 API 路径（急绑定 vs 拉取决定每帧核心线程成本；旋钮若进默认 options 会改变后续所有回读基线）→ 必须在 API 冻结后；样式默认值固定后再定旋钮。
**Delivers:** 先测不可约地板（libass + provider 初始化 + 最小 SRT）；四场景（1080p + SRT、1080p + ASS、双字幕、PGS 增量单独记录）× 双指标（Working Set + Private Bytes），在 pin 的 bundle、默认 GPU 后端（sw 回退单独记录并注明 `RenderBackend`）；测量窗口卫生（`pause == false && core-idle == false`）；旋钮按序 ① `sub-ass-prune-delay` ② `sub-glyph-limit` / `sub-bitmap-max-size`（连同 OSD 对应项）③ `embeddedfonts=no`（仅 ASS 带附件字体时）④ blur / gauss = 0，每项副作用入表；缩略图 worker（34-09 冻结的 `mpvPinnedWorkerOptions`）× 字幕轨观察；若裁定 A 纳入且需 prune，先出 prune 实测（含 seek 回退是否补回）。
**Addresses / Avoids:** MEM（REQ-MEM-*）、裁定 H；Pitfall 2、5；`sub-visibility=no` 不是内存旋钮（释放须 `sid=no`）；`sub-auto=all` 让每条外挂文本轨整文件驻留；`demuxer-max-bytes` 只记录不轻动；失败的 integration test 留挂起进程（编排者实测）。
**停点:** 旋钮带不可接受的可见副作用仍不达标 → 停，交副作用表给用户。

### Phase 43: REL — v0.1.11 发布 + pub 页面
**Rationale:** 依赖全部前序；字幕 API 冻结后才能写 dartdoc / example；不可逆链启动前停下要用户 go。
**Delivers:** 三包版本 0.1.11；description 60–180 字符（现 213 / 191 / 202）；各包根目录 `example/`（诚实可运行、`dart analyze` 零错、进入发布归档；形态待定）；`dart format`（按裁定 E）；依赖下界（mpv_kit ≥ `^0.1.10` 或 `^0.1.11`；mpv_kit_libs 按 bundle pin；以 `flutter pub downgrade && flutter analyze` 实测）；本地 pana 预评分；门前清单（先例 `36-GATE.md:186` 的 12 项）；发布顺序 mpv_kit → mpv_kit_libs → mpv_kit_video，pin 提交先 push 再发 libs，每包 `--dry-run`，Release 创建即带 `--latest`；同步 `SECURITY.md` SC-3、`UPSTREAM.md`、CHANGELOG；诚实上限（不声称 SRV3 / YouTube 字幕、`sub-filter-jsre`、Windows regex）；发布当日复核 pana 口径。
**Addresses / Avoids:** REL（REQ-REL-*）；Pitfall 6、7。

### 条件阶段（仅在对应裁定成立时插入，编号按偏移表顺延）
- **SUBS-T 时间线状态（裁定 A = 纳入）:** `subtitleStart` / `subtitleEnd` 可空状态（懒绑定，不加 Dart 节流——分歧 X2）、`getSubtitleLines()` 显式 getter（永不绑定；未选轨 / 空轨不读；文档标注每次调用重序列化整轨与 #19053）、可选 `subtitleSpeed` 绑定；前置 = Phase 38 的 #19053 结论与 Phase 42 的 prune 实测顺序；插入位置 = SUBS 之后、SUBY 之前。
- **CLEAN（裁定 F = 保留独立阶段）:** 经生成器给 4 个别名加 `@Deprecated`（不删常量）+ ARCHITECTURE (g) 的文档级候选（`open()` 示例 `sub-file` → `sub-files`、`sub-text` 绑定的 `?? ''`、`MpvTrackType.unknown` 来源），判据 = 现有 `api_surface_test` / `player_test` / `models_test` 全绿；插入位置 = SUBY 之后。
- **SPM macOS SwiftPM（裁定 D = b 可行性验证 / c 直接做）:** **需用户明确授权**（触碰 macOS 原生构建布局：`macos/Classes/` → SwiftPM 包目录、共享渲染器头文件搜索路径、`Package.swift` 链接设置）；只能在托管 macOS runner 验证；b 全绿才采用、不绿则维持 150；c 失败会拖累 REL；插入位置 = MEM 之后、REL 之前；必须 `--research-phase`。

### Phase Ordering Rationale

- **依赖链：** Phase 37 由 PROJECT.md 指定首位；Phase 38 的三项结论是 39 / 40 / 41 的输入；Phase 39 的 `MpvTrack` 字段与 `secondary-sid` 是 40 / 41 的消费面；Phase 42 测最终 API 路径；Phase 43 依赖全部前序且不可逆。
- **按架构分组：** 所有功能阶段只改 `packages/mpv_kit` 的 `player.dart` / `models.dart` / 新文件与测试；40 与 41 都改 `player.dart` 构造函数与 `api_freeze` 基线，并行会产生合并冲突 → 串行、同一执行者（ARCHITECTURE (f)）。`SubtitleStyle` 独立文件可提前起草，但不先于其前置结论合并。
- **陷阱规避：** 先验证再修（SUBI 先于功能）；先测量后调参（MEM 在 API 稳定后）；不可逆最后（REL）；SUBI 与 SUBT 的先后分歧（X7）以「三项探针排 Phase 38 最前」兼容。
- **不替用户做决定：** A / B / D / F 未裁定前，上表是基线而非定稿；G / H 未预先约定前，Phase 38 与 42 各有一个停点。

| 裁定结果 | 相对基线的变化 |
|----------|----------------|
| 基线：A 不纳入、B 纳入、C 确认、D 不做、E 任意、F 降级、G / H 已预先约定 | 37 ROUT · 38 SUBI · 39 SUBT · 40 SUBS · 41 SUBY · 42 MEM · 43 REL（共 7 个阶段） |
| A = 纳入全量清单 | 40 与 41 之间插入 SUBS-T → 41 起后移 1（共 8） |
| B = 不纳入 Tier 1 同步导航 | 40 取消 → 后续前移 1（`secondary-sub-delay` 绑定仍随 39） |
| D = 先做可行性验证 / 直接做 | 42 与 43 之间插入 SPM → REL 后移 1（共 8） |
| E = 授权格式化 | 不增阶段：38 首任务改为独立纯格式提交 |
| F = 保留独立 CLEAN | 41 之后插入 CLEAN → MEM / REL 后移 1（共 8） |
| G 未预授权「携带未合并 PR」 | 不改编号，但 38 内有停点 |

### Research Flags

- **需要 `--research-phase` — Phase 38（SUBI）:** 七项的复现方法学（fixture 与观测点）、#19053 的平台行为、`keep-open-pause=no` 与 exact-seek 轻推的实际效果、PGS 样本来源（裁定 J）；上游状态须在启动日复核。
- **需要 `--research-phase` — Phase 42（MEM）:** 地板、各旋钮收益与副作用均无数据；1080p fixture 来源待定；测量方法可借用 v0.1.1 P0–P2「先测量后动手」先例。
- **需要 `--research-phase` — 条件阶段 SPM（仅裁定 D = b / c）:** macOS SwiftPM 可行性完全未研究。
- **轻量补查 — Phase 37（ROUT）:** 材料已齐（4 个项目内 skill 先例、核实 7），只需裁定 I。
- **轻量补查 — Phase 43（REL）:** pana 机制已 VERIFIED；example 形态与依赖下界在阶段内定；若做 SPM 则随其阶段研究。
- **标准模式、可跳过 — Phase 39 / 40 / 41:** 仓库内先例齐全（`MpvResumeOptions`、`MpvReplayGain`、`demuxerCacheState` 懒绑定、`_bind` / `commandAsync`），能力 → 原语映射已 VERIFIED。
- **全阶段共同承担:** 真实 bundle 测试卫生（PATH 前置 + `MPV_KIT_LIBMPV_PATH`、`keep-open-pause: no`、属性断言不用 golden）与「零真机」缺口（覆盖缺口 #1）。

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | 「零新增依赖」与能力 → 原语映射读自 vendored mpv / `native/build/*` / 三包 pubspec（VERIFIED）；pana 机制读自源码 tag 0.23.19 并与实时页面逐字对账。libass 未发布修复的运行期影响量级为 MEDIUM（仅源码级定性） |
| Features | MEDIUM | Tier 1 映射来自净室 inventory（VERIFIED(输入)）+ mpv 源码；竞品列证据强度不均（MPC-HC 整列 CLAIMED）；PotPlayer 行为无运行观察；context7 不可用 |
| Architecture | MEDIUM-HIGH（源码级） | 组件边界与 TICK / 去重机制 VERIFIED（file:line）；运行期表现（崩溃是否复现、内存数字、别名是否重定向）未验证 |
| Pitfalls | MEDIUM | 根因与语义为本地源码直读（VERIFIED）；issue / PR 状态为 gh API 一手；内存地板与规避效果零实测 |

**Overall confidence:** MEDIUM —— 源码级证据扎实且有编排者核实兜底，但零真机运行、MEM 零实测、SUBI 七项零复现结论，且 A–J 十项裁定未定前需求无法定稿。

### Gaps to Address

- **MEM 零实测（最大未知数）:** 地板决定 250 MiB 门是否可达 → Phase 42 第一步测地板，按裁定 H 的停点协议执行。
- **SUBI 零复现结论:** 七项全部待验证，其中三项直接改写后续 API 形态 → Phase 38 把 #19022 / #16580 / #19053 三个探针排最前。
- **`sub-lines` × prune 耦合:** seek 回退是否补回 UNVERIFIED → 若裁定 A 纳入，Phase 42 先出 prune 实测。
- **`memory://` 与编码探测:** → Phase 39 首个 spike；Phase 41 六目标各验一次 GBK / Big5。
- **测试前提未钉死:** `keep-open-pause=no`、`vo=null` 下 `sub-text` 是否更新、CI CJK 字体 → 各阶段首个测试先钉死。
- **裁定未定:** A–J 未裁定前需求不得定稿（见「待用户裁定的关键技术细节」）。

## 覆盖缺口（必须向下传递）

四份研究文件「覆盖缺口」的合并去重（来源：S = STACK、F = FEATURES、A = ARCHITECTURE、P = PITFALLS）。已被编排者核实闭合的只保留残余项。

| # | 缺口 | 状态 / 处理 | 来源 |
|---|------|-------------|------|
| 1 | 全部结论为源码级，未运行构建与测试；任何「可用」都未在真实 bundle 上跑过 | 全阶段；自 Phase 38 起以真实 bundle 探针为准 | S1·F9·A3 |
| 2 | `qsort(NULL, 0)`（`dec_sub.c:628/632`）在 glibc / UCRT / libSystem 上的实际行为未验证（UBSan 可报；无 UBSan 时报告者未见影响） | Phase 38 先在 Linux CI sanitizers 跑 `sub-lines` 探针；裁定 A 的前置 | S6·F3·A1·P2 |
| 3 | `sub-ass-prune-delay` 与时间线的冲突只验证一半：libass 真删事件已 VERIFIED；mpv seek 回退时是否用 cached_pkts 重新解码补回 UNVERIFIED | 若裁定 A 纳入 → Phase 42 先出 prune 实测 | F4 |
| 4 | `memory://` 实际行为未测：载荷 / URL 长度上限、无扩展名时的内容探测、非 ASCII 字节、`sub-add` 异步回复时序 | Phase 39 首个 spike | S3·F5 |
| 5 | Windows bundle 的 iconv 来源（MSYS2 libiconv 动态 / 静态、码表覆盖）与 `sub-codepage` 可用名称（`gbk` / `cp936` / `gb18030`）未核实；uchardet 是否实际链入 mpv 未验证 | Phase 41 六目标各验一次 | S2·F6 |
| 6 | libass 0.17.5 在 `-Dlibunibreak=disabled` 下的断行回退及其对 CJK 长行的影响未核实 | Phase 38 / 41 用长 CJK 行实测 | S4 |
| 7 | libass DirectWrite 引用泄漏的实际内存量级未测；堆溢出（`0268dc38`）路径是否在 fribidi 1.0.17 构建下编译了 `USE_FRIBIDI_EX_API` 未核实；master 65 提交中其它内存相关改动（cache 桶数等）未逐条评估 | Phase 38 / 42 在 Windows 观察 Private Bytes 是否随渲染线性增长 | S5·P14 |
| 8 | SUBI 七项的复现结论全部未验证；#19022 的「同位置 exact seek」恢复只来自 issue 作者步骤；#16580 是否波及 `secondary-sid` 未逐行核对；#15172 在本 bundle 是否仍可复现未知 | Phase 38 逐项探针 | S6·A3·A8·P5·P8 |
| 9 | 开放 PR #19054 / #19057 / #18911 对 v0.42.0 的可应用性只做了 hunk 上下文行号比对（一致），未实际 `patch -p1` | 命中后按裁定 G 阶梯执行时验证 | P3 |
| 10 | 软件渲染回退链下字幕走 CPU 混合（`osd_draw_on_image`），内存画像与 GPU overlay 不同，量级未测 | Phase 42 在默认 GPU 后端测，sw 单独记录并注明 `RenderBackend` | S7 |
| 11 | `mpv_kit_video` 的真实最低依赖下界要等代码落地后定稿；`mpv_kit_libs` 的下界口径（bundle pin）未裁定 | Phase 43 以 `flutter pub downgrade && flutter analyze` 定稿 | S8 |
| 12 | `dart format` 对保护面文件的改动是否在许可范围内需用户确认；pana 未计入 `test/` 下不符合格式文件的原因未核实（三包均无 `.pubignore`） | 前者 = 裁定 E；后者 Phase 43 内核对 | S9 |
| 13 | macOS SwiftPM 支持的可行性与工作量未研究；Flutter 当前版本对无 SwiftPM 的 macOS 插件是否仍要求 CocoaPods 未核实 | 裁定 D；若做则条件阶段先研究 | S10·S11 |
| 14 | pub.dev 实际部署的 pana 版本未知（源码核对基于 tag 0.23.19，实时页面逐字一致，但帮助页已改写为六类并声明评分模型会演进）；PITFALLS 侧未核对评分细则，已由 STACK 闭合 | Phase 43 发布当日复核 | S12·P10 |
| 15 | example 的形态（单文件 vs 嵌套 Flutter 应用、是否加入 workspace）未裁定；`mpv_kit_libs` 作为 hooks 包的「诚实示例」形态需需求阶段决定 | Phase 43 | S13 |
| 16 | issue / PR 状态的证据强度不均：STACK 侧仅部分实查、FEATURES 侧未重抓；PITFALLS 侧经 gh API 实查主要编号（2026-12-27）；libass issue 与未列编号仍为 CLAIMED；上游状态随时间变化 | Phase 38 启动日复核 | S14·F9 |
| 17 | 工具可得性：本机不存在名为 `code-review-graph` 的 skill，其来源与是否需安装未核实；Context7 在研究员会话不可用（无 MCP、无 CLI）；阶段 agent 无 MCP 工具 | 裁定 I；Phase 37 以「执行者」写明回退 | S15·F13 |
| 18 | STACK / PITFALLS 未走 GSD research-plan / research-store 缓存 seam（编排者限定只能写一个文件；本地源码无对应 provider）；FEATURES 存入 4 条摘要置信度（websearch MEDIUM ×2、webfetch LOW ×1、local-source LOW ×1） | 证据分级时据此打折 | S16·F13 |
| 19 | inventory 计数已由编排者核实 6 闭合（74 项；Tier 1=27 / 2=23 / 3=23；PP-S-19 未入排名表）；残余：PP-S-19 是否计入「Tier 1 对齐目标」、§10 给 PP-S-07 的短标签与正文不一致（以正文为准） | 需求阶段确认 | F1 |
| 20 | `sub-lines`「前瞻窗口」前提已被核实 1 推翻（整轨；只实现 get_lines 的驱动为 sd_ass / sd_sbr，位图无 → 属性 UNAVAILABLE）；残余：PROJECT.md Out of Scope 理由措辞需更正 | 需求阶段更正 PROJECT.md | F2·A2·P12 |
| 21 | mpv 运行期语义未实测：`sub-delay` 跨文件是否自动保持（PP-S-47）；`sub-file` 经 `loadfile options` 是否生效（CLI alias + `M_OPT_NOPROP`，影响 `open()` 文档示例 `player.dart:785`，更稳的键是 `sub-files`） | Phase 40 / 41 顺带实测 | F7·A5 |
| 22 | CLEAN 前置验证：编排者核实 F 已证伪两个候选的前提；残余：bundle 上 set 是否真重定向的运行期形状未实测、`tools/gen_options.dart` 如何区分 alias 型选项待定（仅裁定 F = 加 `@Deprecated` 时相关） | 裁定 F | F8·A4 |
| 23 | 竞品列证据强度不均：MPC-HC 整列为搜索摘要（CLAIMED，「第二字幕仅外挂」「Subresync 可同步」为单一来源）；mpv 系 GUI / IINA / VLC 是否暴露逐条导航与时间线 UNVERIFIED；PotPlayer 行为来自文本资源推断 | 不影响设计，仅影响「差异化」措辞 | F10 |
| 24 | MEM 零实测：地板（libass + provider 初始化 + 最小 SRT）、各旋钮收益与副作用、PGS 增量、sw 回退增量均无数据；1080p fixture 来源待定 | Phase 42 先测后调（裁定 H） | F11·A7·P1 |
| 25 | 能力图两处行号漂移（`ass_set_cache_limits` 实为 `sd_ass.c:290`、`ass_configure_prune` 为 286）；`cycle` 泛型命令（`command.c:7964-7980`）未逐行读 | 引用以 FEATURES / PITFALLS 实测行号为准 | F12 |
| 26 | 启动期类型化配置的形态（「最多一个值对象」vs PROJECT.md「启动期类型化配置」）需用户确认 | 裁定 C | A6 |
| 27 | 测试前提：`keep-open-pause=no` 作为规避只有源码级依据；CI hosted runner 的 CJK 字体情况未查；`vo=null` 下 `sub-text` 是否随 TICK 更新未验证 | 各阶段首个测试先钉死 | P4·P6 |
| 28 | PGS 样本来源未定：仓库只有 SRT / ASS / mov_text 生成器，FFmpeg 无 PGS 编码器；#18676 附件 `make-sup.py` 属第三方脚本，未审查、未运行 | 裁定 J；Phase 38 / 42 | P7 |
| 29 | 缩略图 worker 是否实际解码字幕轨为源码推断（CLAIMED）：`mpvPinnedWorkerOptions` 未设 `sid=no`，未测；若证实，改动走 34-09 冻结纪律 | Phase 42 实测；命中需裁定（H-iii） | P9 |
| 30 | Windows 上 mpv 对反斜杠 / Unicode 路径的处理（UTF-8 → UTF-16）未读 osdep 源码 | Phase 39 测试覆盖含空格 / 中文 / `%` 的路径 | P13 |
| 31 | 无需处理项：mpv#13381 的关闭方式与预研不一致（API 显示 2024-03-21 closed，本项目不适用，未读全部 16 条评论）；mpv_kit_video 的 Android / iOS 空壳不在范围，移动端字幕渲染不覆盖 | 仅记录 | P11·A9 |
| 32 | 子代理配额可能耗尽（`[1310]`，编排者实测） | 缺节由编排者内联补齐，不重跑全部研究 | P15 |

## Sources

### Primary (HIGH confidence — VERIFIED，本轮直接阅读)
- vendored mpv 0.42.0（`D:/mpv_kit/native/mpv`，路径相对该目录）: `sub/{sd_ass.c, dec_sub.c, sd_lavc.c, osd.c, osd_libass.c, ass_mp.c, filter_sdh.c, filter_regex.c, filter_jsre.c, packer.c}`、`player/{command.c, client.c, loadfile.c, playloop.c, video.c, sub.c}`、`options/{options.c, m_option.h}`、`misc/{charset_conv.c, language.c, path_utils.c, node.c}`、`stream/{stream_memory.c, stream_file.c}`、`demux/{demux_lavf.c, demux_mkv.c, demux.c}`、`video/out/{vo_gpu_next.c, vo_libmpv.c, libmpv_sw.c}`、`meson.build`、`DOCS/man/{options,input,mpv}.rst` — 能力 → 原语映射、TICK 与去重、选择副作用、补丁机制。
- libass 0.17.5 tag 源码（GitHub raw）: `libass/{ass.c, ass_render.c, ass_render.h, ass_render_api.c, ass_cache.c}` — `ass_prune_events`、`ass_step_sub`、缓存上限；`compare/0.17.5...master`（65 提交）。
- 仓库: `native/build/{deps.sh, build.sh, ffmpeg.sh}`、`native/patches/UPSTREAM.md`、`tools/{check_patches.sh, pin_bundles.dart, gen_options.dart, make_format_samples.sh}`、`.github/workflows/{native-verify.yml, release.yml}`、三包 `pubspec.yaml` / `analysis_options.yaml`、`packages/mpv_kit/lib/src/{player/{player.dart, models.dart, resume_options.dart}, core/mpv.dart, generated/{options.dart, catalog.dart}, thumbnail/worker_options.dart}`、`packages/mpv_kit/test/{api_freeze, api_surface, player, thumbnail}_test.dart`、`packages/mpv_kit_video/lib/mpv_kit_video.dart`、`packages/mpv_kit_libs/lib/src/bundles.dart`、`packages/mpv_kit/CHANGELOG.md`；本地只读 `dart format --output=none --set-exit-if-changed`（Dart 3.14.3）。
- GitHub REST API（2026-12-27，经本地代理）: `libass/libass`、`mpv-player/mpv`、`harfbuzz`、`fribidi` 的 `releases/latest` 与 `compare`；mpv issue / PR #19022、#19050、#19053、#19054、#19057、#16580、#18676、#18911、#15172、#18532、#18856、#18286、#13381、#18395、#18991、#18871、#18990、#19009、#19042、#19043、#14800、#15773、#9585 — issue / PR 状态一手。
- pana 源码 tag 0.23.19（`lib/src/report/{multi_platform.dart, documentation.dart, template.dart, static_analysis.dart}`、`lib/src/{maintenance.dart, sdk_env.dart}`）与 pub.dev `/help/scoring`、`/packages/mpv_kit_video/score` 实时页 — 评分机制。
- 编排者核实事实 1–8（本文件事实基线）；编排者实测（keep-open、双 DLL、worker 解码线程、push 带祖先、`--latest`、Mimosa 不完整、挂起进程、子代理配额）；综合时只读核对 `.planning/milestones/v0.1.10-phases/36-rel/36-GATE.md:183-188`（v0.1.10 实际发布顺序与 pin 先推后发）。

### Secondary (MEDIUM confidence — VERIFIED(输入) / 继承)
- 编排者预研文档 `.planning/tmp/v0111-pre/{potplayer-subtitle-inventory, mpv-subtitle-source-map, community-subtitle-research}.md` — PotPlayer 74 项行为清单（净室文本资源）、能力图、跨播放器 API 形态调查；其中「前瞻窗口」说法已被源码推翻。`.planning/PROJECT.md`（v0.1.11 节 + Constraints + Key Decisions）；mpv 手册在线版（交叉核对 `sub-lines` 措辞）。

### Tertiary (LOW confidence — CLAIMED / UNVERIFIED)
- MPC-HC 相关搜索摘要；libass issue #292 / #816 与「0.17.6」跟踪；seam 对 webfetch 记 LOW 的上游源码抓取。见「覆盖缺口（必须向下传递）」全部 32 条。

---
*Research completed: 2026-12-27*
*Ready for roadmap: yes — 需求定稿以 A–J 裁定为前提*
