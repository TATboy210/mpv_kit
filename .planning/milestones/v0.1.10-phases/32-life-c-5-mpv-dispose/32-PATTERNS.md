# Phase 32: LIFE C-#5 `Mpv.dispose()` 异步拆除 - Pattern Map

**Mapped:** 2026-12-11
**Files analyzed:** 10 个将新建/修改的文件 + 2 个本地 evidence 数据落盘（不提交）+ 8 个只验证不修改的守卫/参照文件
**Analogs found:** 10 / 10（exact 8, role-match 2）；4 个子部分无 analog（见 No Analog Found，fallback 全部在 32-RESEARCH.md 内）

## 0. Scope notes the planner must carry forward

- **无 CONTEXT.md。** 32-RESEARCH.md 的 D1–D5 是建议/待裁定项，不是锁定决策。本映射写成对每个分支都可用：变体相关条目标 **[if V1]**（libmpv 握手）/ **[if V2]**（helper isolate）/ **[if V3]**（有界等待）；不标注的条目对任何变体组合都必须做。
- **三个变体不互斥**（RESEARCH §4 开头）：V1/V2 决定「第 5 步 `mpv_terminate_destroy` 在哪条线程跑」，V3 是其上的调用方契约策略。无论选哪个，实现面共用同一形状——`packages/mpv_kit/lib/src/core/mpv.dart` 单文件 + `player.dart` 一处调用（RESEARCH Estimated Costs）。
- **API 只增。** 与 Phase 31 不同（31 只加私有成员，因此 api_freeze「run it, never edit it」）：本阶段要新增公共成员，`packages/mpv_kit/test/api_freeze_test.dart` 的 `_baseline` 必须做**只增**编辑，否则反射测试直接拒绝新成员（`expect(members.difference(seam), _baseline[type]!)`，api_freeze_test.dart:197-203）。既有成员集零变化仍是硬门禁。
- **保护面不在文件清单。** 统一 `RenderBackend` 生命周期、平台原生图形后端、`packages/mpv_kit_video`、`native/patches/`、三平台插件源码——本阶段一律不碰。golden 门禁是本地门禁：`build/phase24/goldens/run_all.sh` 与 `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` 都**未被 git 跟踪**（`build/` 在 .gitignore:2；evidence 不入库），只运行、不修改、不提交。
- **evidence/ 不提交（与 Phase 31 相反）。** 31 把 `evidence/ci/ci-runs.txt` 提交过库（REQUIREMENTS FLKE-02 达成记录）；本阶段约束明文「本阶段目录内只提交 RESEARCH.md 本身，不提交 evidence/」（32-RESEARCH User Constraints）。planner 不得照抄 31 的 evidence 提交行为；探针原始 log 与 CI 摘录只落本地 `evidence/probe-…/`、`evidence/ci/`。
- **禁 sleep / retry / rerun-until-green**（里程碑硬约束）；**禁 `NativeFinalizer` 兜底**（三重理由，RESEARCH §3.5）；**禁常驻 isolate**（`packages/*` 内长期 isolate/background 线程是 Out of Scope，C-#5 一次性 helper 是唯一例外，REQUIREMENTS.md:168）。
- **关闭次序是不可移动的骨架**（LIFE-03）：`_disposed` → 子客户端递归 → null wakeup → 每桥 `shutdown()` → `terminate_destroy`/`destroy` → 关 `NativeCallable`。异步化只改变「第 5 步在哪条线程上执行」，序言逐字保留（V2「保持」分支）；V1 改写次序则走「重证」分支（每步重排配一条故障测试）。hook 屏障（`player.dart:1408-1415`）在任何变体下都不动。
- **验收数只有「dispose 期间平台线程最长连续阻塞时间」**（LIFE-02）——「dispose 变成了 Future」不算证据。探针必须双口径输出（阻塞 vs dispose 完成墙钟，RESEARCH §5.1）。
- **未运行 `dart analyze` / `dart test`**（只读映射）。lint 断言来自读 `packages/mpv_kit/analysis_options.yaml` 全文；执行者用第一次 `dart analyze --fatal-infos` 确认。

## File Classification

| # | New/Modified File | Role | Data Flow | Closest Analog | Match Quality | When |
|---|---|---|---|---|---|---|
| 1 | `packages/mpv_kit/test/dispose_probe_test.dart`（新建） | test（探针/测量） | event-driven（真实 libmpv 事件流）+ batch（分段计时落盘） | `test/mpv_test.dart`（scaffold + 子进程挂死防线）、`test/playlist_test.dart`（`_newIdlePlayer`/`_until`）、`example/integration_test/backend_soak_test.dart:415-422`（`C5-PROBE` JSON 行） | role-match（复合）；`Isolate.run` 段无 analog | always（LIFE-01 第一步，数据先于裁定） |
| 2 | `packages/mpv_kit/lib/src/core/mpv.dart` | service（低层 FFI client 封装） | event-driven 拆除 + request-response 异步入口 | 文件自身：`dispose()` 252-302、`getPropertyAsync` 518-538（Future 形状）、`_ensureAlive` 732-735 | exact（in-file）；helper 编排子部分无 analog | always（变体实现；`dispose()` 既有体只拆分、不改写） |
| 3 | `packages/mpv_kit/lib/src/player/player.dart` | service（高层 facade） | staged async teardown | 文件自身：`dispose()` 1375-1390、`_dispose()` 1395-1440 | exact（in-file） | always（第 5 步调用点 1419-1421 换载体；**[if V3]** 另加 `coreDisposed` 类入口） |
| 4 | `packages/mpv_kit/test/failure_injection_test.dart` | test（故障注入） | event-driven（真实 libmpv + 注入源） | 文件自身：卡读源 137-163、`_guarded` 179-207、dispose hook 测试 329-343、pending opener 543-564 | exact（in-file） | always（LIFE-03 重证分支 / LIFE-04 四场景的 dispose 期注入 group） |
| 5 | `packages/mpv_kit/test/api_freeze_test.dart` | test（API 冻结门禁） | reflection/transform | 文件自身：`_seams` 27-37、`_baseline` 40-182、断言 184-205 | exact（只增编辑） | always（LIFE-05；随新公共成员落地） |
| 6 | `packages/mpv_kit/CHANGELOG.md` | docs | n/a | 文件自身 `## 0.1.10` 段 1-8（31 的 removeById 条目先例） | exact | always（LIFE-05 三件套之一） |
| 7 | `packages/mpv_kit/README.md` | docs | n/a | 文件自身（dispose 仅 :44 一处 `await player.dispose();`） | exact | always（LIFE-05：README/API 文档点出新入口） |
| 8 | `.planning/codebase/CONCERNS.md` | planning docs | n/a | 文件自身：#5 行 :15、§"Synchronous dispose on the UI isolate" :89-90、脆弱性 :107 | exact | always（LIFE-06 表述修正） |
| 9 | `.planning/todos/pending/2026-12-03-dispose-async-teardown-redesign.md` | planning docs | n/a | 文件自身 :14（已带的更新注记）+ `.planning/todos/completed/` 归档先例 | exact | always（LIFE-06 表述修正；阶段收尾移入 `completed/`） |
| 10 | `.planning/research/SUMMARY.md` | planning docs | n/a | 文件自身 X7 行 :105（修正内容已在 RESEARCH §2.3 定稿） | exact | always（LIFE-06） |

数据落盘（**不提交**，本地 `evidence/`）：

| Dir | 内容 | 格式先例 |
|---|---|---|
| `.planning/phases/32-life-c-5-mpv-dispose/evidence/probe-2026-12-XX/` | 探针源码快照 + 本机原始 `run*.log` | 31 的 `evidence/probe-2026-12-04/`（同样本地不跟踪） |
| `.planning/phases/32-life-c-5-mpv-dispose/evidence/ci/` | 六腿 `C5-PROBE` 行摘录 + run id / job id / attempt | 行格式抄 `HWDEC-REQUIRE` 台账（`example/integration_test/hwdec_probe.dart:296-300`）；ledger 行式样见 Phase 17 `ci-runs.txt`（31-PATTERNS:794-801 转述） |

checked 且**不修改**的文件：

| File | 为什么读 | 为什么不改 |
|---|---|---|
| `packages/mpv_kit/lib/mpv_kit.dart` | barrel（:15 已导出 `src/core/mpv.dart`） | 新公共方法自动可见，零改动（LIFE-05 三件套只落 dartdoc/CHANGELOG/README） |
| `packages/mpv_kit/lib/src/core/events.dart` | `ShutdownEvent` :168-171、decode case :39-40 | **[if V1]** 探针收 SHUTDOWN 用现成事件类 |
| `packages/mpv_kit/lib/src/core/stream_bridge.dart` | `shutdown()` :238-241、`openTimeout`/`readTimeout` :187/:198 | 桥语义不动；只是卡读注入的机理依据 |
| `packages/mpv_kit/lib/src/ffi/bindings.dart` | `terminateDestroy`/`destroy`/`waitAsyncRequests` 符号表 | 绑定表不改（零新增 native 符号 → 依赖测试约束不新增项） |
| `packages/mpv_kit/dart_test.yaml` | tag 定义 :1-9 | 零改动；**新探针绝不加 `lifecycle` tag**（RSS soak 的「独占进程」前提） |
| `packages/mpv_kit/analysis_options.yaml` | lint/strict 集 | 零改动 |
| `.github/workflows/native-verify.yml` | 六腿测试入口 :117、:134-135、:740、:861-865 | 零改动；探针文件落 `packages/mpv_kit/test/` 后被 `dart test` 自然携带 |
| `native/patches/0006-libmpv-asynchronous-stream-bridge.patch` | 桥 shutdown 契约 :46-49、:257 | 只读依据 |

## Pattern Assignments

### `packages/mpv_kit/test/dispose_probe_test.dart`（新建；test，event-driven + batch 测量）

**Analog:** `test/mpv_test.dart`（scaffold 与挂死防线）。Secondary: `test/playlist_test.dart`（Player 生命周期辅助）、`test/fixtures/open_probe.dart` + `test/fixtures/dispose_with_children.dart`（独立进程/脚本式 JSON 行）、`example/integration_test/backend_soak_test.dart` 与 `hwdec_probe.dart`（tagged 证据行）。

**Imports pattern** — 抄 `mpv_test.dart:1-16`（headless 真实 libmpv、失败即响、无静默 skip）。探针若用 `Isolate.run` 需加 `dart:isolate`；若输出 JSON 行需 `dart:convert`（`async, convert, ffi, io` 是该文件既有排序）：

```dart
// Headless integration tests against a real libmpv (vo=null, ao=null).
//
// Requires libmpv: set MPV_KIT_LIBMPV_PATH or have it on the loader path.
// Media is generated by mpv itself via lavfi, so no fixture files are needed.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';
```

**Instance helper** — `mpv_test.dart:21-23` / `failure_injection_test.dart:165-170`：

```dart
Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);
```

**Tagged 证据行（house format）** — `backend_soak_test.dart:415-422` 的 `_checkpoint`。`C5-PROBE` 行照这个形制：`<TAG> ${jsonEncode(<String, Object?>{'schema': ..., ...})}`，一行一个事实、key 顺序即契约（`hwdec_probe.dart:296-300` 的 doc comment 明言 CI 门禁按文本匹配该行）：

```dart
  /// Records and prints one SOAK-CHECKPOINT line.
  void _checkpoint(int round) {
    final rss = ProcessInfo.currentRss;
    _rssBytes.add(rss);
    print(
      'SOAK-CHECKPOINT ${jsonEncode(<String, Object?>{'schema': 'soak-1', 'round': round, 'utc': _utcMillis(), 'rssBytes': rss, 'controllers': _controllers, 'resizeEvents': _resizeEvents, 'renderErrors': _renderErrors, 'deviceLost': _deviceLost})}',
    );
  }
```

lint 事实：`avoid_print` 不在本包 lint 集（`analysis_options.yaml` 只含 `package:lints/recommended.yaml` + 5 条自选规则），本包内裸 `print(...)` 无需 ignore 注释——先例 `open_probe.dart:23,25`。

**Stopwatch 惯用法** — `mpv.dart:757` 与 `player.dart:191-193,203`（微秒整数、单调时钟，绝不 `DateTime.now` 算时长）：

```dart
    final clock = Stopwatch()..start();
```

计时值只进 `C5-PROBE` 行，绝不进 `expect`（31-PATTERNS 先例；防止时序噪声变 flaky）。唯一例外是 LIFE-02 的目标值断言（目标值由 LIFE-01 数据定后写入 PLAN）。

**收 SHUTDOWN 事件 [if V1]** — 事件类已存在：`events.dart:39-40`（decode）与 `events.dart:168-171`：

```dart
      case MpvEventId.shutdown:
        return ShutdownEvent(ud, err);
```

```dart
final class ShutdownEvent extends MpvEventData {
  // ...
  const ShutdownEvent(super.ud, super.err);
```

**关键设计约束（RESEARCH A6，探针必须自查）：** dispose 序言置 `_disposed` 后拥有实例的 `_drain` 泵停摆（`mpv.dart:745,760`），握手探针**不得**依赖拥有实例的事件流收 SHUTDOWN——用独立子客户端（`mpv.createClient('probe')`，先例 `dispose_with_children.dart:30-33`；`createClient` 本体 `mpv.dart:220-239`）收事件。若该假设被探针推翻，握手编排要重新设计（RESEARCH Open Questions #A6）。

**等有在途异步请求（P-async 段）** — `waitAsyncRequests` 已是公共方法（`mpv.dart:690-694`），探针直接调，无需新绑定；在途请求的制造用现成 `getPropertyAsync`（`mpv.dart:519-538`）。

**挂死场景的子进程防线** — `mpv_test.dart:441-471` 是「无法在进程内超时的同步 FFI 挂死」的唯一既有防线（`Process.start` + `exitCode.timeout` + `kill` + 排水超时）。探针的「卡 demuxer/忙 core」场景若可能真挂死（`_waitFor` 式收敛不可得时），照抄这一组；无挂死风险的测量段直接进程内做：

```dart
      final proc = await Process.start(Platform.resolvedExecutable, [
        'run',
        'test/fixtures/dispose_with_children.dart',
      ]);
      final out = StringBuffer();
      final drained = Future.wait([
        proc.stdout.transform(utf8.decoder).forEach(out.write),
        proc.stderr.transform(utf8.decoder).forEach(out.write),
      ]);
      var timedOut = false;
      final code = await proc.exitCode.timeout(
        _childProcessTimeout,
        onTimeout: () {
          timedOut = true;
          proc.kill(ProcessSignal.sigkill);
          return -1;
        },
      );
      // A killed child may leave its pipes open briefly; never wait unbounded.
      await drained.timeout(const Duration(seconds: 5), onTimeout: () => []);
      expect(timedOut, isFalse, reason: 'dispose hung; output:\n$out');
      expect(code, 0, reason: '$out');
```

上界常量的写法（`mpv_test.dart:25-30`）：「宽上限只延迟失败、不制造 flaky」——探针的场景超时同此原则。

**卡读注入源** — `failure_injection_test.dart:137-163` 的 `_ThrowingCloseSource(blockReads: true)` 是现成的「read 永不回答」注入（`Completer<Uint8List>().future`，:150-153）；桥 `shutdown()` 放行它（patch 0006:46-49）。探针的「卡住的 demuxer + shutdown 放行对照」场景直接复用这个类形状（可复制到探针文件或抽到 fixtures——若抽 fixtures，注意 fixtures 同受本包 lint 管辖）。

**I-spawn / I-helper 段（[if V2] 探针）** — 无 in-repo analog。最小闭包可发送性必须第一条测（RESEARCH Pitfall 3）：闭包只带 `int`（`handle.address`）与 `String?`（`MpvLibrary.resolvedPath`），绝不捕获 `this`/`bindings`（`DynamicLibrary` 不可发送）。helper 内重建绑定的唯一正确形态（RESEARCH §2.6 / Pitfall 4）是 `MpvLibrary.open(path: resolvedPath)`——`library.dart:89-100` 的缓存优先语义意味着 helper（每 isolate 一份 static，`_bindings` 在 :49）必然走新解析，不传 `path:` 会静默加载不同的 libmpv。

**落盘格式** — RESEARCH §5.1：每场景一行 `C5-PROBE {…}` JSON（默认 reporter 非 TAI 下 print 可见，31 已验证）；同场景双口径（`platformThreadBlockedUs` 分段单列 vs `disposeWallUs`）。禁止任何 `Future.delayed` 定时等待。

---

### `packages/mpv_kit/lib/src/core/mpv.dart`（service，event-driven 拆除 + request-response 异步入口）

**Analog:** 文件自身。**Imports**（9-22）无需新增——helper 变体需加 `import 'dart:isolate';`（插在 `dart:ffi` 旁，`dart:` 组内按字母序）：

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

**不可改写的核心：六步 dispose（252-302）。** 异步变体的做法是把这段**逐字拆成序言（258-282）与尾声（284-301）**，第 5 步（:283）换载体——不是重写。行号对照：

```dart
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _drainTimer?.cancel();
    _drainTimer = null;
    _drainScheduled = false;
    // Children first: the core cannot terminate while any client is alive,
    // and each child's dispose shuts down its own stream bridges and calls
    // `mpv_destroy`. `_disposed` is already set, so no child can be added
    // meanwhile; iterate a snapshot because each child unlinks itself.
    for (final c in _children.toList()) {
      c.dispose();
    }
    _parent?._children.remove(this);
    _parent = null;
    // Order matters: null the wakeup callback while the handle is still alive
    // (calling it after `mpv_terminate_destroy` would be a use-after-free),
    // then let mpv threads blocked on Dart stream sources return, then destroy
    // the core, and only then close the `NativeCallable` — once the core is
    // gone no native thread can invoke it any more.
    bindings.setWakeupCallback(handle, nullptr, nullptr);
    // Unblock mpv threads waiting on Dart stream sources, or destroying the
    // core would wait for them forever (this isolate is busy right here).
    for (final b in _streamBridges) {
      b.shutdown();
    }
    (_owner ? bindings.terminateDestroy : bindings.destroy)(handle);
    _wakeup.close();
    for (final b in _streamBridges) {
      b.close();
    }
    _streamBridges.clear();
    for (final c in _pending.values) {
      c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
      c.completeError(StateError('mpv handle disposed'));
    }
    _pending.clear();
    // Closing an observer controller runs its `onCancel`, which removes the
    // entry from `_observers`; iterate a snapshot so that mutation cannot
    // corrupt the iteration.
    for (final c in _observers.values.toList()) {
      _closeIfOpen(c);
    }
    _observers.clear();
    _closeIfOpen(_events);
  }
```

| 行 | 步 | 异步化约束 |
|---|---|---|
| 258-262 | ① `_disposed` + 停泵 | 序言保留逐字 |
| 267-271 | ② 子客户端递归 | 不可移到第 5 步后/并行化（core 需零客户端，:146-152 注释 + `client.c:561-563`；RESEARCH Pitfall 10） |
| 277 | ③ null wakeup | **绝不重注册**（注册非空回调会在调用线程上立即同步调用一次，`client.c:380-384`；PITFALLS C5-1） |
| 280-282 | ④ 每桥 `shutdown()` | 不可跳过/重排——这是 30 s 修正的核心事实（LIFE-06） |
| 283 | ⑤ `terminateDestroy`/`destroy` | **唯一被移走的一步**；非 owner 仍走 `bindings.destroy`（三元保持） |
| 284-287 | ⑥ 关 callable / 桥 close | 默认保守次序：等第 5 步完成后（[if V3] 提前 close 走 LIFE-03「重证」分支） |
| 289-301 | ⑦ pending/observers 收尾 | 序言后即可安全执行（`_disposed` 已真）；V2 下随尾声原样保留 |

**序言后零回调的安全前提（为什么第 5 步可以移走）**，三条都在文件内可指：null 回调（:277）+ 桥 shutdown（:280-282）+ Dart 侧 `_disposed`/`_ensureAlive` 拒绝一切后续入口（:732-735）：

```dart
  void _ensureAlive() {
    if (_disposed) throw StateError('Mpv has been disposed');
    _nativeEntries++;
  }
```

wakeup 回调体的 `_disposed` 短路（:744-747）兜住已入队未执行的旧事件：

```dart
  void _onWakeup(Pointer<Void> _) {
    if (_disposed || _drainScheduled) return;
    _drain();
  }
```

**新增公共成员的形状：`Future` 类型入口。** 文件内唯一的 Future 型公共 API 模板是 `getPropertyAsync`（518-538）——`_allocId` + `Completer` + `future.ignore()`（OBS-02 防 unhandled error）+ 失败即完成：

```dart
  /// `mpv_get_property_async`。
  Future<Object?> getPropertyAsync(String name) {
    _ensureAlive();
    final id = _allocId();
    final c = Completer<Object?>();
    _pending[id] = c;
    using((a) {
      final rc = bindings.getPropertyAsync(
        handle,
        id,
        name.toNativeUtf8(allocator: a),
        MpvFormat.node,
      );
      if (rc < 0) {
        _pending.remove(id);
        c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
        c.completeError(_error(rc, 'get_property_async($name)'));
      }
    });
    return c.future;
  }
```

`disposeAsync()` 的差异（planner 注意）：dispose 族**幂等、不抛**（对齐 `dispose()` 的 `if (_disposed) return;`），因此**不走 `_ensureAlive`**——二次调用应正常完成而不是抛 `StateError`。dartdoc 三要素（RESEARCH §7）：与同步 `dispose()` 的关系、core 何时消失（「返回 ≠ core 已消失」的口径）、helper 卡死时的弃置语义（不可 kill，sdk#46680）。

**`[if V1]` 握手原语：** `commandString`（:364-372）发 `quit`：

```dart
  /// `mpv_command_string`：解析 input.conf 语法的命令串。
  void commandString(String command) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.commandString(handle, command.toNativeUtf8(allocator: a)),
        'command_string($command)',
      ),
    );
  }
```

注意 `quit` 是同步命令（`client.c:440`），core 忙时走 dispatch 排队——dartdoc/注释必须如实写（RESEARCH Pitfall 7），不得写成「非阻塞信号」。

**`[if V3]` 显式等待入口：** 形状同 `getPropertyAsync` 的 Future 语义；若用 helper 的完成信号实现，`future.ignore()` 纪律必须保留（调用方可能永不 await——弃置语义）。

**观测口（若需）** — 现成先例 `nativeEntriesForTesting`（:189-190）与 `ignoredOptionsForTesting`（:699-700）：`@visibleForTesting` + 名字以 `ForTesting` 结尾 + **必须登记进 `api_freeze_test.dart` 的 `_seams`**（RESEARCH §7；反射测试按后缀精确比对集合，api_freeze_test.dart:190-196）。

**注释/doc 语言与引用惯例** — 公共成员 dartdoc 英文、机理论证注释引用 mpv 源码 `file:line`（文件内 :146-152、:272-276、:749-755 皆如此）；新代码照做（如引 `client.c:461`、`loadfile.c:1331`）。

---

### `packages/mpv_kit/lib/src/player/player.dart`（service，staged async teardown）

**Analog:** 文件自身。**Imports**（8-19）不动（除非 [if V3] 需要新类型）。

**唯一修改点：第 5 步调用（1419-1421）**——`mpv.dispose()` 换成新异步入口（或保持同步调用 + [if V2] 由 `Mpv` 内部编排）。**屏障不动**（Phase 33 联合验收点）：hooks 先于 core 的次序（1408-1415）原样保留：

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
        mpv.dispose();
      });
      await stage(_errors.close);
      await stage(_logs.close);
      await stage(_overflows.close);
      await stage(_playlistEvents.close);
      // Registered states — including position/decodeWarning — close here, so
      // every listener receives `done`.
      for (final state in _states) {
        await stage(state._close);
      }
      if (errors.isEmpty) return;
      if (errors.length == 1) throw errors.single;
      throw StateError(
        'Player.dispose() failed in ${errors.length} teardown stages:\n'
        '${errors.map((error) => '  $error').join('\n')}',
      );
    } finally {
      _disposeDone = true;
    }
  }
```

`stage()` 的错误隔离语义（错误收集、最后聚合）必须保持——`mpv.dispose()` 换 `await mpv.disposeAsync()` 后，helper 卡死**不可**变成 `Player.dispose()` 卡死：`stage` 内的 await 必须有界（[if V3] 的 T 在这里落点；无界等待形态下 `disposeAsync` 的完成语义由 `Mpv` 层保证）。

**去重机制（1375-1390）**不动——并发 dispose 共享同一个 teardown future（IN-05）：

```dart
  Future<void> dispose() {
    final inFlight = _disposeFuture;
    if (inFlight == null) return _disposeFuture = _dispose();
    return _disposeDone ? Future<void>.value() : inFlight;
  }
```

**`[if V3]` 新增 `coreDisposed` 类公共成员：** Future-typed 成员的 dartdoc 必须写明「`Player.dispose()` 完成时 core 可能尚未消失」的窗口与等待口径（RESEARCH D2/§7）。先例风格：`addDisposeHook`（1366-1369）的短 dartdoc + 与 Phase 33 lease 的衔接说明。

**`[if V2]` helper 闭包构造处的 sendability：** 从 `Player` 层（或 `Mpv` 层）传给 `Isolate.run` 的闭包只可捕获 `int`（`handle.address`，:137-138 的公开裸字段）与 `String?`（`MpvLibrary.resolvedPath`）。`Mpv` 实例本身不可发送。

---

### `packages/mpv_kit/test/failure_injection_test.dart`（test，event-driven 故障注入）

**Analog:** 文件自身。新 dispose 期注入 group 追加在 `main()` 末尾（:571 `}` 之前）。

**Header 与 guard**（1-14, 24-45）：`@Tags(['failure-injection'])` 正常跑（dart_test.yaml 无 skip）；桥缺失时显式 skip 理由 + `MPV_KIT_REQUIRE_LIBMPV` 下 fail loud。涉及流桥的用例首行 `if (_skipWithoutStreamBridge()) return;`。

**四类注入的现成构件（LIFE-04）：**

| 场景 | 现成构件 | 位置 |
|---|---|---|
| 卡住的 demuxer / Dart 流源 | `_ThrowingCloseSource(blockReads: true)`（read 永不回答） | :137-163（`read` 返回 `Completer<Uint8List>().future`，:150-153） |
| 延迟的 dispose hook | hook 注册 + 抛错/慢完成测试 | :329-343（「throwing dispose hook does not skip later hooks or the core」） |
| 迟到 wakeup | 无现成用例——需 bindings 层 `mpv_wakeup` 注入（`bindings.wakeup(handle)`，`mpv.dart:685-688`）或经 `MpvLibrary.open().library` 查符号；断言 `_onWakeup` 的 `_disposed` 短路（`mpv.dart:745`） | 新写 |
| pending opener（dispose 时 open 未决） | `Completer` 何时放行由测试控制 | :543-564（`opener.complete(...)` 在 dispose 之后） |

**zone 错误隔离 harness（172-207）** — 注入用例「不崩溃」断言的载体：`runZonedGuarded` 收监听器错误、body 错误重抛：

```dart
Future<void> _guarded(
  List<Object> zoneErrors,
  Future<void> Function() body,
) async {
  final done = Completer<void>();
  Object? bodyError;
  StackTrace? bodyStack;
  runZonedGuarded<void>(() {
    body().then<void>(
      (_) {
        if (!done.isCompleted) done.complete();
      },
      onError: (Object error, StackTrace stack) {
        bodyError = error;
        bodyStack = stack;
        if (!done.isCompleted) done.complete();
      },
    );
  }, (Object error, StackTrace stack) => zoneErrors.add(error));
  await done.future.timeout(
    const Duration(seconds: 20),
    onTimeout: () => fail('guarded body did not finish within 20 s'),
  );
  if (bodyError != null) {
    // Outside the guarded zone: a body assertion must fail the test rather
    // than be swallowed by the listener-error collector.
    Error.throwWithStackTrace(bodyError!, bodyStack!);
  }
}
```

**有界返回的断言形状** — 本文件全部 dispose 等待都带 `.timeout`（:377, :424, :448, :492, :531, :557）。新用例的「有界返回」= 同形状 + 完成后断言状态：

```dart
      await player.dispose().timeout(const Duration(seconds: 10));
      expect(player.mpv.isDisposed, isTrue);
```

**收敛辅助的二选一：** 本文件的 `_waitFor`（:209-220）是 10ms 轮询 + deadline——既有代码，不要新写轮询；新用例的收敛优先事件驱动（桥 shutdown 是同步调用、dispose 是 await），需要等异步副作用时用 `.timeout(...)` 包 Future 或流 `firstWhere`（playlist_test 的 `_until` 形状，31-PATTERNS:84-88）。禁止 `Future.delayed` 掩盖时序（既有 :417 的 400ms 观察窗是历史特例，不是新模板）。

**dispose hook 测试（329-343）** — 「次序保持」分支的回归基线；异步化后此测试必须原样绿：

```dart
  test('throwing dispose hook does not skip later hooks or the core', () async {
    final player = _createPlayer();
    addTearDown(player.dispose);
    final sentinel = StateError('dispose hook boom');
    var laterHookRan = false;
    player.addDisposeHook(() async {
      throw sentinel;
    });
    player.addDisposeHook(() async {
      laterHookRan = true;
    });
    await expectLater(player.dispose(), throwsA(same(sentinel)));
    expect(laterHookRan, isTrue, reason: 'the second hook still ran');
    expect(player.mpv.isDisposed, isTrue);
  });
```

**迟到 wakeup 的「不崩溃」断言先例** — `mpv_test.dart:207-219`（dispose 后 pending 完成或 StateError 皆合法）：

```dart
    test('dispose is idempotent and fails pending requests', () async {
      final pending = mpv.getPropertyAsync('volume');
      mpv.dispose();
      mpv.dispose();
      expect(mpv.isDisposed, isTrue);
      // 可能已在 dispose 前收到应答，二者均合法
      await pending.then(
        (_) {},
        onError: (Object e) {
          expect(e, isA<StateError>());
        },
      );
    });
```

---

### `packages/mpv_kit/test/api_freeze_test.dart`（test，API 冻结门禁——本阶段做只增编辑）

**Analog:** 文件自身。`dispose` 在 `Mpv` baseline :51、`Player` baseline :104（RESEARCH §7 引用核实无误）。

**新公共成员登记（LIFE-05）：** `disposeAsync`（定稿名）加入 `Mpv` baseline 集（:41-82，字母序插在 `dispose` 旁）；[if V3] 的 `coreDisposed` 类成员同样登记。编辑是**只增**——既有集合逐字不动，否则冻结测试失去意义：

```dart
const _baseline = <Type, Set<String>>{
  Mpv: <String>{
    'bindings',
    'clientId',
    'clientName',
    'command',
    'commandAsync',
    'commandString',
    'compatOptionFallbacks',
    'createClient',
    'deleteProperty',
    'dispose',
    // ... 新成员按字母序插入，例如 'disposeAsync'
```

**新 `@visibleForTesting` 观测口登记（若 D4 选了观测口）：** `_seams`（:27-37）按后缀精确比对（:190-196），未登记的 `*ForTesting` 成员直接 fail：

```dart
const _seams = <Type, Set<String>>{
  Mpv: {'nativeEntriesForTesting', 'ignoredOptionsForTesting'},
  Player: {
    'stateStreamsForTesting',
    'demuxerQueueBudgetForTesting',
    'decoderThreadsForTesting',
    'applyPlaylistMoveForTesting',
    'diffPlaylistSnapshotsForTesting',
  },
};
```

**注意：** 本文件被 analyzer 排除（`analysis_options.yaml` 的 `exclude`），靠 `dart test` 编译执行兜底——lint 不覆盖它，编译错误仍会 fail run（文件头 :5-8 注释已写明）。

---

### `packages/mpv_kit/CHANGELOG.md`（docs）

**Analog:** 文件自身。新条目**追加进现存的 `## 0.1.10` 段**（:1-8，31 的 removeById 条目已在此段）——不要新开版本段（版本升版属 REL-05，:136-140 的 REL 里程碑）：

```markdown
## 0.1.10

- `Player.removeById(id)` now resolves the index from an ordered snapshot
  read that is queued behind the caller's earlier async playlist writes, so
  an application's own un-awaited `insertAt` / `add` calls no longer make it
  remove the wrong entry. Signature and return type are unchanged. Writes
  enqueued after the call are still not covered (see the `Player.removeById`
  dartdoc); the call costs one extra core round trip.
```

条目内容（RESEARCH §7）：新入口名、与同步 `dispose()` 并存、「返回 ≠ core 已消失」的口径（若有界等待）、弃置语义一句话。风格对齐本段：先给行为事实、再给边界、末句给代价。

---

### `packages/mpv_kit/README.md`（docs）

**Analog:** 文件自身。dispose 目前只在 :44（示例代码 `await player.dispose();`）——README 尚无生命周期小节可扩展的先例段落，新条目落在最贴近的位置（示例代码附近或 API 说明区），内容随 dartdoc 定稿走。`docs/MIGRATING_FROM_MEDIA_KIT.md` 无 dispose 相关表述需同步（31 已核查 tracked 文档全集，未发现其他提及点；执行时 `git grep -il dispose docs/ packages/*/README.md` 复核一次即可）。

---

### `.planning/codebase/CONCERNS.md` / todo 文件 / `SUMMARY.md`（planning docs，LIFE-06）

**Analog:** 各文件自身。修正内容 RESEARCH §2.3 已逐条定稿，执行时是文本替换不是研究：

| 文件:行 | 现文（错误定性） | 修正方向（RESEARCH §2.3 结论） |
|---|---|---|
| `CONCERNS.md:15`（#5 行） | 「a wedged demuxer/GPU wait can stall the platform thread for up to the 30 s stream-bridge read timeout」 | 30 s 是 stop→idle 与跳过流桥 shutdown 的拆除上界；现有 dispose 先 shutdown 每桥；无上界点是 `mpv_wait_async_requests` / core 线程 join / `cancel_open`（`:15` 引用列的 `stream_bridge.dart:198` 换成 `mpv.dart:280-283` + `client.c:397-403,530`） |
| `CONCERNS.md:89-90`（§ 段） | 「a stream `read` that hangs blocks `stop` up to the 30 s `readTimeout`」 | stop 的 30 s 归属保留（正确），但「dispose 期」的无上界点改写；:107 的次序描述（`mpv.dart:272-287`）随异步化补一句「第 5 步载体可换、次序不变」 |
| todo 文件 :20-23（Problem 段） | 「can still stall the platform thread for up to the 30 s stream-bridge read timeout」 | 同 #5 修正；该文件 :14 已带 2026-12-04 更新注记，追加或改写 Problem 段；阶段收尾移入 `.planning/todos/completed/`（该目录已有归档先例） |
| `SUMMARY.md:105`（X7 行） | 已是修正后的定性（ARCHITECTURE 版） | 只需把「未实测」状态随 LIFE-01 数据更新（数值落 evidence 后补实测标注） |

**验收信号**（RESEARCH Validation Architecture）：`grep -c "mpv_wait_async_requests" .planning/codebase/CONCERNS.md` 修正后 ≥ 1。

---

### Evidence 数据落盘（不提交）

**`evidence/probe-2026-12-XX/`** — 探针源码快照 + 本机原始 `run*.log`。行格式：`C5-PROBE {…}` 一行一场景（探针 print 产物，从 `dart test` 输出 grep 而来；31 的 `run9.log`/`run10.log` 先例：log 第 4 行即证据行）。

**`evidence/ci/`** — 六腿 `C5-PROBE` 摘录 + run id/job id/attempt。ledger 行式样（31 转述 Phase 17 先例）：

```text
ver03-negative run=40984192997 sha=<sha> line=REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=d3d11 exit=1
```

attempt > 1 是失败验收标准（attempt-1 纪律），必须如实记录。**CI 摘录来自 `native-verify.yml` 六腿自然携带**（:117 `dart analyze --fatal-infos`、:134 `dart test -t failure-injection`、:740 全套件、:861-865）——workflow 零改动。

## Shared Patterns

### 六步关闭次序 = 全阶段骨架
**Source:** `packages/mpv_kit/lib/src/core/mpv.dart:252-302`
**Apply to:** `mpv.dart`（disposeAsync 序言/尾声拆分）、`player.dart`（屏障）、failure_injection（次序回归基线）、golden 门禁
次序 `_disposed` → 子客户端 → null wakeup → 每桥 `shutdown()` → `terminate_destroy`/`destroy` → 关 callable 是 LIFE-03 的验收对象。「保持」= 六步逐字不动只换第 5 步载体；「重证」= 每步重排配一条新故障测试（先例形状 = :329-343 的 hook 测试）。

### Future 型公共 API + `future.ignore()` 纪律
**Source:** `packages/mpv_kit/lib/src/core/mpv.dart:518-538, 881-893`
**Apply to:** `mpv.dart` 新入口（disposeAsync / [if V3] coreDisposed）
`Completer` + `_pending` + `c.future.ignore()`（OBS-02：调用方可能永不 await，unhandled async error 必须防）。dispose 族入口幂等不抛（对齐 :258），**不**走 `_ensureAlive`——这是与 `getPropertyAsync` 的刻意差异，dartdoc 写明。

### 有界等待（无 sleep）
**Source:** `packages/mpv_kit/test/failure_injection_test.dart:198-201, 377`；`packages/mpv_kit/test/lifecycle_test.dart:48-50`
**Apply to:** 全部新测试与任何 await 的拆除路径
每个跨事件循环的等待都带 `.timeout(const Duration(...))`；收敛优先事件流（`firstWhere` + timeout）而非轮询。计时值只记录（进 `C5-PROBE` 行）不断言——唯一例外是 LIFE-02 目标值断言。

### Tagged JSON 证据行
**Source:** `example/integration_test/backend_soak_test.dart:415-422`；`example/integration_test/hwdec_probe.dart:296-300`；`packages/mpv_kit/test/fixtures/open_probe.dart:23`
**Apply to:** `dispose_probe_test.dart` 的每条测量输出
`print('C5-PROBE ${jsonEncode(<String, Object?>{'schema': ..., ...})}')`；key 顺序即契约（CI grep 按文本）；`avoid_print` 不在本包 lint 集，无需 ignore。双口径字段：平台线程连续阻塞分段 vs dispose 完成墙钟。

### API freeze 只增登记
**Source:** `packages/mpv_kit/test/api_freeze_test.dart:27-37, 41-82, 184-205`
**Apply to:** `mpv.dart` / `player.dart` 的任何新公共或 `@visibleForTesting` 成员
公共成员进 `_baseline`（字母序）、`*ForTesting` 进 `_seams`；既有成员集零变化。该文件 analyzer 排除、`dart test` 兜底。

### 子进程挂死防线
**Source:** `packages/mpv_kit/test/mpv_test.dart:25-30, 441-471`；`packages/mpv_kit/test/fixtures/dispose_with_children.dart`
**Apply to:** 探针/注入中可能真挂死（无法进程内超时）的场景
`Process.start` + `exitCode.timeout` + `sigkill` + 管道排水 `.timeout(5s)`；宽上限只延迟失败不制造 flaky。

### Stopwatch 微秒整数
**Source:** `packages/mpv_kit/lib/src/core/mpv.dart:757`；`packages/mpv_kit/lib/src/player/player.dart:191-193, 203`
**Apply to:** 探针全部计时
`Stopwatch()..start()` + `elapsedMicroseconds`（单调时钟、零分配），绝不 `DateTime.now()` 算时长。

### Lint / analyzer 集
**Source:** `packages/mpv_kit/analysis_options.yaml`
**Apply to:** 全部新 Dart 代码
`package:lints/recommended.yaml` + `prefer_final_locals`、`prefer_single_quotes`、`unawaited_futures`、`cancel_subscriptions`、`close_sinks`、`always_declare_return_types`；analyzer `strict-casts` / `strict-inference` / `strict-raw-types`。CI 跑 `dart analyze --fatal-infos`（native-verify.yml:117,740,861,864）。含义：`is List<Object?>` 式类型化判断（不裸 cast）、本地永不重赋值用 `final`、返回类型必须显式。

### 注释与文档惯例
**Source:** `packages/mpv_kit/lib/src/core/mpv.dart:146-152, 272-276, 749-755`
**Apply to:** `mpv.dart`、`player.dart` 新 dartdoc/注释
公共 dartdoc 英文、说明「为什么」的注释引用 mpv 源码 `file:line`（如 `client.c:461`、`loadfile.c:1331`、`client.h:523-524`）；dart format 80 列、尾逗号。

## No Analog Found

| File / part | Role | Data flow | Reason | Fallback |
|---|---|---|---|---|
| `mpv.dart`：`Isolate.run` helper 编排 **[if V2]** | service | event-driven 拆除 | 仓库 Dart 代码（packages/ + example/）**零 `Isolate` 使用**（grep 全查）——任何 isolate 用法都是首例 | RESEARCH §3（sendability/退出/卡死语义，全部 VERIFIED 到 SDK 源码）+ §4.2 机制；探针第一条用例先验证最小闭包（int + String?）能发 |
| `mpv.dart`：`disposeAsync` / [if V3] `coreDisposed` 公共入口形状 | service | request-response | 现有公共 API 无「Future 型生命周期终点」成员；`disposeAsync` 与 `getPropertyAsync` 的幂等/不抛差异是新契约 | `getPropertyAsync` 形状（:518-538）+ `dispose()` 幂等语义（:258）+ dartdoc 三要素（RESEARCH §7） |
| `dispose_probe_test.dart`：平台线程阻塞双口径测量 | test | batch 测量 | 仓库测试只把 Stopwatch 用于诊断输出（31 先例），从未区分「调用栈内同步段」与「Future 完成墙钟」两种口径 | RESEARCH §5.1 定义（阻塞 = dispose 调用栈内无可 await 边界的单段最长墙钟；helper 变体 = max(序言, spawn, 尾声)）；Stopwatch 惯用法照抄 mpv.dart:757 |
| `dispose_probe_test.dart`：V1 握手编排（独立子客户端收 SHUTDOWN） **[if V1]** | test | event-driven | 无任何代码等待 `MPV_EVENT_SHUTDOWN`；拥有实例的泵在 dispose 序言后停摆（A6），必须用 `createClient` 独立收事件——本仓库无此形态先例 | `createClient`（mpv.dart:220-239）+ `ShutdownEvent`（events.dart:168-171）+ python-mpv 先例（RESEARCH §1.3，仅作机制佐证）；A6 探针自查 |

## Reference-only / untracked sources（不作 pattern source）

| Path | Status | 用途 |
|---|---|---|
| `build/phase24/goldens/run_all.sh` | **未跟踪**（.gitignore:2 `build/`） | 本地 golden 门禁：12 个 renderer 测试 `ALL rc=0` 才绿（LIFE-03）。运行，不修改，不提交，不作为代码 analog |
| `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` | **未跟踪**（evidence 不入库） | `sha256sum -c` 复验对象。同上 |
| `native/patches/0006-libmpv-asynchronous-stream-bridge.patch` | 已跟踪（只读依据，非 analog） | 桥 shutdown 契约：:46-49（返回后 `request_fn` 绝不再调）、:257（等待谓词 `!abandoned(req)` 放行）。注释引用用它的行号 |
| 32-RESEARCH.md `evidence/sweep-2026-12-11/` 抓取件（media_kit/python-mpv/libmpv-rs 源码） | 本地 evidence | 只作机制佐证（RESEARCH §1.3）；media_kit 的「5 s 延迟销毁」是显式反模式，**禁止**其形态进入实现 |

## Decisions the planner must surface（不在此定案）

| # | 决策 | 裁定者 | 模式后果 |
|---|---|---|---|
| D1 | 变体组合（V1 / V2 / V1+V2 / V2+V3） | **数据裁定**（LIFE-01 探针数值后） | `[if V1]`/`[if V2]` 标注条目的取舍；V1 走 LIFE-03「重证」分支（次序被改写），V2 走「保持」分支 |
| D2 | 有界等待：采用与否、T 取值、`coreDisposed` API 形态 | **用户**（阶段级待裁定） | 全部 `[if V3]` 条目；`Player.dispose()` 完成语义的 dartdoc；与 Phase 33 lease 的衔接 |
| D3 | 异步入口命名（暂名 `disposeAsync()`） | planner（阶段内定稿） | api_freeze baseline 登记、barrel 可见性、CHANGELOG/README 三件套全部用定稿名 |
| D4 | 观测口与 `_seams` 增补范围 | planner | 最小集合：计时/注入所需 `@visibleForTesting`；不加则 api_freeze 零编辑（baseline 仍需为新公共成员增补） |
| D5 | 探针文件与证据落盘格式 | planner | 独立文件、不加 `lifecycle` tag、不加任何定时等待；`C5-PROBE` JSON 行；evidence 本地不提交 |

执行者将遇到的未决假设（皆不可靠读源码验证，RESEARCH Assumptions Log）：A1 spawn 开销三平台数值、A2 无人等待 helper 的回收、A4 `commandString('quit')` 与内部 `mpv_command` 等价性、A6 SHUTDOWN 能否穿过停摆泵（探针须用独立子客户端自查）。

## Metadata

**Analog search scope:** `packages/mpv_kit/lib/src/core`（mpv.dart 全文 925 行、stream_bridge.dart 定点、events.dart 定点）、`packages/mpv_kit/lib/src/player/player.dart`（定点 3 段）、`packages/mpv_kit/lib/src/ffi`（library.dart 全文、bindings.dart 符号）、`packages/mpv_kit/test`（21 文件 + fixtures/ 全列）、`example/integration_test`（backend_soak、hwdec_probe 定点）、`packages/mpv_kit/CHANGELOG.md`、`README.md`、`dart_test.yaml`、`analysis_options.yaml`、`lib/mpv_kit.dart`、`.github/workflows/native-verify.yml`（测试入口行）、`.planning/codebase/CONCERNS.md`、`.planning/research/SUMMARY.md`、`.planning/todos/{pending,completed}`、`.planning/ROADMAP.md` Phase 32/33、`.planning/REQUIREMENTS.md:95-178`。
**Files read in full:** 7（`mpv.dart`、`library.dart`、`api_freeze_test.dart`、`failure_injection_test.dart`、`lifecycle_test.dart`、`dispose_with_children.dart`、`open_probe.dart`）。**Targeted ranges:** 9 文件。
**Repo-wide grep:** `Isolate`（零命中——V2 无先例的决定性事实）、`Stopwatch`（10 文件命中表）、`ShutdownEvent`、`dispose`（README 只 :44）、`dart test`（workflow 入口行）。
**Tracked-source gate:** 上表全部 analog 路径经 `git ls-files` 确认输出非空；两个**未跟踪**路径（golden 脚本、golden freeze 文件）已显式标入 Reference-only 节，绝不作为 pattern source 传播。
**Commands not run:** `dart analyze`、`dart test`、任何改状态 git 命令、`gsd_run`（环境无此命令，ROADMAP 段直接读 `D:/mpv_kit/.planning/ROADMAP.md:551-580`）。
**Pattern extraction date:** 2026-12-11
