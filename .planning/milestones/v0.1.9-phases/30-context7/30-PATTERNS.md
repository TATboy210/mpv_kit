# Phase 30: Context7 数据与代码安全性验证 - Pattern Map

**Mapped:** 2026-12-03
**Files analyzed:** 3 new deliverables (1 committed public, 2 local-only phase artifacts — or 1 combined local audit artifact per Claude's Discretion) + 1 read-only intrusion-check / protected-surface audit map
**Analogs found:** 3 / 3 deliverables (plus concrete verified analogs for all 5 external-source chains and all 5 negative-grep intrusion checks)

> **Tracked-Source Gate & Local-Only Distinction:** Every codebase analog below was verified with `git ls-files -- <path>` on 2026-12-03. No gitignored runtime/capability mirror is cited. Several intentionally **untracked / local-only** `.planning/` artifacts (`.planning/phases/24-lcyc/research-inputs.md`, `.planning/phases/28-legal/28-RE-POSTURE.md`, `.planning/phases/29-bugcln/evidence/gate-sweep-29.log`, `.planning/research/resz-evidence/*`, and 4 of 9 `.planning/research/.cache/*.json` files) are explicitly requested as phase inputs/analogs and are tagged `[LOCAL-ONLY / UNTRACKED]` below so the planner **never** links them from public `SECURITY.md` and **never** stages them with `git add -f` (honoring D-01, Phase 27 D-06, and Phase 28 P3).
>
> **Path Correction vs `30-CONTEXT.md:58`:** `30-CONTEXT.md` refers to `native/mpv/UPSTREAM.md`; that file does not exist. The actual git-tracked file is **`native/patches/UPSTREAM.md`**.

---

## File Classification

| New/Modified File | Tracking Posture | Role | Data Flow | Closest Analog(s) | Match Quality |
|---|---|---|---|---|---|
| `SECURITY.md` (repo root, NEW) | **Committed public** (D-01) | policy-doc / config | file-I/O (read-only supply-chain pointers -> declarative policy) | `native/mpv/SECURITY.md` [TRACKED]; `NOTICE` [TRACKED]; `.planning/phases/28-legal/28-VERIFICATION.md` [TRACKED]; `.planning/phases/24-lcyc/research-inputs.md` [LOCAL-ONLY] | exact (policy structure + factual root doc) |
| `.planning/phases/30-context7/30-CONTEXT7-AUDIT.md` (NEW phase artifact — CTX7SEC-01) | **Local-only** (untracked phase evidence) | audit-report | batch / file-I/O (negative-grep + cache/origin cross-check -> evidence ledger) | `.planning/phases/27-resz/27-VERIFICATION.md` [TRACKED]; `.planning/phases/24-lcyc/research-inputs.md` [LOCAL-ONLY]; `.planning/phases/28-legal/28-RE-POSTURE.md` [LOCAL-ONLY]; `.planning/research/.cache/*.json` [5 TRACKED / 4 LOCAL-ONLY, read-only] | exact (verification evidence ledger) |
| `.planning/phases/30-context7/30-SUPPLY-CHAIN-EVIDENCE.md` (NEW phase artifact — CTX7SEC-02; may be merged as a section of `30-CONTEXT7-AUDIT.md` per D-02 Discretion) | **Local-only** (untracked phase evidence) | evidence-matrix | batch / transform (aggregate existing verification outputs -> segmented evidence matrix) | `.planning/phases/29-bugcln/evidence/gate-sweep-29.log` [LOCAL-ONLY]; `.planning/phases/28-legal/28-VERIFICATION.md` [TRACKED]; `.planning/phases/27-resz/27-01-SUMMARY.md` [TRACKED]; `native/patches/UPSTREAM.md` [TRACKED]; `tools/check_patches.sh` [TRACKED]; `packages/mpv_kit_libs/lib/src/bundles.dart` [TRACKED]; `tools/pin_bundles.dart` [TRACKED]; `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` [TRACKED] | exact (direct evidence-source & sweep-log analogs) |

*Note on Phase 30 code diff:* Product source diff = **0**. `SECURITY.md` is the ONLY git-tracked file created by Phase 30 (plus standard `.planning/` phase plan/summary/verification bookkeeping if tracked per repo convention).

---

## Pattern Assignments

### 1. `SECURITY.md` (policy-doc, file-I/O — NEW, repo root, committed public per D-01)

**Primary Git-Tracked Analogs:**
- `native/mpv/SECURITY.md` [TRACKED] — GitHub standard security policy layout already present in this repo
- `NOTICE` [TRACKED] — Repo-root factual inventory voice, exact tracked-path citations, zero RE mentions
- `.planning/phases/28-legal/28-VERIFICATION.md` [TRACKED] — Evidence-table & supply-chain digest verification format
- `.planning/phases/24-lcyc/research-inputs.md` [LOCAL-ONLY, structural format only — do NOT link from `SECURITY.md`] — Origin-note triad (`source -> verification method -> exclusions`)

**GitHub Security Policy Structure Pattern** (`native/mpv/SECURITY.md`, lines 1–68):
```markdown
# Security Policy

## Supported Versions

Only the most recent stable release of mpv is supported with security updates.
Older releases are **not** maintained and will not receive patches.

## What Qualifies as a Security Issue
...
The following are generally **not** considered security issues:
...
- Bugs in third-party dependencies (FFmpeg, libass, libplacebo, etc.) that are
  not caused by mpv-specific usage. These should be reported to the respective
  upstream projects.

## Reporting a Vulnerability

If you discover a security vulnerability in mpv, please report it responsibly
using **GitHub's private vulnerability reporting** feature:

1. Go to the [Security](https://github.com/mpv-player/mpv/security) tab of the
   mpv repository.
2. Click **"Report a vulnerability"**.
3. Fill in the advisory form with as much detail as possible, including steps to
   reproduce, affected versions, and potential impact.
...
## Disclosure Policy

- Please **do not** open public issues for security vulnerabilities.
- We aim to acknowledge reports promptly and work toward a fix in a reasonable
  timeframe.
```
*Adaptation for `mpv_kit`:*
- Point reporting URL to `https://github.com/TATboy210/mpv_kit/security` (GitHub Private Vulnerability Reporting; do NOT copy upstream mpv maintainers `@Akemi`/`@kasper93`).
- Supported versions table: latest stable `0.1.x` (`0.1.8` / upcoming `0.1.9` on pub.dev and GitHub Releases); pre-releases / older `0.1.0-dev.*` unsupported.
- Scope boundary: in-scope = `mpv_kit` Dart FFI bindings (`packages/mpv_kit`), build hook download/tar/manifest verification (`packages/mpv_kit_libs`), Flutter video plugin & native bridge (`packages/mpv_kit_video`), and release packaging scripts (`native/build/`). Out-of-scope = upstream media-parser vulnerabilities inside vendored `mpv`, `FFmpeg`, `libplacebo`, `libass` (report upstream; `mpv_kit` tracks upstream releases and publishes updated pinned bundles).

**Root-Level Factual Supply-Chain Citation Style** (`NOTICE`, lines 36–51):
```text
* Corresponding source: this repository (mpv vendor, patches, build scripts)
  plus the dependency URLs and sha256 pins in native/build/deps.sh. Release
  archives carry `sources-<tag>.tar.gz`; each bundle carries `SOURCE.txt`
  as the written offer. License texts are in `LICENSE.GPL`, `LICENSE.LGPL`
  and the bundle's `share/licenses/` directory.
...
* packages/mpv_kit_video/assets/anime4k/ — bundles 14 Anime4K v4.0.1 GLSL
  shaders (Copyright (c) 2019 bloc97), licensed under the MIT License.
  The full license text and sha256 asset inventory are shipped alongside
  the shaders in packages/mpv_kit_video/assets/anime4k/LICENSE and
  packages/mpv_kit_video/assets/anime4k/MANIFEST.txt.
```

**Origin-Note Triad for Threat-Surface Entries** (adapted from `.planning/phases/24-lcyc/research-inputs.md`, lines 5–7):
```markdown
Origin note: these mechanics were first surfaced via Context7 (/mpv-player/mpv, master branch), then
**line-verified in our vendored 0.42.0 tree** (2026-11-30). Master-only deltas (param 23 rename,
PR #18842 resize fixes) are NOT part of this contract. Cite the vendored paths below.
```
*Apply to `SECURITY.md`'s Supply-Chain Threat-Surface Matrix:* Every external input row follows the isomorphic triad `Source -> Verification Method (reproducible command + tracked file) -> Exclusions / Scope Boundary -> Status`, closing with an explicit machine-readable summary line **`threats_open: 0`** (or `threats_open=0`, matching `REQUIREMENTS.md` §CTX7SEC-02 and `30-CONTEXT.md:14,23,66`).

**Evidence-Table Column Pattern** (`30-CONTEXT.md:81` + `.planning/phases/28-legal/28-VERIFICATION.md`, lines 155–166):
```markdown
| ID | Supply-Chain Surface / Source | Verification Command | Expected | Actual | Status |
|---|---|---|---|---|---|
| SC-01 | Vendored `mpv` 0.42.0 source (`native/mpv/`, `native/patches/0*.patch`) | `bash tools/check_patches.sh` | `PATCH-DRIFT OK base=b0841e8c... patches=7` | `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7` | CLOSED |
```

**Mandatory Public-File Exclusions for `SECURITY.md` (D-01 + P1–P3 + 30-CONTEXT.md:85-86):**
1. **ZERO reverse-engineering activity prose** — do NOT mention Ghidra, `mpv.exe` binary analysis, `zhongfly/mpv-winbuild` RE investigations, `docs/reverse-engineering/04-*`, or `28-RE-POSTURE.md` (D-01 explicitly distinguishes factual supply-chain `SECURITY.md` from local-only RE posture). Note: if referencing that `mpv_kit` distributes zero third-party prebuilt binaries, state it as a pure supply-chain fact ("Prebuilt libmpv bundles are compiled exclusively from pinned upstream source tarballs in GitHub Actions `.github/workflows/release.yml`").
2. **ZERO links to untracked / local-only `.planning/` files** — every relative path cited in `SECURITY.md` must pass `git ls-files -- <path>` (e.g., `native/patches/UPSTREAM.md`, `tools/check_patches.sh`, `native/build/deps.sh`, `native/build/ffmpeg.sh`, `native/build/package.sh`, `packages/mpv_kit_libs/lib/src/bundles.dart`, `packages/mpv_kit_libs/lib/src/bundle.dart`, `packages/mpv_kit_libs/hook/build.dart`, `tools/pin_bundles.dart`, `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt`, `NOTICE`, `.github/workflows/release.yml`).
3. **Do NOT mix Phase 29's 4 environment-constrained observations** (`29-VERIFICATION.md:198-249`: C-#12 / WR-02 Windows teardown harness gap, CR-01 macos-route CI run, IN-02r tag-queue semantics) into `SECURITY.md` (`30-CONTEXT.md:85-86` explicitly instructs keeping those separate).

---

### 2. `.planning/phases/30-context7/30-CONTEXT7-AUDIT.md` (audit-report, batch/file-I/O — NEW, local-only, CTX7SEC-01)

**Analogs:**
- `.planning/phases/27-resz/27-VERIFICATION.md` [TRACKED] — Behavioral Spot-Checks table, negative-regex verification reporting, discrepancy/false-positive classification table
- `.planning/phases/24-lcyc/research-inputs.md` [LOCAL-ONLY] — Sole recorded Context7 usage point + origin-note contract
- `.planning/phases/28-legal/28-RE-POSTURE.md` [LOCAL-ONLY] — Local-only classification header + copy-pasteable machine-enforced gate script
- `.planning/research/.cache/*.json` [5 TRACKED, 4 LOCAL-ONLY] — External research cache inventory (referenced read-only, never committed/modified)

**Local-Only Header & Classification Pattern** (`.planning/phases/28-legal/28-RE-POSTURE.md`, lines 1–16):
```markdown
# Phase 28: Reverse-Engineering Posture & Governance (LEGAL-03)

**Status:** Active standing governance (formalized 2026-12-03 from Phase 27 user sign-off 2026-12-02)
**Scope:** `mpv_kit` repository, `.planning/` workspace, and all future reverse-engineering or binary-analysis phases (Phase 28, Phase 29, Phase 30, `RESZ-F1`)
**Classification:** **LOCAL-ONLY** (D-01 — MUST NOT be staged, committed, or published)
```

**Sole Recorded Context7 Usage Point Excerpt** (`.planning/phases/24-lcyc/research-inputs.md`, lines 3–16):
```markdown
## Render lifecycle contract — VERIFIED against the vendored 0.42.0 tree (authoritative)

Origin note: these mechanics were first surfaced via Context7 (/mpv-player/mpv, master branch), then
**line-verified in our vendored 0.42.0 tree** (2026-11-30). Master-only deltas (param 23 rename,
PR #18842 resize fixes) are NOT part of this contract. Cite the vendored paths below.

1. **render/report_swap handshake + 200ms deadline** (`native/mpv/video/out/vo_libmpv.c`):
   - `:530` — flip_page waits `mp_time_ns() + MP_TIME_MS_TO_NS(200)` for render() then report_swap()
   - `:571-573` — on timeout: `present_count += 2` + `vo_increment_drop_count(vo, 1)` — **the drop counter the 4K 30-min zero-drop gate reads**; mpv_kit's render loop meeting the 200ms deadline is the lifecycle contract under test
   - `:400/:443/:546` — present_count/flip_count handshake (render blocks on present_count; report_swap bumps flip_count)
2. **Resize/reconfig one-shot flags** (`vo_libmpv.c:103-104, 362-382, 640, 698`): need_resize → get_target_size → mp_get_src_dst_rects → renderer->resize; need_reconfig/need_reset/need_update_external cleared per render call. `MPV_EVENT_VIDEO_RECONFIG = 17` (`native/mpv/include/mpv/client.h:1335`) — the resolution-switch trigger.
3. **Context create contract** (`native/mpv/include/mpv/render.h`): unknown API type → MPV_ERROR_NOT_IMPLEMENTED; 1 render context per mpv core; UNSUPPORTED for missing GL version/extensions.
4. **0.42 private param confirmed in vendored headers**: `native/mpv/include/mpv/render_vk.h:79` — `MPV_RENDER_PARAM_VULKAN_RENDERER ((mpv_render_param_type)0x6d6b0003)` (matches the Phase 23 revert).
```

**Spot-Check & False-Positive Classification Table Pattern** (`.planning/phases/27-resz/27-VERIFICATION.md`, lines 120–129 & 165–171):
```markdown
| Check | Command | Result | Status |
|---|---|---|---|
| Zero binaries / Ghidra tracked | `git ls-files \| grep -iE '(\.(exe\|7z\|gpr)$\|\.rep/)'` + `! test -d ghidra-work-resz` | exit 1 (0 hits) + absent | PASS |
| Zero pseudocode / C++ fences in report | `grep -inE '`{3}(c\|cpp\|c\+\+)\|FUN_[0-9a-f]{6,}\|undefined[1248]\|param_[0-9]+' docs/reverse-engineering/04-*.md` | exit 1 (0 hits) | PASS |
```
*Adapt to 6-column Phase 27/28/30 evidence format (`30-CONTEXT.md:81`):* `| ID | Source / Surface | Verify Command | Expected | Actual | Status |` plus a separate **Non-Code / False-Positive Classification Table** (`File | Line | Match | Classification | Rationale`) so historical prose hits (`bundles.dart:14`, `UPSTREAM.md`, `CHANGELOG.md`) and float literal `0.13818842` in `Anime4K_Restore_CNN_M.glsl:56` are transparently accounted for rather than silently filtered out.

**Empirical `.planning/research/.cache/*.json` Inventory (Verified 2026-12-03, Read-Only Reference):**
All 9 JSON files share schema `["content", "source", "provider", "confidence", "fetched_at", "ttl", "kind"]`. **Zero** of the 9 cache files come from Context7 (`has_c7 = False` across all 9; `provider` is exclusively `"websearch"` or `"webfetch"`):

| Cache File (prefix) | Git Status | `fetched_at` | `provider` / `kind` | Topic Summary | Context7? |
|---|---|---|---|---|---|
| `6844d7cf…json` | TRACKED | `2026-10-25T17:44:44.789Z` | `webfetch` / `docs` | libplacebo v7.360.1 d3d11 backend | No |
| `fe1da0f6…json` | TRACKED | `2026-10-25T17:44:45.947Z` | `websearch` / `web` | FlTextureGL / EGL share on X11 | No |
| `8d4f75ea…json` | TRACKED | `2026-10-25T17:45:36.174Z` | `websearch` / `web` | `media_kit_video` Windows ANGLE path | No |
| `43204e49…json` | TRACKED | `2026-10-25T17:45:36.985Z` | `websearch` / `web` | mpv PR #17764 D3D11 render API | No |
| `ed993675…json` | TRACKED | `2026-10-25T17:45:37.728Z` | `websearch` / `web` | `fvp` Windows D3D11 shared-handle path | No |
| `cf3cb995…json` | LOCAL-ONLY | `2026-11-29T10:52:21.649Z` | `websearch` / `web` | Anime4K v4.0.1 release / MIT / Modes A/B/C | No |
| `6cd17609…json` | LOCAL-ONLY | `2026-11-29T10:52:21.964Z` | `websearch` / `web` | `zhongfly/mpv-winbuild` rolling 30-day purge | No |
| `d8077f83…json` | LOCAL-ONLY | `2026-11-29T10:54:43.569Z` | `webfetch` / `web` | mpv issue #15099 memory leak (`os:linux`) | No |
| `2c73a402…json` | LOCAL-ONLY | `2026-11-29T10:54:44.990Z` | `websearch` / `web` | Anime4K perf guidance (Vega64, 1080p SDR) | No |

*Disposition per `30-CONTEXT.md:37`:* Reference this inventory read-only inside `30-CONTEXT7-AUDIT.md`; do NOT commit the 4 untracked Nov-29 cache files and do NOT delete any existing cache files.

**Machine-Enforced Gate Block Pattern** (`.planning/phases/28-legal/28-RE-POSTURE.md`, lines 50–67):
Copy the fenced `bash` block format of named `# Gate N (<ID>): <invariant>` assertions where every gate exits `0` on compliance (concrete commands specified in `## Master-Semantics Intrusion-Check Map` below).

---

### 3. `.planning/phases/30-context7/30-SUPPLY-CHAIN-EVIDENCE.md` (evidence-matrix, batch/transform — NEW, local-only, CTX7SEC-02)

*(Planner discretion per `30-CONTEXT.md:35`: may be authored as this standalone matrix file OR as Part 2 of a single `30-SECURITY-AUDIT.md` file alongside the Context7 impact-chain audit.)*

**Segmentation Header Analog** (`.planning/phases/29-bugcln/evidence/gate-sweep-29.log`, lines 1–19 & 53–54 [LOCAL-ONLY]):
```text
# Phase 29 gate sweep (plan 29-05, 2026-12-03, start HEAD 9321448, post-deletions HEAD-in-flight)
#
# D-02 segmentation (claims proven WHERE):
#   [DEAD-CODE zero-behavior clause — proven HERE by this sweep]
#     - no golden/snapshot change: run_all.sh 13x rc=0 + golden-freeze-29.sha256 15x OK
...
#   [PER-ITEM FIX proofs — plans 02-04, referenced NOT re-argued]
#     - C-#4: ring-exhaustion fault scenario (29-02 commit 5b63164; ...)
...
## Gate 1: PATCH-DRIFT (bash tools/check_patches.sh)
rc=0
CHECK-PATCHES: base b0841e8c4d156b8403dc1876c4cbd9011eb583f3
CHECK-PATCHES: applied 7 patches
PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7
...
## Environment
PATCH-DRIFT ran ONLINE via HTTPS_PROXY=http://127.0.0.1:7897 (blobless clone); no environment-blocked items — all 8 gates executed with rc recorded.
```
*Apply to Phase 30:* Segment explicitly between:
- `[PROVEN FRESH IN PHASE 30]` — live re-executed checks (`git grep` master-semantics intrusion checks, `sha256sum -c MANIFEST.txt` 15/15, `dart run tools/pin_bundles.dart --check`, `bash tools/check_patches.sh` online via proxy if available, P1–P5 hygiene gates);
- `[EXISTING RECORDED EVIDENCE — REFERENCED, NOT RE-EXECUTED]` — immutable historical proofs from Phases 23/27/28 (tarball `v0.42.0.tar.gz` double-check sha256 in `native/patches/UPSTREAM.md`, `zhongfly` `.7z` Sigstore SLSA v1 attestation in `27-01-SUMMARY.md` + `resz-evidence/binary-identity.txt`, `v0.1.8` GitHub Release + `pub.dev` 3-package digest verification in `28-VERIFICATION.md`, Mimosa scan seal in `28-VERIFICATION.md:104-113`).
- `## Environment` — disclose `HTTPS_PROXY` usage or offline/relayed status for any network-requiring gate (`tools/check_patches.sh`, `tools/pin_bundles.dart --check`).

**Five Existing External-Source Evidence Chains (Concrete Source Excerpts & Line Anchors):**

#### Chain A — Vendor Tarball SHA-256 Double-Check + Patch-Drift Gate
- **Sources:** `native/patches/UPSTREAM.md` [TRACKED] + `native/mpv/MPV_VERSION` [TRACKED] + `tools/check_patches.sh` [TRACKED]
- **Tarball double-check excerpt** (`native/patches/UPSTREAM.md`, lines 46–61):
  ```text
  Source verification (T-23-03/T-23-04): the official tarball
  `github.com/mpv-player/mpv/archive/refs/tags/v0.42.0.tar.gz` was downloaded
  fresh for this swap; sha256 =
  `bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd`
  (matches the 2026-11-15 record below). ...
  $ bash tools/check_patches.sh
  PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7
  ```
- **Gate contract excerpt** (`tools/check_patches.sh`, lines 73–82):
  ```bash
  # Exclusions: .git (the clone's metadata) and .gitignore (vendored tree has
  # its own upstream .gitignore state committed as part of vendoring).
  if ! diff -r --exclude=.git --exclude=.gitignore "$tmp/mpv" "$root/native/mpv"; then
    echo "CHECK-PATCHES FAIL: native/mpv differs from base($base_desc) + patches" >&2
    echo "CHECK-PATCHES FAIL: base $(git -C "$tmp/mpv" rev-parse HEAD), ${#patches[@]} patches applied" >&2
    exit 1
  fi

  echo "PATCH-DRIFT OK base=$(git -C "$tmp/mpv" rev-parse HEAD) patches=${#patches[@]}"
  ```
- **Observed baseline:** `native/mpv/MPV_VERSION` = `0.42.0`; 7 patches (`0001`, `0002`, `0003`, `0004`, `0006`, `0007`, `0012`); latest run in `gate-sweep-29.log:15-19` passed `rc=0`.

#### Chain B — Third-Party Investigation Binary (`zhongfly/mpv-winbuild`) Sigstore + Hash Chain *(local-only audit; NEVER distributed or executed)*
- **Sources:** `.planning/phases/27-resz/27-01-SUMMARY.md` [TRACKED] + `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` [TRACKED] + `.planning/research/resz-evidence/{README.md,binary-identity.txt}` [LOCAL-ONLY / P3]
- **Sigstore attestation excerpt** (`.planning/phases/27-resz/27-01-SUMMARY.md`, lines 42–44 & 75–79):
  ```yaml
  - "Pinned local Downloads .7z (33,549,707 bytes, sha256 ae545559...f6a9) to zhongfly/mpv-winbuild @ 139f1eed320e Daily Build 37927355727 via exact hash match, surviving Sigstore SLSA v1 attestation (gh attestation verify exit 0), PE TimeDateStamp (12:08:10Z), and mpv.exe mtime (12:12:55.382Z vs strip step :11480 at 12:12:55.308Z)"
  - "Retained strict best-effort provenance and identity != provenance qualifiers despite surviving .7z Sigstore attestation, because release 2026-10-09-fd9265a905 is purged, inner third-party source trees were fetched/cache-restored dynamically, and LLVM/MinGW LTO builds are non-reproducible"
  ```
- **Local identity excerpt** (`.planning/research/resz-evidence/binary-identity.txt`, lines 11–19 [LOCAL-ONLY]):
  ```text
  b9eef8b7bdf6c685c4ef0673388a01005eaa7b697677d439dd89d1589d8999e8  mpv.exe
  - Byte size: 121,823,744 bytes
  artifact identity ≠ provenance: the hash only proves the identity of this byte stream
  (local Downloads copy). It does NOT prove where the bytes were built.
  ```
- **Mandatory qualifiers:** Always retain `best-effort provenance` and `identity ≠ provenance`, plus confirm P2/P3 (`git ls-files` zero `.exe`/`.7z` and zero `.planning/research/resz-evidence/`). Keep Chain B inside the **local-only** audit matrix; do NOT put RE binary details in public `SECURITY.md` (D-01).

#### Chain C — Native Build Dependency Pins (`deps.sh` + `ffmpeg.sh`)
- **Sources:** `native/build/deps.sh` [TRACKED] + `native/build/ffmpeg.sh` [TRACKED] + `native/build/package.sh` [TRACKED]
- **Tarball SHA-256 verification excerpt** (`native/build/deps.sh`, lines 65–84; 26 `fetch` pins):
  ```bash
  fetch() {
    local name=$1 url=$2 want=$3 file="$work/dl/$1-${2##*/}"
    ...
    local got
    got=$(sha256 "$file")
    if [ "$got" != "$want" ]; then
      echo "$name: sha256 mismatch ($got)" >&2
      exit 1
    fi
  ```
- **FFmpeg pin excerpt** (`native/build/ffmpeg.sh`, lines 10–11 & 38–41):
  ```bash
  FFMPEG_VERSION=8.1.3
  FFMPEG_SHA256=7138d28c96d9d3e3af4ee3d8cad72741f8ffb40da90c1112235dea3ecd3178a3
  ...
  if [ "$actual" != "$FFMPEG_SHA256" ]; then
    echo "ffmpeg tarball sha256 mismatch: $actual" >&2
    exit 1
  fi
  ```
- **Bundle manifest generation excerpt** (`native/build/package.sh`, lines 254–260):
  ```bash
  # Manifest: every shipped file with its sha256, for mpv_kit_libs to verify.
  (
    cd "$out"
    find . -type f ! -name MANIFEST.txt | LC_ALL=C sort | while read -r f; do
      if command -v sha256sum >/dev/null; then sha256sum "$f"; else shasum -a 256 "$f"; fi
    done
  ) > "$out/MANIFEST.txt"
  ```

#### Chain D — Dart Build Hook Download Chain (`bundles.dart` + `pin_bundles.dart` + `hook/build.dart` + `bundle.dart`)
- **Sources:** `packages/mpv_kit_libs/lib/src/bundles.dart` [TRACKED] + `tools/pin_bundles.dart` [TRACKED] + `packages/mpv_kit_libs/hook/build.dart` [TRACKED] + `packages/mpv_kit_libs/lib/src/bundle.dart` [TRACKED] + `.planning/phases/28-legal/28-VERIFICATION.md` [TRACKED]
- **Pin table excerpt** (`packages/mpv_kit_libs/lib/src/bundles.dart`, lines 17–34):
  ```dart
  const bundleTag = 'v0.1.8';

  Uri bundleUrl(String target) => Uri.https(
    'github.com',
    '/TATboy210/mpv_kit/releases/download/$bundleTag/libmpv-$target.tar.gz',
  );

  const bundleSha256 = <String, String>{
    'linux-arm64': '775fb22721424de3fbfc465a1cf9c40ef141025e5077013fc5d4461c5aaf55d5',
    'linux-x64': '3f9f9a018f328a35275ca4e85baeb96af8017f7ea49e313aa5357bcc8d17bbc0',
    'macos-arm64': '30bb9734b63ecf85348b49862d22dd65aac8405a605cf3821454fcb9527efe37',
    'macos-x64': 'd16817ca087b52b9138505499cab7e61adcc3fda0abd7e52ce7da7116bdcadd3',
    'windows-arm64': '900b9bc92a06e2538f6a586ab59c95dc48e841b4472cdb3216032f6bdd325ea8',
    'windows-x64': 'ff492c8ccb2b909fb115c4b96fb32b883f3d66161e00b8eba81dea67937712d8',
  };
  ```
- **Continuous verification excerpt** (`tools/pin_bundles.dart`, lines 47–74):
  - Command: `dart run tools/pin_bundles.dart --check`
  - Expected output: `PINS OK tag=v0.1.8 targets=6` (`exit 0`)
- **Two-layer runtime verification excerpt** (`packages/mpv_kit_libs/lib/src/bundle.dart`, lines 115–143):
  - Layer 1: Archive bytes verified against `expectedSha256` (`BundleIntegrityException` on mismatch, lines 117–122).
  - Layer 2: Every extracted tar entry verified 1:1 against in-archive `MANIFEST.txt` (`verifyEntries`, lines 54–75 & 124), written to temp staging dir and atomically renamed (lines 127–142).
  - Unit suite: `(cd packages/mpv_kit_libs && dart test test/bundle_test.dart)` -> `27/27` passed (`28-VERIFICATION.md:162`, `gate-sweep-29.log:26-29`).
- **Release & pub.dev corroboration** (`28-VERIFICATION.md`, lines 145–152): Release `v0.1.8` `SHA256SUMS` matches GitHub asset digests 7/7 and `bundles.dart` 6/6; all 3 `pub.dev` packages (`mpv_kit`, `mpv_kit_libs`, `mpv_kit_video` `0.1.8`) verified against live API `archive_sha256`.

#### Chain E — Bundled Anime4K v4.0.1 GLSL Shader Assets
- **Sources:** `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` [TRACKED] + `NOTICE` [TRACKED, lines 47–51]
- **Verify command:** `(cd packages/mpv_kit_video/assets/anime4k && sha256sum -c MANIFEST.txt)`
- **Expected / Actual:** 14 `.glsl` files + `./LICENSE` = **15/15 `OK`** (`exit 0`; lines 1–15 of `MANIFEST.txt`; corroborated in `28-VERIFICATION.md:159`).

---

## Shared Patterns

### 1. Six-Column Audit Evidence Table (`30-CONTEXT.md:81`, Phase 27/28 Convention)
**Source:** `.planning/phases/28-legal/28-VERIFICATION.md` (lines 155–166) & `.planning/phases/27-resz/27-VERIFICATION.md` (lines 120–129)
**Apply to:** `SECURITY.md` (supply-chain summary table), `30-CONTEXT7-AUDIT.md` (intrusion-check & origin ledger), and `30-SUPPLY-CHAIN-EVIDENCE.md` (external-source matrix).
```markdown
| ID | Source | Verify Command | Expected | Actual | Status |
|---|---|---|---|---|---|
| `<ID>` | `<tracked path or external origin>` | `<exact runnable command>` | `<exact expected output / exit code>` | `<observed output / exit code + date>` | `PASS` / `CLOSED` |
```

### 2. Origin-Note Triad (`Source -> Verification Method -> Exclusions`)
**Source:** `.planning/phases/24-lcyc/research-inputs.md` (lines 5–7) [LOCAL-ONLY]
**Apply to:** Every threat-surface entry in `SECURITY.md` and the Context7 provenance block in `30-CONTEXT7-AUDIT.md`.
- Always state: (1) where the external data/artifact originated, (2) how it is deterministically verified against an authoritative baseline/hash, and (3) what is explicitly excluded from entering shipped code/artifacts.

### 3. Claim-Boundary Segmentation (`[PROVEN HERE]` vs `[REFERENCED, NOT RE-ARGUED]`)
**Source:** `.planning/phases/29-bugcln/evidence/gate-sweep-29.log` (lines 1–14 & 53–54) [LOCAL-ONLY]
**Apply to:** `30-SUPPLY-CHAIN-EVIDENCE.md` and `30-CONTEXT7-AUDIT.md` so live-re-executed Phase 30 checks are cleanly separated from immutable prior-phase evidence (Phases 23/27/28) and network/proxy conditions are explicitly recorded.

### 4. Git Hygiene & P1–P5 Red-Line Gates
**Source:** `.planning/phases/28-legal/28-RE-POSTURE.md` (lines 50–67) [LOCAL-ONLY]
**Apply to:** Verification step of every Phase 30 plan before task completion:
```bash
# D-01 (Phase 28): RE posture doc remains untracked
test "$(git ls-files .planning/phases/28-legal/28-RE-POSTURE.md | wc -l)" -eq 0
# P3 / D-06: resz-evidence remains untracked
test "$(git ls-files .planning/research/resz-evidence/ | wc -l)" -eq 0
# P2: zero binaries or Ghidra workspaces tracked
! git ls-files | grep -iE '(\.(exe|com|7z|gpr)$|\.rep/)'
# Zero product or protected-surface diff in Phase 30
test -z "$(git diff -- native packages tools example)"
```

---

## Master-Semantics Intrusion-Check Map (CTX7SEC-01 / D-02)

> **Critical Grep Pitfalls Discovered During Mapping (Planner Must Encode These):**
> 1. **Use `git grep` with explicit directory roots, NOT raw `grep -r` and NOT single-quoted `'packages/*/lib'`:**
>    - Untracked tool/build directories (`packages/mpv_kit_video/src/include/mpv/.mimosa/hook-state/...` and `example/build/...`) exist on disk and pollute raw `grep -r`. `git grep` restricts strictly to tracked source.
>    - On Windows Git Bash, single-quoted `'packages/*/lib'` fails to expand as a git pathspec without `:(glob)` and can silently return 0 hits! Pass explicit top-level directories (`native/mpv`, `native/patches`, `packages`, `tools`, `example`) or explicit per-package paths (`packages/mpv_kit/lib`, `packages/mpv_kit_libs/lib`, `packages/mpv_kit_video/lib`, `packages/mpv_kit_video/src`, `packages/mpv_kit_video/windows`, `packages/mpv_kit_video/linux`, `packages/mpv_kit_video/macos`).
> 2. **Documented Non-Code / False-Positive Hits (MUST be classified, not hidden):**
>    - `packages/mpv_kit_libs/lib/src/bundles.dart:14` is a Dartdoc comment (`///`) explicitly stating the master rename is *gone*.
>    - `native/patches/UPSTREAM.md` and `packages/*/CHANGELOG.md` contain historical prose describing the 2026-11-24 forward rebase and 2026-11-29 reverse rebase.
>    - Bare `grep 18842` matches float literal `0.13818842` inside `packages/mpv_kit_video/assets/anime4k/Anime4K_Restore_CNN_M.glsl:56`; use word-bounded regex `(^|[^0-9.])18842([^0-9]|$)`.

### Negative-Grep Verification Matrix (Verified Baseline on 2026-12-03)

| Check ID | Master-Only / Context7 Fingerprint | Exact Reproducible Command (from repo root) | Expected Result | Verified Baseline (2026-12-03) |
|---|---|---|---|---|
| `IG-01` | `ACTIVE_RENDERER` / `MPV_RENDER_PARAM_ACTIVE_RENDERER` in code | `git grep -n "ACTIVE_RENDERER" -- native/mpv native/patches/0001-*.patch native/patches/0002-*.patch native/patches/0003-*.patch native/patches/0004-*.patch native/patches/0006-*.patch native/patches/0007-*.patch native/patches/0012-*.patch packages/mpv_kit/lib packages/mpv_kit_libs/lib packages/mpv_kit_video/lib packages/mpv_kit_video/src packages/mpv_kit_video/windows packages/mpv_kit_video/linux packages/mpv_kit_video/macos tools example \| grep -v ':[0-9]*:\s*///'` | Exit `1` (0 executable code hits; only doc-comment hit is `bundles.dart:14` stating rename is gone) | **0 code hits** (`bundles.dart:14` is `///` doc comment; `UPSTREAM.md:37,181,184` & `CHANGELOG.md` are historical prose) |
| `IG-02` | `MPV_RENDER_PARAM_RENDERER` (upstream param 23) in code | `git grep -n -E '\bMPV_RENDER_PARAM_RENDERER\b' -- native/mpv native/patches/0001-*.patch native/patches/0002-*.patch native/patches/0003-*.patch native/patches/0004-*.patch native/patches/0006-*.patch native/patches/0007-*.patch native/patches/0012-*.patch packages/mpv_kit/lib packages/mpv_kit_libs/lib packages/mpv_kit_video/lib packages/mpv_kit_video/src packages/mpv_kit_video/windows packages/mpv_kit_video/linux packages/mpv_kit_video/macos tools example` | Exit `1` (0 code hits) | **0 code hits** (only prose in `UPSTREAM.md:37,141,172,181` & `CHANGELOG.md`) |
| `IG-03` | Param-23 numeric render-param form & Client API `2.7` macro | `git grep -n -E '(MPV_RENDER_PARAM_[A-Z0-9_]+\s*=\s*23\b\|static const [a-zA-Z0-9_]+\s*=\s*23;\|MPV_CLIENT_API_VERSION.*MPV_MAKE_VERSION\(2,\s*7\))' -- native/mpv native/patches packages tools example` | Exit `1` (0 hits anywhere in tracked code/patches) | **0 hits** (exit `1`) |
| `IG-04` | `mppl_video` (reverted 0.43-dev `gpu_next` abstraction) in code | `git grep -n "mppl_video" -- native/mpv native/patches/0001-*.patch native/patches/0002-*.patch native/patches/0003-*.patch native/patches/0004-*.patch native/patches/0006-*.patch native/patches/0007-*.patch native/patches/0012-*.patch packages/mpv_kit/lib packages/mpv_kit_libs/lib packages/mpv_kit_video/lib packages/mpv_kit_video/src packages/mpv_kit_video/windows packages/mpv_kit_video/linux packages/mpv_kit_video/macos tools example` | Exit `1` (0 code hits) | **0 code hits** (only prose in `UPSTREAM.md:39,149,174,183,184` & `mpv_kit/CHANGELOG.md:78`) |
| `IG-05` | PR `#18842` (`w32_common` resize fixes, merged `2026-11-19`) reference or backport | (a) `git grep -n -E '(^\|[^0-9.])18842([^0-9]\|$)' -- native/mpv native/patches packages tools example`; (b) `git grep -n "w32_common" -- native/patches/0001-*.patch native/patches/0002-*.patch native/patches/0003-*.patch native/patches/0004-*.patch native/patches/0006-*.patch native/patches/0007-*.patch native/patches/0012-*.patch packages`; (c) structural proof: `bash tools/check_patches.sh` proves `native/mpv` == tag `v0.42.0` (`2026-11-04`, 15 days before PR #18842) + 7 patches touching zero `w32_common` lines | (a) Exit `1` (0 hits); (b) Exit `1` (0 hits); (c) `PATCH-DRIFT OK base=b0841e8c... patches=7` | **0 code hits** in (a) & (b); (c) proven on `b0841e8c4d156b8403dc1876c4cbd9011eb583f3` |
| `IG-06` | `Context7` literal reference anywhere outside `.planning/` | `git grep -ni "context7" -- ':!.planning'` | Exit `1` (0 hits in shipped code, native tree, tools, docs, CI, README, NOTICE) | **0 hits** (exit `1`); sole operational mention in repo is local-only `.planning/phases/24-lcyc/research-inputs.md:5` |

### Positive 0.42.0 Baseline Confirmation Anchors (Read-Only Surfaces)

Pair every negative grep above with positive proof that the 0.42.0 baseline symbols remain intact:

| Surface (Git-Tracked, Read-Only) | Exact Line Anchor | Verified 0.42.0 Content |
|---|---|---|
| `native/mpv/MPV_VERSION` | line `1` | `0.42.0` |
| `native/mpv/include/mpv/client.h` & `packages/mpv_kit_video/src/include/mpv/client.h` | line `251` | `#define MPV_CLIENT_API_VERSION MPV_MAKE_VERSION(2, 6)` |
| `native/mpv/include/mpv/render.h` & `packages/mpv_kit_video/src/include/mpv/render.h` | lines `437–438` | Enum ends at `MPV_RENDER_PARAM_D3D11_FBO = 22,` (no enum value `23`) |
| `packages/mpv_kit/lib/src/ffi/bindings.dart` | lines `212–213` | `MpvRenderParamType` ends at `static const d3d11Fbo = 22;` (no member `23`) |
| `native/mpv/include/mpv/render_vk.h` & `packages/mpv_kit_video/src/include/mpv/render_vk.h` | line `79` | `#define MPV_RENDER_PARAM_VULKAN_RENDERER    ((mpv_render_param_type)0x6d6b0003)` |
| `native/mpv/video/out/vo_libmpv.c` | lines `121, 491` | Uses `MPV_RENDER_PARAM_VULKAN_RENDERER` (restored via `0004-*.patch`) |
| `packages/mpv_kit_video/src/video_renderer.cc` | lines `3, 15` | `get_info` queries `MPV_RENDER_PARAM_VULKAN_RENDERER` |
| `packages/mpv_kit_video/src/vulkan_backend.cc` & `windows/d3d11_backend.cpp` | `vulkan_backend.cc:518`, `d3d11_backend.cpp:244` | Passes `{MPV_RENDER_PARAM_VULKAN_RENDERER, const_cast<char*>(renderer)}` |

---

## Read-Only Surfaces & Protected Boundaries

Phase 30 is a **zero-product-diff audit and policy-landing phase**. Every surface below is strictly READ-ONLY:

| Surface Category | Exact Paths | Constraint |
|---|---|---|
| **Protected native & render core** | `native/mpv/**`, `native/patches/**`, `native/tests/**`, `native/build/**`, `packages/mpv_kit_video/src/**`, `packages/mpv_kit_video/windows/**`, `packages/mpv_kit_video/linux/**`, `packages/mpv_kit_video/macos/**` | `git diff` MUST remain `0` lines across the entire phase. |
| **Shipped Dart packages, tools & examples** | `packages/mpv_kit/**`, `packages/mpv_kit_libs/**`, `packages/mpv_kit_video/lib/**`, `packages/mpv_kit_video/assets/anime4k/**`, `tools/**`, `example/**`, `.github/**`, `NOTICE`, `LICENSE`, `README.md` | Read-only verification inputs. (Note: `README.md` or `tools/check_consistency.dart` do NOT require modification unless explicitly planned; `tools/check_consistency.dart` does not inspect `SECURITY.md`.) |
| **Local-only evidence & posture files** | `.planning/research/resz-evidence/**`, `.planning/research/.cache/*.json`, `.planning/phases/24-lcyc/research-inputs.md`, `.planning/phases/28-legal/28-RE-POSTURE.md`, `.planning/phases/29-bugcln/evidence/gate-sweep-29.log` | Strictly read-only AND MUST remain untracked (never `git add` or `git add -f`). |

---

## No Analog Found

All 3 Phase 30 deliverables have direct, verified codebase analogs. Zero files lacked analogs.

---

## Metadata

**Analog search scope:** repo root (`SECURITY.md`, `NOTICE`, `README.md`, `.gitignore`), `native/mpv/` (`SECURITY.md`, `MPV_VERSION`, `include/mpv/*`, `video/out/*`), `native/patches/` (`UPSTREAM.md`, `0*.patch`), `native/build/` (`deps.sh`, `ffmpeg.sh`, `package.sh`), `packages/mpv_kit/lib/src/ffi/bindings.dart`, `packages/mpv_kit_libs/{hook/build.dart,lib/src/bundles.dart,lib/src/bundle.dart}`, `packages/mpv_kit_video/{assets/anime4k/MANIFEST.txt,src/*,windows/*,linux/*}`, `tools/{check_patches.sh,pin_bundles.dart,check_consistency.dart}`, `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`, `.planning/phases/{24-lcyc,27-resz,28-legal,29-bugcln}/`, `.planning/research/{resz-evidence,.cache}/`
**Files scanned:** 26 source/evidence files read or targeted-grepped; full tracked repository queried via `git grep` and `git ls-files`
**Pattern extraction date:** 2026-12-03
