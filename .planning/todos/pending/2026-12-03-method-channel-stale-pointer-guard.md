---
created: 2026-12-03T00:00:00.000Z
title: Guard the method channel against stale mpv handle / symbol pointers after dispose or hot restart
area: ffi-boundary
severity: major
resolves_phase: 33
files:
  - packages/mpv_kit_video/lib/src/video_controller.dart
  - packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp
---

# C-#6: method-channel stale-pointer guard (filed by Phase 29 triage)

> **2026-12-04 更新（v0.1.10 路线图）：** 由 Phase 33 承接（LIFE-07..10）。用户裁定：**保留通道句柄地址 + lease 守卫，不改为不透明 id 注册表**（插件不链接 libmpv，没有 native 侧能把 id 解析回句柄）；热重启孤儿 core 先复现定性、确认是缺陷才做最小外科修复。下文如出现不透明 id 方案，属研究建议，已被取代；以 REQUIREMENTS.md LIFE-07..10 与 ROADMAP.md Phase 33 为准。

**Source:** CONCERNS.md Summary Risk Table row #6 / 29-TRIAGE.md §1 row C-#6
(user-locked 2026-12-03, disposition **filed**).

**Problem:** `create` passes the raw mpv handle address and 9 symbol addresses
as ints over the method channel (`video_controller.dart:186-190`,
`mpv_kit_video_plugin.cpp:318`). A disposed player or a hot restart mid-flight
hands native a stale pointer -> crash.

**Scope note (why filed, not fixed):** a guard redesign touches the
method-channel contract itself (architecture-adjacent per the locked triage):
either the Dart side must stop trusting int-addressed handles across
lifecycle boundaries, or native must validate/own the handle lifetime
(e.g. instance registry keyed by an opaque id instead of raw addresses).
Both directions change the channel shape that the strict protocol validation
(`video_controller.dart:196-213`) and the plugin controller depend on.

**Acceptance sketch for a future fix plan:** dispose/hot-restart can no longer
produce a stale-pointer dereference on the channel (fault test proves the
degrade/reject path); channel contract change documented and the api surface
tests updated; CONCERNS row #6 updated with the fix commit.

**References:** CONCERNS.md "Summary Risk Table" row #6; 29-TRIAGE.md §1 C-#6.
