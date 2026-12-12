---
phase: "33"
slug: "life-c-6-method-channel"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: validated
nyquist_compliant: true
wave_0_complete: true
created: "2026-12-12"
---

# Phase 33 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> Seeded from `33-RESEARCH.md` § Validation Architecture（2026-12-12）。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `package:test` 1.32.0（`dart test`，VM，真实 libmpv——mpv_kit 侧）；`flutter_test`（mpv_kit_video 单元，mock messenger 受控回包，headless libmpv）；`integration_test`（example，真实插件，禁 mock） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（tag：`lifecycle` 默认 skip；`failure-injection` 正常跑）；`packages/mpv_kit_video/` 无 dart_test.yaml（默认全跑）；CI 以 `MPV_KIT_REQUIRE_LIBMPV=1` 使缺库硬失败（`flutter-plugin.yml:95`） |
| **Quick run command** | `cd packages/mpv_kit_video && flutter test test/controller_channel_test.dart test/video_controller_test.dart` + `cd packages/mpv_kit && dart test test/<lease 测试文件>.dart` |
| **Full suite command** | `cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`；`cd packages/mpv_kit && dart analyze --fatal-infos && dart test`；`cd example && flutter test integration_test/<新增文件>.dart -d <target>`（本地） |
| **Estimated runtime** | quick < 60 s；full suite 视包而异（32 先例 ~10 s）；integration 本机单平台 < 2 min |

---

## Sampling Rate

- **Per task commit:** 改动文件的直接测试（lease 单元 / 对应 integration group 的本机段）
- **Per wave merge:** 两个包的 `analyze --fatal-infos` + 全测试；example 的受影响 integration 本机跑
- **Phase gate:** 全套件绿 + golden 本机门禁绿 + native-verify 一次全绿（attempt 1，不重跑）后再进 `/gsd:verify-work`

---

## Per-Task Verification Map

> 计划生成后由 planner 按任务回填（Task 列与 Status 列）；下表来自 33-RESEARCH.md § Validation Architecture 的需求→测试映射。

| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? | Status |
|--------|----------|-----------|-------------------|-------------------|------|--------------|--------|
| LIFE-07（lease 记账） | acquire 先于 invoke、release 覆盖出口 1-5；dispose 在租约未清时按拆除契约处理；「create 在途期间 dispose」= 有类型失败 | Dart 单元（受控回包构造确定性交错——mock messenger 持有 create 回包不放，测试驱动 dispose，再放行回包） | `cd packages/mpv_kit_video && flutter test test/controller_channel_test.dart`（新增 group）；`cd packages/mpv_kit && dart test test/<lease>_test.dart`（mpv 层契约） | 每条出口一条断言：租约计数归零、dispose 入口的行为符合 D3 裁定组合、抛出的是 typed 错误非 crash | 本机 + CI 单元腿 | ❌ Wave 0 | ✅ green(本机)（33-02 出口 7 证据 lease-exit-1 + lease-entry 4 证据；2026-12-12 审计复测绿）——Task：33-01（lease 原语 + 接线）+ 33-02（单元故障测试）；hosted：linux ×2 lease-entry-1 ×8 齐（run 48962727631 attempt=1，D3 矩阵逐字），windows ×2 腿红 Dart 未达（WINDOWS #14，RULING LIFE-ATTAIN a） |
| LIFE-07（native 零解引用） | 「create 在途期间 dispose」下 `render_context_create` 不被打在死句柄上 | 故障注入（真实插件 integration：序列模拟） | `cd example && flutter test integration_test/<stale_handle>_test.dart -d <target>` | INTEGRATION {json} 证据行：typed 拒绝 + 无纹理产生 + 进程存活 | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（stale-handle in-flight/stale-address 行）——Task：33-04（integration 本机段）；⬜ pending(hosted)→裁定收口（2026-12-12 审计：run 48962727631 integration 两腿跳过，stale-handle 托管行 = 0；RULING LIFE-ATTAIN a + RULING INFRA defer 计 user-gated——补齐 = 用户授权 .github 改动（windows DLL staging / macos shard 恢复）+ 新派发，WINDOWS #14） |
| LIFE-08（零句柄） | 三平台 create 携 `handle: 0` → `bad_args`；Windows 补齐后与 Linux/macOS 逐字同码同文 | 真实插件 integration（原始通道调用，无 mock） | 同上（新增 negative-path 文件或 group） | `PlatformException(code: bad_args)`；每平台一条证据行 | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（bad_args "symbols/handle" 逐字行，33-03 Windows 守卫）——Task：33-03 + 33-04；⬜ pending(hosted)→裁定收口（2026-12-12 审计：run 48962727631 integration 两腿跳过，stale-handle 托管行 = 0；RULING LIFE-ATTAIN a + RULING INFRA defer 计 user-gated——补齐 = 用户授权 .github 改动（windows DLL staging / macos shard 恢复）+ 新派发，WINDOWS #14） |
| LIFE-08（dispose no-op） | 查无 id 的 `dispose` → Success；setSize 对未知 id **仍** `no_texture`（豁免仅限 dispose——Pitfall 3） | 同上 | 同上 | dispose-unknown-id 返回 null（Success）；setSize-unknown-id 抛 no_texture | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（dispose-noop ok + setSize 仍 no_texture 反面行）——Task：33-03 + 33-04；⬜ pending(hosted)→裁定收口（2026-12-12 审计：run 48962727631 integration 两腿跳过，stale-handle 托管行 = 0；RULING LIFE-ATTAIN a + RULING INFRA defer 计 user-gated——补齐 = 用户授权 .github 改动（windows DLL staging / macos shard 恢复）+ 新派发，WINDOWS #14） |
| LIFE-09（模拟热重启） | 旧 isolate 的在途 create 有类型拒绝：不产生纹理、零解引用 | 真实插件 integration（序列模拟：create 在途 + 放弃等待 + 拆除 + 断言） | 同上 | typed 拒绝 + 无新纹理 + 进程存活（A4 断言面按计划敲定） | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（typed 拒绝 + 进程存活行；33-05 X9 本机采集两细胞存活、RULING X9 known-limitation）——Task：33-04 + 33-05；⬜ pending(hosted)→裁定收口（2026-12-12 审计：run 48962727631 integration 两腿跳过，stale-handle 托管行 = 0；RULING LIFE-ATTAIN a + RULING INFRA defer 计 user-gated——补齐 = 用户授权 .github 改动（windows DLL staging / macos shard 恢复）+ 新派发，WINDOWS #14） |
| LIFE-10（架构不变 + golden） | 每项触及保护面的改动配故障测试 + golden 复验；API-freeze 对既有签名零变化 | 本地门禁 + 反射冻结测试 | `bash build/phase24/goldens/run_all.sh`；`sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`；`dart test test/api_freeze_test.dart`（mpv_kit） | ALL rc=0 + sha256 全 OK；api_freeze 绿（lease 文件零公共成员 → 零登记；观测口若需则 `_extensionSeamsPhase33` 只增） | 本机（golden 是本地门禁） | ✅（api_freeze 现成）+ golden 现行脚本 | ✅ green(本机)（golden run_all.sh 末行 ALL rc=0 + sha256 -c 全 15 OK + api_freeze 绿（全套件内反射零变化）+ mpv_kit 全套件 / lifecycle soak / mpv_kit_video 全测试全绿；证据 `evidence/golden-2026-12-12/golden-run1.log` 本地留档）；2026-12-12 审计复测同绿（ALL rc=0 + sha256 全 15 OK + api_freeze 单跑 +1 绿）——Task：33-06 |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

托管腿收口先例交叉引用：32-06 `RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs`（2026-12-12 用户裁定按现有腿收口）——本阶段 hosted 面同形态收口：按 RULING HOSTED-LEGS 的 two-shard basis（linux+windows）验收，macOS 行 pending(GAP-H2) 记录不门禁；托管证据由 33-07 的单次 native-verify run 落账后对本表 hosted 行终更新。**终更新（2026-12-12 审计）**：run 48962727631 attempt=1 conclusion=failure——linux ×2 租约证据 ×8 在案、macos-15 红利 4 行（记录不门禁），windows ×2 红腿（render_vk smoke 0xc0000135，Dart 未达，WINDOWS #14）、integration 两腿跳过（stale-handle 托管行 = 0）；零 rerun，hosted 行按 `RULING LIFE-ATTAIN: a` / `RULING INFRA: defer` 收口（33-DECISIONS §B）。

---

## Wave 0 Requirements

- [x] `packages/mpv_kit_video/lib/src/<lease>.dart` — LIFE-07 lease 原语（先于测试可编译）→ 实落 `packages/mpv_kit/lib/src/core/handle_lease.dart`（DECISION D1 落点偏离已记录——依赖方向 mpv_kit_video→mpv_kit 单向；33-01 `18a322b`）
- [x] `packages/mpv_kit_video/test/controller_channel_test.dart` 新 group — LIFE-07 受控回包交错（每出口一条）→ group `create lease lifecycle (controlled reply)` 七用例（33-02 `78e2033`）
- [x] `packages/mpv_kit/test/<lease>_test.dart` — LIFE-07 mpv 层契约（dispose 入口 × 租约状态矩阵）→ `test/handle_lease_test.dart` 记账四用例 + D3 矩阵四用例（33-01 `18a322b` + 33-02 `c73aa9f`）
- [x] `example/integration_test/<stale_handle>_test.dart` — LIFE-07 零解引用 / LIFE-08 零句柄+no-op / LIFE-09 模拟热重启（一文件三 group 或按平台拆分）→ `stale_handle_test.dart` 三防线单 testWidgets 顺序 section（全库 22 文件既存约定；33-04 `01e1a8c`）
- [x] `.github/workflows/native-verify.yml` integration 步骤加行（A2：步骤是逐文件列出的，新文件不会自动携带）→ 现役两腿恰 2 行（:334 linux `xvfb-run -a` 前缀、:353 windows；33-04 `f67e60e`）
- [x] 通道契约注释三处只增（三个插件文件头 + `video_controller.dart` 通道注释）— 新错误码与 dispose-no-op 语义文档化 → 三插件文件头各 +1 行 + 守卫/豁免行注释（33-03 `5321793`/`4217317`）
- [x] 测试框架无需安装（现有 dart test / flutter test / integration_test 覆盖）→ 2026-12-12 审计复测即用此链

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| 三平台真实插件 integration 托管取证 | LIFE-07..09 | hosted CI 才有真实 runner（本机仅 Windows）；与 31/32 相同的推送+派发闸门纪律 | 推送/触发后 `gh run view <id>` 确认 attempt=1、现役两腿 success——四条 Dart 腿（linux ×2、windows ×2）+ integration 两腿（linux/windows），two-shard basis（RULING HOSTED-LEGS；macOS pending(GAP-H2)）；腿日志逐字摘录 `INTEGRATION {json}` 证据行入本地台账。**结局（2026-12-12，33-07 执行）**：单次派发 run 48962727631 attempt=1 conclusion=failure——linux ×2 success（lease-entry ×8 摘录入账）、windows ×2 红腿（0xc0000135，Dart 未达）、integration 两腿 skipped（stale-handle 行 = 0）；台账 `evidence/ci/ci-runs.txt` 诚实两半齐全（本地不入库）；达成归类 `RULING LIFE-ATTAIN: a`、infra 修复 `RULING INFRA: defer`（WINDOWS #14） |

---

## Nyquist 采样要点

- LIFE-07 的最小信号是**每条出口一个布尔**（租约归零与否）+ dispose 入口行为枚举值——不测时序概率。
- LIFE-08/09 的最小信号是**每平台每防线一行** `PlatformException` 码值（或 Success null）——码值是离散可 diff 的。
- 「零解引用」的观测是**进程存活 + 断言完成**（0xC0000005 会让 CI 腿直接红），不需要内存探针。
- 证据行沿用 `INTEGRATION {json}` 惯例（real_plugin_test.dart 先例）与 `C5-PROBE` 式紧凑 token 注释惯例（32-04 先例：门禁 grep 源文件 token）。

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies — 七计划全部任务经 verify 门执行（33-07 Task 2 门按红腿分支设计不通过，属计划预设的诚实终态；无条件防护门全绿）
- [x] Sampling continuity: no 3 consecutive tasks without automated verify — 成立（每任务均有自动化门；Per-Task Map 六行的本机自动化证据 2026-12-12 审计复测全绿）
- [x] Wave 0 covers all MISSING references — 上列七项全部落盘（lease 落点按 DECISION D1 偏离已记录）
- [x] No watch-mode flags — 测试/脚本扫描零命中
- [x] Feedback latency < 60s（quick） — quick 目标文件跑 < 60 s（mpv_kit_video 两文件 25 s、mpv_kit 目标文件秒级；全套件 3:26 属 phase-gate 级，非 quick 采样）
- [x] `nyquist_compliant: true` set in frontmatter — 已设（采样连续性成立；hosted 缺口按三条用户裁定计 user-gated，依据见 Validation Audit 节）

**Approval:** validated — 2026-12-12，`gsd-nyquist-auditor`（validate-phase §6 State A：只读审计 + 当日单次复测，零重试零重跑；测试与实现文件未改动）

---

## Validation Audit（2026-12-12，validate-phase §6 State A）

- 审计人：`gsd-nyquist-auditor`（只读审计 + 当日单次复测，无重试、无重跑；测试与实现文件未改动）。
- 当日复测（HEAD `eea7c8a`，真实 libmpv，全部单次通过）：mpv_kit `dart analyze --fatal-infos` → `No issues found!`；`dart test` → `03:26 +260 ~2: All tests passed!`（260 通过、2 个既有跳过；api_freeze 反射断言在全套件内原样绿，另单跑 `+1: All tests passed!`）；mpv_kit_video `flutter analyze --fatal-infos` → `No issues found!`；`flutter test` → `00:25 +91: All tests passed!`（当次运行 lease-exit-1 证据行照常产出）；lifecycle soak `-t lifecycle --run-skipped` → `00:08 +1: All tests passed!`（1000 循环 RSS 有界）；golden 本机门禁复跑 → 13 套件末行 `ALL rc=0` + `sha256sum -c golden-freeze-29.sha256` 全 15 行 OK；stale_handle 真实插件 integration 本机 Windows 单跑 → exit 0，五证据行 `stale-handle-1` 逐字复现（bad_args "symbols/handle" / dispose-noop ok / setSize 仍 no_texture / in-flight-dispose StateError / stale-address StateError）。X9 未重采（D5 单次采集纪律；`evidence/x9-run1.log` 两细胞 exit 0 在案）。
- 托管台账核对：`evidence/ci/ci-runs.txt`（本地不入库）与 33-07 SUMMARY 逐项一致——run 48962727631 attempt=1 conclusion=failure headSha=`be649bd`；leg-red ×2（windows 两腿 render_vk smoke 8/21 套件 0xc0000135，Dart 未达）；integration-test job skipped（stale-handle 托管行 = 0，显式注记在账）；lease-entry-1 ×12（linux ×8 门禁归属 + macos ×4 记录不门禁）；X9-PROBE ×8 + X9-FINDING ×2（linux-arm playing 崩 -6、macos idle 崩 -6——known-limitation 定性数据点，检出力边界的正向印证）；gaph2-datapoint ×1（macos-15-intel brew link）；`verify=`/`remote=` 对账相等。
- 分类结果：Per-Task Map 六行的本机自动化证据全部 green（当日复测证实）；hosted 缺口为**用户裁定收口、非缺失测试**（31 先例「人工闸门阻塞、非缺口」同型）：stale-handle 托管行与 windows hosted 租约证据的红/缺是 (a) WINDOWS #14 runner-image 类确定性 infra 失败（0xc0000135 第三次复发；phase 33 零 `native/` 触碰、闸门审计在案 §B）与 (b) GAP-H2 shard 解耦（`RULING HOSTED-LEGS`）的直接后果——本阶段单次派发预算已消费，测试文件与 workflow 加行均核实到位（`stale_handle_test.dart` 已由 native-verify.yml :334/:353 两腿显式携带）；缺口由三条显式用户裁定闭合：`RULING LIFE-ATTAIN: a`（LIFE-07/08/09 Complete with hosted-pending annotations，32 期 LIFE-01/02「a」先例）、`RULING HOSTED-LEGS`（two-shard basis）、`RULING INFRA: defer`（WINDOWS #14 在档）。补齐路径 = 用户授权的 `.github` 改动（windows DLL staging / macos shard 恢复一起）→ 重走推送闸门 → 新一次派发。
- 前置结论：LIFE-08/09 的 Linux/macOS hosted 行为取证（bad_args / dispose no-op / typed 落回在托管平台的码值三方对照）保持 INFRA-UNMEASURED——本机 Windows 段是该防线唯一行为证据；同步 dispose 入口在途向量（RESIDUAL 33-04）待未来裁决。
- 结论组合：`status: validated` + `nyquist_compliant: true`——采样连续性成立：七个任务全部有自动化 verify（无连续 3 任务无自动化门），Per-Task Map 每行需求都有当日复测绿的本机自动化命令，hosted 缺口由三条显式用户裁定收口（计 user-gated，非缺失测试）。**诚实边界**：`nyquist_compliant: true` 不主张托管门禁全绿——run 48962727631 conclusion=failure 是本阶段托管面的最终事实（windows ×2 = INFRA-UNMEASURED、integration 两腿跳过、stale-handle 托管行 = 0）；REQUIREMENTS.md 的 LIFE-07/08/09 Complete 均带 INFRA-UNMEASURED 标注，缺口去向已登记（WINDOWS #14 + GAP-H2）。
- 未验证项之外无失败：当日复测无测试失败、无台账异常、无静态门漂移。
