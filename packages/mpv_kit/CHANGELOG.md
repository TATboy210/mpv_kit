## 0.1.10

- `Player.removeById(id)` now resolves the index from an ordered snapshot
  read that is queued behind the caller's earlier async playlist writes, so
  an application's own un-awaited `insertAt` / `add` calls no longer make it
  remove the wrong entry. Signature and return type are unchanged. Writes
  enqueued after the call are still not covered (see the `Player.removeById`
  dartdoc); the call costs one extra core round trip.
- `Mpv.disposeAsync()` bounds the core teardown instead of running one
  unbounded `mpv_terminate_destroy` on the calling isolate: the six-step
  dispose ordering of the synchronous `dispose()` is kept (prologue and
  epilogue verbatim), the core is asked to `quit` and the owner waits for
  `MPV_EVENT_SHUTDOWN` on a temporary watch client within the bounded wait,
  then the residual destroy runs with the platform-thread blocking segments
  measured and asserted below the Phase 32 target. The synchronous
  `dispose()` signature and semantics are unchanged. `Player.dispose()`
  returning does not mean the core has already vanished — `Mpv.coreDisposed`
  is the explicit bounded wait for that window. A teardown wedged in native
  code cannot be interrupted; it is abandoned and reported, never killed.
- `MpvVideoController.create` now holds a create lease across the method
  channel round trip: the lease is acquired before the `create` invoke and
  released on every exit, and the teardown entries check it before
  dismantling the core. A dispose that starts while a create is in flight
  waits for the lease within a bounded window — the async entry discards and
  reports the in-flight create on timeout and continues the teardown, while
  the synchronous entry reports and proceeds (it cannot wait without
  blocking the event loop). A create torn down in flight surfaces as a typed
  `StateError` at the create continuation (no new wire error code) and rolls
  its texture back.
- Thumbnail engine (Phase 34): `ThumbnailEngine` — a headless-`Mpv` worker
  with a priority-band queue, concurrency semaphore, request timeout,
  cancellation and the byte-budgeted LRU `ThumbnailCache` (in-flight dedup,
  size/mtime invalidation) — plus `MpvThumbnailCompat`, the
  flutter_video_thumbnail_plus replacement face whose `thumbnailData`
  returns encoded jpeg/png/webp bytes through mpv's screenshot relay.

## 0.1.9

- Dead-code sweep: removed `readTarGz` (tar.dart), `compare_pixel` (check_route_probe.py),
  and a redundant import (anime4k_smoke_test.dart) — zero behavior change, repo-wide
  reference-verified.
- License documentation corrected: core README now points to `NOTICE` (distributed
  builds are GPL-3.0-or-later; packages remain MIT).
- Internal defect hardening (see repository release notes for details).

## 0.1.8

- Added the Anime4K typed API (additive only; existing signatures unchanged):
  - `Anime4kMode`, `Anime4kVariant`, `Anime4kChain` (12 upstream-verified
    v4.0.1 const chains with duplicate-free validation) and `Anime4kGate` /
    `Anime4kGateDecision` (pure-Dart renderer gate rejecting software and
    unknown renderers without guessing).
  - `Player.setAnime4kChain(shaderPaths)` and `Player.clearAnime4kChain()` —
    atomic whole-chain replace and clear via `MPV_FORMAT_NODE` node-array
    writes to `glsl-shaders` (separator-free, no string joining or action
    strings).

- Added the playlist API (additive only; existing signatures unchanged):
  - `Player.insertAt(index, url, {play})`, `Player.insertNext(url, {play})`,
    `Player.insertPrevious(url, {play})` and `Player.appendPlay(url)` —
    queue entries with mpv 0.42's non-deprecated `loadfile` `insert-at` /
    `insert-next` / `append` flags (`+play` combined form forces playback;
    the deprecated hyphenated `append-play` is never sent). Queueing does
    not interrupt active playback.
  - `Player.removeById(id)` — removes by `playlist/N/id` with live
    id->index resolution, pre-command re-verification, post-removal live
    verification and full-snapshot reconcile. Concurrent mpv changes (eof
    advance, `end-file(redirect)` rewrites, `autocreate-playlist`
    expansion, coalesced notifications) and stale or cross-instance ids
    reconcile benignly and return `false`, never throwing at user code; at
    most one bounded retry. mpv has no id-taking remove, so the
    pre-command check compresses but cannot close the race: a concurrent
    rewrite landing inside the final dispatch hop can still remove the
    entry that shifted into the resolved index — collateral detection
    downgrades such calls to `false` when another known entry vanished in
    the same hop. Calling it on a disposed `Player` throws `StateError`
    like every other command.
  - `Player.playlistPlayingIndex` — the `playlist-playing-pos` state (-1
    outside the `start-file`..`end-file` window), distinct from the
    `playlistIndex` cursor.
  - `Player.playlistEvents` — a broadcast stream of `MpvPlaylistEvent`
    projections: `MpvPlaylistEntriesAdded`, `MpvPlaylistEntriesRemoved`,
    `MpvPlaylistReordered`, `MpvPlaylistEntryUpdated`,
    `MpvPlaylistCurrentChanged` (`playlist-current-pos`) and
    `MpvPlaylistPlayingChanged` (`playlist-playing-pos` correlated with
    `start-file`/`end-file`, carrying the `EndFileReason`). Events are pure
    diffs of complete mpv snapshots; Dart never holds an authoritative
    playlist copy.
  - `MpvPlaylistEntry.isCurrent`, `MpvPlaylistEntry.playing`,
    `MpvPlaylistEntry.duration` and value equality (`==`/`hashCode`).
    `duration` is honestly `null` on live libmpv snapshots (mpv 0.42's
    `playlist/N` node has no `duration` key); read `Player.duration` for
    the loaded file instead.
- Documented (D-01 decision): `Player.open` keeps replace semantics and
  never auto-scans sibling files (`autocreate-playlist=no` default); the
  mpv option stays reachable via `Player(options: {'autocreate-playlist':
  'same'})` with no extra API parameter. `openPlaylist([m3uPath])`
  auto-expands through mpv's demuxer redirect; `move` documents mpv's
  `playlist-move` paradox; `unshufflePlaylist` is a single-step restore.
- Updated `README.md` License section to point to root `NOTICE` (MIT for the
  Dart packages; GPL-3.0-or-later for the prebuilt libmpv binaries distributed
  by `mpv_kit`, replacing the outdated LGPL-2.1-or-later statement).

## 0.1.7

- Version aligned with `mpv_kit_video` 0.1.7 (no code change in this package).

## 0.1.6

- Added: `MpvResumeOptions` and the optional `Player(resume:)` parameter for
  libmpv's resume-playback position memory (`resume-playback`,
  `save-position-on-quit`, `watch-later-dir`, `resume-playback-check-mtime`).
  The new parameter is optional and additive; existing signatures are
  unchanged. Positions are written by libmpv when the player is disposed
  (`mpv_terminate_destroy`), so no Dart-side persistence is involved.

## 0.1.5

- Upgraded the vendored mpv from the 0.42.0 release to the master snapshot
  `v0.42.0-228-g35efcf53d` (2026-11-23), the base of the upcoming 0.43.0:
  client API 2.7, upstream's `MPV_RENDER_PARAM_RENDERER` renderer selection
  with gpu-next as the render API default (matching the plugin's existing
  `auto` ranking), the `mppl_video` refactor of vo_gpu_next, the gpu-next
  render backend over Vulkan/D3D11/GL, and the rendering fixes since
  0.42.0 (`target-gamut=auto` no longer limits the gamut to BT.709, queued
  frames are re-mapped when the reference white changes, blended
  subtitles render again after a screenshot, disc timed stills are held).
- `MpvRenderApiType` documents the `vulkan` API type (the mpv_kit
  `render_vk.h` extension) and `MpvRenderParamType` the new upstream
  `renderer` parameter (23). The FFI surface is otherwise unchanged.

## 0.1.4

- Documented the independent vendor provenance re-verification in
  `native/patches/UPSTREAM.md`: the official mpv v0.42.0 release tarball
  (sha256 `bcfebbfa…5070dd`) with the seven mpv_kit patches applied matches
  `native/mpv` exactly. No code changes.

## 0.1.3

- Fixed: `Player`/`Mpv` creation no longer hard-fails on libmpv builds whose
  option semantics differ from mpv 0.42. mpv 0.42 changed
  `hwdec-extra-frames` from an integer to a choice (`auto`); on older
  binaries that value is rejected with `MPV_ERROR_OPTION_ERROR` and the
  whole player creation aborted (51 tests failed in this configuration).
  A new compat table (`Mpv._optionValueCompat`) maps such values to their
  semantically equivalent predecessors (`auto` -> `6`), recorded in
  `Mpv.compatOptionFallbacks` for diagnostics and consumed by the
  hwdec-extra-frames auto-tune. Unknown values still fail loudly, so
  typos in user options are not masked.
- Fixed (Windows): loading libmpv by explicit path (`path:` argument or
  `MPV_KIT_LIBMPV_PATH`) failed with Win32 error 126 whenever dependency
  DLLs lived next to the target (Dart's `DynamicLibrary.open` does not use
  `LOAD_WITH_ALTERED_SEARCH_PATH`). The directory is now prepended to the
  process `PATH` before loading, so the bundle's dependency closure
  (avcodec-62.dll etc.) resolves.
- Added: mpv 0.42's D3D11 render constants (`MPV_RENDER_PARAM_D3D11_INIT_PARAMS`
  (21), `MPV_RENDER_PARAM_D3D11_FBO` (22) and `MPV_RENDER_API_TYPE_D3D11`)
  in `bindings.dart`, audited against `render_d3d11.h` with REA. The current
  native-window composition path does not use them; they unblock a future
  direct render-API backend.
- Tests: stream-bridge tests now skip (instead of fail) on stock libmpv
  builds without mpv_kit patch 0006; the hwdec auto-tune test accepts the
  compat-equivalent value on older binaries.
- Validated on Dart 3.14.0 / Flutter 3.50.0 with `ffi` 2.2.0, `hooks` 2.2.0,
  `code_assets` 2.2.0 and `lints` 6.1.0; the SDK constraint stays `^3.10.0`
  (`hooks` 2.x floor).

## 0.1.2

- Changed: `ffi` lower bound raised to `^2.2.0` (resolves with the current
  `path`, `crypto`, `ffi`, `path_provider`, `file_picker`, `shared_preferences`,
  `desktop_drop`, `cross_file`, `intl` and `logger` releases in one app; no
  runtime dependency added, public API unchanged).

## 0.1.1

- Changed: at 1080p and below, `Player` now caps mpv 0.42's
  `hwdec-extra-frames` to `2` instead of leaving it at `auto`. mpv 0.42 sizes
  the hwdec surface pool from the VO queue; with the 8-slot Windows frame ring
  that added about 50 MiB of working set at 1080p. Measured on Windows x64
  (RTX 4060), full example app, local 1080p H.264, default hardware decode,
  10 minutes: peak working set 294 -> 234 MiB. 4K/8K keep `auto`, and a value
  supplied through `options` (or changed at runtime) is never overridden.

## 0.1.0-dev.10

- Upgraded the bundled client API to **mpv 0.42.0** (client API 2.6).
  `mpvProperties`/`mpvCommands`/`mpvOptions` were regenerated: 160 properties,
  101 commands and 748 options, including `env`, `libplacebo-version`,
  `sub-lines`, `dropped-files`, `disc-menu-active`, `discnav` and
  `update-clipboard`; the removed `time-start` property is gone.
- **Breaking (generated API):** `MpvOptions.hwdecExtraFrames` is now a
  `MpvOption<String>` (`auto` or a number), because mpv 0.42 changed the
  option from an integer to a choice. `Player` now passes `auto`, which sizes
  the extra decoder frames from the VO's frame retention instead of always
  keeping six.
- `Player` sets `curl-enabled=no` explicitly: mpv 0.42 enables the libcurl
  backend by default when built with FFmpeg 8.1.3, and the old network
  behavior is kept unless an app opts in.
- Named commands use the `_name` key introduced by client API 2.6 (`name`
  remains accepted).
- mpv 0.42 defaults `tls-verify=yes`; no code overrides it. `track-list` is
  filtered by the selected edition and hides dependent tracks, and
  `demuxer-hysteresis-bytes` now takes effect.
- Optical-disc playback (CD, DVD-Video menus, DVD-Audio, Blu-ray/UHD HDMV)
  is available with the GPL full bundle from `mpv_kit_libs`.

## 0.1.0-dev.9

- Added: `defaultHwdecForBackend(os, apiToken)` (exported): the native D3D11
  render backend prunes the `vulkan` hwdec entry, whose probe can only fail
  on a D3D11 render API; `MpvVideoController.create` applies it while the
  core is idle and only when `hwdec` was not overridden.
- Added: `StreamBridge.readTimeout` (30 s) bounds one `read`/`seek` answer;
  a source that never replies no longer blocks mpv's demuxer thread forever
  (the request is answered as failed and reported like other source errors).
- Changed: `MpvVideo` never requests a render size above the video's own
  pixel size (`capRenderSize`, default true), so a 1080p video in a 4K
  window no longer allocates a 4K shared-image ring.

## 0.1.0-dev.8

- Fixed: the event drain is bounded (256 events or 2 ms per turn, continued
  from a zero-duration timer) so a log flood cannot hold the isolate and
  starve timers/platform channels; it still empties the queue to
  `MPV_EVENT_NONE`.
- Fixed: a reply event that cannot be decoded now completes its awaiting
  future with `MpvException(operation: 'decode_event')` instead of leaving
  `open`/`seek`/`screenshot` pending forever.
- Changed: `Player` re-reads every bound property when mpv reports
  `MPV_EVENT_QUEUE_OVERFLOW`, so state is current after dropped discrete
  events. The `eventQueueOverflows` doc no longer mixes the event ring with
  the separate log buffer.
- Changed: `openPlaylist` submits all `loadfile ... append` commands before
  awaiting their replies, so the playlist property is not reparsed once per
  URL (O(N^2) in the drain). If one entry fails, the later ones are already
  queued; the first error is still thrown. Synchronous `events`,
  `MpvState.stream` and `observeProperty` listeners run inside the drain and
  must not block (documented).

## 0.1.0-dev.7

- Version bump only; no API or behaviour changes in this package.

## 0.1.0-dev.6

- Changed: software decoding at 8K and above now uses at most 8 threads
  (`vd-lavc-threads`), the same cap as 4K. mpv's automatic value is up to 16
  frame threads, and each thread holds a full frame: measured on 8K HEVC
  Main10 50 fps (16-thread x64, `hwdec=no`), peak RSS 3433 -> 2213 MiB
  (-1.2 GiB) for about 8% less decode throughput (20.6 -> 18.9 s of video
  decoded per 20 s). 12 threads was not a better trade: 525 MiB more for 2%
  throughput. Values at 4K and below are unchanged, and a `vd-lavc-threads`
  you set yourself is still never changed.

## 0.1.0-dev.5

- Added: `Player.demuxerCacheState` (`MpvDemuxerCacheState`,
  `MpvSeekableRange`): bytes queued ahead and in total, buffered duration,
  source read rate and seekable ranges from `demuxer-cache-state`. Observed
  only from the first access; the parser never throws on malformed nodes.
- Added: `Player.eventQueueOverflows`, fired when mpv's event queue for the
  client overflowed (discrete events such as log messages were dropped;
  property values and command replies are not lost).
- Changed: software decoding uses at most 4 threads up to 1080p and 8 up to
  4K (`vd-lavc-threads`, set per file before the decoder starts; 8K keeps
  mpv's automatic count). Measured on a 16-thread x64: 1080p peak RSS
  153 -> 82 MiB, 4K60 484 -> 303 MiB, both still decoding at well over
  their frame rate. A `vd-lavc-threads` you set yourself is never changed.
- Changed: the frame-size demuxer budget no longer goes below mpv's own
  150 MiB default (640x360 got 21 MiB, which could starve readahead with
  high-bitrate audio). Local files only fill a few MiB of it.
- Added: `autoTuneDemuxer` parameter on `Player()` and `Player.wrap`
  (default `true`, unchanged behaviour); `false` keeps the configured
  `demuxer-max-bytes`/`demuxer-max-back-bytes` for every file.

## 0.1.0-dev.4

- Changed: `MpvLibrary.open` (and so `Mpv.create`/`Player` with `libraryPath`)
  is strict about explicitly named libraries. An explicit `path`, else a
  non-empty `MPV_KIT_LIBMPV_PATH`, is tried alone; if it fails to load
  (missing file, unresolved dependency, incompatible client API) it throws
  `MpvLibraryNotFound` carrying the loader's reason instead of silently
  falling back to the next candidate (which ran the wrong libmpv). The
  platform default names are only tried when neither is given. Signatures are
  unchanged.
- Fixed: disposing an `Mpv` while clients created from it were still alive
  hung forever; `dispose()` now disposes those clients first.
- Fixed: custom stream protocols always answer a claimed request: a source
  whose `size` getter throws, or a URI that is not valid UTF-8, fails the
  load instead of freezing it, and an opener that does not complete within
  30 s fails with `loadingFailed` (a source arriving later is closed).
- Changed: `Player` no longer hardware-decodes FFV1 by default
  (`hwdec-codecs` excludes `ffv1`, mpv #18255); override it through
  `options`.
- Changed (behavior): `Player` now defaults `hwdec` to a per-platform,
  zero-copy-first list instead of one shared list: Windows
  `vulkan,d3d11va,d3d11va-copy,auto-safe`, Linux `vulkan,vaapi,auto-safe`,
  macOS `videotoolbox,auto-safe`, other `auto-safe` (was
  `vulkan,d3d11va-copy,auto-safe` everywhere). An explicit `hwdec` in `options`
  still wins. See ADR 0006.

## 0.1.0-dev.3

- No API changes; released together with mpv_kit_libs 0.1.0-dev.3.

## 0.1.0-dev.2

- Fixed: reading `audioDevices` no longer crashes on machines without an
  audio output device (fixed in libmpv, see mpv_kit_libs). The device
  tests now run on every CI target.

## 0.1.0-dev.1

- Music and audio state for drop-in replacement of media_kit: `metadata`
  (tags, ICY titles), `audioParams`, `audioDevices` / `setAudioDevice`,
  `bufferedPosition`, `setLoopMode` / `loopMode` (`MpvLoopMode`),
  `setReplayGain`, `MpvTrack.isAlbumArt`. See
  `docs/MIGRATING_FROM_MEDIA_KIT.md`.
- Known issue: reading `audioDevices` on a machine without any audio
  output device (e.g. headless CI VMs) crashes inside mpv's CoreAudio /
  WASAPI device enumeration. Device listing is lazy, so playback never
  triggers it; machines with an audio device are unaffected.
- `Mpv`: bindings for the full libmpv 0.41 client API (client API 2.5):
  commands (sync, async, abortable), properties via `mpv_node`, property
  observers as streams, typed events, hooks, log messages, sub-clients.
- Isolate-safe event loop driven by mpv's wakeup callback through
  `NativeCallable.listener`.
- Secure defaults (`Mpv.secureDefaultOptions`): config files, scripts,
  ytdl, OSC and default key bindings disabled unless requested.
- `Player`: typed high-level player with `MpvState<T>` state streams,
  playlist, track, subtitle, audio/video adjustment and screenshot commands,
  `errors` and `logs` streams, and `addDisposeHook` for render contexts.
- `MpvOptions`: typed `MpvOption<T>` for every option of the bundled
  libmpv, with `Mpv.getOptionValue` / `Mpv.setOptionValue`.
- `mpvProperties`, `mpvCommands`, `mpvOptions`: catalog generated from
  mpv's documentation.
- Custom stream protocols served from Dart (`Mpv.registerStreamProtocol`,
  `MpvStreamSource`, `MpvMemoryStreamSource`) on libmpv builds with the
  mpv_kit stream bridge (patch 0006).
- `MpvLibrary`: libmpv lookup via explicit path, `MPV_KIT_LIBMPV_PATH` or
  platform default names, with a client API version check.
