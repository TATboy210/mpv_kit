# Roadmap: mpv_kit

## Milestones

- ✅ **v1.0 Driver-Stability Baseline** — Phases 1-6 (archived 2026-10-24; 21/21 requirements delivered)
- ✅ **v2.0 GPU-Next Optimization & Full-Rate UHD** — Phases 7-11 (closed 2026-10-25; 6/10 requirements delivered, 4 deferred)
- ✅ **v3.0 统一渲染生命周期与平台原生图形后端** — Phases 12-17.1 (shipped 2026-10-31; 29/31 requirements delivered; GitHub Release v0.1.0-dev.4, pub.dev 0.1.0-dev.4)
- ⛔ **v3.1 依赖内存、体积与 API 优化** — Phases 18-22（**已被 v0.1.1 取代，2026-11-07；不执行**；保留为历史）
- ✅ **v0.1.1 简化与低内存** — Phases P0-P5 (shipped 2026-11-07; GitHub Release `v0.1.1`; pub.dev 0.1.1; 详见 `.planning/v0.1.1/PLAN.md`)
- ✅ **v0.1.8 mpv 0.42.0 重基、Anime4K 与平滑分辨率切换调查** — Phases 23-28 (shipped 2026-12-03; GitHub Release v0.1.8, pub.dev 0.1.8)
- ✅ **v0.1.9 死代码清算与 Context7 安全验证** — Phases 29-30 (shipped 2026-12-04; GitHub Release v0.1.9 stable + Latest, pub.dev 0.1.9)
- ✅ **v0.1.10 稳定性加固、播放列表缩略图与效率清算** — Phases 31-36 (shipped 2026-12-19; GitHub Release v0.1.10 stable + Latest, pub.dev 0.1.10)
- 🚧 **v0.1.11 字幕系统：净室规格驱动的薄拼接 API、社区问题根治与 250MB 预算** — Phases 37-43 (roadmapped 2026-12-27; 60/60 requirements mapped; 目标：字幕薄拼接 API（轨道 / 同步导航 / 样式 / 加载策略 / 语言表）+ 社区问题先验证命中才修 + 字幕开启运存 < 250 MiB；门禁全绿并经用户 go 后发布 GitHub Release v0.1.11 stable + Latest、bundle pin、pub.dev 三包 0.1.11)

## ✅ v0.1.1 简化与低内存（已发布 2026-11-07）

**Milestone Goal:** 在不破坏现有公共 API 与零拷贝渲染路径的前提下，先测量、后删除/合并冗余，降低 1080p 运行内存与 bundle 体积，发布 0.1.1。

**Hard gate:** example 应用 + 本地 1080p + 默认硬解 + 稳定播放 10 分钟的 Windows Working Set **必须 < 250 MB**；超标不发布。

**Phases:**
- **P0 基线与测量** — 只测量：example 1080p Working Set 构成、事件重复率、六目标 bundle 体积（产品代码 diff = 0）
- **P1 前端去冗** — 模型值相等/去重、昂贵状态懒观察、内部重复分配清理
- **P2 后端等价简化** — release 剔除诊断探针、合并重复实现；仅按 P0 证据调整帧环
- **P3 构建体积** — Linux/macOS strip 复核、LTO/gc-sections、六目标 ≤ dev.10
- **P4 API/文档/CHANGELOG** — 零新增 API，记录 250 MB 结果与已知风险
- **P5 发布 0.1.1** — 发布前一次 CI、GitHub Release + pin、pub.dev（逐次批准）

**Canonical plan:** `.planning/v0.1.1/PLAN.md`

**Closeout:** 1080p example Working Set 294.1 → 234.0 MiB (gate 250); Linux bundles −6.5/−6.8 MiB, macOS −0.47 MiB; PR 17/17; tag release run `42353713357`; pin commit `55f2556`.

## Phases

<details>
<summary>✅ v1.0 Driver-Stability Baseline (Phases 1-6) — ARCHIVED 2026-10-24</summary>

Phase details, success criteria and verification records live in
`.planning/milestones/v1-phases/`.

</details>

<details>
<summary>✅ v2.0 GPU-Next Optimization & Full-Rate UHD (Phases 7-11) — CLOSED 2026-10-25</summary>

Closed by user decision as a simple close-out: incomplete phases were recorded
as not delivered rather than driven to green. Delivery is partial and is stated
as such below — no phase was rewritten to look complete.

- [x] Phase 7: mpv-master Vendor Advance & gpu-next Regression (2/2 plans) — completed 2026-10-24
- [x] Phase 8: Debug HUD & Drag-and-Drop (1/1 plan) — completed 2026-10-25
- [ ] Phase 9: 8K Full-Rate (1/2 plans) — UHD-01 delivered (frame-size-derived demuxer budgets + runtime auto-tune); UHD-02 unproven (8K survived 60 s with all v1 gates green, but no 30-minute run)
- [ ] Phase 10: Composition Spike (6/9 plans) — REA report 03 and ADR 0003 landed; ADR verdict stays `inconclusive`, D-05 never exercised; 10-08/10-09 not executed, 10-06 (ADR final verdict) never written
- [ ] Phase 11: Native Composition Path (0 plans) — not started; COMP-02/COMP-03 deferred

Full phase details: `.planning/milestones/v2.0-ROADMAP.md`
Requirements archive: `.planning/milestones/v2.0-REQUIREMENTS.md`

</details>

<details>
<summary>✅ v3.0 统一渲染生命周期与平台原生图形后端 (Phases 12-17.1) — SHIPPED 2026-10-31</summary>

Closeout type `override_closeout`: every phase completed and passed its
verifier; five reports later went stale when follow-up commits touched covered
files and were not re-run (user decision). D3D-08 was not switched (user kept
Vulkan first on Windows) and HWD-03 has no real Linux GPU evidence.

- [x] Phase 12: RenderBackend Seam (12/12 plans) — completed 2026-10-27
- [x] Phase 13: macOS Metal Route Decision (6/6 plans) — completed 2026-10-28
- [x] Phase 14: Windows Native D3D11 Backend (11/11 plans) — completed 2026-10-29 (D3D-08 not switched)
- [x] Phase 15: Linux OpenGL Backend (7/7 plans) — completed 2026-10-28
- [x] Phase 16: Hardware-Decode Zero-Copy (6/6 plans) — completed 2026-10-29
- [x] Phase 17: Fallback Hardening & UHD Regression (5/5 plans) — completed 2026-10-30
- [x] Phase 17.1: Release and pin a libmpv bundle with the D3D11 and OpenGL backends (INSERTED, 7/7 plans) — completed 2026-10-31

Full phase details: `.planning/milestones/v3.0-ROADMAP.md`
Requirements archive: `.planning/milestones/v3.0-REQUIREMENTS.md`
Milestone audit: `.planning/milestones/v3.0-MILESTONE-AUDIT.md`
Phase directories: `.planning/milestones/v3.0-phases/`; quick tasks: `.planning/milestones/v3.0-quick/`

</details>

## ⛔ v3.1 依赖内存、体积与 API 优化（已被 v0.1.1 取代，2026-11-07）

> **SUPERSEDED — do not execute.** v0.1.1 取代本里程碑；保留此节仅作历史参考。当前计划见 `.planning/v0.1.1/PLAN.md`。

**Milestone Goal:** 在渲染生命周期与平台原生图形后端代码不变的前提下，先测量验证、再降低依赖栈（libmpv / FFmpeg / libplacebo 等）的运行内存与 bundle 体积，并以只增不破方式补充依赖功能 API，发布 0.1.0-dev.5。

**概览：** 先测量、后修复。Phase 18 只产出数据与结论（`BASELINE.md`），不改任何产品代码；Phase 19 的每一项内存优化都以 Phase 18 的 confirmed 结论为准入，not-confirmed 的项关闭且不改代码。Phase 20（构建体积）与 Phase 21（依赖功能 API）各自只依赖 Phase 18，彼此以及与 Phase 19 都没有依赖关系。Phase 22 在 19–21 全部完成后发布，且每个对外发布动作都要用户逐次明确批准。

**里程碑约束（对每个阶段都成立）：**
- 不改 `mpv_kit_video` 原生渲染代码与渲染生命周期；不改 Windows shaderc / SPIRV-Cross / D3D11、libplacebo 图形选项、MoltenVK 与 Vulkan loader。
- 保留 FFmpeg 网络协议；不禁用 decoder / demuxer / BSF；不使用 `-Os` / `--enable-small`；不禁用 libavdevice / lavfi。
- 公共 API 只增不破；LGPL-only 的 bundle 不变（`pe_audit.py --forbid-gpl` 与 `--forbid-angle` 继续为绿）。
- FFmpeg filter 白名单是 `SIZE-F1`（Future），**不在本里程碑**。

**验证分层：**
- **本机 Windows x64（RTX 4060）** 是唯一真机：4K/8K 内存曲线（RSS / commit）与 UHD 回归只能在这里证明；Linux / macOS 真机不可用，相关内存数据须如实写成「未测量」，不得推断。
- **体积与符号检查**对下载的 dev.4 release 资产与 dev.5 候选构件做静态分析，不需要目标机器。
- **hosted CI**（native-verify、sanitizers、flutter-plugin、release.yml 的 `workflow_dispatch` 构建）证明构建、smoke 测试、覆盖率门禁与 ABI 审计；mock channel 不能替代真实插件行为。

**Phase Numbering:** 接续 v3.0（止于 Phase 17.1），v3.1 从 Phase 18 开始；小数阶段（如 19.1）为计划后的紧急插入。

- [ ] **Phase 18: 基线与问题验证** - 只测量：dev.4 逐库体积、4K/8K 内存曲线、Dart 重复发射、上游泄漏修复核对，产出 `BASELINE.md` 的 confirmed / not-confirmed 结论
- [ ] **Phase 19: Dart 层内存优化** - 仅对被基线证实的问题做最小改动：模型值相等去重、软件解码线程上限、donate-buffer 纳入预算、缺失上游修复 backport
- [ ] **Phase 20: 构建体积优化** - 统一 strip、LTO / gc-sections、mpv 显式选项、`gzip -9`、hook 旧 tag 缓存清理；每个目标体积不大于 dev.4
- [ ] **Phase 21: 依赖功能 API 增补** - `Player.demuxerCacheState`、`autoTuneDemuxer` 开关、`Player.eventQueueOverflows`，只增不破
- [ ] **Phase 22: 发布 0.1.0-dev.5** - 版本与 CHANGELOG、GitHub Release 与 bundle pin、pub.dev 发布，每个对外动作需用户明确批准

**执行顺序：** 18 → {19, 20, 21} → 22。19、20、21 之间没有依赖。19 与 21 都会改 `player.dart` / `models.dart`，且 API-02 的开关包住 MEM-03 改动的 `_autoTuneDemuxer`，串行时先 19 后 21 以避免冲突；20 只动构建脚本与 hook，与 Dart 代码没有文件重叠，可在任意位置。22 需要 19–21 全部完成。

### Phase 18: 基线与问题验证

**Goal**: 在改动任何依赖构建或 Dart 层之前，维护者手里已有 dev.4 的体积、内存与事件重复发射的实测数据和上游泄漏修复核对结果，并且每个候选问题都有 confirmed / not-confirmed 结论，作为后续阶段的准入依据。
**Depends on**: Nothing（v3.1 首个阶段；基于 v3.0 收尾时的代码树与 dev.4 release 资产）
**Requirements**: BASE-01, BASE-02, BASE-03, BASE-04, BASE-05
**Success Criteria** (what must be TRUE):
  1. 维护者在 `BASELINE.md` 里能看到 dev.4 六个目标 bundle 的逐库体积表（解包 MiB 与压缩 MiB），以及对 FFmpeg 等库是否仍带 `.symtab` / 可剥离段的检查结论。
  2. 4K 与 8K 本地播放各 30 分钟的 RSS / commit 曲线已落盘 `docs/perf/`，并附 `demuxer-donate-buffer=no` 与软件解码 `vd-lavc-threads` 默认值 / 8 的对照数据；任何因环境无法测量的项明确写成「未测量」及原因，不用推测填空。
  3. 维护者能看到 60 秒播放期间 `videoParams`、`audioParams`、`trackList` 等状态的发射次数与重复值比例（数字，不是印象）；所用测量脚本是一次性的，不进入产品代码。
  4. 对 mpv #16619、#17737、#16260 等上游泄漏修复，`BASELINE.md` 逐项写明在 vendored 树中「已包含 / 缺失」，以及 `bindings.dart` 里是否存在会触发该泄漏的调用路径（例如以 NULL result 调用 `mpv_command_node`）。
  5. `BASELINE.md` 对 MEM-01..04 对应的每个候选问题（值相等去重、`vd-lavc-threads`、`demuxer-donate-buffer`、上游 backport）都给出 confirmed / not-confirmed 结论并指向证据；无法测量的项记为 not-confirmed（原因：未测量）。本阶段 diff 不含 `packages/*/lib`、`native/patches/`、构建脚本或 workflow 的产品改动。

**验证分层**: 本机 Windows x64 跑 4K/8K 30 分钟曲线与对照；体积与符号检查静态对 dev.4 release 资产进行；上游核对在 `native/mpv/` 与 `bindings.dart` 上用源码检索完成。
**阶段注意**:
  - 既往 4K/8K 30 分钟数据（`docs/perf/2026-10-24-uhd-endurance.md`）用的是 lavfi 合成源，原始帧直接进入 demuxer 队列、不经解码器；`vd-lavc-threads` 对照因此需要真实编码样本，取样与测量方法留给 plan-phase 决定。
  - 本阶段的 8K 30 分钟只是基线数据采集，没有通过 / 失败门禁，不等于关闭 `MEM-F1`（UHD-02 的 8K 门禁，Future）。
  - 压缩体积的归档只在 `release.yml` 的 `publish` job（仅 tag 触发）里生成；基线用 dev.4 release 资产自身的压缩大小。
**Plans**: TBD

### Phase 19: Dart 层内存优化

**Goal**: 只对 `BASELINE.md` 标为 confirmed 的内存问题做最小改动，使 Dart 层不再重复发射等值状态、超 4K 软件解码与 8K 的 demuxer 预算受控、缺失的上游泄漏修复以 verbatim 补丁带入；not-confirmed 的项关闭且零代码改动。
**Depends on**: Phase 18（每一项都以其基线结论为准入）
**Requirements**: MEM-01, MEM-02, MEM-03, MEM-04
**Success Criteria** (what must be TRUE):
  1. 每个 MEM 项的实施或关闭都对应 `BASELINE.md` 的结论：confirmed 的项有改动与验证；not-confirmed 的项在阶段验证里明确记为「已关闭、未改代码」，仓库里不留半成品；本阶段 diff 不触碰 `mpv_kit_video` 的原生渲染代码。
  2. （MEM-01，若 confirmed）应用监听 `videoParams`、`audioParams`、`trackList`、播放列表、章节时，等值更新不再产生第二次发射；用 Phase 18 同一 60 秒测量脚本重跑，重复发射比例相对基线明显下降；模型的 `==` / `hashCode` / `toString` 有单元测试，API-freeze 反射测试仍绿。
  3. （MEM-02，若 confirmed）软件解码且分辨率超过 4K 时，`Player` 把 `vd-lavc-threads` 限制到基线选定的值，RSS 低于基线对照；4K 及以下、硬件解码、或用户显式设置过该值时不干预，三种情形各有测试。
  4. （MEM-03，若 confirmed）UHD-01 的 demuxer 预算把 `demuxer-donate-buffer` 计入，8K 播放的 commit 峰值低于 Phase 18 基线，对比写入 `docs/perf/`；预算公式矩阵的单元测试覆盖这一项。
  5. （MEM-04，若有缺失）缺失的上游泄漏修复以 verbatim backport 补丁进入 `native/patches/`，`UPSTREAM.md` 同步更新，PATCH-DRIFT 门禁（`tools/check_patches.sh`）通过；若基线显示均已包含，则记录为已关闭、不新增补丁。

**验证分层**: `dart test`（`packages/mpv_kit`）与 CI 覆盖率门禁（不低于 80%）；`lifecycle` 测试（`-t lifecycle --run-skipped`）；本机 Windows x64 重跑 Phase 18 的 4K/8K 对照；补丁改动另走 native-verify 与 sanitizers。
**Plans**: TBD

### Phase 20: 构建体积优化

**Goal**: dev.5 候选 bundle 在六个目标上的解包与压缩体积都不大于 dev.4，同时图形后端依赖、网络协议与 decoder / demuxer / BSF 不变；hook 的本地缓存不再无限堆积旧 tag。
**Depends on**: Phase 18（用其 dev.4 体积基线与 strip 检查结论作为对比与准入）
**Requirements**: SIZE-01, SIZE-02, SIZE-03, SIZE-04
**Success Criteria** (what must be TRUE):
  1. dev.5 候选 bundle（`release.yml` 的 `workflow_dispatch` 构建，不打 tag）闭包内的所有库都已 strip（macOS 在 codesign 之前），用 Phase 18 同一检查重跑不再发现可剥离符号；启用 LTO（Linux 另加 `--gc-sections`）后，smoke 测试与 4K UHD 基准相对基线无性能回退。
  2. 构建配置里显式出现 `-Dcplugins=disabled` 与 `-Dbuild-date=false`；发布归档改用 `gzip -9`，`mpv_kit_libs` 的 hook 仍能校验 sha256 并解压该归档（有测试）。
  3. 安装新 bundle tag 成功后，共享缓存里其他 tag 的目录被删除，仅保留当前 tag；安装失败时不删除旧缓存；有对应的 `bundle_test.dart` 测试。
  4. 六个目标每个的解包与压缩体积均不大于 dev.4，对比表写入 `docs/perf/`；`pe_audit.py --forbid-gpl` / `--forbid-angle`、全部 Dart 测试、`format_matrix_test` 与 native `meson test` 保持绿；Windows shaderc / SPIRV-Cross、libplacebo 图形选项、MoltenVK 的构建配置 diff 为空。

**验证分层**: hosted CI 构建六个目标的候选构件并跑 smoke / ABI 审计；压缩体积用与 `publish` job 相同的归档命令对候选构件打包得到（`publish` job 仅 tag 触发，不为量体积而打 tag）；UHD 性能无回退在本机 Windows x64 上复核。
**阶段注意**: 每一项改动独立提交、单独测量收益、可单独回滚；LTO 若造成性能回退或构建不稳，该项回退而不拖累其他项。
**Plans**: TBD

### Phase 21: 依赖功能 API 增补

**Goal**: 应用能观测 demuxer 缓存状态、能关闭 UHD-01 自动调参、能获知 mpv 客户端事件队列溢出，且所有现有公共签名零变化。
**Depends on**: Phase 18（基线完成后再动产品代码；与 Phase 19/20 没有依赖关系，文件上与 19 有重叠，见执行顺序）
**Requirements**: API-01, API-02, API-03, API-04
**Success Criteria** (what must be TRUE):
  1. 应用读取 `Player.demuxerCacheState` 能得到 `fwBytes`、`totalBytes`、`cacheEnd`、`seekableRanges`、`rawInputRate`，真实 libmpv 播放时数值随缓存变化；从不访问它时，不会为它注册 mpv observer。
  2. 以 `Player(autoTuneDemuxer: false)` 构造时，UHD-01 不再修改 demuxer 选项；不传或传 `true` 时行为与 dev.4 逐项一致（既有 UHD-01 测试不改动即通过）。
  3. 订阅 `Player.eventQueueOverflows` 的应用，在真实 libmpv 的客户端事件队列溢出时收到通知；没有订阅者时溢出不报错、不泄漏。
  4. 每个新增公共符号都有 `///` 文档、单元测试、真实 libmpv 测试与 CHANGELOG 条目；API-freeze 反射测试对既有签名零变化（只多出新增条目），新增类型从 barrel 导出。

**验证分层**: `dart test`（`packages/mpv_kit`，含真实 libmpv 测试）与 CI 覆盖率门禁（不低于 80%）；真实 libmpv 测试须在 CI runner 上跑，mock 不能替代。
**Plans**: TBD

### Phase 22: 发布 0.1.0-dev.5

**Goal**: 三个包以 0.1.0-dev.5 到达消费者：版本一致、LGPL bundle 发布并钉住、pub.dev 发布；每个对外发布动作先获用户明确批准。
**Depends on**: Phase 19, Phase 20, Phase 21
**Requirements**: REL-01, REL-02, REL-03
**Success Criteria** (what must be TRUE):
  1. 三个包与 example 的版本及互相依赖约束全部为 `0.1.0-dev.5`（`tools/check_consistency.dart` 通过），各包 CHANGELOG 覆盖本里程碑的改动（内存、体积、新增 API）。
  2. 用户明确批准后，GitHub Release `v0.1.0-dev.5` 含六个 LGPL bundle，`SHA256SUMS` 与归档、API digest 一致；`bundles.dart` 由 `tools/pin_bundles.dart` 钉到 dev.5（不手改生成数据）；pin 新鲜度检查与托管 CI（native-verify、flutter-plugin、macos-route）在钉后的 SHA 上全绿。
  3. 用户另行明确批准后，三个包的 0.1.0-dev.5 发布到 pub.dev（先 dry-run）；pub.dev 消费者路径验证通过：只依赖已发布的包，构建时取回并校验钉住的 dev.5 bundle。
  4. 未获批准的发布动作（打 tag、创建 Release、推送 pin、`pub publish`）一个都没有发生；每次批准都有记录。

**发布门禁**: 批准本路线图不等于批准任何发布。tag 只打在经托管 CI 全绿的候选上并需用户明确 go；pin 推送与 pub.dev 发布各自需要单独确认。顺序是 REL-01 → REL-02 → REL-03：pub 发布的源码必须已含钉到 dev.5 的 `bundles.dart`，否则 pub 消费者取不到 dev.5 bundle，所以 pin 提交先于 pub 发布。
**Plans**: TBD

## ✅ v0.1.8 mpv 0.42.0 重基、Anime4K 与平滑分辨率切换调查（已发布 2026-12-03）

**Milestone Goal:** vendored mpv 从 master 快照（v0.42.0-228-g35efcf53d，client API 2.7）换回官方 v0.42.0 正式版，在保持 v3.0 统一 `RenderBackend` 生命周期状态机行为不变的前提下重放全部补丁；保留并改进播放列表 API；Anime4K 以「全后端可用 + 用户可开关/选模式」方式集成；对预编译构建的「丝滑分辨率切换」特性做哈希验证 + REA/Ghidra 深度逆向调查并沉淀技术细节记忆（实现不在本里程碑，后续专门工程计划）；全程许可合规。

**里程碑约束（对每个阶段都成立）：**
- 统一 `RenderBackend` 生命周期接口与 golden 测试零改动（LCYC-01）；golden 只能在行为审查后重新生成，绝不为了 CI 变绿而静默重冻。
- PATCH-DRIFT 字节级门禁：`PATCH-DRIFT OK base=<v0.42.0 tag> patches=7`（GNU patch -p1 验证；git apply 在本机会假成功）。
- `MPV_KIT_EXPECT_LIBMPV_API` 的 `'2.7'→'2.6'` 翻转与 vendor 替换**同一提交**；renderer 选择在每个 backend 显式进行，永不依赖上游默认值。
- 公共 API 只增不破（API-freeze 反射测试）；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结。
- RESZ 只调查不实现：RE 派生代码不进任何发布产物（MIT 包 GPL 污染红线），预构建二进制不入库；sha256+MANIFEST bundle 流程不变；发布仍需用户逐次批准。

**Phase Numbering:** v3.1 声明了 Phase 18-22 但从未执行（⛔ 已被 v0.1.1 取代，保留为历史），v0.1.8 从第一个未占用的 **Phase 23** 开始；小数阶段（如 25.1）为计划后的紧急插入。

**Phases:**
- [x] **Phase 23: VENDOR 换基座** - vendored mpv 换回官方 v0.42.0、7 补丁重放、PATCH-DRIFT 恢复绿、bundle 重新 pin；并行轨道：RESZ-01 证据抢救（时间盒，里程碑一开始就跑） (completed 2026-11-30)
- [x] **Phase 24: LCYC 基线重验** - golden 冻结零改动 + 既有门禁在新基线重验，为 feature 工作立不可漂移的基线 (completed 2026-12-01)
- [x] **Phase 25: PLIST 播放列表** - 高层播放列表 API（边看边加 / 按编号删 / 导航 / 信息补齐 / 文档），纯 Dart 只增不破 (completed 2026-12-01)
- [x] **Phase 26: A4K Anime4K** - shader 资产分发 + 开关/模式 API + 自动档位 + 三后端矩阵 + example 面板 (completed 2026-12-02)
- [x] **Phase 27: RESZ 平滑分辨率切换调查** - 溯源验证链 + A/B 帧时间阶梯 + 技术细节沉淀持久记忆（只调查不实现；RESZ-04 报告是最后一个技术收尾） (completed 2026-12-02)
- [x] **Phase 28: LEGAL 合规与发布** - Anime4K MIT 署名 + README 许可清偿 + RE 姿态审查门 + GitHub Release/pin + pub.dev（逐次批准） (completed 2026-12-03)

**执行顺序：** 23（内含 RESZ-01 并行轨道）→ 24 → 25 → 26 → 27 → 28。25 与 26 之间没有依赖、可互换顺序（串行建议先 25 后 26：PLIST 是低风险热身，A4K 依赖面最大）。**RESZ-01 不等 vendor 替换**——zhongfly workflow run `37941083740` 的日志 ~2027-01 过期，时间盒强制它在里程碑一开始（与 Phase 23 并行）抢救；RESZ-02..04 需要重基后的新基线做 A/B 阶梯，独立成 Phase 27，RESZ-04 的报告在 Phase 26 之后收尾、其 notes 通过 Phase 28 的 LEGAL-01 审查门后才能提交。

## ✅ v0.1.9 死代码清算与 Context7 安全验证（已发布 2026-12-04）

**Milestone Goal:** 全库死代码与已知缺陷清算（保护面零触碰）+ Context7 与全部外部来源的数据/代码安全审计落地（SECURITY.md threats_open=0）；全部门禁复绿后 GitHub Release v0.1.9 + pub.dev 三包发布（逐次批准，Releases 页面挂 v0.1.9）。

**里程碑约束（对每个阶段都成立）：**
- 保护面（统一 RenderBackend 生命周期、平台原生后端、golden 测试——用户硬约束）零触碰；触保护面的清理条目一律剔除并注明理由
- 公共 API 只增不破；PATCH-DRIFT 字节级门禁不变
- 清理后全套门禁复绿；每个对外发布动作用户逐次批准；顺序 REL 风格：先门禁绿再 tag/Release，pub 发布最后

**Requirements**: BUGCLN-01, BUGCLN-02, CTX7SEC-01, CTX7SEC-02

**Success Criteria** (what must be TRUE):
  1. Phase 29 + Phase 30 的全部 SC 成立（见下方两节）；发布门禁全绿
  2. GitHub Release v0.1.9 发布并出现在 Releases 页面；pub.dev 三包 0.1.9 上线；每次批准有记录

**执行顺序：** 29 → 30 → 发布（v0.1.9 tag + Release + pub.dev，逐次批准）。

**Plans**: TBD

Phases:
- [x] **Phase 29: 死代码与潜伏 bug 清理** - code-review-graph dead_code 辅助 + 已知缺陷逐条 triage（fixed/wontfix/filed） (completed 2026-12-03)
- [x] **Phase 30: Context7 数据与代码安全性验证** - Context7 影响面证据链 + 外部数据面安全核验 + SECURITY.md threats_open=0 (completed 2026-12-04)

### Phase 29: 死代码与潜伏 bug 清理

**Goal**: 全库死代码清扫与已知缺陷清算：未引用符号/文件/分支移除（code-review-graph `dead_code` 模式辅助定位）、23-REVIEW-DISPOSITION 5 项 open、7 条 pending todo 可行动项、CONCERNS.md 已知缺陷（PickBackBuffer release 兜底、dispose UI-isolate 30s 卡死等）逐条 triage 为 fixed / documented-wontfix / filed。

**Depends on**: Phase 26, Phase 27, Phase 28（发布后清理窗口；触保护面的条目一律剔除）

**Requirements**: BUGCLN-01, BUGCLN-02

**Success Criteria** (what must be TRUE):
  1. 死代码清扫零误删：code-review-graph `dead_code` 报告 + 人工复核，**protected surface（统一 RenderBackend 生命周期、平台原生后端、golden 测试——用户硬约束）零触碰**，清单中触及保护面的条目全部剔除并注明理由。
  2. 全部已知缺陷有归宿：REVIEW-DISPOSITION open 项 + pending todo + CONCERNS 缺陷逐条标记 fixed（带修复提交）/ wontfix（带理由）/ filed（带跟踪位置），无一悬空。
  3. 分段行为边界（D-02）：死代码移除部分零行为变化可证；缺陷修复部分逐条带测试证明改进（保护面内外科修复另附 golden 全套重验）。清理后全套门禁复绿（PATCH-DRIFT、api_freeze、bundle_test、受影响包测试）。

**Plans**: 5/5 plans complete（分级 triage + checkpoint 先行；D-02 分段措辞按 29-CONTEXT.md 执行：死代码删除=零行为变化可证，缺陷修复=逐条测试证明改进）

Plans:
**Wave 1**
- [x] 29-01-PLAN.md — 清算台账：dead-code 候选报告（BUGCLN-01 甄别输入，保护面 report-only）+ 完整分级 triage 表（26 行：CONCERNS #2-#13 + WR/IN 5 项 + Mimosa 移交项 + 7 todos）→ checkpoint:decision 逐条呈用户锁定（D-03）

**Wave 2** *(blocked on Wave 1 checkpoint)*
- [x] 29-02-PLAN.md — Tracer：#4 PickBackBuffer 外科修复（exhausted-ring 返回哨兵 + RenderOnce SkipFrame/kFailed 降级，CONCERNS 建议 4）+ ring-exhaustion fault test + fault.txt 刻意再冻结（golden-freeze-29 supersession manifest）（BUGCLN-02，D-01 golden gate）
- [x] 29-04-PLAN.md — 工具/CI 修复：IN-03 gen_options 单一口径 + options.dart 再生成（diff 仅计数行）、MIM-431 check_route_probe.py 路径收容 + self-test 用例、IN-02r publish job concurrency 组（cancel-in-progress: false）（BUGCLN-02）

**Wave 3** *(blocked on Wave 2 completion — 与 29-02 共享本地 native 构建产物，串行)*
- [x] 29-03-PLAN.md — #10 events.dart 三处 null 守卫（line-50 形状）+ visibleForTesting 接缝 + 注入 fault tests、#12 PendingEvent 泄漏修复（lifetime flag + drain，委托所有权契约零触碰）、WR-01 UPSTREAM.md 台账单元格、#11 PATH 有意行为注释 + golden gate 全套（BUGCLN-02，D-01 外科范围）

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 29-05-PLAN.md — 批准清单内死代码删除（逐条 dead_code 报告条目 + impact radius + 复核注记，零误删）+ 全门禁复验 sweep（PATCH-DRIFT / api_freeze / bundle_test / 两包全套件 / golden 13× / freeze-29 15× OK）+ CONCERNS / 23-REVIEW / todos 台账收口（BUGCLN-01, BUGCLN-02）

### Phase 30: Context7 数据与代码安全性验证

**Goal**: 供应链安全审计：对 Context7 返回内容（及全部非本仓库来源的代码/数据引用——社区搜索结果、vendor tarball、zhongfly 产物、hook 下载）做来源-版本-完整性逐条追溯，把"Context7 内容仅用作参考文档、零代码入库"变成可审计的证据链；补全 SECURITY.md（Phase 23 close 时缺席的安全审计）。

**Depends on**: Phase 28（随发布后审计窗口执行）

**Requirements**: CTX7SEC-01, CTX7SEC-02

**Success Criteria** (what must be TRUE):
  1. Context7 影响面证据链：检索记录（query/response/时间戳）与本仓库代码的对照审计完成——零 Context7 派生代码进入任何提交（含 master 语义误入检查：参数 23、PR #18842 行为等 master 专属内容在 0.42.0 基座上零引用）。
  2. 外部数据面安全核验：全部外部来源（vendor tarball sha256 双源核对记录、zhongfly 产物哈希、hook 下载链 sha256+MANIFEST）完整性证据在案；SECURITY.md 以 threats_open=0 状态落地。

**Plans**: 2/2 plans complete

Plans:
**Wave 1**
- [x] 30-01-PLAN.md — Tracer：Context7 影响面审计 sweep——master 语义误入检查 IG-01..06（代码面零命中）+ 全树非代码命中 FP 分类 + 正向 0.42.0 基线锚点 + 唯一使用点溯源台账 + 检索缓存盘点 → 30-CONTEXT7-AUDIT.md（local-only）(CTX7SEC-01, D-02)

**Wave 2** *(blocked on Wave 1 审计完成)*
- [x] 30-02-PLAN.md — 外部源证据矩阵 5 链（A vendor tarball/PATCH-DRIFT、B 第三方调查产物 Sigstore/哈希、C 构建依赖 pin、D hook 下载链、E Anime4K 资产）live 重验 → 30-SUPPLY-CHAIN-EVIDENCE.md（local-only）+ SECURITY.md 公开落地 threats_open=0（D-01 公开入仓，只引 tracked 路径）+ ROADMAP 收口 (CTX7SEC-02)


### Phase 23: VENDOR 换基座

**Goal**: vendored mpv 整树换回官方 v0.42.0 正式版（本地源码经官方 tarball sha256 校验），补丁集恢复为 0.42 时代 7 补丁，renderer 选择回到 0.42 私有参数语义，PATCH-DRIFT 字节级门禁恢复绿，六目标 CI 全绿并重新 pin bundle——v0.1.8 所有后续工作都落在这个基座上。并行轨道（**Phase 23 并行轨道：RESZ 证据抢救 RESZ-01**）：GitHub Actions 日志 ~2027-01 过期，证据抢救在本阶段开始时同步执行，不等 vendor 替换进度。

**Depends on**: Nothing（v0.1.8 首个阶段；基于 `feat/mpv-master-upgrade` 当前树与本地官方 0.42.0 源码 `C:\Users\REDACTED\Downloads\mpv-0.42.0\mpv-0.42.0`）

**Requirements**: VENDOR-01, VENDOR-02, VENDOR-03, VENDOR-04, VENDOR-05, VENDOR-06, RESZ-01

**Success Criteria** (what must be TRUE):
  1. `tools/check_patches.sh` 输出 `PATCH-DRIFT OK base=<v0.42.0 tag> patches=7`：vendor 树 == 官方 v0.42.0（tarball sha256 `bcfebbfa…70dd` 校验本地源码一致性，结果记入 UPSTREAM.md）+ 补丁字节级成立；0001/0004 从 `2290e99^` git 历史恢复、0008 删除（UPSTREAM.md 记录 drop 理由：release tag 自带 `MPV_VERSION`）、0002/0003/0006/0007/0012 字节不变。
  2. `MPV_KIT_EXPECT_LIBMPV_API: '2.7'→'2.6'` 与 vendor 替换**同一提交**翻转；验证证据落盘：`client.h` diff 仅 1 行（版本宏）、`render_gl.h` / `render_d3d11.h` / `stream_cb.h` 字节相同、54 个 FFI 符号零变化；3 个 native 调用点（vulkan / opengl / d3d11 backend）恢复私有参数 `0x6d6b0003`，`ActiveRendererName` get_info 上报回 0.42 语义，`MPV_KIT_VIDEO_API` 强制后端矩阵在六目标断言 reason 首 token（gpu-next vs gpu 显式选择，不靠上游默认——2.6 上游默认会静默翻回 gpu），ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举字节级不变。
  3. 属性/命令/选项目录用 `tools/gen_catalog.dart` / `tools/gen_options.dart` 对 0.42.0 文档重新生成，生成物 diff 审查记录在案；UPSTREAM.md 记录降级的给出面（v0.42.0..v0.42.0-228 差异限定在 `libmpv/` + `video/out/`；interface-changes 0.43.0 节为空——无属性/命令面丢失）；API-freeze 反射测试对既有公共签名零变化。
  4. 六目标 CI 全绿（native-verify、sanitizers、flutter-plugin、macos-route）；新 bundle 版本号 pin（`bundles.dart` 由 pin 工具生成、不手改，sha256+MANIFEST 自证流程不变），pin 新鲜度检查通过。
  5. RESZ-01 并行轨道（时间盒）：zhongfly workflow run `37941083740` 日志（`gh run view --log`）、构建配方 pin、mpv.exe 二进制自报信息（SHA256 `b9eef8b7…99e8`，内嵌 `v0.41.0-1113-gfd9265a90`，检出 mpv-winbuild 构建标记）归档到 `.planning/research/resz-evidence/`，每条证据带「artifact identity ≠ provenance」限定；在日志过期（~2027-01）前完成，零产品代码改动。

**验证分层**: PATCH-DRIFT、头文件 diff、FFI 符号核对本地静态完成；renderer 语义与 reason 断言靠 `MPV_KIT_VIDEO_API` 强制矩阵在 hosted CI 六目标证明；bundle pin 走既有 release/pin 流程；RESZ-01 只做 `gh` 抓取与归档。

**阶段注意**:
  - **恢复而非重移植**（VD-1）：绝不逐 hunk 重解释当前 8 补丁集——部分移植的 0004 能过 GNU patch 但只在运行时失败（Windows `render_init`、缺 `render_vk_smoke_drm` DRM 注册、reason 前缀丢失、golden 漂移）。`native/build/deps.sh` 的 pin 就是为这个目标建的，无需改动。
  - grep-first：除 fixture 外，先盘点所有 `mpv-version | MPV_VERSION | 2.7 | bundleTag` 形态假设再动手。
  - Linux `opengl_backend.cc` 需核对回到 v0.1.4-era 形态（0.42-era glue 依赖 backend 顺序而非显式传 renderer）。

**Plans**: 4/4 plans complete

Plans:
**Wave 1**
- [x] 23-01-PLAN.md — RESZ-01 证据抢救（时间盒并行轨道：run 37941083740 日志/配方 pin/二进制身份归档，零产品代码）
- [x] 23-02-PLAN.md — vendor 原子换基（官方 0.42.0 整树 + 7 补丁恢复 + renderer 0.42 语义 + fixture 同提交翻转，PATCH-DRIFT 恢复绿）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 23-03-PLAN.md — 六目标 CI 全绿 + 预发布 tag 发布 + bundle 重新 pin（VENDOR-06：三 workflow 严格同 sha 绿 @8a5143e；v0.1.6-pre 预发布 8 资产本地 sha256 全验证；bundles.dart 工具化重钉）

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 23-04-PLAN.md — catalog/options 对 0.42.0 再生成 + UPSTREAM.md 降级给出面（VENDOR-05）

### Phase 24: LCYC 基线重验

**Goal**: 在重基后的 bundle 上证明统一 `RenderBackend` 生命周期状态机行为不变：golden 冻结零改动、reason 语法字节级重现、既有门禁（4K 30 分钟零丢帧、resize/dispose soak、API 反射冻结、dispose 后 StateError 套件）在新基线全部重验——v0.1.3 时代的等价结论不转移（此后 Dart/native 代码向 2.7 假设漂移过），这是后续 feature 工作不可漂移的基线，也是整个降级的验收门。

**Depends on**: Phase 23

**Requirements**: LCYC-01, LCYC-02

**Success Criteria** (what must be TRUE):
  1. golden 冻结字节级对比通过：统一 `RenderBackend` 生命周期接口的 golden（软件路径场景 + Vulkan/D3D11 链 golden，含 golden-freeze sha256 清单）在重基前后一致；为让 CI 变绿而重新生成的 golden 数 = 0（任何再生成先经行为审查并记录理由——LCYC-01 零改动约束）。
  2. ADR 0004 reason 字符串在新基线字节级重现（head = `api (renderer) on device`，trail 逐候选）；`MPV_KIT_VIDEO_API` 强制后端矩阵（含强制 software、永不回退）六目标通过。
  3. RTX 4060 真机重验：4K 30 分钟零丢帧 + 100 轮 resize/dispose soak 在新 bundle 通过，与 Phase 4/17 记录带逐项对比；任何 delta 先按 expected-difference 记录再重定基线（#15099 血统：gpu-next 大视频循环内存增长），不静默放行也不静默恶化。
  4. 公共 API 反射冻结测试、dispose 后 31 入口 StateError 套件、失败注入回归与 1000-cycle lifecycle soak（`-t lifecycle --run-skipped`）在新基线全绿。
  5. patch-0003 shader-cache attach 断言在 gpu 与 gpu-next 两个 renderer 上都验证（其上游 `mppl_video` 遮蔽在 0.42.0 消失——这是 Phase 26 shader-cache 所有权的前提）。

**验证分层**: golden / API 冻结 / StateError / 失败注入为本地可跑测试；强制矩阵与六目标为 hosted CI；4K 30 分钟与 soak 只在 RTX 4060 真机（唯一真机）。

**阶段注意**: 基准与耐久 delta 对比「预期差异直到重定基线」——先记录对比带，再宣布新基线；不把环境噪声写成回归，也不把回归写成环境。

**Plans**: 2/2 plans complete

Plans:
**Wave 1**
- [x] 24-01-PLAN.md — T0 本地重验（真 2.6 dylib：身份门 / Dart 门禁 / golden runner 重建全绿）+ golden-freeze-24 再冻结清单（15 文件、重新生成数=0）+ T1 hosted CI 三 workflow 同 sha 一轮（LCYC-01；SC1/SC4 本地面、SC2 CI 侧、SC5 双侧证据、W10 收口）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 24-02-PLAN.md — RTX 4060 会话（D-01 executor 驱动）：会话包装器 + T2 预检（gate/app 闭包身份/三矩阵行/60s smoke）+ T3 soak×3 + 4K 耐久每后端恰一次 + hevc 硬解腿 + D-03 带对比与 expected-difference 台账（LCYC-02；环境阻塞降级 UAT human-check）

### Phase 25: PLIST 播放列表

**Goal**: 应用能以 typed、只增不破的高层 API 管理播放列表：边看边加片不打断当前播放、按编号安全删片、跳转导航、条目信息补齐、语义文档补全；mpv 始终是播放状态的唯一权威，Dart 只持投影与意图，从不持权威副本。

**Depends on**: Phase 24（在重基重验后的最终基座上验证；纯 Dart 增量工作，与 Phase 26 无依赖、可互换顺序）

**Requirements**: PLIST-01, PLIST-02, PLIST-03, PLIST-04, PLIST-05

**Success Criteria** (what must be TRUE):
  1. 边看边加片不打断当前播放：`insertAt(index, path)` / `insertNext(path)` / `insertPrevious(path)` 默认不播、`appendPlay(path)` 立即播——`+play` 语义逐个有真实 libmpv 测试（CI runner 上跑，mock 不替代）。
  2. `removeById(id)` 删除前做 id→index 解析、删除后校验；mpv 并发变更（eof 前进、`end-file(redirect)` 重写、`autocreate-playlist`、coalesced 属性事件）导致失配时走全量快照 reconcile（benign，绝不向用户代码抛错、绝不删错片）；悖论性 `playlist-move`（index1 < index2 时目标语义不是「移到 index N」）用例有单元测试。
  3. 派生 `playlistEvents` 流（全量快照 diff + 已 typed 的 `playlistEntryId` 关联）能区分 `playlist-current-pos` 与 `playlist-playing-pos` 两种真实不同的状态；「命令在接受时 resolve、不在生效时 resolve」的异步排序契约写入文档；id 记为不透明、实例作用域。
  4. `MpvPlaylistEntry` 新增 `title/duration/isCurrent`，属性缺失时诚实为空、不编造；`open()` 单文件行为（替换列表 vs 配合 `--autocreate-playlist` 自动建本地列表）有显式决策记录（含「不暴露」的理由），在计划阶段决定、不静默继承。
  5. 文档补全落地：`playlist-move` 悖论语义、`openPlaylist([m3uPath])` 自动展开、loop / shuffle 三概念映射表、`unshufflePlaylist` 还原语义；API-freeze 反射测试对既有签名零变化，新增符号全有 `///` 文档与 CHANGELOG 条目。

**验证分层**: `dart test`（含真实 libmpv 测试）+ CI 覆盖率门禁（不低于 80%）；mpv 并发变更用例在真实播放器上验证。

**Plans**: 2/2 plans complete

Plans:
**Wave 1**
- [x] 25-01-PLAN.md — Tracer 边看边加片四方法（insertAt/insertNext/insertPrevious/appendPlay，非弃用组合 +play 语义 + 真实 libmpv 逐方法测试）+ MpvPlaylistEntry 补齐（isCurrent/playing/duration 诚实为空 + 值相等）（PLIST-01, PLIST-04）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 25-02-PLAN.md — removeById 竞态安全删除与全量快照 reconcile + playlistPlayingIndex/playlistEvents 双状态流 + 悖论 move 单测/四类并发竞态真机验证 + open() D-01 决策与完整文档/CHANGELOG/80% 覆盖率收口（PLIST-02, PLIST-03, PLIST-05）

### Phase 26: A4K Anime4K

**Goal**: Anime4K v4.0.1（MIT，final release）以「全后端可用 + 用户可开关/选模式」方式集成：shader 资产随包分发（copy-to-cache + sha256 清单）、typed 开关/模式 API（A/B/C + 二级 × HQ/Fast）、按分辨率/GPU 的自动强度档、软件后端诚实 unsupported、三后端验证矩阵与 example 面板——本里程碑唯一依赖所有先前层的 feature（renderer 选择面、shader-cache 所有权、reason 上报），最后落地的代码 feature。

**Depends on**: Phase 24（renderer surface、cache 所有权、reason 上报已在新基座重验）；与 Phase 25 无依赖、可互换顺序

**Requirements**: A4K-01, A4K-02, A4K-03, A4K-04, A4K-05

**Success Criteria** (what must be TRUE):
  1. Anime4K v4.0.1 shader 文件集（覆盖 A4K-02 模式清单的最小集或全 36 文件，计划阶段按模式清单确定）作为 Flutter assets 打进 `mpv_kit_video`：per-file sha256 清单 + LICENSE 随包；首次启用时 copy-to-cache 成功（绝对/正斜杠路径——`config=no` 会禁用 `~~/` 展开，package assets 不在磁盘上），含空格路径的 Windows 测试；加载成功从 mpv 日志验证；绝不 runtime 下载、绝不跟踪 master。
  2. 用户开关 + 模式 API runtime 生效（不重启播放）：enable/disable + 模式选择（A/B/C + A+A/B+B/C+A × HQ/Fast），整链原子替换、每文件一条 `glsl-shaders-append`（规避逗号/空格列表陷阱）、模式切换前先清空；软件后端返回 typed unsupported 状态，绝不静默无效（mpv 会接受并忽略 sw renderer 的 `glsl-shaders`——门控必须在 Dart 层经 reason/backend 发生，延续「无静默降级」教义）。
  3. 自动档位（按源分辨率 + GPU 能力选 S/M/L/VL/UL 强度档）可独立回滚：关闭自动档时行为与手动模式逐项一致；正确性优先于自动档可用性，运行时成本高的部分允许在计划阶段拆为独立 plan。
  4. 三后端验证矩阵（Vulkan gpu-next / D3D11 gpu / GL gpu，CI 含 llvmpipe/lavapipe）各模式编译 + 渲染冒烟通过——作为本阶段第一个实现步骤而非最后一步；RTX 4060 上 hwdec 零拷贝（d3d11va 与 Vulkan）+ shaders 集成测试带帧预算参考（官方 60fps→16ms）与丢帧预算；`gpu-shader-cache-dir` 显式设置，冷/热启动 hitch 有测量记录。
  5. example 面板可切换模式并显示状态（含软件后端 unsupported 状态展示）；公共 API 只增不破——API-freeze 反射测试既有签名零变化，新增类型从 barrel 导出。

**UI hint**: yes

**阶段注意**: SDR-only 范围（10-bit/HDR 是 A4K-F1，REQUIREMENTS Out of Scope）；按内容类型自动选模式是 A4K-F2，本阶段只做按分辨率/GPU 选强度档；per-backend GLSL 方言差异是研究标注的唯一 MEDIUM 缺口，用矩阵冒烟在阶段内解决。

**Plans**: 5/5 plans complete（26-PATTERNS.md 前提修正已固化进任务：node-array 整链写入取代 per-file append/逗号措辞；清空=空 node-array；config=no 下绝对正斜杠路径；tier 词汇定案 fast/hq=上游两 preset；14 文件覆盖集；mpv_kit_video 持资产/门控/crypto）

Plans:
**Wave 1**
- [x] 26-01-PLAN.md — Tracer：vendored 14 文件资产 + copy-to-cache sha256 校验 + vulkan gpu-next 单后端 enable/disable 冒烟（A4K-01）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 26-02-PLAN.md — mpv_kit typed API：12 链 const 表 + node-array 写/清 setter + typed gate 判定 + freeze/read-back（A4K-02）

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 26-03-PLAN.md — mpv_kit_video facade + 自动档：门控 enable/disable/status + opt-in auto tier 独立回滚（A4K-03）

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 26-04-PLAN.md — 三后端矩阵（lavapipe/llvmpipe CI 腿 + software 义务腿）+ RTX 4060 hwdec 零拷贝帧预算/丢帧预算/冷热 hitch（A4K-04）

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 26-05-PLAN.md — example 面板（7 模式 × Fast/HQ + auto 开关 + unsupported 展示；main.dart 检查点先行）（A4K-05）

### Phase 27: RESZ 平滑分辨率切换调查

**Goal**: 在最终基座上完成「丝滑分辨率切换」的系统性调查并沉淀持久记忆——只调查不实现：溯源验证链（含 Ghidra 结构比对）、阶梯实验设计归档（实测归 RESZ-F1，2026-12-02 用户决定）、成因假说与修复方向建议；RESZ-04 的报告是里程碑最后一个技术收尾，其 notes 通过 Phase 28 的 LEGAL-01 审查门后才能提交/发布。

**Depends on**: Phase 24（阶梯设计对照的新基线；Phase 23 并行轨道抢救的 RESZ-01 证据是输入）；执行位于 Phase 26 之后（最终基座上结论）

**Requirements**: RESZ-02, RESZ-03, RESZ-04

**Success Criteria** (what must be TRUE):
  1. 溯源验证链完成：上游 commit `fd9265a905` describe 核对 + zhongfly 仓库配方 pin + 运行日志交叉验证 + Ghidra（`D:\ghidra_12.2_PUBLIC`，工具阶梯 `--version` → 运行日志 → strings → Ghidra 最后一步、时间盒、带命名问题）结构比对；「对应开源仓库」结论写入 `docs/reverse-engineering/`，带「best-effort provenance」不确定性限定（release 资产已清空、live checksum 永久不可能）。
  2. **A/B 帧时间阶梯实验设计归档完成（实测移出本阶段，2026-12-02 用户决定）**：阶梯实验的**设计文档**落盘为 RESZ-F1 输入——版本列对照（预构建 mpv.exe / mpv_kit 新基线，含 `autoTuneDemuxer: false` core-suspect 腿）、REAL-SWITCH 场景（不同分辨率视频来回切换）、Anime4K 关闭态（帧时间冲突规避）、混合节奏（自动 20 轮统计 + 手动体感 sanity check）、一次只变一个变量（core vintage × presentation path）、量化原生窗口 vs Flutter 纹理环两条路径的帧时间差与三档定性判级参考线；实测执行归入未来 RESZ-F1 工程计划，本阶段零真机实验。
  3. RESZ-04 技术细节系统性沉淀持久记忆：成因假说明确标注为「假说」而非「发现」（架构层结论必须由阶梯隔离出层级后才可入记忆——错层归因恢复成本最高；PR #18842 晚于预构建核心与 0.42.0 两个基线，「不是落后于上游」）；证据与修复方向建议（纹理环重分配优化 / 双环预分配 / 原生窗口路径）记录为未来专门工程计划（RESZ-F1）的输入；本阶段产品代码 diff = 0。
  4. 调查报告落盘 `docs/reverse-engineering/`（只写行为规格，反编译伪代码不进任何 MIT 包、预构建二进制不入库）；RESZ-04 在 Phase 28 的 LEGAL-01 审查门之前完成——它是里程碑最后一个技术活动。

**验证分层**: 全部为案头调查活动：证据交叉验证、Ghidra 静态比对（4h 时间盒）、文档与记忆沉淀；零实现、零真机实验、零发布产物变更（实测与实现均延后至 RESZ-F1）。

**阶段注意**: 不做「可复现重建/字节比对 mpv-winbuild 二进制」（研究判死的死路，禁止作为 plan 条目）；Ghidra 只作最后手段（剥离的 121 MB 静态 MinGW 二进制会产出数天噪声）。

**Plans**: 3/3 plans complete

Plans:
**Wave 1**
- [x] 27-01-PLAN.md — Tracer：RESZ-02 溯源验证链（Tier 1–4 上游 describe/配方 pin/GHA 日志/本地 .7z/attestation + 廉价静态 PE/字符串 + 4h 硬顶 Ghidra 12.2 结构比对 → `docs/reverse-engineering/04-resz-smooth-resize-investigation.md` §1–§3）
- [x] 27-02-PLAN.md — RESZ-03 阶梯实验设计归档（单变量 A/B 矩阵/REAL-SWITCH S1-S2/Anime4K 关闭态/`autoTuneDemuxer: false` 腿/混合节奏 20 轮/D-02 三档参考线/折入待办 `resize-front` 诊断腿 → `.planning/milestones/v0.1.8-phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md`）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 27-03-PLAN.md — RESZ-04 技术综合与记忆沉淀（报告 §4–§8 架构对比/标注「假说」目录/RESZ-F1 候选方向 + 外部持久记忆 D-04 就地更新 + 全阶段案头卫生/D-06/LEGAL-01 预审门）

### Phase 28: LEGAL 合规与发布

**Goal**: 许可合规清偿与发布：Anime4K MIT 署名入 NOTICE、README 虚假许可声明修正、RE 姿态文档固化（含对 Phase 27 notes 的审查门）；全部门禁绿后 GitHub Release（bundle 重新 pin + SHA256SUMS 自证）与 pub.dev 三包发布，每个对外发布动作用户逐次批准。

**Depends on**: Phase 26, Phase 27（LEGAL-01 审查门在 RESZ notes 之上；REL-01 需要全部门禁绿）

**Requirements**: LEGAL-01, LEGAL-02, LEGAL-03, REL-01, REL-02

**Success Criteria** (what must be TRUE):
  1. NOTICE 更新含 Anime4K v4.0.1 MIT 版权署名条目；随 shader 分发的 LICENSE 与版权署名核对通过（对 Phase 26 资产许可面的复查，不重做分发）。
  2. `packages/mpv_kit/README.md` 的虚假 "LGPL-2.1-or-later" 声明修正为与实际构建一致（`-Dgpl=true` + libdvdcss/libaacs/libbdplus）；`.github/workflows/release.yml` 过期审计注释清理。
  3. RE 姿态文档落地并作为审查门执行：逆向派生代码不进任何发布产物（MIT 包 GPL 污染红线）、预构建二进制不再分发、调查证据仅本地保存；Phase 27 的 notes 通过该门后才提交/发布。
  4. 用户明确批准后 GitHub Release：bundle 重新 pin（Phase 23 的新版本号）+ SHA256SUMS 与归档、API digest 一致；用户另行批准后 pub.dev 三包发布（先 dry-run）；未获批准的发布动作（打 tag、创建 Release、推送 pin、`pub publish`）一个都没有发生，每次批准有记录。

**发布门禁**: 批准本路线图不等于批准任何发布。tag 只打在门禁全绿的候选上并需用户明确 go；pin 推送与 pub.dev 发布各自单独确认；顺序 REL-01 → REL-02（pub 发布的源码必须已含新 pin 的 `bundles.dart`，否则 pub 消费者取不到新 bundle）。

**Plans**: 4/4 plans complete

Plans:
**Wave 1**
- [x] 28-01-PLAN.md — Tracer：README 虚假 LGPL 声明修正为 NOTICE 指针（D-02）+ release.yml 过期审计注释清理（LEGAL-02）+ 本地 RE 姿态治理文档 `28-RE-POSTURE.md`（LEGAL-03 / D-01，绝不入库）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 28-02-PLAN.md — LEGAL-01：Anime4K v4.0.1 MIT 署名追加至 NOTICE + Phase 27 报告 D-03 抽查承重节审查门 → 放行恢复 §4-§8 与 27-03-SUMMARY.md、修正过时措辞、删除 `local/resz-report-full` + 全套合规机器门

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 28-03-PLAN.md — REL-01：三包 0.1.8 版本号与 CHANGELOG 更新 → 逐次批准 GitHub Release `v0.1.8`（打 tag / 资产与 SHA256SUMS 自证）→ `tools/pin_bundles.dart v0.1.8` + `--check` → 单独批准推送 pin 提交

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 28-04-PLAN.md — REL-02：验证 REL-01 pin 前置 + 三包 `dart pub publish --dry-run` → 按依赖顺序（`mpv_kit` → `mpv_kit_libs` → `mpv_kit_video`）逐包单独批准发布至 pub.dev

## ✅ v0.1.10 稳定性加固、播放列表缩略图与效率清算（已发布 2026-12-19；路线图创建 2026-12-04，用户批准 2026-12-04）

**Milestone Goal:** 清掉 v0.1.9 遗留的两类稳定性债务（playlist 测试竞态 flake、C-#5/C-#6 生命周期缺陷），交付 Flutter 可直接调用的播放列表缩略图能力，并用「先测量、后删除/优化、全程标注」的清理阶段降低运行占用；全部门禁转绿后自动发布 v0.1.10（tag → GitHub Release stable + Latest → bundle pin → pub.dev 三包 0.1.10）。

**里程碑约束（对每个阶段都成立）：**
- **保护面（用户硬约束）**：统一 `RenderBackend` 生命周期、平台原生图形后端与 golden 测试不得删除、不得改架构与状态机；仅允许缺陷级外科修复——Phase 32 / 33 在许可内施工，Phase 35 只能把 `mpv_kit_video` 的候选分类为「外科级」或剔除并注明理由。每项外科改动配故障注入测试 + golden 重新验证；本地 golden 门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`。公共 API 只增不破（API-freeze 反射测试对既有签名零变化）；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结。
- **零新增第三方依赖**（Dart / native / pub 一律零新增）；`packages/*` 不得出现长期 isolate 或后台线程，原生插件内不加线程——唯一例外是 C-#5 的一次性 helper isolate，且仅当 LIFE-01 的实测选中它。任何外部代码先查社区反馈，过许可核对 + 安全审查后才入库。
- **依赖测试**：新用到的每一条 libmpv 命令 / 属性都要在真实 v0.42.0 bundle 上、三平台 CI 中实测，mock 不能替代。
- **社区 sweep 缺口（全体阶段共担）**：本轮研究因网络阻断**未能**检索 mpv / Flutter / Dart issue tracker，社区来源的陈述一律为 CLAIMED。每个阶段启动时先执行 `research/SUMMARY.md`「Research Flags → 所有阶段共同承担的缺口」中列给本阶段的查询（已逐条抄入各阶段的 Research flag）并记录日期；补查完成前不得把任何社区陈述当作结论。若启动时网络仍被阻断：如实记录尝试与日期，把依赖社区证据的结论标为 UNVERIFIED 并汇报——要求「检索完成」的需求（FLKE-03）不得用「网络不通」冒充完成。
- **禁止掩盖**：不得用 sleep / retry / 重跑直到绿。
- **执行方式**：优先专业 skill agent（flutter-expert、dart-add-unit-test、seeded-determinism-and-golden-vectors、security-review、dependency-hygiene）。
- **发布**：门禁全绿即自动执行（用户 2026-12-04 授权，取代「逐次批准」规则）；任何失败立即停下汇报，绝不推红；pub.dev 发布不可撤回。

**用户已裁定（2026-12-04，不再重开）：** 缩略图范围 = 按需单条 + 整表预生成；缩略图引擎在 `mpv_kit`、便捷层在 `mpv_kit_video`；C-#6 保留通道句柄地址 + lease 守卫（不改为不透明 id 注册表）；热重启孤儿 core = 先复现 → 定性 → 确认是缺陷才做最小外科修复；清理深度 = 死代码 + 实测效率；门禁全绿即自动发布。

**Showstoppers（任一出现，立即停下汇报）：** golden 复验出现非预期变动，或必须改 `RenderBackend` 架构 / 状态机才能继续；必须新增第三方依赖、长期 isolate 或原生线程才能继续；某条新依赖的 libmpv 命令 / 属性在真实 bundle 三平台无法实测通过；唯一可行的「修复」是 sleep / retry / 重跑直到绿；任何门禁为红。

**Phase Numbering:** 接续 v0.1.9 的 Phase 30，v0.1.10 从 **Phase 31** 开始；小数阶段（如 33.1）为计划后的紧急插入。`research/SUMMARY.md`「Implications for Roadmap」里的 Phase 1–6 对应本里程碑的 Phase 31–36。

**Coverage:** 33/33 v0.1.10 需求映射（Phase 31 x5、Phase 32 x6、Phase 33 x4、Phase 34 x10、Phase 35 x5、Phase 36 x3），无孤儿、无重复。

**Phases:**
- [x] **Phase 31: FLKE playlist 测试竞态根因加固** - 查清「coalesced property events」用例的竞态根因并在真实 libmpv 上动态复现；用例对两种调度次序都成立，六目标 CI 一次全绿不靠重跑 (completed 2026-12-11)
- [x] **Phase 32: LIFE C-#5 `Mpv.dispose()` 异步拆除** - 三平台分段实测后裁定变体，core 拆除不再长时间占用平台线程；阻塞时间以数值验收，关闭次序保持或重新证明 (completed 2026-12-12)
- [x] **Phase 33: LIFE C-#6 method channel 陈旧句柄守卫** - 通道句柄地址 + lease 守卫；零句柄三平台统一 `bad_args`；陈旧句柄走有类型拒绝路径且 native 零解引用 (completed 2026-12-12)
- [x] **Phase 34: THMB 播放列表缩略图** - `mpv_kit` 纯 Dart 引擎（headless `Mpv`、mpv 内缩放、LRU、并发上限、可取消）+ `mpv_kit_video` 便捷层；按需单条 + 整表预生成 (completed 2026-12-18)
- [x] **Phase 35: PERF 死代码清理与实测效率**（completed 2026-12-18） - 最终代码树上的新基线与分级台账；删除有据、保护面零非许可改动；优化只在基线证实后做并附前后数值
- [x] **Phase 36: REL v0.1.10 自动发布** - 门禁全绿 → tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包 0.1.10；失败即停、绝不推红 (completed 2026-12-19)

**执行顺序：** 31 → 32 → 33 → 34 → 35 → 36。
- **32 → 31 是软依赖**（31 决定后续所有真实 libmpv 验证的可信度；不先修，REL 的「门禁全绿」只能靠重跑）：推荐先 31，两者无代码耦合；`Depends on` 列出它是为了固定推荐顺序。
- **33 硬依赖 32**：lease 的「未清零则有界等待」挂在异步拆除的中段之前，两者共用 `Mpv.dispose()` 的设计契约并联合验收（「全部 hook 先于 core」屏障）。
- **34 硬依赖 32**（引擎 `dispose()` 要关闭 N 个 headless 实例，C-#5 未先解决则最坏阻塞按实例数放大），软依赖 31（显式顺序屏障的同一类教训）与 33（拆除与寻址契约定型后再接 worker 池）。
- **35 依赖 31–34**：基线、清单与发布门禁的内存数值都必须是最终代码树上的。
- **36 依赖全部前序阶段**：各阶段 VERIFICATION 全绿是发布链的第一道门。

### Phase 31: FLKE playlist 测试竞态根因加固

**Goal**: 发布 CI 的「全绿」不再依赖重跑：`packages/mpv_kit/test/playlist_test.dart`「coalesced property events」用例（约 579–611 行）的竞态根因在真实 libmpv 上被动态复现并消除——用例对 mpv 的两种真实调度次序都成立，「dispatch queue is FIFO」的隐式假设被源码引用取代，并有 mpv 上游社区反馈的对照记录；`Player.removeById` 是否做产品加固有明确裁定。

**Depends on**: Nothing（v0.1.10 首个阶段；基于 v0.1.9 发布后的代码树）

**Requirements**: FLKE-01, FLKE-02, FLKE-03, FLKE-04, FLKE-05

**Success Criteria** (what must be TRUE):
  1. 「coalesced property events」用例在读播放列表前建立显式顺序屏障，断言对「同步读先于突发写入被服务」与「突发写入先被服务」两种调度次序都成立；文件中的「dispatch queue is FIFO」注释已删除，改为引用 mpv 真实调度次序（`misc/dispatch.c` 先服务锁请求、再取命令队列）。
  2. 用调度探针（不含 sleep / retry / 重跑直到绿）在真实 libmpv 上可重复构造出「同步读先于突发写入被服务」的交错，并在最慢的 macOS CI 腿（`native-verify.yml` 的 macos-15 / macos-15-intel job）上留有可复核的证据记录。
  3. mpv 上游关于属性事件合并与命令回复顺序的 issue 定向检索已完成并记录检索日期；每条结论与 `misc/dispatch.c` / `player/client.c` 的源码证据一致，或逐条解释差异。
  4. `Player.removeById` 的产品加固有明确裁定：做，则快照读与写入同序、应用自身未 await 的写入不会导致删错条目（真实 libmpv 测试证明）；不做，则理由与残留风险写入阶段记录。
  5. 该用例本机连续重复 ≥ 100 次零失败；六目标 CI 一次全绿、无重跑（macOS、Windows、Linux job 均跑完整 `playlist_test.dart`，缺 libmpv 时直接失败不跳过）。

**验证分层**: `dart test`（`packages/mpv_kit`，真实 libmpv）本机重复 ≥ 100 次；调度探针复现与「最慢 macOS 腿」证据取自 hosted CI；本阶段是纯 Dart 测试工作加可选的 `removeById` 读路径加固，不触及保护面。

**Research flag**: 轻量定向补查，**无需 `--research-phase`**——机制与修法已有源码级证据（SUMMARY Key Findings 与 X10），阶段开始先做社区 sweep 与复现设计。本阶段的 sweep 查询：mpv 上游关于属性事件合并与命令回复顺序的 issue（里程碑目标明确要求对照）；托管 macOS runner 的性能波动。

**阶段注意**:
  - 根因线索（静态分析，阶段内须动态验证）：`mpv_get_property` 走 `mp_dispatch_lock`（`native/mpv/player/client.c:1073-1078`），核心每轮先服务 `lock_requests` 再处理命令队列（`native/mpv/misc/dispatch.c:283-286`）；`removeById` 的同步实时读可能先于突发写入被服务，读到突发前的列表 `[A]` 而非 `[B, D, A, C]`，算出下标 0/1 删掉 B/D，使 `expect(removed, isTrue)`（`playlist_test.dart:601`）失败。这是所有平台都存在的真竞态，只是在最慢的 macOS CI 腿上最容易暴露。
  - 阶段级待裁定：(a) 屏障写法——读之前 `await Future.wait(burst)`，或改用同步命令制造「Dart 缓存落后于 mpv」的确定性前提；(b) 是否落地 `removeById` 的读改走 `getPropertyAsync`（FLKE-04）；(c) 复现与证据的采集方式。
  - `removeById` 的产品加固若做，属纯 Dart 读路径改动，只增不破。

**被依赖（硬 / 软）**: Phase 32（软）、34（软）、35、36。

**Plans**: 5/5 plans complete（31-05 于 2026-12-11 经批准推送完成取证：run 48589215323 attempt=1 全绿，`evidence/ci/ci-runs.txt` 已提交）

Plans:
**Wave 1**
- [x] 31-01-PLAN.md — FLKE-03 社区 sweep 台账（检索日期、来源分级、执行日增量复查）+ 闸门 A（D1 屏障写法 / D2 occupier / D4 证据通道 / D5 文件布局 / D6 循环目标；S1 / S2 两项范围裁定：六目标 CI 以 native-verify 为准、其它测试文件的同类断言不在本阶段审计）+ 闸门 B（D3：H2 加固或 H0 只改文档 + CHANGELOG 新版本节还是修订已发布文本）——两个阻塞式检查点，产品代码零改动 (FLKE-03)

**Wave 2** *(依赖 31-01 的裁定)*
- [x] 31-02-PLAN.md — Tracer：原用例按 D1 裁定改写并引 mpv 源码（同步读先于突发 / 突发先于读两种次序都成立）+ occupier 调度探针（硬断言只落在第一读）；回复屏障回归 + 自然交错直方图（只记录）(FLKE-01, FLKE-02)

**Wave 3** *(依赖 31-02)*
- [x] 31-03-PLAN.md — FLKE-04：按 D3 落地 H2（`removeById` 快照读改为有序、TDD、真实 libmpv 证明）或 H0（只补文档 + 残留风险记录）；dartdoc / README / CHANGELOG 措辞与全套件门；`api_freeze_test.dart` 只跑不改 (FLKE-04)

**Wave 4** *(依赖 31-03)*
- [x] 31-04-PLAN.md — 全套件门 + 本机连续 100 次零失败退出码台账（只追加）+ 推送闸门（阻塞式检查点：用户按审阅的尖端 sha 批准推送或暂缓）(FLKE-05)

**Wave 5** *(依赖 31-04 的批准)*
- [x] 31-05-PLAN.md — 推送批准的分支尖端、只派发一次 `native-verify.yml`、只读一次结论：六目标一次全绿入账，两条 macOS 腿的 FLKE-PROBE 证据逐字入账；不 rerun (FLKE-02, FLKE-05) **〔执行记录：2026-12-10 RULING PUSH = hold，31-05 按 stop-and-report 停下（零对外动作）；2026-12-11 用户批准 `approved @f4b8f44`（提交 `9c74e55`）后重走前置断言并执行：快进推送 `886bb35..9c74e55` 一次、派发 `native-verify.yml` 一次——run 48589215323，attempt=1、conclusion=success、12 个 job 全部 success（六个 Dart 测试腿全绿、无 rerun）；台账 `evidence/ci/ci-runs.txt`（提交 `1d3c017` + `4bca24f`）逐字记录两条 macOS 腿的 `flke-probe-1`（`"pre":20,"total":20`）与六条腿全部 FLKE-PROBE 摘录及 `verify=` / `remote=` 只读对账〕**

### Phase 32: LIFE C-#5 `Mpv.dispose()` 异步拆除

**Goal**: `Mpv.dispose()` 中不定长度的 core 拆除（`mpv_terminate_destroy`，`packages/mpv_kit/lib/src/core/mpv.dart`）不再长时间占用创建它的 isolate（平台线程）：变体由三平台真实 libmpv 的分段实测数据裁定（libmpv `quit` → `MPV_EVENT_SHUTDOWN` 握手 / 一次性 helper isolate / 有界等待），「dispose 期间平台线程最长连续阻塞时间」以数值验收，关闭次序保持或被故障注入逐步重新证明，既有同步 `dispose()` 契约不变。

**Depends on**: Phase 31

**Requirements**: LIFE-01, LIFE-02, LIFE-03, LIFE-04, LIFE-05, LIFE-06

**Success Criteria** (what must be TRUE):
  1. 三平台真实 libmpv 上 `Mpv.dispose()` 各段耗时（`quit` → `MPV_EVENT_SHUTDOWN` → `mpv_terminate_destroy`、流桥 `shutdown()`、各 join）分段实测并落盘；变体在「libmpv 握手 / 一次性 helper isolate / 有界等待」之间的裁定可追溯到这组数据；CONCERNS #5 与 pending todo 的「最坏 30 s」定性同步修正为与源码一致（30 s 是「stop 到 idle」及跳过流桥 shutdown 的拆除上界；无上界点为 `mpv_wait_async_requests` / join / `cancel_open`）。
  2. dispose 期间平台线程最长连续阻塞时间有实测数值，且不高于 LIFE-01 实测后确定并记录的目标值；不定长度的 core 拆除不再占用创建它的 isolate。
  3. 关闭次序（`_disposed` → 子客户端 → null wakeup → 每座流桥 `shutdown()` → `terminate_destroy` → 关闭 `NativeCallable`）保持，或用故障注入逐步重新证明；golden 复验无非预期变动（本地门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）。
  4. 迟到 wakeup、卡住的 demuxer、Dart 流协议源、延迟的 dispose hook 四类场景在拆除期不崩溃、不卡死、有界返回（故障注入测试证明）。
  5. 既有同步 `dispose()` 契约不变（API-freeze 反射测试对既有签名零变化）；新增返回 `Future` 的异步拆除入口（名称阶段内定稿）从 barrel 导出、有 `///` 文档与 CHANGELOG 条目；若采用有界等待，另有显式等待 core 完全释放的入口并写入文档。

**验证分层**: 分段耗时与阻塞数值在三平台真实 libmpv 实测（hosted CI 的 macOS / Windows / Linux job + 本机 Windows x64）；故障注入为 `dart test`（`packages/mpv_kit`，含 `-t lifecycle --run-skipped`）；API 冻结为 api_freeze 反射测试；golden 为本地门禁。

**Research flag**: **需要 `--research-phase`**——变体未定（SUMMARY X1）；跨 isolate 能力（地址传递、helper 内重新 `DynamicLibrary.open`、helper 卡住时的处置）UNVERIFIED；Dart 的 `NativeCallable` / `Isolate.run` 语义只有 CLAIMED。本阶段的 sweep 查询：mpv issue tracker 中 `mpv_terminate_destroy` / `mpv_wait_event` 挂起与崩溃的报告；Dart SDK 中 `NativeCallable` 在 isolate 关闭后被调用、`NativeFinalizer` 生命周期的 issue；其他 libmpv binding（media_kit、python-mpv、libmpv-rs、mpv.js）的拆除模式。

**阶段注意**:
  - **外科修复许可范围**：本阶段触及保护面（`Mpv` / `Player` 的 dispose 生命周期在 golden 冻结内）。架构与状态机不变；每项改动配故障测试 + golden 重新验证；`RenderBackend` 与 render context 的拆除先后不动——只把 `mpv_terminate_destroy` 这一步移出平台线程。
  - 对 Phase 31 是软依赖（无代码耦合，推荐顺序在前）；`Depends on` 列出它是为了固定推荐顺序。
  - 第一步必须是 LIFE-01 的分段实测（数据先于裁定）；验收指标是「平台线程最长连续阻塞时间」数值——「dispose 变成了 Future」不是可观测证据。
  - 异步拆除的起点必须晚于「全部 dispose hook 完成」屏障（与 Phase 33 联合验收）；helper 必须有界等待与可见上报；不用 `NativeFinalizer` 兜底。
  - `MpvLibrary.open` 的缓存是 Dart static（每 isolate 一份，只保证库只映射一次）——若选用 helper isolate，必须显式传入 `MpvLibrary.resolvedPath`（SUMMARY X8）；helper 必须是一次性的，不得留作长期 isolate。
  - 阶段级待裁定【需用户决定】：是否采用有界等待、上界取值，以及采用后 `Player.dispose()` 完成时 core 可能尚未消失所需的显式 API（如 `coreDisposed`）与文档。

**被依赖（硬 / 软）**: Phase 33（硬）、34（硬）、35、36。

**Plans**: 6/6 plans complete（32-01 complete；32-02 按 Plan A 关闭——hosted 探针腿并入 32-06 单次派发（75eb746）；32-03 complete——四条 RULING 落盘（用户逐字委托，2026-12-12）；32-04 complete——按 RULING 行落地 v1+v3 载体实现：mpv.dart 序言/尾声拆分 + `disposeAsync`/`coreDisposed` + F1 泵停转原语 + 阻塞数值门由红转绿 + api_freeze 只增 + LIFE-05/06 文档三处修正，LIFE-05/06 Complete；32-05 complete——dispose 期故障注入组五用例全绿（四场景 + v1 重证分支）+ golden 门禁复验 ALL rc=0 + sha256 全 OK + 全套件与 soak 绿，LIFE-03/04 Complete；32-06 complete（红腿诚实收口）——闸门 C 用户批准「approved 8315091」（e0715fb）→ 快进推送 9c74e55..e0715fb + 唯一一次派发 run 48805988907（attempt=1，conclusion=failure，零 rerun）：Linux ×2 Dart 全绿（阻塞门 idle 1251/796µs、busy 30102/30273µs ≤ 90000µs；探针 14 行/腿 + 各 2 C5-FINDING）、macos-15 慢腿失守（busy Actual 108780µs vs 90000µs——caveat 设计兑现的第一条新裁定数据）、macos-15-intel brew setup 红（零 Dart）、windows ×2 原生 DLL_NOT_FOUND 0xc0000135 红（零 Dart，runner-infra 类）、hwdec-samples ECONNRESET；台账 53 行逐字证据 + 5 leg-red 本地在案；LIFE-01/02 保持 Pending——达成裁定与修复回路交用户；修复回路已执行（T-BLOCK 重定 200000×25 落地 + 闸门 C 重走批准 @05e3f9e + 后续派发 run 48841230651：首批 macOS 阻塞数据点 idle 1735µs / busy 34850µs PASS + linux ×2 全绿 + infra 红两类如实记账，台账两段 145 行）→ **用户达成裁定「a」（2026-12-12）：LIFE-01/02 achieved-on-3-of-6-legs**——RULING LIFE-EVIDENCE 落盘 §C、REQUIREMENTS Complete + 注记（Windows ×2 / macOS-15 infra 未取证，补齐 = runners 恢复后的后续派发；.github 修复选项属保护面交用户）；LIFE-01..06 全部 Complete，阶段就绪进 verify-work）

Plans:
- [x] 32-01-PLAN.md — LIFE-01 七段探针（dispose_probe_test.dart + 双口径 C5-PROBE 行）与本地 Windows 采集（数据先于裁定） **〔执行记录（2026-12-11/12，rescope 后 reproduce-first 版）：Task 1 F2 子进程复现矩阵一次通过（5/5 细胞 exit 0，`evidence/probe-2026-12-11/f2-matrix.log` 本地）；Task 2 分类 `- F2-CLASS: (b) factor=inprocess-bare-residual-terminate-sequencing`（f1–f5 全干净，排除法锁定探针装配因子）；Task 3 (b) 分支落 `- F2-ESCALATE: not-required` 无用户轮次；Task 4 十段探针重构为子进程逐场景 harness + 采集——首次采集在 `I-helper:idle`（exit 3 abort）停下汇报，用户裁定（2026-12-12）授权仪器级重排 + 一次全新采集：14/16 细胞测得数值（≥12 行门过），`I-helper:idle` 同签名复现（可复现）+ `I-helper:busy` 挂死 120 s kill——`- F3: helper-isolate-terminate-abort …` 入 32-DECISIONS §F3，V2 承载在本机被实测否定，D1 菜单数据边界已收窄；提交 0518656 / 5bdd100 / c25a62f；两份采集日志本地不提交〕**
- [x] 32-02-PLAN.md — 推送闸门 A + 单次 native-verify 派发，六腿探针 C5-PROBE 台账（本地不提交） **〔执行记录（2026-12-12）：Task 1 推送闸门 A 完整呈报于闸门时尖端 9718fc8（待推送 20 提交：31 收尾 5 + 32 规划 11 全 `.planning/`，32-01 执行 4——触及 `packages/` 的仅两个探针 test 提交，逐文件列明；零 native/tools/.github/产品 lib 路径；证据预检干净；本地门禁实测 analyzer 干净 + f2 矩阵 5/5 全绿）——呈报发现探针测试文件是默认套件成员且无跳过守卫，F3 的 I-helper 确定性失败使 Windows 两腿大概率红（macOS/Linux 按 A1/A6 未实测），一次性派发不可重跑；用户裁定 **hold**（「先修探针再推」）→ `- RULING PUSH: hold | date=2026-12-12` 落盘 §A 并过 Task 1 验证门（exit 0）；零推送、零派发、零对外动作。重入路径：32-01 修订（I-helper 细胞 → 记录性发现语义，套件全腿通过、F3 保持逐腿数据）→ 新尖端重走推送闸门（批准永不跨尖端携带）→ Task 2 按原文执行（attempt=1 纪律不变）。32-02-SUMMARY status: halted；LIFE-01 保持 Pending〕**
- [x] 32-03-PLAN.md — 阶段裁定闸门：D1 变体 / D2 有界等待与显式 API / D3 命名 / T-BLOCK 阻塞目标（blocking-human，由 LIFE-01 数据驱动）+ VALIDATION 回填 **〔执行记录（2026-12-12）：Task 1 §B 数据基础 + 余量标注菜单（d033b8d——机制事实 F1 平台无关 / F2-CLASS (b) / F3 = V2 REFUTED + 本机十六细胞数值表逐行溯源 run1.log / run2-amendment.log 本地日志 + ×10 余量策略与 macos-linux-unmeasured caveat）；Task 2 阻塞检查点逐条呈报后用户逐字委托「全都选择你推荐的吧」——四条 RULING 落盘（f9c63df）：D1=v1+v3 / D2 bounded-wait=adopt bound=120000us api=coreDisposed / D3 name=disposeAsync / T-BLOCK blockTargetUs=90000 factor=10 caveat=macos-linux-unmeasured（v2-fixable-factor-retest 与 other-mechanism-needs-replan 未选——32-04 按裁定开工；无答复时的自动推进请求被执行器按 gate 语义拒绝，留档 §B）；Task 3 VALIDATION 回填（c71f08a）：LIFE-01 green（本机）+ 目标值行 blockTargetUs=90000us factor=10（v1+v3 口径 = quit + 残余段；断言位置 32-04 mpv_test.dart 阻塞门用例 + 32-06 六腿托管断言）+ Phase gate 单次派发表述；零产品代码改动、零推送、零派发；LIFE-01/02 保持 Pending 待 32-06 证据 **〔Amendment（2026-12-12，fix cycle）：红腿 run 48805988907 的 macOS 数据点（108780µs，1.21× 越行 90000×10）触发 T-BLOCK 越行重定——`- RULING T-BLOCK (re-target): blockTargetUs=200000us factor=25`（用户逐字「解决问题」；d137322；最后一条生效，历史行保留）→ 本计划 VALIDATION 回填同步至 re-target 值（4abc971，VALIDATION 内 90000 引用清零）→ 32-04 Task 6 常量 `_blockTargetUs=200000` 落地（588e25e，本机复验 idle 1756µs / busy 36370µs 远低于目标）；下一步 = 重走闸门 C + 新派发〕**
- [x] 32-04-PLAN.md — 变体实现：mpv.dart 序言/尾声拆分 + 异步入口（api_freeze 只增）、player.dart 换载体（hook 屏障不动）、LIFE-02 阻塞数值门、LIFE-05 三件套与 LIFE-06 定性修正 **〔执行记录（2026-12-11/12）：Task 1 红→绿（`45e11d2`）——RED 证据 = `disposeAsync`/`coreDisposed`/`disposePlatformBlockUsForTesting` 编译期不存在（p32-04-red.log 原样留档；机器分类器未跑——无 Dart adapter，沿 31-03 先例）；GREEN = dispose() 逐字拆分为 `_disposePrologue`/`_disposeEpilogue`（六步次序字节保持），新入口 `disposeAsync()` 按 D1=v1+v3 落地：临时 watch 子客户端收 `MPV_EVENT_SHUTDOWN`（A6 契约）、quit 经 bindings 表直发、SHUTDOWN 等待以 D2 bound（120000µs）封顶、残余 terminate 留平台线程（数值门覆盖），`coreDisposed` 显式有界等待 + future.ignore 纪律，F1 泵停转原语 `pumpStoppedForTesting` 与 D4 最小观测口 `disposePlatformBlockUsForTesting` 以同库扩展成员落地（`_seams` 单行字面量无法在零删除 diff 下插入——deviation 记 WINDOWS.md #7，裁定名逐字节保留，api_freeze 以 `_extensionSeamsPhase32` 只增登记）；Task 2（`f9cda32`）：player.dart 第 5 步唯一修改点换 `await mpv.disposeAsync()`（「hooks stay first」逐字保留），busy 用例（loop-file=inf lavfi、core-idle 事件驱动收敛）入 C5 组，全套件绿 + c5-block-1 idle/busy 两行（2149µs/33154µs ≤ 90000）；Task 3（`7f00c5f`）：CHANGELOG `## 0.1.10` 只增条目、README dispose 段、CONCERNS #5/§Synchronous dispose/流桥次序节三处源码一致修正（fixed 处置 + 修复提交号）、todo Problem 重写 + kMaxBackoff 修正 + FIX-NOTE 标记行、SUMMARY X7 实测标注；授权插播（用户加急「你得解决这个问题！！！」，编排者定因）：`_set_error_mode(_OUT_TO_STDERR)` 释放 CRT 断言阀进三个 libmpv 加载入口（88cff4b）——I-helper:idle 首次捕获 `ta.c:291 canary` 断言原文、无对话框阻塞、run3-amendment.log 本地在案；golden 本机门禁复验 ALL rc=0 + sha256 全 OK；LIFE-05/06 标 Complete，LIFE-02/03 因 32-05/32-06 同 ID 共享保持 Pending〕**
- [x] 32-05-PLAN.md — dispose 期故障注入组（LIFE-04 四场景 + v1 重证分支）+ golden 本机门禁复验 + 全套件与 lifecycle soak **〔执行记录（2026-12-11）：Task 1（`1300a3d`）——新 group `dispose-period teardown faults (real libmpv)` 五用例全绿：迟到 carrier-window wakeup（unawaited disposeAsync 后同一同步段 bindings.wakeup 直注，序言已跑完句柄必然存活、零等待凑时机；防线 client.c:380-384 + mpv.dart:744-747 `_disposed` 短路）、卡死 demuxer（blockReads 源 + loadfile 后立即 dispose，桥 shutdown 放行 patch 0006:46-49/:257）、在途 read 迟到缓冲丢弃（新增 `_InFlightReadSource`，dispose 后补全数据，`stream_bridge.dart` 的 `if (_shutdown) return;` 写护栏实证）、挂起 hook 屏障（挂起期间 isDisposed 假——Phase 33 联合验收点固化；位置事件释放，零定时等待）、v1 重证（await 全程 + coreDisposed + 二次调用零二次 destroy）；RULING D1=v1+v3 含 v1 → 重证分支启用，逐步记录：quit 提前→用例一、SHUTDOWN 经 watch 客户端→用例五、残余 terminate→既有 C5 数值门；用量防护门保持 HEAD 基线（delayed=2/Timer=0/retry=0/_waitFor=15/per-test Timeout=0）；Rule 2 deviation：崩溃对话框缓解阀（SetErrorMode + _set_error_mode，WINDOWS #8 先例延伸）装进该入口 main()——WINDOWS #9；Rule 3 deviation：golden-run1.log 两段输出落盘序与验证门 tail 检查互斥，按 [sha256][run_all] 合成、两段逐字原样零重跑——WINDOWS #10；Task 2 零提交（门禁任务）：run_all.sh 13 套件 ALL rc=0 + sha256sum -c 全 15 行 OK（evidence/golden-2026-12-11/ 本地不提交、忽略规则零改动）+ 全套件 +250 ~2 全绿 + soak 00:09 +1 绿；dart format 对既有行的 42 行重排 churn 经 `-w` diff 核对零语义变化；LIFE-03/04 标 Complete〕**
- [x] 32-06-PLAN.md — 推送闸门 C + 唯一一次 native-verify 派发，六腿 c5-block-1 阻塞数值与探针证据台账 **〔执行记录（2026-12-11/12，红腿诚实收口）：Task 1 闸门呈报于 8315091（37 提交逐文件：触及 `packages/` 的 8 个提交逐文件列明，保护面 native/tools/.github/mpv_kit_video/mpv_kit_libs 零路径零 diff vs 5fa95f7，证据预检干净，5 项 Phase 32 之前的未跟踪残留如实呈报并原样保留）→ 用户原文「approved 8315091」→ `- RULING PUSH: approved @83150915a3e35270d98551a593ed66bdc53ad460 | date=2026-12-12` 落盘 §C（e0715fb），Task 1 验证门 PASS；Task 2 前置断言全绿（批准 sha 祖先、其后唯一提交只触及 .planning/、分支==refspec==HEAD、产品树零已跟踪改动）→ 快进推送 9c74e55..e0715fb 一次 → `gh workflow run native-verify.yml` 一次 → run 48805988907（headSha==T 核验，attempt=1，dispatched=2026-12-11T14:46:28Z）→ conclusion=failure：linux ×2 success（阻塞门 idle 1251/796µs、busy 30102/30273µs ≤ 90000µs PASS；探针 14 行/腿 + 各 2 C5-FINDING）、macos (macos-15) failure 仅阻塞门（busy Expected ≤ 90000 / Actual <108780>，1.21× 超 ×10 因子——caveat=macos-linux-unmeasured 设计兑现的第一条新裁定数据，慢 runner 类；249 通过/1 失败/2 跳过；首批 macOS F3 数据点：I-helper:idle crash -6 SIGABRT、I-helper:busy crash 1——V2 承载 macOS 亦崩）、macos-15-intel failure 于 brew setup（python@3.15 link exit 1，Dart 未到达——呈报阶段的「同门失败」初诊经日志只读核验后修正）、windows ×2 failure 于原生测试（mpv_kit_native_tests 8/21 套件 exit 0xc0000135 STATUS_DLL_NOT_FOUND，Ok 10/Skipped 3，构建成功、测试 exe 缺依赖 DLL——runner-infra 类：31 同 workflow 绿、本阶段零触及 native/；.github 修复选项属保护面交用户）、hwdec-samples failure 于 FinalizeArtifact ECONNRESET（上传瞬时）、integration-test skipped；台账 evidence/ci/ci-runs.txt（本地不提交，72 行 = 头行 conclusion=failure + 11 job 行 + 5 leg-red 失败原文 + 53 行逐字证据 + verify=/remote= 对账 fresh ls-remote 一致）；Task 2 验证门按红腿设计失败于 conclusion=success 子句（其余防护子句全过）；零 rerun、零重推、零 blockTargetUs 改动；LIFE-01/02 保持 Pending，达成裁定交用户——待决：T-BLOCK 重定目标（以 108780µs 为基准）→ 重走闸门 C → 新派发（attempt=1 纪律对新 run 重置）〕** **〔修复回路执行记录（2026-12-12，Task 1B/2B）：T-BLOCK 重定落盘（d137322：`blockTargetUs=200000us factor=25`，用户授权「解决问题」）+ 常量落地（588e25e：`_blockTargetUs=200000`，本机 idle 1756µs / busy 36370µs 绿）+ VALIDATION 回填（4abc971）→ 闸门 C 重走呈报于 05e3f9e（8 提交，唯一产品提交 = 测试常量；三道本地门禁：analyzer 干净 + f2 矩阵 5/5 + 组合运行引用已记录 run3-tblock.log 不重跑采集）→ 用户原文「approved 05e3f9e（批准推送）」→ 重走裁定行落盘（e6c0a39，历史行保留最后一条生效）→ 快进推送 e0715fb..e6c0a39 一次 → 授权后续派发一次 → run 48841230651（headSha==T 核验，attempt=1，dispatched=17:53:27Z）→ conclusion=failure：**macos-15-intel success——首批 macOS 阻塞数据点落地（idle 1735µs / busy 34850µs ≤ 200000µs PASS；brew 自愈）**、linux ×2 success（981/858µs、30579/29764µs PASS；探针 14 行/腿 + 各 2 C5-FINDING——macOS F3 同签名复现）、macos (macos-15) cancelled（steps=0、runner_name 空——WINDOWS #4/#5 infra 取消签名复现，零 Dart）、windows ×2 failure（DLL_NOT_FOUND 0xc0000135 8/21 套件**确定性复现**——runner-image 漂移类：31 的 run 48589215323 两天前同 workflow 全绿；零 Dart）、hwdec-samples success（ECONNRESET 未复现）；macOS busy 两 run 差一个量级（34850 vs 108780）= runner 波动实证，两值均在新目标内；台账追加 `# follow-up dispatch` 段（purpose=plan-a-follow-up attempt=1，红腿段原样保留，合计 145 行）；零 rerun、零重推；LIFE-01/02 保持 Pending——达成裁定与两类 infra 红的保护面 .github 修复选项交用户〕** **〔达成裁定（2026-12-12，用户原文「a」accept current evidence）：`- RULING LIFE-EVIDENCE: achieved-on-3-of-6-legs … | date=2026-12-12` 落盘 §C——LIFE-01/LIFE-02 裁定达成于三腿（Linux ×2 + macos-15-intel 全量数据 under targetUs=200000：阻塞门 981/30579、858/29764、1735/34850µs 全 PASS）；Windows ×2 与 macOS-15 记为 INFRA-UNMEASURED（runner 镜像 DLL 漂移 + infra 取消，先例签名 WINDOWS #11/#12）；补齐路径 = runners 恢复后的后续派发（不属本阶段范围）；REQUIREMENTS LIFE-01/02 标 Complete（`- [x]` + 注记 + traceability `Complete (32-06; 3/6 legs …)`）；LIFE-01..06 全部 Complete——阶段就绪进 /gsd:verify-work〕**

### Phase 33: LIFE C-#6 method channel 陈旧句柄守卫

**Goal**: 经 method channel 传递的 mpv 句柄地址与 9 个符号地址在被解引用那一刻可证明有效：`MpvVideoController.create` 在途期间持有 lease，「create 在途期间 dispose」成为有类型的失败且 native 侧零解引用，三平台插件统一拒绝零句柄，dispose / hot restart 后的陈旧句柄走有类型的拒绝路径——架构与状态机不变，通道契约只增。

**Depends on**: Phase 32

**Requirements**: LIFE-07, LIFE-08, LIFE-09, LIFE-10

**Success Criteria** (what must be TRUE):
  1. `MpvVideoController.create` 继续经通道传句柄地址，发出前 acquire lease、回包或回滚后 release；`Mpv.dispose()`（含公开的 `player.mpv.dispose()` 路径）在 lease 未清零时按拆除契约处理；「create 在途期间 dispose」是有类型的失败且 native 侧零解引用（故障测试证明）；与 Phase 32 联合验收——全部 dispose hook 完成的屏障先于异步拆除的起点。
  2. 三平台插件统一拒绝零句柄并返回 `bad_args`（Windows 当前缺失的检查已补上）；对未知 / 陈旧 id 的 `dispose` 是干净的 no-op。
  3. 模拟热重启后，旧 isolate 发出的在途 `create` 被有类型地拒绝：不产生纹理、零解引用（故障测试证明）。
  4. 每项触及保护面的改动均配故障测试 + golden 重新验证（本地门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）；架构与状态机不变；通道契约只增；API-freeze 反射测试对既有签名零变化。

**验证分层**: 真实插件 integration test（三平台 CI runner，无 mock channel）；Dart 侧 lease 记账为 `dart test`（`mpv_kit` 与 `mpv_kit_video`）；零句柄防线在三平台插件入口（windows / linux / macos）各有真实测试；golden 为本地门禁。

**Research flag**: **需要 `--research-phase`**——线格式与错误码未定稿（须与 `video_controller.dart:194-213` 的严格协议校验对齐）；Flutter engine 对热重启的处理、`NativeFinalizer` 生命周期、Windows `EncodableValue` 的 int64 解码均未取证。本阶段的 sweep 查询：Flutter engine 关于热重启与原生资源泄漏的 issue。

**阶段注意**:
  - **用户裁定（2026-12-04，不重开）**：保留通道句柄地址 + lease 守卫，**不改为不透明 id 注册表**——插件不链接 libmpv，没有 native 侧能把 id 解析回 `mpv_handle*`（`src/mpv_api.h`）。`research/SUMMARY.md`「Phase 3」Delivers 里的「带 per-isolate epoch 的不透明 id」是研究建议，已被该裁定取代；规划时以本节与 REQUIREMENTS LIFE-07..10 为准。
  - **外科修复许可范围**：native 插件 `Create` / `instances_` 与三平台插件入口在保护面内；只做缺陷级外科改动，每项配故障测试 + golden 重新验证。
  - **热重启孤儿 core（用户 2026-12-04 裁定，不重开）**：先复现 → 定性 → 确认是缺陷才做最小外科修复，否则记为已知限制。「孤儿 core 的 `wakeup_cb` 指向已死 isolate」目前只是未验证假设（SUMMARY X9），确认前不登记为缺陷；清扫会触及插件 dispose 路径（保护面），因此只在确认缺陷后、在外科许可内进行。
  - 热重启后旧 core 是泄漏而非释放，地址指向孤儿 core 的有效内存；真实风险是每次重启泄漏一整套（已记 wontfix）、旧 isolate 已发出未处理的 `create`、以及上述未验证假设。
  - lease 记账独立成文件（生命周期原语），方法名阶段内定稿；不用 `NativeFinalizer` 兜底。

**被依赖（硬 / 软）**: Phase 34（软）、35、36。

**Plans**: 7/7 plans complete

Plans:
- [x] 33-01-PLAN.md — Dart lease 原语（handle_lease.dart + barrel 只增导出）+ create 两点 + dispose 两入口检查点 + D1-D5 planner 定稿落盘 33-DECISIONS §A（LIFE-07 实现）
- [x] 33-02-PLAN.md — 受控回包出口 1-5 覆盖 + mpv 层 dispose × 租约矩阵 + Player 级联合验收固化（LIFE-07 单元故障测试）
- [x] 33-03-PLAN.md — Windows 零句柄 bad_args 补齐（ToInt 归一后、cast 前）+ 三平台 dispose 豁免 + 契约注释只增（LIFE-08 native） **〔执行记录（2026-12-12）：Task 1（5321793）——Windows 零句柄守卫落 :327 后/:328 前（ToInt@44 < 守卫@331 < cast@355，bad_args "symbols/handle" 逐字同文恰 2 处，D4 行提取核对）+ dispose 豁免（闸门内仅 dispose → Success）+ 文件头契约注释只增 + `flutter build windows --debug` BUILD OK（日志 .planning/tmp 本地）；Task 2（4217317）——Linux/macOS 闸门同形豁免（respond_success=5、isEqualToString:@"dispose"=2、no_texture 三平台保持 1、既有零检查与 dispose 主体零触碰）+ 契约注释只增；mpv_api.h 对 7fcc4ed 零 diff；Rule 3 deviation：Task 2 验证门的 Windows 防护锚点由字面 7fcc4ed 修正为 Task 1 提交 5321793（字面命令在 Task 1 落地后永不满足，fails_when 意图为「相对 Task 1 完成态零 diff」）——WINDOWS.md #13；诚实边界：本计划是结构层，行为与 Linux/macOS 编译证明在 33-04/33-07；LIFE-08 保持 Pending（共享 ID 门：33-04/33-07 同声明）〕**
- [x] 33-04-PLAN.md — 真实插件 integration（零句柄 / dispose no-op / 序列模拟）+ native-verify.yml 三平台加行 A2（LIFE-08/09 行为证明）
- [x] 33-05-PLAN.md — X9 孤儿核复现仪器（helper isolate 子进程 + 记录契约）+ 定性裁定检查点（checkpoint:decision）
- [x] 33-06-PLAN.md — 通道契约文档（CHANGELOG ×2 / README / CONCERNS C-#6 收口 / VALIDATION 回填）+ golden / 全套件 / api_freeze / soak 门禁（LIFE-10） **〔执行记录（2026-12-12）：Task 1（941820e，六文件 +131/-1）——mpv_kit_video CHANGELOG 新建 0.1.10 节三条（三平台零句柄 bad_args "symbols/handle" 统一 / dispose 未知陈旧 id 干净 no-op 且豁免仅限 dispose / 契约注释只增零新线码）+ mpv_kit CHANGELOG 0.1.10 追加生命周期面一条（create lease 跨通道往返、dispose 两入口 D3 语义、在途被拆 create 落回 typed StateError + 纹理回滚）——两包相对 7fcc4ed 删除行计数 0；README 两句小改（mpv_kit 租约语义句 / mpv_kit_video no-op 语义句——「有则一句」分支）；CONCERNS 行 #6 filed → fixed (Phase 33) 双防线定性 + 六修复提交号 18a322b/8136e9e/02d7944/5321793/4217317/6bb69b9（todo sketch 逐字兑现）；VALIDATION 六行回填 + 环境列 two-shard 对齐（RULING HOSTED-LEGS）+ 32-06 LIFE-EVIDENCE 先例行 + Manual-Only 行对齐，LIFE-10 先标 pending(本机门禁)；Task 2（门禁零入库；LIFE-10 回填 bb71a06）——golden run_all.sh 13 套件 ALL rc=0 + sha256 -c 全 15 OK（evidence/golden-2026-12-12/ 本地不提交）+ mpv_kit 全套件 +260 ~2 全绿（api_freeze 零变化在内）+ mpv_kit_video +91 全绿 + lifecycle soak +1 绿；两 verify 门 verbatim 全链通过（DOCS OK / TASK2 VERIFY: ALL GATES GREEN）；Rule 3 deviation ×2：golden 日志两段落盘序与 verify tail 检查互斥按 [sha256][run_all] 序重跑收口（两跑均绿，32-05 WINDOWS #10 同款矛盾的变体解法）+ LIFE-10 落盘后回填以独立小提交落地；Rule 2 deviation：Manual-Only 行「六 Dart 腿」→ two-shard 枚举；LIFE-10 Complete，LIFE-08/09 保持 Pending（共享 ID 门 33-07）〕**
- [x] 33-07-PLAN.md — 推送闸门（checkpoint:human）+ 唯一一次 native-verify 派发 + 三平台与六腿证据台账 **〔执行记录（2026-12-12）：推送闸门批准（用户原话「approved 6080ba7（推荐）」，RULING PUSH @6080ba7 落盘 §B + be649bd，TASK1 GATE OK）→ 快进推送 e6c0a39..be649bd（保护面审计全绿：native//tools/ 零改动、.github 恰 33-04 两腿加行）→ 唯一一次派发 run 48962727631（attempt=1，conclusion=failure）：linux ×2 Dart 绿（LIFE-07 租约 8 行 = 2 腿 × 4 scenario）、macos-15 首次绿（4 行红利记录不门禁 pending(GAP-H2)）、windows ×2 原生 render_vk smoke 8/21 套件 0xc0000135 红（WINDOWS #11/#12 复发，Dart 未达）、macos-15-intel brew 红、integration-test 跳过（stale-handle 托管行 = 0）——台账 49 行本地在案（leg-red ×2 + gaph2-datapoint ×1 + 对账相等 be649bd）；零 rerun/重推/workflow 改动；**达成裁定（2026-12-12，用户原话「推荐」）**：RULING LIFE-ATTAIN: a（LIFE-07/08/09 Complete with hosted-pending annotations，32 期 LIFE-01/02「a」先例）+ RULING INFRA: defer（windows 0xc0000135 第三次 + macos GAP-H2 shard 恢复归未来授权变更，WINDOWS #14 在档）；X9 托管对照数据点已注记 CONCERNS 已知限制与 research SUMMARY（f91f64a）〕**

### Phase 34: THMB 播放列表缩略图

**Goal**: Flutter 应用能直接为播放列表取到缩略图——按需单条与整表预生成：`mpv_kit` 提供纯 Dart 引擎（独立 headless `Mpv` 后台解码到时间点、在帧离开 mpv 之前缩放、LRU 缓存、并发上限、可取消），`mpv_kit_video` 提供 `ui.Image` / `ImageProvider` 与现成 widget 的便捷层；零新增依赖，整表预生成不推高进程峰值、不影响主播放丢帧。

**Depends on**: Phase 31, Phase 32, Phase 33

**Requirements**: THMB-01, THMB-02, THMB-03, THMB-04, THMB-05, THMB-06, THMB-07, THMB-08, THMB-09, THMB-10

**Success Criteria** (what must be TRUE):
  1. 三平台真实 bundle spike 作为本阶段的第一个目标完成，结论固化为测试：`vf=scale` 在 `vo=null` 下是否作用于 `screenshot-raw` 帧、目标帧就绪判据、`rgba` alpha 字节、负 stride、`--access-references=no` 的效果、竖拍旋转、HDR 是否偏色；若 `vf=scale` 被证伪，走回退分支（全尺寸 `rgba` + `instantiateCodec(targetWidth:, targetHeight:)`）并留下裁定记录。
  2. 应用调用引擎（URI + 时间点 + 目标尺寸）得到保宽高比 fit-in-box、在 mpv 内缩小的 `MpvScreenshot`（`rgba`）；按需单条取图永不抛，失败返回类型化失败态；引擎用独立 headless `Mpv`（`vo=null` / `ao=null` / `hwdec=no`），不经播放中的 `Player` 或其子客户端；`Player.screenshot()` 新增可选 `format` 参数（只增不破）并修正文档（`bgr0` 填充字节未定义，不能直接当预乘 BGRA 使用）。
  3. 应用可对整表预生成并订阅进度流 `{completed, total, failed}`；单条失败（audio-only、无视频轨、图片、网络流、不可 seek、损坏 / DRM）不影响其余条目，DRM 只产生失败态、不新增任何解密组件；并发上限默认 1（可配）、取消与超时生效、公平性为「可见区按需 > 光标附近预生成 > 其余」。
  4. 整表预生成期间进程峰值增量与主播放丢帧计数不升（数值写入验收）；内存 LRU 按字节预算、同键在途去重、文件变化失效，缓存键不含 `MpvPlaylistEntry.id`、不做磁盘缓存；成功 / `MpvException` / 超时取消 / 父级 `Player` 关闭四条路径后存活后台实例计数为 0。
  5. `mpv_kit_video` 便捷层可用：`ui.Image` 转换、`ImageProvider` 与现成 widget（跟随 `playlistEvents`，构造零副作用、`start()` 才启动），只用 Flutter 3.38.0 已证明存在的 `dart:ui` API；example 的 `PlaylistSection` 接入缩略图。

**验证分层**: `thumbnail_test.dart` 真实 libmpv 测试在三平台 CI runner——`screenshot-raw`（显式 `video` flag + `rgba`）、`--start`、seek、`--access-references=no` 逐条在真实 v0.42.0 bundle 上实测，mock 不能替代；内存峰值增量与主播放丢帧数值在 Windows 真机；便捷层为 `flutter test` + example `PlaylistSection` 人工验证。

**Research flag**: **需要 `--research-phase`**——前提未实测项最多；**第一个目标必须是三平台真实 bundle spike（THMB-01）**，它决定整条管线的形状。本阶段的 sweep 查询：thumbfast 的 issue #154、#163（目前仅见于搜索摘要，CLAIMED）；mpv 上游关于 `screenshot-raw` / `vo=null` 的 issue；Jellyfin / Plex 的选帧惯例；ffmpeg / ffmpegthumbnailer 的默认取帧比例。

**阶段注意**:
  - **用户裁定（2026-12-04，不重开）**：范围 = 按需单条 + 整表预生成；引擎在 `mpv_kit`、便捷层在 `mpv_kit_video`。悬停预览 / HDR→SDR / HiDPI / 可观测统计留到 v0.1.10.x（THMB-F1..F4）。
  - 不做（REQUIREMENTS Out of Scope）：往 `MpvPlaylistEntry` 加缩略图字段、默认对网络流取图、缩略图默认硬解、用正在播放的 `Player` 截图、取图失败向 UI 抛异常。
  - 缩略图实例只用裸 `Mpv.create` 并钉死选项（`vo=null`、`ao=null`、`hwdec=no`、小 demuxer 预算、`secureDefaults = true`），不经 `Player`（会继承 `vo=libmpv`、`demuxer-max-bytes=400MiB` 与平台 hwdec 默认值，SUMMARY X3）；`screenshot-raw` 的 `flags` 默认值是 `subtitles` 而非 `video`，引擎须始终显式传 `video` 并请求 `rgba`。
  - 取到 seek 之前的旧帧 / 关键帧 / 黑帧：软件截图取最后一次入队给 VO 的帧，seek 回复不等于目标帧就绪——就绪判据 spike 后固定，用逐帧异色合成片断言时间戳。
  - `packages/*` 内不引入 isolate：回退分支同样不得引入；若实测表明非 isolate 不可，停下汇报而不是破约束（里程碑 Showstoppers）。引擎不做 Dart static 单例（热重启时 static 归零而 native core 存活）。
  - 默认并发 1（SUMMARY X5）：每个 headless core 的线程组与内存直接顶在 Working Set < 250 MB 硬门禁上，提高并发必须有基线测量。
  - 阶段级待裁定：默认时间点比例、缓存预算、黑帧判定阈值、缓存键组成（SUMMARY X6）、API 命名（`PlaylistThumbnails` 与 `ThumbnailEngine` / `MpvThumbnails` 两种叫法待统一）。

**被依赖（硬 / 软）**: Phase 35、36。

**Plans**: 9/8 plans complete（2026-12-13 定稿；wave 结构 1/1/2/3/3/4/5——34-01 spike 钦定第一，34-04 与 34-06 并行 wave 3 均完成，34-05 wave 4 完成）

Plans:
- [x] 34-01-PLAN.md — THMB-01 spike S1-S12 固化 + 34-DECISIONS §A（D1-D11）定稿（wave 1；完成 2026-12-13：S1 主分支 160x90 实测 + S2a 双变体 + S2c 记录 + S10-S12 兼容包络，结论固化 thumbnail_test.dart 18 测试全绿；§A D1-D11 + §B D12-D15 落盘；lib/ 零 diff；CI 腿待收口派发）
- [x] 34-02-PLAN.md — THMB-10 `Player.screenshot(format:)` 只增参数 + bgr0 文档修正（wave 1）
- [x] 34-03-PLAN.md — THMB-02/04/05 引擎纯 Dart 原语（models/cache/engine 骨架 + barrel）（wave 2）
- [x] 34-04-PLAN.md — THMB-02/03/05/06/08/09 真实 libmpv 引擎（mode-A 取帧/预生成/四路径归零）（wave 3；完成 2026-12-13：MpvWorkerFetchAdapter 接入默认 factory——vf+start 经 loadfile 文件局部选项（实测基准：运行时 vf 在装载间触发 chain-reinit restart + 陈旧 VO 帧竞态；options 面 7/7 确定性）；D9 负路径六类端到端（audioOnly/noVideoTrack(.ass NOTHING_TO_PLAY)/corruptOrDrm×2/networkStream 预检零 loadfile/seekFailure 兜底）+ D11 钳制 + D1 percent 默认解除（duration preread）；THMB-06 混表进度 (1,3,2) + 失败隔离 + cancelled 三态分离；THMB-08 四路径+空闲共五条归零（thmb-dispose-1 ×5）；THMB-05 真实并发峰值==2；37/37 thumbnail 测试全绿 + api_freeze 零漂移 + 保护面零 diff；WINDOWS #17/18/19 关闭）
- [x] 34-05-PLAN.md — THMB-01/02 兼容门面（D10 bytes relay）+ S13 parity 取证（wave 4；完成 2026-12-13：MpvThumbnailCompat D10 签名逐字落地（thumbnailData({video,maxWidth,maxHeight,timeMs=1000,quality=85,format}) -> Future<Uint8List?> 永不抛）——经公共 workerFactory 缝接入 _CompatRelayWorker（34-04 mode-A 管线出口换 screenshot-to-file 中继，mpv 内建 libjpeg 编码；五出口 try/finally 零残留；魔数+SOF 手写字节校验零新依赖；每 (format,quality) 一引擎吸收 D3 帧身份键与编码变体的语义差）；门面测试 6 条 + S13 parity 三段守卫（非 Windows pending(hosted)/无媒体 pending(no-local-media)——托管 gated 腿结构性 record-only）；Windows 本机取证：引擎侧六字段全过（180x320/320x180 fit 面），Shell 视频抽取器 0x8004B200 机器面记录（图像抽取器同构管线全过 + 拼图——失败隔离到视频抽取器，即 RESEARCH 记载的下游弃用 Shell 抽取的同类脆弱性）；upright covered-by-S6 按计划预授权；44/44 thumbnail 测试 + api_freeze 零漂移 + 保护面零 diff；evidence/parity-windows/ 本地不入库）
- [x] 34-06-PLAN.md — THMB-06/07 便捷层（ui.Image/ImageProvider/widget/MpvThumbnails + A2 门）（wave 3）
- [x] 34-07-PLAN.md — THMB-03/09 example 接入 + Windows 数值验收 + 保护面四门禁复验（wave 5）

**UI hint**: yes

### Phase 35: PERF 死代码清理与实测效率

**Goal**: 最终代码树上的死代码被有据清除——分级台账可审计（删除项、理由、证据），保护面零非许可改动；效率 / 内存优化只在基线测量证实后进行、每项附前后数值；Windows 真机 1080p 默认硬解的 Working Set < 250 MB 硬门禁在新基线上成立。

**Depends on**: Phase 31, Phase 32, Phase 33, Phase 34

**Requirements**: PERF-01, PERF-02, PERF-03, PERF-04, PERF-05

**Success Criteria** (what must be TRUE):
  1. 新基线落盘：Windows 真机 1080p + 默认硬解的 Working Set 与 Private Bytes / 提交量重复采样并带方差门槛（CI 数值只作相对参考）；基线在 Phase 31–34 全部完成后的最终代码树上采集；硬门禁 Working Set < 250 MB 沿用。
  2. 分级台账完成（删除项、理由、证据：全仓 grep 含 example / test、导出清单、冻结测试结果）；Phase 29 整体排除、未分类的 `mpv_kit_video` 已补上，候选逐条相对保护面分类——`mpv_kit_video` 内只允许「外科级」或「剔除并注明理由」。
  3. 删除后 analyzer（`--fatal-infos`）、三包测试、三平台真实 libmpv 测试与 integration test 复绿；golden 复验零非许可改动（本地门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）。
  4. 效率 / 内存优化只在基线测量证实后进行：每项附前后数值，改完复测对比 PERF-01 无回归；未被基线证实的候选关闭且零代码改动。
  5. Mimosa 完整审计已重新运行（v0.1.9 提交前扫描未完成 `scanner_enobufs`），结果如实记录。

**验证分层**: 基线与复测在 Windows x64 真机（唯一真机）；analyzer / 三包测试 / 三平台真实 libmpv 测试 / integration test 为本地 + hosted CI；golden 为本地门禁；Mimosa 为扫描记录。

**Research flag**: 标准模式，**跳过 research-phase**——方法在仓库内已有（v0.1.1 P0–P2「先测量后动手」）；但本轮没有产出候选清单与基线数值，**阶段必须从基线测量（PERF-01）与分类清单（PERF-02）开始**。SUMMARY 未给本阶段列专项社区查询，适用通用规则（记录日期、社区陈述不作结论、外部代码先过许可 + 安全审查）。

**阶段注意**:
  - 清理对象与发布门禁的内存数值都必须是最终代码树上的（清单才能覆盖被 Phase 31–34 变成不可达的代码）。
  - 误删风险（CLN-1）：只被 FFI 回调、`@pragma('vm:entry-point')`、测试、example 或文档引用的符号不可删；删后跑三平台真实 libmpv 测试与 integration test，而不只是 analyzer。
  - 不用 Working Set 单一指标判断优化效果（同时看 Private Bytes / 提交量）；构建体积优化（strip / LTO / gc-sections）不在范围（Out of Scope）。
  - 参考：v0.1.1 的 1080p Working Set 基线与硬门禁（`.planning/v0.1.1/BASELINE.md`、`docs/perf/2026-11-07-1080p-memory.md`；收尾 294.1 → 234.0 MiB，门禁 250）；Phase 29 的死代码扫描把 `mpv_kit_video` 整体当保护面排除、未分类，产品代码内 TODO/FIXME 为零。
  - 项目技能：`.claude/skills` 的 `refactor-safely`（`refactor_tool mode="dead_code"`）与 `review-changes`（变更影响）可用于候选定位与复核；台账证据仍以全仓 grep 含 example / test、导出清单、冻结测试结果为准。
  - 阶段级待裁定：`mpv_kit_video` 死代码候选相对保护面的分类（只允许外科级）；方差门槛；是否把缩略图引擎纳入优化范围。

**被依赖（硬 / 软）**: Phase 36。

**Plans**: 4/4 plans complete（2026-12-18 定稿；wave 串行硬链 1/2/3/4——35-01 基线+台账锁定钦定第一）
- [x] 35-01-PLAN.md — 基线（PERF-01）+ 分级台账（PERF-02）+ D35-1..5 裁定落档；`autonomous: false`（台账锁定 = blocking-human 检查点）
- [x] 35-02-PLAN.md — L3 注解落地（D35-3）+ 锁定行删除 + 复绿四门（PERF-03；dispose_probe named-gate 排除）
- [x] 35-03-PLAN.md — 条件性优化（PERF-04；零候选 = 零改动合法收口）
- [x] 35-04-PLAN.md — Mimosa 末次重扫 + 收尾树 golden 复验 + 三树记账 + 收口（PERF-05）

### Phase 36: REL v0.1.10 自动发布

**Goal**: 门禁全绿后 v0.1.10 自动到达消费者：逐步门控、失败即停的发布链——六目标 CI + golden / 门禁 + 各阶段 VERIFICATION 全绿 → tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包 0.1.10；转正不再依赖手工操作，任何失败立即停下汇报、绝不推红。

**Depends on**: Phase 31, Phase 32, Phase 33, Phase 34, Phase 35

**Requirements**: REL-03, REL-04, REL-05

**Success Criteria** (what must be TRUE):
  1. `release.yml` 的 publish job 不再无条件带 `--prerelease`（当前 `gh release create` 处的第 425 行）；GitHub Release `v0.1.10` 以 stable + Latest 出现在 Releases 页面，不再依赖手工 `gh release edit <tag> --prerelease=false --latest` 转正。
  2. 发布链逐步门控并有证据：六目标 CI + golden / 门禁 + Phase 31–35 的 VERIFICATION 全绿 → 打 tag → GitHub Release（stable + Latest，SHA256SUMS 与归档、API digest 一致）→ `bundles.dart` 经 `tools/pin_bundles.dart` 钉到 `v0.1.10` → pub.dev 三包 0.1.10；不可撤回的 pub.dev 发布只在前序步骤全部成功后执行（沿用 Phase 28 先 dry-run、按依赖顺序发布的做法）。
  3. 任一步失败即停：失败有汇报记录，未推送红色提交，未在门禁未绿时执行任何对外发布动作（tag / Release / pin / `pub publish`）。
  4. `SECURITY.md` 的 SC-3 行随 bundle pin 更新（当前仍写 `v0.1.8`）；三包版本号与 CHANGELOG 0.1.9 → 0.1.10（`tools/check_consistency.dart` 通过）。

**验证分层**: 发布链每步的运行记录（workflow run id、Release 资产 SHA256SUMS 自证、`dart run tools/pin_bundles.dart --check`、pub.dev 版本页）；不为演练「失败即停」而制造真实失败或真实发布。

**Research flag**: 标准模式，**跳过 research-phase**——沿用仓库既有 `release.yml`；阶段从读取 `.github/workflows/release.yml`（publish job 目前无条件 `--prerelease`，转正靠手工 `gh release edit`）与 PROJECT.md「发布流程残留」（`SECURITY.md` SC-3 仍写 `v0.1.8`）开始。SUMMARY 未给本阶段列专项社区查询，适用通用规则。

**阶段注意**:
  - pub.dev 发布不可撤回——它是发布链的最后一步，且只在前序步骤全部成功后执行。
  - bundle pin 提交先于 pub 发布（pub 消费者取到的源码必须已含新 pin 的 `bundles.dart`）。
  - `bundles.dart` 只经 `dart run tools/pin_bundles.dart` 重写（不手改），sha256+MANIFEST 自证流程不变；PATCH-DRIFT 字节级门禁不变。
  - golden / 门禁复验以 Phase 35 结束时的最终代码树为准；任何一项为红即停，不进入 tag。

**发布门禁**: 门禁全绿即自动发布（用户 2026-12-04 授权，取代「逐次明确 go」规则）；任何失败立即停下汇报，绝不推红。

**被依赖（硬 / 软）**: 无（里程碑收尾）。

**Plans**: 3/3 plans complete（2026-12-18 定稿；wave 串行硬链 1/2/3——S1 结构性强制：门禁全绿在 tag 前，tag→Release→pin→pub 顺序无裁量）
- [x] 36-01-PLAN.md — REL-03 release.yml 双位点修复（显式 --latest + stable 姿态 notes，:431-:434 原位）+ REL-05 bump 集（三包 0.1.10 + CHANGELOG ×3 含 libs 新节 + README）+ SI 出货面采样（35-BASELINE §9 执行半边，PROVISIONAL）（完成 2026-12-18：e1008c0 五门全过 + f2bcd6d 互等/一致性门绿 + f62ffd5——**SI-SAMPLE: FAIL** peak 240.3 MiB 对 SI 线 238.42 超门 1.88 MiB（7/120），PROVISIONAL 等用户裁定（36-03 T1）；overrides 前提偏离如实记录（workspace 成员路径解析免 overrides）；36-02 不启动直至裁定）
- [x] 36-02-PLAN.md — 发布门：分支推送 + hosted 三面 dispatch（release.yml 干跑 publish=skipped + flutter-plugin 全腿 + native 面）+ golden 两门 + PATCH-DRIFT + 五期 VERIFICATION 读账 + verdict（SI 并入，红即停）（完成 2026-12-18：推送 6933e0d..51963ff（候选 HEAD 5aa0b06 + 骨架至 origin，push 零触发面实证）；hosted attempt-1 零重跑——干跑 50329059017 **publish=skipped 断言成立零 Release 泄漏**但六腿 3 success/1 cancelled 零步 infra/2 failure、flutter-plugin 50329068648 全腿绿（35-04:112 hosted 移交行闭合）、native 重派 50329076685 conclusion=failure（50307077566=failure 不可引用走裁定 f else 分支）；本地门禁全绿（golden ALL rc=0 + sha 15/15 + PATCH-DRIFT OK patches=7 + 五期 VERIFICATION passed ×5 + 两树 product-face diff 空 + 一致性 + 互等 3×0.1.10）；**verdict = GATE: RED**（36-GATE.md §4：①③ 新红在 SI 裁定覆盖面外 + ⑨ = RED-user-override「方案 a」逐字在档）——停下汇报记录 §5.2（linux-arm64 thumbnail_test T0 lavfi-duration 0.0 = WINDOWS row 23 同签名族 ×2 run + macos-x64 brew link 冲突 row 22 同族产品构建面全绿 + macos-arm64 零步取消，attempt 1 零重跑零自主放行；SC3 快照零 tag/Release/pin/pub），9f9764d；**36-03 不启动**（T2 前置 :138 要求 PASS/RED-user-override，RED 不满足）——红项处置（T0 hardening/brew 加固/runner 复核）+ 重派授权 = 用户裁定面；WINDOWS 新行登记 deferred）
- [x] 36-03-PLAN.md — checkpoint:decision（唯一呈报点，go/hold）+ 发布链：annotated tag → Release（stable+Latest+SHA256SUMS/digest）→ bundle pin（工具重写+prose+SC-3 随 pin）→ pub.dev 三包 0.1.10（依赖顺序 ×3）——每步运行记录；`autonomous: false`

## 🚧 v0.1.11 字幕系统：净室规格驱动的薄拼接 API、社区问题根治与 250MB 预算（进行中，路线图创建 2026-12-27，用户批准 2026-12-27）

**Milestone Goal:** 不主动造码、只做代码之间的基础拼接：把 mpv 0.42.0 的原生字幕能力以薄拼接 API 暴露给 Flutter——轨道管理（含 `memory://` 内存字幕与 `cached` 一点即切换）、同步与逐条导航、零逻辑 `SubtitleStyle` 值对象、启动期加载策略（`sub-auto=fuzzy` + 按系统语言带别名的 `slang`）、覆盖界面 8 种语言的字幕语言表；社区反馈的字幕问题先在真实 v0.42.0 bundle 上验证、命中才修，处置按严格补丁阶梯；字幕开启状态运存 < 250 MiB（Working Set + Private Bytes 双指标，只用 mpv 原生旋钮）；门禁全绿并经用户 go 后发布 v0.1.11，pub 页面完善到诚实上限。

**里程碑约束（对每个阶段都成立）：**
- **薄拼接 + 唯一值对象**：只做 mpv 原语与 Dart API 之间的基础拼接，字幕的解析 / 排版 / 光栅化 / 合成全部留在 mpv 内部；API 厚度 = 薄拼接 + 唯一的零逻辑 `SubtitleStyle`，其余走已有 `MpvOptions`；启动期类型化配置 = 枚举 + 选项映射（先例 `MpvReplayGain`），不新增值对象；`mpv_kit_video` 与 `native/` 零改动（macOS SwiftPM 布局除外，见 Phase 42）。
- **保护面只读**：v3.0 统一 `RenderBackend` 生命周期、平台原生图形后端与 golden 测试不得删除、不得改架构与状态机；唯一例外 = 用户授权的两份保护面 Dart 文件纯格式化（`packages/mpv_kit/lib/src/core/mpv.dart`、`packages/mpv_kit_video/lib/src/video_controller.dart`，零语义，独立提交、先于任何 `lib/` 功能改动）。golden 只能在行为审查后重新生成；本地 golden 门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`。
- **严格补丁阶梯（FINAL，用户 2026-12-27 定稿）**：① Dart 规避优先 → ② 上游**已合并**提交才可 backport（且本仓库真实 bundle 探针实测命中，两个条件同时满足）为 `native/patches/0013-*.patch`（GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`、六目标 CI + sanitizers 全绿）→ ③ 未合并的上游 PR **一律不携带**，命中且 Dart 规避不了时停下问用户 → ④ libass 层只调旋钮 + 文档。PATCH-DRIFT 字节级门禁（`PATCH-DRIFT OK base=b0841e8… patches=7`，GNU patch -p1）与 sha256+MANIFEST bundle 流程不变。
- **先验证再修**：每个社区问题或缺陷先写可在真实 v0.42.0 bundle 上运行的复现探针，命中才修；证据标注 VERIFIED / CLAIMED / UNVERIFIED；结论必须定位到 file:line；上游 issue / PR 状态在每个阶段启动日复核。`research/SUMMARY.md`（2026-12-27）的结论全部为源码级（零真机运行），每条需求落地前须在真实 bundle 上实测。
- **四个停点与呈报格式**：(a) 补丁阶梯第 ③ 级「唯一修复是未合并上游 PR」（Phase 38，SUBI-05）；(b) 内存副作用（Phase 41：MEM-06 缩略图 worker 需 `sid=no` / MEM-07 推荐配方不达标或旋钮副作用不可接受）；(c) 保护面内需授权的改动（Phase 38 纯格式化之外的任何触碰、Phase 42 SwiftPM）；(d) 不可逆发布 go（Phase 43，REL-12）。每个停点的呈报格式固定为：**问题 / 已核实事实 / 可选方案与后果 / 建议**；停点不自行放行，关键技术细节必须先问用户。
- **零新增第三方依赖、构建配方不改**（`native/build/deps.sh` + `build.sh`）：mpv 0.42.0 / libass 0.17.5 / harfbuzz 14.6.0 / freetype 2.14.3 / FriBidi 1.0.17 / FFmpeg 8.1.3 / uchardet 0.0.8 全部冻结；`sub-filter-jsre`（`-Djavascript=disabled`）与 SRV3 / YouTube 字幕（`-Dsubrandr=disabled`）不可用，Windows 上 `sub-filter-regex` 被接受但静默无效（`meson.build:332 posix = not win32`）——只做文档标注。升级任一依赖 = 改 pin = 需用户重新裁定。任何外部代码先过许可核对 + 安全审查。
- **公共 API 只增不破**：新成员登记 `api_freeze_test` 基线（只增不删不改），顶层类过 `api_surface_test`；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结；不手改生成文件（`options.dart` / `catalog.dart` 只经 `tools/gen_options.dart` / `gen_catalog.dart`）。
- **250 MiB 口径 = 字幕开启硬门**：Working Set + Private Bytes 双指标，1080p + SRT 与 1080p + ASS 两场景，Windows 真机为硬门（CI 只作相对参考，沿用 PERF-01）；超预算只调 mpv 原生旋钮；旋钮只写文档配方由 App 按需开启、不进 `Player` 默认 options；硬门只针对不带外置字体目录的配置；不达标或副作用不可接受 → 停下交副作用表，不自行放宽。
- **PotPlayer 净室边界 = 仅可观测行为面**：只读 `D:\PotPlayer\Language\*.ini`、`CmdLine64.txt`、`Extension/api.txt` 等纯文本资源；`D:\PotPlayer\License.txt:513` 明文禁止逆向 / 反汇编 / 反编译，REA 不用于任何 PotPlayer 二进制。第三方脚本先人工审查、再在独立空目录用 `python -I` 运行且脚本不入库；外部下载只进隔离目录、只读查看。
- **测试卫生**：真实 bundle（bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`）；keep-open 在 EOF 置用户 pause 标志的规避先实测钉死（`keep-open-pause: no` 或长片段 + loop）；字幕断言用属性值（固定时间点 exact seek + 等 playback-restart）而非 golden；新用到的每条 libmpv 命令 / 属性在真实 bundle 三平台 CI 实测，mock 不能替代；失败的 integration test 后清理挂起的 flutter_tools 与应用进程。
- **执行方式**：Phase 38 起每个阶段经 Phase 37 的路由 Skill——计划文档含「路由」行（任务 → skill / agent / 工具 / 执行者），改动前对将改动的文件跑一次 code-review-graph 影响面查询并留痕（查询限定 `packages/`）。GSD 阶段 agent（executor / planner / researcher）没有 MCP 工具：code-review-graph / `gh` 社区取证 / Mimosa 由编排者执行并写进 agent 提示词，子 agent 回退到读源码；Mimosa 结论不完整时不得宣称项目安全；`gh` 经本地代理。
- **禁止掩盖**：不得用 sleep / retry / 重跑直到绿；验证结论区分「测过且通过」与「因环境没跑」。
- **发布**：门禁全绿后走发布链；不可逆链（tag → Release → pin → pub.dev）启动前**停下要用户 go**；任何失败立即停下汇报，绝不推红；pub.dev 发布不可撤回。
- **收尾要求（用户 2026-12-27）**：整个任务完成后清除过程产生的临时文件；新版本技术细节完整写入长期记忆，信息不失真。
- **范围外（Out of Scope）**：双字幕（`secondary-sid`、`MpvTrack.mainSelection`，SUBT-F1）、全量字幕清单 getter（`sub-lines` 是整轨属性且挂在 `MPV_EVENT_TICK` 更新名单上，SUBS-F1）、`sub-start` / `sub-end` 状态绑定（SUBS-F2）、`sub-speed` 绑定（SUBS-F3）、SDH / regex 过滤器（SUBY-F1）、字幕选择面板（App 侧，SUBT-F3——本库只提供数据、API 与语言名常量表）、字体包 / 视频旁字体文件夹自动加载、Dart 侧字幕解析或 Flutter 自绘字幕层、在线字幕搜索 / 翻译 / Whisper、字幕编辑器 / TTS / 合并字幕 / 两点同步、为 pub 分数添加 Android / iOS 空壳声明、升级 libass / harfbuzz / freetype / FFmpeg / mpv、携带未合并上游 PR、手改生成文件、对 PotPlayer 二进制的任何逆向。

**用户已裁定（2026-12-27，不再重开；原文见 REQUIREMENTS.md 头部 ①–⑬ 与 SUBT 节 D-EXT-1..8）：** ① 纳入轨道管理、同步与导航 Tier 1、`SubtitleStyle`、`sub-text/ass` 按需读取，不纳入双字幕 / `sub-lines` getter / SDH / regex 过滤器 / `sub-start` / `sub-end`；② 启动期类型化配置 = 枚举 + 选项映射，不新增值对象；③ CLEAN 并入 SUBT + 结案报告（两个原候选前提已被研究证伪）；④ macOS SwiftPM = REL 前先做可行性验证，托管 macOS runner 全绿才采用，否则回到 150 分；⑤ 授权两份保护面文件纯格式化（含 `mpv.dart` 两处尾逗号增删）；⑥⑩ 补丁阶梯 = 严格阶梯，未合并 PR 一律不携带；⑦ 内存旋钮只写文档配方、不进 `Player` 默认 options；⑧ PGS 样本 = 人工审查社区脚本后在独立空目录 `python -I` 运行，脚本不入库、合成样本入库；⑨ 字幕选择面板属 App 侧，留到软件规划阶段；⑪ 样式 / 过滤器 / 时间边界保留原选择；⑫⑬ 第三方外挂字幕：默认 `sub-auto=fuzzy`（D-EXT-1）、`Player` 默认按系统语言带全部别名写 `slang`（D-EXT-2 / D-EXT-7）、字幕语言表覆盖界面 8 种语言并做全（D-EXT-3，Out of Scope「Dart 侧智能逻辑」的唯一例外）、字体包不做（D-EXT-4）、`subs-fallback` 保持 `default`（D-EXT-5）、`subs-with-matching-audio` 保持 `yes`（D-EXT-6）、每种语言完整验证（D-EXT-8）、250 MiB 硬门只针对不带外置字体目录的配置。ROUT Skill 的名称在 Phase 37 内定稿。

**Showstoppers（任一出现，立即停下汇报）：** 探针命中、但唯一修复是携带未合并的上游 PR 且不存在 Dart 规避；必须新增第三方依赖、改构建配方或升级 libass / mpv 才能继续；必须改 `RenderBackend` 架构 / 状态机，或保护面内出现纯格式化之外的改动才能继续；golden 复验出现非预期变动；推荐配方下字幕开启内存仍 ≥ 250 MiB，或达标所需旋钮有不可接受的可见副作用（MEM-07）；缩略图 worker 需要改冻结的 `mpvPinnedWorkerOptions`（MEM-06）；SwiftPM 采用要求改原生代码语义；唯一可行的「修复」是 sleep / retry / 重跑直到绿；任何门禁为红。

**Phase Numbering:** 接续 v0.1.10 的 Phase 36，v0.1.11 从 **Phase 37** 开始；小数阶段（如 39.1）为计划后的紧急插入。`research/SUMMARY.md`「Implications for Roadmap」的基线是 37 ROUT · 38 SUBI · 39 SUBT · 40 SUBS · 41 SUBY · 42 MEM ·（条件 SPM）· 43 REL；本路线图把 SUBS 并入 Phase 39，其后顺移：SUBY = 40、MEM = 41、SPM = 42、REL = 43。本里程碑**没有 UI 阶段**（字幕选择面板属 App 侧）。

**Coverage:** 60/60 v0.1.11 需求映射（Phase 37 x6、Phase 38 x8、Phase 39 x13、Phase 40 x15、Phase 41 x7、Phase 42 x3、Phase 43 x8），无孤儿、无重复。

**Phases:**
- [x] **Phase 37: ROUT GSD 任务路由 Skill** - 项目内任务路由 Skill（任务类型 → skill + agent + 工具 + 执行者），内置「关键技术细节必须提问」与「先验证再修」两道门；Phase 38 起每个阶段经它路由 (completed 2026-12-28)
- [x] **Phase 38: SUBI 社区字幕问题验证与根治** - 两份保护面文件独立纯格式化提交先行；mpv#19022 / #16580 / #18676 等逐项真实 bundle 探针，命中才修，处置按严格补丁阶梯（2027-01-02 完成）
- [x] **Phase 39: SUBT 轨道管理与同步导航** - `MpvTrack` 补 forced / image / externalFilename；`addSubtitle` 带 title / lang / `cached`（含 `memory://`）；sub-remove / sub-reload / rescan；sub-delay / sub-seek / sub-step / sub-text/ass；CLEAN 结案
- [ ] **Phase 40: SUBY 样式 + 加载策略** - 零逻辑 `SubtitleStyle` + `sub-ass-override` 档位；启动期枚举配置（`sub-auto=fuzzy`、按系统语言带别名的 `slang`）；界面 8 种语言的字幕语言表；特效字幕保真验证
- [ ] **Phase 41: MEM 250 MiB 字幕开启硬门** - 先测不可约地板，再按序评估 mpv 原生旋钮并入副作用表；1080p + SRT / ASS 双指标 < 250 MiB；不达标或副作用不可接受 → 停下交副作用表
- [ ] **Phase 42: SPM macOS SwiftPM 可行性验证** - 托管 macOS runner 上做可行性验证（`--research-phase`），全绿才采用，否则回到 150 分；CocoaPods 与 SwiftPM 双通道可用
- [ ] **Phase 43: REL v0.1.11 发布 + pub 页面** - 描述 / example / 格式门禁 / 依赖下界 → pana 预评分；门禁全绿 → 停下要用户 go → tag → Release → pin → pub.dev 三包 0.1.11；收尾清临时文件 + 写入长期记忆

**执行顺序：** 37 → 38 → 39 → 40 → 41 → 42 → 43。
- **38 硬依赖 37**：Phase 38 的计划文档起就要带「路由」行（ROUT-06），两道门（先验证再修、补丁阶梯停点）在 Phase 38 第一次实际使用；ROUT 是用户要求的第一个任务。
- **39 硬依赖 38**：SUBI-02 的 #16580 探针结论定 `reloadSubtitle` 的形态（SUBT-05）；SUBI-01 的纯格式化提交必须先于任何 `lib/` 功能改动。SUBI-03（#19053）明确不阻塞。
- **40 硬依赖 38 与 39**：SUBI-02 的 #19022 探针结论定应用策略（SUBY-03）；SUBT-01 的 `MpvTrack.externalFilename` / `forced` / `image` 供 SUBY-11 / 12 / 14，SUBT-02 的 `cached` 是「一点即切换」的原语；40 与 39 都改 `player.dart` 构造函数与 `api_freeze` 基线，串行、同一执行者。
- **41 硬依赖 40**：MEM 测的是最终 API 路径与默认选项（`sub-auto=fuzzy`、`slang`）定型后的内存；MEM-03 复用 SUBY-08 的内嵌字体 ASS 样本；PGS 样本来自 SUBI-07（Phase 38）。
- **42 软依赖 41、硬先于 43**：SPM 是发布准备（用户裁定 ④「REL 前先做可行性验证」），排在 MEM 之后是为了不在 MEM 停点未过时做发布准备；与字幕代码无耦合。
- **43 硬依赖全部前序**：各阶段 VERIFICATION 全绿是发布链的第一道门；MEM-07 不达标则 REL 不得启动；REL-10 的 pana 目标取决于 Phase 42 的 SPM 裁定。

### Phase 37: ROUT GSD 任务路由 Skill

**Goal**: 项目内有一个任务路由 Skill，把「任务类型 → skill + agent + 工具 + 执行者」写成路由表，并内置「关键技术细节必须提问」与「先验证再修」两道门；Phase 38 起的每个阶段都经它路由，子 agent 没有 MCP 工具这一执行现实被显式处理，不再靠临场判断。

**Depends on**: Nothing（v0.1.11 首个阶段；基于 v0.1.10 发布后的代码树）

**Requirements**: ROUT-01, ROUT-02, ROUT-03, ROUT-04, ROUT-05, ROUT-06

**Success Criteria** (what must be TRUE):
  1. `.claude/skills/` 下出现项目内路由 Skill（名称阶段内定稿），其路由表对每类任务写明 skill + agent + 工具 + **执行者**；GSD 阶段 agent（executor / planner / researcher）没有 MCP 工具这一事实被路由表显式处理——code-review-graph / `gh` 社区取证 / Mimosa 由编排者执行并写进 agent 提示词，子 agent 回退到读源码；code-review-graph 查询限定 `packages/`（vendored mpv 会淹没结果），FFI 边解析不到时以源码直读为准。
  2. 「关键技术细节必须提问」门可照清单执行：停点清单 = 补丁阶梯第 ③ 级、内存副作用停点、保护面改动授权、不可逆发布 go；每个停点的呈报格式固定为「问题 / 已核实事实 / 可选方案与后果 / 建议」。
  3. 「先验证再修」门可照清单执行：每个社区问题或缺陷先写可在真实 bundle 上运行的复现探针，命中才修；证据标注 VERIFIED / CLAIMED / UNVERIFIED；结论必须定位到 file:line。
  4. 安全与合规路由写明：第三方二进制先查许可证（PotPlayer 禁止逆向）；第三方脚本先人工审查、再在独立空目录用 `python -I` 运行且脚本不入库；外部下载只进隔离目录、只读方式查看；Mimosa 结论不完整时不得宣称项目安全；`gh` 经本地代理。
  5. 测试卫生路由写明真实 bundle 的解析方法（bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`）、keep-open 在 EOF 置用户 pause 标志的规避、字幕断言用属性值而非 golden、失败的 integration test 后清理挂起的 flutter_tools 与应用进程；Skill 内置 ROUT-06 规则（Phase 38 起每个阶段计划文档含「路由」行，改动前对将改动的文件跑一次 code-review-graph 影响面查询并留痕），并已用 Phase 38 的首批任务（纯格式化提交、三项探针）试走一遍路由表、留下示例路由行。

**验证分层**: Skill 文件与路由表为仓库内文档（`.claude/skills/`，先例 4 个：`debug-issue` / `explore-codebase` / `refactor-safely` / `review-changes`），审阅即可验证；两道门逐条对照 ROUT-02 / ROUT-03 的清单核对；试走路由行以 Phase 38 首批任务为样本；本阶段 `packages/`、`native/`、`.github/` 零 diff。

**Research flag**: 轻量定向补查，**无需 `--research-phase`**——材料已齐（4 个项目内 skill 先例、执行者事实 = SUMMARY 核实 7），裁定 I 已随 ROUT-01 定稿（路由表写明执行者，不另建包装 skill）。阶段内只需核对 `.claude/skills/` 现有 4 个 skill 的实际结构。

**阶段注意**:
- Skill 名称阶段内定稿（ROUT-01），本路线图不预设名字；候选目录 `.claude/skills/gsd-task-router/`。
- 停点清单（ROUT-02）= 本里程碑的四个停点：(a) 补丁阶梯第 ③ 级（Phase 38，SUBI-05）；(b) 内存副作用（Phase 41，MEM-06 / MEM-07）；(c) 保护面改动授权；(d) 不可逆发布 go（Phase 43，REL-12）。呈报格式固定为「问题 / 已核实事实 / 可选方案与后果 / 建议」，后续每个阶段都引用它。
- 执行现实：GSD 阶段 agent 没有 MCP 工具；本机不存在名为 `code-review-graph` 的 skill（来源未核实，STACK UNVERIFIED）——不另建项目内包装 skill，写明由编排者执行、结果写进提示词。Mimosa 预提交扫描结论可能不完整（`scanner_enobufs`，编排者实测）；`gh` 经本地代理 `https_proxy=http://127.0.0.1:7897`。
- 零产品代码改动：本阶段只写 `.claude/skills/` 下的 Skill 文件。
- 后续回写：Phase 38 实际使用后可回写改进路由表（PROJECT.md「后续阶段回写改进」）。

**被依赖（硬 / 软）**: Phase 38、39、40、41、42、43（硬——每个阶段的计划文档都带「路由」行并使用两道门）。

**Plans**: 1/1 plans complete（wave 1，autonomous）

Plans:
- [x] 37-01-PLAN.md — 写出 `.claude/skills/mpv-kit-task-router/SKILL.md`（LOCAL-ONLY，不提交；用户裁定 U37-1…U37-6 见 PLAN 的 decisions 块）：Tracer 任务用 Write 工具落盘全文（路由表 11 行四列含执行者 / 门 1 四停点 + 四段呈报格式 / 门 2 七条清单 + 阶梯逐字 / 安全合规 6 行 / 测试卫生 4 行 / ROUT-06 规则 + 两条附则 / Phase 38 四个示例路由行 / 证据标注三档）；任务 2 跑 local-only（V-07）、零产品 diff（V-08）、制品门（V-09）、封存门（V-10）并留痕；17 条确定性检查内联（含 V-12 / V-12b 行号锚点门与 V-13 逐字比对门，2026-12-27 按 checker 反馈修订）、6 项人工审阅阶段末统一进 UAT；零逐任务提交（SUMMARY `commits: 0`）

### Phase 38: SUBI 社区字幕问题验证与根治

**Goal**: 社区报告的每一个字幕问题都在真实 v0.42.0 bundle 上先验证、命中才修：每项有「命中 / 不复现 + 证据 + file:line」结论，处置按严格补丁阶梯执行并留证；第一个落地的改动是两份保护面文件的独立纯格式化提交，先于任何 `lib/` 功能改动。本阶段的探针结论直接决定 Phase 39 的 `reloadSubtitle` 形态与 Phase 40 的样式应用策略。

**Depends on**: Phase 37

**Requirements**: SUBI-01, SUBI-02, SUBI-03, SUBI-04, SUBI-05, SUBI-06, SUBI-07, SUBI-08

**Success Criteria** (what must be TRUE):
  1. 第一项落地是独立纯格式化提交：仅 `packages/mpv_kit/lib/src/core/mpv.dart` 与 `packages/mpv_kit_video/lib/src/video_controller.dart` 的 `dart format` 结果（零语义，含 `mpv.dart` 两处尾逗号增删），提交信息注明「纯格式化」，先于任何 `lib/` 功能改动；golden 全量与三平台 CI 复验绿。
  2. 探针先行三项各有可在真实 bundle 上运行的复现探针测试，结论表写明「命中 / 不复现 + 证据 + 问题方位（file:line）」：mpv#19022（改「重建字幕轨」的选项后同屏重叠事件丢失）、#16580（`sub-reload` 移动 sid）、#18676（外挂 PGS seek 后当前字幕不显示）。
  3. 其余项逐项有探针记录与归宿：#19053（空轨读 `sub-lines` 的 `qsort(NULL, 0)`）在 Linux CI sanitizers 上记录各平台行为，结论只用于文档、不阻塞；#15172（WebVTT 元数据 cue 漏画面）、HDR 叠加色域（#18286——只做默认 SDR 路径回归确认，不作为待修缺陷）、libass 0.17.5 模糊临时内存、Windows DirectWrite 引用泄漏（Private Bytes 是否随渲染线性增长）各有探针；#19050 随 #19022 结论，#19009 只记录不处置。
  4. 每项处置按严格阶梯执行并留证：Dart 层规避 → 文档化已知限制 → 上游**已合并**提交 backport 为 `native/patches/0013-*.patch`（GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`、六目标 CI + sanitizers 全绿）→ 修复只在**未合并** PR 时停下呈报等用户定 → libass 层只调旋钮 + 文档；仓库里零未合并 PR 补丁，PATCH-DRIFT 保持绿。
  5. 已知不受影响项（#18532 / #18856 仅 FFmpeg 9、#18286 默认 SDR 路径）有回归守卫；PGS 位图字幕样本可用且来源合规——人工审查 `make-sup.py` 后在独立空目录用 `python -I` 运行、脚本不入库、合成的小体积 `.sup` 作为 fixture 入库；`tools/check_patches.sh` 的本地 PATCH-DRIFT 误报已消除并跑出 `PATCH-DRIFT OK base=b0841e8… patches=7` 留证。

**验证分层**: 探针测试在真实 v0.42.0 bundle 上（本机 Windows + hosted CI 三平台；bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`）；#19053 在 Linux CI sanitizers；纯格式化提交的 golden 全量 + 三平台 CI；DirectWrite 泄漏的 Private Bytes 观察在 Windows 真机；backport（若有）走 PATCH-DRIFT + 六目标 CI + sanitizers。

**Research flag**: **需要 `--research-phase`**——各项的复现方法学（fixture 与观测点）、#19053 的平台行为、`keep-open-pause: no` 与「同位置 exact seek 轻推」的实际效果、PGS 样本（裁定 J 已裁 A）全部 UNVERIFIED；上游 issue / PR 状态须在启动日复核（2026-12-27 三个修复 PR #19054 / #19057 / #18911 全部 open、零维护者评审、上游 CI 从未运行）。本阶段的 sweep 查询：`sub-reload` 对 `secondary-sid` 的行为；#15172 在本 bundle 是否仍可复现；libass 0.17.5 模糊临时内存的量级。

**阶段注意**:
- **首项任务 = SUBI-01 独立纯格式化提交**，先于任何 `lib/` 功能改动。两文件在保护面内，用户 2026-12-27 授权（裁定 ⑤）；提交信息注明「纯格式化」；golden 全量 + 三平台 CI 复验。33-01 的先例：`video_controller.dart` 基线即 format-dirty、偏差在通道严格校验区内——格式化后必须重跑 `mpv_kit_video` 通道套件。
- **探针排在最前**：#19022 / #16580 / #18676 三个探针（SUBI-02）是 Phase 39 `reloadSubtitle`（SUBT-05）与 Phase 40 应用策略（SUBY-03）的输入；#19053（SUBI-03）只用于文档、不阻塞后续阶段。
- **停点 (a)——补丁阶梯第 ③ 级**：修复只存在于**未合并**上游 PR（#19054 只关联 #19050、#19057 修 #19053、#18911 修 #18676）→ 停下呈报，由用户逐次决定，本仓库从不自行携带。呈报格式：问题 / 已核实事实 / 可选方案与后果 / 建议。依据（`research/ADVISORY-patch-ladder.md`）：3 个 PR 均为外部首次贡献者提交、零维护者评审、上游 CI 从未运行；`native/tests` 没有任何字幕测试，「CI 全绿」不能证明字幕补丁正确；IINA / Homebrew / Flathub / mpv-android 均不携带未合并补丁。
- backport 须同时满足「上游已正式合并」与「本仓库真实 bundle 探针实测命中」。PR #18991（packer 池化，维护者本人提交，2026-12-14 已合并、未进 0.42.0）只在 Phase 41 实测命中其针对的问题时才 backport；届时编号 `0013-*.patch`，GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`（补丁数写死处：`UPSTREAM.md:60`、`SECURITY.md:38`、`.claude/CLAUDE.md:52,309`）、六目标 CI + sanitizers 全绿。
- 逐项路线（调研给出，执行以探针结论为准）：#19053 = 不暴露 `sub-lines`，已规避；#16580 = 上游无修复 PR，只能 Dart 规避（SUBT-05）；#19022 / #19050 = 先探针，Dart 侧「只写变化项、重建字幕轨的选项先写、样式尽量在加载前设」；#18676 = 先探针，文档配方「拖动后 `sub-reload`」，不带未合并的 PR #18911（该 PR 对真实蓝光 .sup 是否有效存疑、有第三方质疑）。
- PGS 样本（SUBI-07，用户裁定 A）：`make-sup.py` 内嵌于 mpv#18676 正文（35 行，仅 `import struct`，在当前目录写 `sub.sup`，编排者已通读）；在独立空目录用 `python -I` 运行，脚本不入库，合成的小体积 `.sup` 作为 fixture 入库。样本局限：该脚本生成的 DTS = 0，与真实蓝光 .sup 不同，记录在案。
- libass 层问题（模糊临时内存、DirectWrite 引用泄漏）因配方冻结只能旋钮 + 文档 + 跟踪 0.17.6（升级 = 改 `deps.sh` pin = 需用户重新裁定）。
- SUBI-08：`tools/check_patches.sh:75` 的 `diff -r` 只排除 `.git` / `.gitignore`，Mimosa 钩子生成的 `native/mpv/.mimosa/`（约 5 KB）导致本地误报 "Only in native/mpv: .mimosa"；处置 = 增加 `--exclude=.mimosa`（不改门禁语义）；各目录 `.mimosa/` 是否清理归 Phase 43（REL-13）。
- 探针前提先钉死（ROUT-05）：`keep-open-pause: no`、`vo=null` 下 `sub-text` 是否随 TICK 更新均 UNVERIFIED；字幕断言用属性值不用 golden。
- 路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；改动前对两份保护面文件跑一次 code-review-graph 影响面查询并留痕。

**被依赖（硬 / 软）**: Phase 39（硬——#16580 结论定 SUBT-05）、Phase 40（硬——#19022 结论定 SUBY-03）、Phase 41（硬——PGS 样本供 MEM-03）、Phase 43（UPSTREAM.md / 补丁数同步，若落补丁）。

**Plans**: 6/6 plans executed（2026-12-28 定稿；wave 结构 1/2/3/2/4/5——38-01 纯格式化 + 样本入库钦定第一；独立检查 4 轮，第 4 轮 0 阻断 / 4 警告 / 9 提示由编排者套用后定稿，未再做第 5 轮）

Plans:
**Wave 1**
- [x] 38-01-PLAN.md — 首个落地改动 = SUBI-01 纯格式化：`packages/mpv_kit/lib/src/core/mpv.dart` 与 `packages/mpv_kit_video/lib/src/video_controller.dart` 只跑 `dart format`，落盘前 PROOF-A / PROOF-B（去掉全部空白 / 尾逗号后逐字节比对、`mpv.dart` 逗号总数 368 不变）证明零语义，单独的 `style(…纯格式化…)` 提交先于任何 `lib/` 功能改动；golden 先重建再运行（13 个 `rc=0` + `ALL rc=0`）+ 冻结清单 15 行 OK + `mpv_kit_video` 通道套件。同一计划顺带 SUBI-08（`tools/check_patches.sh` 的 `diff -r` 加 `--exclude=.mimosa`，改前一次红 / 改后一次绿）与 SUBI-07（复核过的合成 PGS 样本 `test/fixtures/pgs/sub.sup` + 三个合成内嵌字幕 MKV `test/fixtures/subtitles/embedded_{ass,srt,vtt}.mkv` 入库，逐个 sha256 / 字节数比对；生成脚本、ffmpeg、源字幕文本不入库——U-C 已裁定方案 (4)）

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 38-02-PLAN.md — 探针地基 + 三个复现探针，只观测、零产品改动：共享助手 `test/fixtures/subtitle_probe.dart`（缺库即失败、等待全部有界、不依赖测试框架）；P0 前提钉死 `sub_probe_precondition_test.dart`（`mpv-version` 含 0.42.0、`keep-open-pause` 两种取值的运行期效果、`vo=null` 暂停态 `sub-text` 拉取有效）；P1 `sub_redecode_probe_test.dart`（mpv#19022 / #19050 家族，十个探针键 A / B / C / D / N / S / E-A / E-S / R / R2——编排者预实测：外挂不复现、内嵌命中，执行期与之不一致即停下报告；B 在暂停态量，#19050 的播放中变体未探）；P2 `sub_reload_probe_test.dart`（#16580：`sub-reload` 对 `sid` / `secondary-sid` 的影响，外挂两轨 + 内嵌变体；两轨重载后的编号与选中状态是源码推断，执行期出第一份证据、只记录）
- [x] 38-04-PLAN.md — SUBI-03（U-A 已裁定方案 A′ = a-prime）：`tools/sub_lines_probe.c` 只用 libmpv 客户端接口读空轨 `sub-lines`（`keep-open=yes` 保住轨道；读到数据打印 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>`，没到达空轨读路径返回 77 = 未覆盖），`.github/workflows/native-verify.yml` 的 `sanitizers` job 新增「只记录不判定」一步、用同一套 `-fsanitize=address,undefined` 编译链接；探针不进 `native/tests/`、不在 ASan 下跑 Dart、手写 `lib/` 零处 `sub-lines`；sanitizer 真实结论在推送前如实标「因环境没跑」

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 38-03-PLAN.md — P3 `pgs_seek_probe_test.dart`（#18676 外挂 PGS 暂停态 seek 后读空：命中判据只看 `sub-start`，重载后等变化用订阅先行 `observeProperty('sub-start')`——编排者推导、未测，首测不通即停下报告；含样本完整性断言）；P5 `sub_webvtt_probe_test.dart`（#15172 WebVTT：外挂 VTT 两个时间点 + 内嵌 VTT 切轨）；P6 / P7 `sub_regression_guard_test.dart`（断言型回归守卫：`target-colorspace-hint` 默认 `auto`（mpv 0.42.0 默认值；2026-12-29 编排者勘误：原写 `no`，可否决）、零时长 `Dialogue` 行不丢——#18286 / #18532 / #18856）

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 38-05-PLAN.md — P8 / P9 内存观察（`test/fixtures/mem_probe_cell.dart`：`dart run` 而非 `dart test`，cell 自身按 PID 用 PowerShell 采样 Working Set / Private Bytes / Handles，只打印 `subi-mem-1` 证据行与最小二乘斜率、不断言数值——libass 模糊临时内存、DirectWrite 引用泄漏；旋钮 `sub-blur` / `sub-gauss` 不落地）；处置路线确认 + 停点 (a)（条件触发的 `blocking-human` 检查点）；`38-CONCLUSIONS.md` 结论表（六列、≥ 13 行、逐行 VERIFIED / CLAIMED / UNVERIFIED、本机 pin bundle 与 CI 腿分开记）

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 38-06-PLAN.md — 阶段收尾：U-B 推送检查点（`blocking-human`，等用户一个字；未裁定 = 不进入任一分支）→ 按裁定归档 CI 结论（push：编排者把各 job 的 `<workflow>/<token>: run=<id> conclusion=<词>` 写进本机 `evidence/ci-runs.txt`，执行器抄进 SUMMARY 与结论表）或保持「因环境没跑（未推送）」（no-push）；收尾守护六道（分支未变、HEAD 无 tag、提交范围在允许清单内、宿主文件 / 证据目录零提交、零补丁）

**Phase 38 收尾状态（2026-12-31）**：6/6 计划已执行；**SUBI-01…08 八条需求全部完成**。CI 共四轮（head `89d9f8d` / `b4ce5c2` / `c0e67ab` / `56ee9be`；用户 2026-12-31 三次裁定：修注释并推送重跑 / 守卫按 FFmpeg 版本分流 / 全修审查发现并再跑一轮），逐腿归档在 `38-CONCLUSIONS.md`「CI 腿结论」小节：
- 第 1 轮 12 绿 / 4 非绿（探针两处缺陷未运行；两条 macOS 腿被平台容量取消；Intel 腿红在 Homebrew 装依赖）。
- 第 2 轮：`sanitizers` 绿 → **#19053 实锤**（UBSan 报 `dec_sub.c:628:9` 空指针，`SUBLINES-PROBE exit=1`）；P7 守卫在 FFmpeg 9 腿上红（首句被丢、末句仍在）；发现 Windows 腿「假绿」（pwsh 只认最后一条命令的退出码）。
- 第 3 轮：P7 版本分流 + Windows 步骤改 `bash -e` 之后，除 Windows arm64 缩略图 H1 偶发失败（与字幕无关）与被跳过的 `integration-test` 外全绿。
- 第 4 轮（最终态）：**16 条腿里 15 条绿**（含三条 `integration-test` 与三平台通道套件；唯一非绿的是 record-only 的 Intel 腿，native-verify 整个 run 的结论是 `success`）；P7 的末句断言在三条 FFmpeg 9.1 腿上执行并通过；`timeout -k` 生效。
- Intel 腿（record-only）：第 1–4 轮均 `failed`（红在 Homebrew 装依赖，与本仓库代码无关；第 4 轮 native-verify 整个 run 仍是 `success`）；用户裁定不改工作流、如实记录。
- 代码审查两轮共 19 条（18 fixed / 1 skipped / open 0，`38-REVIEW-DISPOSITION.md`）；安全审计 `threats_open: 0`（`38-SECURITY.md`——不是「项目安全」的结论）；覆盖审计 `38-VALIDATION.md`（validated / PARTIAL）。CI 缺库门 `MPV_KIT_REQUIRE_LIBMPV=1` 已加（`d294bd1`，未单独跑轮，绿路径由下次 CI 验证）。
- **2027-01-02 验收完成**：36/36 验证项、7/7 UAT 结案，四组本机 Dart 测试 18/18 通过。用户接受 WebVTT 颜色偏差及 PGS 跳转后需重载的限制，确认执行记录。内嵌字幕恢复后行序可能变化。详见 `38-UAT.md` 与 `38-CONCLUSIONS.md` 末节。缺库门的 CI 接线待下一轮在线验证。

### Phase 39: SUBT 轨道管理与同步导航

**Goal**: Flutter 应用能用薄拼接 API 完整管理字幕轨道并逐条导航：`MpvTrack` 带齐 forced / image / externalFilename，`addSubtitle` 带 title / lang 与 mpv 原生 `cached` 标志（含 `memory://` 内存字幕），移除 / 重载 / 重扫不丢用户的选中状态，`sub-delay` / `sub-seek` / `sub-step` / `sub-text/ass` 可用且无轨时不静默；现有字幕代码的 CLEAN 以结案报告收口，公共 API 只增不破。

**Depends on**: Phase 37, Phase 38

**Requirements**: SUBT-01, SUBT-02, SUBT-03, SUBT-04, SUBT-05, SUBT-06, SUBT-07, SUBT-08, SUBT-09, SUBS-01, SUBS-02, SUBS-03, SUBS-04

**Success Criteria** (what must be TRUE):
  1. `MpvTrack` 新增 `forced` / `image` / `externalFilename` 三个可选字段（命名参数、默认 `false` / `null`、构造保持 `const`、`fromNode` 缺键不抛）；真实 bundle 上内嵌轨与外挂轨的标志位与外挂文件名读回正确。
  2. `addSubtitle(url, {select, title, lang, …})` 只增命名参数且现有调用零变化；flags 采用 mpv 原生三档 `select` / `auto` / `cached`——同名外挂已加载时 `cached` 直接选中、不重复加载；`memory://` 内存字幕可用，实测载荷范围 / 无扩展名时的内容探测 / 非 ASCII 字节 / 命令回复时序由 spike 钉死并固化为测试 + 文档（标注为受信输入）。
  3. `removeSubtitle(id)` 移除后 `subtitleTrack` 等状态一致；`reloadSubtitle([id])` 按 `externalFilename` 认领重载后的新轨并恢复原选中状态（#16580 守卫，形态由 SUBI-02 结论定）；`rescanExternalFiles({keepSelection = true})` 恒传 `keep-selection`，不切走用户手选的轨。
  4. 同步与导航可用：`sub-delay` 符号约定与「延迟跨 `open()` 是否自动保持」有实测结论并写入文档；`seekToSubtitle(count)`（`sub-seek`，跳到第 N 条起点）与 `stepSubtitle(count)`（`sub-step`，只挪字幕时间、画面不动）在无字幕轨或无 PTS 时返回明确结果而不是静默无操作；`sub-text/ass` 按需 getter（不绑定）可取当前字幕的 ASS 原文，`subtitleText` 供复制与 App 侧翻译接入的用法写入文档。
  5. 新成员登记 `api_freeze_test` 基线（只增不删不改），`MpvTrack` 变更过 `models_test` / `api_surface_test`；真实 bundle 测试覆盖含空格 / 中文 / `%` 的外挂路径（可 seek 的 WAV + `memory://` SRT，固定时间点 exact seek + 等 playback-restart 后断言属性值），三平台 CI 实测，dispose / `open()` 过渡期调用不崩溃；CLEAN 结案报告落盘——两个已证伪候选的证据加 `addSubtitle` flags 简化前后对照，零公共成员删除。

**验证分层**: `dart test`（`packages/mpv_kit`，真实 libmpv）+ CI 覆盖率门禁（不低于 80%）；外挂路径（空格 / 中文 / `%`）、`memory://`、`sub-seek` / `sub-step`、`sub-reload` 守卫在三平台 CI 实测，mock 不替代；api_freeze / api_surface / models 为反射与单元测试；`sub-delay` 跨 `open()` 行为在真实 bundle 实测。

**Research flag**: 标准模式，**无需 `--research-phase`**——仓库内先例齐全（`selectTrack` / `addSubtitle` / `setSubtitleDelay` 既有包装、`_bind` / `commandAsync`），能力 → 原语映射已 VERIFIED（`DOCS/man/input.rst:687-705, 745-753, 788-801`）。但第一个目标是两个 spike：`memory://`（载荷 / 探测 / 时序全部 UNVERIFIED，`stream/stream_memory.c:21-40` 不解码 `%`）与外挂路径。本阶段的 sweep 查询：`sub-add` 异步回复与 `track-list` 更新的先后；Windows 上 mpv 对反斜杠 / Unicode 路径的处理。

**阶段注意**:
- 硬依赖 Phase 38 的探针结论：`reloadSubtitle([id])` 的 #16580 守卫形态由 SUBI-02 定；本阶段不得早于 SUBI-01 的纯格式化提交。
- `sub-add` / `sub-reload` / `rescan-external-files` 都带隐式选择副作用且 `sub-add` 不返回轨道 id：`sub-add` 默认切主 `sid`、三条模式标志互斥（`auto+cached` 落回 `select`）；`sub-reload` 删除后重加并强制切主轨；rescan 默认 `reselect` 会切走用户手选的轨 → API 恒传 `keep-selection`。
- 三条命令都是异步命令：`await` ≠ 完成，App 需等 `track-list` 变更事件后再高亮新轨；dispose / `open()` 过渡期调用不崩溃（SUBT-09）。
- `MpvTrack` 构造保持 `const`、`fromNode` 缺键不抛；`mainSelection` 不做（双字幕未纳入，SUBT-F1）。
- `sub-seek` ≠ `sub-step`；无字幕轨或无 PTS 时 mpv 静默无操作（`player/command.c:6390-6438`）→ API 先检查并返回明确结果（名称与返回形态阶段内定）。`sub-ass-prune-delay`（Phase 41 的 MEM 旋钮）会使 `sub-seek` 失效——文档交叉引用。
- `sub-text/ass` 只做按需 getter、永不绑定（已绑定的 TICK 属性总数 ≤ 5）。
- CLEAN（用户裁定 ③，不重开）：两个原候选前提已被研究证伪——4 个别名（`subAssForceStyle` / `subAssHinting` / `subAssLineSpacing` / `subAssShaper`）是 mpv 仍生效的 `OPT_REPLACED` 别名且位于生成文件（公共 API，只增不破）；`selectTrack` 的 unknown→sid 映射（`player.dart:1260`）被 `api_surface_test.dart:184-186` 钉住。剩余 = `addSubtitle` 的 flags 一行简化（`player.dart:1264-1265`，与签名扩展是同一处代码）+ 结案报告。
- 测试 fixture：可 seek 的 WAV + `memory://` SRT（lavfi 不可精确 seek）；keep-open 规避先实测钉死；字幕断言用属性值不用 golden。
- 裁定结果：mode 采用互斥枚举，保留 select。导航返回三态枚举。受信内存字幕只记录 1 KiB 至 16 MiB 实测范围，不限制 API。
- **Phase 38 结论表输入（2026-12-29 用户裁定；证据 `.planning/phases/38-subi/38-CONCLUSIONS.md`、38-05-SUMMARY「后续阶段输入」）——`sub-file` 陷阱 → 文档 + 创建时提醒**：经 libmpv 创建时设置 CLI 专用别名只会 `option not found`，并被 `Mpv.create` 记进 `ignoredOptionsForTesting` 后继续（静默失效；38-05 首测因此全程无字幕轨）。清单 = `native/mpv/options/options.c` 里全部 6 个 `OPT_CLI_ALIAS`：`script`（:561）/ `script-opt`（:563）/ `sub-file`（:730）/ `audio-file`（:732）/ `cover-art-file`（:734）/ `external-file`（:740）。提醒 = 只打日志提示，不报错、不中断、不改行为；文档写明创建时用运行时选项名（`sub-files` / `audio-files` 等）或 `open(url, options: …)`（走 CLI 解析）。同时把 #18676 的文档配方「每次 seek 后 `sub-reload`」随本阶段 `reloadSubtitle` 的文档一并落地（编排者采纳执行器建议，可否决）。
- 路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；`player.dart` / `models.dart` 改动前跑一次 code-review-graph 影响面查询并留痕。

**被依赖（硬 / 软）**: Phase 40（硬——`MpvTrack.externalFilename` / `forced` / `image` 与 `cached` 原语供 SUBY-11 / 12 / 14）、Phase 41（硬——MEM 测的是本阶段定型的 API 路径）。

**Plans**: 7/7 已执行，详见 [验证记录](phases/39-subt/39-VERIFICATION.md)。

- [x] 39-01 轨道字段和外挂元数据
- [x] 39-02 路径、内存和延迟探针
- [x] 39-03 移除、重载和重新扫描
- [x] 39-04 内存与特殊路径回归
- [x] 39-05 cached 复用模式
- [x] 39-06 导航与按需 ASS 文本
- [x] 39-07 创建选项提醒与 CLEAN 报告

### Phase 40: SUBY 样式 + 加载策略

**Goal**: 字幕组的特效字幕在默认配置下保真，第三方外挂字幕「点开即用」：零逻辑 `SubtitleStyle` 值对象与 `sub-ass-override` 档位枚举只下发用户显式设置的字段；启动期类型化配置默认 `sub-auto=fuzzy`、按系统语言带别名写 `slang`；覆盖界面 8 种语言的字幕语言表只提供纯数据与查表函数——不改 mpv、不做字体包、不覆盖字幕自带设计。

**Depends on**: Phase 37, Phase 38, Phase 39

**Requirements**: SUBY-01, SUBY-02, SUBY-03, SUBY-04, SUBY-05, SUBY-06, SUBY-07, SUBY-08, SUBY-09, SUBY-10, SUBY-11, SUBY-12, SUBY-13, SUBY-14, SUBY-15

**Success Criteria** (what must be TRUE):
  1. **样式面**：`SubtitleStyle` 是唯一的零逻辑值对象（`const` 构造 + `final` 字段 + `Map<String, String> toOptions()`，对齐 `MpvResumeOptions`，无 copyWith / `==`，不引入 `dart:ui`），字段一一映射 `sub-*` 选项名、不含 `sub-delay` / `sub-visibility`；`sub-ass-override` 档位枚举覆盖 mpv 五档 no / yes / scale / force / strip 并附与 PotPlayer 四档的映射文档；应用策略——构造期与 `resume?.toOptions()` 同一次序注入、raw options 后置覆盖、运行期只写 diff 且「重建字幕轨」的选项先写（最终形态由 SUBI-02 的 #19022 结论定）、`sub-font-provider` / `sub-fonts-dir` 只放启动选项；no / yes / scale / force × SRT / ASS 组合矩阵在真实 bundle 上通过。
  2. **启动期策略**：`sub-auto` / `subs-fallback` 枚举 + 选项映射（先例 `MpvReplayGain`），`slang` / `sub-file-paths` / `sub-codepage` 走既有 `options` map；默认 `sub-auto` → `fuzzy`（有意偏离 mpv 默认 `exact`，差异与副作用写入文档）、`subs-fallback` 保持 `default`、`subs-with-matching-audio` 保持 `yes`；`Player` 默认按系统语言（`Platform.localeName`）写 `slang` = 规范写法 + 该语言全部别名，App 显式传 `slang` 时不覆盖；真实 bundle 上「jpn(default) + chi」内嵌样本与「chs + eng」外挂样本按语言被自动选中。
  3. **字幕语言表**：一张纯数据常量表覆盖界面 8 种语言（中文简 / 繁 / 未标明、英语、西班牙语、法语、日语、韩语、马来语、越南语）的四类别名（标准代码 / 非标准英文写法 / 本地文字与中英文名 / 双语组合）与三种语言名写法（中文名 / 英文名 / 本地文字），SUBY-12 / SUBY-14 共用；配套只有纯函数——别名 → 语言记录、文件名 → 语言（从末尾分段查表、大小写不敏感、NFC / NFD 并收）、`MpvTrack` → 显示语言（外挂轨优先按 `externalFilename` 解析）；一致性单测钉死「每个别名只属于一个语言 / 变体」，未收录的后缀与语言码原样返回；零逻辑、零依赖、不改 mpv、不做文件扫描。
  4. **特效保真 + 字体 + 编码**：默认配置不覆盖字幕自带设计（`sub-ass-override=scale`、`embeddedfonts=yes`、`sub-hinting=none`、`sub-ass-use-video-data` 默认），`SubtitleStyle` 只下发显式设置的字段；含 `[Fonts]` 内嵌字体（系统未安装的独立改名字体）与典型特效（移动、缩放、旋转、模糊、裁剪、矢量绘图）的 ASS 样本在真实 bundle 上证实内嵌字体被真正使用；`Player` 不设置 `sub-fonts-dir`、不做字体包，文档写清字体来源三点与 `sub-fonts-dir` 的内存代价；六目标各验一次 GBK / Big5 自动识别与 `sub-codepage` 强制覆盖。
  5. **诚实边界 + 调研裁定 + 多语言验证矩阵**：文档标注 `sub-filter-jsre`、SRV3 / YouTube 字幕不可用与 Windows 上 `sub-filter-regex` 静默无效，不提供过滤器 API；「成熟播放器字幕体验与技术细节」调研结论已落 `research/ADVISORY-players-subtitle-ux.md` 并逐项裁定哪些缺口由文档 / example 默认值弥补；界面 8 种语言各一组完整验证（文件名识别 / 自动发现与挑选 / 旧编码 / 文字取回 / 出图）留证据，只增加测试与样本。

**验证分层**: 纯 Dart 单测（语言表一致性、`SubtitleStyle.toOptions()`、枚举映射、`MpvTrack` → 显示语言）；组合矩阵、自动挑选、特效保真样本、编码识别在真实 bundle 六目标 CI；内嵌字体「被真正使用」的证明手段阶段内定（libass 字体选择日志，或与去掉 `[Fonts]` 段的同一样本截图对照）；出图的 Linux 腿记录所用字体并写进文档；Windows / macOS 用系统自带字体。

**Research flag**: 标准模式，**无需 `--research-phase`**——仓库内先例齐全（`MpvResumeOptions`、`MpvReplayGain`），能力 → 原语映射与 mpv 默认值已 VERIFIED（`options/options.c`、`DOCS/man/options.rst`、`player/loadfile.c:668-745`），`research/ADVISORY-players-subtitle-ux.md` 已落盘（SUBY-09 的调研半边完成，只剩逐项裁定）。本阶段的 sweep 查询：Windows bundle 的 iconv 来源与码表覆盖（gap #5）；`GetUserPreferredUILanguages` 在真实 zh-CN Windows 上的返回形态；CI hosted runner 的 CJK 字体情况。

**阶段注意**:
- 硬依赖 Phase 38 的 #19022 结论（应用策略，SUBY-03）与 Phase 39 的 `MpvTrack.externalFilename`（语言表解析，SUBY-12 / 14）。
- **保真红线（默认不触碰）**：`sub-ass-override`（默认 `scale`，绝不默认 `force` / `strip`）、`embeddedfonts=yes`、`sub-ass-use-video-data=all`、`sub-ass-vsfilter-color-compat=basic`、`sub-hinting=none`、`sub-ass-scale-with-window=no`；IINA 面板警告「Setting style options for ASS subtitles may break rendering」原样进文档。不要设置 `blend-subtitles`（默认 no；mpv#19042 旋转错位，CLAIMED）。
- HARD 项完整清单（`options/options.c`，运行期写入会重建字幕轨 = #19022 / #19050）：`sub-ass` :318、`embeddedfonts` :332、`sub-ass-style-overrides` :333-334、`sub-ass-styles` :335-336、`sub-lavc-o` :352、`sub-ass-override` :390-396、`secondary-sub-ass-override` :397-403。
- 弱设备「关闭特效」逃生口 `strip` 只写文档配方，不做默认、不做单独 API（调研结论：无成熟播放器默认覆盖 ASS 样式）；「只覆盖字体名」= force + `sub-ass-style-overrides` 仅含 FontName，走文档配方。
- 启动期类型化配置 = 枚举 + 选项映射，不新增值对象（用户裁定 ②）；`sub-auto=fuzzy` 是有意偏离 mpv 默认 `exact`（D-EXT-1）——副作用：同名沾边的字幕也会成为轨并在面板中列出，文档写明。
- `slang` 默认清单（D-EXT-2 / D-EXT-7）：系统语言的规范写法 + 表里全部别名；非 ASCII 别名在 `slang` 里不产生匹配（mpv 文件名猜测只出 ASCII，`misc/language.c:301-386`），保留无害；系统语言 → 表记录的对应关系是表里的数据不是分支逻辑（`zh_TW` / `zh_Hant` → 繁体，未标明取简体；`es_419` → 西班牙语）。
- 字幕语言表是用户明确授权的「Dart 侧智能逻辑」唯一例外（裁定 ⑫ ⑬）：只加纯数据表、查表函数与测试，不改 mpv、不做文件扫描；别名清单用户 2026-12-27 已审（REQUIREMENTS SUBY-12 附录）；执行中发现漏了常见写法按纯数据加行，不算范围变更；歧义项（`us` / `uk` / `cn` / `tw` / `hk` / `mo` / `sc` / `bahasa` / `日本`）按已审清单执行；有意未收 `lat` / `la`、`id` / `ind`。
- `subs-fallback` / `subs-with-matching-audio` 保持 mpv 默认（D-EXT-5 / 6，不重开）；字体包不做（D-EXT-4）；`sub-fonts-dir` 只留文档配方——libass 加载字体目录不递归、目录内每个文件（除 `.` 开头）完整读入内存并永久保留、无去重 → 增量 ≈ 目录内全部文件大小之和（`libass/ass_fontselect.c:163-187` → `libass/ass_library.c:106-128`）；中文路径可用（`libass/ass_filesystem.c:271-276, 291-326`）。
- SUBY-09：调研已落盘，本阶段只做「逐项裁定哪些缺口由文档 / example 默认值弥补」；其中标注「超出薄拼接边界」的项（在线字幕搜索、文件改动自动重载、`sub-lines`）已被用户裁定不纳入 / 推迟，不重开。
- 编码：`--sub-codepage` 默认 `auto`，判定顺序 = 显式 `+` → UTF-8 探测 → 指定码表 → uchardet → `UTF-8-BROKEN`（`DOCS/man/options.rst:2932-2945`）；uchardet 0.0.8 已编入全部目标；只补测试与文档、不改构建。其它界面语言的旧编码样本（Shift_JIS / EUC-JP / EUC-KR / CP949 / Windows-1258 / Windows-1252）随 SUBY-15。
- Windows 上 `sub-filter-regex` 选项被接受但静默无效——API 不得把「设置成功」当「生效」。
- HiDPI 清晰度由宿主帧缓冲的物理像素决定（渲染分辨率 = FBO 物理像素尺寸，`opengl/libmpv_gl.c:70,81` → `vo_gpu_next.c:1904-1907`），无需额外选项，文档注明。
- 15 条需求偏重：规划时按波次拆分（样式值对象与档位 → 启动期配置 → 字幕语言表 → 特效保真样本 → 编码与多语言验证矩阵 → 文档与调研裁定）；全部共享 `player.dart` 构造函数与 `api_freeze` 基线，串行、同一执行者。
- 阶段级待裁定：`SubtitleStyle` 的字段清单；example 默认值是否演示 `slang` / `sub-auto`。
- **Phase 38 输入（2026-12-31 用户裁定；证据 `.planning/phases/38-subi/38-CONCLUSIONS.md`、第二轮 CI run 52920857502）：FFmpeg ≥ 9（libavformat 63.x）的 `assdec.c` 在零时长 `Dialogue` 标记后丢首句**（mpv#18532 / #18856）——实测：macOS 与 Windows x64 腿（libavformat 63.16.100）在 t=1.0 读到的 `sub-text` 为空，Linux 腿（60.16.100）读到 `First line`；本机 pin bundle 是 FFmpeg 8.1.3，不丢。库层改不了 FFmpeg 的 demuxer，所以这是**文档化的已知限制**：写进字幕保真文档与 `SubtitleStyle` / 加载策略的说明（外挂 `.ass` 含零时长标记时，FFmpeg ≥ 9 的宿主会丢首句），并纳入特效保真样本的验证矩阵；P7 守卫按版本钉住两种行为（`packages/mpv_kit/test/sub_regression_guard_test.dart`）。
- 路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；`player.dart` / 新文件改动前跑一次 code-review-graph 影响面查询并留痕。

**被依赖（硬 / 软）**: Phase 41（硬——MEM-03 复用 SUBY-08 内嵌字体样本；默认选项定型后才能测内存）。

**Plans**: TBD

### Phase 41: MEM 250 MiB 字幕开启硬门

**Goal**: 字幕开启状态下的运行内存有可信数字与可复现配方：先测不可约地板，再按序评估 mpv 原生旋钮并把副作用入表；1080p + SRT 与 1080p + ASS 按文档推荐配方时 Working Set 与 Private Bytes 均 < 250 MiB；旋钮只写文档配方、不进 `Player` 默认 options；推荐配方不达标或旋钮副作用不可接受时停下交副作用表，发布不启动。

**Depends on**: Phase 37, Phase 38, Phase 40

**Requirements**: MEM-01, MEM-02, MEM-03, MEM-04, MEM-05, MEM-06, MEM-07

**Success Criteria** (what must be TRUE):
  1. 不可约地板已测并落盘：libass + 字体 provider 初始化 + 最小 SRT 在 pin 的 bundle、默认 GPU 后端上的 Working Set / Private Bytes（软件渲染回退单独记录并注明 `RenderBackend`），与无字幕基线（244.5–248.2 MiB，Phase 35）的差值有数。
  2. 两场景 1080p + SRT、1080p + ASS 按文档推荐配方配置时 Working Set 与 Private Bytes 均 < 250 MiB（Windows 真机为硬门，CI 数值只作相对参考，沿用 PERF-01 口径）；默认配置的实测值同时记录。
  3. PGS 位图字幕、重特效 ASS（大量动画 / 模糊 / 矢量绘图）、内嵌字体的 ASS / MKV（复用 SUBY-08 同一份样本）三种场景的内存增量单独记录、不设门；硬门口径明确只针对不带外置字体目录的配置，`sub-fonts-dir` 的增量（≈ 目录内全部文件大小之和）只写文档。
  4. 旋钮按序评估并入副作用表，每项附前后数值：① `sub-ass-prune-delay` ② `sub-glyph-limit` / `sub-bitmap-max-size`（连同 OSD 对应项）③ `embeddedfonts=no` ④ blur / gauss = 0；基线 = libass 缓存默认值（10000 字形 / 128 MiB 位图 / 64 MiB 合成，`libass/ass_render.h:43-47`，经 `sub/sd_ass.c:290` 的 `ass_set_cache_limits` 生效）；推荐配方只写文档、由 App 按需开启，`Player` 默认 options 零改动。
  5. 测量窗口卫生成立（窗口内 `pause == false && core-idle == false`；keep-open 规避先实测钉死）；缩略图 worker（34-09 冻结的 `mpvPinnedWorkerOptions`）是否解码字幕轨有实测记录；两个停点被遵守——证实需要 `sid=no` 则停下问用户（MEM-06）；推荐配方下仍不达标或达标所需旋钮有不可接受的可见副作用 → 停下交副作用表（MEM-07），不自行放宽口径，Phase 42 / 43 不启动。

**验证分层**: Windows x64 真机为硬门（唯一真机，pin 的 bundle，默认 GPU 后端，双指标）；CI 数值只作相对参考；软件渲染回退单独记录并注明 `RenderBackend`；缩略图 worker 的字幕轨解码为只测记录；副作用表以可见效果描述 + 前后数值呈现。

**Research flag**: **需要 `--research-phase`**——地板、各旋钮收益与副作用、PGS 增量、sw 回退增量均无数据；1080p fixture 来源待定（gap #24）；方法可借 v0.1.1 P0–P2「先测量后动手」先例与 Phase 35 的 PERF-01 口径。本阶段的 sweep 查询：mpv / libass issue tracker 中 `sub-ass-prune-delay` / `sub-glyph-limit` 的使用报告；libass master 的内存相关修复（0.17.6 跟踪，只记录不升级）。

**阶段注意**:
- **先测后调**：第一步测不可约地板（MEM-01），再按序评估旋钮。无字幕基线 244.5–248.2 MiB → 余量仅 1.8–5.5 MiB；libass 默认位图缓存 128 MiB + 合成缓存 64 MiB、字形 10000；研究判断「大概率旋钮救不回来」但零实测——不得预设结论。
- **停点 (b)——内存副作用**：(i) MEM-06 缩略图 worker 被证实解码默认字幕轨且需要 `sid=no` → 停下问用户（34-09 冻结纪律）；(ii) MEM-07 推荐配方下仍不达标，或达标所需旋钮有不可接受的可见副作用 → 停下交副作用表，REL 不得启动。呈报格式：问题 / 已核实事实 / 可选方案与后果 / 建议。
- 旋钮的可见副作用（供副作用表）：`sub-bitmap-max-size` / `sub-glyph-limit` 调小 → 缓存驱逐、重栅格化 CPU 升高（不丢字）；`sub-ass-prune-delay` → 反向播放 / 回退 seek 到已修剪事件的渲染与 `sub-seek` 失效（`libass/ass_render.c:3439-3440`）；`embeddedfonts=no` → 引用内嵌字体的样式回退系统字体；`sub-font-provider=none` → 缺字 / 方块。
- 用户裁定 ⑦：旋钮只写文档配方、由 App 按需开启，不进 `Player` 默认 options。
- 测量窗口卫生：keep-open 在 EOF 写的是用户 pause 标志且后续 `loadfile` 不清 → `keep-open-pause: no`（CLAIMED 待实测）或长片段 + loop 先实测钉死；`sub-visibility=no` 不是内存旋钮（释放须 `sid=no`）；`sub-auto=all` 让每条外挂文本轨整文件驻留；`demuxer-max-bytes` 只记录不轻动；MEM 场景保持 `sub-ass=yes`；失败的 integration test 留挂起进程 → 清理。
- 软件渲染回退链下字幕走 CPU 混合（`osd_draw_on_image`），内存画像与 GPU overlay 不同 → sw 单独记录并注明 `RenderBackend`。
- PR #18991（packer 池化，已合并、未进 0.42.0）只在实测命中其针对的问题（晚帧每帧整幅拷贝）时按严格阶梯 backport 为 `0013-*.patch`——走 Phase 38 SUBI-05 的 backport 路径（GNU patch 生成、无 CRLF、`UPSTREAM.md`、六目标 CI + sanitizers 全绿）；不命中就不带。
- MEM-03 复用 SUBY-08 的内嵌字体 ASS 样本；PGS 样本来自 SUBI-07 的入库 fixture（DTS = 0 的合成样本，记录局限）。
- libass master 的未发布修复只跟踪（0.17.6），不升级。
- 阶段级待裁定：1080p fixture 来源；推荐配方最终取哪几档；副作用的「不可接受」判据由用户在停点裁定。
- **Phase 38 结论表输入（2026-12-29 用户裁定；证据 `.planning/phases/38-subi/38-CONCLUSIONS.md`）**：(i) 重模糊 ASS 的内存用 ≥720p / 1080p 载体、strip / yes 两段分进程重测，归入成功标准 3「重特效 ASS」（只记录、不设门）——Phase 38 在 160x90 载体上得到的数字（`sub-ass-override=strip` 与 `yes` 的 Working Set / Private Bytes 差值落在无字幕基线的进程级增长之内）只是下界量级，不能据此下「模糊不费内存」的结论；(ii) DirectWrite 句柄随访：≥100 次迭代 + 按句柄类型看差值 + 强制 GC 对照（只记录）——Phase 38 的 30 次迭代里私有内存不涨（250.1 → 250.4 MiB），句柄 185 → 242 是观察、未判定。
- 路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；本阶段预期零 `lib/` 改动（只加测量脚本与文档），若需要改代码即偏离「只调原生旋钮」，先停。

**被依赖（硬 / 软）**: Phase 42（软——MEM 停点未过不做发布准备）、Phase 43（硬——MEM-07 不达标则 REL 不得启动）。

**Plans**: TBD

### Phase 42: SPM macOS SwiftPM 可行性验证

**Goal**: `mpv_kit_video` 的 macOS 插件是否加 SwiftPM 支持，由托管 macOS runner 上的一次可行性验证决定：SwiftPM 包目录 + `Package.swift` + 共享渲染器头文件搜索路径，不改任何原生代码语义；全绿才采用（pub 平台分 10 → 20），任一不绿则回到 150 分并记录原因；CocoaPods 与 SwiftPM 双通道保持可用。

**Depends on**: Phase 37, Phase 41

**Requirements**: SPM-01, SPM-02, SPM-03

**Success Criteria** (what must be TRUE):
  1. SwiftPM 包目录 + `Package.swift` + 共享渲染器头文件搜索路径在托管 macOS runner 上完成可行性验证（阶段 `--research-phase`），原生代码语义零改动，podspec 未删除。
  2. 采用条件逐条判定并记录：macOS 两条 CI 腿（macos-15 gating、macos-15-intel）+ macOS 集成测试 + 其余平台 CI 全绿才采用；任一不绿 → 回退到 150 分并在文档记录原因，不带病发布。
  3. 阶段结论是一份明确的「采用 / 不采用」裁定记录，每条判定都能定位到托管 runner 的一手日志（用户本机无法验证）；Phase 43 的 pana 目标（mpv_kit_video 150 或 160）直接引用它。

**验证分层**: 托管 macOS runner 一手日志（macos-15 gating、macos-15-intel）+ macOS 集成测试 + 其余平台 CI；golden 复验（macOS 原生插件在保护面内）；用户本机为 Windows，无法验证。

**Research flag**: **必须 `--research-phase`**（SPM-01）——macOS SwiftPM 支持的可行性与工作量完全未研究；Flutter 当前版本对无 SwiftPM 的 macOS 插件是否仍要求 CocoaPods 未核实（gap #13）。本阶段的 sweep 查询：Flutter 插件 SwiftPM 迁移的官方指引与已知坑；IINA / media-kit 的 `libmpv-darwin-build` 在 SwiftPM 下的先例。

**阶段注意**:
- 用户裁定 ④：REL 前先做可行性验证，托管 macOS runner 全绿才采用，否则回到 150 分；授权范围 = 「macOS SwiftPM 仅做可行性验证、全绿才采用」。
- pana 平台分三档——无平台 0；`(hasWebPlatform && !isWasmReady) || isDarwinLegacyNativeBuild` → 10；其余 20（`multi_platform.dart:172-186`，tag 0.23.19），与平台数量无关；mpv_kit_video 10/20 的成因 = macOS 插件没有 `macos/mpv_kit_video/Package.swift`；补 Android / iOS 声明不改变分数（Out of Scope）。
- 触碰 macOS 原生构建布局（`macos/Classes/` → SwiftPM 包目录、共享渲染器头文件搜索路径、`Package.swift` 链接设置）——macOS 原生插件在保护面内：**不改原生代码语义的布局调整在授权内；任何需要改渲染代码语义 / `RenderBackend` 生命周期的改动 → 停点 (c)，停下要用户授权**。呈报格式：问题 / 已核实事实 / 可选方案与后果 / 建议。
- macOS hosted 腿的已知 infra 风险：macos-15 零步取消（WINDOWS #4/#5 签名）、macos-15-intel brew link 失败（32-06 #11 同类）——infra 红不是「不绿」，按既有先例如实记录并交用户裁定，不 rerun 到绿。
- 不带病发布：任一不绿 → 回退 150 并在文档记录原因（SPM-02）；不删除 podspec（SPM-03）。
- 排在 Phase 41 之后是软顺序（MEM 停点未过则不做发布准备）；硬约束只有「先于 Phase 43」。
- 路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；`macos/` 布局改动前跑一次 code-review-graph 影响面查询并留痕。

**被依赖（硬 / 软）**: Phase 43（硬——REL-10 的 pana 目标取决于 SPM 裁定）。

**Plans**: TBD

### Phase 43: REL v0.1.11 发布 + pub 页面

**Goal**: 三包以 0.1.11 到达消费者，pub 页面完善到诚实上限：描述 ≤180 字符、各包 example、`dart format` 全量 + CI 格式门禁、依赖下界改真实最低版、本地 pana 预评分达标；门禁全绿后停下要用户 go，再走 tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包；收尾清除过程产生的临时文件并把新版本技术细节完整写入长期记忆。

**Depends on**: Phase 37, Phase 38, Phase 39, Phase 40, Phase 41, Phase 42

**Requirements**: REL-06, REL-07, REL-08, REL-09, REL-10, REL-11, REL-12, REL-13

**Success Criteria** (what must be TRUE):
  1. 三包版本 0.1.11 + CHANGELOG（`tools/check_consistency.dart` 通过）；description 缩到 60–180 字符（现 213 / 191 / 202）；各包根目录 `example/` 诚实可运行、`dart analyze` 零错、进入发布归档；`dart format` 全量落地（保护面两文件已在 Phase 38 完成）并加 CI 格式门禁（`dart format --output=none --set-exit-if-changed`）。
  2. 依赖下界以实测定稿：`mpv_kit_video` 对 `mpv_kit` 改为真实最低版（`^0.1.10` 或 `^0.1.11`，以 `flutter pub downgrade && flutter analyze` 实测），`mpv_kit_libs` 下界按 bundle pin；本地 pana 预评分达到 mpv_kit / mpv_kit_libs 160、mpv_kit_video 150（Phase 42 采用 SwiftPM 则 160），发布当日复核 pana 口径。
  3. 文档同步完成：`SECURITY.md` SC-3 随 bundle pin 更新、`UPSTREAM.md`（如有新补丁及其写死计数处）、README 字幕章节与诚实边界——pub 页面文档与实际能力一致，不声称 SRV3 / YouTube 字幕、`sub-filter-jsre`、Windows regex。
  4. 发布链逐步门控且有运行记录：六目标 CI + golden + 各阶段 VERIFICATION 全绿 → **停下要用户 go** → tag → GitHub Release（stable + Latest，创建即带 `--latest`）→ bundle pin（先 push 再发 libs）→ pub.dev 三包 0.1.11（顺序 mpv_kit → mpv_kit_libs → mpv_kit_video，每包先 `--dry-run`）；任何失败立即停下汇报，绝不推红；未获 go 的发布动作一个都没有发生。
  5. 里程碑收尾完成：过程产生的临时文件（`.planning/tmp/v0111-pre/` 下的下载、格式化模拟、评分与 issue 缓存、`adv-ladder/` 隔离取证目录、各 `.mimosa/` 等）先列清单并确认无规划文档 / 证据台账引用，再删除并汇报删了什么；新版本技术细节（裁定与日期、已核实事实及 file:line、坑、未做事项及原因）完整写入长期记忆，信息不失真。

**验证分层**: 本地 pana（pana 会修改被分析目录，须先拷贝再 `dart pub global run pana <目录副本>`）、`flutter pub downgrade && flutter analyze`、`dart format --output=none --set-exit-if-changed`；发布链每步的运行记录（workflow run id、Release 资产 SHA256SUMS 自证、`dart run tools/pin_bundles.dart --check`、pub.dev 版本页）；不为演练「失败即停」而制造真实失败或真实发布。

**Research flag**: 标准模式，**无需 `--research-phase`**——pana 机制已 VERIFIED（源码 tag 0.23.19 与实时页面对账）；example 形态与依赖下界在阶段内定。阶段从读取 `.github/workflows/release.yml`（v0.1.10 的 `--latest` 双位点修复已在）与三包 `pubspec.yaml` 开始。本阶段的 sweep 查询：pub.dev 当日实际部署的 pana 版本与评分口径。

**阶段注意**:
- **停点 (d)——不可逆发布 go**：六目标 CI + golden + 各阶段 VERIFICATION 全绿后**停下要用户 go**，之后才 tag → Release → pin → pub.dev；呈报格式：问题 / 已核实事实 / 可选方案与后果 / 建议。批准路线图不等于批准发布；MEM-07 不达标则本阶段不启动。
- 发布顺序硬约束（`36-GATE.md:183,187-188` 先例）：mpv_kit → mpv_kit_libs → mpv_kit_video；pin 提交先 push 再发 libs；每包先 `--dry-run`；Release 创建即带 `--latest`；`git push <target>` 会带上全部祖先；任何失败立即停、绝不推红；pub.dev 版本号不可复用。
- `dart format` 全量：研究测算影响 mpv_kit 21 个文件（lib 8 / test 13）、mpv_kit_video 10 个（lib 5 / test 5）、mpv_kit_libs 2 个；保护面内两文件已在 Phase 38（SUBI-01）格式化，本阶段只做其余文件 + CI 格式门禁；生成文件（`options.dart` / `catalog.dart`）经 `gen + format` 双跑字节一致，不手改。pana 未计入 `test/` 下格式问题的原因未核实（三包均无 `.pubignore`）——阶段内核对。
- 依赖下界：`mpv_kit` 至少 `^0.1.10`（Anime4K 自 0.1.8、`ThumbnailEngine` 自 0.1.10）；若 0.1.11 的 example 用到新字幕 API 则 `^0.1.11`——以 `flutter pub downgrade && flutter analyze` 实测定稿；`mpv_kit` 必须先于 `mpv_kit_video` 发布。
- example 形态（单文件 vs 嵌套 Flutter 应用、是否加入 workspace；`mpv_kit_libs` 作为 hooks 包的「诚实示例」形态）阶段内定。
- `UPSTREAM.md` 同步：若 Phase 38 / 41 落了 `0013-*.patch`，补丁数写死处一并更新（`UPSTREAM.md:60`、`SECURITY.md:38`、`.claude/CLAUDE.md:52,309`）。
- REL-13 收尾（用户 2026-12-27 要求）：① 临时文件先列清单（`.planning/tmp/v0111-pre/` 下的下载、格式化模拟、评分与 issue 缓存、`adv-ladder/` 隔离取证目录、SUBI-08 留下的各 `.mimosa/`）并确认无规划文档 / 证据台账引用，再删除并汇报删了什么；② 技术细节写入长期记忆：裁定与日期、已核实事实及 file:line、坑、未做事项及原因——信息不失真。
- 不为 pub 分数添加 Android / iOS 空壳声明（pana 平台分与平台数量无关）；移动端渲染后端另立里程碑。
- `SECURITY.md` SC-3 行随 bundle pin 更新；`bundles.dart` 只经 `dart run tools/pin_bundles.dart` 重写（不手改）。
- **Phase 38 输入（2026-12-31）：发布说明与 pub 页面要写明已知限制**——FFmpeg ≥ 9（libavformat 63.x）上，零时长 `Dialogue` 标记会让外挂 `.ass` 丢首句（mpv#18532 / #18856；Phase 38 第二轮 CI 实测，Phase 40 的文档已覆盖）。若发布用的 macOS 构建链走 Homebrew FFmpeg 9，这一点必须在 release note 里显式写出。
- 路由：本阶段经 Phase 37 Skill，计划文档含「路由」行；pubspec / workflow 改动前跑一次 code-review-graph 影响面查询并留痕。

**被依赖（硬 / 软）**: 无（里程碑收尾）。

**Plans**: TBD

## Progress

**Execution Order:**
v0.1.8: 23（内含 RESZ-01 并行轨道）→ 24 → {25, 26 可互换} → 27 → 28（已发布 2026-12-03）；v0.1.9: 29 → 30 → 发布（已发布 2026-12-04）
v0.1.10: 31 → 32 → 33 → 34 → 35 → 36（已发布 2026-12-19；32 软依赖 31，33 硬依赖 32，34 硬依赖 32、软依赖 31 / 33，35 依赖 31–34，36 依赖全部前序阶段）
v0.1.11: 37 → 38 → 39 → 40 → 41 → 42 → 43（进行中；38 硬依赖 37，39 硬依赖 38，40 硬依赖 38 / 39，41 硬依赖 40，42 软依赖 41、硬先于 43，43 依赖全部前序阶段；MEM-07 不达标则 42 / 43 不启动）

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 23. VENDOR 换基座 | v0.1.8 | 4/4 | Complete    | 2026-11-30 |
| 24. LCYC 基线重验 | v0.1.8 | 2/2 | Complete    | 2026-12-01 |
| 25. PLIST 播放列表 | v0.1.8 | 2/2 | Complete    | 2026-12-01 |
| 26. A4K Anime4K | v0.1.8 | 5/5 | Complete    | 2026-12-02 |
| 27. RESZ 平滑分辨率切换调查 | v0.1.8 | 3/3 | Complete    | 2026-12-02 |
| 28. LEGAL 合规与发布 | v0.1.8 | 4/4 | Complete    | 2026-12-03 |
| 29. 死代码与潜伏 bug 清理 | v0.1.9 | 5/5 | Complete    | 2026-12-03 |
| 30. Context7 数据与代码安全性验证 | v0.1.9 | 2/2 | Complete    | 2026-12-04 |
| 31. FLKE playlist 测试竞态根因加固 | v0.1.10 | 5/5 | Complete    | 2026-12-11 |
| 32. LIFE C-#5 `Mpv.dispose()` 异步拆除 | v0.1.10 | 6/6 | Complete    | 2026-12-12 |
| 33. LIFE C-#6 method channel 陈旧句柄守卫 | v0.1.10 | 7/7 | Complete（达成裁定 LIFE-ATTAIN: a——windows/macOS hosted INFRA-UNMEASURED 注记） | 2026-12-12 |
| 34. THMB 播放列表缩略图 | v0.1.10 | 9/8 | Complete    | 2026-12-18 |
| 35. PERF 死代码清理与实测效率 | v0.1.10 | 4/4 | Complete    | 2026-12-18 |
| 36. REL v0.1.10 自动发布 | v0.1.10 | 3/3 | Complete（36-02 发布门首判 **GATE: RED**，红项经用户裁定与 T0 / intel 加固后转绿；36-03 发布链完成） | 2026-12-19 |
| 37. ROUT GSD 任务路由 Skill | v0.1.11 | 1/1 | Complete    | 2026-12-28 |
| 38. SUBI 社区字幕问题验证与根治 | v0.1.11 | 6/6 | Complete | 2027-01-02 |
| 39. SUBT 轨道管理与同步导航 | v0.1.11 | 7/7 | Complete | 2027-01-02 |
| 40. SUBY 样式 + 加载策略 | v0.1.11 | 0/0 | Not started | - |
| 41. MEM 250 MiB 字幕开启硬门 | v0.1.11 | 0/0 | Not started | - |
| 42. SPM macOS SwiftPM 可行性验证 | v0.1.11 | 0/0 | Not started | - |
| 43. REL v0.1.11 发布 + pub 页面 | v0.1.11 | 0/0 | Not started | - |

（v3.1 的 Phase 18-22 已被 v0.1.1 取代，从未执行，见上方 ⛔ 历史节。）
