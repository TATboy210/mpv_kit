# Phase 36 SI 出货面验收采样 — Flutter 3.50.0 第二 SDK release 样本（35-BASELINE §9 执行半边）

**Status: PROVISIONAL** —— 用户确认点 = **36-03 T1 检查点**（35-BASELINE §9「待用户确认」在该检查点兑现）。
本判定是「出货面验收」不是撤回 P35 FAIL——35-BASELINE §9 逐字「本地 SI FAIL 判定维持不撤」；
本地 3.50.3 三 run 的 FAIL 记录与本文件并行在档。
**Gate:** example app + local 1080p + default hardware decode + 10 min stable → Windows Working Set
**< 238.42 MiB（SI 线 = 250 MB SI 读法，250 MB = 238.42 MiB，照 35-BASELINE Gate 判定逐字）**——判定门采集前定死（36-01 PLAN T3 action 步 4；数值判读是人工裁定面，PROVISIONAL）。
**Tree:** `f2bcd6d92261aa9fa920d4fc5a08914880ba8f0e`（采样树 = 发布候选 HEAD = REL-03 编辑 `e1008c0` + bump `f2bcd6d` 之后；`git diff v0.1.9..HEAD -- native/` 为空——bundle DLL 字节面 = v0.1.9 pin，见残差节）
**Machine:** Windows 11 x64（家庭版 中文版 64-bit）, NVIDIA GeForce RTX 4060 Laptop GPU, 32 GiB RAM（v0.1.1 BASELINE / 35-BASELINE 同一台真机——唯一真机）
**Flutter:** **3.50.0 stable 第二 SDK**（`D:/flutter-3.50.0`，官方 release archive 直装仓外目录） / **Dart 3.14.0**（v0.1.1 BASELINE :3-7 头注形状）

---

## 1. 方法（v0.1.1 口径，36-PATTERNS §7 / No Analog Found 指引）

### 1.1 第二 SDK 获取与校验（flutter-plugin.yml:17 锚——§9.1 更正后的唯一权威锚点）

- 前置检查：`fvm` 不在 PATH（planner 2026-12-18 探测同款，执行照跑留档）；本机默认工具链
  `/d/flutter` = 3.50.3 stable / Dart 3.14.3（35-BASELINE 测量所用面）。
- 裁定路径（36-PATTERNS §7「fvm/直装」两选项中 planner 取**直装**）：Flutter 官方 release archive
  `stable/windows/flutter_windows_3.50.0-stable.zip`（storage.googleapis.com flutter_infra_release，
  经 relay 127.0.0.1:7897），归档 1,868,535,132 字节。
- **归档 sha256 对官方 `releases_windows.json` 清单核对**：归档实测
  `35fb843409c80a1c69b64bbae1756bba437222f909622d83540e266e1759aab8`
  ＝ 清单 3.50.0 stable 条目 `sha256` 逐字节相等（清单 dart_sdk_version: 3.14.0，release_date
  2026-11-11）——记录 digest 于本行，归档保存在 `.planning/tmp/36-rel/`（gitignore，不入库）。
- 解压至仓外 `D:/flutter-3.50.0`（绝不入仓）；`flutter --version` 收据：
  **Flutter 3.50.0 • channel stable / Framework ab2912035e (2026-11-09) / Engine bf601093ad /
  Tools • Dart 3.14.0 • DevTools 2.61.0**（`.planning/tmp/36-rel/flutter-bootstrap.log`）。
- 过程注记（工具链可用性，非采样作废面）：首次 bootstrap 未带代理的调用在版本检查网络取数
  处停滞持锁，后续并发调用静默等锁零输出——终止 6 个 SDK 进程后单次带代理 bootstrap 成功
  （仪器可用性恢复，35-BASELINE §7.4 条 1 同构：非数值重跑）。

### 1.2 采样树 Dart 面（candidate face）——overrides 事实与还原声明

- **临时 dependency_overrides 未施加**（与 36-01 PLAN T3 步 2 的偏离，如实记录）：example 是
  pub **workspace 成员**（根 `pubspec.yaml` workspace 列 example + 三包；example `resolution:
  workspace`）——workspace 成员恒从仓内路径解析，pub.dev 对成员零查询；且 pub 工作区语义下
  `dependency_overrides` 只允许在 workspace 根，成员级节会被 pub 拒绝。计划的 overrides 前提
  （「无 overrides 会解析 pub 0.1.9」）对本仓结构不成立。
- **候选面解析收据（构建时实采）**：`flutter pub deps`（3.50.0 SDK）＝
  `mpv_kit 0.1.10 / mpv_kit_libs 0.1.10 / mpv_kit_video 0.1.10`——pub.dev 现行 latest 为 0.1.9，
  0.1.10 只能来自候选树 workspace 成员（bump `f2bcd6d` 之后）→ **采样树 Dart 面 = v0.1.10 发布面**。
- `pubspec.lock`（tracked，BUILD-04 策略）pub get 前后 sha256 逐字节不变（`.planning/tmp/36-rel/
  lock-before.sha256` 校验 OK ×2——pub get 与 build 各一次）；`example/pubspec.yaml` 全程零编辑
  （`git status --porcelain -- example/pubspec.yaml` 空——字节还原门以「零施加」满足）。

### 1.3 构建与采集（v0.1.1 BASELINE :12-27 协议逐字移植）

- 构建：`D:/flutter-3.50.0/bin/flutter build windows --release`（cwd `example`）——rc=0，230.7 s
  （35-01 同款构建在 3.50.3 为 250.9 s）；产物 `example/build/windows/x64/runner/Release/
  mpv_kit_example.exe`。hook 按当前 pin 获取 v0.1.9 bundle DLL（FFmpeg 8.x 套件在 Release 目录
  在档；hook 校验失败即构建失败——构建 rc=0 即 pin 校验过）。
- 采集：`Get-Process` `WorkingSet64`（门指标）+ `PrivateMemorySize64`（归因）每 5 s × 600 s，
  经 `.planning/tmp/36-rel/p36-si-sample.ps1`（LOCAL SCRATCH，gitignore，绝不提交；35 期
  p35-sample.ps1 逐行移植，仅头注自证换 36）。
- 对象：release 样本 + HUD 可见（默认 `hudVisible = true`）+ `MPV_KIT_EXAMPLE_AO=null` +
  `D:\mpv_kit\.planning\tmp\1080p-loop.m3u`（200 绝对路径条目，35-BASELINE §1 同款）+ 默认硬解
  （采样器零 hwdec 覆写；run1 起始 WS 214.4 MiB ≈ 35 期 run1 ~216 MiB 同量级——非 289 MB 误配签名）。
- **单次采集**（方差门槛不适用——36-PATTERNS No Analog Found 指引）；作废/仪器失败记附录，
  零重跑择优；判定门在采集前定死（本文件头注 Gate 行 + 36-01 PLAN 同文）。

## 2. 数值（v0.1.1 BASELINE :35-39 表列契约，单 run 一行）

| Run | Peak WS | Min WS | Mean last 5 min | First 10 / last 10 | Samples ≥250 MiB | Samples ≥250 MB SI (≥238.4 MiB) | Peak Private |
|---|---:|---:|---:|---:|---:|---:|---:|
| run1（唯一 run） | **240.3 MiB** | 197.5 | 234.3 | 215.1 / 237.9 (+22.8) | **0 / 120** | **7 / 120** | 781.6 MiB |

- CSV 原始账：`.planning/tmp/36-rel/si-run1.csv`（120 样本 × 5 s = 完整 600 s 窗；header + `done`
  收尾行；未编辑）。
- Working Set is the gate metric; Private memory is recorded for attribution only（S1 双指标逐字）。

## 3. 判定（门采集前定死）

SI-SAMPLE: FAIL

- 门引用：SI 线 238.42 MiB（250 MB SI 读法，35-BASELINE Gate 判定节逐字换算 250 MB =
  250000000 bytes = 238.42 MiB）。
- 判定：run1 peak WS 240.3 MiB **≥ 238.42 MiB**——超门 **1.88 MiB**（7/120 样本越线；越线样本
  聚集于窗内回放稳态瞬态，mean last 5 min 234.3 MiB 在线下 4.1 MiB）。
- **停下汇报已履行——本节即汇报记录；未调参、未重跑。** 后续：36-02 发布门 SI item 以本收据串
  为输入（门禁纪律「任何一项为红即停，不进入 tag」）——SI 红即不进 tag，**等用户裁定读法或
  接受已知态**；36-03 T1 检查点 = 用户确认点（PROVISIONAL 兑现处）。工具链面是 35-03 钉死的
  外部因素，本 FAIL 不构成产品缺陷，但按纪律不进 tag。
- 双向对照锚点（同机同口径）：

| 锚点 | 工具链 | Peak WS | 对 SI 线 238.42 |
|---|---|---:|---|
| v0.1.1 修复后（历史锚） | 历史（版本号未记录，35-BASELINE §7.3 诚实标注） | 234.0 MiB | −4.4 MiB（贴线下） |
| P35 三 run（本地测量面） | 3.50.3 / Dart 3.14.3 | 244.5 / 248.2 / 244.9 MiB | +6.1 / +9.8 / +6.5 MiB |
| **本采样 run1（出货面）** | **3.50.0 / Dart 3.14.0（CI 钉定面）** | **240.3 MiB** | **+1.88 MiB** |

- 二进制读法对照列（35-BASELINE 同款双读法报出，非判定）：250 MiB = 262144000 bytes——run1
  240.3 < 250 MiB，**PASS** 余量 9.7 MiB；0/120 样本 ≥250 MiB。
- 交叉注记（供用户裁定输入，不改变判定）：3.50.0 面对本地 3.50.3 三 run 峰值下降
  −4.2 ~ −7.9 MiB——35-BASELINE §9「工具链面不出货」的方向性预期兑现（越线样本 27/64/39 →
  7/120），但「SI 门可达」的预期**未**兑现：3.50.0 面仍贴线上方 1.88 MiB。

## 4. 残差

1. **v0.1.10 bundle 字节面残差**：采样树 hook 按当前 pin 取 **v0.1.9** bundle DLL（`git diff
   v0.1.9..HEAD -- native/` 空，planner 核验同款照跑留档）——v0.1.10 Release 的 bundle 字节面在
   36-03 pin 步方定（Release 资产 SHA256SUMS 是 pin 的唯一输入），本采样的 DLL = v0.1.9 字节。
   本面属 36-01 PLAN T3 action 步 2 明文记录的残差，非测量缺陷。
2. **macOS CI 构建漂移先例**（v0.1.8→v0.1.9）：Release 资产由 CI 六目标构建，与本本地 Windows
   样本存在构建面差异——本采样只覆盖 Windows x64 出货面的本地等价构建（无 CI release-mode
   example 腿——§9.1 更正），不外推 macOS/Linux。
3. **单机单次 caveat**（照 32 期写法）：Windows 11 单真机（RTX 4060 Laptop / 32 GiB）单次采集，
   机间方差未测；单次采集是本采样的计划裁定（方差门槛不适用），非抽样瑕疵。
4. **§9.1 锚点更正引用**：35-BASELINE §9 所写「release.yml:17 FLUTTER_VERSION 3.50.0」不成立
   （该文件无 FLUTTER_VERSION）——本采样实锚 `flutter-plugin.yml:17`；「任何 CI 腿都不产出
   release-mode example 产物」成立，故出货面样本只能本地以 3.50.0 构建（本文件即其执行记录）。

## 5. 附录（作废 run / 仪器失败）

- **零作废采样 run。** 采集一次成功（120/120 样本完整 + `done` 收尾行），零误配、零重跑、
  零择优。
- 仪器可用性注记（非采样作废面，§1.1 已记）：第二 SDK bootstrap 初次停滞持锁（无代理调用
  版本检查网络取数）——终止后单次带代理 bootstrap 成功；发生在任何样本采集之前，未消耗任何
  采样窗。

---

*Collected by plan 36-01 Task 3, 2026-12-18. Sampler: `.planning/tmp/36-rel/p36-si-sample.ps1` (untracked scratch, never committed); CSV `.planning/tmp/36-rel/si-run1.csv`; threshold fixed before collection (36-01 PLAN T3 + 本文件头注); single collection — zero discarded runs, zero re-runs; PROVISIONAL — 用户确认点 = 36-03 T1 检查点.*

## Gate 处置（用户裁定，2026-12-18 逐字：「方案 a」）

**接受已知态发布**：SI FAIL（240.3 MiB 对 238.42 SI 线，超 1.88 MiB / 0.79%）作为**工具链归因已知态**
记录在案（根因链完整：35-03 归因窗 C1' 排除法 +15.6/−4.7 分解 + 本采样 3.50.0 出货面数据）；
发布门第 9 项标 **`RED-user-override`**（引用本裁定逐字，35 期 user-ruled overrides 同形）；
**发布链照走**。仓内面 −4.7 MiB 与回放机器面 −1.9 MiB 零回归的干净记录同档保留。
