# infra-ci-2026-12 决策记录（DECISIONS）

**用途：** 授权跨阶段 CI-gates 迷你周期（Route A pending-fact 清算）的决策与推送闸门记录源。本周期非 roadmap phase；STATE 注记只经 `state update`。本文件按 33-07 §B 形制落盘：**裁定前不提交**（批准后裁定行随 docs 提交落盘、再推送派发）。

---

## §. 推送闸门——授权清算周期、单次派发（Task 2 落盘，2026-12-12）

**待推送范围（闸门时审阅对象）：** `origin/feat/mpv-master-upgrade`（本地引用 = be649bd，33-07 派发 run 48962727631 的尖端）→ 拟批 HEAD **`1c9df4dc712045e83c7a922c51dbb7cd7e05af69`**（短 sha **`1c9df4d`**），共 14 个提交，合计 20 文件 +1130/−87。推送形态 = 快进、不 force、不推 tag；触发 = 本周期唯一一次 `gh workflow run native-verify.yml`（attempt=1、零 rerun）。

**逐文件清单（按归属；保护面审计随附）：**

- 33 复审修复链（be649bd..9945ecd，phase 33 verify/audit 的落盘）：
  - `243869e`（MD-02 产品修复——本次派发要携带的修复）：`packages/mpv_kit/lib/src/core/handle_lease.dart`（+50）、`packages/mpv_kit/lib/src/player/player.dart`（+41/−14）、`packages/mpv_kit_video/lib/src/video_controller.dart`（+18）、`packages/mpv_kit_video/test/controller_channel_test.dart`（+79，含 review MD-02 drain-window 测试）
  - `1c986fb`（LO-01 注释修正）：`packages/mpv_kit/test/handle_lease_test.dart`（+5/−5，注释 only）
  - `972907d`/`5576c78`/`ee07130`/`afa5444`/`fc8856d`/`be93895`/`9945ecd`/`f19ca28`/`f91f64a`/`eea7c8a`：`.planning/` 文档链（33-REVIEW、33-SECURITY、33-VERIFICATION、33-VALIDATION、deferred-items、SUMMARY、ROADMAP/REQUIREMENTS/STATE/WINDOWS/CONCERNS）
- 本周期：`1c9df4d`（`.github/workflows/native-verify.yml`，恰一文件 +34/−9，三处具名区域）+ `53d808e`（本迷你计划 PLAN.md）

**保护面审计（闸门时实测，全绿）：**

- `native/`、`tools/`：范围内零改动
- evidence 路径：范围内零路径（机械拦截通过）
- 本周期修复恰触及 `.github/workflows/native-verify.yml` 一个文件；needs 行逐字不变；macos 死分支语义零触碰（shard 恢复使其复活即全部目的）
- 产品路径无未提交改动（本文件与证据文件有意未提交/未跟踪，不影响推送内容——推送只携带提交）

**修复内容（三缺陷，一个提交 `1c9df4d`）：**

1. **MD-01**（33-REVIEW）：linux 集成分支去重复 `cd example`——bash -e 下第二步确定性死在 real_plugin_test 之后、stale_handle 腿从未在 linux shard 启动；修复后 linux shard 携带 real_plugin + stale_handle 双腿（与 windows shard 同形）。
2. **WINDOWS #14**（#12 在档选项）：windows 原生套件前 stage libmpv-2.dll 的完整 msys2 闭包（ntldd -R → `stage-native/` + PATH 前置；CLANG64/CLANGARM64 两腿同修）——0xc0000135 STATUS_DLL_NOT_FOUND（8/21 套件 = render_vk_smoke*/stream_bridge/render_d3d11_smoke*）跨 48805988907/48841230651/48962727631 确定性复发，而 48589215323 同 workflow 绿——套件启动不再依赖 runner 镜像。**注意：此修复未被任何托管 run 验证过，属本派发要验证的内容之一。**
3. **GAP-H2**（33-DECISIONS）：integration-test 的 macos shard 恢复（runner macos-15 / artifact libmpv-verify-macos-macos-15 / libname libmpv.2.dylib——与 3d127e5 删除前逐字相等），matrix 条目级 `continue-on-error: true`；needs 保持 `[linux, windows, hwdec-samples]` 解耦不回退（GAP-H2 零步取消不得再 skip-gate linux/windows 腿——3d127e5 的修复保留）。

**EXP 重算（显式声明）：**

- **门禁腿集 EXP=6，不变**：linux build ×2（ubuntu-24.04 / ubuntu-24.04-arm）+ windows build ×2（windows-2025 / windows-11-arm）四条 Dart 腿 + integration-test 门禁两腿（linux / windows）——RULING HOSTED-LEGS two-shard basis 口径照旧。
- **recorded-not-gated 集合 2 → 3**：macos-15 / macos-15-intel 两条 Dart 腿 + **恢复的 macos-15 integration shard**（continue-on-error——macos build 被 GAP-H2 取消或 artifact 迟到时该 shard 红腿只记录、不使 workflow 红、不影响门禁腿集）。
- integration-test job matrix = 3 条（linux、windows、macos-recorded）；workflow job 集合零增删（8 jobs 与基线一致，YAML 可解析）。

**本次派发将运行的内容（job 枚举）：**

| job | 腿 | 门禁语义 |
|---|---|---|
| patch-drift | ubuntu-24.04 | 门禁 |
| linux（build + Dart） | ubuntu-24.04, ubuntu-24.04-arm ×2 | 门禁（EXP 内） |
| windows（build + 原生套件 + Dart） | windows-2025, windows-11-arm ×2 | 门禁（EXP 内；**DLL staging 首次托管验证**） |
| macos（build + Dart） | macos-15, macos-15-intel ×2 | 行记录不门禁（pending(GAP-H2)） |
| flutter-video-coverage | ubuntu-24.04 | 门禁 |
| hwdec-samples | ubuntu-24.04 | 门禁 |
| sanitizers | ubuntu-24.04 | 门禁 |
| integration-test | linux shard, windows shard | 门禁（EXP 内；**linux stale_handle 首次真跑**） |
| integration-test（macos shard） | macos-15 | **RECORDED-not-gated**（continue-on-error） |

**本地门禁数字（新尖端 1c9df4d 重走，2026-12-12）：**

- `dart analyze --fatal-infos`（mpv_kit）：No issues found
- `dart test`（mpv_kit 全套件）：**+244 ~17 −1**——唯一红 = `dispose_probe_test`（ten-segment subprocess probe）：11 行 C5-PROBE < 12 行门槛。**deferred-items 2026-12-12 在档签名如实复现**（崩溃集逐 run 漂移的机器负载敏感测量细胞，非本周期回归——本周期零 Dart/产品触碰）；块门细胞本身健康（idle 3298µs / busy 39634µs，target 200000µs 余量 60×/5×）；WINDOWS #6（I-helper V2 carrier）在档语境不变
- 具名门禁佐证（deferred-items 协议）：`handle_lease_test` +9 All passed、`api_freeze_test` +1 All passed（public API frozen to the baseline plus the documented seams）、mpv_kit_video `flutter analyze` No issues + `flutter test` **+92 All passed**（含 controller_channel 的 MD-02 drain-window 测试与 `lease-exit-1` 行）
- golden 本机门禁：`run_all.sh` 13 套件末行 `ALL rc=0` + `sha256sum -c golden-freeze-29.sha256` 全 15 行 OK——渲染面零被牵连
- api_freeze 基线：`api_freeze_test.dart` 相对 7fcc4ed 零 diff（末次触碰 32-04 45e11d2）；`player.dart` 的 7fcc4ed 后 delta **全部归属授权修复 243869e**（MD-02），本周期两提交零触碰产品路径

**已知风险（红腿不 rerun——呈报分类）：**

1. **windows 原生套件红腿可能仍在**：staging 修复是静态推断（#12 在档选项 + 本文件已验证的 ntldd 机制），未被托管 run 验证——若复发：失败步骤原文 + 已产出证据照常入账，修复选项只呈报交用户，绝不自行改 workflow 再派发（单次预算）。
2. 陈旧地址序列在守卫有误时的真实崩溃（0xC0000005）——防线失败的诚实暴露；绝不为了绿腿调整测试或守卫。
3. 慢 runner——macOS busy 值跨 run 数量级波动先例（32-06 #11/#12）；macos-15-intel brew 脆性（#11/#14 同类）。
4. **GAP-H2 知情项**：macos build 腿（needs 内不含）的取消/失败只影响其自身记录与 macos shard 的 artifact 可得性——shard 红腿按 gaph2-datapoint 入账、不触发 STOP；linux/windows shard 的独立门禁语义不受影响（3d127e5 保留）。

**触发纪律：** workflow_dispatch 一次（本周期唯一一次）、attempt 必须 = 1、结论只读一次；EXP=6 门禁腿集全 success 才算托管证据齐备（windows 原生套件与 linux stale_handle 是本次新验证面）；门禁腿集内红腿时不 rerun、不重推、不改 workflow——已产出证据行照常摘录入本地台账、job-red 事实同入账、达成与否交用户裁定；macos 腿 cancelled/失败按 gaph2-datapoint 入账、不触发 STOP。

**暂缓后果：** MD-01/WINDOWS #14/GAP-H2 三缺陷的托管验证保持未取证；MD-02 产品修复的托管证据保持 pending（integration shards 的 stale_handle 腿继续未真跑）；本地门禁全部仍然成立。

**批准之后：** continuation 流程只追加触及 `.planning/` 的文档提交（本文件 RULING PUSH 行落盘提交 + SUMMARY/STATE 收尾），推送前断言自批准 sha 起只有这类提交、当前分支为 feat/mpv-master-upgrade、产品路径无未提交改动，然后快进推送并派发唯一一次 run（attempt=1）。**本文件在裁定前保持未提交——闸门时审阅的工作树内容含本节。**

**呈报待用户裁定：**

- RULING PUSH: approved @1c9df4dc712045e83c7a922c51dbb7cd7e05af69（用户原话「approved 1c9df4d（推荐）」；短 sha 解析 40 位与闸门时 HEAD 相等——闸门时审阅尖端 = 1c9df4dc712045e83c7a922c51dbb7cd7e05af69，逐字相等；批准语义 = 接受该尖端快进推送 + 唯一一次 workflow_dispatch attempt=1） | date=2026-12-13

**派发结果（Task 3 续行落盘，2026-12-13，只读一次结论）：**

- run 48995073537 attempt=1 conclusion=**failure**（headSha fe8b0c08 = 批准尖端 + 裁定文档提交，快进 be649bd..fe8b0c0）——门禁腿集未满足：**windows ×2 红于与 48805988907/48841230651/48962727631 逐字节相同的 0xc0000135 8/21 套件签名**（Ok 10/Fail 8/Skipped 3，Dart 未达），integration-test 再次 skip——LIFE-08/09 hosted 行、**MD-01 linux stale_handle 首跑、恢复的 macos shard continue-on-error 机制全部未被行使**；linux ×2 绿（lease-entry-1 ×8 gated）、flutter-video-coverage/sanitizers/patch-drift/hwdec-samples 绿、macos-15 Dart 绿（4 lease + 2 X9 行 recorded-not-gated）、macos-15-intel brew link 红同 infra 类。
- **WINDOWS #14 修复判定的诚实结论：#12 在档 staging 机制机械生效但对本失败类无效**——ntldd -R 闭包 114 DLL 入 stage-native/ 且测试进程 PATH 已接通（run 日志 PATH 行为证），签名不变 ⇒ 缺失 DLL 在 ntldd 可解析闭包之外（未解析导入被 staging 管道的 grep 过滤静默丢弃——没有路径的 "not found" 行不可能被 cp）；对 48589215323 绿 run 同机制闭包的 diff 仅见良性 libcurl/TLS 家族缩减（上游 msys2 变更，非失败因），真实缺失 DLL 在两份日志中都不可见。WINDOWS 台账新增 **#15**（第五个同类数据点 + 修复无效判定）；#14 保持 open。
- REQUIREMENTS 的 LIFE-07/08/09 INFRA-UNMEASURED 注记**不变**（仍未测量）；本地门禁全部仍成立；EXP=6 口径不变。下一探针（命名缺失 DLL 的诊断步——import 表含 delay-import 目录 dump、或替代修复）= 受保护面裁定项呈报用户；本周期零 rerun、零 workflow 追改、派发预算恰好消耗一次。

**验证注记（闸门时如实记录的三条偏差，供 Summary 引用）：**

1. 计划 Task 1 断言 3 的「文件级 `cd example && xvfb-run` 计数不变」表述有误：13 → 12 才是修复的正确结果（被移除的那行就是重复行本身）；有效不变式 = integration 步内恰 1 个 `cd example`（已验证）+ 其余 11 步各自单 cd（未触碰）。
2. 计划 Task 2 的 api_freeze「git diff 7fcc4ed 零 diff」按 33-07 基线措辞：player.dart 现携带授权 MD-02 修复（243869e）的 delta——正确口径 = api_freeze_test.dart 零 diff + 绿 + player.dart delta 全归属 243869e（已验证）。
3. dart test 全套件红（dispose_probe 11 行）= deferred-items 2026-12-12 在档机器态签名，照协议以具名门禁佐证收口（全绿）。
