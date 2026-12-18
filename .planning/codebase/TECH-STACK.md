# Technology Stack

**Analysis Date:** 2026-11-29

mpv_kit is a Flutter plugin monorepo that embeds libmpv (the mpv player's client
API) for desktop video playback. A pure-Dart FFI package talks to libmpv, a
Flutter plugin package renders frames into Flutter textures through per-platform
graphics interop, and a "libs" package ships prebuilt libmpv binaries through the
Dart & Swift-style native-assets **build hook** mechanism. The upstream mpv
source is vendored at `native/mpv` (excluded from the analysis below, except
where project code integrates with it).

## 1. Languages and Proportions

Measured from `git ls-files`, excluding the vendored upstream tree `native/mpv/`
(400 `.c` + 283 `.h` files), the planning notes under `.planning/`, and the
vendored Vulkan headers/loader under `packages/mpv_kit_video/third_party/`.

| Language | Lines | Files | Share | Where it lives |
|---|---:|---:|---:|---|
| Dart | 34,757 | 82 | ~58% | `packages/mpv_kit/lib/**`, `packages/mpv_kit_video/lib/**`, `packages/mpv_kit_libs/lib/**`, `example/lib/**`, `tools/*.dart`, `packages/*/test/**` |
| C++ (`.cc` + `.cpp` + `.mm`) | 13,590 | 34 | ~23% | `packages/mpv_kit_video/src/*.cc` (shared renderer), `windows/*.cpp`, `linux/*.cc`, `macos/Classes/*.mm`, `native/tests/*.cc` |
| C headers (`.h`) | 5,955 | 26 | ~10% | `packages/mpv_kit_video/src/*.h`, `src/include/mpv/*.h` (vendored upstream mpv API headers), `native/tests/renderer_harness.h` |
| C (`.c`) | 2,300 | 5 | ~4% | `native/tests/render_*_smoke.c`, `native/tests/stream_bridge_test.c` |
| Shell | 1,949 | 12 | ~3% | `native/build/{build,deps,ffmpeg,package}.sh`, `tools/*.sh` |
| Python | 896 | 4 | ~2% | `tools/check_matrix.py`, `tools/check_route_probe.py`, `tools/rea_abi_audit/pe_audit.py` |
| Swift/ObjC (`.swift`) | 58 | 4 | <1% | macOS/iOS stub plugin classes |

Reading: this is a **Dart-first** project; the native C++ is concentrated in one
place — the cross-platform renderer in `packages/mpv_kit_video/src/` that
platform backends (`windows/`, `linux/`, `macos/`) subclass — plus the native
test harness. Repo-wide totals (1881 tracked files) are dominated by the vendored
mpv source tree (`native/mpv/`, ~1300 files) and `.planning/` documents; neither
is project-authored code.

Untracked local directories: `bt/` (a local Windows DLL closure of libmpv for
manual runs) and `build/` (Flutter/native-assets build output) are git-ignored.
The tracked root file `engine_repo_embedder.cc` is a 14-byte file containing only
`404: Not Found` — leftover junk from a failed download, not code.

## 2. Frameworks, SDKs and Package Versions

### 2.1 Workspace layout (Dart workspaces, not melos)

- Root `pubspec.yaml:7-11` declares a native **Dart workspace** (`workspace:` key)
  covering `packages/mpv_kit`, `packages/mpv_kit_libs`, `packages/mpv_kit_video`,
  and `example`, with a single resolved `pubspec.lock` at the repo root.
  **No melos** (no `melos.yaml`, no melos dependency).
- Root SDK constraint: `sdk: ^3.10.0` (`pubspec.yaml:5`), but the lockfile was
  resolved with newer tooling: `sdks: dart ">=3.14.0 <4.0.0"`, `flutter ">=3.47.0"`
  (`pubspec.lock`, `sdks:` section at end of file). `example/pubspec.yaml:23`
  itself pins `sdk: ^3.14.0`.
- CI pins **Flutter 3.50.0** (`env.FLUTTER_VERSION` in
  `.github/workflows/flutter-plugin.yml:17` and `.github/workflows/macos-route.yml:19`).
- `packages/mpv_kit_video/pubspec.yaml:15` requires `flutter: ">=3.38.0"` with a
  comment that mpv_kit_libs' build hook needs Dart 3.10 / Flutter 3.38.

### 2.2 Package versions (workspace packages)

| Package | Version | Role | File |
|---|---|---|---|
| `mpv_kit` | 0.1.7 | Pure-Dart FFI bindings + high-level `Mpv`/`Player` | `packages/mpv_kit/pubspec.yaml:6` |
| `mpv_kit_video` | 0.1.7 | Flutter plugin: zero-copy texture rendering (D3D11/GL/IOSurface) | `packages/mpv_kit_video/pubspec.yaml:6` |
| `mpv_kit_libs` | 0.1.7 | Prebuilt GPL-3.0+ libmpv delivered via Dart build hook | `packages/mpv_kit_libs/pubspec.yaml:6` |
| `mpv_kit_example` | 1.0.0+1 | Demo app incl. debug panel (`example/lib/debug_*.dart`) | `example/pubspec.yaml:20` |

### 2.3 Direct Dart dependencies (resolved versions from `pubspec.lock`)

**`mpv_kit`** (`packages/mpv_kit/pubspec.yaml:15-21`):

| Package | Constraint | Resolved | Role |
|---|---|---|---|
| `ffi` | ^2.2.0 | 2.2.0 | FFI allocation helpers (`calloc`/`malloc`), struct support |
| `meta` | ^1.19.0 | 1.19.0 | Annotations |
| `lints` (dev) | ^6.1.0 | 6.1.0 | Dart core lint set |
| `test` (dev) | ^1.32.0 | 1.32.0 | Dart test runner |

**`mpv_kit_libs`** (`packages/mpv_kit_libs/pubspec.yaml:16-18`):

| Package | Constraint | Resolved | Role |
|---|---|---|---|
| `hooks` | ^2.2.0 | 2.2.0 | Native-assets **build hook** protocol (`hook/build.dart`) |
| `code_assets` | ^2.2.0 | 2.2.0 | `CodeAsset` / `DynamicLoadingBundled` model for emitting bundled dynamic libraries |
| `crypto` | ^3.0.8 | 3.0.8 | sha256 verification of downloaded libmpv bundles |

(`native_toolchain_c` 0.19.6 appears transitively via the hooks tooling.)

**`mpv_kit_video`** (`packages/mpv_kit_video/pubspec.yaml:17-28`): depends on
`mpv_kit ^0.1.2`, `mpv_kit_libs ^0.1.2`, `flutter` sdk, dev `flutter_lints ^6.0.0`
(resolved 6.0.0). No method channels — the plugin surface is a Dart `@Native`-style
external-asset API plus the Flutter `Texture` widget.

**`example`** (`example/pubspec.yaml:31-49`):

| Package | Constraint | Resolved | Role |
|---|---|---|---|
| `material_ui` | ^1.11.0 | 1.11.0 | Material widget set for the demo UI |
| `mpv_kit_video` | ^0.1.6 | 0.1.7 (path via workspace) | The only "player" dependency — re-exports `mpv_kit` and pulls `mpv_kit_libs` |
| `desktop_drop` | ^0.8.4 | 0.8.4 | Drag-and-drop video onto the window |
| `cross_file` | ^0.3.5+5 | 0.3.5+5 | `XFile` type used with drop/file picking |
| `file_picker` | ^13.3.3 | 13.3.3 | File open dialog (pulls `dbus`, `objective_c` 9.6.4, `jni` 1.1.2 transitively) |
| `path` | ^1.9.1 | 1.9.1 | Path manipulation |
| `shared_preferences` | ^2.5.6 | 2.5.6 | Persisting debug-panel settings |
| `nativeapi` | ^0.6.2 | 0.6.2 | Frameless window / HWND lookup for the "resize lab" (`example/pubspec.yaml:46-49`) |
| `ffi` | ^2.2.0 | 2.2.0 | Used directly by the example's native probes |
| `integration_test` (dev) | sdk | — | Real-machine benchmarks (`PERF-02/03`), `example/pubspec.yaml:51-56` |

### 2.4 Test/dev tooling

- Dart: `test` 1.32.0 + custom tags (`packages/mpv_kit/dart_test.yaml` —
  `format`, `failure-injection`, `lifecycle` tags; the `lifecycle` RSS-soak suite
  is skip-by-default and run explicitly).
- Coverage output directories exist per package (`packages/*/coverage/`).
- Native tests: **meson** harness at `native/tests/meson.build` with
  `c_std=c11`, `cpp_std=c++17`, `warning_level=3`, `werror=true`
  (`native/tests/meson.build:2-4`), linking the vendored-built libmpv via
  `dependency('mpv', version: '>= 2.5')`.

## 3. Native Toolchain: How libmpv Is Built and Delivered

### 3.1 Build pipeline (`native/build/`)

All native dependencies are built **from pinned, sha256-verified source
tarballs** — nothing comes from a package manager — which is what makes the
release bundles portable (`native/build/deps.sh:2-13`,
`.github/workflows/release.yml:2-14`):

| Script | Purpose |
|---|---|
| `native/build/deps.sh` | Builds libmpv's dependency closure into `PREFIX` from pinned tarballs: libplacebo v7.387.0, dav1d 1.5.4, libass 0.17.5, curl 8.23.0, mbedtls 3.6.7, nghttp2 1.70.0, freetype 2.14.3, fribidi 1.0.17, harfbuzz 14.6.0, uchardet 0.0.8, lcms2 2.19.1, spirv-cross/spirv-headers/spirv-tools v2026.4, fast_float v8.3.2, plus the GPL disc stack (libbluray 1.5.1, libdvdnav 7.0.0, libdvdread 7.1.1, libdvdcss 1.6.0, libcdio 2.3.0, libaacs 0.11.1, libbdplus 0.2.0, libudfread 1.2.0), libxml2 2.15.4, libgcrypt 1.12.4, libgpg-error 1.61, vulkan-headers |
| `native/build/ffmpeg.sh` | LGPL FFmpeg **8.1.3** (`FFMPEG_VERSION=8.1.3`, `native/build/ffmpeg.sh:10`) |
| `native/build/build.sh` | Builds the patched vendored mpv with an explicit feature set per OS (e.g. Linux: PulseAudio/ALSA/VA-API-DRM, GL+EGL+plain-gl, no X11/Wayland; macOS: no GL, Vulkan via MoltenVK, CoreAudio, VideoToolbox, deployment target 12.0; Windows/MSYS2 CLANG64: wasapi + D3D11 + shaderc + SPIRV-Cross, no GL/EGL/ANGLE) — `native/build/build.sh:26-70` |
| `native/build/package.sh` | Collects libmpv + every non-system library into `OUTDIR` (`lib/`, `include/`, licenses, `MANIFEST.txt`), makes it relocatable, and enforces the GPL/LGPL license contract via `MPV_KIT_FLAVOR=gpl|lgpl` (`native/build/package.sh:1-46`) |

The mpv source itself is vendored at `native/mpv` at version
`v0.42.0-228-g35efcf53d` (`native/mpv/MPV_VERSION`) — a master snapshot on the
0.43.0-dev base — and carries the project's patch series in
`native/patches/0001..0012` (Vulkan render backend, hwdec extension passing,
persistent shader cache, gpu-next renderer report, **asynchronous stream bridge**
(patch 0006, which adds `native/mpv/include/mpv/stream_bridge.h`), audio device
enumeration fixes, vendor integration fixes, DRM build fix; `native/patches/UPSTREAM.md`
documents the rebase).

### 3.2 Release binaries and targets (`.github/workflows/release.yml`)

| Target | Runner | Baseline |
|---|---|---|
| `linux-x64` | `ubuntu-24.04` in `ubuntu:22.04` container | glibc 2.35 (`release.yml:45-51`) |
| `linux-arm64` | `ubuntu-24.04-arm` in same container | glibc 2.35 |
| `macos-arm64` | `macos-15` | macOS 12 deployment target |
| `macos-x64` | `macos-15-intel` | macOS 12 |
| `windows-x64` | `windows-2025` | Windows 10+ (UCRT) (`release.yml:269-280`) |
| `windows-arm64` | `windows-11-arm` | Windows 10+ (UCRT) |

Each bundle is audited (`nm`/`objdump` ABI dump, `tools/bundle_report.sh`,
license checks), smoke-tested with the build prefix hidden
(`native/tests/render_vk_smoke` / `render_gl_smoke`), Dart-tested against the
packaged copy, and uploaded as `libmpv-<target>.tar.gz` to a GitHub Release on
`v*` tags (`release.yml:374`).

### 3.3 Delivery to apps: the "hook bundle" (`packages/mpv_kit_libs`)

- `packages/mpv_kit_libs/hook/build.dart` is a native-assets **build hook**:
  when `buildCodeAssets` is enabled it resolves libmpv for the target
  OS/architecture and emits one `CodeAsset` with `DynamicLoadingBundled`
  per shared library in the bundle (`hook/build.dart:22-33`).
- Resolution order (`hook/build.dart:41-72`):
  1. user define `libmpv_bundle` (local tarball or directory, `MANIFEST.txt`
     verified when present);
  2. the **pinned** GitHub release asset (`lib/src/bundles.dart`), verified by
     sha256 and per-file MANIFEST;
  3. otherwise no asset is emitted and `mpv_kit` falls back to the
     `MPV_KIT_LIBMPV_PATH` env var or a system libmpv.
- Pins live in `packages/mpv_kit_libs/lib/src/bundles.dart:16-33`:
  `bundleTag = 'v0.1.5'` with sha256 for all six targets
  (`linux-{x64,arm64}`, `macos-{x64,arm64}`, `windows-{x64,arm64}`);
  regenerated with `dart run tools/pin_bundles.dart <tag>`.
- Runtime loading order is documented in
  `packages/mpv_kit/lib/src/ffi/library.dart:33-51`: explicit `open(path)` →
  non-empty `MPV_KIT_LIBMPV_PATH` → platform default names (OS loader resolves
  the bundled copy first). An explicitly named library never silently falls back.

### 3.4 Native verification CI

`.github/workflows/native-verify.yml` runs the meson harness (`native/tests/`,
Vulkan/GL/D3D11 smoke tests, renderer golden tests, stream-bridge tests) and the
forced-backend texture probe matrix (`tools/backend_matrix.sh`: Linux
opengl/vulkan/software, Windows d3d11/software with vulkan asserted unavailable
on hosted runners, macOS vulkan/software) on `ubuntu-24.04(-arm)`,
`windows-2025`, `windows-11-arm`, `macos-15`, `macos-15-intel`.

## 4. FFI Code Generation

**There is no ffigen.** The only mention is the negative statement in
`.claude/CLAUDE.md:50`: bindings are "hand-written, 54 exported symbols,
not ffigen-generated". Two different generation mechanisms exist instead:

1. **Hand-audited raw bindings** — `packages/mpv_kit/lib/src/ffi/bindings.dart`
   declares every exported libmpv symbol 1:1 with the C headers
   (`packages/mpv_kit_video/src/include/mpv/{client.h,render.h,render_gl.h,render_vk.h,render_d3d11.h}`,
   mirroring `native/mpv/include/mpv/`). Correctness is enforced by
   `tools/rea_abi_audit/` (`expected_symbols.txt` + `pe_audit.py`), which
   verifies the shipped binary exports exactly the declared 54-symbol set, plus
   link-time checks in `native/tests/`.
2. **Documentation-driven Dart codegen** — `packages/mpv_kit/lib/src/generated/`
   holds four `GENERATED` files:
   - `catalog.dart` (+ `catalog_types.dart`) from
     `dart run tools/gen_catalog.dart`, parsed out of the vendored mpv
     documentation `native/mpv/DOCS/man/{input.rst,options.rst}`
     (`tools/gen_catalog.dart:1-6`);
   - `options.dart` (+ `option_types.dart`) from
     `dart run tools/gen_options.dart`, which reads the **live libmpv option
     table** through `options` / `option-info/<name>` properties at runtime, so
     types/choices/ranges/defaults match the shipped library exactly
     (`tools/gen_options.dart:1-9`).

Regeneration is a manual step after a vendor advance; both tools write into
`packages/mpv_kit/lib/src/generated/`.

## 5. Platform Support Matrix

`mpv_kit` itself is pure Dart and loads whatever libmpv the OS provides; the
platform declarations live in `mpv_kit_video` and the bundle pins in
`mpv_kit_libs`.

| Platform | Dart API (`mpv_kit`) | Rendering (`mpv_kit_video`) | Prebuilt libmpv (`mpv_kit_libs`) | Example runner |
|---|---|---|---|---|
| Windows x64 | yes | D3D11 shared texture (default), software fallback; Vulkan asserted unavailable on hosted runners | pinned `windows-x64` | yes (`example/windows/`) |
| Windows arm64 | yes | same | pinned `windows-arm64` | (CI: `windows-11-arm` build) |
| Linux x64/arm64 | yes | OpenGL (EGL, dmabuf interop), Vulkan, software | pinned `linux-x64` / `linux-arm64` | yes (`example/linux/`) |
| macOS x64/arm64 | yes | Vulkan via MoltenVK into IOSurface-backed `CVPixelBuffer` sampled by Flutter Metal; software fallback | pinned `macos-x64` / `macos-arm64` (macOS 12+) | yes (`example/macos/`) |
| Android / iOS / Web | **not supported** — no `android/`, `ios/`, or `web/` platform dirs exist anywhere in `packages/` or `example/` (verified by directory scan); `mpv_kit_video/pubspec.yaml:31-38` declares only `windows`, `linux`, `macos` plugin classes | — | — | — |

Render backend sources: shared renderer `packages/mpv_kit_video/src/video_renderer.cc`
+ `vulkan_backend.cc`; per-platform `windows/d3d11_backend.cpp`,
`linux/opengl_backend.cc` + `gl_interop.cc`, `macos/Classes/metal_interop.mm`.
The authoritative per-platform backend cell table is
`tools/backend_matrix.sh:15-19`.

## 6. Key Third-Party Dependencies (Native, Vendored)

- **Vulkan loader + headers** — vendored verbatim at
  `packages/mpv_kit_video/third_party/{vulkan-headers,volk}`, tag
  `vulkan-sdk-1.4.363.0`, sha256-pinned in `third_party/README.md`; volk is built
  as a static lib by every platform CMake/Podspec
  (`packages/mpv_kit_video/windows/CMakeLists.txt:13-22`). The Vulkan *loader*
  is loaded at runtime, so machines without Vulkan fall back to software.
- **mpv upstream source** — vendored at `native/mpv` (version
  `v0.42.0-228-g35efcf53d`); project code integrates with it via the vendored
  API headers (`packages/mpv_kit_video/src/include/mpv/`), the DOCS/man .rst
  files consumed by `tools/gen_catalog.dart`, the patch series in
  `native/patches/`, and `native/build/build.sh` meson flags.
- **MoltenVK / D3D11 / EGL** — not vendored; provided by the host (macOS Metal +
  MoltenVK implied by `VK_USE_PLATFORM_METAL_EXT` in
  `packages/mpv_kit_video/macos/mpv_kit_video.podspec:33`; Windows links
  `d3d11 dxgi` at `windows/CMakeLists.txt:59`; Linux links system EGL and
  treats libEGL as a package.sh "system-allowlist" host library).

### Build toolchain summary

| Tool | Version / notes | Evidence |
|---|---|---|
| Flutter | 3.50.0 on CI, >=3.47.0 per lock | `.github/workflows/flutter-plugin.yml:17`, `pubspec.lock` sdks |
| Dart | >=3.14.0 <4.0.0 (lock), workspace requires >=3.10 | `pubspec.lock` sdks, `pubspec.yaml:5` |
| CMake | >= 3.14 (Windows/Linux plugins) | `packages/mpv_kit_video/windows/CMakeLists.txt:1` |
| C++ standard | C++17 everywhere (plugin + native tests + podspec) | `windows/CMakeLists.txt:40`, `native/tests/meson.build:3`, `mpv_kit_video.podspec` |
| C standard | C11 for native tests | `native/tests/meson.build:2` |
| MSVC flag | `/utf-8` forced (CJK code-page safety) | `windows/CMakeLists.txt:44-46` |
| macOS | deployment target 12.0, CocoaPods path pod | `mpv_kit_video.podspec` (`s.platform = :osx, '12.0'`) |
| meson + ninja + nasm | used by native/build for deps/FFmpeg/mpv | `native/build/deps.sh:13` |
| MSYS2 CLANG64/CLANGARM64 | Windows native builds (no MSVC for libmpv) | `native/build/deps.sh:14` |
| patchelf / install_name_tool | bundle relocation | `release.yml` apt list, `deps.sh:41-44` |
| GitHub Actions | 4 workflows: `release.yml`, `native-verify.yml`, `flutter-plugin.yml`, `macos-route.yml` | `.github/workflows/` |

## Research Priority Gaps

Things this analysis could not fully determine:

1. **Client-API version discrepancy** — `packages/mpv_kit/pubspec.yaml:3` and
   `packages/mpv_kit/lib/mpv_kit.dart:1` document libmpv 0.42 / client API **2.6**,
   while the pinned bundle `v0.1.5` comment in
   `packages/mpv_kit_libs/lib/src/bundles.dart:11-15` says the snapshot
   (`v0.42.0-228-g35efcf53d`) has client API **2.7**. Which API level the
   hand-written bindings actually target (and whether 2.7 additions are
   intentionally omitted) needs a header-level diff against
   `native/mpv/include/mpv/client.h`.
2. **Windows ARM64 `shaderc`/`SPIRV-Cross` availability** —
   `native/build/build.sh` enables shaderc+spirv-cross for MSYS2 builds, but the
   release workflow's `windows-11-arm` leg (CLANGARM64) could not be traced to
   confirm both are built for arm64; `deps.sh` fetch lines are multi-line and
   version pairing for `vulkan-headers`/`spirv-*` was partially inferred.
3. **Exact Flutter version for local dev** — lock says >=3.47.0, CI uses 3.50.0,
   `example` says ^3.14.0 Dart; the minimum Flutter that actually builds the
   example on Windows locally was not verified (no local `flutter --version`
   check was run).
4. **`material_ui` provenance** — `material_ui 1.11.0` is an unusual pub.dev
   package choice for a Material demo; whether it is a maintained third-party
   package or a renamed fork was not verified against pub.dev.
5. **Swift usage** — four `.swift` files with 58 total lines were counted but
   not located individually; the macOS plugin is ObjC++ (`.mm`), so the Swift
   files' role (likely a stale iOS stub) is unconfirmed.
6. **`bt/` directory purpose** — it is untracked and holds the Windows libmpv
   DLL closure; which script populates it (`scripts/start-crg-http.ps1`?
   a manual `package.sh` run?) is not documented in any tracked file found.
7. **Patch numbering gap** — `native/patches/` jumps from `0006`/`0007`/`0008`
   to `0012`; whether patches 0009–0011 were dropped upstream or renamed is
   documented in `native/patches/UPSTREAM.md`, which was not read in full.

---

*Stack analysis: 2026-11-29*
