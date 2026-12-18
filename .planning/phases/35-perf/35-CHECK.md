# Phase 35 Plan-Set Checker Review（35-CHECK）

**Checker:** gsd-plan-checker（目标倒推复核，单次派发）
**Date:** 2026-12-18
**Repo:** D:\mpv_kit @ `d2b749c`（feat/mpv-master-upgrade——与计划集定稿提交同树）
**Scope:** 35-01..35-04-PLAN.md 全文 + 35-VALIDATION.md（seed）+ 35-PATTERNS.md 全文；先例核对 29-TRIAGE.md（:45/:55/:61-65/:80-90/:94-96/:126/:134/:136）、29-01-PLAN.md（checkpoint 形态）、34-08-PLAN.md（threat_model :105-118）、34-07-PLAN.md（门禁链）、34-VALIDATION.md（hosted pending 形态）、deferred-items.md（14 条逐行）、34-REVIEW.md（L3 :119-120）、v0.1.1/PLAN.md:89、REQUIREMENTS.md :130-134。

---

## 裁定

**APPROVED-WITH-CONCERNS**

- 0 blocker。计划集在目标倒推下完整覆盖 Phase 35 Goal、PERF-01..05、SC1-5；顺序硬约束、锁定检查点形态、口径纪律、named-gate 诚实形态、空清单收口全部在场且与仓内先例同构。
- 2 warning（一处计划簿记、一处编排器工序缺口）+ 5 info。均不要求结构性重做；warning 1 是一行 frontmatter 修补，warning 2 是编排器侧 ROADMAP 回填。
- 方法注记：gsd_run/gsd-tools 在 checker 环境不可用——verify.plan-structure 以人工全文核读替代（四计划全部 task 均含 files/action/verify/done；verify 均含 automated 块，关键人判面配 human-check；coverage/must_haves/threat_model（34-08 :105-118 同形）齐备；wave/depends_on 链一致）。

---

## 逐项核对清单（12/12）

| # | 项 | 裁定 | 依据（证据锚点） |
|---|----|------|------------------|
| 1 | 目标覆盖 | **PASS** | requirements frontmatter：35-01=[PERF-01,PERF-02]、35-02=[PERF-03]、35-03=[PERF-04]、35-04=[PERF-05]——五条全覆盖、零孤儿、零重复。实质覆盖（非形式提及）：PERF-01=35-01 T2（双指标 × ≥3 独立采集 + 方差节 + 归因节 + 250 MB 判定，verify grep Working Set≥3）；PERF-02=35-01 T3（三证合一 + §2.3 补课节 + §2.4 十四条链入 + 锁定检查点，verify grep 34-REVIEW≥14）；PERF-03=35-02 T1-T3（注解/删除/四门复绿）；PERF-04=35-03 T1-T3（证实/关闭二态 + 复测无回归）；PERF-05=35-04 T1（收尾树重扫 + seal + honesty note）。SC1-5 逐条可追溯：35-VALIDATION「SC 对照表」五行落点与计划任务一一核对无误；PERF-01..05 定义逐字比对 REQUIREMENTS.md :130-134。SC3 hosted 三平台腿 = pending(push-gate)（34-VALIDATION:44/:231 同形诚实纪律，35-04 SUMMARY 交接行携带）——按验证分层「本地 + hosted」口径本机腿已在场，hosted 属推送授权面，不构成覆盖缺口（info C6）。 |
| 2 | 顺序硬约束 | **PASS** | depends_on 严格串行链 35-01(w1)←35-02(w2)←35-03(w3)←35-04(w4)，wave=max(deps)+1 全一致，无环、无悬空引用；不可重排——基线/台账（35-01，must_haves truth 2 钉「基线树=Phase31-34 完成后、删除前」并记录 HEAD 完整 sha）→ 删除（35-02）→ 优化（35-03，precondition「复绿后的最终候选树」）→ 末次重扫（35-04）。PERF-05 在删除后：35-04 truth 1 + T-35-11（mitigation）+ Task 1 precondition（收尾树上无未收口 packages/ 改动——重扫后引入产品面变化会使本次重扫作废）三重钉死；deferred-items :84-95 免重扫条件「除非产品面再变」被删除动作触发的时点推理（PATTERNS §10）已落进计划语义。 |
| 3 | L3 裁定 | **PASS** | 显式决策行 D35-3 在 35-01 Task 1（35-DECISIONS.md 落档，verify grep DECISION D35- ≥5）：裁定 = @visibleForTesting 注解路线，四点依据（CLN-1 测试引用类不可删 / 公共 API 只增不破——wholesale 导出面实证 mpv_kit.dart:49-52 / 34-REVIEW L3 出口第一选项 + anime4k.dart:157 注解缝先例已实核 / analyzer 未来信号）；**删除路线显式排除**（「删除路线不取（需台账收窄论证并接受 API 收缩，与 (b) 直接冲突）」）。执行半边在 35-02 Task 1（三成员注解 + analyzer --fatal-infos + api_freeze 两包零漂移 + thumbnail_cache_test 消费面绿），api_freeze 零变化核验在场（Task 1 verify + must_haves truth 1 + T-35-06）；key_link 把 thumbnail_models.dart ↔ D35-3 缝合。实核：advance/cancelOne/copyWith 确在 thumbnail_models.dart:207-223；meta ^1.19.0 确在 pubspec.yaml:17（零依赖变化断言成立）。 |
| 4 | 35-01 锁定检查点 | **PASS** | 35-01 frontmatter autonomous: false（带理由注释「台账锁定是删除授权面，任何模式不得代答」）+ Task 3 type="checkpoint:decision" gate="blocking-human" + options（lock-as-tabled / adjust）**无 auto_select**。对照 GSD 语义实核：blocking-human 在任何模式（含 auto）绝不自动放行（checkpoints.md 规则 6 / execute-phase :1105 carve-out）；无 auto_select 时 auto 模式升级人工而非按序猜测（#4095）——双层保险完整。答案逐字入档 + 日期（29-TRIAGE :45 LOCKED — Checkpoint answer recorded verbatim 同形，逐字引用在 action）+ human-check「不可代理」。注：29-01 先例本体用 gate="blocking"，35-01 取更强门——偏差方向安全。 |
| 5 | 方差门槛 | **PASS** | D35-1：相对极差 (max−min)/median ≤5%、采集前定死、Private Bytes 只报告不判门（S1）；超标路径逐字 =「FAIL → 停下汇报 → 用户重新裁定；禁止重跑到绿」——**不是放宽/重跑**。三重 reinforce：35-01 prohibition「禁重跑择优：门槛在采集前定死」；Task 2 方差判定节独立成节（FAIL = 停下汇报记录，不重跑）；T-35-02 mitigation。误配 run 作废记附录（34 期驱动 :106-112 形态——hwdec=no 教训逐字引用）而非静默重跑。门余量论证（234.0 MiB 对 250 门余量约 6-7%，5% 极差 < 门余量才可信判读）附内。 |
| 6 | 250 MB 口径 | **PASS** | D35-2 显式口径分离：250 MB 硬门 = example app 级门（release 构建 + HUD，v0.1.1 BASELINE.md:94 同口径）；headless per-core 增量不用 250 MB 绝对门判读。归因节**强制**：Task 2 action 第 5 节 + must_haves truth 3 + T-35-03（mitigation）+ verify grep CONTEXT-ONLY ≥1；D2-R1 教训（进程地板 ≈260 MB 是平台非核）从 untracked thmb 驱动头注逐字转写入 tracked 文档并注明出处——PATTERNS §1 的混同警示已完整落为计划语义。S1 双指标禁令（禁 WS 单指标宣布结论 / 禁 Private Bytes 单独判成功）在 35-01 prohibition 与 35-03 prohibition 双侧在场。 |
| 7 | dispose_probe named-gate | **PASS**（附 info C3） | 35-02 T3：显式文件清单排除（ls test/*_test.dart | grep -v dispose_probe_test 保证可自动化断言）+ named-gate 协议如实重述——排除出**通过判据**、单独运行结果照实记录为 WINDOWS #16 既有基线、非静默跳过、非重跑择优；34-03-SUMMARY.md:93 协议形态（file untouched, not fixed, not skipped）一致；依据链 deferred-items :3-32 + WINDOWS #16 实核在场。复绿门红=停下汇报（Showstopper）不改写。 |
| 8 | 保护面与禁令 | **PASS**（附 info C4） | 35-02 prohibitions：api_freeze 既有行禁触碰（只增红线）+ golden/build/native/.github 禁改 + golden 只运行不修改 + CLN-1 四类禁删 + 清单外禁删；mpv_kit_video 外科级行禁执行（truth 4 + Task 2 边界）。35-03 prohibitions：RenderBackend 生命周期/原生后端/golden 显式点名 + 故障注入测试 + golden 重验 + api_freeze 只增 + .github + strip/LTO Out of Scope。35-04 prohibitions：golden/build/native/.github + 收尾树冻结。35-01：零产品改动 + scratch/.mimosa 卫生 + 口径纪律。覆盖判定：相关计划（触 packages/ 或 golden 面 = 35-02/03/04）禁令齐备；RenderBackend 未在 35-02 逐字点名但结构已封（mpv_kit_video 行只有外科级/剔除两态、删除面=锁定行 and nothing else）——info 级加固建议。 |
| 9 | 空清单合法收口 | **PASS** | 35-02 Task 2 显式「空清单分支（合法收口）」：如实记录 no deletions — locked list empty + 原因，复绿门**照跑**（门是树状态证明，不是仪式——34 期零改动仍复验裁定延续）。35-03：must_haves truth 4「零候选/全关闭 = 零改动收口如实记录（合法形态）」+ v0.1.1 BASELINE §2.4 not a meaningful memory lever 直系先例 + Task 2 零改动分支 + Task 3 豁免复测分支（豁免记录仍需判读）——不强制凑数，两处均无第三态。 |
| 10 | 证据卫生 | **PASS**（意图等价成立） | PATTERNS §8 字面 .planning/phases/35-perf/evidence/（自称「gitignore 内」）**与 .gitignore 实况不符**：.gitignore 仅 :12 .planning/tmp/ 被忽略，phase 级 evidence/ 无忽略规则（29-bugcln/evidence/ 即 tracked 实例）。计划改用 .planning/tmp/35-perf/gates-3502/3503/3504/（采样驱动同目录）——该路径**真 gitignored**，头注自证 LOCAL SCRATCH never committed。「本地不提交、不入库」的意图等价且更强（不依赖提交纪律而依赖忽略规则）。checker 接受该偏离；PATTERNS §8 括注建议勘误（info C5）。另 35-01 prohibition 明确禁把 scratch 列为编辑/提交对象、禁提交 .mimosa/——双重卫生在禁令面。 |
| 11 | 一致性 | **PASS**（附 warning C2） | 无同 wave 计划对（严格串行链）→ 无未声明耦合面；文件交叉（35-TRIAGE/35-VALIDATION 跨计划）全在不同 wave，顺序执行无竞态；files_modified 声明的运行时扩展（35-02 注释行）有界。requirements 零孤儿零重复（第 1 项已核）。VALIDATION Per-Task Map 五行与计划任务逐一对齐（35-01 T1/T2、T1/T3；35-02 T1-T3；35-03 T1-T3；35-04 T1/T2），SC 对照表落点无误，Wave 0 三项核验通过——引用目标全部实存：dispose_probe_test.dart、golden-freeze-29.sha256、native/tests/golden/*.txt、example/integration_test/real_plugin_test.dart、api_freeze_test.dart（:28/:51/:57 行号实核一致）、dart_test.yaml（lifecycle 默认 skip 实核）。35-02 frontmatter files_modified 漏列 35-DECISIONS.md（Task 1 <files> 含之）——簿记漂移，warning C2。 |
| 12 | 三条 planner 自报点 | **PASS**（backfill 缺口 → 编排器建议） | (a) ROADMAP :700 Plans: TBD 未随 d2b749c 回填——实缺口，归属与建议见专节。(b) 35-04 收尾树重扫 precondition **在场**（Task 1 precondition + T-35-11 + prohibition「重扫后引入产品面变化会使重扫作废」+ 扫描时点树 sha 可审计）。(c) must_haves 遗漏扫描：四计划 truths/artifacts/key_links/prohibitions 全齐，SC1-5 与三条关键风险（S3 注解裁定、Mimosa 时点、口径分离）各有落点；唯一簿记项 = C2。estimate 块齐备（70k/50k/45k/25k，confidence low 理由成立——方差门槛数学仓内零先例 + 台账广度未知；estimate-check 未跑，advisory 不立 issue）。 |

---

## Concerns（按严重度）

### Warnings（2）

**C1 [task_completeness] 每计划 frontmatter files_modified 与其任务 files 并集一致（file-set 是删除计划的信任面）**
- Plan: 35-02（Task 1）
- Evidence: frontmatter files_modified 只列 thumbnail_models.dart + 35-TRIAGE.md + 35-VALIDATION.md；Task 1 files 另含 .planning/phases/35-perf/35-DECISIONS.md（追加 D35-3 执行注记）。frontmatter 是 wave-guard/范围核对的消费面（git diff 范围 = 锁定清单文件集合的自证基准）。
- Example fix（非约束）: frontmatter 补一行 .planning/phases/35-perf/35-DECISIONS.md（与既有运行时扩展注释风格一致）。不影响执行可行性，一行修补。

**C2 [requirement_coverage/process] 计划集定稿提交包含 ROADMAP §Phase 35 Plans 行回填（b853411 先例形态）**
- Plan: null（编排器工序）
- Evidence: d2b749c（docs(35-planning): create phase plan set…）未触碰 ROADMAP.md；:700 仍为 Plans: TBD。Phase 34 先例 b853411（docs(34): create phase plan — 7 plans / 5 waves…）在**同一提交内**把 TBD 回填为「7 plans（2026-12-13 定稿；wave 结构…）」+ 逐计划清单（git show 实核：ROADMAP.md +11 行）。归属 = plan-phase 编排器的 create-phase-plan 提交步骤；checker 纪律禁改非自身工件。
- Example fix（非约束）: 编排器在首个执行派发前补一笔回填提交（形式见「ROADMAP 回填建议」节）。不阻塞 35-01 执行（Plans 行是簿记面，非门禁面）。

### Info（5）

**C3 [pattern_compliance] 35-02 read_first 将 named-gate 协议归于「34-07-PLAN.md Task 3」**
- Evidence: 34-07-PLAN.md 无 dispose_probe/named-gate 字样（grep 零命中）；该文件 Task 3 实际提供门禁四件套**命令链**（:127/:138/:147——35-02 引用命令链部分准确）。named-gate 协议实载体 = 34-03-SUMMARY.md:93 + WINDOWS #16（:33）+ deferred-items :3-32——35-02 另两处已正确引用且 action 内完整重述协议语义。引用措辞不准，协议内容无缺口。修不修均可。

**C4 [architectural_tier_compliance] 35-02 prohibitions 未逐字点名 RenderBackend/原生后端**
- Evidence: 结构性覆盖已在（mpv_kit_video 行禁删禁执行、删除面 = 锁定行 and nothing else、台账 protected? flags + 用户锁定），35-03 已显式点名。零成本加固：35-02 prohibition 可加半句点名。非必改。

**C5 [pattern_compliance] PATTERNS §8 括注「golden 证据目录落 .planning/phases/35-perf/evidence/（gitignore 内）」与 .gitignore 实况不符**
- Evidence: .gitignore 仅 :12 .planning/tmp/；phase 级 evidence/ 无忽略规则。计划已自行修正为 .planning/tmp/35-perf/（真忽略）。建议 PATTERNS §8 补一行勘误注记，防后续执行者按字面落到非忽略路径。

**C6 [verification_derivation] SC3 hosted 三平台腿 pending(push-gate) 为诚实纪律而非覆盖缺口**
- Evidence: 34-VALIDATION:44/:231 同形（分支未推送，hosted 对未推送分支零运行；green 均指本机）。PERF-03 hosted 闭环条件挂推送门、35-04 SUMMARY 交接行携带、VALIDATION Environment-Gated 节如实列出。与「禁止掩盖」红线一致：不是用「网络不通」冒充完成，而是推送授权面的如实披露。无需行动。

**C7 [scope_sanity] estimate 校验未跑（gsd_run 不可用）**
- Evidence: 四计划 token 估计（70k/50k/45k/25k）+ confidence low 理由（方差门槛无先例、台账广度未知）自洽，单计划规模在常规派发预算内。advisory，无行动。

### Structured Issues

```yaml
issues:
  - plan: "35-02"
    dimension: task_completeness
    severity: warning
    required_property: "每计划 frontmatter files_modified 与其各任务 <files> 的并集一致（删除计划的 file-set 自证基准）"
    description: "frontmatter files_modified 缺 35-DECISIONS.md，而 Task 1 <files> 明确写入该文件（D35-3 执行注记追加）；三件套证据链（TRIAGE/VALIDATION/DECISIONS）中 DECISIONS 独漏"
    task: 1
    fix_hint: "frontmatter files_modified 补列 .planning/phases/35-perf/35-DECISIONS.md"
  - plan: null
    dimension: requirement_coverage
    severity: warning
    required_property: "计划集定稿提交回填 ROADMAP §Phase 35 的 Plans 行（b853411 先例同工序）"
    description: "d2b749c 未触碰 ROADMAP.md，:700 仍为 Plans: TBD；Phase 34 先例在 create-phase-plan 提交内完成回填。归属编排器（checker 禁改非自身工件）"
    fix_hint: "编排器补笔回填提交：Plans 行 = 4 plans（2026-12-18 定稿；wave 结构 1/2/3/4——35-01 基线+台账锁定钦定第一，串行硬链）+ 四行计划清单"
```

---

## ROADMAP 回填建议（明确归属）

**归属：编排器（plan-phase 的 create-phase-plan 提交工序），不是 checker。**
依据：(1) checker 纪律 = 只读评审 + 只写自身工件，ROADMAP 非其写入面；(2) Phase 34 先例 b853411（2026-12-13）证明回填发生在 create phase plan 提交内、由编排工序完成——同提交含 ROADMAP.md +11 行（TBD → 7 plans 定稿 + 逐计划 checkbox 清单，git show 实核）。

**建议形式**（镜像 b853411）：

```markdown
**Plans**: 4 plans（2026-12-18 定稿；wave 结构 1/2/3/4——35-01 基线+台账锁定钦定第一，串行硬链 01←02←03←04）

Plans:
- [ ] 35-01-PLAN.md — PERF-01/02 基线+分级台账+五裁定（D35-1..D35-5）+ 逐条锁定检查点（wave 1）
- [ ] 35-02-PLAN.md — PERF-03 L3 注解落地 + 锁定行删除 + 复绿四门（wave 2）
- [ ] 35-03-PLAN.md — PERF-04 候选证实/关闭裁定 + 条件性外科优化 + 复测（wave 3）
- [ ] 35-04-PLAN.md — PERF-05 Mimosa 末次重扫 + 收尾树 golden + 三树记账（wave 4）
```

时点：首个执行派发前（或与 checker 提交相邻的编排器提交）；执行完成后按 34 期惯例升级为「N/4 plans complete」+ [x]。

---

## 偏离与边界声明

1. checker 只写入本文件（35-CHECK.md）并以 docs(35-planning) 单提交落盘；**未 push**；未触碰任何计划文件、ROADMAP、产品代码。
2. gsd_run/gsd-tools 工具链在 checker 环境不可用——verify.plan-structure / frontmatter.get / estimate-check 以人工全文核读替代（结构面结论同上）；不再派发补跑。
3. 实核手段（对计划引用面）：只读 grep/sed/git ls-files/log/show 共 14 批；无 build、无测试运行、无任何其他写操作（除本工件）。
4. 本复核为单次派发（无 revision 循环）：2 warnings 均不构成返工门槛——C1 是一行修补、C2 是编排器侧工序；若编排器接受现状直接执行 35-01，阶段目标不受威胁。

## Verdict 复述

**APPROVED-WITH-CONCERNS** — 计划集可进入 /gsd:execute-phase 35；建议编排器顺手完成 C2 回填与（可选）C1 一行修补。
