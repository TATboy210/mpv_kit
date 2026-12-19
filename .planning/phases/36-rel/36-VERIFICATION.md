---
phase: 36-rel
verified: 2026-12-19T00:26:35Z
status: passed
score: 15/15 must-haves verified
behavior_unverified: 0
overrides_applied: 1
overrides:
  - must_have: "SI 出货面验收采样判定 PASS（peak WS < 238.42 MiB SI 线）"
    reason: "采样 FAIL 如实入档（peak WS 240.3 MiB 对 SI 线 238.42 MiB，超 1.88 MiB / 0.79%，7/120 样本越线；单次采集、零作废零重跑）——用户裁定 2026-12-18（档面记日期级）逐字「方案 a」：接受为工具链归因已知态（根因链 = 35-03 归因窗 C1' 排除法 + 本采样 Flutter 3.50.0 出货面数据），发布门第 9 项标 RED-user-override、发布链照走。36-01 SI 真值本身（采样完成 + 判定门按前定门槛执行 + FAIL→停下汇报→等裁定）按原样 VERIFIED——本 override 覆盖的是 SI 门读数，不是流程真值。逐字在档：36-SI-SAMPLE.md「Gate 处置」节 + 36-GATE.md §5.1。"
    accepted_by: "user（RULING 2026-12-18「方案 a」——36-SI-SAMPLE.md「Gate 处置」节逐字在档）"
    accepted_at: "2026-12-18T00:00:00Z"
covered_files:
  - .github/workflows/release.yml
  - .planning/phases/36-rel/36-01-PLAN.md
  - .planning/phases/36-rel/36-01-SUMMARY.md
  - .planning/phases/36-rel/36-02-PLAN.md
  - .planning/phases/36-rel/36-02-SUMMARY.md
  - .planning/phases/36-rel/36-03-PLAN.md
  - .planning/phases/36-rel/36-03-SUMMARY.md
  - .planning/phases/36-rel/36-CHECK.md
  - .planning/phases/36-rel/36-GATE.md
  - .planning/phases/36-rel/36-PATTERNS.md
  - .planning/phases/36-rel/36-SI-SAMPLE.md
  - .planning/phases/36-rel/36-VALIDATION.md
  - README.md
  - SECURITY.md
  - packages/mpv_kit/CHANGELOG.md
  - packages/mpv_kit/pubspec.yaml
  - packages/mpv_kit_libs/CHANGELOG.md
  - packages/mpv_kit_libs/lib/src/bundles.dart
  - packages/mpv_kit_libs/pubspec.yaml
  - packages/mpv_kit_video/CHANGELOG.md
  - packages/mpv_kit_video/pubspec.yaml
covered_digest: "v4:sha256:cbbe9333f384c4a0465313a295fdc1f039684ad0a5474f0ef0b1cacf56b65b5a"
re_verification:
  previous_status: none (initial verification)
  previous_score: n/a
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Phase 36: REL v0.1.10 自动发布 Verification Report

**Phase Goal:** 门禁全绿后 v0.1.10 自动到达消费者：逐步门控、失败即停的发布链——六目标 CI + golden / 门禁 + 各阶段 VERIFICATION 全绿 → tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包 0.1.10；转正不再依赖手工操作，任何失败立即停下汇报、绝不推红。
**Verified:** 2026-12-19T00:26:35Z（本机，HEAD `387aa0b`，分支 feat/mpv-master-upgrade）
**Status:** passed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

合并秩：ROADMAP SC1-4（契约面）在前，三 PLAN must_haves 真值在后；证据全部为第一手活记录（gh/curl/git/dart 实跑输出）或在档活记录只读引用（零重跑大套件）。

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1：release.yml publish 不再无条件 `--prerelease`；v0.1.10 以 stable + Latest 出现，零手工转正 | ✓ VERIFIED | 第一手：release.yml :441 `--latest \` + :442 notes 含 `Stable release.`（双位点编辑在树）；live `gh release view v0.1.10` → isPrerelease=false + isDraft=false；live `gh api releases/latest` → v0.1.10；release body 含 `Stable release.`、零预发布宣告；链记录零手工 `gh release edit`。行号漂移如实记录：36-01 时点 :433/:434 → 现时 :441/:442（位移 8 行，源 = 授权加固提交 c5a4422 的 release.yml intel 隔离编辑，+8 行在中段；SC1 的 :425 亦为历史锚——漂移记录是 36-01 真值明文义务，已履行） |
| 2 | SC2：发布链逐步门控并有证据；顺序 tag → Release → pin → pub；不可撤回的 pub 只在前序全绿后执行 | ✓ VERIFIED | 第一手 live 全链：tag run 50407706610 conclusion=success、headSha=4cae09e、7/7 job success（六构建腿 + publish=success 首次真实执行）；Release 资产 8（6 bundle + SHA256SUMS + sources-v0.1.10.tar.gz）；SHA256SUMS ↔ API assets[].digest 7/7 bit-for-bit（现场下载逐行对照）；live `dart run tools/pin_bundles.dart --check` → `PINS OK tag=v0.1.10 targets=6` rc=0；live pub.dev API 3 × latest=0.1.10。顺序：annotated tag 2026-12-18T23:08:25Z → Release published_at 2026-12-19T00:03:33Z → pin 提交 c34cdfe 2026-12-19T00:10:20Z → pub 00:12:08/00:12:16/00:12:27Z——四步时间戳单调，无裁量倒挂 |
| 3 | SC3：任一步失败即停——失败有汇报记录，未推红，门禁未绿时零对外发布动作 | ✓ VERIFIED | 活记录：36-GATE.md §4 `GATE: RED`（①③ 新红）+ §5.2 停下汇报记录（未执行步清单：零 tag/Release/pin/pub）+ §0 push 仅 planning 文档（产品面自 5aa0b06 零增量）+ §1 干跑 publish=skipped（零 Release 泄漏，overdetermined skip）。时间线第一手：GATE RED 判定 2026-12-18T18:0xZ → 36-03 未启动 → §6 重验双 SUCCESS（50358906072 + 50358914686 六目标全绿首次）→ checkpoint 逐字 go（2026-12-19）→ 链执行。live `gh release list` 无杂散 Release（v0.1.10 Latest + 历史五条）。「失败即停」行为由真实 RED→停事件直接兑现（非演练——ROADMAP:720 禁制造真实失败，未违反） |
| 4 | SC4：SECURITY.md SC-3 随 pin 更新；三包版本 + CHANGELOG 0.1.10；check_consistency 通过 | ✓ VERIFIED | 第一手：SECURITY.md:40 SC-3 行 = `pins bundleTag v0.1.10` + `PINS OK tag=v0.1.10 targets=6` + verified (2026-12-19)；v0.1.8 字面 SECURITY.md=0、bundles.dart=0（grep -c 双零）；三 pubspec `version: 0.1.10` ×3；三 CHANGELOG 顶节 `## 0.1.10`（libs 新建节在档）；README:8 `0.1.10`；live `dart run tools/check_consistency.dart` → `CONSISTENCY: all invariants hold` rc=0 |
| 5 | 36-01 T1：REL-03 双位点原位编辑（显式 --latest + Stable release. notes） | ✓ VERIFIED | 第一手：:441-:442 双位点内容在树（漂移 8 行如实记录，见 #1）；c5a4422 diff 只触 intel 采样步（+10/-1），REL-03 位点未被后续触碰（git log release.yml：e1008c0 → c5a4422 两笔，位点行自 c5a4422 起零变更） |
| 6 | 36-01 T2：REL-05 bump 集（三包互等 + libs CHANGELOG 新节 + README + 一致性门） | ✓ VERIFIED | 第一手：`grep -h '^version:' packages/*/pubspec.yaml \| grep -c 0.1.10` == 3；libs CHANGELOG 顶节 `## 0.1.10`（Bundle pin target updated...0.1.9 节形状）；README:8；live CONSISTENCY rc=0 |
| 7 | 36-01 T3：SI 出货面采样完成（判定门采集前定死；FAIL→停下汇报→等用户裁定） | ✓ VERIFIED | 在档活记录：36-SI-SAMPLE.md `SI-SAMPLE: FAIL`（240.3 vs 238.42 MiB，+1.88 MiB / 0.79%，7/120；单次采集零重跑）+ 采样树 f2bcd6d + Flutter 3.50.0 sha 对官方清单核对 + §3 停下汇报 + 用户裁定 2026-12-18「方案 a」逐字（Gate 处置节）。真值 = 流程按冻结门执行（FAIL 路径触发停下汇报并获裁定），非 PASS 读数——SI 读数本身走 override（见 frontmatter） |
| 8 | 36-02 T1：候选 HEAD 推送 + 干跑面成立（六目标腿 + publish 正确 skipped） | ✓ VERIFIED | 在档：§0 push 6933e0d..51963ff（push 零 CI 触发面实证）；§1 干跑 50329059017 publish=skipped（双机制：ref 非 tag if 门 + needs 红腿）+ 零 Release 泄漏。六目标腿终态第一手：tag run 50407706610 六构建腿全 success（含曾被 RED 的 linux-arm64 与 intel 腿）——RED→加固 c5a4422→重验 50358914686 六目标全绿首次→tag run 再证，链式收敛在档 |
| 9 | 36-02 T2：flutter-plugin.yml hosted 全腿绿 | ✓ VERIFIED | 在档（单次派收据，零重跑）：50329068648 3/3 腿 success（INT-1 d3d11 + INT-2 opengl + ANGLE 审计）——35-04:112 hosted 移交行闭合。只读引用，本验证不重派 |
| 10 | 36-02 T3：native 面证据闭合 | ✓ VERIFIED | 在档：50307077566=failure 不可引用（禁令履行）→ 裁定 f else 分支恰一次重派 50329076685 → 加固后重验 50358906072 SUCCESS（全部 gating job 绿 + integration×3，含 linux-arm64 T0 修复）。终态第一手旁证：tag run linux-arm64 腿 success（T0 修复面在同树 hosted 再证）。零重跑，只读引用 |
| 11 | 36-02 T4：本地门禁复验全绿（golden 两门 + PATCH-DRIFT + 五期 VERIFICATION + 两树） | ✓ VERIFIED | 在档（36-GATE.md §2）：GOLDEN-REVERIFY ALL rc=0 + GOLDEN-SHA256 15/15 OK + PATCH-DRIFT OK patches=7 + FIVE-VERIFICATION 5/5 green（31..35 status: passed）+ TWO-TREE product-face diff empty。当日重跑部分本验证第一手复验：CONSISTENCY + VERSION-EQUALITY(3) + PINS OK 全 rc=0（今日 2026-12-19）；golden/PATCH-DRIFT 系 run-only 门，按「零重跑大套件」纪律只读引用 |
| 12 | 36-02 T5：发布门判定落档（红即停形态完整） | ✓ VERIFIED | 第一手（文件在树）：36-GATE.md §4 十项逐项判定 + `GATE: RED` + §5.1 SI RED-user-override 逐字 + §5.2 停下汇报（门名+判定+未重跑声明+未执行步清单+候选处置呈报）+ §6 重验双 SUCCESS 收尾 |
| 13 | 36-03 T1：checkpoint 逐字入档，go 才继续 | ✓ VERIFIED | 第一手（文件在树）：36-GATE.md「Checkpoint answer (36-03 Task 1, 2026-12-19)」节 = 逐字「go，继续推进任务」+ 呈报面（GATE 证据 + SI 确认 + 三残差 + 回退面）在档 |
| 14 | 36-03 T2：链 A tag → Release（7 jobs + stable+Latest+8 资产+digest 7/7） | ✓ VERIFIED | 第一手 live：`git cat-file -t v0.1.10` == tag（annotated，tagger 2026-12-18T23:08:25Z，指向候选 HEAD 4cae09e）；tag run 50407706610 7/7 success（live gh run view）；Release 四件（isPrerelease=false / Latest 端点命中 / 资产 8 枚清单逐名核对 / SHA256SUMS↔digest 7/7 bit-for-bit 现场下载比对）；body `Stable release.` 零预发布宣告 |
| 15 | 36-03 T3：链 B pin → pub（工具重写 + SC-3 随 pin + pin 先推送 + 12 项门前 + pub ×3 依赖顺序 + live 3×0.1.10） | ✓ VERIFIED | 第一手：bundles.dart `bundleTag = 'v0.1.10'` + 六目标 sha256 数据块与 live SHA256SUMS **bit-for-bit 相等**（六值逐一对上）；c34cdfe diff 形状 = 生成数据块整块替换 + prose 注释（:11-16/:25-26 面）+ SECURITY.md 单行——零手改生成数据；`PINS OK` rc=0（live）；pin 提交 c34cdfe @00:10:20Z 是 HEAD 祖先且先于 pub 时间戳；12 项门前清单在档全绿（含反向核对 3×0.1.9）；live pub.dev 3 × latest=0.1.10，published 00:12:08 → 00:12:16 → 00:12:27 = mpv_kit→libs→video 依赖顺序 |

**Score:** 15/15 truths verified（1 项 SI 门读数走 PASSED (override) 计入——见 overrides；0 present-behavior-unverified）

### 第一手活证据汇总（本验证实跑输出，2026-12-19）

| # | 命令（第一手） | 输出（摘要） | 判定 |
|---|----------------|--------------|------|
| 1 | `gh release view v0.1.10 --json ...` | isPrerelease=false, isDraft=false, publishedAt=2026-12-19T00:03:33Z, assetCount=8（6 bundle + SHA256SUMS + sources-v0.1.10.tar.gz） | PASS |
| 2 | `gh api repos/TATboy210/mpv_kit/releases/latest --jq .tag_name` | `v0.1.10` | PASS |
| 3 | `curl -fsSL https://pub.dev/api/packages/<pkg>` ×3 | mpv_kit 0.1.10 @00:12:08Z；mpv_kit_libs 0.1.10 @00:12:16Z；mpv_kit_video 0.1.10 @00:12:27Z（依赖顺序） | PASS |
| 4 | `git cat-file -t v0.1.10` / `-p v0.1.10` | `tag`（annotated）→ 4cae09e（候选 HEAD = checkpoint go 提交） | PASS |
| 5 | SHA256SUMS 下载 + API digest 逐行对照 | 7/7 bit-for-bit（六 bundle + sources） | PASS |
| 6 | `gh run view 50407706610`（只读） | conclusion=success, headSha=4cae09e, jobs 7/7 success（含 publish） | PASS |
| 7 | `dart run tools/pin_bundles.dart --check` | `PINS OK tag=v0.1.10 targets=6` rc=0 | PASS |
| 8 | `dart run tools/check_consistency.dart` | `CONSISTENCY: all invariants hold` rc=0 | PASS |
| 9 | `grep -h '^version:' packages/*/pubspec.yaml \| grep -c 0.1.10` | 3 | PASS |
| 10 | `gh release list --limit 5` | v0.1.10 Latest；无杂散 Release；v0.1.6-pre 为历史 Pre-release | PASS |
| 11 | bundles.dart 六目标 sha256 vs live SHA256SUMS | 逐值 bit-for-bit 相等 | PASS |
| 12 | release body 抓取 | 含 `Stable release.`；零预发布宣告 | PASS |

### Deferred Items

无——Phase 36 为里程碑收尾阶段，v0.1.10 之后无后续阶段承接面。（已知态残留见 Honest Boundaries 节，均为在档裁定面，非 deferred 项。）

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `.github/workflows/release.yml` | publish 面 `--latest` + `Stable release.` notes（REL-03） | ✓ VERIFIED | :441/:442（verify.artifacts 3/3 全过；漂移如实记录） |
| `.planning/phases/36-rel/36-SI-SAMPLE.md` | SI 采样记录 + 判定收据串 | ✓ VERIFIED | `SI-SAMPLE: FAIL` + 「方案 a」Gate 处置节在档 |
| `packages/mpv_kit_libs/CHANGELOG.md` | 新建 `## 0.1.10` 顶节 | ✓ VERIFIED | 顶节第一手读得 |
| `.planning/phases/36-rel/36-GATE.md` | 发布门证据链 + Verdict + §3/§4 链收据 | ✓ VERIFIED | §4 `GATE: RED` + §6 重验双绿 + Checkpoint go 逐字 + §3/§4 收据各恰一（:173 / :183 背书收据行恰一各一；同名节标题各一为索引面，非收据行） |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | `bundleTag = 'v0.1.10'` + 六目标 pin（工具重写） | ✓ VERIFIED | :17 + 数据块 == live SHA256SUMS bit-for-bit |

### Key Link Verification

机械门（verify.key-links）9 链全数 not-verified——detail 全部为 parser 形状性不适用（`from:` 含行号/描述后缀，非 bare 相对路径；1 例为语义链机械不可见），非 wiring 缺失。逐链人工回验（第一手/在档证据）：

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| release.yml :441-442 | ROADMAP SC1 | stable+Latest 零手工转正 | ✓ WIRED | 第一手 live：isPrerelease=false + releases/latest=v0.1.10——语义已在真实发布面兑现 |
| 36-SI-SAMPLE.md 判定节 | 36-02 T3 SI item | `SI-SAMPLE:` 收据串 | ✓ WIRED | 第一手：FAIL 收据串 + GATE 门禁项 ⑨ 判定引用该串（:113） |
| libs CHANGELOG 新节 | tools/pin_bundles.dart | 0.1.9 节形状 + pin 语义 | ✓ WIRED | 第一手：新节在树；pin 经工具执行（c34cdfe 工具形状 diff） |
| 36-GATE.md Verdict | 36-03 T1 checkpoint | GATE 判定 = 呈报输入 | ✓ WIRED | 第一手：§4/§6 在档 + Checkpoint answer go 逐字入档 |
| 36-SI-SAMPLE 收据串 | 36-GATE 门禁项 ⑨ | FAIL→RED-user-override | ✓ WIRED | 第一手：§5.1 逐字引用 + §4 判定行 |
| golden 两门（run-only） | golden-freeze-29.sha256 | 15 行全 OK + ALL rc=0 | ✓ WIRED | 在档 §2（run-only 门零重跑纪律，只读引用） |
| tools/pin_bundles.dart | Release v0.1.10 SHA256SUMS | pin 数据源 = 已发布 SHA256SUMS | ✓ WIRED | 第一手：bundles.dart 六 sha256 == live SHA256SUMS 逐值；顺序结构性成立（Release 00:03:33Z < pin 00:10:20Z） |
| bundles.dart | SECURITY.md :40 SC-3 | SC-3 随 pin 更新 | ✓ WIRED | 第一手：SC-3 行 v0.1.10 + PINS OK tag=v0.1.10 targets=6（live 复跑）+ v0.1.8 字面双零 |
| pub.dev 三包 0.1.10 | bundles.dart pin 提交 | pin 推送先于 pub | ✓ WIRED | 第一手：c34cdfe @00:10:20Z 祖先 + < pub 00:12:08Z |

**机械门 0/9（parser 形状性，如实记录）→ 人工回验 9/9 WIRED。**

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| bundles.dart | bundleTag/bundleSha256 | live Release SHA256SUMS（下载对照） | 是——七行 bit-for-bit | ✓ FLOWING |
| pub.dev 三包 latest | version/published | live pub.dev API | 是——3×0.1.10 时间戳 | ✓ FLOWING |
| Releases 页 Latest | tag_name | live releases/latest 端点 | 是——v0.1.10 | ✓ FLOWING |
| SECURITY.md SC-3 Actual | PINS OK 输出 | live pin_bundles --check 复跑 | 是——`PINS OK tag=v0.1.10 targets=6` | ✓ FLOWING |

无 STATIC / DISCONNECTED / HOLLOW_PROP 面。

### Behavioral Spot-Checks

发布链的运行时行为已由真实生产执行兑现（tag run 7/7、publish=success 首跑、RED→停真实事件）——上表 #1-#12 即行为性 spot-check（全部 ≤10s 只读或轻门）。零重跑大套件（golden/native/门禁 sweep 今日在案，只读引用）。

### Probe Execution

无声明 probe（`find scripts -path '*/tests/probe-*.sh'` 零命中；PLAN/SUMMARY 无 probe 声明）——SKIPPED（无 probe 面）。

### 门禁分层说明（Nyquist 面，如实记录）

P36 无独立 Nyquist 派发（无 36-NYQUIST 工件；35 期 ca19528 期独立派发形态在本期不适用）。验证分层 = 发布链活证据本体：36-02 §1-§4 收据串（三面 dispatch + 本地门禁 + verdict）即门禁证据，36-03 §3/§4（tag run + Release + pin + pub）即链证据——不虚构独立门禁工件。

### Decision Coverage

Skipped——`36-rel/` 无 CONTEXT.md（clean skip，非评估失败）。

### Test Quality Audit

- 本期零新增测试（36-VALIDATION Test Infrastructure 行明文）；需求无 linked 测试文件缺失面。
- 期窗内唯一测试文件变更 = c5a4422 `thumbnail_test.dart` T0 加固（dims 断言 + duration record-not-assert）——skip 标记扫描零 disabled test（:1083 为「skip-by-verdict 行为本身被测」的正向测试，非跳测）；加固面在终态 hosted 双证（§6 重验 + tag run linux-arm64 腿 success 第一手）。
- bundle_test 27/27 在链记录（36-03 §4 12 项门前清单 ⑥）；本验证零重跑（纪律）。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| REL-03 | 36-01 | publish job 去无条件 `--prerelease`；stable + Latest 零手工转正 | ✓ SATISFIED | #1/#5/#14——:441-442 + live isPrerelease=false + Latest 端点；publish=success 首跑即 REL-03 发布面验证兑现 |
| REL-04 | 36-02, 36-03 | 逐步门控发布链全绿 → tag → Release → pin → pub；失败即停绝不推红 | ✓ SATISFIED | #2/#3/#8-#15——十项门禁落档 + 真实 RED→停事件 + 四步时间戳单调 + 7/7 + digest 7/7 + PINS OK + 3×0.1.10 |
| REL-05 | 36-01, 36-03 | SC-3 随 pin 更新；三包版本 + CHANGELOG 0.1.10 | ✓ SATISFIED | #4/#6/#15——SC-3 v0.1.10 + PINS OK；v0.1.8 字面双零；三包互等 + 三 CHANGELOG 顶节 + 一致性门 rc=0 |

REQUIREMENTS.md 映射表（:238-240）三行 Pending 状态为账面回填面（phase complete 提交 387aa0b 时点 REL 账未翻——账面状态行属编排方维护面，本验证如实注记，不计缺口）。

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| （全部期改产品文件：release.yml / 3 pubspec / 3 CHANGELOG / README / bundles.dart / SECURITY.md） | — | TBD/FIXME/XXX/TODO/HACK/PLACEHOLDER/placeholder/coming soon/not yet implemented 扫描 | — | **零命中**（grep rc=1） |

无 debt-marker、无 stub、无空实现。`.planning/tmp/36-rel/` 采样 scratch 在 gitignore 内未入库（纪律履行——git status 无泄漏）。

### Honest Boundaries（如实记录面，非缺口）

1. **SI 出货面 FAIL（+1.88 MiB）**：裁定接受已知态（「方案 a」RED-user-override 在档 36-SI-SAMPLE.md / 36-GATE.md §5.1）——记录为 user-ruled accepted face，非 GREEN；仓内面 −4.7 MiB 与回放机器面 −1.9 MiB 零回归记录并行在档。
2. **intel record-only 腿**：加固前 record-only 红（brew Tier 3 runner image 面，WINDOWS row 22 族）如实两 run 在档；加固 c5a4422 隔离采样步后，终态 tag run intel 腿 success（第一手 live）——c5a4422 提交注记「PROVISIONAL, confirmable」为裁定形态注记，其加固行为已被终态六目标全绿 + tag run hosted 双证，无 pending 用户动作。
3. **runner image 20261129.29 环境族**（apt 403 / T0 lavfi 0.0 / arm64 扩展 / brew link）：外部归因数据点（WINDOWS 行 21/23/24 在档）——加固后 T0 修复在 hosted 双 run 兑现，非产品缺陷归因。
4. **release.yml 行号漂移**：36-01 收口时 :433/:434（wc==434）→ 现时 :441/:442（wc==442）——源 = 授权加固提交 c5a4422 的 intel 隔离编辑（+8 行中段），REL-03 双位点内容零变更；SC1 :425 同为历史锚（36-01 真值明文预见了漂移记录义务）。
5. **SC-1/2/5 日期戳陈旧**：裁定 h 明文不动（SC4 逐字只要求 SC-3 随 pin）；陈旧注记在 36-GATE.md Checkpoint 节残差呈报在档。
6. **annotated tag 时区**：tagger `1797635305 +0800` = UTC 2026-12-18T23:08:25Z（本机 +0800 显示为 12-19 07:08）——与链时间戳单调性核对时已按 UTC 统一。
7. **REQUIREMENTS.md 映射表三行 Pending**：账面状态行未随 phase complete 翻转（编排方维护面）——注记如上，不构成本期缺口。

### Human Verification Required

N/A — 基础设施/发布阶段，无用户交互面。全部验收面机器可复核且已第一手复核（live API / live run / live 门禁复跑 / 现场下载比对）；无 ⚠️ PRESENT_BEHAVIOR_UNVERIFIED 真值——所有行为依赖面（stable+Latest 兑现、失败即停、链顺序、pin 完整性）均由真实生产执行直接兑现并留有 live 可复核记录。

### Gaps Summary

零缺口。15/15 真值 VERIFIED（其一 SI 读数按用户裁定以 PASSED (override) 计入，流程真值本身 VERIFIED）；工件 6/6（verify.artifacts 全过）；关键链 9/9（人工回验 WIRED，机械门 parser 形状性失败如实记录）；数据流 4/4 FLOWING；反模式零命中；需求 REL-03/04/05 全 SATISFIED。Phase 36 目标（REL-03/04/05 + SC1-4）在活证据面成立：v0.1.10 已以 stable + Latest 到达 GitHub Releases 与 pub.dev 三包，转正零手工操作，链全程逐步门控、失败即停纪律经真实 RED 事件验证。

---

_Verified: 2026-12-19T00:26:35Z_
_Verifier: Claude (gsd-verifier)_
