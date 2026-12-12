# Phase 34 Deferred Items (out-of-scope discoveries)

## dispose_probe_test.dart baseline failure — pre-existing, machine-environmental (logged by 34-02, Task 2)

- **Kind:** pre-existing test failure / native crash finding in subprocess cells
- **Found during:** 34-02 Task 2 full-suite regression gate
- **File:** `packages/mpv_kit/test/dispose_probe_test.dart` ("ten-segment subprocess probe")
- **Symptom:** measured-cells contract expects >= 12 forwarded C5-PROBE rows; runs collect 10-11
  because several probe cells crash natively on this Windows machine
  (`kind:"crash"`, `exitCode:-1073740791` (0xC0000409 STATUS_STACK_BUFFER_OVERRUN) on
  `I-helper:*` cells, Dart-side exit 1 on `P-prologue`/`P-shutdown`/`H-join` cells).
- **Not caused by 34-02:** proven by running the identical test at the pristine plan head
  `4970fc5` in a throwaway worktree (`.planning/tmp/p34-02-basewt`, removed after) — it fails
  there too with the same crash cells (`collected 11 C5-PROBE rows`, 5 C5-FINDING rows).
  34-02's diff (enum + optional screenshot param + docs) is not compiled into any code path
  those cells execute.
- **Disposition:** out of scope per file-set discipline (32-01 harness; 34-02 owns only
  `models.dart` / `player.dart` / `player_test.dart`). Not fixed, not skipped, file untouched.
- **Suggested owner:** 32-01 lifecycle maintainers / Windows real-machine verification leg.
  Crash evidence rows are in `.planning/tmp/p34-02-baseline-probe.log` (local, not committed).

## Corroboration (logged by 34-01, Task 3, 2026-12-13)

- The same `dispose_probe_test.dart` ten-segment failure reproduces during 34-01's full-suite
  regression gate, and reproduced identically with the 34-01 working tree stashed (single-run
  check; the 34-02 entry's throwaway-worktree proof at `4970fc5` is the authoritative baseline
  evidence). 34-01's diff is test-only (`thumbnail_test.dart`) + planning docs — lib/ zero-diff
  — so nothing it adds is compiled into any cell those probes execute. Same disposition: out of
  scope, not fixed, not skipped, file untouched.
- Gate-intent note (34-01 Task 2): the plan's literal gate `grep -c "verdict" ... | grep -qx
  "[1-9]"` cannot match a two-digit count; the file carries 28 verdict key occurrences — intent
  (≥1) satisfied, recorded here instead of distorting the test file.

