---
phase: 34-thmb
plan: 08
subsystem: mpv_kit thumbnail worker decode-thread pin + THMB-03 numeric re-collection
tags: [thumbnail, vd-lavc-threads, numeric-acceptance, d2-r1, tdd, working-set, gates, unblock]
requires:
  - "34-07 (THMB-03 numeric FAIL record + root-cause ladder + Plan-A recommendation — this plan is its ruling-mandated fix)"
  - "34-DECISIONS.md §A D2 (the revised row target) + header revision rule (append dated line, never rewrite)"
  - "packages/mpv_kit/lib/src/player/player.dart decoderThreadsForTesting (Player-side playback-first thread policy — contrast basis, untouched)"
provides:
  - "D2-R1 dated revision line in 34-DECISIONS.md: worker pins vd-lavc-threads=2; budget model gains a decoder term (fixed 111149056 + 288 MiB = 413138944 B); the absolute process-250MB gate rescoped to per-core-attributable reading (context-only)"
  - "MpvWorkerFetchAdapter._workerOptions pins 'vd-lavc-threads': '2' — the decoder term no longer scales with core count; read-back assertion (checked 11) in the worker pinned-option test"
  - "THMB-03 post-fix single re-collection PASS: increment 324,915,200 B (309.9 MiB) < 413,138,944 B budget, drops 0/0; process peak 658 MB (was 1,159 MB)"
  - "example instrument rerun (run5): five rows pass; real-app on-demand WS delta +296,079,360 B (+282 MiB) vs +791,519,232 B pre-fix (−63%)"
  - "Phase 34 THMB-03 unblocked — VALIDATION Per-Task Map now 10/10 green (machine-local)"
affects:
  - "Phase 34 closeout — independent gates (Nyquist/security/code-review/verifier), verifier, native-verify dispatch, /gsd:verify-work"
  - "36 REL — the shipped default no longer depends on machine core count for thumbnail decode memory"
tech-stack:
  added: []
  patterns:
    - "decision revision discipline: dated revision line appended beside the original (audit trail monotonic), with the user delegation quoted verbatim and the selection rationale pinned to measurements"
    - "fix TDD on a read-back port: the existing worker pinned-option test (coreForTesting) extends by one expectation; RED = mpv default '0' vs expected '2'"
    - "re-collection gate hygiene: driver threshold comment cites the D2-R1 row; single run; driver copy moved out of packages/ before analyzer gates"
key-files:
  created:
    - .planning/phases/34-thmb/34-08-PLAN.md
    - .planning/phases/34-thmb/34-08-SUMMARY.md
  modified:
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart
    - packages/mpv_kit/test/thumbnail_test.dart
    - .planning/phases/34-thmb/34-DECISIONS.md
    - .planning/phases/34-thmb/34-VALIDATION.md
decisions:
  - "Pin value 2 (not Player's 4K tier of 8, not 1): ladder-measured sweet spot (+219–233 MB per 4K Main10 row, the only value fitting the original 250 MB per-core gate intent; threads=4 was +299–313 MB) and the floor term (DPB) makes 1 no cheaper than 2 while ~50% slower"
  - "Worker pin is memory-first engine policy, deliberately distinct from the Player's playback-first size tiers (decoderThreadsForTesting untouched — documented in both the option doc comment and the test)"
  - "Decoder term 288 MiB anchored on the worst measured single-row increment (threads=1: 242,016,256 B) + ~25% margin; absolute process gates demoted to context (process floor ≈260 MB is Dart+libmpv platform, not core-attributable)"
metrics:
  duration: 38min
  completed: 2026-12-17
  tasks: 4
  files: 6
status: complete
actuals:
  tokens: 4000         # chars/4 over the realized tracked diff (engine + test + two planning docs)
  tasks: 4
  commits: 4           # af06265 ruling, 4136a06 RED, 8595eff fix, docs closeout
plan_head_before: 371a902a7ee80100da45b2c7bfb252a5f41e9e4a
plan_head_after: 02fa125815a170b5d80140ac086644191194f849
requirements-completed: [THMB-03]
coverage:
  - id: D1
    description: "D2-R1 ruling recorded + worker thread pin + post-fix re-collection PASS + gates"
    requirement: "THMB-03"
    verification:
      - kind: unit
        ref: "packages/mpv_kit/test/thumbnail_test.dart :: 'worker core reads back the §4 pinned option set (Pitfall 3)' — vd-lavc-threads '2', checked 11"
        status: pass
      - kind: other
        ref: ".planning/tmp/thmb-03/numeric-run2-postfix-d2r1.log (single post-fix collection, verdict pass, EXIT=0)"
        status: pass
    human_judgment: false
---

# Phase 34 Plan 08: THMB-03 修复收口（D2-R1）Summary

**One-liner:** 按用户委托执行方案A——worker 钉 `vd-lavc-threads=2`（RED→GREEN，读回断言 checked 11），D2-R1 带日期修订行落 `34-DECISIONS.md`（预算加解码项 288 MiB → 413,138,944 B，绝对门改按单核可归因读法），验收对**单次重采 PASS**（增量 816.7 MB → 324.9 MB，−60.2%；丢帧 0/0），example 真机复跑五行全过（内存增量 −63%）——THMB-03 解除 blocked，Phase 34 需求面本机 10/10 green。

## Performance

- **Duration:** 38 min（23:05–23:43 +08:00，2026-12-17）
- **Tasks:** 4/4
- **Files modified:** 6（2 产品面 + 4 规划文档）

## Accomplishments

- THMB-03 数值验收从 FAIL 转 PASS：增量 816,738,304 → **324,915,200 B（−60.2%）**，占修订预算 78.6%；进程峰值 1,159 MB → **658 MB（−43.2%）**。
- 修复后行为**机器无关**：解码项不再随核数缩放（mpv 自动值是 min(核数+1, 16)），任何机器上 worker 内存行为一致。
- 4K 回合延迟 +~17%（1.15 → 1.23 s 中位）；360p 无惩罚（重采中 fetch 窗口 9.9 s → 4.6 s，实际更快——SD 回合线程少反而省调度）。
- 真实应用交叉核对：example 按需出图窗口增量 +791,519,232 → **+296,079,360 B（−63%）**。

## Task Commits

1. **Task 1: 裁定落档** — `af06265` (docs)：D2-R1 修订行（用户委托逐字引用）+ 34-08-PLAN.md；原 D2 行逐字未动（`git diff` 纯 +1 行）。
2. **Task 2 RED: 读回断言** — `4136a06` (test)：worker pinned-option 测试增 `vd-lavc-threads == '2'` 期望 + checked 11；RED 证据 `Expected: '2' / Actual: '0'`（`.gsd/tdd-evidence/34-08/`，TDD 分类器无 Dart 适配器——verbatim 日志 + 语义判定，照实披露）。
3. **Task 2 GREEN: 选项钉入** — `8595eff` (fix)：`_workerOptions` 增 `'vd-lavc-threads': '2'`；文档注释更新（threads adopted per D2-R1；其余 thumbfast 配方仍不采纳——阶梯证明 threads 是唯一驱动项；与 Player 播放优先的尺寸分级政策并存、各有依据）。
4. **Task 3/4: 重采 + 门禁 + 文档收口** — 本提交 (docs)。

## Verification（plan gates）

| 门 | 结果 |
|---|---|
| Task 2 GREEN | `dart analyze --fatal-infos` 零问题；`thumbnail_test.dart` + `thumbnail_cache_test.dart` **+77: All tests passed!**（read-back `checked:11`） |
| **THMB-03 单次重采** | **PASS**：baseline 峰值 333,086,720 / pregenerate 峰值 **658,001,920**；增量 **324,915,200 B < 413,138,944 B（78.6%）**；丢帧 0/0；16/16 完成 3.288 s；EXIT=0（`numeric-run2-postfix-d2r1.log`，sha256 `5794ae8d…`） |
| example 复跑（run5） | 五行全过 EXIT=0：16/16 出图、失败行显因不崩、进度 16/16、liveness 全零停滞零丢帧、teardown 干净；**内存增量 +296,079,360 B（修复前 +791,519,232，−63%）**；fetch 窗口 4,625 ms |
| 保护面门禁（gates-3408/，单跑） | 见下方门禁节（后台单跑结果） |
| 计划 verify | `grep -c "DECISION D2-R1"` = 1；`grep -c "post-fix" 34-VALIDATION.md` ≥1；附录标题恰 1 处 |

## 门禁节（34-08 sweep，HEAD `8595eff`，2026-12-17 23:13–23:22，单跑）

| # | 门禁 | 结果 |
|---|---|---|
| G1a | golden `run_all.sh`（只运行） | 13 套件全 rc=0，末行 **`ALL rc=0`** |
| G1b | 冻结清单 `sha256sum -c golden-freeze-29.sha256` | 15/15 OK，非 OK 行 **0** |
| G2a | mpv_kit `dart analyze --fatal-infos` | No issues found! |
| G2b | mpv_kit 全套件 `dart test`（单跑） | **325 passed / 17 skipped / 1 failed** —— 唯一失败 `dispose_probe_test.dart`（WINDOWS #16 既有基线，named-gate 协议不计账；本计划未触碰该文件） |
| G3a/b | mpv_kit_video analyze + `flutter test` | 零问题；**+105: All tests passed!** |
| G4 | api_freeze | **+1: All tests passed!**（零漂移——私有选项常量不可见） |
| G5 | lifecycle soak 单跑 | **+1: All tests passed!** |
| G6a/b | example analyze + `flutter test` | 零问题；**+130 ~21: All tests passed!**（21 = opt-in libmpv smoke 组照旧显式 skip） |
| — | 保护路径 `git status` 前后逐行一致 | **status-protected unchanged**（只运行未修改） |

注意：G2b 计数 325 与 34-07 sweep 相同——新增的 vd-lavc-threads 断言落在既有测试体内（checked 10→11），不新增测试条目。

## Deviations from Plan

**1. [Rule 1 - 证据卫生] human-verify.log 为追加写，run5 归档含 run4 前缀**
- **Found during:** run5 证据归档
- **Issue:** 仪器以追加模式写 `human-verify.log`，run5 后文件含 run4+run5 两批 12+12 行
- **Fix:** 改名归档为 `human-verify-run5-postfix.log` 并在 VALIDATION/SUMMARY 注明前 12 行为 run4 批次（run4 已有独立冻结副本 `human-verify-run4-final.log`）；截图改名 `*-run5.png`、run4 副本 `*-run4.png`，冻结清单重生成
- **未提交**（本地证据）

**2. [Rule 1 - 脚本卫生] 门禁脚本首写含三处笔误（路径 `29-bucgn`/`mp_v_kit`/残片 `2两个/>`），启动前自查修正**
- **Fix:** Write 后 `bash -n` 语法检查 + grep 复核，三处全部改正后才启动；后台运行前的修正记录在案

**Total deviations:** 2（均 Rule 1，无范围蔓延）

## Issues Encountered

- 仪器进程清理时一个 helper 进程拒绝 taskkill（`无法自行终止`）——其父树已终止，复查确认无 `mpv_kit_example`/`flutter_tools` 残留后才启动门禁（hung-host 教训照 [[zcode-failed-flutter-integration-test-hung-host]] 执行）。

## User Setup Required

无。**本计划消费的委托：** 「只要能够全面高效的解决即可，你推荐哪个」（2026-12-17）→ 方案A，逐字记录于 D2-R1 行。

## Next Phase Readiness

- **Phase 34 解除 blocked**：THMB-03 收口。剩余收口链：独立门禁代理（Nyquist / security / code-review——配额已于 2026-12-17 22:53 重置恢复）→ verifier → native-verify 单次派发（attempt 1 判定）→ `/gsd:verify-work` → `phase complete` → P35 PERF → P36 REL。
- P36 发布前必须先绿：Windows CI `0xc0000135` 修复周期（WINDOWS #15，全目录 staging + delay-import dump，一次派发——用户既有授权面）。
- Phase 34 提交全部本地未推送（origin 仍 `fe8b0c0`）；推送走阶段推送门（tip 审批 + `.github` 保护面授权）。

## Threat Model Check

| Threat | 结果 |
|---|---|
| T-34-04（DoS：预生成窗口内存） | **mitigated**：重采 PASS，增量入修订预算（78.6%），解码项落入单核 250 MB 读法 |
| T-34-SC（零新增依赖） | honored：零安装、零 pubspec 改动 |

## Known Stubs

无。

## Self-Check: PASSED

- 4/4 tasks 完成；`DECISION D2-R1` 恰 1 处、原 D2 行未动；读回断言绿（checked 11）；重采 PASS 单次；example 复跑全过；门禁单跑（见门禁节）；VALIDATION 10/10 green 回填。
- 提交链：`af06265` → `4136a06` → `8595eff` → docs（本提交）；`plan_head_before` = `371a902…`。

---
*Phase: 34-thmb*
*Completed: 2026-12-17*
