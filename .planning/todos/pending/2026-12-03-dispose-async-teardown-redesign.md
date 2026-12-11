---
created: 2026-12-03T00:00:00.000Z
title: Redesign Mpv.dispose teardown to be asynchronous (get off the UI isolate)
area: lifecycle
severity: major
resolves_phase: 32
files:
  - packages/mpv_kit/lib/src/core/mpv.dart
  - packages/mpv_kit/lib/src/core/stream_bridge.dart
---

# C-#5: async dispose teardown redesign (filed by Phase 29 triage)

> **2026-12-04 更新（v0.1.10 路线图）：** 由 Phase 32 承接（LIFE-01..06）。裁定顺序：先在三平台真实 libmpv 上分段实测各段耗时，再在「libmpv 握手 / 一次性 helper isolate / 有界等待」之间选变体；验收指标是「dispose 期间平台线程最长连续阻塞时间」数值，而不是「dispose 变成了 Future」。另：本文与 CONCERNS #5 中「最坏 30 s」的定性与源码不符（现有 `Mpv.dispose()` 先关流桥；无上界点是 `mpv_wait_async_requests` / join / `cancel_open`），由 LIFE-06 在 Phase 32 修正。

- FIX-NOTE Phase 32 (C-#5): fixed by this phase; rulings D1=v1+v3 D2=bounded-wait=adopt D3=name=disposeAsync T-BLOCK=90000us | date=2026-12-11

**Source:** CONCERNS.md Summary Risk Table row #5 / 29-TRIAGE.md §1 row C-#5
(user-locked 2026-12-03, disposition **filed** per D-03 default; the reserved
promotion path to fix was NOT exercised).

**Problem:** `Mpv.dispose()` calls `mpv_terminate_destroy` synchronously on the
UI isolate (`mpv.dart:283`). The dispose first shuts down every stream bridge,
so the 30 s bridge timeouts do not bound it — `openTimeout`/`readTimeout`
(`stream_bridge.dart:186-198`) bound only `stop`→idle and any teardown that
skips or reorders the bridge shutdowns. The truly unbounded points are
`mpv_wait_async_requests`, the core-thread join and the `cancel_open` join of
the opener thread (`client.c:397-403,530`, `loadfile.c:1331`) — a wedged core
stalls the platform thread for an unbounded time.

**Scope note (why filed, not fixed):** this is a design-level async teardown
redesign — moving `mpv_terminate_destroy` off the platform thread interacts
with libmpv's single-thread contract, the documented stream-bridge shutdown
ordering (`mpv.dart:272-287`), and the plugin's own teardown (destructor
ownership-move idiom; the render-thread join is capped by the plugin's own
1 s GPU timeout / `kMaxBackoff{5000}` — `kMaxBackoff` is an internal cap of
the plugin's own join, whose wait predicate wakes it immediately during
backoff, and is not an upper bound on `mpv_wait_async_requests`, the
core-thread join or `cancel_open`). Wrong risk-class for the Phase 29
cleanup phase.

**Acceptance sketch for a future fix plan:** disposal completes without
blocking the platform thread past a small bound; the stream-bridge shutdown
order (null wakeup -> shutdown() every bridge -> terminate_destroy -> close
NativeCallables) is preserved or re-proven; suites (stream_bridge_test,
failure_injection_test, mpv_test) stay green; CONCERNS row #5 updated with the
fix commit.

**References:** CONCERNS.md "Performance Bottlenecks — Synchronous dispose on
the UI isolate"; 29-TRIAGE.md §1 C-#5.
