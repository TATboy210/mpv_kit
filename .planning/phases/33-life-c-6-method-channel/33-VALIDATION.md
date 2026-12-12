---
phase: "33"
slug: "life-c-6-method-channel"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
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
| LIFE-07（lease 记账） | acquire 先于 invoke、release 覆盖出口 1-5；dispose 在租约未清时按拆除契约处理；「create 在途期间 dispose」= 有类型失败 | Dart 单元（受控回包构造确定性交错——mock messenger 持有 create 回包不放，测试驱动 dispose，再放行回包） | `cd packages/mpv_kit_video && flutter test test/controller_channel_test.dart`（新增 group）；`cd packages/mpv_kit && dart test test/<lease>_test.dart`（mpv 层契约） | 每条出口一条断言：租约计数归零、dispose 入口的行为符合 D3 裁定组合、抛出的是 typed 错误非 crash | 本机 + CI 单元腿 | ❌ Wave 0 | ✅ green(本机)（33-02 出口 7 证据 lease-exit-1 + lease-entry 4 证据）——Task：33-01（lease 原语 + 接线）+ 33-02（单元故障测试） |
| LIFE-07（native 零解引用） | 「create 在途期间 dispose」下 `render_context_create` 不被打在死句柄上 | 故障注入（真实插件 integration：序列模拟） | `cd example && flutter test integration_test/<stale_handle>_test.dart -d <target>` | INTEGRATION {json} 证据行：typed 拒绝 + 无纹理产生 + 进程存活 | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（stale-handle in-flight/stale-address 行）——Task：33-04（integration 本机段）；⬜ pending(hosted)（托管腿待 33-07 落账） |
| LIFE-08（零句柄） | 三平台 create 携 `handle: 0` → `bad_args`；Windows 补齐后与 Linux/macOS 逐字同码同文 | 真实插件 integration（原始通道调用，无 mock） | 同上（新增 negative-path 文件或 group） | `PlatformException(code: bad_args)`；每平台一条证据行 | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（bad_args "symbols/handle" 逐字行，33-03 Windows 守卫）——Task：33-03 + 33-04；⬜ pending(hosted)（托管腿待 33-07 落账） |
| LIFE-08（dispose no-op） | 查无 id 的 `dispose` → Success；setSize 对未知 id **仍** `no_texture`（豁免仅限 dispose——Pitfall 3） | 同上 | 同上 | dispose-unknown-id 返回 null（Success）；setSize-unknown-id 抛 no_texture | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（dispose-noop ok + setSize 仍 no_texture 反面行）——Task：33-03 + 33-04；⬜ pending(hosted)（托管腿待 33-07 落账） |
| LIFE-09（模拟热重启） | 旧 isolate 的在途 create 有类型拒绝：不产生纹理、零解引用 | 真实插件 integration（序列模拟：create 在途 + 放弃等待 + 拆除 + 断言） | 同上 | typed 拒绝 + 无新纹理 + 进程存活（A4 断言面按计划敲定） | 本机 Windows（真实插件 + 真实 libmpv）+ 托管腿 linux+windows（two-shard basis，RULING HOSTED-LEGS）；macOS pending(GAP-H2) | ❌ Wave 0 | ✅ green(本机 Windows)（typed 拒绝 + 进程存活行；33-05 X9 本机采集两细胞存活、RULING X9 known-limitation）——Task：33-04 + 33-05；⬜ pending(hosted)（托管腿待 33-07 落账） |
| LIFE-10（架构不变 + golden） | 每项触及保护面的改动配故障测试 + golden 复验；API-freeze 对既有签名零变化 | 本地门禁 + 反射冻结测试 | `bash build/phase24/goldens/run_all.sh`；`sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`；`dart test test/api_freeze_test.dart`（mpv_kit） | ALL rc=0 + sha256 全 OK；api_freeze 绿（lease 文件零公共成员 → 零登记；观测口若需则 `_extensionSeamsPhase33` 只增） | 本机（golden 是本地门禁） | ✅（api_freeze 现成）+ golden 现行脚本 | ✅ green(本机)（golden run_all.sh 末行 ALL rc=0 + sha256 -c 全 15 OK + api_freeze 绿（全套件内反射零变化）+ mpv_kit 全套件 / lifecycle soak / mpv_kit_video 全测试全绿；证据 `evidence/golden-2026-12-12/golden-run1.log` 本地留档）——Task：33-06 |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

托管腿收口先例交叉引用：32-06 `RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs`（2026-12-12 用户裁定按现有腿收口）——本阶段 hosted 面同形态收口：按 RULING HOSTED-LEGS 的 two-shard basis（linux+windows）验收，macOS 行 pending(GAP-H2) 记录不门禁；托管证据由 33-07 的单次 native-verify run 落账后对本表 hosted 行终更新。

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit_video/lib/src/<lease>.dart` — LIFE-07 lease 原语（先于测试可编译）
- [ ] `packages/mpv_kit_video/test/controller_channel_test.dart` 新 group — LIFE-07 受控回包交错（每出口一条）
- [ ] `packages/mpv_kit/test/<lease>_test.dart` — LIFE-07 mpv 层契约（dispose 入口 × 租约状态矩阵）
- [ ] `example/integration_test/<stale_handle>_test.dart` — LIFE-07 零解引用 / LIFE-08 零句柄+no-op / LIFE-09 模拟热重启（一文件三 group 或按平台拆分）
- [ ] `.github/workflows/native-verify.yml` integration 步骤加行（A2：步骤是逐文件列出的，新文件不会自动携带）
- [ ] 通道契约注释三处只增（三个插件文件头 + `video_controller.dart` 通道注释）— 新错误码与 dispose-no-op 语义文档化
- [ ] 测试框架无需安装（现有 dart test / flutter test / integration_test 覆盖）

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| 三平台真实插件 integration 托管取证 | LIFE-07..09 | hosted CI 才有真实 runner（本机仅 Windows）；与 31/32 相同的推送+派发闸门纪律 | 推送/触发后 `gh run view <id>` 确认 attempt=1、现役两腿 success——四条 Dart 腿（linux ×2、windows ×2）+ integration 两腿（linux/windows），two-shard basis（RULING HOSTED-LEGS；macOS pending(GAP-H2)）；腿日志逐字摘录 `INTEGRATION {json}` 证据行入本地台账 |

---

## Nyquist 采样要点

- LIFE-07 的最小信号是**每条出口一个布尔**（租约归零与否）+ dispose 入口行为枚举值——不测时序概率。
- LIFE-08/09 的最小信号是**每平台每防线一行** `PlatformException` 码值（或 Success null）——码值是离散可 diff 的。
- 「零解引用」的观测是**进程存活 + 断言完成**（0xC0000005 会让 CI 腿直接红），不需要内存探针。
- 证据行沿用 `INTEGRATION {json}` 惯例（real_plugin_test.dart 先例）与 `C5-PROBE` 式紧凑 token 注释惯例（32-04 先例：门禁 grep 源文件 token）。

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s（quick）
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
