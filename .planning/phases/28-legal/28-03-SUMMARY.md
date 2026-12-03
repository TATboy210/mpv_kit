---
phase: 28-legal
plan: 03
subsystem: release
tags: [release, rel-01, github-release, v0.1.8, sha256sums, bundles-pin, pubspec, changelog]

requires:
  - phase: 28-legal
    provides: "Plans 28-01 and 28-02 LEGAL-01/02/03 compliance gates closed"
provides:
  - "All 3 packages (mpv_kit, mpv_kit_libs, mpv_kit_video) bumped to version 0.1.8 with updated CHANGELOG.md entries"
  - "Stable GitHub Release v0.1.8 at 35a2025 with all 6 platform bundles + sources-v0.1.8.tar.gz + SHA256SUMS cryptographically verified"
  - "packages/mpv_kit_libs/lib/src/bundles.dart tool-pinned to v0.1.8 via tools/pin_bundles.dart, verified with --check, and pushed to origin/feat/mpv-master-upgrade"
affects: [28-04, rel-02]

tech-stack:
  added: []
  patterns:
    - "Per-action approval-gated external release (tag push and pin push separately approved)"
    - "Zero-file-edit stable promotion via gh release edit --prerelease=false"
    - "Tool-generated bundle SHA-256 pinning (tools/pin_bundles.dart v0.1.8 + --check)"

key-files:
  created: []
  modified:
    - packages/mpv_kit/pubspec.yaml
    - packages/mpv_kit/CHANGELOG.md
    - packages/mpv_kit_libs/pubspec.yaml
    - packages/mpv_kit_libs/CHANGELOG.md
    - packages/mpv_kit_video/pubspec.yaml
    - packages/mpv_kit_video/CHANGELOG.md
    - README.md
    - packages/mpv_kit_libs/lib/src/bundles.dart

key-decisions:
  - "User approved Task 2 checkpoint with decision approve-stable (2026-12-03) after pre-tag amendment commit 35a2025 bumped root README.md status line to 0.1.8 (13/13 check_consistency.dart invariants holding)"
  - "Tagged v0.1.8 at amended HEAD 35a2025c0fa0481ac79e99551286123c4320770d instead of 81c828c"
  - "Promoted GitHub Release v0.1.8 from prerelease to stable via gh release edit --prerelease=false with zero edits to .github/workflows/release.yml"
  - "User separately approved Task 3 checkpoint with decision approve-push (2026-12-03); generated v0.1.8 bundle pins exclusively via tools/pin_bundles.dart, verified --check (PINS OK tag=v0.1.8 targets=6), committed (5518f03), and pushed to origin/feat/mpv-master-upgrade"

requirements-completed: [REL-01]

# Metrics
duration: ~60min (including CI run 47044800893)
completed: 2026-12-03
status: complete
actuals:
  tokens: 28000
  tasks: 3
  commits: 3
plan_head_before: 0d1c2914d11d7f0fd43a6f3e344692d3d68eb703
plan_head_after: 5518f03440b2edafb22b7e9fa4b5ea5117890288
---

# Phase 28 Plan 03: REL-01 Version Bump, GitHub Release v0.1.8 & Bundle Pin Summary

**Bumped all three `mpv_kit` packages to `0.1.8`, published and cryptographically verified stable GitHub Release `v0.1.8` from amended HEAD `35a2025` (CI run `47044800893` all 7/7 jobs green, 8 assets, `sha256sum -c SHA256SUMS` 7/7 OK), and pinned `packages/mpv_kit_libs/lib/src/bundles.dart` to `v0.1.8` via `tools/pin_bundles.dart` (`5518f03`, `PINS OK tag=v0.1.8 targets=6`), completing REL-01 strictly before REL-02.**

## Task Status

| Task | Name | Status | Commit / Artifact |
| ---- | ---- | ------ | ----------------- |
| 1 | Bump 3 packages to `0.1.8` and update `CHANGELOG.md` files (`23c49f7` precedent) | Complete | `81c828c` (plus pre-tag amendment `35a2025` fixing root `README.md` status line) |
| 2 | Approval-Gated GitHub Release `v0.1.8` (Tag Push, Asset Verification & Stable Promotion) | Complete | User decision: `approve-stable` (2026-12-03); branch `feat/mpv-master-upgrade` pushed (`b305e8c..35a2025`, 9 commits); annotated tag `v0.1.8` -> `35a2025`; CI run `47044800893` 7/7 green; Release `v0.1.8` verified & promoted (`prerelease: false`) |
| 3 | Pin `bundles.dart` to `v0.1.8` via `tools/pin_bundles.dart` & Approval-Gated Pin Push | Complete | User decision: `approve-push` (2026-12-03); `5518f03` (`chore(28-03): pin mpv_kit_libs bundles to v0.1.8`) pushed to `origin/feat/mpv-master-upgrade`; `PINS OK tag=v0.1.8 targets=6`, `bundle_test` 27/27, `flutter analyze` 0 issues |

## User Approval Audit Trail

1. **Task 2 (`approve-stable`, 2026-12-03):** User explicitly approved pushing `feat/mpv-master-upgrade` (9 commits including README amendment `35a2025`), creating and pushing annotated tag `v0.1.8` at `35a2025c0fa0481ac79e99551286123c4320770d`, verifying all 8 assets and `SHA256SUMS`, and promoting Release `v0.1.8` to stable via `gh release edit v0.1.8 --prerelease=false` with zero edits to `.github/workflows/release.yml`.
2. **Task 3 (`approve-push`, 2026-12-03):** User explicitly approved running `dart run tools/pin_bundles.dart v0.1.8`, updating doc comments in `packages/mpv_kit_libs/lib/src/bundles.dart`, verifying `--check` + `bundle_test.dart` + `flutter analyze`, committing (`5518f03`), and pushing to `origin/feat/mpv-master-upgrade`.

## Amendment Recorded (Pre-Tag)

- **Root README consistency fix (`35a2025`):** During Task 2 pre-flight checks, `dart run tools/check_consistency.dart` surfaced a pre-existing failure (`mpv-version-readme-foreign`: root `README.md` line 8 still listed `0.1.5`). Before tagging, commit `35a2025` (`docs(28-03): bump root README status line to 0.1.8`) landed on `feat/mpv-master-upgrade`, bringing `tools/check_consistency.dart` to `13/13` (`CONSISTENCY: all invariants hold`).
- **Updated tag target:** Per explicit user amendment, annotated tag `v0.1.8` was created at `35a2025c0fa0481ac79e99551286123c4320770d` (9 commits pushed: `b305e8c..35a2025`), replacing the initial pre-amendment candidate `81c828c`.

## GitHub Release `v0.1.8` Verification Record

- **Release URL:** `https://github.com/TATboy210/mpv_kit/releases/tag/v0.1.8`
- **Workflow run:** `https://github.com/TATboy210/mpv_kit/actions/runs/47044800893` (all 7 jobs `success`):
  - `linux (ubuntu-24.04, linux-x64)` (`144041802552`) — `success`
  - `linux (ubuntu-24.04-arm, linux-arm64)` (`144041802543`) — `success`
  - `macos (macos-15, macos-arm64)` (`144041802518`) — `success`
  - `macos (macos-15-intel, macos-x64)` (`144041802593`) — `success`
  - `windows (windows-2025, CLANG64, windows-x64, nasm:p)` (`144041802209`) — `success`
  - `windows (windows-11-arm, CLANGARM64, windows-arm64)` (`144041802574`) — `success`
  - `publish` (`144061975867`) — `success`
- **Asset count:** `8` (6 target bundles + `sources-v0.1.8.tar.gz` + `SHA256SUMS`)
- **Local `sha256sum -c SHA256SUMS` verification (downloaded to clean temp dir, deleted after check):** `7/7 OK`, matching GitHub Release API digests bit-for-bit:
  - `libmpv-linux-arm64.tar.gz`: `775fb22721424de3fbfc465a1cf9c40ef141025e5077013fc5d4461c5aaf55d5` (16,967,911 bytes)
  - `libmpv-linux-x64.tar.gz`: `3f9f9a018f328a35275ca4e85baeb96af8017f7ea49e313aa5357bcc8d17bbc0` (17,880,184 bytes)
  - `libmpv-macos-arm64.tar.gz`: `30bb9734b63ecf85348b49862d22dd65aac8405a605cf3821454fcb9527efe37` (16,863,911 bytes)
  - `libmpv-macos-x64.tar.gz`: `d16817ca087b52b9138505499cab7e61adcc3fda0abd7e52ce7da7116bdcadd3` (18,843,221 bytes)
  - `libmpv-windows-arm64.tar.gz`: `900b9bc92a06e2538f6a586ab59c95dc48e841b4472cdb3216032f6bdd325ea8` (23,922,805 bytes)
  - `libmpv-windows-x64.tar.gz`: `ff492c8ccb2b909fb115c4b96fb32b883f3d66161e00b8eba81dea67937712d8` (26,084,398 bytes)
  - `sources-v0.1.8.tar.gz`: `8663b1bc0a3af908519051e48c4e30bf00bc0f2ad5004dd1dd4ee0989c534ced` (11,654,348 bytes)
  - `SHA256SUMS`: `8e936e8fca9b44937e28953d8e580a8d8931f7d5bb22c3e598f21ffee2473325` (638 bytes)
- **Stable promotion:** Executed `gh release edit v0.1.8 --prerelease=false --notes "..."`; post-edit `gh release view v0.1.8` confirms `prerelease: false`. Zero changes made to `.github/workflows/release.yml`.

## Task 3 Bundle Pin Verification Record

- **Generation:** `HTTPS_PROXY=http://127.0.0.1:7897 dart run tools/pin_bundles.dart v0.1.8` -> `pinned 6 bundles of v0.1.8` (zero hand-edited SHA-256 values).
- **Doc comments:** Updated `packages/mpv_kit_libs/lib/src/bundles.dart` lines 11–17 and 26–27 from `v0.1.6-pre` to `v0.1.8`, dropping the prerelease promotion note.
- **Verification:**
  - `HTTPS_PROXY=http://127.0.0.1:7897 dart run tools/pin_bundles.dart --check` -> `PINS OK tag=v0.1.8 targets=6`
  - `(cd packages/mpv_kit_libs && dart test test/bundle_test.dart)` -> `27/27 All tests passed!`
  - `flutter analyze packages/mpv_kit_libs` -> `No issues found!`
- **Commit & Push:** `5518f03440b2edafb22b7e9fa4b5ea5117890288` (`chore(28-03): pin mpv_kit_libs bundles to v0.1.8`) pushed to `origin/feat/mpv-master-upgrade` (`35a2025..5518f03`).

## Deviations from Plan

- **Pre-tag amendment (`35a2025`):** Root `README.md` status line updated to `0.1.8` before tagging to clear the pre-existing `check_consistency.dart` warning, shifting the `v0.1.8` tag target from `81c828c` to `35a2025` with explicit user approval.
- **Metadata commit / `.gitignore` note:** Local `.gitignore` currently lists `.planning/`; per protocol and user direction, gitignored `.planning/` file commit handling is left to the orchestrator/user (zero `git add -f`).

## Compliance & Red-Line Verification

- Protected surface diff (`packages/mpv_kit_video/src`, `native/tests`, `native/patches`, `native/mpv`): `0` lines.
- `.planning/research/resz-evidence/` and `.planning/phases/28-legal/28-RE-POSTURE.md` remain untracked.

## Self-Check: PASSED

- `packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}/pubspec.yaml` all at `version: 0.1.8`: FOUND
- `packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}/CHANGELOG.md` each have exactly 1 `## 0.1.8` section: FOUND
- `packages/mpv_kit_libs/lib/src/bundles.dart` (`bundleTag = 'v0.1.8'`): FOUND, verified via `tools/pin_bundles.dart --check` (`PINS OK tag=v0.1.8 targets=6`)
- Commits `81c828c`, `35a2025`, and `5518f03`: FOUND in HEAD ancestry and pushed to `origin/feat/mpv-master-upgrade`
- Tag `v0.1.8` -> `35a2025`: FOUND locally and on `origin`
- GitHub Release `v0.1.8`: FOUND, `prerelease: false`, 8 assets, `sha256sum -c SHA256SUMS` 7/7 OK
