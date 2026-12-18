---
phase: 23-vendor
verified: 2026-11-30T08:00:18Z
status: passed
score: 7/7 must-haves verified
covered_files: [".github/workflows/native-verify.yml", ".github/workflows/release.yml", ".planning/phases/23-vendor/23-01-PLAN.md", ".planning/phases/23-vendor/23-01-SUMMARY.md", ".planning/phases/23-vendor/23-02-PLAN.md", ".planning/phases/23-vendor/23-02-SUMMARY.md", ".planning/phases/23-vendor/23-03-PLAN.md", ".planning/phases/23-vendor/23-03-SUMMARY.md", ".planning/phases/23-vendor/23-04-PLAN.md", ".planning/phases/23-vendor/23-04-SUMMARY.md", "example/integration_test/real_file_switch_test.dart", "native/mpv/MPV_VERSION", "native/patches/0001-vo_libmpv-add-vulkan-render-backend.patch", "native/patches/0004-libmpv-gpu-next-render-backend-and-renderer-report.patch", "native/patches/UPSTREAM.md", "native/tests/render_d3d11_smoke.c", "native/tests/render_gl_smoke.c", "native/tests/render_vk_smoke.c", "native/tests/renderer_harness.h", "native/tests/video_renderer_bind_test.cc", "native/tests/video_renderer_chain_test.cc", "native/tests/video_renderer_drm_params_test.cc", "native/tests/video_renderer_fault_test.cc", "native/tests/video_renderer_linux_chain_test.cc", "native/tests/video_renderer_swap_test.cc", "packages/mpv_kit/lib/src/ffi/bindings.dart", "packages/mpv_kit/lib/src/generated/catalog.dart", "packages/mpv_kit/lib/src/generated/options.dart", "packages/mpv_kit_libs/lib/src/bundles.dart", "packages/mpv_kit_video/linux/opengl_backend.cc", "packages/mpv_kit_video/src/include/mpv/client.h", "packages/mpv_kit_video/src/include/mpv/render.h", "packages/mpv_kit_video/src/include/mpv/render_vk.h", "packages/mpv_kit_video/src/video_renderer.cc", "packages/mpv_kit_video/src/vulkan_backend.cc", "packages/mpv_kit_video/windows/d3d11_backend.cpp"]
covered_digest: "v4:sha256:c733c40ccf4c22314448f511ed6a58a8af3786d219dda46eeef93709044954e0"
behavior_unverified: 0
overrides_applied: 0
---

# Phase 23: VENDOR 换基座 Verification Report

**Phase Goal:** vendored mpv 整树换回官方 v0.42.0 正式版（本地源码经官方 tarball sha256 校验），补丁集恢复为 0.42 时代 7 补丁，renderer 选择回到 0.42 私有参数语义，PATCH-DRIFT 字节级门禁恢复绿，六目标 CI 全绿并重新 pin bundle——v0.1.8 所有后续工作都落在这个基座上。并行轨道（RESZ-01）：GitHub Actions 日志 ~2027-01 过期，证据抢救在本阶段开始时同步执行。
**Verified:** 2026-11-30T08:00:18Z
**Status:** passed
**Re-verification:** No — initial verification
**Verification method:** 独立取证——所有关键门禁由本验证器自行重跑（check_patches.sh、api_freeze_test、bundle_test、pin_bundles --check、gen_catalog 确定性双跑、gh API CI/release 复核），不采信 SUMMARY 叙述。

## Goal Achievement

### Observable Truths

| # | Truth（按 requirement ID 键控） | Status | Evidence |
|---|-------|--------|----------|
| 1 | **VENDOR-01**: native/mpv 整树 == 官方 v0.42.0，来源经 tarball sha256 校验并记入 UPSTREAM.md | ✓ VERIFIED | `cat native/mpv/MPV_VERSION` = bare `0.42.0`；UPSTREAM.md:49/:215 记录 sha256 `bcfebbfa…70dd` 与复制源结论（Downloads 副本 plain diff -rq 为空）；UPSTREAM.md:51 记录字节互证；CI `patch-drift` job success |
| 2 | **VENDOR-02**: 7 补丁字节级恢复 + PATCH-DRIFT 门禁绿（0001/0004 ← 2290e99^、0008 删、其余五补丁不动） | ✓ VERIFIED | 本验证器重跑 `bash tools/check_patches.sh`（网络侧重放）→ 末行逐字符 `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`；`git diff --exit-code 2290e99^ -- native/patches/0001*.patch native/patches/0004*.patch` 为空；0008 不被跟踪（ls-files=0）；整 patches 目录相对 2290e99^ 的 diff 仅 UPSTREAM.md（五补丁字节不动） |
| 3 | **VENDOR-03**: renderer 选择回到 0.42 私有参数语义；冻结面零改动 | ✓ VERIFIED | render_vk.h:79 `MPV_RENDER_PARAM_VULKAN_RENDERER (0x6d6b0003)`；vulkan_backend.cc:518、d3d11_backend.cpp:244、video_renderer.cc:15（get_info 上报）均用私有参数；opengl_backend.cc 两个 params[] 数组无任何 renderer 参数（0.42 无参数形态）；`MPV_RENDER_PARAM_RENDERER/ACTIVE_RENDERER` 在 packages 源码 + native/tests 计数 0；include/mpv/ 目录 + 三 glue 文件相对 2290e99^ diff 为空；video_renderer.cc diff 内 RENDER token 0（仅剩 alloc instrumentation）；video_renderer.h 差异仅为 alloc 计时字段（count/last_us/max_us/total_us） |
| 4 | **VENDOR-04**: CI fixture '2.6' 与 vendor 替换同一提交；FFI 符号面证据落盘 | ✓ VERIFIED | native-verify.yml:400 `MPV_KIT_EXPECT_LIBMPV_API: '2.6'`（workflow 内 '2.7' 计数 0）；`git show d084027 --name-only` 同时含 native/mpv 树、0001/0004/0008、UPSTREAM.md、native-verify.yml（同提交 D-03 成立）；bindings.dart `static const renderer` 计数 0、枚举以 `d3d11Fbo = 22` 收尾（:212）、`MpvRenderApiType.vulkan` 保留；UPSTREAM.md:81 记录 54 FFI 符号零变化证据；消费方 real_plugin_test.dart:171 读 env（链接活） |
| 5 | **VENDOR-05**: catalog/options 对 0.42.0 再生成且 diff 审查记录在案；UPSTREAM.md 降级给出面；API-freeze 零变化 | ✓ VERIFIED | 本验证器重跑 gen_catalog + dart format：前后 sha256 相同（`7cb43128…`）、`git status` 对 catalog.dart 零输出——再生成是字节级 no-op（VD-5 正证）；options.dart 首 stamp `…option table of libmpv mpv v0.42.0 — do not edit.`、`v0.41.0-689` 计数 0、817 个 static const 条目；UPSTREAM.md give-back 段（:122-131 引用旧树 interface-changes.rst 0.43.0 空节原文 + 结论行）；本验证器重跑 `dart test test/api_freeze_test.dart` → All tests passed；`dart analyze` 两生成物 → No issues found |
| 6 | **VENDOR-06**: 六目标 CI 全绿（严格同 sha）+ 预发布 release + bundle 工具化重钉 | ✓ VERIFIED | gh API 独立复核：native-verify 46274888288 / flutter-plugin 46274891685 / macos-route 46274895170 全部 `conclusion=success` 且 `headSha=8a5143ecee0744e0c685eecb6470671822bb620c`（严格同 sha，8a5143e 含全部三个 vendor 提交——merge-base --is-ancestor 通过）；native-verify 全 job 绿（含 `sanitizers: success`、`patch-drift: success`、六目标 integration-test）；日志 `BACKEND-MATRIX-SUMMARY` macos 2/2、windows 3/3、linux 3/3（8/8 格，reason 首 token 断言为真实断言）；release 流水线 run 46348453507 success @4e1bff7；`gh release view v0.1.6-pre` → isPrerelease=true、恰好 8 资产（6×libmpv-*.tar.gz + SHA256SUMS + sources-v0.1.6-pre.tar.gz）；tag v0.1.6-pre → 4e1bff7，该提交的 release.yml 含 `--prerelease`（D-01 前置姿态成立）；本验证器重跑 `dart run tools/pin_bundles.dart --check`（对线上 release SHA256SUMS 的 e2e 校验）→ `PINS OK tag=v0.1.6-pre targets=6`、`dart test test/bundle_test.dart` → 27 tests passed |
| 7 | **RESZ-01**: 证据归档完成（日志过期前）、逐条 identity ≠ provenance 限定、零产品代码改动 | ✓ VERIFIED | `.planning/research/resz-evidence/` 12 文件全部存在且非空（3×run log ~1.6MB + 3×json、recipe pin 213KB、purged-404 transcript、binary-identity.txt、binary-version-strings.txt、dirty-baseline.txt、README.md）；README 索引含逐条 source/tier/hash 锚点/限定、`37941083740` 命中 7 次、溯源修正段锚定 fd9265a905 全 SHA `fd9265a9058d…209e` @ run-37921161855.log:877 / daily:878；两份日志 `fd9265a905` 实测命中 351/353；binary-identity.txt:11 记录精确 sha256 `b9eef8b7…99e8`；抓取于 2026-11-29，距 ~2027-01 过期约 5 周；`git status --porcelain --untracked-files=no` 与 dirty-baseline.txt 逐行 diff 为空（当前脏集 == 执行起点 20 文件基线，零新增脏文件） |

**Score:** 7/7 truths verified (0 present, behavior-unverified)

### 溯源修正说明

plan pin 的 run `37941083740` 实际构建 mpv `06ee185d3f`，fd9265a905 的真实构建 run 是 `37921161855`（11:01Z 首发release）与 `37927355727`（12:01Z Daily）——执行器发现后一并归档三份日志并修正 README 溯源段。该修正使 SC5 的核心意图（保住 fd9265a905 的会消失证据层）**真正达成**而非字面满足，属超额交付，不计偏差。

### Observations（不影响判定的证据层注记）

1. **Phase-gate CI 的 bundle vintage**：三 workflow 的门禁 run（@8a5143e）中，integration-test 矩阵消费的是当时仍 pin 的 v0.1.5 bundle——日志行实证：`"libmpvApi":"2.7","mpvVersion":"mpv vv0.42.0-228-g35efcf53d"`。即 reason 首 token 断言是在「0.42 语义插件 × 2.7 master-snapshot dylib」组合上通过的（私有参数槽位 `0x6d6b0003` 两 era 相同，插件侧行为已被证明）。**真实 2.6 dylib 上的运行时重验按 ROADMAP 设计属 Phase 24**（"在重基后的 bundle 上……reason 语法字节级重现……整个降级的验收门"），非本阶段契约缺口。v0.1.6-pre 的 2.6 dylib 在本阶段已被证明的事实：六目标构建成功（release run @4e1bff7）、DLL 内嵌版本串 `mpv v0.42.0`（本验证器对 .planning/tmp/23-04-extract/lib/libmpv-2.dll 的 grep -a 实测命中）、gen_options 以其生成选项表。
2. **门禁 sha 之后的提交**：8a5143e 之后落链 5 个提交（release.yml、bundle pin、23-03 docs、options.dart、UPSTREAM.md ledger），均不触碰 native/插件源码；options.dart 与 bundles.dart 的契约由本验证器在最终态本地复跑（analyze / api_freeze_test / bundle_test / PINS OK）覆盖；六目标 native 构建额外由 release run @4e1bff7 证明。
3. **文档性参数名残留**：`MPV_RENDER_PARAM_ACTIVE_RENDERER` 在 packages 树内的唯一命中是 bundles.dart:14 的 vintage doc 注释（负空间记录「该改名已消失」，与 23-02 已接受的 CHANGELOG 历史记录同类，非源码使用）；grep 命中的 `rendererOverrideVariable`（video_controller.dart:164）是插件自有 env 变量 `MPV_KIT_VIDEO_RENDERER`（ADR 0004 公共面，先于本阶段存在），非 mpv 参数。
4. **Code review 处置**：23-REVIEW.md 0 BLOCKER / 2 WARNING / 3 INFO 全部 open advisory（WR-01 台账归属笔误、WR-02 CHANGELOG 条目归 Phase 28、IN-01..03 既有权衡/生成器口径）——与本验证的独立发现一致，均不阻塞目标。
5. **上游 vendor 树内容**：native/mpv 905 文件是上游 v0.42.0 + 7 补丁的字节级产物（门禁证明），树内上游自带的 TODO/FIXME 属上游代码内容，不按本阶段债务扫描归类。

### Required Artifacts

| Artifact | Expected | Status | Details |
| -------- | -------- | ------ | ------- |
| `native/mpv`（整树） | 官方 0.42.0 vendor 基座 | ✓ VERIFIED | MPV_VERSION=bare 0.42.0；905 文件入 git；base+7 patches 字节恒等（门禁重跑绿） |
| `native/patches/0001/0004` | 2290e99^ 字节恢复 | ✓ VERIFIED | git diff --exit-code 2290e99^ 为空 |
| `native/patches/0008`（删除） | 不再被跟踪 | ✓ VERIFIED | git ls-files 计数 0；删除理由在 UPSTREAM.md:43 |
| `native/patches/UPSTREAM.md` | reverse-rebase 台账 + give-back | ✓ VERIFIED | per-patch 表、sha256 校验、门禁输出、0008 理由、54 符号证据、give-back 段（:122-131）齐全 |
| `packages/mpv_kit_video/src/include/mpv/{client.h,render.h,render_vk.h}` | 0.42-era 头文件面 | ✓ VERIFIED | 整目录相对 2290e99^ diff 空；render_vk.h:79 私有参数 |
| `packages/mpv_kit_video/src/{vulkan_backend.cc,video_renderer.cc}` + windows/d3d11 + linux/opengl | 0.42 语义 glue | ✓ VERIFIED | 三文件 vs 2290e99^ 空；opengl 无参数形态；video_renderer.cc 仅 alloc instrumentation |
| `packages/mpv_kit/lib/src/ffi/bindings.dart` | 0.42-era 参数常量表 | ✓ VERIFIED | d3d11Fbo=22 收尾、无 23 号参数、vulkan api-type 保留 |
| `native/tests/` 10 文件 | c51ab53^ 字节恢复 | ✓ VERIFIED | git diff --exit-code c51ab53^ -- native/tests/ 为空（含 golden/ 9 fixtures 零改动） |
| `.github/workflows/native-verify.yml` | fixture '2.6' | ✓ VERIFIED | :400 = '2.6'；'2.7' 计数 0；与树同提交 d084027 |
| `.github/workflows/release.yml` | --prerelease + 0.42 vintage notes | ✓ VERIFIED | :419 `--prerelease`；:398-401 SHA256SUMS/MANIFEST 自证未动；tag 指向提交内含该标志 |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | v0.1.6-pre pin（工具生成） | ✓ VERIFIED | bundleTag='v0.1.6-pre'、6×64-hex sha；PINS OK e2e；bundle_test 27 绿 |
| `packages/mpv_kit/lib/src/generated/{catalog,options}.dart` | 0.42.0 再生成 | ✓ VERIFIED | catalog 字节级 no-op（本验证器复现）；options stamp 0.42.0、817 条目 |
| `.planning/research/resz-evidence/`（12 文件） | RESZ-01 证据归档 | ✓ VERIFIED | 全部存在非空、README 索引 + 溯源修正 + 限定齐全 |

### Key Link Verification

| From | To | Via | Status | Details |
| ---- | -- | --- | ------ | ------- |
| `native/mpv/MPV_VERSION` | `tools/check_patches.sh` | base 解析 release 分支（:25-27 bare → v0.42.0） | ✓ WIRED | 本验证器重跑门禁，base 解析为 b0841e8c…（tag fetch 成功） |
| `.github/workflows/native-verify.yml` | `example/integration_test/real_plugin_test.dart` | env `MPV_KIT_EXPECT_LIBMPV_API` 读取（:171） | ✓ WIRED | 消费方代码在案；CI integration-test job 以 fixture 跑真实插件断言（绿） |
| `packages/mpv_kit_video/src/vulkan_backend.cc` | `native/patches/0004…patch` | 私有参数由补丁 0004 的 vo_libmpv 侧读取/应答 | ✓ WIRED | CI reason 上报 `vulkan (gpu-next) on …` 首 token 断言通过（矩阵 8/8）——选择+上报链路端到端活 |
| `.github/workflows/release.yml` | `packages/mpv_kit_libs/lib/src/bundles.dart` | release SHA256SUMS → pin_bundles.dart 重写 | ✓ WIRED | PINS OK（--check 下载线上 SHA256SUMS 比对成功，e2e） |
| `bundles.dart` | `packages/mpv_kit_libs/test/bundle_test.dart` | pin 新鲜度/完整性断言 | ✓ WIRED | 27 tests passed（本验证器重跑） |
| `native/mpv/DOCS/man` | `generated/catalog.dart` | gen_catalog.dart 纯文档变换 | ✓ WIRED | 本验证器复现：gen+format 前后 sha256 相同、树零 diff（零漂移重跑字节一致） |
| v0.1.6-pre libmpv-2.dll | `generated/options.dart` | MPV_KIT_LIBMPV_PATH → gen_options 盖版本戳 | ✓ WIRED | stamp `libmpv mpv v0.42.0`；DLL vintage 本验证器 grep -a 实测 `mpv v0.42.0` 命中 |

### Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
| -------- | ------------- | ------ | ------------------ | ------ |
| options.dart | 选项表 + stamp | 真实 v0.1.6-pre 0.42.0 DLL 运行时查询 | Yes（817 条目，sha256-verified 资产解包） | ✓ FLOWING |
| bundles.dart | 六目标 sha256 | 线上 release SHA256SUMS（--check 实际下载比对） | Yes | ✓ FLOWING |
| catalog.dart | 属性/命令目录 | 换基后 native/mpv/DOCS/man | Yes（字节级 no-op 即最硬的等价证明） | ✓ FLOWING |
| CI reason 断言 | reason 首 token | 强制后端矩阵 + 真实 dylib 渲染 | Yes（日志带完整 reason 字符串） | ✓ FLOWING |

本阶段无 UI 渲染面，无 HOLLOW_PROP/STATIC 断链形态。

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
| -------- | ------- | ------ | ------ |
| PATCH-DRIFT 字节级门禁 | `bash tools/check_patches.sh`（网络重放） | `PATCH-DRIFT OK base=b0841e8c4d156b8403dc1876c4cbd9011eb583f3 patches=7`, exit 0 | ✓ PASS |
| API 反射冻结 | `dart test test/api_freeze_test.dart`（packages/mpv_kit） | All tests passed! | ✓ PASS |
| bundle pin 新鲜度（e2e） | `dart run tools/pin_bundles.dart --check` | `PINS OK tag=v0.1.6-pre targets=6`, exit 0 | ✓ PASS |
| bundle 数据完整性 | `dart test test/bundle_test.dart` | 27 tests passed | ✓ PASS |
| 生成物确定性（零漂移重跑） | gen_catalog + dart format 前后 sha256 | `7cb43128…` == `7cb43128…`，git status 零输出 | ✓ PASS |
| 生成物语法面 | `dart analyze catalog.dart options.dart` | No issues found! | ✓ PASS |
| 六目标 CI 结论（gh API） | `gh run view 46274888288/46274891685/46274895170` | 三 run success @同 sha 8a5143e；native-verify 全 job 绿含 sanitizers | ✓ PASS |
| 强制后端矩阵 reason 首 token | `gh run view 46274888288 --log \| grep BACKEND-MATRIX-SUMMARY` | macos 2/2、windows 3/3、linux 3/3（8/8 格） | ✓ PASS |
| 预发布姿态与资产（gh API） | `gh release view v0.1.6-pre` | isPrerelease=true、恰好 8 资产、名字逐一匹配 | ✓ PASS |
| DLL vintage 真实性 | `grep -ac "mpv v0.42.0" .planning/tmp/23-04-extract/lib/libmpv-2.dll` | 命中 1 | ✓ PASS |

### Probe Execution

| Probe | Command | Result | Status |
| ----- | ------- | ------ | ------ |
| （无） | find scripts -path '*/tests/probe-*.sh' | 无 probe 声明或存在；PLAN 未声明 probe | SKIPPED（无 probe） |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
| ----------- | ---------- | ----------- | ------ | -------- |
| VENDOR-01 | 23-02 | 整树换官方 0.42.0 + tarball sha256 校验 | ✓ SATISFIED | Truth #1；UPSTREAM.md:49/:215 |
| VENDOR-02 | 23-02 | 0.42-era 7 补丁恢复 + PATCH-DRIFT 绿 | ✓ SATISFIED | Truth #2；门禁本验证器重跑绿 |
| VENDOR-03 | 23-02 | renderer 私有参数语义回退 + ADR0004/枚举不变 | ✓ SATISFIED | Truth #3；三调用点 + opengl 无参数 + 冻结面 diff 空 |
| VENDOR-04 | 23-02 | fixture 2.6 同提交翻转 + 54 FFI 符号证据 | ✓ SATISFIED | Truth #4；d084027 同提交实证 |
| VENDOR-05 | 23-04 | 目录对 0.42.0 再生成 + diff 审查 + give-back + freeze | ✓ SATISFIED | Truth #5；817 条目 + give-back 段 + freeze 绿 |
| VENDOR-06 | 23-03 | 六目标 CI 全绿 + 预发布 + bundle 重 pin | ✓ SATISFIED | Truth #6；三 run 同 sha 绿 + 8 资产 + PINS OK |
| RESZ-01 | 23-01 | 证据抢救归档（时间盒）+ 零产品代码改动 | ✓ SATISFIED | Truth #7；12 文件 + 溯源修正 + 脏差量为零 |

**Orphaned requirements:** 无——REQUIREMENTS.md traceability 表映射到 Phase 23 的恰好 7 项（VENDOR-01..06、RESZ-01），全部被 plan `requirements` 字段认领；REQUIREMENTS.md:87-93 七项均标 Complete，与本验证结论一致。

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
| ---- | ---- | ------- | -------- | ------ |
| （无） | — | 阶段撰写/修改文件 TBD/FIXME/XXX/TODO/HACK/PLACEHOLDER 扫描 | — | 零命中（vendor 树内上游自带标记按上游内容归类，见 Observations #5） |
| packages/mpv_kit/lib/src/generated/options.dart | 826 | "placeholders" 字样 | ℹ️ Info | 上游 mpv 选项文档文本（路径展开功能描述），非 stub |
| packages/mpv_kit_libs/lib/src/bundles.dart | 14 | master-era 参数名出现于 doc 注释 | ℹ️ Info | 负空间 vintage 记录（描述该参数已消失），非源码使用；与已接受的 CHANGELOG 历史记录同类 |

### Human Verification Required

无未决项。所有 truths 均有确定性门禁或 hosted-CI 事实背书，且由本验证器独立重跑/复核。

备查——执行中已完成的授权门（非本验证的未决项，记录于 23-03-SUMMARY Authorization Trail）：push-green-only 推送授权、fix-now lint 修复授权、发布 tag 推迟决定（2026-11-30 用户裁定）与standing authorization 下的最终推送、D-01 机器门（tag 指向含 --prerelease 的提交）推送前复核。零 UI 表面（ui-review 跳过已在案）；`workflow.human_verify_mode` 下无 `<verify><human-check>` 形态的延期项需要收割。

### Gaps Summary

无阻断性缺口。阶段目标全部达成于代码库事实：官方 0.42.0 基座入 git 且门禁绿（本验证器网络重放复跑）、7 补丁字节级成立、renderer 0.42 私有参数语义恢复且 CI 矩阵 8/8 格 reason 首 token 真实断言、fixture 同提交翻转、生成物 provenance 与发行库一致（e2e pin 校验）、预发布 v0.1.6-pre 姿态正确（isPrerelease=true、8 资产、tag 指向含 --prerelease 的提交）、RESZ-01 证据在过期前约 5 周锁定且溯源修正超额交付。证据层注记（CI bundle vintage → Phase 24 重验、门禁 sha 后 5 个非 native 提交、文档性参数名残留）见 Observations，均为 ROADMAP 已设计或已记录的权衡，不构成 must-have 缺口。

---

_Verified: 2026-11-30T08:00:18Z_
_Verifier: Claude (gsd-verifier)_
