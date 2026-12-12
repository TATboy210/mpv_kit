---
phase: "32"
slug: "life-c-5-mpv-dispose"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-11"
---

# Phase 32 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `32-RESEARCH.md` § Validation Architecture（2026-12-11）。LIFE-01 的分段数值产出后，Per-Task Map 的目标值行由 planner 写定。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `package:test` 1.32.0（`dart test`，VM，真实 libmpv `mpv v0.42.0`） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（tag：`lifecycle` 默认 skip——RSS soak 单跑；`failure-injection` 正常跑） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/dispose_probe_test.dart`（新探针，预计 < 60 s） |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test` + `dart test test/lifecycle_test.dart -t lifecycle --run-skipped` |
| **Estimated runtime** | quick < 60 s；full suite 约 10 s + lifecycle soak 单跑；探针七场景本机 < 60 s |

Windows 本机真实 libmpv 的环境变量（与 31 相同）：

```bash
export MPV_KIT_LIBMPV_PATH="D:/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/libmpv-2.dll"
export PATH="/d/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib:$PATH"
```

六腿 hosted CI 证据来自 `.github/workflows/native-verify.yml`（workflow_dispatch / push main / PR）；golden 门禁是**本地**门禁（`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）。

---

## Sampling Rate

- **After every task commit:** `cd packages/mpv_kit && dart test test/dispose_probe_test.dart`（或改动文件的直接测试）
- **After every plan wave:** `cd packages/mpv_kit && dart analyze --fatal-infos && dart test` + lifecycle soak（单跑）
- **Phase gate:** 全套件绿 + golden 本机门禁绿 + native-verify **单次派发** attempt=1 全绿（探针 + 实现后的全部证据在同一 run——Plan A：唯一派发；不重跑）后再进 `/gsd:verify-work`
- **Max feedback latency:** < 60 s（quick）；无任何 sleep/retry 掩盖时序（里程碑禁止）

---

## Per-Task Verification Map

> 计划生成后由 planner 按任务回填（Task 列与 Status 列）；下表来自 32-RESEARCH.md § Validation Architecture 的需求→测试映射。

| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| LIFE-01 | 七段探针（P-quit / P-SHUTDOWN / P-残余 / P-同步全拆 / P-async / I-spawn / I-helper）三平台数值落盘 | 真实 libmpv 探针 | `dart test test/dispose_probe_test.dart` | 每场景一行 `C5-PROBE {…}` JSON；`evidence/` 有本机 log + CI 摘录 | 本机 + 六腿 CI | ❌ Wave 0 | green（本机） |
| LIFE-01→02 | 平台线程最长连续阻塞 ≤ 目标值（blockTargetUs=200000us factor=25，RULING T-BLOCK (re-target) 2026-12-12——macOS 数据点 108780µs 越行后重定，最后一条生效；D1=v1+v3 口径 = quit 分发 + SHUTDOWN 后残余 terminate 的最长连续段——v1 族语义是「数值有界」而非结构性移出） | 真实 libmpv 测试（变体实现后） | `dart test test/mpv_test.dart -N "<async dispose>"` + 探针 | 实现内 Stopwatch 输出的阻塞数值 ≤ 200000µs；「dispose 变 Future」不算证据；断言位置 = 32-04 在 mpv_test.dart 的阻塞门用例（`_blockTargetUs=200000`，提交 588e25e；本机复验 c5-block-1 idle 1756µs / busy 36370µs 远低于目标）+ 32-06 单次派发的六腿托管断言（Plan A：唯一派发） | 本机 + 六腿 CI | ❌ Wave 0 | target=200000 factor=25（RULING T-BLOCK (re-target) 2026-12-12） |
| LIFE-03 | 关闭次序保持或逐步重证 | 真实 libmpv 测试 + golden 门禁 | 现有 `mpv_test.dart` / `stream_bridge_test.dart` / `failure_injection_test.dart` 全绿；`bash build/phase24/goldens/run_all.sh` + `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` | 全部 rc=0 / sha256 OK；重排时每步一条新故障测试 | 本机（golden 本地门禁）+ CI 测试腿 | ✅（重排分支 ❌ Wave 0） | ⬜ pending |
| LIFE-04 | 迟到 wakeup / 卡住 demuxer / Dart 流源 / 延迟 hook 四场景不崩溃、不卡死、有界返回 | 故障注入测试 | `dart test test/failure_injection_test.dart` + 新 dispose 期注入 group | 四条新用例断言：不崩（无 unhandled error）、有界（无超时的 await 完成）、报告路径触发 | 本机 + 六腿 CI | ❌ Wave 0（补 dispose 期变体） | ⬜ pending |
| LIFE-05 | 同步契约不变 + 新增异步入口三件套（barrel 导出 + `///` 文档 + CHANGELOG） | 反射冻结测试 + 静态检查 | `dart test test/api_freeze_test.dart`；`grep -c "disposeAsync" packages/mpv_kit/CHANGELOG.md`（≥ 1；入口名随阶段内 D-命名裁定） | api_freeze 绿（既有成员零变化、新成员已登记）；CHANGELOG ≥ 1 处；barrel 导出可见 | 本地 | ✅（api_freeze 现成）+ ❌（新入口 Wave 0） | ⬜ pending |
| LIFE-06 | 「30 s」定性修正落地 CONCERNS/todo/SUMMARY | 文档检查 | `grep -c "mpv_wait_async_requests" .planning/codebase/CONCERNS.md`（修正后 ≥ 1） | CONCERNS #5、todo `2026-12-03-…md`、SUMMARY X7 的表述与 32-RESEARCH §2.3 一致 | 案头 | ❌ Wave 0 | ⬜ pending |

*LIFE-01 达成摘要（green=本机，2026-12-12；三平台对照经 32-06 两次授权派发落地——Plan A）：本机 `run1.log` / `run2-amendment.log` 的 `C5-PROBE`/`C5-FINDING` 数值在案（14/16 细胞测得，逐行可追溯——见 32-DECISIONS.md §B1 数据表；I-helper 两细胞为 F3 记录性发现数据点）。首派发 run 48805988907：Linux ×2 全绿、macos-15 busy 108780µs 越行 90000µs（触发 re-target）；授权后续派发 run 48841230651：**Linux ×2 + macos-15-intel 在 200000µs 目标下全量 PASS**（阻塞门 idle 981/858/1735µs、busy 30579/29764/34850µs——macos-15-intel 为首批 macOS 阻塞数据点），Windows ×2（DLL 漂移 0xc0000135 确定性复现）与 macos-15（infra 取消，WINDOWS #4/#5 签名）零 Dart、INFRA-UNMEASURED；`- RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs`（用户「a」，2026-12-12）落盘 §C——补齐路径 = runners 恢复后的后续派发。*

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit/test/dispose_probe_test.dart` — LIFE-01 七段探针 + `C5-PROBE` 证据行（独立文件：不加 `lifecycle` tag、不加任何定时等待，避免破坏 RSS soak 的独占进程前提）
- [ ] `test/failure_injection_test.dart` 补 dispose 期注入 group — LIFE-03 重证 / LIFE-04
- [ ] `evidence/probe-…/`、`evidence/ci/` — 本机与三平台落盘目录（本地不提交）
- [ ] `api_freeze_test.dart` `_seams` 增补（若实现带新观测口）— LIFE-05
- [ ] CONCERNS/todo/SUMMARY 修正 — LIFE-06
- 无需安装测试框架（现有 `dart test` 覆盖）

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| 六腿 hosted CI 的 `C5-PROBE` 摘录落盘 | LIFE-01/02 | hosted run 只能经 GitHub 读取；与 31 相同的推送/派发闸门纪律 | 推送/触发后 `gh run view <id>` 确认 attempt=1、六 Dart 腿 success；从六腿日志 `command grep -a 'C5-PROBE'` 逐字摘录入 `evidence/ci/`（31-05 同款台账） |

---

## Nyquist 采样要点

- LIFE-01/LIFE-02 的最小信号是**每段一个毫秒/微秒数**（`Stopwatch.elapsedMicroseconds`），JSON 行落盘可 diff；数值只记录不断言（除 LIFE-02 的目标值断言），防止时序噪声变 flaky。
- LIFE-03 的最小信号是次序敏感用例的布尔结果 + golden sha256 的 OK/FAIL。
- LIFE-04 的最小信号是四条注入用例的完成（有界）与无 unhandled error。
- 探针双口径输出（平台线程阻塞 vs Future 完成时间）——验收只认前者。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s（quick）
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
