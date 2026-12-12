/// Create-in-flight lease accounting for the render-context creation round
/// trip (Phase 33, C-#6 / LIFE-07; decided in 33-DECISIONS.md §A D1).
///
/// Internal lifecycle primitive. It is exported by the package barrel so the
/// two packages can both reach it (the dependency direction is mpv_kit_video
/// -> mpv_kit), but it adds zero members to `Mpv` or `Player` — the
/// api-freeze reflection test only reflects those two classes, so a new
/// class stays invisible to the frozen assertions. The observation port
/// ([MpvCreateLease.outstanding]) lives on the lease class, not on the
/// frozen surface.
///
/// Contract (33-DECISIONS.md §A D1..D3):
///
/// - acquire/release account by [Mpv] instance: each lease belongs to
///   exactly one core, and the count is the single owner of the "a create is
///   in flight" fact. Scattered booleans across the controller and the core
///   were the C-#6 defect shape; this primitive is the single accounting
///   point.
/// - [MpvCreateLease.waitIdle] is a snapshot wait: it observes the leases
///   held at call time; a create acquired after the wait started is outside
///   its coverage. That invariant is carried by the teardown ordering — once
///   a teardown has begun, the core reports disposed and a fresh create
///   fails typed at the first property touch (`_ensureAlive` throws
///   StateError) before it could reach acquire.
/// - [MpvCreateLease.release] is idempotent, and the primitive uses no
///   timers, no delayed waits, no polling. There is no native-finalizer
///   fallback either (sdk#64897 stays open; the Phase 32 ruling carries
///   over).
///
/// This is the orthogonal complement of the disposed-after gate in `Mpv`
/// (its `_ensureAlive` check): that gate rejects calls against an already
/// destroyed core; the lease closes the "dispose runs while a create is in
/// flight" window instead.
library;

import 'dart:async';

import 'mpv.dart';

/// A single in-flight `create` lease on one [Mpv] core (Phase 33, LIFE-07).
///
/// Created only by [MpvCreateLease.acquire]; released by [release], which is
/// idempotent — further calls after the first are no-ops. The lease carries
/// no native resources of its own: it is pure Dart-side accounting for the
/// window in which the method-channel `create` round trip holds the core's
/// address. `MpvVideoController.create` acquires before sending anything on
/// the channel and releases in a finally that covers every exit (success,
/// assembly failure + rollback, protocol-validation failure, native error
/// response, channel-level failure).
final class MpvCreateLease {
  MpvCreateLease._(this._owner);

  /// The core this lease is accounted against. Each lease belongs to exactly
  /// one [Mpv]; counts of different instances never mix.
  final Mpv _owner;

  /// Completes when this lease is released; the futures [waitIdle] awaits.
  final Completer<void> _done = Completer<void>();

  bool _released = false;

  /// Lease lists keyed by core instance. Instance-keyed so two cores in one
  /// process (double-instance tests, helper isolates) never share counts.
  static final Expando<List<MpvCreateLease>> _leases =
      Expando<List<MpvCreateLease>>();

  /// Acquires a create lease on [mpv], making the in-flight create visible
  /// to [outstanding] and to [waitIdle].
  static MpvCreateLease acquire(Mpv mpv) {
    final list = _leases[mpv] ?? <MpvCreateLease>[];
    final lease = MpvCreateLease._(mpv);
    list.add(lease);
    _leases[mpv] = list;
    return lease;
  }

  /// Releases this lease. Idempotent: the first call removes it from the
  /// core's count and completes the snapshot waiters; further calls are
  /// no-ops. Release is a synchronous bookkeeping step — it never waits,
  /// never polls, and is independent of the native-side dispose semantics
  /// (the channel-level `_release(textureId)` message is a separate,
  /// orthogonal action).
  void release() {
    if (_released) return;
    _released = true;
    _leases[_owner]?.remove(this);
    _done.complete();
  }

  /// Waits until every lease held by [mpv] at call time has been released.
  ///
  /// Snapshot semantics: the set of leases is captured when this method is
  /// called; a create acquired afterwards is outside the coverage of this
  /// wait. That is safe by construction — the teardown entries set the
  /// disposed flag before waiting, so any create that starts after a
  /// teardown fails typed before reaching [acquire]. With no lease held the
  /// returned future completes immediately. Like the Phase 32 teardown
  /// waits this never throws on its own; callers bound it (discard and
  /// report on timeout, then continue the teardown).
  ///
  /// Implemented as an `async` function on purpose: the non-empty branch
  /// awaits [Future.wait], whose reified type would otherwise be
  /// `Future<List<void>>` beneath this `Future<void>` signature — and a
  /// caller's `.timeout(onTimeout: …)` (the D3 bound in `Mpv.disposeAsync`)
  /// fails the runtime argument check against that reified type. Found by
  /// the 33-02 proof layer; the fault test in `handle_lease_test.dart` pins
  /// the reified type and the bound shape.
  static Future<void> waitIdle(Mpv mpv) async {
    final snapshot = List.of(_leases[mpv] ?? const <MpvCreateLease>[]);
    if (snapshot.isEmpty) return;
    await Future.wait(<Future<void>>[
      for (final lease in snapshot) lease._done.future,
    ]);
  }

  /// The number of leases currently held on [mpv] — the observation port
  /// for tests and for the synchronous teardown entry's report-and-proceed
  /// check. Lives on this class, not on `Mpv`/`Player`, so the frozen
  /// reflection surface stays untouched.
  static int outstanding(Mpv mpv) => _leases[mpv]?.length ?? 0;
}
