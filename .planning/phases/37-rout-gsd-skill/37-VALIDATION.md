---
phase: "37"
slug: "rout-gsd-skill"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
# validated by validate-phase §6 on 2026-12-28: PARTIAL (17/17 deterministic checks re-run green at HEAD ebc0f70; 6 semantic items stay manual-only, end-of-phase UAT per U37-6); revision round 1 (2026-12-28, user ruling “adopt all 8 review findings”): SKILL.md rewritten from the revised skill_text (commit c2dfa1d) and all 17 checks re-run green again at HEAD c2dfa1d — V-12b widened from 13 to 15 cited-line anchors (n = 15); revision round 2 (2026-12-28, user delegation “还是你自己来决定吧，你自己检查自己优化”): 11 lines of skill_text edited in place (commit 6fd7846, line count unchanged = 181), measured premises upgraded to VERIFIED with evidence pinned at 37-01-SUMMARY.md:459, all 17 checks re-run green at HEAD 6fd7846 — V-12 widened 20 → 21 (ROADMAP.md:774), V-12b widened 15 → 17 (native/mpv/DOCS/man/input.rst:749, 37-01-SUMMARY.md:459); GUARD MUTATION for the widened anchors not redone (disclosed); revision round 3 (2026-12-28, same delegation, triggered by the independent verifier's regeneration findings): lines 147 and 149 of skill_text corrected in place (external count 16 → 28 records, source mechanism, #18676 wording), kill evidence for line 118 re-produced and archived, all 17 checks re-run green at HEAD 0b52e76 + uncommitted edits — V-12 / V-12b unchanged (21 / 17)
status: validated
nyquist_compliant: false
wave_0_complete: true
created: "2026-12-27"
---

# Phase 37 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `37-RESEARCH.md` § Validation Architecture（2026-12-27）。纯文档阶段：没有任何 Dart / Flutter 测试被运行（零产品代码）；「测试」= 对 `.claude/skills/mpv-kit-task-router/SKILL.md` 与 git 状态的确定性检查。Per-Task Map 的 Status 列由 executor / verifier 回填。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | 确定性检查：Git Bash + `node` v26.12.1 + `gsd-tools.cjs` 1.25.0 + `git` 2.54.0.windows.1（无单元测试框架——纯文档阶段） |
| **Config file** | none — 检查内联在 `37-01-PLAN.md` 的 `<verify><automated>`（先例 30-01-PLAN.md:153-158） |
| **Quick run command** | V-00…V-08、V-12、V-12b、V-13（见下表；每条单行、在仓库根的 Git Bash 里原样运行） |
| **Full suite command** | Quick run + V-09 + V-10 |
| **Estimated runtime** | ~10 秒 |

**基线事实（VERIFIED · 2026-12-27；首次实测于 HEAD `55a702d`，修订期在 HEAD `d512282` 复测结论不变——V-08 的基线提交钉在 `29a03a9`，三者产品树与保护文件相同）**：`git diff --stat -- packages native .github` 在阶段开始前就**非空**——3 个已跟踪的宿主状态文件 `packages/mpv_kit/.claude/state/runtime-reactive.jsonl`、`packages/mpv_kit_libs/.claude/state/runtime-reactive.jsonl`、`packages/mpv_kit_video/.claude/state/runtime-reactive.jsonl` 已有改动（ZCode 运行时在每个 agent 工作过的目录下持续写 `.claude/state/`），产品目录下另有既有的未跟踪 `.mimosa/` 与 `.claude/` 目录。所以「零产品 diff」检查**必须排除宿主状态**（V-08），否则基线即红。

---

## Sampling Rate

- **After every task commit:** 运行 Quick run（本阶段无逐任务提交——U37-2；采样点 = 任务完成时）
- **After plan wave:** 运行 Full suite
- **Before `/gsd:verify-work`:** Full suite 全绿
- **Max feedback latency:** ~10 秒

---

## 确定性检查（V-00…V-13）

记 `S=.claude/skills/mpv-kit-task-router/SKILL.md`，`T=C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs`（PLAN 命令所用路径；`.claude/gsd-core` 下的同名文件与之字节相同）。PLAN 的 `<verify><automated>` 直接采用，每条配 `<fails_when>`。

| ID | 检查 | 命令 | 通过判据 | fails_when |
|----|------|------|----------|------------|
| V-00 | 文件存在 | `test -f "$S"` | exit 0 | 文件缺失 |
| V-01 | manifest 列出 | `node $T skill-manifest --skills-dir .claude/skills \| node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const m=JSON.parse(s);const e=m.skills.find(x=>x.name==="mpv-kit-task-router");process.exit(e&&e.file_path==="mpv-kit-task-router/SKILL.md"&&e.triggers.length>0?0:1)})'` | exit 0 | `name` / `file_path` 不符或 `triggers` 为空（`TRIGGER when:` 行不在第 0 列） |
| V-02 | frontmatter | `head -3 "$S" \| grep -c '^name: mpv-kit-task-router$'` = 1；`grep -c '^description: ' "$S"` = 1；description 长度 ≤ 1024 | 三项同时成立 | `name` 错、description 多行 / 超长 / 缺失 |
| V-03 | 必备章节 | 对 `Routing Table`、`Gate 1`、`Gate 2`、`Security and Compliance`、`Test Hygiene`、`ROUT-06 Rule`、`Worked Examples`、`Evidence Labels` 各跑 `grep -q "^## .*$h" "$S"` | 8 项全 exit 0 | 任一章节缺失（标题须含英文括注） |
| V-04 | 路由表列与行数 | awk 取 `Routing Table` 标题到下一 `^## ` 之间的行：表头含 `Skill`、`Agent`、`Tool`、`Executor`；以 `\| ` 开头的表行（含表头）≥ 11，即数据行 ≥ 10（定稿 11 行，由 V-13 逐字一致门钉住） | exit 0 | 四列不齐或表行（含表头）不足 11 |
| V-05 | 两道门的内容 | `grep -c 'SUBI-05' "$S"` ≥ 1、`MEM-06`、`MEM-07`、`REL-12`、`ROADMAP.md:749`、`ROADMAP.md:747`、`ROADMAP.md:748`、`Verified facts`（呈报格式英文括注）、`0013-`、`UPSTREAM.md`、`file:line`、`CLAIMED`、`UNVERIFIED` 各 ≥ 1 | 全部成立 | 任一停点 / 阶梯要素 / 标签缺失 |
| V-05b | 安全合规 / 测试卫生 / ROUT-06 锚点 | 对 `python -I`、`License.txt:513`、`127.0.0.1:7897`、`MPV_KIT_LIBMPV_PATH`、`keep-open-pause`、`playback-restart`、`flutter_tools`、`build_or_update_graph_tool`、`stale_graph`、`get_impact_radius_tool`、`scanner_enobufs`、`Recommendation` 各跑 `grep -qF -- "$t" "$S"` | 12 项全命中（n = 12） | n 小于 12：任一安全合规 / 测试卫生 / ROUT-06 锚点缺失 |
| V-06 | 四个样本行 | awk 取 `Worked Examples` 节：以 `\|` 开头的数据行 ≥ 4；`grep -c 'SUBI-01'`、`19022`、`16580`、`18676` 各 ≥ 1 | exit 0 | 样本不足四个或缺少某一探针 |
| V-07 | 未跟踪 | `test "$(git ls-files -- "$S" \| wc -l)" -eq 0`；`git status --porcelain -- "$S" \| grep -q '^??'`；`git diff --cached --name-only \| grep -c 'mpv-kit-task-router'` = 0；`git log --oneline -5 -- .claude/skills` 为空 | 四项同时成立（先例形式 30-01-PLAN.md:157） | 文件被暂存 / 提交，或 `.claude/skills` 出现在提交历史 |
| V-08 | 零产品 diff | `test -z "$(git diff --name-only 29a03a9 -- packages native .github ':(exclude)**/.claude/**')"`；`git status --porcelain -- packages native .github \| grep '^??' \| grep -v -E '(\.mimosa/\|\.claude/)'` 无输出；`test -z "$(git diff --name-only 29a03a9 -- native/patches native/tests .gitignore .claude/CLAUDE.md)"` | 三项同时成立（基线已实测通过） | `packages/`、`native/`、`.github/` 出现非宿主状态改动，或新增产品文件，或 `.gitignore` / 补丁 / golden / `.claude/CLAUDE.md` 被改 |
| V-09 | must_haves 制品 | `node $T query verify.artifacts "<PLAN 路径>"` | `all_passed: true`（`exists` + `min_lines` + `contains`） | 文件缺失或被判 STUB |
| V-10 | 封存门 | `node $T check api-coverage.verify-pre 37 --raw` | `block: false`，且消息为「matrix not required」（而非「overriding N detected signal(s)」） | 检出集成信号且无声明 |
| V-11a / V-11b | 文本检测器（硬门） | `node C:/Users/REDACTED/.zcode/gsd-core/bin/lib/api-coverage.cjs --json < "$S"` 与 `node C:/Users/REDACTED/.zcode/gsd-core/bin/lib/assumption-delta.cjs --json < "$S"`，各接 `node -e` 断言 `detected===false` | 两者 exit 0（`detected:false`） | 检测器输出 `detected` 为 true（Skill 散文触发外部接入 / 假设变更信号）、输出 skipped，或文件读不到导致 JSON 解析抛错 |
| V-12 | 条文行号锚点（ROADMAP） | PLAN 任务 1 verify 第 11 条：`awk 'NR==744 && /^\*\*[^*]+\*\*$/'` 对 `.planning/ROADMAP.md` 非空，且 21 个被引行（:746…:847；修订轮次 2 新增 `ROADMAP.md:774`「不可约地板」）各含其 ASCII 锚点（`awk -v n=行号 'NR==n'` 管道给 `grep -qF`） | exit 0（n = 21；修订轮次 1 及以前 n = 20） | 任一被引行不再含其锚点——行号漂移 |
| V-12b | 条文行号锚点（其他被引文档） | PLAN 任务 1 verify 第 12 条：REQUIREMENTS.md（:22、:23、:164、:182、:183、:188）、`.planning/research/SUMMARY.md`（:10、:153）、`.planning/research/ADVISORY-patch-ladder.md`（:5、:35）、34-08-SUMMARY.md:130、根 `CLAUDE.md:24`、`README.md`（:89、:101）、`native/mpv/DOCS/man/input.rst:2625` 与 `:749`、`37-01-SUMMARY.md:459` 共 17 个被引行各含其 ASCII 锚点（修订轮次 1 由 13 个扩到 15 个：新增 `.planning/REQUIREMENTS.md:164` 裁定 ⑧ 与 `input.rst:2625` 的 `core-idle` 属性语义；修订轮次 2 由 15 个扩到 17 个：新增 `input.rst:749` 须含 `sub-reload`、`37-01-SUMMARY.md:459` 须含实测证据的 sha256 前缀） | exit 0（n = 17；修订轮次 1 在 HEAD `c2dfa1d`、修订轮次 2 / 3 在 HEAD `6fd7846` / `0b52e76`、修订轮次 4 在 HEAD `b96c70d` + 未提交改动现场复跑；扩展后的变异实测未重做） | 任一被引行不再含其锚点——行号漂移 |
| V-13 | 正本逐字一致 | PLAN 任务 1 verify 第 13 条：PLAN `skill_text` 围栏内容（去 CR）与 SKILL.md（去 CR）经 `diff` 无差异，且 SKILL.md 无 BOM、无 CR、末尾恰好一个 LF | exit 0 | 漏行 / 改字 / 改数字、文件缺失、CRLF、BOM、末尾空行或缺换行 |

---

## Per-Task Verification Map

> 来自 37-RESEARCH.md § Validation Architecture 的需求 → 检查映射；Status 列由 executor / verifier 回填。
>
> 回填记录（validate-phase 审计，2026-12-28）：执行器按 U37-2 只把原始输出留在 `37-01-SUMMARY.md`「硬门留痕」、未改本文件；审计在 HEAD `ebc0f70` 把 PLAN 的 17 条 `<automated>` 命令原样复跑一遍——V-00 / V-01 / V-02 / V-03 / V-04 / V-05 / V-05b / V-06 / V-11a / V-11b / V-12 / V-12b / V-13 / V-07 / V-08 / V-09 / V-10 全部 exit 0（跟踪提交 `5f469d9` 与需求标记提交 `ebc0f70` 之后，行号锚点门仍绿）。缺口判定：U37-2、U37-5 COVERED；ROUT-01…06 PARTIAL——结构面由确定性检查覆盖，语义面（路由去向是否合理 / 门的话是否与条文一致 / 合规与卫生条目有无遗漏 / 样本行是否与 Phase 38 一致）无法写成检查，按 U37-6 留待阶段末 UAT，不生成测试（生成不出来；且会违反本阶段零额外文件的约束）。

| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| ROUT-01 | 路由表 = 任务类型 → skill + agent + 工具 + **执行者**；子 agent 是否持有 MCP 工具不得假定（需 MCP 的步骤执行者 = 编排者） | 确定性检查 | V-01、V-03（Routing Table）、V-04 | manifest 列出该 skill；四列齐全、≥ 10 类任务 | 本机 | ✅ | ✅ green（自动检查，2026-12-28 现场复跑）· 人工对照 pending（见 Manual-Only） |
| ROUT-02 | 门 1「关键技术细节必须提问」：四个停点 + 呈报格式（问题 / 已核实事实 / 可选方案与后果 / 建议） | 确定性检查 + 人工条文对照 | V-03（Gate 1）、V-05 | 四停点 + 四段格式齐全且逐字一致 | 本机 | ❌ | ⬜ pending |
| ROUT-03 | 门 2「先验证再修」：复现探针 → 命中才修 → VERIFIED / CLAIMED / UNVERIFIED → `file:line` | 确定性检查 + 人工流程走查 | V-03（Gate 2）、V-05 | 探针 / 命中才修 / 三档标签 / file:line / 阶梯 / 启动日复核齐全 | 本机 | ❌ | ⬜ pending |
| ROUT-04 | 安全与合规路由：许可证（PotPlayer 禁止逆向）/ 脚本审查 + `python -I` / 隔离目录只读 / Mimosa 结论不完整不宣称安全 / `gh` 经代理 | 确定性检查 + 人工条文对照 | V-03（Security and Compliance）、V-05b | 五项齐全 | 本机 | ❌ | ⬜ pending |
| ROUT-05 | 测试卫生路由：真实 bundle / keep-open EOF pause 规避 / 字幕断言用属性值 / 失败 integration test 后清理挂起进程 | 确定性检查 + 人工条文对照 | V-03（Test Hygiene）、V-05、V-05b | 四项齐全；未实测项标 UNVERIFIED | 本机 | ❌ | ⬜ pending |
| ROUT-06 | ROUT-06 规则（每个阶段计划含「路由」行 + 改动前 code-review-graph 影响面查询留痕，含两条附则）+ 四个 Phase 38 样本行 | 确定性检查 + 人工样本对照 | V-03（ROUT-06 Rule、Worked Examples）、V-06 | 规则 + 两条附则 + 四个样本行 | 本机 | ❌ | ⬜ pending |
| U37-2 | Skill 保留本地、不入库（用户裁定 2026-12-27） | 确定性检查 | V-07 | 未跟踪、未暂存、`.claude/skills` 无提交历史 | 本机 | — | ✅ green（2026-12-28 现场复跑） |
| U37-5 | 零产品代码改动（`packages/`、`native/`、`.github/`） | 确定性检查 | V-08 | 排除宿主状态后零 diff | 本机 | — | ✅ green（2026-12-28 现场复跑） |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- 无 —— 现有基础设施（`git` / `node` / `gsd-tools.cjs` 与仓库文件）覆盖本阶段全部需求；不需要任何测试框架或夹具。

*Existing infrastructure covers all phase requirements.*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| 路由表每类任务都写明 skill + agent + 工具 + **执行者**，且执行者与 37-RESEARCH §Q1 的工具事实一致 | ROUT-01 | 语义正确性（路由去向是否合理）无法 grep | 逐行核对：凡需 MCP 的行执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试 |
| 门 1 清单 = 四个停点 + 四段呈报格式，逐字与 ROUT-02 / ROADMAP.md:749 一致 | ROUT-02 | 条文一致性需人读 | 对照 REQUIREMENTS.md:174 与 ROADMAP.md:747-749 逐条核对 |
| 门 2 清单可照着执行（探针 → 命中才修 → 三档标签 → `file:line` → 启动日复核 → 阶梯留证） | ROUT-03 | 流程可执行性需人判断 | 拿 Phase 38 的 #19022 样本走一遍 |
| 安全合规五项与测试卫生四项无遗漏、无与 ROUT-04 / ROUT-05 相悖的表述 | ROUT-04, ROUT-05 | 条文一致性 | 对照 REQUIREMENTS.md:176-177 |
| 四个样本行与 Phase 38 的需求一致，停点列正确 | ROUT-06、SC5 | 需结合上下文判断 | 对照 ROADMAP.md:828-829（Success Criteria 1–2）与 :839-848（阶段注意全组；行号按 HEAD `d512282` 复测） |
| `description` 能让 agent 在正确时机加载 | ROUT-01 | 触发是模型判断 | 看 manifest 输出的前 250 字符是否含「何时用」 |
| Phase 38 起每个 PLAN 含「路由」行且带 `<read_first>` | ROUT-06 | 属未来阶段 | 在 Phase 38 规划时复核（本阶段只能留规则 + 样本；不计入本阶段的人工审阅） |

---

## Sampling Matrix（需求 → 检查 → 通过判据）

| 需求 | 确定性检查 | 人工 | 通过判据 |
|------|-----------|------|----------|
| ROUT-01 | V-01、V-03（Routing Table）、V-04 | 路由表逐行 | manifest 列出；四列齐全、≥10 类任务；执行者列与工具事实一致 |
| ROUT-02 | V-03（Gate 1）、V-05 | 条文对照 | 四停点 + 四段格式齐全且逐字一致 |
| ROUT-03 | V-03（Gate 2）、V-05 | 流程走查 | 探针 / 命中才修 / 三档标签 / file:line / 阶梯 / 启动日复核齐全 |
| ROUT-04 | V-03（Security and Compliance）、V-05b | 条文对照 | 五项齐全 |
| ROUT-05 | V-03（Test Hygiene）、V-05、V-05b | 条文对照 + UNVERIFIED 标注诚实 | 四项齐全；未实测项标 UNVERIFIED |
| ROUT-06 | V-03（ROUT-06 Rule、Worked Examples）、V-06 | 样本行对照 | 规则 + 两条附则 + 四个样本行 |
| U37-2（不提交） | V-07 | — | 未跟踪、未暂存、无提交历史 |
| U37-5（零产品 diff） | V-08 | — | 排除宿主状态后零 diff |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies（任务 1：13 条；任务 2：4 条 + 复跑 3 条）
- [x] Sampling continuity: no 3 consecutive tasks without automated verify（共 2 个任务，都有）
- [x] Wave 0 covers all MISSING references（无 MISSING 引用——Wave 0 为空）
- [x] No watch-mode flags
- [x] Feedback latency < 10s（17 条现场复跑合计数秒）
- [ ] `nyquist_compliant: true` set in frontmatter（未置 true——由 `validate-phase` 在人工项登记后判定；本阶段 6 项人工审阅——上表第 7 行属 Phase 38 事项，不计入——结论为 **VALIDATED (PARTIAL)**——纯文档阶段的正常形态）

**Approval:** validated (PARTIAL) —— 2026-12-28，validate-phase §6（自动模式下的钩子派发；人工项按 U37-6 留待阶段末 UAT，未自动生成测试）。

## Validation Audit 2026-12-27

| Metric | Count |
|---|---|
| Gaps found | 6 |
| Resolved | 0 |
| Escalated | 6 |
