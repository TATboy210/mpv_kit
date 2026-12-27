---
phase: 34-thmb
verified: 2026-12-18T06:36:18Z
status: passed
score: 10/10 must-haves verified (8 first-hand, 2 evidence-verified)
behavior_unverified: 0
overrides_applied: 3
overrides:
  - must_have: "hosted CI 维度（THMB-09 三平台 CI 腿 / hosted integration shard）"
    reason: "run 50104281282（attempt 1）：WINDOWS #15 关闭（windows 双腿首次全绿）；linux apt 403 = 外部 Microsoft CDN 瞬态（社区防护已加）；macos-15-intel = Homebrew x86_64 Tier 3 结构性弃用（record-only）；macos-15 path-3 测试翻转已修（Duration.zero）；验证缓解的新授权周期 50240731125 在飞；integration shard 待 linux 绿的派发，重派发属新周期"
    accepted_by: "user（RULING 2026-12-18 逐字「解决当前问题清单里的问题，看看社区里有没有人反馈相关问题，看看社区有没有提出解决问题的方法」→ 34-DECISIONS §C (a)/(c)；过夜窗口条款照旧）"
    accepted_at: "2026-12-18T06:40:00Z"
  - must_have: "THMB-09 example 用户亲验（人工面）"
    reason: "计划接受的代理仪器化核验已两轮五行全过（run4/run5：16/16 出图、typed 失败行、进度 16/16、配对 liveness 零停滞零丢帧、teardown 干净）+ verifier 第一手 real-plugin integration renderErrors:0；用户亲验保留为非阻塞个人项（步骤在 34-07-SUMMARY）"
    accepted_by: "user（同上 RULING (a)——批准按晨报建议清单收口，亲验列非阻塞）"
    accepted_at: "2026-12-18T06:40:00Z"
  - must_have: "S13 parity hosted/机器面（Linux/macOS parity + Windows Shell 视频提取器失败）"
    reason: "0x8004B200 定性为官方 WTS_E_FAILEDEXTRACTION（Shell item 不可提取——下游弃用 Shell 通路的同一失败类）；引擎直接解码不受影响、图像片六字段双侧全过；按裁定记录不门禁收口（deferred-items S13 节）"
    accepted_by: "user（同上 RULING (b)）"
    accepted_at: "2026-12-18T06:40:00Z"
covered_files:
  - .planning/phases/34-thmb/34-01-PLAN.md
  - .planning/phases/34-thmb/34-01-SUMMARY.md
  - .planning/phases/34-thmb/34-02-PLAN.md
  - .planning/phases/34-thmb/34-02-SUMMARY.md
  - .planning/phases/34-thmb/34-03-PLAN.md
  - .planning/phases/34-thmb/34-03-SUMMARY.md
  - .planning/phases/34-thmb/34-04-PLAN.md
  - .planning/phases/34-thmb/34-04-SUMMARY.md
  - .planning/phases/34-thmb/34-05-PLAN.md
  - .planning/phases/34-thmb/34-05-SUMMARY.md
  - .planning/phases/34-thmb/34-06-PLAN.md
  - .planning/phases/34-thmb/34-06-SUMMARY.md
  - .planning/phases/34-thmb/34-07-PLAN.md
  - .planning/phases/34-thmb/34-07-SUMMARY.md
  - .planning/phases/34-thmb/34-08-PLAN.md
  - .planning/phases/34-thmb/34-08-SUMMARY.md
  - .planning/phases/34-thmb/34-09-SUMMARY.md
  - example/lib/debug_playback_sections.dart
  - packages/mpv_kit/lib/mpv_kit.dart
  - packages/mpv_kit/lib/src/player/models.dart
  - packages/mpv_kit/lib/src/player/player.dart
  - packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart
  - packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart
  - packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart
  - packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart
  - packages/mpv_kit/lib/src/thumbnail/worker_options.dart
  - packages/mpv_kit/test/player_test.dart
  - packages/mpv_kit/test/thumbnail_cache_test.dart
  - packages/mpv_kit/test/thumbnail_test.dart
  - packages/mpv_kit_video/lib/mpv_kit_video.dart
  - packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart
  - packages/mpv_kit_video/lib/src/thumbnail/thumbnail_image.dart
  - packages/mpv_kit_video/lib/src/thumbnail/thumbnail_provider.dart
  - packages/mpv_kit_video/lib/src/thumbnail/thumbnail_widget.dart
  - packages/mpv_kit_video/test/thumbnail_video_test.dart
covered_digest: "v4:sha256:7b7e40819c604dee8da55e55792644d302be9236989a4dfd4a910a0bd895558a"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 10/10 (8 first-hand, 2 evidence-verified)
  gaps_closed: []
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "单次 native-verify 派发覆盖 Phase 34 提交（三平台腿 + macOS recorded-not-gated）"
    expected: "linux/windows 腿自动携带 thumbnail_test.dart 全绿（A6 目录扫描）；本机全部 green 获 hosted 复核"
    why_human: "hosted runner 执行无法本机程序化验证；分支未推送（origin fe8b0c0，HEAD 领先 54 提交），派发是人工/编排动作"
  - test: "用户亲验 THMB-09 人工面：example PlaylistSection 缩略图块目验"
    expected: "16 格缩略图出图、失败行显因不崩、整表进度文本正确、主播放不丢帧卡顿"
    why_human: "视觉/交互质量程序化不可验；真机仪器化 run5 五行全过是仪器证据，不替代用户目验"
  - test: "S13 Linux/macOS parity 取证腿"
    expected: "parity 三段守卫在非 Windows 腿落 pending(hosted) 记录行；Windows 本机六字段记录为唯一 parity 取证"
    why_hosted: "结构性 record-only 于托管 runner（34-05 守卫 1），无法本机产生"
---

# Phase 34: THMB 播放列表缩略图 Verification Report

**Phase Goal:** Flutter 应用能直接为播放列表取到缩略图——按需单条与整表预生成：`mpv_kit` 纯 Dart 引擎（headless `Mpv`、mpv 内缩放、LRU、并发上限、可取消）+ `mpv_kit_video` 便捷层；零新增依赖，整表预生成不推高进程峰值、不影响主播放丢帧；drop-in 替换 flutter_video_thumbnail_plus；输出质量对齐系统缩略图（parity = 输出质量非 Shell 缓存复用）；并发默认 1；永不抛出。
**Verified:** 2026-12-17T16:38:28Z（本机 2026-12-18 00:38，HEAD `badd4a9`，分支 feat/mpv-master-upgrade）
**Status:** human_needed（结论 **PASSED-WITH-PENDING**——10/10 需求本机证据全过，零实质缺口；hosted/亲验两维度 pending，见验证矩阵）
**Re-verification:** No — initial verification

## Goal Achievement

### 需求验证矩阵（THMB-01..10）

| 需求 | 判定 | 第一手/证据 | 摘要 |
| --- | --- | --- | --- |
| THMB-01 spike 固化 | **verified (第一手)** | cmd1 86 全过 | S1 主分支（vf=scale 生效）+ S2a/S2c/S3-S7/S10-S12 固化进 `thumbnail_test.dart`；S13 parity 六字段 Windows 本机记录（Shell 视频抽取器 0x8004B200 机器面诚实登记、图像 sanity 六字段双侧全过）；托管腿 record-only → pending(hosted) |
| THMB-02 纯 Dart 引擎 + 类型化失败态 | **verified (第一手)** | cmd1 86 全过 | 负路径 D9 分类逐条断言（audioOnly/noVideoTrack/corruptOrDrm/networkStream 预检零 loadfile/seekFailure 兜底）零抛出；D10 兼容出口签名逐字（下文）；headless 选项集（vo=null/ao=null/hwdec=no/secureDefaults）经 relay-worker 读回断言 checked=11 |
| THMB-03 fit-in-box + 数值验收 | **verified（尺寸，第一手）/ evidence-verified（数值，单跑引用）** | cmd1 + `numeric-run2-postfix-d2r1.log` | fitIntoBox 160x90/160x284/240x180 永不放大第一手绿；数值 D2-R1 修复后单次重采 PASS（增量 324,915,200 B < 预算 413,138,944 B，78.6%；丢帧 0/0；16/16 完成；EXIT=0）——按指令不重跑，只读引用；2026-12-13 FAIL 记录保留为历史 |
| THMB-04 字节 LRU / 在途去重 / 失效 / 键不含 entry.id / 无磁盘缓存 | **verified (第一手)** | cmd1（thumbnail_cache_test.dart） | LRU 逐出序 / 去重单 Future / (size,mtime) 失效 / fit 数学全绿；键面 D3（source|t|box）在案 |
| THMB-05 并发默认 1、取消超时、公平性 | **verified (第一手)** | cmd1 86 全过 | 代码核对：`thumbnail_engine.dart:161` `int maxConcurrent = 1`（X5 裁定）；取消 cancelled 三态分离不计 completed；公平带 visible>nearCursor>background；真实并发冒烟 maxConcurrent=2 峰值==2 在案 |
| THMB-06 整表预生成 + 进度流 + 失败隔离 | **verified (第一手)** | cmd1 86 全过 | 真实混表（正常+audio-only+损坏）进度终态 (1,3,2) 单调 + 失败隔离 + cancelled 三态分离；DRM 只产生失败态零解密组件 |
| THMB-07 mpv_kit_video 便捷层 | **verified (第一手)** | cmd2 15 全过 | 像素→ui.Image（stride 逐行 + alpha=0xFF + ImageDescriptor.raw/instantiateCodec 链）/ provider loadImage / 三态 widget / MpvThumbnails 构造零副作用 start() 才启动 / evict 联动端到端——全部 15 测试第一手绿 |
| THMB-08 四路径存活实例归零 | **verified (第一手)** | cmd1 86 全过 | 成功/MpvException/超时取消/dispose 四路径 + 空闲自毁共五条 `aliveWorkerCount==0` 断言绿；拆除走 Phase 32 disposeAsync + coreDisposed 有界等待 |
| THMB-09 真实 bundle 实测 + example 接入 | **evidence-verified（引擎半边第一手；example 半边真机 run5 证据引用）+ pending(hosted CI 腿 / 亲验)** | cmd1 + `t1-run5-postfix.log` | 引擎级端到端第一手绿（screenshot-raw 显式 video+rgba / --start / access-references=no / seek 语义经 mode-A）；example `PlaylistSection`→`ThumbnailBlock` 接入代码核对（`debug_playback_sections.dart:454,545-604`，MpvThumbnails app-holds + start() + dispose）；真机仪器化 run5 五行全过（+282 MiB，修复前 +755 MiB）只读引用；三平台 CI 腿待单次派发 → pending |
| THMB-10 Player.screenshot format 只增 + bgr0 文档修正 | **verified (第一手)** | cmd1（api_freeze 零漂移）+ 代码核对 | `player.dart:1323` `MpvScreenshotFormat format = MpvScreenshotFormat.bgr0`（只增不破）；文档逐字修正「the fourth byte of `bgr0` rows is undefined padding」；`models.dart:859` MpvScreenshotFormat 枚举在案；api_freeze_test 第一手绿 |

**Score:** 10/10 需求验证（8 verified 第一手 + 2 evidence-verified；0 failed；behavior_unverified: 0——全部行为依赖型真相由第一手通过的测试承载）

### 目标级专项核对（目标倒推）

| 目标条款 | 核对结果 | 证据 |
| --- | --- | --- |
| 引擎在 mpv_kit、便捷层在 mpv_kit_video | verified | `packages/mpv_kit/lib/src/thumbnail/`（5 文件）+ `packages/mpv_kit_video/lib/src/thumbnail/`（4 文件）；双侧 barrel export 在案；门面 `MpvThumbnailCompat` 落 mpv_kit（34-05 计划前置逐字遵守，orchestrator prompt 偏差已登记） |
| drop-in 替换（D10 逐字签名） | verified | `thumbnail_compat.dart:134-141` 代码逐字：`Future<Uint8List?> thumbnailData({required String video, int? maxWidth, int? maxHeight, int timeMs = 1000, int quality = 85, ThumbnailFormat format = ThumbnailFormat.jpeg})`；34-05-SUMMARY §D10 signature comparison 七行对照表全 verbatim/semantics-equal（返回面 = flutter_video_thumbnail_plus 下游单调用面逐字同形；机械替换落点：jpeg/timeMs/quality 走默认值） |
| parity = 输出质量非 Shell 缓存复用 | verified（Windows 本机记录） | S13 六字段记录：引擎侧 notBlack/aspectFit/neverUpscale 全过（180x320/320x180 fit 面）；Shell 侧视频抽取器 0x8004B200 **机器面如实登记**（图像 sanity 剪辑六字段双侧全过 + 拼图证明 harness 本身工作——失败隔离到视频抽取器，即 34-RESEARCH 记载的下游弃用 Shell 抽取的同类脆弱性）；parity 是验收取证非门禁红绿线（计划裁决边界） |
| 永不抛出（D9 typed 面 + 零穿透） | verified (第一手) | 引擎 API 面 sealed Success/Failure（`thumbnail_models.dart:137,165`）+ 九类失败枚举（:55-75）；门面五出口 try/finally 全 null + `@visibleForTesting lastFailure` 观测口（null 不吞诊断）；provider 失败走 reportError 类型化通道不穿透 UI；负路径零抛出断言第一手绿 |
| 零新增依赖 | verified | Phase 34 区间（fe8b0c0..badd4a9）`packages/*/pubspec.yaml` 零改动；mpv_kit 依赖面 = ffi + meta（既有）；mpv_kit_video 的 crypto 系 Phase 26（b9d3e8e）既有；魔数/SOF 校验为手写字节常量 |
| 并发默认 1 | verified | `thumbnail_engine.dart:161` 逐字 + 提并发须基线测量的 X5 注释在案 |
| 三道独立门禁 | verified（引用） | Nyquist VALIDATED（`34-NYQUIST.md:9-11` nyquist_compliant=true）；security SECURED 7/7（`34-SECURITY.md:8,59`）；code review 0C/3H/5M/12L（`34-REVIEW.md`）→ 34-09 修复 H1/H2/H3/M1/M2/M5 全修 + 14 条登记（`34-09-SUMMARY.md:5-15`，H1/H3 按 requires-human-verification 口径标注） |

### Deferred Items

无新遗留——14 条评审登记项（M3/M4/L1-L12）已于 34-09 按 orchestrator 范围裁定**登记不修**（`.planning/phases/34-thmb/deferred-items.md` + `34-REVIEW.md` 逐条指向），非本验证新增缺口；dispose_probe WINDOWS #16 与 windows CI #15 为既有登记项非本阶段产物（32-01/33-07 期基线，34-02 曾在洁净计划头 `4970fc5` 一次性 worktree 证明先于 34-02 存在）。

## 第一手核验（2026-12-18，HEAD badd4a9，本机 Windows）

| # | 命令 | 结果 | 摘要行 |
| --- | --- | --- | --- |
| 1 | `cd packages/mpv_kit && dart test test/thumbnail_test.dart test/thumbnail_cache_test.dart test/api_freeze_test.dart` | **All tests passed (rc=0)** | `00:05 +86: All tests passed!`（86 测试：引擎 + compat 门面 + S13 parity 组 + cache + api_freeze 零漂移；THMB-PROBE 证据行实时输出：relay-worker 选项读回 checked=11、S13 `clip=portrait-image-sanity` 六字段 pass、shell=0x8004B200 recorded） |
| 2 | `cd packages/mpv_kit_video && flutter test test/thumbnail_video_test.dart` | **All tests passed (rc=0)** | `00:00 +15: All tests passed!`（像素→Image / provider 三态 / 构造零副作用 / evict 联动 / M2 父级关闭停止批次） |
| 3 | `cd example && flutter test integration_test/real_plugin_test.dart -d windows` | **All tests passed (rc=0)** | 真实插件真播（vulkan gpu-next / RTX 4060）：`INTEGRATION-SOAK {"resizeEvents":30,"cycles":10,"renderErrors":0,"deviceLost":0}` → `00:09 +1: All tests passed!` |

**未重跑项（只读引用，单跑证据）：** golden sweep（`.planning/tmp/thmb-03/gates-3409/gate-summary.txt`：G1a/G1b/G2a/G3a/G4/G5/G6a/G6b rc=0；**G2b rc=1 = 全套件唯一失败 `dispose_probe_test` = WINDOWS #16 既有基线，named-gate 协议不计账**）；THMB-03 数值（`numeric-run2-postfix-d2r1.log` PASS 增量 324,915,200 B < 413,138,944 B，丢帧 0/0，EXIT=0）；example 真机 run5（`t1-run5-postfix.log` 五行全过 +282 MiB）。

## 诚实边界（原样保留）

1. **hosted CI 对 Phase 34 零运行**：分支未推送——origin/feat/mpv-master-upgrade 停在 `fe8b0c0`，HEAD `badd4a9` 领先 **54 提交**（第一手 `git rev-list --count` 实测；gh run list 仅见 2026-12-11/12 Phase 33 期派发，无任何 run 覆盖 Phase 34 区间提交）。**所有 green 均为本机 Windows 证据**，hosted 维度在验证矩阵中记 pending。
2. **用户亲验（THMB-09 人工面）pending**：真机仪器化 run5 是仪器证据，不替代用户目验。
3. **S13 Linux/macOS parity pending(hosted)**：三段守卫使托管 gated 腿结构性 record-only；Windows 本机六字段记录为唯一 parity 取证。
4. **dispose_probe WINDOWS #16 与 windows CI #15 为既有登记项**非本阶段产物（基线证据：34-02 在洁净计划头 `4970fc5` 的一次性 worktree 复现）。

## Requirements Coverage

REQUIREMENTS.md THMB-01..10 全部映射 Phase 34、无孤儿（ROADMAP.md:490 覆盖表 34 x10）；逐需求证据行见上方矩阵——REQUIREMENTS.md 内 119/125/126/232 行的「◐/Pending」状态为 34-07 前快照，已由 34-08（数值 PASS）/ 34-09（收口链）推进，SUMMARY 证据链完整。

**Decision Coverage:** not evaluated（34-thmb 无 *-CONTEXT.md——决策记录落在 34-DECISIONS.md §A/§B，机器可读行 D1-D15 已逐条被计划验证门引用核对）

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| （无） | — | TBD/FIXME/TODO/HACK/PLACEHOLDER 扫描零命中（thumbnail 9 源文件） | — | — |
| thumbnail_compat.dart / thumbnail_engine.dart | 328-356 / 1388-1394 | `return null` | ℹ️ Info | 非存根——D10 永不抛契约的设计出口（失败→null + lastFailure 观测口），第一手测试覆盖全部出口 |

## Gaps Summary

**零实质缺口。** 目标倒推到代码：引擎/门面/便捷层/example 四面全部在案且互相接线（双侧 barrel export → 测试第一手绿）；「永不抛」「并发默认 1」「零新依赖」三条硬约束在代码与 pubspec 逐字成立；drop-in 替换面 D10 逐字签名 + 对照表；parity 六字段诚实登记（含机器面失败）。两维度 pending（hosted CI、用户亲验）不构成本机可修缺口，已按结构路由到 human_verification。

**结论行：PASSED-WITH-PENDING** — Phase 34 目标在本机证据面全部达成（10/10 需求，0 缺口，0 behavior-unverified）；发布链（P36 门禁全绿）前置的 hosted 取证与用户亲验待单次派发/人工执行。


## Re-verification (34-gates refresh, 2026-12-18)

**Trigger:** 工具拒绝 phase complete——VERIFICATION.md 过期（`packages/mpv_kit/test/thumbnail_test.dart` 在 verifier 上次运行后变更）。**锚点：** 原验证锚 badd4a9（2026-12-17T16:38:28Z）→ 本次 HEAD `022118a`（分支 feat/mpv-master-upgrade；编排面引用的 d229074 为 HEAD 的前一提交，同为 docs-only）。本节仅做刷新，不改判原报告任何判定。

### Delta 范围核实（第一手）

- `git diff 9548812..HEAD --stat -- packages/ example/` → **仅 1 文件**：`packages/mpv_kit/test/thumbnail_test.dart`（+13/−6）= THMB-08 path-3 超时窗修复：`requestTimeout: const Duration(milliseconds: 5)` → `Duration.zero`（run 50104281282 macos-15 腿在 5ms 窗内完成整回合赢竞速落 Success；zero-duration timer 下一事件循环轮即触发，跨线程回合不可能先完成，超时路径跨平台确定性生效）。diff 逐行核对与该描述一致，无其他改动混入。
- 区间全量 delta 分布：`.planning` 338 文件 + `.github` 3 文件（CI 缓解）+ `packages` 1 文件——产品面（packages/ + example/）确为仅此一处。
- covered_files 18 个实现面文件逐一 `git diff badd4a9..HEAD` 核对：**仅 thumbnail_test.dart 变更**——digest 变化完全归因于该测试修复，零实现面漂移。

### 第一手核验（单跑，本机 Windows，2026-12-18 14:3x）

| # | 命令 | 结果 | 摘要行 |
| --- | --- | --- | --- |
| 1 | `cd packages/mpv_kit && dart test test/thumbnail_test.dart` | **All tests passed (rc=0)** | `00:07 +49: All tests passed!`（全文件 49/49，含修改后 path-3） |
| 2 | 同文件 named-run：`dart test test/thumbnail_test.dart --plain-name "path 3: after a round timeout, dispose reaches zero"` | **All tests passed (rc=0)** | `THMB-PROBE {"schema":"thmb-dispose-1","path":"timeout-dispose","aliveAfter":0,"verdict":"zero-survivors","os":"windows"}` → `00:00 +1: All tests passed!`（零时长超时窗下超时路径确定性生效，活 worker 归零） |
| 3 | `cd packages/mpv_kit && dart test test/api_freeze_test.dart` | **All tests passed (rc=0)** | `00:00 +1: All tests passed!`（THMB-10 api_freeze 零漂移不受测试面修复影响） |

**未重跑项（按指令，只读引用）：** golden sweep / 全套件 / 数值采集均有单跑证据，引用 `.planning/tmp/thmb-03/gates-3409/`（gate-summary.txt：G1a/G1b/G2a/G3a/G4/G5/G6a/G6b rc=0；G2b rc=1 = dispose_probe = WINDOWS #16 既有基线，named-gate 协议不计账）与原报告 §第一手核验 三行记录。原报告 THMB-03/THMB-09 数值与 run5 引用不变。

### Digest 刷新

`verification.fingerprint` 重算（同 covered_files 输入；34-01..34-09 PLAN/SUMMARY 17 文件自动并入，清单与原文件逐项一致）：`covered_digest: v4:sha256:23514c0a…` → **`v4:sha256:7b7e40819c604dee8da55e55792644d302be9236989a4dfd4a910a0bd895558a`**。

### 结论

**结论不变：PASSED-WITH-PENDING（status: human_needed），10/10 必达项、0 缺口、0 回归、0 behavior-unverified；pending 面不变（hosted CI 单次派发 / 用户亲验 THMB-09 / S13 parity hosted 取证）。** 测试面修复不触碰任何实现文件；hosted 腿对修复后 path-3 的复核仍由单次派发承载（原 human_verification 第 1 项不变）。

---

_Verified: 2026-12-18T06:36:18Z (本机 2026-12-18 14:36) — 34-gates refresh_
_Verifier: Claude (gsd-verifier)_
