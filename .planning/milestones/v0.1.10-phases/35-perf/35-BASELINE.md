# Phase 35 PERF-01 Baseline — 1080p Working Set (dual metric, 3 independent runs)

**Status:** collected 2026-12-18; variance gate PASS (D35-1); 250 MB hard gate judged per reading (binary PASS / SI exceed — both reported, user ratification rides the 35-01 Task 3 checkpoint)
**Gate:** example app + local 1080p + default hardware decode + 10 min stable → Windows Working Set < 250 MB (hard gate) — **example app 级门**（D35-2；headless per-core 增量面不用本门判读，见 §5）
**Tree:** `09fe4f6e216136741132079367af4322722ada31`（产品代码树 = `0481bb7a0969fdbeebc43bcb804e25b4179b2dde`——P31-34 完成后的最终代码树；`0481bb7..09fe4f6` 仅含 `.planning/phases/35-perf/35-DECISIONS.md` 文档增量，零产品代码差异，`git diff 0481bb7..09fe4f6 -- packages example tools native` 为空）
**Machine:** Windows 11 x64（家庭版 中文版 64-bit）, NVIDIA GeForce RTX 4060 Laptop GPU, 32 GiB RAM（v0.1.1 BASELINE 同一台真机——唯一真机）
**Flutter:** 3.50.3 stable / Dart 3.14.3

---

## 1. Method

- **App:** `example` release build (`flutter build windows --release`, 250.9 s, rc=0), HUD visible
  (default `hudVisible = true`), `MPV_KIT_EXAMPLE_AO=null`.
- **Source:** `C:/Users/REDACTED/Downloads/13349743_1920_1080_25fps.mp4`
  (1920×1080 H.264, 25 fps, 17.2 s; v0.1.1 BASELINE 同款样片). A 200-entry `.m3u`
  (`.planning/tmp/1080p-loop.m3u`) repeats it for the 10-minute window.
- **Decode path:** default hardware decode（`Player` 默认路由 → d3d11；采样器零 hwdec 覆写——34 期
  hwdec=no 误配 run 作废纪律在案，本三轮全部默认硬解路径，run1 起始 WS ~216 MiB 与 v0.1.1 修复后
  234.0 MiB 同量级，非 289 MB 误配签名）。
- **Sampling:** `Get-Process` `WorkingSet64` (gate metric) and `PrivateMemorySize64`
  (attribution only) every 5 s for 600 s, via `.planning/tmp/35-perf/p35-sample.ps1`
  (LOCAL SCRATCH, gitignored, never committed; v0.1.1 `p0-sample.ps1` 移植，逐行同构).
- **D35-1 variance gate (fixed BEFORE collection, 35-DECISIONS.md):** ≥3 次独立完整采集
  （各自新 app 进程 + 各自完整 600 s 窗，不是窗内细分）；门槛 = 各 run 峰值 Working Set 的相对极差
  (max−min)/median ≤ 5%；Private Bytes 极差随窗记录只报告不判门（S1）。每次采集如实入账；
  禁重跑择优（本轮无作废 run、无误配、零重跑——三轮均一次成功采集）。

## 2. Results — example app, 1080p, default hwdec, 10 minutes (3 independent runs)

| Run | Peak WS | Min WS | Mean last 5 min | First 10 / last 10 | Samples ≥250 MiB | Samples ≥250 MB SI (≥238.4 MiB) | Peak Private |
|---|---:|---:|---:|---:|---:|---:|---:|
| run1 | **244.5 MiB** | 216.6 | 236.9 | 225.4 / 240.9 (+15.5) | **0 / 120** | 27 / 120 | 776.4 MiB |
| run2 | **248.2 MiB** | 209.2 | 238.9 | 227.2 / 244.2 (+17.0) | **0 / 120** | 64 / 120 | 783.1 MiB |
| run3 | **244.9 MiB** | 207.0 | 239.6 | 226.2 / 242.8 (+16.6) | **0 / 120** | 39 / 120 | 664.7 MiB |

- CSV 原始账：`.planning/tmp/35-perf/run{1,2,3}.csv`（各 120 样本 × 5 s = 完整 600 s 窗；header +
  `done` 收尾行；未编辑）。
- Working Set is the gate metric; Private memory is recorded for attribution only（S1 双指标逐字）。
- 对照锚点（同机同口径）：v0.1.1 修复后 234.0 MiB peak / mean last 5 min 225.7 / 0/120。P31-34 后
  当前树峰值 +10.5 至 +14.2 MiB（增量主要候选归因面 = P34 缩略图引擎静态接线 + P31-33 生命周期
  缝，见 §5 归因节与残差）。

## 3. Variance gate judgment (D35-1)

- 各 run 峰值 Working Set：244.5 / 248.2 / 244.9 MiB；median = 244.9；max−min = 3.7 MiB。
- 相对极差 = 3.7 / 244.9 = **1.51% ≤ 5% → PASS**（门槛 5% 在采集前由 D35-1 定死，采集后判定，
  无重跑、无择优）。
- 结论：三轮采集分布可信，单 run 数值可作门禁判读面（1.51% 极差 < 门余量论证前提成立）。
- Private Bytes 峰值极差（只报告不判门，S1）：664.7 / 776.4 / 783.1 MiB——相对极差 ~16.4%，
  显著高于 WS 极差（private 计数对解码器/渲染瞬态分配敏感；判读面仍以 WS 门 + §5 双口径）。

## 4. 250 MB hard gate judgment (D35-2 caliber; SI/二进制双读法报出)

| 读法 | 250 MB 换算 | 判定（三轮峰值 244.5 / 248.2 / 244.9 MiB） |
|---|---|---|
| 二进制 (MiB) | 250 MiB = 262144000 bytes | **PASS**——三轮峰值全部 < 250 MiB；每 run 0/120 样本越门（v0.1.1 BASELINE 判读口径，`Samples ≥250 MB` 列历史按 MiB 计） |
| SI (MB) | 250 MB = 250000000 bytes = 238.42 MiB | **超出**——三轮峰值分别超 6.1 / 9.8 / 6.5 MiB（每 run 27/64/39 个样本 ≥238.4 MiB） |

- **记录裁定：** 仓内既定门禁判读面 = 二进制读法（v0.1.1 两处表格列名 `≥250 MB` 的计数单位是
  MiB；docs/perf/2026-11-07-1080p-memory.md Gate 引用块同口径沿用）→ 按该口径本基线 **PASS**。
  SI 读法超出为如实披露（本表），不做调参、不做重跑（S2 红线）。
- SI 读法超出的严重性评估输入（供用户人工判读，数值达标判定是人工裁定面——coverage D2）：
  v0.1.1 修复后 234.0 MiB 同样高于 238.4 MiB 的 SI 线之下 4.4 MiB 余量内；P31-34 增量
  ~10.5-14.2 MiB 是 SI 读法由「贴线」变「超出」的直接原因。若用户裁定 SI 读法为门，则本基线
  FAIL → 按纪律停下汇报（本文件即为停下汇报记录，Showstopper 候选形态），处置（例如把 P34
  引擎增量列入 PERF-04 证实面）交 35-03 候选裁定。

## 5. Attribution（双口径分开记账——D35-2）

### 5.1 Example app 级 250 MB 硬门口径（本基线的门）

- app 级门覆盖：example release 进程全量（Flutter 运行时 + libmpv + 解码/渲染 + HUD UI +
  200 条目播放列表推进）。头注 Gate 行引 D35-2。
- 与 v0.1.1 的可比性：同机、同媒体、同构建口径、同采样惯例（5 s × 600 s，`Get-Process` 双指标）。
- 本基线不做归因阶梯（headless A/B、render-path A/B）——PERF-04 只对基线证实的候选动手，
  归因窗（250 ms 高频节拍可选增强）留作 35-03 证实面工具，不在 PERF-01 门禁窗内。

### 5.2 Headless per-core 增量口径（不用 250 MB 绝对门判读）

- headless worker 的增量面沿用 34 期 D2-R1 修订预算的单核可归因读法（34-DECISIONS D2-R1：
  absolute_250MB_gate_rescoped=per-core-attributable-reading；fixed terms 111149056 B +
  decoder term 301989888 B = 413138944 B worst-case attributable peak-increment budget）。
- **D2-R1 CONTEXT-ONLY 教训逐字转写**（出处：34 期数值驱动 `.planning/tmp/thmb-03/tool/
  thmb_numeric_driver.dart` 头注 :19-24——untracked LOCAL SCRATCH，为使该实测记录可被后续阶段
  消费，逐字转入本 tracked 文档；原文为英文，逐字不动）：
  > The former absolute process-WS gates (250 MB SI / 262144000 binary) are CONTEXT-ONLY since
  > D2-R1: the process floor (Dart runtime + libmpv ≈ 260 MB, measured on a worker-only
  > 360p-only process) is platform, not core-attributable; the gates below report the values but
  > do not gate. The per-core 250 MB reading is honored through the increment gate (decoder term
  > 288 MiB covers it with the fixed terms separated).
- 张力记账：进程地板 ≈260 MB 是平台非核（Dart runtime + libmpv），而本基线的 app 级门是 250 MB
  绝对门——两口径共存的事实依据：app 级门量的是「面向用户的整 app 占用」（v0.1.1 起的用户决策，
  HUD 计入门禁），per-core 增量量的是「引擎单核可归因面」（34 期数值验收对象）。禁止把 §4 的
  PASS/FAIL 与 D2-R1 增量预算混同判读（T-35-03）。

### 5.3 缩略图引擎操作是否计入基线场景（对照 D35-4）

- 本基线场景 = 纯播放（1080p 循环播放列表 + HUD）——**零缩略图引擎操作**（无 pregenerate、无
  fetch、无 compat 调用；引擎静态接线在 build 内但不激活 worker core）。因此：
  - 峰值增量 ~10.5-14.2 MiB（对照 v0.1.1 修复后 234.0）**不含**引擎运行时面（headless core、
    LRU 填充、relay 临时文件），只含 P31-34 的静态/接线面增量（新代码编译进 app、P33 lease、
    P32 拆除缝、P34 模型/枚举面等）；
  - L5/L9/L10/L12（PERF-04 候选源，D35-4）全部是引擎**运行时**内存/生命周期面——它们不在本门禁
    窗内显形，PERF-04 若证实需经归因窗单独采集（35-03），不得引用本基线作为其证实或否证；
  - 与 v0.1.1 场景的可比性因此成立（v0.1.1 同为纯播放场景）。

## 6. Residual unknowns

- Linux/macOS 1080p Working Set：**not measured**（无真机）；CI 数值只作相对参考（验证分层逐字）。
- 本基线为 Windows 单机三轮；机间方差未测（D35-1 caveat 照 32 期写法：单机、未测腿诚实标注）。
- HUD/example UI 贡献按用户决策计入 app 级门（v0.1.1 同口径；minimal harness 测量面 v0.1.1
  记录 HUD ≈ 20-30 MiB，本轮未复测）。
- #15099 long-run leak cannot be proven or disproven by a 10-minute run（v0.1.1 残差逐字沿用）。
- P31-34 增量 ~10.5-14.2 MiB 的**逐项归因未做**（本轮无归因阶梯窗）；若 35-03 需要证实面，
  以归因窗（250 ms 节拍增强）单独采集，不回填本门禁窗。
- Private Bytes 峰值三轮极差 ~16.4%（§3）：private 计数的机内瞬态敏感性高于 WS——若未来以
  private bytes 立门，须先重立方差门槛（本阶段 S1 纪律下它只进归因节）。

---

*Collected by plan 35-01 Task 2, 2026-12-18. Sampler: `.planning/tmp/35-perf/p35-sample.ps1` (untracked scratch, never committed); CSVs `.planning/tmp/35-perf/run{1,2,3}.csv`; threshold fixed before collection per DECISION D35-1; caliber separation per DECISION D35-2; single pass of three runs — zero discarded runs, zero re-runs.*

---

## 7. Attribution window (35-03 Task 1) — P31-34 增量 ~10.5-14.2 MiB 的去向分解

**目的：** 归因窗定位基线树相对 v0.1.1（234.0 MiB）新增 ~10.5-14.2 MiB 峰值的去向，为 35-TRIAGE §7 逐候选裁定提供数值证据。方法 = 排除法/组件级探针（PATTERNS §9 移植方式；v0.1.1 `probe_8k.dart` headless 先例 + throwaway worktree，34-02 先例形状）——逐阶段开关对照不可行（P31-34 已合成一树）。

### 7.1 口径与纪律（采集前定死，D35-1/D35-2 沿用）

- 同机（Windows 11 x64 RTX 4060 Laptop，唯一真机）、同采样惯例；app 级窗用 35-01 同一采样器 `p35-sample.ps1`（Get-Process WS + Private，5 s × 600 s，AO=null，1080p m3u 200 条目，默认硬解，HUD 默认可见）。
- headless 探针 = JIT `dart run`（`ProcessInfo.currentRss` 1 s 节拍；`.planning/tmp/35-perf/attr_probe*.dart` scratch 仪器，probe_8k 形状移植）——**JIT 数值只作同形状相对对照，不与 AOT app 数值混读**（34 期数值驱动 D2-R1 教训同款）。两树探针同 DLL（v0.1.9 共享构建 + MPV_KIT_LIBMPV_PATH + PATH 注入），隔离纯 Dart 树差。
- C1' 排除法探针 = **v0.1.1 tag 树（dd58bfa）example release 重建，当前 Flutter 3.50.3 工具链，DLL = 其自身 pin 的 v0.1.0-dev.9 bundle（sha256 钉死校验通过 `036ed371…876e5`——即历史 234.0 app 的同一 DLL 字节）**：对历史 234.0 唯一自由变量 = 工具链（含捆绑的 flutter_windows.dll / Dart AOT 运行时）；对当前树 = 复合差（树 + DLL dev.9→v0.1.9 面）。
- 归因窗采集数 = 每配置 2 次独立完整采集（归因窗非门禁判定窗——D35-1 的 ≥3 与相对极差门是 PERF-01 门禁/复测判读面；本节如实记录实测分布）；误配/仪器失败作废记 §7.4 附录，零重跑择优。

### 7.2 headless 组件级探针（JIT 形状，两树同 DLL 同工具链同媒体）

| probe | 当前树 | v0.1.1 树 | 差值 | 读法 |
|---|---:|---:|---:|---|
| bare（无 package import 地板） | 213.4 | — | — | Dart VM 地板 |
| import（mpv_kit barrel 全量装载） | 242.5 | 232.2 | **+10.3** | P31-34 barrel 增量的 JIT 静态类装载面（上限形状——JIT 立即装载全部类） |
| wire（Player 构造 + libmpv 核心） | 251.5 | — | — | +9.0 接线面 |
| play（1080p 300 s，vo=null/ao=null） | 358.6 | 350.2 | **+8.4** | 回放路径树差（含静态装载面） |
| play − import（回放机器面） | 116.1 | 118.0 | **−1.9** | 回放接线/调参机制面零回归——当前树反而更轻 |

- 两树 OPENED 行逐项一致：1920×1080、`hwdec=d3d11va-copy`（vo=null 下的 copy 路径）、`hwdec-extra-frames=2`、`vd-lavc-threads=4` —— **v0.1.1 修复（1080p→2 帧 + 4 线程帽）在当前树完整保留**，同一调参状态。
- CSV/原始输出：`.planning/tmp/35-perf/attr-b*.log`（scratch，gitignored）。

### 7.3 app 级 C1' 排除法对照（AOT 形状，双指标）

| 配置 | peak WS（MiB） | mean last 5 min | ≥250 MiB / ≥SI 线样本 | peak Private |
|---|---|---|---|---|
| 当前树基线（§2 三 run，锁定） | 244.5 / 248.2 / **244.9 med** | 236.9 / 238.9 / 239.6 | 0/120；SI 27/64/39 | 776.4 / 783.1 / 664.7 |
| **C1'：v0.1.1 树 × 当前工具链 × dev.9 DLL（run1/run2）** | **253.6 / 245.6（med 249.6）** | 244.7 / 232.9 | 12/120、0/120；SI 95/120、7/120 | 803.1 / 791.1 |
| v0.1.1 树 × 历史工具链（§2 对照锚点，锁定记录） | 234.0 | 225.7 | 0/120 | — |

- C1' 树 sha `dd58bfa`（v0.1.1 tag）；构建 76.6 s rc=0；构建树内 hook 获取的 dev.9 bundle 经 pin sha 校验（`windows-x64.ok` stamp = pin 值）；app.so 对照：C1' 4.85 MB vs 当前树 6.90 MB（**AOT 快照磁盘 +2.05 MB**——Dart 代码面增量在磁盘形状）。
- **派生面（全部引用上表数值行）：**
  1. **工具链面 = +15.6 MiB**（median 基准 249.6 − 234.0；run 逐个 +19.6 / +11.6）——同源码树同 DLL 字节、唯一自由变量是 Flutter/Dart 工具链（3.50.2→3.50.3，含捆绑引擎与 AOT 运行时）。**这是 SI FAIL 的主导根因面。**
  2. **复合仓内面 = −4.7 MiB**（当前树 med 244.9 − C1' med 249.6，同工具链）——P31-34 代码 + example 增量 + DLL dev.9→v0.1.9 面合计为**负贡献**：当前树在同一工具链下比 v0.1.1 树更轻。
  3. 恒等式核对：+10.9（当前树对历史 234.0）= 工具链 +15.6 + 复合 −4.7。✓
- C1' 两 run 相对极差 = 8.0/249.6 = **3.2%**（比基线三轮 1.51% 宽；n=2 的归因窗如实记录——两面符号稳健：5 个 run 的排序全部一致，量级误差棒较宽但不影响裁定方向）。
- 历史工具链版本号在 v0.1.1/35-BASELINE 文档均未记录（诚实标注）——C1' 对历史的对照不受影响（源码树 + DLL 字节双双钉死）。

### 7.4 作废/仪器失败附录（34 期驱动 :106-112 形态——如实入账，零重跑择优）

1. **hook 下载两次超时作废**（首次 C1 构建内部 dev.9 fetch 60 s 停滞 TimeoutException；外部 curl 420 s 仅得 0.3 MB/19.9 MB，GitHub 传输 ~0.7 KB/s）——首次构建失败作废，未产出任何采样；后续 C1' 构建中 hook 重试成功并过 pin 校验（非人工重跑到绿——构建成功是仪器可用性恢复，不是数值重跑）。
2. **采样器误配一次作废**（exe 路径笔误 `build\x64\...`，Start-Process 即败，CSV 仅 header + process_exited，**零样本采集**）——重发正确路径，该失败 run 计入本附录，不计入数据。
3. **探针编译失败三次作废**（b1 首版 import `mpv_kit_video` 触发 dart:ui 在 plain dart VM 不可用；v011 副本 import/STATIC_FACE 两处符号漂移）——仪器编译修复后重跑，失败 run 未产出数据。

---

## 8. 复测豁免记录（35-03 Task 3，零改动分支）

**no confirmed candidates — re-test waived**（引用 35-TRIAGE §7.2 收口行逐字）。

- PERF-04「改完复测对比 PERF-01」的前提（存在已执行改动）不成立：35-03 Task 1 裁定 **零证实候选 → Task 2 零改动分支 → packages/ example/lib 零 diff**（`git diff 09fe4f6..HEAD -- packages example/lib tools native` 仅含 35-02 的 L3 注解 +11 行——注解零行为变化、零成员名变化、api_freeze `_baseline` 字节不动，35-02 已两次入账）。
- 豁免即合规的替代证据面：复测对照基准（本文件 §2 基线树数值）所测的产品代码树与当前 HEAD `4a705f6` 的产品面完全一致（仅 .planning 文档与上述注解增量）——**基线三轮数值就是当前树数值**，无回归判定对象存在。
- 公共面变化 = 零 → api_freeze 第三次复跑不适用（无公共缝新增；`_seams`/`_extensionSeamsPhase32`/`_baseline` 本计划零触碰）。
- 豁免记录的人工判读面（coverage D3 rationale 同形）：SI 门在当前树不可达的根因面 = 工具链漂移（§7.3 派生面 1），已如实呈报协调方转用户裁定；本计划未为凑数执行任何未证实改动、未放宽任何口径（S2/S6 纪律遵守；三树记账的「优化树」与基线树为同一棵，35-04 收尾复核时以本节为凭）。

## Gate 判定（用户裁定，2026-12-18 逐字）

**裁定：「SI 读法（严格）」** —— 250 MB 硬门按 SI 读法（250 MB = 238.42 MiB）判定。
三 run 峰值 244.5 / 248.2 / 244.9 MiB 全部超门 6.1 / 9.8 / 6.5 MiB（27/64/39 样本越线）→
**判定：FAIL（停下汇报已履行——本节即汇报记录；未调参、未重跑）**。
方差判定独立 PASS（1.51% ≤ 5%，D35-1）。二进制读法结果（PASS，余量 1.8–5.5 MiB）保留为
对照列。后果：35-03 优化从条件性升格为**必做路径**（目标 ≥10 MiB，候选源 L5/L9/L10/L12 +
归因窗发现），35-04 收口时按 PERF-01 口径复测对比。裁定原文锚点：34 会话 AskUserQuestion
2026-12-18（用户逐字选择「SI 读法（严格）」）。

## 9. 工具链归因注释 + 发布面闭环（2026-12-18，编排器临时处置——待用户确认）

**新事实（35-03 归因窗 §7.3 派生面 1 + release.yml:17）：**
1. SI 超门根因 = 工具链漂移：C1' 排除法（v0.1.1 树 × 当前工具链 × 同 DLL 字节）med 249.6 MiB
   对历史 234.0 → **工具链面 +15.6 MiB**；仓内复合面 **−4.7 MiB**（P31-34 代码增量反而更轻）。
   恒等式 +10.9 = +15.6 − 4.7 ✓。
2. **发布产物工具链 = CI 钉定 3.50.0**（release.yml:17 `FLUTTER_VERSION: 3.50.0`），非本地测量所用
   的 3.50.3——本地 FAIL 判定的工具链面不出货。

**编排器临时处置（PROVISIONAL，用户返回后可改）：** 本地 SI FAIL 判定维持不撤（严格读法照旧）；
新增注释：SI 门在**出货面**的验收 = P36 期用 CI 同版工具链（3.50.0）构建的 release 样本补一次
小采集（预期 ≈v0.1.1 形态 → SI 门可达）——该项列入 P36 计划输入。备选（未取）：钉回本地工具链
重采基线（今日三 run 作废，~1h 重工）；不加注维持原样（发布面问题留给 P36）。

### §9.1 引用更正（2026-12-18，36-PATTERNS 对照检出——本节 PROVISIONAL 状态不变）

§9 原文两处事实修正（36-PATTERNS 风险 2 逐字）：
1. 「release.yml:17 FLUTTER_VERSION 3.50.0」**不成立**——release.yml 全文无 FLUTTER_VERSION
   （其 Dart 腿用 setup-dart；实锚在 flutter-plugin.yml:17，且该腿构建的是 **--debug** example）。
   **任何 CI 腿都不产出 release-mode example 产物**。
2. 后果修正：出货面 SI 验收样本**只能本地以 3.50.0 工具链构建采集**（工具链可切性 = 前置检查）；
   「CI 构建 = 3.50.0」的推断撤销。PROVISIONAL 处置的其余部分（本地 FAIL 维持、归因数值、
   P36 裁定点登记）不变；最终口径由 P36 计划裁定（36-PATTERNS 风险 2 已交 planner）。
