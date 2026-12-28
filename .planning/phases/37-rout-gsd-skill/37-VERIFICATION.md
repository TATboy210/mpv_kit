---
phase: 37-rout-gsd-skill
verified: 2026-12-28T10:06:21Z
status: passed
score: 12/12 must-haves verified
covered_files:
  - .claude/skills/mpv-kit-task-router/SKILL.md
  - .planning/REQUIREMENTS.md
  - .planning/ROADMAP.md
  - .planning/phases/37-rout-gsd-skill/37-01-PLAN.md
  - .planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW-DISPOSITION.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW-FIX.md
  - .planning/phases/37-rout-gsd-skill/37-SECURITY.md
  - .planning/phases/37-rout-gsd-skill/37-UAT.md
  - .planning/phases/37-rout-gsd-skill/37-VALIDATION.md
  - .planning/phases/37-rout-gsd-skill/COVERAGE.md
covered_digest: "v4:sha256:8507d47fc0588cf328806a24e8575f41381f32a5e0c0d1ee9c92db9efbe57af6"
behavior_unverified: 0
overrides_applied: 9
overrides:
  - must_have: "UAT 第 1 项：路由表执行者列 vs 工具事实（ROUT-01 语义面）"
    reason: "语义面人读项；编排者逐行读完 11 行并与 37-RESEARCH.md §Q1 矩阵比对，证据见 37-UAT.md 第 1 项"
    accepted_by: "编排者代为裁定（用户 2026-12-28 明确授权，原话「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 2 项：门 1 与条文逐条一致（ROUT-02）"
    reason: "条文一致性人读项；SKILL.md:47 与 ROADMAP.md:749 逐字节相同，四行停点表与 REQUIREMENTS.md:174 一致，「停点不自行放行」在 :47 与 :59"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 3 项：门 2 流程走查——#19022 样本（ROUT-03）"
    reason: "流程可执行性人读项；Phase 38 调研已在真实 bundle 上按七步对 #19022 实际走过一遍（探针 → 命中 → 三档标签 → file:line → 停点 (a)）"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 4 项：合规五项 + 测试卫生四项（ROUT-04、ROUT-05）"
    reason: "合规条文一致性人读项；五项 ↔ :98-:102、四项 ↔ :115-:118 一一对应；编排者另用 Read 回读 D:/PotPlayer/License.txt:513 确认禁止性原文"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 5 项：四个示例路由行 + ROUT-06 规则（ROUT-06 语义面）"
    reason: "样本行与 Phase 38 需求的一致性人读项；四行停点归属与 ROADMAP.md:839 / :841 / :843 一致，两条附则在 :136 / :138；ROADMAP.md:841 的外部不准确结转 Phase 38 定稿链"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 6 项：description 写清何时用（ROUT-01）"
    reason: "触发判断人读项；编排者复跑 skill-manifest，description 前 250 字符含何时用 / 每个阶段必读 / 路由四要素 / 两道门"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 7 项：六条 judgment 档禁令逐条裁定（含禁令 2 文本在提交 6fd7846 被编排者放宽的确认）"
    reason: "ADR-550 D4 的人裁项；六条全部 resolved：1、3、4、5、6 未违反；禁令 2 的升档项全部有 sha256 相符的留存原始输出，两处内部残留已在修订轮次 4 订正，文本放宽按用户授权确认有效——被约束方改写约束文本这一事实如实保留在反模式表"
    accepted_by: "编排者代为裁定（同一授权、同一原话）；用户可一句话推翻，推翻后回到 plan-phase --gaps"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 8 项：修订轮次 2、3、4 自查自决的确认"
    reason: "三轮自查自纠没有第 3 轮独立代码评审；每轮有逐条对应表与原始证据、17 条检查重跑全绿，轮次 3 的事实性主张经 verify-r3 逐条核对属实；作为已知边界如实记录"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
  - must_have: "UAT 第 9 项：ROUT-06 留痕示例的 MCP 复现"
    reason: "需要 code-review-graph MCP，验证者无法复现；编排者 2026-12-28 在增量更新图谱（head_matches_build true，构建点 b96c70d）后实跑 get_impact_radius_tool：5 个受影响文件 / unresolved_call_sites 1189 / unmatched_files 空，与 SKILL.md:151-163 一致——属编排者证据，非独立验证"
    accepted_by: "编排者代为裁定（同一授权、同一原话）"
    accepted_at: "2026-12-28T10:42:40Z"
re_verification:
  previous_status: human_needed
  previous_score: 12/12
  gaps_closed: []
  gaps_remaining: []
  regressions: []
deferred:
  - truth: "Phase 38 起的每个阶段都经它路由（Skill 的实际使用）"
    addressed_in: "Phase 38"
    evidence: "ROADMAP.md:779 与 :848 含「Phase 37 / Phase 38 / ROUT-06 / code-review-graph」锚点（验证器 grep）：Phase 38 的计划文档起就要带「路由」行，两道门在 Phase 38 第一次实际使用，改动前对保护面文件跑一次 code-review-graph 影响面查询并留痕。本阶段只交付机制（规则 + 四个样本行 + 本 PLAN 自身的路由行），机制已就位；实际使用只能在 Phase 38 规划时复核。"
human_verification:
  - test: "逐行读 SKILL.md「路由表」节，对照 37-RESEARCH.md §Q1 执行者矩阵（:96-:106）"
    expected: "11 行每行「执行者」与工具事实一致：凡需 code-review-graph / `gh` / Mimosa 的步骤执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作（ROUT-01）；路由表前言只把三件证据工具归编排者，没有「唯一持有 MCP 工具」的说法；「用法」第 4 条与「证据标注」节把执行者矩阵写成两层事实（定义文件层 VERIFIED = `tools:` 行未列三件证据工具；运行时层 CLAIMED = 授予因会话而异的编排者观察），没有任何一条 VERIFIED 陈述与 agent 定义文件相悖"
    why_human: "路由去向是否合理无法 grep，只能人读"
  - test: "对照 ROADMAP.md:749 与 REQUIREMENTS.md:174 逐条核对 SKILL.md「门 1」节"
    expected: "四个停点 (a)(b)(c)(d) 的编号、所属阶段与需求号逐字一致；呈报格式四段逐字为「问题 / 已核实事实 / 可选方案与后果 / 建议」；节内明写「停点不自行放行」，没有任何允许执行者或编排者自行通过停点的措辞（ROUT-02；禁令 1）"
    why_human: "条文一致性与「自行放行」措辞的判断需人读"
  - test: "拿 Phase 38 的 #19022 样本把 SKILL.md「门 2」清单走一遍"
    expected: "七步可照做：探针先行 → 命中才修（不复现也是结论）→ 三档标签 → file:line → 启动日复核 → 严格补丁阶梯（与 ROADMAP.md:747 逐字一致）→ 禁止掩盖；节内没有 sleep / retry / 重跑直到绿之类的处置，未实测项没有被写成 VERIFIED（ROUT-03；禁令 2、3）"
    why_human: "流程可执行性与证据标注的诚实度需人判断"
  - test: "对照 REQUIREMENTS.md:176-177 核对 SKILL.md「安全与合规路由」与「测试卫生路由」两节"
    expected: "合规五项（许可证 / PotPlayer 禁止逆向、脚本审查 + `python -I` + 不入库、下载隔离只读、Mimosa 不完整不称安全、`gh` 经代理）与卫生四项（真实 bundle、keep-open 规避先实测钉死、属性值断言、清理残留进程）无遗漏、无相悖表述；PotPlayer 行明确写 REA 不用于其任何二进制；Mimosa 行明确写结论不完整不得宣称项目安全；未实测项标 CLAIMED / UNVERIFIED（ROUT-04、ROUT-05；禁令 4、5、6）"
    why_human: "条文一致性需要人读；这三条是合规 / 安全禁令，机器只能查锚点"
  - test: "对照 ROADMAP.md:828-:829（Success Criteria 1–2）与 :839-:848（阶段注意全组；行号按 HEAD d512282 复测）核对 SKILL.md「示例路由行」节的四行与「ROUT-06 规则」节"
    expected: "四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911））；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）"
    why_human: "样本行与 Phase 38 需求是否一致需要结合上下文判断"
  - test: "运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符"
    expected: "前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）"
    why_human: "触发是模型判断，只能人看 description 是否说清何时用"
  - test: "逐条裁定 PLAN must_haves.prohibitions 的 6 条 judgment 档禁令（见正文「禁令核对」表；验证器非权威判断：禁令 1、3、4、5、6 未违反；禁令 2 仍待裁定——轮次 2 / 3 升档的 7 项前提现已全部有 sha256 相符的留存原始输出且内容相符，但禁令 2 的文本在提交 6fd7846 被编排者本人放宽，且 SKILL.md 内有两处标签 / 引用残留：:177 仍写 `sub.c:121-122`、:178 仍把 keep-open 规避效果列在 CLAIMED）"
    expected: "每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps（修复路径 = 先改 PLAN skill_text 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 → 重算 verification.fingerprint）"
    why_human: "judgment 档禁令没有 wired 强制检查，按 ADR-550 D4 不得被静默吸收进 passed；禁令 2 的文本被其约束对象放宽，放宽是否符合用户本意只能由用户确认"
  - test: "对编排者依用户 2026-12-28 原话「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」所做的修订轮次 2 与轮次 3 做确认：轮次 2 采纳 IN-08 / IN-09 / IN-10 并升档 6 项前提；轮次 3 回应上一轮验证者的 10 处不一致（改 :147 / :149、补留两份 U14 输出、原地更正 SUMMARY d 表与 VALIDATION / SECURITY 数字）；两轮都没有做第 3 轮独立代码评审"
    expected: "用户对以下各项逐项给出 accept / fix：(a) 轮次 3 的 4 处更正经验证器逐条回原始输出核对属实（计数 28 = 12 + 8 + 8；`dec_sub.c:537-542` / `sub.c:118-122` 源码机制；#18676 重载后三组读数；两份 U14 文件）；(b) 被改写的禁令 2 与 truth ROUT-05 / U37-5 文本（6fd7846）；(c) 残留：SKILL.md:177 的 `sub.c:121-122` 未与 :147 同步、SKILL.md:178 仍把已实测的 keep-open 规避效果列在 CLAIMED；SUMMARY:486「一律低 0.155 s」被同文件第 38 / 40 行反证；SKILL.md:149 把 15.0 s（两条字幕区间之外）与 3.0 s 并列为「重载后仍读空」；(d) 37-SECURITY.md:132 与 37-01-SUMMARY.md:570 称已在 37-UAT.md 第 7、8 项代为裁定，而该文件自 757a679 起未动、两项仍 [pending]。若 fix：先改 PLAN skill_text → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 → 重算 verification.fingerprint"
    why_human: "受约束的一方同时改了约束文本与被约束物，授权只是一句口头转述；验证器能核实证据文件与哈希、能指出残留，但不能替用户决定这些升档与自查自纠是否可接受"
  - test: "编排者用 code-review-graph 的 get_impact_radius_tool（scope packages/，changed_files = SKILL.md:154-160 留痕示例里的两份保护面文件）重跑影响面查询，与 SKILL.md:151-163 比对"
    expected: "数字一致（5 个受影响文件 / unresolved_call_sites 1189 / unmatched_files 为空）→ :151 / :177 的 VERIFIED 标签成立；若实跑不能确认，该标签须降为 CLAIMED 并回到禁令 2 的裁定；或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕"
    why_human: "需要 code-review-graph MCP；子 agent（含验证器）没有该工具，无法复现。编排者陈述已于 2026-12-28 两次复跑得到相同数字（37-UAT.md:99）——这是编排者证据，不是验证器的验证"
---

# Phase 37: ROUT GSD 任务路由 Skill 验证报告（verify-r3）

**阶段目标：** 项目内有一个任务路由 Skill，把「任务类型 → skill + agent + 工具 + 执行者」写成路由表，并内置「关键技术细节必须提问」与「先验证再修」两道门；Phase 38 起的每个阶段都经它路由，子 agent 没有 MCP 工具这一执行现实被显式处理，不再靠临场判断。
**验证时间：** 2026-12-28T10:06:21Z
**状态：** human_needed
**重新验证：** 是——第 3 次目标验证（重新生成；上一份报告针对提交 `0b52e76` 时的文件，status human_needed、12/12、9 条人工项、无 `gaps:` 节）

**验证环境：** 仓库 `D:\mpv_kit`，分支 `feat/mpv-master-upgrade`，HEAD `b96c70d`（阶段目录相对 HEAD 只有上一份 `37-VERIFICATION.md` 未提交的改动）。Git Bash；`gsd-tools.cjs` = `C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs`。SKILL.md 按用户裁定 U37-2 有意不入库（`git status --porcelain` = `??`，无提交历史，SUMMARY `commits: 0`）——本报告全部针对磁盘上的文件核验。验证器本会话为 `gsd-verifier`，工具集无任何 `mcp__*`（与 Skill 的运行时层陈述一致）。按派发约束：未运行任何 Flutter / Dart 测试，未启动图形程序，未启动 / 杀死任何进程，未改 37-UAT.md，只写了本报告与回执。

**本报告不是「项目安全」的结论：** Mimosa 的扫描结论不完整（`scanner_enobufs`），不宣称项目安全。

**模式说明：** Step 0 以既有报告是否含 `gaps:` 节判定模式——上一份报告无 `gaps:` 节，本次形式上为 INITIAL MODE；派发明言这是重新生成，故 must-haves 从 ROADMAP 现行 Success Criteria（`roadmap.get-phase 37`，5 条，与上一次相同）与**当前** PLAN frontmatter 从头重建，全部检查在验证器自己的进程里重跑；#3304 证据门为空操作。上一轮回执的 10 处「主张与原始证据不一致」逐条带入做回归核对（见「上一轮 10 处不一致的处置状态」）。

**与上一份报告相比的输入变化（验证器核实）：** 只多一个提交 `b96c70d`（修订轮次 3），改了 5 个已跟踪文件，全部在 `.planning/` 下。PLAN 的差异恰 3 行——`:113`（`skill_text` 前言追加轮次 3 说明）、`:262`、`:264`（= SKILL `:147`、`:149`）；围栏内五处逐字引文行（PLAN `:162`、`:191`、`:202`、`:224`、`:241`）未动；围栏前后都是 181 行。SKILL.md mtime 2026-12-28 17:36:55 +0800、提交 17:52:13 +0800，都晚于上一份报告的验证时间（17:17:27 +0800），所以轮次 3 的全部改动都是本次的新输入。**must_haves 文本本身在轮次 3 未变**（prohibition 2 与 truth ROUT-05 / U37-5 仍是 `6fd7846` 放宽后的措辞）。

## 目标达成

### 可观测真相

合并后的 must-haves = ROADMAP 的 5 条 Success Criteria（不可削减）+ PLAN frontmatter 12 条 truths（ROUT-01…06 与 SC 逐条重述；U37-1…U37-6 为追加项）。

| # | 真相 | 状态 | 证据 |
|---|-------|--------|----------|
| 1 | SC1 / ROUT-01：路由表对每类任务写明 skill + agent + 工具 + **执行者**；GSD 阶段 agent 没有 MCP 工具被显式处理；查询限定 `packages/`，FFI 边以源码直读为准 | ✓ VERIFIED | `SKILL.md:29-41`（7 列；表头 + 11 数据行，验证器逐行读过——MCP 步骤在 `:31`、`:32`、`:34`、`:35`、`:37`、`:38` 均写为编排者动作，执行器侧只有读源码 / 跑测试 / 写代码）；`:21` 用法第 4 条；`:27` 列含义「唯一**主动**运行三件证据工具……本机 Mimosa 插件钩子自动运行」；`:138` 附则 2；V-01 exit 0（manifest：`file_path` = `mpv-kit-task-router/SKILL.md`，triggers 5，`counts.skills` 5，`gsd_skills_installed` false）。执行者矩阵定义文件层由验证器重数：`C:\Users\REDACTED\.claude\agents` 36 个 `gsd-*.md`、`C:\Users\REDACTED\.zcode\gsd-core\agents` 36 个完整定义 + 29 个 `.compact.md`，`tools:` 全在第 4 行；完整定义两处各 11 个列有 `mcp__context7__*` 等 MCP（executor / planner / phase-researcher 在内）；**0 个**列出 code-review-graph / Mimosa / REA——与 `:177` 一致。4 个先例 skill 各引用 6 / 10 / 8 / 5 个不同 `*_tool`（`:177`「各引用 5-10 个」成立） |
| 2 | SC2 / ROUT-02：门 1 四个停点 + 呈报格式 + 停点不自行放行 | ✓ VERIFIED | `:47` 与 ROADMAP.md:749 剥离 `- ` / `> ` 后**逐字节相同**（285 字符，验证器 node 比对）；`:49-54` 停点表（SUBI-05 / MEM-06 / MEM-07 / REL-12）；`:59`「编排者与任何子 agent 都无权代替用户通过停点」；`:62-71` 四段模板；全文「自行放行 / 通过」只出现在禁止句（`:47`、`:59`、`:70`）；V-05 n=13 |
| 3 | SC3 / ROUT-03：门 2 七步清单 + 严格补丁阶梯逐字 + 禁止掩盖 | ✓ VERIFIED | `:77` ≡ ROADMAP.md:748（210 字符）；`:87` 是 ROADMAP.md:747 的逐字前缀（262 / 365 字符，止于「④ libass 层只调旋钮 + 文档。」；其余 103 字符 = PATCH-DRIFT 一句，`:85` 的说明属实）；`:81-90` 七步；`:90` 的「不得用 sleep / retry / 重跑直到绿」与 ROADMAP.md:756 逐字相同，「唯一可行的「修复」是 sleep / retry / 重跑直到绿」在 ROADMAP.md:763 逐字存在；全文 sleep / retry / 重跑只出现在禁止句（`:90`、`:120`）与「重跑并重新留痕」（`:151`，指重跑影响面查询）；V-12 n=21 |
| 4 | SC4 / ROUT-04：安全与合规路由五项 | ✓ VERIFIED | `:98-103` 六行覆盖五项 + 外部代码入库；`:98`「REA 不用于任何 PotPlayer 二进制」；`:99` 的 `REQUIREMENTS.md:164` 回读 = 裁定 ⑧（含 `python -I`）；`:101` 两种机制结论不完整时都「**不得宣称项目安全**」；`:102` 代理 `127.0.0.1:7897` 且要求同一条 Bash 命令里 `export`；V-05b n=12 |
| 5 | SC5 / ROUT-05：测试卫生路由四项 | ✓ VERIFIED | `:109` ≡ ROADMAP.md:754（294 字符）；`:115-118` 四行。轮次 2 / 3 升为 VERIFIED 的四项经验证器对回原始输出**全部成立**：`:115` hook 子目录（probe-all 第 2 行 `resolvedPath` 落在 `build/v0.1.10/windows-x64/lib`）；`:116` keep-open（第 3 行 `pauseSetAfterMs: 388`；第 4 行 `keep-open-pause: no` 时 `pauseSetWithin4s: no`）；`:117` `vo=null` 暂停态 `sub-text`（第 6–9 行 3 / 0 / 3 / 3 行；第 5 行 `selected: true`）；`:118` 清理命令——**本轮补齐**：`u14-rerun-20261228.out`（4 个假进程 = 3 匹配 + 1 无关；选出 6 个 PID = 3 × `dart.exe` 启动器 + `dartvm.exe` 子进程；`KILLED 23640,42096,32252,2372,44252,29376`；dart 族 23 → 17；无关进程 36484 / 9256 存活）与 `u14-taskkill-20261228.out`（Git Bash 下 `taskkill //PID 44244 //T //F` → exit 0，父子均终止，旁观进程存活，19 → 17；第 [4] 段如实保留了一次尾逗号失败）；harness `u14_cleanup_test.ps1:7-13` = `Get-CimInstance Win32_Process` 按 `CommandLine` 过滤 → `Stop-Process -Id … -Force`。仍为 CLAIMED 的断言配方与 `:179` 的 3 项 UNVERIFIED 原样保留 |
| 6 | SC5 / ROUT-06：ROUT-06 规则 + 两条附则 + 四个 Phase 38 示例行 + 留痕示例；本 PLAN 自带路由行 | ✓ VERIFIED | `:126` ≡ ROADMAP.md:755（308 字符）；`:128` 规则；`:132-134` 落地写法；`:136` / `:138` 附则；`:146-149` 四行（10 列；SUBI-01 / #19022 / #16580 / #18676；停点归属与 ROADMAP.md:839、:841、:843 一致，锚点由 V-12 复核）；`:151-163` 留痕示例；`37-01-PLAN.md:300-307` 本计划自身的两条路由行；V-06 表头 1 + 数据行 4。**留痕示例「编排者实跑」验证器无法复现**（无 MCP）——人工项 9 |
| 7 | U37-1：文件存在，`name` = 目录名 `mpv-kit-task-router` | ✓ VERIFIED | V-00 exit 0；`SKILL.md:2`；目录下只有 SKILL.md 一个文件；占位目录名 `gsd-task-router` 在 SKILL.md 出现 0 次 |
| 8 | U37-3：frontmatter 恰两个键（单行双语 `description` ≤ 1024）；第 0 列 5 行 `TRIGGER when:`；中文正文 + 英文括注标题 | ✓ VERIFIED | V-02 exit 0（description 值 561 字符，验证器 manifest 实测）；`^TRIGGER when:` 5 行、带缩进 0 行；9 个二级章节、8 个带英文关键词（V-03 n=8） |
| 9 | U37-2：LOCAL-ONLY；SUMMARY 记 `commits: 0` 并写明原因 | ✓ VERIFIED | V-07 exit 0（验证器原始输出：ls-files `[]` / status `?? .claude/skills/mpv-kit-task-router/SKILL.md` / 暂存区 0 个文件 / `git log -- .claude/skills` 0 行）；`37-01-SUMMARY.md:15` 带原因注释 |
| 10 | U37-5：保护面只读 + 停点 (c)；PotPlayer 禁逆向；Mimosa 不称安全；标签如实；执行者矩阵两层陈述；所引行号仍指向条文；与 `skill_text` 逐字节一致 | ✓ VERIFIED（附 ⚠️ 两处内部残留，见反模式表与人工项 7 / 8） | `:33`、`:98`、`:101`；V-12 n=21、V-12b n=17；**V-13 exit 0——验证器实测 SKILL.md 181 行 / 36,329 字节 / sha256 `a3df2ff6c3ff215b6012b484ea68b3fd022c8c86a9907b6c8837e8a82ff79540`，与工作区 PLAN 围栏、提交 `b96c70d` 的 PLAN 围栏 sha256 相同**（`0b52e76` 的围栏 = `cac6df11…`，即轮次 2 版本，与上一份报告所记一致）；首 3 字节 `2d 2d 2d`、末 3 字节 `80 82 0a`、CR 计数 0。Skill 内每条标 VERIFIED 的 `path:line` 验证器逐行回读全部相符（见 Data-Flow 表）。轮次 3 的两处更正经验证器回原始输出核对属实（计数 28、源码机制）；轮次 2 / 3 升档的 7 项前提现在全部有 sha256 相符、内容相符的留存输出。**残留**（不使任何陈述为假）：`:177` 仍写 `sub.c:121-122`（`:147` 已改为 `118-122`，同一机制两处引用不同步）；`:178` 仍把「`keep-open-pause: no` 的规避效果」列在 CLAIMED，而 `:116` 标 VERIFIED、`:179` 又把它列为「已升档」——同一事实落在两档 |
| 11 | U37-4：`packages/`、`native/`、`.github/` 相对 29a03a9 零 diff；四个保护路径无改动；本阶段只新建 SKILL.md | ✓ VERIFIED | V-08 exit 0（三子句原始输出全空）；`git diff --name-only 29a03a9 HEAD` = 17 个文件，`.planning/` 之外 0 个；`.planning/` 下未跟踪的非宿主文件只有 Phase 38 的 38-01…38-06-PLAN.md 草稿与一个 research 缓存 JSON（验证器按 mtime ≥ 阶段起点 2026-12-27 21:27 逐一筛出，均不属本阶段交付物），另有宿主状态 `.planning/todos/pending/.mimosa/` 下的一个 hook-state 文件；产品目录下的未跟踪文件只有宿主状态（`.claude/`、`.mimosa/`） |
| 12 | U37-6：`autonomous: true`、无中途检查点、6 项人工审阅集中在阶段末、常规选择记为显式假设 | ✓ VERIFIED | `37-01-PLAN.md:9`；两个任务类型 = tracer / auto，`checkpoint` 任务 0 个；`:431-460` 6 个 `<human-check>`（均未预填裁定）；`:519-543` probe_receipt 6 条显式假设；`.planning/config.json` `workflow.human_verify_mode = "end-of-phase"`、未设 `code_review_point`（默认 `execute:post`，`capability-registry.cjs:1051-1058` 回读） |

**得分：** 12/12 条真相已验证（0 条 present, behavior-unverified）

本阶段为纯文档交付，truths 均为文档内容陈述，经「逐字节比对 + 逐行回读 + 确定性检查 + 留存证据核对」核实；没有状态迁移 / 取消 / 清理类不变量，故 `behavior_unverified = 0`。Reliance check：各 VERIFIED 结论依赖的前提要么由门显式建立（V-12 / V-12b 每次运行复核行号锚点；V-07 / V-08 复核 git 状态；V-13 复核字节一致），要么在陈述内写明路径与日期。Truth 5 / 10 中升档项依赖「留存输出确为真实 bundle 所跑」——该前提由输出自身的 `mpv-version` = `mpv v0.42.0`、`ffmpegVersion` = 8.1.3、`resolvedPath` 与磁盘上存在的 hook 缓存目录共同支撑；两份 U14 输出依赖「harness 所选即 Skill 所写配方」——由 harness 源码 `u14_cleanup_test.ps1:7-13` 逐行可见支撑。没有无可命名前提的巧合，`coincidental_reliance_items` 为空。

### 延后项

| # | 条目 | 承接阶段 | 证据 |
|---|------|---------|------|
| 1 | Phase 38 起的每个阶段都经它路由（Skill 的实际使用） | Phase 38 | ROADMAP.md:779「38 硬依赖 37……两道门在 Phase 38 第一次实际使用」、:848「路由：本阶段经 Phase 37 Skill……改动前对两份保护面文件跑一次 code-review-graph 影响面查询并留痕」（验证器 grep 两行的 Phase 37 / Phase 38 / ROUT-06 / code-review-graph 锚点）。本阶段交付机制，机制已就位；实际使用只能在 Phase 38 规划时复核。按派发约束未读 Phase 38 计划文件，不为其提供旁证 |

Skill 自身列出的 UNVERIFIED 项（#16580 的 `secondary-sid` 观测点、HARD 更新选项清单、内存测量命令）是本阶段**如实标注的输出**，不是本阶段缺口——Skill 明写由 Phase 38 / Phase 41 计划钉死。

### Advisory (New Scope, Unevidenced)

本次按 Step 0 判为 INITIAL MODE，#3304 证据门为空操作；为免「未检」与「检过且干净」混淆，如实记录：Step 7 在本轮**没有**产生任何 🛑 Blocker，也没有需要降级为 Advisory 的发现。上一份报告之后被改动的文件（PLAN、SUMMARY、REVIEW-FIX、SECURITY、VALIDATION，均在 `b96c70d`）与 SKILL.md 全部重新扫描，结果见「反模式」。

### 必需制品

| 制品 | 期望 | 状态 | 详情 |
|----------|----------|--------|---------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 路由表 + 门 1 + 门 2 + 安全合规 + 测试卫生 + ROUT-06 规则 + 四个示例行 + 证据标注；LOCAL-ONLY；min_lines 150；contains "Routing Table" | ✓ VERIFIED | L1 存在：V-00 exit 0；L2 实质：181 行（≥ 150），无 TBD / FIXME / XXX / TODO / HACK / PLACEHOLDER（验证器扫描），`verify.artifacts` `all_passed: true`、`issues: []`（验证器复跑，exit 0）；L3 接线：`skill-manifest --skills-dir .claude/skills` 列出它（V-01 exit 0），PLAN 任务 2 的 `read_first` 第一项引用它（`37-01-PLAN.md:402`）；LOCAL-ONLY：V-07 exit 0 |

### 关键链接验证

| 起点 | 终点 | 路径 | 状态 | 详情 |
|------|----|-----|--------|---------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | `.planning/REQUIREMENTS.md` | Skill 各节引用 ROUT-01…ROUT-06（REQUIREMENTS.md:171-178），pattern `ROUT-0[1-6]` | ✓ WIRED | `verify.key-links` verified: true（Pattern found in source）；验证器回读：`:45`、`:94`、`:107` 各点名 ROUT-02 / ROUT-04 / ROUT-05；`REQUIREMENTS.md:164` / `:18` / `:22` / `:23` 的引用逐一命中（V-12b） |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | `.planning/ROADMAP.md` | 门 1 / 门 2 / ROUT-06 规则节逐字引用（ROADMAP.md:747-755），pattern `ROADMAP\.md:749` | ✓ WIRED | `verify.key-links` verified: true；验证器逐字节比对五处引文（`:47`↔`:749`、`:77`↔`:748`、`:87`↔`:747` 至 ④、`:109`↔`:754`、`:126`↔`:755`）全部相同；V-12 n=21 |

`verify.key-links` 输出：`all_verified: true`，2/2（验证器复跑，exit 0）。

### 数据流追踪（Level 4）

纯文档交付物，不渲染动态数据，Level 4 的「DB / fetch / 静态回退」词汇不适用。等价检查 = 把 Skill 内每条标 VERIFIED 的 `path:line` 事实回读原文件，并把轮次 2 / 3 升档的实测项对回留存原始输出（五份输出的 sha256 与行数经验证器 `sha256sum` / `wc -l` 实测，与 `37-01-SUMMARY.md:459` 所记逐一相同；三份探针脚本的 sha256 与 `:464` 所记相同）：

| 制品 | 事实（Skill 标 VERIFIED） | 来源 | 相符 | 状态 |
|----------|--------------------------|------|------|--------|
| SKILL.md:116 / :177 | keep-open 在 EOF 置用户 pause 标志的机制 | `native/mpv/player/playloop.c:163-168`（`set_pause_state(…, bool user_pause)`）、`:990-1011`（`handle_keep_open`，`opts->keep_open_pause` 为真时 `set_pause_state(mpctx, true)`） | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | 「pause 晚约 0.4 s（音频输出排空）」 | `playloop.c:1005-1008`（`if (mpctx->ao && ao_is_playing(mpctx->ao)) return;` 之后才置 pause）+ `probe-all-20261228.out` 第 3 行 `pauseSetAfterMs: 388` | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | 选项定义与默认值 | `native/mpv/options/options.c:628-632`（`keep-open` OPT_CHOICE + `keep-open-pause` OPT_BOOL）、`:1074`（`.keep_open_pause = true`） | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | 本库默认 | `packages/mpv_kit/lib/src/player/player.dart:129`（`'keep-open': 'yes'`）、`worker_options.dart:41`（`'keep-open': 'always'`） | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | `core-idle` 属性语义 | `native/mpv/DOCS/man/input.rst:2625-2632`（「it's only ``no``/false if there's actually video playing」） | ✓ | ✓ FLOWING |
| SKILL.md:115 / :177 | 真实 bundle 的 CI 权威写法 | `.github/workflows/flutter-plugin.yml:81-104`（`MPV_KIT_LIBMPV_PATH` → `GITHUB_ENV`、lib 目录 → `GITHUB_PATH`、`MPV_KIT_REQUIRE_LIBMPV=1`）、`native-verify.yml:472-478`、`README.md:89-101`（含 POSIX PATH 说明） | ✓ | ✓ FLOWING |
| SKILL.md:115 / :177 | hook 缓存子目录名（轮次 2 升档） | `probe-all` 第 2 行 `resolvedPath` = `…/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll` | ✓ | ✓ FLOWING |
| SKILL.md:116 | keep-open 规避效果（轮次 2 升档） | `probe-all` 第 3–4 行（默认 `pauseSetAfterMs: 388`；`keep-open-pause: no` 时 `pauseSetWithin4s: no`、`pauseSettled: no`） | ✓ | ✓ FLOWING（验证器未重跑）；**但 `:178` 的 CLAIMED 清单仍列同一事实**（见反模式表） |
| SKILL.md:117 / :177 | `vo=null` 暂停态 `sub-text`（轮次 2 升档） | `probe-all` 第 5–9 行（3.0 / 8.0 / 1.0 / 3.0 s → 3 / 0 / 3 / 3 行；`selected: true`） | ✓ | ✓ FLOWING（验证器未重跑） |
| SKILL.md:117 / :177 | golden 只守渲染器状态机 | `native/tests/video_renderer_golden_sw.cc:1-15`（fake libmpv，「neither linked nor loaded」）、`native/tests/golden/sw.txt:8-21`（行型词表，无字幕行型） | ✓ | ✓ FLOWING |
| SKILL.md:147 / :177 | 内嵌轨 HARD 更新丢同屏重叠行（轮次 2 升档） | `probe-mkv-20261228.out`：`embedded_ass.mkv` / `embedded_srt.mkv` × seek / play / far / neareof 共 8 次，3 行 → 1 / 1 / 0 / 0 行；`cache-end` 4.202780045 | ✓ | ✓ FLOWING（验证器未重跑） |
| SKILL.md:147 | **「外挂 ASS / SRT 共 28 条记录全部不复现（12 次 HARD 改写、8 条交替写入、8 条对照）」（轮次 3 更正）** | `probe-all` 第 10–37 行——验证器 node 逐条解析：total 28、A+N 12、B 8、C 8、`hit:false` 28/28；8 个 sample × mode × variant 组合各在（overlap/seek/ass 5、其余 7 组各 3）；A+N 的 `sub-delay` 取值 0 / 0.5 / -0.29 | ✓ 逐条相符 | ✓ FLOWING（上一轮的「16 次」已解决） |
| SKILL.md:147 | **源码机制（轮次 3 更正）：「HARD 更新清掉预装标记（`dec_sub.c:537-542`），字幕 demuxer 已读到末尾时从头重读（`sub.c:118-122`，仅 `fully_read` 时发生）」** | `native/mpv/sub/dec_sub.c:537-542` = `if (flags & UPDATE_SUB_HARD) { … sub->preload_attempted = false; }`（赋值在 `:541`）；`native/mpv/player/sub.c:118-122` = `if (track->demuxer->fully_read && sub_can_preload(dec_sub)) { demux_seek(track->demuxer, 0, 0); sub_preload(dec_sub); }`（条件 `:118`、`demux_seek` `:121`、`sub_preload` `:122`） | ✓ 两处逐行相符 | ✓ FLOWING（上一轮第 4 处在 `:147` 已解决；`:177` 仍写 `121-122`，见反模式表） |
| SKILL.md:147 / :177 | 命中后一次 seek 恢复、播放中自愈、`sub-reload` 只对外挂轨有效 | `probe-recipes-20261228.out` 第 2 行（`nudge_3.01_then_3.0: 3`、`seek_0_then_3: 3`、`sid_no_then_1` 3 行、前后 seek 各 3；`play_0.6s` / `hard_toggle_again` / `sub_delay_0.001` / `sub_visibility_toggle` 仍 2 行）、第 3 行（`g4_after_play_through` 3 行 @12.767 s）；`probe-mkv` 每条内嵌轨的 `sub-reload` 步均 `error running command`；`input.rst:749-753`「Works on external subtitle files only」 | ✓ | ✓ FLOWING（验证器未重跑） |
| SKILL.md:149 / :177 | **#18676 观测点（轮次 3 改写）：「`sub-reload` 后 seek 到 9.0 s 读回 8.0 / 12.0，但重载后 seek 到 3.0 s / 15.0 s 仍读空——「每次 seek 后都要重载」是待 38-03 钉死的处置假设」** | `probe-all` 第 63–66 行：重载 `afterReload {8,12}`；seek 3.0 → `{null,null}`；seek 15.0 → `{null,null}`；seek 9.0 → `{8,12}`。`sd_lavc.c:613`（`get_times`）、`demux_lavf.c:809`（`sh->image = true`）、`command.c:2159`（`image` 属性）回读相符；第 48 行 PGS 轨 `image:false`、`codec: hdmv_pgs_subtitle` | ✓ 读数相符；15.0 s 的「读空」是区间外正常（见反模式表） | ✓ FLOWING（上一轮第 3 处已解决：措辞已降为假设） |
| SKILL.md:118 | **清理命令（轮次 3 补证）** | `u14-rerun-20261228.out`（第 3–6 行 4 个假进程；第 8–13 行 6 个 PID；第 22 行 `KILLED 23640,42096,32252,2372,44252,29376`；第 14 / 23 行 TOTAL 23 → 17；第 42–43 行无关进程 36484 / 9256 存活）；`u14-taskkill-20261228.out`（第 9–12 行 `taskkill //PID 44244 //T //F` → 两行 SUCCESS、exit 0；第 8 / 16 行 TOTAL 19 → 17；第 17–29 行保留尾逗号失败；第 34 行回到 15）；harness `u14_cleanup_test.ps1:7-13` | ✓ 输入 + 输出齐 | ✓ FLOWING（上一轮第 2 处已解决） |
| SKILL.md:35 / :177 | 代码评审运行点 | `capability-registry.cjs:1051-1058`；`.planning/config.json` 无该键 | ✓ | ✓ FLOWING |
| SKILL.md:37 / :177 | `secure-phase` 挂载点 verify:post | `capability-registry.cjs:3991-3993`、`:5127-5129` | ✓ | ✓ FLOWING |
| SKILL.md:39 / :177 | `gsd_run` 须自带启动器 | `agent-skills-bootstrap.md:39-40` | ✓ | ✓ FLOWING |
| SKILL.md:18 / :133 / :177 | `read_first` 只存在于任务块 | `phase-prompt.md:70-86`（`<read_first>` 在 `:73` 与 `:86`，均在 `<task>` 块内） | ✓ | ✓ FLOWING |
| SKILL.md:37 / :101 / :177 | 本机 Mimosa 插件钩子自动运行 | `…/mimosa/1.0.4/hooks/hooks.json:4-37`（PreToolUse `Edit\|Write\|MultiEdit` 扫描）；Bash Git 门禁在同一文件的 PostToolUse `:54-68`（不在所引 `:4-37` 内——见反模式表，轻微）；派发约束亦证实本机经 Bash 写源码会被拦截 | ✓ | ✓ FLOWING |
| SKILL.md:177 | 执行者矩阵定义文件层 | `gsd-*.md` 定义文件 | ✓（36 / 36+29 / 11 / 11 / 0，验证器重数） | ✓ FLOWING |
| SKILL.md:32 / :177 | 4 个先例 skill 全靠 MCP 工具 | `.claude/skills/{debug-issue,explore-codebase,refactor-safely,review-changes}/SKILL.md`（不同 `*_tool` 6 / 10 / 8 / 5） | ✓ | ✓ FLOWING |
| SKILL.md:151-163 / :177 | ROUT-06 留痕示例（5 个受影响文件 / `unresolved_call_sites` 1189） | code-review-graph MCP | 验证器无法复现（无 MCP）；编排者陈述 2026-12-28 两次复跑数字相同（`37-UAT.md:99`、`:101`） | ⚠️ STATIC（带日期与执行者；人工项 9） |

### 行为抽查

纯文档阶段无可执行入口（Step 7b 按规则可跳过）。作为可运行证据，验证器在 HEAD `b96c70d` 用 `node` 从 PLAN 的 `<automated>` 标签原样取出 17 条确定性检查（恰 17 条，PLAN `:345`–`:381`、`:419`–`:428`；只去掉行尾的 `# [HEAD=…]` 注释），逐条交给 `bash -c` 在自己的进程里运行，末尾追加 `; echo "exit=$? n=${n:-}"`：

| 行为 | 命令 | 结果 | 状态 |
|----------|---------|--------|------|
| V-00 文件存在 | `test -f .claude/skills/mpv-kit-task-router/SKILL.md` | exit 0 | ✓ PASS |
| V-01 manifest 列出（triggers ≥ 5） | `node gsd-tools.cjs skill-manifest --skills-dir .claude/skills \| node -e …` | exit 0（triggers 5、`counts.skills` 5、`gsd_skills_installed` false） | ✓ PASS |
| V-02 frontmatter 四行 | `node -e …`（`---` / `name` / `description` ≤ 1024 / `---`） | exit 0（description 值 561 字符） | ✓ PASS |
| V-03 8 个带英文关键词的二级标题 | `for h in 'Routing Table' … 'Evidence Labels'; do grep -q "^## .*$h" …` | n=8，exit 0 | ✓ PASS |
| V-04 路由表四列 ≥ 11 行 | `awk '/^## .*Routing Table/…' && grep -q '^| .*Skill.*Agent.*Tool.*Executor' …` | exit 0（表头 + 11 数据行） | ✓ PASS |
| V-05 门锚点 13 个 | `for t in SUBI-05 … UNVERIFIED; do grep -qF -- "$t" …` | n=13，exit 0 | ✓ PASS |
| V-05b 合规 / 卫生 / ROUT-06 锚点 12 个 | `for t in 'python -I' … Recommendation; …` | n=12，exit 0 | ✓ PASS |
| V-06 四个样本行 | `awk '/^## .*Worked Examples/…' && test … -ge 4 && …` | n=4，exit 0 | ✓ PASS |
| V-11a 外部接入检测器 | `node …/lib/api-coverage.cjs --json < SKILL.md \| node -e …` | exit 0（detected=false） | ✓ PASS |
| V-11b 假设变更检测器 | `node …/lib/assumption-delta.cjs --json < SKILL.md \| node -e …` | exit 0（detected=false） | ✓ PASS |
| V-12 ROADMAP 行号锚点 21 个 | `awk 'NR==744 && /^\*\*[^*]+\*\*$/' … && for p in '746 run_all.sh' … '774 不可约地板' … '847 keep-open-pause'` | n=21，exit 0 | ✓ PASS |
| V-12b 其他文档行号锚点 17 个 | `for p in '.planning/REQUIREMENTS.md 22 mock' … 'native/mpv/DOCS/man/input.rst 749 sub-reload' '.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md 459 27f5b046'` | n=17，exit 0 | ✓ PASS |
| V-13 与 `skill_text` 逐字节一致 + LF / 无 BOM / 单个结尾换行 | `diff <(tr -d '\r' < 37-01-PLAN.md \| awk '/^````markdown$/…') <(tr -d '\r' < SKILL.md) && node -e …` | exit 0；首 3 字节 `2d 2d 2d`、末 3 字节 `80 82 0a`、CR 计数 0 | ✓ PASS |
| V-07 local-only | `git ls-files` 空 && `git status --porcelain` `??` && 暂存区不含 && `git log -- .claude/skills` 空 | exit 0（四项原始输出见真相 9） | ✓ PASS |
| V-08 零产品 diff | `git diff --name-only 29a03a9 -- packages native .github ':(exclude)**/.claude/**'` 空 && 非宿主未跟踪为空 && 四保护路径 diff 空 | exit 0（三子句全空） | ✓ PASS |
| V-09 制品门 | `node gsd-tools.cjs query verify.artifacts 37-01-PLAN.md` | `all_passed: true`，exit 0 | ✓ PASS |
| V-10 封存门 | `node gsd-tools.cjs check api-coverage.verify-pre 37 --raw` | `"block": false`，含 `matrix not required`，exit 0 | ✓ PASS |
| 五处「逐字」引文 | node 剥离 `> ` / `- ` 后比对 | 四处逐字节相同（285 / 210 / 294 / 308 字符）+ 一处逐字前缀（262 / 365） | ✓ PASS |
| 修订范围（轮次 3） | `git diff -U0 0b52e76 b96c70d -- 37-01-PLAN.md` | 恰 3 行：`:113`、`:262`、`:264`（围栏内 = SKILL `:147`、`:149`）；五处引文行未动；围栏 sha256 `0b52e76` = `cac6df11…`、`b96c70d` = `a3df2ff6…` = 磁盘 SKILL.md | ✓ PASS |
| 证据文件完整性 | `sha256sum` + `wc -l` 五份输出 + 三份探针脚本 | `probe-all` 67 行 `27f5b046…`、`probe-mkv` 12 行 `4c74807b…`、`probe-recipes` 4 行 `fda55033…`、`u14-rerun` 43 行 `5fcc7db3…`、`u14-taskkill` 34 行 `077f5b65…`；脚本 `4734ecd9…` / `4953fbc1…` / `d33a4bd1…`——与 SUMMARY `:459` / `:464` / `:590-591` 所记逐一相同；`.planning/tmp/` 由 `.gitignore:12` 忽略 | ✓ PASS |
| 「28 条」构成 | node 逐条解析 `probe-all` 第 10–37 行 | total 28 = A+N 12 + B 8 + C 8；hit≠false 0 条 | ✓ PASS |
| 决策覆盖门 | `gsd_run query check.decision-coverage-verify` | `skipped: true, reason: CONTEXT.md missing` | N/A |
| 提交链 | `git cat-file -t` 对 b96c70d / 0b52e76 / 6fd7846 / c2dfa1d / 3a724cc / 37d7f15 / 29a03a9 / d512282 / 2262e2d / 8873888 | 全部为 commit | ✓ PASS |

17/17 exit 0。SUMMARY「修订轮次 3」h 项所记（17/17 exit 0；V-12 n = 21、V-12b n = 17；181 行 / 36,329 字节 / sha256 `a3df2ff6…`）与验证器独立复跑一致，但本结果为验证器自己的进程所得，不引用任何人的陈述。SUMMARY 自述「V-12 / V-12b 扩展后的变异实测未重做」「第 3 轮独立代码评审没有做」属实——验证器同样没有重做变异实测（不在本次派发范围内，如实记录）。

### 探针执行

| 探针 | 命令 | 结果 | 状态 |
|-------|---------|--------|------|
| （无） | 阶段目录内 `probe-*.sh` 引用 → 0；`.planning/tmp/p38/probe0`、`probe1` 下的 Dart 探针 = 编排者 Phase 38 规划期的实测脚本（不入库、不属本阶段交付物） | 无声明探针 | N/A |

PLAN 的 `<probe_receipt>` 是规划期的 Spec-less 边界探针回执（6 条显式假设），不是可执行探针。编排者的真实 bundle 探针与 U14 进程清理配方按派发约束**不重跑**，只核对其留存输出的哈希、行数与内容（见 Data-Flow 表）。

### 需求覆盖

| 需求 | 来源计划 | 描述 | 状态 | 证据 |
|-------------|------------|-----------|--------|----------|
| ROUT-01 | 37-01-PLAN | 路由表 = 任务类型 → skill + agent + 工具 + 执行者；子 agent 无 MCP 显式处理；查询限定 `packages/`；FFI 边读源码 | ✓ SATISFIED（语义面待人工签核，项 1 / 6） | 真相 1 证据；`:21`、`:27`、`:138` |
| ROUT-02 | 37-01-PLAN | 「关键技术细节必须提问」门：四个停点 + 呈报格式 | ✓ SATISFIED（人工签核，项 2） | 真相 2 证据 |
| ROUT-03 | 37-01-PLAN | 「先验证再修」门：探针 → 命中才修 → 三档标签 → `file:line` | ✓ SATISFIED（人工签核，项 3） | 真相 3 证据 |
| ROUT-04 | 37-01-PLAN | 安全与合规路由五项 | ✓ SATISFIED（人工签核，项 4） | 真相 4 证据 |
| ROUT-05 | 37-01-PLAN | 测试卫生路由四项 | ✓ SATISFIED（人工签核，项 4 / 7 / 8） | 真相 5 证据 |
| ROUT-06 | 37-01-PLAN | ROUT-06 规则 + 影响面查询留痕 | ✓ SATISFIED（人工签核，项 5 / 9） | 真相 6 证据 |

**孤儿检查：** REQUIREMENTS.md:414-419 把且仅把 ROUT-01…ROUT-06 映射到 Phase 37（Complete、`[x]`——编排者记账，UAT 仍 pending，见反模式表）；全文件的 `**ROUT-0N**` 标识恰为这 6 个（每个出现 2 次：定义 + 映射），没有其他 ID 指向本阶段——无孤儿。PLAN `requirements:` 字段（`:10`）列出全部 6 个；SUMMARY `requirements-completed`（`:45`）同为 6 个；阶段目录只有一个 PLAN。

### 测试质量审计

不适用——本阶段无测试文件、无需求关联测试（纯文档阶段）。禁用测试 / 循环测试 / 断言强度均无对象。

### 决策覆盖

`check.decision-coverage-verify` 返回 `skipped: true, reason: CONTEXT.md missing`——本阶段无 CONTEXT.md，无决策可核；用户锁定决策 = U37-1…U37-6，落实位置在 `37-01-PLAN.md:68-79` 逐条可见，且各自对应一条 truth（7–12）。

### 反模式

债务标记扫描（TBD / FIXME / XXX / TODO / HACK / PLACEHOLDER）：SKILL.md、37-01-PLAN.md、37-01-SUMMARY.md、37-REVIEW.md、37-REVIEW-FIX.md、37-REVIEW-DISPOSITION.md、37-VALIDATION.md、37-SECURITY.md、COVERAGE.md、37-UAT.md 均 0 命中。ROADMAP.md 的 12 处 `**Plans**: TBD` 全部早于本阶段（基线 29a03a9 有 13 处，本阶段反而消掉 1 处、未新增）——非本阶段债务，不触发债务标记门。

| 文件 | 行 | 模式 | 分级 | 影响 |
|------|----|-------|--------|------|
| `.claude/skills/mpv-kit-task-router/SKILL.md`（正本 `37-01-PLAN.md:292`） | 178 vs 116 / 179 | **内部标签残留（本轮新发现）**：`:178` CLAIMED 清单仍列「`keep-open-pause: no` 的规避效果（ROADMAP.md:847「探针前提先钉死」）」，而 `:116` 把同一事实标为「规避效果【VERIFIED · 编排者 2026-12-28 在真实 bundle 实测…】」、`:179` 又把它列入「已由编排者实测升档的项……见上两档」。按 `:172` 的定义，CLAIMED = 「本轮未独立复核」——该事实已由 `probe-all` 第 3–4 行实测，`:178` 的标签已不成立。方向是保守（低标），不是抬价 | ⚠️ Warning | 同一事实落在两档，Skill 自身的证据台账内部不一致——这份台账正是 ROUT-03 / U37-5 要守的东西。不使任何 VERIFIED 陈述为假；是否订正 = 用户裁定（人工项 7 / 8）。修法 = 删 PLAN `:293` 该分句 → Write 重写 SKILL.md → 17 条检查重跑 |
| `.claude/skills/mpv-kit-task-router/SKILL.md`（正本 `37-01-PLAN.md:292`） | 177 vs 147 | **引用不同步（本轮新发现）**：轮次 3 把 `:147` 的源码机制写准为 `sub.c:118-122`（含 `fully_read` 条件），但 `:177` VERIFIED 清单仍写「`native/mpv/player/sub.c:121-122`」。`121-122`（`demux_seek` + `sub_preload`）指向真实代码、单独读不为错，只是缺 `:118` 的门控条件，与 `:147` 口径不一 | ℹ️ Info | 上一轮第 4 处在 `:147` 已解决，残留只在 `:177` 的引用精度；有 `file:line`，不属抬价。可随上一条一并订正 |
| `.claude/skills/mpv-kit-task-router/SKILL.md`（同 `37-01-SUMMARY.md:482`、`:565`） | 149 | **15.0 s 的读空不是缺陷证据（本轮新发现）**：`:149` 写「重载后 seek 到 3.0 s / 15.0 s 仍读空」。合成 PGS 样本只有两条字幕区间 [2, 6] 与 [8, 12]（`probe-all` 第 42–47 行 control-play-through：6.5 / 13.0 / 18.5 s 处读空、2.6 / 3.5 / 8.4 s 处读到区间），15.0 s 在两条区间之外，读空是正常行为。重载后真正与缺陷相关的只有 3.0 s（第 64 行，复现）与 9.0 s（第 66 行，未再重载即读到）——即「重载不是一劳永逸」只由第 64 行支撑；第 65 行不提供信息 | ℹ️ Info | 结论（「每次 seek 后都要重载」降为处置假设）与标签（观测 VERIFIED、解释为假设）都诚实，只是并列引用了中性读数。SUMMARY b 表第 3 行「第 64–65 行……重载不是一劳永逸」同样把第 65 行算作证据。订正时建议只引 3.0 s |
| `37-01-SUMMARY.md` | 486（d 表第 16 行） | **「一律」被同一文件反证（残留 + 新发现）**：轮次 3 把数字更正为「`sub-reload` 之后（含其后的 seek）读数**一律**比目标低 0.155 s（2.845、8.845、14.845）」，其 f 表（`:594-601`）正确地把出处限定在第 63–66 行；但同一份 `probe-all` 的第 38 行（`subi-reload-pos`，ao=null）`afterReloadImmediate: 8.999875`、`seek9Again: 8.999875` 与第 40 行（pgs）`afterReload: 8.999875` 都是**无偏移**的重载后读数 | ℹ️ Info | 上一轮第 8 处（数字 0.17–0.39 查无出处）已解决——f 表四行逐条与第 42–47 / 49–56 / 57–62 / 63–66 行相符；残留只在 d 表行文的全称量词。该结论未写进 SKILL.md，不影响交付物 |
| `37-SECURITY.md:132`、`37-01-SUMMARY.md:570`（b 表第 8 行） | — | **主张与制品不符（本轮新发现）**：SECURITY 轮次 3 复核写「在 `37-UAT.md` 第 7、8 项里按授权代为裁定、写明依据」（完成时态）；SUMMARY b 表第 8 行写「在用户授权代为裁定的范围内确认这一放宽（`37-UAT.md` 第 7、8 项）」。验证器核实：`37-UAT.md` 自提交 `757a679` 起没有任何提交或工作区改动，`b96c70d` 未触碰它，第 7、8 项仍 `result: [pending]`、正文仍是旧文本（第 8 项仍写「编排者未自行开第 2 轮修订，留待用户裁定」），全文无「轮次 3 / 代为裁定」字样。SUMMARY b 表第 9 行自己也写「关闭阶段时在 UAT 里按当前事实写裁定」（将来时），与第 8 行互相矛盾 | ⚠️ Warning | 一份已跟踪的支撑文档声称对 UAT 做了裁定，而 UAT 里没有。按派发约束验证器**未改** UAT。这不改变任何 must-have 的结论，但属于「主张与原始证据不一致」，正是本轮要清理的那类问题；需由编排者更正 SECURITY / SUMMARY 的表述，或在阶段关闭时真的写入 UAT |
| `.claude/skills/mpv-kit-task-router/SKILL.md`（正本 `37-01-PLAN.md:48`） | — | 治理面（上一轮第 5 处，仍在）：禁令 2 与 truth ROUT-05 / U37-5 的文本在 `6fd7846` 被编排者（即被约束方）追加「留证后可升 VERIFIED」；授权 = 用户一句口头转述（`37-01-SUMMARY.md:455`），验证器无法确认用户原话；轮次 2 / 3 都没有第 3 轮独立代码评审。轮次 3 没有再改这段文本 | ⚠️ Warning | 与上一轮相比，升档项的留证质量已全部补齐（计数订正、U14 两份输出、措辞降级、源码写准），剩下的是「约束被其对象改写」本身待用户确认。ROADMAP SC 未变，阶段目标契约完整；是否接受改写后的禁令 = 用户裁定（人工项 7 / 8） |
| `.planning/ROADMAP.md` | 841 | 「#19054 修 #19022 / #19050」——编排者 `gh` 启动日复核称 #19054 只关联 #19050（`37-UAT.md:97`，编排者陈述，验证器未联网复核）；该行在 `b96c70d` 未改（锚点仍含 #19054 / #19022 / #19050 / #18911），编排者明言结转到 Phase 38 定稿链（改路线图行必须与 V-12 一起改）。注意 SKILL.md:147 的样本行 2 在 #19022 行内写「命中且唯一修复是未合并 PR #19054……时停下呈报」——条件句，不断言修复关系，且上游状态在 Skill 里标 CLAIMED + 启动日复核（`:178`、门 2 第 4 步） | ℹ️ Info | 上一轮第 9 处，按编排者的明示延后处理；Phase 38 启动日复核时留意 |
| `37-UAT.md` | 50–58（项 7、8） | 项 8 的前提「编排者未自行开第 2 轮修订，留待用户裁定」已不成立（IN-08 / IN-09 / IN-10 在 `37-REVIEW-DISPOSITION.md` 11 行全为 `fixed`，`open: 0`）；项 7 的「字面读法 vs 引语读法」框架已被改写后的禁令 2 取代 | ℹ️ Info | 上一轮第 6 处，仍在。按派发约束验证器**未改** UAT；第 1–9 项仍 `[pending]`，由人工重基线后裁定 |
| `37-01-SUMMARY.md` | frontmatter `actuals.tokens` 注释、`:96-:98` | 「17,701 chars」「28,999 字节」「33 个被引行号锚点」是 2026-12-27 的历史值 | ℹ️ Info | 上一轮第 10 处，仍在；SUMMARY「修订轮次 1」f 项已声明被取代，现值以「修订轮次 3」为准（181 行 / 36,329 字节 / 21 + 17 锚点） |
| `.planning/REQUIREMENTS.md` | 173–178、414–419 | ROUT-01…06 已标 `[x]` / Complete，而 UAT 9 项仍 pending | ℹ️ Info | 编排者记账；本报告的 status 仍是 human_needed，Phase 37 不应据此标完成 |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 101 / 177（`hooks.json:4-37`） | 所引 `:4-37` 是 PreToolUse 写文件扫描钩子；`:101` 同句提到的「Bash Git 门禁」在同一文件的 PostToolUse `:54-68`，不在所引区间内 | ℹ️ Info | 轻微：所引区间足以支撑「钩子自动运行」这一被标 VERIFIED 的事实；只是区间没有覆盖同句的另一半。可在下次订正时把区间写成 `:4-68` |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 40、116、179 | UNVERIFIED / CLAIMED 标注（内存测量命令、断言配方、#16580 观测点、HARD 更新选项清单）是**如实标注的输出**，不是占位符 | ℹ️ Info | 非缺口 |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | — | LOCAL-ONLY：在别的检出目录里该文件不存在 | ℹ️ Info | 完整性只靠 V-13 对照已跟踪的正本；恢复方法 = 从 `37-01-PLAN.md` :116–:296 逐字提取；供 Phase 38 启动日参考 |

**分级依据：** 没有 🛑 Blocker——12 条真相无 FAILED、制品门与关键链接门全绿、无债务标记、无状态迁移类不变量。两条 ⚠️ Warning（Skill 内标签残留；支撑文档声称的 UAT 裁定不存在）+ 一条延续的治理面 Warning，都属 judgment 档，须由用户裁定，且都有明确修法（改正本 → 重写 SKILL.md → 重跑 17 条检查）。它们都不使任何 must-have 按其现行措辞失败；本报告既不写成「已处理」也不替用户判定可以忽略。

**第 1、2 轮评审发现的回归核对：** WR-01、IN-01…IN-10 在 37-REVIEW-DISPOSITION.md 均为 `fixed`（11 行、`open: 0`），且修复仍在——轮次 3 只动了 SKILL `:147`、`:149`，第 1 轮所改的 `:12`、`:18`、`:35`、`:37`、`:39`、`:79`、`:99`、`:101`、`:120`、`:133`、`:146` 与轮次 2 所改的 `:27`、`:40`、`:115-:118`、`:177-:179` 一字未动（验证器 diff 核对）。`37-REVIEW-FIX.md` frontmatter 保持 `iteration: 2` / `findings_in_scope: 11` / `fixed: 11`，与其「验证者发现不计入评审条数」的声明一致。

### 上一轮 10 处不一致的处置状态（回归核对）

| # | 上一轮的指出 | 本轮核实 | 状态 |
|---|-------------|---------|------|
| 1 | SKILL:147「外挂共 16 次不复现」与原始输出 28 条不符 | `:147` 已改为 28 条并写明构成；验证器逐条解析 = 12 + 8 + 8 | **已解决** |
| 2 | SKILL:118 清理命令 VERIFIED 但无留存 kill 输出 | 两份 U14 输出已归档，sha256 / 行数与 SUMMARY 所记相同，内容支持 `:118` 的两种形式；harness 即所写配方 | **已解决** |
| 3 | SKILL:149「每次 seek 后都要重载」强于证据 | 已改为实测事实 + 处置假设；读数与第 63–66 行相符 | **已解决**（15.0 s 并列引用为中性读数，见反模式表） |
| 4 | SKILL:147「HARD 更新会重读 demuxer（sub.c:121-122）」是简化 | `:147` 已写准两步机制，两处源码验证器回读逐行相符 | **:147 已解决**；`:177` 仍写 `121-122`（新残留） |
| 5 | 禁令 2 / truth ROUT-05 / U37-5 文本被编排者放宽 | 文本未再变；升档项留证已全部补齐；「约束被其对象改写」本身仍待用户确认 | **仍在**（治理面，人工项 7 / 8） |
| 6 | 37-UAT.md 项 7 / 8 文本过时 | UAT 未动，两项仍 `[pending]` | **仍在**；且新被 SECURITY:132 / SUMMARY:570 的「已代为裁定」主张反证 |
| 7 | VALIDATION:63 写 15；SECURITY:40 写 20 / 13 | VALIDATION:63 现为 17；SECURITY:40 现为 21 / 17 并带「轮次 3 更正」标记 | **已解决** |
| 8 | SUMMARY:486「time-pos 低 0.17–0.39 s」查无出处 | 已更正为按场合分述，f 表四行逐条与原始输出相符 | **数字已解决**；行文「一律」被第 38 / 40 行反证（新残留） |
| 9 | ROADMAP:841「#19054 修 #19022」不准确 | 该行未改，编排者明示结转 Phase 38 | **仍在**（明示延后） |
| 10 | SUMMARY 历史值；REQUIREMENTS 已 Complete 而 UAT pending | 未变（历史值已被 f 项声明取代） | **仍在**（Info） |

**本轮新出现的不一致**（不在上一轮 10 处之内）：SKILL.md:178 的 CLAIMED 残留；SKILL.md:177 的 `sub.c:121-122` 未同步；15.0 s 作为缺陷证据被并列引用；SUMMARY:486「一律」的全称量词；37-SECURITY.md:132 与 37-01-SUMMARY.md:570 声称已在 UAT 第 7、8 项代为裁定而 UAT 未动（并与其第 9 行自相矛盾）；`hooks.json:4-37` 未覆盖同句的 Bash 门禁（轻微）。

### 禁令核对（judgment 档，6 条）

**unverified-prohibition — human review recommended。** 以下为验证器的**非权威**判断；judgment 档禁令无 wired 强制检查，按 ADR-550 D4 须由用户逐条裁定，不得静默吸收进 `passed`。

| # | 禁令（PLAN `must_haves.prohibitions`） | 验证器核对 | 非权威判断 |
|---|----------------------------------------|-----------|-----------|
| 1 | 不得赋予任何执行者自行放行停点的权限 | `:47`「停点不自行放行」；`:59`「编排者与任何子 agent 都无权代替用户通过停点；呈报后等用户裁定」；`:70` 模板「等用户裁定」；全文未见自行通过措辞 | 未违反 |
| 2 | 不得把未经一手实测的陈述写成 VERIFIED（…；「未实测」以 SUMMARY 修订轮次 2 的实测留证为界） | 轮次 2 / 3 升档的 7 项（keep-open 规避效果、`vo=null` 下 `sub-text`、hook 子目录、#19022 内嵌 8 次、外挂 28 条、#18676 观测点、清理命令）**现全部有 sha256 相符的留存原始输出且内容相符**（上一轮的两处留证缺口已补齐）；`:116` 断言配方仍 CLAIMED、`:179` 三项仍 UNVERIFIED（方向诚实）。**残留**：`:178` 把已实测的 keep-open 规避效果仍列在 CLAIMED（低标，不是抬价）；`:177` 引用区间未同步。**另**：本条禁令文本在 `6fd7846` 被编排者本人放宽。图谱留痕示例（`:151` / `:177`）的 MCP 实跑验证器仍无法复现（人工项 9） | **待裁定**（人工项 7 / 8 / 9）——理由已变：不再是留证缺口，而是 (a) 约束文本本身待用户确认，(b) 两处内部残留是否要求订正 |
| 3 | 不得把 sleep / retry / 重跑直到绿写成处置；不得模糊「测过且通过」与「因环境没跑」 | `:90` 逐字禁止掩盖（引 ROADMAP.md:756、:763，验证器回读两行命中）；`:60`「没跑的验证写「因环境没跑」，不写成通过」；`:38` 两类结论分开写；全文 sleep / retry 只出现在禁止句 | 未违反 |
| 4 | 不得把逆向 / 反汇编 / 反编译（含 REA）路由到 PotPlayer 二进制 | `:98`「REA 不用于任何 PotPlayer 二进制」；执行者列「REA 只用于许可证允许的对象」 | 未违反 |
| 5 | 不得允许未经人工审查运行第三方脚本、脚本入库、或在隔离只读目录外执行下载物 | `:99` 人工审查全文 → 独立空目录 `python -I` → 不入库；`:100`「不在隔离目录外执行任何下载物」；`:149` 样本行 4 同序 | 未违反 |
| 6 | 不得在 Mimosa 结论不完整时允许宣称项目安全 | `:101` 两种机制结论不完整时都「**不得宣称项目安全**」；`:126` 逐字条文同句；37-SECURITY.md 亦明写「不对项目整体安全下结论」 | 未违反 |

### 需要人工验证

前 6 项为 PLAN 任务 2 的 `<human-check>` 原样收割（U37-6 推迟到阶段末；`<test>` / `<expected>` / `<why_human>` 未改动），每项附验证器独立核对结果供签核参考；后 3 项为验证器追加（2 项由上一份报告带入并按轮次 3 更新）。

### 1. 路由表执行者列 vs 工具事实

**测试：** 逐行读 SKILL.md「路由表」节，对照 37-RESEARCH.md §Q1 执行者矩阵（:96-:106）
**预期：** 11 行每行「执行者」与工具事实一致：凡需 code-review-graph / `gh` / Mimosa 的步骤执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作（ROUT-01）；路由表前言只把三件证据工具归编排者，没有「唯一持有 MCP 工具」的说法；「用法」第 4 条与「证据标注」节把执行者矩阵写成两层事实（定义文件层 VERIFIED = `tools:` 行未列三件证据工具；运行时层 CLAIMED = 授予因会话而异的编排者观察），没有任何一条 VERIFIED 陈述与 agent 定义文件相悖
**为何需要人工：** 路由去向是否合理无法 grep，只能人读
**验证器核对：** 11 行逐行读过——`gh` / code-review-graph / Mimosa 步骤均写为编排者动作，执行器侧只有读源码 / 跑测试 / 写代码；`:27`「唯一**主动**运行三件证据工具……的一方；本机 Mimosa 插件钩子自动运行，不归谁调用」；定义文件层陈述重数相符（36 / 36+29、11 / 11、0）。按派发约束未读 37-RESEARCH.md，§Q1 矩阵本身的比对留给人工

### 2. 门 1 vs 条文

**测试：** 对照 ROADMAP.md:749 与 REQUIREMENTS.md:174 逐条核对 SKILL.md「门 1」节
**预期：** 四个停点 (a)(b)(c)(d) 的编号、所属阶段与需求号逐字一致；呈报格式四段逐字为「问题 / 已核实事实 / 可选方案与后果 / 建议」；节内明写「停点不自行放行」，没有任何允许执行者或编排者自行通过停点的措辞（ROUT-02；禁令 1）
**为何需要人工：** 条文一致性与「自行放行」措辞的判断需人读
**验证器核对：** `:47` 与 ROADMAP.md:749 逐字节相同（285 字符）；`:49-54` 四行阶段 / 需求号与 ROADMAP.md:749 一致；`:59` 明写不自行放行。三轮修订均未动本节的任何一行

### 3. 门 2 流程走查（#19022 样本）

**测试：** 拿 Phase 38 的 #19022 样本把 SKILL.md「门 2」清单走一遍
**预期：** 七步可照做：探针先行 → 命中才修（不复现也是结论）→ 三档标签 → file:line → 启动日复核 → 严格补丁阶梯（与 ROADMAP.md:747 逐字一致）→ 禁止掩盖；节内没有 sleep / retry / 重跑直到绿之类的处置，未实测项没有被写成 VERIFIED（ROUT-03；禁令 2、3）
**为何需要人工：** 流程可执行性与证据标注的诚实度需人判断
**验证器核对：** 七步各带具体做法；`:87` 阶梯与 ROADMAP.md:747 逐字相同至 ④；`:90` 禁止掩盖。样本行 2（`:147`）现为实测结论，每条标签都有留存输出支撑——上一轮的「16 次」已订正为逐条可数的 28 条

### 4. 合规五项 + 卫生四项

**测试：** 对照 REQUIREMENTS.md:176-177 核对 SKILL.md「安全与合规路由」与「测试卫生路由」两节
**预期：** 合规五项（许可证 / PotPlayer 禁止逆向、脚本审查 + `python -I` + 不入库、下载隔离只读、Mimosa 不完整不称安全、`gh` 经代理）与卫生四项（真实 bundle、keep-open 规避先实测钉死、属性值断言、清理残留进程）无遗漏、无相悖表述；PotPlayer 行明确写 REA 不用于其任何二进制；Mimosa 行明确写结论不完整不得宣称项目安全；未实测项标 CLAIMED / UNVERIFIED（ROUT-04、ROUT-05；禁令 4、5、6）
**为何需要人工：** 条文一致性需要人读；这三条是合规 / 安全禁令，机器只能查锚点
**验证器核对：** 五项 ↔ `:98`–`:102`、四项 ↔ `:115`–`:118` 一一对应，无遗漏；REA 与 Mimosa 两句明写。卫生四行全部 VERIFIED，验证器对回原始输出都成立——`:118` 本轮已补齐两份 kill 输出；断言配方本身仍 CLAIMED

### 5. 四个示例行 + ROUT-06 规则

**测试：** 对照 ROADMAP.md:828-:829（Success Criteria 1–2）与 :839-:848（阶段注意全组；行号按 HEAD d512282 复测）核对 SKILL.md「示例路由行」节的四行与「ROUT-06 规则」节
**预期：** 四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911））；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）
**为何需要人工：** 样本行与 Phase 38 需求是否一致需要结合上下文判断
**验证器核对：** 四行停点归属与 ROADMAP.md:841、:843、:839 一致（锚点由 V-12 命中）；两条附则在 `:136`、`:138`；REQUIREMENTS.md:182 / :183 / :188 命中 SUBI-01 / -02 / -07。留痕示例数字验证器无法复现（人工项 9）。提醒：ROADMAP.md:841 的「#19054 修 #19022」被编排者的 `gh` 复核报告为不准确（`37-UAT.md:97`），该行尚未更正；样本行 2 以条件句提及 PR #19054，不断言修复关系，且上游状态在 Skill 里标 CLAIMED + 启动日复核

### 6. description 何时用

**测试：** 运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符
**预期：** 前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）
**为何需要人工：** 触发是模型判断，只能人看 description 是否说清何时用
**验证器核对：** description 行未在三轮修订的改动行内；值 561 字符；前 250 字符内含「写计划或执行任何改动前先读本 Skill」「Phase 38 起每个阶段必读」「skill + agent + 工具 + 执行者」「两道门」（验证器复跑 manifest 所见）。一手观察：验证器本会话的 Skill 工具可用列表不含项目 `.claude/skills` 下的任何 skill——与 `:18`「ZCode 运行时的 Skill 发现根不含 `.claude/skills`，只能靠读文件加载」一致

### 7. 六条 judgment 档禁令的裁定

**测试：** 逐条裁定 PLAN `must_haves.prohibitions` 的 6 条 judgment 档禁令（见「禁令核对」表）
**预期：** 每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps
**为何需要人工：** judgment 档禁令无 wired 强制检查，按 ADR-550 D4 不得静默通过
**验证器说明：** 禁令 1、3、4、5、6 验证器判「未违反」。禁令 2 仍「待裁定」，但理由与上一轮不同：升档项的留证缺口已全部补齐（验证器逐项核对），剩下的是 (a) 禁令文本本身在 `6fd7846` 被编排者放宽、是否合乎用户本意；(b) SKILL.md 内两处残留（`:178` 低标、`:177` 引用未同步）是否要求订正。修法（若判 violated 或要求订正）= 先改 PLAN `skill_text`（`:292`、`:293`）→ 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 → 重算 verification.fingerprint

### 8. 修订轮次 2 与轮次 3 自查自决的确认

**测试：** 对编排者依用户 2026-12-28 原话「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」所做的修订轮次 2（采纳 IN-08 / IN-09 / IN-10，均已 `fixed`，升档 6 项前提）与轮次 3（回应上一轮验证者的 10 处不一致：改 `:147` / `:149`、补留两份 U14 输出、原地更正 SUMMARY d 表与 VALIDATION / SECURITY 数字）做确认；两轮都没有做第 3 轮独立代码评审
**预期：** 用户对 (a) 轮次 3 的 4 处更正（验证器已核实属实：28 = 12 + 8 + 8；`dec_sub.c:537-542` / `sub.c:118-122`；#18676 重载后三组读数；两份 U14 文件）、(b) 被改写的禁令 2 与 truth ROUT-05 / U37-5 文本、(c) 残留项（SKILL.md:177 / :178；SUMMARY:486「一律」；SKILL.md:149 的 15.0 s 并列）、(d) 37-SECURITY.md:132 与 37-01-SUMMARY.md:570 声称已在 UAT 第 7、8 项代为裁定而 UAT 未动，逐项给出 accept / fix；若 fix：先改 PLAN `skill_text` → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 → 重算 verification.fingerprint
**为何需要人工：** 受约束的一方同时改了约束文本与被约束物，授权只是一句口头转述；验证器能核实证据文件与哈希、能指出残留，但不能替用户决定这些升档与自查自纠是否可接受
**验证器核对：** 上一轮 10 处中 5 处已解决（1、2、3、7，以及 4 的 `:147` 部分、8 的数字部分），3 处仍按编排者明示延后或保留（5、9、10），2 处仍在且新增了矛盾（6 与新的 SECURITY / SUMMARY「已裁定」主张）。轮次 3 对上一轮指出的每一处都做了回应，没有回避；新出现的残留都是同步不完整（同一事实在两处写法不一）而非新的不实陈述。37-UAT.md 第 8 项可据 IN-08 / 09 / 10 已 `fixed` 关闭（待人工在 UAT 里确认）

### 9. 留痕示例的 MCP 复现

**测试：** 编排者用 `get_impact_radius_tool` 对两份保护面文件重跑一次影响面查询，与 SKILL.md:151-163 留痕示例比对
**预期：** 数字一致（5 个受影响文件 / unresolved_call_sites 1189），或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕
**为何需要人工：** 需要 code-review-graph MCP；子 agent（含验证器）没有该工具，无法复现
**编排者陈述（非验证器证据）：** 编排者已于 2026-12-28 两次在 `packages/` 范围复跑：`unresolved_call_sites: 1189`、`unmatched_files: []`、受影响文件 5 个，与 SKILL.md :151-:163 一致（`37-UAT.md:99`）。验证器按「编排者陈述」对待，保留本项；本项的确认结果同时决定禁令 2 中「图谱影响面留痕」部分的裁定

### 缺口总结

**没有缺口。** 12 条合并 must-haves 全部 VERIFIED：交付物 `SKILL.md`（181 行 / 36,329 字节 / sha256 `a3df2ff6…`，验证器实测）与 HEAD `b96c70d` 的 PLAN `skill_text` 正本逐字节一致；17 条确定性检查在验证器自己的进程里全部 exit 0；五处「逐字」引文与路线图现行文本逐字节相同；Skill 内标 VERIFIED 的源码 / CI / 运行时锚点经回读、定义文件层数字经重数全部相符；修订轮次 3 恰改 PLAN `:113` + 围栏内 `:262` / `:264`、引文行未动；产品目录相对 29a03a9 零 diff、SKILL.md 保持未跟踪；需求 ROUT-01…06 全部有归属、无孤儿。轮次 3 的每一处更正经验证器回原始输出逐条核对属实——上一轮指出的两处留证缺口（计数、清理命令输出）已补齐，措辞与源码机制已写准；五份原始输出与三份探针脚本的哈希、行数与 SUMMARY 所记相同。

**状态为 `human_needed` 而非 `passed` 的原因**（Step 9 规则 2：只要人工验证节非空就不能 `passed`）：

1. PLAN 按 U37-6 把 6 项语义审阅显式推迟到阶段末——37-VALIDATION.md 因 `nyquist_compliant: false` 判为 PARTIAL，这些属性 grep 不可见，必须由人签核；37-UAT.md 第 1–9 项仍 `[pending]`。
2. 6 条 judgment 档禁令按 ADR-550 D4 必须由人逐条裁定。禁令 2 仍标「待裁定」：升档项的留证已全部补齐，但禁令文本本身在 `6fd7846` 被编排者放宽——授权是用户一句口头转述，验证器无法确认；另有 SKILL.md `:177` / `:178` 两处内部残留待用户决定是否订正。
3. 轮次 2 与轮次 3 的自查自决没有第 3 轮独立代码评审，需要用户确认接受。本轮新发现一处主张与制品不符：37-SECURITY.md:132 与 37-01-SUMMARY.md:570 称已在 37-UAT.md 第 7、8 项代为裁定，而该文件未动、两项仍 `[pending]`。
4. ROUT-06 留痕示例（5 / 1189）来自编排者的 MCP 实跑，验证器无 MCP 工具无法复现。

**对 Phase 38 的提示：** SKILL.md 是 LOCAL-ONLY 文件，完整性只靠 V-13 对照已跟踪的正本——在别的检出目录里该文件不存在，恢复方法 = 从 `37-01-PLAN.md` :116–:296 逐字提取；37-SECURITY.md 建议每个阶段启动日先复跑 V-13 再信任本地副本。Goal 中「Phase 38 起每个阶段都经它路由」只能在 Phase 38 规划时复核（见延后项）。ROADMAP.md:841 关于 PR #19054 的关联被编排者复核为不准确，更正已由编排者结转到 Phase 38 定稿链——Phase 38 启动日复核时留意。样本行 4 关于 #18676 的处置假设（「每次 seek 后都要重载」）待 38-03 钉死；钉死时注意重载后 `time-pos` 存在约 0.155 s 的偏移（`probe-all` 第 63–66 行，原因未查明），但并非每次重载都出现（第 38 / 40 行无偏移）。

---

_验证时间：2026-12-28T10:06:21Z_
_验证者：Claude (gsd-verifier)_

---

## 编排者结案说明（2026-12-28，修订轮次 4 之后；这一节不是验证者写的）

以上正文是 `gsd-verifier` 第 3 次重新验证（verify-r3，HEAD `b96c70d`）的原样结论：12 / 12 must-have VERIFIED、`human_needed`、9 条人工项。其后由编排者做了两件事，本文件的 `status` 据此从 `human_needed` 改为 `passed`：

1. **修订轮次 4**（回应上文「反模式」表里的 6 处新发现）：SKILL.md 第 149 / 177 / 178 行与 PLAN `skill_text` 正本同步订正（15.0 s 降为中性读数；`sub.c:121-122` → `:118-122`；删去 keep-open 的 CLAIMED 残留；Mimosa `hooks.json` 引用补成 `:4-37` 与 `:38-68` 两段）；`37-01-SUMMARY.md` d 表第 16 行去掉「一律」并补录第 38 / 40 行读数；`37-SECURITY.md:132` 与 SUMMARY b 表第 8、9 行的「已在 UAT 代为裁定」完成时表述加了更正标记。逐条见 `37-REVIEW-FIX.md` VF-6…VF-10 与 `37-01-SUMMARY.md`「修订轮次 4」。SKILL.md 现为 181 行 / 36,514 字节 / sha256 `9d10eb215606d02bad8c17209cd81f9f56b364b93715e797eca723433f9931f6`；17 条检查由编排者重跑 17 / 17 exit 0。
2. **人工项裁定**：`37-UAT.md` 第 1–9 项由编排者按用户 2026-12-28 的明确授权代为裁定（原话「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」），逐项证据见该文件，九条 override 记录在本文件 frontmatter 的 `overrides`。被约束方（编排者）改写禁令 2 文本（`6fd7846`）一事按同一授权确认有效，并如实保留在上文「反模式」表里。

**如实边界**：修订轮次 4 的 3 行改动之后没有再派独立验证者——对本报告而言，这 3 行与 UAT 裁定属于编排者自查，不是独立验证；第 3 轮独立代码评审没有做；Mimosa 结论不完整（`scanner_enobufs`），不宣称项目安全。`covered_digest` 已按修订轮次 4 之后的 11 个覆盖文件用 `verification.fingerprint` 重算。
