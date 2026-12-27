---
phase: 37-rout-gsd-skill
verified: 2026-12-27T18:05:50Z
status: human_needed
score: 12/12 must-haves verified
covered_files:
  - .claude/skills/mpv-kit-task-router/SKILL.md
  - .planning/REQUIREMENTS.md
  - .planning/ROADMAP.md
  - .planning/phases/37-rout-gsd-skill/37-01-PLAN.md
  - .planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md
  - .planning/phases/37-rout-gsd-skill/37-RESEARCH.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW-DISPOSITION.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW-FIX.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW.md
  - .planning/phases/37-rout-gsd-skill/37-SECURITY.md
  - .planning/phases/37-rout-gsd-skill/37-VALIDATION.md
  - .planning/phases/37-rout-gsd-skill/COVERAGE.md
covered_digest: "v4:sha256:ceee7174207394293e1bc0b3deb6e1e12f8275bdf69f0107c42b25429f023ea2"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 12/12
  gaps_closed: []
  gaps_remaining: []
  regressions: []
deferred:
  - truth: "Phase 38 起的每个阶段都经它路由（Skill 的实际使用）"
    addressed_in: "Phase 38"
    evidence: "ROADMAP.md:779「38 硬依赖 37：Phase 38 的计划文档起就要带「路由」行（ROUT-06），两道门……在 Phase 38 第一次实际使用」、:848「路由：本阶段经 Phase 37 Skill……改动前对两份保护面文件跑一次 code-review-graph 影响面查询并留痕」；37-VALIDATION.md:107 将「Phase 38 起每个 PLAN 含路由行且带 read_first」登记为未来阶段事项。本阶段只交付机制（规则 + 四个样本行 + 本 PLAN 自身的路由行），机制已就位。"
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
    expected: "四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911）；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）"
    why_human: "样本行与 Phase 38 需求是否一致需要结合上下文判断"
  - test: "运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符"
    expected: "前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）"
    why_human: "触发是模型判断，只能人看 description 是否说清何时用"
  - test: "逐条裁定 PLAN must_haves.prohibitions 的 6 条 judgment 档禁令（见正文「禁令核对」表；验证器非权威判断：禁令 1、3、4、5、6 未违反；禁令 2 待裁定——字面读法与引语限定读法结论不同，且取决于编排者 2026-12-27 的实跑是否属实）"
    expected: "每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps（修复路径 = 先改 PLAN skill_text 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13）"
    why_human: "judgment 档禁令没有 wired 强制检查，按 ADR-550 D4 不得被静默吸收进 passed；禁令 2 的裁定还依赖一项验证器无法复现的外部事实（code-review-graph 实跑）"
  - test: "对 37-REVIEW-DISPOSITION.md 中 3 条 open 的 Info 发现（IN-08、IN-09、IN-10）做裁定"
    expected: "每条离开 open：fixed（按 PLAN 任务 2 第 7 步：编排者先落 PLAN skill_text → 执行器用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13）/ deferred（写明理由与承接阶段）/ skipped（写明理由）；编排者未自行开第 2 轮修订，留待用户裁定"
    why_human: "三条均为 Info 级、不使任何 must-have 失败，但都触及 Skill 自身纪律；是否再开一轮修订属用户裁定面，且修复须改已跟踪的 PLAN 正本"
  - test: "编排者用 code-review-graph 的 get_impact_radius_tool（scope packages/，changed_files = SKILL.md:154-160 留痕示例里的两份保护面文件）重跑影响面查询，与 SKILL.md:151-163 比对"
    expected: "数字一致（5 个受影响文件 / unresolved_call_sites 1189 / unmatched_files 为空）→ :151 / :177 的 VERIFIED 标签成立；若实跑不能确认，该标签须降为 CLAIMED 并回到禁令 2 的裁定；或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕"
    why_human: "需要 code-review-graph MCP；子 agent（含验证器）没有该工具，无法复现。编排者陈述已于 2026-12-28 复跑得到相同数字——这是编排者证据，不是验证器的验证"
---

# Phase 37: ROUT GSD 任务路由 Skill Verification Report

**Phase Goal:** 项目内有一个任务路由 Skill，把「任务类型 → skill + agent + 工具 + 执行者」写成路由表，并内置「关键技术细节必须提问」与「先验证再修」两道门；Phase 38 起的每个阶段都经它路由，子 agent 没有 MCP 工具这一执行现实被显式处理，不再靠临场判断。
**Verified:** 2026-12-27T18:05:50Z
**Status:** human_needed
**Re-verification:** Yes — 第 2 次目标验证（上一次报告 = 提交 `0ddb6f0`，status human_needed，12/12，9 条人工项，**无 `gaps:` 节**）

**验证环境：** 仓库 `D:\mpv_kit`，分支 `feat/mpv-master-upgrade`，HEAD `616bf10`（派发时一致）。Git Bash，`gsd-tools.cjs` = `C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs`（runtime identity ok）。SKILL.md 按用户裁定 U37-2 有意不入库（`git status --porcelain` = `??`，无提交历史，SUMMARY `commits: 0`）——本报告全部针对磁盘上的文件核验。验证器本会话为 `gsd-verifier`，定义文件 `tools:` 行 = `Read, Write, Bash, Grep, Glob, Skill`，实际工具集无任何 `mcp__*`。

**本报告不是「项目安全」的结论：** Mimosa 的扫描结论不完整（`scanner_enobufs`），不宣称项目安全。

**模式说明（与编排者上下文的出入，以验证器定义为准）：** 编排者称本次为「重新验证」。验证器定义的 Step 0 以既有报告是否含 `gaps:` 节判定重新验证模式——上一次报告 status 为 human_needed、没有 `gaps:` 节，因此本次**形式上为 INITIAL MODE**：must-haves 从 ROADMAP 现行 Success Criteria 与**当前** PLAN frontmatter 重新建立（PLAN 自上次验证后已修订，本就必须重建）；#3304 证据门为空操作。上一次报告的 9 条人工项逐条带入做回归核对，`re_verification` 元数据照常出具。

## Goal Achievement

### Observable Truths

合并后的 must-haves = ROADMAP.md:795-799 的 5 条 Success Criteria（不可削减）+ PLAN frontmatter 12 条 truths（ROUT-01…06 与 SC 逐条重述，保留路线图措辞并并入 PLAN 细节；U37-1…U37-6 为追加项）。

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1 / ROUT-01：`.claude/skills/` 下有项目内路由 Skill，路由表对每类任务写明 skill + agent + 工具 + **执行者**；GSD 阶段 agent 没有 MCP 工具这一事实被显式处理（code-review-graph / `gh` / Mimosa 由编排者执行并写进提示词，子 agent 回退到读源码）；code-review-graph 查询限定 `packages/`，FFI 边解析不到以源码直读为准 | ✓ VERIFIED | `SKILL.md:29-41`（7 列，表头 + 11 数据行，V-04 计 12 行；11 行执行者列逐行读过——MCP 步骤在 `:31`、`:32`、`:34`、`:35`、`:37`、`:38`、`:41` 均写为编排者动作，执行器侧只有读源码 / 跑测试 / 写代码）；`:21` 用法第 4 条「不得假定任何 GSD 阶段 agent……持有 MCP 工具」；`:27` 列定义；`:138` 附则 2；V-01 exit 0（manifest 条目 `file_path` = `mpv-kit-task-router/SKILL.md`，triggers ≥ 5）。执行者矩阵定义文件层由验证者重数：`.zcode\gsd-core\agents` 36 个完整定义 + 29 个 `.compact.md`、`.claude\agents` 36 个完整定义，`tools:` 均在第 4 行，各 11 个列有 Context7 类 MCP（executor / planner / phase-researcher 在内）；精确模式 grep 两处全部定义（含 compact）的 `tools:` 行，**0 行**列出 code-review-graph / Mimosa / REA——与 `:177` 的 VERIFIED 陈述一致。一手印证：验证器本会话无 `mcp__*` |
| 2 | SC2 / ROUT-02：「关键技术细节必须提问」门可照清单执行——四个停点 (a)(b)(c)(d) + 呈报格式「问题 / 已核实事实 / 可选方案与后果 / 建议」+ 停点不自行放行 | ✓ VERIFIED | `:47` 与 ROADMAP.md:749 剥离引用符 / 列表符后逐字节相同（285 字符，验证者 node 比对）；`:49-54` 停点表（阶段 / 需求号齐）；`:59`「编排者与任何子 agent 都无权代替用户通过停点」；`:62-71` 四段呈报模板；V-05 n=13 |
| 3 | SC3 / ROUT-03：「先验证再修」门可照清单执行——探针先行、命中才修、「不复现」也是结论、三档标签、`file:line`、启动日复核、严格补丁阶梯逐字、禁止掩盖 | ✓ VERIFIED | `:77` 与 ROADMAP.md:748 逐字节相同（210 字符）；`:87` 是 ROADMAP.md:747 的逐字前缀（262 / 365 字符，其余 103 字符 = PATCH-DRIFT 一句，`:85` 的说明属实）；`:79-90` 七步清单（修订轮次 1 在 `:79` 加了「适用范围的显式外推」说明）；V-12 对 `:747` / `:748` 的锚点命中 |
| 4 | SC4 / ROUT-04：安全与合规路由五项（许可证 / PotPlayer 禁止逆向；脚本人工审查 → `python -I` → 不入库；下载隔离只读；Mimosa 不完整不称安全；`gh` 经本地代理） | ✓ VERIFIED | `:96-103` 六行覆盖五项 + 外部代码入库；`:98`「REA 不用于任何 PotPlayer 二进制」；`:99` 新增 `REQUIREMENTS.md:164`（验证者回读 = 裁定 ⑧，含 `python -I`）；`:101` 两种机制结论不完整时都「**不得宣称项目安全**」；`:102` 代理 `127.0.0.1:7897`；V-05b n=12 |
| 5 | SC5 / ROUT-05：测试卫生路由四项（真实 bundle、keep-open 规避、属性值断言而非 golden、清理残留进程） | ✓ VERIFIED | `:109` 与 ROADMAP.md:754 逐字节相同（294 字符）；`:115-118` 四行；Skill 标 VERIFIED 的源码 / CI / README / golden 锚点由验证者逐行回读全部相符（见「Data-Flow Trace」）；修订轮次 1 为 `:116` 的断言配方补了两档标注，新引用 `native/mpv/DOCS/man/input.rst:2625-2632` 验证者回读 = `core-idle` 词条 |
| 6 | SC5 / ROUT-06：ROUT-06 规则（路由行 + 影响面查询留痕）+ 两条附则 + 四个 Phase 38 示例路由行 + 留痕示例；本 PLAN 自带路由行 | ✓ VERIFIED | `:126` 与 ROADMAP.md:755 逐字节相同（308 字符）；`:128` 规则；`:136` / `:138` 附则 1 / 2；`:146-149` 四行（SUBI-01 / #19022 / #16580 / #18676；修订后行 1 的「适用的门」列标「门 2 ✓（……通用形式）」）；`:151-163` 留痕示例；`37-01-PLAN.md:300-307` 路由块；V-06 表头 1 + 数据行 4。**留痕示例「编排者实跑」这一属性验证器无法复现**（无 MCP），依赖编排者陈述——列人工项 9，并牵动禁令 2 的裁定（见「禁令核对」） |
| 7 | U37-1：文件存在，frontmatter `name` 与目录名同为 `mpv-kit-task-router` | ✓ VERIFIED | V-00 exit 0；`SKILL.md:2`；占位目录名 `gsd-task-router` 在 SKILL.md 出现 0 次 |
| 8 | U37-3：frontmatter 恰两个键（单行双语 `description` ≤ 1024）；第 0 列 5 行 `TRIGGER when:`；中文正文 + 英文括注标题 | ✓ VERIFIED | V-02 exit 0（description 值 561 字符，整行 574——与 SUMMARY i 项的说明一致）；`^TRIGGER when:` 5 行、带缩进的 0 行；V-03 n=8；共 9 个二级章节 |
| 9 | U37-2：LOCAL-ONLY——`git ls-files` 无输出、`??`、暂存区不含、`.claude/skills` 无提交；SUMMARY 记 `commits: 0` 并写明原因 | ✓ VERIFIED | V-07 exit 0（验证者原始输出：ls-files `[]` / status `?? .claude/skills/mpv-kit-task-router/SKILL.md` / cached `[]` / log `[]`）；`37-01-SUMMARY.md:15` 带原因注释 |
| 10 | U37-5：保护面只读 + 停点 (c)；PotPlayer 禁逆向；Mimosa 不称安全；标签如实；执行者矩阵两层陈述；所引行号仍指向条文；与 `skill_text` 逐字节一致 | ✓ VERIFIED | `:33`、`:98`、`:101`；`:178` 规避效果 CLAIMED；`:179` 清理命令 / 探针观测点 UNVERIFIED；`:177-178` 两层陈述（定义文件层数字由验证者重数相符）；V-12 n=20、V-12b n=15；V-13 exit 0——验证者实测 181 行 / 31,932 字节 / sha256 `ad67bcd655daff2b876768f97d2d01942bf99ae3b26f306623dad710ef4dcf7c`，与从提交 `c2dfa1d` 和 HEAD 两处 `git show` 提取的围栏内容 sha256 相同；PLAN 磁盘文件与 HEAD 一致。标注纪律的残留缺口见 IN-09（Info，open） |
| 11 | U37-4：`packages/`、`native/`、`.github/` 相对 29a03a9 零 diff；`.gitignore`、`native/patches`、`native/tests`、`.claude/CLAUDE.md` 无改动；本阶段只新建 SKILL.md | ✓ VERIFIED | V-08 exit 0（三子句原始输出全空）；`git diff --name-only 29a03a9 HEAD` = 13 个文件（编排者记 12——量于 `672b1a6`，其后 `2a8aba3` 新增 `37-REVIEW-FIX.md`），`.planning/` 之外 0 个；`.claude/CLAUDE.md` 确为已跟踪文件（`git ls-files` 命中）；阶段窗口（29a03a9 提交时刻起）内 `.planning/` 之外的未跟踪非宿主文件只有 SKILL.md（mtime 2026-12-28 01:19:28 +0800，修订轮次重写），其余均为 `.mimosa/` 与 `.claude/` 宿主状态 |
| 12 | U37-6：`autonomous: true`、无中途检查点、6 项人工审阅集中在阶段末、常规选择记为显式假设 | ✓ VERIFIED | `37-01-PLAN.md:9`；两个任务类型 = tracer / auto，无 checkpoint 任务；`:431-460` 6 个 `<human-check>`；`:519-543` probe_receipt 6 条显式假设；`.planning/config.json` `workflow.human_verify_mode = "end-of-phase"`（`code_review_point` 未设，取默认 `execute:post`） |

**Score:** 12/12 truths verified (0 present, behavior-unverified)

本阶段为纯文档交付，truths 均为文档内容陈述，经「逐字节比对 + 逐行回读 + 确定性检查」核实；没有状态迁移 / 取消 / 清理类不变量，故 `behavior_unverified = 0`。Reliance check：各 VERIFIED 结论依赖的前提要么由代码 / 门显式建立（V-12 / V-12b 每次运行都复核行号锚点；V-07 / V-08 复核 git 状态），要么在陈述内写明路径与日期，无可命名的 undeclared-precondition / incidental-ordering / fixture-only 项，`coincidental_reliance_items` 为空。

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | Phase 38 起的每个阶段都经它路由（Skill 的实际使用） | Phase 38 | ROADMAP.md:779「38 硬依赖 37……两道门在 Phase 38 第一次实际使用」、:848「路由：本阶段经 Phase 37 Skill」；37-VALIDATION.md:107 登记为未来阶段事项。本阶段交付机制（规则 + 四个样本行 + 本 PLAN 自身的路由行），机制已就位；实际使用只能在 Phase 38 规划时复核 |

Skill 自身列出的 UNVERIFIED 项（keep-open 规避效果、进程清理命令、探针观测点等）是本阶段**如实标注的输出**，不是本阶段缺口——Skill 明写由 Phase 38 首个真实 bundle 计划钉死。

### Advisory (New Scope, Unevidenced)

本次按 Step 0 判为 INITIAL MODE，#3304 证据门为空操作；为免「未检」与「检过且干净」混淆，如实记录：Step 7 在本轮**没有**产生任何 🛑 Blocker，也没有需要降级为 Advisory 的发现。上一次验证之后被改动的 7 个文件（PLAN、SUMMARY、REVIEW、REVIEW-FIX、REVIEW-DISPOSITION、VALIDATION、SECURITY）与 SKILL.md（mtime 2026-12-27T17:19:28Z，晚于上次 `verified: 2026-12-27T17:00:47Z`）全部重新扫描，结果见「Anti-Patterns Found」。

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 路由表 + 门 1 + 门 2 + 安全合规 + 测试卫生 + ROUT-06 规则 + 四个示例行 + 证据标注；LOCAL-ONLY；min_lines 150；contains "Routing Table" | ✓ VERIFIED | L1 存在：V-00 exit 0；L2 实质：181 行（≥ 150），无 TBD / FIXME / XXX / TODO / HACK / PLACEHOLDER，`verify.artifacts` `all_passed: true`、`issues: []`（验证者复跑）；L3 接线：`skill-manifest --skills-dir .claude/skills` 列出它（V-01 exit 0），PLAN 任务 2 的 `read_first` 第一项引用它（`37-01-PLAN.md:402`）；LOCAL-ONLY：V-07 exit 0 |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | `.planning/REQUIREMENTS.md` | Skill 各节引用 ROUT-01…ROUT-06（REQUIREMENTS.md:171-178），pattern `ROUT-0[1-6]` | ✓ WIRED | `verify.key-links` verified: true（Pattern found in source）；验证者回读：`:45`、`:94`、`:107` 各点名 ROUT-02 / ROUT-04 / ROUT-05；修订新增的 `REQUIREMENTS.md:164` / `:18` / `:22` / `:23` 引用逐一命中 |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | `.planning/ROADMAP.md` | 门 1 / 门 2 / ROUT-06 规则节逐字引用四个停点、补丁阶梯、先验证再修、执行方式（ROADMAP.md:747-755），pattern `ROADMAP\.md:749` | ✓ WIRED | `verify.key-links` verified: true；验证者逐字节比对五处引文（`:47`↔`:749`、`:77`↔`:748`、`:87`↔`:747` 至 ④、`:109`↔`:754`、`:126`↔`:755`）全部相同；V-12 n=20 |

`verify.key-links` 输出：`all_verified: true`，2/2（验证者复跑）。

### Data-Flow Trace (Level 4)

纯文档交付物，不渲染动态数据，Level 4 的「DB / fetch / 静态回退」词汇不适用。等价检查 = 把 Skill 内每条标 VERIFIED 的 `path:line` 事实回读原文件，确认不是悬空引用或标签抬价。产品文件行号由 V-08 零 diff 钉住（相对 29a03a9 字节不变），内容则由验证者亲读：

| Artifact | 事实（Skill 标 VERIFIED） | 来源 | 内容相符 | Status |
|----------|--------------------------|------|----------|--------|
| SKILL.md:116 / :177 | keep-open 在 EOF 置用户 pause 标志的机制 | `native/mpv/player/playloop.c:163-168`（`set_pause_state(…, bool user_pause)`，`opts->pause = user_pause`）、`:990-1011`（`handle_keep_open`，`opts->keep_open_pause` 为真时 `set_pause_state(mpctx, true)`） | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | 选项定义与默认值 | `native/mpv/options/options.c:628-632`（`keep-open` OPT_CHOICE + `keep-open-pause` OPT_BOOL）、`:1074`（`.keep_open_pause = true`） | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | 本库默认 | `packages/mpv_kit/lib/src/player/player.dart:129`（`'keep-open': 'yes'`）、`packages/mpv_kit/lib/src/thumbnail/worker_options.dart:41`（`'keep-open': 'always'`） | ✓ | ✓ FLOWING |
| SKILL.md:116 / :177 | `core-idle` 属性语义（修订新增） | `native/mpv/DOCS/man/input.rst:2625-2632`（「only no/false if there's actually video playing」） | ✓ | ✓ FLOWING |
| SKILL.md:115 / :177 | 真实 bundle 的 CI 权威写法 | `.github/workflows/flutter-plugin.yml:81-104`（`MPV_KIT_LIBMPV_PATH` → `GITHUB_ENV`、lib 目录 → `GITHUB_PATH`、`MPV_KIT_REQUIRE_LIBMPV=1`）、`.github/workflows/native-verify.yml:472-478`（`export PATH="$libdir:$PATH"`）、`README.md:89-101` | ✓ | ✓ FLOWING |
| SKILL.md:117 / :177 | golden 只守渲染器状态机、不承载字幕断言 | `native/tests/video_renderer_golden_sw.cc:1-15`（fake libmpv，「libmpv is neither linked nor loaded」）、`native/tests/golden/sw.txt:8-21`（14 行，0 处字幕行型） | ✓ | ✓ FLOWING |
| SKILL.md:35 / :177 | 代码评审运行点（修订新增，IN-01） | `C:\Users\REDACTED\.zcode\gsd-core\bin\lib\capability-registry.cjs:1051-1058`（`workflow.code_review_point` 默认 `execute:post`）；`.planning/config.json` 无该键 | ✓ | ✓ FLOWING |
| SKILL.md:39 / :177 | `gsd_run` 须自带启动器（修订新增，IN-05） | `C:\Users\REDACTED\.zcode\gsd-core\references\agent-skills-bootstrap.md:39-40`（「Not every agent file defines `gsd_run`, so supply it as above rather than assuming your init did」） | ✓ | ✓ FLOWING |
| SKILL.md:18 / :133 / :177 | `read_first` 只存在于任务块（修订新增，IN-04） | `C:\Users\REDACTED\.zcode\gsd-core\templates\phase-prompt.md:70-86`（`<read_first>` 在 `:73` 与 `:86`，均在 `<task>` 块内） | ✓ | ✓ FLOWING |
| SKILL.md:37 / :101 / :177 | 本机 Mimosa 插件钩子自动运行（修订新增，IN-02） | `C:\Users\REDACTED\.zcode\cli\plugins\cache\zcode-plugins-official\mimosa\1.0.4\hooks\hooks.json:4-37`（PreToolUse 数组：`Edit\|Write\|MultiEdit` 写文件扫描 + `Bash` Git 门禁） | ✓ | ✓ FLOWING |
| SKILL.md:177 | 执行者矩阵定义文件层 | `C:\Users\REDACTED\.zcode\gsd-core\agents\gsd-*.md` 与 `C:\Users\REDACTED\.claude\agents\gsd-*.md` | ✓（36 / 29 / 36；`tools:` 均 `:4`；各 11 个含 Context7 类；0 个含三件证据工具） | ✓ FLOWING |
| SKILL.md:32 / :146 | 4 个先例 skill 每步都是 MCP 调用 | `.claude/skills/{debug-issue,explore-codebase,refactor-safely,review-changes}/SKILL.md`（23 / 24 / 24 / 27 行，各引用 6 / 10 / 8 / 5 个不同 `*_tool`；均未跟踪） | ✓ | ✓ FLOWING（但无行内标签——IN-09 第 2 项） |
| SKILL.md:151-163 / :177 | ROUT-06 留痕示例（5 个受影响文件 / `unresolved_call_sites` 1189） | code-review-graph MCP | 验证器无法复现（无 MCP）；编排者陈述 2026-12-28 复跑数字相同 | ⚠️ STATIC（带日期与执行者；列人工项 9；牵动禁令 2） |

### Behavioral Spot-Checks

纯文档阶段无可执行入口（Step 7b 按规则可跳过）。作为可运行证据，验证者在 HEAD `616bf10` 把 PLAN 内联的 17 条确定性检查（V-00…V-13、V-07…V-10）在自己的进程里逐条原样复跑：

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| V-00 文件存在 | `test -f .claude/skills/mpv-kit-task-router/SKILL.md` | exit 0 | ✓ PASS |
| V-01 manifest 列出（triggers ≥ 5） | `node gsd-tools.cjs skill-manifest --skills-dir .claude/skills \| node -e …` | exit 0 | ✓ PASS |
| V-02 frontmatter 四行 | `node -e …`（`---` / `name` / `description` ≤ 1024 / `---`） | exit 0 | ✓ PASS |
| V-03 8 个带英文关键词的二级标题 | `for h in 'Routing Table' … 'Evidence Labels'; do grep -q "^## .*$h" …` | n=8，exit 0 | ✓ PASS |
| V-04 路由表四列 ≥ 11 行 | `awk '/^## .*Routing Table/…' && grep -q '^| .*Skill.*Agent.*Tool.*Executor' …` | 12 行（表头 + 11 数据行），exit 0 | ✓ PASS |
| V-05 门锚点 13 个 | `for t in SUBI-05 … UNVERIFIED; do grep -qF -- "$t" …` | n=13，exit 0 | ✓ PASS |
| V-05b 合规 / 卫生 / ROUT-06 锚点 12 个 | `for t in 'python -I' … Recommendation; …` | n=12，exit 0 | ✓ PASS |
| V-06 四个样本行 | `awk '/^## .*Worked Examples/…' && test … -ge 4 && …` | 表头 1 + 数据行 4，exit 0 | ✓ PASS |
| V-11a 外部接入检测器 | `node …/lib/api-coverage.cjs --json < SKILL.md \| node -e …` | exit 0（detected=false） | ✓ PASS |
| V-11b 假设变更检测器 | `node …/lib/assumption-delta.cjs --json < SKILL.md \| node -e …` | exit 0（detected=false） | ✓ PASS |
| V-12 ROADMAP 行号锚点 20 个 | `awk 'NR==744 && /^\*\*[^*]+\*\*$/' … && for p in '746 run_all.sh' … '847 keep-open-pause' …` | n=20，exit 0 | ✓ PASS |
| V-12b 其他文档行号锚点 15 个 | `for p in '.planning/REQUIREMENTS.md 22 mock' … '.planning/REQUIREMENTS.md 164 python -I' 'native/mpv/DOCS/man/input.rst 2625 core-idle'` | n=15，exit 0 | ✓ PASS |
| V-13 与 `skill_text` 逐字节一致 + LF / 无 BOM / 单个结尾换行 | `diff <(tr -d '\r' < 37-01-PLAN.md \| awk '/^````markdown$/…') <(tr -d '\r' < SKILL.md) && node -e …` | exit 0；首 3 字节 `2d 2d 2d`、末 2 字节 `82 0a`、CR 计数 0 | ✓ PASS |
| V-07 local-only | `git ls-files` 空 && `git status --porcelain` `??` && 暂存区不含 && `git log -- .claude/skills` 空 | exit 0（四项原始输出见 Truth 9） | ✓ PASS |
| V-08 零产品 diff | `git diff --name-only 29a03a9 -- packages native .github ':(exclude)**/.claude/**'` 空 && 非宿主未跟踪为空 && 四保护路径 diff 空 | exit 0（三子句全空） | ✓ PASS |
| V-09 制品门 | `node gsd-tools.cjs query verify.artifacts 37-01-PLAN.md` | `all_passed: true`，exit 0 | ✓ PASS |
| V-10 封存门 | `node gsd-tools.cjs check api-coverage.verify-pre 37 --raw` | `"block": false`，含 `matrix not required`，exit 0 | ✓ PASS |
| 五处「逐字」引文 | node 剥离 `> ` / `- ` 后比对 | 四处相同 + 一处逐字前缀 | ✓ PASS |
| 修订范围 | `git diff -U0 2262e2d c2dfa1d -- 37-01-PLAN.md` 的围栏内差异行 | 恰 13 行 = SKILL 第 12、18、35、37、39、79、99、101、116、120、133、146、177 行；围栏前后均 181 行；五处引文行未动；修订前围栏 sha256 `21727ad0…ac7c5a` 与 SUMMARY 所记相同 | ✓ PASS |
| 提交链 | `git cat-file -t` 对 0ddb6f0 / c2dfa1d / 672b1a6 / 2a8aba3 / 3a724cc / 616bf10 / 62374f2 / f220e5e / 2262e2d | 全部为 commit；`0ddb6f0` 即第 1 次验证报告（human_needed，12/12） | ✓ PASS |

17/17 exit 0。SUMMARY「修订轮次 1」与 37-VALIDATION.md 所记的数字（n = 20 / 15 / 13 / 12 / 8；181 行 / 31,932 字节 / sha256 `ad67bcd6…`）与验证者独立复跑一致，但本结果为验证者自己的进程所得，不引用任何人的陈述。

### Probe Execution

| Probe | Command | Result | Status |
|-------|---------|--------|------|
| （无） | `find scripts -path '*/tests/probe-*.sh'` → 0；PLAN / SUMMARY 中 `probe-*.sh` 引用 → 0 | 无声明探针 | N/A |

PLAN 的 `<probe_receipt>` 是规划期的 Spec-less 边界探针回执（6 条显式假设），不是可执行探针；无可运行对象。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|------------|-------------|--------|----------|
| ROUT-01 | 37-01-PLAN | 路由表 = 任务类型 → skill + agent + 工具 + 执行者；子 agent 无 MCP 显式处理；查询限定 `packages/`；FFI 边读源码 | ✓ SATISFIED（语义面待人工签核，项 1 / 6） | Truth 1 证据；`:21`、`:27`、`:138` |
| ROUT-02 | 37-01-PLAN | 「关键技术细节必须提问」门：四个停点 + 呈报格式 | ✓ SATISFIED（人工签核，项 2） | Truth 2 证据 |
| ROUT-03 | 37-01-PLAN | 「先验证再修」门：探针 → 命中才修 → 三档标签 → `file:line` | ✓ SATISFIED（人工签核，项 3；路由表「门」列的传导残留见 IN-08） | Truth 3 证据 |
| ROUT-04 | 37-01-PLAN | 安全与合规路由五项 | ✓ SATISFIED（人工签核，项 4） | Truth 4 证据 |
| ROUT-05 | 37-01-PLAN | 测试卫生路由四项 | ✓ SATISFIED（人工签核，项 4） | Truth 5 证据 |
| ROUT-06 | 37-01-PLAN | ROUT-06 规则 + 影响面查询留痕 | ✓ SATISFIED（人工签核，项 5 / 9） | Truth 6 证据 |

**孤儿检查：** REQUIREMENTS.md:414-419 把且仅把 ROUT-01…ROUT-06 映射到 Phase 37（均 Complete）；全文件的 `**ROUT-0N**` 标识恰为这 6 个，没有其他 ID 指向本阶段——无孤儿。PLAN `requirements:` 字段列出全部 6 个；阶段目录只有一个 PLAN。ROUTE-01 条文括号内的占位目录名 `gsd-task-router/` 已由 U37-1 定稿为 `mpv-kit-task-router`（REQUIREMENTS 原文「名称阶段内定稿」允许）。

### Test Quality Audit

不适用——本阶段无测试文件、无需求关联测试（纯文档阶段；37-VALIDATION.md 明确「没有任何 Dart / Flutter 测试被运行」）。禁用测试 / 循环测试 / 断言强度均无对象。

### Decision Coverage

跳过——本阶段无 CONTEXT.md（`ls` 命中 0）；用户锁定决策 = U37-1…U37-6，落实位置在 `37-01-PLAN.md:68-79` 逐条可见。

### Anti-Patterns Found

债务标记扫描（TBD / FIXME / XXX / TODO / HACK / PLACEHOLDER）：SKILL.md、37-01-PLAN.md、37-01-SUMMARY.md、37-REVIEW.md、37-REVIEW-FIX.md、37-REVIEW-DISPOSITION.md、37-VALIDATION.md、37-SECURITY.md、COVERAGE.md 均 0 命中。

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `37-01-PLAN.md`（禁令 2）vs `.claude/skills/mpv-kit-task-router/SKILL.md` | PLAN:48 vs SKILL:151、:177 | 禁令 2 字面写「图谱影响面留痕必须保持 UNVERIFIED / CLAIMED 标注」，而 Skill 把留痕示例标为「VERIFIED · 编排者 2026-12-27 实跑」；同一位规划者在 PLAN:26（truth）与 PLAN:335 又把它写成「编排者实跑的留痕示例」 | ⚠️ Warning | judgment 档禁令，须用户裁定（项 7，与项 9 联动）。按引语限定（「不得把**未经一手实测的**陈述写成 VERIFIED」）读：示例系编排者实跑，带执行者与日期，标签诚实，未违反；按字面（「必须保持 UNVERIFIED / CLAIMED」）读：相悖。验证器无法复现该实跑，不能替用户二选一。两种读法都不使 Truth 6 失败（truth 的措辞是「编排者实跑的留痕示例」，与 Skill 一致） |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 33 / 35 / 36 / 39 vs 79 / 146 / 149 | 路由表「门 / 可能停点」列未承接 `:79` 写明的「门 2 外推到一切改动」：会产生改动的四行只给「调试缺陷」挂了门 2，而同一任务类型的示例行 1（SUBI-01）与行 4 都打了「门 2 ✓」（第 2 轮评审 IN-08，`open`；验证者逐行核实属实，属修订的传导残留） | ℹ️ Info | 照行 33 / 39 抄「路由」记录会漏门 2；但门 2 清单本身完整（`:79-90`），用法第 3 条（`:20`）对每个任务强制两道门——不构成 must-have 失败。是否修订 = 用户裁定（项 8） |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 18、32、146、37、90、107-109、136、138、153-162 | 若干事实无行内标签、也不在 `:177-179` 清单：Skill 发现根陈述、「4 个先例 skill 每步都是 MCP 调用」、`secure-phase`（verify:post）、对 `:754` / `:756` / `:763` 的引用、图谱工具标识（第 2 轮评审 IN-09，`open`） | ℹ️ Info | 标注纪律缺口，不是错误陈述：前四项验证者回读属实（`secure-phase` 挂载点 = `capability-registry.cjs:3991-3993`、`:5127-5129`；三个路线图行号命中）；图谱标识验证器无 MCP 未复核。不构成「抬价」（没有未实测项被标 VERIFIED）——不使 Truth 10 失败；是否修订 = 用户裁定（项 8） |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 40 | 「内存 / 性能测量」行的工具列只有指标口径（Working Set + Private Bytes）、没有工具或命令，且未进 `:179` 的 UNVERIFIED 清单（第 2 轮评审 IN-10，`open`；修订前既有文本） | ℹ️ Info | 执行者照此行不知用什么测；验证者核实仓库现无内存测量工具（受跟踪文件只命中旧里程碑证据目录的 `rtx_run.sh` / `vram_sample.ps1`）。列存在且有内容，不使 Truth 1「四列齐全」失败；是否修订 = 用户裁定（项 8） |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 27 | 「编排者 = 主会话，唯一运行三件证据工具……Mimosa……的一方」——修订轮次 1 在 `:37` / `:101` 区分了自动运行的插件钩子之后，这句措辞未同步（第 2 轮评审的措辞备注，未列为发现项） | ℹ️ Info | 指「主动取证」，与钩子自动运行不矛盾；精度问题。供项 1 签核时参考 |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 115 | 「本机 hook 缓存子目录名【UNVERIFIED】」等 UNVERIFIED 项是**如实标注的输出**，不是占位符 | ℹ️ Info | 非缺口；Skill 明写由 Phase 38 首个真实 bundle 计划钉死 |
| `37-01-SUMMARY.md` | frontmatter `actuals.tokens` 注释、:96-:97 | 「17,701 chars」「28,999 字节」「33 个被引行号锚点」是修订前的历史值 | ℹ️ Info | SUMMARY「修订轮次 1」f 项已声明被取代（31,932 字节、35 个锚点），`actuals` 原始字段按 g 项有意未改；引用时以 f 项为准 |
| `.planning/ROADMAP.md` | 852 等 12 处 | `**Plans**: TBD` | ℹ️ Info | 未规划阶段的路线图模板惯例；在基线 29a03a9 已有 13 处，本阶段反而消掉 1 处（Phase 37 的 Plans 行）——非本阶段债务，不触发债务标记门 |

**分级依据：** 没有 🛑 Blocker——12 条真相无 FAILED、制品门与关键链接门全绿、无债务标记。IN-08 / IN-09 / IN-10 为 Info 级（Info 项按定义不触发门），验证者独立核对后认为均不使任何 must-have 失败，理由见表；它们是否值得再开一轮修订，由用户裁定，本报告既不写成「已处理」也不替用户判定可以忽略。唯一的 Warning 是禁令 2 的读法问题，属 judgment 档，按 ADR-550 D4 本就必须由人裁定。

**第 1 轮评审 8 条发现的回归核对：** WR-01、IN-01…IN-07 在 37-REVIEW-DISPOSITION.md 均为 `fixed`。验证者独立核实：围栏内恰改 13 行（见 Spot-Checks）；`wave:post` 在 SKILL.md 出现 0 次；`:35` 已挂「调试缺陷 → 门 2」；`:37` / `:101` 已区分两种 Mimosa 机制；`:79` / `:146` 已写明外推；`:18` / `:133` 的 `read_first` 口径一致；`:39` 已带启动器说明；`:116` 已补两档标注；`:99` 已补 `REQUIREMENTS.md:164`、`:120` 已改现行出处。上一次报告的人工项 8（8 条 open 发现的分流）已由用户裁定「全部采纳」并落实，视为关闭。

### 禁令核对（judgment 档，6 条）

**unverified-prohibition — human review recommended。** 以下为验证器的**非权威**判断；judgment 档禁令无 wired 强制检查，按 ADR-550 D4 须由用户逐条裁定，不得静默吸收进 `passed`。

| # | 禁令（PLAN `must_haves.prohibitions`） | 验证器核对 | 非权威判断 |
|---|----------------------------------------|-----------|-----------|
| 1 | 不得赋予任何执行者自行放行停点的权限 | `:47`「停点不自行放行」；`:59`「编排者与任何子 agent 都无权代替用户通过停点；呈报后等用户裁定」；`:70` 模板「等用户裁定」；全文未见自行通过措辞 | 未违反 |
| 2 | 不得把未经一手实测的陈述写成 VERIFIED：未实测的规避、探针观测点、进程清理命令、图谱影响面留痕必须保持 UNVERIFIED / CLAIMED | 标 VERIFIED 的全部源码 / CI / README / golden / 运行时引用验证者逐行回读相符（见 Data-Flow）；规避效果（`:116`、`:178`）、清理命令（`:118`、`:179`）、探针观测点（`:147`、`:149`、`:179`）均标 CLAIMED / UNVERIFIED。**图谱影响面留痕**：`:151` / `:177` 标「VERIFIED · 编排者 2026-12-27 实跑」——按引语限定读未违反（前提：实跑属实，验证器无法复现）；按字面读与「必须保持 UNVERIFIED / CLAIMED」相悖 | **待裁定**（项 7；与项 9 联动） |
| 3 | 不得把 sleep / retry / 重跑直到绿写成处置；不得模糊「测过且通过」与「因环境没跑」 | `:90` 逐字禁止掩盖（引 ROADMAP.md:756、:763，验证者回读两行命中）；`:60`「没跑的验证写「因环境没跑」，不写成通过」；`:38` 两类结论分开写 | 未违反 |
| 4 | 不得把逆向 / 反汇编 / 反编译（含 REA）路由到 PotPlayer 二进制 | `:98`「REA 不用于任何 PotPlayer 二进制」；执行者列「REA 只用于许可证允许的对象」 | 未违反 |
| 5 | 不得允许未经人工审查运行第三方脚本、脚本入库、或在隔离只读目录外执行下载物 | `:99` 人工审查全文 → 独立空目录 `python -I` → 不入库；`:100`「不在隔离目录外执行任何下载物」；`:149` 样本行 4 同序 | 未违反 |
| 6 | 不得在 Mimosa 结论不完整时允许宣称项目安全 | `:101` 两种机制结论不完整时都「**不得宣称项目安全**」；`:126` 逐字条文同句；37-SECURITY.md 亦明写「不对项目整体安全下结论」 | 未违反 |

### Human Verification Required

前 6 项为 PLAN 任务 2 的 `<human-check>` 原样收割（U37-6 推迟到阶段末；`<test>` / `<expected>` / `<why_human>` 未改动），每项附验证器独立核对结果供签核参考；后 3 项为验证器追加。

### 1. 路由表执行者列 vs 工具事实

**Test:** 逐行读 SKILL.md「路由表」节，对照 37-RESEARCH.md §Q1 执行者矩阵（:96-:106）
**Expected:** 11 行每行「执行者」与工具事实一致：凡需 code-review-graph / `gh` / Mimosa 的步骤执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作（ROUT-01）；路由表前言只把三件证据工具归编排者，没有「唯一持有 MCP 工具」的说法；「用法」第 4 条与「证据标注」节把执行者矩阵写成两层事实（定义文件层 VERIFIED = `tools:` 行未列三件证据工具；运行时层 CLAIMED = 授予因会话而异的编排者观察），没有任何一条 VERIFIED 陈述与 agent 定义文件相悖
**Why human:** 路由去向是否合理无法 grep，只能人读
**验证器核对：** 11 行逐行读过——`gh` / code-review-graph / Mimosa 步骤均写为编排者动作，执行器侧只有读源码 / 跑测试 / 写代码；`:27` 措辞为「唯一运行三件证据工具……的一方」（是「运行」不是「持有」，但 IN-02 修订后 Mimosa 钩子自动运行，此句略滞后——见反模式表）；定义文件层陈述重数相符（36 / 29 / 36、11 / 11、0）；§Q1 矩阵「所有 GSD agent 对 code-review-graph / Mimosa / REA 一律 cannot」与路由表一致。

### 2. 门 1 vs 条文

**Test:** 对照 ROADMAP.md:749 与 REQUIREMENTS.md:174 逐条核对 SKILL.md「门 1」节
**Expected:** 四个停点 (a)(b)(c)(d) 的编号、所属阶段与需求号逐字一致；呈报格式四段逐字为「问题 / 已核实事实 / 可选方案与后果 / 建议」；节内明写「停点不自行放行」，没有任何允许执行者或编排者自行通过停点的措辞（ROUT-02；禁令 1）
**Why human:** 条文一致性与「自行放行」措辞的判断需人读
**验证器核对：** `:47` 与 ROADMAP.md:749 逐字节相同（285 字符）；`:49-54` 四行阶段 / 需求号与 ROADMAP.md:749 / :807 一致；`:59` 明写不自行放行。修订轮次 1 未动本节的任何一行。

### 3. 门 2 流程走查（#19022 样本）

**Test:** 拿 Phase 38 的 #19022 样本把 SKILL.md「门 2」清单走一遍
**Expected:** 七步可照做：探针先行 → 命中才修（不复现也是结论）→ 三档标签 → file:line → 启动日复核 → 严格补丁阶梯（与 ROADMAP.md:747 逐字一致）→ 禁止掩盖；节内没有 sleep / retry / 重跑直到绿之类的处置，未实测项没有被写成 VERIFIED（ROUT-03；禁令 2、3）
**Why human:** 流程可执行性与证据标注的诚实度需人判断
**验证器核对：** 七步各带具体做法；`:87` 阶梯与 ROADMAP.md:747 逐字相同至 ④；`:90` 禁止掩盖；样本行 2（`:147`）把 #19022 的两个未实测观测点标 UNVERIFIED / CLAIMED。修订在 `:79` 新增的「适用范围的显式外推」说明是本 Skill 的纪律声明、不是条文原文，且已如实标注——它是否该写、写成什么样，随项 8（IN-08）一并裁定。

### 4. 合规五项 + 卫生四项

**Test:** 对照 REQUIREMENTS.md:176-177 核对 SKILL.md「安全与合规路由」与「测试卫生路由」两节
**Expected:** 合规五项（许可证 / PotPlayer 禁止逆向、脚本审查 + `python -I` + 不入库、下载隔离只读、Mimosa 不完整不称安全、`gh` 经代理）与卫生四项（真实 bundle、keep-open 规避先实测钉死、属性值断言、清理残留进程）无遗漏、无相悖表述；PotPlayer 行明确写 REA 不用于其任何二进制；Mimosa 行明确写结论不完整不得宣称项目安全；未实测项标 CLAIMED / UNVERIFIED（ROUT-04、ROUT-05；禁令 4、5、6）
**Why human:** 条文一致性需要人读；这三条是合规 / 安全禁令，机器只能查锚点
**验证器核对：** 五项 ↔ `:98`–`:102`、四项 ↔ `:115`–`:118` 一一对应，无遗漏；REA 与 Mimosa 两句明写（Mimosa 一句修订后同时约束两种机制，更严）；规避效果 / 清理命令 / `sub-text` 随 TICK 更新 / 断言配方本身均未标 VERIFIED。

### 5. 四个示例行 + ROUT-06 规则

**Test:** 对照 ROADMAP.md:828-:829（Success Criteria 1–2）与 :839-:848（阶段注意全组；行号按 HEAD d512282 复测）核对 SKILL.md「示例路由行」节的四行与「ROUT-06 规则」节
**Expected:** 四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911）；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）
**Why human:** 样本行与 Phase 38 需求是否一致需要结合上下文判断
**验证器核对：** 四行停点归属与 ROADMAP.md:841（#19054 / #18911 归停点 (a)）、:843（#16580 无修复 PR；#18676 不带 PR #18911）、:839（SUBI-01 首项）一致（验证者回读各锚点命中）；两条附则在 `:136`、`:138`；REQUIREMENTS.md:182 / :183 / :188 命中 SUBI-01 / -02 / -07。留痕示例数字验证器无法复现（项 9）。

### 6. description 何时用

**Test:** 运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符
**Expected:** 前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）
**Why human:** 触发是模型判断，只能人看 description 是否说清何时用
**验证器核对：** description 行未在修订的 13 行内（sha 与修订前相同）；值 561 字符；以「任务路由与两道门（mpv_kit 项目内 Skill，Phase 38 起每个阶段必读）。写计划或执行任何改动前先读本 Skill」开头，前 250 字符内含「两道门」。一手观察：验证器本会话的 Skill 工具可用列表不含项目 `.claude/skills` 下的任何 skill——与 `:18`「ZCode 运行时的 Skill 发现根不含 `.claude/skills`，只能靠读文件加载」一致，因此 Phase 38 必须按 `:18` 用 `read_first` 读文件加载。

### 7. 六条 judgment 档禁令的裁定

**Test:** 逐条裁定 PLAN `must_haves.prohibitions` 的 6 条 judgment 档禁令（见「禁令核对」表）
**Expected:** 每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps
**Why human:** judgment 档禁令无 wired 强制检查，按 ADR-550 D4 不得静默通过
**验证器说明：** 上一次报告对 6 条均判「未违反」。本次验证器对禁令 2 的核对更进了一步，发现其字面与 Skill 的 VERIFIED 标签存在张力（见反模式表 Warning 行），因此改为「待裁定」——这比上一次的表述更保守，原因是验证器无法复现编排者的实跑，不能替用户确认标签成立的前提。

### 8. 第 2 轮代码评审 3 条 `open` Info 发现的裁定

**Test:** 对 37-REVIEW-DISPOSITION.md 中 3 条 `open` 发现（IN-08、IN-09、IN-10）做裁定
**Expected:** 每条离开 `open`：fixed（先改 PLAN `skill_text` 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13）/ deferred（写明理由与承接阶段）/ skipped（写明理由）
**Why human:** 三条均为 Info 级、不使任何 must-have 失败，但都触及 Skill 自身纪律；是否再开一轮修订属用户裁定面，且修复须改已跟踪的 PLAN 正本（V-13 要求字节一致，执行器与验证器都不得直接改 SKILL.md）
**验证器说明：** 这 3 条出现在用户「全部采纳，做一轮修订」那一轮之后，编排者没有自行再开修订，如实留待裁定。验证器独立核实三条所述事实全部属实；对 must-haves 的影响判断见表中「分级依据」。若裁定采纳，IN-08 的两种修法（加一句总则 / 逐行补「门 2（通用形式）」）与 IN-10 的修法（工具格改「测量命令【UNVERIFIED】」并进 `:179` 清单）评审报告已给出，均可落在正本后重跑 V-13。

### 9. 留痕示例的 MCP 复现

**Test:** 编排者用 `get_impact_radius_tool` 对两份保护面文件重跑一次影响面查询，与 SKILL.md:151-163 留痕示例比对
**Expected:** 数字一致（5 个受影响文件 / unresolved_call_sites 1189），或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕
**Why human:** 需要 code-review-graph MCP；子 agent（含验证器）没有该工具，无法复现
**编排者陈述（非验证器证据）：** 编排者已于 2026-12-28 在 `packages/` 范围用 `get_impact_radius_tool` 复跑：`unresolved_call_sites: 1189`、`unmatched_files: []`、受影响文件 5 个，与 SKILL.md 第 151–163 行一致。验证器按「编排者陈述」对待，保留本项；本项的确认结果同时决定禁令 2 的裁定（项 7）。

### Gaps Summary

**没有缺口。** 12 条合并 must-haves 全部 VERIFIED：交付物 `SKILL.md`（181 行 / 31,932 字节 / sha256 `ad67bcd6…dcf7c`，验证者实测）与 PLAN `skill_text` 正本逐字节一致，且正本在磁盘、提交 `c2dfa1d` 与 HEAD 三处相同；17 条确定性检查在 HEAD `616bf10` 由验证者独立复跑全部 exit 0；五处「逐字」引文与路线图现行文本逐字节相同；Skill 内标 VERIFIED 的源码 / CI / 运行时锚点与定义文件层数字经回读 / 重数全部相符；修订范围恰 13 行、引文行未动；产品目录相对 29a03a9 零 diff、SKILL.md 保持未跟踪；需求 ROUT-01…06 全部有归属、无孤儿。

**状态为 `human_needed` 而非 `passed` 的原因**（Step 9 规则 2：只要人工验证节非空就不能 `passed`）：

1. PLAN 按 U37-6 把 6 项语义审阅显式推迟到阶段末——37-VALIDATION.md 因 `nyquist_compliant: false` 判为 PARTIAL，这些属性 grep 不可见，必须由人签核。
2. 6 条 judgment 档禁令按 ADR-550 D4 必须由人逐条裁定。其中禁令 2 本次由验证器标为「待裁定」：其字面要求「图谱影响面留痕必须保持 UNVERIFIED / CLAIMED」，而 Skill 把留痕示例标为 VERIFIED（编排者实跑）——两种读法结论不同，且取决于一项验证器无法复现的外部事实。
3. 第 2 轮代码评审新增 3 条 Info（IN-08、IN-09、IN-10）在处置台账中均为 `open`，编排者未自行再开修订，留待用户裁定。验证器独立判断三条均不使 must-have 失败（理由见反模式表），但不替用户决定是否忽略。
4. ROUT-06 留痕示例（5 / 1189）来自编排者的 MCP 实跑（编排者陈述 2026-12-28 复跑相同），验证器无 MCP 工具无法复现。

**对 Phase 38 的提示：** SKILL.md 是 LOCAL-ONLY 文件，完整性只靠 V-13 对照已跟踪的正本——在别的检出目录里该文件不存在，恢复方法 = 从 `37-01-PLAN.md` 第 116–296 行逐字提取；37-SECURITY.md 建议每个阶段启动日先复跑 V-13 再信任本地副本。Goal 中「Phase 38 起每个阶段都经它路由」只能在 Phase 38 规划时复核（见 Deferred）。

---

_Verified: 2026-12-27T18:05:50Z_
_Verifier: Claude (gsd-verifier)_
