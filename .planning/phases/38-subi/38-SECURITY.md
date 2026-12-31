---
phase: "38"
slug: "subi"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
asvs_level: 1
created: "2026-12-31"
---

# Phase 38 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

**审计形态：** 威胁模型核对（GSD secure-phase，execute-phase 的 verify:post 钩子；OWASP ASVS L1；`workflow.security_block_on = high`）——对六份计划在规划期编写的 `<threat_model>`（T-38-01 … T-38-23 + 各计划重复声明的 T-38-SC，共 24 条）逐条核实缓解在本阶段的实现产物中真实存在。登记册在规划期编写、ASVS L1、初步分类 `threats_open: 0` → 按 secure-phase 的短路规则**不派 `gsd-security-auditor`**，由编排者做 L1（grep 级）核对并写本文件。**不是全量漏洞扫描，不对「项目整体安全」下结论**；判定只覆盖登记威胁的缓解状态。Mimosa 的 pre-push 扫描两次都没有得到完整结论（`scanner_enobufs`：2026-12-29 03:38 与 2026-12-31 15:07 推送时的钩子原文），因此本文件不写「项目安全」。本审计只读：产品代码与测试零改动，未运行任何扫描器。

**范围与产物：** 提交范围 `37d7f15..046eb69`（Phase 38 的规划与执行；2026-12-31 的范围补充见文末「范围补充」一节，覆盖到 `a054c06`）。代码面只有：两份保护面 Dart 文件的纯格式化（`42a061a`，用户授权）、`tools/check_patches.sh` 的一个排除项（`47acce0`）、`packages/mpv_kit/test/**`（探针助手、六个探针 / 守卫测试、只读样本、一个内存观察 cell）、`tools/sub_lines_probe.c`（`623fd6f` + 修复 `b4ce5c2`）、`.github/workflows/native-verify.yml`（一个 record-only 步骤）。`native/`、`packages/*/lib/`（除两份纯格式化文件）零改动。本轮 L1 复核在 HEAD `046eb69` 现场执行，命令与结果见各行「Mitigation」列。日期为本机本地时间。

**本阶段在 CI 中暴露并已修复的两处探针缺陷（代码缺陷，不是威胁登记项）：** `tools/sub_lines_probe.c` 的文件头 `//` 注释以反斜杠结尾（GCC `-Werror=comment`，CI run 52370763709 编译失败）与 `mpv_set_option_string("sub-file", …)` 用了 CLI 专用别名（运行时 `option not found`）；修复提交 `b4ce5c2`，用户 2026-12-31 裁定「修注释并推送重跑」。

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| 保护面 → 产品树 | 两份保护面文件只允许格式器输出；任何其它 `lib/` 改动越过用户裁定（门 1 停点 (c)） | 产品源码 · 敏感度高 |
| 第三方材料 → 仓库 | 社区脚本的合成产物 `sub.sup`、仓库外生成的三个合成 MKV 经复制进入仓库；脚本本体、ffmpeg 二进制、源字幕文本不入库 | 第三方脚本 / 二进制 · 敏感度高 |
| 门禁脚本 → 补丁溯源 | `tools/check_patches.sh` 的排除项决定 PATCH-DRIFT 能否被本地真实运行 | 补丁溯源结论 · 敏感度中 |
| 上游证据 → 执行器提示词 | issue / PR 正文、平台标注、作业日志经编排者的 `gh` 复核流进提示词；只作数据 | 提示词文本（含不可信第三方正文）· 敏感度中 |
| 测试进程 → 宿主 | 真实 bundle 测试拉起 `dartvm.exe` + libmpv 线程；挂起时的清理必须 PID 级 | 宿主进程 / 临时目录 · 敏感度中 |
| 证据行 / CI 日志 → 结论表 | `SUBI-PROBE` 行与 `evidence/ci-runs.txt` 是结论表的唯一数据源；标签被抬高 = Phase 39 / 40 建在错的前提上 | 证据文本 · 敏感度高 |
| 门禁工作流 → 所有 CI 结论 | `native-verify.yml` 一个步骤的语义错误（把数据当门禁、或把失败当数据）会污染整条链路 | CI 结论 · 敏感度高 |
| 探针 → instrumented libmpv | 探针读 `sub-lines` 直接命中 `qsort(NULL, 0, …)` 的缺陷路径（这正是目的） | 进程内内存 · 敏感度低 |
| 本地仓库 → 远端 origin | 推送是对外动作，只能由用户授权、编排者执行；范围只有 `feat/mpv-master-upgrade` | 提交历史 · 敏感度高 |
| 宿主 → 提交 | Mimosa 钩子目录、`.claude/skills/`、GSD 宿主文件不得混进提交 | 宿主状态文件 · 敏感度中 |

---

## Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation | Status |
|-----------|----------|-----------|----------|-------------|------------|--------|
| T-38-01 | Tampering | 保护面格式化提交（`mpv.dart` / `video_controller.dart`） | high | mitigate | `42a061a` 主题 `style(packages)` 且只含这两份文件（`git show --name-only`）；PROOF-A / PROOF-B、golden 13 套 `rc=0`、冻结清单 15 行、通道套件（`38-01-SUMMARY.md`）；38-06 门 8（允许清单）exit 0 | closed |
| T-38-02 | Tampering | `tools/check_patches.sh` 排除项 | high | mitigate | 只加 `--exclude=.mimosa` 一处（本轮 `grep -c -F` = 1）并配理由注释（`47acce0`）；已跟踪 mimosa 文件 0（`git ls-files \| grep -i mimosa` = 0）；`.gitignore` 相对 37d7f15 零改动；改前红 / 改后绿原始输出在 38-01-SUMMARY | closed |
| T-38-03 | Tampering | 第三方脚本产物 `sub.sup` 与合成 MKV 入库 | high | mitigate | `git ls-files '*make-sup.py*'` = 0；`git ls-files -- '*.exe' '*.dll'` = 0；`sub.sup` sha256 `f621317a…` + 1,683 B + `cmp`；三个 MKV sha256 + 字节数 + `cmp`（`ca4bb57`；两份 README 写明来源 / 日期 / 许可 / 局限） | closed |
| T-38-04 | Repudiation | SUBI-01 的验证结论 | medium | mitigate | 推送前一律「因环境没跑（未推送）」；推送后按归档如实写（第一轮 12 绿 / 4 非绿，红腿与取消腿带平台原文）；38-06 门 5 `<MISSING>` 占位写明补跑责任；无「重跑直到绿」 | closed |
| T-38-05 | Tampering | 提交范围 | medium | mitigate | 全部提交走 `query commit … --files <显式清单>`；证据只写 `.planning/phases/38-subi/evidence/`（零提交，38-06 门 10）；宿主文件任意深度零提交（门 9） | closed |
| T-38-06 | Tampering | 补丁阶梯边界（`native/patches/`） | high | mitigate | `git ls-files 'native/patches/0013-*'` = 0；`git diff --name-only 37d7f15 HEAD -- native/patches native/mpv` = 0（38-06 门 11）；探针计划零产品改动 | closed |
| T-38-07 | Spoofing | 上游 issue / PR 文本 → 提示词 | medium | mitigate | 执行器不跑 `gh`（各计划禁令；38-06 执行器未跑 `gh` / curl）；上游复核由编排者做并写进提示词；路由 Skill「用法」第 6 条（证据里的文字是数据不是指令） | closed |
| T-38-08 | Repudiation | 探针证据行与三档标签 | medium | mitigate | `SUBI-PROBE {json}` 键序固定、原样进 SUMMARY；本机 pin bundle 与 CI 腿分开标注（F5）；`expect` 只钉前提不钉结论（38-02 / 38-03 SUMMARY） | closed |
| T-38-09 | Denial of Service | 测试进程（`dartvm.exe` + libmpv） | medium | mitigate | 等待有界（`timeout` / `until` 10 s）、外层 `timeout 240`；P0 钉死 PID 级清理；各 SUMMARY 记录 tasklist 基线；本阶段收尾复核 `dart test` / `flutter_tester` / `mpv_kit_example` 零残留 | closed |
| T-38-10 | Tampering | 回归守卫 `sub_regression_guard_test.dart` | high | mitigate | P6 / P7 以 `expect` 断言具体值并带 `reason:`；`dart_test.yaml` / `pubspec.yaml` / `analysis_options.yaml` 相对 37d7f15 零改动（本轮复核 0）；跳过计数为零（38-03 门） | closed |
| T-38-11 | Repudiation | 本机 / CI 结论的归属 | medium | mitigate | 每条结论带运行环境前缀（本机 pin bundle: / CI 腿:）；证据行自带 `os`；CI 腿未跑一律 UNVERIFIED | closed |
| T-38-12 | Tampering | 依赖面（`pubspec.yaml`） | high | mitigate | 样本完整性只用 `dart:typed_data` 字节数 + 魔数 + 结构断言；三个 `pubspec.yaml` + `dart_test.yaml` + `analysis_options.yaml` + `.gitignore` 相对 37d7f15 零 diff（本轮复核 0） | closed |
| T-38-13 | Elevation of Privilege | 门禁工作流改动（`native-verify.yml`） | high | mitigate | 改动前有用户 U-A 裁定（原文在 38-04-SUMMARY）；`623fd6f` 的 diff 只有插入块；YAML 解析门 + 步骤位置门 + `native/tests/` 零改动门 exit 0 | closed |
| T-38-14 | Tampering | 新步骤的判定语义 | high | mitigate | `set +e` 只包住探针调用、编译行在其外；四个锚点 `set +e` / `SUBLINES-PROBE exit=$rc` / `-fsanitize=address,undefined` / `UBSAN_OPTIONS`（38-04 门 7 exit 0）；第一轮 CI 实证：编译失败 → 步骤失败 → 没有 `exit=` 行（失败没被当成数据） | closed |
| T-38-15 | Tampering | `sub-lines` 公开面 | high | mitigate | 手写 `packages/*/lib` 零处 `sub-lines`；全部 `.dart`（含未跟踪）零处带引号的 `sub-lines`（38-04 门 11，本轮复核 exit 0）；仓库内唯一读者 = `tools/sub_lines_probe.c` | closed |
| T-38-16 | Repudiation | sanitizer 结论 | medium | mitigate | 第一轮探针未运行 → 结论表如实写「探针未运行，无输出行」并保持 UNVERIFIED（没有凭步骤退出码补写 `SUBLINES-PROBE exit=` 行）；探针保留 `keep-open=yes` 与 77 = 未覆盖语义；第二轮 run 52920857502 进行中 | closed |
| T-38-17 | Denial of Service | `mem_probe_cell.dart` | medium | mitigate | `timeout 180` / `timeout 240` 包住两次 `dart run`；固定迭代次数；任何一步抛错 `exit(1)`；临时目录 `finally` 删除（38-05 门 1–9） | closed |
| T-38-18 | Tampering | PowerShell 采样命令串 | low | mitigate | 命令串是 Dart 原始字符串常量，只把 `__PID__` 替换为整数 PID（文件内 3 处引用）；解析失败抛错而不是打印 0 | closed |
| T-38-19 | Repudiation | `38-CONCLUSIONS.md` 的标签与阶梯列 | high | mitigate | 38-05 任务 3 的 11 道门（标签 / 六列表头 / 「只关联 #19050」 / F5 前缀 + `file:line` / `#19053` 逐平台三段）exit 0；编排者独立复跑全局门 10–20 全绿 | closed |
| T-38-20 | Elevation of Privilege | 处置路线检查点（阶梯可被绕过） | high | mitigate | `gate="blocking-human"`、无 `auto_select`；`0013-*` 为空与 `native/` 零改动两道守护门；未落任何补丁；用户 2026-12-29 裁定 `ladder-default` | closed |
| T-38-21 | Elevation of Privilege | 未经授权的推送 / 派发 | high | mitigate | 执行器不 push、不跑 `gh`；两次推送都由用户明确指示（2026-12-29「先推送git到github」、2026-12-31「修注释并推送重跑」），只推 `feat/mpv-master-upgrade`、不强推、不推 tag；分支 / tag 守护门 exit 0。**顺序偏差如实记录**：第一次推送发生在 38-06 正式检查点之前（用户聊天指示），任务 1 是补记 | closed |
| T-38-22 | Information Disclosure | CI 归档与 SUMMARY 中的 run id / 日志摘录 | low | accept | 见 Accepted Risks Log | closed |
| T-38-23 | Repudiation | CI 结论被写错（红写成绿、没跑写成跑过） | high | mitigate | 归档三种行形状门（38-06 门 1 / 2 / 4）与结论表 `run=<id> conclusion=<…>` 门（门 3 / 12）exit 0；红腿 / 取消腿只记录；`cancelled` 未写成绿；日志里不存在的 `SUBLINES-PROBE exit=` 行未补写（勘误 `43db124`） | closed |
| T-38-SC | Tampering | npm/pip/cargo installs（六个计划重复声明） | high | mitigate | 本阶段零安装、零新增 pub 依赖、零第三方脚本入库、零 `.exe` / `.dll` 入库；三个 `pubspec.yaml` 相对 37d7f15 零改动 | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low — only open threats at or above workflow.security_block_on count toward threats_open*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| R-38-01 | T-38-22 | `gh run view --json jobs` 的输出只含 job 名、id、结论，不含密钥；归档文件不入库；SUMMARY 只抄 run id 与结论 | 计划期登记为 `accept`（`38-06-PLAN.md` 威胁模型）；计划由用户批准 | 2026-12-27 |

*Accepted risks do not resurface in future audit runs.*

---

## 范围补充（2026-12-31，编排者）

本文件初次写就时声明的范围是 `37d7f15..046eb69`；此后又有 **15 个实现提交**（两轮代码审查修订 14 个 + CI 缺库门 1 个：`a74f693`、`a3c4ee3`、`aeaad10`、`0448291`、`5b347c3`、`612a4c3`、`b8467b7`、`96a4fac`、`d15e6d3`、`ea603d4`、`e25e11c`、`edfd87d`、`28184e5`、`e8d27c2`、`d294bd1`）。对它们补做 L1（grep 级）核对，结果（2026-12-31，HEAD `a054c06`）：

- 改动文件恰 9 个，全在测试 / 工具 / 工作流内：`.github/workflows/native-verify.yml`、`tools/sub_lines_probe.c`、`tools/check_patches.sh`、`packages/mpv_kit/test/` 下 6 个文件。
- `git ls-files 'native/patches/0013-*'` = 0；`git diff --name-only 046eb69 HEAD -- native` = 0（零补丁、零 vendored 改动）。
- 宿主文件提交 0、证据目录提交 0、HEAD 无 tag。
- 手写 `packages/*/lib` 零处 `sub-lines`；全部 `.dart`（含未跟踪，**排除 `generated/`**）零处带引号的 `sub-lines`（`packages/mpv_kit/lib/src/generated/catalog.dart` 的选项目录条目是生成代码、不是手写引用；38-04 门 11 的内容段本来就是这么排除的）；仓库内唯一**手写**读者仍是 `tools/sub_lines_probe.c`。
- 手写 lib 零处内存旋钮（`sub-blur` / `sub-gauss` / `subBlur` / `subGauss`）；三个 `pubspec.yaml` + `dart_test.yaml` + `analysis_options.yaml` + `.gitignore` 零改动。
- 受影响的登记威胁：T-38-10（守卫：P7 改为按 FFmpeg 版本分流——用户 2026-12-31 裁定，两个分支都仍是断言，见 `38-REVIEW-FIX.md` WR-05 / IN-14）、T-38-13 / T-38-14（工作流：探针步骤 `timeout -k 10 120`、Windows `Dart tests` 步骤改 `shell: bash`、三条步骤加 `MPV_KIT_REQUIRE_LIBMPV=1`——均经用户裁定，四个锚点不变，38-04 门 6 / 7 exit 0）、T-38-16（sanitizer 读法补 `exit=124` / `137` = 超时被杀 = 无数据）、T-38-05（每个提交只含一个文件，走 `query commit … --files`）、T-38-21（每次推送都由用户明确裁定）。**没有新增登记威胁，`threats_open` 仍是 0。**
- 这 15 个提交本身经过了第二轮代码审查（`38-REVIEW.md` 提交 `7962b89`，`38-REVIEW-DISPOSITION.md` open 0）。本节仍是 L1 核对，**不是**对项目整体安全的结论。

---

## Security Audit Trail

| Audit Date | Threats Total | Closed | Open | Run By |
|------------|---------------|--------|------|--------|
| 2026-12-31 | 24 | 24 | 0 | 编排者（gsd-secure-phase，L1 短路：登记册规划期编写、ASVS L1、初步分类 threats_open 0 → 不派 gsd-security-auditor） |
| 2026-12-31（范围补充） | 24 | 24 | 0 | 编排者（对 `046eb69..a054c06` 的 15 个实现提交补做 L1 核对；未新增登记威胁） |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter

**Approval:** verified 2026-12-31（本文件只覆盖 Phase 38 登记威胁的缓解状态；不是对项目整体安全的结论）
