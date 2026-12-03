# Phase 29: Triage Ledger (dead-code candidates + graded dispositions)

**Produced by:** plan 29-01 (Task 1 + Task 2 write-phase), 2026-12-03
**Status:** Section 1 PRESENTED — awaiting the user's item-by-item lock at the 29-01 Task 2 blocking checkpoint (D-03). Section 2 complete. Section 3 reserved for plan 29-05. This plan changes zero product code.

---

## 1. Graded triage table (D-03)

Source: `.planning/codebase/CONCERNS.md` #2–#13 (12 items) + `.planning/phases/23-vendor/23-REVIEW-DISPOSITION.md` WR-01/WR-02/IN-01/IN-02/IN-03 (5 open) + Mimosa scan-2026-12-02T17-56-34 (12 findings: `tools/check_route_probe.py:431` handed off + 11 vendored-upstream) + 7 pending todos in `.planning/todos/pending/` — 26 source items across 28 rows (C-#8 splits into 8a/8b; IN-02 splits into IN-02t/IN-02r) (7 fix / 6 fixed-already / 4 wontfix / 8 filed / 1 closed-by-27 / 1 stays-pending / 1 vendored-excluded, 2026-12-03)

| id | severity | finding | disposition | evidence / notes |
|----|----------|---------|-------------|------------------|
| C-#4 | MEDIUM | PickBackBuffer falls back to slot 0 after a failed invariant in release builds — busy ring handed out, corrupt/tearing frames (video_renderer.cc:573-583) | fix | Plan 29-02: surgical return -1 + RenderOnce SkipFrame degradation (CONCERNS action 4 verbatim), ring-exhaustion fault test, deliberate fault.txt re-freeze with golden gate. D-01 surgical scope. |
| C-#10 | LOW | MpvEventData.decode null-checks data only for commandReply; getPropertyReply/propertyChange/hook would segfault on null (events.dart:42,78,86) | fix | Plan 29-03: copy the line-50 guard shape to the three sites + visibleForTesting seam beside propDecodesForTesting (events.dart:95-96) + injected-null fault tests (event_pump_test.dart:60-81 shape). |
| C-#12 | LOW | PostMessageW hands PendingEvent ownership to the window proc; window destroyed before dispatch leaks the event (mpv_kit_video_plugin.cpp:379-390) | fix | Plan 29-03: plugin-lifetime flag + queued-message drain in destructor; delegate unique_ptr ownership contract byte-untouched; golden gate proves render core unaffected. D-01 surgical scope. |
| WR-01 | WARNING | UPSTREAM.md:37 attributes the private-range renderer param define+doc to patch 0001; it actually lives in 0004 (grep proves: 0x6d6b0003 in 0004-*.patch) | fix | Plan 29-03: correct the one 0001-row cell; ledger-accuracy fix, prose only — PATCH-DRIFT does not read prose. |
| IN-03 | INFO | options.dart header claims 833 options but emits 817 static consts — generator counts the raw name list, members counted after skip filters (gen_options.dart:49 vs 57/83/87) | fix | Plan 29-04: single-caliber count in the generator + regenerate options.dart; diff confined to the header count line. |
| MIM-431 | HIGH (static advisory) | tools/check_route_probe.py:431 main() opens argv paths with zero containment (Mimosa hand-off, report finding "main 是 path-traversal 入口") | fix | Plan 29-04: cwd-confined path validation before open, exit-2 usage contract kept, --self-test dispatch kept, new self-test CASES entries. |
| IN-02r | INFO | release.yml publish job has no concurrency group — two tag publishes can race (23-REVIEW-DISPOSITION:10 residual; the timeout half is already handled) | fix | Plan 29-04: job-level concurrency block on publish only, cancel-in-progress: false (a new tag must queue, never cancel an in-flight publish); no workflow-level group so build jobs stay parallel. First concurrency block in the repo — no in-repo analog (PATTERNS "No Analog Found"). |
| C-#2 | HIGH | Core README claimed distributed builds are LGPL-2.1-or-later | fixed-by-28 | 28-01 (LEGAL-02) rewrote README to the NOTICE pointer; commit 14d7771 lineage per 29-CONTEXT.md. Ledger annotation only. |
| WR-02 | WARNING | Bundle re-pin + MpvRenderParamType.renderer removal had no CHANGELOG entry | fixed-by-28 | 28-03 (REL-01) wrote three-package CHANGELOG entries for 0.1.8. Ledger annotation only. |
| IN-01 | INFO | release.yml --prerelease fired on every future v* tag | fixed-by-28 | 28-03 promoted v0.1.8 stable via gh release edit --prerelease=false (STATE.md Phase 28 record); instance-level promotion was the user-approved 28-03 choice — the release.yml:419 `--prerelease` trigger itself remains, so the v0.1.9 release MUST repeat the stable promotion. Ledger annotation only. |
| IN-02t | INFO | Workflows lacked timeout-minutes | fixed (pre-phase) | timeout-minutes present at native-verify.yml:232,479,493,508 and macos-route.yml:25 (PATTERNS-verified). Ledger annotation only. |
| C-#8a | MEDIUM | bundle pin v0.1.5 lagged package version; release.yml header comment contradicted GPL-full intent | fixed-by-28 | 28-03 pinned v0.1.8 via tools/pin_bundles.dart; 28-01 cleaned the stale audit comment (LEGAL-02). Ledger annotation only. |
| C-#13 | LOW | bt/ holds 38 MB of loose dev DLLs, easy to confuse with shipped artifacts | fixed-at-HEAD | The explanatory comment already exists at .gitignore:15-17 ("Stale local libmpv DLLs (Oct 15, pre-rebase): superseded by the mpv_kit_libs hook bundle"). Ledger annotation only — no edit needed. |
| C-#7 | MEDIUM | Full upstream mpv tree (917 files) tracked in git; pack grows each vendor bump | wontfix | PATCH-DRIFT byte-provenance architecture REQUIRES the full base+patches tree (check_patches.sh contract: base+patches==native/mpv); shallow vendoring would break the provenance gate. 31 MB pack documented as acceptable (CONCERNS Tech Debt mitigation already in place). |
| C-#11 | LOW | _prependWindowsSearchPath permanently mutates process PATH (library.dart:172-186) | wontfix (documented-intentional) | Required so the bundle dependency closure resolves; already skips when the dir is first (library.dart:180). Plan 29-03 adds a documenting comment at the site; behavior unchanged. |
| C-#8b | MEDIUM | release.yml still triggers on any v* tag; legacy v2.0/v3.0 doc tags exist | wontfix | Doc tags are release-history markers — deleting tags rewrites published history; rescoping the trigger (CONCERNS action 5 suggests libs/v*) changes release behavior, wrong risk-class for a cleanup phase. Recorded as future release-hygiene work in the row notes. |
| C-#3 | MEDIUM | No NativeFinalizer/reassemble handling — hot restart leaks the full native player (dev-only) | wontfix | Dev-only leak, already documented at video_controller.dart:203-206; a finalizer would race the plugin's own teardown ordering (destructor ownership-move idiom) for near-zero user benefit. Documented, zero code. |
| C-#5 | MEDIUM | Mpv.dispose runs mpv_terminate_destroy synchronously on the UI isolate; wedged stream read can stall up to 30 s | filed | Design-level async teardown redesign (per D-03 default). Tracking: new todo file .planning/todos/pending/ created in plan 29-05; CONCERNS row annotated filed. MAY BE PROMOTED to fix by the user at this checkpoint (D-01/D-03). |
| C-#6 | MEDIUM | create passes raw handle + 9 symbol addresses as ints over the method channel; stale pointer after dispose/hot-restart → native crash | filed | Guard redesign touches the method-channel contract (architecture-adjacent). Tracking: new todo file in plan 29-05; CONCERNS row annotated filed. |
| C-#9 | MEDIUM | No Android/iOS implementation in mpv_kit_video | filed | Platform-scope decision belongs to a future milestone; REQUIREMENTS.md Out of Scope already rules "移动端（Android/iOS/web）— 延续既有约束". Annotation points there. |
| TODO-resize | testing | Second-controller first-frame stall (resize-front/d05) | closed-by-27 | Phase 27 folded it into the RESZ-F1 ladder design as Leg R-front (27-RESZ-F1-LADDER-DESIGN.md §7). Todo annotated closed in plan 29-05. |
| TODO-gtx960 | native | GTX 960 + iGPU falls back to software, 4K60 unusable | filed | Stays pending todo (hardware-specific investigation, not defect cleanup). Annotation only. |
| TODO-nyquist | testing | Phase 12 Nyquist validation gaps | filed | Stays pending todo. Annotation only. |
| TODO-oracle | testing | macOS route test single-capture screenshot oracle | filed | Stays pending todo. Annotation only. |
| TODO-cr12 | testing | Phase 12 code-review WARN/INFO follow-ups | filed | Stays pending todo. Annotation only. |
| TODO-maxwell | testing | D3D11 slower than Vulkan on Maxwell before switch | filed | Stays pending todo. Annotation only. |
| TODO-hud | example | Larger demo HUD with more diagnostics | stays-pending | Non-defect example enhancement — explicitly NOT a BUGCLN item; row present so the inventory is exhaustive. |
| MIM-vendored | HIGH (static advisory) | 11 of 12 Mimosa findings sit in native/mpv/ (TOOLS/*.py, player/javascript/defaults.js) | wontfix-excluded | Vendored upstream tree = protected surface (BUGCLN-01); not in the release-audit surface; Mimosa report itself marks them vendored-upstream. Listed and excluded with reason per BUGCLN-01 "触及保护面的清单条目全部剔除并注明理由". |

**Row-evidence re-checks (2026-12-03, HEAD bdb2e18, executor Task 1):** re-verified live — 0x6d6b0003 present in `native/patches/0004-*.patch` and absent from 0001 (WR-01); zero `concurrency:` hits across `.github/workflows/` (IN-02r no-analog confirmed); timeout-minutes at exactly native-verify.yml:232,479,493,508 + macos-route.yml:25 (IN-02t); commit 14d7771 = "docs(28-01): fix README license pointer to NOTICE and clean release.yml comment" (C-#2); `--prerelease` still present at release.yml:417-420 (IN-01 residual clause valid); .gitignore:15 comment present (C-#13); 27-RESZ-F1-LADDER-DESIGN.md §7/R-front present (TODO-resize); events.dart:95-96 `@visibleForTesting propDecodesForTesting` seam present (C-#10); options.dart:6 header prints "(833)" (IN-03); PickBackBuffer `assert(false); return 0;` at video_renderer.cc:573-583 as transcribed in 29-PATTERNS (C-#4); PostEvent PendingEvent ownership at mpv_kit_video_plugin.cpp:379-390 as transcribed (C-#12). **Zero contradictions found — zero row adjustments.**

**LOCKED** — Checkpoint answer recorded verbatim: **"locked" (option `lock-as-tabled`)**, decided by the user on **2026-12-03**; amendments: **none** — all 28 rows stand exactly as tabled; **C-#5 stays filed** (the reserved promotion path was NOT exercised). Per D-03 this lock is the approval gate for plans 29-02..29-05: they execute only the rows as locked. Fix tier locked at 7 rows (C-#4 → 29-02; C-#10, C-#12, WR-01 → 29-03; IN-03, MIM-431, IN-02r → 29-04). Dead-code deletion list locked at DC-1..DC-3 (section 2.1) for plan 29-05 — "and nothing else".

---

## 2. Dead-code candidate report (BUGCLN-01 scoping, report-only)

**Producing method (mandatory disclosure):** primary = code-review-graph **HTTP MCP** server v2.4.0 at `http://127.0.0.1:5566/mcp` (repo `D:\mpv_kit`; the vendored `native/mpv/` tree is forgotten from the graph per `scripts/start-crg-http.ps1`, so graph queries inherently scope to project code) — session `b0e2daafc3b4450fb594d1fe5186b15a`, 2026-12-03. Tools invoked: `refactor_tool mode="dead_code"` (six scope queries below), `find_large_functions_tool` (secondary split signal), `get_impact_radius_tool` (per deletion candidate). The plan's flagged-assumption fallback (analyzer+grep) was NOT needed — the graph was reachable — but the grep re-verification ran anyway because the graph is stale: `built_at_sha 23c49f7f`, `head_sha bdb2e18c`, `head_matches_build: false`, age ≈ 4.0 days (threat **T-29-02**: stale-graph candidates are re-verified against the current tree before listing). Cross-checks: `git grep -E "\b<sym>\b"` reference counts over ALL tracked files (repo-wide, stronger than the planned packages/+tools/+example/ window), plus `dart analyze` (Dart 3.14.0 / Flutter 3.50.1) per package. Zero deletions were performed; this section is a candidate list only (deletion belongs to plan 29-05 after checkpoint approval).

**Query log (verbatim, reproducible by 29-05):** `refactor_tool {mode:"dead_code", file_pattern:"packages/mpv_kit/"}` → 20; `..."packages/mpv_kit_libs/"` → 1; `..."packages/mpv_kit_video/"` → 4683 (server full-scope total; per-subdirectory queries: src 158, lib 5, windows 43, linux 59, macos 17 — sum 282; the broad full-scope total is a server-side counting artifact, trailing-slash probe `windows/` reproduces 43, so the delta is a query-mode inconsistency in graph v2.4.0 — both numbers reported here for honesty; the disposition below is invariant to it); `..."tools/"` → 8 (includes 1 accidental vendored match `native/mpv/TOOLS/lua/autoload.lua` via case-insensitive `TOOLS/` substring); `..."example/lib"` → 77. `find_large_functions_tool {file_path_pattern:"packages/mpv_kit/lib", min_lines:80}` → 19 nodes. `get_impact_radius_tool` → see DC rows.

### 2.1 Deletion candidates (net result: 3, all outside protected surface / public API / test seams)

| id | symbol | file:line | refs (repo-wide grep) | flags: protected? / public-API? / test-seam? | evidence | proposed action |
|----|--------|-----------|----------------------|----------------------------------------------|----------|-----------------|
| DC-1 | `readTarGz` | packages/mpv_kit_libs/lib/src/tar.dart:78 | 1 (definition only) | no / no (libs barrel exports only `bundleTag` from bundles.dart — tar.dart is not exported) / no | graph dead_code; grep 1 ref; `readTar` itself is live (bundle.dart); impact radius (get_impact_radius_tool, changed_files=[tar.dart]): 1 node / 1 file affected, none via readTarGz | delete in plan 29-05 |
| DC-2 | `compare_pixel` | tools/check_route_probe.py:132 | 1 (definition only) | no / no / no (verification CLI, but the symbol is uncalled — self-test CASES and main use `pixel_verdict` directly) | graph dead_code; grep 1 ref; wrapper body: `pixel_verdict(...)` passthrough; impact radius (changed_files=[check_route_probe.py]): 0 nodes / 0 files | delete in plan 29-05 — note: same file as the MIM-431 fix (plan 29-04); sequence 29-05 after 29-04 or coordinate the hunk |
| DC-3 | unnecessary import of `package:mpv_kit_video/src/anime4k/shader_store.dart` | example/integration_test/anime4k_smoke_test.dart:22 | dart-analyzer finding (unnecessary_import — all used elements already provided by the mpv_kit_video.dart barrel import) | no / no / test file (1-line mechanical removal; not a test seam — no helper is orphaned) | `dart analyze example` (the only analyzer finding repo-wide) | delete the one import line in plan 29-05 |

### 2.2 Scope A — packages/mpv_kit: 20 graph hits, 0 deletable (all exclusions reasoned)

| symbol | file:line | grep refs | classification / exclusion reason | action |
|--------|-----------|-----------|-----------------------------------|--------|
| MpvOptionType | src/generated/option_types.dart:5 | 837 | API freeze — barrel-exported (`export 'src/generated/option_types.dart'`) | report-only-excluded |
| MpvOptions | src/generated/options.dart:10 | 43 | API freeze — barrel-exported | report-only-excluded |
| MpvAsyncCommand | src/core/mpv.dart:910 | 6 (incl. example/lib/debug_command_option_browser.dart) | API freeze — barrel exports `src/core/mpv.dart` wholesale; live consumer in example | report-only-excluded |
| MpvRenderContext | src/ffi/bindings.dart:23 | 17 | API freeze — bindings.dart barrel-exported; C-ABI mirror | report-only-excluded |
| MpvFormat | src/ffi/bindings.dart:30 | 29 (events/mpv/node/tests/tools) | API freeze — live | report-only-excluded |
| MpvEventId | src/ffi/bindings.dart:63 | 47 (events.dart switch et al.) | API freeze — live | report-only-excluded |
| MpvRenderApiType | src/ffi/bindings.dart:124 | 2 (definition + CHANGELOG mention; internal 0) | API freeze — barrel surface; C-ABI mirror kept for the audited 54-symbol surface | report-only-excluded |
| MpvRenderParamType | src/ffi/bindings.dart:142 | 2 (definition + CHANGELOG mention) | API freeze — same; WR-02/28-03 already shrank its members via approved API change | report-only-excluded |
| MpvNodeUnion | src/ffi/bindings.dart:225 | 2 (internal; node.dart accesses via `MpvNode.u`) | API freeze — C-ABI mirror of `mpv_node` union | report-only-excluded |
| MpvNodeUnion.Int32 | src/ffi/bindings.dart:245 | n/a | graph misparse — `@Int32()` ffi annotation on a union field, not an uncalled function; C-ABI mirror | report-only-excluded (false positive) |
| MpvNodeList | src/ffi/bindings.dart:259 | 4 (node.dart) | API freeze — live | report-only-excluded |
| MpvEventStartFile | src/ffi/bindings.dart:329 | 3 (events.dart, models_test) | API freeze — live | report-only-excluded |
| MpvEventCommand | src/ffi/bindings.dart:379 | 2 (events.dart:154 `data.cast<MpvEventCommand>()`) | API freeze — live; graph missed the cast edge | report-only-excluded (false positive) |
| _onWakeup | src/core/mpv.dart:744 | 2 (definition + `NativeCallable.listener(_onWakeup)` tear-off) | tear-off edge invisible to graph | report-only-excluded (false positive) |
| _onRequest | src/core/stream_bridge.dart:258 | 5 (incl. stream_bridge_test.dart) | live (callback registration + test) | report-only-excluded (false positive) |
| _autoTuneDemuxer | src/player/player.dart:339 | 4 — **incl. cross-package packages/mpv_kit_video/lib/src/anime4k/anime4k.dart** | live; graph scope missed cross-package edge | report-only-excluded (false positive) |
| _reportSourceError | src/player/player.dart:1148 | 2 (definition + call site) | live | report-only-excluded (false positive) |
| _onEvent | src/player/player.dart:1166 | 11 (player + example + video_controller) | live | report-only-excluded (false positive) |
| _trackId | src/player/player.dart:1202 | 4 | live | report-only-excluded (false positive) |
| _stringMap | src/player/player.dart:1208 | 2 (definition + call site) | live | report-only-excluded (false positive) |

`dart analyze packages/mpv_kit`: **No issues found** (zero unused_element/unused_field hints) — corroborates the all-false-positive classification.

### 2.3 Scope B — packages/mpv_kit_video: protected surface, report-only-excluded in full

Graph hits: 4683 (full-scope server total) / 282 (per-subdirectory sum: src 158, lib 5, windows 43, linux 59, macos 17). **Every hit is protected surface (BUGCLN-01 zero-touch):** `packages/mpv_kit_video/src/**` (render core + vendored-shape mpv headers), `windows/`+`linux/`+`macos/` plugin C++ (PATTERNS: plugin controller is protected), and `lib/` (5 hits incl. `MpvVideoBackend` at video_controller.dart:20 — the ADR-0004-frozen enum = API freeze). Representative hits: `PendingEvent` (linux/mpv_kit_video_plugin.cc:63 — live, it is the #12 fix object), `mpv_d3d11_init_params`/`mpv_opengl_init_params` (C header struct mirrors), `MetalInterop` (macos). The bulk is C/C++ header definitions and framework-override-shaped symbols the graph counts as edge-free. No deletion candidate is taken from this scope — listed and excluded with reason per BUGCLN-01.

### 2.4 Scope C — tools/: 8 graph hits → 1 deletion candidate (DC-2), 1 vendored exclusion, 6 RAII false positives

| symbol | file:line | grep refs | classification / reason | action |
|--------|-----------|-----------|--------------------------|--------|
| compare_pixel | tools/check_route_probe.py:132 | 1 | TRUE DEAD → DC-2 | delete (29-05) |
| padnum | native/mpv/TOOLS/lua/autoload.lua:208 | n/a | vendored upstream tree (protected surface; accidentally matched by the case-insensitive `TOOLS/` substring) | report-only-excluded |
| Com / ~Com / Com(const Com&) / operator= / operator-> / operator bool | tools/d3d11_probe/d3d11_caps_probe.cpp:83-95 | class `Com` live: 23 refs (`Com<ID3D11Device>` et al.) | RAII special members invoked implicitly by C++ semantics; graph has no implicit-call edges | report-only-excluded (false positive) |

### 2.5 Scope D — example/lib: 77 graph hits, 0 deletable

62 of 77 are Flutter framework overrides (`build`, `createState`, `dispose`, `initState`, `didChangeMetrics`, …) — called by the framework, no static call edge exists; false positives by construction. The 15 non-override names were each grep-verified live (2+ refs each: definition + tear-off/wired callback): `ResizeMeter.start` (main.dart:25), `_onTimings`, `_finish`, `_onDispose`, `_onEvent`, `_showMediaInfo`, `_showScreenshot`, `_saveScreenshot`, `_setA`, `_setB`, `_clear`, `_resetAdjustments`, `_readTyped`, `_readAsync` (all refs=2), `openDebugTone` (refs=5, incl. debug_api_smoke_test.dart). Zero deletion candidates.

### 2.6 Analyzer cross-check (dart analyze, Dart 3.14.0 / Flutter 3.50.1)

`packages/mpv_kit`: No issues found. `packages/mpv_kit_libs`: No issues found. `packages/mpv_kit_video`: No issues found. `example`: 1 issue — the unnecessary_import recorded as **DC-3**. `tools`: No issues found.

### 2.7 Secondary signal — find_large_functions_tool (informational, no deletion)

19 nodes ≥80 lines in `packages/mpv_kit/lib`: generated `options.dart` (7618) / `MpvOptions` (7608) / `catalog.dart` (4583), `player.dart` (1218) / `Player` (1164), `mpv.dart` (926) / `Mpv` (883), `bindings.dart` (891), `models.dart` (659), `MpvRenderParam` (506). All are generated code or barrel-exported live API — split/refactor candidates at most, **out of dead-code scope**; recorded so 29-05's "and nothing else" mandate has the full secondary-signal picture. (`video_renderer.cc` 971 lines sits in protected surface — not queried for action.)

### 2.8 Zero-touch proof (Task 1 gate)

`git diff --quiet 59197f8 -- packages tools example` **exits 1 — but zero changes are attributable to this plan.** The 59197f8-tree already carried 5 pre-existing, uncommitted, machine-written telemetry modifications (`.claude/state/runtime-reactive.jsonl` × 4 + `example/.claude/state/last-session-id.json`, 24 insertions / 1 deletion) and a line-ending-only `.gitignore` rewrite, all predating plan 29-01 (verified: `git log 59197f8..HEAD -- packages tools example` is EMPTY — no commit moved product code since 59197f8). Before/after content hashes of the exact gate quantity prove this plan added nothing: full-diff hash before = `6b5f0ae614ad67667930a48032b45cc15c57dc1e` = after (byte-identical); product subset excluding machine telemetry (`.claude/`, `.mimosa/`) is EMPTY both before and after (`8df8a76c4232eb4acfb7b17c724649efcff24cdf` = the empty-diff object in both runs); `git status --porcelain` hash identical before/after (`9c922ac37ee9eb235e20d2dd82d1a1e12186102f`). Working-tree state left untouched (no stash, no checkout, no clean — telemetry files remain uncommitted for their owner).

---

## 3. Executed deletions + evidence (plan 29-05, 2026-12-03)

**Executed by:** plan 29-05 Task 1, 2026-12-03, start HEAD `9321448` (93214483edf9997b02dd138cb658f2820aa8edbb), branch `feat/mpv-master-upgrade`. Authority: section 2.1 (checkpoint-approved DC-1..DC-3, locked 2026-12-03, "and nothing else"). Every candidate was re-verified against the CURRENT tree before removal (repo-wide `git grep` over packages/ + tools/ + example/ + native/, stronger than the planned window; graph is stale — built_at_sha 23c49f7f vs HEAD 93214483, `head_matches_build: false`, threat T-29-02 honored), plus a live `get_impact_radius_tool` (HTTP MCP v2.4.0, session 47739bd6..., changed_files form per tool schema) per candidate.

| id | symbol | file:line (at execution) | impact radius (re-run live) | dead-code report entry | human-review note | action taken |
|----|--------|--------------------------|-----------------------------|------------------------|-------------------|--------------|
| DC-1 | `readTarGz` (+ its now-unused `dart:io` import — `gzip`/`File` had no other user in the file) | packages/mpv_kit_libs/lib/src/tar.dart:77-79 (doc comment + 2-line body), import line 10 | get_impact_radius changed_files=[tar.dart]: 1 impacted file = test/bundle_test.dart — its refs are ALL `readTar` (bundle_test.dart:50-83; bundle.dart:123 gunzips then calls readTar), none via readTarGz; repo-wide grep readTarGz = 1 (definition only) | §2.1 row DC-1 | §2.1, checkpoint-approved in the 2026-12-03 user lock ("locked" / lock-as-tabled) | DELETED — libs barrel exports only bundleTag (bundles.dart); tar.dart not exported; no test seam touches readTarGz; `dart analyze` libs clean after, bundle_test 27/27 green |
| DC-2 | `compare_pixel` | tools/check_route_probe.py:139-142 (shifted from §2.1's :132 by 29-04's MIM-431 containment edit, commit e24b870 — hunk verified before deleting) | get_impact_radius changed_files=[check_route_probe.py]: 0 impacted files (matches §2.1; graph-stale caveat covered by grep); repo-wide grep compare_pixel = 1 (definition only — self-test CASES/CONTAINMENT_CASES and main() call `pixel_verdict` directly, :96/:243) | §2.1 row DC-2 (+ §2.4 TRUE DEAD row) | §2.1, checkpoint-approved in the 2026-12-03 user lock | DELETED — wrapper was a pure `pixel_verdict(...)` passthrough; self-test re-run green after (cases=16, rc=0); evaluate()/verdict logic byte-untouched |
| DC-3 | unnecessary `import 'package:mpv_kit_video/src/anime4k/shader_store.dart'` | example/integration_test/anime4k_smoke_test.dart:22 | graph: target not indexed (analyzer evidence is authoritative per §2.1); the mpv_kit_video barrel exports `src/anime4k/shader_store.dart` (mpv_kit_video.dart:13), so `Anime4kShaderStore` (test :147) resolves via the line-21 barrel import | §2.1 row DC-3 (the sole `dart analyze example` finding) | §2.1, checkpoint-approved in the 2026-12-03 user lock | DELETED the single import line — 1-line mechanical removal, no helper orphaned; `dart analyze` on the file clean after |

**Mechanical consequence (in-scope, Rule 1):** DC-1's deletion left `import 'dart:io';` (tar.dart:10) with zero remaining users (`gzip` :79 and `File` :78 were its only users in the file) — removing the unused import is required to keep `dart analyze` clean and is part of the DC-1 deletion, recorded here for evidence completeness. `dart:convert` stays (utf8 at the new :103).

**Late findings:** none — the execution-time re-verification sweeps (repo-wide grep of both symbols, full-file reads of all three targets, `dart analyze` packages/mpv_kit_libs + example/integration_test) surfaced zero additional dead-code candidates. Any dead symbol discovered after this point is a late finding: annotate here, do NOT delete (needs a new checkpoint).

**Protected-surface / barrel zero-touch:** this plan's diff (measured from start HEAD 9321448) touches only `packages/mpv_kit_libs/lib/src/tar.dart`, `tools/check_route_probe.py`, `example/integration_test/anime4k_smoke_test.dart` (+ planning ledgers) — zero files under `packages/mpv_kit_video/src`, `native/`, and zero barrel/export lines in `packages/mpv_kit/lib/mpv_kit.dart` or `packages/mpv_kit_video/lib/mpv_kit_video.dart`. Post-deletion gates: `dart analyze` (mpv_kit_libs: No issues; smoke-test file: No issues), `dart test test/bundle_test.dart` 27/27, `python tools/check_route_probe.py --self-test` cases=16 rc=0.

**Split partial-reachability findings:** none — all three approved candidates were wholly unreachable (no partial-reachability split was needed; §2.1 pre-classified every near-miss as report-only-excluded).

---

*Triage ledger generated by plan 29-01, 2026-12-03. Graph session b0e2daafc3b4450fb594d1fe5186b15a; Dart 3.14.0; HEAD bdb2e18.*
