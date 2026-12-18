# Codebase Quality Assessment

**Analysis Date:** 2026-11-29

**Scope:** All first-party code. `native/mpv` (vendored upstream mpv) and
`packages/mpv_kit_video/third_party/` (volk, vulkan-headers) and
`packages/mpv_kit_video/src/include/mpv/` (vendored client.h/render.h) are
excluded from quality judgment; vendored line counts are reported separately
where they would otherwise distort metrics. `build/`, `bt/`, `.planning/` ignored.

## 1. Size Metrics

### Lines by package (tracked files, code extensions only)

| Package | Tracked files | Code lines | Hand-written (approx.) | Notes |
|---|---|---|---|---|
| `packages/mpv_kit` | 42 | 21,175 | ~8,976 | includes 12,199 generated lines (`lib/src/generated/options.dart` 7,617 + `catalog.dart` 4,582) |
| `packages/mpv_kit_video` | 91 | 51,580 | ~13,759 | includes 37,821 vendored lines (third_party 34,978 + mpv headers 2,843) |
| `packages/mpv_kit_libs` | 12 | 990 | 990 | mostly build-hook Dart + CMake |
| `example` | 92 | 11,085 | 11,085 | plus ~2,958 lines of **untracked** `example/lib/debug_*.dart` WIP |
| `native` (excl. `native/mpv`) | 42 | 10,456 | 10,456 | 100% in `native/tests/` (20 C/C++ test files + `golden/`) |
| `tools/` | 22 | 1,306 | 1,306 | codegen (`gen_options.dart`, `gen_catalog.dart`) + consistency checkers |
| **First-party Dart total** | **83 files** | **34,994** | — | excludes `native/mpv`, `third_party` |

### Largest files (flag threshold: >1000 lines, in-scope)

| File | Lines | Verdict |
|---|---|---|
| `packages/mpv_kit/lib/src/generated/options.dart` | 7,617 | GENERATED (header: `tools/gen_options.dart`), acceptable |
| `packages/mpv_kit/lib/src/generated/catalog.dart` | 4,582 | GENERATED (header: `tools/gen_catalog.dart`), acceptable |
| `packages/mpv_kit/lib/src/player/player.dart` | 1,217 | **Hand-written — only hand-authored file over the threshold** |
| `native/tests/renderer_harness.h` | 1,126 | Test harness, acceptable |

Next largest hand-written: `packages/mpv_kit/lib/src/core/mpv.dart` (925),
`packages/mpv_kit/lib/src/ffi/bindings.dart` (890),
`example/integration_test/macos_route_test.dart` (875).

### Cheap structure counts

- `packages/mpv_kit/lib` — 351 top-level declarations (class/enum/mixin/typedef/final).
- `packages/mpv_kit/lib/src/ffi/bindings.dart` — 21 top-level types (the full client-API surface).
- TODO/FIXME/HACK/XXX markers in first-party code: **0** (grep across `packages/*/lib`, `packages/*/src`, `packages/*/windows|linux|macos`, `example/lib`).
- `// ignore:` suppressions in library code: **3** (excluding `ignore_for_file` in generated files).

## 2. Test Coverage Inventory

### Test files and lines

| Location | Files | Lines | Classification |
|---|---|---|---|
| `packages/mpv_kit/test/` | 17 tests + 2 fixtures | 3,861 | VM unit/integration against **real libmpv** (`@TestOn('vm')`, tag-guarded) |
| `packages/mpv_kit_video/test/` | 4 | 930 | 2 widget tests (`testWidgets`: `controller_channel_test.dart`, `mpv_video_test.dart`) + channel/API unit tests |
| `packages/mpv_kit_libs/test/` | 1 (`bundle_test.dart`) | 475 | Unit (bundle identity/pinning) |
| `example/test/` | 4 | 1,138 | Widget + probe tests (`hud_test.dart`, `debug_panel_test.dart`, `macos_route_probe_test.dart`, `soak_memory_test.dart`) |
| `example/integration_test/` | 15 | 8,066 | On-device integration (Windows/Linux/macOS): d3d11 backend/sync/device-lost, seek recovery, UHD endurance, impeller smoke, hwdec zero-copy |
| `native/tests/` | 20 C/C++ | 10,456 | Native renderer harness, fault-injection, golden + smoke tests per backend (meson-built, run in CI) |
| **Total test code** | | **~24,900** | vs ~14,000 hand-written first-party non-test lines |

### Test-to-module mapping (`packages/mpv_kit`)

Every module in `packages/mpv_kit/lib` has a dedicated test file:

| Module | Test |
|---|---|
| `lib/src/core/mpv.dart` | `test/mpv_test.dart` |
| `lib/src/core/events.dart`, `event_decode_hook.dart` | `test/event_pump_test.dart` |
| `lib/src/core/stream_bridge.dart` | `test/stream_bridge_test.dart` |
| `lib/src/core/errors.dart` | indirectly via `mpv_test.dart` (no dedicated file) |
| `lib/src/ffi/library.dart` | `test/library_test.dart` |
| `lib/src/ffi/bindings.dart` | exercised through every test; no direct binding-level suite |
| `lib/src/generated/*` | `test/options_test.dart`, `test/api_surface_test.dart`, `test/api_freeze_test.dart` |
| `lib/src/player/player.dart` | `test/player_test.dart` (647 lines) |
| `lib/src/player/models.dart` | `test/models_test.dart` (592 lines) |
| `lib/src/player/hwdec_defaults.dart` | `test/hwdec_defaults_test.dart` |
| `lib/src/player/resume_options.dart` | `test/resume_options_test.dart`, `test/resume_persistence_test.dart` |
| (cross-cutting) | `test/failure_injection_test.dart` (571), `test/lifecycle_test.dart`, `test/format_matrix_test.dart`, `test/audio_devices_test.dart` |

### Modules with NO (direct) tests

- **C glue backends** — `packages/mpv_kit_video/windows/d3d11_backend.cpp` (670),
  `windows/mpv_kit_video_plugin.cpp` (522), `linux/gl_interop.cc`,
  `linux/opengl_backend.cc`, `src/vulkan_backend.cc` are covered only indirectly
  via `example/integration_test/` and `native/tests/` — no host-level unit tests.
- **`packages/mpv_kit/lib/src/ffi/bindings.dart`** — no fault/ABI-level Dart-side
  suite (the C-side equivalent exists in `native/tests/video_renderer_fault_test.cc`).
- **`packages/mpv_kit/lib/src/core/errors.dart`** — `MpvError.fromCode` unknown-code
  fallback only exercised incidentally.
- **Coverage gate exists only for `mpv_kit_video`** (80% line gate,
  `.github/workflows/native-verify.yml` "flutter-video-coverage" job, lcov awk check).
  `packages/mpv_kit` — the largest hand-written Dart surface — has **no measured
  coverage gate**.

### Testing philosophy (distinctive)

- **Zero mocking frameworks.** No `mockito`/`mocktail` in any `dev_dependencies`
  (verified in all four pubspecs). Tests load real libmpv via
  `MPV_KIT_LIBMPV_PATH` (see `packages/mpv_kit/test/failure_injection_test.dart`).
- Graceful skip with loud CI enforcement: `_skipWithoutStreamBridge()` fails if
  `MPV_KIT_REQUIRE_LIBMPV` is set but the patch is missing — prevents silent
  wrong-library runs.
- Tag-scoped suites: `failure-injection`, `lifecycle` run as separate CI steps
  (`dart test -t failure-injection`, `dart test test/lifecycle_test.dart -t lifecycle --run-skipped`).
- API-freeze test pins the public surface (`test/api_freeze_test.dart`).

## 3. Error Handling Patterns

### Dart FFI layer: result codes → typed exceptions

- `packages/mpv_kit/lib/src/core/errors.dart` maps every `mpv_error` to a
  `final class MpvException implements Exception` carrying `code`, `message`
  (`mpv_error_string`), `operation` context, plus typed `MpvError` enum with an
  `unknown(-9999)` forward-compatibility fallback (`errors.dart:52,60-61`).
- All libmpv calls funnel through a `_check()` helper that throws
  `MpvException` with an operation string, e.g.
  `_check(bindings.initialize(handle), 'initialize')` (`core/mpv.dart:199`),
  `'load_config_file($path)'` (`core/mpv.dart:245-248`).
- **Tolerant-read pattern** for cross-version compatibility: `tryGetProperty`
  paths catch `MpvException` and only swallow `optionNotFound`/`propertyNotFound`,
  rethrowing everything else (`core/mpv.dart:63-105` for option semantics;
  `player/player.dart:348,428-437` for `hwdec-extra-frames` / `vd-lavc-threads`
  fallbacks on older libmpv).

### Plugin channel layer (`packages/mpv_kit_video/lib/src/video_controller.dart`)

- **Protocol-break handling:** malformed native create responses throw
  `PlatformException(code: 'render_init', message: 'malformed create result', ...)`
  with field-level runtime types in `details` — explicitly never a silent
  downgrade to software (`video_controller.dart:195-212`, STAB-04).
- **Optional-diagnostics tolerance:** `gpu-shader-cache-dir` set failure is
  swallowed only for `propertyNotFound` with a `debugPrint` rationale (OBS-04),
  all other errors rethrow (`video_controller.dart:330-345`).
- **Race-safe rethrow:** resize calls racing dispose rethrow while live,
  return quietly only if disposed (`video_controller.dart:455-467`).

### Native glue

- Method-call handler returns structured errors with stable codes:
  `bad_args`, `no_texture`, `bad_symbols`, `render_init`
  (`windows/mpv_kit_video_plugin.cpp:189,222,260,294-299,324-325,355`).
- Renderer errors/log flow through an injected `LogFn = std::function<void(const std::string&)>`
  callback (`src/video_renderer.h:107-110`) rather than ad-hoc stderr prints.
- `windows/d3d11_backend.cpp` uses HRESULT discipline: 70 `HRESULT/FAILED/hr`
  references; device-loss and sync paths have dedicated regression tests
  (`example/integration_test/d3d11_device_lost_test.dart`, `d3d11_sync_test.dart`).
- Native fault injection at the harness level: `native/tests/video_renderer_fault_test.cc`
  exercises backend-failure chains.

## 4. Code Organization & Naming

- **File naming:** snake_case throughout (`video_controller.dart`, `stream_bridge.dart`,
  `d3d11_backend.cpp`, `mpv_kit_video_plugin.cpp`); tests mirror source names
  (`mpv.dart` → `mpv_test.dart`, `video_controller.dart` → `video_controller_test.dart`).
- **Layer directories are consistent across packages:** `lib/src/<layer>/` with
  `core/`, `ffi/`, `player/`, `generated/` (mpv_kit) and flat `src/` (mpv_kit_video,
  only 4 files). Public API re-exported via `lib/<pkg>.dart`.
- **Public/private separation:** implementation under `lib/src/` (correctly
  hidden); public surface re-exported through `lib/mpv_kit.dart` and
  `lib/mpv_kit_video.dart`; the freeze test (`test/api_freeze_test.dart`) enforces it.
- **Modern Dart 3 idiom:** `final class` used for `MpvException` (`errors.dart:5`)
  and `DebugPanel` (`example/lib/debug_panel.dart:80`); `library;` directives present.
- **Generated code is quarantined** in `lib/src/generated/` with
  `// GENERATED ... do not edit` headers and scoped `ignore_for_file`.
- **Doc comment coverage is uneven and bilingual:**
  - `packages/mpv_kit/lib`: 3,485 `///` lines — dense, but 361 lines contain CJK
    (Chinese) text across 10 files (`core/errors.dart` is entirely Chinese,
    including `toString()` output; `player/player.dart` mixes English comments
    with Chinese inline notes at `player.dart:431`). README and docs are English —
    the API docs language is inconsistent with everything else.
  - `packages/mpv_kit_video/lib`: only 190 `///` lines for ~4,000 lines of Dart;
    `video_controller.dart` alone carries 165 of them (good), while
    `backend_api.dart` and `mpv_video.dart` are nearly undocumented.

## 5. Lint / Analysis Configuration

All four packages ship `analysis_options.yaml`:

| Package | Include | Strict modes | Extra rules |
|---|---|---|---|
| `packages/mpv_kit` | `lints/recommended.yaml` | strict-casts, strict-inference, strict-raw-types | prefer_final_locals, prefer_single_quotes, unawaited_futures, cancel_subscriptions, close_sinks, always_declare_return_types |
| `packages/mpv_kit_video` | `flutter_lints/flutter.yaml` | same 3 strict modes | same 6 rules |
| `packages/mpv_kit_libs` | `lints/recommended.yaml` | same 3 strict modes | same 6 rules |
| `example` | `flutter_lints/flutter.yaml` | **none** | **none** (stock Flutter template, all rules commented out) |

- CI enforces `flutter analyze --fatal-infos` for packages and example
  (`.github/workflows/flutter-plugin.yml:107,110`; `.github/workflows/native-verify.yml:192`).
- One documented analyzer exclusion: `packages/mpv_kit/analysis_options.yaml`
  excludes `test/api_freeze_test.dart` (unresolvable VM-only `dart:mirrors`
  dependency; the comment explains `dart test` compilation still catches hard
  errors). Compensation behavior is explicitly documented — good hygiene.
- Suppression discipline: only 3 inline `// ignore:` in first-party libs.

## 6. Documentation

| Artifact | Size | Assessment |
|---|---|---|
| `README.md` | 383 lines | Strong: package table, quick-start with real code, platform requirements, links to ADRs and migration guide, versioned status banner (0.1.5) |
| `docs/ARCHITECTURE.md` | 473 lines | Present + `ARCHITECTURE-diagrams.md` |
| `docs/adr/` | 7 ADRs (0001–0007) | Vulkan backend, LGPL binaries, Windows composition, render-backend reporting, macOS Metal route, hwdec defaults, GPL bundle — decision history is current |
| `docs/perf/` | 14 reports | Dated baselines (1080p memory, 8k full-rate, switch/resize, UHD endurance, vendor-advance regression) |
| `docs/reverse-engineering/` | 3 docs (up to 581 lines) | Flutter texture consumption, libmpv render pipeline |
| `docs/MIGRATING_FROM_MEDIA_KIT.md` | present | Adoption aid |
| Package READMEs | 86 / 156 / 64 / 17 lines | All present |
| `CLAUDE.md` | 45 lines | Present but **untracked** in git |

Docs are a clear strength: ADR + perf-baseline + reverse-engineering triad is
unusual for a project of this age (first commit 2026-10-14).

## 7. Recent Commit Quality Signals

671 commits over 2026-10-14 → 2026-11-27 (~6 weeks, ~16 commits/day — very high velocity).

**Type distribution (last 100 commits, conventional-commit prefixes):**

| Type | Count | Share |
|---|---|---|
| docs | 44 | 44% |
| chore | 19 | 19% |
| fix | 17 | 17% |
| feat | 8 | 8% |
| build | 6 | 6% |
| ci | 3 | 3% |
| perf | 2 | 2% |
| refactor | 1 | 1% |

- **Message discipline:** 100% conventional-commit format in the last 100;
  scopes used consistently (`fix(native)`, `feat(mpv_kit_video)`, `chore(release)`,
  `ci:`). Bodies carry rationale and issue-style tags (e.g. "0.1.0-dev.8",
  "STAB-04", "VERIFY-04" referenced in code comments and CI job names).
- **fix() scope concentration (last 200):** `native` 6, `mpv_kit_video` 2,
  `libs` 2, plus phase-numbered fixes (`16-06`, `17-02`, `17-04`, `0004`) —
  fixes cluster on native build/vendor-advance work, not on the Dart API,
  consistent with the 0.42→0.43-dev vendor rebase (`2290e99`) and the render-API
  migration (`c51ab53`).
- Recent history shows release hygiene: dedicated version-bump commits with
  provenance notes (`329e1e4`), pinned bundle commits, and doc/version-drift
  repairs (`1ad9703`).

## Quality Strengths

1. **Test volume and rigor far above typical Flutter plugin norm** — ~24,900
   lines of test code (incl. 10,456 lines of native C/C++ tests in
   `native/tests/`) against ~14,000 hand-written production lines; a real-libmpv
   testing philosophy with zero mocks, explicit skip-with-reason guards, and
   loud CI enforcement (`MPV_KIT_REQUIRE_LIBMPV`).
2. **Enforced quality gates in CI** — `flutter analyze --fatal-infos`, an 80%
   line-coverage gate for `mpv_kit_video`
   (`.github/workflows/native-verify.yml`), native ABI audit, patch-drift
   check, ANGLE-ban audit, plus 4 workflows (`flutter-plugin.yml`,
   `native-verify.yml`, `macos-route.yml`, `release.yml`).
3. **Essentially zero tracked debt markers** — no TODO/FIXME/HACK in
   first-party code; only 3 inline `// ignore:` suppressions.
4. **Strict static analysis everywhere that matters** — strict-casts /
   strict-inference / strict-raw-types plus 6 discipline lints in all three
   packages, uniformly applied.
5. **Disciplined history and decision record** — 100% conventional commits,
   scope-tagged fixes, 7 current ADRs, 14 dated perf baselines, API-freeze test
   pinning the public surface.
6. **Explicit, typed error contract** — every libmpv error code mapped to
   `MpvException`/`MpvError` with forward-compatible unknown-code fallback;
   stable plugin error codes; documented tolerance rules (which errors may be
   swallowed and why, with tag references like STAB-04/OBS-04).

## Quality Weaknesses

1. **Bilingual documentation inconsistency** — 361 doc-comment lines in Chinese
   across 10 files of `packages/mpv_kit/lib` (e.g. `core/errors.dart` entirely,
   `player/player.dart:431`, all generated type docs) while README, docs/, and
   the native code are English. Blocks non-Chinese-reading contributors from
   the primary API surface and makes generated docs mixed-language.
2. **Doc density collapse in `mpv_kit_video`** — 190 `///` lines total;
   `backend_api.dart` and `mpv_video.dart` are effectively undocumented while
   `video_controller.dart` is well documented.
3. **`player.dart` is the one hand-written god-file** — 1,217 lines mixing
   playlist, video-output tuning, hwdec probing, and demuxer buffering logic
   (`packages/mpv_kit/lib/src/player/player.dart`); it already needs internal
   fallback try/except blocks (`player.dart:359,437,456,506`).
4. **~2,958 lines of example debug-panel code are untracked** —
   `example/lib/debug_*.dart` (10 files) plus `CLAUDE.md` exist only in the
   working tree; a `git clean` or disk failure loses them.
5. **`example/analysis_options.yaml` is the untouched Flutter template** — no
   strict modes, no active rules, inconsistent with the packages it depends on.
6. **No coverage measurement for `packages/mpv_kit`** — the largest
   hand-written Dart surface (≈9k lines incl. FFI bindings) has no lcov gate;
   only `mpv_kit_video` is gated.
7. **Windows/Linux/macOS C glue is test-covered only end-to-end** —
   `d3d11_backend.cpp` / `gl_interop.cc` / `vulkan_backend.cc` have no
   host-level unit tests; coverage depends on GPU-bearing CI runners
   (`flutter-plugin.yml` INT-1/INT-2, `macos-route.yml`), so most of the
   integration suite cannot run on a plain dev machine.

## Research Priority Gaps

1. **Measure `packages/mpv_kit` coverage** — add the same lcov gate as the
   `flutter-video-coverage` job; currently nobody knows the number for the
   FFI/core/player layers (`.github/workflows/native-verify.yml`).
2. **Dart-side fault/ABI tests for `lib/src/ffi/bindings.dart` (890 lines)** —
   the native side has `native/tests/video_renderer_fault_test.cc`, but there
   is no equivalent suite exercising FFI error propagation, null-pointer
   returns, or utf8 lifetime edge cases in isolation.
3. **Translate or partition the Chinese doc comments** — decide a single
   documentation language before the API grows further; `core/errors.dart`
   leaking Chinese into `MpvException.toString()` also affects user-facing
   error text.
4. **Split `player/player.dart` (1,217 lines)** — candidate seams: playlist
   management, video-output option tuning (`_applyVideoOutputTuning` cluster at
   `player.dart:343-520`), and hwdec default resolution
   (`player/hwdec_defaults.dart` already exists as the extraction pattern).
5. **Commit or discard the example debug-panel WIP** — 10 untracked files
   (`example/lib/debug_panel.dart`, `debug_widgets.dart`, 6 section files,
   `debug_stream_source.dart`, `debug_command_option_browser.dart`), ~2,958
   lines, currently referenced by the tracked `example/test/debug_panel_test.dart`
   as untracked source — CI on a clean checkout cannot pass that test.
6. **Host-level unit tests for the render backends** — the mockable seam
   already exists (`render_backend.h`, `LogFn` injection in
   `src/video_renderer.h`); `native/tests/` proves the pattern works, but
   `windows/d3d11_backend.cpp` (670 lines, 70 HRESULT sites) has no non-GPU
   harness.

---

*Quality analysis: 2026-11-29*
