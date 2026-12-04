# Phase 23 Review Dispositions

Source: `23-REVIEW.md` (0 BLOCKER / 2 WARNING / 3 INFO, 27 files, depth=standard, 2026-11-30)

| # | Severity | Finding | Disposition | Notes |
|---|----------|---------|-------------|-------|
| WR-01 | WARNING | UPSTREAM.md:37 将 `MPV_RENDER_PARAM_VULKAN_RENDERER` (0x6d6b0003) define+doc 错记在补丁 0001 名下（实际在 0004） | **fixed (29-03)** | commit `b7f67b4`：0001 行更正归属 0004（numstat 恰为 1 1，其余行 byte-identical）；grep 证据 0x6d6b0003 在 0004-*.patch 存在、0001 不存在（29-TRIAGE §1 WR-01） |
| WR-02 | WARNING | bundle 重钉 v0.1.6-pre + 公共 API 删减 `MpvRenderParamType.renderer` 无 CHANGELOG 条目（三包停在 0.1.7） | **fixed-by-28** | 28-03 (REL-01) 为三包补写 0.1.8 CHANGELOG 条目（29-TRIAGE §1 WR-02；UPSTREAM.md 台账兜底记录仍在） |
| IN-01 | INFO | release.yml `--prerelease` 对所有未来 v* tag 无条件生效；v0.1.6-pre 与 pub 0.1.6 跨命名空间 | **fixed-by-28** | 28-03 以 `gh release edit --prerelease=false` 将 v0.1.8 晋升正式版（实例级晋升为该阶段用户批准方案；release.yml:419 `--prerelease` 触发器仍在 → v0.1.9 发布必须重复晋升步骤，29-TRIAGE §1 IN-01 residual 条款） |
| IN-02 | INFO | workflow 无 timeout-minutes / publish 无 concurrency 组（既有问题） | **fixed** | timeout 半：pre-phase 已存在（native-verify.yml:232,479,493,508 + macos-route.yml:25，PATTERNS-verified）；concurrency 半：29-04 commit `8f3076c` 给 publish job 加 `group: release-publish-${{ github.ref_name }}` + `cancel-in-progress: false`（queue-don't-cancel，仅 job 级，build jobs 保持并行） |
| IN-03 | INFO | options.dart 注释计数 833 ≠ consts 817（gen_options `names.length` 既有口径） | **fixed (29-04)** | commit `4d207d6`：生成器单一口径（body 先行、header 由最终 count 生成），重新生成后 header 817 == 817 static consts（delta 0，diff 仅计数行 numstat 1 1）；29-05 gate-sweep 复验 delta=0 |

Advisory — no blocker; execution flow proceeds to verifier.

**Phase 29 close-out (2026-12-03):** all five rows re-dispositioned above with commit/test evidence; the authoritative graded ledger is `.planning/phases/29-bugcln/29-TRIAGE.md` §1 (user-locked, zero-dangling assertion in its §1 footer).
