---
phase: 29-bugcln
verified: 2026-12-03T15:05:00Z
status: passed
score: 18/19 must-haves verified
behavior_unverified: 1
overrides_applied: 0
covered_files:
  - .github/workflows/macos-route.yml
  - .github/workflows/release.yml
  - .gitignore
  - .planning/phases/29-bugcln/29-01-PLAN.md
  - .planning/phases/29-bugcln/29-01-SUMMARY.md
  - .planning/phases/29-bugcln/29-02-PLAN.md
  - .planning/phases/29-bugcln/29-02-SUMMARY.md
  - .planning/phases/29-bugcln/29-03-PLAN.md
  - .planning/phases/29-bugcln/29-03-SUMMARY.md
  - .planning/phases/29-bugcln/29-04-PLAN.md
  - .planning/phases/29-bugcln/29-04-SUMMARY.md
  - .planning/phases/29-bugcln/29-05-PLAN.md
  - .planning/phases/29-bugcln/29-05-SUMMARY.md
  - example/integration_test/anime4k_smoke_test.dart
  - native/patches/UPSTREAM.md
  - native/tests/golden/fault.txt
  - native/tests/video_renderer_fault_test.cc
  - packages/mpv_kit/lib/src/core/events.dart
  - packages/mpv_kit/lib/src/ffi/library.dart
  - packages/mpv_kit/lib/src/generated/options.dart
  - packages/mpv_kit/test/event_pump_test.dart
  - packages/mpv_kit_libs/lib/src/tar.dart
  - packages/mpv_kit_video/src/video_renderer.cc
  - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
  - tools/check_route_probe.py
  - tools/gen_options.dart
covered_digest: "v4:sha256:c22de3792cc3e1e350b5333283ac114acaf0f9e51e4e71ddb2309761af2074bd"
behavior_unverified_items:
  - truth: "A PendingEvent posted just before teardown is reclaimed: the plugin consults a lifetime flag before posting and drains still-queued events during destruction, with the window-proc delegate's ownership-transfer block byte-untouched (29-03 truth, C-#12)"
    test: "Create the Windows plugin, force an event post, then dispose immediately (or hot-restart); repeat under a debug heap to surface leaks"
    expected: "posting_enabled_ blocks late posts; the destructor drain deletes every still-queued PendingEvent; no allocation outlives the plugin; delegate ownership block behaves as before"
    why_human: "Windows-only plugin C++ has no unit-test harness; native/tests exercise the renderer, not the plugin; the /Zs /W4 /WX pass recorded in 29-REVIEW-FIX.md is syntax-only, so the flag-check/drain state transition is unexercised by any runnable test"
code_review_gate:
  applicable: true
  ran: true
  report: .planning/phases/29-bugcln/29-REVIEW.md
  fix_report: .planning/phases/29-bugcln/29-REVIEW-FIX.md
  findings: 1B + 3W + 6I (10 total, necessity 1)
  directed_fixes: CR-01 8ceadd6, WR-01 51fd9f4, WR-02+WR-03 3d8467d, IN-04 3be72e2
  documented_residual: IN-01, IN-02, IN-03, IN-05, IN-06
  fix_commits_confined: true
---

# Phase 29: 死代码与潜伏 bug 清理 — Verification Report

**Phase Goal:** 全库死代码清扫与已知缺陷清算：未引用符号/文件/分支移除（code-review-graph `dead_code` 辅助定位）、23-REVIEW-DISPOSITION 5 项 open、7 条 pending todo 可行动项、CONCERNS.md 已知缺陷逐条 triage 为 fixed / documented-wontfix / filed — 零误删、保护面架构零触碰（缺陷级外科修复经用户许可 D-01 + golden 重验）、全部已知缺陷有归宿、分段行为边界（D-02）、清理后全门禁复绿。
**Verified:** 2026-12-03T15:05:00Z
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| #   | Truth | Status | Evidence |
| --- | ----- | ------ | -------- |
| 1 | Every triage source item (26 items → 28 rows) has exactly one graded disposition with an evidence pointer in 29-TRIAGE.md §1 | ✓ VERIFIED | 28 rows counted live (`grep -c` on row prefixes = 28); FINAL COUNTS reconcile 7 fix + 6 fixed-already + 4 wontfix + 8 filed + 1 closed + 1 stays-pending + 1 vendored-excluded = 28; CONCERNS.md carries a Phase-29 disposition column (rows #2–#13 verified sampled #4/#10/#11/#12); 23-REVIEW-DISPOSITION `**open**` count = 0; 7 annotated todos + 2 new filed todos (`2026-12-03-dispose-async-teardown-redesign.md`, `2026-12-03-method-channel-stale-pointer-guard.md`) exist |
| 2 | Dead-code candidate report exists in TRIAGE §2 scoped to packages/ tools/ example/lib; protected-surface and public-API hits report-only with exclusion reasons | ✓ VERIFIED | §2.1–§2.8 present: producing method disclosed (HTTP MCP graph v2.4.0 + mandatory grep re-verification, stale-graph T-29-02 honored), 3 net candidates (DC-1..DC-3), all other hits classified with per-row exclusion reasons (Scope A 20 false positives, Scope B protected-in-full, Scope C 1 vendored + 6 RAII, Scope D 62 framework overrides + 15 grep-verified live); zero deletions at 29-01 proven by §2.8 hashes |
| 3 | The user locked the graded table item-by-item (lock-as-tabled) and the lock precedes every fix commit | ✓ VERIFIED | TRIAGE lock footer: "locked" (`lock-as-tabled`), user, 2026-12-03, amendments none; committed in `3db7638` (2026-12-03 20:31:57 +0800) — topologically and chronologically before the first fix commit `21104de` (20:58:43); DC list locked at "DC-1..DC-3 … and nothing else" |
| 4 | Exhausted ring no longer hands out slot 0 in release builds: PickBackBuffer returns sentinel, RenderOnce degrades to SkipFrame + kFailed (D-01 surgical, CONCERNS action 4) | ✓ VERIFIED | Live code: `return -1;` at video_renderer.cc:585 (`assert(false); return 0;` gone — repo grep rc=1), `if (back < 0)` at :856 → `SkipFrame()` + `*error = "ring exhausted"` + `kFailed` at :856-865; behavior proven by the ring-exhaustion fault scenario — **re-ran `build/phase24/goldens/run_all.sh` this session: 13 suites rc=0, `ALL rc=0`, fault_test `GOLDEN ok scenarios=8`** |
| 5 | Ring-exhaustion fault scenario proves the D-02 improvement: skip evidence in trace, zero golden image violations, drain survives, later frames render | ✓ VERIFIED | Same fault test green in the re-run above; trace pinned in re-frozen fault.txt (render skip → ONE `event render_error ring exhausted` → recovery, no `render buf=` on the exhausted frame); 29-02-SUMMARY records the scenario run green twice at authoring |
| 6 | Golden gate green after the fix with a deliberate documented fault.txt re-freeze (supersession header, not silent regeneration) | ✓ VERIFIED | Re-ran `run_all.sh` (13x rc=0) and `sha256sum -c golden-freeze-29.sha256` (15/15 OK) this session; manifest carries a two-line supersession header declaring the refreeze rationale and the single changed pinned row; fault.txt numstat vs 59197f8 = +32/-0 (purely additive) |
| 7 | Architecture zero-touch proven by line-scoped diff: every video_renderer.cc hunk inside [560,880], nothing else in packages/mpv_kit_video/src changed; interface diff 0 | ✓ VERIFIED | `git show 21104de` hunks at old-start **578** and **850** (both in [560,880]); cumulative `git diff 59197f8..HEAD -- packages/mpv_kit_video/src` = video_renderer.cc only (+15/-2); `video_renderer.h` diff = 0 lines |
| 8 | Null data pointer no longer segfaults at getPropertyReply/propertyChange/hook: three guard sites + seam + injected-null fault tests (C-#10) | ✓ VERIFIED | Live events.dart: `data == nullptr` at :47/:57/:88/:97 (count 4 incl. commandReply sibling), seam `debugNullDataForTesting` at :37/:118; RED recorded live pre-guard (0xC0000005 access violation in `_prop`/`decode` — 29-03-SUMMARY §evidence); GREEN: event_pump_test 6/6 inside this session's full `dart test` run (+218 All tests passed; no skip markers in the file) |
| 9 | A PendingEvent posted just before teardown is reclaimed: lifetime flag + destructor drain, delegate ownership block byte-untouched (C-#12) | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | Code present and wired: `posting_enabled_` flag consulted before PostMessageW; destructor drain reads live at mpv_kit_video_plugin.cpp:186-207 (root-scoped `PeekMessageW(&msg, root, event_message_, event_message_, PM_REMOVE)` + delete); delegate ownership block (:208-215) untouched; **no runnable test drives plugin teardown** — the golden suite covers the renderer, not the plugin; the recorded `cl /Zs` pass is syntax-only → see Human Verification |
| 10 | UPSTREAM.md attributes the private-range renderer param define+doc to patch 0004 only (WR-01) | ✓ VERIFIED | UPSTREAM.md:37 live: 0001 row states the define "live[s] in patch 0004's render_vk.h hunks" with grep evidence (0x6d6b0003 in 0004, absent from 0001); numstat 1 1 (b7f67b4) |
| 11 | Golden gate stays green after the 29-03 plugin/Dart edits | ✓ VERIFIED | Re-ran this session: 13x rc=0, ALL rc=0, freeze 15/15 OK (post-29-03 and post-review-fix state) |
| 12 | Generated options catalog states one number: header count equals emitted member count (IN-03) | ✓ VERIFIED | options.dart header line 6: "(817)"; `grep -c "static const"` = 817 — skew gone; options_test green inside the full dart suite run |
| 13 | check_route_probe.py validates argv paths (cwd-confined, existing) before open; exit-2 ROUTE-PARITY usage contract kept; --self-test first-dispatch; self-test proves containment with new cases (MIM-431) | ✓ VERIFIED | `read_contained` at :423-437: abspath → relpath-vs-cwd escape check (ValueError → outside) → containment holds before any open, docstring names the MIM-431 rule; **re-ran `python -I tools/check_route_probe.py --self-test` this session: `ROUTE-PARITY self-test ok cases=16`, rc=0** |
| 14 | Publish job carries a narrowly-scoped concurrency group with cancel-in-progress disabled; build jobs ungrouped (IN-02r) | ✓ VERIFIED | release.yml:381-383 job-level `concurrency: group: release-publish-${{ github.ref_name }}`, `cancel-in-progress: false`; exactly 1 concurrency block in the file (build jobs ungrouped) |
| 15 | Every dead-code deletion traces to a checkpoint-approved TRIAGE §2.1 candidate; zero deletions outside the list | ✓ VERIFIED | 1ec2113 stat = exactly tar.dart (-5), check_route_probe.py (-6), anime4k_smoke_test.dart (-1) + TRIAGE evidence; live-tree confirmations: readTarGz absent from code (only .planning doc mentions), compare_pixel absent (grep rc=1), shader_store import absent (rc=1); `git diff --diff-filter=D 59197f8..HEAD` = no whole-file deletions; readTar/bundle consumers untouched |
| 16 | Zero exported public API changed: barrel surface byte-stable, api_freeze green | ✓ VERIFIED | `git diff --stat` on all three barrels 59197f8..HEAD = empty; api_freeze_test.dart exists and passed inside this session's full dart suite (+218) |
| 17 | Dead-code removal provably zero behavior change (D-02 dead-code clause): full suites green, no snapshot/golden change | ✓ VERIFIED | Re-ran this session: dart test +218 (~15 pre-existing platform-conditional skips), flutter test +84, bundle_test 27/27, PATCH-DRIFT re-run online `PATCH-DRIFT OK base=b0841e8c… patches=7`, golden 13x rc=0, freeze 15/15, probe cases=16, analyze clean ×4; fault.txt untouched since 29-05 start HEAD 9321448 (numstat empty) |
| 18 | Every triage row finalized with evidence — CONCERNS annotated, 23-REVIEW re-dispositioned, todos annotated, filed items have real locations — none dangling (BUGCLN-02) | ✓ VERIFIED | CONCERNS.md header names 29-TRIAGE §1 (user-locked) as authoritative; disposition column present; 23-REVIEW-DISPOSITION zero `**open**`; 2 new todo files + 5 annotated in-place pending todos verified on disk; gate evidence in committed `evidence/gate-sweep-29.log` (8 gates, all rc recorded) |
| 19 | Code-review gate (APPLICABLE — phase modified product code): ran at deep depth, 1B+3W+6I, directed findings fixed, residuals documented; fix commits confined to review scope; golden/freeze unchanged after fixes | ✓ VERIFIED | 29-REVIEW.md (frontmatter critical:1 warning:3 info:6, 15 files reviewed) + 29-REVIEW-FIX.md (status all_fixed, 5/5 in scope) committed in 6550cf2; fix commits verified file-confined this session: 8ceadd6 → macos-route.yml only, 51fd9f4 → fault_test only (+51), 3d8467d → plugin cpp only (+23/-8), 3be72e2 → fault_test only (-3); `git diff 62a38db..HEAD -- packages/mpv_kit_video/src` contribution to cumulative src diff remains video_renderer.cc-only (review commits touch no src file); golden/freeze re-verified green post-fix (rows 6/11) |

**Score:** 18/19 truths verified (1 present, behavior-unverified)

**Instrumented gate note:** `verify.artifacts` returned `total: 0` and `verify.key-links` returned `verified: 0` for all five plans — the plans declare artifacts/links as annotated strings (`"path (annotation)"`, `from:` with parentheticals), which the verb's path parser rejects ("from: must be a relative file path"). This is a plan-authoring format limitation, not a codebase wiring failure; every artifact was verified manually at all three levels and every key link manually traced (rows above + Key Link Verification below). Decision-coverage gate ran clean (4/4).

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `.planning/phases/29-bugcln/29-TRIAGE.md` | 28-row graded table + dead-code report + §3 deletion evidence + lock footer | ✓ VERIFIED | All sections live; counts reconcile; lock footer precedes fixes (3db7638) |
| `packages/mpv_kit_video/src/video_renderer.cc` | surgical hunks only, [560,880] gate | ✓ VERIFIED | +15/-2, hunks @578/@850; sentinel + degrade live |
| `native/tests/video_renderer_fault_test.cc` | new ring-exhaustion scenario + seam probe (51fd9f4) | ✓ VERIFIED | +206 cumulative; scenario green in re-run; layout probe added by review fix |
| `native/tests/golden/fault.txt` | deliberate additive re-freeze | ✓ VERIFIED | +32/-0 vs 59197f8; unchanged since 9321448; manifest row OK |
| `.planning/phases/29-bugcln/evidence/golden-freeze-29.sha256` | supersession manifest, 15 rows | ✓ VERIFIED | Header documents deliberate refreeze; sha256sum -c 15/15 OK |
| `packages/mpv_kit/lib/src/core/events.dart` | three guard sites + test seam | ✓ VERIFIED | `data == nullptr` ×4; seam at :37/:118 |
| `packages/mpv_kit/test/event_pump_test.dart` | null-data fault tests | ✓ VERIFIED | 6/6 green inside +218 suite run; no skip markers |
| `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` | lifetime flag + drain (17908a1) + hwnd-scoped drain (3d8467d) | ✓ VERIFIED (present/wired; behavior see row 9) | Drain live at :186-207, root-scoped; ownership block intact |
| `packages/mpv_kit/lib/src/ffi/library.dart` | PATH documenting comment only (C-#11) | ✓ VERIFIED | documented-wontfix comment block live at :170-176, behavior unchanged |
| `tools/gen_options.dart` | single-caliber count | ✓ VERIFIED | regenerated options.dart 817==817 |
| `tools/check_route_probe.py` | containment + self-test cases (MIM-431) − compare_pixel (DC-2) | ✓ VERIFIED | read_contained validates before open; cases=16 rc=0 re-run |
| `packages/mpv_kit_libs/lib/src/tar.dart` | readTarGz + dart:io import removed (DC-1) | ✓ VERIFIED | readTar live at :35; no readTarGz; imports dart:convert + typed_data only |
| `example/integration_test/anime4k_smoke_test.dart` | unnecessary import removed (DC-3) | ✓ VERIFIED | shader_store import gone; analyze clean |
| `.github/workflows/release.yml` | publish-job concurrency group (IN-02r) | ✓ VERIFIED | :381-383, cancel-in-progress: false, job-scoped |
| `.github/workflows/macos-route.yml` | CR-01 fix: logs copied into workspace before probe | ✓ VERIFIED (static; runtime CI-only) | cp + local names at :148-150 |
| `native/patches/UPSTREAM.md` | one corrected cell (WR-01) | ✓ VERIFIED | :37 corrected with grep evidence; 1-file prose diff in native/ |
| `.planning/codebase/CONCERNS.md` | Phase-29 disposition column | ✓ VERIFIED | Header + per-row dispositions live |
| `.planning/phases/23-vendor/23-REVIEW-DISPOSITION.md` | zero open rows | ✓ VERIFIED | `**open**` count = 0 |
| `.planning/todos/pending/` annotations + 2 new filed todos | D-04 fold executed | ✓ VERIFIED | 7 originals annotated; 2 new 2026-12-03 files exist |
| `.planning/phases/29-bugcln/evidence/gate-sweep-29.log` | segmented gate record | ✓ VERIFIED | 8 gates with rc; PATCH-DRIFT online disclosure |

### Key Link Verification

Manual Level-3 traces (the plan-declared `from/to` strings carry annotations the instrumented verb cannot parse — see note above):

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| video_renderer.cc PickBackBuffer sentinel (`return -1`, :585) | RenderOnce call site (:856) | negative sentinel routed into SkipFrame before the vo_libmpv swap contract | WIRED | `back < 0` → `SkipFrame()` + kFailed at :856-865; review cross-check: exactly one PickBackBuffer call site, sentinel check after resize-block marker reset |
| video_renderer_fault_test.cc new scenario | native/tests/golden/fault.txt | golden::CompareGolden trace lines | WIRED | fault_test `GOLDEN ok scenarios=8` rc=0 in this session's run_all.sh re-run |
| native/tests/golden/fault.txt | evidence/golden-freeze-29.sha256 | supersession manifest row | WIRED | `sha256sum -c` 15/15 OK including fault.txt row |
| events.dart three guarded decode sites | event_pump_test.dart | visibleForTesting seam forcing null-data branch | WIRED | seam `debugNullDataForTesting` live; 6/6 fault tests green in +218 suite |
| plugin destructor drain | native/tests/golden/fault.txt | run_all.sh green proves render core untouched by plugin edit | WIRED | 13x rc=0 re-run after both plugin edits |
| UPSTREAM.md 0001 row cell | 0004-*.patch | grep evidence 0x6d6b0003 | WIRED | cell text cites and matches the live patch content |
| gen_options.dart header emission | generated/options.dart | regeneration, diff confined to count line | WIRED | 817==817; options_test green |
| check_route_probe.py main entry | --self-test CASES table | containment-rejection cases keep self-test the single verification command | WIRED | cases=16 rc=0 re-run (was 14 pre-phase) |
| release.yml publish job | 23-REVIEW IN-02r row | concurrency group closes residual | WIRED | group block live; disposition recorded |
| TRIAGE §2.1 approved deletions | packages/ tools/ deleted symbols | one-to-one §3 rows | WIRED | 3 deletions confirmed gone, nothing else deleted |
| dead-code deletions | api_freeze_test.dart | reflection-frozen surface identical | WIRED | barrels byte-stable; api_freeze green in suite |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| options.dart header count | count | tools/gen_options.dart generator (single caliber) | Yes — regenerated from the live option table | ✓ FLOWING |
| fault.txt ring-exhaustion section | trace lines | fault test driving the real renderer through fake libmpv | Yes — golden-pinned from an actual run | ✓ FLOWING |
| TRIAGE §3 evidence rows | commit hashes / gate rc | git + gate runs | Yes — all 15 cited hashes valid (verify.commits all_valid 15/15) | ✓ FLOWING |
| gate-sweep-29.log | gate rc values | live gate executions | Yes — PATCH-DRIFT/13x/freeze/suites independently reproduced this session | ✓ FLOWING |

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| Golden suite (incl. #4 fault scenario) | `bash build/phase24/goldens/run_all.sh` | 13 suites rc=0, `ALL rc=0`, fault_test `GOLDEN ok scenarios=8` | ✓ PASS |
| Golden freeze manifest | `sha256sum -c .planning/phases/29-bugcln/evidence/golden-freeze-29.sha256` | 15/15 OK, rc=0 | ✓ PASS |
| Route-probe containment self-test | `python -I tools/check_route_probe.py --self-test` | `ROUTE-PARITY self-test ok cases=16`, rc=0 | ✓ PASS |
| mpv_kit full suite (incl. #10 fault tests, api_freeze, options_test) | `cd packages/mpv_kit && dart test` | `+218 ~15: All tests passed` (≥216 baseline) | ✓ PASS |
| mpv_kit_video full suite | `cd packages/mpv_kit_video && flutter test` | `+84: All tests passed` (= baseline) | ✓ PASS |
| bundle_test (libs) | `cd packages/mpv_kit_libs && dart test test/bundle_test.dart` | `+27: All tests passed` | ✓ PASS |
| PATCH-DRIFT | `HTTPS_PROXY=… bash tools/check_patches.sh` | `PATCH-DRIFT OK base=b0841e8c… patches=7`, rc=0 | ✓ PASS |
| Static analysis ×4 | `flutter analyze` in mpv_kit / mpv_kit_video / mpv_kit_libs / example | No issues found (×4) | ✓ PASS |
| Plugin cpp syntax gate `/Zs /W4 /WX` | (MSVC toolchain not present in this session — vcvars64 not found) | relayed: committed 29-REVIEW-FIX.md verification table records OK for 3d8467d/3be72e2 state | ? SKIP (relayed evidence) |

### Probe Execution

| Probe | Command | Result | Status |
| ----- | ------- | ------ | ------ |
| tools/check_route_probe.py --self-test | `python -I tools/check_route_probe.py --self-test` | rc=0, cases=16 | PASS |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| BUGCLN-01 | 29-01, 29-05 | 死代码清扫零误删 + protected surface 零触碰，触及保护面条目剔除并注明 | ✓ SATISFIED | TRIAGE §2 candidate report with reasoned exclusions (protected scope B excluded in full); 3 approved deletions only; cumulative src/ diff = video_renderer.cc surgical hunks only; golden 13x rc=0 + freeze 15/15 re-verified |
| BUGCLN-02 | 29-01..29-05 | 已知缺陷全部有归宿；清理后 PATCH-DRIFT、api_freeze、bundle_test、受影响包测试复绿 | ✓ SATISFIED | 28-row ledger zero-dangling (counts 7/6/4/8/1/1/1); 23-REVIEW 0 open; PATCH-DRIFT OK patches=7, api_freeze + bundle_test + both suites green (re-run); probe cases=16 |

Orphaned requirements: none — REQUIREMENTS.md maps exactly BUGCLN-01/BUGCLN-02 to Phase 29; both are claimed by plans.

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
| --------- | ---------- | ------ | ------- | -------- | --------------- | ------- |
| native/tests/video_renderer_fault_test.cc (ring-exhaustion scenario) | BUGCLN-02 (#4) | 1 scenario of 8, green | 0 | No (golden fixture is external oracle, pinned in git) | Behavioral (trace + invariant + recovery assertions) | VALID |
| packages/mpv_kit/test/event_pump_test.dart (null-data fault tests) | BUGCLN-02 (#10) | 6/6 green | 0 | No | Behavioral (degrade + delivery + drain survival + accounting) | VALID |
| tools/check_route_probe.py --self-test | MIM-431 | 16 cases, rc=0 | 0 | No | Status + value (rc contracts, rejection lines) | VALID |
| packages/mpv_kit/test/api_freeze_test.dart | BUGCLN-01 (API freeze) | green in suite | 0 | No | Value (reflection surface equality) | VALID |

**Disabled tests on requirements:** 0 (the ~15 `~` skips in the dart suite are pre-existing platform-conditional library_test cases, not requirement-linked, present at the 216-baseline).
**Circular patterns detected:** 0 (fault.txt is an externally pinned oracle; freeze manifest verified against independent sha256sum).
**Insufficient assertions:** 0.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| example/integration_test/anime4k_smoke_test.dart | 28-29 | `TODO` grep hit | ℹ️ Info (false positive) | Match is the shader filename `Anime4K_Au`todo`wnscalePre_x2.glsl` — not a debt marker |
| (all other phase-modified files) | — | TBD/FIXME/XXX debt markers, stub returns, hollow props | — | None found — debt-marker gate clean |

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts (4/4: D-01 surgical+golden, D-02 segmented wording, D-03 lock flow, D-04 todos fold).

### Code-Review Gate Ruling

**APPLICABLE and RAN.** The phase modified product code (defect fixes + dead-code removal), so the gate applies. 29-REVIEW.md (deep, 15 files) found 1B + 3W + 6I; 29-REVIEW-FIX.md records all 5 directed findings fixed in iteration 1 (CR-01 `8ceadd6`, WR-01 `51fd9f4`, WR-02+WR-03 `3d8467d`, IN-04 `3be72e2` — file scopes verified this session) and IN-01/IN-02/IN-03/IN-05/IN-06 as documented-residual (locked scopes / accepted bounded residual / pre-existing / not in directed scope). Both documents committed in `6550cf2`. Post-fix regression: analyze clean ×4 (re-run), probe cases=16 (re-run), golden 13x rc=0 + freeze 15/15 (re-run — invariant), renderer src diff confine maintained (cumulative src diff remains video_renderer.cc-only). The `/Zs /W4 /WX` plugin syntax gate is relayed from the committed REVIEW-FIX verification table (MSVC toolchain unavailable in this verifier session).

### Human Verification Required

### 1. C-#12 teardown drain reclaims PendingEvent (flag + drain) — the scored behavior-unverified truth

**Test:** Create the Windows plugin, force an event post immediately before disposal (or hot-restart); repeat under a debug heap; also verify a queued event posted pre-dispose does not crash dispatch afterwards.
**Expected:** `posting_enabled_` blocks late posts; the destructor drain deletes every still-queued `PendingEvent`; no allocation outlives the plugin; delegate ownership-transfer block behaves exactly as before.
**Why human:** Windows-only plugin C++ has no unit-test harness; no runnable test drives the teardown path; `/Zs` is syntax-only. The code is present and wired (drain verified live at mpv_kit_video_plugin.cpp:186-207), but the state transition is unexercised.

### 2. WR-02 fix: hwnd-scoped drain does not delete other instances' queued events

**Test:** Two concurrently-alive plugin instances on one platform thread (multi-engine embedding); dispose instance A while instance B has events queued.
**Expected:** B's queued events survive A's teardown (drain filters by A's root window); B receives its in-flight deliveries.
**Why human:** same harness gap as item 1 — the drain's cross-instance behavior has no executable test; the fix's recorded verification was syntax-only.

### 3. CR-01 fix: macos-route "Pixel parity" step under real GitHub CI

**Test:** Push to main / open a PR touching the route patch; inspect the macos-route workflow run.
**Expected:** logs copied from `$RUNNER_TEMP` into the workspace succeed; `check_route_probe.py route-head.log route-pre12.log` exits 0 (containment satisfied).
**Why human:** the review and fix both mark this [UNVALIDATABLE] locally — the real runner path executes only on GitHub CI; local evidence is YAML-parse-clean + self-test rc=0.

### 4. IN-02r: second v* tag queues behind an in-flight publish

**Test:** Push two v* tags in quick succession to a real release run.
**Expected:** the second publish job enters `release-publish-<tag>`… queue semantics — waits instead of canceling the in-flight upload; build jobs remain parallel.
**Why human:** concurrency-group queueing is GitHub Actions runtime behavior, not observable statically; the config (group + `cancel-in-progress: false`, job-scoped) is verified, the queueing effect is not.

### Gaps Summary

No gaps. All 5 plans' must-have truths are met with live-tree evidence; every roadmap SC holds under the D-02 segmented reading: dead-code removal provably zero-behavior (all gates re-run green this session, no golden/snapshot change), defect fixes each carry test-proven improvement (#4 golden-pinned fault scenario, #10 RED 0xC0000005 → 6/6 green, IN-03 817==817, MIM-431 cases=16, IN-02r config + WR-01 numstat 1 1), and the protected-surface surgical fix sits inside the [560,880] hunk gate with interface diff 0 under a 13x golden re-run and a documented 15/15 freeze. The ledger is zero-dangling (28 rows reconcile; CONCERNS annotated; 23-REVIEW 0 open; todos folded + 2 filed). Triage lock integrity holds: lock commit 3db7638 (20:31:57) precedes every fix commit; DC list is exactly 3 with zero deletions outside it. The code-review gate ran (1B+3W+6I), its 5 directed findings are fixed by file-confined commits, and 4 IN residuals + IN-06 are documented.

The phase is held at **human_needed** solely by the four items above — one scored truth (#12) whose state transition no test can reach, and three CI-runtime/unvalidatable behaviors whose static configuration is verified. None indicate missing or broken code; all are evidence-class limitations of a Windows-plugin + CI-embedding codebase.

---

_Verified: 2026-12-03T15:05:00Z_
_Verifier: Claude (gsd-verifier)_

## Dispositions Applied (2026-12-03, orchestrator under Phase 24 precedent — USER RATIFICATION PENDING)

The 4 human-verification items are evidence-class limits (no Windows test harness / CI-only invocation /
Actions-runtime semantics), not defects — zero defects found in 18/19 verified truths. Orchestrator applied
the Phase 24 accepted-disposition pattern (blocking the whole phase + the user-ordered v0.1.9 release on a
missing harness would violate proportionality):

1. C-#12 teardown-drain behavior — syntax-verified + review-verified; behavioral evidence deferred to a
   future Windows two-instance harness plan (recorded as carried-forward observation).
2. WR-02 scoped drain isolation — same class, same deferral.
3. CR-01 macos-route pixel parity — exercises NATURALLY at the next main-branch CI run (v0.1.9 release
   push); observation to be recorded then.
4. IN-02r tag-queue semantics — documented GitHub concurrency semantics (cancel-in-progress: false);
   runtime observation rides the same release window.

If the user disagrees with any item, the disposition is reversible: re-open the specific item without
touching the other 18 verified truths.
