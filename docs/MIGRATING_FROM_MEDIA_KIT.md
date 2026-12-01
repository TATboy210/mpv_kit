# Migrating from media_kit

mpv_kit exposes mpv directly: state is one `MpvState<T>` per mpv property
(`value` + `stream`), commands are thin wrappers, and `player.mpv` is the
full client API for anything else. This table maps every media_kit API an
application like simple_player uses.

## Setup

| media_kit | mpv_kit |
|---|---|
| `MediaKit.ensureInitialized()` | not needed (libmpv is located by `mpv_kit_libs` / `MPV_KIT_LIBMPV_PATH`; unlike media_kit's `LIBMPV_LIBRARY_PATH`, which silently falls back to the default library when its target fails to load, a failing `MPV_KIT_LIBMPV_PATH` or explicit `libraryPath` throws `MpvLibraryNotFound`) |
| `Player(configuration: PlayerConfiguration(logLevel: …))` | `Player(options: {...})`, then `player.setLogLevel('warn')` |
| `VideoController(player)` | `await MpvVideoController.create(player)` |
| `Video(controller: c, controls: …)` | `MpvVideo(controller: c)` inside your own `Stack` for controls |
| `controller.id` (texture id) | `controller.textureId` |
| `NativePlayer.setProperty(k, v)` | `player.mpv.setPropertyString(k, v)` / `setProperty` |
| `NativePlayer.getProperty(k)` | `player.mpv.getPropertyString(k)` / `getProperty` |
| `NativePlayer.observeProperty(k, cb)` | `player.mpv.observeProperty(k).listen(cb)` |

## Opening media

| media_kit | mpv_kit |
|---|---|
| `open(Media(uri, start: d))` | `open(uri, start: d)` |
| `open(Media(uri, httpHeaders: h))` | `open(uri, options: {'http-header-fields': 'K: V,K2: V2'})` |
| `open(Media(uri), play: false)` | `open(uri, play: false)` |
| `open(Playlist(medias, index: i))` | `openPlaylist(uris, startIndex: i)` |
| `add(Media(uri))` | `add(uri)` or `appendPlay(uri)` (append + start if idle) |
| `remove(i)` | `remove(i)`, or `await removeById(entry.id)` — removes by `playlist/N/id` safely across concurrent mpv changes, returns `false` benignly when the id is stale/foreign |
| `insert(i, Media)` | `insertAt(i, uri)` / `insertAt(i, uri, play: true)` (mpv 0.42 `insert-at` flags, no auto-play by default) |
| `move(a, b)` | `move(a, b)` — see the `playlist-move` paradox below |
| `jump(i)` | `jump(i)` (deterministically restarts even the same index) |
| `next()` / `previous()` | `next()` / `previous()` |
| `setPlaylistMode(PlaylistMode.none/single/loop)` | `setLoopMode(MpvLoopMode.none/file/playlist)` |
| `setShuffle(true/false)` | `shufflePlaylist()` / `unshufflePlaylist()` |

### Playlist semantics media_kit does not tell you about

- **`open()` replaces the playlist** and never auto-scans sibling files
  (mpv's `autocreate-playlist=no` default is kept). Opt in with
  `Player(options: {'autocreate-playlist': 'same'})` — no extra parameter
  exists for it.
- **`playlist-move` paradox**: `move(a, b)` names the *target entry*, not
  the final index. With `[A, B, C, D]`: `move(0, 2)` → `[B, A, C, D]` (A
  lands at 1), `move(0, 1)` is a no-op, moving to the end needs
  `move(0, length)`, `move(2, 0)` → `[C, A, B, D]` lands exactly at 0.
- **m3u/pls**: `openPlaylist([m3uPath])` starts the file and mpv expands it
  via a demuxer redirect; `mpv.command(['loadlist', m3uPath, 'replace'])`
  parses it directly without that bounce. HLS `.m3u8` is a stream —
  `open()` it, never `loadlist` it.
- **Two position states**: the playlist cursor (`playlistIndex`) and the
  actually playing entry (`playlistPlayingIndex`, -1 outside the
  start-file..end-file window) are distinct; `playlistEvents` carries typed
  `MpvPlaylistCurrentChanged` (cursor) vs `MpvPlaylistPlayingChanged`
  (playback, with the `end-file` reason).

### Loop / shuffle concept map

| intent | media_kit | mpv_kit | mpv property/command |
|---|---|---|---|
| no looping | `PlaylistMode.none` | `setLoopMode(MpvLoopMode.none)` | `loop-file=no`, `loop-playlist=no` |
| repeat current file | `PlaylistMode.single` | `setLoopMode(MpvLoopMode.file)` / `setLoopFile(true)` | `loop-file=inf` |
| repeat playlist | `PlaylistMode.loop` | `setLoopMode(MpvLoopMode.playlist)` / `setLoopPlaylist(true)` | `loop-playlist=inf` |
| repeat N times | — | `player.mpv.setProperty('loop-playlist', N)` | `loop-playlist=N` |
| shuffle | `setShuffle(true)` | `shufflePlaylist()` | `playlist-shuffle` |
| restore order | `setShuffle(false)` | `unshufflePlaylist()` | `playlist-unshuffle` |

`unshufflePlaylist` restores only the order from before the **most recent**
shuffle (mpv keeps a single snapshot); calling it without a prior shuffle or
a second time is a no-op, not a toggle.

## Transport and audio

| media_kit | mpv_kit |
|---|---|
| `play()` / `pause()` / `playOrPause()` / `stop()` | same names |
| `seek(d)` | `seek(d)` (`exact: true` for frame-exact) |
| `setVolume(v)` (0–100) | `setVolume(v)` (100 = unchanged, up to `volume-max`) |
| `setRate(r)` | `setSpeed(r)` |
| `setAudioDevice(AudioDevice)` / `state.audioDevices` | `setAudioDevice(name)` / `audioDevices` |
| `setPitch(p)` | `mpv.setProperty('pitch', p)` |

## State (`player.stream.X` / `player.state.X`)

Every `MpvState` has `.value` (media_kit's `state.X`) and `.stream`
(`stream.X`, changes only).

| media_kit | mpv_kit |
|---|---|
| `playing` | `paused` (inverted) |
| `completed` | `completed` |
| `position` / `duration` | `position` / `duration` |
| `buffer` (absolute) | `bufferedPosition` (`bufferedAhead` is relative) |
| `buffering` | `buffering` (`bufferingPercent` for the fill level) |
| `volume` / `rate` | `volume` / `speed` |
| `width` / `height` | `videoParams.value?.width` / `height` |
| `videoParams` / `audioParams` | `videoParams` / `audioParams` |
| `tracks` / `track` | `tracks` (one list, `MpvTrack.type`) / `videoTrack`, `audioTrack`, `subtitleTrack` ids |
| `playlist` | `playlist` + `playlistIndex` (cursor) + `playlistPlayingIndex` (playing window) + `playlistEvents` (typed full-snapshot diffs: entries added/removed/reordered, entry updated, current vs playing changed) |
| `subtitle` (current text) | `subtitleText` |
| `log` | `logs` |
| `error` | `errors` (typed `MpvPlaybackError`) |
| — | `metadata` (music tags, ICY titles), `chapters`, `hwdecCurrent` |

## Tracks and subtitles

| media_kit | mpv_kit |
|---|---|
| `setAudioTrack(AudioTrack t)` | `selectTrack(MpvTrackType.audio, t.id)` |
| `setSubtitleTrack(SubtitleTrack.no())` | `selectTrack(MpvTrackType.sub, null)` |
| `setSubtitleTrack(SubtitleTrack.auto())` | `mpv.setPropertyString('sid', 'auto')` |
| `setSubtitleTrack(SubtitleTrack.uri(path))` | `addSubtitle(path)` |
| `SubtitleTrack` / `AudioTrack` / `VideoTrack` | `MpvTrack` (`id`, `type`, `title`, `lang`, `codec`, `isAlbumArt`, `raw`) |

## Music

Audio-only files play with the same `Player`. A cover image embedded in
the file is a video track with `isAlbumArt == true`; `MpvVideo` shows it
as a still frame (`audio-display=embedded-first`, mpv's default). Tags are
in `metadata` with the file's own key spelling (compare case-insensitively).
`setReplayGain(MpvReplayGain.album)` applies ReplayGain tags; gapless
playback is mpv's default (`gapless-audio=weak`).

## Lifetime

`player.dispose()` also disposes its `MpvVideoController` (in the right
order for libmpv). Disposing the controller alone keeps the player usable.
