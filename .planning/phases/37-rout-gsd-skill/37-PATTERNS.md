# Phase 37: ROUT GSD 任务路由 Skill - Pattern Map

**Mapped:** 2026-12-27
**Files analyzed:** 4（1 个主交付物 + 3 个规划者侧文件）
**Analogs found:** 4 / 4（主交付物按角色 + 位置为 exact；其「中文表格正文 / 双语 description / TRIGGER 行」三个局部在仓库内无先例，替代来源 = 37-RESEARCH.md）

> **范围。** 本阶段是纯文档阶段：唯一交付物是 `.claude/skills/mpv-kit-task-router/SKILL.md`（未跟踪，U37-2），`packages/`、`native/`、`.github/` 零 diff。本文件按比例只设一个主条目，外加规划者写 `37-01-PLAN.md`、`COVERAGE.md` 与规定 `37-01-SUMMARY.md` 形态所需的类比。用户锁定决策在 37-RESEARCH.md「用户已锁定决策」节（本阶段无 CONTEXT.md）；RESEARCH 已给出的文本这里只指节号、不重复。
>
> **Tracked-Source Gate 与 local-only 区分（2026-12-27 逐条实跑）。** 下表每个类比都跑过 `git ls-files -- <path>`；没有引用任何 gitignored 的安装 / 运行时 mirror。四个先例 skill 是**未跟踪的本地文件**——既非 mirror，也没有 tracked origin 可替代（`find ~/.claude ~/.zcode -maxdepth 9 -type d -name debug-issue` 无其他副本）。它们与新 Skill 的存放形态相同（U37-2：与 4 个先例一致、不提交），所以这里的「未跟踪」是属性而不是缺陷；规划者只**读取**它们取约定，绝不编辑、绝不 `git add -f`。

| 类比 | 跟踪状态（实跑） | 标注 |
|------|------------------|------|
| `.planning/milestones/v0.1.9-phases/30-context7/30-01-PLAN.md` | `git ls-files` 命中 | `[TRACKED]` |
| `.planning/milestones/v0.1.9-phases/30-context7/30-01-SUMMARY.md` | `git ls-files` 命中 | `[TRACKED]` |
| `.planning/milestones/v0.1.10-phases/31-flke-playlist/COVERAGE.md` | `git ls-files` 命中 | `[TRACKED]` |
| `.claude/CLAUDE.md` | `git ls-files` 命中 | `[TRACKED]`（只作「不要动」提示，见 Shared Patterns E） |
| `.claude/skills/{debug-issue,explore-codebase,refactor-safely,review-changes}/SKILL.md` | `git ls-files -- .claude/skills` 无输出；`git status --short -- .claude/skills` → `?? .claude/skills/`；`git check-ignore -v …/debug-issue/SKILL.md` exit 1（未被忽略） | `[LOCAL-ONLY / UNTRACKED]` |
| `CLAUDE.md`（仓库根） | `git ls-files` 无输出；`git check-ignore -v` exit 1 | `[LOCAL-ONLY / UNTRACKED]`（只读内容源） |
| `C:\Users\REDACTED\.claude\gsd-core\bin\lib\init.cjs` | 仓库外（GSD 1.25.0 安装；与 `.zcode\gsd-core\bin\lib\init.cjs` 经 `cmp` 字节相同） | `[外部安装 · 只读参考]` |
| `C:\Users\REDACTED\.zcode\gsd-core\references\project-skills-discovery.md` | 仓库外 | `[外部安装 · 只读参考]` |

## 规划者速览

1. SKILL.md 的 frontmatter 只有 `name` 与单行 `description` 两个键（先例 `:1-4`）；`name` = 目录名；`description` 值内不得出现 ASCII「: 」。
2. 正文第一批行是 5 条 `TRIGGER when:`，必须从**第 0 列**开始（`init.cjs:4355` 的 `^…$` 逐行匹配）；前面有缩进 / 列表符 / `>` 就不会被解析。4 个先例的 `triggers` 全是 `[]`，正因为它们没有这种行。
3. 8 个必备章节必须是 `## ` 级且标题含英文 token（V-03）；路由表与示例路由行要直接落在各自的 `## ` 节内（V-04 / V-06 以「到下一个 `^## `」截取）。
4. 名称 `mpv-kit-task-router` 不以 `gsd-` 开头，manifest 的 `installation.gsd_skills_installed` 因此保持 `false`（`init.cjs:4425`）；占位名 `gsd-task-router` 会把它翻成 `true`。
5. PLAN 的「不提交」= 先例的三件套（`files_modified` 列出未跟踪路径 + truth「exists LOCAL-ONLY」+ `<prohibition>`），再加本阶段必须补的第四样：`<action>` 里明写「不执行提交步骤」。先例 30-01 只有三件套；第四样是 RESEARCH §Q3(a) 针对执行器默认提交协议补的。
6. 「保持未跟踪」不要写成 `must_haves.prohibitions` + `verification: test`（RESEARCH §Q3(b)：没有负向测试就永远不绿）。
7. 零 diff 门必须带 `':(exclude)**/.claude/**'` pathspec（先例 `30-01-PLAN.md:158` 同一写法）。
8. PLAN 正文英文措辞遵守 RESEARCH §Q7(a) 的 R1–R5；Skill 全文放围栏代码块；预写 `COVERAGE.md`（格式类比 `31-flke-playlist/COVERAGE.md`，声明行文本取 RESEARCH §Q7(a)）。
9. 不要改 `.claude/CLAUDE.md:412-417` 的 GSD 托管「Project Skills」块（已跟踪文件）。
10. SUMMARY 的 `commits: 0` 必须带原因注释（`30-01-SUMMARY.md:29`）。

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `.claude/skills/mpv-kit-task-router/SKILL.md`（NEW · 未跟踪） | config（项目 Skill：声明式 agent 指令文档） | file-I/O（只读声明：`skill-manifest` 解析 frontmatter 与 TRIGGER 行 → agent 按需 `Read`） | `.claude/skills/review-changes/SKILL.md`（主）+ `debug-issue` / `explore-codebase` / `refactor-safely`（同族佐证）`[LOCAL-ONLY / UNTRACKED]` | exact（同角色、同位置、同 frontmatter 形状；正文语言 / 表格 / TRIGGER 行为刻意差异） |
| `.planning/phases/37-rout-gsd-skill/37-01-PLAN.md`（规划者写） | config（GSD 计划文档） | file-I/O（声明式计划 → 执行器 / 验证器读取） | `.planning/milestones/v0.1.9-phases/30-context7/30-01-PLAN.md` `[TRACKED]` | exact（纯文档 + local-only 交付物 + 零逐任务提交，已执行并通过验证） |
| `.planning/phases/37-rout-gsd-skill/COVERAGE.md`（NEW） | config（封存门声明） | file-I/O（`api-coverage.verify-pre` 读取） | `.planning/milestones/v0.1.10-phases/31-flke-playlist/COVERAGE.md` `[TRACKED]`（8 个已跟踪先例中最近的一个） | exact（格式）；声明行文本取 RESEARCH §Q7(a) |
| `.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md`（执行器写，规划者以 `<output>` 规定） | config（记账文档） | file-I/O（verify-work / 验证器读取） | `.planning/milestones/v0.1.9-phases/30-context7/30-01-SUMMARY.md` `[TRACKED]` | exact（零任务提交的诚实写法） |

`SECURITY.md`（阶段目录，由 `secure-phase` 从 PLAN 的 `<threat_model>` 生成）与 `37-VALIDATION.md`（映射时已存在于阶段目录，本映射未读、未改）不单列：前者按下方 2.7 的 `<threat_model>` 骨架 + RESEARCH「安全域」表写，后者已由 RESEARCH 的 Validation Architecture 生成。

---

## Pattern Assignments

### 1. `.claude/skills/mpv-kit-task-router/SKILL.md`（config · file-I/O · 主交付物）

**Analog:** `.claude/skills/review-changes/SKILL.md`（主：四个先例中唯一带 `### Output Format` 节，最接近「带呈报模板」的路由文档）；同族佐证 `debug-issue` / `explore-codebase` / `refactor-safely`。四者均 `[LOCAL-ONLY / UNTRACKED]`，同一时刻落盘（mtime 2026-11-15 21:21:06，`stat` 实测），彼此同形。

#### 1.1 Frontmatter 形状（照抄）

`review-changes/SKILL.md:1-4`：

```yaml
---
name: review-changes
description: Perform a structured code review using change detection and impact
---
```

其余三个文件的 `:2-3`（与上面同形）：

| 文件 | `:2` | `:3` |
|------|------|------|
| `debug-issue/SKILL.md` | `name: debug-issue` | `description: Systematically debug issues using graph-powered code navigation` |
| `explore-codebase/SKILL.md` | `name: explore-codebase` | `description: Navigate and understand codebase structure using the knowledge graph` |
| `refactor-safely/SKILL.md` | `name: refactor-safely` | `description: Plan and execute safe refactoring using dependency analysis` |

要复制的约定：

- 恰好两个键：`name`、`description`；没有 `triggers`、`allowed-tools`、`model` 等其他键。
- `name` 与目录名逐字相同（kebab-case）。
- `description` 单行、不加引号、无句末句点、值内无 ASCII「: 」（约 60–70 字符）。
- 第 1 行与第 4 行是 `---`，第 5 行空行，正文从第 6 行开始。
- 文件编码与行尾：四个先例是 ASCII + CRLF、以单个换行结尾（`tail -c 3 …/debug-issue/SKILL.md` → `.\r\n`）。本宿主 Write 工具写出的是 UTF-8（无 BOM）+ LF（`file` 对 `37-RESEARCH.md`、`37-VALIDATION.md` 与本文件的实测）。新 Skill 含中文，必然是 UTF-8 + LF——这与先例不同但**不承重**：本宿主 `grep` 对 CRLF 文件的 `$` 锚点照常命中（`grep -c '^name: debug-issue$'` 在 CRLF 的 `debug-issue/SKILL.md` 上返回 1），GSD manifest 对 CRLF 先例的 `name` / `description` 也解析正确（见 1.5）。不要刻意转成 CRLF。

#### 1.2 正文形状（照抄骨架）

`review-changes/SKILL.md:6-20`（逐字）：

```markdown
## Review Changes

Review a change set with risk scores and blast radius from the knowledge graph.

### Steps

1. Call `detect_changes_tool` for risk-scored changed functions, test gaps and affected flows.
2. Call `get_affected_flows_tool` only when you need the steps of an affected flow.
3. For each high-risk function, call `query_graph_tool` with `pattern="tests_for"` to check test coverage.
4. Call `get_impact_radius_tool` when the blast radius is not clear from step 1.
5. Suggest specific test cases for untested changes.

### Output Format

Group findings by risk level (high, medium, low). For each finding give what changed and why it matters, its test coverage, and the suggested fix. End with a merge recommendation.
```

四个文件共有的收尾节 `## Token Efficiency Rules`（`debug-issue:18-23`、`explore-codebase:19-24`、`refactor-safely:19-24`、`review-changes:22-27`）的最后一条（`debug-issue:23`，其余三文件同文）：

```markdown
- Read the implementation and its tests before changing code. The graph narrows scope; it does not replace the source.
```

要复制的约定：

- 顶级标题用 `##`（不是 `#`），文字是 skill 名的 Title Case（每个文件 `:6`）；标题下一句目的陈述（`:8`）。
- `### Steps` + 编号列表，每步一个祈使句（`:10-16`）。
- 可选的 `### Output Format` 用一段话规定输出形态（`:18-20`）——新 Skill 的「停点呈报格式」可参照此节的**位置**（正文末尾），但内容是四段模板（RESEARCH 代码示例 2）。
- 不需要照搬 `## Token Efficiency Rules`：其内容是 code-review-graph 的调用预算，而新 Skill 面向没有 MCP 的执行者；其中「读源码为准」这一条的精神由 ROUT-06 规则节承接（RESEARCH §Q8 第 8 节附则 2）。
- 体量：先例 23 / 24 / 24 / 27 行，英文，无表格。

#### 1.3 与先例的刻意差异（不要照抄的部分）

| 维度 | 4 个先例 | 新 SKILL.md（依据） |
|------|----------|---------------------|
| 正文语言 | 英文 | 中文（U37-3）；标题写「中文（English）」双语（RESEARCH §Q8 可检查性设计规则） |
| `description` | 英文，约 60–70 字符 | 中英双语单行，561 字符，承重词在前 250 字符内（RESEARCH §Q2 推荐文本；ZCode 上限 1024 字符） |
| `TRIGGER when:` | 无，`triggers` 均为 `[]` | 正文第 0 列 5 行（RESEARCH §Q2 推荐文本） |
| 表格 | 无 | 路由表（11 行）+ 示例路由行（4 行），Markdown 管道表（RESEARCH §Q8、§Q4） |
| 章节数 | 3–4 | 8 个必备 `## ` 节 + frontmatter 后的 TRIGGER 块（RESEARCH §Q8 大纲） |
| 体量 | 23–27 行 | 110–150 行（RESEARCH §Q8） |
| 谁能用 | 只有持有 code-review-graph MCP 的执行者（编排者） | 「读文件」即生效：manifest + `<read_first>`（RESEARCH §Q2） |

#### 1.4 GSD manifest 的解析契约（新 Skill 必须满足）

**Source:** `C:\Users\REDACTED\.claude\gsd-core\bin\lib\init.cjs:4342-4374`（`pushSkillEntry`；`.zcode` 副本字节相同，行号一致）——逐字：

```js
            const frontmatter = extractFrontmatter(content, sourcePath);
            const dirPart = relPath.replace(/\/SKILL\.md$/, '');
            const stem = dirPart.includes('/') ? dirPart.split('/').pop() : dirPart;
            const name = frontmatter['name'] || stem;
            if (seenNamesInRoot.has(name))
                return false; // dedupe dual-routed concretes
            seenNamesInRoot.add(name);
            const description = frontmatter['description'] || '';
            const triggers = [];
            // TRIGGER lines are read from the body after the block `extractFrontmatter` read (the
            // one fence owner), so a `---` inside a frontmatter value cannot start the body early.
            const block = frontmatterBlock(content);
            if (block) {
                const triggerLines = block.rest.match(/^TRIGGER\s+when:\s*(.+)$/gmi);
                if (triggerLines) {
                    for (const line of triggerLines) {
                        const m = line.match(/^TRIGGER\s+when:\s*(.+)$/i);
                        if (m)
                            triggers.push(m[1].trim());
                    }
                }
            }
            skills.push({
                name,
                description,
                triggers,
                path: dirPart,
                file_path: relPath,
                root: rootInfo.root,
                scope: rootInfo.scope,
                installed: rootInfo.scope !== 'import-only',
                deprecated: !!rootInfo.deprecated,
            });
```

同一文件里的三条关键行。`:4382`（平铺布局只认 `<entry>/SKILL.md`）：

```js
            const skillMdPath = node_path_1.default.join(rootPath, entry.name, 'SKILL.md');
```

`:4393`（嵌套布局只对 `gsd-ns-*` 目录生效）：

```js
            if (!entry.name.startsWith('gsd-ns-'))
```

`:4425`（`gsd_skills_installed` 的判定）：

```js
    const gsdSkillsInstalled = skills.some((skill) => skill.name.startsWith('gsd-'));
```

**Apply to:** `.claude/skills/mpv-kit-task-router/SKILL.md` 的 frontmatter 与正文前几行。由源码推出的规则：

- `name` 缺省 = 目录名（`:4343-4345`），`description` 缺省 = 空串（`:4349`）。先例都显式写了两个键，新 Skill 照写。
- `TRIGGER when:` 只在 **frontmatter 之后的正文**（`block.rest`）里匹配（`:4351-4355`）。正则 `^TRIGGER\s+when:\s*(.+)$` 带标志 `gmi`：`^` / `$` 逐行生效、大小写不敏感，所以行必须从**第 0 列**开始，前面不能有缩进、列表符或 `>`；`TRIGGER` 与 `when:` 后各至少一个空白；捕获到行尾再 `trim()`（`:4360`）。
- 正则直接跑在正文上，**不剥离围栏代码块**——围栏里第 0 列的 `TRIGGER when:` 同样计入 `triggers`。所以 SKILL.md 里只在真实触发条件处写这种行，引用 / 示例里不要在第 0 列出现它。
- CRLF 文件下的 TRIGGER 解析**未实测**（先例没有这种行）；新文件由 Write 工具写成 LF，不涉及。
- 同一根内按 `name` 去重，先到先得（`:4346-4348`）。
- manifest 只列平铺的 `<entry>/SKILL.md`（`:4382-4385`）；嵌套的 `<entry>/skills/<stem>/SKILL.md` 只对 `gsd-ns-*` 目录生效（`:4388-4416`）→ `references/` 之类的附属目录不会出现在 manifest 里，这是保持单文件的机制性理由（RESEARCH §Q8）。
- `file_path` 恒为正斜杠的 `<目录>/SKILL.md`（`:4385`；注释 `:4337-4340`）→ 对应 V-01 断言的 `mpv-kit-task-router/SKILL.md`。
- `installation.gsd_skills_installed` 由「是否有 `gsd-` 开头的 skill 名」决定（`:4425`）→ `mpv-kit-task-router`（U37-1）使它保持 `false`；若沿用 REQUIREMENTS.md:173 的占位名 `gsd-task-router` 会翻成 `true`。这是 U37-1 命名的一个源码级佐证（RESEARCH 未提）。
- 条目按 root 再 `name` 排序（`:4421-4424`）→ 执行后 manifest 预期 5 个条目，顺序 `debug-issue`、`explore-codebase`、`mpv-kit-task-router`、`refactor-safely`、`review-changes`，`counts.skills` = 5。
- frontmatter 若未被识别，`name` 会缺省成目录名（碰巧相同）但 `triggers` 为空——所以 V-01 的 `e.triggers.length>0` 同时是 frontmatter 识别失败的兜底检查。

#### 1.5 本宿主实跑的 manifest 输出（现状，先例形状）

命令（只读；不要加 `--write`，它会写 `.planning/skill-manifest.json`，`init.cjs:4444-4451`）：

```bash
node C:/Users/REDACTED/.claude/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills
```

输出节选（逐字；`skills` 数组 4 项同形，只列 1 项）：

```json
    {
      "name": "review-changes",
      "description": "Perform a structured code review using change detection and impact",
      "triggers": [],
      "path": "review-changes",
      "file_path": "review-changes/SKILL.md",
      "root": "D:\\mpv_kit\\.claude\\skills",
      "scope": "custom",
      "installed": true,
      "deprecated": false
    },
```

```json
  "installation": {
    "gsd_skills_installed": false,
    "legacy_claude_commands_installed": false
  },
  "counts": {
    "skills": 4,
    "roots": 1
  }
```

与 RESEARCH §Q2 所列形状的一处出入：`roots` 条目实际还带 `"path"` 与 `"deprecated"` 两个字段（本会话输出）。V-01 只读 `skills[].name` / `file_path` / `triggers`，不受影响。

#### 1.6 最小骨架（形状来自先例与解析契约；内容取自 RESEARCH）

```markdown
---
name: mpv-kit-task-router
description: <RESEARCH §Q2 推荐文本，单行，值内无 ASCII「: 」>
---

TRIGGER when: <RESEARCH §Q2 推荐文本，共 5 行，每行第 0 列>

## <中文标题>（How to Use）
...
## <中文标题>（Routing Table）
| 任务类型 | Skill | Agent | 工具 | 执行者 | ... |
## <中文标题>（Gate 1）
...
```

形状约束（来自 RESEARCH §Q9 的确定性检查；这里只列会改变写法的那几条）：

- V-03 对 8 个英文 token 各跑 `grep -q "^## .*$h"` → 8 个章节标题必须是 `## ` 级且含 `Routing Table`、`Gate 1`、`Gate 2`、`Security and Compliance`、`Test Hygiene`、`ROUT-06 Rule`、`Worked Examples`、`Evidence Labels` 之一；全角括号「（」不妨碍匹配。
- V-04 / V-06 用 awk 取「标题到下一个 `^## `」之间的行 → 路由表与示例路由行必须直接位于对应 `## ` 节内，节内若分小节只能用 `###` 及以下；数据行以 `|` 开头。
- V-05 grep 的是 ASCII 标识与英文括注（`SUBI-05`、`MEM-06`、`MEM-07`、`REL-12`、`ROADMAP.md:749`、`ROADMAP.md:747`、`ROADMAP.md:748`、`Verified facts`、`0013-`、`UPSTREAM.md`、`file:line`、`CLAIMED`、`UNVERIFIED`）→ 这就是 RESEARCH §Q8「可检查性设计规则」要求关键短语后跟英文括注、停点用 ASCII 标识的原因。
- V-11 对 SKILL.md 全文跑 `api-coverage.cjs` 与 `assumption-delta.cjs`，要求两者 `detected:false`。RESEARCH §Q2 已对推荐的 description + TRIGGER 文本实测通过；规划者若改写措辞，围栏内可以放宽，散文里仍要避开 RESEARCH §Q7(a) 的动词 + 名词同子句。

#### 1.7 内容取材（指向 RESEARCH，不重复）

| SKILL.md 的组成 | 取材位置 |
|----------------|----------|
| frontmatter `description` 文本 | 37-RESEARCH.md §Q2「推荐的 `description`」 |
| 5 条 `TRIGGER when:` | §Q2「推荐的 `TRIGGER when:` 行」 |
| 章节大纲（0–10 节）、路由表的 11 行 | §Q8 |
| 可检查性设计规则（双语标题 / 英文括注 / ASCII 标识） | §Q8 |
| 四个示例路由行 | §Q4 |
| 门 1 / 门 2 条文（逐字） | §Q5 |
| 测试卫生四条事实 | §Q6 |
| Skill 内事实应带的 VERIFIED / CLAIMED / UNVERIFIED 标签 | §Q8 末「Skill 内事实应带的标签」 |
| 确定性检查 V-00…V-06、V-11 | §Q9 |
| ZCode frontmatter 硬限制（1024 字符上限、250 字符截断、无缩进键） | §Q2 |
| ROUT-06 附则 2 的条文来源（「空结果 ≠ 不存在」） | 根 `CLAUDE.md:16-24`（未跟踪，只读；`Read` 已核对 `:24` 原文 `An empty graph result can mean "not indexed" or "not statically visible", not "does not exist".`） |

---

### 2. `.planning/phases/37-rout-gsd-skill/37-01-PLAN.md`（config · 规划者写）

**Analog:** `.planning/milestones/v0.1.9-phases/30-context7/30-01-PLAN.md` `[TRACKED]`（209 行；执行时位于 `.planning/phases/30-context7/`，已随 `a59ba46` 归档到 milestones）。它是仓库里唯一「唯一产出 = 刻意未跟踪文件」且已执行、已通过验证的计划（RESEARCH §Q3(a)）。以下片段逐字，行号相对该文件。

#### 2.1 Frontmatter（`:1-10`、`:22`、`:25-28`）

```yaml
---
phase: 30-context7
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - .planning/phases/30-context7/30-CONTEXT7-AUDIT.md
autonomous: true
requirements: [CTX7SEC-01]
```

LOCAL-ONLY truth（`:22`）：

```yaml
    - ".planning/phases/30-context7/30-CONTEXT7-AUDIT.md exists LOCAL-ONLY (git ls-files count == 0 for the whole phase) carrying: classification header, provenance ledger, IG matrix, FP classification table, positive anchors, cache inventory, machine gate block, and an explicit zero-derived-code conclusion scoped to the bounded usage window (D-02: no git-history archaeology)."
```

artifacts（`:25-28`）：

```yaml
  artifacts:
    - path: ".planning/phases/30-context7/30-CONTEXT7-AUDIT.md"
      provides: "CTX7SEC-01 evidence chain: provenance ledger + IG-01..IG-06 zero-hit matrix + FP classification + positive 0.42.0 anchors + cache inventory + machine gate block"
      contains: "IG-06"
```

约定：`files_modified` 照常列出**未跟踪**的交付物路径；「保持未跟踪」写成一条可确定性检查的 truth，而不是 test-tier prohibition（RESEARCH §Q3(b)）；`artifacts` 用 `- path / provides / contains` 三键。37-01 的对应文本 RESEARCH §Q3(a) 已给出（含 `key_links` 一条）。

#### 2.2 objective / context（`:47-49`、`:57-64`）

```markdown
Purpose: this is the evidence-chain core of the phase (TRACER_MODE natural tracer) — the audit artifact grounds plan 30-02's public SECURITY.md threats_open=0 statement (D-01). Zero product code is touched; the only output is the local-only audit ledger.

Output: `.planning/phases/30-context7/30-CONTEXT7-AUDIT.md` (local-only, never staged).
```

```xml
<context>
@.planning/phases/30-context7/30-CONTEXT.md
@.planning/phases/30-context7/30-PATTERNS.md
@.planning/phases/24-lcyc/research-inputs.md
@.planning/phases/27-resz/27-VERIFICATION.md
@native/patches/UPSTREAM.md
@tools/check_patches.sh
</context>
```

约定：objective 末尾一句写明「零产品代码 + 唯一产出是 local-only 文件」；`<context>` 用 `@路径` 列出输入，其中**包含同阶段的 PATTERNS.md**（`:59`）→ 37-01 应列 `@.planning/phases/37-rout-gsd-skill/37-RESEARCH.md`、`37-PATTERNS.md`、`37-VALIDATION.md`。本阶段无 CONTEXT.md。`<execution_context>`（`:52-55`）照常引用 `@$HOME/.zcode/gsd-core/workflows/execute-plan.md` 与 `@$HOME/.zcode/gsd-core/templates/summary.md`。

#### 2.3 prohibitions（`:66-69`；容器闭合在 `:72`）

```xml
<prohibitions>
  <prohibition>Never modify, delete, or stage anything under native/, packages/, tools/, example/, or any other tracked path — this plan is read-only on the entire tree except its own audit artifact.</prohibition>
  <prohibition>Never stage 30-CONTEXT7-AUDIT.md (no git add, no git add -f); it stays local-only for the whole phase.</prohibition>
  <prohibition>Never modify or delete any .planning/research/.cache/*.json file — the inventory is read-only.</prohibition>
```

（`:70-71` 是审计专用的两条禁令，与本阶段无关，略；`:72` 是 `</prohibitions>`。）约定：第一条圈定「除自己的交付物外全树只读」，第二条点名**不得暂存**的文件并给出理由「stays local-only for the whole phase」。37-01 的三条（含「不加 `.gitignore` 规则」）见 RESEARCH §Q3(a)。

#### 2.4 任务头与 `<read_first>`（`:85-93`）

```xml
<task type="tracer">
  <name>Task 1: Tracer — IG-01..IG-06 sweep + full-tree FP classification + positive anchors into the audit ledger</name>
  <files>.planning/phases/30-context7/30-CONTEXT7-AUDIT.md</files>
  <read_first>
    - .planning/phases/30-context7/30-PATTERNS.md — sections "Master-Semantics Intrusion-Check Map", "Negative-Grep Verification Matrix" (exact commands), "Positive 0.42.0 Baseline Confirmation Anchors", and the three "Critical Grep Pitfalls" (explicit roots, doc-comment filter, word-bounded 18842)
    - .planning/phases/30-context7/30-CONTEXT.md — D-02 standard-depth scope and the D-01 boundary this local-only artifact feeds
    - .planning/phases/27-resz/27-VERIFICATION.md lines 120-171 — spot-check / false-positive classification table format
    - .planning/phases/24-lcyc/research-inputs.md — the audit object (sole recorded usage point)
  </read_first>
```

第二个任务的头（`:130`；`tracer` 是 Phase 30 的 TRACER_MODE 专用，`auto` 才是标准类型）与它的 `<done>`（`:164`）：

```xml
<task type="auto">
```

```xml
  <done>Audit complete: sections 1-6 present, all gates re-runnable from the artifact, zero-derived-code conclusion scoped and stated, audit stays untracked, tree untouched.</done>
```

约定：`<read_first>` 每项是「路径 — 节选 + 用途」（`:88-93`），第一项就是同阶段 PATTERNS.md 的具名小节；`<done>` 里明写「stays untracked, tree untouched」。37-01 的两个任务（写作 + 纯验证）RESEARCH「未决问题」第 3 条建议都用 `auto`。

#### 2.5 verify：未跟踪门 + 零 diff 门（`:152-155`，RESEARCH §Q3 引作 `:153-158`）

```xml
  <verify>
    <automated>AUD=.planning/phases/30-context7/30-CONTEXT7-AUDIT.md && grep -q 'PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7' "$AUD" && grep -q "research-inputs.md" "$AUD" && grep -q "webfetch" "$AUD" && grep -q '# Gate 1' "$AUD" && { git ls-files -- .planning/phases/30-context7/30-CONTEXT7-AUDIT.md > /tmp/g30-ls1.txt; test $? -eq 0 && test ! -s /tmp/g30-ls1.txt; } && { git diff -- native packages tools example ':(exclude)**/.claude/**' > /tmp/g30-01.diff; test $? -eq 0 && test ! -s /tmp/g30-01.diff; } && { git ls-files -- .planning/research/resz-evidence/ > /tmp/g30-ls2.txt; test $? -eq 0 && test ! -s /tmp/g30-ls2.txt; } # [HEAD=0 EXPECT==0 @4f0f532 GUARD MUTATION: this plan writing outside its audit artifact]</automated>
    <fails_when>Exit 1 when the live PATCH-DRIFT line is missing (strict: an unreachable relay fails this gate and the plan halts — no softened state is recorded), when the provenance ledger does not cite the sole usage-point file, when the cache inventory lacks provider evidence, when the gate block is absent, when the audit file got staged, when the product diff is non-empty or the diff command itself errors (the redirect form fails the compound on either), or when the third-party evidence dir got tracked — meaning the audit closed dirty, staged, or on a modified tree. [VALIDATED: bash -n exit 0; diff/untracked clauses live-run at planning HEAD 4f0f532 — all clean]</fails_when>
  </verify>
```

两道门的可复用形态（37-01 的 V-07 / V-08 即此形态，路径集改为 `packages native .github`）：

```bash
{ git ls-files -- <交付物路径> > /tmp/x-ls.txt; test $? -eq 0 && test ! -s /tmp/x-ls.txt; }
{ git diff -- packages native .github ':(exclude)**/.claude/**' > /tmp/x.diff; test $? -eq 0 && test ! -s /tmp/x.diff; }
```

约定：

- 结构固定为 `<automated>` + `<fails_when>` 一对；`<fails_when>` 以「Exit 1 when …」逐项枚举失败条件，末尾用方括号记录规划期的验证方式（`[VALIDATED: …]`）。
- 「rc 先捕获再判输出」：先 `git … > 文件; test $? -eq 0`，再 `test ! -s 文件`。重定向形式下，命令出错与输出非空都会让复合条件失败（`:154` 括号里的说明）。
- 零 diff 门带 `':(exclude)**/.claude/**'`，原因是已跟踪的宿主状态文件在基线就是脏的（`:148`「the .claude exclusion is required because tracked agent-runtime state files under packages/*/.claude are dirty at rest」；RESEARCH §Q9 基线事实、陷阱 3 同）。
- 行尾注释 `# [HEAD=0 EXPECT==0 @4f0f532 GUARD MUTATION: …]` 是先例的 verify 尾注（见 Shared Patterns C）。

#### 2.6 acceptance_criteria（`:156-158`）

```markdown
  <acceptance_criteria>
    - `git ls-files -- .planning/phases/30-context7/30-CONTEXT7-AUDIT.md > /tmp/g30-a.txt; test $? -eq 0 && test ! -s /tmp/g30-a.txt` exit 0 — local-only preserved, git rc captured before judging output [HEAD=0 EXPECT==0 @4f0f532 GUARD MUTATION: staging the audit artifact]
    - `git diff -- native packages tools example ':(exclude)**/.claude/**' > /tmp/g30-b.txt; test $? -eq 0 && test ! -s /tmp/g30-b.txt` exit 0 — zero product/protected diff [HEAD=0 EXPECT==0 @4f0f532 GUARD MUTATION: any write outside the audit artifact]
```

约定：每条 = 反引号里的完整命令 + `exit 0` + 破折号说明 + 方括号尾注；未跟踪门与零 diff 门在 `<acceptance_criteria>` 里**重复出现**一次（与 `<verify>` 各自独立可跑）。

#### 2.7 `<threat_model>` 骨架（`:179-196`；`secure-phase` 的输入）

`:179-184`：

```markdown
<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| tracked-tree grep output -> audit ledger | grep results enter the evidence record; fabrication or filtering here corrupts the CTX7SEC-01 conclusion and the public policy downstream |
```

`:188-191`：

```markdown
## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
```

`:195-196`（每个计划都带的保留行）：

```markdown
| T-30-SC | Tampering | npm/pip/cargo installs | high | accept | This plan installs nothing — only in-repo tracked tooling (bash scripts, dart run of tracked tools) is invoked; no package manager runs. |
</threat_model>
```

约定：先「信任边界」两列表，再 STRIDE 六列表；威胁 ID 带阶段号（`T-30-NN`），每个计划保留一行 `-SC`（npm/pip/cargo installs · high · accept）。37-01 的五行（`T-37-01`…`T-37-04`、`T-37-SC`）与信任边界 RESEARCH「安全域」节已给出。

#### 2.8 尾部区块（`:169-173`、`:198-200`、`:204`）

```xml
<verification>
- 30-CONTEXT7-AUDIT.md carries the full evidence chain (header, provenance, IG matrix >= 8 rows, FP table >= 10 rows, 8 positive anchors, positive anchors, cache inventory 9 rows, gate block) and the closure sentence.
- All six IG checks exit 1 re-run verbatim; PATCH-DRIFT OK patches=7 recorded (strict: relay failure halts, no environment-blocked record).
- Zero product diff; both local-only artifacts and all posture/evidence dirs remain untracked.
</verification>
```

```xml
<artifacts_this_phase_produces>
Phase-level artifacts (all plans): SECURITY.md (repo root, committed public per D-01); 30-CONTEXT7-AUDIT.md (local-only); 30-SUPPLY-CHAIN-EVIDENCE.md (local-only); ROADMAP/STATE close-out. This plan produces: 30-CONTEXT7-AUDIT.md (CTX7SEC-01 evidence chain).
</artifacts_this_phase_produces>
```

`<skill_references>` 的第二段（`:204`；第一段 `:203` 是 M1「无匹配 skill」的诚实零引用披露）：

```markdown
AI-integration detector (contribution): phase scope is audit + docs with zero product code and zero new integrations — detected: false per scope inspection (no API surface is added or modified); no matrix fabricated.
```

约定：`<verification>` 最后一条写「零产品 diff + 交付物保持未跟踪」；`<artifacts_this_phase_produces>` 给每个产物标 `(local-only)` 或 `(committed public …)`；`<output>`（`:207-209`）指定 SUMMARY 路径。`<skill_references>` 的 AI 集成披露句在 37-01 里要与预写的 `COVERAGE.md` 声明一致，并以 V-10 复测。

#### 2.9 30-01 → 37-01 对照

| 先例位置 | 先例内容 | 37-01 的对应 |
|----------|----------|--------------|
| `:7-8` `files_modified` | 未跟踪的审计文件 | `.claude/skills/mpv-kit-task-router/SKILL.md`（RESEARCH §Q3(a)） |
| `:10` `requirements` | `[CTX7SEC-01]` | `[ROUT-01, ROUT-02, ROUT-03, ROUT-04, ROUT-05, ROUT-06]`（要求覆盖门，6/6） |
| `:22` truth | `exists LOCAL-ONLY` | RESEARCH §Q3(a) 的同构文本 |
| `:25-28` artifacts | path / provides / contains | 同构；`contains: "## 路由表"`；`path` 必须是文件（RESEARCH §Q3(a) 注） |
| `:29-41` key_links | 三条 | RESEARCH §Q3(a) 的一条（→ `.planning/REQUIREMENTS.md`，pattern `ROUT-0[1-6]`） |
| `:57-64` `<context>` | 含同阶段 PATTERNS.md | 37-RESEARCH / 37-PATTERNS / 37-VALIDATION；本阶段无 CONTEXT.md |
| `:66-72` prohibitions | 5 条 | RESEARCH §Q3(a) 的三条 |
| `:85-93` 任务 + read_first | 「路径 — 节选 + 用途」 | 写作任务：RESEARCH §Q2 / §Q4 / §Q5 / §Q8 与 4 个先例 SKILL.md；验证任务：RESEARCH §Q9 |
| `:152-155` verify | automated + fails_when | 任务 1 = V-00…V-06、V-11；任务 2 = V-07…V-10（RESEARCH §Q9 的 Per-Task Verification Map） |
| `:156-158` acceptance | 命令 + 尾注 | 同构 |
| `:164` `<done>` | 「stays untracked, tree untouched」 | 同句式 |
| `:179-196` threat_model | 边界 + STRIDE + `-SC` 行 | RESEARCH「安全域」表 |
| `:198-209` 尾部 | artifacts / skill_references / output | 同构 |

#### 2.10 先例没有、本阶段必须补的

| 补什么 | 为什么 | 来源 |
|--------|--------|------|
| `<action>` 里明写「本任务不执行 task_commit_protocol 的提交步骤；SUMMARY `commits: 0` 并写明原因；收尾提交只带 `.planning/` 文件」 | 先例只用 prohibition / truth / verify 表达，`<action>` 里没有这句；执行器第 7 步默认「commit if intentional」会把 SKILL.md 提交掉 | RESEARCH §Q3(a) 末段、陷阱 1 |
| 预写 `COVERAGE.md`（见第 3 条） | `api-coverage.verify-pre` 是 verify:pre 的阻塞门，COVERAGE.md 缺失时扫 PLAN 正文 | RESEARCH §Q7(a) |
| Skill 全文只出现在围栏代码块里 | 散文里动词 + 名词同子句即触发门禁 | RESEARCH §Q7(a) R1–R5 |
| 规划后复跑 `check api-coverage.verify-pre 37 --raw`，读到「matrix not required」 | 封存前的最后一道确定性检查 | RESEARCH §Q9 V-10 |

`<!-- planner-discipline-allow: <token> -->` + 说明注释（先例 `:74-81`）是规划纪律检查器对 PLAN 正文里某些 token 的放行写法。37-01 是否需要，取决于规划者实际看到的检查器输出；这里只记其存在。

---

### 3. `.planning/phases/37-rout-gsd-skill/COVERAGE.md`（config · 封存门声明）

**Analog:** `.planning/milestones/v0.1.10-phases/31-flke-playlist/COVERAGE.md` `[TRACKED]`（13 行；`git ls-files -- "*COVERAGE.md"` 共 8 个已跟踪先例，这是最近的一个）。逐字：

`:1-3`：

```markdown
# API Coverage — Phase 31 FLKE playlist 测试竞态根因加固

No external API integration: 本阶段不接入任何外部 API/SDK/服务——唯一的「API」是 packages/mpv_kit 自己的 Dart 类 `Player`；libmpv 是既有的钉住原生依赖（零新增依赖），`gh` 只是读取 CI 证据的本机 CLI。
```

`:7`：

```markdown
- 规划中第一次全量检测：`{"detected":true}`，唯一信号是 `(surface)+api`——31-02 里的措辞「Player API」被当成 `<Service> API`；它指的是第一方的 `Player` 类，属于检测器误报。已把那两处措辞改成「`Player` 方法」。
```

`:12`：

```markdown
本声明保留在案，作为「本阶段无外部接入面」的明确决定；`workflow.api_coverage_gate` 未关闭，封存期的 `check api-coverage.verify-pre` 以本文件通过（规划时实跑：`passed: true`、`none_declared: true`）。
```

约定：H1 标题 → 空行 → **第 0 列的裸段落**声明行 → 检测器实跑记录（首次检出、改措辞、复测结果各一行）→ 收尾一句说明声明保留在案且门禁未关闭。声明行不能在围栏 / 引用块 / HTML 注释里，reason 必填且 ≤ 200 字符，文件内不得再有矩阵行（RESEARCH §Q7(a) 引 `gate-api-coverage-verify-pre.cjs:622-627`、`:786`、`:781-784`）。

37-01 的差异：声明行用 RESEARCH §Q7(a) 已用真验证器核验的英文文本（175 字符，`none_declared: true`），不照抄先例的中文 reason；其余记录行可沿用先例体例。`:7` 是 RESEARCH §Q7(a) R3（不写「大写词 + API」）在本仓库的真实翻车记录。

---

### 4. `.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md`（config · 执行器写）

**Analog:** `.planning/milestones/v0.1.9-phases/30-context7/30-01-SUMMARY.md` `[TRACKED]`。规划者把下面的形态写进 PLAN 的 `<action>` / `<output>` 说明，执行器照写。逐字：

`:25-29`：

```yaml
# Actuals (#2632)
actuals:
  tokens: 8300      # chars/4 over the realized diff (33,227 chars: audit artifact + deferred-items.md)
  tasks: 2
  commits: 0        # MEASURED: git rev-list --count gsd-plan-head-before-30-01..HEAD at SUMMARY write. By design: the plan's ONLY output file (30-CONTEXT7-AUDIT.md) is mandated LOCAL-ONLY by the plan's prohibitions (git ls-files count must stay 0 for the whole phase), so no per-task commit exists. The standard bookkeeping commit (SUMMARY/STATE/ROADMAP/REQUIREMENTS) follows this SUMMARY per commit_docs=true.
```

`:40-44`：

```yaml
key-files:
  created:
    - .planning/phases/30-context7/30-CONTEXT7-AUDIT.md (LOCAL-ONLY — never staged, per plan prohibition)
    - .planning/phases/30-context7/deferred-items.md
  modified: []   # zero product/protected diff: git diff -- native packages tools example ':(exclude)**/.claude/**' -> empty
```

`:49`：

```yaml
  - "Per-task commits intentionally omitted: the plan's sole output (the audit artifact) is forbidden from staging by the plan's own prohibitions; nothing else in the tree was touched"
```

`:52-53`：

```yaml
patterns-established:
  - "Local-only evidence ledger feeding a public policy file via a citable conclusion sentence, never a link (D-01 boundary pattern)"
```

约定：`commits: 0` 后面紧跟 `# MEASURED: … By design: …` 的原因注释；`key-files.created` 给未跟踪文件加 `(LOCAL-ONLY — never staged, per plan prohibition)` 后缀；`modified: []` 带零 diff 命令注释；`key-decisions` 里单独一条「Per-task commits intentionally omitted」。37-01 的改写版见 RESEARCH 代码示例 3。注意 `key-files.created` 会成为 wave:post 代码评审的输入（RESEARCH §Q3(c)、陷阱 10）：SKILL.md 进入评审范围是正常现象。

---

## Shared Patterns

### A. local-only 交付物：先例三件套 + 双门 + 本阶段补的明写句
**Source:** `30-01-PLAN.md:7-8`、`:22`、`:67-68`、`:153`、`:157-158`；`30-01-SUMMARY.md:29`、`:42`、`:49`
**Apply to:** `37-01-PLAN.md` 的 frontmatter、任务体与 verify；`37-01-SUMMARY.md`

1. `files_modified` 照常列出未跟踪路径。
2. `must_haves.truths` 写一条「exists LOCAL-ONLY (git ls-files count == 0 …)」。
3. 任务体 `<prohibition>`：`Never stage <file> (no git add, no git add -f); it stays local-only for the whole phase.`
4. `<verify><automated>` 与 `<acceptance_criteria>` 各放一次未跟踪门 + 零 diff 门。
5. 本阶段新增（RESEARCH §Q3(a)）：`<action>` 明写不执行提交步骤；SUMMARY `commits: 0` 带原因。

### B. 「rc 先捕获再判输出」的门禁写法
**Source:** `30-01-PLAN.md:97`（「a bare negation would read a git error as a pass, so every check captures rc and asserts it equals 1」）、`:114-115`、`:153`、`:157-158`
**Apply to:** 37-01 全部 V-07 / V-08 命令

```bash
{ git ls-files -- <path> > /tmp/f.txt; test $? -eq 0 && test ! -s /tmp/f.txt; }   # 空输出 = 通过；git 出错 = 失败
{ git diff -- <paths> ':(exclude)**/.claude/**' > /tmp/x.diff; test $? -eq 0 && test ! -s /tmp/x.diff; }
```

反例：`! grep …` 或裸 `test -z "$(cmd)"` 会把命令出错读成通过。

### C. verify 命令尾注 `HEAD / EXPECT / GUARD MUTATION`
**Source:** `30-01-PLAN.md:114`、`:121`、`:153`、`:157-158`
**Apply to:** 37-01 的 `<automated>` 行尾与 `<acceptance_criteria>` 每条

```markdown
# [HEAD=<规划期实测值> EXPECT==<期望值> @<HEAD sha> GUARD MUTATION: <哪种改动会让它失败>]
```

约定：`HEAD` 是规划时亲手跑出的值（文件尚不存在时写 `absent`，见 `:118-120`），`EXPECT` 是执行后应有的值，`GUARD MUTATION` 说明这道门防的是什么。先例的期望值记录在 RESEARCH §Q9 的「基线实测」。

### D. 项目 Skill 的加载契约
**Source:** `C:\Users\REDACTED\.zcode\gsd-core\references\project-skills-discovery.md:6-9`；`init.cjs:4342-4374`
**Apply to:** SKILL.md 的 frontmatter / TRIGGER 行；Phase 38 起 PLAN 的 `<read_first>`（RESEARCH §Q2）

```markdown
1. Check `.claude/skills/` and `.agents/skills/` — if neither exists, skip.
2. For each one that exists, run `gsd_run skill-manifest --skills-dir <dir>` (define `gsd_run` first with the launcher in `$HOME/.zcode/gsd-core/references/gsd-run-resolver.md`, in the same bash call). It lists each skill's `name`, `description` and `file_path` (the file is `<dir>/<file_path>`), and no skill body. An empty list means no skills.
3. Read a skill's whole `SKILL.md` only when its `description` fits the task, or it has no `description`.
```

本仓库现状：规范根里只有 `.claude/skills/`（`.zcode/skills`、`.agents/skills`、`.cursor/skills`、`.github/skills`、`.codex/skills` 均不存在，`ls -d` 实测）。所以 agent 能否在正确时机读到新 Skill，取决于 (i) 它在 manifest 里（V-01），(ii) `description` 前 250 字符说清「何时用」，(iii) PLAN 的 `<read_first>` 直接给路径。

### E. 本阶段不要动的已跟踪文件
**Source:** `.claude/CLAUDE.md:412-417` `[TRACKED]`（逐字）：

```markdown
<!-- GSD:skills-start source:skills/ -->

## Project Skills

No project skills found. Add skills to any of: `.claude/skills/`, `.agents/skills/`, `.cursor/skills/`, `.github/skills/`, or `.codex/skills/` with a `SKILL.md` index file.
<!-- GSD:skills-end -->
```

**Apply to:** 规划者与执行者。这个 GSD 托管块目前写着「No project skills found」，与磁盘上的 4 个 skill 不一致——它是工具生成、工具维护的。**不要手改它来登记新 Skill**：它是已跟踪文件，改了就产生 diff，违反 U37-5「只在 `.claude/skills/mpv-kit-task-router/` 下创建文件」；而且用户裁定新 Skill 不入库，本来就不该有已跟踪文件把它登记为项目 skill。同理不要动 `.gitignore`（RESEARCH「范围外」）。

### F. api-coverage 措辞规则
**Source:** RESEARCH §Q7(a) R1–R5（动词 / 名词词表、子句边界、围栏剥离、包形行内代码）；本仓库实证 `31-flke-playlist/COVERAGE.md:7`
**Apply to:** `37-01-PLAN.md` 的全部英文散文、`37-01-SUMMARY.md`

要点（细节在 RESEARCH）：围栏代码块先被剥离，所以 Skill 全文、工具清单、任何含 `MCP` / `API` / `mcp__x__y` 的句子一律进围栏；散文里同一子句（整句中文算一个子句）不得同时出现集成动词与 API 名词；不写「大写词 + API / SDK / REST / GraphQL」；不要指望否定词，只有「动词与名词之间夹 `no`」可靠。ROADMAP 式的 truth 里避开 `also` / `custom` / `second` / `alternative` / `fallback`（assumption-delta 线索，RESEARCH §Q7(b)）。

---

## No Analog Found

文件级类比全部命中；以下是**局部**无仓库内先例、须改用 RESEARCH 的部分：

| 局部 | 所属文件 | 原因 | 替代来源 |
|------|----------|------|----------|
| 中英双语单行 `description`（561 字符） | SKILL.md | 4 个先例的 `description` 都是英文、约 60–70 字符 | RESEARCH §Q2 推荐文本（已用真 manifest 与两个检测器验证） |
| `TRIGGER when:` × 5 | SKILL.md | 4 个先例 `triggers` 均为 `[]`，正文没有这种行 | RESEARCH §Q2 推荐文本（5 行全部被 manifest 解析） |
| 中文 Markdown 管道表正文（路由表 / 示例行） | SKILL.md | 先例无表格，是英文编号步骤列表 | RESEARCH §Q8 大纲与路由表行、§Q4 四个样本行 |
| 停点呈报四段模板 | SKILL.md | 先例的 `### Output Format`（`review-changes:18-20`）只有一句话 | RESEARCH 代码示例 2 |
| 「不执行提交步骤」的明写句 | 37-01-PLAN.md | 先例 30-01 的 `<action>` 没有这句 | RESEARCH §Q3(a) 末段、陷阱 1 |
| 「No external API integration」的英文 reason | COVERAGE.md | 已跟踪先例用中文 reason | RESEARCH §Q7(a)（175 字符，已用 `validateCoverageMatrix()` 核验） |

---

## Metadata

**Analog search scope:**
- 项目内：`.claude/skills/`（4 个 `SKILL.md` 全文）；`.planning/milestones/v0.1.9-phases/30-context7/`（`30-01-PLAN.md` 209 行全文、`30-01-SUMMARY.md:1-60`、`30-PATTERNS.md:1-45`——后者的「Tracked-Source Gate & Local-Only Distinction」体例即本文件开头标注的来源）；`.planning/milestones/v0.1.10-phases/31-flke-playlist/COVERAGE.md` 全文；根 `CLAUDE.md` 全文（45 行）；`.claude/CLAUDE.md`（`grep -n -i skill` + `:404-423`）；`.planning/phases/37-rout-gsd-skill/37-RESEARCH.md` 全文（875 行）。
- GSD 安装：`C:\Users\REDACTED\.claude\gsd-core\bin\lib\init.cjs:4326-4460`（4490 行文件，定点读）；`C:\Users\REDACTED\.zcode\gsd-core\references\project-skills-discovery.md` 全文。
- 规范 skill 根：`.zcode/skills`、`.agents/skills`、`.cursor/skills`、`.github/skills`、`.codex/skills` 均不存在。

**Files scanned:** 12（其中 4 个定点读）。

**只读命令（全部本会话实跑）：** `git ls-files` / `git status --short` / `git check-ignore -v`；`node …/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`（未加 `--write`）；`cmp` 两处 `init.cjs`；`wc -l`、`ls`、`stat`、`file`、`grep -c`、`tail -c … | od -c`；`find ~/.claude ~/.zcode -maxdepth 9 -type d -name debug-issue`（无输出）。

**本映射新增、RESEARCH 未载的事实（均 VERIFIED）：**
- `.claude/CLAUDE.md:412-417` 的已跟踪 GSD 托管块写着「No project skills found」——不要手改（Shared Patterns E）。
- `init.cjs:4425`：`gsd_skills_installed` 取决于是否有 `gsd-` 开头的 skill 名——U37-1 命名的源码级佐证。
- `init.cjs:4421-4424` 的排序规则 → 执行后 manifest 预期 `counts.skills` = 5，新条目排在 `explore-codebase` 与 `refactor-safely` 之间。
- 先例 skill 是 ASCII + CRLF；本宿主 Write 工具产出 UTF-8（无 BOM）+ LF；本宿主 `grep` 的 `$` 锚点对 CRLF 文件照常命中（V-02 对行尾鲁棒）。
- manifest 输出的 `roots` 条目比 RESEARCH §Q2 所列多 `path` 与 `deprecated` 两个字段。
- 8 个已跟踪的 `COVERAGE.md` 先例；`31-flke-playlist/COVERAGE.md:7` 记录了一次真实的 `(surface)+api` 误报。

**未核实：** CRLF 文件下的 `TRIGGER when:` 解析（先例无此行；新文件为 LF，不涉及）。

**阶段目录现状（映射时）：** `.planning/phases/` 下只有 `37-rout-gsd-skill/`，其中已有 `37-RESEARCH.md`、`37-VALIDATION.md`。

**Pattern extraction date:** 2026-12-27
