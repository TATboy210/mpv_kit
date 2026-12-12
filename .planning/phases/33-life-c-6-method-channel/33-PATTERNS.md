# Phase 33: LIFE C-#6 method channel 陈旧句柄守卫 - Pattern Map

**Mapped:** 2026-12-12
**Files analyzed:** 15（研究 Wave 0 Gaps + Recommended Project Structure 列出的全部新建/修改文件 + player.dart 隐含修改点）
**Analogs found:** 15 / 15（13 个 exact，2 个 role-match；0 个完全无模拟——但 `handle_lease.dart` 无独立生命周期原语先例，见 No Analog Found）

**分支核对:** `feat/mpv-master-upgrade` @ `6e7489b`（32 阶段完成后、33-RESEARCH 提交点），本文件在此分支上串行产出。
**Tracked-source gate (#3645):** 全部模拟路径经 `git ls-files` 核验为 git-tracked 源码，无镜像路径。

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `packages/mpv_kit_video/lib/src/handle_lease.dart` [NEW] | utility（生命周期原语，计数 acquire/release） | 状态机（in-flight 窗口互斥） | `packages/mpv_kit_video/lib/src/backend_api.dart`（新文件惯例）+ 行为片段 `mpv.dart:962-965` `_ensureAlive` | role-match |
| `packages/mpv_kit_video/lib/src/video_controller.dart` [MOD] | service（通道客户端 + controller 工厂） | request-response（method channel） | 自身 `create` 全路径 :171-261 | exact |
| `packages/mpv_kit/lib/src/core/mpv.dart` [MOD] | service（FFI 生命周期封装，拆入 lease 检查点） | 生命周期 / event-driven（wakeup pump） | 自身 `dispose`/`disposeAsync`/`coreDisposed` :262-467 | exact |
| `packages/mpv_kit/lib/src/player/player.dart` [MOD，隐含——研究 A5 检查点落点之一] | orchestrator（六步拆除编排） | 生命周期（hook 屏障 → 异步拆除） | 自身 `_dispose` :1395-1444 | exact |
| `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` [MOD] | native plugin controller（入口 handler） | request-response | `linux/mpv_kit_video_plugin.cc:305-308` + `macos/Classes/MpvKitVideoPlugin.mm:326-330`（零检查逐字模板） | exact（跨平台模板存在） |
| `packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc` [MOD] | native plugin controller | request-response | 自身 `no_texture` 闸门 :253-257 / dispose :271-275 | exact |
| `packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm` [MOD] | native plugin controller | request-response | 自身闸门 :287-290 / dispose :314-318 | exact |
| `packages/mpv_kit/test/api_freeze_test.dart` [MOD] | test（反射冻结） | — | 自身 `_extensionSeamsPhase32` :39-54（WINDOWS #7 先例） | exact |
| `packages/mpv_kit/test/mpv_test.dart` [MOD] | test（真实 libmpv 单元） | — | 自身 `C5 async dispose` group :508-601 | exact |
| `packages/mpv_kit/test/<lease>_test.dart` [NEW] | test（lease × dispose 矩阵） | — | `mpv_test.dart` C5 group + `failure_injection_test.dart` 三元组断言 | role-match |
| `packages/mpv_kit/test/failure_injection_test.dart` [MOD（如需扩展拆除期故障组）] | test（故障注入） | — | 自身 mitigation :25-60 + 三元组 :666-733 | exact |
| `packages/mpv_kit_video/test/controller_channel_test.dart` [MOD（新增受控回包 group）] | test（mock messenger 单元） | request-response（模拟） | 自身 gate 惯例 :130-171 | exact |
| `example/integration_test/<stale_handle>_test.dart` [NEW] | test（真实插件 integration，禁 mock） | request-response（真通道） | `example/integration_test/real_plugin_test.dart` | exact |
| `.github/workflows/native-verify.yml` [MOD（integration 步骤加行，A2）] | config（CI workflow） | — | 自身 :333/:342/:351/:410/:428 步骤清单 | exact |
| `packages/mpv_kit/CHANGELOG.md` + `packages/mpv_kit_video/CHANGELOG.md` [MOD] + 包级 `README.md` [MOD，可选] | docs | — | 自身 0.1.10 条目格式 | exact |

---

## Pattern Assignments

### 1. `packages/mpv_kit_video/lib/src/handle_lease.dart`（NEW — utility，生命周期原语）

**Analog（新文件惯例）:** `packages/mpv_kit_video/lib/src/backend_api.dart`（全文件 22 行）——同包内部 helper 库、library 级 doc 注释、`library;` 声明、私有成员、不进 barrel 导出 → 反射冻结零可见。

**新文件骨架模板**（`backend_api.dart:1-21` 逐字）:

```dart
/// Derives the real graphics API name from an ADR 0004 backend reason.
///
/// Internal helper (not exported by the barrel): [MpvVideoBackend] is frozen
/// at `{vulkan, software}`, so the GPU zero-copy backends (D3D11, OpenGL,
/// Vulkan) all report `vulkan` there and the real API only appears as the
/// first token of `MpvVideoController.reason`.
library;

/// API tokens that ADR 0004 allows at the start of a reason string.
const _knownApis = {'d3d11', 'opengl', 'vulkan', 'software'};

/// First token of [reason] when it is a known API name, else [fallback].
///
/// The reason grammar is `api (renderer) on device[; trail ...]`, so the API
/// is everything before the first space. Empty or unrecognised reasons (a
/// plugin that predates ADR 0004, a garbage string) fall back to [fallback]
/// — the frozen enum's name — instead of printing a made-up API.
String backendApiName(String reason, String fallback) {
  final api = reason.split(' ').first;
  return _knownApis.contains(api) ? api : fallback;
}
```

**行为片段 1 — 已有「disposed 之后拒绝」原语**（`mpv.dart:956-965`，lease 是它在「dispose 进行中」维度的正交补充，研究 §3）:

```dart
  /// Rejects calls against a destroyed handle before any FFI entry.
  ///
  /// Every public method that can reach the native handle starts with this
  /// check, so a late timer or widget callback becomes a catchable
  /// [StateError] instead of a process-level use-after-free. The counter is
  /// incremented only past the check: a rejected call is never a native entry.
  void _ensureAlive() {
    if (_disposed) throw StateError('Mpv has been disposed');
    _nativeEntries++;
  }
```

**行为片段 2 — 计数状态 + 单一归属**的既有同形：`mpv.dart` 的 `_nativeEntries`（`_ensureAlive` 递增）与 `video_controller.dart:152` 的 `static final _live = <int, MpvVideoController>{}`（静态路由表，static 成员 + 私有可见性）。lease 的计数归属必须单一（Don't Hand-Roll：布尔散两处正是 C-#6 成因形态）。

**约束（裁定/研究锁定，写进文件 dartdoc）:** ① 零公共成员（模块内私有 + 被 `video_controller.dart`/`mpv.dart` import 引用 → api_freeze 零变化）；观测口若需要走同库扩展 `_extensionSeamsPhase33`（见 §8）；② 不用 `NativeFinalizer` 兜底（sdk#64897 仍 open）；③ 方法名阶段内定稿（裁定 D1）；④ 通道契约注释只增不改（`video_controller.dart` 通道注释 + 三插件文件头）。

---

### 2. `packages/mpv_kit_video/lib/src/video_controller.dart`（MOD — service，request-response）

**Analog:** 自身。以下逐字摘录是 lease 两点（acquire / release）的唯一落地面。

**Imports 惯例**（:1-12——lease 以相对 import 加入，与 `backend_api.dart` 同款）:

```dart
/// 将一个 mpv 实例的视频输出连接到 Flutter 纹理。
library;

import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mpv_kit/mpv_kit.dart';

import 'backend_api.dart';
```

**create 发出点**（:177-190——acquire 落在 :184 `_applyShaderCacheDir` 之后、:186 `invokeMapMethod` 之前）:

```dart
    _installHandler();
    final requested =
        MpvVideoRenderer.tryParse(
          Platform.environment[rendererOverrideVariable],
        ) ??
        (forceSoftware ? MpvVideoRenderer.software : renderer);
    // Read by the render context at creation, so it must come first.
    _applyShaderCacheDir(player);
    final lib = player.mpv.bindings.library;
    final result = await _channel.invokeMapMethod<String, Object?>('create', {
      'handle': player.mpv.handle.address,
      'symbols': [for (final s in _symbols) lib.lookup<Void>(s).address],
      'renderer': requested.wireName,
    });
```

**严格协议校验（STAB-04，本阶段禁改）**（:194-214——错误路径不经此段，新错误码无需也无法在此分派）:

```dart
    // Validate before trusting the response: a malformed or newer plugin
    // response must surface as PlatformException (STAB-04), never as a
    // TypeError — and a garbage `backend` is a protocol break, not a reason
    // to silently downgrade to software.
    if (textureId is! int ||
        backendName is! String ||
        (!_gpuWireNames.contains(backendName) &&
            backendName != 'software') ||
        (reason != null && reason is! String)) {
      // The native context already exists. Release it when the response
      // named a texture; without a usable textureId there is no handle to
      // free it with, so it lives until process exit (protocol break).
      if (textureId is int) await _release(textureId);
      throw PlatformException(
        code: 'render_init',
        message: 'malformed create result',
        details: 'textureId: ${textureId.runtimeType}, '
            'backend: ${backendName.runtimeType}, '
            'reason: ${reason.runtimeType}',
      );
    }
```

**装配 + 回滚出口 1/2**（:223-260——出口 2 的 `on Object { _rollback(); rethrow; }` 是 release 必须覆盖的第一类失败出口）:

```dart
    try {
      _live[textureId] = controller;
      player.addDisposeHook(controller.dispose);
      await controller._syncInitialRefreshRate();
      ...
      return controller;
    } on Object {
      await controller._rollback();
      rethrow;
    }
```

**release/rollback 通道（吞错惯例）**（:263-272 与 :298-305——`_release` 是通道消息不是租约操作，两者正交；release 统一在 try/finally 最外层，避免次序颠倒，Pitfall 10）:

```dart
  /// Releases the native context for [textureId] after create already made
  /// the native side allocate it. Best effort: a broken channel or an id the
  /// native side does not know (`no_texture`) leaves nothing more to do.
  static Future<void> _release(int textureId) async {
    try {
      await _channel.invokeMethod<void>('dispose', {'textureId': textureId});
    } on Object {
      // Swallowed on purpose: rollback must not mask the original error.
    }
  }
```

```dart
  /// Undoes everything [create] installed after the native context existed:
  /// the routing entry, the player dispose hook, then the native context
  /// itself. The original error is rethrown by the caller.
  Future<void> _rollback() async {
    _live.remove(textureId);
    player.removeDisposeHook(dispose);
    await _release(textureId);
  }
```

**dispose 幂等闸**（:499-511——lease 检查点在 dispose 侧的既有同形；`_disposed` 先置位是仓库惯例）:

```dart
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    // A never-delivered fallback event is dropped with the stream.
    _pendingFallback = null;
    _live.remove(textureId);
    player.removeDisposeHook(dispose);
    try {
      await _channel.invokeMethod<void>('dispose', {'textureId': textureId});
    } finally {
      _closeEvents();
    }
  }
```

**dispose-won-the-race 吞错惯例**（:454-467——setSize 对未知 id 的 `no_texture` 错误被此逻辑依赖，豁免仅限 dispose 的兼容性论证来源，Pitfall 3）:

```dart
    try {
      await _channel.invokeMethod<void>('setSize', {
        'textureId': textureId,
        'width': width,
        'height': height,
      });
    } on Object {
      // dispose won the race while this call was in flight: the plugin is
      // gone and nobody can consume the failure (MpvVideo issues resize
      // through unawaited). While the controller is live, rethrow — real
      // errors must reach the caller.
      if (_disposed) return;
      rethrow;
    }
```

---

### 3. `packages/mpv_kit/lib/src/core/mpv.dart`（MOD — 拆入 lease 检查点）

**Analog:** 自身 Phase 32 已落地的拆除契约面。

**Imports 惯例**（:9-22——lease 文件若放 mpv_kit 侧需跨包 import `package:mpv_kit_video/...`；若 lease 只在 video 包内被引用则 mpv.dart 不新增 import，由 planner 按 D1 定稿）:

```dart
import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:meta/meta.dart';

import '../ffi/bindings.dart';
import '../ffi/library.dart';
import '../generated/option_types.dart';
import 'errors.dart';
import 'events.dart';
import 'node.dart';
import 'stream_bridge.dart';
```

**handle 字段（通道句柄地址唯一来源，本阶段不改其存在）**（:134-138）:

```dart
  /// 底层绑定表（高级用法：直接调用未封装的符号）。
  final MpvBindings bindings;

  /// 原始 `mpv_handle*`，可传给渲染插件等原生代码。
  final Pointer<MpvHandle> handle;
```

**同步 dispose（四行编排，屏障不动）**（:262-271）:

```dart
  void dispose() {
    if (_disposed) return;
    _disposePrologue();
    (_owner ? bindings.terminateDestroy : bindings.destroy)(handle);
    _disposeEpilogue();
    // Phase 32 (RULING D2): a [coreDisposed] waiter created before this
    // synchronous teardown resolves here — the destroy call above has
    // returned, so the core handle is gone.
    _completeCoreDisposed();
  }
```

**disposeAsync 幂等入口 + 拆除起点**（:301-306 与 :395-401——lease 检查点若选 mpv.dart 内部落点，即 :305 `_disposePrologue()` 之前；研究 A5）:

```dart
  Future<void> disposeAsync() async {
    if (_disposed) return;
    final coreGone = _coreDisposed ??= Completer<void>();
    final prologueSw = Stopwatch()..start();
    _disposePrologue();
    final prologueUs = prologueSw.elapsedMicroseconds;
```

**有界等待 + 弃置上报（「按拆除契约处理」的既有语义域，D3 候选 (c) 的逐字同构）**（:374-385 与 :420-431）:

```dart
      await shutdownWait?.timeout(
        const Duration(microseconds: _coreDisposedBoundUs),
        onTimeout: () {
          developer.log(
            'mpv_kit: disposeAsync saw no MPV_EVENT_SHUTDOWN within '
            '${_coreDisposedBoundUs ~/ 1000} ms (wedged core?); abandoning '
            'the wait and continuing the carrier — discard-and-report, '
            'never Isolate.kill (sdk#46680)',
            level: 900,
          );
        },
      );
```

```dart
    await coreGone.future.timeout(
      const Duration(microseconds: _coreDisposedBoundUs),
      onTimeout: () {
        developer.log(
          'mpv_kit: disposeAsync exceeded the coreDisposed bound '
          '(${_coreDisposedBoundUs ~/ 1000} ms); returning while the '
          'teardown continues — discard-and-report, never killed '
          '(sdk#46680)',
          level: 900,
        );
      },
    );
```

**coreDisposed（拆除完成面公共口，lease 等待不需要新原语）**（:447-456）:

```dart
  Future<void> get coreDisposed {
    if (_disposed && _coreDisposed == null) {
      // A synchronous [dispose] already ran and nobody held a waiter: the
      // destroy call has returned, so the wait is already satisfied.
      return Future<void>.value();
    }
    final f = (_coreDisposed ??= Completer<void>()).future;
    f.ignore(); // caller may never await: no unhandled error (OBS-02)
    return f;
  }
```

**bound 常量与 completer**（:458-467——新建等待若复用此口径，常量逐字引用）:

```dart
  Completer<void>? _coreDisposed;

  /// RULING D2 bound in microseconds (120000 µs = 120 ms; 32-DECISIONS.md
  /// §B, recorded 2026-12-12): bounds the SHUTDOWN wait of the v1
  /// handshake and the structural wait of [disposeAsync].
  static const int _coreDisposedBoundUs = 120000;
```

---

### 4. `packages/mpv_kit/lib/src/player/player.dart`（隐含 MOD — hook 屏障，联合验收锚点）

**Analog:** 自身 `_dispose()`。**屏障注释逐字不动**（联合验收：「全部 dispose hook 完成的屏障先于异步拆除的起点」）；lease 检查点若选 player.dart 落点 = 第 5 步换载体处（:1419-1425）的下一行（研究 A5）。

**屏障 + 第 5 步换载体**（:1395-1444，关键段 :1408-1425）:

```dart
  Future<void> _dispose() async {
    try {
      if (_disposed) return;
      _disposed = true;
      final errors = <Object>[];
      Future<void> stage(Future<void> Function() body) async {
        try {
          await body();
        } on Object catch (error) {
          errors.add(error);
        }
      }

      // Copy: hooks may remove themselves while running.
      final hooks = List.of(_disposeHooks);
      _disposeHooks.clear();
      for (final hook in hooks) {
        // A render context hook must still free the context before the core,
        // so hooks stay first even though they are individually isolated.
        await stage(hook);
      }
      for (final s in _subs) {
        await stage(s.cancel);
      }
      await stage(() async {
        // Phase 32 (C-#5): the destroy step goes through the bounded async
        // teardown entry (see Mpv.disposeAsync for the completion window —
        // returning does not mean the core has vanished; Mpv.coreDisposed
        // is the explicit wait, which the Phase 33 lease builds on).
        await mpv.disposeAsync();
      });
```

注释 `which the Phase 33 lease builds on` 是 32-04 已预埋的本阶段锚点——检查点落在此 stage 之后即满足「屏障先于拆除起点」。

---

### 5. `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp`（MOD — 零检查补齐 + dispose 豁免）

**Analog（零检查逐字模板）:** `linux/mpv_kit_video_plugin.cc:305-308` 与 `macos/Classes/MpvKitVideoPlugin.mm:326-330`。

**Linux 模板（`if (!handle)` 同构，:299-308）**:

```cpp
    const int64_t handle = IntArg(args, "handle");
    FlValue* rv = fl_value_lookup_string(args, "renderer");
    const RendererChoice choice = ParseRendererChoice(
        rv && fl_value_get_type(rv) == FL_VALUE_TYPE_STRING
            ? fl_value_get_string(rv)
            : "auto");
    if (!handle) {
      Error(call, "bad_args", "symbols/handle");
      return;
    }
```

**macOS 模板（显式 `== 0` 判据，:324-330）**:

```objc
- (void)create:(NSDictionary*)args result:(FlutterResult)result {
  NSArray* symbols = [args[@"symbols"] isKindOfClass:NSArray.class] ? args[@"symbols"] : nil;
  NSNumber* handle = [args[@"handle"] isKindOfClass:NSNumber.class] ? args[@"handle"] : nil;
  if (!symbols || !handle || handle.longLongValue == 0) {
    result([FlutterError errorWithCode:@"bad_args" message:@"symbols/handle" details:nil]);
    return;
  }
```

**Windows 现状（缺陷本体，:43-47 + :322-359）——新检查的落点在 `ToInt` 归一之后、cast 之前**:

```cpp
int64_t ToInt(const EncodableValue& v) {
  if (auto* i = std::get_if<int32_t>(&v)) return *i;
  if (auto* l = std::get_if<int64_t>(&v)) return *l;
  return 0;
}
```

```cpp
  void Create(const EncodableMap& args,
              std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
    const auto* syms = Arg(args, "symbols");
    const auto* list = syms ? std::get_if<EncodableList>(syms) : nullptr;
    const auto* handle = Arg(args, "handle");
    if (!list || !handle) return result->Error("bad_args", "symbols/handle");
    std::vector<int64_t> addrs;
    for (const auto& v : *list) addrs.push_back(ToInt(v));
    MpvApi api;
    if (!api.Load(addrs.data(), static_cast<int>(addrs.size())))
      return result->Error("bad_symbols", "libmpv symbol table incomplete");
    const auto* rv = Arg(args, "renderer");
    const auto* rs = rv ? std::get_if<std::string>(rv) : nullptr;
    const RendererChoice choice = ParseRendererChoice(rs ? *rs : "auto");
    ...
    inst->renderer = std::make_unique<VideoRenderer>(
        api, reinterpret_cast<mpv_handle*>(static_cast<intptr_t>(ToInt(*handle))),
```

**守卫形状（Pitfall 2）：** `if (ToInt(*handle) == 0) return result->Error("bad_args", "symbols/handle");` 插在 :327 的 `symbols/handle` 检查同处（归一之后）——不得在 `ToInt` 之外按 variant 类型分支（String 句柄经 ToInt 静默归 0，必须被同一检查捕获）；不得改 `ToInt` 本身（被 textureId :253 / width :294 共用）。

**dispose 豁免落点（`no_texture` 共用闸门）**（:252-255 与 :305-318）:

```cpp
    const EncodableValue* id_v = Arg(*args, "textureId");
    auto it = id_v ? instances_.find(ToInt(*id_v)) : instances_.end();
    if (it == instances_.end())
      return result->Error("no_texture", "unknown textureId");
```

```cpp
    if (m == "dispose") {
      Instance* raw = it->second.release();
      instances_.erase(it);
      // Free the render context *now*: Dart destroys the mpv core right
      // after this call returns, and libmpv requires the render context to
      // be gone by then. Images the compositor still holds stay alive
      // through their D3D11 references.
      const int64_t id = raw->texture_id.load();
      Stop(raw);
      // The struct itself waits until Flutter guarantees that no raster
      // callback is running.
      textures_->UnregisterTexture(id, [raw] { delete raw; });
      return result->Success();
    }
```

**豁免形状（研究 Pattern 2，Windows 例）**：`if (m == "dispose")` 分支前置——查无 id 时 `return result->Success();`，命中 id 走既有 :305-318 主体原样；setSize/setIccProfile/stats/debugFrameProbe 一律不豁免（Pitfall 3；Windows 的 `stats` :256-289 与 macOS 的 `debugFrameProbe` :304-313 是诊断面，错误有价值，研究 Open Question 5）。

**通道契约注释（只增）**（:1-16 文件头线格式块——新错误码与 dispose-no-op 语义在此追加行）:

```cpp
// Windows plugin: one Flutter texture per mpv instance.
//
// Method channel "mpv_kit_video" (same contract on every platform):
//   create  {symbols: List<int>, handle: int, renderer: String}
//           renderer: "auto" | "gpu-next" | "gpu" | "software"
//           -> {textureId: int, backend: "d3d11"|"opengl"|"vulkan"|"software",
//               reason: String}
...
//   dispose {textureId: int}
// Native -> Dart:
//   event   {textureId: int, kind: String, message: String}
```

---

### 6. `packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc`（MOD — 仅 dispose 豁免，零检查已有）

**Analog:** 自身。闸门 :253-257（豁免插在 :252 `create` 分支之后、查找之前）、dispose 主体 :271-275：

```cpp
    if (m == "create") {
      Create(call, args);
      return;
    }
    auto it = instances_.find(IntArg(args, "textureId"));
    if (it == instances_.end()) {
      Error(call, "no_texture", "unknown textureId");
      return;
    }
```

```cpp
    } else if (m == "dispose") {
      StatePtr st = it->second;
      instances_.erase(it);
      Dispose(st);
      fl_method_call_respond_success(call, nullptr, nullptr);
    } else {
      fl_method_call_respond_not_implemented(call, nullptr);
    }
```

已有零检查（:305-308，见 §5 Linux 模板）——本文件 native 改动面只有豁免分支 + 文件头契约注释（:13 `//   dispose {textureId: int}` 一带只增）。

---

### 7. `packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm`（MOD — 仅 dispose 豁免，零检查已有）

**Analog:** 自身。闸门 :287-290、dispose :314-318：

```objc
  NSNumber* textureId = args[@"textureId"];
  MpvKitTexture* texture = textureId ? _instances[textureId] : nil;
  if (!texture) {
    result([FlutterError errorWithCode:@"no_texture" message:@"unknown textureId" details:nil]);
  } else if ([call.method isEqualToString:@"setSize"]) {
```

```objc
  } else if ([call.method isEqualToString:@"dispose"]) {
    [_instances removeObjectForKey:textureId];
    [texture shutdown];
    [_textures unregisterTexture:textureId.longLongValue];
    result(nil);
  } else {
    result(FlutterMethodNotImplemented);
  }
```

豁免分支插在 :286 `create` 分支之后、:287 `textureId` 查找之前；已有哪些检查见 §5 macOS 模板（:326-330）。文件头 :13 一带契约注释只增。

---

### 8. `packages/mpv_kit/test/api_freeze_test.dart`（MOD — 反射冻结，零漂移证明）

**Analog:** 自身。**WINDOWS #7 先例（同库扩展观测口的只增登记）**（:39-54）:

```dart
/// Phase 32 (C-#5, LIFE-02/F1) additive seam registration: the two
/// observation ports live in `mpv.dart` as the same-library extension
/// `MpvDisposeObservationForTesting` — extension members are not class
/// declarations, so `publicMembers` above (and therefore the frozen
/// assertions) cannot see them and `_seams` stays byte-identical. They are
/// registered here so the freeze file documents the full seam surface:
///
/// - `disposePlatformBlockUsForTesting` — the longest platform-thread
///   blocking stretch (µs) of the last teardown (LIFE-02 / D4 minimal
///   observation set);
/// - `pumpStoppedForTesting` — the explicit pump-stop confirmation
///   (teardown-contract face of the prologue's incidental pump halt, F1).
const _extensionSeamsPhase32 = <String>{
  'disposePlatformBlockUsForTesting',
  'pumpStoppedForTesting',
};
```

**本阶段推论（研究 §3）：** lease 文件零公共成员 → 本测试零改动即绿；若需观测口（如当前租约计数），照上例新增 `_extensionSeamsPhase33` 只增常量，不碰 `_seams`。

**`_baseline` 只增先例（既有签名追加登记）**（:66-74——`coreDisposed`/`disposeAsync` 的登记方式）:

```dart
    // Phase 32 (C-#5, RULING D2 adopt): the explicit bounded wait on the
    // core teardown ("dispose() returning != core gone").
    'coreDisposed',
    'createClient',
    'deleteProperty',
    'dispose',
    // Phase 32 (C-#5, RULING D3): the async teardown entry.
    'disposeAsync',
```

**冻结断言本体**（:207-227——`ForTesting` 集合精确匹配 + baseline 差集为空；若 Player/Mpv 加公共 lease 方法会在此爆删除行，Pitfall 8）:

```dart
  test('public API is frozen to the baseline plus the documented seams', () {
    for (final type in _baseline.keys) {
      final members = publicMembers(type);
      final seam = _seams[type]!;
      final sorted = members.toList()..sort();
      expect(
        members.where((name) => name.endsWith('ForTesting')).toSet(),
        seam,
        reason:
            '$type must expose exactly the documented test seam(s). '
            'Reflected public members: ${sorted.join(', ')}',
      );
      expect(
        members.difference(seam),
        _baseline[type]!,
        reason:
            '$type public API drifted from the pre-phase baseline. '
            'Reflected public members: ${sorted.join(', ')}',
      );
    }
  });
```

---

### 9. `packages/mpv_kit/test/mpv_test.dart`（MOD — mpv 层 lease × dispose 契约测试的落点）

**Analog:** 自身 `C5 async dispose (real libmpv)` group（:508-601）。三条既有测试形状逐字覆盖本阶段需要的矩阵维度：入口完成、幂等不抛、显式等待。

**数值门 + 证据行惯例（C5-PROBE 紧凑 token，门禁 grep 源文件 token）**（:508-543）:

```dart
  group('C5 async dispose (real libmpv)', () {
    // LIFE-02 numeric gate (RULING T-BLOCK, 32-DECISIONS.md §B, recorded
    // 2026-12-12): blockTargetUs=90000 µs = quit 2795 µs + residual-busy
    // 5377 µs (P-同步全拆:busy-after-handshake) = 8172 µs × factor 10,
    // rounded up; the factor covers the unmeasured macOS/Linux legs
    // (caveat=macos-linux-unmeasured). This is the only numeric assertion
    // allowed in Phase 32; "dispose became a Future" is not evidence.
    test('disposeAsync completes on an idle core with bounded '
        'platform-thread blocking', () async {
      final mpv = _create();
      addTearDown(mpv.dispose);
      await mpv.disposeAsync().timeout(const Duration(seconds: 30));
      expect(mpv.isDisposed, isTrue);
      final blocked = mpv.disposePlatformBlockUsForTesting;
      expect(blocked, isNotNull);
      expect(blocked!, lessThanOrEqualTo(_blockTargetUs));
      // Evidence row (house format, key order is the contract). The output
      // line is exactly `C5-PROBE {"schema":"c5-block-1",...}` — jsonEncode
      // emits the compact form the CI gates grep. ...
      final row = jsonEncode(<String, Object?>{
        'schema': 'c5-block-1',
        'entry': 'disposeAsync',
        'scenario': 'idle',
        'platformThreadBlockedUs': blocked,
        'blockSumUs': null,
        'helperWallUs': null,
        'targetUs': _blockTargetUs,
        'os': Platform.operatingSystem,
      });
      print('C5-PROBE $row');
    });
```

**幂等 + 显式等待形状**（:545-566——「create 在途 dispose」的租约未清时 dispose 行为断言（D3 裁定组合）照此形状写）:

```dart
    test('disposeAsync is idempotent and completes without throwing',
        () async {
      final mpv = _create();
      addTearDown(mpv.dispose);
      await mpv.disposeAsync().timeout(const Duration(seconds: 30));
      // The dispose family is idempotent and never throws: the second call
      // must complete normally, not raise StateError (deliberately different
      // from getPropertyAsync, which goes through _ensureAlive).
      await mpv.disposeAsync().timeout(const Duration(seconds: 30));
      expect(mpv.isDisposed, isTrue);
    });

    test('coreDisposed completes only after the core is gone', () async {
      final mpv = _create();
      addTearDown(mpv.dispose);
      await mpv.disposeAsync().timeout(const Duration(seconds: 30));
      // RULING D2 (adopt): the explicit bounded wait. disposeAsync returning
      // does not mean the core has vanished yet in general; awaiting
      // coreDisposed completes only once the destroy call has returned.
      await mpv.coreDisposed.timeout(const Duration(seconds: 30));
      expect(mpv.isDisposed, isTrue);
    });
```

---

### 10. `packages/mpv_kit/test/<lease>_test.dart`（NEW — lease × dispose 矩阵）

**Analog:** `mpv_test.dart` C5 group（真实 libmpv、`addTearDown(mpv.dispose)`、`.timeout(30s)` 上限、证据行）；`failure_injection_test.dart` 的三元组断言纪律。

**三元组断言纪律（故障测试逐条照此）**（`failure_injection_test.dart:666-672`）:

```dart
  group('dispose-period teardown faults (real libmpv)', () {
    // LIFE-04: the four teardown-period fault families must be proven against
    // the *async* teardown window (32-04's disposeAsync carrier), not the old
    // synchronous dispose. Every scenario asserts the same triad: no crash
    // (zoneErrors stays empty — the _guarded zone is the carrier), bounded
    // (the await completes without hitting its .timeout cap), and the
    // reporting path fires (isDisposed / the hook barrier observation).
```

**确定性交错（真实 FFI 语义探针的写法）**（`failure_injection_test.dart:674-705`——不 sleep、不赌时序；本阶段单测层用受控回包（§12），mpv 层矩阵照此形状）:

```dart
    test(
      'a wakeup delivered in the carrier window cannot re-enter Dart',
      () async {
        final mpv = _createMpv();
        addTearDown(mpv.dispose);
        final zoneErrors = <Object>[];
        await _guarded(zoneErrors, () async {
          // disposeAsync runs its synchronous prefix to completion before its
          // first await: ...
          final f = mpv.disposeAsync();
          // Same synchronous segment, no waiting to time the injection: ...
          mpv.bindings.wakeup(mpv.handle);
          await f.timeout(const Duration(seconds: 30));
          expect(mpv.isDisposed, isTrue);
        });
        expect(
          zoneErrors,
          isEmpty,
          reason: 'a carrier-window wakeup must not re-enter Dart',
        );
      },
    );
```

**文件头惯例：** `@TestOn('vm')` + `@Tags([...])`（`failure_injection_test.dart:12-14`；`lifecycle` tag 默认 skip、`failure-injection` 正常跑——`packages/mpv_kit/dart_test.yaml` 现行配置，新测试文件 tag 选择照既有映射）。

---

### 11. `packages/mpv_kit/test/failure_injection_test.dart`（MOD — 崩溃对话框缓解阀先例）

**Analog:** 自身。**任何新的故障注入 fixture 必须安装同一对阀**（kernel32 `SetErrorMode` + ucrtbase `_set_error_mode`，守护式查找、缺导出降级 no-op）——同款已复制到 `test/fixtures/c5_probe_cell.dart:66-126` 与 `test/fixtures/f2_cell.dart:44-104`，新 fixture 照抄。

**mitigation 逐字**（:25-60）:

```dart
/// Crash-dialog mitigation for the dispose-period fault injection (Phase 32
/// precedent, WINDOWS #8): these tests deliberately provoke the teardown
/// fault window, so a native crash — a *finding*, not a harness failure —
/// must surface as a fast exit with captured stderr, never as a modal dialog
/// that blocks the unattended run. Release ucrtbase lacks the debug-CRT
/// exports (`_CrtSetReportMode`, lookup error 127, recorded in 32-DECISIONS
/// §F2), so the valves are kernel32 `SetErrorMode`
/// (SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX, process-local) plus the
/// release assert valve ucrtbase `_set_error_mode(_OUT_TO_STDERR)`. Guarded
/// lookups: a missing export degrades to a no-op, never a failed test.
/// Non-Windows: nothing to do.
void _installCrashDialogMitigation() {
  if (!Platform.isWindows) return;
  try {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final setErrorMode = kernel32
        .lookupFunction<Uint32 Function(Uint32), int Function(int)>(
          'SetErrorMode',
        );
    setErrorMode(0x0001 | 0x0002); // SEM_FAILCRITICALERRORS|NOGPFAULTERRORBOX
  } on Object {
    // Degraded honestly: the dialog path stays available; the suite never
    // turns a missing export into a failed test.
  }
  try {
    final ucrt = DynamicLibrary.open('ucrtbase.dll');
    final setErrorMode = ucrt
        .lookupFunction<IntPtr Function(IntPtr), int Function(int)>(
          '_set_error_mode',
        );
    setErrorMode(1); // _OUT_TO_STDERR
  } on Object {
    // Degraded honestly: the dialog path stays available; the suite never
    // turns a missing export into a failed test.
  }
}
```

---

### 12. `packages/mpv_kit_video/test/controller_channel_test.dart`（MOD — 受控回包新 group 的落点）

**Analog:** 自身。**mock messenger 基建（受控回包 = 单元层合法的确定性交错手段，integration 禁 mock）**（:24-58）:

```dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final available = _libmpvAvailable();
  if (!available && Platform.environment['MPV_KIT_REQUIRE_LIBMPV'] != null) {
    fail('libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not '
        'be loaded — set MPV_KIT_LIBMPV_PATH (see README)');
  }
  final skip = available ? null : 'libmpv not available';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  // Assigned in setUp only when libmpv is available; the tests that use it
  // are skipped otherwise.
  late Player player;
  var hasPlayer = false;

  setUp(() {
    if (skip != null) return;
    calls = [];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'create') {
        return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
      }
      return null;
    });
    player = Player(options: const {'vo': 'null', 'ao': 'null'});
    hasPlayer = true;
  });
```

**「create 在途 × dispose」受控回包模板（LIFE-07 单元层的直接骨架——gate Completer 持回包不放，先驱动 dispose 再放行）**（:130-151 逐字）:

```dart
  test('create rolls back when the player dies mid-create, retry succeeds',
      () async {
    // Hold the create response until the player core is gone, so the later
    // create steps (initial refresh-rate sync) hit a disposed mpv.
    final gate = Completer<void>();
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'create':
          await gate.future;
          return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
        case 'getDisplayRefreshRate':
          return 60.0;
        default:
          return null;
      }
    });
    final createFuture = MpvVideoController.create(player);
    await player.dispose();
    gate.complete();
    await expectLater(createFuture, throwsA(isA<StateError>()));
    expect(calls.where((m) => m.method == 'dispose'), hasLength(1));
```

本阶段新 group 在此之上追加：断言「dispose 在租约未清时按 D3 裁定组合处理」（等待/拒绝/弃置上报）+ 每条出口（研究 §2 出口 1-5）一条租约计数归零断言。出口 4/5（native 错误 / 通道级失败）的回包形状把 `return {...}` 换成 `throw PlatformException(...)` 即可，mock handler 内直接抛。

**畸形响应形状枚举惯例**（:90-113——按形状列表循环断言 typed 到达）:

```dart
  test('malformed create result throws PlatformException and releases the texture',
      () async {
    final shapes = <Map<String, Object?>>[
      {'backend': 'vulkan', 'reason': 'x'},
      {'textureId': 'x', 'backend': 'vulkan', 'reason': 'x'},
      {'textureId': 7, 'backend': 'garbage', 'reason': 'x'},
      {'textureId': 7, 'backend': 'vulkan', 'reason': 5},
    ];
    for (final shape in shapes) {
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') return shape;
        return null;
      });
      await expectLater(
        MpvVideoController.create(player),
        throwsA(isA<PlatformException>().having((e) => e.code, 'code',
            'render_init')),
      );
    }
```

---

### 13. `example/integration_test/<stale_handle>_test.dart`（NEW — 真实插件 integration）

**Analog:** `example/integration_test/real_plugin_test.dart`（全文件同型：真实插件禁 mock、`INTEGRATION {json}` 证据行、`runAsync` 包裹、幂等 dispose、进程存活即零解引用的观测面）。

**文件头契约注释惯例**（:1-26——新文件头写明：无 mock、跑在哪条 CI 腿、断言什么、证据行格式）:

```dart
// Real-plugin integration test (VERIFY-01): exercises the actual native
// plugin path — no method-channel mocks. Runs on CI via
// native-verify.yml's integration-test job on Linux/Windows/macOS runners
// with the verify-tier libmpv artifacts, and locally via
//   flutter test integration_test/real_plugin_test.dart -d <target>
// with MPV_KIT_LIBMPV_PATH set (see README "Local libmpv for tests").
//
// Contract: ...
// Printing is the report channel:
// ignore_for_file: avoid_print
library;
```

**binding + runAsync 骨架**（:77-99）:

```dart
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('real plugin: create, render a frame, dispose', (tester) async {
    ...
    await tester.runAsync(() async {
      final events = <MpvVideoEventKind>[];
      final player = Player(
        options: const {
          'vo': 'libmpv',
          'hwdec': 'auto-safe',
          'keep-open': 'yes',
          'idle': 'yes',
          'terminal': 'no',
          'ao': 'null',
        },
      );
      final controller = await MpvVideoController.create(player);
```

**证据行惯例（INTEGRATION {json}）**（:177-185）:

```dart
      print('INTEGRATION ${jsonEncode({
            'libmpvApi': libmpvApi,
            'mpvVersion': player.mpv.tryGetProperty('mpv-version'),
            'backend': controller.backend.name,
            'reason': controller.reason,
            'elapsedMs': elapsedMs,
            'fps': fps,
            'events': events.toSet().map((k) => k.name).toList()..sort(),
          })}');
```

**幂等 dispose + 事件断言惯例**（:200-209）:

```dart
      await controller.dispose();
      await done.future.timeout(const Duration(seconds: 5));
      // Second dispose: idempotent no-op.
      await controller.dispose();
      expect(events, isNot(contains(MpvVideoEventKind.deviceLost)));
```

**本阶段三 group 的断言面（研究 §5.2 / Validation Architecture，Pitfall 6/7 约束）:** ① LIFE-08 零句柄：原始通道发 `handle: 0` → `expectLater(..., throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'bad_args')))`（每平台一条证据行）；② LIFE-08 dispose no-op：对未知 textureId 发 `dispose` → 返回 null（Success），setSize 未知 id **仍** `no_texture`；③ LIFE-07/09 序列模拟：create 在途 + 放弃等待 + 拆除 → 有类型拒绝 + 无新纹理 + 进程存活（0xC0000005 会让 CI 腿直接红，即零解引用观测；「孤儿地址 create 会崩」是错误断言——地址有效，Pitfall 7）。

---

### 14. `.github/workflows/native-verify.yml`（MOD — integration 步骤加行，A2）

**Analog:** 自身。**步骤是逐文件显式列出的——新 integration 文件不会自动携带**。现有锚点（全部在 integration-test job 的三平台 case 分支内）:

```yaml
            linux)
              export LD_LIBRARY_PATH="$libdir:${{ github.workspace }}/stage/deps${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
              cd example && xvfb-run -a flutter test integration_test/real_plugin_test.dart -d linux
```

```yaml
            macos)
              ...
              cd example && env -u MPV_KIT_LIBMPV_PATH flutter test integration_test/real_plugin_test.dart -d macos
```

```yaml
            *)
              cd example
              flutter test integration_test/real_plugin_test.dart -d windows
```

以及独立 step 形态（:382-414 macos branch-libmpv step 的 `run:` 块 :408-414、:415-428 linux opengl step 的 :424-428）。**加行规则：** 每个 platform 腿至少一行 `flutter test integration_test/<stale_handle>_test.dart -d <target>`，env 约定照抄所在 step（`MPV_KIT_LIBMPV_PATH` / `MPV_KIT_REQUIRE_LIBMPV: '1'` / renderer 强制变量）；计划 verify 门必须 grep 步骤清单确认加行存在（研究 A2）。

---

### 15. `packages/mpv_kit/CHANGELOG.md` + `packages/mpv_kit_video/CHANGELOG.md` + 包级 `README.md`（MOD — 文档化面）

**Analog:** 自身 Unreleased/版本节条目格式。`packages/mpv_kit/CHANGELOG.md:1-19` 的 0.1.10 节演示了行为变更条目的写法（一段式：新语义 + 不变面 + 边界逐字）:

```markdown
## 0.1.10

- `Player.removeById(id)` now resolves the index from an ordered snapshot
  read that is queued behind the caller's earlier async playlist writes, so
  ...
- `Mpv.disposeAsync()` bounds the core teardown instead of running one
  unbounded `mpv_terminate_destroy` on the calling isolate: the six-step
  dispose ordering of the synchronous `dispose()` is kept (prologue and
  epilogue verbatim), ...
```

本阶段条目要点（Open Question 4 + 通道契约只增）：dispose-unknown-id 从 `no_texture` 改为干净 no-op 的行为变化、新错误码、lease 语义——`mpv_kit_video/CHANGELOG.md` 记插件面（native 守卫 + dispose no-op + 新码），`mpv_kit/CHANGELOG.md` 记 Dart 生命周期面（lease）。README 面只有涉及处小改（两包 README 已有 `MPV_KIT_LIBMPV_PATH` 段：`packages/mpv_kit/README.md:205`、`packages/mpv_kit_video/README.md:185`）。

---

## Shared Patterns

### S1. 通道错误码词汇表（bad_args 逐字同码同文）
**Source:** `linux/mpv_kit_video_plugin.cc:306`、`macos/Classes/MpvKitVideoPlugin.mm:328`、`windows/mpv_kit_video_plugin.cpp:222/255/327`
**Apply to:** Windows 零检查（D4 倾向同文 `"symbols/handle"`）+ 全部新错误码落点
零句柄复用 `bad_args` 码 + `"symbols/handle"` message（Linux/macOS 已是此形态）；新码（D2，建议 `create_cancelled` 类）不得撞既有词汇表：`bad_args`/`bad_symbols`/`render_init`/`no_texture`（`render_init` 已被 `:207` 协议中断 + native「no usable render backend」占用）。Dart 侧到达形态一律 `PlatformException(code: ...)`（StandardMethodCodec 内建，禁自定义异常层级/解析 message）。

### S2. 幂等拆除闸（`_disposed` 先置位/先返回）
**Source:** `video_controller.dart:500-501`、`mpv.dart:263` 与 `:302`、`player.dart:1397`
**Apply to:** lease 检查点两侧、dispose 豁免的 native 分支
入口第一行 `if (_disposed) return;`（或先置位再继续）是全仓库 dispose 家族的统一惯例；lease 检查插在幂等闸之后、拆除起点之前，不改变幂等语义。

### S3. 吞错边界（rollback / dispose-won-the-race 不掩盖原始错误）
**Source:** `video_controller.dart:269-271`（`_release`）、`:460-467`（setSize）、`:486-489`（setIccProfile）
**Apply to:** lease release 的 finally、native dispose-no-op 的兼容性论证
`on Object { // Swallowed on purpose: rollback must not mask the original error. }` 是既有注释惯例；setSize/setIccProfile 对未知 id 的 `no_texture` 被这些路径依赖——豁免仅限 dispose（Pitfall 3）。

### S4. 故障注入崩溃对话框阀（kernel32 + ucrtbase，守护式查找）
**Source:** `failure_injection_test.dart:36-60`；fixture 同款 `test/fixtures/c5_probe_cell.dart:66-126`、`test/fixtures/f2_cell.dart:44-104`
**Apply to:** 所有新故障注入 fixture（unit 与 integration 的 Windows 腿）
见 §11 逐字摘录。非 Windows no-op；缺导出降级不失败。

### S5. 证据行（门禁 grep 的紧凑 token）
**Source:** `real_plugin_test.dart:177-185`（`INTEGRATION {json}`）、`mpv_test.dart:524-542`（`C5-PROBE {"schema":...}`）
**Apply to:** 新 integration 文件（`INTEGRATION {json}` 行，键序即契约）与 mpv 层矩阵测试（新 schema token 如 `LEASE-PROBE`，一行一出口）
Nyquist 采样（研究 Validation Architecture）：最小信号 = 每出口一个租约归零布尔 + 每平台每防线一行码值；断言离散可 diff 值，不测时序概率。

### S6. api_freeze 只增纪律（extension seams + baseline 追加）
**Source:** `api_freeze_test.dart:39-54`（`_extensionSeamsPhase32`）、`:66-74`（`coreDisposed`/`disposeAsync` 登记先例）
**Apply to:** lease 文件设计约束 + 观测口（若需）
零公共成员 → 零登记；观测口 → `_extensionSeamsPhase33` 只增常量；绝不改 `_seams`/`_baseline` 既有行（Pitfall 8：删除行 = WINDOWS #7 互斥困境重演）。

### S7. 有界等待 + 弃置上报（拆除契约的既有语义域）
**Source:** `mpv.dart:374-385` 与 `:420-431`（`developer.log(level: 900)` + `.timeout(onTimeout: ...)` 继续载体）
**Apply to:** D3 裁定组合 (c) 的实现（lease 未清时 dispose 有界等待租约清零，超时弃置上报）
「按拆除契约处理」= 复用此形状：绝不抛、绝不 `Isolate.kill`、`coreDisposed` 是显式等待口。

### S8. MPV_KIT_REQUIRE_LIBMPV 硬失败契约
**Source:** `controller_channel_test.dart:26-31`（缺库 + env 置位 → `fail`，否则 skip）；`flutter-plugin.yml:95` CI 置位
**Apply to:** mpv_kit_video 新测试 group 与新 integration 文件的 skip/fail 分支
缺库是 skip；CI 置 `MPV_KIT_REQUIRE_LIBMPV=1` 时缺库是 fail——新文件照抄此守卫。

### S9. 测试验证分层（禁 mock 边界）
**Source:** `controller_channel_test.dart`（mock messenger，仅单元合法）vs `real_plugin_test.dart:1-6`（`no method-channel mocks`，integration 契约注释逐字）
**Apply to:** 全部新测试文件
`dart test`/`flutter test`（mpv_kit 与 mpv_kit_video，允许 mock 受控回包）↔ `example/integration_test/*.dart`（禁 mock，三平台 CI 腿）。分层写反 = Pitfall 9。

### S10. 新内部库文件骨架（零公共面）
**Source:** `backend_api.dart`（全 22 行，见 §1）
**Apply to:** `handle_lease.dart`
library 级 doc 注释（含「Internal helper (not exported by the barrel)」式约束声明）→ `library;` → 私有成员。不进 barrel → 反射冻结不可见 → api_freeze 零变化。

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `packages/mpv_kit_video/lib/src/handle_lease.dart` | utility | 状态机（计数互斥） | 仓库无独立「生命周期原语/计数互斥」文件先例——惯例照 `backend_api.dart`（§S10），行为语义从 `_ensureAlive`（`mpv.dart:962-965`）与 `_disposed` 闸（`video_controller.dart:500-501`）拼装；方法名由 planner 按 D1 定稿 |
| `packages/mpv_kit/test/<lease>_test.dart` | test | — | 无既有 lease 测试——形状照 `mpv_test.dart` C5 group（§9）+ `failure_injection_test.dart` 三元组纪律（§10） |

这两项均非「无任何可参照」：惯例面与断言面都有 exact 来源，只是没有同名同形文件。

---

## Metadata

**Analog search scope:** `packages/mpv_kit_video/lib/src/`、`packages/mpv_kit_video/{windows,linux,macos}/`、`packages/mpv_kit/lib/src/core/`、`packages/mpv_kit/lib/src/player/`、`packages/mpv_kit/test/`、`packages/mpv_kit_video/test/`、`example/integration_test/`、`.github/workflows/`
**Files scanned:** 约 30 个（wc -l 12 个 + 目录列举 3 批 + 定向 grep 6 次 + 全文/分段 Read 15 次）
**Reads consumed:** `video_controller.dart`、`api_freeze_test.dart`、`real_plugin_test.dart`、`backend_api.dart` 全文；`mpv.dart`（:1-75、:130-149、:255-479、:955-974）、`player.dart`（:1385-1459）、`failure_injection_test.dart`（:1-120、:660-733）、`mpv_test.dart`（:503-602）、`controller_channel_test.dart`（:1-195）、windows 插件（:1-60、:215-404）、linux 插件（:240-369）、macos 插件（:275-369）、`native-verify.yml`（:325-443）、两包 CHANGELOG 头部
**Tracked-source gate:** 全部模拟路径 `git ls-files` 核验非空（含 `packages/mpv_kit/lib/src/player/player.dart` 路径确认）
**Pattern extraction date:** 2026-12-12
**Planner 输入衔接:** 裁定 D1（lease 命名）、D2（新错误码/到达形态）、D3（dispose × 租约契约组合）、D4（bad_args message 同文）、D5（X9 复现落盘）——研究 §Decisions Needed 已列选项与倾向；本文件只供形状，不定裁定。
