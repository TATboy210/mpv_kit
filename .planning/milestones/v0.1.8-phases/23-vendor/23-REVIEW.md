---
phase: 23-vendor
reviewed: 2026-11-30T00:00:00Z
depth: standard
files_reviewed: 27
files_reviewed_list:
  - .github/workflows/native-verify.yml
  - .github/workflows/release.yml
  - example/integration_test/real_file_switch_test.dart
  - native/patches/0001-vo_libmpv-add-vulkan-render-backend.patch
  - native/patches/0004-libmpv-gpu-next-render-backend-and-renderer-report.patch
  - native/patches/0008-vendor-integration-fixes.patch
  - native/patches/UPSTREAM.md
  - native/tests/render_d3d11_smoke.c
  - native/tests/render_gl_smoke.c
  - native/tests/render_vk_smoke.c
  - native/tests/renderer_harness.h
  - native/tests/video_renderer_bind_test.cc
  - native/tests/video_renderer_chain_test.cc
  - native/tests/video_renderer_drm_params_test.cc
  - native/tests/video_renderer_fault_test.cc
  - native/tests/video_renderer_linux_chain_test.cc
  - native/tests/video_renderer_swap_test.cc
  - packages/mpv_kit/lib/src/ffi/bindings.dart
  - packages/mpv_kit/lib/src/generated/options.dart
  - packages/mpv_kit/lib/src/generated/catalog.dart
  - packages/mpv_kit_libs/lib/src/bundles.dart
  - packages/mpv_kit_video/linux/opengl_backend.cc
  - packages/mpv_kit_video/src/include/mpv/client.h
  - packages/mpv_kit_video/src/include/mpv/render.h
  - packages/mpv_kit_video/src/include/mpv/render_vk.h
  - packages/mpv_kit_video/src/video_renderer.cc
  - packages/mpv_kit_video/src/vulkan_backend.cc
  - packages/mpv_kit_video/windows/d3d11_backend.cpp
findings:
  critical: 0
  warning: 2
  info: 3
  total: 5
  necessity: 0
status: issues_found
---

# Phase 23: Code Review Report (VENDOR 换基座)

**Reviewed:** 2026-11-30T00:00:00Z
**Depth:** standard
**Files Reviewed:** 27
**Status:** issues_found

## Summary

对 Phase 23（回退基座到官方 mpv v0.42.0）在 `23c49f7..HEAD` 区间的 27 个项目侧变更文件做了 standard 深度审查；按任务约束完全排除了 vendored 上游树（`native/mpv/**`，仅作为正确性基准读取，不作为审查对象）。审查期间 code-review-graph MCP 工具在本会话不可用，全部结论基于 git diff 与源码逐文件核对。

**核心正确性锚点全部验证通过（无 BLOCKER）：**

1. **渲染器参数回退完整且一致。** `vulkan_backend.cc:518` 与 `windows/d3d11_backend.cpp:244` 的创建期选择、`video_renderer.cc:15` 的 `render_context_get_info` 报告均回到 `MPV_RENDER_PARAM_VULKAN_RENDERER`；私有值 `0x6d6b0003` 与 vendored `native/mpv/include/mpv/render_vk.h:79` 及消费点（`vo_libmpv.c:491`、`vo_gpu_next.c:3167`）一致。插件 `src/include/mpv/` 下 5 个头文件与 vendored 0.42.0 副本 byte 级一致（`diff` 为空）。
2. **vulkan/gpu 回退链可达。** vendored `vo_gpu_next.c` 对 `VULKAN_RENDERER="gpu"` 主动返回 `MPV_ERROR_NOT_IMPLEMENTED`（交由 `render_backend_gpu`），`render_backends[]`（`vo_libmpv.c:120-126`）按 gpu-next→gpu→sw 顺序尝试；`render_backend_gpu`（`gpu/libmpv_gpu.c:47-95`）接受 vulkan/d3d11/gl 三种 API 且安全忽略私有参数（`native_resource_map` 按索引过滤，`0x6d6b0003` 越界跳过）。`LinuxBackendCandidates`（vulkan/gpu-next → opengl/gpu → vulkan/gpu → sw）与 `kWindowsApiOrder={"vulkan","d3d11"}`（d3d11_interop.cpp:25）保持 Vulkan-first（D3D-08 决策完好）；`opengl_backend.cc:281` 仍拒绝非 `"gpu"` 请求，删除 GL 路径的渲染器参数是 0.42 语义下的正确形态（GL API 只有 gpu 渲染器，无需参数）。
3. **回退是"还原"而非"重移植"**：8 个插件源/头文件（vulkan_backend.cc、d3d11_backend.cpp、opengl_backend.cc、client.h、render.h、render_gl.h、render_d3d11.h、render_vk.h）与已验证的 0.42 时代状态 `2290e99^` byte 级一致（diff 全空）；`video_renderer.cc` 相对 `2290e99^` 的唯一差异是 RecordAlloc 计时埋点；`bindings.dart` 相对 `2290e99^` 的唯一差异是文档中声明保留的 `MpvRenderApiType.vulkan` 新增。
4. **测试重命名零漂移**：`git diff c51ab53^..HEAD -- native/tests` 为空——10 个测试文件回到 0.42 时代形态，与提交 c51ab53（0.43-dev 迁移）的父状态逐字节相同；golden 测试未触碰。
5. **补丁账本与目录一致**：`native/patches/` 恰 7 个补丁（0001-0004、0006、0007、0012），0008 已删；0001/0004 与 `2290e99^` byte 级相同（"byte-restored" 属实）；0004 为 24 hunks/4 文件，与账本描述一致；0002/0003/0006/0007/0012 跨时代 byte 相同；`tools/check_patches.sh:24-27` 能解析 release 形态 `MPV_VERSION`（0.42.0→v0.42.0）。
6. **CI 夹具与发布门**：`native-verify.yml:400` 期望 `2.6`，消费方（`real_plugin_test.dart:171-176`）做字符串比对，语义正确；`release.yml:419` 的 `--prerelease` 符合 D-01。
7. **options.dart 重建可信**：stamp 为 `mpv v0.42.0`，817 个 typed consts；抽样核对新增/删除项与 vendored 源一致（新增 `tone-mapping-*`@vo_gpu_next.c:233-243、`vulkan-display-*`@context_display.c:269-275、`bluray-*`@stream_bluray.c:86-90、`cdda-*`@stream_cdda.c:72、`curl-*`@stream_curl.c:102-118 均存在；删除的 `angle-*`/`opengl-*`/`zimg`/`ytdl`/`load-*`/`js-memory-report`/`sbr-probesize` 在 vendored 树确已移除；`input-gamepad` 等受构建开关 `#if HAVE_SDL2_GAMEPAD` 守卫，符合"bundled mpv"语义）。catalog.dart 未出现在 diff 中，byte 级 no-op 属实。注释计数 833 与 817 consts 的 16 差值系生成器既有行为（旧文件 855/839 同差值），见 IN-03。
8. **bundle pin**：`bundles.dart` 6 个 target 的 sha256 均为 64 位十六进制；`hook/build.dart` 未改动且消费逻辑不变；`api_freeze_test` 只反射 `Mpv`/`Player`，不受 `MpvRenderParamType.renderer` 删除影响。
9. **analyzer 修复无语义变化**：`real_file_switch_test.dart` 删除死代码 `_expectedFit` 与 `dart:math show min`（文件内已无 `min(` 使用），`expected != null` 恒真检查移除后 `matches` 逻辑逐项等价。

本审查读取了 `$HOME/.zcode/gsd-core/references/necessity-review.md` 并按其规则评估：回退后的守卫（`opengl_backend.cc:281` 的 gpu-only 校验、`ActiveRendererName` 的 `info>=0` 回退）防御的都是真实可达状态（请求了错误渲染器；无该扩展的 libmpv），无 necessity 类发现（计数 0）。

另有 2 项 WARNING 与 3 项 INFO，均为文档/流程一致性缺陷，无运行时缺陷。注意：工作树当前有未提交改动（`.gitignore`、`.planning/*`、`example/lib/main.dart`、`example/pubspec.yaml` 等），不在本次 `23c49f7..HEAD` 已提交范围内，未审查。REVIEW.md 位于 `.planning/`（gitignored），staging 预期会跳过，不应也无法提交本文件。

## Critical Issues (BLOCKER)

无。所有正确性锚点（参数回退、回退链可达、D3D-08、ADR-0004 reason grammar、golden 测试未动、公共 Dart API 仅减去已记录的 `MpvRenderParamType.renderer`）均验证通过。

## Warnings

### WR-01: UPSTREAM.md 反向 rebase 账本把 0x6d6b0003 define 错记在补丁 0001 名下

**File:** `native/patches/UPSTREAM.md:37`
**Category:** 文档账本准确性（provenance ledger）
**Issue:** 反向 rebase 表的 0001 行写明 0001 "carrying the private-range `MPV_RENDER_PARAM_VULKAN_RENDERER` (0x6d6b0003) define + doc: one param, two roles"。但该 define 与"一参两角色"文档实际位于补丁 **0004** 的 `render_vk.h` hunk（`0004-...patch:29` 的 `+#define MPV_RENDER_PARAM_VULKAN_RENDERER ((mpv_render_param_type)0x6d6b0003)`）。补丁 0001 新建 `render_vk.h` 时只定义 `MPV_RENDER_PARAM_VULKAN_INIT_PARAMS`(0x6d6b0001) 与 `MPV_RENDER_PARAM_VULKAN_IMAGE`(0x6d6b0002)（0001 patch 第 80-81 行），且全部 7 个补丁中引用该参数名的只有 0004。`grep -rn "MPV_RENDER_PARAM_VULKAN_RENDERER" native/patches/*.patch` 仅命中 0004。这是 provenance 账本的事实性错误：账本存在的目的就是让下一次 rebase 能据此重建补丁集，把 define 归属错到 0001 会误导下一次移植时去改错文件。
**Fix:** 将 0001 行中 "carrying the private-range `MPV_RENDER_PARAM_VULKAN_RENDERER` (0x6d6b0003) define + doc: one param, two roles" 的表述移到 0004 行（或改写为：0001 仅提供 `VULKAN_INIT_PARAMS`/`VULKAN_IMAGE` 私有参数；`VULKAN_RENDERER` define 与文档由 0004 携带）。

### WR-02: 本阶段的 bundle 降级 pin 与公共 Dart API 删减没有任何 CHANGELOG 条目

**File:** `packages/mpv_kit_libs/lib/src/bundles.dart:18`、`packages/mpv_kit/lib/src/ffi/bindings.dart:212`（删除点：原 213-217 行的 `static const renderer = 23`）
**Category:** 项目约束/发布文档一致性
**Issue:** `bindings.dart` 经 `lib/mpv_kit.dart:19` 公开导出，`MpvRenderParamType.renderer` 的删除是公共 API 表面缩减；`bundleTag` 从 `v0.1.5` 改钉 `v0.1.6-pre` 是消费者可见的 bundle 变更（降回 client API 2.6）。项目约束（CLAUDE.md "API" 条）要求 API 变更"需在 CHANGELOG 注明"。但 `23c49f7..HEAD` 区间内三个包的 CHANGELOG 与 pubspec 均零改动（`git log 23c49f7..HEAD -- '**/CHANGELOG.md' '**/pubspec.yaml'` 为空），三个包仍停在 0.1.7，其最新条目描述的还是 v0.1.5/master 快照状态——只读 CHANGELOG 的用户会以为当前 pin 仍是 v0.1.5（mpv master 快照、client API 2.7）。删除目前在 `native/patches/UPSTREAM.md:79-83` 有记录（满足任务锚点），23-02-SUMMARY:210 也把面向用户的 release notes 更新显式推迟到 23-04/28，但 23-04 已实际发出 v0.1.6-pre prerelease，推迟的条目至今不存在。
**Fix:** 在三个包的 CHANGELOG 增加 Unreleased（或下一个版本）条目：mpv_kit 记录 `MpvRenderParamType.renderer` 删除（无 Dart 用户、UPSTREAM.md 详见）与 vendor 基座回到官方 v0.42.0/client API 2.6；mpv_kit_libs 记录 `bundleTag` 改钉 `v0.1.6-pre` 及其 prerelease 性质（D-01，Phase 28 晋升）。若 Phase 28 已计划收录，请在 23-04-SUMMARY 或 STATE 中留下显式回链，避免"已记录"与"将记录"之间出现真空。

## Info

### IN-01: release.yml 的 --prerelease 与硬编码基座文案对所有未来 v* tag 无条件生效

**File:** `.github/workflows/release.yml:416-420`
**Issue:** publish job 的触发条件是 `refs/tags/v*`，`--prerelease` 与 notes 中硬编码的 "official mpv v0.42.0 base, client API 2.6" 对每一个未来 tag 都生效。这是 D-01 的既定临时状态（Phase 28 晋升稳定版），但意味着：(a) Phase 28 晋升时若忘记同时移除 `--prerelease` 与 "Prerelease bundle" 文案，稳定版会被静默发布为 prerelease；(b) 任何后续 vendor 升级（如 Phase 24 换基座）不改这段 notes 就会发布错误描述。另外 tag 名 `v0.1.6-pre` 复用了 pub 已发布过的 0.1.6 版本号（mpv_kit_libs 0.1.6 当时 pin 的是 v0.1.5 bundle），两个命名空间交叉易混淆。
**Fix:** 用 tag 后缀驱动（如 `case "$GITHUB_REF_NAME" in *-pre*|*-rc*) PRERELEASE=--prerelease;; esac`）或 workflow env 声明 prerelease 与基座文案，使晋升稳定版成为改一个输入而非改脚本；并在 CHANGELOG/UPSTREAM.md 中记录 `v0.1.6-pre` 与 pub 0.1.6 的关系（见 WR-02）。

### IN-02: 两个被触碰的 workflow 均无 job 级 timeout-minutes，发布 job 无 concurrency 组（既有问题，非本阶段引入）

**File:** `.github/workflows/release.yml:35,196,282,375`、`.github/workflows/native-verify.yml`（全部 `runs-on:` job）
**Issue:** 按 CI/CD 审查基线核对被触碰文件时发现：两文件 0 处 `timeout-minutes`，0 处 `concurrency`。release.yml 是部署型 workflow（构建六平台产物并 `gh release create` 发布），卡住的 job 会占住 runner 至 6 小时默认上限，两次推送并发完成时旧 run 可能后发布。此问题在 `23c49f7` 之前即存在，本阶段只改了 2 行，不判定为本阶段缺陷，仅作记录。
**Fix:** 给各 job 加 `timeout-minutes`；给 publish job 加 `concurrency: { group: release-${{ github.ref }}, cancel-in-progress: true }`。可放 Phase 24/28 的 CI 顺带项。

### IN-03: options.dart 头注释的选项计数(833)与实际发出的 typed consts(817)不一致（生成器既有行为）

**File:** `packages/mpv_kit/lib/src/generated/options.dart:4`（生成器：`tools/gen_options.dart:49`）
**Issue:** 头注释 `Every option of the bundled mpv (833), typed` 用的是 `names.length`（原始选项表条数），而文件实际发出 817 个 `static const`；旧文件同为 855 注释/839 consts，差值恒为 16，属 `gen_options.dart` 的既有计数口径问题，非本阶段引入。但对 817 这个会写进验收准则的数字，文件头注释自相矛盾容易在下次核对时误报漂移。
**Fix:** `tools/gen_options.dart` 改为统计实际发出的 consts 数写注释（或注释同时给出两个口径），下次重新生成时自然修正。

---

_Reviewed: 2026-11-30T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
_Scope: 23c49f7..HEAD project-side sources only; vendored `native/mpv/**` excluded per phase constraints and used solely as the correctness baseline._
_Findings severity tiers: BLOCKER ≡ Critical (CR-); no BLOCKER found in this review._
