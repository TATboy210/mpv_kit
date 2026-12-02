# Stack Research

**Domain:** Flutter desktop libmpv plugin — v0.1.8 milestone additions (A4K-01 Anime4K, VENDOR-01 official mpv 0.42.0 rebase, PLIST-01 playlist API, RESZ-01 mpv-winbuild provenance investigation)
**Researched:** 2026-11-29
**Confidence:** HIGH

All findings below were verified against primary sources: the local official mpv 0.42.0 source tree (`C:\Users\REDACTED\Downloads\mpv-0.42.0\mpv-0.42.0`), the vendored tree (`D:\mpv_kit\native\mpv`) and build scripts, GitHub API data fetched live on 2026-11-29, and Anime4K raw files at the pinned tag. Web-search-only claims are marked; everything load-bearing is cross-checked against local source.

## Executive Summary of Stack Deltas

**No new package dependencies are required for this milestone — Dart or native.** The entire feature set lands on the existing stack: pure-Dart FFI (54 symbols already bound), the existing native-assets hook, and the existing pinned dependency set in `native/build/deps.sh`. The additions are: (1) ~14–36 GLSL text files vendored as Flutter assets (Anime4K v4.0.1, MIT), (2) a patch-set regression 8 → 7 patches for the official 0.42.0 vendor base (tooling unchanged — the pins were already set for exactly this target), (3) an RE *procedure* using already-installed tools (Ghidra 12.2 headless, gh CLI 2.94.0) with one hard time constraint (GitHub Actions log retention), and (4) a Dart-only playlist API on top of already-bound `mpv_command`/`mpv_command_node`.

---

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| Anime4K GLSL pack | **v4.0.1** (tag, 2021-09-17; asset `Anime4K_v4.0.zip`, 758 KB) | A4K-01 upscaling/restoration shader chains | Latest **and final** release of `bloc97/Anime4K` (verified: releases list ends at v4.0.1; repo dormant since). MIT licensed. Written against mpv's user-shader hook spec (`//!HOOK`, `//!BIND`, `//!WIDTH`, `//!WHEN`; **no `#version` directive**), which both renderers in mpv 0.42.0 parse natively (see compatibility matrix below). Mode A/B/C presets and HQ/Fast variants documented upstream in `GLSL_Instructions.md` at that exact tag. |
| mpv (vendored) | **0.42.0** (official tag `b0841e8c4d…`, release 2026-11-04) | VENDOR-01 vendor base | Local tree verified: `MPV_CLIENT_API_VERSION = 2,6`; `meson.options` **byte-identical** to the current master-snapshot vendor tree (option-name diff empty); requires FFmpeg ≥ 6.1, libplacebo ≥ 7.387.0, libcurl ≥ 7.88.0, Vulkan headers ≥ 1.4.309 — every one already satisfied by existing pins (table below). Upstream 0.42.0 itself includes the D3D11 render API for libmpv (PR #17764 merged, `render_d3d11.h`), which the previous patch 0010 backport provided. |
| libmpv client API | 2.6 (regressed from 2.7) | FFI surface | The 2.7 delta is **only** `MPV_RENDER_PARAM_RENDERER` + gpu-next-by-default (`client-api-changes.rst` lines 36–37 in the master tree). Zero function-symbol changes: all 54 bound symbols exist identically in 2.6. Only Dart-side render-param constants and default-renderer expectations change. |

### Supporting Libraries

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `package:crypto` | ^3.0.8 (already in `mpv_kit_libs`) | Per-file sha256 MANIFEST for vendored Anime4K shaders | Reuse the existing `sha256Hex`/`MANIFEST.txt` machinery from `bundle.dart` for shader verification; **no new dependency**. |
| Flutter `services`/`rootBundle` + `dart:io` | SDK | Shader asset loading + copy-to-cache | Asset bytes → `<app-support>/mpv_kit/anime4k/<version>/` before enabling. No package needed. |
| zhongfly/mpv-winbuild `sha256.txt` + GitHub asset digests | per-release | RESZ-01 checksum verification source | The build repo's identity is confirmed (mpv.io lists "Windows builds by zhongfly (git)"; release layout `doc/`, `installer/`, `updater.bat`, `mpv-register.bat` matches). **Critical caveat below: the target release has been purged.** |
| Ghidra headless (`support/analyzeHeadless.bat`, PyGhidra) | 12.2 PUBLIC (installed, `D:\ghidra_12.2_PUBLIC`) | RESZ-01 binary analysis | Scriptable non-GUI decompilation/structural comparison of `mpv.exe` vs a self-built reference from the pinned build recipe. No install needed. |
| GitHub CLI (`gh`) | 2.94.0 (installed) | RESZ-01 provenance capture: workflow runs/logs of `zhongfly/mpv-winbuild` | Runs from 2026-10-09 are **still retained** (verified live: run `37941083740` exists) but expire after 90 days (~early January 2027) — capture logs early in the milestone. |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| `tools/check_patches.sh` (existing) | PATCH-DRIFT gate for the rebase | Already accepts the release form: `MPV_VERSION` = `0.42.0` → upstream tag `v0.42.0` (provenance gate documented in `native/patches/UPSTREAM.md`). |
| Official 0.42.0 tarball hash | Vendor source verification | `mpv-v0.42.0.tar.gz` (github archive) sha256 `bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd` (recorded in UPSTREAM.md, independently verified there on 2026-11-15). Verify the local `Downloads` copy against this before vendoring, or let the gate clone the tag. |
| `mpv.com --version` (from the suspect build) | RE evidence tier 1 | Prints mpv version, FFmpeg version, compiler and configure flags without any RE tooling. Run **only** in an isolated VM/Windows Sandbox. |
| `sha256sum` / `Get-FileHash` | Hash capture | Present in Git Bash / Windows. |
| Ghidra headless post-script (to be written, PyGhidra) | Structural comparison | Export function lists/strings from the suspect binary; compare against a self-built `mpv.exe` from the pinned recipe commit. |
| Windows Sandbox / disposable VM | Untrusted-binary isolation | RESZ-01 hard rule: never execute the downloaded binary on the dev host. |

## Installation

```bash
# No new Dart/native dependencies. The only "installation" is vendoring shaders:

# Vendor Anime4K v4.0.1 glsl files (one-time, results committed to the repo):
git clone --depth 1 --branch v4.0.1 https://github.com/bloc97/Anime4K /tmp/anime4k-src
mkdir -p D:/mpv_kit/packages/mpv_kit_video/assets/anime4k
cp /tmp/anime4k-src/glsl/Restore/Anime4K_Clamp_Highlights.glsl \
   /tmp/anime4k-src/glsl/Restore/Anime4K_Restore_CNN_{VL,M,S,Soft_VL,Soft_M}.glsl \
   /tmp/anime4k-src/glsl/Upscale/Anime4K_Upscale_CNN_x2_{VL,M,S}.glsl \
   "/tmp/anime4k-src/glsl/Upscale+Denoise/Anime4K_Upscale_Denoise_CNN_x2_{VL,M}.glsl" \
   /tmp/anime4k-src/glsl/Upscale/Anime4K_AutoDownscalePre_x{2,4}.glsl \
   D:/mpv_kit/packages/mpv_kit_video/assets/anime4k/
# + record per-file sha256 in a MANIFEST and the MIT LICENSE file alongside.

# RESZ-01 provenance capture (time-boxed: workflow logs expire ~Jan 2027):
gh run list -R zhongfly/mpv-winbuild --created 2026-10-09
gh run view <run-id> -R zhongfly/mpv-winbuild --log > re-evidence/run-<id>.log
gh api "repos/zhongfly/mpv-winbuild/commits?until=2026-10-10T00:00:00Z"   # recipe pin
```

`pubspec.yaml` change: only `flutter: assets:` entries in `mpv_kit_video` for the vendored shader files (plus LICENSE/NOTICE files if shipped in-package).

---

## Feature Area (a): Anime4K — Asset Distribution, Versions, GLSL Compatibility, Licensing

### Distribution decision: Flutter assets + copy-to-cache. NOT native assets, NOT runtime download.

**Recommended:** ship the `.glsl` files as **Flutter assets inside `mpv_kit_video`** (`assets/anime4k/*.glsl` + `LICENSE` + `MANIFEST.txt`), and on first enable copy the bytes of the *selected mode's* file set to a stable per-user cache directory (`<Application Support>/mpv_kit/anime4k/v4.0.1/`, sha256-verified per file, reusing the manifest pattern from `mpv_kit_libs`), then pass those absolute file paths to mpv.

**Why copy-to-cache rather than resolving the in-place `flutter_assets` path:**
- mpv loads `glsl-shaders` only from real filesystem paths. Desktop Flutter *does* keep `flutter_assets` on disk (Windows/Linux `<exe>\data\flutter_assets`, macOS inside the app bundle), but that layout is an undocumented engine implementation detail; the copy approach survives layout changes, works identically under `flutter run` vs release builds, and gives a deterministic, versionable path. Cost is one-time (~100–300 KB per mode, only on enable).
- It matches the project's existing "sha256 + manifest-verified files on disk" culture (the libmpv bundle hook), making verification and LEGAL-01 auditing uniform.

**Anti-decisions (hard):**
- **No runtime shader download** — bundle must be offline-verifiable; a network fetch would break the sha256+manifest guarantee and the "bundle 策略不变" constraint.
- **No native-assets change** — data assets in the Dart native-assets feature remain experimental; the existing hook ships *code* + manifest and should not grow a second role. Shaders are data owned by `mpv_kit_video`, and the feature must be independently rollback-able (project constraint).

### Version pin and what to vendor

| Item | Value | Notes |
|------|-------|-------|
| Upstream | `github.com/bloc97/Anime4K` tag **v4.0.1** | Latest release (verified via releases API). Do NOT track `master` — post-release commits are unrelated drift with no release to diff against. |
| License | **MIT** (repo LICENSE; every `.glsl` file embeds the full MIT header, © 2019–2021 bloc97) | Attribution required; header retention in-file already satisfies most of it. |
| Full pack size | 36 `.glsl` files, 6 directories (Deblur, Denoise, Restore, Upscale, Upscale+Denoise, Experimental-Effects) — 758 KB zipped | Vendoring only the A/B/C-needed subset (~14 files) keeps the plugin small; vendoring all 36 is also acceptable if future modes are wanted. Recommendation: **vendor the 14-file A/B/C set** (list below) to keep the diff reviewable and MANIFEST minimal. |

**Mode → shader chain map (verbatim from upstream `GLSL_Instructions.md` @ v4.0.1):**

| Mode (HQ) | Ordered chain | Files needed |
|-----------|---------------|--------------|
| A | Clamp_Highlights → Restore_CNN_VL → Upscale_CNN_x2_VL → AutoDownscalePre_x2 → AutoDownscalePre_x4 → Upscale_CNN_x2_M | 6 |
| B | Clamp_Highlights → Restore_CNN_Soft_VL → Upscale_CNN_x2_VL → AutoDownscalePre_x2 → AutoDownscalePre_x4 → Upscale_CNN_x2_M | 6 (shares A's upscale/pre files) |
| C | Clamp_Highlights → Upscale_Denoise_CNN_x2_VL → AutoDownscalePre_x2 → AutoDownscalePre_x4 → Upscale_CNN_x2_M | 5 (shares A's pre files) |
| A/B/C **Fast** variants | same shape with `Restore_CNN_{M,Soft_M}`, `Upscale_Denoise_CNN_x2_M`, final `Upscale_CNN_x2_S` | +5 distinct files |

Union for A/B/C × HQ/Fast = **14 files**: `Clamp_Highlights`, `Restore_CNN_{VL,M,S}`, `Restore_CNN_Soft_{VL,M}`, `Upscale_CNN_x2_{VL,M,S}`, `Upscale_Denoise_CNN_x2_{VL,M}`, `AutoDownscalePre_x2`, `AutoDownscalePre_x4`.

**Runtime wiring (all through existing FFI — no new symbols):**
- Enable/mode-switch: `mpv_set_property_string("glsl-shaders", "<p1>;<p2>;…")` (path-list option, overwrite semantics — matches "mode selection") or the command `change-list glsl-shaders set "…"` — identical to upstream's input.conf lines. Off: `change-list glsl-shaders clr ""` or set empty.
- Ordering matters and **each file may appear only once per chain** (upstream rule — a repeated file causes buggy behaviour); the Dart API should validate this when composing secondary modes (A+A, B+B, C+A) if offered.
- Compile cost is already mitigated: patch 0003's persistent shader cache (gpu path) and upstream's own cache (gpu-next path) persist compiled CNN programs across runs — relevant on Windows where D3D11 compiles GLSL→SPIR-V→HLSL via shaderc/SPIRV-Cross.

### GLSL compatibility across the backend families (mpv 0.42.0 source-verified)

| mpv_kit backend | Renderer | User-shader compiler | Anime4K compatibility |
|-----------------|----------|----------------------|------------------------|
| Vulkan (Windows/Linux/macOS) | `gpu-next` | libplacebo `pl_mpv_user_shader_parse` (verified: `vo_gpu_next.c:2697` in 0.42.0) | **Supported.** mpv-hook-spec parser; `//!WHEN` conditional-upscales (`OUTPUT.w MAIN.w / 1.200 > …`) are part of the spec libplacebo implements. Primary target. |
| D3D11 gpu (Windows) | `gpu` (ra_d3d11) | mpv internal `shader_cache.c`; GLSL→SPIR-V via shaderc, `glsl_version = 450` (`spirv_shaderc.c:42`), then SPIRV-Cross→HLSL | **Supported.** shaderc + SPIRV-Cross are already mandatory in the Windows bundle (`HAVE_SHADERC`/`HAVE_SPIRV_CROSS` build gates). Note: upstream 0.42.0's D3D11 render API serves only the `gpu` renderer; the `gpu-next` D3D11 branch is carried by mpv_kit patch 0004 (as in the 2026-11-07 0.42.0-era patch set). |
| D3D11 gpu-next branch | `gpu-next` over pl_d3d11 | libplacebo (glslang) | **Supported**; libplacebo is built with `pl_d3d11=enabled` on Windows in `deps.sh`. |
| OpenGL gpu (Linux EGL) | `gpu` | mpv internal; `#version` = context GLSL version (`shader_cache.c:776`), desktop GL ≥ 3.3 → ≥ 130 | **Supported.** Anime4K needs only ~GLSL-130-era constructs (no `#version` in files — mpv prepends). Caveat: CI/dev llvmpipe is a CPU rasterizer — CNN shaders function but are slow; treat as functional-test only, not perf gate. |
| software fallback | n/a | n/a | `glsl-shaders` is a gpu/gpu-next option; on the software path the API should report unsupported/no-op honestly rather than silently set the option. |

### Licensing artifacts to ship (LEGAL-01)

1. `LICENSE` (Anime4K MIT text) vendored next to the shaders.
2. `NOTICE` entry: "Anime4K v4.0.1, MIT License, Copyright (c) 2019–2021 bloc97, github.com/bloc97/Anime4K" (+ mode-preset derivation from upstream `GLSL_Instructions.md`).
3. Per-file MIT headers retained verbatim (verified present in v4.0.1 files).
4. `MANIFEST.txt` per-file sha256 + provenance line (URL, tag, date) — same format as the libmpv bundle manifest.
5. No GPL obligations added by the shaders themselves (MIT); they do not link into libmpv — they are runtime data loaded by the GPL libmpv, so bundle license posture (GPL full default) is unchanged.

---

## Feature Area (b): VENDOR-01 — Build Tooling Impact of Official mpv 0.42.0

**Verdict: the native/build toolchain needs NO changes.** `deps.sh`'s comment already says "mpv 0.42 requires >= 7.387.0" — the current pin set *was* created for official 0.42.0 (the repo was 0.42.0-based 2026-11-07 → 2026-11-23 and shipped v0.1.3 bundles from it), then advanced to the master snapshot. Verified requirement matrix:

| Dependency | 0.42.0 minimum | Current pin (`deps.sh`/`ffmpeg.sh`) | Status |
|------------|----------------|--------------------------------------|--------|
| libplacebo | ≥ 7.387.0 | **v7.387.0** (exact) + fast_float v8.3.2 submodule fill | OK |
| FFmpeg | ≥ 6.1 | **8.1.3** | OK |
| Vulkan headers | ≥ 1.4.309 | **vulkan-sdk-1.4.363.0** (`VK_SDK=1.4.363.0`) | OK |
| libcurl | ≥ 7.88.0 | **curl 8.23.0** built from source (`-Dlibcurl=enabled`) | OK |
| glslang / shaderc / SPIRV-Cross | (for D3D11 gpu + libplacebo d3d11) | glslang 16.6.0 / shaderc v2026.4 / pinned SPIRV-Cross | OK |
| meson options | — | `meson.options` **byte-identical** between vendor master snapshot and 0.42.0 (option-name diff empty); `build.sh` flags (`-Dgpl=true`, `-Dlibcurl=enabled`, `-Dsubrandr=disabled`, dvdnav/dvda/libbluray/cdda, per-platform blocks) all exist in 0.42.0 | OK |

**What actually changes (vendor tree, not tooling):**
- Source reverts 228 master commits (client API 2.7 → 2.6; upstream `render_backends[]`/`MPV_RENDER_PARAM_RENDERER` and the `mppl_video` refactor in `video/out/gpu_next/` are absent in 0.42.0; renderer selection returns to mpv_kit's private-range param carried by patches 0001/0004 as in the 0.42.0 era).
- **Patch set shrinks 8 → 7:** patch 0008 (vendor MPV_VERSION stamp) is **deleted** — release tags commit `MPV_VERSION` — leaving 0001, 0002, 0003, 0004, 0006, 0007, 0012. The 2026-11-07 "0.42.0 rebase" state of exactly this set **exists in git history** and is the documented starting point (0004: 18 hunks incl. the Windows D3D11 **gpu-next** branch that upstream 0.42 lacks; 0007: shrunk, hotplug half upstream; 0012: libdrm ≥ 2.4.114 floor vs ubuntu 22.04's 2.4.113 stays).
- `check_patches.sh` already parses the release-form `MPV_VERSION`; no gate changes.
- Vendor source provenance: verify the local `Downloads` copy against the official tarball sha256 `bcfebbfa…70dd` (recorded and independently verified in UPSTREAM.md) or clone the tag `v0.42.0` (`b0841e8c4d…`).
- Client API regression is Dart-side only: render-param constants (private-range `MPV_RENDER_PARAM_VULKAN_RENDERER` restored, upstream `MPV_RENDER_PARAM_RENDERER` no longer present) and the default-renderer assumption. All 54 FFI symbols identical in 2.6.

---

## Feature Area (c): RESZ-01 — RE Investigation Tooling and Hash Verification Sources

### Build repo identity: CONFIRMED `zhongfly/mpv-winbuild`

- mpv.io's installation page officially lists "Windows builds by zhongfly (git)".
- Release layout matches the suspect download exactly (`doc/`, `installer/`, `mpv.com`, `mpv.exe`, `updater.bat`, `mpv-register.bat`).
- Tag format: `YYYY-MM-DD-<10-char-mpv-commit>` → the binary's folder `mpv-x86_64-20261009-git-fd9265a905` corresponds to release tag **`2026-10-09-fd9265a905`**, and the embedded `v0.41.0-1113-gfd9265a90` must equal upstream mpv's `git describe` at commit `fd9265a905` (checkable against `mpv-player/mpv` — that commit exists).
- Checksum mechanism: every release ships a **`sha256.txt`** asset (plus per-asset `sha256:` digests in the GitHub API), mirrored to SourceForge `mpv-winbuild.mirror` as `sha256.txt`.

### Critical finding: the target release has been purged upstream

`zhongfly/mpv-winbuild` keeps a **rolling ~30-day release window**: the oldest surviving release is `2026-10-30` (verified live). The `2026-10-09-fd9265a905` release assets are gone from GitHub **and** the SourceForge mirror (which mirrors only the current window), and the Wayback Machine has no snapshot of that tag page (CDX query empty). **A live SHA256SUMS comparison for that exact build is no longer possible.** The verification chain must instead be:

| Tier | Evidence | Availability | Confidence |
|------|----------|--------------|------------|
| 1 | Local file hash `b9eef8b7…99e8` (already captured) | done | HIGH as a *local* fact |
| 2 | mpv commit `fd9265a905` in upstream `mpv-player/mpv`; `git describe` must yield `v0.41.0-1113-gfd9265a90` | permanent | HIGH |
| 3 | `zhongfly/mpv-winbuild` **git history** at 2026-10-09: the build recipe (mpv-winbuild-cmake fork) pins exact mpv/FFmpeg/libplacebo/dep commits | permanent (git history is retained even though releases are deleted) | HIGH |
| 4 | GitHub **Actions workflow runs + logs** for 2026-10-09 (verified live: run `37941083740` exists) — logs contain the checked-out mpv commit and build output | **90-day retention → expires ~early January 2027. Capture first.** | HIGH if captured now |
| 5 | Binary self-report: `mpv.com --version` (version string, FFmpeg version, compiler, configure flags) inside an isolated VM | local | MEDIUM-HIGH |
| 6 | Ghidra 12.2 headless structural analysis: imports/exports, strings, build-flag artifacts of `mpv.exe` compared against a self-built reference from the tier-3 recipe | local, needs Ghidra post-script | MEDIUM (structural similarity is evidence, not proof) |

### Tool additions: none to install; one procedure artifact set to produce

- Ghidra 12.2 (`D:\ghidra_12.2_PUBLIC`) already provides `support/analyzeHeadless.bat` and PyGhidra — write one headless post-script (function/string export) as a repo tool under `tools/re/`.
- `gh` CLI 2.94.0 and `sha256sum` already installed.
- Document (not install): the VM-only execution rule, the run-log capture command set (see Installation), and the evidence table above as the RESZ-01 protocol.

---

## Feature Area (d): PLIST-01 — Playlist API FFI Needs

**Verdict: zero new FFI symbols.** The existing bindings already include `mpv_command`, `mpv_command_node`, `mpv_command_async`, `mpv_free_node_contents`, full `mpv_node` decode, and `mpv_observe_property`/property access (verified in `bindings.dart`). All playlist operations are commands (string-arg friendly — integer indices passed as decimal strings; `mpv_command` parses them) or properties on already-covered paths.

Complete 0.42.0 command/property surface to layer the Dart API on (verified in `DOCS/man/input.rst` @ 0.42.0):

| Operation | mpv command | Properties for state/events |
|-----------|-------------|------------------------------|
| Load list | `loadlist <url> [replace\|append\|append-play]` | `playlist` (node list: `filename`, `current`, `playing`, `title`, `playlist_entry_id`) |
| Next / prev | `playlist-next [weak\|force]`, `playlist-prev [weak\|force]` | `playlist-pos`, `playlist-pos-1`, `playlist-current-pos`, `playlist-playing-pos`, `playlist-count` |
| Jump to entry | `playlist-play-index <int\|current\|none> [preserve-options]` | per-entry fields incl. `playlist_entry_id` (stable ID across mutations) |
| Remove | `playlist-remove <index\|current>` | — |
| Move | `playlist-move <index1> <index2>` | — |
| Clear | `playlist-clear [keep-current]` | — |
| Shuffle | `playlist-shuffle`, `playlist-unshuffle` | — |
| Sub-playlists (0.42 stream groups) | `playlist-next-playlist`, `playlist-prev-playlist` | `playlist/<n>/…` fields |

Existing typed events already carry `playlist_entry_id` (`start-file`/`end-file`), plus `playlist_insert_id`/`playlist_insert_num_entries` on redirect (0.42.0 docs; already decoded by the FFI event layer). **Dart-only work:** the high-level `Playlist` API (load/insert/jump/remove/navigate + event stream) on these primitives, plus regenerating the generated command/property catalog against the 0.42.0 docs post-rebase (existing generation pipeline, no new machinery).

---

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| Flutter assets + copy-to-cache for shaders | Resolve in-place `flutter_assets` path directly | Only if first-use copy latency is ever measured as a problem — accept coupling to undocumented engine layout. |
| Flutter assets | Native-assets **DataAsset** via the existing hook | Not yet: data assets in Dart native assets are still experimental; revisit if stabilized. |
| Flutter assets | Runtime download of shader packs | Never (offline-verifiable bundle constraint; adds a supply-chain surface). |
| Anime4K **v4.0.1 release tag** | Anime4K `master` / v4.1-era commits | Only if a specific post-release fix is proven needed and can be diff-reviewed; no tagged release exists after v4.0.1. |
| Anime4K v4.0.1 | FSRCNNX / RIFE / Real-ESRGAN shader packs | Not for this milestone: FSRCNNX covers only upscale; RIFE/ESRGAN-class filters need ONNX/compute runtimes — new native deps, violating "no unnecessary dependencies". Anime4K is MIT, pure GLSL, mpv-hook-spec native. |
| zhongfly/mpv-winbuild as provenance target | shinchiro's SourceForge builds | Not applicable: the suspect binary's layout/version embed matches zhongfly; shinchiro is a different publisher and different toolchain. |
| Provenance via workflow logs + recipe pins | Live `sha256.txt` comparison | Only possible for releases ≥ 2026-10-30 (rolling window); for the Oct-9 binary it is permanently unavailable. |
| Playlist via `mpv_command` strings | JSON IPC / scripting (Lua) layer | Never for this plugin: client API FFI is the established architecture; IPC would add a socket and a second control path. |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| Runtime shader download from network | Breaks offline sha256+manifest verifiability and the frozen bundle policy | Vendored Flutter assets + copy-to-cache |
| Native-assets data-asset channel for shaders | Experimental Dart feature; hook currently owns code assets only; violates independently-rollback-able constraint | Flutter assets in `mpv_kit_video` |
| Anime4K from mirrors or `master` | Unverifiable provenance / no tagged diff base | GitHub tag `v4.0.1` + per-file MANIFEST |
| New FFI symbols for playlist | All needed symbols already bound; adding any is unreviewed native surface for no capability gain | Existing `mpv_command`/`mpv_command_node` |
| GLSL preprocessing/compilation tooling in Dart | Shaders are consumed verbatim by mpv/libplacebo; a Dart compiler adds zero value | Ship raw `.glsl` files |
| Running the suspect `mpv.exe` on the dev host | Untrusted binary; host has real data and credentials | Windows Sandbox / disposable VM only |
| Trusting a live SHA256SUMS match for the Oct-9 build | Release purged upstream (30-day window) — any "found" checksum online is unverifiable | Workflow-log + recipe-pin + Ghidra evidence chain, captured before ~Jan 2027 |
| Restoring patches 0008/0009/0010 on 0.42.0 | 0009/0010 are upstream in 0.42.0 (PR #17764 merged); 0008's stamp is unnecessary for release tags — re-adding them creates false patch-drift risk | The documented 7-patch 0.42.0-era set from git history |

## Stack Patterns by Variant

**If mode A/B/C selection is exposed:**
- Store the mode → ordered-chain map as a const Dart table (single source of truth; mirrors upstream presets exactly).
- Set the full chain atomically via `glsl-shaders` (overwrite) — never incremental appends — so a mode switch can never leave a stale file in the chain.

**If secondary modes (A+A, B+B, C+A) are exposed:**
- Enforce upstream's rule in Dart: no file twice in one chain; secondary modes only meaningful at ≥ x2 upscale ratio — document or gate on source/screen size.

**If quality tiers (HQ/Fast) are exposed:**
- HQ = VL restore + M final upscale; Fast = M restore + S final upscale (upstream's own mapping, based on CNN variant cost doubling per size step S→M→L→VL→UL).

**Per-backend expectations:**
- Primary target Vulkan/gpu-next (full feature support); D3D11 gpu/gpu-next functional with shaderc compile cost mitigated by the persistent shader cache; Linux GL functional (llvmpipe = slow, functional-only in CI); software path = honest no-op.

## Version Compatibility

| Component | Compatible With | Notes |
|-----------|-----------------|-------|
| Anime4K v4.0.1 | mpv 0.42.0 `gpu` + `gpu-next`, all three mpv_kit backend families | Shader spec is the stable subset both renderers parse; verified at source level. |
| Official 0.42.0 | Current `deps.sh` pins (libplacebo 7.387.0, FFmpeg 8.1.3, curl 8.23.0, VK 1.4.363.0) | All minimums satisfied; zero pin changes. |
| Client API 2.6 | Existing 54-symbol FFI | Identical symbol set; render-param constants + default renderer differ from 2.7. |
| libdrm patch 0012 | ubuntu 22.04 CI container | Stays until the container ships libdrm ≥ 2.4.114. |
| zhongfly workflow logs | ~90-day GitHub retention | Evidence capture must happen early in the milestone (before ~Jan 2027). |

## Sources

- Local official mpv 0.42.0 tree (`C:\Users\REDACTED\Downloads\mpv-0.42.0\mpv-0.42.0`): `include/mpv/client.h` (API 2.6), `meson.options`, `meson.build` (libplacebo ≥ 7.387.0), `DOCS/man/options.rst` (glsl-shaders spec), `DOCS/man/input.rst` (playlist commands/properties/events), `video/out/vo_gpu_next.c` (`pl_mpv_user_shader_parse`), `video/out/gpu/shader_cache.c` + `spirv_shaderc.c` (GLSL version handling), `RELEASE_NOTES` — **HIGH (primary)**.
- `D:\mpv_kit\native\patches\UPSTREAM.md`: full 0.42.0-era patch-set history, tarball sha256, provenance-gate semantics — **HIGH (primary)**.
- `D:\mpv_kit\native\build\deps.sh` / `build.sh` / `ffmpeg.sh`: pin table, feature gates, curl/glslang/shaderc/libplacebo versions — **HIGH (primary)**.
- `D:\mpv_kit\packages\mpv_kit\lib\src\ffi\bindings.dart`: bound symbol list — **HIGH (primary)**.
- Anime4K GitHub API: `/releases/latest`, `/releases?per_page=100`, `/contents/glsl?ref=v4.0.1`, repo license (MIT) — **HIGH (live API, cross-checked against raw files at tag)**.
- Anime4K raw files @ `v4.0.1`: `GLSL_Instructions.md` (Mode A/B/C HQ/Fast chains), `Anime4K_Clamp_Highlights.glsl` (MIT header, `//!HOOK MAIN`), `Anime4K_Upscale_CNN_x2_M.glsl` (hook metadata) — **HIGH**.
- zhongfly/mpv-winbuild GitHub API (live): releases window (oldest `2026-10-30`), tag format, `sha256.txt` assets, 2026-10-09 workflow runs retained (`gh`/REST) — **HIGH (live observation)**.
- SourceForge `mpv-winbuild.mirror`: mirrors only the current window (folder listing verified) — **HIGH**.
- mpv GitHub release page v0.42.0 (date 2026-11-04/05, FFmpeg/libplacebo minimums, highlights) — **MEDIUM (web)**, cross-checked against local `RELEASE_NOTES` → **HIGH**.
- mpv.io installation page (zhongfly listed as official Windows build source) — **MEDIUM (web)**.

---
*Stack research for: mpv_kit v0.1.8 — Anime4K, official mpv 0.42.0 rebase, playlist API, mpv-winbuild RE*
*Researched: 2026-11-29*
