---
phase: 23-vendor
plan: 02
subsystem: native/vendor
tags: [mpv, vendor, patch-drift, libmpv, render-api, ffi, reverse-rebase]

# Dependency graph
requires:
  - phase: 23-01
    provides: "零改动差量门（dirty-baseline delta gate）已通过——本计划的写树动作在其之后发生"
provides:
  - "native/mpv 官方 v0.42.0 vendor 整树（905 文件，MPV_VERSION=bare 0.42.0，来源经 tarball sha256 校验，D-02 树入 git）"
  - "0.42-era 7 补丁集：0001/0004 字节恢复自 2290e99^，0008 删除，0002/0003/0006/0007/0012 零改动"
  - "PATCH-DRIFT 字节级门禁恢复绿：PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7"
  - "renderer 选择回退 0.42 私有参数语义：render_vk.h 0x6d6b0003 VULKAN_RENDERER（选择+上报一体），opengl 无参数形态，packages 源码与 native/tests 零残留"
  - "CI fixture MPV_KIT_EXPECT_LIBMPV_API '2.6' 与树替换同一提交（D-03）"
  - "UPSTREAM.md reverse-rebase 台账（per-patch 表 + sha256 校验 + 复制源结论 + 证据行）"
affects: [23-03 (CI 层证明), 23-04 (give-back delta + bundle), Phase 24 LCYC, Phase 26 A4K, Phase 27 RESZ]

# Actuals (#2632) — pairs with the plan's estimate to calibrate future estimates.
actuals:
  tokens: 162465   # chars/4 over the realized diff (git diff 70f1356..HEAD = 649,861 chars; vendor 整树占大头)
  tasks: 3
  commits: 3       # MEASURED: git rev-list --count 70f1356..HEAD

tech-stack:
  added: []
  patterns:
    - "restore-from-git reverse rebase：补丁/头文件/glue/测试全部从 git 历史（2290e99^ / c51ab53^）字节恢复，而非逐 hunk 重解释（VD-1）"
    - "vendor = base + patches 字节恒等：native/mpv 以官方 tarball 为底、GNU patch -p1 按 name order 应用 7 补丁构造，check_patches.sh 网络侧重放互证"

key-files:
  created: []
  modified:
    - "native/mpv/**（整树，130 files changed：master 快照 → official 0.42.0 + 7 patches，905 文件）"
    - "native/patches/0001-vo_libmpv-add-vulkan-render-backend.patch（2290e99^ 字节恢复）"
    - "native/patches/0004-libmpv-gpu-next-render-backend-and-renderer-report.patch（2290e99^ 字节恢复，24-hunk 全形态含 drm_params_v2 注册）"
    - "native/patches/0008-vendor-integration-fixes.patch（删除）"
    - "native/patches/UPSTREAM.md（顶部 reverse-rebase 台账 + header/glue 证据行）"
    - ".github/workflows/native-verify.yml（:400 fixture '2.7'→'2.6'）"
    - "packages/mpv_kit_video/src/include/mpv/{client.h,render.h}（官方 0.42.0 字节拷贝）"
    - "packages/mpv_kit_video/src/include/mpv/render_vk.h（2290e99^ 恢复）"
    - "packages/mpv_kit_video/src/{vulkan_backend.cc,video_renderer.cc（定点）}"
    - "packages/mpv_kit_video/{windows/d3d11_backend.cpp,linux/opengl_backend.cc}（2290e99^ 恢复）"
    - "packages/mpv_kit/lib/src/ffi/bindings.dart（删 :213-217，MpvRenderParamType 回到 d3d11Fbo=22 收尾）"
    - "native/tests/ 10 文件（c51ab53^ 字节恢复）"

key-decisions:
  - "vendor 树构造方式：官方 tarball（sha256 校验）为底 + 7 个恢复补丁 GNU patch -p1 应用，而非裸 tarball 拷贝——裸拷贝缺 patch 新增文件（libmpv_vk.c 等），PATCH-DRIFT 必红；构造结果与 2290e99^ 树 905 文件字节互证"
  - "复制源用 Downloads 副本：不带 strip 的 diff -rq 为空（LF 未被 Windows 工具腐蚀），与 sha256 已验证 tarball 字节等价（T-23-03/T-23-04 双缓解）"
  - "CHANGELOG.md 0.1.5 历史条目中的 MPV_RENDER_PARAM_ACTIVE_RENDERER 命中保留不改——append-only 发布历史，非源码，不在验收准则的『packages 源码』范围内"
  - "MpvRenderApiType.vulkan 保留：常量在两 era 均为真，删除违反『公共 API 只增不破』（PATTERNS 判定一致）"

patterns-established:
  - "换基 = restore：一切改动都有 2290e99^/c51ab53^ 的字节级 analog，先查 git 历史再动手"
  - "vendor 树自检链：tarball sha256 → 与本地副本 plain diff -rq → base+patches 构造 → 与历史树 diff -rq 互证 → check_patches.sh 网络重放"

requirements-completed: [VENDOR-01, VENDOR-02, VENDOR-03, VENDOR-04]

coverage:
  - id: D1
    description: "native/mpv 整树换入官方 v0.42.0（VENDOR-01）：来源 tarball sha256 bcfebbfa…70dd 校验、与 Downloads 副本字节互证、905 文件全部入 git"
    requirement: VENDOR-01
    verification:
      - kind: other
        ref: "command: sha256sum tarball == bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd; diff -rq tarball-extraction vs Downloads 为空（不带 strip，LF 保持）"
        status: pass
      - kind: other
        ref: "command: git ls-files native/mpv | wc -l == 905 && git status --porcelain native/mpv 无未跟踪"
        status: pass
    human_judgment: false
  - id: D2
    description: "PATCH-DRIFT 字节级门禁恢复绿（VENDOR-02）：base+7 patches == native/mpv；0001/0004 与 2290e99^ 字节一致、0008 删除、其余五补丁零改动"
    requirement: VENDOR-02
    verification:
      - kind: other
        ref: "command: bash tools/check_patches.sh → 'PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7'（提交后复跑一致）"
        status: pass
      - kind: other
        ref: "command: git diff --exit-code 2290e99^ -- native/patches/0001*.patch native/patches/0004*.patch → 空；git ls-files 0008* → 空；五个未动补丁 git diff --exit-code HEAD → 空"
        status: pass
    human_judgment: false
  - id: D3
    description: "renderer 选择回退 0.42 私有参数语义（VENDOR-03）：headers 三改三不动、三 glue 文件 2290e99^ 字节一致、video_renderer.cc 仅剩 alloc instrumentation、bindings.dart 回 0.42 形态、packages 源码与 native/tests 零参数残留"
    requirement: VENDOR-03
    verification:
      - kind: other
        ref: "command: git diff --exit-code 2290e99^ -- packages/mpv_kit_video/src/include/mpv/ src/vulkan_backend.cc windows/d3d11_backend.cpp linux/opengl_backend.cc → 空"
        status: pass
      - kind: other
        ref: "command: grep -c 'static const renderer' bindings.dart → 0；RENDER token in video_renderer.cc diff → 0；MPV_RENDER_PARAM_RENDERER glue+tests 计数 → 0；MPV_RENDER_PARAM_ACTIVE_RENDERER 源码+tests 计数 → 0"
        status: pass
    human_judgment: false
  - id: D4
    description: "CI fixture '2.6' 与树替换同一提交（VENDOR-04，D-03）：native-verify.yml:400 翻转，仓库内唯一设置处"
    requirement: VENDOR-04
    verification:
      - kind: other
        ref: "command: grep MPV_KIT_EXPECT_LIBMPV_API .github/workflows/native-verify.yml → :400 '2.6'；git show d084027 --stat 含该文件（同提交）"
        status: pass
    human_judgment: false
  - id: D5
    description: "LCYC-01 不被破坏：native/tests/（含 9 个 golden fixtures）与 c51ab53^ 字节一致，ADR 0004 reason 注释与 render_backend.h 声明零改动，api_freeze_test 绿"
    requirement: VENDOR-03
    verification:
      - kind: other
        ref: "command: git diff --exit-code c51ab53^ -- native/tests/ → 空；git status --porcelain native/tests/golden/ → 空；git diff 2290e99^ HEAD -- render_backend.h → 空"
        status: pass
      - kind: unit
        ref: "packages/mpv_kit/test/api_freeze_test.dart#public API is frozen to the baseline plus the documented seams"
        status: pass
    human_judgment: false
  - id: D6
    description: "换基的 CI 层证明（六目标 native-verify 矩阵 + render_vk_smoke_drm 于 Linux/macOS）——本计划交付本地静态层，CI 证明属 23-03"
    verification: []
    human_judgment: true
    rationale: "六目标 CI 矩阵只能由 23-03 的 CI 门证明（本项目 hosted-CI 门按里程碑惯例延后）；本地无法运行 Windows/Linux/macOS 三平台插件构建"

# Metrics
duration: 31min
completed: 2026-11-29
status: complete
commits: 3
plan_head_before: 70f13561244e207206aa435ae4066df9ca609321
plan_head_after: 9299dd7d68c8f54295ec52776c7f7a642e0aeae9
---

# Phase 23 Plan 02: VENDOR 换基座原子切片 Summary

**vendored mpv 从 master 快照 v0.42.0-228 整树换回官方 v0.42.0 release：905 文件树入 git、7 补丁字节恢复、PATCH-DRIFT 门禁恢复绿（base=b0841e8c… patches=7）、renderer 选择回退 0.42 私有参数语义、CI fixture 同提交翻转 2.6**

## Performance

- **Duration:** 31 min
- **Started:** 2026-11-29T12:55:16Z
- **Completed:** 2026-11-29T13:26:17Z
- **Tasks:** 3
- **Files modified:** 138（3 个提交合计：5312 insertions / 6687 deletions；vendor 整树 130 files + 头文件/glue 9 files + tests 10 files）

## Accomplishments

- **PATCH-DRIFT 字节级门禁恢复绿**：`bash tools/check_patches.sh` → `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`（逐字符符合验收准则；提交前后各跑一次均绿）
- **官方来源双重校验（T-23-03/T-23-04 缓解落地）**：官方 tarball sha256 `bcfebbfa…70dd` 精确匹配；解包后与 Downloads 副本 plain `diff -rq`（不带 strip）为空——LF 未被腐蚀，Downloads 副本为复制源；结论记入 UPSTREAM.md
- **7 补丁集恢复**：0001/0004 从 `2290e99^` 字节恢复（0004 为 24-hunk 全形态：gpu-next 后端 + Windows D3D11 gpu-next 分支 + drm_params_v2 注册，`render_vk_smoke_drm` 无需手工重落）；0008 删除（release tag 自带 MPV_VERSION，no-op 补丁不留，VD-1）；0002/0003/0006/0007/0012 逐字节未动
- **renderer 语义回退**：render_vk.h 回到 0x6d6b0003 `MPV_RENDER_PARAM_VULKAN_RENDERER`（选择+上报一体）；opengl backend 恢复无参数形态（0.42-era 靠 render_backends[] 顺序选择）；三 glue 文件与 `2290e99^` 字节一致；video_renderer.cc 只保留 RESZ 调查要用的 alloc 计时 instrumentation；bindings.dart 删 :213-217（`static const renderer = 23` + doc 块），`MpvRenderParamType` 回到以 `d3d11Fbo = 22` 收尾的 0.42 形态，`MpvRenderApiType.vulkan` 保留，54 FFI 符号面零变化
- **冻结面零破坏**：9 个 golden fixtures 与 `c51ab53^` 零差异（LCYC-01）；ADR 0004 reason 语法注释（video_renderer.cc:19-23）与 `render_backend.h:215` 声明零改动；`api_freeze_test.dart` All tests passed
- **差量门收口**：tracked-dirty 集合与 23-01 的 dirty-baseline（20 文件）逐行相等——本计划的全部写树动作都已进入 3 个提交，零新增脏文件

## Task Commits

Each task was committed atomically:

1. **Task 1: 官方 0.42.0 整树换入 + 7 补丁恢复 + fixture 同提交翻转** - `d084027` (feat) — 120 files：native/mpv 整树 + 3 补丁文件 + UPSTREAM.md + native-verify.yml，一个提交（D-03 同提交翻转满足）
2. **Task 2: 插件 headers + native glue 回退 0.42 语义** - `73ffbb9` (feat) — 9 files：三头文件 + render_vk.h + 三 glue + video_renderer.cc 定点 + bindings.dart + UPSTREAM.md 证据
3. **Task 3: native tests 改名回退 + golden 零改动 + API freeze 证明** - `9299dd7` (test) — 10 files

三者按序落链：d084027 → 73ffbb9 → 9299dd7（git log 验证）。

## Files Created/Modified

- `native/mpv/**` — 官方 v0.42.0 + 7 patches 的 vendor 整树（905 文件，MPV_VERSION=bare `0.42.0`，含上游 .gitignore 且全部 tracked）
- `native/patches/0001-…/0004-….patch` — 0.42-era 字节恢复版；`0008-….patch` 删除
- `native/patches/UPSTREAM.md` — 顶部 reverse-rebase 台账（per-patch 表、sha256 校验与复制源结论、门禁输出、D-04 说明、give-back 占位行）+ header/glue/Dart 证据行；文件头 Base 段更新为 v0.42.0 并保留历史链
- `.github/workflows/native-verify.yml:400` — `MPV_KIT_EXPECT_LIBMPV_API: '2.6'`（仓库内唯一设置处；消费方 real_plugin_test.dart 读 env 字符串，无需 Dart 改动）
- `packages/mpv_kit_video/src/include/mpv/{client.h,render.h,render_vk.h}` — 0.42-era 头文件面（相对 `2290e99^` 整目录零 diff；render_gl.h/render_d3d11.h 未动且与官方副本字节一致）
- `packages/mpv_kit_video/src/{vulkan_backend.cc,video_renderer.cc}`、`windows/d3d11_backend.cpp`、`linux/opengl_backend.cc` — 0.42 私有参数语义
- `packages/mpv_kit/lib/src/ffi/bindings.dart` — 0.42-era 参数常量表
- `native/tests/` 10 文件 — 0.42-era 测试形态

## Decisions Made

- **vendor 树构造 = base + patches 应用**（见 Deviations #1）：官方 tarball 为底、GNU patch -p1 按 name order 应用 7 个恢复补丁，再与 `2290e99^` 树 diff -rq 字节互证；check_patches.sh 的网络侧重放是第二重证明
- **复制源选择 Downloads 副本**：plain diff（不带 strip-trailing-cr）为空才允许（计划步骤 a.4 的分支判定），LF 保证成立
- **UPSTREAM.md 文件头 Base 段随台账更新**：新 base 为官方 v0.42.0，历史链保留（master 快照 → 0.42.0 → v0.41.0-1115）——台账是文件自述的「当前 base」字段
- **CHANGELOG.md 0.1.5 历史条目不动**：其中 `MPV_RENDER_PARAM_ACTIVE_RENDERER`/`MPV_RENDER_PARAM_RENDERER` 命中是发布历史记录（append-only），非源码；验收准则措辞为「packages 源码」，整目录 grep 的唯一命中即此行，已在证据中显式记录
- **提交消息 `0.1.8-pre`**（计划文本写 `0.1.6-pre`）：包版本已是 0.1.7（23c49f7）、里程碑为 v0.1.8，计划用词「形如」允许对齐实际版本号

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] vendor 树裸 tarball 拷贝使 PATCH-DRIFT 门必红——改为 base+patches 构造**
- **Found during:** Task 1（步骤 b 复制后首次跑门）
- **Issue:** 计划步骤 b 字面为「整树拷入官方源码」，但 `native/mpv` 的既有契约是 `base + patches == native/mpv`（check_patches.sh:75；UPSTREAM.md 2026-11-15 验证记录「tarball **with all seven patches applied** matches native/mpv」）。裸 tarball 缺全部 patch 新增/修改内容（首跑门红：patched clone 有 `video/out/vulkan/libmpv_vk.c` 而 vendor 没有），与验收准则「PATCH-DRIFT OK … patches=7」矛盾。verify 的 EXPECT 侧是权威通过条件（VENDOR-02 的存在意义即此门）
- **Fix:** `git rm -rf native/mpv` 后以 sha256 已验证的官方树为底，按 name order 用 GNU patch -p1 应用 7 个恢复补丁（与门禁同一调用形态，无 .orig/.rej），得到 905 文件；`git archive 2290e99^ native/mpv` 提取历史树 diff -rq 互证为空（历史树本就含 patch 新增文件，`git ls-tree 2290e99^` 证实）；复跑门禁转绿
- **Files modified:** native/mpv/**（同 Task 1 提交范围）
- **Verification:** `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`（提交前后两次）；与 `2290e99^` 树 905 文件字节互证为空
- **Committed in:** d084027（Task 1 提交，无额外提交）

---

**Total deviations:** 1 auto-fixed（Rule 3 blocking；另有两处措辞级适配：提交消息版本号 0.1.6-pre→0.1.8-pre、UPSTREAM.md Base 段随台账更新——均在计划授权的自由度内，不计为偏差）
**Impact on plan:** 偏差修复是 VENDOR-02 验收门成立的必要条件；构造结果同时满足计划的两个 truth（来源 tarball 校验 + 门禁绿），未引入任何计划外文件或行为。

## Issues Encountered

- **计划内验证顺序注记**：Task 2 的 verify 第 2/3 条计数把 `native/tests` 与 packages 合并统计，而 tests 改名属 Task 3——两个计数在 Task 3 完成后于计划级复验为 0/0（36748ef 基线注记测的就是全树终态）。包内独立计数在 Task 2 提交前已单独为 0。
- **`stream_cb.h` 不在插件 include 目录**（仅 5 个头文件，从未 vendor 过它）：计划「三不动」中的该项零改动自动满足；PATTERNS 的「byte-identical between eras」与本仓实际一致，已在 UPSTREAM.md 证据行如实记录。
- 其余：无。门禁首跑失败已按偏差 #1 解决。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **23-03（CI 层证明）**：本地静态层已就绪——PATCH-DRIFT 绿、fixture '2.6'、六目标矩阵可跑；`render_vk_smoke_drm` 的 DRM 注册已在恢复的 0004 内，按 PATTERNS/ARCHITECTURE 要求在 Linux/macOS CI 复跑即可
- **23-04**：UPSTREAM.md 已留「give-back delta：见 23-04 补充」占位行；bundle 重新 pin（D-01 预发布形态）所需的 vendor 基座就绪
- **Phase 24 LCYC 基线重验**：golden fixtures 与冻结面零改动，重验从零差异基线出发
- **关注点**：CHANGELOG.md 的 0.1.5 条目与 UPSTREAM.md 的 2026-11-24 节仍描述 master-era 状态（历史记录，保留）；如需面向用户的 release notes 更新，属 23-04/28 的发布流程

## Self-Check: PASSED

- 7/7 key files found on disk (SUMMARY, UPSTREAM.md, MPV_VERSION, render_vk.h, bindings.dart, renderer_harness.h, native-verify.yml)
- 3/3 task commits are ancestors of HEAD (d084027, 73ffbb9, 9299dd7)
- commits measured: `git rev-list --count 70f1356..HEAD` = 3; plan_head_before/plan_head_after recorded in frontmatter
- All plan `<verification>` bullets re-run post-commit: PATCH-DRIFT OK base=b0841e8c… patches=7; client.h/include-dir vs 2290e99^ empty; gl/d3d11 untouched; residue counts 0/0 (source+tests); fixture '2.6' in d084027; native/tests vs c51ab53^ empty; api_freeze_test All tests passed

---
*Phase: 23-vendor*
*Completed: 2026-11-29*
