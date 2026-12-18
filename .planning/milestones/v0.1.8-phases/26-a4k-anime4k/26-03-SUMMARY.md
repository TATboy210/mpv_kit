---
phase: 26-a4k-anime4k
plan: 03
subsystem: video
tags: [anime4k, facade, auto-tier, renderer-gate, glsl-shaders, rollback, override]

# Dependency graph
requires:
  - phase: 26-a4k-anime4k
    plan: 01
    provides: Vendored 14-file Anime4K v4.0.1 assets, MANIFEST.txt, and Anime4kShaderStore copy-to-cache
  - phase: 26-a4k-anime4k
    plan: 02
    provides: Pure-Dart Anime4kMode/Variant/Chain/Gate and Player node-array glsl-shaders setters
provides:
  - Gated Anime4k facade (enable/disable/status) with dual-signal software/unknown rejection and immediate live read-back verification
  - Opt-in Anime4kAutoTier and pure Anime4kAutoPolicy strategy with pre-start manual snapshot rollback, permanent external-override disable, and benign tick swallow
  - mpv_kit_video barrel exports for anime4k.dart and shader_store.dart (backend_api.dart kept internal; MpvVideoBackend enum unchanged)
  - Updated mpv_kit_video CHANGELOG.md (0.1.8) and README.md (Anime4K section + third_party license pointer)
affects: [26-04, 26-05]

actuals:
  tokens: 18473
  tasks: 3
  commits: 3
plan_head_before: 2d50c68fe3705ca0d9453f72a75bbefa95ef09f4
plan_head_after: e563fe5253e9b3c2b0c49552b17058b2b2e7105c

tech-stack:
  added: []
  patterns:
    - Dual-signal renderer gate (MpvVideoBackend enum + ADR 0004 backendApiName first token via Anime4kGate.resolve) returning typed unsupported Anime4kStatus with zero glsl-shaders writes
    - Gate -> Anime4kShaderStore.ensureAll -> atomic node-array Player.setAnime4kChain -> synchronous live read-back verification (Anime4kApplyException on mismatch)
    - Opt-in Anime4kAutoTier in mpv_kit_video (Player untouched) with serialized single-in-flight ticks, pre-start manual chain rollback on stop(), permanent override disable, and benign tick swallow

key-files:
  created:
    - packages/mpv_kit_video/lib/src/anime4k/anime4k.dart
    - packages/mpv_kit_video/test/anime4k_gate_test.dart
    - packages/mpv_kit_video/test/anime4k_auto_tier_test.dart
  modified:
    - packages/mpv_kit_video/lib/mpv_kit_video.dart
    - packages/mpv_kit_video/CHANGELOG.md
    - packages/mpv_kit_video/README.md

key-decisions:
  - "Placed Anime4kAutoTier in mpv_kit_video (leaving Player in mpv_kit untouched, 0 AutoTier references) because renderer gating requires MpvVideoController.backend and .reason (PATTERNS §0.6)"
  - "Fixed conservative GPU device-name heuristic in Anime4kAutoPolicy: integrated/Apple-MoltenVK/software-rasterizer/unknown -> fast; discrete GeForce/Radeon RX/Arc -> hq; 4K+ source -> null; upscale ratio < 2x (or unknown target) -> primary modes only"
  - "Serialized async auto-tier ticks with generation tracking so stop() during an in-flight ensureAll deterministically waits and rolls back to the pre-start manual chain without partial chains or false override flags"
  - "Unified tier terminology across dartdoc, CHANGELOG 0.1.8, and README: fast = upstream low-end preset (manual default, D-02), hq = high-end preset; S/M/L/VL/UL documented as upstream single-stage cost-model vocabulary"

patterns-established:
  - "Facade testability via @visibleForTesting Anime4kBinding and Anime4k.forTesting / Anime4kAutoTier.forTesting enables full headless verification of gating, read-back, override, rollback, and concurrency without a live libmpv render context"

requirements-completed: [A4K-03]

coverage:
  - id: D1
    description: "Gated Anime4k facade (enable/disable/status) with dual-signal software/unknown rejection, D-02 fast default, asset SHA-256 ensureAll, atomic node-array apply, and live read-back confirmation"
    requirement: A4K-03
    verification:
      - kind: unit
        ref: "packages/mpv_kit_video/test/anime4k_gate_test.dart + test/video_controller_test.dart (19/19 passed; MpvVideoBackend freeze intact; barrel export count = 2)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Opt-in Anime4kAutoPolicy and Anime4kAutoTier with conservative table-driven policy, zero writes before start(), pre-start manual rollback on stop(), permanent external-override disable, and benign tick swallow"
    requirement: A4K-03
    verification:
      - kind: unit
        ref: "packages/mpv_kit_video/test/anime4k_auto_tier_test.dart (10/10 passed; Player AutoTier grep = 0; mpv_kit api_freeze_test + anime4k_chain_test 9/9 passed)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Documentation updates in mpv_kit_video CHANGELOG.md (0.1.8) and README.md (Anime4K usage, software unsupported constraint, fast/hq vocabulary, third_party license pointer)"
    requirement: A4K-03
    verification:
      - kind: other
        ref: "grep checks on packages/mpv_kit_video/{CHANGELOG.md,README.md} (## 0.1.8 present, Anime4K section present, zero forbidden glsl-shaders-clear/glsl-shader-bind spellings)"
        status: pass
    human_judgment: false

duration: 20min
completed: 2026-12-01
status: complete
---

# Phase 26 Plan 03: Gated Anime4K Facade, Opt-In Auto-Tier, and Package Docs Summary

**Implemented the gated `Anime4k` facade (`enable`/`disable`/`status` with typed unsupported on software/unknown renderers and immediate live read-back confirmation), opt-in `Anime4kAutoTier` + pure `Anime4kAutoPolicy` (default off, conservative GPU/resolution table, independent pre-start manual rollback, permanent external-override disable, benign tick swallow), barrel exports, and `mpv_kit_video` 0.1.8 docs**

## Performance

- **Duration:** 20 min
- **Started:** 2026-12-01T16:24:02Z
- **Completed:** 2026-12-01T16:44:13Z
- **Tasks:** 3
- **Files modified:** 6 (3 created, 3 modified)

## Accomplishments

- Built `Anime4k`, `Anime4kStatus`, `Anime4kApplyException`, and `@visibleForTesting Anime4kBinding` in `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart`, enforcing the full `gate -> store.ensureAll -> setAnime4kChain -> read-back` pipeline with `Anime4kVariant.fast` default (D-02) and zero `glsl-shaders` writes on software or unknown renderers.
- Exported `src/anime4k/anime4k.dart` and `src/anime4k/shader_store.dart` from `packages/mpv_kit_video/lib/mpv_kit_video.dart` while keeping `backend_api.dart` internal and preserving the frozen `MpvVideoBackend` `{vulkan, software}` enum.
- Built `Anime4kAutoPolicy` (pure strategy + ADR 0004 `extractDeviceName` + conservative GPU classifier) and `Anime4kAutoTier` (opt-in default off per D-01, zero writes before `start()`, debounced `videoParams` subscription, manual-chain snapshot/rollback on `stop()`, permanent external-override disable mirroring `Player._autoTuneDemuxer`, serialized async ticks, and benign tick swallow) entirely in `mpv_kit_video` without modifying `Player`.
- Added comprehensive headless unit test suites (`test/anime4k_gate_test.dart` and `test/anime4k_auto_tier_test.dart`) passing 45/45 across `mpv_kit_video` unit suites, `flutter analyze` clean with 0 issues, and `mpv_kit` `api_freeze_test` + `anime4k_chain_test` 9/9 passing.
- Opened `## 0.1.8` in `packages/mpv_kit_video/CHANGELOG.md` and added the `## Anime4K` section + `third_party/README.md` license pointer in `packages/mpv_kit_video/README.md` with unified `fast`/`hq` preset terminology and zero forbidden mpv option spellings.

## Task Commits

Each task was committed atomically:

1. **Task 1: Anime4k facade — gate → store → apply → read-back, typed unsupported** - `480668f` (feat)
2. **Task 2: Anime4kAutoTier — opt-in 纯策略 + 编排 + 独立回滚 + override 永久停用** - `5e10a05` (feat)
3. **Task 3: 文档 — CHANGELOG 0.1.8 节 + README Anime4K 节（unsupported 约束与 opt-in 语义）** - `e563fe5` (docs)

## Files Created/Modified

- `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart` - `Anime4k` gated facade, `Anime4kStatus`, `Anime4kApplyException`, `Anime4kBinding`, `Anime4kAutoPolicy`, and `Anime4kAutoTier`.
- `packages/mpv_kit_video/lib/mpv_kit_video.dart` - Added barrel exports for `src/anime4k/anime4k.dart` and `src/anime4k/shader_store.dart`.
- `packages/mpv_kit_video/test/anime4k_gate_test.dart` - Headless unit tests covering dual-signal gating, D-02 fast default, atomic replace, disable, asset/read-back exceptions, and `status()` derivation (14 tests).
- `packages/mpv_kit_video/test/anime4k_auto_tier_test.dart` - Table-driven `Anime4kAutoPolicy` matrix and `Anime4kAutoTier` lifecycle, override, rollback, benign swallow, and mid-flight stop tests (10 tests).
- `packages/mpv_kit_video/CHANGELOG.md` - Opened `## 0.1.8` section documenting the Anime4K facade, opt-in auto-tier, shader store, smoke metrics, and `crypto` dependency rationale.
- `packages/mpv_kit_video/README.md` - Added `## Anime4K` usage/constraints/tier-vocabulary section and updated `## License` to reference Anime4K in `third_party/README.md`.

## Decisions Made

- Kept `Anime4kAutoTier` inside `mpv_kit_video` rather than adding constructor parameters to `Player` (intentional plan-specified ownership boundary per PATTERNS §0.6: `Player` has no renderer `reason`/`backend`, so placing auto-tier there would violate software-backend gating).
- Recorded `_lastAppliedChain` even when `stop()` races an in-flight `facade.enable(...)` so `stop()`'s post-await rollback accurately identifies the in-flight write as auto-tier's own and restores the pre-start manual chain cleanly instead of misclassifying it as an external override.
- Used `final future = _sub?.cancel(); _sub = null; if (future != null) await future;` to satisfy `packages/mpv_kit_video`'s `cancel_subscriptions` lint cleanly with zero analyzer diagnostics.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Initial `flutter analyze` flagged `cancel_subscriptions` on a local copy of `_sub` inside `_cancelSubscription()` (`anime4k.dart`); invoking `_sub?.cancel()` directly resolved it cleanly with zero analyzer warnings.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 26-04 (multi-backend integration matrix & CI legs) can directly consume `Anime4k`, `Anime4kAutoTier`, `Anime4kShaderStore`, and `Anime4kStatus` from `package:mpv_kit_video/mpv_kit_video.dart`.
- Plan 26-05 (example Anime4K control panel) can bind directly to `Anime4k.enable`/`disable`/`status()` and `Anime4kAutoTier.start`/`stop()`.

## Review Follow-Up (26-REVIEW.md)

Resolved all 2 BLOCKER and 7 WARNING findings (plus 4 adjacent INFO items) from `26-REVIEW.md` in three atomic commits, with regression unit/widget tests added and all gates re-verified green:

1. **`c2e8a91`** (`fix(26-03): fix Anime4kAutoTier override/race bugs and Anime4k concurrency`)
   - **CR-01:** Removed `live.isEmpty` / `live.isNotEmpty` bypasses in `Anime4kAutoTier._runSingleTick` and `stop()`, strictly comparing live `glsl-shaders` against `_lastAppliedChain ?? _manualSnapshot` plus `_facade._opSeq` so manual `disable()` / `clearAnime4kChain()` permanently sets `_overridden` and `stop()` never overwrites a manual off with an old snapshot.
   - **CR-02:** Unpacked/verified assets via `_facade._store.ensureAll` before re-checking `_running`, `_overridden`, `_generation`, gate, `_facade._opSeq`, and live `glsl-shaders` synchronously — eliminating overwrites of concurrent manual changes and eliminating post-`stop()` extra mpv writes.
   - **WR-03:** Added monotonic `_opSeq` serialization in `Anime4k.enable()` and `disable()` so superseded slow `enable()` calls abort after `ensureAll` instead of overwriting newer `enable()`/`disable()` results.
   - **WR-04:** Caught both `StateError` and `MpvException` in `Anime4kAutoTier.stop()` rollback, moved internal state cleanup into `finally`, and added `stop({bool rollback = true})` for flicker-free manual handoff.
   - **WR-07:** Simplified `Anime4k._evaluateGateValues` to delegate directly to `Anime4kGate.resolve(reason, backend.name)` and removed the unused `backend_api.dart` import.
   - **IN-02:** Replaced short-edge ratio with aspect-preserving fit scale (`targetWidth >= width * 2 && targetHeight >= height * 2`) in `Anime4kAutoPolicy.select`.
2. **`97aa58f`** (`fix(26-03): verify staged shaders before rename and enforce absolute cache dirs`)
   - **WR-01:** Verified SHA-256 on in-memory bytes and staged `.tmp` files BEFORE renaming to `targetPath`; scoped failure cleanup strictly to this call's staged `.tmp` files so concurrent callers' published cache targets are never deleted.
   - **WR-02:** Enforced absolute forward-slash paths and rejected `~~` pseudo-paths in `defaultCacheDir()` (relative `XDG_CACHE_HOME` falls back to `$HOME/.cache`) and threw `Anime4kAssetException` in `resolveCacheDir()` / `ensureAll()` on relative or `~~` overrides.
   - **IN-03:** Tightened `_validateAssetName` to `^[A-Za-z0-9._-]+$` rejecting `.`, `..`, `:`, and NUL.
3. **`a46aa66`** (`fix(26-03): fix Anime4kPanel state/polling races, add CI A4K timeouts, redact CHANGELOG path`)
   - **WR-05:** Rendered `_actionError` on its own red line without overriding `model.supported`, cleared `_actionError` on `_rebindLive()`, triggered `setState` in non-live mode, switched manual mode/Off takeover to `autoTier.stop(rollback: false)` to prevent intermediate rollback chain flicker, and blocked 1s polling from reverting `_selectedVariant` during in-flight async actions.
   - **IN-01:** Displayed `custom (N)` / `custom(N)` for non-preset GLSL shader chains in `Anime4kPanel` and `DebugHud`, keeping `Off` unselected when custom shaders are active.
   - **WR-06:** Added `timeout-minutes: 90` on `.github/workflows/native-verify.yml`'s `integration-test` job and step-level timeouts (`30`/`30`/`15` min) on the three Linux A4K steps.
   - **IN-06:** Redacted local username path in `packages/mpv_kit_video/CHANGELOG.md` to `%LOCALAPPDATA%/mpv_kit/shader-cache`.

### Post-Review Verification

- `packages/mpv_kit_video`: `flutter analyze` 0 issues; unit suites (`anime4k_gate_test`, `anime4k_auto_tier_test`, `anime4k_store_test`, `video_controller_test`, `backend_api_test`, `mpv_video_test`) 58/58 passed.
- `packages/mpv_kit`: `api_freeze_test` + `anime4k_chain_test` 9/9 passed (`Player` AutoTier refs = 0).
- `example`: `flutter analyze` 0 issues on modified files; `anime4k_panel_test` + `hud_test` 17/17 passed.
- CI audit: `python tools/check_matrix.py` OK.
- Negative gates (`glsl-shaders-clear`, `glsl-shader-bind`, `http(s)://` in `lib/src/anime4k/`, `setPropertyString.*glsl-shaders`) and protected native diff (`packages/mpv_kit_video/src`, `native/tests`): 0 matches / empty.

---
*Phase: 26-a4k-anime4k*
*Completed: 2026-12-01*

## Self-Check: PASSED
