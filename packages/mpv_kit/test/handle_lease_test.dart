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

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);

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
}
