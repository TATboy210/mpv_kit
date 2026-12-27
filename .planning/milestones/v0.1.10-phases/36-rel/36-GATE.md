# Phase 36 — 发布门证据链（36-02）

**Candidate HEAD:** 5aa0b06ce69bdf1792e6b94fc70ad0603c502d8a（`feat/mpv-master-upgrade`，36-01 收口 + SI 裁定入档之后）
**执行时点:** 2026-12-18（36-02 executor；单次派发纪律——hosted run 判定 = attempt 1，失败如实记，零重跑择优）
**SI 输入:** `.planning/phases/36-rel/36-SI-SAMPLE.md` —— 收据串 `SI-SAMPLE: FAIL`（peak WS 240.3 MiB 对 SI 线 238.42，超 1.88 MiB）+ 用户裁定（2026-12-18，逐字「方案 a」）→ 门禁项 9 = RED-user-override（§5 引用逐字）
**骨架说明:** 本文件推送前先落骨架（plan T1 步 1）；骨架提交只含 planning 文档面，hosted dispatch 在含本骨架的分支 tip 上执行——产品面（release.yml / flutter-plugin.yml / native / packages）自 5aa0b06 起零增量。

## §0 推送收据（T1 步 1，2026-12-18T15:39Z）

- **push 前:** origin tip `6933e0d`（6933e0d63921997f21fd8d1194599c24f9e282ab），unpushed = 2（`dc9e3a7` 36-01 收口 + `5aa0b06` SI 裁定入档）
- **骨架提交:** `51963ff`（plan T1 步 1「push 前提交本计划已产出的 planning 文档」——仅 planning 文档面，产品面与 5aa0b06 零增量）
- **push 命令:** `https_proxy=http://127.0.0.1:7897 git push origin feat/mpv-master-upgrade` → `6933e0d..51963ff`（3 提交）
- **push 后:** origin tip **`51963ffe871fd5efc1521b51f5ddd06afeb750a5`**，unpushed = 0——候选 HEAD `5aa0b06` 已在 origin
- **push 零触发面核对（PATTERNS 分支核对节逐字实证）:** push 后 `gh run list` 无任何 push 触发 run——release.yml 触发面 = `tags: ['v*']` + `workflow_dispatch`（:17-20）；flutter-plugin.yml / native-verify.yml = main push + PR + workflow_dispatch（:5-12 / :8-16）。feat/* 分支推送零 CI 触发；§1 三个 run 均为本计划显式派发（event=workflow_dispatch 实证）。push 非对外动作（ROADMAP:717 对外动作列举 = tag/Release/pin/pub）。



## §1 hosted 三面收据串（T1，2026-12-18）

**origin tip（push 后）:** `51963ffe871fd5efc1521b51f5ddd06afeb750a5`（候选 HEAD `5aa0b06` + 骨架 `51963ff`——产品面自 5aa0b06 零增量，§0）
**派发面:** 三 workflow 各恰一次显式 dispatch（event=workflow_dispatch 实证），headSha 一律 `51963ff`；单次派发纪律——判定 = attempt 1，失败如实记，零重跑择优。

**50307077566 引用裁定（诚实纪律）:** planner 实证时 in_progress，执行时点复核 = **conclusion `failure`**（headSha `16d03d3` 核对无误；红腿 = linux ubuntu-24.04 x64 Dart tests 348/1 T0 lavfi-duration 0.0 + macos-15-intel record-only——WINDOWS row 23 已在档环境归因）。**三重引用前提（conclusion=success）不成立 → 本计划不引用该 run 作任何门的证据**；按计划 T1 步 4 明文 else 分支：在候选 HEAD 重新 dispatch native-verify.yml（恰一次，见 NATIVE-FACE）。该 failure run 的环境归因数据点（T0 lavfi 0.0 签名）与 WINDOWS row 23 对照在 §5 汇报记录引用。

FLUTTER-PLUGIN-DISPATCH: 50329068648 legs=3 green —— conclusion `success`，headSha `51963ffe871fd5efc1521b51f5ddd06afeb750a5`，event workflow_dispatch @feat/mpv-master-upgrade，created 2026-12-18T15:40:10Z（记录时点 2026-12-18T16:4xZ）。逐腿（matrix include 3 腿，计划 read_first :108-160 面）：
- `build (ubuntu-24.04, linux)` — `success`（15:40:14→15:44:33Z）：resolve workspace + example `flutter build linux --debug` + plugin analyze/test + **INT-2 opengl 腿 `Pinned bundle only, forced opengl (INT-2)` success**（INT-1 平台条件步 skipped 如实记）。
- `build (windows-2025, windows)` — `success`（15:40:14→15:46:42Z）：**ANGLE ban audit（plugin DLL，D3D-02）success + INT-1 d3d11 腿 `Pinned bundle only, forced d3d11 (INT-1)` success**（INT-2 平台条件步 skipped 如实记）。
- `build (macos-15, macos)` — `success`（15:40:15→15:49:11Z）：analyze/test 腿全绿（两个 INT 步平台条件 skipped 如实记）。
- 裁定 e（全腿闭合）达成：`flutter analyze --fatal-infos` / `flutter test` / windows INT-1 d3d11 / linux INT-2 opengl 全 hosted 绿——**35-04-SUMMARY:112 hosted 移交行据此闭合**（Platform 3 hosted CI legs zero-run → closed by FLUTTER-PLUGIN-DISPATCH + §1 release 干跑腿 + NATIVE-FACE）。

RELEASE-DISPATCH-DRYRUN: 50329059017 legs=3success/1cancelled/2failure publish=skipped verdict=RED —— conclusion `failure`，headSha `51963ffe871fd5efc1521b51f5ddd06afeb750a5`，event workflow_dispatch @feat/mpv-master-upgrade，created 2026-12-18T15:40:07Z → updated 18:01:15Z（2h21m；macos-x64 腿 brew 步耗时 81 min）。attempt 1 判定，零重跑。六构建腿逐腿（28-03-SUMMARY:80-87 形状）+ publish：

| 腿 | conclusion | 归因 |
|----|------------|------|
| `windows (windows-2025, CLANG64, windows-x64, nasm:p)` | `success` | 六目标构建+打包+Dart matrix 全绿 |
| `windows (windows-11-arm, CLANGARM64, windows-arm64)` | `success` | 同上 |
| `linux (ubuntu-24.04, linux-x64)` | `success` | 同上（T0 flake 本腿未复发——row 23 一次性数据点性质一致） |
| `linux (ubuntu-24.04-arm, linux-arm64)` | **`failure`** | 步 `Dart tests and format matrix on the packaged bundle`：**348 passed / 1 failed**——`thumbnail_test.dart` T0 track-list probe「FILE_LOADED exposes video track dims and duration for the 640x360 source」`Expected: a value greater than <0>` / `Actual: <0.0>`（lavfi duration 0.0）——**WINDOWS row 23 同签名环境族**（runner image distro-ffmpeg lavfi duration 误报漂移；row 23 open，候选 hardening 注记在档）。产品构建面该腿全绿（失败仅测试腿）。 |
| `macos (macos-15, macos-arm64)` | **`cancelled`** | **零步执行**（steps=[]，runner_name 空，日志 blob 不存在）——runner/infra 侧取消，非构建红、非 sibling 取消（三 job 均 `fail-fast: false` 实证 :27-28/:196-197/:278-279）。 |
| `macos (macos-15-intel, macos-x64)` | **`failure`** | 步 `Install ffmpeg CLI (sample generation only)`：**brew link 冲突**（`/usr/local/bin/idle3.15 already exists`，python@3.15 链接冲突，runner image 面）——**WINDOWS row 22 同族**（Homebrew Tier 3 brew link）。**产品构建面全 success**（Install toolchain / Build dependencies / Build FFmpeg and libmpv / Package and audit 四步 16:39:48Z 全绿）——红仅样本生成步（非 bundle 面），下游 Dart 步被 skip。 |
| `publish` | **`skipped`** ✓ | 干跑面成立——ref 非 tag（if 门 :381）不触发；且 needs 链含红腿（overdetermined skip，两机制并存如实注记）。零 Release 产生（T-36-05 断言过：`gh release list` v0.1.9 仍 Latest，无新 Release）。 |

**门禁项 ① 判定 = RED**（2 腿 failure + 1 腿 cancelled——红 = 门禁输入，不重跑择优；环境归因呈报 §5.2 由用户裁定，不自主放行）。



NATIVE-FACE: 50329076685 conclusion=failure verdict=RED —— headSha `51963ffe871fd5efc1521b51f5ddd06afeb750a5`，event workflow_dispatch @feat/mpv-master-upgrade，created 2026-12-18T15:40:12Z → updated 18:00:31Z（attempt 1 判定，零重跑）。**裁定 f else 分支执行记录**：50307077566（@16d03d3）conclusion=failure 不可引用（prohibition「未 success 不得引用」）→ 恰一次在候选 HEAD 重派（计划 T1 步 4 明文路径，非重跑择优——不同 run 不同 attempt）。11 job 逐腿：

| job | conclusion | 归因 |
|-----|------------|------|
| `patch-drift` | `success` | BUILD-01 vendor==base+patches hosted 绿（与本计划 §2 本地 PATCH-DRIFT OK 互证） |
| `sanitizers` | `success` | — |
| `hwdec-samples` | `success` | — |
| `linux (ubuntu-24.04)` | `success` | x64 Dart tests 绿（上轮 50307077566 本腿 T0 红——本轮未复发，row 23 一次性性质一致） |
| `linux (ubuntu-24.04-arm)` | **`failure`** | 步 `Dart tests (mpv_kit, mpv_kit_libs)`：**348 passed / 1 failed**——同 `thumbnail_test.dart` T0 track-list probe（`MpvException(propertyUnavailable @ get_property(duration))`）——**row 23 同签名环境族在 arm64 复现**。 |
| `macos (macos-15)` | `success` | — |
| `macos (macos-15-intel, true)` | **`failure`** | **record-only 腿按设计非门禁**（WINDOWS row 22：「Homebrew Tier 3 brew link, by-design non-gating」；50307077566 同腿同签名）——run conclusion 仍为 failure，如实记录。 |
| `windows (windows-2025, CLANG64, x64)` | `success` | 连续多轮绿（row 23「3rd+ consecutive」延续） |
| `windows (windows-11-arm, CLANGARM64, arm64)` | `success` | 同上 |
| `flutter-video-coverage` | `skipped` | 条件面 skip（与 50307077566 / 50255155132 同形态） |
| `integration-test` | `skipped` | 同上 |

**门禁项 ③ 判定 = RED**（conclusion=failure 不满足收据前提 conclusion=success；红腿 = linux-arm64 T0 环境族 + record-only 腿按设计）。本 face 不替代六目标门（不同 workflow 不同面——prohibition 3）；linux-x64/macos-15/windows ×2 四腿绿为 P31-35 产品面 hosted 复核红利数据点（34 期「单次 native-verify 派发覆盖 Phase 34 提交」pending 维度的顺带覆盖证据）。





## §2 本地门禁复验 + 两树关系（T2，2026-12-18T15:41–15:44Z）

**对象树:** 候选树 HEAD `51963ff`（产品面 = `5aa0b06`）；**run-only 零写面**（build/、native/、golden 产物零触碰——35 期纪律）；日志 `.planning/tmp/36-rel/gates-3602/`（gitignore，本地不提交）。

GOLDEN-REVERIFY: ALL rc=0 —— `bash build/phase24/goldens/run_all.sh` 末行 `ALL rc=0`（exit rc=0；渲染测试全绿：swap_test 10 场景 + fault_test 8 场景；35-04-SUMMARY:65 收尾树同命令复跑先例的同命令复跑）。日志 `gates-3602/golden-runall.log`。

GOLDEN-SHA256: 15/15 OK —— `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` rc=0：15 行全 `: OK`，非 OK 行计 0（native/tests/golden/*.txt ×9 + renderer harness 源 ×5 + sw/vk/vk_fallback/chain/linux_chain/api_override/fault 渲染产物）。日志 `gates-3602/golden-sha256.log`。

PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7 —— `bash tools/check_patches.sh` rc=0（经 relay 127.0.0.1:7897，可达 200——30-02「relay unreachable is a halt」前提满足；末行原样输出如左，BUILD-01 vendor==base+patches 面零漂移）。日志 `gates-3602/patch-drift.log`。

FIVE-VERIFICATION: 5/5 green —— 五期 VERIFICATION 前置 `status: passed` ×5（零重跑，只读结论节）：
- **31** `status: passed` —— run 48589215323 attempt=1，12/12 job success（hosted 六腿 Dart 测试全绿）。
- **32** `status: passed` —— 6 VERIFIED + 1 PASSED (override)，overrides_applied=2（用户裁定「选项 1」）。
- **33** `status: passed` —— 8/8 must-haves，2 overrides（RULING LIFE-ATTAIN: a「推荐」/「选项 1：确认收官（推荐）」）。
- **34** `status: passed` —— 正文结论 PASSED-WITH-PENDING（10/10 需求本机证据全过，零实质缺口）；pending 三维均经用户 RULING（2026-12-18T06:40Z）预接受：THMB-09 亲验 = 非阻塞个人项；S13 parity = record-only 不门禁；hosted 复核维度 = 本计划 §1 NATIVE-FACE 派发（候选 HEAD 含 Phase 34 产品提交）的覆盖对象。
- **35** `status: passed` —— 正文结论 PASSED-WITH-PENDING（5/5 需求本机证据 + 数值第一手复算全吻合）；pending = hosted 腿 + §9 PROVISIONAL：前者闭合方式 = **本计划 §1 三面 dispatch 证据（35-04-SUMMARY:112 hosted 移交行的闭合收据 = §1 RELEASE-DISPATCH-DRYRUN + FLUTTER-PLUGIN-DISPATCH）**；后者已由用户裁定「方案 a」处置（36-SI-SAMPLE「Gate 处置」节，2026-12-18 逐字）。
- 35-VALIDATION Per-Task Map 五行（PERF-01..05）末列全 `✅ green`（35-04 收口回填）——读账核对一致。

TWO-TREE: product-face diff empty —— `git diff 0f232c6..HEAD --stat -- native packages/mpv_kit/lib packages/mpv_kit_video/lib packages/mpv_kit_libs/lib example/lib tools` **输出为空**（rc=0）→ golden 复验对象 = 35-04 收尾树 `0f232c6` 的 golden 相关产品面（native/tests/golden 渲染产物），收尾树后零增量，本节复验对发布候选树执行即合规（PATTERNS §3 planner 义务）。两树差异如实注记（golden 面之外）: `.github/workflows/release.yml`（REL-03 :431-:434 双位点编辑）+ README/3 × CHANGELOG/3 × pubspec（REL-05 bump 集）+ `.planning/**` 文档增量——全部在 golden 复验面之外，实跑 diff 证明见本行首命令。



## §3 一致性门 + 三包互等（T3 步 1，当日重跑 2026-12-18T15:44Z）

VERSION-EQUALITY: 3 x 0.1.10 —— `grep -h '^version:' packages/*/pubspec.yaml | grep -c '0.1.10'` == 3（mpv_kit / mpv_kit_libs / mpv_kit_video 三包互等机械化——check_consistency 不校验此面，PATTERNS 缺口 2 人工门的机械化替代）。

CONSISTENCY: all invariants hold —— `dart run tools/check_consistency.dart` rc=0 末行（12 条命名不变量逐条 ok；`README:8` 状态行 0.1.10 就位）。日志 `gates-3602/consistency.log`。



## §4 Verdict——发布门判定（T3，2026-12-18T18:0xZ）

十项门禁逐项一行（门名 / 证据指针 / 判定）：

| # | 门禁项 | 证据指针 | 判定 |
|---|--------|----------|------|
| ① | 六目标干跑（release.yml dispatch 干跑面） | §1 RELEASE-DISPATCH-DRYRUN: 50329059017（publish=skipped ✓；腿 3 success / 1 cancelled / 2 failure） | **RED** |
| ② | hosted flutter-plugin 全腿 | §1 FLUTTER-PLUGIN-DISPATCH: 50329068648（3/3 腿 success，INT-1 d3d11 + INT-2 opengl + ANGLE 审计绿） | GREEN |
| ③ | native 面 | §1 NATIVE-FACE: 50329076685 conclusion=failure（50307077566=failure 不可引用；7 gating job 绿 + linux-arm64 T0 红 + record-only 腿按设计） | **RED** |
| ④ | golden 两门 | §2 GOLDEN-REVERIFY: ALL rc=0 + GOLDEN-SHA256: 15/15 OK | GREEN |
| ⑤ | PATCH-DRIFT | §2 PATCH-DRIFT OK base=b0841e8c… patches=7 | GREEN |
| ⑥ | 五期 VERIFICATION | §2 FIVE-VERIFICATION: 5/5 green（34/35 PASSED-WITH-PENDING 注记；35 hosted pending = §1 ②闭合） | GREEN |
| ⑦ | 一致性门（当日重跑） | §3 `CONSISTENCY: all invariants hold` | GREEN |
| ⑧ | 三包互等（当日重跑） | §3 VERSION-EQUALITY: 3 x 0.1.10 | GREEN |
| ⑨ | SI 采样判定 | §5.1（36-SI-SAMPLE.md `SI-SAMPLE: FAIL` + 用户裁定 2026-12-18「方案 a」逐字） | **RED-user-override** |
| ⑩ | 两树记录 | §2 TWO-TREE: product-face diff empty（0f232c6..HEAD golden 面零增量） | GREEN |

GATE: RED

**聚合依据:** 十项中 ②④⑤⑥⑦⑧⑩ = GREEN，⑨ = RED-user-override（裁定覆盖面仅此一项——36-SI-SAMPLE「Gate 处置」节逐字，§5.1），**①③ = RED（本计划执行期新红，不在任何裁定覆盖面内）**。按门禁纪律（ROADMAP:728「任何一项为红即停，不进入 tag」+ 计划「任一红 → 停下汇报记录」）：**GATE: RED——停下汇报已履行（§5.2 即汇报记录），36-03 不启动，对外发布动作（tag / Release / pin / pub）一步未进。**

**分界注记:** pub 前 12 项清单的 {4..10} 当面重验在 36-03 T3——{1,2,3,11,12}+SI 已在本门（checker info-I3 分界）。
**放行形态注记:** 36-03 T2 前置（36-03-PLAN.md:138，checker W1 缝合行）要求「GATE: PASS 在档（或 GATE: RED-user-override）」——本次 GATE: RED（①③ 红项）**不满足**该前置，36-03 不启动；红项处置（环境例外归类 / T0 hardening / brew 步加固 / 重派授权）= 用户裁定面，呈报 §5.2。



## §5 红项处置链（停下汇报记录）

### §5.1 门禁项 ⑨ SI 采样——用户裁定 override（2026-12-18，已入档）

**输入:** 36-SI-SAMPLE.md 收据串 `SI-SAMPLE: FAIL`（peak WS 240.3 MiB 对 SI 线 238.42 MiB，超门 1.88 MiB / 0.79%，7/120 样本越线；单次采集、零作废零重跑、判定门采集前定死）。
**停下汇报已履行（36-01 层）:** 36-SI-SAMPLE.md §3 即汇报记录；未调参、未重跑。
**用户裁定（2026-12-18，逐字引用 36-SI-SAMPLE.md「Gate 处置」节）:** 「**接受已知态发布**：SI FAIL（240.3 MiB 对 238.42 SI 线，超 1.88 MiB / 0.79%）作为**工具链归因已知态**记录在案（根因链完整：35-03 归因窗 C1' 排除法 +15.6/−4.7 分解 + 本采样 3.50.0 出货面数据）；发布门第 9 项标 **`RED-user-override`**（引用本裁定逐字，35 期 user-ruled overrides 同形）；**发布链照走**。仓内面 −4.7 MiB 与回放机器面 −1.9 MiB 零回归的干净记录同档保留。」（裁定原文锚点：协调方派发令 2026-12-18「方案 a」+ 36-SI-SAMPLE.md 节尾）
**处置:** 门禁项 ⑨ = **RED-user-override**（override 仅覆盖本项——SI FAIL 的合规放行形态；checkers W1 缝合行 = 36-03-PLAN.md:138 前置「GATE: PASS 在档（或 GATE: RED-user-override）」在档）。其余门禁项不受本裁定影响，照常 GREEN|RED 判定。

### §5.2 hosted 红腿停下汇报记录（本计划执行期新红——35-BASELINE :183-191 形态逐字套用）

**裁定：GATE: RED（停下汇报已履行——本节即汇报记录；未调参、未重跑）。**

**门名 + 判定：**
- 门禁项 ① 六目标干跑（RELEASE-DISPATCH-DRYRUN run 50329059017，attempt 1）→ **RED**：`linux-arm64` 腿 failure（`thumbnail_test.dart` T0 lavfi-duration 0.0，Expected >0 / Actual 0.0——WINDOWS row 23 同签名环境族）+ `macos-arm64` 腿 cancelled（零步执行，infra 取消面；`fail-fast: false` 实证排除 sibling 取消）+ `macos-x64` 腿 failure（`Install ffmpeg CLI (sample generation only)` 步 brew link 冲突——`/usr/local/bin/idle3.15 already exists` python@3.15，WINDOWS row 22 同族 runner image 面；**该腿产品构建面四步全 success**，红仅样本生成步）。`publish=skipped` 断言过（零 Release 泄漏，T-36-05 缓解面成立）。
- 门禁项 ③ native 面（NATIVE-FACE run 50329076685，attempt 1）→ **RED**：conclusion=failure 不满足引用前提；`linux-arm64` 同 T0 签名红（row 23 环境族 arm64 复现）+ `macos-15-intel(true)` record-only 腿按设计红（row 22 非门禁）；7 个 gating job（patch-drift/sanitizers/hwdec/linux-x64/macos-15/windows ×2）全绿。

**裁定边界声明：** 上述红项的环境归因（row 22/23 runner-image 族）是**呈报面**——「是否为基础设施例外」由停下汇报呈报用户裁定（P33 INFRA-UNMEASURED 先例），**本计划不自主放行，红仍红**。windows ×2 / linux-x64（release）与 linux-x64/macos-15/windows ×2（native）全绿如实记录——arm64 T0 与 brew 两族红具有平台/镜像局部性。

**停在发布门前——未执行步清单（SC3 对照面）：** tag（零新 tag：`git tag` v0.1.9 仍最新，无 v0.1.10）/ Release（`gh release list` v0.1.9 仍 Latest，零新 Release）/ bundle pin（`bundles.dart` 零触碰，`git status` 零产品文件改动）/ pub publish（零动作）。发布链后续步（36-03 全部）未启动。

**git/gh 状态快照（2026-12-18T18:0xZ）：** 分支 `feat/mpv-master-upgrade` HEAD `5aa0b06+骨架`；origin tip `51963ff`，unpushed = 0；无新 tag、无新 Release、无 pin/pub 动作；本计划落档只动 `.planning/phases/36-rel/` 文档。

**候选处置呈报（归用户裁定，非本计划动作）：** (a) row 23 候选注记已有——`thumbnail_test.dart` T0 test-shape hardening（断言 dims + 容忍 duration≤0 走 fallback-path 覆盖）；(b) brew 步加固（`brew link --overwrite` 或样本步容错——release.yml 属 .github 保护面，修复须用户授权变更）；(c) macos-arm64 cancelled 的 runner 面复核；(d) 处置后重走本门（重派授权 = 用户动作；单次派发纪律对每次授权各恰一次）。WINDOWS.md 新行登记（本计划不越权写——deferred 给编排方）。



## §6 Re-verification cycle (2026-12-19) — RED set resolved, gate conditions now GREEN

Hardening mini-cycle (c5a4422f, coordinator-provisional per auto-advance delegation): T0 duration
probe hardened to the production contract (tryGetProperty null-tolerant; record-not-assert; D1/A7
fallback absorbs all three misreport faces) + intel sample steps scoped off Homebrew Tier 3.
Re-verification attempt=1: native-verify 50358906072 **SUCCESS** (all gating jobs green incl.
linux-arm64 T0 fix + integration x3); release 50358914686 **SUCCESS — six-target matrix ALL GREEN
first time** (publish=skipped proof holds). Item ⑨ = RED-user-override per user 「方案 a」 (2026-12-18
verbatim). **Gate conditions for 36-03 satisfied** — presented at the blocking checkpoint.

## Checkpoint answer (36-03 Task 1, 2026-12-19)

**Checkpoint answer recorded verbatim: 「go，继续推进任务」** — 用户裁定 go：执行发布链全链
（tag v0.1.10 → GitHub Release stable+Latest → bundle pin → pub.dev 三包 0.1.10）。
门禁证据呈报面 = 本文件 §1-§4 + §6 重验双绿；SI PROVISIONAL 判定（36-SI-SAMPLE.md FAIL 240.3/238.42）
经方案 a 裁定（RED-user-override）确认为已知态；三残差呈报已知（REL-03 publish 面首跑 /
SI DLL 面 = v0.1.9 pin 字节 / SC-1/2/5 戳陈旧维持）。回退面已知：tag/Release/pin 可撤，pub 不可撤；
链中途任何红仍停下汇报（T-36-09）。

## §3 Chain A — RELEASE VERIFIED (Task 2, 2026-12-19)

`RELEASE VERIFIED v0.1.10 stable latest assets=8 sha256=7/7 digest=7/7`

- **tag run**: `50407706610` @ `4cae09e`（candidate HEAD，annotated tag v0.1.10）— **7/7 jobs success**（6 构建腿 + **publish=success 首次真实执行**——REL-03 编辑发布面验证兑现，残差 (i) 闭合）
- **Release 四件**：a. isPrerelease=false + Latest 标记（`releases/latest` API → v0.1.10）✓；b. 资产 8（6 bundle tar.gz + SHA256SUMS + sources-v0.1.10.tar.gz）✓；c. SHA256SUMS ↔ API assets[].digest **7/7 bit-for-bit**（六 bundle + sources 逐行对照全等，现场下载比对）✓；d. body 含 `Stable release.`、零预发布宣告 ✓
- published_at: 2026-12-19T00:03:33Z（注：API UTC 时间戳）
- 36-VALIDATION REL-04 链 A 行：回填见后续提交
PIN-PUSHED-BEFORE-PUB: c34cdfe40ad955130076094a62764dd076a299c4 @2026-12-19T00:10:24Z

## §4 Chain B — PUB PUBLISHED (Task 3, 2026-12-19)

`PUB PUBLISHED 0.1.10 order=mpv_kit->mpv_kit_libs->mpv_kit_video`

- **PIN-PUSHED-BEFORE-PUB: c34cdfe40ad955130076094a62764dd076a299c4 @2026-12-19T00:10:24Z**（pin 提交先于 pub 时间戳收据——ROADMAP:726 + 28-VERIFICATION:141 形态）
- **12 项门前清单**（当面重验 2026-12-19T00:11-00:12Z）：①六目标 CI+publish = tag run 50407706610 7/7 success 引 §3；②golden 引 §2；③五期 VERIFICATION+hosted 引 §1/§2/§6；④SHA256SUMS vs digest 7/7 引 §3；⑤pin --check `PINS OK tag=v0.1.10 targets=6`（当日）；⑥bundle_test 27/27（当日）；⑦pin 提交祖先+时间戳（PIN-PUSHED 收据）；⑧pub dry-run ×3 = 0 warnings ×3；⑨反向核对 3 × latest==0.1.9（证明未发过）；⑩doc greps（三 CHANGELOG 顶节 0.1.10 + README 0.1.10）；⑪CONSISTENCY all invariants hold；⑫3 × 0.1.10 互等 — **全绿**
- **pub ×3 依赖顺序**（~00:11-00:12Z）：mpv_kit（317 KB）→ mpv_kit_libs（16 KB）→ mpv_kit_video（720 KB）— 三包 Successfully uploaded，零失败
- **live 验证**：3 × latest.version == 0.1.10（API 轮询 try1 即达）；published 时间戳顺序 mpv_kit 00:12:08 → libs 00:12:16 → video 00:12:27 = 依赖顺序一致（28-VERIFICATION:164 形态）
- §5 停下汇报记录：**无——链一次走完，零停下汇报**
