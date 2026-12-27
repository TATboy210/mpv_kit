# Phase 37: ROUT GSD 任务路由 Skill - Research

**Researched:** 2026-12-27
**Domain:** 纯文档阶段——在 `.claude/skills/` 下新增一个项目内任务路由 Skill（一个 `SKILL.md`），零产品代码改动；研究重点是 GSD 1.25.0 的执行 / 验证机制、项目 Skill 的加载路径、封存期检测器，以及路由 Skill 必须编码的两道门与测试卫生事实
**Confidence:** HIGH（本仓库文件、GSD 源码与命令输出均本会话亲手读到 / 跑到；少数运行期行为与运行时工具集显式标 UNVERIFIED）
> **勘误（2026-12-27，修订期补记；正文未改写）**：本文引用的 `.planning/ROADMAP.md` 行号 ≥ 816 均在提交 `29a03a9` 的路线图上测得；自 `d512282` 起（Phase 37 的 Plans 行由一行变四行）这些行号一律 +3（例：原 :825 = 现 :828，原 :836 = 现 :839，原 :841 = 现 :844，原 :844 = 现 :847）；行号 < 816 的引用不受影响。以 `.planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 及其 `skill_text` 的行号为准（执行日由该 PLAN 的 V-12 复核锚点）。

> **证据标注（本阶段统一沿用 ROADMAP.md:748 / SUMMARY.md:10 / ADVISORY-patch-ladder.md:5 的三档）：**
> **VERIFIED** = 本次调研亲手读到文件行或亲手跑出命令输出（标注 `path:line` 或命令输出；编排者本会话观察到的标「编排者观察」）；
> **CLAIMED** = 有来源陈述（ROADMAP / REQUIREMENTS / SUMMARY / ADVISORY / 编排者记忆），本次未独立复核；
> **UNVERIFIED** = 没有任何人确认过，必须在 Phase 38 起实测钉死。
> 行号相对 `D:\mpv_kit\`（仓库文件）或 `C:\Users\REDACTED\`（GSD 安装）。

<user_constraints>

## 用户已锁定决策（本会话 2026-12-27；本阶段无 CONTEXT.md，以下决策等价于 CONTEXT.md `## Decisions`，必须逐条显式写进 PLAN）

来源：编排者转述的用户会话决策（`<binding_user_decisions>`），本研究不重开。

### 锁定决策

| # | 决策 | 对研究的约束 |
|---|------|--------------|
| U37-1 | Skill 名称 / 目录：`mpv-kit-task-router`，文件 = `.claude/skills/mpv-kit-task-router/SKILL.md` | 取代 ROUT-01 括号内的占位名 `gsd-task-router`（REQUIREMENTS.md:173「名称阶段内定稿」）与 ROADMAP.md:806 的候选目录 |
| U37-2 | 保持 LOCAL，**不提交进 git**（与 4 个先例 skill 一致——它们均未跟踪） | 见 §Q3：GSD 执行的默认协议是逐任务提交，PLAN 必须显式覆盖 |
| U37-3 | Skill 正文中文；frontmatter `description` 中英双语 | 见 §Q2：description 是「读不读正文」的唯一开关，措辞承重 |
| U37-4 | 本阶段不做 CONTEXT.md / discuss-phase；无独立设计决策文件 | 上表 6 条决策 + 常设约束必须由 PLAN 原文携带 |
| U37-5 | 零产品代码改动：`packages/`、`native/`、`.github/` 零 diff；本阶段只允许在 `.claude/skills/mpv-kit-task-router/` 下创建文件 | 验证命令须排除宿主状态文件（§Q9 的基线事实） |
| U37-6 | 路由 Skill 必须编码的常设项目约束（下方逐条） | ROUT-04 / ROUT-05 的直接输入 |

### 常设项目约束（路由 Skill 必须编码；U37-6）

- **保护面只读**：v3.0 统一 `RenderBackend` 生命周期、平台原生图形后端与 golden 测试不得删除、不得改架构与状态机；唯一例外 = 用户授权的两份保护面 Dart 文件纯格式化（`packages/mpv_kit/lib/src/core/mpv.dart`、`packages/mpv_kit_video/lib/src/video_controller.dart`，零语义、独立提交、先于任何 `lib/` 功能改动）。【CLAIMED · ROADMAP.md:746；REQUIREMENTS.md:13、:161（裁定 ⑤）】
- **PotPlayer 二进制永不逆向**：`D:\PotPlayer\License.txt:513` 明文禁止逆向 / 反汇编 / 反编译，REA 不用于任何 PotPlayer 二进制；净室边界 = 仅可观测行为面（纯文本资源）。【CLAIMED · ROADMAP.md:753；REQUIREMENTS.md:10；本次未读取 `D:\PotPlayer\License.txt`（超出允许读取范围）】
- **Mimosa**：扫描结论不完整时（`scanner_enobufs`，编排者实测）不得宣称项目安全。【CLAIMED · ROADMAP.md:755、:808；REQUIREMENTS.md:145（PERF-05）；SUMMARY.md:169】
- **`gh` 经本地代理** `https_proxy=http://127.0.0.1:7897`。【CLAIMED · ROADMAP.md:755、:808；SUMMARY.md:43；本次未发起网络请求】
- **严格补丁阶梯**、**先验证再修**、**四个停点与呈报格式**、**测试卫生**、**禁止掩盖**、**发布 go**：条文见 §Q5。【CLAIMED（条文出处已核实行号）· ROADMAP.md:747-757】

### 范围外（本阶段不做）

- 不另建项目内「包装 skill」包 code-review-graph（裁定 I = (a)：路由表写明执行者即可）。【CLAIMED · SUMMARY.md:168-171；ROADMAP.md:803、:808】
- 不修改 `git branch`（`feat/mpv-master-upgrade`）、不新建 / 切换分支（config `git.branching_strategy: "none"`，本阶段沿用同一工作树）。【VERIFIED · .planning/config.json:14】
- 不在 `.claude/skills/` 之外创建任何文件；不改 `.gitignore`（给 skill 加忽略规则 = 改已跟踪文件，违反 U37-5）。
- 其余里程碑级范围外项见 ROADMAP.md:759，本阶段不涉及。

</user_constraints>

<phase_requirements>

## 阶段需求（REQUIREMENTS.md:171-178 逐字；6/6 必须出现在 PLAN frontmatter `requirements:` 中）

| ID | 描述（逐字） | 研究支撑 |
|----|--------------|----------|
| ROUT-01 | 项目内 Skill（`.claude/skills/gsd-task-router/`，名称阶段内定稿）：路由表 = 任务类型 → skill + agent + 工具 + **执行者**。GSD 阶段 agent（executor / planner / researcher）没有 MCP 工具：code-review-graph / gh 社区取证 / Mimosa 的结果由编排者执行并写进 agent 提示词，子 agent 回退到读源码；code-review-graph 查询限定 `packages/` 范围（vendored mpv 会淹没结果），FFI 边解析不到时以源码直读为准 | §Q1 执行者矩阵；§Q2 加载机制；§Q8 结构；§Q9 检查 V-01 |
| ROUT-02 | 内置「关键技术细节必须提问」门：需停下的清单（补丁阶梯第 ③ 级、内存副作用停点、保护面改动授权、不可逆发布 go）与停点呈报格式（问题 / 已核实事实 / 可选方案与后果 / 建议） | §Q5 条文与行号；§Q9 检查 V-02 |
| ROUT-03 | 内置「先验证再修」门：每个社区问题或缺陷先写可在真实 bundle 上运行的复现探针，命中才修；证据标注 VERIFIED / CLAIMED / UNVERIFIED；结论必须定位到 file:line | §Q5 条文与行号；§Q9 检查 V-03 |
| ROUT-04 | 安全与合规路由：第三方二进制先查许可证（PotPlayer 禁止逆向）；第三方脚本先人工审查、再在独立空目录用 `python -I` 运行且脚本不入库；外部下载只进隔离目录、只读方式查看；Mimosa 结论不完整时不得宣称项目安全；`gh` 经本地代理 | §Q1（Mimosa / REA 的可达性）；§Q8 §5；§Q9 检查 V-04 |
| ROUT-05 | 测试卫生路由：真实 bundle（bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`）、keep-open 在 EOF 置用户 pause 标志的规避、字幕断言用属性值而非 golden、失败的 integration test 后清理挂起的 flutter_tools 与应用进程 | §Q6 四条事实的 path:line；§Q9 检查 V-05 |
| ROUT-06 | 后续每个阶段（Phase 38 起）的计划文档含「路由」行，记录该阶段各任务路由到的 skill / agent / 工具 / 执行者；改动前对将改动的文件跑一次 code-review-graph 影响面查询并留痕 | §Q2（`<read_first>` 约定）；§Q4（Phase 38 四个样本行）；§Q8 §7；§Q9 检查 V-06 |

**要求覆盖门**：`plan-phase.md:1290-1306` 逐个核对 `phase_req_ids` 是否出现在各 PLAN 的 `requirements:` 中，缺一即视为未覆盖。【VERIFIED · .zcode/gsd-core/workflows/plan-phase.md:1294-1306】
**决策覆盖门**在本阶段自动跳过（「no CONTEXT.md exists for this phase」）。【VERIFIED · plan-phase.md:1347-1348】

</phase_requirements>

## 摘要

Phase 37 是一个只产出一个未跟踪 Markdown 文件的文档阶段，但它嵌在 GSD 的「逐任务原子提交 + 封存期门禁 + Nyquist 验证」流水线里。本调研把三件事钉死：(1) **谁有什么工具**——7 个 GSD 阶段 agent 的 `tools:` 行里没有任何一个列出 code-review-graph / Mimosa / REA MCP，且 ZCode 运行时实际渲染的工具比 frontmatter 更少；因此路由表的「执行者」列是硬事实而非偏好，MCP 取证只能由编排者做并写进 agent 提示词，子 agent 回退到读源码。(2) **Skill 怎样才会被读到**——GSD agent 经 `gsd_run skill-manifest --skills-dir .claude/skills` 只看到 `name` / `description` / `triggers` / `file_path`，`description` 命中任务才读正文；而且 ZCode 的工作区 Skill 发现根是 `.zcode/skills` 与 `.agents/skills`，**不含 `.claude/skills`**，所以在本运行时里这个 Skill（与 4 个先例一样）只能靠「读文件」应用——这使 Phase 38 起每个 PLAN 的 `<read_first>` 显式列出该路径成为 ROUT-06 的实际落地机制。(3) **未跟踪交付物怎样过 GSD**——执行器协议默认「提交有意的未跟踪文件」，但仓库里有一个已执行并通过验证的先例（Phase 30 计划 30-01：唯一产出 = 本地-only、从未暂存、SUMMARY `commits: 0` 并写明原因），其 PLAN 写法可以直接复用。

另一个直接影响封存的发现：`api-coverage.verify-pre` 是 **verify:pre 的阻塞门**，在 COVERAGE.md 缺失时扫描 **PLAN 正文**；检测器只认英文动词 + 名词同子句（中文标点不切分子句）、`<大写词> API|SDK|REST|GraphQL`、以及形如 `mcp__x__y` 的行内代码。路由 Skill 文本必然提到 MCP，所以 PLAN 措辞稍有不慎（如「wires MCP」「GitHub API」「由编排者 connect 到 MCP，…」）就会在 verify:pre 阻断封存。本研究用真检测器跑了对照探针，给出确定的规避法，并建议在计划期主动写入一行 `No external API integration: …` 声明（已用真验证器核验通过）。

**首要建议：** 一个计划 `37-01-PLAN.md`（1 个写作任务 + 1 个纯验证任务），Task 1 用 Write 工具生成 `.claude/skills/mpv-kit-task-router/SKILL.md` 且**刻意不做逐任务提交**（先例 30-01，PLAN 用 `<prohibition>` + `files_modified` + `must_haves.truths`「exists LOCAL-ONLY」三件套表达），每个任务带 `<automated>` + `<fails_when>` 的确定性检查（manifest 列出、章节 grep、四个样本行、排除宿主状态后的零产品 diff、未跟踪断言），PLAN 正文把 Skill 全文放进围栏代码块并按 §Q7 的措辞规则写英文，同时在阶段目录预写 `COVERAGE.md` 声明；SUMMARY 记 `commits: 0` 并说明原因，只由 GSD 的收尾提交带上 `.planning/` 四个文件。

## 架构职责映射

| 能力 | 主责层 | 次责层 | 理由 |
|------|--------|--------|------|
| 路由表 / 两道门 / 合规与测试卫生规则的**内容** | 文档层：`.claude/skills/mpv-kit-task-router/SKILL.md`（未跟踪） | `.planning/` 的 ROADMAP / REQUIREMENTS（条文的权威出处，已跟踪） | Skill 是条文的「可执行摘要」，条文以 ROADMAP.md:747-757 为准 |
| Skill 的**发现与加载** | GSD 编排层：`gsd_run skill-manifest`（列出 name / description / triggers）→ agent 决定后 `Read` 正文 | ZCode Skill 工具（**不可用**于 `.claude/skills`） | project-skills-discovery.md:6-11；ZCode 发现根不含 `.claude/skills` |
| code-review-graph 影响面查询（ROUT-06 留痕） | 编排者（唯一持有该 MCP 的执行者） | 子 agent 回退到读源码 / grep | 所有 GSD agent `tools:` 行无 code-review-graph；`.mcp.json:3-6` 只在项目级配置了它 |
| `gh` 社区取证 / 上游状态复核 | 编排者（经代理） | 任何有 Bash 的 agent **技术上**可运行 `gh`，但子 agent 不应自行做社区取证（结果须写进提示词） | ROADMAP.md:755、:748 |
| Mimosa 深度扫描 / REA | 编排者（Mimosa 经插件 skill + Mimosa MCP，仅用户明确要求；REA 禁用于 PotPlayer） | — | GSD agent 无相应 MCP；ROADMAP.md:753、:755 |
| 写 PLAN / 路由行 / `<read_first>` | gsd-planner（编排者把路由 Skill 路径放进提示词与 PLAN） | 编排者在计划后跑 `check api-coverage.verify-pre` | ROUT-06；§Q7 |
| 写 SKILL.md（未跟踪） | gsd-executor（按 PLAN 的 `<prohibition>` 不提交） | Mimosa 提交钩子（只在 `git commit` 时触发） | §Q3 |
| 验证（must_haves / Nyquist / 安全） | gsd-verifier + `gsd-tools`（`verify.artifacts` 文件系统级、`api-coverage.verify-pre`、`validate-phase`） | 用户：人工审阅 Skill（ROADMAP.md:801「审阅即可验证」） | §Q3(b)、§Q7、§Q9 |
| 保护面 / 产品代码 | **本阶段零触碰** | 验证命令须排除 `**/.claude/**`（宿主状态文件） | §Q9 基线事实 |

## Q1 — 执行者矩阵（→ ROUT-01）

**来源事实。** 7 个 GSD 阶段 agent 的 `tools:` 行在两处安装中逐字相同：`C:\Users\REDACTED\.claude\agents\*.md:4` 与 `C:\Users\REDACTED\.zcode\gsd-core\agents\*.md:4`；两份 `gsd-tools.cjs`、`init.cjs` 经 `cmp` 字节相同（VERSION 1.25.0）。没有任何一行列出 code-review-graph、Mimosa 或 REA 的 MCP 工具。【VERIFIED · grep 输出 + cmp】项目级 `.mcp.json` 只配置了 `code-review-graph`（`http://127.0.0.1:5566/mcp`）。【VERIFIED · D:\mpv_kit\.mcp.json:1-8】

**`**Project skills:**` 行**（要求 agent 先做项目 Skill 发现）：gsd-planner.md:47、gsd-executor.md:34、gsd-plan-checker.md:62、gsd-phase-researcher.md:54、gsd-verifier.md:56、gsd-roadmapper.md:29，以及编排者未列出的 **gsd-pattern-mapper.md:38**。【VERIFIED · grep 输出】

**单元格含义：** can / cannot / UNVERIFIED；「技术 can」= 该 agent 有 Bash、命令本身已安装，但受代理与「社区取证归编排者」的流程约束。

| 执行者 | `tools:` 行（`*.md:4`，逐字） | code-review-graph MCP | `gh` 社区取证 | Mimosa 深度扫描 | REA | Context7 | WebSearch / WebFetch | 4 个包装 skill | 读源码 |
|--------|-------|-------|-------|-------|-----|-------|-------|-------|-------|
| **编排者**（主会话） | 非 subagent 定义，无 `tools:` 行 | **can**（本会话已跑 `get_minimal_context_tool` / `build_or_update_graph_tool` / `get_impact_radius_tool`）【VERIFIED · 编排者观察 F-E】 | **can**（`gh` 2.94.0 已装；经代理）【VERIFIED · `gh --version`；代理 CLAIMED · ROADMAP.md:755】 | **can**（插件 skill `mimosa:mimosa-security-scan` 在本会话 Skill 列表；它要求 Mimosa MCP，且「只在用户明确要求深度安全审计时运行」）【VERIFIED · Skill 列表 + mimosa-security-scan/SKILL.md:3,8,13】 | **can**（插件 skill `reverse-engineer-anything` 在列表；禁用于 PotPlayer 二进制）【VERIFIED · Skill 列表；CLAIMED · ROADMAP.md:753】 | UNVERIFIED（项目 `.mcp.json` 未配置；用户级配置未查） | UNVERIFIED（未观察编排者自身工具列表） | 不能经 Skill 工具调用；编排者可读文件后直接调 MCP | can |
| **gsd-planner** | `Read, Write, Edit, Bash, Glob, Grep, Skill, WebFetch, mcp__context7__*, mcp__plugin_context7_context7__*` | cannot | 技术 can | cannot（无 MCP；ZCode 是否有 Skill：UNVERIFIED） | cannot | frontmatter can / **ZCode UNVERIFIED** | WebFetch can（frontmatter）/ WebSearch cannot | cannot（无 MCP） | can |
| **gsd-executor** | `Read, Write, Edit, Bash, Grep, Glob, Skill, mcp__context7__*, mcp__plugin_context7_context7__*`；ZCode 实际 = `Read, Write, Edit, Bash, Glob, Grep`（无 Skill、无任何 MCP）【VERIFIED · 编排者观察 F-C】 | cannot | 技术 can | cannot | cannot | frontmatter can / **ZCode cannot**（观察） | cannot（`tools:` 行无） | cannot | can |
| **gsd-plan-checker** | `Read, Bash, Glob, Grep, Skill`（只读：无 Write / Edit） | cannot | 技术 can | cannot | cannot | cannot（`tools:` 行无） | cannot | cannot | can |
| **gsd-phase-researcher** | `Read, Write, Edit, Bash, Grep, Glob, Skill, WebSearch, WebFetch, mcp__context7__*, mcp__plugin_context7_context7__*, mcp__firecrawl__*, mcp__exa__*, mcp__tavily__*, mcp__ref__*, mcp__jina__*, mcp__perplexity__*, mcp__serply__*, mcp__webrouter__*`；**ZCode 本会话实际** = `Bash, Edit, Read, Skill, WebFetch, WebSearch` + 一个网页读取 MCP（无 Context7、无搜索 MCP、无 code-review-graph）【VERIFIED · 本会话自身工具列表】 | cannot | 技术 can | **不能运行扫描**（插件 skill 在列表，但它调用的 `security_scan_start` 等不在工具列表；SKILL.md:13「若工具不可用，停止并提示用户启用 Mimosa MCP 后重试」） | skill 在列表；REA 工具可用性 UNVERIFIED | frontmatter can / **ZCode cannot**（观察） | can（两者；观察一致） | cannot | can |
| **gsd-pattern-mapper** | `Read, Bash, Glob, Grep, Write` | cannot | 技术 can | cannot | cannot | cannot | cannot | cannot | can |
| **gsd-verifier** | `Read, Write, Bash, Grep, Glob, Skill` | cannot | 技术 can | cannot（无 MCP） | cannot | cannot | cannot | cannot | can |
| **gsd-roadmapper** | `Read, Edit, Write, Bash, Glob, Grep, Skill` | cannot | 技术 can | cannot | cannot | cannot | cannot | cannot | can |
| **`general-purpose` 子 agent** | 无定义文件可查 | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED |

**哪些单元格依赖运行时（Claude Code vs ZCode）。**
- **运行时无关（两处 `tools:` 行都没有）：** 所有 GSD agent 对 code-review-graph、Mimosa MCP、REA MCP 一律 cannot；plan-checker / pattern-mapper / verifier / roadmapper 对 Context7、WebSearch / WebFetch 一律 cannot。【VERIFIED · `*.md:4`】
- **依赖运行时：** Context7 与 WebFetch（planner / executor / researcher）、Skill（planner / executor / checker / researcher / verifier / roadmapper）在 frontmatter 里「can」，但 ZCode 会渲染得更少——编排者观察到 executor 无 Skill、无 MCP（F-C），本会话研究员有 Skill + WebSearch / WebFetch 但无 Context7（自身观察）。结论：**这些能力必须在派发时实测，不得按 frontmatter 假定**；路由表只把「读源码 / Bash」当作子 agent 的可靠能力。
- **`gh`：** 命令已安装对任何有 Bash 的 agent 成立【VERIFIED】，但本宿主「Shell 状态（env、函数）不跨调用保留」【VERIFIED · 本会话 Bash 工具说明】，所以代理必须在**同一条命令**里 `export`；且按 ROADMAP.md:755 社区取证归编排者。
- **`general-purpose`：** SUMMARY.md:169 称「这些工具只在编排者主会话或 Explore / general-purpose 类 agent 可用」——**CLAIMED**；本次约束禁止派生 agent，无法实测，ZCode 下全部 UNVERIFIED。

**4 个先例 skill 的可用性。** 每个先例 23–27 行、英文、每一步都是一次 code-review-graph MCP 调用（如 `debug-issue/SKILL.md:12-16` 的 `semantic_search_nodes_tool` / `query_graph_tool` / `get_flow_tool` / `detect_changes_tool` / `get_impact_radius_tool`；`review-changes/SKILL.md:12-15`；四个文件 :19-27 的 Token Efficiency Rules 要求先调 `get_minimal_context_tool`）。因此它们只对持有这些 MCP 的执行者（编排者）可用；gsd-executor 读到也无法照做。【VERIFIED · 四个 SKILL.md 通读；与 F-A 一致】

## Q2 — 项目 Skill 实际怎样被用到（→ ROUT-01 / ROUT-06）

**加载机制（GSD 层，VERIFIED）。** `project-skills-discovery.md:6-11`：
1. 检查 `.claude/skills/` 与 `.agents/skills/`（:6）；
2. 对存在的目录运行 `gsd_run skill-manifest --skills-dir <dir>`（:7）——「It lists each skill's `name`, `description` and `file_path` …, and no skill body」；
3. 「Read a skill's whole `SKILL.md` only when its `description` fits the task, or it has no `description`.」（:8）；
4. 启动器或命令失败时退化为只读各 `SKILL.md` 的 frontmatter（:9）。

所以让 GSD agent「在正确时机」加载路由 Skill 的充分条件是三层：(i) 它出现在 manifest 里；(ii) `description`（前 ~250 字符）明确说出「何时用」；(iii) 对确定性更高的场景，PLAN 的 `<read_first>` 直接给出路径（agent 无需判断）。

**正确的调用方式与真实输出形状（VERIFIED · 本会话命令输出）。** 动词是 `query` 路由表里的 `skill-manifest`（`gsd-tools.cjs:5450` `'skill-manifest': routeSkillManifest`），实现在 `lib/init.cjs:4439-4454`。从 `D:\mpv_kit` 运行：

```bash
node C:/Users/REDACTED/.claude/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills
```

输出 `.planning/tmp/p37/skill-manifest.json`（不要加 `--write`：它会把 manifest 写成 `.planning/skill-manifest.json`，`init.cjs:4444-4451`）。形状：

```json
{ "skills": [ { "name": "debug-issue",
    "description": "Systematically debug issues using graph-powered code navigation",
    "triggers": [], "path": "debug-issue", "file_path": "debug-issue/SKILL.md",
    "root": "D:\\mpv_kit\\.claude\\skills", "scope": "custom",
    "installed": true, "deprecated": false } /* …共 4 个 */ ],
  "roots": [ { "root": "D:\\mpv_kit\\.claude\\skills", "scope": "custom", "present": true, "skill_count": 4 } ],
  "installation": { "gsd_skills_installed": false, "legacy_claude_commands_installed": false },
  "counts": { "skills": 4, "roots": 1 } }
```

不带 `--skills-dir` 时扫描全部规范根（`.claude/skills`、`.agents/skills`、`.cursor/skills`、`.github/skills`、`.codex/skills` 及全局根，`init.cjs:4222-4292`）。每个条目的字段：`name`（frontmatter `name`，缺省 = 目录名）、`description`（frontmatter，缺省空串）、`triggers`、`path`、`file_path`、`root`、`scope`、`installed`、`deprecated`（`init.cjs:4336-4375`）。

**`triggers` 是一个被低估的机制（VERIFIED · init.cjs:4350-4363）。** 正则在**正文**（frontmatter 之后）匹配行首的 `TRIGGER when: …`：

```js
const triggerLines = block.rest.match(/^TRIGGER\s+when:\s*(.+)$/gmi);
```

要求：行在**第 0 列**以 `TRIGGER when:` 开头（前面不能有列表符、缩进或 HTML 注释）。`triggers` 不受 description 的 ~250 字符截断影响，等于给 agent 的第二组「何时读」线索。4 个先例的 `triggers` 都是 `[]`。

**ZCode 运行时的发现根（VERIFIED · 官方插件指南 `zcode-guide/0.3.0/skills/diagnosing-skills/SKILL.md:12-31`）。** 发现顺序：显式配置根 → `~/.zcode/skills` → `~/.agents/skills` → 工作区 `.zcode/skills` → 工作区 `.agents/skills` → 已启用插件根（:14-19）。**`.claude/skills` 不在其中**。本会话的 Skill 工具列表确实没有 `debug-issue` 等 4 个先例【VERIFIED · 自身观察】，印证编排者观察 F-C：在 ZCode 里路由 Skill 只能靠「读文件」应用。同一文件给出硬限制：
- frontmatter 是「flat `key: value` lines (indented keys are ignored; use `>` or `|` for multi-line values)」，认可的键只有 `name`、`description`、`when_to_use`、`license`、`metadata`（:25）；
- `description` 缺失或 **超过 1024 字符 → skill 被丢弃**（:27、:47）；
- 呈现给模型时 `description` **截断到约 250 字符**，「front-loading the trigger wording within the first ~250 characters」（:31、:42）。

（Claude Code 对 `.claude/skills` 的同名限制本次未核实 → [ASSUMED]：1024 字符上限。）

**推荐的 `description`（中英双语、单行、无 ASCII「: 」、承重词前置；已用真 manifest 与两个检测器验证）。**

```yaml
name: mpv-kit-task-router
description: 任务路由与两道门（mpv_kit 项目内 Skill，Phase 38 起每个阶段必读）。写计划或执行任何改动前先读本 Skill — 把任务类型路由到 skill + agent + 工具 + 执行者，过「关键技术细节必须提问」与「先验证再修」两道门，并套用安全合规与测试卫生规则。EN — GSD task router for mpv_kit. Read before planning or executing ANY mpv_kit phase/plan — route each task type to skill + agent + tool + executor, apply the two gates (ask before key technical details, verify before fix) plus security/compliance and test-hygiene rules. Triggers — writing PLAN.md routing rows, code-review-graph impact queries, community or upstream bugs, real-bundle tests, protected-surface edits.
```

实测（`.planning/tmp/p37/skills-test2/`）：`name=mpv-kit-task-router`，`description` 561 字符，前 250 字符 = 中文触发句 + 英文触发句开头，`file_path=mpv-kit-task-router/SKILL.md`；对该文本跑 `api-coverage.cjs` 与 `assumption-delta.cjs` 均 `detected=false`。【VERIFIED · 命令输出】注意 YAML 明文标量内不要出现 ASCII「: 」（用「—」或全角「：」）：GSD 的解析器容忍（探针 A 实测），但严格 YAML 解析器会判错。

**推荐的 `TRIGGER when:` 行（正文第 0 列；5 行全部被 manifest 解析）。**

```
TRIGGER when: planning or executing any mpv_kit GSD phase from Phase 38 on (every PLAN.md carries routing rows)
TRIGGER when: a task will modify packages/, native/, .github/ or the protected surface (run the code-review-graph impact query first, scoped to packages/)
TRIGGER when: a community issue, an upstream mpv/libass bug, or any defect must be verified before a fix is written
TRIGGER when: gh, MCP evidence tools (code-review-graph, Mimosa), REA, third-party scripts or external downloads are involved
TRIGGER when: tests must run against the real libmpv bundle, or an integration test failed and left processes behind
```

**Phase 38 起 PLAN 应采用的 `<read_first>` 约定（→ ROUT-06）。** `<read_first>` 是任务级元素，列出执行者在动手前必须读的文件（`templates/phase-prompt.md:73`、:86；反面例子「Missing read_first (executor modifies files it hasn't read)」:474-482；正面例子 :492-503）；先例 `30-01-PLAN.md:88-93` 用它列出「节选 + 用途」。建议固定写法：
1. 每个会改产品代码 / 测试，或需要做路由判断的任务，`<read_first>` 的**第一项**固定为 `.claude/skills/mpv-kit-task-router/SKILL.md`，其后才是该任务的 source-of-truth 文件；
2. PLAN 的 `<context>` 块加一行 `@.claude/skills/mpv-kit-task-router/SKILL.md`（`@` 引用约定见 phase-prompt.md:56-65）；
3. 编排者派发 planner / executor 时，在提示词里贴出该路径与 manifest 的 `name`（ZCode 下没有 Skill 工具可调，路径是唯一加载通道）。

## Q3 — 未跟踪交付物在 GSD 执行中的处理（→ 计划形态）

### (a) 有没有「只产出一个未跟踪文件」的受支持做法？PLAN 该怎么写？

**默认协议与它和用户决策的冲突（VERIFIED · gsd-executor.md）。**
- 「After each task completes (verification passed, done criteria met), commit immediately.」（:407-408）；
- 「Stage task-related files individually (NEVER `git add .` or `git add -A`)」（:490-496）；
- 第 7 步：「Check for untracked files … For any new untracked files: **commit if intentional**, add to `.gitignore` if generated/runtime output. Never leave generated files untracked.」（:553）——**这一步会让执行器默认把 SKILL.md 提交掉**；
- SUMMARY 的 `commits:` 是实测值：「A `0` with code changes means the changes sit UNCOMMITTED: HALT … A `0` with no code changes (docs-only) is legitimate.」（:654-656）；
- 收尾提交只带 `.planning/` 的 SUMMARY / STATE / ROADMAP / REQUIREMENTS（:794-803）。

GSD 1.25.0 **没有**专门的「未跟踪交付物」开关；受支持的做法是**用 PLAN 原文覆盖默认协议**（执行器遵循计划，且「If a task action would contradict a CLAUDE.md directive, apply the CLAUDE.md rule … Document … as deviations」:39 同理适用于明示的任务约束）。

**仓库内已执行、已通过验证的先例：Phase 30 计划 30-01**（`.planning/milestones/v0.1.9-phases/30-context7/30-01-PLAN.md`、`30-01-SUMMARY.md`）——唯一产出是一份 local-only、从未暂存的审计文件：
- frontmatter：`files_modified:` 列出该（未跟踪）路径（PLAN:7-8）；`must_haves.truths` 含「… exists LOCAL-ONLY (git ls-files count == 0 for the whole phase) …」（:22）；`must_haves.artifacts` 用 `- path / provides / contains`（:25-28）；
- `<prohibitions>`：「Never stage 30-CONTEXT7-AUDIT.md (no git add, no git add -f); it stays local-only for the whole phase.」（:68）+「Never modify, delete, or stage anything under native/, packages/, tools/, example/, or any other tracked path …」（:67）；
- `<verify><automated>` 与 `<acceptance_criteria>` 含未跟踪门与零产品 diff 门（:153-158）：
  `git ls-files -- <path> > /tmp/g30-ls1.txt; test $? -eq 0 && test ! -s /tmp/g30-ls1.txt` 与
  `git diff -- native packages tools example ':(exclude)**/.claude/**' > /tmp/g30-01.diff; test $? -eq 0 && test ! -s /tmp/g30-01.diff`；
- SUMMARY：`actuals.commits: 0`，注释「By design: the plan's ONLY output file … is mandated LOCAL-ONLY by the plan's prohibitions …, so no per-task commit exists. The standard bookkeeping commit (SUMMARY/STATE/ROADMAP/REQUIREMENTS) follows this SUMMARY per commit_docs=true.」（SUMMARY:26-29）；`key-files.created` 标注「(LOCAL-ONLY — never staged, per plan prohibition)」（:40-44）；`key-decisions`「Per-task commits intentionally omitted …」（:49）；
- STATE.md:387 记录「30-01 per-task commits omitted by design: plan's sole output (30-CONTEXT7-AUDIT.md) is mandated local-only (never staged)」。【全段 VERIFIED · 逐行读取】

**Git 现状（VERIFIED · 本会话命令输出，HEAD `55a702d`，分支 `feat/mpv-master-upgrade`）。**
- `git ls-files .claude` → 只有 `.claude/CLAUDE.md`；`git status --short` 显示 `?? .claude/skills/`（整目录未跟踪）；
- `git check-ignore -v .claude/skills/mpv-kit-task-router/SKILL.md` → exit 1（**未被忽略**；`.gitignore` 里只有 `:12 .planning/tmp/` 与本议题相关）；
- `.planning/` 是**已跟踪**目录（`git ls-files .planning | wc -l` = 1144；STATE / ROADMAP / REQUIREMENTS / config.json 均已跟踪）——所以 GSD 的收尾提交照常提交 `.planning/` 文档，这不违反「零产品代码改动」，也不是「把 skill 提交进 git」。`.planning/phases/` 此刻 0 个已跟踪文件，只因 v0.1.11 刚起步（上一里程碑的阶段目录已由提交 `a59ba46` 归档到 `.planning/milestones/`）；**阶段目录内的文件在执行期照常提交**（先例：`387aa0b` 新增 `.planning/phases/36-rel/36-03-SUMMARY.md`）。`git status` 里的 `?? scripts/`、`?? example/integration_test/thmb_local_scratch_test.dart` 是既有未跟踪项，与本阶段无关。【VERIFIED · git ls-files / log / status】

**推荐的 PLAN 表达（精确字段；与先例 30-01 同构）。**

```yaml
# 37-01-PLAN.md frontmatter（节选）
phase: 37-rout-gsd-skill
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:                      # 声明范围：仍然列出未跟踪的交付物
  - .claude/skills/mpv-kit-task-router/SKILL.md
autonomous: true
requirements: [ROUT-01, ROUT-02, ROUT-03, ROUT-04, ROUT-05, ROUT-06]
must_haves:
  truths:
    # 未跟踪约束写成「可确定性检查的 truth」，不要写成 test-tier prohibition（见 (b)）
    - ".claude/skills/mpv-kit-task-router/SKILL.md exists LOCAL-ONLY: git ls-files -- .claude/skills prints nothing and git diff --cached --name-only never lists it (user decision 2026-12-27; precedent 30-01)"
  artifacts:
    - path: ".claude/skills/mpv-kit-task-router/SKILL.md"   # 必须是文件，不能是目录（verify.cjs:1885-1887）
      provides: "任务路由表 + 两道门 + 安全合规 + 测试卫生 + ROUT-06 规则 + Phase 38 四个样本行"
      contains: "## 路由表"
  key_links:
    - from: ".claude/skills/mpv-kit-task-router/SKILL.md"    # from 必须是存在的相对文件路径（verify.cjs:2079-2085）
      to: ".planning/REQUIREMENTS.md"
      via: "Skill 各节引用 ROUT-01..ROUT-06 与四个停点的条文"
      pattern: "ROUT-0[1-6]"                                  # RE2 语法：不支持回溯 / 环视（verify.cjs:2109）
```

```xml
<!-- 任务体内的三条硬约束 -->
<prohibitions>
  <prohibition>Never stage .claude/skills/mpv-kit-task-router/SKILL.md (no git add, no git add -f, no git commit of it); it stays untracked for the whole phase — user decision 2026-12-27, precedent 30-01.</prohibition>
  <prohibition>Never modify, delete, or stage anything under packages/, native/, .github/ or any other tracked path — this plan writes only under .claude/skills/mpv-kit-task-router/.</prohibition>
  <prohibition>Never add a .gitignore rule for the skill (that would modify a tracked file).</prohibition>
</prohibitions>
```

任务 `<action>` 里明写：「本任务按用户决定只产生一个未跟踪文件：**不执行 task_commit_protocol 的提交步骤**（逐任务提交刻意省略——先例 30-01；这覆盖 gsd-executor.md:553 第 7 步的默认行为）；SUMMARY 的 `actuals.commits: 0` 并写明原因；收尾提交只带 `.planning/` 四个文件。」

### (b) gsd-verifier 怎样对待未跟踪交付物？

- **制品检查是文件系统级，不看 git 跟踪状态**：`verify.artifacts` 对 `cwd/path` 做 `statEvidence`，再查 `min_lines` / `contains` / `exports`（`lib/verify.cjs:1861-1866`、:1901-1917）；gsd-verifier.md:257-272 的映射表：`exists=true` 且无 issue → VERIFIED。**未跟踪文件在磁盘上即通过。**【VERIFIED】
- **「Level 3 wiring」是人工 / grep 级**：verifier 会查「import / usage」，存在但未被引用的制品会被标 ORPHANED（gsd-verifier.md:274-296）。对文档类交付物，**「被接线」的证据 = 它出现在 `skill-manifest` 里 + PLAN / SUMMARY 引用它**——所以 PLAN 应带一条确定性检查「manifest 列出 `mpv-kit-task-router`」，并保留上面的 `key_links`（`verify.key-links` 在源文件或目标文件里找 `pattern`，verify.cjs:2134-2154）。【VERIFIED（机制）】
- **ROADMAP Success Criteria 永远全量验证**，PLAN 的 must_haves 只能加不能减（gsd-verifier.md:126-132、:176）——Phase 37 的 5 条 SC（ROADMAP.md:795-799）都会被逐条核对。
- **不要用 `must_haves.prohibitions` + `verification: test` 表达「保持未跟踪」**：test-tier 禁令要求有机器可证的 fail-first 负向测试（`node --test` 或 lint 规则），否则「treated as UNVERIFIED — flagged … NEVER green」（gsd-verifier.md:160-165；`lib/prohibition-enforcement.cjs:16-29`）。用 truth + 任务体 `<prohibition>` + `<automated>` 检查即可。【VERIFIED】
- **提交声明对账**：SUMMARY 的 `commits: 0` 配 `plan_head_before` / `plan_head_after`，verify-work 用 `git rev-list --count BASE..AFTER` 复核，0 = 0 即一致（verify-work.md:184-218）。【VERIFIED】

### (c) 哪些 GSD 门禁会被「纯文档 + 未跟踪交付物」触发？

| 门禁 / 步骤 | 位置 | 对本阶段的影响 | 依据 |
|-------------|------|----------------|------|
| `api-coverage.verify-pre` | verify:pre，**阻塞**，`onError: halt`，`when: workflow.api_coverage_gate`（config 为 true） | COVERAGE.md 缺失时扫描 **PLAN 正文**（回退 ROADMAP 节）；检出强信号即阻断封存 | capability-registry.cjs:5082-5093；gate-api-coverage-verify-pre.cjs:60-129、:364-378；详见 §Q7 |
| `ui.safety-gate` | execute:wave:post，阻塞，`onError: halt` | 非前端阶段预期 `block:false`；**执行前**运行返回 exit 69 + `scopeStatus: unresolvable`（`no-summary:no-phase-start-anchor`），那是「看不到」而非结论 | capability-registry.cjs:4986-4995；本会话 `check ui-safety-gate 37` 输出【VERIFIED】 |
| `verify-command-paths` / `verify-failure-directions` | 计划检查前（plan-phase.md:1015-1017） | 每个 `<automated>` 的目标要可解析（`pending_creation` 不算发现），每条可运行命令要有 `<fails_when>` | plan-phase.md:1007-1023、:1044-1067【VERIFIED】 |
| 决策覆盖门 | plan-phase.md:1341-1368 | 无 CONTEXT.md → 自动跳过 | plan-phase.md:1347-1348【VERIFIED】 |
| 要求覆盖门 | plan-phase.md:1290-1306 | ROUT-01..06 必须出现在 PLAN `requirements:` | 【VERIFIED】 |
| 威胁 ID 门 | execute-phase/steps/threat-id-gate.md:3-27 | `T-37-NN` 跨计划唯一；保留行 `T-37-SC` 每个计划都带 | 【VERIFIED】 |
| 完成对账 | execute-phase/steps/completion-reconciliation.md:24-59 | 只在执行器完成信号丢失时触发；「SUMMARY + 匹配提交」两证据都要——零任务提交时，收尾提交 `docs(37-01): complete …` 的主题带计划号即可满足 | 【VERIFIED（机制）；匹配规则 UNVERIFIED】 |
| code-review | execute:wave:post（`workflow.code_review: true`） | 评审范围取自 SUMMARY `key-files.created/modified`（去掉尾随括号与「—」后缀后 `[ -f ]` 存在即入列）；排除项只有 `.planning/*` 与规划文件名——**SKILL.md 会进入代码评审范围**（对 Markdown 做评审，属正常，可当作对路由文档的一次独立审阅） | code-review.md:211-293、:418-455【VERIFIED】 |
| Nyquist `validate-phase` | verify:post，`onError: halt` | 逐需求分类 COVERED / PARTIAL / MISSING，给出「Fix all gaps / Skip — mark manual-only」选择；确定性检查命令齐全即可判 COVERED | validate-phase.md:84-104；capability-registry.cjs:5110-5124【VERIFIED】 |
| `secure-phase` | verify:post，`onError: halt` | 纯文档阶段仍会生成 SECURITY.md；PLAN 需带 `<threat_model>`（先例 30-01-PLAN.md:179-196 的 STRIDE 表） | capability-registry.cjs:5125-5139；plan-phase.md:463【VERIFIED】 |
| AI 集成预检 | plan-phase.md:510-512（`workflow.ai_integration_phase: true`） | 阶段 Goal 含关键词 `agent`（ROADMAP.md:788「skill + agent + 工具 + 执行者」）→ 手动模式下会给出**非阻塞**的 `/gsd-ai-integration-phase` 推荐；答复「继续、不生成 AI-SPEC」（无任何 AI 集成） | 【VERIFIED（规则）；是否实际弹出 UNVERIFIED】 |
| `roadmap.annotate-dependencies` | plan-phase.md:1420-1432 | 把跨计划 `must_haves.truths` 写进 ROADMAP 阶段节——英文 truth 若含 also / second / alternative / custom 等词，**再次规划时** assumption-delta 会检出（见 §Q7(b)） | 【VERIFIED（机制）】 |
| 提交钩子（Mimosa） | 每次 `git commit` | 未暂存的 SKILL.md 不在扫描范围；`.planning/` 收尾提交照常过钩子 | 【CLAIMED · 编排者会话说明】 |

## Q4 — Phase 38 四个试走样本（→ ROUT-06、成功准则 5）

**需求原文（逐字）。**
- SUBI-01（REQUIREMENTS.md:182）：「独立纯格式化提交（用户已授权）：仅 `packages/mpv_kit/lib/src/core/mpv.dart` 与 `packages/mpv_kit_video/lib/src/video_controller.dart` 的 `dart format` 结果，零语义改动，先于任何 `lib/` 功能改动落地；golden 全量与三平台 CI 复验；提交信息注明「纯格式化」」；ROADMAP.md:825 补「（零语义，含 `mpv.dart` 两处尾逗号增删）…golden 全量与三平台 CI 复验绿」。
- SUBI-02（REQUIREMENTS.md:183）：「探针先行三项，各一个可在真实 bundle 上复现的探针测试，结论表「命中 / 不复现 + 证据 + 问题方位（file:line）」：mpv#19022（改「重建字幕轨」的选项后同屏重叠事件丢失）、#16580（`sub-reload` 移动 sid）、#18676（外挂 PGS seek 后当前字幕不显示）」。
- Phase 38 阶段注意：首项任务 = SUBI-01，且「33-01 的先例：`video_controller.dart` 基线即 format-dirty、偏差在通道严格校验区内——格式化后必须重跑 `mpv_kit_video` 通道套件」（ROADMAP.md:836）；「探针排在最前」（:837）；停点 (a)（:838）；逐项路线（:840）；PGS 样本（:841）；「探针前提先钉死（ROUT-05）：`keep-open-pause: no`、`vo=null` 下 `sub-text` 是否随 TICK 更新均 UNVERIFIED」（:844）；「路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；改动前对两份保护面文件跑一次 code-review-graph 影响面查询并留痕」（:845）；Phase 38 规划**需要 `--research-phase`**（:833）——各项复现方法学（fixture 与观测点）全部 UNVERIFIED。

**上游与机制背景（全部 CLAIMED · ADVISORY-patch-ladder.md，本研究未重读 mpv 源码的这些行）。** 修复 PR #19054（修 #19022 / #19050）、#19057（修 #19053）、#18911（修 #18676）全部 open、未合并、零维护者评审、上游 CI 从未运行（:22-24）；#16580 无任何 mpv PR 引用（:35、:167）；#19022 机制链：运行期改 HARD 类选项 → `player/command.c:8455-8467` → `sub/sd_ass.c:1101-1106` 重建 ASS 轨 → `dec_sub.c:409-418` 只从 `cached_pkt_pos` 起重解码（:126）；Dart 规避三招与「同位置 exact seek 轻推」（:132，轻推效果 CLAIMED）；#18676「seek 后 `sub-reload` 可恢复」是上游报告者陈述，且 `sub-reload` 自带 #16580 的副作用（:133）；PR #18911 改变所有 `.sup` 的 seek 行为并有第三方质疑（:107）；四个候选缺陷均未在本仓库运行期复现（:183 第 1 条）。

**编排者已做的 ROUT-06 留痕（Row 1 的影响面查询，VERIFIED · 编排者观察 F-E）。** `get_impact_radius_tool(changed_files=[packages/mpv_kit/lib/src/core/mpv.dart, packages/mpv_kit_video/lib/src/video_controller.dart], max_depth=1, detail_level=compact)` → 5 个受影响文件（`packages/mpv_kit/lib/src/player/player.dart`、`packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart`、`packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart`、`packages/mpv_kit_video/test/video_controller_test.dart`、`packages/mpv_kit_video/lib/src/anime4k/anime4k.dart`），`unmatched_files: []`，`unresolved_call_sites: 1189`；图谱先返回 `not_ready / stale_graph`，经一次增量 `build_or_update_graph_tool` 后才可查。Phase 38 实际改动时须**重跑**（图谱会过期）并把结果写进 PLAN / SUMMARY。

**四个示例路由行（Skill 的「示例路由行」节应原样收录；`执行者` 列是硬事实，见 §Q1）。**

| # | 任务 | 任务类型 | skill | agent | 工具 | 执行者 | 证据标注 | 适用的门 | 可能触发的停点 |
|---|------|----------|-------|-------|------|--------|----------|----------|-----------------|
| 1 | **SUBI-01** 两份保护面文件独立纯格式化提交（REQUIREMENTS.md:182；ROADMAP.md:825、:836） | 保护面内、用户授权（裁定 ⑤）的纯格式化（`style` 类提交） | 路由 Skill §门 1（核对授权范围 = 这两个文件、仅格式）；4 个包装 skill 不适用（执行器无 MCP） | gsd-executor（写）；gsd-verifier（验收） | `dart format --output=none --set-exit-if-changed`（预检）→ `dart format`；golden 本地门禁 `bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`（ROADMAP.md:746）；`mpv_kit_video` 通道套件（ROADMAP.md:836）；code-review-graph 影响面查询（编排者）；三平台 CI | 执行器：format + 本地测试 + golden；编排者：影响面查询留痕 + CI 派发 + Mimosa（提交钩子） | 「纯格式化」只有在 diff 逐行仅空白 / 尾逗号时才标 VERIFIED（预期：`mpv.dart` 13 行含两处尾逗号增删、`video_controller.dart` 6 行去空白后逐字符相同——CLAIMED · SUMMARY.md:153）；golden / CI 各腿实测后才标 VERIFIED，没跑的腿标 UNVERIFIED | 门 1 ✓（保护面授权）；门 2 ✓（先 `--output=none` 预检再落盘 = 先验证再改）；测试卫生 ✓（golden 是本地门禁；与字幕断言无关） | **(c) 保护面改动授权**——diff 含任何非空白 / 非尾逗号变化，或 golden 出现非预期变动（ROADMAP.md:763 Showstopper） |
| 2 | **SUBI-02 探针 #19022**：改「重建字幕轨」的选项后同屏重叠事件丢失（REQUIREMENTS.md:183） | 仅测试（复现探针），命中才进入修复任务 | 路由 Skill §门 2 + 测试卫生路由；包装 skill 不适用 | gsd-phase-researcher（Phase 38 需 `--research-phase`：定观测点）→ gsd-executor（写 / 跑探针） | 真实 v0.42.0 bundle（PATH 前置 + `MPV_KIT_LIBMPV_PATH` + `MPV_KIT_REQUIRE_LIBMPV=1`）；属性值断言（固定时间点 exact seek + 等 playback-restart）；`gh` 启动日复核上游状态（编排者，经代理）；code-review-graph（编排者，限定 `packages/`） | 执行器：写 / 跑探针；编排者：`gh` 复核 + 影响面查询留痕 + Mimosa | 结论三档 + file:line；「轻推可恢复」与「`vo=null` 下 `sub-text` 是否随 TICK 更新」在实测前只能标 UNVERIFIED / CLAIMED（ROADMAP.md:844） | 门 2 ✓（命中才修）；门 1 ✓（处置选择）；测试卫生 ✓（keep-open 规避；不用 golden 断言字幕） | **(a) 补丁阶梯第 ③ 级**——命中且唯一修复是未合并 PR #19054、Dart 规避不可行时停下呈报（ROADMAP.md:838） |
| 3 | **SUBI-02 探针 #16580**：`sub-reload` 移动 sid（REQUIREMENTS.md:183） | 仅测试（复现探针） | 路由 Skill §门 2 + 测试卫生路由 | 同 Row 2 | 同 Row 2；观测点 = 重载前后的 `sid` / `secondary-sid` / `track-list` 属性值（属性断言） | 同 Row 2 | 结论三档 + file:line | 门 2 ✓；门 1 ✓（探针结论决定 Phase 39 `reloadSubtitle` 的形态，ROADMAP.md:780）；测试卫生 ✓ | 不会触发 (a)（上游无修复 PR，ADVISORY:35）；Phase 39 落地 Dart 规避时若属「关键技术细节」→ 门 1 提问 |
| 4 | **SUBI-02 探针 #18676**：外挂 PGS seek 后当前字幕不显示（REQUIREMENTS.md:183） | 仅测试（复现探针）+ 第三方脚本安全处置（SUBI-07，REQUIREMENTS.md:188） | 路由 Skill §门 2 + §安全与合规路由（第三方脚本）+ 测试卫生路由 | 同 Row 2 | 样本：社区脚本 `make-sup.py`（内嵌于 mpv#18676 正文）→ **人工审查 → 独立空目录 `python -I` 运行 → 脚本不入库 → 合成的小体积 `.sup` 作为 fixture 入库**（REQUIREMENTS.md:188；ROADMAP.md:841；裁定 ⑧） | 同 Row 2；脚本审查 = 用户 / 编排者 | 结论三档 + file:line；位图字幕的属性观测点 UNVERIFIED（`sub-text` 对位图轨是否可用未核实）；样本 DTS = 0 与真实蓝光 `.sup` 不同，记录在案（ROADMAP.md:841） | 门 2 ✓；门 1 ✓；安全路由 ✓（脚本、下载隔离）；测试卫生 ✓ | **(a) 补丁阶梯第 ③ 级**——命中时按阶梯只做文档配方「拖动后 `sub-reload`」、不带 PR #18911；若用户不接受该配方 → 停下呈报（ROADMAP.md:840） |

**路由行给 Skill 的三条启示。**
1. 每一行都有且只有一个「执行者」对 MCP 负责（编排者），子 agent 侧永远是「读源码 / Bash / 真实 bundle 测试」——这正是 ROUT-01 要求的显式处理。
2. 「证据标注」列必须是路由表的固定列：Phase 38 的每一条结论都要能被三档标签 + `file:line` 复核（REQUIREMENTS.md:183）。
3. 「可能触发的停点」列把门 1 变成可执行的预期：执行者在进入任务前就知道自己可能停在哪里、停下时按「问题 / 已核实事实 / 可选方案与后果 / 建议」呈报。

## Q5 — 两道门的条文与出处（→ ROUT-02 / ROUT-03）

**门 1「关键技术细节必须提问」的四个停点与呈报格式（逐字，ROADMAP.md:749）：**

> **四个停点与呈报格式**：(a) 补丁阶梯第 ③ 级「唯一修复是未合并上游 PR」（Phase 38，SUBI-05）；(b) 内存副作用（Phase 41：MEM-06 缩略图 worker 需 `sid=no` / MEM-07 推荐配方不达标或旋钮副作用不可接受）；(c) 保护面内需授权的改动（Phase 38 纯格式化之外的任何触碰、Phase 42 SwiftPM）；(d) 不可逆发布 go（Phase 43，REL-12）。每个停点的呈报格式固定为：**问题 / 已核实事实 / 可选方案与后果 / 建议**；停点不自行放行，关键技术细节必须先问用户。

同一清单的其余出处：ROADMAP.md:807（「停点清单（ROUT-02）= 本里程碑的四个停点 … 后续每个阶段都引用它」）、REQUIREMENTS.md:174（ROUT-02）、STATE.md:502（「四个停点（补丁阶梯 ③ / 内存副作用 / 保护面授权 / 发布 go）分属 Phase 38 / 41 / 42 / 43，呈报格式固定「问题 / 已核实事实 / 可选方案与后果 / 建议」」）。【全段 VERIFIED · 逐行读取】

**严格补丁阶梯（逐字，ROADMAP.md:747）：**

> **严格补丁阶梯（FINAL，用户 2026-12-27 定稿）**：① Dart 规避优先 → ② 上游**已合并**提交才可 backport（且本仓库真实 bundle 探针实测命中，两个条件同时满足）为 `native/patches/0013-*.patch`（GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`、六目标 CI + sanitizers 全绿）→ ③ 未合并的上游 PR **一律不携带**，命中且 Dart 规避不了时停下问用户 → ④ libass 层只调旋钮 + 文档。

同一阶梯的其余出处：REQUIREMENTS.md:162（裁定 ⑥）、:166（裁定 ⑩「保持严格阶梯：未合并的上游 PR 一律不携带」）、:14、:186（SUBI-05「阶梯**定稿 = 严格阶梯**…backport 须同时满足「上游已合并」与「本仓库探针实测命中」」）；ROADMAP.md:828（Phase 38 SC4）、:838（停点 (a)）。【VERIFIED · 行号】
**补丁的硬门参考（CLAIMED · ADVISORY-patch-ladder.md:150-158，非现状、供讨论）**：只收本仓库已复现的缺陷；diff 规模上限；书面审查记录；「回归测试：不带补丁时测试必须失败、带上必须通过 —— 没有这一条，「CI 全绿」不算证据」（:153）；PATCH-DRIFT + 六目标 + sanitizers 全绿；把 PR 的 head SHA 钉进 `UPSTREAM.md`。

**门 2「先验证再修」（逐字，ROADMAP.md:748）：**

> **先验证再修**：每个社区问题或缺陷先写可在真实 v0.42.0 bundle 上运行的复现探针，命中才修；证据标注 VERIFIED / CLAIMED / UNVERIFIED；结论必须定位到 file:line；上游 issue / PR 状态在每个阶段启动日复核。`research/SUMMARY.md`（2026-12-27）的结论全部为源码级（零真机运行），每条需求落地前须在真实 bundle 上实测。

| 门 2 的组成规则 | 出处 |
|-----------------|------|
| 探针先行、命中才修 | ROADMAP.md:748、:826（SC2）、:837；REQUIREMENTS.md:11（「社区问题先验证是否存在、定位到 file:line，命中才修」）、:175（ROUT-03）、:183（SUBI-02）；SUMMARY.md:93（Pattern 4「每个 community issue 一个探针测试，命中才修」）、:264 |
| 证据标注 VERIFIED / CLAIMED / UNVERIFIED | ROADMAP.md:748；定义见 SUMMARY.md:10（「**VERIFIED = 研究员本轮直接读到一手来源…；CLAIMED = 第三方转述…或由已核实事实推断；UNVERIFIED = 未确认，须阶段内实测**」以及「**VERIFIED 只表示「读到了」**」）与 ADVISORY-patch-ladder.md:5（「**VERIFIED** = 本轮亲手读到 / 测到；**CLAIMED** = 第三方陈述…；**UNVERIFIED** = 没拿到证据」） |
| 结论必须定位到 file:line | ROADMAP.md:748；REQUIREMENTS.md:11、:175、:183（「问题方位（file:line）」） |
| 启动日复核上游状态 | ROADMAP.md:748、:833 |
| 处置按阶梯执行并留证 | REQUIREMENTS.md:186（SUBI-05）；ROADMAP.md:828 |
| 「不复现」也是结论 | REQUIREMENTS.md:183（结论表「命中 / 不复现 + 证据 + 问题方位」）；ROADMAP.md:826 |
| 区分「测过且通过」与「因环境没跑」；禁止 sleep / retry / 重跑直到绿 | ROADMAP.md:756；REQUIREMENTS.md:23；ROADMAP.md:763（「唯一可行的「修复」是 sleep / retry / 重跑直到绿」= Showstopper） |

**其余必须进 Skill 的条文（逐字）。**
- **PotPlayer 净室边界**（ROADMAP.md:753）：「**PotPlayer 净室边界 = 仅可观测行为面**：只读 `D:\PotPlayer\Language\*.ini`、`CmdLine64.txt`、`Extension/api.txt` 等纯文本资源；`D:\PotPlayer\License.txt:513` 明文禁止逆向 / 反汇编 / 反编译，REA 不用于任何 PotPlayer 二进制。第三方脚本先人工审查、再在独立空目录用 `python -I` 运行且脚本不入库；外部下载只进隔离目录、只读查看。」
- **测试卫生**（ROADMAP.md:754）：见 §Q6 开头的引文。
- **执行方式**（ROADMAP.md:755）：「**执行方式**：Phase 38 起每个阶段经 Phase 37 的路由 Skill——计划文档含「路由」行（任务 → skill / agent / 工具 / 执行者），改动前对将改动的文件跑一次 code-review-graph 影响面查询并留痕（查询限定 `packages/`）。GSD 阶段 agent（executor / planner / researcher）没有 MCP 工具：code-review-graph / `gh` 社区取证 / Mimosa 由编排者执行并写进 agent 提示词，子 agent 回退到读源码；Mimosa 结论不完整时不得宣称项目安全；`gh` 经本地代理。」
- **发布 go**（ROADMAP.md:757）：「**发布**：门禁全绿后走发布链；不可逆链（tag → Release → pin → pub.dev）启动前**停下要用户 go**；任何失败立即停下汇报，绝不推红；pub.dev 发布不可撤回。」；REQUIREMENTS.md:16。
- **保护面只读**（ROADMAP.md:746）：见 `<user_constraints>`；REQUIREMENTS.md:13。
- **Showstoppers**（ROADMAP.md:763）：「探针命中、但唯一修复是携带未合并的上游 PR 且不存在 Dart 规避；必须新增第三方依赖、改构建配方或升级 libass / mpv 才能继续；必须改 `RenderBackend` 架构 / 状态机，或保护面内出现纯格式化之外的改动才能继续；golden 复验出现非预期变动；…唯一可行的「修复」是 sleep / retry / 重跑直到绿；任何门禁为红。」

【以上条文全部 VERIFIED（行号已逐条核对）；条文所述的外部事实（如 License.txt:513、Mimosa `scanner_enobufs`）为 CLAIMED。】

## Q6 — 测试卫生事实与证据（→ ROUT-05）

**条文原文（逐字，ROADMAP.md:754）：**

> **测试卫生**：真实 bundle（bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`）；keep-open 在 EOF 置用户 pause 标志的规避先实测钉死（`keep-open-pause: no` 或长片段 + loop）；字幕断言用属性值（固定时间点 exact seek + 等 playback-restart）而非 golden；新用到的每条 libmpv 命令 / 属性在真实 bundle 三平台 CI 实测，mock 不能替代；失败的 integration test 后清理挂起的 flutter_tools 与应用进程。

同类约束：REQUIREMENTS.md:177（ROUT-05）、:22（「新用到的每条 libmpv 命令 / 属性都在真实 v0.42.0 bundle 上、三平台 CI 中实测，mock 不能替代」）、:23（「禁止 sleep / retry / 重跑直到绿」）；ROADMAP.md:831（Phase 38 验证分层）、:844；SUMMARY.md:106（Pitfall 5）、:248（「全阶段共同承担：真实 bundle 测试卫生（PATH 前置 + `MPV_KIT_LIBMPV_PATH`、`keep-open-pause: no`、属性断言不用 golden）与「零真机」缺口」）。【VERIFIED · 行号】

**(a) 真实 bundle 的解析方法（VERIFIED · 仓库文件）。**
- **CI 的权威写法**（hook bundle）：`.github/workflows/flutter-plugin.yml:81-104`「Locate the hook-bundle libmpv」——在 `.dart_tool/hooks_runner/shared/mpv_kit_libs/build` 下找 `libmpv-2.dll | libmpv.so.2 | libmpv.2.dylib`（:87），设置 `MPV_KIT_LIBMPV_PATH`（Windows 经 `cygpath -w`，:97-101），并把其目录写入 `GITHUB_PATH`（「The dir goes on PATH so Windows resolves the dependency DLLs (README: local libmpv)」:94-99），再设 `MPV_KIT_REQUIRE_LIBMPV=1`（:104）使测试「run for real instead of silently skipping」（:83-84）。
- **分支构建的写法**：`.github/workflows/native-verify.yml:472-478`——`libdir="$(cd "$(dirname "$MPV_KIT_LIBMPV_PATH")" && pwd)"; export PATH="$libdir:$PATH"; export LD_LIBRARY_PATH="$libdir:…/stage/deps…"`；`MPV_KIT_REQUIRE_LIBMPV: '1'`（:473）；macOS 腿 :455-458。
- **消费者路径的身份证明**：`flutter-plugin.yml:129-140`（`unset MPV_KIT_LIBMPV_PATH` 后 `flutter test integration_test/d3d11_backend_test.dart -d windows` + `tools/pinned_bundle_identity.sh`）。
- **README**（`README.md:89-101`）：两种方式——默认由 `mpv_kit_libs` 构建钩子下载 pin 的 bundle；显式 `MPV_KIT_LIBMPV_PATH` 指向 bundle 内的 libmpv「**and put that directory on `PATH`** — on Windows the dependency DLLs must be reachable or loading fails with `MpvLibraryNotFound` (an explicit path is never fallen back from). Git Bash note: `PATH` entries must use the POSIX form (`/d/mpv_kit/...`); a `D:/...` entry is not converted and dependency resolution fails.」；`README.md:127-137`「Locating libmpv」：显式路径「is tried alone … does **not** fall back」。
- **`MPV_KIT_REQUIRE_LIBMPV` 的读取点**：`packages/mpv_kit/test/library_test.dart:89`、`failure_injection_test.dart:74`、`stream_bridge_test.dart:105`、`packages/mpv_kit_video/test/controller_channel_test.dart:34`、`example/integration_test/stale_handle_test.dart:34`（设了就必须加载成功，否则响亮失败而非跳过）。
- **对路由 Skill 的含义**：本机 Windows 跑真实 bundle 测试 = Git Bash 下 `export PATH="/d/mpv_kit/.dart_tool/hooks_runner/shared/mpv_kit_libs/build/<…>/lib:$PATH"` + `export MPV_KIT_LIBMPV_PATH=<该目录>/libmpv-2.dll`（Windows 路径形式）+ `MPV_KIT_REQUIRE_LIBMPV=1`，且三者须在**同一条 Bash 命令**里导出（Shell 状态不跨调用保留，VERIFIED · 本会话 Bash 工具说明）。具体 hook 缓存子目录名本次未查 → UNVERIFIED。

**(b) keep-open 在 EOF 置用户 pause 标志（VERIFIED · 源码）。**
- `native/mpv/player/playloop.c:990-1011`：

```c
static void handle_keep_open(struct MPContext *mpctx)
{
    struct MPOpts *opts = mpctx->opts;
    if (opts->keep_open && mpctx->stop_play == AT_END_OF_FILE &&
        (opts->keep_open == 2 ||
        (!playlist_get_next(mpctx->playlist, 1) && opts->loop_times == 1)))
    {
        mpctx->stop_play = KEEP_PLAYING;
        if (mpctx->vo_chain) {
            if (!vo_has_frame(mpctx->video_out)) { // EOF not reached normally
                seek_to_last_frame(mpctx);
                mpctx->audio_status = STATUS_EOF;
                mpctx->video_status = STATUS_EOF;
            }
        }
        if (opts->keep_open_pause) {
            if (mpctx->ao && ao_is_playing(mpctx->ao))
                return;
            set_pause_state(mpctx, true);
        }
    }
}
```

- `set_pause_state` 写的就是**用户** pause 标志：`playloop.c:163-168`「The value passed here is the new value for mpctx->opts->pause」/ `void set_pause_state(struct MPContext *mpctx, bool user_pause)` / `opts->pause = user_pause;`。
- 选项：`options/options.c:628-632`（`keep-open` = `no|yes|always`；`keep-open-pause` = `OPT_BOOL`），默认 `.keep_open_pause = true`（`options.c:1074`）。
- **mpv_kit 自身默认就踩在这条路上**：`packages/mpv_kit/lib/src/player/player.dart:129` `'keep-open': 'yes',`；缩略图 worker 的冻结选项 `packages/mpv_kit/lib/src/thumbnail/worker_options.dart:41` `'keep-open': 'always',`。
- 「后续 `loadfile` 不清」的源码依据：`loadfile.c` 中对 `opts->pause` 的唯一赋值是 `:2128`（`step_frames` 时置 true）；新文件的重置块 `:1832-1845` 只重置 `mpctx->paused = false`（内部状态），之后 `:2107 update_internal_pause_state(mpctx)` 按 `opts->pause` 重新推导内部暂停态。【VERIFIED · grep + 逐行读取】运行期表现未实测 → 行为层面仍按 SUMMARY.md:106 的标注「编排者实测」记为 CLAIMED。
- **规避**（CLAIMED · ROADMAP.md:754、:844；SUMMARY.md:106）：`keep-open-pause: no`（「行为 CLAIMED 待实测」）或长片段 + loop；测量窗口内断言 `pause == false && core-idle == false`。Skill 应写「规避先实测钉死」而不是写成已知有效。

**(c) 字幕断言用属性值而非 golden（VERIFIED · native/tests）。** `native/tests/` 下的 golden 测试是 C++ 渲染器的**事件轨迹**测试：`video_renderer_golden_sw.cc:1-15`「drives the real packages/mpv_kit_video/src/video_renderer.cc through a fake libmpv (renderer_harness.h) and compares what it does with golden/sw.txt … libmpv is neither linked nor loaded」；golden 文件的行词汇是 `start / create-attempts / event / render / acquire / quiesce / teardown`（`golden/sw.txt:8-21`），「frame」是写进首像素的合成帧号（:12-14）。同族：`video_renderer_golden_vk.cc`、`_vk_fallback.cc`、`_sw_retire_twice.cc`、`_vk_retire_twice.cc` 与 `golden/{vk,vk_fallback,sw_retire_twice,vk_retire_twice}.txt`。它们既不解码媒体也不经 libmpv 渲染字幕位图，**结构上不可能承载字幕输出断言**；再加三平台字体 provider 不同（CLAIMED · SUMMARY.md:106），字幕像素不可跨平台比对。所以 ROUT-05 的规则 = 固定时间点 exact seek + 等 `playback-restart` + 读属性值（`sub-text` 等），golden 只用来守渲染器状态机（ROADMAP.md:746）。

**(d) 失败的 integration test 后清理挂起的 `flutter_tools` 与应用进程。**
- **仓库内没有任何已跟踪文件写成此规则**：`README.md`、`docs/`、`.github/`、`tools/`、`example/integration_test/`、`packages/mpv_kit/test/`、`.claude/` 中对 `taskkill`、`flutter_tools.daemon`、`hung process` 等的 grep 均零命中；测试与工具代码里只有 `example/integration_test/thmb_local_scratch_test.dart:547` 的 `sampler.kill()`（内存采样器）。【VERIFIED · grep 零命中】
- 仅有两处间接记录：`.planning/milestones/v0.1.10-phases/34-thmb/34-08-SUMMARY.md:130`「仪器进程清理时一个 helper 进程拒绝 taskkill（`无法自行终止`）——其父树已终止，复查确认无 `mpv_kit_example`/`flutter_tools` 残留后才启动门禁（hung-host 教训照 [[zcode-failed-flutter-integration-test-hung-host]] 执行）」；SUMMARY.md:210「失败的 integration test 留挂起进程（编排者实测）」。
- **结论**：该风险的存在与进程名（`mpv_kit_example`、`flutter_tools`）= **CLAIMED**（编排者记忆 2026-12-05 + 34-08-SUMMARY.md:130）；**具体清理命令 = UNVERIFIED**（本次约束禁止起进程，未实测）。Skill 应写进程名 + 「先确认无残留再启动下一门禁」+ 把具体命令标 UNVERIFIED，由 Phase 38 第一个真实 bundle 计划钉死。

## Q7 — 封存期检测器与门禁（纯文档阶段会踩到的）

### (a) `api-coverage`：什么算「强信号」，PLAN 该怎么写

**运行位置与后果（VERIFIED · capability-registry.cjs）。**
- plan:pre：`ai-integration` 的 contribution（`when: workflow.api_coverage_gate`，:4731-4746）提示编排者 / 规划者对「ROADMAP 节 + PLAN 正文」跑检测器，检出则须产出 COVERAGE.md 或一行声明。
- **verify:pre：`api-coverage.verify-pre` 是阻塞门**（`blocking: true`、`onError: halt`，:5082-5093；verify-work.md:116-119）。COVERAGE.md 缺失时它读取**各 PLAN 文件全文**（空则回退 ROADMAP 节，`lib/gate-api-coverage-verify-pre.cjs:60-129`），检出即 `block: true`——「external-API integration detected without a coverage matrix … before sealing」（:364-378）。**路由 Skill 的文字会进入 PLAN 正文，所以这是本阶段最现实的一个封存风险。**

**检测器规则（VERIFIED · lib/api-coverage.cjs）。**
- 词表（:85-125）全是英文。动词：`integrate, integrates, integrating, integration, wrap, wraps, wrapping, connect, connects, connecting, consume, consumes, consuming, wire, wires, wiring, onboard, onboarding, adopt, adopts, adopting`；名词：`api, apis, sdk, sdks, rest, graphql, grpc, endpoint, endpoints, oauth, oauth2, webhook, webhooks, mcp`。中文内容不可能直接命中。
- **强信号 = 二选一**：(a) 同一**子句**内同时出现集成动词与 API 名词——子句边界字符只有 `[,;:.!?|()—–]`（`CLAUSE_BOUNDARY_RE`，:212），**没有词距上限、不跨子句配对**（:217-226）；全角标点「，。；：（）」**不是**边界，所以一句中文里夹两个英文词也算同一子句；(b) `<大写词> API|SDK|REST|GraphQL`，且该词不是停用词 / 方位或协议描述词 / 复合修饰语 / 内部限定词（`SERVICE_SURFACE_API_RE` :190，:191-196，:233-242）。表格单元格墙 `|` 会切断子句——动词与名词分处两个单元格不会配对。
- 代码不是散文：围栏代码块先被剥离（:396）；行内代码被掩码，但「包形」内容（无空白、≥2 个字母数字段、其中一段是名词，如 `mcp__context7__*`、`stripe-sdk`）**保留为名词证据**（:421-439）；带 `/` 的路径形 token 被掩码且不贡献名词（:279-341）。
- 否定抑制很窄：动词前 2 个词内有 `no/not/without/zero/neither/nor/none…`，或动词与名词之间有 `no/zero/none`（词表 :260-266；实现 :470-487、:534-559）；名词在动词前的句子不抑制（注释举例「Ships without any API integration.」仍触发）。

**对照探针（VERIFIED · 本会话把样本喂给真检测器 `node lib/api-coverage.cjs --json`）。**

| 探针 | 文本 | 结果 |
|------|------|------|
| A | 推荐的 description + 三句中文路由句（含 code-review-graph / gh / Mimosa、行内路径） | `detected=false` |
| B1 | `The orchestrator wires MCP tools into the agent prompt.` | 触发：`wires`+`mcp` |
| B2 | `由编排者 connect 到 MCP，子 agent 回退到读源码。` | 触发：`connect`+`mcp`（全角逗号不切分子句） |
| B3 | `Community evidence comes from the GitHub API through the local proxy.` | 触发：`(surface)`+`api`（GitHub API） |
| B4 | `We adopt the Context7 MCP for library docs.` | 触发：`adopt`+`mcp` |
| B5 | `Sub-agents integrate with no MCP at all.` | **未触发**（动词与名词之间的 `no` 抑制） |
| C1 | 围栏代码块内的「wires MCP … GitHub API」 | 未触发（围栏被剥离） |
| C2 | `Sub-agents never get `mcp__context7__*` tools, so they read source instead.` | 未触发（同子句无动词） |
| C3 | `The executor may connect through `mcp__context7__*` when the runtime allows it.` | 触发：`connect`+`mcp`（包形行内代码 = 名词证据） |
| R | `gsd-tools query roadmap.get-phase 37` 的输出（Goal + SC + 节正文） | `detected=false` |
| G | `gsd-tools check api-coverage.verify-pre 37 --raw`（当前尚无 PLAN） | `block:false, passed:true, coverage_present:false, detected:false` |

**PLAN 措辞规则（给规划者；据此写 PLAN 正文）。**
- **R1** Skill 全文、工具清单、任何含 `MCP` / `API` / `mcp__x__y` 的句子一律放进围栏代码块。
- **R2** 散文里同一子句（含整句中文）不得同时出现上表的动词与名词；用词表外的动词：`route / run / invoke / use / delegate / query / read`。
- **R3** 不写 `GitHub API`、`Context7 SDK` 这类「大写词 + API/SDK/REST/GraphQL」；`gh api` 只以行内代码出现且同子句无动词（带空白的行内代码不计名词证据）。
- **R4** 行内代码里不要放 `mcp__…`、`…-sdk` 这类包形 token，除非同子句没有动词。
- **R5** 不要指望否定：只有「动词与名词之间夹 no」这一种写法可靠。

**是否应主动写 COVERAGE.md？——应该（VERIFIED · 已用真验证器核验）。** 声明是检测器的「人类越权」通道：COVERAGE.md 存在时门禁不再靠检测下结论，声明有效即 `pass`；若同时仍检出信号，消息变为「COVERAGE.md declares no external API integration, overriding N detected signal(s) — confirm the declaration is accurate」（gate-api-coverage-verify-pre.cjs:267-296）——所以 R1–R5 仍要遵守，目标是通过时读到「matrix not required」。声明格式约束：行首 `No external API integration: <reason>`（可加粗；`: — – -` 分隔；正则 :628），**不能**在围栏 / 引用块 / HTML 注释里（:622-627），reason 必填且 ≤ 200 字符（:786），且文件内不得再有矩阵行（:781-784）；文件名为 `COVERAGE.md`，或唯一的 `*-COVERAGE.md`（:242-250）。

```markdown
No external API integration: Phase 37 only writes one local, untracked Markdown skill (.claude/skills/mpv-kit-task-router/SKILL.md) that routes tasks; it calls no external API and changes no product code.
```

实测 `validateCoverageMatrix()` → `{"valid":true,"errors":[],"counts":{"surface":0,"integrate":0,"optout":0},"none_declared":true}`，reason 175 字符。【VERIFIED】该声明对 Phase 37 属实：阶段只写一个本地 Markdown 文件，不调用任何外部 API（探针 A 亦证 Skill 文本无集成信号）。计划完成后、封存前再跑一次 `node C:/Users/REDACTED/.claude/gsd-core/bin/gsd-tools.cjs check api-coverage.verify-pre 37 --raw` 作为 V-10。

### (b) `assumption-delta`：匹配哪些线索

- 线索全为英文（VERIFIED · lib/assumption-delta.cjs:49-80）：复数化 `second, alternative, alternate, fallback, also, additional, another, supplementary, alongside, multiple, plural, 2nd`；可选化 `optional, optionally`；被选择 `chosen, choose, selectable, configurable, parameterized, parameterised, parameterize, parameterise, custom`。匹配是 ASCII 词边界、大小写不敏感（:175 的正则 `(^|[^a-zA-Z0-9])(TERM)([^a-zA-Z0-9]|$)`），围栏代码先剥离（:162）。**没有任何中文线索**：`回退`、`第二` 不可能命中；英文 `fallback` / `second` / `also` / `custom` / `alternative` 会命中。
- **扫描对象只有 ROADMAP 阶段节**：`assumption-delta scan <phase>` 用与 `roadmap.get-phase` 相同的解析器取节正文（gsd-tools.cjs:3897-3936，:3932 `getRoadmapPhaseWithFallback`）；plan:pre 的 contribution 命令即 `gsd_run query assumption-delta scan "${PHASE}" --json`（capability-registry.cjs:4753）。PLAN 正文与 Skill 文本**不在扫描范围**。
- 性质：advisory、非阻塞（capability-registry.cjs:331、:347-351）。
- 实测：Phase 37 ROADMAP 节 `detected=false`；推荐的 description + TRIGGER 行 `detected=false`。【VERIFIED · 命令输出】
- 残余风险：`roadmap.annotate-dependencies`（plan-phase.md:1420-1432）会把跨计划的 `must_haves.truths` 写进 ROADMAP 阶段节——英文 truth 里若含上表词（尤其 `also`、`custom`、`second`），**日后重新规划 Phase 37** 时会检出。写 truth 时避开这些词即可。

### (c) 其余会碰到的流程点（纯文档 + 未跟踪交付物）

- 门禁清单见 §Q3(c)（api-coverage、ui.safety-gate、verify-command / failure-directions 探针、要求覆盖门、威胁 ID 门、完成对账、code-review、Nyquist、secure-phase、AI 集成预检、ROADMAP 注记、Mimosa 提交钩子）。
- **VALIDATION.md 的来源依赖本次研究**：plan-phase.md:433-461——`## Validation Architecture` 存在于 `*-RESEARCH.md` 时才创建 `{N}-VALIDATION.md`，创建失败即 `STOP`（:458）；config 默认 `workflow.research: false`，若无本次「research first」覆盖，就会落入 :437 的警告「VALIDATION.md cannot be created without RESEARCH.md」。§7.5（:636-657）在规划后复查，缺失会让用户三选一。
- **`files_modified` 不要求已跟踪**：它只喂 worktree 门（本阶段 `use_worktrees: false`，N/A）、波内文件重叠检查（execute-phase.md:550-562）与 worktree 路径的范围一致性建议——没有任何门禁要求其条目被 git 跟踪；先例 30-01 就列了一个未跟踪路径。`commit_docs: true` 下收尾提交经 `gsd_run query commit`，返回类型化信封（`commit_timeout` 时清除 `index.lock` 后重试一次等，gsd-executor.md:805-835）。【VERIFIED】
- **Nyquist 无测试框架**：validate-phase.md:70-96 在 State B 下会扫 `pytest.ini` / `jest.config.*` 等找框架——本阶段应在 VALIDATION.md 的 Test Infrastructure 表里明写「确定性检查（bash + node + gsd-tools 1.25.0）」，避免审计器去生成测试框架；缺口表给出「Fix all gaps / Skip — mark manual-only」（:98-104）。

## Q8 — Skill 的推荐结构（→ ROUT-01..06）

**体量与文件数。** 保持**单个 `SKILL.md`**。理由（VERIFIED）：GSD manifest 只列 `<dir>/SKILL.md`（嵌套 `skills/` 布局仅对 `gsd-ns-*` 路由器生效，init.cjs:4388-4416），`references/` 等附属文件不会被列出、只在「任务需要时」才加载（project-skills-discovery.md:11）；执行器一次 Write 即成；验证命令只针对一个文件。4 个先例各 23–27 行；本 Skill 因承载表格预计 **110–150 行**，仍以单文件为宜。

**可检查性设计规则（为让 §Q9 的检查对宿主编码鲁棒）。** (1) 每个章节标题用「中文（English）」双语形式，检查只 grep 英文部分；(2) 每个必检的中文关键短语后跟一个英文括注（如「问题 / 已核实事实 / 可选方案与后果 / 建议（Problem / Verified facts / Options and consequences / Recommendation）」）；(3) 停点、需求、补丁号一律用 ASCII 标识（`SUBI-05`、`MEM-06`、`MEM-07`、`REL-12`、`ROUT-01..06`、`0013-*.patch`）。原因：本宿主 Bash 对中文显示乱码（编排者会话说明），含中文的 grep 模式不可靠。

**章节大纲。**

| # | 章节（建议标题） | 内容要点 | 对应需求 |
|---|-----------------|----------|----------|
| 0 | frontmatter | `name: mpv-kit-task-router`；单行双语 `description`（§Q2 推荐文本，≤1024 字符、承重词前置） | ROUT-01 |
| 1 | `TRIGGER when:` × 5 | 正文第 0 列，§Q2 推荐文本 | ROUT-01、ROUT-06 |
| 2 | 用法（How to Use） | ① 编排者在规划 / 执行前读全文并把路径写进 agent 提示词（ZCode 下无 Skill 工具可调）；② 每个任务先判「任务类型」再查路由表；③ 先过两道门再动手；④ 每条结论带三档标签 + `file:line` | ROUT-01、03、06 |
| 3 | 路由表（Routing Table） | 列 = 任务类型 / Skill / Agent / 工具 / **执行者** / 证据标注；行见下 | ROUT-01 |
| 4 | 门 1「关键技术细节必须提问」（Gate 1） | 四个停点（逐字 ROADMAP.md:749）+ 各自所属阶段 + 呈报格式四段模板 + 「停点不自行放行」 | ROUT-02 |
| 5 | 门 2「先验证再修」（Gate 2） | 探针先行、命中才修、三档标签、`file:line`、启动日复核、处置按严格阶梯（逐字 ROADMAP.md:747）并留证、「不复现」也是结论、区分「测过且通过」与「因环境没跑」 | ROUT-03 |
| 6 | 安全与合规路由（Security and Compliance） | 第三方二进制先查许可证（PotPlayer 禁止逆向，REA 不用于其任何二进制）；第三方脚本「人工审查 → 独立空目录 `python -I` → 脚本不入库」；外部下载只进隔离目录、只读查看；Mimosa（仅用户明确要求；结论不完整不得宣称项目安全）；`gh` 经本地代理 | ROUT-04 |
| 7 | 测试卫生路由（Test Hygiene） | 真实 bundle 三件套（PATH 前置 + `MPV_KIT_LIBMPV_PATH` + `MPV_KIT_REQUIRE_LIBMPV=1`，同一条 Bash 命令导出）；keep-open 规避「先实测钉死」；字幕断言用属性值而非 golden；失败 integration test 后清残留进程（进程名 `mpv_kit_example` / `flutter_tools`；命令 UNVERIFIED） | ROUT-05 |
| 8 | ROUT-06 规则（ROUT-06 Rule） | Phase 38 起每个阶段计划含「路由」行；改动前对将改动的文件跑一次 code-review-graph 影响面查询并留痕；附则 1：**图谱过期先增量更新**（`not_ready / stale_graph` → `build_or_update_graph_tool` 后再查）；附则 2：**查询限定 `packages/`、FFI 边解析不到时读源码**（vendored `native/mpv` 会淹没结果；「An empty graph result can mean "not indexed" or "not statically visible", not "does not exist"」根 `CLAUDE.md:16-24`） | ROUT-06 |
| 9 | 示例路由行（Worked Examples） | §Q4 的四个样本行（SUBI-01 格式化提交；#19022 / #16580 / #18676 三个探针） | ROUT-06、成功准则 5 |
| 10 | 证据标注与待钉死清单（Evidence Labels） | 三档标签定义（SUMMARY.md:10）+ Skill 内事实的标签 + 「UNVERIFIED：Phase 38 首个真实 bundle 计划钉死」清单 | ROUT-03 |

**路由表的行（任务类型 → 去向；「执行者」按 §Q1）。**

| 任务类型 | Skill | Agent | 工具 | 执行者 |
|----------|-------|-------|------|--------|
| 社区 / 上游缺陷的复现探针 | 本 Skill 门 2 + 测试卫生 | gsd-phase-researcher（方法学）→ gsd-executor（写 / 跑探针） | 真实 bundle；属性值断言；`gh` 启动日复核 | 执行器写 / 跑；编排者做 `gh` 复核、影响面查询、Mimosa |
| `packages/` 内产品代码改动 | 无（4 个包装 skill 需 MCP，子 agent 不可用） | gsd-executor | `dart format` / `dart analyze` / `dart test` / `flutter test`；真实 bundle | 执行器；编排者先跑影响面查询（限定 `packages/`）并留痕 |
| 保护面改动（`RenderBackend` 生命周期、native 后端、golden、`packages/mpv_kit_video/src/`、`native/tests/`、两份 Dart 文件） | 本 Skill 门 1 停点 (c) | gsd-executor（仅在授权后） | golden 本地门禁 + sha256 冻结 | 用户授权 → 执行器；编排者留痕 |
| vendored mpv / libass 缺陷处置 | 本 Skill 门 2 阶梯 + 门 1 停点 (a) | gsd-executor（Dart 规避）；编排者（PATCH-DRIFT） | `tools/check_patches.sh`；`gh` 上游状态复核；六目标 CI + sanitizers | 编排者复核上游；执行器落 Dart 规避 |
| 重构 / 重命名、代码评审、调试、代码库探索 | 先例 skill `refactor-safely` / `review-changes` / `debug-issue` / `explore-codebase`（**仅编排者**——每步都是 MCP 调用） | gsd-code-reviewer（wave:post）；gsd-debugger | code-review-graph MCP；`git grep` / Read | 编排者跑包装 skill；子 agent 回退到读源码 |
| 第三方二进制 / 脚本 / 外部下载 | 本 Skill §安全与合规路由 | gsd-executor（运行脚本）；用户 / 编排者（审查） | `python -I`（独立空目录）；隔离目录 | 用户 / 编排者审查后，执行器运行 |
| 安全扫描 | Mimosa（插件 skill，仅用户明确要求）；GSD `secure-phase`（verify:post） | 编排者；gsd-security-auditor | Mimosa MCP（`security_scan_start` / `security_scan_status`） | 编排者 |
| 真实 bundle 测试 / integration test | 本 Skill §测试卫生路由 | gsd-executor；gsd-verifier | PATH 前置 + `MPV_KIT_LIBMPV_PATH`；三平台 CI | 执行器；CI 派发 = 编排者 |
| 文档 / 计划 / Skill / 路线图 | 本 Skill（计划含路由行） | gsd-planner / gsd-roadmapper / gsd-executor | Read / Grep；`gsd_run skill-manifest` | 规划链路各 agent |
| 内存 / 性能测量（Phase 41） | 本 Skill 门 1 停点 (b) | gsd-executor | Working Set + Private Bytes 双指标 | 执行器测量；不达标 → 停下交副作用表 |
| 发布链（tag → Release → pin → pub.dev，Phase 43） | 本 Skill 门 1 停点 (d) | 编排者 | `gh`（经代理）；`tools/pin_bundles.dart` | **用户 go 之后**编排者执行 |

**Skill 内事实应带的标签。**
- **VERIFIED**（Skill 内直接给 `path:line`）：keep-open 机制（`native/mpv/player/playloop.c:990-1011`、`:163-168`；`options/options.c:628-632`、`:1074`；`packages/mpv_kit/lib/src/player/player.dart:129`）；真实 bundle 的 CI 写法（`.github/workflows/flutter-plugin.yml:81-104`；`native-verify.yml:472-478`；`README.md:89-101`）；golden 的性质（`native/tests/video_renderer_golden_sw.cc:1-15`）；四个停点与呈报格式（ROADMAP.md:749）、补丁阶梯（:747）、先验证再修（:748）、执行方式（:755）；执行者矩阵（`C:\Users\REDACTED\.claude\agents\*.md:4`）。
- **CLAIMED**（注明来源与日期，执行前复核）：PotPlayer `License.txt:513`（ROADMAP.md:753）；`gh` 代理地址（ROADMAP.md:755）；Mimosa `scanner_enobufs`（ROADMAP.md:808）；上游 issue / PR 状态（ADVISORY-patch-ladder.md，2026-12-27；每个阶段启动日复核）；`keep-open-pause: no` 的规避效果（ROADMAP.md:844）；两份文件的格式化 diff 规模（SUMMARY.md:153）。
- **UNVERIFIED**（Skill 内明列「待 Phase 38 钉死」）：挂起进程的清理命令；`vo=null` 下 `sub-text` 是否随 TICK 更新；三个探针的观测点；`general-purpose` 子 agent 的工具集；ZCode 下 planner / executor 是否有 Context7。

## Validation Architecture — Q9 验证架构（Nyquist；镜像 `templates/VALIDATION.md` 的子节）

config `workflow.nyquist_validation: true`；plan-phase.md:433-461 会依据本节的 `## Validation Architecture` 标题生成 `37-VALIDATION.md`。纯文档阶段的「测试」= 对 SKILL.md 与 git 状态的确定性检查；没有任何 Dart / Flutter 测试被运行（本阶段零产品代码）。

**基线事实（VERIFIED · 本会话命令输出，HEAD `55a702d`）。** `git diff --stat -- packages native .github` **在阶段开始前就非空**：3 个已跟踪的宿主状态文件 `packages/mpv_kit/.claude/state/runtime-reactive.jsonl`、`packages/mpv_kit_libs/.claude/state/runtime-reactive.jsonl`、`packages/mpv_kit_video/.claude/state/runtime-reactive.jsonl` 已有 +18 行改动（ZCode 运行时在每个 agent 工作过的目录下持续写 `.claude/state/`）；产品目录下另有 12 条既有未跟踪项（`.mimosa/` 与 `.claude/` 目录）。所以「零产品 diff」**必须排除宿主状态**，否则基线即红。

### Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | 确定性检查：Git Bash + `node` v26.12.1 + `gsd-tools.cjs` 1.25.0 + `git` 2.54.0.windows.1（无单元测试框架——纯文档阶段） |
| **Config file** | none — 检查内联在 `37-01-PLAN.md` 的 `<verify><automated>`（先例 30-01-PLAN.md:153-158） |
| **Quick run command** | `bash -c '<V-01…V-08 串>'`（见下；全部 < 10 秒） |
| **Full suite command** | Quick run + V-09 + V-10 |
| **Estimated runtime** | ~10 秒 |

### Sampling Rate

- **After every task:** 运行 Quick run（本阶段无逐任务提交——U37-2；采样点 = 任务完成时）
- **After plan wave:** 运行 Full suite
- **Before `/gsd-verify-work`:** Full suite 全绿
- **Max feedback latency:** ~10 秒

### 确定性检查（PLAN 的 `<verify><automated>` 直接采用；每条配 `<fails_when>`）

记 `S=.claude/skills/mpv-kit-task-router/SKILL.md`，`T=C:/Users/REDACTED/.claude/gsd-core/bin/gsd-tools.cjs`。

| ID | 检查 | 命令 | 通过判据 | fails_when |
|----|------|------|----------|------------|
| V-00 | 文件存在 | `test -f "$S"` | exit 0 | 文件缺失 |
| V-01 | manifest 列出 | `node $T skill-manifest --skills-dir .claude/skills \| node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const m=JSON.parse(s);const e=m.skills.find(x=>x.name==="mpv-kit-task-router");process.exit(e&&e.file_path==="mpv-kit-task-router/SKILL.md"&&e.triggers.length>0?0:1)})'` | exit 0 | `name` / `file_path` 不符或 `triggers` 为空（`TRIGGER when:` 行不在第 0 列） |
| V-02 | frontmatter | `head -3 "$S" \| grep -c '^name: mpv-kit-task-router$'` = 1；`grep -c '^description: ' "$S"` = 1；description 长度 ≤ 1024 | 三项同时成立 | `name` 错、description 多行 / 超长 / 缺失 |
| V-03 | 必备章节 | 对 `Routing Table`、`Gate 1`、`Gate 2`、`Security and Compliance`、`Test Hygiene`、`ROUT-06 Rule`、`Worked Examples`、`Evidence Labels` 各跑 `grep -q "^## .*$h" "$S"` | 8 项全 exit 0 | 任一章节缺失（标题须含英文括注） |
| V-04 | 路由表列与行数 | awk 取 `Routing Table` 标题到下一 `^## ` 之间的行：表头含 `Skill`、`Agent`、`Tool`、`Executor`；数据行（以 `\|` 开头且非分隔行）≥ 10 | exit 0 | 四列不齐或任务类型不足 10 类 |
| V-05 | 两道门的内容 | `grep -c 'SUBI-05' "$S"` ≥ 1、`MEM-06`、`MEM-07`、`REL-12`、`ROADMAP.md:749`、`ROADMAP.md:747`、`ROADMAP.md:748`、`Verified facts`（呈报格式英文括注）、`0013-`、`UPSTREAM.md`、`file:line`、`CLAIMED`、`UNVERIFIED` 各 ≥ 1 | 全部成立 | 任一停点 / 阶梯要素 / 标签缺失 |
| V-06 | 四个样本行 | awk 取 `Worked Examples` 节：以 `\|` 开头的数据行 ≥ 4；`grep -c 'SUBI-01'`、`19022`、`16580`、`18676` 各 ≥ 1 | exit 0 | 样本不足四个或缺少某一探针 |
| V-07 | 未跟踪 | `test "$(git ls-files -- "$S" \| wc -l)" -eq 0`；`git status --porcelain -- "$S" \| grep -q '^??'`；`git diff --cached --name-only \| grep -c 'mpv-kit-task-router'` = 0；`git log --oneline -5 -- .claude/skills` 为空 | 四项同时成立（先例形式 30-01-PLAN.md:157） | 文件被暂存 / 提交，或 `.claude/skills` 出现在提交历史 |
| V-08 | 零产品 diff | `test -z "$(git diff --name-only -- packages native .github ':(exclude)**/.claude/**')"`；`git status --porcelain -- packages native .github \| grep '^??' \| grep -v -E '(\.mimosa/\|\.claude/)'` 无输出；`test -z "$(git diff --name-only -- native/patches native/tests .gitignore)"` | 三项同时成立（基线已实测通过） | `packages/`、`native/`、`.github/` 出现非宿主状态改动，或新增产品文件，或 `.gitignore` / 补丁 / golden 被改 |
| V-09 | must_haves 制品 | `node $T query verify.artifacts "<PLAN 路径>"` | `all_passed: true`（`exists` + `min_lines` + `contains`） | 文件缺失或被判 STUB |
| V-10 | 封存门 | `node $T check api-coverage.verify-pre 37 --raw` | `block: false`，且消息为「matrix not required」（而非「overriding N detected signal(s)」） | 检出集成信号且无声明 |
| V-11 | 信息性 | `node C:/Users/REDACTED/.zcode/gsd-core/bin/lib/api-coverage.cjs --json < "$S"`；`node …/assumption-delta.cjs --json < "$S"` | 两者 `detected:false` | 仅提示：Skill 文本若被复制进 PLAN 散文会触发门禁 |

基线实测：V-08 的三条命令在 HEAD `55a702d` 上全部通过；V-07 的 `git log -- .claude/skills` 为空、`git ls-files --error-unmatch` 对先例文件返回 1。【VERIFIED · 命令输出】

### Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 37-01-01 | 01 | 1 | ROUT-01, ROUT-02, ROUT-03, ROUT-04, ROUT-05, ROUT-06 | T-37-01 / — | N/A（纯文档；制品无可执行内容） | deterministic | V-00…V-06, V-11 | ✅（任务后） | ⬜ pending |
| 37-01-02 | 01 | 1 | ROUT-06（留痕）+ U37-2 + U37-5 | T-37-SC | 不暂存 / 不提交 skill；零产品 diff | deterministic | V-07, V-08, V-09, V-10 | ✅ | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

### Wave 0 Requirements

- 无 —— 不需要任何测试框架或夹具；检查只依赖已安装的 `git` / `node` / `gsd-tools.cjs` 与仓库文件。

### Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| 路由表每类任务都写明 skill + agent + 工具 + **执行者**，且执行者与 §Q1 的工具事实一致 | ROUT-01 | 语义正确性（路由去向是否合理）无法 grep | 逐行核对：凡需 MCP 的行执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试 |
| 门 1 清单 = 四个停点 + 四段呈报格式，逐字与 ROUT-02 / ROADMAP.md:749 一致 | ROUT-02 | 条文一致性需人读 | 对照 REQUIREMENTS.md:174 与 ROADMAP.md:747-749 逐条核对 |
| 门 2 清单可照着执行（探针 → 命中才修 → 三档标签 → `file:line` → 启动日复核 → 阶梯留证） | ROUT-03 | 流程可执行性需人判断 | 拿 Phase 38 的 #19022 样本走一遍 |
| 安全合规五项与测试卫生四项无遗漏、无与 ROUT-04 / ROUT-05 相悖的表述 | ROUT-04, ROUT-05 | 条文一致性 | 对照 REQUIREMENTS.md:176-177 |
| 四个样本行与 Phase 38 的需求一致，停点列正确 | ROUT-06、SC5 | 需结合上下文判断 | 对照 ROADMAP.md:825-826、:836-845 |
| `description` 能让 agent 在正确时机加载 | ROUT-01 | 触发是模型判断 | 看 manifest 输出的前 250 字符是否含「何时用」 |
| Phase 38 起每个 PLAN 含「路由」行且带 `<read_first>` | ROUT-06 | 属未来阶段 | 在 Phase 38 规划时复核（本阶段只能留规则 + 样本） |

### Sampling matrix（需求 → 检查 → 通过判据）

| 需求 | 确定性检查 | 人工 | 通过判据 |
|------|-----------|------|----------|
| ROUT-01 | V-01、V-03（Routing Table）、V-04 | 路由表逐行 | manifest 列出；四列齐全、≥10 类任务；执行者列与工具事实一致 |
| ROUT-02 | V-03（Gate 1）、V-05 | 条文对照 | 四停点 + 四段格式齐全且逐字一致 |
| ROUT-03 | V-03（Gate 2）、V-05 | 流程走查 | 探针 / 命中才修 / 三档标签 / file:line / 阶梯 / 启动日复核齐全 |
| ROUT-04 | V-03（Security and Compliance） | 条文对照 | 五项齐全 |
| ROUT-05 | V-03（Test Hygiene）、V-05 | 条文对照 + UNVERIFIED 标注诚实 | 四项齐全；未实测项标 UNVERIFIED |
| ROUT-06 | V-03（ROUT-06 Rule、Worked Examples）、V-06 | 样本行对照 | 规则 + 两条附则 + 四个样本行 |
| U37-2（不提交） | V-07 | — | 未跟踪、未暂存、无提交历史 |
| U37-5（零产品 diff） | V-08 | — | 排除宿主状态后零 diff |

### Validation Sign-Off

- [x] 所有任务都有 `<automated>` verify（V-00…V-11 内联于 PLAN）
- [x] 采样连续性：无连续 3 个任务缺自动验证（共 2 个任务）
- [x] Wave 0 无缺口
- [x] 无 watch-mode 标志
- [x] 反馈延迟 < 10 秒
- [ ] `nyquist_compliant: true` —— 由 `validate-phase` 在人工项按「Skip — mark manual-only」登记后判定（本阶段 7 项人工审阅，预期结论为 VALIDATED (PARTIAL) 而非全合规；这是纯文档阶段的正常形态）

**Approval:** pending

## 架构模式（Architecture Patterns）

### 交付物结构

```text
.claude/skills/
└── mpv-kit-task-router/
    └── SKILL.md          # 唯一交付物；未跟踪（U37-2）
.planning/phases/37-rout-gsd-skill/
├── 37-RESEARCH.md        # 本文（.planning/ 已跟踪，随 commit_docs 提交）
├── 37-VALIDATION.md      # 由本文的 Validation Architecture 生成（plan-phase.md:433-461）
├── COVERAGE.md           # 一行 No external API integration 声明（§Q7(a)）
└── 37-01-PLAN.md / 37-01-SUMMARY.md / 37-VERIFICATION.md / SECURITY.md …   # GSD 照常产出
```

### Pattern 1：local-only 交付物的计划形态（先例 30-01）
**What：** `files_modified` 列出未跟踪路径 + `<prohibition>` 禁止暂存 + `must_haves.truths` 写「exists LOCAL-ONLY」+ `<automated>` 用 `git ls-files` / 零 diff 门 + SUMMARY `commits: 0` 带原因。
**When to use：** 任何「用户决定不入库」的交付物。
**Example：** §Q3(a) 的 frontmatter / prohibition 片段；`.planning/milestones/v0.1.9-phases/30-context7/30-01-PLAN.md:7-28、:66-68、:153-158`。

### Pattern 2：「路由」行 + `<read_first>` 显式加载
**What：** Phase 38 起每个 PLAN 的每个任务带一行路由（任务类型 / skill / agent / 工具 / 执行者 / 证据标注 / 门），`<read_first>` 首项固定为路由 Skill 路径。
**When to use：** 所有会改代码、写测试或需要做处置选择的任务。
**Example：** §代码示例 示例 1；`templates/phase-prompt.md:73、:492-503`。

### Pattern 3：可检查性设计规则
**What：** 文档类交付物用「中文（English）」双语标题 + 关键短语英文括注 + ASCII 标识，使确定性检查不依赖中文匹配。
**When to use：** 任何要被 grep / node 检查的中文文档（本宿主 Bash 中文乱码）。
**Example：** §Q8 的三条规则与 §Q9 的 V-03…V-06。

### 现状对比

| 旧做法 | 现做法 | 何时成立 | 影响 |
|--------|--------|----------|------|
| 临场判断「谁有 MCP 工具」 | 路由表「执行者」列写明：MCP 归编排者，子 agent 读源码 | ROUT-01（裁定 I，2026-12-27） | Phase 38 起不再靠临场判断 |
| 每个任务默认提交 | 用户决定的 local-only 交付物（先例 30-01） | U37-2 | PLAN 必须显式覆盖提交协议 |
| 靠 Skill 工具触发 | ZCode 下靠 manifest + `<read_first>` 读文件 | F-C；§Q2 | 路径必须出现在 PLAN 与提示词里 |

**要避免的反模式：**
- **把 Skill 全文以散文形式放进 PLAN**：触发 `api-coverage.verify-pre`（§Q7）→ 放围栏代码块。
- **给 skill 加 `.gitignore` 规则**：改已跟踪文件，违反 U37-5。
- **另建包装 skill**：违背裁定 I。
- **把 MCP 调用写成子 agent 的任务动作**：它没有该工具（§Q1）→ 写成「编排者先执行，结果贴进提示词」。
- **把未实测的规避写成已知有效**（`keep-open-pause: no` 等）→ 标 UNVERIFIED / CLAIMED，Phase 38 钉死。

## 标准工具栈与版本

本阶段**不安装任何包、不改任何依赖**；只用仓库内与主机上已有的工具。

| 工具 | 版本（本会话实测） | 用途 | 出处 |
|------|--------------------|------|------|
| `gsd-tools.cjs`（`C:\Users\REDACTED\.claude\gsd-core\bin\` 与 `…\.zcode\gsd-core\bin\`，`cmp` 字节相同） | 1.25.0 | `skill-manifest`、`verify.artifacts` / `verify.key-links`、`check api-coverage.verify-pre`、`query commit`、`assumption-delta scan` | 【VERIFIED · VERSION + cmp】 |
| `node` | v26.12.1 | 运行 gsd-tools 与检查脚本 | 【VERIFIED · `node --version`】 |
| `git` | 2.54.0.windows.1 | 未跟踪 / 零 diff / 暂存区检查 | 【VERIFIED】 |
| `gh` | 2.94.0 | 社区取证（Phase 38 起，经代理） | 【VERIFIED · `gh --version`】 |
| `python` | 3.12.8 | 第三方脚本 `python -I`（Phase 38 SUBI-07） | 【VERIFIED】 |
| code-review-graph MCP | —（`http://127.0.0.1:5566/mcp`） | ROUT-06 影响面查询（仅编排者） | 【VERIFIED · .mcp.json:3-6；编排者观察 F-E】 |
| Mimosa / REA | 插件 skill（`mimosa` 1.0.4；`reverse-engineer-anything`） | 深度扫描 / 二进制逆向（编排者；REA 禁用于 PotPlayer） | 【VERIFIED · 本会话 Skill 列表】 |

**版本现状：** config 里有一个被忽略的未知键 `quick_branch_template`（gsd-tools 每次运行打印 warning「unknown config key(s) in .planning/config.json: quick_branch_template — these will be ignored」）——无害，但不要把它当成有效配置。【VERIFIED · 命令输出】

## 包合法性审计

**不适用** —— 本阶段不安装任何外部包（npm / PyPI / crates 均无新增；ROADMAP.md:750「零新增第三方依赖、构建配方不改」）。

## 不要手写

| 问题 | 不要自建 | 改用 | 原因 |
|------|----------|------|------|
| 列出项目 Skill 与触发条件 | 自己解析 `SKILL.md` 的 frontmatter | `gsd_run skill-manifest --skills-dir .claude/skills` | 规范根、去重、`TRIGGER when:` 解析都在 `lib/init.cjs:4209-4438` |
| 判断是否需要 COVERAGE.md | 人工读 PLAN 猜测 | 真检测器 `lib/api-coverage.cjs` + `check api-coverage.verify-pre` | 子句切分、否定抑制、包形行内代码等规则无法靠直觉复现（§Q7 探针 B/C） |
| 影响面分析 | 用 grep 调用链替代图谱 | code-review-graph（编排者执行并留痕）+ 读源码复核 | 图谱由 vendored `native/mpv` 主导、FFI 边静态不可解，空结果 ≠ 无影响（编排者观察 F-E） |
| 把 code-review-graph 包成项目 skill | 新建包装 skill | 路由表写明「编排者执行、结果写进提示词」 | 裁定 I = (a)（SUMMARY.md:168-171；ROADMAP.md:808） |
| 提交规划文档 | 手写 `git add` / `git commit` | `gsd_run query commit "docs(…)" --files …` | 类型化返回（`skipped_gitignored` / `commit_timeout` 等，gsd-executor.md:805-835） |
| 验证 must_haves | 手工判断制品 | `gsd_run query verify.artifacts` / `verify.key-links` | 统一的存在性 / STUB / 模式判定（verify.cjs:1833-1930） |
| 检查 Skill 文本是否触发封存门 | 靠记忆避词 | `node lib/api-coverage.cjs --json < 文件` | 同上 |

**关键认识：** 本阶段的「实现」只是一份文档，风险全部来自**流程**（提交协议、封存门、运行时工具差异）；所以「不手写」的对象是流程机制，不是代码库。

## 常见陷阱

### 陷阱 1：执行器默认会把有意的未跟踪文件提交掉
**会发生什么：** `gsd-executor.md:553` 第 7 步要求「commit if intentional」，SKILL.md 被提交，违反 U37-2。
**原因：** GSD 的提交协议假定每个任务以提交收尾。
**规避：** PLAN 的 `<prohibitions>` + 任务 `<action>` 明写「不执行提交步骤、不 git add、不加 .gitignore」，并以 truth + 自动检查钉住（§Q3(a)）。
**预警信号：** `git diff --cached --name-only` 出现 `.claude/skills/`；SUMMARY 的 `commits` 不为 0。

### 陷阱 2：PLAN 里的英文触发 `api-coverage.verify-pre`，封存被阻断
**会发生什么：** 一句「wires MCP」或「GitHub API」就让 verify:pre 返回 `block: true`。
**原因：** 检测器 fail-closed，只认同子句动词 + 名词与「大写词 + API」；中文标点不切分子句。
**规避：** §Q7(a) 的 R1–R5 + 预写 `COVERAGE.md` 声明 + 计划后跑 `check api-coverage.verify-pre 37 --raw`。
**预警信号：** 该命令输出 `detected: true` 或消息含「overriding N detected signal(s)」。

### 陷阱 3：「零产品 diff」检查在基线就失败
**会发生什么：** `git diff --stat -- packages native .github` 非空（3 个 `runtime-reactive.jsonl`），验证误红。
**原因：** ZCode 运行时把 agent 状态写进各目录的 `.claude/state/`，而这些文件已被跟踪。
**规避：** 用 `':(exclude)**/.claude/**'` pathspec，并把未跟踪项过滤掉 `.mimosa/` 与 `.claude/`（§Q9 V-08；先例 30-01-PLAN.md:158 同一写法）。

### 陷阱 4：以为 ZCode 会通过 Skill 工具加载这个 Skill
**会发生什么：** Skill 写好了，但没有任何 agent 自动读它；Phase 38 的计划没有路由行。
**原因：** ZCode 的工作区发现根不含 `.claude/skills`。
**规避：** manifest + `<read_first>` 显式路径 + 编排者提示词（§Q2）。

### 陷阱 5：frontmatter 细节让 Skill 被丢弃或不触发
**会发生什么：** `description` 超 1024 字符 → 被丢弃；承重词在 250 字符之后 → 不触发；`description` 里出现 ASCII「: 」→ 严格 YAML 解析报错；`TRIGGER when:` 前有缩进或列表符 → `triggers` 为空。
**规避：** §Q2 推荐文本（561 字符、单行、承重词前置、TRIGGER 行在第 0 列）+ V-01 / V-02 检查。

### 陷阱 6：用 `must_haves.prohibitions` + `verification: test` 表达「保持未跟踪」
**会发生什么：** 没有机器可证的负向测试 → 被标 UNVERIFIED，永远不绿。
**规避：** 写成 truth + 任务体 `<prohibition>` + `<automated>`（§Q3(b)）。

### 陷阱 7：Shell 状态不跨 Bash 调用保留
**会发生什么：** 上一次调用 `export` 的 `PATH` / `https_proxy` / `MPV_KIT_LIBMPV_PATH` 在下一次调用里消失，测试静默回落到宿主 libmpv 或 `gh` 直连失败。
**规避：** 三件套写在同一条命令里（§Q6(a)）；ROADMAP.md:756 要求区分「测过且通过」与「因环境没跑」。

### 陷阱 8：用含中文的 grep 做确定性检查
**会发生什么：** 本宿主 Bash 对中文显示乱码，匹配结果不可靠。
**规避：** Skill 采用「中文（English）」双语标题 + 关键短语英文括注，检查只 grep ASCII（§Q8 可检查性设计规则）。

### 陷阱 9：SUMMARY 的 `commits: 0` 不写原因
**会发生什么：** verify-work 的提交对账（verify-work.md:184-218）与读者无法区分「刻意为零」与「提交丢失」。
**规避：** 照先例 30-01-SUMMARY.md:26-29 的注释写法。

### 陷阱 10：没预期到 code-review 会评审 SKILL.md
**会发生什么：** wave:post 的评审范围取自 SUMMARY `key-files.created`，一份 Markdown 进入 `gsd-code-reviewer`。
**规避：** 这是正常现象（code-review.md:211-293、:418-455 只排除 `.planning/*` 与规划文件名）；把它当作对路由文档的独立审阅，发现项按文档修改处理。

## 代码示例

### 示例 1 — Phase 38 起 PLAN 的「路由」行模板（每任务一行）

```markdown
| 任务 | 任务类型 | skill | agent | 工具 | 执行者 | 证据标注 | 门 / 可能停点 |
|------|----------|-------|-------|------|--------|----------|---------------|
| SUBI-01 纯格式化提交 | 保护面内授权格式化 | 路由 Skill 门 1 | gsd-executor | dart format；golden 门禁；CI | 执行器 + 编排者（影响面查询） | VERIFIED 仅当 diff 仅空白 / 尾逗号 | 门 1 / (c) |
```

### 示例 2 — 停点呈报模板（逐字格式：ROADMAP.md:749）

```markdown
## 停点呈报：<停点编号，如 (a) 补丁阶梯第 ③ 级>

**问题：** <一句话说明要决定什么>
**已核实事实：** <每条带 VERIFIED / CLAIMED / UNVERIFIED + file:line>
**可选方案与后果：** <每个方案的后果，包括不做的后果>
**建议：** <编排者建议；停点不自行放行，等用户裁定>
```

### 示例 3 — SUMMARY frontmatter 节选（零任务提交的诚实写法；先例 30-01-SUMMARY.md:26-44）

```yaml
actuals:
  tokens: <SKILL.md 字符数 / 4>
  tasks: 2
  commits: 0        # MEASURED: git rev-list --count gsd-plan-head-before-37-01..HEAD — by design: the sole output is LOCAL-ONLY (user decision 2026-12-27; precedent 30-01)
key-files:
  created:
    - .claude/skills/mpv-kit-task-router/SKILL.md (LOCAL-ONLY — never staged, per plan prohibition)
  modified: []      # zero product diff: git diff --name-only -- packages native .github ':(exclude)**/.claude/**' -> empty
```

### 示例 4 — 编排者在 Phase 38 改动前的影响面查询留痕（ROUT-06）

```text
get_minimal_context_tool → 若 not_ready / stale_graph：先 build_or_update_graph_tool（增量），
再 get_impact_radius_tool(changed_files=[<将改动的文件>], max_depth=1, detail_level=compact)，
把「受影响文件 / unmatched_files / unresolved_call_sites」原样写进 PLAN 或 SUMMARY；
查询范围限定 packages/；Dart→libmpv 的 FFI 边解析不到 → 以源码直读为准。
```
（依据：编排者观察 F-E；ROADMAP.md:748、:755、:795；根 `CLAUDE.md:16-24`。）

## 安全域

`workflow.security_enforcement: true`（config.json:48）→ 本节必需。本阶段**不产生任何运行时代码**，OWASP ASVS 的功能性类别均不适用：

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | — |
| V3 Session Management | no | — |
| V4 Access Control | no | — |
| V5 Input Validation | no | 无不可信输入进入运行时（Skill 是 Markdown 文档） |
| V6 Cryptography | no | — |
| V10 Malicious Code Safeguards (供应链) | yes（仅流程） | 零新增依赖；不运行任何第三方脚本；本阶段不下载外部内容 |

**本阶段真正的安全面 = Skill 所编码的合规规则本身**（人工审阅项 M-04）：PotPlayer 禁逆向 / REA 禁用（ROADMAP.md:753）、第三方脚本「人工审查 → 独立空目录 `python -I` → 脚本不入库」、外部下载隔离与只读、Mimosa 结论不完整不得称安全、`gh` 经代理。

**PLAN `<threat_model>` 建议（镜像先例 30-01-PLAN.md:179-196；`T-37-NN` 跨计划唯一，`T-37-SC` 每个计划保留）。**

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-37-01 | Tampering | Skill 内容与条文漂移 | medium | mitigate | 四个停点 / 阶梯 / 两道门逐字引用并标 `path:line`；V-05 检查；人工对照 ROADMAP.md:747-757 |
| T-37-02 | Compliance (Information Disclosure) | Skill 指示对 PotPlayer 用 REA，或指示运行未审查脚本 | medium | mitigate | 安全合规节逐字取自 ROADMAP.md:753 / REQUIREMENTS.md:176；人工审阅 |
| T-37-03 | Tampering (process) | Skill 被提交，或产品目录被改 | medium | mitigate | `<prohibition>` + V-07 + V-08 |
| T-37-04 | Repudiation | MCP 取证无留痕 | low | mitigate | ROUT-06 规则要求把影响面查询结果写进 PLAN / SUMMARY |
| T-37-SC | Tampering | npm/pip/cargo installs | high | accept | 本计划不安装任何包 |

**信任边界：** 编排者（MCP / `gh` / Mimosa）→ agent 提示词；路由 Skill → PLAN → 执行器；第三方脚本与外部下载 → 仓库（隔离目录）；本地代理 → GitHub。
**已知威胁模式（agent 工作流）：** 上游 issue / 第三方脚本文本的提示注入（缓解：人工审查 + `python -I` + 隔离目录 + 只读）；扫描结论不完整导致虚假安全声明（缓解：ROADMAP.md:755 的诚实规则）。

## 假设与未核实清单

| # | 条目 | 标注 | 来源 / 原因 | 若错的风险 |
|---|------|------|-------------|------------|
| C1 | `D:\PotPlayer\License.txt:513` 禁止逆向 | CLAIMED | ROADMAP.md:753；REQUIREMENTS.md:10（本次超出允许读取范围，未读原文件） | 低——条文已由用户多轮确认 |
| C2 | `gh` 经代理 `https_proxy=http://127.0.0.1:7897` 可用 | CLAIMED | ROADMAP.md:755；SUMMARY.md:43（本次未联网） | 中——Phase 38 启动日复核会首先撞上 |
| C3 | Mimosa `scanner_enobufs` 导致结论不完整 | CLAIMED | ROADMAP.md:808；REQUIREMENTS.md:145 | 低——规则「不完整不得称安全」无论真假都成立 |
| C4 | 4 个字幕缺陷的上游状态与机制链 | CLAIMED | ADVISORY-patch-ladder.md:22-36、:126-135（2026-12-27；本次未重读 mpv 源码这些行） | 中——随时间变化，须启动日复核 |
| C5 | `keep-open-pause: no` / 长片段 + loop 的规避效果 | CLAIMED | ROADMAP.md:754、:844；SUMMARY.md:106 | 中——Phase 38 首个测试先钉死 |
| C6 | 两份文件的格式化 diff 规模（13 行含两处尾逗号；6 行） | CLAIMED | SUMMARY.md:153 | 低——Phase 38 预检可即时复核 |
| C7 | EOF 置 pause 的**运行期**表现 | CLAIMED | SUMMARY.md:106「编排者实测」；源码侧已 VERIFIED | 低 |
| U1 | `general-purpose` 子 agent 在 ZCode 下的工具集 | **UNVERIFIED** | 约束禁止派生 agent | 路由表对它的「执行者」描述可能不准 |
| U2 | Context7 在 ZCode 下对 planner / executor 是否可用 | **UNVERIFIED** | 未观察这两个 agent 的实际工具列表 | 低——本阶段不需要文档查询 |
| U3 | 编排者会话是否启用 Mimosa MCP | **UNVERIFIED** | 项目 `.mcp.json` 未配置；用户级未查 | 深度扫描时才发现 |
| U4 | 失败 integration test 后清理挂起进程的具体命令 | **UNVERIFIED** | 仓库无成文规则；本次禁止起进程 | Phase 38 首个 integration test 计划必须先钉死 |
| U5 | 本机 hook 缓存里真实 bundle 的具体子目录 | **UNVERIFIED** | 未展开 `.dart_tool/hooks_runner/…` | 低——README.md:94-101 给出定位方法 |
| U6 | `vo=null` 下 `sub-text` 是否随 TICK 更新；三个探针的观测点 | **UNVERIFIED** | ROADMAP.md:844、:833 | Phase 38 需 `--research-phase` |
| U7 | 完成对账在零任务提交时是否由收尾提交满足「matching commits」 | **UNVERIFIED** | 机制推断（completion-reconciliation.md:30-36） | 仅在执行器完成信号丢失时相关 |
| U8 | AI 集成预检是否会对 Phase 37 弹出非阻塞推荐 | **UNVERIFIED** | 规则已读（plan-phase.md:510-512），实际行为未观察 | 低——非阻塞 |
| U9 | Claude Code 运行时对 `.claude/skills` 的 1024 字符上限 | **UNVERIFIED**（ZCode 侧已 VERIFIED） | 本次只验证了 ZCode 指南与 GSD manifest | 低 |
| U10 | 编排者自身是否持有 WebSearch / WebFetch / Context7 | **UNVERIFIED** | 只观察了研究员会话 | 低 |

## 未决问题

1. **是否让 ZCode 的 Skill 工具也能发现这个 Skill？**
   - 已知：ZCode 发现根 = `.zcode/skills` / `.agents/skills`（§Q2）；用户已定路径 `.claude/skills/…`（U37-1）且本阶段只允许在该目录建文件（U37-5）。
   - 建议：本阶段不动；靠 `<read_first>` 显式路径。若日后想要 Skill 工具触发，由用户决定是否另放一份（会引入双份真源，需同步规则）。
2. **`COVERAGE.md` 用规范名还是 `37-COVERAGE.md`？**
   - 已知：门禁两者都接受（gate-api-coverage-verify-pre.cjs:242-250）；plan:pre 片段写的是 `${PHASE_DIR}/COVERAGE.md`。
   - 建议：用规范名 `COVERAGE.md`（与 GSD 片段一致，避免其他工具只认规范名）。
3. **Phase 37 是否拆成两个任务（写 + 验证）还是一个？**
   - 已知：先例 30-01 是 2 个任务、零提交。
   - 建议：2 个任务（写作任务带 V-00…V-06；验证任务带 V-07…V-10 并写留痕），都无提交；若规划者合并为一个也可，但 V-07 / V-08 必须在 SUMMARY 之前跑。
4. **`validate-phase` 对本阶段的结论形态**
   - 已知：人工审阅项会被登记为 manual-only；预期 VALIDATED (PARTIAL)。
   - 建议：接受 PARTIAL 为纯文档阶段的正常形态，不为了让它变绿而伪造测试。

## 环境可用性

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| `gsd-tools.cjs` | skill-manifest / verify / 门禁 / commit | ✓ | 1.25.0（两处安装相同） | — |
| `node` | gsd-tools、检查 | ✓ | v26.12.1 | — |
| `git` | 未跟踪 / 零 diff 检查 | ✓ | 2.54.0.windows.1 | — |
| `gh` CLI | 社区取证（Phase 38+） | ✓ | 2.94.0 | 经代理；本次未使用 |
| `python` | `python -I` 第三方脚本（Phase 38） | ✓ | 3.12.8 | — |
| `dart` / `flutter` | 本阶段不需要 | ✓ 存在（`/d/flutter/bin`） | 未探测（约束禁止构建 / 测试） | — |
| code-review-graph MCP | ROUT-06 影响面查询 | ✓ 编排者 | — | 图谱过期 → 增量更新；FFI 边 → 读源码 |
| Mimosa / REA | 提交钩子 / 深度扫描 / 二进制 RE | ✓ 插件 skill（编排者） | mimosa 1.0.4 | 结论不完整 → 不得称安全；REA 禁用于 PotPlayer |
| Context7 | 文档查询 | **UNVERIFIED** | — | WebSearch / WebFetch（研究员会话有）或读 vendored 源码 |
| graphify 知识图谱 | 调研 Step 1.3 的图上下文 | ✗ 已禁用（`graphify.enabled: false`） | — | 跳过（code-review-graph 承担该角色） |
| 本地代理 `127.0.0.1:7897` | `gh` | **UNVERIFIED**（未联网） | — | — |

**缺失且无回退：** 无（本阶段无外部依赖阻断）。
**缺失但有回退：** Context7（本阶段不需要）；代理（本阶段不需要）。

## 来源

### 主要（HIGH —— 本次直接读取 / 运行）
- 仓库：`.planning/ROADMAP.md:740-849`；`.planning/REQUIREMENTS.md:1-33、:153-219`；`.planning/STATE.md:1-30、:385-390、:498-551`；`.planning/config.json`；`.planning/research/SUMMARY.md`；`.planning/research/ADVISORY-patch-ladder.md`；`.planning/milestones/v0.1.9-phases/30-context7/30-01-PLAN.md`、`30-01-SUMMARY.md`；`.planning/milestones/v0.1.10-phases/34-thmb/34-08-SUMMARY.md:128-135`；`.claude/CLAUDE.md`；`.claude/skills/*/SKILL.md`（4 个）；`CLAUDE.md`（根）；`README.md:88-137`；`.github/workflows/flutter-plugin.yml:78-156`；`.github/workflows/native-verify.yml:432-531`；`native/mpv/player/playloop.c:984-1019`；`native/mpv/player/loadfile.c:1832-1845、:2098-2137`；`native/mpv/options/options.c:626-635`；`native/tests/video_renderer_golden_sw.cc:1-60`；`native/tests/golden/sw.txt:1-30`；`packages/mpv_kit/lib/src/player/player.dart`、`thumbnail/worker_options.dart`（grep）；`.mcp.json`；`.gitignore`。
- GSD（1.25.0，`.zcode\gsd-core\` 与 `.claude\{agents,gsd-core}\`）：`agents/gsd-{planner,executor,plan-checker,phase-researcher,verifier,roadmapper,pattern-mapper}.md`；`workflows/{plan-phase,execute-phase,verify-work,validate-phase,code-review}.md` 及 `steps/{plan-pre-dispatch,threat-id-gate,completion-reconciliation}.md`；`templates/{VALIDATION,phase-prompt}.md`；`bin/gsd-tools.cjs`；`bin/lib/{init,verify,api-coverage,assumption-delta,gate-api-coverage-verify-pre,capability-registry,prohibition-enforcement,frontmatter}.cjs`；`references/project-skills-discovery.md`。
- ZCode 官方插件指南：`…\zcode-plugins-official\zcode-guide\0.3.0\skills\diagnosing-skills\SKILL.md`；`…\mimosa\1.0.4\payload\skills\mimosa-security-scan\SKILL.md`；`C:\Users\REDACTED\.zcode\skills\reverse-engineer-anything\SKILL.md`。
- 命令输出：`skill-manifest`（真实 + 探针）；`roadmap.get-phase 37`；`api-coverage.cjs` 探针 A/B/C/R；`assumption-delta.cjs`；`check api-coverage.verify-pre 37`；`check ui-safety-gate 37`；`validateCoverageMatrix()`；`git ls-files` / `check-ignore` / `status` / `diff` / `log`；`gh --version` / `node --version` / `python --version` / `git --version`；`cmp`。探针文件在 `.planning/tmp/p37/`（gitignored，可删）。

### 次要（MEDIUM —— 有来源陈述，本次未独立复核）
- 编排者本会话观察 F-A…F-F（工具渲染、图谱查询结果、检测器结果）。
- SUMMARY.md 与 ADVISORY-patch-ladder.md 的源码级与上游状态结论（CLAIMED）。

### 第三级（LOW）
- 无网络检索来源；本次未使用 research-plan / research-store 缓存 seam（全部为本地来源，config 搜索 provider 均为 false，且编排者限定只写一个文件——同 SUMMARY.md:293 第 18 条先例）。

## 元数据

**置信度分解：**
- 执行者矩阵 / Skill 加载机制：**HIGH** —— `tools:` 行、manifest 源码与真实输出、ZCode 指南均已亲手核对；仅 `general-purpose` 与个别运行时工具集 UNVERIFIED。
- 未跟踪交付物的处理：**HIGH** —— 有已执行并通过验证的仓库内先例（30-01）与执行器 / 验证器源码依据。
- 封存期检测器：**HIGH** —— 读源码并用真检测器跑了对照探针。
- 测试卫生事实：**HIGH（源码侧）/ MEDIUM（运行期）** —— keep-open、bundle 解析、golden 性质均读到代码行；规避效果与进程清理命令未实测。
- Skill 内容条文：**HIGH（行号）** / 条文所述外部事实 CLAIMED。

**Research date:** 2026-12-27
**Valid until:** 2027-01-26（稳定项 30 天）；GSD 机制类结论在 `gsd-core` 版本离开 1.25.0 时即需复核；上游 issue / PR 状态在每个阶段启动日复核（ROADMAP.md:748）。
