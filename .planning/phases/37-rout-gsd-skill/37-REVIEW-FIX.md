---
phase: 37
fixed_at: "2026-12-28"
review_path: .planning/phases/37-rout-gsd-skill/37-REVIEW.md
review_commit: 62374f2
iteration: 1
findings_in_scope: 8
fixed: 8
skipped: 0
status: all_fixed
applied_by: orchestrator
---

# Phase 37: Code Review Fix Report

**Fixed at:** 2026-12-28（本机本地时间，+08:00）
**Source review:** `.planning/phases/37-rout-gsd-skill/37-REVIEW.md`（第 1 轮，提交 `62374f2`；处置台账 `37-REVIEW-DISPOSITION.md`，提交 `f220e5e`）
**Iteration:** 1
**用户裁定：** 2026-12-28「A. 全部采纳，做一轮修订」——8 条发现全部采纳，只做一轮修订。

**Summary:**
- Findings in scope: 8（WR-01、IN-01、IN-02、IN-03、IN-04、IN-05、IN-06、IN-07）
- Fixed: 8
- Skipped: 0

## 修复方式与验证环境（必读）

- **为什么不是 gsd-code-fixer 来改：** 本阶段唯一的实现产物是未跟踪的 `.claude/skills/mpv-kit-task-router/SKILL.md`，它的正本是已跟踪的 `37-01-PLAN.md` 的 `skill_text` 块。PLAN 任务 2 第 7 步规定：评审发现项若要求改动 SKILL.md 的任何一行，执行器不得直接改文件，也不得自行改 `skill_text`——停下报告编排者；采纳的修改由编排者先落 `skill_text`，执行器再按新的 `skill_text` 用 Write 工具重写 SKILL.md，并从头重跑全部检查。所以本报告由编排者撰写，修复动作分两步：编排者改正本（提交 `c2dfa1d`）→ 执行器重写 SKILL.md 并重跑 17 条检查（原始输出见 `37-01-SUMMARY.md`「修订轮次 1」）。
- **验证在哪里跑：** 主检出目录 `D:\mpv_kit`（仓库根，Git Bash），没有创建 worktree（本阶段不改产品代码，也遵守项目「不建分支」的约定）。
- **行号映射：** SKILL 行号 = PLAN 行号 − 115。修订只原地改了 13 行（SKILL 第 12、18、35、37、39、79、99、101、116、120、133、146、177 行），行数不变（仍 181 行），所以第 1 轮评审与 `37-SECURITY.md` 引用的 `SKILL.md:NN` 行号仍然有效。
- **修订后的共同验证（8 条发现共用）：** 执行器从头重跑 17 条检查，全部 exit 0（HEAD `c2dfa1d`）；编排者独立复跑 V-13（逐字节一致）、V-12b（n = 15）、V-07、V-08，均 exit 0。SKILL.md 实测 181 行 / 31,932 字节 / sha256 `ad67bcd655daff2b876768f97d2d01942bf99ae3b26f306623dad710ef4dcf7c`。SKILL.md 按用户裁定（U37-2）保持未跟踪，不入库。

## Fixed Issues

### WR-01: 路由表「调试」行未挂门 2，与条文「每个社区问题或缺陷」及本 Skill「用法」第 3 条自相矛盾

**Files modified:** `.planning/phases/37-rout-gsd-skill/37-01-PLAN.md`（`skill_text` 正本）、`.claude/skills/mpv-kit-task-router/SKILL.md`（本地未跟踪交付物）
**Commit:** `c2dfa1d`（正本；SKILL.md 按裁定不入库）
**Applied fix:** 路由表「重构 / 重命名、代码评审、调试、代码库探索」行（`SKILL.md:35`）的「门 / 可能停点」列新增「调试缺陷 → 门 2（先探针、命中才修——条文写的是「每个社区问题或缺陷」，ROADMAP.md:748）」。
**Verification:** V-05（门 1 / 门 2 锚点，n = 13）、V-12（ROADMAP.md:748 的锚点 `CLAIMED`，n = 20）、V-13 逐字节一致，均 exit 0。

### IN-01: `gsd-code-reviewer（wave:post）` 与本项目实际运行点不符

**Files modified:** 同上
**Commit:** `c2dfa1d`
**Applied fix:** `SKILL.md:35` 的 Agent 列改为「`gsd-code-reviewer（execute:post，出处见「证据标注与待钉死清单」）`」；`:177` 的证据清单新增出处 `C:\Users\REDACTED\.zcode\gsd-core\bin\lib\capability-registry.cjs:1051-1058`（`workflow.code_review_point` 默认 `execute:post`，本项目 `.planning/config.json` 未设该键）。
**Verification:** V-13 exit 0；`grep -c 'wave:post'` = 0（编排者 2026-12-28 实测）。

### IN-02: Mimosa「仅在用户明确要求时运行」与示例行的「Mimosa（提交钩子）」未区分两种机制

**Files modified:** 同上
**Commit:** `c2dfa1d`
**Applied fix:** `SKILL.md:37`（路由表「安全扫描」行）区分两种机制：本机 Mimosa 插件的钩子自动运行、不经用户要求（PreToolUse 写文件扫描 + Bash Git 门禁 / 提交前扫描）；主动的深度扫描插件 skill 仅用户明确要求时运行。`:101`（安全合规「Mimosa 扫描」行）同步：两种机制的结论不完整（`scanner_enobufs`）时都不得宣称项目安全，并为「钩子自动运行」给出 VERIFIED 证据（`C:\Users\REDACTED\.zcode\cli\plugins\cache\zcode-plugins-official\mimosa\1.0.4\hooks\hooks.json:4-37`，编排者 2026-12-28 读到、并在本机会话被它拦截）；`:177` 证据清单同步。
**Verification:** V-05b（`scanner_enobufs` 锚点，n = 12）、V-13 exit 0。

### IN-03: Phantom requirement — 门 2 被标到非缺陷任务上

**Files modified:** 同上
**Commit:** `c2dfa1d`
**Applied fix:** 采用「把外推写明」的改法。门 2 清单导语（`SKILL.md:79`）新增「适用范围的显式外推」说明：条文只为「社区问题或缺陷」规定门 2，本 Skill 把它外推到一切改动；没有待修缺陷的任务（如纯格式化、新功能）以通用形式适用——先验证再改，先跑能证明「改前不成立 / 改后成立」的检查再落盘；并注明这一句是本 Skill 的纪律，不是条文原文。示例行 1（`:146`，SUBI-01）的「适用的门」列改为「门 2 ✓（本任务没有待修缺陷，取门 2 的通用形式：先 `--output=none` 预检再落盘 = 先验证再改）」。
**Verification:** V-13 exit 0。
**编排者说明：** 在「全部采纳」的范围内，这一条有两种自洽的改法——写明外推（本次采用），或把示例行的门 2 改标「不适用」。编排者选了前者，因为它与「本 Skill 把门 2 当作一切改动的纪律」的定位一致；用户如更想要后者，改一行正本即可。

### IN-04: `read_first` 适用范围前后不一

**Files modified:** 同上
**Commit:** `c2dfa1d`
**Applied fix:** `SKILL.md:18`（「用法」第 1 条）统一为：Phase 38 起每个 PLAN 的**第一个任务**的 `read_first` 第一项固定为本文件路径（并注明 GSD 的 `read_first` 只存在于任务块内、没有 PLAN 级字段；ZCode 运行时的 Skill 发现根不含 `.claude/skills`，只能靠读文件加载）；此外凡改产品代码 / 测试或需做处置选择的任务，各自 `read_first` 的第一项同样固定为本文件路径。`:133`（ROUT-06 落地写法第 2 条）明确这是任务级要求，并与「用法」第 1 条衔接；`:177` 证据清单新增出处 `C:\Users\REDACTED\.zcode\gsd-core\templates\phase-prompt.md:70-86`。
**Verification:** V-13 exit 0。

### IN-05: `gsd_run skill-manifest` 未带「同一条 Bash 命令里先定义启动器」的说明

**Files modified:** 同上
**Commit:** `c2dfa1d`
**Applied fix:** `SKILL.md:39`（路由表「文档 / 计划 / Skill / 路线图」行）写明：`gsd_run` 是启动器脚本在当前 shell 里定义的函数，不是可执行文件，必须在**同一条 Bash 命令**里先粘贴 `gsd-run-resolver.md` 的启动器再调用，不得假定它已定义；`:177` 证据清单新增出处 `C:\Users\REDACTED\.zcode\gsd-core\references\agent-skills-bootstrap.md:39-40`。
**Verification:** V-13 exit 0。

### IN-06: 未标注来源的断言配方 `pause == false && core-idle == false`

**Files modified:** 同上；另 `37-01-PLAN.md` 任务 1 verify 第 12 条（V-12b）
**Commit:** `c2dfa1d`
**Applied fix:** `SKILL.md:116`（测试卫生规则 2）为配方补上证据标注：属性语义【VERIFIED · `native/mpv/DOCS/man/input.rst:2625-2632`：`core-idle` 仅在确有视频在播时为 false】，配方本身【CLAIMED · 未实测，随 keep-open 规避一并钉死】；`:177` 证据清单同步。给这两条新引用的行号加了门：V-12b 的锚点由 13 个扩到 15 个（新增 `input.rst:2625` 须含 `core-idle`）。
**Verification:** V-12b exit 0（n = 15；执行器与编排者各自复跑）、V-13 exit 0。
**未做的验证：** V-12b 扩展后的变异实测（GUARD MUTATION）没有重做，PLAN 该条的 VALIDATED 行已如实注明。

### IN-07: 两处引用卫生问题

**Files modified:** 同上；另 `37-01-PLAN.md` 任务 1 verify 第 12 条（V-12b）
**Commit:** `c2dfa1d`
**Applied fix:** (a) `SKILL.md:99`（安全合规「第三方脚本」行）补上行号 `.planning/REQUIREMENTS.md:164`（裁定 ⑧），标注【VERIFIED · 条文行号】。(b) `SKILL.md:120`（同源约束）把现行出处改为 `.planning/ROADMAP.md:754`（真实 bundle 实测）与 `:756`（禁止 sleep / retry / 重跑直到绿），并注明 `.planning/REQUIREMENTS.md:22`、`:23` 是 v0.1.10 里程碑的同文历史条款（标题在 `REQUIREMENTS.md:18`）。V-12b 的锚点同步扩到 15 个（新增 `REQUIREMENTS.md:164` 须含 `python -I`）。
**Verification:** V-12b exit 0（n = 15）、V-12（ROADMAP.md:754 `MPV_KIT_LIBMPV_PATH`、:756 `retry`，n = 20）、V-05b（`python -I`，n = 12）、V-13 exit 0。

---

**未改动的部分：** 五处逐字引文（ROADMAP.md:747 / :748 / :749 / :754 / :755）一字未动；路由表 11 行、合规 6 行、卫生 4 行、示例 4 行的结构未变。

**本报告不是「项目安全」的结论：** Mimosa 的结论不完整（`scanner_enobufs`），不宣称项目安全。

_Fixed: 2026-12-28_
_Fixer: 编排者（ZCode 主会话）——按 PLAN 任务 2 第 7 步的正本规则，未派发 gsd-code-fixer_
_Iteration: 1_
