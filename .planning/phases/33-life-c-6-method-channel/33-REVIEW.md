---
phase: 33
reviewed: 2026-12-12T14:30:00Z
depth: standard
baseline: 8b71fa9
head: eea7c8a
review_scope_files:
  - packages/mpv_kit/lib/src/core/handle_lease.dart
  - packages/mpv_kit/lib/src/core/mpv.dart
  - packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc
  - packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm
  - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
  - packages/mpv_kit/test/handle_lease_test.dart
  - packages/mpv_kit/test/x9_orphan_core_test.dart
  - packages/mpv_kit/test/fixtures/x9_cell.dart
  - packages/mpv_kit_video/test/controller_channel_test.dart
  - example/integration_test/stale_handle_test.dart
  - .github/workflows/native-verify.yml
  - packages/mpv_kit/CHANGELOG.md
  - packages/mpv_kit/README.md
  - packages/mpv_kit_video/CHANGELOG.md
  - packages/mpv_kit_video/README.md
files_reviewed: 15
files_reviewed_list:
  - packages/mpv_kit/lib/src/core/handle_lease.dart
  - packages/mpv_kit/lib/src/core/mpv.dart
  - packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc
  - packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm
  - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
  - packages/mpv_kit/test/handle_lease_test.dart
  - packages/mpv_kit/test/x9_orphan_core_test.dart
  - packages/mpv_kit/test/fixtures/x9_cell.dart
  - packages/mpv_kit_video/test/controller_channel_test.dart
  - example/integration_test/stale_handle_test.dart
  - .github/workflows/native-verify.yml
  - packages/mpv_kit/CHANGELOG.md
  - packages/mpv_kit/README.md
  - packages/mpv_kit_video/CHANGELOG.md
  - packages/mpv_kit_video/README.md
findings:
  critical: 0
  high: 0
  medium: 3
  low: 1
  warning: 3  # tier mirror of medium (gsd pipeline parses warning/info)
  info: 1     # tier mirror of low
  total: 4
  necessity: 0
status: issues_found
---

# Phase 33: Code Review Report

**Reviewed:** 2026-12-12T14:30:00Z
**Depth:** standard (with cross-file tracing of the lease call chain into `MpvVideoController.create` (33-01, pre-range context), `Player.addDisposeHook`/`_dispose`, the plugin `Create`/`Handle` paths on all three platforms, `MpvApi::Load`, and the workflow step shell semantics)
**Files Reviewed:** 15
**Status:** issues_found

## Summary

Reviewed the phase 33 diff `8b71fa9..eea7c8a` (33-02..33-07 product + test + docs commits; 33-01's product commits `18a322b`/`8136e9e`/`02d7944` sit below the range start and were read as required context): the `waitIdle` async-carrier fix in `handle_lease.dart`, the create-scale bound change (`_createLeaseBoundUs`, 10 s) plus why-comments in `mpv.dart`, the three platform plugins' zero-handle guard (Windows) and dispose exemptions (all three), the new tests (`handle_lease_test.dart`, `controller_channel_test.dart` lease-exit group, `stale_handle_test.dart`, the X9 instrument pair), the two workflow add-lines, and the four CHANGELOG/README additions. Branch `feat/mpv-master-upgrade`; all reviewed files are byte-identical between `eea7c8a` and current HEAD, so every line citation below holds at HEAD. Working tree untouched (read-only review).

**Scope note.** `packages/mpv_kit_video/lib/src/video_controller.dart` has **zero diff** in this range — its lease acquire/release wiring landed in 33-01 (`8136e9e`), below `8b71fa9`. It is reviewed here as context because the range's semantics (snapshot wait, typed landing, rollback-vs-live-core) are defined against it. `player.dart` and `api_freeze_test.dart` are byte-identical to baseline (the §B protected-surface audit claim re-verified).

**Core logic verified clean.** The lease snapshot semantics are airtight by construction: `MpvVideoController.create` has no `await` between the first liveness gate (`video_controller.dart:191`, `_applyShaderCacheDir` → `tryGetProperty` → `_ensureAlive`) and `MpvCreateLease.acquire` (`:202`), so Dart's no-preemption guarantee makes the check-to-acquire stretch atomic — a dispose can never slip in un-counted; a create starting after `disposeAsync`'s prologue fails the gate before reaching `acquire`, so `waitIdle`'s call-time snapshot loses nothing. `disposeAsync`'s body is synchronous through the prologue to its first `await` (the lease wait), so concurrent re-entry stays impossible. `disposeAsync`'s wait shape (`.timeout` on a genuinely `Future<void>`-reified carrier, discard-and-report, never throws) is pinned by the fault test (`handle_lease_test.dart:99-127`). The sync `dispose()` entry's report-and-proceed check (`mpv.dart:278-284`) is fully synchronous and therefore cannot mis-count. The 10 s bound matches D3-ADDENDUM verbatim (33-DECISIONS §A) and is used at exactly one site. The plugin guards behave identically for the pinned contract: zero handle → `bad_args` "symbols/handle" on all three platforms (Windows rejects before `api.Load` at `mpv_kit_video_plugin.cpp:331-332`, macOS in the first gate at `MpvKitVideoPlugin.mm:333`, Linux via `if (!handle)` at `mpv_kit_video_plugin.cc:311` — the Linux check runs after `api.Load`, a pre-existing ordering difference that cannot change the pinned outcome since the test's nine fake symbol addresses pass `MpvApi::Load`'s null check, `mpv_api.h:33-51`); the dispose exemption is dispose-only on all three (setSize/setIccProfile/stats still `no_texture`), matching the CHANGELOG claim word for word.

**Three medium and one low finding below; no critical or high findings.** The mediums are: (1) the linux workflow add-line repeats `cd example` after the shell's working directory has already moved into `example`, so the newly claimed two-shard stale-handle leg is deterministically broken and was never executed anywhere; (2) the D3 typed-landing guarantee is conditional on the initial refresh rate being determinable — in the `hz <= 0` branch (the exact flutter #158721 state the code itself documents) a create landing inside `disposeAsync`'s lease wait can return a live controller whose dispose hook was silently dropped into the already-cleared hook table, reopening the exact hook-loss/texture-leak window D3's placement rationale claims to have closed; (3) beyond the 10 s bound the discard path reopens both windows the 6bb69b9 fix closed (destroy-vs-`mpv_render_context_create` worker race, rollback-vs-torn-down-core), and that residual is recorded nowhere.

## Medium Issues

### MD-01: linux add-line repeats `cd example` after the working directory already moved — the stale-handle leg can never run on linux and the step dies deterministically

**File:** `.github/workflows/native-verify.yml:333-334`
**Severity:** medium (delivered CI change is non-functional on one of its two shards; will turn the integration-test leg red on the next dispatch where the windows build succeeds)
**Issue:** Commit f67e60e adds the stale-handle run to the linux case as

```yaml
              cd example && xvfb-run -a flutter test integration_test/real_plugin_test.dart -d linux
              cd example && xvfb-run -a flutter test integration_test/stale_handle_test.dart -d linux
```

A `run:` step's working directory persists across lines within the same shell, and the step uses `shell: bash`, which GitHub invokes as `bash --noprofile --norc -e -o pipefail`. After line 333 the cwd is `<repo>/example`; line 334's `cd example` resolves to the nonexistent `<repo>/example/example`, fails with exit 1, and `-e` aborts the step — after real_plugin_test passed, with stale_handle never started. (Even without `-e`, the `&&` chain would silently skip the second test — the worse outcome.) The windows branch is correct precisely because it `cd example`s once and then lists bare commands (`:351-353`), and the macos branch's second line has no `cd` (`:343-348`) — the linux add-line is the only one that repeats the prefix. The claim "run the stale-handle integration file on the linux and windows legs (A2, two-shard basis)" therefore holds only on windows; the linux line was never executed anywhere (33-04 ran windows-only locally, per 33-04-SUMMARY rationale "本机仅 Windows 一腿", and the 33-07 hosted dispatch run 48962727631 had the integration-test job skipped by the upstream windows build failure — WINDOWS.md:204 — so the bug is latent until the next green dispatch).
**Suggested fix:** Drop the second `cd example`; the shell is already in `example`:

```yaml
              cd example && xvfb-run -a flutter test integration_test/real_plugin_test.dart -d linux
              xvfb-run -a flutter test integration_test/stale_handle_test.dart -d linux
```

(`LD_LIBRARY_PATH`/`PATH` are exported above the `case` and persist into the second command.)

### MD-02: D3's "a create landing during the lease wait fails typed" guarantee is conditional — in the `hz <= 0` branch a landing create assembles successfully and its dispose hook is silently dropped (zombie controller, leaked render context)

**File:** `packages/mpv_kit_video/lib/src/video_controller.dart:243-244, 458` (context; unchanged in range) against `packages/mpv_kit/lib/src/core/mpv.dart:343-345`
**Severity:** medium (correctness hole in the phase's central guarantee; narrow trigger, native-resource-leak consequence)
**Issue:** D3's placement rationale (33-DECISIONS §A, reason (c)) and the `disposeAsync` comment (`mpv.dart:343-345`: "a create landing during this wait fails typed at its assembly (the core reports disposed) and rolls its texture back") assert an unconditional typed landing. Mechanically, a create whose channel reply lands while `disposeAsync` is parked in the lease wait touches the disposed core in exactly two places, both conditional:

1. `controller._syncInitialRefreshRate()` → `syncDisplayRefreshRate(hz)` — the property write that D3 names as the guaranteed `_ensureAlive` hit **early-returns without touching the core when `hz <= 0`** (`video_controller.dart:458`: `if (_disposed || hz <= 0 || hz == _autoDisplayFps) return;`). `hz` is 0 when the native `getDisplayRefreshRate` probe fails/unimplemented (Linux/macOS fall into the `no_texture` `PlatformException` catch and yield 0) *and* `PlatformDispatcher.instance.displays` is empty or reports 0 — the long-standing flutter #158721 state the code itself documents in the same method's doc comment.
2. The d3d11-only hwdec prune (`video_controller.dart:252-255`) — skipped on every non-d3d11 backend (vulkan/opengl/software).

With a non-d3d11 backend and `hz <= 0`, the assembly completes: `player.addDisposeHook(controller.dispose)` (`:243`) appends into `_disposeHooks` **after** `Player._dispose` already snapshotted and cleared it (`player.dart:1409-1410`, the exact copy+clear lines D3's rationale (b) cites), so the hook can never run; `create` then `return`s a live controller bound to a core the teardown is about to destroy. Consequences: the native render context is never freed (texture leak until process exit), `_live[textureId]` keeps the zombie registered for native-event routing, and — in `stale_handle_test.dart` s2, which explicitly tolerates the `controller` outcome (`:217-220`) — the test's own `landed.dispose()` would then free a render context whose core is already gone (`mpv_render_context_free` after `terminate_destroy` = UB). The 33-02 unit matrix cannot see this: its mock always answers `getDisplayRefreshRate` with 60.0. The D3-ADDENDUM's "closing the rollback-vs-torn-down-core window by construction" inherits the same conditionality.
**Suggested fix:** Make the landing typed unconditionally. Minimal product-side option without touching the frozen `player.dart`: in `create`, after the reply validates, bail typed before registering when the owner is already tearing down, e.g.

```dart
if (player.mpv.isDisposed) {
  await _release(textureId); // texture exists natively; free it against the still-live core
  throw StateError('Player disposed while create was in flight');
}
```

placed immediately before `_live[textureId] = controller;` — or have `Player.addDisposeHook` reject once `_disposed` is set (safe: no await exists between `_disposed = true` and the hook snapshot, so no legitimate caller can hit it). Either converts the zombie into the D3-intended StateError-and-rollback on every path.

### MD-03: beyond the 10 s bound the discard path reopens both windows the fix closed, and that residual is recorded nowhere

**File:** `packages/mpv_kit/lib/src/core/mpv.dart:360-371, 355-359`
**Severity:** medium (unrecorded residual with a native-crash failure mode, same protection surface as the crash this phase spent 33-04 closing)
**Issue:** The 10 s `_createLeaseBoundUs` wait is discard-and-report. For a create wedged past 10 s (hung driver inside `mpv_render_context_create` — the scenario's own root cause, merely moved from 120 ms to 10 s), the abandonment proceeds to quit → SHUTDOWN wait (120 ms) → `terminate_destroy` while the plugin's worker thread is still inside `mpv_render_context_create` on that same core: the identical silent fast-fail of 33-04's five-for-five reproductions. The late landing, whenever the channel finally returns, then rolls back through channel `dispose` against the destroyed core — `mpv_render_context_free` after `mpv_terminate_destroy` is UB — and, through MD-02's hole, can additionally zombie-register. The comment at `mpv.dart:355-359` claims "closing the rollback-vs-torn-down-core window **by construction**"; that construction holds only while the wait is not abandoned, and the abandonment is exactly what the bound exists to do. Unlike the sync-entry residual (RESIDUAL (33-04) in 33-DECISIONS §A) and the X9 known-limitation (RULING X9 + CONCERNS), this beyond-bound residual is recorded in neither `deferred-items.md`, `33-DECISIONS.md`, nor `CONCERNS.md` — a future reader of the why-comment will believe the window is closed, full stop. (Secondary effect of the same abandonment: the abandoned `waitIdle` future and its lease stay pending forever if the wedged channel never returns — harmless bookkeeping, released when the `Mpv` is collected, but worth naming in the same entry.)
**Suggested fix:** Record the residual where the other two residuals live — one line in `deferred-items.md` and/or a `RESIDUAL (33-04b)` line in 33-DECISIONS §A: "beyond `_createLeaseBoundUs` the discard path reopens the destroy-vs-create-worker race and the rollback-vs-torn-down-core window; accepted bounded tradeoff (10 s ≫ 1–2 s driver scale), ruling deferred" — and soften the `mpv.dart:355-359` comment to "closed by construction **within the bound**".

## Low Issues

### LO-01: discard-scenario test comment still cites the superseded 120000 µs bound

**File:** `packages/mpv_kit/test/handle_lease_test.dart:180-182`
**Severity:** low (stale doc-vs-code; the test itself is correct and deliberately runs the tested bound)
**Issue:** The comment on the 'disposeAsync past the bound abandons the lease wait and reports' test reads "the 120000 µs snapshot wait abandons with a report (discard-and-report)". Since 6bb69b9 / D3-ADDENDUM the tested bound is `_createLeaseBoundUs` = 10 000 000 µs (10 s) — the test now parks ~10 s of real wall clock inside `disposeAsync()` (its sibling in `controller_channel_test.dart`, 'dispose past the bound', does the same and gets the bound right, naming `_createLeaseBoundUs` explicitly). The stale comment misdescribes both the scenario duration and the code under test; a reader sizing the suite or bisecting a timeout failure will start from the wrong constant.
**Suggested fix:** Reword to "the 10 s create-lease bound (`_createLeaseBoundUs`) abandons with a report", matching the mpv.dart comments and the controller_channel_test wording.

## Verified non-findings (explicitly checked, deliberately not raised)

- **Snapshot-vs-concurrent-acquire** — airtight by construction: no `await` between the liveness gate (`video_controller.dart:191`) and `acquire` (`:202`) makes the stretch atomic; post-prologue creates fail the gate before `acquire`; sync `dispose()` is synchronous end-to-end so its report-and-proceed count cannot be stale; concurrent `disposeAsync` re-entry returns at the `_disposed` gate (synchronous prefix). `necessity: 0` — every guard in the range defends a state with recorded evidence (the 33-04 five-for-five crash, the stale-handle sequences the integration test exercises for real).
- **`waitIdle` async-carrier fix (33-02)** — the reified-type reasoning is correct: a non-async body returning `Future.wait(...)` reifies `Future<List<void>>` beneath the `Future<void>` signature and `Future.timeout`'s `onTimeout` argument check fires at registration on every non-empty snapshot; the async form reifies `_Future<void>`. Pinned both halves in `handle_lease_test.dart:99-127` (runtime-type comparison against a same-instantiation carrier, plus the exact bound shape registered while the snapshot is non-empty).
- **Platform guards** — zero handle → `bad_args` "symbols/handle" verbatim on all three; dispose exemption dispose-only on all three; Windows guard placed before `api.Load` so no renderer work precedes rejection; Linux's after-`Load` order is pre-existing and cannot change the pinned outcome; exemption placement ahead of the per-method dispatch also makes a missing/non-int textureId dispose a clean no-op (consistent idempotent-teardown semantics, matching the CHANGELOG's "idempotent teardown semantics moved down into the native side").
- **api-freeze surface** — the range adds only a private `static const int _createLeaseBoundUs` and re-bounds a private wait; `lib/mpv_kit.dart` and `test/api_freeze_test.dart` are byte-identical to baseline; `Mpv`/`Player` gain zero members; `MpvCreateLease.waitIdle`'s public signature is unchanged.
- **Test determinism (zero-flake contract)** — all new test code converges by Completer gates, event streams, `pumpEventQueue`, or subprocess exit codes; the only timed waits are the tested bound itself (the two 10 s discard scenarios, sanctioned by the plans as "the one timed wait") and fail-loudly caps (30 s steps, 90 s X9 cell bound, 8 s wakeup window, 15 min suite cap). Zero new `Future.delayed`/`Timer`/polling (the pre-existing 20 ms letterbox loop in `controller_channel_test.dart` is out of range and untouched in behavior).
- **X9 harness semantics** — crash-as-data, never-suite-failure is the recorded D5/RULING X9 contract, not a missed assertion; the one pass condition (`containsAll`) is exactly what the contract allows; subprocess kill(-9) is bounded and recorded as `kind=timeout`; `dart_test.yaml` declares `failure-injection` without skip, so the plain-suite Dart legs execute the cells too (consistent with the hosted X9 rows in WINDOWS.md:204).
- **CHANGELOG/README accuracy** — every behavioral claim checked against code: zero-handle "all three platforms (Windows previously lacked the check)" ✓; dispose exemption dispose-only with the four still-gated methods ✓; lease entry's wait/report/discard/typed-StateError split matches both entries ✓; README "Since 0.1.10" sentences match. The `0.1.10` section vs pubspec `0.1.9` split is the 31-REVIEW-DISPOSITION item 1, deferred by design (user Gate B ruling; bump ships in the Phase 36 release chain) — not re-raised.
- **Workflow add-lines otherwise clean** — windows line sits inside the existing `cd example` block; zero deletions anywhere in the file; macos dead branches untouched; the two added tests carry `MPV_KIT_REQUIRE_LIBMPV=1` on their legs, so a missing library fails loudly rather than skip-greens.

---

_Reviewed: 2026-12-12T14:30:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard (baseline `8b71fa9`, head `eea7c8a`)_
