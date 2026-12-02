# 04 — 预编译 `mpv.exe` 平滑分辨率切换（RESZ）溯源验证与静态结构调查报告

- **Date:** 2026-12-02
- **Status:** approved / passed Phase 28 LEGAL-01 & LEGAL-03 review gate
- **Phase / Plan:** Phase 27（RESZ 平滑分辨率切换调查）· Plan 27-01（RESZ-02 溯源验证链，§1–§3）+ Plan 27-03（RESZ-04 架构对比、假说目录与 RESZ-F1 候选方向，§4–§8）
- **Related:** `docs/reverse-engineering/01-libmpv-render-pipeline.md`、`docs/reverse-engineering/02-flutter-windows-external-texture.md`、`docs/reverse-engineering/03-flutter-windows-texture-consumption.md`、`docs/perf/2026-11-03-switch-resize.md`、`.planning/ROADMAP.md` §Phase 27、`.planning/phases/27-resz/27-CONTEXT.md`、`.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md`

---

## 1. 目标、方法与溯源姿态

本报告服务于 `mpv_kit` v0.1.8 里程碑 Phase 27（**RESZ-02**），目标是针对本地下载目录中观察到「视频分辨率切换观感平滑」的预编译独立播放器 `mpv.exe`（目录名 `mpv-x86_64-20261009-git-fd9265a905`）建立可审计的**溯源验证链**（provenance verification chain），回答两个核心事实问题：

1. 该二进制对应的上游 `mpv-player/mpv` 源码基线与双仓 Windows 构建配方（`zhongfly/mpv-winbuild` + `shinchiro/mpv-winbuild-cmake`）是什么，是否包含任何非上游平滑补丁？
2. 与 `mpv_kit` 在 Phase 23 重基后的官方 `v0.42.0` 基座相比，该预编译二进制在时间线上处于什么位置——特别是验证 `v0.42.0` 是否存在「落后于上游（behind upstream）」的误判？

按照 Phase 27 锁定决策（`27-CONTEXT.md` **D-01**、**D-03**、**D-04**、**D-05**、**D-06**），本阶段为**纯案头调查**（product code diff = 0，真机实验时间 = 0）；所有关于 `frame hitch`、`texture ring`、`keep_front`、`vo_reconfig` 与原生窗口路径差异的架构层归因均保留为带明确标注的「假说」（§4–§8 由 27-03 展开），实际 A/B 帧时间阶梯实测归入未来 `RESZ-F1` 工程计划。

### 1.1 Artifact Pin（目标产物与本地输入钉扎表）

| 属性 (Property) | 值 (Value) |
|---|---|
| 目标可执行文件路径 | `C:/Users/REDACTED/Downloads/mpv-x86_64-20261009-git-fd9265a905/mpv.exe`（仓库外只读输入，**从未在开发宿主执行**） |
| `mpv.exe` 字节大小 | `121,823,744` bytes |
| `mpv.exe` SHA-256 | `b9eef8b7bdf6c685c4ef0673388a01005eaa7b697677d439dd89d1589d8999e8`（CRC32: `C3BBDBD2`） |
| `mpv.exe` 文件修改时间 | `2026-10-09 20:12:55.3828539 +0800`（= `2026-10-09T12:12:55.3828539Z`） |
| 唯一内嵌版本串 | `v0.41.0-1113-gfd9265a90`（`grep -aoE` 静态提取，与 `binary-version-strings.txt` 一致） |
| 伴随离线压缩包路径 | `C:/Users/REDACTED/Downloads/mpv-x86_64-20261009-git-fd9265a905.7z`（仓库外只读输入） |
| `.7z` 字节大小与 SHA-256 | `33,549,707` bytes · `ae54555964ddd7c7b92010cec8a1892d0b01245991f876d3f63dfcb59b55f6a9` |
| 上游 `mpv-player/mpv` 完整提交 | `fd9265a9058d32d2cfdb16a02114669a6a62209e`（`context_angle: remove the D3D9 renderer`，committer date `2026-10-09T11:01:09Z`） |
| 对应 `zhongfly/mpv-winbuild` 提交 | `139f1eed320e51e22e66dc92144649fa5b3a7ff4`（Daily Build `37927355727`，与本地 `.7z` 匹配；另见 CI Build `37921161855` 的 `f5eae1888170` 细化修正） |
| 对应 `shinchiro/mpv-winbuild-cmake` 提交 | `b2856ee6deed6957380b32465f359e67f67fafd8`（`2026-10-06T14:55:37Z`） |
| 本地只读证据档案目录 | `.planning/research/resz-evidence/`（由 Phase 23 RESZ-01 抢救，`.gitignore:9` 忽略，**永不 `git add -f` 入库**，per D-06） |
| 静态逆向工具与时间盒 | `python3 -I` 纯标准库 PE 解析 + `D:/ghidra_12.2_PUBLIC`（Ghidra 12.2 headless，纯 Java `GhidraScript`，仓库外临时目录 `D:/ghidra-work-resz/`，**4 小时硬顶** per D-03） |

### 1.2 证据分级体系与 `identity ≠ provenance` / `best-effort provenance` 站位声明

遵循 `.planning/research/STACK.md`（§Feature Area (c)）与 `.planning/research/PITFALLS.md`（RE-1 / RE-3 / RE-4），本报告严格按六层证据阶梯组织并标注每一层的证明边界：

| 层级 (Tier) | 证据类别 | 本阶段状态 | 证明边界说明 |
|---|---|---|---|
| Tier 1 | 本地 `mpv.exe` 哈希、内嵌版本串与本地 `.7z` 离线哈希定版 | 已完成（§2.1） | 仅证明本地字节流自身身份（**artifact identity**）与压缩包归属，单凭此层不等于源码溯源证明 |
| Tier 2 | 上游 `mpv-player/mpv` 只读 GitHub API 核验（`describe` 计数、无截断 `video/out/` diff、PR #18842 时间线） | 已完成（§2.2） | 永久可复核的上游 Git 事实；证明 `fd9265a905` 早于 `v0.42.0` 且两基线均早于 PR #18842 |
| Tier 3 | 双仓构建配方 Git 历史（`zhongfly/mpv-winbuild @ 139f1eed320e` + `shinchiro/mpv-winbuild-cmake @ b2856ee6deed`） | 已完成（§2.3） | 证明公开构建脚本与补丁集不含 mpv `video/out/` 或 `w32_common` 私有补丁 |
| Tier 4 | GitHub Actions 运行日志（`37921161855` / `37927355727` + `37941083740` 纠偏）、purged release 负向证据、存续的 Sigstore SLSA v1 `attestation` | 已完成（§2.4） | 存续的 Sigstore `attestation` 以加密签名将本地 `.7z` 绑定到 GHA run `37927355727` 与 `zhongfly/mpv-winbuild @ 139f1eed320e`；但构建内依赖树动态拉取且复用了 GHA cache |
| Tier 5 | 隔离 VM 内执行 `mpv.com --version` 自报编译配置 | **本阶段省略**（见 §1.3） | 受 D-01 纯案头约束与 T-27-01 宿主安全边界，绝不在开发宿主执行任何目标二进制 |
| Tier 6 | 廉价静态 PE/字符串核查 + Ghidra 12.2 headless 结构比对（4h 硬顶） | 见 §3 | 静态结构一致性为佐证而非加密证明；仅产出行为与结构统计，**零反编译伪代码** |

**核心不确定性限定（Standing Qualifiers）：**

- **`identity ≠ provenance`**：本地 `mpv.exe` 的 SHA-256（`b9eef8b7…99e8`）、内嵌字符串 `v0.41.0-1113-gfd9265a90` 及目录布局仅标识字节流身份（artifact identity），不构成独立源码溯源证明；同样，即便本地 `.7z` 通过了存续的 GitHub Sigstore SLSA v1 证明校验（见 §2.4），该签名覆盖的是 CI workflow 对 `.7z` 压缩包的产出归属，而非对约 80 个动态拉取/缓存恢复的第三方源码树做字节级可复现构建锁定。
- **`best-effort provenance`**：上游 release `2026-10-09-fd9265a905` 及其 `sha256.txt` 已因 `zhongfly/mpv-winbuild` 的 30 天滚动清理窗口永久删除（见负向证据 `release-2026-10-09-fd9265a905.purged.txt`），且 LLVM/MinGW LTO 交叉编译产物不可字节级复现（`PITFALLS.md` RE-1）。因此本报告全部溯源归属结论均为 **`best-effort provenance`**（尽最大努力的多层证据交叉印证），而非可复现构建（reproducible build）级证明。

### 1.3 明确排除项与合规红线

1. **禁止「可复现重建字节比对」（`PITFALLS.md` RE-1）**：MinGW/LLVM LTO 静态链接受路径、LTO 调度与时间戳影响，本地重建永远不会与预编译二进制字节一致；本调查明确将其判为死路，不执行任何重建比对。
2. **禁止在开发宿主执行目标二进制（T-27-01 / `STACK.md` Tier 5）**：`mpv.exe` 与 `mpv.com` 均视为不可信外部二进制，全程仅作只读哈希、静态字节扫描与 Ghidra 静态导入；Tier 5（隔离 VM `mpv.com --version`）按 **D-01** 纯案头决定在本阶段显式省略。
3. **证据目录永不入库（D-06，不可逆姿态）**：`.planning/research/resz-evidence/` 中的 11 份抢救档案在本报告中仅以只读引用 + 16 位 SHA-256 锚点与行号呈现，绝不执行 `git add -f`，绝不向该目录写入任何文件。
4. **GPL 隔离与零反编译伪代码（LEGAL-03 / `PITFALLS.md` RE-4）**：本报告不复制任何 GPL 构建脚本源码片段，不包含任何反编译伪代码，不把任何 `.exe` / `.7z` / Ghidra 工程文件放入仓库，且不改动 `packages/`、`example/`、`native/` 下的任何产品或保护面代码。

---

## 2. Tier 1–4 溯源验证链与上游时间线

### 2.1 Tier 1：本地二进制身份复核与 `.7z` 离线定版

对本地下载目录及 `.planning/research/resz-evidence/` 只读基线执行独立复核（2026-12-02，未执行任何二进制）：

1. **已解压 `mpv.exe` 复核**：
   - 字节大小：`121,823,744` bytes；SHA-256：`b9eef8b7bdf6c685c4ef0673388a01005eaa7b697677d439dd89d1589d8999e8`（CRC32：`C3BBDBD2`），与 `.planning/research/resz-evidence/binary-identity.txt`（16 位锚点 `19fd5f0971227b55`）逐字节一致。
   - 静态字符串正则提取 `grep -aoE "v0\.41\.0-1113-gfd9265a9[0-9a-f]*" mpv.exe | sort -u` 仅命中唯一串 **`v0.41.0-1113-gfd9265a90`**，与 `.planning/research/resz-evidence/binary-version-strings.txt`（锚点 `b7d97d1b2412a5be`）一致。
   - 顶层目录清单（`doc/`、`installer/`、`mpv/`、`mpv-register.bat`、`mpv-unregister.bat`、`mpv.com`、`mpv.exe`、`updater.bat`）与 `zhongfly/mpv-winbuild` 打包布局一致（弱信号，遵守 `identity ≠ provenance`）。
2. **本地 `.7z` 离线哈希定版（消除 11:01Z CI Build vs 12:01Z Daily Build 歧义）**：
   - 本地仍存留原压缩包 `C:/Users/REDACTED/Downloads/mpv-x86_64-20261009-git-fd9265a905.7z`（下载时间 `2026-10-10 14:15:01 +0800`）。离线 `stat -c %s` 与 `sha256sum` 实测结果如下表所示：

| 来源对照项 | 字节大小 | SHA-256 | 与本地 `.7z` 比对 | 日志锚点 |
|---|---|---|---|---|
| 本地 `Downloads/mpv-x86_64-20261009-git-fd9265a905.7z` | `33,549,707` | `ae54555964ddd7c7b92010cec8a1892d0b01245991f876d3f63dfcb59b55f6a9` | **基准对象** | 本地 `sha256sum` 实测 |
| GHA run `37921161855`（11:01Z CI Build，ID `11613088325`） | `33,538,902` | `008a78616d0e6e3078e0a9d9e872231a52fa3d3cdb98f8cdc0eb79ea4d92439b` | **不匹配**（差 10,805 bytes） | `run-37921161855.log:14606` |
| GHA run `37927355727`（12:01Z Daily Build，ID `11614788667`） | `33,549,707` | `ae54555964ddd7c7b92010cec8a1892d0b01245991f876d3f63dfcb59b55f6a9` | **精确匹配（字节大小 + SHA-256）** | `run-37927355727.log:11835,12404` |

3. **时间戳次级交叉佐证**：本地已解压 `mpv.exe` 的保留修改时间为 `2026-10-09 20:12:55.3828539 +0800`（换算为 UTC 即 `2026-10-09T12:12:55.3828539Z`）。对照 `run-37927355727.log` 中 `Build MPV (64, false)` 任务：`[64/69] Stripping mpv binaries` 开始于 `12:12:55.3084763Z`（`:11480`），`[66/69] Copying mpv binaries and manual` 完成于 `12:12:55.7366446Z`（`:11482`）——本地 `mpv.exe` 的修改时间精确落在该 strip 步骤之后 **74 毫秒**、copy 步骤之前 **354 毫秒**（远异于 CI Build `37921161855` 的 strip 时间 `11:31:22.533Z`，`run-37921161855.log:10121`）。这与 `.7z` 哈希定版共同将本地下载归属到 **Daily Build `37927355727`**（仍受 `identity ≠ provenance` 约束：本地目录未在宿主重新解包校验内部 CRC32 链路，且无运行期自报）。

### 2.2 Tier 2：上游 `mpv-player/mpv` 核验与时间线证明

以下数据全部经只读 GitHub REST API（`GH_TOKEN="$GITHUB_PERSONAL_ACCESS_TOKEN" gh api ...`，经本机代理 `127.0.0.1:7897`）于 2026-12-02 实时查验：

#### 2.2.1 `fd9265a905` 与 `v0.41.0` / `v0.42.0` 的 `describe` 及先后关系

| 锚点 | Commit SHA | Committer Date (UTC) | 说明与 Compare 结果 |
|---|---|---|---|
| `v0.41.0` | `41f6a645068483470267271e1d09966ca3b9f413` | `2025-12-21T19:08:20Z` | 官方 `Release 0.41.0` tag |
| `fd9265a905`（预编译 `mpv.exe` 内嵌目标） | `fd9265a9058d32d2cfdb16a02114669a6a62209e` | `2026-10-09T11:01:09Z`（author date `2026-08-01T03:23:36Z`） | 标题：`context_angle: remove the D3D9 renderer`；父提交 `c00664281361359ebaed6505957d9786a63b931d`；`compare/v0.41.0...fd9265a905` 返回 **`status="ahead", ahead_by=1113, behind_by=0, total_commits=1113`**，与内嵌串 `v0.41.0-1113-gfd9265a90` 的 `git describe` 计数 **1113 精确吻合** |
| `v0.42.0`（`mpv_kit` Phase 23 重基基座） | `b0841e8c4d156b8403dc1876c4cbd9011eb583f3` | `2026-11-04T23:33:41Z` | 官方 `Release 0.42.0` tag；`compare/fd9265a905...v0.42.0` 返回 **`status="ahead", ahead_by=339, behind_by=0, total_commits=339, files_len=253`**（`253 < 300`，确认未被 GitHub `/compare` 300 文件上限静默截断） |
| PR `#18842`（`w32_common: resizing fixes again...`） | merge commit `fe3db0f3cdeedb199dc76cf70d90584d203cd9a9` | `merged_at: 2026-11-19T13:43:41Z`（`created_at: 2026-11-17T09:29:26Z`，作者 `kasper93`，`base: master`） | 严格晚于 `fd9265a905`（晚 41 天）与 `v0.42.0`（晚 15 天），**两个基线均不包含 PR #18842** |

**时间线关键证伪结论：**
- 预编译 `mpv.exe` 的核心版本（`v0.41.0-1113-gfd9265a90`，2026-10-09）比 `mpv_kit` 当前 vendored 官方 `v0.42.0`（2026-11-04）**旧 339 个提交**，因此「`mpv.exe` 靠更新的 mpv 内核实现丝滑切换」在事实上不成立。
- Windows 窗口缩放修复 PR `#18842`（2026-11-19 合并）晚于 `fd9265a905` 与 `v0.42.0` 两个基线，因此 `mpv_kit` 在 `v0.42.0` 上相对该 `mpv.exe` 而言**「不是落后于上游」**。

#### 2.2.2 `fd9265a905..v0.42.0` 间 `video/out/` 无截断变更盘点

除确认 `compare/fd9265a905...v0.42.0` 的 `files_len = 253 < 300`（其中 `video/out/` 下共 40 个文件）外，另行独立查询 `repos/mpv-player/mpv/commits?path=video/out&sha=v0.42.0&since=2026-10-09T00:00:00Z&per_page=100`（返回 71 条提交，其中严格晚于 `fd9265a905` committer 时间 `2026-10-09T11:01:09Z` 的为 68 条），重点追踪与 Windows 窗口呈现/缩放相关的核心文件：

| `video/out/` 关键文件 | `fd9265a905..v0.42.0` 行数差 | 期间提交列表（SHA · 日期 · 标题） | 与常规窗口分辨率切换的相关性 |
|---|---|---|---|
| `video/out/w32_common.c` | `+10 / -1` | `5757d69708`（2026-10-15）`d3d11/context: resize buffers when DXGI leaves exclusive fullscreen`；`b2417e1626`（2026-11-04）`w32_common: silence mouse moves of a still pointer` | 仅涉及 DXGI 独占全屏退出与静止指针鼠标消息过滤，不改常规窗口化分辨率切换主路径 |
| `video/out/vo.c` | `+3 / -0` | `97207feaa3`（2026-11-02）`vo: treat display rates below 1 Hz as unknown` | 仅刷新率边界保护，无关 `vo_reconfig` 帧切换机制 |
| `video/out/vo_gpu_next.c` | `+57 / -30` | `b6cab8fa0c`（10-15）仅 OSD 变化时重传纹理；`1f7ad6d312`（10-16）baked-in 选项变化重映射帧；`dde0671072`（10-16）SDR 黑电平推断；`ad5877edab`（10-27）libplacebo 最低版本升至 v7.387.0；`5371355c09` & `e88ce6c5b0`（10-28）`tone_constants` / `mastering_clip` / `film_strength` | 主要是色彩映射、OSD 重传与 libplacebo API 适配，无引入分辨率切换卡顿的改动 |
| `video/out/vo_gpu.c` | `0 / 0`（**零提交**） | 无 | 两基线字节级一致 |
| `video/out/d3d11/context.c`（及新增 `libmpv_d3d11.c`） | `+40 / -2`（新增 `+101`） | `b1b03bd347`（10-15）live object report 迁移；`4255130de4`（10-15）`libmpv: add D3D11 render API backend`；`2ddd0f027c` & `5757d69708`（10-15）D3D11 独占全屏菜单与退出缓冲调整 | 增强而非回退；新增上游 `libmpv_d3d11` |
| `video/out/vulkan/context.c` | `+133 / -81` | `598cb2e117` / `917ac00964` / `a8ed387b49` / `c1a7e4b42c` / `d94d095814`（10-11）、`6a262d11f6`（10-18）、`ad5877edab`（10-27） | Vulkan 1.4.309 头文件、lavu 同步、`VK_KHR_maintenance11`、移除 shader object、libplacebo 升版 |

其余 `video/out/` 变更集中于终端 VO（`terminal_swapchain.c` / `vo_sixel.c` / `vo_kitty.c` / `vo_tct.c`）、Linux DRM/Wayland（`drm_atomic.c` / `drm_common.c` / `vo_dmabuf_wayland.c` / `wayland_common.c` / `context_drm_egl.c`）、macOS Metal（`metal_layer.swift` / `view.swift`）及 `vo_gpu` 色彩传递函数与 ANGLE D3D11 泄漏/调试层修复。

#### 2.2.3 上游议题编号核实与历史误引用纠偏

| 议题 / PR | 实测标题 | 状态与日期 | 核实结论 |
|---|---|---|---|
| `mpv-player/mpv#18842` | `w32_common: resizing fixes again...` | merged `2026-11-19T13:43:41Z` | 真实 Windows 缩放修复 PR，但晚于 `fd9265a905` 与 `v0.42.0` 两个基线 |
| `mpv-player/mpv#15099` | `Memory leak starves playback` | open（`os:linux`，created `2024-10-15`） | **纠偏**：属内存泄漏议题，**并非** Windows 分辨率切换/resize 议题（前期误引用已在此正式澄清） |
| `mpv-player/mpv#7204` | `Rethink window resizing semantics` | closed `2025-01-26`（`meta:rfc`, `priority:ghost`） | 上游关于窗口缩放语义的规范性讨论议题 |
| `mpv-player/mpv#12685` | `How to control video scale and window position in relation to video crop` | closed `2024-08-20`（`meta:question`） | 上游关于视频缩放、裁剪与窗口定位交互的规范性议题 |

### 2.3 Tier 3：双仓构建配方 Pin 核查（无私有 mpv 平滑补丁证实）

通过只读 GitHub API 检查双仓目标提交与文件树（仅汇总路径、补丁意图与构建选项名称，不复制 GPL 脚本源码）：

1. **`zhongfly/mpv-winbuild @ 139f1eed320e51e22e66dc92144649fa5b3a7ff4`**（`2026-10-09T11:13:21Z`，提交标题：`patch/angle-headers: revert workaround`；递归树共 24 项，`truncated: false`）：
   - `patch/` 目录下仅含 **2 个**应用于 `mpv-winbuild-cmake` 的构建系统补丁，**无任何作用于 `mpv` 源码（`video/out/`、`w32_common.c` 等）的补丁**：
     - `patch/0001-Revert-angle-headers-reset-to-working-commit.patch`：仅修改 `packages/angle-headers.cmake`，移除旧的 `GIT_RESET` 锁定；其提交说明直接引用上游提交 `mpv-player/mpv/commit/fd9265a9058d32d2cfdb16a02114669a6a62209e`（移除 ANGLE D3D9 渲染器后不再需要旧版本头文件 workaround）。
     - `patch/0002-spirv-cross-shaderc-skip-unused-stuff.patch`：仅修改 `packages/shaderc.cmake` 与 `packages/spirv-cross.cmake`，关闭编译期无需的可执行工具、测试、RTTI/异常、HLSL/MSL/CPP/reflect 组件以加速编译并缩减体积。
   - `patch_pr/0000-mpv-add-patch.patch`（2023-08-03）为人工测试 PR 时才会启用的模板补丁（向 `packages/mpv.cmake` 注入 `git am mpv-*.patch`）；正常 CI / Daily 工作流仅遍历 `../patch/*.patch`，**不应用 `patch_pr/`**。
   - 根目录其余三个可选补丁（`build-shared-ffmpeg.patch`、`compile-lgpl-libmpv.patch`、`use-librempeg.patch`）均仅在对应构建开关启用时使用；`Build MPV (64, false)`（非 LGPL 完整播放器构建）不应用其中任何一个。
2. **`shinchiro/mpv-winbuild-cmake @ b2856ee6deed6957380b32465f359e67f67fafd8`**（`2026-10-06T14:55:37Z`，提交标题：`libaribcaption: drop openssl workaround`；`truncated: false`）：
   - `packages/` 下**不存在任何 `mpv-*.patch`**（仅有针对 `fontconfig` 的定制补丁 `fontconfig-0001-Custom-changes-for-mpv-builds.patch` 及 `dirent.h` 补丁）。
   - `packages/mpv.cmake` 直接从 `https://github.com/mpv-player/mpv.git` 检出上游源码，以 `meson setup` 配置，核心编译选项摘要：
     - 链接与优化：`--default-library=shared`、`--prefer-static`、`-Ddebug=true`、`-Db_ndebug=true`、`-Doptimization=3`、`-Db_lto=true`（并在 clang 路径传 `-DCLANG_PACKAGES_LTO=ON`），构建完成后执行 `strip-binary`（分离调试符号包 `mpv-debug-*`）与 `copy-binary`。
     - 关键功能/图形选项与依赖：`libmpv=true`、`vulkan=enabled`、`spirv-cross=enabled`、依赖 `libplacebo` / `shaderc` / `vulkan` / `angle-headers` / `ffmpeg`（Windows/MinGW 目标下 `d3d11` 由 meson 自动启用）、`libarchive=enabled`、`libbluray=enabled`、`dvdnav=enabled`、`rubberband=enabled`、`lcms2=enabled`、`uchardet=enabled`、`openal=enabled`、`lua=enabled`（luajit）、`javascript=enabled`（mujs）、`sdl2-gamepad=enabled`、`vapoursynth=enabled`、`subrandr=enabled`、`sixel=enabled`、`libcurl=enabled`、`pdf-build=enabled`。
   - **构建工具链重要事实修正**：查阅 `run-37927355727.log` 证实，`zhongfly/mpv-winbuild` 的 2026-10-09 构建并非使用 GCC，而是运行于 Arch Linux 容器（`ghcr.io/archlinux/archlinux:base-devel`）中的 **LLVM/Clang 23.1.1 + `lld` + `libc++`（`x86_64-w64-mingw32` 交叉工具链，`-DCOMPILER_TOOLCHAIN=clang -DCLANG_PACKAGES_LTO=ON`，`meson 1.12.1-2`）**。此前研究笔记（`PITFALLS.md` / `STACK.md`）中对「MinGW GCC 构建」的泛称应以本实测工具链（LLVM-MinGW Clang）为准（不可字节复现的 RE-1 结论在 Clang Thin/Full LTO 下同样成立）。

### 2.4 Tier 4：GHA 运行日志交叉验证、Purged Release 负向证据与 Sigstore `attestation` 查验

#### 2.4.1 三次同日 GHA 运行交叉对照表（全部引用只读档案 `.planning/research/resz-evidence/`）

| GHA Run ID | 触发时间与标题（`.json`） | `zhongfly/mpv-winbuild` HEAD | `shinchiro/mpv-winbuild-cmake` HEAD | 检出 `mpv` 完整 SHA | `mpv` 补丁步骤日志实证 | `mpv-x86_64-20261009-*.7z` 产物 Digest & 大小 | 与本地文件关系 |
|---|---|---|---|---|---|---|---|
| `37921161855`（日志锚点 `b9671c960391228d`） | `2026-10-09T11:01:15Z` · `CI Build: mpv update (clang)` | **`f5eae1888170`**（`:739,757,14567,14585`）\* | `b2856ee6deed`（`:876`） | `fd9265a9058d32d2cfdb16a02114669a6a62209e`（`:877`） | `[176/184] No patch step for 'mpv'`（`:10118`）；仅应用 `0002-spirv-cross-shaderc`（`:9667`） | `008a78616d0e6e3078e0a9d9e872231a52fa3d3cdb98f8cdc0eb79ea4d92439b` · `33,538,902` bytes（ID `11613088325`，`:14606`）；首次创建 tag `2026-10-09-fd9265a905`（`:14748`） | **不匹配本地 `.7z`**（较早版 CI 产物） |
| `37927355727`（日志锚点 `71f8bdd3251c8b35`） | `2026-10-09T12:01:24Z` · `Daily Build (clang)` | **`139f1eed320e`**（`:740,758,10704,12374`） | `b2856ee6deed`（`:877`） | `fd9265a9058d32d2cfdb16a02114669a6a62209e`（`:878`） | `[61/69] No patch step for 'mpv'`（`:11477`）；应用 `0001-Revert-angle-headers` + `0002-spirv-cross-shaderc`（`:11196-11197`） | `ae54555964ddd7c7b92010cec8a1892d0b01245991f876d3f63dfcb59b55f6a9` · `33,549,707` bytes（ID `11614788667`，`:11835,12404`）；以 `replacesArtifacts: true` 覆盖 release `2026-10-09-fd9265a905`（`:12537,12656,12686`，全 18 项资产 digest 见 `:12388-12405`） | **与本地 `.7z` 精确匹配**，且 `mpv.exe` strip 时间（`12:12:55.308Z`，`:11480`）与本地 `mpv.exe` mtime 吻合 |
| `37941083740`（日志锚点 `f83a205102acc779`） | `2026-10-09T14:01:20Z` · `CI Build: mpv update (clang)` | `139f1eed320e`（`:740,758`） | `b2856ee6deed`（`:877`） | `06ee185d3facb9c95bfacc3e79cbcd642bcedf43`（`:878`，`:1435` 显示 `fd9265a9..06ee185d master -> origin/master`） | 构建目标已前进至 `06ee185d3f` | 产出 `*-20261009-git-06ee185d3f.7z`（非 `fd9265a905`） | **溯源纠偏记录**：早期计划曾误将此 run 对应到 `fd9265a905`，日志证实它属于同日后一次提交 |

> \* **细化纠偏说明**：`.planning/research/resz-evidence/README.md` 曾笼统将三次运行均记作共享 `zhongfly/mpv-winbuild @ 139f1eed320e`。本次交叉核验 `run-37921161855.log:739,14567`、`recipe-commits-2026-10-09.json`（锚点 `e447f1efc0d2e817`）及下述 `attestation` 载荷后发现：`139f1eed320e` 提交于 `2026-10-09T11:13:21Z`，比 `37921161855` 启动晚 12 分钟，因此 `37921161855` 实际运行在其父提交 `f5eae188817041f0b2acb1ecd6fb5f095a0f4def`（`2026-10-06T15:10:45Z`）之上；而与本地 `.7z` 匹配的 Daily Build `37927355727` 才运行在 `139f1eed320e` 之上。这也正好解释了为何两个同日同 `mpv` SHA 的 `.7z` 存在 10,805 字节差异（叠加 LTO 非确定性与 `angle-headers` 补丁切换）。

#### 2.4.2 Purged Release 负向证据

`.planning/research/resz-evidence/release-2026-10-09-fd9265a905.purged.txt`（锚点 `85837161b9ea7ab2`，2026-11-29 捕获）记录了 `gh release view 2026-10-09-fd9265a905 -R zhongfly/mpv-winbuild` 返回退出码 `1`（`release not found`）。受 `zhongfly/mpv-winbuild` 约 30 天滚动清理策略影响，原 release 页面与 `sha256.txt` 已在 GitHub 与 SourceForge 镜像上永久移除，**在线 `sha256.txt` 直比永久不可能**。

#### 2.4.3 存续的 GitHub Artifact `attestation`（Sigstore SLSA v1）实测查验

尽管 release 本体已被清空，但两次发布运行均执行了 `actions/attest@v4`（`run-37921161855.log:14909`、`run-37927355727.log:12695-12753`，签名证书来自 Public Good Sigstore 并上链至 Rekor 透明日志）。2026-12-02 对 GitHub Attestations API 执行只读查询与本地离线件验证，结果**两项证明均完整存续**：

| 查询目标 SHA-256 | `gh api repos/zhongfly/mpv-winbuild/attestations/sha256:<digest>` | SLSA v1 关键载荷字段 | 本地 `gh attestation verify` 实测 |
|---|---|---|---|
| `008a78616d0e6e3078e0a9d9e872231a52fa3d3cdb98f8cdc0eb79ea4d92439b`（CI Build `.7z`） | `HTTP 200 OK` · `count=1` · `application/vnd.dev.sigstore.bundle.v0.3+json`（`https://slsa.dev/provenance/v1`） | `subject`: 18 项资产（含 `mpv-x86_64-20261009-git-fd9265a905.7z`）；`workflow`: `.github/workflows/mpv.yml@refs/heads/main`；`resolvedDependencies[0].gitCommit`: `f5eae188817041f0b2acb1ecd6fb5f095a0f4def`；`invocationId`: `.../actions/runs/37921161855/attempts/1` | 非本地 `.7z` 文件（未验证） |
| `ae54555964ddd7c7b92010cec8a1892d0b01245991f876d3f63dfcb59b55f6a9`（Daily Build `.7z`，**本地命中**） | `HTTP 200 OK` · `count=1` · `application/vnd.dev.sigstore.bundle.v0.3+json`（`https://slsa.dev/provenance/v1`） | `subject`: 18 项资产（含 `mpv-x86_64-20261009-git-fd9265a905.7z`）；`workflow`: `.github/workflows/mpv.yml@refs/heads/main`；`resolvedDependencies[0].gitCommit`: `139f1eed320e51e22e66dc92144649fa5b3a7ff4`；`invocationId`: `.../actions/runs/37927355727/attempts/1` | **`gh attestation verify "...fd9265a905.7z" -R zhongfly/mpv-winbuild` 退出码 `0`（Sigstore 证书 + Rekor 签名加密验真通过）** |

**对证明强度的严谨界定（重申 `identity ≠ provenance` 与 `best-effort provenance`）：**
存续的 Sigstore SLSA v1 `attestation` 是本次调查的意外高价值收益——它以加密签名闭环了「本地 `.7z` 归档 ↔ GitHub Actions `zhongfly/mpv-winbuild` run `37927355727`（`@ 139f1eed320e`）」这一段分发链路，弥补了 release `sha256.txt` 被清空的缺口。然而：
1. 该 SLSA 证明仅覆盖 workflow 仓库入口提交 `139f1eed320e`，并未对构建时动态拉取/由前一次 CI 缓存恢复（`clang-build64-2026-10-09-37921161855-1`）的 `shinchiro/mpv-winbuild-cmake`、`mpv-player/mpv` 及约 80 个第三方依赖树提供加密锁定；
2. 解压后的 `mpv.exe` 与 `.7z` 的对应依赖本地保管链与时间戳一致性，而非宿主内重新解包运行；
3. LLVM/MinGW LTO 产物本身不可字节级复现。

因此，从「本地 `mpv.exe`」回溯至「上游 `mpv-player/mpv @ fd9265a905` 开源源码」的整体定性仍严格保持为 **`best-effort provenance`**，进入 §3 的静态 PE/字符串核查与 Ghidra 12.2 结构比对作最终收口。

---

## 3. 静态 PE/字符串核查与 Tier 6 Ghidra 12.2 结构比对

本节严格遵循 `PITFALLS.md` RE-3 的「最廉价工具优先（cheapest-first）」阶梯与 `27-CONTEXT.md` **D-03**（4 小时墙钟硬顶）：先以纯标准库 `python3 -I` 完成 PE 头、节表、导入表与 ASCII/UTF-16LE 字符串审计，再冻结书面命名问题清单（Q1–Q4），最后以仓库外独立临时目录 `D:/ghidra-work-resz/` 运行 **Ghidra 12.2** headless 纯 Java `GhidraScript` 结构统计。全程未在开发宿主执行 `mpv.exe` / `mpv.com`，未调用反编译器，**零反编译伪代码**进入报告或仓库。

### 3.1 廉价静态 PE 与字符串分析

解析脚本 `D:/ghidra-work-resz/pe_inspect.py`（参照 `tools/rea_abi_audit/pe_audit.py` 的纯标准库只读姿态，以 `python3 -I` 执行、将 `mpv.exe` 作为命令行参数只读传入）实测结果如下：

#### 3.1.1 PE 头、节表与 Stripped 状态

| 属性 (Property) | 实测值 | 结构解读 |
|---|---|---|
| 架构与格式 | `PE32+`（`0x020B`）· Machine `0x8664`（AMD64）· Subsystem `2`（Windows GUI）· Characteristics `0x0022`（`EXECUTABLE_IMAGE`） | 标准 64 位 Windows GUI 主程序（伴随 `mpv.com` 控制台包装器） |
| PE `TimeDateStamp` | `0x6AC8D92A`（`1791547690`）= **`2026-10-09T12:08:10+00:00`** | 精确落在 Daily Build `37927355727` `Build MPV (64, false)` 任务中 `[61/69] No patch step for 'mpv'`（`12:07:59Z`）与 `[63/69] Performing build step for 'mpv'`（`12:12:55Z`）之间；**不落在**早先 CI Build `37921161855` 窗口（`11:03Z`–`11:31Z`）内 |
| 节表（11 个 PE 节，原始总长 `121,822,720` bytes） | `.text` `97,357,312` B（`0x05CD8A00`, `CODE/EXEC/READ`）；`.rdata` `22,645,248` B（`0x01598A00`）；`.data` `251,392` B raw / `13,398,792` B virtual；`.pdata` `788,992` B；`.buildid` `512` B；`.eh_fram` `512` B；`.rodata`（×2）；`.tls`；`.rsrc` `274,432` B；`.reloc` `317,952` B | 典型的全静态链接巨型单文件（97.4 MB 代码段 + 22.6 MB 只读数据段），FFmpeg / libplacebo / shaderc / spirv-cross / libass / luajit / dav1d / x264 / x265 / SVT-AV1 等依赖均静态链入 |
| Debug Directory | **EMPTY**（无 CodeView PDB 目录项） | 已完整 strip（对应 `packages/mpv.cmake` `strip-binary` 步骤将调试符号剥离至独立 `mpv-debug-*` 包） |

#### 3.1.2 导入 DLL 清单（47 个系统 DLL，纯静态链接形态）

导入表共含 **47 个** DLL，**全部为 Windows 系统 DLL 与 UCRT API-Set**（`KERNEL32.dll`、`USER32.dll`、`GDI32.dll`、`OLE32.dll`、`ADVAPI32.dll`、`SHELL32.dll`、`ntdll.dll`、`bcrypt.dll`、`CRYPT32.dll`、`WS2_32.dll`、13 个 `api-ms-win-crt-*` 等），无任何第三方运行时 DLL 依赖，证实静态链接形态。其中直接与 Windows 呈现与窗口管理相关的导入 DLL 及具体导入符号（经只读 PE 导入表遍历与 Ghidra Pass A 交叉核对）如下：

- **`USER32.dll`（179 个导入符号）**：含 `CreateWindowExW`、`DestroyWindow`、`AdjustWindowRectEx`、`GetClientRect`、`SetWindowPos`、`MonitorFromWindow`、`EnumDisplayMonitors`、`PeekMessageW`、`DefWindowProcW` 等完整原生 Win32 `HWND` 窗口生命周期与消息循环 API。
- **`dwmapi.dll`（7 个导入符号）**：`DwmEnableBlurBehindWindow`、`DwmEnableMMCSS`、`DwmFlush`、`DwmGetCompositionTimingInfo`、`DwmGetWindowAttribute`、`DwmIsCompositionEnabled`、`DwmSetWindowAttribute`——与上游 `video/out/w32_common.c` 的 DWM 合成帧时序（`DwmFlush` / `DwmGetCompositionTimingInfo`）及窗口属性调用逐项一致。
- **`vulkan-1.dll`（10 个导入符号）**：`vkGetInstanceProcAddr`、`vkEnumeratePhysicalDevices`、`vkGetPhysicalDeviceProperties`/`2`、`vkGetPhysicalDeviceQueueFamilyProperties2`、`vkCreateDisplayPlaneSurfaceKHR` 等（swapchain 相关扩展按 Vulkan 规范经 `vkGetInstanceProcAddr` / `vkGetDeviceProcAddr` 动态解析）。
- **`OPENGL32.dll`（4 个导入符号）**：`wglCreateContext`、`wglDeleteContext`、`wglGetProcAddress`、`wglMakeCurrent`（配套 `GDI32.dll` 32 符号含 `SwapBuffers`）。
- **`SHCORE.dll`（1 个）**：`GetDpiForMonitor`；**`UxTheme.dll`（1 个）**：`SetWindowTheme`；**`d2d1.dll`（1 个）**：`D2D1CreateFactory`（配套 `DWrite.dll`）。
- **未出现在静态 IAT 中的 API**：`d3d11.dll`、`dxgi.dll`、`GetDpiForWindow`、`SetProcessDpiAwarenessContext` 均不在静态导入表内——这与上游 `mpv`（`video/out/d3d11/context.c`、`video/out/w32_common.c`）为兼容旧版 Windows 而采用 `LoadLibrary` / `GetProcAddress` 运行期动态加载的源码实现一致。

#### 3.1.3 已编译 VO/选项字符串、工具链签名与 Tier 4 日志一致性对照

| 审计维度 | `mpv.exe` 静态扫描实测结果 | 与上游 `fd9265a905` / Tier 3–4 日志一致性 |
|---|---|---|
| VO 后端与渲染栈字符串 | `vo_gpu_next`（1）、`vo_gpu`（4）、`gpu-next`（2）、`libplacebo`（81）、`shaderc`（28）、`spirv-cross`（3；含 `SPIRV-Cross: %lldns, D3DCompile: %lldns`）、`glslang`（9）、`d3d11`（76）、`dxgi`（10）、`vulkan`（59）、`ANGLE`（5）、`EGL`（55）、`swapchain`（59） | 与 `shinchiro/mpv-winbuild-cmake @ b2856ee6deed:packages/mpv.cmake` 开启的完整 `gpu-next` / `gpu` / `libplacebo` / `d3d11` / `vulkan` / `shaderc` / `spirv-cross` 配置完全吻合 |
| Win32 窗口与缩放选项字符串 | `autofit`（4）、`autofit-larger`（1）、`autofit-smaller`（1）、`window-scale`（16）、`hidpi-window-scale`（1）、`auto-window-resize`（1）、`window-dragging`（1）、`d3d11-flip`（1）、`geometry`（125）、`fullscreen`（46）、`gpu-api`（1）；另对 `.rdata` 做 64 位小端指针检索证实 `autofit-larger`（`0x145da58c8`）、`auto-window-resize`（`0x145da5978`）、`hidpi-window-scale`（`0x145da66e0`）、`window-dragging`（`0x145d97958`）、`d3d11-flip`（`0x145e81858`）各被 1 个 `.rdata` 结构体指针引用 | 与上游 `video/out/w32_common.c`、`options/options.c` 与 `video/out/d3d11/context.c` 的 `m_option[]` 选项表结构逐项匹配 |
| 构建路径与工具链签名 | 命中 **303 处**（295 条去重）GitHub Actions 容器构建路径，前缀全为 **`/__w/mpv-winbuild/mpv-winbuild/mpv-winbuild-cmake/build64/...`**（含 `build64/install/x86_64-w64-mingw32`、`build64/meson_cross.txt`、`build64/packages/mpv-prefix/src/mpv-build/mpv.pdb`、`install_rustup/.cargo/registry/...`、`src_packages/llvm/libcxxabi/src/...`）；另命中 `llvm-project.git 03b58ead1a5d7caae4ab76ec69d66cfa896da372`、`rustc-demangle-0.1.28`、`GCC*mingw*` 命中 **0** | 与 `run-37927355727.log:10175,11258,11507` 中 Arch Linux Docker 容器工作目录 `/__w/mpv-winbuild/mpv-winbuild`、目标目录 `build64`（对应普通 `x86_64` 而非 `64-v3`）、`-DCOMPILER_TOOLCHAIN=clang`（LLVM/Clang + `libc++` + `libcxxabi`）及 Rust `subrandr` 依赖路径逐项一致 |
| 版本与组件特征串 | `v0.41.0-1113-gfd9265a90`（唯一 1 处）；`luajit openal rubberband rubberband-3 sdl2-gamepad`（编译特性串片段）；`libass-version` | 与 `packages/mpv.cmake` 启用的特性清单一致 |
| 非上游补丁标记扫描 | `smooth-resize` / `smooth resize` / `smooth-switch` / `mpv-kit` / `mpv_kit` / `keep_front` / `kKeepRetiredFront` / `texture-ring` / `winbuild-patch` / `private-patch` 全部命中 **0** | 未发现任何私有平滑补丁标记（注：零命中为负向弱证据，需结合 Tier 3 配方零 mpv 补丁及 §3.2 结构比对综合研判） |

### 3.2 命名问题清单与 Ghidra 12.2 时间盒执行记录

#### 3.2.1 书面命名问题清单（启动 Ghidra 前冻结，per `PITFALLS.md` RE-3 & D-03）

在运行 Ghidra 之前，将廉价静态审计尚未覆盖的结构性问题冻结为 4 项命名问题（归档于仓库外 `D:/ghidra-work-resz/named-questions.txt`）：

- **Q1**：在剥离后的 121 MB 二进制中，`w32_common` / `vo_gpu_next` / `vo_gpu` / `swapchain` 相关字符串锚点的交叉引用（xref）与所属函数体量分布，是否与上游 `fd9265a905` 源码及 Tier 3 配方结构一致？有无提示非上游补丁分叉的异常引用簇或孤立路径？
- **Q2**：PE 导入表叠加 `.text` 调用点交叉引用，能否在结构层面确认原生 Win32 `HWND` + DWM/swapchain 呈现路径是该二进制的主呈现通路？
- **Q3**：Ghidra 解析出的内存节区、导入符号统计及字符串交叉引用集群，是否与 Tier 4 日志 `zhongfly/mpv-winbuild @ 139f1eed320e` + `shinchiro/mpv-winbuild-cmake @ b2856ee6deed`（LLVM/Clang `build64` 静态构建）结构吻合？
- **Q4**：面对剥离调试符号的 121 MB LLVM/MinGW 静态二进制，在 **D-03** 的 4 小时时间盒内哪些问题可获结构性确认、哪些因超时或剥离局限保持未决并需作为「带命名问题的疑点清单」交付？

#### 3.2.2 Ghidra 12.2 Headless 两段式执行与时间盒遵守记录

- **宿主工具约束**：本机 `D:/ghidra_12.2_PUBLIC`（Ghidra 12.2 PUBLIC）仅含 PyGhidra 接口而无 Jython，且宿主 Python 3.12.8 未安装 `pyghidra` 包、无 12.2 PyGhidra 虚拟环境；本机已装 OpenJDK 25.0.4.1（Temurin-25.0.4.1+1）。因此全程采用纯 Java `GhidraScript`（`D:/ghidra-work-resz/InspectMpv.java` 与 `D:/ghidra-work-resz/TuneAnalyzers.java`，仅使用标准 Ghidra 内存/符号/引用统计 API，**严禁调用反编译器**）。
- **仓库外工作目录**：全部工程文件（`resz_mpv.gpr`、`resz_mpv.rep/`）、脚本与原始导出均位于仓库根目录之外的 `D:/ghidra-work-resz/`，**零文件进入 git 仓库**。
- **时间盒墙钟记录（总耗时 `2h 19m 41s`，严格低于 D-03 的 4 小时硬顶）**：

| 阶段 | UTC 起止时间 | 实际耗时 | 调用方式与结果 |
|---|---|---|---|
| Pass A（导入 + `-noanalysis` 初始索引） | `2026-12-02T11:42:44Z` → `11:53:06Z`（含 2 次纯 Java API 签名微调；末次干净执行 `83s`） | `10m 22s`（末次 `1m 23s`） | `_JAVA_OPTIONS=-Xmx16g D:/ghidra_12.2_PUBLIC/support/analyzeHeadless.bat D:/ghidra-work-resz resz_mpv -import ".../mpv.exe" -processor x86:LE:64:default -noanalysis -scriptPath D:/ghidra-work-resz -postScript InspectMpv.java D:/ghidra-work-resz/pass-a-index.txt` → 退出码 `0`；产出 12 内存块、1,046 外部导入符号、65,736 `.pdata` 函数边界与全部锚点地址 |
| Pass B（Attempt 1：默认全分析器，`-analysisTimeoutPerFile 10800`） | `2026-12-02T12:01:57Z` → `~13:02Z` | `~60m` | 默认分析器在 97 MB 静态编解码器（FFmpeg/x265 等）上大量停滞于 `Decompiler Switch Analysis` 与 `Embedded Media`，运行约 60 分钟触达后台任务单次执行上限被中止（日志留存于 `D:/ghidra-work-resz/pass-b-attempt1-killed-at-1h.log`），验证了 `PITFALLS.md` RE-3 对 121 MB 剥离静态二进制的耗时预警 |
| Pass B（Attempt 2：`-preScript TuneAnalyzers.java` + `-analysisTimeoutPerFile 2700`） | `2026-12-02T13:15:11Z` → `14:02:25Z` | `47m 14s`（分析本体 `2714s`） | `_JAVA_OPTIONS=-Xmx16g D:/ghidra_12.2_PUBLIC/support/analyzeHeadless.bat D:/ghidra-work-resz resz_mpv -process mpv.exe -scriptPath D:/ghidra-work-resz -preScript TuneAnalyzers.java -analysisTimeoutPerFile 2700 -postScript InspectMpv.java D:/ghidra-work-resz/pass-b-struct.txt` → 禁用与本项目无关的 `Decompiler Switch Analysis`、`Embedded Media`、`Function ID`、`DWARF`、`PDB Universal`，保留 `Disassemble Entry Points`（`608.3s`）、`x86 Constant Reference Analyzer`（`706.6s`）、`Scalar Operand References`（`562.5s`）、`Subroutine References`（`155.2s`）、`Reference`（`147.9s`）、`Data Reference`（`122.7s`）等核心交叉引用分析器；在 `2700s` 有界上限处优雅停止分析并完整执行 `InspectMpv.java`、保存工程，退出码 `0`，产出 `D:/ghidra-work-resz/pass-b-struct.txt`（共识别 **73,439** 个函数、**431,726** 项已定义数据、**60,210** 条字符串数据） |
| **Tier 6 墙钟总计** | `11:42:44Z` → `14:02:25Z` | **`2h 19m 41s`** | **严格满足 D-03 ≤ 4 小时硬顶**；因 Pass B 触达 2700s 有界分析超时，下文按 D-03 同时交付已确认结构数据与「带命名问题的疑点清单」 |

#### 3.2.3 Q1–Q4 结构性发现与 D-03 有界超时疑点清单

**已由 Ghidra 12.2 Pass A + Pass B 产出的量化结构数据（摘自 `pass-b-struct.txt`，仅结构地址与函数字节体量统计，零反编译内容）：**

1. **Win32 原生呈现路径 IAT 调用点交叉引用（实测 `.text` `CALL` 引用计数）**：
   - 窗口生命周期与消息泵：`CreateWindowExW`（`10` 处调用）、`DestroyWindow`（`19`）、`AdjustWindowRectEx`（`2`）、`GetClientRect`（`15`）、`SetWindowPos`（`11`）、`MonitorFromWindow`（`5`）、`EnumDisplayMonitors`（`4`）、`PeekMessageW`（`6`）、`DefWindowProcW`（`9`）。
   - 合成与图形呈现：`DwmFlush`（`3`）、`DwmIsCompositionEnabled`（`1`）、`SwapBuffers`（`2`）、`wglCreateContext`（`4`）。
   - 动态解析项（IAT 为 0，符合上游动态加载设计）：`MoveWindow`、`GetDpiForWindow`、`SetProcessDpiAwarenessContext`、`vkCreateSwapchainKHR`、`CreateDXGIFactory1`、`D3D11CreateDevice`。
2. **VO、渲染栈与版本锚点交叉引用统计**：
   - `v0.41.0-1113-gfd9265a90`（位于 `0x145d862f4`，所属 C 字符串起始于 `0x145d862f0`）：**5** 处交叉引用，分布于 **4** 个函数（入口 `0x140f9ac80` [1,465 B]、`0x141012b70` [116 B]、`0x141048380` [1,779 B ×2]、`0x1410474d0` [589 B]），与 `libplacebo` 锚点 `0x145dd6cfd` 共享同一批版本报告函数集群（`0x141012b70` / `0x141048380` / `0x1410474d0`），符合上游 `mpv` 版本与库信息输出路径。
   - `gpu-next`：**2** 处位置、**2** 处交叉引用（入口 `0x1410b9490` [233 B] 与 `0x1410cf090` [904 B]）。
   - `vo_gpu`：**4** 处位置、**2** 处直接代码引用（入口 `0x1410acf30` [3,224 B]）。
   - `swapchain`：**59** 处位置、**132** 处总交叉引用、**27** 个独立引用点，高度集中于地址区间 `0x141134cd0`–`0x14114bbe0`（其中 `0x14114bbe0` [4,350 B] 汇聚多个 swapchain 诊断与配置字符串），符合上游 `d3d11/context.c`、`vulkan/context.c` 与 `libplacebo` swapchain 模块集中排布特征。
   - `libplacebo`：抽样前 **64** 处位置共 **720** 处总交叉引用、**138** 个独立引用点；`shaderc`：**28** 处位置、**28** 处总交叉引用、**15** 个独立引用点。
   - 选项名锚点（`autofit-larger`、`window-scale`、`hidpi-window-scale`、`auto-window-resize`、`window-dragging`、`d3d11-flip`）：在 Pass B 2700s 有界分析下 Ghidra 直接代码引用计数为 `0`——经 §3.1.3 的 64 位小端指针扫描证实，这些字符串均位于 `.rdata` 中的静态 `const struct m_option[]` 描述符指针表内（各有精确 1 个 `.rdata` 指针项），而非 `.text` 指令直接 `LEA [RIP+disp]` 引用的字符串；Pass B 在 2700s 截断前尚未对整个 22.6 MB `.rdata` 完成全量指针表结构体类型化，因而未把 `.rdata → .rdata` 指针自动展开为 Ghidra 引用。

**逐题状态与 D-03 命名问题疑点清单：**

| 问题编号 | 状态 | 已确认事实 | 未决疑点 / 剥离二进制局限性（D-03 疑点清单） |
|---|---|---|---|
| **Q1**（是否存在非上游平滑/resize 补丁分叉？） | **部分确认 / 无反证**（Tier 3 + §3.1 + Pass B 均未见分叉迹象） | Tier 3 双仓零 mpv 源码补丁、Tier 4 日志明确打印 `[61/69] No patch step for 'mpv'`、静态扫描零私有补丁标记、Ghidra Pass B 检出 `gpu-next`/`vo_gpu`/`swapchain`/`libplacebo` 锚点引用集群形态正常、`.rdata` 选项指针表 1:1 对应上游选项 | **未决项**：因 121 MB 二进制完全剥离且无配套 `mpv-debug-*` PDB，且 Pass B 在 2700s 有界超时处结束，未能对 `w32_common` / `vo_reconfig` 内部控制流做逐函数级源码等价证明；若未来确需排疑，应基于 `RESZ-F1` 阶梯实测（自编译同提交 `fd9265a905` 对照）而非继续投入无符号反汇编 |
| **Q2**（原生 Win32 `HWND`/swapchain 是否为其主呈现通路？） | **结构确认** | PE 导入表含 `USER32`（179）、`dwmapi`（7，含 `DwmFlush` / `DwmGetCompositionTimingInfo`）、`vulkan-1`（10）、`OPENGL32`（4）；Pass B 证实 `CreateWindowExW`（10）、`SetWindowPos`（11）、`GetClientRect`（15）、`MonitorFromWindow`（5）、`DwmFlush`（3）及 `swapchain`（132 xrefs）均在 `.text` 活跃调用；无 `flutter_windows.dll` / 外部纹理桥接痕迹 | **未决项**：`d3d11.dll` / `dxgi.dll` 走运行期 `LoadLibrary`/`GetProcAddress` 动态加载，静态 IAT 无法直接统计 `IDXGISwapChain::ResizeBuffers` / `Present` 的精确调用点数；需留待 `RESZ-F1` 运行期 `--msg-level=vo=v`（仅隔离环境）与阶梯实测确认实际默认选中的 `gpu-api`（D3D11 vs Vulkan） |
| **Q3**（工具链与依赖签名是否与 Tier 4 日志结构吻合？） | **高度确认** | 静态字符串嵌入 303 处 `/__w/mpv-winbuild/mpv-winbuild/mpv-winbuild-cmake/build64/...` CI 路径、LLVM `libcxxabi` 与 `llvm-project 03b58ead...` 签名、Rust `subrandr` crate 路径；PE `TimeDateStamp`（`12:08:10Z`）与文件 mtime（`12:12:55.382Z`）双双精确落入 run `37927355727` `Build MPV (64, false)` 时间窗口；Ghidra Pass A/B 检出 `rust-common` 数据特征与 1,046 外部导入符号 | **局限性**：路径与时间戳字符串属二进制内部数据（**`identity ≠ provenance`**），仅作为与 Tier 4 日志与 Sigstore `attestation` 相互印证的结构指纹，不能替代可复现构建证明 |
| **Q4**（4h 时间盒边界与剥离静态二进制局限总结） | **已收口（遵守 D-03）** | 实测两段式总墙钟 `2h 19m 41s`（Pass A 10m22s + Pass B v1 60m + Pass B v2 47m14s + 间隙整理）；通过禁用反编译器型分析器在 45 分钟内完成核心 `.text` 交叉引用与 IAT 调用点回收，避免陷入数天无效反编译噪声 | **核心局限**：(1) 121 MB LTO 静态剥离二进制将 80+ 第三方库混编在单一 97.4 MB `.text` 段内（73,439 个匿名函数），无符号表/PDB；(2) `m_option[]` 等 `.rdata` 指针表在有界超时内未全部自动类型化；(3) 静态分析只能证明「编译进了哪些能力与结构一致」，不能回答运行期帧时间差来源——后者必须交由 `RESZ-F1` 单变量 A/B 阶梯实测（设计见 `27-RESZ-F1-LADDER-DESIGN.md`） |

### 3.3 「对应开源仓库」综合溯源结论

综合 Tier 1–4 实时核验与 §3.1–§3.2 静态 PE/字符串/Ghidra 12.2 结构比对，对本地预编译 `mpv.exe`（SHA-256 `b9eef8b7bdf6c685c4ef0673388a01005eaa7b697677d439dd89d1589d8999e8`，121,823,744 bytes）的「对应开源仓库」综合归属判定如下：

| 归属层 | 对应开源仓库与精确提交 | 支持证据摘要 | 证据强度与限定 |
|---|---|---|---|
| **发布工作流与封装仓库** | **`zhongfly/mpv-winbuild`** @ `139f1eed320e51e22e66dc92144649fa5b3a7ff4`（2026-10-09T11:13:21Z），具体对应 GitHub Actions **Daily Build `37927355727`**（`12:01:24Z` 触发） | (1) 本地伴随 `.7z` 字节大小（`33,549,707`）与 SHA-256（`ae545559…f6a9`）与 `run-37927355727.log:11835,12404` 精确匹配；(2) 存续的 GitHub Sigstore SLSA v1 `attestation` 对本地 `.7z` 执行 `gh attestation verify` 返回退出码 `0`，加密指向 `runs/37927355727` 与 `139f1eed320e`；(3) `mpv.exe` 内嵌 303 处 `/__w/mpv-winbuild/.../build64/` 路径，PE `TimeDateStamp`（`12:08:10Z`）与 mtime（`12:12:55.382Z`）均落在该次构建窗口内 | **强（.7z → CI Run 有 Sigstore 加密证明；.7z → 已解压 `mpv.exe` 为保管链与时间戳一致性，未在宿主解包验证）** |
| **实际交叉构建配方仓库** | **`shinchiro/mpv-winbuild-cmake`** @ `b2856ee6deed6957380b32465f359e67f67fafd8`（2026-10-06T14:55:37Z） | `run-37927355727.log:877` 记录检出该提交；`packages/mpv.cmake` 选项清单与 `mpv.exe` 内嵌特性串、LLVM/Clang `build64` 路径及 strip 形态一致；全仓零 `mpv-*.patch` | **中高（日志记录 + 静态特征吻合；未锁定于 SLSA `resolvedDependencies`）** |
| **上游播放器核心源码仓库** | **`mpv-player/mpv`** @ `fd9265a9058d32d2cfdb16a02114669a6a62209e`（`v0.41.0-1113-gfd9265a90`，2026-10-09T11:01:09Z，`context_angle: remove the D3D9 renderer`） | (1) `mpv.exe` 唯一内嵌版本串 `v0.41.0-1113-gfd9265a90`（Ghidra 检出 5 处版本打印函数引用）；(2) 上游 `compare/v0.41.0...fd9265a905` 实测 `ahead_by=1113` 精确吻合；(3) `run-37927355727.log:878,11477` 记录完整 SHA 且 `[61/69] No patch step for 'mpv'`；(4) 双仓零 mpv 源码补丁、静态扫描零私有补丁标记 | **中高（多源交叉印证，属 `best-effort provenance`）** |

**最终溯源结论与硬边界声明：**

1. **最优开源对应关系**：在现有公开与本地证据集合下，目标预编译 `mpv.exe` 的对应开源链路为 **`zhongfly/mpv-winbuild @ 139f1eed320e`（GHA Daily Build `37927355727`，LLVM/Clang 23.1.1）+ `shinchiro/mpv-winbuild-cmake @ b2856ee6deed` + 无修改上游 `mpv-player/mpv @ fd9265a9058d32d2cfdb16a02114669a6a62209e`**。
2. **两项常见误判正式排除**：
   - **不存在「winbuild 私有平滑补丁」**：双仓配方树与 `run-37927355727.log:11477`（`No patch step for 'mpv'`）共同证实该构建未对 `mpv` 的 `video/out/` 或 `w32_common.c` 施加任何自定义补丁。
   - **不存在「`mpv_kit` 的 `v0.42.0` 落后于上游」**：`fd9265a905` 比官方 `v0.42.0` **旧 339 个提交**，且 Windows 窗口缩放修复 PR `#18842`（2026-11-19 合并）严格晚于两者。
3. **强制不确定性边界（`best-effort provenance` & `identity ≠ provenance`）**：上述归属结论严格定性为 **`best-effort provenance`**，**不构成**可复现构建（reproducible build）证明，亦**不构成**从上游 `mpv-player/mpv` 源码树到 `mpv.exe` 字节流的端到端加密签名证明（`identity ≠ provenance`）：原 GitHub Release `2026-10-09-fd9265a905` 及其 `sha256.txt` 已永久清空，SLSA v1 证明仅覆盖外层 `.7z` 与入口 workflow 提交 `139f1eed320e` 而不覆盖构建期内动态拉取及缓存恢复的第三方源码树，且 LLVM/MinGW LTO 编译产物不可字节复现。
4. **向后续计划（27-02 / 27-03 / RESZ-F1）的接口**：本节已完成 RESZ-02 溯源验证链。下文 §4–§8 整理独立 `mpv.exe` 与 `mpv_kit` 的架构路径对比、严格标注「假说」的成因目录、折入待办病例及面向 `RESZ-F1` 的候选修复方向，最终裁决留待未来 `RESZ-F1` 工程计划按 `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` 执行单变量 A/B 帧时间阶梯实测。

---

## 4. 架构路径对比：独立 `mpv.exe` 原生窗口 vs `mpv_kit` Flutter 外部纹理

本节基于 §3 静态 PE/Ghidra 确认的原生 Win32 呈现通路与本仓库 **8 个受保护参考源码文件**（只读核验、零修改，遵守 **LCYC-01** 与 **D-01**），从结构与行为规格层面并排对照两种呈现架构。下文所述代码路径均为**已观测源码/结构事实**；其对真实帧时间卡顿（frame hitch）的因果贡献度一律在 §5 严格标为「假说」。

### 4.1 架构并排对照表

| 对比维度 | 独立 `mpv.exe`（原生 Win32 窗口路径） | `mpv_kit`（Flutter 外部纹理桥路径） | 证据与源码锚点 |
|---|---|---|---|
| **核心版本与上游位置** | `mpv-player/mpv @ fd9265a905`（`v0.41.0-1113-gfd9265a90`，2026-10-09，比 `v0.42.0` 旧 339 提交） | 官方 `mpv v0.42.0` 重基基座（2026-11-04/05，7 补丁，`client API 2.6`）；两者均早于 PR `#18842`（2026-11-19） | §2.2.1–§2.2.2；`native/mpv` |
| **窗口与呈现承载体** | 独立 Win32 `HWND` + 原生 D3D11/Vulkan swapchain + DWM 直接合成；零跨框架纹理桥 | `libmpv` render API（`vo=libmpv`）→ `RenderBackend` 跨 API 共享纹理环（texture ring）→ Flutter `ExternalTextureD3d` + 进程内 ANGLE D3D11 合成器消费 | §3.1.2 / §3.2.3（`USER32` 179 / `dwmapi` 7 / `swapchain` 132 xrefs）；`docs/reverse-engineering/03-flutter-windows-texture-consumption.md` §5–§6 |
| **分辨率切换响应模式** | 默认可按 `autofit` / `auto-window-resize` 由 `w32_common` 调整原生 `HWND`，VO 在 swapchain 内执行 `vo_reconfig` 与 `ResizeBuffers` / swapchain 重建 | 拆分为两类路径：(1) 默认 `BoxFit.contain` 走固定渲染目标 `_buildFixedTarget`（切文件不改目标尺寸、`allocCount` 增量 = 0，由 mpv 内部 `keepaspect` 信箱适配）；(2) 窗口自适应缩放或非 `BoxFit.contain` 走 `MpvVideo._requestSize` → `controller.setSize(w, h)` 触发纹理环整环重分配 | `packages/mpv_kit_video/lib/src/mpv_video.dart:19-25,102-138,150-152,212-231` |
| **帧缓冲与隔离队列（Quarantine）** | 原生 swapchain 翻转模型（DXGI flip model / Vulkan swapchain），呈现与合成器由系统 DWM 直接同步 | 受 Windows 无外部纹理围栏（fence）与 DXGI 队列深度限制（doc 03 §6），`mpv_kit` 维持 `CompositorLatency() == 4` / `kMaxQuarantine == 4`、默认 7 槽共享纹理环（fallback 最小 5 槽 / `quarantine = 2`） | `docs/reverse-engineering/03-flutter-windows-texture-consumption.md:527-536`；`packages/mpv_kit_video/src/video_renderer.cc:811-828` |
| **尺寸变更时的资源回收与锁语义** | 无 Flutter 跨线程 `AcquireFront()` 互斥锁；swapchain 尺寸变更由 VO 线程直接协调 | `VideoRenderer::RenderOnce` 在持有 `mutex_` 锁域内调用 `RenderBackend::AllocTargets`，期间阻塞 Flutter 合成器回调 `AcquireFront()`；Vulkan 后端先对旧环非退休槽位逐图调用 `vkWaitSemaphores`（1 s 超时）再逐槽重建全部共享 KMT 图像，而 D3D11 后端无 GPU wait、依赖 COM `Release()` 延迟释放 | `packages/mpv_kit_video/src/video_renderer.cc:756-851`；`vulkan_backend.cc:370-423`；`d3d11_backend.cpp:279-316` |
| **UI 宿主布局防抖与合成管线** | 无 Flutter Widget 树重布局或 80 ms 拖拽防抖定时器 | `MpvVideo` 默认 `resizeDebounce = 80 ms`（窗口拖拽节流；非 `contain` 切文件由 `_switchPending` 走 `immediate: true` 跳过防抖）；合成经 Flutter Engine + 进程内 ANGLE（doc 03 §5–§6） | `packages/mpv_kit_video/lib/src/mpv_video.dart:23,62-69,125-138,160-186` |
| **跨分辨率播放期参数回调** | 无 Dart 包装层 | `Player` 默认 `autoTuneDemuxer = true`，在 `videoParams.stream` 回调中同步调用 FFI `tryGetProperty` 与 `setProperty` 更新 `demuxer-max-bytes` / `demuxer-max-back-bytes` | `packages/mpv_kit/lib/src/player/player.dart:102-113,186,356-385` |
| **原生重分配诊断探针** | 依赖 `--msg-level=vo=v` 运行期日志（Phase 27 零执行） | 插件 MethodChannel `stats` 已原生暴露 `shownW`/`shownH`/`shownChangeNs`/`nowNs` 与 `allocCount`/`allocLastUs`/`allocMaxUs`/`allocTotalUs` | `packages/mpv_kit_video/src/video_renderer.h:160-169`；`windows/mpv_kit_video_plugin.cpp:235-255` |

### 4.2 八个受保护参考源码精确行号锚点（只读核验）

以下 8 份受保护文件在 Phase 27 全程只读（**零修改**），其精确行号用于锚定 §4.1 对比表、§5 假说目录与 `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md`：

1. **`packages/mpv_kit_video/src/render_backend.h`**
   - `:63-67`：定义 `kKeepRetiredFront = -2` 哨兵值，用于在连续两次 resize 且新尺寸尚未出帧时保留已退休前帧（retired front），避免黑屏。
   - `:78-108`：跨后端延迟释放契约（deferred-release contract）——Vulkan 仅保留 `keep_slot` 对应槽位进入退休态，其余旧槽位待 GPU 工作完成后立即销毁；引擎在首个新尺寸帧发布且合成器取走 `quarantine + 1` 帧后调用 `FreeRetired()`。
   - `:169-184`：声明 `keeps_retired_front()`（`:174`）、`AllocTargets(count, width, height, keep_slot, error)`（`:181-182`）与 `FreeRetired()`（`:184`）。
2. **`packages/mpv_kit_video/src/vulkan_backend.cc`**
   - `:370-388`：匿名辅助函数 `DestroyAll`——遍历旧槽位列表，对每个 `ready_value != 0` 的共享图像逐一调用 `vkWaitSemaphores(device, &wi, 1'000'000'000ull)`（1 秒超时上限），随后调用 `interop->DestroyImage(device, &img)` 销毁 Vulkan 侧对象（注释 `:382-384` 说明 D3D11 侧由 interop 层 COM 引用保活）。
   - `:391-423`：`VulkanContext::AllocateRing`——非 `adopt_retired` 路径先调用 `FreeRetired()`（`:395`）并将 `keep_retired` 移入 `retired_`（`:399-400`，注释 `:397` 标注 8K 单环约 ~930 MB）；置空源槽位句柄（`:409`）；调用 `DestroyAll(device_, timeline_, interop_, &ring_)`（`:413`）同步清空整个旧环；再按 `count`（Windows 默认 7 槽）顺序循环调用 `interop_->CreateImage(...)`（`:414-421`）重建新尺寸共享图像。
   - `:541-550`：`VulkanRenderBackend` 覆写 `keeps_retired_front()` 返回 `true`（`:541`），`AllocTargets` 将 `keep_slot == kKeepRetiredFront` 透传至 `VulkanContext::AllocateRing`（`:542-547`），`FreeRetired()` 转发至 `vk_->FreeRetired()`（`:548-550`）。
3. **`packages/mpv_kit_video/src/video_renderer.h`**
   - `:160-169`：定义线程安全的 `VideoRenderer::AllocStats`（`count`、`last_us`、`max_us`、`total_us`）及只读读取器 `alloc_stats()`，专门计量渲染线程上的环重分配停顿耗时（含 fallback 重试与 `FreeRetired`）。
4. **`packages/mpv_kit_video/src/video_renderer.cc`**
   - `:756-792`：`VideoRenderer::RenderOnce` 在第一段 `mutex_` 锁域内检测 `w != ring_w_ || h != ring_h_`，决定是否沿用既有退休前帧（`adopt` → `keep_front = kKeepRetiredFront`，`:764-785`）或将当前 `front_` 记入 `retired_front_`（`:774-783`），同时重置 `front_` / `in_use_` / `queued_` / `quarantine_`（`:788-789`）。
   - `:794-851`：检测到尺寸变化后记录 `alloc_begin`（`:797`），**再次获取 `std::lock_guard<std::mutex> lock(mutex_)`（`:800`）并在持锁期间执行 `render_backend_->AllocTargets(ring_size_, w, h, keep_front, error)`（`:804-805`）**——注释 `:799` 明确说明持锁目的是防止 Flutter 合成器的 `AcquireFront()` 观察到半构建状态的环；失败时回退至 `fallback_quarantine = 2` / `fallback_ring = 5` 重试（`:811-828`）；解锁（`:839`）后按需调用 `FreeRetired()`（`:840`），通过 `RecordAlloc(...)` 累计到 `AllocStats`（`:841`），并向 Dart 发送 `"resize"` 事件（`:850`）。
5. **`packages/mpv_kit_video/windows/d3d11_backend.cpp`**
   - `:279-316`：`D3D11RenderBackend::AllocTargets` 形成与 Vulkan 后端的直接对照——注释 `:282-287` 说明 D3D11 无需像 Vulkan 那样对旧环做逐图 GPU timeline semaphore wait，因为 `ID3D11Texture2D::Release()` 天然延迟至在途 GPU 工作退休后销毁，且 Flutter/ANGLE 消费方持有独立 COM 引用；代码在 `:288-289` 决定是否 `FreeRetired()`、`:302-304` 迁移 `keep_slot` 到 `retired_`、`:305` 直接 `slots_.clear()`、`:307-313` 顺序调用 `CreateSlot` 重建新环；`:316` `FreeRetired()` 仅清空 `retired_`。
6. **`packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp`**
   - `:235-255`：`stats` 诊断通道向 Dart 暴露 `describes` / `nullDescribes` / `pixels` / `nullPixels` / `sync`，单调时钟上屏锚点 `shownW` / `shownH` / `shownChangeNs` / `nowNs`（`:241-245`），以及环重分配计时 `allocCount` / `allocLastUs` / `allocMaxUs` / `allocTotalUs`（`:247-254`）。
   - `:257-264`：`setSize` 通道入口，直接调用 `renderer->SetSize(width, height)` 驱动后续 `RenderOnce` 重分配。
7. **`packages/mpv_kit_video/lib/src/mpv_video.dart`**
   - `:19-25`：`MpvVideo` 默认 `fit = BoxFit.contain`、`resizeDebounce = const Duration(milliseconds: 80)`、`capRenderSize = true`。
   - `:62, 69`：`_lastVideoSize` 缓存避免切换瞬态 `video-params == null` 卸载纹理黑闪；`_switchPending` 标记非 `contain` 切文件后跳过 80 ms 防抖。
   - `:102-138`：`_requestSize` 在首帧或 `immediate == true` 时立即调 `controller.setSize(w, h)`（`:129-134`），其余窗口缩放走 `Timer(widget.resizeDebounce, ...)`（`:135-137`）。
   - `:150-152, 212-231`：`BoxFit.contain` 默认走 `_buildFixedTarget(dpr)`——渲染目标与纹理始终等于容器物理尺寸，由 mpv 内部信箱适配，因此**单纯切文件不触发 `setSize` 与纹理环重分配**；仅窗口尺寸变更（或 `:153-209` 非 `contain` 路径）触发重分配。
8. **`packages/mpv_kit/lib/src/player/player.dart`**
   - `:102-113, 168`：`Player` 与 `Player.wrap` 构造函数提供 `bool autoTuneDemuxer = true` 开关。
   - `:186`：在 `Player._` 中订阅 `videoParams.stream.listen(_autoTuneDemuxer)`。
   - `:356-385`：`_autoTuneDemuxer` 在每次 `videoParams` 分辨率档位变化时，于 UI isolate 同步经 FFI 读取 `tryGetProperty('demuxer-max-bytes')` / `tryGetProperty('demuxer-max-back-bytes')`（`:365-366`）并同步写入 `mpv.setProperty('demuxer-max-bytes', budget.fwd)` / `mpv.setProperty('demuxer-max-back-bytes', budget.back)`（`:379-380`）。

---

## 5. 成因假说目录（D-04：全部为「假说」，非已证实结论）

> **D-04 强制警示（Hypothesis Discipline）：** 按照 `27-CONTEXT.md` **D-01** 与 **D-04**，Phase 27 未执行真机 A/B 帧时间阶梯实测（实测已整体移入 `RESZ-F1`）。在 `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` 中的单变量阶梯隔离出主导架构层级之前，**以下 H1–H4 全部严格定性为「假说（hypotheses）」而非已证实结论**，严禁将其作为既定事实写入持久记忆或直接驱动对受保护 `RenderBackend` 生命周期的代码改造（防范 `PITFALLS.md` RE-2 错层归因）。

### 5.1 【假说 H1】（低先验 + 时间线边界修正）：mpv 核心年代差异（Core Vintage）

- **假说陈述**：`mpv.exe`（`v0.41.0-1113-gfd9265a90`）与 `mpv_kit`（官方 `v0.42.0`）之间 339 个上游提交差异，可能通过 `video/out/` 或解码/重配路径变化引入了若干毫秒级切流或重配延迟。
- **已验证的时间线与议题纠偏事实（显著压低 H1 先验）**：
  1. **年代方向反转**：§2.2.1 证实 `fd9265a905`（2026-10-09）比 `mpv_kit` 当前重基的 `v0.42.0`（2026-11-04/05）**更旧 339 个提交**；因此「预编译 `mpv.exe` 用了更新的 mpv 内核」已证伪。
  2. **PR `#18842` 晚于两个基线（「不是落后于上游」）**：`mpv-player/mpv#18842`（`w32_common: resizing fixes again...`）合并于 `2026-11-19T13:43:41Z`，严格晚于 `fd9265a905`（晚 41 天）与 `v0.42.0`（晚 15 天），两者均不包含该修复。
  3. **议题编号纠偏**：前期笔记误将 `mpv-player/mpv#15099` 视为同源 resize 问题；§2.2.3 实测证实 `#15099` 为 Linux 内存泄漏议题（`Memory leak starves playback`），**上游真正的窗口缩放/缩放语义规范讨论议题为 `#7204`（`Rethink window resizing semantics`）与 `#12685`（`How to control video scale and window position in relation to video crop`）**。
  4. **无私有 winbuild 补丁**：§2.3 与 §2.4 证实 `zhongfly/mpv-winbuild @ 139f1eed320e` + `shinchiro/mpv-winbuild-cmake @ b2856ee6deed` 对 `mpv` 源码零补丁（`run-37927355727.log:11477` `No patch step for 'mpv'`）。
  5. **`fd9265a905..v0.42.0` `video/out/` 静态盘点**：§2.2.2 证实该区间内 `vo_gpu.c` 为零提交，`w32_common.c` 仅 2 条无关提交（DXGI 独占全屏退出与静止鼠标过滤），`vo.c` 仅 1 条 `<1 Hz` 刷新率保护，`vo_gpu_next.c` 与 `vulkan/context.c` 为 libplacebo 升版、色彩映射与 Vulkan 扩展维护。
- **RESZ-F1 证伪/验证路径**：由 `27-RESZ-F1-LADDER-DESIGN.md` **Leg A（`v0.42.0`）vs Leg B（本地自建 `fd9265a905` `libmpv`）** 单变量隔离检验。

### 5.2 【假说 H2】（高先验）：Flutter 外部纹理桥与纹理环重分配阻塞（Texture-Ring Reallocation Stall）

- **假说陈述**：当窗口自适应视频尺寸或用户拖拽窗口触发 `setSize` 时，`mpv_kit` 在 `VideoRenderer::RenderOnce` 持有 `mutex_` 锁域期间同步执行 `RenderBackend::AllocTargets`（`video_renderer.cc:794-841`），经 `VulkanContext::AllocateRing`（`vulkan_backend.cc:391-423`）调用 `DestroyAll` 对旧环各槽逐一 `vkWaitSemaphores`（1 秒超时参数，`:370-388`）销毁并顺序创建 7 槽共享 Vulkan+D3D11 KMT 图像（Windows `quarantine = 4`），从而在重分配全过程阻塞 Flutter 合成器回调 `AcquireFront()`，产生可感知的 `frame hitch`（甚至在 4K/8K 下放大）；而独立 `mpv.exe` 走原生 Win32 `HWND`/swapchain（§3.1.2 / §3.2.3）无跨引擎纹理环锁竞争。
- **内部后端对照线索**：同一 Flutter 外部纹理桥下，`D3D11RenderBackend::AllocTargets`（`d3d11_backend.cpp:279-315`）无需逐图 GPU timeline semaphore wait，直接依赖 D3D11 COM `Release()` 延迟释放旧纹理；因此 **Leg A（Vulkan）vs Leg A-d3d11（D3D11）** 可直接分离「Vulkan 同步等待/KMT 共享图像重建耗时」与「Flutter 外部纹理桥固有开销」，而 **Leg A/A-d3d11 vs Leg C（同源码 `v0.42.0` 独立原生 `mpv`）** 可分离「外部纹理桥 vs 原生窗口 VO」。
- **RESZ-F1 证伪/验证路径**：`27-RESZ-F1-LADDER-DESIGN.md` **Scenario S2（S2a/S2b）** 下采集 `allocCount` / `allocLastUs` / `allocMaxUs` / `allocTotalUs` 与 `RESIZE_METRICS` `rasterMaxUs`，并执行 **Leg A ↔ Leg A-d3d11 ↔ Leg C** 对照。

#### 5.2.1 折入待办真实病例：`MPV_KIT_SMOKE_DIAG=resize-front` 与二控制器首帧卡顿（纯归档分析，零执行）

按 `27-CONTEXT.md` Folded Todos，将待办 `.planning/todos/pending/2026-10-27-diagnose-second-controller-first-frame-stall-in-resize-front.md` 正式归档为【假说 H2】纹理环 `keep_front` 重分配路径上的真实病例（**Phase 27 零执行，纯归档分析**）：

- **命中路径**：`MPV_KIT_SMOKE_DIAG=resize-front`（`example/integration_test/impeller_smoke_modes.dart:16-20,586-671`）在控制器已发布 `1280×720` 前帧且纹理仍挂载时调用 `controller.setSize(640, 360)`，显式触发 `RenderOnce` `keep_front` → `kKeepRetiredFront` → `VulkanContext::AllocateRing` 保留退休前帧重分配路径，随后销毁并在同进程新建下一轮控制器。
- **既有稳定复现症状（Phase 12 `12-04` / `12-08` / `12-12`，RTX 4060，Impeller ON & OFF 均一致）**：
  1. **`resize-front` Round 2 30 秒首帧等待超时**：Round 1 正常通过至 `dispose-done`；Round 2 在同进程新建第二个控制器执行完 `set-size-1280-done` 后等待 30 s 超时（`impeller_smoke_modes.dart:635` 抛出 `StateError: resize-front: no 1280x720 resize in round 2`；实测时间戳 `12-12 ON`: `t=2118 -> 32126 ms`、`12-12 OFF`: `t=2384 -> 32473 ms`、`12-08 ON`: `t=2244 -> 32290 ms`、`12-08 OFF`: `t=2016 -> 32107 ms`），超时瞬间 `resizeEvents=3` 证明原生 `resize` 事件已抵达，未满足的条件高度指向 `estimated-vf-fps > 0`（结果记为 `inconclusive`，1/5 rounds）。
  2. **`d05` part-2 同源关联症状**：同进程第二个控制器在所有有效 `d05` 运行中均读出 `nonBlackRatio=0.0`、`1266×683`、`probeTiming=before-first-frame`、`fpsAtProbe=null`、`timePosDelta=0.0`、`longestMountMs ≈ 32.1 s`（即使 100/100 soak 轮次全部完成，仍判 `failed (pixel probe only)`）。
- **未裁决属性与交接**：该病例尚未区分属于「测试台就绪探针缺陷（`estimated-vf-fps` 对同进程二控制器不可靠）」还是「产品侧二控制器首帧呈现/退休槽位释放阻塞缺陷」；已作为专项诊断腿 **Leg R-front** 归档于 `27-RESZ-F1-LADDER-DESIGN.md` §7，须在 `RESZ-F1` 触碰纹理环生命周期代码前先行诊断定性。

### 5.3 【假说 H3】：Flutter 宿主窗口/布局防抖与 ANGLE/Impeller 合成管线延迟

- **假说陈述**：即使原生渲染线程不发生重分配（或重分配极短），Flutter 宿主侧的窗口事件传递、`MpvVideo` `resizeDebounce = 80 ms` 节流定时器（`mpv_video.dart:23,135-137`）、以及 Flutter Windows Engine 经进程内 ANGLE D3D11 消费外部纹理的队列深度与延迟提交特性（`docs/reverse-engineering/03-flutter-windows-texture-consumption.md` §5–§6，特别是 Impeller 下缺少 Skia 时代的 `flushAndSubmit`/`resetContext` 导致的潜在跨帧延迟采样假说），也可能在连续拖拽缩放或窗口自适应切换时造成视觉边框滞后与帧时间抖动。
- **场景分界提醒**：默认 `BoxFit.contain` 固定窗口切片（`_buildFixedTarget`，`mpv_video.dart:152,212-231`）的 `allocCount` 增量预期为 `0`，因此 Scenario S1（固定窗口切片）与 Scenario S2（窗口自适应切换/拖拽缩放）在 `RESZ-F1` 中必须严格分测，避免把布局防抖/重分配延迟与纯切流延迟混为一谈。
- **RESZ-F1 证伪/验证路径**：`27-RESZ-F1-LADDER-DESIGN.md` **Scenario S1 vs S2a/S2b** 拆分对照 + `example/lib/resize_lab.dart` `MPV_EXAMPLE_VIDEO=0`（无视频纯宿主窗口基线）与 `MPV_EXAMPLE_METRICS=1` `RESIZE_METRICS` 对比。

### 5.4 【假说 H4】：跨分辨率切换时 `Player._autoTuneDemuxer` 同步 FFI 写入抖动

- **假说陈述**：当播放列表或测试台在差异较大的分辨率（如 1080p ↔ 4K）间切换时，`Player._autoTuneDemuxer` 在 `videoParams.stream` 回调中于 Dart UI isolate 同步调用 `mpv.tryGetProperty` 与 `mpv.setProperty('demuxer-max-bytes' / 'demuxer-max-back-bytes')`（`player.dart:113,186,356-385`），可能在切换临界窗口内触发 libmpv 内部锁等待或 demuxer 队列重配抖动，从而放大 `settleMs` 或 `maxGapMs`（尤其在 Scenario S1 固定窗口、`allocCount` 增量为 0 的切换场景下仍可见）。
- **RESZ-F1 证伪/验证路径**：直接对应 `27-RESZ-F1-LADDER-DESIGN.md` 核心嫌疑腿 **Leg A（`autoTuneDemuxer: true`）vs Leg A'（`Player(autoTuneDemuxer: false)`）** 单变量对照。

---

## 6. 面向未来 `RESZ-F1` 的候选修复方向建议（零实现）

> **强制前置门控（RESZ-F1 Entry Precondition）：** 未来 `RESZ-F1` 工程计划在修改任何产品代码之前，**必须先完整执行 `.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` 中的单变量 A/B 帧时间阶梯（含 Anime4K=OFF 硬不变量、自动 20 轮 + 手动体感、`real_file_switch_test.dart` Delta-1..4 与 `resize_lab.dart:20` 导入核查）及 Leg R-front 专项诊断**，由实测差值锁定主导架构层后，方可依据下表在候选方向中选型；严禁凭未验证假说改动受 **LCYC-01** 保护的 `RenderBackend` 生命周期契约与 golden 测试。

### 6.1 三类主架构候选修复方向（+ Dart 层低成本杠杆）

| 候选方向 | 对应被隔离的假说层 | 核心技术思路（行为规格级） | 主要收益预期 | 主要工程风险与权衡 |
|---|---|---|---|---|
| **方向 A：纹理环重分配优化**（Texture-Ring Reallocation Optimization） | 【假说 H2】（`Leg A → Leg A-d3d11` 显著下降，且 `allocMaxUs` 落在 D-02 `>8ms` 或 `2-8ms` 档） | 缩小 `video_renderer.cc:794-841` 的 `mutex_` 临界区，将旧环的 `DestroyAll` / `vkWaitSemaphores` 移出 `mutex_` 之外做异步或延迟退休销毁（借鉴 `d3d11_backend.cpp:279-315` 无 GPU wait 的延迟释放语义），或以批量单次 `vkWaitSemaphores` / 退休队列替代锁内逐槽阻塞等待，避免阻塞合成器 `AcquireFront()` | 改动面局限于 `RenderBackend` / `VulkanContext` 内部，保持现有 Flutter Widget 叠层、透明控件与跨平台接口完全不变 | 触及 **LCYC-01** 受保护的 `RenderBackend` 生命周期与 golden 契约，需专门计划解锁审批并全量复跑 4K 30 分钟零丢帧 + 100 轮 resize/dispose soak + golden 套件；须严格保障 GPU 同步与零 UAF / 零泄漏 |
| **方向 B：双环预分配 / 后台预热与原子切换**（Dual-Ring Preallocation & Atomic Swap） | 【假说 H2】（`CreateImage` × 7 槽创建本身而非销毁占主导，或高频拖拽/切分辨率场景） | 在 `mutex_` 锁外预先分配好目标尺寸的新纹理环（或对常见分辨率档位维护可复用候选池），新环就绪并完成首帧渲染后在极短锁内原子交换 `ring_` 与 `front_`，旧环转入异步退休队列等待 `quarantine + 1` 帧后释放 | 彻底消除重分配期间对 Flutter 合成器 `AcquireFront()` 的停顿窗口，同时消除切换瞬间旧尺寸缩放或中间帧顿挫 | **显存峰值翻倍预算风险**：按 `vulkan_backend.cc:397` 注释，单套 8K 7 槽环约占用 `~930 MB` 显存，双环瞬时峰值接近 `~1.86 GB`，小显存 GPU（4–6 GB）必须配合自适应降级策略（如仅 ≤4K 启用双环或回退 `fallback_ring = 5`） |
| **方向 C：原生窗口呈现路径**（Native-Window Presentation Path） | 【假说 H2 + H3】（`Leg A/A-d3d11 → Leg C` 存在不可消除的架构鸿沟，且用户追求与独立 `mpv.exe` 同级的平滑上限） | 绕过 Flutter 外部纹理桥与 ANGLE 合成器，在 Windows 侧采用独立子 `HWND` / DirectComposition / 原生 swapchain（`vo_gpu_next` 直出），衔接仓库既有 ADR 0003 与 Phase 10/11 COMP 路线讨论 | 理论上可逼近独立 `mpv.exe`（Leg C/D）的最高缩放平滑度上限，彻底摆脱 Windows 外部纹理 `quarantine = 4` 与 ANGLE 消费链开销 | 工程与架构代价最高：引入 Flutter 叠层 UI/弹窗/阴影/圆角裁切与原生子窗口 airspace（z-order）冲突、需要维护额外的窗口宿主生命周期，且须遵守 ADR 0004 公共 API/reason 冻结边界 |
| *补充杠杆（若 H4 主导）：Dart `autoTuneDemuxer` 延后调参* | 【假说 H4】（`Leg A → Leg A'` 显著下降） | 将 `player.dart:356-385` `_autoTuneDemuxer` 从切换首帧关键路径移出（延后至播放稳定后触发、或避免在切流瞬间同步双向 FFI 读写） | 改动极小、零触碰原生 `RenderBackend` 保护面，可与方向 A/B/C 独立叠加 | 仅改善 demuxer 调参引起的切流毛刺，不解决纹理环重分配或窗口拖拽卡顿 |

### 6.2 `RESZ-F1` 推荐推进顺序

1. 先按 `27-RESZ-F1-LADDER-DESIGN.md` 完成 4 项测试台增量与 `resize_lab.dart:20` 导入核查，补跑 **Leg R-front**（厘清二控制器首帧卡顿是测试探针还是产品缺陷）与全套 **Leg A / A' / A-d3d11 / B / C / D**（S1 + S2，Anime4K=OFF，20 轮自动 + 3–5 次手动体感）。
2. 依据实测结果填入 `27-RESZ-F1-LADDER-DESIGN.md` §6.2 层级归因决策表，**仅在实测完成后**解除 **D-04** 冻结，将已证层级从「假说」升级为持久化实测结论。
3. 遵循最小变更原则（Core Value）优先落地成本最低且命中主导层的方案（H4 杠杆 → 方向 A → 方向 B → 仅在外部纹理桥已被实测证实存在不可逾越天花板时再启动方向 C）。

---

## 7. 未决项、限制条件与假设清单

参照 `docs/reverse-engineering/03-flutter-windows-texture-consumption.md` §7 格式，集中登记本阶段全部未决项、局限性与无 SPEC 边探针标记的假设条目：

| 条目 | 状态与归属 | 说明与约束边界 |
|---|---|---|
| 上游 `mpv-player/mpv` 源码树到 `mpv.exe` 字节流的端到端可复现证明 | **永久不可验证**（`best-effort provenance` / `identity ≠ provenance`） | 原 GitHub Release `2026-10-09-fd9265a905` 与 `sha256.txt` 已按 30 天窗口永久清空；Sigstore SLSA v1 `attestation` 仅签名外层 `.7z` 与入口 workflow `139f1eed320e`，不锁定约 80 个动态拉取/缓存恢复的第三方源码树；LLVM/Clang 23.1.1 + MinGW LTO 构建天然不可字节复现（`PITFALLS.md` RE-1 禁止重建字节比对）。 |
| Tier 5 隔离 VM 内 `mpv.com --version` 运行期自报 | **本阶段省略**（per D-01 / T-27-01） | Phase 27 纯案头调查且严禁在开发宿主执行外部二进制；若 `RESZ-F1` 在隔离 VM 执行 Leg D，可顺带采集 `--version` 与 `--msg-level=vo=v` 核对默认 `gpu-api`（D3D11 vs Vulkan）。 |
| Tier 6 Ghidra 12.2 剥离二进制逐函数源码等价性与动态 IAT 调用点 | **有界收口 / 部分未决**（per D-03，实耗 `2h 19m 41s ≤ 4h`） | 121 MB 剥离二进制无 PDB，Pass B 在 2700 s 有界超时停止；Q1–Q4 疑点清单（§3.2.3）已完整交付——`w32_common` / `vo_reconfig` 未做逐函数等价证明，`m_option[]` `.rdata` 指针表在超时前未全量类型化，`d3d11.dll` / `dxgi.dll` 走运行期动态加载未现于静态 IAT。后续不再加码无符号反汇编，统一交由 `RESZ-F1` Leg B/C/D 行为实测验证。 |
| 架构层根因归属（H1 / H2 / H3 / H4）与三档判级参考线（`<2ms / 2-8ms / >8ms`） | **全部保持「假说」/ 非绑定参考线**（per D-01 / D-02 / D-04，归属 `RESZ-F1`） | 无真机 A/B 阶梯数据前，绝不将 H1–H4 中任何一项写入记忆作为结论，也不在 Phase 27 做 pass/fail 阈值判级。 |
| 折入待办：`resize-front` Round 2 30 s 超时与 `d05` part-2 `nonBlackRatio=0.0` | **未解决 / 归档交接**（归属 `RESZ-F1` Leg R-front） | 尚未裁决属于测试台 `estimated-vf-fps` 就绪探针缺陷还是产品侧二控制器首帧呈现阻塞；`27-RESZ-F1-LADDER-DESIGN.md` §7 已固化诊断规程。 |
| `example/lib/resize_lab.dart:20` 导入语句差异 | **前置阻塞标红**（归属 `RESZ-F1` 运行前检查，Phase 27 零改动） | 当前追踪文件第 20 行为 `package:material_ui/material_ui.dart`（对比 `.planning/v0.1.2/resize_lab.dart.bak:20` 的 `package:flutter/material.dart`）；`RESZ-F1` 编译拖拽台前必须先核查修复。 |
| 无 SPEC 边探针未分类假设（`RESZ-02` / `RESZ-03` / `RESZ-04`） | **已登记 / 受控交付**（`unclassified` / `unresolved`） | 三项均为调查、实验设计归档与知识沉淀型需求：`RESZ-02` 保持 `best-effort provenance` 与 D-03 4h 约束；`RESZ-03` 依 D-01/D-02 静态归档；`RESZ-04` 依 D-04 全程假说化且受 Phase 28 **LEGAL-01 / LEGAL-03** 人工审查门控。 |

---

## 8. 来源索引、许可分类与 Phase 28 LEGAL-01 审查门

### 8.1 知识来源与清洁室/许可分类表（per `PITFALLS.md` RE-4）

| 来源对象 | 来源类别（Source Class） | 许可/产出性质（License Class） | 用途与边界说明 |
|---|---|---|---|
| `mpv-player/mpv` 只读 GitHub API（`v0.41.0`、`fd9265a905`、`v0.42.0`、`#18842`、`#15099`、`#7204`、`#12685`） | `public-source` | `fact` | 仅记录提交 SHA、日期、文件计数与提交标题，验证时间线与议题纠偏；零拷贝 GPL 源码。 |
| `zhongfly/mpv-winbuild @ 139f1eed320e` 与 `shinchiro/mpv-winbuild-cmake @ b2856ee6deed` 目录树与构建选项摘要 | `public-source` | `fact` / `behavioral-spec` | 仅汇总文件名、补丁存在性、meson 选项名称与工具链事实；**零复制 GPL 构建脚本源码片段**。 |
| 本地只读 `.planning/research/resz-evidence/`（`README.md`、`binary-identity.txt`、`binary-version-strings.txt`、`recipe-commits-2026-10-09.json`、`run-37921161855.log`、`run-37927355727.log`、`run-37941083740.log`、`release-2026-10-09-fd9265a905.purged.txt`）与 GitHub Sigstore SLSA v1 `attestation` | `gha-log-archive` | `fact` | 仅引用 16 位 SHA-256 锚点、日志行号、artifact digest 与 `gh attestation verify` 校验结果；目录按 **D-06** 永不 `git add -f` 入库。 |
| 本地只读 `mpv.exe` / `.7z` 哈希与 `python3 -I D:/ghidra-work-resz/pe_inspect.py` 输出 | `static-strings-pe` | `fact` | 仅记录文件字节长、SHA-256、PE 头字段、系统导入 DLL/符号计数与只读字符串命中统计；未在宿主执行二进制，未拷贝任何二进制入库。 |
| `D:/ghidra_12.2_PUBLIC` headless 纯 Java `InspectMpv.java` / `TuneAnalyzers.java` 输出（仓库外 `D:/ghidra-work-resz/`） | `ghidra-structural` | `behavioral-spec` / `fact` | 仅记录函数总数、IAT 调用点计数、字符串地址与交叉引用统计；**未调用反编译器，零反编译伪代码，零 `.gpr` / `.rep/` 入库**。 |
| 本仓库受保护参考面 8 份源码、`docs/reverse-engineering/01..03`、`example/integration_test/impeller_smoke_modes.dart`、`.planning/todos/pending/2026-10-27-diagnose-second-controller-first-frame-stall-in-resize-front.md`、`.planning/phases/27-resz/27-RESZ-F1-LADDER-DESIGN.md` | `in-repo-source` | `behavioral-spec` | 只读引用精确文件路径与行号，描述 `mpv_kit` 既有行为规格与实验设计输入；Phase 27 产品与测试代码 diff 恒为 `0`。 |

### 8.2 合规前置声明与 Phase 28 LEGAL-01 / LEGAL-03 审查门

1. **零反编译伪代码与零 GPL 代码污染（LEGAL-03 / RE-4）**：本报告全篇（§1–§8）仅含中文行为规格、源码行号锚点、溯源事实与静态结构统计，**不包含任何反编译伪代码、任何 C/C++ 代码块、以及任何自 `zhongfly/mpv-winbuild` 或 `shinchiro/mpv-winbuild-cmake` 复制的 GPL 脚本片段**；MIT 发布包与产品源码零触碰。
2. **零二进制与零 Ghidra 工程入库**：目标 `.exe` / `.7z` 与 Ghidra 12.2 工作目录（`D:/ghidra-work-resz/`）全程位于仓库之外；仓库内零 `.exe`、`.7z`、`.gpr`、`.rep/` 文件被追踪。
3. **D-06 本地证据永不入库姿态**：`.planning/research/resz-evidence/` 由 `.gitignore:9` 忽略并保持本地只读，严禁执行 `git add -f`。
4. **Phase 28 LEGAL-01 / LEGAL-03 审查门控**：本报告已通过 **Phase 28 `LEGAL-01`（许可合规核对与 D-03 承重节人工抽查）与 `LEGAL-03`（本地 RE 姿态固化）** 审查门，已获准提交入库并进入后续发布流程。


