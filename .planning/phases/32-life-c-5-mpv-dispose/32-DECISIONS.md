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
