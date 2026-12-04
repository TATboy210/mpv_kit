# Phase 28: LEGAL 合规与发布 - Pattern Map

**Mapped:** 2026-12-03
**Files analyzed:** 11 (8 modified/created deliverables + 3 read-only version/release surfaces)
**Analogs found:** 11 / 11

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `NOTICE` | config / legal-doc | file-I/O | `NOTICE` (lines 1-46, existing mpv/GPL/SPIRV-Cross bullet blocks) + `packages/mpv_kit_video/assets/anime4k/LICENSE` & `MANIFEST.txt` | exact |
| `packages/mpv_kit/README.md` | doc | file-I/O | `packages/mpv_kit/README.md` (lines 198-201) + `NOTICE` (lines 4, 11-16) | exact |
| `.github/workflows/release.yml` | config / CI | event-driven | `.github/workflows/release.yml` (lines 1-15 header comments; lines 372-421 publish job) | exact |
| `.planning/phases/28-legal/28-RE-POSTURE.md` *(NEW, local-only, NEVER committed — D-01)* | doc / governance | file-I/O | `.planning/phases/27-resz/27-VERIFICATION.md` (lines 151-162 P1-P5 table, lines 191-203 user dispositions) | exact |
| `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` | doc | file-I/O | `local/resz-report-full` (`1c1a5a7`, working-tree §1-§8) + `27-VERIFICATION.md` (lines 167-171) | exact |
| `.planning/phases/27-resz/27-03-SUMMARY.md` | doc | file-I/O | `local/resz-report-full` (`ef11aad`) + `27-VERIFICATION.md` (lines 167-171) | exact |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | config / generated | transform (tool-generated) | `tools/pin_bundles.dart` (lines 1-92) + commit `66977b1` (`v0.1.5` pin) & `v0.1.6-pre` pin | exact |
| `packages/{mpv_kit,mpv_kit_video,mpv_kit_libs}/{pubspec.yaml,CHANGELOG.md}` | config / release-meta | file-I/O | commit `23c49f7` (`chore(release): bump mpv_kit packages to 0.1.7`) | exact |

---

## Pattern Assignments

### 1. `NOTICE` (config / legal-doc, file-I/O) — LEGAL-01

**Analogs:**
- Format analog: `NOTICE` (lines 28-35, third-party bundled assets bullet style)
- Source-of-truth attribution: `packages/mpv_kit_video/assets/anime4k/LICENSE` (lines 1-21) and `packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` (lines 1-16)

**Existing bullet format** (`NOTICE` lines 28-35):
```text
* The Windows bundles additionally contain SPIRV-Cross (spirv-cross-c-shared)
  and shaderc (shaderc_shared), plus the SPIRV-Tools, SPIRV-Headers and
  glslang code linked into them. All are built from pinned source archives
  by native/build/deps.sh; they are licensed under Apache-2.0 (SPIRV-Cross,
  shaderc, SPIRV-Tools), an MIT-style license (SPIRV-Headers) or BSD/MIT-style
  licenses (glslang). Their license texts are shipped in the bundle under
  share/licenses/.
```

**Attribution source of truth** (`packages/mpv_kit_video/assets/anime4k/LICENSE` lines 1-3):
```text
MIT License

Copyright (c) 2019 bloc97
```

**Asset inventory verification** (`packages/mpv_kit_video/assets/anime4k/MANIFEST.txt` lines 1-15):
- 14 `.glsl` shader files (`Anime4K_*.glsl`, v4.0.1) + `./LICENSE` (sha256 `5bad448b737378e3d0c977ad0d0521fa37ad279a7e76ea9a31d9257eeb6953f5`).
- Copy pattern: Append one `* ` bullet paragraph matching the 2-space hanging-indent style of `NOTICE` naming `packages/mpv_kit_video/assets/anime4k/`, Anime4K v4.0.1, `Copyright (c) 2019 bloc97`, `MIT License`, and pointing to `packages/mpv_kit_video/assets/anime4k/LICENSE` (and `MANIFEST.txt`). Do not alter existing bullets (lines 1-45).

---

### 2. `packages/mpv_kit/README.md` (doc, file-I/O) — LEGAL-02 / D-02

**Analog:** `packages/mpv_kit/README.md` (lines 198-201) + `NOTICE` (lines 4, 11-16)

**Current false LGPL claim to replace** (`packages/mpv_kit/README.md` lines 198-201):
```markdown
## License

MIT. libmpv itself is LGPL-2.1-or-later in the builds distributed by
mpv_kit; see the [repository](https://github.com/TATboy210/mpv_kit).
```

**Canonical single-source-of-truth facts** (`NOTICE` lines 4, 11-16):
```text
* packages/**, tools/**, example/**  — MIT (see LICENSE).
...
* Binaries distributed by mpv_kit (v0.1.0-dev.10 and later) are built with
  -Dgpl=true and include GPL-only components: libcdio/libcdio-paranoia
  (GPL-3.0+), libdvdnav/libdvdread/libdvdcss (GPL-2.0+). The combined libmpv binary is
  therefore distributed under **GPL-3.0-or-later**. ... The Dart packages themselves remain MIT.
```

**Pattern to apply (D-02):** Replace lines 200-201 with a single factual sentence: Dart packages are MIT; prebuilt libmpv binaries distributed by mpv_kit are GPL-3.0-or-later — see [`NOTICE`](https://github.com/TATboy210/mpv_kit/blob/main/NOTICE) for the full license inventory. Do not inline third-party component lists in README.

---

### 3. `.github/workflows/release.yml` (config / CI, event-driven) — LEGAL-02 / REL-01

**Analog:** `.github/workflows/release.yml` (lines 1-15 header; lines 372-421 publish job)

**Stale audit comment to clean** (`.github/workflows/release.yml` lines 1-14):
```yaml
# Release tier: redistributable GPL-3.0+ (full) libmpv for every target.
#
# native/build/build.sh builds everything from pinned, sha256-verified
# sources: the dependencies (deps.sh, cached per target), an LGPL FFmpeg
# (ffmpeg.sh, license gate) and the patched mpv with an explicit feature
# set. Nothing optional comes from the runner's package manager, so the
# bundles run on more than the build machine:
#   * Linux bundles are built in Ubuntu 22.04 (glibc 2.35 baseline);
#   * macOS bundles target macOS 12;
#   * Windows bundles need Windows 10+ (UCRT).
# The bundle is audited (no GPL libraries, FFmpeg resolved from our prefix,
# exported ABI, minimum OS) and the packaged copy itself is tested with the
# build prefix hidden before upload. Pushing a v* tag publishes the bundles
# to a GitHub Release.
```
- **Exact stale phrase:** line 11 `no GPL libraries, ` contradicts line 1 (`GPL-3.0+ (full)`) and `NOTICE` lines 11-16. Remove only the stale `no GPL libraries` audit wording; touch zero functional workflow lines in LEGAL-02.
- **REL-01 note on lines 417-420:** Currently `gh release create "$GITHUB_REF_NAME" release/* ... --prerelease --notes "... Prerelease bundle; promotion to a stable release is a later, separately approved step. ..."` (added in `4e1bff7` for `v0.1.6-pre`). When promoting `v0.1.8` as a stable release in REL-01, either update `--prerelease`/notes (with user approval) or promote the release explicitly after creation.

---

### 4. Local-Only RE Posture Document (`.planning/phases/28-legal/28-RE-POSTURE.md`, NEW, local-only) — LEGAL-03 / D-01

**Analog:** `.planning/phases/27-resz/27-VERIFICATION.md` (lines 151-162, 191-203)

**Source red lines to formalize** (`27-VERIFICATION.md` lines 155-162 & 196-202):
```markdown
| # | Deduplicated Prohibition | Source Plans | Automated Check | Human Resolution |
|---|---|---|---|---|
| P1 | Zero RE-derived code or decompiled C/C++ pseudocode in MIT packages, repo scripts, or `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` (GPL red line, SC4 / LEGAL-03) | 27-01, 27-03 | Negative regex exit 1 (0 hits); full read confirms behavioral-spec only; zero MIT package diff | RESOLVED — user signed off 2026-12-02 |
| P2 | Zero prebuilt binaries (`mpv.exe`/`mpv.com`/`.7z`) or Ghidra project files tracked/copied/redistributed; never execute `mpv.exe`/`mpv.com` on dev host | 27-01, 27-03 | `git ls-files` exit 1 (0 hits); `! test -d ghidra-work-resz`; Tier 5 explicitly omitted | RESOLVED — user signed off 2026-12-02 |
| P3 | `.planning/research/resz-evidence/` never `git add -f` or tracked (D-06 irreversible posture) | 27-01, 27-02, 27-03 | `git ls-files` & `git status` empty; absent from pushed `b7bebe4`; `binary-identity.txt` hash `19fd5f0971227b55` intact | RESOLVED — user signed off 2026-12-02 |
| P4 | Pure desk research: zero diff to `packages/`, `example/`, `native/`; zero live experiments; zero RE-1 rebuild-byte-diff | 27-01, 27-02, 27-03 | Product & protected-surface diffs empty; zero test execution artifacts; RE-1 explicitly banned | RESOLVED — user signed off 2026-12-02 |
| P5 | Zero unmeasured architecture-layer conclusions written as findings in persistent memory (D-04); report MUST NOT be pushed/publicly released prior to Phase 28 LEGAL-01/LEGAL-03 | 27-03 | Memory D-04 compliance clean (`假说=12`, 0 architecture findings); `b7bebe4` clean draft on dev branch, `1c1a5a7..ef11aad` held local | RESOLVED — user signed off 2026-12-02 |
```

**Hard constraint (D-01):** File lives ONLY under `.planning/phases/28-legal/` (gitignored or never staged/committed to public repo — verify `.gitignore` or keep untracked/local-only per D-01 "不入库、不公开"). Formalizes the 3 core postures ("逆向派生代码不进任何发布产物、预构建二进制不再分发、调查证据仅本地保存") + P1-P5 red lines + machine-enforced gates (protected-surface diff, `git ls-files` evidence gate, pseudocode negative regex).

---

### 5. Phase 27 Notes Release Gate (`docs/reverse-engineering/04-resz-smooth-resize-investigation.md` & `.planning/phases/27-resz/27-03-SUMMARY.md`) — LEGAL-01 / D-03

**Analog:** `local/resz-report-full` (`1d09da0`, containing `1c1a5a7` §4-§8 + `ef11aad` `27-03-SUMMARY.md`) + `27-VERIFICATION.md` lines 167-171

**Stale "zero push" lines to correct upon D-03 spot-check approval:**
1. `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` line 4:
   ```markdown
   - **Status:** draft / pending Phase 28 LEGAL-01 review gate（仅本地分支留档，通过 LEGAL-01 / LEGAL-03 审查门前禁止 `git push` 或公开发布）
   ```
2. `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` line 435:
   ```markdown
   4. **Phase 28 LEGAL-01 / LEGAL-03 审查门控**：本报告与 Phase 27 全部调查记录在通过 **Phase 28 `LEGAL-01`（许可合规核对）与 `LEGAL-03`（RE 姿态成文与人工审查门）** 之前，仅留存于本地开发分支，**禁止执行 `git push` 或对外公开发布**。
   ```
3. `.planning/phases/27-resz/27-03-SUMMARY.md` lines 44 & 125:
   ```markdown
   - "Held all Phase 27 commits locally on feat/mpv-master-upgrade with zero git push, handing off docs/reverse-engineering/04-resz-smooth-resize-investigation.md cleanly to Phase 28 LEGAL-01 / LEGAL-03 review gates"
   ...
   - [x] Zero `git push` executed — awaits Phase 28 LEGAL-01 / LEGAL-03 review and user authorization
   ```

**D-03 release sequence:**
1. Spot-check §3 (provenance & `best-effort provenance`), §7 (hypothesis catalog & D-04), §8 (LEGAL-01/03 statements) + orchestrator summary of remaining sections → user approval.
2. Correct stale "zero push" wording in report lines 4/435 and `27-03-SUMMARY.md` lines 44/125.
3. Restore/commit §4-§8 full report and `27-03-SUMMARY.md` from `local/resz-report-full` (`1c1a5a7`, `ef11aad`).
4. Delete temporary backup ref `local/resz-report-full` (`git branch -D` / `git update-ref -d`).

---

### 6. Bundle Pin Flow (`packages/mpv_kit_libs/lib/src/bundles.dart`) — REL-01

**Analog:** `tools/pin_bundles.dart` (lines 1-92) + commit `66977b1` (`chore(libs): pin bundles to v0.1.5`) + `packages/mpv_kit_libs/lib/src/bundles.dart` (lines 1-36)

**Tool invocation pattern** (`tools/pin_bundles.dart` lines 3-8, 77-91):
```dart
// usage:
//   dart run tools/pin_bundles.dart <tag>      rewrite the pins
//   dart run tools/pin_bundles.dart --check    verify pins against the
//                                              pinned tag's SHA256SUMS (CI)
```
**Generated target structure** (`packages/mpv_kit_libs/lib/src/bundles.dart` lines 18, 28-35):
```dart
const bundleTag = 'v0.1.6-pre';
...
const bundleSha256 = <String, String>{
  'linux-arm64': 'c5d2122572516a82faaf4b645105ff23ca0498c2911432ed6f3897c7ab1651c4',
  'linux-x64': '6e55db4567a48aa2101d2cb809cccd010a91a59e2df06e60893a75edf20d0fac',
  'macos-arm64': '2f6797834f688b439910e659b771837702d3be82fa4cb6ac1c2fad4cc113d920',
  'macos-x64': '21b6afc915298b2b296f022a17c4c61ac1f02c6bdcddc1338bbdf471e6170cc0',
  'windows-arm64': 'aaf83448d94bbed4837e1c4d8dd0a9420d359f9c79458339eb1b8fdfa9402566',
  'windows-x64': '41c28eaecf2ca5dc12add03a58bd0b47aeabf2925799b1332c86e6b642e7f798',
};
```
- **Rule:** Never hand-edit `bundleSha256`; always run `dart run tools/pin_bundles.dart <tag>` after GitHub Release publishes `SHA256SUMS`, then verify with `dart run tools/pin_bundles.dart --check` (`PINS OK tag=<tag> targets=6`). Update doc comments on lines 11-17 & 26-27 to reflect the new tag.

---

### 7. Read-Only / Release Version Surfaces (`pubspec.yaml` x3 + `CHANGELOG.md` x3) — REL-02

**Analog:** commit `23c49f7` (`chore(release): bump mpv_kit packages to 0.1.7`)

**Current versions (all 3 at `0.1.7`, bump target `0.1.8`):**
- `packages/mpv_kit/pubspec.yaml` line 6: `version: 0.1.7`
- `packages/mpv_kit_libs/pubspec.yaml` line 6: `version: 0.1.7`
- `packages/mpv_kit_video/pubspec.yaml` line 6: `version: 0.1.7` (also check `dependencies:` lines 21 & 24: `mpv_kit: ^0.1.2`, `mpv_kit_libs: ^0.1.2`)

**Prior bump commit pattern** (`23c49f7`):
```text
 packages/mpv_kit/CHANGELOG.md       |  4 ++++
 packages/mpv_kit/pubspec.yaml       |  2 +-
 packages/mpv_kit_libs/CHANGELOG.md  |  4 ++++
 packages/mpv_kit_libs/pubspec.yaml  |  2 +-
 packages/mpv_kit_video/CHANGELOG.md | 16 ++++++++++++++++
 packages/mpv_kit_video/pubspec.yaml |  2 +-
```

---

## Shared Patterns

### Per-Action External Release Approval Protocol (REL-01 → REL-02)
**Source:** `28-CONTEXT.md` (lines 13-14, 42-45, 99-100) + `ROADMAP.md` §Phase 28 (line 378) + `27-VERIFICATION.md` (lines 191-203 audit trail)
**Apply to:** Every external-facing release action:
1. **Strict ordering:** REL-01 (all gates green → tag `v0.1.8` → GitHub Release 8 assets + `SHA256SUMS` self-verification → `dart run tools/pin_bundles.dart v0.1.8` + `--check` → commit & push pin) MUST complete before REL-02 (`dart pub publish --dry-run` on all 3 packages → `dart pub publish` in dependency order: `mpv_kit` → `mpv_kit_libs` → `mpv_kit_video`).
2. **Individual AskUserQuestion gates:** Each external action (pushing tag / creating GitHub Release, pushing pin commit, each `pub publish`) requires its own explicit user approval recorded in the execution/verification audit trail. Approving the roadmap or plan does NOT approve any release action.
3. **Dry-run first:** `dart pub publish --dry-run` MUST pass with 0 errors before requesting approval for live `pub publish`.

### Protected Surface & Machine-Enforced Compliance Gates
**Source:** `27-VERIFICATION.md` (lines 123-128)
**Apply to:** All Phase 28 plans before tagging/publishing:
- `git ls-files .planning/research/resz-evidence/` → empty (D-06)
- `git ls-files .planning/phases/28-legal/28-RE-POSTURE.md` → empty (D-01 local-only)
- `git ls-files | grep -iE '(\.(exe|7z|gpr)$|\.rep/)'` → exit 1 (P2)
- `grep -inE '`{3}(c|cpp|c\+\+)|FUN_[0-9a-f]{6,}|undefined[1248]|param_[0-9]+' docs/reverse-engineering/04-*.md` → exit 1 (P1)
- `dart run tools/pin_bundles.dart --check` → `PINS OK tag=v0.1.8 targets=6`

## No Analog Found

None — all 11 files/surfaces have exact tracked analogs in the repository.

## Metadata

**Analog search scope:** `NOTICE`, `packages/mpv_kit/`, `packages/mpv_kit_video/assets/anime4k/`, `packages/mpv_kit_libs/`, `.github/workflows/`, `tools/`, `docs/reverse-engineering/`, `.planning/phases/27-resz/`, git history (`v0.1.6-pre`, `66977b1`, `23c49f7`, `local/resz-report-full`)
**Files scanned:** 14
**Pattern extraction date:** 2026-12-03
