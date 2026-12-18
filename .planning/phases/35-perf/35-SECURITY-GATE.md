# Phase 35 Security Gate — Threat-Mitigation Verification (audit record)

**Verdict:** SECURED — **threats_open: 0**
**Audited tree:** branch `feat/mpv-master-upgrade`, HEAD `cb56811` (audit window `c6343cd..cb56811`)
**Config:** `security_asvs_level: 1`, `security_block_on: high` (`.planning/config.json:49-50`)
**Method:** every threat row in the four PLAN `<threat_model>` blocks verified by disposition (`mitigate` → pattern grepped in the cited artifact; L1 grep-depth, with key claims independently recomputed). No implementation files touched; this file is the only write of the audit.
**Distinction:** this is the gate-verification record. The scan-triage record is `35-SECURITY.md` (35-04 deliverable) — not modified.

## 1. Threat Verification (13 unique IDs; T-35-SC registered in all four PLANs)

| Threat ID | PLAN | Category | Severity | Disposition | Status | Evidence (file:line) |
|-----------|------|----------|----------|-------------|--------|----------------------|
| T-35-01 | 35-01 | Tampering | high | mitigate | CLOSED | 35-TRIAGE.md §0 (producing-method disclosure; stale-graph warning names T-35-01, `head_matches_build: false`, falsified `readTarGz`/`compare_pixel` re-verified on current tree; four-class FP typology applied per-row §2.1-§2.3); §1/§2.1-§2.3 per-row current-tree re-verification; LOCKED verbatim「照单锁定（推荐）」:258-262 |
| T-35-02 | 35-01 | Tampering | medium | mitigate | CLOSED | 35-BASELINE.md §1 ("D35-1 variance gate (fixed BEFORE collection)"); §3 (1.51% ≤ 5% PASS judged after collection, 无重跑无择优); §7.4 invalidated/instrument-failure appendix — 3 honest entries, header「如实入账，零重跑择优」 |
| T-35-03 | 35-01 | Information Disclosure | medium | mitigate | CLOSED | 35-DECISIONS.md:18 (D35-2 two-caliber-separate-accounting); 35-BASELINE.md header Gate line + §5.1/§5.2/§5.3 (dual caliber, D2-R1 CONTEXT-ONLY verbatim transcription :84-91, 「禁止混同判读（T-35-03）」:95); §9 toolchain attribution note |
| T-35-04 | 35-02 | Tampering | high | mitigate | CLOSED | 35-TRIAGE.md §3.0 — locked list EMPTY ⇒ zero deletions; "and nothing else" boundary; CLN-1 classes untouched by construction; real-libmpv integration PASS + golden run-only `ALL rc=0` + freeze 15 rows OK (§3.1 gates 3/4) |
| T-35-05 | 35-02 | Tampering | medium | mitigate | CLOSED | 35-TRIAGE.md §3.0 — tree movement lock (`d556bfe`) → execution (`4f6b270`) = only the Task 1 annotation commit (1 file +11/−0); zero locked rows to go stale, zero deletions |
| T-35-06 | 35-02 | Tampering | high | mitigate | CLOSED | 35-TRIAGE.md §3.1 gate 5 — api_freeze 2nd run PASS at `4f6b270` (`_seams`/`_extensionSeamsPhase32`/`_baseline` intact); 35-DECISIONS.md:20 EXECUTION NOTE D35-3 — member-name set unchanged, annotation adds no member names |
| T-35-07 | 35-03 | Tampering | high | mitigate | CLOSED | 35-TRIAGE.md §7.1/§7.2 — two-state rulings, zero third state, `PLAN.md:89` discipline quoted;「no confirmed candidates — zero code change」closure; gate recompute: `git diff c6343cd..HEAD -- packages/ example/` = exactly `thumbnail_models.dart` +11/−0 |
| T-35-08 | 35-03 | Denial of Service | medium | mitigate | CLOSED | 35-BASELINE.md Gate 判定 — SI FAIL honest stop-and-report recorded (未调参、未重跑, S2); §8 retest waiver — zero-change branch, baseline numbers = current-tree numbers, no regression object exists |
| T-35-09 | 35-03 | Tampering | high | mitigate | CLOSED | 35-TRIAGE.md §7.1 surgical row — zero surgical rows, no RenderBackend/native/golden-arch touch; golden re-verify run-only anyway (35-04 Task 2); gate recompute: `git diff c6343cd..HEAD -- native/ build/ .github/` = empty |
| T-35-10 | 35-04 | Information Disclosure | medium | mitigate | CLOSED | 35-SECURITY.md §3 honesty note verbatim form (31-SECURITY:54): "It is **NOT a claim that the whole repository is secure**", coverage=partial recorded as-is; §4 forward reference authorizes "引用本分诊" only |
| T-35-11 | 35-04 | Tampering | high | mitigate | CLOSED | 35-SECURITY.md §1 — scan-time tree sha `0f232c6` recorded + lineage proof (`4f6b270..HEAD` product-face diff = empty); scan ran after all deletion/optimization; independently reproduced by gate recompute |
| T-35-12 | 35-04 | Denial of Service | medium | mitigate | CLOSED | 35-04-SUMMARY.md Task 2 — closeout-tree golden run-only `ALL rc=0` (13 render tests) + `sha256sum -c golden-freeze-29.sha256` 15 rows all OK; three-tree accounting in 35-VALIDATION.md; mismatch ⇒ stop discipline |
| T-35-SC | 35-01..04 | Tampering | high | mitigate | CLOSED | Live recompute (first evidence): `git diff c6343cd..HEAD -- '**/pubspec.yaml'` = **0 lines**; `pubspec.lock` = 0 lines; `mockito\|mocktail` grep across all 6 tracked pubspec.yaml = **zero matches** (exit 123); meta ^1.19.0 pre-existing direct dep (35-DECISIONS.md:19) |

## 2. Pubspec Recompute (first evidence, executed live during this audit)

- `git diff c6343cd..HEAD -- '**/pubspec.yaml'` → empty (exit 0, 0 lines); `-- '**/pubspec.lock'` → empty. **Zero dependency change across the phase.**
- `git ls-files '*pubspec.yaml' | xargs grep -nE 'mockito|mocktail'` → no match in any of the 6 tracked files (`pubspec.yaml`, `example/`, `packages/mpv_kit/`, `packages/mpv_kit_libs/`, `packages/mpv_kit_video/`, plus one `.planning` evidence-probe artifact).
- Full change list `c6343cd..HEAD`: 17 `.planning/phases/35-perf/` files (added) + 3 `.planning` root files (modified) + 1 product file (`packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart`, +11/−0, the D35-3 `@visibleForTesting` annotation).

## 3. Scan-Deliverable (PERF-05) Independent Verification

Local sealed artifacts re-verified (not trusted from the document): `~/.mimosa/security-scans/project-019a85669086c9c40c8c3f00/scan-2026-12-18T13-08-18.064Z-af87736e4683/`
- seal.json `digest` = `sha256:1b1f478625236c0cbb19cca76bae17fdfdd1d9a591726034eb871de11745babd` — matches 35-SECURITY.md §1 exactly.
- Artifact sha256 recomputed: manifest `f2bbd3d7…916f97` / findings `fa789da9…0a6aa43` / coverage `880dfb6a…2c9791` — all equal the seal's recorded digests.
- Round-over-round delta mechanically reproduced: 12 findings (round 1 `dcc6866bfa7d`) vs 12 (round 2 `af87736e4683`), identity arrays (findingId+class+location+title, sorted) **byte-equal = true** — zero new, zero disappeared.
- Locations match the triage table 1:1: `defaults.js:382/559/858` (injection ×3) + `TOOLS/*.py` ×8 (path-traversal) + `tools/check_route_probe.py:494` (dev-CLI advisory) — **zero findings in packages/ example/ (product face), both rounds.**

## 4. Unregistered Flags

None. No `## Threat Flags` section exists in any of the four SUMMARYs; product-face delta (11 annotation lines, visibility metadata only — no new entry point, no new dependency, no API member change) introduces no unmapped attack surface.

## 5. Deviations (informational, non-blocking)

1. **T-35-01 sub-item format:** the PLAN's mitigation lists 「每行 flags 三列（protected?/public-API?/test-seam?）」; the ledger carries this substance in per-row classification/exclusion-reason/evidence columns (e.g. "API freeze — barrel-exported", "FP type 3 / CLN-1 FFI-callback class", L3 "CLN-1 test-reference class × public-API wholesale-export face") rather than three dedicated flag columns. Mitigation substance fully present; format variance only.
2. **Hosted CI legs zero-run:** 35-02/35-04 honestly disclose the three-platform hosted legs never ran (branch unpushed; push = user authorization surface) — carried to the P36 release chain by documented handover lines (35-04-SUMMARY handover + Hosted-leg carry-over). Documented process carry-over, not a threat-mitigation gap.
3. **BASELINE §9 PROVISIONAL:** toolchain-attribution note is marked PROVISIONAL pending user confirm — already flagged in-tree; P36 input line registered. No gate impact.

---

*Audit produced by the Phase 35 security gate auditor, 2026-12-18, single dispatch. Read-only audit; the only wri
te is this file. Commit: see `git log --oneline -1` message `docs(35-gates): security gate — SECURED`. Never pushed.
