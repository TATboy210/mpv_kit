---
phase: 37-rout-gsd-skill
verified: 2026-12-27T17:00:47Z
status: human_needed
score: 12/12 must-haves verified
covered_files:
  - .claude/skills/mpv-kit-task-router/SKILL.md
  - .planning/phases/37-rout-gsd-skill/37-01-PLAN.md
  - .planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW-DISPOSITION.md
  - .planning/phases/37-rout-gsd-skill/37-REVIEW.md
  - .planning/phases/37-rout-gsd-skill/37-SECURITY.md
  - .planning/phases/37-rout-gsd-skill/37-VALIDATION.md
covered_digest: "v4:sha256:3612247396ec77e42fbb1aa3a90346a4f4d446c36740acf683efaf6821829500"
behavior_unverified: 0
overrides_applied: 0
deferred:
  - truth: "Phase 38 起的每个阶段都经它路由（Skill 的实际使用）"
    addressed_in: "Phase 38"
    evidence: "ROADMAP.md:779「38 硬依赖 37：Phase 38 的计划文档起就要带「路由」行（ROUT-06）」、:848「路由：本阶段经 Phase 37 Skill」；37-VALIDATION.md:107 将「Phase 38 起每个 PLAN 含路由行且带 read_first」登记为未来阶段事项。本阶段只交付机制（规则 + 四个样本行），机制已就位。"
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
  - test: "逐条裁定 PLAN `must_haves.prohibitions` 的 6 条 judgment 档禁令（验证器非权威判断均为「未违反」，见正文「禁令核对」表）"
    expected: "每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps"
    why_human: "judgment 档禁令没有 wired 强制检查，按 ADR-550 D4 不得被静默吸收进 passed"
  - test: "对 37-REVIEW-DISPOSITION.md 中 8 条 `open` 发现（WR-01 + IN-01…IN-07）做分流"
    expected: "每条离开 `open`：fixed（先改 PLAN `skill_text` 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 逐字一致门）/ deferred（写明理由）/ skipped；WR-01（路由表 :35「调试」行未挂门 2）至少有明确裁定"
    why_human: "修复须改已跟踪的 PLAN 正本，属用户裁定面；V-13 要求 SKILL.md 与正本字节一致，执行器与验证器都不得直接改"
  - test: "编排者用 `get_impact_radius_tool` 对两份保护面文件重跑一次影响面查询，与 SKILL.md:153-163 留痕示例比对"
    expected: "数字一致（5 个受影响文件 / unresolved_call_sites 1189），或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕"
    why_human: "需要 code-review-graph MCP；子 agent（含验证器）没有该工具，无法复现"
---

# Phase 37: ROUT GSD 任务路由 Skill Verification Report

**Phase Goal:** 项目内有一个任务路由 Skill，把「任务类型 → skill + agent + 工具 + 执行者」写成路由表，并内置「关键技术细节必须提问」与「先验证再修」两道门；Phase 38 起的每个阶段都经它路由，子 agent 没有 MCP 工具这一执行现实被显式处理，不再靠临场判断。
**Verified:** 2026-12-27T17:00:47Z
**Status:** human_needed
**Re-verification:** No — initial verification

**验证环境：** 仓库 `D:\mpv_kit`，分支 `feat/mpv-master-upgrade`；本阶段基线提交 `29a03a9`，验证时 HEAD `f220e5e`（派发时一致）。Git Bash，`gsd-tools.cjs` = `C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs`。SKILL.md 按用户裁定 U37-2 有意不入库（`git status --porcelain` 输出 `??`，无提交历史，SUMMARY `commits: 0`）——本报告全部针对磁盘上的文件核验，不以提交为据。

## Goal Achievement

### Observable Truths

合并后的 must-haves = ROADMAP.md:795-799 的 5 条 Success Criteria（不可削减）+ PLAN frontmatter 12 条 truths（其中 ROUT-01…06 与 SC 逐条重述，保留路线图措辞并并入 PLAN 细节；U37-1…U37-6 为追加项）。

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1 / ROUT-01：`.claude/skills/` 下有项目内路由 Skill，路由表对每类任务写明 skill + agent + 工具 + **执行者**；GSD 阶段 agent 没有 MCP 工具这一事实被显式处理（code-review-graph / `gh` / Mimosa 由编排者执行并写进提示词，子 agent 回退到读源码）；code-review-graph 查询限定 `packages/`，FFI 边解析不到以源码直读为准 | ✓ VERIFIED | `SKILL.md:25-41`（7 列 × 11 数据行，每行有执行者）；`:21` 用法第 4 条；`:27` 列定义只把三件证据工具归编排者、无「唯一持有 MCP 工具」说法；`:138` 附则 2；V-01 / V-03 / V-04 exit 0；manifest 列出 `mpv-kit-task-router`、triggers 5。一手印证：验证器本会话（`gsd-verifier`，定义 `tools:` 行 = `Read, Write, Bash, Grep, Glob, Skill`）实际工具集无任何 `mcp__*` |
| 2 | SC2 / ROUT-02：「关键技术细节必须提问」门可照清单执行——四个停点 (a)(b)(c)(d) + 呈报格式「问题 / 已核实事实 / 可选方案与后果 / 建议」+ 停点不自行放行 | ✓ VERIFIED | `:47` 与 ROADMAP.md:749 逐字节相同（285 字符，验证者 `cmp`）；`:49-54` 停点表（阶段 / 需求号齐）；`:59`「编排者与任何子 agent 都无权代替用户通过停点」；`:62-71` 四段呈报模板；V-05 n=13 |
| 3 | SC3 / ROUT-03：「先验证再修」门可照清单执行——探针先行、命中才修、「不复现」也是结论、三档标签、`file:line`、启动日复核、严格补丁阶梯逐字、禁止掩盖 | ✓ VERIFIED | `:77` 与 ROADMAP.md:748 逐字节相同（210 字符）；`:87` 阶梯与 ROADMAP.md:747 逐字相同至 ④（Skill 如实注明「逐字前缀，止于 ④」）；`:81-90` 七步清单 |
| 4 | SC4 / ROUT-04：安全与合规路由五项（许可证 / PotPlayer 禁止逆向；脚本人工审查 → `python -I` → 不入库；下载隔离只读；Mimosa 不完整不称安全；`gh` 经本地代理） | ✓ VERIFIED | `:96-103` 六行覆盖五项 + 外部代码入库；`:98`「REA 不用于任何 PotPlayer 二进制」；`:101`「**不得宣称项目安全**」；`:102` 代理 `127.0.0.1:7897`；V-05b n=12 |
| 5 | SC5 / ROUT-05：测试卫生路由四项（真实 bundle、keep-open 规避、属性值断言而非 golden、清理残留进程） | ✓ VERIFIED | `:109` 与 ROADMAP.md:754 逐字节相同（294 字符）；`:113-118` 四行；Skill 标 VERIFIED 的 15 处源码 / CI / README / golden 锚点由验证者逐行回读，内容全部相符（见「Data-Flow Trace」） |
| 6 | SC5 / ROUT-06：ROUT-06 规则（路由行 + 影响面查询留痕）+ 两条附则 + 四个 Phase 38 示例路由行 + 留痕示例；本 PLAN 自带路由行 | ✓ VERIFIED | `:126` 与 ROADMAP.md:755 逐字节相同（308 字符）；`:128-138` 规则 + 附则 1 / 2；`:144-149` 四行（SUBI-01 / #19022 / #16580 / #18676）；`:151-163` 留痕示例；`37-01-PLAN.md:300-307`；V-06（表头 1 + 数据行 4） |
| 7 | U37-1：文件存在，frontmatter `name` 与目录名同为 `mpv-kit-task-router` | ✓ VERIFIED | V-00 exit 0；`SKILL.md:2`；占位目录名 `gsd-task-router` 在 SKILL.md 出现 0 次 |
| 8 | U37-3：frontmatter 恰两个键（单行双语 `description` ≤ 1024）；第 0 列 5 行 `TRIGGER when:`；中文正文 + 英文括注标题 | ✓ VERIFIED | V-02（description 561 字符）；`:6-10` 五行 TRIGGER；V-03 n=8；共 9 个二级章节 |
| 9 | U37-2：LOCAL-ONLY——`git ls-files` 无输出、`??`、暂存区不含、`.claude/skills` 无提交；SUMMARY 记 `commits: 0` 并写明原因 | ✓ VERIFIED | V-07 exit 0（四项原始输出：空 / `?? .claude/skills/mpv-kit-task-router/SKILL.md` / 空 / 空）；`37-01-SUMMARY.md:15` 带原因注释 |
| 10 | U37-5：保护面只读 + 停点 (c)；PotPlayer 禁逆向；Mimosa 不称安全；标签如实；执行者矩阵两层陈述；所引行号仍指向条文；与 `skill_text` 逐字节一致 | ✓ VERIFIED | `:33`、`:98`、`:101`；`:177` 定义文件层数字由验证者重数——`.zcode` 36 个完整定义 + 29 个 `.compact.md`、`.claude` 36 个、`tools:` 均在第 4 行、各 11 个列 Context7 类 MCP、0 个列三件证据工具；V-12 n=20、V-12b n=13；V-13 exit 0（181 行 / 28,999 字节 / sha256 `21727ad0…ac7c5a`） |
| 11 | U37-4：`packages/`、`native/`、`.github/` 相对 29a03a9 零 diff；`.gitignore`、`native/patches`、`native/tests`、`.claude/CLAUDE.md` 无改动；本阶段只新建 SKILL.md | ✓ VERIFIED | V-08 exit 0；`git diff --name-only 29a03a9 HEAD` 在 `.planning/` 之外 0 个文件；仓库根下其余未跟踪项（`scripts/`、`evidence/`、`engine_repo_embedder.cc` 等）mtime 均早于阶段窗口，唯一落在窗口内的是 SKILL.md |
| 12 | U37-6：`autonomous: true`、无中途检查点、6 项人工审阅集中在阶段末、常规选择记为显式假设 | ✓ VERIFIED | `37-01-PLAN.md:9`、`:431-460`（6 个 `<human-check>`）、`:519-543`（probe_receipt 逐条显式假设）；`.planning/config.json` `workflow.human_verify_mode = end-of-phase` |

**Score:** 12/12 truths verified (0 present, behavior-unverified)

本阶段为纯文档交付， truths 均为文档内容陈述，经「逐字节比对 + 逐行回读 + 确定性检查」核实；没有状态迁移 / 取消 / 清理类不变量，故 `behavior_unverified = 0`。

### Deferred Items

| # | Item | Addressed In | Evidence |
|---|------|-------------|----------|
| 1 | Phase 38 起的每个阶段都经它路由（Skill 的实际使用） | Phase 38 | ROADMAP.md:779「38 硬依赖 37：Phase 38 的计划文档起就要带「路由」行」、:848；37-VALIDATION.md:107 登记为未来阶段事项。本阶段只交付机制（规则 + 四个样本行），机制已就位；实际使用只能在 Phase 38 规划时复核 |

Skill 自身列出的 UNVERIFIED 项（keep-open 规避效果、进程清理命令、探针观测点等）是本阶段**如实标注的输出**，不是本阶段缺口——Skill 明写由 Phase 38 首个真实 bundle 计划钉死。

### Advisory (New Scope, Unevidenced)

不适用——初次验证（`is_re_verification = false`），#3304 证据门为空操作。

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 路由表 + 门 1 + 门 2 + 安全合规 + 测试卫生 + ROUT-06 规则 + 四个示例行 + 证据标注；LOCAL-ONLY；min_lines 150；contains "Routing Table" | ✓ VERIFIED | L1 存在：V-00 exit 0；L2 实质：181 行（≥ 150），无 TBD / FIXME / XXX / TODO / PLACEHOLDER，`verify.artifacts` `all_passed: true`、`issues: []`；L3 接线：`skill-manifest --skills-dir .claude/skills` 列出它（`file_path` `mpv-kit-task-router/SKILL.md`，triggers 5，`counts.skills` 5，`gsd_skills_installed` false），PLAN 以 `read_first` 第一项引用（`37-01-PLAN.md:317`）；LOCAL-ONLY：V-07 exit 0 |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | `.planning/REQUIREMENTS.md` | Skill 各节引用 ROUT-01…ROUT-06（REQUIREMENTS.md:171-178），pattern `ROUT-0[1-6]` | ✓ WIRED | `verify.key-links` verified: true（Pattern found in source）；验证者回读：`:45`、`:94`、`:107` 各点名 ROUT-02 / ROUT-04 / ROUT-05 |
| `.claude/skills/mpv-kit-task-router/SKILL.md` | `.planning/ROADMAP.md` | 门 1 / 门 2 / ROUT-06 规则节逐字引用四个停点、补丁阶梯、先验证再修、执行方式（ROADMAP.md:747-755），pattern `ROADMAP\.md:749` | ✓ WIRED | `verify.key-links` verified: true；验证者逐字节比对五处引文（`:47`↔`:749`、`:77`↔`:748`、`:87`↔`:747` 至 ④、`:109`↔`:754`、`:126`↔`:755`）全部相同 |

`verify.key-links` 输出：`all_verified: true`，2/2。

### Data-Flow Trace (Level 4)

纯文档交付物，不渲染动态数据，Level 4 的「DB / fetch / 静态回退」词汇不适用。等价检查 = 把 Skill 内每条标 VERIFIED 的 `path:line` 事实回读原文件，确认不是悬空引用或标签抬价（PLAN 自述产品文件行号「不单列锚点」、仅由 V-08 零 diff 钉住行号稳定，内容无门核对——故由验证者亲读）：

| Artifact | 事实（Skill 标 VERIFIED） | 来源 | 内容相符 | Status |
|----------|--------------------------|------|----------|--------|
| SKILL.md:116 | keep-open 在 EOF 置用户 pause 标志的机制 | `native/mpv/player/playloop.c:163-168`（`set_pause_state(…, bool user_pause)`）、`:990-1011`（`handle_keep_open`：`keep_open_pause` 为真时 `set_pause_state(mpctx, true)`） | ✓ | ✓ FLOWING |
| SKILL.md:116 | 选项定义与默认值 | `native/mpv/options/options.c:628-632`（`keep-open` 三档 + `keep-open-pause`）、`:1074`（`.keep_open_pause = true`） | ✓ | ✓ FLOWING |
| SKILL.md:116 | 本库默认 | `packages/mpv_kit/lib/src/player/player.dart:129`（`'keep-open': 'yes'`）、`packages/mpv_kit/lib/src/thumbnail/worker_options.dart:41`（`'keep-open': 'always'`） | ✓ | ✓ FLOWING |
| SKILL.md:115 | 真实 bundle 的 CI 权威写法 | `.github/workflows/flutter-plugin.yml:81-104`（定位 hook bundle、写 `MPV_KIT_LIBMPV_PATH` + PATH + `MPV_KIT_REQUIRE_LIBMPV=1`）、`.github/workflows/native-verify.yml:472-478`（PATH 前置）、`README.md:89-101`（POSIX 形式 PATH 注记） | ✓ | ✓ FLOWING |
| SKILL.md:117 | golden 只守渲染器状态机、不承载字幕断言 | `native/tests/video_renderer_golden_sw.cc:1-15`（fake libmpv，libmpv 不链接不加载）、`native/tests/golden/sw.txt:8-21`（状态机行词汇表，无字幕行型） | ✓ | ✓ FLOWING |
| SKILL.md:177 | 执行者矩阵定义文件层 | `C:\Users\REDACTED\.zcode\gsd-core\agents\gsd-*.md` 与 `C:\Users\REDACTED\.claude\agents\gsd-*.md` | ✓（36 / 29 / 36；`tools:` 均 :4；各 11 个含 Context7 类；0 个含 code-review-graph / Mimosa / REA；executor / planner / phase-researcher 均列 Context7） | ✓ FLOWING |
| SKILL.md:151-163 | ROUT-06 留痕示例（编排者 2026-12-27 实跑：5 个受影响文件 / `unresolved_call_sites` 1189） | code-review-graph MCP | 验证器无法复现（无 MCP 工具）；Skill 自身规定「Phase 38 实际改动时必须重跑并重新留痕」 | ⚠️ STATIC（非悬空：带日期与执行者；列人工项 9） |

### Behavioral Spot-Checks

纯文档阶段无可执行入口（Step 7b 按规则可跳过）。作为可运行证据，验证者在 HEAD `f220e5e` 把 PLAN 内联的 17 条确定性检查（V-00…V-13）在自己的进程里原样复跑：

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| V-00 文件存在 | `test -f .claude/skills/mpv-kit-task-router/SKILL.md` | exit 0 | ✓ PASS |
| V-01 manifest 列出（triggers ≥ 5） | `node gsd-tools.cjs skill-manifest --skills-dir .claude/skills \| node -e …` | exit 0 | ✓ PASS |
| V-02 frontmatter 四行 | `node -e …`（`---` / `name` / `description` ≤ 1024 / `---`） | exit 0 | ✓ PASS |
| V-03 8 个带英文关键词的二级标题 | `for h in 'Routing Table' … 'Evidence Labels'; do grep -q "^## .*$h" …` | n=8，exit 0 | ✓ PASS |
| V-04 路由表四列 ≥ 11 行 | `awk '/^## .*Routing Table/…' && grep -q '^| .*Skill.*Agent.*Tool.*Executor' …` | 12 行（表头 + 11 数据行），exit 0 | ✓ PASS |
| V-05 门锚点 13 个 | `for t in SUBI-05 … UNVERIFIED; do grep -qF -- "$t" …` | n=13，exit 0 | ✓ PASS |
| V-05b 合规 / 卫生 / ROUT-06 锚点 12 个 | `for t in 'python -I' … Recommendation; …` | n=12，exit 0 | ✓ PASS |
| V-06 四个样本行 | `awk '/^## .*Worked Examples/…' && test … -ge 4 && …` | exit 0（表头 1 + 数据行 4） | ✓ PASS |
| V-11a 外部接入检测器 | `node …/lib/api-coverage.cjs --json < SKILL.md \| node -e …` | `detected=false`，exit 0 | ✓ PASS |
| V-11b 假设变更检测器 | `node …/lib/assumption-delta.cjs --json < SKILL.md \| node -e …` | `detected=false`，exit 0 | ✓ PASS |
| V-12 ROADMAP 行号锚点 20 个 | `awk 'NR==744 && /^\*\*[^*]+\*\*$/' … && for p in '746 run_all.sh' … '847 keep-open-pause' …` | n=20，exit 0 | ✓ PASS |
| V-12b 其他文档行号锚点 13 个 | `for p in '.planning/REQUIREMENTS.md 22 mock' … 'README.md 101 dependency resolution' …` | n=13，exit 0 | ✓ PASS |
| V-13 与 `skill_text` 逐字节一致 + LF / 无 BOM / 单个结尾换行 | `diff <(tr -d '\r' < 37-01-PLAN.md \| awk '/^````markdown$/…') <(tr -d '\r' < SKILL.md) && node -e …` | exit 0 | ✓ PASS |
| V-07 local-only | `git ls-files` 空 && `git status --porcelain` `??` && 暂存区不含 && `git log -- .claude/skills` 空 | exit 0 | ✓ PASS |
| V-08 零产品 diff | `git diff --name-only 29a03a9 -- packages native .github ':(exclude)**/.claude/**'` 空 && 非宿主未跟踪为空 && 四保护路径 diff 空 | exit 0 | ✓ PASS |
| V-09 制品门 | `node gsd-tools.cjs query verify.artifacts 37-01-PLAN.md` | `all_passed: true`，exit 0 | ✓ PASS |
| V-10 封存门 | `node gsd-tools.cjs check api-coverage.verify-pre 37 --raw` | `block: false`，`matrix not required`，exit 0 | ✓ PASS |
| 五处「逐字」引文 | `cmp`（剥离 `> ` / `- ` / 列表缩进） | 全部相同 | ✓ PASS |
| Skill 标 VERIFIED 的 15 处源码锚点 | `sed -n` 逐行回读 | 全部相符 | ✓ PASS |

17/17 exit 0，与 SUMMARY「硬门留痕」及 37-VALIDATION.md 的现场复跑记录一致，但本结果为验证者独立复跑。

### Probe Execution

| Probe | Command | Result | Status |
|-------|---------|--------|--------|
| （无） | `find scripts -path '*/tests/probe-*.sh'` → 0；PLAN / SUMMARY 中 `probe-*.sh` 引用 → 0 | 无声明探针 | N/A |

PLAN 的 `<probe_receipt>` 是规划期的 Spec-less 边界探针回执（6 条显式假设），不是可执行探针；无可运行对象。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|------------|-------------|--------|----------|
| ROUT-01 | 37-01-PLAN | 路由表 = 任务类型 → skill + agent + 工具 + 执行者；子 agent 无 MCP 显式处理；查询限定 `packages/`；FFI 边读源码 | ✓ SATISFIED（语义面待人工签核，项 1 / 6） | Truth 1 证据；`:21`、`:27`、`:138` |
| ROUT-02 | 37-01-PLAN | 「关键技术细节必须提问」门：四个停点 + 呈报格式 | ✓ SATISFIED（人工签核，项 2） | Truth 2 证据 |
| ROUT-03 | 37-01-PLAN | 「先验证再修」门：探针 → 命中才修 → 三档标签 → `file:line` | ✓ SATISFIED（人工签核，项 3；WR-01 `open` 见反模式表） | Truth 3 证据 |
| ROUT-04 | 37-01-PLAN | 安全与合规路由五项 | ✓ SATISFIED（人工签核，项 4） | Truth 4 证据 |
| ROUT-05 | 37-01-PLAN | 测试卫生路由四项 | ✓ SATISFIED（人工签核，项 4） | Truth 5 证据 |
| ROUT-06 | 37-01-PLAN | ROUT-06 规则 + 影响面查询留痕 | ✓ SATISFIED（人工签核，项 5 / 9） | Truth 6 证据 |

**孤儿检查：** REQUIREMENTS.md:414-419 把且仅把 ROUT-01…06 映射到 Phase 37（均 Complete）；ROUTE-01…06 之外没有其他 ID 指向本阶段——无孤儿。ROUTE-01 条文括号内的占位目录名 `.claude/skills/gsd-task-router/` 已由 U37-1 定稿为 `mpv-kit-task-router`（REQUIREMENTS 原文「名称阶段内定稿」允许）。

### Test Quality Audit

不适用——本阶段无测试文件、无需求关联测试（纯文档阶段；37-VALIDATION.md 明确「没有任何 Dart / Flutter 测试被运行」）。禁用测试 / 循环测试 / 断言强度均无对象。

### Decision Coverage

跳过——本阶段无 CONTEXT.md（PLAN 明示「本阶段无 CONTEXT.md；用户锁定决策 = U37-1…U37-6」，六条决策的落实位置在 `37-01-PLAN.md:73-78` 逐条可见）。

### Anti-Patterns Found

债务标记扫描（TBD / FIXME / XXX / TODO / HACK / PLACEHOLDER）：`SKILL.md`、`37-01-SUMMARY.md`、`37-01-PLAN.md` 均 0 命中。

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `.claude/skills/mpv-kit-task-router/SKILL.md` | 35 | 路由表「重构 / 重命名、代码评审、调试、代码库探索」行的「门 / 可能停点」列只写「ROUT-06 规则」，未挂门 2；与 `:20`「先过两道门……全部过了才动手」及 `:81`「每个社区问题 / 缺陷」不一致（37-REVIEW WR-01，`open`） | ⚠️ Warning | 内部（非社区）缺陷若只看该行，会漏掉「先探针、命中才修」的行级提示。门 2 清单本身（`:81-90`）完整且显式含「缺陷」，用法第 3 条对每个任务强制两道门——不构成 must-have 失败；是否在 Phase 38 前修正 = 用户裁定（项 8） |
| `SKILL.md` | 35 | `gsd-code-reviewer（wave:post）`——`.planning/config.json` 未设 `workflow.code_review_point`，本项目实际为默认 `execute:post`（IN-01，`open`；验证者已核 config 无该键） | ℹ️ Info | 无标签事实，精度问题 |
| `SKILL.md` | 37, 101 | Mimosa「仅用户明确要求时运行」未区分自动的预提交钩子（IN-02，`open`） | ℹ️ Info | 精度；「不完整不称安全」规则在三处都在 |
| `SKILL.md` | 32, 146 | 门 2 被标到非缺陷任务（对门 2 定义的外推）（IN-03，`open`） | ℹ️ Info | 无害外推，稀释门的含义 |
| `SKILL.md` | 18 vs 133 | `read_first` 适用范围前后不一（PLAN 级无条件 vs 任务级有条件）（IN-04，`open`） | ℹ️ Info | 规划者难判断纯文档任务是否列 `read_first` 第一项 |
| `SKILL.md` | 39 | `gsd_run skill-manifest` 未说明须先在同一条 Bash 命令里定义启动器（IN-05，`open`） | ℹ️ Info | 子 agent 照抄可能 command not found——验证者本会话亦须自行定义 `gsd_run`，一手印证 |
| `SKILL.md` | 116 | `pause == false && core-idle == false` 断言配方无标签无来源（IN-06，`open`） | ℹ️ Info | 违反 Skill 自身「每条结论带标签」纪律；语义正确 |
| `SKILL.md` | 99, 120 | (a)「REQUIREMENTS 裁定 ⑧【条文行号 VERIFIED】」未给行号（实为 REQUIREMENTS.md:164，验证者已核实）；(b) 引 REQUIREMENTS.md:22-23 位于「v0.1.10 里程碑约束（历史）」块（IN-07，`open`） | ℹ️ Info | 引用卫生；内容正确、行号命中（V-12b） |
| `.planning/ROADMAP.md` | 852 等 12 处 | `**Plans**: TBD` | ℹ️ Info | 未规划阶段的路线图模板惯例，由路线图创建提交 `d512282`（2026-12-27）引入，非本阶段债务；不触发债务标记门 |

**分级依据：** 没有 🛑 Blocker——12 条真相无 FAILED、制品门与关键链接门全绿、无债务标记；WR-01 没有导致任何 must-have 失败的确定性证据，故为 Warning。

### 禁令核对（judgment 档，6 条）

**unverified-prohibition — human review recommended。** 以下为验证器的**非权威**判断；judgment 档禁令无 wired 强制检查，按 ADR-550 D4 须由用户逐条裁定，不得静默吸收进 `passed`。

| # | 禁令（PLAN `must_haves.prohibitions`） | 验证器核对 | 非权威判断 |
|---|----------------------------------------|-----------|-----------|
| 1 | 不得赋予任何执行者自行放行停点的权限 | `:47`「停点不自行放行」；`:59`「编排者与任何子 agent 都无权代替用户通过停点」；`:70` 模板「等用户裁定」；全文未见自行通过措辞 | 未违反 |
| 2 | 不得把未经一手实测的陈述写成 VERIFIED | 标 VERIFIED 的 15 处源码 / CI / README / golden 锚点验证者逐行回读全部相符；定义文件层数字重数相符；规避效果 / 探针观测点 / 清理命令均标 CLAIMED 或 UNVERIFIED（`:116`、`:118`、`:179`）。两处卫生缺口（IN-06 一条配方无标签；IN-07a 一处缺行号）属「未标注」而非「抬价」 | 未违反 |
| 3 | 不得把 sleep / retry / 重跑直到绿写成处置；不得模糊「测过且通过」与「因环境没跑」 | `:90` 逐字禁止掩盖；`:60`「没跑的验证写「因环境没跑」，不写成通过」；`:38` 两类结论分开写 | 未违反 |
| 4 | 不得把逆向 / 反汇编 / 反编译（含 REA）路由到 PotPlayer 二进制 | `:98`「REA 不用于任何 PotPlayer 二进制」；执行者列「REA 只用于许可证允许的对象」 | 未违反 |
| 5 | 不得允许未经人工审查运行第三方脚本、脚本入库、或在隔离只读目录外执行下载物 | `:99` 人工审查全文 → 独立空目录 `python -I` → 不入库；`:100`「不在隔离目录外执行任何下载物」；`:149` 样本行 4 同序 | 未违反 |
| 6 | 不得在 Mimosa 结论不完整时允许宣称项目安全 | `:101`「**不得宣称项目安全**」；`37-SECURITY.md` 亦明写「不对项目整体安全下结论」 | 未违反 |

### Human Verification Required

前 6 项为 PLAN 任务 2 的 `<human-check>` 原样收割（U37-6 推迟到阶段末；`<expected>` 未改动），每项附验证器独立核对结果供签核参考；后 3 项为验证器追加。

### 1. 路由表执行者列 vs 工具事实

**Test:** 逐行读 SKILL.md「路由表」节，对照 37-RESEARCH.md §Q1 执行者矩阵（:96-:106）
**Expected:** 11 行每行「执行者」与工具事实一致：凡需 code-review-graph / `gh` / Mimosa 的步骤执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作（ROUT-01）；路由表前言只把三件证据工具归编排者，没有「唯一持有 MCP 工具」的说法；「用法」第 4 条与「证据标注」节把执行者矩阵写成两层事实（定义文件层 VERIFIED = `tools:` 行未列三件证据工具；运行时层 CLAIMED = 授予因会话而异的编排者观察），没有任何一条 VERIFIED 陈述与 agent 定义文件相悖
**Why human:** 路由去向是否合理无法 grep，只能人读
**验证器核对：** 11 行逐行读过——`gh` / code-review-graph / Mimosa 步骤在 `:31`、`:32`、`:34`、`:35`、`:37`、`:38`、`:41` 均写为编排者动作，执行器侧只有读源码 / 跑测试 / 写代码；`:27` 措辞为「唯一运行三件证据工具……的一方」；定义文件层陈述已重数相符。

### 2. 门 1 vs 条文

**Test:** 对照 ROADMAP.md:749 与 REQUIREMENTS.md:174 逐条核对 SKILL.md「门 1」节
**Expected:** 四个停点 (a)(b)(c)(d) 的编号、所属阶段与需求号逐字一致；呈报格式四段逐字为「问题 / 已核实事实 / 可选方案与后果 / 建议」；节内明写「停点不自行放行」，没有任何允许执行者或编排者自行通过停点的措辞（ROUT-02；禁令 1）
**Why human:** 条文一致性与「自行放行」措辞的判断需人读
**验证器核对：** `:47` 与 ROADMAP.md:749 逐字节相同；`:49-54` 四行阶段 / 需求号与 ROADMAP.md:807 一致；`:59` 明写不自行放行。

### 3. 门 2 流程走查（#19022 样本）

**Test:** 拿 Phase 38 的 #19022 样本把 SKILL.md「门 2」清单走一遍
**Expected:** 七步可照做：探针先行 → 命中才修（不复现也是结论）→ 三档标签 → file:line → 启动日复核 → 严格补丁阶梯（与 ROADMAP.md:747 逐字一致）→ 禁止掩盖；节内没有 sleep / retry / 重跑直到绿之类的处置，未实测项没有被写成 VERIFIED（ROUT-03；禁令 2、3）
**Why human:** 流程可执行性与证据标注的诚实度需人判断
**验证器核对：** 七步各带具体做法；`:87` 阶梯与 ROADMAP.md:747 逐字相同至 ④；`:90` 禁止掩盖；样本行 2（`:147`）把 #19022 的两个未实测观测点标 UNVERIFIED / CLAIMED。

### 4. 合规五项 + 卫生四项

**Test:** 对照 REQUIREMENTS.md:176-177 核对 SKILL.md「安全与合规路由」与「测试卫生路由」两节
**Expected:** 合规五项（许可证 / PotPlayer 禁止逆向、脚本审查 + `python -I` + 不入库、下载隔离只读、Mimosa 不完整不称安全、`gh` 经代理）与卫生四项（真实 bundle、keep-open 规避先实测钉死、属性值断言、清理残留进程）无遗漏、无相悖表述；PotPlayer 行明确写 REA 不用于其任何二进制；Mimosa 行明确写结论不完整不得宣称项目安全；未实测项标 CLAIMED / UNVERIFIED（ROUT-04、ROUT-05；禁令 4、5、6）
**Why human:** 条文一致性需要人读；这三条是合规 / 安全禁令，机器只能查锚点
**验证器核对：** 五项 ↔ `:98`–`:102`、四项 ↔ `:115`–`:118` 一一对应，无遗漏；REA 与 Mimosa 两句明写；规避效果 / 清理命令 / `sub-text` 随 TICK 更新均未标 VERIFIED。

### 5. 四个示例行 + ROUT-06 规则

**Test:** 对照 ROADMAP.md:828-:829（Success Criteria 1–2）与 :839-:848（阶段注意全组；行号按 HEAD d512282 复测）核对 SKILL.md「示例路由行」节的四行与「ROUT-06 规则」节
**Expected:** 四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911）；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）
**Why human:** 样本行与 Phase 38 需求是否一致需要结合上下文判断
**验证器核对：** 四行停点归属与 ROADMAP.md:841（#19054 / #18911 归停点 (a)）、:843（#16580 无修复 PR；#18676 不带 PR #18911）、:839（SUBI-01 首项）一致；两条附则在 `:136`、`:138`；留痕示例数字验证器无法复现（项 9）。

### 6. description 何时用

**Test:** 运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符
**Expected:** 前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）
**Why human:** 触发是模型判断，只能人看 description 是否说清何时用
**验证器核对：** manifest 输出前 250 字符含「写计划或执行任何改动前先读本 Skill」「Phase 38 起每个阶段必读」「路由到 skill + agent + 工具 + 执行者」「两道门」；description 共 561 字符。

### 7. 六条 judgment 档禁令的裁定

**Test:** 逐条裁定 PLAN `must_haves.prohibitions` 的 6 条 judgment 档禁令（见「禁令核对」表）
**Expected:** 每条由用户明确给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps
**Why human:** judgment 档禁令无 wired 强制检查，按 ADR-550 D4 不得静默通过

### 8. 八条 `open` 评审发现的分流

**Test:** 对 37-REVIEW-DISPOSITION.md 中 8 条 `open` 发现（WR-01 + IN-01…IN-07）做分流
**Expected:** 每条离开 `open`：fixed（先改 PLAN `skill_text` 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13）/ deferred（写明理由）/ skipped；WR-01 至少有明确裁定
**Why human:** 修复须改已跟踪的 PLAN 正本，属用户裁定面；V-13 要求字节一致，执行器与验证器都不得直接改 SKILL.md

### 9. 留痕示例的 MCP 复现

**Test:** 编排者用 `get_impact_radius_tool` 对两份保护面文件重跑一次影响面查询，与 SKILL.md:153-163 留痕示例比对
**Expected:** 数字一致（5 个受影响文件 / unresolved_call_sites 1189），或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕
**Why human:** 需要 code-review-graph MCP；子 agent（含验证器）没有该工具，无法复现

### Gaps Summary

**没有缺口。** 12 条合并 must-haves 全部 VERIFIED：交付物 `SKILL.md`（181 行 / 28,999 字节）与 PLAN `skill_text` 正本逐字节一致，17 条确定性检查在 HEAD `f220e5e` 由验证者独立复跑全部 exit 0，五处「逐字」引文与路线图现行文本逐字节相同，Skill 内 15 处标 VERIFIED 的源码锚点与 1 处带数字的定义文件层陈述经回读 / 重数全部相符，产品目录相对 29a03a9 零 diff、SKILL.md 保持未跟踪。

**状态为 `human_needed` 而非 `passed` 的原因**（Step 9 规则 2：只要人工验证节非空就不能 `passed`）：

1. PLAN 按 U37-6 把 6 项语义审阅（路由去向是否合理、门的措辞、合规与卫生条目、样本行、description 触发时机）显式推迟到阶段末——37-VALIDATION.md 因 `nyquist_compliant: false` 判为 PARTIAL，这些属性 grep 不可见，必须由人签核。
2. 6 条 judgment 档禁令按 ADR-550 D4 必须由人逐条裁定（验证器非权威判断均为「未违反」）。
3. 37-REVIEW.md 的 8 条发现（Warning 1 / Info 7）在 37-REVIEW-DISPOSITION.md 中全部仍为 `open`，未经分流。其中 WR-01（路由表 `:35`「调试」行未挂门 2）是唯一触及需求语义的一条：门 2 清单本身完整，用法第 3 条对每个任务强制两道门，因此不构成 must-have 失败；但它与本 Skill 自身规则不一致，Phase 39 起内部缺陷的路由记录若照该行抄写会漏掉行级提示——是否在 Phase 38 前修正，需用户裁定（修正须先改 PLAN 正本再重写 SKILL.md 并重跑 V-13）。
4. ROUT-06 留痕示例（5 / 1189）来自编排者的 MCP 实跑，验证器无 MCP 工具无法复现。

**对 Phase 38 的提示：** SKILL.md 是 LOCAL-ONLY 文件，完整性只靠 V-13 对照已跟踪的正本；37-SECURITY.md 建议每个阶段启动日先复跑 V-13 再信任本地副本。Goal 中「Phase 38 起每个阶段都经它路由」只能在 Phase 38 规划时复核（见 Deferred）。

---

_Verified: 2026-12-27T17:00:47Z_
_Verifier: Claude (gsd-verifier)_
