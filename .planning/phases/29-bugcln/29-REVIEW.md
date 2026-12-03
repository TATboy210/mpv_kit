---
phase: 29-bugcln
reviewed: 2026-12-03T00:00:00Z
depth: deep
files_reviewed: 15
files_reviewed_list:
  - packages/mpv_kit_video/src/video_renderer.cc
  - native/tests/video_renderer_fault_test.cc
  - native/tests/golden/fault.txt
  - packages/mpv_kit/lib/src/core/events.dart
  - packages/mpv_kit/test/event_pump_test.dart
  - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
  - packages/mpv_kit/lib/src/ffi/library.dart
  - tools/gen_options.dart
  - packages/mpv_kit/lib/src/generated/options.dart
  - tools/check_route_probe.py
  - packages/mpv_kit_libs/lib/src/tar.dart
  - example/integration_test/anime4k_smoke_test.dart
  - .github/workflows/release.yml
  - .github/workflows/macos-route.yml
  - native/patches/UPSTREAM.md
findings:
  critical: 1
  warning: 3
  info: 6
  total: 10
  necessity: 1
status: issues_found
---

# Phase 29: Code Review Report

**Reviewed:** 2026-12-03
**Depth:** deep
**Files Reviewed:** 15
**Status:** issues_found

## Summary

Reviewed `git diff 59197f8..HEAD` (product files of the Phase 29 cleanup: #4
PickBackBuffer sentinel, #10 null-data guards, #12 teardown flag + drain,
IN-03 generator single-caliber, MIM-431 probe containment, IN-02r publish
concurrency, DC-1..DC-3 dead-code deletions, WR-01 UPSTREAM.md row).

The three native/Dart defect fixes themselves are correct and well-gated:
the #4 sentinel has exactly one call site (`video_renderer.cc:794`) and the
`back < 0` check sits after the resize block where all ring markers are
reset (so the resize path can never produce a false sentinel); the fault
test genuinely exhausts the fallback ring and the refrozen golden rows
(`render skip` → `event render_error ring exhausted` → `recovered`, no
`render buf=` for the exhausted frame) prove the degrade; the #10 guards
match CONCERNS #10's exact scope with a correct seam and RED-verified
tests; options.dart regeneration is header-count-only (817 `static const`
members verified); all three deletions are provably unreferenced; the API
freeze holds (`readTarGz` was never exported by `mpv_kit_libs`; `tar.dart`
is not in the package export list) and both protected surfaces are
respected (`video_renderer.h` byte-absent from the diff; the delegate
ownership block in the plugin constructor untouched).

One blocker: the new MIM-431 containment rule in
`tools/check_route_probe.py` rejects the exact paths its only real caller
(`.github/workflows/macos-route.yml` "Pixel parity" step) passes —
`$RUNNER_TEMP` logs resolve outside the workspace, so every push/PR run of
that workflow will now exit 2. One warning each on the `#define private
public` test seam (portability/ODR), the cross-instance message-id drain,
and one necessity finding (a provably dead range re-check in the drain).

## Critical Issues

### CR-01: Probe containment rule breaks its only real caller (macos-route CI passes RUNNER_TEMP paths)

**File:** `tools/check_route_probe.py:423-439` (breaks `.github/workflows/macos-route.yml:143-145`)
**Issue:** `read_contained()` rejects any path that does not resolve inside
`os.getcwd()` and exist. The only non-self-test caller, the "Pixel parity"
step of `macos-route.yml` (trigger: push to main + every pull_request),
invokes `python3 tools/check_route_probe.py "$RUNNER_TEMP/route-head.log"
"$RUNNER_TEMP/route-pre12.log"` from the default working directory
(`GITHUB_WORKSPACE`). `$RUNNER_TEMP` on GitHub-hosted runners is
`<work-root>/_temp`, outside the workspace checkout, so `os.path.relpath`
returns a `..`-leading path → `ROUTE-PARITY REJECT outside-root` → exit 2 →
the job fails on every run. The new self-test containment cases only
exercise in-cwd synthetic paths, so the gate that was run
("cases=16") cannot catch this. This is exactly the "does the validation
break any legitimate caller?" failure the triage checkpoint was meant to
exclude.
**Fix:** Either (a) copy the logs into the workspace before invoking — in
`macos-route.yml`'s "Pixel parity" step add
`cp "$RUNNER_TEMP"/route-*.log ./` and pass the local names; or (b) relax
`read_contained` to accept any existing file whose *resolved* location was
explicitly given (drop the cwd-escape rule, keep `os.path.isfile` +
`realpath` symlink containment). Option (a) preserves the containment
contract the phase locked and is the smallest change.

## Warnings

### WR-01: `#define private public` white-box seam is ill-formed, ODR-violating, and ABI-fragile in the gate that protects fix #4

**File:** `native/tests/video_renderer_fault_test.cc:77`
**Issue:** The seam redefines the keyword `private` to include
`video_renderer.h` (ill-formed per [macro.names]/2) and produces a TU whose
class definition differs in access from every other TU (ODR violation).
Correctness additionally rests on non-static data members of
`VideoRenderer` (poked under `r->mutex_`: `queued_`, `in_use_`,
`quarantine_[kMaxQuarantine]`, plus `ring_size_`/`quarantine_count_`)
laying out identically between the flipped TU and the normally-compiled
renderer objects — an ABI assumption the comment reasons about for MSVC,
but meson registers this test unconditionally ("runs on every platform and
under the sanitizers"), so GCC/Clang TUs also flip access. All current
major compilers keep declaration order here, so it works today; a future
edit that interleaves an access specifier between these members, or a
compiler/ABI change, would make `ReadRing`/`WriteRing`/`ExhaustFallbackRing`
silently poke adjacent members instead — corrupting the very renderer the
test is supposed to exercise, without a compile error.
**Fix:** Keep the seam but make the layout assumption self-checking: after
`Start()`, round-trip one sentinel through `ReadRing`/`WriteRing` on a
scratch renderer and compare the untouched neighbours (`front_`,
`quarantine_[kMaxQuarantine-1]` boundary, `mutex_` address deltas) — fail
the scenario on drift. Durable alternative once D-01's byte-freeze lifts:
declare a `friend struct RingSeamAccess;` in `video_renderer.h` and route
the pokes through it.

### WR-02: Teardown drain deletes another plugin instance's queued events (session-global message id, no hwnd filter)

**File:** `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:188-192`
**Issue:** `event_message_` is `RegisterWindowMessageW(L"mpv_kit_video.event")`
(line 154) — a fixed name, so every plugin instance in the session shares
one id. The destructor drain uses `PeekMessageW(&msg, nullptr,
event_message_, event_message_, PM_REMOVE)` and deletes the `PendingEvent*`
in `msg.lParam` for **every** message with that id on the platform thread,
regardless of which top-level window it was posted to. With two
concurrently-alive plugin instances on one platform thread (Flutter
multi-engine / custom multi-window embedding, both legal), instance A's
teardown removes and deletes instance B's queued `PendingEvent`s. It is
memory-safe (PM_REMOVE is a single claim; B's delegate can never
double-free a removed message) but B silently loses in-flight events —
dropped `event` deliveries on B's channel with no log.
**Fix:** Filter by target window, which `PeekMessageW` already returns:
capture this instance's `root` (as `PostEvent` computes it) and in the
drain loop skip/requeue `msg.hwnd != our_root`. No requeue is needed —
messages for other roots were only ever visible via the `nullptr` hwnd;
use the specific hwnd in `PeekMessageW` instead of `nullptr` so the drain
touches only this instance's queue.

### WR-03: Impossible-state guard — drain re-checks a message id the PeekMessageW range filter already guarantees

**File:** `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:190`
**Category:** necessity
**Issue:** `if (msg.message != event_message_) continue;` cannot fire:
`PeekMessageW` was called with `min == max == event_message_` (line 188),
which restricts retrieval to that message id inclusive (WM_QUIT is outside
the 0xC000+ registered range and PeekMessage never returns it unless
in-range). The branch defends against a state the same statement three
lines up rules out.
**Fix:** Delete the check; if it is meant to document the ownership
invariant, say so in the comment instead of a runtime branch.

## Info

### IN-01: #10 guard coverage is asymmetric — four decode sites retain the identical null-data exposure

**File:** `packages/mpv_kit/lib/src/core/events.dart:42,65,68,76`
**Issue:** `logMessage` (`_log(data.cast())`), `startFile` (`data.cast<...>().ref`),
`endFile` (`_endFile(data.cast())`) and `clientMessage` (`_clientMessage(data.cast())`)
still dereference `data` unguarded. Per the mpv contract these are never
null either — the same premise that justified guarding
`getPropertyReply`/`propertyChange`/`hook` — so either the contract is
trusted at every site or defended at every site. CONCERNS #10 locked the
three-site scope, so this matches the plan; recorded so the residual
exposure is a known, deliberate state rather than an oversight.
**Fix:** If defense-in-depth at the FFI boundary is the standing policy,
apply the same `data == nullptr` degrade shape at these four sites in a
later phase.

### IN-02: Test seam `debugNullDataForTesting` is a production-evaluated mutable static

**File:** `packages/mpv_kit/lib/src/core/events.dart:37,118`
**Issue:** `decode()` evaluates `debugNullDataForTesting == e.eventId` on
every event in production; the seam itself does not leak — it is
`@visibleForTesting`, `lib/src`-private, never set by any production code
(verified by grep), and every test resets it inline and via `addTearDown`.
Residual risk: if a test crashes between set and reset, later decodes in
the same process degrade silently; acceptable for a test-only static.
No change required.

### IN-03: #12 accepted residual — in-flight post between flag check and PostMessageW leaks one PendingEvent

**File:** `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:184-186,402-412`
**Issue:** The race is real and the leak certain if it hits:
`PostEvent` runs on render threads, `posting_enabled_.load()` (line 409)
and `PostMessageW` are two steps; a destructor can interleave
`store(false)` + drain between them, after which the delegate is
unregistered and the late message dispatches to `DefWindowProc`, where the
`lParam` is ignored — the `PendingEvent` is never freed. Bounded to one
allocation per racing post and documented at the drain site; explicitly
accepted by the triage lock (CONCERNS #12 "accepted bounded residual").
No action; a mutex covering {flag-check + PostMessageW} vs {store + drain}
would close it if the residual ever needs to go.

### IN-04: Unused includes in the fault test

**File:** `native/tests/video_renderer_fault_test.cc:43,45,50`
**Issue:** `<atomic>`, `<condition_variable>` and `<functional>` are added
by this diff but nothing in the TU uses `std::atomic`,
`std::condition_variable` or `std::function` (the seam uses plain
`std::mutex`). Dead includes slow the build and mask missing includes
elsewhere.
**Fix:** Remove the three unused includes (`<cstdint>` stays — `uint64_t`
at line 516).

### IN-05: release.yml has no job-level `timeout-minutes` anywhere (pre-existing)

**File:** `.github/workflows/release.yml` (whole file; publish job at 372-426)
**Issue:** Zero `timeout-minutes` occurrences in the workflow; a stuck
build or publish job holds the runner until GitHub's 6-hour default. The
concurrency hunk under review is correct (per-tag group,
`cancel-in-progress: false` = queue-not-cancel, job-scoped so builds stay
parallel — matches IN-02r's "per tag" wording and the fact that the
publish is `gh release create`, where same-tag serialization is the
correct scope). The missing timeouts are pre-existing, adjacent to the
reviewed hunk; recorded per the CI rubric, not charged to this phase.
**Fix:** Add `timeout-minutes` per job in a later hygiene pass.

### IN-06: Containment edge cases in `read_contained`

**File:** `tools/check_route_probe.py:433,439`
**Issue:** Two minor rule imperfections: (a) the escape test is
`relpath(...).startswith("..")`, which also rejects a legitimate
cwd-contained file whose *name* begins with `..` (e.g. `..odd.log`) —
comparing the first path component against `os.pardir` is exact; (b)
`os.path.isfile` follows symlinks, so a symlink inside the working
directory pointing outside passes containment. Both are marginal for a
developer-run diagnostic tool and subsumed by fixing CR-01.
**Fix:** Use `rel.split(os.sep)[0] == os.pardir`; if containment should be
robust, compare `os.path.realpath` against the cwd.

---

_Cross-checks that produced no findings: all `PickBackBuffer` call sites
(one, `video_renderer.cc:794`) handle `-1`; the resize path resets ring
markers to -1 before picking, so the sentinel check at 856 can never
mis-fire there; `SkipFrame()` + `kFailed` flows through `OnRenderResult`'s
backoff/emission correctly and matches the refrozen golden rows; golden
freeze `29-bugcln/evidence/golden-freeze-29.sha256` verifies 15/15 OK
including the refrozen `fault.txt`; `readTarGz`, `compare_pixel` and the
private shader_store import are unreferenced (Dart top-level functions are
not FFI symbols and Dart has no runtime reflection); the regenerated
`options.dart` differs only on the header count line and contains exactly
817 `static const` members; the #10 seam cannot alter production decode
behavior; the API freeze holds and both protected surfaces (renderer
lifecycle/ring design, plugin delegate ownership block) are untouched._

_Reviewed: 2026-12-03_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_

## Disposition Addendum (fix pass, 2026-12-03T14:20:44Z)

Applied by the `--fix` pass on the same day as the review, against
`feat/mpv-master-upgrade` @ 62a38db. Four atomic commits, one per directed
finding group (`fix(29): ...`). Protected surface held: `git diff
62a38db..HEAD -- packages/mpv_kit_video/src` is empty, `native/tests/golden/`
untouched (freeze 15/15 OK re-verified after the fixes), and the plugin's
delegate-ownership block in the constructor is untouched.

- **CR-01** fixed `8ceadd6` — "Pixel parity" step now copies
  `$RUNNER_TEMP/route-head.log` / `route-pre12.log` into the workspace
  (unguarded `cp`, so a missing log fails at the copy with cp's own error)
  and invokes `tools/check_route_probe.py route-head.log route-pre12.log`
  with cwd-contained paths. The locked containment contract in
  `check_route_probe.py` was NOT weakened (option (a) of the review).
  [UNVALIDATABLE: CI-only invocation — validated locally as YAML-parse-clean
  and by `check_route_probe.py --self-test` rc=0 cases=16; the real runner
  path executes only on GitHub CI.]
- **WR-01** fixed `51fd9f4` — `ProbeRingSeamLayout` added inside the
  fault-test TU (seam-helpers section): sentinel 101 round-trip through
  `queued_` (first poked member) under `mutex_`, plus untouched-neighbour
  check (`front_`, `front_acquired_`, `in_use_`, whole `quarantine_`,
  `quarantine_count_`, `ring_size_`), called in
  `fallback-ring-exhaustion-skips-frame` before the first poke reliance
  point; drift fails the scenario via `Run::Invariant`. Silent on success —
  no trace lines added, `golden/fault.txt` stays at its 29-02 refrozen state
  (rebuilt binary: `GOLDEN ok scenarios=8`, freeze OK). No production header
  change; `video_renderer.h` byte-untouched.
- **WR-02** fixed `3d8467d` — destructor drain filters by this instance's
  root (computed the same way `PostEvent` does: `GetView()` ->
  `GetNativeWindow()` -> `GetAncestor(GA_ROOT)`) instead of the
  thread-global queue; drain skipped entirely on null root (never posted
  anywhere; a dead window's posts were flushed by DestroyWindow).
- **WR-03** fixed `3d8467d` — dead `if (msg.message != event_message_)
  continue;` deleted; the ownership/`min == max` guarantee is documented in
  the drain comment instead of a runtime branch.
- **IN-04** fixed `3be72e2` — `<atomic>`, `<condition_variable>`,
  `<functional>` removed; `<cstdint>` kept (`uint64_t`); TU still compiles
  `/W4 /WX` and the golden suite stays green.
- **IN-01**, **IN-02**, **IN-03**, **IN-05** documented-residual — accepted
  by the review itself (locked scopes / accepted residuals / pre-existing,
  not charged to this phase); no fix applied, no code touched.
- **IN-06** documented-residual — not in the directed fix scope; the review
  notes both edge imperfections are marginal for a developer-run diagnostic
  and CR-01 was fixed via option (a), which does not alter
  `read_contained`.

### FIXES COMPLETE

| Finding | Disposition | Commit | Verification |
| --- | --- | --- | --- |
| CR-01 | fixed [UNVALIDATABLE: CI-only invocation] | `8ceadd6` | YAML parse OK; probe self-test rc=0 cases=16; containment rule unweakened |
| WR-01 | fixed | `51fd9f4` | fault test rebuilt `/W4 /WX` OK; `GOLDEN ok scenarios=8`; freeze 15/15 OK |
| WR-02 | fixed | `3d8467d` | `cl /Zs /W4 /WX /EHsc /std:c++17 /utf-8` OK (real CMake defs) |
| WR-03 | fixed | `3d8467d` | same `/Zs` pass; branch was provably unfirable |
| IN-04 | fixed | `3be72e2` | rebuild `/W4 /WX` OK after removal; golden suite green |
| IN-01 | documented-residual | — | per review: matches CONCERNS #10 locked scope |
| IN-02 | documented-residual | — | per review: no change required |
| IN-03 | documented-residual | — | per review: triage-accepted bounded residual (CONCERNS #12) |
| IN-05 | documented-residual | — | per review: pre-existing, later hygiene pass |
| IN-06 | documented-residual | — | not in directed fix scope; read_contained unmodified |

Gate results after all fixes: `flutter analyze packages/mpv_kit_video` — No
issues found; plugin cpp `/Zs /W4 /WX /EHsc` — OK;
`build/phase24/goldens/run_all.sh` — 13x rc=0, `ALL rc=0`;
`golden-freeze-29.sha256` — 15/15 OK (fault.txt unchanged);
`check_route_probe.py --self-test` — rc=0, cases=16. All gates ran in the
main checkout `D:\mpv_kit` (workflow.use_worktrees=false — no worktree was
created; commits went directly onto `feat/mpv-master-upgrade`).
