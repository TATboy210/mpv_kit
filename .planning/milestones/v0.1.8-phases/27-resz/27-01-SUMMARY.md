---
phase: 27-resz
plan: 01
subsystem: reverse-engineering-provenance
tags: [resz, provenance, sigstore, slsa, ghidra-12.2, pe-audit, mpv-winbuild, desk-research]

# Dependency graph
requires:
  - phase: 23-vendor
    provides: "RESZ-01 local evidence rescue archive (.planning/research/resz-evidence/, read-only, gitignored) + v0.42.0 vendored mpv baseline"
  - phase: 24-lcyc
    provides: "v0.42.0 baseline verification confirming LCYC-01 invariants"
provides:
  - "RESZ-02 provenance verification chain (Tier 1-4 + static PE/strings + Tier 6 Ghidra 12.2 bounded structural comparison) in docs/reverse-engineering/04-resz-smooth-resize-investigation.md §1-§3"
  - "Offline .7z settlement & surviving Sigstore SLSA v1 attestation verification pinning local Downloads archive to zhongfly/mpv-winbuild @ 139f1eed320e (Daily Build 37927355727) + shinchiro/mpv-winbuild-cmake @ b2856ee6deed + unmodified mpv-player/mpv @ fd9265a905"
  - "Timeline disproof of 'behind upstream' (fd9265a905 is 339 commits older than v0.42.0; PR #18842 merged 2026-11-19 postdates both) and #15099 misattribution correction"
  - "D-03 4h-timeboxed Ghidra 12.2 pure-Java structural index & Q1-Q4 named-questions suspect list (outside-repo workspace D:/ghidra-work-resz/)"
affects: [27-02, 27-03, 28-legal, resz-f1]

# Actuals (#2632) & Commit Ledger (#3968)
actuals:
  tokens: 12724
  tasks: 2
  commits: 2
commits: 2
plan_head_before: ffefc5346563c34ddc9e29426a8dba7e6915cb45
plan_head_after: 348560ad0982e2706f3bca3a2a95ee243330f07e

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Pure-Java Ghidra 12.2 headless structural inspector (InspectMpv.java + TuneAnalyzers.java) outside repo with zero decompiler calls"
    - "Tiered provenance reporting with mandatory best-effort provenance & identity != provenance qualifiers"

key-files:
  created:
    - docs/reverse-engineering/04-resz-smooth-resize-investigation.md
  modified: []

key-decisions:
  - "Pinned local Downloads .7z (33,549,707 bytes, sha256 ae545559...f6a9) to zhongfly/mpv-winbuild @ 139f1eed320e Daily Build 37927355727 via exact hash match, surviving Sigstore SLSA v1 attestation (gh attestation verify exit 0), PE TimeDateStamp (12:08:10Z), and mpv.exe mtime (12:12:55.382Z vs strip step :11480 at 12:12:55.308Z)"
  - "Confirmed zero mpv source patches in dual-repo recipes (run-37927355727.log:11477 No patch step for 'mpv') and disproved 'behind upstream' (fd9265a905 is 339 commits older than v0.42.0; PR #18842 merged 2026-11-19 postdates both; #15099 is a Linux memory-leak issue, not resize)"
  - "Retained strict best-effort provenance and identity != provenance qualifiers despite surviving .7z Sigstore attestation, because release 2026-10-09-fd9265a905 is purged, inner third-party source trees were fetched/cache-restored dynamically, and LLVM/MinGW LTO builds are non-reproducible"
  - "Tuned Ghidra 12.2 Pass B via -preScript TuneAnalyzers.java (disabling Decompiler Switch Analysis / Embedded Media / Function ID / DWARF / PDB) + -analysisTimeoutPerFile 2700 to stay inside both runtime background limits and D-03's 4h cap (actual 2h 19m 41s), delivering quantitative xrefs + Q1-Q4 named-questions suspect list"

patterns-established:
  - "Ghidra 12.2 pure-Java headless script pattern on hosts lacking Jython and PyGhidra venv (external scratch D:/ghidra-work-resz/, zero decompiler invocation, zero repo pollution)"
  - "Proxy-aware authenticated GitHub API invocation using GH_TOKEN=$GITHUB_PERSONAL_ACCESS_TOKEN when default gh keyring token is invalid"

requirements-completed: [RESZ-02]

# Metrics
duration: 166min
completed: 2026-12-02
status: complete
---

# Phase 27 Plan 01: RESZ-02 Provenance Chain & Ghidra 12.2 Structural Comparison Summary

**Verified the Tier 1–4 + Tier 6 provenance chain for prebuilt `mpv.exe` (`v0.41.0-1113-gfd9265a90`), cryptographically pinning the local `.7z` via surviving Sigstore SLSA v1 attestation to `zhongfly/mpv-winbuild @ 139f1eed320e` (Daily Build `37927355727`, LLVM/Clang 23.1.1) + `shinchiro/mpv-winbuild-cmake @ b2856ee6deed` + unmodified `mpv-player/mpv @ fd9265a905`, ruling out private winbuild patches and "behind upstream" myths, and landing §1–§3 of `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` within D-03's 4h Ghidra timebox.**

## Performance

- **Duration:** 166 min (2h 46m; of which Tier 6 Ghidra 12.2 wall-clock was 2h 19m 41s, strictly under D-03's 4h cap)
- **Started:** 2026-12-02T11:26:34Z
- **Completed:** 2026-12-02T14:12:33Z
- **Tasks:** 2 / 2
- **Files modified (in repo):** 1 (`docs/reverse-engineering/04-resz-smooth-resize-investigation.md`)
- **Product code diff:** 0 (`packages/`, `example/`, `native/` untouched)

## Accomplishments

- **Task 1 (Tracer — Tier 1–4 provenance core → report §1 & §2):**
  - Re-verified `mpv.exe` (121,823,744 bytes, SHA-256 `b9eef8b7bdf6c685c4ef0673388a01005eaa7b697677d439dd89d1589d8999e8`, unique embedded string `v0.41.0-1113-gfd9265a90`) without executing any binary (Tier 5 omitted per D-01 / T-27-01).
  - Settled the local archive `C:/Users/REDACTED/Downloads/mpv-x86_64-20261009-git-fd9265a905.7z` offline: `33,549,707` bytes, SHA-256 `ae54555964ddd7c7b92010cec8a1892d0b01245991f876d3f63dfcb59b55f6a9` — **exact match** to Daily Build `37927355727` (`run-37927355727.log:11835,12404`, Artifact ID `11614788667`), ruling out earlier CI Build `37921161855` (`008a7861...439b`, 33,538,902 bytes). Confirmed `mpv.exe` mtime (`12:12:55.382Z`) falls 74 ms after `[64/69] Stripping mpv binaries` (`12:12:55.308Z`, `:11480`).
  - Verified upstream `mpv-player/mpv` via authenticated read-only GitHub API: `compare/v0.41.0...fd9265a905` yields `ahead_by=1113` (exact `git describe` match); `compare/fd9265a905...v0.42.0` yields `ahead_by=339, files_len=253 < 300` (untruncated), supplemented by `commits?path=video/out` confirming `vo_gpu.c` had 0 commits and `w32_common.c` had only 2 unrelated commits; PR `#18842` (`w32_common: resizing fixes again...`, merged `2026-11-19T13:43:41Z`) postdates both baselines; `#15099` is `Memory leak starves playback` (`os:linux`), whereas `#7204` / `#12685` are the canonical resize/scale discussions.
  - Verified dual-repo recipes (`zhongfly/mpv-winbuild @ 139f1eed320e` + `shinchiro/mpv-winbuild-cmake @ b2856ee6deed`): zero mpv source patches (`run-37927355727.log:11477` `[61/69] No patch step for 'mpv'`); refined toolchain fact (Arch container + LLVM/Clang 23.1.1 + `lld` + `libc++`, not GCC) and refined `resz-evidence/README.md` detail (`37921161855` ran on `f5eae1888170`, 12 min before `139f1eed320e` was committed).
  - Discovered that GitHub Sigstore SLSA v1 attestations for **both** `.7z` digests survived the upstream release purge (`release-2026-10-09-fd9265a905.purged.txt`), and ran `gh attestation verify` on the local `.7z` with **exit code 0** (`invocationId: .../runs/37927355727/attempts/1`, `gitCommit: 139f1eed320e...`), while preserving strict `best-effort provenance` & `identity ≠ provenance` boundaries for source-to-binary attribution.
- **Task 2 (Cheapest-first PE/strings audit + bounded Tier 6 Ghidra 12.2 comparison → report §3):**
  - Ran pure-stdlib read-only `python3 -I D:/ghidra-work-resz/pe_inspect.py`: confirmed stripped PE32+ AMD64 GUI binary, 47 system DLL imports (`USER32` 179, `dwmapi` 7, `vulkan-1` 10, `OPENGL32` 4, `SHCORE` 1), PE `TimeDateStamp` `2026-10-09T12:08:10Z` inside Daily Build `37927355727`, 303 embedded `/__w/mpv-winbuild/mpv-winbuild/mpv-winbuild-cmake/build64/...` LLVM/Clang CI paths, zero non-upstream patch markers, and 1:1 64-bit `.rdata` `m_option[]` pointers for Win32 resize options.
  - Froze named questions Q1–Q4 (`D:/ghidra-work-resz/named-questions.txt`) before invoking Ghidra.
  - Executed pure-Java Ghidra 12.2 headless two-pass inspection (`InspectMpv.java` + `TuneAnalyzers.java`, zero decompiler usage, all artifacts outside repo at `D:/ghidra-work-resz/`) in `2h 19m 41s` total (<= D-03 4h cap): recovered 73,439 functions, 1,046 external symbols, Win32 IAT call-site counts (`CreateWindowExW` 10, `SetWindowPos` 11, `GetClientRect` 15, `MonitorFromWindow` 5, `DwmFlush` 3), and anchor xrefs (`swapchain` 132, `libplacebo` 720, `shaderc` 28, `v0.41.0-1113-gfd9265a90` 5, `gpu-next` 2, `vo_gpu` 2), delivering the Q1–Q4 suspect list for bounded-timeout unresolved items and §3.3's comprehensive open-source repository attribution.

## Task Commits

Each task was committed atomically on local branch `feat/mpv-master-upgrade` (zero `git push` per Phase 27 / Phase 28 LEGAL-01 gate):

1. **Task 1 (tracer): Tier 1–4 provenance core → report §1 & §2** — `934f058` (`docs(27-01): RESZ-02 tracer — Tier 1-4 provenance chain verified, report §1-§2`)
2. **Task 2: Static PE/strings audit + Ghidra 12.2 structural comparison → report §3** — `348560a` (`docs(27-01): RESZ-02 static PE/strings + Ghidra 12.2 structural comparison, report §3`)

## Files Created/Modified

- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` — Created and completed §1–§3 (Chinese prose + English technical terms per D-05; `Status: draft / pending Phase 28 LEGAL-01 review gate`; zero pseudocode, zero GPL script excerpts).
- Outside-repo scratch workspace (NOT tracked in git): `D:/ghidra-work-resz/` (`pe_inspect.py`, `pe-audit.txt`, `strings-hits.txt`, `named-questions.txt`, `InspectMpv.java`, `TuneAnalyzers.java`, `pass-a-index.txt`, `pass-b-struct.txt`, `pass-a.log`, `pass-b-attempt1-killed-at-1h.log`, `pass-b-v2.log`, `resz_mpv.gpr`, `resz_mpv.rep/`).

## Decisions Made

- Settled local Downloads `.7z` definitively to Daily Build `37927355727` (`139f1eed320e`) rather than CI Build `37921161855` (`f5eae1888170`).
- Recorded surviving Sigstore SLSA v1 attestation as cryptographic proof of the `.7z` → GHA run link while maintaining `best-effort provenance` and `identity ≠ provenance` for source-to-binary attribution.
- Recorded the empirical toolchain correction (LLVM/Clang 23.1.1 + `lld` + `libc++` instead of GCC) and `37921161855` HEAD correction (`f5eae1888170` instead of `139f1eed320e`) for downstream 27-03 and persistent memory updates.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Tuned Ghidra 12.2 Pass B analyzers and 2700s per-file timeout to avoid background-task 1h kill and decompiler stall**
- **Found during:** Task 2 (Tier 6 Ghidra 12.2 headless Pass B)
- **Issue:** Running Pass B with default Ghidra analyzers and `-analysisTimeoutPerFile 10800` stalled inside `Decompiler Switch Analysis` and `Embedded Media` on 97 MB of statically linked codecs, causing the background command to hit the runtime's ~60-minute execution kill limit before `InspectMpv.java` could run. Additionally, two minor Ghidra 12.2 Java API signatures (`findBytes` overload and `getExternalSymbols` vs `getExternalFunctions`) needed adjustment during Pass A.
- **Fix:** Fixed `InspectMpv.java` to use `Memory.findBytes(Address, byte[], byte[], boolean, TaskMonitor)` and `SymbolTable.getExternalSymbols()`, added `-preScript TuneAnalyzers.java` (outside repo at `D:/ghidra-work-resz/`) to disable `Decompiler Switch Analysis`, `Decompiler Parameter ID`, `Embedded Media`, `Aggressive Instruction Finder`, `Function ID`, `DWARF`, and `PDB Universal` while preserving all disassembly and x86-64 reference analyzers, and ran Pass B v2 with `-analysisTimeoutPerFile 2700` (45 min). Pass B v2 stopped cleanly at 2700s, ran `InspectMpv.java`, wrote `pass-b-struct.txt`, and exited 0 within `2h 19m 41s` total wall-clock (strictly inside D-03's 4h cap).
- **Files modified:** Outside-repo scripts only (`D:/ghidra-work-resz/InspectMpv.java`, `D:/ghidra-work-resz/TuneAnalyzers.java`); recorded transparently in `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` §3.2.2.
- **Commit:** `348560a` (report §3 documentation)

## Known Stubs

None — report §1–§3 contains zero stubs or placeholders (§4–§8 are explicitly scoped to Plan 27-03).

## Evidence & Compliance Gate Verification

- **Task 1 automated verify gate:** PASSED (all §1–§2 anchors, `best-effort provenance`, `identity ≠ provenance`, `v0.41.0-1113-gfd9265a90`, `139f1eed320e`, `b2856ee6deed`, `37921161855`, `37927355727`, `37941083740`, `attestation`, `18842` present; `git ls-files .planning/research/resz-evidence/` empty).
- **Task 2 automated verify gate:** PASSED (§3, `Ghidra 12.2`, dual repo names present; negative decompiler/C++ regex returned exit 1 / zero hits; `git ls-files` zero `.exe`/`.7z`/`.gpr`/`.rep/` hits; `git status --porcelain -- packages/ example/ native/ ':!**.claude/**' ':!**.mimosa/**'` empty).
- **Zero `git push`:** Verified (commits remain local on `feat/mpv-master-upgrade`, gated by Phase 28 LEGAL-01).

## Next Phase Readiness

- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` §1–§3 is complete and ready for Plan 27-03 to append §4–§8 (architecture comparison, labeled hypothesis catalog, RESZ-F1 candidate directions) and update the external persistent memory file under D-04.
- Plan 27-02 (`27-RESZ-F1-LADDER-DESIGN.md`) runs in parallel in Wave 1 and can cite the finalized `Daily Build 37927355727` + LLVM/Clang 23.1.1 provenance facts from §1–§3.

## Self-Check: PASSED

- `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`: FOUND
- `.planning/phases/27-resz/27-01-SUMMARY.md`: FOUND
- Task 1 commit `934f058`: FOUND (ancestor of HEAD)
- Task 2 commit `348560a`: FOUND (ancestor of HEAD)
- Hard red lines verified: D-06 evidence directory untracked, zero product code diff, zero binaries/Ghidra projects tracked, zero decompiled pseudocode, zero `git push`.

