# Phase 35: Triage Ledger (dead-code candidates + graded dispositions + P34 legacy linkage)

**Produced by:** plan 35-01 (Task 3 presentation half), 2026-12-18
**Status:** Sections 1–4 PRESENTED — awaiting the user's item-by-item lock at the 35-01 Task 3 blocking checkpoint (gate="blocking-human"). **LOCKED PENDING** — Section 5 reserved for the checkpoint answer recorded verbatim. This plan changes zero product code (deletion belongs to plan 35-02 after checkpoint approval — 29-TRIAGE :55 同构).

---

## 0. Producing method (mandatory disclosure)

- **Primary tool:** code-review-graph **HTTP MCP** server v2.4.0 at `http://127.0.0.1:5566/mcp` (repo `D:\mpv_kit`; the vendored `native/mpv/` tree is forgotten from the graph per the P29-era start script, so graph queries inherently scope to project code) — session `4e924493f2444ed49366db4f07f633ee`, 2026-12-18. Tools invoked: `refactor_tool mode="dead_code"` (six scope queries), `get_impact_radius_tool` (per deletion-candidate face; see 2.1).
- **Query log (verbatim, reproducible by 35-02):** `refactor_tool {mode:"dead_code", file_pattern:"packages/mpv_kit/"}` → 20; `..."packages/mpv_kit_libs/"` → 1; `..."packages/mpv_kit_video/"` → 4683 (server full-scope total; per-subdirectory queries: lib 5, src 158, windows 43, linux 59, macos 17 — sum 282; full-scope delta is the same server-side counting artifact recorded at 29-TRIAGE :57 — both numbers reported for honesty); `..."tools/"` → 8; `..."example/lib"` → 77 (showing 50 of 77).
- **⚠ Stale-graph warning (threat T-35-01 / T-29-02 同型, this time conclusive):** graph `built_at_sha 23c49f7f25ed0dcc5fb5f738f5fba266323bb83e`, `built 2026-11-29T17:31:24` (age ≈ 19.1 days at query time), `head_sha d556bfef1299fda63f92e3d85814de1b39577f04` (query-time HEAD), `head_matches_build: false`. The graph **predates the P29 deletions** (it still lists `readTarGz` / `compare_pixel`, both deleted 2026-12-03 in plan 29-05 — falsified against the current tree, see 2.1) **and predates the ENTIRE Phase 31–34 face** (its 20 mpv_kit hits and 282 mpv_kit_video per-subdirectory sum are byte-identical to the P29 scan; `thumbnail_models.dart` and every other P31-34 file is not indexed — `get_impact_radius_tool` on it returns "target not indexed", its own confidence note: "this 0 is not evidence that none exist"). **Consequence:** graph hits are线索 only for the pre-P31 face; every candidate is re-verified against the CURRENT tree before listing (T-29-02 discipline), and the P31-34 new face is covered by analyzer + repo-wide grep + the P34 review face — NOT by the graph.
- **Cross-checks (current tree, authoritative):** `git grep`-family repo-wide reference counts over packages/ + example/ + tools/ + native/ (code files; CHANGELOG/doc mentions counted separately and labeled), plus `dart analyze --fatal-infos` (Dart 3.14.3 / Flutter 3.50.3) per package — five scopes, **No issues found** in all five (2.6). `@pragma('vm:entry-point')` re-scan at ledger time: **zero hits in packages/ example/ native/ tools/** (only `.planning/` prose mentions) — CLN-1 category remains an empty set (2.6).
- **Known false-positive typology (29-TRIAGE :80-90, applied verbatim):** (1) `@Int32()` ffi annotation misparse (`MpvNodeUnion.Int32`, bindings.dart:245); (2) cast edge invisible (`MpvEventCommand`, events.dart cast); (3) tear-off edge invisible (`_onWakeup` mpv.dart:744 `NativeCallable.listener(_onWakeup)`; `_onRequest` stream_bridge.dart:258) — **CLN-1 FFI-callback class: hit ⇒ excluded**; (4) cross-package edge invisible (`_autoTuneDemuxer` player.dart:339, consumer in mpv_kit_video/anime4k.dart). Plus framework-override shape (`build`/`createState`/`initState`/`didChangeMetrics`/`didUpdateWidget` — called by the framework, no static edge) and C++ RAII implicit-call shape (`Com` special members).
- **Zero deletions performed.** This ledger is a candidate list only; deletion authority = the user's item-by-item lock of Section 1/2 (S5), execution = plan 35-02 (which re-verifies every locked row against the then-current tree before removal — 29-TRIAGE §3 同构).

---

## 1. Graded triage table

Source: 34-REVIEW 14 deferred findings (M3/M4/L1–L12, registered out-of-scope by the 34-09 fix cycle — `.planning/phases/34-thmb/deferred-items.md:35-71`) + dispose_probe 易态家族 (WINDOWS.md #16 + 行 22). 15 rows (5 defect-registered / 4 PERF-04 candidate-source / 1 annotation-route execution row / 1 doc-face / 3 race-lifecycle defect faces / 1 testing-infra open row), 2026-12-18.

| id | severity | finding | disposition | evidence / notes |
|----|----------|---------|-------------|------------------|
| L3 | LOW | `ThumbnailProgress.advance/cancelOne/copyWith` production-zero-consumption convenience members (thumbnail_models.dart:207-223; 34-REVIEW L3) | **annotation-route (D35-3)** — `@visibleForTesting`, executed by 35-02 Task 1 | §2.4 row L3. Zero deletion, zero API change, zero dependency change; NOT a deletion candidate (CLN-1 test-reference class × public-API wholesale-export face). Freeze evidence §3: `_baseline` untouched by annotation. |
| L5 | LOW | engine dispose → closed cache still accepts late `_put` writes into its private map (dead engine retains bytes to GC) | 关闭→后续阶段 + **PERF-04 候选源 flag (D35-4)** | §2.4 row L5. Memory/lifecycle face — execution only if PERF-01/attrib-window evidence confirms (35-03); not dead code. |
| L9 | LOW | facade `_providers`/`_providersByEngineKey` unbounded growth over long sessions | 关闭→后续阶段 + **PERF-04 候选源 flag (D35-4)** | §2.4 row L9. |
| L10 | LOW | distinct out-of-range explicit times share the clamped frame but cache under distinct keys (duplicate decode + budget) | 关闭→后续阶段 + **PERF-04 候选源 flag (D35-4)** | §2.4 row L10. |
| L12 | LOW | parent-close leaves facade permanently deaf; no restart face; owned engine not drained | 关闭→后续阶段 + **PERF-04 候选源 flag (D35-4)** | §2.4 row L12. Restart/ownership design question — user decision face if promoted. |
| M3 | MEDIUM | compat facade lazily builds one owned engine per `(format, quality)` — unbounded worker-core population | 关闭→后续阶段 | §2.4 row M3. Defect face (resource population), not dead code; 34-09 scope ruling registered it; NOT flagged PERF-04 by D35-4 (which names L5/L9/L10/L12 only). |
| M4 | MEDIUM | relay temp file names predictable (`mpv_kit_thumb_$pid.<seq>.$ext`, CWE-377 face) | 关闭→后续阶段 | §2.4 row M4. Security gate's SECURED posture unchanged (34 期 security 结论引用); defect face, not dead code. |
| L1 | LOW | compat magic-failure detail interpolates `"$_format.name"` literally (diagnostic string bug) | 关闭→后续阶段 | §2.4 row L1. One-character cosmetic diagnostic defect; not dead code. |
| L2 | LOW | thumbnail_widget.dart:12 stale "RED stub" header comment (implementation is GREEN full) | 关闭→后续阶段 | §2.4 row L2. Doc-face; comment edit is not a symbol deletion — outside the 35-02 locked-deletion authorization surface; candidate for any future doc sweep. |
| L4 | LOW | eviction broadcast precedes key registration (8K+ over-budget self-evict window misses facade/provider maps) | 关闭→后续阶段 | §2.4 row L4. Race defect face. |
| L6 | LOW | `lastFailure` is a shared mutable diagnostic port across concurrent calls | 关闭→后续阶段 | §2.4 row L6. Defect face. |
| L7 | LOW | `cacheKeyFor` does not fold Windows drive-letter case (duplicate decode/budget) | 关闭→后续阶段 | §2.4 row L7. As-documented per D3 scope (34-DECISIONS); defect face. |
| L8 | LOW | dispose race maps the `'closed'` main-load face to `seekFailure` instead of `disposed` | 关闭→后续阶段 | §2.4 row L8. Diagnostic-classification defect face. |
| L11 | LOW | example block reads `playlist.value` without listening; `didChangeDependencies` rebuilds providers per dependency change (aggravates L9) | 关闭→后续阶段 | §2.4 row L11. THMB-09 human-verify carrier (34 期裁定可接受)；example face, not dead code. |
| DPP-1 | testing-infra | dispose_probe_test.dart ten-segment subprocess probe degrades below the 12-row floor on this machine (5 crash cells, 0xC0000409 family) + first hosted-linux manifestation (run 50240731125 linux ×2 Dart 348/1) | **open — test-infra hardening candidate, owner 32-01 maintainers; Phase 35 zero action (D35-5)** | §2.5 row. Non-dead-code, non-product face; 35-02 复绿门 named-gate 例外（WINDOWS #16 既有基线）。 |

**Grading summary (presentation state):** annotation-route-execution 1 (L3) · PERF-04 candidate-source flags 4 (L5/L9/L10/L12) · closed→registered 9 (M3/M4/L1/L2/L4/L6/L7/L8/L11) · open-32-01 1 (DPP-1). Deletion candidates: **0** (§2.1). **This table is the deletion authorization surface: the lock approves exactly these dispositions — and nothing else.**

---

## 2. Dead-code candidate report (report-only; net deletion candidates: 0)

### 2.1 Deletion candidates — net result: 0 (the list is EMPTY; "delete nothing" is what the lock approves)

| check | result | evidence |
|-------|--------|----------|
| `readTarGz` (stale-graph libs hit) | **FALSIFIED — already deleted** (plan 29-05, commit-recorded in 29-TRIAGE §3) | current-tree code grep (packages/ example/ tools/ native/): **0 refs**; sole remaining mention = `packages/mpv_kit/CHANGELOG.md:33` (the 29-period dead-code-sweep changelog line — doc mention, not code) |
| `compare_pixel` (stale-graph tools hit) | **FALSIFIED — already deleted** (plan 29-05) | current-tree code grep: **0 refs**; `pixel_verdict` (:96, :237) is the live wrapper target; sole mention = CHANGELOG.md:33 |
| DC-3 unnecessary import (29-05) | **FALSIFIED — already deleted** (plan 29-05) | current `example/integration_test/anime4k_smoke_test.dart` imports: 4 lines, no `shader_store.dart` import |
| `ThumbnailProgress.advance/cancelOne/copyWith` (L3 — the only production-zero-consumption face found) | **NOT a deletion candidate** — CLN-1 (only-test-referenced) × public-API (wholesale export) ⇒ **annotation route per D35-3**, executed 35-02 Task 1 | repo-wide grep: `advance(` → definition models.dart:207 + 2 test refs (thumbnail_cache_test.dart:153,157), production 0; `cancelOne` → definition :214 + 1 test ref (:162), production 0; `copyWith` on `ThumbnailProgress` → definition :218 + 1 test ref (:168), production 0 (all lib-side `.copyWith` hits are `TextStyle`); engine constructs `ThumbnailProgress` directly (:356/:364/:418) — the class and its fields are live; only the three convenience members are unconsumed |
| anything else (analyzer/grep sweeps, P31-34 face) | **no candidate found** | `dart analyze --fatal-infos` × 5 scopes: No issues found (zero unused_element/unused_field/unused_import warnings repo-wide — 2.6); P31-34 new-face review face = 34-REVIEW (its only production-zero-consumption finding is L3) |

**Impact radius:** for the one zero-consumption face (L3) `get_impact_radius_tool {changed_files:["packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart"]}` returned "target not indexed" (stale graph does not index P34 files; its own confidence note says the 0 is not evidence of absence) — the authoritative radius evidence for that file is the repo-wide grep above (analyzer-authoritative precedent = 29-TRIAGE DC-3 row). No deletion candidate exists, so no further radius runs were required.

### 2.2 Scope A — packages/mpv_kit: 20 graph hits, 0 deletable (all exclusions reasoned; re-verified against current tree)

| symbol | file:line (stale graph) | current-tree refs (code grep) | classification / exclusion reason | action |
|--------|-----------|-----------|-----------------------------------|--------|
| MpvOptionType | src/generated/option_types.dart:5 | 837 | API freeze — barrel-exported | report-only-excluded |
| MpvOptions | src/generated/options.dart:10 | 39 | API freeze — barrel-exported | report-only-excluded |
| MpvAsyncCommand | src/core/mpv.dart:910 | 6 | API freeze — `mpv.dart` wholesale-exported; live consumer in example | report-only-excluded |
| MpvRenderContext | src/ffi/bindings.dart:23 | 17 | API freeze — bindings.dart barrel-exported; C-ABI mirror | report-only-excluded |
| MpvFormat | src/ffi/bindings.dart:30 | 29 | API freeze — live | report-only-excluded |
| MpvEventId | src/ffi/bindings.dart:63 | 51 | API freeze — live | report-only-excluded |
| MpvRenderApiType | src/ffi/bindings.dart:124 | 1 dart ref (definition; + CHANGELOG mention) | API freeze — C-ABI mirror kept for the audited render surface (29 期同形) | report-only-excluded |
| MpvRenderParamType | src/ffi/bindings.dart:142 | 1 dart ref (definition; + CHANGELOG mention) | API freeze — same; WR-02/28-03 approved member shrink stands | report-only-excluded |
| MpvNodeUnion | src/ffi/bindings.dart:225 | 2 | API freeze — C-ABI mirror of `mpv_node` union | report-only-excluded |
| MpvNodeUnion.Int32 | src/ffi/bindings.dart:245 | n/a | **FP type 1** — `@Int32()` ffi annotation on a union field misread as uncalled function | report-only-excluded (false positive) |
| MpvNodeList | src/ffi/bindings.dart:259 | 4 | API freeze — live (node.dart) | report-only-excluded |
| MpvEventStartFile | src/ffi/bindings.dart:329 | 3 | API freeze — live | report-only-excluded |
| MpvEventCommand | src/ffi/bindings.dart:379 | 2 (events.dart cast) | **FP type 2** — cast edge invisible to graph; live | report-only-excluded (false positive) |
| _onWakeup | src/core/mpv.dart:744 | 5 (definition + `NativeCallable.listener(_onWakeup)` tear-off + intra-doc refs) | **FP type 3 / CLN-1 FFI-callback class — hit ⇒ excluded** | report-only-excluded (false positive) |
| _onRequest | src/core/stream_bridge.dart:258 | 5 (incl. stream_bridge_test.dart) | **FP type 3 / CLN-1 FFI-callback class — hit ⇒ excluded** (callback registration + test) | report-only-excluded (false positive) |
| _autoTuneDemuxer | src/player/player.dart:339 | 5 — **incl. cross-package mpv_kit_video/anime4k.dart** | **FP type 4** — cross-package edge invisible to graph; live | report-only-excluded (false positive) |
| _reportSourceError | src/player/player.dart:1148 | 2 (definition + call site) | live | report-only-excluded |
| _onEvent | src/player/player.dart:1166 | 11 | live | report-only-excluded |
| _trackId | src/player/player.dart:1202 | 4 | live | report-only-excluded |
| _stringMap | src/player/player.dart:1208 | 2 (definition + call site) | live | report-only-excluded |

Line numbers are the stale graph's (23c49f7f tree); every symbol re-verified live by the refs column at HEAD `d556bfe`. Analyzer corroboration: `dart analyze --fatal-infos packages/mpv_kit` → **No issues found**.

### 2.3 Scope B — packages/mpv_kit_video 补课 (29-period wholesale exclusion corrected; SC2: per-row 外科级 or 剔除+理由 only — no wholesale exclusion)

29-TRIAGE §2.3 excluded this scope in full («Every hit is protected surface (BUGCLN-01 zero-touch)… No deletion candidate is taken from this scope — listed and excluded with reason per BUGCLN-01») — that wholesale form is the反面先例 this section corrects: every bucket is classified row-by-row below. Bucket counts (stale graph): lib 5 / src 158 / windows 43 / linux 59 / macos 17 = 282 — identical to the P29 scan, confirming the graph does not index the P31-34 face; the **P34 mpv_kit_video new face** (`mpv_thumbnails/thumbnail_image/thumbnail_provider/thumbnail_widget.dart`) is therefore covered by analyzer + grep (zero findings — 2.6) and the 34-REVIEW face (L2/L4/L9/L11/L12 — classified in §2.4), not by the graph.

| representative row (per bucket) | bucket | current-tree refs | classification (SC2 vocabulary) | reason (剔除理由 where excluded) |
|--------|--------|-------------------|-------------------------------|-------------------------------|
| `MpvVideoBackend` video_controller.dart:20 | lib (5) | live — ADR-0004-frozen public enum, barrel-exported | **剔除（注明理由）** | 里程碑约束逐字: ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结 = API freeze; deletion = public-API break, prohibited |
| `_deliverPending` video_controller.dart:403 / `_onEvent` video_controller.dart:423 | lib (5) | live (2 refs each — wired callbacks) | **剔除（注明理由）** | method-channel/event wiring edges invisible to graph (tear-off-adjacent FP class); live |
| `createState` mpv_video.dart:47 / `didUpdateWidget` mpv_video.dart:72 | lib (5) | framework overrides | **剔除（注明理由）** | framework-override FP by construction |
| `mpv_d3d11_init_params` / `mpv_opengl_init_params` (src/include/mpv/*.h) | src (158) | vendored-shape C header struct mirrors | **剔除（注明理由）** | C-ABI mirror of upstream mpv render API (protected vendored-shape surface; consumers in C++ plugin) |
| render-core classes (src/**) | src (158) | live/protected | **剔除（注明理由）** | 里程碑约束逐字: 统一 `RenderBackend` 生命周期、平台原生图形后端不得删除、不得改架构与状态机 — the whole bucket is that protected surface |
| `D3D11Interop` (+ ctor/dtor/members) d3d11_interop.{h,cpp}; `D3D11RenderBackend` d3d11_backend.cpp:197 | windows (43) | live (C++ interop implementation) | **剔除（注明理由）** | platform native graphics backend = protected surface (cannot delete/re-architect); graph has no C++ implicit-call edges |
| `PendingEvent` linux/mpv_kit_video_plugin.cc:63 | linux (59) | live — it was the C-#12 fix object (29-03) | **剔除（注明理由）** | live plugin-lifetime queue object; C++ edge-invisible FP |
| `ProbeAttempt`/`GlProbeResult` linux/gl_interop.cc | linux (59) | live GL probe path | **剔除（注明理由）** | protected render-path surface |
| `MetalInterop` macos/Classes/metal_interop.h:22 | macos (17) | live | **剔除（注明理由）** | protected platform backend surface |
| P34 new face (mpv_thumbnails/thumbnail_image/provider/widget) | (not in graph) | analyzer+grep: zero unused findings | **无候选** — 34-REVIEW 的 L2/L4/L9/L11/L12 已按 §2.4 逐条分类（全部缺陷/文档面，非死代码） | SC2 分类闭合：该面没有死代码候选；唯一 zero-consumption 面（L3）在 mpv_kit 包内 |

**Bucket conclusion:** mpv_kit_video contributes **zero deletion candidates** — every hit is either API-freeze (frozen enum), protected render-backend surface (里程碑硬约束), vendored-shape C-ABI mirror, framework-override FP, or C++ edge-invisible FP. No 外科级 deletion row arises; the 外科级 vocabulary remains available to 35-03 (PERF-04 surgical fixes with fault-injection + golden reverify) but no candidate requires it in this ledger.

### 2.4 P34 14 deferred items — per-row linkage (零静默丢弃)

Each row points at its 34-REVIEW.md section (file/issue detail lives there) and its deferred-items.md registration line. Kind column: D=defect face, DOC=doc face, MEM=memory/lifecycle face.

| id | kind | 34-REVIEW locus | classification | disposition | 35 期执行面 |
|----|------|-----------------|----------------|-------------|-------------|
| M3 | D | 34-REVIEW M3 (thumbnail_compat.dart:192-205) | not dead code — unbounded engine population defect | 关闭→后续阶段（34-09 scope ruling 登记在案） | none (35 期零动作) |
| M4 | D | 34-REVIEW M4 (thumbnail_compat.dart:685-693) | not dead code — CWE-377 face, SECURED posture unchanged | 关闭→后续阶段 | none |
| L1 | D | 34-REVIEW L1 (thumbnail_compat.dart:619-624) | not dead code — diagnostic string interpolation bug | 关闭→后续阶段 | none |
| L2 | DOC | 34-REVIEW L2 (thumbnail_widget.dart:12) | stale comment (not a symbol) | 关闭→后续阶段（注释编辑不在 35-02 删除授权面内） | none |
| **L3** | — | 34-REVIEW L3 (thumbnail_models.dart:207-223) | **production-zero-consumption public convenience members — the only deletion-candidate-shaped finding of P31-34** | **注解路线 per D35-3**（`@visibleForTesting`；删除路线不取 — CLN-1 × API 只增不破） | **注解已执行（35-02 Task 1, commit `4f6b270`）**；api_freeze `_baseline` 零改动 |
| L4 | D | 34-REVIEW L4 (thumbnail_provider.dart:112-117 + mpv_thumbnails.dart:373-380) | not dead code — eviction/registration race | 关闭→后续阶段 | none |
| L5 | MEM | 34-REVIEW L5 (thumbnail_cache.dart vs thumbnail_engine.dart:420) | memory/lifecycle face (dead-engine retained bytes) | 关闭→删除面 + **PERF-04 候选源 flag (D35-4)** | 35-03 only if baseline-confirmed (triple gate) |
| L6 | D | 34-REVIEW L6 (thumbnail_compat.dart:100-107, 167) | not dead code — shared mutable diagnostic port | 关闭→后续阶段 | none |
| L7 | D | 34-REVIEW L7 (thumbnail_cache.dart:47-64) | not dead code — Windows case-folding (as-documented per D3) | 关闭→后续阶段 | none |
| L8 | D | 34-REVIEW L8 (thumbnail_engine.dart:1252-1257 + thumbnail_compat.dart:596-601) | not dead code — failure-reason mislabel under dispose race | 关闭→后续阶段 | none |
| L9 | MEM | 34-REVIEW L9 (mpv_thumbnails.dart:163-166, 219-234) | memory face — unbounded facade maps | 关闭→删除面 + **PERF-04 候选源 flag (D35-4)** | 35-03 only if baseline-confirmed |
| L10 | MEM | 34-REVIEW L10 (thumbnail_engine.dart:869-877) | memory face — clamped-time duplicate cache keys | 关闭→删除面 + **PERF-04 候选源 flag (D35-4)** | 35-03 only if baseline-confirmed |
| L11 | D | 34-REVIEW L11 (example/lib/debug_playback_sections.dart:638, 696-699) | not dead code — example rebuild/listen defect (aggravates L9) | 关闭→后续阶段（THMB-09 human-verify carrier 可接受，34 期裁定） | none |
| L12 | MEM | 34-REVIEW L12 (mpv_thumbnails.dart:181-213) | memory/lifecycle face — parent-close deaf facade, owned engine undrained | 关闭→删除面 + **PERF-04 候选源 flag (D35-4)** | 35-03 only if baseline-confirmed; restart/ownership = design decision face |

### 2.5 dispose_probe 易态家族 — 开列行 (per D35-5)

| id | registration | disposition |
|----|--------------|-------------|
| DPP-1 | WINDOWS.md #16 (34-02: five crash cells 0xC0000409 family, 10-11 rows < 12-row floor, throwaway-worktree-proven environmental at pristine head 4970fc5) + WINDOWS.md 行 22 (run 50240731125 linux ×2 Dart 348/1 = first hosted-linux manifestation, "recorded open for a dedicated dispose_probe-hardening cycle") + deferred-items.md 两节 (登记文本先例 :3-32) | **测试基建加固候选 — open, owner 32-01 lifecycle maintainers / Windows real-machine verification leg; Phase 35 zero action (D35-5)**. 非死代码、非产品面；35-02 复绿门按 named-gate 协议排除 `dispose_probe_test.dart`（既有基线）。**时点注记（2026-12-18 并行提交 `2d1e93b`）**：WINDOWS 行 22 同日获得 resolution 数据点（run 50255155132 linux ×2 Dart 绿——hosted linux 首显未复现，按行记 one-off datapoint）；本机 #16 登记与 D35-5 的 open 处置不受影响，仍归 32-01 专属加固周期。 |

### 2.6 Analyzer cross-check + vm:entry-point re-scan (ledger-time, both recorded for 35-02 reuse)

- `dart analyze --fatal-infos` (Dart 3.14.3 / Flutter 3.50.3): `packages/mpv_kit` / `packages/mpv_kit_libs` / `packages/mpv_kit_video` / `example` / `tools` → **No issues found** × 5 (zero unused_element/unused_field/unused_import anywhere — the analyzer independently corroborates the zero-deletion-candidate conclusion; logs archived `.planning/tmp/35-perf/analyze-*.log`, untracked scratch).
- `@pragma('vm:entry-point')` full-repo re-scan at ledger time: **zero hits in packages/ example/ native/ tools/** (only `.planning/` prose mentions of the CLN-1 category text) — CLN-1's vm:entry-point class remains an empty set; 35-02 must re-run this scan at execution time.

### 2.7 Scope C/D — tools/ (8 hits → 0 deletable) and example/lib (77 hits → 0 deletable)

- tools/: `compare_pixel` **already deleted (29-05)**; `padnum` native/mpv/TOOLS/lua/autoload.lua:208 = vendored upstream tree (case-insensitive `TOOLS/` substring artifact, 29 期同形) = protected; `Com` special members (d3d11_caps_probe.cpp:83-95) = C++ RAII implicit-call FP (class `Com` live, 23 refs at P29).
- example/lib: 77 hits (showing 50). 39 of the 50 are framework overrides (`build`/`createState`/`initState`/`didChangeMetrics`); the 11 non-override names in the shown window were each grep-verified live on the current tree at 2+ refs (definition + wired use): `_onTimings`/`_finish`/`_onDispose`/`_onEvent`/`_showMediaInfo`/`_showScreenshot`/`_saveScreenshot`/`_setA`/`_setB`/`_clear`/`ResizeMeter`(4); the remaining 29 期-named live symbols outside the shown window also re-verified: `_readTyped`/`_readAsync`/`openDebugTone`/`_resetAdjustments` (2 refs each). Zero deletion candidates — same conclusion shape as 29-TRIAGE Scope D, re-proven at the current tree.

---

## 3. Freeze-test evidence (pre-deletion baseline runs, one per package)

### 3.0 Deletion execution record (plan 35-02 Task 2, 2026-12-18)

**Executed by:** plan 35-02 Tasks 1–2, 2026-12-18, start HEAD `4d816cf` (4d816cfba6a040a292f4aaf840c2d7d7669f3295), branch `feat/mpv-master-upgrade`. Authority: Section 2.1 + the LOCKED checkpoint answer (2026-12-18, verbatim 「照单锁定（推荐）」) — the lock approves exactly the tabled dispositions — **and nothing else**. Every locked row would have been re-verified against the CURRENT tree before removal (29-TRIAGE §3 同构); per-row re-verification is N/A because the locked deletion list is EMPTY.

**Zero-deletion close-out (locked list EMPTY):** **no deletions — locked list empty.** Section 2.1's net deletion-candidate table is EMPTY: its only deletion-shaped near-miss `readTarGz` was FALSIFIED (already deleted in plan 29-05, §2.1 row 1), and the one production-zero-consumption face (L3) went the D35-3 **annotation route**, not deletion (executed 35-02 Task 1, commit `4f6b270`). Why the list is empty: Phase 29 already swept the repo's dead-code candidates, and the P31–34 new face was reviewed with zero deletable findings (§2.2–§2.5 + `dart analyze --fatal-infos` × 5 scopes: zero unused warnings, §2.6). The tree moved `d556bfe` (lock-time HEAD) → `4f6b270` between lock and execution solely via this plan's Task 1 annotation commit (1 file, 11 insertions, 0 deletions — `git show --stat 4f6b270`), so the locked deletion set cannot have gone stale: there are zero rows to re-verify and zero deletions performed.

**Mechanical consequences:** none — no deletion was performed, so no orphaned imports or follow-on edits exist (29-TRIAGE :134 形态——本计划为空清单，无机械后果可披露). CLN-1 protected classes (FFI callbacks / `@pragma('vm:entry-point')` / test-referenced / example·doc-referenced): untouched by construction (zero deletions).

**Late findings discipline (29-TRIAGE :136 形态):** none found during execution — Task 1's `dart analyze --fatal-infos` surfaced zero unused warnings and no dead symbol was discovered after the lock. Any dead symbol discovered after this point is a late finding: annotate here, do NOT delete (needs a new checkpoint).

| package | command | result |
|---------|---------|--------|
| packages/mpv_kit | `cd packages/mpv_kit && dart test test/api_freeze_test.dart` (mirrors-only, no libmpv needed) | **All tests passed!** (+1), rc=0 — `_seams`/`_extensionSeamsPhase32`/`_baseline` intact, zero drift at HEAD `d556bfe` |
| packages/mpv_kit_video | `cd packages/mpv_kit_video && flutter test test/backend_api_test.dart` | **All tests passed** (+2), rc=0 |

**Disclosure (honesty):** `packages/mpv_kit_video` has **no** `api_freeze_test.dart` — its frozen-face guard is the milestone constraint itself (ADR 0004 reason syntax + public `MpvVideoBackend` enum freeze) plus `backend_api_test.dart` (the ADR-0004 reason/enum pure-function face), which is what was run. The mpv_kit `api_freeze_test.dart` reflection loop covers `Mpv`/`Player` only; thumbnail classes are not in `_baseline` and are naturally invisible to it (34-PATTERNS §6 零漂移论证面沿用). 35-02 must re-run both after any deletion (and the L3 annotation does NOT touch `_baseline` — annotation adds no member names; if a future seam is added it must be registered additively per the `_seams`/`_extensionSeamsPhase32` 只增先例).

### 3.1 PERF-03 re-green gates (plan 35-02 Task 3, 2026-12-18, end HEAD `4f6b270`)

Four gates, each run once (red = honest stop, no rerun-for-green; dispose_probe named-gate excluded from pass criteria per WINDOWS #16 既有基线). Full logs: `.planning/tmp/35-perf/gates-3502/` (gitignored, local only).

| gate | command | result | verdict |
|------|---------|--------|---------|
| 1a analyzer | `cd packages/mpv_kit && dart analyze --fatal-infos` | rc=0, No issues found! | PASS |
| 1b analyzer | `cd packages/mpv_kit_video && flutter analyze --fatal-infos` | rc=0, No issues found! (3.4s) | PASS |
| 1c analyzer | `cd packages/mpv_kit_libs && dart analyze --fatal-infos` | rc=0, No issues found! | PASS |
| 2a tests | `cd packages/mpv_kit && dart test $(ls test/*_test.dart \| grep -v dispose_probe_test)` (explicit 24-file list, dispose_probe excluded per named-gate protocol) | rc=0, `00:39 +333 ~17: All tests passed!` | PASS |
| 2b tests | `cd packages/mpv_kit_video && flutter test` | rc=0, `00:23 +107: All tests passed!` | PASS |
| 2c tests | `cd packages/mpv_kit_libs && dart test` | rc=0, `00:00 +27: All tests passed!` | PASS |
| 2-named | `cd packages/mpv_kit && dart test test/dispose_probe_test.dart` (single run, honest record) | rc=1, Some tests failed, **collected 11 C5-PROBE rows** — identical signature to the pre-existing WINDOWS #16 baseline (34-01/34-02 corroboration: 10-11 rows, native crash cells on this Windows machine); D35-5 owner=32-01 maintainers, phase-35 action=none | NAMED-EXCLUDED (not in pass criteria; recorded as-is, no rerun, no cherry-pick) |
| 3 integration 本机腿 | `cd example && MPV_KIT_LIBMPV_PATH=D:/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/libmpv-2.dll PATH="$PATH:<same lib dir>" flutter test integration_test/real_plugin_test.dart -d windows` (real plugin, real playback, hook-built v0.1.9 libmpv — 34-07 convention) | rc=0, `00:10 +1: All tests passed!`; INTEGRATION `{"libmpvApi":"2.6","mpvVersion":"mpv v0.42.0","backend":"vulkan","reason":"vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU","elapsedMs":211,"fps":30.0}`; INTEGRATION-SOAK `{"resizeEvents":30,"cycles":10,"renderErrors":0,"deviceLost":0}` | PASS |
| 4 golden run-only | `bash build/phase24/goldens/run_all.sh` | last line **`ALL rc=0`** (log: g4-golden-run_all.log) | PASS |
| 4 golden freeze | `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` | rc=0, **all 15 checksum rows OK** (file lines 1-2 are `#` comments, skipped by sha256sum); zero non-`: OK` output lines | PASS |
| 5 api_freeze 2nd run (post-deletion record; deletion count = 0) | mpv_kit `dart test test/api_freeze_test.dart`; mpv_kit_video `flutter test test/backend_api_test.dart` | mpv_kit rc=0 `+1: All tests passed!`; video rc=0 `+2: All tests passed!` — `_seams`/`_extensionSeamsPhase32`/`_baseline` intact, zero drift at `4f6b270` | PASS |

**Product-face diff scope check (red line):** `git diff --name-only 4d816cf..HEAD -- packages native build .github` = exactly `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart` (the L3 annotation, 11 insertions); plus `.planning/` docs only. Zero `.github` / `build/` / `native/` / golden-artifact changes (golden gate ran read-only).

**Hosted legs honest disclosure (pending, push-gate):** the three-platform hosted CI legs (real-libmpv tests + integration on linux/windows/macOS runners) were NOT run in this plan — branch not pushed (pushing is the user's authorization surface; 34-period honesty discipline: hosted legs zero-run for an unpushed branch). Handover: **hosted legs green after push = PERF-03 closure condition, re-checked at 35-04 wrap-up** (handover line carried in 35-02-SUMMARY.md).

---

## 4. Export-list evidence (two barrels, full snapshot + show/hide narrowings + wholesale marking)

### 4.1 Barrel 1 — `packages/mpv_kit/lib/mpv_kit.dart` (export section, verbatim at HEAD `d556bfe`)

```dart
export 'src/core/handle_lease.dart';
export 'src/core/errors.dart';
export 'src/core/events.dart';
export 'src/core/mpv.dart';
export 'src/core/node.dart' show readNode, writeNode;
export 'src/core/stream_bridge.dart'
    show MpvMemoryStreamSource, MpvStreamOpener, MpvStreamSource;
export 'src/ffi/bindings.dart';
export 'src/ffi/library.dart';
export 'src/generated/catalog.dart';
export 'src/generated/catalog_types.dart';
export 'src/generated/option_types.dart';
export 'src/generated/options.dart';
export 'src/player/anime4k.dart';
export 'src/player/hwdec_defaults.dart'
    show defaultHwdecFor, defaultHwdecForBackend;
export 'src/player/models.dart' hide secondsToDuration, nodeInt;
export 'src/player/player.dart';
export 'src/player/resume_options.dart';
export 'src/thumbnail/thumbnail_cache.dart';      // ← P34 wholesale
export 'src/thumbnail/thumbnail_compat.dart';     // ← P34 wholesale
export 'src/thumbnail/thumbnail_engine.dart';     // ← P34 wholesale
export 'src/thumbnail/thumbnail_models.dart';     // ← P34 wholesale — L3's three members sit on THIS public face
```

### 4.2 Barrel 2 — `packages/mpv_kit_video/lib/mpv_kit_video.dart` (export section, verbatim at HEAD `d556bfe`)

```dart
export 'package:mpv_kit/mpv_kit.dart';

export 'src/anime4k/anime4k.dart';
export 'src/anime4k/shader_store.dart';
export 'src/mpv_video.dart';
export 'src/thumbnail/mpv_thumbnails.dart';       // ← P34 wholesale
export 'src/thumbnail/thumbnail_image.dart';      // ← P34 wholesale
export 'src/thumbnail/thumbnail_provider.dart';   // ← P34 wholesale
export 'src/thumbnail/thumbnail_widget.dart';     // ← P34 wholesale
export 'src/video_controller.dart';
```

### 4.3 Show/hide 收窄三处 (the only narrowed exports in the repo, verbatim)

1. `node.dart` → `export 'src/core/node.dart' show readNode, writeNode;`
2. `stream_bridge.dart` → `export 'src/core/stream_bridge.dart' show MpvMemoryStreamSource, MpvStreamOpener, MpvStreamSource;`
3. `models.dart` → `export 'src/player/models.dart' hide secondsToDuration, nodeInt;`

### 4.4 Wholesale-export marking (the L3 论证面)

`thumbnail_models.dart` is **wholesale-exported** by barrel 1 (line 52, no show/hide) and re-exported transitively by barrel 2 (via `export 'package:mpv_kit/mpv_kit.dart'`) — therefore every public member of `ThumbnailProgress` (including `advance`/`cancelOne`/`copyWith`) is on the **public API surface**, and deleting any of them = public-API contraction, prohibited by the milestone constraint「公共 API 只增不破」. This is the D35-3 annotation-route evidence: the members are an *unused convenience layer on the public export face* (34-REVIEW L3 原话「公开导出面上的未用便利层」), and `@visibleForTesting` marks them analyzer-visibly without touching the name set (api_freeze `_baseline` unaffected — §3).

---

## 5. Checkpoint record (RESERVED — populated after the user's lock)

**Status: LOCKED PENDING** — the 35-01 Task 3 blocking checkpoint (gate="blocking-human") presents Sections 1–4; the user locks item-by-item (`lock-as-tabled`) or adjusts rows before locking (`adjust`). The verbatim answer + date will be recorded here in the 29-TRIAGE :45 form; on `adjust`, the adjusted rows are written back into Sections 1–2 before the LOCKED mark is set. Until then, **plan 35-02 must not execute any deletion or annotation** — this ledger lock is the only legal deletion authorization (S5), and the L3 annotation execution in 35-02 Task 1 is likewise gated on this lock.

---

## 6. Late findings discipline (29-TRIAGE :136 形态，逐字收编)

**Late findings:** none at presentation time — the execution-time re-verification sweeps (repo-wide grep of every stale-graph symbol, five-scope `dart analyze --fatal-infos`, `vm:entry-point` re-scan, P31-34 face review cross-check) surfaced zero additional dead-code candidates. **Any dead symbol discovered after the user's lock is a late finding: annotate here, do NOT delete (needs a new checkpoint).**

---

*Triage ledger (presentation half) generated by plan 35-01 Task 3, 2026-12-18. Graph session 4e924493f2444ed49366db4f07f633ee (code-review-graph v2.4.0, built_at_sha 23c49f7f, head_matches_build: false — stale ≈ 19.1 days, per-candidate current-tree re-verification applied); Dart 3.14.3 / Flutter 3.50.3; HEAD d556bfe. Zero product code changed by this plan.*

## LOCKED — Checkpoint answer recorded verbatim (2026-12-18)

**用户锁定答案（逐字）：「照单锁定（推荐）」** —— §1 十五行处置 + §2 删除候选空表全部按表定案；
35-02 据此执行：L3 注解路线（D35-3）+ 复绿四门；删除清单为空 = 零删除合法收口。
晚发现纪律武装：锁定后新发现死符号 = 只注记不删（29-TRIAGE :136 形态）。

## 7. PERF-04 优化裁定附录（plan 35-03，2026-12-18 —— SI FAIL 必做路径收口）

计划编号说明：计划文本称「§5 优化裁定附录」；本台账 §5 已被检查点记录占用（35-01 落档），裁定附录按单调节号落 **§7**（35-VALIDATION 的 verify grep 门不受影响——节头含 `## 7` 且 PERF-04 计数已 ≥3）。

**背景（mandating 事实）：** 35-BASELINE §4 用户裁定 SI 读法（250 MB = 238.42 MiB）→ 基线三 run 峰值 244.5/248.2/244.9 全部超门（超 6.1/9.8/6.5 MiB）→ 判定 FAIL 入档 → 35-03 优化从条件性升格必做，目标 ≥10 MiB 峰值 WS 削减。裁定依据的归因窗数值全部落 35-BASELINE §7（本节每行引用其数值行）。裁定纪律 = D35-4 执行三重门 + `.planning/v0.1.1/PLAN.md:89` 逐字（「只做 P0 证实的项；不做"看起来更整洁"的重写」）。

### 7.1 候选裁定行（零缺行、零第三态）

| 候选 | 裁定 | 证据（引用 35-BASELINE §7 数值行） |
|------|------|-----------------------------------|
| **L5** 引擎 dispose 后关闭 cache 仍接受晚到 `_put`（死引擎私有 map 滞留字节） | **关闭 —— 不作用于本基线场景（零代码改动）** | 基线场景纯播放、零缩略图引擎操作（35-BASELINE §5.3 逐字 + 本节 B3 行）；引擎仅经 `MpvThumbnails.start`/compat 路径构造，example 基线窗 debug 面板（F10）`if (debugOpen)` 门控不打开（example/lib/main.dart:252）；回放机器面实测 −1.9 MiB（B3 play−import：当前 116.1 vs v0.1.1 118.0——当前树更轻）→ 该面对基线峰值无可测效应。「not a meaningful memory lever for this scenario — zero code change」（v0.1.1 BASELINE §2.4 措辞形状）。 |
| **L9** 门面 `_providers`/`_providersByEngineKey` 无界增长 | **关闭 —— 不作用于本基线场景（零代码改动）** | 门面 map 仅经 `providerFor`/`start` 填充（mpv_thumbnails.dart:219-234 登记注释自证单一归属）；基线窗零调用；同 B3/§5.3 证据链。零代码改动。 |
| **L10** 越界显式时间共享钳制帧但按不同键缓存（重复解码+budget） | **关闭 —— 不作用于本基线场景（零代码改动）** | 引擎运行时 fetch 面（thumbnail_engine.dart），基线窗零引擎操作；同 B3/§5.3 证据链。零代码改动。 |
| **L12** parent-close 门面永久失聪、无 restart 面、自有引擎不排空 | **关闭 —— 不作用于本基线场景（零代码改动）** | 门面生命周期面，基线窗门面从未 start；同 B3/§5.3 证据链。restart/ownership 设计问题维持 §1 既有登记（关闭→后续阶段），本计划不扩面。零代码改动。 |
| **mpv_kit_video 外科级行**（35-02 转来消费面） | **消费完成 —— 零行可裁定（零代码改动）** | 台账 §2.3 bucket 结论逐字：「the 外科级 vocabulary remains available to 35-03 (PERF-04 surgical fixes with fault-injection + golden reverify) but **no candidate requires it in this ledger**」——零外科行带来；35-03 未触及 RenderBackend 生命周期/平台原生图形后端/golden 架构（保护面 S0 零非许可改动，git diff 复核见 35-03-SUMMARY）。故障注入测试与 golden 重验因此无对象（无外科动作即无验证义务）。 |
| **归因窗发现 6a：工具链面**（Flutter/Dart 3.50.2→3.50.3，含捆绑引擎与 AOT 运行时） | **证实为 SI FAIL 根因面 —— 非代码优化候选（不执行；升级裁定面呈报用户）** | C1' A/B 对照（35-BASELINE §7.3）：v0.1.1 树（sha `dd58bfa`）× 当前工具链 × dev.9 DLL 字节（pin sha 校验 `036ed371…` = 历史 234.0 app 同一 DLL）→ 峰值 253.6/245.6（med 249.6）对历史同配置 234.0 = **工具链面 +15.6 MiB（median 基准；run 逐个 +19.6/+11.6）**。量级 ≫ 目标 ≥10 MiB，且回收手段（工具链回退/钉版）在本计划优化授权范围外 = 用户决策面。 |
| **归因窗发现 6b：JIT 静态类装载面 +10.3 MiB**（P31-34 barrel 增量的 JIT 上限形状） | **未证实为 app 级杠杆 —— 不执行** | headless import 对照（当前 242.5 vs v0.1.1 232.2，§7.2 表）；但 AOT app 级复合对照为**负**（当前树 med 244.9 vs 同工具链旧树 med 249.6 = **−4.7 MiB**，§7.3）——AOT tree-shaking + 未触页使该静态面不在 app 峰值显形（app.so 磁盘 +2.05 MB 仅磁盘形状）。无 ≥10 MiB 杠杆可言，零代码改动。 |
| **归因窗发现 6c：回放接线/调参面** | **无回归 —— 无候选（零代码改动）** | B3 play−import：当前 116.1 vs v0.1.1 118.0（−1.9 MiB）；两树 OPENED 行调参状态一致（d3d11va-copy / extra-frames=2 / threads=4，§7.2）——v0.1.1 修复完整保留，无缺陷级外科对象。 |

### 7.2 收口行

**no confirmed candidates — zero code change**（零改动收口合法形态——v0.1.1 BASELINE §2.4 直系先例「not a meaningful memory lever … Do not implement it」+ D35-4 `unconfirmed-candidates=closed-zero-code-change`）。

裁定面结论（数字如实）：证实削减量 **0 MiB**；对 SI 门（238.42 MiB）的目标缺口 **≥10 MiB 期望未达成**（基线峰值超门 6.1-9.8 MiB 的根因 = 工具链面 +15.6 MiB，本仓自 v0.1.1 全部改动合计 −4.7 MiB 为负贡献——即 **SI 门在当前树不可达的根因面不在本仓产品代码内**）。根因面呈报协调方转用户裁定（工具链回退/钉版或门读法重议均属用户决策面）。本计划未为凑数做任何未证实改动、未放宽任何口径（S2 红线：零重跑择优；D35-1/D35-2 沿用）。35-04 末次重扫照常在当前树执行（产品面零变化，重扫前提成立）。
