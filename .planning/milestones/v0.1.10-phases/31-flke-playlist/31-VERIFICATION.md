---
phase: 31-flke-playlist
verified: 2026-12-10T16:46:41Z
status: passed
score: 7/7 must-haves verified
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
  - ".planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt"
  - ".planning/phases/31-flke-playlist/evidence/local-100/runs.txt"
  - "packages/mpv_kit/CHANGELOG.md"
  - "packages/mpv_kit/README.md"
  - "packages/mpv_kit/lib/src/player/player.dart"
  - "packages/mpv_kit/test/playlist_test.dart"
covered_digest: "v4:sha256:4de92be359f1719eb6aa8ddababb8850baa292b95f8bf82713b6d25f69e9d73b"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 5/7
  gaps_closed:
    - "SC2b：最慢的 macOS CI 腿（native-verify.yml 的 macos-15 / macos-15-intel job）上留有可复核的证据记录"
    - "SC5b：六目标 CI 一次全绿、无重跑"
  gaps_remaining: []
  regressions: []
---

# Phase 31: FLKE playlist 测试竞态根因加固 — 验证报告

**Phase Goal:** 发布 CI 的「全绿」不再依赖重跑：`packages/mpv_kit/test/playlist_test.dart`「coalesced property events」用例（约 579–611 行）的竞态根因在真实 libmpv 上被动态复现并消除——用例对 mpv 的两种真实调度次序都成立，「dispatch queue is FIFO」的隐式假设被源码引用取代，并有 mpv 上游社区反馈的对照记录；`Player.removeById` 是否做产品加固有明确裁定。
**Verified:** 2026-12-10T16:46:41Z（HEAD `f40f526`，分支 `feat/mpv-master-upgrade`；`origin/feat/mpv-master-upgrade` = `9c74e55`，本地 tip 为其后的 3 个仅 `.planning/` 文档提交 `1d3c017`/`4bca24f`/`f40f526`）
**Status:** passed
**Re-verification:** Yes — after gap closure（2026-12-11 批准推送会话落地后复验；初验 2026-12-10T15:57:20Z 为 human_needed 5/7）

## 复验记要（2026-12-11，本次新增）

初验（2026-12-10）时 FLKE-02 的 macOS 腿证据与 FLKE-05 的六目标 CI 半被用户裁定 `RULING PUSH: hold | date=2026-12-10`（`31-DECISIONS.md:100`）阻塞，路由为两项人工验证。本次复验逐项核实解锁链条：

1. **用户批准已入档：** `RULING PUSH: approved @f4b8f44242962205e99545634e41915717e4d4f6 | date=2026-12-11`（`31-DECISIONS.md:106`），随 `9c74e55`（2026-12-11 00:08:33 +0800，仅改 `31-DECISIONS.md` +6 行）入库；用户答复原文「批准推送」与 sha 回显选择记录在案（`:103-107`）；hold 行保留于 `:100`。
2. **推送恰好一次（本地凭据）：** reflog `refs/remotes/origin/feat/mpv-master-upgrade@{0}: update by push`（2026-12-11 00:09:38 +0800）`886bb35 → 9c74e55`——快进（`git log 886bb35..9c74e55` 正常列出 30 个提交，`9c74e55` 是 `886bb35` 后代）、无 force、无 tag（推送为分支 refspec，仅该分支 ref 更新）；本次会话只有这一条 `update by push` 记录。闸门过期条件在执行时成立并经本次复核：`f4b8f44..9c74e55` 非 `.planning/` 路径数 = 0（批准 sha 是被 run 尖端的祖先，`git merge-base --is-ancestor` exit 0）。推送跨度 `886bb35..9c74e55` 的全部非 `.planning/` 路径恰为 4 个产品文件（`packages/mpv_kit/` 下的 CHANGELOG.md、README.md、lib/src/player/player.dart、test/playlist_test.dart）——即用户在闸门审阅过的本阶段产品工作。
3. **单次派发与结论：** run 48589215323 —— 本次复验只读重读 `gh run view`：`{"attempt":1,"conclusion":"success","createdAt":"2026-12-10T16:09:45Z","headSha":"9c74e5552a0cccbf7676f62da5bb901d1093a59b","displayTitle":"native-verify","status":"completed"}`；逐 job 结论 12/12 `success`（六条 Dart 测试腿 linux ×2 / macos ×2 / windows ×2 全绿，另含 sanitizers、patch-drift、hwdec-samples、flutter-video-coverage 与两个 integration-test）。台账只记录这一个 run；attempt=1（GitHub 权威字段）证明该 run 未被 rerun；无任何第二次派发/run 的记录存在。
4. **台账已提交并经本验证器重跑全部门：** `.planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt`（33 行：1 头行 + 12 job 行 + 18 条 FLKE-PROBE 逐字证据行 + verify=/remote= 对账行）由 `1d3c017` + `4bca24f` 两个提交只增不改入库；31-05-PLAN 的三道 `<automated>` 门由本验证器逐字重跑，全部 exit 0（K=20 取自 RULING D2；approved= 与裁定 sha 相等；被 run sha 是其后代且两者 `.planning/` 之外零差异）。原始 CI 日志（gitignored `.planning/tmp/p31-ci.log`，3.5 MB）中的 18 条 FLKE-PROBE 行与台账逐值一致（如 macos-15-intel `38155/106422`、六腿 latency 采样数组逐数相同）。A2/A3/A4 由真实 hosted 数据回答：最差 occupier 余量在 macos-15-intel（enqueueReadUs max 18080 µs vs occupierTotalUs min 38155 µs，≈2.1×），六腿全部 >2×；`demuxer-lavf-list` 在六腿 verify 构建上全部可用（探针均产出数据）。
5. **REQUIREMENTS 已如实翻转：** FLKE-02、FLKE-05 勾选 + 追溯表 Complete（`REQUIREMENTS.md:95,99,209,212`），五个 FLKE 全部 Complete。
6. **产品面零变化：** 提交产品 diff 相对 `67a4b48` 仍恰为 4 个文件且全部在 `packages/mpv_kit/` 下；`f2241b3`（初验点）→ HEAD 非 `.planning/` 路径 diff = 0——初验的全部结论对当前产品树逐字节有效。

**口径更正（ℹ️ Info，不影响判定）：** `31-05-SUMMARY.md` 叙述（frontmatter D4 与正文）称台账含「16 条 FLKE-PROBE 证据行」；实际台账为 18 条（六腿 × 三种 schema 各 1：flke-probe-1 ×6、flke-natural-1 ×6、flke-latency-1 ×6；33 = 1+12+18+verify+remote）。行数算术在提交结构内自洽（Task 1 = 19 行 = 1+12+6 条 macOS 行；Task 2 = +14 行 = 12 条其餘腿行 + verify + remote），计划门要求的是 ≥6 腿有摘录、≥2 条 natural 行、两 macOS 腿 pre=total=轮数——实际文件全部超额满足；「16」仅为 SUMMARY 散文的计数笔误，台账本身正确。

## Goal Achievement

### Observable Truths

路线图 5 条 Success Criteria 作为契约；SC2 与 SC5 各含「本机一半 + CI 一半」，拆为 7 条逐项判定。本次复验：#3 与 #7 由真实 hosted 凭据转正；#1/#2/#4/#5/#6 快速回归通过（产品与证据文件自初验逐字节未变）。

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1：「coalesced property events」用例在读播放列表前建立显式顺序前提，对「同步读先于突发写入被服务」与「突发写入先被服务」两种调度次序都成立；「dispatch queue is FIFO」注释已删除，改为引用 mpv 真实调度次序 | ✓ VERIFIED | 回归：`grep -c "dispatch queue is FIFO" packages/mpv_kit/test/playlist_test.dart` = 0；`misc/dispatch.c` / `client.h` 引用在场；`f2241b3..HEAD` 非 `.planning/` diff = 0（初验结论逐字节有效）；hosted 六腿全套件绿（含 T1-sync / reply barrier 两用例） |
| 2 | SC2a：调度探针（不含 sleep / retry / 重跑直到绿）在真实 libmpv 上可重复构造「同步读先于突发写入被服务」的交错 | ✓ VERIFIED | 本机：初验真实 libmpv 运行 `flke-probe-1 forced pre=20 total=20`；hosted 补强：run 48589215323 六条腿的 `flke-probe-1` 全部 `"pre":20,"total":20`（RULING D2 rounds=20，台账逐字行）——探针不变量在 6 个平台上被真实执行并命中 |
| 3 | SC2b：最慢的 macOS CI 腿（`native-verify.yml` 的 macos-15 / macos-15-intel job）上留有可复核的证据记录 | ✓ VERIFIED（本次转正，原 ? UNCERTAIN） | 台账 `job=macos (macos-15)` / `job=macos (macos-15-intel)` 名下各 1 条 `flke-probe-1` 逐字行含 `"pre":20,"total":20`（门重跑 exit 0）；数值（enqueueReadUs 138–2695 / 723–18080 µs vs occupierTotalUs 13405–26268 / 38155–106422 µs）与原始 CI 日志逐值一致；提交 `1d3c017`+`4bca24f`；live `gh run view` 与头行 sha/attempt/conclusion 相等 |
| 4 | SC3：mpv 上游定向检索完成并记录检索日期；每条结论与源码证据一致或逐条解释差异 | ✓ VERIFIED | `31-FLKE-03-SWEEP.md` 六节齐全；本次复验全文通读（见人工项 #2 处置）：18 条社区陈述全部 CLAIMED+URL 一行摘要、结论列 VERIFIED+`path:line`、`- incremental-check: done date=2026-12-05` 在案（§1.2）；内容边界声明（第 17 行）与文件实际结构一致；三处源码锚点经安全审计 T-31-01 复核成立；文件自 2026-12-05 未变 |
| 5 | SC4：`Player.removeById` 的产品加固有明确裁定并如实执行 | ✓ VERIFIED | `RULING D3: H2 retry-ordered=yes | date=2026-12-05`（`31-DECISIONS.md:68`）在档；回归：`_readOrderedPlaylistSnapshot` ×3 在场、`api_freeze_test.dart` 相对 67a4b48 不变、`Future<bool> removeById(int id)` 签名不变；hosted 六腿中 FLKE-04 五用例（含 T4）全绿 |
| 6 | SC5a：该用例本机连续重复 ≥ 100 次零失败 | ✓ VERIFIED | 台账 `.planning/phases/31-flke-playlist/evidence/local-100/runs.txt`（提交 `f4b8f44`）：1 头行 + 100 × `exit=0` + 0 非零行；`f4b8f44..HEAD` 触及该文件的提交数 = 0（未改动）；初验的 logs/ 抽查与本次独立复跑结论继续有效 |
| 7 | SC5b：六目标 CI 一次全绿、无重跑 | ✓ VERIFIED（本次转正，原 ? UNCERTAIN） | run 48589215323（只读重读）：attempt=1、conclusion=success、headSha = `9c74e55…` = 被推送尖端；12/12 job success（六 Dart 腿全绿）；推送恰一次（reflog `886bb35→9c74e55` 一条记录）；台账 verify=/remote= 只读对账行与 live 重读相等；无 rerun / 二次派发的任何记录 |

**Score:** 7/7 truths verified（0 项 UNCERTAIN；0 项 PRESENT_BEHAVIOR_UNVERIFIED——全部行为依赖型 truth 均有真实 libmpv 运行的行为学证据：本机（初验）+ hosted 六腿（本次，被推送树与当前产品树在产品路径上逐字节相同））

### Required Artifacts

verify.artifacts 对 5 个 PLAN 逐个运行（本次复验全部正判定：10/10）。

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `.planning/phases/31-flke-playlist/31-FLKE-03-SWEEP.md` | FLKE-03 台账 | ✓ VERIFIED | PLAN 01 门 exit 0（exists + contains CLAIMED）；复验通读确认结构 |
| `.planning/phases/31-flke-playlist/31-DECISIONS.md` | 阶段裁定记录 | ✓ VERIFIED | PLAN 01/03/04 门 exit 0；RULING 11 条（PUSH 现含 hold + approved 两行，均带日期） |
| `packages/mpv_kit/test/playlist_test.dart` | 改写用例 + FLKE-02/04 group + 证据行 | ✓ VERIFIED | PLAN 02 门 exit 0（exists + contains FLKE-PROBE ×3）；33 用例、0 skip、静态门保持 |
| `packages/mpv_kit/lib/src/player/player.dart` | H2 有序快照读 + dartdoc | ✓ VERIFIED | PLAN 03 门 exit 0（`_readOrderedPlaylistSnapshot` ×3 等全部模式在场） |
| `packages/mpv_kit/README.md` | removeById 契约说明 | ✓ VERIFIED | PLAN 03 门 exit 0 |
| `packages/mpv_kit/CHANGELOG.md` | `## 0.1.10` 节 | ✓ VERIFIED | PLAN 03 门 exit 0；相对 67a4b48 只增不删 |
| `.planning/phases/31-flke-playlist/evidence/local-100/runs.txt` | 100 次退出码台账 | ✓ VERIFIED | PLAN 04 门 exit 0；`f4b8f44..HEAD` 零改动 |
| `.planning/phases/31-flke-playlist/evidence/ci/ci-runs.txt` | native-verify 单次 run 台账 | ✓ VERIFIED（本次转正，原 ✗ MISSING） | PLAN 05 门 exit 0；exists + contains FLKE-PROBE（18 行）；33 行结构 = 1 头行 + 12 job 行 + 18 证据行 + verify= + remote=；提交 `1d3c017`+`4bca24f`，工作区对该文件零未提交改动 |

### Key Link Verification

`verify.key-links` 的字面路径 grep 对跨文件 API 调用类链接系统性误报（"Target not referenced in source"），与初验一致；按 Step 5 fallback 逐条手工核验真实接线证据。产品/文档文件自初验未变，初验的 8 条手工核验结论继续有效；PLAN 05 的两条新链接本次以确定性凭据核验。

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `playlist_test.dart` | `lib/src/core/mpv.dart` | `player.mpv.getPropertyAsync('demuxer-lavf-list')`（occupier）、`player.mpv.command([...])`（同步突发） | WIRED | 初验核验结论有效（调用 ×3 / ×4）；hosted 六腿执行即 P1 真实运行的直接证据 |
| `playlist_test.dart` | `lib/src/player/player.dart` | `Player.insertAt` / `Player.add` 发出的 loadfile 形状 | WIRED | 初验核验结论有效（调用 ×25 / ×4） |
| `playlist_test.dart` | `native/mpv/misc/dispatch.c` | 用例注释引用 `misc/dispatch.c:283-286` 与 `client.h:127-129` | WIRED | 初验核验结论有效（锚点逐行复核成立，文件未变） |
| `player.dart` | `lib/src/core/mpv.dart` | `removeById` 经 `getPropertyAsync('playlist')` 有序读；同步首读 `tryGetProperty` | WIRED | 初验核验结论有效 |
| `playlist_test.dart`（FLKE-04 group） | `player.dart` | T4：occupier + 未 await 突发 + `removeById` | WIRED | 初验核验结论有效；hosted 六腿 T4 全绿 |
| `README.md` | `player.dart` | removeById 段落镜像 dartdoc 结论 | WIRED | 初验核验结论有效（文件未变） |
| `evidence/local-100/runs.txt` | `playlist_test.dart` | 头行记录被测 sha 与目标文件；行记录退出码 | WIRED | 头行 `sha=95472fe…` + `file=test/playlist_test.dart`；文件自 f4b8f44 未变 |
| `31-DECISIONS.md` | `.github/workflows/native-verify.yml` | RULING PUSH 是 31-05 推送+派发的唯一许可 | WIRED | §C 节齐全；hold→approved 两行在档；批准后执行与 workflow 触发（`workflow_dispatch`，native-verify.yml:11）一致 |
| `evidence/ci/ci-runs.txt` | `.github/workflows/native-verify.yml` | run id / sha / attempt 取自 gh run view；FLKE-PROBE 行取自六个 Dart 测试 job 日志 | WIRED（本次新增） | 头行 `workflow=native-verify.yml run=48589215323 sha=9c74e55…`；live `gh run view` 同 id 同 sha 同结论、displayTitle=native-verify；workflow 含 `workflow_dispatch` 触发与六腿结构；18 条证据行与原始日志逐值一致 |
| `31-DECISIONS.md` | `evidence/ci/ci-runs.txt` | 台账头行 approved= 等于 RULING PUSH 批准 sha；被 run sha 是其后代且 `.planning/` 之外零差异 | WIRED（本次新增） | 31-05 PLAN Task 1 第 2 道 `<automated>` 门由本验证器逐字重跑 exit 0（A=`f4b8f44…`，S=`9c74e55…`，`git merge-base --is-ancestor` + `git diff --quiet -- . ':(exclude).planning/**'` 均 0） |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| `ci-runs.txt` 证据行 | `enqueueReadUs` / `occupierTotalUs` / `forced.pre` | hosted run 48589215323 六腿 `dart test` 的 `Stopwatch` 采样（打印于 finally） | 是——与原始 CI 日志（gh run view --log 下载件）逐值一致，六腿数值互不相同且与平台性能画像相符 | ✓ FLOWING |
| `ci-runs.txt` 头行 / 对账行 | run id / headSha / attempt / conclusion | GitHub API（gh run view / ls-remote 只读） | 是——本次复验 live 重读相等 | ✓ FLOWING |
| `playlist_test.dart` 证据行 | 同上（本机） | 真实 libmpv 采样 | 是——初验运行数值（min 878 / max 3224 µs 等）与历史日志不同且合理 | ✓ FLOWING |
| `runs.txt` | `exit=` 逐行退出码 | 真实 `dart test` 进程退出码（只追加） | 是——初验已复核时间戳单调、logs 一一对应；文件未变 | ✓ FLOWING |
| dartdoc / README / CHANGELOG 的次序声明 | `misc/dispatch.c` / `client.h` 锚点 | vendored 源码（初验逐行复核；T-31-01 再复核） | 是 | ✓ FLOWING |
| （静态值如 `_occupierReads = 200`） | 探针常量 | RULING D2 裁定值，上限 500 | 是（声明常量，非渲染数据） | ✓ FLOWING |

### Behavioral Spot-Checks

本次复验不重跑本机全套件（产品树自初验逐字节未变，行为学证据由 hosted run 以更强的 6 平台覆盖补足）；以下为复验会话实际执行的检查（全部只读）：

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| 31-05 Task 1 台账结构门 | 31-05-PLAN 第一道 `<automated>` 逐字重跑 | exit 0（K=20；头行 attempt=1 success；≥6 Dart 腿 success 行；两 macOS 腿 `"pre":20,"total":20` 各 ≥1；0 令牌形态字符串） | ✓ PASS |
| 31-05 批准-台账对账门 | 31-05-PLAN 第二道 `<automated>` 逐字重跑 | exit 0（approved= = 裁定 sha；run sha 为其后代；`.planning/` 之外零差异） | ✓ PASS |
| 31-05 Task 2 六腿附录门 | 31-05-PLAN 第三道 `<automated>` 逐字重跑 | exit 0（6 腿有 FLKE-PROBE 摘录；≥2 条 natural 行——实际 6 条；verify=/remote= 行良构；0 令牌） | ✓ PASS |
| hosted run 结论与台账一致性 | `gh run view 48589215323 --json attempt,conclusion,headSha,status` + `--json jobs --jq …`（只读） | `attempt:1, conclusion:success, headSha:9c74e55…, completed`；12/12 job success——与台账头行与 12 条 job 行完全一致 | ✓ PASS |
| 推送恰一次、快进、无 tag | `git reflog show origin/feat/mpv-master-upgrade` + `git log 886bb35..9c74e55` | 恰 1 条 `update by push`（2026-12-11 00:09:38 +0800，`886bb35→9c74e55`）；30 个提交线性、被 run sha 为推送尖端后代 | ✓ PASS |
| 台账逐字性 | `command grep -a FLKE-PROBE .planning/tmp/p31-ci.log`（gitignored 原始日志，本地文件）比对台账 | 18 = 18 条，数值逐值一致（如 macos-15-intel `38155/106422`、六腿 latency 数组） | ✓ PASS |
| 产品面回归 | `git diff --name-only 67a4b48 HEAD -- . ':(exclude).planning/**'`；`git diff --name-only f2241b3 HEAD -- . ':(exclude).planning/**'` | 恰 4 文件（全在 packages/mpv_kit/ 下）；0 文件（初验后产品路径零变化）；工作区被改文件全部为 `.claude`/`.mimosa` 会话状态，0 个受跟踪产品文件 | ✓ PASS |
| 静态门回归 | `grep`：FIFO=0、FLKE-PROBE ×3、`_readOrderedPlaylistSnapshot` ×3、skip=0、债务标记=0（4 产品文件） | 全部与初验一致 | ✓ PASS |
| 初验已核行为（引用初验记录） | `dart analyze --fatal-infos` / `dart test` @ f2241b3（`00:12 +239 ~2: All tests passed!`，P1 20/20、直方图、延迟、T1/T4、api_freeze） | 初验真实运行存档；现由 hosted 六腿在 `9c74e55`（同一产品树）上复证全绿 | ✓ PASS（引用 + hosted 复证） |

### Probe Execution

未发现 `scripts/*/tests/probe-*.sh` 约定路径，5 个 PLAN 亦未声明任何 probe 脚本；本阶段的「探针」即 `playlist_test.dart` 内的 P1 / 直方图 / 延迟用例——其 hosted 执行结果已逐字入账 `ci-runs.txt` 并与原始日志比对一致（见上节）。

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| `packages/mpv_kit/test/playlist_test.dart` | FLKE-01/02/04 | 33 | 0（`skip:`=0、`markTestSkipped(`=0） | 否（WAV fixture 是输入，非期望值） | Behavioral（前提断言 + 带 reason 的硬断言 + 无 collateral id 检查） | 有效（初验判定维持；hosted 六腿执行） |
| `packages/mpv_kit/test/api_freeze_test.dart` | FLKE-04 公共面守卫 | 1 | 0 | 否 | 值级（反射冻结基线）且文件字节不变 | 有效 |

**Disabled tests on requirements:** 0 → 无 BLOCKER。**Circular patterns detected:** 0。**Insufficient assertions:** 0。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| FLKE-01 | 31-02 | 用例读播放列表前显式顺序屏障、两种次序成立、FIFO 注释改源码引用 | ✓ SATISFIED（REQUIREMENTS.md: Complete） | Truth #1 |
| FLKE-02 | 31-02, 31-05 | 探针可重复构造交错 + 最慢 macOS CI 腿留证 | ✓ SATISFIED（REQUIREMENTS.md:95 ` [x]` + 追溯表 :209 Complete） | Truth #2 + #3（hosted 两 macOS 腿逐字证据） |
| FLKE-03 | 31-01 | 上游检索完成并记录日期；结论与源码一致或解释差异 | ✓ SATISFIED（REQUIREMENTS.md: Complete） | Truth #4 |
| FLKE-04 | 31-03 | removeById 快照读与写入同序（是否做由阶段裁定） | ✓ SATISFIED（REQUIREMENTS.md: Complete；裁定 = H2 retry-ordered=yes） | Truth #5 |
| FLKE-05 | 31-04, 31-05 | 本机 ≥100 次零失败 + 六目标 CI 一次全绿 | ✓ SATISFIED（REQUIREMENTS.md:99 ` [x]` + 追溯表 :212 Complete） | Truth #6 + #7（run 48589215323 attempt=1 全绿无重跑） |

**Orphaned requirements:** 0——REQUIREMENTS.md 将 FLKE-01..05 全部映射到 Phase 31（:208-212），5 个 PLAN 的 `requirements` 字段合计覆盖全部 5 个 ID。FLKE-02/FLKE-05 的 Complete 翻转经 `requirements ready-ids` + `mark-complete` 工具链完成（31-05-SUMMARY 记录），本次由本验证器独立核对一致。

### Decision Coverage

`check.decision-coverage-verify` → `skipped: true, reason: "CONTEXT.md missing"`, total 0 / honored 0 / not_honored []——本阶段无 CONTEXT.md（31-DECISIONS.md 即唯一决策来源，现含 11 条 RULING 行：D1/D2/D4/D5/D6/S1/S2/D3/CHANGELOG/PUSH=hold/PUSH=approved，全部带日期在案）。无 status 影响。

### Prohibitions 处置（31-05 四条原 `status: unresolved` 全部闭合）

| Prohibition（摘要） | Tier | Verdict |
| --- | --- | --- |
| 不得 rerun、重派发或重推取得全绿；attempt 必须 1（31-05） | 机械（attempt=1 权威字段 + reflog 单条 push 记录 + 台账单 run） | VERIFIED：本次重跑门 exit 0；无任何 rerun/二次派发记录 |
| 批准失效即停；不 force、不改写历史、不推 tag（31-05） | 机械（f4b8f44..9c74e55 非 `.planning/` = 0，本验证器复跑；快进 reflog；分支 refspec；无 tag 动作） | VERIFIED |
| GitHub 令牌只经环境变量：不打印、不落盘、不进台账（31-05） | 机械（`gh[pousr]_`/`github_pat_` 形态 grep 于台账+裁定 = 0，本次重跑） | VERIFIED |
| 不得伪造或替代证据；逐字摘录；整份 CI 日志不入库（31-05） | 机械 + 通读 | VERIFIED：18 条证据行与原始日志逐值一致；原始日志在 gitignored 临时位（未入库）；台账只增不改（两提交 append-only） |
| 初验既有各条（sleep/retry 禁令、`.then` 禁令、属性事件断言禁令、api_freeze、CHANGELOG 只增不删、未经批准不得 push/run） | 机械 | 全部 VERIFIED（初验判定维持；最后一条由本次批准后的受控执行闭合——唯一对外动作发生在 recorded approval 之后） |
| 第三方正文/评论不得入库 | 机械 + 人工通读（本次由验证器执行） | VERIFIED——见人工项 #2 处置 |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| （无） | — | TBD/FIXME/XXX/TODO/HACK/PLACEHOLDER 及 placeholder 类措辞在 4 个产品文件、两份台账与新 SUMMARY 中均为 0（31-05-SUMMARY.md:198 的唯一正则命中是其自身「未引入 TODO/FIXME」的否定声明，非债务标记） | — | 无 blocker、无 debt marker |
| `31-05-SUMMARY.md` | frontmatter D4 / 正文 | 台账证据行计数写「16」，实际 18（六腿 × 三 schema；33 = 1+12+18+verify+remote） | ℹ️ Info | 叙事计数笔误；台账内容正确且超额满足全部门（门要求 ≥6 腿/≥2 natural），提交结构算术自洽；无需返工，记录在案 |

### Advisory (New Scope, Unevidenced)

复验运行了 Step 7 反模式扫描（#3304 证据门）。无新范围 🛑 发现——下节按契约记录为空。

| # | Finding | Category | Why Advisory |
|---|---------|----------|--------------|
| — | None | — | 复验扫描未产生任何无确定性证据的新范围发现 |

### 代码评审遗留（advisory，信息性，与初验一致）

MD-01（CHANGELOG 0.1.10 vs `pubspec.yaml` 0.1.9——本次复验确认 pubspec 仍为 `version: 0.1.9`）保持 **open (deferred by design)**：版本号提升归 Phase 36 发布链（Phase 30 `acefae1` 先例），发布前必须解决。LO-01（裸行号引用随 mpv 升级漂移）保持 open：行为已被 FLKE-01/04 测试钉住，重锚定属未来 vendor bump 任务。两项均不构成本阶段 must-have 失败（`31-REVIEW-DISPOSITION.md` 在档）。

### Human Verification Required

（无——初验的两项人工验证均已在 2026-12-11 会话中闭合，处置记录如下，供审计追溯。）

### 1. 推送闸门重走 + 单次 native-verify 派发 —— ✅ 已闭合（用户批准 + 真实凭据）

**处置：** 用户于 2026-12-11 答复「批准推送」，批准落在闸门时呈报并经用户核对的 sha `f4b8f44242962205e99545634e41915717e4d4f6`（`RULING PUSH: approved @f4b8f44… | date=2026-12-11`，`31-DECISIONS.md:106`，原文入档，提交 `9c74e55`）。31-05 按原文执行：五条前置断言先重走（含 `f4b8f44..HEAD` 仅 `.planning/` 的过期条件——本次复验对执行跨度 `f4b8f44..9c74e55` 复跑成立）、快进推送恰一次（`886bb35..9c74e55`）、`gh workflow run` 恰一次、结论只读一次。**Expected 的全部条款逐条成立：** headSha = 被推送尖端 `9c74e55…`、attempt=1、conclusion=success、六 Dart 腿全 success、两 macOS 腿 `flke-probe-1` 含 `"pre":20,"total":20`、六腿摘录与 verify=/remote= 对账逐字入账 `evidence/ci/ci-runs.txt` 并提交（`1d3c017`+`4bca24f`）。本次复验由验证器独立重跑三道台账门（exit 0）并 live 重读 run（一致）。诚实记录的注记（均不违门）：`integration-test (windows-2025)` 有一条 `0 tests passed, 1 failed` 的注解流，该 job 权威结论为 success（FLKE-05 验收定义在六条 Dart 腿，31-05-SUMMARY 如实记录、未采取行动）；`gh run view --json jobs` 返回 12 个 job（编排器口述「13」为口误），台账照 API 记录 12 条。

### 2. 记录合规性人工通读（judgment 项收尾）—— ✅ 已闭合（验证器通读，编排器指示）

**处置：** 本验证器按编排器指示对 `31-FLKE-03-SWEEP.md` 全文通读复核：（a）18 条社区陈述（上游 13 + runner-images 5）全部为 **CLAIMED + URL + 本仓库一行摘要**，无任何 issue 正文或评论原文复制——与文件第 17 行的内容边界声明一致；（b）结论列与源码锚点全部 **VERIFIED + `path:line`**（`incremental-check: done date=2026-12-05` 于 §1.2 在案，三项只读核对记录带 rc=0）；（c）机械门复核：令牌形态 grep = 0；文件自 2026-12-05 未改，其锚点此前由安全审计 T-31-01 与初验逐行复核成立。`31-03-SUMMARY.md` deviation 1（活性子句 `|| _disposed || mpv.isDisposed` + 第五用例）与实现一致（子句在场、由 T-31-10 处置记录与 `1e12e73` 提交背书，`31-REVIEW.md` 独立复核为 correct fix）。MD-01 按处置维持 deferred-by-design 至 Phase 36（本次复验确认 pubspec 未被本阶段擅动）。**Expected 全部成立**：无第三方正文复制、两份记录与实现/事件一致、MD-01 不在本阶段闭合。

## Gaps Summary

**无缺口。** 初验的 5/7 全部维持（产品与既有证据文件自初验逐字节未变，本次回归复核一致）；两项用户闸门阻塞项（SC2b、SC5b）由 2026-12-11 的批准会话以真实凭据闭合，并经本验证器独立重验：竞态根因的动态复现与消除（本机 + hosted 六腿 20/20 强制交错命中前突发快照）、两种真实调度次序的覆盖、源码引用取代隐式假设、上游对照台账（含执行日增量核对与通读合规）、`removeById` 加固裁定与落地（公共面零变化）、本机 100 次零失败台账、六目标 CI 恰一次派发全绿且无重跑（run 48589215323，attempt=1，headSha = 批准链上被推送尖端 `9c74e55`）——全部成立且有提交在库的凭据。

**推送给外部世界的净变化：** `886bb35..9c74e55` 的 30 个提交 = 本阶段 5 个计划的全部工作 + 记账，其中 `.planning/` 之外恰为 4 个产品文件（`packages/mpv_kit/` 下的 CHANGELOG.md、README.md、lib/src/player/player.dart、test/playlist_test.dart）；推送之后的 3 个提交（`1d3c017`/`4bca24f`/`f40f526`）仅触及 `.planning/`，按 31-05 的一次性推送设计有意未推送（后续阶段的正常工作流）。

**范围声明：** 本判定是 Phase 31 阶段范围的验收结论，不是对整个仓库安全或质量的声明——里程碑级 Mimosa 深扫（Phase 35）与 Phase 36 发布链（含 MD-01 版本号闭合）仍在其后阶段待执行。

---

_Verified: 2026-12-10T16:46:41Z_
_Verifier: Claude (gsd-verifier)（复验：2026-12-11 会话）_
