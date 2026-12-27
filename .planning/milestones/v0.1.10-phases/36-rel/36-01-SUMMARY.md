---
phase: 36-rel
plan: 01
subsystem: release-engineering
tags: [REL-03, REL-05, REL-04-SI, release, si-sample, v0.1.10]
requires:
  - Phase 31-35 完成树（0f232c6 及其后 .planning 增量）
  - v0.1.9 发布链先例（28-03/28-04 命令级记录）
  - flutter-plugin.yml:17 FLUTTER_VERSION: 3.50.0（CI 钉定工具链锚）
provides:
  - "release.yml publish job 双位点编辑：显式 --latest (:433) + Stable release. notes 姿态 (:434)——手工转正步骤消除的仓库面"
  - "v0.1.10 bump 集：三 pubspec 0.1.10 互等 + mpv_kit_libs CHANGELOG 新建 0.1.10 节 + mk/mkv 追写 Phase 34 缩略图条目 + README:8 状态行——发布候选文档面"
  - "36-SI-SAMPLE.md：出货面 SI 采样记录（PROVISIONAL），判定收据串 SI-SAMPLE: FAIL（机器可读，36-02 发布门 SI item 的判定输入锚）"
  - "发布候选树 f2bcd6d（编辑+bump 就位，native/ 对 v0.1.9 零 diff）"
affects:
  - 36-02（发布门：推送 + hosted 三面 + 门禁聚合——SI item 以本计划 FAIL 收据为输入，红即停）
  - 36-03（T1 checkpoint:decision = SI PROVISIONAL 用户确认点 + tag→Release→pin→pub 链）
tech-stack:
  added:
    - "Flutter 3.50.0 stable 第二 SDK（D:/flutter-3.50.0，官方 release archive 直装仓外，sha256 对官方 releases_windows.json 核对：35fb843409c80a1c69b64bbae1756bba437222f909622d83540e266e1759aab8）"
  patterns:
    - "pub workspace 成员路径解析（candidate Dart 面免 overrides）"
    - "35-BASELINE §9 临时处置的执行半边（PROVISIONAL 停下汇报形态）"
key-files:
  created:
    - .planning/phases/36-rel/36-SI-SAMPLE.md
    - .planning/phases/36-rel/36-01-SUMMARY.md
  modified:
    - .github/workflows/release.yml
    - packages/mpv_kit/pubspec.yaml
    - packages/mpv_kit_video/pubspec.yaml
    - packages/mpv_kit_libs/pubspec.yaml
    - packages/mpv_kit/CHANGELOG.md
    - packages/mpv_kit_video/CHANGELOG.md
    - packages/mpv_kit_libs/CHANGELOG.md
    - README.md
    - .planning/phases/36-rel/36-VALIDATION.md
decisions:
  - "--latest 显式旗标（裁定 a，plan 定案）：复刻手工转正双参数语义 + gh release view isLatest 可机器验证"
  - "bump 追写裁定：mk/mkv 既有 0.1.10 节缺 Phase 34 缩略图 release 级条目（planner『P31-35 累积』实为 P31-33）→ 按节内形状各追写一条；P35 零改动分支无条目可写"
  - "overrides 未施加（偏离 plan T3 步 2）：example 是 pub workspace 成员、成员恒路径解析且成员级 dependency_overrides 被 pub 拒绝——候选面免 overrides 达成（pub deps 收据 3 × 0.1.10）"
  - "SI 判定门 FAIL 即停：peak 240.3 ≥ 238.42（SI 线）→ SI-SAMPLE: FAIL 落档，未调参未重跑，等用户裁定（36-03 T1）；36-02 不启动"
metrics:
  duration: ~36 min
  completed: 2026-12-18
  tasks: 3/3
status: complete
actuals:
  tokens: 3600      # chars/4 over realized diff（153+/10- 全部提交内容 ≈ 14.3K chars；估算 72000 为 planning 期全上下文口径，不可比如实记录）
  tasks: 3
  commits: 4        # MEASURED: git rev-list --count e46acd5..HEAD —— 3 个本计划提交（e1008c0/f2bcd6d/f62ffd5）+ 1 个并发用户提交（6933e0d docs(35-gates) WINDOWS row 23，TATboy210 23:24:26+0800 落在 ledger 区间内，非本计划工作，如实入账）
plan_head_before: e46acd580a49e845f3391c6792146a5b23e0a7a0
plan_head_after: 6933e0d63921997f21fd8d1194599c24f9e282ab
---

# Phase 36 Plan 01: REL-03 双位点修复 + REL-05 bump 集 + SI 出货面采样 Summary

**publish job 创建 stable+Latest Release（显式 --latest + stable 姿态 notes，原位双位点）+ 三包 0.1.10 bump（libs 新节 + Phase 34 缩略图条目追写 + README）+ Flutter 3.50.0 第二 SDK 出货面 SI 采样（SI-SAMPLE: FAIL，PROVISIONAL 等用户裁定）。**

## Task Status

| Task | Name | Commit | Files | 验证 |
|------|------|--------|-------|------|
| 1 | REL-03 release.yml 双位点原位编辑（:431-:434） | `e1008c0` | .github/workflows/release.yml | 五门全过（见下） |
| 2 | REL-05 bump 集（三包 0.1.10 + CHANGELOG ×3 + README + 一致性门） | `f2bcd6d` | 3 pubspec + 3 CHANGELOG + README + 36-VALIDATION | 互等门 + 节门 + 一致性门全过 |
| 3 | SI 出货面采样 + 36-SI-SAMPLE.md（PROVISIONAL） | `f62ffd5` | 36-SI-SAMPLE.md + 36-VALIDATION | 四门全过；判定 = **FAIL**（停下汇报已履行） |

### Task 1 收据（REL-03）

- `wc -l` == 434（原位守恒）；`--latest` @:433 计 1；`Stable release` @:434 计 1；`grep -ci prerelease` == 0（预发布字面全文件零残留）；`yaml.safe_load` OK。
- git diff 单文件复核：唯一 hunk 在 :430-434 上下文，仅 :433/:434 两行文本变化，:431/:432 与六目标构建腿 / 资产自证面（:397-426）/ concurrency 面（:386-391）零触碰。
- 行号漂移核对（T-36-02 缓解）：执行前重读 :425-435——planner 锚点 :431/:433/:434 与执行时实测一致，零漂移，如实记录。
- 发布面语义验证（isPrerelease=false + isLatest=true）按 VALIDATION 映射归 36-03 T2（Release view 面，本计划不可达）。

### Task 2 收据（REL-05）

- `VERSION-EQUALITY: 3 x 0.1.10`（三包互等机械化门——check_consistency 不校验此面的缺口 2 人工门）。
- 三包 CHANGELOG `## 0.1.10` 顶节各计 1：libs **新建**（照 0.1.9 节形状：Bundle pin target `v0.1.10` 声明 + 六目标 SHA-256 经 pin_bundles.dart 校验声明——数值兑现 = 36-03 pin 步）；mk/mkv 既有节零破坏、既有条目零删改。
- **追写裁定（plan T2 条件分支触发）**：审阅发现 mk/mkv 既有 0.1.10 节只含 P31-33 条目——Phase 34 缩略图引擎（mpv_kit：`ThumbnailEngine`/`ThumbnailCache`/`MpvThumbnailCompat`；mpv_kit_video：`MpvThumbnails`/`MpvThumbnailProvider`/`MpvThumbnailView`，均 barrel 公开导出）零 CHANGELOG 条目（36-PATTERNS §2「P31-35 逐条累积」实为 P31-33）→ 按计划「缺 release 级条目即追写」分支，各追写一条（节内既有条目形状）。P35 零改动分支（35-02 仅 test-only 注解）无条目可写，no-op 如实记录。
- README:8 状态行 0.1.9 → 0.1.10（35a2025 先例形状；`mpv-version-readme-foreign` 警示就地清除——一致性门 12 条命名不变量全 ok）。
- 一致性门末行：`CONSISTENCY: all invariants hold`。

### Task 3 收据（REL-04 SI 半边）——判定 FAIL，停下汇报

**收据串（唯一，:75）：`SI-SAMPLE: FAIL`**

- 工具链可切换性前置检查 PASS：fvm 不在 PATH（照计划留档）→ 官方 release archive 直装 `D:/flutter-3.50.0`（仓外），归档 sha256 `35fb8434…59aab8` 与官方 `releases_windows.json` 逐字节相等，bootstrap 后 `flutter --version` = 3.50.0 stable / Dart 3.14.0 / Engine bf601093ad。
- 采样树 Dart 面 = 候选面收据：pub workspace 成员路径解析（无 overrides），`flutter pub deps` = mpv_kit / mpv_kit_libs / mpv_kit_video **3 × 0.1.10**；`pubspec.lock`（tracked）pub get + build 两轮前后 sha256 逐字节不变；`example/pubspec.yaml` 零编辑。
- 构建：`flutter build windows --release`（3.50.0 SDK）rc=0，230.7 s；hook 按当前 pin 取 v0.1.9 bundle（构建 rc=0 即 pin sha256 校验过）。
- 采集（v0.1.1 口径，单次）：120/120 样本 × 5 s 完整 600 s 窗；**peak WS 240.3 MiB** / min 197.5 / mean last 5 min 234.3 / first10-last10 215.1→237.9 (+22.8) / **SI 线越线样本 7/120** / peak Private 781.6 MiB。
- 判定（门采集前定死）：240.3 ≥ 238.42（250 MB SI 读法）→ **FAIL，超门 1.88 MiB**；二进制读法对照列 PASS（余量 9.7 MiB，0/120 ≥250 MiB）。
- **停下汇报已履行——36-SI-SAMPLE.md §3 即汇报记录；未调参、未重跑、零作废 run。** 双向对照：v0.1.1 历史锚 234.0（线下 4.4）；P35 三 run 244.5/248.2/244.9（3.50.3 面）；本采样 240.3（3.50.0 出货面——比本地面轻 4.2~7.9 MiB，§9 方向性预期兑现，但「SI 门可达」未兑现，仍贴线上方）。
- 后果（照 plan 编码）：36-02 发布门 SI item 输入 = 本 FAIL 收据，红即停不进 tag；**36-02 不启动直至用户裁定**（36-02 T1 precondition）；用户确认点 = **36-03 T1 检查点**（PROVISIONAL 兑现处）。权威佐证面：50307077566（in_progress @16d03d3）不替代六目标门（checker 已核对）。

## Deviations from Plan

### [Rule 3 - Plan premise error] dependency_overrides 未施加（T3 步 2）

- **Found during:** Task 3 步 2
- **Issue:** 计划前提「无 overrides 时 example 解析 pub 0.1.9 非候选面」对本仓结构不成立：example 是 pub **workspace 成员**（根 pubspec workspace 列表含 example；`resolution: workspace`）——workspace 成员恒从仓内路径解析，pub.dev 对成员零查询；且 pub 工作区语义下成员级 `dependency_overrides` 不合法（只允许 workspace 根）。按计划字面追加会直接破坏解析。
- **Fix:** 以计划意图（采样树 Dart 面 = 候选树 v0.1.10 发布面）为准——零编辑达成，构建时实采解析收据 `pub deps` = 3 × 0.1.10（0.1.10 仅存在于候选树，pub.dev latest 仍 0.1.9，来源无歧义）。`example/pubspec.yaml` porcelain 空（还原门以零施加满足，字节还原证明在 36-SI-SAMPLE §1.2）。
- **Files modified:** 无（比计划更干净的实现路径）
- **Commit:** n/a（无编辑）

### 过程注记（非采样作废面，已在 36-SI-SAMPLE §1.1/§5 记录）

第二 SDK bootstrap 初次停滞：无代理的首次 `flutter --version` 在版本检查网络取数处持锁停滞、后续并发调用静默等锁零输出——终止 6 个 SDK 进程后单次带代理 bootstrap 成功。发生在任何样本采集之前（仪器可用性恢复，35-BASELINE §7.4 条 1 同构），未消耗任何采样窗，零重跑择优。

## Known Stubs

无——本计划零产品代码改动（`git diff e46acd5..HEAD -- 'packages/*/lib/**' native/ example/lib` 计 0 行），零占位实现。

## Threat Flags

无新增面——release.yml 编辑在计划 `<threat_model>` 授权面内（:431-:434，wc==434 守恒门验证越界为零）；SI 采样数值经门采集前定死 + 单次采集 + 附录如实（T-36-03 缓解全链执行）。

## 全计划验证（plan <verification> 对照）

- Task 1：wc 434 守恒 ✓ + --latest@433 ✓ + Stable release@434 ✓ + 预发布字面 -ci==0 ✓ + YAML-OK ✓；:431-:434 以外零 hunk ✓
- Task 2：version==0.1.10 计 3 ✓ + libs 新节 1 ✓ + mk/mkv 顶节 guard 各 1 ✓ + README ≥1 ✓ + consistency 末行绿 ✓
- Task 3：SI-SAMPLE 收据串唯一 ✓ + 238.42 在档 ✓ + PROVISIONAL 在档 ✓ + example/pubspec.yaml porcelain 空 ✓
- 全计划：products 面改动 = release.yml + 3 pubspec + 3 CHANGELOG + README（8 文件，+22/−6）；example/pubspec.yaml 净 diff 为空（零提交零工作树改动）；`.planning/tmp/` 入库计 0；产品代码 diff 计 0 行 ✓

## Commits

- `e1008c0` — docs/release(36-01): publish job 创建 stable+Latest Release——移除预发布旗标改显式 --latest 并改写 notes 姿态
- `f2bcd6d` — chore(36-01): bump mpv_kit packages to 0.1.10 and update CHANGELOGs (libs new section) + README status line (v0.1.10 release prep)
- `f62ffd5` — docs(36-01): SI shipping-surface acceptance sample — Flutter 3.50.0 second SDK release build, SI-SAMPLE: FAIL (peak WS 240.3 MiB vs SI line 238.42, +1.88 MiB, 7/120; single collection, zero discarded runs; PROVISIONAL, user ruling at 36-03 T1)
- `6933e0d` — （并发用户提交，非本计划工作：docs(35-gates) WINDOWS row 23，TATboy210 23:24:26+0800——落在 ledger 区间内如实入账，未触碰）

## Self-Check: PASSED

- 创建文件在案：36-SI-SAMPLE.md / 36-01-SUMMARY.md / 36-VALIDATION.md 均存在。
- 提交在案（HEAD 祖先）：e1008c0 ✓ / f2bcd6d ✓ / f62ffd5 ✓。
- 关键内容在案：release.yml `--latest` 计 1；README 0.1.10 计 1。
- ledger 测量：`plan_head_before` = e46acd580a49e845f3391c6792146a5b23e0a7a0；`commits` = `git rev-list --count` = 4（3 计划 + 1 并发用户提交 6933e0d）。
