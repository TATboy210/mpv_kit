# Requirements: mpv_kit

**Defined:** 2026-11-29（v0.1.8）· **v0.1.10 追加:** 2026-12-04 · **v0.1.11 追加:** 2026-12-27
**Milestone:** v0.1.11 字幕系统：净室规格驱动的薄拼接 API、社区问题根治与 250MB 预算（上一版：v0.1.10 稳定性加固、播放列表缩略图与效率清算；v0.1.8 / v0.1.9 见下方小节）
**Core Value:** 以尽可能小的源码改动，换取可验证的稳定性与 4K/8K UHD 长时间满帧播放能力——不崩溃、不泄漏、不积压。

**里程碑约束（v0.1.11，用户 2026-12-27 裁定）：**
- 不主动造码：只做 mpv 原语与 Dart API 之间的基础拼接；字幕的解析 / 排版 / 光栅化 / 合成全部留在 mpv 内部，`mpv_kit_video` 与 `native/` 零改动。
- API 厚度 = 薄拼接 + 唯一的零逻辑值对象 `SubtitleStyle`；其余走已有 `MpvOptions`；启动期类型化配置 = 枚举 + 选项映射，不新增值对象。
- PotPlayer 净室边界 = 仅可观测行为面（纯文本资源）；REA 不用于任何 PotPlayer 二进制（`D:\PotPlayer\License.txt:513`）。
- 关键技术细节必须先问用户；社区问题先验证是否存在、定位到 file:line，命中才修。
- 250 MiB 口径 = 字幕开启硬门（Working Set + Private Bytes 双指标）；超预算只调 mpv 原生旋钮，旋钮只写文档配方由 App 按需开启；带不可接受副作用的旋钮仍不达标 → 停下交副作用表，不自行放宽。
- 保护面（v3.0 统一 `RenderBackend` 生命周期 + 平台原生图形后端 + golden）只读；唯一例外 = 用户授权的两份保护面 Dart 文件纯格式化（零语义），独立提交、先于任何功能改动。macOS SwiftPM 只做可行性验证，全绿才采用。
- 构建配方不改；零新增依赖；PATCH-DRIFT 字节级门禁与 bundle 流程不变；未合并上游 PR 不携带（停点逐次问）。
- 公共 API 只增不破；新成员登记 `api_freeze_test` 基线。
- 发布：门禁全绿后走发布链；不可逆链（tag → Release → pin → pub.dev）启动前停下要用户 go；任何失败立即停下汇报，绝不推红。

**v0.1.10 里程碑约束（历史）：**
- 保护面（统一 `RenderBackend` 生命周期 + 平台原生图形后端 + golden 测试）：延续外科修复许可——架构与状态机不变，缺陷级外科改动每项配故障测试 + golden 重新验证。
- 公共 API 只增不破；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结。
- 零新增第三方依赖；任何外部代码先查社区反馈，过许可核对 + 安全审查后再入库。
- 依赖测试：新用到的每条 libmpv 命令 / 属性都在真实 v0.42.0 bundle 上、三平台 CI 中实测，mock 不能替代。
- 禁止 sleep / retry / 重跑直到绿。
- 发布：门禁全绿即自动执行；任何失败立即停下汇报，绝不推红（pub.dev 发布不可撤回）。
- PATCH-DRIFT 字节级门禁与 sha256+MANIFEST bundle 流程不变。

**v0.1.8 里程碑约束（历史）：**
- 统一 `RenderBackend` 生命周期接口与 golden 测试零改动（LCYC-01）。
- 公共 API 只增不破；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举冻结。
- PATCH-DRIFT 字节级门禁与 sha256+MANIFEST bundle 流程不变。
- RESZ 只调查不实现；RE 派生代码不进任何发布产物。
- 发布仍需用户逐次批准。

## v0.1.8 Requirements

### Vendor 换基座

- [x] **VENDOR-01**: `native/mpv` 整树替换为官方 mpv v0.42.0 release（优先本地源码 `C:\Users\REDACTED\Downloads\mpv-0.42.0\mpv-0.42.0`，并用官方 tarball sha256 `bcfebbfa…70dd` 校验一致性）
- [x] **VENDOR-02**: 补丁集恢复为 0.42.0 时代 7 补丁（删除 0008——release tag 自带 MPV_VERSION；0004 恢复大形态含 gpu-next DRM 注册与 renderer 选择参数；从 `2290e99^` git 历史恢复 0.42-era 版本），PATCH-DRIFT 字节级门禁恢复绿
- [x] **VENDOR-03**: renderer 选择回退到 0.42 语义：3 个 native 调用点（vulkan/opengl/d3d11 backend）从 `MPV_RENDER_PARAM_RENDERER`(23) 恢复私有参数 `0x6d6b0003`，`ActiveRendererName` get_info 上报改回 0.42 语义；ADR 0004 reason 语法与公共 `MpvVideoBackend` 枚举不变
- [x] **VENDOR-04**: CI fixture `MPV_KIT_EXPECT_LIBMPV_API` 翻转为 2.6（与 vendor 替换同一提交）；54 个 FFI 符号零变化的验证证据（client.h 1 行 diff）
- [x] **VENDOR-05**: 属性/命令/选项目录对 0.42.0 文档重新生成（`tools/gen_catalog.dart` / `tools/gen_options.dart`），生成物 diff 审查
- [x] **VENDOR-06**: 六目标 CI 全绿 + bundle 重新 pin（新 bundle 版本号，sha256+MANIFEST 流程不变）——v0.1.6-pre 预发布（D-01），三 workflow 同 sha 绿，8 资产 sha256 验证，pin 工具化重钉

### Lifecycle 生命周期冻结

- [x] **LCYC-01**: 统一 `RenderBackend` 生命周期接口与 golden 测试通过重基**零改动**（golden 冻结字节级对比，重基前后一致）
- [x] **LCYC-02**: 新基线上重验既有门禁：4K 30 分钟零丢帧 + 100 轮 resize/dispose soak + 公共 API 反射冻结测试 + dispose 后 StateError 套件

### Playlist 播放列表

- [x] **PLIST-01**: 边看边加片（不打断当前播放）：`insertAt(index, path)` / `insertNext(path)` / `insertPrevious(path)` / `appendPlay(path)`，`+play` 语义正确（insert 默认不播、append-play 立即播）
- [x] **PLIST-02**: open() 行为显式决策 + 文档：单文件 open 是替换列表还是配合 `--autocreate-playlist` 自动建本地列表；相关 API 暴露决定（含"不暴露"的理由）
- [x] **PLIST-03**: 按编号删片 `removeById(id)`：id→index 解析 + 删除后校验 + 失败时快照 reconcile（防删错片）
- [x] **PLIST-04**: 条目信息补齐：`MpvPlaylistEntry` 增加 `title/duration/isCurrent`（属性缺失时诚实为空）
- [x] **PLIST-05**: 文档补全：`playlist-move` 悖论语义、m3u/pls 用法（`openPlaylist([m3uPath])` 自动展开）、loop/shuffle 三概念映射表、`unshufflePlaylist` 还原语义

### Anime4K

- [x] **A4K-01**: shader 资产分发：Anime4K v4.0.1（MIT），shader 文件集（覆盖全部请求模式的最小集或全 36 文件，由计划阶段按 A4K-02 模式清单确定）作为 Flutter assets 打进 `mpv_kit_video`，copy-to-cache（绝对/正斜杠路径）+ per-file sha256 清单 + LICENSE 随包
- [x] **A4K-02**: 用户开关 + 模式 API：enable/disable + 模式选择（A/B/C + 二级 A+A/B+B/C+A × HQ/Fast）；每文件一条 `glsl-shaders-append`（逗号列表陷阱规避）；renderer 门控——软件后端返回 typed unsupported 状态，绝不静默无效
- [x] **A4K-03**: 自动档位：按源分辨率 + GPU 能力自动选强度档（S/M/L/VL/UL）；可独立回滚、正确性优先于自动档可用性（运行时成本高的方案允许在计划阶段拆分为独立 plan）
- [x] **A4K-04**: 三后端验证矩阵：Vulkan gpu-next / D3D11 gpu / GL gpu 各模式编译+渲染冒烟，帧预算参考官方（60fps→16ms）
- [x] **A4K-05**: example 面板 UI：模式切换/状态显示（含软件后端 unsupported 状态展示）

### RESZ 平滑分辨率切换调查（只调查，不实现）

- [x] **RESZ-01**: 证据抢救（**里程碑第一批工作，时间盒**）：zhongfly/mpv-winbuild GitHub Actions run `37941083740` 日志（~2027-01 过期）、构建配方 pin、mpv.exe 二进制自报信息（SHA256 `b9eef8b7…99e8`，内嵌 `v0.41.0-1113-gfd9265a90`）归档到 `.planning/research/resz-evidence/`
- [x] **RESZ-02**: 溯源验证链：上游 commit `fd9265a905` describe 核对 + 仓库配方 pin + 运行日志交叉验证 + Ghidra（`D:\ghidra_12.2_PUBLIC`）结构比对；产出"对应开源仓库"的验证结论（含不确定性限定）
- [x] **RESZ-03**: A/B 帧时间阶梯实验**设计归档**（2026-12-02 用户决定实测移出 Phase 27，执行归入 RESZ-F1）：阶梯设计文档落盘为 RESZ-F1 输入——版本列对照（预构建 mpv.exe / mpv_kit 新基线）、REAL-SWITCH 场景（不同分辨率视频来回切换）、Anime4K 关闭态、混合节奏（自动 20 轮 + 手动体感）、量化两条路径（原生窗口 vs Flutter 纹理环）帧时间差的三档判级参考线
- [ ] **RESZ-04**: 技术细节系统性沉淀持久记忆 + 调查报告（成因假说、证据、修复方向建议）；**实现延后到未来专门工程计划**

### Legal 合规

- [x] **LEGAL-01**: Anime4K MIT 合规：LICENSE + 版权署名随 shader 分发；NOTICE 更新（新增 Anime4K 条目）
- [x] **LEGAL-02**: 许可声明清偿：`packages/mpv_kit/README.md` 虚假 "LGPL-2.1-or-later" 声明修正为与实际构建（`-Dgpl=true` + libdvdcss/libaacs/libbdplus）一致；`.github/workflows/release.yml` 过期审计注释清理
- [x] **LEGAL-03**: RE 姿态文档：逆向派生代码不进任何发布产物（MIT 包 GPL 污染红线）、预构建二进制不再分发、调查证据仅本地保存

### Release 发布

- [x] **REL-01**: 全部门禁绿后 GitHub Release（bundle 重新 pin + SHA256SUMS 自证流程）
- [x] **REL-02**: pub.dev 三包发布（仍逐次批准）

## v0.1.9 Requirements

### BUGCLN 死代码与潜伏 bug 清理（Phase 29）

- [x] **BUGCLN-01**: 死代码清扫零误删——code-review-graph `dead_code` 辅助定位 + 人工复核；**protected surface（统一 RenderBackend 生命周期、平台原生后端、golden 测试）零触碰**，触及保护面的清单条目全部剔除并注明
- [x] **BUGCLN-02**: 已知缺陷全部有归宿——REVIEW-DISPOSITION open 项 + pending todo + CONCERNS 缺陷逐条 fixed / wontfix（带理由）/ filed（带跟踪位置）；清理后 PATCH-DRIFT、api_freeze、bundle_test 与受影响包测试复绿

### CTX7SEC Context7 数据与代码安全性验证（Phase 30）

- [x] **CTX7SEC-01**: Context7 影响面证据链——检索记录与本仓库代码对照审计完成，零 Context7 派生代码进入任何提交（含 master 专属语义误入检查：参数 23、PR #18842 行为在 0.42.0 基座上零引用）
- [x] **CTX7SEC-02**: 外部数据面安全核验——全部外部来源（vendor tarball、zhongfly 产物、hook 下载链）完整性证据在案；SECURITY.md 以 threats_open=0 落地

## v0.1.10 Requirements

> 研究输入：`.planning/research/SUMMARY.md`（2026-12-04，校验通过）。用户裁定（2026-12-04）：
> ① C-#6 **保留通道句柄地址 + lease 守卫**，不改为不透明 id 注册表（插件不链接 libmpv，裸地址无法彻底移除）；
> ② 热重启孤儿 core **先复现定性**，确认是缺陷才做最小外科修复，否则记为已知限制；
> ③ 缩略图附加项（悬停预览 / HDR→SDR / HiDPI / 可观测统计）留到 v0.1.10.x；PERF 基线以 Windows 真机为硬门禁，CI 数值只作相对参考。

### FLKE playlist 测试竞态加固

- [x] **FLKE-01**: 「coalesced property events」用例（`packages/mpv_kit/test/playlist_test.dart`）在读播放列表前建立显式顺序屏障，断言对两种调度次序都成立；删除「dispatch queue is FIFO」注释并引用 mpv 真实调度次序（`misc/dispatch.c` 先服务锁请求再取命令队列）
- [x] **FLKE-02**: 用调度探针（不用 sleep / retry）在真实 libmpv 上可重复构造出「同步读先于突发写入被服务」的交错，并在最慢的 macOS CI 腿上留证
  - 达成：复现一半（2026-12-05，31-02 本机 Windows：occupier 探针 `flke-probe-1`，`pre == total == 20`）+ macOS 腿证据（2026-12-10/11，31-05 经批准推送后的一次托管 run 48589215323）：`evidence/ci/ci-runs.txt` 逐字记录 macos-15 与 macos-15-intel 名下的 `flke-probe-1` 行（`"pre":20,"total":20`）及六条腿全部 `FLKE-PROBE` 摘录，`verify=` / `remote=` 只读对账与台账一致；attempt=1、12 个 job 全部 success、无 rerun。
- [x] **FLKE-03**: mpv 上游关于属性事件合并与命令回复顺序的 issue 定向检索完成并记录日期；结论与源码证据一致或解释差异
- [x] **FLKE-04**: 产品加固（是否做由阶段裁定）：`Player.removeById` 的快照读与写入同序，应用自身未 await 的写入不会导致删错条目
- [x] **FLKE-05**: 该用例本机重复 ≥ 100 次零失败，六目标 CI 一次全绿、无需重跑
  - 达成：本机一半（2026-12-05）`evidence/local-100/runs.txt`（提交 `f4b8f44`，attempt=1 @ `95472fe`，100 行全部 `exit=0`、零非零行）；CI 一半（2026-12-10/11）经批准推送（RULING PUSH: approved @ `f4b8f44`，用户 2026-12-11）后一次派发 native-verify run 48589215323 @ `9c74e55`：attempt=1、conclusion=success、六个 Dart 测试腿全部 success、无 rerun，台账 `evidence/ci/ci-runs.txt`（提交 `1d3c017` + `4bca24f`）。

### LIFE 生命周期缺陷（外科修复许可）

- [x] **LIFE-01**: 三平台真实 libmpv 上分段实测 `Mpv.dispose()` 各段耗时（`quit` → `MPV_EVENT_SHUTDOWN` → `mpv_terminate_destroy`、流桥 `shutdown()`、各 join）并落盘，据此在「libmpv 握手 / 一次性 helper isolate / 有界等待」之间裁定变体 — ✅ 32-06（2026-12-12，用户裁定「a」accept current evidence）：三腿达成——Linux ×2 + macos-15-intel 全量探针（14 行 C5-PROBE/腿 + C5-FINDING 逐字；两 run 台账 `evidence/ci/ci-runs.txt` 本地）；Windows ×2 / macOS-15 **infra 未取证**——runner 镜像 DLL 漂移（0xc0000135 确定性复现）与 infra 取消（#4/#5 签名），先例在案 WINDOWS #11/#12；补齐路径 = runners 恢复后的后续派发
- [x] **LIFE-02**: 不定长度的 core 拆除不再长时间占用创建它的 isolate（UI）线程；验收指标是「dispose 期间平台线程最长连续阻塞时间」数值（目标值由 LIFE-01 实测后确定） — ✅ 32-06（2026-12-12，用户裁定「a」）：三腿在 re-target 目标 `blockTargetUs=200000us factor=25`（RULING T-BLOCK re-target，d137322；macOS 红腿 datum 108780µs 触发重定）下全 PASS——linux idle 981µs / busy 30579µs、linux-arm idle 858µs / busy 29764µs、macos-15-intel（首批 macOS 数据点）idle 1735µs / busy 34850µs；本机 idle 1756µs / busy 36370µs（run3-tblock.log）；Windows ×2 / macOS-15 infra 未取证（同 LIFE-01 注记）
- [x] **LIFE-03**: 关闭次序（`_disposed` → 子客户端 → null wakeup → 每座流桥 `shutdown()` → `terminate_destroy` → 关闭 `NativeCallable`）保持，或用故障注入逐步重新证明；golden 复验无非预期变动 — ✅ 32-05（2026-12-11）：重证分支（RULING D1=v1+v3）——quit 提前窗口 wakeup 惰性 + SHUTDOWN 经 watch 客户端 + 残余 terminate（既有 C5 数值门），五条注入用例全绿；golden 门禁复验 ALL rc=0 + sha256 全 15 行 OK（32-04 序言/尾声逐字拆分 + 32-05 重证共同承载）
- [x] **LIFE-04**: 迟到 wakeup、卡住的 demuxer、Dart 流协议源、延迟的 dispose hook 四类场景在拆除期不崩溃、不卡死、有界返回 — ✅ 32-05（2026-12-11）：`failure_injection_test.dart` group `dispose-period teardown faults (real libmpv)` 五用例全绿（四场景 + v1 重证），不崩溃（zoneErrors 空）、有界（.timeout 封顶未触）、屏障断言成立；真实 libmpv 上 `dart test` 三次全绿
- [ ] **LIFE-05**: 既有同步 `dispose()` 契约不变，新增返回 `Future` 的异步拆除入口（名称阶段内定稿）；若采用有界等待，另提供显式等待 core 完全释放的入口并写入文档 — ✅ 32-04（2026-12-12）：`disposeAsync` + `coreDisposed`（RULING D2/D3 裁定名），api_freeze 只增、同步契约零变化、barrel/dartdoc/CHANGELOG/README 齐
- [ ] **LIFE-06**: CONCERNS #5 与 pending todo 中「最坏 30 s」的定性修正为与源码一致（30 s 是「stop 到 idle」及跳过流桥 shutdown 的拆除上界；无上界点为 `mpv_wait_async_requests` / join / `cancel_open`）— ✅ 32-04（2026-12-12）：CONCERNS #5 + §Synchronous dispose + 流桥次序节、todo Problem/kMaxBackoff、SUMMARY X7 三处与源码一致并注记修复处置
- [x] **LIFE-07**: `MpvVideoController.create` 继续经通道传句柄地址，但在途期间持有 lease（发出前 acquire、回包或回滚后 release）；`Mpv.dispose()`（含公开的 `player.mpv.dispose()` 路径）在 lease 未清零时按拆除契约处理，「create 在途期间 dispose」成为有类型的失败且 native 侧零解引用 — ✅ 33-07 托管收口（2026-12-12，RULING LIFE-ATTAIN: a）：linux hosted `lease-entry-1` ×8（2 腿 × 4 D3 scenario 逐字，run 48962727631 attempt=1 headSha `be649bd`）+ Windows 本机 killer-sequence 双绿（5 证据行，33-04）；windows hosted = INFRA-UNMEASURED（0xc0000135 第三次复发，WINDOWS #14，范围零 native 改动已闸门审计）
- [x] **LIFE-08**: 三平台插件统一拒绝零句柄（`bad_args`），补上 Windows 当前缺失的检查；对未知 / 陈旧 id 的 `dispose` 是干净的 no-op — ✅ 33-03/33-04/33-07（2026-12-12，RULING LIFE-ATTAIN: a）：Windows 本机 stale-handle 段双绿（零句柄 `bad_args` "symbols/handle" + dispose-noop + setSize 仍 `no_texture` 行齐）+ linux 托管腿绿；hosted integration 两腿 = INFRA-UNMEASURED（上游腿红跳过，windows hosted 未取）
- [x] **LIFE-09**: 模拟热重启后，旧 isolate 发出的在途 `create` 被有类型地拒绝（不产生纹理、零解引用） — ✅ 33-04/33-07（2026-12-12，RULING LIFE-ATTAIN: a）：Windows 本机（typed StateError 落回 + 无纹理 + 进程存活）；hosted = INFRA-UNMEASURED（integration 两腿跳过）
- [x] **LIFE-10**: 每项触及保护面的改动均配故障测试 + golden 重新验证；架构与状态机不变；通道契约只增（33-06 本地门禁面收口——golden ALL rc=0 + sha256 全 OK + api_freeze 零变化 + 全套件/soak 绿；golden 为本地门禁，托管腿不承载本条）

### THMB 播放列表缩略图

- [x] **THMB-01**: 三平台真实 bundle spike：`vf=scale` 在 `vo=null` 下是否作用于 `screenshot-raw` 帧、目标帧就绪判据、`rgba` alpha 字节、负 stride、`--access-references=no` 效果、竖拍旋转、HDR 是否偏色；结论固化为测试 — ✅ 34-01（2026-12-13）：spike S1-S12 全矩阵闭环并固化为 `thumbnail_test.dart`（本机 Windows 真实 v0.42.0 bundle 18 测试一次全绿）；S1 主分支（vf=scale 160x90 实测）、S2a 双变体、S2c 记录、S10-S12 兼容包络全落 `34-DECISIONS.md` §B D12-D15；**linux/windows CI 腿由 native-verify 覆盖跑自动携带（A6 目录扫描）、macOS recorded-not-gated——待阶段收口派发取证（同 LIFE-01/02 注记形态）；**S13 parity 取证半边 ✅ 34-05（2026-12-13）：Windows 本机真执行——引擎侧六字段全过（notBlack/aspectFit/upright/neverUpscale 断言绿 + colorRange covered-by-S7 + artifacts recorded-not-asserted；fit 面 180x320/320x180），Shell 侧视频抽取器 0x8004B200 机器面如实记录（图像 sanity 六字段双侧全过 + 拼图证明 harness 与 Shell 管线本身工作，失败隔离到视频抽取器——RESEARCH 记载的下游弃用 Shell 抽取同类脆弱性；upright covered-by-S6 按计划预授权）；三段守卫使托管 gated 腿结构性 record-only（pending(hosted)/pending(no-local-media)）；evidence/parity-windows/ 本地不入库，字段表全文见 34-05-SUMMARY**
- [x] **THMB-02**: `mpv_kit` 纯 Dart 引擎：输入 URI + 时间点 + 目标尺寸，输出缩放后的 `MpvScreenshot`（`rgba`）；按需单条取图永不抛，失败返回类型化失败态；用独立 headless `Mpv`（`vo=null` / `ao=null` / `hwdec=no`），不经播放中的 `Player` 或其子客户端 — ✅ 34-03（编排半边）+ 34-04（2026-12-13）：真实 worker `MpvWorkerFetchAdapter` 接入默认 factory——真实 v0.42.0 bundle 上 mode-A 回合端到端（D9 负路径 audioOnly/noVideoTrack/corruptOrDrm×2/networkStream 预检零 loadfile/seekFailure 兜底 各一条 + D11 钳制 + D1 percent 默认 + fit-in-box 尺寸），37/37 thumbnail 测试；**兼容出口半边 ✅ 34-05（2026-12-13）：MpvThumbnailCompat D10 签名逐字（thumbnailData({video,maxWidth,maxHeight,timeMs=1000,quality=85,format}) -> Future<Uint8List?> 永不抛、失败 null + lastFailure 观测口）——经公共 workerFactory 缝接入 _CompatRelayWorker（mode-A 出口换 screenshot-to-file 中继，mpv 内建 libjpeg 编码，五出口 try/finally 零残留，魔数+SOF 手写字节校验零新依赖）；flutter_video_thumbnail_plus 机械替换落点就绪（D10 对照表见 34-05-SUMMARY）**
- [x] **THMB-03**: 保宽高比 fit-in-box 缩放，帧在 mpv 内缩小；整表预生成期间进程峰值增量与主播放丢帧计数不升（数值写入验收） — ◐ CI 半边完成（34-04 2026-12-13：真实 bundle 上 fitIntoBox 尺寸逐项断言 160x90/160x284/240x180 永不放大）；Windows 真机数值（峰值/丢帧）属 34-07
- [x] **THMB-04**: 按字节预算的内存 LRU、同键在途去重、文件变化失效；缓存键不含 `MpvPlaylistEntry.id`；不做磁盘缓存
- [x] **THMB-05**: 并发上限（默认 1、可配）、取消与超时、公平性（可见区按需 > 光标附近预生成 > 其余） — ✅ 34-03（纯 Dart 半边）+ 34-04（2026-12-13）：真实并发冒烟——maxConcurrent=2 双真实 core 在途峰值 == 2（thmb-conc-1 行）
- [x] **THMB-06**: 整表预生成与进度流 `{completed, total, failed}`；单条失败（audio-only、无视频轨、图片、网络流、不可 seek、损坏 / DRM）不影响其余条目；DRM 只产生失败态，不新增任何解密组件 — ✅ 34-03（编排半边）+ 34-04（2026-12-13）：真实混表（正常+audio-only+损坏）进度终态 (1,3,2) 单调 + 失败隔离 + cancelled 三态分离（thmb-pregen-1 行）
- [x] **THMB-07**: `mpv_kit_video` 便捷层：`ui.Image` 转换、`ImageProvider`、现成 widget（跟随 `playlistEvents`，构造零副作用、`start()` 才启动）；只用 Flutter 3.38.0 已证明存在的 `dart:ui` API
- [x] **THMB-08**: 成功 / `MpvException` / 超时取消 / 父级 `Player` 关闭四条路径后存活后台实例计数为 0 — ✅ 34-04（2026-12-13）：四路径 + 空闲自毁共五条 aliveWorkerCount==0 断言全绿（thmb-dispose-1 行 ×5）；拆除逐 core 走 Phase 32 disposeAsync + coreDisposed 有界等待，零自写超时
- [x] **THMB-09**: `screenshot-raw`（显式 `video` flag + `rgba`）、`--start`、seek、`--access-references=no` 逐条在真实 v0.42.0 bundle 三平台 CI 实测；example 的 `PlaylistSection` 接入缩略图 — ◐ 引擎级端到端半边完成（34-04 2026-12-13：真实 bundle 上 screenshot-raw 双参数显式 / --start 文件局部 / access-references=no 钉死 + 读回断言；seek 语义经 mode-A start-form，S2c 记录行在案）；三平台 CI 腿由目录扫描自动携带（待阶段收口派发取证）；example 接入属 34-07
- [x] **THMB-10**: `Player.screenshot()` 新增可选 `format` 参数（只增不破）并修正文档（`bgr0` 填充字节未定义，不能直接当预乘 BGRA 使用）

### PERF 死代码清理与实测效率

- [x] **PERF-01**: 新基线：Windows 真机 1080p + 默认硬解的 Working Set 与 Private Bytes / 提交量，重复采样并设方差门槛（CI 数值只作相对参考）；硬门禁 Working Set < 250 MB 沿用
- [x] **PERF-02**: 分级台账（删除项、理由、证据：全仓 grep 含 example / test、导出清单、冻结测试结果）；补上 Phase 29 整体排除未分类的 `mpv_kit_video`，候选逐条相对保护面分类
- [x] **PERF-03**: 删除后 analyzer（`--fatal-infos`）、三包测试、三平台真实 libmpv 测试与 integration test 复绿；golden 复验零非许可改动
- [x] **PERF-04**: 效率 / 内存优化只在基线测量证实后进行，每项附前后数值，改完复测对比 PERF-01 无回归
- [x] **PERF-05**: 重新运行 Mimosa 完整审计（v0.1.9 提交前扫描未完成 `scanner_enobufs`），结果如实记录

### REL v0.1.10 发布

- [x] **REL-03**: `release.yml` 的 publish job 去掉无条件 `--prerelease`，stable + Latest 不再依赖手工转正
- [x] **REL-04**: 逐步门控发布链：六目标 CI + golden / 门禁 + 各阶段 VERIFICATION 全绿 → tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包 0.1.10；任何失败立即停下汇报，绝不推红
- [x] **REL-05**: `SECURITY.md` 的 SC-3 行随 bundle pin 更新（当前仍写 `v0.1.8`）；三包版本号与 CHANGELOG 0.1.9 → 0.1.10

## v0.1.11 Requirements

> 研究输入：`.planning/research/SUMMARY.md`（2026-12-27，校验通过）与 STACK / FEATURES / ARCHITECTURE / PITFALLS 四份研究文件。**全部结论为源码级（零真机运行）**，每条需求落地前须在真实 v0.42.0 bundle 上实测。
> 用户裁定（2026-12-27，四轮提问；⑩ 与 ⑫ 为定稿表述）：
> ① 纳入：轨道管理、同步与导航 Tier 1、`SubtitleStyle`、`sub-text/ass` 按需读取；**不纳入**（推迟到 Future）：双字幕、全量字幕清单 getter（`sub-lines`）、SDH / regex 过滤器、`sub-start` / `sub-end` 状态绑定；
> ② 启动期类型化配置 = 枚举 + 选项映射（先例 `MpvReplayGain`），不新增值对象；
> ③ CLEAN 并入 SUBT + 结案报告（两个原候选的前提已被研究证伪）；
> ④ macOS SwiftPM = REL 前先做可行性验证，托管 macOS runner 全绿才采用，否则回到 150 分；
> ⑤ 授权对保护面内 `core/mpv.dart` 与 `video_controller.dart` 做纯格式化（零语义；含 `mpv.dart` 两处尾逗号增删）；
> ⑥ vendored mpv 补丁阶梯：Dart 规避优先 → 已合并上游提交 backport → 未合并 PR 必须停下问用户 → libass 层只调旋钮 + 文档；
> ⑦ 内存旋钮只写文档配方、由 App 按需开启，不进 `Player` 默认 options；
> ⑧ PGS 样本 = 人工审查社区脚本后，在独立空目录用 `python -I` 运行；脚本不入库，合成样本入库；
> ⑨ 产品方向（已入长期记忆）：点开即用、像游戏主机一样丝滑；看电影时画面只显示一条字幕——选语言或选外挂、一点即切换；字幕组特效字幕必须保真；专门的字幕选择面板属 App 侧，留到软件规划阶段考虑，不在本依赖范围内（用户 2026-12-27 裁定）；
> ⑩ 补丁阶梯**定稿（2026-12-27，专项调研 `.planning/research/ADVISORY-patch-ladder.md` 后与用户详细讨论）= 保持严格阶梯**：未合并的上游 PR 一律不携带（命中且 Dart 规避不了时停下呈报，由用户逐次决定）；backport 的前提 = 上游已正式合并 **且** 本仓库真实 bundle 探针实测命中；其余问题走 Dart 规避 + 文档。调研依据：针对 4 个字幕问题的 3 个修复 PR（#19054 / #19057 / #18911）均为外部首次贡献者提交、零维护者评审、上游 CI 从未运行；`native/tests` 没有任何字幕测试，「CI 全绿」不能证明字幕补丁正确；IINA / Homebrew / Flathub / mpv-android 均不携带未合并补丁；
> ⑪ 样式 / 过滤器 / 时间边界保留原选择，另做「成熟播放器字幕体验与技术细节」专项调研；
> ⑫ 第三方外挂字幕支持（2026-12-27 源码核实，见 SUBT 节 F1–F10 与裁定 D-EXT-1..8）：默认 `sub-auto=fuzzy`；`Player` 默认按系统语言写 `slang`；**字幕语言表**（后缀别名 + 语言名，用户明确授权，属 Out of Scope「Dart 侧智能逻辑」的唯一例外）；语言名用包内常量表显示；**字体包不做**（用户裁定「不需要单独的字体包，直接读取 .ass 文件即可」；此前「自动使用视频旁字体文件夹」的裁定撤回——mpv 默认已自动读取 `.ass` 内嵌字体与 MKV 附件字体，见 F7）；`subs-fallback` / `subs-with-matching-audio` 保持 mpv 默认（用户裁定）；250MiB 硬门只针对不带外置字体目录的配置。
> ⑬ 多语言第三方字幕（2026-12-27 第五轮裁定，取代「中文极小映射表」）：字幕语言表范围 = **界面 8 种语言做全**（中文简 / 繁、英语、西班牙语、法语、日语、韩语、马来语、越南语，与 Simple Player 界面语言一致，F10）；**mpv 自动挑选字幕时也认别名**（默认 `slang` 带上系统语言的全部别名，SUBY-11）；**每种语言完整验证**（文件名识别 / 自动挑选 / 旧编码 / 文字取回 / 出图，SUBY-15）；只增加纯数据表、查表函数与测试，不改 mpv。

### ROUT GSD 任务路由 Skill

- [x] **ROUT-01**: 项目内 Skill（`.claude/skills/gsd-task-router/`，名称阶段内定稿）：路由表 = 任务类型 → skill + agent + 工具 + **执行者**。GSD 阶段 agent（executor / planner / researcher）没有 MCP 工具：code-review-graph / gh 社区取证 / Mimosa 的结果由编排者执行并写进 agent 提示词，子 agent 回退到读源码；code-review-graph 查询限定 `packages/` 范围（vendored mpv 会淹没结果），FFI 边解析不到时以源码直读为准
- [x] **ROUT-02**: 内置「关键技术细节必须提问」门：需停下的清单（补丁阶梯第 ③ 级、内存副作用停点、保护面改动授权、不可逆发布 go）与停点呈报格式（问题 / 已核实事实 / 可选方案与后果 / 建议）
- [x] **ROUT-03**: 内置「先验证再修」门：每个社区问题或缺陷先写可在真实 bundle 上运行的复现探针，命中才修；证据标注 VERIFIED / CLAIMED / UNVERIFIED；结论必须定位到 file:line
- [x] **ROUT-04**: 安全与合规路由：第三方二进制先查许可证（PotPlayer 禁止逆向）；第三方脚本先人工审查、再在独立空目录用 `python -I` 运行且脚本不入库；外部下载只进隔离目录、只读方式查看；Mimosa 结论不完整时不得宣称项目安全；`gh` 经本地代理
- [x] **ROUT-05**: 测试卫生路由：真实 bundle（bundle lib 目录前置 PATH + `MPV_KIT_LIBMPV_PATH`）、keep-open 在 EOF 置用户 pause 标志的规避、字幕断言用属性值而非 golden、失败的 integration test 后清理挂起的 flutter_tools 与应用进程
- [x] **ROUT-06**: 后续每个阶段（Phase 38 起）的计划文档含「路由」行，记录该阶段各任务路由到的 skill / agent / 工具 / 执行者；改动前对将改动的文件跑一次 code-review-graph 影响面查询并留痕

### SUBI 社区字幕问题验证与根治

- [x] **SUBI-01**: 独立纯格式化提交（用户已授权）：仅 `packages/mpv_kit/lib/src/core/mpv.dart` 与 `packages/mpv_kit_video/lib/src/video_controller.dart` 的 `dart format` 结果，零语义改动，先于任何 `lib/` 功能改动落地；golden 全量与三平台 CI 复验；提交信息注明「纯格式化」
- [x] **SUBI-02**: 探针先行三项，各一个可在真实 bundle 上复现的探针测试，结论表「命中 / 不复现 + 证据 + 问题方位（file:line）」：mpv#19022（改「重建字幕轨」的选项后同屏重叠事件丢失）、#16580（`sub-reload` 移动 sid）、#18676（外挂 PGS seek 后当前字幕不显示）
- [x] **SUBI-03**: mpv#19053（空轨读 `sub-lines` 的 `qsort(NULL, 0)`）在 Linux CI sanitizers 上探针并记录各平台行为；结论只用于文档（本里程碑不暴露 `sub-lines` getter），不阻塞后续阶段
- [x] **SUBI-04**: 其余项逐项探针：#15172（WebVTT 元数据 cue 漏画面）、HDR 叠加色域（#18286——调研核实：报告者已自行撤回，只做默认路径回归确认，不作为待修缺陷）、libass 0.17.5 模糊临时内存、Windows 上 DirectWrite 引用泄漏（Private Bytes 是否随渲染线性增长）；#19050 与 #19022 同族，处置随 SUBI-02 的 #19022 结论；#19009 只记录不处置；#18991（上游已合并、未进 0.42.0）只在 MEM 阶段实测命中其针对的问题时按阶梯 backport
- [x] **SUBI-05**: 每项处置按阶梯执行并留证：Dart 层规避 → 文档化已知限制 → 上游**已合并**提交 backport 为 `native/patches/0013-*.patch`（GNU patch 生成、无 CRLF、更新 `UPSTREAM.md`、六目标 CI + sanitizers 全绿）→ 修复只在**未合并** PR：停下呈报等用户定 → libass 层只调旋钮 + 文档。阶梯**定稿 = 严格阶梯**（用户 2026-12-27，调研 `.planning/research/ADVISORY-patch-ladder.md` 后裁定）：未合并 PR 一律不携带；backport 须同时满足「上游已合并」与「本仓库探针实测命中」。逐项路线（调研给出，执行以探针结论为准）：#19053 = 不暴露 `sub-lines`，已规避；#16580 = 上游无修复 PR，只能 Dart 规避（SUBT-05）；#19022 / #19050 = 先探针，Dart 侧「只写变化项、重建字幕轨的选项先写、样式尽量在加载前设」；#18676 = 先探针，文档配方「拖动后 `sub-reload`」，不带未合并的 PR #18911；PR #18991 = 仅实测命中时 backport
- [x] **SUBI-06**: 已知不受影响项留回归守卫：#18532 / #18856（仅 FFmpeg 9）、#18286（默认 SDR 路径）
- [x] **SUBI-07**: PGS 位图字幕样本（用户 2026-12-27 裁定 A）：人工审查社区脚本 `make-sup.py`（内嵌于 mpv#18676 正文；35 行，仅 `import struct`，在当前目录写 `sub.sup`——编排者已通读）后，在独立空目录用 `python -I` 运行；脚本不入库；合成的小体积 `.sup` 样本作为测试 fixture 入库
- [x] **SUBI-08**: 补丁门禁本地可用性（补丁阶梯调研顺带发现，2026-12-27）：`tools/check_patches.sh:75` 的 `diff -r` 只排除 `.git` / `.gitignore`，而 Mimosa 钩子会在 `native/mpv/` 下生成未跟踪的 `.mimosa/`（约 5 KB，仅 hook-state / hook-status）→ 本地 PATCH-DRIFT 误报 "Only in native/mpv: .mimosa"（CI 干净检出不受影响）；处置 = 门禁脚本增加 `--exclude=.mimosa`（不改门禁语义），改后本地跑一次 `PATCH-DRIFT OK base=b0841e8… patches=7` 留证；各目录下的 `.mimosa/` 是否清理归入 REL-13

### SUBT 轨道管理（含 CLEAN）

- [x] **SUBT-01**: `MpvTrack` 补 `forced` / `image` / `externalFilename` 三个可选字段（命名参数、默认 `false` / `null`、构造保持 `const`、`fromNode` 缺键不抛）；`mainSelection` 不做（双字幕未纳入）
- [x] **SUBT-02**: `addSubtitle` 只增命名参数 `title` / `lang`（现有参数保持兼容），并简化同一行的 flags 组装（CLEAN 并入项）；不删除任何公共成员。flags 采用 mpv 原生三档 `select` / `auto` / `cached`——`cached` = 同名外挂已加载则直接选中、不重复加载（`DOCS/man/input.rst:687-705`），是面板「一点即切换、不产生重复轨」的原语；现有 `select:` 参数保持兼容
- [x] **SUBT-03**: `memory://` 内存字幕可用（`addSubtitle('memory://…', title:, lang:)`）；按用户裁定仅记录实测载荷范围，不加硬上限。首个 spike 核验无扩展名时的内容探测、非 ASCII 字节、命令回复时序，结论固化为测试 + 文档（标注为受信输入）
- [x] **SUBT-04**: `removeSubtitle(id)`（`sub-remove`）；移除当前字幕后 `subtitleTrack` 等状态一致
- [x] **SUBT-05**: `reloadSubtitle([id])`（`sub-reload`）：按 `externalFilename` 认领重载后的新轨并恢复原选中状态（#16580 守卫，形态由 SUBI-02 结论定）
- [x] **SUBT-06**: `rescanExternalFiles({keepSelection = true})`（mpv 默认 `reselect` 会切走用户手选的轨，API 默认恒传 `keep-selection`）
- [x] **SUBT-07**: 新成员登记 `api_freeze_test` 基线（只增不删不改）；`MpvTrack` 变更过 `models_test` / `api_surface_test`
- [x] **SUBT-08**: CLEAN 结案报告：两个已证伪候选（4 个 `OPT_REPLACED` 别名是公共 API；`selectTrack` unknown→sid 被测试钉住）的证据，加 `addSubtitle` flags 简化前后对照
- [x] **SUBT-09**: 真实 bundle 测试覆盖含空格 / 中文 / `%` 的外挂路径；三平台 CI 实测；dispose / `open()` 过渡期调用不崩溃

**第三方外挂字幕支持——2026-12-27 源码核实事实（`native/mpv` = 0.42.0；用户追问「要支持好外挂字幕该做好哪些」后逐条核实，路径均相对 `native/mpv/`）**

- F1 自动发现：`--sub-auto` 默认 **`exact`**（`DOCS/man/options.rst:2913-2922`，`options/options.c:743`）——只加载「与视频主文件名完全相同」或「视频主文件名 + 语言后缀」的字幕；语言后缀规则见 `misc/language.c:301-379`（首段 2–3 个字母，可用 `-` 连接 1–8 个字母的子标签；特殊后缀 `sdh` / `hi` / `cc` / `forced` / `default`）。优先级 `player/external_files.c:139-165`：32 同名 > 16 同名 + 语言后缀 > 8 系统语言匹配（需 fuzzy）> 4 含视频名 + 语言（需 fuzzy）> 2 含视频名（需 fuzzy）。
- F2 命名后果：`Movie.zh / .zho / .chs / .sc / .cht / .tc / .gb.ass` 在 `exact` 下可加载（`chs` 等被当作"语言码"，但永远匹配不上 `zh`）；`Movie.简体中文.ass`、`Movie.繁體.srt`、`Movie.big5.srt`、`Movie.zh_hans.ass`、视频 `Movie.mkv` + `Movie (2019).zh.ass` 在 `exact` 下**不加载**，需 `fuzzy`。
- F3 自动选择 `player/loadfile.c:668-745`：外挂字幕轨**永远**有资格被自动选中（727 行 `subs_fallback = (track->is_external && !track->no_default) || …`）；内嵌轨在默认 `subs-fallback=default` 下只有带 `default` 标记的才有资格；未设 `slang` 时 `--subs-match-os-language=yes`（默认）取系统语言（Windows `GetUserPreferredUILanguages`，`osdep/language-win.c:38`），但只用于排序（726 行 `lang_match = !os_langs && …`）——**非 default 标记的内嵌轨不会因系统语言被选中**；`--subs-with-matching-audio` 默认 `yes`（中文配音 + 中文外挂不受影响）。
- F4 命令：`sub-add <url> [<flags> [<title> [<lang>]]]`，flags = `select`（默认）/ `auto` / `cached`（`DOCS/man/input.rst:687-705`）；`sub-add` 时语言同样从文件名猜、显式 `lang` 参数优先（`player/command.c:6789-6800`）。现有 Dart 只有 `addSubtitle(url, {select})`（`packages/mpv_kit/lib/src/player/player.dart:1264-1265`）。
- F5 `sub-remove [<id>]` / `sub-reload [<id>]` 仅对外挂有效，`sub-reload` = 卸载再重加（`input.rst:745-753`；#16580 见 SUBT-06）；`rescan-external-files [<reselect|keep-selection>]` 默认 `reselect`，手册自注"实现不完美"（`input.rst:788-801`）→ 用 `keep-selection`。
- F6 `--sub-file` 只给一次时默认显示，给多次可循环切换；`--sub-file-paths` 额外目录（Windows 用 `;` 分隔）（`options.rst:2532-2546`、`3020-3026`）。
- F7 字体（2026-12-27 二次核实；FFmpeg 8.1.3 压缩包 sha256 与 `native/build/ffmpeg.sh:11` 一致、libass 0.17.5 与 `native/build/deps.sh:487-488` 一致）：① **`.ass` 文件内嵌字体（`[Fonts]` 段）默认自动读取**——FFmpeg `libavformat/assdec.c:106-153` 把所有非对白行（含 `[Fonts]`）原样放进脚本头 → mpv `sub/lavc_conv.c:104` 原样传递 → `sub/sd_ass.c:272-277` 交给 libass → `sub/sd_ass.c:255` 按 `embeddedfonts`（默认 `yes`）调用 `ass_set_extract_fonts` → libass `libass/ass.c:1175-1278` 解析 `[Fonts]`、`:1079-1120` 解码并登记字体；② **MKV 附件字体默认自动读取**（`demux/demux_lavf.c:859-865` → `demux/demux.c:2093-2102` → `sub/sd_ass.c:181-191`）；③ 字体既未内嵌、系统也未安装时，libass 用替代字体显示（文字可见、样式不同）；④ 外置字体目录 `--sub-fonts-dir`（默认 `~~/fonts`；mpv_kit 默认 `config=no`，`packages/mpv_kit/lib/src/core/mpv.dart:113`，故不存在）：目录字体「加载进内存后才被使用」（`options.rst:3365-3372`）；⑤ 内嵌字体同样占运行内存（量级 ≈ 字体文件本身，具体增量由 MEM-03 实测）。
- F8 可识别扩展名（`options/options.c:1119`）：ass idx lrc mks pgs rt sbv scc smi srt srv3 ssa sub sup utf utf-8 utf8 vtt ytt。
- F9 语言码识别的边界（2026-12-27 核实）：mpv 从文件名猜语言只认 **ASCII 字母**——首段 2–3 个字母、可用 `-` 连接 1–8 个字母的子标签，分隔符为 `.` 或 `()` / `[]`，`sdh` / `hi` / `cc` / `forced` / `default` 是标志不是语言（`misc/language.c:301-386`）；非英文字母的后缀（简体 / 日本語 / 한국어 / tiếng việt）一律猜不出。猜出的代码再经 `langmap` 归一（`misc/language.c:29-242`，ISO 639-1 与部分 639-2/T → 639-2/B）：`kr` → `kau`（Kanuri，不是韩语）、`sc` → `srd`（撒丁语）、`tw` → `twi`（契维语）、`la` → `lat`（拉丁语）；`jp` / `jap` / `chs` / `cht` / `cn` / `hk` / `big5` 不在表内。`mp_match_lang`（`misc/language.c:253-298`）：`slang` 清单逐项比较，首段归一后相等即算匹配，文字 / 地区子标签只影响排序（每个不匹配 −1000）；用于轨道资格（`player/loadfile.c:726`）与排序（`:589-591`）→ 把别名放进 `slang` 清单，mpv 自动挑选时就能认出这些后缀（D-EXT-7）。
- F10 文字处理组件与软件语言（2026-12-27 核实）：排版整形 HarfBuzz 14.6.0（`native/build/deps.sh:478-485`）+ 双向文字 FriBidi 1.0.17（`:473-476`）+ libass 0.17.5（`:487-500`，Windows DirectWrite / macOS CoreText / Linux fontconfig）均编入全部目标；旧编码转换 iconv 为系统依赖（`native/build/build.sh:102` `-Diconv=enabled`，mpv `meson.build:692-695`；Windows 发布构建安装 MSYS2 `libiconv`，`.github/workflows/release.yml:311`）；编码自动识别 uchardet 0.0.8（`deps.sh:502-506`）。软件界面语言依据：Simple Player `D:\simple_player_flutter\lib\l10n\app_{en,es,fr,ja,ko,ms,vi,zh}.arb`，`supportedLocales` 见 `lib/l10n/app_localizations.dart:99-108`。
- 编码识别见 SUBY-06（uchardet 已编入，默认自动）。

**裁定结果（用户 2026-12-27）**

- D-EXT-1 → **`fuzzy`**（SUBY-10）。
- D-EXT-2 → **`Player` 默认按系统语言写 `slang`**（SUBY-11）。
- D-EXT-3 → **字幕语言表覆盖界面 8 种语言并做全**（用户 2026-12-27 第五轮裁定，取代此前「极小映射表」；SUBY-12 / SUBY-14 共用一张表；Out of Scope 相应开例外）。
- D-EXT-4 → **字体包不做**（用户 2026-12-27 裁定「不需要单独的字体包，直接读取 .ass 文件即可」，取代此前「自动使用视频旁的字体文件夹」的裁定；SUBY-13 改为文档 + 验证）。依据 = F7 ①②。`sub-fonts-dir` 只留文档配方（App 按需经 `options` 设置）。已核实 libass 加载字体目录的行为（供文档配方引用）：不递归子目录；目录内**每个文件**（除 `.` 开头）都被完整读入内存并永久保留、无去重（`libass/ass_fontselect.c:163-187` → `libass/ass_library.c:106-128`）→ 增量 ≈ 目录内全部文件大小之和；路径先按 UTF-8 转换、失败才回退 ANSI 码页（`libass/ass_filesystem.c:271-276, 291-326`）→ 中文路径可用；mpv 的 ASS 渲染器只在 `assobjects_init` 创建一次、`assobjects_destroy` 销毁一次（`sub/sd_ass.c:232-246, 289, 299`）→ 切换字幕轨不会累积重复副本；系统字体查找 = Windows DirectWrite / macOS CoreText / Linux fontconfig（`native/build/deps.sh:489-496`）；字体目录取值 = `sub-fonts-dir`，未设则取配置目录下存在的 `fonts`（`sub/ass_mp.c:126-138`）。
- D-EXT-5 → `subs-fallback` **保持 mpv 默认 `default`**（用户 2026-12-27 裁定）：没有合用户语言的字幕时，带 `default` 标记的内嵌轨自动显示，其余不自动选；外挂字幕不受影响。
- D-EXT-6 → `subs-with-matching-audio` **保持 mpv 默认 `yes`**（用户 2026-12-27 裁定）：配音是母语时，母语外挂字幕照常自动显示。
- D-EXT-7 → **mpv 自动挑选字幕时也认别名**（用户 2026-12-27 裁定）：默认 `slang` = 系统语言的规范写法 + 它在字幕语言表里的全部别名（SUBY-11）；不改 mpv、不写文件扫描逻辑。
- D-EXT-8 → **每种语言完整验证**（用户 2026-12-27 裁定）：文件名识别 / 自动挑选 / 旧编码 / 文字取回 / 出图（SUBY-15）；只增加测试与样本。

### SUBS 同步与导航（Tier 1）

- [x] **SUBS-01**: 延迟：复核既有 `subtitleDelay` / `setSubtitleDelay` 并写明 `sub-delay` 符号约定；实测并文档化延迟跨 `open()` 是否自动保持
- [x] **SUBS-02**: 逐条导航：`seekToSubtitle(count)`（`sub-seek`，跳到第 N 条字幕的起点）与 `stepSubtitle(count)`（`sub-step`，只挪字幕时间、画面不动）；无字幕轨或无 PTS 时 mpv 静默无操作，API 先检查并返回明确结果（名称与返回形态阶段内定）
- [x] **SUBS-03**: `sub-text/ass` 按需 getter（当前字幕的 ASS 原文，不绑定）；文本输出文档（既有 `subtitleText`）供复制与 App 侧翻译接入
- [x] **SUBS-04**: 测试：可 seek 的 WAV + `memory://` SRT（lavfi 不可精确 seek）；固定时间点 exact seek + 等 playback-restart 后断言属性值

### SUBY 样式 + 加载策略

- [ ] **SUBY-01**: `SubtitleStyle`：唯一的零逻辑值对象（`const` 构造 + `final` 字段 + `Map<String, String> toOptions()`，对齐 `MpvResumeOptions`，无 copyWith / `==`，不引入 `dart:ui`）；字段 = 字体 / 字号 / 颜色 / 描边 / 边距等，一一映射 `sub-*` 选项名；不含 `sub-delay` / `sub-visibility`（走运行期状态）
- [ ] **SUBY-02**: `sub-ass-override` 档位枚举（mpv 五档 no / yes / scale / force / strip）+ 与 PotPlayer 四档的映射文档；「只覆盖字体名」走文档配方；弱设备「关闭特效」逃生口 `strip` 只写文档配方，不做默认、不做单独 API（调研结论：无成熟播放器默认覆盖 ASS 样式）
- [ ] **SUBY-03**: 应用策略：构造期与 `resume?.toOptions()` 同一次序注入、raw options 后置覆盖；运行期变更只写 diff、「重建字幕轨」的选项先写；`sub-font-provider` / `sub-fonts-dir` 只放启动选项（最终形态由 SUBI-02 的 #19022 结论定）
- [ ] **SUBY-04**: 启动期类型化配置：`sub-auto` / `subs-fallback` 枚举 + 选项映射；`slang` / `sub-file-paths` / `sub-codepage` 走既有 `options` map；文档示例统一用 `sub-files`（`sub-file` 经 `loadfile` options 是否生效须实测）；枚举默认值 = `sub-auto` → `fuzzy`（SUBY-10）、`subs-fallback` → mpv 默认 `default`（D-EXT-5）；`subs-with-matching-audio` 不做枚举（保持默认 `yes`，D-EXT-6，App 可经 `options` 覆盖）
- [ ] **SUBY-05**: 组合矩阵测试：no / yes / scale / force × SRT / ASS（mpv#14800 / #15773）在真实 bundle 上
- [ ] **SUBY-06**: 六目标各验一次非 UTF-8 编码（GBK / Big5）自动识别与 `sub-codepage` 强制覆盖；核实 Windows bundle 的 iconv 来源与码表覆盖。已核实（2026-12-27）：`--sub-codepage` 默认 `auto`，判定顺序 = 显式 `+` → UTF-8 探测 → 指定码表 → uchardet → `UTF-8-BROKEN`（`DOCS/man/options.rst:2932-2945`）；uchardet 已编入全部目标（`native/build/build.sh:101` `-Duchardet=enabled`，`native/build/deps.sh:502-507` 取 0.0.8）——本条只补测试与文档，不改构建；其它界面语言的旧编码样本见 SUBY-15（iconv 来源事实见 F10）
- [ ] **SUBY-07**: 文档诚实边界：`sub-filter-jsre`、SRV3 / YouTube 字幕不可用；Windows 上 `sub-filter-regex` 选项被接受但静默无效——只做文档标注，不提供过滤器 API
- [ ] **SUBY-08**: 特效字幕保真（字幕组 ASS 特效）：默认配置不覆盖字幕自带设计——`sub-ass-override` 保持 mpv 默认档 `scale`（绝不默认 `force` / `strip`）、`sub-ass-use-video-data` 保持默认、`embeddedfonts=yes`、`sub-hinting=none`（均为 vendored 0.42.0 默认，`options/options.c`）；`SubtitleStyle` 只下发用户显式设置的字段；文档写明哪些选项会破坏特效（含 MEM 旋钮）；用一份含 `[Fonts]` 内嵌字体（独立改名的字体，保证系统未安装）与典型特效（移动、缩放、旋转、模糊、裁剪、矢量绘图）的 ASS 样本在真实 bundle 上验证并留证据——须证实内嵌字体被真正使用（libass 的字体选择日志，或与去掉 `[Fonts]` 段的同一样本截图对照；手段阶段内定）；HiDPI 清晰度由宿主帧缓冲的物理像素决定，无需额外选项（调研核实，文档注明）
- [ ] **SUBY-09**: 「成熟播放器字幕体验与技术细节」专项调研（字幕选择面板的交互范式、特效保真、HDR 字幕、流畅度、mpv 默认值与「点开即用」的缺口）结论落入 `.planning/research/ADVISORY-players-subtitle-ux.md`，并逐项裁定哪些缺口由文档 / example 默认值弥补
- [ ] **SUBY-10**: 自动发现默认档位 = `fuzzy`（用户 2026-12-27 裁定，有意偏离 mpv 默认 `exact`）：写入 `Player` 启动默认选项、App 可覆盖；文档写明差异与副作用（同名沾边的字幕也会成为轨并在面板中列出）；SUBY-04 枚举的默认值同步
- [ ] **SUBY-11**: `Player` 默认按系统语言写 `slang`（用户裁定；来源 dart:io `Platform.localeName`，App 显式传 `slang` 时不覆盖）。默认清单 = 系统语言在字幕语言表里的规范写法 + 该语言的全部别名（用户 2026-12-27 裁定「让 mpv 也认别名」，原理见 F9）：mpv 拿 `slang` 清单逐项与轨道语言比较，别名在清单里就能得到语言加成——`Movie.chs.ass` / `Movie.kr.srt` 这类 mpv 自己认不对的后缀，也会被当成对应语言优先选中（`player/loadfile.c:726` 资格、`:589-591` 排序）；系统语言 → 表记录的对应关系（语言部分 + 文字 / 地区部分，如 `zh_TW` / `zh_Hant` → 繁体，未标明时取简体；`es_419` → 西班牙语）是表里的数据，不是分支逻辑；非 ASCII 别名在 `slang` 里不产生匹配（mpv 的文件名猜测只出 ASCII），保留无害。效果 = 非 default 标记的内嵌轨也能按语言被自动选中、多个外挂候选之间语言优先；测试用内嵌「jpn(default) + chi」样本与外挂「chs + eng」样本验证
- [ ] **SUBY-12**: **字幕语言表（后缀别名部分）**（用户 2026-12-27 明确授权，取代原「中文极小映射表」；Out of Scope「Dart 侧智能逻辑」的唯一例外）：包内一张纯数据常量表，覆盖界面 8 种语言——中文（简 / 繁 / 未标明）、英语、西班牙语、法语、日语、韩语、马来语、越南语（依据见 F10）。每种语言收全四类别名：① 标准代码（ISO 639-1 / 639-2 B 与 T / 常用 BCP 47 变体，如 `zh` / `chi` / `zho` / `zh-CN`、`fr` / `fre` / `fra`、`ms` / `msa` / `may`）；② 常见非标准英文写法（如 `chs` / `cht` / `sc` / `tc` / `gb` / `big5` / `jp` / `jap` / `kr`）；③ 本地文字写法与中文名、英文名（如 简体 / 繁體 / 日本語 / 한국어 / español / tiếng việt / 中文 / 英文）；④ 双语组合后缀（如 `zh-en` / `chs&eng` / `jpsc`，归到用户语言一侧）。配套只有纯函数：单个别名 → 语言记录；文件名 → 语言（从文件名末尾向前，按 `.` `-` `_` `[ ]` `( )` 空格等分隔逐段查表，大小写不敏感；非 ASCII 别名同时收录 NFC 与 NFD 写法，因 macOS 文件名可能是分解形式）；`MpvTrack` → 显示语言（外挂轨优先按 `externalFilename` 解析，解析不到再用 `lang`；内嵌轨按 `lang`）。别名清单见下方附录（用户 2026-12-27 审过；执行中发现漏了常见写法按纯数据加行，不算范围变更）；一致性单测钉死「每个别名只属于一个语言 / 变体」；未收录的后缀原样返回；不改 mpv、不做文件扫描
  - **别名清单（2026-12-27，用户已审）**
    - 中文·简体 `zh-Hans`（简体中文 / Chinese (Simplified) / 简体中文）：`zh-hans`、`zh-cn`、`zh-sg`、`hans`、`chs`、`gb`、`gbk`、`gb2312`、`cn`、`sc`、`简`、`简体`、`簡體`、`简中`、`简体中文`、`簡體中文`
    - 中文·繁体 `zh-Hant`（繁体中文 / Chinese (Traditional) / 繁體中文）：`zh-hant`、`zh-tw`、`zh-hk`、`zh-mo`、`hant`、`cht`、`tc`、`big5`、`tw`、`hk`、`mo`、`繁`、`繁體`、`繁体`、`繁中`、`繁體中文`、`繁体中文`
    - 中文·未标明 `zh`（中文 / Chinese / 中文）：`zh`、`chi`、`zho`、`中文`、`中文字幕`
    - 双语组合（主语言 = 中文对应变体）：`zh-en`、`zh_en`、`chs&eng`、`cht&eng`、`engsc`、`engtc`、`jpsc`、`jptc`、`中英`、`双语`、`简英`、`繁英`
    - 英语 `en`（英语 / English / English）：`eng`、`en-us`、`en-gb`、`us`、`uk`、`english`、`英文`、`英语`
    - 日语 `ja`（日语 / Japanese / 日本語）：`jpn`、`jp`、`jap`、`ja-jp`、`japanese`、`日本語`、`日語`、`日语`、`日文`、`日本`
    - 韩语 `ko`（韩语 / Korean / 한국어）：`kor`、`kr`、`ko-kr`、`korean`、`한국어`、`韓語`、`韩语`、`韩国语`、`韓國語`、`韩文`、`韓文`
    - 西班牙语 `es`（西班牙语 / Spanish / Español）：`spa`、`esp`、`es-es`、`es-mx`、`es-419`、`spanish`、`español`、`espanol`、`castellano`、`西语`、`西班牙语`、`西班牙文`
    - 法语 `fr`（法语 / French / Français）：`fre`、`fra`、`fr-fr`、`fr-ca`、`french`、`français`、`francais`、`法语`、`法文`
    - 马来语 `ms`（马来语 / Malay / Bahasa Melayu）：`msa`、`may`、`ms-my`、`malay`、`melayu`、`bahasa`、`马来语`、`马来文`
    - 越南语 `vi`（越南语 / Vietnamese / Tiếng Việt）：`vie`、`viet`、`vi-vn`、`vietnamese`、`tiếng việt`、`tieng viet`、`越南语`、`越文`、`越南文`
    - 初稿中有歧义、请用户特别看一眼的：`us` / `uk`（当作英语）、`cn` / `tw` / `hk` / `mo` / `sc`（地区与文字代码当中文）、`bahasa`（也可能指印尼语）、`日本`（当日语）。有意未收：`lat` / `la`（常指拉美西班牙语，但歧义大）、`id` / `ind`（印尼语，不在界面语言内）
- [ ] **SUBY-13**: 字体来源——**本库不做字体包 / 字体文件夹功能**（用户 2026-12-27 裁定「不需要单独的字体包，直接读取 .ass 文件即可」；此前「自动使用视频旁字体文件夹」的裁定撤回）：`Player` 不设置 `sub-fonts-dir`（保持默认无字体目录）、不改 mpv / libass；文档写清三点——`.ass` 内嵌字体（`[Fonts]`）与 MKV 附件字体默认自动读取（F7）、字幕未内嵌且系统未安装时为替代字体显示、App 需要外置字体目录时经 `options['sub-fonts-dir']` 自行开启（附运行内存代价 ≈ 目录内全部文件大小之和、「目录里只放字体文件」）；验证 = SUBY-08 的内嵌字体样本
- [ ] **SUBY-14**: **字幕语言表（语言名部分）**（用户 2026-12-27 裁定，范围随 ⑬ 扩到界面 8 种语言）：与 SUBY-12 共用同一张纯数据表；每种语言 / 变体带三种写法——中文名、英文名、该语言自己的文字（如 `ja` → 日语 / Japanese / 日本語，`zh-Hans` → 简体中文 / Chinese (Simplified) / 简体中文），面板显示哪几种由 App 决定；零逻辑、零依赖；输入 = `track-list` 的 `lang` 可能给出的形式（ISO 639-1 / 639-2 / BCP 47，如 `zh` / `chi` / `zho` / `zh-Hans` / `eng` / `may`）；未收录的码原样返回；供 App 侧字幕面板使用（面板本身不在本库范围，见 SUBT-F3）
- [ ] **SUBY-15**: **多语言第三方字幕验证矩阵**（用户 2026-12-27 裁定「每种语言完整验证」；只增加测试与样本，不增加功能代码）：对界面 8 种语言各做一组验证并留证据——① 文件名识别：别名清单逐项单测（含大小写、NFC / NFD、括号 / 方括号文件名、双语组合后缀）；② 自动发现与自动挑选：真实 bundle 上「视频 + 多个带别名后缀的外挂」验证加载与按系统语言选中；③ 旧编码解码：中文 GBK / Big5、日语 Shift_JIS / EUC-JP、韩语 EUC-KR / CP949、越南语 Windows-1258、西欧（英 / 西 / 法 / 马来）Windows-1252，六目标各跑一遍（中文部分与 SUBY-06 共用样本），以 `sub-text` 取回的文本与原文逐字比对；④ 文字取回：`sub-text` / `sub-text/ass` 对非 ASCII 文本正确；⑤ 出图：各语系字幕在真实 bundle 上字幕位图非空（Windows / macOS 系统自带字体；Linux 依赖系统字体，CI 记录所用字体并写进文档）。引擎侧已具备的能力（F10）只验证、不改

### MEM 250 MiB 字幕开启硬门

- [ ] **MEM-01**: 先测不可约地板：libass + 字体 provider 初始化 + 最小 SRT，在 pin 的 bundle、默认 GPU 后端上（软件渲染回退单独记录并注明 `RenderBackend`）
- [ ] **MEM-02**: 两场景 1080p + SRT、1080p + ASS：按文档推荐配方配置时 Working Set 与 Private Bytes 均 < 250 MiB（Windows 真机为硬门，CI 数值只作相对参考，沿用 PERF-01 口径）；同时记录默认配置的实测值
- [ ] **MEM-03**: PGS 位图字幕、重特效 ASS（大量动画 / 模糊 / 矢量绘图的字幕组作品）与「内嵌字体的 ASS / MKV」（SUBY-08 同一份样本）三种场景的内存增量单独记录（不设门）。硬门口径（用户 2026-12-27 裁定）：250MiB 只针对不带外置字体目录的配置；App 自行开启 `sub-fonts-dir` 时运行内存增量 ≈ 目录内全部文件大小之和，只写文档、不设门
- [ ] **MEM-04**: 旋钮按序评估并入副作用表，每项附前后数值：① `sub-ass-prune-delay` ② `sub-glyph-limit` / `sub-bitmap-max-size`（连同 OSD 对应项）③ `embeddedfonts=no` ④ blur / gauss = 0；基线 = libass 缓存默认值（10000 字形 / 128 MiB 位图 / 64 MiB 合成，`libass/ass_render.h:43-47`，经 `sub/sd_ass.c:290` 的 `ass_set_cache_limits` 生效）
- [ ] **MEM-05**: 测量窗口卫生：窗口内 `pause == false && core-idle == false`；keep-open 规避（`keep-open-pause: no` 或长片段 + loop）先实测钉死
- [ ] **MEM-06**: 缩略图 worker（34-09 冻结的 `mpvPinnedWorkerOptions`）是否解码字幕轨：只测并记录；若证实且需要 `sid=no`，停下问用户（冻结纪律）
- [ ] **MEM-07**: 停点：推荐配方下仍不达标，或达标所需旋钮有不可接受的可见副作用 → 停下交副作用表，REL 不得启动；不自行放宽口径

### SPM macOS SwiftPM 可行性验证

- [ ] **SPM-01**: 只在托管 macOS runner 上做可行性验证：SwiftPM 包目录 + `Package.swift` + 共享渲染器头文件搜索路径；不改任何原生代码语义；阶段须 `--research-phase`
- [ ] **SPM-02**: 采用条件：macOS 两条 CI 腿（macos-15 gating、macos-15-intel）+ macOS 集成测试 + 其余平台 CI 全绿才采用；任一不绿 → 回退到 150 分并在文档记录原因，不带病发布
- [ ] **SPM-03**: CocoaPods 与 SwiftPM 双通道都保持可用（不删除 podspec）；用户本机无法验证，结论以托管 runner 的一手日志为准

### REL v0.1.11 发布 + pub 页面

- [ ] **REL-06**: 三包版本 0.1.11 + CHANGELOG；description 缩到 60–180 字符（现 213 / 191 / 202）
- [ ] **REL-07**: 各包根目录 `example/`：诚实可运行、`dart analyze` 零错、进入发布归档（单文件或嵌套应用由阶段内定）
- [ ] **REL-08**: `dart format` 全量（含已授权的两份保护面文件）+ CI 格式门禁（`dart format --output=none --set-exit-if-changed`）
- [ ] **REL-09**: 依赖下界：`mpv_kit_video` 对 `mpv_kit` 改为真实最低版（`^0.1.10` 或 `^0.1.11`），以 `flutter pub downgrade && flutter analyze` 实测定稿；`mpv_kit_libs` 下界按 bundle pin
- [ ] **REL-10**: 本地 pana 预评分：mpv_kit / mpv_kit_libs 160，mpv_kit_video 150（SPM 验证通过则 160）；发布当日复核 pana 口径
- [ ] **REL-11**: 同步 `SECURITY.md` SC-3、`UPSTREAM.md`（如有新补丁）、README 字幕章节与诚实边界；pub 页面文档完善
- [ ] **REL-12**: 逐步门控发布链：六目标 CI + golden + 各阶段 VERIFICATION 全绿 → **停下要用户 go** → tag → GitHub Release（stable + Latest，创建即带 `--latest`）→ bundle pin（先 push 再发 libs）→ pub.dev 三包 0.1.11（顺序 mpv_kit → mpv_kit_libs → mpv_kit_video，每包先 `--dry-run`）；任何失败立即停下汇报，绝不推红
- [ ] **REL-13**: 里程碑收尾（用户 2026-12-27 要求）：① 清除整个任务过程产生的临时文件（`.planning/tmp/v0111-pre/` 下的下载、格式化模拟、评分与 issue 缓存等）——先列清单并确认无规划文档 / 证据台账引用，再删除，并汇报删了什么；② 新版本的技术细节完整写入长期记忆（裁定与日期、已核实事实及 file:line、坑、未做事项及原因），信息不失真

## Future Requirements

- **SIZE-F1**: FFmpeg `--disable-filters` + mpv 实际依赖 filter 白名单（风险最高，需完整格式矩阵覆盖后再议）
- **SIZE-F2**: 仅本地播放前提下禁用网络协议和 Linux OpenSSL（用户决定保留网络）
- **MEM-F1**: 8K 7680x4320 × 30 分钟门禁（UHD-02，延续自 v2.0）
- **RESZ-F1**: 平滑分辨率切换的**实现与阶梯实测**（依据 RESZ-01..04 调查结论的专门工程计划；候选方向：纹理环重分配优化 / 双环预分配 / 原生窗口路径；含 2026-12-02 移入的 A/B 帧时间阶梯实测——设计见 Phase 27 归档文档）
- **A4K-F1**: HDR/10-bit 内容的 Anime4K 支持
- **A4K-F2**: 按内容类型自动选模式（区别于 A4K-03 的按分辨率/GPU 选强度档）
- **THMB-F1**（v0.1.10.x）: 悬停预览（时间轴跟随的静态缩略图跑通后再加）
- **THMB-F2**（v0.1.10.x）: HDR → SDR 色调映射（实测确认偏色后）
- **THMB-F3**（v0.1.10.x）: HiDPI（按 devicePixelRatio 匹配目标尺寸）
- **THMB-F4**（v0.1.10.x）: 缩略图可观测统计（命中率 / 耗时 / 失败原因分布）
- **THMB-F5**（v2+）: 磁盘缓存（需要 `path_provider` 或新的平台代码，与零新增依赖约束冲突，再议）
- **THMB-F6**（v2+）: 首个非黑帧选帧、预览条 sprite 图集
- **SUBT-F1**（v0.1.11 推迟，用户 2026-12-27 未纳入）: 双字幕（`secondary-sid` 选择 + 独立 delay / pos / scale / visibility；`MpvTrack.mainSelection`）
- **SUBT-F2**（v0.1.11 推迟）: 字幕文件自动重载配方（App 侧文件监视 + `reloadSubtitle()`）
- **SUBT-F3**（不在本库范围，App 侧）: 字幕选择面板（语言名列表、一点即切换、可添加外挂）——用户 2026-12-27 裁定留到软件规划阶段考虑；本库只提供它需要的数据与 API（`MpvTrack` 的 forced / image / externalFilename、`cached` 切换、`sub-add` / `sub-remove` / `sub-reload`、语言名常量表 SUBY-14）
- **SUBS-F1**（v0.1.11 推迟，用户 2026-12-27 未纳入）: 全量字幕清单 getter（`sub-lines` 是整轨属性且在 TICK 更新名单上——只能按需拉取、永不绑定；前置 = mpv#19053 结论；与 `sub-ass-prune-delay` 互斥）
- **SUBS-F2**（v0.1.11 推迟）: `sub-start` / `sub-end` 可空状态（懒绑定，不加 Dart 节流）
- **SUBS-F3**（v0.1.11 推迟，Tier 2）: `sub-speed` 状态绑定
- **SUBY-F1**（v0.1.11 推迟）: SDH / regex 过滤器配方（regex 仅非 Windows）
- **SUBY-F2**（Tier 2）: 循环便捷 `nextSubtitleTrack`
- **CLEAN-F1**（v0.1.11 推迟）: 经 `tools/gen_options.dart` 给 4 个 `OPT_REPLACED` 别名加 `@Deprecated`（只加不删，需保证生成结果字节一致）

## Out of Scope

- **平滑分辨率切换的实现** — v0.1.8 只调查（RESZ-01..04）；实现留给未来专门工程计划（用户 2026-11-29 决定"不着急"）
- **loop-playlist 次数 N** — 用户确认不做；主流产品只有三态循环（media_kit/Media3/VLC 一致）
- **HDR-aware Anime4K** — A4K-F1
- **按内容类型自动选模式** — A4K-F2（A4K-03 是按分辨率/GPU 选强度档，不是按内容选模式）
- **RE 派生代码进入发布产物 / 预构建二进制再分发** — GPL 污染与许可红线（LEGAL-03）
- **移动端（Android/iOS/web）** — 延续既有约束
- **ADR-0004 常量/公共枚举变更** — reason 语法与 `MpvVideoBackend` 冻结
- **新增第三方依赖（v0.1.10）** — 缩略图候选包逐一排除（无桌面平台 / 依赖系统 FFmpeg 或 Media Foundation / SDK 下限高于本仓库 / 已下架或 discontinuation）；用自带 libmpv 后台解码
- **往 `MpvPlaylistEntry` 加缩略图字段、默认对网络流取图、缩略图默认硬解、用正在播放的 `Player` 截图、取图失败向 UI 抛异常** — 缩略图研究明确排除的做法
- **`packages/*` 内长期 isolate / 后台线程、原生插件内加线程** — C-#5 的一次性 helper isolate 由 LIFE-01 实测裁定，属唯一例外
- **彻底移除通道里的裸句柄地址** — 需让插件链接 libmpv，超出外科修复许可（用户 2026-12-04 裁定保留地址 + lease）
- **DRM 解密组件（libdvdcss / libaacs / libbdplus）** — 法律风险最高的三类组件，禁止进入 bundle
- **构建体积优化（strip 复核 / LTO / gc-sections）** — v0.1.10 清理阶段聚焦运行期效率与内存占用；体积方向用户未选，留待后续
- **在线字幕搜索 / 下载 / 翻译 / Whisper（PotPlayer Tier 3）** — 所有播放器都做在 App 侧；引擎只留两个接入点（写入 `addSubtitle('memory://…')`，读取 `subtitleText`）
- **字幕编辑器 / TTS / 合并字幕 / 两点同步 / 另存或转格式** — mpv 无对应能力，需外挂解析与写入
- **字幕选择面板 UI（现成 Flutter 部件或示例演示）** — 属 App 侧，留到软件规划阶段考虑（用户 2026-12-27）；本库只提供数据、API 与语言名常量表
- **字体包 / 视频旁字体文件夹的自动加载、字体安装或下载** — 用户 2026-12-27 裁定不做（mpv 默认已自动读取 `.ass` 内嵌字体与 MKV 附件字体）；`sub-fonts-dir` 只留文档配方
- **Dart 侧字幕解析、Flutter 自绘字幕层、字幕渲染到 widget 而非视频画面** — 违背「拼接不造码」且与 mpv 内合成重复
- **Dart 侧「智能」逻辑（自动选语言、外挂优先内嵌、`&&` 语言表达式）** — PotPlayer Tier 2，属 App 侧策略；例外（用户 2026-12-27 明确授权）：`Player` 默认按系统语言写 `slang` 及其别名（SUBY-11）与字幕语言表及其查表函数（SUBY-12 / SUBY-14，覆盖界面 8 种语言）
- **界面 8 种语言之外的语言后缀别名** — 用户 2026-12-27 裁定映射表范围 = 界面 8 种语言做全；其它语言的标准代码原样显示，以后按需加行（纯数据）
- **PotPlayer Tier 1 中 mpv 无对应能力的子部分** — 自动监视字幕文件变化、「只在两条之间循环」、按文件编码对话框 UI、第二描边 / Scale XY / Charset 字段、单个字体文件选择器、歌词专用渲染、写系统剪贴板（Flutter 侧 `Clipboard`）、对文本字幕的 forced 过滤、位图次字幕的重定位与避让
- **`sub-filter-jsre`（MuJS）、SRV3 / YouTube 字幕（subrandr）** — 构建配方冻结，文档标注即可
- **为 pub 分数添加 Android / iOS 空壳声明、移动端字幕渲染** — 诚实上限；pana 平台分与平台数量无关
- **升级 libass / harfbuzz / freetype / FFmpeg / mpv 版本** — 配方冻结；libass master 的未发布修复只跟踪（0.17.6）
- **携带未合并的上游 PR、手改生成文件（options.dart / catalog.dart）** — 补丁门禁与生成器单一来源；未合并 PR 只能在停点由用户逐次批准
- **对 PotPlayer 二进制的任何逆向 / 反汇编 / 反编译（含 REA）** — `D:\PotPlayer\License.txt:513` 禁止

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| VENDOR-01 | Phase 23 | Complete |
| VENDOR-02 | Phase 23 | Complete |
| VENDOR-03 | Phase 23 | Complete |
| VENDOR-04 | Phase 23 | Complete |
| VENDOR-05 | Phase 23 | Complete |
| VENDOR-06 | Phase 23 | Complete |
| RESZ-01 | Phase 23（并行轨道，时间盒） | Complete |
| LCYC-01 | Phase 24 | Complete |
| LCYC-02 | Phase 24 | Complete |
| PLIST-01 | Phase 25 | Complete |
| PLIST-02 | Phase 25 | Complete |
| PLIST-03 | Phase 25 | Complete |
| PLIST-04 | Phase 25 | Complete |
| PLIST-05 | Phase 25 | Complete |
| A4K-01 | Phase 26 | Complete |
| A4K-02 | Phase 26 | Complete |
| A4K-03 | Phase 26 | Complete |
| A4K-04 | Phase 26 | Complete |
| A4K-05 | Phase 26 | Complete |
| RESZ-02 | Phase 27 | Complete |
| RESZ-03 | Phase 27 | Complete |
| RESZ-04 | Phase 27 | Pending |
| LEGAL-01 | Phase 28 | Complete |
| LEGAL-02 | Phase 28 | Complete |
| LEGAL-03 | Phase 28 | Complete |
| REL-01 | Phase 28 | Complete |
| REL-02 | Phase 28 | Complete |
| BUGCLN-01 | Phase 29 | Complete |
| BUGCLN-02 | Phase 29 | Complete |
| CTX7SEC-01 | Phase 30 | Complete |
| CTX7SEC-02 | Phase 30 | Complete |
| FLKE-01 | Phase 31 | Complete |
| FLKE-02 | Phase 31 | Complete |
| FLKE-03 | Phase 31 | Complete |
| FLKE-04 | Phase 31 | Complete |
| FLKE-05 | Phase 31 | Complete |
| LIFE-01 | Phase 32 | Complete (32-06; 3/6 legs — Windows ×2 / macOS-15 infra-unmeasured, WINDOWS #11/#12) |
| LIFE-02 | Phase 32 | Complete (32-06; 3/6 legs under targetUs=200000 — Windows ×2 / macOS-15 infra-unmeasured) |
| LIFE-03 | Phase 32 | Complete (32-04 + 32-05) |
| LIFE-04 | Phase 32 | Complete (32-05) |
| LIFE-05 | Phase 32 | Complete (32-04) |
| LIFE-06 | Phase 32 | Complete (32-04) |
| LIFE-07 | Phase 33 | Complete (33-07; linux ×2 hosted lease-entry ×8 + Windows local double-green; windows hosted INFRA-UNMEASURED — 0xc0000135 third recurrence, WINDOWS #14) |
| LIFE-08 | Phase 33 | Complete (33-03/33-04 + 33-07; Windows local stale-handle segment double-green + linux legs green; hosted integration legs INFRA-UNMEASURED — skipped by upstream leg) |
| LIFE-09 | Phase 33 | Complete (33-04 + 33-07; Windows local typed-StateError / no-texture / process-alive; hosted INFRA-UNMEASURED) |
| LIFE-10 | Phase 33 | Complete |
| THMB-01 | Phase 34 | Complete（34-01 spike 固化；34-05 S13 parity 本机取证 + 托管 record-only；CI 腿待收口派发） |
| THMB-02 | Phase 34 | Complete（34-03 编排 + 34-04 真实引擎端到端 + 34-05 D10 兼容出口） |
| THMB-03 | Phase 34 | Complete |
| THMB-04 | Phase 34 | Complete |
| THMB-05 | Phase 34 | Complete（34-03 编排 + 34-04 真实并发冒烟） |
| THMB-06 | Phase 34 | Complete（34-03 编排 + 34-04 真实混表） |
| THMB-07 | Phase 34 | Complete |
| THMB-08 | Phase 34 | Complete（34-04 四路径+空闲归零） |
| THMB-09 | Phase 34 | Complete |
| THMB-10 | Phase 34 | Complete |
| PERF-01 | Phase 35 | Complete |
| PERF-02 | Phase 35 | Complete |
| PERF-03 | Phase 35 | Complete |
| PERF-04 | Phase 35 | Complete |
| PERF-05 | Phase 35 | Complete |
| REL-03 | Phase 36 | Complete |
| REL-04 | Phase 36 | Complete |
| REL-05 | Phase 36 | Complete |
| ROUT-01 | Phase 37 | Complete |
| ROUT-02 | Phase 37 | Complete |
| ROUT-03 | Phase 37 | Complete |
| ROUT-04 | Phase 37 | Complete |
| ROUT-05 | Phase 37 | Complete |
| ROUT-06 | Phase 37 | Complete |
| SUBI-01 | Phase 38 | Complete |
| SUBI-02 | Phase 38 | Complete |
| SUBI-03 | Phase 38 | Complete |
| SUBI-04 | Phase 38 | Complete |
| SUBI-05 | Phase 38 | Complete |
| SUBI-06 | Phase 38 | Complete |
| SUBI-07 | Phase 38 | Complete |
| SUBI-08 | Phase 38 | Complete |
| SUBT-01 | Phase 39 | Complete |
| SUBT-02 | Phase 39 | Complete |
| SUBT-03 | Phase 39 | Complete |
| SUBT-04 | Phase 39 | Complete |
| SUBT-05 | Phase 39 | Complete |
| SUBT-06 | Phase 39 | Complete |
| SUBT-07 | Phase 39 | Complete |
| SUBT-08 | Phase 39 | Complete |
| SUBT-09 | Phase 39 | Complete |
| SUBS-01 | Phase 39 | Complete |
| SUBS-02 | Phase 39 | Complete |
| SUBS-03 | Phase 39 | Complete |
| SUBS-04 | Phase 39 | Complete |
| SUBY-01 | Phase 40 | Pending |
| SUBY-02 | Phase 40 | Pending |
| SUBY-03 | Phase 40 | Pending |
| SUBY-04 | Phase 40 | Pending |
| SUBY-05 | Phase 40 | Pending |
| SUBY-06 | Phase 40 | Pending |
| SUBY-07 | Phase 40 | Pending |
| SUBY-08 | Phase 40 | Pending |
| SUBY-09 | Phase 40 | Pending |
| SUBY-10 | Phase 40 | Pending |
| SUBY-11 | Phase 40 | Pending |
| SUBY-12 | Phase 40 | Pending |
| SUBY-13 | Phase 40 | Pending |
| SUBY-14 | Phase 40 | Pending |
| SUBY-15 | Phase 40 | Pending |
| MEM-01 | Phase 41 | Pending |
| MEM-02 | Phase 41 | Pending |
| MEM-03 | Phase 41 | Pending |
| MEM-04 | Phase 41 | Pending |
| MEM-05 | Phase 41 | Pending |
| MEM-06 | Phase 41 | Pending |
| MEM-07 | Phase 41 | Pending |
| SPM-01 | Phase 42 | Pending |
| SPM-02 | Phase 42 | Pending |
| SPM-03 | Phase 42 | Pending |
| REL-06 | Phase 43 | Pending |
| REL-07 | Phase 43 | Pending |
| REL-08 | Phase 43 | Pending |
| REL-09 | Phase 43 | Pending |
| REL-10 | Phase 43 | Pending |
| REL-11 | Phase 43 | Pending |
| REL-12 | Phase 43 | Pending |
| REL-13 | Phase 43 | Pending |

**Coverage:** v0.1.8：27/27 v1 requirements mapped（Phase 23 x7、Phase 24 x2、Phase 25 x5、Phase 26 x5、Phase 27 x3、Phase 28 x5）。RESZ-01 是 Phase 23 的并行轨道（证据抢救不等 vendor 替换）；RESZ-02..04 在 Phase 27（需要重基后的新基线，RESZ-04 报告为最后一个技术收尾）。v0.1.9：4/4 mapped（Phase 29 x2、Phase 30 x2）。v0.1.10：33/33 mapped（Phase 31 x5、Phase 32 x6、Phase 33 x4、Phase 34 x10、Phase 35 x5、Phase 36 x3；33 条 = FLKE x5、LIFE x10、THMB x10、PERF x5、REL x3，无孤儿、无重复；路线图 2026-12-04）。v0.1.11：60/60 mapped（Phase 37 x6、Phase 38 x8、Phase 39 x13、Phase 40 x15、Phase 41 x7、Phase 42 x3、Phase 43 x8；60 条 = ROUT x6、SUBI x8、SUBT x9、SUBS x4、SUBY x15、MEM x7、SPM x3、REL x8，无孤儿、无重复；SUBS 并入 Phase 39、CLEAN 并入 SUBT（同在 Phase 39）；路线图 2026-12-27）。
