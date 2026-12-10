---
phase: 31-flke-playlist
status: SECURED
threats_open: 0
register_authored_at_plan_time: true
asvs_level: 1
---

# Phase 31 Security Verification (31-flke-playlist)

**Audited:** 2026-12-10, branch `feat/mpv-master-upgrade` @ `f2241b3` (auditor: gsd-security-auditor, case B — register authored at plan time in 31-01..31-05 `<threat_model>` blocks; verification depth raised to L2/L3 for code threats T-31-08..10 by orchestrator direction).

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Status | Evidence |
|---|---|---|---|---|---|---|
| T-31-01 | Tampering | third-party issue/PR text → sweep ledger | medium | mitigate | CLOSED | 31-FLKE-03-SWEEP.md (CLAIMED+URL ×8, VERIFIED+path:line ×14, incremental-check done 2026-12-05); anchors re-read in vendored `native/mpv/misc/dispatch.c:283-286,142-147`, `include/mpv/client.h:127-129` |
| T-31-02 | Information disclosure | GITHUB_PERSONAL_ACCESS_TOKEN | high | mitigate | CLOSED | token-shape negative grep on 31-DECISIONS.md + evidence/local-100/runs.txt = 0; env-to-env only |
| T-31-03 | Repudiation | 31-DECISIONS.md rulings | medium | mitigate | CLOSED | 10 dated RULING rows (D1,D2,D4,D5,D6,S1,S2,D3,CHANGELOG,PUSH), verbatim user quotes |
| T-31-04 | Spoofing | local proxy 127.0.0.1:7897 | low | accept | CLOSED (accepted) | rationale at 31-01 plan threat model; logged below |
| T-31-05 | Tampering | P1 probe pass conditions | medium | mitigate | CLOSED | playlist_test.dart:722-748 hard asserts on first sync read + post-Future.wait burst order; `.then(` = 0 |
| T-31-06 | Tampering | test pass signal | medium | mitigate | CLOSED | sleep/Timer/.then = 0 (now = baseline); explicit timeouts exactly 2 (lines 773, 861); timings log-only |
| T-31-07 | Denial of service | mpv core lifecycle in probes | low | mitigate | CLOSED | _occupierReads=200 (≤500); per-round `await player.dispose()` (751, 852) |
| T-31-08 | Tampering | Player.removeById index removal | high | mitigate | CLOSED | player.dart:1081-1167, 1845-1894 — ordered snapshot resolution, same-sync-segment re-check+enqueue, collateral downgrade, bounded ordered retry (RULING D3 retry-ordered=yes); T4 test playlist_test.dart:865-929; no bypass (only other caller is pre-existing public `remove(int index)`) |
| T-31-09 | Tampering | public API surface | medium | mitigate | CLOSED | api_freeze_test.dart byte-identical vs 67a4b48; diff adds only private members; suite green @ f2241b3 |
| T-31-10 | Denial of service | dispose vs in-flight ordered read | medium | mitigate | CLOSED | player.dart:1082+1822-1829 (StateError propagates on disposed first read), 1849-1853+1105-1112 (benign false), liveness clauses 1105/1144/1148; tests 951-967, 969-997 |
| T-31-11 | Repudiation | contract docs / release notes | low | mitigate | CLOSED | dartdoc 1046-1073 matches impl; anchors verified in vendored source; old README wording removed; CHANGELOG deletions vs 67a4b48 = 0 |
| T-31-12 | Repudiation | evidence/local-100/runs.txt | medium | mitigate | CLOSED | 100× `exit=0`, 0 non-zero, header attempt=1 sha=95472fe…; commit f4b8f44 |
| T-31-13 | Repudiation | push gate | high | mitigate | CLOSED | 31-DECISIONS.md §C: RULING PUSH: hold date=2026-12-10, gate tip f4b8f44…, verbatim reply; zero outward actions |
| T-31-14 | Tampering | git push | high | mitigate | CLOSED (state re-verified; push dormant under hold) | ancestor check OK; product diff f4b8f44→HEAD excluding .planning = empty; branch==refspec==HEAD; zero pushes |
| T-31-15 | Repudiation | native-verify dispatch/conclusion | high | mitigate | CLOSED (hold branch; ledger gate binding at future session — not waivable) | no gh workflow run ever; evidence/ci honestly absent; stop recorded verbatim; FLKE-02/05 kept Pending |
| T-31-16 | Information disclosure | GITHUB_PERSONAL_ACCESS_TOKEN (gh) | high | mitigate | CLOSED (applicable branch) | zero gh invocations; committed-record greps = 0; ledger grep deferred with session |
| T-31-17 | Tampering | CI job log text → ledger | low | mitigate | CLOSED (vacuous under hold; residue documented) | no CI logs exist; excerpt-only discipline bound into future session gates |
| T-31-SC | Tampering | npm/pip/cargo installs | high | mitigate | CLOSED | committed diff vs 67a4b48 = 4 files under packages/mpv_kit/ only; no pubspec/lock changes ⇒ zero new deps |

## Conditional Obligations (bind at the future push/CI session)

Recorded so no future session inherits a stamped-clean gate without its duties. Source: 31-DECISIONS.md §C expiry rule + 31-05-SUMMARY "What Would Re-Enable the CI Leg".

1. Gate re-walk is mandatory if any commit lands past `f4b8f44` touching anything outside `.planning/` (currently satisfied: only `dc97793`, `f2241b3`, both `.planning`-only).
2. On an approved push: T-31-14 push-time asserts (fast-forward only, no force, no tag, branch==refspec, pathspec-excluded status) must run as written; T-31-15's ledger gate (`attempt=1 conclusion=success`, headSha == pushed tip, six Dart jobs success, single dispatch, no rerun) must be verified from the real hosted run — NOT waivable; T-31-16/T-31-17 token-shape negative greps and fixed-field log excerpts apply to the then-created `evidence/ci/ci-runs.txt`.

## Accepted Risks

| Risk | Severity | Rationale | Source |
|---|---|---|---|
| T-31-04: local proxy `127.0.0.1:7897` (MITM on incremental-check freshness checks) | low | User-owned local process; TLS end-to-end to github.com; conclusions rest on vendored source, not on fetched freshness | 31-01-PLAN threat model, disposition `accept` |
| FLKE-02 macOS-leg + FLKE-05 CI-half evidence uncollected (deferred, not a live threat) | n/a (acceptance deferral) | RULING PUSH: hold (user, 2026-12-10, verbatim in 31-DECISIONS.md:100); no hosted run exists and none may be fabricated; requirements stay Pending | 31-DECISIONS.md:100; 31-05-SUMMARY |

## Verdict

SECURED — threats_open: 0. The phase's only product change (private H2 rework of `Player.removeById` in `packages/mpv_kit/lib/src/player/player.dart`) is verified at L3 against its threat model (T-31-08/09/10/11); all evidence gates verified where they have referents; the sole deferred items (hosted CI evidence, push execution) are withheld by the user's own recorded gate ruling and remain explicit Pending requirements — no repudiation surface is created because nothing claims they happened.

**Scope note (honesty):** this verdict covers the phase's threat register and its code-level mitigations as of HEAD `f2241b3`. It is NOT a claim that the whole repository is secure — the milestone-level Mimosa deep scan remains incomplete (`scanner_enobufs`, full re-run planned in Phase 35), and the hosted-CI evidence (FLKE-02 macOS leg, FLKE-05 six-target one-shot) is uncollected under the recorded push hold.
