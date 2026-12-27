---
phase: 33-life-c-6-method-channel
plan: 07
subsystem: hosted-evidence
tags: [native-verify, single-dispatch, push-gate, ci-ledger, red-leg, LIFE-07, LIFE-08, LIFE-09, GAP-H2, windows-runner-image, X9, two-shard]

# Dependency graph
requires:
  - phase: 33-life-c-6-method-channel (33-01..33-06)
    provides: 整阶段尖端（lease 原语 + 三平台守卫 + 故障测试 + X9 仪器 + 文档门禁）与本地门禁数字（呈报材料）；33-DECISIONS §A/§X9 前置裁定
provides:
  - 33-DECISIONS.md §B：推送闸门记录与 `- RULING PUSH: approved @6080ba74ec1655bafd2201471540b0d02434fa7b`（用户原话「approved 6080ba7（推荐）」，2026-12-12）——机器可读裁定行
  - 本阶段唯一一次 native-verify 派发的诚实台账 `evidence/ci/ci-runs.txt`（本地不提交）：run 48962727631 attempt=1 conclusion=failure，逐 job 结论、leg-red ×2、gaph2-datapoint ×1、证据行逐字（lease-entry ×12、X9-PROBE ×8、X9-FINDING ×2、stale-handle ×0）、verify=/remote= 对账一致
  - LIFE-07 的 linux ×2 托管租约证据（8 行 lease-entry-1 = 2 腿 × 4 scenario）+ macos-15 红利 4 行（os=macos，记录不门禁）；X9 跨平台定性数据点（linux-arm playing 崩 -6、macos-15 idle 崩 -6）
  - WINDOWS.md 第 14 条（unrun-verify）：本次红腿与恢复路径的跨阶段登记
affects: [用户裁定（LIFE-07/08/09 达成 + .github 修复选项）；后续阶段（windows DLL staging / macos shard 恢复 → 重走推送闸门 → 新一次派发）；/gsd:verify-work]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 4400    # chars/4 over realized diff（§B 47 行 + WINDOWS #14 密排行 + 本 SUMMARY；台账与监听日志本地不入库）
  tasks: 2
  commits: 2      # MEASURED: git rev-list --count 6080ba7..HEAD after final docs commit（be649bd + closing docs）

commits: 2
plan_head_before: 6080ba74ec1655bafd2201471540b0d02434fa7b
plan_head_after: be649bd029630c88e184074946f6844a8fbfb029   # at SUMMARY write (ruling commit); closing metadata commit follows

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "红腿诚实记账两半：数据行照常逐字摘录 + leg-red 行同入账——台账不因红腿缺失数据而省略已产出证据"
    - "监听参数适应：后台 watcher 被外部终止后改 25 分钟分段链式续监听（ verdict 纪律不变：结论只读一次）"
    - "日志摘录剥离 GitHub 采集时间戳前缀（32-06 台账同款）；证据行 JSON 内容逐字保留"

key-files:
  created:
    - .planning/phases/33-life-c-6-method-channel/33-07-SUMMARY.md
    - .planning/phases/33-life-c-6-method-channel/evidence/ci/ci-runs.txt  # 本地不提交
  modified:
    - .planning/phases/33-life-c-6-method-channel/33-DECISIONS.md   # §B + RULING PUSH 行（be649bd）
    - .planning/WINDOWS.md   # frontmatter 计数 + JSON 第 14 条
    - .planning/ROADMAP.md
    - .planning/STATE.md

key-decisions:
  - "RULING PUSH approved @6080ba7（用户回显短 sha 解析 40 位与闸门时 HEAD 相等）——推送、派发、台账全部按该许可执行；批准后只追加触及 .planning/ 的 be649bd"
  - "红腿处置走计划预设分支：windows ×2 红腿 + integration 跳过 → 不 rerun、不重推、不改 workflow；LIFE-07/08/09 达成不自行宣告，裁定交用户（shared-ID 门保持 Pending，REQUIREMENTS.md 零改动）"
  - "macos-15 本轮 SUCCESS（历史上 CANCELLED-prone 的腿首次绿）——其 4 行 os=macos lease-entry 与 X9 数据点按 RULING HOSTED-LEGS 逐字记录不门禁；VALIDATION hosted 行状态更新同交用户裁定"
  - "X9 FINDING 行（linux-arm playing 崩 -6 / macos-15 idle 崩 -6）按 D5/RULING X9 记录为定性数据点、零缺陷登记——证实孤儿构造在部分托管平台可产生可检出崩溃（检出力边界的正向印证），known-limitation 定性不受影响"

requirements-completed: []  # LIFE-07/08/09 shared-ID gate stays Pending — hosted gate unmet (windows x2 red, integration x2 skipped); attainment ruling routes to the user

# Coverage metadata (#1602)
coverage:
  - id: T1
    description: "推送闸门：§B 呈报材料（整阶段清单/保护面审计/本地门禁数字/四类风险含 GAP-H2 知情项）→ 用户批准 → RULING PUSH 落盘 + 提交 be649bd → Task 1 verify 全链 GATE OK"
    requirement: "LIFE-08"
    verification:
      - kind: other
        ref: "command: Task 1 verify verbatim（§B 在案、RULING 行正则、零令牌明文、待推送零 evidence 路径、批准 sha 是 HEAD 祖先）—— TASK1 GATE OK"
        status: pass
    human_judgment: true
    rationale: "blocking-human 推送许可由用户按闸门时审阅的尖端 sha 裁定（原话「approved 6080ba7（推荐）」）；执行器只做解析、断言与落盘"
  - id: T2
    description: "唯一派发与取证：前置断言（A..HEAD 仅 .planning/、分支、产品路径零未提交、FF 断言）→ 快进推送 e6c0a39..be649bd → 一次 gh workflow run → 有界监听 → 结论只读一次（attempt=1 failure）→ 全日志落 .planning/tmp → 证据逐字入台账 → Task 2 verify 按设计不通过（红腿分支）+ 无条件防护门全绿"
    requirement: "LIFE-08"
    verification:
      - kind: other
        ref: "command: Task 2 verify（头行 success 检查按设计失败——fails_when 红腿分支）+ 防护门（evidence 零索引、零令牌形态、.gitignore 零 diff、verify=/remote= 与 headSha/T 相等）全绿"
        status: pass
    human_judgment: true
    rationale: "门禁腿集未全绿是托管事实而非执行缺陷；计划的 red-leg 终态 = 数据入账 + job-red 入账 + 达成裁定交用户——本 SUMMARY 即按该分支收口"

# Metrics
duration: 1h54min
completed: 2026-12-12
status: complete
---

# Phase 33 Plan 07: 推送闸门与唯一一次托管派发 Summary

**整阶段尖端经用户批准（「approved 6080ba7（推荐）」）快进推送并派发本阶段唯一一次 native-verify（run 48962727631，attempt=1）——门禁腿集红：windows ×2 在原生 render_vk smoke 步骤 8/21 套件 0xc0000135 复发（WINDOWS #11/#12 runner-image 类，phase 零 native/ 触碰）、integration-test 跳过（两腿未跑、stale-handle 托管行 = 0）；linux ×2 全绿给出 LIFE-07 的 8 行租约证据、macos-15 首次绿出 4 行 os=macos 红利行（记录不门禁）；全部证据行逐字入本地台账、leg-red/gaph2-datapoint 诚实入账、零 rerun——LIFE-07/08/09 达成裁定与 .github 修复选项交用户**

## Performance

- **Duration:** 1h54min（10:16Z 执行开始 → 12:10Z 收口；run 本身 10:21:53Z 派发 → ~12:00Z 完成，99 min）
- **Tasks:** 2（Task 1 推送闸门批准闭环；Task 2 按红腿分支收口）
- **Files:** 入库 1 提交（be649bd：DECISIONS §B + RULING 行，47 行只增）+ 收口 docs 提交（本 SUMMARY + WINDOWS #14 + ROADMAP/STATE）；本地证据 `evidence/ci/ci-runs.txt`（49 行，有意不提交）、整份日志 `.planning/tmp/p33-final.log`（17,478 行，gitignored）

## Accomplishments

- **Task 1（推送闸门）**：呈报材料备齐——27 个待推送提交逐文件清单（45 文件 +6341/−324）、保护面审计全绿（`native/`/`tools/` 零改动；`.github` 恰 33-04 两腿加行、macos 死分支零触碰；待推送零 evidence 路径；产品路径零未提交）、本地门禁数字（两包全套件绿 / golden ALL rc=0 + 15 OK / soak 绿 / stale-handle 本机 5 行 / X9 两细胞存活 / api_freeze 零变化）、四类风险含 GAP-H2 知情项——§B 落盘后检查点呈报；用户答复「approved 6080ba7（推荐）」→ 短 sha 解析 40 位与闸门时 HEAD 相等 → `- RULING PUSH:` 行落盘 → 提交 `be649bd` → **Task 1 verify 全链 TASK1 GATE OK**
- **Task 2（唯一派发）**：五项前置断言全绿（批准 sha 祖先、A..HEAD 仅 `.planning/`、分支 feat/mpv-master-upgrade、产品路径零未提交、§A 五 DECISION + RULING HOSTED-LEGS + RULING X9 在案、FF 断言 origin=e6c0a39 祖先）→ 快进推送 `e6c0a39..be649bd`（无 force 无 tag；ls-remote 复核远端尖端 = be649bd）→ **恰好一次** `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` → run 48962727631 定位（headSha = T）→ 有界后台监听（110 分钟上限指令；watcher 被外部终止一次后 25 分钟分段链式续监听——run 纪律不受影响）→ **结论只读一次**：attempt=1、conclusion=failure、headSha=be649bd → 全日志 17,478 行落 tmp → 证据行逐字摘录 → 台账 49 行落盘（本地不提交）
- **台账内容（诚实两半齐全）**：头行（attempt=1 conclusion=failure purpose=phase33-single-dispatch）、11 个 job 行（含 macos 腿）、`leg-red` ×2（windows 两腿——失败步骤原文：`mpv_kit_native_tests:render_vk_smoke FAIL … (exit status 3221225781 or 0xc0000135)`、8/21 套件 0xc0000135、Dart 未达）、`gaph2-datapoint` ×1（macos-15-intel brew link 失败、零 Dart 输出）、证据行逐字（lease-entry ×12 = linux 8 + macos 4；X9-PROBE ×8、X9-FINDING ×2；**stale-handle ×0**——显式注记行说明 integration 跳过）、`verify=`/`remote=` 对账两行相等（均 = be649bd）

## 托管结局（判读——SUMMARY 判读项逐条）

| 门禁腿集 | 结论 | 产出 |
|---|---|---|
| linux (ubuntu-24.04) Dart 腿 | success | lease-entry ×4（四 scenario 齐）+ X9-PROBE ×4（两遍、全 exit 0） |
| linux (ubuntu-24.04-arm) Dart 腿 | success | lease-entry ×4 + X9-PROBE ×3 + **X9-FINDING ×1（playing 崩 -6，libmpv.so+0xc67a8）** |
| windows (windows-2025) Dart 腿 | **failure** | 原生 render_vk smoke 步骤 8/21 套件 0xc0000135；Dart 未达、零 Dart 输出 |
| windows (windows-11-arm) Dart 腿 | **failure** | 同签名同套件族（Ok 10/Fail 8/Skipped 3）；Dart 未达 |
| integration-test linux 腿 | **skipped** | 未运行——stale-handle 行 = 0 |
| integration-test windows 腿 | **skipped** | 未运行——stale-handle 行 = 0 |
| macos (macos-15)（记录不门禁） | success | lease-entry ×4（os=macos）+ X9-PROBE ×1 + **X9-FINDING ×1（idle 崩 -6，mp_play_files/core_thread）** |
| macos (macos-15-intel)（记录不门禁） | failure | brew link 失败（零 Dart 输出；32-06 #11 同类） |

- **A3 平台对照（stale-handle 码值/message 三方核对）**：**未执行**——托管行 = 0（integration 两腿未跑）；本机 Windows 段（33-04 的 5 行双绿）仍是该防线唯一证据；VALIDATION 的 `pending(hosted)` 状态**保持不变**
- **LIFE-07 租约证据**：linux 归属 8 行 ✓（2 腿 × 4 scenario，D3 矩阵逐字）；windows 归属 0 行（腿红在 Dart 之前的原生步骤）；macOS 4 行红利（记录不门禁——历史上 CANCELLED-prone 的 macos-15 本轮首次绿）
- **X9 对照对 §X9 定性的印证**：FINDING 行证实孤儿构造在部分托管平台（linux-arm playing、macos idle）**能**产生可检出崩溃（-6 SIGABRT）——这是检出力边界（「无可检出崩溃 ≠ 安全」）的正向印证，与 32-06 F3 家族（I-helper 同签名）互证；按 D5/RULING X9 零缺陷登记，known-limitation 定性不变
- **GAP-H2 去向**：integration shard 与 macOS 的解耦使 stale-handle 托管行完全依赖 windows 腿——windows 红腿即两腿皆空；恢复路径 = 用户授权的 `.github` 改动（windows 依赖 DLL staging 按 32-06 #12 呈报过的选项 + macos shard 恢复），本计划绝不自行执行

## Task Commits

1. **Task 1: 推送闸门裁定落盘（§B + RULING PUSH approved）** - `be649bd` (docs)
2. **Task 2: 唯一派发与取证** - 门禁运行任务，红腿分支无入库产品改动；台账本地不提交（计划明文）；收口 docs 提交见下（SUMMARY + WINDOWS + ROADMAP/STATE）

## Verification

- Task 1 verify：**TASK1 GATE OK**（§B 在案、RULING 行形状、零令牌明文、零 evidence 路径、批准 sha = HEAD 祖先）
- Task 2 verify：头行 success 检查**按设计不通过**（conclusion=failure——计划 fails_when 明文「红腿（门禁腿集内）时本验证门按设计不通过——数据已入账、停下汇报，达成裁定交用户」）；门禁腿集枚举 EXP=6 结构检查通过；**无条件防护门全绿**：evidence 零索引、台账零令牌形态字符串、`.gitignore` 相对 7fcc4ed 零 diff、`verify=`/`remote=` 对账相等（= headSha = T = be649bd）
- 派发纪律：`gh workflow run` 恰一次（run list 复核该 tip 仅此一个 run、无 push 事件伴生 run）、attempt=1、结论只读一次、**零 rerun 零重推零 workflow 改动**
- 会话噪声（`.claude*`/`.mimosa*`/`.mcp.json`）未触碰未提交；`GITHUB_PERSONAL_ACCESS_TOKEN` 未打印未落盘（gh 用既有登录态，未走 GH_TOKEN）

## Decisions Made

- 推送许可严格按用户回显短 sha 落盘（解析失败/不等即不落盘再呈——本轮解析相等，一次通过）
- 监听超参数：协调者指令 110 分钟上限 > 计划的 ~30 分钟预估；watcher 被外部终止后改 25 分钟分段链式（verdict 纪律不变）
- 日志摘录剥离 GitHub 采集时间戳前缀（32-06 台账先例同款）；证据 JSON 内容逐字
- 零产品路径改动——本计划的红腿不触发任何测试/守卫/workflow 调整（T-33-25 mitigate 兑现）

## Deviations from Plan

**None - plan executed exactly as written on its prescribed red-leg branch.**（监听分段与时间戳剥离是环境适应注记，非计划偏离；计划 Task 2 fails_when 明文预设本轮形态：门禁腿集红 → 数据入账 + job-red 入账 + 裁定交用户 + 本验证门按设计不通过。）

## Issues Encountered

- 后台 watcher 在 58 分钟处被宿主终止一次（非 run 失败）——分段续监听后正常收割
- windows ×2 红腿 = WINDOWS #11/#12 runner-image 类确定性复发（8/21 套件 0xc0000135，与 32-06 两轮红腿同套件族；48589215323 在同一 workflow 上绿过；phase 33 推送零 native/ 改动——闸门审计在案）
- macos-15-intel brew link 失败（32-06 #11 同类；macos pool flakiness = GAP-H2 既有记录）

## User Setup Required

None - 推送与派发经既有 gh 登录态与本地代理 `http://127.0.0.1:7897` 完成（用户此前确认的环境），零新配置。

## 路由给用户的裁定（本计划的停报出口）

1. **LIFE-07/08/09 达成裁定**：two-shard 门未满足（windows ×2 红、integration ×2 跳过、stale-handle 托管行 = 0）；linux ×2 租约证据与 macos 红利行已在案。共享 ID 门保持 Pending，REQUIREMENTS.md 零改动。
2. **保护面修复选项（均需用户授权，绝不自执行）**：(a) windows 原生测试的依赖 DLL staging（32-06 #12 呈报过的 `.github` 选项——本次同一签名第三次复发）；(b) macos integration shard 恢复（GAP-H2 恢复路径：matrix 条目 + needs + macos 分支加行一起）；任何 `.github` 改动后需**重走推送闸门**并做**新一次派发**（本阶段的单次派发预算已消费）。
3. **X9 跨平台数据点**：linux-arm playing 崩 -6 与 macos idle 崩 -6（F3 家族签名）入账为 known-limitation 的定性补充；是否影响 RULING X9 的表述由用户裁定（执行器判读：不改变 known-limitation 定性——崩溃发生在人造孤儿构造内，非产品路径）。
4. RESIDUAL (33-04)（sync dispose 入口在途向量）仍留未来裁决，与本次红腿互不影响。

## Known Stubs

None - 本计划零产品代码改动（裁定落盘 + 托管取证 + 台账），无占位实现。

## Next Phase Readiness

- 修复选项落定后：`.github` 授权改动 → 重走 33-07 形态的推送闸门（新 §B 行或修订行）→ 新一次派发补两腿 stale-handle 与 windows 租约证据 → VALIDATION `pending(hosted)` 行终更新 → 阶段进 `/gsd:verify-work`
- 本地门禁链完整不受影响：SC4（golden/套件/soak/api_freeze）全绿在案，LIFE-10 已由 33-06 收口

## Self-Check: PASSED

- SUMMARY 文件在案（.planning/phases/33-life-c-6-method-channel/33-07-SUMMARY.md）
- be649bd 为 HEAD 祖先（git merge-base --is-ancestor）；台账 `evidence/ci/ci-runs.txt` 在案且零索引（git ls-files 计数 0）；WINDOWS.md 第 14 条在案
- commits 实测：rev-list 6080ba7..HEAD = 2（be649bd + 收口 docs）；plan_head_before=6080ba74ec1655bafd2201471540b0d02434fa7b / plan_head_after=见收口提交
- verify=/remote= 对账相等（be649bd）；attempt=1；零 rerun（gh run list 该 tip 仅 48962727631 一个 run）

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
