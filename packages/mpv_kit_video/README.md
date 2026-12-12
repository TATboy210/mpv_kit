# mpv_kit_video

Flutter video output for [mpv_kit](https://pub.dev/packages/mpv_kit).
This is the only package a Flutter app needs: it re-exports the mpv_kit API
and depends on [mpv_kit_libs](https://pub.dev/packages/mpv_kit_libs), which
bundles libmpv.

mpv renders with its own renderer (gpu-next or gpu, via libplacebo) through
the Vulkan render API added by mpv_kit's libmpv patches, directly into
images the Flutter compositor samples — no per-frame copies:

| Platform | Shared image | Flutter texture |
|---|---|---|
| Windows | D3D11 texture (KMT handle) imported into Vulkan, or rendered by mpv directly through its D3D11 render API (`d3d11`) | `GpuSurfaceTexture` (DXGI shared handle) |
| Linux | Vulkan `OPAQUE_FD` memory imported with `GL_EXT_memory_object_fd`, or mpv's OpenGL render API into an export texture shared as an `EGLImage` (`opengl`) | `FlTextureGL` |
| macOS | IOSurface `CVPixelBuffer` bound by MoltenVK (`VK_EXT_metal_objects`) | `FlutterTexture` |

Real-hardware testing so far: Windows x64 (NVIDIA RTX 4060). The other
targets are compiled and smoke-tested in CI.

## Usage

```yaml
dependencies:
  mpv_kit_video: ^0.1.2
```

```dart
import 'package:mpv_kit_video/mpv_kit_video.dart';

final player = Player();
final video = await MpvVideoController.create(player);
await player.open('/path/to/video.mkv');

// in build():
MpvVideo(controller: video, fit: BoxFit.contain);

// when done (disposes the controller first):
await player.dispose();
```

Since 0.1.10, a `dispose` for a texture id the plugin no longer knows (for
example after a hot restart) is a clean no-op on the native side instead of
a `no_texture` error — see the 0.1.10 CHANGELOG.

`MpvVideo` renders at the exact physical pixel size of the visible video
rectangle (honouring rotation and pixel aspect), so scaling uses mpv's
scalers rather than texture filtering. Resizes are debounced
(`resizeDebounce`, 80 ms by default).

## Renderers and fallback

| `MpvVideoRenderer` | Behaviour |
|---|---|
| `auto` (default) | gpu-next → gpu → software |
| `gpuNext` | gpu-next, then software |
| `gpu` | gpu, then software |
| `software` | CPU rendering only |

If Vulkan 1.3, the interop extensions or a suitable GPU are missing, the
software renderer is used. `MpvVideoController.backend` and `.reason` say
which path is active and why: `backend` is `vulkan` for the GPU zero-copy
path or `software`, and `reason` starts with the real graphics API, e.g.
`vulkan (gpu-next) on <device>` or
`software (sw) on cpu; vulkan/gpu-next unavailable: <why>`. Set the
environment variable `MPV_KIT_VIDEO_RENDERER` (`auto`, `gpu-next`, `gpu`,
`software`) to override the renderer without code changes.

On Windows the plugin has a native Direct3D 11 backend next to the Vulkan
one: `MPV_KIT_VIDEO_API=d3d11` forces it. `auto` tries
`vulkan/gpu-next`, `d3d11/gpu-next`, `vulkan/gpu`, `d3d11/gpu`, then
software: where Vulkan works nothing changes, and where it does not (no
driver, older GPUs) D3D11 renders instead of the CPU. D3D11-first was
evaluated in Phase 14 (D3D-08) and not adopted; Vulkan stays first.

Hybrid-GPU laptops: the plugin always renders on the adapter Flutter's
compositor uses (shared textures cannot cross adapters), so on a laptop where
Flutter lands on the integrated GPU, decode and rendering do too. On the 14-10
test laptop (GeForce GTX 960M + Intel HD 530) that meant d3d11 gpu-next on the
HD 530 with 477-3310 dropped frames and dec-drop 0. The app chooses its GPU in
its own runner, because the engine picks its adapter before any plugin
registers: in `windows/runner/main.cpp`, before creating the window (Flutter
3.41 or newer, flutter/flutter#177653). A power-aware choice asks for the
high-performance GPU on AC power with battery saver off and otherwise lets
Windows' per-app graphics setting decide (`NoPreference`):

```cpp
SYSTEM_POWER_STATUS status{};
const bool ac = ::GetSystemPowerStatus(&status) != 0 &&
                status.ACLineStatus == 1 &&           // AC online
                (status.SystemStatusFlag & 1) == 0;   // battery saver off
flutter::DartProject project(L"data");
project.set_gpu_preference(
    ac ? flutter::GpuPreference::HighPerformancePreference
       : flutter::GpuPreference::NoPreference);
```

The example runner does exactly this once at startup and writes one line,
`mpv_kit_example: GPU preference high-performance (AC power, battery saver off)`
or `mpv_kit_example: GPU preference none (<reason>); Windows graphics settings decide`.
Without a discrete GPU the engine uses the default adapter. The plugin writes
one stderr / DebugView line per controller,
`mpv_kit: compositor adapter "<name>" luid=<hi>:<lo>`, that shows which
adapter is in use. When that adapter looks integrated (under 512 MiB of
dedicated video memory) and another hardware, non-Microsoft adapter with at
least 512 MiB exists, it also writes one
`mpv_kit: hybrid GPU hint: ...` line telling the app author to set the GPU
preference in the runner. The hint only logs; it changes nothing, and AMD APUs
with a 512 MiB or larger carve-out are not detected.

Weak or integrated GPUs: nothing below is applied automatically and none of it
is a default (see
[ADR 0006](https://github.com/TATboy210/mpv_kit/blob/main/docs/adr/0006-hwdec-defaults.md)).
An app that wants a cheaper render path can pass these mpv options:

```dart
final player = Player(options: {
  'linear-downscaling': 'no',
  'cscale': 'bilinear',
  // Only with the D3D11 backend and d3d11va hardware decoding:
  'd3d11va-zero-copy': 'yes',
});
```

`d3d11va-zero-copy=yes` has a caveat from mpv's options.rst: because of
padding, the bottom and right edges of the picture may be sampled wrongly, and
driver bugs are possible.

On Linux the plugin has an OpenGL backend next to the Vulkan one (mpv's
`gpu` renderer only): `auto` tries `vulkan/gpu-next`, `opengl/gpu`,
`vulkan/gpu`, then software, and `MPV_KIT_VIDEO_API=opengl` forces it. It
needs libEGL.so.1 and is verified on Mesa llvmpipe only (real GPU drivers and
Wayland are not verified).

`MPV_KIT_VIDEO_API` (read by the native plugin) forces one graphics API,
for example `vulkan`, `d3d11` (Windows), `opengl` (Linux) or `software`, for CI and
diagnostics. It never falls back: if that API cannot be used, `create` throws `render_init`. See
[ADR 0004](https://github.com/TATboy210/mpv_kit/blob/main/docs/adr/0004-render-backend-reporting.md)
for the `reason` grammar and the exact semantics.

## Anime4K

`mpv_kit_video` bundles the 14-file Anime4K v4.0.1 GLSL covering set (extracted
into a per-user cache with per-file SHA-256 verification) and exposes the gated
`Anime4k` facade plus opt-in `Anime4kAutoTier`:

```dart
final anime4k = Anime4k(player, video);
await anime4k.enable(Anime4kMode.a); // defaults to Anime4kVariant.fast
await anime4k.disable();

final autoTier = Anime4kAutoTier(anime4k, player, video);
autoTier.start(); // opt-in (off by default); stop() restores the pre-start chain
await autoTier.stop();
```

* **Renderer constraint (no silent degradation):** Anime4K requires a GPU
  renderer (`gpu-next` or `gpu` on Vulkan, D3D11, or OpenGL). On the software
  renderer — or whenever `controller.reason` does not identify a known GPU API
  — `enable()`, `disable()`, and `status()` return a typed unsupported
  `Anime4kStatus` (`supported: false`) and never write `glsl-shaders`.
* **Presets and tier vocabulary:** `Anime4kVariant.fast` (manual default) maps
  to upstream Anime4K v4.0.1's low-end preset and `Anime4kVariant.hq` maps to
  the high-end preset. Upstream `S/M/L/VL/UL` terms describe the single-stage
  CNN cost model; all 12 official chains (`a`, `b`, `c`, `aa`, `bb`, `ca` ×
  `fast`/`hq`) use the vendored 14-file S/M/VL set.
* **Opt-in auto-tier:** `Anime4kAutoTier` performs zero writes until `start()`
  is called, conservatively selects `fast` on integrated/Apple-MoltenVK/unknown
  GPUs and stays off on 4K+ sources, restores the pre-start manual chain on
  `stop()`, and permanently disables itself if external code modifies
  `glsl-shaders`.
* **Third-party provenance:** upstream tag, archive SHA-256, and license details
  for the vendored Anime4K shaders are recorded in `third_party/README.md`.

## Diagnostics

* `controller.events` — `MpvVideoEvent`s: `resize`, `idle`, `active`,
  `renderError`, `gpuTimeout`, `recovered`, `deviceLost`. After
  `deviceLost` (`controller.isBroken`) dispose the controller and create a
  new one, e.g. with `MpvVideoRenderer.software`.
* `controller.setIccProfile(bytes)` — color-manage for a display ICC
  profile (Vulkan renderers only).
* Compiled shaders are cached in a per-user `mpv_kit/shader-cache`
  directory unless the app sets `gpu-shader-cache-dir`.
* `display-fps-override` is set from Flutter's display refresh rate unless
  the app set it.

libmpv itself is loaded by `mpv_kit` (bundled binaries or
`MPV_KIT_LIBMPV_PATH`); this plugin never loads a second copy.

## License

MIT for this package. Vendored Vulkan-Headers (Apache-2.0 OR MIT), volk (MIT),
and Anime4K v4.0.1 GLSL shaders (MIT; AutoDownscalePre: Unlicense) are listed
in `third_party/README.md`.
