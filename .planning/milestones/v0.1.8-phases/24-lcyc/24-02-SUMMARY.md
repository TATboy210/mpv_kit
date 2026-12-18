---
phase: 24-lcyc
plan: 02
subsystem: testing
tags: [rtx-4060, endurance, soak, 4k-uhd, hwdec-d3d11va, band-comparison, D-03, LCYC]

requires:
  - phase: 24-lcyc (plan 01)
    provides: T0 identity + local gates green (libmpv_sha256=387bda7e…), golden/CI sides green, D-03 ledger seeded (W2/W6/W8/W9/W10 + GAP-H1/H2)
provides:
  - T2 RTX pre-flight: session gate result=pass, app-copy identity same (libs=44), 3 forced-matrix PROBE reasons byte-equal to the 17 VER-02 registered expectations (expect_match=yes x3), 60 s rendered bench smoke green (rendered=true, 0 drops)
  - T3 three 100-round soaks exactly-once (RSS flat x3 under pre-registered rule; VRAM flat d3d11/software, vulkan growth filed as W12)
  - T3 4K 1800 s rendered zero-drop x3 (d3d11 attempt 2, vulkan, hevc-d3d11 179 loops d3d11va zero-copy) + hwdec guard negative leg (REQUIRE-HWDEC-NEGATIVE ok)
  - band-comparison.md: VER-04 per-metric like-for-like rows + W1/W2/W3 vintage + soak comparison; expected-differences.md completed (W1/W3/W4/W5/W7/W11 + W12 measured deviation + W5 occlusion instance)
  - never-overwrite session ledger rtx-runs.txt (12 rows incl. the recorded attempt-1 environment failure, T-24-06 intact)
affects: [Phase 24 VERIFICATION, re-baseline disposition (user), Phase 26]

tech-stack:
  added: []
  patterns:
    - "gate->run->ledger session wrapper with never-overwrite evidence + --attempt user-approved repeats (17 contract verbatim)"
    - "three-hop tee discipline (harness print -> wrapper ISO stamp -> executor append-tee) with grep gates that avoid line-start anchors"

key-files:
  created:
    - .planning/phases/24-lcyc/tools/rtx_run.sh
    - .planning/phases/24-lcyc/tools/vram_verdict.dart
    - .planning/phases/24-lcyc/evidence/rtx-prep.txt
    - .planning/phases/24-lcyc/evidence/rtx-runs.txt
    - .planning/phases/24-lcyc/evidence/t2-preflight.log
    - .planning/phases/24-lcyc/evidence/t3-soak.log
    - .planning/phases/24-lcyc/evidence/t3-endurance.log
    - .planning/phases/24-lcyc/evidence/band-comparison.md
    - .planning/phases/24-lcyc/24-02-SUMMARY.md
  modified:
    - .planning/phases/24-lcyc/evidence/expected-differences.md

key-decisions:
  - "Attempt-1 d3d11 endurance failure (display-off + LockApp occlusion, monitor-idle timer 180 s) recorded per backstop and retried ONLY via the user-approved --attempt 2; powercfg monitor-timeout temporarily 180s->0 under explicit user approval, restored to 0xb4 and verified after the queue"
  - "soak-vulkan VRAM growth (late +33.8 MiB, pre-registered rule) recorded as W12 and NOT re-run: plan fails_when forbids re-running to green; disposition routed to Phase 24 VERIFICATION (user)"
  - "W5 nuance sharpened by this session: display-off+lock DID drop (14), covered-window-with-display-on did NOT (hevc row covered 93% of the run, 0 drops) — occlusion-class sensitivity re-attributed as evidence, not proof, per the band's own caveat"
  - "All evidence local-only under gitignored .planning/ (23-01/24-01 precedent): zero production commits; protected read-only surface untouched"
  - "avsyncPeakAbs increases (d3d11 +2.5 us, vulkan +0.6 us) recorded worse per the P17 per-row method (W7); microsecond scale vs 33.3 ms frame; the actual gates (|total-avsync-change| < 1.0, vo-delayed avg < 1) all pass"

patterns-established:
  - "Pre-flight probe gates (read-only, not teed) before every recorded wrapper run, keeping transient gate refusals out of the never-overwrite evidence stream while the refusals themselves stay narrated"
  - "Clean-window dispatch loop (probe until heavy_gpu=none, then dispatch immediately; the wrapper re-gates at dispatch)"

requirements-completed: [LCYC-02]

coverage:
  - id: D1
    description: "T2 RTX pre-flight on the real 2.6 dylib: session gate result=pass (desktop unlocked, ac=yes, disk>=5632 MiB, stray=0, heavy_gpu=none, native_equal=yes), app-copy identity same (libs=44, libmpv_sha256=387bda7e…), three forced-matrix reasons byte-equal to the 17 VER-02 registered expectations, 60 s rendered bench smoke green"
    requirement: LCYC-02
    verification:
      - kind: other
        ref: "command: bash tools/rtx_run.sh gate t2-preflight -> result=pass native_equal=yes (evidence/t2-preflight.log, 5x result=pass lines incl. per-run gates)"
        status: pass
      - kind: other
        ref: "command: bash tools/pinned_bundle_identity.sh windows-x64 example/build/windows/x64/runner/Debug -> app_copy=same exit 0 (t2-preflight.log)"
        status: pass
      - kind: other
        ref: "evidence/t2-preflight.log EXPECT-COMPARE x3 expect_match=yes (byte-compare of PROBE reason vs rtx-prep.txt expect_reason_*)"
        status: pass
      - kind: other
        ref: "ledger: run=mx-d3d11/mx-vulkan/mx-software/smoke-60 exit=0 x4; BENCH rendered:true, 0 drops (t2-preflight.log)"
        status: pass
    human_judgment: false
  - id: D2
    description: "T3 soaks: three 100-round resize/dispose soaks exactly-once per backend (d3d11/vulkan/software) with MPV_KIT_SOAK_MEMORY=rss; all SOAK machine-gate fields green (rounds=100, renderErrors=0, deviceLost=0, idleSoak=0, apiMismatches=0), RSS verdict flat x3 under the pre-registered 2296c9a rule (late +7.1/-17.8/-0.3 MiB)"
    requirement: LCYC-02
    verification:
      - kind: other
        ref: "evidence/t3-soak.log: 3x SOAK {\"rounds\":100 ... \"rssVerdict\":\"flat\"} + 3x ledger run=soak-* exit=0 (unique ids)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Soak process-VRAM verdicts (pre-registered rule via byte-identical vram_verdict.dart copy): d3d11 flat (late -0.1), software flat (late -0.2), vulkan GROWTH (late +33.8 MiB by the 32 MiB clause, tail not increasing) — recorded as W12, not re-run, disposition routed to Phase 24 VERIFICATION"
    requirement: LCYC-02
    verification:
      - kind: other
        ref: "evidence/t3-soak.log: vram run=soak-d3d11 verdict=flat exit 0; vram run=soak-software verdict=flat exit 0"
        status: pass
      - kind: other
        ref: "evidence/t3-soak.log:151 vram run=soak-vulkan verdict=growth exit 1 (curve 178.2..218.9, single late-point spike; curve in rtx-soak-vulkan.vram.csv)"
        status: fail
    human_judgment: true
    rationale: "The pre-registered rule fired on one backend (vulkan dedicated VRAM late +33.8 MiB, single-point spike with a non-increasing tail — not a monotonic-leak shape). Plan discipline forbids re-running to green; whether to diagnose, re-verify with --attempt + approval, or accept with the recorded evidence is a user/VERIFICATION disposition (D-03)."
  - id: D4
    description: "T3 endurance: 4K 1800 s rendered zero-drop x3 exactly-once-per-backend (d3d11 attempt 2, vulkan, hevc-d3d11 under MPV_KIT_REQUIRE_HWDEC=d3d11va — 179 loops, hwdecCurrent=d3d11va zero-copy at first-frame and end, HWDEC-REQUIRE ok x2) — all judged by the harness's own fixed gates (frameDrops 0, decoderDrops 0, |total-avsync-change| < 1.0, vo-delayed avg < 1, renderErrors < 10, deviceLost false)"
    requirement: LCYC-02
    verification:
      - kind: other
        ref: "evidence/t3-endurance.log: 3 green BENCH lines with frameDropCountFinal:0 decoderFrameDropCountFinal:0 + ledger run=uhd4k-* exit=0 x3 (attempt 2 user-approved after the W5 attempt-1 environment failure)"
        status: pass
      - kind: other
        ref: "evidence/t3-endurance.log: HWDEC-REQUIRE ok x2 (hevc positive) + REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=software exit=1 (negative leg) + ledger run=hwdec-neg exit=0"
        status: pass
    human_judgment: false
  - id: D5
    description: "D-03 band comparison: band-comparison.md gives VER-04 per-metric rows for all three backends (frame/decoder/vo-delayed all 0/0/0 = same as band; avsyncPeakAbs +2.5/+0.6 us = W7 worse-but-microsecond; VRAM same-shape; soaks compared per-backend) with W1/W2/W3 vintage rows; expected-differences.md completed with W1/W3/W4/W5/W7/W11 + W12; no in-phase re-baseline declared"
    requirement: LCYC-02
    verification:
      - kind: other
        ref: "evidence/band-comparison.md: VER-04 x4 references, vintage W1/W2/W3 rows x3, recorded-fail row disclosed, D-03 conclusion present"
        status: pass
      - kind: other
        ref: "evidence/expected-differences.md: W1/W3/W4/W5/W7/W11/W12 appended with evidence line references"
        status: pass
    human_judgment: true
    rationale: "Delta classification and any re-baseline decision are explicitly reserved for the user via Phase 24 VERIFICATION.md (D-03). The executor presents deltas with evidence; it does not self-approve the baseline."
  - id: D6
    description: "Never-overwrite ledger integrity: 12 session rows (gate-refused dispatches correctly absent; one recorded exit=1 environment failure + its approved attempt-2 repeat visible), --attempt only with user approval"
    requirement: LCYC-02
    verification:
      - kind: other
        ref: "evidence/rtx-runs.txt: 12 run= rows; no duplicate green ids; attempt=2 row present only for uhd4k-1800-d3d11"
        status: pass
    human_judgment: false

# Metrics
duration: 3h 15m wall (03:29:07Z -> 06:44:13Z; 3x ~31 min 4K endurance dominate the wall clock)
completed: 2026-12-01
status: complete
actuals:
  tokens: 43239
  tasks: 3
  commits: 0
plan_head_before: 04392c9e98d75db87a384775d9bdd094030ae5dc
plan_head_after: 04392c9e98d75db87a384775d9bdd094030ae5dc
commits: 0
---

# Phase 24 Plan 02: LCYC-02 RTX 4060 真机重验 Summary

**真 2.6 dylib 上 4K 30 分钟零丢帧 ×3 后端（d3d11/vulkan/hevc-d3d11 硬解 179 圈）+ 100 轮 soak ×3（RSS 全 flat；VRAM 2/3 flat + vulkan 单点 growth 如实记 W12）+ SC2 三路 reason 逐字节复现 + hevc 硬解正反腿全绿，VER-04 逐指标带对比与 D-03 台账（W1/W3/W4/W5/W7/W11/W12）收口，零重定基线**

## Performance

- **Duration:** 3h 15m wall (2026-12-01T03:29:07Z → 06:44:13Z UTC；3×~31 min 4K 耐久占大头；前夜 2026-11-30 经用户 FULL STOP 暂停，未消耗任何 run)
- **Started:** 2026-12-01T03:29:07Z
- **Completed:** 2026-12-01T06:44:13Z
- **Tasks:** 3 (Task 1 tracer — T2 预检端到端验证后扩展; Task 2 soaks; Task 3 耐久 + D-03)
- **Files modified:** 0 tracked (9 evidence/tool files created + 1 ledger appended, all gitignored by design)

## Accomplishments

- **T2 预检（tracer）**：wrapper copy-adapt（17 契约逐字：exit 0/3/4、never-overwrite、--attempt；diff 仅路径变量 + 两项用户授权 pathspec 排除）；prep 注册（sha=04392c9e、libmpv MANIFEST sha 387bda7e、三条 VER-02 期望 reason 逐字）；Debug 构建 267 s 后身份门 `app_copy=same`；会话 gate `result=pass`（native_equal=yes —— 授权排除经实时验证）；三条强制矩阵 `expect_match=yes` ×3（reason 与 17 注册期望逐字节相等，含 grammar/链序/设备名全部复现）；60 s 渲染 smoke `rendered:true` 零丢帧——harness 路径证明后才开始任何 30 分钟 run。
- **T3 soaks**：三组 100 轮 resize/dispose 恰一次全过，SOAK 机器门字段全绿（rounds=100、renderErrors=0、deviceLost=0、idleSoak=0、apiMismatches=0），RSS 末窗 +7.1/−17.8/−0.3 全 flat（预注册阈值测量后零改动）；VRAM 判定 d3d11/software flat、vulkan growth（late +33.8，单点摆动、尾部非递增）→ W12 如实记录并上报，未重跑凑绿。
- **T3 耐久**：4K 1800 s 渲染三行零丢帧（d3d11 attempt 2 / vulkan / hevc-d3d11），全部由 harness 自身门禁判定（frameDrops 0、decoderDrops 0、voDelayed 0/0、|Δavsync| −0.0333 有界、renderErrors 0、deviceLost false、fps 30.0）；hevc 行 179 圈、hwdecCurrent=d3d11va 全程零拷贝、HWDEC-REQUIRE ok ×2；反腿 `REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=software exit=1`（守卫在强制 software 下响亮失败——17-04 先例复现）。attempt 1 的 d3d11 行因显示器熄屏+锁屏（monitor-idle 180 s 定时器，W5 遮挡类）丢 14 帧如实记账（exit=1、standby_during=506@04:11:58Z），经用户批准 `--attempt 2` 重跑后 0 帧通过；渲染路径在失败行内依然全健康（decoder/renderErrors/deviceLost 全清白）。
- **D-03 带对比**：band-comparison.md 按 VER-04 逐指标三行对比——丢帧/解码丢帧/vo-delayed 全部 same=0；avsyncPeakAbs +2.5/+0.6 µs 按 P17 方法记 worse（W7，微秒量级）；三路长跑 VRAM 曲线与带同形（W4：#15099 谱系本会话未复现）；soak 逐后端对比含 W1 时长偏移候选；W1/W2/W3 vintage 行固定；expected-differences.md 追加 W1/W3/W4/W5/W7/W11/W12 + W5 本阶段实例（含"熄屏+锁屏=14 drops、covered-window+display-on=0 drops"的新证据形态）；本阶段零重定基线（呈报留 VERIFICATION.md）。
- **会话台账**：rtx-runs.txt 12 行（3 mx + smoke-60 + 3 soak + d3d11 a1 FAIL + d3d11 a2 + vulkan + hevc + hwdec-neg），恰一次纪律与 T-24-06 完整（被拒调度不入账、FAIL 行如实保留、重跑仅经批准的 --attempt）。

## Task Commits

Per the 23-01/24-01 evidence-local-only precedent, all outputs live under gitignored `.planning/` (and the wrapper/verdict tools beside them); `git add` refuses without `-f` (forbidden), so all task commits are **skipped (documented, not failed)** — measured `git rev-list --count 04392c9e..HEAD` = 0:

1. **Task 1: T2 预检（wrapper + prep + gate + identity + 矩阵 + smoke）** - skipped (gitignored outputs: tools/rtx_run.sh, tools/vram_verdict.dart, evidence/rtx-prep.txt, t2-preflight.log, rtx-runs.txt)
2. **Task 2: T3 三组 soak** - skipped (gitignored outputs: t3-soak.log + CSVs)
3. **Task 3: T3 耐久 + hevc + hwdec-neg + D-03 台账** - skipped (gitignored outputs: t3-endurance.log + band-comparison.md + expected-differences.md appends)

**Plan metadata:** doc commit attempted via SDK below (expected skip: paths gitignored).

_Measured (plan_head_before ledger): `04392c9e98d75db87a384775d9bdd094030ae5dc` → HEAD unchanged; commits = 0 — legitimate: evidence/docs-only plan; protected read-only surface (`packages/mpv_kit_video/src/**`, `native/tests/**`, `bindings.dart`, `soak_memory.dart`) zero-touch._

## Files Created/Modified

- `.planning/phases/24-lcyc/tools/rtx_run.sh` - Phase 24 session wrapper (17 contract verbatim; path vars + 2 authorized native_equal excludes; diff audited)
- `.planning/phases/24-lcyc/tools/vram_verdict.dart` - byte-identical 17 copy (import depth correct at this location; self-test ok)
- `.planning/phases/24-lcyc/evidence/rtx-prep.txt` - registered product sha + libmpv identity + 3 verbatim VER-02 expected reasons + media/source provenance
- `.planning/phases/24-lcyc/evidence/t2-preflight.log` - never-overwrite T2 log (build, gate, identity, 3 PROBE + byte-compares, smoke)
- `.planning/phases/24-lcyc/evidence/t3-soak.log` - never-overwrite soak log (17-band reference head table, 3 SOAK lines, 3 VRAM verdicts)
- `.planning/phases/24-lcyc/evidence/t3-endurance.log` - never-overwrite endurance log (VER-04 reference head table, 3 green BENCH + attempt-1 fail row + EXEC ANALYSIS, HWDEC lines, hwdec-neg)
- `.planning/phases/24-lcyc/evidence/rtx-runs.txt` - 12-row never-overwrite session ledger
- `.planning/phases/24-lcyc/evidence/band-comparison.md` - VER-04 per-metric comparison + vintage + D-03 conclusion
- `.planning/phases/24-lcyc/evidence/expected-differences.md` - appended W1/W3/W4/W5/W7/W11/W12 (14 total entries incl. 24-01 seeds)
- (runtime artifacts, gitignored: 8 rtx-*.log, 5 rtx-*.vram.csv under evidence/; example/build Debug app)

## Decisions Made

- Attempt-1 failure handling: record + user-approved --attempt 2 only; display-idle root cause fixed via user-approved temporary powercfg change (monitor 180 s → 0), restored to 0xb4 and verified after the queue (sleep timeout was already 0 — approved change was a no-op there).
- W12 (soak-vulkan VRAM growth): recorded and reported, never re-run to green (plan fails_when); curve shape (single-point +58.7 swing, non-monotonic tail) documented against the leak-phenotype; disposition = VERIFICATION/user.
- W7 avsync increases recorded "worse" per the P17 per-row comparison method without a threshold; gates themselves unaffected.
- Evidence locality: all outputs gitignored local artifacts; zero production commits (23-01 precedent continues).
- Front-of-window discipline: enforced per-run by wrapper gates; the session produced new W5 evidence distinguishing display-off/lock (drops) from window-covered/display-on (no drops).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking, command-shape] hwdec-neg path + import-depth fixes (user-approved morning fix set)**
- **Found during:** Task 1 prep (wrapper adaptation) and Task 3 (hwdec-neg)
- **Issue:** (a) the plan's hwdec-neg command `bash tools/require_hwdec_negative.sh …` runs from example/ (wrapper cds) where `tools/` does not exist — the correct form is `bash ../tools/require_hwdec_negative.sh` (17 doc's own Reproduce form); (b) the 17 `vram_verdict.dart` relative import breaks at its post-reorganization depth; (c) stale Nov 26 Debug build fails the app-copy identity gate; (d) the wrapper native_equal pathspec counts tracked `.claude` hook-state files and the user's local `example/lib/main.dart`
- **Fix:** (a) invoked with `../tools/`; (b) byte-identical copy of vram_verdict.dart into phase tools (4-level depth, self-test green); (c) fresh `flutter build windows --debug` before the identity gate (exit 0, app_copy=same); (d) two `:(exclude)` pathspecs in the wrapper gate (user-authorized; product surface verified byte-clean vs 04392c9e)
- **Files modified:** tools/rtx_run.sh, tools/vram_verdict.dart (created), example build (runtime)
- **Verification:** wrapper diff vs 17 audited (path vars + excludes only); identity exit 0; native_equal=yes at every recorded gate
- **Committed in:** n/a (gitignored)

**2. [Plan-vs-reality, documented per the plan's own backstop] Task 3 BENCH-line count 3 → 4 in t3-endurance.log**
- **Found during:** Task 3 (attempt-1 failure)
- **Issue:** the plan's fails_when expects exactly 3 ` BENCH ` lines (one per endurance run); the recorded attempt-1 environment failure adds its own BENCH line (frameDropCountFinal=14)
- **Diagnosis/fix:** the never-overwrite backstop (T-24-06: failed runs stay visible, never silently re-run) outranks the literal count; kept all 4 lines, disclosed the 4 = 3 green + 1 environment-fail composition in band-comparison.md and here. The three green rows satisfy the actual gate intent (3 verdict rows, all zero-drop, exit=0)
- **Verification:** `grep -c ' BENCH '` = 4; green-with-0/0 = 3; ledger `run=uhd4k-* exit=0` = 3
- **Committed in:** n/a (gitignored)

---

**Total deviations:** 2 auto-handled (1 four-part command-shape/environment fix set with user authorization, 1 plan-authoring count-vs-backstop conflict resolved in favor of the anti-tamper backstop) + 2 environment events surfaced as designed checkpoints (GPU contention x3 sources reported with process names per user instruction; display-idle endurance failure recorded + approved retry).
**Impact on plan:** LCYC-02 substantively proven on the real 2.6 dylib; the only open disposition items (W12 vulkan soak VRAM growth; re-baseline/classification review) are explicitly routed to Phase 24 VERIFICATION per D-03.

## Issues Encountered

- **GPU contention sources ×3 before/during the queue** (each reported with process name, none started into): Deskrawl (Steam drawing app, flapping 10–19%), simple_player_flutter (external Flutter player, spikes to 70%, closed by user — later found foreground-covered 93% of the hevc run while idle, 0 drops), Idle Legions `client.exe` (Steam idle game, 20–28%, closed by user). The wrapper gate refused two mx-vulkan dispatches correctly (nothing started; FAIL gate lines honestly kept in t2-preflight.log with EXEC notes).
- **uhd4k-1800-d3d11 attempt 1 environment failure** (W5 instance): monitor-idle timer (180 s) fired ~3.7 min in despite hands-off commitment → display off + LockApp → 14 VO drops, render path healthy. Fixed via user-approved monitor-timeout 0 for the queue window; restored + verified (0xb4) afterwards.
- **overnight pause** (2026-11-30): user FULL STOP before any T2/T3 execution; no runs consumed; session restarted from scratch this morning (recorded in ledger header + STATE).

## Known Stubs

None — no product code was written; all deliverables are evidence artifacts. Open dispositions (W12 disposition, re-baseline review) are carried for VERIFICATION, not stubbed.

## Authentication Gates

None — no external services involved in this plan.

## User Setup Required

None — machine-local session only. Note for future sessions: the display-idle timer (monitor-timeout-ac=180 s) has been restored to its prior value; re-apply the temporary 0 during any future hands-off endurance window with user approval.

## Next Phase Readiness

- **Phase 24 VERIFICATION is ready to assemble**: T0/T1/T2/T3 evidence complete (24-01 + this plan), band-comparison + completed D-03 ledger in place; open dispositions for the user: (1) W12 soak-vulkan dedicated-VRAM single-point growth — accept with recorded evidence vs diagnose/re-verify (--attempt requires approval); (2) re-baseline/classification review of W1/W5/W7 deltas; (3) GAP-H2 (macOS integration cell, from 24-01) still PENDING hosted-infra.
- LCYC-02 acceptance face: 4K 30 min zero-drop ×3 + soaks ×3 (RSS flat; VRAM 2/3 flat + 1 recorded growth) + SC2 byte-matrix + hwdec legs — all delivered and ledger-auditable.

---
*Phase: 24-lcyc*
*Completed: 2026-12-01*

## Self-Check: PASSED

- All 10 created/modified files exist on disk (listed above) — verified with `[ -f ]` 2026-12-01.
- Ledger recheck: 12 run= rows total = 11 green (`exit=0`: 3 mx + smoke-60 + 3 soak + uhd4k a2 + vulkan + hevc + hwdec-neg) + 1 recorded attempt-1 failure (`exit=1`, visible per backstop); no duplicate green ids; commits = 0 by design (all outputs gitignored; HEAD still 04392c9e, ancestor check OK).
- Evidence greps re-verified: expect_match=yes ×3; `"rssVerdict":"flat"` ×3; green 0/0 BENCH ×3; HWDEC-REQUIRE ok ×2 + negative ok ×1; VER-04 cited in band-comparison.md; "this phase does NOT declare a re-baseline" present.
- STATE.md: plan advanced (6/6 plans complete), session recorded ("Completed 24-02-PLAN.md"), 3 plan decisions added, LCYC-02 marked complete in REQUIREMENTS traceability; ROADMAP row updated (plan 2/2 summaries; phase status In Progress pending VERIFICATION — the tool's own semantics, not overridden).
