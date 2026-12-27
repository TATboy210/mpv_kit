# ADVISORY: 成熟播放器的字幕使用体验与技术细节（v0.1.11 专项调研）

**日期：** 2026-12-27 · **引擎基线：** vendored libmpv 0.42.0（`native/mpv/MPV_VERSION`）+ libass 0.17.5 · **渲染后端：** `vo=libmpv` → gpu-next（`native/patches/0004`）
**调研模式：** 生态/体验对照（用户视角）+ 源码级默认值核对。**本轮只读、未跑：** 没有任何真机运行验证；所有「行为」均来自官方文档 / 源码 / 官方资源字符串，不是实测。
**证据标注：** **VERIFIED** = 一手读到（官方文档、源码、官方 wiki、官方仓库的 UI 字符串、PotPlayer 纯文本资源）；**CLAIMED** = 论坛 / issue / 第三方文章；**UNVERIFIED** = 未取得资料。行号相对 `native/mpv/`（另注明者除外）。
**边界：** 结论只落在 mpv 原生选项 / 命令 / 属性；超出「薄拼接」的建议单独标注「超出薄拼接边界，需用户裁定」。PotPlayer 仅读 `Language\*.ini`、`CmdLine64.txt` 等纯文本（`License.txt:513` 禁止逆向，未触碰任何二进制）。

---

## Summary

1. **成熟播放器的字幕选择只有一条主线：「一个入口列出全部轨道，点一下即切，视频不重载」。** 差别只在入口形态——MPC-HC/BE 的 Play 菜单轨子菜单、VLC 的 `Sub Track`、PotPlayer 的 `L`「Add/Select Subtitles」、IINA 的侧栏「Subtitles」面板、Infuse 的齿轮 → Subtitles 页、YouTube/B 站的 CC 弹层。延迟 / 缩放 / 加载外挂都挂在同一入口下或紧邻子菜单，而不是散落在设置里。
2. **「点开即用」在成熟播放器里靠的是「语言策略 + 文件名自动发现」两条默认规则**，而不是面板本身：VLC 默认 `sub-autodetect-fuzzy=3`（片名 + 允许附加字符）、Kodi 同名或 `片名.语言.扩展名`、Infuse 同名或 `-en/-de/-fr` 后缀、IINA「Detect intelligently」。mpv 0.42.0 默认 `sub-auto=exact` 更窄（只认 2–3 字母语言后缀与 sdh/hi/cc/forced/default），**`片名.简体中文.ass` 这类中文命名不会被自动加载**——这是本里程碑最直接的缺口。
3. **mpv 在 Windows 上推导默认字幕语言不读 `LANG` 环境变量**（`osdep/language-win.c:38-58` 用 Win32 `GetUserPreferredUILanguages`；macOS 用 `CFLocaleCopyPreferredLanguages`；只有 POSIX 才读 `LANGUAGE/LC_*/LANG`）。但 OS 语言路径**只在「default 标记 / forced / 外挂」轨道里挑**（`player/loadfile.c:678-682, 726, 733`），一条未标 default 的中文字幕轨在中文 Windows 上不会被自动选中。要「点开即用」，App 应显式下发 `slang`。
4. **特效字幕保真的全部前提在 0.42.0 默认值里已经满足**：`sub-ass-override=scale`、`embeddedfonts=yes`、`sub-ass-use-video-data=all`、`sub-ass-vsfilter-color-compat=basic`、`sub-hinting=none`、`sub-ass-scale-with-window=no`。社区里「特效不对 / 缺字体 / 位置偏」绝大多数是三件事：字体缺失回退、用户或前端开了 `force/strip` 覆盖、脚本在不同分辨率的视频上复用。插件要做的只是**不破坏默认值**并把「字体目录」暴露出来。
5. **HDR 上的字幕：** mpv gpu-next 默认把文字字幕当 sRGB、白电平跟随参考白（0.42 新默认 `--sub-hdr-peak=auto`），位图字幕（PGS/DVB）按视频色域处理（`--image-subs-hdr-peak` 默认 1000 nit）；`--blend-subtitles=no` 默认使字幕不参与 tone mapping。mpv#18286 仍 open，但线程里维护者明确「PGS 本就应随视频 HDR」，报告者已改口——不应当作待修缺陷。
6. **一处同级文档订正：** `subs-fallback-forced` 默认是 **`yes`**（`options/options.c:1086`；man `options.rst:186-191` 同），`.planning/tmp/v0111-pre/mpv-subtitle-source-map.md` 第 112 行写的 `no (0)` 是错的。

---

## Track Selection UX Patterns

### 逐播放器对照（面板 / 列表 / 切换 / 外挂 / 延迟 / 默认语言）

| 播放器 | 入口与形态 | 列表内容 | 切换 | 加载外挂 | 自动发现 | 延迟 / 重载 | 默认语言 | 证据 |
|---|---|---|---|---|---|---|---|---|
| **PotPlayer** | 右键 → `Subtitles` 菜单（`English.ini:2747-2791`）；首项 `Add/Select Subtitles`（快捷键 **L**）= 专用选择子菜单：`Load Subtitle…`(Alt+O) / `Add Subtitle…` / `Combine Subtitle…` / `Cycle Subtitle`(Alt+L) + 轨道列表；轨上右键 `Show as main subtitle` / `Show as 2nd subtitle`（`ini:5121-5122`） | 轨道名 + `Subtitle Selection: %s` OSD（`ini:3578`） | 子菜单点选，热键 Alt+L 循环 | 文件对话框（过滤器 `ini:3579`：smi/srt/idx/sub/sup/psb/ssa/ass/txt/usf/xss/ssf/rt/lrc/sbv/vtt/ttml）；CLI `/sub=`（`CmdLine64.txt:835`） | 「Load only subs that match filenames」/「Load any subs in folder if none match」（`ini:513, 503`）；`Custom Subtitle Storage Locations`（`ini:816`） | `Subtitle Sync` 子菜单：Adjust… / ±步进 / Default / Keep / Convert FPS（`ini:2777-2791`）；步长 `Subtitle sync steps:`（`ini:1828`）；`Auto reload subtitles on file changes`（`ini:496`）；OSD `Subtitle was reloaded`（`ini:4341`） | `Preferred languages:`（`ini:1832`），支持 OR(`;`,`,`,空格) 与 AND(`&&`)，如 `forced&&english`；英文默认列表 `forced&english default&english encc eng en english`（`ini:3794`）；`Remember subtitle track selections`（`ini:1826`）；`Don't auto select non-preferred subtitle languages`（`ini:1842`） | VERIFIED（纯文本资源） |
| **MPC-HC**（clsid2 develop） | `File > Subtitles`：Load / Save / Download（`mpc-hc.rc:1592-1598`）；轨列表在 `Play` 菜单的 `Su&btitle Track` 与 `Secondary Subtitle Track` 子菜单（`:1801-1802`）；右键 `Subtitles`：Options… / Styles… / Reload / Hide（`:3095-3098`） | 轨道名；OSD `Subtitle: off` / `Subtitle: %s`（`:3514-3515`） | 子菜单单选 | `Load Subtitles...` | 同名自动加载 + `Autoload paths`（`:962`）；`Prefer external subtitles over embedded subtitles` / `Ignore embedded subtitles`（`:959-961`） | `Delay step`（ms）（`:348-350`）；Reload 菜单项 | `Languages in order of preference:` 用 **ISO 639-2 三字母**（`eng spa … chi`，`:2839`）；`Prefer forced and/or default subtitles tracks`（`:957`）；在线搜索 `Automatically search and download subtitles if none are found locally`（`:965`） | VERIFIED |
| **MPC-BE** | `File > Load Subtitle...`（`mplayerc.rc:1667`）；轨列表 = `Play > Su&btitles`（`:1763`）；右键 Options… / Styles… / Reload / Enable（`:2772-2775`） | 轨道名；另有 `&Forced only` 模式（`:2359`） | 子菜单单选 | `Load Ext Subtitle...` | `Autoload paths`；`Prefer external subtitles over embedded` / `Ignore embedded` / `Auto-reload subtitle files after detecting modification` / `Automatically detect code page`（`:1258-1271`） | `Delay interval`（ms）（`:378-380`）；Reload | `Default track preference > Subtitles:`，示例 `eng jap swe`（`:344-349`） | VERIFIED |
| **VLC**（master） | `Video` 菜单下 `SubtitleMenu`：`Add &Subtitle File...` + `Sub &Track` 单选列表（可全关）（`gui/qt/menus/menus.cpp:431-437, 444, 783-785`）；偏好设置 `Subtitle & On Screen Display Settings`（`simple_preferences.cpp:946`：编码、首选语言、字号、字体、颜色、描边、位置、阴影/背景） | 轨道名 | 列表单选 | 文件对话框 | **默认 `sub-autodetect-file=true`、`sub-autodetect-fuzzy=3` = "matching the movie name with additional chars"**；`sub-autodetect-path` = `./subtitles, ./subs`（`libvlc-module.c:1839-1848, 881-888`） | `sub-delay`（`:1836`）；VLC 4 新增「Sub sync: bookmarked subtitle time」两步对齐（`hotkeys.c:520`）；`Auto-reload` 未见 | `sub-language`「comma separated, two or three letter ISO-639 code; you may use 'any' as a fallback」（`:1892, 687-689`）；VLC 4 新增 `secondary-sub-alignment/margin`（`:1860-1867`） | VERIFIED（源码） |
| **IINA**（develop，mpv 前端） | 主菜单 `Subtitles`（`Localizable.strings:422-442`）：Show Subtitles Panel / Cycle Subtitles / 轨道 / Hide / **Secondary Subtitle** / Hide Secondary / Load External Subtitle… / Find Online Subtitles… / Encoding / Scale / Delay ±0.1/0.5 s / Reset / Font…；**侧栏面板** `sidebar.sub`（`:787-836`）：Delay / Secondary / External Subtitles / Load Subtitle… / Search Online… / Font；OSC 按钮 `Choose subtitle track`（`:658`） | 轨道；`No Subtitles Loaded` / `No External Subtitles Found`（`:469-470`） | 列表点选 / Cycle | 文件对话框；播放列表右键 `Matched %d Subtitle(s)` / `Wrong Subtitle!`（`:622-624`）= 多候选时让用户挑 | 设置 `Auto Load`：Disabled / **Subtitles containing media filename** / **Detect intelligently by IINA**；`Subtitles have priority when filename containing`（字符串列表）；`Also search subtitles in following directories`（`:1040-1047`） | 菜单 ±0.1/0.5 s 与 Reset；OSD `Subtitle Delay: %@s Later/Earlier`（`:176-178`） | `subLang`「stored as ISO 639-2 … work for both mpv and opensubtitles」（`:1056`）；`Search online subtitles automatically`（仅无字幕且 >20 分钟的视频，`:1031`）；OS 语言：未见专门设置（走 mpv `subs-match-os-language`） | VERIFIED |
| **mpv.net** | 右键 `Config` 命令面板；`load-sub` 打开文件浏览器；自动发现走配置编辑器 `Subtitles > sub-auto`（`docs/manual.md:240-246`） | — | mpv 轨菜单 | 文件对话框 | mpv `sub-auto`（用户自配） | mpv 键位 / 命令 | mpv `slang`（用户自配） | VERIFIED（手册） |
| **Kodi** | 播放 OSD 齿轮 → `Subtitle`「Select which subtitle stream to display」（仅一条轨时不出现）；`Browse for subtitle`；`Download subtitle`（需插件）（官方 wiki *Subtitles*） | 轨道 | OSD 点选 | 文件浏览器 | **同目录同名**；`<movie name>.<language>.<ext>`，语言 = ISO 639-1 / 639-2 / BCP 47（Kodi 22）；`Custom Subtitle Directory` | OSD `Subtitle offset`（毫秒）；`subsdelayrange` | 设置页 *Settings/Player/Subtitles*：下载语言、`Pause when searching for subtitles`、`Auto download first subtitle`；wiki：「Kodi will auto select subtitle language based on your global settings」 | VERIFIED（官方 wiki） |
| **Infuse** | 齿轮（iOS/macOS）或下滑（Apple TV）→ **Subtitles 页**；`Get More...` 列出在线结果；左滑删除已下载（官方 *Using Subtitles*） | 轨道 | 列表点选 | iOS「Open In…」导入后在 `Get More... > Imported` 选择 | **同目录同名，或 `-en/-de/-fr` 后缀**；UPnP/DLNA 不支持本地字幕 | 同页 appearance 选项；「Some subtitle formats included embedded styles or are graphic-based and may have limited adjustment options」 | 设置 `Language > Subtitles`：**`Auto` 使用设备当前语言设置**（官方 *Settings Overview*）；`Download Subtitles` 自动下载（iOS/macOS/visionOS，已同步内容） | VERIFIED（官方支持文档） |
| **Jellyfin**（web 字符串） | 播放器字幕菜单（服务端交付轨列表） | 轨道 | 点选 | 上传/服务端 | 服务端 | — | **字幕模式**：`Default`（按 default/forced 标记）/ `Always Play` / `Only Forced` / `Smart`（音频为外语时加载）/ `None`（`en-us.json:52-53, 230, 1306, 1313-1314, 1612-1613`）；`Preferred subtitle language`（`:906`）；烧录策略 `Burn subtitles`：Auto 时烧录图形格式与部分 ASS/SSA（`:99, 22`） | VERIFIED（官方仓库字符串） |
| **Plex** | 设置 → Languages；播放器字幕菜单 | 轨道 | 点选 | 支持 | 服务端 | — | **Subtitle mode**：Manually selected / Shown with foreign audio / Always enabled（`profileAutoSelectSubtitle` 0/1/2） | CLAIMED（论坛 + python-plexapi 文档；官方支持页 404） |
| **YouTube** | 播放器右下 `CC` 按钮；齿轮 → `Subtitles/CC` → `Options`（官方帮助 answer/100078） | — | 点选 | — | — | — | 选项：Font, color, opacity, size / Background color & opacity / Window color & opacity / Character edge style；「Auto-generated / Auto-translate」列表细节本页未载 | VERIFIED（样式项）/ UNVERIFIED（列表细节） |
| **B 站** | 播放器控制栏 `CC` 图标 → 字幕设置面板 | 「中文（自动生成）」/ AI 翻译 / UP 主上传轨（含 ASS） | 点选 | UP 主上传 ASS/CC | — | 面板内调大小 / 颜色 / 位置 | 跟随界面语言（自动翻译字幕） | CLAIMED（B 站专栏 17581547 与第三方文章） |
| **nPlayer** | — | — | — | — | — | — | — | UNVERIFIED（未取得帮助文档） |

### 列表与标注惯例

- **「关闭」永远在列表里**：VLC 的 `Sub Track` 用「可全不选」的单选组（`ExclusiveOptional`）；MPC 用 `Subtitle: off` OSD；IINA 用 `Hide Subtitles` + 轨道列表；Jellyfin/Kodi 都有 Disable。mpv 对应 `sid=no`（`sub-visibility` 只是隐藏但继续解码，man `options.rst:3041-3043`）。
- **语言用本地化名、标题作副文本**：所有成熟播放器都显示语言名而不是 ISO 码；mpv `track-list` 只给 `lang`（ISO 码）与 `title`（`player/command.c:2153-2155`），本地化必须在 App 侧完成（见裁定 ③）。
- **特殊轨有标注**：forced（MPC-BE `Forced only`、Jellyfin `Only Forced`、Kodi 自 v13 尊重 forced 标记）、听障（MPC-HC 下载对话框 `Hearing Impaired` 列、Kodi `Enable parsing for closed captions` 要求轨带 hearing-impaired 标记或文件名含 SDH）、图片（Infuse「graphic-based … limited adjustment options」）。mpv `track-list` 提供 `forced` / `hearing-impaired` / `image` / `external` / `dependent`（`command.c:2159-2168`）；文件名后缀 `sdh` / `hi` / `cc` / `forced` / `default` 会被自动识别成标记（`misc/language.c:338-353`）。
- **外挂轨与内嵌轨同列**，MPC-HC/BE 另给「外挂优先于内嵌」「忽略内嵌」两个偏好；mpv 没有单一开关，但外挂轨在自动选择里天然优先（`loadfile.c:580-586` 的 `ext1/ext2` 规则与 `compare_track` 注释 1）。

### 交互范式归纳（5 种）

- **P1 主菜单级联（Menu cascade）**：轨道列表是 `Play` 菜单下的单选子菜单，外挂/延迟在相邻子菜单。MPC-HC、MPC-BE、VLC、PotPlayer、IINA 主菜单都提供。优点：与「音频轨」并列、学习成本零；缺点：改延迟要点三层。
- **P2 专用面板（Dedicated panel）**：一个面板同时放「轨道列表 + 加载外挂 + 在线搜索 + 延迟 + 缩放 + 字体」，一次点击打开、一次点击切换。IINA 侧栏、Infuse 齿轮页、YouTube/B 站 CC 弹层、PotPlayer 的 `L` 子菜单都是这一种。**用户要求的「专门字幕选择面板」= P2。**
- **P3 策略驱动（Policy-first）**：先在设置里写好「首选语言 + 字幕模式（智能/总是/仅强制/无）」，播放时几乎不用动手。Kodi、Jellyfin、Plex、Infuse 的默认值都属此类，且**都把「音频是外语才出字幕」当作「智能」默认**。
- **P4 热键循环 + OSD 回显**：`Cycle Subtitle`（PotPlayer Alt+L、IINA）+ OSD「Subtitle Selection: %s」。键盘用户的主路径，面板是鼠标用户的镜像。
- **P5 在线优先（Streaming model）**：列表混合「自动生成 / 人工 / 机器翻译」，样式走 `Options` 弹层。YouTube、B 站、Jellyfin、Plex。在线搜索不在本里程碑范围，仅记录其入口位置（都在 P2 面板内）。

### 切换是否无缝（mpv 机制，VERIFIED）

- 切换内嵌 / 已加载的外挂轨 = 写 `sid` → `mp_switch_track_n()` 只换 `current_track` 与解码器，不重开文件（`player/loadfile.c:800-828`）；新选中的文本字幕在轨初始化时由 `sub_preload()` 整轨读完并缓存（`sub/dec_sub.c:270-294`），所以切到 ASS 特效轨不会有「从头解码」的等待。
- 新加载外挂 = `sub-add <url> [select|auto|cached] [title] [lang]`（`player/command.c:7754-7772`），**异步**（`.spawn_thread = true`），并支持 `hearing-impaired` / `visual-impaired` / `forced` / `default` / `commentary` 标记位。App 需等 `track-list` 变更事件后再高亮新轨。
- `sub-reload [id]`（`:7821`）与 `rescan-external-files`（`:7840`）同样异步；前者是 PotPlayer `Reload` / MPC `Reload` 的等价物（mpv#16580 的 sid 漂移已在 SUBT-05 守卫规划内）。

### 「点开即用」的必要条件（由上表归纳）

1. **自动选轨符合用户语言，且不依赖容器 default 标记**（P3 的核心；Plex/Jellyfin/Kodi/Infuse 都以用户语言为准，而非文件怎么标）。
2. **同目录外挂字幕自动发现覆盖本地命名习惯**（VLC 默认模糊级 3、Kodi `片名.语言.扩展名`、IINA「智能检测」、Infuse 后缀）。
3. **一次点击切换、视频不重载、画面不黑**（见上节 mpv 机制）。
4. **列表信息足够**：语言名（本地化）、标题、`forced` / `图片` / `外挂` / `听障` 标注（见「列表与标注惯例」）。
5. **特效字幕默认就保真**（见下节），用户不需要先去设置里关掉任何覆盖。
6. **默认只显示一条字幕**：mpv `secondary-sid` 默认 `-2`（无，`options/options.c:1076-1081`），插件不设置即满足。

---

## Fansub ASS Fidelity

### 字幕组特效靠什么（ASS 原语，全部由 libass 渲染）

- **运动 / 位置：** `\pos`、`\move(x1,y1,x2,y2[,t1,t2])`、`\org`（旋转中心）、`\an`/`\a` 对齐锚点、`\fad`/`\fade`。
- **变换：** `\fscx/\fscy`（缩放，含绘图）、`\frx/\fry/\frz`（三轴旋转）、`\fax/\fay`（剪切 / 透视校正）、`\t([t1,t2,][accel,]tags)`（动画——缩放、颜色、透明度、旋转、描边、模糊、矩形裁剪都可动画；矢量裁剪不可）。
- **模糊 / 描边 / 阴影：** `\blur`（高斯）、`\be`（旧式边缘模糊，不随分辨率缩放，官方建议弃用）、`\bord/\xbord/\ybord`、`\shad/\xshad/\yshad`。
- **矢量绘图与裁剪：** `\p<scale>`（比例 = 2^(n-1)）+ `m/l/b/s/p/c` 路径、`\pbo`、`\clip`/`\iclip`（矩形或矢量）。
- **卡拉 OK：** `\k`、`\K/\kf`、`\ko`、`\kt`。
- **字体与排版：** `\fn`、`\fs`、`\fsp`、`\b/<weight>`、`\i`、`\c/\1c..\4c`、`\alpha`、`\q` 换行风格、`\r`。
- 以上 VERIFIED（Aegisub 官方文档 *ASS Override Tags*；Aegisub 官方博客 2008 说明 `\xbord/\ybord/\xshad/\yshad/\fax/\fay/\kt` 与 `\blur` 的来源）。libass 自述「mostly compatible with VSFilter」（libass `README.md:3`）。

### 各播放器的保真开关

| 播放器 | 开关 | 证据 |
|---|---|---|
| PotPlayer | 四档样式策略：`Use style defined in subtitle` / `Override default style only` / `Override all style` / `Override font face only`（`English.ini:4498-4501`）；显示引擎：默认 / 仅 ASS 用 libass / 全部 libass（`:5645-5648`）；字体渲染器：GDI / FreeType / DirectWrite（`:5652-5654`）；`Enable ASS/SSA subtitle animations`（`:2818`）；`Load embedded fonts`（`:1590`）；`Load ext font files from fonts folder`（`:512`） | VERIFIED |
| MPC-HC / MPC-BE | `Override Default Style` / `Override All Styles`（`mpc-hc.rc:2613-2614`）；渲染器可选 Internal / VSFilter / XySubFilter（`:3222, 3992-3993`）；`Never animate the subtitles`（降 CPU，`:357-358, 2978`）；`Allow animation when buffering`、`Allow dropping some subpictures if the queue is running late`（`mpc-be.rc:387-390`） | VERIFIED |
| IINA | `subOverrideLevel` 五档 `yes/force/strip/scale/no` 带说明（`Localizable.strings:1057-1066`）；面板警告 `Setting style options for ASS subtitles may break rendering.`（`:836`）；`Some settings are not available for this subtitle type.`（`:835`） | VERIFIED |
| VLC | libass 模块固定 `ass_set_extract_fonts(true)`、`ass_set_hinting(NONE)`、`ass_set_storage_size`（源分辨率）、`YCbCrMatrix = NONE`（`codec/libass.c:231, 295, 465, 845`）；freetype 样式只作用于非 ASS 文本 | VERIFIED |
| Kodi | 专家级 `Override subtitles fonts`（覆盖 .ass/.ssa 字体）与 `Override subtitles styles`（覆盖主题与对齐，「may in some cases lead to subtitles being displayed incorrectly」） | VERIFIED |
| Jellyfin | `Burn subtitles = Auto` 时把图形格式与「certain ASS or SSA subtitles」烧进画面（`en-us.json:99`）；`Allow on-the-fly subtitle extraction`（`:47-48`） | VERIFIED |
| mpv 0.42.0 | `--sub-ass-override=no/yes/scale/force/strip`（默认 **scale**，`options.rst:2735-2754`，`options.c:413`）；`--embeddedfonts=yes`（`:2622`）；`--sub-ass-use-video-data=all`（`:2775-2799`）；`--sub-ass-vsfilter-color-compat=basic`（`:2816-2839`）；`--sub-hinting=none`（`:2671-2684`）；`--sub-ass-scale-with-window=no`（`:2616-2620`）；`--sub-shaper=complex`（`:2689-2696`） | VERIFIED |

### 社区常见「特效不对 / 缺字体 / 位置偏」的原因与处方

| 症状 | 根因 | 处方（mpv 原生） | 证据 |
|---|---|---|---|
| 字形不对、变细 / 变粗、缺字 | ASS 声明的字体名在系统里找不到 → libass 用 fontselect 回退；Windows 字体名须**完全一致**（如「方正准圆_GBK」≠「方正准圆」）；macOS CoreText 匹配易失败 | 把字体放进 `--sub-fonts-dir`（默认 `~~/fonts`，`options.rst:3365-3371`）或安装到系统；MKV 内嵌字体靠 `embeddedfonts=yes`（默认开）；`sub-font-provider` 保持 `auto`（Windows = DirectWrite，`:3351-3363`） | CLAIMED（fontInAss README、zrstea.com/261、知乎 430044506、acgrip 9089、meta.appinn 95078） |
| 特效整体被抹平、统一字体 | 用户/前端开了 `force` / `strip`（或 `sub-ass=no`） | 保持 `scale`；样式只通过 `sub-ass-style-overrides` 局部下发；文档写明 `force/strip` 会破坏特效 | VERIFIED（man `:2747-2751, 2907-2911`；IINA 面板警告） |
| 位置 / 大小随窗口变化 | 前端开了 `sub-ass-scale-with-window=yes` 或 `sub-scale-with-window=no` 组合错误 | 保持默认 `sub-ass-scale-with-window=no`；不要同时把两个 `*-scale-*-window` 都设 no（man `:2608-2614`） | VERIFIED（man） |
| 同一脚本在不同分辨率视频上 3D 旋转 / 模糊位置不同 | 脚本未写 `LayoutRes`，VSFilter 语义依赖视频存储分辨率 | 逐文件试 `sub-ass-use-video-data=aspect-ratio`（或 `none`）；**默认必须保持 `all`**（man `:2788-2799`） | VERIFIED（man） |
| 颜色偏（特别是 BT.709 视频 + 老脚本） | VSFilter 时代把 RGB 当 BT.601 转换（`ass_types.h:158-195`） | 默认 `basic` 已覆盖常见情形；`full` 只在明确需要时 | VERIFIED（libass 头注释 + man） |
| 文字抖动 / 动画不平滑 | `sub-hinting` 非 none | 保持 `none`（man `:2679-2684` 警告「reduce the smoothness of animations」） | VERIFIED |
| 斜体 + 移动 + 描边时卡顿 | libass 光栅化路径（上游） | 无开关可解；降低 `sub-blur` / 避免叠加模糊；mpv#9986 自 2022 年 open（标签 down-upstream:libass） | CLAIMED（仅读 issue 标题/状态） |

### SUBY-08 验证样本应覆盖的特效 × 会破坏它的开关

| 特效 | 标签 | 会被哪个非默认设置破坏 | 默认值是否安全 |
|---|---|---|---|
| 移动 / 定位 | `\move` `\pos` `\org` | `sub-ass-scale-with-window=yes`、`sub-ass-force-margins=yes`、`sub-pos≠100` | 安全 |
| 缩放 / 旋转 / 透视 | `\fscx` `\fscy` `\frx` `\fry` `\frz` `\fax` `\fay` | `sub-scale≠1`（会作用于对话而非标牌，man `:2586-2590`）、`sub-ass-use-video-data≠all` | 安全 |
| 模糊 / 描边 | `\blur` `\be` `\bord` `\shad` | `sub-ass-override=force`（强制 `sub-outline-size` 等）、`sub-blur` | 安全 |
| 矢量绘图 / 裁剪 | `\p` `\clip` `\iclip` | `sub-ass-override=strip/force`、`sub-ass=no` | 安全 |
| 卡拉 OK | `\k` `\kf` `\ko` | `sub-ass-override=strip` | 安全 |
| 淡入淡出 | `\fad` `\fade` `\t` | `sub-ass=strip` | 安全 |
| 内嵌字体 | MKV attachment / ASS `[Fonts]` | `embeddedfonts=no`、`sub-font-provider=none`（更严格的回退，man `:3357-3363`） | 安全 |

### 特摄字幕组的典型做法

- **CLAIMED / UNVERIFIED：** 未取得可公开引用的「特摄字幕组制作规范」。可从 ASS 原语与社区帖推断的高频手法：变身 / 必杀技名的 `\move`+`\fscx/\fscy`+`\t` 缩放、`\blur` 发光、`\p` 矢量徽标、`\clip` 局部遮罩、OP/ED 卡拉 OK；字体常用商业中文字体（方正 / 汉仪 / 华康），因此**依赖内嵌字体或字体目录**。此段应在 SUBY-08 的 ASS 样本验证时以真实样本校准。

---

## HDR & Subtitles

- **成熟播放器的两条共识：** ①文字字幕按 SDR/sRGB 合成，白电平取参考白（≈203 nit）或可调；②位图字幕（PGS/DVB）与视频同色域。
  - Kodi：wiki 明示用 **`GUI peak luminance in HDR PQ mode`** 调 HDR 下字幕亮度（VERIFIED）。
  - madVR：HDR 直通时字幕按固定白电平（约 203 nit）合成，`subtitle white level` 可调，并建议用动态字幕叠加避免暗场字幕拉高整屏亮度（CLAIMED：r/htpc、doom9 t=183188、JRiver JRVR 帖、madVR Envy 白皮书）。
  - mpv#18286（2026-07 起 open）：报告者希望 PGS 在 HDR/DV 上按 sRGB/203 nit 处理；维护者 cubicibo 指出「DVB/PGS 始终按视频色域制作，视频是 HDR 字幕就应是 HDR」，报告者实测后确认并撤回（CLAIMED，issue 线程已读）。
  - mpv#13381（closed 2024-03-21）：ASS 不应被假定 sRGB 的争论；结论：SDR 侧由 9325ebe8/cbe30f61 修正，HDR 侧「须先在 libass#297 解决」（CLAIMED）。
- **mpv 0.42.0 gpu-next 的实际逻辑（VERIFIED，`video/out/vo_gpu_next.c`）：**
  - 文字 / ASS 叠加：`libass_overlay_color()` `:485-505` —— 视频 HDR 且 `sub-hdr-peak` 非 0 时用其值当 `max_luma`；否则 sRGB + `ref_luma`。`--sub-hdr-peak` 默认 **`auto`**（0.42 新默认，`interface-changes.rst:124-125`；`:244-245`），`auto` 跟随 `--hdr-reference-white` 或系统参考白（`get_ref_luma()` `:943-955`；系统值来自交换链，D3D11/winvk 有、其余为 0 → 落到 libplacebo 的 SDR 标称白）。
  - 位图叠加：`bgra_overlay_color()` `:429-483` —— 走视频色域的 muxed 图形字幕在 HDR 下用 `--image-subs-hdr-peak`（默认 **1000**，`:274`；选项 `:246-247`）当峰值；man 说明 `sdr`=203、`video` 用全部元数据（`options.rst:2873-2881`）。
  - `--blend-subtitles=no`（默认，`options.rst:8126`）：字幕在 tone mapping **之后**作为叠加合成，不被 tone map；开 `yes` 时字幕进入视频管线并受 `sub-hdr-peak` 影响（`:2890-2891`）。

| 场景 | 走哪条路径 | 默认结果 | 需要 App 做什么 |
|---|---|---|---|
| HDR10 视频 + 外挂 ASS（特摄主场景） | `libass_overlay_color`，sRGB + 参考白 | 字幕 SDR 白，不惨白不过暗 | 无；真机 HDR 屏核对 `ref_luma`（UNVERIFIED） |
| HDR10 视频 + 内嵌 PGS | `bgra_overlay_color`，视频色域 + 1000 nit 峰值 | 与商业 UHD 蓝光一致 | 无 |
| SDR 视频（mpv_kit 默认路径） | sRGB + `ref_luma` | 不变 | 无（#18286 / #13381 不适用，见 SUBI-06） |
| `blend-subtitles=yes`（非默认） | 字幕进视频管线 | 字幕随 tone map，受 `sub-hdr-peak` 影响 | 文档标注为「不要默认开」 |

- **对本里程碑的含义：** 特摄 UHD（HDR10）+ 字幕组外挂 ASS 走 `libass_overlay_color` 路径，默认即「字幕 SDR 白」；不需要任何 App 侧补丁。`--target-colorspace-hint=auto` 默认（`:7406-7417`）已足够。唯一需在真实 HDR 显示器上实测的是 `get_ref_luma()` 在本插件交换链上的返回值（UNVERIFIED，本轮未跑）。

---

## Smoothness

- **渲染成本模型：** libass 在 CPU 上完成整形（HarfBuzz）、光栅化、描边、模糊，然后把每帧的 ASS_Image 列表交给 mpv `mp_sub_packer` 打包成**一张**纹理（`sub/packer.c:40-59`，带缓存）上传 GPU 合成（`vo_gpu_next.c:552` `osd_render`）。成本集中在：带 `\blur`/`\be` 的字形、`\t` 连续动画导致缓存失效、大字号描边。mpv 内置 5 ms 看门狗日志（`sub/osd.c:371, 421-424`）可直接用来定位。
- **缓存上限：** `--sub-glyph-limit` / `--sub-bitmap-max-size` 默认 **0 = libass 默认**（`options.rst:2714-2724`；`sub/sd_ass.c:290` `ass_set_cache_limits`）。libass 0.17.5 默认：字形 **10000**、位图缓存 **128 MiB**、合成缓存 = 位图/2 = **64 MiB**（`libass/ass_render.h:43-47`，VERIFIED）。MEM-04 评估这两个旋钮时以此为基线；压太低会让重特效在动画段落反复重光栅化。
- **事件裁剪：** `--sub-ass-prune-delay=-1`（默认关，`options.c:366`）；开启后 `ass_prune_events` 每帧删已播事件（`ass_render.c:3439-3440`），省内存但破坏 `sub-seek` 与倒放（man `:2708-2712`），且与推迟的 `sub-lines` getter 互斥——**不进默认**。
- **成熟播放器的「降级」手段及 mpv 对应：** MPC-HC `Never animate the subtitles`（省 CPU，闪烁时用）、MPC-BE `Allow dropping some subpictures if the queue is running late`、PotPlayer `Enable ASS/SSA subtitle animations` 开关——这些都是**牺牲保真换流畅**的逃生口。mpv 对应只有 `sub-ass=strip`/`sub-ass=no`（破坏特效，man `:2896-2911`）。建议：默认不开，文档列为弱机逃生口，不做成一键开关。
- **不要默认开的性能陷阱：** `sub-hinting≠none`（man 警告动画不平滑）、`sub-blur` / `sub-gauss`（每帧模糊，`options.rst:3105, 3003`）、`blend-subtitles`（默认 no；man 仅在 `--interpolation` 下提及性能收益 `:8130-8131`）、`sub-ass-prune-delay`。
- **窗口缩放与 HiDPI：**
  - 纯文本字幕：`sub-scale-by-window=yes` + `sub-scale-with-window=yes`（默认，`options.c:363, 365`）→ 字号随**窗口**高度缩放（man `:2592-2614`）。
  - ASS 字幕：`sub-ass-scale-with-window=no`（默认，`options.c:346`）→ 版面相对**视频**而不是窗口，黑边时特效位置正确；这是字幕组脚本成立的前提。
  - 渲染分辨率 = 宿主给的 FBO 物理像素尺寸：`opengl/libmpv_gl.c:70, 81`（`MPV_RENDER_PARAM_OPENGL_FBO` → `ra_gl_ctx_resize(fbo->w, fbo->h)`）→ `vo_gpu_next.c:1904-1907` `gpu_ctx_resize(vo->dwidth, vo->dheight)` → `osd_render`。因此 Flutter 侧只要把 `width × devicePixelRatio` 的物理尺寸传给渲染 API，字形就是 HiDPI 清晰的；`--hidpi-window-scale` 只影响 mpv 自己的窗口（man `:3809-3812`），与 `vo=libmpv` 无关。
- **MEM-04 旋钮评估顺序建议（只写文档配方，用户裁定 ⑦）：** ① `sub-ass-prune-delay`（只对超长 ASS 有收益，且有 `sub-seek` 副作用）→ ② `sub-glyph-limit` / `sub-bitmap-max-size`（连 OSD 对应项；先测重特效场景的缓存命中再决定）→ ③ `embeddedfonts=no`（直接破坏保真，仅记录数值）→ ④ `sub-blur` / `sub-gauss` = 0（默认已是 0，只需确认 example 不设）。

---

## Filters & Timeline (deferred)

- **SDH 过滤：** mpv `sub-filter-sdh` / `-harder` / `-enclosures`（`options.rst:3257-3278`）；Kodi 的 `Enable parsing for closed captions`（要求轨带 hearing-impaired 标记或文件名含 SDH）；PotPlayer `Remove {[ ], ( )}`（`English.ini:514`）；MPC-HC 在线搜索可 `Prefer subtitles for hearing impaired`。仅记录。
- **正则过滤：** `sub-filter-regex` 在 Windows 构建不编译、`sub-filter-jsre` 需 MuJS（本轮未重新核实，沿用 `.planning/research/FEATURES.md` 结论，CLAIMED）；PotPlayer `Ignore files containing any of the following word(s)`、`Ignore HTML tag(s)`；MPC-BE `Automatically detect code page`。
- **字幕列表点击跳转：** PotPlayer `Browse/Edit/Sync Subtitles...`（Alt+E，`English.ini:2754`）、MPC `Subresync` 窗口（`mpc-hc.rc:2680-2720`）、IINA 无、VLC 4 的字幕时间书签。mpv 原语：`sub-step` / `sub-seek`（`player/command.c:7713, 7724`）、`sub-text` / `sub-start` / `sub-end`、整轨 `sub-lines`（推迟项 SUBS-F1）。

---

## mpv Defaults vs Click-to-Play Gaps

| 选项 | 0.42.0 默认 | file:line | 够用？ | App 需要补什么 |
|---|---|---|---|---|
| `sub-auto` | **`exact`**（零初始化；枚举 no/-1 exact/0 fuzzy/1 all/2） | `options/options.c:743-744`；声明 `options.h:364`；语义 `options.rst:2913-2922` | **不够** | 只认「片名完全相同」或「片名 + 2–3 字母语言后缀 / sdh、hi、cc、forced、default」（`misc/language.c:301-386`；`player/external_files.c:136-160`）。中文命名 `片名.简体中文.ass` / `片名.双语.ass` 不加载。面向中文用户建议启动期 `sub-auto=fuzzy`（包含片名即加载，优先级 +2）；或 `all` + `sub-file-paths` 指向字幕库 |
| `slang` | **空** | `options.c:646`（无默认） | **不够** | 空时走 OS 语言（`loadfile.c:678-682`）。Windows：`GetUserPreferredUILanguages`（`osdep/language-win.c:38-58`，**不读 `LANG`**）；macOS：`CFLocaleCopyPreferredLanguages`（`language-mac.c:25-43`）；POSIX：`LANGUAGE/LC_ALL/LC_MESSAGES/LANG`（`language-posix.c:25-83`）。**但 OS 语言路径只在 default / forced / 外挂轨里挑**（`:726` `lang_match = !os_langs && …`；排序里 default 先于语言匹配 `:589-599`，注释 `:556-572`）。→ App 用自身 locale 显式下发 `slang`（如 `zh,zh-Hans,chi,zho,en,eng`；`zh/zho→chi` 归一 `language.c:234-235`） |
| `subs-match-os-language` | `yes` | `options.c:651, 1084`；`options.rst:175-179` | 够（`slang` 一旦设置即被忽略） | 无 |
| `subs-fallback` | `default`（1） | `options.c:652, 1085`；`options.rst:181-184` | 看策略 | `default`：无语言匹配时仍选 default 标记轨（可能是英文字幕）。若要对齐 PotPlayer「不自动选非首选语言」/Jellyfin `None`，设 `subs-fallback=no`——**用户裁定** |
| `subs-fallback-forced` | **`yes`**（1） | `options.c:653-654, 1086`；`options.rst:186-191` | 够 | 无（订正同级文档的 `no`） |
| `subs-with-matching-audio` | `yes`（2） | `options.c:649-650, 1083`；`options.rst:167-173` | 看策略 | 默认「音频与字幕同语言也出字幕」。Jellyfin `Smart` / Plex `Shown with foreign audio` 的默认是 `forced`——**用户裁定** |
| `sid` / `secondary-sid` | `auto`(-1) / `no`(-2) | `options.c:640-641, 1076-1081` | 够 | 默认只显示一条字幕，插件不设 `secondary-sid` 即满足 |
| `sub-ass-override` | **`scale`** | `options.c:390-396, 413`；`options.rst:2735-2754` | 够 | 保持；绝不默认 `force/strip` |
| `secondary-sub-ass-override` | `strip` | `options.c:397-403, 414`；`:2756-2760` | 不适用 | 双字幕已推迟 |
| `embeddedfonts` | `yes` | `options.c:332, 372`；`:2622-2624` | 够 | 无 |
| `sub-ass-use-video-data` | `all`（2） | `options.c:329, 369`；`:2775-2799` | 够 | 无（取代了 0.39 删除的 `sub-ass-vsfilter-aspect-compat/-blur-compat`，`interface-changes.rst:396-403`） |
| `sub-ass-vsfilter-color-compat` | `basic`（1） | `options.c:324, 368`；`:2816-2839` | 够 | 无 |
| `sub-hinting` | `none`（0，零初始化） | `options.c:337-339`；`:2671-2684` | 够 | 无 |
| `sub-shaper` | `complex`（1） | `options.c:340, 371`；`:2689-2696` | 够 | 无 |
| `sub-scale-by-window` | `yes` | `options.c:344, 363`；`:2592-2598` | 够 | 无 |
| `sub-scale-with-window` | `yes` | `options.c:345, 365`；`:2600-2614` | 够 | 无 |
| `sub-ass-scale-with-window` | `no` | `options.c:346`；`:2616-2620` | 够 | 无（特效版面相对视频） |
| `sub-use-margins` | `yes` | `options.c:322, 364`；`:2768-2773` | 够 | 无 |
| `sub-ass-force-margins` | `no` | `options.c:323`；`:2762-2766` | 够 | 无 |
| `blend-subtitles` | `no` | `options.rst:8126-8146` | 够 | 无 |
| `sub-glyph-limit` / `sub-bitmap-max-size` | `0` / `0` → libass 10000 / 128 MiB | `options.c:353-354`；`:2714-2724`；`sd_ass.c:290`；`libass/ass_render.h:43-47` | 够（MEM-04 再评估） | 只写文档配方（用户裁定 ⑦） |
| `sub-font-provider` | `auto`（Windows = DirectWrite） | `sub/osd.c:73-74`；`sub/ass_mp.c:89-96`；`:3351-3363` | 够 | 无 |
| `sub-fonts-dir` | `~~/fonts` | `sub/osd.c:75-76`；`:3365-3371` | 够 | 文档：字幕组字体目录放这里；注意「fonts are loaded into memory」（libass#548 旧问题已修，CLAIMED） |
| `sub-font` / `sub-font-size` | `sans-serif` / 38 | `sub/osd.c:104-105`；`:3082-3103` | 够 | 仅对非 ASS 文本生效 |
| `sub-ass-prune-delay` | `-1` | `options.c:342, 366`；`:2698-2712` | 够 | 不进默认 |
| `sub-hdr-peak` / `image-subs-hdr-peak` | `auto` / `1000` | `vo_gpu_next.c:244-247, 274`；`:2873-2891` | 够 | 真实 HDR 屏实测 `ref_luma`（UNVERIFIED） |
| `target-colorspace-hint` | `auto` | `options.rst:7406-7417` | 够 | 无 |
| `sub-auto-exts` | 19 种（ass idx lrc mks pgs rt sbv scc smi srt srv3 ssa sub sup utf utf-8 utf8 vtt ytt） | `options.c:745, 1119-1140` | 够 | 无 |
| `sub-codepage` | `auto`（uchardet） | `options.rst:2932-2935` | 够 | 无（SUBY-06 实测） |
| `sub-clear-on-seek` / `sub-past-video-end` | `no` / `no` | `options.c:348, 350`；`:3049, 3075` | 够 | 无 |
| `autoload-files` | `yes` | `options.c:741, 1056`；`:8586` | 够 | 无 |

**结论：** 「点开即用」只需要 App 补 **两项**（`slang` 显式、`sub-auto=fuzzy`）+ **两项策略裁定**（`subs-fallback`、`subs-with-matching-audio`），其余默认值已够用。

---

## Implications for a Thin API

全部落在 mpv 原生属性 / 命令 / 选项，零新增依赖、不改构建配方、不做 Dart 侧解析或自绘：

| 面板 / API 需求 | mpv 原语 | file:line | 备注 |
|---|---|---|---|
| 列出字幕轨 | 属性 `track-list`（`type==sub`） | `player/command.c:2153-2171` | 显示名 `title ?: lang`；标注 `forced` / `image` / `external` / `hearing-impaired` |
| 点一下切换 | 属性 `sid=<id>`；关闭 `sid=no` | `options.c:640`；`loadfile.c:800-828` | 不重载；`track-list` 变更事件用于刷新高亮 |
| 加载外挂 | 命令 `sub-add <url> select [title] [lang]` | `command.c:7754-7772` | 异步；可带 `forced` / `hearing-impaired` 等标记位 |
| 移除 / 重载 / 重扫 | `sub-remove` / `sub-reload [id]` / `rescan-external-files keep-selection` | `command.c:7821, 7840` | 异步；#16580 守卫见 SUBT-05 |
| 延迟 | 属性 `sub-delay`；`sub-step` / `sub-seek` | `command.c:7713, 7724` | 步长由 App 给（成熟播放器都做成设置） |
| 显隐 | 属性 `sub-visibility` | `options.c:388` | 隐藏但继续解码 |
| 样式 | `SubtitleStyle` → `sub-*` 选项；`sub-ass-override` 五档枚举 | `sub/osd.c:47-77`；`options.c:390-403` | 只下发用户显式字段；`sub-font-provider` / `sub-fonts-dir` 只放启动期 |
| 启动期策略 | `sub-auto` / `subs-fallback` 枚举；`slang` / `sub-file-paths` / `sub-codepage` 走 options map | `options.c:646-654, 736, 743-745` | 默认建议 `sub-auto=fuzzy` + 显式 `slang` |
| 字体目录 | `sub-fonts-dir`（启动期） | `sub/osd.c:75-76` | 覆盖「缺字体」这一最大社区痛点 |

1. **选择面板（P2）的数据源**即上表前两行；面板本身落在 example / 现成部件属 SUBT-10 待裁定项。
2. **语言名本地化：** mpv 只给 ISO 码。Flutter 没有内置的「语言码 → 本地化名」表（`WidgetsLocalizations` 不提供）。零依赖做法 = 包内一张小常量表（zh/en/ja/ko/de/fr/es/… 的简中 / 英文 / 日文等写法）；否则只能显示 ISO 码——**见裁定 ③**。
3. **保真红线（文档 + 测试矩阵 SUBY-05/08）：** 默认不触碰 `sub-ass-override` / `embeddedfonts` / `sub-ass-use-video-data` / `sub-ass-vsfilter-color-compat` / `sub-hinting` / `sub-ass-scale-with-window`；IINA 面板警告「Setting style options for ASS subtitles may break rendering」应原样进文档；SUBY-08 样本按上节「特效 × 开关」表逐项覆盖。
4. **HDR：** 不需要任何 API；SUBI-04 的 HDR 叠加色域探针跑 `libass_overlay_color` 路径即可。
5. **外挂文件改动自动重载**（PotPlayer / MPC-BE 有）没有 mpv 原语，需 App 侧文件监视 + `sub-reload`（已推迟 SUBT-F2）；**在线字幕搜索**（IINA / MPC / Kodi / PotPlayer 都有）完全在播放器之外——两者都标注「超出薄拼接边界，需用户裁定」。

---

## Decisions for the User

1. **`sub-auto` 默认档：** `fuzzy`（中文命名点开即用，代价是可能多加载几条同名外挂，例如 `.zh` 与 `.chs` 同时存在——它们都会进面板，由用户点选）还是保持 mpv 默认 `exact` 仅写文档？建议 `fuzzy`。
2. **`slang` 的来源：** 用 Flutter `PlatformDispatcher.locale` 推导并下发（跨平台一致），还是信任 mpv 的 OS 语言路径（只在 default/forced/外挂轨里挑）？建议前者。
3. **语言名本地化：** 包内常量表（零依赖、覆盖常用语言）/ 只显示 ISO 码 / 面板完全交给 example App。建议：包内常量表 + 面板在 example（面板落点已有待裁定项 SUBT-10）。
4. **「音频是母语也出字幕」还是「只在音频为外语时出字幕」：** 即 `subs-with-matching-audio` 取 mpv 默认 `yes` 还是 `forced`（Jellyfin Smart / Plex 的默认）。建议 `yes`（用户目标是「选哪种就显示哪种」，宁可多出一条可一键关掉的字幕）。
5. **无首选语言轨时是否退回 default 标记轨：** `subs-fallback=default`（mpv 默认）还是 `no`（对齐 PotPlayer「不自动选非首选语言」）。建议 `default`，面板里一点即关。
6. **弱机逃生口：** 是否在文档里提供「关掉 ASS 动画 / 样式」配方（`sub-ass-override=strip`）？建议只写文档、不做成 API 开关。
7. **超出薄拼接边界（需裁定，不建议本里程碑做）：** 在线字幕搜索 / 下载（IINA、MPC、Kodi、PotPlayer 都有）、字幕文件改动自动重载的文件监视器（PotPlayer / MPC-BE 有；mpv 只有手动 `sub-reload`，已推迟 SUBT-F2）、`sub-lines` 整轨清单（SUBS-F1）。
8. **同级文档订正是否回写：** `mpv-subtitle-source-map.md` 第 112 行 `subs-fallback-forced` 默认应为 `yes`（`options.c:1086`）；该文件在 `.planning/tmp/`，是否由编排者订正由用户/编排者决定（本轮未改任何仓库文件）。

---

## Sources

**一手（VERIFIED）**
- mpv 0.42.0 vendored：`options/options.c`、`options/options.h`、`DOCS/man/options.rst`、`DOCS/interface-changes.rst`（分段头：0.42.0 `:34`、0.41.0 `:183`、0.40.0 `:248`、0.39.0 `:382`、0.37.0 `:529`）、`misc/language.c`、`osdep/language-win.c`、`osdep/language-posix.c`、`osdep/language-mac.c`、`meson.build:439,459,548`、`player/loadfile.c`、`player/external_files.c`、`player/command.c`、`sub/osd.c`、`sub/sd_ass.c`、`sub/ass_mp.c`、`sub/dec_sub.c`、`sub/packer.c`、`video/out/vo_gpu_next.c`、`video/out/opengl/libmpv_gl.c`。
- libass 0.17.5（官方 tag，经 GitHub API）：`libass/ass_render.h:43-47`、`ass.h:598-607`、`ass_types.h:158-195`、`ass_render.c:3439-3440`、`README.md:3`。
- MPC-HC `src/mpc-hc/mpc-hc.rc`（clsid2/mpc-hc @ develop）；MPC-BE `src/apps/mplayerc/mplayerc.rc`（@ master）；IINA `iina/Base.lproj/Localizable.strings`（@ develop）；VLC `src/libvlc-module.c`、`modules/gui/qt/menus/menus.cpp`、`modules/gui/qt/dialogs/preferences/simple_preferences.cpp`、`modules/control/hotkeys.c`、`modules/codec/libass.c`（videolan/vlc @ master）；mpv.net `docs/manual.md`；Jellyfin web `src/strings/en-us.json`。
- Kodi 官方 wiki：`kodi.wiki/view/Subtitles`、`kodi.wiki/view/Settings/Player/Subtitles`。Infuse：`support.firecore.com/hc/en-us/articles/215090967-Using-Subtitles`、`…/360015608854-Settings-Overview`。YouTube Help `answer/100078`。Aegisub：`aegisub.org/docs/latest/ass_tags/`、`aegisub.org/blog/vsfilter-hacks`。
- PotPlayer 纯文本资源（只读）：`D:\PotPlayer\Language\English.ini`、`D:\PotPlayer\CmdLine64.txt`。

**社区 / issue（CLAIMED）**
- mpv#18286、mpv#13381（issue 线程经 GitHub API 读取）、mpv#9986（仅标题/状态）。
- madVR / JRiver 字幕白电平：reddit r/htpc `qt0awr`、doom9 `t=183188`、yabb.jriver.com `topic=138456.0`、madvrenvy.com DSO 白皮书。
- Plex 字幕模式：forums.plex.tv `39838`、python-plexapi 文档。
- B 站 CC 面板：bilibili 专栏 `cv17581547`、CSDN `gitblog_01392/148418976`、kuku.baidu.com 教程页。
- 字体缺失社区帖：RiderLty/fontInAss README、zrstea.com/261、知乎 p/430044506、bbs.acgrip.com thread-9089、meta.appinn.net t/95078。
- 过滤器可用性沿用 `.planning/research/FEATURES.md`。

**UNVERIFIED（本轮未取得资料或未跑）**
- nPlayer 的字幕面板 / 设置细节（未取得帮助文档）。
- Plex 官方支持文章（两处 URL 均 404）。
- Kodi「Preferred subtitle language」是否接受多语言、是否自动识别系统语言（页面仅指向子页）。
- YouTube「Auto-generated / Auto-translate」列表细节；B 站官方帮助页（仅第三方文章）。
- madVR 字幕白电平的精确数值（203 nit 为社区说法）。
- `GetUserPreferredUILanguages` 在各 Windows 版本返回的标签形态（代码已读，未运行）；mpv OS 语言路径在真实 zh-CN Windows 上的实际选轨结果。
- 本插件交换链下 `get_ref_luma()` 的返回值与 HDR 屏上字幕亮度。
- libass DirectWrite provider 对中文商业字体族名的匹配行为（未读 `ass_fontselect.c`）。
- 特摄字幕组的公开制作规范；Jellyfin `Smart` 模式对图形/文本轨的具体取舍。
