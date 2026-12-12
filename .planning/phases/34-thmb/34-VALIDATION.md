---
phase: "34"
slug: "thmb-playlist-thumbnails"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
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

> Task 列已由 planner 按计划集回填（2026-12-13，7 plans / 5 waves）；Status 列由执行回填（当前全部 pending）。下表来自 `34-RESEARCH.md` § Validation Architecture 的需求→测试映射（THMB-01..10，含 parity S13）。

| Req ID | Task（计划-任务映射） | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------------------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| THMB-01 | 34-01 T1-T3（S1-S12 spike 固化）；34-05 T2（S13 parity） | spike 命题闭环（S1-S13，含兼容包络 S10-S12 + parity S13）并固化为测试 | 真实 libmpv（合成源逐帧断言）+ parity 对照 | `cd packages/mpv_kit && dart test test/thumbnail_test.dart` | S1 尺寸 / S2 帧哈希 / S3-S4 stride+alpha / S5 引用隔离 / S6 w-h 互换 / S7 记录行 / S10 越界收敛 / S11 JPEG 魔数+零残留 / S12 损坏→null / S13 parity 六字段目验 | 本机 Windows + CI linux/windows 腿；macOS recorded-not-gated | ❌ Wave 0 | ⬜ pending |
| THMB-02 | 34-03 T1-T3（契约形状）；34-04 T1（端到端）；34-05 T1（门面） | 引擎输入→`MpvScreenshot` + 兼容门面字节，永不抛、typed 失败 | 真实 libmpv（负路径：audio-only/损坏/不存在） | 同上 | 成功帧断言 + 每类失败 `MpvThumbnailFailure.reason` + 零抛出包裹断言 + 门面 null 转换（D10 形状） | 本机 + CI | ❌ Wave 0 | ⬜ pending |
| THMB-03 | 34-04 T1/T2（尺寸断言）；34-07 T2（真机数值） | mpv 内 fit-in-box 缩放；预生成期间峰值/丢帧不升 | 真实 libmpv（尺寸）+ Windows 真机数值采样 | `dart test test/thumbnail_test.dart`（尺寸）+ 数值脚本 | 结果 w/h == fit-in-box；峰值/丢帧数值入验收（32 期数值门形态） | 尺寸=CI；数值=真机 | ❌ Wave 0（尺寸）/ 数值=实现后 | ⬜ pending |
| THMB-04 | 34-03 T2（缓存） | LRU 字节预算、在途去重、文件变化失效、键不含 id | 纯 Dart 单测（无 libmpv） | `dart test test/thumbnail_cache_test.dart` | 逐出序 / 去重单 Future / mtime 失效断言 | 本机 + CI | ❌ Wave 0 | ⬜ pending |
| THMB-05 | 34-03 T3（队列原语）；34-04 T2（真实冒烟） | 并发默认 1 可配、取消/超时、公平性带 | 纯 Dart（假 core）+ 真实并发冒烟 | `thumbnail_cache_test.dart`（队列原语）+ `thumbnail_test.dart`（冒烟） | 在途计数 ≤ 上限 / 取消后失败态 / 优先级带次序 | 本机 + CI | ❌ Wave 0 | ⬜ pending |
| THMB-06 | 34-03 T3（引擎原语）；34-04 T2（端到端）；34-06 T3（便捷层） | 整表预生成 + `{completed,total,failed}`；单条失败隔离 | 真实 libmpv（混合源表） | `dart test test/thumbnail_test.dart` | 进度流事件序列断言（cancelled 不计 completed）；失败隔离 | 本机 + CI 腿 | ❌ Wave 0 | ⬜ pending |
| THMB-07 | 34-06 T1-T3 | 便捷层 `ui.Image`/`ImageProvider`/widget；构造零副作用 | `flutter_test`（假引擎注入） | `flutter test test/thumbnail_video_test.dart` | 像素→`ui.Image` 尺寸 / provider 三态 / 构造零副作用 + `start()` 才订阅 | 本机 + CI 单元腿 | ❌ Wave 0 | ⬜ pending |
| THMB-08 | 34-04 T3 | 四路径后存活后台实例计数 = 0 | 真实 libmpv（成功/异常/超时取消/父级关闭） | `dart test test/thumbnail_test.dart` | 每路径「存活 core 计数 == 0」（引擎内部计数口） | 本机 + CI 腿 | ❌ Wave 0 | ⬜ pending |
| THMB-09 | 34-01 T1-T3（CI 固化载体）；34-04 T1-T3（引擎 CI 实测）；34-07 T1（example 接入 + 人工） | `screenshot-raw`(video+rgba)/`--start`/seek/`access-references=no` 三平台真实实测；PlaylistSection 接入 | 真实 libmpv CI + example 人工（验证分层逐字；零 integration 文件、native-verify.yml 零改动） | 同 THMB-01；example 面为本机人工验证（记录入 34-07-SUMMARY） | CI 腿绿 + example 人工验证记录（分层逐字） | CI linux/windows；example 本机 Windows + 人工 | ❌ Wave 0 | ⬜ pending |
| THMB-10 | 34-02 T1/T2 | `Player.screenshot()` 可选 `format` 只增 + bgr0 文档修正 | 既有真实 libmpv 测试扩展 + api_freeze | `dart test test/player_test.dart`（新 group）+ `dart test test/api_freeze_test.dart` | `rgba` 请求 → `format=='rgba'` 往返；api_freeze 绿（零 diff） | 本机 + CI | ⚠️ 文件存在，新 group = Wave 0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit/lib/src/thumbnail/`（engine/cache/models 三文件）— THMB-02/04/05 原语（先于测试可编译；barrel +export 行）→ **34-03**
- [ ] `packages/mpv_kit/test/thumbnail_test.dart` — spike S1-S13 固化 + THMB-02/06/08/09（真实 libmpv）→ **34-01 创建（spike 经 thumbnail_spike_test.dart 收敛）+ 34-04 / 34-05 扩展**
- [ ] `packages/mpv_kit/test/thumbnail_cache_test.dart` — THMB-04/05 纯 Dart 原语 → **34-03**
- [ ] `packages/mpv_kit_video/lib/src/thumbnail/`（门面/转换/provider/widget）+ `test/thumbnail_video_test.dart` — THMB-07 → **34-06**
- [ ] `packages/mpv_kit/test/player_test.dart` 新 group + `api_freeze_test.dart` `_baseline` 登记 — THMB-10 → **34-02**（api_freeze 预计零改动——零漂移论证；登记仅在需要 ForTesting 缝时只增）
- [ ] `example` PlaylistSection 接入 + integration/人工验证记录 — THMB-09 → **34-07**（planner 裁定：**不加 integration 文件、native-verify.yml 零改动**——example 验收 = 本机 Windows 人工，不经 mock；A6 对照的 whitelist 分支不触发，`.github` 保护面零触碰）
- [ ] 测试框架无需安装（现有 dart test / flutter test / integration_test 覆盖）

**Plan set（2026-12-13）:** 7 plans / 5 waves——34-01 spike+决策（w1）、34-02 THMB-10（w1）、34-03 纯 Dart 原语（w2）、34-04 真实引擎（w3）、34-06 便捷层（w3）、34-05 兼容门面+S13 parity（w4）、34-07 example+数值+保护面复验（w5）。决策定稿源 = `34-DECISIONS.md`（34-01 创建，D1-D11）。

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| S13 parity 对照（Windows Explorer 同处理器并排） | THMB-01 | Shell 缓存只在本机可取；产物目验字段（非黑/转正/比例/无伪影） | PowerShell `IShellItemImageFactory::GetThumbnail`（~256 档）取系统图 → 与引擎输出并排存 `evidence/parity-windows/`（local-only），逐字段记录 |
| Windows 真机数值采样（峰值/丢帧） | THMB-03 | 数值需真机采集（32 期惯例） | 32 期脚本形态：基准 vs 预生成窗口，数值入阶段验收记录 |
| example PlaylistSection 人工验证 | THMB-09 | 便捷层验证分层逐字：flutter test + 人工 | 本机 Windows 真播 + 记录入验收 |

---

## Nyquist 采样要点

- THMB-01 spike 最小信号 = 每命题**一个离散判据**（尺寸对/帧哈希对/stride 正/alpha 分布值/引用是否加载/w-h 是否互换/偏色数值/parity 字段）——全可 diff，不测时序概率。
- THMB-06 最小信号 = 进度流事件序列（`completed/total/failed` 三元组单调性），一条混合源表即可。
- THMB-08 最小信号 = 每路径一个整数（存活计数 == 0）。
- 数值验收（THMB-03）沿用 32 期「平台线程阻塞 µs」数值门形态：基准值 + 门限 + 单次采集纪律。
- parity（S13）最小信号 = 六字段布尔行——验收证据，非门禁红绿线（研究 §System-thumbnail parity 定位逐字）。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s（quick）
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
