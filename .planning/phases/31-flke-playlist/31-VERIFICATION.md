---
phase: 31-flke-playlist
verified: 2026-12-10T15:57:20Z
status: human_needed
score: 5/7 must-haves verified
covered_files:
  - ".planning/phases/31-flke-playlist/31-01-PLAN.md"
  - ".planning/phases/31-flke-playlist/31-01-SUMMARY.md"
  - ".planning/phases/31-flke-playlist/31-02-PLAN.md"
  - ".planning/phases/31-flke-playlist/31-02-SUMMARY.md"
  - ".planning/phases/31-flke-playlist/31-03-PLAN.md"
  - ".planning/phases/31-flke-playlist/31-03-SUMMARY.md"
  - ".planning/phases/31-flke-playlist/31-04-PLAN.md"
  - ".planning/phases/31-flke-playlist/31-04-SUMMARY.md"
  - ".planning/phases/31-flke-playlist/31-05-PLAN.md"
  - ".planning/phases/31-flke-playlist/31-05-SUMMARY.md"
  - ".planning/phases/31-flke-playlist/31-DECISIONS.md"
  - ".planning/phases/31-flke-playlist/31-FLKE-03-SWEEP.md"
  - ".planning/phases/31-flke-playlist/evidence/local-100/runs.txt"
  - "packages/mpv_kit/CHANGELOG.md"
  - "packages/mpv_kit/README.md"
  - "packages/mpv_kit/lib/src/player/player.dart"
  - "packages/mpv_kit/test/playlist_test.dart"
covered_digest: "v4:sha256:3881b2437b691085417cfeab9a49332d0cab872f24f0f50ac22d84603a7f0408"
behavior_unverified: 0
overrides_applied: 0
human_verification:
  - test: "推送闸门重走 + 单次 native-verify 派发（FLKE-05 六目标 CI 半 / FLKE-02 macOS 腿证据的唯一采集路径）。用户按 31-DECISIONS.md §C 的过期规则重走闸门（当前成立：f4b8f44..HEAD 仅触及 .planning/，非 .planning/ 路径数为 0），批准分支尖端；31-05 按原文执行：快进推送（不 force、不推 tag）、`gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` 只派发一次、只读一次结论。"
    expected: "run 的 headSha 等于被推送尖端、attempt=1、conclusion=success，六个 Dart 测试 job（linux ×2、macos ×2、windows ×2）全 success；macos-15 与 macos-15-intel 日志各含 `FLKE-PROBE {\"schema\":\"flke-probe-1\"…\"pre\":20,\"total\":20}` 证据行；六腿 FLKE-PROBE 摘录与 verify=/remote= 对账行逐字入账 `.planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt` 并提交。run 不绿则 attempt、各 job 结论与失败步骤原文如实入账，不 rerun，停下交用户裁定。"
    why_human: "推送是不可撤回的对外动作，唯一许可来自用户在 blocking-human 检查点按尖端 sha 批准（RULING PUSH 现为 hold | date=2026-12-10，31-DECISIONS.md:100）；本验证被明确禁止任何 push、gh workflow run 或网络/CI 动作，hosted 证据在程序上不可采集。"
  - test: "裁定记录合规性人工复核（judgment 项收尾）：通读 31-FLKE-03-SWEEP.md 与 31-03-SUMMARY 的 deviation 1（活性子句 + 第五用例），确认台账只含标题、URL 与本仓库自己的一行摘要（无第三方 issue 正文/评论复制），以及 MD-01（CHANGELOG 0.1.10 vs pubspec 0.1.9）按 31-REVIEW-DISPOSITION.md 的处置在 Phase 36 发布前解决。"
    expected: "两份记录经人工通读无第三方正文复制、无令牌形态字符串（机械 grep 已为 0）；MD-01 保持 open (deferred by design) 至 Phase 36 的版本号提交，不在本阶段自行 bump pubspec。"
    why_human: "「是否构成第三方正文复制」「文档散文是否与实现语义一致」是阅读判断（31-03 coverage D4 的 human_judgment=true 同源）；机械门只能验证结构。"
---

# Phase 31: FLKE playlist 测试竞态根因加固 — 验证报告

**Phase Goal:** 发布 CI 的「全绿」不再依赖重跑：`packages/mpv_kit/test/playlist_test.dart`「coalesced property events」用例（约 579–611 行）的竞态根因在真实 libmpv 上被动态复现并消除——用例对 mpv 的两种真实调度次序都成立，「dispatch queue is FIFO」的隐式假设被源码引用取代，并有 mpv 上游社区反馈的对照记录；`Player.removeById` 是否做产品加固有明确裁定。
**Verified:** 2026-12-10T15:57:20Z（HEAD `f2241b3`，分支 `feat/mpv-master-upgrade`，领先 `origin/feat/mpv-master-upgrade` 28 个提交，均未推送）
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

路线图 5 条 Success Criteria 作为契约；SC2 与 SC5 各含「本机一半 + CI 一半」，拆为 7 条逐项判定。

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1：「coalesced property events」用例在读播放列表前建立显式顺序前提，对「同步读先于突发写入被服务」与「突发写入先被服务」两种调度次序都成立；「dispatch queue is FIFO」注释已删除，改为引用 mpv 真实调度次序 | ✓ VERIFIED | `grep -c "dispatch queue is FIFO" packages/mpv_kit/test/playlist_test.dart` = 0（基线 1）；`misc/dispatch.c:283-286` ×4、`client.h:127-129` ×2 在场；T1-sync（:621）三条同步命令 + 两条带 `reason:` 的前提断言（缓存 hasLength(1)、实时列表 [b, d, a, c]）；reply barrier（:775）覆盖另一真实次序——两用例在本次全套件运行中均通过 |
| 2 | SC2a：调度探针（不含 sleep / retry / 重跑直到绿）在真实 libmpv 上可重复构造「同步读先于突发写入被服务」的交错 | ✓ VERIFIED | P1（`playlist_test.dart:679`）本次运行实测通过：`FLKE-PROBE {"schema":"flke-probe-1","forced":{"pre":20,"total":20},…}`——20 轮强制交错全部命中前突发快照；硬断言只落在第一次同步读（hasLength(1) + id 相符，带 reason），`.then` 计数 = 0；用量门 `delayed(=5`、`retry:=0`、`Timer(=0`、`_pollUntil(=12` 全部保持基线；显式超时恰好 2 处（P1 与直方图，仅挂起封顶） |
| 3 | SC2b：最慢的 macOS CI 腿（`native-verify.yml` 的 macos-15 / macos-15-intel job）上留有可复核的证据记录 | ? UNCERTAIN（用户闸门阻塞） | `.planning/phases/31-flke-playlist/evidence/ci/` 不存在——`RULING PUSH: hold \| date=2026-12-10`（`31-DECISIONS.md:100`）的直接后果；31-05 执行其设计的 stop-and-report 分支，拒绝伪造台账。测试与 workflow 结构均核实到位（六腿无 retry），采集只能待用户批准推送后按 31-05 原文执行。这不是实现缺陷，是不可自动完成的用户闸门项——见 Human Verification |
| 4 | SC3：mpv 上游定向检索完成并记录检索日期；每条结论与源码证据一致或逐条解释差异 | ✓ VERIFIED | `31-FLKE-03-SWEEP.md` 六节齐全（sec1–6 各 1）、CLAIMED ×8 / VERIFIED ×14、`- incremental-check: done date=2026-12-05`、检索日期 2026-12-04 在案；13 条上游逐条带 URL 与「一致 / 解释差异 / 无关」对照；三处源码锚点在 vendored 树上本次逐行复核成立：`misc/dispatch.c:283-286`（lock_requests 先于 queue head）、`client.h:127-129`（reordered in arbitrarily）、`player/client.c:1093`（mp_dispatch_enqueue） |
| 5 | SC4：`Player.removeById` 的产品加固有明确裁定并如实执行 | ✓ VERIFIED | `RULING D3: H2 retry-ordered=yes \| date=2026-12-05`（`31-DECISIONS.md:68`）；实现实质完整（`player.dart:1081-1167`）：同步首读保留（dispose 仍抛 StateError）、`await _readOrderedPlaylistSnapshot()` 有序解析、复核与入队同一同步段、每个 await 后带 `\|\| _disposed \|\| mpv.isDisposed` 活性子句、有界重试读同为有序（retry-ordered=yes）；本次运行 FLKE-04 五用例全过（含 occupier 强制用例：removed=true、实时列表 [b, d, c]、无 collateral）；`api_freeze_test.dart` 相对 67a4b48 字节不变（`git diff --quiet` exit 0）、无新增 `@visibleForTesting`；`Future<bool> removeById(int id)` 签名不变 |
| 6 | SC5a：该用例本机连续重复 ≥ 100 次零失败 | ✓ VERIFIED | 提交台账 `.planning/phases/31-flke-playlist/evidence/local-100/runs.txt`（提交 `f4b8f44`）：1 头行（`attempt=1 sha=95472fe… utc=2026-12-05T11:05:58Z os=windows file=test/playlist_test.dart`，sha 为 HEAD 祖先）+ 100 行 `exit=0`、非零退出行 0；`logs/` 恰好 100 份（有意未跟踪，`git ls-files` = 0），抽查首/中/末 3 份均以 `+33: All tests passed!` 结束且含 `flke-probe-1 pre==total==20`；本次全套件独立复跑亦全绿 |
| 7 | SC5b：六目标 CI 一次全绿、无重跑 | ? UNCERTAIN（用户闸门阻塞） | 同 #3：无任何 hosted run 存在（也不得存在——伪造即违约）；`.github/workflows/native-verify.yml` 六条腿跑完整 `packages/mpv_kit` 测试且无 retry 的结构已核实（31-VALIDATION.md 2026-12-10 审计注记），采集被 `RULING PUSH: hold` 阻塞，待用户批准后由 31-05 单次派发取证。REQUIREMENTS.md 如实保持 FLKE-05 Pending（本机半已达成并注记提交号） |

**Score:** 5/7 truths verified（2 项为用户闸门阻塞的 UNCERTAIN，见 Human Verification；0 项 PRESENT_BEHAVIOR_UNVERIFIED——全部行为依赖型 truth 均有本次真实 libmpv 运行的行为学证据）

**分类说明（审计用）：** #3 与 #7 的支持工件 `evidence/ci/ci-runs.txt` 按 31-05-PLAN frontmatter 属于 must_haves.artifacts，verify.artifacts 判定 MISSING（见下表）。未据此触发 gaps_found 的理由：该工件的不存在是用户在 blocking-human 检查点作出的 `RULING PUSH: hold` 裁定（2026-12-10，原文入档）的直接、被记录的后果；31-05 执行的是其自身定义的 stop-and-report 分支，且明确拒绝以伪造台账代替真实 run。缺口无法由任何新计划闭合——只能由用户的推送决定解锁——这正是 Escalation Gate 路由到人工判定的定义场景，而非实现失败。它未被静默吸收为 passed：以 human_verification 项驱动 `human_needed`。

### Required Artifacts

verify.artifacts 对 5 个 PLAN 逐个运行（exit code 按判定：01–04 全过；05 负判定）。

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `.planning/phases/31-flke-playlist/31-FLKE-03-SWEEP.md` | FLKE-03 台账 | ✓ VERIFIED | exists + contains CLAIMED（8）；六节齐全、增量核对标记在案（PLAN 01 门 exit 0） |
| `.planning/phases/31-flke-playlist/31-DECISIONS.md` | 阶段裁定记录 | ✓ VERIFIED | exists + contains RULING（10 条带日期：D1/D2/D4/D5/D6/S1/S2/D3/CHANGELOG/PUSH=hold）；A/B/C 三节齐全（PLAN 01/03/04 门 exit 0） |
| `packages/mpv_kit/test/playlist_test.dart` | 改写用例 + FLKE-02/04 group + 证据行 | ✓ VERIFIED | exists + contains FLKE-PROBE（3）；33 个用例，无 skip 机制，全部静态门保持（PLAN 02 门 exit 0） |
| `packages/mpv_kit/lib/src/player/player.dart` | H2 有序快照读 + dartdoc | ✓ VERIFIED | `_readOrderedPlaylistSnapshot` ×3、`misc/dispatch.c` ×5、`un-awaited` ×1、`dispatch hop` 0（PLAN 03 门 exit 0） |
| `packages/mpv_kit/README.md` | removeById 契约说明 | ✓ VERIFIED | `un-awaited` ×2、`misc/dispatch.c` ×1、`dispatch hop` 0 |
| `packages/mpv_kit/CHANGELOG.md` | `## 0.1.10` 节 | ✓ VERIFIED | 首行 `## 0.1.10`（位于 0.1.9 之上）；相对 67a4b48 diff 删除行 = 0（只增不删） |
| `.planning/phases/31-flke-playlist/evidence/local-100/runs.txt` | 100 次退出码台账 | ✓ VERIFIED | 1 头行 + 100 × `exit=0` + 0 非零行（PLAN 04 门 exit 0）；logs/ 未入索引、.gitignore 相对 67a4b48 无 diff |
| `.planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt` | native-verify 单次 run 台账 | ✗ MISSING（hold 分支设计性不创建 — 用户闸门项） | PLAN 05 门如设计返回负判定：run 从未发生，创建台账即伪造唯一 CI 凭据；采集路径见 Human Verification #1 |

### Key Link Verification

`verify.key-links` 的字面路径 grep 对跨文件 API 调用类链接系统性误报（报 "Target not referenced in source"）。按 Step 5 fallback 逐条手工核验真实接线证据：

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `playlist_test.dart` | `lib/src/core/mpv.dart` | `player.mpv.getPropertyAsync('demuxer-lavf-list')`（occupier）、`player.mpv.command([...])`（同步突发） | WIRED | 调用 ×3 / ×4；mpv.dart 提供两 API；P1 本次运行真实执行（pre==total==20 即 occupier 真被服务的直接证据） |
| `playlist_test.dart` | `lib/src/player/player.dart` | `Player.insertAt` / `Player.add` 发出的 loadfile 形状 | WIRED | 调用 ×25 / ×4；player.dart 定义两方法；突发列表断言 [b, d, a, c] 每轮成立 |
| `playlist_test.dart` | `native/mpv/misc/dispatch.c` | 用例注释引用 `misc/dispatch.c:283-286` 与 `client.h:127-129` | WIRED | 引用 ×4 / ×2；两处锚点在 vendored 树上本次逐行复核成立 |
| `player.dart` | `lib/src/core/mpv.dart` | `removeById` 经 `getPropertyAsync('playlist')` 有序读；同步首读 `tryGetProperty` | WIRED | `getPropertyAsync('playlist')` ×1（`_readOrderedPlaylistSnapshot`）、`tryGetProperty` ×16；本次运行 T4 通过 |
| `playlist_test.dart`（FLKE-04 group） | `player.dart` | T4：occupier + 未 await 突发 + `removeById` | WIRED | group 内 `removeById`/`_livePlaylist`/`Future.wait` ×9；本次运行五用例全过（含 T4 判别性前提：31-03 记录的 RED 输出显示旧实现返回 false） |
| `README.md` | `player.dart` | removeById 段落镜像 dartdoc 结论 | WIRED | 两段均含 `un-awaited` 与 `misc/dispatch.c:283-286` 引用、残留窗口如实声明、`dispatch hop` 0 |
| `evidence/local-100/runs.txt` | `playlist_test.dart` | 头行记录被测 sha 与目标文件；行记录退出码 | WIRED | 头行 `sha=95472fe…`（HEAD 祖先）+ `file=test/playlist_test.dart`；100 行退出码与 100 份日志一一对应 |
| `31-DECISIONS.md` | `.github/workflows/native-verify.yml` | RULING PUSH 是 31-05 推送+派发的唯一许可 | WIRED | `## C` 节 + `RULING PUSH: hold` 在案；gate 过期条件本次复核成立：`f4b8f44..HEAD` 非 `.planning/` 路径数 = 0 |
| `evidence/ci/ci-runs.txt` | `native-verify.yml` / `31-DECISIONS.md` | run id / sha / attempt 与 approved= 对账 | 未可评估 | 源工件不存在（hold 分支）——随 Human Verification #1 采集时按 31-05 两道 `<automated>` 门判定 |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| `playlist_test.dart` 证据行 | `enqueueReadUs` / `occupierTotalUs` / `forced.pre` | 真实 libmpv 上的 `Stopwatch` 采样与每轮计数（打印于 finally） | 是——本次运行数值（min 878 / max 3224 µs 等）与历史 100 份日志均不同且合理 | ✓ FLOWING |
| `runs.txt` | `exit=` 逐行退出码 | 真实 `dart test` 进程退出码（只追加） | 是——100 行时间戳单调递增（11:06:07Z→11:21:43Z），logs/ 一一对应 | ✓ FLOWING |
| dartdoc / README / CHANGELOG 的次序声明 | `misc/dispatch.c` / `client.h` 锚点 | vendored 源码（本次逐行复核） | 是 | ✓ FLOWING |
| （静态值如 `_occupierReads = 200`） | 探针常量 | RULING D2 裁定值，上限 500（事件环 1000 槽，`player/client.c:284`） | 是（声明常量，非渲染数据） | ✓ FLOWING |

### Behavioral Spot-Checks

本次验证独立运行（真实 libmpv pinned bundle v0.1.9 / mpv v0.42.0，HEAD `f2241b3`；全套件命令只跑这一次，结果存 `.planning/tmp/p31-verify-full.log`）：

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| 静态检查零问题 | `cd packages/mpv_kit && dart analyze --fatal-infos` | `No issues found!` | ✓ PASS |
| 全套件全绿 | `dart test`（带 `MPV_KIT_LIBMPV_PATH` / `PATH` 前缀） | exit 0；`00:12 +239 ~2: All tests passed!`（239 通过，2 个既有跳过属 format_matrix / stream_bridge，非本阶段文件） | ✓ PASS |
| P1 探针强制次序（行为依赖型不变量） | 同上运行内 | `FLKE-PROBE {"schema":"flke-probe-1","forced":{"pre":20,"total":20},…,"os":"windows"}` | ✓ PASS |
| 直方图（只记录） | 同上运行内 | `flke-natural-1` k=100，计数 12+43+4+41=100 | ✓ PASS |
| 有序快照延迟（A5，只记录） | 同上运行内 | `flke-latency-1` medianUs 994.0 / maxUs 1171 | ✓ PASS |
| T1-sync / reply barrier / FLKE-04 五用例 / api_freeze | 同上运行内 | 全部通过（239 计数内） | ✓ PASS |
| 100 次台账复核 | `grep -c` 头行/成功行/非零行 + logs 抽查 | 1+100+0；3 份抽查日志均 `+33: All tests passed!` 且含 probe 行 | ✓ PASS（100 次循环本身按约束不重跑——台账即凭据） |

### Probe Execution

未发现 `scripts/*/tests/probe-*.sh` 约定路径，5 个 PLAN 亦未声明任何 probe 脚本；本阶段的「探针」即 `playlist_test.dart` 内的 P1 / 直方图 / 延迟用例，其执行结果已由上节行为学抽检覆盖（验证器亲自运行并摘录输出，不依赖任何 SUMMARY 叙述）。

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| `packages/mpv_kit/test/playlist_test.dart` | FLKE-01/02/04 | 33 | 0（`skip:`=0、`markTestSkipped(`=0） | 否（WAV fixture 是输入，非期望值） | Behavioral（前提断言 + 带 reason 的硬断言 + 无 collateral id 检查） | 有效 |
| `packages/mpv_kit/test/api_freeze_test.dart` | FLKE-04 公共面守卫 | 1 | 0 | 否 | 值级（反射冻结基线）且文件字节不变 | 有效 |

**Disabled tests on requirements:** 0 → 无 BLOCKER。全套件的 2 个 skip 为既有（本阶段未触碰的文件）。
**Circular patterns detected:** 0。
**Insufficient assertions:** 0——每个新增用例断言自身前提（T1-sync 断言缓存长度 1；listener-dispose 用例断言 `player.mpv.isDisposed`），失败模式写入 `reason:`。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| FLKE-01 | 31-02 | 用例读播放列表前显式顺序屏障、两种次序成立、FIFO 注释改源码引用 | ✓ SATISFIED（REQUIREMENTS.md: Complete） | Truth #1 |
| FLKE-02 | 31-02, 31-05 | 探针可重复构造交错 + 最慢 macOS CI 腿留证 | ◐ 复现半 SATISFIED（本机）；macOS 腿证据 Pending（用户闸门） | Truth #2（✓）+ #3（UNCERTAIN）；REQUIREMENTS.md: Pending（含本机/CI 拆分注记） |
| FLKE-03 | 31-01 | 上游检索完成并记录日期；结论与源码一致或解释差异 | ✓ SATISFIED（REQUIREMENTS.md: Complete） | Truth #4 |
| FLKE-04 | 31-03 | removeById 快照读与写入同序（是否做由阶段裁定） | ✓ SATISFIED（REQUIREMENTS.md: Complete；裁定 = H2 retry-ordered=yes） | Truth #5 |
| FLKE-05 | 31-04, 31-05 | 本机 ≥100 次零失败 + 六目标 CI 一次全绿 | ◐ 本机半 SATISFIED（台账 `f4b8f44`）；CI 半 Pending（用户闸门） | Truth #6（✓）+ #7（UNCERTAIN）；REQUIREMENTS.md: Pending（含半状态注记） |

**Orphaned requirements:** 0——REQUIREMENTS.md 将 FLKE-01..05 全部映射到 Phase 31（:208-212），5 个 PLAN 的 `requirements` 字段合计覆盖全部 5 个 ID（31-01→03、31-02→01+02、31-03→04、31-04→05、31-05→02+05），无孤儿、无遗漏。FLKE-02/FLKE-05 的 Pending 状态与两个 UNCERTAIN truth 一致，是被如实记录而非遗漏。

### Decision Coverage

`check.decision-coverage-verify` → `skipped: true, reason: "CONTEXT.md missing"`, total 0 / honored 0 / not_honored []——本阶段无 CONTEXT.md（31-DECISIONS.md 即唯一决策来源，其 10 条 RULING 行已全部核实在案并带日期）。无 status 影响。

### Prohibitions 处置（autonomous 模式，judgment 项按 ADR-550 D4 记录）

| Prohibition（摘要） | Tier | Verdict |
| --- | --- | --- |
| 不得用 sleep / retry 标注 / 定时轮询 / 重跑直到绿取得通过信号 | 机械（grep 门 + 本次读码） | VERIFIED：`delayed(=5(基线)、`retry:=0`、`Timer(=0`、`_pollUntil(=12(基线)`；显式超时恰好 2 处且仅封顶 |
| 探针不得空检通过（禁 `.then` 计数冒充） | 机械 + 读码 | VERIFIED：硬断言落在第一次同步读的快照本身（hasLength(1) + id 相符） |
| 不得断言属性事件个数/相对次序 | 读码 | VERIFIED：投影只经 `_until` 等待，无任何对通知的 expect |
| 不得新增公共/`@visibleForTesting` 成员、不得改 api_freeze_test.dart | 机械 | VERIFIED：`git diff --quiet 67a4b48` exit 0（字节不变）；无新增注解 |
| CHANGELOG 只增不删、已发布节不动 | 机械 | VERIFIED：diff 删除行 = 0；0.1.8/0.1.9 文本未动 |
| 不得伪造或替代证据（台账/CI） | 机械 + 判断 | VERIFIED（本机半）：台账结构、logs 交叉核对、本次独立复跑一致；CI 半：evidence/ci 缺席即诚实状态，无任何替代/合成证据（31-05 明示拒绝伪造）——**unverified-prohibition — human review recommended**：run 真实性最终只能在未来 hosted 会话中由 31-05 的两道机械门（attempt=1 / approved= 祖先 + 零差异）背书 |
| 第三方正文/评论不得入库；令牌不打印不落盘 | 机械 + 人工复核项 | 机械部分 VERIFIED（令牌形态 grep = 0；SWEEP 为标题+URL+本仓库一行摘要格式）；正文复制与否列入 Human Verification #2 |
| 未经批准不得 push / gh workflow run | 机械 | VERIFIED：零对外动作（领先 origin 28 提交、无 tag、无 force；分支未推送） |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| （无） | — | TBD/FIXME/XXX/TODO/HACK/PLACEHOLDER 及 placeholder 类措辞在 4 个产品文件与台账中均为 0 | — | 无 blocker、无 debt marker |

### 代码评审遗留（advisory，信息性）

`31-REVIEW.md`（2026-12-10）2 项发现均已 triage 于 `31-REVIEW-DISPOSITION.md`：MD-01（CHANGELOG 0.1.10 vs `pubspec.yaml` 仍 0.1.9——pubspec 本次核实仍为 `version: 0.1.9`）为 **open (deferred by design)**：`## 0.1.10` 节是用户闸门 B 裁定，版本号提升归 Phase 36 发布链（Phase 30 `acefae1` 先例）；LO-01（裸行号引用会随 mpv 升级漂移）为 open，行为本身已被 FLKE-01/04 测试钉住，重锚定属未来 vendor bump 任务。两项均不构成本阶段 must-have 失败。

### Human Verification Required

### 1. 推送闸门重走 + 单次 native-verify 派发（解锁 FLKE-02 macOS 腿证据与 FLKE-05 六目标 CI 半）

**Test:** 用户按 `31-DECISIONS.md` §C 的过期规则重走推送闸门（当前成立：`f4b8f44..HEAD` 仅触及 `.planning/`，非 `.planning/` 路径数 = 0，本次复核）；批准分支尖端（回显短 sha）；31-05 按原文执行——快进推送、`gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` 只派发一次、`gh run watch` 等单个 run 结束、只读一次结论。
**Expected:** headSha = 被推送尖端、attempt=1、conclusion=success，六个 Dart 测试 job 全 success；macos-15 / macos-15-intel 日志各含 `FLKE-PROBE {"schema":"flke-probe-1"…}`（`"pre":20,"total":20`，RULING D2 rounds=20）；六腿 FLKE-PROBE 摘录、`verify=` / `remote=` 对账行逐字入账 `.planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt` 并提交。run 不绿：attempt、各 job 结论、失败步骤原文如实入账，不 rerun、不改码、不重推，停下交用户裁定。
**Why human:** 推送是不可撤回的对外动作，唯一许可来自用户在 blocking-human 检查点按审阅的尖端 sha 批准（`RULING PUSH: hold | date=2026-12-10`，`31-DECISIONS.md:100`，用户原文「暂缓推动，把gsd任务全部完成，并检查可运行与安全后再考虑推送」）；验证器被明确禁止任何 push / gh workflow run / 网络动作。

### 2. 记录合规性人工通读（judgment 项收尾）

**Test:** 通读 `31-FLKE-03-SWEEP.md`（确认只含标题、URL 与本仓库自己的一行摘要，无第三方 issue 正文/评论复制）与 `31-03-SUMMARY.md` §Deviations（活性子句 + 第五用例的 Rule 2 自动修复与记录一致——`31-REVIEW.md` 已独立复核为 correct fix）。
**Expected:** 无第三方正文复制；两份记录与实现/事件一致；MD-01 维持 deferred-by-design 至 Phase 36 版本号提交。
**Why human:** 「是否构成正文复制」「散文与实现语义是否一致」是阅读判断（31-03 coverage D4 `human_judgment: true` 同源）；机械门只能验证结构与令牌卫生。

## Gaps Summary

**无阻断目标达成的实现缺口（gaps_found 的各项触发均为 0）：** 竞态根因已在真实 libmpv 上被确定性复现（P1：20/20 强制轮命中前突发快照，验证器本次独立运行复证）并消除（T1-sync 显式前提 + reply barrier 覆盖两种真实调度次序 + H2 有序快照读由红转绿）；「dispatch queue is FIFO」隐式假设被 `misc/dispatch.c:283-286` / `client.h:127-129` 源码引用取代；上游社区对照台账（13 条逐项 + 执行日增量核对）在案；`removeById` 加固有明确裁定（RULING D3 = `H2 retry-ordered=yes`）并如实落地、公共面零变化；本机 100 次零失败台账已提交。产品 diff 相对 `67a4b48` 恰为 4 个文件且全部位于 `packages/mpv_kit/` 下；保护面（mpv_kit_video / mpv_kit_libs / native/ / example/ / .github/ / api_freeze_test.dart）零提交差异；零新增依赖。

**剩余两项不是缺口而是用户闸门项：** FLKE-02 的 macOS 腿证据与 FLKE-05 的六目标 CI 半因 `RULING PUSH: hold`（用户 2026-12-10，原文入档）而按设计未采集——31-05 执行 stop-and-report、拒绝伪造唯一 CI 凭据，REQUIREMENTS.md 如实保持 Pending。目标字面（「发布 CI 的全绿不再依赖重跑」的 CI 取证部分）的最终成立需用户批准推送后由 31-05 单次派发取证；在该裁决之前，阶段的诚实状态即为 human_needed，而非 passed，也非 gaps_found（无可规划的无主工作）。31-04 呈报的闸门事实（尖端 `f4b8f44`、26+2 提交清单、本地门禁数字）经本次复核仍然有效：`f4b8f44..HEAD` 仅含 `.planning/` 记账提交（`dc97793`、`f2241b3`），无任何 `.planning/` 之外的提交使批准过期规则被触发。

**结论：** 自动化可验证的全部 must-have（5/7 truths + 9/10 artifacts + 全部可评估 key links + 全部机械 prohibition 门 + 行为学抽检）在本机真实 libmpv 上成立；阶段目标的核心主张（竞态根因动态复现并消除、两种调度次序、源码引用取代隐式假设、上游对照记录、removeById 裁定）全部达成。等待人工：推送闸门重走与单次 CI 取证（Human Verification #1），以及记录合规性通读（#2）。

---

_Verified: 2026-12-10T15:57:20Z_
_Verifier: Claude (gsd-verifier)_
