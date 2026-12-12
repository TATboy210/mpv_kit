# Phase 33: LIFE C-#6 method channel 陈旧句柄守卫 - Research

**Researched:** 2026-12-12
**Domain:** method channel 线格式与错误码契约（`video_controller.dart` 严格协议校验）× Flutter engine 热重启语义（isolate 重建 vs 插件/纹理存续）× 三平台 `EncodableValue` int64 解码 × Dart 侧 lease 记账生命周期原语
**Confidence:** HIGH — 线格式、三平台 Create handler、lease 挂点全部为逐行源码证据（本会话直接读取，附 `path:line` 与逐字引用）；engine 热重启语义为官方文档 + tracker 全文（CLAIMED 项已注明）；数值/竞态现场（在途 create × dispose 的真实交错）UNVERIFIED——那是本阶段故障测试要产出的证据，本报告只定义测什么。

**证据标注（每条结论带其一）：** **VERIFIED** = 本次直接读到源码或官方文档（附 `path:line` 与逐字引用）；**CLAIMED** = 第三方/社区陈述（附 URL，全文存 `evidence/sweep-2026-12-12/`）；**UNVERIFIED** = 未确认，阶段内必须实测（这正是 LIFE-07..09 故障测试的内容）。

<user_constraints>
## User Constraints

本阶段没有 CONTEXT.md。以下约束来自 ROADMAP Phase 33「阶段注意」（`.planning/tmp/roadmap33.md` 逐字）与 REQUIREMENTS.md 里程碑约束，不得重开：

- **用户裁定（2026-12-04，不重开）：** 保留通道句柄地址 + lease 守卫，**不改为不透明 id 注册表**——插件不链接 libmpv，没有 native 侧能把 id 解析回 `mpv_handle*`（`src/mpv_api.h`）。`research/SUMMARY.md`「Phase 3」Delivers 里的「带 per-isolate epoch 的不透明 id」是研究建议，已被该裁定取代；规划时以本节与 REQUIREMENTS LIFE-07..10 为准。
- **外科修复许可范围：** native 插件 `Create` / `instances_` 与三平台插件入口在保护面内；只做缺陷级外科改动，每项配故障测试 + golden 重新验证。
- **热重启孤儿 core（用户 2026-12-04 裁定，不重开）：** 先复现 → 定性 → 确认是缺陷才做最小外科修复，否则记为已知限制。「孤儿 core 的 `wakeup_cb` 指向已死 isolate」目前只是未验证假设（SUMMARY X9），确认前不登记为缺陷；清扫会触及插件 dispose 路径（保护面），因此只在确认缺陷后、在外科许可内进行。
- **热重启后旧 core 是泄漏而非释放**，地址指向孤儿 core 的有效内存；真实风险是每次重启泄漏一整套（已记 wontfix）、旧 isolate 已发出未处理的 `create`、以及上述未验证假设。
- **lease 记账独立成文件**（生命周期原语），方法名阶段内定稿；**不用 `NativeFinalizer`** 兜底。
- **里程碑硬约束（v0.1.10，REQUIREMENTS.md:7-14）：** 公共 API 只增不破；零新增第三方依赖；禁止 sleep / retry / 重跑直到绿；PATCH-DRIFT 字节级门禁不变；通道契约只增。
- **架构与状态机不变：** SC4——每项触及保护面的改动均配故障测试 + golden 重新验证（本地门禁：`bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `golden-freeze-29.sha256`）；API-freeze 反射测试对既有签名零变化。
- **验证分层（逐字）：** 真实插件 integration test（三平台 CI runner，无 mock channel）；Dart 侧 lease 记账为 `dart test`（`mpv_kit` 与 `mpv_kit_video`）；零句柄防线在三平台插件入口（windows / linux / macos）各有真实测试；golden 为本地门禁。
- **安全与卫生：** 零新增依赖、无包管理器安装；`GITHUB_PERSONAL_ACCESS_TOKEN` 可能存在于 env——从不打印、从不上命令行；第三方全文不复制入库（evidence 目录仅本地保留、不跟踪）；本阶段目录内只提交 RESEARCH.md 本身，不提交 evidence/、state.json、`**/.claude/**`、`**/.mimosa/**`。

### Project Constraints (from CLAUDE.md)
CLAUDE.md 只有 code-review-graph MCP 工具使用指引（本会话无该组工具，按「图与源码不一致时以源码为准」直接读源码）；无其它编码约定。
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description（REQUIREMENTS.md:110-113 原文摘引） | Research Support |
|----|-------------|------------------|
| LIFE-07 | `MpvVideoController.create` 继续经通道传句柄地址，但在途期间持有 lease（发出前 acquire、回包或回滚后 release）；`Mpv.dispose()`（含公开的 `player.mpv.dispose()` 路径）在 lease 未清零时按拆除契约处理，「create 在途期间 dispose」成为有类型的失败且 native 侧零解引用 | §2 lease 挂点逐行核实（acquire/release 的全部出口清单）、§3 拆除契约衔接（`disposeAsync`/`coreDisposed` 语义 + player.dart hook 屏障）、§4 native 能/不能验证什么（零句柄 vs 陈旧句柄的边界） |
| LIFE-08 | 三平台插件统一拒绝零句柄（`bad_args`），补上 Windows 当前缺失的检查；对未知 / 陈旧 id 的 `dispose` 是干净的 no-op | §1.3 三平台 Create handler 对照表（Linux :305-308 / macOS :327 已有零检查，Windows :351 缺失——逐字引用）；§1.4 `no_texture` 共用闸门的拆分方案（dispose 单独豁免） |
| LIFE-09 | 模拟热重启后，旧 isolate 发出的在途 `create` 被有类型地拒绝（不产生纹理、零解引用） | §5.2 engine 热重启语义（isolate 亡、engine/插件/纹理存续、在途回复被丢弃）；§7 故障注入设计（真实热重启不可测 → 序列模拟 + 有类型拒绝断言） |
| LIFE-10 | 每项触及保护面的改动均配故障测试 + golden 重新验证；架构与状态机不变；通道契约只增 | §Validation Architecture（三层验证矩阵）、§8 api_freeze 影响分析（lease 文件零公共成员 → 反射测试零变化） |
</phase_requirements>

## Summary

C-#6 的缺陷面由三块拼成，本轮全部取得源码级定性。**第一块：Windows 插件是三平台中唯一缺零句柄检查的入口。** `create` 的 Dart 侧把 `player.mpv.handle.address` 与 9 个符号地址作为 int 传入（**VERIFIED** `packages/mpv_kit_video/lib/src/video_controller.dart:186-190`）；Linux 在解析出 `handle` 后有 `if (!handle) → bad_args`（**VERIFIED** `linux/mpv_kit_video_plugin.cc:305-308`），macOS 同样有 `handle.longLongValue == 0 → bad_args`（**VERIFIED** `macos/Classes/MpvKitVideoPlugin.mm:327`），而 Windows 把 `ToInt(*handle)` **直接** `reinterpret_cast<mpv_handle*>` 传给渲染器（**VERIFIED** `windows/mpv_kit_video_plugin.cpp:351`），零值畅通无阻——且 Windows 的 `ToInt` 对**任何非 int32/int64 变体**（String、null、bool）**静默归零**（**VERIFIED** `:43-47`），类型错误也变成了零句柄。与之对照，9 个符号地址已有表级零守卫（`MpvApi::Load` 的 `if (addresses[i] == 0) return false;`，**VERIFIED** `src/mpv_api.h:46-47`），句柄是唯一无守卫的指针输入。**第二块：native 侧只能识别「零」，不能识别「陈旧」。** 插件不链接 libmpv（`mpv_api.h:1-3` 的设计注释），没有任何注册表能把地址解析回 `mpv_handle*`——这正是用户裁定保留地址 + lease 的原因。零检查只挡住平凡的死句柄；「dispose 后旧地址被解引用」这一真正的 UAF 窗口只能由 **Dart 侧 lease**（dispose 在 lease 未清零时不进入拆除）关闭——热重启孤儿 core 的地址指向**有效内存**（泄漏而非释放，裁定逐字），所以热重启后的陈旧 create 甚至不会崩溃，而是对着孤儿 core 建出孤儿渲染上下文——这是行为缺陷而非 UAF，正是「先复现定性」裁定的对象。**第三块：engine 对热重启没有任何插件侧通知或序列化保证。** 热重启杀掉并重建 root isolate，engine shell、插件实例、纹理注册表全部存续；旧 isolate 的在途 method call 回复被路由进死 isolate 的信使后**静默丢弃**，Future 永不完成；插件热重启 hook 至今不存在（flutter/flutter #10437 open 自 2017、#75528 open 自 2021——后者的 issue 正文描述的「recreate 出第二个 audio context 而前一个未销毁」正是 C-#6 的崩溃类）。因此 LIFE-09 的「有类型地拒绝」不能依赖 engine，只能由本阶段的两道防线实现：Dart lease（拆毁与在途 create 互斥）+ native 零检查（平凡死句柄），并以故障测试证明序列。

**Primary recommendation:** 按「通道契约只增」做三件事——(1) **Windows 补零句柄检查**：在 `Create` 的参数解析处（`mpv_kit_video_plugin.cpp:327` 一带）对 `ToInt(*handle) == 0` 返回 `bad_args "symbols/handle"`，与 Linux/macOS 逐字同码同文；(2) **dispose 豁免 `no_texture` 闸门**：三平台把 `dispose` 从共用的 `instances_` 查找（Windows :252-255 / Linux :253-257 / macOS :287-290）中拆出——查无此 id 时回 `Success`（干净 no-op），其余方法语义不变；(3) **Dart lease 记账独立成新文件**：`create` 在 `_channel.invokeMapMethod` 前 acquire、在**全部**出口（成功响应、协议校验失败 `:207`、`_rollback` :301-305、通道异常）release；`dispose`/`disposeAsync` 入口在 hook 屏障之后、拆除起点之前检查 lease。新错误码走 `PlatformException`（严格校验 ：194-213 只护成功响应，错误路径无需改动）；lease 文件零公共成员 + 观测口走同库扩展（32 的 WINDOWS #7 先例），api_freeze 零变化。

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| 零句柄拒绝（`bad_args`） | native 插件入口（三平台 `Create` handler） | — | native 是指针输入的第一站；检查必须在 `reinterpret_cast` 之前（Windows :351 现状缺失） |
| 陈旧句柄防护（dispose × 在途 create 互斥） | Dart `MpvVideoController.create` + lease 原语（新文件） | Dart `Mpv`/`disposeAsync` 入口 | native 无注册表无法识别陈旧地址（裁定依据）；互斥只能建在持有两侧对象引用的 Dart 层 |
| 「create 在途期间 dispose」的有类型失败 | Dart lease 原语 | — | 拆除契约（Phase 32 的有界/弃置上报/typed 语义）在 Dart 侧，lease 是它的一个输入 |
| 未知 / 陈旧 textureId 的 `dispose` no-op | native 插件入口（三平台 `Handle`/`handleMethodCall`） | — | id→instance 注册表（`instances_`）就在 native；豁免点在共用闸门处 |
| 热重启孤儿 core 的复现与定性 | Dart 故障测试（`dart test` + integration） | — | 序列可在测试内构造；「是否缺陷」的定性是阶段内裁定，修复仅在外科许可内 |
| 纹理 / 渲染上下文生命周期 | native（`instances_` + texture registrar） | Dart `_live` 路由表 | 纹理注册在 native；Dart `_live`（video_controller.dart:152）只做事件路由 |
| 在途回复的命运（热重启后） | Flutter engine | — | engine 决定 isolate 亡后回复被丢弃；插件侧不可改变，只能设计成不依赖它 |

<standard_stack>
## Standard Stack

零新增依赖（里程碑硬约束）。本阶段不安装任何包，只用仓库已有之物：

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| `package:test` / `flutter_test` | 1.32.0 / Flutter 3.38+（仓库解析值） | lease 记账 `dart test`（mpv_kit、mpv_kit_video）+ 三平台 integration test | 仓库全部既有测试框架；`controller_channel_test.dart` 已有「受控回包」的 mock messenger 惯例（仅单元测试合法，integration 禁 mock） |
| `package:ffi` | 2.2.0 | 既有 FFI 绑定（`bindings` 表），lease 检查不新增任何符号 | 既有，不改绑定表 |
| libmpv（vendored v0.42.0，client API 2.6） | bundle v0.1.9 钉住 | 真实插件 integration test 的被测对象；本阶段零新增命令/属性 → 依赖测试约束不新增项 | 三平台 bundle 已在 CI（`native-verify.yml` 六腿 + `flutter-plugin.yml`） |
| Flutter engine method channel（StandardMethodCodec） | Flutter >= 3.38.0（pubspec 下限，**VERIFIED** `packages/mpv_kit_video/pubspec.yaml` environment 块） | 线格式载体；`PlatformException` 是错误码的 Dart 侧到达形态 | 既有通道，只增不改 |

**Installation:** 无。**Package Legitimacy Audit 不适用**（无新增 npm/PyPI/crates/pub 依赖）。

**Version verification（VERIFIED 本会话）：** `packages/mpv_kit_video/pubspec.yaml` environment：`sdk: ^3.10.0` + `flutter: ">=3.38.0"`（注释注明 mpv_kit_libs build hook 需要 Dart 3.10 / Flutter 3.38）；`packages/mpv_kit/pubspec.yaml` environment：`sdk: ^3.10.0`，依赖仅 `ffi: ^2.2.0`。`packages/mpv_kit_video/` 无 `dart_test.yaml`（默认配置）；`flutter-plugin.yml:95` 在 CI 置 `MPV_KIT_REQUIRE_LIBMPV=1` 使 channel 测试对缺库硬失败。
</standard_stack>

## 1. 线格式与错误码定稿约束（research 问题 1）

### 1.1 严格协议校验逐行读取（VERIFIED `video_controller.dart:186-213`）

`create` 的发出与响应验证：

```dart
// :186-190 —— 发出：句柄地址 + 9 符号地址 + renderer 名
final result = await _channel.invokeMapMethod<String, Object?>('create', {
  'handle': player.mpv.handle.address,
  'symbols': [for (final s in _symbols) lib.lookup<Void>(s).address],
  'renderer': requested.wireName,
});
final textureId = result?['textureId'];
final backendName = result?['backend'];
final reason = result?['reason'];
// :194-213 —— 严格协议校验（STAB-04）：畸形/更新版插件的响应必须是
// PlatformException，绝不是 TypeError；garbage backend 是协议中断而非降级
if (textureId is! int ||
    backendName is! String ||
    (!_gpuWireNames.contains(backendName) &&
        backendName != 'software') ||
    (reason != null && reason is! String)) {
  if (textureId is int) await _release(textureId);
  throw PlatformException(
    code: 'render_init',
    message: 'malformed create result',
    details: 'textureId: ${textureId.runtimeType}, ...',
  );
}
```

**新错误码/线格式的对齐约束（定稿规则，全部由这段代码推出）：**

1. **错误路径零改动即兼容。** `_gpuWireNames = {'d3d11', 'opengl', 'vulkan'}`（**VERIFIED** `:159`）与 `!= 'software'` 只校验**成功响应**的三个字段类型；native 以 `result->Error(...)` 回答时 `invokeMapMethod` 直接抛 `PlatformException(code: ...)`，**不经过 ：194-213**。所以新增错误码（如零句柄已有 `bad_args`、或本阶段为「create 在途被拒」引入的新码）不需要也不应该改动这段校验。
2. **成功响应的形状不可变，只能加键。** `{textureId: int, backend: String ∈ {d3d11,opengl,vulkan,software}, reason: String?}` 是校验的全体输入；校验用 `result?['key']` 取键，**多出的键被静默忽略**——线格式「只增」在此处是字面安全的（加键不触发协议中断）。改类型/改语义（如 textureId 变 String）= 协议中断 = 禁止。
3. **新错误码必须避开既有语义。** Dart 侧若要按码分派（如把「create 在途被拒」与「渲染后端全败」区分开），新码不能复用 `render_init`（它已被 :207 的畸形响应路径与 native 的「no usable render backend」占用）。码是自由字符串（StandardMethodCodec 无注册表），唯一约束是仓库内不撞名且文档化。
4. **`_release(textureId)`（:266-272）是 rollback 通道，同样走 `dispose` 方法**——`no_texture` 改为 no-op 后此路径行为不变（它本来就吞掉全部异常）；但 `_release` 只在 `textureId is int` 时调用，零句柄被拒的 create **不会**走到 `_release`（还没拿到 textureId）——native 零检查返回 `bad_args` 时**不得已产生纹理为前提**，这正与 SC3「不产生纹理」对齐。

### 1.2 现有错误形态清单（bad_args 类，三平台对照，全部 VERIFIED 本会话）

| 错误码 | Windows（`mpv_kit_video_plugin.cpp`） | Linux（`mpv_kit_video_plugin.cc`） | macOS（`MpvKitVideoPlugin.mm`） | Dart 侧到达形态 |
|---|---|---|---|---|
| `bad_args` | `"expected a map"`（:222）；`"symbols/handle"`（:327）；`"width/height"`（:293） | `"expected a map"`（:246）；`"symbols/handle"`（:284, :306） | `"expected a map"`（:280）；`"symbols/handle"`（:328） | `PlatformException(code: 'bad_args')` |
| `bad_symbols` | `"libmpv symbol table incomplete"`（:331-332） | 同文（:295-297） | 同文（:337-340） | 同上 |
| `render_init` | `"no usable render backend"`（:357-359）；`"texture registration failed"`（:388） | 同文（:331, :348） | 同文（:372-374） | 同上 |
| `no_texture` | `"unknown textureId"`（:254-255） | 同文（:255） | 同文（:290） | 同上 |
| 未实现方法 | `result->NotImplemented()`（:319） | `fl_method_call_respond_not_implemented`（:277） | `FlutterMethodNotImplemented`（:320） | `MissingPluginException` 族 |
| Dart 侧自产 | — | — | — | `'render_init' / 'malformed create result'`（:207-209，严格校验的协议中断形态） |

**唯一的平台间行为差异（缺陷本体）：** 零句柄检查 Linux 有（:305-308）、macOS 有（:327）、**Windows 无**（:351 直接 cast）。三平台错误码词汇表本身完全一致——「通道契约只增」不需要新增错误码词汇即可达成 LIFE-08（零句柄复用 `bad_args`，与既有两平台逐字同码同文 `"symbols/handle"`）。

### 1.3 三平台 Create handler 逐字对照（VERIFIED）

| 平台 | 句柄解析 | 零检查 | 引用 |
|---|---|---|---|
| Windows | `ToInt(*handle)`（int32/int64 变体皆收，**其余类型静默归 0**） | **无** —— `reinterpret_cast<mpv_handle*>(static_cast<intptr_t>(ToInt(*handle)))` 直接进 `VideoRenderer` 构造 | `:43-47`（ToInt）、`:351`（cast） |
| Linux | `IntArg(args, "handle")`（`FL_VALUE_TYPE_INT` 检查，否则 0） | `if (!handle) { Error(call, "bad_args", "symbols/handle"); return; }` | `:220-224`（IntArg）、`:305-308`（检查） |
| macOS | `[args[@"handle"] isKindOfClass:NSNumber.class]`（非 NSNumber 直接 nil → 报错） | `if (!symbols || !handle || handle.longLongValue == 0) → bad_args "symbols/handle"` | `:326-330` |

**符号地址侧（对照）：** `MpvApi::Load` 三平台共用（`src/mpv_api.h:33-51`）：`if (count != kSymbolCount) return false;`（`kSymbolCount = 9`，:30）+ 逐符号 `if (addresses[i] == 0) return false;`（:46-47）→ 失败统一 `bad_symbols`。**符号侧无需任何改动**；本阶段 native 改动面只剩 Windows 句柄零检查 + 三平台 dispose 豁免。

### 1.4 `no_texture` 共用闸门的拆分（LIFE-08 后半，VERIFIED 现状）

三平台的**所有**非 create 方法（setSize / setIccProfile / dispose / stats / debugFrameProbe）都先过 `instances_` 查找、查无即 `no_texture`：

- Windows `:252-255`：`const EncodableValue* id_v = Arg(*args, "textureId"); auto it = ...; if (it == instances_.end()) return result->Error("no_texture", "unknown textureId");`
- Linux `:253-257`：同构（`IntArg` + find + `no_texture`）
- macOS `:287-290`：`MpvKitTexture* texture = textureId ? _instances[textureId] : nil; if (!texture) → no_texture`

**LIFE-08 要求 dispose 例外：** 查无此 id 的 `dispose` 回 `Success`（干净 no-op）。**兼容性论证：** Dart 侧没有任何路径依赖 dispose-unknown-id 的 `no_texture` 错误——`_release()` 吞掉全部异常（`video_controller.dart:269-271` `on Object` 注释「rollback must not mask the original error」）；`controller.dispose()` 只对自己拥有的 id 发调用且有 `_disposed` 幂等闸（:499-501）。setSize/setIccProfile **保持** `no_texture` 不动（它们对应「活控制器收错 id」的真错误；Dart 侧的 dispose-won-the-race 吞错模式 `:460-467,486-489` 也依赖该错误存在并被打包吞掉）。**外科落点：** 在三平台的闸门处为 `dispose` 加一个先行分支（create 之后、共用查找之前），不动其它方法。

## 2. lease 挂点：acquire / release 的全部出口（VERIFIED `video_controller.dart`）

`MpvVideoController.create`（:171-261）从发出到返回的**全部出口**——lease release 必须覆盖每一条：

| # | 出口 | 位置（VERIFIED） | 现状行为 |
|---|---|---|---|
| 1 | 成功响应 + 校验通过 + 后续装配全成 | :215-256 | 返回 controller（`_live[textureId]` :224 + `addDisposeHook` :225） |
| 2 | 成功响应但装配抛错 | :257-260 `on Object { await controller._rollback(); rethrow; }` | `_rollback`（:301-305）= `_live.remove` + `removeDisposeHook` + `_release(textureId)` |
| 3 | 成功响应但协议校验失败 | :198-214 | `textureId is int` 时 `_release(textureId)`；抛 `'render_init'/'malformed create result'` |
| 4 | native 错误响应（`bad_args`/`bad_symbols`/`render_init`/本阶段新码） | `invokeMapMethod` 抛 `PlatformException` | 无 textureId，无 native 侧产物（零句柄路径保证） |
| 5 | 通道级失败（`MissingPluginException` 等——插件未注册、engine 拆除中） | 同上抛出点 | 同上 |

**acquire 点：** `_channel.invokeMapMethod` 调用**之前**（:186 之前、`_applyShaderCacheDir`（:184，会触碰 `player.mpv` 的属性入口）之后——顺带约束：lease acquire 应在一切对 `player.mpv` 的调用之前还是之后由 planner 定，但必须先于 invoke）。**release 语义：** try/finally 或等价结构覆盖出口 1-5；出口 4/5 没有 native 产物，release 即完事。**dispose 侧检查点（Phase 32→33 联合验收的落点，VERIFIED）：** `Player._dispose()` 先 await 全部 dispose hook 再进 `mpv.disposeAsync()`（32-04 换载体后 barrier 注释「hooks stay first」逐字保留，32-04-SUMMARY「player.dart 第 5 步换载体 await mpv.disposeAsync()：「hooks stay first」屏障逐字保留（Phase 33 联合验收点不动）」）——lease 检查在**全部 hook 完成之后、异步拆除起点（`disposeAsync` 进入）之前**：此刻 controller hook（若 controller 已建）已跑完、`create` 在途的租约是唯一可能未清的项。`Mpv.dispose()`（同步，`mpv.dart:262-271`）与 `disposeAsync()`（:301-432）两个入口都要看 lease；「在 lease 未清零时按拆除契约处理」的拆除契约 = Phase 32 已裁定的语义（有界、弃置上报、绝不抛、`coreDisposed` 显式等待，`mpv.dart:447-456`）。

## 3. Phase 32→33 联合验收的接口面（VERIFIED 本会话，mpv.dart 现行代码）

- **`handle` 是公开裸字段**：`final Pointer<MpvHandle> handle;`（**VERIFIED** `mpv.dart:137-138`，dartdoc「原始 `mpv_handle*`，可传给渲染插件等原生代码」）——create 传地址的唯一来源，本阶段不改其存在。
- **`dispose()` 六步拆分**：`dispose()` 本体四行编排 `_disposePrologue()` → destroy → `_disposeEpilogue()` → `_completeCoreDisposed()`（**VERIFIED** `mpv.dart:262-271`）；`disposeAsync()` 同序但 destroy 由 v1 握手承载、SHUTDOWN 等待以 `_coreDisposedBoundUs = 120000` 封顶（**VERIFIED** :467）、幂等不抛（:288-290 dartdoc 逐字「Idempotent like [dispose] and never throws」）。
- **`coreDisposed`**：`Future<void> get coreDisposed`（**VERIFIED** :447-456）——「`disposeAsync()` 返回 ≠ core 已消失」窗口的显式等待（RULING D2 adopt）。**lease 与它的关系：** create-in-flight 的租约是「core 正在被请求创建渲染上下文」的窗口，dispose 入口看到租约未清即进入拆除契约（等待或拒绝），不需要新等待原语——`coreDisposed` 已是拆除完成面的公共口。
- **`_ensureAlive` 门**：`if (_disposed) throw StateError('Mpv has been disposed');`（**VERIFIED** `mpv.dart:962-965`）——既有 Dart 侧防迟调原语；lease 是它在「dispose 与 create 竞争」维度的正交补充（`_ensureAlive` 挡 disposed-之后，lease 挡 disposed-进行中）。
- **api_freeze 基线**：`disposeAsync`/`coreDisposed` 已在 `_baseline`（**VERIFIED** `api_freeze_test.dart:66-68` 注释与登记）；观测口 `disposePlatformBlockUsForTesting`/`pumpStoppedForTesting` 走同库扩展 + `_extensionSeamsPhase32` 只增常量（**VERIFIED** :39-54，WINDOWS #7 先例）。**本阶段推论：** lease 文件若零公共成员（模块内私有 + 被 `video_controller.dart`/`mpv.dart` 以 import 引用），api_freeze 反射测试零变化；若需观测口（如「当前租约计数」供故障测试断言），照 WINDOWS #7 落法加 `_extensionSeamsPhase33`，不碰 `_seams`。

## 4. native 能验证什么、不能验证什么（定稿约束的核心边界）

1. **能：零。** 三平台对 `handle == 0` 的检查是唯一的 native 侧句柄有效性判据（LIFE-08 补齐 Windows 后三平台齐备）。
2. **不能：陈旧非零地址。** 插件不链接 libmpv、没有 `mpv_handle*` 以外的任何句柄注册表（**VERIFIED** `mpv_api.h:1-3`「The plugin never loads libmpv itself, so there is exactly one copy of the library in the process」+ 裁定原文「插件不链接 libmpv，没有 native 侧能把 id 解析回 `mpv_handle*`」）。native 无法区分「活 core 的地址」「已释放的地址」「孤儿 core 的地址」——三者都是普通整数。
3. **推论（编码进研究结论）：** 陈旧句柄防线**必须**建在 Dart lease：dispose 在租约未清时不让 core 死亡，create 的在途窗口内句柄按构造有效；native 零检查只兜「平凡错误输入」（含 Windows `ToInt` 类型静默归零的形状）。SC1 的「native 侧零解引用」因此不是「native 主动验证」，而是「Dart 侧互斥使解引用不可能发生 + 故障测试证明」。
4. **热重启特例（裁定逐字）：** 「热重启后旧 core 是泄漏而非释放，地址指向孤儿 core 的有效内存」——热重启后的陈旧 create 会**成功**建出孤儿渲染上下文（行为缺陷/泄漏），不是 UAF。零检查挡不住它、也不该挡（地址合法）；有类型拒绝它的是新 isolate 的 lease 状态（新 isolate 无旧租约，但其 create 若使用旧 isolate 泄漏的地址，只能靠「先复现定性」流程处置——见 §5.3）。

## 5. Flutter engine 热重启语义（research 问题 2）

### 5.1 机制结论

| 事实 | 状态 | 依据 |
|---|---|---|
| 热重启杀掉并重建 root isolate；Dart 侧全部静态状态清零（`_live`、`_handlerInstalled`、lease 状态归零） | CITED（官方文档语义） | docs.flutter.dev/tools/hot-reload（「hot restart」节：state 复位、isolate 重建） |
| engine shell、platform 线程、插件实例、纹理注册表**全部存续** | CLAIMED（tracker/社区一致陈述 + 本插件代码结构推论：`instances_` 是插件 C++ 对象成员，随插件析构而非 isolate） | flutter/flutter #10437、#75528 正文；本插件注册方式（`MpvKitVideoPluginCApiRegisterWithRegistrar`，插件生命周期 = engine 生命周期） |
| 旧 isolate 的在途 method call：插件照常处理并回复；回复路由进死 isolate 的信使 → **静默丢弃**；旧 Future 永不完成、不报错 | CLAIMED | #119207/#13937（platform message 路由语义）+ WebSearch 汇总（「pending futures are effectively abandoned… no error delivered」）；**UNVERIFIED 部分：逐引擎版本的丢弃机制未读 engine 源码，阶段内不需要依赖其精确性——测试断言的是新序列的行为，不是回复的去向** |
| Dart 侧 method call handler 热重启后清零，需重新 set | CITED | flutter/flutter #23904（native→Dart handler 丢失的官方确认） |
| 插件没有任何 hot restart / hot reload 通知或 hook | VERIFIED（tracker 状态） | flutter/flutter **#10437**（open，2017-06-01，「Do plugins need to know about hot reload and hot restart?」，30 评论至今 open）；**#75528**（open，2021-02-05，「Add hot restart hooks to support dart:ffi」——正文逐字：「a hot restart may cause a native crash as recreating the SoundSystem will cause another audio context to be created without destroying the previous one」） |
| engine 侧序列化保证（在途调用与 isolate 亡的顺序化） | **不存在** | #75528/#10437 的 open 状态即否定：engine 不为插件序列化任何东西 |

### 5.2 对 LIFE-09 的直接推论（测试设计约束）

真实热重启**无法**在 `flutter test` harness 内触发（hot restart 是 `flutter run`/IDE 的开发期操作）。因此 SC3 的「模拟热重启」= **序列模拟**：在真实插件 integration test 中构造「create 在途 + 拥有方停止参与（放弃等待）+ 核心拆除（或新玩家创建）+ 断言：(a) 无新纹理产生（native 侧无 `RegisterTexture` 新增——可经 `stats` 或纹理计数旁证），(b) 有类型拒绝（`PlatformException` 而非 crash），(c) 进程存活零解引用」。**三平台 CI 腿上的真实插件**跑这条（无 mock channel），与现有 `real_plugin_test.dart` 同型（INTEGRATION {json} 证据行惯例，**VERIFIED** `example/integration_test/real_plugin_test.dart:1-20` 的契约注释）。Dart 侧 lease 记账的交错用受控回包（`controller_channel_test.dart` 的 mock messenger 惯例——**仅单元测试合法**；integration 禁 mock，验证分层逐字）。

### 5.3 孤儿 core 与 X9 假设的边界（裁定复述，不新增结论）

- 孤儿 core 的地址**有效**（泄漏）→ 「create 打到孤儿地址」是行为缺陷（孤儿渲染上下文 + 每次重启泄漏一整套，已记 wontfix）。
- 「孤儿 core 的 `wakeup_cb` 指向已死 isolate」是 SUMMARY X9 的**未验证假设**：本阶段第一步是复现定性（在测试中构造「不 dispose 即弃 isolate」的序列，观察孤儿 core 是否回调进已失效的 `NativeCallable`）；**确认缺陷前不登记、不动插件 dispose 路径**（清扫触及保护面，外科许可内才做）。

## 6. NativeFinalizer 生命周期（research 问题 3——只引用更新，不重复取证）

- sdk#64897（VM crash in `RunAndCleanupFinalizersOnShutdown`…）**2026-12-12 复核：仍 open**，labels `area-vm,crash`，5 评论（**VERIFIED** gh api 直查，`evidence/sweep-2026-12-12/`）。32-RESEARCH §3.5 的定性（禁 `NativeFinalizer` 兜底：sdk#64897 开放崩溃 + 台账 CLAIMED 析构竞争 + 用户裁定）**无需任何更新**；本阶段沿用三重理由，裁定「不用 `NativeFinalizer` 兜底」继续成立。

## 7. Windows `EncodableValue` 的 int64 解码（research 问题 4）

### 7.1 线格式规则（CITED 官方文档）

StandardMessageCodec 对 Dart `int`：32 位二补可表示 → int32 编码；否则 int64（**CITED: api.flutter.dev/flutter/services/StandardMessageCodec-class.html**——「java.lang.Integer for values that are representable using 32-bit two's complement; java.lang.Long otherwise」的 Dart/C++ 同构规则）。**推论：** `handle.address` 在 64 位进程通常 > 2^31，但**不被保证**（小分配可落在低地址）——Dart 侧无法预测通道上它是 int32 还是 int64 形态。**这就是 Windows `ToInt` 同时收 int32_t/int64_t 两个 variant 的原因**（**VERIFIED** `:43-47`），任何新守卫必须放在 `ToInt` 归一**之后**，不得假设编码形态。

### 7.2 三平台接收对照（VERIFIED，与 §1.3 互补）

| 平台 | 接收 API | 类型容错 | 归一后 |
|---|---|---|---|
| Windows | `std::get_if<int32_t>` / `std::get_if<int64_t>`（EncodableValue variant） | 其余 variant（String/null/bool/…）**静默归 0** | `int64_t`（经 ToInt） |
| Linux | `fl_value_get_type(v) == FL_VALUE_TYPE_INT`（FlValue int 恒 gint64） | 非 INT 归 0（IntArg） | `int64_t` |
| macOS | `isKindOfClass:NSNumber` + `longLongValue` | 非 NSNumber → nil → `bad_args`（macOS 在 Create 入口直接拒非数） | `int64_t`（longLongValue） |

**安全接收模式（已是两平台现状、Windows 待补）：** 归一 → `if (value == 0) → bad_args` → 才 `reinterpret_cast<mpv_handle*>(static_cast<intptr_t>(value))`。**intptr_t 截断：** 三平台都经 `intptr_t`（64 位平台上与 int64_t 等宽）——无截断风险；32 位目标不在本仓库支持矩阵（移动端 Out of Scope）。

## 8. Sweep：engine tracker 与同类插件守卫模式（research 问题 5）

全部原文存 `evidence/sweep-2026-12-12/`（gh api 抓取，经本地代理 `http://127.0.0.1:7897`，keyring 登录 token 未打印未上命令行）：

| # | 标题（状态，日期） | 与本阶段的关系 |
|---|---|---|
| [flutter/flutter#10437](https://github.com/flutter/flutter/issues/10437) | Do plugins need to know about hot reload and hot restart?（**open**，2017-06-01） | 插件热重启通知缺失的鼻祖 issue——engine 不会通知插件，防线只能插件自建 |
| [flutter/flutter#75528](https://github.com/flutter/flutter/issues/75528) | Add hot restart hooks to support dart:ffi（**open**，2021-02-05） | 正文逐字描述「hot restart 可能 native crash：重建时又建一个 context、旧的没销毁」——C-#6 崩溃类的官方 tracker 在案样本；hook 至今不存在 → 本阶段 lease 是插件自建防线 |
| [flutter/flutter#194930](https://github.com/flutter/flutter/issues/194930) | [Impeller] Vulkan context of a destroyed FlutterEngine is never released while a background isolate is alive（open，2026-10-21） | 同类（engine 侧）：存活 isolate 钉住已毁 engine 的原生资源——泄漏类不是 UAF，与「孤儿 core 有效内存」定性同构 |
| [flutter/flutter#197345](https://github.com/flutter/flutter/issues/197345) | Sweep live VMA resources on ContextVK destruction so surviving isolates cannot pin Vulkan devices（open，2026-11-24） | 同上的修复提案：存活 isolate 钉住资源需要显式清扫——佐证「孤儿资源清扫是独立工程」，支持「先复现定性」裁定 |
| [media-kit/media-kit#1477](https://github.com/media-kit/media-kit/issues/1477) | SIGABRT "Callback invoked after it has been deleted" when the Activity/FlutterEngine is destroyed while a Player is alive（open，2026-11-12） | **最贴近的同类插件事故**：原生侧回调打在已删除对象上——mpv_kit 的 wakeup_cb X9 假设的同类事故画像（另一个插件、另一个平台，CLAIMED 佐证不构成 mpv_kit 的定性） |
| [flutter/flutter#161614](https://github.com/flutter/flutter/issues/161614) | webview_flutter: webview does not work properly after hot-restarting many times（closed 2025-01-14） | 多次热重启后原生资源劣化的用户可见案例 |
| [flutter/flutter#43785](https://github.com/flutter/flutter/issues/43785) | [maps] MissingPluginException when calling methods on maps instance torn down on the native side（closed 2019） | native 已拆、Dart 实例尚活的调用失败形态——对应本阶段出口 5（通道级失败）的 release 覆盖必要性 |

**同类插件的守卫模式谱系（对照用，非采纳建议）：**
- **media_kit**：原生插件**链接 libmpv**，native 侧持 `mpv_handle` 做注册——即用户裁定明确不采纳的「不透明 id 注册表」形态在它那里成立、在本仓库不成立（插件不链接 libmpv 是设计约束：进程内唯一 libmpv 拷贝由 Dart FFI 持有，`mpv_api.h:1-3`）。
- **video_player 系**：资源完全 native 持有、Dart 只拿 textureId——不传裸指针，故无此缺陷类；与本仓库「句柄在 Dart、渲染在插件」的双侧架构不可比。
- **结论：** 在「Dart 持有 libmpv、插件只收地址」的架构里，lease 是唯一已知的陈旧句柄防线形态；sweep 未找到第三种模式。

## Architecture Patterns

### System Architecture Diagram

```
Dart isolate（root isolate；热重启即整层重建）
┌────────────────────────────────────────────────────────┐
│ MpvVideoController.create(player)                       │
│   1. acquire lease(mpv)          ← 新：lease 原语（新文件）│
│   2. invokeMapMethod('create',                         │
│        {handle: mpv.handle.address,                    │
│         symbols: 9 个地址, renderer})  ──通道──┐        │
│   3. 严格协议校验(:194-213)  ←──────────────────┤        │
│   4a. 成功 → _live[textureId]=c, hook 注册       │        │
│   4b. 任何失败 → release lease（全部出口 1-5）    │        │
└────────────────────────────────────────────────┼────────┘
                                                 ▼
platform 线程（isolate 亡而它存续；无序列化保证）
┌────────────────────────────────────────────────────────┐
│ 插件 Create handler（三平台）                            │
│   1. 参数解析（symbols list / handle int64 归一）        │
│   2. handle == 0 → bad_args   ← Windows 本次补上        │
│   3. MpvApi::Load（符号零守卫已有）→ bad_symbols         │
│   4. VideoRenderer(handle, …)（**解引用发生处**）         │
│   5. RegisterTexture → instances_[id] → Success         │
│   dispose：查 instances_ → 无 id = Success（no-op）      │
│              ← 三平台本次从 no_texture 闸门豁免           │
└────────────────────────────────────────────────────────┘

Mpv.dispose() / disposeAsync()
   hook 屏障（player.dart「hooks stay first」）──────┐
   → lease 未清零？→ 按拆除契约（有界/typed/上报）      │
   → lease 已清零 → 拆除起点（disposeAsync 进入）◄────┘
   （「全部 dispose hook 完成的屏障先于异步拆除的起点」：
     Phase 32→33 联合验收，屏障位置不动）
```

### Recommended Project Structure

```
packages/mpv_kit_video/lib/src/
├── video_controller.dart      # create 加 acquire/release 两点；其余不动
├── handle_lease.dart          # 新文件：lease 记账生命周期原语（阶段内定稿名）
├── mpv_video.dart             # 不动
└── backend_api.dart           # 不动
packages/mpv_kit/lib/src/core/
└── mpv.dart                   # dispose/disposeAsync 入口加 lease 检查点（先于拆除起点）
packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp   # :327 一带补零检查；dispose 豁免
packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc      # dispose 豁免（零检查已有）
packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm # dispose 豁免（零检查已有）
```

**Pattern 1: 全出口 lease release（try/finally 覆盖 5 类出口）**
**What:** lease 的 release 不挂在成功路径上，而是覆盖 §2 表的全部出口。
**When to use:** 凡「acquire → await 通道 → 多条失败出口」的形态。
**Example:**
```dart
// 骨架（方法名阶段内定稿）；出口编号对应 §2 表
final lease = HandleLease.acquire(player.mpv);
try {
  final result = await _channel.invokeMapMethod<String, Object?>('create', {...});
  // 校验(:194-213)/装配(:215-256)/rollback(:257-260) 原样
} finally {
  lease.release(); // 出口 1-5 全覆盖；成功路径先完成装配再 finally
}
```

**Pattern 2: dispose 豁免闸门（外科三平台同形）**
```cpp
// Windows 例（Linux/macOS 同构）：create 分支之后、共用 instances_ 查找之前
if (m == "dispose") {
  const EncodableValue* id_v = Arg(*args, "textureId");
  auto it = id_v ? instances_.find(ToInt(*id_v)) : instances_.end();
  if (it == instances_.end()) return result->Success();  // 干净 no-op（LIFE-08）
  // …既有 dispose 主体（:305-318）原样
}
```

### Anti-Patterns to Avoid
- **在 `ToInt`/`IntArg` 内改语义**：它们被 `textureId`/`width`/`height` 共用（Windows :253, :294）；改归一规则会波及全部方法——守卫加在 Create 的句柄解析处。
- **给陈旧地址做 native 侧「校验」**（如维护一份 Dart 曾经传来的地址集合）：就是被裁定取代的不透明注册表的变体；native 无 libmpv，无法核实任何地址。
- **为「在途拒绝」改动 ：194-213 的成功校验**：错误路径不经它；改它 = 协议中断面扩大。

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| create/dispose 互斥 | 布尔标志散在两个类里、全局锁、轮询 | 独立 lease 原语文件（计数 + acquire/release + 拆除契约钩子） | 互斥状态必须单一归属；散标志正是 C-#6 缺陷的成因形态 |
| 通道错误的类型化到达 | 自定义异常层级、解析 message 字符串 | `PlatformException.code`（StandardMethodCodec 内建） | 错误码是既有契约词汇；解析 message 是脆弱契约 |
| 「在途」的确定性测试交错 | sleep / 真时序竞态 | mock messenger 的**受控回包**（`controller_channel_test.dart` 既有惯例，仅单元测试）+ integration 的序列模拟 | 禁 sleep/retry 是里程碑硬约束；受控回包把交错变确定性 |
| 零句柄判据 | 指针对齐检查、「合法地址区间」启发式 | `== 0` 检查（Linux/macOS 现状） | 其它判据全是无据启发式，且触及「native 无法验证」边界 |
| api_freeze 兼容的观测口 | 改 `_seams`（单行字面量 → 必现删除行） | 同库扩展成员 + `_extensionSeamsPhase33` 只增常量（WINDOWS #7 先例） | 32-04 已证该落法：冻结断言零改动、裁定名逐字节保留 |

**Key insight:** 本阶段没有需要发明的东西——native 侧是把 Linux/macOS 已有的两行守卫补齐到 Windows + 一处闸门豁免；Dart 侧是把「互斥」从散落状态收拢成一个文件里的显式生命周期原语。风险全在**出口覆盖完整性**与**时序**，不在机制。

## Common Pitfalls

| # | 陷阱 | 会出什么问题 | 怎么避免 / 早期信号 |
|---|---|---|---|
| 1 | lease release 只挂成功路径 | 出口 2-5 任何一条失败 → 租约永久泄漏 → 之后**一切** dispose 被永久拒绝（比原缺陷更糟） | try/finally 结构（§Pattern 1）；故障测试逐出口覆盖（§Validation Architecture Wave 0） |
| 2 | Windows 零检查放在 `ToInt` 之外按 variant 类型分支 | 与既有 `ToInt` 双 variant 归一冲突；String 句柄绕过检查直达 cast（:351） | 检查在 `ToInt(*handle)` 归一之后：`if (ToInt(*handle) == 0) → bad_args`（与 Linux `if (!handle)` 同构） |
| 3 | dispose 豁免写成「全部方法查无 id 都 Success」 | setSize/setIccProfile 的真错误（活控制器收错 id）被吞——Dart 侧 dispose-won-the-race 的吞错逻辑（:460-467）依赖该错误存在 | 豁免**仅限 `dispose`**；故障测试断言 setSize 对未知 id 仍 `no_texture` |
| 4 | 新错误码复用 `render_init` | 与 :207 的「malformed create result」（协议中断）和 native 的「no usable render backend」语义撞车，调用方无法区分 | 新码新名（阶段内定稿），错误码词汇表（§1.2）文档化进通道契约注释（三个插件文件头都有线格式注释块，只增不改） |
| 5 | lease 检查放在 hook 屏障**之前** | 违反联合验收（「全部 dispose hook 完成的屏障先于异步拆除的起点」）——hook（含 controller.dispose 的通道调用）还没跑完就判定租约状态 | 检查点 = 全 hook 完成后、`disposeAsync` 进入前（player.dart 第 5 步换载体处的下一行）；屏障注释逐字不动 |
| 6 | 把「模拟热重启」测成「真时序竞态 + sleep」 | flaky + 违反禁 sleep | 序列模拟（§5.2）：受控回包（单元）与「放弃等待 + 后续动作」的确定性序列（integration） |
| 7 | 断言「孤儿地址 create 会崩」 | 孤儿地址**有效**（泄漏非释放）——create 会成功建孤儿上下文，不崩；错误断言让故障测试假绿/假红 | 断言面是「不产生纹理 + 有类型拒绝 + 进程存活」；「崩不崩」只是 X9 假设的观察项（先复现定性） |
| 8 | api_freeze：给 `Mpv`/`Player` 加公共 lease 方法 | `_baseline` 新增可以（只增），但若同时改既有成员行 → 删除行 → WINDOWS #7 的互斥困境重演 | lease 文件零公共成员；观测口走同库扩展 + 新只增常量（§3 推论）；`_baseline` 允许追加新名（`disposeAsync`/`coreDisposed` 先例，api_freeze_test.dart:66-68） |
| 9 | 在 `mpv_kit_video` 单元测试里用真 channel、或在 integration 里用 mock | 验证分层逐字反转——单元的 mock messenger 是既有惯例（受控回包），integration 必须 no-mock | 分层清单写进计划：`dart test`（mpv_kit + mpv_kit_video，允许 mock）↔ `example/integration_test/*.dart`（禁 mock，三平台 CI） |
| 10 | 忘了 `_release()`/`_rollback()` 也持租约的推论 | `_rollback` 在 lease release 之后调 `_release(textureId)`（通道 dispose）——次序颠倒会把「native 已 no-op」当成真释放 | release 统一在 finally 最外层；`_release` 是通道消息不是租约操作，两者正交，文档写明 |

## Decisions Needed（供 planner；裁定名建议 `checkpoint:decision`）

| # | 决策 | 裁定者 | 选项与依据 |
|---|---|---|---|
| D1 | lease 文件与方法名（「独立成文件（生命周期原语），方法名阶段内定稿」逐字授权阶段内定稿） | planner（阶段内定稿） | 文件建议 `handle_lease.dart`； acquire/release 命名跟随 Dart 惯例；零公共成员或最小公共面（后者触发 api_freeze 登记） |
| D2 | 「create 在途被拒」的错误码与到达形态 | planner | 新码（建议 `create_cancelled` 类，避免撞 §1.2 词汇）经 `PlatformException`；「有类型的失败」也可落在 create 的**返回前**抛 StateError（lease 拥有者语义）——二选一，测试面相同 |
| D3 | dispose 在 lease 未清零时的具体契约组合 | planner（「按拆除契约处理」已锁定语义域） | (a) 有界等待租约清零再拆除（沿用 `coreDisposed` bound 口径）；(b) 立即有类型失败（拒绝拆除）——SC1 的「有类型的失败」主语是「create 在途期间 dispose」这一**场景**，(a)(b) 都能推出该场景的有类型失败；(c) 混合：等待 bounded，超时弃置上报（Phase 32 discard-and-report 同构）。倾向 (c)：与拆除契约逐字同构 |
| D4 | 零句柄 `bad_args` 的 message 文本 | planner | 与 Linux/macOS 逐字同文 `"symbols/handle"`（契约只增、三平台统一的最小解）；或更精确的新 message（仍是 `bad_args` 码，message 自由）——倾向同文 |
| D5 | X9 复现的落盘与定性流程 | planner | 复现测试放 `mpv_kit/test`（真实 libmpv，dart test）还是 integration；定性结论的登记位置（CONCERNS / 已知限制节） |

## Open Questions

| # | 问题 | 状态 | 说明 |
|---|---|---|---|
| 1 | 「create 在途 × dispose」在真实三平台上的实际交错形态 | UNVERIFIED（= LIFE-07 故障测试的工作） | 单元层受控回包可确定性构造；integration 层真时序交错的出现率本报告未测，测试只断言序列结果不断言时序概率 |
| 2 | 旧 isolate 在途回复的 engine 侧精确丢弃机制 | CLAIMED（未读 engine 源码） | 不阻塞：测试断言新序列行为，不依赖回复去向；若计划需要 engine 源码级证据再定向取证 |
| 3 | X9（孤儿 wakeup_cb 打进已死 isolate）真伪 | UNVERIFIED（裁定：先复现定性） | §5.3；复现方案是 D5 的输入 |
| 4 | 热重启后新 isolate 对旧纹理 id 的 `dispose` 调用（若 app 逻辑发生） | 现状 no_texture → 本阶段改 no-op | 行为变化写进 CHANGELOG/通道契约注释（LIFE-08 附带语义，需文档化） |
| 5 | `stats`（Windows）与 `debugFrameProbe`（macOS）这类非公共方法是否也豁免闸门 | 无需求证据 | 默认**不豁免**（它们是诊断面，错误有价值）；计划里明确排除 |

**消费映射（planner 规划时回填，2026-12-12——每个 Open Question 的承接任务）：** Q1 → 33-02（单元层受控回包两种先后交错）与 33-04（integration 序列模拟，outcome 字段记录而非单一化断言）；Q2 → 不阻塞任何任务（33-04 的断言面按 A4 定稿即不依赖回复去向；若执行中需要 engine 源码级证据再定向取证）；Q3 → 33-05（复现仪器 + 定性检查点，RULING X9）；Q4 → 33-03（三平台 dispose no-op 豁免）+ 33-04（dispose-noop 行为断言）+ 33-06（CHANGELOG/契约注释文档化）；Q5 → 33-03（stats/debugFrameProbe 不豁免——豁免仅限 dispose 的结构门）。

## Assumptions Log

| # | Claim | 标注 | Section | Risk if Wrong |
|---|---|---|---|---|
| A1 | 热重启时插件 C++ 对象（含 `instances_`）存续（未逐平台读 embedder 生命周期源码，由插件注册方式 + tracker 陈述推出） | CLAIMED | §5.1 | 若某平台插件实例随 isolate 重建，LIFE-08 的 no-op 豁免仍正确（查无 id → Success），但「纹理泄漏 wontfix」定性需复核 |
| A2 | `example/integration_test/` 的 CI 腿（native-verify :333/:342/:351/:410/:428）可自然携带新增 integration 文件（零 workflow 改动） | VERIFIED（步骤清单 grep 本会话）+ ASSUMED（新文件是否被显式列出——已核实为逐文件列出，**新文件需加行**） | §Validation Architecture | 若遗漏加行，新测试本地绿但 CI 不跑——计划的 verify 门必须 grep workflow 步骤清单 |
| A3 | `PlatformException` 对新错误码的到达形态在三平台一致（错误码经 StandardMethodCodec 原样传输） | ASSUMED（codec 规则 CITED，三平台错误路径未逐一运行验证） | §1.1 | 若某平台 codec 包装异常，Dart 分派需适配；故障测试首条即验证到达形态 |
| A4 | integration 的「不产生纹理」可用现有可观测面断言（如纹理注册失败的错误路径 / `stats` 计数不变） | ASSUMED（stats 是 Windows-only 诊断面；跨平台断言面需计划时敲定） | §5.2 | 若无可观测面，断言退化为「create 调用本身 typed 失败 + 进程存活」（仍满足 SC3 字面） |
| A5 | lease 检查点放 player.dart 第 5 步换载体处的下一行即满足联合验收（「屏障先于异步拆除起点」） | VERIFIED（player.dart 换载体是 32-04 落地的唯一修改点，屏障注释逐字保留）+ ASSUMED（「下一行」与「disposeAsync 进入前」等价——若 planner 选择在 mpv.dart 内部检查，同样满足） | §3 | 低风险：两个落点语义等价，计划择一即可 |

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Dart SDK | `dart test`（lease 记账） | ✓ | 3.14.2 stable（32-RESEARCH §5.3 同机核实，本会话未变） | — |
| Flutter SDK | `flutter test`（mpv_kit_video 单元 + example integration） | ✓ | >= 3.38.0（pubspec 下限，本机 `flutter --version` 于 32 阶段核实） | — |
| 真实 libmpv（Windows x64） | 全部故障测试 | ✓ | 钉住 bundle v0.1.9（`MPV_KIT_LIBMPV_PATH` + PATH 前置惯例） | — |
| 真实 libmpv（macOS/Linux） | 三平台 integration（LIFE-08/09 真实测试腿） | ✗（本机） | — | hosted `native-verify.yml` integration-test job（**VERIFIED** :333 linux / :351 windows / :342,410 macos 现行步骤）——**新 integration 文件需在 workflow 步骤中加行（A2）** |
| `flutter-plugin.yml` 单元腿 | mpv_kit_video channel 测试（`MPV_KIT_REQUIRE_LIBMPV=1`） | ✓ | 现行（:95-107） | — |
| golden 本机门禁 | LIFE-10 | ✓ | `bash build/phase24/goldens/run_all.sh` + `sha256sum -c` 对 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`（32 阶段复验全绿的同一门禁） | — |
| GitHub API（代理 127.0.0.1:7897） | 本 sweep | ✓（本轮已完成，无需复跑） | gh keyring 登录；token 不打印不上命令行 | 不可达时社区结论保持 CLAIMED |

**Missing dependencies with no fallback:** 无（零新增依赖；真实热重启不可测是**测试设计约束**不是环境缺失——序列模拟覆盖）。
**Missing dependencies with fallback:** macOS/Linux 数值与行为全部来自 hosted CI（31/32 已验证该路径，attempt-1 纪律沿用）。

<validation_architecture>
## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `package:test` 1.32.0（`dart test`，VM，真实 libmpv——mpv_kit 侧）；`flutter_test`（mpv_kit_video 单元，mock messenger 受控回包，headless libmpv）；`integration_test`（example，真实插件，禁 mock） |
| Config file | `packages/mpv_kit/dart_test.yaml`（tag：`lifecycle` 默认 skip；`failure-injection` 正常跑）；`packages/mpv_kit_video/` 无 dart_test.yaml（默认全跑）；CI 以 `MPV_KIT_REQUIRE_LIBMPV=1` 使缺库硬失败（`flutter-plugin.yml:95`） |
| Quick run command | `cd packages/mpv_kit_video && flutter test test/controller_channel_test.dart test/video_controller_test.dart` + `cd packages/mpv_kit && dart test test/<lease 测试文件>.dart` |
| Full suite command | `cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`；`cd packages/mpv_kit && dart analyze --fatal-infos && dart test`；`cd example && flutter test integration_test/<新增文件>.dart -d <target>`（本地）|

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | 可观测的通过信号 | 环境 | File Exists? |
|--------|----------|-----------|-------------------|---|---|---|
| LIFE-07（lease 记账） | acquire 先于 invoke、release 覆盖出口 1-5；dispose 在租约未清时按拆除契约处理；「create 在途期间 dispose」= 有类型失败 | Dart 单元（受控回包构造确定性交错——mock messenger 持有 create 回包不放，测试驱动 dispose，再放行回包） | `cd packages/mpv_kit_video && flutter test test/controller_channel_test.dart`（新增 group）；`cd packages/mpv_kit && dart test test/<lease>_test.dart`（mpv 层契约） | 每条出口一条断言：租约计数归零、dispose 入口的行为符合 D3 裁定组合、抛出的是 typed 错误非 crash | 本机 + CI 单元腿 | ❌ Wave 0 |
| LIFE-07（native 零解引用） | 「create 在途期间 dispose」下 `render_context_create` 不被打在死句柄上 | 故障注入（真实插件 integration：序列模拟） | `cd example && flutter test integration_test/<stale_handle>_test.dart -d <target>` | INTEGRATION {json} 证据行：typed 拒绝 + 无纹理产生 + 进程存活 | 本机 Windows + 三平台 CI 腿 | ❌ Wave 0 |
| LIFE-08（零句柄） | 三平台 create 携 `handle: 0` → `bad_args`；Windows 补齐后与 Linux/macOS 逐字同码同文 | 真实插件 integration（原始通道调用，无 mock） | 同上（新增 negative-path 文件或 group） | `PlatformException(code: bad_args)`；每平台一条证据行 | 三平台 CI 腿（windows / linux / macos 各有真实测试——验证分层逐字） | ❌ Wave 0 |
| LIFE-08（dispose no-op） | 查无 id 的 `dispose` → Success；setSize 对未知 id **仍** `no_texture`（豁免仅限 dispose——Pitfall 3） | 同上 | 同上 | dispose-unknown-id 返回 null（Success）；setSize-unknown-id 抛 no_texture | 三平台 CI 腿 | ❌ Wave 0 |
| LIFE-09（模拟热重启） | 旧 isolate 的在途 create 有类型拒绝：不产生纹理、零解引用 | 真实插件 integration（序列模拟：create 在途 + 放弃等待 + 拆除 + 断言） | 同上 | typed 拒绝 + 无新纹理 + 进程存活（A4 断言面按计划敲定） | 三平台 CI 腿 | ❌ Wave 0 |
| LIFE-10（架构不变 + golden） | 每项触及保护面的改动配故障测试 + golden 复验；API-freeze 对既有签名零变化 | 本地门禁 + 反射冻结测试 | `bash build/phase24/goldens/run_all.sh`；`sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`；`dart test test/api_freeze_test.dart`（mpv_kit） | ALL rc=0 + sha256 全 OK；api_freeze 绿（lease 文件零公共成员 → 零登记；观测口若需则 `_extensionSeamsPhase33` 只增） | 本机（golden 是本地门禁） | ✅（api_freeze 现成）+ golden 现行脚本 |

### Sampling Rate
- **Per task commit:** 改动文件的直接测试（lease 单元 / 对应 integration group 的本机段）
- **Per wave merge:** 两个包的 `analyze --fatal-infos` + 全测试；example 的受影响 integration 本机跑
- **Phase gate:** 全套件绿 + golden 本机门禁绿 + native-verify 一次全绿（attempt 1，不重跑）后再进 `/gsd:verify-work`

### Nyquist 采样要点
- LIFE-07 的最小信号是**每条出口一个布尔**（租约归零与否）+ dispose 入口行为枚举值——不测时序概率。
- LIFE-08/09 的最小信号是**每平台每防线一行** `PlatformException` 码值（或 Success null）——码值是离散可 diff 的。
- 「零解引用」的观测是**进程存活 + 断言完成**（0xC0000005 会让 CI 腿直接红），不需要内存探针。
- 证据行沿用 `INTEGRATION {json}` 惯例（real_plugin_test.dart 先例）与 `C5-PROBE` 式紧凑 token 注释惯例（32-04 先例：门禁 grep 源文件 token）。

### Wave 0 Gaps
- [ ] `packages/mpv_kit_video/lib/src/<lease>.dart` — LIFE-07 lease 原语（先于测试可编译）
- [ ] `packages/mpv_kit_video/test/controller_channel_test.dart` 新 group — LIFE-07 受控回包交错（每出口一条）
- [ ] `packages/mpv_kit/test/<lease>_test.dart` — LIFE-07 mpv 层契约（dispose 入口 × 租约状态矩阵）
- [ ] `example/integration_test/<stale_handle>_test.dart` — LIFE-07 零解引用 / LIFE-08 零句柄+no-op / LIFE-09 模拟热重启（一文件三 group 或按平台拆分）
- [ ] `.github/workflows/native-verify.yml` integration 步骤加行（A2：步骤是逐文件列出的，新文件不会自动携带）
- [ ] 通道契约注释三处只增（三个插件文件头 + `video_controller.dart` 通道注释）— 新错误码与 dispose-no-op 语义文档化
- [ ] 测试框架无需安装（现有 dart test / flutter test / integration_test 覆盖）
</validation_architecture>

## Security Domain

`security_enforcement` 为 true（config.json），ASVS Level 1。本阶段不引入网络面、不涉及认证/会话/加密；V2/V3/V4/V6 不适用。**V5（输入验证）直接相关——本阶段本身就是输入验证加固：** method channel 的 `handle`/`symbols`/`textureId` 是不受信输入（任何能触达通道的代码都能发），零句柄检查与 dispose 闸门豁免是 V5 的最小落地；严格协议校验（:194-213）是既有 V5 面，本阶段不削弱它。需守住的既有约束：token 只从 env 读取、不写入文件不上命令行（本轮已如此）；第三方内容（issue 全文）只存 evidence 本地目录、不复制入库、不提交；`evidence/sweep-2026-12-12/` 中抓取的外部文件仅作证据留存，不参与构建。句柄地址本身不是机密（进程内地址，无跨进程暴露面）；通道是进程内本地通道，无网络暴露。

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| 插件热重启通知（#10437 诉求） | 至今不存在；插件自建生命周期防线是唯一形态 | 2017 起 open | 本阶段 lease 即「自建防线」的落地 |
| dart:ffi 热重启 hook（#75528 诉求） | 至今不存在 | 2021 起 open | 重建即第二个原生 context 的崩溃类无 engine 解，插件侧互斥是唯一防线 |
| 不透明 id 注册表（原生侧持句柄） | 仅在「插件链接 libmpv」的架构成立（media_kit）；「Dart 持 libmpv」架构下被裁定取代 | 2026-12-04 用户裁定 | 本阶段不重开；地址 + lease 是该架构下的定式 |
| dispose-unknown-id 报错（no_texture） | 干净 no-op（幂等拆除语义下沉 native） | 本阶段（通道契约只增的一次例外豁免） | 需 CHANGELOG/契约注释文档化（Open Question 4） |

**Deprecated/outdated:** `NativeFinalizer` 兜底（sdk#64897 仍 open，2026-12-12 复核）——Phase 32 裁定沿用；「带 per-isolate epoch 的不透明 id」（research SUMMARY Phase 3 建议）——用户裁定取代，规划不得引用。

## Estimated Costs（计划参考，非承诺）

| 项 | 估量 | 依据 |
|---|---|---|
| lease 原语文件 + create 两点 + dispose 检查点 | 1 个 plan：新文件 ~100-150 行 + `video_controller.dart` 两点 + `mpv.dart`/`player.dart` 检查点一行级 | 32-04 的 mpv.dart 拆分（+274 行）对照，本阶段改动面更小 |
| Windows 零检查 + 三平台 dispose 豁免 | 1 个 plan：三平台各 ~10 行 + 文件头契约注释只增 | §1.3/§1.4 落点逐行已定 |
| 出口覆盖故障测试（单元层） | 1 个 plan：controller_channel_test 新 group + mpv 层矩阵测试 | 受控回包基建现成（controller_channel_test.dart:32-70） |
| 三平台 integration（零句柄 / no-op / 模拟热重启 / 零解引用） | 1 个 plan 编写 + 1 次 native-verify 派发（新文件加行） | real_plugin_test.dart 同型；workflow 加行是显式任务（A2） |
| X9 复现定性 + golden 复验 | 0.5-1 个 plan：复现测试 + 定性结论落盘 + golden 门禁复跑 | 裁定流程（复现→定性→缺陷/已知限制）本身是验收内容 |

## Research sources

### Primary（HIGH，本会话直接读取/运行）
- 仓库代码（逐行 + 逐字引用）：`packages/mpv_kit_video/lib/src/video_controller.dart:133-320,499-511`（create 全路径、严格校验、release/rollback、dispose）；`packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:43-52,219-399,550`（ToInt/Handle/Create/instances_）；`packages/mpv_kit_video/linux/mpv_kit_video_plugin.cc:220-224,242-365`（IntArg/Handle/Create 含零检查 :305-308）；`packages/mpv_kit_video/macos/Classes/MpvKitVideoPlugin.mm:275-390`（handleMethodCall/create 含零检查 :327）；`packages/mpv_kit_video/src/mpv_api.h:12-52`（kSymbolCount=9、Load 的符号零守卫、「插件不链接 libmpv」设计注释）；`packages/mpv_kit/lib/src/core/mpv.dart:25-31,137-138,262-271,301-432,447-467,962-965`（handle 字段、dispose/disposeAsync/coreDisposed、_ensureAlive）；`packages/mpv_kit/test/api_freeze_test.dart:28-72`（_seams/_extensionSeamsPhase32/_baseline）
- 测试与 CI 基建：`packages/mpv_kit_video/test/controller_channel_test.dart:1-80`（mock messenger 受控回包惯例 + MPV_KIT_REQUIRE_LIBMPV 契约）；`example/integration_test/real_plugin_test.dart:1-20`（真实插件 integration 契约与 INTEGRATION {json} 惯例）；`.github/workflows/native-verify.yml:333,342,351,410,428`（三平台 integration 腿）；`.github/workflows/flutter-plugin.yml:95-107`（单元腿 + REQUIRE_LIBMPV）；`packages/mpv_kit_video/pubspec.yaml`、`packages/mpv_kit/pubspec.yaml`（environment/依赖）
- 规划输入：`.planning/tmp/roadmap33.md`（全文）、`.planning/REQUIREMENTS.md:102-113,219-222`、`.planning/todos/pending/2026-12-03-method-channel-stale-pointer-guard.md`（全文）、`.planning/phases/32-life-c-5-mpv-dispose/32-RESEARCH.md`（格式先例 + F1/F3/NativeFinalizer 结论）、`.planning/phases/32-life-c-5-mpv-dispose/32-04-SUMMARY.md`（disposeAsync/coreDisposed/pump-halt 落地 + 32→33 联合验收表述）
- 官方文档：api.flutter.dev `StandardMessageCodec`（Dart int 的 int32/int64 编码规则）；docs.flutter.dev/tools/hot-reload（热重启 state 复位语义）

### Secondary（MEDIUM，tracker 全文已抓取，陈述按 CLAIMED 对待）
- `evidence/sweep-2026-12-12/`：flutter/flutter #10437、#75528（正文逐字引用）、#194930、#197345、#43785、#161614、#119207、#13937、#23904（搜索命中）；media-kit/media-kit#1477；dart-lang/sdk#64897（状态直查：open，area-vm,crash）
- gh api 经本地代理 `http://127.0.0.1:7897`，keyring 登录 token 未打印、未上命令行；`jq` 缺失用 node/`--jq` 解析

### Tertiary（LOW）
- 无。未打开的命中只有搜索摘要，未用于任何结论。

## Metadata

**Confidence breakdown:** 线格式/错误码/三平台 handler 对照 HIGH（逐行源码 + 逐字引用，零社区依赖）；engine 热重启语义 MEDIUM-HIGH（官方文档 + tracker 全文，机制级「回复丢弃」为 CLAIMED 且不阻塞测试设计）；lease 挂点与联合验收 HIGH（32-04 落地代码现行读取）；竞态现场与孤儿行为 UNVERIFIED（= 本阶段故障测试与复现定性的工作内容）。

**Research date:** 2026-12-12　**Valid until:** 2027-01-10（稳定基座；若 Flutter engine 落地热重启 hook（#10437/#75528 任一关闭）或 codec 编码规则变更需重评 §5/§7）

## RESEARCH COMPLETE

**Phase:** 33 - LIFE C-#6 method channel 陈旧句柄守卫
**Confidence:** HIGH（契约面）/ UNVERIFIED（竞态现场——由阶段故障测试产出）
**Key findings:** ① Windows 是三平台唯一缺零句柄检查的入口（Linux :305-308 / macOS :327 已有，逐字同码 `bad_args` 可补齐）；② native 只能识别零、不能识别陈旧——陈旧句柄防线必须建在 Dart lease（裁定依据的源码级确认：`mpv_api.h:1-3`）；③ engine 对热重启零通知零序列化（#10437/#75528 open），在途回复被静默丢弃，「有类型拒绝」只能由本阶段两道防线实现；④ dispose 的 `no_texture` 闸门需三平台同形豁免（仅 dispose，setSize 等不动）；⑤ sdk#64897 仍 open（2026-12-12 复核），NativeFinalizer 禁令沿用。
