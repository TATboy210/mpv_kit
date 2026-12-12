---
phase: 34-thmb
plan: 06
subsystem: mpv_kit_video thumbnail convenience layer
tags: [thumbnail, flutter, dart-ui, image-provider, facade, tdd]
requires:
  - "34-03 (frozen ThumbnailEngine face: fetch/pregenerate/cancel/dispose/evictions + D9 typed results + ThumbnailProgress)"
  - "34-DECISIONS.md §A (D1/D5/D9/D14 consumed; S1 main/fallback branch rows)"
  - "D:/flutter git repo (A2 lower-bound gate: 3.38.0 tag greps + local sky_engine pins)"
provides:
  - "thumbnailImageFrom/thumbnailCodecFrom: MpvScreenshot → ui.Image/ui.Codec raw chain (stride row-copy + alpha=0xFF + ImageDescriptor.raw + instantiateCodec, both branches one entry)"
  - "MpvThumbnailProvider: loadImage override (3.38.0 base shape), typed-failure reportError channel, handleEviction single-point ImageCache linkage"
  - "ThumbnailViewState sealed snapshot + MpvThumbnailView three-state widget (no builder injection)"
  - "MpvThumbnails facade: zero-side-effect constructor, start() lazy engine + playlistEvents orchestration (visible/nearCursor/background bands), progress passthrough, _opSeq invalidation, idempotent dispose"
  - "ThumbnailEngineFace seam + _RealEngineAdapter (ThumbnailEngine is final — composition adapter, fakes implement the face)"
affects:
  - "34-04 (real mode-A worker fills ThumbnailWorkerFactory + D1 percent-10 duration preread; facade warm-fetch timeMs:null resolves typed until then)"
  - "34-07 (example PlaylistSection consumes MpvThumbnails + THMB-09 on-device human verification)"
  - "34-05 (MpvThumbnailCompat — separate mpv_kit-side face, no overlap)"
tech-stack:
  added: []            # zero new dependencies (T-34-SC honored)
  patterns:
    - "ImmutableBuffer.fromUint8List → ImageDescriptor.raw(rowBytes:, rgba8888) → instantiateCodec → getNextFrame (3.38.0-proven raw chain, A2 pinned)"
    - "SDK instantiateImageCodecWithSize buffer-lifetime precedent (dispose in finally right after instantiateCodec, sky_engine :2572-2589)"
    - "MultiFrameImageStreamCompleter codec-future error → reportError with original typed object (image_stream.dart:1006-1010; 3.38.0 :968)"
    - "interface + composition adapter to fake a final class (ThumbnailEngineFace)"
    - "_opSeq epoch counter transplant (Anime4k) + sync:true test controllers + Completer convergence"
key-files:
  created:
    - packages/mpv_kit_video/lib/src/thumbnail/thumbnail_image.dart
    - packages/mpv_kit_video/lib/src/thumbnail/thumbnail_provider.dart
    - packages/mpv_kit_video/lib/src/thumbnail/thumbnail_widget.dart
    - packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart
    - packages/mpv_kit_video/test/thumbnail_video_test.dart
  modified:
    - packages/mpv_kit_video/lib/mpv_kit_video.dart (barrel: 4 thumbnail export lines, additive only)
decisions:
  - "thumbnailCodecFrom added (Rule 2): plan mandates MultiFrameImageStreamCompleter which consumes Future<ui.Codec>; the raw chain gained a codec face sharing one private implementation — no duplicated copy logic"
  - "format != 'rgba' guard (Rule 2): bgr0's 4th byte is undefined padding with BGRX byte order — silent conversion would produce wrong colors; same ArgumentError validation class as the mandated stride guard"
  - "ThumbnailEngineFace interface (Rule 3 enabler): ThumbnailEngine is `final class` — library-outside implements is a compile error; the facade defines a narrow interface and adapts the real engine by composition; forTesting-injected faces are facade-owned (dispose assertion surface)"
  - "Ownership rule: public-ctor injected engine = external ownership (dispose skips engine.dispose); lazily-created engine and forTesting-injected face = facade-owned"
  - "widget holds `import 'dart:ui' as ui show Image` (type reference only — plan Task 3 allowed point '实际需要类型引用者'; dart:ui decode chain stays in image/provider files; mpv_thumbnails.dart remains at zero)"
metrics:
  duration: 32min
  completed: 2026-12-12T21:11:09Z
  tasks: 3
  files: 6
status: complete
actuals:
  tokens: 22000        # chars/4 over the realized diff (1384 insertions across 6 files, ~88KB)
  tasks: 3
  commits: 5           # MEASURED: git rev-list --count c967865..HEAD
plan_head_before: c96786547cb47565d05d5f4b40bd4527ea620011
plan_head_after: 72efacf5b6580b4c033efdff192c5fae7a20072b
---

# Phase 34 Plan 06: THMB Convenience Layer (mpv_kit_video) Summary

**One-liner:** Pixel→`ui.Image` raw chain (stride row-copy + alpha=0xFF + `ImageDescriptor.raw` + `instantiateCodec`), `loadImage`-override provider with typed-failure reportError and evict linkage, three-state snapshot widget, and the `MpvThumbnails` facade (zero-side-effect constructor, start() band orchestration, progress passthrough) — 13/13 fake-engine tests green, zero libmpv, zero new dependencies.

## What Was Built

Four new files in `packages/mpv_kit_video/lib/src/thumbnail/` + 4 barrel lines + one flutter_test file (13 tests, zero libmpv):

- **thumbnail_image.dart** — the A2-gated raw chain. `thumbnailImageFrom` (image face) and `thumbnailCodecFrom` (codec face, added Task 2 as Rule 2) share one private implementation: stride row-copy into an exact-size `Uint8List` (padding never enters output; 4th byte forced `0xFF` — Pitfall 4), `ui.ImmutableBuffer.fromUint8List` → `ui.ImageDescriptor.raw(rowBytes: w*4, pixelFormat: rgba8888)` → `instantiateCodec()` → `getNextFrame()`. Both branches one entry (D14/S1): null targets = main branch (vf=scale already scaled in mpv), fallback = codec target scaling — no hand-written pixel scaling. Guards: stride (`>0 && >= w*4`, last line of defense — engine failure-state is the first), format must be `'rgba'`, truncated data length. buffer disposed in `finally` right after `instantiateCodec` (SDK's own `instantiateImageCodecWithSize` precedent, sky_engine :2572-2589); codec disposed after first frame.
- **thumbnail_provider.dart** — `MpvThumbnailProvider extends ImageProvider<MpvThumbnailKey>`; `loadImage(MpvThumbnailKey key, ImageDecoderCallback decode)` verbatim per the A2-pinned 3.38.0 base shape (:671; local :676); returns `MultiFrameImageStreamCompleter(codec: _loadCodec(key))`; `MpvThumbnailFailure` thrown into the codec future lands on the completer error channel **as the original typed object** (image_stream.dart:1006-1010; 3.38.0 :968 same shape) — UI consumes via errorBuilder, zero exception penetration. `handleEviction(cacheKey)` is the single-point eviction entry (handle_lease :14-18 wording for the single-accounting map); provider holds zero byte cache (engine LRU is the only truth; ImageCache only backstop).
- **thumbnail_widget.dart** — sealed `ThumbnailViewState` (Loading/Ready/Failure, `@immutable final class` + const ctors; Ready carries `ui.Image` + size as a type-only reference; Failure carries D9 reason + detail) + `MpvThumbnailView` switch-exhaustive render (loading box / `RawImage` / typed reason text); constructor surface = snapshot + size params only, no builder injection (Security Domain verbatim).
- **mpv_thumbnails.dart** — `MpvThumbnails` facade: public ctor stores references only (zero side effects — tightened vs Anime4k's constructor-bound closures per the ruling); `start()` idempotent → lazy engine create → `player.playlistEvents` subscription → evictions→provider routing; orchestration map: `EntriesAdded` → visible warm-fetch for new entries + background rest-of-table pregenerate, `CurrentChanged` → nearCursor band (radius 2); `_opSeq` epoch (start + parent-close onDone) invalidates in-flight callbacks (Anime4k transplant); `progress` broadcast passthrough of engine `pregenerate` accounting, zero rewrite (THMB-06); `dispose()` first-line gate + unsubscribe + owned-engine dispose + finally stream close (video_controller :538-551 shape).
- **ThumbnailEngineFace** — narrow seam interface: `ThumbnailEngine` is `final class` (implements outside its library is a compile error), so the real engine is carried by `_RealEngineAdapter` (pure composition delegation) and hand-written test fakes implement the face — zero mock packages, zero libmpv.
- **barrel** — 4 `export 'src/thumbnail/…'` lines in alphabetical position (additive only, `src/anime4k/` 同构).
- **thumbnail_video_test.dart** — 13 tests in 4 groups: raw chain (size/alpha/stride-row/padding, fallback vs control, post-return usability, stride guard), provider (ready via Task-1 chain, typed failure on the error channel, evict linkage re-fetch), widget (three fabricated states incl. real-decode image via `runAsync`), facade (constructor zero side effects + single activation, band mapping, progress passthrough order, parent-close invalidation + dispose idempotency, evict end-to-end).

## A2 Lower-Bound Gate (executed FIRST, before any implementation)

All three mandated commands matched expectations exactly; recorded pin-both-halves in the test header (local 3.50.2 signatures + 3.38.0 tag line numbers):

| Pin | 3.38.0 half | Local half (3.50.2, engine 243fd89) | Verdict |
|---|---|---|---|
| `ui.ImmutableBuffer.fromUint8List` | image_provider.dart **:1639, :1719** (two lines, verbatim) | sky_engine painting.dart :2481,:2709 usages; engine def :7710 @3.38.0 | MATCH |
| `ImageStreamCompleter loadImage(T key, ImageDecoderCallback decode)` | image_provider.dart **:671** base signature | image_provider.dart **:676** (+5 drift, shape identical) | MATCH |
| `factory ImageDescriptor.raw(buffer, {required width, required height, int? rowBytes, required pixelFormat})` | engine/src/flutter/lib/ui/painting.dart **:7818** | sky_engine painting.dart **:8983** | MATCH |
| `Future<Codec> instantiateCodec({int? targetWidth, int? targetHeight})` | engine painting.dart **:7865/:7939** (no target-format param — `TargetPixelFormat` provably absent at the lower bound) | sky_engine painting.dart **:9030** (3.50.2 adds the banned param as default — never passed) | MATCH |

**No drift — gate passed on the first run; implementation proceeded.** Banned-face grep over `lib/` is zero (`decodeImageFromPixels` / `TargetPixelFormat` / `loadBuffer` literals absent from delivered lib files; the verbatim banned list is pinned in the test header only).

## RED/GREEN Evidence (Tasks 1 & 2 carried tdd="true")

- **Task 1 RED** (`af3a5ee`): 4/4 target tests failed on the compiling stub's `UnimplementedError` (+0 -4); tests compile and are discovered; failure = planned behavior absent. One earlier load-failure run (barrel didn't export the new file → method-not-found) discarded and compile-fixed with a direct src import per house style before recording. Evidence: `.gsd/tdd-evidence/34-06/red-task1-record.json` (+ raw run).
- **Task 1 GREEN** (`4d7ed03`): real chain; 4/4 green; `^import 'dart:ui'` anchor gate ==1; analyze clean.
- **Task 2 RED** (`56a868f`): Task-1 tests still green (+4), 4/4 new target tests fail on provider/widget stubs (+4 -4). One earlier load-failure run (missing foundation import; `ImageErrorListener` takes `StackTrace?`) discarded and compile-fixed before recording. Evidence: `.gsd/tdd-evidence/34-06/red-task2-record.json`.
- **Task 2 GREEN** (`69ad6ed`): provider+widget implemented (+ codec face split); 8/8 green; loadImage count 3; `loadBuffer`==0 in lib/src/thumbnail/; analyze clean. Two test-shape fixes inside GREEN: `resolveFirst` delivers errors via the onError callback instead of rethrowing; widget test wraps in `Directionality` (mirrors MaterialApp).
- **Task 3** (`72efacf`, type="auto"): facade + barrel + 5 groups; 13/13 file-green; full package `flutter test` 105 passed; analyze --fatal-infos clean; barrel==4; facade dart:ui==0. Iterator fix inside: local `final class` declarations are a parse error — fakes hoisted to top level (house style); broadcast controllers in tests made `sync: true` (default is async delivery) with event-driven Completer convergence; ownership flag moved into `start()` so forTesting-injected faces are facade-owned (dispose assertion surface).

## Verification (plan gates)

| Gate | Command | Result |
|---|---|---|
| Task 1 anchor gate | `grep -n "^import 'dart:ui" thumbnail_image.dart \| wc -l` | **1** |
| Task 2 negative gate | `grep -rn "loadBuffer" lib/src/thumbnail/ \| wc -l` | **0** |
| Task 2 override gate | `grep -c "loadImage" thumbnail_provider.dart` | **3** (≥1) |
| Task 3 barrel gate | `grep -c "export 'src/thumbnail/" lib/mpv_kit_video.dart` | **4** |
| Task 3 facade gate | `grep -n "^import 'dart:ui" mpv_thumbnails.dart \| wc -l` | **0** |
| Banned face | `grep -rn "decodeImageFromPixels\|TargetPixelFormat\|loadBuffer" lib/` | **0** |
| A2 pins | three mandated commands + both engine halves | **all MATCH** (table above) |
| Package tests | `flutter test` (mpv_kit_video) | **105 passed** (13 new) |
| Static analysis | `flutter analyze --fatal-infos` | **No issues found** |
| Cross-package analyze | `dart analyze --fatal-infos` (mpv_kit) | **No issues found** |
| Cross-package protected gates | `dart test test/thumbnail_cache_test.dart test/api_freeze_test.dart test/models_test.dart` | **90/90 passed** (api_freeze zero reflection drift) |
| Committed cross-package diff | `git diff c967865..HEAD -- packages/mpv_kit/` | **empty (zero-diff)** |
| Protected surface | `git diff c967865..HEAD -- core/ player/ ffi/ goldens/ .github/ api_freeze_test.dart` | **empty (zero-diff)** |
| Deletions check | `git log --diff-filter=D c967865..HEAD` | **none** |

**Out-of-scope observations (not failures of this plan):** `packages/mpv_kit` full `dart test` currently shows ~20 failures — all in `thumbnail_test.dart` real-libmpv groups (fail-loudly posture with `MPV_KIT_LIBMPV_PATH` unset in this fresh shell) + the known `dispose_probe_test` Windows subprocess baseline + groups exercising the **uncommitted 34-04 WIP** present in the working tree (`thumbnail_engine.dart`/`thumbnail_test.dart` modified by the concurrent executor — untouched by this plan, verified zero committed diff). Logged to `deferred-items.md` context in the coordination note; no action taken per the scope boundary.

## D-Line / Ruling Consumption Proof

| Decision | Consumed at |
|---|---|
| D5 (`MpvThumbnails` in mpv_kit_video, `ThumbnailEngine` consumed) | mpv_thumbnails.dart class + `_RealEngineAdapter` delegation |
| D9 (nine-reason typed failure) | provider throws the `MpvThumbnailFailure` object into the completer channel; widget Failure snapshot carries `MpvThumbnailFailureReason`; facade not-started fetch lands typed `disposed` |
| D14/S1 (main vs fallback branch) | thumbnail_image.dart single-entry two-branch doc + null-target control test |
| D1 (percent-10 default) | facade warm-fetch/provider fetch pass `timeMs: null` = engine default (34-04 resolves) |
| 构造零副作用 ruling | facade Test 1 asserts no subscription/no engine touch at construction; start() activates exactly once |
| THMB-05 bands | facade orchestration visible > nearCursor > background (engine band order does dispatch fairness) |
| THMB-06 progress | `progress` passthrough order-fidelity test, zero rewrite |
| THMB-08 path four (convenience half) | dispose idempotency test: owned engine disposed exactly once, double dispose no-op |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Critical] `thumbnailCodecFrom` codec face added**
- **Found during:** Task 2 implementation
- **Issue:** Plan mandates `MultiFrameImageStreamCompleter` (consumes `Future<ui.Codec>`), but the Task 1 public face returns `ui.Image`; duplicating the copy+descriptor chain in the provider would create a second copy of the stride/alpha logic.
- **Fix:** shared chain split — `thumbnailCodecFrom` (codec face, SDK buffer-lifetime precedent documented) + `thumbnailImageFrom` (first-frame face delegating to it). "两分支同一入口" discipline preserved (both branches live on the shared chain).
- **Files:** `thumbnail_image.dart`, consumed by `thumbnail_provider.dart`
- **Commit:** `69ad6ed`

**2. [Rule 2 - Critical] `format != 'rgba'` guard**
- **Found during:** Task 1 implementation
- **Issue:** Plan mandates only the stride guard; a `bgr0` screenshot (4th byte undefined padding, BGRX byte order per models.dart doc) would silently convert to a wrong-color image after alpha forcing.
- **Fix:** explicit `format == 'rgba'` check → `ArgumentError` (same construction-time validation class as stride; doc explains the two-lines-of-defense split with the engine).
- **Files:** `thumbnail_image.dart` (+ truncated-data length guard)
- **Commit:** `4d7ed03`

**3. [Rule 3 - Blocking] `ThumbnailEngineFace` seam interface**
- **Found during:** Task 3 implementation
- **Issue:** Plan's Test 1 injects `engine: fakeEngine` via the facade, but `ThumbnailEngine` is `final class` — implementing it outside its library is a compile error; the plan's frozen-API note forbids touching mpv_kit.
- **Fix:** narrow `ThumbnailEngineFace` interface in mpv_thumbnails.dart + `_RealEngineAdapter` composition adapter (public ctor signature unchanged: `MpvThumbnails(Player, {ThumbnailEngine? engine})`); fakes implement the face. `forTesting` injects the events stream + face (the plan's "FakePlayerSeam" materialized as the minimal stream-source seam, Anime4k closure-binding precedent).
- **Files:** `mpv_thumbnails.dart`, `thumbnail_video_test.dart`
- **Commit:** `72efacf`

**4. [Rule 1 - Bug] forTesting ownership flag**
- **Found during:** Task 3 GREEN run
- **Issue:** `_ownsEngine` was only set inside `_attachDefaultEngine()`, which never ran for forTesting-injected faces → facade dispose skipped `engine.dispose` (dispose-count assertion failed).
- **Fix:** `start()` sets `_ownsEngine = true` for the injected-face path (documented: forTesting faces are facade-owned).
- **Files:** `mpv_thumbnails.dart`
- **Commit:** `72efacf`

**5. [Rule 1 - Bug] test-side convergence fixes (GREEN phase)**
- Local `final class` declarations are a parse error → fakes/helpers hoisted to top level (house style per `_MemoryAssetBundle`).
- Broadcast controllers default to **async** delivery → test/fake controllers `sync: true`; facade→test progress assertions use Completer-driven convergence (zero pumping/polling, S5).
- `resolveFirst` helper delivers errors via onError (no rethrow) — the provider failure path test asserts the typed object, not a thrown test body.
- Widget test wraps in `Directionality` (the widget tree in real apps gets it from MaterialApp).
- **Commits:** `69ad6ed`, `72efacf`

### Boundary-notes (rulings applied, not deviations)

- The widget carries `import 'dart:ui' as ui show Image` (type reference only) — the plan Task 3 action explicitly allows this point ("widget 若需 ui.Image 类型引用亦合规，允许点 = 实际需要类型引用者"); `mpv_thumbnails.dart` stays at zero dart:ui imports (gate) and the decode chain stays confined to image/provider files. `thumbnail_image.dart` header prose updated to the ruling-accurate phrasing (commit `56a868f`/`69ad6ed`).
- The `loadBuffer` literal was removed from `thumbnail_image.dart`'s doc header when Task 2's negative gate (`grep -rn "loadBuffer" lib/src/thumbnail/`) came into scope; the verbatim banned list lives in the test header (outside the gated path).

## Auth Gates

None.

## Known Stubs

| Stub | File | Reason | Resolution |
|---|---|---|---|
| Facade warm-fetch/provider fetch pass `timeMs: null`; the committed engine resolves those typed `disposed` until the worker duration preread exists | `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart` (`_warmFetch`/`_fetchForProvider`) + committed `thumbnail_engine.dart` | Intentional D1 shape: the convenience layer sends the engine default; resolution is the engine/worker's job per 34-03's frozen contract | **34-04** fills `MpvWorkerFetchAdapter` + duration preread (engine-side stub already registered in 34-03 SUMMARY / WINDOWS.md row 17 — same resolution) |
| Public-ctor default path (no engine injected) lazily creates a real `ThumbnailEngine` whose default factory is null → all fetches land typed `disposed` | `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart` (`_attachDefaultEngine`) | Same 34-04 handoff; the orchestration face is fully tested through the forTesting seam exactly as the plan specifies | **34-04** wires the default factory |

Both rows are the convenience-layer half of the engine-side stub already registered in `.planning/WINDOWS.md` (row 17); no new register entries needed beyond that linkage — the plan's goal (THMB-07 convenience layer, fake-engine proven) does not depend on them.

## Threat Model Check

All three register rows honored: T-34-05 (typed failure reaches the completer error channel and the widget's typed reason view; zero-exception-penetration asserted in Task 2 Test 2 + widget failure render), T-34-04 (provider holds no byte cache — engine LRU single truth + ImageCache backstop; eviction linkage single-accounting map asserted end-to-end in Task 3 Test 5), T-34-SC (zero new pubspec dependencies; all test doubles hand-written; mockito/mocktail absent). No new trust-boundary surface beyond the plan's `<threat_model>` — widget constructor accepts no builders (Tampering surface unchanged) — no Threat Flags section required.

## Self-Check: PASSED

- Files exist: all 5 created + 1 modified key-files verified on disk (analyzer compiles them; 105 tests run through them).
- Commits exist and are ancestors of HEAD: `af3a5ee`, `4d7ed03`, `56a868f`, `69ad6ed`, `72efacf` (measured `git rev-list --count c967865..HEAD` = 5).
- Ledger `gsd-plan-head-before-34-06` = `c967865…` matches the plan head; `plan_head_after` = `72efacf…`.
- `.gsd/tdd-evidence/34-06/` self-ignored (`git check-ignore` OK).
