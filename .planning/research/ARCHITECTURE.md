Replaces the v0.1.10-era ARCHITECTURE.md (dated 2026-12-04)

# Architecture Patterns

**Domain:** 已发布 Flutter 桌面 libmpv 插件（mpv_kit 三包）的增量里程碑：v0.1.11 字幕 API 薄拼接（SUBT / SUBS / SUBY / SUBI / CLEAN / MEM）
**Researched:** 2026-12-27
**Confidence:** MEDIUM-HIGH —— 组件结构与 mpv 源码行为 VERIFIED（本轮直接读到 file:line）；运行期表现（崩溃是否复现、内存数字、别名是否重定向）为 CLAIMED / 继承，本轮未在 bundle 上执行任何代码。

证据标注：**VERIFIED** = 本轮直接读到一手来源（`native/mpv/` 路径相对 `native/mpv/`，其余路径相对仓库根）；**继承** = 来自预研文档 `.planning/tmp/v0111-pre/*`，本轮未复核；**CLAIMED** = 上游 issue/PR 标题层面的说法；**UNVERIFIED** = 未核实。

## Recommended Architecture

一句话：字幕能力全部经 mpv 既有的三条通道生效 —— **选项**（`MpvOptions` / `setProperty`）、**命令**（`commandAsync`）、**属性**（`observeProperty` → `Player._bind`）。Dart 侧只有四类改动：`_bind` 追加观察、命令薄包装、`MpvTrack` 补字段、一个零逻辑值对象 `SubtitleStyle`。`mpv_kit_video` 与 `native/` 零改动（见 (d)）。

### Component Boundaries

| 组件 | 职责 | 通信对象 | 本 milestone 改动 | 证据 |
|------|------|----------|-------------------|------|
| `Mpv`（`core/mpv.dart`） | FFI client API；`observeProperty` 以 `MPV_FORMAT_NODE` 观察（mpv.dart:872）；`_drain` 分块排空事件（1064-1086） | libmpv | **零改动** | VERIFIED |
| `Player._bind` / `MpvState` | 属性 → 状态字段 + 变化流；`_set` 有 `v == _value` 去重（player.dart:36-42）；事件队列溢出时 `_resync` 重读（1483-1500, 1640-1649） | `Mpv.observeProperty` | **修改**：构造函数追加 `_bind` 行 + 状态字段 | VERIFIED |
| `Player` 命令包装 | 薄包装 mpv 命令（现状 `selectTrack` / `addSubtitle` / `setSubtitleDelay` 等，player.dart:1253-1272） | `Mpv.commandAsync` | **修改**：扩签名；**新增**：成员 | VERIFIED |
| `MpvTrack`（`player/models.dart`） | `track-list/N` 模型；`raw` 已保留全部键（models.dart:60） | `Player.tracks` | **修改**：补字段 | VERIFIED |
| `SubtitleStyle`（新文件 `player/subtitle_style.dart`） | 字段 → 选项名映射，零逻辑 | `toOptions()` → `Player(options:)` 或 `setProperty` | **新增**（唯一新值对象） | 用户裁定 |
| `mpvOptions`（`generated/options.dart`） | 已含全部 `sub-*` / `secondary-sub-*` 选项常量 | — | **零改动**；CLEAN 仅经生成器加 `@Deprecated` | VERIFIED（options.dart:4577-5478） |
| `mpvCommands` / `mpvProperties`（`generated/catalog.dart`） | 已列 `sub-add` / `sub-remove` / `sub-reload` / `sub-step` / `sub-seek` / `rescan-external-files` / `sub-start` / `sub-lines` / `secondary-sid` | — | **零改动** | VERIFIED（catalog.dart:454, 474, 738, 802-816, 1851） |
| `mpv_kit_video` | barrel 只做 `export 'package:mpv_kit/mpv_kit.dart'`（mpv_kit_video.dart:9） | — | **零改动**：新 API 经 re-export 自动透出 | VERIFIED |
| `native/`（vo_gpu_next / vo_libmpv / libmpv_sw） | 在 libmpv 内合成字幕 | — | **零改动**（见 (d)） | VERIFIED |

### Data Flow

1. **命令流**（SUBT）：`Player.addSubtitle(...)` → `Mpv.commandAsync(['sub-add', url, flags, title, lang])` → mpv core（`spawn_thread`，异步）→ 内部 `MP_EVENT_TRACKS_CHANGED` / `MP_EVENT_TRACK_SWITCHED` → 对已观察属性转为公开 `MPV_EVENT_PROPERTY_CHANGE("track-list")`（command.c:4933-4934）→ `_bind('track-list')` → `Player.tracks`。VERIFIED
2. **属性流**（SUBS / 双字幕状态）：mpv 每个 TICK 重读观察中的 TICK 清单属性，值有变才发 `PROPERTY_CHANGE`（client.c:1683-1765）→ Dart `_drain` → `_bind` parse → `MpvState._set` → App。VERIFIED
3. **选项流**（SUBY / MEM）：`SubtitleStyle.toOptions()` → `Player(options:)`（先于用户 raw options，沿用 `resume?.toOptions()` 的次序 player.dart:154-155）或运行期 `mpv.setProperty` → libass / sd_ass 配置 → 下一帧 `osd_render` 生效。VERIFIED（次序）/ 继承（libass 配置点）
4. **渲染流**：字幕位图在 libmpv 内合成为 overlay → Flutter 纹理拿到的是已含字幕的最终帧；Dart 与平台原生后端不接触字幕数据。VERIFIED（见 (d)）

### (a) Integration points

| 集成点 | 类型 | 新增 / 修改 | 涉及文件 | 需求面 | 证据 |
|--------|------|------------|----------|--------|------|
| `track-list` 补字段 `forced` / `dependent` / `visual-impaired` / `hearing-impaired` / `commentary` / `original` / `image` / `external-filename` | 模型字段 | **修改** `MpvTrack.fromNode`（models.dart:42-61） | `player/models.dart`、`test/models_test.dart` | SUBT | VERIFIED command.c:2148-2172 |
| `main-selection`（order 0=主 / 1=副；未选不可用） | 模型字段 | **修改**（新增 `int? mainSelection`） | 同上 | SUBT | VERIFIED command.c:2137-2144, 2170 |
| `secondary-sid` 状态绑定 | 属性绑定 | **新增** 状态字段 + `_bind` | `player/player.dart` 构造函数 | SUBT | VERIFIED options.c:641 |
| `secondary-sub-delay` / `-pos`(0-150) / `-scale`(0-100) / `-visibility` / `-ass-override` | 属性绑定 + setter | **新增**（主字幕的 `sub-pos` / `sub-scale` 同样缺绑定，一并补） | `player/player.dart` | SUBT | VERIFIED options.c:380-417 |
| `sub-add` 的 `title` / `lang` / 标志位 `select\|auto\|cached` + `hearing-impaired\|visual-impaired\|forced\|default\|commentary`；`memory://` 内存字幕 | 命令包装 | **修改** `addSubtitle`（只增可选命名参数，旧调用不变） | `player/player.dart:1264-1265` | SUBT | VERIFIED command.c:7754-7772；loadfile.c:974-975；DOCS/man/mpv.rst:1533 |
| `sub-remove [id]` / `sub-reload [id]` / `rescan-external-files [keep-selection\|reselect]` | 命令包装 | **新增** | `player/player.dart` | SUBT | VERIFIED command.c:7814-7850 |
| `sub-step <skip> [primary\|secondary]` / `sub-seek <skip> [...]` | 命令包装 | **新增** | `player/player.dart` | SUBS | VERIFIED command.c:7713-7734 |
| `sub-start` / `sub-end`（含 `secondary-*`） | 属性绑定（RO，PTS；无事件时不可用 → null） | **新增** `MpvState<Duration?>` | `player/player.dart` | SUBS | VERIFIED command.c:4848-4855 |
| `sub-lines` / `secondary-sub-lines` | **拉取**（`getProperty`），不做 `_bind` | **新增** 方法（理由见 (b)） | `player/player.dart` | SUBS | VERIFIED command.c:3566-3598；sd_ass.c:1031-1067 |
| `sub-text/ass`（`sub-text-ass` 为弃用别名） | 属性绑定（子键观察合法） | **新增** 状态或拉取 | `player/player.dart` | SUBS | VERIFIED command.c:4847, 4986-4999 |
| `sub-speed` | 属性绑定 + setter | **新增**（`sub-delay` 已有 player.dart:232-236） | `player/player.dart` | SUBS | 继承 source-map §1.1 |
| `SubtitleStyle` 字段 → `sub-*` 选项 | 选项映射（值对象） | **新增** 文件 + `mpv_kit.dart` export | `player/subtitle_style.dart`、`lib/mpv_kit.dart:43-48` | SUBY | 继承 source-map §1.3 |
| `sub-ass-override`（mpv 五档 `no\|yes\|scale\|force\|strip`；PROJECT.md 的「四档」是 PotPlayer 层映射） | 选项映射（wire-value enum，`MpvReplayGain` 先例 models.dart:749-763） | **新增** enum | `player/models.dart` | SUBY | VERIFIED options.dart:4884-4888 |
| 启动期类型化配置 `sub-auto` / `sub-file-paths` / `slang` / `subs-fallback` / `sub-codepage` | 选项映射 | **不新增第二个值对象**：choice 型用 enum，string / list 型走既有 `options` map（D-01） | `player/models.dart` | SUBY | VERIFIED options.c:646, 652, 736, 743；见 (c) |
| `sub-filter-sdh` / `-harder` / `-enclosures`；`sub-filter-regex*`（Windows 不编译）；`sub-filter-jsre`（无 MuJS） | 选项（`mpvOptions` 已含 options.dart:5089-5144） | **零改动**，文档标注可用性 | 文档 | SUBY | VERIFIED sd_ass.c:104-113 |
| `sub-glyph-limit` / `sub-bitmap-max-size` / `sub-ass-prune-delay` / `embeddedfonts` | 选项（`mpvOptions` 已含 options.dart:5231, 4989, 4893, 2228） | **零改动**（MEM 只调值） | — | MEM | VERIFIED options.c:332-354 |
| 生成表中 4 个 REPLACED 别名 | 生成器过滤或 `@Deprecated` | **修改**（经 `tools/gen_options.dart`；生成文件头禁手改 options.dart:1） | `tools/gen_options.dart`、`generated/options.dart` | CLEAN | VERIFIED options.c:321, 339, 341, 351 |

### (b) 事件与数据流：TICK 驱动对 Dart 回调频率的影响

一手事实（全部 VERIFIED）：

- TICK **事件**对新客户端默认关闭：`mpv_request_event(client, MPV_EVENT_TICK, 0)`（client.c:313）。Dart 侧永远看不到 TICK 事件。
- 属性通知与事件开关无关：`send_event` 先 `notify_property_events` 再判断 `event_mask`（client.c:742-762）。
- mpv 侧已做值去重：每次 TICK 重读 `change_ts` 变化的观察属性，`equal_mpv_value` 比较上次发出的值，**不变则不发事件**（client.c:1683-1765；去重判定 1751-1758）；`MPV_FORMAT_NODE` 为递归深比较（node.c:123-171），mpv_kit 正是以 node 观察（mpv.dart:872）。
- TICK 频率：每个显示帧一次（video.c:1344）；无视频播放或暂停时每 50 ms（playloop.c:1116-1128）；seek 时一次（playloop.c:448）。
- 成本落在 **mpv 核心线程**而非 Dart isolate：TICK 清单（command.c:4936-4945）里的每个字幕属性每次重读做一次 O(n_events) 线性扫描 —— `sub-text`（sd_ass.c:869-929，现状已在清单）、`sub-start` / `sub-end`（sd_ass.c:936-963）。`sub-lines` 更重：每次读取遍历**整条轨道**并逐事件转纯文本（sd_ass.c:1037-1064；command.c:3582-3596）。

结论：

- **`_bind` 层不需要新增合并 / 节流。** 值去重已在 mpv 侧完成；Dart 侧 `MpvState._set` 的 `v == _value`（player.dart:39）是第二层兜底。`time-pos` 的 100 ms 节流（player.dart:189-210）针对的是「每帧必变」的属性，字幕属性是稀疏变化，不适用同一理由。
- **边界**：对某属性做懒绑定（`late final`，沿用 `demuxerCacheState` / `audioDevices` 形态 player.dart:721-752）属于「拼接」—— 复用既有机制、无条件分支；任何「仅在有字幕时才观察」的开关属于「新逻辑」，不做。
- **建议**：`sub-start` / `sub-end` / `sub-text/ass` 走 `_bind`（每帧各 1 次线性扫描，可接受，MEM 阶段记录 CPU 侧影响）；`sub-lines` 做拉取方法，文档标注「每次调用重序列化整条轨道」。理由二：`sub_get_lines` 对空列表调用 `qsort(NULL, 0, …)`（dec_sub.c:628, 632；`sd_ass get_lines` 的 `entries` 在无事件时保持 NULL，sd_ass.c:1035, 1063）= mpv#19053（CLAIMED 崩溃风险，平台 libc 行为 UNVERIFIED）。若 `sub-lines` 被 `_bind`，该路径将在**每帧、无字幕时**执行。
- 列表值状态（`List` 不重写 `==`）在 `MpvState` 里退化为「恒不等」；因 mpv 侧已去重，这只是「mpv 发了就透传」，不构成风暴。
- 没有公开 `MPV_EVENT_TRACK_SWITCHED`（继承 source-map §10）：继续观察 `track-list` 即可，`TRACKS_CHANGED` 与 `TRACK_SWITCHED` 都映射到它（command.c:4933-4934，VERIFIED）。
- 双字幕歧义：`track->selected` 对主 / 副选择都为 true（loadfile.c:871-876），现有 `MpvTrack.selected` 无法区分主副，必须补 `mainSelection`。

### (c) New vs Modified

**New —— `SubtitleStyle`（唯一新值对象）。** 为什么选项表达不了：每个字段单独确实是 mpv 选项；值对象补的只是 (1) Dart 类型 → mpv 字符串语法（choice 名、`#AARRGGBB`）的纯格式化，(2) 一次应用一组样式并携带文档化默认值，(3) App 可持有 / 持久化的具名对象。内部**无任何判断分支**。

| 字段（建议） | Dart 类型 | mpv 选项 | mpv 默认（继承） |
|---------------|-----------|----------|------------------|
| `font` / `fontSize` / `bold` / `italic` | `String?` / `double?` / `bool?` ×2 | `sub-font` / `sub-font-size` / `sub-bold` / `sub-italic` | sans-serif / 38 / no / no |
| `color` / `outlineColor` / `backColor` | `int?`（ARGB → `#AARRGGBB`） | `sub-color` / `sub-outline-color` / `sub-back-color` | #FFFFFF / #000000 / rgba(0,0,0,175) |
| `borderStyle` / `outlineSize` / `shadowOffset` / `spacing` | enum / `double?` ×3 | `sub-border-style` / `sub-outline-size` / `sub-shadow-offset` / `sub-spacing` | outline-and-shadow / 1.65 / 0 / 0 |
| `marginX` / `marginY` / `alignX` / `alignY` / `justify` | `int?` ×2 / enum ×3 | `sub-margin-x` / `sub-margin-y` / `sub-align-x` / `sub-align-y` / `sub-justify` | 19 / 34 / center / bottom / auto |
| `lineSpacing` / `blur` | `double?` ×2 | `sub-line-spacing` / `sub-blur` | 0 / 0 |
| `override` / `styleOverrides` | enum（五档）/ `Map<String,String>?` | `sub-ass-override` / `sub-ass-style-overrides` | scale / — |

- **不纳入** `sub-pos` / `sub-scale` / `sub-delay` / `sub-visibility`：它们是运行期属性，走 (a) 的绑定与 setter。
- 放置：`packages/mpv_kit/lib/src/player/subtitle_style.dart`，`mpv_kit.dart` 加一行 export（43-48 一带，与 `resume_options.dart` 并列）。
- 最小集合：`const` 构造 + `final` 字段 + `Map<String,String> toOptions()`，对齐 `MpvResumeOptions`（resume_options.dart:14-47：有 const 构造与 `toOptions()`，**无** copyWith / `==`）。不引入 `dart:ui`（mpv_kit 是纯 Dart 包）。
- 启动期类型化配置**不另立值对象**（用户裁定「最多一个」）：choice 型（`sub-auto` 四档、`subs-fallback` 三档）用 wire-value enum；string / list 型（`sub-codepage`、`slang`、`sub-file-paths`）走既有 `options` map。需求阶段若坚持第二个值对象，需回用户确认。

**Modified —— `MpvTrack` 字段新增方式**（models.dart:23-102）：全部可选命名参数、默认 `false` / `null`，构造函数保持 `const`（24-39）；`fromNode` 增加对应键解析（42-61）；`raw` 已含全部键，无破坏。`MpvTrack` 现状无 `==`，不受影响。

**Modified —— `Player` 新成员清单（草案，需求阶段定名）与冻结登记**：

| 类别 | 候选成员 | 冻结登记 |
|------|----------|----------|
| 状态字段 | `secondarySubtitleTrack` / `secondarySubtitleText` / `secondarySubtitleDelay` / `secondarySubtitlePosition` / `secondarySubtitleScale` / `secondarySubtitlesVisible` / `subtitlePosition` / `subtitleScale` / `subtitleStart` / `subtitleEnd` / `secondarySubtitleStart` / `secondarySubtitleEnd` / `subtitleSpeed` | 逐名追加到 `_baseline[Player]`（api_freeze_test.dart:105-203） |
| 命令 / setter | `removeSubtitle` / `reloadSubtitle` / `rescanExternalFiles` / `stepSubtitle` / `seekSubtitle` / `selectSecondarySubtitleTrack` / `setSecondarySubtitleDelay` / `setSubtitlePosition` / `setSubtitleScale` / `subtitleLines()` / `subtitleAssText()` / `applySubtitleStyle` | 同上 |
| 修改签名 | `addSubtitle`（加 `title` / `lang` / `flags` / `cached`） | 成员名不变，无需登记；CHANGELOG 标注 |

登记规则（VERIFIED）：`publicMembers` 排除构造函数（api_freeze_test.dart:22），故 `Player` 构造函数加命名参数不进基线但仍属公共面变化；`*ForTesting` 命名必须同步进 `_seams`（28-37）；`Mpv` 基线（58-104）不动；只增不删不改。`SubtitleStyle` 是顶层类，不在 `Mpv` / `Player` 的反射面内，走 CHANGELOG + `api_surface_test`。

**`mpv_kit_video`：零改动。** barrel 只 `export 'package:mpv_kit/mpv_kit.dart'`（mpv_kit_video.dart:9），`SubtitleStyle` 与新 `Player` 成员自动透出；无需 video 包再导出、无需便捷层（缩略图先例的便捷层是因为需要 Widget，字幕不需要）。

### (d) 保护面零改动的论证

| 渲染路径 | 字幕绘制位置 | 证据 |
|----------|--------------|------|
| vo_gpu_next（Vulkan / D3D11 / MoltenVK 零拷贝链） | `osd_render(vo->osd, res, pts, flags, mp_draw_sub_formats)` → libplacebo overlay 纹理上传 | VERIFIED vo_gpu_next.c:552（`upload_overlay_tex` 356, 559） |
| vo_gpu（OpenGL） | `pass_draw_osd` | 继承 source-map §6.4（gpu/video.c:3662-3668） |
| sw 软件回退 | `osd_draw_on_image(p->osd, …, &wrap_img)` CPU 混合进帧 | VERIFIED libmpv_sw.c:187 |
| vo_libmpv（宿主） | **从不绘制 OSD**：全文件只有 `#include "sub/osd.h"`（22）与 resize 时的 `mp_osd_res osd` 几何（370-375），无任何 `osd_render` / `osd_draw_on_image` 调用；后端表 `render_backends[]` 在 119 | VERIFIED（grep 全文件） |

- 可见性开关在解码字幕层读取 `sub_visibility[order]`（dec_sub.c:568-582，VERIFIED），与 VO 无关。
- 因此 SUBT / SUBS / SUBY 全部作用在 `dec_sub` / `osd` / 选项层；到 `RenderBackend` 生命周期（vo_libmpv.c:119 的后端表）与平台原生图形后端时**已经合成为帧**，二者不感知字幕存在。

唯一可能触碰原生侧的风险点：

1. **SUBI 命中且需上游补丁**（#19053 → PR #19057；#19022 / #19050 → PR #19054，CLAIMED）：补丁落在 vendored mpv 的 `sub/`，不在渲染后端；但需重编 libmpv + 更新 `mpv_kit_libs` pin，走 `native/patches/` 既有重放机制，不改 `deps.sh` / `build.sh` 配方。是否算触碰「保护面」需用户裁定 —— 这是唯一会让 `native/` 变化的路径。
2. **不要设置 `blend-subtitles`**（默认 no）：它把字幕移入视频滤镜链（vf_sub），mpv#19042 旋转视频错位（CLAIMED）。
3. **HDR + PGS 偏色**（mpv#18286）：修复在 vo_gpu_next.c 且 PR #18395 已在基线（继承）；若 SUBI 仍复现，只能用 mpv 选项（`sub-hdr-peak` / overlay 色域），不动后端。
4. **sw 回退路径**：字幕 CPU 混合会让视频帧可写（复制，继承 §11），只影响 MEM 口径 —— MEM 应在默认 GPU 后端上测，sw 单独记录。

### (e) 测试策略

形态沿用：纯 Dart + 真实 libmpv，头像核心 `vo=null` / `ao=null`（thumbnail_test.dart:28-39；`Player(options: {'vo':'null','ao':'null'})` player_test.dart:65）；回读用 `getPropertyString` 规范拼写（thumbnail_test.dart:66-73）。

| 需求面 | 最小可观测断言 | Fixture 思路 |
|--------|----------------|-------------|
| SUBT | `sub-add memory://<srt>` 后 `tracks` 出现 `external == true`、`externalFilename` 为 `memory://`（loadfile.c:974-975 只改显示名）、`lang` / `title` 等于传入值；写 `secondary-sid` 后该轨 `mainSelection == 1`；同一轨写 `secondary-sid == sid` 报错（loadfile.c:831-835）；`sub-remove` 后条目消失；`rescan-external-files keep-selection` 后 `sid` 不变 | `memory://` + lavfi 视频（`av://lavfi:testsrc2=size=640x360:rate=1:duration=4`，thumbnail_test.dart:52） |
| SUBS | `sub-step` 后 `subtitleDelay` 变化量 = 相邻事件边界差；`sub-seek` 后 `position` 落在事件 start；事件内 `subtitleStart` / `subtitleEnd` 非 null、事件外为 null；`sub-text/ass` 含 ASS 标签 | **可 seek 的 WAV**（player_test.dart:25-49 手写静音 WAV 先例）+ `memory://` SRT |
| SUBY | `SubtitleStyle.toOptions()` 纯单测（无 libmpv）钉住选项名与字符串格式；libmpv 上 `setProperty` 后 `getPropertyString` 回读；`sub-ass-override` 五档回读；SDH：`memory://` 含 `(door creaks)` 的 SRT 开 `sub-filter-sdh` 后 `sub-text` 不含该片段 | 纯 Dart + 头像核心 |
| MEM | 1080p + SRT / ASS 两场景 Working Set 与 Private Bytes 均 < 250 MiB；PGS 单独记增量 | 需真实 1080p 片源（fixture 待定）；`dart_test.yaml` 的 lifecycle 标签需 `--run-skipped` 显式跑 |
| SUBI | 每项一个探针测试：命中 → 记录 → 修；未命中 → 记录「不复现」 | 见 community-research §E 的 8 条配方（继承） |
| CLEAN | 现有 `api_surface_test` / `player_test` / `models_test` 全绿 = 功能不变的判据 | — |

测试陷阱：

- **keep-open 在 EOF 置用户 pause 标志**（继承）：不要用 `paused` 判活；就绪信号用 `PLAYBACK_RESTART`（thumbnail_test.dart:487-489, 508-512 测得 keep-open 下 EOF 不发 END_FILE，VERIFIED）。
- **短片段活性检查空真**（继承）：2 s 片段在 keep-open 下看起来「活着」。
- **lavfi 源不可精确 seek**（player_test.dart:21-24，VERIFIED）→ `sub-seek` / `sub-step` 测试不能用 lavfi。
- **TICK 事件风暴**：Dart 看不到 TICK 事件（client.c:313）；断言「`subtitleText` 流事件数 ≈ 2 × 行数」而非「≈ 帧数」。
- **dual-DLL**（继承）：`dart test` 用 `MPV_KIT_LIBMPV_PATH` 或 loader path 的裸 libmpv，不是 Flutter bundle；须把 bundle 的 lib 目录前置 PATH，否则 libass / FFmpeg 依赖可能解析到另一套 DLL。
- **异步命令**：`sub-add` / `sub-reload` / `rescan-external-files` 均 `spawn_thread` + `abort_on_playback_end`（command.c:7769-7771, 7823-7825, 7847-7849，VERIFIED）→ `await` 返回只代表受理，结果要用 `tracks` 流等。
- **空字幕下读 `sub-lines`** 触发 `qsort(NULL, 0)`（结构 VERIFIED）→ 该属性的测试必须排在 SUBI 的 #19053 结论之后。

### (f) Suggested build order

| 序 | 阶段 | 前置 | 可并行 | 理由 |
|----|------|------|--------|------|
| 1 | ROUT 路由 Skill | — | — | PROJECT.md 要求首阶段首个任务，后续阶段实际使用 |
| 2 | SUBI 社区问题验证 | ROUT | 与 3 部分并行 | 三项结论是后续输入：#19053 决定 `sub-lines` 能否绑定（SUBS）、#19022 决定 `sub-ass-override` 运行期写入的文档与规避（SUBY）、#16580 决定 `sub-reload` 后是否需提示 App 重设 sid（SUBT）—— 这三项探针先行 |
| 3 | SUBT 轨道 / 双字幕 | ROUT | 与 2 并行（不同文件：探针在 test/，SUBT 在 player/models） | `MpvTrack` 字段是 SUBS / SUBY 的消费面；`secondary-sid` 是 SUBS 的 `sub-step secondary` 前提 |
| 4 | SUBS 同步 / 导航 | 3；2 的 #19053 | 与 5 可并行但建议同一执行者 | 4 与 5 都改 `player.dart` 构造函数与 `api_freeze_test.dart` 基线，并行会产生合并冲突 |
| 5 | SUBY 样式 / 加载策略 / 过滤器 | 3；2 的 #19022 | 同上 | `SubtitleStyle` 独立文件，可提前起草；enum 放 `models.dart` 与 3 无冲突 |
| 6 | CLEAN 简化 | 3 / 4 / 5 之后 | 串行 | 见下 |
| 7 | MEM 250MB 硬门 | 3-6（API 稳定）；若 SUBI 产生 bundle 补丁则还需新 bundle | 串行 | 测的是最终 API 路径：急绑定 vs 拉取决定每帧核心线程成本；旋钮若进默认 options 会改变后续所有回读基线 |
| 8 | REL 发布 + pub 页面 | 1-7 | — | 不可逆链（tag → Release → pin → pub.dev）启动前停下要 go |

**CLEAN 放在 SUBT / SUBS / SUBY 之后的理由**：(1) `addSubtitle` 的 flags 简化与 SUBT 的签名扩展是同一行代码（player.dart:1264-1265），先扩后简只改一遍；(2) 「简化不改变功能」的唯一判据是测试全绿，而 3 / 4 / 5 新增的测试正是最好的回归网；(3) 若 CLEAN 先动 `selectTrack`，SUBT 加 `selectSecondarySubtitleTrack` 时会再次触碰同一 switch。例外：生成表 `@Deprecated` 标注无数据依赖，可提前，但建议放 5 之后以免两次改生成文件。

### (g) 现有字幕代码的简化候选（只列候选 + 先验证什么，不下结论）

| 候选 | 现状（VERIFIED） | 需要先验证 |
|------|------------------|------------|
| 生成表 4 个 REPLACED 别名 `sub-ass-force-style`(options.dart:4851) / `sub-ass-hinting`(4858) / `sub-ass-line-spacing`(4874) / `sub-ass-shaper`(4910) | mpv 侧 `OPT_REPLACED` 是 `m_option_type_alias` + 弃用警告，「重定向并在首次使用时打印警告」（m_option.h:779-786；options.c:321, 339, 341, 351）→ **不是死码，是活别名**；生成器按 `options` 属性列出（gen_options.dart:35, 45），无 REPLACED 处理 | bundle 上 set 是否真重定向（`option-info/<name>` 形状 UNVERIFIED）；下游是否引用；移除 = 公共面破坏，倾向 `@Deprecated`（加法），且须改生成器而非手改生成文件 |
| `selectTrack` 的 `sub \|\| unknown => 'sid'` | player.dart:1260；被 `api_surface_test.dart:184-186` 钉住（`selectTrack(unknown, null)` → `sid == false`） | 是否有人依赖；改动 = 可观测行为变更，需 CHANGELOG；0.42 的 `track-list` 隐藏 dependent 轨（继承）后 `unknown` 还剩哪些来源 |
| `addSubtitle` 的 `select ? 'select' : 'auto'` | player.dart:1264-1265；mpv 的 flags 是 `select=0 / auto=1 / cached=2` 可与 TRACK 位组合（command.c:7757-7764） | 实为「扩展」而非「简化」：是否用 `Set<enum>` 取代 `bool select` |
| `open()` 文档示例 `{'sub-file': path}` | player.dart:785；`sub-file` 是 `OPT_CLI_ALIAS("sub-files-append")`，带 `M_OPT_NOPROP`（options.c:730；m_option.h:788-791） | 经 `loadfile` 的 `options` 传入时 CLI 别名是否解析（UNVERIFIED）；更稳的键是 `sub-files` / `sub-files-append` |
| `sub-text` 绑定的 `v as String? ?? ''` | player.dart:230 | 事件间实际返回 `''` 还是不可用（null）：决定 `??` 是否多余 |
| `MpvTrackType.unknown` | models.dart:19, 48 | 0.42 隐藏 dependent 轨后 `unknown` 是否只剩 data 轨 |

## Patterns to Follow

### Pattern 1: 三通道分工 —— 选项 / 命令 / 属性各走既有入口
**What:** 能用 `MpvOptions` 表达的不加 API 参数（D-01）；状态用 `_bind`；动作用 `commandAsync`。
**When:** 每个新需求面先问「这是选项、命令还是属性」。
**Example（文字，不写实现）:** `sub-delay` 是属性 → `setSubtitleDelay` 已有；`sub-reload` 是命令 → 薄包装；`sub-auto` 是选项 → `options` map。

### Pattern 2: 昂贵或可选的观察用 `late final` 懒绑定
**What:** 首次访问才 `_bind`（`demuxerCacheState` player.dart:743-752、`audioDevices` 721-735）。
**When:** 属性在 TICK 清单里且重读成本高，或多数 App 不消费。`sub-lines` 不满足「绑定」前提，直接做拉取。

### Pattern 3: 类型化值对象 = `const` 构造 + `toOptions()`，raw options 后置覆盖
**What:** `MpvResumeOptions` 先例（resume_options.dart:14-47；应用次序 player.dart:154-155）。
**When:** `SubtitleStyle` 完全照此形态，不增 copyWith / `==`。

### Pattern 4: 先验证再修（SUBI）
**What:** 每个 community issue 一个探针测试，命中才修；修优先采用社区已验证的补丁。
**When:** SUBI 阶段；结论（命中 / 不复现）入库并向下游传递。

## Anti-Patterns to Avoid

### Anti-Pattern 1: Dart 侧解析字幕文件或用 Flutter 叠加层渲染字幕
**What:** 引入 `subtitle` / `subtitle_wrapper_package` 等 Dart 包。
**Why bad:** mpv（libass + FFmpeg + uchardet）已覆盖解析 / 排版 / 编码检测；新增依赖违反裁定 3，且与渲染路径不一致。
**Instead:** 全部经 mpv 选项 / 命令；`sub-text` 只用于复制与 App 侧翻译接入。

### Anti-Pattern 2: 给 `Player` 加「智能」逻辑（二级字幕自动选语言、外部优先于内嵌）
**What:** 在 Dart 侧按 `slang` 挑选 `secondary-sid`。
**Why bad:** 违反「薄拼接」；potplayer-inventory 把这些标为 partial / Tier 2，属于 App 侧。
**Instead:** 暴露 `track-list` 字段与 `secondary-sid`，由 App 决定。

### Anti-Pattern 3: 急绑定 `sub-lines`
**What:** 在构造函数里 `_bind('sub-lines')`。
**Why bad:** 每帧在核心线程重序列化整条轨道 + 空列表时 `qsort(NULL, 0)`（见 (b)）。
**Instead:** 拉取方法，文档标注成本与 #19053。

### Anti-Pattern 4: 为字幕新增原生代码或新增依赖
**What:** 在 `mpv_kit_video` 原生后端加字幕通路。
**Why bad:** 字幕已在 libmpv 内合成（见 (d)）；受保护面只读。
**Instead:** 选项 / 命令 / 属性。

### Anti-Pattern 5: 使用 REPLACED 别名选项
**What:** 文档或示例写 `sub-ass-force-style` / `sub-ass-hinting` / `sub-ass-shaper` / `sub-ass-line-spacing`。
**Why bad:** 每次使用打印弃用警告；上游随时可能转为 REMOVED。
**Instead:** `sub-ass-style-overrides` / `sub-hinting` / `sub-shaper` / `sub-line-spacing`。

## Scalability Considerations

本 milestone 的「规模」不是用户数而是字幕轨道事件数与观察属性数（核心线程每 TICK 成本，VERIFIED 见 (b)）：

| 关注点 | 100 行字幕 | 1,500 行（一部电影） | 10,000+ 行（karaoke ASS） |
|--------|-----------|----------------------|---------------------------|
| 每个已绑定 TICK 属性 / 帧 | 1 次 O(n) 扫描，可忽略 | 1 次 1,500 次比较，微秒级 | 1 次 10⁴ 比较；绑定数控制在 ≤ 5 |
| `sub-lines` 拉取一次 | 可忽略 | 1,500 次纯文本转换 + node 分配 | 不建议高频调用；仅按需 |
| libass 事件驻留 | — | 整轨预载（继承 §11） | `sub-ass-prune-delay` 是 MEM 的主旋钮 |

## Sources

- 本轮 VERIFIED（vendored mpv 0.42.0）：`player/client.c`（313, 742-762, 1633-1765）、`misc/node.c`（123-171）、`player/command.c`（2137-2172, 3557-3598, 4843-4859, 4924-4959, 4986-5013, 7752-7850）、`player/playloop.c`（448, 1116-1128）、`player/video.c`（1344）、`player/loadfile.c`（826-887, 974-975）、`sub/dec_sub.c`（562-637）、`sub/sd_ass.c`（104-113, 868-1067）、`options/options.c`（304-375, 640-652, 729-743）、`options/m_option.h`（772-796）、`video/out/vo_gpu_next.c`（552）、`video/out/libmpv_sw.c`（187）、`video/out/vo_libmpv.c`（全文件 grep）。
- 本轮 VERIFIED（仓库）：`packages/mpv_kit/lib/src/player/player.dart`、`models.dart`、`resume_options.dart`、`core/mpv.dart`、`generated/options.dart`、`generated/catalog.dart`、`lib/mpv_kit.dart`、`packages/mpv_kit_video/lib/mpv_kit_video.dart`、`test/api_freeze_test.dart`、`api_surface_test.dart`、`player_test.dart`、`thumbnail_test.dart`、`tools/gen_options.dart`、`.planning/PROJECT.md`。
- 继承：`.planning/tmp/v0111-pre/mpv-subtitle-source-map.md`、`community-subtitle-research.md`、`potplayer-subtitle-inventory.md`。

## 覆盖缺口（必须向下传递）

1. **`qsort(NULL, 0)` 的平台行为**：结构已 VERIFIED（dec_sub.c:628, 632 + sd_ass.c:1035），但 glibc ≥ 2.37 / UCRT / macOS libSystem 是否实际崩溃 UNVERIFIED —— SUBI 必须先在 Linux CI 跑 `sub-lines` 探针；SUBS 的 `sub-lines` API 形态（拉取 vs 不做）以此为前置。
2. **`sub-lines` 语义修正**：预研 §3 写「look-ahead window」，本轮读到的是**整条轨道**（sd_ass.c:1037 遍历 `track->n_events`）—— FEATURES / planner 若依赖「窗口」语义需改。
3. **SUBI 七项的复现结论**全部未在本轮验证（#19022 / #16580 / #18676 / #19053 / #15172 / HDR 色域 / libass 模糊临时内存）；其中 #19022 影响 SUBY 的 `sub-ass-override` 运行期写入策略，#16580 影响 `sub-reload` 的文档。
4. **生成表别名的运行期行为**：`option-info/sub-ass-force-style` 在 bundle 上的形状、set 是否重定向到新名 UNVERIFIED（需跑 libmpv）；`tools/gen_options.dart` 如何区分 alias 型选项待定。
5. **`sub-file` 经 `loadfile options` 是否生效**（CLI alias + `M_OPT_NOPROP`）UNVERIFIED；影响 `open()` 文档与 CLEAN 候选。
6. **启动期类型化配置的形态**：用户裁定「最多一个值对象」与 PROJECT.md「启动期类型化配置」之间是否冲突，需需求阶段回用户确认（本轮建议 enum + options map）。
7. **MEM 数字**：250 MiB 两场景、PGS 增量、sw 回退路径的 CPU 混合增量均未测；1080p fixture 来源待定。
8. **#16580（`sub-reload` 移动 sid）的代码级核对**：只在 command.c:6825-6873 看到重选路径（6871 `mp_switch_track(..., nt, 0)`），是否波及 `secondary-sid` 未逐行核对。
9. **mpv_kit_video 的 Android / iOS 空壳**不在范围（PROJECT.md 已排除），本研究不覆盖移动端字幕渲染。
