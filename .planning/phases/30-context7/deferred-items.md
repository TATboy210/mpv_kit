# Deferred Items — Phase 30 (Context7 数据与代码安全性验证)

Out-of-scope pre-existing findings discovered during plan execution (not modified in-plan per scope boundary):

1. **Stale pre-Phase-23 master-era documentation drift in `README.md` (:352-370) and `docs/ARCHITECTURE-diagrams.md` (:296-297)** — classified FP-01 / FP-02 in `30-CONTEXT7-AUDIT.md` §3 (LOCAL-ONLY)
   - **Discovered during:** Plan 30-01 Task 1 (unfiltered full-tree FP sweeps, 2026-12-03 @ `9080bf9`)
   - **Finding:** README's patch-table prose still cites the superseded master snapshot `v0.42.0-228-g35cf53d` era (client API 2.7, deleted vendor-stamp patch 0008 in the table, `MPV_RENDER_PARAM_RENDERER`/`ACTIVE_RENDERER` prose) and the diagrams file still diagrams the master-era param-23 selection ("0.43-dev 起选择走上游") — documentation drift from before the Phase 23 rebase onto the official `v0.42.0` tag (client API 2.6, `MPV_RENDER_PARAM_VULKAN_RENDERER` 0x6d6b0003 contract, 7-patch set).
   - **Impact:** Zero code impact — markdown prose only; the code-scoped IG-01..IG-06 gates and the positive 0.42.0 anchors (30-CONTEXT7-AUDIT.md §2/§4) prove the shipped tree is clean. Presentation-only risk: a reader of README/diagrams could mis-describe the vendored base.
   - **Disposition:** Zero-doc-edit scope in Phase 30 (plan prohibitions: read-only on all tracked paths except the local audit artifact). Follow-up: a future docs pass (e.g. alongside the v0.1.9 release-docs sweep) should re-sync README.md §patches and docs/ARCHITECTURE-diagrams.md to the post-Phase-23 contract. Details: 30-CONTEXT7-AUDIT.md FP-01/FP-02 rows.
