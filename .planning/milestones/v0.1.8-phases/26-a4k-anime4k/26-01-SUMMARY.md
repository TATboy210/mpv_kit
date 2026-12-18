---
phase: 26-a4k-anime4k
plan: 01
subsystem: video
tags: [anime4k, glsl, shaders, flutter-assets, sha256, vulkan, gpu-next, libplacebo]

# Dependency graph
requires:
  - phase: 24-lcyc
    provides: gpu-shader-cache-dir configured on create (behavior assertion ownership transferred to Phase 26)
provides:
  - Vendored Anime4K v4.0.1 14-file GLSL covering set + LICENSE + MANIFEST.txt as Flutter package assets in mpv_kit_video
  - Anime4kShaderStore copy-to-cache with per-file SHA-256 verification, atomic temp+rename writes, and failure cleanup
  - Single-backend Windows Vulkan gpu-next tracer smoke test proving full asset -> cache -> node-array glsl-shaders -> render -> disable chain
  - Upstream GLSL_Instructions.md @ v4.0.1 exact 12-chain table (correcting PATTERNS §4.3 derived secondary-mode order and C+A Restore variant)
  - Captured libplacebo/mpv shader-load log lines and gpu-shader-cache-dir observations for Plan 26-04 matrix assertions
affects: [26-02, 26-03, 26-04, 28-legal]

actuals:
  tokens: 210029
  tasks: 3
  commits: 3
plan_head_before: 639bfa4442d83bcd22b76433bf8e29917acb83f0
plan_head_after: 88be08eb3b463049401c93f2651ae6de5a646f0e

tech-stack:
  added: [crypto ^3.0.8 (mpv_kit_video), Anime4K v4.0.1 GLSL shaders (MIT / AutoDownscalePre Unlicense)]
  patterns:
    - Flutter package-asset addressing (`packages/mpv_kit_video/assets/anime4k/<file>`) with copy-to-cache
    - Per-file SHA-256 MANIFEST verification + atomic temp-file rename + full-chain rollback on mismatch
    - Absolute forward-slash per-user cache paths (`<cacheBase>/mpv_kit/anime4k/v4.0.1/`) for `config=no` libmpv
    - Separator-free `mpv.setProperty('glsl-shaders', List<String>)` node-array write and empty-list clear

key-files:
  created:
    - packages/mpv_kit_video/assets/anime4k/Anime4K_AutoDownscalePre_x2.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_AutoDownscalePre_x4.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Clamp_Highlights.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_M.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_S.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_Soft_M.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_Soft_S.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_Soft_VL.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_VL.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_CNN_x2_M.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_CNN_x2_S.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_CNN_x2_VL.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_Denoise_CNN_x2_M.glsl
    - packages/mpv_kit_video/assets/anime4k/Anime4K_Upscale_Denoise_CNN_x2_VL.glsl
    - packages/mpv_kit_video/assets/anime4k/LICENSE
    - packages/mpv_kit_video/assets/anime4k/MANIFEST.txt
    - packages/mpv_kit_video/lib/src/anime4k/shader_store.dart
    - packages/mpv_kit_video/test/anime4k_store_test.dart
    - example/integration_test/anime4k_smoke_test.dart
  modified:
    - packages/mpv_kit_video/third_party/README.md
    - packages/mpv_kit_video/pubspec.yaml

key-decisions:
  - "Vendored exact 14-file Anime4K v4.0.1 union covering all 12 official GLSL_Instructions.md chains (confirming Anime4K_Restore_CNN_Soft_S.glsl is required for Mode B+B Fast; zero L/UL files needed)"
  - "Added crypto ^3.0.8 to mpv_kit_video for SHA-256 verification (same audited version as workspace mpv_kit_libs) instead of hand-rolling SHA-256"
  - "Anime4kShaderStore writes via sibling temp file + atomic rename and deletes all files written during an ensureAll call if any post-copy verification or load fails, preventing half-verified cache states"
  - "Verified upstream secondary chains (A+A, B+B, C+A) place AutoDownscalePre_x2 and AutoDownscalePre_x4 BEFORE the second Restore stage, and Mode C+A has 6 files using Restore_CNN_M (HQ) / Restore_CNN_S (Fast) rather than VL/M"

patterns-established:
  - "Package-asset copy-to-cache: rootBundle key 'packages/mpv_kit_video/assets/anime4k/<file>' -> normalized forward-slash '<cacheBase>/mpv_kit/anime4k/v4.0.1/<file>'"
  - "libplacebo gpu-next shader load oracle: `[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-...` + `[libmpv_render/libplacebo][debug] Loaded user shader:` (one per loaded shader file)"

requirements-completed: [A4K-01]

coverage:
  - id: D1
    description: "Vendor Anime4K v4.0.1 14-file GLSL covering set + LICENSE + MANIFEST.txt as Flutter assets with provenance row"
    requirement: A4K-01
    verification:
      - kind: other
        ref: "cd packages/mpv_kit_video/assets/anime4k && sha256sum -c MANIFEST.txt (14 .glsl + LICENSE OK)"
        status: pass
      - kind: unit
        ref: "packages/mpv_kit_video/test/anime4k_store_test.dart#bundled assets/anime4k/MANIFEST.txt parses and matches disk"
        status: pass
    human_judgment: false
  - id: D2
    description: "Anime4kShaderStore rootBundle copy-to-cache with per-file SHA-256 verification, forward-slash spaced-path normalization, and partial-failure cleanup"
    requirement: A4K-01
    verification:
      - kind: unit
        ref: "packages/mpv_kit_video/test/anime4k_store_test.dart (14/14 passed, flutter analyze clean, zero http(s) URLs)"
        status: pass
    human_judgment: false
  - id: D3
    description: "Windows Vulkan gpu-next tracer smoke test proving asset -> cache -> node-array glsl-shaders -> live render -> disable clear -> populated gpu-shader-cache-dir"
    requirement: A4K-01
    verification:
      - kind: integration
        ref: "example/integration_test/anime4k_smoke_test.dart -d windows (RTX 4060, vulkan gpu-next, 6/6 shaders loaded, 60 fps, cache populated)"
        status: pass
    human_judgment: false

duration: 24min
completed: 2026-12-01
status: complete
---

# Phase 26 Plan 01: Anime4K v4.0.1 Vendoring, Shader Store, and Single-Backend Tracer Smoke Summary

**Vendored the verified 14-file Anime4K v4.0.1 Flutter asset set with SHA-256 MANIFEST, built `Anime4kShaderStore` copy-to-cache with rollback cleanup, and proved end-to-end shader loading, live 60 fps rendering, disable clear, and disk shader caching on Windows Vulkan `gpu-next` (RTX 4060)**

## Performance

- **Duration:** 24 min
- **Started:** 2026-12-01T15:27:54Z
- **Completed:** 2026-12-01T15:51:45Z
- **Tasks:** 3
- **Files modified:** 21 (19 created, 2 modified)

## Accomplishments

- Vendored Anime4K `v4.0.1` (zip sha256 `ef6b2b1e7641beb8a0df7a2ccce7096fa4d78a3379f3ba152cccc1a3408f88a9`) exact 14-file covering set + MIT `LICENSE` + `MANIFEST.txt` into `packages/mpv_kit_video/assets/anime4k/`, declared `assets/anime4k/` in `packages/mpv_kit_video/pubspec.yaml`, and added the provenance row to `packages/mpv_kit_video/third_party/README.md`.
- Verified all 12 chains directly against upstream `GLSL_Instructions.md` @ `v4.0.1` — confirming `Anime4K_Restore_CNN_Soft_S.glsl` is required (14 files exact) and capturing critical ordering/variant corrections for secondary modes (documented below for Plan 26-02).
- Implemented `Anime4kShaderStore` and `Anime4kAssetException` in `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart` (with `crypto: ^3.0.8` in `pubspec.yaml`), normalizing all per-user cache paths to absolute forward slashes (including spaced Windows paths), copying via sibling temp file + atomic rename, and deleting all files written in a failed/mismatched `ensureAll` call.
- Proved the full tracer chain on Windows Vulkan `gpu-next` (`NVIDIA GeForce RTX 4060 Laptop GPU`) via `example/integration_test/anime4k_smoke_test.dart`: package-asset load -> copy-to-cache -> node-array `glsl-shaders` write -> 6/6 Mode A (Fast) shaders loaded and rendering at 60 fps -> empty read-back after disable -> `gpu-shader-cache-dir` non-empty and populated on disk.

## Task Commits

Each task was committed atomically:

1. **Task 1: Vendor Anime4K v4.0.1 14-file shader set + LICENSE + MANIFEST + provenance** - `b1908af` (feat)
2. **Task 2: shader_store.dart — rootBundle -> copy-to-cache with per-file sha256 verify** - `b9d3e8e` (feat)
3. **Task 3: Single-backend smoke — asset->cache->mpv-load->disable on vulkan gpu-next** - `88be08e` (test)

## Upstream `GLSL_Instructions.md` @ v4.0.1 Chain Verification (Input for Plan 26-02)

Verified verbatim against `GLSL_Instructions.md` lines 18-23 (HQ) and 33-38 (Fast) from `codeload.github.com/bloc97/Anime4K/zip/refs/tags/v4.0.1`:

### HQ (Higher-end GPU)

| Mode | Ordered Chain (verbatim upstream) | Count | Diff vs PATTERNS §4.3 derived |
|---|---|---|---|
| A | `Clamp_Highlights`, `Restore_CNN_VL`, `Upscale_CNN_x2_VL`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Upscale_CNN_x2_M` | 6 | Exact match |
| B | `Clamp_Highlights`, `Restore_CNN_Soft_VL`, `Upscale_CNN_x2_VL`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Upscale_CNN_x2_M` | 6 | Exact match |
| C | `Clamp_Highlights`, `Upscale_Denoise_CNN_x2_VL`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Upscale_CNN_x2_M` | 5 | Exact match |
| A+A | `Clamp_Highlights`, `Restore_CNN_VL`, `Upscale_CNN_x2_VL`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Restore_CNN_M`, `Upscale_CNN_x2_M` | 7 | **Order corrected:** `Pre_x2`, `Pre_x4` precede `Restore_CNN_M` |
| B+B | `Clamp_Highlights`, `Restore_CNN_Soft_VL`, `Upscale_CNN_x2_VL`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Restore_CNN_Soft_M`, `Upscale_CNN_x2_M` | 7 | **Order corrected:** `Pre_x2`, `Pre_x4` precede `Restore_CNN_Soft_M` |
| C+A | `Clamp_Highlights`, `Upscale_Denoise_CNN_x2_VL`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Restore_CNN_M`, `Upscale_CNN_x2_M` | 6 | **Count & variant corrected:** 6 files (not 7); uses `Restore_CNN_M` (not `VL`), after `Pre_x2`/`Pre_x4` |

### Fast (Lower-end GPU)

| Mode | Ordered Chain (verbatim upstream) | Count | Diff vs PATTERNS §4.3 derived |
|---|---|---|---|
| A | `Clamp_Highlights`, `Restore_CNN_M`, `Upscale_CNN_x2_M`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Upscale_CNN_x2_S` | 6 | Exact match |
| B | `Clamp_Highlights`, `Restore_CNN_Soft_M`, `Upscale_CNN_x2_M`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Upscale_CNN_x2_S` | 6 | Exact match |
| C | `Clamp_Highlights`, `Upscale_Denoise_CNN_x2_M`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Upscale_CNN_x2_S` | 5 | Exact match |
| A+A | `Clamp_Highlights`, `Restore_CNN_M`, `Upscale_CNN_x2_M`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Restore_CNN_S`, `Upscale_CNN_x2_S` | 7 | **Order corrected:** `Pre_x2`, `Pre_x4` precede `Restore_CNN_S` |
| B+B | `Clamp_Highlights`, `Restore_CNN_Soft_M`, `Upscale_CNN_x2_M`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Restore_CNN_Soft_S`, `Upscale_CNN_x2_S` | 7 | **Order corrected:** `Pre_x2`, `Pre_x4` precede `Restore_CNN_Soft_S`; confirms `Soft_S` is required |
| C+A | `Clamp_Highlights`, `Upscale_Denoise_CNN_x2_M`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`, `Restore_CNN_S`, `Upscale_CNN_x2_S` | 6 | **Count & variant corrected:** 6 files (not 7); uses `Restore_CNN_S` (not `M`), after `Pre_x2`/`Pre_x4` |

Union across all 12 chains = **14 files exact** (no `L` or `UL` files required, no duplicate file within any chain).

### License Provenance Note (Input for Phase 28 LEGAL-01)

- Repo `LICENSE` and 12 of the 14 `.glsl` files carry MIT headers (`Copyright (c) 2019-2021 bloc97`).
- `Anime4K_AutoDownscalePre_x2.glsl` and `Anime4K_AutoDownscalePre_x4.glsl` carry upstream Unlicense headers verbatim (including the standard `// For more information, please refer to <https://unlicense.org>` comment line on line 24; kept byte-identical to upstream).

## Captured Shader-Load Logs & Cache Observations (Input for Plan 26-04 Matrix)

Captured from `example/integration_test/anime4k_smoke_test.dart -d windows` on `vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU` with `player.setLogLevel('debug')`:

```text
[cplayer][v] Set property: glsl-shaders=["C:/Users/REDACTED/AppData/Local/mpv_kit/anime4k/v4.0.1/Anime4K_Clamp_Highlights.glsl","C:/Users/REDACTED/AppData/Local/mpv_kit/anime4k/v4.0.1/Anime4K_Restore_CNN_M.glsl","C:/Users/REDACTED/AppData/Local/mpv_kit/anime4k/v4.0.1/Anime4K_Upscale_CNN_x2_M.glsl","C:/Users/REDACTED/AppData/Local/mpv_kit/anime4k/v4.0.1/Anime4K_AutoDownscalePre_x2.glsl","C:/Users/REDACTED/AppData/Local/mpv_kit/anime4k/v4.0.1/Anime4K_AutoDownscalePre_x4.glsl","C:/Users/REDACTED/AppData/Local/mpv_kit/anime4k/v4.0.1/Anime4K_Upscale_CNN_x2_S.glsl"] -> 1
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v4.0-De-Ring-Compute-Statistics
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v4.0-De-Ring-Clamp
[libmpv_render/libplacebo][debug] Loaded user shader:
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v4.0-Restore-CNN-(M)-Conv-4x3x3x3
...
[libmpv_render/libplacebo][debug] Loaded user shader:
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v3.2-Upscale-CNN-x2-(M)-Conv-4x3x3x3
...
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v3.2-Upscale-CNN-x2-(M)-Depth-to-Space
[libmpv_render/libplacebo][debug] Loaded user shader:
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v4.0-AutoDownscalePre-x2
[libmpv_render/libplacebo][debug] Loaded user shader:
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v3.2-AutoDownscalePre-x4
[libmpv_render/libplacebo][debug] Loaded user shader:
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v3.2-Upscale-CNN-x2-(S)-Conv-4x3x3x3
...
[libmpv_render/libplacebo][v] Registering hook pass: Anime4K-v3.2-Upscale-CNN-x2-(S)-Depth-to-Space
[libmpv_render/libplacebo][debug] Loaded user shader:
```

- **Key log-scan anchors for `gpu-next` (`libplacebo`):**
  - Level `v`, prefix `libmpv_render/libplacebo`: `Registering hook pass: Anime4K-...` (27 hook passes registered across the 6 Mode A Fast shaders).
  - Level `debug`, prefix `libmpv_render/libplacebo`: `Loaded user shader:` (emitted once per loaded user shader file; 6 emitted for Mode A Fast). Note: at `debug` level, libplacebo also dumps numbered GLSL lines (`[  2] ...`), so `v` level already provides clean hook-pass registration confirmation without source noise.
  - Level `v`, prefix `cplayer`: `Set property: glsl-shaders=[...] -> 1`.
- **Rendering & cache telemetry (`A4K-SMOKE`):**
  - `reason`: `vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU`
  - `fpsBefore`: `60.0`, `fpsWithShaders`: `60.0`
  - `gpu-shader-cache-dir`: `C:\Users\REDACTED\AppData\Local/mpv_kit/shader-cache` (non-empty on create; grew from 379 to 386 `shader_<16-hex>` files across the two test runs).
  - Disable read-back: `[]` (empty `List<Object?>`).

## Files Created/Modified

- `packages/mpv_kit_video/assets/anime4k/*.glsl` (14 files) - Verbatim Anime4K v4.0.1 GLSL shaders covering all 12 official chains.
- `packages/mpv_kit_video/assets/anime4k/LICENSE` - Verbatim upstream MIT license.
- `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` - Bundle-format SHA-256 manifest for all 14 `.glsl` files and `LICENSE`.
- `packages/mpv_kit_video/third_party/README.md` - Added Anime4K `v4.0.1` provenance row (URL, tag, zip sha256, license).
- `packages/mpv_kit_video/pubspec.yaml` - Added `assets/anime4k/` Flutter asset declaration and `crypto: ^3.0.8` dependency.
- `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart` - `Anime4kShaderStore` and `Anime4kAssetException` (cache path normalization, MANIFEST parsing, SHA-256 verified copy-to-cache with rollback cleanup, `verifyCached`).
- `packages/mpv_kit_video/test/anime4k_store_test.dart` - 14 unit tests covering Windows/macOS/Linux/spaced path resolution, MANIFEST parsing & on-disk verification, hit-skip, corruption recopy, post-copy mismatch rollback, and mid-chain load failure cleanup.
- `example/integration_test/anime4k_smoke_test.dart` - Single-backend Windows Vulkan `gpu-next` tracer smoke test.

## Decisions Made

- Used the Windows host's configured system proxy (`127.0.0.1:7897`) to fetch directly from official `https://codeload.github.com/bloc97/Anime4K/zip/refs/tags/v4.0.1` (no mirror, no `master`; direct `github.com` DNS was mapped to `127.0.0.1` by local hosts while WinINet proxy was enabled).
- Adopted `package:flutter/foundation.dart` for `@visibleForTesting` in `shader_store.dart` rather than adding a direct `meta` dependency to `mpv_kit_video` (keeps `flutter analyze` zero-warning).
- Tightened `anime4k_smoke_test.dart` to assert 6/6 `Loaded user shader:` log lines + `Registering hook pass: Anime4K-` lines + zero shader error logs rather than matching generic `shader` substrings.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

- Direct `curl` to `codeload.github.com` resolved to `127.0.0.1` (local hosts entry) because Git Bash did not inherit Windows Internet Settings (`ProxyEnable=1`, `ProxyServer=127.0.0.1:7897`). Passing `-x http://127.0.0.1:7897` reached official `codeload.github.com` directly with HTTP 200.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Plan 26-02 (`mpv_kit` typed Anime4K API & chain table) has the exact upstream-verified 12-chain table above (including the corrected secondary-mode `AutoDownscalePre` ordering and Mode C+A 6-file chain).
- Plan 26-03 (`mpv_kit_video` facade & barrel export) can build directly on `Anime4kShaderStore` and `Anime4kAssetException`.
- Plan 26-04 (multi-backend matrix & CI legs) has the captured `libplacebo` log-scan anchors (`Registering hook pass: Anime4K-` at `v`, `Loaded user shader:` at `debug`) and `gpu-shader-cache-dir` behavior verified on RTX 4060.

---
*Phase: 26-a4k-anime4k*
*Completed: 2026-12-01*

## Self-Check: PASSED

