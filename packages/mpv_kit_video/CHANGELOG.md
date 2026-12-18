## 0.1.10

- `create` with a zero mpv handle now fails with `bad_args` ("symbols/handle")
  on all three platforms. Windows previously lacked the check and cast the
  address straight through; Linux and macOS already rejected it with the same
  code and message.
- `dispose` for a texture id the plugin no longer knows (unknown or stale,
  for example after a hot restart) is now a clean no-op (Success) instead of
  a `no_texture` error — idempotent teardown semantics moved down into the
  native side. `setSize`, `setIccProfile`, `stats` and `debugFrameProbe`
  keep returning `no_texture` for unknown ids; the exemption is dispose-only.
- Channel contract comments are additive only — the wire vocabulary is
  unchanged (no new error codes).
- Thumbnail convenience layer (Phase 34): the `MpvThumbnails` facade
  (zero-side-effect constructor, `start()` orchestration, progress
  passthrough), the `MpvThumbnailProvider` image provider with three-state
  snapshots and eviction linkage, and the `MpvThumbnailView` widget for
  playlist thumbnail strips.

## 0.1.9

- `PickBackBuffer` now returns a sentinel on ring exhaustion instead of handing out a
  busy buffer: `RenderOnce` degrades to a skipped frame (`kFailed`) rather than risking
  tearing/corruption in release builds (fault-tested; golden-verified).
- `MpvEventData` decode guards for null data on `getPropertyReply` / `propertyChange` /
  `hook` events (previously segfault-prone), with test seam.
- Windows: plugin event-queue drain is now instance-scoped and teardown-safe (no
  cross-instance event loss; no PendingEvent leak on racing teardown).
- SECURITY.md added to the repository (supply-chain verification policy,
  threats_open=0).

## 0.1.8

- Added (`Anime4k` facade): gated `enable`, `disable`, and `status` API for
  Anime4K v4.0.1 shader chains (`packages/mpv_kit_video/lib/src/anime4k/anime4k.dart`,
  exported from `mpv_kit_video.dart`). Gates on both `controller.backend` and
  the ADR 0004 `controller.reason` first token: the software renderer and
  empty/unknown reasons return a typed unsupported `Anime4kStatus` without
  writing `glsl-shaders` (no silent degradation). Manual `enable()` defaults to
  `Anime4kVariant.fast` (upstream low-end preset; `Anime4kVariant.hq` maps to
  the high-end preset, while upstream S/M/L/VL/UL describes the single-stage
  cost model rather than additional executable preset chains). Chains are
  applied atomically via `MPV_FORMAT_NODE` array writes with immediate live
  read-back verification (`Anime4kApplyException` on mismatch).
- Added (`Anime4kAutoTier` and `Anime4kAutoPolicy`): opt-in automatic tier
  selection driven by `Player.videoParams` (off by default — zero writes before
  `start()`; `Player` constructor untouched because renderer gating requires
  `MpvVideoController`). Uses a conservative pure strategy (unknown/integrated/
  Apple-MoltenVK GPUs -> `fast`, discrete GeForce/Radeon RX/Arc -> `hq`, 4K+
  sources -> off, upscale ratio < 2x -> primary modes only), independently
  restores the pre-`start()` manual chain (or clears it) on `stop()`, swallows
  benign tick races without dropping the subscription, and permanently disables
  automation when external code writes `glsl-shaders`.
- Added (`Anime4kShaderStore`): vendored the 14-file Anime4K v4.0.1 covering
  set (`assets/anime4k/` + `LICENSE` + `MANIFEST.txt`, provenance in
  `third_party/README.md`) with per-file SHA-256 verified copy-to-cache to
  absolute forward-slash per-user paths and partial-failure rollback cleanup.
  Verified end-to-end on Windows (RTX 4060, `vulkan (gpu-next)`): 6/6 Mode A
  Fast shaders loaded at 60 fps with `gpu-shader-cache-dir` populated and empty
  read-back after disable.
- Verified (`A4K-04` matrix & RTX 4060 4K HEVC zero-copy + Mode A Fast):
  - Local RTX 4060 matrix (`example/integration_test/anime4k_matrix_test.dart`):
    `vulkan (gpu-next)` 12/12 chains (14/14 shaders, 334 `vo-passes`, 122 hook
    pass logs, 14 `Loaded user shader:` logs, ~30 fps, `gpu-shader-cache-dir`
    populated with 699 files at `%LOCALAPPDATA%/mpv_kit/shader-cache`);
    `d3d11 (gpu)` 12/12 chains (14/14 shaders, 334 `vo-passes`, 123 shader cache
    logs, ~30 fps, cache populated); `software` gate leg 12/12 chains rejected
    with typed unsupported (`software renderer does not support GLSL shaders`)
    and `glsl-shaders` untouched.
  - Hosted CI (`native-verify.yml` run `46702119232` on `352606d99f6502cef250893b646b2eff6e10a8b6`):
    wired three Linux A4K steps (`lavapipe vulkan gpu-next`, `llvmpipe opengl gpu`,
    `software`); 9/11 jobs succeeded (`sanitizers`, `patch-drift`, `hwdec-samples`,
    `flutter-video-coverage`, `windows` x64/arm64, `linux` x64/arm64,
    `macos-15-intel`), while `macos (macos-15)` build job (`142838220726`) was
    infra-cancelled with `runner_name=""` and `steps=0` (GAP-H2 recurrence),
    skipping the dependent `integration-test` job (including the three Linux A4K
    steps — recorded as open infra-pending gap, retries stopped per escalation rule).
  - Local RTX 4060 4K 10-bit HEVC zero-copy + Anime4K Mode A Fast 60 s window
    (`example/integration_test/anime4k_hwdec_test.dart`, `hevc-10bit-2160p.mp4`
    at native 30 fps cadence with `loop-file=inf` and explicit empty
    `gpu-shader-cache-dir`, `a4k-hwdec-run-1`):
    - `d3d11 (gpu)` + `d3d11va` (`pixelformat=d3d11`, `hwPixelformat=p010`,
      zero-copy verified at `first-frame` and `end`): `avgFps=30.0`,
      `measuredAvgFrameMs=33.33` (vs 16 ms 60 fps ref, `frameBudgetExceeded=true`),
      `frameDrops=0`, `decoderDrops=0`, `voDelayed=0`, `coldHitchMs=1485`,
      `hotHitchMs=127`, explicit cache dir `.../a4k_hwdec_d3d11_cf2eafbb/shader-cache`
      (`20` files).
    - `vulkan (gpu-next)` + `vulkan` (`pixelformat=vulkan`, `hwPixelformat=p010`,
      zero-copy verified at `first-frame` and `end`): `avgFps=30.0`,
      `measuredAvgFrameMs=33.33` (vs 16 ms 60 fps ref, `frameBudgetExceeded=true`),
      `frameDrops=0`, `decoderDrops=0`, `voDelayed=0`, `coldHitchMs=384`,
      `hotHitchMs=60`, explicit cache dir `.../a4k_hwdec_vulkan_b33c997e/shader-cache`
      (`51` files).
- Added (dependency): `crypto: ^3.0.8` in `mpv_kit_video` for runtime SHA-256
  manifest verification (`mpv_kit_libs`'s `bundle.dart` helper is build-hook
  internal and not exported).
- Documented Anime4K v4.0.1 MIT attribution (`Copyright (c) 2019 bloc97`) for
  the vendored `assets/anime4k/` shaders in root `NOTICE` alongside the
  bundled `assets/anime4k/LICENSE` and `MANIFEST.txt`.

## 0.1.7

- Changed: `MpvVideo` with the default `BoxFit.contain` renders into the whole
  box at display resolution and lets mpv letterbox the video, the same model
  as mpv's own window (`keepaspect` is on by default, `mp_get_src_dst_rects`).
  A file switch no longer changes the render target, the texture or the
  shared-image ring; the ring is only reallocated when the window resizes.
  Measured on Windows (RTX 4060, vulkan/gpu-next, 1920x1080 <-> 2160x3840):
  the texture rect never changes during a switch, the rect-to-frame mismatch
  is 0 ms (it was about 28 ms of a stretched frame), and the reallocation count
  per switch is 0.
- Changed: `MpvVideo.capRenderSize` applies to the other `BoxFit` values only;
  contain renders the whole box, as mpv does for its own window.
- Added (diagnostic `stats`): `shownW`, `shownH`, `shownChangeNs`, `nowNs`,
  the size of the frame Flutter draws and when it changed.

## 0.1.6

- Version aligned with `mpv_kit` 0.1.6 (adds the optional resume-playback
  API; no change to the video path in this release yet). The portrait ↔
  landscape switch stutter is still under investigation.

## 0.1.5

- Migrated the plugin glue to the mpv 0.43-dev render API: creation-time
  renderer selection now goes through upstream's `MPV_RENDER_PARAM_RENDERER`
  (23) instead of the retired mpv_kit-private
  `MPV_RENDER_PARAM_VULKAN_RENDERER` — upstream serves gpu-next over
  D3D11/GL natively now, and the Linux OpenGL backend passes the renderer
  explicitly for the first time. The active-renderer report feeding
  `controller.reason` queries the renamed private parameter
  `MPV_RENDER_PARAM_ACTIVE_RENDERER` (same private-range value
  `0x6d6b0003`, still `const char**` on `mpv_render_context_get_info`).
  Header copies (`client.h` 2.7, `render.h` with parameter 23,
  `render_vk.h`) were synced with the new vendor tree. The Dart API is
  unchanged.
- Bundled libmpv: master snapshot `v0.42.0-228-g35efcf53d` (client API
  2.7) with the gpu-next render backend upstream; patch 0008 returns to
  stamp `MPV_VERSION` for the snapshot form (see
  `native/patches/UPSTREAM.md`).

## 0.1.4

- No code changes; version alignment with the provenance re-verification
  release (see `native/patches/UPSTREAM.md`).

## 0.1.3

- Validated on Dart 3.14.0 / Flutter 3.50.0; no runtime changes. The example
  app migrated off the deprecated `package:flutter/material.dart` to
  `package:material_ui` (Flutter 3.50 ecosystem split).
- Example cleanup: removed 8 unused dependencies (`cupertino_icons`,
  `path_provider`, `crypto`, `flutter_video_thumbnail_plus`,
  `xdg_directories`, `intl`, `logger`, `i18n`) verified unreferenced by
  grep across the whole example; `HudEventLog.capacity` became private.
  `Player.addSubtitle` was audited and kept: it is the only subtitle-load
  entry point (no plural variant), so removing it would drop functionality.

## 0.1.2

- Changed: depends on `mpv_kit ^0.1.2` / `mpv_kit_libs ^0.1.2`. Verified to
  resolve together with `path_provider ^2.1.6`, `file_picker ^13.3.2`,
  `shared_preferences ^2.5.6` (needs Dart 3.11 / Flutter 3.41 in the app),
  `desktop_drop ^0.8.4`, `path`, `cross_file`, `intl`, `logger`, `xdg_directories`
  and `flutter_video_thumbnail_plus ^1.0.7` (no Linux support in that package).
- Example: file_picker open dialog, last-file memory (shared_preferences) and
  separator-safe file names in the drop notice.

## 0.1.1

- Internal: the three identical backend `RendererName` implementations now
  share `ActiveRendererName`. No API or rendering behavior change.

## 0.1.0-dev.10

- Bundled libmpv moved to **mpv 0.42.0** (client API 2.6) and libplacebo
  7.387.0. The Windows D3D11 render API now comes from upstream, so the
  local backport patch was dropped; the D3D11 **gpu-next** path remains in
  patch 0004 and the public renderer/behavior is unchanged.
- Plugin headers were synchronized to client API 2.6.
- The renderer/candidate chain, frame ring, quarantine and publish gates are
  unchanged; the 0.42 rebase only adapts to upstream refactors.

## 0.1.0-dev.9

- Fixed: a render error on the D3D11 backend now records the slot's
  completion through its query before returning, so a slot is never
  published without a completion marker even if mpv ever reports an error
  after submitting drawing.
- Fixed: the destructor drains an armed fence completion before closing the
  event handle; `WAIT_FAILED` no longer spins until the deadline; the query
  escalation counter is per backend, so three unusable completions report
  device loss instead of one per ring slot.
- Added: debug injection `alloc-fail:<n>` (plain allocation failure) and
  `MpvVideo.capRenderSize`; `InitSync` logs why the fence path was skipped.

## 0.1.0-dev.8

- Fixed: a D3D11 device loss detected while allocating a new ring (resize) or
  returning a render error now emits `deviceLost` once and stops rendering,
  instead of backing off forever while Dart's `isBroken` stayed false.
- Fixed: `ID3D11Fence::Signal` failures are checked; that slot falls back to
  its `D3D11_QUERY_EVENT` completion instead of waiting for a value that was
  never signalled. Three consecutive unusable query completions report
  `deviceLost` instead of a 1 s timeout per frame.
- Fixed: device creation retries with feature level 11_0 when the runtime
  rejects 11_1 with `E_INVALIDARG` (backend and interop devices).
- Fixed: the Windows plugin no longer dereferences the platform texture
  struct after `AcquireFront` released the renderer lock (`RetainFrame` now
  fills `Frame.handle`/`Frame.release_context` under the lock), defers
  `Instance` deletion in the plugin destructor through `UnregisterTexture`,
  and reports a failed texture registration instead of `textureId: -1`.
- Added (test-only, Windows): injection modes `create-no-11-1`,
  `device-removed:alloc`, `device-removed:render:<n>`, `signal-fail:<n>`,
  `query-getdata-fail`, and `stats.sync`.

## 0.1.0-dev.7

- Fixed: switching to another file no longer shows a black frame. `MpvVideo`
  keeps the last frame's geometry and the texture mounted while mpv reports
  `video-params` as unavailable, requests the new size at once after a switch
  instead of after the window-resize debounce, and resets its size state when
  a different controller is mounted at the same size.
- Fixed: a resize that arrives before the previous resize published a frame
  (render failure or GPU timeout) no longer drops the only picture. The
  Vulkan, D3D11 and software backends keep their retired survivor until the
  first new-size frame and the compositor quarantine; backends that do not
  advertise the capability (OpenGL) keep the old behaviour.
- Added (test-only, Windows plugin): a `stats` method with lifetime
  `describes`/`nullDescribes`/`pixels`/`nullPixels` counters. No Dart public
  API change.

## 0.1.0-dev.6

- Depends on mpv_kit 0.1.0-dev.6 (8K software-decode thread cap). No changes
  to the renderer or the platform graphics backends.

## 0.1.0-dev.5

- Depends on mpv_kit / mpv_kit_libs 0.1.0-dev.5 (lower software-decode
  memory, demuxer cache state API, smaller bundles). No changes to the
  renderer or the platform graphics backends.

## 0.1.0-dev.4

- Fixed: a failed render no longer causes a false `gpuTimeout` on the next
  frame (the unsignalled timeline value is rolled back).
- Fixed: shared images use the external queue family from the first frame,
  pairing every Vulkan ownership transfer.
- Fixed: a host ICC profile set on the controller survives option changes
  with the gpu-next renderer.
- Fixed: `MpvVideoEventKind.softwareFallback` was emitted before any listener
  could subscribe and so was always lost; it is now delivered to the first
  listener of `MpvVideoController.events`.
- Windows: new native Direct3D 11 backend (mpv's D3D11 render API on
  Flutter's adapter). `auto` tries `vulkan/gpu-next`, `d3d11/gpu-next`,
  `vulkan/gpu`, `d3d11/gpu`, then software, and `MPV_KIT_VIDEO_API=d3d11`
  forces it. It needs a libmpv built with the D3D11 render API (mpv_kit
  patch 0010).
- Linux: new native OpenGL backend (mpv's OpenGL render API on Flutter's
  `EGLDisplay`) that serves mpv's `gpu` renderer. `auto` tries
  `vulkan/gpu-next`, `opengl/gpu`, `vulkan/gpu`, then software, and
  `MPV_KIT_VIDEO_API=opengl` forces it. It needs a libmpv built with GL/EGL.
- `MpvVideoController.reason` names the API that won and lists one
  `unavailable` entry per candidate tried before it; `backend` still reports
  only `vulkan` or `software` (ADR 0004). No public API changed.

## 0.1.0-dev.3

- Requires mpv_kit / mpv_kit_libs 0.1.0-dev.3: zero-copy Vulkan rendering
  works with the bundled libmpv on Windows (dev.1/dev.2 always used the
  software fallback there).

## 0.1.0-dev.2

- Requires mpv_kit / mpv_kit_libs 0.1.0-dev.2: macOS apps build again
  (the 0.1.0-dev.1 libraries could not be repackaged by Flutter) and listing
  audio devices no longer crashes on machines without audio output.

## 0.1.0-dev.1

- `MpvVideoController` / `MpvVideo`: mpv's Vulkan render backend with
  zero-copy sharing on Windows (D3D11 shared textures), Linux (GL memory
  objects) and macOS (IOSurface via MoltenVK), software fallback
  everywhere.
- Renderer choice `MpvVideoRenderer` (`auto`, `gpuNext`, `gpu`,
  `software`) with the fallback chain gpu-next → gpu → software, the
  active path reported by `backend` / `reason`, and the
  `MPV_KIT_VIDEO_RENDERER` environment override.
- Dedicated native render thread with a quarantined frame ring, idle
  detection for hidden windows, and failure backoff.
- `events` stream of `MpvVideoEvent` diagnostics (resize, idle/active,
  render errors, GPU timeouts, recovery, device loss) and `isBroken`.
- `setIccProfile` for display color management.
- Persistent shader cache in a per-user directory by default;
  `display-fps-override` set from Flutter's display refresh rate.
- Render context disposed before the mpv core via
  `Player.addDisposeHook`.
- Re-exports `package:mpv_kit` and depends on `mpv_kit_libs`.
