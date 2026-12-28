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
| T-37-05 | Repudiation | SKILL.md 证据标注与 ROUT-06 留痕 | medium | mitigate | `SKILL.md:165-181`「证据标注与待钉死清单」：三档标签定义、本 Skill 内事实逐条标注、UNVERIFIED 清单；`:22`、`:60`、`:83` 每条结论带标签 + `file:line`；`:122-138` ROUT-06 规则（每个任务一行路由记录；`:134` 影响面查询结果由编排者原样写进 PLAN / SUMMARY；`:136` 附则 1 图谱过期先增量更新）；`:151-163` 留痕示例；PLAN 禁令 2（`37-01-PLAN.md:48`）；检查：V-12（n = 21）、V-12b（n = 17）〔轮次 3 更正：原写 n = 20 / 13，是修订前的锚点数〕、V-13 exit 0；`37-01-SUMMARY.md`「硬门留痕」留存原始输出 | closed |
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

---

## 修订轮次 2 复核（2026-12-28，编排者追加）

**触发：** 用户 2026-12-28 原话「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」——编排者自查自决：采纳第 2 轮代码评审的 3 条发现（IN-08、IN-09、IN-10；评审提交 `3a724cc`），并用真实 bundle 实测把若干前提升档。正本修订提交 `6fd7846`，逐条对应见 `37-REVIEW-FIX.md` 文末，原始输出与实测结论表见 `37-01-SUMMARY.md`「修订轮次 2」。没有做第 3 轮独立代码评审（如实记录；阶段末的 gsd-verifier 复核是另一道独立检查）。

**对上文审计结论的影响（逐项复核后仍为 8/8 closed、`threats_open: 0`）：**

- **产物规模：** SKILL.md 由 31,932 字节变为 **35,991 字节**（仍 181 行；sha256 `cac6df111c04fc390a3aade50be41cd89064c1a19a308f35191be1dbacdff658`；V-13 与正本逐字节一致）。上文两处字节数是各自修订前的实测值，保留为历史记录。
- **行号锚点未漂移：** 修订只原地改了 11 行（第 27、40、115、116、117、118、147、149、177、178、179 行），行数不变。威胁登记册引用的 `SKILL.md:NN` 里，只有 T-37-05 的区间 `:165-181` 覆盖了被改的第 177-179 行；其余引用行（:12、:21-23、:33、:35-38、:47、:49-54、:58-60、:62-71、:83-84、:90、:96-103、:120、:122-138、:146、:151-163）本轮一字未动。
- **被改动行对缓解的影响：**
  - **T-37-05（`:177-179` 证据清单）：** 三档标签的定义未动。`:177` 的 VERIFIED 清单新增 2026-12-28 的实测项，每项写明实测来源，原始输出与 sha256 留在已跟踪的 `37-01-SUMMARY.md:459`（由 V-12b 钉住——该行须含证据的 sha256 前缀）；`:178` 把 `general-purpose` 子 agent 的工具集从 UNVERIFIED 移到 CLAIMED（来源 = 编排者观察 Agent 注册表）；`:179` 的 UNVERIFIED 清单收窄为 3 项（#16580 的观测点、HARD 更新选项清单、内存测量命令）。升档只发生在有留证处，没有留证的仍是 CLAIMED / UNVERIFIED——方向是更严，不是放宽。
  - **`:27`（路由表前言）：** 新增「「门」列总则」，把门 2 对一切改动的适用写成明文（IN-08）；同一点明本机 Mimosa 插件钩子自动运行、不归谁调用，与 T-37-02 的 `:101`、T-37-04 的 `:21` 口径一致。
  - **`:40`（内存 / 性能测量行）：** 工具列由「只有指标」改为明写「测量命令【UNVERIFIED · … Phase 41 计划钉死】」（IN-10），与 T-37-06「没跑的验证不写成通过」同向。
  - **`:115-118`（测试卫生 4 行）、`:147`、`:149`（示例行 2、4）：** 实测过的事实升为 VERIFIED；`:116` 的断言配方仍标 CLAIMED，`:149` 当时写的是位图字幕的 `sub-reload`「每次 seek 后都要重载」〔轮次 3 更正：该句强于证据，已改为实测事实 + 处置假设〕。没有任何停点或门的措辞被放宽。
- **现场复跑（仓库根，HEAD `6fd7846`，SKILL.md 自正本提交起未再变动）：** 编排者从 PLAN 的 `<automated>` 标签原样取出 17 条命令逐条执行，全部 exit 0——V-12（n = 21，比修订轮次 1 多 1 个锚点 `ROADMAP.md:774`）、V-12b（n = 17，多 2 个锚点 `native/mpv/DOCS/man/input.rst:749`、`37-01-SUMMARY.md:459`）、V-13（逐字节一致）。V-12 / V-12b 扩展后的变异实测（GUARD MUTATION）没有重做（如实记录）。
- **供应链核对（T-37-SC）复算：** `git diff --name-only 29a03a9 HEAD -- '*pubspec*' '*.lock' package.json package-lock.json requirements.txt Cargo.toml Cargo.lock` 仍为空；`git diff --name-status 29a03a9 HEAD` 共 17 个文件，全部在 `.planning/` 下（Phase 37 的 14 份文档 + Phase 38 已提交的 3 份研究 / 验证 / 模式文档）；工作区没有任何依赖清单改动。
- **本轮新增的第三方二进制（记录在案，不属登记威胁的缓解缺口）：** 为执行用户对 U-C 的决定（2026-12-28「U-A、U-B、U-C 这部分按照你推荐的来吧」= 便携版 ffmpeg 装在仓库外的隔离目录、本地造内嵌字幕样本），编排者下载了 BtbN/FFmpeg-Builds 的 `ffmpeg-n8.1-latest-win64-lgpl-8.1.zip`（171,419,402 字节，sha256 `eec1c2bc…` 与该 release 自带的 `checksums.sha256` 一致——**这只是与发布方自己的校验清单比对，不是签名验证**），解压到仓库之外的隔离目录 `D:\mpv_kit-tools\ffmpeg-btbn\`。核对结果：LGPL v3 构建（配置含 `--enable-version3`，不含 `--enable-gpl` / `--enable-nonfree`；压缩包内有 `LICENSE.txt`）；未加入 PATH、未入库（`git ls-files` 查无该路径）、未进任何依赖清单；只在隔离目录内执行（符合 `SKILL.md:100`「不在隔离目录外执行任何下载物」），输入是合成画面 + 正弦音频 + 编排者自写的字幕，输出全部落在被 `.gitignore:12` 忽略的 `.planning/tmp/p38/`。它不属于产品，也不改变 `packages/mpv_kit_libs` 捆绑的 ffmpeg。残余风险：GitHub Release 的二进制没有签名，可信度取决于发布方的信誉——如用户不希望本机保留该工具，删除整个目录即可，仓库不受影响。
- **不变的事项：** 本节仍不是全量漏洞扫描，不对「项目整体安全」下结论；Mimosa 结论不完整（`scanner_enobufs`），**不宣称项目安全**。SKILL.md 仍为本地未跟踪文件，完整性对照仍只有 V-13（「Phase 38 起每个阶段启动日先复跑 V-13」的建议不变）。

---

## 修订轮次 3 复核（2026-12-28，编排者追加）

**触发：** 独立验证者（`gsd-verifier`，派发目录 `.planning/tmp/p37/verify-r2/`）重新生成目标验证报告时指出轮次 2 的三处 Skill 文字与原始证据不符（计数、清理命令留证、措辞）。授权同轮次 2（用户原话「还是你自己来决定吧，你自己检查自己优化」）。编排者回原始输出逐条核对后改了第 147、149 两行（正本与 SKILL.md 同步，3 对 Edit），并为第 118 行补留两份 kill 输出。逐条见 `37-01-SUMMARY.md`「修订轮次 3」与 `37-REVIEW-FIX.md` 文末（VF-1…VF-5）。

**对上文审计结论的影响（逐项复核后仍为 8/8 closed、`threats_open: 0`）：**

- **产物规模：** SKILL.md 由 35,991 字节变为 **36,329 字节**（仍 181 行；sha256 `a3df2ff6c3ff215b6012b484ea68b3fd022c8c86a9907b6c8837e8a82ff79540`；V-13 与正本逐字节一致）。上文各处字节数是各自修订前的实测值，保留为历史记录。
- **行号锚点未漂移：** 只原地改了第 147、149 行。威胁登记册引用的 `SKILL.md:NN` 没有覆盖这两行（`:146` 与 `:151-163` 之间的行未被引用）。
- **被改动行对缓解的影响：** 两行都是示例路由行（Worked Examples），不承载任何停点、门或合规规则的文本——T-37-01 的门 1 条文、T-37-02 的六行合规、T-37-03 的保护面行、T-37-06 的禁止掩盖均未动。T-37-05（证据标注的诚实性）受影响的方向是**更准**：一处计数改成与原始输出逐条可数一致，一处结论降为「实测事实 + 处置假设」，一处源码机制写准——VERIFIED 标签现在只在有留存证据处使用。
- **新增的本地操作（记录在案）：** 为第 118 行补证据时，编排者在本机启动了 6 个只睡眠的假 `dart` 进程（`sleeper.dart`，位于 git-ignored 临时目录），全部按 Skill 写的两条清理命令杀掉，事后本机 dart 族进程数回到启动前的 15；两份原始输出（`u14-rerun-20261228.out`、`u14-taskkill-20261228.out`）如实保留了一次编排者临时命令的失败（ID 列表尾逗号），该命令不是 Skill 的配方。没有安装任何包，没有下载任何东西，没有改动任何已跟踪文件之外的产品路径。
- **现场复跑（仓库根，HEAD `0b52e76` + 未提交改动）：** 17 条命令全部 exit 0（V-12 n = 21、V-12b n = 17、V-13 逐字节一致）。
- **治理面（如实）：** PLAN prohibition 2 与 truth ROUT-05 / U37-5 在提交 `6fd7846` 由编排者本人放宽为「实测留证后可升 VERIFIED」，依据是用户的上述授权；本轮的处置原则（能补证据的补证据，补不了的把文字改回证据支持的范围）即按该授权执行〔轮次 4 更正：写这句时 `37-UAT.md` 尚未填写；实际的代为裁定在轮次 4 填进该文件（第 1–9 项），见下文「修订轮次 4 复核」〕。SKILL.md 仍为本地未跟踪文件，完整性对照仍只有 V-13。
- **不变的事项：** 本节仍不是全量漏洞扫描，不对「项目整体安全」下结论；Mimosa 结论不完整（`scanner_enobufs`），**不宣称项目安全**。

---

## 修订轮次 4 复核（2026-12-28，编排者追加）

**触发：** 独立验证者第 3 次重新生成目标验证报告（`gsd-verifier`，派发目录 `.planning/tmp/p37/verify-r3/`，HEAD `b96c70d`）指出轮次 3 之后 Skill 内部仍有 3 处不一致（第 177 行源码区间未同步、第 178 行 CLAIMED 残留、第 149 行把中性读数并列作证据）与 3 处支持文档的不一致。授权同轮次 2。编排者逐条回原始输出 / 源码核对后改了第 149、177、178 三行（正本与 SKILL.md 同步，4 对 Edit）。逐条见 `37-01-SUMMARY.md`「修订轮次 4」与 `37-REVIEW-FIX.md` 文末（VF-6…VF-10）。

**对上文审计结论的影响（逐项复核后仍为 8/8 closed、`threats_open: 0`）：**

- **产物规模：** SKILL.md 由 36,329 字节变为 **36,514 字节**（仍 181 行；sha256 `9d10eb215606d02bad8c17209cd81f9f56b364b93715e797eca723433f9931f6`；V-13 与正本逐字节一致）。上文各处字节数是各自修订前的实测值，保留为历史记录。
- **行号锚点：** 威胁登记册引用的 `SKILL.md:NN` 为 `:23`、`:33`、`:47`、`:90`、`:96-103`、`:100`、`:165-181`。本轮改动的第 177、178 两行**落在 T-37-05 所引的 `:165-181`（「证据标注与待钉死清单」节）之内**，第 149 行不在任何被引区间内。
- **被改动行对缓解的影响：** 第 177 行 = 同步一处源码区间并补全一处钩子配置文件的引用区间；第 178 行 = 从 CLAIMED 清单删去一项已按实测升为 VERIFIED 的事实；第 149 行 = 示例路由行 4（#18676），只改证据措辞，停点 (a) 与「不带 PR #18911」的条文一字未动。三处都不承载停点、门或合规规则的文本——T-37-01 的门 1 条文、T-37-02 的六行合规、T-37-03 的保护面行、T-37-06 的禁止掩盖均未动。T-37-05（证据标注的诚实性）受影响的方向是**更一致**：同一事实不再同时落在两档，同一机制的两处引用相同。本轮没有新增任何本地操作（没有启动进程、安装包或下载）。
- **现场复跑（仓库根，HEAD `b96c70d` + 未提交改动）：** 17 条命令全部 exit 0（V-12 n = 21、V-12b n = 17、V-13 逐字节一致）。
- **治理面（如实）：** PLAN prohibition 2 与 truth ROUT-05 / U37-5 在提交 `6fd7846` 的放宽，本轮由编排者按用户 2026-12-28 的明确授权（原话「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」）在 `37-UAT.md` 第 7、8 项里代为裁定并写明依据；被约束方改写约束文本这一事实如实留在台面上，用户随时可推翻。SKILL.md 仍为本地未跟踪文件，完整性对照仍只有 V-13。
- **不变的事项：** 本节仍不是全量漏洞扫描，不对「项目整体安全」下结论；Mimosa 结论不完整（`scanner_enobufs`），**不宣称项目安全**。
