# Feature Research — milestone v0.1.8 (Anime4K, playlist API, resolution-switch investigation)

**Domain:** Flutter libmpv plugin (mpv_kit) — brownfield milestone: A4K-01 (Anime4K), PLIST-01 (high-level playlist API), RESZ-01 (smooth resolution-switching investigation, no implementation)
**Researched:** 2026-11-29
**Confidence:** HIGH for Anime4K mode definitions, mpv playlist/windowing semantics, media_kit API (all quoted from primary sources fetched directly); MEDIUM for wild-player UX details and RESZ-01 root-cause hypotheses. (Replaces the stale v3.0-era FEATURES.md; old file covered the closed v3.0 milestone.)

**Scope note:** Only NEW features are covered. Existing validated capabilities (pure Dart FFI client API, typed events incl. `playlistEntryId` / `playlistInsertId` / `playlistInsertNumEntries`, `Player`/`MpvState<T>`, unified `RenderBackend` zero-copy render with D3D11/Vulkan/GL/MoltenVK + software fallback, resume-playback, per-property observation) are treated as given dependencies, not re-researched.

---

## Feature Landscape

Complexity: **LOW** = less than 1 plan, **MEDIUM** = 1–3 plans, **HIGH** = a phase or more.
"Depends on" names existing mpv_kit capabilities the feature must reuse.

### Table Stakes (users penalise their absence)

#### A4K-01 — Anime4K UX

| # | Feature | Why expected (evidence) | Complexity | Depends on (existing) |
|---|---------|--------------------------|------------|------------------------|
| TS-A1 | **Preset modes A / B / C (+ A+A / B+B / C+A) and Off as a single enum** | Every mpv-ecosystem player exposes exactly this: vanilla mpv templates bind CTRL+1..6 for modes and CTRL+0 to clear (official input.conf); mpv.net uses F4 enable / F5 disable plus Menu→Video→Anime4K (issue #666); Jellyfin MPV Shim picks whole shader profiles in a gear menu. Anything else surprises Anime4K users | LOW | Typed options catalog + async command replies (option is runtime-changeable) |
| TS-A2 | **Runtime enable/disable without restarting playback** | Vanilla mpv does it live via `change-list glsl-shaders set/clr` mid-playback — the official Anime4K keybinds work while a video plays. Users expect a hot toggle, not an "apply and reload" | LOW | `glsl-shaders` is a runtime-settable path-list option; mpv_kit already sets options generically. No native changes expected |
| TS-A3 | **Per-mode chains = the officially documented chains, verbatim** | Users compare against vanilla mpv output; a "Mode A" that is not the official chain (or a wrong variant mix) looks broken. Chains are fixed data (see the mode table below) | LOW | None beyond TS-A1; plus asset distribution |
| TS-A4 | **Quality tier selection (low-end vs high-end GPU variants)** | Official Anime4K split is low-end (first-stage M, final-stage S CNN variants) vs high-end (VL + M); the frame budget is hard: 24 fps → 41 ms, 30 fps → 33 ms, 60 fps → 16 ms; wrong tier = visible dropped frames | MEDIUM | `RenderBackend` `reason` report (ADR 0004) names the active backend; conservative default = low-end tier |
| TS-A5 | **Works on all backends; honest behavior on software fallback** | Milestone requirement "全后端可用". Anime4K GLSL shaders are a gpu/gpu-next (libplacebo) VO feature — Vulkan gpu-next, D3D11 gpu, GL gpu all qualify. Software fallback cannot meet the frame budget, so it must not silently drop frames | MEDIUM | Auto fallback chain + `reason` reporting + existing debug HUD (verify mode applied/cleared per backend) |
| TS-A6 | **Source-aware gating hints (don't apply to 4K / non-anime)** | Anime4K is documented as optimized for native 1080p anime; secondary modes (A+A etc.) are documented as harmful below 2x upscale ratio (oversharpen); community complaints about "shaders left on ruining everything" are persistent | LOW-MEDIUM | Existing `video-params` property observation |

#### PLIST-01 — Playlist UX

| # | Feature | Why expected (evidence) | Complexity | Depends on (existing) |
|---|---------|--------------------------|------------|------------------------|
| TS-P1 | **`open(Playlist)` with ordered items + start index** | media_kit defines the de-facto Flutter shape: `Playlist(List<Media>, {index})` into `player.open()`. video_player has nothing, so Flutter devs cross-shop media_kit | LOW | Existing `loadfile replace` command path |
| TS-P2 | **add / insert / remove / move / clear** | media_kit exposes `add(Media)`, `remove(index)`, `move(from,to)`; mpv has direct primitives: `loadfile append / insert-next / insert-at [+play]`, `playlist-remove <index>`, `playlist-move <i1> <i2>`, `playlist-clear` | LOW | 1:1 command mapping. Caveat to preserve and document: mpv append does NOT auto-start playback even on an empty playlist unless `+play` is combined |
| TS-P3 | **jump(index), next(), previous()** | media_kit: `jump(int)`, `next()`, `previous()`. Jump to the same index must restart playback deterministically | LOW | Use `playlist-play-index <index>` — the manual explicitly prefers it over writing `playlist-pos` because it guarantees restart and handles `current`/`none`. Edge semantics: `playlist-next weak` (default) no-ops at the last entry; `force` terminates playback |
| TS-P4 | **Playlist change stream: items + which entry is current/playing** | media_kit exposes a `playlist` stream; a Flutter UI wants a List + current/playing index snapshot. mpv_kit already types the events that identify the playing entry | LOW-MEDIUM | Observe `playlist` property as `MPV_FORMAT_NODE` (mpv_node conversion validated); merge with existing typed `start-file`/`end-file` events. Must respect the manual's documented hazards: `playlist-current-pos` (current) vs `playlist-playing-pos` (playing) are genuinely different states (`playing-pos` is -1 outside the start-file..end-file window), and after a redirect new entries may be observable BEFORE the corresponding `end-file` event |
| TS-P5 | **shuffle + loop modes** | media_kit: `setShuffle(bool)`, `setPlaylistMode(PlaylistMode loop/single/none)`; mpv: `playlist-shuffle` (+ `playlist-unshuffle`, which only reverts once), `--loop-playlist=<N\|inf\|force\|no>`, `--loop-file=<N\|inf\|no>` | LOW | Map `PlaylistMode` enum onto the `loop-playlist`/`loop-file` option pair |

#### RESZ-01 — Resolution-change window behavior (investigation only)

| # | Investigation target | Why it matters (evidence) | Complexity | Depends on (existing) |
|---|----------------------|----------------------------|------------|------------------------|
| TS-R1 | **Baseline vocabulary: what standalone mpv does on video size change** | Manual (master source, verbatim): `--auto-window-resize` default yes — mpv auto-resizes when the video's size changes (i.e. playlist advance) and this has no impact on `--autofit`/`--geometry`; `--force-window-position` default no — auto-resizes keep the current position and only resize; `--keepaspect-window=yes` default locks window aspect to video aspect; `--window-scale` multiplies video size and is applied before `--autofit`; `--autofit/-larger/-smaller` set max/min window size keeping aspect; `--geometry` size (not position) is reapplied by subsequent auto-resizes | LOW (docs done here) | None — vocabulary for the report |
| TS-R2 | **Correct issue/commit mapping** | Key findings (GitHub API, HIGH confidence): (a) mpv #15099 is NOT about resize — it is "Memory leak starves playback" (Nvidia+OpenGL loop leak); the canonical resize discussions are #7204 "Rethink window resizing semantics" (closed Jan 2025 as completed — behavior iterated and deemed good; documents competitor semantics: VLC anchors the top-left corner, Kodi keeps window size and scales video, mpv keeps center fixed) and #12685 (closed Aug 2024, `meta:question`); mpv.net FR #391 asks for auto-resize to video resolution. (b) PR #18842 "w32_common: resizing fixes again..." = 28 commits by Kacper Michajłow merged **2026-11-19**, and a same-day vo.c presentation/vsync-grid rework landed then too | LOW | The RESZ report must cite the right issues; #15099 remains separately interesting for mpv_kit loop-playback memory |
| TS-R3 | **Locate the mechanism behind the prebuilt's "butter-smooth" switch** | Negative finding that reframes the investigation: the investigated prebuilt is upstream master commit `fd9265a905` ("context_angle: remove the D3D9 renderer", Julius Bairaktaris, **2026-10-09** — verified) and official v0.42.0 was released **2026-11-05**; BOTH predate the Nov 19 2026 w32_common resize rework and vo.c vsync rework. Between June and Oct 2026 there were ZERO w32_common.c commits; the win_state rework was March–April 2026 (PRs #17599, #17791) and is already in both builds. Conclusion: mpv_kit's vendored 0.42.0 is NOT "behind upstream" on this — the smoothness cannot be explained by newer upstream commits | MEDIUM (hypothesis, REA to confirm) | Hash-verified prebuilt (started per PROJECT.md); LEGAL-01 REA clearance; Ghidra at `D:\ghidra_12.2_PUBLIC`. Hypothesis to test: smoothness is architectural — standalone mpv owns its HWND and applies `SetWindowPos` synchronously inside vo_reconfig (one DWM-atomic path), whereas mpv_kit's external-texture path crosses native → Flutter texture registry → rasterizer hops. Secondary: mpv-winbuild config differences (e.g. default VO/swapchain settings, unverified). REA scope is thereby narrowed: do not expect exotic custom code in the binary; diff runtime behavior/config first |

### Differentiators (competitive advantage)

| # | Feature | Value proposition | Complexity | Depends on (existing) |
|---|---------|-------------------|------------|------------------------|
| DF-1 | A4K: mode + tier + enable as a first-class typed Dart API | No Flutter plugin offers Anime4K at all today; media_kit users hand-copy `.glsl` files into mpv config dirs. mpv_kit becomes the only zero-config Anime4K-capable Flutter player | MEDIUM | Asset distribution is the real work: bundle the v4.0.1 shader set (~776 KB zip, MIT) via Flutter assets or the `mpv_kit_libs` build-hook pattern; MIT attribution → NOTICE (LEGAL-01) |
| DF-2 | A4K: opt-in auto mode by source resolution | Vanilla mpv players require manual CTRL+1/2/3; community configs approximate auto with mpv conditional auto profiles (`profile-cond` on `video-params/w|h`, `--load-auto-profiles` builtin). An opt-in Dart-side rule is a genuine UX edge and avoids config-file scripting from libmpv | MEDIUM | React to `video-params` events, switch the `glsl-shaders` list; built after core toggling is stable |
| DF-3 | PLIST: id-stable playlist stream merging property snapshot + typed events | mpv events can race the `playlist` property (documented above); a coalesced stream keyed on `playlistEntryId` beats raw index-chasing | MEDIUM | Existing typed event pipeline + property observation |
| DF-4 | RESZ: documented root cause + reusable findings memory (explicitly no implementation) | Milestone scopes investigation only; a precise writeup (hash → commit → runtime diff → mechanism) de-risks a future dedicated engineering plan | HIGH (as investigation) | REA + Ghidra tooling; output persisted to technical memory per milestone goal |

### Anti-features (commonly requested, problematic)

| # | Feature | Why requested | Why problematic | Alternative |
|---|---------|---------------|-----------------|-------------|
| AF-1 | Anime4K enabled by default | "It looks better everywhere" | Documented negative effects when misapplied (amplified ringing/banding/aliasing, blurred textures); visibly degrades non-anime and already-high-res content; persistent community pushback about shaders-left-on | Default OFF; persist user choice; surface gating hints (TS-A6) |
| AF-2 | AI/neural upscalers (FSRCNNX, Anime4K v4.1 SRGAN, Real-ESRGAN) | "Better on low-res" | v4.1 low-res shaders are experimental and NOT in stable v4.0.1; heavy GPU cost; outside the officially documented mode system | Ship only official stable chains; power users keep the raw `glsl-shaders` escape hatch (already generic in mpv_kit's options API) |
| AF-3 | Plugin-imposed auto window resize policy | Standalone mpv users expect the window to follow video size | In mpv_kit the window belongs to the host Flutter app, not the plugin; and the semantics are contested upstream (#7204 closed without a policy change: VLC/Kodi/mpv all differ) | Expose `video-params` change events (already exist); RESZ-01 documents options without implementing policy |
| AF-4 | Implementing jumps by writing `playlist-pos`/`playlist-current-pos` directly | Looks simpler than a command | Manual explicitly calls `playlist-current-pos` writes "only vaguely useful" (hidden internal current-vs-next flag); same-entry restart is not guaranteed | `playlist-play-index` command |
| AF-5 | Re-parenting/handing the Flutter window to mpv to chase RESZ smoothness | Might inherit standalone mpv's smooth resize for free | Destroys the Flutter texture architecture; contradicts ADRs and the no-render-path-rewrite constraint | Investigation-only; findings feed a future dedicated plan |

---

## Official Anime4K Mode Definitions (verbatim from official docs, HIGH confidence)

From `md/GLSL_Instructions_Advanced.md` and the official `GLSL_Windows_Low-end` / `GLSL_Windows_High-end` templates in bloc97/Anime4K (v4.x):

| Mode | Optimized for | Official chain (without prefix/suffix) | Negative effects if misused |
|------|---------------|----------------------------------------|------------------------------|
| A | Most 1080p, some 720p, old SD; heavy blur + resampling artifacts + compression smear | `Restore -> Upscale -> Upscale` | Amplifies ringing/banding if present; strong denoise may blur textures |
| B | Some 1080p, most 720p, 1080p→720p downscaled; ringing from downsampling | `Restore_Soft -> Upscale -> Upscale` | Some artifacts survive; lines may stay blurry |
| C | 1080p→480p downscaled, clean sources, wallpapers | `Upscale_Denoise -> Upscale` | Low perceptual quality; amplifies ringing/resampling artifacts |
| A+A | Same as A; highest perceptual quality; only at upscale ratio ≥ 2x | `Restore -> Upscale -> Restore -> Upscale` | Severe ringing/banding/aliasing; slower than A |
| B+B | Same as B; only ≥ 2x | `Restore_Soft -> Upscale -> Restore_Soft -> Upscale` | Same as B; slower |
| C+A | Same as C; slightly higher perceptual quality | `Upscale_Denoise -> Restore -> Upscale` | Same as C; slower |

Template-adjacent rules (part of every official chain):

- Prefix `Anime4K_Clamp_Highlights.glsl` (prevents ringing; removing it is slightly faster).
- Interleave `Anime4K_AutoDownscalePre_x2.glsl` / `_x4.glsl` between upscale stages so no pass works larger than the screen.
- CNN variant tiers: each size step S→M→L→VL→UL doubles processing time. Low-end template: first stage M, final stage S. High-end template: first stage VL, final stage M. Shaders placed after an x2 upscale cost 4x — use a variant two steps smaller instead.
- Frame budget: 24 fps → 41 ms max, 30 fps → 33 ms, 60 fps → 16 ms; verify with the mpv stats profiler (Shift+I, page 2).
- Stable release = v4.0.1 (`Anime4K_v4.0.zip`, ~776 KB), MIT license, Copyright (c) 2019 bloc97.
- Source scope: optimized for native 1080p h264/h265/VC-1 anime; NOT optimized for 720p/480p/SD or pre-digital sources.
- Official definition rule (for custom chains): every mode must start with a Restore (or `Upscale_Denoise`/`Denoise`) stage, and total pipeline upscale must reach ≥ 4x; each shader file may be used only once.

Exact low-end Mode A example (from official template `input.conf` — this is precisely the runtime mechanism mpv_kit's API will drive):

```
CTRL+1 no-osd change-list glsl-shaders set "~~/shaders/Anime4K_Clamp_Highlights.glsl;~~/shaders/Anime4K_Restore_CNN_M.glsl;~~/shaders/Anime4K_Upscale_CNN_x2_M.glsl;~~/shaders/Anime4K_AutoDownscalePre_x2.glsl;~~/shaders/Anime4K_AutoDownscalePre_x4.glsl;~~/shaders/Anime4K_Upscale_CNN_x2_S.glsl"; show-text "Anime4K: Mode A (Fast)"
CTRL+0 no-osd change-list glsl-shaders clr ""; show-text "GLSL shaders cleared"
```

mpv mechanics (manual master, verbatim): `--glsl-shaders` is a path-list option of custom GLSL hooks injectable at arbitrary pipeline points; `--glsl-shader` is a CLI alias of `glsl-shaders-append`; runtime changes via `change-list` (set/clr/append); user shader format = HOOK/TEXTURE/PARAM metadata blocks with hook points MAIN/PREKERNEL/POSTKERNEL/SCALED/OUTPUT; `--glsl-shader-opts` sets tunable params. The manual still flags "the syntax is not stable yet" — pin the v4.0.1 shader files as versioned assets, not user-editable config.

## mpv Playlist Ground Truth (verbatim from manual master, HIGH confidence)

- `loadfile <url> [<flags> [<index> [<options>]]]` — flags `replace` (default) | `append` | `insert-next` | `insert-at` | `play`; combinable (`append+play`). Append variants do NOT start playback even on an empty playlist unless `+play`.
- `playlist-play-index <integer|current|none> [preserve-options]` — starts/restarts playback of an index even if it equals the current entry (the correct jump primitive; writing `playlist-pos` does not guarantee restart).
- `playlist-next | playlist-prev [<weak|force>]` — `weak` (default) no-ops at list edges; `force` terminates playback. (`playlist-next-playlist`/`playlist-prev-playlist` navigate between `playlist-path` groups.)
- `playlist-clear`, `playlist-remove <index>`, `playlist-move <i1> <i2>`, `playlist-shuffle`, `playlist-unshuffle` (reverts only once).
- Properties: `playlist-count`, `playlist-pos` (RW), `playlist-pos-1`, `playlist-current-pos` (RW; manual: "only vaguely useful" — hidden internal current-vs-next flag), `playlist-playing-pos` (-1 outside the start-file..end-file window), `playlist/N/{filename, title (RW), current, playing, id, playlist-path}`; `playlist/N/id` = the `playlist_entry_id` used by events (mpv_kit already types these).
- Events: `start-file{playlist_entry_id}`; `end-file{reason: eof|stop|quit|error|redirect, playlist_entry_id, playlist_insert_id, playlist_insert_num_entries, file_error}` — all already parsed by mpv_kit's typed event layer.
- Loop: `--loop-playlist=<N|inf|force|no>`, `--loop-file=<N|inf|no>` (alias `--loop`).

## Comparable Dart/Flutter Playlist APIs

| Plugin | Playlist surface | Status |
|--------|------------------|--------|
| **media_kit** (verified from source, HIGH) | `Player.open(Playable)` with `Media \| Playlist`; `Playlist(List<Media>, {index})`; `add(Media)`, `remove(int)`, `jump(int)`, `move(int,int)`, `next()`, `previous()`, `stop()`; `setPlaylistMode(PlaylistMode)` (loop/single/none), `setShuffle(bool)`; distinct-filtered event streams incl. `playlist` and `playlistMode` | Active; the reference shape for Flutter playlist UX |
| **video_player** (first-party) | None — apps hand-roll advance-on-completion | Sets no playlist expectations |
| **better_player** | `BetterPlayerPlaylistConfiguration` + playlist items | Effectively unmaintained; do not imitate |
| **fvp** | None — drop-in accelerator over the `video_player` API | No playlist surface |

**Implication:** PLIST-01 should match or exceed media_kit's surface (it is what Flutter devs know), while keying identity on mpv `playlistEntryId` (already in mpv_kit's typed events) rather than raw indices.

## Feature Dependencies

```
[VENDOR-01 rebase to mpv 0.42.0]
    └──required-by──> [A4K-01 verification matrix]   (shader pipeline behavior frozen against official v0.42.0)
    └──required-by──> [PLIST-01 final verification]  (typed events revalidated post-rebase)

[Existing MpvOptions + async command API]  ──required-by──> [A4K-01 runtime toggle]
[Existing RenderBackend reason report (ADR 0004)] ──enhances──> [A4K-01 tier gating + software-fallback honesty]
[Existing typed start-file/end-file events] ──required-by──> [PLIST-01 playing-entry tracking]
[Existing property observation + mpv_node]  ──required-by──> [PLIST-01 playlist snapshot stream]
[Hash-verified prebuilt + LEGAL-01 REA clearance] ──required-by──> [RESZ-01 REA/Ghidra phase]

[PLIST-01] ──interacts──> [RESZ-01]   (playlist advance = resolution-change trigger; PLIST provides the controlled test harness)
[A4K-01] ──conflicts-with──> [RESZ-01 measurement]   (shaders add frame time; RESZ baselines must run with Anime4K off)
```

### Dependency Notes

- **A4K-01 requires VENDOR-01:** verify chains on the rebased official 0.42.0 before shipping; glsl-shader handling is gpu/gpu-next territory the rebase touches.
- **A4K-01 is pure API/asset work on top of existing capabilities:** no native changes expected — the `glsl-shaders` path-list option is runtime-settable through mpv_kit's existing typed options. The only genuinely new engineering is asset distribution and per-backend verification.
- **PLIST-01 is independent of rendering:** can be developed in parallel with the rebase but only *validated* post-rebase.
- **RESZ-01 measurement conflicts with A4K-01:** any frame-time baseline for RESZ must run shaders-off; conversely PLIST-01's playlist-advance path is the natural RESZ test trigger.

## MVP Definition

### Launch With (v0.1.8)

- [ ] **PLIST-01 core API** — open/loadlist, add, insert-next/at, remove, move, clear, jump, next/prev (weak default), shuffle, playlist mode (loop playlist / loop file / none); snapshot stream from `playlist` property observation; playing/current entry keyed by `playlistEntryId` — LOW-MEDIUM cost, entirely over existing validated primitives
- [ ] **A4K-01 core** — 6 official modes + Off as typed enum; official v4.0.1 chains verbatim; runtime enable/disable; low-end/high-end tier selection; MIT attribution in NOTICE — the differentiator with the least engineering risk
- [ ] **A4K-01 backend matrix proof** — Vulkan gpu-next, D3D11 gpu, GL gpu each show a mode applied and cleared; software fallback shows honest behavior (auto-disable or warning) — honors the "all backends" milestone requirement
- [ ] **RESZ-01 investigation deliverable** — hash→commit provenance completed; REA/Ghidra findings persisted to the technical memory, including the negative finding that no newer upstream commit explains the smoothness (narrowing to architectural/config causes)

### Add After Validation (v0.1.8.x)

- [ ] A4K opt-in auto mode by source resolution — trigger: core mode toggling stable and `video-params` event timing proven
- [ ] PLIST title metadata (`playlist/N/title` RW) + redirect-aware playlist diffing — trigger: users hit playlist-file (`redirect`) scenarios
- [ ] RESZ candidate implementation plan (separate future milestone) — trigger: RESZ-01 findings identify a bounded change

### Future Consideration (v2+)

- [ ] Per-item `loadfile <options>` (start time, per-entry hwdec) — defer; niche
- [ ] Anime4K parameter tuning via `--glsl-shader-opts` — defer; power-user escape hatch already exists via the raw options API
- [ ] Window-sizing policy option (autofit-style) for host app windows — defer pending RESZ-01 findings; contested upstream territory

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| PLIST-01 high-level playlist API | HIGH | LOW-MEDIUM (all mpv primitives + typed events exist) | P1 |
| A4K-01 modes + toggle + tiers | HIGH (differentiator) | MEDIUM (assets + backend matrix) | P1 |
| A4K-01 software-fallback honesty | MEDIUM | LOW | P1 |
| RESZ-01 investigation (report + memory) | MEDIUM (de-risks future work) | HIGH but bounded; no product code | P1 (scoped to investigation) |
| A4K auto mode by resolution | MEDIUM | MEDIUM | P2 |
| PLIST title/redirect handling | LOW-MEDIUM | LOW-MEDIUM | P2 |
| Window-sizing policy option | LOW (app-owned concern) | MEDIUM + contested semantics | P3 |

## Competitor Feature Analysis

| Feature | vanilla mpv | mpv.net | IINA | Jellyfin MPV Shim | media_kit | mpv_kit (plan) |
|---------|-------------|---------|------|-------------------|-----------|----------------|
| Anime4K preset modes | CTRL+0..6 official templates | F4/F5 + Menu→Video→Anime4K (issue #666) | CTRL+1..3 via advanced settings | Whole-profile picker (FSRCNNX/Anime4K packs), `k` unloads | none (manual shader files) | Typed enum A/B/C/A+A/B+B/C+A + Off |
| Per-mode A/B/C selection | yes | pack-dependent | yes | no | n/a | yes |
| Runtime hot toggle | yes (change-list) | yes | yes | yes | n/a | yes via existing options/command API |
| Auto mode by source resolution | community configs only (conditional auto profiles) | no | no | no | no | planned, opt-in, Dart-side |
| Playlist API | commands/properties | GUI | GUI | server-driven | `Playlist` + `add/remove/jump/move/next/prev/shuffle/mode` + streams | media_kit-parity + `playlistEntryId`-keyed events |
| Window resize on video change | `--auto-window-resize` (yes default); owns HWND; sync resize path | follows mpv | follows mpv | follows mpv | window is app-owned | app-owned; RESZ-01 documents, no policy imposed |

Competitor window semantics worth citing in the RESZ report (from upstream issue #7204): VLC anchors the top-left corner on size change; Kodi keeps window size and only scales the video; mpv keeps the center fixed and resizes to the video size.

## Sources

Primary (fetched directly, HIGH confidence):

- Anime4K official repo — README; `md/GLSL_Instructions_Advanced.md` (mode definitions, best practices, frame budgets); `md/GLSL_Instructions_Windows_MPV.md` (keybinds); official `GLSL_Windows_Low-end` / `High-end` templates (`mpv.conf`, `input.conf`); LICENSE (MIT); release v4.0.1 — https://github.com/bloc97/Anime4K
- mpv manual master source (fetched raw from mpv-player/mpv): `DOCS/man/options.rst` — `--glsl-shaders`, `--glsl-shader-opts`, `--auto-window-resize`, `--force-window-position`, `--window-scale`, `--autofit*`, `--keepaspect(-window)`, `--load-auto-profiles`, `--loop-playlist/--loop-file`, `--geometry`; `DOCS/man/input.rst` — playlist commands, playlist properties, `start-file`/`end-file` event fields, `video-params` — https://github.com/mpv-player/mpv
- media_kit source (media-kit/media-kit `main`): `media_kit/lib/src/player/player.dart`, `platform_player.dart` — playlist API + stream controllers — https://github.com/media-kit/media-kit
- GitHub API (commits + PRs, mpv-player/mpv): PR #18842 "w32_common: resizing fixes again..." (28 commits, merged 2026-11-19); w32_common.c / vo.c / win_state.c commit timelines Jun–Nov 2026; commit `fd9265a905` identity ("context_angle: remove the D3D9 renderer", 2026-10-09); release dates v0.41.0 / v0.42.0

Secondary (community/player UX, MEDIUM confidence):

- mpv.net Anime4K usage — https://github.com/mpvnet-player/mpv.net/issues/666
- Jellyfin MPV Shim shader packs — https://github.com/jellyfin/jellyfin-mpv-shim (README)
- IINA install instructions — https://github.com/bloc97/Anime4K/blob/master/md/GLSL_Instructions_Mac_IINA.md
- SMPlayer usage — https://github.com/bloc97/Anime4K/issues/64
- mpv resize-semantics discussions — https://github.com/mpv-player/mpv/issues/7204 (closed Jan 2025; competitor semantics), #12685 (closed Aug 2024), mpv.net #391 (FR)
- Correction: mpv #15099 = "Memory leak starves playback" (Nvidia+OpenGL loop leak), NOT resize — https://github.com/mpv-player/mpv/issues/15099

---
*Feature research for: mpv_kit v0.1.8 — Anime4K, playlist API, resolution-switch investigation*
*Researched: 2026-11-29*
