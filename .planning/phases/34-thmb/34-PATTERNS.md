# Phase 34: THMB 播放列表缩略图 - Pattern Map

**Mapped:** 2026-12-13
**Files analyzed:** 17（34-RESEARCH.md「Recommended Project Structure」+「Wave 0 Gaps」列出的全部新建/修改文件 + 条件性的 integration/CI 两项 + barrel/player.dart/api_freeze 三个修改点）
**Analogs found:** 17 / 17（10 个 exact，5 个 role-match，2 个 none——`thumbnail_image.dart` 与 `thumbnail_provider.dart` 的 dart:ui 面在全仓库零先例，见 No Analog Found；engine/cache/门面为「多先例拼装」的 role-match，惯例面与行为面均有 exact 来源）

**分支核对:** `feat/mpv-master-upgrade` @ `af05625`（34-RESEARCH 提交点），本文件在此分支上串行产出。
**Tracked-source gate (#3645):** 全部模拟路径经 `git ls-files --error-unmatch` 逐个核验为 git-tracked 源码（28 个路径全 OK，见 Metadata）。**一个镜像陷阱已排除：** `build/phase24/goldens/run_all.sh`（研究引用的本机 golden 门禁脚本）存在于磁盘但被 `.gitignore:2`（`build/`）忽略——**它只是验证命令，不是代码模拟，绝不能作为 pattern 来源写入计划**；golden 冻结的可跟踪面是 `native/tests/golden/*.txt` 与 `.planning/milestones/v3.0-phases/*/evidence/golden-freeze*.sha256`（两者均 tracked）。`golden-freeze-29.sha256` 本体不在 git 内（本机门禁产物），计划引用时只写命令与 tracked 校验面。

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart` [NEW] | service（headless core 宿主 + 取帧编排） | event-driven（wakeup 事件流）+ request-response（commandAsync） | `core/handle_lease.dart`（mpv_kit lib 新文件最新先例）+ `core/mpv.dart:42-119`（create 契约）+ `core/mpv.dart:277-288,332+,485-519`（Phase 32 拆除契约）+ `player/anime4k.dart`（纯 Dart 能力文件惯例） | role-match（无同形文件；三块先例拼装） |
| `packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart` [NEW] | utility（字节 LRU + 在途去重 + 失效） | transform（内存记账） | `core/handle_lease.dart`（单一记账归属 + 幂等 release + Expando 实例隔离） | role-match |
| `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart` [NEW] | facade + file-I/O（screenshot-to-file 中继 → Uint8List?） | batch（临时文件写读删） | `mpv_kit_video/lib/src/anime4k/shader_store.dart:252-281,350-358`（临时文件 staging + pid.seq 唯一名 + try/on Object 清扫 + `_deleteQuietly`） | role-match |
| `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart` [NEW] | model（请求/失败态/进度 + 解析） | transform | `player/models.dart:104-129`（MpvPlaylistEntry.fromNode）+ `:856-897`（MpvScreenshot/fromNode） | exact |
| `packages/mpv_kit/lib/mpv_kit.dart` [MOD] | config（barrel 只增导出） | — | 自身 :16-34（`show`/`hide` 导出清单） | exact |
| `packages/mpv_kit/lib/src/player/player.dart` [MOD，THMB-10] | service（screenshot 可选 format 参数 + 文档修正） | request-response | 自身 `screenshot` :1314-1322 与 `screenshotToFile` :1324-1331 | exact |
| `packages/mpv_kit/test/thumbnail_test.dart` [NEW] | test（真实 libmpv：spike S1-S12 固化 + THMB-02/06/08/09） | — | `handle_lease_test.dart`（最新真实 libmpv 姿态：头注/`_create`/evidence row）+ `api_surface_test.dart:13`（lavfi 合成源）+ `mpv_test.dart:508-543`（C5 数值门 + C5-PROBE）+ `fixtures/x9_cell.dart` + `x9_orphan_core_test.dart`（subprocess-cell，仅崩溃敏感命题用） | exact |
| `packages/mpv_kit/test/thumbnail_cache_test.dart` [NEW] | test（纯 Dart 单测，无 libmpv） | — | `models_test.dart:1-6`（「None of these need libmpv」头注姿态） | exact |
| `packages/mpv_kit/test/player_test.dart` [MOD，THMB-10 新 group] | test | — | 自身 `screenshot returns raw pixels` :198-209 | exact |
| `packages/mpv_kit/test/api_freeze_test.dart` [MOD（预计零改动；如需登记则只增）] | test（反射冻结） | — | 自身 `_seams` :31-44 + `_extensionSeamsPhase32` :47-56 + `_baseline` 追加注释先例 :74-80 | exact |
| `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart` [NEW] | facade/orchestrator（playlistEvents 编排 + start()） | event-driven（broadcast 流） | `anime4k/anime4k.dart:145-190`（facade 构造注入 binding + `@visibleForTesting .forTesting` + `_opSeq` 作废计数）+ `player/player.dart:546,673`（broadcast controller + getter） | role-match |
| `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_image.dart` [NEW] | utility（MpvScreenshot → ui.Image：拷贝+alpha=0xFF+stride 逐行） | transform | **无仓内模拟**（全仓库零 dart:ui 图像 API 用法）——机制面只有 34-RESEARCH §5 的 Flutter SDK 证据链 | none |
| `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_provider.dart` [NEW] | provider（ImageProvider loadImage 覆写） | request-response | **无仓内模拟**（全仓库零 ImageProvider 子类） | none |
| `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_widget.dart` [NEW] | component（加载/就绪/失败三态 widget） | event-driven | `example/lib/anime4k_panel.dart:1-9`（数据模型与 widget 拆分、fabricated snapshot 测试姿态） | role-match（widget 先例在 example 而非包内） |
| `packages/mpv_kit_video/test/thumbnail_video_test.dart` [NEW] | test（flutter_test，假引擎注入，无 libmpv 强制） | — | `anime4k_store_test.dart:10-25`（`_MemoryAssetBundle` 假注入）+ `controller_channel_test.dart:22-40`（REQUIRE_LIBMPV skip/fail 契约） | exact |
| `example/lib/debug_playback_sections.dart` [MOD，THMB-09 接入] | component | — | 自身 `PlaylistSection` :449-509 | exact |
| `example/integration_test/<thmb>_test.dart` [NEW（若加，A6 对照）] + `.github/workflows/native-verify.yml` [MOD（白名单逐文件加行）] | test + config | — | `stale_handle_test.dart`（33 期最新 integration 文件）+ yml :342-343/:361-366（integration 白名单逐文件） | exact |

---

## Pattern Assignments

### 1. `packages/mpv_kit/lib/src/thumbnail/thumbnail_engine.dart`（NEW — service，headless core 宿主 + 取帧编排）

**Analog A（mpv_kit lib 新文件骨架 + 生命周期原语纪律）：** `packages/mpv_kit/lib/src/core/handle_lease.dart`（Phase 33 产物，本仓库最新的 lib/src 新文件）。

**文件头惯例（:1-34，逐字形状——library 级 doc 写明：阶段出处、内部性/导出决策、契约条目、与正交面的关系）：**

```dart
/// Create-in-flight lease accounting for the render-context creation round
/// trip (Phase 33, C-#6 / LIFE-07; decided in 33-DECISIONS.md §A D1).
///
/// Internal lifecycle primitive. It is exported by the package barrel so the
/// two packages can both reach it (the dependency direction is mpv_kit_video
/// -> mpv_kit), but it adds zero members to `Mpv` or `Player` — the
/// api-freeze reflection test only reflects those two classes, so a new
/// class stays invisible to the frozen assertions. ...
///
/// Contract (33-DECISIONS.md §A D1..D3):
/// - acquire/release account by [Mpv] instance: ... this primitive is the
///   single accounting point.
/// - ... no timers, no delayed waits, no polling. There is no
///   native-finalizer fallback either (sdk#64897 stays open; ...).
///
/// This is the orthogonal complement of the disposed-after gate in `Mpv` ...
library;

import 'dart:async';

import '../player/player.dart';
import 'mpv.dart';
```

**移植方式：** 「Phase 33 → Phase 34 的出处行 + Contract bullet 列表 + `library;` + 相对 import（`../core/mpv.dart`、`../player/models.dart`）」逐字转写；禁止 import Flutter（anime4k.dart:3 的边界声明同款：`本文件属于纯 Dart 层（mpv_kit）：不依赖 Flutter、不做文件 I/O`——engine 文件同样不 import dart:ui；**例外是 `thumbnail_compat.dart` 可 import dart:io**，先例是 `ffi/library.dart:6` 已 import dart:io）。

**Analog B（headless 实例宿主契约）：** `core/mpv.dart:42-47`（`Mpv.create` 签名逐字）+ `:112-119`（`secureDefaultOptions` 逐字六项）+ `:62-70`（optionNotFound 容错跳过）：

```dart
  factory Mpv.create({
    String? libraryPath,
    Map<String, String> options = const {},
    bool secureDefaults = true,
    bool initialize = true,
  }) {
```

```dart
  static const secureDefaultOptions = <String, String>{
    'config': 'no',
    'load-scripts': 'no',
    'ytdl': 'no',
    'input-default-bindings': 'no',
    'input-vo-keyboard': 'no',
    'osc': 'no',
  };
```

```dart
          } on MpvException catch (err) {
            // Builds without Lua have no `ytdl`/`osc` options: the feature is
            // absent, so there is nothing to disable.
            if (err.error != MpvError.optionNotFound) rethrow;
            _recordIgnoredOption(mpv, e.key, err);
          }
```

**移植方式：** engine 每 worker 一个 `Mpv.create(secureDefaults: true, options: {vo:null, ao:null, hwdec:no, demuxer-max-bytes:…, keep-open:always, access-references:no, pause:yes})`——`optionNotFound` 容错让老 bundle 上 `access-references` 等选项缺失不炸 create（照抄 :62-70 的注释式容错语义，不重写）。**禁改**：`vo` 绝不能是 `libmpv`（`player.dart:122` 的 Player 默认，X3 红线）；绝不 `mpv.createClient`（`mpv.dart:222`——共享 video_out/demuxer，Anti-Pattern 1）。

**Analog C（拆除契约——THMB-08 四路径归零的唯一合法实现）：** `core/mpv.dart:277-288`（sync dispose 尾段，含 Phase 33 lease 检查）+ `:332-334`（disposeAsync 入口）+ `:485-496`（有界等待 + 弃置上报）+ `:511-519`（coreDisposed 显式等待口）：

```dart
    (_owner ? bindings.terminateDestroy : bindings.destroy)(handle);
    _disposeEpilogue();
    // Phase 32 (RULING D2): a [coreDisposed] waiter created before this
    // synchronous teardown resolves here — the destroy call above has
    // returned, so the core handle is gone.
    _completeCoreDisposed();
```

```dart
  Future<void> disposeAsync() async {
    if (_disposed) return;
    final coreGone = _coreDisposed ??= Completer<void>();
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

**移植方式：** engine `dispose()` = 对每个 worker core 依次 `disposeAsync()` + `await coreDisposed`（有界等待已内建，engine 不自写超时/弃置逻辑——Don't Hand-Roll 表逐字：「core 拆除 → Phase 32 disposeAsync + coreDisposed 有界等待契约」）；engine 侧 `if (_disposed) return; _disposed = true;` 幂等闸照 `video_controller.dart:539-540` 惯例。绝不 `Isolate.kill` / 布尔散落。

**Analog D（纯 Dart 能力文件的枚举/静态表惯例）：** `player/anime4k.dart:1-6,220-226`（library doc 边界声明 + `abstract final class` + const 表 + 「mpv_kit 不能 import mpv_kit_video，此集合须与 … 保持同步」的跨包同步注释）：

```dart
/// 本文件属于纯 Dart 层（`mpv_kit`）：不依赖 Flutter、不做文件 I/O。
library;
```

```dart
  /// 注意：`mpv_kit` 不能 import `mpv_kit_video`，此集合须与
  /// `packages/mpv_kit_video/lib/src/backend_api.dart` 中的 `_knownApis`
  /// （去除 `software`）保持同步。
```

**适配（不逐字移植）：** mode-A 取帧回合骨架来自 34-RESEARCH「Pattern 1」（本仓无先例——`commandAsync(['loadfile', uri, 'replace'])` → 等事件 → `screenshot-raw video rgba` → `stop`）；等待原语用 `mpv.events`（`mpv.dart:181` `Stream<MpvEventData> get events`）上的 `firstWhere((e) => e is PlaybackRestartEvent).timeout(bound)`——**这是既有测试惯语的引擎化**（`api_surface_test.dart:114-117`、`x9_cell.dart:157-162` 的 `observeProperty(...).firstWhere(...).timeout(bound)` 同形），不是新原语。事件类已在 `core/events.dart`：`PlaybackRestartEvent` :355、`EndFileEvent` :273、`FileLoadedEvent` :303、`ShutdownEvent` :168、`VideoReconfigEvent` :334。

---

### 2. `packages/mpv_kit/lib/src/thumbnail/thumbnail_cache.dart`（NEW — utility，字节 LRU + 在途去重 + 失效）

**Analog:** `core/handle_lease.dart`（生命周期记账原语的纪律面——单一归属、幂等、实例隔离、无定时器）。

**单一记账归属（:14-18 doc 逐字——缓存键/字节预算的单一归属照此措辞）：**

```dart
/// - acquire/release account by [Mpv] instance: each lease belongs to
///   exactly one core, and the count is the single owner of the "a create is
///   in flight" fact. Scattered booleans across the controller and the core
///   were the C-#6 defect shape; this primitive is the single accounting
///   point.
```

**幂等 release（:78-80 doc 逐字）：**

```dart
  /// Releases this lease. Idempotent: the first call removes it from the
  /// core's count and completes the snapshot waiters; further calls are
  /// no-ops. Release is a synchronous bookkeeping step — it never waits,
```

**实例隔离的载体惯例（:63-66）：**

```dart
  /// Lease lists keyed by core instance. Instance-keyed so two cores in one
  /// process (double-instance tests, helper isolates) never share counts.
  static final Expando<List<MpvCreateLease>> _leases =
      Expando<List<MpvCreateLease>>();
```

**移植方式：** LRU 用 `LinkedHashMap`（迭代序 = LRU 序，RESEARCH Pattern 2 骨架）+ 在途去重 `_inFlight.putIfAbsent` + 字节预算逐出；**键不含 `MpvPlaylistEntry.id`**（裁定）；失效判据（本地文件 size/mtime）经 `dart:io FileStat`（仅 compat 层或 cache 内 `import 'dart:io'`——放 cache 则 engine 保持零 io）。**缓存键组成的定稿是 D3 裁定**，本文件只供形状。

---

### 3. `packages/mpv_kit/lib/src/thumbnail/thumbnail_compat.dart`（NEW — facade + file-I/O，screenshot-to-file 中继）

**Analog:** `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart`——仓库唯一「临时文件 staging + 唯一名 + 失败清扫 + best-effort 删除」先例（S11 零残留断言的直接同构）。

**临时文件唯一名（:66 + :252-254）：**

```dart
  static int _tempSeq = 0;
```

```dart
        final tempFile = File('$targetPath.tmp.$pid.${_tempSeq++}');
        staged.add((tempFile, targetPath));
        await tempFile.writeAsBytes(bytes, flush: true);
```

**失败清扫（try/on Object 只删本调用产物 + rethrow，:274-281）：**

```dart
    } on Object {
      // Only remove temp staging files created by this call — never delete
      // already-published cache files that concurrent callers may be using.
      for (final (tempFile, _) in staged) {
        await _deleteQuietly(tempFile);
      }
      rethrow;
    }
```

**best-effort 删除（:350-358，S11「零残留」try/finally 的既有同形）：**

```dart
  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Best-effort cleanup during error recovery.
    }
  }
```

**移植方式：** compat 门面的中继 = `Directory.systemTemp`（`ffi/library.dart:6` 已 import dart:io，包依赖零新增）+ 每请求唯一文件名（照 `$pid.${_tempSeq++}` 组合惯例）+ 读字节后 try/finally 删除（**先例是 on Object 清扫；S11 要求成功路径也删——try/finally 覆盖成功/失败/取消/超时/dispose 五出口**）；失败一律转 `MpvThumbnailFailure`，门面出口 `Future<Uint8List?>` 永不抛（D10 形状）。**注意**：shader_store 的 sha256 校验依赖 `package:crypto`（mpv_kit_video 既有依赖）——mpv_kit 侧 compat **不得**因此引入 crypto（JPEG 魔数 FF D8/尾标 FF D9 是手写字节断言，S11 判据）。

---

### 4. `packages/mpv_kit/lib/src/thumbnail/thumbnail_models.dart`（NEW — model）

**Analog A（typed 失败态的解析纪律——「Parses … without throwing on missing or malformed fields」）：** `player/models.dart:104-129`（MpvPlaylistEntry）：

```dart
/// `playlist/N`。
final class MpvPlaylistEntry {
  /// Creates a playlist entry.
  const MpvPlaylistEntry({
    required this.filename,
    this.title,
    this.current = false,
    this.id,
    this.playing = false,
    this.duration,
  });

  /// Parses one `playlist` node without throwing on missing or malformed
  /// fields.
  ///
  /// Missing or non-string `filename` becomes `''`; missing or non-string
  /// `title` becomes `null`; ...
  factory MpvPlaylistEntry.fromNode(Map<String, Object?> m) => MpvPlaylistEntry(
    filename: m['filename'] is String ? m['filename'] as String : '',
    ...
  );
```

**Analog B（引擎产物的现有 model——引擎直接复用，不新建）：** `player/models.dart:856-897`（MpvScreenshot 逐字）：

```dart
/// Uncompressed screenshot from `screenshot-raw`.
final class MpvScreenshot {
  /// Creates a screenshot from raw pixel data.
  const MpvScreenshot({
    required this.width,
    required this.height,
    required this.stride,
    required this.format,
    required this.data,
  });

  /// Parses the node returned by `screenshot-raw`; null if malformed.
  static MpvScreenshot? fromNode(Object? node) {
    if (node is! Map<String, Object?>) return null;
    final w = _int(node['w']), h = _int(node['h']), s = _int(node['stride']);
    final data = node['data'];
    if (w == null || h == null || s == null || data is! List<int>) return null;
    return MpvScreenshot(
      width: w,
      height: h,
      stride: s,
      format: node['format'] as String? ?? 'bgr0',
      data: data,
    );
  }
  ...
  /// Bytes per row (may exceed `width * 4`).
  final int stride;
```

**Analog C（进度事件的 sealed 层级惯例）：** `player/models.dart:198-209`（MpvPlaylistEvent——「projection, not a list to maintain」语义 + `sealed class` + `final class` 子类）：

```dart
/// 播放列表投影事件（`Player.playlistEvents` 流的基本单位）。
///
/// Every event is derived from a **full mpv playlist snapshot diff** ...
sealed class MpvPlaylistEvent {
  /// Allows subclass construction; this base class is never instantiated.
  const MpvPlaylistEvent();
}
```

**移植方式：** `MpvThumbnailFailure`（reason 枚举，D9 六类 + timeout/cancelled/disposed）照 `Anime4kAssetException`/`Anime4kGateDecision` 的 typed 快照惯例（`anime4k.dart:201-213`：`final class` + const ctor + 每字段 doc）；进度三元组 `{completed, total, failed}` 照 sealed/final 层级；`MpvScreenshotFormat` 枚举（THMB-10/D8）词汇逐字 `bgr0/bgra/rgba/rgba64`（command.c:7893-7897，RESEARCH §1.1）。

---

### 5. `packages/mpv_kit/lib/mpv_kit.dart`（MOD — barrel 只增导出）

**Analog:** 自身 :16-34。导出按路径字母序、可选 `show`/`hide` 收窄（`:20` `show readNode, writeNode`、`:30-31` `show defaultHwdecFor, defaultHwdecForBackend`、`:32` `hide secondsToDuration, nodeInt`）：

```dart
export 'src/core/node.dart' show readNode, writeNode;
...
export 'src/player/anime4k.dart';
export 'src/player/hwdec_defaults.dart'
    show defaultHwdecFor, defaultHwdecForBackend;
export 'src/player/models.dart' hide secondsToDuration, nodeInt;
```

**移植方式：** 追加 `export 'src/thumbnail/thumbnail_engine.dart';` 等 4 行（D5 命名定稿后定 show/hide 面）。**规则**：`handle_lease.dart` 先例（:1-10 doc）——新类不进 `_baseline` 反射面（api_freeze 只反映 Mpv/Player），barrel 导出 = 公共 API 只增的合规面；头注 `library;` 上方的 `[MpvCreateLease]` 条目式（:11-13）照抄为新类加条目。

---

### 6. `packages/mpv_kit/lib/src/player/player.dart`（MOD — THMB-10 screenshot format 参数 + 文档修正）

**Analog:** 自身。现有两个截图出口（:1314-1331，逐字）——新参数只落在第一处：

```dart
  /// Current frame as raw pixels (`screenshot-raw`). With
  /// [includeSubtitles] the subtitles are drawn in (video resolution).
  Future<MpvScreenshot?> screenshot({bool includeSubtitles = false}) async {
    final node = await mpv.commandAsync([
      'screenshot-raw',
      includeSubtitles ? 'subtitles' : 'video',
    ]).result;
    return MpvScreenshot.fromNode(node);
  }

  /// Writes the current frame to [file]; the extension picks the format
  /// (`.png`, `.jpg`, `.webp`).
  Future<void> screenshotToFile(String file, {bool includeSubtitles = false}) =>
      mpv.commandAsync([
        'screenshot-to-file',
        file,
        includeSubtitles ? 'subtitles' : 'video',
      ]).result;
```

**移植方式：** `screenshot({bool includeSubtitles = false, MpvScreenshotFormat format = <现行为>})`——**可选命名参数 = 反射面零变化**（成员名仍是 `screenshot`），`_baseline` 零改动；默认值保持现行为（video/bgr0，只增不破）；flags 逻辑从三元改为查表（`subtitles` 优先级语义不动）；**doc 修正本体**：`MpvScreenshot.format`（models.dart:891-893）现文只列 `bgr0`/`rgba64` 两态且未警示填充字节——按 THMB-10 补 `bgra`/`rgba` 与「`bgr0` 填充字节未定义，不能直接当预乘 BGRA 使用」。Player 默认选项包（:111-124）**不动**（vo=libmpv 是 Player 身份，headless 引擎不经 Player）。

---

### 7. `packages/mpv_kit/test/thumbnail_test.dart`（NEW — 真实 libmpv 测试，spike 固化处）

**Analog A（最新真实 libmpv 测试姿态——头注逐字形状）：** `handle_lease_test.dart:1-10`：

```dart
// Real-libmpv unit tests for the create-in-flight lease primitive
// (Phase 33, C-#6 / LIFE-07; decided in 33-DECISIONS.md §A D1).
//
// Requires libmpv: set MPV_KIT_LIBMPV_PATH or have it on the loader path.
// Same posture as mpv_test.dart — the suite runs against a real library and
// fails loudly when one cannot be loaded; there is no silent skip on the
// mpv_kit side (CI sets MPV_KIT_REQUIRE_LIBMPV on the hosted legs, so a
// missing library is a failure there, never an invisible green).
@TestOn('vm')
library;
```

**`_create` 助手 + 长源 const（:19-29）：**

```dart
Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);

Player _createPlayer() =>
    Player(options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes'});

/// A long-playing source for the joint-acceptance case: ...
const _lavfi60 = 'av://lavfi:testsrc2=size=320x240:rate=30:duration=60';
```

**证据行惯例（:140-149——schema token + 键序即契约，CI 门禁 grep 源文件 token）：**

```dart
    // Prints one entry/scenario evidence row (house format; key order is
    // the contract, and the compact token in this source is what the CI
    // gates grep):
    // LEASE-PROBE {"schema":"lease-entry-1","entry":"disposeAsync","scenario":"wait-then-proceed","os":"windows"}
    void entryProbe(String entry, String scenario) {
      final row = jsonEncode(<String, Object?>{
        'schema': 'lease-entry-1',
        'entry': entry,
        'scenario': scenario,
        'os': Platform.operatingSystem,
      });
      print('LEASE-PROBE $row');
    }
```

**Analog B（lavfi 合成源 + subscribe-first 惯语）：** `api_surface_test.dart:13-14, 114-117`：

```dart
const _lavfi = 'av://lavfi:testsrc2=size=320x240:rate=30:duration=2';
const _timeout = Duration(seconds: 10);
```

```dart
      // Subscribe first: file-loaded may arrive before open() returns.
      final loaded = player.mpv.events
          .firstWhere((e) => e is FileLoadedEvent)
          .timeout(_timeout);
```

**Analog C（数值门 + 证据行——THMB-03/09 数值验收行照此）：** `mpv_test.dart:508-543`（C5 group：门限注释写明计算来源、唯一数值断言纪律、`C5-PROBE {"schema":"c5-block-1",...}` 紧凑 token）。

**Analog D（subprocess-cell——仅崩溃敏感命题用）：** `fixtures/x9_cell.dart:47-49,151-167` + `x9_orphan_core_test.dart:12-14,96-130`。cell 内 `_create()` 与事件收敛：

```dart
Mpv _create() => Mpv.create(
  options: const {'vo': 'null', 'ao': 'null', 'idle': 'yes', 'terminal': 'no'},
);
```

```dart
    final playing = mpv
        .observeProperty('core-idle')
        .firstWhere((v) => v == false)
        .timeout(_playingBound);
    mpv.command(['loadfile', _lavfi]);
    await playing;
```

harness 记录契约（:96-110：「Outcome is recorded, never asserted to a single value」——X9-PROBE/X9-FINDING 双 token）。**移植方式：** spike S1-S12 主体落在 `thumbnail_test.dart`（新 token 建议 `THMB-PROBE {"schema":"thmb-…-1",…}`，一行一命题）；仅当某命题可能原生崩溃（如 S4 负 stride 探针、S12 损坏文件）时照 x9 形态拆 cell——默认不用。**tag 纪律**（`dart_test.yaml` 现行）：**不落 `lifecycle`（默认 skip，覆盖跑不执行）、不落 `failure-injection`（那是聚焦跑的附加 tag）**——缩略图测试默认全跑、自动进 coverage 目录扫描（native-verify.yml:113-116，A6）。

---

### 8. `packages/mpv_kit/test/thumbnail_cache_test.dart`（NEW — 纯 Dart 单测）

**Analog:** `models_test.dart:1-6`（「None of these need libmpv」头注姿态逐字）：

```dart
// Pure-Dart unit tests: node parsing of the Player models, error mapping,
// option validation, event decoding from hand-built native structs and the
// in-memory stream source. None of these need libmpv.
@TestOn('vm')
library;
```

**移植方式：** LRU 逐出序 / 在途去重单 Future / mtime 失效 / 并发上限≤n / 优先级带次序 / 取消不计入 completed——全部无 libmpv（engine 依赖经构造注入假 fetch 函数，照 `Anime4kBinding` 的函数字段注入惯例，见 §11）。THMB-05 的「假 core 注入」即此形态：cache/queue 原语可测于 `thumbnail_cache_test.dart`，真实并发冒烟才进 `thumbnail_test.dart`（RESEARCH Test Map 行 THMB-05 逐字分工）。

---

### 9. `packages/mpv_kit/test/player_test.dart`（MOD — THMB-10 新 group）

**Analog:** 自身 `screenshot returns raw pixels of the current frame`（:198-209，逐字——真实 libmpv + 尺寸/stride 断言形状）：

```dart
  test('screenshot returns raw pixels of the current frame', () async {
    // video-params can precede the first displayed frame on slow runners;
    // a frame exists once playback time advances.
    await player.open(_lavfi);
    await _until(player.position, (p) => p > Duration.zero);
    player.pause();
    final shot = await player.screenshot();
    expect(shot, isNotNull);
    expect(shot!.width, 320);
    expect(shot.height, 240);
    expect(shot.data.length, shot.stride * shot.height);
  });
```

**移植方式：** 新 group 相邻追加：显式 `format: rgba` 请求 → `expect(shot!.format, 'rgba')` 往返；四枚举值各一条（rgba64 在 320x240 lavfi 上的往返）；默认参数调用仍是 `bgr0`（不破断言）。收敛惯语沿用 `_until(state, predicate)`（本文件既有）。

---

### 10. `packages/mpv_kit/test/api_freeze_test.dart`（MOD — 预计零改动；登记只增）

**Analog:** 自身。**零改动论证**（:1-9 头注 + `publicMembers` :15-22）：反射只测 `Mpv`/`Player` 两类——`ThumbnailEngine` 等新类不在 `_baseline` 键内 = 天然不可见；`screenshot` 加可选命名参数不改成员名集合 = 零漂移。**若需登记（仅当新增 ForTesting 缝）**，两种只增先例：`_seams` 追加（:31-44）与 `_extensionSeamsPhase32` 常量（:47-56，extension 成员对 `publicMembers` 不可见）。**`_baseline` 追加注释先例**（:74-80）：

```dart
    // Phase 32 (C-#5, RULING D2 adopt): the explicit bounded wait on the
    // core teardown ("dispose() returning != core gone").
    'coreDisposed',
    ...
    // Phase 32 (C-#5, RULING D3): the async teardown entry.
    'disposeAsync',
```

**红线（33-PATTERNS Pitfall 8 沿用）：** 绝不删除/改写 `_seams`/`_baseline` 既有行；新枚举类型（`MpvScreenshotFormat`）不需要也不得添加进 `_baseline` 键（加了反而把冻结面扩大到新类）。

---

### 11. `packages/mpv_kit_video/lib/src/thumbnail/mpv_thumbnails.dart`（NEW — 便捷层门面）

**Analog A（facade 构造注入 + 测试缝 + 作废计数）：** `anime4k/anime4k.dart:145-190`（逐字）：

```dart
final class Anime4k {
  /// Creates an [Anime4k] facade bound to [player], [controller], and [store].
  ///
  /// When [store] is omitted, a default [Anime4kShaderStore] is created.
  Anime4k(
    Player player,
    MpvVideoController controller, [
    Anime4kShaderStore? store,
  ]) : _store = store ?? Anime4kShaderStore(),
       _binding = Anime4kBinding(
         backend: () => controller.backend,
         reason: () => controller.reason,
         applyChain: player.setAnime4kChain,
         clearChain: player.clearAnime4kChain,
         readChain: () => _readLiveShaders(player),
       );

  /// Creates an [Anime4k] facade with an injected [binding] for headless tests.
  @visibleForTesting
  Anime4k.forTesting({
    required Anime4kBinding binding,
    required Anime4kShaderStore store,
  }) : _binding = binding,
       _store = store;
  ...
  /// Monotonically incremented on every manual [enable] / [disable] invocation.
  ///
  /// Used both to drop superseded async [enable] calls after `ensureAll` and to
  /// let [Anime4kAutoTier] observe manual facade calls even across empty states
  /// or async disk-unpack boundaries.
  int _opSeq = 0;
```

**移植方式：** `MpvThumbnails` 构造收 `(Player player, [ThumbnailEngine? engine])` + `@visibleForTesting .forTesting` 缝注入假引擎（`thumbnail_video_test.dart` 的「假引擎注入」零 libmpv 依赖由此实现）；**作废计数 `_opSeq` 形态直接移植**为「父级 Player 关闭/重新 start 后作废在途编排」的取消机制。**构造零副作用裁定**与 Anime4k 的差异点：Anime4k 构造即绑定闭包（无 IO 副作用，合规），`MpvThumbnails` 还须把「建 engine + 订阅 playlistEvents」推迟到 `start()`（Pitfall 10）——这是对先例的**收紧适配**，不是违反。

**Analog B（playlistEvents 编排面）：** `player/player.dart:546,673`（broadcast controller + getter）+ `models.dart:198-209`（事件语义「projection to react to」）：

```dart
  final _playlistEvents = StreamController<MpvPlaylistEvent>.broadcast();
```

```dart
  Stream<MpvPlaylistEvent> get playlistEvents => _playlistEvents.stream;
```

**移植方式：** 门面订阅 `player.playlistEvents`（`EntriesAdded`/`CurrentChanged` → 按需入队；进度流经自身 broadcast controller 输出 `{completed,total,failed}`，取消不计入 completed）；`dispose()` 退订 + 关引擎，形状照 `video_controller.dart:538-551`（幂等闸 `_disposed` 先置位 + try/finally 收流）：

```dart
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    ...
    try {
      ...
    } finally {
      _closeEvents();
    }
  }
```

---

### 12. `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_image.dart`（NEW — dart:ui 转换）⚠ 无仓内模拟

**Analog:** 无（全仓库 `grep -rn "ImageProvider|ImmutableBuffer|ImageDescriptor|instantiateCodec|dart:ui"` 于 packages/ 与 example/lib/ 零命中——已核实）。**机制面唯一来源是 34-RESEARCH §5 的 SDK 证据链**：`ui.ImmutableBuffer.fromUint8List`（3.38.0 tag 框架用法 VERIFIED `image_provider.dart:1639,1719`）→ `ImageDescriptor.raw(buffer, {required width, required height, int? rowBytes, required pixelFormat})`（sky_engine `painting.dart:8983-8989`）→ `descriptor.instantiateCodec(...)`（:2727）。

**可移植的仓内纪律（来自近邻）：**
- 拷贝 + alpha=0xFF 扫描是纯字节操作——形状照 `models.dart` 的 `fromNode` 手写解析纪律（显式 is 检查，不赌类型）；
- stride 逐行拷贝契约 = `MpvScreenshot.stride` doc（models.dart:888-889「may exceed `width * 4`」）+ `handle_lease_test.dart:113-119` 的「pin both halves」双半钉住法（A2 下限核对门照此写：本机 3.50 签名 + `git -C D:/flutter show 3.38.0:<path>` 下限签名，两条都要）；
- dart:ui import 只允许在此包（裁定 + `anime4k.dart:3` 边界声明的镜像措辞写进本文件头注）。

**Planner 指引：** 本文件的 API 调用面按 RESEARCH §5 写，**每个 dart:ui 调用点在计划里对应一条 A2 下限核对步骤**；禁用 `decodeImageFromPixels`/`loadBuffer`（弃用面，RESEARCH State of the Art 表）。

---

### 13. `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_provider.dart`（NEW — ImageProvider）⚠ 无仓内模拟

**Analog:** 无（全仓库零 `ImageProvider` 子类）。Flutter 3.38 下限的 `loadImage` 覆写形状只有 RESEARCH State of the Art 表一句（3.7 起 `loadBuffer` 已弃用）+ 框架 3.38.0 tag 的 `image_provider.dart` 用法（A2 门覆盖）。

**可移植的仓内纪律：** 缓存驱逐联动（引擎 LRU 逐出 → evict 对应 provider 键，Pitfall 11）的记账单归属纪律照 `handle_lease.dart`（§2）；三态（加载/就绪/失败）typed 状态照 `Anime4kStatus` 快照惯例；**失败不抛 UI**（裁定）——provider 的错误面返回失败态对象而非抛异常。

---

### 14. `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_widget.dart`（NEW — 三态 widget）

**Analog:** `example/lib/anime4k_panel.dart:1-9`（模型/widget 拆分 + fabricated snapshot 测试姿态，逐字）：

```dart
// Anime4K overlay panel (A4K-05): interactive mode selector (6 official modes
// + off), Fast/HQ variant toggle, opt-in Auto Tier switch (D-01), and live
// status line (showing real facade read-back and red unsupported banner on
// software backends).
//
// The data layer ([Anime4kPanelModel]) is split from the widget so widget
// tests can run on fabricated snapshots with zero libmpv dependency.
library;
```

**移植方式：** widget 只消费不可变快照（`@immutable final class` + const ctor，照 `Anime4kPanelModel` :17-56）；加载/就绪/失败三态 = `Anime4kStatus.supported+message` 的横竖变形；**注意**：该先例在 `example/` 而非包内——包内 widget 目录此前不存在（mpv_kit_video 现有 lib/src 只有 anime4k/ 与两个控制器文件），`src/thumbnail/` 目录是该包第一个「组件型」目录，命名/导出照 `src/anime4k/` 同构（barrel 追加 export 行，见 §16 barrel 惯例）。

---

### 15. `packages/mpv_kit_video/test/thumbnail_video_test.dart`（NEW — flutter_test 假引擎）

**Analog A（假资源/假引擎注入——零 libmpv）：** `anime4k_store_test.dart:10-25`（`_MemoryAssetBundle` 逐字形状）：

```dart
final class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets, {this.onLoad});

  final Map<String, Uint8List> assets;
  final Map<String, int> loadCounts = <String, int>{};
  final Future<void> Function(String key)? onLoad;

  @override
  Future<ByteData> load(String key) async {
    loadCounts[key] = (loadCounts[key] ?? 0) + 1;
    ...
    return ByteData.sublistView(bytes);
  }
}
```

**移植方式：** 假 `ThumbnailEngine` = 手写 final class 实现引擎公共接口（返回预设 `MpvScreenshot`/`MpvThumbnailFailure`），经 `MpvThumbnails.forTesting` 注入（§11 缝）；像素 → ui.Image 断言用真 `ImmutableBuffer`（flutter_test 环境可用 dart:ui，无需 libmpv）。

**Analog B（REQUIRE_LIBMPV skip/fail 契约——仅当该文件触到真引擎时需要）：** `controller_channel_test.dart:22-40`：

```dart
bool _libmpvAvailable() {
  try {
    MpvLibrary.open();
    return true;
  } on MpvLibraryNotFound {
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final available = _libmpvAvailable();
  if (!available && Platform.environment['MPV_KIT_REQUIRE_LIBMPV'] != null) {
    fail(
      'libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not '
      'be loaded — set MPV_KIT_LIBMPV_PATH (see README)',
    );
  }
  final skip = available ? null : 'libmpv not available';
```

**判定规则（研究 Test Map THMB-07 行逐字）：** 「假引擎注入，无 libmpv 依赖」——若计划把该文件设计为纯假引擎，**不需要** skip/fail 守卫（比 controller_channel_test 更简）；只有混入真 libmpv 冒烟 group 时才照抄 §Analog B。CI 置位点 `flutter-plugin.yml:95`（`MPV_KIT_REQUIRE_LIBMPV=1`）。

---

### 16. `example/lib/debug_playback_sections.dart`（MOD — PlaylistSection 接入）

**Analog:** 自身 `PlaylistSection`（:449-509，section 形状逐字）：

```dart
/// Playlist editing, loop modes and chapter jumps.
final class PlaylistSection extends StatelessWidget {
  /// Creates the playlist group bound to [ctx].
  const PlaylistSection({super.key, required this.ctx});

  /// Shared action context.
  final DebugContext ctx;

  @override
  Widget build(BuildContext context) {
    final p = ctx.player;
    return DebugSection(
      title: '播放列表与章节',
      children: [
        DebugTextAction(...),
        DebugButton('上一个', () => ctx.run('previous', p.previous)),
        ...
        for (final (i, entry) in p.playlist.value.indexed) ...[
          DebugButton(
            '#$i${entry.current ? '*' : ''} '
            '${entry.title ?? entry.filename}',
            () => ctx.run('jump $i', () => p.jump(i)),
          ),
```

**移植方式：** 缩略图接入 = 新 section（或 PlaylistSection 内追加块）消费 `MpvThumbnails` 门面：按钮/开关照 `DebugButton`/`ctx.run` 惯例；条目列表消费 `p.playlist.value`（不新增 `MpvPlaylistEntry` 字段——裁定）；缩略图展示走 §14 widget。**THMB-09 验证分层**：本文件是人工验证载体（不经 integration mock），自动化面是 mpv_kit 的 `thumbnail_test.dart`（CI 三平台腿自动携带）。

---

### 17. `example/integration_test/<thmb>_test.dart`（NEW，条件性）+ `.github/workflows/native-verify.yml`（MOD，条件性）

**Analog A（最新 integration 文件——33 期 `stale_handle_test.dart`，文件头契约注释惯例沿用 real_plugin_test 形状，33-PATTERNS §13 已载）：** 无 mock 契约、`INTEGRATION {json}` 证据行、`tester.runAsync` 包裹、幂等 dispose。THMB-09 的 integration 文件若加，同样形状；Player 选项惯例照 `x9_cell.dart:47-49`（headless 面）——但 integration 是真实渲染路径，选项照 `real_plugin_test.dart`（`vo:libmpv` 族），**不是** headless 选项集（两套选项集用途不同，勿混）。

**Analog B（CI 白名单——integration 是逐文件显式列出，加文件必须加行）：** `native-verify.yml` linux 腿（:342-343）与 macos/windows 腿（:361-366 区域，现行逐字）：

```yaml
            linux)
              export LD_LIBRARY_PATH="$libdir:${{ github.workspace }}/stage/deps${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
              cd example && xvfb-run -a flutter test integration_test/real_plugin_test.dart -d linux
              xvfb-run -a flutter test integration_test/stale_handle_test.dart -d linux
```

**移植方式：** 每平台腿至少一行 `flutter test integration_test/<thmb>_test.dart -d <target>`；**mpv_kit 侧 `test/thumbnail_*.dart` 不需要加行**——coverage 跑是目录扫描（native-verify.yml:113-116 `test_with_coverage`），新测试文件自动携带（A6 VERIFIED）；macOS 腿若 bundle 差异照 `env -u MPV_KIT_LIBMPV_PATH` 与 recorded-not-gated 先例（:361-362 注释块）。**判定规则：** 若计划不加 integration 文件（人工验证 example 已满足 THMB-09 验证分层），则 yml 零改动——这是 planner 的二选一裁定，两分支的先例都已列出。

---

## Shared Patterns

### S1. 选项钉死与容错（裸 Mpv.create 契约面）
**Source:** `core/mpv.dart:42-47`（签名）、`:112-119`（secureDefaultOptions 逐字）、`:62-70`（optionNotFound 容错）
**Apply to:** `thumbnail_engine.dart` worker 创建 + `thumbnail_test.dart` 全部 `_create`
每 worker：`Mpv.create(secureDefaults: true, options: {vo:null, ao:null, hwdec:no, demuxer-max-bytes:小预算, keep-open:always, access-references:no, pause:yes})`；未知选项容错语义免费继承（老 bundle 缺 `access-references` 不炸）；测试断言创建后读回 `vo`/`demuxer-max-bytes`（Pitfall 3）。**绝不**经 `Player`（`player.dart:122` vo=libmpv）或 `createClient`（`mpv.dart:222`）。

### S2. 幂等拆除闸 + 有界等待（Phase 32/33 契约复用）
**Source:** `core/mpv.dart:277-288`（dispose 尾段）、`:332-334`（disposeAsync）、`:485-496`（有界等待+弃置上报）、`:511-519`（coreDisposed）、`video_controller.dart:538-551`（幂等闸先置位 + finally 收流）
**Apply to:** `thumbnail_engine.dart` dispose、`mpv_thumbnails.dart` dispose
`if (_disposed) return; _disposed = true;` 首行惯例；N 个 core 逐个 `disposeAsync()` + `coreDisposed` 有界等待——engine 不自写超时（Don't Hand-Roll 逐字）；THMB-08 四路径后存活计数断言用引擎内部计数口（`handle_lease_test.dart:43` 的 `outstanding(mpv)` 计数先例同形）。

### S3. typed 失败态、永不抛（解析纪律）
**Source:** `models.dart:104-129`（fromNode 无抛解析）、`:856-897`（MpvScreenshot）、`anime4k/anime4k.dart:21-44`（typed exception + 快照）
**Apply to:** `thumbnail_models.dart`、engine 全部公共出口、compat 门面 null 转换
每字段显式 is 检查、malformed → null/typed 失败；异常类 `implements Exception` + `toString` 带 context（shader_store :22-37 形状）；门面 `Future<Uint8List?>` 永不抛（裁定逐字）。

### S4. 临时文件纪律（唯一名 + 全路径清扫 + best-effort 删除）
**Source:** `anime4k/shader_store.dart:66,252-254,274-281,350-358`；测试侧 `anime4k_api_test.dart:31-40`（`Directory.systemTemp.createTempSync('mpv_kit_*_test')` + `tearDownAll` 删除）
**Apply to:** `thumbnail_compat.dart` 中继 + `thumbnail_test.dart` S11
`$pid.${_tempSeq++}` 唯一名惯例；S11 的 try/finally 必须覆盖成功路径（比 shader_store 的 on-Object 清扫更严——五出口零残留是 S11 断言本体）；测试临时目录前缀 `mpv_kit_*_test` 惯例 + 显式删除。

### S5. 事件收敛惯语（subscribe-first + firstWhere + timeout，无轮询无 sleep）
**Source:** `api_surface_test.dart:114-117`（subscribe-first 注释逐字）、`x9_cell.dart:157-162`（observeProperty firstWhere timeout）、`handle_lease_test.dart:136` 注释（「Convergence is event-driven or synchronous; the only timed waits are the tested bound itself and the existing 30 s caps — no timers, no deferred waits, no polling of our own」）
**Apply to:** engine mode-A 等待（PLAYBACK_RESTART/END_FILE）+ 全部新测试
事件类已备：`events.dart` :168/:273/:303/:334/:355。**里程碑红线**：禁 sleep / retry / 重跑直到绿——此惯语是唯一合法等待形状。

### S6. 证据行（紧凑 token + 键序即契约 + 门禁 grep 源文件）
**Source:** `handle_lease_test.dart:140-149`（LEASE-PROBE）、`mpv_test.dart:521-542`（C5-PROBE 数值门 + 计算来源注释）、`x9_orphan_core_test.dart:60-61,100-123`（X9-PROBE/X9-FINDING 双 token 记录契约）
**Apply to:** `thumbnail_test.dart`（建议 `THMB-PROBE {"schema":"thmb-<命题>-1",…}`）+ THMB-03 Windows 数值行
每命题/每路径一行；数值行的门限注释写明计算来源（C5 注释形状 :511-517）；记录-not-断言的命题（S7 偏色、S2c 命中率）照 X9-FINDING 形态，不当单值断言。

### S7. 测试验证分层与库可用性契约
**Source:** `models_test.dart:1-6`（纯 Dart 无 libmpv）↔ `handle_lease_test.dart:4-8`（mpv_kit 侧缺库即 fail，无静默 skip）↔ `controller_channel_test.dart:22-40`（video 侧 skip + CI REQUIRE_LIBMPV=1 时 fail，`flutter-plugin.yml:95`）↔ integration 禁 mock
**Apply to:** 三个新测试文件 + 条件性 integration 文件
`thumbnail_test.dart`（真实 libmpv，mpv_kit 侧 fail-loudly 姿态）；`thumbnail_cache_test.dart`（纯 Dart）；`thumbnail_video_test.dart`（假引擎，纯 flutter_test，无需守卫；混真库才加 §15 Analog B）；`dart_test.yaml` tag 纪律：不落 `lifecycle`/`failure-injection`（默认全跑 + coverage 自动携带，native-verify.yml:113-116 A6）。

### S8. facade 注入缝 + 作废计数（便捷层可测性）
**Source:** `anime4k/anime4k.dart:145-190`（构造注入 binding + `@visibleForTesting .forTesting` + `_opSeq`）
**Apply to:** `mpv_thumbnails.dart`
`forTesting` 命名缝是仓库唯一直接先例；`_opSeq` 单调计数是「作废在途异步操作」的既有机制（enable supersede）——移植为父级关闭/重启的编排作废。**收紧点：** 构造零副作用（裁定）→ 引擎创建与订阅都进 `start()`。

### S9. 纯 Dart 层边界声明 + 跨包依赖方向
**Source:** `player/anime4k.dart:1-6`（「不依赖 Flutter、不做文件 I/O」）、`:221-226`（「mpv_kit 不能 import mpv_kit_video」同步注释）、`handle_lease.dart:4-10`（「exported by the package barrel … adds zero members to Mpv or Player」）
**Apply to:** `thumbnail_engine.dart`/`thumbnail_cache.dart`/`thumbnail_models.dart`（零 Flutter import）与 `thumbnail_compat.dart`（可 dart:io、仍零 Flutter）；每个文件头注写明边界与 api_freeze 不可见性。dart:ui 只在 mpv_kit_video（裁定）。

### S10. barrel 只增 + api_freeze 零漂移联动
**Source:** `mpv_kit.dart:16-34`、`mpv_kit_video/lib/mpv_kit_video.dart`（`export 'src/anime4k/anime4k.dart';` 形状）、`api_freeze_test.dart:31-56,74-80`
**Apply to:** 两包 barrel + THMB-10
新类进 barrel = 公共 API 只增（合规面）；反射冻结零变化（新类不在 `_baseline` 键；可选命名参数不改成员名）；若加 ForTesting 缝照 `_seams`/`_extensionSeams*` 只增，**绝不**把 `ThumbnailEngine` 等新类型加进 `_baseline` 键。

### S11. golden 门禁（验证命令，非代码模式）⚠ 路径卫生
**Source（tracked）:** `native/tests/golden/*.txt`、`.planning/milestones/v3.0-phases/*/evidence/golden-freeze*.sha256`
**非 tracked:** `build/phase24/goldens/run_all.sh` 与 `golden-freeze-29.sha256`（`.gitignore:2 build/`——本机门禁产物）
**Apply to:** 阶段 verify 门（保护面零改动仍复验——裁定）
计划里只写**命令**（`bash build/phase24/goldens/run_all.sh` + `sha256sum -c`）与 **tracked 校验面**；不得把 build/ 下任何文件当模拟/编辑对象（改了也活不过 checkout）。

---

## No Analog Found

| File | Role | Data Flow | Reason / Planner 指引 |
|------|------|-----------|------------------------|
| `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_image.dart` | utility | transform | **全仓库零 dart:ui 图像 API 用法**（ImmutableBuffer/ImageDescriptor/instantiateCodec 零命中，已 grep 核实）。机制链唯一来源 = 34-RESEARCH §5（3.38.0 tag 框架用法 + 本机 sky_engine 签名，均带 path:line）。计划必须内置 A2 下限核对门（`git -C D:/flutter show 3.38.0:packages/flutter/lib/src/painting/image_provider.dart` 或 CI 矩阵），每 dart:ui 调用点一条 |
| `packages/mpv_kit_video/lib/src/thumbnail/thumbnail_provider.dart` | provider | request-response | **全仓库零 ImageProvider 子类**。`loadImage` 覆写形状只有 RESEARCH State of the Art 一行（3.7 起 loadBuffer 弃用）；下限行为并入 A2 门。仓内可移植的只有记账纪律（S2/S8）与三态 typed 快照（S3） |

这两项是本阶段仅有的「机制无仓内先例」文件——但都属「Flutter 现役 API 的标准用法」（RESEARCH Don't Hand-Roll 表：原始像素→ui.Image 用现役 raw 链），风险由 A2 下限核对门吸收，不是发明面。其余 15 个文件均有 exact 或 role-match 仓内先例。

---

## Metadata

**Analog search scope:** `packages/mpv_kit/lib/src/{core,player,ffi}/`、`packages/mpv_kit/test/`（含 `fixtures/`）、`packages/mpv_kit_video/lib/src/`（含 `anime4k/`）、`packages/mpv_kit_video/test/`、`example/lib/`、`example/integration_test/`、`.github/workflows/`、`native/tests/golden/`
**Files scanned:** 约 45 个（git ls-files 三批 + wc -l 16 个 + 定向 grep 12 次 + 全文/分段 Read 13 次）
**Reads consumed:** `player/anime4k.dart`、`core/handle_lease.dart`（:1-80）、`mpv_kit/lib/mpv_kit.dart`、`anime4k/shader_store.dart`、`api_surface_test.dart`、`fixtures/x9_cell.dart`、`x9_orphan_core_test.dart`、`handle_lease_test.dart` 全文；`models.dart`（:100-129、:830-899）、`player.dart`（:54-128、:1300-1344）、`mpv.dart`（:36-135、:277-300、:470-516）、`anime4k/anime4k.dart`（:1-60、:145-205）、`controller_channel_test.dart`（:1-120）、`api_freeze_test.dart`（:1-80）、`video_controller.dart`（:530-560）、barrel 与 example 各段、workflow 各段
**Tracked-source gate:** 28 个候选模拟路径 `git ls-files --error-unmatch` 全部非空；`build/phase24/goldens/run_all.sh` 与 `golden-freeze-29.sha256` 确认为 gitignored 本机产物并已排除出模拟面（见 S11）
**Line drift note:** 相对 33-PATTERNS（2026-12-12 映射），`mpv.dart` 拆除契约行号整体 +16~+49（Phase 33 lease 检查落点 :278-286 所致）；本文件行号全部按 `af05625` HEAD 重新核对
**Pattern extraction date:** 2026-12-13
**Planner 输入衔接:** 裁定 D1（默认时间点比例）、D2（缓存/demuxer 预算数值）、D3（缓存键组成）、D5（API 命名——引擎 `ThumbnailEngine` + 门面 `MpvThumbnails` 为 RESEARCH 建议组合）、D6（worker 宿主形态）、D8（format 参数形状 enum vs String）、D9（失败枚举分类）、D10（compat 门面签名）、D11（越界钳制）——研究 §Decisions Needed 已列选项与倾向；本文件只供形状，不定裁定。二选一裁定：integration 文件加与不加（§17 两分支先例均备）。
