---
phase: infra-ci-2026-12
plan: 01
subsystem: ci-infra
tags: [ci, github-actions, native-verify, gap-h2, dll-staging, push-gate]
requires: [WINDOWS #12/#14, 33-REVIEW MD-01, 33-DECISIONS GAP-H2/RULING HOSTED-LEGS/RULING INFRA]
provides:
  - "三缺陷修复提交 1c9df4d（linux stale_handle 腿修复 + windows 原生套件 DLL staging + macos integration shard 恢复记录不门禁）"
  - "托管 run 48995073537 的诚实台账（evidence/ci/ci-runs.txt 本地）与第五个 0xc0000135 数据点（WINDOWS #15）"
  - "staging 机制无效判定的证据链（闭包 diff + PATH 接通证明）与下一探针选项"
affects: [".github/workflows/native-verify.yml", ".planning/WINDOWS.md", "REQUIREMENTS LIFE-07/08/09 注记（未动，仍 INFRA-UNMEASURED）"]
tech-stack:
  added: []
  patterns: ["matrix-entry continue-on-error（shard 记录不门禁机制）", "ntldd -R 闭包 staging（已验证机械生效、对本失败类无效）"]
key-files:
  created:
    - .planning/phases/infra-ci-2026-12/PLAN.md
    - .planning/phases/infra-ci-2026-12/DECISIONS.md
    - .planning/phases/infra-ci-2026-12/SUMMARY.md
    - .planning/phases/infra-ci-2026-12/evidence/ci/ci-runs.txt
  modified:
    - .github/workflows/native-verify.yml
    - .planning/WINDOWS.md
    - .planning/STATE.md
decisions:
  - "RULING PUSH: approved @1c9df4dc…（用户原话「approved 1c9df4d（推荐）」，date=2026-12-13）"
  - "GAP-H2 shard 恢复为 matrix-entry continue-on-error、needs 保持解耦——3d127e5 的 skip-gate 防线保留、EXP=6 口径不变"
  - "verdict failure 后零 rerun、零 workflow 追改——修复无效判定与下一探针呈报用户（33-07 §B 触发纪律同源）"
metrics:
  duration: "2026-12-12T15:49Z → 2026-12-13T02:20Z 约 10.5h（含 ~2h 托管 run 窗口）"
  completed: 2026-12-13
  tasks: 3
  commits: 4
  plan_head_before: 9945ecd8aca18c0a18f65b6a203a6d51662d0fd1
  plan_head_after: cec27dc3e18fa40f4309827f9e4294bec27d0962
status: complete
---

# Phase infra-ci-2026-12 Plan 01: 授权跨阶段 CI-gates 迷你周期 Summary

**一句话：** 三个登记 `.github` 缺陷一次修复（MD-01 linux 腿、WINDOWS #14 DLL staging、GAP-H2 macos shard 恢复记录不门禁）并经批准尖端 `1c9df4d` 快进推送 + 单次派发 run 48995073537——**verdict failure**：windows 0xc0000135 签名在 staging 机械生效的前提下逐字节复发（缺失 DLL 在 ntldd 可解析闭包之外，#12 机制对本失败类无效），integration 两腿连续第三次未跑；零 rerun，修复无效判定与下一探针呈报用户。

## Per-Task 执行

| Task | 内容 | 结果 | 提交 |
|---|---|---|---|
| 1 | 三缺陷修复（恰一文件 +34/−9，三处具名区域） | 七项断言全绿 | `1c9df4d` |
| 2 | 新尖端本地闸门重走 + § 推送闸门小节落盘（未提交）+ STATE 注记 | 具名门禁全绿（dispose_probe 按在档机器态记账）；§ 落盘 | （无提交——按 § 纪律） |
| 3 | 阻塞式检查点 → 用户裁定 → 裁定行落盘提交 `fe8b0c0` → 快进推送 → 单次派发 → 诚实收口 | run 48995073537 failure；台账 + WINDOWS #15 + 本 SUMMARY | `53d808e`/`1c9df4d`/`fe8b0c0`/closeout |

## 派发结果（run 48995073537，attempt=1，conclusion=failure）

| 腿 | 结论 | 证据 |
|---|---|---|
| linux build+Dart ×2 | success（门禁） | lease-entry-1 ×8（2 腿 × 4 scenario，os=linux） |
| windows build ×2 | **failure**（门禁） | render_vk smoke 步 0xc0000135 8/21 套件同签名；staging 114 DLL 已入 PATH；Dart 未达 |
| macos-15 build+Dart | success（记录不门禁） | 4 lease + 2 X9 行 os=macos |
| macos-15-intel | failure（记录不门禁） | brew link，同 infra 类（#11/#14 同源） |
| integration-test linux/windows | **skipped**（门禁未跑） | needs windows build success——LIFE-08/09 hosted 行第三次未取 |
| integration-test macos shard | skipped（恢复机制未被行使） | job 整体未启动，continue-on-error 机制无机会触发 |

**门禁判定：EXP=6 未满足**（linux ×2 + windows 红 ×2 + integration skip ×2）。

## Deviations from Plan

1. **[Rule 1-类/断言修正] 计划 Task 1 断言 3「文件级 cd 计数不变」表述有误**：13→12 才是修复的正确结果（被移除的行就是重复行本身）；有效不变式（integration 步内恰 1 个 cd）已验证。代码零偏差。
2. **[Rule 3-类/断言重划] 计划 Task 2 api_freeze「git diff 7fcc4ed 零 diff」按 33-07 基线措辞过时**：player.dart 携带授权 MD-02 修复（243869e）的 delta——重划为「api_freeze_test.dart 零 diff（末次触碰 32-04）+ player.dart delta 全归属 243869e」并验证通过。
3. **[在档机器态] dart test 全套件 dispose_probe 11 行 < 12**：deferred-items 2026-12-12 在档签名如实复现，具名门禁协议收口（lease +9 / api_freeze +1 / flutter +92 / 双 analyze / golden 15-15）。
4. **[修复无效——非执行偏差，是假设证伪] WINDOWS #14 staging 修复托管验证失败**：机制机械生效（114 DLL、PATH 接通）但签名不变——缺失 DLL 在 ntldd 可解析闭包之外（未解析导入被 grep 过滤静默丢弃）。计划「预期修复生效」的假设被托管 run 证伪；诚实入账 WINDOWS #15 + 下一探针选项呈报。
5. **[工具侧] WINDOWS.md 渲染表与 JSON 块失配（8 行 vs 14 条目，此前周期遗留）**：按工具错误信息的 sanctioned 路径以 lib 自身 renderer 重建（JSON 直编 + renderLedger 渲染），15 条目全量入表；未手编渲染行。

## Routes to User（裁定项）

1. **windows 0xc0000135 下一动作**：诊断派发（workflow 加 import 表 dump 步命名缺失 DLL——含 delay-import 目录）/ 替代修复方案 / 接受 windows 原生腿长期 pending——受保护面，绝不自执行。
2. **LIFE-07/08/09 hosted 证据**：INFRA-UNMEASURED 注记保持；attainment 维持 33 的 RULING LIFE-ATTAIN: a（现有腿收口）或重开——用户裁定。
3. **macos-15-intel brew flake**：GAP-H2 既有命名限制延续，无新动作提案。

## Known Stubs

None — 代码/文档无 stub；三个未验证面（windows 原生签名修复、linux stale_handle 首跑、macos shard 机制）均为已登记的待托管验证项（WINDOWS #15），非代码 stub。

## Self-Check: PASSED

- 提交在案：`53d808e`/`1c9df4d`/`fe8b0c0`（均已推送至 origin/be649bd..fe8b0c0）+ closeout docs 提交（本地）
- run 48995073537 attempt=1 conclusion=failure（gh run view 对账，结论只读一次）
- 台账 ci-runs.txt 本地未跟踪（项目约定）；WINDOWS #15、DECISIONS 派发结果块、STATE 注记在案
