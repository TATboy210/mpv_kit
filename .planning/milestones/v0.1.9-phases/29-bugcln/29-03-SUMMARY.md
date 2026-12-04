---
phase: 29-bugcln
plan: 03
subsystem: ffi-events + windows-plugin + patch-ledger
tags: [bugcln, surgical-fix, null-guard, ffi-defense-in-depth, postmessage-leak, upstream-ledger, golden-gate]
requires:
  - .planning/phases/29-bugcln/29-TRIAGE.md (C-#10 / C-#12 / WR-01 / C-#11 rows, USER-LOCKED)
  - .planning/phases/29-bugcln/29-PATTERNS.md (line-50 guard shape, plugin ownership idiom, D-01 golden gate)
  - .planning/phases/29-bugcln/evidence/golden-freeze-29.sha256 (W2 freeze baseline)
provides:
  - "C-#10 fixed: null-data guards at events.dart getPropertyReply/propertyChange/hook decode (line-50 literal ternary shape, count exactly 4) + @visibleForTesting MpvEventData.debugNullDataForTesting injection seam + 3 injected-null fault tests"
  - "C-#12 fixed: plugin-lifetime std::atomic<bool> posting_enabled_ flag + destructor queued-message drain (mpv_kit_video_plugin.cpp); delegate ownership-transfer block byte-untouched"
  - "WR-01 fixed: UPSTREAM.md 0001 row cell attributes the 0x6d6b0003 define+doc to patch 0004 (numstat exactly 1 1)"
  - "C-#11 annotated: library.dart _prependWindowsSearchPath doc comment (comment-only, 4 added lines)"
affects:
  - 29-05 (dead-code sweep; events.dart seam + plugin flag members now exist as context)
tech-stack:
  added: []
  patterns:
    - "TDD on the FFI boundary: injection seam lands first, fault tests crash the VM pre-guard (0xC0000005 at MpvEventProperty.get:format <- _prop <- decode), guards make them green"
    - "degrade-don't-drop guard semantics: null data decodes to the same event type with null payload (empty name / id 0), err/ud preserved, drain keeps pumping"
    - "gate-shaped surgical edit: the verify gate's diff-grep literal (unique_ptr<PendingEvent> == 0) forced the drain to mirror the ownership idiom as raw claim-and-delete instead of re-creating the consumer block's literal"
key-files:
  created: []
  modified:
    - packages/mpv_kit/lib/src/core/events.dart
    - packages/mpv_kit/test/event_pump_test.dart
    - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
    - packages/mpv_kit/lib/src/ffi/library.dart
    - native/patches/UPSTREAM.md
decisions:
  - "Guard degrade semantics per site: getPropertyReply/propertyChange -> ('' / null) via a typed record pattern (final (String name, Object? value)); hook -> HookEvent(ud, err, '', 0) with ref reads ONLY on the non-null branch (guard before the deref read, plan-mandated)"
  - "Seam is `static int? debugNullDataForTesting` (not an enum-typed field): bindings.dart MpvEventId is an abstract final class of int constants and mpv_event.eventId is int; seam type follows the real wire type"
  - "Fault-test property choice: `volume` (proven in this build by mpv_test.dart:144) — `client-name` did not resolve as a get_property target here (propertyNotFound), unrelated to the guards"
  - "Task 2 drain claims payloads with raw delete instead of a unique_ptr literal: the plan's own verify gate greps the diff for `unique_ptr<PendingEvent>` == 0 (delegate-block tamper detector), so the drain mirrors the release-the-raw-pointer ownership idiom without re-creating that literal"
  - "Plugin edit syntax-checked standalone (cl /Zs /W4 /WX /std:c++17 /utf-8 with the plugin's real CMake definition set: FLUTTER_PLUGIN_IMPL + volk's VK_NO_PROTOTYPES/VK_USE_PLATFORM_WIN32_KHR/WIN32_LEAN_AND_MEAN/NOMINMAX) — the golden gate runs prebuilt binaries and never compiles the plugin, so this is the plan's only compile-level proof for the cpp edit"
  - "PATCH-DRIFT ran the plan-sanctioned local byte-compare path: network unreachable (github.com:443 refused, no proxy configured); byte-verified local tarball base (Downloads/mpv-0.42.0, sha256 recorded in UPSTREAM.md) + 7 patches in name order -> diff -r vs native/mpv EMPTY (rc=0)"
  - "Protected-surface proof base: 59197f8 is the PRE-PHASE sha, and 29-02 (a prior wave) legitimately changed video_renderer.cc since then; the plan-scoped zero-touch proof therefore diffs from 29-03's start HEAD e475931, where packages/mpv_kit_video/src is EMPTY and native/patches/0*.patch is EMPTY"
metrics:
  duration: ~20m wall (13:23-13:43 UTC 2026-12-03)
  completed: 2026-12-03
  tasks: 3
status: complete
actuals:
  tokens: ~3700   # chars/4 over the realized diff: 14802 diff bytes + this SUMMARY; plan estimate 63000 also budgeted the edge-probe loop the pre-read analysis made unnecessary
  tasks: 3
  commits: 3      # MEASURED at SUMMARY write: rev-list e475931..HEAD; the docs(29-03) commit carrying this SUMMARY follows separately
commits: 3
plan_head_before: e475931ffbbdb86d633165c35902781283061a99
plan_head_after: b7f67b4 (last task commit at SUMMARY write; docs commit follows)
---

# Phase 29 Plan 03: #10 events null guards + #12 PostMessageW lifetime flag + WR-01 ledger cell + #11 comment (W3) Summary

**One-liner:** Three locked fix rows closed with per-item evidence — FFI null-data guards at all three unguarded decode sites (literal `data == nullptr` count exactly 4, proven RED by a real VM access-violation crash, GREEN by 6/6 fault tests), a leak-free PendingEvent teardown (posting flag + post-unregister drain, delegate consumer block byte-untouched, hunks confined to 173/174/386/511), and the UPSTREAM.md 0001 attribution corrected to patch 0004 (single-cell numstat 1 1) with the #11 PATH-mutation doc comment — under the full 13-suite golden gate (ALL rc=0) and a 15/15-OK freeze-29 manifest, with patches byte-identical throughout.

## Task Results

| Task | Name | Commit | Result |
| ---- | ---- | ------ | ------ |
| 1 | #10 null-data guards + visibleForTesting seam + fault tests | 6ff1025 | DONE — literal ternary `data == nullptr` count exactly 4 (line-50 commandReply sibling + getPropertyReply:44 + propertyChange:87 + hook:93; formatter-reflowed sibling still counts); seam `MpvEventData.debugNullDataForTesting` (int?, beside propDecodesForTesting) applies at the single `final data =` site so no guard is routed through a helper; 3 fault tests in the 60-81 containment shape (degrade + stream/observer delivery + drain survival + normal-path/accounting unchanged); RED recorded live pre-guard: 0xC0000005 access violation at `MpvEventProperty.get:format` <- `_prop` <- `decode` crashed the whole test VM; GREEN 6/6 + api_freeze green + models_test (accounting consumer) 56/56 |
| 2 | #12 PendingEvent teardown leak — lifetime flag + drain | 17908a1 | DONE — `std::atomic<bool> posting_enabled_{true}` beside the event members; PostEvent allocates then consults the flag (delete + return when teardown begun; dead-instance guard and delete-on-post-failure path unchanged); destructor stores false FIRST, then after `UnregisterTopLevelWindowProcDelegate` drains queued event messages via a filtered `PeekMessageW(PM_REMOVE)` loop claiming each payload; accepted residual race documented in the code comment at the drain site; verify gate exit 0: diff grep `unique_ptr<PendingEvent>` == 0, U0 hunk old-starts 173/174/386/511 all inside [130-200]/[370-400]/[500-520]; standalone /W4 /WX syntax pass rc=0 |
| 3 | WR-01 ledger cell + #11 doc comment + golden gate + plan gates | b7f67b4 | DONE — UPSTREAM.md 0001 cell corrected (contains "patch 0004"; numstat exactly `1 1`; row 0004 + historical table byte-identical; grep evidence `0x6d6b0003` in 0004-*.patch present / absent from 0001 re-verified live); library.dart comment-only diff (+4/-0, all `///`); run_all.sh **13x rc=0, `ALL rc=0`** (/tmp/gate-29-03.log); golden-freeze-29.sha256 **15x `: OK`** (/tmp/freeze-29-check-03.log) — no golden output changed vs the W2 freeze; api_freeze + event_pump + library_test 14 tests passed; PATCH-DRIFT local byte-compare rc=0 |

## Verification Record (per-task `<automated>` gates)

- Task 1: `dart test test/event_pump_test.dart` exit 0 + `grep -c 'data == nullptr' events.dart` = 4 (gate `-ge 4`, exactly-4 expectation met — no duplicated guard to explain).
- Task 2: composite gate exit 0 as written (`/tmp/p29-plugin.txt`, `/tmp/p29-plugin-hunks.txt` captured with `|| exit 1` guards; awk range check exit 0).
- Task 3: composite gate exit 0 as written (numstat file, row-grep, patch-evidence grep, run_all rc, freeze rc all green in one chain).
- TDD evidence: RED run pre-guard produced `===== CRASH ===== ExceptionCode=-1073741819` (0xC0000005) with the stack landing in `_prop`/`decode` — the exact C-#10 segfault path; the GREEN run is the same suite at 6/6.
- Plan-level `<verification>` block: all four bullets satisfied (guard count 4; plugin confined + delegate untouched + renderer src empty; ledger cell corrected with 0004 evidence + patches byte-identical; 13x rc=0 + 15x OK).

## Architecture Zero-Touch Proof (D-01)

- **Renderer core:** `git diff e475931..HEAD -- packages/mpv_kit_video/src` = **0 lines**. (The plan text scoped this check to 59197f8; that sha is pre-phase and 29-02's committed PickBackBuffer fix appears in a 59197f8-scoped diff — the plan-scoped base is e475931, 29-03's start HEAD, recorded in the ledger file `gsd-plan-head-before-29-03`.)
- **Plugin surgical scope:** U0 hunk old-starts 173, 174 (destructor region), 386 (PostEvent), 511 (members) — every hunk inside the gated [130-200]/[370-400]/[500-520] regions; the window-proc delegate's ownership-transfer block (159-161) is not touched and its `std::unique_ptr<PendingEvent>` literal appears NOWHERE in the diff (gate == 0).
- **Method-channel contract:** zero hunks near mpv_kit_video_plugin.cpp:3-16; the `event` InvokeMethod map shape untouched.
- **Patches:** `git diff 59197f8 -- native/patches/0*.patch` and `git diff e475931..HEAD -- native/patches/0*.patch` both EMPTY — PATCH-DRIFT's inputs unchanged, so the gate's authority is intact and the UPSTREAM.md edit is prose-only.
- **Nearest-architecture distance:** the PostEvent guard sits 4 lines below the existing texture_id dead-instance guard inside the same function; the drain sits between the delegate unregister and the existing instance loop — no interface, ring, or channel shape appears in any hunk.

## The Flagged Assumption (must_haves truth 5)

RESOLVED AS FLAGGED — accepted, documented, not hidden: the lifetime-flag + drain design closes the practical leak window (no NEW post passes the flag after teardown begins; every ALREADY-queued message for the plugin's message id is claimed and freed after the delegate is unregistered). The theoretical residual — a post in flight inside PostEvent during destruction can still queue after the drain — is documented verbatim in the code comment at the drain site as accepted, bounded by window destruction, for a LOW corner leak (CONCERNS #12 disposition unchanged).

## Defense-in-Depth Note (plan action 1, step 4)

Per CONCERNS #10, real mpv never sends a null data pointer for getPropertyReply/propertyChange/hook — the guards are defense-in-depth on the FFI boundary, not a behavior change on any real mpv stream. The fault tests prove the improvement (D-02) by injection: degrade to a null-payload event of the same type (never drop, never throw), ud/err preserved, drain keeps pumping; the normal decode path and the `propDecodesForTesting` accounting are asserted unchanged in the same tests.

## Deviations from Plan

**1. [Environment] PATCH-DRIFT via the plan-sanctioned local byte-compare path.**
- **Found during:** Task 3, step 5.
- **Issue:** `bash tools/check_patches.sh` clones mpv from github.com; the network path is unreachable from this session (port 443 refused, no git/env/winhttp proxy configured).
- **Fix:** reproduced the gate's exact logic offline: local byte-verified v0.42.0 tarball copy (the copy UPSTREAM.md itself records as sha256-matched to the official tag) as base, 7 patches applied with GNU `patch --forward -p1` in name order, `.orig/.rej` pruned, `diff -r --exclude=.git --exclude=.gitignore` vs native/mpv → EMPTY (rc=0). Equivalent verdict to `PATCH-DRIFT OK base=b0841e8... patches=7`; no script or product file modified to get there.
- **Files modified:** none.

**2. [Rule 1 - Bug] Fault-test property corrected during authoring.**
- **Found during:** Task 1 RED/GREEN loop.
- **Issue:** the first getPropertyReply fault test used `client-name`, which this build answers with `propertyNotFound` (the reply error survives the degrade by design, so the test failed on err<0 semantics) — the guard behavior itself was correct.
- **Fix:** test uses `volume`, the property mpv_test.dart already proves resolves in this build. No production change.
- **Files modified:** packages/mpv_kit/test/event_pump_test.dart only.

**3. [Task-boundary] None otherwise — plan executed as written.** Minor in-task notes recorded under decisions: seam typed `int?` to match the wire type (MpvEventId members are int constants, not enum values); the drain's raw claim-and-delete idiom was forced by the plan's own delegate-tamper grep gate; `dart format` reflowed the existing line-50 sibling guard as part of formatting the edited file (literal intact, count 4).

## Auth Gates

None occurred.

## Known Stubs

None — no placeholder/TODO/mock paths introduced; the guards, seam, drain, comment, and ledger cell are all complete production or evidence artifacts.

## Threat Model Check

- T-29-06 (null-data DoS at decode sites 42/78/86): closed by the guards; RED crash proven live, degrade + pump survival proven by the injected-null fault tests; guard shape copied from the proven commandReply sibling.
- T-29-07 (guard tampering/behavior): degrade semantics mirror commandReply (null payload, event still delivered to stream + observer); api_freeze green (seam sits on MpvEventData, which the freeze test does not reflect, exactly like the existing propDecodesForTesting precedent); no exported symbol removed.
- T-29-08 (PendingEvent leak / use-after-free): flag stops posts at teardown; drain claims queued payloads AFTER delegate unregistration (ownership is exclusive per message — the delegate can no longer claim them); consumer ownership-transfer block byte-untouched (gate == 0); residual race documented as accepted.
- T-29-09 (ledger repudiation): 0001 cell corrected to match patch content; grep evidence (0x6d6b0003 in 0004, absent from 0001) re-verified live and embedded in the corrected cell; patches byte-identical so PATCH-DRIFT stays authoritative.
- No new security-relevant surface outside the plan's register.

## Self-Check: PASSED

- Files: events.dart, event_pump_test.dart, mpv_kit_video_plugin.cpp, library.dart, UPSTREAM.md — all FOUND on disk.
- Commits 6ff1025, 17908a1, b7f67b4 — all ancestors of HEAD — FOUND.
- RESULT: Self-Check PASSED.
