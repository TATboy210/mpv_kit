# Phase 24: LCYC 基线重验 - Pattern Map

**Mapped:** 2026-11-30
**Files analyzed:** 30+ (verification phase: ~27 consumed/run read-only, 3-4 created/modified)
**Analogs found:** 29 / 31 (2 items have no in-repo analog — see No Analog Found)

**Phase character:** This is a *re-verification* phase (LCYC-01/02): almost everything is
existing test assets being RE-RUN against the pinned v0.1.6-pre (client API 2.6) dylib.
So "patterns" here are **command shapes, output-line contracts, assertion excerpts, and
band sources** — not new-code templates. Only four work products are created/modified:
the re-freeze manifest, the local golden runner scripts (build/phase24), an adapted RTX
session wrapper, and progress lines in STATE/ROADMAP docs.

**Tracked-source gate audit (done):** every analog path below was checked with
`git ls-files`. Two exceptions are explicitly flagged and handled:
- `build/phase17/goldens/{build_all.bat,run_all.sh}` are **gitignored local tooling**
  (`.gitignore:2 build/`), never tracked in any commit. They exist only on this machine.
  Their full content is **inlined below** so the plan does not depend on the untracked
  path; the Phase 24 copies will likewise be untracked build-dir artifacts (by design).
- `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.6-pre/` is the bundle runtime
  cache — a consumed *data source*, never a pattern analog.

## File Classification

### Consumed / run (read-only — DO NOT MODIFY)

| Asset | Role | Data Flow | Closest Analog / Pattern Source | Match |
|---|---|---|---|---|
| `native/tests/golden/{sw,vk,vk_fallback,vk_retire_twice,sw_retire_twice}.txt` (5 frozen fixtures) | test-fixture | transform (byte-exact trace) | self — format defined in `api_override.txt` header (lines 1-23) | exact |
| `native/tests/golden/{chain,linux_chain,api_override,fault}.txt` (4 unfrozen-manifest fixtures) | test-fixture | transform | `native/tests/golden/api_override.txt` lines 1-23 | exact |
| `native/tests/video_renderer_golden_{sw,vk,vk_fallback,vk_retire_twice,sw_retire_twice}.cc` | test (frozen binaries) | transform | `native/tests/meson.build:71-120` registration | exact |
| `native/tests/video_renderer_api_test.cc` | test (reason-grammar runner) | request-response | meson.build:172-178 | exact |
| `native/tests/video_renderer_fault_test.cc` | test (native failure injection) | event-driven | `docs/perf/fallback-uhd-regression.md` VER-01 table (79-91) | exact |
| `native/tests/renderer_harness.h` | test-utility (fake libmpv; links no real libmpv) | — | meson.build comment "the golden set above is frozen" | exact |
| `native/tests/render_d3d11_smoke.c` | test (shader-cache smoke, gpu-next/Windows only) | file-I/O (cache dir) | self — cache contract lines 18-26, 443 | exact |
| `native/tests/meson.build` | config (test registration) | build | self | exact |
| `packages/mpv_kit/test/api_freeze_test.dart` | test (reflection freeze) | transform | self — baseline+seams pattern lines 18-35 | exact |
| `packages/mpv_kit/test/mpv_test.dart` | test (post-dispose StateError suite) | request-response | self — group at lines 248-310 | exact |
| `packages/mpv_kit/test/failure_injection_test.dart` | test (Dart failure injection, 9 tests) | event-driven | self | exact |
| `packages/mpv_kit/test/lifecycle_test.dart` | test (1000-cycle soak) | event-driven/batch | self — invocation contract lines 1-14 | exact |
| `packages/mpv_kit/dart_test.yaml` | config (tag skip) | — | self | exact |
| `example/integration_test/uhd_endurance_test.dart` | test-harness (4K endurance) | streaming | self — env surface lines 5-10, gates 316-337 | exact |
| `example/integration_test/backend_soak_test.dart` | test-harness (100-round soak) | event-driven | self — SOAK contract lines 47-50, asserts 301-317 | exact |
| `example/integration_test/texture_probe_test.dart` | test-harness (matrix probe) | request-response | consumed via `tools/backend_matrix.sh` | exact |
| `example/integration_test/soak_memory.dart` | utility (pre-registered memory rule) | transform | self — constants lines 15-33, verdict 83-105 | exact |
| `example/test/soak_memory_test.dart` | test (rule pin, pre-registered 2296c9a) | transform | self | exact |
| `tools/backend_matrix.sh` | utility (forced-backend matrix runner) | batch | self | exact |
| `tools/pinned_bundle_identity.sh` | utility (identity gate) | file-I/O verification | self | exact |
| `.github/workflows/native-verify.yml` | config (CI 6-target verify + matrix assert :527) | batch | self | exact |
| `.github/workflows/flutter-plugin.yml` | config (pinned-only INT-1/INT-2) | batch | self | exact |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | config (pin source of truth) | — | self — lines 18-35 | exact |
| `docs/perf/fallback-uhd-regression.md` | doc (Phase 17 band — primary like-for-like base) | — | VER-01 79-91, VER-02 101-110, VER-04 128-156 | exact |
| `docs/perf/2026-10-24-uhd-endurance.md` | doc (Phase 4 band — metric-gate definitions only) | — | self | exact |
| `.planning/milestones/v3.0-phases/{12,14,17}-*/evidence/golden-freeze*.sha256` | evidence (manifest supersession chain 12→14→14-rcc→17) | transform | `golden-freeze-17.sha256` | exact |
| `.planning/milestones/v3.0-phases/17-.../tools/{vram_sample.ps1,vram_verdict.dart}` | utility (VRAM sampler/verdict) | streaming | consumed by rtx_run.sh `--vram` | exact |
| hook cache `.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.6-pre/` | data (verified 2.6 dylib, Nov 30 15:03; NOT a pattern source) | file-I/O | `tools/pinned_bundle_identity.sh` proves it | n/a (data) |
| `build/phase17/goldens/{build_all.bat,run_all.sh}` | utility (local MSVC golden runner) — **UNTRACKED, gitignored** | batch | content inlined below | exact (local-only) |

### Created / modified (the actual work products)

| File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| Phase 24 re-freeze manifest `golden-freeze-24.sha256` (location: phase evidence dir — 23 precedent is `.planning/phases/<n-name>/`; older manifests live under `.planning/milestones/v3.0-phases/<n>-*/evidence/` — planner picks) | evidence | transform (sha256) | `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/evidence/golden-freeze-17.sha256` | exact |
| `build/phase24/goldens/{build_all.bat,run_all.sh}` (untracked, gitignored — by design) | utility (local golden runner) | batch | `build/phase17/goldens/*` (content inlined below) | exact |
| RTX session wrapper (adapted copy of `rtx_run.sh` into a Phase 24 tools dir, e.g. `.planning/phases/24-lcyc/tools/`; or reuse the milestone-17 script via path — discretion) | utility (gate→run→ledger) | batch | `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/tools/rtx_run.sh` (TRACKED) | exact |
| `.planning/STATE.md` / `.planning/ROADMAP.md` progress lines | doc | — | prior phase updates (trivial text edit, no code analog) | none needed |

## Pattern Assignments

### Created: `golden-freeze-24.sha256` (evidence, transform)

**Analog:** `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/evidence/golden-freeze-17.sha256` (entire file, 7 lines — quoted verbatim; supersession chain 12→14→14-rcc→17→24):

```
# Phase 17 re-freeze (17-01 decision=vk-flake choice=measure-split, ...); supersedes golden-freeze-14-rcc.sha256 (which superseded golden-freeze-14.sha256).
# Only native/tests/video_renderer_golden_vk.cc changed (vk-gpu-timeout judged as device wait + engine backoff, GOLDEN timing-info line); the other four lines are verbatim from golden-freeze-14-rcc.sha256.
4dd9194e8a231774b002d32e0d8ce5c18c05eac243192ae656f44ee636c6d3a4 *native/tests/renderer_harness.h
d6a33115ee93662b9effeb46f0fb3334778fbaadfa9b81ef637a0a64f49e2eab *native/tests/video_renderer_golden_sw.cc
5c2cb3be36701ca06cddddde028a0e45a19c0fa38facbc03c1b8053baf9181c9 *native/tests/video_renderer_golden_vk.cc
4aa10846a71202e2848b376854d3fdf896bbd28fdc3f2f45ada1fd6ff77a1f35 *native/tests/golden/sw.txt
29267e0b04f297305e10dc33af7efba6916420b50564ec6f54d044333ca65dae *native/tests/golden/vk.txt
```

**Format rules extracted:** `#` comment header carrying (a) supersession chain, (b) what
changed vs the previous manifest; then `sha256 <2-space> *<repo-relative-path>` lines
(sha256sum's binary-marker `*` form). Prior manifests pin exactly **5 files**
(renderer_harness.h + golden_sw.cc + golden_vk.cc + sw.txt + vk.txt); the other 7
fixtures are frozen by review history only.

**Phase 24 scope (research recommendation, CONTEXT discretion "沿用既有清单或重建等价物"):**
one new manifest covering all 9 fixtures + harness + 5 golden .cc, same format, header
declares supersession of `golden-freeze-17.sha256`. Command shape:
`sha256sum native/tests/renderer_harness.h native/tests/video_renderer_golden_{sw,vk,vk_fallback,vk_retire_twice,sw_retire_twice}.cc native/tests/golden/{sw,vk,vk_fallback,vk_retire_twice,sw_retire_twice,chain,linux_chain,api_override,fault}.txt`
(run from repo root; keep the `*` form so paths stay repo-relative). Verify precondition
first: `git diff c51ab53^ -- native/tests/` must stay empty (23-02 already proved it).

**Byte-compare pattern (SC1 "regenerations = 0"):** the Phase 17 precedent compares
per-file hashes across the baseline boundary — regenerate nothing; if a golden test
fails, that is a defect to diagnose, not a fixture to regenerate (fixture header:
*"they change only in reviewed commits"*).

---

### Created: `build/phase24/goldens/{build_all.bat,run_all.sh}` (utility, batch)

**Analog:** `build/phase17/goldens/{build_all.bat,run_all.sh}` — **UNTRACKED gitignored
local tooling** (17-01 precedent). Full content inlined here; the Phase 24 copies are the
same scripts with `phase17` → `phase24`. Add **nothing** to the test list (D-02: no new
scenarios).

`build_all.bat` (52 lines, verbatim; only line 11 changes — `set OUT=%ROOT%\build\phase24\goldens`):
```bat
@echo off
rem Local MSVC build of the renderer native tests (the meson project only runs on CI).
rem /W4 /WX, asserts on (no NDEBUG). A test that fails only because MSVC turns a
rem warning into an error is rebuilt without /WX and listed in NOWX.txt.
setlocal enabledelayedexpansion
set HERE=%~dp0
cd /d "%HERE%..\..\.."
set ROOT=%CD%
call "%~d0/vs community/VC/Auxiliary/Build/vcvars64.bat" -vcvars_ver=14.44 >nul 2>&1
cd /d "%ROOT%"
set OUT=%ROOT%\build\phase24\goldens
if not exist "%OUT%\obj" mkdir "%OUT%\obj"
if exist "%OUT%\NOWX.txt" del "%OUT%\NOWX.txt"
set P=packages\mpv_kit_video
set DEFS=/DVK_NO_PROTOTYPES /DWIN32_LEAN_AND_MEAN /DNOMINMAX
set INCS=/I%P%\src /I%P%\src\include /I%P%\third_party\vulkan-headers\include /I%P%\third_party\volk /Inative\tests
set CXXF=/nologo /EHsc /std:c++17 /W4 /O2 /utf-8 %DEFS% %INCS%

cl /nologo /TC /W0 /O2 /c %DEFS% /I%P%\third_party\vulkan-headers\include /I%P%\third_party\volk /Fo"%OUT%\obj\volk.obj" %P%\third_party\volk\volk.c >"%OUT%\volk.log" 2>&1
if errorlevel 1 ( echo volk FAILED & type "%OUT%\volk.log" & exit /b 1 )
cl %CXXF% /WX /c /Fo"%OUT%\obj\video_renderer.obj" %P%\src\video_renderer.cc
if errorlevel 1 exit /b 1
cl %CXXF% /WX /c /Fo"%OUT%\obj\vulkan_backend.obj" %P%\src\vulkan_backend.cc
if errorlevel 1 exit /b 1

set RC=0
for %%T in (golden_sw golden_vk golden_vk_fallback golden_vk_retire_twice golden_sw_retire_twice sw_hold_front_test api_test affinity_test chain_test linux_chain_test bind_test swap_test fault_test) do (
  call :one %%T
)
echo BUILD_DONE rc=%RC%
exit /b %RC%

:one
set T=%1
set SRC=native\tests\video_renderer_%T%.cc
set EXE=%OUT%\video_renderer_%T%.exe
set OBJS="%OUT%\obj\video_renderer.obj" "%OUT%\obj\vulkan_backend.obj" "%OUT%\obj\volk.obj"
cl %CXXF% /WX %SRC% %OBJS% /Fo"%OUT%\obj\t_%T%.obj" /Fe"%EXE%" >"%OUT%\build_%T%.log" 2>&1
if errorlevel 1 (
  cl %CXXF% %SRC% %OBJS% /Fo"%OUT%\obj\t_%T%.obj" /Fe"%EXE%" >"%OUT%\build_%T%_nowx.log" 2>&1
  if errorlevel 1 (
    echo BUILD FAILED %T%
    set RC=1
  ) else (
    echo %T% >>"%OUT%\NOWX.txt"
    echo BUILT %T% without /WX
  )
) else (
  echo BUILT %T%
)
exit /b 0
```

`run_all.sh` (31 lines, verbatim; only line 5 changes — `D="$ROOT/build/phase24/goldens"`):
```bash
#!/usr/bin/env bash
# Runs every locally built renderer test with the meson args; prints one
# line per test and `ALL rc=0` only when all of them returned 0.
ROOT=D:/mpv_kit
D="$ROOT/build/phase24/goldens"
G="$ROOT/native/tests/golden"
all=0
runrc() {
  local name=$1; shift
  local tmp="$D/out_$name.txt" rc
  "$D/video_renderer_$name.exe" "$@" >"$tmp" 2>&1
  rc=$?
  tr -d '\r' <"$tmp" >"$tmp.clean"
  echo "$name rc=$rc $(tail -n 2 "$tmp.clean" | tr '\n' '|')"
  [ "$rc" = 0 ] || all=1
}
runrc sw_hold_front_test --slack-ms=250
runrc affinity_test
runrc api_test "$G/api_override.txt" --slack-ms=250
runrc golden_sw "$G/sw.txt" --slack-ms=250
runrc golden_vk "$G/vk.txt" --slack-ms=250
runrc golden_vk_fallback "$G/vk_fallback.txt" --slack-ms=250
runrc golden_vk_retire_twice "$G/vk_retire_twice.txt" --slack-ms=250
runrc golden_sw_retire_twice "$G/sw_retire_twice.txt" --slack-ms=250
runrc chain_test "$G/chain.txt" --slack-ms=250
runrc linux_chain_test "$G/linux_chain.txt" --slack-ms=250
runrc bind_test
runrc swap_test
runrc fault_test "$G/fault.txt" --slack-ms=250
echo "ALL rc=$all"
```

**Key semantics:** the test binary itself performs the byte-exact comparison against the
fixture passed as argv[1] (fixture = expectation file); `rc=0` per test IS the
byte-identical verdict. `out_*.txt.clean` (CRLF-stripped) are the evidence traces.
Stale binaries are NOT evidence (W9) — rebuild into `build/phase24` before any SC1 claim.
meson is not installed locally; the meson path (CI) registers the same tests —
`native/tests/meson.build:71-78` shape:
```meson
golden_sw = executable('video_renderer_golden_sw',
                       'video_renderer_golden_sw.cc',
                       include_directories: [renderer_inc, vulkan_inc],
                       cpp_args: renderer_defines,
                       link_with: renderer,
                       dependencies: threads)
test('video_renderer_golden_sw', golden_sw,
     args: [files('golden/sw.txt'), '--slack-ms=' + slack], timeout: 120)
```
Freeze discipline precedent (meson.build:103-104): *"a separate binary because the
golden set above is frozen"* — new scenarios would go to NEW binaries; Phase 24 adds
none.

---

### Created/adapted: RTX session wrapper (utility, batch — gate→run→ledger)

**Analog:** `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/tools/rtx_run.sh` (TRACKED, 313 lines).

**Usage contract** (header lines 9-12, 51-55 — copy this interface shape):
```bash
#   bash rtx_run.sh gate <run>
#   bash rtx_run.sh run <run> [--vram] [--attempt <n>] -- <command...>
# Exit codes: 0 command succeeded, 3 gate failed, 4 refusing to overwrite,
#   anything else is the command's own exit code.
```

**Gate line contract** (lines 14-30 — the D-01/UAT-degradation evidence shape):
```
gate run=<run> result=pass|FAIL desktop=<unlocked|locked> ac=<yes|no|no-battery>
     disk_free_repo_mib=<n> stray_example=<n> heavy_gpu=<none|proc:pct,...>
     native_equal=<yes|no|n/a> at=<UTC>
```
Items: desktop unlocked (no LogonUI, foreground not LockApp); AC power; disk ≥ 5632 MiB
(`MIN_DISK_MIB=5632`, line 64); no stray mpv_kit_example; no process other than dwm at
≥10% GPU engine (`HEAVY_GPU_PCT=10`); product code equals registered sha in
`rtx-prep.txt` (Phase 24 should write its own prep file, 17 lines 28-30 pattern).

**Never-overwrite ledger** (lines 32-44): a failed gate starts nothing (exit 3); existing
log is never overwritten (exit 4); every run appends one line to `evidence/rtx-runs.txt`:
```
run=<run> attempt=<n> start=<UTC> end=<UTC> exit=<code> log=<file>
    vram=<file|none> standby_during=<none|506@..,507@..> forensics=<none|..>
```
`--attempt <n>` is the only sanctioned repeat mechanism (needs user approval per 17-04).

**Gate-facts implementation pattern** (lines 91-130): PowerShell read via
`powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command '& ([scriptblock]::Create([Console]::In.ReadToEnd()))'`,
GPU engine sampling via `Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine`
summed per pid, dwm excluded. Timestamp helper `utc_ms()` (lines 73-78), `export TZ=UTC`.

**Adaptation points for Phase 24:** EVIDENCE/PREP/LEDGER paths point at the Phase 24 dir;
write a fresh `rtx-prep.txt` (registered product-code sha) before the session; keep
`--vram` wired to the sibling `vram_sample.ps1`/`vram_verdict.dart`. Path-drift trap: the
17 band doc's `.planning/phases/17-.../tools/` spelling is stale — actual location is
`.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/tools/`.

**Endurance/soak invocation shapes (consumed, T3):** soaks first (~30-40 s each,
`--vram`), then `uhd4k-1800-d3d11`, `uhd4k-1800-vulkan`, optionally
`uhd4k-hevc-1800-d3d11` under `MPV_KIT_REQUIRE_HWDEC=d3d11va` (research open question 3).
Discipline: hands-off + example window in front — the 17 band's zero-drop claim is
conditioned on it (17 band rows: attempts 1/2 FAILED with 3/5 drops under occlusion;
`docs/perf/fallback-uhd-regression.md:136-138`). A drop under occlusion is an
environment fact, not a regression (D-03).

---

### Consumed: SC2 — reason grammar + forced-backend matrix (read-only patterns)

**Reason grammar golden:** `native/tests/golden/api_override.txt` — header lines 5-8,
10-23 define the contract (*"One [scenario] section per scenario; each line is compared
exactly"*, line vocabulary `start ok backend=<b> reason="<r>"`, `start=false reason="<r>"`,
`create-attempts`, `vulkan-devices-seen`, `log`, `first-after-second`, `teardown frees=`).
Exemplar reasons (lines 26, 38) — the byte-level SC2 reproduction target:
```
start ok backend=software reason="software (sw) on cpu; vulkan/gpu-next unavailable: platform has no Vulkan interop; vulkan/gpu unavailable: platform has no Vulkan interop"
start ok backend=software reason="software (sw) on cpu; vulkan/gpu-next unavailable: excluded by MPV_KIT_VIDEO_API=software; vulkan/gpu unavailable: excluded by MPV_KIT_VIDEO_API=software"
```
Grammar: head = `<api> (<renderer>) on <device>`; per-candidate trail
`<candidate> unavailable: <why>` in chain order; forced-API exclusions read
`excluded by MPV_KIT_VIDEO_API=<api>`.

**Matrix runner cell pattern:** `tools/backend_matrix.sh:36-54` cell tables
(linux `opengl:render vulkan:render software:render` with `xvfb-run -a` prefix; windows
`d3d11:render software:render vulkan:unavailable`; macos `vulkan:render software:render`),
per-cell execution (lines 64-87):
```bash
MPV_KIT_VIDEO_API="$api" MPV_KIT_EXPECT_BACKEND="$expect" \
  $prefix flutter test integration_test/texture_probe_test.dart -d "$platform" 2>&1 | tee "$log"
code=${PIPESTATUS[0]}
if [ "$expect" = "unavailable" ]; then needle="PROBE-UNAVAILABLE {\"api\":\"$api\""
else needle="PROBE {\"api\":\"$api\""; fi
if [ "$code" -eq 0 ] && grep -qF -- "$needle" "$log"; then result=ok; fi
```
Verdict contract (lines 22-29, 86-87): per-cell `BACKEND-MATRIX {json}` lines, last line
`BACKEND-MATRIX-SUMMARY platform=<os> cells=<n> ok=<m>`; every cell runs even after a
failure (no `-e` on purpose); exit 1 if any cell failed. Windows path trap handled at
lines 57-59: `logdir=$(cygpath -u "$logdir")`. Hosted windows `vulkan:unavailable` is an
asserted ABSENCE (WARP-only); the real Windows Vulkan cell is RTX-only.

**RTX matrix rows (byte-compare target):** `docs/perf/fallback-uhd-regression.md` VER-02
(lines 101-110) + `rtx-prep.txt` registered expectations, `expect_match=yes`:
`d3d11 (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU`,
`vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU`,
`software (sw) on cpu`. CI matrix assertion at `native-verify.yml:527`
(BACKEND-MATRIX-SUMMARY step); `MPV_KIT_EXPECT_LIBMPV_API: '2.6'` at :400; macOS
first-run cell (`env -u MPV_KIT_LIBMPV_PATH`, :330-342) consumes the pinned bundle —
this re-run closes the 23-03 vintage gap (W10).

---

### Consumed: SC3 — endurance + soak harness contracts (read-only patterns)

**Endurance env surface** `example/integration_test/uhd_endurance_test.dart:5-10, 69-75`:
```
MPV_KIT_BENCH_SIZE (default 3840x2160), MPV_KIT_BENCH_SECONDS (default 1800),
MPV_KIT_BENCH_LABEL (default uhd), MPV_KIT_BENCH_RENDER (1 = really renders;
BENCH line carries "rendered": true), MPV_KIT_BENCH_SOURCE (absolute media path)
```
Output line: `print('BENCH uhd ${jsonEncode(result)}')` (line 306). Fixed gates
(lines 316-337) — the SC3 zero-drop gates verbatim:
```dart
expect(deviceLost, isFalse, reason: 'the Vulkan device must survive');
expect(renderErrors, lessThan(10), reason: 'a renderError storm means the render path is unhealthy');
expect(frameDrops, 0, reason: 'VO drops must stay at zero');
expect(decoderDrops, 0, reason: 'decoder drops must stay at zero');
expect((totalAvsync as num?)?.abs() ?? 0, lessThan(1.0), reason: 'cumulative A/V drift must stay bounded over the run');
expect(avgDelayed ?? 0, lessThan(1), reason: 'vo-delayed is a display-sync metric ...');
```
60-second bench smoke (T2): same harness with `MPV_KIT_BENCH_SECONDS=60 MPV_KIT_BENCH_RENDER=1`.

**Soak contract** `example/integration_test/backend_soak_test.dart` — 100 rounds, 250 ms
gap, sizes alternate 1280x720/640x360, ≥30 s; output `SOAK {json}` (lines 284-299, schema
`soak-1`, carries `api, reason, rounds, seconds, renderErrors, deviceLost, idleSoak,
apiMismatches, rssMiB[], rssVerdict, rssLateMiB, lastControllerFrame`); final asserts
(lines 301-317):
```dart
expect(_rounds, _soakRounds);
expect(seconds, greaterThanOrEqualTo(_minSoakSeconds));
expect(_deviceLost, 0, reason: 'no device may be lost during the soak');
expect(_renderErrors, lessThan(10), reason: 'render errors in the soak');
expect(_idleSoak, 0, reason: 'idle while the texture stayed mounted');
expect(_apiMismatches, 0, reason: 'every controller must report MPV_KIT_VIDEO_API=$api');
if (assertRss) { expect(memory.verdict, SoakMemoryVerdict.flat, ...); }
```
Note: it deliberately records `lastControllerFrame` instead of waiting — the open
second-controller finding is NOT leaked into the verdict (D-02 boundary; do not touch).

**Pre-registered memory rule** `example/integration_test/soak_memory.dart:15-33` —
thresholds must NOT change post-measurement (Phase 17 rule; pinned by
`example/test/soak_memory_test.dart`, pre-registered at commit 2296c9a):
```dart
const int soakCheckpointCount = 11;          // round 0 and every 10th of 100
const double soakLateGrowthLimitMiB = 32;    // c10 - c6 above this = leak
const double soakTailStepMiB = 1;            // per-step rise for "steadily increasing"
const double soakTailDriftMiB = 8;           // ... AND late > 8 MiB
```
Verdict logic lines 83-105 (`growth iff late > 32, or tail increasing && late > 8;
fewer checkpoints = insufficient, never flat`). VRAM verdict joins via
`.planning/milestones/v3.0-phases/17-.../tools/{vram_sample.ps1,vram_verdict.dart}`.

**Band sources (D-03 comparison targets):**
- Primary like-for-like: `docs/perf/fallback-uhd-regression.md` VER-04 table
  (lines 128-156): d3d11 attempt3 / vulkan / hevc-d3d11 all frameDropCountFinal 0,
  decoderDrops 0, voDelayedMax 0, avsyncPeakAbs 1.480e-05/1.980e-05 s, renderErrors 0 /
  deviceLost false, example-in-front 1774-1777 of 1775-1779 rows; soaks RSS flat
  (+12.6/+13.4/+7.9 MiB), 100 rounds in 39.2/38.4/30.9 s. Vintage: libmpv-2.dll sha
  `e63ccc2a…`, Flutter 3.47.8, driver 617.42.
- Metric-gate definitions only: `docs/perf/2026-10-24-uhd-endurance.md` (Phase 4 band,
  non-rendered variant, mpv v0.41.0-1113-gfd9265a905 — NOT like-for-like).
- Expected-difference candidates W1-W11 (Flutter 3.50.1, dylib vintage, driver same,
  #15099 watch, occlusion, StateError 29-vs-31, avsync method, gpu-cache gap, stale
  runner binaries, macOS CI vintage, MALLOC_ARENA_MAX) — from 24-RESEARCH.md §Watchlist;
  each delta is recorded with evidence BEFORE any re-baseline claim (D-03), re-baseline
  decision presented in VERIFICATION.md.

---

### Consumed: SC4 — API freeze / StateError / injection / 1000-cycle (read-only patterns)

**API freeze** `packages/mpv_kit/test/api_freeze_test.dart` — mirrors-only (no libmpv;
excluded from analysis per header lines 5-8). Pattern (lines 18-35): `publicMembers()`
reflects non-private non-constructor declarations; frozen against `_baseline` maps plus
exactly `_seams` (Mpv: `nativeEntriesForTesting`, `ignoredOptionsForTesting`; Player:
`stateStreamsForTesting`, `demuxerQueueBudgetForTesting`, `decoderThreadsForTesting`).
Assertion (lines 179-192): `ForTesting`-suffixed members must equal `_seams` exactly;
`members.difference(seam)` must equal `_baseline[type]`.

**Post-dispose StateError suite** `packages/mpv_kit/test/mpv_test.dart:248-310` — group
`'post-dispose guard'`; calls array at lines 268-300 has **29 entries** (ROADMAP/PROJECT
"31 入口" is the Phase 1 figure; `errorString`/`eventName` are guard-free since Phase 3
IN-02 — in-file comment lines 298-299). Assert the current 29; record the count delta as
expected-difference (W6); do NOT re-add guards. Native-entry counter must not move:
```dart
final liveEntries = mpv.nativeEntriesForTesting;
...
mpv.dispose();
final afterDispose = mpv.nativeEntriesForTesting;
for (final call in calls) { expect(call, throwsStateError); }
expect(mpv.nativeEntriesForTesting, afterDispose,
    reason: 'no post-dispose call may count as a native entry');
```

**Failure injection (Dart)** `packages/mpv_kit/test/failure_injection_test.dart` — 9
tests at lines 226, 258, 293, 329, 345, 383, 429, 460, 497 (throwing observers/events/
state listeners contained; read/seek/close-throwing sources contained; dispose-hook
failure doesn't skip later hooks or core; close-failure-before-stream-close; original
error on re-open). Tag `failure-injection` in `packages/mpv_kit/dart_test.yaml` — runs
under plain `dart test` (only `lifecycle` is skipped).

**1000-cycle soak** `packages/mpv_kit/test/lifecycle_test.dart` — invocation contract
(lines 1-14): `dart test test/lifecycle_test.dart -t lifecycle --run-skipped`, alone in
its process (`ProcessInfo.currentRss` is process-wide; `dart_test.yaml:4-9` explains the
skip). Structure: `@Timeout(Duration(minutes: 5))`, 20 warm-up cycles, then 1000
create/dispose cycles each asserting every stream reaches `done` within 5 s
(lines 48-50), final RSS gate `lessThan(64 * 1024 * 1024)` (lines 67-73). Player options
`{'vo': 'null', 'ao': 'null', 'idle': 'yes'}`.

**Native failure injection:** `native/tests/video_renderer_fault_test.cc` +
`native/tests/golden/fault.txt` (7 scenarios; chain advances only during creation —
17 VER-01 table, `docs/perf/fallback-uhd-regression.md:79-91`).

---

### Consumed: SC5 — shader-cache smoke (read-only, with known gap)

`native/tests/render_d3d11_smoke.c` — args `[gpu-next|gpu] [--cache-dir=<dir>]`
(line 18); cache contract comment (lines 20-25): two runs on one cache dir; first must
write ≥1 `shader_*` file, second must write none and log ≥1 `cache_load_obj` with
non-zero size; file layout `#define CACHE_FILE_PATTERN "shader_*"` (line 68, vo_gpu_next.c
layout). **Gap (line 443):** `FAIL("--cache-dir needs the gpu-next renderer")` — the
automated cache assertion is gpu-next/Windows only. SC5's "gpu 与 gpu-next 双 renderer
断言" needs either a `gpu --cache-dir` scenario (new scenario in this NON-frozen binary —
allowed; the freeze covers only the 5 golden binaries) or a log-based attach assertion on
a gpu renderer run (`gpu-shader-cache=yes` + `gpu-shader-cache-dir`) — planner picks the
minimal form (CONTEXT discretion; research open question 1). Patch 0003
(`native/patches/0003-libmpv_vk-persistent-shader-cache.patch`) touches only
`video/out/vulkan/libmpv_vk.c` and claims both-renderer cache sharing.

---

### Consumed: bundle identity (T0/T2 gate — run BEFORE any flutter build)

**Pin source of truth** `packages/mpv_kit_libs/lib/src/bundles.dart:18-35`:
```dart
const bundleTag = 'v0.1.6-pre';
Uri bundleUrl(String target) => Uri.https('github.com',
  '/TATboy210/mpv_kit/releases/download/$bundleTag/libmpv-$target.tar.gz');
const bundleSha256 = <String, String>{
  'windows-x64': '41c28eaecf2ca5dc12add03a58bd0b47aeabf2925799b1332c86e6b642e7f798', ...
};
```
Hook cache (verified present Nov 30 15:03):
`.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.6-pre/` holds archive +
`windows-x64.ok` stamp + verified extraction; plain `flutter test`/`dart test` consumes
it with no download.

**Identity gate** `tools/pinned_bundle_identity.sh TARGET [APP_LIB_DIR]` (TRACKED) —
6 checks ending in one stdout line (header lines 22-28):
```
PINNED-IDENTITY tag=<tag> target=<target> stamp=match archive=match manifest=ok
  libs=<n> app_copy=<same|skipped> libmpv_env=<unset|hook-cache>
  libmpv_sha256=<MANIFEST hash of libmpv-2.dll | libmpv.so.2 | libmpv.2.dylib>
```
or `PINNED-IDENTITY FAIL tag=<tag> target=<target> reason=<what>` (exit 1). Read-only.
T0: `bash tools/pinned_bundle_identity.sh windows-x64`; T2:
`bash tools/pinned_bundle_identity.sh windows-x64 example/build/windows/x64/runner/Debug`.

**Dart-test libmpv consumption shape** (Phase 4 doc recipe; strict loader —
`packages/mpv_kit/lib/src/ffi/library.dart` never falls back from an explicit path):
```bash
LIB="D:\mpv_kit\.dart_tool\hooks_runner\shared\mpv_kit_libs\build\v0.1.6-pre\windows-x64\lib"
MPV_KIT_LIBMPV_PATH="$LIB\libmpv-2.dll" PATH="$PATH:$LIB" dart test ...
```
Path-form traps (RESEARCH §Pitfalls): `MPV_KIT_LIBMPV_PATH` for Dart wants the
backslash form; bash tools want `cygpath -u`; the `libmpv_bundle` user_define wants
`cygpath -m` (band doc Reproduce section, `fallback-uhd-regression.md:53-57`).

**Fresh-download fallback rule** (intermittent `gh release download` truncation,
23-03:193): `curl -L -o <file> https://github.com/TATboy210/mpv_kit/releases/download/v0.1.6-pre/libmpv-windows-x64.tar.gz`
then `sha256sum -c SHA256SUMS`. Prior verified copies: `.planning/tmp/23-04-dl/`,
`.planning/tmp/23-04-extract/`.

## Shared Patterns

### 1. Forced environment, never fallback
**Source:** `tools/backend_matrix.sh:70-77`, `tools/pinned_bundle_identity.sh:116-132`, `packages/mpv_kit/lib/src/ffi/library.dart`
**Apply to:** every T0/T2/T3 run
`MPV_KIT_VIDEO_API` forces with no fallback (unavailable asserts `render_init` with the
forced api's own reason); `MPV_KIT_EXPECT_BACKEND=render|unavailable`; `MPV_KIT_REQUIRE_HWDEC=d3d11va`
for the HEVC run (positive + negative legs via `tools/require_hwdec_negative.sh`);
`MPV_KIT_LIBMPV_PATH` loads-or-throws (strict).

### 2. Single-line machine-verdict output contracts
**Source:** `BACKEND-MATRIX-SUMMARY platform=<os> cells=<n> ok=<m>` (backend_matrix.sh:86-87, asserted at native-verify.yml:527); `PINNED-IDENTITY …` (pinned_bundle_identity.sh:134); `ALL rc=0` (run_all.sh:30); `BENCH uhd {json}` (uhd_endurance_test.dart:306); `SOAK {json}` (backend_soak_test.dart:284); `HWDEC-REQUIRE` (uhd_endurance_test.dart:354); ledger line (rtx_run.sh:42-44)
**Apply to:** all Phase 24 evidence rows — every verification claim must be anchored to one of these greppable lines in a never-overwritten log.

### 3. Gate → run → ledger, never overwrite
**Source:** `.planning/milestones/v3.0-phases/17-fallback-hardening-uhd-regression/tools/rtx_run.sh` (exit 3 gate-fail starts nothing; exit 4 refuses overwrite; `--attempt <n>` user-approved repeats; logs + `.vram.csv` timestamped)
**Apply to:** the entire RTX session (T2 pre-flight gates, T3 endurance runs). Anti-goal: never start 4K endurance before identity + matrix + harness smoke pass.

### 4. Pre-registered thresholds are immutable
**Source:** `example/integration_test/soak_memory.dart:15-33` + `example/test/soak_memory_test.dart` (registered before measurement, 2296c9a precedent)
**Apply to:** SC3 comparison — never adjust 32/8/1-MiB thresholds or the RSS gate (64 MiB lifecycle / <10 renderErrors soak) after seeing data.

### 5. D-03 delta discipline
**Source:** 24-CONTEXT.md D-03; precedent `docs/perf/fallback-uhd-regression.md:151-156` (Phase 17's own same/worse table) and the Phase 12 human-UAT acceptance
**Apply to:** every deviation vs the Phase 4/17 bands — record as expected-difference WITH evidence first; re-baseline only via VERIFICATION.md presented to user; never silently worsen; never write environment noise (occlusion, allocator env) as regression.

### 6. Freeze discipline: frozen set is closed
**Source:** `native/tests/meson.build:103-104,115-118` ("a separate binary because the golden set above is frozen"); fixture header api_override.txt:5-8 ("they change only in reviewed commits")
**Apply to:** SC1 — zero fixture regenerations; no new golden scenarios (D-02); re-freeze manifest documents, never mutates.

### 7. One DLL closure per app dir
**Source:** `.github/workflows/native-verify.yml:272-283` (Windows loads exe-dir DLLs before PATH; mixing staged artifacts with pinned-bundle closures causes "The specified procedure could not be found")
**Apply to:** RTX app-dir staging — the hook-supplied pinned closure only; verified by `pinned_bundle_identity.sh` check 5.

## No Analog Found

| Item | Role | Data Flow | Reason | Guidance |
|------|------|-----------|--------|----------|
| gpu-renderer shader-cache assertion (SC5 half) | test | file-I/O | No automated gpu-cache assertion exists anywhere (`render_d3d11_smoke.c:443` hard-rejects `--cache-dir` with gpu) | Extend the smoke (non-frozen binary — allowed) or log-based attach assertion on a gpu run; CONTEXT gives discretion; RESEARCH open question 1 recommends the minimal form |
| STATE.md / ROADMAP.md progress-line edits | doc | — | Progress bookkeeping, no code analog | Prior-phase STATE/ROADMAP diffs are the only precedent; trivial |

**Scope-note correction for the planner:** the tasking note listed
`packages/mpv_kit_video/test/backend_soak_test.dart` — that file does **not exist**
(`packages/mpv_kit_video/test/` contains only `backend_api_test.dart`,
`controller_channel_test.dart`, `mpv_video_test.dart`, `video_controller_test.dart`).
The 100-round soak harness is `example/integration_test/backend_soak_test.dart`
(TCLK: tracked; verified this session). All other paths in the tasking note check out.

## Metadata

**Analog search scope:** `native/tests/`, `packages/mpv_kit/test/`, `packages/mpv_kit_video/test/`, `example/integration_test/`, `example/test/`, `tools/`, `.github/workflows/`, `packages/mpv_kit_libs/`, `docs/perf/`, `.planning/milestones/v3.0-phases/{12,14,17}*/{evidence,tools}/`, `build/phase17/goldens/` (untracked audit)
**Files read for excerpts:** 15 (backend_matrix.sh, pinned_bundle_identity.sh, rtx_run.sh, lifecycle_test.dart, api_freeze_test.dart, mpv_test.dart [240-334], api_override.txt [1-45], golden-freeze-17.sha256, build_all.bat, run_all.sh, soak_memory.dart [14-105], backend_soak_test.dart [280-319], uhd_endurance_test.dart [295-354], meson.build [71-120], bundles.dart [15-36], dart_test.yaml)
**Tracked-source gate:** every named analog verified `git ls-files`-tracked except the two explicitly flagged untracked local files (build/phase17 scripts — content inlined; hook cache — data source only)
**Pattern extraction date:** 2026-11-30
