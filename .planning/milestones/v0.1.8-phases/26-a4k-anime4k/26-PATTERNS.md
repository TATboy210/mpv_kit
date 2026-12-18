# Phase 26: A4K Anime4K - Pattern Map

**Mapped:** 2026-12-01
**Files analyzed:** 23 (10 new + 13 modified; NOTICE belongs to Phase 28)
**Analogs found:** 23 / 23 (15 exact, 6 role-match, 2 partial). Seven cross-cutting concerns have no in-repo analog (Section 6).

All line numbers verified against the working tree (`feat/mpv-master-upgrade`,
HEAD `639bfa4`) unless marked **HEAD**. Vendored mpv docs and source are the
0.42.0 release tree (`native/mpv/`), treated as authoritative. Every analog
path named here passed `git ls-files` (see Metadata).

---

## 0. Read First - Verified Facts That Differ From the Brief or the Research

These were checked against source, not inferred. Each one changes a plan
decision, so they come before the pattern assignments.

### 0.1 Tracked-source audit of `example/` (the critical audit)

| Claim in brief | Verified reality |
|---|---|
| `example/lib/resize_lab.dart` is untracked (`??`) | **Wrong - it is tracked and clean.** Committed in `3103e93` and `bde8d9d`; index entry `c2dd34a`; absent from `git status`. |
| `example/lib/debug_*.dart` untracked, 10 files | **Confirmed.** 10 files, plus 2 untracked tests `example/test/debug_api_smoke_test.dart`, `example/test/debug_panel_test.dart`. No tracked file references `debug_` (`git grep` at HEAD is empty). |
| `main.dart` has ~148 uncommitted lines | **Understated and mis-described.** Raw diff is **368+/324-**. HEAD stores the file with **CRLF on all 324 lines**; the working copy is LF (`core.autocrlf=false`). Real content delta: **145+/101-** (CR-insensitive), **65+/21-** (whitespace-insensitive). |

`git ls-files example/lib` returns exactly three files: `hud.dart`,
`main.dart`, `resize_lab.dart`.

**What `main.dart`'s uncommitted delta actually is (three layers stacked):**
1. Whole-file CRLF -> LF conversion (the reason raw numstat shows every line).
2. Whole-file `dart format` pass (re-indentation; most of the 65/21).
3. The real change: `import 'debug_panel.dart'` (worktree `:17`), a
   `bool debugOpen` field (`:75`), an F10 `SingleActivator` (`:204-205`),
   `if (debugOpen) DebugPanel(...)` in the `Stack` (`:243-248`), and
   `_Controls.onToggleDebug` (`:259`, `:273`, `:281`, `:312`) plus an
   `Icons.bug_report` button with tooltip `'API 调试面板 (F10)'`.

**Consequence for A4K-05:** at HEAD the example builds without any
`debug_*.dart` file. The working tree does not - `main.dart` imports the
untracked `debug_panel.dart`, which pulls in the other nine. `DebugPanel` and
every `debug_*section*.dart` file are an **uncommitted work-in-progress that
exists only on this machine**. An A4K panel must not attach to them.

**Second hazard:** `example/pubspec.yaml` is also dirty (` M`): uncommitted
bump of `sdk: ^3.10.0 -> ^3.14.0`, `mpv_kit_video: ^0.1.3 -> ^0.1.6`,
`nativeapi: ^0.6.0 -> ^0.6.2`. HEAD's pubspec pins the example to a package
version three releases older than the workspace packages (0.1.7).

**Third hazard (affects this file):** the working-tree `.gitignore:9` adds a
whole-directory `.planning/` rule (HEAD only ignored `.planning/tmp/`, its
line 12). As a result **no Phase 25 or Phase 26 planning file is tracked**,
including `25-PATTERNS.md`, `25-VERIFICATION.md` and
`.planning/phases/24-lcyc/evidence/sc5-shader-cache.md` (on disk, 3769 bytes,
not in the index). Only `.planning` files tracked before that rule stay tracked.

### 0.2 mpv option names: two of the five asked about do not exist

| Name in brief / CONTEXT | Status in vendored 0.42.0 | Correct form |
|---|---|---|
| `glsl-shaders` | Exists. `options.rst:6629` | Set / overwrite |
| `glsl-shaders-append` | Exists (implied). Named at `input.rst:483`, `options.rst:6920` | `change-list glsl-shaders append <v>` |
| `glsl-shaders-clear` | **Does not exist.** Not in `options.rst`, not in the type's action table | `glsl-shaders-clr` / `change-list glsl-shaders clr ""` |
| `glsl-shader-bind` | **Does not exist anywhere in `DOCS/man/`.** | n/a - `//!BIND` is shader-file metadata, not an option |
| `gpu-shader-cache-dir` | Exists. `options.rst:8251` | String |

`native/mpv/options/m_option.c:1656-1666` is the complete action list for the
type `glsl-shaders` uses: `add, append, clr, del, pre, set, toggle, remove`.
`command.c:6196-6200` rejects any other action name ("Unknown action") and
fails the command, so a `clr`-misspelled-as-`clear` call fails loudly rather
than clearing. `PITFALLS.md:160` carries the same `glsl-shaders-clear` error.

### 0.3 The list trap is not a comma trap, and per-file append does not avoid it

- `glsl-shaders` is declared `OPT_PATHLIST` (`video/out/gpu/video.c:554`).
- `OPT_PATHLIST` reuses the string-list type but overrides the separator
  (`m_option.h:678-680`): **`;` on Windows, `:` elsewhere**
  (`m_option.c:47-53`). It is never comma-separated. `PITFALLS.md:151`,
  REQUIREMENTS A4K-02 and ROADMAP SC2 all say "comma".
- `change-list` parses its value as the string `"<name>-<op>"`
  (`command.c:6209-6210`), i.e. through that same separator. So
  `change-list glsl-shaders append <path>` **splits `<path>` too**. One append
  per file protects against nothing that a single set does not; a path holding
  `;` (Windows) or `:` (Unix) breaks it identically.
- The only separator-free route is the **node array**. `str_list_set`
  (`m_option.c:1586-1603`) requires `MPV_FORMAT_NODE_ARRAY` of strings and
  replaces the list wholesale; `str_list_get` (`:1605-1618`) returns one. Dart
  `writeNode` maps `List<Object?>` to a node array (`core/node.dart:96-97`),
  and `Mpv.setProperty` already sends `MPV_FORMAT_NODE` (`core/mpv.dart:399-412`).

So the thing the doctrine actually wants (atomic whole-chain replace, safe on
spaced paths, clear-before-switch) is satisfied by **one**
`setProperty('glsl-shaders', List<String>)`, not by clear-then-N-appends.

### 0.4 `config=no` and path rules (authoritative)

`Mpv.create` sets `'config': 'no'` (`core/mpv.dart:112`). In
`options/path.c:112-118`:

```c
const char *force_configdir = getenv("MPV_HOME");
if (opts->force_configdir && opts->force_configdir[0])
    force_configdir = opts->force_configdir;
if (!opts->load_config)
    force_configdir = "";            // clobbers MPV_HOME and --config-dir too
global->configdir = mp_get_user_path(global, global, force_configdir);
```

Both renderers pass every shader entry through `mp_get_user_path`
(`gpu/video.c:601`, `vo_gpu_next.c:2757`), so `~~/` becomes a CWD-relative
path here. Absolute forward-slash paths only. `video_controller.dart:362-364`
records the same rule for `gpu-shader-cache-dir` (mpv's `mp_mkdirp` splits on
`/` only).

### 0.5 The sha256 machinery is not reusable from `mpv_kit_video`

STACK.md:29 says reuse `sha256Hex`/`MANIFEST.txt` from `bundle.dart` with no
new dependency. `mpv_kit_libs` exports only `bundleTag`
(`lib/mpv_kit_libs.dart:8`); `bundle.dart` is hook-internal, and `crypto` is a
dependency of `mpv_kit_libs` only (`pubspec.yaml:17`). `mpv_kit_video`'s
dependencies are `flutter`, `mpv_kit`, `mpv_kit_libs` (`pubspec.yaml:17-23`).
The manifest **format** is copyable; the **function** must be re-created, and
either `crypto` is added to `mpv_kit_video` or SHA-256 is obtained another way.
Planner decision.

### 0.6 Package boundary fixes where the code can live

- `mpv_kit` is **pure Dart** (`pubspec.yaml:15-17`: `ffi`, `meta`). No Flutter,
  so no `rootBundle`.
- `mpv_kit_video` depends on `mpv_kit` and on Flutter; it already imports
  `package:flutter/services.dart` (`video_controller.dart:9`).
- `MpvVideoController.reason` - the only source of renderer identity - lives in
  `mpv_kit_video`.

Therefore: asset loading, copy-to-cache and backend gating can only live in
`mpv_kit_video`. `Player` (in `mpv_kit`) can own the mode -> chain table and the
`glsl-shaders` write, taking absolute paths as input.

### 0.7 Verification limits of this mapping

- **Network is blocked** (`curl` exit 7 to `github.com` and
  `raw.githubusercontent.com`), and no Anime4K copy exists on disk. Section 4's
  secondary-mode chains are therefore derived, not read from upstream. They are
  marked as such and must be confirmed at vendoring time.
- The code-review-graph MCP tools named in `CLAUDE.md` were not available to
  this agent; all findings come from direct reads of tracked source.

---

## 1. File Classification

| # | New / Modified File | Req | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|---|---|
| 1 | `packages/mpv_kit_video/assets/anime4k/*.glsl` (new, 14 or 36) | A4K-01 | asset | file-I/O | `packages/mpv_kit_video/third_party/volk/` (vendored third-party files) | partial |
| 2 | `packages/mpv_kit_video/assets/anime4k/LICENSE` + `MANIFEST.txt` (new) | A4K-01 | asset (legal) | file-I/O | `mpv_kit_libs/lib/src/bundle.dart:36-49` (format only) + `third_party/README.md:6-9` | partial |
| 3 | `packages/mpv_kit_video/pubspec.yaml` (modified: `flutter: assets:`) | A4K-01 | config | - | `example/pubspec.yaml:76-79` (only `assets:` in repo) | role-match |
| 4 | `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart` (new; name at planner's discretion) | A4K-01 | service | file-I/O | `video_controller.dart:325-370` `defaultShaderCacheDir` | role-match |
| 5 | `packages/mpv_kit_video/third_party/README.md` (modified: provenance row) | A4K-01 | docs | - | its own table `:6-9` | exact |
| 6 | `packages/mpv_kit/lib/src/player/anime4k.dart` (new: enums + chain table) | A4K-02 | model | transform | `models.dart:735-746` `MpvLoopMode` + `player.dart:328-346` pure static fn | role-match |
| 7 | `packages/mpv_kit/lib/src/player/player.dart` (modified: setters + state) | A4K-02/03 | service | request-response | its own Video setter group `:1234-1253`, `_bind` `:1394-1433` | exact |
| 8 | `packages/mpv_kit/lib/mpv_kit.dart` (modified: export) | A4K-02 | config (barrel) | - | own export list `:13-29` | exact |
| 9 | `packages/mpv_kit_video/lib/src/anime4k/…gating…` (new, or inside #4) | A4K-02 | service | request-response | `video_controller.dart:226-242` backend-gated property write | exact |
| 10 | `packages/mpv_kit_video/lib/mpv_kit_video.dart` (modified: export) | A4K-02 | config (barrel) | - | own list `:10-13` | exact |
| 11 | `packages/mpv_kit/test/anime4k_test.dart` (new: chain table, headless read-back) | A4K-02 | test | request-response | `api_surface_test.dart:108-140` read-back + `player_test.dart:51-66` harness | role-match |
| 12 | `packages/mpv_kit/test/api_freeze_test.dart` (modified: baseline append) | A4K-02/05 | test (freeze gate) | - | `_seams` `:28-37`, `_baseline` `:40-180`, assertion `:182-204` | exact |
| 13 | `packages/mpv_kit_video/test/anime4k_test.dart` (new: store, gating) | A4K-01/02 | test | file-I/O | `video_controller_test.dart:6-32` injected `os`/`environment` | role-match |
| 14 | `example/integration_test/anime4k_matrix_test.dart` (new) | A4K-04 | test (integration) | request-response | `d3d11_backend_test.dart:220-302` + `backend_soak_test.dart:233-237` | role-match |
| 15 | `example/integration_test/hwdec_zero_copy_test.dart` (modified or new sibling) | A4K-04 | test (integration) | request-response | itself `:620-666` | exact |
| 16 | `.github/workflows/native-verify.yml` (modified: matrix legs) | A4K-04 | config (CI) | - | own legs `:412-451` | exact |
| 17 | `example/lib/anime4k_panel.dart` (NEW tracked file - recommended) | A4K-05 | component | request-response | `example/lib/hud.dart:199-297` `DebugHud` | exact |
| 18 | `example/lib/hud.dart` (modified: optional status line) | A4K-05 | component | request-response | own render group `:109-116` | exact |
| 19 | `example/lib/main.dart` (modified: import + mount + key) | A4K-05 | component (host) | - | HEAD `:187-190`, `:211-229` | exact - HAZARD, see 0.1 |
| 20 | `example/test/anime4k_panel_test.dart` (new) | A4K-05 | test (widget) | - | `example/test/hud_test.dart:9-67` | exact |
| 21 | `packages/mpv_kit/CHANGELOG.md` (modified) | all | docs | - | own `## 0.1.8` entry `:1-14` | exact |
| 22 | `packages/mpv_kit_video/CHANGELOG.md` (modified) | all | docs | - | own `## 0.1.7` entry `:1-16` | exact |
| 23 | `packages/mpv_kit_video/README.md` (modified) | A4K-02 | docs | - | own `## Renderers and fallback` `:47`, `## License` `:153-156` | exact |
| 24 | `NOTICE` - Phase 28 (LEGAL-01), not this phase | LEGAL-01 | docs | - | own bullet list `:3-` | role-match |

**New (10):** #1, #2, #4, #6, #9, #11, #13, #14, #17, #20.
**Modified (13):** #3, #5, #7, #8, #10, #12, #15, #16, #18, #19, #21, #22, #23.
#24 is listed only to place it outside this phase.

---

## 2. Pattern Assignments

### #7 `packages/mpv_kit/lib/src/player/player.dart` (service, request-response)

1878 lines; the self-extension precedent. Where a new setter group goes and the
four internal patterns it must reuse.

**Imports** (`:8-19`) - unchanged, nothing new needed for a chain-table setter:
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

**Where setters live** - the `// --- Video ---` group (`:1234-1253`). An
Anime4K group sits after it with the same one-line-dartdoc, one-line-body shape:
```dart
// --- Video -------------------------------------------------------------

/// Sets an image adjustment to [value] in -100..100.
void setVideoAdjustment(MpvVideoAdjustment adjustment, int value) =>
    mpv.setProperty(adjustment.property, value.clamp(-100, 100));
…
/// Deinterlacing (`deinterlace`): true forces it on, false off.
void setDeinterlace(bool enable) => mpv.setProperty('deinterlace', enable);

/// Hardware decoding mode, e.g. `auto-safe`, `vulkan`, `no`. Takes effect
/// for the next decoder (mpv reinitialises the current one).
void setHardwareDecoding(String mode) => mpv.setPropertyString('hwdec', mode);
```

**Proposed write, built only from verified APIs** (decision-support, not a
ruling). `Mpv.setProperty` (`core/mpv.dart:399-412`) sends `MPV_FORMAT_NODE`
through `writeNode`; a `List<String>` becomes the node array `str_list_set`
requires:
```dart
// whole-chain replace, separator-free, atomic in the core
mpv.setProperty('glsl-shaders', chain);            // List<String>, absolute, '/'
// clear
mpv.setProperty('glsl-shaders', const <String>[]);
// read-back (List<Object?> of String)
final active = mpv.tryGetProperty('glsl-shaders');
```
Do not route this through `MpvOptions.glslShaders`: the generated constant is
`MpvOption<String>` (`generated/options.dart:2442-2447`, doc says "mpv type:
String list"), so it forces the string form and its separator. The same applies
to a raw `Player(options: {'glsl-shaders': …})`, which goes through
`mpv_set_option_string` before init (`:110-155`).

**Derived-state pattern** - `decodeWarning` is the in-repo precedent for
"silent degradation made observable" (`:694-699`), and the typed Anime4K
status should copy it:
```dart
/// 静默软解告警：>1080p 的视频却没走硬件解码时给出一条人话说明，
/// 否则 null。… 这条状态把它变成可观察的。
final decodeWarning = MpvState<String?>._(null);
```
It is **not** bound with `_bind`; it is registered by hand so dispose and
`ShutdownEvent` reach it (`:282-287`):
```dart
// `position`（自定义节流解析）与 `decodeWarning`（派生状态）不走
// `_bind`，但同样必须在 dispose/ShutdownEvent 时被关闭/重置——
// 未登记的状态流永远收不到 `done`，是确认的生命周期缺陷。
_states
  ..add(position)
  ..add(decodeWarning);
```
Recalculation is a plain method off two source streams (`:280-281`,
`:1448-1469`):
```dart
_subs.add(videoParams.stream.listen((_) => _updateDecodeWarning()));
_subs.add(hwdecCurrent.stream.listen((_) => _updateDecodeWarning()));
```

**`_bind`** (`:1394-1433`) - if the mpv-side `glsl-shaders` list is observed
(to notice writes made through the raw API), it goes through `_bind` so the
state lands in `_states`, in `_resync` (queue-overflow re-read) and has parse
errors routed to `_reportObservationFailure` (`:1437-1446`) instead of into the
drain. Lazy observation copies `audioDevices` (`:720-734`) including the
post-dispose close branch.

**Benign-failure swallow** (`_autoTuneDemuxer`, `:378-384`) - `setProperty`
throws after dispose (`_ensureAlive`), so apply-in-listener code follows this:
```dart
try {
  mpv.setProperty('demuxer-max-bytes', budget.fwd);
  mpv.setProperty('demuxer-max-back-bytes', budget.back);
  _lastAppliedBudget = budget;
} on Object {
  // 调参失败(如 dispose 竞态)只跳过;下一次事件再试。
}
```

**Log stream** for SC1's "load success verified from the mpv log":
`setLogLevel(String level)` (`:1304`, `mpv.requestLogMessages`) and
`Stream<LogMessageEvent> get logs` (`:767`). Levels documented at `:1302-1303`.

**Playlist method group** (`:917-1150`; `insertNext` `:949`) - the phase-25
self-extension. Its excerpts are in `25-PATTERNS.md` and are not repeated here.

### #11 `packages/mpv_kit/test/anime4k_test.dart` (test, request-response)

**Headless read-back precedent** - `api_surface_test.dart` is real-libmpv
coverage of setters by reading the property back (`:108-140`):
```dart
Object? prop(String name) => player.mpv.getProperty(name);

test('transport, A-B loop and frame stepping', () async {
  final loaded = player.mpv.events
      .firstWhere((e) => e is FileLoadedEvent)
      .timeout(_timeout);
  await player.open(_lavfi, play: false);
  await loaded;
  player.play();
  expect(prop('pause'), isFalse);
```
`gl_video_conf` (which owns `glsl-shaders`) is embedded in the global options
(`options/options.c:82`, `:950`), so writing the property should succeed under
`vo: 'null'` even though no renderer reads it. That makes chain composition,
atomic replace and clear testable without a GPU. **Inference, not yet run** -
confirm with a one-line probe before relying on it.

**Harness** (`player_test.dart`): `_lavfi` `:13`, `_until` `:15-17`,
`_libmpvMissing` `:51-58`, lifecycle `:63-66`, skip guard `:567` / `:637`:
```dart
setUpAll(() => tmp = Directory.systemTemp.createTempSync('mpv_kit_test'));
tearDownAll(() => tmp.deleteSync(recursive: true));
setUp(() => player = Player(options: const {'vo': 'null', 'ao': 'null'}));
tearDown(() => player.dispose());
```
```dart
}, skip: _libmpvMissing ? 'libmpv not available' : null);
```

### #12 `packages/mpv_kit/test/api_freeze_test.dart` (freeze gate)

It reflects only two types, `Mpv` and `Player`. New public `Player` members
are **appended** to `_baseline[Player]`; new `*ForTesting` seams go in
`_seams[Player]` (`:28-37`):
```dart
const _seams = <Type, Set<String>>{
  Mpv: {'nativeEntriesForTesting', 'ignoredOptionsForTesting'},
  Player: {
    'stateStreamsForTesting',
    'demuxerQueueBudgetForTesting',
    'decoderThreadsForTesting',
    'applyPlaylistMoveForTesting',
    'diffPlaylistSnapshotsForTesting',
  },
};
```
```dart
expect(
  members.where((name) => name.endsWith('ForTesting')).toSet(),
  seam,
  reason: '$type must expose exactly the documented test seam(s). …',
);
expect(
  members.difference(seam),
  _baseline[type]!,
  reason: '$type public API drifted from the pre-phase baseline. …',
);
```
A `*ForTesting` member that is not listed in `_seams` fails the first
expectation. **New types** (enums, status classes) are not seen by this test at
all; for them the freeze obligation is only "exported from the barrel".

A second freeze test sits in `mpv_kit_video` and forbids new backend enum
values (`video_controller_test.dart:34-41`):
```dart
test('MpvVideoBackend stays {vulkan, software} (API freeze)', () {
  // Public API freeze (ADR 0004): new GPU APIs are reported through
  // `vulkan` plus the reason string, never through new enum values.
  expect(
    MpvVideoBackend.values.map((b) => b.name).toList(),
    ['vulkan', 'software'],
  );
});
```

### #6 `packages/mpv_kit/lib/src/player/anime4k.dart` (model, transform)

**Enum precedent** (`models.dart:735-746`) - dartdoc per value, Chinese summary
first line:
```dart
/// 循环方式：`loop-file` / `loop-playlist` 的组合（对应 media_kit 的
/// `PlaylistMode.single` / `loop` / `none`）。
enum MpvLoopMode {
  /// Play the playlist once.
  none,

  /// Repeat the current file (`loop-file=inf`).
  file,

  /// Repeat the whole playlist (`loop-playlist=inf`).
  playlist,
}
```

**Pure static table-function precedent** (`player.dart:328-346`) - the formula
is pinned by a `@visibleForTesting` seam so the unit test fixes the semantics:
```dart
@visibleForTesting
static ({int fwd, int back})? demuxerQueueBudgetForTesting(int w, int h) {
  if (w <= 0 || h <= 0) return null;
  …
  return (fwd: fwd, back: back);
}
```
The mode -> chain map should be a `const` table in this shape (STACK.md:232),
so the headless read-back test can assert every row against mpv.

**Model for the auto tier** - `MpvVideoParams` already carries what a
resolution rule needs (`models.dart:445-476`): `int? width` (`:471`),
`int? height` (`:474`), `String? pixelFormat` (`:476`), plus `primaries` and
`gamma` (the SDR-only advisory of A4K-6 reads these). It is already bound at
`player.dart:261-265`.

### A4K-03 auto tier inside #7 - the exact analog

`_autoTuneDemuxer` (`player.dart:302-385`) is a 1:1 template for "automatic,
independently revertible, user override wins":
- subscribed to `videoParams` once (`:186`);
- pure pinned function (`:328-346`);
- `_lastAppliedBudget` baseline (`:349`) and a constructor flag `_demuxerAutoTune`
  (`:352`, from `Player({autoTuneDemuxer = true})` `:113`);
- **user-override detection** reads the live property and disables automation
  permanently when the value is neither the pack default nor our last write
  (`:362-377`):
```dart
// 用户覆盖检测:当前值既不是 pack 默认(400MiB/100MiB)也不是我们上
// 次设的值,即用户动过 —— 永久停用自适应。
const packFwd = 400 << 20, packBack = 100 << 20;
final curFwd = mpv.tryGetProperty('demuxer-max-bytes');
final curBack = mpv.tryGetProperty('demuxer-max-back-bytes');
final last = _lastAppliedBudget;
final ours =
    (curFwd is int) &&
    (curFwd == packFwd || (last != null && curFwd == last.fwd));
…
if (!ours || !oursBack) {
  _demuxerAutoTune = false;
  return;
}
```
For Anime4K the same test is a node-array comparison of
`tryGetProperty('glsl-shaders')` against the list this code last wrote.

D-01 (`autoTier: false` by default) maps onto the `Player(...)` named parameter
this precedent already uses. D-02 (manual default Fast) is an enum default.

### #9 renderer gating in `packages/mpv_kit_video` (service, request-response)

**The read point, exactly.** `backend_api.dart` is 21 lines and internal - not
exported by the barrel; in-package code imports it as
`import 'backend_api.dart';` (`video_controller.dart:12`), tests as
`package:mpv_kit_video/src/backend_api.dart`:
```dart
/// API tokens that ADR 0004 allows at the start of a reason string.
const _knownApis = {'d3d11', 'opengl', 'vulkan', 'software'};

/// First token of [reason] when it is a known API name, else [fallback].
///
/// The reason grammar is `api (renderer) on device[; trail ...]`, so the API
/// is everything before the first space. Empty or unrecognised reasons (a
/// plugin that predates ADR 0004, a garbage string) fall back to [fallback]
/// — the frozen enum's name — instead of printing a made-up API.
String backendApiName(String reason, String fallback) {
  final api = reason.split(' ').first;
  return _knownApis.contains(api) ? api : fallback;
}
```

**Grammar, verbatim from the field's dartdoc** (`video_controller.dart:381-387`):
```dart
/// Backend description in the ADR 0004 grammar:
/// `head *( "; " trail )`, where the head is `api (renderer) on device`
/// and every trail is `api/renderer unavailable: why` for a candidate that
/// was tried before the winner. The first token is the real graphics API,
/// for example `vulkan (gpu-next) on <device>` or
/// `software (sw) on cpu; vulkan/gpu-next unavailable: <why>`.
final String reason;
```
`reason.split(' ')` therefore yields `[api, '(renderer)', 'on', …device…]` for
the head. The second token names the active renderer - `(gpu-next)`, `(gpu)`,
`(sw)` - which is what the three-backend matrix must assert per leg. The device
name follows `on` and is the only in-repo source for a GPU heuristic (D-xx
discretion "设备名启发").

**Typed software check** - two independent signals; use both:
```dart
enum MpvVideoBackend { vulkan, software }          // video_controller.dart:20
final MpvVideoBackend backend;                      // :379
```
`backend == MpvVideoBackend.software` is the frozen-enum fact; `api == 'software'`
is the reason-string fact. A mismatch is a protocol break, not a reason to
guess (STAB-04, `:194-214`).

**Backend-gated property write - the direct analog** (`:226-242`), including
the `idle` guard that avoids paying a reinit on a loaded file:
```dart
// The enum reports d3d11/opengl as `vulkan`; print the real API.
final api = backendApiName(controller.reason, controller.backend.name);
debugPrint('mpv_kit_video: $api (${controller.reason})');
…
if (api == 'd3d11' &&
    player.idle.value &&
    player.mpv.getPropertyString('hwdec') ==
        defaultHwdecFor(Platform.operatingSystem)) {
  player.mpv.setPropertyString(
    'hwdec',
    defaultHwdecForBackend(Platform.operatingSystem, 'd3d11'),
  );
}
```

**Runtime VO-option writes already work under `vo=libmpv`** - the precedent
that `glsl-shaders` will behave the same: `syncDisplayRefreshRate`
(`:436-443`) sets `display-fps-override` at runtime and leaves a user value
alone; `setIccProfile` (`:477-491`) sets `icc-profile-auto`. gpu-next reads
the option group through a config cache (`vo_gpu_next.c:2591`) and refreshes in
`update_options` (`:1195`); gpu in `gl_video_update_options` (`gpu/video.c:4334`).
The "runtime effect under the render context" claim is **well-supported but not
yet exercised for this option** - it is exactly what the first matrix smoke
step must show.

**"No silent degradation" event precedent** (`:246-255`) - the pattern for any
Anime4K advisory (HDR content, drop-frame overload):
```dart
if (controller.backend == MpvVideoBackend.software) {
  controller._pendingFallback = MpvVideoEvent(
    MpvVideoEventKind.softwareFallback,
    controller.reason.isEmpty
        ? 'rendering in software'
        : 'rendering in software: ${controller.reason}',
  );
}
```

### #4 shader store: copy-to-cache in `packages/mpv_kit_video` (service, file-I/O)

**Directory-resolution analog** (`video_controller.dart:325-370`) - the
in-repo solution to "per-user cache dir, forward slashes, testable without a
real OS". Note the call order constraint two lines above it (`:183-184`):
```dart
// Read by the render context at creation, so it must come first.
_applyShaderCacheDir(player);
```
```dart
static void _applyShaderCacheDir(Player player) {
  final current = player.mpv.tryGetProperty('gpu-shader-cache-dir');
  if (current is String && current.isNotEmpty) return;      // app override wins
  final dir = defaultShaderCacheDir();
  if (dir == null) return;
  try {
    player.mpv.setProperty('gpu-shader-cache-dir', dir);
  } on MpvException catch (e) {
    // An optional diagnostic setting must not fail create on a reduced
    // libmpv build (OBS-04); every other error stays loud.
    if (e.error != MpvError.propertyNotFound) rethrow;
    …
  }
}

@visibleForTesting
static String? defaultShaderCacheDir({
  String? os,
  Map<String, String>? environment,
}) {
  final env = environment ?? Platform.environment;
  final system = os ?? Platform.operatingSystem;
  final base = switch (system) {
    'windows' => _nonEmpty(env['LOCALAPPDATA']),
    'macos' => _join(env['HOME'], 'Library/Caches'),
    _ => _nonEmpty(env['XDG_CACHE_HOME']) ?? _join(env['HOME'], '.cache'),
  };
  if (base == null) return null;
  // Forward slashes on Windows too: mpv creates the missing parent
  // directories (mp_mkdirp) by splitting on '/' only.
  return '$base/mpv_kit/shader-cache';
}
```
Reuse this resolver's shape for the shader cache (`…/mpv_kit/anime4k/v4.0.1/`).
Its test is the template for #13 (`video_controller_test.dart:6-32`):
```dart
String? dir(String os, Map<String, String> env) =>
    MpvVideoController.defaultShaderCacheDir(os: os, environment: env);

test('Windows uses LOCALAPPDATA, joined with forward slashes', () {
  expect(
    dir('windows', {'LOCALAPPDATA': r'C:\Users\a\AppData\Local'}),
    r'C:\Users\a\AppData\Local' '/mpv_kit/shader-cache',
  );
});
```

**SC4's `gpu-shader-cache-dir` is already set explicitly** by the code above,
for both renderers, before the context exists. Phase 26 owes the *behavioural
assertion* (24-VERIFICATION.md:85 hands it over: "行为断言所有权归 Phase 26").
The matrix test should read the property back and check cache entries appear
after a shader chain compiles.

### #1, #2, #5 vendored shaders, license and manifest

**Vendoring + provenance precedent** - `packages/mpv_kit_video/third_party/README.md:6-9`:
```
| Directory | Upstream | Tag | Archive sha256 | License |
|---|---|---|---|---|
| `vulkan-headers/` | https://github.com/KhronosGroup/Vulkan-Headers | vulkan-sdk-1.4.363.0 | 4a078be1…7f7e | Apache-2.0 OR MIT |
| `volk/` | https://github.com/zeux/volk | vulkan-sdk-1.4.363.0 | 1547d8d7…645f3 | MIT |
```
with a per-dependency `LICENSE.md` beside the files, and the package README
pointing at it (`README.md:155-156`). An `anime4k/` row goes here; `NOTICE` is
Phase 28.

**Manifest format** - `bundle.dart:36-49` (copy the format, not the import):
```dart
/// Parses `MANIFEST.txt` (`<sha256>  ./<path>` lines) into path → hash.
Map<String, String> parseManifest(String text) {
  final out = <String, String>{};
  for (final line in text.split('\n')) {
    final t = line.trim();
    if (t.isEmpty) continue;
    final m = RegExp(r'^([0-9a-f]{64}) [ *]?(.+)$').firstMatch(t);
    if (m == null) throw BundleIntegrityException('bad manifest line: $t');
    var path = m.group(2)!;
    if (path.startsWith('./')) path = path.substring(2);
    out[path] = m.group(1)!;
  }
  return out;
}
```
and the verify-a-directory-on-disk shape (`:94-108`):
```dart
void verifyDirectory(Directory dir) {
  final manifestFile = File('${dir.path}/MANIFEST.txt');
  if (!manifestFile.existsSync()) {
    throw BundleIntegrityException('${dir.path} has no MANIFEST.txt');
  }
  final manifest = parseManifest(manifestFile.readAsStringSync());
  for (final MapEntry(key: path, value: hash) in manifest.entries) {
    final f = File('${dir.path}/$path');
    if (!f.existsSync() || sha256Hex(f.readAsBytesSync()) != hash) {
      throw BundleIntegrityException(
        '${dir.path}: $path does not match MANIFEST.txt',
      );
```

### #3 `packages/mpv_kit_video/pubspec.yaml` (config)

No `assets:` precedent exists in any package. The only declaration in the repo
is the example's (`example/pubspec.yaml:76-79`), directory-style:
```yaml
flutter:
  …
  # Test media for integration_test/macos_route_test.dart: generated by the
  # macos-route workflow on CI and never committed (see the README inside).
  assets:
    - integration_test/route_samples/
```
`mpv_kit_video/pubspec.yaml:30-38` currently ends at the `plugin: platforms:`
block. A package's assets are addressed under `packages/<package_name>/…`, so
a plugin asset declared as `assets/anime4k/x.glsl` loads from
`rootBundle.load('packages/mpv_kit_video/assets/anime4k/x.glsl')`. **From
Flutter's documented behaviour, not exercised in this repo** - confirm with the
first asset test. `git check-ignore` reports none of the planned paths
ignored.

### #14 `example/integration_test/anime4k_matrix_test.dart` (test, integration)

**Per-leg body** (`d3d11_backend_test.dart:220-302`) - tree pumped before
`runAsync`, minimal `Player`, reason asserted first, then frame flow:
```dart
final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
…
// Pumped before runAsync: a tree pumped inside it is not reliably
// composed (same as real_plugin_test.dart).
await tester.pumpWidget(… RepaintBoundary(key: key, child: SizedBox(… child: id == null ? null : Texture(textureId: id))));
await tester.runAsync(() async {
  final player = Player(
    options: const {
      'vo': 'libmpv',
      'hwdec': 'no',
      'keep-open': 'yes',
      'idle': 'yes',
      'terminal': 'no',
      'ao': 'null',
    },
  );
  final controller = await MpvVideoController.create(player);
  …
  expect(controller.backend, MpvVideoBackend.vulkan,
      reason: 'd3d11 is a GPU zero-copy backend (ADR 0004)');
  expect(controller.reason, startsWith(_expectedReasonPrefix),
      reason: 'MPV_KIT_VIDEO_API=d3d11 must select the d3d11 backend');

  await player.open('av://lavfi:…');
  final deadline = DateTime.now().add(_flowTimeout);
  while (DateTime.now().isBefore(deadline) &&
      player.mpv.tryGetProperty('estimated-vf-fps') == null) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  expect(player.mpv.tryGetProperty('estimated-vf-fps'), isNotNull, …);
```
**The reason head is an env override** (`:84-88`) - copy this so CI and the
RTX 4060 differ only in adapter name, and so each leg pins its renderer:
```dart
String get _expectedReasonPrefix =>
    Platform.environment['MPV_KIT_EXPECT_REASON_PREFIX'] ??
    'd3d11 (gpu-next) on ';
```

**Multi-backend assertion** (`backend_soak_test.dart:233-237`, `:306-310`):
```dart
expect(
  reasonApi(reason),
  api,
  reason: 'MPV_KIT_VIDEO_API=$api must win; reported "$reason"',
);
…
expect(
  _apiMismatches,
  0,
  reason: 'every controller must report MPV_KIT_VIDEO_API=$api',
);
```

**How a leg is forced - two independent environment knobs:**
| Knob | Read by | Values | Source |
|---|---|---|---|
| `MPV_KIT_VIDEO_API` | native plugin only (no Dart in `packages/` reads it) | `d3d11`, `opengl`, `vulkan`, `software` | CI env |
| `MPV_KIT_VIDEO_RENDERER` | Dart (`video_controller.dart:164`, applied `:178-182`) | `auto`, `gpu-next`, `gpu`, `software` | `MpvVideoRenderer.wireName` `:41-44` |

ROADMAP SC4's three legs as env pairs: Vulkan gpu-next = `API=vulkan`
(renderer default is gpu-next, `:27-28`); D3D11 gpu = `API=d3d11
RENDERER=gpu` (the default on d3d11 is gpu-next, hence the override);
GL gpu = `API=opengl RENDERER=gpu`.

**Frame-budget / drop-count reporting** (`hwdec_zero_copy_test.dart:623-642`)
- the RTX 4060 hwdec leg's structured line, to extend with a shader field:
```dart
print('HWDEC-RUN ${jsonEncode({
  'schema': 'hwdec-run-1',
  'sample': sample,
  'api': end.api,
  'requested': requested,
  'firstFrameMs': firstFrameMs,
  …
  'frameDrops': _intProperty(player, 'frame-drop-count'),
  'decoderDrops': _intProperty(player, 'decoder-frame-drop-count'),
  'voDelayed': _intProperty(player, 'vo-delayed-frame-count'),
  'renderErrors': count(MpvVideoEventKind.renderError) - errorsBefore,
  'deviceLost': deviceLost,
})}');
```
Its protocol rules are the doctrine for a hardware-gated test
(`:34-58`): a missing sample "is a failure, not a skip"; a hard requirement is
an env var (`MPV_KIT_REQUIRE_HWDEC=<method>`) that prints an `ok`/`fail` line
**before** the other assertions; values come from `--dart-define` or the
environment. `firstFrameMs` is the existing cold/warm hitch measurement point.

### #16 `.github/workflows/native-verify.yml` (config, CI)

The legs to clone (`:412-423`, `:440-451`):
```yaml
      - name: Real-plugin integration test (linux, MPV_KIT_VIDEO_API=opengl)
        if: matrix.target == 'linux'
        shell: bash
        env:
          MPV_KIT_LIBMPV_PATH: ${{ github.workspace }}/stage/${{ matrix.libname }}
          MPV_KIT_REQUIRE_LIBMPV: '1'
          MPV_KIT_VIDEO_API: opengl
        run: |
          libdir="$(cd "$(dirname "$MPV_KIT_LIBMPV_PATH")" && pwd)"
          export PATH="$libdir:$PATH"
          export LD_LIBRARY_PATH="$libdir:${{ github.workspace }}/stage/deps${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
          cd example && xvfb-run -a flutter test integration_test/real_plugin_test.dart -d linux
```
Linux Vulkan legs run on lavapipe and OpenGL on llvmpipe (`:438-439`,
`:410-411`): shaders compile but run on the CPU - functional only, never a
perf gate (STACK.md:117, PITFALLS "Performance Traps" `:531`). The
`hwdec_zero_copy_test.dart` on Windows runs d3d11 and software legs
(`:360-364`).

### #17 `example/lib/anime4k_panel.dart` (component) - NEW tracked file

**Why a new file:** the tracked host surface is `hud.dart` (clean, LF in both
HEAD and worktree) and `main.dart` (dirty, see 0.1). A panel in its own file
keeps all widget and state-formatting logic out of the dirty file; `main.dart`
then needs only an import, one `Stack` child and one keybinding.

**Data layer split from widget** (`hud.dart:1-10`) and the reason parser the
example keeps privately because `backendApiName` is unexported (`:16-28`):
```dart
// The data layer is split from the widget so tests can fabricate
// snapshots without a Player.
…
const _hudKnownApis = {'d3d11', 'opengl', 'vulkan', 'software'};

String hudBackendLabel(String reason, String fallback) {
  final api = reason.split(' ').first;
  return _hudKnownApis.contains(api) ? api : fallback;
}
```
**Snapshot capture** - cheap by design, tolerant of dispose (`:56-66`), and
the render group that already shows backend/reason (`:109-116`):
```dart
static HudSnapshot capture(Player player, MpvVideoController? controller) {
  final m = player.mpv;
  Object? p(String name) {
    try {
      return m.tryGetProperty(name);
    } on Object {
      return null; // disposed mid-poll: the next tick is skipped anyway
    }
  }
```
```dart
render: {
  'backend': controller == null
      ? null
      : hudBackendLabel(controller.reason, controller.backend.name),
  'reason': controller?.reason,
```
**Deterministic fabricated snapshot for widget tests** (`:126-163`):
```dart
factory HudSnapshot.fabricated() => HudSnapshot(
  sync: const { 'avsync': 0.000012, … },
```
**Stateless overlay** (`:197-209`) - parent owns visibility and data, widget
owns only layout; it returns a `Positioned`, so it must be a direct `Stack`
child:
```dart
/// The overlay panel. Parent controls [visible] and passes the latest
/// [snapshot]/[events]; the widget itself owns nothing but layout.
final class DebugHud extends StatelessWidget {
  const DebugHud({
    super.key,
    required this.visible,
    required this.snapshot,
    required this.events,
  });
```
Visual conventions to reuse: `_mono`/`_head` text styles (`:211-213`), panel
decoration `Colors.black.withValues(alpha: 0.65)` (`:231-237`), and the
unsupported/error colour `0xFFFF6666` vs normal `0xFFAAAAAA` (`:256-262`) for
the software-backend "unsupported" state. Imports are only `material_ui` and
`mpv_kit_video` (`:13-14`).

### #18 `example/lib/hud.dart` (modified)

Optional one-line Anime4K status is additive inside the existing snapshot
maps and `_group` call list (`:244-248`); the widget test asserts group titles
by `find.text(title)` (`example/test/hud_test.dart:25-27`), so a new titled
group changes that test. Prefer a new key inside `render` over a new group.

### #19 `example/lib/main.dart` (modified) - HAZARD

**Mount points, tracked version (HEAD) vs working tree:**
| Purpose | HEAD | Working tree |
|---|---|---|
| local imports | `:17-18` (`hud.dart`, `resize_lab.dart`) | `:17-19` (+ untracked `debug_panel.dart`) |
| `bool hudVisible` | `:68` | `:68`, then `bool debugOpen` at `:75` |
| `showNotice(String)` | `:114` | same |
| shortcut map (`SingleActivator`) | `:187-190` (F9, H) | `:202-205` (+ F10 at `:204-205`) |
| `Stack(children: [` | `:211` | `:227-228` |
| `DebugHud(visible: hudVisible, …)` | `:219-220` | `:238-242` (+ `DebugPanel` `:243-248`) |
| `_Controls(player:, path:, onPick:)` | `:229` | `:255-260` (+ `onToggleDebug`) |

A4K-05 needs at most three edits here: an `import 'anime4k_panel.dart';`, an
`Anime4kPanel(...)` child beside `DebugHud` inside the `Stack`, and a key in
the map beside F9/H.

**Plan-level requirement:** the plan's first A4K-05 task must resolve the
uncommitted state of `main.dart` (and `example/pubspec.yaml`) before editing -
commit or stash the debug-panel WIP and the line-ending conversion. Otherwise
the A4K commit either sweeps in ~700 lines of unrelated churn or silently
reverts the user's debug panel. Because HEAD is CRLF and the worktree is LF,
any edit tool that preserves endings yields a whole-file diff in one direction
or the other; decide the ending deliberately. Do not `dart format` the file as
a side effect. Keep the new panel mount independent of `debugOpen` and of every
`debug_*.dart` symbol.

### #20 `example/test/anime4k_panel_test.dart` (test, widget)

Template (`example/test/hud_test.dart:1-31`) - fabricated data, no libmpv,
public helper functions tested as pure functions:
```dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_example/hud.dart';

final _fab = HudSnapshot.fabricated();

testWidgets('five groups render with their key values', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Stack(children: [
        DebugHud(visible: true, snapshot: _fab, events: []),
      ]),
    ),
  ));
  for (final title in ['SYNC', 'CACHE', 'DECODE', 'RENDER', 'AUDIO']) {
    expect(find.text(title), findsOneWidget);
  }
  expect(find.textContaining('backend=vulkan'), findsOneWidget);
```
The unsupported-state test is a fabricated software snapshot
(`reason: 'software (sw) on cpu; …'`, cf. `hud_test.dart:87-88`) plus a
`find.textContaining` on the unsupported label and its colour (`:62-65`).

### #8, #10 barrels (config)

`mpv_kit_video` re-exports `mpv_kit` and its own two files
(`lib/mpv_kit_video.dart:10-13`); `backend_api.dart` is deliberately absent. New
public files get one additive `export 'src/…';` line each. `mpv_kit`'s barrel
uses `show`/`hide` clauses where needed (`lib/mpv_kit.dart:25-26`, `:27`):
```dart
export 'src/player/hwdec_defaults.dart'
    show defaultHwdecFor, defaultHwdecForBackend;
export 'src/player/models.dart' hide secondsToDuration, nodeInt;
export 'src/player/player.dart';
```

### #21-#23 docs

`mpv_kit/CHANGELOG.md:1-14` - `## 0.1.8` exists; style is "Added the … API
(additive only; existing signatures unchanged):" then one sub-bullet per
member with its mpv primitive named. `mpv_kit_video/CHANGELOG.md:1-16` - `##
0.1.7` is current, so Anime4K opens `## 0.1.8` there too; style
"- Added (…): …" with measurements inline. `mpv_kit_video/README.md` sections
`## Renderers and fallback` (`:47`) and `## License` (`:153-156`).

---

## 3. mpv Semantics (vendored 0.42.0 - authoritative)

### `glsl-shaders` - `options.rst:6629-6641`
```
``--glsl-shader=<file>``, ``--glsl-shaders=<file-list>``
    Custom GLSL hooks. …
    Each use of the ``--glsl-shader`` option will add another file to the
    internal list of shaders, while ``--glsl-shaders`` takes a list of files,
    and overwrites the internal list with it. The latter is a path list option
    (see `List Options`_ for details).
    .. warning::
        The syntax is not stable yet and may change any time.
```
`--glsl-shader` is "CLI/config file only alias for `--glsl-shaders-append`"
(`:6919-6920`). Not separately documented in 0.42.0: `-append`, `-clr`, `-bind`.

### `change-list` - `input.rst:470-484`, implementation `command.c:6172-6222`
```
``change-list <name> <operation> <value>``
    … Some operations take no value, but the command still requires the value
    parameter. In these cases, the value must be an empty string.
        ``change-list glsl-shaders append file.glsl``
```
Behaviour, from the implementation: (1) action name must be in the type's
action list, else "Unknown action" and the command fails; (2) the current
value is read; (3) `<value>` is **string-parsed as `"<name>-<op>"`**, so the
path separator applies (`:6209-6210`); (4) the result is written back - one
core call, so read-modify-write is atomic within the core.

### List type - `m_option.c:1646-1667`
```c
const m_option_type_t m_option_type_string_list = {
    .name  = "String list",
    …
    .get   = str_list_get,
    .set   = str_list_set,
    …
    .actions = (const m_option_action[]){
        {"add"},
        {"append"},
        {"clr",         M_OPT_TYPE_OPTIONAL_PARAM},
        {"del"},
        {"pre"},
        {"set"},
        {"toggle"},
        {"remove"},
        {0}
    },
};
```
Node set, wholesale (`:1586-1603`) - the basis for the recommended write:
```c
static int str_list_set(const m_option_t *opt, void *dst, struct mpv_node *src)
{
    if (src->format != MPV_FORMAT_NODE_ARRAY)
        return M_OPT_UNKNOWN;
    struct mpv_node_list *srclist = src->u.list;
    for (int n = 0; n < srclist->num; n++) {
        if (srclist->values[n].format != MPV_FORMAT_STRING)
            return M_OPT_INVALID;
    }
    free_str_list(dst);
    …
```
A node that is a plain `MPV_FORMAT_STRING` takes the string-parse path
instead (`m_option_set_node_or_string`, `:122-130`) - so
`setProperty('glsl-shaders', 'a;b')` is the trap, `[…list…]` is not.
Non-string array elements are rejected with `M_OPT_INVALID`.

### `gpu-shader-cache` / `gpu-shader-cache-dir` - `options.rst:8238-8253`
```
``--gpu-shader-cache``
    Store and load compiled GLSL shaders in the cache directory (Default:
    ``yes``). … It mostly matters for anything involving GLSL to SPIR-V conversion,
    that is: D3D11, ANGLE or Vulkan …
    On `--vo=gpu-next`, files that have not been accessed in the last 24 hours
    may be cleared if the cache limit (128 MiB) is exceeded.
    On ``--vo=gpu``, this is not cleaned automatically …

``--gpu-shader-cache-dir``
    The directory where gpu shader cache is stored. Cache is stored in the system's
    cache directory (usually ``~/.cache/mpv``) if this is unset.
```
Consequences for the hitch measurement: cold vs warm must be measured with a
known cache directory state; on gpu-next an entry can evict after 24 h, so
"warm" is not permanent; the two renderers have different eviction.

---

## 4. Shader File-Set Audit (D-03)

### 4.1 Finding

**STACK.md's "14 files" is a 13-file list.** Count the enumeration at
`STACK.md:103`: `1 + 3 + 2 + 3 + 2 + 2 = 13`. The install snippet at
`STACK.md:54-59` copies the same 13. The file that makes the count 14 is
**`Anime4K_Restore_CNN_Soft_S.glsl`**, the second restore stage of **Mode B+B
(Fast)**. Following the research verbatim would ship a set in which one of the
twelve required chains references a missing file.

Why that is the dangerous kind of miss: mpv logs a shader-file open failure and
continues with the rest of the chain. B+B (Fast) would "work" with half its
restoration missing - a silent partial chain, the failure mode A4K-1 exists to
prevent.

### 4.2 Minimal covering set - 14 files

| # | File | Used by |
|---|---|---|
| 1 | `Anime4K_Clamp_Highlights.glsl` | all 12 chains |
| 2 | `Anime4K_Restore_CNN_VL.glsl` | A, A+A, C+A (HQ) |
| 3 | `Anime4K_Restore_CNN_M.glsl` | A, C+A (Fast); A+A (Fast); 2nd stage of A+A (HQ) |
| 4 | `Anime4K_Restore_CNN_S.glsl` | 2nd stage of A+A (Fast) |
| 5 | `Anime4K_Restore_CNN_Soft_VL.glsl` | B, B+B (HQ) |
| 6 | `Anime4K_Restore_CNN_Soft_M.glsl` | B, B+B (Fast); 2nd stage of B+B (HQ) |
| 7 | **`Anime4K_Restore_CNN_Soft_S.glsl`** | 2nd stage of B+B (Fast) - **absent from STACK.md** |
| 8 | `Anime4K_Upscale_CNN_x2_VL.glsl` | A, B, A+A, B+B (HQ) |
| 9 | `Anime4K_Upscale_CNN_x2_M.glsl` | A, B, A+A, B+B (Fast); final stage of every HQ chain |
| 10 | `Anime4K_Upscale_CNN_x2_S.glsl` | final stage of every Fast chain |
| 11 | `Anime4K_Upscale_Denoise_CNN_x2_VL.glsl` | C, C+A (HQ) |
| 12 | `Anime4K_Upscale_Denoise_CNN_x2_M.glsl` | C, C+A (Fast) |
| 13 | `Anime4K_AutoDownscalePre_x2.glsl` | all 12 chains |
| 14 | `Anime4K_AutoDownscalePre_x4.glsl` | all 12 chains |

Only file 7 is outside STACK.md's enumeration. No `L`-sized file is needed by
any A4K-02 chain.

### 4.3 Per-chain composition (ordered; abbreviations: Clamp, R_*, RS_*, U_*,
UD_*, Pre2, Pre4)

**HQ**

| Mode | Chain | n | Provenance |
|---|---|---|---|
| A | Clamp, R_VL, U_VL, Pre2, Pre4, U_M | 6 | STACK.md:98 - verified research |
| B | Clamp, RS_VL, U_VL, Pre2, Pre4, U_M | 6 | STACK.md:99 - verified research |
| C | Clamp, UD_VL, Pre2, Pre4, U_M | 5 | STACK.md:100 - verified research |
| A+A | Clamp, R_VL, U_VL, **R_M**, Pre2, Pre4, U_M | 7 | **derived - verify** |
| B+B | Clamp, RS_VL, U_VL, Pre2, **RS_M**, Pre4, U_M | 7 | **derived - verify** |
| C+A | Clamp, UD_VL, **R_VL**, Pre2, Pre4, U_M | 7 | **derived - verify** |

**Fast**

| Mode | Chain | n | Provenance |
|---|---|---|---|
| A | Clamp, R_M, U_M, Pre2, Pre4, U_S | 6 | FEATURES.md:94 - official input.conf, quoted verbatim |
| B | Clamp, RS_M, U_M, Pre2, Pre4, U_S | 6 | STACK.md:101 shape - verified research |
| C | Clamp, UD_M, Pre2, Pre4, U_S | 5 | STACK.md:101 shape - verified research |
| A+A | Clamp, R_M, U_M, **R_S**, Pre2, Pre4, U_S | 7 | **derived - verify** |
| B+B | Clamp, RS_M, U_M, Pre2, **RS_S**, Pre4, U_S | 7 | **derived - verify** |
| C+A | Clamp, UD_M, **R_M**, Pre2, Pre4, U_S | 7 | **derived - verify** |

"Derived" rows follow from the abstract definitions at `FEATURES.md:77-79`
(A+A = `Restore -> Upscale -> Restore -> Upscale`, etc.) plus the two
documented tier rules (`FEATURES.md:85`: low-end first stage M / final S;
high-end VL / M; a stage after an x2 upscale uses a smaller variant). They
match my recollection of the upstream `GLSL_Instructions.md` at v4.0.1, but I
could not read that file (network blocked, no local copy). **Action for the
first plan task:** after `git clone --branch v4.0.1`, diff these six rows
against `md/GLSL_Instructions.md` before writing the Dart chain table, and
confirm all 14 names against `ls glsl/{Restore,Upscale,Upscale+Denoise}`.

Robust regardless of that verification: every secondary mode needs a second
restore stage; the HQ second stages (R_M, RS_M) are inside the 13; a Fast
second stage smaller than M must be S-sized, and the only S-sized restore the
13-file list lacks is the Soft one.

**Upstream rule check:** no file repeats within any of the 12 chains above, so
the "each shader file may be used only once" rule (`FEATURES.md:89`) holds by
construction. The Dart chain builder should still assert it.

### 4.4 14 vs 36 - inputs to the decision

| Option | Size | Risk |
|---|---|---|
| 14 files (amended list) | ~1/3 of the pack | Every future tier that uses an `L` variant is a new asset commit |
| All 36 files | 758 KB zipped (STACK.md:92) | Ships unused `Deblur`, `Denoise`, `Experimental-Effects` files; larger MANIFEST and license review surface |

**Interaction with A4K-03 that the planner must settle:** CONTEXT and
REQUIREMENTS describe tiers as "S/M/L/VL/UL", but upstream defines exactly two
presets (low-end, high-end) and the 14-file set contains only S, M and VL
variants. If the auto tier maps onto chains other than the twelve above -
e.g. an `L` restore or upscale - it needs files outside this set. To my
recollection v4.0.1 ships `Restore_CNN_L`, `Restore_CNN_Soft_L` and
`Upscale_CNN_x2_L` but no `UL` file and no `Upscale_Denoise_CNN_x2_L`
(unverified, same caveat). The safest reading: the auto tier selects a mode
and an HQ/Fast variant, and its "S…UL" ladder is documentation of the cost
model, not twelve more chains. If so, 14 files is complete and 36 is unnecessary.

---

## 5. Shared Patterns

### 5.1 Node-array list write (separator-free, atomic)
**Source:** `core/mpv.dart:399-412` (`setProperty`), `core/node.dart:96-97`,
`native/mpv/options/m_option.c:1586-1618`
**Apply to:** every `glsl-shaders` write and read in #7, #9, #11, #14. Never a
joined string, never via `MpvOptions.glslShaders`, never through
`Player(options:)`.

### 5.2 Reason-gated action, typed unsupported
**Source:** `backend_api.dart:9-21`, `video_controller.dart:20`, `:379`, `:381-387`,
`:226-242`
**Apply to:** #9, #14, #17. Gate on `backend != software && api != 'software'`;
on a GPU backend whose reason is empty or unrecognised, do not guess. Emit a
typed unsupported status instead of writing the option (mpv accepts and ignores
it on `sw`: A4K-1).

### 5.3 Derived `MpvState`, hand-registered
**Source:** `player.dart:694-699`, `:282-287`, `:1448-1469`
**Apply to:** the Anime4K status state in #7. Register in `_states`; recompute
from its source streams; never thrown into the drain.

### 5.4 Automatic with permanent user override
**Source:** `player.dart:302-385`
**Apply to:** A4K-03 in #7. Opt-in constructor flag (D-01), pure pinned
function with a `*ForTesting` seam, `_lastApplied…` baseline, disable on
foreign value, swallow benign failures.

### 5.5 Absolute forward-slash paths into a per-user dir
**Source:** `video_controller.dart:349-370`; `native/mpv/options/path.c:112-118`
**Apply to:** #4, #14. No `~~/`, no `~`, no backslashes; forward slashes on
Windows so `mp_mkdirp` works. Test a path containing a space (SC1).

### 5.6 Additive API + freeze gate
**Source:** `api_freeze_test.dart:28-37`, `:182-204`; `video_controller_test.dart:34-41`
**Apply to:** #7, #8, #10, #12. Append to `_baseline[Player]`; list every new
`*ForTesting` in `_seams`; one `export` line per new file; no new
`MpvVideoBackend` value.

### 5.7 Structured log-line protocol for hardware-gated tests
**Source:** `hwdec_zero_copy_test.dart:1-58`, `:623-642`; `backend_soak_test.dart:233-237`
**Apply to:** #14, #15. `UPPERCASE-NAME {json}` lines; requirements as env
vars; a requirement result printed before other assertions; missing hardware is
a failure on self-hosted runners, never a silent skip.

### 5.8 Data layer split from widget; fabricated snapshots
**Source:** `example/lib/hud.dart:1-10`, `:58-66`, `:126-163`
**Apply to:** #17, #18, #20.

---

## 6. No Analog Found

| Concern (files) | Role | Data Flow | Why no analog | Nearest precedent + gap |
|---|---|---|---|---|
| `assets:` in a plugin package (#3) | config | - | No package in the repo declares Flutter assets; the only one is an app (`example/pubspec.yaml:76-79`) | Same YAML syntax. Gap: the `packages/<name>/…` asset key and bundling through a plugin are unexercised here |
| `rootBundle` asset load (#4) | service | file-I/O | No `rootBundle` use anywhere in `packages/` | Flutter SDK only. Gap: first use in the repo; and Flutter is absent from `mpv_kit` (0.6) |
| Per-file sha256 at runtime in `mpv_kit_video` (#2, #4) | utility | file-I/O | `sha256Hex` lives in hook-internal `bundle.dart`; `mpv_kit_video` has no `crypto` dependency | `bundle.dart:34-49` gives the format. Gap: needs a dependency decision (0.5) |
| Shader-load success from the mpv log (#9, #14) | test / service | event-driven | Nothing scans `player.logs` for a renderer message | `player.logs` `:767` + `setLogLevel` `:1304`; the line text to match is not yet known - capture it in the first matrix run |
| GPU capability probe for the auto tier (#7) | service | transform | No device-capability detection exists in Dart | The device name after `on` in `reason` (`:381-387`). Gap: heuristic only; a Vulkan-info route would be new native surface |
| Cold/warm hitch measurement (#14) | test | - | No test toggles a renderer option mid-playback and times the next frame | `firstFrameMs` in `hwdec_zero_copy_test.dart` (`:620-642`) measures start-up only |
| Panel with interactive controls (#17) | component | request-response | `DebugHud` is `IgnorePointer` and read-only (`hud.dart:230`) | `DebugHud` for layout and data flow; the controls are new |

---

## 7. Hazards for the Planner

1. **`main.dart` and `example/pubspec.yaml` are dirty with unrelated,
   machine-local WIP** (0.1). Resolve before any A4K-05 edit; keep the panel in
   a new tracked file; never reference `debug_*.dart`.
2. **`.planning/` is ignored by the uncommitted `.gitignore:9`.** Nothing under
   it that is not already tracked will be committed by a plain `git add`,
   including this file and the Phase 24 evidence it cites.
3. **Research text carries two factual errors** that plans would inherit:
   the comma-separator claim (0.3) and `glsl-shaders-clear` (0.2). REQUIREMENTS
   A4K-02 and ROADMAP SC2 encode the per-file-append/comma wording.
4. **"Runtime effect of `glsl-shaders` under `vo=libmpv`"** is supported by
   sibling precedents (`display-fps-override`, `icc-profile-auto`) and by
   source, but not yet exercised for this option. It is the first thing the
   matrix smoke must establish, which is why SC4 is the first implementation
   step.
5. **Section 4's secondary chains are derived.** Verify against upstream at
   vendoring time before the Dart chain table is written.
6. **`vo: 'null'` read-back test (#11) is an inference** from
   `options/options.c:950`; probe once before building on it.

---

## Metadata

**Analog search scope:** `packages/{mpv_kit,mpv_kit_video,mpv_kit_libs}/{lib,test}`,
`example/{lib,test,integration_test}`, `.github/workflows`,
`native/mpv/{DOCS/man,options,player,video/out}`, `.planning/{research,phases}`
**Files scanned:** player.dart (:1-54, :104-385, :684-779, :1232-1356, :1384-1475),
models.dart (:443-476, :735-748), mpv.dart (:340-474), node.dart (grep),
options.dart (:2432-2511), mpv_kit.dart, api_freeze_test.dart (:1-42, :177-204),
api_surface_test.dart (:1-40, :108-140), player_test.dart (grep),
backend_api.dart (full), video_controller.dart (full),
backend_api_test.dart (full), video_controller_test.dart (full),
mpv_kit_video.dart, three pubspec.yaml, bundle.dart (:30-107),
mpv_kit_libs.dart, third_party/README.md, example/lib/hud.dart (full),
example/lib/main.dart (diff + exact-line greps, HEAD and worktree),
example/pubspec.yaml (:1-66), hud_test.dart (full),
d3d11_backend_test.dart (:80-101, :220-319),
hwdec_zero_copy_test.dart (:1-58, :620-667), backend_soak_test.dart (grep),
native-verify.yml (:396-445), NOTICE (:1-30), options.rst (:6600-6699,
:8234-8278), input.rst (:466-515), m_option.c (:45-54, :118-147, :1575-1669),
m_option.h (:640-691), path.c (:100-121), command.c (:6172-6253),
gpu/video.c + vo_gpu_next.c + options.c (grep), CONTEXT.md, STACK.md,
FEATURES.md, PITFALLS.md (:125-274), ROADMAP.md (:299-322), 25-PATTERNS.md
**Tracked-source gate:** 44 of the 45 analog paths named here confirmed by
`git ls-files`. The one exception is
`.planning/phases/24-lcyc/evidence/sc5-shader-cache.md` - on disk, not in the
index (hazard 2); it is cited through `24-VERIFICATION.md:85`, which is
likewise untracked. No mirror paths are emitted.
**Planned new paths checked against `.gitignore`:** none ignored.
**Pattern extraction date:** 2026-12-01
