---
phase: 32-life-c-5-mpv-dispose
verified: 2026-12-12T05:23:28Z
status: passed
score: 6/7 must-haves verified
behavior_unverified: 0
overrides_applied: 2
overrides:
  - must_have: "disposeAsync 的弃置上报超时不变量：SHUTDOWN 等待或 coreDisposed 结构等待触界（120000µs）后 Future 正常返回、拆除继续、developer.log 弃置上报，绝不进程终止式兜底"
    reason: "F3 级楔死场景在当前 bundle 上进程致命（F3 四数据点：crash-3×2/timeout-9/crash-1，签名逐次各异、无法确定性构造）；分支语义已实现、经代码评审接线（mpv.dart onTimeout → 返回 + 拆除继续 + developer.log 上报），deferred 追踪到后续阶段（F3 归因数据已入 32-DECISIONS §F3 与 WINDOWS #6）"
    accepted_by: "user（裁定原文「选项 1」，2026-12-12 逐字）"
    accepted_at: "2026-12-12T05:23:28Z"
  - must_have: "判定级禁令的阶段性人审——六个计划 must_haves.prohibitions（judgment-tier，约 30 条）的收尾确认"
    reason: "终验抽样证据面全部实测成立（零 NativeFinalizer 滥用、零 rerun、红腿台账段原样保留、RULING 行仅落盘于用户逐字委托后）；其余禁令按 ADR-550 D4 路由由用户收尾确认——用户以『选项 1』确认"
    accepted_by: "user（裁定原文「选项 1」，2026-12-12 逐字）"
    accepted_at: "2026-12-12T05:23:28Z"
covered_files:
  - ".planning/phases/32-life-c-5-mpv-dispose/32-01-PLAN.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-01-SUMMARY.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-02-PLAN.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-02-SUMMARY.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-03-PLAN.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-03-SUMMARY.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-04-PLAN.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-04-SUMMARY.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-05-PLAN.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-05-SUMMARY.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-06-PLAN.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/32-06-SUMMARY.md"
  - ".planning/phases/32-life-c-5-mpv-dispose/evidence/ci/ci-runs.txt"
  - "packages/mpv_kit/CHANGELOG.md"
  - "packages/mpv_kit/README.md"
  - "packages/mpv_kit/lib/src/core/mpv.dart"
  - "packages/mpv_kit/lib/src/player/player.dart"
  - "packages/mpv_kit/test/api_freeze_test.dart"
  - "packages/mpv_kit/test/dispose_probe_test.dart"
  - "packages/mpv_kit/test/f2_repro_test.dart"
  - "packages/mpv_kit/test/failure_injection_test.dart"
  - "packages/mpv_kit/test/fixtures/c5_probe_cell.dart"
  - "packages/mpv_kit/test/fixtures/f2_cell.dart"
  - "packages/mpv_kit/test/mpv_test.dart"
covered_digest: "v4:sha256:ff28834982309f0c4943da60b3c99717f671cde9151b860a56e33cfaa92864f5"
---

# Phase 32: LIFE C-#5 `Mpv.dispose()` 异步拆除 — Verification Report

**Phase Goal:** `Mpv.dispose()` 中不定长度的 core 拆除（`mpv_terminate_destroy`）不再长时间占用创建它的 isolate（平台线程）：变体由三平台真实 libmpv 的分段实测数据裁定，「dispose 期间平台线程最长连续阻塞时间」以数值验收，关闭次序保持或被故障注入逐步重新证明，既有同步 `dispose()` 契约不变。
**Verified:** 2026-12-12T05:23:28Z
**Status:** passed（原两项人审项经用户裁定「选项 1」转为 PASSED (override)；无 gap）
**Re-verification:** Yes — after user override ruling 「选项 1」 (2026-12-12)

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1：三平台真实 libmpv 分段实测落盘，变体裁定可追溯到这组数据；「最坏 30 s」定性三处修正与源码一致 | ✓ VERIFIED | 台账 `evidence/ci/ci-runs.txt` 两段 145 行：红腿段 linux ×2 全量 14 行 C5-PROBE/腿 + 后续段 linux ×2 与 macos-15-intel 全量 14 行/腿（本报告逐行复核）；§B1 数值表逐行标注 run1.log/run2-amendment.log 来源；D1/D2/D3/T-BLOCK 四条 RULING（含 re-target 行）带日期落盘 §B3，RULING LIFE-EVIDENCE（achieved-on-3-of-6-legs，用户原文「a」）落盘 §C；CONCERNS #5 行改写为 `mpv_wait_async_requests`/core-thread join/`cancel_open` 无上界点清单 + fixed 处置（grep 验证），todo `kMaxBackoff` 修正 + FIX-NOTE 标记行，research SUMMARY X7 行含实测标注且无「未实测」措辞（正负双核对）；Windows ×2 / macOS-15 以 infra-unmeasured 诚实注记（WINDOWS #11/#12 先例签名） |
| 2 | SC2：平台线程最长连续阻塞 ≤ 目标值（blockTargetUs=200000us factor=25，re-target 后最后一条生效）；不定长度 core 拆除不再占用创建 isolate（v1 族数值有界语义） | ✓ VERIFIED | `_blockTargetUs = 200000`（mpv_test.dart:42，注释引 re-target 裁定）与 RULING T-BLOCK (re-target) 行交叉一致；本机第一手复跑：idle 4996µs / busy 20953µs 均 ≤ 200000 并输出 c5-block-1 行（本验证运行，真实 libmpv）；托管三腿 PASS（linux 981/30579、linux-arm 858/29764、macos-15-intel 1735/34850，六行 c5-block-1 全部 `"targetUs":200000` 逐字复核）；测量口径 = 实现内三段 Stopwatch max（`disposePlatformBlockUsForTesting` seam），非「dispose 变 Future」；Windows ×2 / macOS-15 infra-unmeasured 按用户裁定「a」记录 |
| 3 | SC3：六步关闭次序保持（`_disposePrologue`/`_disposeEpilogue` 逐字拆分，第 5 步载体切换，hook 屏障不动）；golden 复验无非预期变动 | ✓ VERIFIED | mpv.dart:262-271 `dispose()` = 幂等检查 + prologue + 同步第 5 步三元 + epilogue；序言四步（`_disposed`+停泵 → 子客户端递归 → 置空 wakeup → 每桥 shutdown）与尾声（关 callable → 桥 close → pending StateError → observers）逐字在 `mpv.dart:482-532`；player.dart:1424 `await mpv.disposeAsync()`、'hooks stay first' 计数 = 1；golden `golden-run1.log` 末行 `ALL rc=0` + 15 行 OK（本地证据复核）；全套件绿（编排者 HEAD 实测 250 通过 / 2 既有跳过）+ 三条绿 CI 腿全量回归 |
| 4 | SC4：迟到 wakeup / 卡住 demuxer / Dart 流协议源 / 延迟 dispose hook 四类场景不崩溃、不卡死、有界返回 | ✓ VERIFIED | `failure_injection_test.dart:666` group `dispose-period teardown faults (real libmpv)` 五条用例名逐字在案（carrier-window wakeup 注入于 :695 `bindings.wakeup` 直注、stuck demuxer :708、in-flight read 迟到缓冲 :735、挂起 hook 屏障 :769、v1 watch client 重证 :821）；绿于编排者全套件与三条绿 CI 腿（该文件为默认套件成员）；用量防护门保持 HEAD 基线（`delayed(`≤2、Timer=0、retry=0、per-test Timeout=0 实测） |
| 5 | SC5：既有同步 dispose() 契约不变 + `disposeAsync`/`coreDisposed` 三件套（barrel/`///`/CHANGELOG） | ✓ VERIFIED | api_freeze 相对 093a154 的 diff 零删除行（实测），`disposeAsync`/`coreDisposed` 进 `_baseline`、两个观测口进 `_extensionSeamsPhase32` 只增常量（WINDOWS #7 已记录偏离，裁定名字节保留）；barrel `export 'src/core/mpv.dart'`（mpv_kit.dart:15）；dartdoc 三要素在案（disposeAsync：幂等不抛、「返回 ≠ core 已消失」窗口、弃置上报 sdk#46680）；CHANGELOG 1 处 / README 2 处裁定名，CHANGELOG 相对 093a154 零删除行；反射冻结测试随全套件绿 |
| 6 | disposeAsync 的弃置上报超时不变量：等待触界后正常返回、拆除继续、developer.log 上报、无终止式兜底 | ✓ PASSED (override) | 存在性成立：`mpv.dart:374-385` 与 `mpv.dart:420-431` 两处 `.timeout(_coreDisposedBoundUs, onTimeout: developer.log(...))` 弃置上报在案；`NativeFinalizer` 计数 0、`Isolate.run` 计数 0（产品文件）；无测试行走 bound 超时分支——经用户裁定「选项 1」接受为 override（Override 1，见 Overrides 节），计入通过分 |
| 7 | 达成裁定的诚实落盘：RULING LIFE-EVIDENCE（3/6 legs）+ 台账数据逐字对账 + REQUIREMENTS 诚实注记 | ✓ VERIFIED | `- RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs … \| date=2026-12-12`（用户原文「a」逐字）在 §C 末尾；台账三绿腿数据（阻塞门 6 行 + 42 行 c5-probe-1 + 6 行 C5-FINDING）与 REQUIREMENTS LIFE-01/02 注记数值逐一吻合（981/30579、858/29764、1735/34850µs）；traceability 表 `Complete (32-06; 3/6 legs — … infra-unmeasured …)`；红腿事实（108780µs leg-red 原文）原样保留未改写 |

**Score:** 6/7 truths verified（6 条 VERIFIED + 第 6 条经用户裁定「选项 1」PASSED (override)——全部 7 条通过；overrides_applied=2 另含判定级人审项，见 Overrides 节）

### Overrides (2026-12-12，用户裁定「选项 1」)

用户裁定原文（2026-12-12，逐字）：**「选项 1」**——两项 Human Verification Required 项按 verification-overrides 机制接受为 documented override：

1. **Override 1 — disposeAsync 弃置上报超时分支**（原 ⚠️ PRESENT_BEHAVIOR_UNVERIFIED，truth #6）
   - **must_have:** disposeAsync 的弃置上报超时不变量：SHUTDOWN 等待或 coreDisposed 结构等待触界（120000µs）后 Future 正常返回、拆除继续、developer.log 弃置上报，绝不进程终止式兜底
   - **reason:** F3 级楔死场景在当前 bundle 上进程致命（F3 四数据点：crash-3×2/timeout-9/crash-1，签名逐次各异、无法确定性构造）；分支语义已实现、经代码评审接线（mpv.dart onTimeout → 返回 + 拆除继续 + developer.log 上报），deferred 追踪到后续阶段（F3 归因数据已入 32-DECISIONS §F3 与 WINDOWS #6）
   - **accepted_by:** user（裁定原文「选项 1」，2026-12-12 逐字）；**accepted_at:** 2026-12-12T05:23:28Z
   - **效果:** truth #6 从 PRESENT_BEHAVIOR_UNVERIFIED 改记 PASSED (override)，计入通过分；`behavior_unverified` 计数 1 → 0，`behavior_unverified_items` 块移除（内容并入本条 must_have）

2. **Override 2 — 判定级禁令的阶段性人审**（原 Human Verification Required 第 2 项）
   - **must_have:** 判定级禁令的阶段性人审——六个计划 must_haves.prohibitions（judgment-tier，约 30 条）的收尾确认
   - **reason:** 终验抽样证据面全部实测成立（零 NativeFinalizer 滥用、零 rerun、红腿台账段原样保留、RULING 行仅落盘于用户逐字委托后）；其余禁令按 ADR-550 D4 路由由用户收尾确认——用户以『选项 1』确认
   - **accepted_by:** user（裁定原文「选项 1」，2026-12-12 逐字）；**accepted_at:** 2026-12-12T05:23:28Z
   - **效果:** 人审项关闭；本项非 scored truth，不影响分数

### Deferred Items

无 — 六个后继里程碑阶段（33–36）消费本阶段产物，但 SC1–SC5 无一项被推迟到后续阶段定义；Windows ×2 / macOS-15 的补齐路径（runners 恢复后的后续派发）由用户裁定「a」显式划出本阶段范围，属裁决后的范围边界而非待办缺口。

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `packages/mpv_kit/lib/src/core/mpv.dart` | 序言/尾声拆分 + disposeAsync/coreDisposed + 泵停转原语 + 观测 seam | ✓ VERIFIED | 全部符号在案（:301/:447/:482/:513/:1180/:1196）；CLI verify.artifacts passed=true |
| `packages/mpv_kit/lib/src/player/player.dart` | 第 5 步换载体 + hook 屏障逐字保留 | ✓ VERIFIED | :1424 `await mpv.disposeAsync()`；'hooks stay first' = 1 |
| `packages/mpv_kit/test/mpv_test.dart` | 阻塞数值门（`_blockTargetUs` + c5-block-1 idle/busy） | ✓ VERIFIED | :42 常量 200000 = RULING 值；两用例实测通过 |
| `packages/mpv_kit/test/api_freeze_test.dart` | 只增登记（零删除行） | ✓ VERIFIED | diff vs 093a154 删除行 0 |
| `packages/mpv_kit/test/failure_injection_test.dart` | dispose 期注入 group（四场景 + v1 重证） | ✓ VERIFIED | :666 group + 五用例名齐全 |
| `packages/mpv_kit/test/dispose_probe_test.dart` + `fixtures/c5_probe_cell.dart` | spawn harness + C5-PROBE/C5-FINDING 契约 | ✓ VERIFIED | spawn/转发形状 grep 11 处；台账 c5-probe-1/C5-FINDING 行即其输出 |
| `packages/mpv_kit/test/f2_repro_test.dart` + `fixtures/f2_cell.dart` | F2 矩阵 harness + 五细胞 + 缓解 | ✓ VERIFIED | 公共面装配 grep 9 处；spawn 形状 3 处 |
| `.planning/phases/32-life-c-5-mpv-dispose/32-DECISIONS.md` | §F2/§B/§C 标记行（F2-CLASS、四条 RULING、re-target、两次 RULING PUSH、LIFE-EVIDENCE） | ✓ VERIFIED | 全部标记行逐字在案（本报告逐行读过） |
| `.planning/phases/32-life-c-5-mpv-dispose/32-VALIDATION.md` | 目标值行 blockTargetUs=200000 factor=25 + LIFE-01 green | ✓ VERIFIED | LIFE-01→02 行 `blockTargetUs=200000us factor=25`；90000 引用清零 |
| `packages/mpv_kit/CHANGELOG.md` / `README.md` | 裁定名条目、只增 | ✓ VERIFIED | 删除行 0；disposeAsync 各 ≥1 处 |
| `evidence/ci/ci-runs.txt`（本地） | 两段台账（红腿 + 后续） | ✓ VERIFIED | 145 行实测；两段头行/对账行/leg-red/证据行齐全 |

CLI 汇总：5 个含 `must_haves.artifacts` 的计划 15/15 工件 `exists=true, passed=true, issues=[]`。

### Key Link Verification

自动 `verify.key-links` 对全部散文式 `via` 描述返回 false（该 verb 按字面模式 grep，无法匹配机制描述）。逐一手动复核实质接线：

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `player.dart` | `mpv.dart` | 第 5 步 `await mpv.disposeAsync()` | WIRED | player.dart:1424 实测 |
| `mpv_test.dart` | `32-DECISIONS.md` | `_blockTargetUs` = RULING T-BLOCK 值 | WIRED | 200000 == 200000（re-target 行 tail-1） |
| `api_freeze_test.dart` | `mpv.dart` | 只增登记裁定名 | WIRED | diff 零删除 + 名称逐一在案 |
| `failure_injection_test.dart` | `mpv.dart` | 同步段 wakeup 直注 + isDisposed 屏障观测 | WIRED | :695 注入 + isDisposed 断言 |
| `failure_injection_test.dart` | patch 0006 | 卡源机理注释引用 | WIRED | patch 0006/:46-49/:257 引用 7 处 |
| `mpv.dart` | `client.c`/`loadfile.c` | file:line 机理注释 | WIRED | client.c/client.h/loadfile.c 引用 7 处 |
| `f2_cell.dart` / `dispose_probe_test.dart` | `mpv.dart` 公共面 / spawn+转发 | 既有公共面装配 / C5-PROBE 键序契约 | WIRED | 公共面 grep 9 处；spawn/转发 11 处 |
| `ci-runs.txt` | `mpv_test.dart` / `dispose_probe_test.dart` | c5-block-1 / c5-probe-1+C5-FINDING 行来源 | WIRED | 台账行与两测试的输出 schema 逐字段一致 |
| `32-DECISIONS.md` §C | `ci-runs.txt` | 头行 `approved=` = RULING PUSH 批准 sha | WIRED | 05e3f9e… 两处一致；e6c0a39… = verify/remote 对账 |
| `32-DECISIONS.md` §B | `32-VALIDATION.md` | blockTargetUs/factor 回填 | WIRED | 200000/25 两处一致 |
| `mpv.dart` → `ffi/library.dart` | helper 内 `MpvLibrary.open(path:)` | N/A | 该链接以 v2 载体为前提——RULING D1=v1+v3（V2 被 F3 三平台数据否定后未被选择），产品路径零 `Isolate.run`，链接前提的变体分支未开工；非断线 |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| `disposeAsync` → `disposePlatformBlockUsForTesting` | `_lastDisposeBlockUs` | 实现内三段 Stopwatch（prologue/handshake/epilogue）实测 max | 是（idle 4996µs / busy 20953µs 本机实测；托管 6 行） | ✓ FLOWING |
| c5-block-1 证据行 | `platformThreadBlockedUs` | 同一 seam 实测值 + `Platform.operatingSystem` | 是（测试输出 → 台账逐字摘录） | ✓ FLOWING |
| c5-probe-1 / C5-FINDING | `samplesUs[]` / exitCode | 子进程细胞真实 libmpv 测量与结局 | 是（每腿 14 行 + 结局行） | ✓ FLOWING |
| `coreDisposed` | `_coreDisposed` Completer | 真实拆除路径完成信号（disposeAsync 入口置位 / 同步 dispose 收尾补完） | 是（'coreDisposed completes only after the core is gone' 用例在套件内绿） | ✓ FLOWING |

无静态回退、无硬编码字面量充当数据源、无 mock 冒充测量。

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| 阻塞门 idle（SC2 核心） | `dart test test/mpv_test.dart --plain-name "disposeAsync completes on an idle core"`（真实 libmpv 环境前缀） | `C5-PROBE …"platformThreadBlockedUs":4996,"targetUs":200000…` + `All tests passed!` | ✓ PASS |
| 阻塞门 busy（最坏情形） | `dart test test/mpv_test.dart --plain-name "stays within the blocking target"` | `C5-PROBE …"scenario":"busy","platformThreadBlockedUs":20953,"targetUs":200000…` + `All tests passed!` | ✓ PASS |
| 全套件（250 通过 / 2 既有跳过，真实 libmpv） | 编排者于 HEAD 实测（本验证只复跑单条命名测试，未重复全套件） | `All tests passed!` | ✓ PASS（编排者事实，列入 covered 凭据） |

### Probe Execution

| Probe | Command | Result | Status |
| ----- | ------- | ------ | ------ |
| （约定式 `scripts/*/tests/probe-*.sh`） | `find scripts -path '*/tests/probe-*.sh'` | 本阶段无此类探针——本阶段的探针机制是 `dispose_probe_test.dart`/`f2_repro_test.dart` 子进程 harness，其产出（f2-matrix.log、run1/run2/run3 系列、CI 台账）已逐一复核在案 | N/A |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| LIFE-01 | 32-01/02/03/06 | 三平台分段实测落盘 + 变体裁定可追溯 + 30s 定性修正 | ✓ SATISFIED | 三绿腿全量数据 + 本机 run 系列日志；裁定链 §B1→RULING→实现；用户裁定「a」+ infra-unmeasured 注记诚实；30s 三处修正 grep 验证 |
| LIFE-02 | 32-03/04/06 | 平台线程最长连续阻塞 ≤ 目标值；拆除不占创建 isolate | ✓ SATISFIED | `_blockTargetUs=200000` = RULING re-target 值；本机复跑 PASS + 托管三腿 PASS；seam 数值口径（非「变 Future」） |
| LIFE-03 | 32-04/05 | 关闭次序保持或故障注入逐步重证；golden 无非预期变动 | ✓ SATISFIED | 逐字拆分 + 五条重证用例（v1 分支启用）+ golden ALL rc=0 + sha256 15 OK |
| LIFE-04 | 32-05 | 四类拆除期场景不崩溃、不卡死、有界返回 | ✓ SATISFIED | 五用例在案且绿（编排者全套件 + 三绿 CI 腿） |
| LIFE-05 | 32-04 | 同步契约不变 + 异步入口三件套 + 显式等待入口 | ✓ SATISFIED | api_freeze 零删除 + barrel/dartdoc/CHANGELOG/README + coreDisposed dartdoc 三要素 |
| LIFE-06 | 32-04 | 「最坏 30 s」定性三处修正 + todo/SUMMARY 同步 | ✓ SATISFIED | CONCERNS #5/§Synchronous dispose/流桥次序节 + todo Problem/kMaxBackoff/FIX-NOTE + X7 实测标注 |

REQUIREMENTS.md 将 LIFE-01..06 全部映射 Phase 32；六个计划 frontmatter 的 `requirements` 并集 = {LIFE-01..06}，无孤儿（LIFE-07..09 映射 Phase 33）。六项在 traceability 表全部 `Complete`。

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| （11 个阶段文件全量扫描） | — | TBD/FIXME/XXX/TODO/HACK/PLACEHOLDER/placeholder/not yet implemented | 无命中 | 无阻断项 |

ℹ️ Info 级（不阻断）：

1. `REQUIREMENTS.md` LIFE-05/LIFE-06 两行复选框为 `- [ ]` 未勾选，而行内 ✅ 注记与 traceability 表均记 Complete（32-04）——勾选状态与完成注记不一致，纯簿记外观问题。
2. `32-06-SUMMARY.md` Self-Check 将两段台账行数写反（「红腿段 72 + 后续段 73」；实测红腿段 1–73 行 = 73 行、后续段 74–145 = 72 行；总数 145 正确，两段结构完整性不受影响）。
3. 陈旧散文：`mpv.dart` dartdoc（:282）与 `CONCERNS.md` #5 行仍写 `blockTargetUs=90000`——re-target（200000）晚于这些文本落地；均为注释/文档 prose，非活动 gate 引用（活动断言已实测为 `_blockTargetUs = 200000`）。

### Human Verification Required

本阶段为基础设施/核心库阶段（无用户可见 UI），无虚构人工步骤。以下两项来自行为证据缺口与判定级禁令的阶段性人审（ADR-550 D4）——**两项均已由用户裁定「选项 1」（2026-12-12）经 overrides 接受关闭，条目原样保留为记录**（见上方 Overrides 节）：

### 1. disposeAsync 弃置上报超时分支（behavior-unverified）

**Test:** 构造 SHUTDOWN 永不到达 / core 卡死在 native 内的确定性场景（native 层故障注入或 never-answering 源 + 使桥放行失效的变体），调用 `disposeAsync()` 并等待超过 120000µs。
**Expected:** disposeAsync 在 bound 后正常返回（不抛）；developer.log 输出 'abandoning the wait and continuing the carrier' 或 'exceeded the coreDisposed bound'；残余 `terminateDestroy` 仍执行；无 Isolate.kill / NativeFinalizer。
**Why human:** 健康核上该分支不可达且无法确定性构造（现有 5 条注入用例覆盖桥放行路径，不触 bound 超时）；dartdoc/无终止式兜底的存在性检查已过，但「超时后返回 + 拆除继续」的状态不变量没有测试行走。

### 2. 判定级禁令的阶段性人审（judgment-tier，非阻断标记）

**Test:** 对六个计划的 `must_haves.prohibitions`（约 30 条，全部 judgment-tier）做收尾确认。本验证已抽样的证据面：产品文件零 NativeFinalizer/Isolate.run；台账与裁定记录零令牌形态字符串；evidence 零入库 + .gitignore 相对 093a154 零 diff；两 run 各 attempt=1、零 rerun（台账红腿段原样保留 + `leg-red` 行与逐细胞数据成对）；保护面（native/、tools/、.github/、mpv_kit_video、mpv_kit_libs、example/）相对 5fa95f7 零 diff（实测）；api_freeze/CHANGELOG 零删除行；裁定行仅在用户逐字答复后落盘（32-03 曾拒绝无答复的自动推进请求，留档 §B）。
**Expected:** 上述证据面成立（本验证实测全部成立）；未抽样的其余禁令由人确认无遗漏。
**Why human:** 判定级禁令的最终裁定属人审——自动化只能证伪不能证明「无未披露偏离」。

## Gaps Summary

无 gap。五项 ROADMAP 成功标准在代码、测试、裁定记录、CI 台账四个层面全部有可复核的实现与行为证据：实现体（mpv.dart 序言/尾声逐字拆分 + v1 握手载体 + coreDisposed 有界等待 + 双观测 seam）、验收（`_blockTargetUs=200000` 数值门，本机第一手复跑 idle 4996µs / busy 20953µs PASS + 托管三腿 6 行 c5-block-1 全 PASS）、重证（五条注入用例 + golden ALL rc=0 + 15 OK）、契约（api_freeze 零删除 + 三件套齐全）、数据（台账 145 行两段结构完整，红腿 108780µs datum 与 re-target 裁定、后续段三绿腿数据、LIFE-EVIDENCE 裁定行与 REQUIREMENTS 注记逐一对账）。原唯一的非 VERIFIED 项（弃置上报超时分支的行为不变量，present + wired、无测试行走）已由用户裁定「选项 1」（2026-12-12）接受为 PASSED (override)（Override 1）；两项人审项同裁定关闭（Override 2）——全部 7 条 truths 现为 VERIFIED 或 PASSED (override)，阶段通过。

---

_Verified: 2026-12-12T05:23:28Z_
_Verifier: Claude (gsd-verifier)_
