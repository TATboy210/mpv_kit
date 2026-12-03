---
phase: 28-legal
verified: 2026-12-03T07:26:37Z
status: passed
score: 6/6 must-haves verified
covered_files:
  - ".github/workflows/release.yml"
  - ".planning/phases/27-resz/27-03-SUMMARY.md"
  - ".planning/phases/28-legal/28-01-PLAN.md"
  - ".planning/phases/28-legal/28-01-SUMMARY.md"
  - ".planning/phases/28-legal/28-02-PLAN.md"
  - ".planning/phases/28-legal/28-02-SUMMARY.md"
  - ".planning/phases/28-legal/28-03-PLAN.md"
  - ".planning/phases/28-legal/28-03-SUMMARY.md"
  - ".planning/phases/28-legal/28-04-PLAN.md"
  - ".planning/phases/28-legal/28-04-SUMMARY.md"
  - "NOTICE"
  - "README.md"
  - "docs/reverse-engineering/04-resz-smooth-resize-investigation.md"
  - "packages/mpv_kit/CHANGELOG.md"
  - "packages/mpv_kit/README.md"
  - "packages/mpv_kit/pubspec.yaml"
  - "packages/mpv_kit_libs/CHANGELOG.md"
  - "packages/mpv_kit_libs/lib/src/bundles.dart"
  - "packages/mpv_kit_libs/pubspec.yaml"
  - "packages/mpv_kit_video/CHANGELOG.md"
  - "packages/mpv_kit_video/pubspec.yaml"
covered_digest: "v4:sha256:4c86a8df40c6504eff4ba01780df06e251a0fff4171c29394b0ceb06c9342675"
behavior_unverified: 0
overrides_applied: 0
decision_coverage:
  honored: 3
  total: 3
  not_honored: []
code_review_gate: "NOT_APPLICABLE (compliance, documentation, and release-action phase; zero product logic diff; bundles.dart is tool-generated SHA-256 pin data)"
mimosa_security_scan:
  status: "completed_and_sealed"
  scan_id: "scan-2026-12-02T17-56-34.133Z-6c552b82364e"
  report_path: "C:/Users/REDACTED/.mimosa/security-scans/project-019a85669086c9c40c8c3f00/scan-2026-12-02T17-56-34.133Z-6c552b82364e/report.md"
  verdict_effect: "none"
  advisories_total: 12
  advisories_in_shipped_surfaces: 0
  advisories_queued_phase_29: 1
---

# Phase 28: LEGAL 合规与发布 Verification Report

**Phase Goal:** 许可合规清偿与发布：Anime4K MIT 署名入 NOTICE、README 虚假许可声明修正、RE 姿态文档固化（含对 Phase 27 notes 的审查门）；全部门禁绿后 GitHub Release（bundle 重新 pin + SHA256SUMS 自证）与 pub.dev 三包发布，每个对外发布动作用户逐次批准。
**Verified:** 2026-12-03T07:26:37Z
**Status:** passed
**Re-verification:** No — initial verification

**Code Review Gate Ruling:** **NOT APPLICABLE** — Phase 28 is a compliance, documentation, and release-action phase with zero product logic changes. Across `8b40341..HEAD`, the protected surface (`packages/mpv_kit_video/src`, `native/tests`, `native/patches`, `native/mpv`) has `0` lines of diff, and product source directories (`packages/*/lib`, `packages/*/src`, `packages/*/windows`, `packages/*/linux`, `packages/*/macos`, `native/`) have `0` lines of logic diff — the sole file under `packages/*/lib/` touched in Phase 28 is `packages/mpv_kit_libs/lib/src/bundles.dart`, containing only tool-generated `v0.1.8` SHA-256 bundle pins from `dart run tools/pin_bundles.dart v0.1.8` and matching doc comments (verified via `tools/pin_bundles.dart --check` and `bundle_test.dart` 27/27). `.github/workflows/release.yml` touched only 2 header comment lines (`#`), zero functional YAML lines. This goal-backward compliance and release verification serves as the phase gate.

**Independent Verification Statement:** No `SUMMARY.md` claims were taken on faith. The verifier directly read all Phase 28 deliverables (`NOTICE`, `packages/mpv_kit/README.md`, `.github/workflows/release.yml`, `.planning/phases/28-legal/28-RE-POSTURE.md`, `packages/mpv_kit_video/assets/anime4k/LICENSE`, `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt`, `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`, `.planning/phases/27-resz/27-03-SUMMARY.md`, `packages/mpv_kit_libs/lib/src/bundles.dart`, all three `pubspec.yaml`/`CHANGELOG.md` files, and the sealed Mimosa scan report), re-ran `sha256sum -c MANIFEST.txt`, `tools/pin_bundles.dart --check`, `tools/check_consistency.dart`, `dart test test/bundle_test.dart`, all P1–P5/D-01/D-06 git hygiene checks, live GitHub queries (`gh release view v0.1.8`, `gh release list`, `gh run view 47044800893`, live `SHA256SUMS` curl), live `pub.dev` API queries for all three packages, and `gsd-tools` artifact/key-link/commit/fingerprint queries.

---

## Goal Achievement

### Observable Truths (ROADMAP SC1–SC4 + Merged Plan Must-Haves)

| # | Truth | Source | Status | Evidence |
|---|-------|--------|--------|----------|
| 1 | **SC1 / LEGAL-01 — Anime4K v4.0.1 MIT 署名入 `NOTICE` 且随 shader 分发的 LICENSE/清单核对通过** | ROADMAP SC1; 28-02 Truth #1 | VERIFIED | `NOTICE` lines 47–51 (commit `6fcfbe2`) contain the Anime4K v4.0.1 bullet citing `Copyright (c) 2019 bloc97`, `MIT License`, `packages/mpv_kit_video/assets/anime4k/LICENSE`, and `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` (`Anime4K`=1, `Copyright (c) 2019 bloc97`=1, `LICENSE` path=1; lines 1–45 intact). Read-only re-check of `packages/mpv_kit_video/assets/anime4k/LICENSE` confirms verbatim MIT License with `Copyright (c) 2019 bloc97`; `(cd packages/mpv_kit_video/assets/anime4k && sha256sum -c MANIFEST.txt)` returned `15/15 OK` (14 `.glsl` files + `./LICENSE`). |
| 2 | **SC2 / LEGAL-02 — `packages/mpv_kit/README.md` 虚假 LGPL 声明修正为指向 `NOTICE`（D-02）；`.github/workflows/release.yml` 过期审计注释清理** | ROADMAP SC2; 28-01 Truths #1–#2 | VERIFIED | `packages/mpv_kit/README.md` line 200 (commit `14d7771`) reads: `MIT for the Dart packages; prebuilt libmpv binaries distributed by mpv_kit are GPL-3.0-or-later — see [NOTICE](https://github.com/TATboy210/mpv_kit/blob/main/NOTICE) for the full license inventory.` Independent grep: `LGPL`=0, `GPL-3.0-or-later`=1, `NOTICE`=1 (single-sentence pointer per D-02). `git diff 8b40341..HEAD -- .github/workflows/release.yml` confirms ONLY lines 11–12 comment text changed (`no GPL libraries`=0; line 1 `Release tier: redistributable GPL-3.0+` preserved; zero functional YAML changes). |
| 3 | **SC3 / LEGAL-03 + D-01/D-03 — RE 姿态文档仅本地落地（绝不入库）并作为审查门执行：Phase 27 notes 经用户 D-03 抽查批准后才恢复/提交** | ROADMAP SC3; 28-01 Truth #3; 28-02 Truths #2–#4 | VERIFIED | `.planning/phases/28-legal/28-RE-POSTURE.md` exists locally (68 lines), formalizes all 3 LEGAL-03 postures, all 5 user-signed P1–P5 red lines (`P[1-5]` lines=10), and all 5 machine verification gates; `git ls-files .planning/phases/28-legal/28-RE-POSTURE.md` = `0` lines (D-01 honored). D-03 spot-check approval (`approve`, 2026-12-03) recorded in `28-02-SUMMARY.md` prior to commit `c1df22d`, which restored full §1–§8 of `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` (lines 4 and 435 updated to approved status) and `.planning/phases/27-resz/27-03-SUMMARY.md` (lines 44 and 125 updated), followed by deletion of `refs/heads/local/resz-report-full` (`git show-ref` exit non-zero). All machine gates pass: pseudocode hits=0, tracked binaries/Ghidra=0, `resz-evidence` tracked=0. |
| 4 | **SC4a / REL-01 — 用户明确批准后发布 GitHub Release `v0.1.8`（stable，8 资产，SHA256SUMS 7/7 自证）并工具化重钉 `bundles.dart`（`v0.1.8`）** | ROADMAP SC4; 28-03 Truths #1–#4 | VERIFIED | All 3 `packages/*/pubspec.yaml` bumped to `0.1.8` (`81c828c`) with exactly 1 `## 0.1.8` heading in each `CHANGELOG.md`; root `README.md` status line aligned (`35a2025`, `tools/check_consistency.dart` 13/13 OK). Following user approval `approve-stable`, annotated tag `v0.1.8` (`91fbc5a` -> `35a2025`, created `2026-12-03T05:44:33Z`) triggered CI run `47044800893` (7/7 jobs `success`: 6 platform targets + `publish`). Live `gh release view v0.1.8` confirms `isDraft: false`, `isPrerelease: false`, `publishedAt: 2026-12-03T06:33:14Z`, 8 assets (`6 bundles + sources-v0.1.8.tar.gz + SHA256SUMS`). Live `SHA256SUMS` matches GitHub asset `digest` fields 7/7 bit-for-bit and `bundles.dart` 6/6 bit-for-bit. Following separate user approval `approve-push`, `5518f03` (`2026-12-03T06:45:44Z`) pinned `bundles.dart` via `tools/pin_bundles.dart` and pushed to `origin/feat/mpv-master-upgrade`; live `tools/pin_bundles.dart --check` returns `PINS OK tag=v0.1.8 targets=6` and `bundle_test.dart` passes `27/27`. |
| 5 | **SC4b / REL-02 — `REL-01` pin 前置绿 + 三包 `dry-run` 零警告后，用户批准并按依赖顺序发布 pub.dev 三包 `0.1.8`** | ROADMAP SC4; 28-04 Truths #1–#4 | VERIFIED | Live `https://pub.dev/api/packages/<pkg>` independently verified for all 3 packages: `mpv_kit` `0.1.8` (`published: 2026-12-03T07:10:44.636589Z`, sha256 `ad5af8a3...17845`), `mpv_kit_libs` `0.1.8` (`published: 2026-12-03T07:11:47.418345Z`, sha256 `4af6932a...d2978`), `mpv_kit_video` `0.1.8` (`published: 2026-12-03T07:12:44.864307Z`, sha256 `4297dffd...2d68d`). Strict chronological order proven by UTC timestamps: Release `v0.1.8` (`06:33:14Z`) < pin push `5518f03` (`06:45:44Z`) < `mpv_kit` (`07:10:44Z`) < `mpv_kit_libs` (`07:11:47Z`) < `mpv_kit_video` (`07:12:44Z`). User approval (`approve-all-three` after dry-run review) recorded in `28-04-SUMMARY.md`. |
| 6 | **发布门禁审计与保护面零触碰 — 零未获批准的对外动作；所有对外动作均有前置批准记录；保护面 diff = 0** | ROADMAP §28 发布门禁; 28-01..04 Prohibitions | VERIFIED | `git tag -l --sort=-creatordate` and `gh release list` confirm `v0.1.8` is the ONLY tag/release created since `v0.1.6-pre` (2026-11-30). Every external action (`feat/mpv-master-upgrade` push + `v0.1.8` tag + stable promotion, `5518f03` pin push, and 3 pub.dev publishes) maps 1:1 to a recorded user approval (`approve-stable`, `approve-push`, `approve-all-three`; plus `approve` for D-03 internal release gate). Zero unapproved pushes, tags, releases, or publishes occurred. `git diff 8b40341..HEAD -- packages/mpv_kit_video/src native/tests native/patches native/mpv` = `0` lines; working tree protected diff = `0` lines. |

**Score:** 6/6 must-haves verified (0 behavior_unverified; 0 overrides_applied).

---

### Decision Coverage (CONTEXT.md D-01..D-03)

| Decision | Requirement | Status | Evidence |
|----------|-------------|--------|----------|
| **D-01** | RE posture governance doc lives locally in `.planning/` only; NEVER staged, committed, or published | HONORED | `.planning/phases/28-legal/28-RE-POSTURE.md` exists locally (68 lines); `git ls-files .planning/phases/28-legal/28-RE-POSTURE.md` returns `0` lines; absent from all commits in `8b40341..HEAD`. |
| **D-02** | `packages/mpv_kit/README.md` false LGPL claim replaced by a single sentence pointing to `NOTICE` (MIT packages; GPL-3.0-or-later binaries; no inlined third-party list) + clean `release.yml` stale comment | HONORED | `packages/mpv_kit/README.md:200` is a single sentence citing MIT packages, GPL-3.0-or-later binaries, and linking to `NOTICE`; `.github/workflows/release.yml:11` stale `no GPL libraries` phrase removed with zero functional YAML edits (`14d7771`). |
| **D-03** | LEGAL-01 spot-check of load-bearing sections (§3, §7, §8 + summary of remaining sections) precedes restore of §4–§8 + `27-03-SUMMARY.md`, 4 wording fixes, and deletion of `local/resz-report-full` | HONORED | User `approve` recorded in `28-02-SUMMARY.md` Task 2 before commit `c1df22d` restored §4–§8 + `27-03-SUMMARY.md` and fixed all 4 lines (report lines 4 & 435; SUMMARY lines 44 & 125); `refs/heads/local/resz-report-full` deleted only after durable commit (`git show-ref` exit non-zero). |

---

### Release-Gate & External Action Audit Trail (UTC Chronology)

| Seq | UTC Timestamp | Action | External? | Preceding User Approval | Evidence |
|-----|---------------|--------|-----------|-------------------------|----------|
| 1 | `2026-12-02T17:24:36Z` | Commit `14d7771`: README D-02 pointer + `release.yml` comment cleanup; local `28-RE-POSTURE.md` | No (local only) | N/A | `28-01-SUMMARY.md` |
| 2 | `2026-12-02T17:29:43Z` | Commit `6fcfbe2`: Anime4K v4.0.1 MIT bullet appended to `NOTICE` | No (local only) | N/A | `28-02-SUMMARY.md` |
| 3 | `2026-12-02T17:36:33Z` | Commit `c1df22d`: Restore Phase 27 report §4–§8 + `27-03-SUMMARY.md`, 4 wording fixes, delete `local/resz-report-full` | Gate (local commit unlocking release) | **`approve`** (D-03 spot-check gate via AskUserQuestion, 2026-12-03) | `28-02-SUMMARY.md` Task 2 |
| 4 | `2026-12-02T17:48:35Z` – `2026-12-03T05:41:47Z` | Commits `81c828c` (3 package bumps to `0.1.8` + CHANGELOGs) & `35a2025` (root README consistency fix -> 13/13) | No (local only) | N/A | `28-03-SUMMARY.md` Task 1 |
| 5 | `2026-12-03T05:44:33Z` – `06:33:14Z` | Push `feat/mpv-master-upgrade`, create/push annotated tag `v0.1.8` (`91fbc5a` -> `35a2025`), CI run `47044800893` (7/7 green), publish 8 assets, promote stable (`--prerelease=false`) | **Yes (GitHub)** | **`approve-stable`** (Task 2 checkpoint via AskUserQuestion, 2026-12-03) | `28-03-SUMMARY.md` Task 2; `gh release view v0.1.8`; `gh run view 47044800893` |
| 6 | `2026-12-03T06:45:44Z` | Commit & push `5518f03`: `tools/pin_bundles.dart v0.1.8` (`bundles.dart`) -> `origin/feat/mpv-master-upgrade` | **Yes (GitHub push)** | **`approve-push`** (Task 3 checkpoint via AskUserQuestion, 2026-12-03) | `28-03-SUMMARY.md` Task 3; `origin/feat/mpv-master-upgrade` == `5518f03` |
| 7 | `2026-12-03T07:10:44Z` | Publish `mpv_kit 0.1.8` to `pub.dev` (Step 1/3) | **Yes (pub.dev)** | **`approve-all-three`** (Task 2 checkpoint via AskUserQuestion after dry-run review, 2026-12-03; user-authorized batch token executed in strict dependency order with per-upload API check) | `28-04-SUMMARY.md`; live `pub.dev` API (`ad5af8a3...17845`) |
| 8 | `2026-12-03T07:11:47Z` | Publish `mpv_kit_libs 0.1.8` to `pub.dev` (Step 2/3, 63s after `mpv_kit`, 26m after `5518f03` pin) | **Yes (pub.dev)** | **`approve-all-three`** (same recorded user approval) | `28-04-SUMMARY.md`; live `pub.dev` API (`4af6932a...d2978`) |
| 9 | `2026-12-03T07:12:44Z` | Publish `mpv_kit_video 0.1.8` to `pub.dev` (Step 3/3, 57s after `mpv_kit_libs`) | **Yes (pub.dev)** | **`approve-all-three`** (same recorded user approval) | `28-04-SUMMARY.md`; live `pub.dev` API (`4297dffd...2d68d`) |

**Audit Conclusion:** Zero unapproved external actions occurred. Strict `REL-01 -> REL-02` ordering and strict `mpv_kit -> mpv_kit_libs -> mpv_kit_video` dependency ordering hold by immutable Git, GitHub, and pub.dev UTC timestamps.

---

### Mimosa Security Scan Disposition

- **Scan ID:** `scan-2026-12-02T17-56-34.133Z-6c552b82364e` (depth: `deep`, created `2026-12-02T17:56:34.133Z`, sealed).
- **Report Path:** `C:/Users/REDACTED/.mimosa/security-scans/project-019a85669086c9c40c8c3f00/scan-2026-12-02T17-56-34.133Z-6c552b82364e/report.md`
- **Verdict Effect:** `none` (0 business-logic candidates; 12 static advisories total; **0 in shipped Dart packages or libmpv bundles**).
- **Itemized Disposition (security scan debt cleared):**
  - **3 advisories — `native/mpv/player/javascript/defaults.js` (lines 382, 559, 858):** Vendored upstream mpv JavaScript runtime. **Not compiled or shipped** — independently confirmed at `native/build/build.sh:106` (`-Dlua=disabled -Djavascript=disabled -Drubberband=disabled`). No action needed.
  - **8 advisories — `native/mpv/TOOLS/*.py` (`dylib_unhell.py:260,306`, `docutils-wrapper.py:33`, `file2string.py:44`, `gen-interface-changes.py:83`, `gen-mpv-desktop.py:47`, `matroska.py:504,506`):** Vendored upstream mpv developer/build scripts. **Not distributed** in Dart packages or libmpv release bundles. No action needed (upstream vendor surface is protected).
  - **1 advisory — `tools/check_route_probe.py:431` (CLI argument flowing to path sink):** Local developer verification script, **not distributed** in `pub.dev` packages or release bundles. **Queued to Phase 29 (`BUGCLN`)** for defect triage (`fixed` / `wontfix` with rationale).

---

### Required Artifacts (Three-Level Verification)

| Artifact | Expected | Exists | Substantive | Wired / Cross-Referenced | Status | Details |
|----------|----------|--------|-------------|--------------------------|--------|---------|
| `packages/mpv_kit/README.md` | Accurate single-sentence license pointer to `NOTICE` (D-02) | YES | YES (201 lines, `LGPL`=0, `GPL-3.0-or-later`=1) | YES (links to `NOTICE`) | VERIFIED | `gsd-tools verify.artifacts` passed (28-01). |
| `.github/workflows/release.yml` | Clean header comment matching GPL-3.0+ release tier | YES | YES (lines 1 & 11–12 consistent; `no GPL libraries`=0) | YES (triggered & ran 7/7 green on tag `v0.1.8`) | VERIFIED | `gsd-tools verify.artifacts` passed (28-01). |
| `.planning/phases/28-legal/28-RE-POSTURE.md` | Local-only RE posture governance doc (LEGAL-03 / D-01, untracked) | YES | YES (68 lines; 3 postures + P1–P5 + 5 runnable gates) | YES (`git ls-files` == 0 per D-01) | VERIFIED | Independently read and git-checked. |
| `NOTICE` | Anime4K v4.0.1 MIT attribution bullet citing `Copyright (c) 2019 bloc97` | YES | YES (51 lines; lines 47–51 added, 1–45 intact) | YES (points to bundled `LICENSE` & `MANIFEST.txt`) | VERIFIED | `gsd-tools verify.artifacts` passed (28-02). |
| `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` | Approved full §1–§8 behavioral-spec report with updated status wording | YES | YES (437 lines, §1–§8 complete, 0 pseudocode) | YES (tracked & clean at HEAD; lines 4 & 435 updated) | VERIFIED | `gsd-tools verify.artifacts` passed (28-02). |
| `.planning/phases/27-resz/27-03-SUMMARY.md` | Restored summary with corrected push-gate wording | YES | YES (135 lines; lines 44 & 125 updated) | YES (tracked & clean at HEAD) | VERIFIED | `gsd-tools verify.artifacts` passed (28-02). |
| `packages/mpv_kit/pubspec.yaml` & `CHANGELOG.md` | Version `0.1.8` + single `## 0.1.8` heading | YES | YES (`version: 0.1.8`; 1 heading) | YES (shipped on `pub.dev` as `mpv_kit 0.1.8`) | VERIFIED | `gsd-tools verify.artifacts` passed (28-03). |
| `packages/mpv_kit_libs/pubspec.yaml` & `CHANGELOG.md` | Version `0.1.8` + single `## 0.1.8` heading | YES | YES (`version: 0.1.8`; 1 heading) | YES (shipped on `pub.dev` as `mpv_kit_libs 0.1.8`) | VERIFIED | `gsd-tools verify.artifacts` passed (28-03). |
| `packages/mpv_kit_video/pubspec.yaml` & `CHANGELOG.md` | Version `0.1.8` + single `## 0.1.8` heading | YES | YES (`version: 0.1.8`; 1 heading) | YES (shipped on `pub.dev` as `mpv_kit_video 0.1.8`) | VERIFIED | `gsd-tools verify.artifacts` passed (28-03). |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | Tool-generated `v0.1.8` bundle SHA-256 pins | YES | YES (`bundleTag = 'v0.1.8'`; 6 digests) | YES (`pin_bundles --check` OK; `bundle_test` 27/27) | VERIFIED | `gsd-tools verify.artifacts` passed (28-03). |
| `.planning/phases/28-legal/28-04-SUMMARY.md` | Dry-run & pub.dev publish audit trail | YES | YES (106 lines; SHA-256s match live API 3/3) | YES (cross-verified against live `pub.dev` API) | VERIFIED | `gsd-tools verify.artifacts` passed (28-04). |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `packages/mpv_kit/README.md` | `NOTICE` | Markdown link in `## License` (line 200) | WIRED | `gsd-tools verify.key-links` (28-01): `verified: true`. |
| `NOTICE` | `packages/mpv_kit_video/assets/anime4k/LICENSE` | MIT attribution bullet (lines 47–51) | WIRED | `gsd-tools verify.key-links` (28-02): `verified: true`; 15/15 `MANIFEST.txt` sha256 verified. |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | `tools/pin_bundles.dart` | `dart run tools/pin_bundles.dart v0.1.8` & `--check` | WIRED | `gsd-tools verify.key-links` (28-03): `verified: true`; live `--check` outputs `PINS OK tag=v0.1.8 targets=6`. |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | `packages/mpv_kit_libs/pubspec.yaml` | Published `mpv_kit_libs 0.1.8` carries `v0.1.8` pins | WIRED | `gsd-tools verify.key-links` (28-04): `verified: true`; `5518f03` (`06:45:44Z`) preceded `pub.dev` upload (`07:11:47Z`). |

---

### Data-Flow Trace (Level 4 — Supply-Chain Digest Integrity)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| GitHub Release `v0.1.8` `SHA256SUMS` | 7 archive SHA-256 digests | CI run `47044800893` `publish` job | Yes — matches GitHub asset `digest` metadata 7/7 bit-for-bit | FLOWING |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | `bundleTag` & `bundleSha256` (6 targets) | `tools/pin_bundles.dart v0.1.8` reading live `SHA256SUMS` | Yes — matches live `SHA256SUMS` 6/6 bit-for-bit; `pin_bundles --check` green | FLOWING |
| `pub.dev` published `mpv_kit* 0.1.8` | `latest.version` & `archive_sha256` | `https://pub.dev/api/packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}` | Yes — live API returns `0.1.8` for all 3 packages matching recorded digests | FLOWING |

---

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Anime4K asset integrity | `(cd packages/mpv_kit_video/assets/anime4k && sha256sum -c MANIFEST.txt)` | 14 `.glsl` + `./LICENSE` = 15/15 `OK` | PASS |
| Bundle pin integrity vs live GitHub Release | `dart run tools/pin_bundles.dart --check` | `PINS OK tag=v0.1.8 targets=6` | PASS |
| Repo consistency invariants | `dart run tools/check_consistency.dart` | `13/13 ok` — `CONSISTENCY: all invariants hold` | PASS |
| Bundle loader unit suite | `(cd packages/mpv_kit_libs && dart test test/bundle_test.dart)` | `27/27 All tests passed!` | PASS |
| Live GitHub Release `v0.1.8` | `gh release view v0.1.8 --json ...` + `curl .../SHA256SUMS` | `isDraft: false`, `isPrerelease: false`, 8 assets, 7/7 digest match | PASS |
| Live `pub.dev` 3-package state | `curl -fsSL https://pub.dev/api/packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}` | All 3 `latest.version == "0.1.8"`, published in dependency order `07:10:44Z -> 07:11:47Z -> 07:12:44Z` | PASS |
| Commit ancestry validation | `gsd_run query verify.commits 14d7771 ... 0376fb5` | `all_valid: true` (`10/10`) | PASS |

---

### Probe Execution

No phase probes declared (`scripts/*/tests/probe-*.sh` absent; none referenced in Phase 28 plans or summaries).

---

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| `LEGAL-01` | `28-02-PLAN.md` | Anime4K MIT 合规（LICENSE + 版权署名随 shader 分发；NOTICE 更新）+ Phase 27 notes D-03 审查门 | SATISFIED | `NOTICE:47-51` (`6fcfbe2`), `MANIFEST.txt` 15/15 OK, D-03 approved & restored (`c1df22d`), `local/resz-report-full` deleted. |
| `LEGAL-02` | `28-01-PLAN.md` | `packages/mpv_kit/README.md` 虚假 LGPL 声明修正；`.github/workflows/release.yml` 过期注释清理 | SATISFIED | `README.md:200` (`LGPL`=0, `GPL-3.0-or-later`=1, `NOTICE`=1), `release.yml:11` (`no GPL libraries`=0), commit `14d7771`. |
| `LEGAL-03` | `28-01-PLAN.md` | RE 姿态文档（本地固化三项红线 + P1–P5 + 机器门，绝不入库） | SATISFIED | `.planning/phases/28-legal/28-RE-POSTURE.md` exists locally (68 lines), `git ls-files` == 0 (D-01), all 5 compliance gates pass. |
| `REL-01` | `28-03-PLAN.md` | 全门禁绿后 GitHub Release `v0.1.8`（bundle 重新 pin + SHA256SUMS 自证） | SATISFIED | Release `v0.1.8` stable (`isPrerelease: false`), run `47044800893` 7/7 green, 8 assets, 7/7 SHA256SUMS match, `bundles.dart` tool-pinned & pushed (`5518f03`, `PINS OK tag=v0.1.8 targets=6`). |
| `REL-02` | `28-04-PLAN.md` | pub.dev 三包发布（先 dry-run，逐次批准，依赖顺序） | SATISFIED | All 3 dry-runs exit 0 (0 warnings); user approved (`approve-all-three`); live `pub.dev` API confirms `mpv_kit`, `mpv_kit_libs`, `mpv_kit_video` all at `0.1.8` in strict dependency order. |

**Orphaned requirements:** None (5/5 Phase 28 requirements claimed and satisfied).

---

### Anti-Patterns & Informational Notes

| File / Surface | Line / Ref | Pattern | Severity | Impact |
|----------------|------------|---------|----------|--------|
| All 12 modified Phase 28 files | — | Debt-marker scan (`TBD`, `FIXME`, `XXX`, `TODO`, `HACK`, `PLACEHOLDER`) | None (0 hits) | Clean. |
| GitHub Release `v0.1.8` | `gh release list` | `isPrerelease: false` (stable), while GitHub's `Latest` badge remains on `v0.1.5` because `gh release edit v0.1.8 --prerelease=false` was run without `--latest` | Info | No functional impact (`mpv_kit_libs` fetches by explicit `bundleTag = 'v0.1.8'`, never `/releases/latest`). Maintainer may optionally run `gh release edit v0.1.8 --latest` if desired. |
| `.planning/ROADMAP.md` & `.planning/REQUIREMENTS.md` | Pre-closeout checkboxes | `28-04-PLAN.md` still `- [ ]` (`3/4 plans executed`) and `LEGAL-01..03`, `REL-02`, `RESZ-04` still `- [ ]` / `Pending` | Info | Normal pre-verification bookkeeping; orchestrator updates on Phase 28 closeout. |

---

### Human Verification Required

None — all 4 human-decision checkpoints in Phase 28 (`approve` for D-03 spot-check, `approve-stable` for GitHub Release `v0.1.8`, `approve-push` for `bundles.dart` pin push, and `approve-all-three` for pub.dev publication) were explicitly resolved by the user during execution and verified against live Git, GitHub, and pub.dev state.

---

### Gaps Summary

No gaps found. All 4 ROADMAP Success Criteria (SC1–SC4), all 3 implementation decisions (D-01..D-03), all 5 Phase 28 requirements (`LEGAL-01..03`, `REL-01..02`), all release-gate audit invariants, and the Mimosa security scan disposition are verified green. Phase 28 goal is achieved.

---

_Verified: 2026-12-03T07:26:37Z_
_Verifier: Claude (gsd-verifier)_
