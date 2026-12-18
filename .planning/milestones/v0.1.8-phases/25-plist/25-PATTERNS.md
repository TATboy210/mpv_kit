# Phase 25: PLIST 播放列表 API - Pattern Map

**Mapped:** 2026-12-01
**Files analyzed:** 7 (3 core + 1 barrel + 2 test + docs)
**Analogs found:** 7 / 7 (all in-repo, all git-tracked)

All quoted line numbers verified against the working tree (post-Phase 24 base,
`feat/mpv-master-upgrade`). Vendored mpv docs are 0.42.0 release — authoritative
per phase context.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `packages/mpv_kit/lib/src/player/player.dart` (modified) | service (high-level facade over mpv commands) | request-response (async commands) + event-driven (playlistEvents stream) | its own playlist method group `:814-863` + `MpvState` `:22-46` + `_bind` `:1072-1107` + `openPlaylist` coalescing `:742-769` | exact (self-extension) |
| `packages/mpv_kit/lib/src/player/models.dart` (modified) | model | transform (mpv_node → typed model) | `MpvPlaylistEntry` `:103-132` (base), `MpvDemuxerCacheState.fromNode` `:325-353` (never-throws parse pattern) | exact |
| `packages/mpv_kit/test/player_test.dart` (modified) | test (real libmpv integration) | request-response | its own harness: `_until` `:15-17`, `_lavfi` `:13`, playlist tests `:90-97`, `:125-129`, polling group `:423-567` | exact (self-extension) |
| `packages/mpv_kit/lib/mpv_kit.dart` (modified only if a new file/type needs export) | config (barrel) | — | its own export list `:13-29`; PLIST work modifies `player.dart`/`models.dart` which are already exported `:27-28` → likely zero change; new public types would be appended additively | exact |
| `packages/mpv_kit/test/api_freeze_test.dart` (modified) | test (reflective freeze gate) | — | `_baseline` map `:38-171` — new Player public symbols are APPENDED to `Player` set (existing signatures must show zero diff) | exact |
| `packages/mpv_kit/CHANGELOG.md` (modified) | docs | — | `## 0.1.6` entry style `:5-12` (feature paragraph, "Added: …, additive, existing signatures unchanged") | role-match |
| `packages/mpv_kit/README.md` + `docs/` (modified) | docs | — | README `## Features` `:13` / `## Usage` `:33` sections; media_kit migration doc `docs/MIGRATING_FROM_MEDIA_KIT.md` for cross-plugin semantics tables | role-match |

mpv-side reference (not code, but the authoritative command/property ground truth
the new code wraps):

| Reference | Location (git-tracked) |
|-----------|------------------------|
| `loadfile` full flag table incl. `insert-at`/`insert-next`/`play`/deprecated `*-play` | `native/mpv/DOCS/man/input.rst:542-607` |
| `loadlist` (m3u/pls) flags | `native/mpv/DOCS/man/input.rst:609-656` |
| `playlist-play-index` restart guarantee | `native/mpv/DOCS/man/input.rst:516-540` |
| `playlist-remove <index>` semantics | `native/mpv/DOCS/man/input.rst:661-665` |
| `playlist-move` paradox (verbatim) | `native/mpv/DOCS/man/input.rst:667-672` |
| `playlist-current-pos` ("only vaguely useful") | `native/mpv/DOCS/man/input.rst:3444-3463` |
| `playlist-playing-pos` (-1 outside start-file..end-file) | `native/mpv/DOCS/man/input.rst:3465-3475` |
| `playlist` node shape (`current`/`playing`/`title`/`id`; **no duration key**) | `native/mpv/DOCS/man/input.rst:3485-3536` |
| `playlist/N/id` lifetime rule (unique for core instance lifetime) | `native/mpv/DOCS/man/input.rst:3512-3516` |
| `--autocreate-playlist=<no\|filter\|same>` | `native/mpv/DOCS/man/options.rst:4540-4552` |

---

## Pattern Assignments

### `packages/mpv_kit/lib/src/player/player.dart` (service, request-response + event-driven)

All new methods live in the existing `// --- Playlist ---` section; no new file
(DECISION D-01/D-02 keep the surface in `Player`; ARCHITECTURE §4.3: not `Mpv`,
not native).

**Imports pattern** (lines 8-19 — unchanged, nothing new needed):
```dart
import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' show min;

import 'package:meta/meta.dart';

import '../core/errors.dart';
import '../core/events.dart';
import '../core/mpv.dart';
import 'hwdec_defaults.dart';
import 'models.dart';
import 'resume_options.dart';
```

**Async command pattern** — the shape every insert/removeById method copies
(`add` at `:771-773`, `seek` at `:788-793`):
```dart
/// 追加到播放列表末尾。
Future<void> add(String url) =>
    mpv.commandAsync(['loadfile', url, 'append']).result;
```
`MpvAsyncCommand.result` (via `Mpv.commandAsync`, `core/mpv.dart:378-392`)
resolves when mpv **accepted** the command, not when it took effect — this is
the documented contract (PL-2) to restate in every new method's `///` docs.

**Fire-and-forget sync command pattern** — the existing navigation/removal
group (`:814-838`), which `insertNext`/`insertPrevious` sit beside and
`removeById` reconciles around:
```dart
// --- Playlist ----------------------------------------------------------
/// Plays the next playlist entry.
void next() => mpv.command(['playlist-next']);

/// Plays the previous playlist entry.
void previous() => mpv.command(['playlist-prev']);

/// Plays playlist entry [index].
void jump(int index) => mpv.command(['playlist-play-index', index]);

/// Moves playlist entry [from] to position [to] (`playlist-move`).
void move(int from, int to) => mpv.command(['playlist-move', from, to]);

/// Removes playlist entry [index].
void remove(int index) => mpv.command(['playlist-remove', index]);
```

**Named-map command form** — used when per-file options ride along (`open`,
`:715-732`); relevant if insert methods grow an options parameter:
```dart
await mpv.commandAsync({
  // 0.42 client API 2.6: the canonical key is "_name"; "name" is still
  // accepted, but "_name" avoids colliding with a command argument named
  // "name".
  '_name': 'loadfile',
  'url': url,
  'flags': 'replace',
  if (start != null || options != null)
    'options': {...?options, if (start != null) 'start': _seconds(start)},
}).result;
```

**Batch coalescing pattern** (`openPlaylist`, `:742-769`) — submit-all-then-await
so mpv coalesces `playlist` property notifications; PLIST-01 multi-insert and
the playlistEvents snapshot machinery must reuse this, not per-item awaits:
```dart
mpv.setProperty('pause', !play);
// `stop` clears the playlist; appended entries do not start playback
// on their own, so the chosen entry is started explicitly.
mpv.command(['stop']);
final appends = <Future<Object?>>[];
try {
  for (final url in urls) {
    appends.add(mpv.commandAsync(['loadfile', url, 'append']).result);
  }
} on Object {
  for (final f in appends) {
    f.ignore();
  }
  rethrow;
}
await Future.wait(appends);
mpv.command(['playlist-play-index', startIndex]);
```

**MpvState broadcast-stream pattern** (`:22-46`) — the template for the derived
`playlistEvents` state/stream. Note the late-event guard inside `_set`:
```dart
final class MpvState<T> {
  MpvState._(this._initial) : _value = _initial;

  final T _initial;
  T _value;
  final _controller = StreamController<T>.broadcast(sync: true);

  /// 当前值。
  T get value => _value;

  /// 值变化流（不重放当前值）。
  Stream<T> get stream => _controller.stream;

  void _set(T v) {
    // A late `ShutdownEvent` (or a dispose-ordering race) must not add to a
    // closed controller: that throws into the event loop.
    if (_controller.isClosed || v == _value) return;
    _value = v;
    _controller.add(v);
  }

  void _reset() => _set(_initial);

  Future<void> _close() => _controller.close();
}
```

**Property-binding pattern** (`_bind`, `:1072-1107`) — how `playlist-playing-pos`
gets observed (today only `playlist-pos` is bound at `:244`); the constructor
block to extend (`:239-247`):
```dart
_bind(
  'playlist',
  playlist,
  (v) => _maps(v).map(MpvPlaylistEntry.fromNode).toList(),
);
_bind('playlist-pos', playlistIndex, (v) => (v as int?) ?? -1);
// `inf` / a count / `no` (false): any value but `no` loops.
_bind('loop-file', loopFile, (v) => v != false && v != 'no');
_bind('loop-playlist', loopPlaylist, (v) => v != false && v != 'no');
```
`_bind` registers: state into `_states` (dispose closes it), a resync closure
into `_resync` (queue-overflow re-read), and one `observeProperty` subscription
whose parse errors are routed to `_reportObservationFailure` (`:1111-1120`) —
never thrown into the drain (OBS-02). Any new binding MUST go through `_bind`
(or, if lazily observed, copy the `audioDevices`/`demuxerCacheState`
late-final pattern at `:650-681` including the post-dispose close branch).

**Event-correlation pattern** (`_onEvent`, `:1166-1199`) — the only place
`StartFileEvent`/`EndFileEvent` currently land; the playlistEvents stream
annotates from here (id fields already typed in `core/events.dart:209-216`,
`:251-278`):
```dart
void _onEvent(MpvEventData e) {
  switch (e) {
    case EndFileEvent(reason: EndFileReason.error):
      // Same late-event guard as the logs branch below: teardown may have
      // closed the controller while this event was still draining.
      if (!_errors.isClosed) {
        _errors.add(
          MpvPlaybackError(
            error: MpvError.fromCode(e.fileError),
            message: mpv.errorString(e.fileError),
            playlistEntryId: e.playlistEntryId,
          ),
        );
      }
    // ... LogMessageEvent / QueueOverflowEvent (resync) / ShutdownEvent (reset)
  }
}
```

**Benign-failure swallow pattern** (`_autoTuneDemuxer`, `:359-365`; hook
`finally` at `:502-511`) — the precedent for removeById's reconcile-not-throw
rule (SC2: "benign，绝不向用户代码抛错、绝不删错片"):
```dart
try {
  mpv.setProperty('demuxer-max-bytes', budget.fwd);
  mpv.setProperty('demuxer-max-back-bytes', budget.back);
  _lastAppliedBudget = budget;
} on Object {
  // 调参失败(如 dispose 竞态)只跳过;下一次事件再试。
}
```

**State lifecycle discipline** — new playlist streams must be registered so
dispose/ShutdownEvent reach them (comment block `:275-280`):
```dart
// `position`（自定义节流解析）与 `decodeWarning`（派生状态）不走
// `_bind`，但同样必须在 dispose/ShutdownEvent 时被关闭/重置——
// 未登记的状态流永远收不到 `done`，是确认的生命周期缺陷。
_states
  ..add(position)
  ..add(decodeWarning);
```

### `packages/mpv_kit/lib/src/player/models.dart` (model, transform)

**MpvPlaylistEntry — the class PLIST-04 extends** (`:103-132`). Note: `title`
and `current` ALREADY exist; the genuinely new fields are `duration` and
`isCurrent` (the `playing` marker), plus honoring the `playing` key which the
parser currently drops:
```dart
/// `playlist/N`。
final class MpvPlaylistEntry {
  /// Creates a playlist entry.
  const MpvPlaylistEntry({
    required this.filename,
    this.title,
    this.current = false,
    this.id,
  });

  /// Parses one `playlist` node.
  factory MpvPlaylistEntry.fromNode(Map<String, Object?> m) => MpvPlaylistEntry(
    filename: m['filename'] as String? ?? '',
    title: m['title'] as String?,
    current: m['current'] == true,
    id: _int(m['id']),
  );

  /// File name or URL as added to the playlist.
  final String filename;

  /// Title, if the file or entry provides one.
  final String? title;

  /// Whether this entry is the one being played.
  final bool current;

  /// Stable playlist entry id (`playlist/N/id`).
  final int? id;
}
```

**"Honest empty / never throws" parse pattern** (`MpvDemuxerCacheState.fromNode`,
`:320-353`) — the doctrine PLIST-04's `duration` must follow (D-03: mpv's
`playlist/N` node has NO duration key — input.rst:3529-3536 — so duration is
`null` unless derivable, never fabricated):
```dart
/// Parses a `demuxer-cache-state` node; null for anything but a map
/// (the property is unavailable while no file is loaded).
///
/// Never throws: missing keys, wrong types, negative byte counts and
/// non-finite times become null/0, and inverted ranges are dropped.
static MpvDemuxerCacheState? fromNode(Object? v) {
  // Any map: readNode yields Map<String, Object?>, hand-built ones may not.
  if (v is! Map<Object?, Object?>) return null;
  ...
}
```

**Value-equality + hash pattern** for the extended entry if it becomes a
compared value (`MpvAudioDevice`, `:256-266`; `MpvDemuxerCacheState`,
`:394-440` — note `MpvPlaylistEntry` currently has NO `==`; PLIST-04's
snapshot diffing will want one):
```dart
@override
bool operator ==(Object other) =>
    other is MpvAudioDevice &&
    other.name == name &&
    other.description == description;

@override
int get hashCode => Object.hash(name, description);
```

**Tolerant int helper** — reuse `_int`/`nodeInt` (`:473-477`, `:658`); do not
re-implement:
```dart
int? _int(Object? v) => switch (v) {
  final int i => i,
  final double d => d.round(),
  _ => null,
};
```

**Enum precedent for any new typed marker** — `MpvLoopMode` (`:443-454`) is the
established media_kit-aligned enum shape (dartdoc references the media_kit
counterpart in `///`).

### `packages/mpv_kit/test/player_test.dart` (test, real libmpv)

**Harness constants and helpers** (`:13-17`):
```dart
const _lavfi = 'av://lavfi:testsrc2=size=320x240:rate=30:duration=2';

Future<T> _until<T>(MpvState<T> s, bool Function(T) ok) => ok(s.value)
    ? Future.value(s.value)
    : s.stream.firstWhere(ok).timeout(const Duration(seconds: 10));
```

**Per-test player lifecycle** (`:63-66`):
```dart
setUpAll(() => tmp = Directory.systemTemp.createTempSync('mpv_kit_test'));
tearDownAll(() => tmp.deleteSync(recursive: true));
setUp(() => player = Player(options: const {'vo': 'null', 'ao': 'null'}));
tearDown(() => player.dispose());
```

**Existing playlist test shapes to extend** (`:90-97` add/jump, `:125-129`
openPlaylist startIndex):
```dart
test('playlist add / jump', () async {
  await player.open(_lavfi);
  await player.add(_lavfi);
  final list = await _until(player.playlist, (l) => l.length == 2);
  expect(list.first.current, isTrue);
  player.jump(1);
  await _until(player.playlistIndex, (i) => i == 1);
});
```

**Polling-with-deadline pattern** for assertions on non-MpvState values (e.g.
waiting for mpv-side state after a command, race-injection cases) — group
`demuxer queue auto-tune (real libmpv)` at `:423-567`:
```dart
final p = Player(options: const {
  'vo': 'null', 'ao': 'null', 'idle': 'yes',
});
addTearDown(p.dispose);
Future<void> untilBudget(int expected) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    if (p.mpv.tryGetProperty('demuxer-max-bytes') == expected) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('demuxer-max-bytes never became $expected ...');
}
```

**Group skip guard** (`:567`, repeated `:637`) — real-libmpv groups declare:
```dart
}, skip: _libmpvMissing ? 'libmpv not available' : null);
```
with the probe at `:51-58`. New playlist cases join the real-libmpv groups (or
a new `group('playlist (real libmpv)')` with the same skip guard). The
`_libmpvMissing` probe:
```dart
bool get _libmpvMissing {
  try {
    MpvLibrary.open();
    return false;
  } on Object {
    return true;
  }
}
```

**Short-media race tests**: `_lavfi` files are 2 s; for eof-advance races use
shorter `av://lavfi:...duration=1` sources or the WAV writer `_writeSilentWav`
(`:25-49`) for seek/precision needs.

### `packages/mpv_kit/test/api_freeze_test.dart` (freeze gate)

New public Player members (insertAt/insertNext/insertPrevious/appendPlay/
removeById/playlistEvents + any new model type members) are APPENDED to the
`Player` set in `_baseline` (`:81-170`); the test asserts
`members.difference(seam) == _baseline[type]` (`:186-192`), so the existing
signature set must be untouched — the phase SC "API-freeze 反射测试对既有签名
零变化" is literally this diff. New `*ForTesting` seams go into `_seams`
(`:28-35`).

### `packages/mpv_kit/lib/mpv_kit.dart` (barrel)

Current exports already cover `models.dart` (`:27`) and `player.dart` (`:28`)
— if all PLIST work stays in those two files plus tests/docs, **no barrel
change is needed**. If the planner splits a new file (e.g.
`playlist_events.dart`), follow the additive single-line export style and
`show`/`hide` clause precedent (`:16-18`, `:27`):
```dart
export 'src/player/models.dart' hide secondsToDuration, nodeInt;
export 'src/player/player.dart';
```

---

## mpv Command/Property Forms (vendored 0.42.0 docs — authoritative)

For the planner: the exact command strings each new Dart method wraps.

### loadfile (input.rst:542-607)

`loadfile <url> [<flags> [<index> [<options>]]]`

| Goal (PLIST-01) | Command (non-deprecated 0.42 form) | Playback semantics (verbatim) |
|---|---|---|
| `insertAt(i, path)` default | `loadfile <url> insert-at <i>` | "insert-at will not immediately start playback even if the playlist was previously empty" (`:567-569`) |
| `insertAt(i, path, play: true)` | `loadfile <url> insert-at <i> <play>` — flags combine with `+`, e.g. `insert-at+play` (`:565`) | "Adding the `play` flag to them forces playback to start" (`:568-569`); play flag: "If nothing is currently playing, start playback. (Always starts with the added file…)" (`:560-563`) |
| `insertNext(path)` default | `loadfile <url> insert-next` | "Insert the file into the playlist, directly after the current entry" (`:555-556`); no auto-play |
| `insertPrevious(path)` | `loadfile <url> insert-at <cur>` with `cur = max(0, playlist-current-pos)` (mpv has no `insert-prev` flag — insertion *before* current is `insert-at` at the current index) | same no-auto-play semantics |
| `appendPlay(path)` | `loadfile <url> append+play` | `+`-combined form of `append` + `play` (`:553-554`, `:560-563`, `:565`) — NOT the deprecated `append-play` (`:571-586`: "the old way (before mpv 0.42) of forcing playback to start before the `play` flag was added") |
| index clamping | — | "the new item will be inserted at the index position in the playlist, or appended to the end if index is less than 0 or greater than the size of the playlist" (`:588-592`) |
| options arg caveat | — | "the third argument now needs to be set to -1 if the fourth argument needs to be used" (`:601-607`) |

### playlist-remove (input.rst:661-665)

```
playlist-remove <index>
    Remove the playlist entry at the given index. Index values start counting
    with 0. The special value ``current`` removes the current entry. Note that
    removing the current entry also stops playback and starts playing the next
    entry.
```
There is **no id-taking form** — `removeById` must resolve id→index from the
freshest `playlist` snapshot at command-accept time (PL-1), then verify
post-removal that the id is gone (and reconcile benignly if mpv moved the list
underneath).

### playlist-move paradox (input.rst:667-672) — for PLIST-05 docs + unit test

```
playlist-move <index1> <index2>
    Move the playlist entry at index1, so that it takes the place of the
    entry index2. (Paradoxically, the moved playlist entry will not have
    the index value index2 after moving if index1 was lower than index2,
    because index2 refers to the target entry, not the index the entry
    will have after moving.)
```

### Two distinct position states (input.rst:3444-3475)

- `playlist-current-pos` (RW): reading == `playlist-pos`; writing is "only
  vaguely useful" (hidden internal current-vs-next flag, `:3456-3463`).
- `playlist-playing-pos` (RO): "A playlist item is 'playing' if it's being
  loaded, actually playing, or being unloaded… Outside of that, it returns -1"
  (`:3465-3471`) — set during start-file..end-file window only. This is the
  property `playlistEvents` must additionally bind to distinguish
  current-changed from playing-changed (SC3/D-03).
- `playlist/N/playing` vs `playlist/N/current` (`:3498-3504`): two separate
  node flags; the current `MpvPlaylistEntry.fromNode` parses only `current`.

### playlist node shape (input.rst:3529-3536) — duration key does NOT exist

```
MPV_FORMAT_NODE_ARRAY
    MPV_FORMAT_NODE_MAP (for each playlist entry)
        "filename"      MPV_FORMAT_STRING
        "current"       MPV_FORMAT_FLAG (might be missing)
        "playing"       MPV_FORMAT_FLAG (same)
        "title"         MPV_FORMAT_STRING (optional)
        "id"            MPV_FORMAT_INT64
        "playlist-path" MPV_FORMAT_STRING (optional)
```
D-03 confirmed: no `duration` sub-property → `MpvPlaylistEntry.duration` is
honestly null in most scenarios (a duration may only be derivable when the
entry's media is itself loaded — i.e. it equals `Player.duration` for the
current entry; document exactly that, fabricate nothing).

### id semantics (input.rst:3512-3516)

"an automatically assigned integer ID that is unique for the entire life time
of the current mpv core instance" — opaque, instance-scoped (PL-4); document
on `removeById` and on the entry model.

### autocreate-playlist (options.rst:4540-4552) — D-01 docs target

```
--autocreate-playlist=<no|filter|same>
    When opening a local regular file, act as if the parent directory is opened
    and create a playlist automatically.
    :no:     Load a single file (default).
```
Decision D-01: `open()` keeps replace semantics; document the option as an
mpv-side escape hatch reachable through the existing options map (`Player(
options: {'autocreate-playlist': ...})`) — no new API surface.

### loadlist (input.rst:609-656) — PLIST-05 m3u docs target

`loadlist <url> [<flags>]` parses m3u/pls into the playlist (replace/append/
insert-next/insert-at/play). Route playlist *files* here; `loadfile` on a
playlist file demuxer-redirects instead (PL-3).

---

## Shared Patterns

### 1. Async command reply (`Mpv.commandAsync(...).result`)
**Source:** `packages/mpv_kit/lib/src/core/mpv.dart:378-392`; usage
`player.dart:771-773, 789-793`
**Apply to:** insertAt/insertNext/insertPrevious/appendPlay (all `Future<void>`
returning methods). Contract to document: resolves on mpv accept, not on
effect (PL-2).

### 2. Sync fire-and-forget command (`Mpv.command`)
**Source:** `player.dart:816-838`
**Apply to:** anything that does not need the reply; existing playlist
nav/removal methods set the precedent.

### 3. MpvState + _bind lifecycle discipline
**Source:** `player.dart:22-46` (`MpvState`), `:1072-1107` (`_bind`),
`:275-280` (manual registration comment), `:650-681` (lazy-state precedent
with post-dispose close)
**Apply to:** `playlistEvents` derived stream and any new
`playlist-playing-pos` observation. Must be in `_states` (dispose-close) and
preferably in `_resync` (queue-overflow re-read). Parse failures route to
`_reportObservationFailure`, never thrown.

### 4. Benign reconcile (never throw at user code)
**Source:** `player.dart:359-365` (swallow-and-skip), `:1166-1199` (late-event
isClosed guards)
**Apply to:** removeById race handling (SC2), playlistEvents diff under
coalesced events/redirect (PL-2).

### 5. Snapshot-diff, never incremental deltas
**Source:** full-list `playlist` binding `player.dart:239-243` +
`MpvDemuxerCacheState` never-throws parse `models.dart:325-353` +
openPlaylist coalescing `player.dart:756-767`
**Apply to:** playlistEvents stream implementation (SC3: "全量快照 diff +
已 typed 的 `playlistEntryId` 关联").

### 6. Real-libmpv test harness
**Source:** `player_test.dart:13-17` (`_lavfi`, `_until`), `:63-66`
(lifecycle), `:423-567` (polling + `addTearDown(p.dispose)`), `:567` (skip
guard)
**Apply to:** every new playlist test; race cases use short-lavfi sources and
the deadline-poll helper.

### 7. API-freeze additive discipline
**Source:** `api_freeze_test.dart:28-35` (seams), `:38-171` (baseline),
`:186-192` (zero-drift assertion)
**Apply to:** all new public Player/model symbols — append to `_baseline`,
never reorder/remove; every new symbol needs `///` dartdoc + CHANGELOG entry
(v0.1.8 section, style of `## 0.1.6` entry).

### 8. Honest-empty doctrine
**Source:** `models.dart:320-324` doc comment + D-03 + input.rst:3529-3536
(node shape)
**Apply to:** `MpvPlaylistEntry.duration` (null when unknown), `title` (null
when mpv omits it), `isCurrent`/`playing` (flag "might be missing" per docs).

---

## No Analog Found

Nothing with zero analog — every PLIST surface extends an in-repo precedent.
Two near-gaps the planner should note:

| Concern | Role | Data Flow | Nearest Analog + Gap |
|---------|------|-----------|----------------------|
| `playlistEvents` diff algorithm (snapshot compare producing entry-appended/removed/moved/current/playing change records) | derived-state stream | event-driven | `MpvState` (`player.dart:22-46`) + `_bind` (`:1072-1107`) give the transport and lifecycle; **the diff itself is new code** — no list-diff exists in-repo. Keep it pure/static for unit testing (`@visibleForTesting` seam precedent: `demuxerQueueBudgetForTesting` `player.dart:314-329`). |
| id→index resolution + post-command verification for `removeById` | service helper | request-response | `openPlaylist`'s snapshot-then-command flow (`player.dart:742-769`) shows snapshot-before-command, but no existing method re-verifies after the command. The benign-swallow precedent (`:359-365`) covers failure handling. |

## Metadata

**Analog search scope:** `packages/mpv_kit/lib/src/{player,core}/`,
`packages/mpv_kit/test/`, `native/mpv/DOCS/man/`, repo docs
**Files scanned:** player.dart (1218 lines, read fully), models.dart (659,
fully), player_test.dart (648, fully), mpv_kit.dart, api_freeze_test.dart,
events.dart (:200-290), mpv.dart (:330-410), input.rst (:510-720, :3430-3544),
options.rst (:4540-4570), CHANGELOG.md head, README.md outline
**Tracked-source gate:** all named analog paths confirmed `git ls-files`
non-empty (player.dart, models.dart, events.dart, mpv.dart, player_test.dart,
api_freeze_test.dart, mpv_kit.dart, CHANGELOG.md, README.md, input.rst,
options.rst)
**Pattern extraction date:** 2026-12-01
