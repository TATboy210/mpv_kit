# Phase 35 PERF-05 — Mimosa Final Rescan on the Closeout Tree (sealed deep audit, 2026-12-18)

**Status:** recorded 2026-12-18 — full deep rescan COMPLETED on the closeout tree (attempt 1, no resume needed); 12 static findings, all re-triaged, **finding identities byte-identical to the first round** (zero new, zero disappeared)
**Scope:** Phase 35 SC5 closure —「Mimosa 完整审计已重新运行（v0.1.9 提交前扫描未完成 `scanner_enobufs`），结果如实记录」(ROADMAP SC5)
**Honesty (fixed discipline, see §3):** coverage = partial / 动态派发调用图缺口 — this document records scanner output as-is; it is NOT a claim that the whole repository is secure.

---

## 1. Scan receipt

| Field | Value |
|-------|-------|
| **Scan ID** | `scan-2026-12-18T13-08-18.064Z-af87736e4683` |
| **Seal** | seal sha256:`1b1f478625236c0cbb19cca76bae17fdfdd1d9a591726034eb871de11745babd` |
| Seal artifact digests | manifest `sha256:f2bbd3d7…916f97` · findings `sha256:fa789da9…0a6aa43` · coverage `sha256:880dfb6a…2c9791` |
| **Job** | `scan-job-mxt07by3-1de40ee4f2459acb`, depth=deep, attempt 1 → completed (10.1 s scan window 13:08:08→13:08:18Z; no resume, no cancel) |
| **Tree at scan time (closeout tree)** | HEAD `0f232c68d1f8bd3c9b67439870210fb3948ce8f2`, branch `feat/mpv-master-upgrade` |
| Closeout-tree lineage | 基线树 `09fe4f6e`（35-01 基线头注）→ L3 注解 `4f6b270`（35-02 Task 1，`thumbnail_models.dart` 1 file +11/−0）→ **零删除**（35-02 Task 2，locked list EMPTY，35-TRIAGE §3.0）→ 35-03 零改动收口 → HEAD `0f232c6`。Product-face diff proofs: `git diff --name-only 4f6b270..HEAD -- packages example/lib native build .github tools` = **empty**; `git diff --name-only 09fe4f6e..HEAD -- <same paths>` = exactly `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart`. Rescan is therefore ON the final tree — the deferred-items :95 「除非产品面再变」 trigger fired (35-02 annotation + deletion-execution move) and is now closed after ALL of it. |
| Tool | mimosa `0.1.0`（MCP stdio server, `MIMOSA_ENGINE=native`），evidenceBoundary = `static_only_no_runtime_execution`, verdictEffect = `none` |
| Coverage (this round) | completeness = **partial**, runStatus = `inconclusive`; source: 605 files selected / 605 parsed / 0 truncated / 0 read/parse failures; phases: threatModel **partial** (entryPoints/principals/authzSurfaces observed 0 — 动态派发调用图缺口), findingDiscovery **partial** (12 findings, 0 business-logic candidates), validation completed, pathAnalysis completed (91 functions / 62 call edges / 0 traces), reporting completed; dependencySummary = `not_applicable` (0 ecosystem packages in scan scope) |
| Artifacts (local, NOT committed) | `~/.mimosa/security-scans/project-019a85669086c9c40c8c3f00/scan-2026-12-18T13-08-18.064Z-af87736e4683/`（scan-manifest/findings/coverage/seal/report.md）— `.mimosa/` 本机态不提交；tracked 记录面只有本文档 |
| First-round reference | scan-2026-12-18T06-34-02.830Z-`dcc6866bfa7d`, seal `sha256:6a3eb3436313a6d4079c59e78726281bdcb3fa66d9184d54d05deb51f7e64e68` — 12 findings, 11 vendored + 1 dev-CLI advisory（34 期 deferred-items Mimosa 节 :84-95，逐字对照基线） |
| `scanner_enobufs` history | v0.1.9 提交前该失败系列已不再复现——历史在首轮分诊（deferred-items :86 逐字「此前 scanner_enobufs 系列不再复现」）；本文档只记本轮（本轮 attempt 1 一次完成，零 ENOBUFS、零 resume）。 |

## 2. Per-finding triage (12/12) — MIM-vendored shape + dev-CLI advisory shape

**Round-over-round delta first（差值逐条说明）:** **zero new findings, zero disappeared findings.** All 12 finding identities (`finding:…` ids) + locations + titles are byte-identical to the first round (mechanical compare of the two sealed `findings.json` artifacts: equality = true). Explanation faces this plan moved: 35-02 deleted nothing (locked list EMPTY) and added 11 annotation lines to `thumbnail_models.dart` (comment-grade `@visibleForTesting` metadata — not on any finding's file); 35-03 changed zero product files. The closeout tree differs from the first-round tree (v0.1.9 提交前, pre-35) only in `.planning/` docs + that one annotation file — neither is in any scanned finding's surface, consistent with the identical result set. **处置继承首轮逐字，不因重扫改变。**

**产品面（packages/ example/）零 finding——两轮一致。** All 12 sit outside the plugin API surface:

| # | Finding | Location | Disposition |
|---|---------|----------|-------------|
| 1 | 代码注入 | `native/mpv/player/javascript/defaults.js:382` | wontfix-excluded（MIM-vendored）— vendored mpv 上游树 = protected surface（BUGCLN-01 / 29-TRIAGE :41 逐字形态）；mpv 自带 JS 脚本功能的设计面；插件 API 从不把不可信输入送进这些面（P34 安全线已核 T-34-02/05/06）；开发期、不出货。 |
| 2 | 命令注入 | `native/mpv/player/javascript/defaults.js:559` | 同行 1（vendored upstream, JS-scripting design face, plugin API never feeds untrusted input there）。 |
| 3 | 命令注入 | `native/mpv/player/javascript/defaults.js:858` | 同行 1（vendored upstream, JS-scripting design face）。 |
| 4 | 路径穿越（process 1 跳） | `native/mpv/TOOLS/dylib_unhell.py:306` | wontfix-excluded（MIM-vendored）— 上游构建/打包脚本，开发期、不出货；保护面不触碰。 |
| 5 | 路径穿越 | `native/mpv/TOOLS/dylib_unhell.py:260` | 同行 4。 |
| 6 | 路径穿越 | `native/mpv/TOOLS/docutils-wrapper.py:33` | 同行 4（上游文档工具链脚本）。 |
| 7 | 路径穿越 | `native/mpv/TOOLS/file2string.py:44` | 同行 4（上游构建期资源内嵌脚本）。 |
| 8 | 路径穿越 | `native/mpv/TOOLS/gen-interface-changes.py:83` | 同行 4（上游接口文档生成脚本）。 |
| 9 | 路径穿越 | `native/mpv/TOOLS/gen-mpv-desktop.py:47` | 同行 4（上游 desktop 文件生成脚本）。 |
| 10 | 路径穿越 | `native/mpv/TOOLS/matroska.py:504` | 同行 4（上游格式工具脚本）。 |
| 11 | 路径穿越 | `native/mpv/TOOLS/matroska.py:506` | 同行 4。 |
| 12 | main 经 2 跳到达 path-traversal | `tools/check_route_probe.py:494` | **advisory，人工确认（维持原样）** — 本仓 dev CLI（开发期日志读取，`main→load_logs→read_contained`，argv 路径）。「不可信数据=命令行参数」即操作者自己的输入——CWE-22 扫描器对 dev CLI 的经典误报类（34 期同文件 :494→:431 系分诊先例，29-TRIAGE MIM-431 行 fix 后残评）；确认 = 用途即读操作者给的路径，无出货面；不加 goto 防护（维持工具用途原样）。35 期零触碰该文件。 |

Triage shapes cited verbatim from: 29-TRIAGE :41（MIM-vendored「vendored 上游树 = protected surface…剔除并注明理由」）、29-TRIAGE :19 + 34 期 check_route_probe.py:494 分诊（dev-CLI 误报形状）、首轮 deferred-items :88-94（本轮逐条继承的排除论证与 P34 安全线引用 T-34-02/05/06）。

## 3. Honesty note（31-SECURITY:54 逐字形态）

**Scope note (honesty):** this record covers the Mimosa deep scan of the closeout tree at HEAD `0f232c6` as sealed above. It is **NOT a claim that the whole repository is secure** — the scanner's own coverage is `partial` (runStatus `inconclusive`): the threat-model phase observed zero entry points / principals / authorization surfaces (动态派发调用图缺口，照首轮 deferred-items :88 纪律逐字记录), so absence of findings in un-traced paths is reported as *unknown coverage*, not safety. Findings are recorded as-is and dispositioned per the vendored/dev-CLI shapes above; nothing here asserts a project-wide security verdict, and the P36 handover (§4) authorizes *reference to this triage*, not a blanket "项目已安全" claim.

## 4. Forward reference (P36)（deferred-items :95 句式）

**产品面（packages/ example/）零 finding——重扫确认。P36 期引用本分诊即可，无需重扫（除非产品面再变）。** 若 Phase 36 发布链之前产品面发生任何变化，本次重扫作废，需在最终树上再次重扫（threat T-35-11 同款约束）。
