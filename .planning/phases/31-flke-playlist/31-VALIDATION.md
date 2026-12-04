---
phase: "31"
slug: "flke-playlist"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-04"
---

# Phase 31 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `31-RESEARCH.md` § Validation Architecture（2026-12-04）。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `package:test` 1.32.0（`dart test`，VM，真实 libmpv `mpv v0.42.0`） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（仅 tag：`lifecycle` 默认 skip） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/playlist_test.dart` |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test` |
| **Estimated runtime** | quick 约 16 s（本机实测 15.8 s）；full suite 待 Wave 0 实测后回填 |

Windows 本机跑真实 libmpv 测试的环境变量（与 `31-RESEARCH.md` §5.2 一致；本机探针与现有文件运行均用此设置）：

```bash
export MPV_KIT_LIBMPV_PATH="D:/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/libmpv-2.dll"
export PATH="/d/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib:$PATH"
```

六目标证据来自 `.github/workflows/native-verify.yml`（触发：push 到 `main`、`pull_request`、`workflow_dispatch`）。它的六条腿都跑完整的 `packages/mpv_kit` 测试且没有 retry；`release.yml` 的六个目标属于 Phase 36 的发布链，不在本阶段取证。

---

## Sampling Rate

- **After every task commit:** `cd packages/mpv_kit && dart test test/playlist_test.dart`
- **After every plan wave:** `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`
- **Before `/gsd:verify-work`:** 全套件绿，且 `native-verify` 一次全绿（`attempt` 为 1）
- **Max feedback latency:** 16 s（quick）；CI 以 workflow 实际时长为准

**采样纪律（里程碑硬约束）：** 任何采样失败都如实记录，不得用 `retry`、`Future.delayed`、轮询或「重跑到绿」来取得通过信号。

---

## Per-Task Verification Map

> 计划尚未生成，先按需求逐行登记；planner 把任务 ID 对应到这些行，executor 在任务完成时把 Status 翻为 ✅。

| Req | Behavior | Threat Ref | Secure Behavior | Test Type | Automated Command | Environment | File Exists | Status |
|-----|----------|------------|-----------------|-----------|-------------------|-------------|-------------|--------|
| FLKE-01 | 「dispatch queue is FIFO」注释消失，改引 `misc/dispatch.c` | — | N/A | 静态检查 | `! grep -q "dispatch queue is FIFO" packages/mpv_kit/test/playlist_test.dart && grep -q "misc/dispatch.c" packages/mpv_kit/test/playlist_test.dart` | 本地 | ✅ | ⬜ pending |
| FLKE-01 | T1-sync：同步突发后 Dart 缓存落后，`removeById` 用实时快照 | — | N/A | 真实 libmpv 测试 | `cd packages/mpv_kit && dart test test/playlist_test.dart -N "<T1-sync 用例名>"` | 本地 + 六目标 CI | ❌ W0（改写现有用例） | ⬜ pending |
| FLKE-01 | T1-barrier：`await Future.wait(burst)` 后同步读为 `[b, d, a, c]`，`removeById` 为 true；不断言缓存 | — | N/A | 真实 libmpv 测试 | 同文件（同 group） | 本地 + 六目标 CI | ❌ W0 | ⬜ pending |
| FLKE-02 | P1：occupier 强制「同步读先于突发」，K = 20 全部读到长度 1，并输出 `FLKE-PROBE` 证据行 | — | N/A | 真实 libmpv 测试 | 同文件（FLKE 探针 group） | 本机；证据取自 `native-verify` 的 `macos-15` / `macos-15-intel` job 日志 | ❌ W0 | ⬜ pending |
| FLKE-03 | 检索记录与逐条对照 | — | N/A | 文档检查 | `ls .planning/phases/31-flke-playlist/evidence/sweep-2026-12-04/` | 案头 | ✅（`search-hits.json`、`opened-items.json`） | ⬜ pending |
| FLKE-04 | H2：调用方未 await 的写入不致删错（取决于决策 D3） | — | N/A | 真实 libmpv 测试 + API 冻结基线 | `cd packages/mpv_kit && dart test test/playlist_test.dart -N "<T4 用例名>"` 与 `cd packages/mpv_kit && dart test test/api_freeze_test.dart` | 本地 + 六目标 CI | ❌ W0 | ⬜ pending |
| FLKE-05 | 本机连续 ≥ 100 次零失败（整个 `playlist_test.dart`） | — | N/A | 脚本循环 | `31-RESEARCH.md` §5.2 的循环 | 本机 Windows 真实 libmpv | ❌ W0（`evidence/local-100/`） | ⬜ pending |
| FLKE-05 | 六目标 CI 一次全绿、无重跑 | — | N/A | CI | `gh run view <id> --json attempt,conclusion,jobs` | hosted CI | ✅（现有 workflow） | ⬜ pending |

**可观测的通过信号：**

- T1-sync：断言缓存长度 1、`removed` 为 true、实时列表 `[b, d, c]`。
- T1-barrier：屏障后实时读 `[b, d, a, c]`、`removed` 为 true、实时列表 `[b, d, c]`；不断言缓存。
- P1：20 轮全部读到长度 1；日志出现 `FLKE-PROBE {"forced":{"pre":20,"total":20}…}`。
- T4（若做 H2）：occupier + 突发 + `removeById` 返回 true、实时列表 `[b, d, c]`、无 collateral、返回后缓存等于实时列表；`api_freeze_test.dart` 绿。
- 本机 100 次：`evidence/local-100/` 里 100 行 `exit=0`。
- CI：`attempt` 为 1 且全部 job `success`。

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit/test/playlist_test.dart` — 改写原用例（T1-sync），新增 T1-barrier 与 FLKE 探针 group（P1、T4）
- [ ] `.planning/phases/31-flke-playlist/evidence/local-100/`、`evidence/ci/` — 本机循环与 CI 摘录的落盘目录
- 无需安装测试框架（现有 `dart test` 覆盖）

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| macOS 腿证据摘录落盘 | FLKE-02 | hosted CI 的 job 日志只能经 GitHub 读取并复制到阶段证据目录；`native-verify` 需要 `main` 上的 push、PR 或 `workflow_dispatch` 才会运行 | 推送 / 触发后用 `gh run view <id> --json attempt,conclusion,jobs` 确认 attempt 为 1；从 `macos-15` 与 `macos-15-intel` 两个 job 日志中摘出含 `FLKE-PROBE` 的行（连同 run id、job id、attempt），存入 `.planning/phases/31-flke-playlist/evidence/ci/` |
| 本机 100 次循环 | FLKE-05 | 约 27 分钟的进程级循环，不适合放进单个任务的 `<automated>` 采样 | 按 `31-RESEARCH.md` §5.2 的循环执行，逐行结果追加到 `evidence/local-100/`；只能在修复落地之后采集 |

---

## Nyquist 采样要点

- FLKE-01 / FLKE-02 的最小信号是一个整数：同步读到的列表长度（1 = 突发前，4 = 突发后）。
- FLKE-04 的最小信号是 `removeById` 的布尔返回值加上三个 basename。
- FLKE-05 的最小信号是退出码；进程级 100 次的检出力有限（修复前该用例本机失败率约 5%，100 次全过的概率约 0.4%），真正的检出力来自用例内部的 20 轮强制交错。
- 诊断输出（自然分布、耗时）只写日志，不进入任何断言，避免把时序噪声变成 flaky。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 16s（quick）
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
