---
phase: 24-lcyc
verified: 2026-12-01T15:20:00Z
status: passed
score: 11/11 must-haves accounted (9 verified + 2 user-accepted dispositions, 2026-12-01 — see "Gap Dispositions" section; verifier initial verdict gaps_found, dispositions recorded with user rationale)
covered_files:
  - ".planning/phases/24-lcyc/24-01-PLAN.md"
  - ".planning/phases/24-lcyc/24-01-SUMMARY.md"
  - ".planning/phases/24-lcyc/24-02-PLAN.md"
  - ".planning/phases/24-lcyc/24-02-SUMMARY.md"
  - ".planning/phases/24-lcyc/evidence/band-comparison.md"
  - ".planning/phases/24-lcyc/evidence/ci-runs.txt"
  - ".planning/phases/24-lcyc/evidence/expected-differences.md"
  - ".planning/phases/24-lcyc/evidence/golden-freeze-24.sha256"
  - ".planning/phases/24-lcyc/evidence/rtx-prep.txt"
  - ".planning/phases/24-lcyc/evidence/rtx-runs.txt"
  - ".planning/phases/24-lcyc/evidence/sc5-shader-cache.md"
  - ".planning/phases/24-lcyc/evidence/t0-golden-run.log"
  - ".planning/phases/24-lcyc/evidence/t0-local-gates.log"
  - ".planning/phases/24-lcyc/evidence/t2-preflight.log"
  - ".planning/phases/24-lcyc/evidence/t3-endurance.log"
  - ".planning/phases/24-lcyc/evidence/t3-soak.log"
  - ".planning/phases/24-lcyc/tools/rtx_run.sh"
  - ".planning/phases/24-lcyc/tools/vram_verdict.dart"
covered_digest: "v4:sha256:29c3ea2d65128ee2ec42aa0ccbf6a7bfdf824603ce855f4a4f92160300568ec4"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: none
  previous_score: none
  gaps_closed: []
  gaps_remaining: []
  regressions: []
gaps:
  - truth: "一轮 hosted CI 三 workflow 同 head sha 全绿：BACKEND-MATRIX-SUMMARY 三平台每格 ok + macOS first-run cell 消费 v0.1.6-pre (2.6)（W10 收口）"
    status: partial
    reason: "native-verify run 46435264798 的 integration-test (macos-15) job 两次被 hosted runner 基础设施取消（job 141971256224：runner_name 为空、steps=0、runner 从未 provision——非测试失败），run conclusion=failure（其余 12/13 job 全绿）。BACKEND-MATRIX-SUMMARY 仅 2/3 平台（windows cells=3 ok=3、linux cells=3 ok=3、macos 行缺席）；W10 first-run v0.1.6-pre 消费 cell 的原义证据不存在。改道补偿已记录：flutter-plugin macos-15 job 严格模式消费 pinned v0.1.6-pre macos-arm64 dylib（36 tests passed）+ macos-route head-green；六 verify 目标（含 macOS golden 套件）全绿。与 PROJECT.md 既有『macOS 仅 hosted VM』限制一致；未推迟到任何后续 phase（已检查 25–29）。"
    artifacts:
      - path: ".planning/phases/24-lcyc/evidence/ci-runs.txt"
        issue: "native-verify 行 conclusion=failure；BACKEND-MATRIX-SUMMARY platform=macos 行缺席（GAP 行如实记录，未粉饰）"
    missing:
      - "macOS integration-test cell 在 hosted-infra 恢复后的重跑（BACKEND-MATRIX-SUMMARY platform=macos 行 + W10 first-run 消费证据），或用户明示接受 12/13 + 补偿证据的处置决定"
  - truth: "三组 100 轮 resize/dispose soak 通过：rssVerdict=flat 且 VRAM verdict flat（预注册阈值 2296c9a 零调整）"
    status: partial
    reason: "RSS（预注册主判据）三路全 flat、机器门字段全绿；但 VRAM 判定 vulkan 路由预注册 32 MiB 规则判 growth（late = c10−c6 = +33.8 MiB，t3-soak.log:151），d3d11/software 两路 flat。曲线尾部非递增、c9→c10 单点 +58.7 摆动，不符合单调泄漏形态；plan fails_when 预先指定处理 = 如实记 W12 上报、不得重跑凑绿（恰一次纪律，重跑需用户批准 --attempt）。处置呈报用户。"
    artifacts:
      - path: ".planning/phases/24-lcyc/evidence/t3-soak.log"
        issue: "第 151 行 vram run=soak-vulkan verdict=growth exit=1（曲线 CSV rtx-soak-vulkan.vram.csv）；W12 已按 D-03 记录于 expected-differences.md"
    missing:
      - "用户处置：接受 W12 连同曲线证据（非泄漏形态）收口，或批准 --attempt 重验 soak-vulkan VRAM 路径"
deferred: []
behavior_unverified_items: []
coincidental_reliance_items: []
human_verification:
  - test: "GAP-H2 处置决定：hosted runner 基础设施恢复后重派 native-verify 的 macOS integration-test cell（BACKEND-MATRIX platform=macos 行 + W10 first-run v0.1.6-pre 消费证据），或明示接受 12/13 job 绿 + 既有补偿证据（flutter-plugin macos-15 严格消费 pinned macos-arm64 dylib 36 tests passed、macos-route head-green）为 LCYC-01 CI 面收口"
    expected: "二选一的明确决定被记录（重跑成功则 macOS 行补齐；接受则 GAP-H2 以补偿证据关闭）"
    why_human: " hosted-infra 恢复时间不可程序化预测；接受部分证据 vs 重跑是范围/风险决定（D-03 呈报责任在 VERIFICATION.md）"
  - test: "W12 处置决定：接受 soak-vulkan dedicated VRAM 单点 growth（late +33.8 MiB、尾部非递增、非单调泄漏形态）连同 W12 台账与 CSV 曲线收口，或批准 --attempt 重验该路径（恰一次纪律要求重跑必须用户批准）"
    expected: "二选一的明确决定被记录；若批准重验，新 run 走 never-overwrite 台账 attempt=2 行"
    why_human: "plan fails_when 禁止 executor 重跑凑绿；单点摆动 vs 真泄漏的分类（D-03）是用户层面的风险接受决定"
  - test: "重定基线/分类复核（D-03 终点呈报）：对 W1（soak 时长 46.9/62.7/37.0 s 对带 39.2/38.4/30.9 s，Flutter 3.50.1 vintage 候选）、W5（attempt-1 熄屏+锁屏 14 drops，attempt 2 条件收口 0 drops）、W7（avsyncPeakAbs +2.5/+0.6 µs，按 P17 方法记 worse、门禁本身全过）的分类与处置予以确认或推翻；头条门禁（4K 零丢帧、RSS flat、reason 字节重现、golden 冻结）全部重现带值，无重定基线必要"
    expected: "用户确认『不重定基线、偏离按既有 W 台账关闭』或指示定向重验"
    why_human: "重定基线决定按 D-03 明确保留给用户；verifier 只呈报 delta 与证据"
---

# Phase 24: LCYC 基线重验 Verification Report

**Phase Goal:** 在重基后的 bundle 上证明统一 RenderBackend 生命周期状态机行为不变：golden 冻结零改动、reason 语法字节级重现、既有门禁（4K 30 分钟零丢帧、resize/dispose soak、API 反射冻结、dispose 后 StateError 套件）在新基线全部重验——v0.1.3 时代等价结论不转移，这是整个降级的验收门。
**Verified:** 2026-12-01T15:20:00Z
**Status:** gaps_found
**Re-verification:** No — initial verification

## Goal Achievement

本阶段为证据型阶段（零产品提交——`git log 04392c9..HEAD` 为空、HEAD 即 04392c9，本 verifier 独立复跑复核）。头条结论：**SC1/SC2/SC3/SC4/SC5 的实质面全部在新基线（v0.1.6-pre，真 2.6 dylib，libmpv_sha256=387bda7e…）上成立且可由本 verifier 独立复现**——golden 冻结双零门（c51ab53^ diff 空 + 工作树净）、15/15 清单 OK、13 项 golden runner 本机重跑 ALL rc=0、3 条 RTX reason 逐字节相等（本 verifier 用 JSON 解析独立比对）、4K 1800 s 零丢帧 ×3、soak RSS flat ×3、四组 Dart 门禁全绿、SC5 双侧证据成文。两项 must-have 按字面未完整达成且已如实记录为 gap：macOS CI integration 腿（基础设施取消 ×2）与 soak-vulkan VRAM 单路 growth（W12）。两者均有 D-03 台账与补偿/曲线证据，处置呈报用户。

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | SC1：golden 冻结重基前后字节级一致，为 CI 变绿的重新生成数 = 0 | ✓ VERIFIED | 本 verifier 重跑：`sha256sum -c golden-freeze-24.sha256` 15/15 `: OK` exit 0；`git diff c51ab53^ --stat -- native/tests/` 空 + `git status --porcelain -- native/tests/` 空（双零门实测）；15 行清单 + 2 行头注释（supersession 链 + GAP-H1 例外如实注明 4/5） |
| 2 | SC2：ADR 0004 reason 字符串新基线字节级重现；强制矩阵六目标通过 | ✓ VERIFIED | 本 verifier 用 Python JSON 解析将 t2-preflight.log 三条 PROBE reason 与 rtx-prep.txt `expect_reason_*` 逐字节比对 = 3/3 True（grammar/链序/设备名全复现）；ci-runs.txt 六 verify 目标 GOLDEN ok（含 macOS golden 套件）；native-verify.yml:400 `MPV_KIT_EXPECT_LIBMPV_API: '2.6'` 实读确认 |
| 3 | SC3：RTX 真机 4K 30 分钟零丢帧每后端 + 100 轮 soak + 与 Phase 17 带逐项对比（delta 先记录后呈报） | ✓ VERIFIED | 本 verifier 解析 t3-endurance.log 全部 4 条 BENCH 行：3 条绿（d3d11 a2 / vulkan / hevc 均 frameDrops=0、decoderDrops=0、voDelayedMax=0、fps 30.0、deviceLost=false）+ attempt-1 环境失败行（14 drops，standby_during=506@04:11:58Z）如实留痕；hevc 179 圈 hwdecCurrentFinal=d3d11va；HWDEC-REQUIRE 正腿 ×2（zero-copy first-frame+end）+ 反腿 REQUIRE-HWDEC-NEGATIVE ok exit=1；soak ×3 `"rounds":100` 全门字段绿、rssVerdict flat ×3；band-comparison.md 逐指标引用 VER-04 + W1/W2/W3 vintage + D-03 不重定基线结论 |
| 4 | SC4：API 反射冻结 / dispose 后 StateError 套件 / 失败注入 / 1000-cycle soak 在真 2.6 dylib 全绿 | ✓ VERIFIED | t0-local-gates.log 4× `All tests passed`（+1 api_freeze、+170 ~2 全套件（2 skip = lifecycle tag 默认跳过属设计）、+9 注入、+1 隔离 soak）；本 verifier 现场重跑 `pinned_bundle_identity.sh windows-x64` → `PINNED-IDENTITY tag=v0.1.6-pre … manifest=ok libs=44 libmpv_sha256=387bda7e…` exit 0；mpv_test.dart post-dispose calls 数组实读 = 29 项 + IN-02 注释（W6 属实，测试文件零改动） |
| 5 | SC5：patch-0003 shader-cache attach 在 gpu 与 gpu-next 双 renderer 验证 | ✓ VERIFIED | sc5-shader-cache.md 双侧成文：gpu-next 行为侧（CI render_d3d11_smoke_cache OK，两跑一目录、cache_load_obj 命中 4）+ gpu 日志侧（render_d3d11_smoke_gpu OK + v0.1.6-pre release run 46348453507 gpu variant PASS + 0003 context 层代码论证）；ci-runs.txt 对应行佐证；W8 裁量记录在案（行为断言所有权归 Phase 26，属计划内交接非缺口） |
| 6 | 24-01 T1：钉死 v0.1.6-pre 六项身份门 + 13 项 renderer 测试从当前源码重建逐字节对撞冻结 fixture | ✓ VERIFIED | 本 verifier 现场重跑身份门（exit 0）与 `build/phase24/goldens/run_all.sh`：13× rc=0、末行 `ALL rc=0`、exit 0（W9 新建二进制规则下二进制仍在、保护面源码自 04392c9 零变化已实测）；t0-golden-run.log 13× BUILT + BUILD_DONE rc=0、0 行 rc=1 |
| 7 | 24-01 T5：同 sha CI 三 workflow 全绿：BACKEND-MATRIX-SUMMARY 三平台每格 ok + macOS first-run cell（W10） | ✗ FAILED (partial) | ci-runs.txt：3 workflow 同 sha（04392c9，动态相等）——flutter-plugin SUCCESS、macos-route SUCCESS、native-verify **failure**（macOS integration job 基础设施取消 ×2，runner_name 空/steps=0，非测试失败）；矩阵行仅 windows ok=3 + linux ok=3，**macos 行缺席**；W10 cell 证据不存在；补偿证据已记录（见 GAP-1）。plan fails_when（"BACKEND-MATRIX-SUMMARY 行 < 3"）字面触发，executor 按 GAP-H2 如实上报未粉饰 |
| 8 | 24-02 T1：T2 预检（gate pass / app 闭包身份 / 三条矩阵行 / 60 s smoke） | ✓ VERIFIED | t2-preflight.log：result=pass ×5（含 per-run gate）+ 2 条 mx-vulkan result=FAIL（Deskrawl GPU 争用，拒绝调度、无 run 启动——exit 3 契约实测成立）；PINNED-IDENTITY … app_copy=same libs=44；expect_match=yes ×3（本 verifier 独立字节比对）；smoke-60 exit=0 rendered=true 0 drops |
| 9 | 24-02 T2：三组 100 轮 soak 恰一次（rounds=100 / deviceLost=0 / renderErrors<10 / idleSoak=0 / apiMismatches=0 / rssVerdict=flat / VRAM flat） | ✗ FAILED (partial) | 机器门字段 3/3 全绿、RSS flat 3/3、恰一次无重复 id；**VRAM 2/3 flat**：vulkan late +33.8 MiB 触发预注册 32 MiB 规则判 growth（t3-soak.log:151，exit=1），按 plan 预先指定的处理如实记 W12、未重跑凑绿（见 GAP-2）。阈值文件 soak_memory.dart @ 2296c9a 零改动（git 实测） |
| 10 | 24-02 T5（D-03）：每一条相对 Phase 17 带的偏离先记录后呈报；本阶段内不宣布重定基线 | ✓ VERIFIED | expected-differences.md 14 条（W1–W12 + GAP-H1/H2），每条带旧带值/新值/证据行号/判定；band-comparison.md D-03 结论明示不重定基线；W4 观察（#15099 谱系未复现）、W3 明确"无差异"均在案；呈报责任按 D-03 落到本报告 human_verification |
| 11 | Backstops：golden/worktree 双零封闭（24-01）+ never-overwrite 台账可见性（24-02） | ✓ VERIFIED | 双零门本 verifier 重跑实测空；rtx-runs.txt 12 行含 attempt-1 exit=1 环境失败行如实可见、重跑仅经用户批准的 attempt=2、被拒调度（2× mx-vulkan FAIL gate）未产生台账行——T-24-06 契约实测成立 |

**Score:** 9/11 truths verified (0 present-but-behavior-unverified)

关键独立复验动作（verifier 亲跑，非 SUMMARY 转述）：`sha256sum -c`、git 双零门、保护面 `git diff 04392c9` 为空、golden runner 13 项重跑、身份门重跑、3 条 reason JSON 逐字节比对、BENCH/SOAK 行全量解析、mpv_test.dart 29 项实读、CI yml :400 实读、rtx-runs.txt 与 t2/t3 日志交叉时间戳核对（FAIL gate 03:36/03:37 无 run 行，首次 mx-vulkan run 于 pass gate 03:55 后——exit 3 门禁真实拦截）。

### Deferred Items

无。已检查 Phase 25–29 的 goal 与 success criteria：无任何后续 phase 认领 macOS integration cell 或 soak-vulkan VRAM 路径（Phase 26 认领的是 gpu-cache 行为断言所有权——W8 计划内交接，非本缺口）。

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `.planning/phases/24-lcyc/evidence/golden-freeze-24.sha256` | 15 行再冻结清单 + 2 行头注释 | ✓ VERIFIED | 15/15 OK（verifier 重跑）；头注释如实记载 supersession 链与 GAP-H1 例外 |
| `build/phase24/goldens/{build_all.bat,run_all.sh}` | expected-untracked 本地 runner | ✓ VERIFIED | 在盘；run_all.sh 13 测试项无增减；verifier 重跑全绿 |
| `.planning/phases/24-lcyc/evidence/{t0-local-gates.log,t0-golden-run.log}` | never-overwrite T0 证据 | ✓ VERIFIED | 4× All tests passed；13× BUILT + ALL rc=0 |
| `.planning/phases/24-lcyc/evidence/ci-runs.txt` | never-overwrite CI 账 | ✓ VERIFIED | 授权头 + 3 workflow 行同 sha + 矩阵/smoke/PINNED/ROUTE 行 + GAP 行（failure 如实记录） |
| `.planning/phases/24-lcyc/evidence/expected-differences.md` | D-03 台账 | ✓ VERIFIED | 14 条（W1–W12、GAP-H1/H2），每条带证据行号 |
| `.planning/phases/24-lcyc/evidence/sc5-shader-cache.md` | SC5 双侧证据 | ✓ VERIFIED | gpu-next 行为侧 + gpu 日志侧 + 代码论证 |
| `.planning/phases/24-lcyc/tools/rtx_run.sh` | 17 契约逐字副本 | ✓ VERIFIED | 在盘；exit 0/3/4 契约经 FAIL-gate 无 run 行实测；17 原件未触碰（本 verifier 未检出 tools/ 下 17 原件改动） |
| `.planning/phases/24-lcyc/evidence/rtx-prep.txt` | 注册期望 + 产品 sha | ✓ VERIFIED | sha=04392c9e、三条 expect_reason 逐字、W1/W2/W3 vintage |
| `.planning/phases/24-lcyc/evidence/rtx-runs.txt` | never-overwrite 台账 | ✓ VERIFIED | 12 行：11 绿 + 1 环境失败行；恰一次；attempt=2 仅 d3d11 |
| `.planning/phases/24-lcyc/evidence/{t2-preflight.log,t3-soak.log,t3-endurance.log}` | never-overwrite T2/T3 日志 | ✓ VERIFIED | 全部关键行本 verifier 独立解析复核 |
| `.planning/phases/24-lcyc/evidence/band-comparison.md` | VER-04 逐指标对比 | ✓ VERIFIED | 三后端逐指标 + vintage 三行 + D-03 结论 |

机械注记：`verify.artifacts` 对两份 PLAN 返回 total=0（artifacts 为字符串列表形式，工具未识别对象格式）；`verify.key-links` 3+3 链全部机械 false（from 字段为中文散文路径描述，非纯路径）。两查询的失败均为解析形状限制，本 verifier 已按上表与 Key Link 节逐条人工验证替代，不作为缺口。

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|----|--------|---------|
| bundles.dart pin | v0.1.6-pre hook cache | pinned_bundle_identity.sh | ✓ WIRED | bundles.dart:18 tag + :34 archive pin 41c28eae 实读；身份门 verifier 重跑 exit 0（stamp=match archive=match manifest=ok libs=44） |
| 当前插件源码重建 | 9 golden fixture 字节 Exact | run_all.sh | ✓ WIRED | verifier 重跑 13× rc=0、ALL rc=0；二进制与源码新鲜度（W9）经保护面零 diff 实测支撑 |
| native-verify.yml '2.6' | BACKEND-MATRIX-SUMMARY | 同 sha CI | ✓ WIRED (2/3 平台) | yml:400 实读 '2.6'；windows/linux ok=3 各自实证；macos 行缺席 = GAP-1 |
| 钉死 bundle | example Debug app 闭包 | app_copy=same | ✓ WIRED | t2-preflight.log:1 app_copy=same libs=44 libmpv_sha256=387bda7e |
| VER-02/VER-04 带文档 | band-comparison.md | D-03 先记录后呈报 | ✓ WIRED | band-comparison.md 逐指标引用 VER-04（:20/:22 表、:39 soak 表、vintage 三行） |
| rtx_run.sh gate（exit 3） | 全部 soak/耐久 run | 门禁不过不启动 | ✓ WIRED | 实测：2× mx-vulkan FAIL gate 后无台账行；全部 run 行前均有同 run id 的 result=pass gate 行 |

### Data-Flow Trace (Level 4)

本阶段为证据型阶段，无渲染/动态数据组件；数据流等价物 = 证据链溯源。band-comparison.md 的每个数字可溯源到 never-overwrite 原始工件（BENCH/SOAK/PROBE 行 → rtx-*.log → 台账行），本 verifier 对 BENCH/SOAK/PROBE/VRAM 全量原始行做了独立解析（非转述），未发现任何静态回填或无来源数字。✓ FLOWING（证据链完整）。

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| SC1 清单完整性 | `sha256sum -c golden-freeze-24.sha256` | 15× `: OK`, exit 0 | ✓ PASS |
| SC1 冻结封闭（双零门） | `git diff c51ab53^ --stat -- native/tests/` + `git status --porcelain -- native/tests/` | 双空 | ✓ PASS |
| SC1 本地 golden 行为 | `bash build/phase24/goldens/run_all.sh` | 13× rc=0, `ALL rc=0`, exit 0 | ✓ PASS |
| 身份门（真 2.6 dylib） | `bash tools/pinned_bundle_identity.sh windows-x64` | PINNED-IDENTITY … manifest=ok libs=44, exit 0 | ✓ PASS |
| SC2 reason 字节重现 | Python JSON 逐字节比对 3× PROBE vs prep | 3/3 byte-equal=True | ✓ PASS |
| 保护面零触碰 | `git diff 04392c9 -- packages/mpv_kit_video/src native/tests bindings.dart soak_memory.dart` | 空；零产品提交（HEAD=04392c9） | ✓ PASS |
| SC4 StateError 入口计数 | 实读 mpv_test.dart calls 数组 | 29 项 + IN-02 注释 | ✓ PASS |
| CI run 结论现场复核 | `gh run view <id> --json` | 网络被沙箱拒绝（127.0.0.1:443 refused） | ? SKIP |
| 4K 耐久/soak 现场重跑 | 需 RTX 真机 30 min 级硬件会话 | 按验证分层（ROADMAP:260）只在真机证明；以原始日志全量独立解析替代 | ? SKIP |

### Probe Execution

| Probe | Command | Result | Status |
|-------|---------|--------|--------|
| （常规探针扫描） | `find scripts tools -path '*tests/probe-*.sh'` | 无常规探针脚本 | SKIPPED（无声明探针；本阶段探针证据 = RTX 矩阵 PROBE 行，已在 Spot-Checks 中独立字节复核） |

### Test Quality Audit

| Test File | Linked Req | Active | Skipped | Circular | Assertion Level | Verdict |
|-----------|-----------|--------|---------|----------|-----------------|---------|
| packages/mpv_kit/test/api_freeze_test.dart | LCYC-02 | 1 (passed) | 0 | No | Value（反射签名逐一比对） | VALID |
| packages/mpv_kit/test/mpv_test.dart (post-dispose guard) | LCYC-02 | 29-entry array | 0 | No | Behavioral（throwsStateError ×29 + native-entry 计数不变） | VALID |
| packages/mpv_kit/test/failure_injection_test.dart | LCYC-02 | 9 (passed) | 0 | No | Behavioral | VALID |
| packages/mpv_kit/test/lifecycle_test.dart | LCYC-02 | 1 (isolated run) | 2 skipped in full suite（dart_test.yaml tag 默认——设计要求独占进程，T0.5 已隔离执行并通过） | No | Behavioral（1000-cycle + RSS gate） | VALID（skip 是进程隔离契约，非规避） |
| example/integration_test/{backend_soak,uhd_endurance,texture_probe}_test.dart | LCYC-02 | 3 会话 | 0 | No（期望值来自 17 带预注册，非被测系统自产） | Behavioral + Value（预注册阈值 2296c9a 零调整） | VALID |

**Disabled tests on requirements:** 0（lifecycle tag skip 为设计契约且已隔离补跑）。
**Circular patterns detected:** 0（golden 期望来自冻结 fixture 字节文件，非运行时自产；soak 阈值预注册）。
**Insufficient assertions:** 0。

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|------------|-------------|--------|----------|
| LCYC-01 | 24-01 | 统一 RenderBackend 生命周期接口与 golden 测试通过重基零改动（golden 冻结字节级对比，重基前后一致） | ✓ SATISFIED | 双零门（verifier 重跑）+ 15/15 清单 + 4/5 共享行逐字节相等 + 13 项 runner 全绿（verifier 重跑）；GAP-H1 = 17 清单陈旧行的如实例外（reviewed d8f3009 冻结后演进，blob 链证明重基窗口零触碰），非重新生成、非重基回归——重新生成数 = 0 成立 |
| LCYC-02 | 24-02 | 新基线上重验既有门禁：4K 30 分钟零丢帧 + 100 轮 resize/dispose soak + 公共 API 反射冻结测试 + dispose 后 StateError 套件 | ✓ SATISFIED | 4K 1800 s 零丢帧 ×3（harness 自身门禁）+ soak ×3（RSS 主判据 flat；VRAM 2/3 flat + W12 如实上报待处置）+ api_freeze/StateError 29/注入 9/1000-cycle 全绿（真 2.6 dylib） |

**Orphaned requirements:** 无——REQUIREMENTS.md 将 LCYC-01/LCYC-02 映射到 Phase 24，两份 PLAN 的 `requirements:` 字段各自认领，无未认领 ID。

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| （无） | — | TBD/FIXME/XXX/placeholder/stub 扫描 evidence/ 与 tools/ 全目录 | — | 0 命中；本阶段零产品代码产出，工作树产品目录 vs 04392c9 零 diff |

### Human Verification Required

见 frontmatter `human_verification` 三项（GAP-H2 处置、W12 处置、重定基线/分类复核）。这三项是 D-03 明确保留给用户的决定，本报告按计划要求在此呈报。

## 重定基线呈报（D-03 终点）

按 24-02 计划设计，重定基线的宣布只发生在 VERIFICATION.md。verifier 立场呈报（决定权在用户）：

- **头条门禁全部重现带值，无重定基线必要**：4K 1800 s 零丢帧 ×3、soak RSS flat ×3、reason 三路逐字节相等、golden 冻结双零、StateError/注入/冻结门禁全绿。
- **worse 类 delta**：仅 W7 avsyncPeakAbs（+2.5/+0.6 µs，占 33.3 ms 帧界 0.01%/0.08%，门禁 |Δavsync|<1.0 与 vo-delayed<1 全过）与 W1 soak 时长偏长（非门禁字段）。两者量级与门禁影响支持"记录不重定"。
- **待决项**：GAP-1（macOS CI 腿）、GAP-2（W12 vulkan VRAM 单点 growth）——处置选项见 human_verification。

## Gaps Summary

2 项 gap，均已被 executor 按 D-03/never-overwrite 纪律如实记录（无静默放行、无粉饰）：

1. **GAP-H2（macOS CI integration 腿）**：24-01 T5 要求 BACKEND-MATRIX-SUMMARY 三平台每格 ok + W10 first-run cell。macOS integration job 两次被 hosted runner 基础设施取消（runner 从未 provision），native-verify conclusion=failure（12/13 job 绿）。补偿证据（flutter-plugin macos-15 严格消费 pinned macos-arm64 dylib + macos-route head-green）已在案。需用户决定：infra 恢复后重跑 vs 接受 12/13 + 补偿收口。
2. **W12（soak-vulkan VRAM growth）**：预注册 32 MiB 规则在 vulkan 路触发（late +33.8 MiB，单点摆动、尾部非递增）。RSS 主判据不受影响。需用户决定：接受证据收口 vs 批准 --attempt 重验。

两项 gap 都不动摇头条结论（SC1–SC5 实质面在新基线成立且经本 verifier 独立复现），但按验收纪律在处置决定前阶段不能记 passed。

---

_Verified: 2026-12-01T15:20:00Z_
_Verifier: Claude (gsd-verifier)_

## Gap Dispositions (user decisions 2026-12-01)

| Gap | Decision | Rationale |
|-----|----------|-----------|
| GAP-H2 (macOS CI integration leg, infra-cancelled ×2) | **ACCEPTED — compensation evidence** (user) | windows/linux integration green on real 2.6 dylib; flutter-plugin macos-15 strictly consumed pinned v0.1.6-pre dylib; macos-route head-green. macOS MoltenVK-IOSurface integration re-test pending hosted-runner infra recovery — matches the standing hosted-VM-only verification limitation (PROJECT.md). Re-run may be requested in a later phase. |
| W12 (soak-vulkan VRAM +33.8 MiB late) | **ACCEPTED — archived observation** (user) | Single-point spike, tail non-increasing (not a monotonic leak pattern); RSS primary criterion flat. Recorded as W12 known observation; no re-verification. |
| Re-baseline | **NOT NEEDED** (user confirmed verifier stance) | Headline gates all reproduced at band values; only W7 microsecond avsync deltas (below any gate by 2 orders). Phase 17 bands remain the recorded bands. |

**Verification outcome after dispositions: 11/11 must-haves accounted (9 verified + 2 user-accepted dispositions). Phase 24 may close.**
