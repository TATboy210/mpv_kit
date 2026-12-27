---
phase: 34-thmb
plan: 05
subsystem: mpv_kit thumbnail compat facade + S13 parity evidence
tags: [thumbnail, compat-facade, D10, screenshot-to-file, libjpeg, S13-parity, IShellItemImageFactory, THMB-PROBE]
requires:
  - "34-04 (frozen engine face consumed read-only: ThumbnailEngine public workerFactory seam, ThumbnailWorker interface, never-throw fetch, fitIntoBox/cacheKeyFor — thumbnail_engine.dart internals untouched)"
  - "34-01 (34-DECISIONS §A D10/D11 + §B D12/D15 rows; S1/S6/S7/S10/S11/S12 pinned conclusions the parity record must not contradict)"
provides:
  - "MpvThumbnailCompat — D10 signature verbatim (thumbnailData({video,maxWidth,maxHeight,timeMs=1000,quality=85,format}) -> Future<Uint8List?>), never-throw null conversion, @visibleForTesting lastFailure diagnostic port, per-(format,quality) owned engines, injected-engine ownership rule"
  - "_CompatRelayWorker — the 34-04 mode-A pipeline with the exit swapped to screenshot-to-file + byte relay (probe memo, fitIntoBox, D11 clamp, file-local options start+vf, round-identity guard, quality option direct, mpv_kit_thumb_ temp prefix, five-exit finally delete, hand-written magic + SOF dims validation)"
  - "ThumbnailFormat enum (jpeg/png/webp) — suffix-picks-encoder via screenshot.c ext override; jpeg -> --screenshot-jpeg-quality, webp -> --screenshot-webp-quality, png skipped"
  - "barrel export (only-add) — api_freeze zero drift"
  - "S13 parity cell — three-guard containment (non-Windows pending(hosted) / no-local-media pending(no-local-media) / local capture) + Windows-local six-field capture with PowerShell IShellItemImageFactory side; evidence/parity-windows/ local-only"
  - "measured machine face: the Windows Shell VIDEO thumbnail extractor fails 0x8004B200 at every tier/flag on this machine (image thumbnailer works — sanity clip passes all six fields on both sides); the fragility class the research documented as the downstream's reason to move off Shell extraction"
affects: ["34-07 (example integration: PlaylistSection can mechanically replace flutter_video_thumbnail_plus with compat.thumbnailData; parity machine face available for the numeric-acceptance record)", "user adjudication (shell video extractor face + sharpness/artifacts fields recorded-not-asserted)"]
tech-stack:
  added: []            # zero new dependencies (T-34-SC honored; magic checks are hand-written byte constants)
  patterns:
    - "facade consumes the frozen engine API: one owned engine per (format, quality) wired through the public workerFactory seam — the D3 cache key is frame identity (frozen), so encoding identity rides the engine instance instead of the key"
    - "mode-A round exit swap: screenshot-raw -> screenshot-to-file with the temp file deleted in finally across all five exits (success/write-fail/read-fail/timeout-cancel/dispose) — S11 assertion body, stricter than shader_store's on-Object sweep"
    - "PowerShell capture harness: the COM extraction lives inside the C# helper (PS [ref] binding to a COM-interface out param is unreliable — E_INVALIDARG); engine stats computed first so mechanism fields always have data even when the shell half fails; default (system) Process.run encodings — powershell.exe emits the console codepage (GBK), an explicit utf8 decoder throws mid-stream"
key-files:
  created:
    - packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart
  modified:
    - packages/mpv_kit/lib/mpv_kit.dart (barrel export line only-add + doc entries)
    - packages/mpv_kit/test/thumbnail_test.dart (compat group x6 tests + S13 parity group + helpers; _sofDims hoisted to top level)
key-decisions:
  - "Facade wiring (plan-action reading made mechanical): the engine's public fetch face returns raw RGBA pixels, while the D10 exit needs mpv-encoded bytes — the only zero-dep path is screenshot-to-file on a core holding the frame. Composition: the facade owns ThumbnailEngine instances wired via the PUBLIC workerFactory seam with a private _CompatRelayWorker implementing the frozen ThumbnailWorker interface (resident headless core, D12 round, encoded exit). thumbnail_engine.dart untouched; the facade's thumbnailData is a pure conversion face over engine.fetch."
  - "One owned engine per (format, quality): the D3 key face is frame identity (source|t|box, frozen ruling — no encoding inputs), so a quality/format change must not be served from a frame-identity cache hit. Per-encoding engines keep repeat identical calls on the D3 LRU while making encoding variants genuinely fresh encodes; idle timers reclaim their cores. Injected engines serve every encoding through their own workers (marker-driven validation) — the frame-identity staleness edge for encoding variants applies there and is documented on the constructor."
  - "Plan-text flag-name correction: the API has no SIIGBF_THUMBNAILMEDIUM flag — implemented IShellItemImageFactory::GetImage(SIZE(256,256), SIIGBF_THUMBNAILONLY 0x8 over SIIGBF_RESIZETOFIT 0x0); the ~256 tier rides the requested size (SIIGBF_RESIZETOFIT=0, BIGGERSIZEOK=1, MEMORYONLY=2, ICONONLY=4, THUMBNAILONLY=8, INCACHEONLY=16). The icon fallback (flags=0 on video -> square 256 icon) was measured and deliberately NOT used as parity evidence."
  - "S13 machine face recorded, not fixed: the Windows Shell VIDEO thumbnail extractor fails 0x8004B200 at every tier (96/256/1024) and flag combination (THUMBNAILONLY 8, BIGGERSIZEOK|THUMBNAILONLY 9, INCACHEONLY 16 -> E_FAIL); flags=0 falls back to a square icon (not a thumbnail). The image thumbnailer works through the identical harness (sanity clip: real 144x256 thumbnail, all six fields pass on both sides, montage produced) — the failure isolates to the video extractor, the exact fragility class 34-RESEARCH documents as the downstream app's reason to abandon fc_native_video_thumbnail for direct decode. Engine-side mechanism fields all pass; upright recorded covered-by-S6 per the plan's pre-authorized fallback."
  - "Orchestrator prompt vs plan on file placement: the prompt said the facade goes in mpv_kit_video; the plan frontmatter/files, D5 (compat-class=MpvThumbnailCompat(mpv_kit)) and the explicit prohibition (禁把门面塞进 mpv_kit_video) pin it to packages/mpv_kit — the plan was followed."
metrics:
  duration: 46 min
  completed: 2026-12-13
  tasks: 2
  files: 3
status: complete
commits: 2
plan_head_before: dca2e38d4cfa3a6d25cd8b583f5a345acbd8c729
plan_head_after: 9deef01 (git rev-list --count dca2e38..HEAD = 2)
actuals:
  tokens: 19762        # chars/4 over the realized diff (79049 chars: facade ~700 lines + 44-test file +988 net lines)
  tasks: 2
  commits: 2
---

# Phase 34 Plan 05: THMB Compat Facade + S13 Windows Parity Summary

**One-liner:** `MpvThumbnailCompat` lands the D10 envelope verbatim — `thumbnailData({video, maxWidth, maxHeight, timeMs=1000, quality=85, format})` returns `Future<Uint8List?>` that never throws, with the JPEG written by mpv's bundled libjpeg through a screenshot-to-file relay on a compat relay worker wired through the frozen engine `workerFactory` seam — plus the S13 Windows parity capture: engine-side six parity fields all pass (180x320/320x180 fit faces), while the Shell's video extractor records a machine-level failure face (0x8004B200) with the image-class sanity clip passing all six fields on both sides.

## Per-task commits

| Task | Name | Commit | Files |
| ---- | ---- | ------ | ----- |
| 1 | MpvThumbnailCompat facade — D10 signature, screenshot-to-file relay worker, null conversion + barrel line (TDD RED->GREEN) | 654fb85 | thumbnail_compat.dart (new), mpv_kit.dart, thumbnail_test.dart |
| 2 | S13 system-thumbnail parity — three-guard containment + Windows-local six-field capture + montage (local evidence) | 9deef01 | thumbnail_test.dart |

## Gate results (run before each commit)

| Gate | Command | Result |
|---|---|---|
| Task 1 RED | `dart test test/thumbnail_test.dart --plain-name "compat facade"` | **compile red** — `MpvThumbnailCompat`/`ThumbnailFormat` not found (planned face); log archived `.planning/tmp/p34-05-red.log` (local, gitignored) |
| Task 1 tests | `dart test test/thumbnail_test.dart` | **43/43 green** (37 baseline + 6 compat); quality passthrough recorded q50=4833B vs q85=8082B, residue 0 |
| Task 1 analyze | `dart analyze --fatal-infos` | No issues found (after fixing 3: unused `_slot`/`_loadfileCount`, one interpolation brace) |
| Task 1 barrel gate | `grep -c "export 'src/thumbnail/thumbnail_compat.dart'" lib/mpv_kit.dart` | **1** PASS |
| Task 1 dep gate | `grep -rn "package:crypto\|package:image" lib/src/thumbnail/ \| wc -l` | **0** PASS (T-34-SC: magic checks are hand-written bytes) |
| Task 1 protected surface | `git diff -- core/ player/ ffi/ api_freeze_test.dart .github goldens` | **empty (zero-diff)** |
| Task 1 api_freeze | `dart test test/api_freeze_test.dart` | **passed** (zero drift) |
| Task 1 full suite | `dart test` (one-shot) | **324 passed / 17 skipped / 1 failed** — the only failure is `dispose_probe_test.dart` (WINDOWS #16 baseline: ten-segment subprocess collection below the 12-row floor on this machine; proven pre-existing 34-02/34-04; excluded from gate accounting; file untouched) |
| Task 2 analyze | `dart analyze --fatal-infos` | No issues found |
| Task 2 tests | `dart test test/thumbnail_test.dart` | **44/44 green** (parity cell one-shot) |
| Task 2 containment gates | `grep -c "pending(no-local-media)"` / `grep -c "pending(hosted)"` | **2 / 2** (code + group doc) PASS (verify needs >= 1) |
| Task 2 parity capture | `dart test --plain-name "parity"` | **green** — engine mechanism asserts pass; shell video face recorded; sanity clip six-field pass |
| Final api_freeze | `dart test test/api_freeze_test.dart` | **passed** (zero drift) |
| Protected surface final | `git status -- core/ player/ ffi/ .github goldens dispose_probe_test.dart mpv_kit_video` | **zero-diff** |

## D10 signature comparison (mechanical-replacement check — plan verification item)

| Item | flutter_video_thumbnail_plus (downstream call face) | MpvThumbnailCompat (this plan) | Verdict |
|---|---|---|---|
| Return type | `Future<Uint8List?>` | `Future<Uint8List?>` | verbatim |
| `video` | `video: filePath` (required String) | `required String video` | verbatim |
| `maxWidth/maxHeight` | `maxWidth: 320, maxHeight: 320` (int?) | `int? maxWidth, int? maxHeight` | verbatim |
| `timeMs` | `timeMs: 1000` | `int timeMs = 1000` (default) | verbatim default |
| `quality` | `quality: 85` | `int quality = 85` (default) | verbatim default |
| `imageFormat: jpeg` | enum ImageFormat.jpeg | `ThumbnailFormat format = ThumbnailFormat.jpeg` (default) | verbatim default (renamed type per D10) |
| Failure semantics | app wraps try/on Exception -> null | never throws, null on every failure (typed reason on `lastFailure`) | semantics-equal, throw-free by contract |

Mechanical replacement: `FlutterVideoThumbnailPlus.thumbnailData(video: p, imageFormat: ImageFormat.jpeg, maxWidth: 320, maxHeight: 320, timeMs: 1000, quality: 85)` -> `compat.thumbnailData(video: p, maxWidth: 320, maxHeight: 320)` — jpeg/timeMs/quality are the defaults.

## What Was Built

- **`thumbnail_compat.dart`** (new, pure Dart + dart:io — zero Flutter, freeze-invisible, the thumbnail directory's second dart:io import point beside thumbnail_cache.dart): `enum ThumbnailFormat` + `final class MpvThumbnailCompat`. The facade's `thumbnailData` is a pure conversion face over `engine.fetch`: Success -> magic check per the success's format marker + minimal SOF scan against the box -> `Uint8List`; Failure/any throw -> `null` with the typed D9 reason on `@visibleForTesting lastFailure` (null 不吞诊断). `dispose()` is idempotent and disposes only owned engines (injected engines are caller-owned — Anime4k store convention).
- **`_CompatRelayWorker`** (private, implements the frozen `ThumbnailWorker`): the 34-04 mode-A pipeline re-derived for the encoded exit — probe memo (dims+duration per source, post-RESTART duration read), D9 pre-classification, `fitIntoBox`, D11 clamp, main loadfile carrying `start=<sec>,vf=scale=w=W:h=H` as **file-local options** (the 34-04 measured basis), manual subscriptions + END_FILE(stop)-ignore + round-identity guard, quality option write (runtime-writable per A8; png skipped), `screenshot-to-file` into `Directory.systemTemp` under the `mpv_kit_thumb_$pid.$seq.<ext>` prefix (shader_store convention), read bytes, hand-written magic validation (jpeg FF D8/FF D9 + SOF dims == fit box; png 89504E47; webp RIFF....WEBP), trailing stop, **five-exit finally delete**. The engine keeps owning queue/semaphore/timeout/cancel/D3-cache.
- **Compat test group** (6 tests, schema thmb-compat-1 ×7 rows): D10 shape (320 box, SOF fit, magic), defaults (video-only call), failures -> null (corrupt/missing/networkStream with typed lastFailure), five-exit zero residue + quality passthrough (two engines, recorded-not-asserted), lifecycle (double dispose + post-dispose null), injected-seam (fake failure -> null / fake jpeg -> bytes).
- **S13 parity cell** (1 test, three-guard containment, schema thmb-parity-1): guard 1 non-Windows -> `pending(hosted)` record row; guard 2 gitignored route_samples probe -> `pending(no-local-media)` record row (gated windows CI legs structurally record-only — zero PowerShell, zero assertions); guard 3 local capture: portrait MJPG AVI fixture built in-test (engine stills from the transpose lavfi source wrapped in a hand-written RIFF/MJPG AVI — local temp only), engine capture via the facade, shell capture via single-shot PowerShell `IShellItemImageFactory::GetImage`, six parity fields in checklist key order, montage + `parity-fields.md` written to `evidence/parity-windows/` (local-only, not committed).

## S13 six-field parity record (full transcription — plan verification item)

Evidence: `evidence/parity-windows/` (engine-portrait.jpg 4115B, engine-h264.jpg 8041B, shell-sanity.png, montage-sanity.png, parity-fields.md — local-only, 不入库不进 golden).

| clip | field | engine | shell |
|---|---|---|---|
| portrait-mjpg-avi | notBlack | pass(55) | n/a(shell-extract-fail) |
| portrait-mjpg-avi | aspectFit | pass | n/a(shell-extract-fail) |
| portrait-mjpg-avi | upright | pass | covered-by-S6 |
| portrait-mjpg-avi | colorRange | covered-by-S7 | n/a(shell-extract-fail) |
| portrait-mjpg-avi | neverUpscale | pass(180x320) | n/a(shell-extract-fail) |
| portrait-mjpg-avi | artifacts | recorded-not-asserted(q85, 4115B) | fail(0x8004B200) |
| h264-8bit | notBlack | pass(128) | n/a(shell-extract-fail) |
| h264-8bit | aspectFit | pass | n/a(shell-extract-fail) |
| h264-8bit | upright | dims-visual | covered-by-S6 |
| h264-8bit | colorRange | covered-by-S7 | n/a(shell-extract-fail) |
| h264-8bit | neverUpscale | pass(320x180) | n/a(shell-extract-fail) |
| h264-8bit | artifacts | recorded-not-asserted(q85, 8041B) | fail(0x8004B200) |
| portrait-image-sanity | notBlack | pass(55) | pass(55) |
| portrait-image-sanity | aspectFit | pass | pass |
| portrait-image-sanity | upright | pass | pass |
| portrait-image-sanity | colorRange | covered-by-S7 | endpoints-recorded |
| portrait-image-sanity | neverUpscale | pass(180x320) | pass(144x256) |
| portrait-image-sanity | artifacts | recorded-not-asserted(q85, 4115B) | recorded-not-asserted(256-tier png) |

Field verdicts vs the S1/S6/S7 pinned conclusions: **no contradiction** — engine notBlack/aspect/upright/never-upscale all pass on the constructed clips (t=1000ms lands the bright portrait frame, not the black frame 0 — the time-point face S2a/S10 pinned); colorRange is covered-by-S7 (endpoints pinned on the lavfi range variants). The engineDims faces are exactly the fit math (360x640 -> 180x320; 640x360 -> 320x180).

**Machine face for user adjudication (recorded, not auto-reworked — 裁决边界逐字):** the Windows Shell VIDEO thumbnail extractor fails `0x8004B200` at every tier (96/256/1024) and flag combination (THUMBNAILONLY 8 / BIGGERSIZEOK|THUMBNAILONLY 9 / INCACHEONLY 16 -> E_FAIL) on this machine; flags=0 falls back to a square icon (measured 256x256 for a 16:9 video — an icon, not a thumbnail, deliberately not used as evidence). The IMAGE thumbnailer works through the identical harness (sanity clip: real 144x256 thumbnail, six-field pass on both sides, montage produced — engine and shell render the identical red-right portrait content). The failure isolates to the video extractor — the same fragility class 34-RESEARCH documents as the downstream app's reason to abandon `fc_native_video_thumbnail` (cache misses / `WTS_E_FAILEDEXTRACTION`) for direct decode. Field-level fail disposition per plan: shell-side system behavior is recorded; no engine mechanism defect exists to halt on.

## Deviations from Plan

### Auto-fixed issues (Rules 1-3)

**1. [Rule 1 - Bug] Facade-level timeout removed (self-caught at GREEN)**
- **Found during:** Task 1 implementation review
- **Issue:** the first facade draft wrapped `engine.fetch` in `.timeout(30s)` — a second timer face duplicating the engine's `requestTimeout` (S5: the engine's timeout is the only bound; a facade timeout would settle a copy while the round runs on).
- **Fix:** removed; the facade adds no timer faces.
- **Files modified:** thumbnail_compat.dart
- **Commit:** 654fb85

**2. [Rule 1 - Bug] PowerShell capture harness: encoding + COM binding faces**
- **Found during:** Task 2 first local run (engine stats empty, `engine=fail(-1)`)
- **Issue:** (a) `Process.run(..., stdoutEncoding: utf8)` crashed mid-stream — powershell.exe emits the console codepage (GBK on this machine), not UTF-8; (b) PowerShell's `[ref]` binding to a COM-interface out parameter (`SHCreateItemFromParsingName(... out IShellItemImageFactory)`) throws E_INVALIDARG — "值不在预期的范围内".
- **Fix:** default (system) Process.run encodings; the extraction moved inside the C# helper (`GetThumbnailHbitmap` — the MS-documented pure-C# marshaling pattern), so PS only receives the HBITMAP; engine stats computed FIRST so the mechanism fields always have data even when the shell half fails.
- **Files modified:** thumbnail_test.dart (generated PS script)
- **Commit:** 9deef01

**3. [Rule 1 - Bug] Mechanism assert shape (literal equality vs annotated value)**
- **Found during:** Task 2 second local run (`pass(180x320)` != `'pass'`)
- **Issue:** the never-upscale verdict carries its dims annotation; the assert used literal equality.
- **Fix:** `startsWith('pass')` for the (e) assert.
- **Files modified:** thumbnail_test.dart
- **Commit:** 9deef01

**4. [Rule 3 - Blocking] Compat relay worker slot/counter fields**
- **Found during:** Task 1 analyze (unused-field warnings would fail `--fatal-infos`)
- **Issue:** the replicated worker carried the adapter's `slot`/`_loadfileCount` bookkeeping without the adapter's observation ports.
- **Fix:** removed both (the pre-load reject classification is behaviorally proven through the facade's networkStream null face; the zero-loadfile port stays on the adapter's own test seam where it is asserted).
- **Files modified:** thumbnail_compat.dart
- **Commit:** 654fb85

### Plan-text corrections (documented, intent preserved)

**5. SIIGBF_THUMBNAILMEDIUM does not exist** — the plan/research name a flag the API never had; implemented `GetImage(SIZE(256,256), SIIGBF_THUMBNAILONLY 0x8)` (the Explorer cache-miss extraction face at the ~256 tier). Recorded in key-decisions.

**6. The parity cell did not pre-exist in thumbnail_test.dart** — the executor prompt described the three-segment containment as already present ("checker-fixed"); the file had no parity group (verified by grep). Implemented per plan Task 2 verbatim (guards 1/2/3 in the stated order); no hosted leg was forced (guards return before any PowerShell call).

### Design notes (within plan authority, recorded for review)

**7. Engine-face composition for the bytes exit** — the engine's public `fetch` returns raw RGBA (`MpvThumbnailSuccess.screenshot`), so the D10 encoded exit cannot come from the existing worker round. The composition uses ONLY public API: the facade owns engines wired via the public `workerFactory` seam with a private worker implementing the frozen `ThumbnailWorker` interface (the mode-A round replicated with the exit swapped — the pipeline shape 34-RESEARCH prescribes: "内部复用同一 worker/mode-A 管线，仅出口改 screenshot-to-file 中继"). `thumbnail_engine.dart` internals untouched. Consequence: the D3 cache key (frame identity, frozen) carries no encoding inputs — solved by one owned engine per `(format, quality)` (repeat identical calls still hit the D3 LRU; encoding variants get fresh encodes; idle timers reclaim their cores). The injected-engine seam keeps marker-driven validation and documents the frame-identity staleness edge for encoding variants.

## Auth Gates

None — no authentication was required anywhere in the plan.

## Known Stubs

None — every plan truth has a fixed assertion or an honest recorded row; no placeholder/TODO patterns in the modified files. The shell video-extractor machine face is recorded evidence (system behavior), not a code stub; `evidence/parity-windows/` is intentionally untracked per the plan prohibition (local-only, outside .gitignore semantics).

## Self-Check: PASSED

- `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart` — FOUND (MpvThumbnailCompat + ThumbnailFormat + relay worker; analyze clean)
- `packages/mpv_kit/lib/mpv_kit.dart` — FOUND (barrel export line, only-add)
- `packages/mpv_kit/test/thumbnail_test.dart` — FOUND (44 tests: 37 baseline + 6 compat + 1 parity; THMB-PROBE thmb-compat-1 ×7 + thmb-parity-1 ×4)
- Commits 654fb85 / 9deef01 — both ancestors of HEAD (verified below)
- `evidence/parity-windows/parity-fields.md` — FOUND (local-only; montage renders identical red-right portrait content on both sides)
- Protected surface zero-diff (core/player/ffi/api_freeze/.github/goldens/mpv_kit_video/dispose_probe untouched); 34-DECISIONS.md untouched (禁改 honored)
