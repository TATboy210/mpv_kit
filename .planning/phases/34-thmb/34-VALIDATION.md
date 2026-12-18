---
phase: "34"
slug: "thmb-playlist-thumbnails"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
# validate-phase §6 executed at 34-gates closeout (2026-12-18): sign-off conditions hold
# (all tasks automated-verify/Wave-0, sampling continuity, Wave-0 delivered, no watch flags,
# nyquist_compliant=true since f153502) → status validated + wave_0_complete true.
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-13"
---

# Phase 34 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `34-RESEARCH.md` § Validation Architecture（2026-12-13，含 `a7b9e56` parity 增补）。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `package:test` 1.32.0（`dart test`，VM，真实 libmpv——引擎侧 `thumbnail_test.dart`）；`flutter_test`（mpv_kit_video 便捷层，假引擎注入）；`integration_test`（example PlaylistSection，真实插件+真实播放，禁 mock）；Windows 真机数值采样脚本（峰值/丢帧，32 期惯例） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（`lifecycle` 默认 skip、`failure-injection` 正常跑——缩略图测试不落在这两个 tag，默认全跑）；`packages/mpv_kit_video/` 无 dart_test.yaml（默认全跑）；CI `MPV_KIT_REQUIRE_LIBMPV=1` 缺库硬失败（flutter-plugin.yml:95） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/thumbnail_test.dart`；`cd packages/mpv_kit && dart test test/thumbnail_cache_test.dart`；`cd packages/mpv_kit_video && flutter test test/thumbnail_video_test.dart` |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`；`cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`；`cd example && flutter test integration_test/<thmb 接入文件>.dart -d <target>`（本地）+ golden 本机门禁 |
| **Estimated runtime** | 引擎侧真实 libmpv 测试视合成源数量（33 先例 ~10-30 s）；纯 Dart 原语 ms 级；integration 单平台 < 2 min |

---

## Sampling Rate

- **Per task commit:** 改动文件的直接测试（上表 quick 命令）
- **Per wave merge:** 两包 `analyze --fatal-infos` + 全测试；golden 本机门禁（`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）——保护面零改动仍复验（裁定）
- **Phase gate:** 全套件绿 + golden 绿 + native-verify 一次全绿（attempt 1 不重跑）+ Windows 真机数值入验收 → `/gsd:verify-work`

---

## Per-Task Verification Map

> Task 列已由 planner 按计划集回填（2026-12-13，7 plans / 5 waves）；Status 列由执行回填（2026-12-13，34-07 收口回填——本机 Windows 单机证据；分支 `feat/mpv-master-upgrade` 的 Phase 34 提交尚未推送，**hosted CI 腿对 Phase 34 零运行**，表中 green 均指本机）。下表来自 `34-RESEARCH.md` § Validation Architecture 的需求→测试映射（THMB-01..10，含 parity S13）。

| Req ID | Task（计划-任务映射） | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------------------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| THMB-01 | 34-01 T1-T3（S1-S12 spike 固化）；34-05 T2（S13 parity） | spike 命题闭环（S1-S13，含兼容包络 S10-S12 + parity S13）并固化为测试 | 真实 libmpv（合成源逐帧断言）+ parity 对照 | `cd packages/mpv_kit && dart test test/thumbnail_test.dart` | S1 尺寸 / S2 帧哈希 / S3-S4 stride+alpha / S5 引用隔离 / S6 w-h 互换 / S7 记录行 / S10 越界收敛 / S11 JPEG 魔数+零残留 / S12 损坏→null / S13 parity 六字段目验 | 本机 Windows + CI linux/windows 腿；macOS recorded-not-gated | ✅ | ✅ green（本机 Windows：thumbnail_test 全组绿，34-07 全套件复现；S13 视频片 shell 侧 `shell-extract-fail 0x8004B200` 记录待用户裁定（34-05）；hosted CI 腿未跑——分支未推送） |
| THMB-02 | 34-03 T1-T3（契约形状）；34-04 T1（端到端）；34-05 T1（门面） | 引擎输入→`MpvScreenshot` + 兼容门面字节，永不抛、typed 失败 | 真实 libmpv（负路径：audio-only/损坏/不存在） | 同上 | 成功帧断言 + 每类失败 `MpvThumbnailFailure.reason` + 零抛出包裹断言 + 门面 null 转换（D10 形状） | 本机 + CI | ✅ | ✅ green |
| THMB-03 | 34-04 T1/T2（尺寸断言）；34-07 T2（真机数值） | mpv 内 fit-in-box 缩放；预生成期间峰值/丢帧不升 | 真实 libmpv（尺寸）+ Windows 真机数值采样 | `dart test test/thumbnail_test.dart`（尺寸）+ 数值脚本 | 结果 w/h == fit-in-box；峰值/丢帧数值入验收（32 期数值门形态） | 尺寸=CI；数值=真机 | ✅ | ✅ green（尺寸断言 green；数值验收经 34-08/D2-R1 修复后单次重采 **PASS**——增量 324,915,200 B < 修订预算 413,138,944 B，见 Numeric Acceptance 附录 Post-fix 小节；2026-12-13 FAIL 记录保留为历史） |
| THMB-04 | 34-03 T2（缓存） | LRU 字节预算、在途去重、文件变化失效、键不含 id | 纯 Dart 单测（无 libmpv） | `dart test test/thumbnail_cache_test.dart` | 逐出序 / 去重单 Future / mtime 失效断言 | 本机 + CI | ✅ | ✅ green |
| THMB-05 | 34-03 T3（队列原语）；34-04 T2（真实冒烟） | 并发默认 1 可配、取消/超时、公平性带 | 纯 Dart（假 core）+ 真实并发冒烟 | `thumbnail_cache_test.dart`（队列原语）+ `thumbnail_test.dart`（冒烟） | 在途计数 ≤ 上限 / 取消后失败态 / 优先级带次序 | 本机 + CI | ✅ | ✅ green |
| THMB-06 | 34-03 T3（引擎原语）；34-04 T2（端到端）；34-06 T3（便捷层） | 整表预生成 + `{completed,total,failed}`；单条失败隔离 | 真实 libmpv（混合源表） | `dart test test/thumbnail_test.dart` | 进度流事件序列断言（cancelled 不计 completed）；失败隔离 | 本机 + CI 腿 | ✅ | ✅ green |
| THMB-07 | 34-06 T1-T3 | 便捷层 `ui.Image`/`ImageProvider`/widget；构造零副作用 | `flutter_test`（假引擎注入） | `flutter test test/thumbnail_video_test.dart` | 像素→`ui.Image` 尺寸 / provider 三态 / 构造零副作用 + `start()` 才订阅 | 本机 + CI 单元腿 | ✅ | ✅ green（mpv_kit_video 105 tests，34-07 G3 单跑复现） |
| THMB-08 | 34-04 T3 | 四路径后存活后台实例计数 = 0 | 真实 libmpv（成功/异常/超时取消/父级关闭） | `dart test test/thumbnail_test.dart` | 每路径「存活 core 计数 == 0」（引擎内部计数口） | 本机 + CI 腿 | ✅ | ✅ green |
| THMB-09 | 34-01 T1-T3（CI 固化载体）；34-04 T1-T3（引擎 CI 实测）；34-07 T1（example 接入 + 人工） | `screenshot-raw`(video+rgba)/`--start`/seek/`access-references=no` 三平台真实实测；PlaylistSection 接入 | 真实 libmpv CI + example 人工（验证分层逐字；零 integration 文件、native-verify.yml 零改动） | 同 THMB-01；example 面为本机人工验证（记录入 34-07-SUMMARY） | CI 腿绿 + example 人工验证记录（分层逐字） | CI linux/windows；example 本机 Windows + 人工 | ✅ | ✅ green（example 本机面：代理仪器化核验 run4 五行全过，见 34-07-SUMMARY；**用户亲验待办**）；CI 腿：分支未推送，hosted 无 Phase 34 运行 |
| THMB-10 | 34-02 T1/T2 | `Player.screenshot()` 可选 `format` 只增 + bgr0 文档修正 | 既有真实 libmpv 测试扩展 + api_freeze | `dart test test/player_test.dart`（新 group）+ `dart test test/api_freeze_test.dart` | `rgba` 请求 → `format=='rgba'` 往返；api_freeze 绿（零 diff） | 本机 + CI | ✅ | ✅ green（api_freeze 零漂移，34-07 G4 单跑复现） |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

**34-07 回填汇总（2026-12-13，34-08 更新 2026-12-17）：** THMB-03 曾 ❌ red（数值验收 FAIL，停下汇报）；**34-08 按 D2-R1 修复后单次重采 PASS——Phase 34 需求面本机 10/10 green**。mpv_kit 全套件唯一失败 `dispose_probe_test.dart` 为 WINDOWS #16 既有基线（34-02 起逐计划复现，本阶段未触碰该文件）。

---

## Wave 0 Requirements

- [x] `packages/mpv_kit/lib/src/thumbnail/`（engine/cache/models 三文件）— THMB-02/04/05 原语 → **34-03**（已交付：thumbnail_engine.dart / thumbnail_cache.dart / thumbnail_models.dart）
- [x] `packages/mpv_kit/test/thumbnail_test.dart` — spike S1-S13 固化 + THMB-02/06/08/09（真实 libmpv）→ **34-01 创建 + 34-04 / 34-05 扩展**（34-07 全套件复现全绿）
- [x] `packages/mpv_kit/test/thumbnail_cache_test.dart` — THMB-04/05 纯 Dart 原语 → **34-03**
- [x] `packages/mpv_kit_video/lib/src/thumbnail/`（门面/转换/provider/widget）+ `test/thumbnail_video_test.dart` — THMB-07 → **34-06**（105 tests）
- [x] `packages/mpv_kit/test/player_test.dart` 新 group + `api_freeze_test.dart` — THMB-10 → **34-02**（api_freeze 零改动——零漂移论证成立，34-07 G4 复现零漂移）
- [x] example PlaylistSection 接入 + 人工验证记录 — THMB-09 → **34-07**（planner 裁定：**不加 integration 文件、native-verify.yml 零改动**——example 验收 = 本机 Windows 人工，不经 mock；A6 对照的 whitelist 分支不触发，`.github` 保护面零触碰）——接入提交 `371a902`；人工面为代理仪器化核验（34-07-SUMMARY），用户亲验待办
- [x] 测试框架无需安装（现有 dart test / flutter test / integration_test 覆盖）

**Plan set（2026-12-13）:** 7 plans / 5 waves——34-01 spike+决策（w1）、34-02 THMB-10（w1）、34-03 纯 Dart 原语（w2）、34-04 真实引擎（w3）、34-06 便捷层（w3）、34-05 兼容门面+S13 parity（w4）、34-07 example+数值+保护面复验（w5）。决策定稿源 = `34-DECISIONS.md`（34-01 创建，D1-D11）。

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions | 状态（2026-12-13 回填） |
|----------|-------------|------------|-------------------|----------------------|
| S13 parity 对照（Windows Explorer 同处理器并排） | THMB-01 | Shell 缓存只在本机可取;产物目验字段（非黑/转正/比例/无伪影） | PowerShell `IShellItemImageFactory::GetThumbnail`（~256 档）取系统图 → 与引擎输出并排存 `evidence/parity-windows/`（local-only），逐字段记录 | **已执行并收口（2026-12-18）**：视频片 shell 侧失败码定性为官方 **`WTS_E_FAILEDEXTRACTION`**（0x8004B200）——Windows Shell 提取器已知脆弱类（下游弃用 Shell 通路的同一码），引擎直接解码不受影响、图像片双侧全过；按用户裁定「记录不门禁」收口（34-DECISIONS §C + deferred-items S13 节）；Linux/macOS parity = `pending(hosted)`，记录不门禁 |
| Windows 真机数值采样（峰值/丢帧） | THMB-03 | 数值需真机采集（32 期惯例） | 32 期脚本形态：基准 vs 预生成窗口，数值入阶段验收记录 | **已执行，判定 FAIL**（34-07 Task 2，单次采集）——见下方 Numeric Acceptance 附录；D2 未确认，待用户裁定 |
| example PlaylistSection 人工验证 | THMB-09 | 便捷层验证分层逐字：flutter test + 人工 | 本机 Windows 真播 + 记录入验收 | **代理仪器化核验通过**（34-07 Task 1 run4：16/16 出图、失败行显因不崩、进度 16/16、主播放配对连续性；证据见 34-07-SUMMARY）；**用户亲验待办**（步骤见 34-07-SUMMARY 人工验证指引） |

---

## Nyquist 采样要点

- THMB-01 spike 最小信号 = 每命题**一个离散判据**（尺寸对/帧哈希对/stride 正/alpha 分布值/引用是否加载/w-h 是否互换/偏色数值/parity 字段）——全可 diff，不测时序概率。
- THMB-06 最小信号 = 进度流事件序列（`completed/total/failed` 三元组单调性），一条混合源表即可。
- THMB-08 最小信号 = 每路径一个整数（存活计数 == 0）。
- 数值验收（THMB-03）沿用 32 期「平台线程阻塞 µs」数值门形态：基准值 + 门限 + 单次采集纪律。
- parity（S13）最小信号 = 六字段布尔行——验收证据，非门禁红绿线（研究 §System-thumbnail parity 定位逐字）。

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 60s（quick）
- [x] `nyquist_compliant: true` set in frontmatter

> 勾选由 Nyquist 审计（2026-12-17，34-NYQUIST.md）按实质核验执行——六项逐项核对结论见下方「Nyquist Audit Record」；`status:` 仍为 `draft`（validate-phase 专用，审计不触碰）。

**Approval:** pending —— Phase 34 本地面：**10/10 green**（THMB-03 经 34-08/D2-R1 修复后单次重采 PASS，2026-12-17）；`status` 保持 `draft`，`nyquist_compliant` 由 validate-phase 判定，本回填不改写。

---

## Numeric Acceptance (THMB-03)

> 34-07 Task 2（2026-12-13，本机 Windows 单次采集）。32 期数值门形态：门限写明计算来源、baseline / pregenerate 两窗口在同一次驱动运行中成对采集、单次采集不重跑择优。
>
> **结论：FAIL —— 停下汇报（Showstopper 候选形态），交用户裁定。** 本计划按规则不改 `packages/`、不自行调参重测；下文「疑似原因」阶梯只做归因，**不是验收数值**。

### 环境

| 项 | 值 |
|----|----|
| 机器 | Windows 11 家庭版 build 26300；AMD Ryzen 7 7435HS（16 逻辑处理器）；31.7 GiB RAM；NVIDIA RTX 4060 Laptop GPU |
| 工具链 | Dart SDK 3.14.2；Flutter 3.50.2 stable |
| libmpv | 随包构建 `mpv v0.41.0-689-g9e06c3248` |
| 媒体表 | 16 条：12× 640×360 HEVC（4 s）+ 4× 3840×2160 HEVC Main10（10 s），`route_samples` 副本（`.planning/tmp/thmb-03/media/p01..p16.mp4`，本地不提交） |
| 引擎 | `ThumbnailEngine` 默认工厂（`maxConcurrent` 默认 1）；请求形状 = 无 box（与门面 `EntriesAdded` 后台预生成同形） |
| 主播放 | `Mpv.create(vo=null, ao=null, null-fps=60, loop-playlist=inf, pause=no, hwdec=auto-copy)`，16 条表循环 |
| 采样 | 外部 PowerShell 流，250 ms 节拍，进程级 `WorkingSet64` |

### 门限与计算来源

| 门限 | 值 | 来源 |
|------|----|------|
| 增量预算 | 111,149,056 B（106 MiB） | `34-DECISIONS.md` §A D2 行：`cache-lru-budget-bytes=67108864` + `demuxer-max-bytes=33554432` + `demuxer-max-back-bytes=10485760` |
| 绝对 Working Set 门 | 250,000,000 B（SI 读法；二进制读法 262,144,000 B 同时报出） | `34-RESEARCH.md`（「每个 headless core 的线程组与内存直接顶在 Working Set < 250 MB 硬门禁上」） |
| 丢帧门 | pregen 窗口丢帧率 ≤ baseline 窗口丢帧率 | 预生成窗口丢帧计数不升（两窗口同一解码循环） |

### 成对数值（单次采集，`.planning/tmp/thmb-03/numeric.log`，sha256 `0fa97fea…6323`）

| 窗口 | Working Set 起点 | Working Set 峰值 | 解码丢帧 | VO 丢帧 | 窗口时长 | 备注 |
|------|-----------------|-----------------|---------|--------|---------|------|
| baseline | 321,536,000 | 342,593,536 | 0 | 0 | 20.0 s | 16 条表循环播放，无缩略图引擎 |
| pregenerate | 340,328,448 | **1,159,331,840** | 0 | 0 | 4.222 s | 16/16 完成，失败 0 |

| 判定项 | 实测 | 门限 | 结果 |
|--------|------|------|------|
| 增量（pregen 峰值 − baseline 峰值） | **816,738,304 B（779.0 MiB）** | ≤ 111,149,056 B | ❌ 超预算 7.35× |
| 绝对峰值（pregen） | 1,159,331,840 B | < 250,000,000 B（SI）/ < 262,144,000 B（二进制） | ❌ 4.64× / 4.42× |
| 丢帧率 | baseline 0.0/s，pregen 0.0/s | pregen ≤ baseline | ✅ |

**判定：`verdict: fail`。**

**作废采集披露：** 首次运行（`.planning/tmp/thmb-03/numeric-run1-hwdec-no-discarded.log`）驱动把主播放误设为 `hwdec=no`，baseline 单独即 288,784,384 B（缩略图尚未贡献即越绝对门）；该次按驱动形态错误作废并保留原日志——baseline 峰值 288,784,384、pregen 峰值 1,117,741,056、增量 828,956,672，量级与正式采集一致。正式数值 = 修正后的单次采集，无重跑择优。

### 疑似原因（假说阶梯——诊断证据，非验收数值）

每个梯级一个独立进程（进程内 Working Set 只增不清，梯级不可共用进程），一梯级只隔离一个假说；除特别注明外媒体 = 12× 360p + 4× 4K，原始行在 `.planning/tmp/thmb-03/ladder/*.log`（本地不提交）。

| 假说 | 梯级 | 形态 | 观测 | 结论 |
|------|------|------|------|------|
| 基线 | r0-sd | 真实引擎，box=null，仅 12× 360p | 12 次抓取峰值停在 292,036,608 B；回合中位 119 ms | 360p 抓取不抬 Working Set |
| H4 主播放 | r0-uhd / r5-uhd | 进程内**无主播放**，仅 worker | 首个 4K 回合即 1,028,898,816 B（引擎）/ 1,006,862,336 B（复刻） | **否定**：增量属于 worker |
| H2 全分辨率截图 | r0-all vs r1-all | 截图 3840×2160（33,177,600 B/张）vs `vf=scale` 到 320×180（230,400 B/张） | 4K 行峰值 1,041,158,144…1,131,163,648 vs 1,015,746,560…1,040,715,776 | **否定**：缩小截图不改变量级 |
| HA 多源滞留累加 | r0-all 逐行 | 4 个不同 4K 源 | 行峰值 1,041,158,144 → 1,074,470,912 → 1,096,335,360 → 1,131,163,648（后 3 源合计再涨 ~90 MB） | **否定**：不是逐源累加，是「一个 4K 源的解码工作集」 |
| 复刻保真 | r5 | 复刻回合 vs 真实引擎，选项逐字相同 | 4K 首峰 1,006,862,336（引擎 1,041,158,144）；360p 中位 97 ms（引擎 105 ms） | 复刻可用于线程谱梯级 |
| **H1 帧线程数** | r6 / r7 / r2 / r3 | 复刻 + `vd-lavc-threads=4 / 2 / 1 / 1+box` | 见下表 | **确认** |

| `vd-lavc-threads` | 首个 4K 回合峰值（worker-only 进程） | 相对 360p 平台（~282–296 MB）的增量 | 4K 回合中位耗时 | 360p 回合中位耗时 |
|---|---|---|---|---|
| 默认（0 → 本机 16） | 1,006,862,336（复刻）/ 1,041,158,144（引擎） | ≈ +711 ~ +745 MB | 1045.5 ms（复刻）/ 1157.5 ms（引擎） | 97 ms / 105 ms |
| 4 | 594,862,080 | ≈ +299 ~ +313 MB | 1055 ms | 未采 |
| **2** | 514,699,264 | ≈ +219 ~ +233 MB | 1226.5 ms | 未采 |
| 1 | 523,653,120（整表；该行实测前值 281,636,864 → **+242,016,256 B = 230.8 MiB**） | ≈ +229 ~ +242 MB | 1833 ms（整表）/ 1987 ms（4×4K） | 79.5 ~ 85 ms |

阶梯局限：驱动的进程起点样本缺失（`ws_start=0`），未单独测「加载 libmpv 前的进程地板」，归因区间以各进程自身的 360p 平台为基线，属近似值。`r4`（复刻 + box）未运行，H2 由真实引擎的 r0/r1 对比判定。

### 归因结论

1. **增量主体 = worker 对 4K HEVC Main10 的软件解码工作集**，不是缓存、不是截图尺寸、不是主播放。
2. **根因（已对源码）：** worker 钉住 `hwdec=no` 且未设 `vd-lavc-threads` → mpv 默认 `threads=0` → `av_cpu_count()+1`、上限 16（`native/mpv/common/av_common.c:205-223` `mp_set_avcodec_threads`；选项声明 `native/mpv/video/decode/vd_lavc.c:118`；应用点 `vd_lavc.c:816`）。本机 16 逻辑处理器 → 16 帧线程；4K Main10（p010）单帧 3840×2160×3 B = 24,883,200 B，线程内在途帧 + 参考帧缓存 ≈ +710 ~ +745 MB。
3. **研究前提修正：** `34-RESEARCH.md` 预判「全分辨率 4K 帧 ≈150-190 MiB 击穿 250 MB 门禁」并以 `vf=scale`（帧离开 mpv 前缩小）为对策——实测缩图不改变量级，真正的驱动项是**解码工作集**，缩图对策对此无效。

### D2 回填结论：未确认（待用户裁定）

- D2 行原文「250 MB Working Set 门禁由 34-07 数值验收回填定稿」——本次验收 **FAIL**，D2 不能按原值定稿；本计划**未**向 `34-DECISIONS.md` 追加修订行。
- 需要用户裁定的两项事实：
  1. **D2 预算模型缺解码项。** 106 MiB 只含 LRU + demuxer；解码工作集随「分辨率 × 位深 ×（帧线程数 + 参考帧数）」缩放。即使线程上限 = 1，一行 4K Main10 仍 +242,016,256 B（预算的 2.18×）——**单靠线程上限无法把 4K Main10 压回 106 MiB**。
  2. **绝对 250 MB 读法在进程级不可达。** worker-only 进程只跑 360p 时峰值已达 292–296 MB（零 4K 内容）；研究原文的主语是「每个 headless core 的线程组与内存」，即单核可归因量，而非宿主进程整体 Working Set。
- 修复需要改 `packages/`（在 `MpvWorkerFetchAdapter._workerOptions` 钉入 `vd-lavc-threads`）——超出 34-07「只动 example 与 .planning 文档」的范围，需用户裁定后另立修复计划；修复后验收对须**单次重采**。

### 真实应用交叉核对（与 THMB-09 example 人工验证同批采集，非 THMB-03 验收数值；2026-12-13，修复前）

真实插件 example（vulkan gpu-next，主播放 4K 硬解循环）：停驻 619,520,000 B → 按需出图窗口峰值 1,411,039,232 B（+791,519,232 B）→ 整表预生成窗口峰值 1,507,520,512 B（+888,000,512 B）→ 关闭缩略图后 684,666,880 B。与阶梯的默认线程 4K 软解增量同量级。（修复后的对照见下方 Post-fix 小节：+296,079,360 B。）

### Post-fix re-collection (D2-R1, plan 34-08) — 2026-12-17，单次采集，verdict **PASS**

> 34-08 按用户委托（逐字「只要能够全面高效的解决即可，你推荐哪个」→ 方案A）执行：worker 钉 `vd-lavc-threads=2`（裁定 `af06265` → RED `4136a06` → GREEN `8595eff`），D2-R1 修订预算 = 固定项 111,149,056 B + 解码项 301,989,888 B（288 MiB，锚点 = threads=1 最坏实测单行增量 242,016,256 B + ~25% 余量）= **413,138,944 B**；绝对进程门改按单核可归因读法（context-only）。原 2026-12-13 FAIL 记录保留为历史（上方原表）。

成对数值（`.planning/tmp/thmb-03/numeric-run2-postfix-d2r1.log`，sha256 `5794ae8d…d8add`）：

| 窗口 | Working Set 峰值 | 解码丢帧 | VO 丢帧 | 窗口时长 | 备注 |
|------|-----------------|---------|--------|---------|------|
| baseline | 333,086,720 | 0 | 0 | 20.0 s | 同一 16 条表循环 |
| pregenerate | **658,001,920** | 0 | 0 | 3.288 s | 16/16 完成，失败 0 |

| 判定项 | 实测 | 门限 | 结果 |
|--------|------|------|------|
| 增量 | **324,915,200 B（309.9 MiB）** | ≤ 413,138,944 B（D2-R1） | ✅ 占预算 78.6% |
| 丢帧率 | 0.0/s ≤ 0.0/s | pregen ≤ baseline | ✅ |
| 进程峰值（context-only） | 658,001,920 B | （SI/binary 值仅报告不判定） | — |

**修复前后对比：** 增量 816,738,304 → 324,915,200 B（**−60.2%**）；进程峰值 1,159,331,840 → 658,001,920 B（−43.2%）。预测吻合：阶梯给出的 threads=2 分解（解码 ≈+230 MB + LRU ≤64 MiB + demuxer ≤42 MiB ≈ 336 MiB）与实测 310 MiB 同量级。单核门读法：解码项 ≈230 MB < 250 MB ✓，D2 缓冲项（LRU + demuxer）是另一本已单独预算的账。

**example 真机复跑（run5，同仪器一次运行，EXIT=0 五行全过）：** 按需出图窗口 Working Set 增量 **+296,079,360 B（+282 MiB）**，对比修复前 run4 的 +791,519,232 B（**−63%**）；fetch 窗口 9,946 → 4,625 ms（threads=2 对 360p 无惩罚甚至更快，符合阶梯）；预生成 16/16（sweep 3,836 ms，采样行 7→16，sweep_finished true）；liveness 全窗口零停滞、零丢帧；teardown 干净。证据：`t1-run5-postfix.log`（`00:46 +1: All tests passed!`，sha256 `c3f7c7fc…da7fd`）、`human-verify-run5-postfix.log`（sha256 `a551bf82…1b6f`——注意仪器为追加写，前 12 行是 run4 批次，run5 批次为后 12 行）、截图 `shots/t1-*-run5.png`；冻结清单 `evidence-freeze.sha256`。

**单次采集声明：** 本小节数值为修复后的一次性采集（驱动门限注释引用 D2-R1 行），无重跑择优；收集后驱动副本已移出 `packages/mpv_kit/tool/`。

---

## Nyquist Audit Record (Phase 34)

> 审计执行：Nyquist auditor（独立门禁代理），2026-12-17，仓库 HEAD `ec61176`，分支 `feat/mpv-master-upgrade`。审计报告全文 = `34-NYQUIST.md`（同目录）。

**日期：** 2026-12-17
**结论：** Per-Task Map THMB-01..10 逐行核对通过，frontmatter `nyquist_compliant` 翻转为 `true`（本审计裁定），`status:` 保持 `draft`。

### 范围限定声明（必读）

**本判定全部为本机 Windows 单机证据。** Phase 34 提交（42 commits）尚未推送——`origin/feat/mpv-master-upgrade` 仍在 `fe8b0c0`，**hosted CI 腿对 Phase 34 零运行**。表中/本节的 green 均指本机；hosted 腿（THMB-01/09 的 CI linux/windows 跑法、S13 Linux/macOS parity）与用户亲验（THMB-09 example 面）维持 **pending**，不因本判定消除。审计未重跑完整门禁（2026-12-17 23:13–23:22 单跑证据 `gates-3408/` 在场且只读引用）；未改任何产品文件、golden 产物、`.github`。

### 逐行核对结论（十行各一）

| Req | 判据形态 | 核对结论 |
|-----|---------|---------|
| THMB-01 | 尺寸/哈希/stride/alpha/魔数/零残留/parity 六字段——全离散，无时序概率 | **过**——S1-S13 各命题一个离散判据，`thumbnail_test.dart` 组名与 34-01-SUMMARY 逐条对应（160x90、alpha 230400/230400@0xFF、stride 2560/1472/2560、S11 FF D8/D9+零残留、S12 typed→null）；S13 shell 视频面 `0x8004B200` 机面待用户裁定的诚实标注保留 |
| THMB-02 | 每失败类一个 typed reason + 零抛出断言 | **过**——engine-real 组六负路径（audioOnly/noVideoTrack/corruptOrDrm×2/networkStream/dispatch-net）+ 门面 null 转换，34-04 SUMMARY 门禁行在场 |
| THMB-03 | fit-in-box 尺寸断言 + 成对 Working Set 整数（峰值/增量/丢帧计数） | **过**——Post-fix 附录数值与原始日志 `numeric-run2-postfix-d2r1.log`（sha256 复算一致 `5794ae8d…d8add`）逐值吻合：增量 324,915,200 < 413,138,944（D2-R1）、丢帧 0/0、EXIT=0；2026-12-13 FAIL 历史保留 |
| THMB-04 | LRU 逐出序/去重单 Future/mtime 失效——纯 Dart | **过**——审计现场复跑 `dart test test/thumbnail_cache_test.dart`：**33/33 All tests passed**（约 1 s） |
| THMB-05 | 在途计数 ≤ 上限 / 取消失败态 / 优先级带——整数计数 | **过**——cache 原语 + 真实 maxConcurrent=2 冒烟（in-flight peak ≤ 2）双腿在场 |
| THMB-06 | 进度三元组单调性（completed/total/failed）整数断言 | **过**——真实 triple（1,3,2）+ cancelled 不计 completed 两组断言在场（34-04 Task 2，31/31 green 门禁行） |
| THMB-07 | 像素→ui.Image 尺寸 / provider 三态 / 构造零副作用 | **过**——审计现场复跑 `flutter test test/thumbnail_video_test.dart`：**13/13 All tests passed**；包级 105 由 34-08 G3b rc=0 单跑覆盖 |
| THMB-08 | 每路径存活 core 计数 == 0（整数） | **过**——五条 dispose 路径测试（成功/typed 失败/超时/父级关闭/idle 回收）全部断言 zero-survivor，34-04 Task 3 36/36 门禁行在场 |
| THMB-09 | CI 腿绿 + example 五行仪器化记录（整数计数+文本判据） | **过（带两项 pending）**——run5 THMB-VERIFY 行逐值核对（ready 16/16、failure-row typed 文本、pregen 16/16、liveness paired pass、teardown 干净、verdict rows true×5、ws_delta +296,079,360）；**用户亲验待办 + hosted CI 零运行两项标注均保留** |
| THMB-10 | `format=='rgba'` 往返 + api_freeze 零 diff | **过**——`player_test.dart` `screenshot format (THMB-10)` 组在场；api_freeze G4 rc=0（零漂移） |

**抽查落点（五行到 SUMMARY 原文）：** THMB-01→34-01-SUMMARY「Gate results + Spike conclusions」（数值逐条在场）；THMB-03→34-08-SUMMARY「Verification + 门禁节」+ VALIDATION Post-fix 附录（原始日志 sha256 复算一致）；THMB-06→34-04-SUMMARY「Task 2 + 偏差 #4（1/3/2 truthful triple）」；THMB-08→34-04-SUMMARY「Task 3 + provides 节（thmb-dispose-1 ×5）」；THMB-09→34-07-SUMMARY「Task 1 五行表 + run4/run5 证据链」+ run5 原始 log 行。**五行全部落点成功。**

### Manual-Only 三行核对

1. **S13 parity：** 回填完整（34-05 执行 + 34-07 逐字段复现）；「图像片六字段双侧过 / 视频片 shell 侧 n/a / 机面待用户裁定 / Linux+macOS `pending(hosted)`」诚实标注保留。✅
2. **THMB-03 数值采样：** 回填完整且审计轨迹单调——2026-12-13 FAIL 判定原文保留（本行状态格仍指 FAIL，为 34-07 时点记录；后续 D2-R1 裁定与 Post-fix PASS 见上方附录，Append-only 纪律未破坏）。✅
3. **example 人工验证：** 「代理仪器化核验 ≠ 用户亲验」诚实标注保留（run4/run5 均为仪器化运行，用户亲验步骤指引在场）。✅

### 审计复核命令输出摘要（本次现场执行，仅两项快跑）

| 命令 | 输出 |
|------|------|
| `cd packages/mpv_kit && dart test test/thumbnail_cache_test.dart` | `00:00 +33: All tests passed!` |
| `cd packages/mpv_kit_video && flutter test test/thumbnail_video_test.dart` | `00:00 +13: All tests passed!` |
| `sha256sum numeric-run2-postfix-d2r1.log t1-run5-postfix.log` | `5794ae8d…d8add` / `c3f7c7fc…da7fd`——与 VALIDATION 记录一致 |
| `grep -c "DECISION D2-R1" 34-DECISIONS.md` | 1 |
| `grep "vd-lavc-threads" thumbnail_engine.dart` | 767 行钉入 `'vd-lavc-threads': '2'` |
| `tail gates-3408/gate-summary.txt` + G2b 日志 | G1a/G1b/G2a/G3a/G3b/G4/G5/G6a/G6b 全 rc=0；G2b rc=1 唯一失败 = `dispose_probe_test.dart`（WINDOWS #16 既有基线，与本阶段无关） |
| `git log origin/… -1` / `git rev-list --count origin/…..HEAD` | `fe8b0c0` / 42（Phase 34 全部未推送，hosted 零运行——范围限定依据） |

### 缺口清单

无新增覆盖缺口。既有 pending 项（非本审计新增、不因本判定消除）：
1. **hosted CI 腿**（THMB-01/09 的 linux/windows CI 跑法）——分支未推送，推送走阶段推送门。
2. **THMB-09 用户亲验**——代理仪器化核验不替代用户亲验，步骤指引见 34-07-SUMMARY。
3. **S13 Linux/macOS parity**——`pending(hosted)`，记录不门禁。
4. **dispose_probe_test WINDOWS #16**——既有基线（deferred-items.md），非 Phase 34 引入。

