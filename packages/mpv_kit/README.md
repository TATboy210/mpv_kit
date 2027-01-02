# mpv_kit

Complete, low-overhead Dart FFI bindings for **libmpv 0.42** (client API
2.6): every exported client API function, `mpv_node` conversion, an
isolate-safe event loop and a typed high-level `Player`. Pure Dart — works
in Flutter apps and in command-line programs.

For video output in Flutter use
[mpv_kit_video](https://pub.dev/packages/mpv_kit_video), which re-exports
this package; to ship libmpv with your app use
[mpv_kit_libs](https://pub.dev/packages/mpv_kit_libs).

## Features

* **`Mpv`** — 1:1 client API: commands (sync/async, abortable),
  properties (typed via `mpv_node`, sync/async), `observeProperty` streams,
  typed `events`, hooks, log messages, sub-clients.
* **`Player`** — typed playback state as `MpvState<T>` (value + change
  stream): position, duration, pause, buffering, tracks, playlist, chapters,
  video params, active hardware decoder, …; commands for open, seek,
  playlist, tracks, subtitles, audio/video adjustments and screenshots.
* **`MpvOptions`** — every option of the bundled libmpv as a typed
  `MpvOption<T>` with choices/ranges, for `Mpv.getOptionValue` /
  `Mpv.setOptionValue`.
* **Catalog** — `mpvProperties`, `mpvCommands`, `mpvOptions` generated
  from mpv's documentation.
* **Custom stream protocols** — `Mpv.registerStreamProtocol` serves
  `myproto://…` URLs from a Dart `MpvStreamSource` that may answer
  asynchronously (requires the mpv_kit libmpv, patch 0006).
* **Secure defaults** — config files, scripts, ytdl, OSC and default key
  bindings are disabled unless enabled explicitly.

## Usage

```dart
import 'package:mpv_kit/mpv_kit.dart';

Future<void> main() async {
  final player = Player(options: {'vo': 'null'}); // audio only, no video
  player.position.stream.listen((p) => print('at $p'));
  player.errors.listen((e) => print('failed: ${e.message}'));
  await player.open('https://example.com/stream.m3u8');
  await Future<void>.delayed(const Duration(seconds: 10));
  await player.dispose();
}
```

Low-level access:

```dart
final mpv = Mpv.create(options: {'vo': 'null'});
mpv.events.where((e) => e is FileLoadedEvent).listen((_) => print('loaded'));
mpv.command(['loadfile', 'video.mkv']);
mpv.observeProperty('time-pos').listen(print);
mpv.setOptionValue(MpvOptions.volume, 50.0);
```

Disposing a low-level `Mpv` without holding the platform thread:

```dart
await mpv.disposeAsync();
// Returning does not mean the core is already gone; wait explicitly:
await mpv.coreDisposed;
```

`disposeAsync` keeps the same six-step teardown ordering as the synchronous
`dispose()` (which is unchanged) and bounds the blocking segments instead of
one unbounded native destroy; `coreDisposed` is the bounded wait for the
core handle.

Since 0.1.10 the teardown entries also honour the create lease: a dispose
that starts while a `MpvVideoController.create` round trip is in flight
waits for it within a bounded window (an in-flight create that loses the
race is discarded-and-reported and fails with a typed `StateError` — see
the 0.1.10 CHANGELOG entries).

Serving a stream from memory:

```dart
mpv.registerStreamProtocol(
  'mem',
  (uri) => MpvMemoryStreamSource(bytes),
);
mpv.command(['loadfile', 'mem://clip']);
```

## Playlist

**`open()` replaces the playlist (decision D-01).** Opening a file clears
the playlist and plays that file. mpv's `autocreate-playlist=no` default is
kept, so opening a local file never silently expands into its sibling
files. To opt into mpv's directory expansion, pass the existing option —
there is deliberately no extra API parameter for it, because it is an mpv
option already reachable through `options`:

```dart
final player = Player(options: {'vo': 'null', 'autocreate-playlist': 'same'});
await player.open('/music/01-intro.flac'); // playlist grows to the folder
```

**Add while watching** — nothing interrupts the current entry:

```dart
await player.insertAt(0, 'a.mkv');      // queue at index (no auto-play)
await player.insertNext('b.mkv');       // queue right after the current entry
await player.insertPrevious('c.mkv');   // queue right before the current entry
await player.appendPlay('d.mkv');       // append; plays it if idle
await player.insertAt(2, 'e.mkv', play: true); // ... and start it if idle
```

**Remove by id, not by index** — mpv has no id-taking remove, so
`removeById` resolves the id against an ordered snapshot of the live
playlist, re-checks `playlist/<index>/id` right before the command, and
verifies + reconciles afterwards. The order matters for your own writes: a
synchronous read is a lock request that mpv serves ahead of the queued
async writes (`misc/dispatch.c:283-286`), so the index comes from one async
property read queued *behind* every playlist write you enqueued earlier —
including un-awaited `insertAt` / `add` calls, which it therefore covers.
Concurrent mpv changes (eof advance, m3u redirect, autocreated playlists,
coalesced notifications) and stale or foreign ids never throw — mismatches
reconcile from the fresh snapshot and return `false`. Honest limit: only
writes queued *before* the call are covered. A write enqueued after it is
not: one landing between the re-check and the command can still remove
whatever entry shifted into the index (mpv offers nothing better).
Collateral detection downgrades the result to `false` when any *other*
known entry vanished with the removal, and the projection converges either
way — `true` means the id is gone afterwards and no other known entry
disappeared then:

```dart
final id = player.playlist.value[1].id!;
if (await player.removeById(id)) print('removed');
```

**Two position states and derived events.** mpv has a playlist *cursor*
(`playlist-current-pos`) and an *actually playing* entry
(`playlist-playing-pos`), and mpv_kit keeps them apart:

```dart
player.playlistIndex.value;        // the cursor (playlist-pos)
player.playlistPlayingIndex.value; // -1 outside start-file..end-file
player.playlistEvents.listen((e) {
  switch (e) {
    case MpvPlaylistEntriesAdded():   // ... full-snapshot diffs
    case MpvPlaylistEntriesRemoved():
    case MpvPlaylistReordered():
    case MpvPlaylistEntryUpdated():
    case MpvPlaylistCurrentChanged(): // cursor moved (no playback switch)
    case MpvPlaylistPlayingChanged(): // start-file/end-file correlated,
                                      // carries EndFileReason
  }
});
```

Writing `playlist-current-pos` moves the cursor *without* switching
playback: a `MpvPlaylistCurrentChanged` arrives, `playlistPlayingIndex`
stays. Events are pure diffs of complete mpv snapshots — never maintain
your own list from them; mpv stays the only authority. Entry ids are opaque
and valid only for this `Player` instance's lifetime. The
`playlistEntryId` on the position events is a best-effort correlation
against the most recently observed snapshot: under redirect shifts or
coalesced notifications it can briefly reflect the entry that previously
held the index, and the redirect backfill emits `index == -1` carrying the
replaced entry's id.

**`move(from, to)` follows mpv's `playlist-move` paradox** — `to` names the
*target entry*, not the final index. With `[A, B, C, D]`:

| call | result | why |
|---|---|---|
| `move(0, 2)` | `[B, A, C, D]` | forward: A lands at 1, inserted *before* the old C |
| `move(0, 1)` | `[A, B, C, D]` | adjacent forward move is a no-op |
| `move(0, 4)` | `[B, C, D, A]` | moving to the end: pass `to == length` |
| `move(2, 0)` | `[C, A, B, D]` | backward lands exactly at `to` |
| `move(1, 0)` | `[B, A, C, D]` | adjacent backward move swaps |

**Playlist files.** `openPlaylist([m3uPath])` starts the file and mpv
expands it via a demuxer redirect into its entries; the raw
`mpv.command(['loadlist', m3uPath, 'replace'])` parses it directly without
that bounce. HLS `.m3u8` is a streaming format — `open()` it as a single
entry, never `loadlist` it. Entries resolve relative paths against the
playlist file's directory; through a `custom://` stream bridge mpv cannot
resolve relative paths, so make them absolute in Dart. Playlist files are
assumed UTF-8.

**Loop and shuffle** — three concepts, one table:

| intent | media_kit | mpv_kit | mpv property/command |
|---|---|---|---|
| no looping | `PlaylistMode.none` | `setLoopMode(MpvLoopMode.none)` | `loop-file=no`, `loop-playlist=no` |
| repeat current file | `PlaylistMode.single` | `setLoopMode(MpvLoopMode.file)` | `loop-file=inf` |
| repeat playlist | `PlaylistMode.loop` | `setLoopMode(MpvLoopMode.playlist)` | `loop-playlist=inf` |
| repeat N times | — | `mpv.setProperty('loop-playlist', N)` | `loop-playlist=N` |
| shuffle | `setShuffle(true)` | `shufflePlaylist()` | `playlist-shuffle` |
| restore order | `setShuffle(false)` | `unshufflePlaylist()` | `playlist-unshuffle` |

`unshufflePlaylist` is a **single-step restore**: it only undoes the most
recent `shufflePlaylist()` (mpv keeps one snapshot); a second call is a
no-op, not a toggle.

**Async ordering contract.** Command methods (`insertAt`, `add`, `move`,
`jump`, …) resolve when mpv *accepts* the command, not when the effect is
visible — observe `playlist` / `playlistEvents` for the actual state.
`removeById` is the exception: its future resolves only after one ordered
property reply (queued behind your earlier un-awaited writes), mpv's
acceptance of the removal and the post-removal live verification.

## Subtitles

### Loading and managing tracks

After playback starts, add an external track with a native path or URL.

```dart
await player.addSubtitle(path, title: 'English', lang: 'eng',
    mode: MpvSubtitleAddMode.cached);
await player.rescanExternalFiles(); // Keep the user's manual selection.
```

| Mode | Effect |
| --- | --- |
| `select` (default) | Load and select a new track, even for a repeated path. |
| `auto` | Add without forcing a switch. Equivalent to `select: false`. |
| `cached` | Select an existing external track for the same path or load and select on a miss. A hit ignores title, language and disk changes. |

An explicit `mode` takes precedence over the existing `select` argument.
Adding a subtitle returns no track ID. For add, reload and rescan, a command
reply can precede Dart state updates. Check the current `tracks` and
`subtitleTrack` values and watch for changes before highlighting a track.
A cache hit or an unchanged ID may produce no new event.

* `player.removeSubtitle(id)` removes an external track synchronously.
* `await player.reloadSubtitle(id)` (omit the argument for the primary
  subtitle) rereads an external file. mpv removes the old track and can
  promote the replacement to primary. The wrapper restores both selection
  slots and returns the replacement ID, which may be unchanged. It uses the
  last matching external filename for duplicate paths. A custom title may
  be lost. Serialize reloads with track and file changes. Removing or
  reloading an embedded track throws `StateError`.
* Rescan passes `keep-selection` by default. Use `keepSelection: false`
  to let mpv reselect tracks.

For [missing external PGS cues after seeking](https://github.com/mpv-player/mpv/issues/18676),
wait for playback to restart after **each** seek, then call
`await player.reloadSubtitle()` for the selected PGS track. The pinned
build does not include upstream PR #18911.

`MpvTrack.forced` identifies forced tracks. `image` denotes a still image.
Identify PGS subtitles by `codec == 'hdmv_pgs_subtitle'`. Treat
`externalFilename` as private. It can expose an absolute path, URL or
the entire memory payload. Keep it out of logs and uploads.

### In-memory subtitles

For **trusted input** use `await player.addSubtitle('memory://$srt', title: 'Notes')`.
Pass the raw UTF-8 text. The pinned Windows build detected SRT without a
file extension and preserved Chinese text, emoji and literal percent escapes
such as `%20`. Use `hex://` for hex-encoded binary data. The stream copies
the payload. Apply an application-specific budget before loading data.
Samples of 1, 64 and 256 KiB and 1, 4 and 16 MiB exposed the track and
first cue marker. The API imposes no size cap. Larger payloads are untested.
The native track list already contained the track at command reply in the
probe. Dart observers update independently.

### Timing, navigation and text

Positive `setSubtitleDelay` values show subtitles later. Read back
`subtitleDelay` or reset it with `Duration.zero`. A +500 ms delay persisted
across opening file A, then B, then A again on the same player.

* `await player.seekToSubtitle(1)` moves playback to the next cue with a
  small mpv offset. Use -1 for the previous cue and 0 for the current cue.
  Embedded cues may be unavailable until decoded. Enabling
  `sub-ass-prune-delay` can prevent navigation to discarded cues.
* `await player.stepSubtitle(1)` changes `sub-delay` to bring the next cue
  to the current position, leaving the picture in place.

Both take a signed mpv integer. The wrapper sends no command for
`MpvSubtitleNavigationResult.noPlaybackTime` or `noSubtitleTrack`.
`requested` confirms dispatch only. mpv can silently skip an unavailable
cue or decoder. Inspect position or delay to confirm movement.

Use `subtitleText.value` or its stream for copying or app-side translation.
`subtitleAssText` reads the current ASS event on demand, returning null
in a gap. It has no continuous observer and does not expose a full script.

### CLI-only aliases

At player creation use the runtime list options `scripts`, `script-opts`,
`sub-files`, `audio-files`, `cover-art-files` and `external-files`.
Their singular CLI aliases (`script`, `script-opt`, `sub-file`, `audio-file`,
`cover-art-file`, `external-file`) are ignored during libmpv initialization.
`Player` logs a hint containing option names only and continues as before.
For a per-file subtitle use `player.open(url, options: {'sub-file': path})`,
which uses mpv's CLI option parser.

See `.planning/phases/38-subi/38-CONCLUSIONS.md` and
`.planning/phases/39-subt/` in the repository for evidence and limitations.

## Loading libmpv

`MpvLibrary.open()` resolves libmpv from an explicit `libraryPath`, then
the `MPV_KIT_LIBMPV_PATH` environment variable, then the platform default
names (`libmpv-2.dll`, `libmpv.2.dylib` / the bundled framework,
`libmpv.so.2`). A client API major version other than 2 is rejected.
`MpvLibraryNotFound` lists every attempt.

## Threading

All `Mpv` methods are synchronous FFI calls that libmpv documents as
thread-safe. Events are delivered on the isolate that created the
instance: mpv's wakeup callback posts to a `NativeCallable.listener`, which
drains the event queue without blocking.

## License

MIT for the Dart packages; prebuilt libmpv binaries distributed by mpv_kit are GPL-3.0-or-later — see [NOTICE](https://github.com/TATboy210/mpv_kit/blob/main/NOTICE) for the full license inventory.
