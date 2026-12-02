<!-- refreshed: 2026-11-29 -->
# Architecture

**Analysis Date:** 2026-11-29

## System Overview

mpv_kit is a Dart/Flutter workspace (root `pubspec.yaml` declares `workspace: [packages/mpv_kit, packages/mpv_kit_libs, packages/mpv_kit_video, example]`) that embeds libmpv (mpv 0.42, client API 2.6) into Flutter apps through FFI and zero-copy texture rendering. `native/mpv` is vendored upstream mpv source — project glue integrates with it only via headers (`packages/mpv_kit_video/src/include/mpv/*.h`), the patch set in `native/patches/`, and generated catalogs built from its docs.

```mermaid
graph TB
    subgraph App["Example app (example/lib/main.dart)"]
        UI["MpvVideo widget + debug panel<br/>example/lib/debug_*.dart"]
    end

    subgraph VideoPkg["packages/mpv_kit_video (Flutter plugin)"]
        VC["MpvVideoController<br/>lib/src/video_controller.dart"]
        WV["MpvVideo widget<br/>lib/src/mpv_video.dart"]
        PC["Platform plugins (C++/ObjC++)<br/>windows/mpv_kit_video_plugin.cpp<br/>linux/mpv_kit_video_plugin.cc<br/>macos/Classes/MpvKitVideoPlugin.mm"]
        VR["VideoRenderer (render thread + shared-image ring)<br/>src/video_renderer.cc"]
        VB["VulkanBackend + Interop<br/>src/vulkan_backend.cc, windows/d3d11_*.cpp,<br/>linux/gl_interop.cc, macos/Classes/metal_interop.mm"]
    end

    subgraph CorePkg["packages/mpv_kit (pure Dart, no Flutter)"]
        PL["Player (high-level state machine)<br/>lib/src/player/player.dart"]
        MP["Mpv (1:1 client API wrapper)<br/>lib/src/core/mpv.dart"]
        BIND["MpvBindings (raw FFI symbol table)<br/>lib/src/ffi/bindings.dart"]
        LIB["MpvLibrary (loader)<br/>lib/src/ffi/library.dart"]
    end

    subgraph LibsPkg["packages/mpv_kit_libs (build-time only)"]
        HOOK["hook/build.dart (Dart build hook)<br/>emits CodeAssets"]
        BUNDLE["bundle.dart + bundles.dart<br/>sha256-pinned release download"]
    end

    LIBMPV["libmpv native library<br/>(libmpv-2.dll / libmpv.so.2 / mpv.2.framework)<br/>mpv 0.42 + native/patches"]

    UI -->|"Player + MpvVideoController.create"| VC
    UI -->|"Texture(textureId)"| WV
    WV -->|"setSize / syncDisplayRefreshRate"| VC
    VC -->|"MethodChannel 'mpv_kit_video':<br/>create(symbols+handle), setSize, setIccProfile, dispose"| PC
    PC -->|"event {kind, message}"| VC
    PC -->|"MpvApi::Load(symbol addresses)"| VR
    VR --> VB
    VR -->|"render API calls via function pointers"| LIBMPV
    VB -->|"VkImage / D3D11 / GL / Metal shared images"| LIBMPV
    UI -.->|"re-exported via mpv_kit_video.dart"| PL
    PL -->|"wraps, observes properties"| MP
    MP -->|"synchronous FFI"| BIND
    MP -->|"MpvLibrary.open() once per process"| LIB
    BIND -->|"DynamicLibrary.open"| LIBMPV
    LIB -->|"resolves by name (bundled code asset)"| LIBMPV
    HOOK -->|"download, verify, unpack at build time"| BUNDLE
    HOOK -.->|"bundles libmpv into the app binary"| LIBMPV
```

Key structural fact: **no component links libmpv at build time.** `MpvLibrary` (`packages/mpv_kit/lib/src/ffi/library.dart`) loads it once per process via `DynamicLibrary.open`; the render plugin never loads its own copy — `MpvVideoController.create` resolves 9 render-API symbol addresses in Dart (`packages/mpv_kit_video/lib/src/video_controller.dart:139-149`, `_symbols`) and passes them plus the `mpv_handle*` address over the method channel; the native side fills its function-pointer table from those addresses (`packages/mpv_kit_video/src/mpv_api.h`, `MpvApi::Load`).

## Package Topology & Dependency Graph

From each package's `pubspec.yaml`:

| Package | Depends on | Role |
|---------|-----------|------|
| `mpv_kit` (`packages/mpv_kit/pubspec.yaml`) | `ffi ^2.2.0`, `meta ^1.19.0` (no Flutter) | Pure-Dart FFI bindings, event loop, typed `Player` |
| `mpv_kit_video` (`packages/mpv_kit_video/pubspec.yaml`) | `flutter` sdk, `mpv_kit ^0.1.2`, `mpv_kit_libs ^0.1.2` | Flutter texture rendering; plugin classes registered for windows/linux/macos (`flutter.plugin.platforms`) |
| `mpv_kit_libs` (`packages/mpv_kit_libs/pubspec.yaml`) | `code_assets ^2.2.0`, `crypto ^3.0.8`, `hooks ^2.2.0` | Build hook that bundles libmpv; **zero runtime code** |
| `example` (`example/pubspec.yaml`) | `mpv_kit_video ^0.1.6` (single app dependency), plus UI helpers (`desktop_drop`, `file_picker`, `shared_preferences`, `nativeapi`) | Demo app with debug panel (`example/lib/debug_*.dart`) |

The barrel `packages/mpv_kit_video/lib/mpv_kit_video.dart` re-exports all of `package:mpv_kit`, so an app imports only `mpv_kit_video` and transitively gets `Player`, `Mpv`, and the libs build hook. All packages pin `sdk: ^3.10.0` (Dart 3.10 / Flutter 3.38+, required by the hooks-based build hook — noted in `packages/mpv_kit_video/pubspec.yaml:12-15`). All packages use `resolution: workspace` and share the root `pubspec.lock`.

## Component Responsibilities

| Component | Responsibility | File |
|-----------|----------------|------|
| `MpvLibrary` | Locate and load libmpv once per process; strict no-fallback resolution; client-API version gate | `packages/mpv_kit/lib/src/ffi/library.dart` |
| `MpvBindings` | Hand-audited FFI declarations for all 54 exported libmpv symbols | `packages/mpv_kit/lib/src/ffi/bindings.dart` |
| `Mpv` | 1:1 client API wrapper: commands, properties, observers, async requests, hooks, logs, sub-clients, event drain | `packages/mpv_kit/lib/src/core/mpv.dart` |
| `MpvEventData` + subclasses | Typed decode of every `mpv_event_id` (deep-copied before the native pointer is recycled) | `packages/mpv_kit/lib/src/core/events.dart` |
| `readNode` / `writeNode` | `mpv_node` <-> Dart conversions (maps, lists, strings, byte arrays) | `packages/mpv_kit/lib/src/core/node.dart` |
| `StreamBridge` / `MpvStreamSource` | Serve custom `protocol://` URIs from Dart to mpv's demuxer thread (patch 0006) | `packages/mpv_kit/lib/src/core/stream_bridge.dart` |
| `Player` | High-level typed state (`MpvState<T>` streams) bound to observed properties; open/seek/track/subtitle/screenshot APIs; 4K option package | `packages/mpv_kit/lib/src/player/player.dart` |
| Generated catalog/options | `mpvProperties`, `mpvCommands`, `MpvOptions` generated from vendored mpv docs | `packages/mpv_kit/lib/src/generated/catalog.dart`, `options.dart`; generators `tools/gen_catalog.dart`, `tools/gen_options.dart` |
| `MpvVideoController` | Owns the Flutter texture; method-channel protocol to native renderer; backend/reason reporting; dispose-hook integration with `Player` | `packages/mpv_kit_video/lib/src/video_controller.dart` |
| `MpvVideo` | Widget: letterboxing, render-size computation with debounce (80 ms) and source-size cap, refresh-rate sync | `packages/mpv_kit_video/lib/src/mpv_video.dart` |
| Platform plugin glue | Method-channel server, texture registration per compositor API | `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp`, `linux/mpv_kit_video_plugin.cc`, `macos/Classes/MpvKitVideoPlugin.mm` |
| `VideoRenderer` | Platform-independent render loop, shared-image ring with quarantine, retirement on resize, backoff, idle detection, diagnostic events | `packages/mpv_kit_video/src/video_renderer.cc/.h` |
| `RenderBackend` / `VulkanBackend` | Per-API device, render-context targets, ring allocation, GPU completion waits | `packages/mpv_kit_video/src/render_backend.h`, `vulkan_backend.cc/.h` |
| `Interop` implementations | Zero-copy sharing with the platform compositor: D3D11 (`windows/d3d11_interop.cpp`), GL (`linux/gl_interop.cc`), Metal (`macos/Classes/metal_interop.mm`) | per-platform |
| `hook/build.dart` | Build hook: resolve, verify (sha256 + per-file MANIFEST), unpack libmpv bundle, emit `CodeAsset`s | `packages/mpv_kit_libs/hook/build.dart`, `lib/src/bundle.dart`, `lib/src/bundles.dart` |

## FFI Boundary: Dart <-> libmpv

**Binding files:**
- Raw symbol table: `packages/mpv_kit/lib/src/ffi/bindings.dart` — `final class MpvBindings` (line 461) wraps a `DynamicLibrary` and declares every libmpv function with `lookupFunction`; opaque handles `MpvHandle` / `MpvRenderContext`; enum constants as `abstract final class` int/string sets (`MpvFormat`, `MpvEventId`, `MpvRenderParamType`, `MpvRenderApiType` including the mpv_kit-only `vulkan` render API type).
- Loader: `packages/mpv_kit/lib/src/ffi/library.dart` (see Library Loading below).
- ABI audit: `tools/rea_abi_audit` verifies the shipped binary exports exactly the 54 declared symbols (stated in the `bindings.dart` header).

**Initialization sequence** (`Mpv.create`, `packages/mpv_kit/lib/src/core/mpv.dart:41-108`):
1. `MpvLibrary.open(path?)` -> cached `MpvBindings` (one mapping per process).
2. `mpv_create` -> handle; apply `secureDefaultOptions` (`config=no`, `load-scripts=no`, `ytdl=no`, `input-default-bindings=no`, `osc=no` — external code execution off by default).
3. Apply caller options; tolerate `optionNotFound` (feature compiled out) and fall back via `_optionValueCompat` (`hwdec-extra-frames: auto->6`) for mpv 0.41/0.42 value-semantics drift (`mpv.dart:120-132`).
4. Constructor installs the wakeup callback via `NativeCallable<MpvWakeupFn>.listener` (`mpv.dart:26-31`).
5. `mpv_initialize` (unless `initialize: false` for pre-init options).

**Command dispatch:** synchronous commands go through `mpv_command_node` with `writeNode` argument marshaling and `readNode` result conversion (`Mpv.command`, `mpv.dart:347-361`; positional lists or named maps). Async commands (`commandAsync`, `setPropertyAsync`, `getPropertyAsync`) allocate a `reply_userdata` id from `_nextId`, register a `Completer` in `_pending`, and complete when the corresponding reply event is drained (`_dispatch`, `mpv.dart:831-852`). `MpvAsyncCommand.abort()` maps to `mpv_abort_async_command` (`mpv.dart:910-925`).

**Threading model** (documented at `mpv.dart:1-7`): all `Mpv` methods are synchronous FFI calls to functions libmpv documents as thread-safe, executed on the owning isolate. mpv's wakeup callback fires on an arbitrary native thread and only posts to the isolate via the `NativeCallable.listener`; the isolate then drains `mpv_wait_event(0)` to exhaustion. Dispose ordering is sequenced (`Mpv.dispose`, `mpv.dart:257-302`): children first (the core cannot terminate while clients live — `mpv.dart:147-152`), then null the wakeup callback while the handle is alive, then shut down stream bridges to unblock native threads, then `mpv_terminate_destroy`/`mpv_destroy`, then close the `NativeCallable`.

**Custom stream bridge** (`packages/mpv_kit/lib/src/core/stream_bridge.dart`): `Mpv.registerStreamProtocol(protocol, opener)` (`mpv.dart:627-635`) serves `protocol://` URIs from Dart. mpv reads synchronously on its demuxer thread; the vendored patch `native/patches/0006-libmpv-asynchronous-stream-bridge.patch` turns each open/read/seek into a `NativeCallable.listener` request that blocks the mpv thread until the Dart `Future` completes (30 s opener timeout -> `loadingFailed`; `_BridgeBindings`, `stream_bridge.dart:88-135`).

## Rendering Path

**Dart side** (`packages/mpv_kit_video/lib/src/video_controller.dart`):
1. `MpvVideoController.create(player, {renderer})` resolves the renderer from the `MPV_KIT_VIDEO_RENDERER` env override or the argument (`video_controller.dart:171-182`).
2. Applies `gpu-shader-cache-dir` per-user cache (`_applyShaderCacheDir`, line 329).
3. Sends over `MethodChannel('mpv_kit_video')`: the `mpv_handle*` address, the 9 resolved symbol addresses from `player.mpv.bindings.library`, and the renderer wire name (`video_controller.dart:185-190`). This is **FFI-assisted platform channel**: the channel carries addresses, not rendering calls.
4. Native returns `{textureId, backend, reason}`; the response is strictly validated — malformed shape is a `PlatformException('render_init')`, never a silent downgrade (`video_controller.dart:198-214`).
5. Controller registers a dispose hook on the player (`player.addDisposeHook`, line 225) so libmpv's "render context freed before core" invariant holds; syncs the initial display refresh rate via native `getDisplayRefreshRate` (Flutter returns 0 on Windows, flutter/flutter #158721) and sets `display-fps-override`.
6. On a winning `d3d11` backend, prunes the `vulkan` hwdec entry while the core is idle (`video_controller.dart:234-242`; `packages/mpv_kit/lib/src/player/hwdec_defaults.dart:48-57`).

**Widget side** (`packages/mpv_kit_video/lib/src/mpv_video.dart`): `MpvVideo` computes render size in physical pixels (devicePixelRatio, uniformly capped to the source pixel size when `capRenderSize` — dev.9, `mpv_video.dart:31-42`), debounces window-drag resizes at 80 ms but applies file-switch geometry immediately (`_requestSize`, lines 102-138), caches last video geometry to avoid a black flash on file switch (`_lastVideoSize`, lines 54-69), and mounts Flutter's `Texture` widget. `BoxFit.contain` renders the whole box and lets mpv letterbox (`_buildFixedTarget`, line 217).

**Native side** (`packages/mpv_kit_video/src/`):
- `MpvApi` (`mpv_api.h`) is the 9-slot function-pointer table filled from the addresses Dart sent; slot order must match `MpvVideoController._symbols` (`mpv_api.h:29-30`).
- `VideoRenderer` (`video_renderer.cc/.h`) owns: a dedicated **render thread** (`RenderLoop`, `video_renderer.cc:607-693`), the `mpv_render_context`, and a ring of shared images. Per frame: mpv's update callback (`OnMpvUpdate`, line 434 — fires on arbitrary mpv threads) sets `update_pending_` and notifies the render thread's condition variable; the loop calls `mpv_render_context_update`, then `RenderOnce` (`video_renderer.cc:741+`): pick a free ring slot (`PickBackBuffer` excludes front/queued/in-use/quarantined, lines 573-583), let mpv render into the shared image, publish as `front_`, report swaps (`ReportSwaps`, line 598).
- **Ring reallocation with retirement** (the recent "time-ring reallocation" work, instrumented): on size change `RenderOnce` retires the old generation — the current front image survives as `retired_front_` and stays on screen (no black flash) until the first new-size frame exists and the compositor has taken `quarantine+1` further frames (`FreeRetiredIfDone`, `video_renderer.cc:585-596`; deferred-release contract in `render_backend.h:84-100`; adopt-keeps-retirement case for back-to-back resizes at `video_renderer.cc:748-790`). Reallocation cost is timed with `RecordAlloc` (`video_renderer.cc:448-458`) into atomic `AllocStats` (count/last/max/total microseconds), surfaced through the diagnostic `stats` method (`windows/mpv_kit_video_plugin.cpp:246-255`).
- **Quarantine:** the compositor may still sample a returned image with no completion signal, so a handed-back slot is quarantined for `quarantine_count_` acquisitions bounded by `Interop::CompositorLatency()` (`video_renderer.h:86-89, 263-292`). `AcquireFront` (`video_renderer.cc:502-571`) makes no libmpv call and hands the compositor the oldest finished frame, re-notifying via `Interop::FrameReady` when it took the older of two waiting frames.
- **Failure handling:** render errors retry with exponential backoff 100 ms -> 5 s (`OnRenderResult`, `video_renderer.cc:695-725`); frames are advanced with `MPV_RENDER_PARAM_SKIP_RENDERING` while hidden or backing off (`SkipFrame`, line 727); idle after 500 ms without acquisition emits `idle`/`active` events (`video_renderer.h:210-217`); GPU timeout after 1 s; `device_lost` is terminal.
- **Backend candidates:** `DefaultCandidates` (`render_backend.h:52-58`) tries `vulkan/gpu-next`, `vulkan/gpu`, then `software/sw`; platform `Interop::BackendCandidates` may inject native APIs (D3D11 on Windows — Phase 14/15; GL on Linux; Metal on macOS). `MPV_KIT_VIDEO_API` env restricts the chain with no fallback (`video_renderer.h:116-122`).
- Texture registration per compositor: Windows `GpuSurfaceTexture` with `kFlutterDesktopGpuSurfaceTypeDxgiSharedHandle`, or `PixelBufferTexture` for software (`windows/mpv_kit_video_plugin.cpp:328-352`); Linux `FlTexture` with a 1000 ms delayed release (`linux/mpv_kit_video_plugin.cc:38-42`); macOS `FlutterTextureRegistry` (`macos/Classes/MpvKitVideoPlugin.mm`). The macOS pod compiles the shared renderer by including `src/video_renderer.cc` and `src/vulkan_backend.cc` directly (`macos/Classes/shared_sources.cpp:1-3`).
- Native -> Dart events are marshalled from the render thread to the platform thread (Windows: `RegisterWindowMessageW` + top-level window-proc delegate, `mpv_kit_video_plugin.cpp:154-170, 380-390`) then delivered as method-channel `event` calls routed by `textureId` through the static `_live` map (`video_controller.dart:151-152, 307-323`).

## Library Loading (mpv_kit_libs)

**Build time** (`packages/mpv_kit_libs/hook/build.dart`): a Dart build hook (`package:hooks`) runs when `buildCodeAssets` is enabled. Resolution order:
1. `libmpv_bundle` user-define: a local extracted directory (verified against its `MANIFEST.txt` via `verifyDirectory`) or tar.gz (`installBundle`) — offline/custom builds.
2. The pinned GitHub release asset for `<os>-<arch>` (`packages/mpv_kit_libs/lib/src/bundles.dart`: `bundleTag = 'v0.1.5'`, six sha256 pins in `bundleSha256`, one missing target = no bundle), downloaded with proxy support and a 60 s stall timeout, verified against the pin **and** the bundle's per-file `MANIFEST.txt` (`lib/src/bundle.dart:54-75`), extracted atomically via staging-dir rename (`installBundle`, `bundle.dart:115-144`), cached under the hook's shared output with a `<target>.ok` stamp, stamp validity re-checked against the manifest, and stale release-tag pruning (`resolvePinnedBundle` / `pruneStaleBundles`, `bundle.dart:172-236`).
3. Neither applies -> no asset emitted; `MpvLibrary` falls back to `MPV_KIT_LIBMPV_PATH` or a system libmpv (documented in `hook/build.dart:1-11` and `lib/mpv_kit_libs.dart`).

Each shared library directly under `lib/` is emitted as a `CodeAsset` with `DynamicLoadingBundled` (`hook/build.dart:29-41`). Targets: windows/linux x64+arm64, macos x64+arm64 (`bundleTarget`, `bundle.dart:24-32`).

**Runtime** (`packages/mpv_kit/lib/src/ffi/library.dart`): `MpvLibrary.open` resolution is strict — an explicit `path` argument, then a non-empty `MPV_KIT_LIBMPV_PATH`, each tried **alone with no fallback** (a named library that fails raises `MpvLibraryNotFound` with per-candidate loader reasons; documented as the "wrong-DLL incident class", `library.dart:33-47`); only with neither given are platform default names tried in order (`library.dart:64-76`): `libmpv-2.dll` -> `mpv-2.dll` (Windows), `@rpath/mpv.2.framework/mpv.2` -> `libmpv.2.dylib` -> `libmpv.dylib` (macOS — the framework wrapper the Flutter native-asset build produces), `libmpv.so.2` -> `libmpv.so` (Linux). The OS loader resolves these to the bundled copy next to the executable / inside the app bundle. Windows explicit-path loads prepend the bundle directory to the process `PATH` via `kernel32!SetEnvironmentVariableW` (`_prependWindowsSearchPath`, `library.dart:172-186`) because Dart's `DynamicLibrary.open` omits `LOAD_WITH_ALTERED_SEARCH_PATH`, so sibling dependencies (avcodec-62.dll, ...) would fail with Win32 error 126. After load, the client API major version must be 2 (`_checkApiVersion`, `library.dart:146-155`). The loaded bindings are cached for the process lifetime; a later `open(path:)` never swaps the copy and logs the ignored path (`library.dart:89-100`).

## Event / Property Observation Architecture

```mermaid
sequenceDiagram
    participant Core as mpv core (native threads)
    participant CB as wakeup callback (NativeCallable.listener)
    participant ISO as Owning Dart isolate (Mpv._drain)
    participant Sub as Subscribers

    Core->>CB: mpv_wakeup_fn fires (any thread)
    CB->>ISO: posts to isolate event loop
    ISO->>Core: mpv_wait_event(0) loop
    Core-->>ISO: MpvEvent* (valid until next call)
    ISO->>ISO: MpvEventData.decode (deep copy now, events.dart:25)
    alt PropertyChangeEvent
        ISO->>Sub: observer StreamController.add (keyed by reply_userdata)
        ISO->>Sub: broadcast on Mpv.events
    else Reply events (get/set/command)
        ISO->>Sub: complete pending Completer
    else Hook / log / shutdown / ...
        ISO->>Sub: broadcast on Mpv.events
    end
    Note over ISO: Budget: 256 events or 2 ms per wakeup,<br/>continuation on zero-duration Timer (mpv.dart:172-177, 756-778)
```

- **Registration:** `Mpv.observeProperty(name)` (`mpv.dart:543-581`) returns a stream; the native `mpv_observe_property` call happens in `onListen` (a stream listened to after dispose must not touch the dead handle), and cancelling the last subscription calls `mpv_unobserve_property`. All observation uses `MPV_FORMAT_NODE`, decoded through `readNode`.
- **Typed events:** every `mpv_event_id` has a `final class` in `packages/mpv_kit/lib/src/core/events.dart` (19 subclasses of the sealed `MpvEventData`, lines 146-373); decode deep-copies immediately because the native pointer is recycled at the next `wait_event` (`events.dart:22-25`). `time-pos` hot path is decoded in a single `_prop` call (PERF-01, `events.dart:77-79, 98-106`).
- **`Player` state binding** (`packages/mpv_kit/lib/src/player/player.dart:171-230`): `Player._bind` wires one observed property to one `MpvState<T>` (value + change stream, `player.dart:22-45`): `paused`, `idle`, `completed`, `buffering`, `bufferingPercent`, `seeking`, plus tracks/chapters/params/playlist/demuxer-cache state. `time-pos` is throttled to 100 ms with a >250 ms displacement passthrough and an allocation-free throttle path (PERF-04, `player.dart:186-193`). On `MPV_EVENT_QUEUE_OVERFLOW` the Player re-reads every bound property so state stays correct after dropped discrete events (documented in `docs/ARCHITECTURE.md`).
- **Video events:** native renderer diagnostics travel the method channel to `MpvVideoController.events` (`video_controller.dart:417`); the create-time `softwareFallback` event is held in `_pendingFallback` for the first listener because a broadcast stream with no listener would drop it (`video_controller.dart:389-408`).
- **Failure containment:** one malformed event never breaks the drain — decode failure fails the awaiting future or routes to the observer's `addError` (`_handleRawEvent`, `mpv.dart:780-824`); a listener throw is zone-reported, not propagated. Test-only injection seam: `packages/mpv_kit/lib/src/core/event_decode_hook.dart`.

## Public API Surface (packages/mpv_kit)

Exports listed in `packages/mpv_kit/lib/mpv_kit.dart`:

- `Mpv` (`core/mpv.dart`) — 1:1 low-level client handle: lifecycle (`create`/`initialize`/`dispose`/`createClient`), options, commands (sync/async/string), properties (sync/async/observe), hooks, logs, wakeup, custom stream protocols, broadcast `events` stream.
- `MpvAsyncCommand` (`core/mpv.dart:910`) — in-flight async command with `abort()`.
- `Player` (`player/player.dart`) — typed high-level player: `open`/`openPlaylist`/`add`, `seek`/`seekRelative`, `addSubtitle`, `screenshot`/`screenshotToFile`, `dispose`, `Player.wrap` for tests; state as `MpvState<T>` streams (`paused`, `position`, `duration`, `tracks`, `videoParams`, `audioParams`, `chapters`, `playlist`, `demuxerCacheState`, ...), plus `errors`, `logs`, `eventQueueOverflows`; `addDisposeHook`/`removeDisposeHook` for render-context lifetime coupling.
- `MpvState<T>` (`player/player.dart:22`) — observable value+stream pair.
- Models (`player/models.dart`): `MpvTrack`, `MpvPlaylistEntry`, `MpvChapter`, `MpvVideoParams`, `MpvAudioParams`, `MpvAudioDevice`, `MpvSeekableRange`, `MpvDemuxerCacheState`, `MpvLoopMode`, `MpvReplayGain`, `MpvPlaybackError`, `MpvVideoAdjustment`, `MpvScreenshot`, `MpvMediaInfo`.
- `MpvException` / `MpvError` (`core/errors.dart`) — error-code enum + exception with operation context.
- Events (`core/events.dart`): sealed `MpvEventData` hierarchy + `MpvEventId`.
- `MpvMemoryStreamSource` / `MpvStreamOpener` / `MpvStreamSource` (`core/stream_bridge.dart`) — Dart-served media protocols.
- `MpvBindings` (`ffi/bindings.dart`) — raw symbol table for unwrapped symbols.
- `mpvProperties` / `mpvCommands` (`generated/catalog.dart`, 4582 lines generated by `tools/gen_catalog.dart` from `native/mpv/DOCS/man`) and `MpvOptions` / `MpvOption<T>` (`generated/options.dart`, 7617 lines; `MpvOptionType` with choice/range validation via `getOptionValue`/`setOptionValue`, `mpv.dart:583-618`).
- `defaultHwdecFor` / `defaultHwdecForBackend` (`player/hwdec_defaults.dart`) — per-platform zero-copy-first hwdec lists (ADR 0006).
- `MpvResumeOptions` (`player/resume_options.dart`) — typed libmpv resume-playback position memory settings.

From `packages/mpv_kit_video/lib/mpv_kit_video.dart`: `MpvVideo`, `MpvVideoController`, `MpvVideoRenderer`, `MpvVideoBackend`, `MpvVideoEvent`/`MpvVideoEventKind`, plus the full `mpv_kit` re-export.

## Layers

**Application layer** (`example/lib/`):
- Purpose: demo + manual exploration surface. `main.dart` builds `Player(options:)` + `MpvVideoController.create(player)` and shows `MpvVideo`; `debug_panel.dart` and the `debug_*_sections.dart` files expose raw events, properties, commands, options, and stream sources; `resize_lab.dart` exercises resize paths.
- Depends on: `mpv_kit_video` (which re-exports `mpv_kit`).

**API layer** (`packages/mpv_kit/lib/src/player/`, `packages/mpv_kit_video/lib/src/`):
- Purpose: typed, Flutter-consumable abstractions. `Player` translates state into observed properties; `MpvVideo`/`MpvVideoController` own texture lifecycle.
- Depends on: core + FFI layers.

**Core/FFI layer** (`packages/mpv_kit/lib/src/core/`, `ffi/`):
- Purpose: exact client-API semantics with memory-ownership discipline (`free`/`freeNodeContents`), event decode, isolate-safe drain.
- Depends on: `dart:ffi`, the loaded libmpv.

**Native render glue** (`packages/mpv_kit_video/src/` + per-platform dirs):
- Purpose: render thread, shared-image ring, GPU interop, texture registration. Platform-independent `VideoRenderer` + `VulkanBackend` are compiled into each platform plugin (macOS pulls them in via `#include`, `macos/Classes/shared_sources.cpp`).
- Depends on: mpv render API via `MpvApi` function pointers; Vulkan (volk, `third_party/volk/`), D3D11, GL (epoxy), Metal.

**Native assets layer** (`packages/mpv_kit_libs/`):
- Purpose: supply the libmpv binary at build time; nothing at runtime.
- Depends on: GitHub release infrastructure, Dart build hooks.

**Vendored upstream** (`native/mpv/`): upstream mpv source, not analyzed as project code. Project integration points are `native/patches/` (0001 Vulkan render backend, 0002 hwdec vulkan device extensions, 0003 persistent shader cache, 0004 gpu-next renderer reporting, 0006 asynchronous stream bridge, 0007 audio device-enumeration fixes, 0008 vendor integration, 0012 DRM build; rebase policy in `native/patches/UPSTREAM.md`) and the vendored headers `packages/mpv_kit_video/src/include/mpv/{client.h,render.h,render_gl.h,render_vk.h,render_d3d11.h}`.

## Data Flow

### Primary path: open a file and show frames

1. App: `Player(options:)` -> `Mpv.create` -> libmpv loaded, initialized with `vo=libmpv` and the 4K/8K option package (`player.dart:110-163`).
2. App: `MpvVideoController.create(player)` -> method channel -> plugin builds `MpvApi` from symbol addresses, `VideoRenderer::Start` tries backend candidates, creates the render context, starts the render thread, registers the Flutter texture (`windows/mpv_kit_video_plugin.cpp:289-366`).
3. App: `player.open(url)` -> `Mpv.commandAsync(['loadfile', ...])` -> `mpv_command_node_async` (`player.dart:715-741`); completion arrives as a `CommandReplyEvent` in the drain.
4. mpv decodes; `OnMpvUpdate` signals the render thread; `RenderOnce` renders into a shared ring image and publishes `front_`; `Interop::FrameReady` marks the texture; Flutter's raster thread calls `Describe`/populate -> `AcquireFront` -> compositor samples the shared GPU image zero-copy (`windows/mpv_kit_video_plugin.cpp:436-504`; `video_renderer.cc:502-571`).
5. `time-pos` property changes stream to `Player.position` (throttled) and drive the UI.

### Resize flow

1. Layout change -> `MpvVideo._requestSize` (debounced 80 ms) -> `MpvVideoController.setSize` -> `VideoRenderer::SetSize` sets `resize_pending_` (`video_renderer.cc:460-470`).
2. Render thread retires the old ring (front survives as `retired_front_`), allocates the new ring timed into `AllocStats`, keeps the last frame on screen until the first new-size frame exists (`video_renderer.cc:741-805`).
3. Dart receives a `resize` event with the `WxH` message.

### Custom `protocol://` playback

1. App registers an `MpvStreamSource` (`mpv.dart:627-635`).
2. mpv demuxer thread calls the bridge stub -> request posted to the Dart isolate -> the Dart future blocks the native thread until answered -> bytes returned (`stream_bridge.dart:1-8`).

**State management:** all playback state lives in mpv itself; Dart holds no authoritative copy — every `MpvState` is a projection of an observed property, refreshed wholesale after queue overflow.

## Key Abstractions

- **`MpvApi` function-pointer table** — the seam that lets native code call a libmpv it never linked (`packages/mpv_kit_video/src/mpv_api.h`).
- **`Interop` / `VulkanInterop`** — per-platform zero-copy sharing contract (`video_renderer.h:59-102`; `vulkan_backend.h:28-62`): loader override (MoltenVK), extensions, device acceptance, image creation, DRM render node (Linux VA-API path).
- **`RenderBackend`** — per-API device + ring allocation with the documented deferred-release contract (`render_backend.h:76-100`).
- **Ring + quarantine + retirement** — bounded shared-image pool (front + queued + in_use + quarantine + free) with retired-generation survivors for no-black-flash resizes (`video_renderer.h:263-303`).
- **Sealed event hierarchy** — exhaustive `switch` over events is compiler-checked (`events.dart:13`).
- **`MpvState<T>`** — uniform observed-property projection (`player/player.dart:22-45`).
- **Build-hook code assets** — the Dart-native way to ship native binaries without per-platform packaging (`hook/build.dart`).

## Entry Points

- **Dart API consumers:** `packages/mpv_kit/lib/mpv_kit.dart` (barrel) and `packages/mpv_kit_video/lib/mpv_kit_video.dart` (app-facing barrel).
- **Flutter plugin registration:** `pluginClass: MpvKitVideoPluginCApi` (windows) / `MpvKitVideoPlugin` (linux, macos) in `packages/mpv_kit_video/pubspec.yaml:30-38`; registrars at `windows/mpv_kit_video_plugin.cpp:517-522`, `linux/mpv_kit_video_plugin.cc`, `macos/Classes/MpvKitVideoPlugin.mm`.
- **Build hook:** `packages/mpv_kit_libs/hook/build.dart` (runs during `flutter build`/`run` via Dart build hooks).
- **Generators/tooling:** `tools/gen_catalog.dart` and `tools/gen_options.dart` regenerate `packages/mpv_kit/lib/src/generated/*` from `native/mpv/DOCS/man`; `tools/pin_bundles.dart` refreshes `bundles.dart` pins from a release's SHA256SUMS; `tools/check_consistency.dart`, `tools/check_deps.dart`, `tools/backend_matrix.sh` guard consistency.

## Architectural Constraints

- **Threading:** three thread domains must not mix: (a) the Dart isolate (all `Mpv` calls; the event drain), (b) mpv's native threads (wakeup callback, demuxer-thread stream bridge, render update callback), (c) the render thread (all `mpv_render_*` calls — asserted in debug builds by `AssertRenderThread`, `video_renderer.cc:603-605`) plus Flutter's raster/platform threads at the texture boundary. Every crossing is an explicit marshal point (`OnMpvUpdate`, `PostEvent`, `NativeCallable.listener`).
- **libmpv invariants:** the render context must be freed before the core (enforced by `Player.addDisposeHook` ordering, `video_controller.dart:129-132` and the dispose method comment in `windows/mpv_kit_video_plugin.cpp:272-285`); `mpv_terminate_destroy` blocks until all clients are destroyed (recursive child dispose, `mpv.dart:147-152, 257-302`); event pointers are valid only until the next `wait_event` (deep copy in decode).
- **Process-wide singletons:** one libmpv mapping (`MpvLibrary._bindings`, never unloaded); one method channel + one plugin instance with per-texture `Instance` state (`windows/mpv_kit_video_plugin.cpp:88-133`).
- **Public API freeze:** `MpvVideoBackend` is frozen at `{vulkan, software}` (ADR 0004, `docs/adr/0004-render-backend-reporting.md`); the real graphics API appears only as the first token of `MpvVideoController.reason`, parsed conservatively with exact string matching (`backend_api.dart:10-21`).
- **Workspace resolution:** all packages share the root lockfile (`resolution: workspace` in each `pubspec.yaml`).

## Anti-Patterns (guardrails encoded in the code)

### Falling back to a second libmpv copy
**What happens:** a failing explicit library path silently falls through to system defaults.
**Why it's wrong:** the process would run a libmpv different from the one requested (the "wrong-DLL incident class").
**Do this instead:** strict single-candidate resolution with `MpvLibraryNotFound` carrying loader reasons (`library.dart:100-140`).

### Calling the render API off the render thread
**What happens:** `mpv_render_*` invoked from the platform, raster, or Dart thread.
**Why it's wrong:** violates render.h's threading contract; GL contexts are only current on the render thread.
**Do this instead:** all context calls inside `RenderLoop`/`RenderOnce`; cross-thread work only via flag-and-notify (`SetSize`/`SetIccProfile`, `video_renderer.cc:460-480`).

### Trusting the method-channel response shape
**What happens:** casting `textureId`/`backend` from a newer or broken plugin.
**Why it's wrong:** a `TypeError` or a silent downgrade to software.
**Do this instead:** explicit type/wire-name validation raising `PlatformException('render_init')` (`video_controller.dart:198-214`, STAB-04).

### Keeping a `NativeCallable` alive past handle destruction
**What happens:** the wakeup callback firing after `mpv_terminate_destroy`.
**Why it's wrong:** use-after-free on the handle.
**Do this instead:** exact dispose sequencing in `Mpv.dispose` (`mpv.dart:257-302`): null the callback while the handle lives, close the `NativeCallable` after the core is gone.

## Error Handling

**Strategy:** mpv error codes become typed exceptions at the FFI edge; async surfaces report through streams, not throws.

- `Mpv._check` converts any negative return into `MpvException(code, mpv_error_string, operation:)` (`mpv.dart:898-900`).
- Post-dispose calls raise catchable `StateError` via `_ensureAlive` before any FFI entry (`mpv.dart:732-735`) — no use-after-free from late timers or widget callbacks.
- Abandoned async futures are `.ignore()`d before completing with an error, avoiding unhandled async errors (`mpv.dart:290, 387, 887`).
- `Player.errors` (`MpvPlaybackError`) surfaces playback and stream-source failures with the original exception identity (`player.dart:694`; `mpv.dart:157-164`).
- Native render failures degrade instead of crash: backoff -> skip frames -> software fallback -> terminal `device_lost` event (`video_renderer.cc:695-725`).

## Cross-Cutting Concerns

- **Logging:** `dart:developer` log at level 900 (WARNING) for Dart-side diagnostics (`mpv.dart:93, 715, 828`); native `LogLine` -> `OutputDebugStringA` + stderr on Windows (`windows/mpv_kit_video_plugin.cpp:56-59`); mpv's own log stream via `Mpv.requestLogMessages` + `LogMessageEvent`.
- **Diagnostics/probes:** rolling render-wait and compositor-pickup probes (`video_renderer.h:229-256`; `windows/mpv_kit_video_plugin.cpp:63-133`), diagnostic `stats` method, `AllocStats` for ring-reallocation cost; `tools/bench_decode.dart`, `tools/macos_dyld_images.dart`, `tools/d3d11_probe`.
- **Security:** secure-by-default mpv options disable script execution and user-config loading (`Mpv.secureDefaultOptions`, `mpv.dart:111-118`); bundles verified by sha256 + per-file manifest.
- **Testing:** 17 test files in `packages/mpv_kit/test/` (event pump, lifecycle, failure injection, API freeze/surface, format matrix, resume persistence) run against the real library (`dart_test.yaml` present); video-package tests mock the channel (`packages/mpv_kit_video/test/`).

## Architecture Insights

1. **The libmpv linkage is deliberately indirect everywhere.** No build artifact links libmpv: Dart loads it once (`library.dart`), and the render plugin receives raw symbol *addresses* over the method channel (`video_controller.dart:185-190` -> `mpv_api.h`). This guarantees exactly one libmpv copy per process across three independently versioned packages and lets the plugin work with any libmpv carrying the required render symbols — but the plugin's ABI compatibility is checked only at runtime (`MpvApi::Load` fails on any missing symbol), and the 9-symbol list must be kept in sync by hand on both sides (`mpv_api.h:29-30`).
2. **Zero-copy rendering is a layered fallback chain, not a single path.** `auto` = vulkan/gpu-next -> vulkan/gpu -> native platform API (d3d11/opengl/metal via `Interop::BackendCandidates`) -> software/sw. The public enum is frozen at `{vulkan, software}` (ADR 0004) with the real API encoded in the `reason` string grammar — a compatibility contract the Dart side parses with exact matching, treating anything else as a protocol break.
3. **The event system is budgeted, not unbounded.** The drain caps at 256 events / 2 ms per wakeup and continues from a zero-duration timer so isolate starvation cannot happen during log floods (`mpv.dart:172-177, 756-778`) — while still always draining to `MPV_EVENT_NONE`, because mpv only clears its `need_wakeup` flag when the queue empties. Queue overflow is recovered by a full state re-read rather than event replay.
4. **Rendering state ownership is unusually disciplined.** Every shared image passes through explicit states (free -> rendering -> front -> queued -> in_use -> quarantine -> retired), retirement survivors preserve the last frame across resizes (no black flash), and reallocation cost is timed (`AllocStats`) — the recent "time-ring reallocation" work. Any new backend must implement the deferred-release contract (`render_backend.h:76-100`) or the compositor can sample freed memory.
5. **The Windows DLL dependency closure is solved in Dart, not the loader.** Because Dart's `DynamicLibrary.open` omits `LOAD_WITH_ALTERED_SEARCH_PATH`, `_prependWindowsSearchPath` mutates the process `PATH` via `kernel32!SetEnvironmentVariableW` so the bundle's FFmpeg DLLs resolve (`library.dart:164-186`).
6. **The hwdec defaults encode real hardware fallback economics.** The ordered lists (`hwdec_defaults.dart:29-43`) put zero-copy Vulkan Video first on Windows, a `-copy` entry second for old GPUs where interop fails (documented ~370 MB/s copy cost at 4K30 vs software decode), and prune the `vulkan` probe at runtime when the d3d11 backend wins (`video_controller.dart:234-242`). The `ffv1` exclusion is pinned to upstream mpv #18255 (Vulkan FFV1 SPIR-V device loss).
7. **`engine_repo_embedder.cc` is a dead artifact.** The repo-root file contains only the 14 bytes `404: Not Found` — a failed download committed as-is; it provides no engine embedding.
8. **mpv option semantics drift is absorbed in one table.** `_optionValueCompat` (`mpv.dart:130-132`) plus `ignoredOptionsForTesting`/`compatOptionFallbacks` keep one Dart source working against 0.41/0.42 binaries, trading silent tolerance for explicitly recorded fallbacks.

## Research Priority Gaps

1. **No Android/iOS story.** `MpvVideoController` and plugin classes cover windows/linux/macos only (`pubspec.yaml:30-38`); `bundleTarget` returns null for mobile OSes (`bundle.dart:24-32`), and `defaultHwdecFor` falls to `auto-safe` on unknown platforms. `src/drm_render_node.h` and patch `native/patches/0012-drm-build-against-libdrm-2.4.113.patch` hint at Android/Linux DRM prep, but no mobile texture path exists for Flutter's compositor.
2. **Symbol-list sync between Dart and native is manual.** `MpvVideoController._symbols` order must match `MpvApi::Load` slots (`mpv_api.h:29-30`); the only check is the runtime count. A shared generation step (like `tools/gen_catalog.dart` does for the catalog) would remove the drift risk.
3. **Bundle pin vs. source version alignment.** `bundles.dart:9-16` documents the v0.1.5 rebase onto mpv master (`v0.42.0-228-g35efcf53d`, client API 2.7) with `MPV_RENDER_PARAM_ACTIVE_RENDERER` replacing `MPV_RENDER_PARAM_VULKAN_RENDERER`, while `bindings.dart` and the pubspec descriptions still describe client API 2.6 / mpv 0.42 — the version gate (`MpvLibrary.requiredMajor = 2`, major-only) tolerates the mismatch but the documents diverge; an audit pass is warranted.
4. **Render-wait probe conclusions are pending.** `video_renderer.h:229-245` states the wait statistics decide "whether the second (post-render) wait is worth replacing with a keyed-mutex handoff" — the decision is not recorded in `docs/adr/`; the probe data (`probe_wait_*`, `probe_render_ms_`) needs collection and an ADR.
5. **`video-sync=display-*` remains unusable by design.** `player.dart:82-87` documents that display-sync modes backlog frames because the render bridge cannot report vsync phase ("future item"); `display-fps-override` is set, phase reporting is not. This is the main known gap between mpv's own windowed output and the texture path.
6. **Native backend coverage outside Windows.** Candidate-chain, retirement, and quarantine logic is exercised for Windows (golden `*_retire_twice` cases referenced in `video_renderer.cc:766-771`), but `linux/gl_interop.cc`, `macos/Classes/metal_interop.mm`, and the VA-API DRM node path (`vulkan_backend.h:50-61`, noted "real hardware unverified") lack equivalent machine coverage.
7. **The example integration harness is not visibly wired into CI.** `example/integration_test/`, `tools/backend_matrix.sh`, and `tools/check_matrix.py` exist, but no root-level CI config was found that runs them per commit.

---

*Architecture analysis: 2026-11-29*
