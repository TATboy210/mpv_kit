# Pitfalls Research

**Domain:** Adding vendor downgrade + Anime4K + playlist API + RE investigation to an existing Flutter/libmpv plugin (mpv_kit, milestone v0.1.8)
**Researched:** 2026-11-29
**Confidence:** HIGH (grounded in the repo's own gates, vendored mpv docs in both target trees, CI fixtures, and the local v0.42.0 checkout; web sources MEDIUM due to search rate limits — see Sources)

**Phase shorthand used below** (suggested ordering for the roadmap, not yet assigned):

| Phase | Feature | Content |
|-------|---------|---------|
| P1 | VENDOR-01 | Downgrade `native/mpv` to official v0.42.0, restore patch set, rebuild bundle |
| P2 | LCYC-01 | RenderBackend golden re-verification + baselines on the new vendor base |
| P3 | PLIST-01 | High-level playlist API |
| P4 | A4K-01 | Anime4K integration (all backends, user toggle) |
| P5 | RESZ-01 | RE investigation of the prebuilt mpv.exe (investigation only) |
| P6 | LEGAL-01 | NOTICE/legal audit + release (spans P4/P5 outputs) |

---

## Critical Pitfalls

### VD-1: Reapplying the *current* patch set to v0.42.0 instead of restoring the v0.42.0-era patch set

**What goes wrong:**
The 2026-11-24 rebase to master snapshot v0.42.0-228 rewrote patch 0004 down to a small form (ACTIVE_RENDERER report + DRM render-node registration) *because upstream absorbed the gpu-next render backend* (commits 2026-11-12..17, after the v0.42.0 tag of 2026-11-04). On the v0.42.0 release tag those upstream commits do not exist. If the downgrade starts from the current 8-patch set and "re-explains" failures hunk by hunk, weeks are lost; worse, a partially-ported 0004 applies "cleanly" (GNU patch tolerates offsets) and fails only at runtime: the D3D11 gpu-next branch is missing, so the Windows backend fails `render_init`; the `MPV_RENDER_PARAM_ACTIVE_RENDERER` report goes unanswered, so `controller.reason` loses its prefix and the frozen goldens drift.

**Why it happens:**
The repo's own history contains the correct answer. UPSTREAM.md records that the previous base *was* the v0.42.0 release tag with **seven** patches (0001–0004, 0006, 0007, 0008), independently re-verified byte-for-byte against the official tarball (sha256 `bcfebbfa2b…0dd`), and shipped as the v0.1.3 bundles. 0012 (libdrm floor) exists only because 0.43-dev raised the libdrm requirement. People forget that a downgrade to a previously-validated base is a *restore*, not a *rebase*.

**How to avoid:**
- Restore the v0.42.0-era patch files from git history (the pre-2026-11-24 versions of 0001/0004/0008; 0012 dropped) instead of editing the current ones.
- First gate after restore: `bash tools/check_patches.sh` must print `PATCH-DRIFT OK base=<v0.42.0 tag> patches=7`. The gate accepts both `MPV_VERSION` forms (release `0.42.0` → tag `v0.42.0`; git describe → commit), so no checker change is needed — verified in `tools/check_patches.sh:8-45`.
- Keep 0008 only if its stamp hunk still has purpose (a release checkout already carries `0.42.0` in `MPV_VERSION` — verified in the local checkout; the stamp becomes an identity edit). Decide drop-vs-keep explicitly; do not leave a no-op patch whose context will fuzz on the next rebase.
- Record the downgrade in `UPSTREAM.md` as a first-class entry, including *what comes back* (see VD-5).

**Warning signs:**
`render_vk_smoke_drm` failing on all Linux/macOS CI jobs (the exact signature of the missing DRM registration in the 2026-11-24 rebase); `controller.reason` missing the `d3d11 (gpu-next)` / gpu-next prefix; Windows integration tests failing at `create` with `render_init`.

**Phase to address:** P1.

---

### VD-2: Render API surface flip — `MPV_RENDER_PARAM_RENDERER` disappears and the default renderer reverts to gpu

**What goes wrong:**
Client API 2.7 (0.43-dev) added `MPV_RENDER_PARAM_RENDERER` (char*, `"gpu-next"`/`"gpu"`) and made gpu-next the **default** renderer (`DOCS/client-api-changes.rst` in the vendored tree). Client API 2.6 (v0.42.0) has neither: selection at v0.42.0-era goes through patch 0001's private-range params (the retired `MPV_RENDER_PARAM_VULKAN_RENDERER`, `0x6d6b…`), and the upstream default is gpu. Two failure shapes:
1. Dart `bindings.dart` / native code passing `MPV_RENDER_PARAM_RENDERER` against a 2.6 binary → invalid-parameter at `mpv_render_context_create` → loud `render_init` failure everywhere (annoying but caught), or a silently ignored param depending on path.
2. The dangerous one: any code path that relied on the *default* being gpu-next silently renders through **gpu** on the downgraded bundle. Structurally everything passes; pixel behavior, hook availability, and shader-cache behavior (see A4K-4) change underneath the frozen goldens.

**Why it happens:**
CONCERNS.md already flags that `bindings.dart:214-217` carries `MPV_RENDER_PARAM_RENDERER`; the constant is also documented in the public render-param doc block (bindings.dart:123-197). Code written during the weeks on 0.43-dev absorbs the new default without noticing.

**How to avoid:**
- Treat "renderer selection is explicit at every backend" as a project invariant — never rely on the upstream default, on any vendor base.
- Revert the bindings to the private-range param set that matches the restored 0001/0004 (v0.42.0-era), in the same commit as the vendor swap; keep both param sets documented so the next upgrade is a diff, not an archaeology dig.
- Assert the renderer in CI, not just backend reachability: the forced-backend matrix (`MPV_KIT_VIDEO_API` + `MPV_KIT_EXPECT_REASON_PREFIX`, already present in `tools/backend_matrix.sh` and `example/integration_test/d3d11_backend_test.dart`) must assert the *reason string* (gpu-next vs gpu) on every target, so a silent default flip is loud.
- Do not touch `MpvVideoBackend`/reason constants (ADR 0004 freeze) — the fix lives in selection code, not the public surface.

**Warning signs:**
Backend matrix green but pixel/golden diffs vs P2 baselines; `reason` strings say gpu where gpu-next is expected; render-smoke tests pass while visual QA drifts.

**Phase to address:** P1 (bindings/selection), verified in P2 (goldens + reason assertions).

---

### VD-3: CI fixture and guard drift on the API version (2.7 → 2.6)

**What goes wrong:**
`.github/workflows/native-verify.yml:400` sets `MPV_KIT_EXPECT_LIBMPV_API: '2.7'`; `example/integration_test/real_plugin_test.dart:166-171` consumes it as a floor guard ("only guards against an older libmpv"). After the downgrade, every bundle-based CI job fails this assertion — a wall of red that masks the *real* regressions VD-1/VD-2 would otherwise surface. Conversely, "fixing" the number in the wrong direction (2.6 → 2.7) or updating a different guard (`MPV_KIT_REQUIRE_LIBMPV`) silently re-allows stale libs.

**Why it happens:**
The fixture is one string in one workflow; the vendor swap commit touches dozens of files and the fixture is easy to miss or easy to fat-finger. The project's own history (Phase 1 misclassifying runnable tests as "environment-limited") shows guard drift gets rationalized fast.

**How to avoid:**
- Change `'2.7'` → `'2.6'` in the same commit as the vendor tree swap; add a startup assertion comparing the runtime `mpv-version` against the expected form (bare `0.42.0` for release builds vs describe form) so the binary under test can never silently mismatch the fixtures.
- Grep-first: `grep -rn "2\.7\|MPV_KIT_EXPECT_LIBMPV_API" .github/ example/ tools/ packages/` before the swap to enumerate every place the API version or version-string shape is assumed.

**Warning signs:**
Mass red in `native-verify.yml` from version-guard failures while patch-drift is green; tests being skipped via `MPV_KIT_REQUIRE_LIBMPV` in CI logs.

**Phase to address:** P1.

---

### VD-4: Version-string-form assumptions (release tag vs master describe) in stamp/checker/pin code

**What goes wrong:**
Master-snapshot bundles report `mpv-version` = `v0.42.0-228-g35efcf53d` (stamped by patch 0008); downgraded bundles report `0.42.0`. `tools/check_patches.sh` handles both forms — but the *other* consumers of version strings do not necessarily: the bundle stamp trust rules (quick 261031-wrf: stamp trusted only when the MANIFEST libraries are complete), the pin-freshness CI check, `bundles.dart` (still pinned `v0.1.5` = master-snapshot bundles, CONCERNS #8), and any test that regexes a describe-shaped version. A test expecting `^v0\.42\.0-\d+-g` fails against `0.42.0`; a checker expecting a bare version fails against describe output from a *system* libmpv found on PATH (this repo already had exactly that false positive, documented in UPSTREAM.md).

**Why it happens:**
Version strings flow through three layers (vendored `MPV_VERSION` → runtime property → bundle stamp/pin) with different trust rules at each; a downgrade changes the shape at all three simultaneously.

**How to avoid:**
- Inventory all version-string consumers before the swap: `grep -rn "mpv-version\|MPV_VERSION\|bundleTag\|0\.42\.0" tools/ packages/mpv_kit_libs/ packages/mpv_kit/test/ .github/`.
- Normalize at the boundary: one helper that parses both forms (the check_patches.sh parser is the model); tests assert on parsed (major, minor, describe?) not on raw strings.
- Regenerate the bundle pin as part of the release step (the manual `tools/pin_bundles.dart` step is exactly where CONCERNS #8 says pins silently go stale). Keep the WR-01 rule: stamp trusted only with a complete MANIFEST — the downgrade must not relax it.

**Warning signs:**
Pin-freshness CI failures; a runtime `mpv-version` of `0.42.0-UNKNOWN` (stamp not applied) or a describe string inside a release bundle; stamp considered trusted on an incomplete MANIFEST.

**Phase to address:** P1 (inventory); pin regeneration closes in P6 (release).

---

### VD-5: Silently giving back post-0.42.0 behavior — and not writing down what changed

**What goes wrong:**
The downgrade gives back 228 commits of master. Verified good news: the `interface-changes.rst` 0.43.0 section in the vendored tree is **empty** — the property/command surface is identical between v0.42.0 and v0.42.0-228, so Dart-side option/property code loses nothing. But non-interface behavior changes silently revert: gpu-next defaults (VD-2), upstream's `mppl_video` shader-cache attachment on the gpu-next path (reverting cache ownership to patch 0003's older form — see A4K-4), and ~2 months of video/out fixes (d3d11 swapchain, presentation). Long-run memory behavior also differs by version (upstream issue #15099 "Memory leak starves playback" lineage: gpu-next loop memory growth on large videos) — the 4K 30-min endurance baseline must be re-established on the new core, not assumed from Phase 4/17.

**Why it happens:**
"Downgrade to a tag we already shipped" feels like a no-op, so nobody re-baselines. The v0.1.3-era equivalence proof (tarball + 7 patches == vendor, Linux bundles byte-identical to v0.1.1) covers the *vendor tree*, not the *Dart/native code that has since drifted toward 2.7 assumptions*.

**How to avoid:**
- Diff `v0.42.0..v0.42.0-228` restricted to `libmpv/` and `video/out/`; write the delta into UPSTREAM.md as "what the downgrade gives back" (expected: render API selection/default; mppl_video cache; misc video/out fixes; no property/command changes).
- Re-run the benchmark + 4K 30-min endurance gates in P2 against the downgraded bundle before P4/P5 build on it; compare against Phase 4/17 recorded baselines with expected noise bands.
- Re-run the gpu-next regression suite (REBASE-02 pattern from v2.0) — the gpu-next path is the one whose support code changed most.

**Warning signs:**
Shader-cache misses that did not occur on master bundles; small steady-state memory or dropped-frame deltas in endurance runs; any Dart code path feature-probing "supports MPV_RENDER_PARAM_RENDERER" (should not exist against a pinned vendor).

**Phase to address:** P1 (diff + doc), P2 (re-baseline).

---

### A4K-1: Anime4K silently no-ops on software fallback (and the user gets zero feedback)

**What goes wrong:**
mpv's render API "sw" renderer has no gpu shader pipeline — `glsl-shaders-*` are silently ignored. mpv_kit's auto fallback chain is vulkan/gpu-next → software (Linux: opengl → vulkan → software). A user toggles Anime4K ON on a machine that fell back to software (the GTX 960 + iGPU laptop did exactly this before Phase 14), and *nothing happens*: no error, no event, no difference. This is the single most likely "feature is broken" report from this milestone.

**Why it happens:**
The toggle sets mpv options; mpv accepts them regardless of renderer; only the *renderer identity* (reported via patch 0004's ACTIVE_RENDERER answer → `controller.reason`) knows the truth. The project's history shows silent degradation is the default failure mode it fights (secure guards, STAB-04 strict create validation exist for this reason).

**How to avoid:**
- Gate the toggle on the current renderer: when `reason` reports software (or the backend is unknown), the Anime4K API must surface "unsupported on the active renderer" through the typed API rather than setting options that will be ignored.
- Document the constraint in the API docs: Anime4K requires a gpu/gpu-next renderer; software fallback is unsupported by design (CPU render at 4K is already not viable — CONCERNS).
- Do not add renderer detection heuristics in Dart beyond the existing reported reason — that is exactly what patch 0004's report exists for (VD-2 must not break it).
- CI: one matrix leg asserting the *toggle* on a forced-software run reports unsupported instead of silently succeeding.

**Warning signs:**
Users: "I enabled Anime4K and see no difference." Logs: `softwareFallback` events near the toggle; `reason` starting with `software`.

**Phase to address:** P4 (API design); depends on P1 keeping the reason report intact (VD-2).

---

### A4K-2: Shader file paths break on Windows (config-dir resolution, comma lists, spaces, asset extraction)

**What goes wrong:**
Four separate path traps, all real for this repo:
1. mpv resolves `--glsl-shaders` paths (and `~~` expansion) against the mpv **config directory**; mpv_kit runs with `config=no` (secureDefaults, mpv.dart:111-118) and no meaningful config dir, so relative or `~~/…` paths fail on all platforms.
2. `--glsl-shaders` is a **path list option — comma-separated** (vendored options.rst, "List Options"). Passing the whole mode chain as one option string breaks on any path containing a comma, and spaces in extracted-asset paths (e.g. `C:\Users\First Last\…`) must survive list parsing.
3. Flutter ships the .glsl files as assets — they are inside the pub package, not on disk where mpv can read them; they must be extracted to a real filesystem path at runtime (first use, per app run).
4. Backslash vs forward slash: mpv on Windows accepts both, but mixing backslashes into comma-joined list strings invites escaping bugs — forward slashes everywhere is the safe form.

**Why it happens:**
Anime4K's upstream instructions are written for desktop mpv users (`glsl-shaders-append="~~/Anime4K_…glsl"` in input.conf, with `~~` = config dir). Transcribing those into a libmpv embed with no config dir fails in a way mpv reports only once in a log line.

**How to avoid:**
- Ship Anime4K .glsl as Flutter assets; extract on demand via `rootBundle` → app-support/cache dir; assert extraction succeeded.
- Always pass **absolute, forward-slash** paths; apply shaders **one `glsl-shaders-append` per file** (never the comma list form); clear with `glsl-shaders-clear` before applying another mode.
- Verify load success by reading mpv log output for the shader-load/hook-registration lines (there is no return value on the option path); expose a typed error if the log shows a failed load.
- Add an integration test on Windows with a profile path containing a space (copy the shaders to a spaced path in CI).

**Warning signs:**
mpv log: shader file open failures; Anime4K toggle "succeeds" but hook metadata never registers; works on CI (`D:\a\_work\…`, no spaces) but not on real user machines.

**Phase to address:** P4.

---

### A4K-3: Per-backend GLSL dialect and compile differences (gpu-next/Vulkan/D3D11 vs gpu/OpenGL), pinned toolchain included

**What goes wrong:**
Anime4K runs through mpv's user-shader hook API, whose syntax is shared, but the compile path is not: on gpu-next over Vulkan (Windows/Linux) and over D3D11 (Windows native backend), GLSL is translated to SPIR-V via glslang/shaderc — stricter than the desktop GL consumed directly by the Linux OpenGL backend (gpu renderer). Consequence: a chain that loads on one backend can fail to compile, or compile and render artifacts, on another. mpv_kit also pins shaderc/SPIRV-Cross in `deps.sh` — upstream Anime4K issues are reported against whatever shaderc distros ship, not against this repo's pins. The milestone's own matrix makes this worse: Windows D3D11 = gpu-next, Windows Vulkan = gpu-next, Linux GL = **gpu** — both renderers are live in the six-target matrix, so "tested on Windows" does not cover the Linux dialect.

**Why it happens:**
Hook availability and pass ordering differ subtly between vo=gpu and vo=gpu-next (libplacebo-based); driver-specific Anime4K workarounds accumulate upstream over time; CI currently proves *rendering* per backend but never proves *shader loading* per backend.

**How to avoid:**
- Pin Anime4K to an upstream release tag (MIT — attribution goes in NOTICE per LEGAL-01), record the tag.
- Add a shader compile/load smoke test to the existing backend matrix: force each renderer (`MPV_KIT_VIDEO_API`: vulkan/gpu-next, d3d11/gpu-next, linux opengl/gpu) *including on llvmpipe/lavapipe CI runners* (compilation does not need a real GPU), assert the hook graph registers (log scan) and a frame renders.
- Test against the pinned shaderc/SPIRV-Cross versions, not "whatever worked on my desktop mpv".

**Warning signs:**
Compile errors on exactly one renderer; halos/banding on gpu-next but not gpu (or vice versa); upstream Anime4K issues mentioning specific driver/shaderc versions.

**Phase to address:** P4.

---

### A4K-4: First-use hitching and shader-cache ownership that differs between master bundles and downgraded bundles

**What goes wrong:**
Compiled-shader caching matters precisely on D3D11/Vulkan (GLSL→SPIR-V, per vendored docs: `--gpu-shader-cache` default yes; `--gpu-shader-cache-dir` exists in v0.42.0 — verified in the local tree). Two repo-specific traps:
1. **Cache ownership changes with the vendor downgrade.** On 0.43-dev, upstream `mppl_video` attaches its own cache on the gpu-next path (UPSTREAM.md, 2026-11-24 entry); on 0.42.0 that code does not exist and patch 0003's older form (vo_gpu_next double-attach-guard era) becomes the only gpu-next cache. Expectations tuned on master-snapshot bundles silently lose caching after the downgrade.
2. **Hitch profile.** Without a warm cache, first playback and every mode switch (A→B→C rebuilds the hook graph) pays a compile stall (hundreds of ms is normal for CNN chains); on gpu-next the cache self-cleans entries older than 24h above 128 MiB, so "worked yesterday, hitches today" is real.

**Why it happens:**
Shader compilation happens on first frame with the shader active — exactly the moment a user is watching. The repo already has a lesson here (PROJECT.md: the "system libmpv lacks gpu-shader-cache-dir" exploration false-positive; shader-cache tolerance for stripped builds added in v1.0 Phase 3).

**How to avoid:**
- Explicitly set `gpu-shader-cache-dir` to the app's cache directory (never rely on `~/.cache/mpv` defaults in a Flutter app); keep the existing stripped-build tolerance path; choose a stable (not per-session) directory so the cache survives app restarts.
- After the downgrade, re-verify patch 0003 actually attaches on both gpu and gpu-next paths (a one-line log assertion in the render smoke tests).
- Measure the hitch: first-frame and toggle-switch latency, cold and warm cache; warm up modes off-screen during idle only if measurements demand it.
- After VD-2, note that on 0.42.0 the D3D11 backend is gpu-next too — cache behavior must be checked on the D3D11 path, not just Vulkan.

**Warning signs:**
200–800 ms stall on the first frame after toggling; cache dir empty after playback; identical hitch on every run (cache never written or never read).

**Phase to address:** P2 (baseline the hitch on the new vendor base), P4 (implementation + mitigation).

---

### A4K-5: Performance cliffs — Mode C at 4K, and the machines this project actually supports

**What goes wrong:**
Anime4K mode C (denoise + upscale CNN) is the heaviest chain; upstream benchmarks are Vega64-class with UL variants at 1080p→4K. The repo's validated hardware spans RTX 4060 (fine) down to GTX 960M (already drops 3.5% frames on d3d11 *without* shaders) and llvmpipe/lavapipe CI (software Vulkan — shaders compile but run on CPU). Enabling heavy modes by default, or enabling at all on weak GPUs, converts a zero-dropped-frame player into a slideshow. Nothing in today's CI measures shader cost: the endurance gates run shader-free.

**Why it happens:**
Anime4K's value proposition invites "on by default"; upstream docs assume desktop-mpv users who read GPU-tier guidance; an embedder must make the tier decision programmatic.

**How to avoid:**
- Default OFF; expose explicit mode selection (A/B/C tiers) as the milestone requires, and document per-mode GPU expectations (1080p-source → 4K-display target).
- Use existing dropped-frame telemetry as the runtime guard: when dropped-frame counters exceed threshold with shaders active, emit an honest additive event (the `softwareFallback` pattern) and/or suggest a lighter mode — never silently downgrade.
- Add one shader-enabled endurance gate before release: RTX 4060, 4K, mode A (not C), 30 min, drop-frame budget recorded; treat mode C as user-opt-in with no support guarantee below Vega64-class.
- Apply the Phase 12/17 lesson: measure once on the *worst supported* GPU class you claim to support (GTX 960M is in the project's own fleet).

**Warning signs:**
GPU utilization pegged at 100% with shaders on; avsync drift or dropped frames appearing only with a mode active; "fine on RTX 4060" used as the only evidence.

**Phase to address:** P4.

---

### A4K-6: HDR / 10-bit expectations ("why does Anime4K look wrong on my HDR file?")

**What goes wrong:**
Anime4K is developed and tuned for SDR 8-bit anime (native 1080p h.264/h.265). On 10-bit and HDR (PQ/HDR10) content the hook placement and working color domain differ; output can look washed out, oversharpened, or simply be unvalidated. Users will enable it globally and file bugs against HDR playback.

**Why it happens:**
The shader chain hooks the render pipeline regardless of content type; nothing in mpv stops a user shader from running on PQ-encoded or wide-gamut intermediate textures, and Anime4K upstream makes no HDR claims.

**How to avoid:**
- Scope the contract explicitly: supported = SDR 8-bit content. Detect HDR/10-bit (via `video-params`-style properties the package already reads) and emit an advisory when Anime4K is active on such content.
- Do NOT attempt tonemap-aware shader rewrites or new hook placements this milestone — that is a research project, not a feature flag (candidate for REQUIREMENTS.md Out-of-Scope).
- Test once with a 10-bit sample to characterize (and document) actual behavior rather than guessing.

**Warning signs:**
Issue reports exclusively about HDR/10-bit samples; screenshots showing washed-out output only on those files.

**Phase to address:** P4 (scope + advisory); Out-of-Scope entry for HDR-aware processing in REQUIREMENTS.md.

---

### A4K-7: hwdec interop misconceptions — and the untested zero-copy + shaders combination

**What goes wrong:**
Two opposite mistakes: (1) assuming hwdec *breaks* user shaders (true in some players' fixed-function paths) and shipping warnings/limitations that don't apply — in mpv, hwdec feeds GPU textures into the same libplacebo pipeline, so Anime4K runs with d3d11va/Vulkan hwdec; (2) assuming it *just works* on this repo's d3d11va **zero-copy** path — the D3D11 backend renders through the shared-texture ring with fence-based publishing (Phase 14); extra post-processing passes on that path are untested and could surface as ring contention or dropped frames rather than clean failures.

**Why it happens:**
The zero-copy path was validated shader-free (Phase 16/17); "user shaders run on the GPU anyway" is true at the libplacebo level but says nothing about this repo's custom ring/sync design.

**How to avoid:**
- Integration test on RTX 4060: `hwdec-current` assertion (existing pattern) + Anime4K mode A enabled + drop-frame budget recorded, on both Vulkan gpu-next and d3d11 gpu-next.
- Document the validated hwdec combinations in the API docs; anything untested is stated as untested.

**Warning signs:**
Works with `hwdec=no`, drops frames with d3d11va; ring/alloc counters (`stats` method, used by `real_file_switch_test.dart`) rising per frame with shaders on.

**Phase to address:** P4.

---

### PL-1: Index-based command races against mpv's own playlist mutations

**What goes wrong:**
mpv's mutation commands are index-based (`playlist-remove <index|current>`, `playlist-move`, `playlist-play-index`) — the vendored docs confirm there is **no entry-id form** of these commands; entry ids (`playlist/N/id`, unique for the lifetime of the current mpv core instance) are readable only via the playlist property. The Dart side therefore: reads the `playlist` property → maps the user's picked entryId → index → issues the index command. Between snapshot and command, mpv itself mutates the playlist: natural advance on `end-file` (eof→next), `end-file` reason=**redirect** (demuxer-embedded playlists/EDL rewrite entries mid-transition), and `--autocreate-playlist` (mpv silently inserts sibling files after a `loadfile` of a regular file — a documented behavior). Result: remove hits the wrong entry, jump lands off-by-one, the UI shows a phantom entry until the next event.

**Why it happens:**
The existing `Player` API is already index-based (`move(int from, int to)`, remove-by-index, player.dart:815-827) and `loadPlaylist` already dances around `stop` clearing the playlist (player.dart:734-768). Building the high-level API on the same index mental model inherits the race; ids feel like stable handles but are not command targets.

**How to avoid:**
- Single source of truth: the mpv `playlist` property. The Dart layer keeps *intents* (add/remove/jump by entryId or domain object), renders UI from the latest property snapshot, and translates intent→index at command time from the freshest snapshot.
- Treat a failed remove/move (id no longer present) as **benign reconciliation** — log, refresh, emit a diff event — never as a thrown error reaching user code.
- Decide `autocreate-playlist` explicitly: disable it in `secureDefaultOptions` (it is an mpv-side playlist mutation source the API never asked for) or document it as on. Do not leave it undocumented-on.
- Note `stop` clears the playlist (already encoded in `loadPlaylist`'s ordering) — the new API's `clear`/`replace` semantics must route through one reviewed code path, not reinvent the dance.

**Warning signs:**
Integration tests that flake only under load; UI entries that vanish/appear one event late; "removed the wrong item" reports; duplicate entries after playing a redirecting stream.

**Phase to address:** P3.

---

### PL-2: Event-ordering assumptions (command reply ≠ applied; property events coalesce; redirect rewrites)

**What goes wrong:**
Three documented mpv behaviors break naive API contracts:
1. `loadfile`/`playlist-play-index` are "just playlist manipulation" and **return before the current file is unloaded** (vendored input.rst). An API whose `jump(i)` future resolves meaning "now playing entry i" is wrong — `playlist-pos` may still read the old value.
2. The `playlist` property notification **coalesces**: several mutations inside one core iteration arrive as one event. Incremental patching of a Dart-side list from event deltas desynchronizes; only full-list diffing survives.
3. `end-file` reason=`redirect` rewrites playlist entries mid-transition (the `playlist_entry_id` field in the event is the bridge during handoff); a Dart snapshot taken at `start-file` is stale by redirect time.

**Why it happens:**
The typed event layer (existing `MpvState` bindings, player.dart:240-247) delivers raw mpv truth; the *new* high-level API is where someone will promise synchronous semantics mpv does not have.

**How to avoid:**
- Write the ordering contract into the API docs as testable statements: "command methods resolve when mpv accepted the command, not when it took effect"; "playlist events reflect a possibly-batched mutation; always diff against the previous full snapshot"; "redirect may replace entries and ids between events".
- Diff full snapshots on every playlist event; never apply event deltas incrementally.
- Integration tests that interleave rapid mutations with natural end-of-file advances (short media files) and a redirecting playlist fixture — both cheap to automate against the real-plugin harness (Phase 6 pattern).

**Warning signs:**
Flaky playlist integration tests that pass in isolation; `playlistIndex` bound to a removed entry after redirects; UI spinners that never clear after `jump`.

**Phase to address:** P3.

---

### PL-3: Playlist file parsing semantics (loadlist vs loadfile; HLS; relative paths through the stream bridge)

**What goes wrong:**
- `loadlist` (0.42.0 flag set: replace/append/insert-next/insert-at/play, plus deprecated `*-play` forms) parses m3u/pls into mpv's playlist. `loadfile` on a playlist file instead triggers **demuxer-level** expansion via repeated `redirect` — entries lose `playlist-path` metadata and the Dart event stream sees redirect churn. The high-level API must not conflate the two.
- HLS `.m3u8` URLs are demuxer-streamed media, not mpv playlists: a user handing an HLS URL to `loadPlaylist` expecting N entries gets one entry that plays.
- m3u entries with **relative paths** resolve relative to the playlist file's location. mpv_kit's custom stream bridge (patch 0006) means playlists may arrive over `custom://` URLs where mpv's relative resolution cannot work — playlist-over-bridge is untested territory PLIST-01 will step on.
- m3u encoding: mpv assumes UTF-8; real-world m3u files in other encodings produce mojibake paths that then fail to open.

**Why it happens:**
"Playlist" names three different mechanisms (mpv playlist property, playlist *files*, demuxer-detected playlists) with different semantics; only the docs distinguish them.

**How to avoid:**
- Route playlist *files* to `loadlist` only; treat `loadfile`-on-playlist-file as undefined behavior in the API docs.
- Detect HLS/demuxer-playlist content (scheme/extension + optional demuxer probe) and treat as single media with a documented note.
- One integration test: loadlist through the stream bridge (custom://) with a relative-path m3u — characterize the behavior, then either support it (resolve relative entries Dart-side before handing absolute URLs to mpv) or explicitly reject with a typed error.
- Use the non-deprecated `play` flag forms (both old and new spellings exist on 0.42.0 — verified).

**Warning signs:**
Repeated `end-file(redirect)`/`start-file` pairs right after loading a "playlist"; one-entry result for an HLS URL; children of a bridge-loaded playlist failing to open with path-join errors.

**Phase to address:** P3.

---

### PL-4: Stale `playlistEntryId` identity across core lifetime and player recreation

**What goes wrong:**
Entry ids are unique **for the lifetime of the current mpv core instance** (vendored docs, `playlist/N/id`). They reset when a new `Mpv`/`Player` is created; removed ids are never reused (so stale ids fail cleanly — good); but ids *persisted* by an app (saved queue, session restore) become foreign to the new core: remove-by-saved-id errors, or worse, a saved index+id pair silently matching a different entry if id allocation order differs on restore.

**Why it happens:**
The existing typed events expose `playlistEntryId` (PLIST-01 keeps them); nothing marks ids as instance-scoped, so the new API's users will treat them as durable handles.

**How to avoid:**
- Document ids as opaque and instance-scoped the moment the high-level API exposes them; never persist ids outside the `Player` instance.
- Session restore re-loads media and re-maps to fresh ids in one operation (a `restorePlaylist(urls)` style API), never by replaying saved ids.

**Warning signs:**
"remove failed" reports only after app restart; tests that recreate the player mid-suite and then reuse captured ids.

**Phase to address:** P3.

---

### PL-5: `playlist-move` paradoxical semantics (the guaranteed off-by-one)

**What goes wrong:**
mpv's own docs call it out: `playlist-move <index1> <index2>` places the entry so it takes the place of index2's *current* occupant — the moved entry does **not** end at index2 when index1 < index2. Combined with PL-1 races, this is the most likely correctness bug of the whole playlist API. Related: `playlist-play-index` restarts playback even when the index is unchanged (documented); `current`/`playing` are different markers (`playlist-current-pos` vs `playlist-playing-pos`) that idle/transition states can desync — and in corner cases `playlist-current-pos` can point at an entry while playback is inactive.

**Why it happens:**
Everyone assumes "move to index N" semantics; the docs say otherwise and nobody reads them until a bug hunt.

**How to avoid:**
- Wrap move in a pure Dart function with unit tests covering: forward move, backward move, move around `current`, move of the playing entry, adjacent swap — asserting final ordering per the mpv semantics, not the assumed ones.
- Document `jump(i)` as always restarting; keep the existing `playlistIndex`→`playlist-pos` mapping explicit if the UI needs `current` vs `playing` distinction.

**Warning signs:**
Unit tests on move sequences failing in exactly the index1<index2 cases; "moved one position too far" reports.

**Phase to address:** P3.

---

### RE-1: Hash "verification" false confidence (SHA256SUMS proves identity, not provenance; rebuild-and-diff is a dead end)

**What goes wrong:**
Matching the mpv.exe SHA256 (`b9eef8b7…99e8`) against mpv-winbuild's published SHA256SUMS proves: *you possess the official release asset of that repository at that tag*. It does NOT prove: the binary was built from the tagged public source, nor what behavior it contains. mpv-winbuild GCC/MinGW builds are **not reproducible** (build paths, LTO ordering, timestamps) — a local rebuild will never byte-match, and any "my rebuild differs only in X bytes" analysis is meaningless noise. The embedded version stamp (`v0.41.0-1113-gfd9265a90`) is a build-time `git describe` — informative, not proof. If the research notes say "verified" after hash-matching, every later reader inherits false confidence, and downstream conclusions ("the official build contains upstream commit X") rest on nothing.

**Why it happens:**
sha256 pinning is this project's own provenance *idiom* (bundles.dart, MANIFEST verification, CONCERNS "supply chain: strong") — the reflex is to call a hash match "verification". Here the hash only closes the *integrity* loop, because there is no signed reproducible-build claim to close the *provenance* loop.

**How to avoid:**
- Write the evidence matrix with explicit qualifiers in the RESZ notes (docs/reverse-engineering/ is the home):
  - *Artifact identity*: SHA256SUMS match (cryptographically strong).
  - *Build configuration*: mpv-winbuild's published build scripts/logs (their repo is public) — which VO modules, which features, which flags.
  - *Runtime truth*: `mpv.exe --version` (compiled feature/VO list), `--msg-level` logs during resolution switches.
  - *Source provenance*: best-effort only (version stamp + build-log consistency). State it as best-effort, always.
- Forbid "rebuild and byte-compare" as a plan line item; if binary comparison is ever needed, compare *behavior of specific functions*, not bytes.

**Warning signs:**
Notes phrased "hash verified ⇒ binary verified"; any task titled "reproduce the build locally for comparison".

**Phase to address:** P5.

---

### RE-2: Wrong-level attribution — concluding "mpv core does X" from mpv.exe behavior

**What goes wrong:**
mpv.exe is a standalone player: its VO presents directly to a native Win32 window/swapchain. mpv_kit renders through the render API into a Flutter external texture (ring realloc on resize, compositor pickup — `example/integration_test/real_file_switch_test.dart` already measures settle time, texture-size step ladders, alloc costs, and stall gaps as REAL-SWITCH JSON). A smoothness delta between the two confounds at least five variables:
1. Presentation path (native window vs external-texture bridge),
2. Core version — the exe embeds `v0.41.0-1113-gfd9265a90`, which is **older** than the v0.42.0 tag (≈ the v0.41.0-1115 the vendor tracked in October 2026); so the exe's core is *not* a newer-magic core,
3. Default options/config (mpv.exe defaults, OSC, no secure defaults, possibly different `--vo` defaults),
4. Build flags/toolchain (winbuild full-featured GCC build vs this repo's clang64 bundle),
5. Flutter's composition layer (Impeller consumption path, ADR 0003/COMP-01 history).
The headline failure: milestone memory notes record "mpv core switches resolution smoothly because of upstream commit X" when the actual cause is the native-window VO path — or vice versa — and the next milestone engineers a fix for the wrong layer.

**Why it happens:**
The exe is observable; its internals are not. Attributing to the most-visible layer (core) is the path of least resistance, and the milestone framing ("丝滑分辨率切换特性调查") presupposes the feature lives in the build.

**How to avoid:**
- Change-one-variable A/B ladder, all measured by the existing REAL-SWITCH harness on the same machine/media/window size:
  a. mpv_kit current bundle (post-downgrade),
  b. mpv_kit with a locally built libmpv from `v0.41.0-1113` (isolates core version — GPL, private build, fine),
  c. a standalone `mpv` player binary built against the **same vendored core** (isolates player/VO path),
  d. the winbuild mpv.exe (the observed artifact).
  The step where smoothness appears names the layer.
- Read the **public upstream source** at `v0.41.0-1113` for the native-window VO resize/present path *before* opening Ghidra — the binary is compiled from source the project already vendors (±1113 commits); most questions are source questions, not binary questions.
- Record core version in every REAL-SWITCH JSON line (RE-5).

**Warning signs:**
Findings that name a layer without an isolation experiment; hypotheses citing "newer core" (factually wrong — the exe's core is older); plans to "port the exe's fix" identified only from black-box observation.

**Phase to address:** P5 (harness already exists — extend, don't rebuild).

---

### RE-3: Ghidra as the first tool on a 121 MB stripped static MinGW exe

**What goes wrong:**
The exe is statically linked, stripped, MinGW-built: no import table to anchor APIs, no symbols; Ghidra auto-analysis takes hours and multiple GB of RAM; Function-ID coverage for MinGW libs is partial; and most of the *interesting* behavior (resolution switching) lives in mpv core code the project already has as source. Additionally, if the exe is driven via `--input-ipc-server` for observation, the observed IPC handling happens in the same mpv core — not in the exe's own thin player shell. Days of decompilation produce noise, and "findings" become decompiled pseudocode dumps nobody can act on.

**Why it happens:**
Ghidra (D:\ghidra_12.2_PUBLIC) and REA tooling are specified in the milestone, so the tool drives the plan instead of the questions driving tool choice.

**How to avoid:**
- Tool ladder, cheapest first: `--version` (compiled VO/feature list) → runtime `--msg-level=all=v` logs while switching resolutions → `strings` scan for VO/option names (which vo modules are compiled in? any winbuild-specific patches?) → PE version/resource blocks → *then* Ghidra, with a written, targeted question list (e.g., confirm a suspected non-upstream patch) and a timebox.
- Any question answerable by reading upstream source at the embedded commit: read source. Ghidra is for questions the source cannot answer (winbuild-specific modifications, build-flag consequences).
- Record findings as behavioral specs in docs/reverse-engineering/ (the repo's established pattern), never as code dumps (see RE-4).

**Warning signs:**
Multi-day Ghidra sessions without named anchors; analysis artifacts (decompilation listings) accumulating in notes; "findings" that restate what `--version` already printed.

**Phase to address:** P5.

---

### RE-4: License scope mistakes when reverse engineering the GPL binary

**What goes wrong:**
Reverse engineering a GPL binary is permitted — GPL restricts *distribution*, not study, and mpv contains no access-control TPM, so anti-circumvention law (DMCA §1201-style) is simply out of scope (unlike the repo's libdvdcss concern, which is about *shipping* decryption). The mistakes are on the output side:
1. Decompiled code/pseudocode is a **derivative of a GPL work**. Copying it into mpv_kit's MIT-licensed Dart/native plugin code breaks the MIT claim — license taint in packages published to pub.dev.
2. Absorbing RE-derived logic into vendored mpv patches is license-clean (that tree is GPL-3.0+ and ADR 0007 already commits the bundle to GPL), but provenance hygiene still demands a note.
3. Publishing decompiled dumps in docs is legally risky and useless; behavioral findings are facts and fine.
4. Redistributing mpv.exe itself in the repo/bundles drags in full GPL corresponding-source obligations for that binary and confuses the pinned-bundle story — keep hash + URL only.
5. mpv-winbuild's build scripts are themselves GPL-repo content: quoting flags with attribution is fine; copying script code verbatim into this repo's non-GPL tooling is not.

**Why it happens:**
The milestone produces "技术细节记忆" (technical-detail memory) — free-form notes are exactly where pseudocode and copied script fragments leak in.

**How to avoid:**
- Hard barrier for this milestone (it is investigation-only): no RE-derived code lands in the MIT packages. When the future implementation milestone starts, prefer (a) reimplementation from behavioral spec + upstream public source (the binary is built from public source — source reading beats decompilation for license cleanliness too), or (b) a clean-room protocol (one engineer writes spec, another implements).
- Note template for every finding: provenance (where the knowledge came from: source reading / log observation / decompilation), license class (fact vs derived expression).
- LEGAL-01 review gate on the RESZ notes before they are committed/published (NOTICE update in the same pass).

**Warning signs:**
.c/.pseudocode snippets pasted into notes or Dart comments; a winbuild script fragment appearing under native/build/; any plan to commit the exe or derived binaries to the repo.

**Phase to address:** P5 (working rules), P6 (LEGAL-01 gate).

---

### RE-5: Comparison contamination across cores after the downgrade

**What goes wrong:**
After P1, mpv_kit bundles report `0.42.0` while the RE target reports `v0.41.0-1113` — any behavioral A/B across them measures a core-version delta *plus* a presentation-path delta. Version-dependent long-run behavior is a known upstream theme (issue #15099: gpu-next loop memory growth on large videos, mpv 0.35.1-era) — endurance or smoothness conclusions drawn across different cores are uninterpretable, and "regression vs the exe" claims are category errors.

**Why it happens:**
The A/B harness (real_file_switch_test.dart) does not currently record the libmpv version — its REAL-SWITCH JSON has no version column, so cross-version tables look legitimate.

**How to avoid:**
- Add `mpv-version` (and backend reason) to every REAL-SWITCH JSON line — one-line harness change, done in P5 before any measurements.
- Control versions: the ladder in RE-2 exists precisely so each step isolates one variable; never compare step (a) against step (d) directly and call it a finding.
- Treat the exe's core as **older** than the bundle's, in every writeup.

**Warning signs:**
A/B result tables without version columns; "regression" language comparing different cores; memory-growth comparisons across versions.

**Phase to address:** P5 (harness first, measurements after).

---

## Technical Debt Patterns

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| Editing the current 8 patches instead of restoring the v0.42.0-era 7 | Looks like "normal rebase work" | Weeks of hunk archaeology; wrong 0004 shape persists into the next upgrade | Never — restore from git history (VD-1) |
| Leaving `MPV_KIT_EXPECT_LIBMPV_API=2.7` and treating red CI as "known noise" | No fixture commit needed | Masks real regressions; normalizes red CI (Phase 1 history shows guards get rationalized) | Never (VD-3) |
| Passing the whole Anime4K chain as one comma-joined `glsl-shaders` string | One option call | Breaks on commas/spaces; mode switching needs per-file control anyway | Never — append per file (A4K-2) |
| Keeping a Dart-side editable playlist copy mutated from event deltas | Feels like normal state management | Desyncs on coalesced events and redirects; flaky tests forever | Never — snapshot + intent + reconcile (PL-1/PL-2) |
| Skipping the endurance/benchmark re-baseline because "v0.42.0 was already validated in v0.1.3" | Saves a day | Dart/native code drifted toward 2.7 assumptions since; baseline comparisons invalid for P4/P5 | Never (VD-5) |
| Ghidra-first RE because the tool is in the milestone text | Feels rigorous | Days of noise; findings in unusable pseudocode; wrong-layer conclusions | Only after the tool ladder and source reading are exhausted (RE-3) |
| Shipping Anime4K .glsl inside the Dart package only (no extraction) | No asset pipeline work | mpv cannot read package-embedded assets; silent failure | Never (A4K-2) |

## Integration Gotchas

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| mpv render API (2.6 vs 2.7) | Relying on the default renderer / new param names | Explicit renderer selection per backend; assert `reason` string in CI (VD-2) |
| mpv `glsl-shaders` | `~~/` paths and comma-joined lists transcribed from desktop-mpv instructions | Absolute forward-slash paths, append per file, log-verified load (A4K-2) |
| mpv `gpu-shader-cache-dir` | Assuming cache attaches the same on 0.43-dev and 0.42.0 | Explicit dir; verify patch 0003 attaches on gpu AND gpu-next post-downgrade (A4K-4) |
| mpv playlist commands | Treating entry ids as command targets | ids are property-only identity; commands are index/current-based; reconcile on failure (PL-1) |
| mpv `end-file(redirect)` | Treating redirect like a normal eof advance | Redirect rewrites entries/ids mid-transition; diff full snapshots (PL-2) |
| mpv stream bridge (patch 0006) + playlists | Assuming loadlist resolves relative entries over custom:// | Test explicitly; resolve relative entries Dart-side or reject with typed error (PL-3) |
| HLS `.m3u8` URLs | `loadPlaylist(hlsUrl)` expecting N entries | HLS is demuxer-streamed single media; detect and document (PL-3) |
| Flutter asset system → mpv | Assuming mpv can read package-embedded files | Extract to a real dir at runtime; assert success (A4K-2) |
| mpv-winbuild release assets | Hash match treated as provenance | Evidence matrix: identity vs build config vs runtime truth vs best-effort provenance (RE-1) |

## Performance Traps

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|----------------|
| Mode C (denoise+upscale CNN) at 4K | GPU pegged, dropped frames, avsync drift | Default OFF, per-mode GPU tiers, drop-frame guard, RTX 4060 endurance with mode A only | GTX 960M-class immediately; Vega64-class at 4K |
| Shader compile hitch on first frame/toggle | 200–800 ms stall on enable or mode switch | `gpu-shader-cache-dir` set explicitly, cache verified post-downgrade, measure cold/warm | Every first use on Vulkan/D3D11; after cache cleanup (>24h/128MiB on gpu-next) |
| Shaders on software Vulkan (lavapipe) or CPU render | Minutes per frame in CI / slideshow locally | Never enable by default; renderer-gated toggle (A4K-1) | Any GPU-less or fallback path |
| Ring realloc + shader passes on d3d11 zero-copy path | Dropped frames only with hwdec+shaders | Dedicated integration test with `hwdec-current` assertion (A4K-7) | RTX 4060-class must be measured before release |
| Endurance across different cores | Memory growth attributed wrongly | Version-stamped comparisons; re-baseline after downgrade (VD-5, RE-5) | Any cross-version A/B, esp. long loops (issue #15099 lineage) |

## Security Mistakes

| Mistake | Risk | Prevention |
|---------|------|------------|
| Copying decompiled GPL code into MIT-licensed packages | License taint on pub.dev-published packages; MIT claim false | Hard barrier during investigation-only milestone; clean-room or source-based reimplementation later (RE-4) |
| Redistributing mpv.exe in repo/bundles | GPL corresponding-source obligations for a foreign binary; bundle story confusion | Hash + URL references only (RE-4) |
| Treating shader files as trusted input | A user-supplied .glsl is arbitrary GPU code executed by the render pipeline | This milestone ships only pinned upstream Anime4K assets; document that user-supplied shader paths are the app's responsibility (consistent with the network-playback posture, CONCERNS) |
| Relaxing WR-01 stamp trust during the downgrade | Stale/wrong libmpv silently trusted | Stamp trust remains MANIFEST-complete-only; version form parsing normalized (VD-4) |
| Leaving autocreate-playlist undocumented-on | mpv mutates the playlist without app consent (sibling files auto-added) | Disable in secureDefaults or document explicitly (PL-1) |

## UX Pitfalls

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| Anime4K toggle silently doing nothing after software fallback | "Feature is broken" reports, trust loss | Renderer-gated toggle with typed unsupported state (A4K-1) |
| Mode selector with no GPU-tier guidance | Slideshow on weak GPUs, blame on the player | Per-mode guidance in docs; drop-frame advisory event suggesting lighter modes (A4K-5) |
| First-frame stall when enabling a mode | "It froze when I turned it on" | Warm cache + documented toggle hitch; measure and optimize before shipping (A4K-4) |
| HDR files looking wrong with Anime4K on | Bug reports upstream cannot fix | Advisory on HDR/10-bit + documented SDR-only scope (A4K-6) |
| Playlist UI desync after natural advance or redirect | Entries jump/vanish mid-tap; double-tap bugs | Event-diff rendering with intent reconciliation; document async semantics (PL-1/PL-2) |

## "Looks Done But Isn't" Checklist

- [ ] **Vendor downgrade:** patch set *restored* from v0.42.0-era history (not adapted) — verify `PATCH-DRIFT OK base=<v0.42.0 tag> patches=7` and the official tarball byte-match recorded in UPSTREAM.md.
- [ ] **Vendor downgrade:** `MPV_KIT_EXPECT_LIBMPV_API` flipped to `2.6` in the same commit; grep shows no other 2.7/version-form assumptions; startup `mpv-version` form assertion added.
- [ ] **Vendor downgrade:** renderer selection explicit at every backend; reason strings asserted in the forced-backend matrix on all six targets (gpu-next must be gpu-next, not the gpu default).
- [ ] **Vendor downgrade:** 0008 stamp decision recorded (kept-with-purpose or dropped); bundle pin regenerated against the new bundle tag; WR-01 stamp rule untouched.
- [ ] **LCYC:** goldens re-baselined *on the downgraded bundle* — golden files regenerated only after behavioral review, never to make CI green silently.
- [ ] **Anime4K:** load success *verified from mpv logs* on all three renderer variants (vulkan/gpu-next, d3d11/gpu-next, linux opengl/gpu) — including on llvmpipe/lavapipe CI.
- [ ] **Anime4K:** software-fallback toggle reports unsupported; tested via a forced-software matrix leg.
- [ ] **Anime4K:** shader cache directory set, cold/warm first-use and toggle hitch measured, patch 0003 attach verified post-downgrade.
- [ ] **Anime4K:** hwdec + shaders integration test on RTX 4060 (d3d11va zero-copy AND Vulkan) with drop-frame budget.
- [ ] **Anime4K:** MIT attribution in NOTICE; shader asset tag pinned and recorded.
- [ ] **Playlist:** stale-id command failures reconcile silently; full-snapshot diffing verified under coalesced events and a redirect fixture; loadlist-through-stream-bridge characterized; autocreate-playlist decision recorded.
- [ ] **Playlist:** move semantics unit-tested per mpv docs (the paradoxical cases); ids documented as instance-scoped.
- [ ] **RE:** evidence matrix written with identity/provenance qualifiers; no "verified provenance" claims from hash alone.
- [ ] **RE:** REAL-SWITCH harness records `mpv-version` + reason on every line; A/B ladder executed one variable at a time.
- [ ] **RE:** notes contain behavioral specs only — no decompiled dumps, no copied winbuild script code; no binary in the repo.
- [ ] **Legal:** NOTICE covers Anime4K (MIT) and the RE posture; README license claim fixed (standing CONCERNS #2 debt) in the same pass.

## Recovery Strategies

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| VD-1 wrong patch set merged | MEDIUM | git revert the patch edits; restore v0.42.0-era files from history; re-run check_patches.sh + tarball byte-match; re-run matrix |
| VD-2 silent gpu default in one backend | LOW–MEDIUM | Fix selection; re-run forced-backend matrix with reason assertions; re-diff goldens for that backend only |
| VD-3/VD-4 fixture/pin drift shipped | LOW | Fix fixture/pin; audit which CI runs since the drift were green-but-meaningless; re-run affected gates |
| A4K-1 silent no-op shipped | LOW | Add renderer gating + typed unsupported state (additive API); changelog note |
| A4K-2 path bugs found by users | LOW | Fix path handling; add spaced-path test; republish |
| A4K-4 cache never attaches on 0.42.0 | MEDIUM | Debug patch 0003 attach on both renderers; possible patch fix → new bundle + pin bump |
| A4K-5 perf cliff reported on weak GPU | MEDIUM | Ship lighter default mode + advisory event; document tiers |
| PL-1/PL-2 race bugs post-release | MEDIUM | Shift to stricter reconcile-on-failure handling; add redirect/coalescing fixtures to CI |
| RE-2 wrong-layer conclusion already memorized | HIGH | Re-run the A/B ladder with version-stamped lines; correct the memory notes explicitly (supersede, don't append) |
| RE-4 license taint discovered in notes/code | HIGH | Remove derived expressions; rewrite from behavioral spec/public source; legal review before any release containing it |

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| VD-1 patch-set regression | P1 | `PATCH-DRIFT OK` against v0.42.0 tag + tarball byte-match in UPSTREAM.md |
| VD-2 render param/default flip | P1 (+P2 verify) | Reason strings asserted in forced-backend matrix, all six targets |
| VD-3 CI API fixture drift | P1 | Green native-verify with `2.6`; no skip-guarded tests in CI logs |
| VD-4 version-form assumptions | P1/P6 | Pin regenerated; version parsers handle both forms; stamp rule intact |
| VD-5 silent behavior give-back | P1/P2 | UPSTREAM.md delta section; endurance/benchmark re-baselined vs Phase 4/17 bands |
| A4K-1 software no-op | P4 | Forced-software matrix leg shows typed unsupported state |
| A4K-2 shader paths | P4 | Log-verified load on all renderers; spaced-path Windows test |
| A4K-3 dialect/compile per backend | P4 | Compile/load smoke in backend matrix incl. lavapipe/llvmpipe |
| A4K-4 cache ownership/hitch | P2/P4 | Patch-0003 attach assertion; cold/warm hitch measurements recorded |
| A4K-5 perf cliffs | P4 | RTX 4060 4K 30-min with mode A under drop-frame budget; defaults OFF |
| A4K-6 HDR expectations | P4 | SDR-only scope documented; 10-bit sample behavior characterized |
| A4K-7 hwdec interop | P4 | hwdec+shaders integration test, d3d11va and Vulkan |
| PL-1 index races | P3 | Reconcile-on-failure behavior tested; autocreate decision recorded |
| PL-2 event ordering | P3 | Coalesced-event + redirect fixtures in integration tests |
| PL-3 parsing semantics | P3 | loadlist-over-bridge test; HLS treated as single media |
| PL-4 stale identity | P3 | Docs state instance-scoped ids; restore re-maps ids |
| PL-5 move semantics | P3 | Unit tests cover paradoxical cases |
| RE-1 hash false confidence | P5 | Evidence matrix with qualifiers present in notes |
| RE-2 wrong-layer attribution | P5 | A/B ladder executed; conclusions reference a specific isolation step |
| RE-3 Ghidra misuse | P5 | Tool ladder evidence before any Ghidra session; timeboxed questions |
| RE-4 license scope | P5/P6 | LEGAL-01 gate on notes; no derived code in MIT packages; no binaries in repo |
| RE-5 cross-core contamination | P5 | Version+reason stamped on every measurement line |

**Ordering rationale for the roadmap:** P1 must precede everything because P2's baselines, P4's shader-cache semantics, and P5's comparisons all depend on the final vendor base and renderer surface (VD-2/VD-5/A4K-4/RE-5). P2 immediately after P1 so goldens/baselines are re-established before features drift them. P3 (playlist) is vendor-independent in code but its integration tests consume bundles, so it lands after P2. P4 (Anime4K) last of the code features because it is the only one that depends on every prior layer (renderer surface, cache ownership, reason reporting). P5 (RE) is independent of P3/P4 and can run any time after P1, but its A/B ladder wants the downgraded bundle (RE-5), and its outputs gate P6. P6 collects LEGAL-01: Anime4K attribution from P4, RE-posture review from P5, plus the standing README/release-workflow license-claim debt (CONCERNS #2/#8) — fixing those in the same pass as NOTICE updates avoids two review cycles.

## Out-of-Scope Implications (for REQUIREMENTS.md)

Derived directly from the pitfalls above — candidates for explicit Out-of-Scope entries:

- **HDR-aware Anime4K processing / tonemap-aware shader chains** (A4K-6): research project, not a flag. Ship SDR-only scope + advisory.
- **Automatic GPU-tier selection for Anime4K** (A4K-5): document tiers; runtime advisory only. No auto-quality logic this milestone.
- **Anime4K on software renderer** (A4K-1): unsupported by design; typed unsupported state instead of silent no-op.
- **Reproducible rebuild / byte-comparison of mpv-winbuild binaries** (RE-1): dead end; forbid as a plan line item.
- **Redistribution of the mpv-winbuild binary or any RE-derived code in MIT packages** (RE-4): investigation-only barrier; a future implementation milestone would need clean-room or source-based reimplementation.
- **Entry-id-based mpv playlist mutation commands** (PL-1): upstream has no such commands; the API layer reconciles, it does not pretend ids are command targets.
- **Changing `MpvVideoBackend`/reason public constants** (VD-2): frozen by ADR 0004; renderer selection changes stay internal.

## Sources

- **Repo ground truth (HIGH):** `native/patches/UPSTREAM.md` (patch history, v0.42.0 tarball byte-match, patch table); `tools/check_patches.sh` (dual-form version parsing); `.github/workflows/native-verify.yml:400` (`MPV_KIT_EXPECT_LIBMPV_API: '2.7'`); `example/integration_test/real_plugin_test.dart:166-171` (floor-guard semantics); `example/integration_test/real_file_switch_test.dart` (REAL-SWITCH measurement harness); `example/integration_test/d3d11_backend_test.dart` + `tools/backend_matrix.sh` (reason-prefix assertions); `packages/mpv_kit/lib/src/player/player.dart:240-247,734-827` (existing playlist bindings incl. index-based move/remove, stop-clears ordering); `packages/mpv_kit/lib/src/core/mpv.dart:79-132` (option tolerance tables, secureDefaults); `packages/mpv_kit_libs/lib/src/bundles.dart:16` (v0.1.5 pin); `.planning/codebase/CONCERNS.md` (cited risk IDs); `.planning/PROJECT.md` (milestone constraints, ADR 0004/0007 decisions).
- **Vendored mpv docs — master snapshot v0.42.0-228 (HIGH, exact vendor):** `DOCS/client-api-changes.rst` (2.7 = `MPV_RENDER_PARAM_RENDERER` + gpu-next default; mpv_kit render_vk patch entries); `DOCS/interface-changes.rst` (0.43.0 section empty → no property/command delta); `DOCS/man/input.rst` (end-file reasons incl. redirect; loadlist flags; playlist-remove/move/play-index semantics incl. the paradoxical move; `playlist` property with `playlist/N/id` lifetime rule); `DOCS/man/options.rst` (`glsl-shaders` path-list semantics; `gpu-shader-cache` default + D3D11/Vulkan relevance; gpu-next 24h/128MiB cleanup; `config-dir`/`no-config` precedence).
- **Local v0.42.0 checkout `C:\Users\REDACTED\Downloads\mpv-0.42.0` (HIGH, downgrade target):** `MPV_VERSION` = `0.42.0`; `DOCS/client-api-changes.rst` (2.6 = upstream D3D11 render API); `DOCS/man/options.rst` (`gpu-shader-cache`/`-dir` present; `autocreate-playlist=<no|filter|same>`); interface-changes identical to master's 0.42.0 section.
- **Upstream mpv issue #15099 (MEDIUM):** "Memory leak starves playback" — gpu-next loop memory growth on large videos, mpv 0.35.1, Debian 12; opened 2024-10-15 (github.com/mpv-player/mpv/issues/15099). Version-dependent long-run behavior caution for cross-core comparisons.
- **Anime4K upstream (MEDIUM):** bloc97/Anime4K README + GLSL_Instructions_Advanced.md — Vega64-based benchmarks with UL variants; mode C = denoise+upscale CNN (heaviest); designed for native-1080p SDR anime; MIT license. WebSearch was rate-limited for dedicated Vulkan/D3D11 issue threads; per-backend dialect risk is grounded in the vendored mpv docs (shader cache/SPIR-V notes) and the repo's dual-renderer matrix instead.
- **GPL/RE legal posture (HIGH consensus, jurisdiction caveat):** GPL restricts distribution, not study; no TPM in mpv so anti-circumvention law is out of scope; decompiled code = derivative of a GPL work (MIT-package taint risk); findings as behavioral facts are unproblematic. Verify with counsel before commercial redistribution (consistent with the NOTICE legal note).

---
*Pitfalls research for: mpv_kit v0.1.8 — vendor downgrade, Anime4K, playlist API, RE investigation*
*Researched: 2026-11-29*
