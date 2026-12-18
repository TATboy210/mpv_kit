---
status: complete
phase: 34-thmb
source: [34-VERIFICATION.md]
started: 2026-12-18T06:45:00Z
updated: 2026-12-18T06:45:00Z
---

## Current Test

[testing complete]

## Tests

### 1. hosted CI 维度（THMB-09 三平台 CI 腿 / hosted integration shard）是否可按记录收口
expected: WINDOWS #15 关闭（run 50104281282 attempt=1 windows 双腿首次全绿）；linux apt 403 = 外部 Microsoft CDN 瞬态（社区防护已加：三 workflow 移除镜像预置 packages.microsoft.com 源）；macos-15-intel = Homebrew x86_64 Tier 3 结构性弃用（record-only）；macos-15 path-3 测试翻转已修（Duration.zero）；缓解验证 = 新授权周期 50240731125（在飞，attempt 1 判定不重跑）；integration shard 待 linux 绿派发，属后续周期
result: pass
note: "User ruling 2026-12-18 逐字「解决当前问题清单里的问题，看看社区里有没有人反馈相关问题，看看社区有没有提出解决问题的方法」→ 34-DECISIONS §C (a)/(c)；社区出处：actions/runner-images #5656 家族、docs.brew.sh/Support-Tiers（x86_64 Tier 3）"

### 2. THMB-09 example 用户亲验（人工面）是否可按计划接受的仪器化核验收口
expected: 代理仪器化核验两轮五行全过（run4/run5：16/16 出图、typed 失败行显因不崩、进度 16/16、配对 liveness 零停滞零丢帧、teardown 干净）+ verifier 第一手 real-plugin integration（renderErrors:0, deviceLost:0）；用户亲验保留为非阻塞个人项（步骤在 34-07-SUMMARY）
result: pass
note: "User ruling 2026-12-18 (a)：批准按晨报建议清单收口，亲验列非阻塞"

### 3. S13 parity 机器面（Windows Shell 视频提取器 0x8004B200）是否按「记录不门禁」收口
expected: 0x8004B200 定性为官方 WTS_E_FAILEDEXTRACTION（Shell item 不可提取——下游弃用 Shell 通路的同一失败类，Microsoft Learn GetImage 文档）；引擎直接解码不受影响；图像 sanity 片六字段双侧全过
result: pass
note: "User ruling 2026-12-18 (b)；deferred-items.md S13 节；VALIDATION Manual-Only 行已更新"

## Summary

total: 3
passed: 3
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps
