# Phase 24 D-03 Expected-Differences 台账

对比带 = Phase 17 band（`docs/perf/fallback-uhd-regression.md`，like-for-like 渲染行）与
Phase 4 band（`docs/perf/2026-10-24-uhd-endurance.md`，仅 metric-gate 定义来源）。
规则（24-CONTEXT.md D-03）：任何与对比带的偏离先按 expected-difference 记录（含证据），
再宣布重定基线；不静默放行、不静默恶化、不把环境噪声写成回归。
重定基线的决定在 Phase 24 VERIFICATION.md 向用户呈报。

每条格式：`## W<n> <标题>` + 旧带值 / 新值 / 证据文件与行号 / 判定。

---

## W6 StateError 套件入口计数：31（带）→ 29（现状）

- **旧带值:** ROADMAP.md:257 与 PROJECT.md:92 写「dispose 后 31 入口 StateError 套件」——这是 Phase 1 期数字。
- **新值:** 当前 `packages/mpv_kit/test/mpv_test.dart` 的 `group('post-dispose guard')` calls 数组为 **29 项**（268-300 行）。29 = 31 − 2：`errorString`/`eventName` 自 Phase 3 IN-02 起守卫移除——它们是纯查找、从不触碰 handle，dispose 后可用，文件内注释明确记载（mpv_test.dart:298-299）。
- **证据文件与行号:** `packages/mpv_kit/test/mpv_test.dart:268-300`（29 项 calls 数组）、`mpv_test.dart:298-299`（IN-02 注释）；`.planning/ROADMAP.md:257`、`.planning/PROJECT.md:92`（旧 31 数字）；运行证据 `.planning/phases/24-lcyc/evidence/t0-local-gates.log`（T0.4b 全套件 `All tests passed!` exit=0，2026-11-30）。
- **处理:** 按现状 **29** 断言（测试文件零改动——受保护只读面）；ROADMAP/PROJECT 的「31」留待 Phase 24 VERIFICATION.md 呈报重定基线时修正。
- **判定:** expected-difference per D-03（文档数字陈旧，非行为回归；**不回补守卫**——回补即 API 面/守卫行为变更，违反 LCYC-01 零改动）。

## W9 golden runner 二进制陈旧规则：本次 SC1 输出全部来自 build/phase24 新建二进制

- **旧带值:** build/phase17/goldens 的二进制编译自 Phase 23 前的插件源码（pre-rebase vintage）——其输出不是重基后的 SC1 证据。
- **新值:** Phase 24 一律以 `build/phase24/goldens/` 新建二进制为准：`build_all.bat` 由当前 `packages/mpv_kit_video/src/{video_renderer.cc, vulkan_backend.cc}` + 当前 `native/tests/*.cc` 以 MSVC 14.44 `/W4 /WX` 重建 13 个测试（无一回退 NOWX），随后 `run_all.sh` 逐项 rc=0、末行 `ALL rc=0`。
- **证据文件与行号:** `.planning/phases/24-lcyc/evidence/t0-golden-run.log`（T0.2 段：13×`BUILT` + `BUILD_DONE rc=0` build exit=0；T0.3 段：13 行 `rc=0` + `ALL rc=0` run_all exit=0，2026-11-30）；runner 脚本 `build/phase24/goldens/{build_all.bat,run_all.sh}`（与 24-PATTERNS.md 内联逐字一致、各仅 1 行 phase17→phase24；.bat 保 CRLF，对 phase17 原件 diff 恰 1 行）。
- **处理:** SC1 本地侧证据只引用 t0-golden-run.log 的 T0.2/T0.3 段；任何引用 phase17 旧二进制输出的绿一律无效。
- **判定:** expected-difference per D-03（方法学规则记录，非行为 delta；13 项输出与冻结 fixture 字节级一致 = 重基零改动成立）。

## W2 dylib vintage：Phase 16 release bundle（2.7-era master 快照）→ v0.1.6-pre 官方 0.42.0（client API 2.6）

- **旧带值:** Phase 17 band 消费 Phase 16 release bundle，`libmpv-2.dll` sha256 `e63ccc2a6d89f431206654b81f125d69c28c656f66da319412e9b278b8ed9d3c`（`docs/perf/fallback-uhd-regression.md:11`）；Phase 4 band 更旧（v0.1.0-dev.3 = mpv v0.41.0-1113-gfd9265a905）。
- **新值:** v0.1.6-pre = 官方 mpv 0.42.0（client API 2.6）：archive pin `41c28eaecf2ca5dc12add03a58bd0b47aeabf2925799b1332c86e6b642e7f798`（`packages/mpv_kit_libs/lib/src/bundles.dart:34`，tag 见 :18），hook cache 内 libmpv-2.dll MANIFEST sha `387bda7ebc50904d23ad2fc8b1c6161a55a10e61562c2c3629bcf74430fd2896`，libs=44。
- **证据文件与行号:** `.planning/phases/24-lcyc/evidence/t0-local-gates.log:2`（`PINNED-IDENTITY tag=v0.1.6-pre target=windows-x64 stamp=match archive=match manifest=ok libs=44 libmpv_sha256=387bda7e…` exit=0，2026-11-30）；`docs/perf/fallback-uhd-regression.md:11`（旧带 e63ccc2a）；版本字符串走 `HWDEC-IDENTITY`/`PINNED-IDENTITY` 行携带证明（W2 处理规则，24-RESEARCH.md watchlist）。
- **处理:** 版本字符串与 vintage 数字按设计不同，不进 delta 比较；行为层（golden 迹线、reason 文法、注入边界）才是 SC1/SC2 的比较对象。附带环境记录：Flutter 3.50.1 / Dart 3.14.0（对比带 Flutter 3.47.8——W1 一并记录于运行证据行）。
- **判定:** expected-difference per D-03（重基本身即是本阶段对象；所有本地门禁已在真 2.6 dylib 上全绿）。

## GAP-H1 golden-freeze-17 共享行之一（renderer_harness.h）与 17 清单漂移——reviewed 0.1.0-dev.8 提交在冻结之后演进，非重基回归、非重新生成

- **旧带值:** golden-freeze-17.sha256 钉 `4dd9194e8a231774b002d32e0d8ce5c18c05eac243192ae656f44ee636c6d3a4 *native/tests/renderer_harness.h`（17-01 时代，blob `0a27dba`；清单随 v3.0 里程碑归档提交 5f9a928 入库）。
- **新值:** 当前工作树 harness = `e332bceeeecd0a2cd43ad81e83dd9ae4a854740f4a652f48078acf89ce7e85a5`（blob `8a454bb`）。漂移唯一来源：**reviewed 提交 d8f3009**（2026-11-03，「fix: bound the event drain and harden D3D11 sync/device loss, release 0.1.0-dev.8」，Phase 17 冻结归档**之后**的 v3.1 期工作）把 `FakeInterop::RetainFrame(void* platform)` 签名扩为 `RetainFrame(void* platform, mpv_kit::Frame* frame)`（+2/−1 一处 hunk，随产品 Interop 接口的 Frame 句柄回填变更同步）。重基窗口本身零净变化：c51ab53（0.43-dev 迁移）改了 harness，9299dd7（rename back to 0.42-era forms）又改回——HEAD 的 harness blob 与 c51ab53^ 完全相同（`8a454bb`）。
- **证据文件与行号:** `git show d8f3009 -- native/tests/renderer_harness.h`（RetainFrame 签名 hunk）；blob 链 `5f9a928:0a27dba → c51ab53^:8a454bb → c51ab53:ae2a70c → HEAD:8a454bb`（`git show <ref>:native/tests/renderer_harness.h | git hash-object --stdin` 实测，2026-11-30）；`git diff c51ab53^ -- native/tests/` 为空（重基零触碰，24-01 Task 2 (0) 门）；`golden-freeze-24.sha256` 头注释第 2 行（4/5 共享行字节相等 + harness 行例外指向本条）；Task 1 运行证据 `t0-golden-run.log`（当前 harness 编译的 13 项测试 ALL rc=0——含 5 项 golden 二进制字节级对撞全绿）。
- **判定:** **非重基回归、非 fixture 重新生成**（重新生成数 = 0 保持成立；受保护只读面零触碰）。定性 = golden-freeze-17 清单相对其归档后的 reviewed 演进**陈旧行**：17 清单自 17-01 后从未重钉，而 harness 是活的测试工具代码，d8f3009（reviewed、随 0.1.0-dev.8 发布）合法演进。LCYC-01 冻结封闭性的权威证据不受影响：重基前后对比锚点（c51ab53^ ↔ 工作树）字节级为零；4 个 golden/fixture 共享行与 17 清单逐字节相等（golden_sw.cc / golden_vk.cc / sw.txt / vk.txt）；13 项运行时输出字节级对撞冻结 fixture 全绿。处置：golden-freeze-24.sha256 头注释如实记载例外并 supersede 17 清单；本条呈报 VERIFICATION.md 交用户复核（D-03：不静默放行）。

## W8 SC5 gpu 侧证据形态的裁量记录（为何不扩展 smoke）

- **旧带值:** 无自动化 gpu-cache 断言存在（`render_d3d11_smoke.c:443` 硬性拒绝 `--cache-dir` + gpu）。
- **新值:** 采取最小形证据组合：gpu-next 行为侧 = CI `render_d3d11_smoke_cache` 绿（两跑一目录、cache_load_obj 命中 4）；gpu 侧 = CI `render_d3d11_smoke_gpu` 绿 + v0.1.6-pre release run windows 打包 job 的 gpu variant 行（`active renderer: gpu`、non-black 1.0000、PASS）+ 0003 代码层论证（context/pl_gpu 层 attach、VO 无关、shader_<key> 布局双 renderer 共享）。成文于 sc5-shader-cache.md。
- **证据文件与行号:** `native/patches/0003-libmpv_vk-persistent-shader-cache.patch` 头注释 29-35；`.planning/research/ARCHITECTURE.md:95`（0.42.0 上 mppl_video 遮蔽消失——0003 双路径唯一缓存）；ci-runs.txt 的 smoke/matrix 结果行（2026-11-30）。
- **判定:** expected-difference per D-03 + CONTEXT 裁量（受保护只读面禁止扩展 `native/tests/`，故不新增 gpu-cache 行为断言；行为层 gpu-cache 所有权移交 Phase 26——研究 open question 1 已在 planning 期 RESOLVED 为本方案）。

## W10 macOS CI first-run cell vintage 收口：cell 未跑成（hosted-infra 取消 ×2），vintage 证据改道记录

- **旧带值:** 23-03 的 `env -u MPV_KIT_LIBMPV_PATH` macOS first-run cell 消费 pinned v0.1.5（client API 2.7 vintage）。
- **新值:** 本轮该 cell 在 native-verify run 46435264798 上 **两次被 hosted runner 基础设施取消**（非测试失败——见 GAP-H2），未能产出该 cell 的 v0.1.6-pre (2.6) 消费证据行。**改道补偿证据（部分收口）**：flutter-plugin run 46435278844 的 macos-15 build job 以严格模式消费 pinned v0.1.6-pre macos-arm64 dylib（`MPV_KIT_LIBMPV_PATH=…/v0.1.6-pre/macos-arm64/lib/libmpv.2.dylib` + `MPV_KIT_REQUIRE_LIBMPV=1`，`36 tests passed.`）——macOS 上真 2.6 dylib 的 Dart 套件消费已在 hosted CI 证明；macos-route run 46435292738 在 head 上 `ROUTE-IDENTITY backend=vulkan … via MoltenVK` + `ROUTE-SC2 pixel=proven` 全绿。但该 cell 原义（first-run 无显式路径、hook 自取 pinned bundle 的 integration-test 断言 + macOS BACKEND-MATRIX-SUMMARY 行）仍为 **PENDING hosted-infra**。
- **证据文件与行号:** ci-runs.txt（2026-11-30 results 段：native-verify GAP 行 + flutter-plugin/macos-route 行 + PINNED/ROUTE 证据行）；本文件 GAP-H2。
- **判定:** expected-difference per D-03（未收口的部分如实标 pending，不以补偿证据冒充 cell 证据；补跑归 Phase 24 VERIFICATION 后续或 24-02 之后的 infra 恢复窗口——重试升级规则已触发，本阶段内不再重试）。

## GAP-H2 macOS integration-test job hosted-runner 基础设施取消 ×2（开放缺口，未静默）

- **现象:** native-verify run 46435264798（sha 04392c9e…）的 `integration-test (macos-15, macos, …, libmpv.2.dylib)` job 两次被取消：attempt-1（run 首轮，poller 14:30:55Z 见 completed/failure）与用户侧重跑的 attempt-2 相同签名——attempt-2 job 141971256224：`runner_name=""`、`steps=0`、started 2026-11-30T15:44:42Z → cancelled 15:59:43Z，**零步骤执行**（runner 从未 provision）。
- **证据文件与行号:** `gh api repos/TATboy210/mpv_kit/actions/jobs/141971256224`（runner_name 空、steps 0、cancelled）；ci-runs.txt native-verify GAP 行；run 12/13 job 全绿矩阵（patch-drift、六 verify 目标含 macOS GOLDEN 全套、sanitizers、coverage、hwdec-samples、integration windows、integration linux）。
## W1 Flutter vintage：Phase 17 band 3.47.8 → 本机 3.50.1 stable

- **旧带值:** Phase 17 band 记 Flutter 3.47.8 stable（`docs/perf/fallback-uhd-regression.md:11`）。
- **新值:** 本机 Flutter 3.50.1 stable（Dart 3.14.0），全部 24-02 run 均在此工具链上执行。
- **证据文件与行号:** `.planning/phases/24-lcyc/evidence/rtx-prep.txt:8`（flutter= 行，2026-12-01 记录）；每次 run 的预检/包装器日志（t2-preflight.log、t3-soak.log、t3-endurance.log 头注）。
- **处理:** 版本字符串随每个 run 记录（W2 处理规则同款）；任何探针/soak/耐久时序偏移先归因候选 W1，不作回归判定。实测候选：三组 soak 时长 46.9/62.7/37.0 s 对带值 39.2/38.4/30.9 s（全部偏长；soak 时长非门禁字段，≥30 s 达标；归因 W1 候选 + 每轮 250 ms 间隙上 Flutter 3.50.1 的帧调度差异可能——无单变量验证，按 D-03 记录不结论）。
- **判定:** expected-difference per D-03（工具链 vintage；时序偏移如实记录、不写回归）。

## W3 GPU 驱动：617.42（32.0.16.1742）与 Phase 17 band 相同——无差异

- **旧带值:** 617.42（`docs/perf/fallback-uhd-regression.md:10`）。
- **新值:** 32.0.16.1742 = 617.42，同一驱动版本（2026-12-01 现场复核 Win32_VideoController）。
- **证据文件与行号:** `.planning/phases/24-lcyc/evidence/rtx-prep.txt:7`；本会话 gate probe（heavy_gpu 采样同时段 driver 未变）。
- **判定:** 无 delta——明确声明"无差异"（24-RESEARCH watchlist W3 要求）。

## W11 ubuntu soak allocator 前提（固定记录，沿用 24-RESEARCH）：CI soak 的 MALLOC_ARENA_MAX=1 测量环境前提 b34a402

- **旧带值:** native-verify ubuntu opengl soak 自 b34a402 起带 `MALLOC_ARENA_MAX: '1'`（测量环境前提，glibc arena retention 诊断后选定；`.github/workflows/native-verify.yml:572`）。
- **新值:** 本 plan 未触碰该 workflow 前提；RTX 会话的 soak RSS 数字是 **Windows 默认 allocator** 的记录，与 ubuntu CI 数字分属两个测量环境，不得混读或互相重释。
- **证据文件与行号:** `.github/workflows/native-verify.yml:572`（MALLOC_ARENA_MAX: '1'，本阶段零改动）；`.planning/phases/24-lcyc/evidence/t3-soak.log`（本会话全部为 RTX Windows 记录）。
- **判定:** 方法学固定记录 per D-03（research W11 要求随带对比重申；非行为 delta）。

## W12 实测偏离：soak-vulkan 过程显存（process dedicated）预注册判定 growth（late +33.8 MiB）——单条 32 MiB 规则触发，尾部非递增

- **旧带值:** 17 band soak-vulkan 过程 VRAM 曲线 `288.2, 174.0 (x8), 148.8, 174.0` flat（`docs/perf/fallback-uhd-regression.md:170`）。
- **新值:** 24-02 soak-vulkan VRAM checkpoints `178.2, 185.1, 184.6, 155.3, 184.9, 180.9, 185.1, 185.1, 146.4, 160.2, 218.9`，late = c10−c6 = **33.8 MiB > 32** → 预注册规则（soak_memory.dart @ 2296c9a，测量后零调整）判 **growth**；tail_increasing=no（末四步 −38.7/+13.8/+58.7/… 非单调）。RSS 侧同 run flat（late −17.8）；d3d11/software 两路 VRAM flat（−0.1/−0.2）。同一规则、同一阈值，无任何参数改动。
- **证据文件与行号:** `.planning/phases/24-lcyc/evidence/t3-soak.log:151`（vram run=soak-vulkan … verdict=growth，exit=1）；`t3-soak.log:145`（SOAK 行 RSS flat）；曲线原始 CSV `rtx-soak-vulkan.vram.csv`（1 s CIM 采样，checkpoint join 由 tools/vram_verdict.dart 完成，字节级 17 原件拷贝）。
- **处理:** 按 plan Task 2 fails_when 明示纪律执行——growth 如实记录本条并上报，**不重跑凑绿**；曲线形态（c9 146.4 → c10 218.9 单点 +58.7 摆动、中部 155.3/146.4 回落）不符合单调泄漏形态，候选归因：驱动/回收噪声单点采样命中（checkpoint 与 1 s 采样 2 s 窗口 join）或 17 带未覆盖的 vulkan dedicated 计数波动；#15099 谱系（W4）关注的是晚段持续增长，本曲线尾部非递增。诊断/重验属 Phase 24 VERIFICATION.md 向用户呈报的决定，本阶段不自行重跑（恰一次纪律 + 重复需 --attempt + 用户批准）。
- **判定:** expected-difference（实测偏离）per D-03——记录在案、呈报 VERIFICATION.md；LCYC-02 soak 门禁的 RSS 侧（预注册主判据）三路全 flat，VRAM 侧 2/3 flat + 1 growth 如实上报。


## W5 遮挡/显示熄屏敏感（17 band 既录条件）——24-02 实测复现一次并按条件收口：uhd4k-1800-d3d11 attempt 1 FAIL（LockApp 遮挡，14 VO drops）→ attempt 2 hands-off + 窗口在前 PASS（0 drops）

- **旧带值:** 17 band VER-04 的零丢帧主张**条件化**于 hands-off + example 窗口在前：attempt 1/2 窗口被遮挡时 d3d11 lavfi 分别丢 3/5 帧（drops 区间 t=191–251 s、t=251–311 s 等），attempt 3 窗口在前 0 帧（`docs/perf/fallback-uhd-regression.md:136-146`）。
- **新值:** 24-02 attempt 1 复现同类环境失败且形态更极端：run 开始 ~3.7 min 后（04:11:58Z，t≈224 s）**显示器熄屏 + 锁屏（LockApp）接管前台直到 run 结束**（无 507 恢复事件、CSV 无采样间隙 → 并非真睡眠；根因 = 显示器空闲定时器 monitor-timeout-ac=180 s，hands-off 无输入即触发），累计 `frameDropCountFinal=14`（decoderDrops=0、renderErrors=0、deviceLost=false、voDelayedMax=0、fps 30.0 —— 渲染路径全程健康，丢帧为显示/VO 侧遮挡事实）。attempt 2（用户批准的 --attempt 重跑）在 monitor-timeout 临时置 0（180 s→0，事后恢复）+ 窗口在前条件下 exit=0、零丢帧、standby_during=none、example_in_front 行数见 band-comparison.md。
- **证据文件与行号:** `.planning/phases/24-lcyc/evidence/rtx-runs.txt` 两行（attempt=1 exit=1 standby_during=506@04:11:58Z；attempt=2 exit=0）；`t3-endurance.log`（EXEC ANALYSIS 块：CSV 时间线 none@04:11:58.998 → LockApp@04:12:00.008 持续到 run 结束；BENCH 两行）；`.planning/tmp/powercfg-prior-values.txt`（monitor-timeout 原值 0xb4=180 s —— 与 attempt-1 熄屏时刻 ~t=224 s 吻合）。
- **处理:** attempt 1 按 backstop 如实记账（绝不静默重跑；重跑经用户批准走 --attempt 2）；熄屏根因按环境事实处置，**不写成后端回归、不据此重定基线**；attempt 2 证明 17 band 的条件化主张（窗口在前 = 零丢帧）在新 dylib 上继续成立。队列期 monitor-timeout 临时变更已按用户批准执行并在队列结束后恢复 180 s。
- **判定:** expected-difference per D-03（W5 环境敏感类的本阶段实例 + 条件化收口；非行为回归）。

## W4 #15099 谱系观察：本会话全部曲线未见晚段持续增长（hevc 循环曲线与带同形；soak RSS 末窗三路均无增长；vulkan 单点摆动另见 W12）

- **旧带值:** 17 band 无该谱系观察；hevc d3d11 过程 VRAM 约 1123 MiB 起步、max 1168.4（`docs/perf/fallback-uhd-regression.md:161`）；soak RSS 末窗 +12.6/+13.4/+7.9 flat。
- **新值:** 24-02 全部实测曲线无晚段持续增长：soak RSS late +7.1 / −17.8 / −0.3（三路 flat，预注册规则）；soak VRAM d3d11 −0.1 / software −0.2 flat，vulkan +33.8 单条触发已单独记 W12（尾部非递增，非本谱系的持续增长形态）；hevc 4K 循环 179 圈过程 VRAM（LocalUsage）0 → max 1161.4 → last 1116.0 MiB，与带值 ~1123 → 1168.4 同形，无爬升；d3d11 a2 local max 457.1（带 a3 464.5）、vulkan local max 551.7（带 559.2）——三路长跑 VRAM 全部与带同带同形。
- **证据文件与行号:** `t3-soak.log`（三行 vram run= 判定 + 三条 SOAK 行 rssLateMiB）；`t3-endurance.log`（三条 BENCH 行 + `rtx-*.vram.csv` 曲线）；本文件 W12（vulkan 单点）。
- **判定:** 观察记录 per D-03（W4 watch 结论：本会话窗口内 #15099 谱系未复现；不推断长期行为）。

## W7 avsyncPeakAbs 逐行对比：d3d11 4.020e-05（带 1.480e-05，+2.6 us）、vulkan 2.620e-05（带 1.980e-05，+0.6 us）——微秒量级上升，按 P17 方法记 worse，远小于 33.3 ms 帧界

- **旧带值:** 17 band 渲染行 avsyncPeakAbs：d3d11 attempt3 1.480e-05 s、vulkan 1.980e-05 s（`docs/perf/fallback-uhd-regression.md:138-139`；该指标无阈值，任何上升按 worse 记）。
- **新值:** 24-02：d3d11 attempt2 **4.020e-05 s**（0.000040201823…）、vulkan **2.620e-05 s**（0.000026204427…）；hevc 文件源行 n/a（与带一致，avsync 属性在 ao=null 文件源下为 null）。totalAvsyncChange 三路均为 −0.0333 s（一帧常量，有界，与带同值）。voDelayedFrameCount avg/max 三路 0/0（带同）。
- **证据文件与行号:** `t3-endurance.log` 三条 BENCH 行（avsyncPeakAbs 字段）。
- **判定:** expected-difference per D-03 + P17 对比法（两行 avsyncPeakAbs 上升按 worse 如实记录；量级微秒、占总帧界 0.01%/0.08%，不构成门禁影响——门禁为 |total-avsync-change| < 1.0 s 与 vo-delayed avg < 1，三路全 0/有界通过）。
