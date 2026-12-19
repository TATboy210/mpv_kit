# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| latest stable 0.1.x (currently 0.1.8; 0.1.9 once published) | yes — receives security updates via pub.dev and GitHub Releases |
| 0.1.0-dev.* pre-releases | no |
| older versions | no |

## Scope

In scope — security issues in the surfaces this project publishes and controls:

- `packages/mpv_kit` — Dart FFI bindings to libmpv.
- `packages/mpv_kit_libs` — the build-hook download of prebuilt libmpv bundles
  (`packages/mpv_kit_libs/hook/build.dart`), the pinned bundle manifest
  (`packages/mpv_kit_libs/lib/src/bundles.dart`), and the download
  verification loader (`packages/mpv_kit_libs/lib/src/bundle.dart`).
- `packages/mpv_kit_video` — the Flutter video plugin and its native bridge.
- `native/build` — release packaging scripts that compile and hash the bundles.

Out of scope — vulnerabilities inside the vendored upstream media stack
(mpv, FFmpeg, libplacebo, libass). Report those to the respective upstream
projects; this project tracks upstream releases and republishes updated
pinned bundles.

## Supply-Chain Verification

Prebuilt libmpv bundles are compiled in GitHub Actions
(`.github/workflows/release.yml`) exclusively from pinned upstream source
tarballs; the repository distributes no third-party prebuilt binaries.
Every external source consumed by this repository is pinned and verifiable
with the commands below, reproducible from a checkout of this repository.

| ID | External source / surface | Verification command | Expected output | Actual | Status |
|----|---------------------------|----------------------|-----------------|--------|--------|
| SC-1 | Vendored mpv 0.42.0 source: `native/mpv` (version stamp `native/mpv/MPV_VERSION` = `0.42.0`) plus the 7-patch set under `native/patches`; provenance ledger `native/patches/UPSTREAM.md` records the official tarball sha256 double-check | `bash tools/check_patches.sh` | `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7` | matches expected (2026-12-03) | verified |
| SC-2 | Native build dependency pins: `native/build/deps.sh` verifies every downloaded dependency tarball against a sha256 pin (`fetch()` gate); `native/build/ffmpeg.sh` pins FFmpeg 8.1.3 via `FFMPEG_SHA256`; `native/build/package.sh` generates each bundle's `MANIFEST.txt` sha256 inventory | sha256 gates execute inside the CI release build on every run; a mismatch aborts the build | build fails on any tarball sha256 mismatch | enforced on every CI build | enforced |
| SC-3 | libmpv bundle download chain: `packages/mpv_kit_libs/lib/src/bundles.dart` pins `bundleTag` v0.1.10 and a sha256 per release target; `packages/mpv_kit_libs/hook/build.dart` downloads the pinned tarball at app build time | `dart run tools/pin_bundles.dart --check` | `PINS OK tag=v0.1.10 targets=6` | matches expected (2026-12-03)  (2026-12-19) | verified |
| SC-4 | Bundle integrity at use time: `packages/mpv_kit_libs/lib/src/bundle.dart` verifies the downloaded archive against the pin (layer 1), then every extracted file against the bundle's `MANIFEST.txt` (layer 2) | automatic at hook/build time; covered by `dart test` in `packages/mpv_kit_libs` | mismatch raises `BundleIntegrityException` and the bundle is rejected | suite passes (27/27, 2026-12-03) | enforced |
| SC-5 | Bundled Anime4K shader assets: `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` inventories every shipped shader | `(cd packages/mpv_kit_video/assets/anime4k && sha256sum -c MANIFEST.txt)` | 15/15 `OK` | matches expected (2026-12-03) | verified |

License and corresponding-source statements for the shipped bundles are in
`NOTICE`.

## Reporting a Vulnerability

If you discover a security vulnerability in this project, please report it
using **GitHub's private vulnerability reporting** feature:

1. Go to the [Security](https://github.com/TATboy210/mpv_kit/security) tab of
   this repository.
2. Click **"Report a vulnerability"**.
3. Fill in the advisory form with as much detail as possible, including
   reproduction steps, affected versions, and potential impact.

This creates a private advisory visible only to you and the maintainers,
allowing the issue to be addressed before any public disclosure.

Please **do not** open public issues for security reports.

## Disclosure Policy

- Reports are acknowledged promptly.
- We work toward a coordinated fix and release.
- Credit is given at the reporter's discretion.

---

threats_open: 0 — as of 2026-12-03 at commit 77301cc189f81cd991ba30dd4815eae7e7205717, every external-source surface listed above carries passing verification evidence and no open supply-chain threats are recorded against the published packages.
