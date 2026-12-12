# Phase 33 决策记录（33-DECISIONS）

**用途：** 本阶段没有 CONTEXT.md；本文件是唯一认可的阶段级决策来源。阶段内各计划与后续验证门从标记行提取依据、不硬编码——标记行行首关键词（`- DECISION D<n>:`、`- RULING` 等）由门禁逐字消费（32-DECISIONS 的 RULING 行形制先例：每条独占一行、` | date=` 结尾、理由不含竖线）。

**消费方式：**

- 33-01 写入 `## A. planner 定稿——D1..D5`（本文件当前唯一一节）；
- 33-05 追加 `## X9. 孤儿 core 复现定性`（RULING X9）；
- 33-07 追加 `## B. 托管取证收尾`。
- 除本文件外，任何计划不得把会话内口头结论当作裁定依据。

---

## A. planner 定稿——D1..D5（33-RESEARCH §Decisions Needed 全部标注 planner 裁定，2026-12-12 定稿）

- DECISION D1: file=packages/mpv_kit/lib/src/core/handle_lease.dart class=MpvCreateLease api=acquire/release/waitIdle/outstanding scope=mpv-kit-barrel-export — mpv.dart（dispose 入口必须查租约）在 mpv_kit，而依赖方向是 mpv_kit_video→mpv_kit 单向（mpv_kit 依赖仅 ffi），lease 必须住在 mpv_kit 才能被两侧触达；33-RESEARCH Recommended Project Structure 草图把文件画在 mpv_kit_video/lib/src/ 在此偏离并记录；类经 mpv_kit barrel 只增导出 = 公共 API 只增的合规面，Mpv/Player 零新成员 → api_freeze 反射断言零变化（观测口 outstanding 在 lease 类上，不在被冻结的 Mpv/Player 上，无需 _extensionSeamsPhase33） | date=2026-12-12
- DECISION D2: typed-failure=state-error-at-create-continuation no-new-wire-code — 「create 在途被拒」的有类型失败落在 create 续延的 StateError（lease 拥有者语义：拆除启动后落回的 create 在装配触碰已序言的 mpv 时经 _ensureAlive 撞 StateError）；不引入新线格式错误码——通道契约词汇零增，比 33-RESEARCH 建议的 create_cancelled 新码更小，严格协议校验（video_controller.dart :194-213）逐字不动 | date=2026-12-12
- DECISION D3: disposeAsync=bounded-wait-after-prologue bound=120000us source=_coreDisposedBoundUs timeout=discard-and-report sync-dispose=report-and-proceed placement-rationale=no-await-before-prologue+hook-loss-window — 33-RESEARCH D3 候选 (c) 混合按入口拆分；落点 = disposeAsync 内部、_disposePrologue() 之后、握手开始之前（研究 A5 明文许可的两个等价落点之一）。理由三件套：(a) 序言从入口同步跑到第一处 await，在其之前插 await 会打破「无 await 前缀」不变式，使并发 disposeAsync 双入成为可能（双拆除危险）；(b) 在 player.dart 屏障后等待会开出「create 落回时 mpv 尚未 prologue」的窗口——装配成功、hook 被追加进已清空的 hook 表（player.dart :1409-1410 copy+clear）而丢失 → 纹理泄漏；(c) 序言后落点使落回的 create 必然撞 _ensureAlive StateError（syncDisplayRefreshRate 触 player.mpv 属性口）→ 有类型失败 + _rollback 在租约仍被持有的等待期内经通道释放纹理（释放先于 destroy，libmpv「render context 先于 core 消失」约束保持）。超时口径沿用 32 的 D2 bound（120000µs，同库私有常量 _coreDisposedBoundUs 直用，零新常量），超时弃置上报（developer.log level 900）后继续拆除——绝不抛、绝不用进程终止式兜底、零定时器零延时等待零轮询；同步 dispose() 不能等待（阻塞事件循环被禁、无定时等待可用、拒绝则破坏「返回时 core 已消失」契约）→ 序言后、destroy 前计数检查，developer.log 上报后照常 destroy | date=2026-12-12
- DECISION D4: zero-handle=bad_args message="symbols/handle" verbatim-same-as-linux-macos — Windows 补零句柄检查与 Linux mpv_kit_video_plugin.cc :305-308 / macOS MpvKitVideoPlugin.mm :326-330 逐字同码同文——契约只增的最小解，采纳 33-RESEARCH 的倾向 | date=2026-12-12
- DECISION D5: x9-repro=dart-test-helper-isolate-subprocess recording=x9-probe-finding qualification=user-checkpoint registration=concerns-only-if-confirmed — X9（孤儿 core 的 wakeup_cb 指向已死 isolate，未验证假设）复现测试放 packages/mpv_kit/test/（真实 libmpv，dart test），一次性 helper isolate 子进程隔离——C-#5 测试侧先例（32 的 fixtures/c5_probe_cell.dart 形状）；结局是记录性数据，定性交用户检查点裁定；确认缺陷前不登记缺陷、不动插件 dispose 路径（保护面） | date=2026-12-12
- RULING HOSTED-LEGS: two-shard basis (linux+windows); macos hosted pending(GAP-H2) — native-verify.yml 的 integration-test shard 已按 GAP-H2 与 macOS 解耦（workflow :233-237 注释、:241-256 matrix 仅 linux+windows、:342/:407 的 macos 分支为死分支——2026-12-01 记录的 macos-15 runner pool 三次零步取消）；恢复 shard = 经用户授权的受保护 .github 改动、本阶段绝不自行执行；佐证 = 32-06 修复回路 run 48841230651 macos-15 再次 CANCELLED 而 macos-15-intel 成功（同源 flaky），与 32-06 的 RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs（2026-12-12 用户裁定按现有腿收口）同一收口形态——hosted 面按现有可靠腿验收、缺口如实标注去向；本阶段托管证据 = linux ×2 + windows ×2 四条 Dart 腿 + integration 两腿（linux/windows），macOS 行 pending(GAP-H2) 记录不门禁 | date=2026-12-12
- DECISION D3-ADDENDUM (33-04): create-lease wait re-bounded to create scale — disposeAsync 的 create-lease 等待改用新私有常量 `_createLeaseBoundUs`（10000000 µs = 10 s），不再沿用 D2 的 `_coreDisposedBoundUs`（120000 µs）。原实现「zero new constants」属性随之修订并附依据：120 ms 度量的是核心拆除时延，而 create 回合度量的是驱动初始化——冷 vulkan `mpv_render_context_create` 实测 1–2 s，120 ms 在真实 GPU 上确定性放弃等待，握手 destroy 与插件工作线程（仍在 `mpv_render_context_create` 内）相撞 → 该线程 libmpv 内部静默 fast-fail（stale_handle 集成崩溃 5/5 复现；外部与进程内取证（LocalDumps 双键、comsvcs full/mini、VEH+SIGABRT 自转储）全部不可见，静态路径定案）。持有 destroy 至 lease 清零同时保证 typed 落回的通道 `_release` 回滚面对 LIVE core 完成——按构造消除「回滚 vs 已拆核心」第二多米诺。等待形状不变：仍 `.timeout(onTimeout: discard-and-report)`、日志措辞改述新边界 | date=2026-12-12
- RESIDUAL (33-04, for a future ruling): sync-entry D2 residual risk — 同步 `Mpv.dispose()`（report-and-proceed，D2 原裁定不改）在 create 在途时仍会照常拆除：经公开 `player.mpv.dispose()` 路径与在途 create 相交是同一死亡向量（lease 在途时 sync 入口不等待）。Player.dispose 不受影响（它走 disposeAsync、被本次修复覆盖）。是否给同步入口加 lease 检查/等待属拆除契约变更，留待用户裁决，不在本阶段执行 | date=2026-12-12

### 逐条定稿依据（33-RESEARCH §Decisions Needed 对照）

| 决策 | 研究行 | 定稿要点与偏离记录 |
|---|---|---|
| D1 | lease 文件与方法名（planner 阶段内定稿） | 文件/类/四 API 名如上；落点偏离研究草图（mpv_kit_video → mpv_kit），依赖方向论证见行内理由 |
| D2 | 错误码与到达形态（二选一） | 选「返回前 StateError」而非新码 `create_cancelled`——零新线格式词汇 |
| D3 | dispose 契约组合（倾向 (c)） | 采纳混合 (c) 并按入口拆分：异步有界等待、同步上报续行；落点 A5 两等价点中取 mpv.dart 序言后 |
| D4 | bad_args message 文本（倾向同文） | 采纳逐字同文 `"symbols/handle"` |
| D5 | X9 复现落盘与定性流程 | dart test + helper isolate 子进程；定性交用户检查点 |

---

## X9. 孤儿核复现（33-05 采集，2026-12-12）

**采集仪器：** `packages/mpv_kit/test/x9_orphan_core_test.dart` + `test/fixtures/x9_cell.dart`（子进程逐细胞隔离——f2_repro harness 先例）：每个细胞在独立 dart 子进程内的一次性 helper isolate 中创建真实 Mpv（wakeup 回调随构造注册——`NativeCallable.listener`，`Isolate.run` 协议退出强杀 helper、isolate 亡而 core 存活=孤儿），按场景装载媒体、**不 dispose 即退出**；主测试进程 `.timeout` 有界收割（上限 90 s/细胞，挂死 kill 记 kind=timeout）。单次采集不重跑（F3 先例）；本地证据 `.planning/phases/33-life-c-6-method-channel/evidence/x9-run1.log`（有意不提交、不加忽略规则）。

**机制假设原文（research SUMMARY X9 行，呈报对象）：** 「孤儿 core 的 `wakeup_cb` 指向已死 isolate」——UNVERIFIED 假设；每热重启泄漏一整套 core 已记录为 wontfix，本裁定只关联回调面。

**本机结局表（2026-12-12，逐行可追 x9-run1.log 证据行）：**

| 细胞 | 语义 | 结局 | 证据行（原样） |
|---|---|---|---|
| x9-idle | 阴性对照——idle core 无事件源，wakeup 不应触发 | 存活（exit 0，窗口内无可检出 native 失败） | `X9-PROBE {"schema":"x9-cell-1","cell":"idle","exitCode":0,"orphanLeaked":true,"os":"windows"}` |
| x9-playing | 阳性探针——loadfile 2 s lavfi 播放中泄漏退出，EOF/事件在 isolate 亡后到达（8 s 触发窗口 > 2 s 媒体时长） | 存活（exit 0，EOF 后窗口内无可检出 native 失败） | `X9-PROBE {"schema":"x9-cell-1","cell":"playing","exitCode":0,"orphanLeaked":true,"os":"windows"}` |

套件绿（`All tests passed!`，记录契约：细胞崩溃是数据点不是套件失败——本机两细胞均未崩溃）；stderrTail 空（无断言文本可摘录）。

**缓解降级注记（诚实，32-DECISIONS §F2 降级记录先例）：** 两细胞 `crt=unavailable`（release `ucrtbase.dll` 不含 `_CrtSetReportMode`/`_CrtSetReportFile` 调试 CRT 导出——断言文本不可重定向进 stderr，本机崩溃时无文本可摘录）；`errmode=ok`（kernel32 `SetErrorMode` GP-fault 对话框抑制生效）+ `seterrmode=ok`（release 断言阀 `_set_error_mode(_OUT_TO_STDERR)` 安装成功，但断言文本的有无仍取决于 CRT 是否发出）。缓解降级未伪造 ok，也未让任何细胞失败。

**检出力边界（must_haves FLAGGED，呈报必须讲明）：** 子进程隔离下「进程存活」是崩溃的强信号，但「wakeup 打进已死 isolate 的消息端口被静默忽略」的阴性结局不能证明 X9 假设为假——本机一次采集支持「该构造未触发可检出崩溃」，**不支持「安全」**。

**平台边界：** 本机 Windows x64 单平台；macOS/Linux 的孤儿核行为未采集（X9 细胞只由 dart test 全套件承载——integration 腿不跑 X9；native-verify.yml 的 Dart 测试腿会执行本测试并产出逐腿 X9-PROBE/FINDING 行，作为定性呈报的跨平台对照输入——RULING HOSTED-LEGS 的 two-shard 现状即 linux ×2 + windows ×2 四条腿；macOS hosted 腿 pending(GAP-H2)）。

**呈报待用户裁定：** 本节由 33-05 Task 1 落盘采集面；裁定行（`- RULING X9:`）由 33-05 Task 2 在用户答复后追加——本任务不写裁定行（D5：确认缺陷前不登记缺陷）。

### 裁定（Task 2 落盘，2026-12-12）

- RULING X9: known-limitation 推荐（用户原话「推荐」，采纳执行器推荐项） | date=2026-12-12

known-limitation 分支的登记动作（本裁定随附执行）：CONCERNS.md 已在 C-#6 相邻处置区追加「已知限制」条目（一句机制 + 证据路径 + 检出力边界——**非缺陷行语义**，Summary Risk Table 零新行）；research SUMMARY.md X9 行末尾已追加复现结论标注。零缺陷登记（Summary Risk Table 不动）、零产品改动（修复通道关闭——无授权修复，登记即定性收口）。
