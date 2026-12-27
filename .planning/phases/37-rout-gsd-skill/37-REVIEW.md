---
phase: 37-rout-gsd-skill
reviewed: 2026-12-27T17:46:27Z
depth: standard
files_reviewed: 1
files_reviewed_list:
  - .claude/skills/mpv-kit-task-router/SKILL.md
findings:
  critical: 0
  warning: 0
  info: 3
  total: 3
  necessity: 0
status: issues_found
---

# Phase 37: Code Review Report（第 2 轮，修订轮次 1 之后）

**Reviewed:** 2026-12-27T17:46:27Z
**Depth:** standard
**Files Reviewed:** 1
**Status:** issues_found

## Summary

本次是第 2 轮评审（修订轮次 1 之后）。对象仍只有一个文件：项目内 GSD 任务路由 Skill `.claude/skills/mpv-kit-task-router/SKILL.md`（181 行、31,932 字节、sha256 `ad67bcd655daff2b876768f97d2d01942bf99ae3b26f306623dad710ef4dcf7c`，按用户裁定 U37-2 保持未跟踪，未跟踪状态不计为发现项），在 HEAD `2a8aba3` 上评审。评审开始前独立重跑了 V-13：`37-01-PLAN.md` 第 116-296 行（四反引号围栏内）与 SKILL.md 逐字节一致（无 BOM、无 CR、单个结尾换行），所以本报告对 SKILL.md 行号的结论同样对应正本（PLAN 行号 = SKILL 行号 + 115）。

修订范围核对：`git diff -U0 2262e2d c2dfa1d` 在围栏内恰好改了 13 行（SKILL 第 12、18、35、37、39、79、99、101、116、120、133、146、177 行），行数不变，与编排器陈述一致；围栏外的改动（PLAN 第 113、332、378-380、390、416 行：V-12b 锚点 13 → 15、`wave:post` → `execute:post`）只作为上下文查看，PLAN 不在本次评审范围内。

方法：标准深度（全文逐行 + 每个被引来源回读）之外，照常执行 quick 模式全部模式扫描（硬编码密钥、危险函数、调试残留、空 catch、注释掉的代码）——全部零命中，唯一网络端点是本机代理 `http://127.0.0.1:7897`；六个 Markdown 表格逐行列数一致；frontmatter 可被 GSD 解析器读出（`gsd_run skill-manifest --skills-dir .claude/skills` 实跑，名称 / 描述 / 5 条触发行均被识别）。事实核对全部回读原文：五段「逐字」引文用脚本与路线图现行文本逐字比对（`:747` 为逐字前缀、其后确为 PATCH-DRIFT 一句）全部一致；Skill 引用的 20 个 ROADMAP 行与 REQUIREMENTS 的 `:18`、`:22`、`:23`、`:164`、`:182`、`:183`、`:188` 逐一命中被引条文；源码锚点（keep-open 机制 `native/mpv/player/playloop.c:163-168`、`:990-1011`，`native/mpv/options/options.c:628-632`、`:1074`，`packages/mpv_kit/lib/src/player/player.dart:129`，`packages/mpv_kit/lib/src/thumbnail/worker_options.dart:41`）、CI / README 写法、golden 性质、研究文档锚点、`34-08-SUMMARY.md:130`、根 `CLAUDE.md:24` 全部对得上；修订新增的 GSD 运行时引用逐一读到（`capability-registry.cjs:1051-1058` 默认 `execute:post`；`.planning/config.json` 在 HEAD 与工作区都未设 `code_review_point`；`agent-skills-bootstrap.md:39-40`；`phase-prompt.md:73` / `:86` 均在任务块内；`hooks/hooks.json:4-37` 为 PreToolUse 数组）；Mimosa 插件 README 明写 Bash Git 门在 `git commit/push` 前跑深度审计且钩子自动运行、密封深扫仅限用户明确要求；执行者矩阵的「定义文件层」数字（两处各 36 个完整定义、`.zcode` 下 29 个 compact 变体、各 11 个列有 Context7 等 MCP、无一列出 code-review-graph / Mimosa / REA）重新 grep 成立；四个先例 skill 各引用 5-10 个不同的 `*_tool`；`D:\PotPlayer\License.txt:513` 以纯文本读到，确含禁止逆向 / 反编译条款（只读了该文本文件的五行，未运行 `D:\PotPlayer\` 下任何二进制）。

**结论：第 1 轮 8 条发现全部解决；无 Critical、无 Warning；新增 3 条 Info。** 13 行修订本身没有引入事实错误或新的矛盾。IN-08 是修订的「传导残留」——门 2 的外推在行 79 与示例行 146 写明了，却没有传导到路由表的「门」列（行 33 / 35 / 36 / 39），同一任务类型在路由表与示例里的门标记不一致。IN-09 与 IN-10 是对未改动文本的补充发现：前者是证据清单（行 177-179）仍漏标若干事实（与第 1 轮 IN-01、IN-06 同类，所涉事实本次逐一核对均属实），后者是「内存 / 性能测量」行的工具列只有指标没有工具、且未标 UNVERIFIED。

流程备注：编排器未提供 `<structural_findings>` 与 `<external_reviewer_evidence>` 块；按 `agent-skills-bootstrap.md` 自查 `gsd-code-reviewer` 的 `agent_skills` 返回为空；`necessity-review.md` 已读取，本轮没有必要性发现（第 1 轮的 IN-03 已以「显式规则」的方式消解，necessity = 0）。`37-REVIEW-FIX.md` 的 8 条「已修复」陈述均按现文件文本核实，全部成立；该文档自述「V-12b 扩展后的变异实测未重做」，PLAN 对应的 VALIDATED 行也如实注明——这是 PLAN 侧事项、不在本次范围，仅记录。本次评审未修改任何源文件或 Skill 文件。

**修复路径：** 与第 1 轮相同，改动落在 `37-01-PLAN.md` 的 `skill_text`（PLAN 行号 = SKILL 行号 + 115），再重跑 V-13，而不是直接改 SKILL.md。

**本报告不是「项目安全」的结论：** Mimosa 的结论不完整（`scanner_enobufs`），不宣称项目安全。

## Round-1 Findings Re-check

第 1 轮报告见 `git show 62374f2:.planning/phases/37-rout-gsd-skill/37-REVIEW.md`。每条按现文件文本（事实类发现另按被引来源）判定。

- WR-01 — resolved — 行 35「门 / 可能停点」列已写「调试缺陷 → 门 2（先探针、命中才修——条文写的是「每个社区问题或缺陷」，ROADMAP.md:748）」；`.planning/ROADMAP.md:748` 现行文本含该逐字片段（本次回读）；与行 79 的显式外推相容。路由表其余行的门列一致性另记 IN-08。
- IN-01 — resolved — 行 35 改为「`gsd-code-reviewer（execute:post，出处见「证据标注与待钉死清单」）`」；行 177 新增出处 `C:\Users\REDACTED\.zcode\gsd-core\bin\lib\capability-registry.cjs:1051-1058`（默认 `execute:post`，本次读到）；`.planning/config.json` 在 HEAD 与工作区都没有 `code_review_point` 键（只有 `code_review` / `code_review_depth` / `code_review_command`）；全文 `wave:post` 零命中。
- IN-02 — resolved — 行 37 与行 101 都区分了「自动运行、不经用户要求的插件钩子（PreToolUse 写文件扫描 + Bash Git 门禁 / 提交前扫描）」与「仅用户明确要求时的主动深度扫描」，并写明两种机制结论不完整时都不得宣称项目安全；行 177 新增 `hooks/hooks.json:4-37`。本次核对：该区间是 PreToolUse 数组（写文件扫描 + Bash Git 门禁），插件 README 明写 `git commit/push` 前跑深度项目审计、钩子自动运行、密封深扫仅限用户明确要求。措辞备注（不构成发现项）：行 27 仍写编排者是「唯一运行……Mimosa……的一方」，指的是主动取证，与钩子自动运行不矛盾，只是措辞未同步。
- IN-03 — resolved — 采用第 1 轮给出的备选修法「把外推写成显式规则」：行 79 导语新增「适用范围的显式外推……这一句是本 Skill 的纪律，不是条文原文」；行 146 改为「门 2 ✓（本任务没有待修缺陷，取门 2 的通用形式……）」。外推规则未传导到路由表门列的残留另记 IN-08。
- IN-04 — resolved — 行 18 改为「每个 PLAN 的**第一个任务**的 `read_first` 第一项……此外凡改产品代码 / 测试或需做处置选择的任务，各自 `read_first` 的第一项同样固定为本文件路径」，并注明 `read_first` 只存在于任务块；行 133 同步标明「任务级」并回指「用法」第 1 条，两处口径一致。本次核对：`phase-prompt.md:73`、`:86` 均在 `<task>` 块内，`task-content-resolution.cjs:311` 从任务体读取 `read_first`，GSD 对首项顺序无约束，规则可落地。
- IN-05 — resolved — 行 39 工具单元格写明 `gsd_run` 是当前 shell 里定义的函数、须在**同一条 Bash 命令**里先粘贴 `gsd-run-resolver.md` 的启动器再调用；行 177 新增 `agent-skills-bootstrap.md:39-40`。本次核对：`gsd-run-resolver.md:7` 定义 `gsd_run() { node "$GSD_TOOLS" "$@"; }`；`skill-manifest` 是真实子命令（`gsd-tools.cjs:5450`），本次评审在同一 Bash 命令里带启动器实跑成功。
- IN-06 — resolved — 行 116 为配方补了两档标注：属性语义【VERIFIED · `native/mpv/DOCS/man/input.rst:2625-2632`】、配方本身【CLAIMED · 未实测，随 keep-open 规避一并钉死】；行 177 同步。本次核对：`input.rst:2625-2632` 正是 `core-idle` 词条（「only no/false if there's actually video playing」），实现为 `!mpctx->playback_active`（`native/mpv/player/command.c:1489-1494`），与转述一致。
- IN-07 — resolved — (a) 行 99 改为「`.planning/REQUIREMENTS.md:164`（裁定 ⑧）【VERIFIED · 条文行号】」，行 164 确为裁定 ⑧ 且含 `python -I`；(b) 行 120 改为现行出处 `.planning/ROADMAP.md:754`、`:756`，并注明 `REQUIREMENTS.md:22`、`:23` 是 v0.1.10 里程碑同文历史条款（标题在 `:18`），三处行号本次逐一命中。

## Info

### IN-08: 路由表「门」列与门 2 的显式外推不一致（行 33 / 35 / 36 / 39 对比行 79、146、149）

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:33`、`:35`、`:36`、`:39`（对照 `:20`、`:27`、`:79`、`:146`、`:149`；PLAN 对应行 = SKILL 行号 + 115）

**Issue:** 修订轮次 1 用「写明外推」解决了第 1 轮 IN-03：行 79 现在明说「本 Skill 把它外推到一切改动」，示例行 146 也改标「门 2 ✓（……通用形式）」。但外推的后果没有传导到路由表。按行 27 的列定义，「门 / 可能停点」=「进入任务前先过的门」；而会产生改动的四行里——行 33「保护面改动」只写「门 1；(c)」，行 35 只给「调试缺陷」挂门 2（同一行里的重构 / 重命名没有），行 36「第三方二进制 / 脚本 / 外部下载」只写「安全与合规；门 1」，行 39「文档 / 计划 / Skill / 路线图」只写「门 1；ROUT-06 规则」。对照之下，行 32「`packages/` 内产品代码改动」写了「门 2、门 1」，而示例行 1（行 146，SUBI-01，正是行 33 这一任务类型）与示例行 4（行 149，对应行 36）都打了「门 2 ✓」。同一任务类型在路由表与示例里的门标记不一致；照行 33 / 39 抄写「路由」记录就会漏掉门 2，与行 20「两道门……全部过了才动手」及行 79 的「一切改动」相悖。IN-03 本身按第 1 轮给出的备选修法已解决，本条是外推规则未被全局应用的残留，修订引入。

**Fix:** 二选一，落在正本（PLAN 行 = SKILL 行 + 115）后重跑 V-13：
(a) 在行 27 的列定义或路由表下方加一句总则：「门 2 对一切改动适用（见门 2 导语）：缺陷类任务的『门』列写『门 2』，其余改动类任务（含文档 / 计划）默认取门 2 的通用形式，不逐行标注」；或
(b) 给行 33、行 35（重构分支）、行 36、行 39 的「门 / 可能停点」单元格补「门 2（通用形式）」。
无论选哪种，行 33 与示例行 146 的标记必须一致。

### IN-09: 证据清单未覆盖若干无标签事实

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:177-179`（清单）；未覆盖项在 `:18`、`:32`（及 `:146`）、`:37`、`:90`、`:107-109`、`:136`、`:138`

**Issue:** 行 22 与行 171 规定「每条结论带标签 + 定位」，行 175 的清单自称是「本 Skill 内事实的标签」。第 1 轮已按同一标准处理了 `wave:post`（IN-01）与断言配方（IN-06）；修订后仍有同类遗漏——下列事实既无行内标签，也不在行 177-179 的任何一档里：
1. 行 18「ZCode 运行时的 Skill 发现根不含 `.claude/skills`」——运行时观察，无标签、无日期（本次评审会话的可用 skill 列表确实不含项目 `.claude/skills`，与陈述一致）。
2. 行 32「4 个先例包装 skill 每步都是 MCP 调用」与行 146「4 个包装 skill 不适用（执行器无 MCP）」——关于 4 个仓库文件的事实，无定位（本次核对：四个 SKILL.md 各引用 5-10 个不同的 `*_tool`，陈述成立）。
3. 行 37「GSD `secure-phase`（verify:post）」——无定位（本次核对：`capability-registry.cjs:3991-3993`、`:5127-5129`，成立）。
4. 行 107-109 对 `.planning/ROADMAP.md:754` 的逐字引文，以及行 90 的 `:756`、`:763`——行 177 的 VERIFIED 清单只收了 749 / 747 / 748 / 755 四条逐字引文，漏了同样「Skill 内直接给 path:line」的 754 / 756 / 763。
5. 行 136、行 138 与留痕示例（行 153-162）里的图谱工具标识（`not_ready` / `stale_graph` / `build_or_update_graph_tool` / `unmatched_files` / `unresolved_call_sites`）——关于 MCP 工具 schema 的事实，无标签无定位。
以上第 1-4 项本次评审逐一核对均属实；第 5 项本次评审会话没有该 MCP 工具、未复核，沿用第 1 轮结论。所以这是标注纪律缺口，不是错误陈述。

**Fix:** 把第 1-5 项补进行 177（给 `file:line`）或行 178（运行时观察，注明「编排者某日观察」），例如：「测试卫生引文（ROADMAP.md:754）、禁止掩盖（:756、:763）」「`secure-phase` 挂载点（`…capability-registry.cjs:3991-3993`）」「4 个先例 skill 的 MCP 依赖（`.claude/skills/{debug-issue,explore-codebase,refactor-safely,review-changes}/SKILL.md`）」「Skill 发现根（编排者 2026-12-27 观察，CLAIMED）」。

### IN-10: 路由行「内存 / 性能测量」的工具列只有指标、没有工具，且未标 UNVERIFIED

**File:** `.claude/skills/mpv-kit-task-router/SKILL.md:40`（对照 `:16`、`:118`、`:179`；PLAN 对应行 `37-01-PLAN.md:155`）

**Issue:** 行 40 的「工具（Tool）」单元格写的是「Working Set + Private Bytes 双指标（Windows 真机为硬门）」——这是指标口径与门禁规则，不是工具或命令，执行者照此行无法知道用什么测。仓库里也没有可引的现成工具：根目录 `tools/`、`scripts/`、`build/`、`.github/` 下没有任何测 Working Set / Private Bytes 的脚本（受跟踪文件里命中的只有一个 v0.1.10 的一次性探针测试与旧里程碑证据目录里的 `rtx_run.sh`、`vram_sample.ps1`），路线图对 Phase 41 也只写「先测不可约地板」（`.planning/ROADMAP.md:774`）。Skill 自己在行 118 对同类情形的处理是「具体清理命令【UNVERIFIED · 仓库无成文规则，Phase 38 首个集成测试计划钉死】」，行 40 却既不给工具、不进行 179 的 UNVERIFIED 清单，与行 16「每一步都是硬规则」不符。本条为对未改动文本的补充发现，非修订引入。

**Fix:** 把指标口径移到「证据标注」或规则列，工具单元格改成「测量命令【UNVERIFIED · 仓库无成文工具，Phase 41 计划钉死（ROADMAP.md:774「先测不可约地板」）】」，并把「内存测量命令」加进行 179 的 UNVERIFIED 清单。

---

_Reviewed: 2026-12-27T17:46:27Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
