---
phase: "35"
slug: "perf-deadcode-efficiency"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: validated
nyquist_compliant: true
created: "2026-12-18"
---

# Phase 35 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `35-PATTERNS.md` § Validation-relevant patterns（2026-12-18，plan set：4 plans / 4 waves，`f284950` 起编制）。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `dart test`（mpv_kit / mpv_kit_libs，真实 libmpv 测试在 mpv_kit 套件内）；`flutter test`（mpv_kit_video + example integration_test）；Windows 真机数值采样 scratch 驱动（`.planning/tmp/35-perf/`，gitignore 内不入库——35-PATTERNS 陷阱清单）；golden 本机门禁（run-only）；Mimosa 扫描（本机，tracked 记录面只有分诊文档） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（lifecycle 默认 skip、failure-injection 正常跑——本阶段新测试不落这两个 tag）；`MPV_KIT_LIBMPV_PATH` 本机惯例（34-07 先例）；CI `MPV_KIT_REQUIRE_LIBMPV=1` 缺库硬失败（flutter-plugin.yml:95） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/api_freeze_test.dart`；`cd packages/mpv_kit && dart test test/thumbnail_cache_test.dart`；`cd packages/mpv_kit_video && flutter test` |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`（dispose_probe_test 按 named-gate 协议除外——WINDOWS #16 既有基线）；`cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`；`cd packages/mpv_kit_libs && dart analyze --fatal-infos && dart test`；`cd example && flutter test integration_test/real_plugin_test.dart -d windows`；golden：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` |
| **Estimated runtime** | 纯 Dart 原语 ms 级；真实 libmpv 套件 33/34 期惯例 ~10-30 s；integration 单平台 < 2 min；基线采集 ≥3 × 600 s（机器时间 ~30 min + 构建时间）；Mimosa 扫描本机分钟级 |

---

## Sampling Rate

- **Per task commit:** 改动文件的直接测试（上表 quick 命令）+ 对应 grep 证据门（各 PLAN `<verify>`）
- **Per wave merge:** 三包 `analyze --fatal-infos` + 三包测试 + api_freeze 两包；golden run-only（删除/优化触及 packages/ 时必跑，零改动仍复验——34 期裁定延续）
- **Phase gate:** 全套件绿（named 例外外）+ golden 收尾树复验 + Mimosa 末次重扫记录 + 三树记账 → `/gsd:verify-work`

---

## Per-Task Verification Map

> Task 列由 planner 按计划集回填（2026-12-18，4 plans / 4 waves：35-01 基线+台账（w1）→ 35-02 删除+复验（w2）→ 35-03 优化（w3）→ 35-04 Mimosa+收口（w4）——顺序硬约束来自 ROADMAP 与 35-PATTERNS 风险 2）。Status 列由执行回填。**映射同时覆盖 SC1-5**（见下方 SC 对照表）。

| Req ID | Task（计划-任务映射） | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------------------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| PERF-01 | 35-01 T1（裁定 D35-1/D35-2）+ T2（采样+BASELINE） | 基线树 × 1080p × 默认硬解 × ≥3 独立采集，WS+Private Bytes 双指标，方差门槛判定，250 MB app 级门判定，归因节双口径分离 | Windows 真机数值采样（scratch 驱动）+ 文档证据门 | `test "$(grep -c "Working Set" 35-BASELINE.md)" -ge 3` + `grep -c "CONTEXT-ONLY"` ≥1 | ≥3 run 行齐全、方差结论明确、250 MB 判定明确、D2-R1 教训逐字转写、头注完整 sha | 本机 Windows（唯一真机；CI 数值只作相对参考） | ✅ | ✅ green（2026-12-18：3 独立 run × 120 样本落档 35-BASELINE.md；方差相对极差 1.51% ≤5% PASS（D35-1 采集前定死）；250 MB 门双读法报出——二进制 PASS（峰值 244.5/248.2/244.9 < 250 MiB，0/120×3 越门），SI 读法超出（27/64/39 越门样本）如实披露待用户判读；D2-R1 CONTEXT-ONLY 逐字转写在归因节 §5.2；头注完整 sha `09fe4f6e`（产品树=0481bb7，已验零产品 diff）；第三 verify 门 `^**Tree:` 字面式在本 shell 的 ugrep 下非法、GNU grep 3.0 下计数 1 通过——34 期 gate-intent 先例记录） |
| PERF-02 | 35-01 T1（裁定 D35-3/4/5）+ T3（台账+锁定） | 三证合一台账：全仓 grep 含 example/test + 导出清单 flag + 冻结结果；mpv_kit_video 补课；P34 14 条链入；逐条用户锁定 | 工具链定位（refactor_tool dead_code）+ grep/ref/grep 证据 + 人审锁定 | `grep -c "34-REVIEW" 35-TRIAGE.md` ≥14 + `grep -c "LOCKED"` ≥1 + 导出清单 ≥8 行 | 台账全节落档、每候选三证行、LOCKED 答案逐字入档 | 本机（工具链）+ 人审 | ✅ | ✅ green — LOCKED（2026-12-18 用户裁定「照单锁定（推荐）」逐字入档 35-TRIAGE；删除授权面就绪）（2026-12-18 呈报半边完成：三 grep 门实测 22/2/8 全过；台账全节落档 + 删除候选净额 0（陈旧图残迹逐条证伪 + L3=注解路线 D35-3）+ mpv_kit_video 逐行补课（282 hits 全剔除+理由，零整体排除）+ P34 14 条全链入 + dispose_probe 开列 + 冻结基线两行全绿 + 两 barrel 快照；**LOCKED 答案逐字入档待用户**（blocking-human 检查点，35-02 前置门）） |
| PERF-03 | 35-02 T1（L3 注解）+ T2（锁定行删除）+ T3（复绿四门） | analyzer --fatal-infos × 三包、三包测试、integration 本机腿、golden run-only 全部行校验通过；删除前当前树重验 + 机械后果披露 | 三包门禁链 + integration + golden run-only（34-07 Task 3 同形扩展） | 34-07 门禁链 + `mpv_kit_libs` 腿 + `example integration_test/real_plugin_test.dart -d windows` | 四门全绿（dispose_probe named 例外外）、sha 全部行校验通过、hosted 交接行在 SUMMARY | 本机 + hosted CI 腿 = pending(push-gate)（34 期诚实纪律） | ✅ | ✅ green（2026-12-18，35-02 收口：T1 注解落地 commit `4f6b270`——三成员 `@visibleForTesting` + meta import，api_freeze 零漂移两次入账（+1/+2 全绿，`_baseline` 字节不动）；T2 **零删除合法收口**（LOCKED 清单空——35-TRIAGE §3.0 权威声明「Executed by / and nothing else」+ 机械后果 none + 晚发现注记在档）；T3 四门全绿——analyzer --fatal-infos × 3 包 rc=0、三包测试 mpv_kit `+333 ~17` / video `+107` / libs `+27` 全绿、integration 本机腿 rc=0（`real_plugin_test.dart -d windows` 真实插件真播：vulkan gpu-next RTX 4060，SOAK 30 resize / 0 render errors / 0 device lost）、golden `run_all.sh` 末行 **ALL rc=0** + `sha256sum -c` 15 行全 OK；dispose_probe named 例外照 WINDOWS #16 既有基线单跑如实记录（rc=1，11 C5-PROBE rows 同签名——排除出通过判据，不重跑不择优）；hosted 三平台腿 pending(push-gate)，交接行在 35-02-SUMMARY，35-04 收尾复核） |
| PERF-04 | 35-03 T1（候选裁定）+ T2（证实候选外科执行，条件性）+ T3（复测+无回归判定） | 只做基线证实候选：前后数值双指标 + 故障注入测试（mpv_kit_video 行）+ golden 重验；未证实候选关闭零代码改动；零候选 = 零改动收口 | 真机复测（35-01 口径）+ 三包测试 + golden | `grep -c "复测" 35-BASELINE.md` ≥1（或豁免记录）+ 改动面测试 + golden 链 | §5 每候选证实/关闭行、前后数值对照、无回归判定结论 | 本机 Windows（复测）；门禁本机 | ✅ | ✅ green（2026-12-18，35-03 零改动收口：T1 候选裁定零缺行零第三态——TRIAGE §7：L5/L9/L10/L12 全部「不作用于本基线场景」关闭（引擎/门面运行时面，基线窗零缩略图操作 + B3 回放机器面 −1.9 MiB 实测）、mpv_kit_video 外科级行消费 = 零行（§2.3 结论逐字）、归因窗发现 6a/6b/6c 逐一裁定带数值行；**T2 零改动分支**——no confirmed candidates — zero code change，packages/ example/lib 零 diff，analyzer --fatal-infos × 2 包 rc=0 No issues found（改动面测试/golden/api_freeze 无对象 = 无验证义务，保护面零触碰）；T3 **复测豁免分支**——BASELINE §8 豁免记录引用 §7.2 收口行（复测对象不存在：复测对照基准所测产品树 = 当前树，基线三轮数值即当前树数值）；根因面如实呈报：SI 门不可达根因 = 工具链漂移 +15.6 MiB（C1' A/B：v0.1.1 树 × 当前工具链 × 同 dev.9 DLL 字节 → 253.6/245.6 med 249.6 对历史 234.0），本仓自 v0.1.1 全部改动合计 −4.7 MiB 负贡献——≥10 MiB 目标在 PERF-04 授权范围内不可达，未凑数未放宽（S2）；证实削减 0 MiB / 缺口数字与根因面已呈协调方转用户） |
| PERF-05 | 35-04 T1（Mimosa 末次重扫+分诊）+ T2（收尾树 golden 复验+三树记账+全回填） | 收尾树上完整审计重跑、逐 finding 分诊（MIM-vendored/dev-CLI 形状）、honesty note、P36 引用行；三树 sha 记账 | 扫描记录 + golden run-only + 文档证据门 | `grep -c "seal sha256" 35-SECURITY.md` ≥1 + `grep -c "whole repository is secure"` ≥1 + golden 链 | scan id+seal+收尾树 sha 落档、差值分诊齐、Per-Task Map 全回填、SC1-5 落点核对表 | 本机（Mimosa + golden） | ✅ | ✅ green（2026-12-18，35-04 收口：T1 末次重扫 **attempt 1 一次完成**（零 ENOBUFS、零 resume）——scan-2026-12-18T13-08-18.064Z-af87736e4683 / seal sha256:1b1f4786…babd / jobId scan-job-mxt07by3-1de40ee4f2459acb，扫描时点收尾树 HEAD `0f232c6`（`4f6b270..HEAD` 产品面 diff = empty 证明在档）；**12 条 finding 与首轮 dcc6866bfa7d 身份逐字节一致——零新增零消失**（两轮密封 findings.json 机械比对 equality=true）：11 vendored（MIM-vendored 排除形状逐字继承）+ 1 dev-CLI advisory（tools/check_route_probe.py:494，确认维持原样）；产品面（packages/ example/）零 finding 两轮一致；honesty note 逐字形态（「NOT a claim that the whole repository is secure」+ coverage=partial/动态派发缺口照实）与 P36 引用行落 35-SECURITY.md；T2 golden 收尾复验 `run_all.sh` 末行 **ALL rc=0** + `sha256sum -c` **15 行全 OK**（日志 `.planning/tmp/35-perf/gates-3504/`，本地不提交，build/native 零 tracked 触碰）；三树记账节落档（基线树 `09fe4f6e` / 删除后树 `4f6b270` / 收尾树 `0f232c6`）；Per-Task Map 全回填 + SC1-5 落点核对表 + 交接行进 35-04-SUMMARY（hosted 腿 pending(push-gate) 如实携带） |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

### SC 对照表（Success Criteria → 计划落点）

| SC | 内容（逐字摘要） | 落点 |
|----|------------------|------|
| SC1 | 新基线落盘：双指标重复采样带方差门槛（CI 数值只作相对参考）；基线树上采集；250 MB 硬门沿用 | 35-01 T2（35-BASELINE.md） |
| SC2 | 分级台账完成（三证）；mpv_kit_video 补课、逐条相对保护面分类（外科级/剔除+理由） | 35-01 T3（35-TRIAGE.md §2.3） |
| SC3 | 删除后 analyzer/三包测试/三平台真实 libmpv 测试与 integration 复绿；golden 复验零非许可改动 | 35-02 T2/T3 |
| SC4 | 优化只在基线证实后：前后数值 + 复测无回归；未证实候选关闭零改动 | 35-03 T1-T3 |
| SC5 | Mimosa 完整审计重新运行，结果如实记录 | 35-04 T1 |

---

## 三树记账（S6，plan 35-04 Task 2，2026-12-18）

Phase 35 全程**零删除**（locked list EMPTY，35-TRIAGE §3.0）且 **零证实优化改动**（35-03 零改动收口，§7）——三树之间只有一次产品面移动（L3 注解 +11 行）：

| 树 | 完整 sha | 产品面相对上一棵树 | PERF-01 口径数值锚点 | 证据指针 |
|----|----------|--------------------|----------------------|----------|
| **基线树**（35-01） | `09fe4f6e216136741132079367af4322722ada31`（其产品代码树 = `0481bb7a0969fdbeebc43bcb804e25b4179b2dde`，两者零产品 diff——P31-34 终态代码树） | —（起点） | Peak WS **244.5 / 248.2 / 244.9 MiB**（3 独立 run，方差相对极差 1.51% ≤5% PASS）；250 MB 硬门双读法：二进制读法 PASS（0/120×3 越门）/ **SI 读法 FAIL**（27/64/39 越门，用户裁定「SI 读法（严格）」→ 35-03 升格必做路径，已收口） | 35-BASELINE.md（头注 + §2 + Gate 判定节） |
| **删除后树**（35-02） | 注解提交 `4f6b270`（= 基线树 + L3 注解：`thumbnail_models.dart` 1 file **+11/−0**；删除执行权威声明「Executed by plan 35-02 Tasks 1–2 … **and nothing else**」——locked list EMPTY，**零删除**） | **+11 行注解，零行为差异**：`@visibleForTesting` 是 analyzer 可见性元数据，不生成/删除任何运行时代码路径；成员名集合字节不变（api_freeze 两次入账零漂移，`_baseline` 字节不动）；删除净额 0（`readTarGz` FALSIFIED 已删于 29-05，L3 走注解路线 D35-3） | 与基线树**同树同值**（基线树数值即本树数值）+ 注解零行为差异声明：产品面字节差异仅 11 行注释级插入，不触任何 PERF-01 测量路径 | 35-TRIAGE §3.0（删除执行记录）/ §3.1（复绿四门，end HEAD `4f6b270`）+ 35-02-SUMMARY |
| **收尾树**（35-04） | HEAD `0f232c68d1f8bd3c9b67439870210fb3948ce8f2`（Mimosa 重扫时点；golden 复验时点 52e241a——`4f6b270..HEAD` 产品面 diff = **empty**，其后增量全为 `.planning` 文档） | **= 删除后树**（35-03 零改动收口 + 35-04 零产品改动——35-03 复测豁免 = 产品树与基线对照树字节一致的权威记录在 35-BASELINE §8） | **= 删除后树同值**（同树）；PERF-04 无证实候选 → **无优化树并入**（零改动收口，35-TRIAGE §7）；SI 门根因已如实呈报：工具链漂移 +15.6 MiB / 仓内面 −4.7 MiB，恒等式 +10.9 = +15.6 − 4.7 ✓（35-BASELINE §7）；§9 工具链归因注释（发布面 = CI 钉定 3.50.0）为 **PROVISIONAL 待用户确认——本计划只引用不裁定** | 35-SECURITY.md（重扫收据 + 逐 finding 分诊）+ `.planning/tmp/35-perf/gates-3504/`（golden 日志，本地）+ 35-04-SUMMARY（交接行） |

---

## Wave 0 Requirements

- [x] 无 Wave 0 新建测试文件——全部验证走既有套件（三包测试 + api_freeze + integration + golden）+ scratch 采样驱动（`.planning/tmp/35-perf/`，gitignore 内不入库）+ 台账/基线/安全文档证据面。所有 `<verify><automated>` 均落既有文件或执行期新建的 .planning 文档，无 MISSING 引用。
- [x] 测试框架无需安装（dart test / flutter test / integration_test 既有覆盖；refactor_tool 走既有 code-review-graph MCP——ROADMAP:695 授权）。
- [x] golden 门禁与冻结清单均 tracked 在位（`native/tests/golden/*.txt` + `golden-freeze-29.sha256`——35-PATTERNS §8 已核验）。

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions | 状态 |
|----------|-------------|------------|-------------------|------|
| PERF-01 真机数值采集与判读（≥3 × 600 s + 方差/硬门判定） | PERF-01 | Windows 真机是唯一真机，CI 数值只作相对参考（ROADMAP 验证分层逐字）；数值达标判定（含超标停下汇报）是人工裁定面 | 35-01 Task 2：scratch 驱动采集 → 35-BASELINE.md 成组数值表 + 方差判定节 + 250 MB 判定；人工复核环境行/门槛引用/归因节 | **已结（2026-12-18）**：采集执行（3 run × 600 s，零作废零重跑）→ 方差 1.51% PASS → 250 MB 双读法入档 → **用户裁定「SI 读法（严格）」→ FAIL 判定逐字入档 35-BASELINE「Gate 判定」节**（二进制读法 PASS 留对照列）→ 35-03 必做路径收口（零证实候选零改动；根因面 = 工具链漂移 +15.6 / 仓内 −4.7 已呈报）；§9 工具链注释 PROVISIONAL 待用户确认（只引用不裁定，P36 补 CI 3.50.0 release 采集为计划输入）。无剩余 Phase 35 人工面 |
| 台账逐条锁定（删除授权面） | PERF-02 | S5：删除动作的合法授权 = 用户锁定的台账行（and nothing else）；不可代理 | 35-01 Task 3 checkpoint:decision（gate="blocking-human"）：审阅 §1/§2 全表 → lock-as-tabled 或 adjust；答案逐字入档 | **已结——LOCKED（2026-12-18 用户逐字「照单锁定（推荐）」入档 35-TRIAGE「LOCKED」节）**；35-02 按锁定清单执行：清单为空 → **零删除合法收口**（35-TRIAGE §3.0 权威声明 + 机械后果 none）；晚发现注记纪律在档（§6/§3.0） |

**Environment-Gated（pending，非 manual）:** 三平台 hosted CI 腿（真实 libmpv 测试 + integration 的 linux/windows/macOS 跑法）——分支未推送（推送属用户授权面，34 期同款诚实纪律：hosted 腿对未推送分支零运行）。**35-04 收尾复核已履行：本地面收口时 hosted 腿仍未运行（零推送、零运行、零捏造）**——闭环条件移交：推送后 hosted 全绿，或并入 Phase 36 发布链（release.yml 的六目标 CI 与 publish 门天然在最终收尾树上跑 hosted 腿，ROADMAP:724「以 Phase 35 结束时的最终代码树为准」）。交接行在 35-04-SUMMARY。

---

## Nyquist 采样要点

- PERF-01 最小信号 = 每 run 一组离散数值（Peak/Min/Mean WS + Private Bytes 峰值）+ 方差相对极差一个数值 + 250 MB 判定一个布尔——全可 diff，门槛采集前定死（D35-1），不测时序概率。
- PERF-02 最小信号 = 每候选一行三证（refs 计数 + flags 三列 + analyzer/冻结结果）——整数与布尔，无主观面。
- PERF-03 最小信号 = 四门各自的 rc/退出判据（analyzer 零输出、测试 All passed、golden ALL rc=0、sha 全部行校验通过）+ 删除行 refs 复算整数。
- PERF-04 最小信号 = 前后数值对（WS/Private Bytes 各一对）+ 无回归布尔；关闭行 = 引用证据一行。
- PERF-05 最小信号 = scan id + seal sha256 两字符串 + 分诊行数与首轮差值计数。

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 60s（quick；基线采集与复测窗口为机器时间例外，已注明）
- [x] `nyquist_compliant: true` set in frontmatter

> 勾选由 Nyquist 审计（2026-12-18，35-NYQUIST.md）按实质核验执行——六项逐项核对结论见下方「Nyquist Audit Record (Phase 35)」；`status:` 仍为 `draft`（validate-phase 专用，审计不触碰）。

**Approval:** pending —— seed 由 plan-phase 预置（2026-12-18）；勾选与 `status`/`nyquist_compliant` 翻转由执行回填与 validate-phase §6 判定，本 seed 不预勾。

**执行侧前置状态（35-04 回填，2026-12-18）：** Per-Task Map PERF-01..05 全 green；Manual-Only 两行已结（SI 判定裁定 + 台账 LOCKED 均逐字入档）；Sampling 连续性无 3 连续裸任务（每任务均有 automated verify 门）；hosted 腿 pending(push-gate) 如实在档并携带交接行（35-04-SUMMARY）。approve/翻转权在 validate-phase §6。

---

## Nyquist Audit Record (Phase 35)

> 审计执行：Nyquist auditor（独立门禁代理），2026-12-18，仓库 HEAD `cb56811`，分支 `feat/mpv-master-upgrade`。审计报告全文 = `35-NYQUIST.md`（同目录）。

**日期：** 2026-12-18
**结论：** Per-Task Map PERF-01..05 逐行核对通过，frontmatter `nyquist_compliant` 翻转为 `true`（本审计裁定），`status:` 保持 `draft`。

### 范围限定声明（必读）

**本判定全部为本机 Windows 单机证据。** hosted CI 腿（真实 libmpv 测试 + integration 的 linux/windows/macOS 跑法）**对 Phase 35 注解后的树（≥`4f6b270`）零运行**——审计现场以 `gh run list` 复核：最后一次 hosted run `50255155132`（success）head = `c6343cd`（P34 终态树），其后零 dispatch/PR 触发。审计时点推送状态如实记录：origin tip 已为 `0f232c6`（今日 21:05 推送，含注解树；workflows 触发面 = main push / PR / 手动 dispatch，分支推送本身不触发 CI）——即上文「零推送」措辞相对审计时点已过时，但「hosted 腿对注解后树零运行」的实质判定成立，pending 分类与交接条件不变。审计未重跑完整门禁（`gates-3502/`、`gates-3504/` 单跑日志在场只读引用）；未改任何产品文件、golden 产物、`.github`；零新增依赖。

### 逐行核对结论（五行各一）

| Req | 判据形态 | 核对结论 |
|-----|---------|---------|
| PERF-01 | 每 run 一组离散数值（Peak/Min/Mean WS + Private 峰值）+ 方差单数值 + 双读法样本计数——全离散 | **过**——35-BASELINE §2 三 run 表（244.5/248.2/244.9；0/120×3 二进制；27/64/39 SI）+ §3 方差 1.51% ≤5% + §4 双读法 + §5.2 D2-R1 CONTEXT-ONLY 逐字转写 + 头注 sha `09fe4f6e`（产品树 `0481bb7` 零产品 diff）逐一在场；SI FAIL 用户裁定逐字入「Gate 判定」节 |
| PERF-02 | 每候选一行三证（refs 计数 + flags 列 + analyzer/冻结布尔）——整数与布尔 | **过**——35-TRIAGE §1 十五行、§2.1 删除候选净额 0（readTarGz/compare_pixel 证伪）、§2.3 逐行补课（282 hits 全剔除+理由）、§2.4 P34 14 条全链入、§2.5 DPP-1 开列、§3 冻结两行绿、§4 双 barrel 快照；LOCKED「照单锁定（推荐）」逐字入档 |
| PERF-03 | 四门各自 rc/判据（analyzer 零输出、All passed 计数、golden ALL rc=0、sha 15 行 OK） | **过**——35-TRIAGE §3.1 门表 + §3.0 零删除权威声明；审计现场核 `.planning/tmp/35-perf/gates-3502/` 十二份日志在位（golden 末行 ALL rc=0、sha-check 0 非 OK 行、integration All tests passed）；dispose_probe named 例外 rc=1 如实单跑记录（WINDOWS #16 基线，排除出通过判据）；api_freeze 审计现场复跑 +1 All tests passed |
| PERF-04 | 前后数值对 + 无回归布尔 + 关闭行证据引用 | **过**——35-TRIAGE §7.1 八行裁定零缺行零第三态（L5/L9/L10/L12 关闭 + mpv_kit_video 零行 + 6a/6b/6c）+ §7.2 收口行「no confirmed candidates — zero code change」；35-BASELINE §7.3 C1' A/B（253.6/245.6 med 249.6 对历史 234.0 → 工具链 +15.6 / 仓内 −4.7，恒等式 ✓）+ §8 复测豁免记录；产品面零 diff 审计现场复算（`4f6b270..HEAD` 空、`09fe4f6e..HEAD` 仅注解文件） |
| PERF-05 | scan id + seal sha256 两字符串 + 差值计数 | **过**——35-SECURITY §1 收据（scan-2026-12-18T13-08-18.064Z-af87736e4683 / seal `1b1f4786…babd`）与本机密封 `seal.json` digest 逐字节一致（审计现场复读）；12 条 finding 身份两轮机械比对 **IDENTITY HASH 相等**（审计现场以密封 findings.json 重derive）——零新增零消失；§3 honesty note 逐字在档；收尾树 golden 复验 `gates-3504/` 两日志在场（ALL rc=0 + 15 行 OK） |

**抽查落点（三行到原文）：** PERF-01 → 35-BASELINE §2/§3/§4/§5.2 + 「Gate 判定」节（数值逐字吻合）；PERF-02 → 35-TRIAGE §1/§2.1/§2.3/§3.0/LOCKED 节（计数 22/4/30 对门槛 14/1/8——LOCKED 计数 2→4 为 LOCKED 块落档后的单调增长，门 ≥1 不受影响）；PERF-04 → 35-TRIAGE §7 + 35-BASELINE §7/§8 + 35-03-SUMMARY 归因表（数值三面一致）。**三行全部落点成功。**

### Manual-Only 两行核对

1. **PERF-01 真机数值判定：** 已结——采集执行 + 方差 PASS + SI FAIL 用户裁定（「SI 读法（严格）」逐字入 35-BASELINE「Gate 判定」节）+ 35-03 必做路径收口链完整；§9 工具链注释 PROVISIONAL 只引用不裁定的边界保留。✅
2. **台账逐条锁定：** 已结——LOCKED（「照单锁定（推荐）」逐字入 35-TRIAGE）+ 零删除合法收口（§3.0「and nothing else」权威声明）+ 晚发现纪律武装。✅

### Environment-Gated 行核对

hosted 腿 pending 如实在档，交接行在 35-04-SUMMARY；审计现场复核确认注解后树 hosted 零运行（见范围限定声明）。推送状态过时点如实记录，不改变 pending 分类。

### 审计复核命令输出摘要（本次现场执行）

| 命令 | 输出 |
|------|------|
| `cd packages/mpv_kit && dart test test/api_freeze_test.dart` | `00:00 +1: All tests passed!` |
| grep 门（Working Set/CONTEXT-ONLY/Tree、34-REVIEW/LOCKED/export、复测、seal sha256/secure-note、DECISION D35-、@visibleForTesting） | 6/2/1、22/4/30、6、1/2、7、3——全部过门槛 |
| 两轮密封 findings.json 机械比对 | count 12/12，identity hash `842da7e1…` 相等 → 零新增零消失 |
