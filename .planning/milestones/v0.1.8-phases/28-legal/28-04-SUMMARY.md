---
phase: 28-legal
plan: 04
subsystem: release
tags: [release, rel-02, pub-dev, mpv_kit, mpv_kit_libs, mpv_kit_video, v0.1.8]

requires:
  - phase: 28-legal
    provides: "Plan 28-03 REL-01 closed: stable GitHub Release v0.1.8 and bundles.dart v0.1.8 pin pushed (5518f03)"
provides:
  - "mpv_kit 0.1.8 published to pub.dev (https://pub.dev/packages/mpv_kit/versions/0.1.8)"
  - "mpv_kit_libs 0.1.8 published to pub.dev with v0.1.8 SHA-256 bundle pins (https://pub.dev/packages/mpv_kit_libs/versions/0.1.8)"
  - "mpv_kit_video 0.1.8 published to pub.dev with MIT-licensed Anime4K assets (https://pub.dev/packages/mpv_kit_video/versions/0.1.8)"
  - "Complete REL-02 dry-run, user approval, and live pub.dev API verification audit trail"
affects: []

tech-stack:
  added: []
  patterns:
    - "Dry-run gate before live pub.dev publication (0 warnings across all 3 packages)"
    - "Strict dependency-order publication (mpv_kit -> mpv_kit_libs -> mpv_kit_video)"
    - "Live pub.dev API verification after each upload (latest.version == 0.1.8 + archive_sha256)"

key-files:
  created:
    - .planning/phases/28-legal/28-04-SUMMARY.md
  modified: []

key-decisions:
  - "Verified REL-01 pin prerequisite (tools/pin_bundles.dart --check -> PINS OK tag=v0.1.8 targets=6) and passed dart pub publish --dry-run (exit 0, 0 warnings, 1 non-incremental version hint) for all 3 packages before checkpoint pause"
  - "User explicitly approved Task 2 checkpoint with decision approve-all-three (2026-12-03), authorizing live dart pub publish --force in strict dependency order (mpv_kit -> mpv_kit_libs -> mpv_kit_video)"
  - "Verified each package via https://pub.dev/api/packages/<pkg> immediately after upload before proceeding to the next package; all 3 returned latest.version == 0.1.8 with zero OAuth re-auth gates"

requirements-completed: [REL-02]

# Metrics
duration: ~8min
completed: 2026-12-03
status: complete
actuals:
  tokens: 8000
  tasks: 2
  commits: 0
plan_head_before: 9573b23aece7f16334770de495757aed065684c4
plan_head_after: 9573b23aece7f16334770de495757aed065684c4
---

# Phase 28 Plan 04: REL-02 pub.dev Three-Package Publication Summary

**Verified the REL-01 `v0.1.8` bundle pin (`PINS OK tag=v0.1.8 targets=6`), passed `dart pub publish --dry-run` with zero warnings across all three packages, and after explicit user approval (`approve-all-three`, 2026-12-03) published `mpv_kit 0.1.8`, `mpv_kit_libs 0.1.8`, and `mpv_kit_video 0.1.8` to `pub.dev` in strict dependency order with live API verification (`latest.version == 0.1.8`) for all three packages.**

## Task Status

| Task | Name | Status | Result / Artifact |
| ---- | ---- | ------ | ----------------- |
| 1 | Verify REL-01 pin prerequisite and run `dart pub publish --dry-run` on all 3 packages | Complete | `PINS OK tag=v0.1.8 targets=6`; all 3 dry-runs exited `0` (0 warnings, 1 hint each); automated verify exited `0` |
| 2 | Per-Package Approval-Gated pub.dev Publish (`mpv_kit` -> `mpv_kit_libs` -> `mpv_kit_video`) | Complete | User decision: `approve-all-three` (2026-12-03); all 3 packages published in strict dependency order and verified live on `pub.dev` API (`0.1.8`) |

## Dry-Run Verification Record (Task 1)

Executed with `HTTPS_PROXY=http://127.0.0.1:7897`:

- **REL-01 pin check:** `dart run tools/pin_bundles.dart --check` -> `PINS OK tag=v0.1.8 targets=6` (exit `0`).
- **Automated verify command:** `dart run tools/pin_bundles.dart --check | grep -q 'PINS OK tag=v0.1.8 targets=6' && (cd packages/mpv_kit && dart pub publish --dry-run) && (cd packages/mpv_kit_libs && dart pub publish --dry-run) && (cd packages/mpv_kit_video && dart pub publish --dry-run)` -> exit `0`.

| Order | Package | Version | Exit Code | Compressed Size | Warnings | Hints |
| ----- | ------- | ------- | --------- | --------------- | -------- | ----- |
| 1 | `mpv_kit` | `0.1.8` | `0` | 195 KB | `0` | `1` (non-incremental `0.1.6` -> `0.1.8`) |
| 2 | `mpv_kit_libs` | `0.1.8` | `0` | 16 KB | `0` | `1` (non-incremental `0.1.6` -> `0.1.8`) |
| 3 | `mpv_kit_video` | `0.1.8` | `0` | 693 KB | `0` | `1` (non-incremental `0.1.6` -> `0.1.8`) |

## User Approval Audit Trail & Live Publication Record (Task 2)

- **Approval:** After reviewing the Task 1 dry-run outputs, archive contents, publish order, credential status, and red-line checks at the blocking `checkpoint:decision`, the user explicitly issued `approve-all-three` (2026-12-03) for `mpv_kit`, `mpv_kit_libs`, and `mpv_kit_video` in strict dependency order.
- **Auth Gates:** None triggered — cached OAuth2 credentials (`C:\Users\REDACTED\AppData\Roaming\dart\pub-credentials.json`) authenticated all three uploads cleanly.

| Step | Package | Version | Published URL | Published Timestamp (UTC) | `pub.dev` API `latest.version` | Archive SHA-256 |
| ---- | ------- | ------- | ------------- | ------------------------- | ------------------------------ | --------------- |
| 1 | `mpv_kit` | `0.1.8` | `https://pub.dev/packages/mpv_kit/versions/0.1.8` | `2026-12-03T07:10:44.636589Z` | `0.1.8` | `ad5af8a3442cea1992cd10bb8ef14266447ec3a60903f8df704a3c384e817845` |
| 2 | `mpv_kit_libs` | `0.1.8` | `https://pub.dev/packages/mpv_kit_libs/versions/0.1.8` | `2026-12-03T07:11:47.418345Z` | `0.1.8` | `4af6932a594dbcb37866383f72c27523beff588c5a34f2afdefbef89a34d2978` |
| 3 | `mpv_kit_video` | `0.1.8` | `https://pub.dev/packages/mpv_kit_video/versions/0.1.8` | `2026-12-03T07:12:44.864307Z` | `0.1.8` | `4297dffd1e4aed4cdc3a9381d7846a4364934f81cf62f9a25c79964d4d32d68d` |

Archive URLs confirmed via `https://pub.dev/api/packages/<pkg>`:
- `https://pub.dev/api/archives/mpv_kit-0.1.8.tar.gz`
- `https://pub.dev/api/archives/mpv_kit_libs-0.1.8.tar.gz`
- `https://pub.dev/api/archives/mpv_kit_video-0.1.8.tar.gz`

## Deviations from Plan

- **Batch decision token (`approve-all-three`):** At the Task 2 blocking checkpoint, the user explicitly approved all three packages together (`approve-all-three`) in strict dependency order with per-upload API verification and immediate halt on any auth gate. Each package was still uploaded and verified individually in order (`mpv_kit` -> `mpv_kit_libs` -> `mpv_kit_video`).
- **Gitignored `.planning/` metadata note:** Local `.gitignore` currently covers `.planning/`; per protocol (`skipped_gitignored` / no `git add -f`) and orchestrator instructions, zero git commits or pushes were executed here (`commits: 0`, no code changes), leaving metadata commit/state updates (`ROADMAP.md`, `STATE.md`, `REQUIREMENTS.md`, `28-04-SUMMARY.md`) to the orchestrator.

## Compliance & Red-Line Verification

- Protected surface diff (`packages/mpv_kit_video/src`, `native/tests`, `native/patches`, `native/mpv`): `0` lines.
- `.planning/research/resz-evidence/` and `.planning/phases/28-legal/28-RE-POSTURE.md`: untracked (`git ls-files` empty).
- `tools/pin_bundles.dart --check` post-publish: `PINS OK tag=v0.1.8 targets=6`.
- Zero `git push` commands executed; zero tracked source files modified; `mpv.exe` never executed.

## Self-Check: PASSED

- `D:/mpv_kit/.planning/phases/28-legal/28-04-SUMMARY.md`: FOUND
- `https://pub.dev/api/packages/mpv_kit` -> `latest.version == 0.1.8`: VERIFIED (`ad5af8a3...17845`)
- `https://pub.dev/api/packages/mpv_kit_libs` -> `latest.version == 0.1.8`: VERIFIED (`4af6932a...d2978`)
- `https://pub.dev/api/packages/mpv_kit_video` -> `latest.version == 0.1.8`: VERIFIED (`4297dffd...2d68d`)
- Git HEAD unchanged at `9573b23aece7f16334770de495757aed065684c4` (`commits: 0`, zero code changes, zero pushes): VERIFIED
