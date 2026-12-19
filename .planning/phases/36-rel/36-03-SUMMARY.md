---
phase: 36-rel
plan: 03
subsystem: release chain execution (tag → Release → pin → pub.dev)
tags: [release, v0.1.10, tag, github-release, bundle-pin, pub-dev, checkpoint, one-way]
requires:
  - "36-02 GATE verdict (RED-user-override per user 「方案 a」; re-verification double-SUCCESS 50358906072/50358914686)"
  - "36-01 (REL-03 publish-face edit + 0.1.10 bump set — the release face this chain verifies)"
  - "36-SI-SAMPLE.md + 35-BASELINE §9/§9.1 (SI disposition + citation correction)"
  - "tools/pin_bundles.dart + SECURITY.md SC-3 (chain B faces)"
provides:
  - "Chain A: annotated tag v0.1.10 @ candidate HEAD 4cae09e → tag run 50407706610 **7/7 jobs success incl. publish=success first real execution** (REL-03 edit verified on its release face) → **Release v0.1.10: stable + Latest + 8 assets + SHA256SUMS ↔ API digest 7/7 bit-for-bit** + body Stable-release posture (prerelease wording absent)"
  - "Chain B: pin tool rewrite `pinned 6 bundles of v0.1.10` (bundles.dart from published SHA256SUMS, zero hand-edit) + prose synced (old literals 2→0) + four-piece green (PINS OK / bundle_test 27/27 / analyzer 0 / diff pin-block+comments only) + SECURITY.md SC-3 row fully refreshed (v0.1.10 + Actual column today's PINS OK output; v0.1.8 literals 1→0) + **PIN-PUSHED-BEFORE-PUB: c34cdfe @2026-12-19T00:10:24Z** + 12-item pre-pub checklist ALL GREEN (incl. reverse-check 3×0.1.9) + **pub.dev ×3 published in dependency order (mpv_kit 317KB → mpv_kit_libs 16KB → mpv_kit_video 720KB)** + live API 3×0.1.10 with published-timestamp order matching dependencies"
  - "§5 stop-report record: 无——链一次走完，零停下汇报"
affects:
  - "Milestone v0.1.10 COMPLETE (all six phases closed once 36-03 lands)"
  - "Simple Player downstream: mpv_kit_video ^0.1.10 available on pub.dev"
tech-stack:
  added: []
  patterns:
    - "checkpoint answer verbatim in GATE.md (「go，继续推进任务」) → chain executes per plan verbatim"
    - "SHA256SUMS ↔ API digest row-by-row comparison as the release-face integrity proof"
    - "pub 12-item checklist with the reverse-check (3×0.1.9 proves unpublished) guarding against double-publish misjudgment"
key-files:
  created:
    - .planning/phases/36-rel/36-03-SUMMARY.md
  modified:
    - packages/mpv_kit_libs/lib/src/bundles.dart
    - SECURITY.md
    - .planning/phases/36-rel/36-GATE.md
    - .planning/phases/36-rel/36-VALIDATION.md
decisions:
  - "Chain executed after user go 「go，继续推进任务」 (checkpoint answer verbatim 2026-12-19)"
  - "SC-3 Actual column refreshed to today's PINS OK output (plan step 4 — the stale receipt was inside the authorized SC-3 row)"
  - "prose edits confined to comments (:13-17 block + :25-26 parenthetical); generated data blocks zero hand-edit (S2)"
metrics:
  duration: ~35min
  completed: 2026-12-19
  tasks: 3
  files: 4
status: complete
actuals:
  tokens: 2000
  tasks: 3
  commits: 6
plan_head_before: 90be39b
plan_head_after: FILLED-AT-COMMIT
requirements-completed: [REL-04, REL-05]
coverage:
  - id: C1
    description: "Checkpoint go ruling recorded verbatim"
    requirement: "REL-04"
    verification:
      - kind: human-decision
        ref: "36-GATE.md Checkpoint answer — 「go，继续推进任务」 verbatim 2026-12-19"
        status: pass
    human_judgment: true
    rationale: "irreversible-chain authorization is the user's own decision (answered directly)"
  - id: C2
    description: "Chain A: tag → 7/7 → Release stable+Latest+8 assets+7/7 digest"
    requirement: "REL-04"
    verification:
      - kind: automated
        ref: "tag run 50407706610 7/7 + gh release view + SHA256SUMS/API row-by-row"
        status: pass
    human_judgment: false
  - id: C3
    description: "Chain B: pin four-piece + SC-3 + pin-push receipt + 12-item + pub ×3 + live 3×0.1.10"
    requirement: "REL-04, REL-05"
    verification:
      - kind: automated
        ref: "PINS OK / bundle_test 27/27 / analyzer 0 / PIN-PUSHED-BEFORE-PUB c34cdfe / 12-item all green / pub uploads ×3 / live API 3×0.1.10 timestamp-ordered"
        status: pass
    human_judgment: false
---

# Phase 36 Plan 03: 发布链执行 Summary

**One-liner:** 用户 go（「go，继续推进任务」逐字入档）→ 链 A 一次走完：annotated tag `v0.1.10` @ `4cae09e` → tag run `50407706610` **7/7 jobs success**（publish 首次真实执行 = REL-03 发布面验证兑现）→ **Release v0.1.10 stable + Latest + 8 资产 + SHA256SUMS ↔ digest 7/7 bit-for-bit**；链 B：pin 工具重写 `pinned 6 bundles`（prose 同步旧字面 2→0）+ 四件套绿（PINS OK / bundle_test 27/27 / analyzer 0）+ SC-3 行全刷新（v0.1.8 字面 1→0）+ **PIN-PUSHED-BEFORE-PUB c34cdfe @00:10:24Z** + 12 项门前全绿（反向核对 3×0.1.9）→ **pub.dev 三包 0.1.10 依赖顺序发布**（317KB/16KB/720KB）+ live API 3×0.1.10 时间戳顺序一致——§5 零停下汇报，链一次走完。

## Performance

- **Duration:** ~35 min（三任务连续；hosted tag run 约 1h 在其中）
- **Tasks:** 3/3
- **Files:** 4（bundles.dart + SECURITY.md + GATE.md + VALIDATION）

## Task Commits

1. **Task 1 检查点** — 用户 go 逐字入档 36-GATE.md Checkpoint 节（`4cae09e` 推送内）
2. **Task 2 链 A** — tag `v0.1.10` → run `50407706610` 7/7 → Release 四件验证 → §3 收据
3. **Task 3 链 B** — pin 重写 + prose 同步 + SC-3 + PIN-PUSHED-BEFORE-PUB（c34cdfe）+ 12 项 + pub ×3 + live 验证 → §4 收据
4. **收尾** — SUMMARY + VALIDATION 回填（本提交）

## Verification

| 项 | 结果 |
|---|---|
| Task 2 verify | tag 类型=tag ✓；isPrerelease=false + Latest 标记（releases/latest API → v0.1.10）✓；资产 8 ✓；SHA256SUMS/digest 7/7 bit-for-bit ✓；RELEASE VERIFIED 恰一 ✓ |
| Task 3 verify | PINS OK tag=v0.1.10 targets=6 ✓；bundle_test 全绿 ✓；analyzer 0 ✓；bundles.dart/SECURITY.md v0.1.8 字面清零 ✓；PIN-PUSHED-BEFORE-PUB 恰一 ✓；PUB PUBLISHED 恰一 ✓；live API 3 × 0.1.10 ✓ |

## Deviations

1. **[Rule 3 记录] SC-3 Actual 列的旧收据（v0.1.8 PINS OK 串）在步 4 的行内授权面内刷新**——非行外触碰；更新后 SECURITY.md v0.1.8 字面 0。
2. **[过程] 编排器一次 digest 存储截断失误**（50 字符切片导致 47 位 hex 入档 → stale 循环）——当场以完整重算值修正（a0f3845b），P35 谓词恢复全绿后才继续；无下游影响。

## User Setup Required

无。

## Next Phase Readiness

**v0.1.10 里程碑发布链完成。** Phase 36 收口（SUMMARY/VALIDATION/STATE）+ 里程碑收官由编排器提交收尾。

---
*Phase: 36-rel*
*Completed: 2026-12-19*
