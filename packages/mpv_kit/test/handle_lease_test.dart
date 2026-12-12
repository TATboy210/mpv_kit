// Real-libmpv unit tests for the create-in-flight lease primitive
// (Phase 33, C-#6 / LIFE-07; decided in 33-DECISIONS.md §A D1).
//
// Requires libmpv: set MPV_KIT_LIBMPV_PATH or have it on the loader path.
// Same posture as mpv_test.dart — the suite runs against a real library and
// fails loudly when one cannot be loaded; there is no silent skip on the
// mpv_kit side (CI sets MPV_KIT_REQUIRE_LIBMPV on the hosted legs, so a
// missing library is a failure there, never an invisible green).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);

Player _createPlayer() =>
    Player(options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes'});

/// A long-playing source for the joint-acceptance case: position events must
/// keep flowing while the dispose hook holds the barrier (the failure-
/// injection shape — sized so it cannot EOF inside the test window).
const _lavfi60 = 'av://lavfi:testsrc2=size=320x240:rate=30:duration=60';

/// The reference async carrier: its future's reified runtime type is a true
/// `Future<void>`. The pin below compares runtime-type against runtime-type
/// because the VM does not equate a `void` type literal with a runtimeType
/// (probed: `(async fn)().runtimeType == Future<void>` is false even for a
/// plain async function, while two runtime types of the same instantiation
/// compare equal).
Future<void> _asyncVoidCarrier() async {}

void main() {
  test('acquire/release bookkeeping counts leases per Mpv instance', () {
    final mpv = _create();
    addTearDown(mpv.dispose);
    expect(MpvCreateLease.outstanding(mpv), 0);
    final l1 = MpvCreateLease.acquire(mpv);
    expect(MpvCreateLease.outstanding(mpv), 1);
    final l2 = MpvCreateLease.acquire(mpv);
    expect(MpvCreateLease.outstanding(mpv), 2);
    l1.release();
    expect(MpvCreateLease.outstanding(mpv), 1);
    l2.release();
    l2.release(); // idempotent: the second release must not throw or recount
    expect(MpvCreateLease.outstanding(mpv), 0);
  });

  test('waitIdle completes immediately when no lease is held', () async {
    final mpv = _create();
    addTearDown(mpv.dispose);
    await MpvCreateLease.waitIdle(mpv).timeout(const Duration(seconds: 30));
    expect(MpvCreateLease.outstanding(mpv), 0);
  });

  test('waitIdle honours the snapshot taken at call time', () async {
    final mpv = _create();
    addTearDown(mpv.dispose);
    final l1 = MpvCreateLease.acquire(mpv);
    final l2 = MpvCreateLease.acquire(mpv);
    // Snapshot semantics: the wait observes the leases held at call time.
    // Releases that happen after the call (here: synchronously, before the
    // await) still complete it — the assertions only lock "completable once
    // the snapshot leases are released" and "outstanding is 0 at
    // completion", not which release unblocked it.
    final wait = MpvCreateLease.waitIdle(mpv);
    l1.release();
    l2.release();
    await wait.timeout(const Duration(seconds: 30));
    expect(MpvCreateLease.outstanding(mpv), 0);
  });

  test('release is idempotent and counts are isolated per Mpv instance', () {
    final a = _create();
    addTearDown(a.dispose);
    final b = _create();
    addTearDown(b.dispose);
    final lease = MpvCreateLease.acquire(a);
    lease.release();
    lease.release(); // double release: no exception
    expect(MpvCreateLease.outstanding(a), 0);
    final bLease = MpvCreateLease.acquire(b);
    expect(MpvCreateLease.outstanding(b), 1);
    expect(
      MpvCreateLease.outstanding(a),
      0,
      reason: 'a lease held by another Mpv instance must be invisible here',
    );
    bLease.release();
    expect(MpvCreateLease.outstanding(b), 0);
  });

  test(
    'waitIdle reifies as Future<void> — the D3 bound cannot TypeError',
    () async {
      final mpv = _create();
      addTearDown(mpv.dispose);
      final lease = MpvCreateLease.acquire(mpv);
      // 33-02 proof-layer finding (Rule 2 fix, authorized 2026-12-12): the
      // old carrier returned Future.wait's reified Future<List<void>> beneath
      // this Future<void> signature, so disposeAsync's `.timeout(onTimeout: …)`
      // failed the runtime argument check on every non-empty snapshot — and
      // the pre-existing mid-create channel case regressed with it. Pin both
      // halves: the reified runtime type, and the exact bound shape
      // mpv.dart's disposeAsync uses, registered while the snapshot is still
      // non-empty (the trap fired at registration, never at timeout firing).
      final runtimeType = MpvCreateLease.waitIdle(mpv).runtimeType;
      expect(runtimeType, _asyncVoidCarrier().runtimeType);
      expect(
        runtimeType,
        isNot(Future.wait(<Future<void>>[]).runtimeType),
        reason: 'the Future.wait carrier is the exact shape that trapped',
      );
      final bounded = MpvCreateLease.waitIdle(
        mpv,
      ).timeout(const Duration(milliseconds: 5), onTimeout: () {});
      lease.release();
      await bounded;
      expect(MpvCreateLease.outstanding(mpv), 0);
    },
  );

  // Phase 33 (C-#6, LIFE-07): the D3 contract's two-entry × lease-state
  // matrix on a real libmpv core (33-DECISIONS §A D3), plus the Phase 32→33
  // joint acceptance pinned at the Player level: the hooks barrier completes
  // before the async teardown starts, and destroy begins only after the
  // lease is clear. Convergence is event-driven or synchronous; the only
  // timed waits are the tested 120000 µs bound itself and the existing 30 s
  // caps — no timers, no deferred waits, no polling of our own.
  group('create lease x teardown entries (real libmpv)', () {
    // Prints one entry/scenario evidence row (house format; key order is
    // the contract, and the compact token in this source is what the CI
    // gates grep):
    // LEASE-PROBE {"schema":"lease-entry-1","entry":"disposeAsync","scenario":"wait-then-proceed","os":"windows"}
    void entryProbe(String entry, String scenario) {
      final row = jsonEncode(<String, Object?>{
        'schema': 'lease-entry-1',
        'entry': entry,
        'scenario': scenario,
        'os': Platform.operatingSystem,
      });
      print('LEASE-PROBE $row');
    }

    test(
      'disposeAsync waits a held lease and proceeds once it is released',
      () async {
        final mpv = _create();
        addTearDown(mpv.dispose);
        final lease = MpvCreateLease.acquire(mpv);
        // The sync prefix runs the prologue and then suspends at the lease
        // wait — no await happens before the prologue, so this statement and
        // the release below share one synchronous segment (the deterministic
        // interleaving discipline; no convergence device of our own here).
        final f = mpv.disposeAsync();
        lease.release();
        await f.timeout(const Duration(seconds: 30));
        expect(mpv.isDisposed, isTrue);
        // The teardown triad: bounded (the 30 s cap never fired), the destroy
        // returned (the explicit wait completes), and it never threw.
        await mpv.coreDisposed.timeout(const Duration(seconds: 30));
        expect(MpvCreateLease.outstanding(mpv), 0);
        // Evidence: LEASE-PROBE {"schema":"lease-entry-1","entry":"disposeAsync","scenario":"wait-then-proceed","os":"windows"}
        entryProbe('disposeAsync', 'wait-then-proceed');
      },
    );

    test(
      'disposeAsync past the bound abandons the lease wait and reports',
      () async {
        final mpv = _create();
        addTearDown(mpv.dispose);
        final lease = MpvCreateLease.acquire(mpv); // never released in flight
        // The one timed wait this matrix runs against the bound itself: the
        // 10 s create-lease bound (_createLeaseBoundUs) abandons with a
        // report (discard-and-report) and the teardown finishes — bounded,
        // never throwing.
        await mpv.disposeAsync().timeout(const Duration(seconds: 30));
        expect(mpv.isDisposed, isTrue);
        // The destroy has returned: the D2 explicit wait completes.
        await mpv.coreDisposed.timeout(const Duration(seconds: 30));
        lease.release(); // idempotent bookkeeping after the fact
        expect(MpvCreateLease.outstanding(mpv), 0);
        // Evidence: LEASE-PROBE {"schema":"lease-entry-1","entry":"disposeAsync","scenario":"discard-and-report","os":"windows"}
        entryProbe('disposeAsync', 'discard-and-report');
      },
    );

    test(
      'sync dispose reports a held lease and proceeds without waiting',
      () async {
        final mpv = _create();
        addTearDown(mpv.dispose);
        final lease = MpvCreateLease.acquire(mpv);
        // The synchronous entry cannot wait: it reports the outstanding lease
        // and destroys right away — disposed is already true when this line
        // returns.
        mpv.dispose();
        expect(mpv.isDisposed, isTrue);
        // The lease belongs to the create side: the teardown does not clear
        // it (documented semantics — the count is the single owner of the
        // "a create is in flight" fact), so only release moves it.
        expect(MpvCreateLease.outstanding(mpv), 1);
        lease.release();
        expect(MpvCreateLease.outstanding(mpv), 0);
        await mpv.coreDisposed.timeout(const Duration(seconds: 30));
        // Evidence: LEASE-PROBE {"schema":"lease-entry-1","entry":"dispose","scenario":"sync-report-proceed","os":"windows"}
        entryProbe('dispose', 'sync-report-proceed');
      },
    );

    test('player dispose: the hook barrier holds both the core and the '
        'lease until release', () async {
      final player = _createPlayer();
      addTearDown(player.dispose);
      final hookStarted = Completer<void>();
      final suspender = Completer<void>();
      var suspendRequested = false;
      // The release signal is playback itself: the next position event after
      // dispose begins completes the suspender (the 32-05 shape — no timed
      // wait anywhere).
      final posSub = player.position.stream.listen((_) {
        if (suspendRequested && !suspender.isCompleted) suspender.complete();
      });
      await player.open(_lavfi60);
      await player.position.stream
          .firstWhere((p) => p > Duration.zero)
          .timeout(const Duration(seconds: 30));
      final lease = MpvCreateLease.acquire(player.mpv);
      player.addDisposeHook(() {
        hookStarted.complete();
        return suspender.future;
      });
      final d = player.dispose();
      // Same synchronous stretch as the dispose call: no event can slip in
      // between, so the first position event dispatched from now on is the
      // in-suspension release signal.
      suspendRequested = true;
      await hookStarted.future.timeout(const Duration(seconds: 30));
      // Joint acceptance, lease dimension: the hooks barrier stands BEFORE
      // the teardown — the core is intact (no prologue has run) and the
      // in-flight lease is untouched.
      expect(player.mpv.isDisposed, isFalse);
      expect(MpvCreateLease.outstanding(player.mpv), 1);
      // The position event freed the hook; clearing the lease in the same
      // synchronous segment lets the destroy start only now — the ordering
      // evidence: hook done → lease clear → prologue/teardown → complete.
      await suspender.future.timeout(const Duration(seconds: 30));
      lease.release();
      await d.timeout(const Duration(seconds: 30));
      expect(player.mpv.isDisposed, isTrue);
      await posSub.cancel();
      // Evidence: LEASE-PROBE {"schema":"lease-entry-1","entry":"player","scenario":"player-barrier-lease","os":"windows"}
      entryProbe('player', 'player-barrier-lease');
    });
  });
}
