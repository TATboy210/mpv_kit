# Architecture Research: v0.1.8 Feature Integration (VENDOR-01 / A4K-01 / PLIST-01 / RESZ-01)

**Domain:** Brownfield Flutter libmpv plugin (three-package workspace) — how the four v0.1.8 features integrate with the existing architecture
**Researched:** 2026-11-29
**Confidence:** HIGH for VENDOR-01 and PLIST-01 (every claim from actual header diffs, source trees, and git history in this repo); HIGH for A4K-01 injection-point mapping (code-read) with MEDIUM runtime nuances (not yet executed); MEDIUM for RESZ-01 (an evidence *plan*, not measurements).

> Replaces the v3.0-era file in this directory (dated 2026-10-26). All file/line references verified against the working tree on `feat/mpv-master-upgrade` at commit `23c49f7`.

---

## 0. Answers in one screen

1. **VENDOR-01 is a *reverse* rebase and it is almost fully mechanical.** The project was on official v0.42.0 before commit `2290e99` (2026-11-24) moved forward to the master snapshot `v0.42.0-228-g35efcf53d` precisely because upstream merged the gpu-next libmpv render backend. Going back to the release means restoring the pre-`2290e99` patch set and reverting a small, enumerable set of renderer-selection call sites. The client API 2.7→2.6 "regression" touches **no** API surface mpv_kit uses: `client.h` differs between the two trees by exactly **one line** (the version macro). No MPV_EVENT additions, no enum/struct changes, no symbol changes.
2. **The only real 2.7 feature mpv_kit consumes is `MPV_RENDER_PARAM_RENDERER` (23)** — an upstream-master-only param (post-0.42.0, described in `bindings.dart` as "mpv 0.43 新增"). On 0.42.0 it does not exist; renderer selection reverts to mpv_kit's private-range param `0x6d6b0003`, which the 0.42-era patches implemented under the name `MPV_RENDER_PARAM_VULKAN_RENDERER` (creation selection **and** get_info report in one). Three native call sites + the `ActiveRendererName` helper + four native test files must be renamed back; all the 0.42-era versions already exist in git at `2290e99^`.
3. **A4K-01 is a pure Dart feature.** Anime4K injects through the `glsl-shaders` vo option (a string-list property consumed by the gpu/gpu-next renderers), **not** through any render-API param — `render.h` has no shader params at all. Zero patch changes, zero native-glue changes. Mode A/B/C = ordered lists of `.glsl` files from bloc97/Anime4K (MIT). The software renderer (`video/out/libmpv_sw.c`) contains zero shader handling (verified): setting `glsl-shaders` there is silently inert, so the Dart side must gate on the backend `reason`.
4. **PLIST-01 is smaller than it sounds.** `Player` already has `openPlaylist/add/next/previous/jump/move/remove/clearPlaylist/shuffle*`, `playlist`/`playlistIndex`/`loopPlaylist` state bindings, and typed `playlistEntryId` on `StartFileEvent`/`EndFileEvent`/`MpvPlaybackError`. The genuinely new surface is: `loadfile` insert-at variants (`insert-at`/`insert-next`/`insert-prev`/`replace`/`append-play`), a Player-level typed playlist *event stream* (StartFile/EndFile correlation is decoded today but not surfaced at Player level), and id↔index correlation. Everything stays in the `Player` layer; `Mpv` needs nothing new.
5. **RESZ-01's first job is proving the comparison is apples-to-oranges.** mpv.exe (fd9265a905 = 0.41.0-1113) presents through its own w32_common swapchain — no shared-texture ring, no Flutter compositor, no quarantine/retirement. Its core vintage is ~2 commits from mpv_kit's *old* v0.1.1-era base (`b2c255c13`, 0.41.0-1115) and ~1250 commits behind the current `35efcf53d`. The disambiguation needs a binary A/B matrix (core vintage × presentation path) before any REA/Ghidra work; the bridge-side instrumentation it needs (`AllocStats`, probe counters, resize events) **already exists** — `RenderOnce` even comments that realloc timing is "the quantity the switch-stutter investigation needs" (`video_renderer.cc:774-776`). One mpv_kit-specific core-side suspect: `_autoTuneDemuxer` rewrites `demuxer-max-bytes` exactly on `videoParams` change (`player.dart:185-186, 352+`).
6. **Build order is forced by the rebase:** VENDOR-01 first (PATCH-DRIFT green on base `0.42.0`), then PLIST-01 and A4K-01 as independent additive Dart phases (A4K's renderer-dependent verification must run on the final base), RESZ-01 evidence collection in parallel on the final build, LEGAL-01 last. The RenderBackend lifecycle interface, the golden tests, the ADR 0004 reason grammar, and the 9-symbol `MpvApi` order must not change.

---

## 1. Integration Map

```
┌──────────────────────────── packages/mpv_kit (pure Dart) ───────────────────────────┐
│  VENDOR-01:  no Dart change REQUIRED (client-API gate is major-only, lib:146-155)   │
│              optional: bindings.dart:214 doc revert; CI expect 2.7→2.6              │
│  A4K-01:     NEW lib/src/player/anime4k.dart (mode enum → glsl-shaders property)    │
│              modified: player.dart (apply seam), barrel export, freeze test         │
│  PLIST-01:   modified: player.dart (insertAt/insertNext/…, playlistEvents stream)   │
│              modified: models.dart (playlist change type); events.dart UNCHANGED    │
└─────────────────────────────────────────────────────────────────────────────────────┘
┌──────────────── packages/mpv_kit_video (Flutter plugin + native glue) ──────────────┐
│  VENDOR-01 (revert to private param):                                               │
│    src/vulkan_backend.cc:518          MPV_RENDER_PARAM_RENDERER → _VULKAN_RENDERER  │
│    linux/opengl_backend.cc:305-306    same                                          │
│    windows/d3d11_backend.cpp:244-245  same (+ include comment :25)                  │
│    src/video_renderer.cc:12-17        get_info ACTIVE_RENDERER → VULKAN_RENDERER    │
│    src/render_backend.h:215           decl unchanged (signature identical)          │
│    src/include/mpv/{client.h,render.h}   ← official 0.42.0 headers                  │
│    src/include/mpv/render_vk.h           ← 0.42-era (param rename back)             │
│  A4K-01:  NEW lib/src/shader asset helper (optional); reason-parse gating exists    │
│           (backend_api.dart backendApiName) — no native change                      │
│  RESZ-01: diagnostics already present (alloc stats, probes, resize events) —        │
│           investigation may add temporary probes, no shipped change                 │
└─────────────────────────────────────────────────────────────────────────────────────┘
┌──────────────── native/ (vendored mpv + patches) ───────────────────────────────────┐
│  VENDOR-01:  native/mpv  ← swap to official v0.42.0 tree                            │
│              (local source already at C:\Users\REDACTED\Downloads\mpv-0.42.0)          │
│              native/patches/: restore 0001+0004 from git 2290e99^,                  │
│              delete 0008, keep 0002/0003/0006/0007/0012 byte-identical              │
│  A4K-01:     NO patch change (glsl-shaders is core mpv functionality)               │
│  PLIST-01:   NO patch change (playlist commands/property are core mpv)              │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. VENDOR-01 — Reverse rebase to official v0.42.0

### 2.1 The client API 2.7 → 2.6 delta, enumerated from the actual headers

Diffed: vendored `native/mpv/include/mpv/*` (client API 2.7, snapshot v0.42.0-228-g35efcf53d) vs official `C:/Users/REDACTED/Downloads/mpv-0.42.0/mpv-0.42.0/include/mpv/*` (client API 2.6):

| Header | Delta | Consequence for mpv_kit |
|---|---|---|
| `client.h` | **One line**: `MPV_CLIENT_API_VERSION` 2.7 → 2.6. No `mpv_event_id` additions, no enum/struct/function changes. | None. Dart gate `MpvLibrary.requiredMajor = 2` is major-only (`library.dart:146-155`) and passes. |
| `render.h` | Vendored adds: `MPV_RENDER_PARAM_RENDERER = 23` + `MPV_RENDER_RENDERER_GPU`/`MPV_RENDER_RENDERER_GPU_NEXT` defines + a "Renderers" doc section + error-doc wording. Everything else (incl. D3D11 params 21/22) identical. | The one functional dependency. Glue must stop passing param 23 (see 2.3). |
| `render_gl.h` | Byte-identical. | None. |
| `render_d3d11.h` | Byte-identical — the D3D11 render API (old patch 0010) is **fully upstream in 0.42.0**. | None. No D3D11 re-backport needed. |
| `stream_cb.h` | Byte-identical. | None (patch 0006 re-applies as before). |
| `render_vk.h` | Not an upstream header in either tree — it is **patch 0001's own file**. Contents differ between eras only in the private param name (2.2). | Restore 0.42-era version from git. |

**MPV_EVENT additions: none.** The question's suspicion that 2.7 added events is disproven by the diff — the sealed event hierarchy in `packages/mpv_kit/lib/src/core/events.dart` (19 subclasses) is untouched by the rebase.

### 2.2 Param history: RENDERER (public) vs ACTIVE_RENDERER (private)

This answers the "MPV_RENDER_PARAM_RENDERER vs MPV_RENDER_PARAM_ACTIVE_RENDERER private-param history" question directly, from git + patch contents:

| Era | Creation-time renderer selection | Active-renderer report (`mpv_render_context_get_info`) |
|---|---|---|
| **0.42.0 base** (v0.1.4 and earlier, pre-`2290e99`) | Private `MPV_RENDER_PARAM_VULKAN_RENDERER` = `0x6d6b0003`, defined in patch-0001's `render_vk.h`; patch 0004 reads it in vo_libmpv with default `"gpu-next"` and rejects unknown values with `MP_FATAL` (`git show 2290e99^:native/patches/0004-…`, lines 392-396, 757+). | **Same param, same value**: patch 0004's get_info hunk answers it with `"gpu-next"`/`"gpu"`/`"sw"`. One param, two roles. |
| **master 0.43-dev base** (current, post-`2290e99`) | Upstream public `MPV_RENDER_PARAM_RENDERER` = 23 (master commits ad9d8503e, eb565a237, 3e8aa53ec, 2026-11-12..17 — documented in `native/patches/UPSTREAM.md`). `MPV_RENDER_PARAM_VULKAN_RENDERER` retired. | Private `MPV_RENDER_PARAM_ACTIVE_RENDERER` = `0x6d6b0003` (the same slot, repurposed), patch 0004 compares `ctx->renderer->fns` against `render_backend_gpu_next`/`render_backend_gpu` and reports the name. Upstream has no get_info equivalent ("upstream logs the choice but never exposes it" — `render_vk.h:59-66`). |

Note the failure modes if the glue is *not* reverted against a 0.42.0 binary: creation with param 23 is **silently ignored** (0.42.0 backends read params via `get_mpv_render_param`, unknown types return defaults — `vo_libmpv.c:130`), so Vulkan always gets gpu-next (first in `render_backends[]`) and the `vulkan/gpu` fallback candidate becomes unreachable; get_info with the wrong private name returns `MPV_ERROR_NOT_IMPLEMENTED` (`vo_libmpv.c:462-464`), degrading `ActiveRendererName` to `"unknown renderer"` and breaking the ADR 0004 reason grammar. This makes the rename-back step *behaviorally mandatory*, not cosmetic.

### 2.3 Patch-by-patch mapping for the 0.41-era → 0.42.0 delta

Current patch set (8 files in `native/patches/`): 0001, 0002, 0003, 0004, 0006, 0007, 0008, 0012. `git diff 2290e99^ 2290e99 -- native/patches/` proves only three files changed in the forward rebase: 0001 (54 lines), 0004 (−739 lines), 0008 (+7). Therefore:

| Patch | Forward-rebase state | Reverse-rebase action | Risk |
|---|---|---|---|
| **0001** Vulkan render backend | 2 hunks re-landed on upstream's refactored `libmpv_gpu.h`; `render_vk.h` gained `ACTIVE_RENDERER` | **Restore from `2290e99^`** — it contains the 0.42-adapted Vulkan context, `MPV_RENDER_PARAM_VULKAN_RENDERER` definition, pkg-config header list. Files: `video/out/vulkan/{context.c,context.h,libmpv_vk.c}`, `video/out/gpu/libmpv_gpu.{c,h}`, `video/out/opengl/libmpv_gl.c`, `video/out/d3d11/libmpv_d3d11.c`, `include/mpv/render_vk.h`, `meson.build`, `DOCS/client-api-changes.rst`. | Low — byte-exact restore of a version that already passed PATCH-DRIFT on 0.42.0 (2026-11-07 rebase, verified in UPSTREAM.md). |
| **0002** hwdec_vulkan extensions | Applied clean on master | **No action** (byte-identical between eras). Re-applies on 0.42.0 with the documented fuzz at `hwdec_vulkan.c:124`. | Low. |
| **0003** persistent shader cache | Applied clean; on master, upstream's `mppl_video` shadowed it on gpu-next | **No action** (byte-identical). On 0.42.0 the mppl_video shadow **disappears** — 0003 is again the only cache on *both* paths, which is the v0.1.4-era behavior. | Low. |
| **0004** gpu-next backend + renderer report | Rewritten to just the ACTIVE_RENDERER report + DRM-node registration on *upstream's* gpu-next | **Restore the 0.42-era 18-hunk version from `2290e99^`** — verified to contain the full gpu-next backend, the Windows D3D11 gpu-next branch (upstream 0.42 D3D11 serves only `gpu`), **and** the DRM render-node registration (`DRM_DISPLAY_V2`, 6 references) — so the `render_vk_smoke_drm` native test needs no manual re-landing. The master-era *report* mechanism (fns-pointer comparison) is *replaced by* the 0.42-era get_info hunk answering `VULKAN_RENDERER`; net effect on `controller.reason` is identical. | Medium — largest patch, but it is a git restore, not a rewrite. Re-run `render_vk_smoke_drm` on Linux/macOS CI. |
| **0006** stream bridge | Applied clean (offsets) | **No action** (byte-identical). 0.42-era note: only the `meson.build` header-list hunk needed manual adaptation (0.42 installs `render_d3d11.h`) — already in the file. | Low. |
| **0007** audio device fixes | Applied clean on master | **No action** (byte-identical = the 0.42-era shrunk form; the hotplug MTA half is upstream since 0.42, `4dfee616d0fd`). | Low. |
| **0008** vendor version stamp | Revived (master snapshots carry `0.42.0-UNKNOWN`) | **Delete.** Official 0.42.0 tags `MPV_VERSION` = `0.42.0`; `tools/check_patches.sh` parses the release form → tag `v0.42.0` (`check_patches.sh:24-27`). | Trivial. |
| **0012** libdrm 2.4.113 floor | Kept (0.43-dev also requires ≥ 2.4.114) | **No action.** 0.42.0 requires ≥ 2.4.114 too (`meson.build`); release container still ships 2.4.113. | Low. |

**PATCH-DRIFT gate mechanics** (`tools/check_patches.sh`): base parsed from `native/mpv/MPV_VERSION` (`0.42.0` → `v0.42.0`), upstream cloned blobless with `core.autocrlf=false`, all `0*.patch` applied in name order with **GNU patch -p1** (`git apply` false-succeeds on this host), result must be byte-identical to `native/mpv` (excluding only `.git`/`.gitignore`). Success line to expect: `PATCH-DRIFT OK base=b0841e8c… patches=7`.

### 2.4 Non-patch files touched by the reverse rebase (complete list)

**Header copies** — `packages/mpv_kit_video/src/include/mpv/` (the only copy location; `windows/include` and macOS carry no mpv headers — verified):
- `client.h` ← official 0.42.0 (version macro only).
- `render.h` ← official 0.42.0 (drops param 23 + renderer defines + doc section).
- `render_vk.h` ← `git show 2290e99^:packages/mpv_kit_video/src/include/mpv/render_vk.h` (param renamed back to `VULKAN_RENDERER` at `0x6d6b0003`, no `ACTIVE_RENDERER`).
- `render_gl.h`, `render_d3d11.h` unchanged.

**Native glue** (new-vs-modified: all *modified*, none new):
- `src/vulkan_backend.cc:518` — `{MPV_RENDER_PARAM_RENDERER, …}` → `{MPV_RENDER_PARAM_VULKAN_RENDERER, …}`.
- `linux/opengl_backend.cc:303-306` — same revert; also delete/adjust the comment "Upstream 0.43 serves both video renderers over the GL render API…".
- `windows/d3d11_backend.cpp:244` — same revert; `:25` include comment mentions `ACTIVE_RENDERER` → `VULKAN_RENDERER`.
- `src/video_renderer.cc:12-17` — `ActiveRendererName` queries get_info with `MPV_RENDER_PARAM_VULKAN_RENDERER` (the 0.42-era implementation at `2290e99^` is exactly this; restore verbatim).
- `src/render_backend.h:215` — declaration unchanged (signature identical).

**Native tests** (commit `c51ab53` migrated these forward; migrate back):
- Creation param: `video_renderer_swap_test.cc:115`, `video_renderer_chain_test.cc:111`, `render_vk_smoke.c:311`, `render_d3d11_smoke.c:269`.
- Report param: `video_renderer_bind_test.cc:243`, `render_d3d11_smoke.c:283`, `render_gl_smoke.c` (header comment :8).
- Doc wording: `video_renderer_golden_vk.cc:317` ("what get_info(VULKAN_RENDERER) reports" — already uses the old name in prose).

**Dart / CI** (new-vs-modified: all *modified*, none new):
- `.github/workflows/native-verify.yml:400` — `MPV_KIT_EXPECT_LIBMPV_API: '2.7'` → `'2.6'` (consumed by `example/integration_test/real_plugin_test.dart:166-171`; only reference in the repo).
- `packages/mpv_kit/lib/src/ffi/bindings.dart:213-217` — the `MPV_RENDER_PARAM_RENDERER (23, mpv 0.43 新增)` doc block (:213-216) **and** the `static const renderer = 23` constant (:217) both exist at HEAD (2026-11-29 correction: an earlier revision of this section wrongly claimed no Dart constant exists — verified against the working tree). Delete the whole :213-217 range so `MpvRenderParamType` ends at `d3d11Fbo = 22` (:212, keep) — the exact form at `2290e99^`:207. No FFI symbol/surface change (`renderer` had no Dart user; lookup table untouched).
- **Generated catalogs need no churn**: commit `2290e99` did not touch `packages/mpv_kit/lib/src/generated/` — the catalogs are still generated from 0.42.0-era docs. Optional: re-run `tools/gen_catalog.dart`/`gen_options.dart` against the restored `native/mpv/DOCS/man` to prove zero drift.

### 2.5 Behavior that must be pinned as identical after the rebase

- **Candidate chain semantics**: `auto` = `vulkan/gpu-next` → `vulkan/gpu` → platform native (d3d11/gl/metal) → `software/sw` (`render_backend.h:52-58` + `Interop::BackendCandidates`). On 0.42.0+patch-0004, `render_backends[] = {gpu_next (HAVE_VULKAN), gpu, sw}` with gpu-next selected by default and `VULKAN_RENDERER="gpu"` flipping — semantically identical to master's param-23 selection. The ADR 0004 `reason` grammar (`api (renderer) on device[; trail…]`) must reproduce byte-identical strings; the golden tests are the check.
- **GPU backends**: Windows D3D11 gpu-next branch comes from 0004 (0.42-era) — same as v0.1.4 behavior; Linux OpenGL gets `gpu` renderer explicitly again (it passed the renderer "for the first time" only in the forward rebase — the 0.42-era form relied on backend order; verify `opengl_backend.cc` end state matches v0.1.4); macOS MoltenVK path unchanged.

---

## 3. A4K-01 — Anime4K on all backends

### 3.1 Injection point: mpv property, not the render API

`glsl-shaders` is a **vo option** (string list) registered by the gpu/gpu-next renderers and applied at runtime via property set — mpv rebuilds the render passes when the list changes. The libmpv render API (`render.h`, all 23 param types) has **no** shader-related parameter, so:

- **State location: Dart, `Player` layer** (packages/mpv_kit). A typed mode wrapper around the `glsl-shaders` property is the whole feature. The generated catalog already knows the option (`MpvOptions.glslShaders`, `options.dart:2316`, type String-list; `glslShaderOpts` at :2300 for tunables).
- **Native glue: zero changes.** The render context is renderer-agnostic; mpv applies user shaders inside whichever renderer (`gpu-next` or `gpu`) the context was created with.
- **Patches: zero changes.** `glsl-shaders` is core mpv functionality, present in 0.42.0 for both renderers.

### 3.2 Does it work identically on gpu-next vs gpu?

Yes — both renderers implement the GLSL user-shader hook (Anime4K is officially used with `--vo=gpu` and `--vo=gpu-next`). In mpv_kit terms this covers: Vulkan API with gpu-next (Windows/Linux/macOS default), Vulkan API with gpu (the fallback candidate), D3D11 API with gpu (upstream) and gpu-next (patch 0004 branch), OpenGL API with gpu (Linux). Mode behavior may differ *visually* slightly between renderers (hook/texture nuances), but availability is uniform.

**Software backend: silently inert.** The 0.42.0 software renderer `video/out/libmpv_sw.c` contains zero shader handling (verified by grep). Setting `glsl-shaders` on a `software/sw` context does nothing and does not error. **Required Dart gating**: before applying, parse `MpvVideoController.reason` — first token via `backendApiName` (`backend_api.dart:17-21`) must not be `software`; the reason head `api (renderer) on device` also carries the renderer token `(gpu-next)`/`(gpu)`/`(sw)` if finer gating is wanted. On `software`, either refuse with a diagnostic event (consistent with `softwareFallback` event precedent, `video_controller.dart:389-408`) or set anyway + document inertness — recommend the explicit event, matching the project's "no silent degradation" doctrine (STAB-04).

### 3.3 Shader asset loading path

- **mpv accepts absolute file paths** in `glsl-shaders` (space-separated list; `change-list glsl-shaders set "…"` semantics = replace whole list). The `~~/` prefix maps to mpv's config dir, which is **disabled** by `secureDefaultOptions` (`config=no`, `mpv.dart:111-118`) — so use absolute OS paths, not `~~`.
- **Distribution**: Anime4K v4.1 GLSL files (mode A/B/C stacks per official docs: `Anime4K_Clamp_Highlights.glsl`, `Anime4K_Restore_CNN_{S,M,L,VL}.glsl`, `Anime4K_Upscale_CNN_x2_{M,L,VL,Mobile}.glsl`, `Anime4K_AutoDownscalePre_{x2,x4}.glsl`, `Anime4K_DarkLines_HQ.glsl`, `Anime4K_ThinLines_HQ.glsl`, …) are MIT-licensed data assets. Options:
  1. **App-side** (recommended default): app bundles them as Flutter assets, extracts to a per-user writable dir at first run, passes absolute paths to a `Player.setAnime4KShaders(List<String> paths)` / mode API.
  2. `mpv_kit_video` helper (Flutter-aware): an extraction utility mirroring the `defaultShaderCacheDir` pattern (`video_controller.dart:329-360` — per-OS base dir resolution, tolerant failure). mpv_kit itself is pure Dart and must not grow a Flutter asset dependency.
- **No "mpv user-data dir"**: with `config=no` there is no writable mpv config dir; the shader-cache precedent (`gpu-shader-cache-dir`, wired in `_applyShaderCacheDir`) is the in-repo model to copy, and Anime4K pass compilation also benefits from that cache being set.

### 3.4 Mode state design

```
Anime4kMode { off, a, b, c }            // enum in packages/mpv_kit/lib/src/player/anime4k.dart
    │  mode → ordered shader-file list (paths supplied by app or resolved by helper)
    ▼
Player.setAnime4K(mode) / clearAnime4K()
    │  mpv.setProperty('glsl-shaders', joined-list)   // one call, whole-list replace
    ▼
mpv core (gpu/gpu-next renderer rebuilds passes) → visible on next rendered frame
```

- The property lives on the mpv instance, so it **survives render-context recreation and backend fallback** within one `Player` — no re-apply hooks needed in native code.
- Persistence across app restarts is app policy (shared_preferences etc.), not the plugin's.
- Gating rule: `backendApiName(controller.reason) == 'software'` → skip + emit diagnostic; document that mode switching is a no-op until a GPU backend wins.
-_perf note for docs: modes are GPU-cost tiers (official guidance: A for 1080p-class sources, B 720p, C 480p; Mobile variants for weak GPUs). Do not auto-select; honor the user's pick.

### 3.5 Files (new vs modified)

| File | New/Modified | Content |
|---|---|---|
| `packages/mpv_kit/lib/src/player/anime4k.dart` | **New** | Mode enum, shader-list builders, `Player.setAnime4K`/`clearAnime4K` (or free functions taking `Mpv`) |
| `packages/mpv_kit/lib/mpv_kit.dart` | Modified | Export (additive; update API-freeze reflection test allowance) |
| `packages/mpv_kit_video/lib/src/…` (optional helper) | New (optional) | Asset extraction to per-user dir; `reason`-based GPU-backend check helper |
| `example/lib/debug_*` | Modified | Mode toggle in the debug cockpit |
| `NOTICE` / docs | Modified | Anime4K MIT attribution (overlaps LEGAL-01) |
| `packages/mpv_kit/test/` | New tests | apply/clear against running libmpv; software-backend refusal path |

---

## 4. PLIST-01 — High-level playlist API

### 4.1 Existing mpv surface → existing Dart coverage (verified in code)

| mpv mechanism | Dart today |
|---|---|
| `loadfile <url> append` | `Player.add` (`player.dart:784-785`); `openPlaylist` uses append batches + `playlist-play-index` (O(N) coalescing documented at :736-741) |
| `loadfile replace` (via `open`) | `Player.open` (`commandAsync(['loadfile', url, 'replace', …])`, :715-731) |
| `playlist-next` / `playlist-prev` | `Player.next` / `Player.previous` (bare, :815-819) |
| `playlist-play-index <n>` | `Player.jump` (:821-822); used by `openPlaylist` |
| `playlist-move` | `Player.move` (:824-825) |
| `playlist-remove` | `Player.remove` (:827-828) |
| `playlist-clear` | `Player.clearPlaylist` (:830-831) |
| `playlist-shuffle` / `playlist-unshuffle` | `Player.shufflePlaylist` / `unshufflePlaylist` (:833-838) |
| `playlist` property (list of entries with `filename/title/current/id`) | `Player.playlist` MpvState (`_bind('playlist', …)`, :239-243); `MpvPlaylistEntry.fromNode` parses `id` (`models.dart:104-129`) |
| `playlist-pos`, `loop-playlist` | `playlistIndex`, `loopPlaylist` states (:244-247) |
| `MPV_EVENT_START_FILE` / `END_FILE` with `playlist_entry_id` | `StartFileEvent.playlistEntryId` (`events.dart:209-215`), `EndFileEvent.playlistEntryId` (:258-270); `MpvPlaybackError.playlistEntryId` surfaced on EndFile-error (:1170-1176) |

### 4.2 The actual gaps → what PLIST-01 adds

1. **Insert-at variants**: `loadfile <url> insert-at <index>` / `insert-next` / `insert-prev` / `replace` / `append-play` (start-if-idle). Today only `append` and `replace` are wrapped. These are thin `commandAsync` wrappers in `Player` — the mpv command set is already fully exposed through `Mpv.command`, so this is purely API ergonomics.
2. **Player-level playlist event stream** (the "事件流" requirement): StartFile/EndFile are decoded in `Mpv.events` but `Player._onEvent` only reacts to EndFile-error; there is no typed playlist projection. Add a derived stream (e.g. `MpvState`-style `playlistEvents`: entry-appended / entry-removed / entry-moved / current-changed with `playlistEntryId`) fed by (a) the existing whole-list `playlist` property observation (the authoritative projection — consistent with "Dart holds no authoritative copy") and (b) StartFile/EndFile `playlistEntryId` for correlation. Keep it *derived*: mpv remains the source of truth; the stream annotates, never owns.
3. **id ↔ index correlation helper**: mpv commands are **index-based only** — there are no id-taking playlist commands upstream, and `playlist-play-index` accepts `current`/`none`/index. So the high-level API takes indices and exposes `playlistEntryId` read-only for event correlation (the id already rides on `MpvPlaylistEntry.id` and the event classes).
4. Optional: strength flags on next/prev (`weak`/`force`/`burst` — bare command today defaults per mpv semantics; document before extending).

### 4.3 Where it belongs (and where it must NOT go)

- **`Player` layer** (`player.dart` + `models.dart`) — matches the architecture rule "every `MpvState` is a projection of an observed property; all playback state lives in mpv".
- **Not** `Mpv` (stays a 1:1 client-API wrapper — generic `command()` already suffices), **not** native glue, **not** new patches, **not** the method channel.
- **Event-budget safety**: whole-list decode on `playlist` property change is already paid today; batch inserts should reuse the `openPlaylist` coalescing pattern (submit all before awaiting replies). The 256-event/2 ms drain budget is unaffected.

### 4.4 Files (new vs modified)

| File | New/Modified | Content |
|---|---|---|
| `packages/mpv_kit/lib/src/player/player.dart` | Modified | `insertAt/insertNext/insertPrev/appendPlay`, playlist event projection wiring in `_onEvent` |
| `packages/mpv_kit/lib/src/player/models.dart` | Modified | playlist-change event type(s); `MpvPlaylistEntry` unchanged |
| `packages/mpv_kit/test/` | New tests | projection round-trip, id correlation, insert-at index validation |

---

## 5. RESZ-01 — Smooth-resolution-switch investigation (evidence plan only)

### 5.1 The mpv_kit resize/switch path, end-to-end (from code)

```
video size change (file switch or in-file reconfig)
  │
  ├─ CORE side: demuxer switch → decoder reinit → vo reconfig → render-context
  │     update flags → OnMpvUpdate (arbitrary mpv thread) → render thread woken
  │     ⚠ mpv_kit-specific: _autoTuneDemuxer fires on videoParams.stream
  │       (player.dart:185-186) and REWRITES demuxer-max-bytes/-back-bytes
  │       (player.dart:352+) — a core-side queue reallocation at the same moment
  │
  ├─ DART side: videoParams state change → MpvVideo recomputes render size
  │     (file-switch geometry applied IMMEDIATELY, no 80 ms debounce;
  │     last video geometry cached against black flash — mpv_video.dart:54-69, 102-138)
  │     → MpvVideoController.setSize → native SetSize sets resize_pending_
  │     (video_renderer.cc:460-470)
  │
  └─ RENDER THREAD (RenderOnce, video_renderer.cc:741+):
        size mismatch → retire old generation (front survives as retired_front_;
        adopt-keeps-retirement for back-to-back resizes; quarantine cleared;
        a WAITING frame is dropped → probe_superseded_++ (:769))
        → AllocTargets realloc TIMED by RecordAlloc (:448-458) into AllocStats
          (count/last/max/total µs — the code comments this is "the quantity the
          switch-stutter investigation needs", :774-776)
        → first new-size frame rendered → retired front released after
          quarantine+1 compositor pickups (FreeRetiredIfDone, :585-596)
```

**Instrumentation already shipped** (no new code needed to start): diagnostic `stats` method exposes `allocCount/allocLastUs/allocMaxUs/allocTotalUs`, `shownW/shownH/shownChangeNs` (`windows/mpv_kit_video_plugin.cpp:240-255`); rolling `probe_wait_prev_ms_/probe_wait_done_ms_(max)/probe_render_ms_(max)` over a 120-frame window plus `probe_superseded_/probe_repeated_/probe_queued_` drop counters (`video_renderer.h:229-256`); `resize` events with `WxH`; `idle`/`active` events; mpv properties `dropped-frame-count` / `vo-drop-frame-count` readable on demand; `video-reconfig` events visible on `Mpv.events`.

### 5.2 Why the mpv.exe comparison is structurally non-equivalent

| Dimension | mpv.exe (fd9265a905, mpv-winbuild) | mpv_kit texture path |
|---|---|---|
| Presentation | own w32_common window + vo_gpu/gpu-next swapchain flip; resize = swapchain resize | libmpv render API → shared-texture ring → Flutter compositor sampling (quarantine, retirement, double-buffer handoff) |
| Core vintage | v0.41.0-1113-gfd9265a905 | current bundle = v0.42.0-228-g35efcf53d (~1250 commits later: whole 0.42.0 release incl. libmpv render-stack rework, demux/VO changes, `vo-presentation-delay` work); mpv_kit's **v0.1.1-era** bundle was v0.41.0-1115-gb2c255c13 — **~2 commits from fd9265a905** |
| Build flags | mpv-winbuild's own optimization set | `native/build/build.sh` set (shaderc, SPIRV-Cross, GPL full) |
| Sync model | native vsync flip | `video-sync=audio` + `report_swap` driven by compositor pace (`player.dart:82-87` documents display-sync is unusable by design) |

So "butter-smooth vs a few ms" confounds **core vintage × presentation path × build flags**. REA/Ghidra on mpv.exe is low-yield for the presentation question (its VO path is entirely open source); measurement comes first.

### 5.3 Evidence the investigation needs (the deliverable of the research task)

1. **Binary A/B matrix** (the decisive experiment — isolates core vs bridge):
   - (a) mpv.exe itself, same two-video playlist, switch N times.
   - (b) mpv_kit running a **0.41.0-1113/1115-vintage libmpv** (rebuild via `native/build/` at old base, or reuse a preserved v0.1.1-era DLL) with current glue.
   - (c) mpv_kit on the current (post-rebase 0.42.0) bundle.
   - Interpretation: (b) ≈ (a) smooth → texture bridge is the cause; (b) ≈ (c) stuttery → core-regression candidates live in `fd9265a905..35efcf53d`; (c) smooth after rebase → the master-snapshot delta was the culprit and VENDOR-01 already fixed it.
2. **Core-side suspects A/B**: run (c) with `autoTuneDemuxer: false` (`Player` factory flag exists) — if stutter shrinks, mpv_kit's demuxer-budget rewrite on `videoParams` change is a contributor, not mpv core. Also compare `gapless-audio` settings and `video-sync` states.
3. **Bridge-side per-switch timeline** (from existing instrumentation): `resize` event timestamp → `allocMaxUs` delta for that realloc → first new-size acquisition (probe counter deltas: `superseded/queued/repeated`) → `FreeRetired` completion. Correlate with `probe_wait_*`/`probe_render_ms_` windows around the switch. Emit via the render log probes + `stats`; temporary (unshipped) per-switch logging is acceptable investigation tooling.
4. **mpv-core-side counters per switch**: mpv verbose log (VO reconfig lines, pass recompilation), `video-reconfig` event timing, `dropped-frame-count`/`vo-drop-frame-count` deltas, `gpu-shader-cache-dir` hit state (cold shader compiles on first switch after cache invalidation are a classic few-ms source).
5. **Upstream diff review**: reuse the blobless clone `tools/check_patches.sh` performs. Range `fd9265a905..35efcf53d` (segment as `fd9265a905..v0.42.0` and `v0.42.0..35efcf53d`), filtered to `video/out/`, `player/`, `demux/`. Priority: demux queue handling on file switch, vo reconfig latency, frame-queue/req_frames changes. The master-only libmpv render rework (ad9d8503e et al.) matters only to the render-API path mpv.exe never uses — deprioritize for this comparison.
6. **REA/Ghidra residual** (only what remains unexplained): mpv-winbuild's build flags and any patched-in w32_common/presentation tweaks. Expected yield low; the milestone's REA requirement can be scoped to "confirm build configuration + hash provenance", already started (SHA256 `b9eef8b7…`, embedded `v0.41.0-1113-gfd9265a905`).

**Deliverable form**: findings → `docs/reverse-engineering/` (+ persistent memory notes), no implementation, no shipped code change.

---

## 6. Recommended build order (rebase-first dependency)

```
Phase 1  VENDOR-01  (everything lands on official 0.42.0)
   swap native/mpv → restore 0001/0004 from 2290e99^ → delete 0008
   → revert glue/tests/header copies (§2.4) → CI expect 2.6
   → PATCH-DRIFT OK base=b0841e8c… patches=7 → goldens byte-frozen → CI matrix
Phase 2  PLIST-01   (pure Dart additive; independent of A4K; lowest-risk warm-up)
Phase 3  A4K-01     (asset pipeline + mode API + software gating; verification
                     must run on the FINAL base because renderer selection
                     mechanics differ pre/post rebase)
∥        RESZ-01    (parallel track: evidence on final base + historical A/B;
                     conclusions feed a future engineering plan)
Phase 4  LEGAL-01   (NOTICE consolidation: Anime4K MIT, mpv-winbuild GPL REA note)
```

**Ordering rationale:** the vendor base swap changes renderer-selection plumbing that A4K verification and RESZ measurement both sit on; doing them first would mean re-verifying on a moving base. PLIST-01 touches nothing the rebase alters (playlist commands/property are identical in 2.6/2.7 and both bases), so it can proceed immediately after Phase 1 or interleave.

## 7. Explicit MUST-NOT-CHANGE constraints (from PROJECT.md / LCYC-01 / downstream asks)

| Constraint | Enforced by |
|---|---|
| `RenderBackend` lifecycle interface + deferred-release contract (`render_backend.h:76-100`) | golden tests `native/tests/golden/{chain,vk,sw,vk_retire_twice,sw_retire_twice,…}.txt` — LCYC-01 requires zero golden churn |
| ADR 0004 reason grammar + frozen `MpvVideoBackend {vulkan, software}` enum | `backend_api.dart` exact string matching; API-freeze reflection tests |
| `MpvApi` 9-symbol slot order ↔ `MpvVideoController._symbols` | runtime count check only (`mpv_api.h:29-30`) — do not reorder |
| Strict `MpvLibrary.open` no-fallback resolution + major-only version gate | `library.dart:33-155` (gate already tolerates 2.6) |
| Event drain budget & dispose sequencing | `mpv.dart:172-177, 756-778, 257-302` |
| Zero-copy render paths + ANGLE prohibition on mpv_kit's own chain | `pe_audit.py` CI gate |
| PATCH-DRIFT byte-exact gate | `tools/check_patches.sh` must return OK with the restored set |
| Public API additive-only (PLIST/A4K exports) | API-freeze reflection test; new exports appended, nothing removed |
| GPL full bundle policy, no nonfree deps; Anime4K enters as MIT-attributed data | ADR 0007, LEGAL-01 |

---

## Sources

- **Primary (HIGH confidence):** actual diffs and code in this repo — `native/mpv/include/mpv/*` vs `C:/Users/REDACTED/Downloads/mpv-0.42.0/mpv-0.42.0/include/mpv/*`; `native/patches/` + `UPSTREAM.md` (rebase ledgers 2026-11-07 and 2026-11-24); git history (`2290e99`, `2290e99^`, `0190279`, `c51ab53`, `f541a94`, `ad3796d`); `packages/mpv_kit_video/src/{video_renderer.cc,.h,vulkan_backend.cc,render_backend.h,mpv_api.h}`, `linux/opengl_backend.cc`, `windows/{d3d11_backend.cpp,mpv_kit_video_plugin.cpp}`, `packages/mpv_kit/lib/src/{player/player.dart,player/models.dart,core/events.dart,core/mpv.dart,ffi/{bindings.dart,library.dart}}`, `packages/mpv_kit_video/lib/src/{video_controller.dart,mpv_video.dart,backend_api.dart}`, `tools/check_patches.sh`, `.github/workflows/native-verify.yml`.
- **Upstream 0.42.0 source (HIGH):** `video/out/vo_libmpv.c` (`render_backends[]`, param handling, get_info NOT_IMPLEMENTED), `video/out/libmpv_sw.c` (no shader handling).
- **Anime4K modes/license (HIGH for composition, from official docs):** [bloc97/Anime4K GLSL instructions for Windows mpv](https://github.com/bloc97/Anime4K/blob/master/md/GLSL_Instructions_Windows_MPV.md), [Mac variant](https://github.com/bloc97/Anime4K/blob/master/md/GLSL_Instructions_Mac.md) — modes A/B/C = documented `change-list glsl-shaders set` file stacks; MIT license (repo LICENSE).
- **Context (secondary):** [r/mpv shader troubleshooting](https://www.reddit.com/r/mpv/comments/1g5feyj/mpv_shaders_anime4k_problems_and_fixes) (path pitfalls only; not relied on for architecture).

---
*Architecture research for: mpv_kit v0.1.8 — vendor reverse-rebase, Anime4K, playlist API, resolution-switch investigation*
*Researched: 2026-11-29*
