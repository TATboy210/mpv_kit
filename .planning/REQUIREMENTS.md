# Requirements: mpv_kit

**Defined:** 2026-11-29
**Milestone:** v0.1.8 mpv 0.42.0 重基、Anime4K 与平滑分辨率切换调查
**Core Value:** 以尽可能小的源码改动，换取可验证的稳定性与 4K/8K UHD 长时间满帧播放能力——不崩溃、不泄漏、不积压。

**里程碑约束：**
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

- [x] **RESZ-01**: 证据抢救（**里程碑第一批工作，时间盒**）：zhongfly/mpv-winbuild GitHub Actions run `37941083740` 日志（~2027-01 过期）、构建配方 pin、mpv.exe 二进制自报信息（SHA256 `b9eef8b7…99e8`，内嵌 v0.41.0-1113-gfd9265a90）归档到 `.planning/research/resz-evidence/`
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

### BUGCLN 死代码与潜伏 bug 清理（Phase 29，用户 2026-11-30 加入）

- [ ] **BUGCLN-01**: 死代码清扫零误删——code-review-graph `dead_code` 辅助定位 + 人工复核；**protected surface（统一 RenderBackend 生命周期、平台原生后端、golden 测试）零触碰**，触及保护面的清单条目全部剔除并注明
- [ ] **BUGCLN-02**: 已知缺陷全部有归宿——REVIEW-DISPOSITION open 项 + pending todo + CONCERNS 缺陷逐条 fixed / wontfix（带理由）/ filed（带跟踪位置）；清理后 PATCH-DRIFT、api_freeze、bundle_test 与受影响包测试复绿

### CTX7SEC Context7 数据与代码安全性验证（Phase 30，用户 2026-11-30 加入）

- [ ] **CTX7SEC-01**: Context7 影响面证据链——检索记录与本仓库代码对照审计完成，零 Context7 派生代码进入任何提交（含 master 专属语义误入检查：参数 23、PR #18842 行为在 0.42.0 基座上零引用）
- [ ] **CTX7SEC-02**: 外部数据面安全核验——全部外部来源（vendor tarball、zhongfly 产物、hook 下载链）完整性证据在案；SECURITY.md 以 threats_open=0 落地

## Future Requirements

- **SIZE-F1**: FFmpeg `--disable-filters` + mpv 实际依赖 filter 白名单（风险最高，需完整格式矩阵覆盖后再议）
- **SIZE-F2**: 仅本地播放前提下禁用网络协议和 Linux OpenSSL（用户决定保留网络）
- **MEM-F1**: 8K 7680x4320 × 30 分钟门禁（UHD-02，延续自 v2.0）
- **RESZ-F1**: 平滑分辨率切换的**实现与阶梯实测**（依据 RESZ-01..04 调查结论的专门工程计划；候选方向：纹理环重分配优化 / 双环预分配 / 原生窗口路径；含 2026-12-02 移入的 A/B 帧时间阶梯实测——设计见 Phase 27 归档文档）
- **A4K-F1**: HDR/10-bit 内容的 Anime4K 支持
- **A4K-F2**: 按内容类型自动选模式（区别于 A4K-03 的按分辨率/GPU 选强度档）

## Out of Scope

- **平滑分辨率切换的实现** — v0.1.8 只调查（RESZ-01..04）；实现留给未来专门工程计划（用户 2026-11-29 决定"不着急"）
- **loop-playlist 次数 N** — 用户确认不做；主流产品只有三态循环（media_kit/Media3/VLC 一致）
- **HDR-aware Anime4K** — A4K-F1
- **按内容类型自动选模式** — A4K-F2（A4K-03 是按分辨率/GPU 选强度档，不是按内容选模式）
- **RE 派生代码进入发布产物 / 预构建二进制再分发** — GPL 污染与许可红线（LEGAL-03）
- **移动端（Android/iOS/web）** — 延续既有约束
- **ADR-0004 常量/公共枚举变更** — reason 语法与 `MpvVideoBackend` 冻结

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
| BUGCLN-01 | Phase 29 | Pending |
| BUGCLN-02 | Phase 29 | Pending |
| CTX7SEC-01 | Phase 30 | Pending |
| CTX7SEC-02 | Phase 30 | Pending |

**Coverage:** 27/27 v1 requirements mapped（Phase 23 x7、Phase 24 x2、Phase 25 x5、Phase 26 x5、Phase 27 x3、Phase 28 x5）。RESZ-01 是 Phase 23 的并行轨道（证据抢救不等 vendor 替换）；RESZ-02..04 在 Phase 27（需要重基后的新基线，RESZ-04 报告为最后一个技术收尾）。
