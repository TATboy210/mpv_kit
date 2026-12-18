---
phase: 36-rel
plan: 02
subsystem: release-engineering
tags: [REL-04, release-gate, v0.1.10, hosted-dispatch, gate-red, stop-and-report]
requires:
  - 36-01 完成树（候选 HEAD `5aa0b06`：REL-03 编辑 + 0.1.10 bump + SI 采样与用户裁定在档）
  - 五期 VERIFICATION（31-35）+ 35-VALIDATION Per-Task Map（读账对象）
  - golden 两门 + PATCH-DRIFT 门（run-only 复验命令先例 35-04-SUMMARY:65）
provides:
  - "发布门证据链 36-GATE.md：§0 推送收据 / §1 hosted 三面收据串（run id + headSha + 逐腿归因）/ §2 本地门禁 + 两树 / §3 一致性 + 互等 / §4 十项 verdict 表 / §5 红项处置链（SI override 逐字 + 停下汇报记录）"
  - "hosted attempt-1 记录：release 干跑 run 50329059017（publish=skipped 断言成立——if 门 :381 无 tag 面 + 零 Release 泄漏）、flutter-plugin run 50329068648（3/3 腿全绿，35-04-SUMMARY:112 hosted 移交行闭合）、native 重派 run 50329076685（裁定 f else 分支——50307077566=failure 不可引用）"
  - "红项环境归因呈报（用户裁定面）：linux-arm64 thumbnail_test T0 lavfi-duration 0.0（WINDOWS row 23 同签名族 ×2 run）、macos-x64 brew link 冲突（row 22 同族，产品构建面四步全 success）、macos-arm64 零步 infra cancelled"
affects:
  - 36-03（不启动——GATE: RED 不满足其 T2 前置 :138「PASS 或 RED-user-override」；红项处置与重派授权归用户）
  - WINDOWS.md 新行登记（deferred——本计划不越权写 row 24+）
tech-stack:
  added: []
  patterns:
    - "hosted 门禁判定 attempt-1 诚实纪律（红 = 门禁输入，零重跑择优；环境归因呈报不自主放行）"
    - "干跑面 publish=skipped 的 overdetermined skip 如实注记（if 门 + needs 红腿并存）"
key-files:
  created:
    - .planning/phases/36-rel/36-GATE.md
    - .planning/phases/36-rel/36-02-SUMMARY.md
  modified:
    - .planning/phases/36-rel/36-VALIDATION.md
decisions:
  - "50307077566 不可引用（conclusion=failure 违背三重引用前提）→ 按计划 T1 步 4 明文 else 分支在候选 HEAD 恰一次重派 native-verify（非重跑择优——不同 run 不同 attempt）"
  - "GATE 聚合 = RED 而非派发令预期的 RED-user-override：SI 裁定只覆盖门禁项 ⑨；hosted attempt-1 产生新红（①③）不在任何裁定覆盖面——红即停纪律照走，36-03 不启动"
  - "收据串诚实形态：RELEASE-DISPATCH-DRYRUN 记 legs=3success/1cancelled/2failure（计划模板的 legs=6 green 被 attempt-1 事实证伪，捏造即违 T-36-06）"
  - "WINDOWS.md 新行（arm64 T0 数据点 ×2 + brew/macOS-infra 面）不在本计划 files 授权面——deferred 给编排方/用户（6933e0d row 23 同为用户提交先例）"
metrics:
  duration: ~2.7h（15:37–18:2xZ；其中 ~2.4h 为 hosted run attempt-1 等待——macos-x64 腿 brew 步独占 81 min）
  completed: 2026-12-18
  tasks: 3/3
status: complete
actuals:
  tokens: 4300      # chars/4 over realized diff（155+ 行 / GATE 20.1K chars + VALIDATION 回填 + 本 SUMMARY；估算 55000 为 planning 期全上下文口径，如实记录实现面）
  tasks: 3
  commits: 2        # MEASURED: git rev-list --count 5aa0b06..HEAD @SUMMARY 时点 = 2（51963ff 骨架 + 9f9764d 门禁证据；final metadata 提交在 SUMMARY 之后落，不在本测量窗——36-01 同口径）
plan_head_before: 5aa0b06ce69bdf1792e6b94fc70ad0603c502d8a
plan_head_after: 9f9764de95340b37ff4cf11200ceaf33364f99f8
---

# Phase 36 Plan 02: 发布门（REL-04 门禁半边）Summary

**发布门判定落档 `GATE: RED`——hosted 三面 attempt-1 证据（干跑 publish=skipped 成立、flutter-plugin 全腿绿、native 重派红）+ 本地门禁全绿 + SI 裁定 override 并入；红项（①③）停下汇报在案，36-03 不启动，对外发布动作（tag/Release/pin/pub）零执行。**

## Task Status

| Task | Name | Commit | Files | 验证 |
|------|------|--------|-------|------|
| 1 | 分支推送 + hosted 三面 dispatch | `51963ff`（骨架）+ `9f9764d`（证据） | 36-GATE.md §0/§1 | 三收据串各恰一 + publish=skipped 断言 + push 零触发面实证 |
| 2 | 本地门禁复验 + 两树关系 | `9f9764d` | 36-GATE.md §2 | golden ALL rc=0 + sha 15/15 + PATCH-DRIFT OK + FIVE-VERIFICATION + TWO-TREE 空 diff |
| 3 | 发布门判定（SI 并入） | `9f9764d` | 36-GATE.md §3-§5 + 36-VALIDATION | GATE 收据串恰一 + 十项表 + SI-SAMPLE 在档 + 分界注记 |

（三任务共写同一证据文档，hosted run 完结时点横跨任务窗——以单一证据提交 `9f9764d` 收口，任务级收据在上表分行如实标注。）

### Task 1 收据（推送 + hosted 三面）

- **推送:** `6933e0d..51963ff`（3 提交：dc9e3a7 + 5aa0b06 + 骨架 51963ff）；push 前 origin=6933e0d/unpushed=2，push 后 origin tip `51963ff`/unpushed=0。**push 零触发面实证**（PATTERNS 分支核对节逐字）：push 后 `gh run list` 零 push 触发 run。
- **release 干跑 run `50329059017`**（attempt 1，workflow_dispatch @51963ff，15:40:07→18:01:15Z）：**publish=skipped 断言成立**（if 门 :381 ref 非 tag 不触发 + needs 红腿 skip 并存——overdetermined 如实注记；`gh release list` v0.1.9 仍 Latest，零 Release 泄漏，T-36-05 缓解面过）。六腿：windows ×2 + linux-x64 = **success**（构建+打包+Dart matrix 全绿）；**linux-arm64 = failure**（Dart tests 348/1——`thumbnail_test.dart` T0 track-list probe lavfi-duration 0.0，Expected >0/Actual 0.0——WINDOWS row 23 同签名环境族）；**macos-arm64 = cancelled**（steps=[] 零步执行，三 job `fail-fast: false` 实证排除 sibling 取消——infra 面）；**macos-x64 = failure**（`Install ffmpeg CLI (sample generation only)` 步 brew link 冲突 `/usr/local/bin/idle3.15 already exists`——WINDOWS row 22 同族 runner image 面；**该腿产品构建面四步全 success**：toolchain/deps/FFmpeg+libmpv/Package and audit 16:39:48Z 全绿，红仅样本生成步）。门禁项 ① = RED。
- **flutter-plugin run `50329068648`**（attempt 1，15:40:10Z，~9 min）：**conclusion=success，3/3 腿全绿**——linux 腿（analyze/test + INT-2 opengl forced-bundle 腿绿）+ windows 腿（ANGLE ban audit D3D-02 + INT-1 d3d11 forced-bundle 腿绿）+ macos 腿（analyze/test；INT 步平台条件 skipped 如实记）。裁定 e 全腿闭合达成——**35-04-SUMMARY:112 hosted 移交行据此闭合**（三平台 hosted 零运行 → FLUTTER-PLUGIN-DISPATCH + 干跑腿 + NATIVE-FACE 三串闭合）。门禁项 ② = GREEN。
- **native 面 run `50329076685`**（attempt 1，裁定 f else 分支——50307077566 已完结 **conclusion=failure**（headSha=16d03d3 核对），三重引用前提不成立 → 计划明文路径在候选 HEAD 恰一次重派，15:40:12→18:00:31Z）：**conclusion=failure**——7 个 gating job 全绿（patch-drift/sanitizers/hwdec/linux-x64/macos-15/windows ×2；linux-x64 T0 上轮红本轮未复发）、flutter-video-coverage/integration-test 条件 skip、**linux-arm64 = failure**（同 T0 测试 `propertyUnavailable @ get_property(duration)`——row 23 环境族 arm64 复现）、macos-15-intel(true) record-only 腿按设计红（row 22 非门禁）。门禁项 ③ = RED（conclusion=failure 不满足收据前提）。本 face 不替代六目标门（prohibition 3）。

### Task 2 收据（本地门禁 + 两树，run-only 零写面）

- `GOLDEN-REVERIFY: ALL rc=0`——`bash build/phase24/goldens/run_all.sh` 末行（35-04:65 同命令复跑；T2 verify 二次复跑同绿）。
- `GOLDEN-SHA256: 15/15 OK`——`sha256sum -c golden-freeze-29.sha256` 零非 OK 行。
- `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`——经 relay（200 可达；relay-unreachable-halt 前提满足）。
- `FIVE-VERIFICATION: 5/5 green`——31/32/33/34/35 前置 `status: passed` ×5（零重跑读账）；34/35 正文 PASSED-WITH-PENDING 如实注记（35 hosted pending = 本计划 §1 ②闭合；35 §9 PROVISIONAL = 用户裁定处置）；35-VALIDATION Per-Task Map 五行 ✅ green 核对一致。
- `TWO-TREE: product-face diff empty`——`git diff 0f232c6..HEAD --stat -- native packages/*/lib example/lib tools` 输出空；两树差异（release.yml REL-03 + README/CHANGELOG/pubspec REL-05 + .planning 文档）全在 golden 面之外如实注记。

### Task 3 收据（verdict 聚合 + SI 并入）

- `VERSION-EQUALITY: 3 x 0.1.10` + `CONSISTENCY: all invariants hold`（当日重跑）。
- 十项门禁表落档（§4）：②④⑤⑥⑦⑧⑩ GREEN、⑨ RED-user-override（裁定「方案 a」逐字 §5.1）、**①③ RED**。
- **Verdict 收据串恰一：`GATE: RED`**——停下汇报记录节完整（§5.2，35-BASELINE :183-191 形态：门名+判定+汇报声明+未调参未重跑声明+停在门前+未执行步清单+git/gh 快照）；12 项清单分界注记在档（{1,2,3,11,12}+SI 本门，{4..10} 归 36-03 T3 当面——本次 36-03 不启动）。

## Deviations from Plan

### [计划内路径，非偏离] 50307077566 failure → 裁定 f else 分支执行

- **Found during:** Task 1 步 4
- **Issue:** 派发令假设 50307077566（@16d03d3）conclusion=success 可引用——执行时点实证 = **failure**（linux-x64 T0 lavfi 0.0 + macos-15-intel record-only；WINDOWS row 23 在档）。
- **处置:** 计划 T1 步 4 明文 else 分支（「否则……候选 HEAD 重新 dispatch」）恰一次执行 = run 50329076685。计划文本与执行零冲突；偏离的是派发令摘要的预期，不是计划。
- **Commit:** 9f9764d

### [派发令预期证伪，纪律照走] 聚合 verdict = GATE: RED（非 RED-user-override）

- **Found during:** Task 3
- **Issue:** 派发令裁定「SI 项 = RED-user-override + 其余 GREEN → 聚合 RED-user-override」的前提「其余 GREEN」被 hosted attempt-1 证伪：门禁项 ①（release 六腿 2 failure + 1 cancelled）与 ③（native conclusion=failure）为新红，**不在 SI 裁定覆盖面内**。
- **处置:** 按 ROADMAP:728 + 计划红即停纪律：GATE: RED + 停下汇报记录（§5.2）+ 36-03 不启动。红项环境归因（row 22/23 runner-image 族）如实呈报，例外归类/加固/重派授权归用户裁定——零自主放行（P33 INFRA-UNMEASURED 先例；T-36-08）。
- **Commit:** 9f9764d

### 过程注记（非任务面）

后台轮询器两次被运行环境终止（~1h 上限；第二次以 55 min 自限脚本规避）——等待期间进度均即时落档，零信息丢失；hosted run 判定始终 = attempt 1，轮询行为不构成重跑。

## Known Stubs

无——本计划零产品代码改动（diff 仅 `.planning/phases/36-rel/` 两文档），零占位实现。

## Threat Flags

无新增面——dispatch 干跑零 Release 泄漏（T-36-05 断言过）；每 run 收据带 id+conclusion+headSha（T-36-06 缓解面）；relay 全程可达（T-36-07 未触发）；红门零硬闯（T-36-08——GATE: RED 停在门前）。

## Deferred Issues

- **WINDOWS.md 新行登记**（arm64 T0 数据点 ×2 + macos brew/macos-arm64 cancelled 面待归类）——`.planning/WINDOWS.md` 不在本计划 `files_modified` 授权面，登记归编排方/用户（6933e0d row 23 同为先例形态）。36-GATE.md §5.2 已含全部材料。
- **红项处置四候选**（T0 test-shape hardening / brew 步加固 / macos-arm64 runner 复核 / 处置后重走本门的重派授权）——全部归用户裁定，见 36-GATE.md §5.2。
- **REL-04 保持 open**——发布链半边（tag→Release→pin→pub）因 GATE: RED 未启动；REQUIREMENTS.md 零翻转。

## 全计划验证（plan `<verification>` 对照）

- Task 1：三收据串各恰一 ✓ + publish=skipped 在档 ✓ + run id/headSha/时点全在档 ✓ + origin tip 记录 ✓；红腿如实入 §1 表 + §5.2 ✓（attempt-1 零重跑 ✓）
- Task 2：golden ALL rc=0 ✓ + 15 行全 OK ✓ + PATCH-DRIFT OK ✓ + 两树 diff 空证明 ✓ + 五期 VERIFICATION 读账 ✓；run-only 零写面 ✓（build//native//golden 产物零触碰）
- Task 3：GATE 收据串恰一（RED）✓ + SI item 在档（SI-SAMPLE 逐字 + RED-user-override §5.1）✓ + VERSION-EQUALITY 收据 ✓ + 停下汇报记录节完整（§5.2）✓
- 全计划：`git status` 复核——本计划只新建/修改 `.planning/phases/36-rel/` 两文档（GATE.md 新建 + VALIDATION 回填）；`.planning/tmp/36-rel/gates-3602/` 日志 gitignore 不入库 ✓；零产品文件触碰 ✓（diff 5aa0b06..HEAD 仅 .planning 两文档，+153/−1）

## Commits

- `51963ff` — docs(36-02): release-gate evidence skeleton — pre-push planning-doc commit per T1 step 1
- `9f9764d` — docs(36-02): release gate evidence — hosted three-face attempt-1 + local gates; GATE: RED verdict + stop-and-report

## Self-Check: PASSED

- 创建文件在案：36-GATE.md ✓ / 36-02-SUMMARY.md ✓。
- 提交在案（HEAD 祖先）：51963ff ✓ / 9f9764d ✓。
- 关键内容在案：GATE 收据串恰一（`GATE: RED`）✓；三 dispatch run id（50329059017/50329068648/50329076685）✓；SI-SAMPLE 引用 ✓。
- ledger 测量：`plan_head_before` = 5aa0b06ce69bdf1792e6b94fc70ad0603c502d8a；`commits` = `git rev-list --count 5aa0b06..HEAD` = **2** @SUMMARY 时点（51963ff + 9f9764d；final metadata 提交在测量窗之后，36-01 同口径）。
