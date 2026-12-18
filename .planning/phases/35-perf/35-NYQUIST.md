---
phase: "35"
slug: "perf-deadcode-efficiency"
artifact: "nyquist-audit"
auditor: "gsd-nyquist-auditor (independent gate agent)"
date: "2026-12-18"
head_at_audit: "cb56811"
branch: "feat/mpv-master-upgrade"
verdict: "VALIDATED (machine-local scope; hosted pending)"
nyquist_compliant: true
status_note: "frontmatter nyquist_compliant flipped by this audit; status: stays draft (validate-phase's to set)"
---

# Phase 35 Nyquist Audit — PERF 死代码/效率

独立 Nyquist 审计（adversarial stance：假设每行覆盖缺失，直到通过测试证明满足）。审计对象：`35-VALIDATION.md` Per-Task Map（PERF-01..05）、Manual-Only 两行、Environment-Gated 行、Sign-Off 六项。证据源：35-01..35-04 各 SUMMARY Verification/provides 节 + `35-BASELINE.md`（§2-§9 + Gate 判定）+ `35-TRIAGE.md`（§1-§7 + LOCKED）+ `35-SECURITY.md` + 本机密封 Mimosa 产物 + `gates-3502/3504` 单跑日志。

## 0. 范围限定（verdict 的效力边界）

**所有 green 均为本机 Windows 单机证据。**

- 审计时点 origin tip = `0f232c6`（今日 21:05 由本仓推送，含 35-02 注解树 `4f6b270`）；未推送增量 = 4 commits（52e241a/c0b6690/85e6984/cb56811，全部 `.planning` 文档，产品面零增量）。
- **hosted CI 腿对注解后的树（≥`4f6b270`）零运行**——审计现场 `gh run list` 复核：最后一次 hosted run `50255155132`（success）head = `c6343cd`（P34 终态树）；其后零 dispatch/PR 触发（workflows 触发面 = main push / PR / `workflow_dispatch`，`flutter-plugin.yml:8-11`——分支推送本身不触发）。PERF-01/03/04/05 的 hosted 复验、三平台真实 libmpv 腿均 pending(push-gate)。
- **措辞过时点（如实记录）：** 35-VALIDATION Environment-Gated 行与 35-04-SUMMARY 的「零推送/分支未推送」相对审计时点已过时（推送已发生）——但「hosted 腿零运行」的实质判定成立（触发面不含分支推送），pending 分类与交接条件不变。推送主体为协调方/用户并行动作（35-01-SUMMARY 偏差 #1 同款先例），执行器自身动作面「零推送」表述在其书写语义下成立。
- dispose_probe named 例外照 WINDOWS #16 既有基线单跑如实记录（rc=1，不重跑不择优）；完整门禁未重跑（`gates-3502/` 十二日志 + `gates-3504/` 三日志在场只读引用——审计红线）。

## 1. Per-Task Map 逐行核对（PERF-01..05）

核对标准：每行须有（a）离散最小信号判据（数值/计数/成对数值/布尔/字符串收据——不测时序概率）、（b）可执行命令、（c）在场证据指针。

| Req | 离散判据 | 命令可执行 | 证据落点 | 结论 |
|-----|---------|-----------|---------|------|
| PERF-01 | 每 run 一组数值（Peak/Min/Mean WS + Private 峰值）+ 方差相对极差 1.51% 单数值 + 250 MB 双读法（二进制 0/120×3 布尔 / SI 27/64/39 计数）+ 头注树 sha | `test "$(grep -c 'Working Set' 35-BASELINE.md)" -ge 3` + `grep -c CONTEXT-ONLY ≥1` + `grep -c '^\*\*Tree:' = 1` | 35-BASELINE §2 表（244.5/248.2/244.9 MiB 逐值在场）+ §3 方差节 + §4 双读法表 + §5.2 D2-R1 CONTEXT-ONLY 逐字转写 + 「Gate 判定」节 SI FAIL 用户裁定逐字；头注 sha `09fe4f6e`（产品树 `0481bb7`，`git diff 0481bb7..09fe4f6` 产品面空——审计现场确认两 commit 均在 HEAD 祖先） | **过** |
| PERF-02 | 每候选一行三证（refs 计数 + flags 三列 + analyzer/冻结布尔）+ LOCKED 答案字符串 + 删除候选净额整数 0 | `grep -c "34-REVIEW" 35-TRIAGE.md ≥14` + `grep -c LOCKED ≥1` + 导出清单 ≥8 行 | 35-TRIAGE §1 十五行表 / §2.1 净额 0（readTarGz、compare_pixel、DC-3 三条 FALSIFIED 证伪行）+ §2.3 mpv_kit_video 逐行补课（282 hits 全剔除+理由，零整体排除）+ §2.4 P34 14 条全链入 + §2.5 DPP-1 开列 + §3 冻结两行 rc=0 + §4 双 barrel 快照 + LOCKED「照单锁定（推荐）」逐字节 | **过** |
| PERF-03 | 四门 rc 判据（analyzer ×3 rc=0 零输出 / 测试 +333 ~17、+107、+27 All passed / integration rc=0 + SOAK 整数 30/10/0/0 / golden 末行 ALL rc=0 + sha 15 行 OK）+ api_freeze 两次零漂移 | 35-TRIAGE §3.1 门表命令逐字可执行 | §3.0 零删除权威声明（「Executed by … and nothing else」+ mechanical consequences none）+ §3.1 门表全绿行；审计现场核 `gates-3502/` 十二日志（golden 末行 ALL rc=0、sha-check 0 非 OK 行、integration `All tests passed!` 在盘）；dispose_probe named 例外 rc=1 如实记录（排除出通过判据，WINDOWS #16 基线） | **过** |
| PERF-04 | 每候选关闭行带数值证据（B3 −1.9 MiB 等）+ C1' 前后数值对（253.6/245.6 med 249.6 对 234.0）+ 派生面两数值（+15.6/−4.7）+ 恒等式布尔 + 豁免行 | `grep -c "复测" 35-BASELINE.md ≥1`（实测 6）+ `grep -c "re-test waived" = 1` | 35-TRIAGE §7.1 八行裁定（零缺行零第三态）+ §7.2 收口行「no confirmed candidates — zero code change」逐字 + 35-BASELINE §7.2/§7.3 探针表与 C1' 表（数值行三面与 35-03-SUMMARY 一致——审计逐值核对）+ §7.4 作废附录（三条如实入账）+ §8 豁免记录；产品面零 diff 审计现场复算（`git diff 4f6b270..HEAD` 保护面空 / `09fe4f6e..HEAD` 仅 `thumbnail_models.dart`） | **过** |
| PERF-05 | scan id + seal sha256 两字符串 + 12 条差值计数（0 新增 0 消失）+ honesty note 字符串 | `grep -c "seal sha256" 35-SECURITY.md ≥1` + `grep -c "whole repository is secure" ≥1` | 35-SECURITY §1 收据表（scan-2026-12-18T13-08-18.064Z-af87736e4683 / seal `1b1f4786…babd` / 收尾树 `0f232c6`）+ §2 十二行分诊表 + §3 honesty note 逐字（31-SECURITY:54 形态）+ §4 P36 前向引用；**审计现场复读本机密封 `seal.json`：digest 逐字节一致**；**两轮密封 findings.json 机械比对：12/12 身份哈希相等** | **过** |

**抽查落点（三行证据指针 → 原文）：** 全部落点成功——PERF-01 → 35-BASELINE §2/§3/§4/§5.2 + Gate 判定节；PERF-02 → 35-TRIAGE §1/§2.1/§3.0/LOCKED 节；PERF-04 → 35-TRIAGE §7 + 35-BASELINE §7/§8 + 35-03-SUMMARY 归因表。

**判据纪律核对：** 五行全为离散信号（数值组/整数计数/成对数值/布尔/rc/字符串收据），无时序概率型判据；方差门槛采集前定死（D35-1）；数值验收成对窗口 + 单次采集 + 作废附录如实；分诊为密封产物机械比对不门禁主观判断。符合 VALIDATION「Nyquist 采样要点」自定契约。

**P35 vs P34 产品面 delta（任务指定差异点，如实记录）：** P35 产品面 delta = **11 行注解 + 零删除**（`git show --stat 4f6b270`：1 file, +11/−0——审计现场复算），比 P34（缩略图引擎全量落地 + example 接入 302 行）小两个量级；覆盖核对相应轻量（无新测试文件、无 Wave 0 新建、复验面收敛到既有套件 + 文档证据门），但五行的判据/命令/证据三要素完整性核对与 P34 同标准执行；hosted 腿 pending 面同形（P34 三行 pending → P35 单列 Environment-Gated 行）。

## 2. Manual-Only 两行

| 行 | 回填状态 | 诚实标注保留 |
|----|---------|-------------|
| PERF-01 真机数值采集与判读 | 已结——采集执行（3 run × 600 s 零作废）→ 方差 1.51% PASS → SI FAIL 用户裁定逐字入档 → 35-03 必做路径收口（零证实候选零改动 + 根因面呈报） | ✅ SI 判定为用户人工裁定（coverage D2 rationale）；§9 工具链注释 **PROVISIONAL 待用户确认**——只引用不裁定的边界保留 |
| 台账逐条锁定（删除授权面） | 已结——LOCKED（「照单锁定（推荐）」逐字入 35-TRIAGE）；35-02 按空清单零删除合法收口（§3.0） | ✅ blocking-human 检查点答案逐字入档；晚发现纪律武装（§6/§3.0） |

## 3. 审计现场复核（第一手快跑，一项测试 + grep 门只读）

| 命令 | 结果 |
|------|------|
| `cd packages/mpv_kit && dart test test/api_freeze_test.dart` | `00:00 +1: All tests passed!`（秒级） |
| grep 门核对（Working Set/CONTEXT-ONLY/Tree、34-REVIEW/LOCKED/export、复测/waived、seal sha256/secure-note、DECISION D35-、@visibleForTesting） | 6/2/1 · 22/4/30 · 6/1 · 1/2 · 7 · 3——全部过门槛（LOCKED 计数 2→4 为 LOCKED 块落档后单调增长，门 ≥1 不受影响） |
| 两轮密封 findings.json 机械比对（identity = findingId+location+title 排序哈希） | count 12/12，identity hash `842da7e1…` **相等** → 零新增零消失 |

（三包测试、integration、golden 大套件引用 `gates-3502/`、`gates-3504/` 单跑日志（在盘核验：golden 末行 `ALL rc=0` ×2、sha-check 0 非 OK 行、integration `All tests passed!`），未重跑——审计红线。）

## 4. 工件核对（哈希、收据与三树记账）

- **Mimosa 密封收据：** 本机 `~/.mimosa/security-scans/project-019a85669086c9c40c8c3f00/scan-2026-12-18T13-08-18.064Z-af87736e4683/seal.json` digest = `sha256:1b1f478625236c0cbb19cca76bae17fdfdd1d9a591726034eb871de11745babd`（35-SECURITY 记 `1b1f4786…babd`）✅ 逐字节一致；三分产物 digest（manifest `f2bbd3d7…` / findings `fa789da9…` / coverage `880dfb6a…`）与文档记载一致 ✅；首轮目录 `…dcc6866bfa7d` 在盘 ✅。
- **finding 身份：** 两轮密封 findings.json 各 12 条，排序 identity 哈希相等（审计脚本重derive）——35-SECURITY §2「零新增零消失」机械证实 ✅。
- **三树记账：** `09fe4f6e216136741132079367af4322722ada31` / `4f6b270` / `0f232c68d1f8bd3c9b67439870210fb3948ce8f2` 三 sha 均 HEAD 祖先（`git merge-base --is-ancestor` ×3）✅；`git diff --name-only 4f6b270..HEAD -- packages example/lib native build .github tools` = **空** ✅；`09fe4f6e..HEAD` 同路径集 = 恰 `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart` ✅；`git show --stat 4f6b270` = 1 file **+11/−0** ✅。
- **注解面：** `@visibleForTesting` 在 `thumbnail_models.dart` 计 3 ✅；`DECISION D35-` 计 7 ≥ 5 ✅（含 EXECUTION NOTE 单调追加——ruling 行不改写）。
- **golden 冻结清单：** `golden-freeze-29.sha256` 计 15 校验行 ✅；`gates-3502/g4-sha256-check.log` 0 非 OK 行 ✅；`gates-3504/`（收尾树复验）golden + freeze + mimosa-rescan 三日志在盘 ✅。
- **hosted 状态（gh 现场复核）：** 最后 run `50255155132` success，head `c6343cd`（P35 前树）；2026-12-18T10:00Z 后零 run——注解后树 hosted 零运行成立 ✅。

## 5. 缺口清单（pending 项，非新增，不因本判定消除）

| # | 项 | 性质 | 处置 |
|---|----|------|------|
| 1 | hosted CI 腿（真实 libmpv 测试 + integration 三平台跑法、api_freeze/golden 的 hosted 复验）对注解后树 | 环境腿缺失（推送已发生但触发面不含分支推送——需 dispatch/PR/main 才跑） | 只记录——推送门 + hosted 全绿 = PERF-03 闭环条件；或并入 P36 发布链（release.yml 六目标 CI + publish 门天然在收尾树跑 hosted 腿，ROADMAP:724） |
| 2 | SI 门出货面验收（CI 同版 3.50.0 工具链 release 小采集） | 用户决策面（BASELINE §9 PROVISIONAL 只引用不裁定） | 只记录——P36 计划输入 |
| 3 | `dispose_probe_test` WINDOWS #16 + DPP-1 | 既有基线（named-gate 例外，owner 32-01） | 只记录（deferred-items.md） |
| 4 | 「零推送」措辞过时（origin 已含 `0f232c6`） | 文档时点性（实质判定 hosted 零运行不受影响） | 只记录（本审计 §0 + VALIDATION 审计记录节已如实注记） |

纯 Dart 秒级可补的缺口：无（api_freeze 审计现场复跑绿；PERF-02/03/04/05 全部验证面为文档证据门 + 既有套件单跑日志，无裸任务）。

## 6. Sign-Off 六项裁定（审计执行勾选）

| 项 | 实质核验 | 裁定 |
|----|---------|------|
| All tasks have `<automated>` verify or Wave 0 dependencies | 四计划任务各有自动门禁（Per-Task Map Automated Command 列五行全非空且审计现场执行/核对）；Wave 0 三项全 [x]（零新建测试 + 框架既有 + golden/冻结清单 tracked 在场——15 行清单审计现场计数） | 勾 |
| Sampling continuity | 每计划均有 automated verify（35-01 grep 门 ×2 + 35-02 四门链 + 35-03 analyzer/复测豁免记录 + 35-04 seal/golden 门——无连续 3 计划缺自动核验） | 勾 |
| Wave 0 covers all MISSING references | 三项 Wave 0 与既有套件/scratch 惯例/golden 清单一一对应，无 MISSING | 勾 |
| No watch-mode flags | 全部命令为一次性 test/analyze/scan 运行，无 watch 残留 | 勾 |
| Feedback latency < 60s（quick） | api_freeze 审计现场实测 `00:00`；基线采集与复测窗口为机器时间例外（已注明） | 勾 |
| `nyquist_compliant: true` in frontmatter | 本审计翻转生效 | 勾 |

勾选由 Nyquist 审计执行（任务授权面：勾选与 frontmatter 翻转按审计门禁裁定处理）；`status: draft` 不动——`status: validated` 由 validate-phase 设置。

## 7. 偏离与红线遵守

- 产品代码 `packages/*/lib/`、`native/`、`build/`、`.github/`、golden 产物：零触碰（审计只读 + 一项秒级测试执行）；零新增依赖（`nyq_compare_findings.py` 审计比对脚本落 gitignored scratch `.planning/tmp/35-perf/`，不入库）。
- 无重跑择优；既有单跑证据（`gates-3502/` 十二日志、`gates-3504/` 三日志）只引用不覆盖。
- 无虚构覆盖：全部 green 均有可复算哈希 / 密封收据 / 现场复跑支撑；pending 项如实列于 §5（含推送状态过时点）。
- 本审计改动限于：`35-VALIDATION.md`（frontmatter 翻转 + Sign-Off 六项勾选 + 审计记录节）与本文件。
