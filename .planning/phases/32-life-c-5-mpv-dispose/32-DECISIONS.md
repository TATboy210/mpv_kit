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
