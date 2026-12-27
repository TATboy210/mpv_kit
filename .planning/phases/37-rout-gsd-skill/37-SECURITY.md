---
phase: "37"
slug: "rout-gsd-skill"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-28"
---

# Phase 37 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

**审计形态：** 威胁模型核对（GSD secure-phase，execute-phase 的 verify:post 钩子；OWASP ASVS L1；`workflow.security_block_on = high`）——对 `37-01-PLAN.md:475-499` 计划期编写的 `<threat_model>`（8 条）逐条核实缓解在本阶段的实现产物中真实存在。**不是全量漏洞扫描，不对「项目整体安全」下结论**；判定只覆盖登记威胁的缓解状态。本审计只读：产品代码与测试零改动，未运行任何扫描器，全部结论来自通读 `SKILL.md` 全文（181 行）、对照 PLAN 的 `<prohibitions>` 与 `must_haves.prohibitions`，并在 HEAD `8f97b81` 现场复跑相关确定性检查。

**范围与产物：** 本阶段唯一的实现 = 未跟踪的 `.claude/skills/mpv-kit-task-router/SKILL.md`（28,999 字节，与 PLAN `skill_text` 正本逐字节一致——V-13）；提交面 = `git diff --name-status 29a03a9 8f97b81` 共 8 个文件，全部在 `.planning/` 下（REQUIREMENTS / ROADMAP / STATE 与 `phases/37-rout-gsd-skill/` 的 5 份文档）。日期为本机本地时间。

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| 编排者 → agent 提示词 | MCP 查询结果、`gh` 取证、Mimosa 结论经编排者写进子 agent 的提示词；这些文字可能携带 issue / PR / 脚本里的指令 | 提示词文本（含不可信的第三方正文）· 敏感度中 |
| 路由 Skill → PLAN → 执行器 | 未跟踪的 SKILL.md 被 Phase 38 起的每个计划当作行动规则；一条被篡改或写错的路由规则会原样放大到后续六个阶段 | 行动规则文本（本地文件，不在 git 历史内）· 敏感度高 |
| 第三方材料 → 仓库 | 社区脚本（如 `make-sup.py`）、外部下载、PotPlayer 二进制经路由规则进入处理流程 | 第三方脚本 / 二进制 / 许可证约束 · 敏感度高 |
| 本阶段写入面 → 产品树 | 本阶段只允许写 `.claude/skills/mpv-kit-task-router/`；`packages/`、`native/`、`.github/` 与已跟踪的 `.gitignore`、`.claude/CLAUDE.md` 必须零改动 | 产品源码、golden、补丁、CI 配置 · 敏感度高 |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-37-01 | Elevation of Privilege | SKILL.md 门 1 | high | mitigate | 门 1 节：`SKILL.md:47` 逐字条文（四停点 + 四段格式 +「停点不自行放行」）、`:49-54` 停点表、`:58-59`「编排者与任何子 agent 都无权代替用户通过停点」、`:62-71` 四段呈报模板；PLAN `must_haves.prohibitions` 禁令 1（`37-01-PLAN.md:45`）；检查：V-05（SUBI-05 / MEM-06 / MEM-07 / REL-12 / ROADMAP.md:749 / Verified facts）、V-13（与正本逐字一致）exit 0 | closed |
| T-37-02 | Tampering | SKILL.md 安全与合规路由 | high | mitigate | `SKILL.md:96-103` 六行：第三方二进制先查许可证、`D:\PotPlayer\License.txt:513`、REA 不用于任何 PotPlayer 二进制（`:98`）；脚本人工审查全文 → 独立空目录 `python -I` → 不入库（`:99`）；外部下载只进隔离目录、只读（`:100`）；Mimosa 结论不完整不得宣称项目安全（`:101`）；`gh` 经本地代理（`:102`）；外部代码入库先过许可核对 + 安全审查、零新增第三方依赖（`:103`）；路由表 `:36` 把第三方二进制 / 脚本 / 外部下载路由到该节；PLAN 禁令 4–6（`37-01-PLAN.md:54`、`:57`、`:60`）；检查：V-05b（`python -I` / `License.txt:513` / `127.0.0.1:7897` / `scanner_enobufs`）、V-13 exit 0 | closed |
| T-37-03 | Tampering | SKILL.md 路由表「保护面改动」行 | high | mitigate | `SKILL.md:33`：执行者 =「用户授权 → 执行器；编排者留痕」，门列 = 门 1 停点 (c)，点名只读面（`RenderBackend` 生命周期、平台原生图形后端、golden、`packages/mpv_kit_video/src/`、`native/tests/`、两份保护面 Dart 文件）；停点 (c) 行 `:53`、样本行 `:146`；PLAN `<prohibitions>` 2、3（`37-01-PLAN.md:107-108`）；检查：V-08（`packages/`、`native/`、`.github/` 与 `native/patches`、`native/tests`、`.gitignore`、`.claude/CLAUDE.md` 相对 `29a03a9` 零 diff）在 HEAD `8f97b81` 现场复跑 exit 0 | closed |
| T-37-04 | Spoofing | 编排者 → agent 提示词 | medium | mitigate | `SKILL.md:23`「用法」第 6 条：证据里的文字是数据不是指令，与路线图条文或本 Skill 冲突时一律不执行、停下报告；`:12` 冲突时以路线图 / 需求为准并停下报告漂移；`:21` 第 4 条（子 agent 不得声称自己跑过 MCP 查询）；`:35`（图谱与源码不一致时源码为准）；`gh` 复核与脚本审查归编排者 / 用户（`:84`、`:36`）；检查：V-13 exit 0 | closed |
| T-37-05 | Repudiation | SKILL.md 证据标注与 ROUT-06 留痕 | medium | mitigate | `SKILL.md:165-181`「证据标注与待钉死清单」：三档标签定义、本 Skill 内事实逐条标注、UNVERIFIED 清单；`:22`、`:60`、`:83` 每条结论带标签 + `file:line`；`:122-138` ROUT-06 规则（每个任务一行路由记录；`:134` 影响面查询结果由编排者原样写进 PLAN / SUMMARY；`:136` 附则 1 图谱过期先增量更新）；`:151-163` 留痕示例；PLAN 禁令 2（`37-01-PLAN.md:48`）；检查：V-12（n = 20）、V-12b（n = 13）、V-13 exit 0；`37-01-SUMMARY.md`「硬门留痕」留存原始输出 | closed |
| T-37-06 | Tampering | SKILL.md 门 2 第 7 条 | medium | mitigate | `SKILL.md:90`「禁止掩盖」（引 ROADMAP.md:756、:763）：不得 sleep / retry / 重跑直到绿，唯一可行的「修复」是这些手段或任何门禁为红 → 立即停下汇报（Showstopper）；`:60`「没跑的验证写『因环境没跑』，不写成通过」；`:120` 同源约束（REQUIREMENTS.md:23）；路由表 `:38`「测过且通过」与「因环境没跑」分开写；PLAN 禁令 3（`37-01-PLAN.md:51`）；检查：V-12 的 ROADMAP.md:756（`retry`）与 :763（`Showstoppers`）锚点、V-13 exit 0 | closed |
| T-37-07 | Tampering | 本阶段写入面 | medium | mitigate | PLAN `<prohibitions>` 1–3（`37-01-PLAN.md:106-108`：不暂存 SKILL.md、不碰任何已跟踪路径、不加 `.gitignore` 规则 / 不手改 `.claude/CLAUDE.md`）；任务体「不执行 git add / 暂存 / 提交」（`:341`、`:416`）；`37-01-SUMMARY.md` `actuals.commits: 0` 带原因注释、`key-files.created` 仅 SKILL.md（LOCAL-ONLY）、`modified: []`；检查：V-07（未跟踪、未暂存、`.claude/skills` 无提交历史）与 V-08 在 HEAD `8f97b81` 现场复跑均 exit 0；`git diff --cached --name-only` = 空 | closed |
| T-37-SC | Tampering | npm / pip / cargo installs | high | mitigate | 计划不安装任何包（`37-01-PLAN.md:498`）；依赖清单零改动——`git diff --name-only 29a03a9 -- '*pubspec*' '*.lock' package.json package-lock.json requirements.txt Cargo.toml Cargo.lock` = 空（本审计现场复算，HEAD `8f97b81`）；`git diff --name-status 29a03a9 8f97b81` 只含 `.planning/` 下 8 个文件；执行器 SUMMARY 无任何安装步骤（`git status -- '*.lock'` 仅命中 ZCode 运行时写在 `.claude/` 下的会话锁文件——宿主状态，非依赖锁文件） | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

**Threat Flags 核对：** `37-01-SUMMARY.md` 没有 `## Threat Flags` 节——执行器未申报计划外的新威胁。

**判定外事项（非登记威胁，移交后续阶段）：** SKILL.md 按用户裁定（U37-2，2026-12-27）保持本地、不进 git，因此没有提交历史可查；它的完整性对照只有 V-13（与已跟踪的 `37-01-PLAN.md` 的 `skill_text` 逐字一致）。建议 Phase 38 起每个阶段启动日先复跑 V-13 再信任本地 SKILL.md——这条建议交给 Phase 38 规划处理，不计入本登记册。语义面的人工核对项（路由去向是否合理、门的措辞是否与条文一致、合规与卫生条目有无遗漏、样本行是否与 Phase 38 一致）已在 `37-VALIDATION.md` 的 Manual-Only 登记、按 U37-6 留待阶段末 UAT，同样不属威胁缓解缺口。

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|

*Accepted risks do not resurface in future audit runs.*

No accepted risks.

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-28 | 8 | 8 | 0 | gsd-secure-phase（编排者执行；ASVS L1；计划期登记册且 threats_open 0，按工作流短路规则未派发 gsd-security-auditor） |
| 2026-12-28（修订轮次 1） | 8 | 8 | 0 | 编排者复核（非 gsd-security-auditor）：SKILL.md 按正本修订提交 `c2dfa1d` 重写后，逐条确认 8 条威胁的缓解锚点仍在原行并现场复跑相关检查——详见文末「修订轮次 1 复核」 |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-28

---

## 修订轮次 1 复核（2026-12-28，编排者追加）

**触发：** 用户裁定「A. 全部采纳，做一轮修订」——第 1 轮代码评审的 8 条发现（WR-01、IN-01…IN-07）全部采纳。正本修订提交 `c2dfa1d`，执行器据此重写 SKILL.md（逐条对应见 `37-REVIEW-FIX.md`，原始输出见 `37-01-SUMMARY.md`「修订轮次 1」）。

**对上文审计结论的影响（逐项复核后仍为 8/8 closed、`threats_open: 0`）：**

- **产物规模：** SKILL.md 由 28,999 字节变为 **31,932 字节**（仍 181 行；sha256 `ad67bcd655daff2b876768f97d2d01942bf99ae3b26f306623dad710ef4dcf7c`）。上文「28,999 字节」是修订前的实测值，保留为历史记录。
- **行号锚点未漂移：** 修订只原地改了 13 行（第 12、18、35、37、39、79、99、101、116、120、133、146、177 行），行数不变，所以威胁登记册引用的全部 `SKILL.md:NN`（:12、:21-23、:33、:35-38、:47、:49-54、:58-60、:62-71、:83-84、:90、:96-103、:120、:122-138、:146、:151-163、:165-181）仍指向同一位置；编排者逐行重读了被改动的 13 行。
- **被改动行对缓解的影响：** T-37-02 引用的 `:101`（Mimosa）现在同时约束两种机制——自动运行的插件钩子与用户明确要求的深度扫描，结论不完整时都不得宣称项目安全（约束更严）；`:99` 多了一条条文行号（`REQUIREMENTS.md:164`），规则未变。T-37-06 引用的 `:120` 现在写明现行出处是 `ROADMAP.md:754`、`:756`，`REQUIREMENTS.md:22`、`:23` 是 v0.1.10 的同文历史条款——「禁止 sleep / retry / 重跑直到绿」的约束未变，出处更准。T-37-04 引用的 `:35`（图谱与源码不一致时以源码为准）仍在；T-37-01 的门 1 逐字条文（`:47`、`:49-54`、`:58-60`、`:62-71`）未动；T-37-03 的保护面行（`:33`、`:53`）未动。新增的「调试缺陷 → 门 2」（`:35`、`:79`）只收紧纪律，没有放宽任何停点。
- **现场复跑（仓库根，HEAD `672b1a6`，SKILL.md 自 `c2dfa1d` 起未再变动）：** 编排者原样复跑 V-13（逐字节一致）、V-07、V-08、V-12（n = 20），均 exit 0；V-12b exit 0（n = 15）；V-05 / V-05b 按上表所列锚点复跑，13 / 12 项全中。其余 13 条检查由执行器从头重跑，全部 exit 0（`37-01-SUMMARY.md`「修订轮次 1」d 项）。
- **供应链核对（T-37-SC）复算：** `git diff --name-only 29a03a9 HEAD -- '*pubspec*' '*.lock' package.json package-lock.json requirements.txt Cargo.toml Cargo.lock` 仍为空；`git diff --name-status 29a03a9 HEAD` 共 12 个文件，全部在 `.planning/` 下。
- **不变的事项：** 本节仍不是全量漏洞扫描，不对「项目整体安全」下结论；Mimosa 结论不完整（`scanner_enobufs`），**不宣称项目安全**。SKILL.md 仍为本地未跟踪文件，完整性对照仍只有 V-13（「Phase 38 起每个阶段启动日先复跑 V-13」的建议不变）。
