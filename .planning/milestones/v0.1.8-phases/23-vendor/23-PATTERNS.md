# Phase 23: VENDOR 换基座 - Pattern Map

**Mapped:** 2026-11-29
**Files analyzed:** 31 (28 modified/deleted + 1 new directory + 1 deleted patch; native/mpv counted as one tree swap)
**Analogs found:** 30 / 31

Phase 23 is a **reverse rebase**: almost every touched file has an *exact* in-repo analog —
its own pre-`2290e99` version in git history. The dominant pattern is therefore
**restore-from-git**, not write-new-code. Two commits anchor everything:

- `2290e99` — "rebase vendor to master v0.42.0-228" (forward rebase, 2026-11-24). `2290e99^` holds the 0.42-era patch set, `render_vk.h`, and glue files.
- `c51ab53` — "migrate native tests to the 0.43-dev render API" (missed from the rebase commit). `c51ab53^` holds the old-name (`VULKAN_RENDERER`) forms of the 12 native test sources.

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `native/mpv/**` (whole tree incl. `MPV_VERSION`) | vendor (upstream source tree) | batch | current `native/mpv` layout + `tools/check_patches.sh` provenance contract + `UPSTREAM.md` provenance note (:70-80) | role-match |
| `native/patches/0001-vo_libmpv-add-vulkan-render-backend.patch` | config (vendor patch) | batch | `git show 2290e99^:native/patches/0001-...patch` | exact |
| `native/patches/0004-libmpv-gpu-next-render-backend-and-renderer-report.patch` | config (vendor patch) | batch | `git show 2290e99^:native/patches/0004-...patch` | exact |
| `native/patches/0008-vendor-integration-fixes.patch` | config (vendor patch) | batch | **delete** (0.42-era state had no 0008 — `git show 2290e99^:native/patches/` listing) | exact |
| `native/patches/UPSTREAM.md` | docs (rebase ledger) | batch | its own ledger format — the 2026-11-07 reverse-ready section (:82-98) and provenance note (:70-80) | exact |
| `packages/mpv_kit_video/src/include/mpv/client.h` | config (vendored header copy) | batch | official 0.42.0 `include/mpv/client.h` (local `C:/Users/REDACTED/Downloads/mpv-0.42.0/mpv-0.42.0/`) | exact (byte copy) |
| `packages/mpv_kit_video/src/include/mpv/render.h` | config (vendored header copy) | batch | official 0.42.0 `include/mpv/render.h` | exact (byte copy) |
| `packages/mpv_kit_video/src/include/mpv/render_vk.h` | config (patch-owned header copy) | batch | `git show 2290e99^:packages/mpv_kit_video/src/include/mpv/render_vk.h` | exact |
| `packages/mpv_kit_video/src/vulkan_backend.cc` | native glue (backend) | request-response | `git show 2290e99^:` same file — param at **identical line 518** | exact |
| `packages/mpv_kit_video/linux/opengl_backend.cc` | native glue (backend) | request-response | `git show 2290e99^:` same file (0.42-era passes **no** renderer param) | exact |
| `packages/mpv_kit_video/windows/d3d11_backend.cpp` | native glue (backend) | request-response | `git show 2290e99^:` same file — param at **identical line 244** | exact |
| `packages/mpv_kit_video/src/video_renderer.cc` | native glue (report helper) | request-response | `git show 2290e99^:` same file (:3, :15 identical lines) | exact |
| `native/tests/render_vk_smoke.c` | test (native smoke) | verification | `git show c51ab53^:` same file (:311) | exact |
| `native/tests/render_d3d11_smoke.c` | test (native smoke) | verification | `git show c51ab53^:` same file (:43, :269, :283) | exact |
| `native/tests/render_gl_smoke.c` | test (native smoke) | verification | `git show c51ab53^:` same file (:8, :714) | exact |
| `native/tests/renderer_harness.h` | test harness | verification | `git show c51ab53^:` same file (:453, :542) | exact |
| `native/tests/video_renderer_swap_test.cc` | test (unit) | verification | `git show c51ab53^:` same file (:115) | exact |
| `native/tests/video_renderer_chain_test.cc` | test (unit) | verification | `git show c51ab53^:` same file (:111) | exact |
| `native/tests/video_renderer_bind_test.cc` | test (unit) | verification | `git show c51ab53^:` same file (:243) | exact |
| `native/tests/video_renderer_linux_chain_test.cc` | test (unit) | verification | `git show c51ab53^:` same file (:114, :132) | exact |
| `native/tests/video_renderer_fault_test.cc` | test (unit) | verification | `git show c51ab53^:` same file (:218) | exact |
| `native/tests/video_renderer_drm_params_test.cc` | test (unit) | verification | `git show c51ab53^:` same file (:234, :249) | exact |
| `native/tests/video_renderer_golden_vk.cc` | test (golden driver) | verification | current file :317 — prose already uses old name; **verify-only, likely no edit** | exact |
| `.github/workflows/native-verify.yml` | config (CI) | config | itself — single env value flip (:400) | exact (self) |
| `packages/mpv_kit/lib/src/ffi/bindings.dart` | ffi bindings | request-response | itself — doc block (:213-216) **and** constant `static const renderer = 23` (:217) both deleted (2026-11-29 更正: earlier note wrongly said no Dart constant exists — HEAD 实测 bindings.dart:217 有 `static const renderer = 23`，`2290e99^`:207 形态以 `d3d11Fbo = 22` 结尾；:212 的 `d3d11Fbo = 22` 保留) | exact (self) |
| `packages/mpv_kit/lib/src/generated/catalog.dart` | model (generated) | transform (codegen) | `tools/gen_catalog.dart` pipeline; provenance stamp header (:1) | exact (pipeline) |
| `packages/mpv_kit/lib/src/generated/options.dart` | model (generated) | transform (codegen) | `tools/gen_options.dart` pipeline; stamp header (:1-2) | exact (pipeline) |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | config (bundle pin) | config | itself + `tools/pin_bundles.dart` (the rewrite tool) | exact |
| `.github/workflows/release.yml` | config (CI release) | config | itself — "Create release" step (:413-419) needs `--prerelease` for D-01 | exact (self) |
| `.planning/research/resz-evidence/` | docs (evidence archive) | file-I/O (new) | none in repo; stylistic model = `.planning/v0.1.2/` archive layout | **none** |
| `native/tests/golden/*.txt` (9 fixtures) | **CONSTRAINT — read-only** | — | — | — |

---

## Pattern Assignments

### `native/mpv/**` — vendor tree swap (vendor, batch)

**Analog:** current `native/mpv` tree + the provenance contract it must satisfy.

**Provenance contract** — `tools/check_patches.sh:20-31` parses `native/mpv/MPV_VERSION`; after the swap it must contain the **release form** so the gate resolves tag `v0.42.0`:

```bash
base_desc="$(tr -d ' \t\r\n' < "$version_file")"
if [[ "$base_desc" =~ -g([0-9a-f]{7,40})$ ]]; then
  base_ref="${BASH_REMATCH[1]}"
elif [[ "$base_desc" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  # Release tags commit MPV_VERSION with the bare version (e.g. 0.42.0).
  base_ref="v$base_desc"
```

Current content is `v0.42.0-228-g35efcf53d`; target content is `0.42.0` (bare — patch 0008, the describer stamper, is being deleted, so nothing rewrites it).

**Copy mechanics (from UPSTREAM.md:70-80 provenance note + gate comments):**
- Source verified present: `C:/Users/REDACTED/Downloads/mpv-0.42.0/mpv-0.42.0/` (the extracted `mpv-0.42.0.zip`; tarball sha256 `bcfebbfa2b65a6d88dc97ea18117831072373e38b5785a2afb874ed4df5070dd`).
- D-02: copy the whole tree into `native/mpv` and commit (CI takes the tree from git, no network download).
- The vendored tree is **LF**; the gate clones upstream with `core.autocrlf=false` precisely because of this (check_patches.sh:37-42) — preserve line endings when copying on Windows.
- The vendored upstream `.gitignore` is committed as part of vendoring and excluded from the diff (check_patches.sh:73-74) — keep it.
- Expected gate result: `PATCH-DRIFT OK base=b0841e8c… patches=7` (the `b0841e8c…` full sha is the v0.42.0 tag commit, recorded in UPSTREAM.md:9).

### `native/patches/0001` + `0004` restore, `0008` delete (config, batch)

**Analog:** `git show 2290e99^:native/patches/` — the 0.42-era set (0001, 0002, 0003, 0004, 0006, 0007, 0012, UPSTREAM.md; **no 0008**).

Restore is byte-exact (`git show 2290e99^:native/patches/0001-...patch > native/patches/0001-...patch`, same for 0004), then `git rm native/patches/0008-vendor-integration-fixes.patch`. 0002/0003/0006/0007/0012 are byte-identical between eras — no action. The gate applies `0*.patch` in name order (check_patches.sh:59-67), so after deletion the glob finds 7.

0004 medium-risk note from ARCHITECTURE.md §2.3: the 0.42-era 18-hunk form already contains the DRM render-node registration (`DRM_DISPLAY_V2`), so `render_vk_smoke_drm` needs no manual re-landing — but re-run it on Linux/macOS CI.

### `packages/mpv_kit_video/src/include/mpv/render_vk.h` (config, batch)

**Analog:** `git show 2290e99^:packages/mpv_kit_video/src/include/mpv/render_vk.h` — restore verbatim. The delta is one define + its doc block (old lines 58-79):

```c
/**
 * Optional for mpv_render_context_create(): the renderer to use, as a
 * const char* (the data pointer is the string itself, like
 * MPV_RENDER_PARAM_API_TYPE).
 *  - "gpu-next" (default): libplacebo's renderer, as used by --vo=gpu-next.
 *    ...
 * Also valid for mpv_render_context_get_info(): data is a const char**
 * that receives the active renderer ("gpu-next", "gpu" or "sw"). The string
 * is static. Builds without this extension return MPV_ERROR_NOT_IMPLEMENTED.
 * ...
 */
#define MPV_RENDER_PARAM_VULKAN_RENDERER    ((mpv_render_param_type)0x6d6b0003)
```

replacing the current `MPV_RENDER_PARAM_ACTIVE_RENDERER` define + "upstream's MPV_RENDER_PARAM_RENDERER" doc (render_vk.h:56-66). Same slot value `0x6d6b0003` in both eras — only the name and doc change.

### `client.h` / `render.h` header copies (config, batch)

**Analog:** official 0.42.0 headers at `C:/Users/REDACTED/Downloads/mpv-0.42.0/mpv-0.42.0/include/mpv/{client.h,render.h}` (verified present). Copy over `packages/mpv_kit_video/src/include/mpv/`. This is the only header-copy location (windows/ and macOS carry no mpv headers — verified in research §2.4). `render_gl.h`, `render_d3d11.h`, `stream_cb.h` are byte-identical between eras — do not touch. Net effect per ARCHITECTURE.md §2.1: client.h changes one line (2.7→2.6 macro); render.h drops param 23 + the renderer defines + doc section.

### `packages/mpv_kit_video/src/vulkan_backend.cc` (native glue, request-response)

**Analog:** `git show 2290e99^:packages/mpv_kit_video/src/vulkan_backend.cc` — identical file except this one constant. Current :518:

```cpp
{MPV_RENDER_PARAM_RENDERER, const_cast<char*>(renderer)},
```

0.42-era :518 (restore target):

```cpp
{MPV_RENDER_PARAM_VULKAN_RENDERER, const_cast<char*>(renderer)},
```

Surrounding context (identical in both eras, :513-521):

```cpp
int advanced = 1;
mpv_render_param params[] = {
    {MPV_RENDER_PARAM_API_TYPE,
     const_cast<char*>(MPV_RENDER_API_TYPE_VULKAN)},
    {MPV_RENDER_PARAM_VULKAN_INIT_PARAMS, &init},
    {MPV_RENDER_PARAM_VULKAN_RENDERER, const_cast<char*>(renderer)},
    {MPV_RENDER_PARAM_ADVANCED_CONTROL, &advanced},
    {MPV_RENDER_PARAM_INVALID, nullptr},  // replaced when there is an fd
    {MPV_RENDER_PARAM_INVALID, nullptr},
};
```

### `packages/mpv_kit_video/linux/opengl_backend.cc` (native glue, request-response) — SPECIAL CASE

**Analog:** `git show 2290e99^:packages/mpv_kit_video/linux/opengl_backend.cc`. Unlike Vulkan/D3D11, the 0.42-era GL backend passed **no renderer param at all** (selection relied on `render_backends[]` order). The restore **deletes** code, not renames it.

Current :301-307 (to remove):

```cpp
        {MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &init},
        // Upstream 0.43 serves both video renderers over the GL render API
        // (the mpv_kit candidate is "gpu"); selection is upstream's
        // MPV_RENDER_PARAM_RENDERER now.
        {MPV_RENDER_PARAM_RENDERER, const_cast<char*>(renderer)},
        {MPV_RENDER_PARAM_ADVANCED_CONTROL, &advanced},
```

0.42-era :301-304 (restore target):

```cpp
        {MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &init},
        {MPV_RENDER_PARAM_ADVANCED_CONTROL, &advanced},
```

Also revert the include comment (:47-48). Current:

```cpp
// MPV_RENDER_PARAM_ACTIVE_RENDERER, which mpv answers for the GL render API
// too (RendererName).
#include <mpv/render_vk.h>
```

0.42-era:

```cpp
// MPV_RENDER_PARAM_VULKAN_RENDERER, which mpv also answers for the GL render
// API (RendererName).
#include <mpv/render_vk.h>
```

**Planner note (research §2.5):** verify the end state matches v0.1.4's `opengl_backend.cc` — the "passed the renderer for the first time" comment history means the 0.42-era form above is authoritative.

### `packages/mpv_kit_video/windows/d3d11_backend.cpp` (native glue, request-response)

**Analog:** `git show 2290e99^:packages/mpv_kit_video/windows/d3d11_backend.cpp`. Two edits: include comment :25 (`ACTIVE_RENDERER (renderer report)` → old text `VULKAN_RENDERER (renderer select/report)`) and creation param :244 (`MPV_RENDER_PARAM_RENDERER` → `MPV_RENDER_PARAM_VULKAN_RENDERER`) — identical line numbers in both eras. Context (:240-248):

```cpp
    mpv_render_param params[] = {
        {MPV_RENDER_PARAM_API_TYPE,
         const_cast<char*>(MPV_RENDER_API_TYPE_D3D11)},
        {MPV_RENDER_PARAM_D3D11_INIT_PARAMS, &init},
        {MPV_RENDER_PARAM_VULKAN_RENDERER, const_cast<char*>(renderer)},
        {MPV_RENDER_PARAM_ADVANCED_CONTROL, &advanced},
        {MPV_RENDER_PARAM_INVALID, nullptr},
    };
```

### `packages/mpv_kit_video/src/video_renderer.cc` (native glue, request-response)

**Analog:** `git show 2290e99^:packages/mpv_kit_video/src/video_renderer.cc` — restore the whole header + `ActiveRendererName` block verbatim (:1-18; identical except constant name):

```cpp
#include "video_renderer.h"

#include <mpv/render_vk.h>  // MPV_RENDER_PARAM_VULKAN_RENDERER
...
std::string ActiveRendererName(const MpvApi& api, mpv_render_context* ctx) {
  const char* active = nullptr;
  const int info = api.render_context_get_info(
      ctx, {MPV_RENDER_PARAM_VULKAN_RENDERER, &active});
  return info >= 0 && active ? active : "unknown renderer";
}
```

The ADR 0004 reason-grammar comment below it (:19-23) is identical in both eras — untouched. `src/render_backend.h:215` declaration unchanged (signature identical).

### Native test sources — rename-back (test, verification)

**Analog:** `git show c51ab53^:native/tests/<file>` per file; commit `c51ab53` migrated these forward in one mechanical pass, so `c51ab53^` is the exact old-name form of every file. Two excerpt shapes cover all sites.

Creation-param site (e.g. `video_renderer_swap_test.cc:113-116` at `c51ab53^`):

```cpp
    mpv_render_param params[] = {
        {MPV_RENDER_PARAM_API_TYPE, const_cast<char*>(kFakeApi)},
        {MPV_RENDER_PARAM_VULKAN_RENDERER, const_cast<char*>(renderer)},
        {MPV_RENDER_PARAM_INVALID, nullptr},
    };
```

Report-param site (e.g. `render_d3d11_smoke.c:283` current; old form is the same line with `VULKAN_RENDERER`):

```c
    mpv_render_param info = { MPV_RENDER_PARAM_VULKAN_RENDERER, &active };
```

Full rename-back map (current line numbers):

| File | Lines | Kind |
|---|---|---|
| `render_d3d11_smoke.c` | :43 comment, :269 creation, :283 report | comment + both kinds |
| `render_vk_smoke.c` | :311 creation | creation |
| `render_gl_smoke.c` | :8 header comment, :714 report | comment + report |
| `renderer_harness.h` | :453 FindParam creation, :542 IsParam report | both |
| `video_renderer_swap_test.cc` | :115 | creation |
| `video_renderer_chain_test.cc` | :111 | creation |
| `video_renderer_bind_test.cc` | :243 | report |
| `video_renderer_linux_chain_test.cc` | :114 creation, :132 report | both |
| `video_renderer_fault_test.cc` | :218 | creation |
| `video_renderer_drm_params_test.cc` | :234 comment, :249 FindParam | comment + creation |
| `video_renderer_golden_vk.cc` | :317 prose only — already says `get_info(VULKAN_RENDERER)`; **verify, expect no edit** | doc |

### `.github/workflows/native-verify.yml` (config CI)

**Analog:** itself. Single value flip at :400:

```yaml
        env:
          MPV_KIT_LIBMPV_PATH: ${{ github.workspace }}/stage/${{ matrix.libname }}
          MPV_KIT_EXPECT_LIBMPV_API: '2.6'   # was '2.7'
```

This is the **only** occurrence repo-wide (grep verified); consumer is `example/integration_test/real_plugin_test.dart:166-171`, which reads it as a string env — no Dart edit required. D-03: flip in the same commit as the vendor swap.

### `packages/mpv_kit/lib/src/ffi/bindings.dart` (ffi bindings)

**Analog:** itself, :214-216. Optional doc revert (research §2.4: no functional change — no Dart constant references param 23). Current:

```dart
  /// `MPV_RENDER_PARAM_RENDERER` (23, mpv 0.43 新增)：创建时选择视频渲染器，
  /// 传 `"gpu-next"` 或 `"gpu"`（字符串本身作为 data 指针）。缺省时优先
  /// gpu-next，初始化失败则回退 gpu。
  static const renderer = 23;
```

Reword as documentation of an *absent* 0.42.0 param (or restore the 0.42-era wording via `git show 2290e99^:packages/mpv_kit/lib/src/ffi/bindings.dart`). The neighboring entries (:205-211, D3D11 params 21/22 "mpv 0.42 新增") show the house doc style to keep.

### `packages/mpv_kit/lib/src/generated/catalog.dart` + `options.dart` (generated, transform)

**Analog:** the generation pipeline itself — `tools/gen_catalog.dart` and `tools/gen_options.dart`.

**catalog.dart** — pure docs transform, reads the swapped tree (`tools/gen_catalog.dart:5-13`):

```dart
// Usage (from repo root):  dart run tools/gen_catalog.dart
const _docs = 'native/mpv/DOCS/man';
const _out = 'packages/mpv_kit/lib/src/generated/catalog.dart';
```

Stamp it writes (:23): `// GENERATED by tools/gen_catalog.dart from mpv DOCS/man — do not edit.` — no version in the stamp, so a zero-drift re-run produces a byte-identical file.

**options.dart** — runtime transform, needs the **built** 0.42.0 libmpv (`tools/gen_options.dart:9-12`):

```dart
// Usage (from repo root, with the bundled libmpv):
//   MPV_KIT_LIBMPV_PATH=<libmpv> dart run tools/gen_options.dart
// The tool imports mpv_kit, so the previous options.dart must compile; if it
// does not, replace it with an empty `abstract final class MpvOptions {}`.
```

Stamp it writes (:38-41) embeds the runtime `mpv-version`: `// GENERATED by tools/gen_options.dart from the option table of libmpv <version> — do not edit.`

**Planner warning:** the current `options.dart:1` stamp reads `mpv v0.41.0-689-g9e06c3248` — stale provenance from an older bundle that survived the 0.42-era generation (research §2.4 says `2290e99` did not touch `generated/`). A re-run will therefore change **at least the stamp line** even if the option set is drift-free; budget for stamp-only diff review, and treat any option-table diff beyond the stamp as a red flag for the base swap.

### `packages/mpv_kit_libs/lib/src/bundles.dart` (config bundle pin)

**Analog:** itself + the dedicated rewrite tool `tools/pin_bundles.dart`. Do not hand-edit the sha256 map; the house pattern is:

```dart
// Regenerate with `dart run tools/pin_bundles.dart <tag>` after the release
// workflow published a tag: it reads the release's SHA256SUMS.  (bundles.dart:3-4)
```

```bash
dart run tools/pin_bundles.dart <prerelease-tag>   # rewrite pins
dart run tools/pin_bundles.dart --check            # CI verify mode
```

Structure to preserve (bundles.dart:9-33): `bundleTag` const + doc comment describing the tag's mpv vintage and patch-set state, `bundleUrl` builder, `bundleSha256` map keyed by the 6 targets. The current doc comment (:10-15) is a worked example of the prose style — it names the mpv base, client API version, and UPSTREAM.md/param references; write the new one the same way for the prerelease tag (D-01: prerelease now, promote in Phase 28).

### `.github/workflows/release.yml` (config CI release) — candidate modification for D-01

**Analog:** itself. The publish step (:413-419) currently creates a **full** release — no prerelease flag:

```yaml
      - name: Create release
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          gh release create "$GITHUB_REF_NAME" release/* \
            --repo "$GITHUB_REPOSITORY" --title "$GITHUB_REF_NAME" \
            --notes "GPL-3.0+ libmpv (mpv 0.42.0 + Vulkan render patch, ...)"
```

D-01 requires prerelease form. Minimal edit: add `--prerelease` to the `gh release create` invocation (and update the `--notes` mpv vintage text). Trigger is tag-push `v*` (:18-20), so the prerelease tag is just a new `v*` tag — no workflow_dispatch changes needed. Claude's discretion per CONTEXT covers tag naming.

### `.planning/research/resz-evidence/` — NEW, no analog (docs, file-I/O)

**No analog exists.** Note for planner: this is a documentation/evidence archive (zhongfly/mpv-winbuild run `37941083740` logs — expiry ~2027-01, time-boxed; mpv.exe provenance: `C:/Users/REDACTED/Downloads/mpv-x86_64-20261009-git-fd9265a905`, SHA256 `b9eef8b7…99e8`, embedded `v0.41.0-1113-gfd9265a905`). Internal organization is Claude's discretion (CONTEXT). The closest stylistic model in-repo is `.planning/v0.1.2/` (raw backup + numbered md notes), but do not treat it as a code analog.

---

## Shared Patterns

### Restore-from-git (dominant pattern)
**Source:** `git show 2290e99^:<path>` for patches/headers/glue; `git show c51ab53^:native/tests/<path>` for test sources.
**Apply to:** all native files listed above. Before hand-editing any glue file, diff the working file against its `2290e99^` version — for `vulkan_backend.cc` and `d3d11_backend.cpp` the param lines sit at *identical* line numbers, so the whole-file restore is safe and preferred where the diff is only the rename.

### Reason grammar frozen contract
**Source:** `packages/mpv_kit_video/src/video_renderer.cc:19-23` (comment, identical both eras) + `docs/adr/0004-render-backend-reporting.md`.
**Apply to:** all glue + test edits — the `ActiveRendererName` string result and the `api (renderer) on device[; trail…]` grammar must be byte-identical after the swap. The golden fixtures are the check.

### PATCH-DRIFT byte gate (constraint — run, don't modify)
**Source:** `tools/check_patches.sh` (81 lines; unchanged this phase).
**Apply to:** after tree swap + patch restore + 0008 delete: `bash tools/check_patches.sh` must print `PATCH-DRIFT OK base=b0841e8c… patches=7`. GNU `patch -p1` only (`git apply` false-succeeds on this host — check_patches.sh:11-12).

### Provenance ledger entry
**Source:** `native/patches/UPSTREAM.md` — the 2026-11-07 section (:82-98, per-patch markdown table) and the tarball provenance note (:70-80, which already records the v0.42.0 tarball sha256 `bcfebbfa…70dd`).
**Apply to:** prepend a new dated section for the reverse rebase: per-patch table (0001 restored / 0004 restored 18-hunk / 0008 deleted / others untouched), the `PATCH-DRIFT OK … patches=7` line, and the tarball sha256 carried forward.

---

## Constraints (READ-ONLY — planner must not schedule edits)

| Constraint | Source | Enforced by |
|---|---|---|
| `native/tests/golden/*.txt` (9 fixtures) zero churn — **LCYC-01** | `native/tests/golden/` | golden test drivers; fixtures self-describe: "Only ever read by the test: an expectation changes only by editing this file in a reviewed commit" (vk.txt:5-6) |
| `RenderBackend` lifecycle interface + deferred-release contract | `packages/mpv_kit_video/src/render_backend.h:76-100` | golden fixtures |
| ADR 0004 reason grammar + frozen `MpvVideoBackend {vulkan, software}` enum | `docs/adr/0004-render-backend-reporting.md`, `backend_api.dart:17-21` | exact string match + API-freeze reflection tests |
| `MpvApi` 9-symbol slot order | `packages/mpv_kit_video/src/mpv_api.h:29-30` | runtime count check |
| Strict `MpvLibrary.open` + major-only gate (already tolerates 2.6) | `packages/mpv_kit/lib/src/ffi/library.dart:33-155` | no edit needed — gate passes 2.6 unchanged |
| Event drain budget & dispose sequencing | `packages/mpv_kit/lib/src/core/mpv.dart:172-177, 257-302, 756-778` | — |
| Zero-copy render paths / ANGLE prohibition | CI `pe_audit.py` gate | — |
| Bundle sha256 + SHA256SUMS/MANIFEST chain | `tools/pin_bundles.dart --check`, release.yml :405-412 | CI |

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `.planning/research/resz-evidence/` | docs archive | file-I/O | First evidence archive of this kind; only stylistic precedent is `.planning/v0.1.2/` (not a code analog) |

Everything else in this phase has an exact historical or self analog. RESEARCH.md fallback patterns are only needed for the evidence archive's internal organization.

## Metadata

**Analog search scope:** `native/` (patches, build, tests), `packages/mpv_kit_video/src|linux|windows`, `packages/mpv_kit/lib/src/{ffi,generated}`, `packages/mpv_kit_libs/lib/src`, `tools/`, `.github/workflows/`, git history (`2290e99`, `2290e99^`, `c51ab53`, `c51ab53^`), external vendor source `C:/Users/REDACTED/Downloads/mpv-0.42.0/`.
**Files scanned:** ~40 (grep over param constants across glue + tests; targeted reads of 15 files + 10 git-history extracts).
**Tracked-source check:** every analog path verified `git ls-files`-tracked; the Downloads vendor source is input data (byte source for the D-02 copy), not a code analog.
**Pattern extraction date:** 2026-11-29
