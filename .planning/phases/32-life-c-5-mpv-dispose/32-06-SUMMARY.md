---
phase: 32-life-c-5-mpv-dispose
plan: 06
subsystem: ci-evidence
tags: [push-gate, native-verify, single-dispatch, red-leg-honesty, c5-block-1, c5-probe-1, c5-finding, t-block, macos-slow-leg, dll-not-found, evidence-local]

# Dependency graph
requires:
  - phase: 32-life-c-5-mpv-dispose
    provides: "§B 四条 RULING（T-BLOCK blockTargetUs=90000 factor=10 caveat=macos-linux-unmeasured）+ §F2/§F3 机制事实 + 32-04 v1+v3 载体（阻塞门常量与 c5-block-1 schema）+ 32-05 注入组/golden 本机门禁 + 闸门 A 两次 hold 的重走纪律"
  - phase: 31-flke-playlist
    provides: "31-05 先例：推送闸门形制、workflow_dispatch 单次派发、command grep -a 摘录、verify=/remote= 只读对账、infra 取消签名"
provides:
  - "闸门 C 呈报与裁定落盘（32-DECISIONS.md §C + RULING PUSH approved @8315091，e0715fb）：整阶段尖端 37 提交逐文件呈报、保护面零触碰核验（native/tools/.github/mpv_kit_video/mpv_kit_libs 零 diff vs 5fa95f7）、证据预检干净"
  - "本阶段唯一一次对外动作的完整留痕：快进推送 9c74e55..e0715fb（无 force、无 tag）+ 唯一一次 gh workflow run native-verify.yml（run 48805988907，headSha==T，attempt=1，零 rerun）"
  - "红腿诚实台账 evidence/ci/ci-runs.txt（本地不提交，72 行）：attempt=1 conclusion=failure 头行 + 11 job 行 + 5 leg-red 行（失败步骤原文）+ 53 行逐字证据（c5-block-1 ×5 / c5-probe-1 ×42 = 三腿各 14 / C5-FINDING ×6 = 三腿各 2）+ verify=/remote= 对账"
  - "LIFE-02 Linux 托管数值：idle 1251/796µs、busy 30102/30273µs ≤ 90000µs（六腿中先落地的两腿）；macOS-15 实测 busy 108780µs（1.21× 超 ×10 因子）——T-BLOCK 的 macos-linux-unmeasured caveat 按设计兑现为第一条新裁定数据"
  - "F3 首批 macOS 数据点（C5-FINDING 逐字）：I-helper:idle crash exitCode -6（SIGABRT，_RawReceivePort._handleMessage 帧）+ I-helper:busy crash exitCode 1（c5_probe_cell.dart:281/680 栈）——V2 承载在 macOS 同样崩溃，三平台对照画面成型；Linux 两腿各 2 条 FINDING"
affects: [32-life-c-5-mpv-dispose-user-ruling, 33-life-c-6-lease, verify-work]

# Actuals (#2632)
actuals:
  tokens: 7600    # chars/4 over the realized tracked diff: DECISIONS §C+ruling ~9.5k + this SUMMARY ~13k + STATE/ROADMAP/WINDOWS edits ~8k ≈ 30.5k chars；本地台账与 CI 日志不入库不计
  tasks: 2
  commits: 1      # MEASURED: git rev-list --count $(cat .git/gsd-plan-head-before-32-06)..HEAD = 1 at SUMMARY write — e0715fb (Task 1 ruling record; Task 2 is ledger-local-only by design); the closing metadata commit follows

commits: 1
plan_head_before: 83150915a3e35270d98551a593ed66bdc53ad460
plan_head_after: e0715fb66923a0a7831138ff2774ddf5cf0efe74   # at SUMMARY write; the closing metadata commit follows (hash in the executor's return)

# Tech tracking
tech-stack:
  added: []   # 零新增依赖；gh/git 经既有 keyring 登录与本地代理 127.0.0.1:7897
  patterns:
    - "Red-leg honesty ledger: per-cell data (C5-PROBE/C5-FINDING) extracted verbatim from red legs' logs AND the job-red facts (leg-red rows with the failing step's first line) recorded in the same ledger — data and red never travel apart"
    - "Single-dispatch discipline end-to-end: one fast-forward push, one workflow_dispatch, attempt=1 hard, no rerun under any outcome, verify=/remote= read-only reconciliation against a freshly polled ls-remote"

key-files:
  created:
    - .planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt   # 本地不提交
  modified:
    - .planning/phases/32-life-c-5-mpv-dispose/32-DECISIONS.md   # §C 呈报 + RULING PUSH（e0715fb）
    - .planning/STATE.md
    - .planning/ROADMAP.md
    - .planning/WINDOWS.md

key-decisions:
  - "闸门 C 裁定 = approved @8315091（用户原文「approved 8315091」，2026-12-12）——短 sha 解析即批准时 HEAD 本身；批准后唯一新提交（裁定行落盘）只触及 .planning/，Task 2 前置断言全绿后执行"
  - "红腿不重跑：run 48805988907 attempt=1 conclusion=failure 为最终结论——macOS 慢腿失守是 T-BLOCK caveat 的设计兑现（新裁定数据），Windows DLL_NOT_FOUND 是 runner-infra 类（阶段零触及 native/），intel brew 失败是 hosted setup 类；LIFE-01/LIFE-02 三平台达成与否不由本计划宣告，交用户裁定"
  - "Task 2 验证门按红腿设计如实失败（conclusion=success 子句）——计划的 stop-and-report 形制；其余防护子句全过（verify 行在案、evidence 零入库、.gitignore 零改动、台账零令牌形态字符串）"

patterns-established:
  - "Ledger header carries conclusion=failure honestly (plan format conclusion=<c>), with leg-red rows paired 1:1 against the per-cell data still extracted from the same leg's log"

requirements-completed: []   # frontmatter declares LIFE-01, LIFE-02 — red legs mean three-platform achievement is NOT self-declared; both stay Pending and the achievement ruling routes to the user

coverage:
  - id: D1
    description: "闸门 C：整阶段尖端逐文件呈报 + 用户批准（approved @8315091）+ RULING 行落盘并过验证门（C 节/日期/祖先门/零令牌/零 evidence 路径）"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "command: Task 1 verify gate exit 0 (TASK1-GATE-PASS) on 32-DECISIONS.md §C + RULING PUSH approved @83150915a3e35270d98551a593ed66bdc53ad460 | date=2026-12-12"
        status: pass
    human_judgment: true
    rationale: "the push approval is inherently the user's decision (blocking-human checkpoint, verbatim reply recorded); the gate proves the record's structure, not the wisdom of the approval"
  - id: D2
    description: "唯一一次对外动作：快进推送 9c74e55..e0715fb + 唯一一次 workflow_dispatch（run 48805988907，headSha==T 已核验，attempt=1，零 rerun、零 force、零 tag）"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "command: git ls-remote (remote tip == local HEAD == e0715fb...) + gh run view {headSha,attempt=1,status=completed} + ledger header line"
        status: pass
    human_judgment: false
  - id: D3
    description: "六腿全量证据红腿诚实入账：台账 72 行（11 job 行 + 5 leg-red + 53 逐字证据 + verify=/remote= 对账），零令牌、零入库、忽略规则零改动"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "command: ledger row-count greps (block=5 probe=42 finding=6 leg-red=5) + token negative grep 0 + git ls-files evidence == 0 + git diff --quiet 093a154 -- .gitignore"
        status: pass
    human_judgment: false
  - id: D4
    description: "LIFE-01 三平台分段对照达成——未达成（红腿如实）：Linux ×2 全量（14 行 C5-PROBE + 2 C5-FINDING 各腿）、macos-15 全量（14+2，含首批 macOS F3 数据点）、macos-15-intel 与 windows ×2 零 Dart 输出（setup/DLL infra 类红）"
    requirement: LIFE-01
    verification:
      - kind: other
        ref: "ledger evidence rows per leg (14/14/14/0/0/0) + leg-red reasons verbatim; Task 2 verify gate failed at the designed conclusion=success clause (red-leg stop-and-report form)"
        status: fail
    human_judgment: true
    rationale: "per the plan's red-leg honesty clause the three-platform achievement is NOT self-declared by this plan — the ruling routes to the user with the recorded data (fix cycle: T-BLOCK re-target + re-walked gate C + NEW dispatch, user-authorized)"
  - id: D5
    description: "LIFE-02 三平台阻塞数值（≤ 90000µs）——Linux 达成（idle 1251/796µs、busy 30102/30273µs），macos-15 失守（busy 108780µs = 1.21× 超 ×10 因子——慢 runner 先例 ~22× 之内的设计性失败），intel/windows 无数据"
    requirement: LIFE-02
    verification:
      - kind: other
        ref: "ledger c5-block-1 rows verbatim (linux idle 1251/796 busy 30102/30273 <= 90000; macos idle 605) + macos-15 leg-red reason Expected: <= 90000 / Actual: <108780>"
        status: fail
    human_judgment: true
    rationale: "two of six legs green, one red with a measured datum (108780µs — the T-BLOCK caveat fired exactly as encoded), three legs without Dart data; achievement ruling routes to the user per the red-leg design"

# Metrics
duration: 3 sessions（闸门 C 呈报 stop；批准推送+派发 14:46:28Z；红腿收口——约 2h 40m wall 含 CI 等待）
completed: 2026-12-12
status: complete
---

# Phase 32 Plan 06: Push Gate C + Single Final Dispatch + Six-Leg Evidence Ledger Summary

**The phase's single outward action executed and closed honestly: one approved push (9c74e55..e0715fb), one workflow_dispatch (run 48805988907, attempt=1), conclusion=failure — Linux legs land LIFE-02 blocking values (30.1/30.3 ms ≤ 90 ms) and LIFE-01 14-row probe legs with the first macOS F3 datapoints, while the macos slow-leg (108780 µs vs 90000 µs), windows native DLL_NOT_FOUND and intel brew reds are recorded with full per-cell data and the achievement ruling routes to the user**

## Performance

- **Duration:** 3 sessions（约 2h 40m wall，含 CI 等待与停靠）
- **Tasks:** 2（Task 1 = 闸门 C 检查点 + 裁定落盘；Task 2 = 推送/派发/台账，红腿设计分支）
- **Files:** 1 入库（32-DECISIONS.md，e0715fb）+ 本地台账 ci-runs.txt（不提交）+ 收尾元数据（SUMMARY/STATE/ROADMAP/WINDOWS）

## Accomplishments

- **闸门 C 呈报与批准**（e0715fb）：待推送 37 提交逐文件呈报（触及 `packages/` 的 8 个提交逐文件列明）；保护面零容忍核验（`native/`、`tools/`、`.github/`、`mpv_kit_video`、`mpv_kit_libs` 零路径、零 diff vs 相位基线 5fa95f7）；证据预检干净；用户原文「approved 8315091」逐字落盘 `RULING PUSH: approved @83150915a3e35270d98551a593ed66bdc53ad460 | date=2026-12-12`，Task 1 验证门 PASS
- **唯一一次对外动作**：前置断言全绿（批准 sha = HEAD 祖先、其后唯一提交只触及 `.planning/`、分支==refspec==HEAD、产品树零已跟踪改动）→ 快进推送 `9c74e55..e0715fb`（无 force、无 tag）→ 唯一一次 `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade`（run **48805988907**，headSha==T 核验，**attempt=1**，dispatched=2026-12-11T14:46:28Z）
- **红腿诚实台账**（`evidence/ci/ci-runs.txt`，本地不提交）：attempt=1 conclusion=**failure** 头行 + 全部 11 job 行 + 5 条 leg-red（失败步骤原文）+ **53 行逐字证据**（c5-block-1 ×5、c5-probe-1 ×42 = 有输出的三腿各 14、C5-FINDING ×6 = 三腿各 2）+ `verify=`/`remote=` 只读对账（fresh ls-remote：远端==e0715fb）
- **LIFE-02 Linux 托管数值先落地**：linux (ubuntu-24.04) idle **1251µs** / busy **30102µs**；linux (ubuntu-24.04-arm) idle **796µs** / busy **30273µs**——全部 ≤ blockTargetUs=90000µs（两腿 Dart 测试 job success）
- **T-BLOCK caveat 按设计兑现第一条新裁定数据**：macos (macos-15) 阻塞门 busy **Actual 108780µs vs Expected ≤ 90000µs**（1.21× 超 ×10 因子；同腿 249 通过/1 失败/2 跳过，idle 605µs 过）——慢 runner 类（runner-images #14181 ~22× 先例之内），非 flake、不 rerun
- **F3 首批 macOS 数据点逐字入账**：`C5-FINDING {"…","cell":"I-helper:idle","kind":"crash","exitCode":-6,…_RawReceivePort._handleMessage…}`（SIGABRT）+ `"cell":"I-helper:busy","kind":"crash","exitCode":1,…c5_probe_cell.dart:281/680…`——V2 承载在 macOS 同样崩溃；Linux 两腿亦各 2 条 FINDING（同为 finding 语义的 pass 凭证）
- **Windows 红腿定性为 runner-infra 类**：`mpv_kit_native_tests` **8/21 套件 `exit status 3221225781 or 0xc0000135`（STATUS_DLL_NOT_FOUND）**（render_vk_smoke ×4 变体 + render_d3d11_smoke ×3 + stream_bridge；Ok 10 / Skipped 3）——原生构建本身成功、测试可执行文件缺依赖 DLL，31 的绿 run 用同一 workflow，本阶段零触及 `native/`；Dart 测试未到达（零 C5 行）
- **诚实收口**：Task 2 验证门按红腿设计如实失败（`conclusion=success` 子句）；其余防护子句全过；LIFE-01/LIFE-02 三平台达成与否**未自行宣告**，随数据交用户裁定

## Run 48805988907 六腿事实表（attempt=1，conclusion=failure）

| 腿 | 结论 | Dart 测试 | 阻塞门（c5-block-1） | C5-PROBE | C5-FINDING |
|----|------|----------|---------------------|----------|------------|
| linux (ubuntu-24.04) | success | 全套件绿 | idle 1251 / busy 30102 ≤ 90000 **PASS** | 14 | 2 |
| linux (ubuntu-24.04-arm) | success | 全套件绿 | idle 796 / busy 30273 ≤ 90000 **PASS** | 14 | 2 |
| macos (macos-15) | failure | 249 通过/1 失败/2 跳过 | idle 605 过；busy **108780 > 90000 FAIL**（1.21× 超） | 14 | 2（首批 macOS F3 数据点） |
| macos (macos-15-intel) | failure | 未到达（brew python@3.15 link 失败 exit 1） | 无数据 | 0 | 0 |
| windows (windows-2025, CLANG64, x64) | failure | 未到达（原生测试 8/21 DLL_NOT_FOUND 0xc0000135） | 无数据 | 0 | 0 |
| windows (windows-11-arm, CLANGARM64, arm64) | failure | 未到达（同签名 8/21） | 无数据 | 0 | 0 |

其余 job：patch-drift / sanitizers / flutter-video-coverage success；hwdec-samples failure（`FinalizeArtifact: ECONNRESET`——上传瞬时网络类）；integration-test skipped（上游红，steps=0）。

## Task Commits

1. **Task 1: 推送闸门 C——呈报、批准、裁定落盘** - `e0715fb` (docs)（仅 `32-DECISIONS.md`：§C 呈报 + RULING PUSH 行）
2. **Task 2: 推送 + 唯一派发 + 六腿证据台账** - 零入库提交（计划设计：台账 `evidence/ci/ci-runs.txt` 本地不提交；run 事实与红腿记账见上表与台账）

**Plan metadata:** closing docs commit（见执行器返回）

## Files Created/Modified

- `.planning/phases/32-life-c-5-mpv-dispose/32-DECISIONS.md` — §C 推送闸门呈报 + RULING PUSH approved（e0715fb）
- `.planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt` — 红腿诚实台账（本地不提交，72 行）
- `.planning/STATE.md` / `.planning/ROADMAP.md` / `.planning/WINDOWS.md` — 收尾更新（随最终元数据提交）
- 本地（不入库）：`.planning/tmp/p32-06-logs/`（11 份 job 日志全文）、`p32-06-{run,jobs}.json`、提取脚本

## Decisions Made

- 裁定行严格按用户原文落盘（短 sha 回显→解析 40 位→断言=批准时 HEAD→落盘），未答复不落盘的检查点纪律延续
- 红腿处置全程按计划 must_haves 第 5 条真值执行：数据照常摘录 + job-red 同入账 + 不 rerun + 不改 blockTargetUs + 不重推 + 达成裁定交用户
- 台账头行 `conclusion=<c>` 如实记 failure（计划格式即 `conclusion=<c>`——诚实优先于门禁过关；门禁在红腿按设计失败即计划的 stop-and-report 形制）
- macos-15-intel 的红腿原因以日志为准（brew setup 类）——呈报阶段的初步诊断（同一阻塞门）经只读核验后修正入账

## Deviations from Plan

None - plan executed exactly as written（红腿分支是计划文本的显式设计：`fails_when`「红腿时本验证门按设计不通过——任务以『数据已入账 + 停下汇报 + 达成裁定交用户』结束」）。

---

**Total deviations:** 0 auto-fixed。**Impact on plan:** 无 scope creep；对外动作严格一次推送一次派发，attempt=1 全程未破。

## Issues Encountered

- 编排者的初步诊断有一处与本计划只读核验不符：macos-15-intel 并非阻塞门失败——其日志显示 job 死于 brew 环节（`The brew link step did not complete successfully`，python@3.15 未符号链接，step `Run brew install meson ninja pkgconf ffmpeg libass molten-vk …` exit 1，约 2 小时 brew 后），**Dart 测试步未到达、零 Dart 输出**；台账按日志原文入账（108780 的 Actual 只存在于 macos-15 一腿）
- 后台 `gh run watch` 进程被 harness 停止一次（进程层面事件）——run 本身在 GitHub 侧不受影响，零重试零重派发
- 原生测试 DLL_NOT_FOUND 的精确套件清单逐腿核对入账（两腿同为 8 套件：render_vk_smoke/_drm/_gpu/_gpu_drm、render_d3d11_smoke/_gpu/_cache、stream_bridge）

## Known Stubs

None — 台账与摘要无占位实现；缺失的三腿 Dart 数据是真实红腿的缺失（leg-red 行如实入账），不是 stub。

## User Setup Required

None — no external service configuration required（GitHub 经既有 keyring 登录 + 本地代理）。

## Next Phase Readiness

- **用户裁定的待决项（本计划不自行宣告）**：
  1. **LIFE-01 三平台分段对照**：Linux ×2 + macos-15 三腿全量在案（14 行/腿 + 6 条 C5-FINDING）；macos-15-intel 与 windows ×2 零 Dart 数据。达成与否交用户。
  2. **LIFE-02 三平台阻塞数值**：Linux 两腿 PASS（30.1/30.3 ms）；macos-15 实测 **108780µs**（×10 因子下 1.21× 超）——这是 macos-linux-unmeasured caveat 设计要买的第一条托管数据点；T-BLOCK 重定目标（planner 以 108780µs 为基准设新裁定行）后走**重走闸门 C + 新派发**（编排者已带用户授权「解决问题」的修复回路；attempt=1 纪律对新 run 重置）。
  3. **Windows 原生 DLL_NOT_FOUND（0xc0000135）**：runner-infra 类（31 同 workflow 绿、本阶段零触及 `native/`；原生构建成功、测试 exe 缺依赖 DLL）。修复选项（.github/workflows 改动）属保护面、须用户批准——如实记录为选项，不在本阶段实施。
- **F3 三平台对照数据（D1 菜单消费）**：V2 承载在本机与 macOS 两侧均崩溃（Windows crash/hang 波动签名、macOS crash -6/1）——helper-isolate 承载路线的跨平台否定证据链成型
- **Phase 33 衔接**：不受红腿影响——LIFE-03/04 已 Complete，注入组与 hook 屏障的回归在案；lease 挂点不变
- **Blockers/Concerns**：LIFE-01/LIFE-02 保持 Pending（REQUIREMENTS.md 未勾选）；三平台证据未闭环前阶段不进 verify-work 的 SC 判定

## Self-Check: PASSED

- 台账在盘且结构完整：72 行 = 头行 1 + job 11 + leg-red 5 + 证据 53 + verify/remote 2；block=5、probe=42（三腿 ×14）、finding=6（三腿 ×2）；零令牌形态字符串
- `e0715fb` 是 HEAD 祖先（批准 sha `83150915…` 亦然）；远端尖端 == e0715fb（fresh ls-remote 对账一致）
- evidence 零入库（`git ls-files` 空）、`.gitignore` 相对 093a154 零 diff、台账本地未跟踪
- Task 1 验证门 PASS；Task 2 验证门按红腿设计失败于 `conclusion=success` 子句（其余子句过）——计划的 stop-and-report 形制
- run 事实只读复验：`gh run view` attempt=1 / conclusion=failure / headSha=e0715fb…（与编排者带回的事实一致；macos-15-intel 死因按日志修正为 brew setup 类）

---
*Phase: 32-life-c-5-mpv-dispose*
*Completed: 2026-12-12*
