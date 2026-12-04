Replaces the v0.1.8-era FEATURES.md (dated 2026-11-29)

# Feature Research

**Domain:** Flutter 桌面 libmpv 插件（mpv_kit）v0.1.10 新功能——播放列表缩略图（`mpv_kit` 纯 Dart 引擎 + `mpv_kit_video` 便捷层）
**Researched:** 2026-12-04
**Confidence:** MEDIUM — thumbfast 的行为与默认值、vendored mpv 0.42.0 的源码与手册均为直接阅读（VERIFIED）；跨播放器惯例（VLC / IINA / MPC-HC / Jellyfin / Plex）、thumbfast 的 issue 区正文、pub.dev 流行度因本次运行网络不可用未能取证（UNVERIFIED，见文末「未完成 / 留给阶段研究」） 等级取自 seam：`classify-confidence --provider websearch --verified` = MEDIUM（不加 `--verified` 为 LOW）。

**范围与标注约定：** 只覆盖新功能。既有能力（`Player.screenshot()` → `MpvScreenshot`、高层 playlist API、`MpvPlaylistEntry`、`playlistEvents`、`MpvLibrary.open` 进程级缓存）视为既定依赖，不重研。证据等级：**VERIFIED** = 本次直接读到源码 / 手册 / 包文件；**CLAIMED** = 第三方转述（仅搜索摘要）；**UNVERIFIED** = 未能确认。复杂度：LOW < 1 个 plan，MEDIUM 1–3 个 plan，HIGH ≥ 1 个 phase。外部代码一律按不可信处理：本次未复制任何 thumbfast 代码，只归纳行为。

## Feature Landscape

### Table Stakes (Users Expect These)

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| TS-01 按条目按需取图（单条调用返回一张缩略图或失败） | Flutter 开发者熟悉的形态是「给路径 + 时间 + 最大宽高，拿回图或 null」：本机 pub cache 中 `flutter_video_thumbnail_plus` 1.0.7 的 `thumbnailData({video, timeMs = 0, maxWidth = 0, maxHeight = 0, imageFormat, quality})` 即此形（VERIFIED，读本包 `lib/` 源码） | MEDIUM | 依赖：后台第二个 `Mpv` 实例（`vo=null`）+ 既有 `Player.screenshot()`。既有签名是 `Future<MpvScreenshot?>`，节点畸形返回 `null`、命令失败抛 `MpvException`（VERIFIED，`player.dart:1276`、`models.dart:868`）——引擎必须把两种失败都收敛成失败态 |
| TS-02 时间点选择：默认固定比例，可配置 | thumbfast 把时间交给调用方，自身不做「选帧」；mpv `--start` 原生支持 `pp%`（VERIFIED，`options.rst:197`） | LOW | 建议 `ThumbnailPosition`：`ratio(double)` / `absolute(Duration)`。具体默认比例是产品决策（常见 10% 属 UNVERIFIED 惯例），应避开片头黑场/台标 |
| TS-03 输出尺寸：fit-in-box 保宽高比、不拉伸，默认上限小 | thumbfast 默认 `max_width = 200` / `max_height = 200`，`scale` 到框内后 `pad` 居中成定长框（VERIFIED，`thumbfast.lua` options 与 `vf_string`）；mpv 内置 OSC `max_thumb_size` 默认 200（VERIFIED，`osc.rst:592`） | LOW | 比例正确性已在源头解决一半：`screenshot-raw` 经 `convert_image()` 按 `mp_image_params_get_dsize` 取显示尺寸（SAR 已归一，`p_w = p_h = 1`，`screenshot.c:432-473`）；`vo=null` 无 `VO_CAP_ROTATE90`，`f_output_chain.c:399` 令 rotate90=false，`f_auto_filters.c:272` 起自动插入软件 `rotate` filter，带旋转元数据的视频在到达 VO 前已像素旋转（VERIFIED，源码路径推断，须阶段实测） |
| TS-04 内存缓存：预算 + LRU 淘汰 + 文件变化失效 | 整表预生成后反复滚动不能重复解码 | MEDIUM | 缓存键不能用 `MpvPlaylistEntry.id`（不透明、仅实例内有效，条目删除重加会变）。建议键 = 规范化路径 + 文件大小 + mtime；UI 再把 id 映射到键。内存量级（算术）：320×320×4 ≈ 400 KiB/张，200×200×4 ≈ 156 KiB/张，64 MiB 预算可放约 160 / 400 张 |
| TS-05 并发上限 + 同键去重 | 后台实例各自是一个完整解码器；全分辨率帧拷贝很贵（1080p 一帧 7.9 MiB、4K 一帧 31.6 MiB，`node.dart:45` 的 `Uint8List.fromList` 再拷一份，VERIFIED） | MEDIUM | 默认并发要小（建议 2）；同一键在途只跑一次，后来的等待者共享结果 |
| TS-06 可取消与超时（滚动离开、`dispose`、新请求抢占） | 列表快速滚动不能让队列无限积压 | MEDIUM | mpv 没有取消单条命令的原语（UNVERIFIED 是否有等效手段）；可行语义是「丢弃结果 + 停止/复用 worker」。单作业超时是必需项，否则一个挂起的网络读会占住并发槽 |
| TS-07 占位与错误状态是类型化结果 | 列表里每条都要能画：加载中 / 就绪 / 失败（含原因） | LOW | thumbfast 的做法是重新进入时先画上一张旧图当占位，再等新图到达（VERIFIED，`thumb()` 中 `draw(real_w, real_h, script)`）。建议 `sealed class MpvThumbnailState`，失败不抛到 UI |
| TS-08 边缘情况不崩不挂：音频-only、无视频轨、图片、网络流、不可 seek、损坏/DRM 文件 | thumbfast 的禁用条件写得很明确：`has_vid == 0`、`demuxer-via-network and not network`、封面图（albumart）且未开 `audio`、纯图片，一律直接禁用（VERIFIED，`info()`） | MEDIUM | 每类返回一个稳定的失败/跳过原因。DRM：只产生失败态，不加任何组件（硬约束）。安全项：mpv 手册为扫描场景准备了 `--access-references=no`——不跟随 playlist 文件里的网络 URL、不解包压缩档、不开 mov reference（VERIFIED，`options.rst:458-475`） |
| TS-09 整表预生成 + 进度流 | 用户已定范围 | MEDIUM | 进度应是 `{completed, total, failed}` 快照，取消的不计入完成；与按需请求共用去重 |
| TS-10 公平性：按需优先于预生成 | 预生成不能让用户正在看的条目等 | LOW | 优先级：可见区按需 > 光标附近预生成 > 其余 |
| TS-11 资源卫生：引擎 `dispose()` 关闭全部后台实例 | 对应本项目 C-#5 债务：`Mpv.dispose()` 最坏可被 30 s 流桥读超时卡住（PROJECT.md） | MEDIUM | 缩略图会把「销毁阻塞」从 1 个实例放大到 N 个——THMB 与 LIFE C-#5 有依赖，见下 |

### Differentiators (Competitive Advantage)

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| DF-01 进程内 libmpv 后台解码，无需外部 mpv 可执行文件 | thumbfast 靠另起 mpv 进程，libmpv 前端因此是重灾区：源码里有专门的 `current-vo == "libmpv"`（ImPlay）分支与「thumbfast: ERROR! install standalone mpv, see README」（mpv.net）提示（VERIFIED）。mpv_kit 自带 libmpv，这类问题整类消失 | —（已由架构决定） | 附带去掉 IPC 管道、临时文件轮询（thumbfast 每 1/60 s 查文件）与「文件被覆盖时 overlay-add 读取导致崩溃」的隐患（源码注释，VERIFIED） |
| DF-02 mpv 侧缩放，缩小拷贝 | thumbfast 用 `--vf=scale…,format=bgra` + `--sws-scaler=fast-bilinear` + `--sws-allow-zimg=no`，让缩放在 mpv 内完成（VERIFIED）；手册确认 `--sws-scaler` 作用于 `--vf=scale`，zimg 在 ARM 上可能更慢（`options.rst:5316,5358`） | MEDIUM | 若 worker 的 vf 链先缩到缩略图尺寸，`screenshot-raw` 拷贝量从 31.6 MiB 降到约 0.4 MiB。与 `screenshot-raw` 在 `vo=null` 下的配合属 UNVERIFIED，留给 STACK/ARCH 阶段 |
| DF-03 预生成进度 + 可观测统计（命中率、耗时、失败原因分布） | mpv 脚本生态没有整表预生成；thumbfast 只处理当前文件 | LOW | 对应「先测量后动手」的里程碑方法 |
| DF-04 Flutter 便捷层：`ui.Image` / `ImageProvider` / 现成 widget，自动跟随 `playlistEvents` | 下游应用的 playlist UI 要直接调用 | MEDIUM | 先例是 `Anime4k` / `Anime4kAutoTier`（`enable`/`disable`/`status`、`start`/`stop`，经 `mpv_kit_video.dart` 导出，VERIFIED）。注意手册提醒 `screenshot-raw` 的 `bgr0` 填充字节 X 未定义（`input.rst:1551-1553`），转 RGBA 时 alpha 必须写 255 |
| DF-05 HiDPI 尺寸 | thumbfast 按 `display-hidpi-scale` 放大生成尺寸（VERIFIED） | LOW | `maxWidth/maxHeight` 乘 `devicePixelRatio` 即可 |
| DF-06 悬停预览（同一条目按位置取图） | OSC Preview API 是 mpv 内置的对接约定：`user-data/osc/draw-preview{x,y,w,h,hover-sec,ass}`，置 `nil` 清除，且同一时间只允许一个 thumbnailer（VERIFIED，`osc.rst:768-802`） | MEDIUM | 引擎层面只是多一个「任意时间点」入参；两段式 seek（先关键帧后精确）在这里才有意义 |
| DF-07 HDR 源转 SDR | thumbfast 在 `primaries == "bt.2020"` 时插入 `zscale=transfer=linear,format=gbrpf32le,tonemap=<m>,zscale=transfer=bt709`（VERIFIED）——说明社区把「HDR 缩略图发白」当真问题 | MEDIUM | `vo=null` 下无 VO 级 tone-mapping。是否发白在 mpv_kit 管线里属 UNVERIFIED，须阶段实测 |

### Anti-Features (Commonly Requested, Often Problematic)

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| AF-01 默认对网络流取图 | 「URL 也能有缩略图」 | thumbfast 默认 `network = false`（VERIFIED）；mpv `--network-timeout` 默认 60 s（`options.rst:5828`），一个慢连接可长期占住并发槽 | 默认跳过并给出 `unsupported(network)` 失败态；显式 opt-in + 短超时 |
| AF-02 默认开硬解 | 「更快」 | thumbfast 默认 `hwdec = false`（VERIFIED）；三平台差异大，hw 帧还要 `mp_image_hw_download`（`screenshot.c:385`） | 默认软解 + `--vd-lavc-threads` 小值；硬解作为后续 opt-in |
| AF-03 磁盘持久化缓存 | 「重启后秒出」 | 需要图像编码（新增依赖或自写）、失效规则、路径隐私；与「零新增依赖」「仅内存缓存」的范围决定冲突 | v0.1.10 只做内存缓存，接口预留 |
| AF-04 往 `MpvPlaylistEntry` 加缩略图字段 | 「一行就能显示」 | 把解码器状态耦合进 mpv 快照模型；该模型的 `duration` 已因 mpv 0.42 不提供而诚实留 `null`（`models.dart:158-165`） | 旁路：以文件键索引的缓存 + 状态流 |
| AF-05 用正在播放的 `Player` 截当前条目 | 「省一个实例」 | 会 seek 播放器、触碰受保护的 render surface（硬约束） | 一律后台实例 |
| AF-06 默认启用「首个非黑帧」启发式 | 「缩略图更好看」 | 每多探一帧就多一轮 seek + 解码，整表预生成成本成倍 | 默认单帧固定比例；作为 opt-in 放到后续 |
| AF-07 预览条 / sprite 图集（trickplay、BIF 风格）与动画预览 | 「像流媒体」 | 每条目 N 帧，成本与缓存都是 N 倍；BIF/trickplay 的惯例本次未取证（UNVERIFIED） | 先交付单帧与任意时间点取图，DF-06 之后再说 |
| AF-08 遇错向 UI 抛异常 | 「调用方自己 try」 | `Player.screenshot()` 会抛；列表场景抛错只会变成一片空 | 类型化状态，失败带原因 |
| AF-09 两段式 seek 用于静态缩略图 | 「thumbfast 这么做」 | 两段式是为悬停延迟设计的（见下）；静态图只需一次精确 seek | 静态：`absolute+exact` 一次 + 超时；悬停：两段式 |

### 设计专题速查（按提问逐项，标注证据）

- **按需取图：** 调用方给文件 + 时间 + 最大宽高，返回缩略图或失败（TS-01）。thumbfast 的 `thumb` 消息只接受 `(time, x, y, script)`，文件取自当前 `path` / `stream-open-filename`，没有任意文件接口（VERIFIED）。
- **时间点：** 固定比例默认 + 可配置（TS-02）。容器封面（album art）优先于解码取帧是 thumbfast 的反向选择——它默认对封面图禁用（`audio = false`）；「有封面先用封面」可作后续 opt-in（UNVERIFIED 在 mpv_kit 管线的可行性）。
- **关键帧 vs 精确 seek：** thumbfast 规则（VERIFIED，`on_duration` / `seek_timer`）：时长 ≥ 30 s 时首帧用 `--hr-seek=no` + `absolute+keyframes`，之后以 3/60 s 为节拍在第 2 拍补 `absolute+exact`；< 30 s 一律精确；相同时间点去重。手册：精确 seek 需从前一关键帧解到目标，耗时取决于解码性能（`options.rst:395`）。
- **缓存语义：** 预算 + LRU + 文件变化失效（TS-04）。thumbfast 没有缓存，只有「进程常驻」（`quit_after_inactivity = 0`）与输出尺寸变化时重启进程（`watch_changes`，注释 `mpv doesn't allow us to change output size`）。
- **并发与公平性：** thumbfast 是单进程、单在途、最新请求胜出；并发上限、公平性、去重在 mpv 脚本生态里无先例可抄，属 mpv_kit 的新增面（TS-05 / TS-10）。
- **取消：** thumbfast 的 `clear()` 只停定时器、清 overlay、`last_seek_time = nil`，不中止在途解码（VERIFIED）。
- **占位与错误：** 旧图当占位（TS-07）；thumbfast 用 `real_res()` 以「文件字节数 / 4」反推真实宽高、偏差超过 5 px 即丢弃，只为「只接受有效缩略图」（VERIFIED）；属性未就绪时 0.05 s 后重试 `info()`（`info_timer`）。
- **整表预生成：** 无社区先例；`spawn_first = false` 表明「加载即预热」在 thumbfast 是可选项而非默认（VERIFIED）。
- **动画预览 / 预览条：** 本次未取证（UNVERIFIED）。
- **边缘案例：** thumbfast 的禁用清单 + mpv 的 `seekable` / `partially-seekable` 属性（`input.rst:3842-3845`：后者「小位移 seek 可能没问题，大 seek 仍可能失败，事前无法预知」，VERIFIED）。图片 = 仅 1 个视频帧且无音频（`--image-display-duration`，`options.rst:3481`）。超长文件：`--start` 支持以 `-` 前缀从文件末尾相对定位（`options.rst:197`）。

### Caller-Side API Shape（Flutter 应用直接调用）

设计建议（尚未实现，名字以阶段设计为准）。引擎在 `mpv_kit`，只返回缩放后的原始像素与宽高；`ui.Image` / `ImageProvider` / widget 全在 `mpv_kit_video`。

```dart
// mpv_kit —— 纯 Dart 引擎
final thumbs = PlaylistThumbnails(const ThumbnailOptions(
  maxWidth: 320, maxHeight: 320,          // fit-in-box，保宽高比
  position: ThumbnailPosition.ratio(0.1),
  concurrency: 2, cacheBytes: 64 << 20,
));
final shot = await thumbs.thumbnail(src);        // MpvThumbnail?（失败为 null）
final state = thumbs.watch(src);                 // Stream<MpvThumbnailState>
final sub = thumbs.prefetch(urls);               // 整表预生成
sub.progress;                                    // Stream<ThumbnailProgress>
await sub.cancel();                               // 停止预生成
await thumbs.dispose();                           // 关闭全部后台实例

// mpv_kit_video —— 便捷层
Image(image: thumbs.provider(src));               // ImageProvider
PlaylistThumbnail(thumbs: thumbs, src: src);      // 现成 widget：占位/失败/淡入
```

调用方约定：

- `src` 与 `MpvPlaylistEntry.filename` 同源；条目身份靠 `playlistEvents`（`MpvPlaylistEntriesAdded` / `Removed` / `Reordered`）驱动重建，缓存靠文件键复用，两者解耦。
- `thumbnail()` 永不抛：失败走 `null` 或 `MpvThumbnailState.failed(reason)`。
- 悬停预览只是 `thumbs.thumbnail(src, position: ThumbnailPosition.absolute(t))`，不需要第二套 API。
- example 的接入点是 `PlaylistSection`（`example/lib/debug_playback_sections.dart:487-494`，目前只渲染 `entry.title ?? entry.filename`，VERIFIED）。

## Feature Dependencies

```
[既有 Player.screenshot() / MpvScreenshot / 后台 Mpv 实例 (vo=null)]
    └──required-by──> [TS-01 按需取图]
                         └──required-by──> [TS-09 整表预生成]
                         └──required-by──> [DF-06 悬停预览]

[TS-04 缓存键（路径+size+mtime）] ──required-by──> [TS-09] [TS-10 去重]
[TS-05 并发上限] ──required-by──> [TS-09] [TS-10 公平性]
[TS-07 状态类型] ──required-by──> [DF-04 Flutter 便捷层]
[DF-02 mpv 侧缩放] ──enhances──> [TS-03] [TS-05]（拷贝量下降一到两个数量级）
[DF-06 悬停预览] ──enhances──> [DF-07 / AF-07 预览条]

[LIFE C-#5 dispose 异步拆除] ──should-precede──> [THMB 交付]
[既有 playlistEvents] ──required-by──> [DF-04 widget 自动跟随]
```

### Dependency Notes

- **TS-01 requires 既有 `screenshot-raw` 基座：** `screenshot-raw` 只有 `flags` 与 `format` 两个参数，没有任何尺寸参数（VERIFIED，`input.rst:1541-1576`、`screenshot.c:563-592`），所以缩放只能发生在 mpv 的 vf 链（DF-02）或 Dart 侧。`data` 大小恒为 `stride * height`，`stride` 可大于 `w * 4` 甚至为负，Dart 侧必须按 stride 取行。
- **TS-11 与 LIFE C-#5：** 引擎的 `dispose()` 要关闭 N 个后台实例；C-#5 未先解决时，最坏阻塞会按实例数放大。建议 roadmap 把 C-#5 排在 THMB 交付验证之前，或至少同阶段验证。
- **DF-02 enhances TS-03 / TS-05：** 不做 DF-02 时，每个在途作业的峰值内存约为帧大小的两倍（mpv 拷贝 + Dart 拷贝），这是默认并发必须很小的直接原因。
- **DF-06 与 AF-07：** 预览条建立在「任意时间点取图」之上；先有 DF-06 才谈图集。
- **就绪信号（贯穿全部取图功能）：** 仓库测试注释已记录「`video-params` 可能先于首个显示帧出现，慢机器上要等播放时间推进后才有帧」（`packages/mpv_kit/test/player_test.dart:198-202`，VERIFIED）。手册对 `playback-restart` 的定义是「seek 之后或文件加载之后的播放开始」（`input.rst:1945`）。阶段研究必须确定 worker 的就绪判据，否则会取到空帧或上一次 seek 的旧帧。

## MVP Definition

### Launch With (v0.1.10)

- [ ] TS-01 按需取图 + TS-02 固定比例默认、可配置 — 功能核心
- [ ] TS-03 fit-in-box 尺寸与宽高比 — 没有它缩略图就是坏的
- [ ] TS-04 内存缓存 + 预算 + LRU + 文件变化失效 — 整表预生成的前提
- [ ] TS-05 并发上限 + 去重、TS-06 取消与超时、TS-10 公平性 — 不卡 UI 的前提
- [ ] TS-07 类型化状态、TS-08 边缘情况 — 列表不能因一条坏文件整体失败
- [ ] TS-09 整表预生成 + 进度流 — 用户已定范围
- [ ] TS-11 引擎 `dispose()` — 对应 C-#5
- [ ] DF-04 便捷层（`ui.Image` / `ImageProvider` / widget）— 「Flutter 可直接调用」的落点
- [ ] 真实 libmpv 三平台依赖测试（`screenshot-raw`、`--start`、seek、`--access-references`）— 里程碑硬约束

### Add After Validation (v0.1.10.x)

- [ ] DF-02 mpv 侧缩放 — 触发：基线测量显示拷贝量或 Dart 侧缩放成为瓶颈
- [ ] DF-06 悬停预览 — 触发：静态缩略图在下游应用跑通
- [ ] DF-07 HDR 转 SDR — 触发：实测确认 HDR 源缩略图偏色
- [ ] DF-05 HiDPI、DF-03 统计 — 触发：下游 UI 提出

### Future Consideration (v2+)

- [ ] AF-03 磁盘缓存 — 需要编码器，且与零新增依赖相抵
- [ ] AF-06 首个非黑帧 — 成本成倍
- [ ] AF-07 预览条 / sprite 图集 / 动画预览 — 社区惯例尚未取证

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| TS-01 按需取图 | HIGH | MEDIUM | P1 |
| TS-03 尺寸与宽高比 | HIGH | LOW | P1 |
| TS-04 缓存 + 失效 | HIGH | MEDIUM | P1 |
| TS-05 / TS-06 / TS-10 并发、取消、公平性 | HIGH | MEDIUM | P1 |
| TS-07 / TS-08 状态与边缘情况 | HIGH | MEDIUM | P1 |
| TS-09 整表预生成 + 进度 | HIGH | MEDIUM | P1 |
| DF-04 Flutter 便捷层 | HIGH | MEDIUM | P1 |
| TS-11 + LIFE C-#5 依赖 | HIGH | MEDIUM | P1 |
| TS-02 时间点可配置 | MEDIUM | LOW | P1 |
| DF-02 mpv 侧缩放 | MEDIUM | MEDIUM | P2 |
| DF-06 悬停预览 | MEDIUM | MEDIUM | P2 |
| DF-07 HDR 转 SDR | MEDIUM | MEDIUM | P2 |
| DF-05 HiDPI / DF-03 统计 | LOW-MEDIUM | LOW | P2 |
| AF-03 / AF-06 / AF-07 | LOW-MEDIUM | HIGH | P3 |

**Priority key:**
- P1: Must have for launch
- P2: Should have, add when possible
- P3: Nice to have, future consideration

## Competitor Feature Analysis

| Feature | thumbfast（mpv 脚本，MPL-2.0） | Flutter：`flutter_video_thumbnail_plus` 1.0.7（本机 pub cache） | Our Approach |
|---------|-----------------------------------|--------------------------------------------------------------|--------------|
| 解码来源 | 另起 mpv 进程（VERIFIED） | Windows 用 Media Foundation `IMFSourceReader` + `MFVideoFormat_RGB32`（VERIFIED） | 进程内后台 libmpv 实例 |
| 平台 | 随 mpv | android / ios / macos / windows / web，无 Linux（VERIFIED，pubspec） | Windows / macOS / Linux，x64 + arm64 |
| 图像传递 | 子进程 `--ovc=rawvideo --of=image2` 写文件，主进程 1/60 s 轮询；不用 `screenshot-raw`（VERIFIED） | method channel 返回编码后的 `Uint8List` | `screenshot-raw` 内存直取 |
| 默认尺寸 | 200×200，pad 成定长框（VERIFIED） | `maxWidth = 0` / `maxHeight = 0` 即原尺寸（VERIFIED） | fit-in-box，默认上限可配 |
| 默认时间点 | 调用方指定；只处理当前文件（VERIFIED） | `timeMs = 0`（VERIFIED） | 固定比例默认、可配置，任意文件 |
| seek 策略 | ≥ 30 s 两段式：关键帧 → 精确（VERIFIED） | 未知（UNVERIFIED） | 静态一次精确；悬停两段式 |
| 网络流 | 默认禁用（VERIFIED） | 有 `headers` 参数 | 默认跳过，opt-in |
| 硬解 | 默认关（VERIFIED） | 系统解码器 | 默认软解 |
| HDR | 默认 `tone_mapping = "auto"`（VERIFIED） | 未知 | 后续 opt-in |
| 缓存 / 并发 / 取消 | 无缓存、单在途、最新胜出（VERIFIED） | 无 | 内存 LRU + 并发上限 + 取消 + 进度 |
| 整表预生成 | 无 | 无（单次调用） | 有，带进度 |
| 失败表现 | 提示文本，5 s（VERIFIED） | 返回 `null` | 类型化失败态 |

VLC / IINA / MPC-HC / Kodi / Jellyfin / Plex / media_kit 的惯例本次未取证，见下一节。

## 未完成 / 留给阶段研究

本次运行中 `gh`、`curl`、`WebFetch` 均无法连接（本机代理 127.0.0.1:443 拒绝连接），搜索与网页读取 MCP 间歇性限流，只成功读取了 `thumbfast.lua`（master，读取日 2026-12-04，对应 commit 未知）。以下全部 UNVERIFIED，不得当作结论使用：

- **thumbfast README 与 issue 区正文：** 仅见搜索摘要（CLAIMED）——#154「White thumbnail — ERROR! cannot create mpv subprocess」、#163「thumbnails fail / white overlay with mpv.net 7.1.2 (libmpv 0.41)」；源码内引用 PR #144、Issue #106、#139（macOS 子进程环境变量，VERIFIED 为「被引用」，内容未读）。
- **mpv 上游关于 `screenshot-raw` / `vo=null` / 缩略图生成的 issue：** 未查。
- **其他 mpv 缩略图脚本**（playlist 缩略图、缩略图缓存类）及其 issue 区：未查。
- **VLC / IINA / MPC-HC / MPC-BE / Kodi / Jellyfin / Plex 的选帧位置、尺寸与存储格式（BIF、trickplay 图集）：** 未查；AF-07 与 TS-02 默认比例因此没有社区依据。
- **ffmpeg / ffmpegthumbnailer 的默认取帧比例与黑帧启发式：** 未查。
- **pub.dev 流行度与 issue 区：** `flutter_video_thumbnail_plus` 只是本机恰好有缓存的一个样本，不能代表生态；`media_kit` 是否有缩略图 API 未确认。
- **Flutter 侧 `ImageCache` / `ImageProvider` / `ui.Image` 生命周期的官方文档：** Context7 在本环境不可用（MCP 未挂载、`ctx7` CLI 未安装），未查。
- **mpv_kit 管线内的实测项：** `--vf=scale` 与 `screenshot-raw` 在 `vo=null` 下的配合；旋转视频缩略图方向；HDR 源是否偏白；worker 就绪判据；`--access-references=no` 在 v0.42.0 bundle 上的实际效果（手册注明旧版 FFmpeg 上部分 demuxer 不遵守）。
- **建议：** 上述各项在 THMB 阶段做一次限定范围补查，优先 thumbfast issue 区（用户关心的社区问题）与 Jellyfin / Plex 的选帧惯例。

## Sources

Primary（本次直接阅读，VERIFIED）：

- `po5/thumbfast` `thumbfast.lua`，master，2026-12-04 读取 — https://raw.githubusercontent.com/po5/thumbfast/master/thumbfast.lua （MPL-2.0；未复制代码）
- vendored mpv v0.42.0（`D:/mpv_kit/native/mpv`）：`player/screenshot.c:345-592`、`video/out/vo.c:1467-1476`、`video/out/vo_null.c`、`filters/f_auto_filters.c:255-300`、`filters/f_output_chain.c:399`、`DOCS/man/options.rst`（`--start` 197、`--hr-seek` 395、`--access-references` 458、`--frames` 1864、`--vd-lavc-skiploopfilter` 2002、`--keep-open` 3442、`--image-display-duration` 3481、`--sws-scaler` 5316、`--sws-allow-zimg` 5358、`--network-timeout` 5828）、`DOCS/man/input.rst`（`screenshot-raw` 1541、`playback-restart` 1945、`video-reconfig` 2010、`seekable` / `partially-seekable` 3842、`demuxer-via-network` 2744）、`DOCS/man/osc.rst:592,768-802`
- mpv_kit 仓库：`packages/mpv_kit/lib/src/player/player.dart:1274-1291`、`models.dart:105-165,856-897`、`core/node.dart:45`、`packages/mpv_kit/test/player_test.dart:198-209`、`packages/mpv_kit_video/lib/src/anime4k/anime4k.dart`、`packages/mpv_kit_video/lib/mpv_kit_video.dart`、三个 `pubspec.yaml`、`example/lib/debug_playback_sections.dart:452-509`、`.planning/PROJECT.md`
- `flutter_video_thumbnail_plus` 1.0.7，本机 pub cache — https://github.com/rahulsaryam285/flutter_video_thumbnail_plus （仅读本机文件）

Secondary（仅搜索摘要，CLAIMED）：

- thumbfast issues #154、#163 — https://github.com/po5/thumbfast/issues
- `mpv-easy/mpv-thumbfast` README — https://github.com/mpv-easy/mpv-easy/blob/main/mpv-thumbfast/readme.md

---
*Feature research for: mpv_kit v0.1.10 — 播放列表缩略图*
*Researched: 2026-12-04*
