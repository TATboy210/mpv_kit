# Requirements: mpv_kit

**Defined:** 2026-11-29（v0.1.8）· **v0.1.10 追加:** 2026-12-04
**Milestone:** v0.1.10 稳定性加固、播放列表缩略图与效率清算（上一版：v0.1.8 mpv 0.42.0 重基、Anime4K 与平滑分辨率切换调查；v0.1.9 见下方小节）
**Core Value:** 以尽可能小的源码改动，换取可验证的稳定性与 4K/8K UHD 长时间满帧播放能力——不崩溃、不泄漏、不积压。

**里程碑约束（v0.1.10，用户 2026-12-04 确认）：**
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
- [ ] **THMB-03**: 保宽高比 fit-in-box 缩放，帧在 mpv 内缩小；整表预生成期间进程峰值增量与主播放丢帧计数不升（数值写入验收） — ◐ CI 半边完成（34-04 2026-12-13：真实 bundle 上 fitIntoBox 尺寸逐项断言 160x90/160x284/240x180 永不放大）；Windows 真机数值（峰值/丢帧）属 34-07
- [x] **THMB-04**: 按字节预算的内存 LRU、同键在途去重、文件变化失效；缓存键不含 `MpvPlaylistEntry.id`；不做磁盘缓存
- [x] **THMB-05**: 并发上限（默认 1、可配）、取消与超时、公平性（可见区按需 > 光标附近预生成 > 其余） — ✅ 34-03（纯 Dart 半边）+ 34-04（2026-12-13）：真实并发冒烟——maxConcurrent=2 双真实 core 在途峰值 == 2（thmb-conc-1 行）
- [x] **THMB-06**: 整表预生成与进度流 `{completed, total, failed}`；单条失败（audio-only、无视频轨、图片、网络流、不可 seek、损坏 / DRM）不影响其余条目；DRM 只产生失败态，不新增任何解密组件 — ✅ 34-03（编排半边）+ 34-04（2026-12-13）：真实混表（正常+audio-only+损坏）进度终态 (1,3,2) 单调 + 失败隔离 + cancelled 三态分离（thmb-pregen-1 行）
- [x] **THMB-07**: `mpv_kit_video` 便捷层：`ui.Image` 转换、`ImageProvider`、现成 widget（跟随 `playlistEvents`，构造零副作用、`start()` 才启动）；只用 Flutter 3.38.0 已证明存在的 `dart:ui` API
- [x] **THMB-08**: 成功 / `MpvException` / 超时取消 / 父级 `Player` 关闭四条路径后存活后台实例计数为 0 — ✅ 34-04（2026-12-13）：四路径 + 空闲自毁共五条 aliveWorkerCount==0 断言全绿（thmb-dispose-1 行 ×5）；拆除逐 core 走 Phase 32 disposeAsync + coreDisposed 有界等待，零自写超时
- [ ] **THMB-09**: `screenshot-raw`（显式 `video` flag + `rgba`）、`--start`、seek、`--access-references=no` 逐条在真实 v0.42.0 bundle 三平台 CI 实测；example 的 `PlaylistSection` 接入缩略图 — ◐ 引擎级端到端半边完成（34-04 2026-12-13：真实 bundle 上 screenshot-raw 双参数显式 / --start 文件局部 / access-references=no 钉死 + 读回断言；seek 语义经 mode-A start-form，S2c 记录行在案）；三平台 CI 腿由目录扫描自动携带（待阶段收口派发取证）；example 接入属 34-07
- [ ] **THMB-10**: `Player.screenshot()` 新增可选 `format` 参数（只增不破）并修正文档（`bgr0` 填充字节未定义，不能直接当预乘 BGRA 使用）

### PERF 死代码清理与实测效率

- [ ] **PERF-01**: 新基线：Windows 真机 1080p + 默认硬解的 Working Set 与 Private Bytes / 提交量，重复采样并设方差门槛（CI 数值只作相对参考）；硬门禁 Working Set < 250 MB 沿用
- [ ] **PERF-02**: 分级台账（删除项、理由、证据：全仓 grep 含 example / test、导出清单、冻结测试结果）；补上 Phase 29 整体排除未分类的 `mpv_kit_video`，候选逐条相对保护面分类
- [ ] **PERF-03**: 删除后 analyzer（`--fatal-infos`）、三包测试、三平台真实 libmpv 测试与 integration test 复绿；golden 复验零非许可改动
- [ ] **PERF-04**: 效率 / 内存优化只在基线测量证实后进行，每项附前后数值，改完复测对比 PERF-01 无回归
- [ ] **PERF-05**: 重新运行 Mimosa 完整审计（v0.1.9 提交前扫描未完成 `scanner_enobufs`），结果如实记录

### REL v0.1.10 发布

- [ ] **REL-03**: `release.yml` 的 publish job 去掉无条件 `--prerelease`，stable + Latest 不再依赖手工转正
- [ ] **REL-04**: 逐步门控发布链：六目标 CI + golden / 门禁 + 各阶段 VERIFICATION 全绿 → tag → GitHub Release（stable + Latest）→ bundle pin → pub.dev 三包 0.1.10；任何失败立即停下汇报，绝不推红
- [ ] **REL-05**: `SECURITY.md` 的 SC-3 行随 bundle pin 更新（当前仍写 `v0.1.8`）；三包版本号与 CHANGELOG 0.1.9 → 0.1.10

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
| THMB-03 | Phase 34 | Pending（CI 半边 Complete 34-04；真机数值 34-07） |
| THMB-04 | Phase 34 | Complete |
| THMB-05 | Phase 34 | Complete（34-03 编排 + 34-04 真实并发冒烟） |
| THMB-06 | Phase 34 | Complete（34-03 编排 + 34-04 真实混表） |
| THMB-07 | Phase 34 | Complete |
| THMB-08 | Phase 34 | Complete（34-04 四路径+空闲归零） |
| THMB-09 | Phase 34 | Pending（引擎级端到端半边 Complete 34-04；CI 派发取证 + example 34-07） |
| THMB-10 | Phase 34 | Pending |
| PERF-01 | Phase 35 | Pending |
| PERF-02 | Phase 35 | Pending |
| PERF-03 | Phase 35 | Pending |
| PERF-04 | Phase 35 | Pending |
| PERF-05 | Phase 35 | Pending |
| REL-03 | Phase 36 | Pending |
| REL-04 | Phase 36 | Pending |
| REL-05 | Phase 36 | Pending |

**Coverage:** v0.1.8：27/27 v1 requirements mapped（Phase 23 x7、Phase 24 x2、Phase 25 x5、Phase 26 x5、Phase 27 x3、Phase 28 x5）。RESZ-01 是 Phase 23 的并行轨道（证据抢救不等 vendor 替换）；RESZ-02..04 在 Phase 27（需要重基后的新基线，RESZ-04 报告为最后一个技术收尾）。v0.1.9：4/4 mapped（Phase 29 x2、Phase 30 x2）。v0.1.10：33/33 mapped（Phase 31 x5、Phase 32 x6、Phase 33 x4、Phase 34 x10、Phase 35 x5、Phase 36 x3；33 条 = FLKE x5、LIFE x10、THMB x10、PERF x5、REL x3，无孤儿、无重复；路线图 2026-12-04）。
