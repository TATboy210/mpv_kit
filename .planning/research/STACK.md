Replaces the v0.1.10-era STACK.md (dated 2026-12-04)

# Stack Research

**Domain:** Flutter 桌面 libmpv 插件 — v0.1.11 字幕里程碑的栈变更面（ROUT / SUBI / SUBT / SUBS / SUBY / CLEAN / MEM / REL）。非 greenfield：现有栈已验证，本轮只回答「新字幕能力需要增减什么」
**Researched:** 2026-12-27
**Confidence:** HIGH（运行时零新增依赖 / 能力→原语映射 / pana 评分机制）/ MEDIUM（libass 未发布修复对本 bundle 的运行期影响量级——仅源码级定性，未实测）

证据标注：**VERIFIED-亲读** = 本轮直接读到一手来源（vendored mpv 源码、`native/build/*`、三包 pubspec、仓库 Dart 源码与 CI、GitHub REST API 实时响应、pana 源码 tag `0.23.19`、pub.dev 实时页面）；**VERIFIED-源码图** = 取自编排者同日核实的 `.planning/tmp/v0111-pre/mpv-subtitle-source-map.md`（带 file:line）；**CLAIMED** = 第三方转述（issue / PR 状态沿用 `community-subtitle-research.md`，未逐条复核）；**UNVERIFIED** = 未能确认，须阶段内实测。VERIFIED 只表示「读到了」，不表示「在真实 bundle 上跑过」；按约束本轮未运行任何构建或测试（唯一的本地执行是不写文件的 `dart format --output=none` 检查）。

## 结论先行

| 问题 | 结论 | 一句话理由 |
|------|------|-----------|
| 运行时依赖 | **零新增**：Dart 包 0 / 原生库 0 / pub 依赖 0 | 每项目标能力都由冻结 bundle 内的 mpv 0.42.0 + libass 0.17.5 + FFmpeg 8.1.3 + uchardet 0.0.8 + iconv 提供，并经已有 `MpvOptions` / 命令 / 属性可达（见能力表） |
| 新增物是什么 | 只有 Dart 源码与文档：一个零逻辑 `SubtitleStyle` 值对象、轨道 / 二级字幕 / 时间线状态绑定、`MpvTrack` 三个字段、启动期类型化配置 | 全部是对既有 mpv 原语的薄拼接，不触碰 `RenderBackend`、原生插件代码与 golden |
| 构建配方 | 不改；冻结只造成 3 个能力缺口（MuJS 正则 / Windows 正则 / SRV3），均可文档标注 | 有原生替代或属已排除项 |
| 版本现状 | mpv 0.42.0 与 libass 0.17.5 **就是上游最新 release**；harfbuzz / freetype / fribidi 落后但本 milestone 不需要 | libass master 领先 65 个未发布提交，含与本 bundle 直接相关的内存安全修复 → 只作决策点 |
| REL 工具链 | 只需 SDK 自带命令（`dart format`、`pub downgrade`）与全局工具 pana；另发现 mpv_kit_video 平台分的真实成因是「macOS 插件无 SwiftPM」，不是缺 Android / iOS | pana 源码与 pub.dev 实时页双重核实；但格式化会触碰保护面内的两个文件，需用户确认 |

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| 自带 libmpv（`mpv_kit_libs` 分发，vendored `native/mpv`） | mpv 0.42.0，client API 2.6；上游最新 release 仍为 v0.42.0（2026-11-05，VERIFIED-亲读） | 字幕子系统全部原语的提供方：选项 / 命令 / 属性、外挂发现、二级字幕、时间线属性 | 进程内已有、六目标已验证；字幕合成完全在 libmpv 内部完成，插件原生代码不参与 |
| libass | 0.17.5（`native/build/deps.sh:487-500`）；上游最新 release 即 0.17.5（2026-06-24，VERIFIED-亲读） | 文本字幕整形、排版、光栅化 | 唯一的文本字幕渲染器（mpv 无替代路径）；mpv 仅要求 ≥ 0.12.2（`meson.build:33`），0.17.5 满足 `sub-ass-prune-delay` 所需的 ≥ 0x01703010 |
| FFmpeg（LGPL，`ffmpeg.sh`） | 8.1.3（`ffmpeg.sh:10`） | 文本字幕 demux + 解码为 ASS 事件、位图字幕解码、iconv 码表转换 | 字幕面上不存在任何「仅 FFmpeg 9」的能力（见 What NOT to Use）；FFmpeg 9.0 反有 ASS 回归（mpv#18532，CLAIMED） |
| harfbuzz / freetype / fribidi | 14.6.0 / 2.14.3 / 1.0.17（`deps.sh:478,467,473`） | 整形 / 字形光栅化 / 双向文本 | 配方内与 libass 自洽；上游已有 15.2.0 / 2.15.0 / 1.0.18（VERIFIED-亲读），但本 milestone 无所需 |
| uchardet + iconv | uchardet 0.0.8（`deps.sh:503-506`，上游最新即 0.0.8，2022-12-08）；mpv 以 `-Duchardet=enabled -Diconv=enabled` 构建（`build.sh:101-102`） | `sub-codepage=auto` 的编码探测 | mpv 的 uchardet 门控依赖 iconv（`meson.build:800-808`），配方已同时显式打开 |
| Dart 3 / Flutter（既有 FFI 绑定层） | `sdk: ^3.10.0`、`flutter: ">=3.38.0"`；本机 Dart 3.14.3 / Flutter 3.50.3 | 薄拼接 API 的载体 | 生成的 `MpvOptions` 已含约 90 个 `sub-*` / `secondary-sub-*` / `slang` / `subs-*` 常量（`packages/mpv_kit/lib/src/generated/options.dart`，grep 行数；PROJECT.md 记 92） |

### Supporting Libraries

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `package:ffi`（已在 `mpv_kit`） | ^2.2.0 | 既有 FFI 用法 | 既有；字幕 API 不需要新 API |
| `package:meta`（已在 `mpv_kit`） | ^1.19.0 | `@immutable`、`@visibleForTesting` | `SubtitleStyle` 值对象标注 `@immutable` 即可，不需要任何等值 / 拷贝包 |
| `package:crypto`（已在 `mpv_kit_video` / `mpv_kit_libs`） | ^3.0.8 | 既有 sha256 校验 | 与字幕无关 |
| `code_assets` / `hooks`（已在 `mpv_kit_libs`） | ^2.2.0 | 既有构建钩子 | 与字幕无关 |
| （无） | — | **本 milestone 零新增** | 任何新条目都应视为违反裁定，回到用户处 |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| `dart format --output=none --set-exit-if-changed .` | 找回并保住 pana 的格式分 | 仓库目前**没有任何** Dart 格式门禁（`.github/workflows/*.yml` 与全仓 grep 均无；`release.yml` 的 "format" 是像素格式矩阵测试，VERIFIED-亲读）。待格式化的 `lib/` 文件里有 `mpv_kit_video/lib/src/video_controller.dart`（`RenderBackend` 生命周期）与 `mpv_kit/lib/src/core/mpv.dart`（dispose 生命周期），**均在保护面内**——纯空白变更，但应作为独立的纯格式提交并跑 golden 复验，是否允许触碰需用户确认 |
| `flutter pub downgrade` + `flutter analyze` | 验证依赖下界 | pana 的下界检查就是这条命令（页面原文给出复现步骤）；提示用 `dart pub upgrade --tighten` 收紧约束 |
| pana（`dart pub global activate pana` → `dart pub global run pana <目录副本>`） | 发布前本地预评分 | pub.dev 官方文档给出的流程；pana 会修改被分析目录，须先拷贝。全局工具，不进任何 pubspec |
| `gh` CLI | SUBI 社区取证、ROUT 的「gh 社区取证」路由 | 本机 `/c/Program Files/GitHub CLI/gh`，已登录，经 `https_proxy=http://127.0.0.1:7897` 可用（core 限额 5000，VERIFIED-亲读）；裸 `curl` 同样可走该代理 |
| `.claude/skills/`（项目内 skill 目录） | ROUT 路由 skill 的安装位置 | 已存在 4 个项目内 skill（`debug-issue` / `explore-codebase` / `refactor-safely` / `review-changes`）作为先例；本机**不存在**名为 `code-review-graph` 的 skill；Context7 在本会话不可用（无 MCP、无 CLI） |

## 能力 → 提供方 → mpv 原语 → 冻结 bundle 状态

| 能力 | 提供方（组件 + 版本） | mpv 原语（选项 / 命令 / 属性） | 状态 | 已知限制 |
|------|----------------------|-------------------------------|------|----------|
| 文本字幕渲染（ASS 原生；SRT / SSA / WebVTT / SAMI / SubViewer / MPL2 …） | libass 0.17.5 + harfbuzz + freetype + fribidi；非 ASS 文本由 FFmpeg 8.1.3 经 `sub/lavc_conv.c` 解码为 ASS 事件；驱动 `sd_ass`（`dec_sub.c:43-50`） | 选项 `sub-ass`、`sub-ass-override`、`sub-ass-style-overrides`、`sub-ass-styles`、`sub-hinting`、`sub-shaper`、`sub-font*` / `sub-color` / `sub-*` 样式组（`sub/osd.c:46-118`） | **可用** | WebVTT 走 `TEXTSUB_UTF8`（`demux_lavf.c:169,217`，VERIFIED-亲读）→ 不做编码探测、样式标签被忽略；mpv 只经 `ass_new_track` + `ass_process_chunk/codec_private` 喂数据（`sd_ass.c:262,277,387`） |
| 位图字幕（PGS / VobSub / DVB / XSUB / ARIB / Teletext） | FFmpeg 8.1.3 位图解码器 + `sd_lavc`（`sub/sd_lavc.c:73-97`），不经 libass | 选项 `sub-forced-events-only`、`stretch-dvd-subs`、`stretch-image-subs-to-screen`、`image-subs-video-resolution`、`sub-gauss`、`sub-gray`、`teletext-page`、`sub-lavc-o`、`sub-create-cc-track` | **可用** | 外挂 `.sup` seek 后漏显（mpv#18676，CLAIMED open）；HDR / DV 下 PGS 色偏（#18286，base 含 #18395 部分修复，PR #19055 open，VERIFIED-亲读）；`sub-lines` 不报位图时间（PR #18433 open） |
| 外挂字幕发现 | mpv 自身 `player/external_files.c:71-198` + `player/loadfile.c:1096-1151` | 选项 `sub-auto`（no / exact / fuzzy / all）、`sub-file-paths`、`sub-auto-exts`、`autoload-files`、`sub-files`、`external-files`、`slang`、`subs-fallback`、`subs-fallback-forced`；命令 `sub-add`、`rescan-external-files`、`change-list` | **可用** | `sub-file-paths` 为静态选项、相对媒体目录解析（mpv#9767）；`sub-auto` 在加载时求值，改后须 `rescan-external-files`（默认 `reselect` 会重选音 / 字幕轨）；无「外挂优先于内嵌」单选项 |
| 编码探测 | uchardet 0.0.8 + iconv；链路 `misc/charset_conv.c:101-137`（VERIFIED-亲读） | 选项 `sub-codepage`（`demux/demux_lavf.c:112`）：`auto` / 码表名 / `+码表名` 强制 | **可用** | 仅作用于外挂文本字幕（容器内字幕假定 UTF-8）；顺序 = `+cp` 强制 → BOM → 合法 UTF-8 → uchardet → 失败回落 `UTF-8-BROKEN`；Windows 上 iconv 的来源与码表覆盖 UNVERIFIED |
| 内存字幕 | mpv `stream/stream_memory.c`（`meson.build:202`，无条件编译） | 命令 `sub-add memory://<percent-encoded 数据> [select\|auto\|cached] [title] [lang]`（异步命令，须等回复） | **可用** | `sub-add` 无 `memory` 标志位；`sub-text` 只读（mpv#16593），注入文本只能走 `sub-add` / `osd-overlay`；载荷上限 UNVERIFIED |
| 二级字幕 | 第二个 `dec_sub`（`order=1`）+ `OSDTYPE_SUB2`（`sub/osd.c:184-185`），同一条 libass 管线 | 选项 `secondary-sid`、`secondary-sub-delay/pos/scale/visibility/ass-override`（`options.c:380-417`；`secondary-sub-scale` 为 0.42 新增）；属性 `secondary-sub-text[/ass\|/ass-full]`、`secondary-sub-start/end/lines` | **可用** | 无第二份 `slang`；位图作二级不可重定位且与主字幕重叠；`sub-speed` 作用于全部字幕（无 `secondary-sub-speed`） |
| 同步与导航 | mpv `sub/dec_sub.c:107-127`（PTS 映射）+ `SD_CTRL_SUB_STEP` | 属性 `sub-delay` / `secondary-sub-delay` / `sub-speed` / `sub-fps`；命令 `sub-step <±n> [primary\|secondary]`、`sub-seek <±n> [flags]`（`command.c:7713-7734`） | **可用** | 无字幕或未播放时 `sub-step` / `sub-seek` 静默 no-op；`sub-reload` 可能动 `sid` / `secondary-sid`（mpv#16580，CLAIMED open）→ API 侧读回重设；两点同步、最短 / 最长停留无对应能力（Tier 3） |
| 样式覆盖 | mpv `ass_configure`（`sd_ass.c:540-660`）→ libass 选择性覆盖 | 选项 `sub-ass-override` = no / yes / scale / force / strip（五档，PotPlayer 四档可一一映射）、`sub-ass-style-overrides`、`sub-scale`（0–100）、`sub-pos`（0–150）、`sub-bold` / `sub-italic` / `sub-border-style` … | **可用** | **mpv#19022：libmpv 0.42.0 暂停时改 `sub-ass-override` 丢 ASS 事件（PR #19054 open，VERIFIED-亲读）= SUBI 首要验证项**；这些选项触发 `UPDATE_SUB_HARD`（字幕解码器重建）；`force` 下样式覆盖语义易混（#14800 / #15773） |
| SDH / 正则过滤 | SDH = `sub/filter_sdh.c`（无构建依赖）；正则 = `sub/filter_regex.c`（POSIX）；JS = `sub/filter_jsre.c`（MuJS） | 选项 `sub-filter-sdh`、`sub-filter-sdh-harder`、`sub-filter-sdh-enclosures`（默认 `()` `[]` `（）`，`sd_ass.c:77-96`）；`sub-filter-regex*`；`sub-filter-jsre` | SDH **可用**（六目标）；regex **Windows 不可用**；jsre **全平台不可用** | Windows 上 `sub-filter-regex*` **选项仍被接受但静默无效**：选项表 `sd_ass.c:80-84` 无条件注册，过滤器表 `:103-113` 才有 `HAVE_POSIX` / `HAVE_JAVASCRIPT` 门控（VERIFIED-亲读）→ API 不得把「设置成功」当「生效」 |
| 时间线事件 | mpv `dec_sub` + sd 驱动 `get_times` / `get_lines` | 属性 `sub-text[/ass\|/ass-full]`、`sub-start`、`sub-end`、`sub-lines`（0.42 新增）及 `secondary-*` 对应项（`command.c:4843-4859`）；通知经 `MPV_EVENT_TICK` → 属性变更（`command.c:4936-4945`）；轨列表 `track-list` / `current-tracks/sub[/2]` | **可用** | **mpv#19053：文本轨前瞻窗口为空时对 `(NULL, 0)` 调 `qsort`**（`dec_sub.c:622-637`；未选轨或位图轨时属性返回 UNAVAILABLE，`command.c:3566-3584`，VERIFIED-亲读）——属 UB，是否真崩取决于平台 CRT；公开事件中没有 `TRACK_SWITCHED` / `TRACKS_CHANGED`，只能观察属性 |
| 字体（系统 provider + 内嵌 + 外部目录） | libass 0.17.5 内置 provider：Windows DirectWrite / macOS CoreText / Linux fontconfig（`deps.sh:491-496`）；mpv↔libass 字体面 `sub/ass_mp.c` | 选项 `sub-font`、`sub-font-provider`（auto / none / fontconfig，`sub/osd.c:73-74`）、`sub-fonts-dir`、`embeddedfonts`（`sd_ass.c:255 ass_set_extract_fonts`、`:190 ass_add_font`） | **可用** | mpv 不暴露 coretext / directwrite 选择；可变字体不支持（libass#386，CLAIMED open）；0.17.5 之后的 DirectWrite 泄漏与 CoreText 缓冲区修复不在 bundle 内（见版本核对） |

### MEM：可用的原生旋钮（零代码）

| 旋钮 | 调用点 | 默认 | 作用 |
|------|--------|------|------|
| `sub-ass-prune-delay` | `sd_ass.c:286 ass_configure_prune` | -1（关闭） | 丢弃旧事件；默认整个 `ASS_Track` 常驻内存。设 10–30 s 可让长字幕文件的有界 |
| `sub-glyph-limit` / `sub-bitmap-max-size` | `sd_ass.c:290 ass_set_cache_limits` | 0（libass 内部默认） | 字形缓存条数 / 位图缓存 MB 上限 |
| `osd-glyph-limit` / `osd-bitmap-max-size` / `osd-ass-prune-delay` | `osd_libass.c:137-139` | 0 / 0 | OSD 渲染器有**另一份独立**的 libass 缓存，调优时须一起设 |
| `embeddedfonts` | `sd_ass.c:190,255` | yes | 把附件字体整份拷入 libass；ASS 测试文件带附件字体时是可关项 |
| `sub-blur` / `sub-gauss` | `sub/osd.c:68`、`options.c:316` | 0 | 逐帧临时缓冲；0.17.5 尚无 scratch 复用，保持 0 |

内存结构事实（源码级）：文本字幕在驱动接受预投包时被**整份预载**（`dec_sub.c:261-277`），成本正比于字幕文件大小；`sub-ass=no` 会为每个字幕解码器额外常驻一份完整 `ASS_Track`（`shadow_track`，`sd_ass.c:265`），MEM 场景应保持 `sub-ass=yes`；位图字幕最多缓存 4 个 `AVSubtitle`（`sd_lavc.c:34`），4K PGS 每显示帧拷贝（`:610`），故 PGS 单独记录增量；字幕合成路径随 `RenderBackend` 而异——GPU 路径是 overlay，软件回退路径由 `osd_draw_on_image` CPU 混合进视频帧（`sub/osd.c:460-492`），两者内存画像不同，MEM 报告须注明所用后端。

### 冻结配方造成的缺口

| 缺口 | 成因（证据） | 原生替代 / 处理 |
|------|--------------|-----------------|
| `sub-filter-jsre`（JS 正则） | `-Djavascript=disabled`（`build.sh:106`）→ 过滤器不注册（`sd_ass.c:109-111`） | SDH 过滤；非 Windows 用 POSIX 正则；文档标注 |
| Windows 无正则过滤 | `posix = not win32`（`meson.build:332`） | SDH 过滤（全平台可用）；API 在 Windows 不提供正则入口并文档标注 |
| SRV3 / YouTube 字幕渲染与 demuxer | `-Dsubrandr=disabled`（`build.sh:110`） | 无替代；`.srv3` / `.ytt` 虽在 `sub-auto-exts` 中，但只会落到 FFmpeg 的旧解码路径；文档标注 |
| libass 0.17.5 之后的修复 | 上游无新 release | 决策点（见版本核对）；如需则改 `deps.sh` 的 pin → **需用户重新裁定** |
| mpv v0.42.0 之后的修复 | vendored 0.42.0 | SUBI 先验证；若命中且需源码补丁 → 改 `native/patches/` 与 bundle 二进制 → **需用户重新裁定**（配方文件不动，但产物变化） |
| Lua 便利层（select.lua 的字幕轨选择等） | `-Dlua=disabled`（`build.sh:106`） | 全部由 Dart 薄 API 承担（轨循环、次优语言选择等） |
| libunibreak 断行库 | `-Dlibunibreak=disabled`（`deps.sh:497`） | 回退行为 UNVERIFIED（覆盖缺口） |

### 与现有三包分层的集成影响

| 层 | 预期改动 | 冻结配方 / 保护面影响 |
|----|----------|----------------------|
| `mpv_kit`（纯 Dart） | `MpvTrack` 补 `forced` / `image` / `external-filename`（`player/models.dart:23`）；在 `player.dart:229-234` 的既有 `_bind` 旁新增二级字幕与时间线状态；`sub-add` / `sub-remove` / `sub-reload` / `rescan-external-files` / `sub-step` / `sub-seek` 命令封装（既有 `addSubtitle` 在 `player.dart:1264`）；`SubtitleStyle` 值对象 → `sub-*` 属性 | 无。全部是 mpv 选项 / 命令 / 属性，不进入任何原生代码 |
| `mpv_kit_video` | 至多一层便捷门面（先例 `MpvThumbnailCompat`、`Anime4kAutoTier`） | 字幕功能不触碰 `RenderBackend` 生命周期、平台原生图形后端与 golden；字幕合成完全在 libmpv 内部。**唯一的例外是 REL 的 `dart format`**（见 Development Tools） |
| `mpv_kit_libs` | 无 | bundle 冻结，零改动 |
| `native/` | 无（只读） | — |

## Installation

```bash
# 无需任何 pub add，也无需重建 bundle。运行时依赖面与 v0.1.10 完全相同：
#   mpv_kit:        ffi ^2.2.0, meta ^1.19.0
#   mpv_kit_libs:   code_assets ^2.2.0, crypto ^3.0.8, hooks ^2.2.0
#   mpv_kit_video:  crypto ^3.0.8, flutter, mpv_kit ^0.1.2→真实最低版, mpv_kit_libs ^0.1.2→待裁定

# REL 阶段用到的工具链命令（SDK 自带或全局工具，均不进 pubspec）：
dart format --output=none --set-exit-if-changed .                      # 格式门禁（建议入 CI）
(cd packages/mpv_kit_video && flutter pub downgrade && flutter analyze)  # 依赖下界验证
dart pub upgrade --tighten                                             # 收紧约束（pana 页面提示）
cp -r packages/mpv_kit "$TMP/mpv_kit-pana" && dart pub global activate pana \
  && dart pub global run pana "$TMP/mpv_kit-pana"                      # 发布前本地预评分（pana 会改目录，先拷贝）

# 社区取证（ROUT「gh 社区取证」路由）：
export https_proxy=http://127.0.0.1:7897 http_proxy=http://127.0.0.1:7897
gh api repos/libass/libass/compare/0.17.5...master --jq '.ahead_by'
```

`pubspec.yaml` 预期改动：三包版本号 0.1.10 → 0.1.11；三包 description 缩短到 60–180 字符；`mpv_kit_video` 的两条依赖下界。**零新增条目。**

## 版本现状核对（2026-12-27 实查）

| 组件 | bundle 版本（证据） | 上游最新 release | 差距 | 本 milestone 是否需要 |
|------|---------------------|------------------|------|------------------------|
| mpv | 0.42.0 | v0.42.0（2026-11-05） | 无 | — |
| libass | 0.17.5（`deps.sh:487`） | 0.17.5（2026-06-24） | 无 release；master 领先 65 个提交 | 决策点 |
| harfbuzz | 14.6.0（`deps.sh:478`） | 15.2.0（2026-11-19） | 落后一个大版本 | 否 |
| freetype | 2.14.3（`deps.sh:467`） | 2.15.0（tag `VER-2-15-0`，2026-10-11） | 落后一个次版本 | 否 |
| fribidi | 1.0.17（`deps.sh:473`） | 1.0.18（2026-10-29） | 落后一个补丁版 | 否 |
| uchardet | 0.0.8（`deps.sh:503`） | v0.0.8（2022-12-08） | 无 | — |
| FFmpeg | 8.1.3（`ffmpeg.sh:10`） | tag 中已有 `n9.1` / `n8.1.4`（release 状态 UNVERIFIED） | 落后 | 否 |

mpv 侧：v0.42.0 → master 共 305 个提交（全量取回），`sub/` 下只有 `sub/packer.c` 变动（镜像池化，`412645e6e`）外加「截图后重绘混合字幕」（`19f31e25f`）与 vo_gpu_next 的 OSD 源重构；SUBI 关心的 #19054 / #19057 / #19043 / #19009 / #18990 截至 2026-12-26 **全部仍 open**（VERIFIED-亲读），不存在「已合并可直接回移」的版本。

### libass 0.17.5 → master：与本 bundle 相关的决策点

因配方冻结，下表**只作决策点记录，不建议现在升级**；libass 没有新 release，升级即把 pin 改到 master 提交，等于改 `deps.sh` → **需用户重新裁定**。

| 提交 | 内容 | 与本 bundle 的关系 | 触发条件 | 若命中的处置 |
|------|------|--------------------|----------|--------------|
| `7374ef23`（2026-11-30） | DirectWrite：释放泄漏的 font collection 与 file loader 引用 | Windows 走 DirectWrite（`deps.sh:495`）。每次系统字体回退查找泄漏一个 collection 引用；每次经私有流读字体（内嵌 / 附加字体，对应 `embeddedfonts`）泄漏一个 loader 引用 | 需要字体回退的字幕（CJK、emoji、缺字形）；**量级未测**（取决于 DWrite 是否缓存系统字体集合） | SUBI / MEM 在 Windows 上观察 Private Bytes 是否随渲染线性增长；命中 → 回用户处裁定 |
| `df6a29c5` / `3a41c69d` / `cd8fce77` / `1fdaa033` / `0dffdc9a` / `8605eb76`（2026-11-01） | 渲染器复用高斯模糊 / 盒式模糊的 scratch 内存与合成位图引用 | 对应 SUBI「libass 0.17.5 模糊临时内存」；作用于 `\blur`、`sub-blur`、`sub-gauss` 与描边光栅化 | 模糊 / 描边较重的 ASS 类型特效 | MEM 场景保持 `sub-blur=0`、`sub-gauss=0`；ASS 场景实测后再议 |
| `0268dc38` + `0d76336f`（2026-11-24） | shaper：单独跟踪 `btypes` 容量，修复堆溢出 | mpv 只把 `ASS_FEATURE_BIDI_BRACKETS` 置 1、从不置 0（`sd_ass.c:617-628`，VERIFIED-亲读）→ 默认 `sub-vsfilter-bidi-compat=no` 下不可达；仅「非默认 yes 运行时切回 no」后遇到 RTL + 括号长事件时可触达 | 罕见 | 文档标注不要运行时切换该选项；命中 → 回用户处裁定 |
| `4f815057` / `2e169116`（2026-12-06 / 11-12） | CoreText：修复 `cfstr2buf` 未终止缓冲；回退查找使用完整 UTF-16 范围 | macOS 走 CoreText（`deps.sh:494`），影响字体回退正确性 | macOS 字体回退 | macOS 真机字幕冒烟时留意 |
| `587bec52` / `bcfd58d0` / `841c5256` / `be773a5a` | fontselect 双重释放 / 非法释放 / 宽字符路径泄漏 / shaper 双重释放 | 分别在 `ass_add_font` 失败路径、取字体信息失败路径、`ass_open_dir` 回退、`hb_blob_create` 失败路径 | 均为失败路径，正常播放不可达 | 无 |
| `fada3a69`、`2592711c`、`4d0c8bee`、`e73230df`、`86efbb47`、`057a5334`、`b085eeb1` 等 | 只用 OpenType shaper；无字体时的矢量绘图；背景盒类型；文字装饰；符号字体偏移；旧阿拉伯语码表 | 渲染正确性修补 | `sub-font-provider=none`、`sub-border-style=background-box`、特定字体 | 文档标注 |
| `d4fa7104` / `1f0f8e34` / `fe25f506` | `ass.c`：`sub_recode` 越界写与尺寸溢出守卫 | **不在 mpv 路径上**：mpv 不调用 `ass_read_memory` / `ass_read_file`，编码转换发生在 demuxer（`sd_ass.c:262,277,387`，VERIFIED-亲读） | — | 无 |

## REL 工具链事实（pana 评分模型）

模型：conventions 30 / documentation 20 / platform 20 / static analysis 50 / dependencies 40 = **160**；pub.dev 实时页（2026-12-27 抓取）仍是该口径（"of a possible 160"）。帮助页已改写为「six categories」，把 SwiftPM 与 Wasm 单列为 "Support modern toolchains"，并声明 "The Pub scoring model evolves over time"；实际报告页把这条折在 Platform support 一栏内。发布当日应复核一次。

| 失分项 | 三包现状 | 恢复条件 | 机制证据 | 修了是否一定拿回 |
|--------|----------|----------|----------|------------------|
| 描述长度（conventions，10 分） | mpv_kit 213 / mpv_kit_video 191 / mpv_kit_libs 202 字符，均 0/10 | 长度 60–180。pana 硬判为 `< 50` 太短、`> 180` 太长（`report/template.dart:159-172`）；`length` 是 UTF-16 码元 | VERIFIED-亲读（源码 + 页面原文 "between 60 and 180 characters"） | 是（确定性检查）；注意别缩到 60 以下 |
| example（documentation，10 分） | 三包均 "No example found" | **包根目录** `example/` 下存在 14 个候选路径之一（`maintenance.dart:6-23`）：`example/README.md`、`example/example.md`、`example/{lib/,bin/,}main.dart`、`example/{lib/,bin/,}<pkg>.dart`、`…<pkg>_example.dart`、`…example.dart`；且无 screenshot 问题（`report/documentation.dart:30-57`） | 仓库根的 `example/` Flutter 应用不计入（pana 对三包均报无 example） | 是；但须是诚实可运行的示例并进入发布归档 |
| `dart format`（static analysis，50 分内扣 10） | mpv_kit 8 个、mpv_kit_video 5 个、mpv_kit_libs 1 个 issue | 用最新稳定 SDK 执行 `dart format .`；三包均无自定义 `formatter:` 配置（`analysis_options.yaml`） | 计分是阶梯函数：无错误 = 30，无警告 = 40，**无 lint 且无格式问题** = 50（`report/static_analysis.dart:42-52`），且只在无错误时才检查格式。本地只读格式检查（Dart 3.14.3，`--output=none`）得到的三包 `lib/` 不符合文件数为 8 / 5 / 1，与 pana 的 issue 数**逐一相等** → 全部 issue 都是格式问题 | 是（确定性检查 + 计数对账）。`test/` 下另有十余个文件不符合但未计入 pana 的 issue 数，原因未核实，故按 pana 自己的提示对整个包目录执行；无 CI 门禁会再次漂移，应同时补门禁 |
| 依赖下界（dependencies，20 分） | 仅 mpv_kit_video 失分：downgrade 分析 82 错误（`Anime4kMode` / `Anime4kVariant` 未定义、`Player.setAnime4kChain` 不存在） | 把下界提到真实最低版。`mpv_kit`：现声明 `^0.1.2`，而 Anime4K API 自 0.1.8、`ThumbnailEngine` 自 0.1.10（`CHANGELOG.md:46-53,30-34`）→ 至少 `^0.1.10`；`mpv_kit_libs`：`mpv_kit_video/lib` 对其**零 import**（VERIFIED-亲读），下界不由 API 决定而由 bundle pin 决定 → 需求阶段裁定 | 复现即 `flutter pub downgrade` + `flutter analyze` | 是；但下界须等全部代码落地后定稿（若 video 0.1.11 用到 mpv_kit 0.1.11 的新字幕 API → `^0.1.11`），且 **mpv_kit 必须先于 mpv_kit_video 发布**，否则 downgrade 解析不到 |
| 平台（platform，20 分） | mpv_kit_video 10/20 | **当前 pana 逻辑下平台分是 0 / 10 / 20 三档，与平台数量无关**（`report/multi_platform.dart:174-186`）：无平台 = 0；「支持 Web 但非 WASM-ready」或「iOS / macOS 插件无 SwiftPM（`isDarwinLegacyNativeBuild`）」= 10；其余 = 20 | 旁证：mpv_kit 只支持 5/6 平台却得 20/20；video 页面的 Note 原文与 `multi_platform.dart:143-144` 逐字一致 | 加 Android / iOS 声明**不会**拿回这 10 分（印证用户「不加空壳」裁定）；唯一杠杆是 macOS SwiftPM 支持（`macos/mpv_kit_video/Package.swift`）→ **需用户裁定**：不做则诚实上限确为 150；做则理论 170 |

分数算术（与用户预期一致）：mpv_kit 130 + 10 + 10 + 10 = **160**；mpv_kit_libs 130 + 10 + 10 + 10 = **160**；mpv_kit_video 100 + 10 + 10 + 10 + 20 = **150**。四项恢复点中，描述 / example / 格式是确定性检查，下界取决于代码落地后的真实最低版。

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| mpv 原生 `sub-*` 选项经 `MpvOptions` | 薄 API 为每个选项开命名参数 | 仅当裸选项表达不了缺口（`sub-add` 的 title / lang / 标志位、`memory://`、二级字幕状态绑定）——即用户裁定的「薄拼接 + 值对象」边界 |
| 零逻辑 `SubtitleStyle` → `sub-*` | 带校验与默认合并逻辑的样式类 | 永不（本里程碑）；非法值交给 mpv 拒绝，经既有 `ignoredOptionsForTesting` 可见 |
| `sub-add memory://` | `osd-overlay` 注入文本 | 仅当文本不属于字幕轨、不需要同步 / 双语 / 延迟时（PotPlayer 手动输入字幕，Tier 2） |
| 观察属性取 `sub-text` / `sub-start` / `sub-end` / `sub-lines` | Dart 定时轮询 | 仅作兜底；TICK 驱动的属性变更更省 |
| `sub-reload` | 移除后重新 `sub-add` | 内存字幕（`memory://` 无法重读）；并规避 #16580 的 sid 漂移 |
| SDH 过滤 | 正则过滤 | 仅非 Windows |
| libass 0.17.5（冻结） | libass master | 仅当 SUBI / MEM 实测命中已修复缺陷 → **需用户重新裁定** |
| 150 分（不做 SwiftPM） | 170 分（做 macOS SwiftPM） | 用户裁定；属打包工程，触及 `macos/` 原生构建布局 |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| Dart 字幕解析 / 渲染包（`subtitle` 0.2.0、`subtitle_wrapper_package` 2.2.1、`srt_parser_2` 2.0.2、`subtitle_toolkit` 0.0.2） | mpv 已内置全链路：FFmpeg demux + 解码（`demux_lavf.c:168-222` 的 TEXTSUB 白名单 → `lavc_conv.c`）→ libass 渲染。Dart 侧再解析一份等于第二套格式语义，且违背零依赖与「不主动造码」 | `sub-add` 任意格式文件；需要文本时读 `sub-text` / `sub-lines` |
| Dart 编码转换 / 探测包（`enough_convert`、`charset`、`fast_gbk`、`charset_converter`） | bundle 已含 uchardet + iconv，链路在 `charset_conv.c:101-137`；Dart 生态也没有维护中的探测包 | `sub-codepage=auto`；探测错时 `sub-codepage=+gbk` 强制 |
| MuJS / `sub-filter-jsre` | `-Djavascript=disabled` → 过滤器不注册；启用需改配方 → **需用户重新裁定** | `sub-filter-sdh`（全平台）/ `sub-filter-regex`（非 Windows） |
| Windows 上的 `sub-filter-regex` | `posix = not win32` → 过滤器不编译，但选项被静默接受 | SDH 过滤；API 在 Windows 不暴露正则入口并文档标注 |
| 自绘字幕渲染器（Flutter `TextPainter` / `CustomPainter` 叠加层） | 放弃 libass 的 ASS 排版、双向文本、字形回退与帧同步合成，且属主动造码 | mpv 渲染（render API overlay）；仅把 `sub-text` 交给 App 侧复制 / 翻译 |
| 「仅 FFmpeg 9 才有」的字幕特性 | **不存在**：字幕 / demux / charset 源码中仅两处 libav 版本门控（`demux_lavf.c:1193-1215` 的 `AVStreamGroup` API 形状、`demux_mkv.c:1833` 的 HEVC 配置记录），均与字幕无关（VERIFIED-亲读）；FFmpeg 9.0 反有 ASS 回归（mpv#18532，CLAIMED open） | 保持 FFmpeg 8.1.3 |
| 0.42.0 不存在的原语 | `sub-overlay` 列表选项、旧名 `sub-paths`、属性 `sub-codecs` / `sub-paths`、公开事件 `MPV_EVENT_TRACK_SWITCHED` / `TRACKS_CHANGED`、`sub-add` 的 `memory` 标志、写 `sub-text`（VERIFIED-源码图） | `sub-file-paths`；观察 `track-list` / `current-tracks`；`memory://` URL |
| 已替换的选项名 | `sub-ass-force-style` → `sub-ass-style-overrides`、`sub-ass-hinting` → `sub-hinting`、`sub-ass-shaper` → `sub-shaper`、`sub-ass-line-spacing` → `sub-line-spacing`、`sub-ass-vsfilter-{aspect,blur}-compat` → `sub-ass-use-video-data`（`options.c:327-343`）；生成的 `options.dart` 仍含前四个旧名（`:4852,4859,4875,4911`，VERIFIED-亲读） | 新名；CLEAN 阶段在生成表中去重或标注 |
| 播放中高频写硬更新选项（`sub-ass-override`、`embeddedfonts`、`sub-font-provider`、`sub-ass-styles` …） | 触发 `UPDATE_SUB_HARD` 重建字幕解码器（`options.c:318-336,390-403`），正是 mpv#19022 的触发面 | 启动期设定；样式微调用只触发 `UPDATE_OSD` 的 `sub-*` 样式选项 |
| 为「顺手修」而升级 libass / harfbuzz / FFmpeg | 配方冻结；改动触发六目标重建、供应链门与保护面复验 | 决策点记录；命中再回用户处 |
| 为分数添加 Android / iOS 平台声明 | 当前 pana 评分下无效（平台分与数量无关），且属空壳代码 | 不加；如要分数应讨论 macOS SwiftPM（需用户裁定） |

## Stack Patterns by Variant

**若 SUBI 实测命中 mpv#19022（暂停时改 `sub-ass-override` 丢事件）：**
- 先试薄层规避：`SubtitleStyle` 的 override 档位变更在 Dart 侧合并、避免播放中切换硬更新选项，并文档标注；是否足以规避 UNVERIFIED。
- 规避不成立且必须根治 → 评估回移 PR #19054（mpv 源码补丁，bundle 二进制变化）→ **需用户重新裁定**。

**若 MEM 场景超 250 MiB（只用原生旋钮）：**
- 顺序：① `sub-ass-prune-delay=10`~`30`（ASS 场景）→ ② `sub-glyph-limit` / `sub-bitmap-max-size` 连同 OSD 对应项设显式上限 → ③ ASS 测试文件带附件字体时 `embeddedfonts=no` → ④ 确认 `sub-blur=0`、`sub-gauss=0`。
- 仍不够 → 带实测数字回用户处（配方是否可动属用户裁定）。

**若 Windows / macOS 上非 UTF-8 字幕乱码：**
- API 暴露 `sub-codepage`（启动期类型化配置）；`auto` 失败时由 App 传 `+gbk`、`+big5` 强制；六目标各验一次（Windows 的 iconv 来源 UNVERIFIED）。

**若 SUBI 实测 #19053 真的崩溃：**
- 在修复落地前，`sub-lines` 不作为观察属性，改用 `sub-text` / `sub-start` / `sub-end`（走 `get_times`，无此路径）；不崩则按良性 UB 记录并保留。

**REL 的格式化如何落地：**
- 作为独立的纯空白提交尽早落地（先于字幕功能改动，后续功能 diff 才干净），同时加 CI 门禁，提交后跑一次 golden 复验。
- 该提交会改动保护面内的 `video_controller.dart` 与 `core/mpv.dart`（仅空白），按保护面规则先向用户确认。

**若 REL 阶段用户裁定做 macOS SwiftPM：**
- 需新增 `macos/mpv_kit_video/Package.swift` 并调整目录布局，macOS CI 需覆盖 SPM 集成；触及 `macos/` 原生构建布局（保护面边缘），本文件未评估其可行性。

## Version Compatibility

| Package A | Compatible With | Notes |
|-----------|-----------------|-------|
| mpv 0.42.0 | libass ≥ 0.12.2（`meson.build:33`）；`sub-ass-prune-delay` 需 ≥ 0x01703010（`sd_ass.c:285-287`） | bundle 0.17.5 满足；两者都是上游最新 release |
| mpv 0.42.0 `uchardet` | 需先找到 `iconv`（`meson.build:800-808`） | `build.sh:101-102` 两者显式 enabled |
| mpv 0.42.0 | FFmpeg 8.1.3 | 字幕能力不依赖 FFmpeg 9 |
| libass 0.17.5 | harfbuzz 14.6.0 / freetype 2.14.3 / fribidi 1.0.17（`deps.sh:467-500`） | 配方内自洽；上游新版非本里程碑所需 |
| `mpv_kit_video` 0.1.11 | `mpv_kit` ≥ 0.1.10（现声明 `^0.1.2`） | 真实最低版在代码落地后用 `flutter pub downgrade` 定稿；发布顺序 mpv_kit → mpv_kit_libs → mpv_kit_video |
| `mpv_kit_video` 0.1.11 | `mpv_kit_libs` | 零 import；下界随 bundle pin，需求阶段裁定 |
| `mpv_kit_video` | Dart ^3.10.0 / Flutter >=3.38.0 | 本 milestone 不变；本机 3.14.3 / 3.50.3 高于下限，本地结果不代表下限行为 |
| 生成选项表 ↔ mpv 0.42.0 运行时选项表 | 约 90 个字幕相关常量 | 薄 API 的落点；CLEAN 清理其中 4 个已替换旧名 |
| pana 评分口径 | 实时仍为 160 分五段 | 帮助页已写「六类」且声明会演进，发布当日复核 |

## 覆盖缺口（必须向下传递）

1. **全部为源码级结论**：按约束未运行构建与测试，表中任何「可用」都未在真实 bundle 上跑过。
2. **Windows bundle 的 iconv 来源**（MSYS2 libiconv 动态 / 静态、码表覆盖）未核实 → 影响 `sub-codepage=auto` 在主平台上对 GBK / Big5 的转换；SUBY 六目标实测。
3. **`memory://` 的载荷上限、percent-encoding 要求、`sub-add` 异步回复在内存字幕下的时序**未核实 → SUBT 的首个 spike。
4. **libass 0.17.5 在 `-Dlibunibreak=disabled` 下的断行回退**及其对 CJK 长行的影响未核实 → SUBI / SUBY 用长 CJK 行实测。
5. **libass DirectWrite 引用泄漏的实际内存量级未测**；堆溢出（`0268dc38`）路径是否在 fribidi 1.0.17 构建下编译了 `USE_FRIBIDI_EX_API` 未核实。
6. **mpv#19022 / #18676 / #15172 / HDR 叠加色域在本 bundle 上是否复现**：仅 #19053 的代码路径已静态确认存在，其余只有 issue 转述 → SUBI 逐项验证。
7. **软件渲染回退链下字幕走 CPU 混合**，与 GPU overlay 路径内存画像不同，量级未测 → MEM 报告须注明所用 `RenderBackend`。
8. **`mpv_kit_video` 的真实最低依赖下界**要等代码落地后才能定稿；`mpv_kit_libs` 的下界口径（bundle pin）未裁定。
9. **`dart format` 对保护面文件的纯空白改动**（`video_controller.dart`、`core/mpv.dart`）是否在保护面许可范围内需用户确认；pana 未计入 `test/` 下不符合格式文件的原因未核实（三包均无 `.pubignore`）。
10. **macOS SwiftPM 支持的可行性与工作量**未研究（用户尚未裁定是否纳入）。
11. **Flutter 当前版本对无 SwiftPM 的 macOS 插件是否仍要求 CocoaPods**（影响消费者，不影响分数）未核实。
12. **pub.dev 实际部署的 pana 版本未知**：源码核对基于最新 release tag `0.23.19`，实时页面输出与之逐字一致，但帮助页已改写为六类。
13. **example 的形态**（单文件 vs 嵌套 Flutter 应用、是否需加入 workspace）未裁定；`mpv_kit_libs` 作为 hooks 包的「诚实示例」形态需需求阶段决定。
14. **issue / PR 状态**：仅 #19054 / #19057 / #19043 / #19009 / #18990 / #19055 等经本轮实查；#18911、#16580、#18532、#18676 及全部 libass issue 沿用 `community-subtitle-research.md`，标 CLAIMED。
15. **ROUT 的 `code-review-graph`**：本机不存在同名 skill，其来源与是否需要安装未核实。
16. 未使用 GSD research-plan / research-store 缓存 seam（编排者限定只能写一个文件）；版本与 PR 状态改为直接查询 GitHub REST API 与 pub.dev 实时页面。

## Sources

- vendored mpv 0.42.0 `D:\mpv_kit\native\mpv`：`meson.build`、`sub/{sd_ass.c,dec_sub.c,osd_libass.c,ass_mp.c,sd_lavc.c,filter_sdh.c,filter_regex.c,filter_jsre.c}`、`demux/demux_lavf.c`、`demux/demux_mkv.c`、`misc/charset_conv.c`、`player/{command.c,loadfile.c}` — **VERIFIED-亲读**
- `.planning/tmp/v0111-pre/mpv-subtitle-source-map.md` — **VERIFIED-源码图**（编排者同日核实）
- 仓库：`native/build/{deps.sh,build.sh,ffmpeg.sh}`、`packages/*/pubspec.yaml`、`packages/*/analysis_options.yaml`、`packages/mpv_kit/CHANGELOG.md`、`packages/mpv_kit/lib/src/{player/player.dart,player/models.dart,generated/options.dart}`、`.github/workflows/{native-verify.yml,flutter-plugin.yml,release.yml}`；本地 `dart format --output=none --set-exit-if-changed`（Dart 3.14.3，不写文件）— **VERIFIED-亲读**
- GitHub REST API（2026-12-27，经本地代理）：`repos/{libass/libass,mpv-player/mpv,harfbuzz/harfbuzz,fribidi/fribidi}/releases/latest`；`repos/libass/libass/compare/0.17.5...master`（65 提交）；`repos/libass/libass/commits/{7374ef23,be773a5a,0268dc38}`；`repos/mpv-player/mpv/compare/v0.42.0...master`（305 提交全量）；`repos/mpv-player/mpv/pulls?state=open`；`repos/FFmpeg/FFmpeg/tags`；`repos/dart-lang/pana/releases/latest`；GitLab `freetype/freetype` 与 `uchardet/uchardet` tags — **VERIFIED-亲读**
- pana 源码 tag `0.23.19`：`lib/src/report/{multi_platform.dart,documentation.dart,template.dart,static_analysis.dart}`、`lib/src/{maintenance.dart,sdk_env.dart}` — **VERIFIED-亲读**
- pub.dev：`/help/scoring`、`/packages/mpv_kit_video/score`（实时）；本地缓存 `.planning/tmp/v0111-pre/score_{mpv_kit,mpv_kit_video,mpv_kit_libs}.html` — **VERIFIED-亲读**
- `.planning/tmp/v0111-pre/{community-subtitle-research,potplayer-subtitle-inventory}.md`、`.planning/PROJECT.md` — **CLAIMED**（编排者输入；PotPlayer 部分为净室文本资源，本轮未访问 `D:\PotPlayer`）

---
*Stack research for: mpv_kit v0.1.11 — 字幕薄拼接 API 的栈变更面*
*Researched: 2026-12-27*
