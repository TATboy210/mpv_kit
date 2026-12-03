---
phase: 29-bugcln
fixed_at: 2026-12-03T14:24:00Z
review_path: .planning/phases/29-bugcln/29-REVIEW.md
iteration: 1
findings_in_scope: 5
fixed: 5
skipped: 0
status: all_fixed
---

# Phase 29: Code Review Fix Report

**Fixed at:** 2026-12-03T14:24:00Z
**Source review:** `.planning/phases/29-bugcln/29-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 5 (directed scope: CR-01, WR-01, WR-02, WR-03, IN-04)
- Fixed: 5
- Skipped: 0
- Out-of-scope residuals documented in the REVIEW.md addendum: IN-01, IN-02, IN-03, IN-05, IN-06

**Worktree note:** `workflow.use_worktrees` is `false` in
`.planning/config.json`, so per the opt-out the fixes were edited and
committed directly in the main checkout `D:\mpv_kit` on
`feat/mpv-master-upgrade` (no worktree, no temp branch, no sentinel). All
verification gates ran in that same main checkout, so every number below is
reproducible from the current tree.

## Fixed Issues

### CR-01: Probe containment rule breaks its only real caller (macos-route CI passes RUNNER_TEMP paths)

**Files modified:** `.github/workflows/macos-route.yml`
**Commit:** `8ceadd6`
**Applied fix:** Review option (a) — the "Pixel parity" step now does an
unguarded `cp "$RUNNER_TEMP/route-head.log" "$RUNNER_TEMP/route-pre12.log" ./`
(unguarded on purpose: a missing log fails at the copy with cp's own error,
not as a downstream containment reject) and invokes
`python3 tools/check_route_probe.py route-head.log route-pre12.log` with
cwd-contained paths. The locked containment contract in
`tools/check_route_probe.py` was NOT weakened.
**Status:** fixed [UNVALIDATABLE: CI-only invocation] — validated locally as
YAML-parse-clean; the real `$RUNNER_TEMP` path only executes on GitHub CI.

### WR-01: `#define private public` white-box seam is ill-formed, ODR-violating, and ABI-fragile

**Files modified:** `native/tests/video_renderer_fault_test.cc`
**Commit:** `51fd9f4`
**Applied fix:** Runtime layout probe `ProbeRingSeamLayout` added in the
seam-helpers section of the fault-test TU: snapshots `front_`,
`front_acquired_`, `queued_`, `in_use_`, `quarantine_[0..kMaxQuarantine-1]`,
`quarantine_count_`, `ring_size_` under `mutex_`, round-trips sentinel 101
(no live ring state can hold it) through `queued_` — the FIRST poked member —
restores it, and asserts every untouched neighbour reads back unchanged.
Called in `fallback-ring-exhaustion-skips-frame` after the
`ring_size_/quarantine_count_` white-box assert and BEFORE
`ArmRingHeal`/`ExhaustFallbackRing`; drift fails the scenario via
`Run::Invariant` (stdout failure report only — the golden trace is not
touched on success or failure). No production header change;
`video_renderer.h` stays byte-identical (D-01 zero-touch).
**Note (logic-adjacent):** the probe can only fail loudly on intra-TU
layout views plus the pre-existing cross-TU `ring_size_`/`quarantine_count_`
anchor; a hypothetical uniform cross-TU offset shift with consistent
neighbours remains covered by the existing golden-mismatch behaviour. Human
review of the probe placement is invited at verification time.

### WR-02: Teardown drain deletes another plugin instance's queued events

**Files modified:** `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp`
**Commit:** `3d8467d`
**Applied fix:** The destructor drain now computes this instance's root
exactly the way `PostEvent` does (`registrar_->GetView()` ->
`GetNativeWindow()` -> `GetAncestor(view, GA_ROOT)`) and passes it as
`PeekMessageW`'s hwnd filter instead of `nullptr`. With a null root the
drain is skipped entirely: the plugin could never have posted anywhere, and
a window that died had its posted messages flushed by DestroyWindow. The
field name was verified in-file: no stored root member exists; `PostEvent`
computes it per-call and the drain mirrors that idiom.

### WR-03: Impossible-state guard — drain re-checks a message id the PeekMessageW range filter already guarantees

**Files modified:** `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp`
**Commit:** `3d8467d` (folded into WR-02 — same loop, entangled edit)
**Applied fix:** Deleted `if (msg.message != event_message_) continue;`;
the `min == max == event_message_` guarantee is documented in the drain
comment instead of a runtime branch. Necessity-class deletion explicitly
directed by the fix scope; syntax-verified, behaviour-preserving.

### IN-04: Unused includes in the fault test

**Files modified:** `native/tests/video_renderer_fault_test.cc`
**Commit:** `3be72e2`
**Applied fix:** Removed `#include <atomic>`, `#include <condition_variable>`,
`#include <functional>`. `<cstdint>` kept (`uint64_t` from
`golden::Fake::Poke()` at the Sync helper). Verified no TU use of
`std::atomic` / `std::condition_variable` / `std::function` by grep before
removal.

## Skipped Issues

None — every in-scope finding was fixed.

## Verification (all gates run in the main checkout `D:\mpv_kit`)

| Gate | Command | Result |
| --- | --- | --- |
| Dart analysis | `flutter analyze packages/mpv_kit_video` | No issues found |
| Plugin syntax | `cl /Zs /W4 /WX /EHsc /std:c++17 /utf-8` + real CMake defs (`FLUTTER_PLUGIN_IMPL`, `VK_NO_PROTOTYPES`, `VK_USE_PLATFORM_WIN32_KHR`, `WIN32_LEAN_AND_MEAN`, `NOMINMAX`) and include set | OK (first attempt failed on my harness script missing `/EHsc` — flag omission in the check, not in the source; fixed and re-run) |
| Golden suite | `bash build/phase24/goldens/run_all.sh` (fault test exe rebuilt with the exact `build_all.bat` recipe first) | 13x rc=0, `ALL rc=0`; fault test `GOLDEN ok scenarios=8` |
| Golden freeze | `sha256sum -c .planning/phases/29-bugcln/evidence/golden-freeze-29.sha256` | 15/15 OK, `fault.txt` unchanged |
| Probe gate | `python -I tools/check_route_probe.py --self-test` | rc=0, cases=16 |
| Workflow YAML | `python -c "import yaml; yaml.safe_load(open('.github/workflows/macos-route.yml', encoding='utf-8'))"` | Parses clean; real invocation is CI-only [UNVALIDATABLE] |
| Protected surface | `git diff 62a38db..HEAD -- packages/mpv_kit_video/src` and `native/tests/golden` | empty (renderer src untouched; goldens untouched); plugin constructor delegate-ownership block untouched |

## Commits

| Finding | Commit |
| --- | --- |
| CR-01 | `8ceadd6` |
| WR-01 | `51fd9f4` |
| IN-04 | `3be72e2` |
| WR-02 + WR-03 | `3d8467d` |

REVIEW-FIX.md and the disposition addendum in 29-REVIEW.md are left
uncommitted for the orchestrator's docs commit, per the fixer contract.

---

_Fixed: 2026-12-03T14:24:00Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
