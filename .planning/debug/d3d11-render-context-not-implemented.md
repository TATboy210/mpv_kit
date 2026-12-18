---
status: awaiting_human_verify
trigger: "Windows plugin D3D11 backend: mpv_render_context_create: operation not implemented for d3d11/gpu-next and d3d11/gpu on CI (native-verify run 40617697855, sha b40cdff); native render_d3d11_smoke passes"
created: 2026-10-28T00:00:00Z
updated: 2026-10-28T00:00:00Z
---

## Current Focus

hypothesis: CONFIRMED (see Resolution). Fix commits bc6a6bf and 091228a; hosted CI verification pending (orchestrator pushes).
next_action: orchestrator pushes and watches native-verify integration-test (windows-2025)

## Symptoms

expected: d3d11 backend comes up (reason "d3d11 (gpu-next) on <adapter>")
actual: both d3d11/gpu-next and d3d11/gpu fail with "mpv_render_context_create: operation not implemented"
errors: PlatformException(render_init, no usable render backend, ...d3d11/gpu-next unavailable: mpv_render_context_create: operation not implemented ...)
reproduction: native-verify.yml integration-test job (windows-2025): MPV_KIT_VIDEO_API=d3d11 flutter test integration_test/d3d11_backend_test.dart -d windows
started: first run of the D3D11 plugin path against a d3d11-capable libmpv (14-07 CI gates were deferred)

## Eliminated

- hypothesis: plugin create params differ from the smoke test (API type string, param ids, missing init params, renderer param)
  evidence: d3d11_backend.cpp Create and render_d3d11_smoke.c pass identical params; vendored render.h/render_d3d11.h/render_vk.h are byte-identical to native/mpv/include/mpv
- hypothesis: the artifact libmpv lacks the D3D11 render API
  evidence: artifact libmpv-2.dll contains libmpv_gpu_context_d3d11 / libmpv_d3d11.c; with it loaded the forced-d3d11 test passes locally

## Evidence

- Reproduced locally with the run's artifact (gh run download 40617697855 -n libmpv-verify-CLANG64): same PlatformException. A scratch test printed MpvLibrary.resolvedPath = "libmpv-2.dll" (the fall-through) and lastOpenAttempts = MPV_KIT_LIBMPV_PATH failed with "The specified procedure could not be found" (error 127); loaded modules were the example's bundled libmpv-2.dll (API 2.5) and libplacebo-360.dll.
- impcheck over the artifact's DLLs against the exe-dir DLLs: libpangowin32-1.0-0.dll imports hb_directwrite_face_create from libharfbuzz-0.dll, which the bundle's harfbuzz does not export.
- With the hook pointed at the artifact (libmpv_bundle user define): resolvedPath is the artifact path, API 2.6, and d3d11_backend_test passes (fence path).
- Second issue found while verifying: MPV_KIT_D3D11_SYNC=query failed 5 of 6 with gpu_timeout (query stayed S_FALSE for 1 s with DONOTFLUSH); GetData flags 0: 8 of 8 pass.

## Resolution

root_cause: Library shadowing. The mpv_kit_libs hook placed the pinned v0.1.0-dev.3 bundle next to the executable; Windows searches that directory before PATH, so the artifact's libpangowin32 bound to the bundle's libharfbuzz-0.dll (no hb_directwrite_face_create), DynamicLibrary.open(MPV_KIT_LIBMPV_PATH) failed, and MpvLibrary.open fell through to the bundled libmpv without the D3D11 render API (NOT_IMPLEMENTED for every renderer). Plus, separately, the query-sync poll used D3D11_ASYNC_GETDATA_DONOTFLUSH and timed out on the RTX 4060.
fix: bc6a6bf (native-verify.yml windows integration job bundles the artifact via libmpv_bundle; d3d11 tests assert resolvedPath == MPV_KIT_LIBMPV_PATH via example/integration_test/libmpv_guard.dart); 091228a (WaitQuery GetData flags 0)
verification: local RTX 4060 with the run's artifact: d3d11_backend_test fence 3/3 and query 8/8, device-lost injection (device-removed:30, create-fail) pass with Vulkan disabled to emulate the CI auto chain, real_plugin_test auto and forced d3d11 pass; flutter analyze --fatal-infos clean (plugin, example); golden-freeze OK; MSVC /W4 /WX compile of d3d11_backend.cpp + d3d11_interop.cpp ok with and without NDEBUG. Hosted CI not run.
files_changed:
  - .github/workflows/native-verify.yml
  - example/integration_test/libmpv_guard.dart
  - example/integration_test/d3d11_backend_test.dart
  - example/integration_test/d3d11_device_lost_test.dart
  - packages/mpv_kit_video/windows/d3d11_backend.cpp
  - .planning/phases/14-windows-native-d3d11-backend/evidence/ci-runs.txt
