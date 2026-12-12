# Codebase Concerns

**Analysis Date:** 2026-11-29

## Summary Risk Table

**Phase 29 dispositions (column below) are evidence-backed per the authoritative ledger `.planning/milestones/v0.1.9-phases/29-bugcln/29-TRIAGE.md` §1 (user-locked 2026-12-03, lock-as-tabled); fix commits and gate evidence live there and in the 29-0x SUMMARYs.**

| # | Severity | Area | Description | Key File | Phase 29 disposition (2026-12-03) |
|---|----------|------|-------------|----------|-----------------------------------|
| 1 | CRITICAL | Legal / binary distribution | Shipped libmpv bundles are GPL-3.0-or-later and include libdvdcss/libaacs/libbdplus (DRM circumvention libs); every app that ships the default bundle inherits GPL obligations and DMCA §1201-style exposure | `NOTICE`, `native/build/deps.sh:393` | — (out of Phase 29 scope: TRIAGE §1 grades CONCERNS #2–#13; legal posture already disclosed via NOTICE/ADR-0007 mitigation) |
| 2 | HIGH | Documentation drift / legal | Core package README still claims distributed libmpv builds are "LGPL-2.1-or-later" — contradicts `NOTICE` and ADR 0007 (GPL full since v0.1.0-dev.10) | `packages/mpv_kit/README.md:85` | **fixed-by-28** — 28-01 (LEGAL-02) rewrote README to the NOTICE pointer; commit `14d7771` (29-TRIAGE §1 C-#2) |
| 3 | MEDIUM | Lifecycle / hot restart | No `reassemble`/hot-restart handling and no `NativeFinalizer`: Dart statics reset on hot restart while native mpv core, render thread and texture persist → full native leak per restart (dev-only) | `packages/mpv_kit/lib/src/ffi/library.dart:49`, `packages/mpv_kit_video/lib/src/video_controller.dart:152-153` | **wontfix (documented)** — dev-only leak documented at `video_controller.dart:203-206`; a finalizer would race the plugin's destructor ownership-move teardown (29-TRIAGE §1 C-#3) |
| 4 | MEDIUM | FFI/render safety | `PickBackBuffer` falls back to slot 0 after `assert(false)`; in release builds (NDEBUG) an invariant violation hands out a busy ring buffer → corrupt/tearing frames and a pixel-buffer race | `packages/mpv_kit_video/src/video_renderer.cc:573-583` | **fixed (29-02)** — commits `21104de` (`return -1` sentinel + RenderOnce SkipFrame "ring exhausted" degrade) + `5b63164` (ring-exhaustion fault scenario `fallback-ring-exhaustion-skips-frame`, golden re-frozen under golden-freeze-29.sha256) |
| 5 | MEDIUM | Lifecycle / UI blocking | `Mpv.dispose()` shuts every stream bridge down before `mpv_terminate_destroy` (so the 30 s bridge timeouts do not bound it); the truly unbounded points are `mpv_wait_async_requests`, the core-thread join and the `cancel_open` join of the opener thread — a wedged core stalls the calling thread for an unbounded time | `packages/mpv_kit/lib/src/core/mpv.dart:280-283`, `native/mpv/player/client.c:397-403,530`, `native/mpv/player/loadfile.c:1331` | **fixed (Phase 32)** — `Mpv.disposeAsync()` (bounded quit→SHUTDOWN handshake, blocking segments measured and asserted ≤ 90000 µs) and the `Player` dispose stage routed through it; commits `45e11d2`/`f9cda32` (29-TRIAGE §1 C-#5) |
| 6 | MEDIUM | FFI boundary | `create` passes the raw mpv handle address and 9 symbol addresses as ints over the method channel; a disposed player or hot restart mid-flight hands native a stale pointer → crash. Guard shape (Phase 33): dual defense — native three-platform zero-handle `bad_args` ("symbols/handle"; Windows was the missing leg) plus the Dart create-in-flight lease mutex (`handle_lease.dart`), per the 2026-12-04 user ruling that kept the address+lease design over an opaque-id registry | `packages/mpv_kit_video/lib/src/video_controller.dart:186-190`, `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:318`, `packages/mpv_kit/lib/src/core/handle_lease.dart` | **fixed (Phase 33)** — dual defense landed: native zero-handle `bad_args` on all three platforms (Linux/macOS already had it verbatim; Windows added — commits `5321793`/`4217317`) and the Dart create lease (acquire before the channel invoke, release covers every create exit, teardown entries gated on it — commits `18a322b`/`8136e9e`/`02d7944`), plus the create-scale lease-wait bound that fixed the stale-handle crash root cause (`6bb69b9`); fault-tested via the 33-02 unit matrix and 33-04 real-plugin integration (29-TRIAGE §1 C-#6; todo acceptance sketch "CONCERNS row #6 updated with the fix commit" fulfilled) |
| 7 | MEDIUM | Vendored source burden | Full upstream mpv tree (917 files) tracked in git; rebases ~monthly, each rewriting most of the tree. Provenance gate exists, but pack size grows with every vendor bump | `native/mpv/` (917 tracked files), `tools/check_patches.sh` | **wontfix** — PATCH-DRIFT byte-provenance architecture REQUIRES the full base+patches tree (check_patches.sh contract); 31 MB pack documented acceptable, mitigation already in place (29-TRIAGE §1 C-#7) |
| 8 | MEDIUM | Build/release hygiene | `release.yml` triggers on **any** `v*` tag; legacy `v2.0`/`v3.0` tags already exist in the repo; header comment "no GPL libraries" contradicts the workflow's own GPL-full intent; bundle pin (`v0.1.5`) lags package version (0.1.7) | `.github/workflows/release.yml:1-11`, `packages/mpv_kit_libs/lib/src/bundles.dart:16` | **split 8a/8b** — 8a **fixed-by-28** (28-03 pinned v0.1.8 via tools/pin_bundles.dart; 28-01 cleaned the stale audit comment); 8b **wontfix** (doc tags are release-history markers — deleting rewrites published history; trigger rescope is future release-hygiene work, 29-TRIAGE §1 C-#8a/8b) |
| 9 | MEDIUM | Platform scope | No Android/iOS implementation in `mpv_kit_video` (plugin declares windows/linux/macos only); mobile consumers get no video path | `packages/mpv_kit_video/pubspec.yaml:32-38` | **filed** — platform-scope decision belongs to a future milestone; REQUIREMENTS.md Out of Scope already rules "移动端（Android/iOS/web）— 延续既有约束" (29-TRIAGE §1 C-#9) |
| 10 | LOW | FFI boundary | `MpvEventData.decode` null-checks `data` for `commandReply` but not for `getPropertyReply`/`propertyChange`/`hook`; a null `data` for those IDs would segfault (mpv contract says it never is) | `packages/mpv_kit/lib/src/core/events.dart:42,78,86` | **fixed (29-03)** — commit `6ff1025` (line-50 guard shape at all three sites, `data == nullptr` count 4; `debugNullDataForTesting` seam; 3 injected-null fault tests, RED = real 0xC0000005 VM crash pre-guard) |
| 11 | LOW | Process-global side effect | `_prependWindowsSearchPath` permanently mutates the process `PATH` via `SetEnvironmentVariableW`, affecting every later DLL resolution in the process | `packages/mpv_kit/lib/src/ffi/library.dart:172-186` | **wontfix (documented-intentional)** — required so the bundle dependency closure resolves; already skips when the dir is first; 29-03 added the documenting comment at the site (commit `b7f67b4`, +4 `///` lines, behavior unchanged) |
| 12 | LOW | Native leak (corner) | `PostMessageW` hands ownership of `new PendingEvent` to the window procedure; if the window is destroyed with the message still queued, the event leaks | `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:380-390` | **fixed (29-03)** — commit `17908a1` (plugin-lifetime `posting_enabled_` flag + destructor queued-message drain; delegate ownership-transfer block byte-untouched; golden gate green; accepted bounded residual documented at the drain site) |
| 13 | LOW | Repo hygiene | `bt/` holds 38 MB of loose DLLs (untracked, gitignored) — dev convenience only, but easy to confuse with shipped artifacts | `bt/`, `.gitignore:17` | **fixed-at-HEAD** — explanatory comment already present at `.gitignore:15-17` ("Stale local libmpv DLLs (Oct 15, pre-rebase): superseded by the mpv_kit_libs hook bundle"); ledger annotation only (29-TRIAGE §1 C-#13) |

### 已知限制（known-limitation，非缺陷行）

- **X9 已知限制 — 孤儿核的 wakeup 回调面（RULING X9: known-limitation，2026-12-12）：** 热重启孤儿核（isolate 亡而 core 存活，泄漏已记 wontfix）的 wakeup 回调打进已死 isolate 的消息端口在本机构造中未触发可检出 native 失败——33-05 复现仪器单次采集两细胞（idle 阴性对照 / playing 阳性探针，EOF 在 isolate 亡后到达）均存活 exit 0（证据 `.planning/phases/33-life-c-6-method-channel/evidence/x9-run1.log`，本地不提交；仪器 `packages/mpv_kit/test/x9_orphan_core_test.dart`）。检出力边界如实：单平台（Windows x64）单次采集，仅支持「该构造未触发可检出崩溃」，**不支持「安全」**——静默忽略与未触发在本采集内不可区分；跨平台对照行由 CI Dart 腿附带产出。裁定记录 `.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md` §X9。
  - **托管对照数据点注记（2026-12-12，33-07 本阶段唯一一次派发 run 48962727631，attempt=1，headSha `be649bd`）：** linux (ubuntu-24.04) X9-PROBE ×4 全部 `exitCode:0`（套件两遍采集）；**ubuntu-24.04-arm `X9-FINDING: playing crash -6`**（libmpv.so+0xc67a8）；**macos-15 `X9-FINDING: idle crash -6`**（mp_play_files/core_thread）——两行 FINDING 均为 F3 家族签名（32-06 I-helper 同族）。这些托管数据点**证实**本条目已记录的检出力边界：该孤儿构造在部分托管平台**能**产生可检出崩溃——「无可检出崩溃 ≠ 安全」由纯阴性转为有阳性对照；裁定语义不变（known-limitation、非缺陷行、孤儿泄漏 wontfix——崩溃发生在人造孤儿构造内，非产品路径）。逐字行见台账 `.planning/phases/33-life-c-6-method-channel/evidence/ci/ci-runs.txt`（本地不提交）。

## Tech Debt

**Vendored upstream mpv tracked in git:**
- Issue: The complete mpv source (917 files, 18 MB working tree) lives at `native/mpv/`, rebased to upstream snapshots roughly monthly (v0.41 master 2026-10-09 → v0.42.0 2026-11-04 → v0.42.0-228 2026-11-23 per `native/patches/UPSTREAM.md`). Each rebase rewrites most of the tree, so git history grows with every vendor bump (`.git` pack currently 31 MB — manageable, but the trend is linear in vendor cadence).
- Files: `native/mpv/`, `native/patches/0*.patch` (8 patches), `native/patches/UPSTREAM.md`
- Impact: Patch rebase work every upgrade; 7 of 8 patches are still mpv_kit-only (0001, 0002, 0003, 0006, 0007, 0008, 0012) and must be re-landed on each upstream refactor (0004 was already rewritten once in the 2026-11-24 rebase).
- Mitigation (already in place): `tools/check_patches.sh` provenance gate proves vendor == upstream base + patches byte-for-byte, run as the first CI step (`.github/workflows/native-verify.yml`, BUILD-01).
- Fix approach: Keep the vendor tree, but consider a shallow vendoring strategy (blobless upstream clone + patches, fetching the base at build time) or shipping the vendor tree only in release source archives (`sources-<tag>.tar.gz` is already generated by `release.yml:393-397`), dropping `native/mpv` from day-to-day git.

**Bundle pin vs package version skew:**
- Issue: Dart packages are at 0.1.7 while `bundleTag` is pinned to `v0.1.5` (`packages/mpv_kit_libs/lib/src/bundles.dart:16`); regenerating pins is a manual step (`dart run tools/pin_bundles.dart <tag>`). Package releases that forget the pin silently ship a stale libmpv.
- Files: `packages/mpv_kit_libs/lib/src/bundles.dart`, `tools/pin_bundles.dart`
- Impact: Consumers receive a libmpv that does not match the package changelog (e.g. 0.1.5/0.1.6/0.1.7 all resolve to the same v0.1.5 bundle).
- Fix approach: Make the pin bump part of the release workflow (CI step that runs `pin_bundles.dart` against the tag just published) or assert pin freshness in `flutter-plugin.yml`.

**Licensing flavor gap in the distribution path:**
- Issue: The build scripts keep an LGPL flavor (`MPV_KIT_FLAVOR=lgpl`, `NOTICE`; `packages/mpv_kit_libs/README.md:51-56`) but the release workflow publishes only the GPL full flavor, and the build hook cannot select a flavor — it only honors a user-supplied local bundle path (`packages/mpv_kit_libs/hook/build.dart:50-68`).
- Files: `packages/mpv_kit_libs/hook/build.dart`, `.github/workflows/release.yml`, `native/build/build.sh`
- Impact: Every default consumer install ships libdvdcss/libaacs/libbdplus whether the app needs disc playback or not (see Security Considerations).
- Fix approach: Add a user-define (e.g. `mpv_kit_libs: flavor: lgpl`) that selects a no-DRM pinned bundle, published as a separate release asset.

## Known Bugs

**Stale LGPL claim in the core README:**
- Symptoms: `packages/mpv_kit/README.md:85` states "libmpv itself is LGPL-2.1-or-later in the builds distributed by mpv_kit". Since v0.1.0-dev.10 the only published bundles are GPL-3.0-or-later (`NOTICE`, `docs/adr/0007-gpl-full-bundle.md`, `packages/mpv_kit_libs/README.md:8-12`).
- Files: `packages/mpv_kit/README.md:85`
- Trigger: Any pub.dev consumer of `mpv_kit` reading the License section to decide distribution terms.
- Workaround: None — the text is simply wrong and legally misleading.

**Contradictory header in release workflow:**
- Symptoms: `.github/workflows/release.yml:11` says "The bundle is audited (no GPL libraries, ...)" while line 1 declares "redistributable GPL-3.0+ (full) libmpv". The comment is a leftover from the LGPL era and misleads anyone auditing the pipeline.
- Files: `.github/workflows/release.yml:1-11`
- Trigger: Reading the workflow (no runtime effect detected; `tools/bundle_report.sh` performs the actual audit).

**Software-fallback exposure unbounded:**
- Symptoms: On GPU-backend failure the controller falls back to software rendering and emits one `softwareFallback` event to the first `events` listener (`packages/mpv_kit_video/lib/src/video_controller.dart:82-88,246-255`), but nothing caps render size on that path; at 4K the cost is a full CPU render plus triple buffer copies (~6 GB/s memory traffic per the code comment at `video_controller.dart:243-245`).
- Files: `packages/mpv_kit_video/src/video_renderer.cc:160-264` (SoftwareBackend), `packages/mpv_kit_video/lib/src/mpv_video.dart` (`capRenderSize` exists but is opt-in).
- Workaround: Apps must listen for `softwareFallback` and cap `MpvVideo.capRenderSize` themselves.

## Security Considerations

**DRM circumvention libraries in shipped binaries (top legal risk, confirmed):**
- Risk: Release bundles are built with `-Dgpl=true` (`native/build/build.sh:100`) and include libdvdcss 1.6.0 (`native/build/deps.sh:393-396`), libdvdread/libdvdnav (`deps.sh:398-403`), libaacs 0.11.1 / libbdplus 0.2.0 (`deps.sh:360-368`) plus libcdio (GPL-3.0+). libdvdcss performs CSS decryption by itself (no user-supplied key database needed, unlike AACS/BD+ which do require the user's key database — see the legal note in `NOTICE`), so the default artifact actively circumvents DVD CSS. This conflicts with the stated legal posture that "legal playback = unencrypted discs + OS/SDK delegation".
- Files: `NOTICE`, `docs/adr/0007-gpl-full-bundle.md`, `native/build/deps.sh:335-403`, `native/build/package.sh:26,94-124,181-193`, `.github/workflows/release.yml`
- Current mitigation: Thorough disclosure — `NOTICE` documents the GPL-3.0-or-later combined work, per-file license texts ship under `share/licenses/`, each bundle carries `SOURCE.txt`/`sources-<tag>.tar.gz` as the written offer, and `MPV_KIT_FLAVOR=lgpl` builds an LGPL flavor without the disc stack for self-builders. AACS/BD+ keys are never shipped (`NOTICE`).
- Recommendations: (a) publish an LGPL/no-DRM bundle flavor from the release workflow so apps opt out of libdvdcss by default; (b) let the build hook select flavor via user-defines; (c) obtain jurisdiction-specific legal review before any commercial distribution; (d) add a CI assertion that the LGPL flavor truly excludes `libdvdcss*`/`libaacs*`/`libbdplus*` files.

**Network playback surface:**
- Risk: Media URLs are passed straight to libmpv (`Mpv.command(['loadfile', ...])`, `packages/mpv_kit/lib/src/core/mpv.dart:347-361`), and the bundles ship libcurl + nghttp2 + mbedTLS (`NOTICE`), so the shipped binary contains a full HTTP(S) stack. A malicious playlist/URL handed to a consumer app becomes a network request from that app.
- Files: `packages/mpv_kit/lib/src/core/mpv.dart`, `packages/mpv_kit/lib/src/player/player.dart`
- Current mitigation: Secure defaults disable every script-execution surface — `config=no`, `load-scripts=no`, `ytdl=no`, `input-default-bindings=no`, `input-vo-keyboard=no`, `osc=no` (`packages/mpv_kit/lib/src/core/mpv.dart:111-118`); the ABI audit (`tools/rea_abi_audit`, self-test in `native-verify.yml`) constrains the exported surface to 54 audited symbols (`packages/mpv_kit/lib/src/ffi/bindings.dart:834-889`).
- Recommendations: Document for consumers that URI schemes and reachable hosts are the app's responsibility; consider exposing mpv's protocol allowlist options through the typed API.

**Supply chain of prebuilt binaries (assessed — strong):**
- Bundles are pinned by sha256 per target (`packages/mpv_kit_libs/lib/src/bundles.dart:26-33`), the archive hash is checked before install (`bundle.dart:115-124`), every file is re-verified against the bundle's own `MANIFEST.txt` (`bundle.dart:54-75`), extraction goes through a staging dir renamed atomically (`bundle.dart:127-141`), and tar entries reject absolute paths and `..` traversal (`packages/mpv_kit_libs/lib/src/tar.dart:88-94`). Downloads are HTTPS with proxy support, connect/read timeouts and atomic rename (`bundle.dart:241-266`).
- Residual risk: trust in the GitHub release of the project's own repo (`bundles.dart:19-22`); the pin protects against corrupted re-downloads, but no cryptographic signature of the release artifact is verified.
- Dependencies at risk: FFmpeg 8.1.3, libcurl, mbedTLS, libxml2, libplacebo 7.387, shaderc/SPIRV-Cross — all pinned by URL+sha256 in `native/build/deps.sh`, but there is no documented CVE monitoring process for these pins.

**Credentials / subprocess scan (clean):**
- No credentials, tokens, keystores, `.env` or certificate files found in the repo (checked `packages/`, `tools/`, `scripts/`, `example/lib`). The only `passwd` hit is a tar-traversal rejection test (`packages/mpv_kit_libs/test/bundle_test.dart:68`).
- Build scripts invoke only standard toolchains (bash/meson/ninja/cmake/pacman); `scripts/` contains a single PowerShell helper (`scripts/start-crg-http.ps1`) unrelated to packaging. All workflows declare least-privilege `permissions: contents: read`; only the release publish job takes `contents: write` (`.github/workflows/release.yml:317-319`).

## Performance Bottlenecks

**Synchronous dispose on the UI isolate:**
- Problem: `Player.dispose()` → `Mpv.dispose()` → `mpv_terminate_destroy` ran synchronously (`packages/mpv_kit/lib/src/core/mpv.dart:283`; staged in `player.dart`). The stream-bridge `shutdown()`s come first (`mpv.dart:280-282`), so the 30 s `openTimeout`/`readTimeout` (`stream_bridge.dart:186-198`) bound only `stop`→idle and any teardown that skips or reorders the bridge shutdowns — not the dispose itself. The truly unbounded points during teardown are `mpv_wait_async_requests` (`client.c:397-403`), the core-thread join (`client.c:530`) and the `cancel_open` join of the opener thread (`loadfile.c:1331`); the native dispose handler also joins the render thread synchronously (`mpv_kit_video_plugin.cpp:272-285,370-377`), bounded by the plugin's own 1 s GPU timeout / `kMaxBackoff{5000}` (`video_renderer.h:223-227`) — the plugin's internal join cap, not a bound on `mpv_wait_async_requests` or the core/opener joins.
- Improvement path: implemented in Phase 32 — `Mpv.disposeAsync()` (bounded handshake, blocking segments measured and asserted ≤ 90000 µs) with the `Player` dispose stage routed through it (`Mpv.coreDisposed` is the explicit bounded wait for the destroy window); commits `45e11d2`/`f9cda32`.

**Software fallback at high resolution:**
- Problem: See Known Bugs above — a full CPU render path at 4K+ is not viable; only a warning event exists.
- Files: `packages/mpv_kit_video/src/video_renderer.cc:160-264`, `packages/mpv_kit_video/lib/src/video_controller.dart:243-255`

## Fragile Areas

**Render loop ring/quarantine invariants:**
- Files: `packages/mpv_kit_video/src/video_renderer.cc:460-969`, `packages/mpv_kit_video/src/video_renderer.h:211-277`
- Why fragile: The ring protocol rests on arithmetic invariants (`ring_size_ = quarantine_count_ + 2 + kReadyDepth`, "ring_size_ leaves one image free" at `video_renderer.cc:581`), three generations of retired CPU buffers (`buffers_`/`retired_`/`older_`, `video_renderer.cc:257-263`), an adopt path for double resizes before a publish (`RenderOnce`, `video_renderer.cc:753-790`), a fallback ring of 5 for 8K allocation failure (`video_renderer.cc:810-833`), and device-lost/backoff state machines (`video_renderer.cc:695-725`). Combinatorially large surface.
- Safe modification: Change one ring rule at a time; rerun the native golden/fault suites (`native/tests/video_renderer_golden_*.cc`, `*_fault_test.cc`, `*_retire_twice`) on every target — CI already does this via `.github/workflows/native-verify.yml`.
- Test coverage: Good on the native side (golden sw/vk, fault injection, swap counting, DRM params); Dart-visible behavior covered by `example/integration_test/` (`d3d11_device_lost_test.dart`, `backend_soak_test.dart`, `real_file_switch_test.dart`, `uhd_endurance_test.dart`).

**Stream bridge shutdown ordering:**
- Files: `packages/mpv_kit/lib/src/core/stream_bridge.dart:237-256,278-291`, `packages/mpv_kit/lib/src/core/mpv.dart:257-302`
- Why fragile: Correctness depends on the exact dispose order — null the wakeup callback while the handle is alive, `shutdown()` every bridge (unblocking mpv threads waiting on Dart futures), then `mpv_terminate_destroy`, and only then close the `NativeCallable`s (`mpv.dart:272-287`). The claim protocol (`_b.begin(request)`, `stream_bridge.dart:280`) keeps the read buffer valid until completion; reordering any step is a use-after-free or a hang.
- Safe modification: Preserve the documented order; rely on `packages/mpv_kit/test/stream_bridge_test.dart` and `failure_injection_test.dart` after any change. Phase 32: the step-5 carrier may be swapped (the bounded `disposeAsync` handshake entry), the six-step ordering itself is unchanged.

**Isolate affinity of `Mpv`:**
- Files: `packages/mpv_kit/lib/src/core/mpv.dart:26-31,744-747`
- Why fragile: The wakeup callback is a `NativeCallable.listener` bound to the creating isolate (`mpv.dart:29`); events never arrive on another isolate, and concurrent FFI calls from a second isolate are unguarded. Nothing enforces or warns.
- Safe modification: Document single-isolate ownership in the public API; optionally assert the owning isolate in `_ensureAlive` (`mpv.dart:732-735`).

**Windows PATH mutation:**
- Files: `packages/mpv_kit/lib/src/ffi/library.dart:172-186`
- Why fragile: `_prependWindowsSearchPath` permanently rewrites the process `PATH` so the bundle's dependency closure (avcodec-62.dll etc.) resolves. Any later `DynamicLibrary.open` in the process can now pick up DLLs from the mpv bundle directory first — a global side effect invisible to callers.
- Safe modification: Prefer the documented Windows loader flags via a small native shim, or at least scope the mutation to the first `open` (it already skips if the dir is first, `library.dart:180`).

## Scaling Limits

**Single libmpv per process:**
- Current capacity: `MpvLibrary.open` caches one binding set forever (`packages/mpv_kit/lib/src/ffi/library.dart:89-100`); one library copy, many clients via `Mpv.createClient` (`mpv.dart:221-239`, children disposed recursively at `mpv.dart:263-270`).
- Limit: An explicitly requested different libmpv path is ignored after the first load (logged only, `library.dart:91-99`); two differently-built cores in one process are impossible.
- Scaling path: Process isolation per player; out of current scope.

**Bundle cache growth per checkout:**
- Current capacity: Each pin bump leaves archive + extraction in the shared output dir (~200 MB accumulated over dev.1–dev.4, per the comment at `packages/mpv_kit_libs/lib/src/bundle.dart:213-221`).
- Limit: Mitigated — `pruneStaleBundles` deletes other release-tag dirs after a successful install (`bundle.dart:221-236`), best-effort on Windows file locks.

## Dependencies at Risk

**Upstream mpv moving target:**
- Risk: Vendor tracks master snapshots (currently `v0.42.0-228`, client API 2.7; `native/patches/UPSTREAM.md`). Upstream already absorbed much of patch 0004 (gpu-next render backend) and will shift APIs again at 0.43.0 (`MPV_RENDER_PARAM_RENDERER` replaced the retired `MPV_RENDER_PARAM_VULKAN_RENDERER`, `packages/mpv_kit/lib/src/ffi/bindings.dart:214-217`).
- Impact: Each vendor bump requires a patch rebase + bundle re-release + pin bump; drift is caught (not silent) by the provenance gate and the ABI audit.
- Migration plan: Keep patch count minimal and continue upstreaming (0004 shrank significantly in the 2026-11-24 rebase per `UPSTREAM.md`).

**Flutter version coupling:**
- Risk: CI pins Flutter 3.50.0 (`.github/workflows/flutter-plugin.yml:17`), pubspec requires >=3.38.0 (`packages/mpv_kit_video/pubspec.yaml:15`), and code comments hard-code Flutter-internal behavior (`external_texture_d3d.cc:84-115` at 3.47.8, cited at `mpv_kit_video_plugin.cpp:73-85`) plus Flutter bug #158721 (`video_controller.dart:194-196`). Engine updates can silently change the texture release-callback contract the D3D11 route depends on.
- Impact: A Flutter upgrade may break compositor pickup assumptions that only integration tests would catch; the D3D11 exception paths and sync hardening (`d2e5228`, `d8f3009` history) show this area has needed repeated fixes.

## Missing Critical Features

**Mobile (Android/iOS) video output:**
- Problem: `mpv_kit_video` declares only windows/linux/macos (`packages/mpv_kit_video/pubspec.yaml:32-38`); no `android/` or `ios/` directory exists.
- Blocks: Any Flutter mobile app wanting mpv_kit video. The Dart core (`mpv_kit`) is platform-agnostic FFI and can load a system libmpv, but there is no texture path on mobile.

**Consumer-selectable bundle flavor:**
- Problem: The build hook cannot choose the LGPL (no-DRM) flavor; it honors only a local user-supplied bundle (`hook/build.dart:50-68`), and releases publish only GPL full (`packages/mpv_kit_libs/README.md:56`).
- Blocks: Apps that must avoid DRM circumvention libraries or GPL obligations.

## Test Coverage Gaps

**Hot-restart / reassemble lifecycle:**
- What's not tested: Behavior after a Flutter hot restart — Dart statics reset (`MpvLibrary._bindings`, `MpvVideoController._live`/`_handlerInstalled`) while native `instances_` (`mpv_kit_video_plugin.cpp:509`), render threads, mpv cores and registered textures persist; the create-failure path even documents the leak as "lives until process exit" (`video_controller.dart:203-206`). No `NativeFinalizer` exists anywhere in `packages/`.
- Files: `packages/mpv_kit/lib/src/ffi/library.dart:49`, `packages/mpv_kit_video/lib/src/video_controller.dart:151-153`
- Risk: During development each hot restart leaks a full native player (thread + GPU device + mpv core + texture).
- Priority: Medium (dev-only, but it compounds every restart).

**Cross-isolate use of `Mpv`/`Player`:**
- What's not tested: Any guard or test for calling the API from a non-owning isolate (events go to the creating isolate via `NativeCallable.listener`, `mpv.dart:29`).
- Files: `packages/mpv_kit/lib/src/core/mpv.dart:26-31`
- Risk: Silent absence of events; concurrent FFI from two isolates on one handle.
- Priority: Low (thread model assumes one isolate).

**Linux/macOS GL route in the main matrix:**
- What's not tested: The Linux `gl_interop.cc` path has no golden native tests (unlike sw/vk/d3d11 which have `native/tests/` golden suites); coverage relies on the xvfb opengl probe in `flutter-plugin.yml` (workflow lines 29-34) and the separate `macos-route.yml`.
- Files: `packages/mpv_kit_video/linux/gl_interop.cc`, `packages/mpv_kit_video/linux/opengl_backend.cc`
- Risk: GL-backend regressions surface late.
- Priority: Medium.

**Native→Dart event handler shape validation:**
- What's not tested: Outbound `create` results are strictly validated (STAB-04, `video_controller.dart:196-213`), but the inbound `event` handler casts `args['kind']`/`args['message']` unchecked (`video_controller.dart:310-322`) — a newer native emitting an unexpected shape throws inside the channel handler.
- Priority: Low.

## API Stability

- Overall: Stable for a 0.1.x series. Exactly one breaking commit in the entire history (`feat(native)!: mpv 0.42.0 ... 0.1.0-dev.10` — binaries, not the Dart API). Recent changes are additive: `MpvResumeOptions` (0.1.6), option tolerance/compat tables (`mpv.dart:79-132`), `MPV_RENDER_PARAM_RENDERER` bindings (`bindings.dart:214-217`).
- Guardrails: `packages/mpv_kit/test/api_freeze_test.dart` freezes the reflected public surface of `Mpv`/`Player` via `dart:mirrors` against a documented baseline; `api_surface_test.dart` supplements it. `MpvVideoBackend`/`MpvVideoRenderer` are frozen by ADR 0004 (`video_controller.dart:14-20`), with strict protocol validation of native responses (`video_controller.dart:196-213`).
- Residual churn: `forceSoftware` is `@Deprecated` on `MpvVideoController.create` (`video_controller.dart:174-175`) — its removal would be the next API break. Release cadence is fast (tags `v0.1.0-dev.3` through `v0.1.7` within weeks); consumers should pin tightly.

## Build Fragility Assessment (strong overall)

- CI exists and is layered: `flutter-plugin.yml` (build tier, 3 OS, ANGLE ban audit), `native-verify.yml` (812 lines: patch-drift gate, 6-target matrix audit, ABI audit, render smoke tests), `release.yml` (GPL bundles + SHA256SUMS + MANIFEST verification + corresponding-source archive + packaged-bundle test with the build prefix hidden), `macos-route.yml`. No missing-CI concern.
- Build scripts are parameterized (`PREFIX` argument: `native/build/build.sh:7`, `deps.sh:14,19`), cross-platform with cygpath handling (`deps.sh:26-27`), pinned+sha256-verified sources (`deps.sh:3`), and contain no hardcoded absolute paths.
- Remaining fragility: MSYS2-specific workarounds are load-bearing (libtool `pass_all` for WinSock, `deps.sh:39-46`; software-AES fallback for CLANG64/CLANGARM64 assemblers, `deps.sh:347-353`; GNU patch required because `git apply` false-succeeds, `tools/check_patches.sh:12-13`). `release.yml` triggers on any `v*` tag (`release.yml:15-16`) while legacy `v2.0`/`v3.0` doc tags exist — an accidental tag push publishes binaries.

---

## Top 5 Immediate Actions

1. **Correct the stale license claims**: rewrite `packages/mpv_kit/README.md:85` to state that distributed libmpv builds are GPL-3.0-or-later (pointing to `MPV_KIT_FLAVOR=lgpl` for self-builds), and fix the contradictory "no GPL libraries" comment at `.github/workflows/release.yml:11`. Both contradict `NOTICE`/ADR 0007 and mislead pub.dev consumers about distribution obligations.
2. **Decide the DRM-library shipping strategy**: publish an LGPL/no-DRM bundle flavor from the release workflow (build support already exists via `MPV_KIT_FLAVOR=lgpl`, `native/build/build.sh`; consumer docs at `packages/mpv_kit_libs/README.md:51-56`), add a CI assertion that the flavor excludes `libdvdcss*`/`libaacs*`/`libbdplus*`, and let the `mpv_kit_libs` build hook select flavor — making libdvdcss opt-in rather than default. Obtain jurisdiction-specific legal counsel before commercial distribution (`NOTICE` legal note).
3. **Add hot-restart and leak hygiene**: register `NativeFinalizer`s for the mpv handle and native render context (none exist today), and/or a debug-only `reassemble` hook that disposes live controllers; at minimum document the hot-restart leak (`video_controller.dart:203-206`) in the package READMEs.
4. **Make `PickBackBuffer` fail safe in release builds**: replace `assert(false); return 0;` (`video_renderer.cc:581-582`) with skip-this-frame semantics (return -1 and let `RenderOnce` issue `SkipFrame`), so an invariant violation degrades to a dropped frame instead of writing into a buffer the compositor may be sampling; add a fault test for ring exhaustion on the 8K fallback-ring path.
5. **Tighten release tag hygiene and pin automation**: scope `release.yml`'s trigger to an unambiguous pattern (e.g. `libs/v*`) or delete the legacy `v2.0`/`v3.0` doc tags, and automate the `bundleTag`/sha256 pin bump into the release pipeline so package 0.1.x releases cannot ship a stale bundle pin (`packages/mpv_kit_libs/lib/src/bundles.dart:16`).

## Research Priority Gaps

- **libdvdcss legal exposure**: Which jurisdictions matter for the project's distribution channels; the status of anti-circumvention rules (DMCA §1201 and equivalents) as applied to player libraries that decrypt CSS; whether player-focused exemptions apply. Artifacts to review: `NOTICE` legal note, `docs/adr/0007-gpl-full-bundle.md`, and the vendored libdvdcss behavior (built from `native/build/deps.sh:393-396`, version 1.6.0).
- **GPL-3.0 combined-work obligations for Flutter apps**: What "provide its own corresponding source" means for an app that bundles `libmpv-2.dll` and its closure via `mpv_kit_libs` code assets (`packages/mpv_kit_libs/hook/build.dart:30-41`) — full Corresponding Source for the application, or only for the libmpv binary?
- **Android/iOS feasibility**: libmpv render API over Android OpenGL ES / iOS Metal (mirroring `docs/adr/0005-macos-metal-route.md`); whether the Vulkan `render_vk.h` extension (`native/patches/0001-vo_libmpv-add-vulkan-render-backend.patch`) can target Android's Vulkan.
- **CVE monitoring process for pinned dependencies**: FFmpeg 8.1.3, libcurl, mbedTLS, libxml2, libgcrypt 1.12.4, libplacebo 7.387, shaderc/SPIRV-Tools (pins in `native/build/deps.sh`) — no documented advisory-tracking or rebuild-and-repin runbook exists.
- **Upstreaming the remaining patches**: 0001/0002/0003/0006/0007/0008/0012 are mpv_kit-only (`native/patches/UPSTREAM.md` table); assess which (e.g. 0003 persistent shader cache, 0006 async stream bridge) upstream would accept, to shrink the perpetual rebase burden.
- **Flutter texture-callback contract stability**: The D3D11 pickup/release instrumentation hard-codes Flutter 3.47.8 engine behavior (`mpv_kit_video_plugin.cpp:73-85`); research whether the engine exposes a stable contract for external-texture release callbacks before the next CI-pinned Flutter upgrade (3.50.0, `.github/workflows/flutter-plugin.yml:17`).

---

*Concerns audit: 2026-11-29*
