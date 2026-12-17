---
phase: "34"
slug: "thmb-playlist-thumbnails"
artifact: "nyquist-audit"
auditor: "gsd-nyquist-auditor (independent gate agent)"
date: "2026-12-17"
head_at_audit: "ec61176"
branch: "feat/mpv-master-upgrade"
verdict: "VALIDATED (machine-local scope; hosted pending)"
nyquist_compliant: true
status_note: "frontmatter nyquist_compliant flipped by this audit; status: stays draft (validate-phase's to set)"
---

# Phase 34 Nyquist Audit — THMB 播放列表缩略图

独立 Nyquist 审计（adversarial stance：假设每行覆盖缺失，直到通过测试证明满足）。审计对象：`34-VALIDATION.md` Per-Task Map（THMB-01..10）、Manual-Only 三行、Sign-Off 六项。证据源：34-01..34-08 各 SUMMARY Verification 节 + VALIDATION Numeric Acceptance 附录（含 Post-fix）+ `.planning/tmp/thmb-03/` 原始日志。

## 0. 范围限定（verdict 的效力边界）

**所有 green 均为本机 Windows 单机证据。**

- Phase 34 提交共 **42 commits 未推送**：`git rev-list --count origin/feat/mpv-master-upgrade..HEAD` = 42；origin tip = `fe8b0c0`。
- **hosted CI 对 Phase 34 零运行**——THMB-01/09 的 CI linux/windows 腿、S13 Linux/macOS parity 均为 pending。
- THMB-09 example 面为**代理仪器化核验**（run4/run5），用户亲验待办。
- 完整门禁未重跑（纪律：2026-12-17 23:13–23:22 单跑证据 `gates-3408/` 在场，golden 产物只引用不修改；真实 libmpv `thumbnail_test` 今日已两次单跑绿不重采）。

## 1. Per-Task Map 逐行核对（THMB-01..10）

核对标准：每行须有（a）离散最小信号判据（尺寸/哈希/stride/alpha/整数计数/成对数值——不测时序概率）、（b）可执行命令、（c）在场证据指针。

| Req | 离散判据 | 命令可执行 | 证据落点 | 结论 |
|-----|---------|-----------|---------|------|
| THMB-01 | S1 尺寸 160x90 / S2 帧哈希（跨变体平面等价+time-pos）/ S3 alpha 230400/230400@0xFF / S4 stride 正且 ≥ w*4（2560/1472/2560）/ S5 引用不跟随（无 FILE_LOADED）/ S6 360x640+直立 / S7 记录行 / S10 越界收敛 / S11 JPEG 魔数 FF D8/D9+零残留 / S12 损坏→typed null / S13 parity 六字段 | `dart test test/thumbnail_test.dart` | 34-01-SUMMARY Gate results + Spike conclusions（数值逐条在场，18 tests one-shot green）；34-05 S13 六字段全转录；34-07 全套件复现 | **过** |
| THMB-02 | 成功帧断言 + 六失败类各一个 `MpvThumbnailFailure.reason` + 零抛出 + 门面 null 转换 | 同上 | 34-04 Task 1 门禁（28/28→37/37 green；负路径组名逐一在场） | **过** |
| THMB-03 | 尺寸：w/h == fit-in-box（never-upscale）；数值：成对 Working Set 整数（baseline/pregen 峰值、增量、丢帧 0/0 计数） | 尺寸同上；数值=真机脚本（单次采集） | VALIDATION Post-fix 附录 ↔ 原始日志 `numeric-run2-postfix-d2r1.log`（sha256 `5794ae8d…d8add` 复算一致）逐值吻合：增量 324,915,200 < D2-R1 预算 413,138,944、EXIT=0；2026-12-13 FAIL 保留为历史 | **过（post-fix PASS）** |
| THMB-04 | LRU 逐出序 / 去重单 Future / mtime 失效 / 键不含 id——纯 Dart 整数与序断言 | `dart test test/thumbnail_cache_test.dart` | 34-03 门禁 33/33；**审计现场复跑 33/33 All tests passed**（~1 s） | **过** |
| THMB-05 | 在途计数 ≤ maxConcurrent（peak ≤ 2 真实双核）/ 取消后失败态 / 优先级带次序 | cache + thumbnail_test | 34-03 门禁 + 34-04 Task 2 冒烟组 | **过** |
| THMB-06 | 进度三元组单调（completed/total/failed 整数；cancelled 不计 completed、只减 total）；失败隔离 | `dart test test/thumbnail_test.dart` | 34-04 Task 2（truthful triple 1,3,2——偏差 #4 记录了计划文本算术修正）；测试组在场 | **过** |
| THMB-07 | 像素→`ui.Image` 尺寸 / provider 三态 / 构造零副作用+`start()` 才订阅 | `flutter test test/thumbnail_video_test.dart` | 34-06 门禁 105 passed（13 new）；**审计现场复跑该文件 13/13 All tests passed**；包级 105 由 34-08 G3b rc=0 单跑覆盖 | **过** |
| THMB-08 | 每路径一个整数：存活 core 计数 == 0（成功/typed 失败/超时取消/父级关闭/idle 回收五路径） | `dart test test/thumbnail_test.dart` | 34-04 Task 3（36/36 green；thmb-dispose-1 ×5 行在场） | **过** |
| THMB-09 | CI 腿绿 + example 仪器化五行（ready 16/16 整数、failure-row typed 文本、pregen 16/16 单调序列、liveness paired 布尔、teardown ready 0 + app_alive true） | 同 THMB-01；example 面仪器化 | run4（34-07）+ run5（34-08）THMB-VERIFY 原始行逐值核对（见 §3）；34-07-SUMMARY 五行表 + 诚实边界节 | **过（两项 pending 见 §5）** |
| THMB-10 | `rgba` 请求 → `format=='rgba'` 往返断言 + api_freeze 零 diff | `dart test test/player_test.dart` + `api_freeze_test.dart` | 34-02 门禁（5/5 screenshot、api_freeze PASS、freeze 文件 byte-identical）；`player_test.dart` `screenshot format (THMB-10)` 组在场；G4 rc=0 | **过** |

**抽查落点（五行的证据指针 → SUMMARY 原文）：** 全部落点成功——THMB-01→34-01；THMB-03→34-08 Verification/门禁节 + 附录；THMB-06→34-04 Task 2；THMB-08→34-04 Task 3；THMB-09→34-07 Task 1 + run5 日志。

**判据纪律核对：** 全部十行为离散信号（尺寸/哈希/整数值/计数/成对数值/布尔字段），无时序概率型判据；数值验收为 32 期形态（门限来源写明、成对窗口、单次采集）；parity 为记录不门禁。符合 VALIDATION「Nyquist 采样要点」自定契约。

## 2. Manual-Only 三行

| 行 | 回填状态 | 诚实标注保留 |
|----|---------|-------------|
| S13 parity 对照 | 已执行（34-05，34-07 逐字段复现） | ✅ 图像片过/视频片 shell 侧 `0x8004B200` 机面待用户裁定；Linux/macOS `pending(hosted)` 记录不门禁 |
| THMB-03 真机数值 | 已执行；状态格为 34-07 时点 FAIL 记录（Append-only 纪律：FAIL 原文保留，D2-R1 裁定 + Post-fix PASS 在附录追加，VALIDATION 内 THMB-03 地图行与回填汇总行均已指向 PASS） | ✅ 判定轨迹单调，无改写 |
| example 人工验证 | 代理仪器化核验通过（run4 + run5） | ✅ 「代理仪器化核验 ≠ 用户亲验」标注保留，用户亲验步骤指引在场 |

## 3. 审计现场复核（第一手快跑，仅两项）

| 命令 | 结果 |
|------|------|
| `cd packages/mpv_kit && dart test test/thumbnail_cache_test.dart` | `00:00 +33: All tests passed!` |
| `cd packages/mpv_kit_video && flutter test test/thumbnail_video_test.dart` | `00:00 +13: All tests passed!` |

（包级 mpv_kit_video 全量 105 与真实 libmpv 套件引用 2026-12-17 23:13–23:22 的 `gates-3408/` 单跑证据，未重跑——审计红线。）

## 4. 工件核对（哈希与门禁单跑引用）

- `numeric-run2-postfix-d2r1.log` sha256 复算 = `5794ae8d1f53f27aaf429de81ae769c2300b2ce6b75778136056d7383158add8`（VALIDATION 记 `5794ae8d…d8add`）✅
- `t1-run5-postfix.log` sha256 复算 = `c3f7c7fc04a83b34943115260d4043b6e6dfe6d7ff7dd69fd460ad5fc03da7fd`（记 `c3f7c7fc…da7fd`）✅
- `gates-3408/gate-summary.txt`：head `8595eff`，G1a/G1b/G2a/G3a/G3b/G4/G5/G6a/G6b 全 rc=0；G2b rc=1 唯一失败 = `dispose_probe_test.dart` ten-segment（WINDOWS #16 既有基线，named-gate 协议不计账）——与 G2b 日志尾部核对一致。
- run5 THMB-VERIFY 关键行：`ready-cells` ready=16/failure=0/`ws_delta_from_parked_bytes:296079360`/pass=true；`pregen-progress` 至 `16/16（失败 0）`/pass=true；`failure-row` failures=1 + typed 文本；`liveness-paired` 全零停滞零丢帧/pass=true；`teardown` ready 0/`app_alive:true`；`verdict` rows `[true,true,true,true,true]`。
- `thumbnail_engine.dart:767` 钉入 `'vd-lavc-threads': '2'`（D2-R1 修复在产品面在场）；`34-DECISIONS.md` `DECISION D2-R1` 恰 1 处。
- example 接入 `371a902`：仅 `example/lib/debug_playback_sections.dart` +302 行；`MpvThumbnails` ×6 在场。

## 5. 缺口清单（pending 项，非新增，不因本判定消除）

| # | 项 | 性质 | 处置 |
|---|----|------|------|
| 1 | hosted CI 腿（THMB-01/09 CI linux/windows 跑法、api_freeze/golden 的 hosted 复验） | 环境腿缺失（分支未推送） | 只记录——推送走阶段推送门（tip 审批 + `.github` 保护面授权），推送后由 hosted CI 自然覆盖 |
| 2 | THMB-09 用户亲验 | 人工验证（代理仪器化不替代） | 只记录——步骤指引见 34-07-SUMMARY「用户亲验指引」 |
| 3 | S13 Linux/macOS parity | 记录不门禁（`pending(hosted)` 形态照旧） | 只记录 |
| 4 | `dispose_probe_test` WINDOWS #16 | 既有基线（34-02 起逐计划复现，本阶段未触碰该文件） | 只记录（deferred-items.md） |

纯 Dart 秒级可补的缺口：无（THMB-04/05 原语与 THMB-07 便捷层均已覆盖且审计现场复跑绿）。

## 6. Sign-Off 六项裁定（审计执行勾选）

| 项 | 实质核验 | 裁定 |
|----|---------|------|
| All tasks have `<automated>` verify or Wave 0 dependencies | 八计划各有自动门禁表；Wave 0 七项全 [x] 且文件在场（审计 grep/复跑确认） | 勾 |
| Sampling continuity | 每计划均有 automated verify（34-01..08 无连续 3 计划缺自动核验） | 勾 |
| Wave 0 covers all MISSING references | 七项 Wave 0 与已交付路径一一对应 | 勾 |
| No watch-mode flags | 全部命令为一次性 test/analyze 运行，无 watch 残留 | 勾 |
| Feedback latency < 60s（quick） | cache 套件 ~1 s、video 套件数秒（审计现场实测） | 勾 |
| `nyquist_compliant: true` in frontmatter | 本审计翻转生效 | 勾 |

勾选由 Nyquist 审计执行（任务授权面：勾选与 frontmatter 翻转按审计门禁裁定处理）；`status: draft` 不动——`status: validated` 由 validate-phase 设置。

## 7. 偏离与红线遵守

- 产品代码 `packages/*/lib/`、`native/`、`build/`、`.github/`、golden 产物：零触碰（审计只读 + 两项快跑测试执行）。
- 无重跑择优；既有单跑证据只引用不覆盖。
- 无虚构覆盖：全部 green 均有可复算哈希或现场复跑支撑；pending 项如实列于 §5。
- 本审计改动限于：`34-VALIDATION.md`（frontmatter 翻转 + Sign-Off 勾选 + 本记录节引用）与本文件。
