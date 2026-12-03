# Upstreaming status of the mpv_kit patches

Base: **official v0.42.0 release tag**
(`b0841e8c4d156b8403dc1876c4cbd9011eb583f3`, 2026-11-04). `native/mpv/MPV_VERSION`
carries the bare release form `0.42.0` committed by the tag itself — the
vendor-stamp patch 0008 stays deleted (nothing rewrites the version file).
Previously the base was the **mpv master snapshot `v0.42.0-228-g35efcf53d`**
(2026-11-23, the `0.43.0`-dev base; 228 commits past the v0.42.0 tag,
`MPV_VERSION` git-describe stamped by the revived 0008); before that the
same v0.42.0 release tag (2026-11-07 rebase); before that
`v0.41.0-1115-gb2c255c13` (2026-10-09 master snapshot).

**Provenance gate (2026-11-07):** `tools/check_patches.sh` now accepts
both forms in `MPV_VERSION`:

- a release version (`0.42.0`) -> upstream tag `v0.42.0`;
- a git describe string (`v0.41.0-1113-gfd9265a905`) -> that commit.

It clones upstream blobless with `core.autocrlf=false`, applies every
`0*.patch` in name order with GNU `patch -p1`, and requires the result to
be byte-identical to `native/mpv` (only `.git` and `.gitignore` are
excluded). GNU patch is required; `git apply` reports false success on
these files on this host.

## Reverse rebase to official v0.42.0 (2026-11-29)

Base: **official v0.42.0 release tag** `b0841e8c4d156b8403dc1876c4cbd9011eb583f3`
(2026-11-04). `native/mpv/MPV_VERSION` = bare `0.42.0`; the provenance gate
parses the release form to the tag (`tools/check_patches.sh:24-27`). The
forward rebase of 2026-11-24 is undone — this is a **restore, not a re-port**
(the 0.42-era patch set already passed this exact gate on 2026-11-15).

Per-patch state:

| Patch | State | What changed in this reverse rebase |
|---|---|---|
| 0001 vo_libmpv Vulkan render backend | **restored** | Byte-restored from `2290e99^` — the 0.42-era form. The private-range `MPV_RENDER_PARAM_VULKAN_RENDERER` (0x6d6b0003) define + doc are NOT a 0001 deliverable: they live in patch 0004's `render_vk.h` hunks (one param, two roles — creation-time selection and the get_info report; grep evidence: `0x6d6b0003` present in `0004-*.patch`, absent from `0001-*.patch`, which carries only its own 0x6d6b0001/0x6d6b0002 params and consumes the 0004 define). The master-era upstream `MPV_RENDER_PARAM_RENDERER` (23) and the repurposed `MPV_RENDER_PARAM_ACTIVE_RENDERER` do not exist on this base. |
| 0002 hwdec_vulkan extensions | untouched | Byte-identical between eras. |
| 0003 persistent shader cache | untouched | Byte-identical between eras. On 0.42.0 it is again the only shader cache on *both* gpu and gpu-next paths (upstream's `mppl_video` shadow is gone with the reverted 228 commits). |
| 0004 gpu-next backend + renderer report | **restored** | Byte-restored from `2290e99^` — the full 0.42-era form (24 hunks, 4 files: `render_vk.h`, `libmpv.h`, `vo_gpu_next.c`, `vo_libmpv.c`): gpu-next render backend, Windows D3D11 gpu-next branch, the get_info report answering `MPV_RENDER_PARAM_VULKAN_RENDERER` with "gpu-next"/"gpu"/"sw", and the DRM render-node registration (`drm_params_v2`), so `render_vk_smoke_drm` needs no manual re-landing. |
| 0006 stream bridge | untouched | Byte-identical between eras. |
| 0007 audio fixes | untouched | Byte-identical between eras. |
| 0008 vendor stamp | **deleted** | Release tags commit `MPV_VERSION` (`0.42.0`) — the stamp is a no-op, and a no-op patch only fuzzes on the next rebase (VD-1). |
| 0012 libdrm floor | untouched | Byte-identical between eras; 0.42.0 still requires libdrm >= 2.4.114 and the release job still builds in `ubuntu:22.04`. |

Source verification (T-23-03/T-23-04): the official tarball
`github.com/mpv-player/mpv/archive/refs/tags/v0.42.0.tar.gz` was downloaded
fresh for this swap; sha256 =
`bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd`
(matches the 2026-11-15 record below). The extracted tarball and the local
`C:/Users/REDACTED/Downloads/mpv-0.42.0/mpv-0.42.0` copy are byte-identical —
`diff -rq` **without** `--strip-trailing-cr` is empty, so the Downloads copy
kept LF line endings and is the copy source. `native/mpv` = this base with
the seven restored patches applied (GNU `patch -p1`, name order, no
.orig/.rej), cross-checked byte-identical to the repo's own proven 0.42-era
vendor state (`git 2290e99^:native/mpv`, 905 files). Gate result:

```text
$ bash tools/check_patches.sh
PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7
```

Plugin header/glue evidence (2026-11-29): `client.h` differs from the
0.43-dev copy only in the `MPV_CLIENT_API_VERSION` macro line (2.7 → 2.6)
and is byte-identical to `2290e99^`; `render.h`/`render_vk.h` restored to
the 0.42-era forms (`git diff 2290e99^ -- src/include/mpv/` empty);
`render_gl.h`/`render_d3d11.h` byte-identical to the official 0.42.0
copies and untouched (`stream_cb.h` is not vendored in the plugin include
dir — 5 headers, never carried it). `vulkan_backend.cc`,
`windows/d3d11_backend.cpp`, `linux/opengl_backend.cc` byte-identical to
`2290e99^` (the 0.42-era OpenGL backend passes no renderer param —
selection relies on `render_backends[]` order); `video_renderer.cc`
differs from `2290e99^` only by the alloc-timing instrumentation
(`RecordAlloc`), its param query back on
`MPV_RENDER_PARAM_VULKAN_RENDERER`. Dart surface: `MpvRenderParamType`
back to the 0.42-era form ending at `d3d11Fbo = 22`; `MpvRenderApiType.vulkan`
retained (the constant is true in both eras).

Dart surface reduction, separately recorded: `MpvRenderParamType.renderer`
(23) removed — it had no Dart user, so the FFI symbol surface is zero
change (the 54 symbols are backed by `bindings.dart` with no lookup/symbol
additions or removals).

D-04: the four v3.0 leftover todos (GTX960+iGPU software fallback, D3D11
slower than Vulkan on Maxwell, second-controller first-frame stall, example
HUD enlargement) are keyword false-positives and are NOT folded into this
phase — they stay pending.

## Downgrade give-back ledger: v0.42.0-228..v0.42.0 (2026-11-30, VENDOR-05 / PITFALLS VD-5)

The 23-02 vendor swap (d084027) moved the tree from the master snapshot
`v0.42.0-228-g35efcf53d` (client API 2.7 era) back to the official `v0.42.0`
tag (client API 2.6). VD-5 requires "what the downgrade gives back" to be a
first-class ledger entry, not a silent behavior rollback. All numbers below are
`git diff d084027^ d084027 -- native/mpv` (the swap commit).

### Delta distribution

VD-5 names the scope "libmpv/ + video/out/". This vendored layout has no
`native/mpv/libmpv/` directory — the libmpv-facing surface lives in
`include/mpv/` (public headers) and `video/out/` (render backend
implementations), so that scope materializes as:

```
$ git diff --stat d084027^ d084027 -- native/mpv/include native/mpv/video/out | tail -1
 39 files changed, 3887 insertions(+), 4675 deletions(-)
```

Whole-swap top-level distribution (115 files, `git diff --name-only d084027^
d084027 -- native/mpv | cut -d/ -f3 | sort | uniq -c | sort -rn`): video 38,
player 13, osdep 12, DOCS 10, fuzzers 8, stream 7, include 3, demux 3, ci 3,
TOOLS 3, test 2, options 2, misc 2, audio 2, meson.build 1, input 1, filters 1,
etc 1, common 1, MPV_VERSION 1, .github 1. The render-API portion of the
give-back is include/mpv/{client.h 2.7->2.6 macro line, render.h -41,
render_vk.h private-param forms} plus video/out/{gpu/libmpv_gpu.c,
gpu_next/{context.c,libmpv_gpu_next.c,video.c}, vo_libmpv.c, libmpv.h}; the
rest of video/out is platform video-out fixes (d3d11/context.c, w32_common.c,
present_sync.c, wayland/x11/drm common, mac/cocoa swift, vo glue).

### interface-changes evidence (no property/command surface change)

`git show d084027^:native/mpv/DOCS/interface-changes.rst` — the 0.43.0
section in the old (v0.42.0-228) tree is an empty section header, quoted
verbatim:

```
 --- mpv 0.43.0 ---
 --- mpv 0.42.0 ---
```

Conclusion: the 0.43.0 section is empty — v0.42.0..v0.42.0-228 has no
property/command interface changes, so the Dart-side catalog loses nothing.
Fresh execution evidence (23-04 Task 1): regenerating `catalog.dart` against
the swapped 0.42.0 DOCS/man is a byte-identical no-op vs the previously
committed catalog (1009 entries — 160 properties / 101 commands / 748 options;
zero structural or prose delta; gen+format double-run byte-identical).

### What comes back (behavior rollback, NOT interface rollback)

1. **Render API selection/default** (client.h 2.7->2.6 macro line; render.h
   drops `MPV_RENDER_PARAM_RENDERER` and its "Renderers" selection docs;
   render_vk.h returns to the private-range param forms): creation-time
   renderer selection goes back to patch 0001's private
   `MPV_RENDER_PARAM_VULKAN_RENDERER` and the 0.42-era default (gpu, not
   gpu-next); `MpvRenderParamType.renderer` (23) is gone again — plugin side
   reverted in 73ffbb9/9299dd7 with zero Dart users (FFI symbol surface
   unchanged, recorded above).
2. **gpu-next shader-cache ownership back to patch 0003** (video/out/gpu_next/
   {video.c,libmpv_gpu_next.c,context.c,context.h}: the `mppl_video`
   abstraction and its own mpv file cache disappear, so patch 0003's
   persistent shader cache is again the only cache on both render paths —
   the premise Phase 26 (A4K-4) builds on.
3. **~2 months of video/out fixes rolled back** (d3d11 swapchain
   context.c, w32_common.c, present_sync.c, wayland/x11/drm common, mac/cocoa
   swift, vo glue): post-v0.42.0 presentation and platform-window fixes are
   given back; Phase 24 (LCYC) re-baselines against the 0.42.0 base.
4. **Long-run memory behavior**: not inferred here. The 4K 30-min endurance
   baseline is re-established in Phase 24 against the 0.42.0 core per the
   upstream #15099 lineage (VD-5) — version-stamped comparisons only.

Companion evidence (23-04 Task 2): `options.dart` was regenerated against the
real 0.42.0 libmpv of the shipping v0.1.6-pre bundle; the beyond-stamp delta
(855 -> 817 options) is fully classified as the shipping bundle's build
configuration plus upstream option-table changes between the stale
v0.41.0-689-generation table and 0.42.0 — item table in 23-04-SUMMARY.

## Rebase to v0.42.0-228-g35efcf53d (2026-11-24)

Upstream took the gpu-next render backend into master (commits
`ad9d8503e`, `eb565a237`, `3e8aa53ec` et al., 2026-11-12..17, client API
2.7 for 0.43.0): `render_backends[]` now carries gpu-next/gpu/sw with
`MPV_RENDER_PARAM_RENDERER` (char*, `"gpu-next"`/`"gpu"`, default
gpu-next) selection and NOT_IMPLEMENTED fallback, `video/out/gpu_next/`
gained the `mppl_video` abstraction (`video.c`/`libmpv_gpu_next.c`),
`libmpv_gpu_context_create` dispatches API types for all backends, and
`mpv_render_context_get_info` still has no active-renderer query. The
patch set shrinks accordingly:

| Patch | State | What changed in this rebase |
|---|---|---|
| 0001 Vulkan render backend | kept, 2 hunks re-landed | `done_frame` bool + `libmpv_gpu_context_vk` extern re-landed on the refactored `libmpv_gpu.h`; `render_vk.h` now also defines the private-range `MPV_RENDER_PARAM_ACTIVE_RENDERER` (0x6d6b0003). The old `MPV_RENDER_PARAM_VULKAN_RENDERER` is retired: creation-time selection is upstream's `MPV_RENDER_PARAM_RENDERER`. |
| 0002 hwdec_vulkan extensions | kept | Applied clean. |
| 0003 persistent shader cache | kept | Applied clean. Upstream's `mppl_video` attaches its own mpv file cache (`video.c`, same `shader_<key>` layout and directory), so on the gpu-next path it replaces ours with an equivalent; ours remains the only cache on the gpu fallback path, where `libmpv_gpu.c` attaches none. The old vo_gpu_next double-attach guard is gone with the rest of that file's libmpv hunks. |
| 0004 gpu-next backend additions | **rewritten** | The gpu-next backend, D3D11 gpu-next branch and all vo_gpu_next.c libmpv hunks are upstream now (the ICC host profile is `mppl_video_set_icc_profile`, the OSD guard is `54f8cff47`, the target hint is `mppl_video_get_target_hint`). What remains: the `mpv_render_context_get_info` report answering `MPV_RENDER_PARAM_ACTIVE_RENDERER` with "gpu-next"/"gpu"/"sw" (upstream logs the choice but never exposes it; `controller.reason` consumes it), and the DRM render-node registration on upstream's gpu-next backend — `MPV_RENDER_PARAM_DRM_DISPLAY_V2` → `drm_params_v2` native resource + the verbose log line the render_vk DRM smoke test scans for, mirroring `libmpv_gpu.c`'s `native_resource_map` (found missing in the first CI round: `render_vk_smoke_drm` failed on all Linux/macOS jobs). |
| 0006 stream bridge | kept | Applied clean (offsets only). |
| 0007 audio fixes | kept | Applied clean. |
| 0008 vendor stamp | **revived** | Master snapshots carry `0.42.0-UNKNOWN`; 0008 stamps `MPV_VERSION` with the describe form the provenance gate parses. |
| 0012 libdrm floor | kept | 0.43-dev still requires libdrm >= 2.4.114; the release job still builds in `ubuntu:22.04`. |

Independent re-verification: `tools/check_patches.sh` passes with
`base=35efcf53d… patches=8`; the regenerated 0001/0004 patch files were
additionally applied to a fresh upstream checkout and the result matched
the vendored tree byte for byte.

Numbering gaps stay intentional (0005 folded into 0004; 0009/0010 were
upstreamed in 0.42.0 and stay gone).

## Upstream fit after 0.43-dev

| Patch | Upstream status | Plan |
|---|---|---|
| 0001/0002/0003 | Still not upstream. The process precondition the maintainers set for the 2026-07 RFC (#18258) — a gpu-next render backend — is now merged (#16818 → #17828 → the 2026-11-12 series), so a Vulkan render API re-proposal is the natural next upstream step. | Keep downstream for now; re-propose separately. |
| 0004 | The backend half is upstream; the get_info report is mpv_kit-only. | Keep downstream. |
| 0006 | Not upstream; upstream considers `stream_cb` sufficient. | Keep downstream. |
| 0007 | Hotplug half upstream in 0.42; the rest stays generic. | Keep the remainder downstream. |
| 0012 | Not upstreamable as-is. | Keep downstream until the release container moves. |

```text
$ bash tools/check_patches.sh
PATCH-DRIFT OK base=35efcf53d59470b3941e61a50c8a3133035a093d patches=8
```

**Independent re-verification (2026-11-15):** the official release tarball
`mpv-v0.42.0.tar.gz` (sha256
`bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd`, from
`github.com/mpv-player/mpv/archive/refs/tags/v0.42.0.tar.gz`) with all seven
`0*.patch` applied in name order matches `native/mpv` exactly
(`diff -rq --strip-trailing-cr` -> 0 differences). The shipped v0.1.3
bundles report `mpv-version` = `0.42.0` at runtime and expose mpv 0.42's
`curl-enabled` option; the Linux artifacts are byte-identical to the v0.1.1
builds, macOS/Windows differ only by CI toolchain drift. An earlier note in
this repo's history claimed a version drift to `v0.41.0-689`; that was a
misread of a system `libmpv-2.dll` found on PATH, not of the bundle.

## Patch set after the 0.42.0 rebase

| Patch | State | What changed in this rebase |
|---|---|---|
| 0001 vo_libmpv Vulkan render backend | kept | Rebased onto 0.42's Vulkan context (maintenance11, internally synchronized queues, shader-object removal). Absorbs the `done_frame` bool adaptation for upstream `video/out/d3d11/libmpv_d3d11.c` (upstream still returns `void`). Adds `render_vk.h` to the pkg-config header list conditionally. |
| 0002 hwdec_vulkan imported extensions | kept | Applied with fuzz at `hwdec_vulkan.c:124`; the `imported_extensions` branch now sits next to 0.42's `queue_flags`/`lock_queue` handling. |
| 0003 persistent shader cache for libmpv_vk | kept | `libmpv_vk.c` is our own file; only offsets. |
| 0004 gpu-next render backend + renderer report | kept | 18 hunks, no rejects. Keeps the Windows D3D11 **gpu-next** branch: upstream 0.42's D3D11 render API only serves the `gpu` renderer. Rebased over 0.42's color-management and queue changes. |
| 0006 asynchronous stream bridge | kept | `stream/stream_cb.c` is unchanged upstream; only the `meson.build` header list needed a manual hunk (0.42 installs `render_d3d11.h`). |
| 0007 audio device enumeration fixes | shrunk | The hotplug MTA half is upstream (`4dfee616d0fd`); only the playback-path COM lifetime, the CoreAudio NULL guards and the changenotify double-uninit guard remain. |
| 0008 vendor integration fixes | **deleted** | Upstream release tags commit `MPV_VERSION` (`0.42.0`); no vendor stamp patch is needed. |
| 0009 upstream backports | **deleted** | All four backported commits are in 0.42.0. |
| 0010 upstream D3D11 render API | **deleted** | PR #17764 merged as `4255130de4`; client API 2.6 and `render_d3d11.h` are upstream. |
| 0012 libdrm 2.4.113 floor | kept | 0.42 still requires libdrm >= 2.4.114 and the release job still builds in `ubuntu:22.04` (libdrm 2.4.113). Drop only when the release container ships >= 2.4.114. |

Numbering gaps are intentional (0005 was folded into 0004; 0008/0009/0010
were upstreamed) so existing references keep their meaning.

## Rebase notes (0.42.0, 2026-11-07)

- **0001**: `video/out/vulkan/context.c` moved by 12 lines; manual
  adaptations were the pkg-config header list and the new upstream
  `libmpv_gpu_context_d3d11` extern in `video/out/gpu/libmpv_gpu.h`.
- **0002**: fuzz 2 at `hwdec_vulkan.c:124`; the branch is semantically
  intact and coexists with the queue flags code.
- **0004**: offsets up to 30 lines. Fuzz-2 hunks are the `sw` null guards
  in `get_ref_luma()` and `apply_target_options()`; `update_overlays()`
  clears `num_overlays` before `osd_render()` and returns when `vo->osd`
  is not attached; `update_render_options()` stores `req_frames` and skips
  `vo_set_queue_params()` under libmpv, where
  `libmpv_update_external()` applies it to the real VO.
- **0006**: only the `meson.build` header list needed a manual hunk.
- **0007**: the two hotplug hunks were rejected because 0.42 already
  keeps an MTA usage cookie (`hotplug_mta`); the playback instance keeps
  its own `mta_cookie`/`com_thread`.
- **0012**: offsets only.

## libplacebo

0.42 requires **libplacebo >= 7.387.0** (`meson.build`). The 16 patches
in `native/deps/libplacebo/` were backports of upstream commits that are
all ancestors of `v7.387.0`; the dependency bump for 0.1.0-dev.10 removes
them together with the hard-coded patch count and the `glsl/meson.build`
workaround.

## Upstream fit

| Patch | Upstream status | Plan |
|---|---|---|
| 0001/0002/0003 | Not upstream. The previous RFC (mpv-player/mpv#18258) was rejected on process grounds; maintainers asked for a gpu-next render backend first. | Keep downstream. |
| 0004 | Not upstream. It is the first step the maintainers asked for and also carries the D3D11 gpu-next branch. | Keep downstream; propose separately later. |
| 0006 | Not upstream; upstream considers `stream_cb` sufficient. | Keep downstream. |
| 0007 | Hotplug half is upstream (`4dfee616d0fd`); playback COM lifetime and CoreAudio guards are generic and still downstream. | Keep the remainder downstream. |
| 0012 | Not upstreamable as-is (upstream deliberately requires libdrm 2.4.114). | Keep downstream until the release container moves. |

**Decision:** the patches stay downstream-only. Their priorities are
runtime efficiency and stability in mpv_kit, not upstream acceptability.

## License

0.1.0-dev.10 switches the distributed bundle to **GPL full**:
`-Dgpl=true` plus libcdio/libcdio-paranoia/libdvdnav/libdvdread/libdvdcss
for CD and DVD,
and libbluray/libaacs/libbdplus for Blu-ray/UHD HDMV. See `NOTICE`,
`docs/adr/0007-gpl-full-bundle.md` and `README.md`.
