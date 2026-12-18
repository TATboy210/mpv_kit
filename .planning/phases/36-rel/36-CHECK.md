# Phase 36 计划集 checker 复核（36-CHECK）

**日期:** 2026-12-18 · **复核对象:** `36-01-PLAN.md` / `36-02-PLAN.md` / `36-03-PLAN.md` + `36-VALIDATION.md`（seed）· **对照:** `36-PATTERNS.md` 三关键风险
**树:** `feat/mpv-master-upgrade` @ `d895cf450f1cb6aeb4114a95b4a9b04022aeedf0`（计划基线锚 `d626a738` → HEAD 仅隔 1 个 planning 文档提交，release.yml 零触碰，行号锚全部仍然成立）
**方法:** 目标倒推——从 ROADMAP §Phase 36（Goal / REL-03/04/05 / SC1-4 / 发布门授权 2026-12-04 / 阶段注意四条）反查计划集的任务面、证据面与顺序面；全部 file:line 引用与基线计数在 `d895cf4` 实测复核。

## 裁定

**APPROVED-WITH-CONCERNS** — 0 blocker / 2 warning / 5 info。主路径（SI PASS → 门全绿 → go → 链一次走完）无结构缺陷，可执行；两条 warning 是局部缝合（一行级澄清 / 一次路径更正），不要求重排计划集。

## 实测证据基线（d895cf4，逐项与计划基线注记比对）

| 计划声称 | 实测 | 结论 |
|---|---|---|
| release.yml 434 行；gh release create :431 / `--prerelease` :433 / notes :434；`--latest`/`Stable release` 计 0；`prerelease` -ci 计 2 | 全部一致 | OK |
| release.yml 触发面仅 tags v* + workflow_dispatch（:17-20）；publish if 门 `startsWith(refs/tags/v)`（:381）；:397-426 资产自证面、:386-391 concurrency 在场 | 一致 | OK |
| flutter-plugin.yml :17 `FLUTTER_VERSION: 3.50.0`；触发面 main+PR+dispatch；:68 `--debug`、:116-117 analyze/test、INT-1 :129/:139、INT-2 :141/:154 | 一致 | OK |
| release.yml 全文无 FLUTTER_VERSION（35-BASELINE §9.1 更正成立） | grep 计 0 | OK |
| pin_bundles.dart :18-21 数据源 URL、:73 `PINS OK` 契约；check_consistency.dart 末行契约 | 一致 | OK |
| 三 pubspec 0.1.9；mk/mkv CHANGELOG 顶节 0.1.10（计 1）；libs 无 0.1.10 节（顶节 0.1.9）；README:8 = 0.1.9 | 一致 | OK |
| SECURITY.md `v0.1.8` 计 1 行（SC-3 :40）；bundles.dart `v0.1.8` 计 2、`bundleTag = 'v0.1.9'`（:17）、prose :11-16/:25-26 | 一致 | OK |
| golden-freeze-29.sha256 = 17 行（2 注释 + **15** pinned 行）；run_all.sh 在场且 untracked | 「15 行全 OK」口径正确（sha256sum -c 静默忽略 # 行） | OK |
| 五期 VERIFICATION（31-35）+ 35-VALIDATION 在场；28-03/28-04-SUMMARY、28-VERIFICATION、23-03-PLAN、v0.1.1/BASELINE :12-27、35-BASELINE §9/§9.1/:183-191、MILESTONES:5、PROJECT:241/:172 引文逐字核对 | 全部一致 | OK |
| `git diff v0.1.9..HEAD -- native/` 空（零差论证前提） | 空 | OK |
| example/pubspec.yaml 无 dependency_overrides 节、无 lock 入库 | 一致 | OK |
| run 50307077566（native-verify @16d03d3） | 实查 `gh run view`：**status=in_progress**、headSha=16d03d3…（与计划记载一致；计划已编码 success 不成立时「候选 HEAD 重新 dispatch」兜底） | OK |
| origin tip = d626a738、未推送计数 1（planning 文档） | 一致（推送该分支零 CI 触发面成立——三 workflow 触发面实测核对） | OK |
| pyyaml / gh 认证 / bundle_test.dart:459 六目标锚 | 可用 / 已登录 / 在场 | OK |

## 核对表（12 项 = 来文 8 项逐条 + checker 补充 4 项）

| # | 核对项 | 裁定 | 理由（证据锚） |
|---|---|---|---|
| 1 | REL-03/04/05 实质覆盖 + SC1-4 落点 | **PASS** | REL-03 = 双位点编辑（36-01 T1）+ 发布面 isPrerelease/isLatest 验证（36-03 T2 四件）；REL-04 = SI 输入（36-01 T3）→ 门（36-02）→ 链+红即停+每步运行记录（36-03）；REL-05 = bump 集（36-01 T2）+ SC-3 随 pin（36-03 T3 步 4）。SC1→36-01 T1+36-03 T2；SC2→36-02 T1-T3+36-03 全链；SC3→36-02 T3 RED 记录+36-03 各任务+§5；SC4→36-01 T2+36-03 T3。REQUIREMENTS.md:138-140 三条逐字比对无遗漏、无形式化提及。 |
| 2 | 发布顺序结构性不可换 + 红即停在每链条任务 | **PASS** | pin 数据源 = 已发布 SHA256SUMS（pin_bundles.dart:18-21 实测）→ pin 物理不可能先于 Release；pub 消费源码须含新 pin（ROADMAP:726）→ pub 必在 pin 提交后；门→tag 由 36-02 T3 verdict 前置 + 36-03 T1 go 前置双保险。红即停编码于：36-02 T1（腿红/干跑泄漏/publish 非 skipped）、T2（两树 diff 非空）、T3（verdict RED→终止）；36-03 T2（步 3 腿红含 publish 红→停下+撤销处置等裁定；步 4 四件全过才进 T3）、T3（步 6 十二项任一红 pub 不执行；步 7 部分发布态如实呈报不补救）。 |
| 3 | REL-03 双位点防漂移 + `.github` 授权 :431-434 严格 | **PASS**（带 info） | :433 显式 `--latest`（裁定 a 三理由在档）；:434 宣告句→`Stable release.` 行内其余逐字保留；wc==434 行守恒门 + `^433:`/`^434:` 行号锚定门 + prerelease -ci==0 + YAML-OK；基线 [HEAD=434 EXPECT==434][HEAD=2 EXPECT==0] 实测成立；执行前重读 :425-435 + 漂移即重定位（不盲改）。授权面：S0 逐字 + prohibition「禁触 :431-:434 以外任何行」+ done 的 git diff 单文件零 hunk 复核。info-I1：:434 行内其余文本的逐字保留无独立机械门（见 issues）。 |
| 4a | SI 采样执行/判定分离（36-01 T3 → 36-02 门禁项 9） | **PASS** | 执行半边：判定门采集前定死（238.42 MiB，与 35-BASELINE :185 逐字一致）、单次采集、误配作废记附录、PROVISIONAL 头注；聚合半边：36-02 T3 门禁项 ⑨ 引 SI-SAMPLE 收据串，`grep -cE '^SI-SAMPLE: (PASS\|FAIL)' == 1` 机械唯一；36-01 C3 human_judgment=true 附 rationale（agent 采集记录、判定经 36-02 门 + 36-03 检查点两道人工面）。 |
| 4b | 临时 overrides 还原门（porcelain 空） | **PASS** | 步 6 删节→`git diff --exit-code` + verify `test -z "$(git status --porcelain -- example/pubspec.yaml)"`（字节级还原）+ `grep -c dependency_overrides == 0`；prohibition「禁提交 example/pubspec.yaml 临时变更」；`flutter pub get`（原 3.50.3）恢复常态解析。overrides 必要性论证成立（实测：example 依赖 ^0.1.6，无 overrides 解析 pub 0.1.9 面）。 |
| 4c | FAIL 路径 = 不进 tag + 停下汇报（无逐字裁定不得 override） | **PASS**（带 warning） | 无裁定 FAIL：36-01 T3 FAIL=停下汇报（不构成产品缺陷但按纪律不进 tag）+ 36-02 T1 precondition「无裁定 = 本计划不启动」+ prohibition 3 + T-36-08。warning-W1：已获裁定的 FAIL 的 verdict 缝合含糊（见 issues）。 |
| 5a | 36-03 检查点真 blocking-human（无 auto_select） | **PASS** | `<task type="checkpoint:decision" gate="blocking-human">` + plan `autonomous: false`；go/hold 双 option（无 auto_select——全计划集 grep 计 0）；答案逐字入档（35-TRIAGE LOCKED 同形）；呈报面 = GATE 证据 + SI PROVISIONAL 确认 + 三残差 + 回退面（tag/Release/pin 可撤、pub 唯一不可撤）；hold = 零对外动作。与 29-TRIAGE blocking checkpoint 形态一致；且裁定 g 显式保留 2026-12-04「门禁全绿即自动发布」授权为触发条件（非逐步 go 复辟）——与锁定授权不矛盾。 |
| 5b | 12 项门前清单分界闭合三缺口 | **PASS** | 缺口 1（libs CHANGELOG 新节）→ 36-01 T2（照 0.1.9 节形状）；缺口 2（三包互等机械化门）→ 36-01 T2 verify 计 3 + 36-02 T3 VERSION-EQUALITY + 36-03 ⑫；README 行 → 36-01 T2（35a2025 先例）。分界：36-02 T3 取 {1,2,3,11,12}+SI，36-03 T3 步 6 ①-⑫ 逐项有家（①④引 §3、②③引 §1/§2、⑤-⑫ 当面）——12/12 闭合（info-I3 分界注记措辞见 issues）。 |
| 6 | 诚实纪律（50307077566 三重条件 / SC-3 依据 / SI PROVISIONAL 兑现） | **PASS** | 50307077566：引用须 conclusion=success 且 headSha 核对且零差论证（native diff 空，实测成立）——三重齐备；未 success = 候选 HEAD 重跑；禁替代六目标门（不同 workflow 面）+ 零捏造 prohibition。SC-3 裁定 h：SC4 逐字只要求 SC-3，SC-1/2/5 日期戳不动 + SUMMARY 陈旧注记（PATTERNS §5 最小读法有据）。SI PROVISIONAL：35-BASELINE §9 标题「待用户确认」实测在场；36-01 T3 头注「用户确认点 = 36-03 T1」+ 36-03 T1 context + VALIDATION manual 表三方兑现。 |
| 7 | 一致性（waves / 文件冲突 / 需求孤儿 / VALIDATION 对齐 / 推送零 CI 事实利用） | **PASS** | waves 1/2/3 + depends_on 链无环、无 forward ref；同 wave 无文件重叠（36-02/36-03 共写 36-GATE.md 但跨 wave 串行）；requirements 并集 {REL-03,04,05} 无孤儿；VALIDATION Per-Task Map 三行 + SC 对照表与计划收据串逐一比对一致（SI-SAMPLE / RELEASE-DISPATCH-DRYRUN / FLUTTER-PLUGIN-DISPATCH / NATIVE-FACE / GOLDEN-REVERIFY / PATCH-DRIFT OK / GATE / VERSION-EQUALITY / RELEASE VERIFIED / PIN-PUSHED-BEFORE-PUB / PUB PUBLISHED / live API）；Wave 0 无缺口（36-GATE/36-SI-SAMPLE 为 tracked 执行期新建，已在任务 files 显式列出）；推送零 CI 事实被正确利用：分支 push（无触发面，实测核对）→ 显式 dispatch 三面（干跑 publish=skipped 机制 = if 门 :381）→ tag run 保留 publish 面首跑——干跑/真跑分工正确。 |
| 8 | 红线四条 | **PASS** | (1) 推红禁令：tag 是红即停边界（ROADMAP:728）；推送候选 HEAD 非对外动作（ROADMAP:717 列举 = tag/Release/pin/pub，PATTERNS §P36 注意 3 逐字）且零 CI 触发面——push 前全绿门序 = 36-01 三任务全 verify（编辑五门 + bump 门 + 一致性门 + SI 判定），push 后仅补 hosted/本地复验证据（golden 两树 diff 证明 push 顺序不损代表性）。(2) golden run-only：36-02 T2 prohibition 禁改 build//native/，日志只落 .planning/tmp/（gitignored 实测）。(3) bundles.dart 只经工具：T-36-10 + prohibition 2（手改面显式枚举 = :11-16/:25-26 注释）+ PINS OK 双向校验 + 生成面 diff 复核。(4) pub 只在 go 后：36-03 T3 precondition（Task 1 = go + Task 2 RELEASE VERIFIED + 12 项全绿）。 |
| 9 | （补）scope sanity | **PASS**（带 info） | 每计划 3 任务、单 plan 单 wave、estimate 72k/55k/62k tokens——预算内；info-I4：36-01 files_modified 原始计数 11（阈值 10），但产品面实质 8 处单行级编辑 + 2 份阶段证据文档 + 1 个净零临时文件，不构成拆分理由。 |
| 10 | （补）verify 命令形态健全性 | **PASS** | 全计划零 `2>/dev/null \|\| echo` 吞错进比较、零 `^` 锚树形输出陷阱；硬计数（434 / 15 / 8 资产 / 7-7 digest / 互等 3）全部有出处（实测基线注记 + 28/35 期先例引文）；golden 冻结 17 行文件与「15 行全 OK」口径核对自洽（# 行被 sha256sum 静默忽略）；基线注记 @d626a738 在 d895cf4 复核全部成立（intervening 提交仅 planning 文档）。 |
| 11 | （补）引用路径卫生 | **PASS**（带 warning） | warning-W2：36-03 context 引 `v0.1.9-phases/29-legal/28-VERIFICATION.md`（实际 `v0.1.8-phases/28-legal/`——`v0.1.9-phases/` 下仅 29-bugcln/30-context7，实测）；T1 read_first `milestones/23-*/` glob 同类。两处均带内联更正「路径按 …实际目录」且引文（:141/:149-151/:164/:115）在实际路径逐字核对成立——缝合即可。 |
| 12 | （补）结构/frontmatter 完整性 + 上下文合规 | **PASS** | 三计划任务四要素齐备（files/action/verify/done；checkpoint 型仅 36-03 T1 且带 human-check）；must_haves（truths 用户可观测 / artifacts / key_links / prohibitions）+ coverage 三计划齐备；无 CONTEXT.md（Dimension 7 按 ROADMAP 锁定面核对：授权 2026-12-04 被裁定 g 保留、阶段注意四条逐条有落点（pub 不可撤回→T3 one-way+prohibition；pin 先于 pub→步 5 收据+⑦；只经工具→prohibition 2；红即停不进 tag→门→tag 双保险）、无 Deferred Ideas 混入；ROADMAP:721「不为演练制造真实失败/发布」= 36-03 prohibition 3）。 |

## Issues（结构化）

```yaml
issues:
  - plan: "36-02"
    dimension: dependency_correctness   # 同集内 verdict→precondition 缝合
    severity: warning
    required_property: "SI FAIL + 用户逐字裁定 override 的路径在 36-02 verdict 与 36-03 precondition 之间机械可通"
    description: "36-02 T3 门禁项 ⑨ 写「FAIL→RED，除非用户裁定 override 逐字入档可标 RED-user-override」，但 verdict 收据串枚举仅 GATE: PASS|RED，且 step 3 规定 RED→36-03 不启动；36-03 T2 precondition 要求「GATE: PASS 在档」。已裁定 override 后 verdict 标 RED-user-override 将使 36-03 T2 前置永不满足——计划自设的 override 出口在下游死锁。失败方向安全（封锁而非放行），主路径（SI PASS）不受影响。"
    task: 3
    fix_hint: "二选一并写成一句：用户逐字 override 使 ⑨ 记为 GREEN-with-annotation（verdict 仍 GATE: PASS，override 全文入档），或 36-03 T2 precondition 增列接受 GATE: RED-user-override 形态。"
  - plan: "36-03"
    dimension: context_compliance   # 引用路径卫生（stale path）
    severity: warning
    required_property: "<context> 与 read_first 的 @ 引用指向存在且 tracked 的文件"
    description: "36-03 context 引 `.planning/milestones/v0.1.9-phases/29-legal/28-VERIFICATION.md`——该目录不存在（实际 `.planning/milestones/v0.1.8-phases/28-legal/28-VERIFICATION.md`，:141/:149-151/:164 引文已在实际路径逐字核对成立）；T1 read_first `.planning/milestones/23-*/23-03-PLAN.md` 同类（实际 `v0.1.8-phases/23-vendor/`）。两处均带内联更正「路径按 …实际目录」，机器 @ 展开仍会失配。"
    fix_hint: "把两处路径改写为实测路径（28 期 VERIFICATION 与 23-03-PLAN 均在 v0.1.8-phases/ 下）。"
  - plan: "36-01"
    dimension: verification_derivation
    severity: info
    required_property: ":434 行内其余文本（SHA256SUMS 校验句 / sources tar.gz 句）的逐字保留有机械门"
    description: "T1 自动门 = wc==434 + --latest@433 + Stable release@434 + prerelease 计 0 + YAML-OK——整行替换 :434（丢失保留句）仍全过；唯一兜底是 done 的 git diff 人工复核。"
    task: 1
    fix_hint: "verify 增补一条 grep：`grep -n 'Verify downloads against SHA256SUMS' | grep -c '^434:'` == 1（或等价对 sources- 句锚定）。"
  - plan: "36-01"
    dimension: scope_sanity
    severity: info
    required_property: "每计划文件面与任务数在预算内"
    description: "files_modified 原始计数 11（>10 警戒线）：实质产品面 8 处单行级编辑 + SI-SAMPLE/VALIDATION 两份阶段证据文档 + example/pubspec.yaml（任务内还原、净零 diff）——非膨胀面，不要求拆分。"
    fix_hint: "无需行动；如要严格对齐阈值，可把净零临时文件移注 objective 而非 files_modified。"
  - plan: "36-01"
    dimension: scope_sanity   # estimate 置信
    severity: info
    required_property: "estimate 数字按其实际置信度呈现"
    description: "三计划 estimate.confidence = low 且理由如实（第二 SDK 采样无仓内执行先例；其余门全有 28/35 期同形先例）——数字不作精确宣称；本环境无 gsd_run estimate-check 工具，按任务/文件阈值人工核定通过。"
    fix_hint: "无需行动。"
  - plan: "36-02"
    dimension: verification_derivation
    severity: info
    required_property: "12 项清单分界注记与各项真实证据面一致"
    description: "T3 step 4 注记「{1,2,3,11,12}+SI 已在本门」——第 1 项的 publish 半边（7/7）在 36-02 只有干跑 publish=skipped 断言，7/7 实证落点在 36-03 T2 §3（T3 步 6 ① 引用闭合）；措辞可被误读为 publish 面已在门内。另 36-01 T2 对 mk/mkv 顶节用 -ge 1 守卫，未机械化「恰一节/顶节位」（动作文本 + T-36-04 + 28 期 self-check 形状兜底）。"
    task: 3
    fix_hint: "分界注记改为「{1 的构建半边,2,3,11,12}+SI 在本门；1 的 publish 半边与 4-10 在 36-03 T2/T3」；mk/mkv 守卫可加 -eq 1。"
```

## Concerns（裁定依据）

1. **W1（SI override 缝合）不为 blocker 的理由**：两条失败方向都安全——无裁定 FAIL 被三处前置挡死（不进 tag）；已裁定 override 若死锁也只是停下等下一轮裁定，不存在「未授权发布」。修正是行级澄清，不触动结构。
2. **检查点与 2026-12-04 授权的关系**：裁定 g 把检查点定位为「唯一呈报点」而非逐次 go 复辟——GATE: PASS 是授权触发条件，检查点呈报的是证据 + PROVISIONAL 确认（35-BASELINE §9 强制义务）+ 三残差知情。与锁定授权方向一致，不构成范围收缩。
3. **首跑无干跑先例的 REL-03 发布面**：干跑面只证构建腿与 workflow 装载，publish 语义（isPrerelease/isLatest）首证在 tag run——该残差已在检查点呈报项 (i) 显式登记，属诚实呈报而非缺口。
4. **SI 门值口径**：238.42 MiB（SI 严格读法）与 35-BASELINE :185 逐字一致；二进制读法保留对照列；单次采集 + 方差门槛不适用有 PATTERNS No Analog 指引背书。
5. **checker 复核本身零产品树触碰**：本文件为唯一写入；未运行任何构建/发布/安装面命令；gh 仅只读 run view。

## 偏离与说明

- 来文核对清单 8 项，返回报告要求 12 项核对表——按 8 项逐条裁定并补 4 项 checker 维度（scope sanity / verify 命令形态 / 引用路径卫生 / 结构与上下文合规），合计 12 行。
- 本环境无 `gsd_run` / `verify.plan-structure` 工具——结构核对手工执行（三计划 × 任务四要素 + frontmatter + must_haves/coverage 逐项核对）。
- gh run view 50307077566 实查 = in_progress（计划记载时点 in_progress 属实；success 分支未验，计划的「否则重跑」兜底已编码）。
- 提交仅含本文件（树上有大量与本次复核无关的 runtime state / untracked 面显式绕开）；**未 push**。

**Verdict: APPROVED-WITH-CONCERNS** — 可进入 `/gsd:execute-phase 36`；建议执行前由 planner 落 W1/W2 两处一行级缝合（可并入 36-02/36-03 执行期注记，不要求重发计划）。
