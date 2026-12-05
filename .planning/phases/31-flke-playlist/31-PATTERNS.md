# Phase 31: FLKE playlist 测试竞态根因加固 - Pattern Map

**Mapped:** 2026-12-04
**Files analyzed:** 4 source files to modify, plus 2 evidence data drops and 4 run-only / guard files
**Analogs found:** 4 / 4 source files (exact 3, role-match 1); 3 sub-parts of source files have no analog, plus 1 data drop (see "No Analog Found")

## 0. Scope notes the planner must carry forward

- **No CONTEXT.md.** Decisions D1-D6 in `31-RESEARCH.md` are recommendations, not locked
  choices. This map is written so the planner can pick either branch of each one.
- **FLKE-04 is conditional on D3.** H2 (ordered snapshot read in `Player.removeById`) changes
  product code. Everything marked **[if H2]** applies only when D3 = H2. Under D3 = H0 the
  product code is untouched but the documentation wording is still corrected (H0 in the research
  is "不做，只改文档").
- **Public API is add-only.** No new public or `@visibleForTesting` member may be added to
  `Player` or `Mpv`. The gate is `packages/mpv_kit/test/api_freeze_test.dart` (run it, never
  edit it): `_seams` at lines 27-37 lists the only allowed `*ForTesting` names, and the test at
  lines 184-205 fails on any other public member. H2 is therefore private-only by construction.
- **Protected surface is not in the file list.** The unified `RenderBackend` lifecycle, the
  platform-native graphics backends and the golden tests in `packages/mpv_kit_video` are not
  touched by this phase and appear nowhere below as a file to modify.
- **No sleep, no retry, no rerun-until-green.** No file under `packages/mpv_kit/test` uses
  `retry:` (grepped, fixtures included); waits go through `_until` / `.timeout(...)` only.
- **Zero new dependencies.** Everything below already exists in the workspace.
- **I did not run `dart analyze` or `dart test`** (read-only mapping). Lint and analyzer claims
  below come from reading `packages/mpv_kit/analysis_options.yaml` and the resolved
  `lints-6.1.0` rule files; the executor confirms them with the first `dart analyze --fatal-infos`.

## File Classification

| # | New/Modified File | Role | Data Flow | Closest Analog | Match Quality | When |
|---|---|---|---|---|---|---|
| 1 | `packages/mpv_kit/test/playlist_test.dart` | test | event-driven (real libmpv: async command replies + property-change events, observed through projections) | the file itself: helpers lines 13-93, target test lines 579-611 | exact (in-file) | always (T1-sync, T1-barrier, P1); T4 **[if H2]** |
| 2a | `packages/mpv_kit/lib/src/player/player.dart` (dartdoc + inline comments, lines 1027-1061, 1096-1101, 1792-1799) | docs inside service | n/a | the same file | exact | always |
| 2b | `packages/mpv_kit/lib/src/player/player.dart` (`removeById` 1062-1128 and private helpers 1761-1869) | service (high-level facade over `Mpv`) | request-response (read-then-command: 1 async property reply + 1 async command reply) | `_playlistRemoveIndex` lines 1800-1828 for the await-and-catch shape; `Mpv.getPropertyAsync` `mpv.dart:518-538` for semantics | role-match only: no production code awaits `getPropertyAsync` today | **[if H2]** |
| 3 | `packages/mpv_kit/README.md` | docs | n/a | same file, lines 92-104 and 177-181 | exact | always (wording) |
| 4 | `packages/mpv_kit/CHANGELOG.md` | docs | n/a | same file, lines 1-8 (section style) and 29-41 | exact | always; line 37 sits inside the shipped `## 0.1.8` section (see decision note) |
| 5 | `.planning/phases/31-flke-playlist/evidence/local-100/` (new dir) | data drop, not source | batch (100 process exit codes) | loop in `31-RESEARCH.md` §5.2 | format from research | always |
| 6 | `.planning/phases/31-flke-playlist/evidence/ci/` (new dir) | data drop, not source | n/a | `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/evidence/ci-runs.txt` | format precedent | always |

Files checked and deliberately **not** modified:

| File | Why it is in scope to read | Why it is not modified |
|---|---|---|
| `packages/mpv_kit/test/api_freeze_test.dart` | API-freeze gate | Must stay byte-identical so a new member fails loudly |
| `packages/mpv_kit/lib/src/core/mpv.dart` | Provides `command`, `commandAsync`, `getProperty`, `tryGetProperty`, `getPropertyAsync` | H2 uses the existing public method; nothing to add |
| `.github/workflows/native-verify.yml` | Six CI legs run the test file unchanged (lines 107-138, 677-741, 850-865) | Zero workflow change (decision D4) |
| `docs/MIGRATING_FROM_MEDIA_KIT.md:30` | Only other tracked doc that mentions `removeById` | Does not quote the "dispatch hop" wording; its sentence ("safely across concurrent mpv changes") stays true under every branch |

Not found anywhere tracked: a root `README.md` mention of `removeById` or "dispatch hop". The
wording exists only in the three source files listed under Pattern Assignments below.

## Pattern Assignments

### `packages/mpv_kit/test/playlist_test.dart` (test, event-driven)

**Analog:** the file itself. Secondary analogs: `packages/mpv_kit/test/mpv_test.dart:142-149,
207-219` (async property read and its dispose behaviour) and `packages/mpv_kit/test/fixtures/open_probe.dart:15-27`
(`print(jsonEncode(...))`, lint-clean in this package).

**Imports pattern** (lines 1-11):

```dart
// Real-libmpv playlist tests (headless, vo=null, ao=null).
// Fails loudly if libmpv cannot be loaded (no silent skip).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';
```

If the `FLKE-PROBE` line is built with `jsonEncode`, add `import 'dart:convert';` between
`dart:async` and `dart:io`. That is the order `packages/mpv_kit/test/mpv_test.dart:8-12` already
uses (`async`, `convert`, `ffi`, `io`, `typed_data`). No `package:` import is needed.

**Convergence helper** (lines 13-15) — reuse as-is; it carries the 10 s bound every wait in this
file uses:

```dart
Future<T> _until<T>(MpvState<T> s, bool Function(T) ok) => ok(s.value)
    ? Future.value(s.value)
    : s.stream.firstWhere(ok).timeout(const Duration(seconds: 10));
```

**Player lifecycle** (lines 55-71) — reuse as-is. `_newIdlePlayer()` already registers
`addTearDown(player.dispose)`; `Player.dispose()` is idempotent (`player.dart:1347-1351`), so a
loop that disposes each player explicitly is also safe:

```dart
Player _newHeadlessPlayer() =>
    Player(options: const {'vo': 'null', 'ao': 'null'});

/// Creates a headless player and waits until mpv's core thread finishes
/// startup (`prepare_playlist`) and enters `idle_loop` (`IdleEvent`).
///
/// `Player.idle` starts at `true` before mpv reaches `prepare_playlist`, so
/// sending `insertAt` immediately after construction can race with startup
/// assigning `playlist->current` while the player is still idle.
Future<Player> _newIdlePlayer() async {
  final player = _newHeadlessPlayer();
  addTearDown(player.dispose);
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
  return player;
}
```

**Fixtures** (lines 95-118): `wavA`..`wavZ` are written once in `setUpAll` and removed in
`tearDownAll`. The new tests need `wavA`, `wavB`, `wavC`, `wavD`, which already exist.

**Naming convention.** Groups are `<REQ-ID> <topic> (real libmpv)` (lines 120, 346, 394, 460,
801, 830; `SC3` at 614-616). Tests read as "premise: expected behaviour" (lines 579-580). A new
group named `FLKE-02 ... (real libmpv)` fits the file; insert it after line 612, where the
`PLIST-03 removeById mpv concurrency races` group ends.

**Target test, as it stands** (lines 579-611) — this is what T1-sync replaces:

```dart
    test('coalesced property events: removal resolves the live snapshot, not '
        'the lagging Dart cache', () async {
      final player = await _newIdlePlayer();
      await player.insertAt(0, wavA);
      final seeded = await _until(
        player.playlist,
        (l) => l.length == 1 && l.first.id != null,
      );
      final targetId = seeded.first.id!;

      // Burst: several un-awaited playlist mutations so mpv coalesces the
      // `playlist` notifications and the Dart cache lags the core.
      final burst = <Future<void>>[
        player.insertAt(0, wavB),
        player.add(wavC),
        player.insertAt(1, wavD),
      ];
      // mpv's dispatch queue is FIFO: removeById's live read observes the
      // burst's effect and its command lands after it.
      final removed = await player.removeById(targetId);
      await Future.wait(burst);

      expect(removed, isTrue);
      final settled = await _until(
        player.playlist,
        (l) =>
            l.length == 3 &&
            l[0].filename == wavB &&
            l[1].filename == wavD &&
            l[2].filename == wavC,
      );
      expect(_basenames(settled), ['b.wav', 'd.wav', 'c.wav']);
    });
```

Line map used by the research: burst 591-595, the "dispatch queue is FIFO" comment 596-597
(this exact string must disappear, FLKE-01 static check), `removeById` 598, `Future.wait` 599,
`expect(removed, isTrue)` 601. Keep lines 581-587 (seed) and 602-610 (settle) unchanged in the
rewrite; they are the `_seeded` premise and the final-state assertion.

**Premise assertion pattern** (lines 432-443) — copy this shape for every premise the new tests
depend on (T1-sync's "cache still lags", T1-barrier's and P1's "live list is X at this point").
A premise that silently stops holding must fail the test, not skip it:

```dart
        // Test premise, asserted explicitly so a future playlist-shape edit
        // can never silently skip the foreign-id path: mpv assigns per-core
        // monotonic ids from 1, so p1's two-entry id range ends above p2's
        // single-entry id.
        expect(
          p2List.first.id,
          isNot(staleId),
          reason:
              'mpv ids are monotonic per core; p1 (2 entries) must end '
              'above p2 (1 entry) or this test no longer exercises the '
              'foreign-id path',
        );
```

**Existing comment style for mpv ordering facts** (lines 671-673). This is how the file already
tells readers that mpv gives no ordering between property notifications and command replies;
the replacement for lines 596-597 should read the same way and cite `misc/dispatch.c:283-286`
and `client.h:127-129`:

```dart
        // mpv may drain the `playlist` property notification before the
        // insertAt command reply, so the event must be collected by the
        // early listener, not awaited through a later firstWhere.
```

**Cache read after `removeById` returns** (lines 403-404). Six existing call sites, across five
tests, read `player.playlist.value` directly after `await player.removeById(...)` (lines 404,
413, 446, 449, 543, 573). They rely on `_reconcileFromLive()` running before the method returns,
not on property events. T4's "returned cache equals the live list" assertion copies this shape
**[if H2]**:

```dart
      expect(await player.removeById(idB), isTrue);
      expect(_basenames(player.playlist.value), ['a.wav', 'c.wav']);
```

**Dispose contract pinned by an existing test** (lines 453-457). H2 must keep this green: the
first mpv call in `removeById` has to stay synchronous so a disposed player still throws before
any `await`:

```dart
    test('removeById throws StateError after dispose', () async {
      final player = _newHeadlessPlayer();
      await player.dispose();
      await expectLater(player.removeById(42), throwsStateError);
    });
```

**Async property read in tests** — `packages/mpv_kit/test/mpv_test.dart:142-149`:

```dart
    test('async property round-trip', () async {
      await mpv.setPropertyAsync('volume', 10);
      expect(await mpv.getPropertyAsync('volume'), 10.0);
      await expectLater(
        mpv.getPropertyAsync('nope'),
        throwsA(isA<MpvException>()),
      );
    });
```

**Dispose racing an in-flight async read** — `packages/mpv_kit/test/mpv_test.dart:207-219`.
The pending request either completes normally or with `StateError`; both are legal:

```dart
    test('dispose is idempotent and fails pending requests', () async {
      final pending = mpv.getPropertyAsync('volume');
      mpv.dispose();
      mpv.dispose();
      expect(mpv.isDisposed, isTrue);
      // 可能已在 dispose 前收到应答，二者均合法
      await pending.then(
        (_) {},
        onError: (Object e) {
          expect(e, isA<StateError>());
        },
      );
    });
```

**Concurrent-lifecycle test shape** — `packages/mpv_kit/test/player_test.dart:303-325`: start
the operation, keep its future, bound every wait with `.timeout(const Duration(seconds: 5))`,
and guard teardown with `if (!p.mpv.isDisposed) p.mpv.dispose();`. Do not copy line 313 of that
file (`Future<void>.delayed` inside a dispose hook); the milestone forbids sleeps.

**Event backlog below the client ring limit** — `packages/mpv_kit/test/event_pump_test.dart:43-49`.
This is the precedent for queuing a few hundred items in one synchronous stretch:

```dart
      // Queued synchronously, so the drain cannot run between commands: this is
      // the same shape as the queue-overflow test, below the 1000-event limit.
      final self = mpv.clientName;
      for (var i = 0; i < 600; i++) {
        mpv.command(['script-message-to', self, 'flood']);
      }
      await done.future.timeout(const Duration(seconds: 10));
```

**Printed JSON line, inside this package** — `packages/mpv_kit/test/fixtures/open_probe.dart:15-27`
(the `print` calls are on lines 23 and 25). It is analyzed by the same
`packages/mpv_kit/analysis_options.yaml` and carries no ignore comment, which settles the lint
question for a `print(jsonEncode(...))` line in this package:

```dart
import 'dart:convert';

import 'package:mpv_kit/mpv_kit.dart';

void main(List<String> args) {
  final explicit = args.isEmpty ? null : args.first;
  try {
    MpvLibrary.open(path: explicit);
    print(jsonEncode({'ok': true, 'resolvedPath': MpvLibrary.resolvedPath}));
  } on MpvLibraryNotFound catch (e) {
    print(jsonEncode({'ok': false, 'attempts': e.attempts}));
  }
}
```

**Tagged evidence line convention** — `example/integration_test/backend_soak_test.dart:415-422`
and `example/integration_test/hwdec_probe.dart:299-300`. House format is
`<TAG> ${jsonEncode(<String, Object?>{'schema': ..., ...})}`, one line per fact, greppable from a
CI job log. The doc comment above the `hwdec_probe.dart` function (lines 296-298) notes that
the key order is part of the contract because CI gates match the line as text:

```dart
/// Records and prints one SOAK-CHECKPOINT line.
void _checkpoint(int round) {
  final rss = ProcessInfo.currentRss;
  _rssBytes.add(rss);
  print(
    'SOAK-CHECKPOINT ${jsonEncode(<String, Object?>{'schema': 'soak-1', 'round': round, 'utc': _utcMillis(), 'rssBytes': rss, 'controllers': _controllers, 'resizeEvents': _resizeEvents, 'renderErrors': _renderErrors, 'deviceLost': _deviceLost})}',
  );
}
```

```dart
String hwdecRequireLine(String required, HwdecReport report, String? failure) =>
    'HWDEC-REQUIRE ${jsonEncode(<String, Object?>{'schema': 'hwdec-require-1', 'required': required, 'test': report.test, 'sample': report.sample, 'at': report.at, 'api': report.api, 'hwdecCurrent': report.hwdecCurrent, 'outcome': report.outcome.wire, 'result': failure == null ? 'ok' : 'fail', 'why': failure})}';
```

Lint fact for that `print`: `avoid_print` is **not** in this package's lint set.
`packages/mpv_kit/analysis_options.yaml` includes `package:lints/recommended.yaml`, and neither
`recommended.yaml` nor `core.yaml` of the resolved `lints-6.1.0` lists `avoid_print` (it arrives
only through `flutter_lints`, which is why the `example/` files carry `// ignore_for_file:
avoid_print`). So a plain `print(...)` in `playlist_test.dart` needs no ignore comment. Do not
copy `// ignore: avoid_print` out of the research probes.

**New private helper needed: a live (uncached) list read.** No `*_test.dart` file under
`packages/mpv_kit/test` reads the raw `playlist` node; they all read `player.playlist.value`,
which is the projection. Every post-barrier assertion in the research must read the live list
instead. The parse to copy is the product's own `playlist` binding, `player.dart:241-245` and
`player.dart:1885-1886`:

```dart
    _bind(
      'playlist',
      playlist,
      (v) => _maps(v).map(MpvPlaylistEntry.fromNode).toList(),
    );
```

```dart
  static Iterable<Map<String, Object?>> _maps(Object? v) =>
      v is List<Object?> ? v.whereType<Map<String, Object?>>() : const [];
```

A test-side shape following that parse (suggested, not present in the codebase; `MpvPlaylistEntry`
and its public `fromNode` factory, `models.dart:122`, are exported by the barrel the test already
imports):

```dart
/// The playlist as mpv reports it right now, through a synchronous
/// `mpv_get_property` (a dispatch lock request). This is NOT `Player.playlist`,
/// which only advances when the event loop drains property notifications.
List<MpvPlaylistEntry> _livePlaylist(Player player) {
  final raw = player.mpv.getProperty('playlist');
  return [
    if (raw is List<Object?>)
      for (final e in raw)
        if (e is Map<String, Object?>) MpvPlaylistEntry.fromNode(e),
  ];
}
```

**Portability hazards in the research probes.** The probe sources under
`evidence/probe-2026-12-04/` are not lint-checked by this package and cannot be pasted verbatim
into `packages/mpv_kit/test/`:

| Probe idiom | Why it breaks here | Use instead |
|---|---|---|
| `(node as List)`, `(e as Map)['id']` | `strict-raw-types: true` in `analysis_options.yaml` rejects raw casts; CI runs `dart analyze --fatal-infos` (`native-verify.yml:740`) | `is List<Object?>` / `is Map<String, Object?>` as in `_maps` (`player.dart:1885-1886`) |
| `// ignore: avoid_print` | Lint not enabled in this package; a dead ignore comment is at best noise | plain `print(...)` |
| `.then` counter for "occupier not finished" | Vacuous: a `.then` callback cannot run inside the synchronous stretch, so the count always equals the total (probe5 header, lines 6-9; research pitfall 7) | The pre-burst snapshot itself is the proof: assert length 1 and the target id on the first read |
| `var maxUs = 0` accumulators, `var hist` | Fine under `prefer_final_locals` because they are reassigned | Keep every never-reassigned local `final` |

**Copy-from map for the new group** (line numbers are in `playlist_test.dart`):

| Test | Seed | Writes | Ordering premise | Remove | Assertions | Research reference |
|---|---|---|---|---|---|---|
| T1-sync (rewrites 579-611) | 581-587 | three synchronous `player.mpv.command([...])` calls (sync-write analogs: line 639, `player.stop()` 767) | synchronous read `player.playlist.value.length == 1` with `reason:` (shape 432-443) | `await player.removeById(targetId)` (598) | `removed` true; live list `[b, d, c]`; `_until` settle (602-610) | probe H |
| T1-barrier | 581-587 | un-awaited burst (591-595) | `await Future.wait(burst)` (599), then synchronous live read `[b, d, a, c]` with `reason:` | same | `removed` true; live list `[b, d, c]`; `_until` settle. Never read the cache here | probe X |
| P1 | 581-587 | 200 occupier reads + burst, enqueued in one synchronous stretch | hard assert on the first synchronous read: length 1 and `id == targetId` | none | after `Future.wait([...burst, ...slow])` the live list is `[b, d, a, c]`; print the `FLKE-PROBE` line | probe Q1 |
| T4 **[if H2]** | 581-587 | 200 occupier reads + burst | none (the product orders itself) | `await player.removeById(targetId)` | `removed` true; live list `[b, d, c]`; cache equals live list (shape 403-404) | probe Q3 |

Rules that bind all four (research §2.1 rules 1-4, §3.3):

- Only the **first** synchronous read after the occupier is protected. Later reads race the core
  again unless 200 occupier items are used.
- No assertion on the count or order of property events.
- Timing values (`Stopwatch`) and the natural histogram go into the printed line only, never into
  an `expect`. The only tracked `Stopwatch` usage is `player.dart:193-207` (microsecond ints,
  monotonic clock); copy that idiom.
- Every future created un-awaited is awaited later through `Future.wait` (shape at line 599).
- A test named "lagging cache" must assert the cache (T1-sync does; T1-barrier must not carry
  that name).

**Evidence line format** (research §3.2 step 5): `FLKE-PROBE {"forced":{"pre":20,"total":20},
"enqueueReadUs":{"max":…},"natural":{…}}`. The research verified that the default `dart test`
reporter shows `print` output from passing tests when output is redirected; the probe logs
`run9.log` and `run10.log` (line 4 of each) show the same. The macOS legs run plain `dart test`
(`native-verify.yml:740`), so no reporter flag is needed.

---

### `packages/mpv_kit/lib/src/player/player.dart` (service, request-response)

**Analog:** the same file. **Imports** (lines 8-19) need no change; `MpvException` is already
imported through `../core/errors.dart`:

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

**Modification target** (lines 1062-1128):

```dart
  Future<bool> removeById(int id) async {
    final first = _readLivePlaylistSnapshot();
    if (first == null) {
      // The live read failed benignly (an exotic property error): converge
      // the projection and report the miss without ever removing blindly.
      _reconcileFromLive();
      return false;
    }
    var index = _indexOfPlaylistId(first, id);
    var knownIds = _livePlaylistIds(first);
    if (index < 0) {
      // Unknown id (never existed, already gone, or another instance's):
      // benign — converge the projection and report false.
      _reconcileFromLive();
      return false;
    }
    // The snapshot can be stale the moment it is taken: verify the live
    // per-index id before sending the command.
    if (_tryReadPlaylistId(index) != id) {
      final fresh = _readLivePlaylistSnapshot();
      if (fresh == null) {
        _reconcileFromLive();
        return false;
      }
      index = _indexOfPlaylistId(fresh, id);
      knownIds = _livePlaylistIds(fresh);
      if (index < 0) {
        _reconcileFromLive();
        return false;
      }
    }
    final outcome = await _playlistRemoveIndex(index, id, knownIds);
    if (outcome.gone) return true;
    if (outcome.accepted) {
      // mpv accepted the removal but the result is not clean — [id] is
      // still in the list, or another known entry vanished in the same
      // dispatch hop (a concurrent rewrite landed between the final
      // verification and the command). Stop immediately — never loop — and
      // report the benign miss; the projection already converged inside
      // _playlistRemoveIndex.
      return false;
    }
    // The command failed benignly (an MpvException, or dispose raced the
    // in-flight command). One bounded retry from a fresh snapshot, only if
    // the id survived the race.
    if (_disposed || mpv.isDisposed) return false;
    final retrySnapshot = _readLivePlaylistSnapshot();
    if (retrySnapshot == null) {
      _reconcileFromLive();
      return false;
    }
    final retryIndex = _indexOfPlaylistId(retrySnapshot, id);
    if (retryIndex < 0) {
      // mpv removed the entry during the race: benign.
      _reconcileFromLive();
      return false;
    }
    if (_tryReadPlaylistId(retryIndex) != id) {
      _reconcileFromLive();
      return false;
    }
    return (await _playlistRemoveIndex(
      retryIndex,
      id,
      _livePlaylistIds(retrySnapshot),
    )).gone;
  }
```

Line map against RESEARCH.md §4 (H2 shape):

| Existing lines | Today | Under H2 (per research) |
|---|---|---|
| 1063-1069 | Synchronous first read; null means reconcile and `false` | Unchanged. Keeps the disposed-player `StateError` at the first mpv call |
| 1070-1077 | id lookup on `first`; unknown id means reconcile and `false` | Unchanged. Becomes the gate that decides whether the ordered read happens at all (ids are never reused) |
| 1078-1092 | Per-index re-check; mismatch means re-read and re-resolve | Replaced by: one `await mpv.getPropertyAsync('playlist')`, resolve index and `knownIds` from that snapshot, then `_tryReadPlaylistId(index)` in the same synchronous stretch as the enqueue; mismatch means reconcile and `false`, no retry |
| 1093 | `_playlistRemoveIndex(index, id, knownIds)` | Unchanged, called with index and `knownIds` from the ordered snapshot |
| 1094-1127 | Outcome handling and one bounded retry | Unchanged |

**Await-and-catch analog** — `_playlistRemoveIndex`, lines 1800-1828. This is the shape to copy
for the new awaited read: typed `on MpvException` (benign) and `on StateError` (dispose raced the
in-flight call), followed by the post-step verification:

```dart
  Future<({bool accepted, bool gone})> _playlistRemoveIndex(
    int index,
    int id,
    Set<int> knownIds,
  ) async {
    try {
      await mpv.commandAsync(['playlist-remove', index]).result;
    } on MpvException {
      // Benign: the index went stale (mpv rewrote the list first) or the
      // core rejected the command. Never escapes to user code.
      return (accepted: false, gone: false);
    } on StateError {
      // dispose raced the in-flight command: safe no-op.
      return (accepted: false, gone: false);
    }
    if (_disposed || mpv.isDisposed) return (accepted: true, gone: false);
    final after = _readLivePlaylistSnapshot();
    _reconcileFromLive();
    if (after == null) return (accepted: true, gone: false);
    if (after.any((e) => e.id == id)) return (accepted: true, gone: false);
    // Collateral detection: entries appearing is fine (a concurrent append
    // or expansion), but a non-target id disappearing means the list was
    // rewritten inside the hop — report the miss instead of a lying `true`.
    final afterIds = _livePlaylistIds(after);
    final collateral = knownIds.any(
      (sid) => sid != id && !afterIds.contains(sid),
    );
    return (accepted: true, gone: !collateral);
  }
```

**Parse analog** — `_readLivePlaylistSnapshot`, lines 1777-1790. The ordered read returns the
same node shape and should be parsed the same way:

```dart
  /// Reads and parses the live `playlist` node.
  ///
  /// Null when the read fails for a reason `tryGetProperty` does not
  /// suppress (only `propertyUnavailable`/`propertyNotFound` become null
  /// there). A disposed [Mpv] still throws [StateError] through unchanged —
  /// the documented lifecycle contract shared with every other command.
  List<MpvPlaylistEntry>? _readLivePlaylistSnapshot() {
    try {
      final raw = mpv.tryGetProperty('playlist');
      return _maps(raw).map(MpvPlaylistEntry.fromNode).toList();
    } on MpvException {
      return null;
    }
  }
```

The expression `_maps(v).map(MpvPlaylistEntry.fromNode).toList()` appears three times today
(lines 244, 1786, 1861). Extracting it into one private static helper is optional and
API-freeze-safe, but is not required by the research.

**Re-read helpers** (lines 1763-1775) — reuse unchanged:

```dart
  static int _indexOfPlaylistId(List<MpvPlaylistEntry> list, int id) =>
      list.indexWhere((e) => e.id == id);

  /// Reads `playlist/<index>/id`; null on any read failure (benign — only
  /// `propertyUnavailable`/`propertyNotFound` are suppressed by
  /// `tryGetProperty`, everything else must not escape here).
  int? _tryReadPlaylistId(int index) {
    try {
      return nodeInt(mpv.tryGetProperty('playlist/$index/id'));
    } on MpvException {
      return null;
    }
  }
```

**Invariant to preserve: every return path reconciles.** `_reconcileFromLive`, lines 1842-1869,
is called on every branch of `removeById` (1067, 1075, 1083, 1089, 1110, 1116, 1120) and inside
`_playlistRemoveIndex` (1817). It already guards a torn-down player, so it stays safe to call
after the new `await`:

```dart
  void _reconcileFromLive() {
    if (_disposed || mpv.isDisposed) return;
    void reread<T>(String name, MpvState<T> state, T Function(Object?) parse) {
      Object? raw;
      try {
        raw = mpv.tryGetProperty(name);
      } on Object {
        return;
      }
      try {
        state._set(parse(raw));
      } on Object {
        // Benign: the periodic observation delivers a good value later.
      }
    }
```

**What the awaited call does** — `packages/mpv_kit/lib/src/core/mpv.dart:518-538`:

```dart
  /// `mpv_get_property_async`。
  Future<Object?> getPropertyAsync(String name) {
    _ensureAlive();
    final id = _allocId();
    final c = Completer<Object?>();
    _pending[id] = c;
    using((a) {
      final rc = bindings.getPropertyAsync(
        handle,
        id,
        name.toNativeUtf8(allocator: a),
        MpvFormat.node,
      );
      if (rc < 0) {
        _pending.remove(id);
        c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
        c.completeError(_error(rc, 'get_property_async($name)'));
      }
    });
    return c.future;
  }
```

Three facts H2 depends on, all in `mpv.dart`:

1. Called on a disposed handle it throws `StateError` synchronously (`_ensureAlive`, 732-735).
   This is why the synchronous first read must stay first.
2. A reply error completes the future with `MpvException` (`_complete`, 881-893).
3. `Mpv.dispose()` destroys the core and then completes pending futures with
   `StateError('mpv handle disposed')` (289-292), so an in-flight read can only end as a value,
   an `MpvException` or a `StateError`.

The same file bounds its event drain (constants at 172-173, `_drain` at 756-778): a backlog of
200 occupier replies yields to the event loop in chunks but is not lost.

**H2 skeleton** (shape only; not in the codebase. Assembled from RESEARCH.md §Code Examples and
§4, attached to the existing private helpers; lines 1063-1077 above are retained verbatim in
front of it. The planner owns the final form):

```dart
    // Ordered snapshot: queued behind every async item this caller already
    // enqueued (client.h:127-129). A synchronous read is a lock request and
    // is served before the queue head (misc/dispatch.c:283-286).
    final Object? raw;
    try {
      raw = await mpv.getPropertyAsync('playlist');
    } on MpvException {
      _reconcileFromLive();
      return false;
    } on StateError {
      return false; // dispose raced the in-flight read
    }
    final ordered = _maps(raw).map(MpvPlaylistEntry.fromNode).toList();
    final index = _indexOfPlaylistId(ordered, id);
    final knownIds = _livePlaylistIds(ordered);
    if (index < 0) {
      _reconcileFromLive();
      return false;
    }
    // Synchronous stretch: the re-check and the enqueue share one turn.
    if (_tryReadPlaylistId(index) != id) {
      _reconcileFromLive();
      return false; // concurrent write enqueued during the await: benign miss
    }
    final outcome = await _playlistRemoveIndex(index, id, knownIds);
    // ... existing outcome handling and bounded retry (lines 1094-1127) unchanged
```

**Wording to replace** (four sites in this file, found with `git grep -i "dispatch hop"`):

| Lines | Current text | Why it changes |
|---|---|---|
| 1044-1052 (dartdoc) | "Honest removal limit: the pre-command re-check compresses the race to a single core dispatch hop, but mpv offers no way to close it. If a concurrent rewrite ... lands inside that hop ..." | Under H2 the snapshot read is ordered with the caller's earlier async writes; the residual window is writes enqueued during the await. Under H0 the sentence must state that it does not cover the app's own un-awaited writes |
| 1058-1061 (dartdoc) | "Asynchronous ordering contract: the underlying command resolves when mpv accepts it, but the returned Future completes only after the post-removal live verification" | **[if H2]** the method now also waits for one ordered property reply before the command |
| 1096-1101 (inline comment, "dispatch hop" on 1098) | "another known entry vanished in the same dispatch hop" | Keep accurate to whichever hop remains after the change |
| 1792-1799 (dartdoc of `_playlistRemoveIndex`, "dispatch hop" on 1796) | "vanished in the same dispatch hop — a collateral disappearance ..." | Same |

The dartdoc paragraph above the limit paragraph (lines 1037-1042, "Concurrent mpv changes ...
never throw: every mismatch reconciles from the fresh live snapshot and returns `false`") stays
true in every branch and needs no edit.

**Existing tests that must stay green when H2 lands [if H2]** — `removeById` is exercised only
from `playlist_test.dart`: lines 395-405 (middle entry), 407-414 (unknown ids), 416-451 (foreign
id), 453-457 (dispose), 461-506 (eof advance, the timing-sensitive one: `removeById(idC)` is
submitted un-awaited at line 486), 508-550 (redirect), 552-577 (autocreate).

**Coverage of the new `on StateError` branch [if H2]** — unverified suggestion for the planner:
calling `removeById(id)` and then `player.dispose()` in the same synchronous stretch should make
the in-flight ordered read complete with `StateError` (microtask-driven teardown stages run
before the next event-loop event delivers the reply). That would cover the branch with no sleep,
no retry and no new seam. I reasoned this from `player.dart:1356-1401` and `mpv.dart:257-302`
and did not run it; treat it as a hypothesis for the executor to confirm or drop.

---

### `packages/mpv_kit/README.md` (docs)

**Analog:** the same file. Two paragraphs carry the wording.

Lines 92-104:

```markdown
**Remove by id, not by index** — mpv has no id-taking remove, so
`removeById` resolves the id against the freshest live playlist, re-checks
`playlist/<index>/id` right before the command, and verifies + reconciles
afterwards. Concurrent mpv changes (eof advance, m3u redirect, autocreated
playlists, coalesced notifications) and stale or foreign ids never throw —
mismatches reconcile from the fresh snapshot and return `false`. Honest
limit: the re-check compresses the race to one core dispatch hop but
cannot close it — a rewrite landing inside that hop can still remove
whatever entry shifted into the index (mpv offers nothing better).
Collateral detection downgrades the result to `false` when any *other*
known entry vanished in the same hop, and the projection converges either
way — `true` means the id is gone afterwards and no other known entry
disappeared in that hop:
```

Lines 177-181:

```markdown
**Async ordering contract.** Command methods (`insertAt`, `add`, `move`,
`jump`, …) resolve when mpv *accepts* the command, not when the effect is
visible — observe `playlist` / `playlistEvents` for the actual state.
`removeById` is the exception: its future resolves only after the
post-removal live verification.
```

Edit rule: mirror whatever the `player.dart` dartdoc ends up saying. Under H2 the README gains
the fact that `removeById` now sees the caller's own earlier un-awaited `insertAt` / `add` calls;
under H0 it states that limit honestly. The phrase "one core dispatch hop" (line 98) must not
survive unchanged in either branch.

---

### `packages/mpv_kit/CHANGELOG.md` (docs)

**Analog:** the same file.

Top section, lines 1-8 (the terse style of the current release):

```markdown
## 0.1.9

- Dead-code sweep: removed `readTarGz` (tar.dart), `compare_pixel` (check_route_probe.py),
  and a redundant import (anime4k_smoke_test.dart) — zero behavior change, repo-wide
  reference-verified.
- License documentation corrected: core README now points to `NOTICE` (distributed
  builds are GPL-3.0-or-later; packages remain MIT).
- Internal defect hardening (see repository release notes for details).
```

The `removeById` entry, lines 29-41 (the "dispatch hop" sentence is on lines 36-40):

```markdown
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
```

Decision note for the planner: lines 29-41 are inside the `## 0.1.8` section, and that text is
in the tagged release (`git show v0.1.8:packages/mpv_kit/CHANGELOG.md`, line 28). Tag `v0.1.9`
also exists and `packages/mpv_kit/pubspec.yaml` is at `0.1.9`. Two defensible options: add a new
entry describing the hardening and leave the shipped 0.1.8 text as history, or amend the 0.1.8
sentence. Version bumps and changelog sections have so far been written in release-prep commits
(`chore(30): bump mpv_kit packages to 0.1.9 and update CHANGELOGs`), so adding a new section may
belong to a later phase. Surface this rather than assume.

---

### Evidence data drops (not source files)

**`evidence/local-100/`** — 100 lines of `run=<n> exit=<code>` from the loop in RESEARCH.md §5.2.
Collect only after the fix is in (the research measured roughly 5% failure before it). An
earlier phase logged local runs the same way, one `key=value` row per run including the failed
ones (`.planning/milestones/v0.1.8-phases/24-lcyc/evidence/rtx-runs.txt`, on disk but not
git-tracked; rows such as `run=<name> attempt=1 start=<utc> end=<utc> exit=1 log=<file>`).

**`evidence/ci/`** — excerpts of the two macOS job logs with the `FLKE-PROBE` line, plus run id,
job id and attempt. Tracked format precedent,
`.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/evidence/ci-runs.txt`.
Lines 29-30 are a ledger row followed by the quoted evidence line (the 40-character sha is
replaced by a placeholder here):

```text
ver03-negative run=40984192997 sha=<sha> line=REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=d3d11 exit=1
ver03-negative run=40984192997 sha=<sha> line=HWDEC-REQUIRE {"schema":"hwdec-require-1","required":"d3d11va",...}
```

Line 5 of the same file shows how a non-first-attempt run is recorded honestly rather than
hidden: a `rerun sha=... workflow=... run=... attempt=2 reason=infra (...)` row. For this phase
an attempt above 1 is a failed acceptance criterion (FLKE-05), so it must be recorded as such.

RESEARCH.md §5.1 cites Phase 24's `ci-runs.txt`; that file
(`.planning/milestones/v0.1.8-phases/24-lcyc/evidence/ci-runs.txt`) is on disk but not
git-tracked, so the tracked ledger above is the analog to copy from.

## Shared Patterns

### Real-libmpv test scaffold
**Source:** `packages/mpv_kit/test/playlist_test.dart:1-118`
**Apply to:** every new test in the file
Header comment, `@TestOn('vm')`, `library;`, temp WAV fixtures in `setUpAll`, `_newIdlePlayer()`
with `addTearDown(player.dispose)`, `_until` with a 10 s bound, `(real libmpv)` group suffix.
The file fails loudly when libmpv is missing (no silent skip), unlike `player_test.dart:51-58`.

### Typed, narrow error handling
**Source:** `packages/mpv_kit/lib/src/player/player.dart:1800-1828`; `packages/mpv_kit/lib/src/core/errors.dart:5-25`
**Apply to:** `player.dart` **[if H2]**
Catch exactly `on MpvException` (libmpv returned a negative code; `.error` is the `MpvError`)
and `on StateError` (dispose). Both are benign in `removeById`. No bare `catch`.

### API freeze
**Source:** `packages/mpv_kit/test/api_freeze_test.dart:27-37, 184-205`
**Apply to:** `player.dart`
Only private (`_`-prefixed) members may be added. The file is excluded from static analysis
(`analysis_options.yaml`, `analyzer.exclude`) but runs under `dart test`.

### Lint and analyzer set
**Source:** `packages/mpv_kit/analysis_options.yaml`
**Apply to:** both Dart files
`package:lints/recommended.yaml` plus `prefer_final_locals`, `prefer_single_quotes`,
`unawaited_futures`, `cancel_subscriptions`, `close_sinks`, `always_declare_return_types`;
analyzer `strict-casts`, `strict-inference`, `strict-raw-types`. No new `dart_test.yaml` tag is
needed; the new tests run in the default set on all six legs.

### Comment and doc conventions
**Source:** `packages/mpv_kit/lib/src/player/player.dart` (public member docs in English,
rationale comments cite the native source by file and line)
**Apply to:** `player.dart`, the rewritten test, README
Cite mpv by file and line (`misc/dispatch.c:283-286`, `client.h:127-129`), as lines 1733-1736
already do for `player/command.c`. Comments explain why with evidence. 80-column target,
`dart format` output, trailing commas.

### No time-based convergence
**Source:** `packages/mpv_kit/test/playlist_test.dart:13-24, 599`
**Apply to:** all new tests
Convergence is `_until` (stream-driven), a reply barrier (`Future.wait`) or a synchronous
command. Diagnostic timing is logged, never asserted.

## Reference-only sources (untracked, not analogs)

These are research data drops under
`.planning/phases/31-flke-playlist/evidence/probe-2026-12-04/`. They are not in git and are not
lint-checked by this package. Use them for the mechanics of each probe only; never name them as
a pattern source in a plan, and port them through the hazards table above.

| Probe letter | File and lines | What it shows |
|---|---|---|
| H (T1-sync) | `probe_test.dart:193-218` | Three synchronous `mpv.command` writes, cache length 1, then `removeById` |
| X (T1-barrier) | `probe9_test.dart:63-90` | Un-awaited burst, `Future.wait(burst)`, then `removeById` |
| Q1 (P1) | `probe5_test.dart:82-125` | 200 occupier reads, burst, synchronous reads, index removal |
| Q3 (T4 shape) | `probe5_test.dart:127-147` | Occupier + burst + the real `removeById` |
| H2 simulation | `probe4_test.dart:88-111, 158-186` | `_hardenedRemoveById`: ordered read, synchronous re-check, remove |

The same logs give a cost estimate for the new group: probe X (200 fresh seeded players)
finished in about 2 s and probe Y (400) in about 5 s (`run9.log`, `run10.log`), so roughly 10 ms
per seeded lifecycle. The as-is file takes about 10 s of test time for 25 tests
(`local-runs/01-playlist_test-run1.log`, line 29).

## No Analog Found

| File / part | Role | Data flow | Reason | Fallback |
|---|---|---|---|---|
| `player.dart`: an awaited `getPropertyAsync` in production **[if H2]** | service | request-response | `getPropertyAsync` has no call site in `packages/*/lib` other than its definition (`mpv.dart:519`) and binding (`bindings.dart:650`). No read-then-command sequence orders its read today | The H2 skeleton above (from RESEARCH.md §Code Examples, simulated 400/400) plus the `_playlistRemoveIndex` catch shape |
| `playlist_test.dart`: live-list reader and `Stopwatch` timing in a test | test | event-driven | No `*_test.dart` file under `packages/mpv_kit/test` uses `Stopwatch` or reads the raw `playlist` node | `player.dart:193-207` for the clock; `player.dart:241-245` for the parse |
| `playlist_test.dart`: occupier probe (`getPropertyAsync('demuxer-lavf-list')` x N holding the core thread) | test | event-driven | New technique. The property appears in tracked source only in the generated catalog (`catalog.dart:632-636`); availability on Linux and macOS is unverified (research A4) | Research probe Q1; the probe itself is the cross-platform check |
| `evidence/local-100/` | data drop | batch | New directory; no 100-run ledger exists yet for this file | RESEARCH.md §5.2 loop; row style from the Phase 24 `rtx-runs.txt` ledger |

## Decisions the planner must surface (not settled here)

| # | Decision | Pattern consequence |
|---|---|---|
| D1 | T1-sync replaces the original test, T1-barrier kept as regression | Two tests in the copy-from map; both keep lines 581-587 and 602-610 |
| D2 | Occupier = 200 x `demuxer-lavf-list`, K = 20, hard assert + evidence line | P1 as mapped; keep the count at or below 500 (client ring is 1000 slots) |
| D3 | H2 or H0 | Everything marked **[if H2]**; dartdoc and README wording changes either way; under H0 record the measured 5%-17% residual risk |
| D4 | Evidence format = default-reporter log line, no workflow change | Print pattern from `open_probe.dart` / `backend_soak_test.dart`; ledger row from the tracked `ci-runs.txt` |
| D5 | New tests inside `playlist_test.dart` | Insert after line 612 |
| D6 | 100 local runs cover the whole file | Loop unchanged from research |
| extra | CHANGELOG: new section or amend the shipped 0.1.8 text | See the decision note under CHANGELOG |

Open items the executor will meet (research assumptions, none verifiable by reading): occupier
margin on hosted macOS and Linux runners (A2, A3), `demuxer-lavf-list` availability there (A4),
and the latency cost of the extra round trip (A5).

## Metadata

**Analog search scope:** `packages/mpv_kit/test` (19 test files plus `fixtures/`, grepped),
`packages/mpv_kit/lib/src` (all call sites of `commandAsync` / `getPropertyAsync` /
`getProperty` / `tryGetProperty`), `packages/*/lib`, `packages/mpv_kit/README.md`,
`packages/mpv_kit/CHANGELOG.md`, `docs/`, `example/integration_test`,
`.github/workflows/native-verify.yml`, `.github/workflows/release.yml`,
`.planning/milestones/*/evidence`, resolved `lints-6.1.0` rule files.
**Files read in full:** 6 (`playlist_test.dart`, `player.dart`, `mpv.dart`, `errors.dart`,
`api_freeze_test.dart`, `fixtures/open_probe.dart`). **Targeted ranges:** 12 files.
**Repo-wide `git grep`:** "dispatch hop", "dispatch.*fifo", `removeById`, `demuxer-lavf-list`,
`getPropertyAsync`.
**Tracked-source gate:** every path named as an analog was confirmed with `git ls-files`
(non-empty output). The only untracked paths in this document are in the "Reference-only
sources" section and the two Phase 24 files in the data-drop section, all labelled as such.
**Commands not run:** `dart analyze`, `dart test`, any state-changing git command.
**Pattern extraction date:** 2026-12-04
