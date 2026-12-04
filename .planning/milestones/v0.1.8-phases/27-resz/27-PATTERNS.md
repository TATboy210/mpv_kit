# Phase 27: RESZ 平滑分辨率切换调查 - Pattern Map

**Mapped:** 2026-12-02
**Phase Type:** Desk-research only (zero product code diff, zero live-machine experiments; per D-01, D-02, D-06)
**Files analyzed:** 3 deliverables (+ 8 read-only protected reference files mapped as read-only analogs)
**Analogs found:** 3 / 3 deliverables matched to git-tracked codebase analogs

---

## Pre-Planning Posture & Tracked-Source Audit

1. **Product code diff = 0:** Every source file under `packages/`, `example/`, and `native/` is **READ-ONLY** in Phase 27. Only Phase 27 documentation deliverables and the external persistent memory file may be written.
2. **Evidence posture (D-06, one-way):** `.planning/research/resz-evidence/` is gitignored local-only evidence (`.gitignore:9`). NEVER run `git add -f` on it and NEVER treat it as a git-tracked analog; treat it solely as read-only local input.
3. **Untracked-backup substitution (#3645 gate):** `.planning/v0.1.2/resize_lab.dart.bak` is untracked; its live git-tracked counterpart is `example/lib/resize_lab.dart` (identical on 195 of 196 lines; only line 20 differs: `package:material_ui/material_ui.dart` vs `package:flutter/material.dart`). All analog paths in the tables below have been verified via `git ls-files`.
4. **Existing directory correction:** `docs/reverse-engineering/` already exists and holds three numbered tracked reports (`01-libmpv-render-pipeline.md`, `02-flutter-windows-external-texture.md`, `03-flutter-windows-texture-consumption.md`). The Phase 27 report extends this sequence as `04-...`.
5. **Legal & memory gates (D-04, D-05, ROADMAP SC4, LEGAL-03):**
   - Report prose: Chinese with English technical terms (`frame hitch`, `texture ring`, `keep_front`, `best-effort provenance`, etc.) per D-05.
   - Behavioral specification ONLY in `docs/reverse-engineering/04-*.md` — **do NOT copy decompiled C pseudocode blocks** from analog `03-flutter-windows-texture-consumption.md` (GPL/RE taint boundary; commit gated by Phase 28 LEGAL-01).
   - Persistent memory (D-04): **architecture-layer conclusions are forbidden** without A/B ladder execution — record only provenance facts + hypotheses explicitly labeled `假说` + PR #18842 timeline guardrail.

---

## File Classification

### Deliverable Files (Created / Updated in Phase 27)

| New/Modified File | Role | Data Flow | Closest Tracked Analog | Match Quality |
|-------------------|------|-----------|------------------------|---------------|
| `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` *(new; exact slug at planner discretion)* | doc (RE investigation report) | transform / file-I/O | `docs/reverse-engineering/03-flutter-windows-texture-consumption.md` (structure) + `.planning/phases/26-a4k-anime4k/26-VERIFICATION.md` (Chinese prose & citation style) | exact (with D-05 language & LEGAL-03 no-pseudocode overrides) |
| `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` *(new; RESZ-F1 input doc)* | doc (experiment design spec) | batch / transform | `example/integration_test/real_file_switch_test.dart` (REAL-SWITCH schema) + `example/lib/resize_lab.dart` (ResizeMeter) + `docs/perf/2026-11-03-switch-resize.md` (report framing) + `example/integration_test/impeller_smoke_modes.dart` (resize-front case) | exact (measurement schema) + role-match (doc format) |
| `C:\Users\REDACTED\.zcode\cli\memories\projects\mpv_kit-b10fc94a5282b63c\memory/mpv-kit-resz-smooth-resize-investigation.md` *(external — outside repo)* | memory (persistent project knowledge) | file-I/O | N/A — external memory file updated in place (governed by D-04 & ROADMAP SC3) | external-target |

### Optional Static-Analysis Helper Analog (Only If Ghidra / PE Script Is Needed Within 4h Timebox D-03)

| Conditional Artifact | Role | Data Flow | Closest Tracked Analog | Match Quality |
|----------------------|------|-----------|------------------------|---------------|
| Local-only Ghidra / PE inspection script *(must NOT embed binary/pseudocode into repo; scratch workspace outside repo e.g. `D:/ghidra-work-resz/`)* | utility (static binary audit) | file-I/O (read-only PE scan) | `tools/rea_abi_audit/pe_audit.py` + `docs/reverse-engineering/03-flutter-windows-texture-consumption.md` §8 (headless CLI) | role-match |

### Read-Only Protected Reference Surface (Consult Only — ZERO Modifications Allowed)

| Protected Source File | Role | Data Flow | Why Phase 27 Consults It |
|-----------------------|------|-----------|--------------------------|
| `packages/mpv_kit_video/src/render_backend.h` | interface / native header | request-response / lifecycle | `kKeepRetiredFront`, `keeps_retired_front()`, `AllocTargets` / `FreeRetired` deferred-release contract |
| `packages/mpv_kit_video/src/vulkan_backend.cc` | native render backend | streaming / GPU ring alloc | `DestroyAll` per-image `vkWaitSemaphores` + `VulkanContext::AllocateRing` (`keep_retired`/`adopt_retired`) — core code path for Hypothesis 2 & folded todo |
| `packages/mpv_kit_video/src/video_renderer.h` | native renderer interface | telemetry / struct | `VideoRenderer::AllocStats` (`count`, `last_us`, `max_us`, `total_us`) — existing realloc timing probe |
| `packages/mpv_kit_video/src/video_renderer.cc` | native render loop | streaming / state machine | `VideoRenderer::RenderOnce` resize detection, `mutex_` lock scope around `AllocTargets`, `adopt`/`keep_front`, `RecordAlloc` |
| `packages/mpv_kit_video/windows/d3d11_backend.cpp` | native platform backend | streaming / GPU ring alloc | `D3D11RenderBackend::AllocTargets` comparison (COM-deferred release without GPU wait vs Vulkan timeline wait) |
| `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` | platform plugin bridge | request-response (MethodChannel) | `stats` diagnostic channel (`shownW`/`shownH`/`shownChangeNs`/`nowNs`/`allocCount`/`allocLastUs`/`allocMaxUs`/`allocTotalUs`) + `setSize` |
| `packages/mpv_kit_video/lib/src/mpv_video.dart` | Flutter widget | event-driven / layout | `resizeDebounce` (80 ms), `_lastVideoSize` + `_switchPending`, `BoxFit.contain` fixed-target path (`_buildFixedTarget`: file switch does NOT reallocate ring; window resize does) |
| `packages/mpv_kit/lib/src/player/player.dart` | Dart player controller | event-driven (FFI property stream) | `autoTuneDemuxer` constructor parameter + `_autoTuneDemuxer` listener on `videoParams.stream` — source of RESZ-F1 `autoTuneDemuxer: false` core-suspect leg |

---

## Pattern Assignments

### 1. `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` (doc, transform / file-I/O)

**Primary Structure Analog:** `docs/reverse-engineering/03-flutter-windows-texture-consumption.md`
**Secondary Concise-Finding Analog:** `docs/reverse-engineering/01-libmpv-render-pipeline.md`
**Language & Citation Analog:** `.planning/phases/26-a4k-anime4k/26-VERIFICATION.md`
**Non-Tracked Input Schema (read-only, never `git add -f`):** `.planning/research/resz-evidence/README.md`

**Artifact Pin & Provenance Table Pattern** (`docs/reverse-engineering/03-flutter-windows-texture-consumption.md` lines 21-41):
```markdown
## 1. Target, method, provenance

### 1.1 Artifact pin

| Property | Value |
|---|---|
| Path | `D:/flutter/bin/cache/artifacts/engine/windows-x64/flutter_windows.dll` |
| Size | 46,636,544 bytes |
| sha256 | `9a3a09cabda0fb31b27313394205bdcac62a5211c0d71934d2272313ffb7d170` |
| Decompiler | Ghidra 12.1.4 headless (`D:/ghidra_12.1.4_PUBLIC/support/analyzeHeadless.bat`), ... |
| Analysis cost | ~63 minutes wall clock, ... |

The artifact was verified by sha256 and byte size before analysis. Nothing was
downloaded for this report. The DLL and PDB are **not** copied into the
repository; only text evidence is committed.
```
*Adaptation for Phase 27:* Translate section prose to Chinese with English technical terms (D-05); pin `mpv.exe` (121,823,744 bytes, SHA-256 `b9eef8b7…99e8`, embedded `v0.41.0-1113-gfd9265a90`), Ghidra 12.2 PUBLIC (`D:\ghidra_12.2_PUBLIC`, 4h hard cap per D-03), and explicitly state the **best-effort provenance** qualifier (release `2026-10-09-fd9265a905` purged upstream; live checksum permanently impossible; `identity ≠ provenance`).

**Decompiler Caveats & Open Items Pattern** (`docs/reverse-engineering/03-flutter-windows-texture-consumption.md` lines 49-57, 540-550):
```markdown
### 1.2 Symbols and decompiler caveats
...
## 7. Open items and assumptions

| Item | Status |
|---|---|
| Which commit carried #191017 into the release branch | **Unverified.** ... Content-level conclusion only. |
| Whether the shipped DLL ... corresponds byte-for-byte to tag-tree source | **Unverified link.** ... |
```
*Adaptation for Phase 27:* Use this table structure to record (a) stripped 121 MB static MinGW caveats, (b) 4h Ghidra timebox outcome (named-questions suspect list if capped per D-03), (c) `identity ≠ provenance` boundary, and (d) explicit `假说` status for all architectural root-cause candidates (D-04). **LEGAL-03 override:** Do NOT include reconstructed C pseudocode blocks (lines 112-232 of doc 03 are intentionally omitted); document behavioral specs, symbol/string findings, and source-level comparisons only.

**Finding & Comparison Table Pattern** (`docs/reverse-engineering/01-libmpv-render-pipeline.md` lines 27-31, 65-73):
```markdown
**Finding A.** `wrap_fbo` runs twice per frame but `done_frame` once ...

## 5. Comparison: media_kit (current dependency of simple_player_flutter)

| Aspect | media_kit 1.2.6 / video 2.0.1 | mpv_kit |
|---|---|---|
| libmpv | vendored v0.41.0-1113-gfd9265a905 | 0.41.0 + patch, built in CI |
```
*Adaptation for Phase 27:* Compare standalone `mpv.exe` (`v0.41.0-1113-gfd9265a90` native Win32 HWND/swapchain VO path) vs `mpv_kit` (mpv `0.42.0` + `RenderBackend` external-texture ring + ANGLE D3D11 handoff), explicitly citing `packages/mpv_kit_video/src/*` line numbers and labeling all causal claims as `假说`.

**Chinese Prose + Exact Evidence Anchor Citation Pattern** (`.planning/phases/26-a4k-anime4k/26-VERIFICATION.md` lines 83, 93-95):
```markdown
**独立验证声明:** 本报告不采信任何 SUMMARY 叙述。...

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1 / A4K-01：... | ✓ VERIFIED | 独立重跑 `sha256sum -c MANIFEST.txt` 15/15 OK ...；`packages/mpv_kit_video/pubspec.yaml:18,32-33` 含 ... |
```
*Adaptation for Phase 27:* Apply the same Chinese-prose + English-term + exact `file:line` / SHA-256 / GHA run-log line anchor citation discipline across Tiers 1–6 (citing `.planning/research/STACK.md:165-172` tier definitions and local `.planning/research/resz-evidence/` 16-char SHA-256 anchors without copying raw files into git).

**ADR / Architecture Header Convention (Reference)** (`docs/adr/0007-gpl-full-bundle.md` lines 1-7; `docs/ARCHITECTURE.md` lines 1-5):
```markdown
# ADR 0007 — GPL-3.0+ full bundle for optical discs

Status: accepted
Date: 2026-11-07
Related: ADR 0002 ..., `NOTICE`, `README.md`, ...
```
*Adaptation for Phase 27:* Place a compact metadata block under `# 04 — ...` (Date, Status: investigation-only / LEGAL-01 gated, Related: `docs/reverse-engineering/01..03`, `docs/perf/2026-11-03-switch-resize.md`, `.planning/ROADMAP.md` §Phase 27, RESZ-F1).

---

### 2. `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` (doc, batch / transform)

**Primary Harness Schema Analog:** `example/integration_test/real_file_switch_test.dart`
**Frame-Timing Analog:** `example/lib/resize_lab.dart`
**Folded-Todo Reproducer Analog:** `example/integration_test/impeller_smoke_modes.dart` (`resize-front` mode)
**Measurement Report Framing Analog:** `docs/perf/2026-11-03-switch-resize.md`

**REAL-SWITCH Scenario & JSON Output Schema** (`example/integration_test/real_file_switch_test.dart` lines 148-207, 296-306, 422-429):
```dart
// Existing env contract (lines 14-17):
//   $env:MPV_KIT_SWITCH_PORTRAIT  = '...'
//   $env:MPV_KIT_SWITCH_LANDSCAPE = '...'
//   $env:MPV_KIT_SWITCH_ROUNDS    = '20'  # RESZ-F1 auto cadence (default is 2)

final class _SwitchResult {
  // ...
  Map<String, Object?> toJson() => {
    'file': label,
    'settled': settled,
    'settleMs': settleMs,
    'frames': frames,
    'missing': missing,
    'black': black,
    'maxGapMs': maxGapMs,
    'sizes': sizes,
    'params': params,
    'resizes': resizes,
    'allocCount': allocCount,
    'allocUs': allocUs,
  };
}

Future<({int count, int totalUs})> _allocStats(int textureId) async {
  final stats = await _channel.invokeMapMethod<String, Object?>('stats', {
    'textureId': textureId,
  });
  return (
    count: (stats?['allocCount'] as int?) ?? 0,
    totalUs: (stats?['allocTotalUs'] as int?) ?? 0,
  );
}

final summary = {
  'backend': controller.backend.name,
  'reason': controller.reason,
  'warmup': warmup.toJson(),
  'switches': [for (final r in results) r.toJson()],
  'stats': stats,
};
print('REAL-SWITCH ${jsonEncode(summary)}');
```
*Design-doc gap to specify for RESZ-F1:* `real_file_switch_test.dart` currently stamps `backend` and `reason` (lines 423-424) but does **NOT** stamp `mpv-version` (required by `.planning/research/PITFALLS.md:570`), does **NOT** expose an `autoTuneDemuxer: false` toggle (line 348 constructs `Player(options: ...)` with default `autoTuneDemuxer = true`), and runs `BoxFit.contain` fixed-target mode (line 338 `MpvVideo(controller: c)`, which per `mpv_video.dart:152,212-231` does not trigger ring reallocation on file switch unless window size or non-contain `BoxFit` changes). The RESZ-F1 design doc MUST specify these exact harness deltas as future RESZ-F1 tasks — do NOT edit `real_file_switch_test.dart` in Phase 27.

**ResizeMeter Frame-Timing & Switch Controls Pattern** (`example/lib/resize_lab.dart` lines 1-30, 129-192):
```dart
// Opt-in environment variables (lines 5-13):
//   MPV_EXAMPLE_FRAMELESS=1        custom title bar (simple_player window shape)
//   MPV_EXAMPLE_VIDEO=0            unmount MpvVideo (host-window baseline)
//   MPV_EXAMPLE_METRICS=1          emit RESIZE_METRICS JSON after each drag
//   MPV_EXAMPLE_THREADS=separate   unmerged platform/UI threads
//   MPV_EXAMPLE_RENDERER=skia      disable Impeller

final class ResizeMeter with WidgetsBindingObserver {
  static const Duration _settle = Duration(milliseconds: 1000);
  static const int _jank60Us = 16667;
  static const int _jank30Us = 33333;
  // ...
  debugPrint('RESIZE_METRICS ${jsonEncode(<String, Object>{
    'session': _session,
    'samples': total.length,
    'buildP50Us': pct(build, 0.5),
    'buildP95Us': pct(build, 0.95),
    'rasterP50Us': pct(raster, 0.5),
    'rasterP95Us': pct(raster, 0.95),
    'rasterMaxUs': raster.last,
    'totalP50Us': pct(total, 0.5),
    'totalP95Us': pct(total, 0.95),
    'jank30Ratio': ratio(_jank30Us),
    'jank60Ratio': ratio(_jank60Us),
  })}');
}
```
*Adaptation for RESZ-F1 design doc:* Reference `ResizeMeter` as the existing Flutter-side `SchedulerBinding.addTimingsCallback` measurement carrier for window-resize / manual-sanity sessions, complementing `real_file_switch_test.dart`'s file-switch probe. Note that `example/lib/resize_lab.dart:20` currently imports `package:material_ui/material_ui.dart` (whereas untracked `.planning/v0.1.2/resize_lab.dart.bak:20` imported `package:flutter/material.dart`) — flag this as a pre-run check for RESZ-F1.

**Folded-Todo Evidence Carrier (`resize-front` Keep-Front Reallocation Path)** (`example/integration_test/impeller_smoke_modes.dart` lines 16-20, 586-671):
```dart
//   MPV_KIT_SMOKE_DIAG=resize-front
//       Reproducer for the 10-05 soak abort candidate: setSize on a
//       controller that already published a front frame while its texture
//       stays mounted (RenderOnce keep_front -> VulkanContext::AllocateRing).
//       Trace marker before and after every await.

Future<void> _runResizeFront(Player player, int rounds) async {
  // ...
  // First allocation: publishes a front frame at 1280x720.
  await controller.setSize(1280, 720);
  final firstReady = await _waitUntil(() {
    final fps = player.mpv.tryGetProperty('estimated-vf-fps');
    return fps is num && fps > 0 && _resizeEvents > firstBaseline;
  }, timeout: const Duration(seconds: 30));
  await Future<void>.delayed(const Duration(milliseconds: 500));

  // The candidate abort shape: reallocate while a front frame exists and
  // the compositor is still sampling it.
  await controller.setSize(640, 360);
  final secondReady = await _waitUntil(
    () => _resizeEvents > secondBaseline,
    timeout: const Duration(seconds: 30),
  );
  // ...
}
```
*Adaptation for Phase 27:* Archive the folded todo ("Diagnose second-controller first-frame stall in resize-front and d05") in both the investigation report (Hypothesis 2 real-world stall case) and the RESZ-F1 ladder design doc (as a dedicated reallocation diagnostic leg), strictly desk-only with zero execution.

**Benchmark Report Header & Matrix Table Framing** (`docs/perf/2026-11-03-switch-resize.md` lines 1-10, 56-68):
```markdown
# Windows Switching / Rapid Resize — Black-Frame Fix (dev.7)

**Date:** 2026-11-03 · **Machine:** Windows 11 x64, RTX 4060 Laptop, 16-thread CPU ·
**libmpv:** pinned `v0.1.0-dev.6` bundle · **Flutter:** 3.47.9.

## Measurements
| Backend | Playing switch (40 samples) | Aspect switch | Paused switch | `nullDescribes` / `nullPixels` |
|---|---|---|---|---|
```
*Adaptation for RESZ-F1 design doc:* Define the RESZ-F1 result-recording template in this exact style (Machine/GPU/libmpv-version/Flutter-version header + one-variable-at-a-time matrix rows: prebuilt `mpv.exe` native window vs self-built `0.41.0-1113` libmpv on `mpv_kit` vs official `0.42.0` `mpv_kit` baseline vs `autoTuneDemuxer: false` leg, Anime4K explicitly OFF, auto 20 rounds + manual sanity check, three-tier reference lines `<2ms / 2-8ms / >8ms` marked as RESZ-F1 reference lines per D-02).

---

### 3. `C:\Users\REDACTED\.zcode\cli\memories\projects\mpv_kit-b10fc94a5282b63c\memory/mpv-kit-resz-smooth-resize-investigation.md` (memory, file-I/O)

**Location:** External persistent memory directory (outside git repo; NOT committed; NOT excerpted here).
**Role:** Persistent cross-session technical knowledge carrier for RESZ-04 and downstream RESZ-F1 planning.
**Update Pattern & Guardrails (D-04, ROADMAP SC3):**
- **Supersede, do not append stale guesses:** Update existing sections in place so stale preliminary assumptions (e.g. `mpv #15099` as a resize issue — corrected in `.planning/research/SUMMARY.md:56` to memory-leak issue, while canonical resize issues are `#7204` / `#12685`; and run `37941083740` provenance — corrected to `37921161855` / `37927355727`) are clearly resolved.
- **Fact vs Hypothesis separation (hard rule D-04):**
  - *Allowed as facts:* Tier 1–4 + Tier 6 provenance verification results (with `best-effort provenance` and `identity ≠ provenance` qualifiers), upstream timeline facts (`PR #18842` merged 2026-11-19 postdates both `fd9265a905` [2026-10-09] and `v0.42.0` [2026-11-04/05] — "not behind upstream"), observed `mpv_kit` native/Dart code paths (`VulkanContext::AllocateRing`, `RenderOnce`, `MpvVideo._buildFixedTarget`, `Player._autoTuneDemuxer`, `resize-front` folded-todo stall case), and pointer to the archived RESZ-F1 ladder design doc.
  - *Must be labeled `假说` (NEVER conclusion):* Any architectural attribution (core vintage vs texture-ring reallocation vs native-window VO presentation path vs demuxer auto-tune) and candidate RESZ-F1 fix directions (texture-ring reallocation optimization / dual-ring preallocation / native-window path).

---

### 4. Conditional Static PE / Ghidra Helper (Only If Needed in RESZ-02 Tier 6)

**Analog:** `tools/rea_abi_audit/pe_audit.py` (lines 1-21) + `docs/reverse-engineering/03-flutter-windows-texture-consumption.md` (lines 577-581)

**Pure-Stdlib Read-Only PE Inspection Convention** (`tools/rea_abi_audit/pe_audit.py` lines 1-21):
```python
#!/usr/bin/env python3
"""libmpv PE ABI 审计 — 解析导出表/导入 DLL，并与期望符号清单比对。

用法:
  python -I pe_audit.py <libmpv-2.dll> ...

退出码: 0 = 通过; 1 = 缺失期望符号或检出禁止依赖; 2 = 文件格式错误。
纯标准库实现, 可在任意平台 CI 上运行 (仅解析, 从不加载/执行目标)。
"""
from __future__ import annotations

import argparse
import struct
import sys
from pathlib import Path
```
**Ghidra Headless Invocation Convention** (`docs/reverse-engineering/03-flutter-windows-texture-consumption.md` lines 35, 577-581; adapted for Ghidra 12.2 pure-Java `GhidraScript` on this host — Ghidra 12.2 ships PyGhidra only without Jython and has no 12.2 PyGhidra venv here, while OpenJDK 25 is installed):
```text
D:/ghidra_12.2_PUBLIC/support/analyzeHeadless.bat <project_dir> <project_name>
  -import <target_exe> -processor x86:LE:64:default
  -scriptPath <script_dir> -analysisTimeoutPerFile <seconds> -postScript <Script.java> <out>
```
*Constraints (D-03, D-06, STACK.md):* Tool ladder MUST run cheapest-first (`strings`/PE/upstream-commit/recipe-diff/run-log cross-check BEFORE Ghidra). Ghidra is capped at **4 hours hard wall-clock** with a pre-written named-questions list; keep Ghidra project directory and any raw dumps **outside the git working tree** (e.g. `D:/ghidra-work-resz/`), never inside git and never mutating `.planning/research/resz-evidence/`.

---

## Read-Only Reference Surface (Protected Native & Dart Code — DO NOT MODIFY)

The Phase 27 investigation reads these tracked files to ground Hypothesis 2 (texture-ring reallocation / external-texture bridge) and the RESZ-F1 ladder design. **Zero edits allowed (product code diff = 0; LCYC-01 frozen surface).**

### R-1. `packages/mpv_kit_video/src/render_backend.h` [READ-ONLY-ANALOG]

**Contract anchors** (lines 63-67, 81-103, 169-185):
```cpp
/// [RenderBackend::AllocTargets] keep_slot sentinel: keep the generation
/// already in retirement (the previous resize's survivor) alive instead of
/// releasing it, and allocate the new ring around it.
inline constexpr int kKeepRetiredFront = -2;

// Deferred-release contract (lines 83-89):
// - Vulkan keeps only [keep_slot]'s target; every other old target is released
//   once its last GPU work has completed. Its next AllocTargets first releases
//   that survivor (AllocateRing calls FreeRetired).

virtual bool keeps_retired_front() const { return false; }
virtual bool AllocTargets(int count, int width, int height, int keep_slot,
                          std::string* error) = 0;
virtual void FreeRetired() = 0;
```

### R-2. `packages/mpv_kit_video/src/vulkan_backend.cc` [READ-ONLY-ANALOG]

**Per-image timeline wait & ring reallocation path** (lines 370-423, 541-550):
```cpp
void DestroyAll(VkDevice device, VkSemaphore timeline, VulkanInterop* interop,
                std::vector<SharedImage>* images) {
  if (!device || images->empty()) return;
  for (auto& img : *images) {
    if (img.ready_value != 0) {
      VkSemaphoreWaitInfo wi{VK_STRUCTURE_TYPE_SEMAPHORE_WAIT_INFO};
      wi.semaphoreCount = 1;
      wi.pSemaphores = &timeline;
      wi.pValues = &img.ready_value;
      vkWaitSemaphores(device, &wi, 1'000'000'000ull);
    }
    if (img.image || img.platform) interop->DestroyImage(device, &img);
  }
  images->clear();
}

bool VulkanContext::AllocateRing(int count, int width, int height,
                                 SharedImage* keep_retired, bool adopt_retired,
                                 std::string* error) {
  if (!adopt_retired) {
    FreeRetired();
    retired_.clear();
    if (keep_retired && (keep_retired->image || keep_retired->platform))
      retired_.push_back(std::move(*keep_retired));
  }
  if (keep_retired) *keep_retired = SharedImage{};
  DestroyAll(device_, timeline_, interop_, &ring_);
  ring_.resize(count);
  for (auto& img : ring_) {
    if (!interop_->CreateImage(physical_device_, device_, width, height, &img)) {
      *error = "failed to create shared image";
      FreeRing();
      return false;
    }
  }
  return true;
}
```
*Analytical significance for Phase 27:* `AllocateRing` synchronously awaits each old ring slot's timeline semaphore (`DestroyAll`), destroys all non-retired shared Vulkan+D3D11 KMT images, and sequentially creates `count` (default 7 on Windows due to `quarantine=4`) new shared images on the render thread.

### R-3. `packages/mpv_kit_video/src/video_renderer.cc` & `video_renderer.h` [READ-ONLY-ANALOG]

**RenderOnce reallocation lock & AllocStats instrumentation** (`video_renderer.cc` lines 761-805, 835-841; `video_renderer.h` lines 160-169):
```cpp
// video_renderer.h:160-169
struct AllocStats {
  int64_t count;
  int64_t last_us;
  int64_t max_us;
  int64_t total_us;
};

// video_renderer.cc:794-805, 840-841
if (w != ring_w_ || h != ring_h_) {
  // Timed for alloc_stats(): this is the GPU stall a resize costs the
  // render thread, the quantity the switch-stutter investigation needs.
  const auto alloc_begin = std::chrono::steady_clock::now();
  {
    // Under the lock: AcquireFront() must never observe a half-built ring.
    std::lock_guard<std::mutex> lock(mutex_);
    if (!render_backend_->AllocTargets(ring_size_, w, h, keep_front, error)) {
      // ... fallback_quarantine = 2, fallback_ring = 5 retry ...
    }
    if (!failed_before_render) { ring_w_ = w; ring_h_ = h; }
  }
  if (release_retired) render_backend_->FreeRetired();
  RecordAlloc(std::chrono::steady_clock::now() - alloc_begin);
}
```
*Analytical significance for Phase 27:* `AllocTargets` executes **while holding `mutex_`**, which also serializes Flutter's compositor callback `AcquireFront()` during the entire `DestroyAll` + `CreateImage` x `ring_size_` critical section.

### R-4. `packages/mpv_kit_video/windows/d3d11_backend.cpp` [READ-ONLY-ANALOG]

**Contrast: D3D11 backend reallocation without GPU wait** (lines 279-315):
```cpp
// Releasing the old ring without a GPU wait (unlike the Vulkan backend's
// per-image timeline wait) is safe here because: D3D11 Release() defers
// the actual destruction until in-flight work retires; Flutter's ANGLE
// consumer holds its own COM reference on any texture it still samples...
if (keep_slot != kKeepRetiredFront)
  FreeRetired();
if (keep_slot >= 0 && keep_slot < static_cast<int>(slots_.size()) &&
    slots_[keep_slot].texture)
  retired_.push_back(std::move(slots_[keep_slot].texture));
slots_.clear();
slots_.resize(static_cast<size_t>(count));
for (Slot& slot : slots_) {
  if (!CreateSlot(width, height, &slot, error)) { /* ... */ }
}
```
*Analytical significance for Phase 27:* Provides a direct Vulkan-vs-D3D11 contrast inside `mpv_kit` itself for RESZ-F1's ladder matrix (same Flutter external-texture bridge, different reallocation wait semantics).

### R-5. `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` [READ-ONLY-ANALOG]

**Diagnostic `stats` channel exposing native timing to Dart** (lines 241-255):
```cpp
{EncodableValue("shownW"), EncodableValue(inst->shown_w.load())},
{EncodableValue("shownH"), EncodableValue(inst->shown_h.load())},
{EncodableValue("shownChangeNs"), EncodableValue(inst->shown_change_ns.load())},
{EncodableValue("nowNs"), EncodableValue(SteadyNowNs())},
// Ring reallocation cost (render thread), see VideoRenderer::alloc_stats.
{EncodableValue("allocCount"), EncodableValue(inst->renderer->alloc_stats().count)},
{EncodableValue("allocLastUs"), EncodableValue(inst->renderer->alloc_stats().last_us)},
{EncodableValue("allocMaxUs"), EncodableValue(inst->renderer->alloc_stats().max_us)},
{EncodableValue("allocTotalUs"), EncodableValue(inst->renderer->alloc_stats().total_us)},
```

### R-6. `packages/mpv_kit_video/lib/src/mpv_video.dart` [READ-ONLY-ANALOG]

**Resize debounce & fixed-target `BoxFit.contain` vs non-contain switch paths** (lines 19-25, 125-138, 150-152, 212-231):
```dart
class MpvVideo extends StatefulWidget {
  const MpvVideo({
    super.key,
    required this.controller,
    this.fit = BoxFit.contain,
    this.resizeDebounce = const Duration(milliseconds: 80),
    this.capRenderSize = true,
  });
```
```dart
// lines 150-152, 212-223:
// Contain is the default and matches mpv's own window model: the render
// target is the box and mpv letterboxes the video inside it.
if (widget.fit == BoxFit.contain) return _buildFixedTarget(dpr);
// ...
// A file switch therefore changes neither the render target nor the texture;
// only a window resize does.
```
*Analytical significance for Phase 27:* Distinguishes two distinct user scenarios that RESZ-F1's ladder MUST keep separate: (a) **window-adaptive resize on video switch** (what standalone `mpv.exe` does via `autofit` / `vo_reconfig` — triggers `setSize` and ring reallocation when a Flutter host resizes its window to match video resolution) vs (b) **fixed-window file switch under `BoxFit.contain`** (`allocCount` delta = 0 on file switch unless the app resizes the window or uses non-contain `BoxFit`).

### R-7. `packages/mpv_kit/lib/src/player/player.dart` [READ-ONLY-ANALOG]

**`autoTuneDemuxer` hook on `videoParams.stream`** (lines 102-113, 185-186, 351-385):
```dart
// Player constructor (line 113):
bool autoTuneDemuxer = true,

// Listener registered in Player._ (line 186):
_subs.add(videoParams.stream.listen(_autoTuneDemuxer));

// Callback (lines 356-385):
void _autoTuneDemuxer(MpvVideoParams? params) {
  if (_disposed || !_demuxerAutoTune || params == null) return;
  final w = params.width, h = params.height;
  final budget = demuxerQueueBudgetForTesting(w ?? 0, h ?? 0);
  // ... calls mpv.setProperty('demuxer-max-bytes', budget.fwd) &
  //     mpv.setProperty('demuxer-max-back-bytes', budget.back)
}
```
*Analytical significance for Phase 27:* Explains why ROADMAP SC2 & D-01 mandate an `autoTuneDemuxer: false` core-suspect leg in the RESZ-F1 A/B ladder — `Player` synchronously mutates `demuxer-max-bytes` / `demuxer-max-back-bytes` via FFI on every cross-resolution `videoParams` event during a switch.

---

## Shared Patterns

### Evidence Qualification & Provenance Discipline
**Sources:** `.planning/research/STACK.md` (lines 165-172), `.planning/research/PITFALLS.md` (lines 389-448, 482-489), `.planning/research/resz-evidence/README.md` (read-only local input)
**Apply to:** `docs/reverse-engineering/04-resz-smooth-resize-investigation.md`, `27-RESZ-F1-LADDER-DESIGN.md`, and the external persistent memory file.
- Every artifact/log/commit citation MUST carry the explicit qualifier **`identity ≠ provenance`** and **`best-effort provenance`** (upstream release `2026-10-09-fd9265a905` purged; live checksum permanently impossible).
- Every evidence item MUST be classified by the 6-tier stack from `STACK.md`:
  - Tier 1: Local binary hash + embedded strings (`binary-identity.txt`, `binary-version-strings.txt`)
  - Tier 2: Upstream `mpv-player/mpv` commit verification (`git describe` / GitHub API on `fd9265a9058d32d2cfdb16a02114669a6a62209e`)
  - Tier 3: Build recipe git history (`zhongfly/mpv-winbuild @ 139f1eed320e` + `shinchiro/mpv-winbuild-cmake @ b2856ee6deed`)
  - Tier 4: Archived GitHub Actions run logs (`37921161855` 11:01Z CI Build + `37927355727` 12:01Z Daily Build; plus `37941083740` provenance correction; optional `gh attestation`)
  - Tier 5: Isolated VM-only `mpv.com --version` (NEVER run on dev host; omitted in desk-research-only Phase 27 unless already safe/unneeded)
  - Tier 6: Ghidra 12.2 headless structural comparison (`D:\ghidra_12.2_PUBLIC`, **4h hard timebox**, named questions only, behavioral spec only)

### Language & Terminology Convention (D-05)
**Source:** `27-CONTEXT.md` D-05 + `.planning/phases/26-a4k-anime4k/26-VERIFICATION.md`
**Apply to:** Both Phase 27 markdown deliverables and the persistent memory update.
- Body prose in Chinese; keep canonical technical terms in English (e.g., `frame hitch`, `texture ring`, `keep_front`, `kKeepRetiredFront`, `best-effort provenance`, `identity ≠ provenance`, `vo_reconfig`, `REAL-SWITCH`, `autoTuneDemuxer`).

### Legal & Repository Hygiene Gate (D-06, ROADMAP SC4, LEGAL-03)
**Source:** `27-CONTEXT.md` D-06 + `docs/adr/0007-gpl-full-bundle.md` + `.planning/ROADMAP.md` §Phase 27 & §Phase 28
**Apply to:** All Phase 27 plans and verification checks.
- **Zero decompiled pseudocode** in `docs/reverse-engineering/04-*.md` or any repo file (behavioral specs and source/string/structural facts only).
- **Zero binaries / Ghidra projects / `.planning/research/resz-evidence/` files** added to git (`git status` check + zero `git add -f`).
- **Zero product code edits** (`git diff packages/ example/ native/` must be empty).
- Phase 27 report commit/publication remains gated by Phase 28 LEGAL-01 review.

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `C:\Users\REDACTED\.zcode\cli\memories\projects\mpv_kit-b10fc94a5282b63c\memory/mpv-kit-resz-smooth-resize-investigation.md` | persistent memory | file-I/O | Lives outside the git repository in the ZCode memory store; update in place following D-04 & ROADMAP SC3 guardrails rather than copying an in-repo file |

---

## Metadata

**Analog search scope:** `docs/reverse-engineering/`, `docs/perf/`, `docs/adr/`, `docs/ARCHITECTURE.md`, `example/lib/`, `example/integration_test/`, `packages/mpv_kit_video/src/`, `packages/mpv_kit_video/windows/`, `packages/mpv_kit_video/lib/src/`, `packages/mpv_kit/lib/src/player/`, `tools/rea_abi_audit/`, `.planning/phases/26-a4k-anime4k/`, `.planning/research/`
**Tracked analogs verified (`git ls-files`):** 19
**Files scanned:** 21 (19 git-tracked + 2 local read-only/external inputs inspected for schema & role)
**Pattern extraction date:** 2026-12-02
