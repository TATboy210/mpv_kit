---
phase: 26-a4k-anime4k
reviewed: 2026-12-02T05:53:26Z
depth: deep
files_reviewed: 18
files_reviewed_list:
  - packages/mpv_kit/lib/mpv_kit.dart
  - packages/mpv_kit/lib/src/player/anime4k.dart
  - packages/mpv_kit/lib/src/player/player.dart
  - packages/mpv_kit_video/lib/mpv_kit_video.dart
  - packages/mpv_kit_video/lib/src/anime4k/anime4k.dart
  - packages/mpv_kit_video/lib/src/anime4k/shader_store.dart
  - packages/mpv_kit_video/assets/anime4k/MANIFEST.txt
  - packages/mpv_kit_video/assets/anime4k/LICENSE
  - packages/mpv_kit_video/pubspec.yaml
  - packages/mpv_kit_video/third_party/README.md
  - packages/mpv_kit_video/CHANGELOG.md
  - example/lib/anime4k_panel.dart
  - example/lib/hud.dart
  - example/lib/main.dart
  - example/integration_test/anime4k_smoke_test.dart
  - example/integration_test/anime4k_matrix_test.dart
  - example/integration_test/anime4k_hwdec_test.dart
  - .github/workflows/native-verify.yml
findings:
  critical: 2
  warning: 7
  info: 6
  total: 15
  necessity: 1
status: issues_found
---

# Phase 26: Code Review Report

**Reviewed:** 2026-12-02T05:53:26Z
**Depth:** deep
**Files Reviewed:** 18 (含 14 个 vendored `.glsl` 资产 SHA-256 校验，不含生成代码与原生 vendored 目录)
**Status:** issues_found

## Summary

本次对抗式审查覆盖 `feat/mpv-master-upgrade` 分支 `639bfa4..HEAD` 的 Phase 26（A4K Anime4K）全部源码、资产清单、示例面板、集成测试与 CI 工作流变更，并跨文件追踪了 `Mpv.setProperty` / `tryGetProperty`、`writeNode`、`MpvVideoController` 与 `backendApiName` 的调用链。

**已验证通过的核心不变量（Correctness Anchors）：**
- **node-array 写入唯一形态**：`Player.setAnime4kChain` / `clearAnime4kChain` 均使用 `mpv.setProperty('glsl-shaders', List<String>)`；库代码内针对 `setPropertyString('glsl-shaders'...)`、`glslShaders`、`glsl-shaders-clear`、`glsl-shader-bind`、`append-play` 与链拼接 `.join(` 均为 0 命中。
- **受保护面与 API 冻结**：`git diff 639bfa4..HEAD -- packages/mpv_kit_video/src native/tests` 为零差异；`Player` 仅新增 `setAnime4kChain` / `clearAnime4kChain`（已纳入 `api_freeze_test.dart`），现有签名零变更；新类型均已从 `mpv_kit.dart` / `mpv_kit_video.dart` barrel 导出；`mpv_kit_video/pubspec.yaml` 仅新增 `crypto: ^3.0.8`。
- **资产与 12 链完整性**：14 个 `.glsl` 与 `LICENSE` 在 `MANIFEST.txt` 中 `sha256sum -c` 15/15 通过；`Anime4kChain.chains` 全部 12 条链逐条核对上游 Anime4K v4.0.1 `GLSL_Instructions.md` 无误、无重复。
- **渲染器门控**：软件渲染器及未知/空 `reason` 均在 Dart 层返回 typed unsupported `Anime4kStatus`，不会触碰 `glsl-shaders`。

**主要缺陷汇总：**
本次发现 **2 个 BLOCKER（Critical）**、**7 个 WARNING（含 1 个 necessity）** 和 **6 个 INFO**。最严重的问题集中在 `Anime4kAutoTier` 的两个状态机/并发缺陷：
1. 手动关闭 Anime4K（`facade.disable()` / `clearAnime4kChain()` 将 `glsl-shaders` 清空为 `[]`）被 `live.isEmpty` 特判放行，未触发永久 override，导致下一次 `videoParams` 事件重新把着色器打开，且 `stop()` 会把旧 `_manualSnapshot` 写回覆盖用户的手动关闭。
2. `_runSingleTick` 在 `await _facade.enable(...)` 挂起于磁盘 I/O（`ensureAll`）期间，未在落盘前重检 `_generation` 和实时 `glsl-shaders`，导致期间的外部手动写入会被覆盖且永久丢失 override 判定，且 `stop()` 后仍会执行一次多余的着色器写入。

此外，`Anime4kShaderStore.ensureAll` 存在“先 `rename` 到正式缓存路径、后校验 SHA-256”的未校验窗口与相对/`~~/` 路径未拦截问题，`Anime4k.enable()`/`disable()` 缺少并发串行化，`Anime4kPanel` 在错误态与 Auto 切换路径上存在多处状态 bug，`native-verify.yml` 的 `integration-test` job 缺少 `timeout-minutes`。

## Narrative Findings (AI reviewer)

## Critical Issues

### CR-01: Anime4kAutoTier 将外部手动清空 `glsl-shaders` 误判为未覆盖，导致自动重新启用并破坏手动关闭

**File:** `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:618, 693`
**Severity:** BLOCKER
**Issue:**
在 `_runSingleTick`（第 690–702 行）与 `stop()`（第 615–630 行）中，外部覆盖检测错误地放行了空列表 `live.isEmpty`：
```dart
// line 692-695
final matchesBaseline =
    live.isEmpty ||
    (last == null && listEquals(live, _manualSnapshot)) ||
    (last != null && listEquals(live, last));
```
```dart
// line 617-621
final externallyModified =
    live.isNotEmpty &&
    !(last == null
        ? listEquals(live, _manualSnapshot)
        : listEquals(live, last));
```
当 `autoTier` 自身期望 `glsl-shaders` 为空时（要么 `last == null && _manualSnapshot.isEmpty`，要么 4K 自动关闭后 `last == const <String>[]`），`listEquals(live, _manualSnapshot)` 或 `listEquals(live, last)` **已经为 `true`**。因此 `live.isEmpty ||`（及 `stop()` 的 `live.isNotEmpty &&`）唯一生效的场景，恰恰是 **外部代码手动清空了原本非空的着色器链**（例如用户调用 `facade.disable()` 或 `player.clearAnime4kChain()`）：
1. 若 `autoTier` 已应用 Mode A（`_lastAppliedChain` 非空），用户随后调用 `facade.disable()` 将 `live` 置空；下一个视频加载触发 `videoParams` 时，`live.isEmpty` 使 `matchesBaseline == true`，未设置 `_overridden = true`，随后第 735 行 `listEquals([], _lastAppliedChain)` 为 `false`，第 740 行直接调用 `_facade.enable(...)` **强制重新打开了 Anime4K**。
2. 若用户在 `start()` 前已有手动链 `_manualSnapshot`（如 Mode B），运行中手动调用 `facade.disable()` 后再调用 `autoTier.stop()`，`live.isNotEmpty` 为 `false` 导致 `externallyModified == false`，第 629 行执行 `_applyChain(_manualSnapshot)` **将已关闭的 Mode B 写回**。

这直接违反了“manual override permanently disables auto”的契约。

**Fix:**
移除 `live.isEmpty ||` 与 `live.isNotEmpty &&` 特判，统一以当前预期基线（`last ?? _manualSnapshot`）做全等比对：
```dart
// _runSingleTick (lines 690-696)
final live = _readChain();
final expected = _lastAppliedChain ?? _manualSnapshot;
if (!listEquals(live, expected)) {
  _overridden = true;
  _running = false;
  _generation++;
  unawaited(_cancelSubscription());
  return;
}

// stop() (lines 615-622)
final live = _readChain();
final expected = _lastAppliedChain ?? _manualSnapshot;
final externallyModified = !listEquals(live, expected);
```

### CR-02: `_runSingleTick` 跨越 `await _facade.enable()` 后未重检代次与实时 `glsl-shaders`，会覆盖并发手动设置并在 `stop()` 后写入

**File:** `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:740-751`
**Severity:** BLOCKER
**Issue:**
`_runSingleTick` 在第 690 行读取 `live` 并通过覆盖检测后，第 740 行直接 `await _facade.enable(mode, variant: variant)`。`Anime4k.enable()` 内部会 `await _store.ensureAll(fileNames)`（执行资产解包、磁盘写入与 SHA-256 校验，耗时数十至数百毫秒），随后无条件执行 `_binding.applyChain(paths)`：
1. **覆盖并发手动设置**：在 `ensureAll` 异步挂起期间，若用户手动调用 `facade.enable(Anime4kMode.c)` 或 `player.setAnime4kChain(custom)`，随后 `ensureAll` 返回，`_facade.enable()` 会**直接用自动档位覆盖用户的手动链**，第 748 行再将 `_lastAppliedChain = status.chainPaths`，使此次用户覆盖彻底丢失且永不被检测到。
2. **`stop()` 竞态后仍写入 mpv**：若在 `ensureAll` 挂起期间调用 `autoTier.stop()`（`_running = false; _generation++;` 并等待 `_inFlightTick`），`_facade.enable()` 依然会向 mpv 写入一次 `glsl-shaders`（触发着色器加载/编译），再由 `stop()` 紧接着回滚清除，违背“停止后不再写入、无多余链闪烁”的要求。

**Fix:**
在 `_runSingleTick` 中先异步预热资产路径，恢复执行后在同步临界区内重新校验 `_running && !_overridden && _generation == gen` 以及实时 `glsl-shaders` 基线，确认无竞态后再原子写入并回读验证：
```dart
final fileNames = Anime4kChain.forMode(mode, variant);
final paths = await _facade._store.ensureAll(fileNames);

// await 后重新校验生命周期代次与外部覆盖，避免覆盖并发手动修改或在 stop() 后写入
if (!_running || _overridden || _generation != gen) return;
final postDecision = _gateResolver();
if (!postDecision.supported) {
  _advisoryStatus = Anime4kStatus(
    supported: false,
    message: postDecision.reason,
  );
  return;
}
final liveAfterAwait = _readChain();
final expectedAfterAwait = _lastAppliedChain ?? _manualSnapshot;
if (!listEquals(liveAfterAwait, expectedAfterAwait)) {
  _overridden = true;
  _running = false;
  _generation++;
  unawaited(_cancelSubscription());
  return;
}

_applyChain(paths);
final verified = _readChain();
if (!listEquals(verified, paths)) {
  throw Anime4kApplyException(
    'glsl-shaders read-back mismatch after applying ${mode.name}/${variant.name}',
    expectedPaths: paths,
    actualPaths: verified,
  );
}
_lastAppliedTier = selection;
_lastAppliedChain = List<String>.unmodifiable(verified);
_lastHandledParams = paramsKey;
```

## Warnings

### WR-01: `Anime4kShaderStore.ensureAll` 先将临时文件 `rename` 到目标缓存路径再校验 SHA-256，存在未校验文件发布窗口与并发回滚误删风险

**File:** `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart:213-253`
**Severity:** WARNING
**Issue:**
`ensureAll()` 在循环中将资产字节写入 `tempFile` 后，第 216 行**未经 SHA-256 校验就立即 `tempFile.rename(targetPath)`**，直到所有文件都重命名为正式文件名后，才在第 225–245 行做二次校验，失败时在 `catch` 中删除 `written` 列表：
1. 若某资产字节与 `MANIFEST.txt` 不符，损坏字节会先落盘并短暂发布到正式缓存路径 `targetPath`（若进程在校验前崩溃或被并发调用读取，即产生脏缓存）。
2. 若两个 `ensureAll()` 并发执行，调用 A 写入并记录了 `file1` 到 `written`，调用 B 读到已存在的 `file1` 校验通过并返回给 libmpv，此时调用 A 在 `file2` 失败进入 `catch`（第 249–251 行），会**删除调用 B 刚返回并正在加载的 `file1`**。

**Fix:**
先校验内存字节（或落盘 `.tmp` 文件的 SHA-256）全部通过后，再将暂存的 `.tmp` 文件统一 `rename` 到 `targetPath`；若任一资产校验失败，仅清理本次创建的 `.tmp` 文件，绝不污染或误删正式缓存路径：
```dart
final staged = <(File temp, String target)>[];
try {
  for (final name in assetNames) {
    if (!uniqueNames.add(name)) continue;
    final expected = manifest[name]!;
    final targetPath = '$baseDir/$name';
    final targetFile = File(targetPath);
    if (await targetFile.exists() &&
        sha256Hex(await targetFile.readAsBytes()) == expected) {
      continue;
    }
    final data = await _loadAsset(name);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final actualMem = sha256Hex(bytes);
    if (actualMem != expected) {
      throw Anime4kAssetException(
        'Bundled shader asset SHA-256 mismatch',
        fileName: name,
        expectedSha256: expected,
        actualSha256: actualMem,
      );
    }
    final tempFile = File('$targetPath.tmp.$pid.${_tempSeq++}');
    await tempFile.writeAsBytes(bytes, flush: true);
    staged.add((tempFile, targetPath));
    // 对暂存文件做落盘回读校验，确认落盘无损后再统一发布
    final actualDisk = sha256Hex(await tempFile.readAsBytes());
    if (actualDisk != expected) {
      throw Anime4kAssetException(
        'Staged shader file SHA-256 mismatch',
        fileName: name,
        expectedSha256: expected,
        actualSha256: actualDisk,
      );
    }
  }
  for (final (tempFile, targetPath) in staged) {
    await tempFile.rename(targetPath);
  }
  return <String>[for (final name in assetNames) '$baseDir/$name'];
} on Object {
  for (final (tempFile, _) in staged) {
    await _deleteQuietly(tempFile);
  }
  rethrow;
}
```

### WR-02: `Anime4kShaderStore.defaultCacheDir` 与 `resolveCacheDir` 未强制校验绝对路径或拦截 `~~/` 伪路径

**File:** `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart:79-94, 122-130`
**Severity:** WARNING
**Issue:**
`Anime4kShaderStore` 契约要求返回给 `libmpv`（`config=no`）的路径必须是**绝对正斜杠路径**，且禁用 `~~/`。但目前代码只做了反斜杠替换，未校验路径是否为绝对路径：
1. Linux/POSIX 上 `defaultCacheDir()`（第 88 行）直接采用 `_nonEmpty(env['XDG_CACHE_HOME'])`：按 XDG Base Directory 规范，相对路径的 `XDG_CACHE_HOME` 必须被忽略并回退到 `$HOME/.cache`；若环境中存在相对路径，将产出相对路径传给 libmpv。
2. 传入 `Anime4kShaderStore(cacheDir: 'relative/dir')` 或 `cacheDir: '~~/shaders'` 时，`resolveCacheDir()` 原样返回，`ensureAll()` 会在当前工作目录创建 `~~/shaders` 目录并将 `~~/` 传给 `glsl-shaders`，违背绝对路径与禁 `~~/` 规则。

**Fix:**
增加 `_isAbsolutePath(String normalized, String system)` 校验（POSIX 以 `/` 开头且非 `~~`；Windows 匹配 `^[A-Za-z]:/` 或 UNC `^//[^/]+/[^/]+`）：在 `defaultCacheDir()` 中丢弃非绝对的 `XDG_CACHE_HOME`/`LOCALAPPDATA`/`HOME`；在 `ensureAll()`（或 `resolveCacheDir()`）中拒绝含 `~~/` 或非绝对路径（抛出 `Anime4kAssetException`）。

### WR-03: `Anime4k.enable()` 与 `disable()` 缺少并发序列化，快速切换或 `enable` 后紧接 `disable` 会乱序覆写

**File:** `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:183-235`
**Severity:** WARNING
**Issue:**
`Anime4k.enable()` 在第 193 行 `await _store.ensureAll(fileNames)` 后才调用 `_binding.applyChain(paths)`，而 `Anime4k.disable()` 是同步执行 `_binding.clearChain()`。两者之间没有任何操作序号（epoch/generation）或互斥队列：
- 若用户点击 Mode A（首次冷缓存，`ensureAll` 耗时较长），紧接着点击 `Off`（`disable()` 立即清空并返回），随后 `enable(Mode.a)` 恢复执行，会**在 `disable()` 返回后把 Mode A 写回 `glsl-shaders`**。
- 同理，快速点击未缓存的 Mode A 再点击已缓存的 Mode B，Mode B 先完成，Mode A 后完成反而把 Mode B 覆盖掉。
- `example/lib/anime4k_panel.dart:452, 457` 每次点击均通过 `unawaited(...)` 直接触发，在 UI 层极易复现。

**Fix:**
在 `Anime4k` 实例中维护单调递增的 `_opSeq`（或在 `enable()`/`disable()` 入口递增并在 `await _store.ensureAll` 返回后校验）：若已有更新的 `enable()`/`disable()` 抢占，则放弃本次过期的 `_binding.applyChain(paths)` 写入并返回最新 `status()`（或使用内部异步串行链按顺序执行）。

### WR-04: `Anime4kAutoTier.stop()` 仅捕获 `StateError`，未处理 `MpvException` 且状态重置未置于 `finally`

**File:** `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:611-641`
**Severity:** WARNING
**Issue:**
`stop()` 回滚块（第 614–633 行）只捕获了 `on StateError`，未捕获 `MpvException`（`_readChain`/`_clearChain`/`_applyChain` 底层 `mpv.tryGetProperty` / `mpv.setProperty` 在属性拒绝或销毁竞态下均可抛出 `MpvException`），且 `_lastAppliedTier`/`_lastAppliedChain`/`_lastHandledParams`/`_manualSnapshot` 的清理语句（第 637–640 行）位于 `try` 之后而非 `finally` 中。当调用方以 `unawaited(_liveAutoTier?.stop())` 清理时（例如 `example/lib/anime4k_panel.dart:282, 324`），`MpvException` 会变为未捕获的异步异常，并使内部快照状态残留。

**Fix:**
将状态重置移入 `finally` 块，并在回滚块中同步捕获 `StateError` 与 `MpvException`（与 `_runSingleTick` 的容错策略保持一致）：
```dart
try {
  if (wasRunning && !_overridden) {
    final decision = _gateResolver();
    if (decision.supported) {
      try {
        // ... rollback logic ...
      } on StateError {
        // Player disposed before stop().
      } on MpvException {
        // libmpv rejected rollback write during teardown.
      }
    }
  }
} finally {
  _lastAppliedTier = null;
  _lastAppliedChain = null;
  _lastHandledParams = null;
  _manualSnapshot = const <String>[];
}
```

### WR-05: `Anime4kPanel` 多处交互与错误态缺陷（错误态伪造 `unsupported`、停止 Auto 引入双写闪烁、非 live 模式不刷新 UI）

**File:** `example/lib/anime4k_panel.dart:246-257, 287-319, 338-378`
**Severity:** WARNING
**Issue:**
1. **错误态伪造为 `unsupported` 且切换控制器不清空**（第 246–257、287–304 行）：当 `enable`/`disable`/`toggleAuto` 抛错设置 `_actionError` 后，`_effectiveModel` 强制构造 `supported: false`，导致状态栏显示 `unsupported: <异常>`（把资产/应用错误误报成“渲染器不支持”），并取消所有模式按钮的选中态；且 `_rebindLive()` 未重置 `_actionError = null`。
2. **手动切换先 `autoTier.stop()` 再 `enable()`/`disable()` 导致多余中间链写入**（第 338–342、359–363 行）：例如用户原本开启 Mode C → 打开 Auto（切到 Mode A）→ 点击 `Off`：`await autoTier.stop()` 会先将 `glsl-shaders` 回滚写入 Mode C，紧接着 `facade.disable()` 再清空为 `[]`，引发一次多余的着色器重编译/闪烁。
3. **非 live 构造路径下错误不触发 `setState`**（第 306–319、347、368、398 行）：默认构造函数支持传入 `facade` / `autoTier`（`_isLive == false`），但 `_handleSelectMode`/`_handleDisable`/`_handleToggleAuto` 结尾仅调用 `_refreshLive()`，而 `_refreshLive()` 首行 `if (!mounted || !_isLive) return;` 直接跳过，导致 `_actionError` 永不刷新到界面。
4. **1s 轮询与点击切换 `_selectedVariant` 竞态**（第 315–317、371–378 行）：用户点击 `HQ` 触发异步 `ensureAll` 期间，若 1s `_pollTimer` 触发，`_refreshLive()` 读到旧的 `fast` 链会把 `_selectedVariant` 改回 `fast`。

**Fix:**
- 将 `_actionError` 作为独立错误行展示，不篡改 `model.supported`，并在 `_rebindLive()` 中清零 `_actionError = null`。
- 当 `!_isLive` 且 `mounted` 时在 `_handle*` 结尾调用 `setState(() {})` 刷新 `_actionError`。
- 在点击模式/Variant/Off 期间维护 `_busy` 或操作序号，防止 `_pollTimer` 覆盖用户刚选择的 `_selectedVariant`；在修复 CR-01/CR-02 后，直接调用 `facade.enable()`/`disable()` 让手动操作自然覆盖（或提供不回滚的 `stop(rollback: false)`）以避免中间链闪烁。

### WR-06: CI `integration-test` job 新增 3 条 CPU 光栅化 A4K 矩阵步骤但缺少 `timeout-minutes`

**File:** `.github/workflows/native-verify.yml:231-251, 472-510`
**Severity:** WARNING
**Issue:**
Phase 26 在 `integration-test` job 中新增了 `lavapipe vulkan gpu-next`、`llvmpipe opengl gpu` 和 `software` 3 个 Linux 集成测试步骤，其中前两条各运行 `anime4k_matrix_test.dart`（单个测试内设 `Timeout(Duration(minutes: 25))`）。但 `integration-test` job（第 231–251 行）未配置 job 级 `timeout-minutes:`，3 个新增步骤也未设置步骤级 `timeout-minutes:`。一旦 CPU 光栅化 GLSL 编译或 `xvfb-run` 发生死锁，runner 将被占用至 GitHub Actions 默认的 6 小时上限。

**Fix:**
为 `integration-test` job 添加合理的 job 级 `timeout-minutes:`（例如 `timeout-minutes: 90`），并为每个 CPU A4K 矩阵步骤添加步骤级 `timeout-minutes: 30`：
```yaml
  integration-test:
    timeout-minutes: 90
    needs: [linux, macos, windows, hwdec-samples]
```

### WR-07: Already-defended-elsewhere — `Anime4k._evaluateGateValues` 冗余前置分支与 `Anime4kGate.resolve` 完全等价

**File:** `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:262-274`
**Category:** necessity
**Severity:** WARNING
**Issue:**
`_evaluateGateValues` 先判断：
```dart
if (backend == MpvVideoBackend.software ||
    backendApiName(reason, backend.name) == 'software') {
  return Anime4kGate.resolve(reason, MpvVideoBackend.software.name);
}
return Anime4kGate.resolve(reason, backend.name);
```
结合仓库中 `backend_api.dart:18-21` 与 `packages/mpv_kit/lib/src/player/anime4k.dart:234-266` 可证明该 `if` 分支对任意 `(reason, backend)` 输入均与直接调用 `Anime4kGate.resolve(reason, backend.name)` 返回完全相同的结果：
- 当 `backend == MpvVideoBackend.software` 时，`backend.name` 本身就是 `'software'`；
- 当 `backend == MpvVideoBackend.vulkan` 且 `backendApiName(reason, 'vulkan') == 'software'` 时，仅在 `reason.split(' ').first == 'software'` 时成立，而 `Anime4kGate.resolve` 第 250–256 行已检查 `trimmed.split(' ').first == 'software'` 并返回同一个 `const Anime4kGateDecision(supported: false, reason: 'software renderer does not support GLSL shaders')`。

**Fix:**
简化为直接委托 `Anime4kGate.resolve(reason, backend.name)`（若保留调用 `backendApiName` 仅作文档/门控核对，建议以注释说明或移除冗余分支）。

## Info

### IN-01: 自定义非预设 GLSL 着色器链激活时，HUD 与 Anime4kPanel 均误显示为 `off`

**File:** `example/lib/hud.dart:121-123`（及 `example/lib/anime4k_panel.dart:62-63, 456`）
**Severity:** INFO
**Issue:**
当用户加载了非官方 12 链之外的自定义 GLSL 着色器时，`Anime4k.status()` 返回 `supported: true, activeMode: null, chainPaths: [...]`（`isActive == true`）。但 `HudSnapshot.capture`（`hud.dart:122`）与 `Anime4kPanelModel.statusLine`（`anime4k_panel.dart:63`）仅判断 `mode == null` 就返回 `'off'`，面板还将 `Off` 芯片标为选中。

**Fix:**
当 `s.supported && s.isActive && s.activeMode == null` 时，HUD 输出 `'custom(${s.chainPaths.length})'`，`Anime4kPanelModel` 携带 `chainCount`/`isActive` 字段并显示 `'custom (${chainCount})'`，同时 `Off` 按钮仅在 `!model.isActive` 时选中。

### IN-02: `Anime4kAutoPolicy.select` 使用短边比值而非等比缩放系数，导致宽幅/竖屏黑边视频误判为 `>= 2x`

**File:** `packages/mpv_kit_video/lib/src/anime4k/anime4k.dart:415-419`
**Severity:** INFO
**Issue:**
二级模式准入判断采用 `min(targetWidth, targetHeight) >= min(width, height) * 2`。对于竖屏视频（例如 `400x1080`）在 `1920x1080` 窗口中播放，实际等比适应缩放因子为 `min(1920/400, 1080/1080) = 1.0x`（无放大），但短边比值为 `1080 / 400 = 2.7 >= 2.0`，会错误启用开销更高的 `Anime4kMode.aa`。

**Fix:**
改用等比缩放系数判断：`targetWidth >= width * 2 && targetHeight >= height * 2`（即 `min(targetWidth / width, targetHeight / height) >= 2.0`）。

### IN-03: `Anime4kShaderStore._validateAssetName` 未拦截 `.`、Windows 冒号（`:`）与 NUL 字符

**File:** `packages/mpv_kit_video/lib/src/anime4k/shader_store.dart:280-290`
**Severity:** INFO
**Issue:**
`_validateAssetName` 仅检查空串、`/`、`\` 与 `..`，未拦截 `name == '.'`、Windows 驱动器/ADS 分隔符 `:` 以及 `\x00`。虽然资产清单受包内信任，但作为公共 `parseManifest` / `ensureAll` 的输入边界，收紧文件名白名单更稳妥。

**Fix:**
使用严格单段文件名正则，例如 `RegExp(r'^[A-Za-z0-9._-]+$')` 并额外排除 `name == '.' || name == '..'`。

### IN-04: `anime4k_smoke_test.dart` 残留冗余的 `implementation_imports`

**File:** `example/integration_test/anime4k_smoke_test.dart:12, 22`
**Severity:** INFO
**Issue:**
`Anime4kShaderStore` 已从 `package:mpv_kit_video/mpv_kit_video.dart` 公共 barrel 导出，第 22 行的 `import 'package:mpv_kit_video/src/anime4k/shader_store.dart';` 与第 12 行的 `ignore_for_file: implementation_imports` 为早期遗留冗余导入。

**Fix:**
移除第 22 行内部导入及 `implementation_imports` 忽略指令。

### IN-05: `anime4k_hwdec_test.dart` 热切换计时未确认 `disable()` 后 `vo-passes` 归零，且 `cacheFiles` 未断言非空

**File:** `example/integration_test/anime4k_hwdec_test.dart:360-384, 479-567`
**Severity:** INFO
**Issue:**
热切换测量在 `facade.disable()` 后仅固定等待 3 帧（90ms），未确认 `_countAnime4kVoPasses(player) == 0` 即开始 `hotWatch` 计时与 `enable()`；若 VO 尚未渲染无着色器帧，`_waitForShadersActiveAndFlowing` 首轮可能读到旧 passes 导致 `hotHitchMs` 偏低。此外，第 479 行统计了 `cacheFiles` 并打印到 JSON，但未像 `anime4k_matrix_test.dart` 那样断言 `cacheFiles > 0`。

**Fix:**
在 `hotWatch` 启动前轮询等待 `_countAnime4kVoPasses(player) == 0`，并补充 `expect(cacheFiles, greaterThan(0))`。

### IN-06: `packages/mpv_kit_video/CHANGELOG.md` 写入了本机用户绝对路径

**File:** `packages/mpv_kit_video/CHANGELOG.md:34`
**Severity:** INFO
**Issue:**
CHANGELOG 中记录了本机用户名路径 `C:\Users\REDACTED\AppData\Local/mpv_kit/shader-cache`。

**Fix:**
替换为脱敏占位符 `%LOCALAPPDATA%/mpv_kit/shader-cache`。

---

_Reviewed: 2026-12-02T05:53:26Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: deep_
