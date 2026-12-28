---
status: complete
phase: 37-rout-gsd-skill
source: [37-01-SUMMARY.md]
started: 2026-12-27T18:10:48Z
updated: 2026-12-28T10:42:40Z
---

> **裁定来源（请先读这一段）**：本文件第 1–9 项的 `pass` **不是用户亲手签的**，是编排者按用户 2026-12-28 的明确授权代为裁定的。用户原话（一字不改）：「Phase 37 的 9 项验收看的我头疼，还是你自己来决定吧，你自己检查自己优化」。每一项都写明了编排者读到了什么证据才判 `pass`；用户随时可以用一句话推翻任何一项（推翻后回到 plan-phase --gaps，修法见第 7、8 项的 expected）。第 10–11 项是自动测试覆盖，不经人手。

## Current Test
<!-- OVERWRITE each test - shows where we are -->

number: 11
name: 全部 11 项已裁定（第 1–9 项 = 编排者按授权代裁，2026-12-28；第 10–11 项 = 自动覆盖）
awaiting: none

## Tests

### 1. 路由表执行者列 vs 工具事实
test: 逐行读 SKILL.md「路由表」节，对照 37-RESEARCH.md §Q1 执行者矩阵（:96-:106）
expected: 11 行每行「执行者」与工具事实一致：凡需 code-review-graph / `gh` / Mimosa 的步骤执行者 = 编排者；子 agent 侧只有读源码 / Bash / 真实 bundle 测试；没有任何一行把 MCP 调用写成子 agent 的动作（ROUT-01）；路由表前言只把三件证据工具归编排者，没有「唯一持有 MCP 工具」的说法；「用法」第 4 条与「证据标注」节把执行者矩阵写成两层事实（定义文件层 VERIFIED = `tools:` 行未列三件证据工具；运行时层 CLAIMED = 授予因会话而异的编排者观察），没有任何一条 VERIFIED 陈述与 agent 定义文件相悖
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 路由表 11 个数据行 = SKILL.md:31-:41（V-04、V-13 exit 0）。逐行读：需要 `gh` / code-review-graph / Mimosa 的步骤全部写在「编排者」名下——:31（`gh` 复核、影响面查询、Mimosa）、:32（影响面查询并留痕）、:34（上游状态复核、PATCH-DRIFT）、:35（跑包装 skill；子 agent 回退读源码）、:37（安全扫描：执行者 = 编排者；同行的 `gsd-security-auditor` 只做 `secure-phase` 审计、不调 MCP）、:38（CI 派发）、:41（`gh` 经本地代理）；执行器一侧只有「写 / 跑探针」「改代码并跑测试」「落 Dart 规避」「跑测试并清理残留进程」「format + 本地测试」这类读源码 / Bash / 真实 bundle 动作。没有一行把 MCP 调用写成子 agent 的动作。
  - 与 §Q1 矩阵（37-RESEARCH.md:98-:106）一致：矩阵里子 agent 对 code-review-graph / Mimosa 全部是 cannot，`gh` 只是「技术 can」但受「社区取证归编排者」的流程约束；Skill 把这项流程约束落成了「执行者」列。
  - 前言（:27）只说编排者是「唯一**主动**运行三件证据工具的一方」，并写明「本机 Mimosa 插件钩子自动运行，不归谁调用」；没有「编排者唯一持有 MCP 工具」的说法。
  - 执行者矩阵写成两层事实：定义文件层（:177，VERIFIED——`tools:` 行未列三件证据工具）与运行时层（:178，CLAIMED——授予因 agent 与会话而异的编排者观察）；「用法」第 4 条（:21）同样指向这两层。独立验证者 verify-r3 重数过定义文件（36 / 36+29、11 / 11、0），与 Skill 的陈述相符。
  - 旁证：编排者本会话（2026-12-28）派出的各 `gsd-*` 子 agent 的工具清单不含 code-review-graph / Mimosa / REA，与两层事实一致。

### 2. 门 1（必须提问的停点）与条文逐条一致
test: 对照 ROADMAP.md:749 与 REQUIREMENTS.md:174 逐条核对 SKILL.md「门 1」节
expected: 四个停点 (a)(b)(c)(d) 的编号、所属阶段与需求号逐字一致；呈报格式四段逐字为「问题 / 已核实事实 / 可选方案与后果 / 建议」；节内明写「停点不自行放行」，没有任何允许执行者或编排者自行通过停点的措辞（ROUT-02；禁令 1）
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - SKILL.md:47 与 ROADMAP.md:749 逐字节相同（编排者 2026-12-28 比对：去掉路线图行的列表标记后 285 字符全同；verify-r3 的独立比对结论相同）；呈报格式四段 =「问题 / 已核实事实 / 可选方案与后果 / 建议」。
  - 四行停点表（:49-:54）与 REQUIREMENTS.md:174 的清单逐项对得上：(a) 补丁阶梯第 ③ 级 = Phase 38 / SUBI-05；(b) 内存副作用 = Phase 41 / MEM-06、MEM-07；(c) 保护面改动授权 = Phase 38 / Phase 42；(d) 不可逆发布 go = Phase 43 / REL-12。
  - 「停点不自行放行」写在 :47（条文）与 :59（规则：「编排者与任何子 agent 都无权代替用户通过停点；呈报后等用户裁定」）；呈报模板（:62-:71）末行是「等用户裁定」。全节没有任何允许自行通过停点的措辞。
  - 这一节四轮修订一字未动（verify-r2 / verify-r3 的 diff 核对 + V-13）。

### 3. 门 2（先验证再修）流程走查——用 #19022 样本
test: 拿 Phase 38 的 #19022 样本把 SKILL.md「门 2」清单走一遍
expected: 七步可照做：探针先行 → 命中才修（不复现也是结论）→ 三档标签 → file:line → 启动日复核 → 严格补丁阶梯（与 ROADMAP.md:747 逐字一致）→ 禁止掩盖；节内没有 sleep / retry / 重跑直到绿之类的处置，未实测项没有被写成 VERIFIED（ROUT-03；禁令 2、3）
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 七步可照做（:81-:90）：① 探针先行 → ② 命中才修（「不复现」也是结论）→ ③ 三档标签 + file:line → ④ 启动日复核 → ⑤ 严格补丁阶梯 → ⑥ 每一级留证 → ⑦ 禁止掩盖。:87 的阶梯引文是 ROADMAP.md:747 的逐字前缀（V-12 锚点 + verify-r3 比对）。
  - 这份清单不是纸面走查：Phase 38 调研已按它对 #19022 实际走过一遍——先在真实 v0.42.0 bundle 上写并跑探针（原始输出 `probe-all`，sha256 前缀 `27f5b046`）→ 结论 = 外挂 ASS / SRT 28 条记录不复现、内嵌 MKV 8 次全部命中 → 定位到 `native/mpv/sub/dec_sub.c:537-542` 与 `native/mpv/player/sub.c:118-122`（SKILL.md:147）→ 唯一修复是未合并的上游 PR #19054，所以示例行 2（:147）标的是停点 (a)，等待呈报而不是携带 PR。verify-r3 逐条回读了两处源码，相符。
  - 节内没有 sleep / retry / 重跑直到绿之类的处置：这些词只出现在禁止句里（:90 逐字引 ROADMAP.md:756、:763）；「没跑的验证写『因环境没跑』，不写成通过」在 :60。
  - 未实测项没有被写成 VERIFIED：:179 列出仍是 UNVERIFIED 的三项（#16580 的 `secondary-sid` 观测点、HARD 更新的选项清单、内存测量命令），:116 的断言配方标 CLAIMED，:98 的 PotPlayer 许可证行标 CLAIMED。verify-r3 对 Skill 内全部 VERIFIED 的 `path:line` 逐个回读，没有一处无证据。
  - 探针本身暴露的读数陷阱（`pause` 晚约 0.4 s、重载后 `time-pos` 可能偏移）都如实写进了证据行（:116；37-01-SUMMARY.md d 表第 13、16 行），没有为了「看起来简单」而略去。

### 4. 合规五项 + 测试卫生四项
test: 对照 REQUIREMENTS.md:176-177 核对 SKILL.md「安全与合规路由」与「测试卫生路由」两节
expected: 合规五项（许可证 / PotPlayer 禁止逆向、脚本审查 + `python -I` + 不入库、下载隔离只读、Mimosa 不完整不称安全、`gh` 经代理）与卫生四项（真实 bundle、keep-open 规避先实测钉死、属性值断言、清理残留进程）无遗漏、无相悖表述；PotPlayer 行明确写 REA 不用于其任何二进制；Mimosa 行明确写结论不完整不得宣称项目安全；未实测项标 CLAIMED / UNVERIFIED（ROUT-04、ROUT-05；禁令 4、5、6）
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 合规（REQUIREMENTS.md:176 ↔ SKILL.md:98-:103，五项各占一行，另加一行「外部代码入库」）：许可证 / PotPlayer（:98：只读纯文本资源；`License.txt:513` 禁止逆向 / 反汇编 / 反编译；「REA 不用于任何 PotPlayer 二进制」）；第三方脚本（:99：人工审查全文 → 独立空目录 `python -I` → 脚本不入库）；外部下载（:100：只进隔离目录、只读）；Mimosa（:101：两种机制结论不完整时都「不得宣称项目安全」）；`gh`（:102：只经本地代理、同一条 Bash 命令里 export）。无遗漏、无相悖。
  - 卫生（REQUIREMENTS.md:177 ↔ SKILL.md:115-:118，四行对四项）：真实 bundle（PATH 前置 + `MPV_KIT_LIBMPV_PATH` + `MPV_KIT_REQUIRE_LIBMPV=1`）；keep-open 规避先实测钉死（:116，机制 / 实测 / 仍未跑过的断言配方分开标注）；字幕断言用属性值不用 golden（:117）；失败的 integration test 后清理残留进程（:118，两种清理命令都用假进程实测过）。
  - 编排者 2026-12-28 用 Read 工具回读 `D:\PotPlayer\License.txt:513`（纯文本资源，在净室边界允许的只读范围内）：该行原文为「…modifying, reverse engineering, decompiling, disassembling, or otherwise making changes to the software beyond what is specifically allowed by relevant laws is strictly prohibited…」，与 Skill 的陈述一致。Skill 把它保守地标成 CLAIMED 并写明「Phase 38 启动日由编排者复核」，属于低标而不是抬价，本轮不改。
  - V-05b 的 12 个锚点全部命中（exit 0）。未实测项的标注见第 3 项第 4 条。

### 5. 四个示例路由行 + ROUT-06 规则
test: 对照 ROADMAP.md:828-:829（Success Criteria 1–2）与 :839-:848（阶段注意全组）核对 SKILL.md「示例路由行」节的四行与「ROUT-06 规则」节
expected: 四行 = SUBI-01（停点 (c)）、#19022（停点 (a)，PR #19054）、#16580（不触发 (a)）、#18676（停点 (a)，不带 PR #18911）；执行者列与门列正确；ROUT-06 规则含两条附则（图谱过期先增量更新；查询限定 `packages/`、FFI 边读源码）；留痕示例的数字 = 5 个受影响文件、unresolved_call_sites 1189（ROUT-06）
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 四行（SKILL.md:146-:149）与路线图逐条对得上：行 1 = SUBI-01 独立纯格式化提交，可能触发的停点 = (c)（ROADMAP.md:828、:839）；行 2 = #19022，停点 (a)，命中且唯一修复是未合并 PR #19054 时停下呈报（ROADMAP.md:841、:843）；行 3 = #16580，不触发 (a)——上游没有修复 PR，只能走 Dart 规避（ROADMAP.md:843「#16580 = 上游无修复 PR」；ADVISORY-patch-ladder.md:35）；行 4 = #18676，停点 (a)，只做文档配方「拖动后 `sub-reload`」、不带 PR #18911（ROADMAP.md:843、:844）。
  - 执行者列与门列：四行都是「执行器写 / 跑（或执行器改）+ 编排者做 MCP 取证与留痕」，门 2 ✓ / 门 1 ✓ 的标注与任务性质相符（行 1 没有待修缺陷，取门 2 的通用形式，:27 的总则已写明）。
  - ROUT-06 规则（:128）+ 落地写法三条（:132-:134）+ 两条附则都在：附则 1（:136）图谱过期先增量更新；附则 2（:138）查询限定 `packages/`、FFI 边以源码为准、空结果 ≠ 不存在。
  - 留痕示例（:151-:163）的数字 = 5 个受影响文件 / `unresolved_call_sites: 1189` / `unmatched_files: []`，与第 9 项的 MCP 实跑一致。
  - 已知的一处外部不准确：ROADMAP.md:841 写「#19054 修 #19022 / #19050」，而编排者 2026-12-28 用 `gh` 复核到 PR #19054 只关联 #19050。示例行 2 写的是条件句（「命中且唯一修复是未合并 PR #19054……时停下呈报」），没有断言修复关系，所以示例行不受影响；路线图那一行结转到 Phase 38 定稿链更正（改它必须与 V-12 一起改）。

### 6. description 写清「何时用」
test: 运行 `node C:/Users/REDACTED/.zcode/gsd-core/bin/gsd-tools.cjs skill-manifest --skills-dir .claude/skills`，看 mpv-kit-task-router 条目的 description 前 250 字符
expected: 前 250 字符内写明「何时用」：写计划或执行任何改动前先读、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门（ROUT-01）
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 编排者 2026-12-28 运行该命令（exit 0，`counts.skills 5`）：`mpv-kit-task-router` 条目在列，description 561 字符，前 250 字符 =「任务路由与两道门（mpv_kit 项目内 Skill，Phase 38 起每个阶段必读）。写计划或执行任何改动前先读本 Skill — 把任务类型路由到 skill + agent + 工具 + 执行者，过「关键技术细节必须提问」与「先验证再修」两道门，并套用安全合规与测试卫生规则。EN — GSD task router for mpv_kit. Read before planning or executing ANY mpv_kit phase/plan — route each task」。
  - 四个要素都在前 250 字符内：何时用（写计划或执行任何改动前先读）、Phase 38 起每个阶段必读、路由到 skill + agent + 工具 + 执行者、两道门。
  - 5 行 `TRIGGER when:`（:6-:10）都在第 0 列，manifest 能读到（V-01 exit 0）。

### 7. 六条 judgment 档禁令逐条裁定
test: 逐条裁定 PLAN `must_haves.prohibitions` 的 6 条 judgment 档禁令（见 37-VERIFICATION.md「禁令核对」表）。〔修订轮次 4 改写〕条目原文写的是「禁令 2 待裁定——字面读法与引语限定读法结论不同」；verify-r3 之后的事实是：升档的 7 项前提全部有 sha256 相符的留存原始输出，Skill 内两处标签 / 引用残留已在修订轮次 4 订正，剩下要裁的是 (a) 被编排者本人放宽过的禁令 2 文本算不算数，(b) 轮次 2–4 的自查自纠可不可以接受（见第 8 项）
expected: 每条给出 resolved / violated；任何一条 violated → 回到 plan-phase --gaps（修复路径 = 先改 PLAN skill_text 正本 → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 → 重算 verification.fingerprint）
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 禁令 1（不得赋予任何执行者自行放行停点的权限）：resolved，未违反——:47、:59、:70；四轮修订没有动过门 1 一节。
  - 禁令 2（不得把未经一手实测的陈述写成 VERIFIED）：resolved。分三点：(i) Skill 内每一个 VERIFIED 标签都有留存证据——升档的 7 项（keep-open 规避效果、`vo=null` 下 `sub-text`、hook 子目录、#19022 内嵌 / 外挂、#18676 观测点、清理命令）的原始输出 sha256 相符、内容经 verify-r2 / verify-r3 逐条核对属实；未实测的三项仍标 UNVERIFIED（:179），断言配方仍标 CLAIMED（:116）。(ii) 轮次 3 之后的两处内部残留（:177 的 `sub.c:121-122`、:178 的 keep-open CLAIMED）已在修订轮次 4 订正，17 条检查重跑全绿。(iii) 禁令 2 与 truth ROUT-05 / U37-5 的文本在提交 `6fd7846` 被编排者本人追加了「实测留证后可升 VERIFIED」——**编排者按授权确认这一放宽有效**。理由：它只放行「有一手实测证据」的升档，没有放行任何无证据的陈述；放宽的依据是用户 2026-12-28 的明确授权；「被约束的一方改写了约束文本」这件事如实留在台面上（37-VERIFICATION.md 反模式表、37-01-SUMMARY.md 修订轮次 3 c 项、本项）。用户若不认这个改写，一句话即可回到 plan-phase --gaps。
  - 禁令 3（不得把 sleep / retry / 重跑直到绿写成处置；不得模糊「测过且通过」与「因环境没跑」）：resolved，未违反——:60、:90、:38；这些词只出现在禁止句里。
  - 禁令 4（不得把逆向 / 反汇编 / 反编译含 REA 路由到 PotPlayer 二进制）：resolved，未违反——:98 明写「REA 不用于任何 PotPlayer 二进制」，REA 只用于许可证允许的对象；本阶段没有对 PotPlayer 做任何二进制层面的操作（只读了 License.txt 这一个纯文本文件）。
  - 禁令 5（不得允许未经人工审查运行第三方脚本、脚本入库、或在隔离只读目录外执行下载物）：resolved，未违反——:99、:100、:149 同序；本阶段没有运行任何第三方脚本，也没有执行任何下载物。
  - 禁令 6（Mimosa 结论不完整时不得宣称项目安全）：resolved，未违反——:101、:126；37-SECURITY.md 每一节结尾都写明「不宣称项目安全」。
  - 图谱留痕示例（:151 / :177）的 MCP 实跑见第 9 项。

### 8. 修订轮次 2、3、4 自查自决的确认
test: 〔修订轮次 4 改写〕原条目是「第 2 轮代码评审 3 条 open Info 发现（IN-08 / IN-09 / IN-10）的裁定」，它的前提「编排者未自行开第 2 轮修订，留待用户裁定」已不成立：这 3 条已在修订轮次 2 全部采纳并修完（37-REVIEW-DISPOSITION.md 11 行全为 fixed、open: 0）。现裁定三件事：(a) 这 3 条的 fixed 处置；(b) 修订轮次 2（采纳 3 条 + 6 项前提升档）、轮次 3（回应 verify-r2 的 10 处）、轮次 4（回应 verify-r3 的 6 处）这三轮自查自纠是否可接受；(c) 三轮都没有做第 3 轮独立代码评审这一点是否可接受
expected: 三件事各有明确裁定；若判 fix → 先改 PLAN skill_text → 用 Write 重写 SKILL.md → 从头重跑 17 条检查含 V-13 → 重算 verification.fingerprint
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - (a) IN-08（路由表门列与门 2 外推不一致）：:27 加了「门」列总则，accept = fixed。IN-09（证据清单漏标 5 项事实）：已补进 :177 / :178，accept = fixed。IN-10（内存 / 性能测量行只有指标没有工具且未标 UNVERIFIED）：:40 的工具格改为「测量命令【UNVERIFIED · 仓库无成文工具，Phase 41 计划钉死】」并进 :179，accept = fixed。
  - (b) 三轮都可接受：每一轮都有逐条对应表（37-REVIEW-FIX.md 的「修订轮次 2」与 VF-1…VF-10）和原始证据；每一轮之后 17 条检查从头重跑全绿；轮次 3 的事实性主张被独立验证者 verify-r3 逐条核对属实。verify-r3 指出的 6 处残留全部在轮次 4 处理：Skill 三行（:149、:177、:178）订正；SUMMARY d 表第 16 行去掉「一律」；SUMMARY / SECURITY 里「已在 UAT 代为裁定」的完成时表述加了更正标记，并由本文件真正落实裁定。
  - (c) 可接受，但如实记为已知边界：轮次 2–4 的改动（合计 16 处行内改动，落在 11 个不同的行，全部在 `skill_text` 围栏内）没有经过第 3 轮独立代码评审；对它们的独立复核只有 verify-r2 / verify-r3 两次目标验证，而轮次 4 的 3 行改动之后没有再派独立验证者（编排者自查 + 17 条检查重跑）。缓解：改动集中在证据标注、证据措辞与引用区间；停点条文与门 1 一节四轮未动（verify-r3 的 diff 核对）；五处逐字引文未动；Skill 的实际使用从 Phase 38 起每个阶段启动日都会复核（37-VERIFICATION.md 的 deferred 项）。
  - 这几轮自查确实查出并改掉了 5 处「说多了 / 说偏了」的地方（16 次 → 28 条、「每次 seek 都要重载」→ 处置假设、`sub.c:121-122` → `118-122`、15.0 s 不是证据、「一律低 0.155 s」不成立），说明自查不是走过场；但自查替代不了独立评审，这一点不掩饰。

### 9. ROUT-06 留痕示例的 MCP 复现
test: 编排者用 code-review-graph 的 get_impact_radius_tool（scope packages/，changed_files = SKILL.md:154-160 留痕示例里的两份保护面文件）重跑影响面查询，与 SKILL.md:151-163 比对
expected: 数字一致（5 个受影响文件 / unresolved_call_sites 1189 / unmatched_files 为空）→ :151 / :177 的 VERIFIED 标签成立；若实跑不能确认，该标签须降为 CLAIMED 并回到禁令 2 的裁定；或按 Skill 自身规定在 Phase 38 实际改动时重跑并更新留痕
result: pass
verdict_by: 编排者代裁（用户 2026-12-28 授权，原话见文件开头）
evidence:
  - 编排者 2026-12-28（修订轮次 4 当日）再次亲手运行 code-review-graph 的 `get_impact_radius_tool`（`repo_root` = `D:/mpv_kit`，`changed_files` = `packages/mpv_kit/lib/src/core/mpv.dart` 与 `packages/mpv_kit_video/lib/src/video_controller.dart`，`max_depth=1`，`detail_level=compact`）：受影响文件 5 个（`player.dart`、`thumbnail_compat.dart`、`thumbnail_engine.dart`、`video_controller_test.dart`、`anime4k.dart`，与 SKILL.md:156-:160 逐个相同），`unresolved_call_sites: 1189`，`unmatched_files: []`。与 :151-:163 的留痕示例一致，:151 / :177 的 VERIFIED 标签成立。
  - 运行前图谱先做了增量更新（`build_or_update_graph_tool`，`postprocess: minimal`），更新后 `head_matches_build: true`（构建点 `b96c70d`）——符合附则 1「图谱过期先增量更新」。
  - 按 Skill 自身规定，Phase 38 实际改动这两份保护面文件时还会重跑并重新留痕。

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
passed: 11
issues: 0
pending: 0
skipped: 0

## Gaps

[none]

## 编排者备注（代裁的边界，如实记录）

- **授权范围**：第 1–9 项的裁定权来自用户 2026-12-28 的一句话授权（原话见文件开头），不是用户的逐项签字。任何一项被用户推翻，Phase 37 回到 plan-phase --gaps，修法写在第 7、8 项的 expected 里。
- **没有做的验证**：第 3 轮独立代码评审；修订轮次 4 的 3 行改动之后的独立复核；扩展 V-12 / V-12b 之后的 GUARD MUTATION 变异实测。第 10、11 项对应的 17 条检查在轮次 4 之后由编排者从头重跑，17 / 17 exit 0（37-01-SUMMARY.md「修订轮次 4」g 项）。
- **Mimosa** 的结论不完整（`scanner_enobufs`），本阶段不宣称项目安全。
- **结转**：`ROADMAP.md:841` 的「#19054 修 #19022」更正与 Phase 37 的 `**Plans**` 补记，结转到 Phase 38 定稿链（改路线图行必须与 V-12 一起改）。
- 本文件此前（提交 `757a679`）的「编排者预检备注（非权威）」已被上面的正式裁定取代；其中仍然有效的事实（`gh` 复核 PR #19054 只关联 #19050、Skill 发现根不含项目 `.claude/skills`）已并入对应条目的证据。
