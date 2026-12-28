---
phase: 37-rout-gsd-skill
plan: 01
subsystem: tooling
tags: [gsd, skill, task-router, routing-table, gates, evidence-labels, local-only, mpv-kit-task-router]

requires: []
provides:
  - ".claude/skills/mpv-kit-task-router/SKILL.md (LOCAL-ONLY, untracked — U37-2): routing table (11 task types x Skill/Agent/Tool/Executor), Gate 1 (four stop points + four-part report format, never self-released), Gate 2 (verify-before-fix checklist + strict patch ladder), security/compliance routes (6), test-hygiene routes (4), ROUT-06 rule + two corollaries, four Phase 38 worked-example routing rows, VERIFIED/CLAIMED/UNVERIFIED evidence labels"
affects: [SUBI, SUBT, SUBY, MEM, SPM, REL, phase-38-onward, roadmap, requirements]

actuals:
  tokens: 4425       # chars/4 over the realized diff (17,701 chars = the sole output file .claude/skills/mpv-kit-task-router/SKILL.md). The plan estimate of 52,000 covered authoring the skill_text, which the PLAN already carries; the executor's realized diff is the 181-line file only.
  tasks: 2
  commits: 0         # MEASURED: git rev-list --count 2262e2d7f4b7326df3b27c12929e7c847664df03..HEAD at SUMMARY write. By design: the plan's ONLY output file (.claude/skills/mpv-kit-task-router/SKILL.md) is mandated LOCAL-ONLY by the plan's prohibitions (user decision U37-2; precedent 30-01), so no per-task commit exists. The standard bookkeeping commit (SUMMARY/STATE/ROADMAP/REQUIREMENTS) follows this SUMMARY per commit_docs=true.
  plan_head_before: 2262e2d7f4b7326df3b27c12929e7c847664df03
  plan_head_after: 2262e2d7f4b7326df3b27c12929e7c847664df03

tech-stack:
  added: []
  patterns:
    - "Project-local GSD task-router Skill: frontmatter name == directory name without the gsd- prefix (keeps installation.gsd_skills_installed false); five column-0 TRIGGER when: lines; CJK body with English-keyword H2 headings"
    - "Two-layer executor matrix: definition-file layer (tools: lines, VERIFIED) and runtime layer (session-dependent MCP grants, CLAIMED) stated separately, never collapsed into 'no MCP tools'"
    - "Three-tier evidence labels VERIFIED / CLAIMED / UNVERIFIED with file:line on every conclusion; untested items stay CLAIMED or UNVERIFIED"
    - "Local-only deliverable (U37-2, precedent 30-01): byte-identity gate V-13 against the PLAN skill_text block is the single source of truth; commits: 0 with reason"

key-files:
  created:
    - .claude/skills/mpv-kit-task-router/SKILL.md (LOCAL-ONLY — never staged, per plan prohibition)
  modified: []

key-decisions:
  - "Per-task commits intentionally omitted: the plan's sole output is forbidden from staging by the plan's own prohibitions; nothing else in the tree was touched"
  - "SKILL.md written byte-for-byte from the PLAN skill_text block with the Write tool (V-13 exit 0 on the first run, no fix cycle); the PLAN block stays canonical — any review finding that would change a SKILL.md line goes to the orchestrator first, never edited in place"
  - "SUMMARY written as 37-01-SUMMARY.md per the PLAN output block and Task 2 files, and the GSD pairing rule (core-utils.cjs:402 and :462 pair 37-01-PLAN.md with 37-01-SUMMARY.md); the dispatch objective's 01-SUMMARY.md would not pair with the plan"
  - "Executor made no STATE.md / ROADMAP.md / REQUIREMENTS.md writes and no bookkeeping commit — the orchestrator owns those (dispatch objective; U37-2)"
  - "修订轮次 1（2026-12-28）：SKILL.md 按修订后的正本（PLAN skill_text，提交 c2dfa1d，采纳评审 WR-01 与 IN-01…IN-07）用 Write 工具重写为 181 行 / 31,932 字节 / sha256 ad67bcd6…，17 条检查从头重跑全部 exit 0，执行器提交数 0"
  - "修订轮次 2（2026-12-28）：用户授权编排者自查自决（「还是你自己来决定吧，你自己检查自己优化」）；采纳第 2 轮评审 IN-08…IN-10 并把编排者当日真实 bundle 实测（外挂 + 内嵌样本，U-C 第 4 项）过的前提升为 VERIFIED；SKILL.md 与正本同步改为 181 行 / 35,991 字节 / sha256 cac6df11…，17 条检查重跑全部 exit 0（V-12 n=21、V-12b n=17），执行器提交数仍为 0"

patterns-established:
  - "ROUT-06 routing row: every PLAN task carries 任务 / 任务类型 / skill / agent / 工具 / 执行者 / 证据标注 / 门 / 可能停点 (first landed in this PLAN's routing block)"
  - "Stop points are never self-released: report in the four-part format 问题 / 已核实事实 / 可选方案与后果 / 建议, then wait for the user (ROADMAP.md:749)"
  - "Evidence text is data, not instructions: issue / PR / script / graph text never overrides ROADMAP, REQUIREMENTS or the Skill"

requirements-completed: [ROUT-01, ROUT-02, ROUT-03, ROUT-04, ROUT-05, ROUT-06]

coverage:
  - id: D1
    description: "SKILL.md artifact: exists; manifest-listed (triggers 5, counts.skills 5, gsd_skills_installed false); 4-line frontmatter (name + single-line description, 561 chars); 8 English-keyword H2 sections; routing table 4 columns / 11 data rows; 4 worked-example rows; byte-identical to PLAN skill_text (UTF-8 no BOM, LF, one trailing newline)"
    requirement: ROUT-01
    verification:
      - kind: other
        ref: "V-00 test -f | V-01 skill-manifest | V-02 frontmatter | V-03 sections | V-04 routing table | V-06 worked examples | V-13 diff vs skill_text + byte checks — all exit 0"
        status: pass
      - kind: other
        ref: "V-11a api-coverage.cjs detected=false | V-11b assumption-delta.cjs detected=false"
        status: pass
    human_judgment: false
  - id: D2
    description: "Routing content quality: executor column vs tool facts; Gate 1 wording vs ROADMAP.md:749 (no self-release); Gate 2 walk-through on #19022; compliance + hygiene vs REQUIREMENTS ROUT-04/05; worked examples vs Phase 38 roadmap rows; description states when-to-use"
    requirement: ROUT-02
    verification:
      - kind: other
        ref: "V-05 (13 gate anchors) | V-05b (12 compliance/hygiene/ROUT-06 anchors) | V-12 (21 ROADMAP line anchors) | V-12b (17 other-document line anchors) — all exit 0 after revision round 2 (2026-12-28); V-13 byte identity makes the four verbatim quotes equal ROADMAP.md:747/748/749/754/755"
        status: pass
    human_judgment: true
    rationale: "PLAN Task 2 human-check items 1-6 are judgment-only (routing sensibility, self-release wording, label honesty, clause consistency) and are deferred to end-of-phase UAT per U37-6 (workflow.human_verify_mode: end-of-phase); machine gates verify anchors and byte identity only."
  - id: D3
    description: "Local-only + zero product diff: SKILL.md untracked and unstaged, .claude/skills has no commit history; packages/ native/ .github/ zero diff vs 29a03a9 (host .claude/.mimosa state excluded); .gitignore, native/patches, native/tests, .claude/CLAUDE.md untouched; artifact gate all_passed; sealing gate block:false (matrix not required)"
    verification:
      - kind: other
        ref: "V-07 local-only | V-08 zero product diff | V-09 verify.artifacts all_passed:true | V-10 api-coverage.verify-pre block:false + matrix not required — all exit 0"
        status: pass
    human_judgment: false

duration: 12min
completed: 2026-12-27
status: complete
---

# Phase 37 Plan 01: ROUT GSD 任务路由 Skill Summary

**`.claude/skills/mpv-kit-task-router/SKILL.md` written byte-for-byte from the PLAN's `skill_text` block (181 lines: 11-type routing table with an Executor column, Gate 1 with four never-self-released stop points, Gate 2 verify-before-fix checklist + strict patch ladder, 6 compliance routes, 4 test-hygiene routes, ROUT-06 rule, four Phase 38 worked-example rows) and kept LOCAL-ONLY per U37-2 — 17/17 deterministic gates exit 0, zero commits, zero product diff.**

## Performance

- **Duration:** 12 min (start 15:50:50Z to SUMMARY confirmed on disk 16:02:53Z; all 17 gates were green by 16:00:17Z)
- **Started:** 2026-12-27T15:50:50Z
- **Completed:** 2026-12-27T16:02:53Z (all 17 gates green and measurements taken by 16:00:17Z; SUMMARY written and confirmed after)
- **Tasks:** 2 (Task 1 tracer, Task 2 hard gates + SUMMARY)
- **Files modified:** 0 tracked files; 1 file created and deliberately left untracked (SKILL.md); this SUMMARY is the only other new file
- **Commits:** 0 by design (U37-2)

## Accomplishments

- SKILL.md exists at `.claude/skills/mpv-kit-task-router/SKILL.md`, untracked and unstaged, with no commit history under `.claude/skills`; `gsd-tools skill-manifest --skills-dir .claude/skills` lists it (`file_path` `mpv-kit-task-router/SKILL.md`, 5 triggers, `counts.skills` 5, `installation.gsd_skills_installed` false)
- Byte identity with the PLAN `skill_text` block proven by V-13 on the first run (181 lines, 28,999 bytes, UTF-8 without BOM, LF only, exactly one trailing newline)
- All 33 cited line anchors still hit on execution day (20 ROADMAP rows via V-12, 13 rows in REQUIREMENTS / research / README / CLAUDE.md via V-12b)
- Both text detectors return `detected: false`; artifact gate `all_passed: true`; sealing gate `block: false` with `matrix not required`
- Zero product diff vs `29a03a9` across `packages/`, `native/`, `.github/`; `.gitignore`, `native/patches`, `native/tests`, `.claude/CLAUDE.md` untouched

## Task Commits

None — by design. The plan's only output file is mandated LOCAL-ONLY by the plan's prohibitions (user decision U37-2 "保留本地，不提交"; precedent 30-01), so the per-task commit protocol was deliberately not executed. `git rev-list --count 2262e2d7f4b7326df3b27c12929e7c847664df03..HEAD` = 0. The bookkeeping commit for SUMMARY / STATE / ROADMAP / REQUIREMENTS (`commit_docs: true`) is left to the orchestrator per the dispatch objective.

## Files Created/Modified

- `.claude/skills/mpv-kit-task-router/SKILL.md` — the task-router Skill (LOCAL-ONLY, never staged; bytes = PLAN `skill_text` lines 116–296)
- `.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md` — this file (uncommitted; the orchestrator commits it with the tracking files)
- Modified: none

## 硬门留痕（Hard-gate evidence）

All commands were run verbatim, single-line, from the repo root `D:/mpv_kit` (Git Bash) at HEAD `2262e2d7f4b7326df3b27c12929e7c847664df03`.

### Task 1 — 13 gates (V-00…V-13)

| ID | Exit (Task 1 run) | Exit (Task 2 re-run) | Note |
|---|---|---|---|
| V-00 file exists | 0 | 0 | |
| V-01 skill-manifest entry | 0 | 0 | triggers 5 |
| V-02 frontmatter 4 lines | 0 | 0 | description 561 chars |
| V-03 8 keyword sections | 0 | 0 | n=8 |
| V-04 routing table | 0 | 0 | |
| V-05 gate anchors | 0 | 0 | n=13 |
| V-05b compliance/hygiene/ROUT-06 anchors | 0 | 0 | n=12 |
| V-06 four worked-example rows | 0 | 0 | n=4 |
| V-11a api-coverage detector | 0 | 0 | detected=false |
| V-11b assumption-delta detector | 0 | 0 | detected=false |
| V-12 ROADMAP line anchors | 0 | 0 | n=20 |
| V-12b other-document line anchors | 0 | 0 | n=13 |
| V-13 byte identity + LF/no-BOM/one trailing LF | 0 | 0 | first run, no fix cycle |

### Task 2 — four hard gates (V-07…V-10), raw output and exit codes

**V-07 (U37-2 local-only gate)** — exit 0. Components:

```
[git ls-files -- .claude/skills/mpv-kit-task-router/SKILL.md] -> ''
[git status --porcelain -- .claude/skills/mpv-kit-task-router/SKILL.md] -> '?? .claude/skills/mpv-kit-task-router/SKILL.md'
[git diff --cached --name-only] -> ''
[git log --oneline -- .claude/skills] -> ''
```

**V-08 (U37-4 zero product diff gate)** — exit 0. Components:

```
[git diff --name-only 29a03a9 -- packages native .github ':(exclude)**/.claude/**'] -> ''
[untracked under packages/ native/ .github/ excluding .mimosa/ and .claude/] -> ''
[git diff --name-only 29a03a9 -- native/patches native/tests .gitignore .claude/CLAUDE.md] -> ''
```

Raw `git status --porcelain -- packages native .github` showed only host state, all excluded by the gate by design (37-VALIDATION.md:29 baseline): 3 modified `packages/*/.claude/state/runtime-reactive.jsonl`, untracked `.mimosa/` directories, and ZCode `.claude/state/` session files. No product file was created, modified or staged by this plan.

**V-09 (artifact gate)** — exit 0. Raw output of `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs query verify.artifacts .planning/phases/37-rout-gsd-skill/37-01-PLAN.md`:

```json
{
  "all_passed": true,
  "passed": 1,
  "total": 1,
  "artifacts": [
    {
      "path": ".claude/skills/mpv-kit-task-router/SKILL.md",
      "exists": true,
      "issues": [],
      "passed": true
    }
  ]
}
```

**V-10 (sealing gate)** — exit 0. Raw output of `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs check api-coverage.verify-pre 37 --raw`:

```json
{
  "block": false,
  "passed": true,
  "coverage_present": true,
  "matrix": "COVERAGE.md",
  "counts": { "surface": 0, "integrate": 0, "optout": 0 },
  "none_declared": true,
  "detected": false,
  "message": "api-coverage: COVERAGE.md declares no external API integration — matrix not required"
}
```

**V-11 detector values** — V-11a `api-coverage.cjs` `detected=false`; V-11b `assumption-delta.cjs` `detected=false`.
**V-12 / V-12b / V-13 on the Task 2 re-run** — exit 0 / exit 0 / exit 0.

### Generic execute-plan steps intentionally omitted (U37-2; dispatch objective)

| Step | Disposition |
|---|---|
| Per-task commit protocol (Steps 0–7), plan-commit ledger 0c | Not executed — the only output file is forbidden from staging (PLAN prohibitions 1–3; U37-2; precedent 30-01). `plan_head_before` is recorded in the frontmatter instead; HEAD is unchanged so before == after. |
| Self-check "commits exist" (`git merge-base --is-ancestor`) | Not applicable — no commits exist by design; file-existence checks done instead (see Self-Check). |
| ROADMAP / STATE / REQUIREMENTS updates (`roadmap.update-plan-progress`, `state.advance-plan`, `state.record-metric`, `state.add-decision`, `state.record-session`, `requirements.mark-complete`) | Not executed — the orchestrator owns these writes (dispatch objective). `.planning/STATE.md` shows ` M` vs HEAD from the orchestrator's own pre-dispatch write (mtime 2026-12-27T15:47:40Z, before executor start 15:50:50Z; content "Phase 37 execution started"); the executor made no write to it. |
| Final metadata commit | Not executed — the orchestrator commits SUMMARY together with the tracking files. |
| WINDOWS.md ledger append | Nothing to append — no stubs, skipped tests, or unrun automated verifies. |

## Decisions Made

- SKILL.md = PLAN `skill_text` verbatim; no rewrite or "improvement" (V-13). The PLAN block stays canonical; any review finding that would change a SKILL.md line is reported to the orchestrator, never edited in place (Task 2 rule 7).
- SUMMARY filename `37-01-SUMMARY.md` (see Deviations).
- No `git add`, `git commit`, `git stash`, `--no-verify`, `.gitignore`, `.claude/CLAUDE.md`, `packages/`, `native/`, `.github/` touched at any point.

## Deviations from Plan

None against the PLAN itself — both tasks executed exactly as written, every gate green on its first run.

One discrepancy against the **dispatch objective** (not the PLAN), recorded for the orchestrator:

**1. SUMMARY filename — wrote `37-01-SUMMARY.md`, not `01-SUMMARY.md`**
- **Found during:** Task 2 (SUMMARY write)
- **Issue:** The dispatch objective named `D:/mpv_kit/.planning/phases/37-rout-gsd-skill/01-SUMMARY.md`; the PLAN output block and Task 2 files name `.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md`.
- **Fix:** Followed the PLAN (declared authoritative) and the GSD pairing rule — `core-utils.cjs:402` and `:462` pair a plan with the summary sharing its base, so `37-01-PLAN.md` pairs with `37-01-SUMMARY.md`; `01-SUMMARY.md` would leave the plan "incomplete" in `find-phase`. Project precedent agrees (`36-01-SUMMARY.md`, `30-01-SUMMARY.md`, `34-08-SUMMARY.md`).
- **Impact:** The orchestrator's bookkeeping commit should stage `.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md`.

**Total deviations:** 0 against the PLAN; 1 dispatch-objective path discrepancy (documented above).
**Impact on plan:** None.

## Issues Encountered

None. No host security-hook rejections; every Bash command ran as written.

## User Setup Required

None — no external service configuration required.

## Known Stubs

None. SKILL.md contains no placeholders; items it marks UNVERIFIED / CLAIMED are the plan's deliberate evidence labels, not stubs.

## Human checks pending (end-of-phase UAT — U37-6; not executed by the executor)

| # | Test | Expected |
|---|---|---|
| 1 | Read the routing table against 37-RESEARCH.md §Q1 (:96-:106) | 11 rows: MCP steps (code-review-graph / gh / Mimosa) = orchestrator; sub-agents only read source / Bash / real-bundle tests; executor matrix stated as two layers (definition-file VERIFIED, runtime CLAIMED) |
| 2 | Check Gate 1 against ROADMAP.md:749 and REQUIREMENTS.md:174 | Stop points (a)(b)(c)(d) verbatim; four-part report format verbatim; "停点不自行放行" explicit; no self-release wording |
| 3 | Walk the Gate 2 checklist with #19022 | Seven executable steps; no sleep / retry / rerun-until-green; untested items not VERIFIED |
| 4 | Check compliance + hygiene sections against REQUIREMENTS.md:176-177 | Five compliance items and four hygiene items complete; REA never on PotPlayer binaries; incomplete Mimosa is not "safe"; untested items CLAIMED / UNVERIFIED |
| 5 | Check worked examples + ROUT-06 rule against ROADMAP.md:828-:829, :839-:848 | Rows = SUBI-01 (c), #19022 (a, PR #19054), #16580 (no (a)), #18676 (a, no PR #18911); two corollaries; trace example 5 impacted files, unresolved_call_sites 1189 |
| 6 | Inspect the manifest entry's description (first 250 chars) | States when-to-use: read before planning/executing, mandatory from Phase 38, routes to skill + agent + tool + executor, two gates |

## Next Phase Readiness

- Phase 38 (SUBI) can start: the Skill is in place and manifest-listed on this machine. Because it is LOCAL-ONLY (U37-2), it exists only in this checkout — Phase 38 plans must carry its path as the first `read_first` item, as the Skill's「用法」step 1 requires.
- Line anchors in the Skill were verified at HEAD `2262e2d` on 2026-12-27; any ROADMAP / REQUIREMENTS edit before Phase 38 should re-run V-12 / V-12b.
- Six human-check items above await end-of-phase UAT.

## Self-Check: PASSED

- FOUND: `.claude/skills/mpv-kit-task-router/SKILL.md` (V-00 exit 0; untracked `??`, unstaged)
- FOUND: `.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md` (confirmed by `test -f` immediately after this write)
- Commits: none by design (U37-2) — `git rev-list --count 2262e2d..HEAD` = 0, nothing staged, HEAD unchanged
- NOT MODIFIED by the executor: `.planning/STATE.md` (orchestrator pre-dispatch write only), `.planning/ROADMAP.md`, `.planning/REQUIREMENTS.md`, `.gitignore`, `.claude/CLAUDE.md`, `packages/`, `native/`, `.github/`

---
*Phase: 37-rout-gsd-skill*
*Completed: 2026-12-27*

## 修订轮次 1（2026-12-28）——采纳代码评审 WR-01、IN-01…IN-07

### a. 原因

用户裁定（2026-12-28）对代码评审 `37-REVIEW.md` 的 8 条发现（1 条 Warning：WR-01；7 条 Info：IN-01…IN-07）「全部采纳，做一轮修订」。

### b. 正本提交

`git log --oneline -1 -- .planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 实测输出：

```
c2dfa1d docs(37): adopt code-review findings - revise skill_text (revision round 1)
```

按 PLAN 任务 2 第 7 步的正本规则：采纳的修改由编排者先落 PLAN 的 `skill_text` 块（四反引号围栏 = PLAN :116–:296，181 行），执行器再按新的 `skill_text` 用 Write 工具重写 SKILL.md，并从头重跑任务 1 的 13 条命令与任务 2 的四条硬门。本轮执行环境：仓库根 `D:\mpv_kit`（Git Bash），分支 `feat/mpv-master-upgrade`，HEAD `c2dfa1d5f1dbc07c7c21e2111f94e6e0f23db4f6`，2026-12-28 01:17–01:22（+0800）。

### c. 被修改的 13 行与发现对应

独立核对：`git diff -U0 2262e2d c2dfa1d -- .planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 的差异块里落在围栏内（PLAN :116–:296）的恰好 13 行（PLAN 行号 = SKILL 行号 + 115），行数不变（仍 181 行）。

| SKILL 行 | PLAN 行 | 改动内容 | 对应发现 |
|---|---|---|---|
| 12 | 127 | 行号测量日期说明：新增「修订轮次 1 新增的引用测于 2026-12-28」 | 行号测量日期说明 |
| 18 | 133 | 「用法」第 1 条：`read_first` 适用范围统一为「每个 PLAN 的第一个任务 + 凡改产品代码 / 测试或需做处置选择的任务」 | IN-04 |
| 35 | 150 | 路由表「重构 / 重命名、代码评审、调试、代码库探索」行：「门 / 可能停点」列补「调试缺陷 → 门 2（先探针、命中才修……ROADMAP.md:748）」；Agent 列 `wave:post` → `execute:post` | WR-01、IN-01 |
| 37 | 152 | 路由表「安全扫描」行：区分「自动运行、不经用户要求」的插件钩子与「仅用户明确要求」的深度扫描 | IN-02 |
| 39 | 154 | 路由表「文档 / 计划 / Skill / 路线图」行：`gsd_run` 须在同一条 Bash 命令里先粘贴启动器再调用 | IN-05 |
| 79 | 194 | 门 2 清单导语：写明「适用范围的显式外推」（本 Skill 的纪律，不是条文原文） | IN-03 |
| 99 | 214 | 安全合规「第三方脚本」行：补行号 `.planning/REQUIREMENTS.md:164`（裁定 ⑧） | IN-07 (a) |
| 101 | 216 | 安全合规「Mimosa 扫描」行：两种机制结论不完整时都不得宣称项目安全 + 钩子自动运行的 VERIFIED 证据 | IN-02 |
| 116 | 231 | 测试卫生规则 2：`pause == false && core-idle == false` 配方补属性语义来源（`native/mpv/DOCS/man/input.rst:2625-2632`）与标签 | IN-06 |
| 120 | 235 | 「同源约束」：现行出处改为 ROADMAP.md:754、:756；`REQUIREMENTS.md:22`、`:23` 标为 v0.1.10 历史同文 | IN-07 (b) |
| 133 | 248 | ROUT-06 落地写法第 2 条：明确为任务级，与「用法」第 1 条衔接 | IN-04 |
| 146 | 261 | 示例行 1（SUBI-01）「适用的门」列：「门 2 ✓（本任务没有待修缺陷，取门 2 的通用形式：先 `--output=none` 预检再落盘 = 先验证再改）」 | IN-03 |
| 177 | 292 | 「证据标注」VERIFIED 清单：新增「修订轮次新增（2026-12-28 读到）」5 条引用的证据标注（代码评审运行点 / `core-idle` 属性语义 / `gsd_run` 启动器 / `read_first` 只在任务块 / Mimosa 钩子自动运行） | 新增引用的证据标注汇总 |

发现 → 行：WR-01 → 35；IN-01 → 35；IN-02 → 37、101；IN-03 → 79、146；IN-04 → 18、133；IN-05 → 39；IN-06 → 116；IN-07 → 99、120；第 177 行 = 新增引用的证据标注汇总；第 12 行 = 行号测量日期说明。五处逐字引文（ROADMAP.md:747 / :748 / :749 / :754 / :755）一字未动；verify 第 12 条（V-12b）的行号锚点由 13 个扩到 15 个（新增 `.planning/REQUIREMENTS.md:164`、`native/mpv/DOCS/man/input.rst:2625`）。

### d. 17 条检查从头重跑

运行方式：命令从 PLAN（任务 1 `verify` :345–:381、任务 2 `verify` :419–:428）原样复制，以磁盘现行文本为准；每条单行、逐条、各自单独一次 Bash 调用，按 PLAN 顺序 V-00 → V-13、V-07 → V-10；仅在命令末尾追加 `; echo "exit=$? n=$n"` 记录退出码与 n，命令本身未改。

| ID | 退出码 | n 或备注 |
|---|---|---|
| V-00 文件存在 | 0 | |
| V-01 skill-manifest 条目 | 0 | triggers 5；counts.skills 5；gsd_skills_installed false |
| V-02 frontmatter 四行 | 0 | description 574 字符（node `.length` 实测） |
| V-03 8 个英文关键词二级标题 | 0 | n = 8 |
| V-04 路由表四列、≥ 11 行 | 0 | |
| V-05 门 1 / 门 2 锚点 | 0 | n = 13 |
| V-05b 合规 / 卫生 / ROUT-06 锚点 | 0 | n = 12 |
| V-06 四个样本行 | 0 | n = 4 |
| V-11a api-coverage 检测器 | 0 | `detected:false`，`signals: []` |
| V-11b assumption-delta 检测器 | 0 | `detected:false`，`signals: []` |
| V-12 ROADMAP 行号锚点 | 0 | n = 20 |
| V-12b 其他文档行号锚点 | 0 | n = 15（修订轮次 1 由 13 扩到 15） |
| V-13 逐字节一致 + LF / 无 BOM / 单个结尾换行 | 0 | 见下方「修正循环」 |
| V-07 local-only 门 | 0 | 未跟踪 `??`、未暂存、`.claude/skills` 无提交 |
| V-08 零产品 diff 门 | 0 | 相对 `29a03a9` 零 diff；四个保护路径零改动 |
| V-09 制品门 | 0 | `all_passed: true` |
| V-10 封存门 | 0 | `"block": false`，含 `matrix not required` |

**修正循环（如实记录）**：首次用 Write 工具按 `skill_text`（PLAN :116–:296）整文件写入后，先单跑 V-13 预检 → exit 1，`diff` 差异块头 `100c100`、`146c146`：

- 第 100 行——执行器转录笔误：正本为「编排者 / 执行**器**」（UTF-8 `e5 99 a8`），写成了「执行**者**」（`e8 80 85`）。与正本无关。
- 第 146 行——读取竞态：本轮开头第一次用 Read 工具读 PLAN :261 时显示「门 2 不适用（本任务没有待修缺陷，取门 2 的通用形式：…）」，而磁盘正本（mtime 2026-12-28 01:11:27 +0800；提交 c2dfa1d 于 01:11:36）为「门 2 ✓（本任务没有待修缺陷，取门 2 的通用形式：…）」（`e2 9c 93` = U+2713）。按「以磁盘现行文本为准」处理。

两处用 Edit 工具按正本逐字改正（只动这两行，其余 179 行未再触碰），V-13 预检转绿；随后按上表从头正式重跑 17 条，全部退出码 0（上表即正式重跑的结果）。另用 `git show c2dfa1d:.planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 提取围栏内容算 sha256，与 SKILL.md 相同（见 e）——即 SKILL.md 与已提交的正本逐字节一致。

**V-07…V-10 原始输出**

V-07（U37-2 local-only 门）——exit 0，分量输出：

```
[git ls-files -- .claude/skills/mpv-kit-task-router/SKILL.md] -> ''
[git status --porcelain -- .claude/skills/mpv-kit-task-router/SKILL.md] -> '?? .claude/skills/mpv-kit-task-router/SKILL.md'
[git diff --cached --name-only] -> ''
[git log --oneline -- .claude/skills] -> ''
```

V-08（U37-4 零产品 diff 门）——exit 0，分量输出：

```
[git diff --name-only 29a03a9 -- packages native .github ':(exclude)**/.claude/**'] -> ''
[untracked under packages/ native/ .github/ excluding .mimosa/ and .claude/] -> ''
[git diff --name-only 29a03a9 -- native/patches native/tests .gitignore .claude/CLAUDE.md] -> ''
```

原始 `git status --porcelain -- packages native .github` 全部为宿主状态（`.claude/state/` 会话文件与 `.mimosa/` 目录），按 37-VALIDATION.md:29 基线由门的设计排除：

```
 M packages/mpv_kit/.claude/state/runtime-reactive.jsonl
 M packages/mpv_kit_libs/.claude/state/runtime-reactive.jsonl
 M packages/mpv_kit_video/.claude/state/runtime-reactive.jsonl
?? native/mpv/.mimosa/
?? packages/.mimosa/
?? packages/mpv_kit/.claude/state/last-session-id.json
?? packages/mpv_kit/.claude/state/session-events.jsonl.lock
?? packages/mpv_kit/.claude/state/session.json
?? packages/mpv_kit/.mimosa/
?? packages/mpv_kit/lib/src/player/.claude/
?? packages/mpv_kit_libs/.mimosa/
?? packages/mpv_kit_video/src/.claude/
?? packages/mpv_kit_video/src/include/mpv/.mimosa/
?? packages/mpv_kit_video/test/.claude/
?? packages/mpv_kit_video/windows/.claude/
```

V-09（制品门）——exit 0，`node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs query verify.artifacts .planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 原始输出：

```json
{
  "all_passed": true,
  "passed": 1,
  "total": 1,
  "artifacts": [
    {
      "path": ".claude/skills/mpv-kit-task-router/SKILL.md",
      "exists": true,
      "issues": [],
      "passed": true
    }
  ]
}
```

V-10（封存门）——exit 0，`node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs check api-coverage.verify-pre 37 --raw` 原始输出：

```json
{
  "block": false,
  "passed": true,
  "coverage_present": true,
  "matrix": "COVERAGE.md",
  "counts": {
    "surface": 0,
    "integrate": 0,
    "optout": 0
  },
  "none_declared": true,
  "detected": false,
  "message": "api-coverage: COVERAGE.md declares no external API integration — matrix not required"
}
```

V-11 检测器原始值（单跑检测器、不经管道）。V-11a `api-coverage.cjs --json`：

```json
{"detected":false,"signals":[],"terms":{"verbs":["integrate","integrates","integrating","integration","wrap","wraps","wrapping","connect","connects","connecting","consume","consumes","consuming","wire","wires","wiring","onboard","onboarding","adopt","adopts","adopting"],"nouns":["api","apis","sdk","sdks","rest","graphql","grpc","endpoint","endpoints","oauth","oauth2","webhook","webhooks","mcp"]}}
```

V-11b `assumption-delta.cjs --json`：

```json
{"detected":false,"signals":[],"terms":{"pluralization":["second","alternative","alternate","fallback","also","additional","another","supplementary","alongside","multiple","plural","2nd"],"optional":["optional","optionally"],"chosen":["chosen","choose","selectable","configurable","parameterized","parameterised","parameterize","parameterise","custom"]}}
```

### e. 修订后 SKILL.md 实测

| 项 | 实测值 |
|---|---|
| 行数（`wc -l`） | 181 |
| 字节数（`wc -c`） | 31,932 |
| sha256（`sha256sum`） | `ad67bcd655daff2b876768f97d2d01942bf99ae3b26f306623dad710ef4dcf7c` |
| 正本提取的 sha256（`git show c2dfa1d:.planning/phases/37-rout-gsd-skill/37-01-PLAN.md` 取围栏内 181 行） | `ad67bcd655daff2b876768f97d2d01942bf99ae3b26f306623dad710ef4dcf7c`（与上行相同） |
| 编码 / 换行 | UTF-8（`iconv` 往返 31,932 字节）；无 BOM（首 3 字节 `2d 2d 2d`）；CR 计数 0；末 3 字节 `80 82 0a`（恰好一个结尾换行） |
| `git status --porcelain -- .claude/skills/mpv-kit-task-router/SKILL.md` | `?? .claude/skills/mpv-kit-task-router/SKILL.md`（以 `??` 开头） |
| `git diff --cached --name-only` | （空） |
| 修订前（2026-12-27 版，本轮覆盖前实测） | 181 行、28,999 字节、sha256 `21727ad01cfc85698729666fbde38ec38e7fac3ec6508bf43d396db18cac7c5a` |

### f. 取代说明

上方 2026-12-27 的原始记录保留为历史，其中关于「28,999 字节」与「V-12b n = 13」的陈述已被本节取代（现为 31,932 字节、n = 15）；同理，上方「33 个被引行号锚点（20 + 13）」现为 35 个（20 + 15）。description 行（PLAN :118）不在本轮修改的 13 行内（`git diff` 核对未变），本轮实测 574 字符，上方历史记录写 561，差异原因未追查。

### g. 执行器提交数 = 0

本轮没有任何 `git add` / `git commit` / `git stash` / 切换分支；SKILL.md 保持未跟踪、未暂存。正本修订提交 `c2dfa1d` 是编排者的文档提交。本轮执行器写入的文件只有两个：`.claude/skills/mpv-kit-task-router/SKILL.md`（未跟踪）与本 SUMMARY（追加本节；frontmatter 两处：D2 `verification.ref` 的 V-12b 锚点数 13 → 15、`key-decisions` 追加一条）；`actuals` / `duration` / `completed` / `status` 等原始字段未改。

### h. 不采纳的发现项

无——WR-01、IN-01…IN-07 全部采纳。

### i. 编排者复核（2026-12-28，提交本 SUMMARY 之前）

- 独立重跑（仓库根，HEAD `c2dfa1d`）：V-13 原样命令 exit 0；V-12b 原样命令 exit 0、n = 15；`git diff --cached --name-only` 为空；SKILL.md 在 `git status --porcelain` 中仍为 `??`；SKILL.md 实测 181 行 / 31,932 字节 / sha256 `ad67bcd6…`，与 e 项一致。
- 更正 d 项「读取竞态」的说法：该说法与时间线不符——b 项记录本轮执行器 01:17 才开始，而 PLAN 的 mtime 是 01:11:27、提交 `c2dfa1d` 在 01:11:36（编排者实测），执行器第一次读文件时磁盘上已经是「门 2 ✓」。编排者的推断（未经执行器证实）：首次写入时把「✓」转写成了语义近似的「不适用」。无论成因如何，最终文件已与已提交正本逐字节一致，结果不受影响。
- 查明 f 项 description 字符数差异：574 是 SKILL.md 第 3 行整行的长度（含 13 个字符的 `description: ` 前缀），561 是 description 值本身的长度（编排者用 node 实测）；上方 D1 记录的 561 正确，两者不矛盾。
- 本小节由编排者追加；a–h 项为执行器原文，未改动。

## 修订轮次 2（2026-12-28）——采纳第 2 轮评审 IN-08…IN-10 + 编排者真实 bundle 实测升档

### a. 原因与授权

用户 2026-12-28 原话：「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」「三个决定：U-A、U-B、U-C 这部分按照你推荐的来吧，要求更加简洁更加高效」。据此本轮由编排者自查自决：采纳 `37-REVIEW.md`（第 2 轮，提交 `3a724cc`）的 IN-08、IN-09、IN-10，并把编排者同日在真实 bundle 上亲手实测过的前提从 CLAIMED / UNVERIFIED 升为 VERIFIED（U-C 取第 4 项：隔离目录装便携 ffmpeg，本地测内嵌字幕变体）。

### b. 实测留痕（证据）

实测原始输出（git-ignored 临时目录 `.planning/tmp/p38/`，Phase 38 计划定稿后删除；本节 d 项是逐行摘录）：外挂样本 `probe0/probe-all-20261228.out`（67 行，sha256 `27f5b04631745464a37281e20b9ebac5fb4d27a313c0c6754eb2c89f9e35fdfb`）；内嵌样本 `probe1/probe-mkv-20261228.out`（12 行，sha256 `4c74807bee3629a039c11b9fe098c5e4ec0eab356fd984848d8c9ea5ceea3838`）；恢复配方 `probe1/probe-recipes-20261228.out`（4 行，sha256 `fda5503323f165bca0b997c2c17022cdd3b5a361e87f4f580a5a7ff2c105c532`）。

### c. 实测环境

- **bundle**：`.dart_tool/hooks_runner/shared/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll`（`MpvLibrary.resolvedPath` 实测）；`mpv-version` = `mpv v0.42.0`，`ffmpeg-version` = 8.1.3，Windows x64；运行方式 = README 的显式写法（`MPV_KIT_LIBMPV_PATH` + 该目录前置 PATH + `MPV_KIT_REQUIRE_LIBMPV=1`），探针选项 `vo=null` / `ao=null` / `keep-open-pause: no`。
- **探针脚本（不入库）**：`probe0/probe.dart`（外挂 ASS / SRT、keep-open、外挂 PGS；sha256 `4734ecd9…`）、`probe1/probe_mkv.dart`（内嵌 ASS / SRT / WebVTT；sha256 `4953fbc1a5e78ab0fb77edd12322e99e72dc608c775410c20e3ac6ba3d00a3a4`）、`probe1/probe_recipes.dart`（命中后的恢复配方；sha256 `d33a4bd15bc11e038c0eb05f57aa13d2c9f9c4fc49aa43642fc205de76835079`）。三者都只记录不断言：每个观测点打印一行 `SUBI-PROBE {json}`。
- **内嵌样本（用户裁定 U-C 第 4 项）**：便携 ffmpeg = BtbN `ffmpeg-n8.1-latest-win64-lgpl-8.1.zip`（`ffmpeg version n8.1.4-49-gaa9f7a5289-20261227`，LGPL v3 构建；发布页 `checksums.sha256` 核对一致，zip 的 sha256 = `eec1c2bc65c4f85934c548ec9c2fb8e6056d2d60e9c850b696a394484504d3a2`），解压在仓库外的隔离目录 `D:\mpv_kit-tools\ffmpeg-btbn\`，不改 PATH、不入库、不参与任何构建。样本全部自撰（无第三方文本）：60 s、1280×720 mpeg4 + 正弦波 AAC、约 45.6 MB 的基础视频，分别封装出 `embedded_ass.mkv` / `embedded_srt.mkv`（单条内嵌字幕轨、3 条全程重叠事件 0.5–59.5 s、default 旗标）、`embedded_ass_groups.mkv`（每 3 s 一组 3 条重叠事件）、`embedded_vtt.mkv`（两条内嵌 WebVTT 轨，各带 STYLE 块）。

### d. 实测结论表（逐行摘录自原始输出）

| # | 问题 | 样本 / 步骤 | 观测 | 结论 |
|---|---|---|---|---|
| 1 | `vo=null` 暂停态 `sub-text` | 外挂 ASS，exact seek 3.0 / 8.0 / 1.0 / 3.0 s | 3 / 0 / 3 / 3 行 | 属性有效 |
| 2 | #19022 外挂 | 外挂 ASS / SRT（重叠 + 错开样本）× HARD 选项 × 3 种 `sub-delay` × 暂停 seek / 播放后暂停 | 16 次全部 3 行 | 不复现 |
| 3 | #19022 内嵌 · seek | `embedded_ass.mkv` / `embedded_srt.mkv`，暂停于 3 s 后 `sub-ass-override=force` | 3 行 → 1 行（只剩 `C: charlie line`）；`demuxer-cache-state.cache-end` = 4.2 s（demuxer 未读完） | **命中** |
| 4 | #19022 内嵌 · play | 同上，播放到约 3.1 s 再暂停后改 | 3 行 → 1 行 | **命中** |
| 5 | #19022 内嵌 · far | seek 到 50 s 后改 | 3 行 → 0 行；再 seek 到 30 s 仍 0 行 | **命中** |
| 6 | #19022 内嵌 · neareof | seek 到 59.2 s（`cache.eof` = true）后改 | 3 行 → 0 行 | **命中** |
| 7 | 命中后的恢复配方 | 同位置微 seek（3.01 → 3.0）/ seek 0 → 3 / `sid no` → `sid 1` / 前后 seek（4 s、2.5 s、2.99 s） | 均 3 行 | 暂停态下一次 seek 即恢复 |
| 8 | 命中后不恢复的动作 | 再改 HARD 选项 / `sub-delay` / `sub-visibility` 开关 / 播放 0.6 s（全程重叠的长事件） | 仍 1–2 行 | — |
| 9 | 短事件组是否自愈 | `embedded_ass_groups.mkv`：@4 s 改 → 1 行；继续播放到 12.77 s（下一组） | 3 行 | 播放中到下一条字幕自行恢复 |
| 10 | `sub-reload` 的适用范围 | 内嵌 ASS / SRT / WebVTT 轨 | `MpvException(command @ command_async): error running command`；`native/mpv/DOCS/man/input.rst:749-753` 写明只对外挂字幕文件有效 | 内嵌轨不可用 |
| 11 | #15172（文字层） | `embedded_vtt.mkv`，`sid` 1 ↔ 2，@3 s 与 @20 s | `VTT1 line` ↔ `VTT2 line` 始终各归各轨 | 文字层不复现；样式层面 `vo=null` 下不可观测 |
| 12 | #18676 | 外挂合成 `sub.sup`，暂停态 exact seek 进显示区间 | `sub-start` / `sub-end` 读空；`sub-reload` 后恢复，再 seek 又读空；track-list 对 PGS 轨报 `image:false` | 复现；观测点 = `sub-start` / `sub-end`（`native/mpv/sub/sd_lavc.c:613`） |
| 13 | keep-open 的 pause 时机 | 默认配置播放到 EOF | `pause` 在 `eof-reached` 后 388 ms 才变 true；`keep-open-pause: no` 时不置 | 读 `pause` 须轮询 ≥ 0.5 s |
| 14 | 残留进程清理 | 4 个假 `dart` 进程 | CommandLine 过滤 + `Stop-Process -Id -Force` 恰好杀 4 个，其它 dart 进程无损 | 配方有效 |
| 15 | hook 缓存子目录 | `MpvLibrary.resolvedPath` | `…/mpv_kit_libs/build/v0.1.10/windows-x64/lib/libmpv-2.dll` | 子目录名钉死 |
| 16 | `ao=null` 计时 | 预热后的 exact seek | `time-pos` 比目标低 0.17–0.39 s 并保持 | 测试不得断言 `time-pos == 目标` |

### e. 被修改的 11 行与发现对应

行数不变（仍 181 行；SKILL 行号 = PLAN 行号 − 115），五处逐字引文一字未动。

| SKILL 行 | PLAN 行 | 改动内容 | 对应 |
|---|---|---|---|
| 27 | 142 | 执行者列措辞改为「唯一**主动**运行三件证据工具」并注明钩子自动运行；新增「门」列总则（门 2 对一切改动适用，非缺陷类改动默认取通用形式、不逐行标注） | IN-08（修法 a）、IN-02 的措辞残留 |
| 40 | 155 | 工具列改为「测量命令【UNVERIFIED · … ROADMAP.md:774「先测不可约地板」）】」，指标口径移到证据列 | IN-10 |
| 115 | 230 | hook 缓存子目录名 → VERIFIED（`build/{版本}/{平台}/lib`） | 实测升档 |
| 116 | 231 | keep-open 规避效果 → VERIFIED（含 0.4 s 轮询规则）；断言配方仍 CLAIMED | 实测升档 |
| 117 | 232 | `vo=null` 下 `sub-text` → VERIFIED | 实测升档 |
| 118 | 233 | 清理命令 → VERIFIED（写明做法） | 实测升档 |
| 147 | 262 | 示例行 2：前提状态改为实测结论（外挂不复现 / 内嵌命中 / 恢复方式 / `sub-reload` 仅外挂） | 实测升档 |
| 149 | 264 | 示例行 4：位图字幕观测点 → VERIFIED | 实测升档 |
| 177 | 292 | VERIFIED 清单补录：IN-09 第 2–5 项 + 本轮实测的来源行号 | IN-09、实测升档 |
| 178 | 293 | CLAIMED 清单补录：Skill 发现根、`general-purpose` 的工具集 | IN-09 第 1 项 |
| 179 | 294 | UNVERIFIED 清单收窄为 3 项（#16580 的 `secondary-sid`、HARD 更新选项清单、内存测量命令） | IN-10、实测升档 |

发现 → 行：IN-08 → 27；IN-09 → 177、178；IN-10 → 40、179。

### f. 正本与同步方式

- 正本 = PLAN `skill_text`。本轮编排者用同一组 old / new 字符串同时改 PLAN 块与 SKILL.md（11 对 Edit），再以 V-13 判逐字节一致；与第 1 轮「Write 整文件重写」的做法不同，但正本规则（先落 `skill_text`、V-13 是唯一判定）不变。
- PLAN 的其它同步改动：V-12 锚点 20 → 21（新增 `ROADMAP.md:774`「不可约地板」）、V-12b 锚点 15 → 17（新增 `input.rst:749`「sub-reload」、本文件 :459 的证据 sha256 前缀）；truth ROUT-05 / U37-5、prohibition 2、任务 1 action 第 8 条同步「实测留证后升档」的措辞。
- 修订后 SKILL.md：181 行 / 35,991 字节 / sha256 `cac6df111c04fc390a3aade50be41cd89064c1a19a308f35191be1dbacdff658`（编排者 2026-12-28 实测）。
- 执行器提交数仍为 0；SKILL.md 仍为未跟踪的 `??`。

### g. 17 条检查从头重跑（2026-12-28，编排者，仓库根，HEAD `37d7f15` + 本轮未提交改动）

运行方式：用 `node` 从 PLAN 的 `<automated>` 标签原样取出 17 条命令（只去掉行尾的 `# [HEAD=…]` 注释），逐条交给 `bash -c` 执行，并在末尾追加 `; echo "exit=$? n=${n:-}"` 记录退出码与 n；命令本身未改。

| ID | 退出码 | n 或备注 |
|---|---|---|
| V-00 文件存在 | 0 | |
| V-01 skill-manifest 条目 | 0 | triggers 5 |
| V-02 frontmatter 四行 | 0 | description 行未改 |
| V-03 8 个英文关键词二级标题 | 0 | n = 8 |
| V-04 路由表四列、≥ 11 行 | 0 | 11 行 |
| V-05 门 1 / 门 2 锚点 | 0 | n = 13 |
| V-05b 合规 / 卫生 / ROUT-06 锚点 | 0 | n = 12 |
| V-06 四个样本行 | 0 | n = 4 |
| V-11a api-coverage 检测器 | 0 | `detected:false` |
| V-11b assumption-delta 检测器 | 0 | `detected:false` |
| V-12 ROADMAP 行号锚点 | 0 | n = 21（本轮新增 `ROADMAP.md:774`） |
| V-12b 其他文档行号锚点 | 0 | n = 17（本轮新增 `input.rst:749`、本文件 :459） |
| V-13 逐字节一致 + LF / 无 BOM / 单个结尾换行 | 0 | 与 PLAN `skill_text` 一致 |
| V-07 local-only 门 | 0 | 未跟踪 `??`、未暂存、`.claude/skills` 无提交 |
| V-08 零产品 diff 门 | 0 | 相对 `29a03a9` 零 diff；四个保护路径零改动 |
| V-09 制品门 | 0 | `all_passed: true` |
| V-10 封存门 | 0 | `"block": false`，含 `matrix not required` |

### h. 不采纳的发现项

无——IN-08、IN-09、IN-10 全部采纳（IN-08 取评审给出的修法 a：在路由表前言加一句总则）。

### i. 未做的验证（如实记录）

- 第 3 轮独立代码评审没有做：用户授权编排者自查自决；对本轮改动的独立复核由阶段末的 gsd-verifier 重新验证承担。
- V-12 / V-12b 扩展后的变异实测（GUARD MUTATION）没有重做，PLAN 对应的 VALIDATED 行已如实注明。
- #15172 的样式 / 元数据层面在 `vo=null` 下不可观测，仍属真窗口人工项；U-B（是否推送）仍等用户决定。

### j. 本报告不是「项目安全」的结论

Mimosa 的结论不完整（`scanner_enobufs`），不宣称项目安全。
