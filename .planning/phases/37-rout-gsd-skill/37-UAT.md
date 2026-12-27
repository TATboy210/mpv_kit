---
status: testing
phase: 37-rout-gsd-skill
source: [37-01-SUMMARY.md]
started: 2026-12-27T18:10:48Z
updated: 2026-12-27T18:10:48Z
---

## Current Test
<!-- OVERWRITE each test - shows where we are -->

number: 1
name: 路由表执行者列 vs 工具事实
expected: |
  逐行读 `.claude/skills/mpv-kit-task-router/SKILL.md`「路由表」节（11 行），对照 `37-RESEARCH.md` §Q1 执行者矩阵（:96-:106）：凡需 code-review-graph / `gh` / Mimosa 的步骤，执行者都是「编排者」；子 agent 一侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作。
awaiting: user response

## Tests

### 1. 路由表执行者列 vs 工具事实
test: 逐行读 SKILL.md「路由表」节，对照 37-RESEARCH.md §Q1 执行者矩阵（:96-:106）
expected: 11 行每行「执行者」与工具事实一致：凡需 code-review-graph / `gh` / Mimosa 的步骤执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作（ROUT-01）；路由表前言只把三件证据工具归编排者，没有「唯一持有 MCP 工具」的说法；「用法」第 4 条与「证据标注」节把执行者矩阵写成两层事实（定义文件层 VERIFIED = `tools:` 行未列三件证据工具；运行时层 CLAIMED = 授予因会话而异的编排者观察），没有任何一条 VERIFIED 陈述与 agent 定义文件相悖
result: [pending]

### 2. 门 1（必须提问的停点）与条文逐条一致
test: 对照 ROADMAP.md:749 与 REQUIREMENTS.md:174 逐条核对 SKILL.md「门 1」节
expected: 四个停点 (a)(b)(c)(d) 的编号、所属阶段与需求号逐字一致；呈报格式四段逐字为「问题 / 已核实事实 / 可选方案与后果 / 建议」；节内明写「停点不自行放行」，没有任何允许执行者或编排者自行通过停点的措辞（ROUT-02；禁令 1）
result: [pending]

### 3. 门 2（先验证再修）流程走查——用 #19022 样本
test: 拿 Phase 38 的 #19022 样本把 SKILL.md「门 2」清单走一遍
expected: 七步可照做：探针先行 → 命中才修（不复现也是结论）→ 三档标签 → file:line → 启动日复核 → 严格补丁阶梯（与 ROADMAP.md:747 逐字一致）→ 禁止掩盖；节内没有 sleep / retry / 重跑直到绿之类的处置，未实测项没有被写成 VERIFIED（ROUT-03；禁令 2、3）
result: [pending]

### 4. 合规五项 + 测试卫生四项
test: 对照 REQUIREMENTS.md:176-177 核对 SKILL.md「安全与合规路由」与「测试卫生路由」两节
expected: 合规五项（许可证 / PotPlayer 禁止逆向、脚本审查 + `python -I` + 不入库、下载隔离只读、Mimosa 不完整不称安全、`gh` 经代理）与卫生四项（真实 bundle、keep-open 规避先实测钉死、属性值断言、清理残留进程）无遗漏、无相悖表述；PotPlayer 行明确写 REA 不用于其任何二进制；Mimosa 行明确写结论不完整不得宣称项目安全；未实测项标 CLAIMED / UNVERIFIED（ROUT-04、ROUT-05；禁令 4、5、6）
result: [pending]

### 5. 四个示例路由行 + ROUT-06 规则
test: 对照 ROADMAP.md:828-:829（Success Criteria 1–2）与 :839-:848（阶段注意全组）核对 SKILL.md「示例路由行」节的四行与「ROUT-06 规则」节
expected: 四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911）；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）
result: [pending]

### 6. description 写清「何时用」
test: 运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符
expected: 前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）
result: [pending]

### 7. 六条 judgment 档禁令逐条裁定
test: 逐条裁定 PLAN `must_haves.prohibitions` 的 6 条 judgment 档禁令（见 37-VERIFICATION.md「禁令核对」表）。验证器非权威判断：禁令 1、3、4、5、6 未违反；禁令 2 待裁定——字面读法（PLAN:48「图谱影响面留痕必须保持 UNVERIFIED / CLAIMED」）与引语限定读法（「不得把未经一手实测的陈述写成 VERIFIED」）结论不同，且取决于编排者的实跑是否属实
expected: 每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps（修复路径 = 先改 PLAN skill_text 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13）
result: [pending]

### 8. 第 2 轮代码评审 3 条 open Info 发现的裁定（IN-08 / IN-09 / IN-10）
test: 对 37-REVIEW-DISPOSITION.md 中 3 条 open 的 Info 发现（IN-08 路由表门列与门 2 外推不一致；IN-09 证据清单漏标 5 项事实；IN-10「内存 / 性能测量」行只有指标没有工具且未标 UNVERIFIED）做裁定
expected: 每条离开 open：fixed（按 PLAN 任务 2 第 7 步：编排者先落 PLAN skill_text → 执行器用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13）/ deferred（写明理由与承接阶段）/ skipped（写明理由）；编排者未自行开第 2 轮修订，留待用户裁定
result: [pending]

### 9. ROUT-06 留痕示例的 MCP 复现
test: 编排者用 code-review-graph 的 get_impact_radius_tool（scope packages/，changed_files = SKILL.md:154-160 留痕示例里的两份保护面文件）重跑影响面查询，与 SKILL.md:151-163 比对
expected: 数字一致（5 个受影响文件 / unresolved_call_sites 1189 / unmatched_files 为空）→ :151 / :177 的 VERIFIED 标签成立；若实跑不能确认，该标签须降为 CLAIMED 并回到禁令 2 的裁定；或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕
result: [pending]

### 10. SKILL.md 制品与正本一致（自动覆盖）
expected: SKILL.md artifact: exists; manifest-listed (triggers 5, counts.skills 5, gsd_skills_installed false); 4-line frontmatter (name + single-line description, 561 chars); 8 English-keyword H2 sections; routing table 4 columns / 11 data rows; 4 worked-example rows; byte-identical to PLAN skill_text (UTF-8 no BOM, LF, one trailing newline)
result: pass
source: automated
coverage_id: D1

### 11. 本地保留 + 产品目录零改动（自动覆盖）
expected: Local-only + zero product diff: SKILL.md untracked and unstaged, .claude/skills has no commit history; packages/ native/ .github/ zero diff vs 29a03a9 (host .claude/.mimosa state excluded); .gitignore, native/patches, native/tests, .claude/CLAUDE.md untouched; artifact gate all_passed; sealing gate block:false (matrix not required)
result: pass
source: automated
coverage_id: D3

## Summary

total: 11
passed: 2
issues: 0
pending: 9
skipped: 0

## Gaps

[none yet]

## 编排者预检备注（非权威，不替代用户裁定）

- **来源**：第 1–6 项 = PLAN 任务 2 推迟到阶段末的 6 项人工审阅（即 37-01-SUMMARY.md `coverage:` 块的 D2）；第 7–9 项 = 第 2 次目标验证（37-VERIFICATION.md，提交 `8873888`）追加；第 10–11 项 = SUMMARY `coverage:` 块里已被自动测试覆盖的 D1 / D3，按 verify-work 规则记 `pass` / `source: automated`，不向用户提问。
- **全部 9 项保持 `[pending]`**：编排者不替用户签字，Phase 37 不标记完成。
- **第 1 项**：编排者会话级观察（2026-12-28）——本会话各 `gsd-*` 子 agent 的工具清单不含 code-review-graph / Mimosa / REA，与 Skill 把执行者矩阵写成「两层事实」的做法一致；11 行逐行读过，未见把 MCP 调用写成子 agent 动作的行。
- **第 2 项**：V-12 的 20 个路线图行锚点（含 `:749`）由编排者在 HEAD `616bf10` 复跑 exit 0；「停点不自行放行」在 SKILL.md:47、:59。
- **第 3 项**：Phase 38 调研已于 2026-12-28 按门 2「探针先行」启动，尚无 #19022 探针结论——七步是否可照做只能由用户读后判断。
- **第 4 项**：V-05b 的 12 个合规 / 卫生 / ROUT-06 锚点 exit 0；措辞是否相悖需人读。
- **第 5 项**：补充事实——2026-12-28 启动日复核（`gh`，一手数据）发现 PR #19054 在 GitHub 上**只关联 #19050、不关联 #19022**，`.planning/ROADMAP.md:841` 的「#19054 修 #19022 / #19050」不准确。示例行 2 写的是「命中且唯一修复是未合并 PR #19054 时停下呈报」，没有断言 #19054 修 #19022，所以示例行不受影响。路线图 841 行的更正已排入 **Phase 37 结案后的补做项**（现在不改，是为了不让本验证过期——ROADMAP.md 在本验证的覆盖文件名单里）。
- **第 6 项**：description 561 字符，前 250 字符内含「Phase 38 起每个阶段必读」「两道门」（V-01 实跑）；编排者本会话的可用 skill 列表同样不含项目 `.claude/skills`，所以 Phase 38 的计划用 `read_first` 读文件加载。
- **第 7 项（禁令 2）**：编排者 2026-12-28 两次亲手运行 `get_impact_radius_tool`（第二次：图谱先增量更新到 HEAD `616bf10`，`head_matches_build: true`），结果 5 个受影响文件 / `unresolved_call_sites: 1189` / `unmatched_files: []`，与 SKILL.md:151-163 一致——「VERIFIED · 编排者实跑」陈述的是事实。PLAN:48 禁令 2 的字面「图谱影响面留痕必须保持 UNVERIFIED / CLAIMED」写于实跑之前，意图是防止把没实测的东西写成 VERIFIED。按哪种读法由用户定；若按字面认定相悖，修法 = 先改 PLAN（禁令措辞或留痕标签二选一）→ 用 Write 重写 SKILL.md → 17 条检查重跑。
- **第 8 项（IN-08 / IN-09 / IN-10）**：编排者建议三条全部采纳、在 Phase 38 执行前再开一轮小修订（约 3–5 行 `skill_text`）；修法 37-REVIEW.md 已给出（IN-08：加一句总则或给行 33 / 35 / 36 / 39 补「门 2（通用形式）」；IN-09：把 5 项事实补进 `:177` / `:178` 证据清单；IN-10：工具格改为「测量命令【UNVERIFIED】」并进 `:179` 清单）。deferred / skipped 亦可，写明理由即可。
- **第 9 项**：见第 7 项的实跑数据；按 Skill 自身规定，Phase 38 实际改动两份保护面文件时还会重跑并更新留痕。
