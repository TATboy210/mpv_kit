---
phase: 33-life-c-6-method-channel
gate: security-audit
verdict: SECURED
threats_open: 0
asvs_level: 1
block_on: high
audited_at: 2026-12-12
head_at_audit: eea7c8a
---

# 33-SECURITY — Phase 33 Threat Register Verification

Structured verdict per threat in the seven plan `<threat_model>` registers
(33-01..33-07). ASVS level 1 (config `security_asvs_level: 1`): each mitigation
verified PRESENT at its cited location. `block_on: high` — only high/critical
open threats would block; none are open.

## Verdict

**SECURED — threats_open: 0.** All 26 registered threats (T-33-01..T-33-25 plus
the shared T-33-SC supply-chain row, appearing in all seven registers) verified
CLOSED by disposition `mitigate`; no `accept`/`transfer` rows exist in this
phase. No `## Threat Flags` sections exist in any 33-*SUMMARY.md — no
unregistered attack surface.

## Threat Verification

| Threat ID | Category | Severity | L | Disposition | Verified at | Evidence |
|-----------|----------|----------|---|-------------|-------------|----------|
| T-33-01 | Tampering (six-step teardown order + hook barrier) | high | 1 | mitigate | `packages/mpv_kit/lib/src/core/mpv.dart:336,360,381` | disposeAsync: `_disposePrologue()` (:336) < `MpvCreateLease.waitIdle(this).timeout(...)` (:360) < `final handshakeSw` (:381); sync `dispose()`: prologue (:272) < outstanding check (:278) < destroy (:285); `git diff 7fcc4ed -- packages/mpv_kit/lib/src/player/player.dart` empty (hook barrier untouched) |
| T-33-02 | Tampering (api_freeze surface) | high | 1 | mitigate | `packages/mpv_kit/lib/mpv_kit.dart:16`, `packages/mpv_kit/test/api_freeze_test.dart` | barrel export additive line `export 'src/core/handle_lease.dart';` (:16); api_freeze_test.dart zero diff vs 7fcc4ed and 0 `MpvCreateLease` refs; observation port on lease class only (`handle_lease.dart:120`) |
| T-33-03 | Denial of service (lease leak blocks teardown forever) | high | 1 | mitigate | `packages/mpv_kit_video/lib/src/video_controller.dart:202,279-280`, `packages/mpv_kit/lib/src/core/handle_lease.dart:83-88,108-114` | acquire (:202) before invoke (:204); `finally { lease.release(); }` (:279-280) covers exits 1-5 (test-proven per-exit: lease-exit-1 rows); release idempotent (:83-88); wait bounded `.timeout(..., onTimeout: discard-and-report, never throws)` (mpv.dart:360-371); zero `NativeFinalizer`/`Timer(`/`Future.delayed` in handle_lease.dart and mpv.dart lease path |
| T-33-04 | Repudiation (D1-D5 traceability) | medium | 1 | mitigate | `.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md:14-22` | exactly 5 `- DECISION D[1-5]:` lines (D1 file/class, D2 typed-failure, D3 bounded-wait, D4 zero-handle, D5 x9-repro), all `date=2026-12-12`, plus D3-ADDENDUM, RULING X9, RULING HOSTED-LEGS, RULING PUSH |
| T-33-05 | Tampering (exit-coverage integrity) | high | 1 | mitigate | `packages/mpv_kit_video/test/controller_channel_test.dart:696-916` | LEASE-PROBE `lease-exit-1` per-exit zero-outstanding assertions: success :717, assembly :756, protocol :787, native-error :811, channel :825 (+ wait-satisfied :872, discard-and-report :915) — one boolean per exit, 7 evidence rows |
| T-33-06 | Denial of service (test timing dependence) | high | 1 | mitigate | `controller_channel_test.dart`, `packages/mpv_kit/test/handle_lease_test.dart` | `Timer(`/`Future.delayed`/`sleep(` count 0 in both; the 2 `retry` grep hits are test-name/comment prose (:156,:182), not mechanisms; convergence via controlled replies/sync semantics only; `.timeout` limited to the 120000us coreDisposed and 30s caps |
| T-33-07 | Repudiation (mock boundary layering) | medium | 1 | mitigate | `packages/mpv_kit/test/handle_lease_test.dart`, commit `78e2033` | mpv-layer lease unit exercises acquire/release directly (no channel mock); mock messenger confined to mpv_kit_video unit layer; product trees touched only by 33-01 (18a322b, 8136e9e, 02d7944), 33-03 (5321793, 4217317), 33-02 user-authorized reified-type fix (78e2033, Rule 2 2026-12-12, documented in handle_lease.dart:101-107 dartdoc) |
| T-33-08 | Tampering (ToInt/IntArg shared normalization) | high | 1 | mitigate | `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:44,331,355` | ToInt def (:44) < zero-handle guard (:331) < handle cast (:355); `git diff 7fcc4ed` on the plugin shows the ONLY ToInt-related line is the added guard — normalization itself untouched; guard not variant-branched: `ToInt(*handle) == 0` catches non-int-to-0 normalization |
| T-33-09 | Tampering (exemption precision dispose vs rest) | high | 1 | mitigate | `mpv_kit_video_plugin.cpp:256-257`, `linux/mpv_kit_video_plugin.cc:256-261`, `macos/Classes/MpvKitVideoPlugin.mm:291-296` | dispose no-op only inside the gate error branch; `no_texture` preserved for setSize/setIccProfile/stats/debugFrameProbe; behavioral counter-proof: `stale-handle-1` setSize-still-no-texture row (integration) |
| T-33-10 | Input validation V5 (zero-handle / type-mangled input) | high | 1 | mitigate | windows plugin :330-331; linux plugin :290,:312; macos plugin :334 | `bad_args` + message `symbols/handle` verbatim-identical across all three platforms; catches `== 0` and non-int variants normalized to 0; guard precedes any renderer work / texture registration |
| T-33-11 | Tampering (symbol guard & api shell) | medium | 1 | mitigate | `packages/mpv_kit_video/src/mpv_api.h` | zero diff vs 7fcc4ed; `bad_symbols` path and `MpvApi::Load` untouched |
| T-33-12 | Tampering (verification layering, mock boundary) | high | 1 | mitigate | `example/integration_test/stale_handle_test.dart:2,119` | header declares "no method-channel mocks"; `setMockMethodCallHandler`/`TestDefaultBinaryMessenger` count 0; raw `const MethodChannel('mpv_kit_video')` direct sends under `runAsync` |
| T-33-13 | Denial of service (real crash surface of stale-address sequence) | high | 1 | mitigate | `stale_handle_test.dart:221-247`, `33-DECISIONS.md:22` (D3-ADDENDUM), commit `6bb69b9` | typed rejection before channel send: `throwsA(isA<StateError>())` (:244), stale-address evidence row (:246-247); A4 face — outcome recorded, no "orphan crashes" assertion; real crash found by this very test in 33-04 Task 1 (halt per fails_when, deferred-items.md), statically root-caused (120ms bound racing `mpv_render_context_create`), fixed by user-authorized create-scale re-bound (10s, 6bb69b9); local Windows segment green post-fix; hosted rows honestly pending (see Residuals) |
| T-33-14 | Tampering (workflow protection surface) | high | 1 | mitigate | `.github/workflows/native-verify.yml:334,353` | exactly 2 `stale_handle_test.dart` lines (linux with `xvfb-run -a`, windows); deletion-line count vs 7fcc4ed = 0; `target: macos` count 0 (dead macos branch untouched, GAP-H2 preserved); flutter-plugin.yml zero diff |
| T-33-15 | Repudiation (evidence-line accountability) | medium | 1 | mitigate | `stale_handle_test.dart` (6 tokens), evidence rows :144,:231,:246 | `"schema":"stale-handle-1"` x6 (>= 5: zero-handle/dispose-noop/setSize-still-no-texture/in-flight-dispose/stale-address); key order = contract (real_plugin_test precedent); `e.message` recorded, not asserted-single (A3) |
| T-33-16 | Denial of service (repro-cell dialog/hang blocking) | high | 1 | mitigate | `packages/mpv_kit/test/fixtures/x9_cell.dart:61-108`, `test/x9_orphan_core_test.dart:75-83,131` | assert-dialog valves installed in-subprocess: ucrtbase CRT report redirect (:61-81), kernel32 `SetErrorMode(SEM_FAILCRITICALERRORS|SEM_NOGPFAULTERRORBOX)` (:103-108); subprocess isolation + `exitCode.timeout` SIGKILL -> recorded `kind=timeout` (:75-118); 15-min suite timeout |
| T-33-17 | Repudiation (X9 evidence integrity) | high | 1 | mitigate | `x9_orphan_core_test.dart:61`, `33-DECISIONS.md:37-56,95` | X9-FINDING recording contract (crash/hang = data point, single collection not rerun); `## X9` section with platform boundary and detection-power limits verbatim |
| T-33-18 | Tampering (ruling boundary register/fix) | high | 1 | mitigate | `33-DECISIONS.md:64` (RULING X9), commit `693a1f2` | zero defect registration (CONCERNS known-limitation entry adjacent to C-#6, Summary Risk Table unchanged); 33-05 product diff = 0 (test/fixture commit only); fix channel closed absent authorization |
| T-33-19 | Tampering (golden baseline & freeze manifest) | high | 1 | mitigate | `33-VALIDATION.md:50` (LIFE-10 row) | golden `run_all.sh` last line ALL rc=0 + `sha256sum -c` all 15 OK + api_freeze green; evidence local-only per plan (`evidence/golden-2026-12-12/`, intentionally untracked); no baseline modification |
| T-33-20 | Repudiation (docs-implementation consistency) | medium | 1 | mitigate | `packages/mpv_kit/CHANGELOG.md` + `mpv_kit_video/CHANGELOG.md`, `packages/mpv_kit/README.md:71-73`, `mpv_kit_video/README.md:42` | CHANGELOG deletion-line count vs baseline = 0 (additive 0.1.10 sections); README contract lines present (lease-honoring teardown; dispose no-op); CONCERNS C-#6 closure carries commit refs |
| T-33-21 | Repudiation (VALIDATION evidence status) | medium | 1 | mitigate | `33-VALIDATION.md:45-54` | hosted rows marked `pending(hosted)`, macOS rows `pending(GAP-H2)` — no green claimed for absent hosted evidence; frontmatter status/nyquist untouched |
| T-33-22 | Tampering (irreversible push) | high | 1 | mitigate | `33-DECISIONS.md:111` (RULING PUSH), `33-07-SUMMARY.md:94` | blocking-human gate held: approval short sha `6080ba7` resolved 40-hex and `git merge-base --is-ancestor 6080ba7 HEAD` OK; FF-only push `e6c0a39..be649bd`, no force, no tags; five pre-assertions (A..HEAD only .planning/, clean product paths, FF) recorded |
| T-33-23 | Repudiation (single dispatch conclusion & evidence) | high | 1 | mitigate | `33-07-SUMMARY.md:94-95,123-124,169` | exactly one `gh workflow run` (run 48962727631, attempt=1, conclusion read once, zero rerun — `gh run list` shows a single run for the tip); ledger with honest two halves: 11 job rows, `leg-red` x2, `gaph2-datapoint` x1, evidence verbatim (lease-entry x12, X9-PROBE x8, X9-FINDING x2, stale-handle x0 with explicit skip note); gate legs not all green -> verify fails BY DESIGN on the red-leg branch, ruling with user |
| T-33-24 | Information disclosure (PAT) | high | 1 | mitigate | `33-07-SUMMARY.md:125`, ledger negative grep | gh used existing login, GH_TOKEN never exported; token-value forms (`ghp_`/`github_pat_`) count 0 in ledger and summary (the single `GITHUB_PERSONAL_ACCESS_TOKEN` hit is the env-var NAME inside the hygiene note, not a value); full CI log landed only in `.planning/tmp/` (untracked) |
| T-33-25 | Denial of service (real crash on hosted legs) | medium | 1 | mitigate | `33-07-SUMMARY.md:83,95` | windows leg 0xc0000135 classified per WINDOWS #11/#12 runner-image precedent (phase zero `native/` touches — verified); recorded as leg-red, no test or guard adjusted to chase green |
| T-33-SC | Tampering (npm/pip/cargo installs) | high | 1 | mitigate | `git diff 7fcc4ed -- '**/pubspec.yaml' '**/pubspec.lock'` | empty diff — zero dependency changes across the whole phase; no `[ASSUMED]`/`[SUS]` packages; Package Legitimacy Gate stayed active (process threats: no installs performed) |

## Residuals (explicit, non-blocking — tracked, not assumed)

1. **Hosted stale-handle rows = 0.** The phase single native-verify dispatch
   (run 48962727631) had windows x2 legs red at the native `render_vk` smoke
   step (0xc0000135, runner-image class, phase zero native/ touches), so the
   integration-test job never ran and stale-handle hosted evidence is absent.
   Linux x2 legs produced LIFE-07 lease-entry evidence (8 rows) and macos-15 a
   4-row bonus (recorded, not gated). VALIDATION hosted rows are honestly
   `pending(hosted)`; macOS remains `pending(GAP-H2)`. Disposition: recorded
   and deferred to the user ruling per the plan designed red-leg branch —
   not an open registered threat (the T-33-23 mitigation, the dispatch
   discipline, is verified present and held).
2. **Sync-entry residual window (documented accepted residual, 33-01 FLAGGED
   ASSUMPTION):** synchronous `dispose()` cannot wait; with an outstanding
   lease it reports and proceeds. The in-flight create lands typed and rolls
   its texture back, but the native-side Create vs platform-thread destroy
   overlap cannot be closed from Dart on the sync path. Documented in
   mpv.dart:264-269 dartdoc and D3; the guarded path is `disposeAsync` (the
   application-documented route).
3. **Plan deviation recorded, not a gap:** the disposeAsync lease wait bound
   is `_createLeaseBoundUs` (10 s), not the plan `_coreDisposedBoundUs`
   (120 ms). The plan value deterministically abandoned the wait on real GPUs
   and let destroy race `mpv_render_context_create` (statically root-caused
   from the 33-04 integration crash, 5/5 repro). Change is user-authorized and
   registered as `DECISION D3-ADDENDUM` (33-DECISIONS.md:22). The mitigation
   shape (bounded, discard-and-report, never throws) is unchanged.

## Standing caveat

This verdict is scoped to **phase 33 declared threat register only**. The
Mimosa full-project security audit is **Phase 35 scope** (scanner_enobufs
precedent): nothing here claims the project overall is secure — only that every
mitigation declared by this phase threat models is present in the implemented
code at the cited locations.
