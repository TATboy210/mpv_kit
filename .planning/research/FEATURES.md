Replaces the v0.1.10-era FEATURES.md (dated 2026-12-04)

# Feature Research

**Domain:** Flutter 桌面 libmpv 插件（mpv_kit）v0.1.11 新功能——字幕薄拼接 API（轨道管理与双字幕 / 同步与导航 / 样式 + 加载策略 + 过滤器）+ 社区字幕问题根治 + 250 MiB 字幕开启硬门 + v0.1.11 发布
**Researched:** 2026-12-27
**Confidence:** MEDIUM — 等级取自 seam：本轮唯一做过多来源交叉核对的 web 来源 `classify-confidence --provider websearch --verified` = MEDIUM；`webfetch`（libass 上游源码抓取）seam 记 LOW；research-plan 把 3 个问题路由到 `context7`，但本会话无该 MCP 工具，改为直接读 vendored mpv 0.42.0 与上游 libass 0.17.5 tag 源码。主体证据是本地一手源码，seam 无对应 provider。

**范围与标注约定：** 只覆盖 v0.1.11 新增字幕面；既有能力（播放核心、playlist、缩略图、截图、Anime4K、hwdec、RenderBackend）与既有字幕 API 视为既定依赖，不重研。行号相对 `native/mpv/`（mpv 0.42.0）；`command.c` = `player/command.c`，`options.c` = `options/options.c`，`osd.c` = `sub/osd.c`。证据标注：**VERIFIED** = 本轮直接读到源码 / 手册 / 仓库 Dart；**VERIFIED(输入)** = 本轮读到的编排者预研文档（inventory / 能力图 / 社区研究），非本轮重新抓取；**CLAIMED** = 第三方转述（搜索摘要、issue 标题）；**UNVERIFIED** = 未能确认。VERIFIED 只表示「读到了」，未在真实 bundle 上跑过。复杂度：LOW < 1 个 plan，MEDIUM 1–3 个 plan，HIGH ≥ 1 个 phase。「Win 受限」= 是否依赖 Windows 构建里不可用的能力：`sub-filter-regex`（`HAVE_POSIX = not win32`，sub/sd_ass.c:106-108 + meson.build:332）、`sub-filter-jsre`（sub/sd_ass.c:109-111，bundle `-Djavascript=disabled`）、SRV3（subrandr，meson.build:373）——VERIFIED。

## Feature Landscape

### Tier 1 → mpv 原语 → 薄 API 对照表（核心）

Tier 1 = inventory §10 标为 1 的 27 项，加 PP-S-19（正文映射 direct，但 §10 排名表漏排，见「覆盖缺口」1）。按 PP 号排序。**27 项中没有任何一项 Win 受限**（都不依赖 regex / jsre / SRV3），末列只写既有 API 依赖。「仅包装」= 包装命令 / 属性 / 选项；「需值对象」= 落到唯一的零逻辑 `SubtitleStyle`。

| PP 项 | 功能 | 预期行为（用户视角） | mpv 0.42.0 原语 | 薄 API 形态建议 | 复杂度 | 既有 API 依赖；Win 受限 |
|---|---|---|---|---|---|---|
| PP-S-01 | 加载字幕 | 选文件后立即显示并选中 | `sub-add <url> select [title] [lang]`（command.c:7754-7772；实现 6742-6806，选中即 `mp_switch_track`） | 扩展 `addSubtitle(url, {select, title, lang, flags, cached})`，只增命名参数（仅包装） | LOW | 已有 `addSubtitle`（player.dart:1264）；否 |
| PP-S-02 | 追加字幕不切换 | 加入可选轨，当前字幕不变 | `sub-add <url> auto`（同上；auto = `no_default`，command.c:6779） | 已有 `addSubtitle(url, select: false)`（仅包装） | LOW | —；否 |
| PP-S-04 | 重载字幕 | 外部改完文件后手动重载生效 | `sub-reload [id]`（command.c:7821-7826；实现 6825-6874：仅带 `external_filename` 的外挂轨可重载，6841；移除 + 重加 + 强制切到新轨，6871） | `reloadSubtitle([int? id])`（仅包装；#16580 若命中，包装层读回 sid 后恢复） | LOW | 依赖 `MpvTrack.externalFilename`；否 |
| PP-S-05 | 循环字幕轨 | 每按一次切到下一条 | 属性 `sid`（RW，command.c:4832）+ `track-list`；或泛型 `cycle sid [down]`（command.c:7964-7980，能力图） | 可选便捷 `nextSubtitleTrack({reverse})`；App 也可直接遍历 `tracks`（仅包装） | LOW | 已有 `tracks` / `subtitleTrack`；否 |
| PP-S-06 | 选定主字幕轨 | 列表点选即切换 | 属性 `sid`（RW，command.c:4832） | 已有 `selectTrack(MpvTrackType.sub, id)`（仅包装） | LOW | CLEAN：`unknown → sid` 映射（player.dart:1260）待验证；否 |
| PP-S-07 | 循环次字幕 | 每按一次换下一条次字幕 | 属性 `secondary-sid`（RW，command.c:4833-4834）；`cycle secondary-sid [down]` | 可选便捷 `nextSecondarySubtitleTrack({reverse})`（仅包装） | LOW | 依赖 PP-S-19；否 |
| PP-S-13 | 外挂自动匹配范围 | 仅同名 / 模糊 / 目录内全部 | 选项 `sub-auto` = no / exact / fuzzy / all（options.c:743-744，默认 exact）；同名 + 语言后缀加权（external_files.c:134-168，能力图）；重扫 `rescan-external-files`（command.c:7840-7849） | 已有 `MpvOptions.subAuto`（options.dart:4963），经 `Player.open(options:)`（player.dart:805）或启动选项；加 `rescanExternalFiles({keepSelection})`（仅包装） | LOW | 扫描只在 file load 发生，运行期改选项须重扫；否 |
| PP-S-14 | 额外字幕目录 | 多目录按序查找 | 选项 `sub-file-paths`（options.c:736；相对媒体目录、无逐文件模板，mpv#9767 CLAIMED） | 已有 `MpvOptions.subFilePaths`（options.dart:5076）（仅包装） | LOW | —；否 |
| PP-S-17 | 仅强制事件 | 只显示 forced 字幕事件 | 选项 `sub-forced-events-only`（options.c:308；位图格式专用，文本字幕会全空，能力图） | 已有 `MpvOptions.subForcedEventsOnly`（options.dart:5207）；文档标注限制 | LOW | —；否 |
| PP-S-18 | 字幕编码 | 乱码时指定编码即恢复 | 选项 `sub-codepage`（demux/demux_lavf.c:112；默认 auto；前缀 `+` 强制，misc/charset_conv.c:104；auto 走 uchardet，bundle 已拉取，native/build/deps.sh:503-506） | 已有 `MpvOptions.subCodepage`（options.dart:5042），按文件经 `open(options:)` 传 | LOW | 只作用于带字符集探测的文本字幕路径；iconv 名称待实测；否 |
| PP-S-19 | 启用 / 加载次字幕 | 两条字幕同时显示、位置分开 | 属性 `secondary-sid`（RW，command.c:4833-4834；options.c:641） | 新状态 `secondarySubtitleTrack` + `selectSecondarySubtitleTrack(int?)`（仅包装） | MED | `MpvTrack` 必须补 `mainSelection`：主 / 次轨 `selected` 同为 true（loadfile.c:871-876），现有字段分不出主次；位图轨作次字幕固定位置并与主字幕重叠（手册）；否 |
| PP-S-20 | 次字幕位置 / 缩放 | 上下分开、大小独立 | 选项 `secondary-sub-pos`（0–150，options.c:385）、`secondary-sub-scale`（0–100，options.c:387，0.42 新增） | 已有 `MpvOptions.secondarySubPos` / `secondarySubScale`（options.dart:4604 / 4614）（仅包装） | LOW | 位图字幕不可重定位（手册）；否 |
| PP-S-22 | 两条次字幕间切换 | 只在最相关的两条间来回 | 同 PP-S-07；「仅两条」mpv 无对应 | 只交付循环，两候选筛选留给 App（仅包装，降级） | LOW | 依赖 PP-S-07；否 |
| PP-S-24 | 显示 / 隐藏 | 隐藏但保留轨道选择 | 选项 / 属性 `sub-visibility`（options.c:388） | 已有 `subtitlesVisible` / `setSubtitlesVisible`；次字幕补 `secondarySubtitlesVisible`（`secondary-sub-visibility`，options.c:389）（仅包装） | LOW | —；否 |
| PP-S-34 | 粗体开关 | 一键加粗 | 选项 `sub-bold`（osd.c:69；默认样式） | `SubtitleStyle.bold`（需值对象） | LOW | 依赖 `sub-ass-override` 档位；否 |
| PP-S-35 | 字号 ± | 每按一次放大 / 缩小一档 | 选项 `sub-scale`（0–100 倍率，options.c:386）或 `sub-font-size`（1–9000，osd.c:49）；步长 mpv 无 | `SubtitleStyle.fontSize` + `MpvOptions.subScale`；步长在 App（需值对象） | LOW | 手册注 `sub-scale` 对 ASS「可能渲染不正确」；mpv#9585 CLAIMED；否 |
| PP-S-36 | 字体样式字段 | 字体 / 颜色 / 描边 / 间距 / 边距一处设置处处生效 | 默认文本样式表（osd.c:47-77）：`sub-font`、`sub-color`、`sub-outline-color`、`sub-back-color`、`sub-outline-size`、`sub-shadow-offset`、`sub-spacing`、`sub-margin-x/y`、`sub-align-x/y`、`sub-blur`、`sub-italic` | 唯一值对象 `SubtitleStyle`（零逻辑，`toOptions()`；先例 `resume?.toOptions()`，player.dart:154）（需值对象） | MED | 依赖 `sub-ass-override`；不含第二描边 / Scale XY / Charset；否 |
| PP-S-37 | 样式覆盖四档 | 用字幕自带样式 / 只覆盖默认 / 全覆盖 / 只覆盖字体名 | 选项 `sub-ass-override` = no / yes / scale / force / strip（options.c:390-396，UPDATE_SUB_HARD）；「只覆盖字体名」= force + `sub-ass-style-overrides` 仅含 FontName（inventory §12）；手册注 force「容易破坏渲染」 | 四档枚举（先例 `MpvReplayGain` + `.value`，player.dart:1244-1246）或 `MpvOptions.subAssOverride`（options.dart:4884）（仅包装） | LOW | 运行期切换 = 解码器重建 → SUBI #19022；#14800 CLAIMED（force 下 overrides 被忽略）；否 |
| PP-S-40 | 不透明框描边 | 背景块样式 | 选项 `sub-border-style` = outline-and-shadow / opaque-box / background-box（osd.c:56-57） | `SubtitleStyle.borderStyle`（需值对象） | LOW | —；否 |
| PP-S-42 | 外部字体目录 / 内嵌字体 | 特殊字体不回退成默认字 | 选项 `sub-fonts-dir`（osd.c:75-76）、`embeddedfonts`（options.c:332）；均 UPDATE_SUB_HARD | 已有 `MpvOptions.subFontsDir`（options.dart:5199），建议只在启动期设置（仅包装） | LOW | 运行期切换触发解码器重建（SUBI #19022 族）；无单文件字体 API；否 |
| PP-S-45 | 同步 ±（步长可配） | 按键以固定步长提前 / 推后 | 属性 `sub-delay`（RW，秒，command.c:4835；options.c:382）；步长 mpv 无，属 API 参数 | 已有 `subtitleDelay` / `setSubtitleDelay`；可选 `adjustSubtitleDelay(Duration delta)`（仅包装） | LOW | 次字幕对应 `secondary-sub-delay`（command.c:4836-4837）；否 |
| PP-S-46 | 复位同步 | 立即回到 0 | `sub-delay` 设 0 | 已有 `setSubtitleDelay(Duration.zero)`（仅包装） | LOW | —；否 |
| PP-S-47 | 同步全程有效 | 一次调整对整个文件生效 | `sub-delay` 为全局选项（options.c:382），不按事件 | 无需新 API；「保持到下一文件」（zh 标签语义）属 App 状态 | LOW | 跨文件是否自动保持 UNVERIFIED；否 |
| PP-S-51 | 直接输入同步值 | 填毫秒即生效 | 属性 `sub-delay`（秒，double） | 已有 `setSubtitleDelay(Duration(milliseconds: x))`（仅包装） | LOW | —；否 |
| PP-S-53 | 跳到上一条 / 下一条 / 当前字幕 | 画面跳到该条字幕起点 | 命令 `sub-seek <skip> [primary / secondary]`（command.c:7724-7734；实现 6390-6438，seek 分支 6428：精确 seek 到事件边界）；「当前」= 读 `sub-start` 后 seek | `seekToSubtitle(int count, {secondary})`（仅包装） | LOW | 见「同步与导航」节；否 |
| PP-S-58 | 复制当前字幕 | 一键复制到剪贴板 | 属性 `sub-text`（RO，command.c:4843-4844） | 已有 `subtitleText`（player.dart:626）；剪贴板写入在 Flutter 侧，不新增 API / 依赖 | LOW | —；否 |
| PP-S-72 | LRC 歌词 | .lrc 当字幕显示 | `sub-auto-exts` 默认含 lrc（options.c:745；默认表 1119-1140，能力图） | 无需新增 API（被动支持）；歌词专用渲染路径无 mpv 对应，剔除 | LOW | —；否 |
| PP-S-74 | 轨道列表 / 元数据 | 菜单显示标题、语言、外挂标记 | `track-list` 键：`image`（command.c:2159）、`forced`（2162）、`external`（2168）、`main-selection`（2170；order 0 / 1，2136-2144）、`external-filename`（2171） | `MpvTrack` 补 `forced` / `isImage` / `externalFilename` / `mainSelection`（仅包装，模型） | LOW | 二级字幕 / 重载 / App 侧门控的前置；否 |

严格意义上 Tier 1 没有 `none` 项。但下列 **PotPlayer 完整预期行为里的子部分没有 mpv 对应能力**，必须从交付面剔除或降级，否则等于承诺做不到的事：

| PP 项 | 无 mpv 对应能力的子部分 | 处置 |
|---|---|---|
| PP-S-04 | 自动监视字幕文件变化并重载（inventory 记为 PP-S-04b，Tier 2） | 剔除；只交付手动 `reloadSubtitle`，文档给「App 侧文件监视 + 调用」配方 |
| PP-S-22 | 「只在两条之间循环」的两候选限制 | 剔除；只交付 `cycle secondary-sid` |
| PP-S-18 | PotPlayer 的按文件编码对话框与人工兜底 UI | 剔除；只交付 `sub-codepage` 选项 |
| PP-S-47 | zh 语义「保持到下一文件」的跨文件保持 | 不进引擎；App 保存并重设 `sub-delay` |
| PP-S-36 | 第二描边、Scale X/Y、Charset 字段 | `SubtitleStyle` 不含这些字段 |
| PP-S-42 | 单个字体文件选择器 | 只有目录 `sub-fonts-dir`；App 把字体放进目录 |
| PP-S-72 | PotPlayer「Built-in Lyrics」歌词专用渲染 | 剔除；lrc 仅作普通文本字幕 |
| PP-S-58 | 写入系统剪贴板 | Flutter 侧 `Clipboard`；引擎零新增依赖 |
| PP-S-17 | 对文本字幕的 forced 过滤 | 做不到（位图专用）；文档标注 |
| PP-S-19 / 20 | 位图字幕作次字幕时的重定位与避让 | mpv 限制：固定位置、与主字幕重叠（手册）；API 文档写明「双字幕只有文本轨可靠」 |

### Table Stakes (Users Expect These)

用户对「libmpv 后端的 Flutter 播放器字幕功能」的默认预期。参照系 = 跨播放器 API 形态调查（community §C）：轨道选择与外挂添加几乎人人有，延迟很常见，缺了会被当成残缺。

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| 轨道枚举与选择（内嵌 + 外挂，含语言 / 标题 / forced / 位图标记） | 除 video_player / fvp 外，被调查的播放器与 Flutter 包全部提供（§C） | LOW | PP-S-05 / 06 / 74；`track-list` command.c:2147-2224；现状缺 `forced` / `image` / `external-filename`（models.dart:23-61） |
| 加载 / 追加外挂字幕 | 全员有（§C）；video_player 只有单个 `closedCaptionFile` | LOW（已有） | PP-S-01 / 02；`sub-add` command.c:7754-7772；player.dart:1264 |
| 移除外挂字幕 | 有加必有减；缺它只能重开文件 | LOW | `sub-remove [id]` command.c:7814-7815（无单独 PP 项，SUBT 目标点名） |
| 显示 / 隐藏 | 隐含预期；PotPlayer Alt+H | LOW（已有） | PP-S-24；`sub-visibility` options.c:388；player.dart:1268 |
| 同步延迟 ± / 复位 | §C：VLC、libvlc、mpv 系、SMPlayer、IINA、flutter_vlc_player 有；video_player / chewie / better_player 无 | LOW（已有） | PP-S-45 / 46 / 51；`sub-delay` command.c:4835；player.dart:1272 |
| 基础样式（字体 / 字号 / 颜色 / 描边 / 位置） | 用户默认「字幕样子能调」；chewie / better_player 是在 Flutter 侧自绘实现 | MED | PP-S-34 / 35 / 36 / 40；样式表 osd.c:47-77 |
| 当前字幕文本（供 UI、复制、翻译接入） | 字幕栏 / 复制 / 学习类 App 的基础输入 | LOW（已有） | PP-S-58；`sub-text` command.c:4843（每 TICK 一个字符串，轻量）；player.dart:626。**不是** `sub-lines`：后者每次读取 O(事件总数)，见 Differentiators |
| 同名自动加载 + 语言优先 | 把 .srt 放在视频旁就「应该」出现 | LOW（选项已有） | PP-S-13 / 14；`sub-auto` options.c:743、`slang` options.c:646、`subs-fallback` options.c:652 |
| 非 UTF-8 编码（GBK 等） | 中文市场硬需求；Flutter 包都没有专用 API（media_kit / flutter_vlc_player 仅可经裸属性触及，§C） | LOW（选项已有） | PP-S-18；`sub-codepage` demux/demux_lavf.c:112 |

### Differentiators (Competitive Advantage)

少见的加分项。全部是 mpv 原生能力的薄包装，没有一项需要新逻辑。

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| 双字幕（任意轨作次字幕，独立 delay / pos / scale / visibility） | §C：只有 mpv 系与 IINA；Flutter 包全无；MPC-HC 仅限外挂（CLAIMED） | MED | PP-S-07 / 19 / 20 / 22；`secondary-sid` options.c:640-641；成对选项 options.c:382-389；主次靠 `main-selection` 区分（command.c:2136-2144） |
| `memory://` 内存字幕 | App 把翻译 / Whisper / 网络取回的字幕文本直接喂引擎，零临时文件、零解析 | LOW | `memory://` player/loadfile.c:974-975；`sub-add` 的 title / lang 覆盖 command.c:6796-6801；探测行为待实测 |
| 逐条导航 `sub-seek` / `sub-step` | 语言学习与精看的「跳到下一句 / 上一句」 | LOW | PP-S-53；command.c:7713-7734、6390-6438 |
| 字幕时间线 `sub-lines`（外挂文本字幕为全量事件） | App 不写解析器即可拿到整份字幕做书签 / 搜索 / 学习列表 | HIGH | 代码量小、验证成本占主导：每次读取 O(事件总数) 且与播放位置无关（sd_ass.c:1031-1066 逐条 plaintext 转换 + talloc 分配；sub/dec_sub.c:622-637 两次 `qsort`；command.c:3582-3596 转 node 数组）；空轨 = `qsort(NULL, 0)`（#19053）→ **只能显式 getter**，纳入则依赖 SUBI 先验证；与 MEM 旋钮互斥 |
| 当前事件边界 `sub-start` / `sub-end` | 「重复本句」与字幕高亮同步的原料 | MED | command.c:4848-4855；通知挂 TICK，需节流；PP-S-56（Tier 2）的 ab-loop 原料 |
| ASS 样式覆盖四档（含「只覆盖字体名」） | 保留特效字幕原貌的同时换字体 | LOW | PP-S-37；options.c:390-396 |
| SDH 过滤（去听障注释） | 英文 SDH 字幕转纯净版，零依赖 | LOW | PP-S-33（Tier 2，SUBY 点名）；`sub-filter-sdh` / `-harder` / `-enclosures` sub/sd_ass.c:77-79；过滤器表 sub/sd_ass.c:105，无构建依赖 |
| 位图字幕（PGS / VobSub）原生渲染与缩放选项 | 蓝光字幕直接可放 | LOW（选项已有） | `stretch-dvd-subs` / `stretch-image-subs-to-screen` / `image-subs-video-resolution` options.c:309-311 |
| 编码自动识别（uchardet）+ 强制覆盖 | 乱码字幕多数情况无需用户手选编码 | LOW（选项已有） | PP-S-18；charset 链 misc/charset_conv.c:101-137（能力图） |

### Anti-Features (Commonly Requested, Often Problematic)

常被要求、但不该做进引擎的字幕功能。共同点：mpv 0.42.0 映射为 none，需要网络 / 密钥 / ML / 文件写回 / UI 中的至少一样，且被调查的每一个播放器都把它放在引擎之外。

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| 在线字幕搜索 / 下载 / 上传（PP-S-62 / 63） | 最大痛点之一；PotPlayer、IINA、SMPlayer、VLC、MPC-HC 都有 | 网络、账号、API key，Provider 接口常变；实现全在引擎之外：PotPlayer = AngelScript 扩展 + `HostUrlGetString`，IINA = 插件，SMPlayer = `src/findsubtitles/`，VLC = VLSub 扩展；Flutter 包无一内置（§C） | App 侧 HTTP 取回 → `addSubtitle(path)` 或 `addSubtitle('memory://…')` |
| 在线 / 本地翻译（PP-S-64） | 看外语字幕的刚需 | 外部服务或本地模型、密钥计费、缓存并发；§C 被调查的播放器 / 引擎无一在引擎层提供翻译 API，PotPlayer 的翻译也是 App 内的扩展脚本 | App 监听 `subtitleText` → 翻译 → 以 `memory://` 加载为次字幕 |
| Whisper 自动字幕（PP-S-65） | 无字幕视频的兜底 | 模型与 ML 运行时；PotPlayer 外挂 `Module\Whisper` 三个运行时目录且声明「不参与转换」；bundle 体积与许可面剧增 | App 侧生成字幕文本 → `addSubtitle` |
| 字幕浏览器 / 编辑器（PP-S-54 / 55） | 学习与校对 | UI + 文件写回；mpv 无写文件能力；引擎做 UI 违背薄拼接 | 引擎只供原料：`getSubtitleLines()` + `sub-start` / `sub-end`；列表 / 编辑 / 保存全在 App |
| TTS 朗读（PP-S-59） | 听力与无障碍 | 需要平台 TTS 依赖，违反零新增依赖 | App 监听 `subtitleText` 自行朗读 |
| 合并字幕（PP-S-03） | 双语字幕并成一条 | 需解析 + 重写时间轴；mpv 映射 none | 用双字幕（PP-S-19）并排显示，或 App 拼接后走 `memory://` |
| 两点同步 / 从下一位置起生效（PP-S-48） | 渐进漂移的字幕 | 需改写字幕流；inventory 明确 Dart 侧无法忠实伪造 | `sub-delay` + `sub-speed` 做整体线性校正（PP-S-49，Tier 2 近似） |
| 应用同步到文件 / 另存 / 转格式（PP-S-66–68） | 把调好的字幕存下来 | 纯文件 IO + 格式转换，属编辑器范畴 | App 侧；引擎只暴露 `subtitleDelay` 快照 |
| Dart 侧字幕解析或 Flutter 自绘字幕层 | 想绕过 libass 自定义渲染 | 重复 mpv 已有能力，丢失 ASS / 位图字幕保真度，与 MEM 目标相悖 | 走 mpv 样式选项；自绘仅限 App 用 `subtitleText` |
| 为 jsre / SRV3 改 libmpv 构建配方 | 想要正则过滤与 YouTube 字幕 | 用户裁定冻结配方；触发六目标重建 + 供应链门 + 保护面复验 | 文档标注不可用；正则过滤仅非 Windows |

**App 侧接入点（引擎必须留出的全部东西）：** 写入 = `addSubtitle('memory://…', title: …, lang: …)`（无文件名可猜语言与标题，必须显式传，command.c:6789-6801）；读取 = `subtitleText` 流（已有）与（若纳入）`getSubtitleLines()`。两者都是 `sub-add` / `sub-text` 的薄包装，不含解析、网络、UI。

## 「同步与导航」组（SUBS）单列：纳入与否对阶段划分的影响

PROJECT.md 把「同步与导航」标为「范围待需求阶段确认」。本组不是铁板一块：前 3 项就是 Tier 1 对齐目标本身，时间线（S4）才是真正可取舍、且会引入阶段依赖的部分。

| # | 组成项 | 对应 PP | mpv 原语 | 现状 | 新增量 | 复杂度 |
|---|---|---|---|---|---|---|
| S1 | 延迟 ± / 复位 / 直接输入 | PP-S-45 / 46 / 47 / 51（Tier 1） | `sub-delay`（command.c:4835；options.c:382） | 已有 `subtitleDelay` / `setSubtitleDelay` | 文档与测试；次字幕 `secondary-sub-delay`（command.c:4836-4837）状态绑定 | LOW |
| S2 | 字幕速率 / FPS 换算 | PP-S-49（Tier 2） | `sub-speed`（command.c:4838；options.c:307；作用于全部字幕，sub/dec_sub.c:103） | 已有 `MpvOptions.subSpeed`（options.dart:5422） | 可选 `subtitleSpeed` 状态绑定 | LOW |
| S3 | 逐条导航 | PP-S-53（Tier 1） | `sub-seek` / `sub-step`（command.c:7713-7734；实现 6390-6438） | 无（raw `player.mpv.command` 可达） | `seekToSubtitle(count)` / `stepSubtitle(count)` | LOW |
| S4 | 时间线状态 | 无 Tier 1 对应（PP-S-52 / 54 / 55 / 57 都是 Tier 2–3） | `sub-start` / `sub-end`（command.c:4848-4855）、`sub-lines`（command.c:4856-4857） | 无 | `subtitleStart` / `subtitleEnd` 状态（节流）+ 显式 getter `getSubtitleLines()`（不得绑定） | HIGH |
| S5 | 文本输出（复制 / App 侧翻译） | PP-S-58（Tier 1） | `sub-text`（command.c:4843）、`sub-text/ass`（别名行 4847） | 已有 `subtitleText` | 仅文档 | LOW |

`sub-step` 与 `sub-seek` 共用实现，先找相邻事件边界，然后分叉：`sub-step` 改 `sub-delay`、画面不动（command.c:6410-6417）；`sub-seek` 把画面精确 seek 到该边界（command.c:6428），无视频轨时追加额外偏移。两者在未初始化播放时失败，无字幕或无 PTS 时静默无操作。边界查找靠 libass `ass_step_sub`，返回相对偏移，无事件返回 0（libass ass.c:1721-1768，curl 直读上游 tag 源码；seam 对 webfetch 记 LOW）。

S4 之所以是 HIGH：包装代码本身很小，但 (a) `sub-lines` 每次读取 O(事件总数)、与播放位置无关，只能做成按需拉取的显式 getter，不能作为持续观察的绑定属性；(b) 空轨时 `sub_get_lines()` 的两次 `qsort` 收到 `qsort(NULL, 0, …)`（sub/dec_sub.c:622-637，mpv#19053 的结构，VERIFIED；各平台 libc / CRT 上的实际行为 UNVERIFIED）；(c) 通知挂 TICK 需要节流设计；(d) 与 MEM 旋钮互斥需要实测。

**范围 A「只对齐 Tier 1」= S1 + S3 + S5。** 阶段划分：不需要独立阶段，并入 SUBT 即可（都是 command / property 包装），约 +2–3 个 plan；不引入 SUBI 依赖，MEM 与 SUBS 零耦合，`sub-ass-prune-delay` 可自由启用。代价：PROJECT.md 里「绑定 sub-start / sub-end / sub-lines 时间线状态」被推迟。

**范围 B「Tier 1 + 时间线」= A + S2 + S4。** 阶段划分：S4 需要独立阶段，并且 **SUBS 依赖 SUBI 先验证 #19053**（时间线纳入 v0.1.11 的前置）；同时与 MEM 耦合：`sub-ass-prune-delay` 一旦启用，libass 会真的删除旧事件（libass ass.c:1389-1421，由渲染器调用 ass_render.c:3439-3440），`sub-lines` 就退化为「保留尾窗」，向后 `sub-seek` / `sub-step` 的可达范围也可能被裁（源码推断，需实测）。路线图必须让「范围裁定 + prune 实测」先于 MEM 调优结论，或把时间线明确文档为「尽力而为：外挂文本字幕全量，其余为已解码部分」。

**建议：** 需求阶段向用户拆成两问。Q1：S1 / S3 / S5 属 Tier 1 对齐目标（27 项里的 5 项），不纳入则「看齐 PotPlayer」少一块，建议纳入。Q2：S4（可加 S2）超出 Tier 1，纳入则 +1 阶段、依赖 SUBI 的 #19053 结论并引入 MEM 耦合，由用户裁定。无论哪种，`player.mpv.command(['sub-seek', 1])` 与 `MpvOptions.subSpeed` 始终可达，能力不丢失。

## Feature Dependencies

```
[MpvTrack 补字段 forced / isImage / externalFilename / mainSelection]
    └──enables──> [secondarySubtitleTrack 选择]      (主 / 次轨 selected 同为 true，靠 mainSelection 消歧)
    └──enables──> [reloadSubtitle]                    (只有带 externalFilename 的轨可重载)
    └──enables──> [App 侧：forced / 位图 / 语言 过滤与门控]

[addSubtitle(title, lang, flags, cached)]
    └──enables──> [memory:// 内存字幕]                (无文件名可猜 → title / lang 必填)

[SubtitleStyle 值对象]
    └──requires──> [sub-ass-override 档位]             (决定样式是否作用于 ASS 字幕)

[sub-ass-override / sub-ass-style-overrides / embeddedfonts / sub-ass]  (UPDATE_SUB_HARD)
    ──runtime change──> [字幕解码器重建] ──risk──> [SUBI mpv#19022 / #19050]

[时间线 S4：subtitleStart / subtitleEnd / getSubtitleLines()]
    ├──requires──> [TICK 通知节流]                     (command.c:4936-4949)
    └──requires──> [SUBI 先验证 #19053]                (sub-lines 空轨 = qsort(NULL, 0))
[sub-lines 全量时间线] ──conflicts──> [sub-ass-prune-delay（MEM 旋钮）]

[sub-filter-regex] ──unavailable on──> [Windows 构建]
[sub-filter-jsre / SRV3] ──unavailable──> [冻结的构建配方]

[SUBT / SUBY / SUBS API 冻结] ──blocks──> [REL：dartdoc / example / pub 页面]
[SUBI 验证结论] ──shapes──> [reloadSubtitle / sub-ass-override / sub-lines 的包装守卫]
```

### Dependency Notes

- **二级字幕 / 重载 / 门控依赖 `MpvTrack` 补字段：** 这些键都在 `track-list` 里（command.c:2159-2172），现状模型只解析了 `external`（models.dart:55）。必须最先做，否则其余功能无法在 Dart 侧表达。
- **`secondarySubtitleTrack` 依赖 `MpvTrack.mainSelection`：** 主、次两条字幕轨的 `track->selected` 同为 true（loadfile.c:871-876；同一条轨不能同时占两个 order，loadfile.c:831-835），现有 `MpvTrack.selected` 分不出主 / 次；只有 `track-list` 的 `main-selection`（= order，0 = 主、1 = 次，未选则不可用；command.c:2136-2144、2170）能消歧。VERIFIED。
- **`sub-add` 不返回轨道 id（command.c:7754-7772）：** 「加载为次字幕」需要从随后的 `tracks` 变更里按 `externalFilename` 认领新轨，再置 `secondary-sid`；且 `sub-add` / `sub-reload` / `rescan-external-files` 都是 spawn_thread 异步命令。
- **`SubtitleStyle` 依赖 `sub-ass-override` 语义：** 手册（VERIFIED）：`no` = 完全按字幕脚本；`yes` = 应用 `--sub-ass-*` 覆盖；`scale`（默认）= yes + `sub-scale`；`force` = 再强制全部 `--sub-*`，「容易破坏渲染」；`strip` = 剥掉全部 ASS 标签。纯文本字幕（SRT 等）始终用默认样式。`SubtitleStyle.apply()` 必须文档化「对 ASS 字幕是否生效取决于档位」。
- **四档枚举是否算「第二个值对象」：** 用户裁定只允许一个零逻辑 `SubtitleStyle`；四档枚举沿用 `MpvReplayGain` 先例（player.dart:1244-1246），也可只用 `MpvOptions.subAssOverride`，由需求阶段裁定。
- **时间线依赖 TICK 节流：** `sub-text` / `sub-start` / `sub-end` / `sub-lines` 的变更通知全挂在 `MPV_EVENT_TICK` 上（command.c:4936-4949），按渲染帧率突发。现状 `sub-text` 是无节流 `_bind`（player.dart:230），`time-pos` 有 100 ms 节流先例（player.dart:188-210），`sub-start` / `sub-end` 可沿用。
- **`sub-lines` 只能拉取、且依赖 SUBI 先验证 #19053：** 读取成本 = O(字幕事件总数)、与播放位置无关——sd_ass.c:1031-1066 遍历整条 `ASS_Track` 并逐条做 plaintext 转换 + talloc 分配，sub/dec_sub.c:622-637 无条件两次 `qsort` + 去重，command.c:3582-3596 再整体转 node 数组。**不得 `_bind`**，只做显式 getter；空轨的 `qsort(NULL, 0)` 在各平台 libc / CRT 上的行为 UNVERIFIED，S4 纳入则 SUBS 必须排在 SUBI 的 #19053 验证之后。
- **`sub-lines` 与 MEM 互斥：** 见「同步与导航」范围 B。`sub-ass-prune-delay` 默认 -1 = 整条 ASS track 驻留内存（options.c:342；sub/sd_ass.c:286）。
- **`reloadSubtitle` 依赖 SUBI #16580：** 源码可见 reload = 移除 + 重加 + 强制切到新轨（command.c:6841-6871）；`sid` 数值是否变化、`secondary-sid` 是否漂移待实测。命中则包装层前后恢复选择——这是全 API 唯一可能需要的守卫逻辑。
- **`rescanExternalFiles` 与默认选择冲突：** mpv 默认 `reselect` 会重跑音频与字幕的默认选择并切换过去（command.c:6875-6897，能力图），会覆盖用户手选的轨；包装层应暴露 `keepSelection` 并在文档里写明。
- **`sub-filter-regex` 与 Windows 冲突：** 过滤器表用 `#if HAVE_POSIX` 包住 regex（sub/sd_ass.c:106-108），Windows 构建根本没有；SDH 过滤器无条件编入（sub/sd_ass.c:105）。
- **CLEAN 依赖验证：** 生成的 `MpvOptions` 含 4 个被 mpv 标为 `OPT_REPLACED` 的别名（`subAssForceStyle` options.dart:4851 → options.c:351、`subAssHinting` 4858 → 339、`subAssLineSpacing` 4874 → 321、`subAssShaper` 4910 → 341），dartdoc 为空；真实 bundle 是否仍接受 → UNVERIFIED，先验证再标 `@Deprecated` 或移除。

## MVP Definition

### Launch With (v1)

对应 v0.1.11 必须交付（本 milestone 即「v1」）。

- [ ] `MpvTrack` 补 `forced` / `isImage` / `externalFilename` / `mainSelection` — 所有字幕 UI、二级字幕、重载的前置
- [ ] `addSubtitle` 扩展 title / lang / flags / cached（含 `memory://`）— App 侧翻译与 Whisper 的唯一接入点
- [ ] `removeSubtitle` / `reloadSubtitle` / `rescanExternalFiles` — 有加必有减；重载对应 PP-S-04
- [ ] 二级字幕：`secondarySubtitleTrack` + delay / pos / scale / visibility — 跨播放器罕见的差异化
- [ ] `SubtitleStyle` 值对象 + `sub-ass-override` 四档 — PP-S-34 / 35 / 36 / 37 / 40
- [ ] 加载策略 / 编码 / SDH：文档化 `MpvOptions` 配方（零新类型）— PP-S-13 / 14 / 17 / 18、PP-S-33
- [ ] 同步与导航 Tier 1 项（S1 / S3 / S5）— 27 项对齐目标里的 5 项，待需求阶段确认
- [ ] SUBI 逐项验证（命中才修）、MEM 字幕开启硬门、REL v0.1.11 + pub 页面

### Add After Validation (v1.x)

对应「验证后加」。

- [ ] 时间线 S4（`subtitleStart` / `subtitleEnd` / `getSubtitleLines()`）— 前置：SUBI 验证 #19053；触发：prune 实测 + TICK 节流方案定型
- [ ] `subtitleSpeed` 状态绑定 — 触发：出现 FPS 换算需求（PP-S-49，Tier 2）
- [ ] `nextSubtitleTrack` / `nextSecondarySubtitleTrack` 循环便捷 — 触发：`cycle` 包装的契约测试通过
- [ ] 运行期切换 `sub-ass-override` 的守卫 — 触发：#19022 验证命中
- [ ] 自动重载（PP-S-04b）— 属 App 侧文件监视 + `reloadSubtitle()`，只在文档给配方

### Future Consideration (v2+)

对应「未来 / 不做」。

- [ ] Tier 2 的 Dart 侧选择逻辑助手（PP-S-09 / 10 / 11 / 21：外挂优先、`&&` 语言表达式、隐藏非首选、次字幕首选语言）— 属「造码」，违背薄拼接；只给 `track-list` 过滤配方
- [ ] `sub-filter-jsre` 与 SRV3（YouTube）字幕 — 需改构建配方，用户裁定冻结
- [ ] Tier 3 全部（在线搜索 / 翻译 / Whisper / 浏览器 / 编辑器 / TTS / 合并 / 两点同步 / 存盘）
- [ ] 「重复本句」ab-loop 助手（PP-S-56）— 依赖 S4 时间线

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| `MpvTrack` 补字段（含 `mainSelection`） | HIGH | LOW | P1 |
| `addSubtitle` 扩展（title / lang / flags / cached / `memory://`） | HIGH | LOW | P1 |
| `removeSubtitle` / `reloadSubtitle` / `rescanExternalFiles` | HIGH | LOW | P1 |
| 二级字幕状态与选择 | MEDIUM | MEDIUM | P1 |
| `SubtitleStyle` + `sub-ass-override` 四档 | HIGH | MEDIUM | P1 |
| 加载策略 / 编码 / SDH 文档化配方（零新类型） | HIGH | LOW | P1 |
| 同步与导航 Tier 1（S1 / S3 / S5） | HIGH | LOW | P1（待确认） |
| SUBI 逐项验证 | HIGH | MEDIUM | P1 |
| MEM 字幕开启硬门 | HIGH | MEDIUM | P1 |
| REL v0.1.11 + pub 页面 | HIGH | LOW | P1 |
| 时间线 S4（依赖 SUBI #19053） | MEDIUM | HIGH | P2 |
| `subtitleSpeed` 状态绑定 | LOW | LOW | P2 |
| 循环便捷 `nextSubtitleTrack` / `nextSecondarySubtitleTrack` | LOW | LOW | P2 |
| Tier 2 Dart 侧选择逻辑助手 | MEDIUM | HIGH | P3 |
| Tier 3（在线 / 翻译 / Whisper / 编辑器 / 两点同步） | — | — | P3（排除） |

**Priority key:**
- P1: Must have for launch
- P2: Should have, add when possible
- P3: Nice to have, future consideration

## Competitor Feature Analysis

Y = 有；P = 部分 / 间接；N = 无；? = UNVERIFIED。mpv 系 / IINA / VLC 列取自 community §C（VERIFIED(输入)）；MPC-HC 列取自搜索摘要（CLAIMED）；PotPlayer 列取自 inventory（VERIFIED(输入)）。

| Feature | mpv 系（mpv-android / mpv.net / Celluloid / SMPlayer） | IINA | VLC 3.x | MPC-HC | PotPlayer | Our Approach |
|---------|---|---|---|---|---|---|
| 轨道选择 | Y（全部有菜单） | Y | Y（菜单 + libvlc `video_set_spu`） | Y（右键 → Subtitle track） | Y（分主 / 次） | 已有 `selectTrack` + `tracks`；补 forced / image / external-filename / main-selection |
| 外挂添加 / 移除 / 重载 | 添加 Y；移除 = 取消选择；重载 ? | 添加 Y；卸载 Y；重载 ? | 添加 Y（可逐文件勾选）；移除 = 取消勾选；重载 ? | 添加 Y（拖放 / Load Subtitles）；移除 ?；重载 ? | 加载 / 追加 / 重载有（PP-S-01 / 02 / 04）；移除 ? | `addSubtitle` / `removeSubtitle` / `reloadSubtitle` |
| 字幕延迟 | Y（按键 / mpv 命令） | Y（快捷设置） | Y（libvlc `set_spu_delay`） | Y（F1 / F2，步长可配） | Y（步长可配 + 毫秒对话框） | 已有 `subtitleDelay`；补次字幕延迟 |
| 双字幕 | mpv-android Y；mpv.net P（配置编辑）；Celluloid / SMPlayer N | Y（v1.4.0 起，可调） | N | P（第二字幕仅外挂；单一来源） | Y（2nd Subtitle） | `secondarySubtitleTrack` + 成对选项（任意轨） |
| 样式 | P（mpv `sub-*` 选项） | Y（侧栏颜色等） | P（freetype 偏好 + `set_spu_text_scale`） | P（渲染器选项） | Y（完整字体对话框 + 覆盖档位） | `SubtitleStyle` + 四档（渲染器侧，非自绘） |
| 编码 | P（`sub-codepage`） | P（`sub-codepage`） | P（subsdec，?） | ? | Y（PP-S-18） | `MpvOptions.subCodepage` + uchardet 自动 |
| 同名自动匹配 / 额外目录 | Y（`sub-auto`） | Y（「智能本地匹配」） | Y（同名规则） | Y（同名 + 自定义目录） | Y（PP-S-13 / 14） | `subAuto` / `subFilePaths` / `slang` 配方 |
| 逐条导航（跳到上一 / 下一句） | ? | ? | ? | ? | Y（PP-S-53） | `seekToSubtitle`（`sub-seek`） |
| 字幕事件时间线（全文列表） | ? | ? | ? | P（Subresync 列表） | Y（浏览器 / 编辑器） | `sub-lines` 显式 getter（只供原料，不做 UI、不绑定） |
| 在线搜索 / 下载 | N（可靠脚本） | Y（OpenSubtitles 插件 + Assrt） | Y（VLSub 扩展） | Y（File → Subtitle Database → Download） | Y（六家 Provider） | 不做；`addSubtitle` / `memory://` 接入 |
| 翻译 / Whisper | N | N | N | N | Y（七家引擎 / Whisper） | 不做；`subtitleText` 接入 |
| 保存 / 编辑 / 两点同步 | N | N | N | P（Subresync 同步） | Y（PP-S-48 / 55 / 66 / 67） | 不做 |

## 非功能目标（SUBI / MEM / REL）

| 目标 | 内容 | 与功能面的耦合 |
|---|---|---|
| SUBI | 社区问题 = 质量属性：mpv#19022（暂停时改 `sub-ass-override` 丢 ASS 事件）/ #16580（`sub-reload` 移动 sid）/ #18676（外挂 PGS seek 后不显示）/ #19053（`sub-lines` 空列表 qsort）/ #15172（WebVTT 元数据 cue 漏画面）/ HDR 叠加色域 / libass 0.17.5 模糊临时内存——逐项先验证、命中才修，优先社区已验证方案 | #19022 ↔ `SubtitleStyle` / `sub-ass-override` 运行期切换（UPDATE_SUB_HARD：options.c:318、332-336、390-404）；#16580 ↔ `reloadSubtitle`；#19053 ↔ `getSubtitleLines()`（时间线 S4 的前置）；全部编号来自 VERIFIED(输入)，本轮未重抓 |
| MEM | 字幕开启硬门：1080p + SRT、1080p + ASS 两场景，Working Set 与 Private Bytes 均 < 250 MiB；PGS 增量单独记录；只用原生旋钮 | 旋钮：`sub-glyph-limit`（options.c:353）、`sub-bitmap-max-size`（354）、`sub-ass-prune-delay`（342）、`embeddedfonts`（332）。风险：无字幕基线 244.5–248.2 MiB（PROJECT.md），余量只有约 2–5.5 MiB；`sub-ass-prune-delay` 与时间线互斥；`embeddedfonts=no` 会改变渲染 |
| REL | v0.1.11 发布 + pub 页面：描述 ≤180 字符、各加 example、`dart format`、依赖下界改真实最低版 → mpv_kit / mpv_kit_libs 160、mpv_kit_video 150 | 字幕 API 先冻结（dartdoc + example），REL 排最后 |

## 覆盖缺口（必须向下传递）

1. **inventory 计数不自洽：** 正文是 PP-S-01..74 共 74 项；§10 排名表只有 73 个不同 ID（另有子行 PP-S-04b）；Tier 计数 27 + 23 + 23 = 73，与「78 项」不符。PP-S-19（启用 / 加载次字幕，正文 direct）没进排名表，本文件按正文映射并入对照表第 28 行，需求阶段确认。§10 给 PP-S-07 的短标签是「2nd subtitle load/select」，正文却是「Cycle 2nd Subtitle」，以正文为准。
2. **「mpv 只暴露当前与前瞻窗口事件」这个前提对文本字幕不准确（编排者已独立核实并确认）：** 能力图把 `sub-lines` 写成前瞻窗口，但 sd_ass.c:1031-1066 遍历整条 `ASS_Track`，外挂文本字幕在 file load 时被整条预加载（player/sub.c:118-122 → sub/dec_sub.c:270-293）。即**列出**全量事件不需要外挂解析器；编辑 / 存盘 / 合并 / 两点同步仍然需要。用户裁定「浏览器 / 编辑器不进引擎」不受影响，但 PROJECT.md Out of Scope 的理由措辞应更正。
3. **`qsort(NULL, 0)` 的平台行为未验证（#19053）：** 结构已 VERIFIED（sub/dec_sub.c:622-637 两次无条件 `qsort`）；各平台 libc / CRT 上是否无害 → UNVERIFIED。S4 纳入则它是 SUBS 的前置。
4. **`sub-ass-prune-delay` 与时间线的冲突只验证了一半：** libass 真删事件已 VERIFIED；mpv 在 seek 回退时是否用 cached_pkts 重新解码补回 → UNVERIFIED，需实测。若纳入 S4，MEM 阶段必须先出 prune 实测。
5. **`memory://` 实际行为未测：** 无扩展名时的内容探测、URL 长度上限、非 ASCII 字节的编码方式 → UNVERIFIED，需真实 bundle 实测。
6. **`sub-codepage` 在本 bundle 的可用名称未测：** `gbk` / `cp936` / `gb18030` 取决于 bundle 链接的 iconv（Windows 差异）；uchardet 已在 deps.sh:503-506 拉取，但是否实际链入 mpv 未验证。
7. **`sub-delay` 跨文件是否自动保持（PP-S-47 zh 语义）** → UNVERIFIED。
8. **CLEAN 的前置验证未做：** 4 个 `OPT_REPLACED` 别名在真实 bundle 上是否仍被接受、`selectTrack` 的 `unknown → sid` 映射是否有人依赖 → UNVERIFIED。
9. **社区 issue 本轮未重新抓取：** #19022 / #16580 / #18676 / #19053 / #15172 / #14800 / #15773 / #9585 / #9767 的编号与症状来自编排者核实文档；是否命中本 bundle 全部待验证。
10. **竞品列的证据强度不均：** MPC-HC 整列是搜索摘要（CLAIMED），「第二字幕仅外挂」「Subresync 可同步」为单一来源；mpv 系 GUI / IINA / VLC 是否暴露逐条导航与时间线 → UNVERIFIED。PotPlayer 行为来自文本资源推断，无运行观察。
11. **MEM 形势严峻且本轮未测量：** 无字幕基线距 250 MiB 门只剩约 2–5.5 MiB，字幕开启场景很可能超门，只能靠原生旋钮；各旋钮的收益与副作用（渲染变化、时间线退化）都没有数据。
12. **能力图有两处行号小漂移：** `ass_set_cache_limits` 实为 sub/sd_ass.c:290（能力图写 296）、`ass_configure_prune` 为 286（能力图写 285-287）；本文件用实测行号。`cycle` 泛型命令（command.c:7964-7980）、`rescan-external-files` 实现（6875-6897）本轮未逐行读，引用能力图。
13. **context7 不可用：** research-plan 把 3 个问题路由到 context7，本会话无该 MCP 工具，改读源码；四条摘要已用 seam 取到的置信度写入 research-store。

## Sources

- 本地一手（VERIFIED，本轮直接读）：`native/mpv/MPV_VERSION`（0.42.0）；`native/mpv/options/options.c`（304-375、376-418、636-656、726-746）；`native/mpv/player/command.c`（2130-2200、3578-3598、4830-4872、4926-4958、6388-6440、6742-6806、6825-6875、7710-7852）；`native/mpv/player/loadfile.c`（826-836、868-878）；`native/mpv/sub/osd.c`（46-118）；`native/mpv/sub/sd_ass.c`（70-115、278-300、1031-1130）；`native/mpv/sub/dec_sub.c`（255-300、575-645）；`native/mpv/player/sub.c`（118-122）；`native/mpv/demux/demux_lavf.c`（112）；`native/mpv/misc/charset_conv.c`（104）；`native/mpv/meson.build`（332、373、699）；`native/mpv/DOCS/man/options.rst`（`--sub-ass-override`、`--secondary-sid`、`--sub-filter-sdh`）；`native/mpv/DOCS/man/input.rst`（`sub-lines`）；`native/build/deps.sh`（466-506）
- 仓库 Dart（VERIFIED）：`packages/mpv_kit/lib/src/player/player.dart`（154、188-236、612-632、801-818、1253-1272）；`packages/mpv_kit/lib/src/player/models.dart`（1-100）；`packages/mpv_kit/lib/src/generated/options.dart`（4587-5485）
- 编排者预研文档（VERIFIED(输入)）：`.planning/tmp/v0111-pre/potplayer-subtitle-inventory.md`；`.planning/tmp/v0111-pre/mpv-subtitle-source-map.md`；`.planning/tmp/v0111-pre/community-subtitle-research.md`；`.planning/PROJECT.md`
- 上游 libass 0.17.5（curl 直读 raw 源码；seam 对 webfetch 记 LOW）：https://raw.githubusercontent.com/libass/libass/0.17.5/libass/ass.c （1384-1421、1721-1768）；https://raw.githubusercontent.com/libass/libass/0.17.5/libass/ass_render.c （3439-3440）
- MPC-HC（CLAIMED，搜索摘要）：https://github.com/clsid2/mpc-hc/issues/1073 ；https://leo.leung.xyz/wiki/Media_Player_Classic_Home_Cinema ；https://www.afterdawn.com/guides/archive/finding_and_adding_subtitles_through_media_player_classic.cfm ；https://www.codecguide.com/faq_subtitles.htm
- mpv 手册在线版（交叉核对 `sub-lines` 措辞）：https://mpv.io/manual/stable
- seam：`research-plan` 4 问 → `research-store put` 4 条（websearch MEDIUM ×2、webfetch LOW ×1、local-source LOW ×1）；`classify-confidence`：websearch `--verified` = MEDIUM，webfetch = LOW

---

*Feature research for: mpv_kit v0.1.11 字幕薄拼接 API（Tier 1 对照 / Table Stakes / Differentiators / Anti-Features / 同步与导航范围 / 依赖 / MVP / 竞品 / SUBI·MEM·REL）*
*Researched: 2026-12-27*
