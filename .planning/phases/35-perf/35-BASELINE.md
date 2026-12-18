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

## Gate 判定（用户裁定，2026-12-18 逐字）

**裁定：「SI 读法（严格）」** —— 250 MB 硬门按 SI 读法（250 MB = 238.42 MiB）判定。
三 run 峰值 244.5 / 248.2 / 244.9 MiB 全部超门 6.1 / 9.8 / 6.5 MiB（27/64/39 样本越线）→
**判定：FAIL（停下汇报已履行——本节即汇报记录；未调参、未重跑）**。
方差判定独立 PASS（1.51% ≤ 5%，D35-1）。二进制读法结果（PASS，余量 1.8–5.5 MiB）保留为
对照列。后果：35-03 优化从条件性升格为**必做路径**（目标 ≥10 MiB，候选源 L5/L9/L10/L12 +
归因窗发现），35-04 收口时按 PERF-01 口径复测对比。裁定原文锚点：34 会话 AskUserQuestion
2026-12-18（用户逐字选择「SI 读法（严格）」）。
