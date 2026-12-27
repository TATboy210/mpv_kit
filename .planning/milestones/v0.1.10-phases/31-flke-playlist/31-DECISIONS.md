# Phase 31 阶段裁定记录（31-DECISIONS.md）

**用途：** 本阶段没有 CONTEXT.md，本文件是 Phase 31 唯一认可的阶段级决策来源。研究（31-RESEARCH.md）给出的取舍只是建议，不是已锁定的决策；每一项都经阻塞式 `checkpoint:decision` 呈给用户，由用户确认或修改后才以 RULING 行落盘。

**消费方式：** 31-02..31-05 只按本文件的 `RULING` 行执行。每条裁定独占一行：以机器可读的关键词开头、以 ` | date=YYYY-MM-DD` 结尾；后续计划的验证命令按关键词分支，关键词必须原样。关键词之后、竖线之前是用户原话（不含竖线字符）；与建议不同的地方逐字保留。某项裁定是否已经作出，以对应的 RULING 行是否存在为准。

**闸门 A 的「需要重新规划」清单只有四项：** D4 选 `workflow-change-needs-replan`；S1 选 `include-release-needs-replan`；S2 选 `audit-now-needs-replan`；D2 选 `mechanism-change-needs-replan`。出现任一项时 31-02 不开工、先回到规划，闸门 B 照常进行。其余调整（occupier 条数不超过 500、轮数、把 occupier 换成别的可读属性）都在裁定的表达范围之内，不需要重新规划。

## A. 闸门 A——测试与证据设计

对应路线图阶段级待裁定的 (a) 与 (c)：原用例的屏障写法、探针机制、证据格式、新测试位置、本机 100 次的范围（D1、D2、D4、D5、D6），外加两项此前由 planner 自行采用的范围决定（S1、S2）。下表是研究的建议；是否采纳以本节末尾的 RULING 行为准。

| 编号 | 问题 | 研究建议 | 证据（31-RESEARCH.md §2.4 探针） | 备选及其后果 |
|---|---|---|---|---|
| D1 | 原用例的屏障写法（待裁定 (a)） | T1-sync 替换原用例：三条突发改为同步命令，显式断言「Dart 缓存落后于 mpv」；另保留 T1-barrier（未 await 的突发 + `await Future.wait(burst)`）作回归 | T1-sync：H 200/200。T1-barrier：X 200/200、Y 400/400（核心状态正确）；但屏障之后 Dart 缓存仍落后的有 Y 41/400——回复屏障只保证 core 状态，不保证缓存追平 | (i) 只保留 T1-barrier：不再检验原用例命名所依赖的「缓存落后」前提。(ii) T1-ordered：用 `await player.mpv.getPropertyAsync('playlist')` 作屏障（E 300/300），检验的同样是「突发先于读」 |
| D2 | 探针机制（待裁定 (c) 的复现方式） | occupier = 200 条 `getPropertyAsync('demuxer-lavf-list')`，K = 20 轮，硬断言只落在第一次同步读，并输出 `FLKE-PROBE` 证据行 | B2/B3 300/300 与 200/200；Q1 20/20；W：core 侧每条约 160–400 µs，200 条约 37–46 ms，Dart 侧入队 1.4–2.6 ms | 条数提到 500：余量更宽，但事件环只有 1000 槽（client.c:284），不得超过 500；occupier 属性改用 `options`（同步读约 1650 µs，未作为 occupier 动态验证过）——这两种调整只改 RULING D2 行里的数值或属性名，不需要重新规划。`playlist-shuffle` + 大列表只适合裸 Mpv，等于换掉探针机制本身：需要重新规划（RULING D2 写 `mechanism-change-needs-replan`）。未验证项：macOS / Linux 上的实际余量（A2、A3）；`demuxer-lavf-list` 在两平台 verify 构建上是否存在（A4）——属性缺失时探针直接失败，不跳过 |
| D4 | 证据格式（待裁定 (c) 的取证方式） | 默认 reporter 的 `FLKE-PROBE` 日志行，从 native-verify 的两个 macOS job 日志摘录到 `evidence/ci/`；不改 workflow | `dart test` 默认 reporter 在非 TTY 下显示通过用例的 print 输出（run9.log、run10.log）；macOS 两腿就是裸 `dart test`（native-verify.yml:740） | 另加 step summary 或上传 artifact：需要改 `.github/workflows/native-verify.yml`，不在本计划集覆盖范围内，选它需要重新规划 |
| D5 | 新测试放哪里 | `packages/mpv_kit/test/playlist_test.dart` 内新 group，插在现第 612 行之后 | 六条腿都跑完整文件（native-verify.yml:106-138、732-741、849-865）；SC5 的字面就是 `playlist_test.dart` | 独立文件 `packages/mpv_kit/test/flke_scheduling_test.dart`：同样被 `dart test` 执行，但文件私有的 `_until`、`_newIdlePlayer`、`_basenames` 等辅助要复制一份 |
| D6 | 本机 100 次的范围 | 整个 `playlist_test.dart` | 比单跑一个用例更接近 CI 的运行方式；研究实测每次 15.8 s（冷），规划时实测 25 passed 约 2 s（热） | 只跑改写后的单个用例：反馈更快但检出力更弱。整套件乘 100：时长不可接受 |
| S1 | 「六目标 CI」以哪个 workflow 为准（研究 Open Question 3，范围决定） | 以 `native-verify.yml` 的一次 run 为准：六条腿（linux ×2、macos ×2、windows ×2）都跑完整的 `packages/mpv_kit` 测试且没有 retry；`release.yml` 的六个目标是 Phase 36 的发布链，本阶段不取证 | 路线图 SC5 的表述与 native-verify.yml 的六条腿一致（第 106–138、677–741、749–865 行）；v0.1.8 / v0.1.9 的两次历史 flake 发生在 `release.yml` 的 `dart test` 上，那条链路属于 Phase 36（31-RESEARCH.md §5.3） | 本阶段也对 `release.yml` 取证一次：需要重新规划——发布链的派发条件、失败处置与证据格式都不在 31-04 / 31-05 的设计里 |
| S2 | 其它测试文件里「await 之后直接读缓存」的断言是否在本阶段审计（研究 Open Question 6，范围决定） | 不纳入本阶段：`playlist_test.dart` 的 6 处直接读缓存都紧跟 `await removeById(...)`，靠的是 `_reconcileFromLive()`，安全；其余保持现状，记为本阶段已知未审计的范围 | 机制已由源码确认（规则 4）；`player_test.dart:76, 167, 186-188`、`stream_bridge_test.dart:201`、`audio_devices_test.dart:17` 这三个文件里的五处断言未逐条审计；本阶段的目标是 FLKE-01 / FLKE-02 点名的用例与 `removeById` | 本阶段一并审计这三个文件：需要重新规划——范围扩大到与本阶段目标无关的测试文件，审计结论可能带出新的用例改动 |

**关键词集合**（RULING 行开头的机器可读关键词，必须原样）：

| 编号 | 不需要重新规划的关键词 | 需要重新规划的关键词 |
|---|---|---|
| D1 | `t1-sync+barrier`（T1-sync 替换原用例 + T1-barrier 作回归）、`barrier-only`（只保留 T1-barrier）、`t1-ordered`（改用 `getPropertyAsync('playlist')` 作屏障） | 无 |
| D2 | `occupier=<属性名> count=<条数> rounds=<轮数>`（条数不超过 500） | `mechanism-change-needs-replan` |
| D4 | `default-reporter` | `workflow-change-needs-replan` |
| D5 | `in-file`、`separate-file` | 无 |
| D6 | `whole-file`、`single-case` | 无 |
| S1 | `native-verify-only` | `include-release-needs-replan` |
| S2 | `defer-other-tests-audit` | `audit-now-needs-replan` |

**裁定行**（用户答复后在本行之下逐条落盘，每条独占一行）：
- RULING D1: t1-sync+barrier 用户选择「T1-sync + T1-barrier (Recommended)」 | date=2026-12-05
- RULING D2: occupier=demuxer-lavf-list count=200 rounds=20 用户选择「demuxer-lavf-list × 200 (Recommended)」 | date=2026-12-05
- RULING D4: default-reporter 用户选择「三项全部按建议 (Recommended)」 | date=2026-12-05
- RULING D5: in-file 用户选择「同文件 + 整个文件 (Recommended)」 | date=2026-12-05
- RULING D6: whole-file 用户选择「同文件 + 整个文件 (Recommended)」 | date=2026-12-05
- RULING S1: native-verify-only 用户选择「三项全部按建议 (Recommended)」 | date=2026-12-05
- RULING S2: defer-other-tests-audit 用户选择「三项全部按建议 (Recommended)」 | date=2026-12-05

## B. 闸门 B——产品加固与 CHANGELOG 策略

对应路线图阶段级待裁定的 (b)：FLKE-04 是否做 `Player.removeById` 的产品加固、选哪个选项，以及 CHANGELOG 条目写在新版本节还是修订已发布文本。闸门 B 与闸门 A 的裁定互不依赖。下表是研究的建议；是否采纳以本节末尾的 RULING 行为准。

| 编号 | 问题 | 研究建议 | 证据 | 备选及其后果 |
|---|---|---|---|---|
| D3 | FLKE-04：`Player.removeById` 的产品加固 | H2：有序快照读 + 同步复核——保留现有同步首读（已 dispose 时照旧抛 StateError；未知 id 直接返回 false），id 存在时改走一次 `await mpv.getPropertyAsync('playlist')`（排在调用方先前入队的 async 写入之后）重新解析下标，再在同一个同步段里复核并入队 `playlist-remove` | 自然竞态下 `removeById` 删错 5.4%（27/500，原序列）与 17.3%（52/300，复用 player）；occupier 强制时现有实现删错 20/20（Q3）；H2 模拟 400/400；上游 #10082 仍 open、PR #18267 未合入 v0.42.0——mpv 命令层在本基座上无解。纯 Dart 私有改动：`removeById` 签名不变，`api_freeze_test.dart` 零变化。代价是多一次事件循环往返，延迟数值未实测（A5），31-03 实现时量一次并写进记录 | H0 不做、只改文档：理由与上面的实测残留风险写入阶段记录；Q3 那种确定性删错继续作为产品缺陷存在，不能进测试。H1（全 async，两次 await 间隙有竞态）与 H3（删后恢复，条目 id 与参数丢失）不推荐——选它们需要重新规划 |
| CHANGELOG | 条目写法 | 新增 `## 0.1.10` 节置于 `## 0.1.9` 之上；已发布的 `## 0.1.8` 与 `## 0.1.9` 文本不动 | 先例一：Phase 23 把已发布 CHANGELOG 条目定为 append-only 发布历史，重写会伪造审计轨迹。先例二：Phase 25 在版本号提交之前就把条目写进当时的下一版 `## 0.1.8` 节（提交 bb13cb5），版本号随后由 28-03 提升。本里程碑的版本号 0.1.9 → 0.1.10 归 REL-05（Phase 36） | 修订已发布的 0.1.8 条目：违背 append-only 先例，不推荐 |

上游状态以台账 `31-FLKE-03-SWEEP.md` 第 1.2 节 2026-12-05 的增量核对为准：PR #18267 `state=open`、`merged_at=null`；issue #10082 仍 open。vendored 0.42.0 的 `playlist-remove` 只按下标取条目，所以本基座上不存在「等上游在命令层修好」这个选项。

**planner 对研究形状的一处延伸（随 D3 一并裁定）：** 研究只规定了首读之后那一次解析读走有序读；31-03 把同一条不变量延伸到「命令良性失败后的有界重试读」——现有实现在 `packages/mpv_kit/lib/src/player/player.dart:1104-1127`：删除命令良性失败后，由一次同步快照重新解析下标，复核后再次入队。FLKE-04 的字面是「快照读与写入同序」，重试路径若仍用同步读会留下同样的缺口。用户可以否决这一延伸（否决后重试路径保持现状，风险写进阶段记录）。

**关键词集合**（RULING 行开头的机器可读关键词，必须原样）：

| 编号 | 关键词 | 含义 |
|---|---|---|
| D3 | `H2 retry-ordered=yes` | 做 H2，并接受重试读延伸：首读之后的解析读与命令良性失败后的重试读共用同一条同序不变量 |
| D3 | `H2 retry-ordered=no` | 做 H2，否决重试读延伸：重试路径保持现状，风险写进阶段记录 |
| D3 | `H0` | 不做产品加固、只改文档：理由与实测残留风险写入阶段记录 |
| CHANGELOG | `new-0.1.10-section` | 新增 `## 0.1.10` 节置于 `## 0.1.9` 之上；已发布的 0.1.8 与 0.1.9 文本不动 |
| CHANGELOG | `amend-released` | 修订已发布的条目：违背 append-only 先例，须在裁定里写明理由 |

**裁定行（闸门 B）**（用户答复后在本行之下逐条落盘，每条独占一行）：
- RULING D3: H2 retry-ordered=yes 用户选择「H2 + 接受重试读延伸 (Recommended)」 | date=2026-12-05
- RULING CHANGELOG: new-0.1.10-section 用户选择「新增 0.1.10 节 (Recommended)」 | date=2026-12-05

## C. 推送闸门（2026-12-10）

**呈报时点：** 2026-12-10（本地门禁全部通过之后、任何对外动作之前）。本节由 31-04 Task 2 在闸门处写入；`RULING PUSH` 行在用户答复后追加于本节末尾，随 31-04 的收尾提交入库。

**闸门时审阅的分支尖端（待推送 HEAD）：**

- 40 位 sha：`f4b8f44242962205e99545634e41915717e4d4f6`
- 7 位短 sha（呈报与用户回复对照用）：`f4b8f44`

**待推送清单摘要：** `origin/feat/mpv-master-upgrade..HEAD` 共 26 个提交（`897706d` → `f4b8f44`），逐文件清单已在检查点呈报。其中：

- 触及产品路径（`packages/`、`native/`、`tools/`、`.github/`）的提交只有 4 个，全部只在 `packages/mpv_kit/` 之下（精确 numstat）：
  - `adf7528` test(31-02)：`packages/mpv_kit/test/playlist_test.dart`（+158/−11）
  - `2caa78a` test(31-02)：`packages/mpv_kit/test/playlist_test.dart`（+92/−0）
  - `1e12e73` fix(31-03)：`packages/mpv_kit/lib/src/player/player.dart`（+60/−16）、`packages/mpv_kit/test/playlist_test.dart`（+181/−0）
  - `5bf932a` docs(31-03)：`packages/mpv_kit/CHANGELOG.md`（+9/−0）、`packages/mpv_kit/README.md`（+17/−11）、`packages/mpv_kit/lib/src/player/player.dart`（+47/−25）
- 其余 22 个提交只触及 `.planning/`（里程碑规划文档、STATE/ROADMAP/REQUIREMENTS 记账、以及 31-04 的台账 `evidence/local-100/runs.txt`——FLKE-05 的凭据，经证据策略预检确认合规）。
- `native/`、`tools/`、`.github/`：待推送清单里零改动。

**证据策略预检（2026-12-10 复核）：** `git log --format= --name-only origin/feat/mpv-master-upgrade..HEAD -- .planning/phases/31-flke-playlist/evidence` 列出的路径只有 `evidence/local-100/runs.txt`；`evidence/sweep-2026-12-04/`、`evidence/probe-2026-12-04/`、`evidence/local-100/logs/` 在待推送提交里的文件数为 0。`evidence/local-100/logs/`（100 份批量运行日志）有意保持未跟踪、未加忽略规则。

**被测产品/测试文件无未提交改动：** pathspec 排除式 `git status`（31-04 Task 1 前置条件同款）输出为空，2026-12-10 复核。

**本地门禁（Task 1，2026-12-05，真实 libmpv v0.42.0 pinned bundle，本机 Windows x64）：**

- 全套件门：`dart analyze --fatal-infos` → `No issues found!`；`dart test` → `00:08 +239 ~2: All tests passed!`（239 通过、2 个既有跳过）。采集前在 `95472fe` 与验证时在 `f4b8f44` 各跑一次，均绿。
- 本机 100 次台账（`evidence/local-100/runs.txt`，提交 `f4b8f44`）：头行 `attempt=1 sha=95472fe83f5e6dd82570175bb506cb22da1c5dce utc=2026-12-05T11:05:58Z os=windows file=test/playlist_test.dart`；`exit=0` 成功行 100 条、非零退出 0 条；首行 11:06:07Z，末行 `run=100 attempt=1 exit=0` 11:21:43Z，总耗时约 15 分 45 秒（每轮 8–11 秒，均值约 9.5 秒）。100 份批量日志逐一复核：均以 `+33: All tests passed!` 结束，每份含 `FLKE-PROBE {"schema":"flke-probe-1","forced":{"pre":20,"total":20}…}`（每轮运行内部 20 次强制交错全部命中前突发快照）。

**裁定（2026-12-10 用户答复，随 31-04 收尾提交入库）：**
- RULING PUSH: hold | date=2026-12-10
- 用户答复原文（2026-12-10）：「暂缓推动，把gsd任务全部完成，并检查可运行与安全后再考虑推送」——编排器解读：hold；本阶段不推送、不派发任何 workflow；推送待 GSD 流水线全部完成、且可运行性与安全检查通过后再由用户重新考虑。批准前本节呈报的尖端 `f4b8f44` 之后若新增任何触及 `.planning/` 之外的提交，届时须重走本闸门。

**裁定更新（2026-12-11 用户答复，推送解锁）：**
- 可运行与安全检查已完成（`31-VERIFICATION.md` status: human_needed 的两项人工项正是推送解锁项；`31-SECURITY.md` SECURED / threats_open: 0；`31-VALIDATION.md` validated；阶段门产物提交 `055b164`）。
- 用户答复原文（2026-12-11）：「批准推送」，并在编排器的 sha 回显问题中选择 **approved f4b8f44（推荐）**——批准落在闸门时呈报并经用户核对的短 sha `f4b8f44` 上。
- RULING PUSH: approved @f4b8f44242962205e99545634e41915717e4d4f6 | date=2026-12-11
- 批准范围：该 sha 及其后工作流自身只触及 `.planning/` 的文档提交（已机械核验：`f4b8f44..HEAD` 非 `.planning/` 路径数 = 0；裁定更新提交本身也只触及 `.planning/`）。31-05 据此执行推送（快进、经代理 `http://127.0.0.1:7897`、不 force、不推 tag）与单次 `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade`。
