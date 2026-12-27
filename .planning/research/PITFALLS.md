Replaces the v0.1.10-era PITFALLS.md (dated 2026-12-04)

# Pitfalls Research

**Domain:** 在既有已发布 Flutter 桌面 libmpv 插件（mpv_kit / mpv_kit_video / mpv_kit_libs，mpv 0.42.0 + FFmpeg 8.1.3 + libass 0.17.5）上新增一等字幕 API（SUBT / SUBS / SUBY / SUBI / CLEAN / MEM / REL）
**Researched:** 2026-12-27
**Confidence:** MEDIUM — 根因与语义均为本地 vendored 源码 file:line 直读（VERIFIED）或 gh API 返回的一手 issue/PR 正文与 diff；零真机运行，内存地板与规避效果未实测。GSD `classify-confidence --provider web` 分层为 LOW：凡仅依赖 issue 文本的状态/日期结论，均已尽量用本地源码复核根因。

> 证据标注：**VERIFIED** = 本轮直接读到一手来源（只表示「读到了」，未在真实 bundle 上跑过）；**CLAIMED** = 由已核实事实推断、未实测；**UNVERIFIED** = 未核实；**继承** = 来自预研文档 / PROJECT.md；**编排者实测** = 编排者在既往 milestone 实测。路径未注明时相对 `native/mpv/`；`libass/…` 指 libass 0.17.5 tag 源码。

## Critical Pitfalls

### Pitfall 1: 改任何「重建字幕轨」的选项会丢掉同屏重叠事件（mpv#19022 / #19050）——SUBI 首要命中项、SUBY 的直接触发源

**What goes wrong:**
运行中改 `sub-ass-override`（或 `sub-ass`、`embeddedfonts`、`sub-ass-style-overrides`、`sub-font-provider`、`sub-fonts-dir`、SDH / regex 过滤器选项等）后，同屏多条重叠字幕只剩最新一条，其余在下次 seek 前不再出现；暂停态改 `sub-ass-override no→force` 时内嵌 ASS 事件整体消失（#19022 作者实测：对同位置做 absolute+exact seek 即恢复，web/LOW）。
**Why it happens:**
这类选项带 `UPDATE_SUB_HARD`（`options/options.c:390-403`）→ `sub/sd_ass.c:1101-1106` 直接 `assobjects_destroy + assobjects_init` 重建空的 ass_track，再由 `player/command.c:8455-8466` 重放缓存包；但 `sub/dec_sub.c:325-330` 的 `update_pkt_cache` 在「下一条开始」时就释放上一包（即使其字幕仍可见），而重放从 `cached_pkt_pos` 开始（`dec_sub.c:410-420`）→ 只有最新一条被重新解码。内嵌轨的 demuxer 非 `fully_read`，不走 `player/sub.c:118-123` 的整轨 preload，暂停时又无新包 → 事件全丢。
**How to avoid:**
SUBI 先在本 bundle 复现（暂停在 3 条重叠 ASS 事件处切 `sub-ass-override`，读 `sub-text` / `sub-lines`）。命中后的零原生规避：(1) `SubtitleStyle.apply` 只写与上次应用的 diff，绝不整包重写；(2) HARD 项先写、廉价项（`sub-font` / `sub-color` 等仅 `UPDATE_OSD`）后写，避免多次重建与中间态闪帧；(3) `sub-font-provider` / `sub-fonts-dir` 只放启动选项，不进运行时样式；(4) 暂停态发生 HARD 变更后做一次 `seek <time-pos> absolute exact` 轻推（效果 CLAIMED，需 SUBI 验证）。原生修复 = backport PR #19054（1 文件 +19/−2，hunk 上下文行号与本树一致），属未合并 PR → 见 Pitfall 6。
**Warning signs:**
切样式 / 开关 SDH 后「字幕少了几行」「暂停时调样式字幕消失」；`sub-lines` 变短但 seek 后恢复。
**Phase to address:**
SUBI（验证 + 规避设计 + 是否 backport 的用户裁定）→ SUBY（`SubtitleStyle` 的应用顺序与 diff 写入）→ SUBS（导航前若发生过 HARD 变更的边界）。

---

### Pitfall 2: 250 MiB 硬门余量仅 1.8–5.5 MiB——字幕开启后大概率「只调旋钮」救不回来

**What goes wrong:**
无字幕基线 244.5–248.2 MiB（继承，P35，Working Set + Private Bytes 双指标），而字幕开启的默认上限预算是：libass 位图缓存 128 MiB + 合成缓存 64 MiB（`libass/ass_render.h:43-47`、`ass_render_api.c:203-204`）、字形缓存 10000 个、二级字幕再起一个完整 libass renderer（每个 `dec_sub` 各自 `ass_library` + `ass_renderer`，`sub/sd_ass.c:190-290`）、内嵌字体每个 renderer 各一份（`sd_ass.c:255`）。
**Why it happens:**
mpv 的 `sub-glyph-limit` / `sub-bitmap-max-size` 默认 0 = 「用 libass 默认值」（`DOCS/man/options.rst:2714-2722`），libass 默认值面向桌面播放器而非 250 MiB 约束；字体 provider（Windows DirectWrite / macOS CoreText / Linux fontconfig，`native/build/deps.sh:491-495`）初始化的系统字体枚举不受任何 mpv 选项约束——这部分「地板」从未被测量（UNVERIFIED）。
**How to avoid:**
MEM 第一步先测不可约地板（libass + provider 初始化 + 一条最小 SRT），把「地板 vs 余量」如实报给用户，再按下文「内存旋钮清单」逐项列副作用交用户裁定；绝不静默放宽口径，也不为过门去动 `demuxer-max-bytes` 等非字幕旋钮而不记录。
**Warning signs:**
开一条最小 SRT 即超 250；Working Set 与 Private Bytes 趋势不一致（缓存是驻留型，WS 涨 PB 不涨）；双字幕场景内存近似翻倍。
**Phase to address:**
MEM（先地板后旋钮；含 SRT / ASS / 双字幕 / PGS 四场景）→ REL（门禁数字进发布说明）。

---

### Pitfall 3: 把 `sub-lines` / `sub-text` 做成常驻 observe 绑定 → 整轨重序列化 × 每帧评估风暴

**What goes wrong:**
`sub-lines` 每次读取都是**整轨**重序列化：`sub/sd_ass.c:1031-1065` 遍历全部 `track->n_events`，逐条 `sd_ass_to_plaintext` + talloc 分配，`player/command.c:3580-3597` 再整体转 node 数组，成本 O(字幕事件总数)（编排者实测·源码级 VERIFIED；预研文档写的「look-ahead window」与此不符，以源码为准）。`sub-text` / `sub-start` / `sub-end` / `sub-lines` 全部挂在 `MPV_EVENT_TICK` 上（`command.c:4928-4946`），而 `observeProperty` 用 `MPV_FORMAT_NODE`（`packages/mpv_kit/lib/src/core/mpv.dart:851-889`），每次变化整节点解码。`Player` 现已常驻绑定 `sub-text`（`player.dart:230`），再叠加 4–5 个 TICK 属性会成倍放大。
**Why it happens:**
mpv 的 observe 语义是「每次内部事件都重新读取并比较」，读取成本发生在 mpv 核心线程，Dart 侧看不到；`sub_get_lines()` 还无条件调用两次 `qsort`（`sub/dec_sub.c:621-637`），空轨时为 `qsort(NULL, 0, …)`——即 mpv#19053 的结构（glibc / UCRT / libSystem 上的实际行为 **UNVERIFIED**：不得写成「会崩溃」，也不得写成「一定安全」；UBSan 报 null pointer passed，报告者称无 UBSan 时未见影响）。
**How to avoid:**
`sub-lines` 只做按需 getter（显式 `getProperty`），不做 `MpvState`；`sub-start` / `sub-end` 用可空类型，且仅在 App 首次订阅时才 observe（沿用 v0.1.1 P1「昂贵状态懒观察」先例）；未选中字幕轨或空轨时不读 `sub-lines`。
**Warning signs:**
`dart test` 中 `emits` 匹配器超时；播放大体积 ASS 时核心线程 CPU 随事件数上升；CI sanitizers job 出现 `dec_sub.c:628/632 runtime error`。
**Phase to address:**
SUBS（API 形态）→ SUBI（#19053 验证；是否 backport PR #19057）。

---

### Pitfall 4: `sub-add` / `sub-reload` / `rescan-external-files` 的隐式选择副作用——「加为二级字幕」没有原生入口

**What goes wrong:**
`sub-add` 默认切的是**主** `sid`；三条模式标志 `select`(0) / `auto`(1) / `cached`(2) 占低 2 位、互斥，`auto+cached`(=3) 落回 `select` 分支并切换主字幕（`player/command.c:6742-6806`、命令定义 `7754-7772`）；命令无返回值，新轨 id 只能靠 `track-list` diff + `external-filename` 找。`sub-reload` 删除后重加并 `mp_switch_track(…, 0)`（`command.c:6825-6873`）——重载次字幕会把主字幕切过去、`secondary-sid` 变 `no`（mpv#16580，OPEN 自 2025-07-25，仅评论里的 Lua 规避）。`rescan-external-files` 默认 `reselect` 会重跑默认选择并切走用户当前 `sid`（`command.c:6885-6895`）。把主轨设为 `secondary-sid` 报 `Track %d is already selected.`（`player/loadfile.c:831-835`，编排者实测·源码级 VERIFIED）；主次轨 `selected` 均为 true（`loadfile.c:871-876`），只能靠 `main-selection`(0/1) 区分（`command.c:2169-2170`）。
**Why it happens:**
这些命令为「终端 + 脚本」交互设计，隐式「顺手帮你选中」；Dart 层若直接透传就会把选择漂移暴露给 App。
**How to avoid:**
`addSubtitle(select: false)` 用 `auto` 后由调用方设 `secondary-sid`，API 文档写明「加为二级 = 两步」；`sub-reload` 包装：记录 `sid` / `secondary-sid` / `external-filename`，await 完成后按 `external-filename` 找回新轨并恢复两条选择；`rescan` 恒传 `keep-selection`；`MpvTrack` 增 `mainSelection`，UI 不再用 `selected` 判断主次。
**Warning signs:**
重载次字幕后主字幕变了；`addSubtitle` 返回后 `subtitleTrack` 意外改变；UI 两条轨同时高亮。
**Phase to address:**
SUBT。

---

### Pitfall 5: 测试空真——keep-open 用户 pause、短片段、字体 provider 差异、双 DLL

**What goes wrong:**
`Player` 默认 `keep-open=yes`（`packages/mpv_kit/lib/src/player/player.dart:129`），EOF 时 `handle_keep_open` 调 `set_pause_state(true)` 写的是**用户** pause 标志（`player/playloop.c:990-1011`，`opts->pause = user_pause`），后续 `loadfile` 不清 → 短片段上「字幕是否在走」恒真 / 恒假（编排者实测）。现有测试多用 `av://lavfi:testsrc2=…duration=2`（`test/api_surface_test.dart:13`），2 秒内字幕事件窗口极窄。三平台字体 provider 不同（`deps.sh:491-495`）→ 字形、回退字体、换行均不同，golden 不能用于字幕文本比对。裸 `dart test` 解析到宿主机 libmpv-dev（API 2.5）而非 pin 的 bundle（编排者实测）。
**Why it happens:**
keep-open 的 pause 是 mpv 的既定语义（`DOCS/man/options.rst:3442-3447`："act like set pause yes on EOF"）；渲染断言天然依赖系统字体。
**How to avoid:**
测试用 `keep-open-pause: no`（`options/options.c:632`、默认 true 在 `:1074`；语义见 `options.rst:3476-3479`——EOF 不置 pause、回退 seek 自动续播；行为 CLAIMED 待实测）或长片段 + loop，并在测量窗口内断言 `pause == false && core-idle == false`，显式处理 paused 样本；`frame-drop-count` 等计数器在 loop 接缝复位（编排者实测）。字幕断言一律用属性值（`sub-text` / `sub-start` / `sub-end` / `track-list`）：固定时间点 exact seek + paused + 等 playback-restart 后读取。跑测前把 bundle lib 目录前置到 PATH 并设 `MPV_KIT_LIBMPV_PATH`。
**Warning signs:**
测试「绿」但 `sub-text` 从未变化；同一断言本机绿、CI 红；`mpv-version` / client API 版本不是 bundle 的。
**Phase to address:**
ROUT（把「关键细节必须提问 / 先验证再修」两道门固化）→ SUBT / SUBS 的首批测试 → MEM（测量窗口卫生）。

---

### Pitfall 6: 命中上游缺陷后「给 vendored mpv 打补丁」——机制存在、先例明确，但未合并 PR 必须停下要用户 go

**What goes wrong:**
SUBI 的「命中才修」若落到原生层，容易 (a) 直接改 `native/mpv` 而不生成补丁 → PATCH-DRIFT 红；(b) 顺手 cherry-pick 未合并 PR，违背 v0.1.1「不 backport 未合并上游 PR」约束（PROJECT.md:73）与「薄拼接」裁定；(c) 想动 libass → 等于改 `native/build/deps.sh` → 违反构建配方冻结。
**Why it happens:**
机制：`tools/check_patches.sh:59-81` 要求 `native/mpv` == 上游 tag（`MPV_VERSION`=0.42.0）+ `native/patches/0*.patch` 按名序 GNU `patch -p1` 的**字节级**结果，CI `native-verify.yml:27-32`（patch-drift job）每次 push / PR 运行；`native/build/build.sh:98` 直接 `meson setup … "$root/native/mpv"` → 出货二进制就是 vendored 树。先例：补丁 0009「four upstream mpv backports」（提交 a2f7c0d）与 0010「backport upstream D3D11 render API」（提交 4f4e49d）都是**已合并上游提交**的 backport，进入 0.42.0 后删除（8ad7b65）——先例覆盖「backport 已合并提交」，**没有**携带未合并 PR 的先例；下一个空号是 0013。
**How to avoid:**
决策矩阵写进 SUBI：(1) Dart 层可规避 → 不碰原生；(2) 需原生修复且上游**已合并**（如 #18991 packer 池化，1 文件 +7/−14）→ 新增 `0013-*.patch`，符合先例；(3) 修复只存在于**未合并** PR（#19054 / #19057 / #18911）→ 停下向用户呈报「等待上游 vs 临时携带」并取得 go；(4) libass 层问题（模糊临时内存、DirectWrite 泄漏、shaper 堆溢出）→ 只能旋钮 + 文档 + 跟踪 0.17.6，不升版本。任何新补丁：GNU patch 生成、无 CRLF、更新 `native/patches/UPSTREAM.md` 表、六目标 CI + sanitizers + 覆盖率全绿后才可打 tag。
**Warning signs:**
`CHECK-PATCHES FAIL: native/mpv differs from base(...)`；补丁在下次 vendor rebase 时 fuzz；`SECURITY.md` / NOTICE 未同步。
**Phase to address:**
ROUT（写明「不可逆 / 高成本动作必须先问」）→ SUBI（逐项裁定）→ REL（PATCH-DRIFT + pin 门禁）。

---

### Pitfall 7: 公共 API 只增不破 × `api_freeze_test` × 生成的已废弃别名——CLEAN 不能「删」

**What goes wrong:**
`api_freeze_test.dart` 用 dart:mirrors 冻结 `Mpv` / `Player` 公共成员（`packages/mpv_kit/test/api_freeze_test.dart:57-196`，编排者实测：新成员必须登记 `_baseline`，mirrors 仅 VM 测试可用）。`MpvOptions` 里仍有 0.42 已替换的别名常量 `subAssForceStyle` / `subAssHinting` / `subAssLineSpacing` / `subAssShaper`（`packages/mpv_kit/lib/src/generated/options.dart:4851, 4858, 4874, 4910`）——它们是公共 API；CLEAN 若删除即为破坏性变更。`selectTrack` 的 `unknown → 'sid'` 映射（`player.dart:1260`）同样可能已有下游依赖。
**Why it happens:**
`MpvOptions` 由运行期选项表生成，mpv 保留废弃别名以兼容旧配置；「简化」与「只增不破」天然冲突。
**How to avoid:**
CLEAN 先验证「问题是否存在」（别名是否误导、unknown→sid 是否有真实调用），再用 `@Deprecated` + 文档指向新名（`sub-ass-style-overrides` / `sub-hinting` / `sub-line-spacing` / `sub-shaper`），不删常量；`selectTrack` 收窄前先加显式重载并保留旧路径；生成文件改动后 gen + format 双跑字节一致（23-04 先例）；每个新公共成员同步登记 `_baseline`。
**Warning signs:**
`api_freeze_test` 红；`dart analyze` 在 Flutter AOT 上下文报 mirrors；`dart format` 产生大面积无关 diff。
**Phase to address:**
CLEAN（在 SUBT / SUBY 之后）。

---

### Pitfall 8: 发布链不可逆——pub.dev 版本不可复用、三包顺序与依赖下界、诚实上限

**What goes wrong:**
tag 推送（`refs/tags/v*`，`.github/workflows/release.yml:389`）即触发六目标构建并以 `--latest` 创建 Release（`:439-442`）；`tools/pin_bundles.dart` 读 Release 的 SHA256SUMS 改写 `packages/mpv_kit_libs/lib/src/bundles.dart:17` 的 `bundleTag` 与各目标 sha256；随后 pub.dev 三包发布不可撤回、版本号不可复用。`mpv_kit_video` 依赖下界仍为 `^0.1.2`（`packages/mpv_kit_video/pubspec.yaml`）——若新增的 example 使用 0.1.11 字幕 API，pub 的 downgrade 分析会报错扣分。
**Why it happens:**
链路每一步都依赖上一步的产物（Release → SHA256SUMS → pin → 发布源码），且 pub.dev 不允许重发同版本号。
**How to avoid:**
顺序固定 libs → kit → video；pin 提交先 push 再发布 libs；每包先 `dart pub publish --dry-run`（D-04 先例）；下界改为「真实最低版」并以 `dart pub downgrade && dart analyze` 实测为准；描述 ≤180 字符、example 目录 `dart analyze` 零错、`dart format` 全过；README / CHANGELOG 不得声称 SRV3 / YouTube 字幕、`sub-filter-jsre`、Windows 上的 `sub-filter-regex`（`build.sh:106, 110`、`sub/sd_ass.c:106-108`）；同步 `SECURITY.md` SC-3 pin 行与 `UPSTREAM.md`。不可逆链启动前停下要用户 go（v0.1.11 裁定，取代 v0.1.10 的自动发布授权）。
**Warning signs:**
`pin_bundles --check` 红；downgrade 分析报错；`check_consistency.dart` 版本不一致；描述超长被扣分。
**Phase to address:**
REL（且任何失败立即停、绝不推红）。

---

### 社区 issue → 本项目影响表（gh API 一手状态 2026-12-27；上游 = mpv-player/mpv 除非注明）

| Ref | 症状 | 上游根因位置 | 上游状态（gh API） | 我们是否受影响（0.42.0 + FFmpeg 8.1.3 + 冻结配方） | 先验证步骤 | 命中后的最小规避 / 修复 | 阶段 |
|---|---|---|---|---|---|---|---|
| mpv#19022 | 暂停时改 `sub-ass-override`（no→force）内嵌 ASS 事件消失 | `sub/dec_sub.c:325-330` + `sub/sd_ass.c:1101-1106`（VERIFIED） | OPEN（2026-12-20）；修复 PR #19054 OPEN 未合并 | **受影响**（代码同构，hunk 上下文行号与本树一致） | 暂停在 3 条重叠事件处切 override，读 `sub-text` / `sub-lines` | diff 写入 + HARD 先写 + 暂停态同位置 exact seek 轻推；原生修复 = backport #19054（需用户 go） | SUBI |
| mpv#19050 | 任何重建字幕轨的选项（`u`、`sub-ass`、`embeddedfonts`）后只剩最新一行，SRT 亦然 | 同上 | OPEN（2026-12-26）；PR #19054 | **受影响** | 播放中切 `sub-visibility`，观察重叠行 | 同上 | SUBI / SUBY |
| mpv#16580 | `sub-reload` 改变 `sid` 与 `secondary-sid` | `player/command.c:6825-6873`（6871 无视原 order 切主轨） | OPEN（2025-07-25），评论仅 Lua 规避脚本 | **受影响**（SUBT 直接暴露 sub-reload） | `sid=1`、`secondary-sid=2`、`sub-reload 2` | Dart 包装恢复两条选择（见 Pitfall 4）；无原生修复可 backport | SUBT |
| mpv#18676 | 外挂 PGS `.sup` seek 后应显示的字幕直到下一条才出现 | `demux/demux_lavf.c` SUP seek（libavformat 通用索引每时间戳一条，display set 末段覆盖前段） | OPEN（2026-10-24）；PR #18911 OPEN（+16/−0，仅在 FFmpeg 9.1 上测试） | **仅外挂 .sup 受影响**；`sub-auto-exts` 含 `sup`，默认 `exact` 会自动加载同目录 .sup | 合成 PGS，`--start=4/10/16` 观察首条 cue | 文档化为已知限制；或 backport #18911 并在 FFmpeg 8.1.3 上重验（需用户 go） | SUBI |
| mpv#19053 | 空轨读 `sub-lines` → UBSan：null pointer passed as argument 1 | `sub/dec_sub.c:621-637`（qsort 在 628 / 632，与本树一致） | OPEN（2026-12-26）；PR #19057 OPEN（+3/−0） | **受影响**（UBSan 可报；无 UBSan 时报告者未见影响；glibc / UCRT / libSystem 实际行为 UNVERIFIED） | CI sanitizers job 读空 .ass 的 `sub-lines` | 未选中 / 空轨不读 `sub-lines`；或 backport #19057（需用户 go） | SUBI / SUBS |
| mpv#15172 | WebVTT 元数据 cue 漏到画面（yt-dlp `--embed-subs`） | mpv 侧切轨时未剥离 metadata（评论 llyyr 2024-10-25） | OPEN（2024-10-25）；2026-05-26 评论称 VTT 上已无法复现（可能已 stale） | 仅 MKV 内嵌 YouTube VTT；subrandr 禁用（`build.sh:110`） | 合成含 NOTE / style 的 VTT mux 进 MKV，切轨观察 `sub-text` | 命中则文档化；无可 backport 的修复 | SUBI |
| mpv#18532 / #18856 | ASS 含零时长事件时首句不显示 | FFmpeg 9 `libavformat/assdec.c` | OPEN；报告者实测 FFmpeg 8.1.2 不复现、9.0.2 复现 | **不受影响**（bundle FFmpeg 8.1.3，`native/build/ffmpeg.sh:10`） | 仅留回归守卫：含零时长事件的 ASS 首行可见 | 无需 | — |
| mpv#18286 | HDR / DV 下 PGS 叠加继承视频色域 | 需 HDR 输出 + `target-colorspace-hint` | OPEN（2026-07-24）；相关 PR #18395 merged 2026-08-23（已在 0.42.0，opt-in） | **默认路径不受影响**：mpv_kit 目标固定 SDR 纹理，插件未设置 `target-colorspace-hint`（grep 仅命中 generated） | HDR10 + PGS 样本，强制 `target-colorspace-hint=auto` 对比截图 | 文档：HDR 直通需 App 显式开启并自担；不默认开 | SUBI（验证一次） |
| mpv#13381 | gpu-next 把 ASS 假定为 sRGB | 同上色族 | CLOSED 2024-03-21（非由 #18395 关闭） | 不适用 | — | — | — |
| mpv#18991 | VO 迟到时 `sub/packer.c` 每帧整图拷贝 | `sub/packer.c` | merged 2026-12-14（tag 之后，**未含**） | **受影响**（字幕开启 + VO 迟到时瞬时分配抖动） | MEM 场景观测 Working Set 抖动 | backport（已合并提交，符合 0009 先例；1 文件 +7/−14） | SUBI / MEM |
| mpv#18871 | blend-subtitles 截图后字幕尺寸错误 | `vo_gpu_next.c` | merged 2026-11-22（未含） | 不受影响（mpv_kit 不启用 `blend-subtitles`；`screenshot(includeSubtitles)` 走 CPU 混合，另有一次整帧拷贝） | — | — | — |
| mpv#19009 | 反向 seek 后内嵌 PGS 到 pre-seek 位置前不显示 | `sub/sd_lavc.c` 4 条队列被当作过期清除 | PR OPEN（2026-12-17，未合并） | **受影响**（内嵌 PGS + 反向 seek） | MKV PGS，`seek 55 absolute` 观察首条 cue | 文档化；backport 需用户 go | SUBI |
| mpv#19042 / #19043 | `blend-subtitles` + 旋转 / 翻转错位 | `vo_gpu_next.c` | OPEN / PR OPEN | 不受影响（不用 blend-subtitles） | — | — | — |
| libass master vs 0.17.5 | 模糊临时内存、DirectWrite 泄漏、shaper 堆溢出、内嵌字体 double-free | 提交 df6a29c5 / 3a41c69d / cd8fce77（2026-11-01）、7374ef23（2026-11-30）、0268dc38（2026-11-24）、587bec52（2026-11-15） | master 领先 65 提交；最新 release 仍为 0.17.5（2026-06-24），无 0.17.6 | **受影响**（libass 由 deps.sh 冻结，不可升版本 / 打补丁） | `\blur` 重型 ASS 测 Working Set 抖动；反复 create/dispose 带 ASS 实例看是否线性增长 | 只能 mpv 旋钮（`sub-blur=0`）+ 文档 + 跟踪 0.17.6 | SUBI / MEM |
| libass#816 | FFmpeg 烧录路径条纹 | FFmpeg `ass_render` 调用侧 | CLOSED 2024-08-22（早于 0.17.4） | 不适用（预研的「0.17.5 之后才修」与 API 日期不符，以 API 为准） | — | — | — |
| mpv#14800 / #15773 / #9585 | `force` 下 `sub-ass-style-overrides` / `sub-bold` 不生效；`sub-scale` 对转换字幕 | override 层级语义（force = 强制 `--sub-*`，覆盖 `sub-ass-*`） | OPEN（语义争议） | **受影响**（SUBY 的四档枚举必须文档化） | 组合矩阵测试：no / yes / scale / force × SRT / ASS | `SubtitleStyle` 默认 `scale`，文档写明 force 的覆盖关系 | SUBY |

## Technical Debt Patterns

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| 携带未合并上游 PR 作为补丁 0013 | 立即修 #19022 / #19053 | 每次 vendor rebase 需重放；上游合并形态可能不同；无先例 | 仅用户 go 且 PR 处于 upstream 审议中；上游合并后收敛删除 |
| `sub-add` 后用 `track-list` diff 找新轨 | 不碰原生 | 依赖 track-list 事件时序 | 可接受（SUBT），配竞态测试 |
| 暂停态用「同位置 exact seek」规避 #19022 | 零原生改动 | 多一次精确 seek、计数器复位、前后一帧闪动 | 仅 paused 且仅 HARD 变更后；SUBI 验证有效才采用 |
| Dart 侧缓存 `sub-lines` 为时间线 | 导航快 | 与 mpv 状态漂移；`sub-ass-prune-delay` 开启后缩水 | 仅 App 显式请求时的快照，不缓存 |
| 不测 PGS（样本难得） | 省时 | 位图字幕缺陷与内存未知 | 不可接受：MEM 要求 PGS 增量单独记录 |
| 用 `memory://` 塞超大 ASS（含内嵌字体） | 免临时文件 | 命令串巨大、title 混乱 | 仅小文本；大文件走临时文件 `sub-add` |

## Integration Gotchas

### mpv 语义陷阱（选项 / 命令 / 属性）

| 常见错误 | 正确做法 | 证据 | 预警信号 | 阶段 |
|----------|----------|------|----------|------|
| 以为 `sub-add` 的 `select` / `auto` / `cached` 可组合，或以为有 `memory` 标志 | 三者互斥（占低 2 位）；只与轨道标志位（`forced` / `default` / `hearing-impaired` / `visual-impaired` / `commentary`）组合；内存字幕用 `memory://` URL | `player/command.c:6742-6806`、`7754-7772` | `auto` 加的字幕被选中 | SUBT |
| 忽略文件名推导的轨道标志 | `.forced.` / `.default.` / `.sdh` / `.hi` / `.cc` 后缀会写入 TRACK_* 标志，影响 `subs-fallback-forced` 自动选择；要精确控制就显式传 flags / lang | `misc/language.c:301-360` | 外挂字幕被当作 forced 轨 | SUBT |
| 把 `memory://` 当作需要 percent-encode，或指望 `sub-codepage` 对其生效 | 前缀后为原始字节、不解码 `%`（`stream/stream_memory.c:21-40`）；Dart String → UTF-8，故恒为合法 UTF-8；原始非 UTF-8 字节用 `hex://`；title 需显式传，否则取自 "memory://" 的 basename | `player/loadfile.c:964-1060` | 轨道标题显示 "memory:" | SUBT |
| 弄反 `sub-delay` 符号或 `sub-speed` 方向 | `pts_to_subtitle = (pts − delay) / speed`：正值 delay = 字幕更晚；`sub-speed` 只影响文本字幕，> 1 让事件更晚 | `sub/dec_sub.c:107-127`、`DOCS/man/options.rst:2647-2650` | 「+0.5s」按钮方向反 | SUBS |
| 把 `sub-step` 与 `sub-seek` 当同类 | `sub-step` 改 `sub-delay`（`sub_delay -= a[0] − refpts`），`sub-seek` 改播放位置（exact seek）；无字幕轨 / 无时间时两者**静默无操作**；bitmap 轨在 0.42 支持 step | `player/command.c` `cmd_sub_step_seek`、`sub/sd_lavc.c:751` | 命令成功但什么都没变 | SUBS |
| `sub-pos` 设到 100 以上 | 范围 0–150，但 > 100 文本可能被裁（libass 限制），用 `sub-margin-y` 更稳 | `options/options.c:384-385`、`options.rst:2626-2640` | 底部字幕缺行 | SUBY |
| 运行时改 `sub-auto` / `sub-file-paths` / `slang` / `subs-fallback*` / `sub-codepage` 期待立即生效 | 前四者只在文件装载时评估（需 `rescan-external-files keep-selection` 或下次装载）；`sub-codepage` / `sub-demuxer` 只在 demuxer 打开时生效（需 `sub-reload`，叠加 #16580） | `player/loadfile.c:1699`、`demux/demux_lavf.c:112`（继承） | 改了没反应 | SUBY |
| 把 `sub-auto` 调成 `fuzzy` / `all` | `fuzzy` = 文件名包含媒体名（易误匹配）；`all` = 目录内全部 → 每条外挂文本轨整文件驻留（`dec_sub.c:269-289` preload），直接吃内存 | `player/external_files.c:112-168`（继承）、`sub/dec_sub.c:269-289` | 轨道列表暴增、内存跳涨 | SUBY / MEM |
| 把 `sub-visibility=no` 当内存旋钮 | 仍选择并解码；释放必须 `sid=no` | `options.rst:3041-3043` | 关了字幕内存没降 | MEM |
| 在 Windows 上设置 `sub-filter-regex` 并以为生效 | Windows 不编译该过滤器，但选项存在 → 设置不报错、静默无效；`sub-filter-jsre` 需 MuJS（`build.sh:106` disabled）→ 选项不存在 → `Mpv.create` 记入 `ignoredOptions` 后继续；只有 `sub-filter-sdh` 三平台可用 | `sub/sd_ass.c:103-112`、`packages/mpv_kit/lib/src/core/mpv.dart:60-83` | 过滤器开了字幕没变 | SUBY |
| 用字符串拼路径列表 | `sub-files` / `sub-file-paths` 是路径列表，分隔符 Unix `:` / Windows `;`；用 NODE 数组 `setProperty` 整体写入 | `options.rst:2531-2548`、`3020-3024` | 含 `:` 的路径被截断 | SUBY |
| 混淆本地路径与 URL | `mp_is_url` 以 `://` 判定（`misc/path_utils.c:286-300`）；本地路径不做 `%` 解码，`file://` 会（`stream/stream_file.c:175-181`）；Windows 反斜杠本地路径按本地文件处理；Unicode 路径经 Dart `toNativeUtf8` → mpv UTF-8（mpv 内部转 UTF-16 为 CLAIMED） | 同左 | 路径含 `%` 的字幕找不到 | SUBT |
| 开启 `sub-ass-prune-delay` 省内存却要「上一句」导航 | 默认 -1 = 整个 ASS track 常驻；开启后反向播放 / 回退 seek 到已修剪事件渲染与 `sub-seek` 失效（`options.rst:2708-2712`），`sub-lines` 整轨枚举随之缩水（CLAIMED） | `options/options.c:366`（继承） | 回退导航丢事件 | MEM × SUBS（冲突，需裁定） |
| 二级位图字幕当可移动 | `secondary-sub-pos` 对位图无效 → 与主字幕重叠 | `options.rst:2555-2558` | 双 PGS 叠在一起 | SUBT |

### Dart 绑定层陷阱

| 常见错误 | 正确做法 | 证据 | 阶段 |
|----------|----------|------|------|
| 为每个新状态都 `_bind` 一个 TICK 属性 | `sub-start` / `sub-end` 可空 + 懒 observe；`sub-lines` 只做 getter | `player/command.c:4928-4946`、`player.dart:222-236` | SUBS |
| 用 `Duration.zero` 表示「不可用」 | `sub-start` 在 PTS 0 合法；用 `Duration?` + `_finiteDuration`（`_duration` 对 NaN / inf 会在 `round()` 抛错，被 `_bind` 捕获为 observation failure） | `packages/mpv_kit/lib/src/player/models.dart:778-789`、`player.dart:1481-1515` | SUBS |
| 把秒 / 毫秒 / 百分比都塞进 `Duration` | `sub-delay` 用 `Duration`（`_sec = inMicroseconds / 1e6`，`player.dart:1971`）；`sub-pos`（float 0–150）与 `sub-scale`（float）用 `double` | 同左 | SUBS / SUBY |
| `addSubtitle` 后立刻 dispose，或在 `open()` 过渡期调用 | `sub-add` / `sub-reload` 为 `.spawn_thread` + `.abort_on_playback_end`（`command.c:7768-7771`），URL 字幕在 worker 线程打开流 → dispose 期间 join 属 C-#5 `cancel_open` 无上界家族（编排者实测继承）；切文件会中止在途命令并让 Future 报错 → 文档写明「文件加载完成后再加」，并补失败注入用例 | `player/loadfile.c:994-996` | SUBT |
| 在每次 `track-list` 事件上再 `getProperty` 或做重活 | 每个 Player 常驻 observe `track-list`（`player.dart:222-226`），sub-add / remove / reload / rescan / 主次切换都触发整节点解码；`MpvTrack` 无 `==` → 每次 emit | 同左 | SUBT |
| 给 `MpvTrack` 加字段却让 `fromNode` 在键缺失时抛错 | `external-filename` 等键可 unavailable；保持「不抛、缺则 null」；`selected` 对主次轨都为 true，UI 用 `mainSelection` | `player/command.c:2169-2170` | SUBT |
| `SubtitleStyle` 整包重写、HARD 与廉价项混写 | 只写 diff；HARD（`sub-ass-override` / `sub-ass-style-overrides` / `sub-ass-styles` / `sub-font-provider` / `sub-fonts-dir` / `embeddedfonts` / `sub-ass` / `sub-lavc-o`）先写；装载期选项（`sub-auto` 等）不进运行时样式 | `options/options.c:390-403`、`sub/osd.c:73-76`（继承）、`sub/sd_ass.c:1101-1106` | SUBY |
| 忽略 `secondary-sub-ass-override` 默认 `strip` | 主轨默认 `scale`，次轨默认 `strip`（样式被剥离，等同 `sub-ass=no`） | `DOCS/man/options.rst:2556-2562`、`2757-2762` | SUBY |
| 新公共成员未登记 `_baseline` | 每个新增都更新 `api_freeze_test.dart` 的 `_baseline` | `packages/mpv_kit/test/api_freeze_test.dart:57-196`（编排者实测） | SUBT / SUBS / SUBY |

### 测试陷阱

| 常见错误 | 正确做法 | 阶段 |
|----------|----------|------|
| 用短片段 + 默认 keep-open 判断字幕「在走」 | `keep-open-pause: no` 或长片段 + loop；测量窗口内断言 `pause == false && core-idle == false`；计数器在 loop 接缝复位（编排者实测） | SUBT / SUBS / MEM |
| 在流上「等下一个值」断言 TICK 属性 | 固定时间点 exact seek + paused + 等 playback-restart 后读属性；`vo=null` 下 `sub-text` 是否随 TICK 更新 UNVERIFIED → 首个测试先钉死 | SUBS |
| 用 golden 比对字幕文本像素 | 三平台字体 provider 不同（`deps.sh:491-495`）→ 像素不可比；只断言属性值；CI hosted runner 的 CJK 字体是否存在 UNVERIFIED → 首个渲染类测试前实测 | SUBS / SUBI |
| 裸 `dart test` 测 pin 的 bundle | PATH 前置 bundle lib 目录 + `MPV_KIT_LIBMPV_PATH`（编排者实测） | 全阶段 |
| 临时找 PGS 样本 | 仓库只有 SRT / ASS / mov_text 生成器（`tools/make_format_samples.sh:88-92`），FFmpeg 无 PGS 编码器；#18676 附件 `make-sup.py` 属第三方脚本 → 隔离目录 + `python -I` 审查后再用，不入库 | SUBI / MEM |
| 失败的 `flutter test integration_test -d windows` 留挂起进程 | 冻结证据（拷贝 + sha256）并在计时门禁前清理自己留下的进程树（编排者实测） | MEM / REL |
| 期待 TDD RED 分类器给结论 | 无 Dart 适配器：RED 证据以原始日志 + 语义评估给出（编排者实测） | 全阶段 |

### 发布与 pub 陷阱

| 常见错误 | 正确做法 | 证据 / 预警 | 阶段 |
|----------|----------|------|------|
| 直接 `dart pub publish` | 每包先 `--dry-run`；版本号不可复用；任何失败立即停 | D-04 先例 | REL |
| 顺序错、pin 未推 | libs → kit → video；`pin_bundles.dart <tag>` 改 `bundles.dart` 后先 push 再发 libs；CI `--check` 保新鲜 | `tools/pin_bundles.dart`、`packages/mpv_kit_libs/lib/src/bundles.dart:17` | REL |
| 依赖下界留 `^0.1.2` | example 用到 0.1.11 API 时 downgrade 分析报错扣分；下界 = 真实最低版，以 `dart pub downgrade && dart analyze` 实测 | `packages/mpv_kit_video/pubspec.yaml` | REL |
| 描述超长 / 无 example / 未 format | 描述 ≤180 字符；example `dart analyze` 零错；生成文件改动后 gen + format 双跑字节一致 | 现有三包描述均超 180（继承） | REL |
| 手工 `gh release edit --prerelease=false` 转正 | 不会移动 Latest 徽章，必须 `--latest`；`release.yml:441` 创建时已带 | 编排者实测 | REL |
| `git push <target>` 只想推一个提交 | 会带上全部祖先；推前核对 `git log target..HEAD` | 编排者实测 | REL |
| gh / pub 网络失败 | gh 需代理 `HTTPS_PROXY=http://127.0.0.1:7897`；`pin_bundles.dart` 读 `HTTPS_PROXY` | 编排者实测 | REL |
| 文档宣称未构建的能力 | 不得声称 SRV3 / YouTube 字幕、`sub-filter-jsre`、Windows regex | `build.sh:106, 110`、`sub/sd_ass.c:106-108` | REL |

## Performance Traps

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|-----------------|
| 常驻 observe `sub-lines` | 大 ASS 播放时核心线程 CPU 飙升、`dart test` 超时 | 只做按需 getter | 数万事件 × 60 fps |
| libass 默认缓存上限 192 MiB vs 余量 ~2–5 MiB | 开重型 ASS 即超 250 | 先测地板，再按下表调 `sub-bitmap-max-size` / `sub-glyph-limit` | 任何字形密集 ASS |
| 双字幕双 renderer | 内存近似翻倍 | MEM 纳入双字幕场景；次轨用 `strip` 仍占独立 renderer | 两条 ASS 同时开 |
| 外挂 PGS / VobSub demuxer 缓存 | 大 `.sup` 文件整体读入 | 每个 demuxer 独立 `demuxer-max-bytes`（Player 默认 400 MiB，`demux/demux.c:2645-2646`）；MEM 单独记录；`sub-auto=no` 防意外加载 | .sup > 100 MB |
| 位图字幕解码缓存 | 每条 BGRA 包围盒 | 上限 MAX_QUEUE(4) × w×h×4：1080p 全幅 ≈ 4×8.3 MB，4K ≈ 4×33 MB（`sub/sd_lavc.c:38, 262`） | 4K PGS |
| 缩略图 worker 解码默认字幕轨 | 每个 worker 多一份整轨 preload + 内嵌字体 | `mpvPinnedWorkerOptions`（`packages/mpv_kit/lib/src/thumbnail/worker_options.dart:33-45`）未设 `sid=no`（CLAIMED：是否实际解码待 MEM 实测）；改动走 34-09 冻结纪律 | 文件带默认字幕轨时每个 worker |
| VO 迟到 + packer 整图拷贝（#18991 未含） | 字幕开启时每帧多一次打包图像拷贝 | backport（已合并提交） | 渲染落后时 |
| `\blur` / `sub-blur` 每次渲染分配模糊临时内存（0.17.5） | Working Set 抖动 | `SubtitleStyle.blur` 默认 0 并标注昂贵 | 卡拉 OK / 特效 ASS |

### 内存旋钮清单（供用户裁定；单位 / 默认值 VERIFIED，推断处已标注）

| 旋钮 | 单位 / 范围 | 默认 | 默认时实际值 | 可见副作用 | 备注 |
|------|-------------|------|--------------|------------|------|
| `sub-bitmap-max-size` | MB | 0 | libass 位图缓存 128 MiB + 合成缓存 64 MiB（`libass/ass_render.h:43-47`） | 调小 → 缓存驱逐 → 重栅格化 CPU 升高；极端值抖动 / 掉帧（`ass_cache.c:487-510` 的 cut 语义：只驱逐重算，**不丢字**） | 设 N 时 2N/3 位图 + N/3 合成（`ass_render_api.c:197-201`） |
| `sub-glyph-limit` | 字形数 | 0 | `GLYPH_CACHE_MAX` 10000 | 同上；CJK 大字符集更敏感 | — |
| `sub-ass-prune-delay` | 秒 | -1 | 关闭：整个 ASS track 常驻 | 反向播放 / 回退 seek 到已修剪事件渲染与 `sub-seek` 失效；`sub-lines` 缩水（CLAIMED） | 与 SUBS 导航冲突，需裁定 |
| `embeddedfonts` | bool | yes | MKV 内嵌字体全量进 libass，主 / 次轨各一份 | 关闭 → 引用这些字体的样式回退系统字体（字形变化） | — |
| `sub-font-provider` | auto / none / fontconfig | auto | 初始化系统字体 provider | `none` → 无系统字体 → 缺字 / 方块，除非 App 自带字体目录 | 不可约地板的主要嫌疑（UNVERIFIED） |
| `sub-blur` / `sub-gauss` / `\blur` | — | 0 | — | 0.17.5 每次渲染分配模糊临时内存 | 保持 0 |
| `sub-visibility` | bool | yes | 仍选择并解码 | 不是内存旋钮 | 释放须 `sid=no` |
| `demuxer-max-bytes` | bytes | Player 400MiB | 每个 demuxer 实例独立预算 | 调小影响视频回看缓存 | 只记录，不轻动 |
| 二级字幕 | — | — | 第二个完整 libass renderer | — | MEM 必含双字幕场景 |
| 位图字幕 | — | — | MAX_QUEUE 4 × BGRA 包围盒 | — | PGS 增量单独记录 |

## Security Mistakes

| Mistake | Risk | Prevention |
|---------|------|------------|
| `addSubtitle(url)` 接受任意字符串（`http://`、`file://` 均可） | 高：不可信输入可让 mpv 读取任意本地 / 远程资源，文本内容可经 `sub-text` 外泄 | API 文档标注「受信输入」；可选 scheme 白名单包装（`mp_is_url`，`misc/path_utils.c:286-300`） |
| `sub-auto`（默认 exact）与 `sub-file-paths` 让 mpv 主动读取 App 未传入的目录 | 中：播放不可信目录时，字幕解析器（FFmpeg demux / decoder、libass）处理攻击者数据 | SUBY 的 typed 启动配置暴露 `sub-auto=no`，文档警示；不在库内默认关闭（行为变更需用户裁定） |
| 字幕文件本身是攻击面（超大事件 / 字形、`\blur`） | 中：资源耗尽 | 文档说明；API 层不承诺上限 |
| libass 0.17.5 未含 master 的堆溢出 / 双重释放修复（0268dc38、587bec52、be773a5a） | 低–中：需特定输入；配方冻结不可修 | 记入已知限制，跟踪 libass 0.17.6 |
| 直接运行 issue 附件的复现脚本（如 `make-sup.py`） | 中：第三方代码 | 隔离目录 + `python -I`、先审查、不入库 |
| Mimosa 预提交扫描结论不完整（`scanner_enobufs`） | 低：误以为干净 | 兼容策略继续但不得宣称项目安全（编排者实测） |
| 越界触碰 PotPlayer 二进制 | 合规红线 | 仅读文本资源；禁止逆向（`D:\PotPlayer\License.txt:513`，继承） |

## UX Pitfalls

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| 暂停态调样式字幕消失（#19022） | 被当成播放器 bug | SUBI 验证后采用轻推或文档化 |
| 重载次字幕后主字幕被换（#16580） | 选择「自己变了」 | SUBT 包装恢复两条选择 |
| 二级位图字幕与主字幕重叠 | 无法阅读 | 对 `image` 轨设 secondary 时给出明确文档 / 警告 |
| `sub-pos` > 100 被裁切 | 字幕缺行 | clamp 到 100 或文档提示用 `sub-margin-y` |
| Windows 上 regex 过滤静默无效 | 用户以为已过滤 | typed 返回「不支持」，不静默 |
| `sub-speed` 方向反直觉 | FPS 换算越调越偏 | helper 用 fixture 定方向后文档化 |
| 外挂 PGS seek 后首条不显示（#18676） | 以为字幕坏了 | 文档化为已知限制 |
| `sub-step` / `sub-seek` 静默无操作 | 按钮没反应 | API 先检查有选中字幕轨与可用时间，否则返回明确结果 |

## "Looks Done But Isn't" Checklist

- [ ] **SubtitleStyle:** Often missing diff-only apply 与 HARD-first 顺序 — verify 暂停态 + 重叠 ASS 事件下改样式后所有可见行仍在
- [ ] **addSubtitle(select: false):** Often missing 新轨未选中且可按 `external-filename` 找回 — verify `subtitleTrack` 不变
- [ ] **dual subs:** Often missing 重复选择报错的处理 — verify 把主轨设为 secondary-sid 得到 typed 错误而非静默
- [ ] **sub-reload:** Often missing 两条选择的恢复 — verify 分别重载主 / 次轨后 `sid` 与 `secondary-sid` 不变
- [ ] **sub-lines:** Often missing 常驻 observe 与空轨读取 — verify 无 `observeProperty('sub-lines')`，空轨 / 未选中不读
- [ ] **sub-start / sub-end:** Often missing 不可用与 PTS 0 的区分 — verify 不可用时为 null 而非 `Duration.zero`
- [ ] **Windows filter:** Often missing 显式不支持 — verify regex 过滤器在 Windows 返回 unsupported，SDH 三平台可用
- [ ] **MEM:** Often missing 双指标 × 双场景 × pin 的 bundle — verify SRT 与 ASS 1080p 下 Working Set 与 Private Bytes 均 < 250 MiB，测量窗口内 `pause == false && core-idle == false`
- [ ] **PGS:** Often missing 增量记录 — verify 外挂 .sup 与内嵌 PGS 各一组数字
- [ ] **fonts:** Often missing 像素断言依赖系统字体 — verify 无 golden 依赖字幕字形；CI CJK 字体情况已实测
- [ ] **api_freeze:** Often missing 新成员登记 — verify `_baseline` 覆盖全部新公共成员，`dart test` 编译通过 `api_freeze_test.dart`
- [ ] **docs:** Often missing 诚实上限 — verify README / CHANGELOG 未声称 SRV3 / jsre / Windows regex
- [ ] **release:** Often missing 链路前检查 — verify PATCH-DRIFT OK、`pin_bundles --check` 绿、三包 `--dry-run` 过、downgrade 分析零错
- [ ] **worker:** Often missing 缩略图 worker 与字幕的交互 — verify 带默认字幕轨的文件下 worker 内存未被字幕抬高（或经裁定加 `sid=no`）
- [ ] **untrusted:** Often missing 受信输入说明 — verify `addSubtitle` 文档写明，`sub-auto` 风险已文档化

## Recovery Strategies

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| 已发布 pub 包带缺陷（如 sub-reload 包装错误） | HIGH | pub.dev 不可撤回：立即发 0.1.12 修补版 + CHANGELOG / README 勘误；版本号不可复用 |
| 新补丁导致 PATCH-DRIFT 红 | MEDIUM | 从 tag 用 GNU `patch -p1` 重放、按名序、清 .orig / .rej；不添加排除项 |
| 250 MiB 门不可达 | HIGH | 向用户呈「旋钮副作用表」裁定：降缓存 / 关 embeddedfonts / provider=none，或修订口径（不得静默放宽） |
| keep-open 污染测量窗口 | LOW | 重跑：`keep-open-pause=no` + 长片 + loop + 断言 pause / core-idle |
| #19022 在用户端命中 | MEDIUM | 热修：Dart 轻推（同位置 exact seek）发补丁版；长期等上游 #19054 合并后收敛 |
| 子代理配额耗尽（`[1310]`） | LOW | 编排者内联完成回退（编排者实测） |
| 挂起的 flutter test 进程 | LOW | 清理进程树、冻结证据后重跑（编排者实测） |

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| 重建字幕轨丢重叠事件（#19022 / #19050） | SUBI → SUBY | 暂停 + 重叠 ASS 切 override 后 `sub-lines` 不变短 |
| 250 MiB 余量与旋钮副作用 | MEM | 四场景双指标数字 + 用户裁定记录 |
| sub-lines 整轨成本 / 空轨 qsort（#19053） | SUBS → SUBI | 无常驻 observe；sanitizers job 无 dec_sub.c 报错 |
| sub-add / reload / rescan 选择副作用（#16580） | SUBT | 三条命令的选择恢复测试 |
| keep-open / 短片段 / 双 DLL / 字体差异 | ROUT → SUBT / SUBS / MEM | 测试助手强制 `keep-open-pause=no` 与 bundle PATH；属性断言无像素依赖 |
| 原生补丁路径与未合并 PR 裁定 | ROUT → SUBI → REL | 决策记录 + PATCH-DRIFT OK + UPSTREAM.md 更新 |
| api_freeze / 生成别名（CLEAN 不删） | CLEAN | `_baseline` 更新；别名仅 `@Deprecated` |
| 发布链与依赖下界 | REL | dry-run ×3、downgrade 分析、pin 新鲜度 |
| PGS seek（#18676 / #19009）与内存 | SUBI → MEM | 合成 PGS seek 观察；PGS 增量记录 |
| HDR 叠加色域（#18286） | SUBI | 一次强制 HDR 路径验证 + 文档 |
| libass 0.17.5 未含修复 | SUBI / MEM | `\blur` 抖动与 create/dispose 增长实测；已知限制条目 |
| 加载策略不可信路径 | SUBY | typed `sub-auto=no` + 安全文档 |
| 发布前「Looks Done」清单 | REL | 15 项逐条打勾 |

**阶段顺序建议（供 roadmapper）：** ROUT → SUBI → SUBT → SUBS → SUBY → CLEAN → MEM → REL。SUBI 必须先于 SUBT / SUBY：规避方案（选择恢复、轻推、diff 写入）取决于逐项验证结果；CLEAN 在 SUBT / SUBY 之后，避免对新代码做两轮简化；MEM 在 SUBY 之后，样式默认值固定后再定旋钮；REL 最后且不可逆链启动前要用户 go。

## 覆盖缺口（必须向下传递）

- libass + 字体 provider 初始化的内存地板从未测量——它决定 250 MiB 门是否可达（MEM 首要未知数）。
- `qsort(NULL, 0, …)`（`dec_sub.c:628/632`）在 glibc / UCRT / libSystem 上的实际行为未验证（编排者要求保持 UNVERIFIED）。
- 开放 PR #19054 / #19057 / #18911 对 v0.42.0 的可应用性只做了 hunk 上下文行号比对（一致），未实际 `patch -p1`（本任务不允许改树）。
- `keep-open-pause=no` 作为测试规避只有源码级依据，行为未实测。
- 「同位置 exact seek」对 #19022 的恢复只来自 issue 作者步骤（web/LOW），未在本 bundle 复现。
- CI hosted runner 的 CJK 字体情况未查；`vo=null` 下 `sub-text` 是否随 TICK 更新未验证。
- PGS 样本来源未定（issue 附件脚本未审查、未运行）。
- mpv#15172 在 0.42.0 + FFmpeg 8.1.3 上是否仍可复现未知（上游 2026-05 评论称可能已不可复现）。
- 缩略图 worker 是否实际解码字幕轨为源码推断（CLAIMED），未测。
- pub.dev 评分细则（描述 180 字符、downgrade 扣分）沿用编排者数字，本轮未核对 pub 评分文档。
- mpv#13381 的关闭方式：API 显示 2024-03-21 closed，与预研「2025-06」不一致；未读全部 16 条评论。
- `sub-lines` 在其它 sd driver（sd_sbr）下的 get_lines 行为未查；预研「look-ahead window」说法与 `sd_ass.c:1037-1065` 不符，以源码为准。
- Windows 上 mpv 对反斜杠 / Unicode 路径的处理（UTF-8 → UTF-16）未读 osdep 源码。
- libass master 65 提交中其它与内存相关的改动（cache 桶数等）未逐条评估。
- 子代理配额可能耗尽（编排者实测）：本文若缺少某节，由编排者内联补齐而不是重跑全部研究。

## Sources

- 本地 vendored 源码（一手，`D:\mpv_kit\native\mpv`，mpv 0.42.0）：`sub/dec_sub.c`、`sub/sd_ass.c`、`sub/sd_lavc.c`、`sub/filter_regex.c`、`player/command.c`、`player/loadfile.c`、`player/sub.c`、`player/playloop.c`、`options/options.c`、`misc/language.c`、`misc/path_utils.c`、`stream/stream_memory.c`、`stream/stream_file.c`、`demux/demux.c`、`DOCS/man/options.rst`、`DOCS/man/mpv.rst`
- libass 0.17.5 tag 源码（GitHub raw）：`libass/ass_render.h`、`ass_render_api.c`、`ass_cache.c`；`gh api repos/libass/libass/compare/0.17.5...master`（65 提交）、`repos/libass/libass/releases`、`issues/292`、`issues/816`
- gh API 一手 issue / PR（mpv-player/mpv，2026-12-27）：#19022、#19050、#19053、#19054、#19057、#16580、#18676、#18911、#15172、#18532、#18856、#18286、#13381、#18395、#18991、#18871、#18990、#19009、#19042、#19043、#14800、#15773、#9585、#18649
- 项目文件：`tools/check_patches.sh`、`native/patches/UPSTREAM.md`、`native/build/{build,deps,ffmpeg}.sh`、`.github/workflows/{native-verify,release}.yml`、`tools/{pin_bundles.dart,make_format_samples.sh}`、`packages/mpv_kit/lib/src/{player/{player,models}.dart,core/mpv.dart,generated/options.dart,thumbnail/worker_options.dart}`、`packages/mpv_kit/test/{api_freeze,api_surface}_test.dart`、`packages/mpv_kit_video/pubspec.yaml`、`packages/mpv_kit_libs/lib/src/bundles.dart`；git 提交 a2f7c0d（补丁 0009）、4f4e49d（补丁 0010）、8ad7b65（删除 0008–0010）
- 预研文档（继承）：`.planning/tmp/v0111-pre/community-subtitle-research.md`、`mpv-subtitle-source-map.md`、`potplayer-subtitle-inventory.md`；`.planning/PROJECT.md`（v0.1.11 节 + Constraints + Key Decisions）
- 编排者实测：keep-open 陷阱、双 DLL、无头 worker 解码线程、git push 祖先 / gh Latest / 代理、Mimosa 不完整结论、挂起 flutter test 进程、子代理配额、api_freeze mirrors、TDD RED 分类器；编排者实测·源码级 VERIFIED：`sd_ass.c:1031-1065`、`command.c:3582-3596`、`dec_sub.c:621-637`、`loadfile.c:831-835, 871-876`

---
*Pitfalls research for: 在 mpv_kit（mpv 0.42.0 / libass 0.17.5）上新增字幕 API（v0.1.11）*
*Researched: 2026-12-27*
