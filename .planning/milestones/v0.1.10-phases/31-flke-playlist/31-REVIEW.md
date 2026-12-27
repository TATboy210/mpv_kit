---
phase: 31
reviewed: 2026-12-10T15:51:04Z
depth: standard
baseline: 67a4b48
head: f2241b3
review_scope_files:
  - packages/mpv_kit/lib/src/player/player.dart
  - packages/mpv_kit/test/playlist_test.dart
  - packages/mpv_kit/README.md
  - packages/mpv_kit/CHANGELOG.md
files_reviewed: 4
files_reviewed_list:
  - packages/mpv_kit/lib/src/player/player.dart
  - packages/mpv_kit/test/playlist_test.dart
  - packages/mpv_kit/README.md
  - packages/mpv_kit/CHANGELOG.md
findings:
  critical: 0
  high: 0
  medium: 1
  low: 1
  warning: 1  # tier mirror of medium (gsd pipeline parses warning/info)
  info: 1     # tier mirror of low
  total: 2
  necessity: 0
status: issues_found
---

# Phase 31: Code Review Report

**Reviewed:** 2026-12-10T15:51:04Z
**Depth:** standard (with cross-file tracing of the new call sites into `Mpv.getPropertyAsync`, the reply drain, dispose machinery, `_maps`/`fromNode` parsing, and `insertAt`/`add`)
**Files Reviewed:** 4
**Status:** issues_found

## Summary

Reviewed the phase 31 product diff vs baseline `67a4b48` at HEAD `f2241b3`: the `removeById` ordered-snapshot rework in `player.dart`, the rewritten/added tests in `playlist_test.dart`, and the README/CHANGELOG alignment. Branch `feat/mpv-master-upgrade`; working tree untouched (read-only review).

**Scope holds.** `git diff --stat 67a4b48 HEAD -- ':!.planning'` (planning/state noise excluded) yields exactly the 4 scoped files, all under `packages/mpv_kit/`. `api_freeze_test.dart` and `pubspec.yaml` are byte-identical to baseline; `lib/src/render/` and the golden surface are untouched; no new dependencies. Public API add-only is satisfied: the only code additions are the private `_readOrderedPlaylistSnapshot` helper, doc comments, and in-method logic; `removeById`'s signature and return type are unchanged, consistent with the byte-identical freeze test.

**Core logic verified clean.** The ordered-snapshot mechanism was traced end to end: the synchronous first read (`tryGetProperty` -> `_ensureAlive`) is a lock request and preserves the documented disposed-Player-throws-`StateError` contract; `_readOrderedPlaylistSnapshot` enqueues atomically after the first read (no await in between) and resolves behind every previously queued write; the re-check and command enqueue share one synchronous stretch, so no dispose or other Dart code can interleave; both awaited ordered reads carry the `|| _disposed || mpv.isDisposed` liveness clause; the bounded retry resolves its index from a second ordered snapshot. `nodeInt(null)` returns null, so out-of-range re-checks (`playlist/N/id` -> propertyNotFound) degrade to the benign-miss path rather than throwing. `_maps` (`whereType`) and `MpvPlaylistEntry.fromNode` (fully defensive) cannot throw, so the catches in `_readOrderedPlaylistSnapshot` are reachable only through the real dispose-failed-pending path (`_pending` completers are failed with `StateError` in `Mpv.dispose`). The dartdoc/README/CHANGELOG behavioral claims all match the implementation, including "one extra core round trip" and the acceptance-vs-verification ordering contract (`insertAt`/`add` are `commandAsync().result`).

**Known deviation verified, accepted.** The Rule 2 auto-fix (liveness clauses at `player.dart:1105` and `:1148`, plus the listener-dispose test) is documented verbatim in `31-03-SUMMARY.md` §Deviations with the observed failure stack; the shipped code matches the documented fix exactly. Removing it would reopen a proven `StateError` escape from a synchronous `events` listener disposing the handle during the reply drain — it is a correct fix for a reachable state, not a necessity finding (count: 0).

**Test quality verified.** No sleep/retry/rerun-until-green mechanisms were added: `_until` is event-stream based with a 10 s fail-loudly timeout; the 5-minute `Timeout` values are hang bounds only, and both tests' comments prove no round depends on them. Assertions were strengthened, not weakened: the rewritten coalesced-events test now asserts its own premise (Dart cache still holds only `[a]` post-burst) and the live post-burst list; the occupier probe makes a hard, deterministic-under-the-invariant assertion on the pre-burst read with the failure modes named in `reason:`; the FLKE-04 group asserts removal truth, live list, post-return projection convergence, a no-collateral id containment, and both dispose schedules, each asserting its own premise. All added constants/imports are used; evidence `print` lines are intentional diagnostics (RULING D2), logged once per test in a `finally` so failures leave timings behind.

One medium and one low finding below; no critical or high findings.

## Medium Issues

### MD-01: CHANGELOG announces 0.1.10 but pubspec still declares 0.1.9 (doc-vs-code inconsistency)

**File:** `packages/mpv_kit/CHANGELOG.md:1` and `packages/mpv_kit/pubspec.yaml:6`
**Severity:** medium (doc-vs-code consistency; in-scope per the review brief)
**Issue:** The phase added a `## 0.1.10` entry to `packages/mpv_kit/CHANGELOG.md` while `packages/mpv_kit/pubspec.yaml` still reads `version: 0.1.9`. The repo's own convention ships these together: the `## 0.1.9` entry and the version bump landed in the same release-prep commit `acefae1` ("chore(30): bump mpv_kit packages to 0.1.9 and update CHANGELOGs"), and likewise for 0.1.7 -> 0.1.8. At HEAD the package metadata is therefore self-inconsistent: any changelog-version validation, `pub publish` dry run against the declared version, or consumer reading the CHANGELOG will see a release the package does not declare (and conversely, the 0.1.9 pubspec release notes a CHANGELOG that now heads with 0.1.10).
**Suggested fix:** Either bump `packages/mpv_kit/pubspec.yaml` (and sibling packages if the release convention requires) to `0.1.10` in this change, or move the `## 0.1.10` entry out of phase 31 into the dedicated release-prep commit, matching the `acefae1` pattern. One-line change either way:

```yaml
# packages/mpv_kit/pubspec.yaml
version: 0.1.10
```

## Low Issues

### LO-01: Load-bearing dartdoc/test comments cite upstream mpv source by bare line ranges that CI cannot verify

**File:** `packages/mpv_kit/lib/src/player/player.dart:1044-1054, 1834-1841`, `packages/mpv_kit/test/playlist_test.dart:104-112`
**Severity:** low (documentation maintainability; the behavioral claims themselves are empirically pinned by the new tests)
**Issue:** The ordering contract — the entire point of this phase — is documented with citations to upstream line ranges (`misc/dispatch.c:283-286`, `misc/dispatch.c:142-147`, `client.h:127-129`, and `player/client.c:284` in the test's ring-size comment). This repo vendors no mpv source, so nothing in CI or review can re-check those line numbers; they will silently drift on any future mpv upgrade (the runtime links a system libmpv of variable version). The behavioral invariant itself is well guarded — the occupier probe and reply-barrier test fail loudly if the scheduling assumption ever breaks, and the 100-run ledger supports it — so this is a documentation-fragility concern, not a correctness one.
**Suggested fix:** Anchor the citations by symbol name plus mpv version instead of (or in addition to) bare line ranges, e.g. "mpv's dispatch loop services lock requests before queued items (`mp_dispatch_lock` / `dispatch_process`, misc/dispatch.c; observed on mpv 0.42)" — or add a one-line note stating the mpv version the line numbers were taken from, so a future upgrade knows to re-verify.

## Verified non-findings (explicitly checked, deliberately not raised)

- **Rule 2 deviation liveness clauses** — correct fix for a state proven reachable by the recorded stack trace (`31-03-SUMMARY.md` §Deviations); `necessity: 0`.
- **`_readOrderedPlaylistSnapshot` catching `StateError` around the parse** — parse provably cannot throw (`_maps` filters via `whereType`, `fromNode` is shape-defensive), so the catch is reachable only via the dispose-failed path it exists for.
- **Re-check mismatch now aborts instead of re-resolving once (old behavior)** — documented in the dartdoc ("benign miss, not attempted again"); conservative, contract-preserving (`false` is an allowed outcome), and the ordered snapshot already provides the re-resolution.
- **Occupier probe's hard `hasLength(1)` assertion** — deterministic under the documented dispatch invariant (200 occupier reads cost ~37-46 ms of core time vs a microsecond-scale Dart enqueue stretch); failure would be a loud, correct detection of an invariant break, and the constant is documented against the 1000-slot client ring (`_occupierReads` must stay <= 500).
- **No new security surface** — no secrets, no injection paths (command/property names are literals; URLs remain pre-existing command-argument flow), no unsafe deserialization (node parsing is shape-checked).

---

_Reviewed: 2026-12-10T15:51:04Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
