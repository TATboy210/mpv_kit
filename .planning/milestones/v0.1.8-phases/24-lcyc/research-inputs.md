# Phase 24 Research Inputs (orchestrator-gathered)

## Render lifecycle contract — VERIFIED against the vendored 0.42.0 tree (authoritative)

Origin note: these mechanics were first surfaced via Context7 (/mpv-player/mpv, master branch), then
**line-verified in our vendored 0.42.0 tree** (2026-11-30). Master-only deltas (param 23 rename,
PR #18842 resize fixes) are NOT part of this contract. Cite the vendored paths below.

1. **render/report_swap handshake + 200ms deadline** (`native/mpv/video/out/vo_libmpv.c`):
   - `:530` — flip_page waits `mp_time_ns() + MP_TIME_MS_TO_NS(200)` for render() then report_swap()
   - `:571-573` — on timeout: `present_count += 2` + `vo_increment_drop_count(vo, 1)` — **the drop counter the 4K 30-min zero-drop gate reads**; mpv_kit's render loop meeting the 200ms deadline is the lifecycle contract under test
   - `:400/:443/:546` — present_count/flip_count handshake (render blocks on present_count; report_swap bumps flip_count)
2. **Resize/reconfig one-shot flags** (`vo_libmpv.c:103-104, 362-382, 640, 698`): need_resize → get_target_size → mp_get_src_dst_rects → renderer->resize; need_reconfig/need_reset/need_update_external cleared per render call. `MPV_EVENT_VIDEO_RECONFIG = 17` (`native/mpv/include/mpv/client.h:1335`) — the resolution-switch trigger.
3. **Context create contract** (`native/mpv/include/mpv/render.h`): unknown API type → MPV_ERROR_NOT_IMPLEMENTED; 1 render context per mpv core; UNSUPPORTED for missing GL version/extensions.
4. **0.42 private param confirmed in vendored headers**: `native/mpv/include/mpv/render_vk.h:79` — `MPV_RENDER_PARAM_VULKAN_RENDERER ((mpv_render_param_type)0x6d6b0003)` (matches the Phase 23 revert).

## ruflo multi-agent memory search
Timed out (60s) — backend unavailable in this workspace. Recorded as N/A.

## Researcher mandate (user-directed) — SUPERSEDED by 24-RESEARCH.md
Community-signal search was executed by gsd-phase-researcher; results live in
`24-RESEARCH.md` (Community Signals + Watchlist). This file now serves as the
version-verified lifecycle-contract appendix for the planner.
