# Project Research Summary

**Project:** mpv_kit — milestone v0.1.8「mpv 0.42.0 重基、Anime4K 与平滑分辨率切换调查」
**Domain:** Flutter desktop libmpv plugin (brownfield, three-package workspace: mpv_kit / mpv_kit_video / mpv_kit_libs + vendored mpv)
**Workstreams:** VENDOR-01, LCYC-01, PLIST-01, A4K-01, RESZ-01 (investigation-only), LEGAL-01
**Researched:** 2026-11-29
**Confidence:** HIGH

> Replaces the v3.0-era summary in this directory (dated 2026-10-26). All findings verified against the working tree on `feat/mpv-master-upgrade` and the local official mpv 0.42.0 checkout on 2026-11-29.

## Executive Summary

This is a brownfield milestone on an already-validated Flutter libmpv plugin, and all four researchers converged on the same shape for it: one **reverse** vendor rebase that is almost fully mechanical (a restore of a previously-validated git-history state, not a fresh port), two **pure-Dart additive features** (playlist API, Anime4K) that touch zero FFI symbols and zero patches, one **investigation-only** track whose evidence window is expiring, and a legal/release pass that collects the outputs. Experts built this exact state before: mpv_kit shipped v0.1.3 bundles from official mpv 0.42.0 with a 7-patch set (the 2026-11-07 rebase, byte-verified against the official tarball), and commit `2290e99` (2026-11-24) later moved forward to the master snapshot. VENDOR-01 is therefore git-history restoration from `2290e99^` plus deleting patch 0008 — the pins in `native/build/deps.sh` were already created for exactly this target and need no changes.

The recommended approach: land the vendor downgrade first behind the byte-exact PATCH-DRIFT gate (`PATCH-DRIFT OK base=<v0.42.0 tag> patches=7`) with the `MPV_KIT_EXPECT_LIBMPV_API` fixture flipped `2.7 → 2.6` in the same commit; immediately re-verify goldens and re-baseline benchmarks (LCYC-01, zero-churn constraint); then add PLIST-01 and A4K-01 on the frozen base; capture RESZ-01's GitHub Actions evidence **early** (run `37941083740` logs expire ~January 2027) while its A/B measurement ladder runs on the final build; LEGAL-01 last. The client API 2.7→2.6 "regression" is tiny and fully mapped: `client.h` differs by exactly one line (the version macro); the real work is reverting renderer-selection constants to the private-range `MPV_RENDER_PARAM_VULKAN_RENDERER` (`0x6d6b0003`) — behaviorally mandatory, because upstream's param 23 is silently ignored by a 0.42.0 binary and the wrong get_info param name breaks the frozen ADR 0004 reason grammar.

Key risks and mitigations: (1) the **silent renderer-default flip** — the upstream default reverts gpu-next → gpu on 2.6, so renderer selection must be explicit at every backend with `reason` strings asserted in CI; (2) **Anime4K silently no-opping on software fallback** — the toggle must be renderer-gated with a typed unsupported state (mpv accepts `glsl-shaders` on the sw renderer and ignores it); (3) **shader path traps on Windows** (`config=no` kills `~~/` expansion; comma/space list pitfalls; package assets are not on disk) — absolute forward-slash paths, append per file, load verified from mpv logs; (4) **playlist index races** against mpv's own mutations (redirect, autocreate, coalesced property events, paradoxical `playlist-move`) — full-snapshot diffing with intent reconciliation, never incremental deltas; (5) **wrong-layer attribution in the RE investigation** — the prebuilt's core (`v0.41.0-1113`) is *older* than 0.42.0, and PR #18842's resize rework (2026-11-19) postdates both the prebuilt and 0.42.0, so the smoothness must be an architectural/presentation-path difference, proven only by a one-variable-at-a-time A/B ladder.

## Key Findings

### Cross-Cutting Findings (researcher consensus)

These facts appear independently in STACK.md, FEATURES.md, ARCHITECTURE.md, and PITFALLS.md and are the load-bearing conclusions for the roadmap:

1. **VENDOR-01 = restore of a previously-validated git-history state.** The pre-`2290e99` tree (2026-11-07 rebase onto official v0.42.0; tarball sha256 `bcfebbfa…70dd` independently verified; shipped as v0.1.3) is the documented starting point. Actions: restore patches 0001/0004 from `2290e99^` byte-exact, delete 0008 (release tags carry `MPV_VERSION`; the stamp becomes a no-op edit), keep 0002/0003/0006/0007/0012 untouched → 7-patch target. Never re-explain the current 8-patch set hunk-by-hunk against 0.42.0 — a partially ported 0004 "applies cleanly" and fails only at runtime (missing Windows D3D11 gpu-next branch, unanswered renderer report, golden drift). The only required Dart/CI change is the API fixture; the Dart version gate is major-only and already tolerates 2.6.
2. **Client API 2.7 → 2.6 changes only render-param constants + default-renderer expectations.** Verified by header diff: `client.h` = one line (`MPV_CLIENT_API_VERSION`); `render.h` loses `MPV_RENDER_PARAM_RENDERER` (23) + renderer defines; `render_gl.h`, `render_d3d11.h`, `stream_cb.h` byte-identical (the D3D11 render API — old patch 0010 — is fully upstream in 0.42.0); zero MPV_EVENT additions (the 19-subclass event hierarchy is untouched); all 54 bound FFI symbols identical. The rename-back at three native call sites + `ActiveRendererName` + four native test files is behaviorally mandatory, not cosmetic (documented silent-ignore and `MPV_ERROR_NOT_IMPLEMENTED` failure modes).
3. **Anime4K and Playlist are pure-Dart additive work.** Zero FFI symbols, zero patches, zero native glue. A4K injects through the `glsl-shaders` vo option (the render API has no shader params at all); both renderers (`gpu`, `gpu-next`) parse the mpv user-shader hook spec natively in 0.42.0. PLIST-01 layers over already-bound `mpv_command`/`mpv_command_node`, the already-observed `playlist` property, and already-typed `playlistEntryId` events. The only genuinely new engineering is asset distribution (A4K) and a derived Player-level event stream (PLIST).
4. **RESZ-01 is narrowed to an architectural hypothesis with a time-boxed evidence window.** PR #18842 ("w32_common: resizing fixes again…", 28 commits, merged 2026-11-19) and the same-day vo.c vsync rework postdate **both** the prebuilt (`fd9265a905`, 2026-10-09) **and** official 0.42.0 (2026-11-04/05); between June and October 2026 there were zero w32_common commits. Conclusion: mpv_kit's vendored 0.42.0 is not "behind upstream" — newer upstream commits cannot explain the prebuilt's smoothness. Working hypothesis: presentation path (standalone mpv owns its HWND and resizes synchronously inside vo_reconfig — one DWM-atomic path — vs mpv_kit's external-texture bridge with texture-ring realloc/compositor pickup). Evidence capture is deadline-bound: zhongfly workflow run `37941083740` logs expire ~early January 2027; the release assets themselves are already purged (rolling ~30-day window), so live checksum comparison is permanently impossible.

### Recommended Stack

**No new package dependencies — Dart or native.** The entire feature set lands on the existing stack (54-symbol FFI, native-assets hook, pinned `deps.sh` set). The additions are: ~14 GLSL text files vendored as Flutter assets, a patch-set regression 8 → 7, an RE *procedure* using already-installed tools, and a Dart-only playlist API.

**Core technologies:**
- **Anime4K v4.0.1** (final release, MIT, © 2019–2021 bloc97) — upscaling/restoration shader chains; vendor the 14-file A/B/C × HQ/Fast subset as Flutter assets in `mpv_kit_video` with per-file sha256 MANIFEST + LICENSE; copy-to-cache on first enable; never runtime-download, never track `master`.
- **mpv official v0.42.0** (tag `b0841e8c4d…`, released 2026-11-04) — vendor base; requires libplacebo ≥ 7.387.0 (pin is exactly 7.387.0), FFmpeg ≥ 6.1 (pin 8.1.3), curl ≥ 7.88.0 (pin 8.23.0), Vulkan headers ≥ 1.4.309 (pin 1.4.363.0); `meson.options` byte-identical to the current vendor tree. Verify the local Downloads copy against tarball sha256 `bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd` before vendoring.
- **libmpv client API 2.6** — identical 54-symbol FFI; render-param constants and default-renderer expectations are the only deltas.
- **Tooling (all already installed):** `tools/check_patches.sh` PATCH-DRIFT gate (already parses the release-form `MPV_VERSION` → tag `v0.42.0`), Ghidra 12.2 headless (RESZ last-resort only), `gh` 2.94.0 (workflow-log capture).

**Pins to carry into the roadmap:** Anime4K v4.0.1 tag + 14-file subset + MANIFEST; 0.42.0 tarball sha256 `bcfebbfa…70dd`; 7-patch target = 0001, 0002, 0003, 0004, 0006, 0007, 0012; `MPV_KIT_EXPECT_LIBMPV_API: '2.6'`; private-range `MPV_RENDER_PARAM_VULKAN_RENDERER` = `0x6d6b0003` restored (public param 23 dropped); zhongfly tag `2026-10-09-fd9265a905` + local hash `b9eef8b7…99e8` (artifact identity only — not provenance).

### Expected Features

**A4K-01 (Anime4K) — table stakes:**
- Modes A / B / C (+ secondary A+A / B+B / C+A) and Off as a single typed enum — every mpv-ecosystem player exposes exactly this preset set (vanilla mpv official input.conf binds CTRL+0..6).
- Runtime enable/disable without restarting playback (`change-list glsl-shaders` semantics; whole-chain atomic set, never incremental appends).
- Per-mode chains = the officially documented v4.0.1 chains, verbatim (mode→chain map is fixed const data from upstream `GLSL_Instructions.md`; each file at most once per chain).
- Quality tier selection (HQ = VL restore + M final upscale; Fast = M restore + S final) — frame budget is hard (60 fps → 16 ms); conservative default = low-end tier.
- Works on all GPU backends (Vulkan gpu-next, D3D11 gpu + gpu-next branch, Linux GL gpu); honest behavior on software fallback (typed unsupported, never silent).
- Source-aware gating hints (optimized for native 1080p SDR anime; secondary modes harmful below 2× upscale ratio; SDR 8-bit scope).

**A4K-01 — differentiators:** first-class typed Dart Anime4K API (no Flutter plugin offers Anime4K today — mpv_kit becomes the only zero-config Anime4K-capable Flutter player; DF-1); opt-in auto mode by source resolution (DF-2; defer to v0.1.8.x after core toggling is stable). **Anti-features:** enabled-by-default (documented harm when misapplied; AF-1), AI/neural upscalers FSRCNNX/RIFE/Real-ESRGAN (new native deps, outside the official mode system; AF-2).

**PLIST-01 (playlist) — table stakes:** media_kit-parity surface — `open(Playlist)` with ordered items + start index (TS-P1); add/insert/remove/move/clear (TS-P2; append does not auto-start without `+play`); `jump(index)`/`next()`/`previous()` (TS-P3; `playlist-play-index` is the correct jump primitive; `next` weak default no-ops at edges, `force` terminates); playlist change stream with items + current/playing entry (TS-P4; `playlist-current-pos` vs `playlist-playing-pos` are genuinely different states); shuffle + loop modes (TS-P5; `loop-playlist`/`loop-file` mapping). **Differentiator:** id-stable stream keyed on mpv `playlistEntryId` (already typed) with full-snapshot diffing — beats raw index-chasing (DF-3). **Anti-features:** id-based mutation commands (none exist upstream), implementing jump by writing `playlist-pos`/`playlist-current-pos` (manual: "only vaguely useful"; no guaranteed restart; AF-4).

**RESZ-01 (investigation only) — deliverables:** baseline vocabulary of mpv windowing options (TS-R1, docs done in research); correct issue/commit mapping (TS-R2: #15099 is a memory-leak issue, not resize; canonical resize discussions = #7204/#12685; PR #18842 postdates both relevant builds); hash→commit provenance; root-cause writeup persisted to `docs/reverse-engineering/` + technical memory (DF-4). **Anti-features:** any implementation, plugin-imposed auto-resize policy (window is app-owned; upstream semantics contested; AF-3), window re-parenting to mpv (AF-5).

### Architecture Approach

The rebase touches an enumerable, pre-solved file set — git history contains every answer (header copies, three glue call sites, `ActiveRendererName`, four native tests, one CI fixture line). Features land in the `Player` layer of `packages/mpv_kit` under the standing rule that mpv is the only source of playback state (Dart holds projections and intents, never an authoritative copy); `Mpv` stays a 1:1 client-API wrapper. RESZ-01 needs no new shipped code — the instrumentation it requires (AllocStats realloc timing — the code comments name it "the quantity the switch-stutter investigation needs", probe counters, resize/idle/active events, dropped-frame properties) already exists, and the REAL-SWITCH harness (`real_file_switch_test.dart`) needs only `mpv-version` + reason stamped on every line before measuring.

**Major components:**
1. **Vendor tree + patch set (`native/`)** — swap to official 0.42.0, restore 0001/0004 from `2290e99^`, delete 0008; PATCH-DRIFT byte-exact gate is the phase's definition of done.
2. **Native glue (`packages/mpv_kit_video`)** — revert the renderer-param rename at `vulkan_backend.cc:518`, `opengl_backend.cc:303-306`, `d3d11_backend.cpp:244` (+ include comment :25) and `video_renderer.cc:12-17`; restore 0.42-era `render_vk.h`; refresh `src/include/mpv/` header copies; migrate four native tests back (`video_renderer_swap_test.cc`, `video_renderer_chain_test.cc`, `render_vk_smoke.c`, `render_d3d11_smoke.c`); otherwise untouched by the features.
3. **Dart Player layer (`packages/mpv_kit`)** — new `anime4k.dart` (mode enum → `glsl-shaders` property, software-gated via `backendApiName` on the ADR 0004 reason); playlist insert-at variants + derived `playlistEvents` stream (property snapshot authoritative; StartFile/EndFile ids correlate; the stream annotates, never owns).

### Critical Pitfalls

1. **VD-1 — re-adapting the current patch set instead of restoring the v0.42.0-era set.** Weeks of hunk archaeology; a partially ported 0004 passes GNU patch and fails only at runtime (Windows `render_init` failure, missing `render_vk_smoke_drm` DRM registration, reason-prefix loss, golden drift). *Avoid:* restore from `2290e99^`; first gate = `PATCH-DRIFT OK base=<v0.42.0 tag> patches=7`; record the downgrade in UPSTREAM.md as "what the downgrade gives back".
2. **VD-2/VD-3 — render-param/default flip and CI fixture drift.** Param 23 is silently ignored by 0.42.0 and the upstream default reverts to gpu — structurally green CI with pixel/golden drift. *Avoid:* explicit renderer selection at every backend (project invariant, never rely on upstream defaults); revert bindings in the same commit as the vendor swap; flip `MPV_KIT_EXPECT_LIBMPV_API` to `'2.6'` in that same commit; grep-first for all other 2.7/version-form assumptions; assert `reason` strings (gpu-next vs gpu) in the forced-backend matrix on all six targets.
3. **A4K-1/A4K-2 — silent software no-op + Windows shader path traps.** The most likely "feature is broken" report of the milestone. *Avoid:* renderer-gated toggle with typed unsupported state (matches the project's "no silent degradation" doctrine, `softwareFallback` precedent); absolute forward-slash paths (`config=no` disables `~~/`), `glsl-shaders-append` per file (never comma-joined), clear before mode switch; extraction to a real dir asserted; load success verified from mpv logs; a spaced-path Windows test.
4. **PL-1/PL-2/PL-5 — playlist races, event coalescing, and the `playlist-move` paradox.** mpv mutates the playlist concurrently (eof advance, `end-file(redirect)` rewrites, `autocreate-playlist`); property notifications coalesce; move's destination semantics are not "move to index N" when index1 < index2. *Avoid:* full-snapshot diffing, reconcile-on-failure (benign, never throw to user code), explicit `autocreate-playlist` decision, unit tests for the paradoxical move cases, documented async ordering contracts ("commands resolve on acceptance, not effect").
5. **RE-2/RE-3/RE-4 — wrong-layer attribution, Ghidra-first, license taint.** The exe's core is *older* than 0.42.0; a stripped static 121 MB MinGW binary makes Ghidra a days-long noise generator; decompiled pseudocode in notes taints MIT-licensed pub.dev packages. *Avoid:* one-variable A/B ladder (core vintage × presentation path), tool ladder (`--version` → runtime logs → strings → Ghidra last, time-boxed with named questions), behavioral specs only in `docs/reverse-engineering/`, hard barrier: no RE-derived code in MIT packages, no binary in the repo.

## Implications for Roadmap

Based on the combined research, suggested phase structure (matches the pitfalls file's P1–P6 shorthand and the architecture file's build order — all three researchers agree):

### Phase 1: VENDOR-01 — Vendor downgrade to official mpv 0.42.0
**Rationale:** everything else lands on this base; the swap changes renderer-selection plumbing that A4K verification and RESZ measurement both sit on — doing them first means re-verifying on a moving base.
**Delivers:** swapped `native/mpv`; patches 0001/0004 restored from `2290e99^`, 0008 deleted, 0002/0003/0006/0007/0012 byte-identical; header copies + 3 glue call sites + `ActiveRendererName` + 4 native tests reverted; `MPV_KIT_EXPECT_LIBMPV_API: '2.6'` flipped **in the same commit**; UPSTREAM.md delta section (`v0.42.0..v0.42.0-228` restricted to `libmpv/` + `video/out/`; the interface-changes 0.43.0 section is empty — no property/command surface lost).
**Addresses:** VENDOR-01. **Avoids:** VD-1, VD-2, VD-3, VD-4 (version-form inventory: grep `mpv-version|MPV_VERSION|bundleTag` consumers first).

### Phase 2: LCYC-01 — Golden re-verification + baseline re-establishment
**Rationale:** the zero-churn golden constraint means behavioral equivalence must be proven on the downgraded bundle before feature work; "v0.1.3 already validated this base" does not transfer, because Dart/native code drifted toward 2.7 assumptions since.
**Delivers:** goldens byte-frozen on the downgraded bundle (regenerate only after behavioral review); ADR 0004 reason grammar reproduced byte-identical; forced-backend matrix asserting renderer strings on all six targets; benchmark + 4K 30-min endurance re-baseline vs Phase 4/17 recorded bands; patch-0003 shader-cache attach assertion on both gpu and gpu-next (its upstream `mppl_video` shadow disappears on 0.42.0).
**Avoids:** VD-5 (silent behavior give-back), A4K-4's baseline half, RE-5 contamination.

### Phase 3: PLIST-01 — High-level playlist API (pure Dart, additive)
**Rationale:** lowest-risk warm-up; touches nothing the rebase alters (playlist commands/properties identical in 2.6/2.7 and both bases); can interleave with Phase 2 but validates on the final base.
**Delivers:** `insertAt/insertNext/insertPrev/appendPlay` variants; derived Player-level `playlistEvents` stream (snapshot + id correlation, full-snapshot diffing); id↔index correlation with ids documented as opaque and instance-scoped; documented ordering contracts; `autocreate-playlist` decision recorded; loadlist-vs-loadfile and HLS semantics documented; move-semantics unit tests covering the paradoxical cases.
**Addresses:** PLIST-01 table stakes + DF-3. **Avoids:** PL-1…PL-5.

### Phase 4: A4K-01 — Anime4K (assets + mode API + gating + backend matrix)
**Rationale:** the only feature that depends on every prior layer (renderer surface, cache ownership, reason reporting) — last of the code features.
**Delivers:** 14-file v4.0.1 shader set vendored in `mpv_kit_video` (MIT LICENSE + MANIFEST + provenance line); copy-to-cache extraction; `anime4k.dart` mode enum → atomic `glsl-shaders` chain set; renderer-gated toggle (software → typed unsupported event); shader-load smoke in the backend matrix incl. llvmpipe/lavapipe; explicit `gpu-shader-cache-dir` + cold/warm hitch measurement; hwdec+shaders integration test on RTX 4060 (d3d11va zero-copy AND Vulkan) with drop-frame budget; SDR-only scope + 10-bit characterization; NOTICE attribution.
**Addresses:** A4K-01 table stakes + TS-A5 software honesty. **Avoids:** A4K-1…A4K-7.

### Parallel track (capture starts immediately): RESZ-01 — evidence capture EARLY, analysis on the final base
**Rationale:** deadline-driven split — `gh run view 37941083740 --log` and recipe-pin capture must happen in the first weeks of the milestone (workflow logs expire ~Jan 2027); the binary A/B ladder and per-switch timeline measurement need the downgraded bundle (post-Phase 2) and must run with Anime4K off (frame-time conflict per FEATURES.md).
**Delivers:** evidence matrix with explicit qualifiers (artifact identity / build config / runtime truth / best-effort provenance); A/B ladder results (exe vs 0.41.0-1113/1115-vintage libmpv on current glue vs downgraded 0.42.0 bundle, plus `autoTuneDemuxer: false` core-suspect leg); version+reason stamped on every REAL-SWITCH JSON line; writeup in `docs/reverse-engineering/` + technical memory. **No implementation, no shipped change.**
**Avoids:** RE-1…RE-5.

### Phase 5: LEGAL-01 + release
**Rationale:** collects Phase 4/RESZ outputs; fixing the standing README license-claim debt (CONCERNS #2/#8) in the same pass as NOTICE avoids two review cycles.
**Delivers:** NOTICE (Anime4K v4.0.1 MIT attribution + RE posture); LEGAL-01 review gate on RESZ notes before commit; bundle pin regeneration (closes VD-4); README license-claim consolidation.
**Avoids:** RE-4 taint reaching release, VD-4 stale pins.

### Phase Ordering Rationale

- **Vendor-first is forced:** Phase 2's baselines, A4K's shader-cache semantics, and RESZ's comparisons all depend on the final vendor base and renderer surface (VD-2/VD-5/A4K-4/RE-5). Verified on all three relevant research files.
- **LCYC immediately after VENDOR:** goldens/baselines must be re-established before feature work can drift them; the golden freeze is the acceptance gate for the whole downgrade.
- **PLIST before A4K:** PLIST is vendor-independent pure Dart (safe warm-up); A4K is the feature with the most cross-layer dependencies and the largest verification surface.
- **RESZ evidence capture has a hard external deadline** (log expiry ~Jan 2027) that overrides ideal ordering: capture first, measure on the final base, conclude last.
- **LEGAL last** because its inputs (Anime4K attribution, RE posture) are other phases' outputs.

### Research Flags

Phases likely needing deeper research during planning:
- **Phase 4 (A4K-01)** — the one candidate: per-backend GLSL dialect/compile differences (A4K-3) were grounded in vendored docs and the pinned shaderc/SPIRV-Cross toolchain (HIGH) but upstream issue-thread evidence was MEDIUM (web rate-limited). A light `--research-phase` could sweep Anime4K/shaderc issue threads for renderer-specific workarounds; otherwise resolve in-phase via the matrix smoke test.
- **RESZ-01** — needs no *pre-plan* research (it is itself the research); planning should instead hard-code the protocol: time-box, tool ladder before Ghidra, evidence qualifiers, version-stamped measurements.

Phases with standard patterns (skip research-phase):
- **Phase 1 (VENDOR-01)** — every call site enumerated with line numbers; the restore is proven in git history and previously passed the same gates.
- **Phase 2 (LCYC-01)** — golden/benchmark/matrix gates all exist; this is execution, not discovery.
- **Phase 3 (PLIST-01)** — mpv playlist semantics researched HIGH from primary docs; media_kit reference shape verified from source.
- **Phase 5 (LEGAL-01)** — NOTICE/pin/manifest patterns established in-repo.

### Out-of-Scope Candidates for REQUIREMENTS.md

- **HDR-aware Anime4K / tonemap-aware shader chains** (A4K-6): research project, not a flag. Ship SDR-only scope + advisory.
- **Automatic GPU-tier selection** (A4K-5): document tiers + drop-frame advisory event only; no auto-quality logic this milestone.
- **Anime4K on the software renderer** (A4K-1): unsupported by design; typed unsupported state instead of silent no-op.
- **Entry-id-based playlist mutation commands** (PL-1): do not exist upstream; the API layer reconciles intents against snapshots.
- **Changes to `MpvVideoBackend` / reason public constants** (VD-2, ADR 0004): frozen; renderer-selection changes stay internal.
- **Reproducible rebuild / byte-comparison of mpv-winbuild binaries** (RE-1): dead end — forbid as a plan line item.
- **Redistributing mpv.exe or committing RE-derived code to MIT packages** (RE-4): investigation-only barrier; a future implementation milestone needs clean-room or source-based reimplementation.
- **Plugin-imposed window-resize policy / window re-parenting to mpv** (AF-3/AF-5): window is app-owned; RESZ-01 documents options without implementing policy.

### Hard Constraints (carry into every phase plan)

- **Golden freeze:** LCYC-01 zero golden churn; regeneration only after behavioral review, never to make CI green silently.
- **PATCH-DRIFT byte-exact:** `PATCH-DRIFT OK base=<v0.42.0 tag> patches=7`; GNU patch -p1 (git apply false-succeeds on this host); tarball byte-match recorded in UPSTREAM.md.
- **Fixture flip in the same commit:** `MPV_KIT_EXPECT_LIBMPV_API '2.7' → '2.6'` alongside the vendor swap; grep-first for every other 2.7 / version-form assumption; startup `mpv-version` form assertion.
- **No RE-derived code in MIT packages** this milestone; behavioral specs only; no binary in the repo; LEGAL-01 gate on notes before they are committed/published.
- **Public API additive-only** (API-freeze reflection test); ADR 0004 reason grammar, the `MpvVideoBackend` enum, and the `MpvApi` 9-symbol slot order frozen.
- **Renderer selection explicit at every backend** — never rely on upstream defaults, on any vendor base.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Verified against primary sources: local official 0.42.0 tree, header diffs line-by-line, `deps.sh` pins, Anime4K raw files at tag v4.0.1, live GitHub API. "Zero new dependencies" is a verified claim, not an estimate. |
| Features | HIGH | Mode definitions and mpv playlist/windowing semantics quoted from primary docs fetched directly; media_kit verified from source. MEDIUM only for wild-player UX details and RESZ root-cause hypotheses. |
| Architecture | HIGH | Every claim from actual diffs, git history, and code in this repo (file/line references verified at commit `23c49f7`). MEDIUM only for A4K runtime nuances (not yet executed) and RESZ (an evidence plan, not measurements). |
| Pitfalls | HIGH | Grounded in the repo's own gates, CI fixtures, and vendored mpv docs in both target trees. Web sources MEDIUM due to search rate limits; load-bearing claims do not depend on them. |

**Overall confidence:** HIGH

### Gaps to Address

- **Per-backend runtime shader behavior** (compile success per renderer, visual nuance gpu vs gpu-next, zero-copy hwdec+shaders interaction on the shared-texture ring) is unverified until the Phase 4 matrix runs — make the backend-matrix smoke leg the first implementation step, not the last.
- **RESZ root cause is a hypothesis, not a finding** — the architectural explanation (presentation path) must not enter technical memory until the A/B ladder isolates a layer; wrong-layer conclusions have the highest recovery cost (RE-2).
- **Provenance for the Oct-9 zhongfly build is permanently incomplete** (release purged; live checksum impossible) — every RESZ note must carry the "best-effort provenance" qualifier; workflow-log capture is the only perishable piece and must land first.
- **Patch 0008 drop-vs-keep** — consensus is drop (release tags carry `MPV_VERSION`); make the decision explicit in UPSTREAM.md so no no-op patch fuzzes on the next rebase.
- **Linux OpenGL backend end-state** — verify `opengl_backend.cc` reverts to the v0.1.4-era form (the 0.42-era glue relied on backend order rather than passing the renderer explicitly).
- **`autocreate-playlist` decision** (disable in secureDefaults vs document-on) — decide during PLIST-01 planning, not silently inherited.
- **Endurance/benchmark deltas on the downgraded core** (issue #15099 lineage: gpu-next loop memory growth on large videos) — treat any delta vs Phase 4/17 bands as expected-difference until re-baselined in Phase 2.

## Sources

### Primary (HIGH confidence)
- Local official mpv 0.42.0 tree (`C:\Users\REDACTED\Downloads\mpv-0.42.0\mpv-0.42.0`) — `client.h`/`render.h` diffs, meson options/minimums, `glsl-shaders` spec, playlist commands/properties/events, `vo_libmpv.c` param handling, `libmpv_sw.c` (zero shader handling), RELEASE_NOTES
- `D:\mpv_kit\native\patches\UPSTREAM.md` + git history (`2290e99`, `2290e99^`) — rebase ledgers (2026-11-07, 2026-11-24), tarball sha256, 0.42-era patch set
- `native/build/deps.sh` / `build.sh` / `ffmpeg.sh`, `tools/check_patches.sh`, `.github/workflows/native-verify.yml` — pin table, PATCH-DRIFT mechanics, CI fixtures
- `packages/mpv_kit` source — FFI bindings (54 symbols), `Player` playlist bindings (`player.dart`), typed events with `playlistEntryId` (`events.dart`), secureDefaults (`mpv.dart`), version gate (`library.dart`)
- `packages/mpv_kit_video` source — `render_backend.h` lifecycle, `video_renderer.cc/.h` ring/AllocStats/probes, renderer-param call sites (`vulkan_backend.cc`, `opengl_backend.cc`, `d3d11_backend.cpp`), `backend_api.dart` reason parsing
- Anime4K repo at tag v4.0.1 — `GLSL_Instructions.md` (mode chains), MIT LICENSE, per-file headers; GitHub releases API (v4.0.1 = final release)
- mpv-player/mpv via GitHub API — commit `fd9265a905` identity (2026-10-09), PR #18842 (merged 2026-11-19), w32_common/vo.c/win_state commit timelines, release dates v0.41.0/v0.42.0
- media_kit source (`main`) — reference playlist API shape and streams
- zhongfly/mpv-winbuild live API + SourceForge mirror — rolling release window, tag format, `sha256.txt` assets, retained workflow runs (`37941083740`)

### Secondary (MEDIUM confidence)
- mpv.net issue #666, Jellyfin MPV Shim README, IINA/SMPlayer Anime4K instructions — competitor Anime4K UX
- mpv issues #7204 (resize semantics + competitor comparison: VLC top-left anchor / Kodi keeps size / mpv keeps center), #12685, #15099 (memory leak — version-behavior caution), mpv.net #391
- mpv.io installation page (zhongfly listed), mpv v0.42.0 release page — cross-checked against local sources

### Tertiary (LOW confidence — validate during execution)
- RESZ root-cause architectural hypothesis (presentation-path difference) — to be tested by the A/B ladder, never memorized as fact
- wild-player UX details — directional only
- r/mpv shader-troubleshooting threads — path-pitfall context only, not relied upon

---
*Research completed: 2026-11-29*
*Ready for roadmap: yes*
