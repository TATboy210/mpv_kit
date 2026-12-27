---
phase: "36"
slug: "rel-v0.1.10-auto-release"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
created: "2026-12-18"
---

# Phase 36 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `36-PATTERNS.md` § Validation-relevant patterns（2026-12-18，plan set：3 plans / 3 waves，`d626a738` 起编制）。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | 无新增测试——验证面 = 既有门禁命令链（`dart run tools/check_consistency.dart` / `dart run tools/pin_bundles.dart --check` / `dart test test/bundle_test.dart` / golden 两门 / `bash tools/check_patches.sh`）+ hosted dispatch run 证据（gh run/release view）+ SI 采样 scratch 驱动（`.planning/tmp/36-rel/`，gitignore 内不入库——35-PATTERNS 陷阱清单）+ grep 收据串门（36-GATE.md / 36-SI-SAMPLE.md） |
| **Config file** | `.github/workflows/release.yml`（tag v* + workflow_dispatch 触发面；publish if 门 :381）；`.github/workflows/flutter-plugin.yml`（main+PR+dispatch）；`tools/pin_bundles.dart`（PINS OK 契约 :73）；`tools/check_consistency.dart`（末行契约 :175）；网络经 relay 127.0.0.1:7897（pin/PATCH-DRIFT/pub/hook 下载——30-02 先例：relay 不可达 = halt） |
| **Quick run command** | `dart run tools/check_consistency.dart`；`dart run tools/pin_bundles.dart --check`；`grep -cE '^GATE: (PASS\|RED)' .planning/phases/36-rel/36-GATE.md` |
| **Full suite command** | `bash build/phase24/goldens/run_all.sh` + `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` + `bash tools/check_patches.sh` + `(cd packages/mpv_kit_libs && dart test test/bundle_test.dart)` + 三包 `dart pub publish --dry-run` + live API `curl https://pub.dev/api/packages/<pkg>` |
| **Estimated runtime** | 一致性/pin-check/bundle_test 秒-分钟级；golden 两门 ~2 min（35-04 实测）；hosted release.yml run ~20-30 min（v0.1.9 CI ~02:2x-02:5x 先例）；SI 采样 = 第二 SDK 获取 + 构建 ~5-8 min + 600 s 窗（机器时间）；pub dry-run ×3 分钟级 |

---

## Sampling Rate

- **Per task commit:** 对应 grep 收据串门（各 PLAN `<verify><automated>`）+ 廉价门当日重跑（一致性/互等/pin-check）
- **Per wave merge:** hosted dispatch 证据行（wave 2）+ 门禁收据串完整核对（36-GATE.md 各节恰一性）
- **Phase gate:** GATE: PASS（或 RED 停下汇报记录在案）+ 发布链每步运行记录（workflow run id、Release 资产 SHA256SUMS 自证、pin --check、pub.dev 版本页——ROADMAP:720 验证分层逐字）→ `/gsd:verify-work`

---

## Per-Task Verification Map

> Task 列由 planner 按计划集回填（2026-12-18，3 plans / 3 waves：36-01 编辑与采样（w1）→ 36-02 发布门（w2）→ 36-03 检查点+发布链（w3）——顺序硬约束来自 S1 结构性强制与 ROADMAP 阶段注意）。Status 列由执行回填。**映射同时覆盖 SC1-4**（见下方 SC 对照表）。

| Req ID | Task（计划-任务映射） | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------------------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| REL-03 | 36-01 T1（双位点原位编辑） | :433 旗标行→显式 --latest；:434 预发布宣告句→Stable release.；434 行守恒；:431-:434 以外零触碰 | grep 收据门 + YAML 解析 + wc 守恒（发布面语义验证在 36-03 T2 Release view） | `wc -l == 434` + `--latest@:433` + `Stable release@:434` + 预发布字面 -ci==0 + YAML-OK | 五门全过；构建面干跑 publish=skipped（36-02 §1）；isPrerelease=false + isLatest=true（36-03 §3） | 本机 + hosted（36-02 dispatch / 36-03 tag run） | ✅ | ✅* |
| REL-05 | 36-01 T2（bump 集）+ 36-03 T3（pin 半边 + SC-3） | 三 pubspec 0.1.10 互等；libs CHANGELOG 新建 0.1.10 节；README:8 状态行；一致性门；bundles.dart 工具重写 v0.1.10 + prose 同步；SC-3 行随 pin 更新 | grep 门 + 一致性门 + pin 四件套 + analyze | `version 0.1.10 计 3` + `libs 新节 ≥1` + `README ≥1` + consistency 末行 + `PINS OK tag=v0.1.10 targets=6` + bundle_test 全绿 + 旧版字面==0（bundles.dart/SECURITY.md） | bump 七文件就位；四件套绿；SC-3 Actual 日期戳照实；pin 提交先于 pub 时间戳收据 | 本机 | ✅ | ✅* |
| REL-04 | 36-01 T3（SI 采样）→ 36-02 T1-T3（hosted 三面 + 本地门禁 + 发布门 verdict）→ 36-03 T1（checkpoint）+ T2（链 A）+ T3（链 B） | SI 出货面单次小采集判定；hosted 干跑 + 全腿 + native 面；golden 两门 + PATCH-DRIFT + 五期 VERIFICATION 读账 + 两树记录；GATE verdict；go/hold；tag→Release→pin→pub 逐步门控 + 每步运行记录 | scratch 采样驱动 + hosted run 证据 + 门禁命令链 + 收据串 + 人审检查点 | `SI-SAMPLE: PASS\|FAIL` 唯一 + 三 dispatch 收据 + `GOLDEN-REVERIFY: ALL rc=0` + `PATCH-DRIFT OK` + `GATE: PASS\|RED` 唯一 + `RELEASE VERIFIED` + `PIN-PUSHED-BEFORE-PUB` + `PUB PUBLISHED` + live API 3 × latest==0.1.10 | 每步运行记录（run id + headSha + 时间戳）齐；红即停记录形态完整（35-BASELINE :183-191 同构） | 本机 + hosted + pub.dev live | ✅ | ✅* |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky · ✅* = 本计划（36-01）映射半边已 green，行内其余信号面（36-02 hosted 三面 / 发布门、36-03 pin + SC-3 + 发布链）按映射归后续计划，状态翻转待其收口*

> **36-01 执行回填（2026-12-18）：** REL-03 五门全过（`e1008c0`：wc==434 守恒 + --latest@:433 + Stable release@:434 + 预发布字面 -ci==0 + YAML-OK）；REL-05 bump 半边 green（VERSION-EQUALITY: 3 × 0.1.10 + 三包 0.1.10 节各 1 + README:8 + 一致性门 12 不变量 `CONSISTENCY: all invariants hold`）；REL-04 SI 采样 done——**`36-SI-SAMPLE.md` 收据串 `SI-SAMPLE: FAIL`**（peak WS 240.3 MiB 对 SI 线 238.42 超门 1.88 MiB，7/120 越线；PROVISIONAL，用户裁定面 = 36-03 T1 检查点；36-02 发布门 SI item 红即停）。

> **36-02 执行回填（2026-12-18，候选 HEAD `5aa0b06`+骨架 `51963ff` @ origin）：** REL-04 门禁半边 done——hosted 三面（单次派发 attempt 1，零重跑）：干跑 run `50329059017`（**publish=skipped 断言过**，零 Release 泄漏；六腿 3 success / 1 cancelled 零步 infra / 2 failure → 门禁项 ① **RED**：linux-arm64 T0 lavfi-duration 0.0 = WINDOWS row 23 环境族 + macos-x64 brew link 冲突 = row 22 同族——该腿产品构建面四步全 success）、flutter-plugin `50329068648` 全腿 success（② GREEN——INT-1 d3d11 + INT-2 opengl + ANGLE 审计绿，35-04-SUMMARY:112 hosted 移交行据此闭合）、native 重派 `50329076685` conclusion=failure（③ **RED**：50307077566=failure 不可引用走计划裁定 f else 分支；linux-arm64 同 T0 签名 + macos-15-intel record-only 按设计；7 gating job 绿）。本地门禁全绿：golden ALL rc=0 + sha 15/15 OK + PATCH-DRIFT OK patches=7 + 五期 VERIFICATION status: passed ×5（读账）+ 两树 product-face diff empty + 一致性门 + 互等门。**Verdict = `GATE: RED`**（①③ 新红不在裁定覆盖面；⑨ = RED-user-override 用户裁定「方案 a」逐字在档）+ 停下汇报记录 36-GATE.md §5.2（SC3 快照：零 tag/Release/pin/pub）——**36-03 不启动**（其 T2 前置要求 PASS 或 RED-user-override，本次 RED 不满足）。红项环境归因呈报用户裁定（T0 hardening / brew 加固 / 重派授权），WINDOWS 新行登记 deferred。

### SC 对照表（Success Criteria → 计划落点）

| SC | 内容（逐字摘要） | 落点 |
|----|------------------|------|
| SC1 | publish job 不再无条件带预发布旗标；Release v0.1.10 stable + Latest，不再依赖手工转正 | 36-01 T1（:431-:434 双位点）→ 36-03 T2（发布面验证 isPrerelease/isLatest） |
| SC2 | 发布链逐步门控并有证据：门禁全绿 → tag → Release（SHA256SUMS 与归档、API digest 一致）→ pin → pub 三包；pub 只在前序全成后执行（先 dry-run、依赖顺序） | 36-02 T1-T3（门）→ 36-03 T1-T3（链与证据） |
| SC3 | 任一步失败即停：失败有汇报记录，未推送红色提交，未在门禁未绿时执行对外发布动作（tag/Release/pin/pub） | 36-02 T3（GATE: RED 停下汇报记录）+ 36-03 各任务红即停 + §5 记录位 |
| SC4 | SECURITY.md SC-3 行随 bundle pin 更新；三包版本号与 CHANGELOG 0.1.9 → 0.1.10（check_consistency 通过） | 36-01 T2（bump 集）+ 36-03 T3（SC-3 随 pin + 一致性门） |

---

## Wave 0 Requirements

- [x] 无 Wave 0 新建测试文件——全部验证走既有门禁命令（一致性 / pin-check / bundle_test / golden / PATCH-DRIFT）+ hosted dispatch 证据面 + grep 收据串门；SI 采样驱动为 scratch（`.planning/tmp/36-rel/`，不入库）。
- [x] 36-GATE.md / 36-SI-SAMPLE.md 为执行期新建的 tracked 证据文档（36-01/36-02 任务 `<files>` 显式列出）——无 MISSING 引用。
- [x] golden 门禁与冻结清单 tracked 在位（`native/tests/golden/*.txt` + `golden-freeze-29.sha256`——35-PATTERNS S11 纪律沿袭；run_all.sh 为 untracked 命令面只运行）。

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions | 状态 |
|----------|-------------|------------|-------------------|------|
| SI 出货面采样数值判读（发布门 SI item 输入） | REL-04 | 数值达标判定是人工裁定面（35 期 coverage D2 同形）；PROVISIONAL 状态（35-BASELINE §9）待用户确认 | 36-01 T3 采集 + 判定收据串 → 36-02 T3 门禁项 9 聚合 → FAIL 时停下汇报/override 需用户逐字裁定 → **36-03 T1 检查点 = 用户确认点** | ⬜ |
| 发布链执行授权（go/hold） | REL-04, REL-05 | 发布授权 = 用户本人裁定（不可代理）；GATE: PASS 触发 2026-12-04「门禁全绿即自动发布」授权，但唯一呈报点的 go/hold 是 planner 裁定 g 的检查点（证据呈报 + PROVISIONAL 确认 + 首跑残差知情） | 36-03 T1 checkpoint:decision（gate="blocking-human"）：审阅 GATE 证据 + SI 判定 + 三残差 → go（链自动走完）或 hold（零对外动作）；答案逐字入档 | ⬜ |

**Environment-Gated（pending，非 manual）:** hosted 三面 dispatch（release.yml 干跑 / flutter-plugin 全腿 / native-verify）对候选 HEAD 的运行——**已于 36-02 T1 执行（attempt 1 落档 36-GATE.md §1：50329059017 / 50329068648 / 50329076685；①③ RED → 36-03 不启动）**；tag run 的 publish 面对候选 HEAD 首跑（36-03 T2）在本门 RED 后处于未启动状态。红腿的 INFRA-UNMEASURED 类例外归类由停下汇报呈报用户裁定（P33 先例），零自主放行（36-GATE.md §5.2 呈报在案）。

---

## Nyquist 采样要点

- REL-03 最小信号 = 五个离散 grep 值（wc / --latest 计数 / Stable release 计数 / 预发布字面计数 / YAML rc）+ 发布面两布尔（isPrerelease/isLatest）。
- REL-05 最小信号 = version 计数 3 + 新节计数 + README 计数 + consistency rc + PINS OK 串 + 旧版字面计数 0 ×2。
- REL-04 最小信号 = SI 判定收据 + 三 dispatch run id+conclusion+headSha + golden/PATCH-DRIFT rc + GATE verdict 枚举 + RELEASE/PIN/PUB 三收据 + live API 3 值——全离散，无主观面。
- 红即停记录 = 定性节（门名+判定+声明+清单），不是采样点——按 PATTERNS §8 形态完整落档即可审计。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s（quick；hosted run 轮询 / SI 600 s 窗 / pub publish 为机器时间例外，已注明）
- [ ] `nyquist_compliant` 翻转由 Nyquist 审计执行

**Approval:** pending —— seed 由 plan-phase 预置（2026-12-18）；勾选与 `status`/`nyquist_compliant` 翻转由执行回填与 validate-phase §6 判定，本 seed 不预勾。
