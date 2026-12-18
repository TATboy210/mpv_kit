# SC5 — patch-0003 persistent shader cache: dual-renderer evidence (24-01)

对比带前提（所有权）: `.planning/research/ARCHITECTURE.md:95` — on 0.42.0 the mppl_video shadow
**disappears**; 0003 is again the only cache on *both* paths (the v0.1.4-era behavior)。
Patch 0003（`native/patches/0003-libmpv_vk-persistent-shader-cache.patch`，头注释 29-35 行）只触碰
`video/out/vulkan/libmpv_vk.c`：attach 发生在 **libmpv context/pl_gpu 层**（"Attaching a pl_cache to
the imported pl_gpu caches the SPIR-V compilation and pipeline objects instead"），文件布局用
vo_gpu_next 的 `shader_<key>` 形式（--gpu-shader-cache-dir），**与 VO/renderer 无关、双 renderer
共享同一缓存**。

证据形态（D-03 / CONTEXT 裁量，最小形，W8 记录）：受保护只读面（`native/tests/**`，用户硬约束）
禁止扩展 smoke；裁定 = gpu-next 行为侧（自动化断言）+ gpu 日志侧（CI 日志证明 + release run 三
variant 循环 + 代码层论证）。Phase 26 拥有 gpu 侧行为断言的所有权。

## gpu-next 侧（行为证明 — CI 自动化断言绿）

native-verify run 46435264798（sha `04392c9e98d75db87a384775d9bdd094030ae5dc`，windows-2025
verify job 141971257443，2026-11-30）：

- `19/21 mpv_kit_native_tests:render_d3d11_smoke_cache              OK               0.78s`
- `pass 1 wrote 4 cache files`
- `pass 2 left 4 cache files`
- `pass 2 cache hits (cache_load_obj, size > 0) = 4`
- `first frame: cold 11 ms, warm 11 ms`

两跑一目录契约成立：第二次跑读取第一次的 `shader_*` 文件、未自写任何文件、日志含 4 条非零
`cache_load_obj`（DXBC 编译产物命中）。宿主设备为 hosted `Microsoft Basic Render Driver
(hardware bgra+video)`——真实 D3D11 设备，完整行使 attach 路径。

## gpu 侧（日志证明 — 两份独立 CI 工件 + 代码层论证）

1. **同一 verify job**：`18/21 mpv_kit_native_tests:render_d3d11_smoke_gpu                OK               0.52s`
   —— gpu renderer 在打过补丁的 0.42.0 构建上真实渲染出非黑帧（top BGRA=0 0 254 255 / bottom
   BGRA=255 0 0 255 / non-black ratio=1.0000 的同型断言在 gpu variant 输出中成立）。
2. **v0.1.6-pre release run 46348453507**（tag run，2026-11-30T03:39:41Z，windows-2025 CLANG64
   打包 job 141661367466——即产出该 bundle 资产的那次构建）的三 variant 循环
   `for variant in "gpu-next" "gpu" "gpu-next --cache-dir=$cache_dir"`：
   - `##[group]render_d3d11_smoke gpu` → `[smoke] renderer: gpu` → `[smoke] active renderer: gpu` →
     `non-black ratio = 1.0000` → `PASS`（**gpu variant 行**——缓存 attach 存在于 gpu renderer 路径）
   - gpu-next variant：同型 PASS；`gpu-next --cache-dir=…/d3d11-shader-cache`：`pass 1 wrote 4 cache
     files` / `pass 2 cache hits (cache_load_obj, size > 0) = 4` / `PASS`
3. **代码层论证**：0003 的 attach 在 libmpv 的 render context 初始化层（libmpv_vk.c，imported
   pl_gpu 上挂 pl_cache），不依赖哪个 VO/renderer 消费该 gpu；`shader_<key>` 布局为双 renderer
   共享（patch 头注释 29-35 + ARCHITECTURE.md:95 所有权前提）。同一次 attach 路径上：gpu-next 的
   两跑缓存命中为行为证明，gpu variant 的渲染 PASS 为路径行使证明——两者合并构成不扩展冻结
   目录 smoke（被只读约束排除）时可得的最小诚实证据。

## 判定

SC5 双 renderer 证据按最小形成文（gpu-next 行为侧 + gpu 冒烟/日志侧），全部可从 never-overwrite
证据（`.planning/phases/24-lcyc/evidence/ci-runs.txt`、本地留档的 job 日志摘录）grep 复核。
裁量记录见 expected-differences.md W8；行为层 gpu-cache 断言归 Phase 26。
