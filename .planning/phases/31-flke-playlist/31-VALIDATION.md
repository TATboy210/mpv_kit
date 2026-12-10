---
phase: "31"
slug: "flke-playlist"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: validated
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
| **Config file** | `packages/mpv_kit/dart_test.yaml`（仅 tag：`lifecycle` 默认 skip；没有改 package:test 默认的每用例 30 s 超时） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/playlist_test.dart` |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test` |
| **Estimated runtime** | quick 约 16 s（本机实测 15.8 s；热跑为 25 passed 约 2–3 s）；full suite 约 10 s（规划验证在 HEAD 67a4b48 的真实 libmpv 上实测 `00:10 +231 ~2: All tests passed!`）；本机 100 次循环约 5–30 分钟（31-04 Task 1，后台自动命令，见 Sampling Rate） |

Windows 本机跑真实 libmpv 测试的环境变量（与 `31-RESEARCH.md` §5.2 一致；本机探针与现有文件运行均用此设置）：

```bash
export MPV_KIT_LIBMPV_PATH="D:/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib/libmpv-2.dll"
export PATH="/d/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.9/windows-x64/lib:$PATH"
```

六目标证据来自 `.github/workflows/native-verify.yml`（触发：push 到 `main`、`pull_request`、`workflow_dispatch`）。它的六条腿都跑完整的 `packages/mpv_kit` 测试且没有 retry；`release.yml` 的六个目标属于 Phase 36 的发布链，不在本阶段取证。这一范围取舍对应 31-RESEARCH.md 的 Open Question 3，由 31-01 闸门 A 的范围裁定 S1 交用户确认。（2026-12-10 审计注记：该 workflow 的 `integration-test` job 的 macOS shard 暂时解耦——`native-verify.yml:233-240` 的 GAP-H2 注释；这不影响六条 Dart 测试腿，也不影响 FLKE-02 证据计划——证据读自 `macos` job 日志。）

---

## Sampling Rate

- **After every task commit:** `cd packages/mpv_kit && dart test test/playlist_test.dart`
- **After every plan wave:** `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`
- **Before `/gsd:verify-work`:** 全套件绿，且 `native-verify` 一次全绿（`attempt` 为 1）
- **31-04 Task 1 的本机 100 次循环:** 循环命令写在任务动作的第二步，不在 `<verify>` 里——验证阶段只执行两条 `<automated>` 命令（全套件门与台账计数门），循环因此只跑一遍；它整条作为后台命令运行（约 5–30 分钟，取决于冷热），不列为手工步骤，遇到第一个非零退出就立即停止并以非零状态结束（打印 `FAILED run=<n> exit=<code>`），对已完成或已有失败行的台账拒绝重复采集（`already-collected` / `REFUSED`），所以失败延迟不超过一次运行；台账计数门在循环结束后才可能满足
- **Max feedback latency:** 16 s（quick）；full suite 约 10 s；已声明的例外是上面的 100 次循环——它是一次性证据采集而不是反馈采样，且首败即停；CI 以 workflow 实际时长为准

**采样纪律（里程碑硬约束）：** 任何采样失败都如实记录，不得用 `retry`、`Future.delayed`、轮询或「重跑到绿」来取得通过信号。

---

## Per-Task Verification Map

> 计划已生成（31-01 … 31-05）。下表按需求登记；紧随其后的「计划 → 任务映射」把任务 ID 对应到这些行，executor 在任务完成时把 Status 翻为 ✅。

| Req | Behavior | Threat Ref | Secure Behavior | Test Type | Automated Command | Environment | File Exists | Status |
|-----|----------|------------|-----------------|-----------|-------------------|-------------|-------------|--------|
| FLKE-01 | 「dispatch queue is FIFO」注释消失，改引 `misc/dispatch.c` | — | N/A | 静态检查 | `! grep -q "dispatch queue is FIFO" packages/mpv_kit/test/playlist_test.dart && grep -q "misc/dispatch.c" packages/mpv_kit/test/playlist_test.dart` | 本地 | ✅ | ✅ green（2026-12-10 复测 exit 0） |
| FLKE-01 | T1-sync：同步突发后 Dart 缓存落后，`removeById` 用实时快照 | — | N/A | 真实 libmpv 测试 | `cd packages/mpv_kit && dart test test/playlist_test.dart -N "<T1-sync 用例名>"` | 本地 + 六目标 CI | ❌ 31-02 Tracer（改写现有用例） | ✅ green（本地；hosted 腿受推送 hold 未跑） |
| FLKE-01 | T1-barrier：`await Future.wait(burst)` 后同步读为 `[b, d, a, c]`，`removeById` 为 true；不断言缓存 | — | N/A | 真实 libmpv 测试 | 同文件（同 group） | 本地 + 六目标 CI | ❌ 31-02 Task 2 | ✅ green（本地；hosted 腿受推送 hold 未跑） |
| FLKE-02 | P1：occupier 强制「同步读先于突发」，K = 20 全部读到长度 1，并输出 `FLKE-PROBE` 证据行 | — | N/A | 真实 libmpv 测试 | 同文件（FLKE 探针 group） | 本机；证据取自 `native-verify` 的 `macos-15` / `macos-15-intel` job 日志 | ❌ 31-02 Tracer | ✅ green（本机；macOS 腿证据受推送 hold 未采集） |
| FLKE-03 | 检索记录与逐条对照 | — | N/A | 文档检查 | `ls .planning/phases/31-flke-playlist/evidence/sweep-2026-12-04/` | 案头 | ✅（`search-hits.json`、`opened-items.json`） | ✅ green（31-01 台账落盘） |
| FLKE-04 | H2：调用方未 await 的写入不致删错（取决于决策 D3） | — | N/A | 真实 libmpv 测试 + API 冻结基线 | `cd packages/mpv_kit && dart test test/playlist_test.dart -N "<T4 用例名>"` 与 `cd packages/mpv_kit && dart test test/api_freeze_test.dart` | 本地 + 六目标 CI | ❌ 31-03 Task 1（取决于 D3） | ✅ green（本地；hosted 腿受推送 hold 未跑） |
| FLKE-05 | 本机连续 ≥ 100 次零失败（整个 `playlist_test.dart`） | — | N/A | 后台脚本循环（自动） | 31-04 Task 1 的循环命令（`attempt=` 头行 + 每次运行一行退出码，取代 `31-RESEARCH.md` §5.2 的裸循环） | 本机 Windows 真实 libmpv | ❌ 31-04 Task 1（`evidence/local-100/runs.txt`） | ✅ green（台账 f4b8f44：100/100 exit=0，零非零行） |
| FLKE-05 | 六目标 CI 一次全绿、无重跑 | — | N/A | CI | `gh run view <id> --json attempt,conclusion,jobs` | hosted CI | ✅（现有 workflow） | ⬜ pending |

**计划 → 任务映射**（任务 ID 对应到上表的行；每一行都落在某个任务的 `<automated>` 门上）：

| 计划 | 任务 | 覆盖的行 | 该任务的自动化门 |
|-----|------|----------|-------------------|
| 31-01 | Task 1 | FLKE-03 | 台账六节、CLAIMED / VERIFIED、incremental-check 标记行、三处源码锚点、证据目录未入索引与 .gitignore 未改的防护门 |
| 31-01 | Task 2、Task 3 | 闸门 A、闸门 B（裁定 D1–D6、S1、S2、CHANGELOG） | 各自的 RULING 行正则门与产品代码零改动防护门 |
| 31-02 | Tracer | FLKE-01 静态检查、T1-sync；FLKE-02 P1 | analyzer + 测试 + 证据行；静态门（含用量、宿主文件脚手架与显式超时次数防护门） |
| 31-02 | Task 2 | FLKE-01 T1-barrier；FLKE-02 自然交错直方图 | analyzer + 测试 + 两行证据 + 用量防护门 + 显式超时次数门（恰好 2 处） |
| 31-03 | Task 1 | FLKE-04 T4（取决于 D3） | H2：analyzer + 测试 + 用量防护门 + 重试窗口注记门 + 显式超时次数门（仍是 31-02 的 2 处）；H0：记录门；两个分支都有冻结测试防护门 |
| 31-03 | Task 2 | 全套件门 | 全套件命令 + 文档措辞与 CHANGELOG 只增不删门 |
| 31-04 | Task 1 | FLKE-05 本机 100 次 | 两条 `<automated>`：全套件门、台账计数门（含 logs/ 未入索引与 .gitignore 未改的防护门）；循环命令在任务动作里，只执行一次，首败即停 |
| 31-04 | Task 2 | 推送闸门（人工批准） | RULING PUSH 行、批准 sha 祖先门、证据路径门 |
| 31-05 | Task 1、Task 2 | FLKE-05 六目标 CI；FLKE-02 macOS 腿证据 | 台账门（workflow 头行、job 行、FLKE-PROBE 行、只读对账行） |

**可观测的通过信号：**

- T1-sync：断言缓存长度 1、`removed` 为 true、实时列表 `[b, d, c]`。
- T1-barrier：屏障后实时读 `[b, d, a, c]`、`removed` 为 true、实时列表 `[b, d, c]`；不断言缓存。
- P1：20 轮全部读到长度 1；日志出现 `FLKE-PROBE {"forced":{"pre":20,"total":20}…}`。
- T4（若做 H2）：occupier + 突发 + `removeById` 返回 true、实时列表 `[b, d, c]`、无 collateral、返回后缓存等于实时列表；`api_freeze_test.dart` 绿。
- 本机 100 次：`evidence/local-100/runs.txt` 最新 attempt 至少 100 行 `exit=0`，整个文件没有非零退出行（31-04 Task 1 的台账计数门）。
- CI：`attempt` 为 1 且全部 job `success`。

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit/test/playlist_test.dart` — 改写原用例（T1-sync），新增 T1-barrier 与 FLKE 探针 group（P1、T4）
- [ ] `.planning/phases/31-flke-playlist/evidence/local-100/`、`evidence/ci/` — 本机循环与 CI 摘录的落盘目录
- 无需安装测试框架（现有 `dart test` 覆盖）

以上前两项没有独立的 Wave 0：它们分别是 31-02 Tracer / Task 2、31-03 Task 1（H2）与 31-04 / 31-05 的任务产出，由各自任务的 `<automated>` 门把关（见「计划 → 任务映射」）。

---

## Validation Audit（2026-12-10，validate-phase §6 State A）

- 审计人：`gsd-nyquist-auditor`（只读审计 + 当日单次复测，无重试、无重跑；测试与实现文件未改动）。
- 当日复测（HEAD `f2241b3`，真实 libmpv）：`dart analyze --fatal-infos` → `No issues found!`；`dart test` → `00:19 +239 ~2: All tests passed!`（239 通过、2 个既有跳过）；当次运行的证据行：`flke-probe-1` `forced:{"pre":20,"total":20}`、`flke-natural-1` k=100 计数合计 100、`flke-latency-1` medianUs 768.0。
- 台账复数：`evidence/local-100/runs.txt` = 1 头行（`attempt=1 sha=95472fe… os=windows`）+ 恰好 100 行 `exit=0`、零非零行；`logs/` 恰好 100 份（有意未跟踪），抽查首/中/末 3 份均以 `+33: All tests passed!` 结束并含 `flke-probe-1`（全量 100 份的逐份复核是 31-04 已记录的主张，本次未重做）。
- 分类结果：7 行 ✅ green（见 Per-Task Map 状态列）；2 项 hosted 证据为 **人工闸门阻塞、非缺口**：FLKE-02 macOS 腿摘录与 FLKE-05 六目标 CI 一次全绿——测试与 workflow 结构均已核实在位（六条腿无 retry；唯一的 retry 字样是 `native-verify.yml:798` 的 msys2 环境准备，不是测试执行），不存在任何 run 是 `RULING PUSH: hold | date=2026-12-10`（`31-DECISIONS.md:100`）的直接后果；推送批准后由 31-05 按原计划采集。
- 前置结论：`A2–A4`（occupier 余量与 `demuxer-lavf-list` 在托管 macOS/Linux 的可用性）与两个 5 分钟封顶用例的 hosted 超时余量保持未实测、本地不可测。
- 结论组合：`status: validated` + `nyquist_compliant: false`（#2117 的 PARTIAL 语义：validated 但两项 hosted 采样未完成）。
- 未验证项之外无失败：无测试失败、无台账异常、无静态门漂移；`git log f4b8f44..HEAD` 只含两个仅触及 `.planning/` 的记账提交（`dc97793`、`f2241b3`），推送闸门呈报事实仍然有效。

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| macOS 腿证据摘录落盘 | FLKE-02 | hosted CI 的 job 日志只能经 GitHub 读取并复制到阶段证据目录；`native-verify` 需要 `main` 上的 push、PR 或 `workflow_dispatch` 才会运行；推送本身要用户在 31-04 Task 2 的阻塞式检查点按尖端 sha 批准 | 推送 / 触发后用 `gh run view <id> --json attempt,conclusion,jobs` 确认 attempt 为 1；从 `macos-15` 与 `macos-15-intel` 两个 job 日志中摘出含 `FLKE-PROBE` 的行（连同 run id、job id、attempt），存入 `.planning/phases/31-flke-playlist/evidence/ci/`（31-05 执行，台账门把关） |

本机 100 次循环**不在此表**：它是 31-04 Task 1 的后台自动命令（见 Sampling Rate），不是手工步骤；只能在修复落地之后的最终代码树上采集，逐行结果追加到 `evidence/local-100/runs.txt`，由该任务的台账计数门把关。

---

## Nyquist 采样要点

- FLKE-01 / FLKE-02 的最小信号是一个整数：同步读到的列表长度（1 = 突发前，4 = 突发后）。
- FLKE-04 的最小信号是 `removeById` 的布尔返回值加上三个 basename。
- FLKE-05 的最小信号是退出码；进程级 100 次的检出力有限（修复前该用例本机失败率约 5%，100 次全过的概率约 0.4%），真正的检出力来自用例内部的 20 轮强制交错。
- 诊断输出（自然分布、耗时）只写日志，不进入任何断言，避免把时序噪声变成 flaky。
- 两个多用例（P1 探针、自然交错直方图）带显式的 5 分钟 `timeout:`：它只给挂起封顶，不是收敛机制，也不参与任何断言；取值理由见 31-02 Task 1，其余用例沿用默认的 30 s。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 16s（quick；31-04 Task 1 的 100 次循环是已声明的例外：后台自动命令、首败即停）
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending

## Validation Audit（2026-12-10，validate-phase §6 State A） 2026-12-10

| Metric | Count |
|---|---|
| Gaps found | 2 |
| Resolved | 0 |
| Escalated | 0 |
