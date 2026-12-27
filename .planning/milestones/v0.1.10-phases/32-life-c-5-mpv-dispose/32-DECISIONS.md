# Phase 32 决策记录（32-DECISIONS）

**用途：** 本阶段没有 CONTEXT.md；本文件是唯一认可的阶段级决策来源。阶段内各计划的分支判断、升级裁定与数据边界都以本文件的标记行为准——标记行行首关键词（`- F2-CLASS:`、`- F2-ESCALATE:`、`- F2-BUSY-LEGS:`、`- RULING` 等）由后续门与计划逐字消费。

**消费方式：**

- 32-01 写入 `## F2. 探针现场分类`（本文件当前唯一一节）；
- 32-02 追加推送闸门 §A（标记行与本阶段推送约束）；
- 32-03 追加裁定 §B（D1 变体菜单的用户裁定）；
- 32-06 追加 §C（阶段收尾清单）。
- 除本文件外，任何计划不得把会话内口头结论当作裁定依据。

---

## F2. 探针现场分类（32-01 写入）

- F2-CLASS: (b) factor=inprocess-bare-residual-terminate-sequencing | date=2026-12-11
- F2-ESCALATE: not-required class=(b) | date=2026-12-11

### 分类依据（逐细胞事实 + 两份保留现场）

**矩阵事实（`evidence/probe-2026-12-11/f2-matrix.log`，一次采集，5/5 细胞齐全，全部 exit 0、零崩溃、零 stderr，总耗时 48 s）：**

- F2-REPRO {"schema":"f2-repro-1","cell":"f1","exitCode":0,"crashed":false,"stderrTail":"","crtRedirect":"unavailable","errorMode":"ok","os":"windows"}
- F2-REPRO {"schema":"f2-repro-1","cell":"f2","exitCode":0,"crashed":false,"stderrTail":"","crtRedirect":"unavailable","errorMode":"ok","os":"windows"}
- F2-REPRO {"schema":"f2-repro-1","cell":"f3","exitCode":0,"crashed":false,"stderrTail":"","crtRedirect":"unavailable","errorMode":"ok","os":"windows"}
- F2-REPRO {"schema":"f2-repro-1","cell":"f4","exitCode":0,"crashed":false,"stderrTail":"","crtRedirect":"unavailable","errorMode":"ok","os":"windows"}
- F2-REPRO {"schema":"f2-repro-1","cell":"f5","exitCode":0,"crashed":false,"stderrTail":"","crtRedirect":"unavailable","errorMode":"ok","os":"windows"}

**逐条对照：**

- **(a) 不成立**——(a) 的定义性证据是「f1/f2（经子客户端 watch 的握手 + 真实 dispose）致损而 f4 干净」。矩阵中 f1（空闲握手经子客户端 + 真实 dispose）与 f2（同装配 + loop-file=inf 忙 WAV，即 F2 崩溃用例的隔离复刻，EOF→loop-restart 窗口）均干净退出。quit→teardown 握手链在子进程隔离下不是致损因子。
- **(c) 不成立**——(c) 的定义性证据是「f4（纯产品路径忙态 dispose）致损」。矩阵 f4（忙态 playing 直接 `parent.dispose()`，无 quit、无握手——既有测试从未走过的拆除节奏）干净退出。产品路径在本机一次采集内未致损。
- **(b) 成立（ elimination 排除法）**——F2 崩溃现场（`busy-handshake-ta-assert-partial.log`）的进程里实际运行过两个构造：idle 三段（P-quit / P-SHUTDOWN / P-残余 idle，**以裸 `terminateDestroy` 收尾**）先完成，随后 busy real-dispose 握手用例启动即触发 ta-canary 断言。矩阵把该进程里的每一个装配单独隔离开后，**全部干净**——说明致损成分不在任何单个装配，而在「崩溃进程有、矩阵细胞没有」的那一个构造差异上：**P-残余 形制 = quit→SHUTDOWN 握手之后立即裸 `terminateDestroy`**。f1/f2 在 SHUTDOWN 后走真实 `dispose()`（序言完整），f5 的裸拆除没有 quit 握手（core 从未启动退出链）——只有 P-残余 是「SHUTDOWN 已广播、core 退出链仍在运行时裸 `terminateDestroy`」的构造（32-RESEARCH §4.1：SHUTDOWN 到达 ≠ 退出链完成；`client.h` 的「don't call other functions concurrently on the same context」条款恰好覆盖这一窗口）。退出链重叠撕裂堆，ta canary 在**后续用例**的分配中才检出——这正是 F2 现场的形态（idle 三段完成、busy 用例中途断言）。结论：**测量方法问题，产品与握手链无罪**（f1/f2/f3/f4 全干净），致损因子是探针自己的「握手后裸残余拆除 + 同进程继续分配」时序。
- **F1 与 F2 的机制链一致**——`crash-run-wer-retry.log`（F1，0xC0000005 waitEvent-after-free，`Mpv._drain` 下的 `waitEvent` 闭包）与 F2 同为「拆除与仍在运行的 native 活动重叠」这一族：F1 是活泵窗口（bb75ecc 已裁定忙态走真实 dispose 修复），F2 是握手后裸残余窗口。两份现场与 `f2-matrix.log` 的关系一句话：**F1 是活泵窗口的前车之鉴（推动了静默泵构造），F2 是本次分类的起因（握手后裸残余的 ta-canary），f2-matrix.log 是本次重构后探针的全新一次子进程隔离采集，把每个装配单独排除**。
- **单次采集的诚实边界**——矩阵只跑了一次；SHUTDOWN→退出链的重叠窗口是时序竞争，一次干净通过不能排除间歇性触发（f2/f1 的一次通过同样受此限制）。因子点名是「矩阵逐细胞事实 + 两份现场」允许范围内的最佳归因，不是确定性证明。proceed 分支的采集恰恰是检验仪器：ten-segment 的 P-残余 段将在自己的子进程里以同构造重采——若竞争命中，崩溃只污染该细胞并如实入账（32-03 的决策数据）。

**f5 检出力边界（FLAGGED）：** f5（bb75ecc 静默泵裸拆除 + 25 轮 × 40 条 `getPropertyAsync('demuxer-lavf-list')` 的 mpv_node 分配 churn）存活 ≠ 静默损坏不存在——检出力受 churn 体量限制（1000 条属性读的分配量）；更小的越界写或恰好的元数据破坏可能不被 canary 检出。f5 的干净退出只支持「该构造在本机一次运行内未触发可检出损坏」，不支持「安全」。

### 缓解降级记录（诚实）

本机（Windows x64）矩阵全细胞 `crtRedirect=unavailable`、`errorMode=ok`：release `ucrtbase.dll` 打开成功但不含 `_CrtSetReportMode` / `_CrtSetReportFile` 导出（lookup 错误码 127——两者是调试 CRT 专属符号）；`kernel32.SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX)` 生效（进程级，机器设置零触碰）。后果如实记录：本机断言文本无法重定向进 stderr（无文本可摘录），崩溃细胞仍经 exitCode/crashed 入行，GP-fault 对话框仍被抑制。缓解降级未伪造 ok，也未让任何细胞失败。

### mpv 上游可报告性判断

本分类指向的是**使用模式**而非 libmpv 缺陷：SHUTDOWN 广播后立即裸 `mpv_terminate_destroy` 与 core 仍在运行的退出链重叠，落入 `client.h`「it's not safe to call other functions concurrently on the same context」的既有禁令——对 stock mpv v0.42.0 的行为报告**本阶段不提出**。若阶段收尾时用户仍希望向 mpv 上游确认「quit 的 SHUTDOWN 广播与 terminate_destroy 的安全间隔」这一行为问题，该报告只涉及 stock 行为观察、不涉及 RE 派生内容，但必须如实注明证据来自 vendored GPL 构建（非官方二进制）；提出与否记为决策数据，由用户在阶段收尾裁定，不由本计划执行。

### 对 D1 / T-BLOCK 数据边界的影响（32-03 菜单注记）

- V1（libmpv 握手）与活泵观察的安全性：矩阵 f1/f2/f3 单次干净支持「握手链本身可测」，但 (b) 因子的存在把「SHUTDOWN 后残余拆除」列为测量侧风险点——32-03 的 D1 菜单在评估 V1 分支时应把「残余段以子进程隔离采集」作为前置条件，并在忙段数值上保留单次采集的间歇性注记。
- T-BLOCK / 双口径数据：proceed 分支（F2-ESCALATE 见下）的 ten-segment 采集以子进程逐危险场景变体进行——每段崩溃只污染自己的细胞；同进程序列效应（本分类命名的因子）从此不再污染测量。

### F3. I-helper 隔离 abort/hang 发现（32-01 采集写入，2026-12-12）

- F3: helper-isolate-terminate-abort first-run=exit-3-stderr-empty second-run=exit-3-stderr-empty reproducible=yes busy-side=hang-killed-at-cell-bound-120s | date=2026-12-12

**两个数据点：**

1. **首次隔离采集**（`evidence/probe-2026-12-11/run1-crashed-first-collection.log`，2026-12-11）：`I-helper:idle`（唤醒回调置空后，helper isolate 内 `MpvLibrary.open(path: resolvedPath)` + `terminateDestroy` 裸句柄——32-RESEARCH §4.2 的 V2 推荐载体）以 exit code 3（CRT `abort()`）崩溃，stderr 为空，零测量行；串行 harness 按当时设计在首个失败细胞停止。
2. **被授权的全新采集**（`evidence/probe-2026-12-11/run1.log`，2026-12-12，用户裁定见 32-01-SUMMARY 采集历史节）：`I-helper:idle` **完全同签名复现**（exit 3、stderr 空、0 行）→ **可复现发现，非间歇**；新数据点 `I-helper:busy`（回调置空先于 loadfile、core 忙态播放、helper 内 terminate_destroy）**挂死**——触到 120 s 细胞挂起边界被 sigkill（exit -9）、零测量行。

**机制边界（如实）：** 崩溃/挂死的 native 侧机制未定性——stderr 为空与本机缓解降级一致（release `ucrtbase.dll` 不含 `_CrtSetReportMode`/`_CrtSetReportFile` 导出，见上方缓解降级记录；CRT 报告走被抑制的调试器路径）。`Isolate.run` 闭包只捕获 `int` + `String?`（sendability 合同满足——send 失败会在父 isolate 抛错走 exit 1，不是 exit 3）。exit 3 = CRT abort，非 Dart 异常。

**对 D1 菜单的影响（32-03 用户裁定输入）：** V2（一次性 helper isolate 承载第 5 步）的核心机制在本机 Windows 上 idle 态必崩（两次同签名 abort）、忙态必挂（120 s 边界 kill）——RESEARCH §4.2「V2 是唯一对 core 卡死有硬上界的承载」的主张在本机被实测否定（helper 自己都到不了完成点）。菜单含义：V2 单独承载在 Windows 上不可行（除非 F3 定性后发现可修复的用法因子）；V1（握手）在矩阵 f1/f2/f3 干净、V3（有界等待）可与任何承载组合——V2 的角色（如仍要）需先过 F3 定性。修复路径、变体取舍由用户在 32-03 门槛裁定；本计划不改产品代码。

**采集历史注记：** I-helper:idle 共运行两次（首次 = 原计划采集；第二次 = 用户授权的全新采集），均崩溃同签名；I-helper:busy 仅运行一次（授权采集中），挂死。两份日志（`run1-crashed-first-collection.log` 失败现场 + `run1.log` 授权采集）都在 `evidence/probe-2026-12-11/`，本地不提交。

---

## A. 推送闸门——探针六腿取证（32-02 Task 1 写入，2026-12-12）

### 待推送范围与闸门时尖端

- 闸门时 HEAD：`9718fc8e7b7ba5326d4e7a8a9c602bf5aaa188c7`（短 sha **9718fc8**——呈报与用户批准回复都用这串短 sha 对照）
- origin/feat/mpv-master-upgrade 尖端：`9c74e5552a0cccbf7676f62da5bb901d1093a59b`（31-05 批准推送的尖端）
- 待推送：`origin/feat/mpv-master-upgrade..HEAD` 共 **20 个提交**，三类：
  1. **31 阶段收尾（5 个，全部只触及 `.planning/`）**：`1d3c017`（31-05 台账）、`4bca24f`（六腿 FLKE-PROBE 附录）、`f40f526`（31-05 收尾文档）、`3f11917`（31 复验）、`59b3504`（31 阶段收尾）。注：31 的 evidence 台账按 31 阶段策略入库，不在本阶段证据预检范围。
  2. **32 阶段规划（11 个，全部只触及 `.planning/`）**：`f962827`（研究）、`1b92873`（模式）、`093a154`（验证策略）、`0b7745c`（六计划）、`c7d6711`、`438ff77`、`1538fba`、`bb75ecc`、`c00c57e`、`ffa067a`、`5fa95f7`（检查器轮次修订与 STATE）。
  3. **32-01 执行（4 个）**：
     - `0518656`（test）逐文件：`packages/mpv_kit/test/f2_repro_test.dart`（+133，F2 矩阵 harness）、`packages/mpv_kit/test/fixtures/f2_cell.dart`（+217，五因子细胞 + CRT/SetErrorMode 缓解）
     - `5bdd100`（docs）：`32-DECISIONS.md` §F2 分类
     - `c25a62f`（test）逐文件：`packages/mpv_kit/test/dispose_probe_test.dart`（+122，spawn harness）、`packages/mpv_kit/test/fixtures/c5_probe_cell.dart`（+670，段实现）、`32-DECISIONS.md` §F3
     - `9718fc8`（docs）：32-01 收尾（SUMMARY + STATE/ROADMAP/WINDOWS，全 `.planning/`）

**逐文件核验结论**：触及 `packages/` 的只有 32-01 的两个 test 提交，全部位于 `packages/mpv_kit/test/`（探针测试与 fixture）；零 `native/`、`tools/`、`.github/` 改动；零产品源码（`lib/`）路径。产品路径无未提交改动（带 pathspec 排除的 `git status` 无输出）。

### 证据策略预检

`git log --format= --name-only origin..HEAD -- .planning/phases/32-life-c-5-mpv-dispose/evidence` 为空——本阶段 probe/ci/golden 证据零入库（与 31 相反，by design）；`evidence/` 目录保持未跟踪。

### 本地门禁（推送前最后确认，2026-12-12 实测）

- `dart analyze --fatal-infos`（packages/mpv_kit，钉住 bundle v0.1.9 环境前缀）：**No issues found**
- `dart test test/f2_repro_test.dart`：**All tests passed!**（约 48 s，5/5 F2-REPRO 细胞干净；输出落 `.planning/tmp/`，未触碰已采集证据）
- `dispose_probe_test.dart` **不重跑**：本机采集已在 32-01 完成并被授权记录（14/16 细胞、≥12 行门过），采集纪律不因推送门重开

### 32-01 本机判读要点（呈报数据）

- **F2 分类结论**：`- F2-CLASS: (b) factor=inprocess-bare-residual-terminate-sequencing` + `- F2-ESCALATE: not-required class=(b)`——五细胞矩阵（f1–f5）全干净，排除 (a) 握手链与 (c) 产品路径；致损因子是探针自己的「SHUTDOWN 后裸残余拆除 + 同进程继续分配」时序。测量方法问题，产品与握手链无罪。
- **探针在推送尖端中的形态（CI 影响，须知情）**：两套测试文件（`dispose_probe_test.dart` + `f2_repro_test.dart` + 两个 fixture）随尖端入库，是 package:test 默认套件成员——native-verify 六个 Dart 测试腿的 `dart test` 会执行它们。`dispose_probe_test.dart` 无跳过守卫、末尾 `expect(failures, isEmpty)`：**F3 是已知的确定性本机失败**（I-helper:idle 两次同签名 abort exit 3、I-helper:busy 挂死 120 s kill），Windows 两腿的探针大概率按同形态累积失败 → 腿红（除非 CI Windows 行为不同）；macOS/Linux 两腿的 I-helper 行为按 A1/A6 未实测。崩溃容忍 harness 保证单细胞失败不饿死其余测量——即使腿红，其余 14 个细胞的 C5-PROBE 行仍在该腿日志里。按计划纪律：run 不绿时 attempt/job 结论/失败原文如实入账、不 rerun、不改码、停下汇报。要不要带着这个已知风险推送，由用户裁定。
- **十段数值要点（本机授权采集 run1.log，16 细胞表见 32-01-SUMMARY）**：忙/闲差小——P-同步全拆 busy max 14925µs vs idle max 14595µs（忙态不放大同步拆除段）；大数值集中在 core 退出链——P-SHUTDOWN:idle 50054µs、P-async:idle 64642µs、多细胞 disposeWall ~50–68 ms；helper 阻塞口径 vs 同步基线——I-helper 两细胞无数值（F3 崩溃/挂死），V2 承载被本机实测否定；H-join:stuck-source 23210µs 测得，未触 120 s 顶。
- **缓解降级（诚实）**：本机 crtRedirect=unavailable（release ucrtbase 缺调试 CRT 导出）、errorMode=ok——CI 腿上若崩溃，断言文本能否摘录取决于各 runner 的 CRT 形态。

### 裁定（用户，2026-12-12）

- RULING PUSH: hold | date=2026-12-12

**Hold 理由（用户原文）：**「先修探针再推」——I-helper 两细胞的已知确定性套件失败（F3）要先经计划修订修掉，再在新尖端重走一次新的推送闸门。

**后续路径：** 32-01 修订（I-helper 两细胞改为记录性发现语义——套件在所有腿上通过、F3 作为逐腿数据照常捕获）→ 在新尖端重走推送闸门（重新呈报 + 重新批准，批准落在用户亲眼核对的新短 sha 上）→ Task 2 按原文执行（attempt=1 纪律不变、单次派发）。本节呈报事实（待推送清单、本地门禁、判读要点）保持原样留档；新闸门在新尖端重新生成呈报材料。

### 重走呈报（post-amendment tip，32-02 Task 1A，2026-12-12）

**前置条件核验：** `dispose_probe_test.dart` 含 C5-FINDING 契约（grep 退出 0）；本节上方的历史 `- RULING PUSH: hold | date=2026-12-12` 行原样保留——本节之后的新裁定行以**最后一条生效**，Task 2 只认最后一条。

- **闸门时 HEAD：`132173a9cfa7b00ef987b9693b2b8d6172cd44c6`**（短 sha **132173a**——呈报与批准回复都用它对照）
- origin 尖端不变：`9c74e5552a0cccbf7676f62da5bb901d1093a59b`
- 待推送：`origin..HEAD` 共 **23 个提交**（git 实际清单，非拼接）= 原 20 个 + `4c1c93f`（32-02 hold 收尾元数据，全 `.planning/`）+ `93fe27d`（修订轮计划文档：32-01-PLAN/32-02-PLAN/32-03-PLAN，全 `.planning/`）+ `132173a`（修订提交，见下）

**产品路径逐文件（本轮新增的唯一产品触及提交）：**

| 提交 | 类型 | 逐文件 |
| ---- | ---- | ------ |
| `132173a` | fix(32-01) | `packages/mpv_kit/test/dispose_probe_test.dart`（+110/−25，C5-FINDING 契约 + 测得细胞契约收窄为两条断言）；`.planning/phases/32-life-c-5-mpv-dispose/32-01-SUMMARY.md`（+18，Amendment 节） |

全范围扫描：待推送 23 提交中触及 `packages/native/tools/.github/` 的仍只有三个 test 提交（`0518656`、`c25a62f`、`132173a`），全部位于 `packages/mpv_kit/test/`；零 `native/`、零 `tools/`、零 `.github/`、零产品源码（`lib/`）路径；无 `mpv_kit_video` 改动。产品路径无未提交改动（pathspec 排除检查无输出）。

**证据策略预检：** 待推送提交里 32 阶段 evidence 路径数为 0（`run2-amendment.log` 保持本地未跟踪）。

**本地门禁（新 tip 实测，2026-12-12）：**

- `dart analyze --fatal-infos`（packages/mpv_kit，钉住 bundle v0.1.9 前缀）：**No issues found**
- `dart test test/f2_repro_test.dart`：**All tests passed!**（48 s，5/5 F2-REPRO；输出落 `.planning/tmp/`）
- `dispose_probe` 本机绿（**引用修订的已记录运行 `evidence/probe-2026-12-11/run2-amendment.log`，不重跑采集**）：`All tests passed!`（5:22 wall），**14 行 C5-PROBE**（14 个非 I-helper 细胞全测得，≥12 门过）+ **2 行 C5-FINDING**（本机本次结局：`I-helper:idle` kind=timeout exitCode=-9；`I-helper:busy` kind=crash exitCode=1——与 run1 的 crash-3/hang-9 不同签名，逐次结局波动如实入档、机制未定性，这正是把结局改为逐腿记录数据的动机）

**Amendment 语义（呈报核心）：** I-helper 两细胞照常运行、绝不 skip——通过产 C5-PROBE 行、崩溃/挂起产 `C5-FINDING {"schema":"c5-finding-1",...}` 行（键序 schema/cell/kind/exitCode/stderrTail/os，只进日志不进断言）；最终断言 = 转发 C5-PROBE 行 ≥ 12 且除 I-helper 外每个细胞 exit 0；红色测量细胞仍套件失败。

**hosted 六腿预期（legs 全绿）：** 每条 Dart 测试腿的探针产 **14 条 C5-PROBE 行（该腿 I-helper 崩溃/挂起时）或 16 条（通过时）**，≥12 门两种都满足——**腿绿是预期结局；逐腿的 C5-FINDING 行是 F3 的平台数据点（pass 凭证，不是失败）**，进 32-03 的 D1 菜单消费。

### 重走裁定（2026-12-12）

- RULING PUSH: hold | date=2026-12-12

「闸门 A 重走（post-amendment tip `132173a`）后用户再度暂缓——修订后探针已就位，闸门可随时再走；三平台数据保持未采集」

---

## B. 阶段裁定——变体、有界等待、命名与阻塞目标（32-03 Task 1 写入，2026-12-12）

**Plan A 数据入径说明：** 32-02 的 hosted 探针腿已按用户 Plan A 裁定合并进 32-06 的单次派发——本闸门的裁定依据 = (i) 机制事实 + (ii) 本机 Windows 十段/十六细胞数值 + (iii) 显式余量策略，三者共同构成；三平台对照数值由 32-06 的单次派发落地后补进本节。本节由 Task 1 从 32-01-SUMMARY（含 Amendment 节）、§F2/§F3 与本地 run 日志再生成；B3 的四条 RULING 行由 Task 2 在用户裁定后落盘（本任务不写裁定行）。

### B1. 数据基础

#### (i) 机制事实（平台无关 by construction）

- **F1 泵停转竞态（§F2 机制链；现场 `evidence/probe-2026-12-11/crash-run-wer-retry.log`）：** 0xC0000005 waitEvent-after-free——活泵窗口（`Mpv._drain` 零定时器续延 × libmpv `client.c:380-384` 的回调置空语义）与拆除重叠。这是 Dart 事件循环 × libmpv 契约的交互，**平台无关** by construction；bb75ecc 已裁定忙态走真实 dispose 修复。→ 任何 v1 族裁定都必须携带 F1 要求的**显式泵停转原语**（置空 wakeup + 排空静默确认，api_freeze 只增候选）。
- **F2 分类（`- F2-CLASS: (b) factor=inprocess-bare-residual-terminate-sequencing`；现场 `evidence/probe-2026-12-11/busy-handshake-ta-assert-partial.log`）：** 五细胞子进程矩阵（f1–f5，`f2-matrix.log`）全干净，排除 (a) 握手链与 (c) 产品路径——**测量方法问题，产品与握手链无罪**；致损因子是探针自己的「SHUTDOWN 后裸残余拆除 + 同进程继续分配」时序。→ 十段采集已全部改为子进程逐场景隔离，本节数值不受该因子污染；SHUTDOWN→退出链重叠窗口的单次采集间歇性注记保留。
- **F3：V2 在 Windows 上 REFUTED（`- F3: helper-isolate-terminate-abort … reproducible=yes`）：** I-helper:idle 两次隔离运行**同签名 abort**（exit 3、stderr 空、0 行）→ 可复现；I-helper:busy 挂死触 120 s 细胞边界被 kill（exit -9）。32-RESEARCH §4.2「V2 是唯一对 core 卡死有硬上界的承载」的主张在本机被实测否定——helper 自己到不了完成点。run2-amendment 再采时两细胞结局换签名（idle→timeout/-9、busy→crash/1）：逐次结局波动如实入档、native 侧机制未定性（本机 release ucrtbase 缺调试 CRT 导出，断言文本不可摘录）。→ **V2 单独承载在本机不可行**（除非用户裁定存在可修的使用因子并回到 32-01 受控重测）；下表 D1 菜单的 V2 项标 **REFUTED**。

#### (ii) 本机 Windows 十段/十六细胞数值表

来源（每行数值逐字对照本地日志的 `C5-PROBE` / `C5-FINDING` 行；两份日志本地不提交、零入库）：`evidence/probe-2026-12-11/run1.log`（2026-12-12 授权采集，14/16 细胞测得）与 `evidence/probe-2026-12-11/run2-amendment.log`（2026-12-12 修订验证重采，14 行 C5-PROBE + 2 行 C5-FINDING，`All tests passed!`）。判读表另见 32-01-SUMMARY「16-Cell Collection Table」与其 Amendment 节。数值列 = 两采较大值。

| 段/场景 | run1.log | run2-amendment.log | 取值 (µs) | 判读 |
|---|---|---|---|---|
| P-prologue:bridged-blocked | 5550 | 4758 | **5550** | D2 bound 输入（V3 序言，blocked reader 下） |
| P-shutdown:blocked-readers | 4912 | 6271 | **6271** | D2 bound 输入（最慢桥 shutdown） |
| P-shutdown:idle-bridge | 33 | 29 | 33 | 空闲桥 shutdown 近零 |
| P-quit:idle | 1567 | 2795 | **2795** | v1 族阻塞段（quit 分发，跨状态最大） |
| P-SHUTDOWN:idle | 50054 | 58051 | 58051 | **不阻塞平台线程**——SHUTDOWN 等待在 isolate 事件循环上泵 |
| P-残余:idle | 1945 | 2377 | **2377** | v1 族阻塞段（SHUTDOWN 后残余 terminate，idle） |
| P-quit:busy | 2178 | 1551 | 2178 | 忙态不放大 quit 分发 |
| P-SHUTDOWN:busy | 10217 | 9742 | 10217 | 同上不阻塞 |
| P-同步全拆:busy-after-handshake | 5136 | 5377 | **5377** | **v1 残余段的忙态实测**（握手后 terminate 全墙钟） |
| P-同步全拆:idle（max，10 样本） | 14595 | 15299 | 15299 | 现状同步路径基线 |
| P-同步全拆:busy（max，10 样本） | 14925 | 13790 | 14925 | 现状同步路径忙态基线 |
| P-async:idle | 64642 | 62290 | **64642** | 现状路径最差单段实测（在途 async 请求的 `mpv_wait_async_requests`） |
| H-join:stuck-source | 23210 | 20845 | **23210** | 卡死源端到端（现状路径；未触 120 s 顶） |
| I-spawn:idle（max，20 样本） | 31957 | 32970 | 32970 | V2 spawn 开销（moot：V2 REFUTED） |
| I-helper:idle | crash exit 3 | timeout exit -9 | —（0 行） | **F3 数据点**（C5-FINDING） |
| I-helper:busy | hung kill exit -9 | crash exit 1 | —（0 行） | **F3 数据点**（C5-FINDING） |

**忙/闲判读：** 忙态不放大同步拆除段（P-同步全拆 busy max 14925 vs idle max 15299）；大数值集中在 core 退出链——P-SHUTDOWN:idle 50054/58051µs（事件等待，不占线程）、P-async:idle 62290/64642µs、disposeWall ~50–73 ms。I-helper 两细胞两采均无测量行（F3）。

#### (iii) 余量策略（FLAGGED ASSUMPTION: margin strategy covers unmeasured legs, LIFE-02）

T-BLOCK 上界 = 本机最忙态 worst-case × **显式安全因子**（默认建议 **×10**）。因子参照先例：actions/runner-images **#14181**——macos-15-arm64 一次镜像回归使进程创建密集的测试慢约 **22×**（closed unfixed；台账行见 `31-FLKE-03-SWEEP.md`）——托管 macOS 的性能可随镜像变化一个数量级，绝对时间余量不能只按本机比例外推；×10 是对 22× 先例的下探建议，因子取值是 T-BLOCK 裁定的一部分。

**caveat（写进 T-BLOCK 裁定行）：** macOS/Linux 未实测，余量策略覆盖；因子不足时 32-06 的托管慢腿如实失败（有界断言的唯一允许例外），不重跑，失败本身成为新裁定数据。

**FLAGGED（忙态代表性）：** 循环播放本地 WAV 的忙态不等于真实 4K / 网络流负载下的忙态；目标值按「本机最忙态 worst-case × 因子」设定并由用户裁定，本节如实记录这一边界。

### B2. 裁定菜单（含余量标注）

按 32-RESEARCH §4.4 矩阵用 B1 数据判读后的选项表（V2 已被 F3 在 Windows 上 REFUTED；三平台对照由 32-06 落地后补进本节）：

| 编号 | 问题 | 依据数据与建议 | 备选及其后果 |
|---|---|---|---|
| D1 | 变体组合（第 5 步载体） | V2 已被 F3 在 Windows 上 **REFUTED**（I-helper:idle 两次同签名 abort、I-helper:busy 挂死——机制未定性、逐次结局波动）。握手链数值干净：quit 分发 max 2795µs、SHUTDOWN 等待不占线程（50054/58051µs 事件循环泵）、残余段 idle 2377µs / 忙态实测 5377µs（P-同步全拆:busy-after-handshake）——残余段可被 T-BLOCK 数值覆盖。**推荐 `v1+v3`**：libmpv 握手（quit → 子客户端收 SHUTDOWN → 残余 terminate 仍在平台线程）+ F1 要求的显式泵停转原语（api_freeze 只增候选）+ 有界等待（序言/桥 shutdown 输入已本地实测 5550/6271µs） | `v1`（握手单用 + 泵停转原语：残余 terminate 仍在平台线程，语义是「数值有界」而非「结构性移出」；极端场景 #12294/#12566 分钟级风险数值上保留）；`v2-fixable-factor-retest`（用户裁定 F3 因子可修：**32-04 不开工**，回到 32-01 做因子修复 + 一次受控矩阵重跑——不是开放返工；但 F3 两采四数据点签名各不相同，「可修因子」是否存在本身未证实）；`other-mechanism-needs-replan`（研究菜单之外的机制，例如 media_kit 式延迟销毁——研究已点名 5 s 延迟不可观测的显式反模式，选它需要重新规划，**32-04 不开工**） |
| D2 | 有界等待：采用与否、上界、显式 API | 若 D1 含 v3：**建议 adopt**。bound 算式 = 本机实测序言 5550µs + 最慢桥 shutdown 6271µs = 11821µs × 至少 10 倍余量 = 118210 → 向上取整 → **建议 `bound=120000us`**（120 ms；同时 ≥ 忙态第 5 步全程实测 ~17 ms 的 7×，idle 第 5 步 ~55–63 ms 也在界内）；api 建议 **`coreDisposed`**（`Future<void> get coreDisposed`，挂在 Mpv 上；dartdoc 写明「`Player.dispose()` 返回 ≠ core 已消失」的窗口口径与弃置语义） | `bounded-wait=reject api=none`（disposeAsync 完成即 core 消失，Player.dispose 语义不变；代价：卡死场景下 Future 完成无上界，弃置 + 上报语义承担——与 D1 含 v3 不一致，一致性门要求 D1 含 v3 ⇔ D2 adopt）；adopt 但 api 换 `whenCoreDisposed()`（方法形态）或自定标识符——只改形态不需要重新规划 |
| D3 | 异步入口命名 | 建议 **`disposeAsync`**（ARCHITECTURE 暂名；与既有 `getPropertyAsync` 命名族一致） | `disposeAsyncCore` / `closeAsync` / 自定标识符——名字进 api_freeze baseline、barrel 可见性、dartdoc 与 CHANGELOG，32-04 按裁定名施工 |
| T-BLOCK | LIFE-02 阻塞目标值 | blockTargetUs = 本机最忙态 worst-case（裁定变体下平台线程最长连续阻塞段）× 显式安全因子、向上取整。v1 族阻塞段 = quit + 残余：quit 跨状态 max 2795µs + 残余忙态实测 max 5377µs = 8172µs × **因子 ×10** = 81720 → 向上取整 → **建议 `blockTargetUs=90000us factor=10`**（90 ms；同时覆盖卡死源实测 23210µs 的 ~3.9× 与现状最差单段 P-async 64642µs 的 ~1.4×——后两个组合在 v1 下未直接实测，由余量策略覆盖）。计划文本示例 20000us（2 ms × 10）只覆盖 idle 残余段，对忙态残余 5377µs 仅 3.7×、对 P-async 65 ms 失守，不建议。caveat「macOS/Linux 未实测，余量策略覆盖；慢腿失守即如实失败并成为新裁定数据」写进裁定行 | 更宽（如 200000：降低托管慢腿失守概率，验收变松）/ 更紧（如 60000：验收更硬，但卡死源 23210µs 仅 2.6×、P-async 65 ms 失守）/ 因子换档（×5 → 45000；×20 → 180000）——数值与因子都由用户定，32-04 的测试常量与 32-06 的六腿断言都跟它走 |

**Amendment 注记（2026-12-12，红腿托管 run 48805988907 之后）：** 本表 T-BLOCK 行的 90000×10 建议已被 macOS 数据点（108780µs，1.21× 越行）触发重定——最新裁定见 §B3 的 re-target 行（`blockTargetUs=200000us factor=25`，用户授权「解决问题」）；读取语义 = 最后一条生效，32-04 测试常量与 32-06 六腿断言跟最新一条走。

**呈报必读的三件事（裁定前请逐条确认知情）：**

1. **D1=v1 族的语义差异（FLAGGED ASSUMPTION: V1-family semantics）**：残余 terminate 仍在平台线程上——验收是数值门（quit + 残余段 ≤ T-BLOCK），不是「结构性移出」；「不定长度的 core 拆除不再长时间占用创建它的 isolate」由数值承载而非线程模型承载。极端场景 #12294/#12566 的分钟级尾部风险数值上保留。
2. **D2 adopt 的代价**：`Player.dispose()` 完成时 core 可能尚未消失——`player.mpv.handle` 在窗口期是「正在死而不是已死」；`coreDisposed` 的 dartdoc 必须写明这一窗口口径；Phase 33 的 lease 衔接正是为这个窗口设计的。
3. **V2 的 REFUTED 状态与 `v2-fixable-factor-retest` 的代价**：F3 两细胞两次采集共四个数据点、签名各不相同（crash3/crash3 + hang-9 与 timeout-9/crash1）——「可修因子」是否存在本身未证实；选受控重测 = 32-04 不开工，回到 32-01 做因子修复 + 一次受控矩阵重跑，D1 裁定延后。

### B3. 裁定行（Task 2 落盘）

本任务不写裁定行。Task 2 在用户答复后于本节末尾追加四条 RULING 行（31-DECISIONS 先例形制：每条独占一行、机器可读关键词开头、以 ` | date=YYYY-MM-DD` 结尾、关键词之后可附用户原话不含竖线）：

- `- RULING D1: v1|v1+v3|v2-fixable-factor-retest|other-mechanism-needs-replan …`
- `- RULING D2: (bounded-wait=reject api=none|bounded-wait=adopt bound=<正整数><us|ms> api=<标识符>) …`
- `- RULING D3: name=<标识符> …`
- `- RULING T-BLOCK: blockTargetUs=<正整数> factor=<正整数> caveat=macos-linux-unmeasured …`

一致性由落盘时自查保证：D1 含 v3 ⇔ D2 adopt；D2 adopt ⇔ api 给出标识符；T-BLOCK 行必带 factor 与 caveat；`other-mechanism-needs-replan` / `v2-fixable-factor-retest` 出现时该行注明「32-04 不开工」（前者回到规划，后者回到 32-01 的受控重测）。验证门核对四条 RULING 行、令牌零明文与产品路径零改动（以裁定提交的父为基线）。

### 裁定落盘（Task 2，2026-12-12）

**用户裁定原文（2026-12-12）：「全都选择你推荐的吧」——四项均按 §B2 建议项落盘**（阻塞检查点逐条呈报后的用户答复；性质 = 用户对推荐组合的显式委托，逐字留档。检查点曾出现一次「用户未答复即自动推进」的编排请求，执行器按 gate 语义拒绝并等待——裁定只在用户原文到达后落盘。用户在 32-06 闸门 C 保留对实现的否决权；如需改裁，修订回路回 32-03 重走。）

- RULING D1: v1+v3 用户裁定原文「全都选择你推荐的吧」——四项均按 §B2 建议项落盘（libmpv 握手 + F1 显式泵停转原语 + 有界等待；残余 terminate 仍在平台线程 = 数值有界语义非结构性移出） | date=2026-12-12
- RULING D2: bounded-wait=adopt bound=120000us api=coreDisposed 用户裁定原文「全都选择你推荐的吧」——四项均按 §B2 建议项落盘（bound 算式 = 序言 5550µs + 最慢桥 shutdown 6271µs = 11821µs × ≥10 = 118210 → 向上取整 120000us；dartdoc 写明「Player.dispose() 返回 ≠ core 已消失」窗口口径与弃置语义） | date=2026-12-12
- RULING D3: name=disposeAsync 用户裁定原文「全都选择你推荐的吧」——四项均按 §B2 建议项落盘（与 getPropertyAsync 命名族一致；进 api_freeze baseline、barrel、dartdoc、CHANGELOG） | date=2026-12-12
- RULING T-BLOCK: blockTargetUs=90000 factor=10 caveat=macos-linux-unmeasured 用户裁定原文「全都选择你推荐的吧」——四项均按 §B2 建议项落盘（单位 µs；算式 = quit 2795µs + 残余忙态 5377µs = 8172µs × 10 = 81720 → 向上取整 90000µs；因子是对 macOS/Linux 未实测腿的覆盖，慢腿失守即如实失败并成为新裁定数据） | date=2026-12-12

落盘时一致性自查：D1=v1+v3 含 v3 ⇔ D2=adopt ✓；D2 adopt 带 api 标识符（coreDisposed）✓；T-BLOCK 带 factor=10 与 caveat=macos-linux-unmeasured ✓（blockTargetUs=90000，单位 µs）。菜单的 `v2-fixable-factor-retest` 与 `other-mechanism-needs-replan` 未被选择 → **32-04 按裁定开工**，不回 32-01、不回规划。

### T-BLOCK 越行重定（Amendment 2026-12-12，用户授权「解决问题」——红腿托管 run 48805988907 之后）

**红腿数据点（按 T-BLOCK 裁定行自己的 caveat 设计成为新裁定数据）：** macOS-15 腿阻塞实测 **108780µs**——1.21× 超过原 90000µs ×10 目标（越行如实失败、不重跑）；Linux ×2 腿全绿（796–30273µs ≤ 90000µs）。用户在呈现的修复路径「T-BLOCK 重定（如 130000–200000µs 或 factor 15–20）」之后授权「**解决问题**」（2026-12-12）——越行裁定行追加如下（历史行原样保留）：

- RULING T-BLOCK (re-target): blockTargetUs=200000us factor=25 caveat=macos-linux-unmeasured | date=2026-12-12

推导与出处：macOS 实测 108780µs × 1.84 余量 ≈ 200000；本机 v1 族 worst（8172µs = quit 2795 + 残余忙态 5377）的因子重算 200000/8172 ≈ 24.5 → 25；出处 = 用户在呈现区间「130000–200000µs 或 factor 15–20」之后授权「解决问题」（2026-12-12），200000 取呈现区间上沿——以 1.84× 覆盖 macOS 实测，同时远低于无界挂起。

**T-BLOCK 读取语义：最后一条生效**——32-04（测试常量）与 32-06（六腿断言与判读）都读最新一条 T-BLOCK 裁定（即上行 blockTargetUs=200000us factor=25）；上行 blockTargetUs=90000 factor=10 为历史记录。

---

## C. 推送闸门——整阶段尖端、唯一派发（32-06 Task 1 写入，2026-12-11）

### 待推送范围与闸门时尖端

- 闸门时 HEAD：`83150915a3e35270d98551a593ed66bdc53ad460`（短 sha **8315091**——呈报与用户批准回复都用这串短 sha 对照）
- origin/feat/mpv-master-upgrade 尖端：`9c74e5552a0cccbf7676f62da5bb901d1093a59b`（31-05 批准推送的尖端；`git ls-remote` 只读复测与本地一致，2026-12-11）
- 待推送：`origin/feat/mpv-master-upgrade..HEAD` 共 **37 个提交**（快进），四类：
  1. **31 阶段收尾（5，全部只触及 `.planning/`）**：`1d3c017`（31-05 台账）、`4bca24f`（六腿 FLKE-PROBE 附录）、`f40f526`（31-05 收尾文档）、`3f11917`（31 复验）、`59b3504`（31 阶段收尾）
  2. **32 规划与裁定（23，全部只触及 `.planning/`）**：`f962827`（研究）、`1b92873`（模式）、`093a154`（验证策略）、`0b7745c`（六计划）、`c7d6711`/`438ff77`/`1538fba`/`bb75ecc`/`c00c57e`/`ffa067a`/`5fa95f7`（检查器轮次与 rescopes）、`75eb746`（Plan A 单次派发合并）、`183a863`/`d033b8d`/`f9c63df`（裁定菜单与四条 RULING）、`c71f08a`（VALIDATION 回填）、`c2dc78d`（32-03 收尾）、`93fe27d`/`4c1c93f`/`1711542`/`9718fc8`（amendment 轮与闸门 A 两次 hold 留痕）、`d4404aa`（32-04 收尾）、`8315091`（32-05 收尾）
  3. **32-01 执行（4）**：`0518656`（test，F2 矩阵）、`5bdd100`（docs，§F2 分类）、`c25a62f`（test，十段探针）、`132173a`（fix，Amendment——唯一混合提交）
  4. **32-04/32-05 执行（5）**：`45e11d2`（fix，载体）、`88cff4b`（test，缓解阀）、`f9cda32`（fix，player 换载体）、`7f00c5f`（docs，契约文档）、`1300a3d`（test，dispose 期注入组）

### 逐文件清单（触及 `packages/` 的全部 8 个提交——本阶段产品路径全集）

| 提交 | 类型 | 逐文件 |
| ---- | ---- | ------ |
| `0518656` | test(32-01) | A `packages/mpv_kit/test/f2_repro_test.dart`；A `packages/mpv_kit/test/fixtures/f2_cell.dart` |
| `c25a62f` | test(32-01) | A `packages/mpv_kit/test/dispose_probe_test.dart`；A `packages/mpv_kit/test/fixtures/c5_probe_cell.dart` |
| `132173a` | fix(32-01) | M `packages/mpv_kit/test/dispose_probe_test.dart`（同提交另 M `.planning/…/32-01-SUMMARY.md` Amendment 节） |
| `45e11d2` | fix(32-04) | M `packages/mpv_kit/lib/src/core/mpv.dart`；M `packages/mpv_kit/test/api_freeze_test.dart`；M `packages/mpv_kit/test/mpv_test.dart` |
| `88cff4b` | test(32-04) | M `packages/mpv_kit/test/fixtures/c5_probe_cell.dart`；M `packages/mpv_kit/test/fixtures/f2_cell.dart` |
| `f9cda32` | fix(32-04) | M `packages/mpv_kit/lib/src/player/player.dart`；M `packages/mpv_kit/test/mpv_test.dart` |
| `7f00c5f` | docs(32-04) | M `packages/mpv_kit/CHANGELOG.md`；M `packages/mpv_kit/README.md`（同提交另 M CONCERNS/todo/research SUMMARY，全 `.planning/`） |
| `1300a3d` | test(32-05) | M `packages/mpv_kit/test/failure_injection_test.dart` |

**全范围扫描结论**：37 个待推送提交中触及 `packages/` 的只有上表 8 个，全部位于 `packages/mpv_kit/`（`lib/src/core/mpv.dart`、`lib/src/player/player.dart` 两个产品源文件 + 测试/夹具/CHANGELOG/README）；**零 `native/`、零 `tools/`、零 `.github/`、零 `packages/mpv_kit_video`、零 `packages/mpv_kit_libs` 路径**。零容忍复检：`git diff 5fa95f7..HEAD -- native/ packages/mpv_kit_video packages/mpv_kit_libs` 为空（相位基线 5fa95f7 = 32-01 台账基线，三个保护面目录零 diff）。

### 证据策略预检

`git log --format= --name-only origin..HEAD -- .planning/phases/32-life-c-5-mpv-dispose/evidence` 为空——本阶段 probe/ci/golden 证据零入库（与 §A 预检同口径）；`evidence/` 保持未跟踪。

### 产品路径洁净度（2026-12-11 实测）

- 已跟踪文件的改动：仅会话机制自有的 `.planning/state.json` 与各包 `.claude/state/` 运行时文件（`':(exclude)**/.claude/**'` 等排除惯用法后产品树零 diff）。
- 未跟踪残留 5 项，**全部形成于 Phase 32 之前**（非本阶段执行器草稿，不入推送、不影响被门禁的树）：`.swarm/`（2026-11-30，会话工具数据）、`CLAUDE.md`（2026-11-15，code-review-graph MCP 说明）、`docs/bench-2026-11-04/`（2026-11-21，本机基准日志）、`engine_repo_embedder.cc`（2026-10-24，一次失败下载遗留的 404 正文）、`scripts/start-crg-http.ps1`（2026-11-17，工具脚本）。处置：原样保留（仅本地），本闸门不动。

### 本地门禁（推送前最后确认；数据取自 32-01/32-04/32-05 SUMMARY 的已记录实测，不重跑）

- `dart analyze --fatal-infos`（packages/mpv_kit）：**No issues found**
- 全套件（真实 libmpv）：**250 通过 / 2 既有跳过，All tests passed!**（32-05；32-04 期间三次全套件全绿）
- dispose 期注入组：**5 用例全绿**（事件驱动、零新增定时器/retry/轮询；无人值守三次全绿）
- golden 门禁复验：`run_all.sh` 13 套件 **ALL rc=0** + `sha256sum -c` 对 golden-freeze-29.sha256 **全 15 行 OK**（32-05 golden-run1.log，本地证据）
- lifecycle soak：1000 次 create/dispose **All tests passed!**（单跑）
- F2 矩阵：**5/5 细胞 exit 0 干净**（32-01 f2-matrix.log）
- 阻塞门本机数值（Windows RTX 4060）：idle **2149–4326µs** / busy **33154–40162µs**，对照 RULING T-BLOCK **blockTargetUs=90000µs**——idle 最坏余量 ~20.8×、busy 最坏余量 ~2.2×；目标值算式 = quit 2795µs + 忙态残余 5377µs = 8172µs × factor 10 向上取整；**caveat=macos-linux-unmeasured**（macOS/Linux 未实测，余量策略覆盖；慢腿失守是数值门的设计行为）
- 探针本机（run2-amendment.log，不重跑）：**14 行 C5-PROBE**（非 I-helper 细胞全测得）+ **2 行 C5-FINDING**（I-helper 结局），`All tests passed!`——Amendment 契约：I-helper 照常运行、绝不 skip，崩溃/挂起产 `C5-FINDING {"schema":"c5-finding-1",…}` 行（键序 schema/cell/kind/exitCode/stderrTail/os），任何结局都是记录性数据点而非套件失败；最终断言 = C5-PROBE ≥ 12 且除 I-helper 外每细胞 exit 0

### 托管六腿纪律与已知风险（批准前必读）

1. **单次派发**：本阶段只 `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade` 一次（Plan A——32-02 的 hosted 探针腿已并入本 run，**没有第二次机会**）；run 的 headSha 必须等于被推送尖端、attempt=1；**任何结局下都不 rerun**；推送只快进、不 force、不推 tag。
2. **六条 Dart 测试腿**（job 名逐字取 gh 输出；workflow job 无显式 name 字段，gh 渲染为 `job-id (runner)`）：linux (ubuntu-24.04)、linux (ubuntu-24.04-arm)、macos (macos-15)、macos (macos-15-intel)、windows (windows-2025)、windows (windows-11-arm)——每腿跑 `packages/mpv_kit` 全套件（含阻塞门 c5-block-1 断言 ≤ 90000µs 与探针的 C5-PROBE/C5-FINDING 输出）。
3. **慢 runner 阻塞断言可能失守**：actions/runner-images **#14181** 先例 ~22× 变慢（macos-15-arm64 镜像回归）；×10 因子是对 22× 的下探建议，因子不足时托管慢腿**如实失败（设计行为）**——不 rerun、不放宽 blockTargetUs、不重推，失败本身成为新裁定数据，LIFE-02 三平台达成与否交用户裁定。
4. **I-helper 在 hosted 腿的结局未知（A1/A6）**：本机两细胞崩溃/挂死（F3，机制未定性、逐次签名波动）；macOS/Linux 未测——各腿崩溃/挂起/通过皆有可能，结局以 `C5-FINDING` 行逐腿逐字入台账；绿腿 14 或 16 条 C5-PROBE 都算达成（六绿腿合计 84–96 条，≥84 门）；C5-FINDING 行是 F3 平台数据点（pass 凭证），不做计数断言。
5. **macOS job 有被 infra 取消的先例**（WINDOWS #4/#5：`runner_name` 空、`steps` 0 的签名）：复现时只如实记账，不 rerun。
6. **红腿的诚实记账（先于成败判定）**：任一腿非 success——attempt、逐 job 结论与失败步骤原文入台账，该腿逐细胞数据（C5-PROBE/C5-FINDING）**照常全量摘录**为已采集证据，并配 `leg-red job=… reason=…` 行；LIFE-01/LIFE-02 三平台达成与否**不由本计划自行宣告**，STOP-AND-REPORT 后由用户裁定。
7. **暂缓的后果**：LIFE-01 三平台对照与 LIFE-02 三平台验收保持未取证，阶段如实汇报为未完成（全部本地门禁仍然成立）。
8. **批准之后会发生什么**：工作流只追加触及 `.planning/` 的文档提交（本裁定行 + 收尾元数据）；Task 2 推送前断言自批准 sha 起只有这类提交（任何新产品提交使批准失效、停下重走闸门）；台账 `evidence/ci/ci-runs.txt` 只留本地、整份 CI 日志只落 `.planning/tmp/`。

### 裁定（用户答复后落盘；最后一条生效）

- RULING PUSH: approved @83150915a3e35270d98551a593ed66bdc53ad460 | date=2026-12-12

  用户原文（闸门 C，2026-12-12）：「approved 8315091」——回显短 sha 与本节呈报的闸门时尖端一致（解析 = `83150915a3e35270d98551a593ed66bdc53ad460`，即批准时 HEAD 本身）；Task 2 按本行执行一次快进推送与本阶段唯一一次 native-verify 派发。

### 重走呈报（post-fix tip，32-06 Task 1B，2026-12-12）

**前置条件核验：** §B 四条 RULING 行 + re-target 行（`- RULING T-BLOCK (re-target): blockTargetUs=200000us factor=25 caveat=macos-linux-unmeasured | date=2026-12-12`，d137322）在案；上方历史 `- RULING PUSH: approved @8315091…` 行原样保留——**裁定行以最后一条生效**，本节之后的新 RULING PUSH 行落盘于本节末尾。

**T-BLOCK 重定事实（红腿 run 48805988907 之后）：** macOS 腿阻塞门实测 busy **108780µs**（对 90000µs×factor10 越行 1.21×）触发重定；用户授权原文「解决问题」；新裁定 `blockTargetUs=200000us factor=25 caveat=macos-linux-unmeasured`（d137322）→ 32-04 常量落地（588e25e：`_blockTargetUs = 200000`）→ VALIDATION 回填（4abc971，90000 引用清零）。新目标对 macOS 实测数据点的余量 ≈ **1.84×**（200000/108780）；对本机 busy 门实测 36370µs 的余量 ≈ **5.5×**。

- **闸门时 HEAD：`05e3f9ea892b2e2fb7fb5b2f5cb581243a72bd6f`**（短 sha **05e3f9e**——呈报与批准回复都用它对照）
- origin 尖端不变：`e0715fb66923a0a7831138ff2774ddf5cf0efe74`（红腿 run 的推送尖端；`git ls-remote` 只读复测一致，2026-12-12）
- 待推送：`origin..HEAD` 共 **8 个提交** = `7b4e34e`（32-06 收尾元数据：SUMMARY/STATE/ROADMAP/WINDOWS #11）+ `a1bd976`/`c030f93`（修复回路规划与 32-06 后续闸门任务）+ `d137322`（§B3 re-target 裁定行）+ `e584d17`（32-04 Task 6 验证口径修正）+ `588e25e`（**唯一产品路径提交**，见下表）+ `4abc971`（VALIDATION 回填）+ `05e3f9e`（32-03 amendment 收尾）——七提交只触及 `.planning/`

**逐文件（触及 `packages/` 的全部提交——本轮唯一）：**

| 提交 | 类型 | 逐文件 |
| ---- | ---- | ------ |
| `588e25e` | fix(32-04) | M `packages/mpv_kit/test/mpv_test.dart`（`_blockTargetUs` 90000 → 200000，对照 re-target 裁定行） |

**全范围扫描结论**：8 提交中触及 `packages/` 的仅 `588e25e`（测试常量，`test/` 下）；**零 `native/`、零 `tools/`、零 `.github/`、零 `packages/mpv_kit_video`、零 `packages/mpv_kit_libs`**。零容忍复检：`git diff 5fa95f7..HEAD -- native/ packages/mpv_kit_video packages/mpv_kit_libs` 为空（相位基线三目录零 diff）。

**证据策略预检**：待推送提交里 32 阶段 evidence 路径数为 0（`run3-tblock.log` 保持本地未跟踪）。

**产品路径洁净度（2026-12-12 实测）**：已跟踪文件零改动（`':(exclude)**/.claude/**'` 等排除惯用法后零 diff）；未跟踪残留同前 5 项（`.swarm/`、`CLAUDE.md`、`docs/bench-2026-11-04/`、`engine_repo_embedder.cc`、`scripts/`——全部 Phase 32 之前，不入推送、本闸门不动）。

**本地门禁（新 tip 实测，2026-12-12）**：

- `dart analyze --fatal-infos`（packages/mpv_kit，钉住 bundle v0.1.9 前缀）：**No issues found!**
- `dart test test/f2_repro_test.dart`：**All tests passed!**（31 s，5/5 F2-REPRO 细胞干净）
- `mpv_test.dart + dispose_probe_test.dart` 组合运行：**引用已记录运行 `evidence/probe-2026-12-11/run3-tblock.log`，不重跑采集**——c5-block-1 两行 idle **1756µs** / busy **36370µs**（`"targetUs":200000`，均过）+ **14 行 C5-PROBE**（非 I-helper 细胞全测得）+ **2 行 C5-FINDING**（`I-helper:idle` crash exitCode -1073740791、stderrTail 捕获 `ta.c:291` 断言原文；`I-helper:busy` crash exitCode 1），`02:57 +33: All tests passed!`

**托管六腿预期（全绿为预期结局）**：六条 Dart 测试腿（linux (ubuntu-24.04)、linux (ubuntu-24.04-arm)、macos (macos-15)、macos (macos-15-intel)、windows (windows-2025, CLANG64, x64)、windows (windows-11-arm, CLANGARM64, arm64)）——每腿探针产 **14 或 16 条 C5-PROBE + C5-FINDING 数据点**（I-helper 结局逐腿记录）；**c5-block-1 ≥ 6**（每腿 ≥ 1，`"targetUs":200000`）；阻塞断言 ≤ **200000µs**——macOS 红腿原因已按实测数据消除（108780 < 200000，1.84× 余量；runner 波动的诚实边界同前：慢腿失守仍是设计行为，不 rerun）。

**infra 风险诚实（同前）**：Windows 原生 DLL_NOT_FOUND（0xc0000135）与 macOS brew setup 失败是 runner-image 类，**可能复现**——若再次阻塞 Dart 腿：事实 + 失败步骤原文 + 逐细胞数据照常入账，保护面 `.github/workflows` 的修复选项**只呈报交用户，绝不自行执行**；不 rerun、不重推。

**单次后续派发声明**：本派发是红腿 run 48805988907 之后**经用户授权的修复回路的唯一后续派发**——attempt=1 绑定**新** run（run headSha 必须等于本次推送尖端）；红腿 run 是历史，不可重跑、不可 rerun；批准后一次快进推送（8 提交）+ 一次 `gh workflow run native-verify.yml --ref feat/mpv-master-upgrade`；台账按同形制记录新 run 第二段（`approved=<05e3f9e…>`，红/绿如实、leg-red 与逐细胞数据成对）。**批准之后会发生什么**：本节末尾落盘新 RULING PUSH 行（最后一条生效）+ 只追加触及 `.planning/` 的文档提交；Task 2B 推送前断言自批准 sha 起只有这类提交。**暂缓的后果**：LIFE-01/LIFE-02 三平台验收保持未取证，阶段如实汇报。

### 重走裁定（用户答复后落盘；最后一条生效）

- RULING PUSH: approved @05e3f9ea892b2e2fb7fb5b2f5cb581243a72bd6f | date=2026-12-12

  用户原文（闸门 C 重走，2026-12-12）：「approved 05e3f9e（批准推送）」——回显短 sha 与本节重走呈报的闸门时尖端一致（解析 = `05e3f9ea892b2e2fb7fb5b2f5cb581243a72bd6f`，即批准时 HEAD 本身）；上方历史行 `approved @8315091…` 原样保留（红腿 run 的批准），本行最后生效；Task 2B 按本行执行修复回路的唯一后续推送与派发。

- RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs 用户裁定原文「a」（accept current evidence——LIFE-01/LIFE-02 按现有证据裁定达成：Linux ×2 + macos-15-intel 三腿全量数据在 targetUs=200000µs 下 PASS——阻塞门 linux 981/30579µs 与 858/29764µs、macos-15-intel 1735/34850µs（首批 macOS 数据点）；探针 14 行/腿 + C5-FINDING 逐字。Windows ×2 与 macOS-15 记为 INFRA-UNMEASURED——runner 镜像 DLL 漂移（0xc0000135 确定性复现）与 infra 取消（#4/#5 签名复现），先例签名在案 WINDOWS #11/#12；补齐路径 = runners 恢复后的后续派发，不属本阶段范围） | date=2026-12-12


