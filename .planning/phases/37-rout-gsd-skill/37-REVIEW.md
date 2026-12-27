---
phase: 37-rout-gsd-skill
reviewed: 2026-12-27T16:47:28Z
depth: standard
files_reviewed: 1
files_reviewed_list:
  - .claude/skills/mpv-kit-task-router/SKILL.md
findings:
  critical: 0
  warning: 1
  info: 7
  total: 8
  necessity: 1
status: issues_found
---

# Phase 37: Code Review Report

**Reviewed:** 2026-12-27T16:47:28Z
**Depth:** standard
**Files Reviewed:** 1
**Status:** issues_found

## Summary

本次评审对象是项目内 GSD 任务路由 Skill `.claude/skills/mpv-kit-task-router/SKILL.md`（181 行、28,999 字节；按用户裁定 U37-2 保持未跟踪，`git status` 为 `??`，评审在 HEAD `54e9f5a` 上进行）。它不是源代码，而是一份会被 Phase 38 起每个阶段的编排者与子 agent 照着执行的「可执行摘要」，因此本次评审把它的每一条事实陈述都当作可核对的断言来处理：逐字引文与条文比对、每个 `path:line` 锚点回读原文件、工具与 agent 的能力声明回查定义文件和工具 schema。标准深度之外还执行了 quick 模式的全部模式扫描（硬编码密钥、危险函数、调试残留、空 catch、注释掉的代码），全部为零命中；`http://127.0.0.1:7897` 是本机代理地址，不是密钥。

**总体判断：事实层面非常扎实，没有发现 Critical 问题。** 以下各项均独立复核为准确：五段「逐字」引文（`.planning/ROADMAP.md:747`、`:748`、`:749`、`:754`、`:755`）与路线图现行文本逐字一致；ROADMAP 的 20 个被引行与 REQUIREMENTS 的 9 个被引行（`:22`、`:23`、`:174-178`、`:182`、`:183`、`:188`）全部仍指向被引条文；源码锚点 keep-open 机制（`native/mpv/player/playloop.c:163-168`、`:990-1011`，`native/mpv/options/options.c:628-632`、`:1074`，`packages/mpv_kit/lib/src/player/player.dart:129`，`packages/mpv_kit/lib/src/thumbnail/worker_options.dart:41`）与 CI / README 的真实 bundle 写法（`.github/workflows/flutter-plugin.yml:81-104`、`.github/workflows/native-verify.yml:472-478`、`README.md:89-101`）逐行对得上；golden 性质的两条锚点、研究文档的四条锚点（`.planning/research/SUMMARY.md:10`、`:153`，`.planning/research/ADVISORY-patch-ladder.md:5`、`:35`）与 `34-08-SUMMARY.md:130` 全部命中；执行者矩阵的「定义文件层」声明（两处各 36 个定义、`tools:` 均在第 4 行、`.zcode` 下另有 29 个 `.compact.md`、各 11 个列出 Context7 等 MCP、没有任何一个列出 code-review-graph / Mimosa / REA）经 grep 实测完全成立（含 YAML 列表写法的 `gsd-security-auditor` / `gsd-nyquist-auditor`，其列表项亦无 MCP）；图谱工具的标识（`get_impact_radius_tool` 的 `changed_files` / `max_depth` / `detail_level=compact`、`build_or_update_graph_tool` 默认增量、`not_ready` / `stale_graph`、输出字段 `unmatched_files` / `unresolved_call_sites`）与已安装的 `code_review_graph` 包的 schema 一致；4 个先例 skill 确为每步一个 MCP 调用；`D:\PotPlayer\License.txt:513` 的原文确含禁止逆向条款（Skill 标 CLAIMED 是保守但准确的）；V-13 逐字一致门由本次评审独立重跑通过（无 BOM、无 CR、单个结尾换行）。

**发现集中在路由逻辑与自洽性，共 1 条 Warning、7 条 Info。** 核心问题是 WR-01：路由表把「调试」与重构 / 评审 / 探索并列为一行且只挂 ROUT-06 规则，没有挂门 2——而条文（`ROADMAP.md:748`）把门 2 的适用范围写成「每个社区问题**或缺陷**」，Skill 自己的「用法」第 3 条也要求每个任务过两道门。Phase 39 起内部发现的缺陷若照此行写「路由」记录，就会漏掉「先探针、命中才修」。其余为标签与引用精度问题（`wave:post` 与本项目实际运行点不符、Mimosa 两种机制未区分、`gsd_run` 启动器未说明、`read_first` 范围前后不一、一条无来源的断言配方、两处引用卫生）。

**修复路径说明：** SKILL.md 被要求与 `.planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 的 `skill_text` 围栏块（PLAN 第 115-297 行）逐字节一致，因此下列每条修复都应落在 PLAN 的 `skill_text` 上（换算：PLAN 行号 = SKILL 行号 + 115），再重跑 V-13，而不是直接改 SKILL.md。本次评审未修改任何源文件或 Skill 文件。

流程备注：编排器未提供 `<structural_findings>` 与 `<external_reviewer_evidence>` 块，故本报告无 Structural 一节；按 `agent-skills-bootstrap.md` 自查 `gsd-code-reviewer` 的 `agent_skills` 返回为空；`necessity-review.md` 已读取，必要性按其中规则评估（1 条 Info 级）。

## Narrative Findings (AI reviewer)

### Warnings

### WR-01: 路由表「调试」行未挂门 2，与条文「每个社区问题或缺陷」及本 Skill「用法」第 3 条自相矛盾

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:35`（对照 `:20`、`:27`、`:31`、`:77`；PLAN 对应行 `37-01-PLAN.md:150`）

**Issue:** 门 2 的条文（`.planning/ROADMAP.md:748`、`.planning/REQUIREMENTS.md:175` ROUT-03）把适用范围写成「每个社区问题**或缺陷**先写可在真实 bundle 上运行的复现探针，命中才修」，即内部发现的缺陷与社区缺陷同样受门 2 约束。但路由表里唯一带「门 2」的缺陷类行是第 31 行「社区 / 上游缺陷的复现探针」；非社区来源的缺陷只能落到第 35 行「重构 / 重命名、代码评审、调试、代码库探索」，而该行「门 / 可能停点」列只写了「ROUT-06 规则」。按第 27 行的列定义（「进入任务前先过的门」），这张表等于声明：调试任务进入前不需要过门 2。这与第 20 行「先过两道门……全部过了才动手」直接矛盾。先例 skill `debug-issue`（`.claude/skills/debug-issue/SKILL.md:9-15`）的五个步骤全是图谱导航、没有「先复现」一步，所以子 agent 回退到读源码时也没有别处兜底。实际后果：Phase 39 起某个内部缺陷的 PLAN「路由」记录若照此行抄写，执行器会在没有真实 bundle 复现探针的情况下直接进入修复——这正是 ROUT-03 要防的事。与之互为镜像的是第 32 行把「门 2」挂到了所有 `packages/` 改动上（见 IN-03），两处合起来使门 2 的分配相对其定义是颠倒的。

**Fix:** 把第 35 行的「门 / 可能停点」单元格改为同时列出缺陷路径上的门，例如：

```markdown
| 重构 / 重命名、代码评审、调试、代码库探索 | 先例 skill `refactor-safely` / `review-changes` / `debug-issue` / `explore-codebase`（仅编排者可用） | gsd-code-reviewer（execute:post）；gsd-debugger | code-review-graph MCP；`git grep` / Read | 编排者跑包装 skill；子 agent 回退到读源码 | 图谱结果 + 源码复核（图谱与源码不一致时源码为准） | **调试缺陷 → 门 2（先探针、命中才修）**；重构触碰保护面 → 门 1 (c)；ROUT-06 规则 |
```

或在路由表中新增一行「内部缺陷调试」并显式写「门 2、门 1」。两种写法都需同步调整 IN-01 的 `wave:post` 标注。

### Info

### IN-01: `gsd-code-reviewer（wave:post）` 与本项目实际运行点不符

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:35`（PLAN 对应行 `37-01-PLAN.md:150`）

**Issue:** 代码评审 agent 的挂载点由 `workflow.code_review_point` 决定，schema 默认值是 `execute:post`（`C:\Users\REDACTED\.zcode\gsd-core\bin\lib\capability-registry.cjs:1051-1058`；`references/loop-hook-dispatch.md:38`），只有显式配置为 `execute:wave:post` 时才按 wave 评审。`.planning/config.json` 的 `workflow` 块没有设置该键，所以在本项目里 `gsd-code-reviewer` 每个阶段运行一次（`execute:post`），不是 `wave:post`。这条括注在「证据标注与待钉死清单」里也没有对应标签，属于一份要求「每条事实带标签」的文件里的无标签事实。

**Fix:** 改为 `gsd-code-reviewer（execute:post）`，或写成 `gsd-code-reviewer（默认 execute:post；仅当 workflow.code_review_point=execute:wave:post 时按 wave）`。

### IN-02: Mimosa「仅在用户明确要求时运行」与示例行的「Mimosa（提交钩子）」未区分两种机制

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:37`、`:101`（对照 `:146`；PLAN 对应行 `:152`、`:216`、`:261`）

**Issue:** 「仅在用户明确要求深度安全审计时运行」对插件 skill `mimosa-security-scan` 成立（`C:\Users\REDACTED\.zcode\cli\plugins\cache\zcode-plugins-official\mimosa\1.0.4\payload\skills\mimosa-security-scan\SKILL.md:8`），但 Skill 同一行引用的 `scanner_enobufs` 结论不完整来自**自动的**预提交扫描（`.planning/ROADMAP.md:808`「Mimosa 预提交扫描结论可能不完整」；`:846` Mimosa 钩子在 `native/mpv/` 下生成 `.mimosa/`），示例行 1（`:146`）自己也写着「Mimosa（提交钩子）」。Skill 从未说明钩子会在未经要求的情况下自动运行，读者可能得出「既然从不主动要求 Mimosa，结论不完整的告警就与我无关」的错误结论。安全规则本身（「不完整不得宣称项目安全」）在三处都在，故为精度问题而非安全缺口。

**Fix:** 在 Mimosa 行补一句区分，例如：「本机 Mimosa 钩子（PreToolUse / 预提交）会自动运行、不经用户要求，其结论同样适用『不完整不得宣称项目安全』；只有主动的深度扫描才需用户明确要求。」

### IN-03: Phantom requirement — 门 2 被标到非缺陷任务上

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:146`（示例行 1「门 2 ✓（先 `--output=none` 预检再落盘 = 先验证再改）」）与 `:32`（PLAN 对应行 `:261`、`:147`）

**Category:** necessity

**Issue:** 门 2 在条文里只为「社区问题或缺陷」定义（`.planning/ROADMAP.md:748`）。SUBI-01（`.planning/REQUIREMENTS.md:182`）是纯格式化提交、不涉及任何缺陷；Phase 39 起的功能开发同样没有待修缺陷。示例行 1 用「预检 = 先验证再改」的类比给格式化任务打上「门 2 ✓」，第 32 行则把门 2 挂到全部 `packages/` 改动上，这是对门 2 定义的外推。它本身无害（多验证不是坏事），但会稀释门的含义，并让审计者要么误以为缺了一份探针、要么把格式预检当成门 2 合规的先例。本条基于判断而非仓库可证的「不可能状态」，故定 Info。

**Fix:** 对非缺陷任务改写为「门 2 不适用（无缺陷）；先 `--output=none` 预检属于验证纪律」，保留预检、去掉虚假的门标记；或者在门 2 一节开头明说「本 Skill 把门 2 外推到所有改动：无缺陷时以『先验证再改』的通用形式适用」，把外推变成显式规则。

### IN-04: `read_first` 适用范围前后不一

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:18`（对照 `:133`；PLAN 对应行 `:133`、`:248`）

**Issue:** 第 18 行写「Phase 38 起每个 PLAN 的 `read_first` 第一项固定为本文件路径」（无条件）；第 133 行写「改产品代码 / 测试、或需做处置选择的任务，`read_first` 第一项固定为本文件路径」（有条件）。两处粒度不同（PLAN 级与任务级）但用词相同，规划者无法判断纯文档任务是否也要把它列为 `read_first` 第一项。

**Fix:** 统一表述，例如第 18 行改为「Phase 38 起每个 PLAN 的第一个任务的 `read_first` 第一项固定为本文件路径；此外凡改产品代码 / 测试或需做处置选择的任务，各自 `read_first` 的第一项同样固定为本文件路径（见 ROUT-06 落地写法第 2 条）」。

### IN-05: `gsd_run skill-manifest` 未带「同一条 Bash 命令里先定义启动器」的说明

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:39`（PLAN 对应行 `:154`）

**Issue:** `gsd_run` 不是可执行文件，而是由启动器脚本在当前 shell 定义的函数；Shell 状态不跨调用保留，且并非每个 agent 文件都预定义它（`C:\Users\REDACTED\.zcode\gsd-core\references\agent-skills-bootstrap.md:39-40`「Not every agent file defines `gsd_run`, so supply it as above」；本次评审会话里它同样未预定义，需要粘贴启动器）。Skill 对 `export` 严格执行了「同一条 Bash 命令」纪律（`:102`、`:115`），却把 `gsd_run skill-manifest` 直接列为规划链路 agent 的工具，子 agent 照抄会得到 command not found。

**Fix:** 在工具单元格补注：「`gsd_run` 须在同一条 Bash 命令里先粘贴 `gsd-run-resolver.md` 的启动器再调用；子 agent 不得假定它已定义。」

### IN-06: 未标注来源的断言配方 `pause == false && core-idle == false`

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:116`（PLAN 对应行 `:231`）

**Issue:** Skill 自己的规则（`:22`、`:171`）要求每条结论带 VERIFIED / CLAIMED / UNVERIFIED 标签加 `file:line`。测试卫生规则 2 里「测量窗口内断言 `pause == false && core-idle == false`」既无标签也无来源：ROADMAP / REQUIREMENTS / `.planning/research/*.md` 中 grep 不到 `core-idle`，仓库里只有既有测试用到它（`packages/mpv_kit/test/mpv_test.dart:574-576`）。其语义本身是对的（mpv 手册 `native/mpv/DOCS/man/input.rst:2625-2632`：`core-idle` 仅在确有视频在播时为 false），所以这是标注缺口，不是错误指令。

**Fix:** 在该句后补来源与标签：「（属性语义见 `native/mpv/DOCS/man/input.rst:2625-2632`【VERIFIED · 源码】；该测量窗口配方本身【CLAIMED · 未实测】，随 keep-open 规避一并钉死）」。

### IN-07: 两处引用卫生问题

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:99`、`:120`（PLAN 对应行 `:214`、`:235`）

**Issue:** (a) 第 99 行「REQUIREMENTS 裁定 ⑧【条文行号 VERIFIED】」声称行号已核实却没给行号（实际在 `.planning/REQUIREMENTS.md:164`），与第 171 行「VERIFIED 必须带 file:line」相悖。(b) 第 120 行「同源约束」引用 `.planning/REQUIREMENTS.md:22`、`:23`，这两行位于标题「**v0.1.10 里程碑约束（历史）：**」之下（`REQUIREMENTS.md:18`），即被当作 v0.1.11 现行约束引用的是上一里程碑的历史块；v0.1.11 的现行出处是 `.planning/ROADMAP.md:754`、`:756`，而这两行 Skill 在上文已经逐字引用过。

**Fix:** 第 99 行改为「REQUIREMENTS.md:164（裁定 ⑧）」；第 120 行改为引用「ROADMAP.md:754、:756（REQUIREMENTS.md:22-23 为 v0.1.10 历史同文）」。

---

_Reviewed: 2026-12-27T16:47:28Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
