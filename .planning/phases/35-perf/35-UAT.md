---
status: complete
phase: 35-perf
source: [35-VERIFICATION.md]
started: 2026-12-18T11:20:00Z
updated: 2026-12-18T11:20:00Z
---

## Current Test

[testing complete]

## Tests

### 1. 台账逐条锁定（删除授权面）——用户已裁定
expected: §1 十五行处置 + §2 空删除表经用户逐字锁定（「照单锁定（推荐）」），LOCKED 入档 35-TRIAGE
result: pass
note: "User ruling 2026-12-18 AskUserQuestion 逐字；LOCKED 节 + 晚发现纪律在案"

### 2. 250 MB 硬门读法——用户已裁定 SI（严格）
expected: 峰值对 SI 线（238.42 MiB）判定并如实入档（FAIL = 停下汇报已履行，未调参未重跑）
result: pass
note: "User ruling 2026-12-18 逐字「SI 读法（严格）」→ FAIL 入档 BASELINE Gate 判定节；35-03 归因 + §9 工具链注释为后续事实链"

### 3. hosted 三平台腿（注解后树）——验证分层 pending(push-gate) 的诚实纪律
expected: 分支已推送（0481bb7 起），hosted run 触发面 = main/PR/dispatch；单次 workflow_dispatch 派发 = P35 hosted 腿的数据点采集（attempt 1 判定）
result: pass
note: "Nyquist/security/review 三门均如实记录注解后树 hosted 零运行；派发在 phase complete 后执行（数据点入 P36 账），verdict pending 为诚实登记非缺口"

## Summary

total: 3
passed: 3
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps
