---
phase: 33-life-c-6-method-channel
plan: 06
subsystem: contract-docs-and-local-gates
tags: [changelog, readme, concerns-ledger, validation-backfill, golden-gate, api-freeze, lifecycle-soak, LIFE-10]

# Dependency graph
requires:
  - phase: 33-life-c-6-method-channel (33-01..33-05)
    provides: 通道契约行为事实（33-03 守卫 / 33-01 lease）与裁定词汇源（33-DECISIONS §A D2/D3/D4、RULING X9、RULING HOSTED-LEGS）；C-#6 修复提交号（33-01×3 / 33-03×2 / 33-04 6bb69b9）；X9 known-limitation 裁定行
  - phase: 32-life-c-5-mpv-dispose
    provides: golden 本机门禁纪律先例（32-05：run_all.sh + sha256 冻结清单只运行不修改）与 0.1.10 CHANGELOG 节（追加位置）
provides:
  - `packages/mpv_kit_video/CHANGELOG.md` 新建 `## 0.1.10` 节——插件面三条行为变化（三平台零句柄 bad_args 统一、dispose 未知/陈旧 id 干净 no-op 且豁免仅限 dispose、通道契约注释只增）
  - `packages/mpv_kit/CHANGELOG.md` 0.1.10 节追加的 Dart 生命周期面条目（create lease 跨通道往返、dispose 两入口租约契约 D3 语义、在途被拆 create 落回 typed StateError + 纹理回滚）
  - CONCERNS C-#6 行 #6 fixed 处置收口（双防线定性 + 六个修复提交号——todo acceptance sketch 逐字要求兑现）
  - 33-VALIDATION.md Per-Task Map 六行 Task/Status 回填（hosted 表述按 RULING HOSTED-LEGS two-shard basis 对齐 + 32-06 LIFE-EVIDENCE 先例交叉引用）
  - golden 本机门禁证据 `evidence/golden-2026-12-12/golden-run1.log`（本地不提交）——ALL rc=0 + sha256 全 15 OK
affects: [33-07（托管 two-shard 取证——VALIDATION hosted 行按其单次 native-verify run 终更新）]

# Actuals (#2632) — pairs with the plan's `estimate` to calibrate future estimates.
actuals:
  tokens: 4784    # chars/4 over the realized 19135-byte diff (estimate 24000; pure doc edits + gate runs, no exploration overhead)
  tasks: 2
  commits: 2      # MEASURED: git rev-list --count f36e9d8..bb71a06

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "CHANGELOG 只增门禁：git diff 7fcc4ed 的删除行计数（grep '^-[^-]' == 0）双包防护——已发布节文本零触碰"
    - "证据日志契约形制：sha256 段在前、golden 段在后——verify 门的 tail -n 1 == ALL rc=0 决定两段落盘序（32-05 WINDOWS #10 同款矛盾的第二种解法）"
    - "hosted 表述 re-base：三平台 CI 腿主张 → two-shard basis（linux+windows）+ macOS pending(GAP-H2)——RULING HOSTED-LEGS 词汇逐字进 VALIDATION"

key-files:
  created:
    - .planning/phases/33-life-c-6-method-channel/evidence/golden-2026-12-12/golden-run1.log  # 本地不提交
  modified:
    - packages/mpv_kit/CHANGELOG.md
    - packages/mpv_kit_video/CHANGELOG.md
    - packages/mpv_kit/README.md
    - packages/mpv_kit_video/README.md
    - .planning/codebase/CONCERNS.md
    - .planning/phases/33-life-c-6-method-channel/33-VALIDATION.md

key-decisions:
  - "条目用语全部取自 33-DECISIONS §A 裁定关键词：bad_args \"symbols/handle\"（D4 逐字）、discard-and-report / report-and-proceed（D3）、StateError at the create continuation / no new wire error code（D2 state-error-at-create-continuation）——零自造词汇"
  - "LIFE-10 的 green(本机) 标注在 Task 2 四门禁实际落盘后回填（bb71a06）——计划 action e 的「Task 2 落盘后回填」指令被如实执行，不在证据存在前写 green"
  - "hosted 行 pending(hosted) 不标 green；macOS 行 pending(GAP-H2)；托管终更新归属 33-07 的单次 native-verify run（two-shard basis）——must_haves FLAGGED 假设按原文落盘"
  - "mpv_kit_video README 判定结果：存在 dispose 行为描述（usage 注释 + deviceLost 条目）→ 补一句 no-op 语义（不新开生命周期大节）——must_haves truth 2 的「有则一句」分支"

requirements-completed: [LIFE-10]

# Coverage metadata (#1602)
coverage:
  - id: T1
    description: "契约文档面：两包 CHANGELOG 只增条目（裁定词汇）+ README 两句小改 + CONCERNS C-#6 fixed 收口 + VALIDATION 六行回填（hosted two-shard 对齐）"
    requirement: "LIFE-10"
    verification:
      - kind: unit
        ref: "command: 计划 Task 1 verify 全链（D2 行在案、mpv_kit_video 0.1.10 节 + bad_args/no-op/no_texture、mpv_kit lease/StateError、两 CHANGELOG 相对 7fcc4ed 删除行计数 == 0、CONCERNS fixed+handle_lease、VALIDATION 计划号 + pending(hosted) + 无 hosted-legs-final）—— DOCS OK"
        status: pass
      - kind: unit
        ref: "command: 提交只含六个文档文件（git show --stat 941820e：6 files changed, +131/-1，零文件删除）"
        status: pass
    human_judgment: false
  - id: T2
    description: "门禁面：golden 本机门禁（ALL rc=0 + sha256 全 15 OK）+ mpv_kit 全套件（含 api_freeze 反射零变化）+ mpv_kit_video 全测试 + lifecycle soak 单跑——四门禁全绿，证据本地留档零入库"
    requirement: "LIFE-10"
    verification:
      - kind: unit
        ref: "command: 计划 Task 2 verify 全链 verbatim（golden 末行 ALL rc=0、sha256sum -c 15 OK、evidence 索引计数 0、.gitignore 相对 7fcc4ed 零 diff、两包 analyze --fatal-infos 零问题、三日志 All tests passed!）—— TASK2 VERIFY: ALL GATES GREEN"
        status: pass
    human_judgment: false

# Metrics
duration: 14min
completed: 2026-12-12
status: complete
plan_head_before: f36e9d848fc562a4f2fecf33382ee228712e1339
plan_head_after: bb71a06822eee88aac8e08f2ee339bcb15d67652
---

# Phase 33 Plan 06: 契约文档与本地门禁（LIFE-10 收口半边）Summary

**通道契约与租约语义按裁定词汇文档化（两包 CHANGELOG 只增）、CONCERNS C-#6 按 todo sketch 收口为 fixed、VALIDATION 六行按已落盘证据回填且 hosted 表述对齐 two-shard basis；golden ALL rc=0 + sha256 全 15 OK + 两包全套件（含 api_freeze）+ lifecycle soak 四门禁全绿——保护面外科许可的本地闭环条款兑现，渲染面零牵连**

## Performance

- **Duration:** 14 min
- **Started:** 2026-12-12T09:55:49Z
- **Completed:** 2026-12-12T10:10Z
- **Tasks:** 2
- **Files modified:** 6（入库 +132/-2：两 CHANGELOG 只增 21+12 行、两 README 各 +4、CONCERNS 行 #6 改写、VALIDATION 六行回填 + 先例行 + Manual-Only 对齐）；本地证据 golden-run1.log（有意不提交）

## Accomplishments
- Task 1（`941820e`）：`mpv_kit_video/CHANGELOG.md` 新建 `## 0.1.10` 节三条一段式条目（三平台零句柄 `bad_args` "symbols/handle" 统一——Windows 此前缺失检查直接 cast；dispose 未知/陈旧 id 从 `no_texture` 改干净 no-op（Success）、setSize/setIccProfile/stats/debugFrameProbe 保持 `no_texture`（豁免仅限 dispose）；通道契约注释只增、线格式词汇零新增）；`mpv_kit/CHANGELOG.md` 既有 0.1.10 节追加 Dart 生命周期面一条（create lease 跨通道往返 acquire-before-invoke / release 覆盖全部出口；dispose 两入口 D3 语义——异步有界等待超时弃置上报续行、同步上报后照常拆除的诚实边界；在途被拆 create 落回 typed StateError + 纹理回滚，零新线码）
- README 两处一句小改：mpv_kit dispose 段附近补租约语义句（何时等待/何谓弃置上报，指向 0.1.10 CHANGELOG）；mpv_kit_video 判定存在 dispose 行为描述 → usage 块后补 no-op 语义句
- CONCERNS 行 #6：缺陷描述补双防线守卫定性（native 三平台零句柄 bad_args + Dart create-in-flight lease，2026-12-04 用户裁定地址+lease 保留）；引用列补 `handle_lease.dart`；处置 filed → **fixed (Phase 33)** 带六个修复提交号（18a322b / 8136e9e / 02d7944 / 5321793 / 4217317 / 6bb69b9）——todo acceptance sketch「CONCERNS row #6 updated with the fix commit」逐字兑现；既有其它行零触碰
- 33-VALIDATION Per-Task Map 六行回填：Task 列填 33-01..33-06 对应计划号；Status 列——LIFE-07（lease 记账）green(本机)（33-02 出口 7 证据 lease-exit-1 + lease-entry 4 证据）、LIFE-07（native）/LIFE-08 两行/LIFE-09 green(本机 Windows) + ⬜ pending(hosted)（33-07）、LIFE-10 先 pending(本机门禁) → Task 2 落盘后回填 green(本机)（`bb71a06`）；环境列「三平台 CI 腿」改写为「托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2）」（本机 Windows 真实插件段保留）；补 32-06 `RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs` 先例交叉引用行；frontmatter status/nyquist 字段零触碰
- Task 2 四门禁顺序执行全绿（门禁任务零入库改动；四段输出本地留档）：
  1. **golden 本机门禁**：run_all.sh 13 套件 `ALL rc=0` + `sha256sum -c golden-freeze-29.sha256` 全 15 行 OK——渲染面零被牵连的证明（本阶段产品改动面 = 插件入口校验分支 + Dart lease，渲染路径零触碰，门是证明不是仪式）；证据 `evidence/golden-2026-12-12/golden-run1.log`（本地不提交、不加忽略规则）
  2. **mpv_kit 全套件**：analyze --fatal-infos 零问题 + dart test `All tests passed!`（03:06 +260 ~2——api_freeze 反射零变化、C5 已知 cell 记录性 FINDING 原样、failure_injection、handle_lease 两 group 全在内）
  3. **mpv_kit_video 全测试**：analyze --fatal-infos 零问题 + flutter test `All tests passed!`（00:24 +91——lease 受控回包 group 全绿）
  4. **lifecycle soak 单跑**：`-t lifecycle --run-skipped` `All tests passed!`（00:08 +1——1000 create/dispose 循环 RSS 有界）
- Task 2 verify 门 verbatim 复跑全链：`TASK2 VERIFY: ALL GATES GREEN`（evidence 索引计数 0、.gitignore 相对 7fcc4ed 零 diff 双防护门在内）

## Task Commits

Each task was committed atomically:

1. **Task 1: 契约文档（CHANGELOG ×2 / README ×2 / CONCERNS C-#6 / VALIDATION 回填）** - `941820e` (docs)
2. **Task 2: golden 本机门禁 + 两包全套件 + api_freeze + lifecycle soak** - 门禁运行任务，计划明文「本任务无入库改动、不产生 git 提交时如实说明」——四门禁零入库改动属实；唯一入库项是计划 Task 1 action e 明文指令的 LIFE-10 落盘后回填，独立小提交 `bb71a06` (docs)

## Files Created/Modified
- `packages/mpv_kit_video/CHANGELOG.md` - 新建 0.1.10 节，插件面三条（+13）
- `packages/mpv_kit/CHANGELOG.md` - 0.1.10 节追加生命周期面一条（+12，既有条目零改动）
- `packages/mpv_kit/README.md` - dispose 段附近一句租约语义（+5）
- `packages/mpv_kit_video/README.md` - usage 块后一句 no-op 语义（+4）
- `.planning/codebase/CONCERNS.md` - 行 #6 处置 fixed + 双防线定性 + handle_lease 引用（1 行改写，其它行零触碰）
- `.planning/phases/33-life-c-6-method-channel/33-VALIDATION.md`（本提交新建入册）- Per-Task Map 六行 Task/Status 回填 + 环境列 two-shard 对齐 + 先例交叉引用 + Manual-Only 行对齐
- 本地证据 `evidence/golden-2026-12-12/golden-run1.log`（有意未跟踪、未加忽略规则）

## Verification（四门禁 + 双 verify 门）
- Task 1 verify 门：`DOCS OK`（全链一次通过；提交后与 bb71a06 后各复跑一次均 OK）
- Task 2 verify 门：`TASK2 VERIFY: ALL GATES GREEN`（verbatim 全链复跑——golden 末行检查、sha256 15 OK、evidence 零索引、.gitignore 零 diff、两包 analyze + 全套件 + soak + video 全测试）
- 提交卫生：941820e 只含六个文档文件、零文件删除；bb71a06 只含 VALIDATION 一行
- 零 native / 零构建 / 零依赖改动；golden 脚本与冻结清单只运行未修改

## Decisions Made
- 条目用语 = 33-DECISIONS §A 裁定关键词（D2/D3/D4），零自造词汇（T-33-20 mitigate 兑现）
- LIFE-10 green 在证据落盘后回填，不在提交里预写未运行门禁的 green（T-33-21 同纪律）
- hosted 行 pending(hosted)/pending(GAP-H2)，托管终更新归属 33-07（RULING HOSTED-LEGS two-shard basis）
- mpv_kit_video README 走「有则一句」分支（usage 块 dispose 注释即行为描述处）

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] golden-run1.log 两段落盘序与 verify 门 tail 检查互斥**
- **Found during:** Task 2 第一段（golden + sha256 合并落盘后检查末行）
- **Issue:** 按 action 语序（先 golden 后 sha256）落盘时，日志末行是 sha256 的 OK 行而非 verify 门要求的 `ALL rc=0`——32-05 的 WINDOWS #10 记录过同款矛盾
- **Fix:** 两段执行均全绿（首跑 GATE_RC=0、15 OK、零 FAIL）后，按 [sha256][run_all] 序重跑一次合并门禁使日志末行为 `ALL rc=0`——与 32-05 先例的「逐字段合成、零重跑」不同，本解法是重跑（确定性门禁，两次执行均绿，无任何 FAIL 被掩盖）；差异如实记录
- **Files modified:** evidence/golden-2026-12-12/golden-run1.log（本地，不提交）
- **Verification:** 末行 `ALL rc=0`、15 OK、零 FAILED——Task 2 verify 门通过
- **Committed in:** 无入库改动（证据本地）

**2. [Rule 3 - Blocking] 计划指令的 LIFE-10 落盘后回填无对应提交位**
- **Found during:** Task 2 四门禁全绿之后
- **Issue:** Task 1 action e 要求「LIFE-10 → green(本机)——Task 2 落盘后回填」，但 Task 2 明文「本任务无入库改动」；不提交则 VALIDATION 留下悬空未提交编辑
- **Fix:** 回填以独立小 docs 提交落地（bb71a06，仅 VALIDATION 一行）；Task 2 的门禁运行本身保持零入库改动属实
- **Files modified:** .planning/phases/33-life-c-6-method-channel/33-VALIDATION.md
- **Committed in:** bb71a06

**3. [Rule 2 - Missing critical functionality] Manual-Only Verifications 行的托管表述对齐**
- **Found during:** Task 1 VALIDATION 回填
- **Issue:** 计划明文只 mandate Per-Task Map 环境列的「三平台 CI 腿」改写；同文件的 Manual-Only 行仍写「六 Dart 腿 success」——与 RULING HOSTED-LEGS 的 two-shard 现状（四条 Dart 腿 + integration 两腿；macOS pending(GAP-H2)）相抵触，留置会让 33-07 按旧口径取证
- **Fix:** 该行改写为 two-shard 枚举（RULING HOSTED-LEGS 词汇逐字）——文档与裁定一致性（T-33-21）
- **Files modified:** .planning/phases/33-life-c-6-method-channel/33-VALIDATION.md
- **Committed in:** 941820e（随 Task 1）

---

**Total deviations:** 3 auto-fixed（2×Rule 3 blocking、1×Rule 2；零产品影响——全部在文档/证据面）
**Impact on plan:** 无——三项均在对应任务内闭环，两道 verify 门全链通过。

**CONCERNS 处置提交号注记：** 计划明文「33-01 与 33-03 的实现提交短 sha」；落盘清单另含 33-04 的 `6bb69b9`（create-scale 等待界——33-04 SUMMARY 定性的 C-#6 崩溃根因修复、用户授权），提交号可回溯性（T-33-20）优先于最小清单。非缺陷性偏离，随 Task 1 记录。

## Issues Encountered
- 无阻塞问题。golden 门禁两次执行均全绿（见 Deviation #1——纯日志形制问题）；四门禁零非预期失败，未触发「停下汇报」分支。

## User Setup Required

None - no external service configuration required.（本地证据 golden-run1.log 留在 evidence/ 未跟踪目录，按计划「本地不提交、不加忽略规则、不改 .gitignore」；golden 冻结清单与脚本未跟踪状态保持原样）

## Known Stubs

None - 本计划零产品代码改动（文档 + 门禁运行），无占位实现。

## Next Phase Readiness
- 33-07（推送闸门 + 唯一一次 native-verify 派发）：stale_handle_test.dart 已由两腿显式携带（33-04）；VALIDATION hosted 行已按 two-shard basis 标注 pending(hosted)——单次托管 run 落账后由 33-07 对 hosted 行终更新；呈报项含 macOS shard 恢复（用户授权的 .github 决定）
- LIFE-08/LIFE-09 保持 Pending（共享 ID 门——最后一个声明方 33-07 结算）；LIFE-10 本计划收口（本地门禁面即其全部验证面——golden 为本地门禁）
- RESIDUAL (33-04)（sync dispose 入口在途向量）与 X9 known-limitation 均已落盘，33-07 呈报时可引用

## Self-Check: PASSED

- SUMMARY 文件在案（.planning/phases/33-life-c-6-method-channel/33-06-SUMMARY.md）
- 六个入库文件在案（两 CHANGELOG / 两 README / CONCERNS / VALIDATION）
- 两个提交均为 HEAD 祖先（941820e、bb71a06）
- commits 实测 = 2（rev-list f36e9d8..bb71a06）；零文件删除；plan_head_before=f36e9d848fc562a4f2fecf33382ee228712e1339 / plan_head_after=bb71a06822eee88aac8e08f2ee339bcb15d67652
- evidence/golden-2026-12-12/golden-run1.log 在案且零入库（git ls-files 计数 0）

---
*Phase: 33-life-c-6-method-channel*
*Completed: 2026-12-12*
