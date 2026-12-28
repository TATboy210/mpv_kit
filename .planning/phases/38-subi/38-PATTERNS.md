# Phase 38: SUBI 社区字幕问题验证与根治 - Pattern Map

**Mapped:** 2026-12-28
**Files analyzed:** 14（新建 11 / 修改 3；其中 2 个只在 Q7 选方案 A' 时存在）
**Analogs found:** 11 / 14（exact 3、role-match 7、partial 1、no analog 3）

> 路径未注明时相对仓库根 `D:/mpv_kit`。
> **证据标注（本里程碑三档）**：**VERIFIED** = 本次亲手读到 `path:line` 或亲手跑出只读命令输出；**CLAIMED** = 转述 `38-RESEARCH.md` / `SKILL.md` / 编排者陈述而本次未复核；**UNVERIFIED** = 没有人确认过，执行期必须实测。
> 本文全部代码片段均为本次用 Read 读到的**原文**（标 `path:line`）；凡属"组合"或"草案"的片段都单独标明，不是原文。
> 硬边界回顾：本文件是本次唯一写入的文件；仓库内其它文件一律只读；未运行测试、未运行第三方脚本、未碰 `D:\PotPlayer\`。
> 所有先例路径均通过 `git ls-files` / `git grep`（只搜已跟踪文件）确认是 **git 跟踪的源码**，没有任何 `.gsd/capabilities/` 镜像路径。

---

## 0. 先读：本次核实出的、与研究所写不同或研究未写的事实

规划者写 PLAN 之前先看这一节——每条都会影响任务写法。

| # | 事实 | 标注 | 对规划的影响 |
|---|---|---|---|
| F1 | **`packages/mpv_kit/test/fixtures/` 目录已存在**，里面有 5 个已跟踪的 Dart 文件：`c5_probe_cell.dart`、`dispose_with_children.dart`、`f2_cell.dart`、`open_probe.dart`、`x9_cell.dart`。它们**全部是子进程脚本**（`dart run test/fixtures/<x>.dart …`，各带自己的 `main()`），由宿主测试用 `Process.start` 拉起。**没有任何"被测试文件 import 的共享助手"先例。** | VERIFIED · `git ls-files packages/ \| grep -i fixture`；`f2_repro_test.dart:96-99`、`dispose_probe_test.dart:128-132`、`x9_orphan_core_test.dart:64-68`、`library_test.dart:30-34`；`f2_cell.dart:204`、`open_probe.dart:9,19` | 新的 `fixtures/subtitle_probe.dart` 是**第一种**"被 import 的助手"用法；目录名沿用没问题，但 import 写法是新约定（见 F2） |
| F2 | **`packages/mpv_kit/test/` 与 `packages/mpv_kit_video/test/` 里零相对 import**（只有 `dart:` 与 `package:`）。`.claude/CLAUDE.md:127` 的惯例只覆盖"导入 lib"。 | VERIFIED · `git grep` 对 `^import '` / `^import "` 过滤掉 `package:` / `dart:` 后无输出 | `subtitle_probe.dart` 的导入方式无先例 → 最小约定建议见 §4.1；文件名**不得**以 `_test.dart` 结尾（否则会被当测试收集） |
| F3 | **`packages/mpv_kit/pubspec.yaml` 没有 `crypto` 依赖**（`dependencies: ffi, meta`；`dev_dependencies: lints, test`）。研究 T3 / Wave 0 要求"测试断言 sha256"，但 `dart:io` 无 sha256，`package:crypto` 只在 `mpv_kit_libs` 里。 | VERIFIED · `packages/mpv_kit/pubspec.yaml:15-21`；`git grep "package:crypto"` 只命中 `packages/mpv_kit_libs/lib/src/bundle.dart:7` | "测试里断言 sha256" 与研究的"零新增 pub 依赖"**互斥**。规划者须二选一：(a) 零依赖——测试断言**字节数 1,683 + PGS 结构魔数**（`dart:typed_data`），sha256 写进 README 并由 PLAN 的 verify 命令 `sha256sum` 留证；(b) 新增 `dev_dependencies: crypto` = 新增 pub 依赖 = 需用户裁定。**建议 (a)。** |
| F4 | `.claude/CLAUDE.md:141` 写"手写代码没有 `// ignore:`"，但实际有两处：`packages/mpv_kit/lib/src/core/mpv.dart:1111`（`// ignore: close_sinks`，手写）与 `packages/mpv_kit_video/test/controller_channel_test.dart:9`（`// ignore_for_file: avoid_print`）。 | VERIFIED · `git grep -n -E "ignore_for_file\|// ignore:" -- packages/` | **新探针文件仍然零 ignore**（不要照抄这两处）。`packages/mpv_kit/test/` 里直接 `print` 不需要 ignore：`thumbnail_test.dart:92`、`mpv_test.dart:599` 都是裸 `print` 且文件无 ignore（VERIFIED）；`avoid_print` 不在 `package:lints/recommended.yaml` 的规则表里（CLAIMED · lint 包常识）。 |
| F5 | CI 六条 Dart 腿跑的是 **verify 构建**，其 FFmpeg 不是 pin bundle 的 8.1.3：`linux` 腿 apt 装 `libavcodec-dev` 等发行版 `-dev` 库。 | VERIFIED（apt 列表）· `.github/workflows/native-verify.yml:61-68`；发行版具体版本 UNVERIFIED | #18532 / #18856 守卫（P7）在 CI 腿与本机 pin bundle 上的含义不同：结论表必须分开记录"本机 pin bundle / CI 腿名"（研究 `## Validation Architecture` 已这样要求） |
| F6 | `.planning/ROADMAP.md:841` 原文：「修复只存在于**未合并**上游 PR（#19054 修 #19022 / #19050、#19057 修 #19053、#18911 修 #18676）」。 | 路线图文本 VERIFIED · `ROADMAP.md:841`；GitHub 侧事实 **CLAIMED**（编排者 2026-12-28 取证：PR #19054 在 GitHub 上**只关联 #19050**，不关联 #19022；子 agent 不能跑 `gh`，本次未复核） | PATTERNS / PLAN / 结论表若提到 PR #19054，**写"只关联 #19050"**；路线图该行由编排者在 Phase 37 结案后更正，执行器不要顺手改 |
| F7 | `MpvTrack` 有 `raw` 字段（"完整原始字段（mpv 提供的所有键）"），但没有 `externalFilename` / `mainSelection` 具名字段。 | VERIFIED · `packages/mpv_kit/lib/src/player/models.dart:63-101` | P2 断言 `external-filename` / `main-selection` 用 `player.tracks` 里各轨的 `.raw['external-filename']`，不必自己 cast `getProperty('track-list')` |
| F8 | 研究给的几处行号有一两行漂移：`tryGetProperty` 实际 `mpv.dart:771-784`（研究写 771-785）；`getPropertyString` 实际 `:787-801`（研究写 787-800）；`core-idle` 观察实际 `mpv_test.dart:575-578`（研究写 574-576）。语义全部相符。 | VERIFIED | 以本文行号为准 |
| F9 | 仓库里没有"纯 `dart format`"提交先例：最近 600 个提交里 `style` 类型只有 2 个（`ec857e8`、`e359904`），都不是纯格式化。最近 400 个提交的类型分布：docs 259、fix 48、feat 32、test 30、chore 18、ci 7、refactor 2、style 2、build 1。 | VERIFIED · `git log`（只读） | 提交信息格式沿用 `type(scope): subject`；SUBI-01 用 `style(...)` 类型并注明"纯格式化"（裁定 ⑤ / SUBI-01 原文要求） |
| F10 | `.gitattributes` 只有一行 `* -text`：git 对任何文件都不做换行转换。 | VERIFIED · `.gitattributes:1` | 入库的 `sub.sup` 没有 CRLF 风险，不需要额外 attribute；仓库里已有的入库二进制只有 `example/macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png` |
| F11 | `native/mpv/.mimosa/` 确实存在且未跟踪（含 `hook-state/`、`hook-status/`），已跟踪文件里 mimosa 计数 = 0。 | VERIFIED · `git status --porcelain -- native/mpv` → `?? native/mpv/.mimosa/`；`git ls-files \| grep -c -i mimosa` → `0` | SUBI-08 的前提成立；`--exclude=.mimosa` 不会掩盖任何已跟踪文件 |
| F12 | CI 对 `packages/mpv_kit` 跑 `dart analyze --fatal-infos` 与带覆盖率的 `dart test`，覆盖率门 ≥ 80%（`lcov.info` 行覆盖）。 | VERIFIED · `.github/workflows/native-verify.yml:127-129` | 新探针不得加 `dart_test.yaml` 里会 `skip` 的 tag（如 `lifecycle`），否则 CI 上"因环境没跑"却显示绿；覆盖率只统计 `lib/`（CLAIMED · coverage 包常识），探针只可能让它上升 |
| F13 | 仓库对"只记录、不判定"的探针有固定姿态：**"THIS FILE IS A REPRODUCTION INSTRUMENT, NOT A SAFETY ASSERTION … Outcome is recorded, never asserted to a single value"**。 | VERIFIED · `packages/mpv_kit/test/x9_orphan_core_test.dart:5-11`；同义 `dispose_probe_test.dart:51-57`、`f2_repro_test.dart:88-93` | #19053 的 C 探针在 sanitizers job 里若"命中"（UBSan 中止）会让 job 变红——这与 SUBI-03"只用于文档、不阻塞"冲突。规划者要明确：CI 步骤把探针退出码当**数据**记录（house 先例），还是当门禁。见 §3.11 |

---

## 1. 研究点名的先例与反例——逐条核实

| 研究引用 | 用途 | 核实结果 | 实际行号 |
|---|---|---|---|
| `packages/mpv_kit/test/thumbnail_test.dart:376-380` | 订阅先行的 `PlaybackRestartEvent` | 相符 | `:376-381`（376 注释、377-379 订阅、380 动作、381 await） |
| `thumbnail_test.dart:131-139` | 同上（`_loadAt` 助手） | 相符 | `:129-144`（doc 129-131，函数 132-144） |
| `mpv_test.dart:574-576` | `observeProperty('core-idle').firstWhere((v) => v == false)` | 相符，行号漂移 | `:572-581`（订阅在 575-578） |
| `playlist_test.dart:66-72` | `IdleEvent` 等待 | 相符 | `:66-73`（`_newIdlePlayer`） |
| `player_test.dart:15-17` | `_until` | 相符 | `:15-17` |
| `player_test.dart:25-49` | `_writeSilentWav` | 相符（但返回 `File`、路径由调用方拼）；更合用的同构版本在 `playlist_test.dart:28-55`（返回路径 `String`、接目录与文件名） | 两处都列出 |
| `player_test.dart:65` | `vo: null` | 相符 | `:65` |
| `controller_channel_test.dart:33-40` | 缺库即失败头 | 相符；注意它**只认 `MPV_KIT_REQUIRE_LIBMPV`**，本地未设时仍 `skip`（`:40`） | `:22-40` |
| `player_test.dart:51-58`、`:625`、`:695` | skip 写法 = 反例 | 相符（反例确认：不认 `MPV_KIT_REQUIRE_LIBMPV`；`:55` 用 `on Object` 宽捕获） | 同 |
| `mpv.dart:749-768` / `:771-785` / `:787-800` | `getProperty` 抛 / `tryGetProperty` / `getPropertyString` | 相符，后两处尾行漂移 | `:749-768` / `:771-784` / `:787-801` |
| `mpv.dart:707` / `:723` / `:804` | `setProperty` / `setPropertyString` / `setPropertyAsync` | 相符 | `:707-720` / `:723-735` / `:804-824` |
| `player.dart:893` | `seek(exact: true)` | 相符 | `:893-897` |
| `player.dart:1967` / `:1980` | `_trackId` / `_maps` | 相符 | `:1967` / `:1980-1981` |
| `playlist_test.dart:513` | `keep-open: no` | 相符 | `:510-514` |
| `thumbnail_test.dart:35`、`:419` | `keep-open: always` | 相符 | `:35`（选项集）/ `:419`（回读期望表） |
| `tools/check_patches.sh:14`、`:73-75` | 注释与 `diff -r` | 相符 | `:14-16` / `:73-75` |
| `.claude/CLAUDE.md:138-141`、`:172-174`、`:187-189` | 分析器 / 异步 / 注释语言 | 相符（但 `:141` 与仓库实况不符，见 F4） | 同 |
| 研究称"仓库现有可复用媒体：零" | Q3 | 相符（`native/mpv/` 之外无 `.mkv/.mp4/.ass/.srt/.vtt/.sup/.wav` 入库） | VERIFIED · `git ls-files` |
| 研究未提 `test/fixtures/` 已存在 | — | **研究漏写**，见 F1 | — |

---

## 2. File Classification

| # | 新建 / 修改文件 | 动作 | 角色 | 数据流 | 最近先例 | 匹配度 |
|---|---|---|---|---|---|---|
| 1 | `packages/mpv_kit/test/fixtures/subtitle_probe.dart` | 新建 | test-support（共享助手库） | request-response（FFI→libmpv）+ file-I/O（临时 WAV / ASS）+ event-driven（等 `playback-restart`） | 无同种文件；逐段先例 `playlist_test.dart:15-55`、`thumbnail_test.dart:376-381, 86-93`、`library_test.dart:84-97` | partial（文件种类无先例；各段 exact） |
| 2 | `packages/mpv_kit/test/sub_redecode_probe_test.dart` | 新建 | test（复现探针） | request-response + event-driven + file-I/O | `player_test.dart`（骨架）+ `thumbnail_test.dart:671-679`（seek→restart→读值） | role-match |
| 3 | `packages/mpv_kit/test/sub_reload_probe_test.dart` | 新建 | test（复现探针） | request-response + event-driven | `playlist_test.dart`（`_until` / `_pollUntil` / `_basenames`）+ `player_test.dart:191-196` | role-match |
| 4 | `packages/mpv_kit/test/pgs_seek_probe_test.dart` | 新建 | test（复现探针） | request-response + file-I/O（读入库二进制 fixture） | `thumbnail_test.dart:671-679` + `format_matrix_test.dart:19-33`（样本文件驱动） | role-match |
| 5 | `packages/mpv_kit/test/sub_webvtt_probe_test.dart` | 新建 | test（复现探针 / 记录） | request-response + event-driven + file-I/O | 同 #2 | role-match |
| 6 | `packages/mpv_kit/test/sub_regression_guard_test.dart` | 新建 | test（回归守卫） | request-response | `player_test.dart:627-695`（community defaults 组）+ `hwdec_defaults_test.dart:1-31`（pin 形态） | role-match |
| 7 | P0 前提钉死测试——**研究未给文件名**（建议 `packages/mpv_kit/test/sub_probe_precondition_test.dart`，由规划者定） | 新建 | test（前提钉死） | request-response + event-driven | `thumbnail_test.dart:408-423`（选项回读）+ `player_test.dart:99-102`（EOF）+ `anime4k_api_test.dart:30-43` | role-match |
| 8 | `packages/mpv_kit/test/fixtures/pgs/sub.sup` | 新建（二进制） | fixture（二进制样本） | file-I/O | **无先例**（仓库无任何测试二进制 fixture） | none |
| 9 | `packages/mpv_kit/test/fixtures/pgs/README.md` | 新建 | fixture 文档 | — | `example/integration_test/route_samples/README.md` | exact（同为样本目录说明） |
| 10 | `tools/check_patches.sh` | 修改 | 门禁脚本（config） | batch | 自身 `:14-16`、`:73-75` | exact |
| 11 | `tools/sub_lines_probe.c`（仅方案 A'） | 新建 | 探针（C，libmpv 客户端 API） | request-response + event-driven | `tools/d3d11_probe/d3d11_caps_probe.cpp:1-46`（`tools/` 下独立探针的文件头）+ `native/tests/stream_bridge_test.c`（C 写法，**只读参考**） | role-match |
| 12 | `.github/workflows/native-verify.yml`（仅方案 A'，sanitizers job） | 修改 | CI 工作流 | — | 同 job `:715-736` | exact（同 job 内加一步） |
| 13 | `packages/mpv_kit/lib/src/core/mpv.dart` | 修改（纯格式化，`dart format` 落盘） | lib core | — | 无代码先例 | none（流程见研究 CE-1） |
| 14 | `packages/mpv_kit_video/lib/src/video_controller.dart` | 修改（纯格式化） | lib component | — | 无代码先例 | none（同上） |

**不改的文件（明确列出，免得规划者顺手改）**：`packages/mpv_kit/dart_test.yaml`（新探针不加 tag）、`packages/mpv_kit/analysis_options.yaml`、`packages/mpv_kit/pubspec.yaml`（见 F3）、`native/tests/*`（保护面）、`native/mpv/*`（vendored，只读）。

---

## 3. Pattern Assignments

### 3.1 `packages/mpv_kit/test/fixtures/subtitle_probe.dart`（test-support；request-response + file-I/O + event-driven）

**Analog:** 无同种文件（F1）。按段落照抄以下先例。

**(a) 文件头与 import** — 先例 `packages/mpv_kit/test/player_test.dart:1-11`：

```dart
// High-level Player tests (headless, vo=null).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:mpv_kit/src/player/hwdec_defaults.dart';
import 'package:test/test.dart';
```

- **照抄**：第一行 `//` 一句话说明；`@TestOn('vm')`；`library;`；import 顺序 `dart:` → `package:`。
- **不照抄**：`hwdec_defaults.dart` 那一行（与本文件无关）。助手文件若不调用 `test()`/`expect()`，**不要** import `package:test/test.dart`（否则 `unused_import` 让 `--fatal-infos` 变红）；`expect` 留给调用方。
- **新约定（无先例）**：调用方用相对导入 `import 'fixtures/subtitle_probe.dart';`（见 §4.1）。

**(b) 写 WAV** — 先例 `packages/mpv_kit/test/playlist_test.dart:28-55`（与 `player_test.dart:19-49` 同构，但返回路径、接目录与文件名，正合助手签名）：

```dart
/// Writes [seconds] of silent 8 kHz mono 16-bit PCM as a WAV file.
String _writeSilentWav(Directory dir, String name, {double seconds = 8}) {
  const rate = 8000, bytesPerSample = 2;
  final dataBytes = (seconds * rate * bytesPerSample).round();
  final b = ByteData(44 + dataBytes);
  void tag(int offset, String s) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  b.setUint32(4, 36 + dataBytes, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, rate, Endian.little);
  b.setUint32(28, rate * bytesPerSample, Endian.little);
  b.setUint16(32, bytesPerSample, Endian.little);
  b.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  b.setUint32(40, dataBytes, Endian.little);
  final path = '${dir.path}${Platform.pathSeparator}$name';
  File(path).writeAsBytesSync(b.buffer.asUint8List());
  return path;
}
```

- **照抄**：整段（去掉 `_` 改为公开名，如 `writeSilentWav`）；`player_test.dart:19-24` 的 doc 注释解释了"为什么 lavfi 不能用来 seek"（`seekable-ranges` 为空、低层 seek 落在任意帧）——这段理由注释一并带过去。
- 第三份同构副本在 `f2_repro_test.dart:39-66`：仓库里这段已被复制三次，**不要**再在第五个文件里复制第四份——这正是建 `subtitle_probe.dart` 的理由。
- 写 `.ass` / `.srt` / `.vtt` 文本：先例 `anime4k_api_test.dart:32-34`（`File(...)..writeAsStringSync(...)`）。

**(c) 事件等待** — 先例 `packages/mpv_kit/test/thumbnail_test.dart:376-381`：

```dart
      // Subscribe first: playback-restart may arrive before loadfile returns.
      final restarted = core.events
          .firstWhere((e) => e is PlaybackRestartEvent)
          .timeout(_timeout);
      await core.commandAsync(['loadfile', _lavfiS1, 'replace']).result;
      await restarted;
```

- **照抄**：订阅在动作**之前**；`.timeout(_timeout)` 必带（`.claude/CLAUDE.md:174`）。超时常量先例 `thumbnail_test.dart:64`：`const _timeout = Duration(seconds: 30);`。
- Player 侧事件流写法先例 `playlist_test.dart:69-71`：

```dart
  await player.mpv.events
      .firstWhere((e) => e is IdleEvent)
      .timeout(const Duration(seconds: 10));
```

- **不照抄**：任何 `Future.delayed` 后直接断言（`player_test.dart:516`、`:618` 的延时是那两个用例的有意设计，不是等待手段）；sleep 属被禁止的掩盖（`ROADMAP.md:756`，CLAIMED · `SKILL.md:90`）。

**(d) 缺库探测助手** — 先例 `packages/mpv_kit_video/test/controller_channel_test.dart:22-29`：

```dart
bool _libmpvAvailable() {
  try {
    MpvLibrary.open();
    return true;
  } on MpvLibraryNotFound {
    return false;
  }
}
```

- **照抄**：函数形态 + **窄捕获 `on MpvLibraryNotFound`**。
- **不照抄**：`player_test.dart:51-58` 的 `on Object` 宽捕获（`.claude/CLAUDE.md:168` 无裸 catch 的精神；`anime4k_api_test.dart:12-19`、`event_pump_test.dart:13-20` 同样是宽捕获的反例）。

**(e) 证据行打印**（可选，建议放进助手）— 先例 `packages/mpv_kit/test/thumbnail_test.dart:82-93`：

```dart
/// Prints one probe evidence row (house format, LEASE-PROBE shape; key
/// order is the contract and the compact token in this source is what the
/// CI gates grep). One schema per proposition: `thmb-<prop>-1`.
/// THMB-PROBE {"schema":"thmb-spike-1","prop":"S1","verdict":"main-branch","w":160,"h":90,"format":"rgba","os":"windows"}
void probe(String schema, Map<String, Object?> row) {
  final full = <String, Object?>{
    'schema': schema,
    ...row,
    'os': Platform.operatingSystem,
  };
  print('THMB-PROBE ${jsonEncode(full)}');
}
```

- **照抄**：结构（schema + 行 + `os`，键序即契约，`print` 一行 JSON）。Phase 38 用自己的 token（如 `SUBI-PROBE`）与 schema（如 `subi-<issue>-1`）——**名字由规划者定，本文不替它定**。
- 用途：研究要求"结论表：命中 / 不复现 + 证据 + 运行环境"；每个探针把观测值打成一行，结论表直接引用日志。**断言与证据行分开**：证据行记录，`expect` 只钉前提（见 §4.7）。

**(f) `trackRows`** — 先例 `packages/mpv_kit/lib/src/player/player.dart:1980-1981`（strict-raw-types 安全的写法）：

```dart
  static Iterable<Map<String, Object?>> _maps(Object? v) =>
      v is List<Object?> ? v.whereType<Map<String, Object?>>() : const [];
```

- **照抄**：类型判断 `v is List<Object?>` 与 `whereType<Map<String, Object?>>()`（strict 模式下 `(x as List).cast<Map<…>>()` 这类写法会触发 `strict-raw-types`）。
- **优先替代**（F7）：直接用 `player.tracks`（`MpvState<List<MpvTrack>>`，`player.dart:222-226`）+ `.raw`。

**质量门**：`cd packages/mpv_kit && dart analyze --fatal-infos` 必须零告警（含助手文件；`test/fixtures/*.dart` 不在 `analysis_options.yaml:10-11` 的排除表里）。

---

### 3.2 `packages/mpv_kit/test/sub_redecode_probe_test.dart`（test；request-response + event-driven + file-I/O）

**Analog:** `packages/mpv_kit/test/player_test.dart`（骨架）+ `packages/mpv_kit/test/thumbnail_test.dart:671-679`（核心动作）。

**核心动作：固定时间点 exact seek → 等 restart → 读属性** — `thumbnail_test.dart:671-679`（暂停态核心 `_createCore()` 带 `'pause': 'yes'`，`thumbnail_test.dart:34`）：

```dart
      final positions = <String>[];
      for (final t in [0.2, 0.4, 0.2]) {
        final restarted = core.events
            .firstWhere((e) => e is PlaybackRestartEvent)
            .timeout(_timeout);
        await core.commandAsync(['seek', '$t', 'absolute+exact']).result;
        await restarted;
        positions.add('${core.getProperty('time-pos')}');
      }
```

这是仓库里与 P1（seek 3 s 后读 `sub-text` 行数）**最贴近的一段**：暂停核心 + `absolute+exact` + 订阅先行 + 读拉取属性。

**Player 形态的组合片段**（不是原文；由两段已核实先例组合：`playlist_test.dart:69-71` 的 `player.mpv.events` + `player.dart:893-897` 的 `seek`）：

```dart
final restarted = player.mpv.events
    .firstWhere((e) => e is PlaybackRestartEvent)
    .timeout(_timeout);
await player.seek(const Duration(seconds: 3), exact: true);
await restarted;
final text = player.mpv.getPropertyString('sub-text') ?? '';
```

`seek` 的底层 `packages/mpv_kit/lib/src/player/player.dart:893-897`：

```dart
  Future<void> seek(Duration to, {bool exact = false}) => mpv.commandAsync([
    'seek',
    _seconds(to),
    exact ? 'absolute+exact' : 'absolute+keyframes',
  ]).result;
```

**WAV 上的暂停态精确 seek 先例** — `player_test.dart:110-123`：

```dart
  test('seek moves position', () async {
    final wav = _writeSilentWav('${tmp.path}${Platform.pathSeparator}seek.wav');
    await player.open(wav.path, play: false);
    await _until(player.duration, (d) => d > Duration.zero);
    // Exact seeks in PCM are sample-accurate; every target, in any order.
    for (final ms in const [1000, 300, 2500]) {
      await player.seek(Duration(milliseconds: ms), exact: true);
      final pos = await _until(
        player.position,
        (p) => (p.inMilliseconds - ms).abs() < 50,
      );
      expect(pos.inMilliseconds, closeTo(ms, 50));
    }
  });
```

- **照抄**：`open(wav, play: false)` → 等 `duration > 0` → `seek(exact: true)` 的顺序；`_until` 助手（`player_test.dart:15-17`）。
- **注意**：`Player.open` 的契约是"mpv **接受** `loadfile` 即返回，不代表开始播放、不代表属性已稳定"（`player.dart:798-800`，VERIFIED）——所以 `open` 之后必须再等一个收敛信号。

**套件骨架** — `player_test.dart:60-66`：

```dart
void main() {
  late Player player;
  late Directory tmp;
  setUpAll(() => tmp = Directory.systemTemp.createTempSync('mpv_kit_test'));
  tearDownAll(() => tmp.deleteSync(recursive: true));
  setUp(() => player = Player(options: const {'vo': 'null', 'ao': 'null'}));
  tearDown(() => player.dispose());
```

- **照抄**：`setUpAll` 建临时目录、`tearDownAll` 删、`setUp` 建 `Player(options: const {'vo': 'null', 'ao': 'null'})`、`tearDown` dispose。临时目录名前缀带本套件名（先例 `anime4k_api_test.dart:31`：`'mpv_kit_anime4k_test'`）。
- **每个用例自己的 Player**：`player_test.dart:483-486`（`addTearDown(p.dispose);`）。
- **不照抄**：`player_test.dart:625` / `:695` 的 `skip: _libmpvMissing ? 'libmpv not available' : null`（反例，见 §4.2）。

**属性读法**：`sub-text` 用 `getPropertyString(...) ?? ''`（先例 `player_test.dart:634-635`：`(raw.getPropertyString('hwdec-codecs') ?? '').split(',')`）；行数 = `split('\n')` 长度（多事件以 `\n` 连接——CLAIMED · 研究 Q4 / `sd_ass.c:920`）。

**写 HARD 选项**：`player.mpv.setProperty('sub-ass-override', 'force')`（`mpv.dart:707`；先例 `player_test.dart:567`：`p.mpv.setProperty('vd-lavc-threads', 2);`）。

---

### 3.3 `packages/mpv_kit/test/sub_reload_probe_test.dart`（test；request-response + event-driven）

**Analog:** `packages/mpv_kit/test/playlist_test.dart`。

**有界轮询助手（异步命令后等属性）** — `playlist_test.dart:19-26`：

```dart
Future<void> _pollUntil(bool Function() ok, String description) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (DateTime.now().isBefore(deadline)) {
    if (ok()) return;
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
  fail('Timed out waiting for: $description');
}
```

另一份 `stream_bridge_test.dart:112-119`（10 ms 步长）。这是"**有界轮询一个拉取读数**"的仓库先例：有截止时间、超时即 `fail`、带描述——与"sleep 后断言"不同。

**事件驱动的首选**：`Player` 已观察 `track-list`（`player.dart:222-226`），所以等新 tid 出现优先用 `_until`（`playlist_test.dart:15-17`，与 `player_test.dart:15-17` 同文）；轨道状态等待先例 `player_test.dart:191-196`：

```dart
  test('selected track ids follow vid/aid/sid', () async {
    await player.open(_lavfi);
    await _until(player.videoTrack, (id) => id == 1);
    player.selectTrack(MpvTrackType.video, null);
    await _until(player.videoTrack, (id) => id == null);
  });
```

- 研究的 Pitfall 4（`sub-reload` / `sub-add` 是 `spawn_thread` 命令，命令返回后 `track-list` 变更事件才到——CLAIMED · `command.c:7754-7773`）决定了这里必须等：先 `_until(player.tracks, …)`；事件驱动不可用时才退到 `_pollUntil`。

**路径拼写** — `playlist_test.dart:91-95`：

```dart
/// Basenames of the live playlist projection, so assertions survive mpv's
/// absolute/relative path spelling.
List<String> _basenames(List<MpvPlaylistEntry> list) => list
    .map((e) => e.filename.split(Platform.pathSeparator).last)
    .toList(growable: false);
```

- **照抄**思路：P2 比对 `external-filename` 时按**basename**比，不比全路径。
- Windows 反斜杠转正斜杠先例 `anime4k_api_test.dart:21`：`String _toForwardSlash(String path) => path.replaceAll('\\', '/');`（`sub-add` 是否需要正斜杠 = UNVERIFIED；`player_test.dart:111` 用原样路径 `open` WAV 是可用的）。

**加载外挂字幕的高层 API** — `player.dart:1263-1265`：

```dart
  /// 加载外挂字幕。
  Future<void> addSubtitle(String url, {bool select = true}) =>
      mpv.commandAsync(['sub-add', url, select ? 'select' : 'auto']).result;
```

- **照抄**：用 `player.addSubtitle(path, select: …)` 而不是手写 `commandAsync(['sub-add', …])`（研究 CE-4 写的是底层形态；高层 API 已存在且语义相同）。
- `sub-reload` 没有高层 API（`player.dart` 全文无 `sub-reload`——VERIFIED · `git grep`），探针只能 `player.mpv.commandAsync(['sub-reload', '1']).result`；Phase 39 才加 `reloadSubtitle`。

**`sid` 读值**：`player.mpv.getProperty('sid')` 得 `int`（tid）或 `false`（= no）；`player.dart:1966-1967`：

```dart
  /// `vid`/`aid`/`sid`: a track id, or `no`/false when disabled.
  static int? _trackId(Object? v) => v is bool ? null : nodeInt(v);
```

- 探针要看"`secondary-sid` 变成 no"这个**原值**，所以直接读 `getProperty('secondary-sid')`，不用 `Player.subtitleTrack`（它把 `false` 映成 `null`）。

---

### 3.4 `packages/mpv_kit/test/pgs_seek_probe_test.dart`（test；request-response + file-I/O）

**Analog:** `thumbnail_test.dart:671-679`（§3.2 已贴）+ `packages/mpv_kit/test/format_matrix_test.dart:19-33`（由样本文件驱动的套件骨架）。

**fixture 定位先例** — `f2_repro_test.dart:96-99`（CWD 相对路径，`dart test` 的工作目录是包根）：

```dart
      final proc = await Process.start(
        Platform.resolvedExecutable,
        ['run', 'test/fixtures/f2_cell.dart', cell, _busyWavPath],
        environment: _childEnv(),
      );
```

- **照抄**：`'test/fixtures/pgs/sub.sup'` 这种 CWD 相对路径（`library_test.dart:30-34`、`dispose_probe_test.dart:128-132`、`x9_orphan_core_test.dart:64-68` 同写法）。
- **不照抄** `format_matrix_test.dart:20-25` 的"环境变量未设就 skip"：

```dart
  final dir = Platform.environment['MPV_KIT_FORMAT_SAMPLES'];
  final manifest = dir == null ? null : File('$dir/expect.tsv');
  if (manifest == null || !manifest.existsSync()) {
    test('format matrix', () {}, skip: 'MPV_KIT_FORMAT_SAMPLES not set');
    return;
  }
```

  那是给"不入库的外部样本"用的；PGS 样本入库，文件缺失应当是**失败**而不是 skip。

**位图轨的属性读法**：可能不可用的属性一律 `tryGetProperty`（`mpv.dart:771-784`，见 §4.4）；`null` = 当前无字幕（CLAIMED · 研究 Q6 / `input.rst:3375-3400`）。

---

### 3.5 `packages/mpv_kit/test/sub_webvtt_probe_test.dart`（test；request-response + event-driven + file-I/O）

**Analog:** 与 §3.2 相同（`player_test.dart` 骨架 + `thumbnail_test.dart:671-679`）。差别只在样本文本（`.vtt`）与"只记录不判定"的姿态——姿态先例见 §4.7。

---

### 3.6 `packages/mpv_kit/test/sub_regression_guard_test.dart`（test；request-response）

**Analog:** `packages/mpv_kit/test/player_test.dart:627-647`（对真实 libmpv 的默认值守卫）+ `packages/mpv_kit/test/hwdec_defaults_test.dart:1-31`（pin 形态）。

`player_test.dart:627-647`：

```dart
  group('community gpu-next defaults (real libmpv)', () {
    // Compares against the running libmpv's own default, so an mpv upgrade
    // that changes the list fails here instead of silently losing hwdec.
    test('default hwdec-codecs is the mpv default list without ffv1 '
        '(mpv #18255)', () async {
      final raw = Mpv.create(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(raw.dispose);
      final mpvDefault =
          (raw.getPropertyString('hwdec-codecs') ?? '').split(',');
      final p = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(p.dispose);
      final codecs =
          (p.mpv.getPropertyString('hwdec-codecs') ?? '').split(',');
      expect(codecs, isNot(contains('ffv1')));
      expect(
        codecs,
        mpvDefault.where((c) => c != 'ffv1').toList(),
        reason: 'resync the Player hwdec-codecs default with hwdec_conf '
            'in native/mpv/video/decode/vd_lavc.c',
      );
    });
```

- **照抄**：`Mpv.create`（裸 mpv 默认）与 `Player(...)`（本库默认）**各建一个**做对照——P6 的 `target-colorspace-hint` 默认 `auto`（mpv 0.42.0 默认值；2026-12-29 编排者勘误：原写 `no`，系误读，可否决）正是这种"默认路径回归确认"；`reason:` 文本里写"不满足时去哪里同步"。
- `hwdec_defaults_test.dart:1-6` 的文件头写法（一句话说明 pin 的是什么 + 为什么不需要 libmpv）：

```dart
// Pins the per-platform default hwdec lists (HWD-01, ADR 0006). Pure Dart:
// no libmpv is needed, only the ordering rule and the exact values of the
// decision recorded in .planning/phases/16-hardware-decode-zero-copy/
// evidence/decisions.txt (decision=hwdec-defaults).
@TestOn('vm')
library;
```

- **不照抄**：`player_test.dart:695` 该组的 `skip:` 尾巴（反例）。

---

### 3.7 P0 前提钉死测试（文件名待定；test；request-response + event-driven）

**Analog:** `packages/mpv_kit/test/thumbnail_test.dart:408-423`（选项回读）+ `player_test.dart:99-102`（EOF 完成信号）。

`thumbnail_test.dart:408-423`：

```dart
  group('S0 §4 option pin read-back (Pitfall 3)', () {
    test('pinned headless core reads back the §4 option set', () {
      final core = _createCore();
      addTearDown(core.dispose);
      final expected = <String, String>{
        'vo': 'null',
        'ao': 'null',
        'hwdec': 'no',
        'demuxer-max-bytes': '33554432',
        'demuxer-max-back-bytes': '10485760',
        'pause': 'yes',
        'keep-open': 'always',
        'access-references': 'no',
        'idle': 'yes',
        'terminal': 'no',
      };
```

- **照抄**：建实例 → `addTearDown(…dispose)` → 用**字符串回读**逐项核对选项确实生效（`getPropertyString`，回读先例 `thumbnail_test.dart:66-80` 的 `_pinnedValue` 说明：选项用字符串形态回读最稳）。P0 的 `keep-open-pause: no` 必须先证明"确实设进去了"再测它的运行期效果。
- `player_test.dart:99-102`：

```dart
  test('keep-open reports completion at EOF', () async {
    await player.open(_lavfi);
    await _until(player.completed, (c) => c);
  });
```

- **照抄**：等 EOF 用 `player.completed`（事件驱动）。**不照抄** `_lavfi` 作载体——P0 需要可控时长，用 WAV。
- **keep-open 两种写法的先例**：`playlist_test.dart:510-514`

```dart
        final player = await _newIdlePlayerWithOptions(const {
          'vo': 'null',
          'ao': 'null',
          'keep-open': 'no',
        });
```

  `thumbnail_test.dart:28-39`（选项集，`'keep-open': 'always'` 在 `:35`）：

```dart
const _coreOptions = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'hwdec': 'no',
  'demuxer-max-bytes': '33554432',
  'demuxer-max-back-bytes': '10485760',
  'pause': 'yes',
  'keep-open': 'always',
  'access-references': 'no',
  'idle': 'yes',
  'terminal': 'no',
};
```

  `keep-open-pause` **零先例**（VERIFIED · `git grep "keep-open"` 只命中 `keep-open` 本身）——P0 就是给它建第一个先例。用户选项覆盖默认值的依据 `player.dart:153-155`（`...options` 在最后展开，VERIFIED）；`Player` 默认 `'keep-open': 'yes'` 在 `player.dart:129`。

---

### 3.8 `packages/mpv_kit/test/fixtures/pgs/sub.sup`（fixture；二进制；file-I/O）

**Analog:** **无先例**——仓库没有任何测试用二进制 fixture（VERIFIED · `git ls-files` 过滤 `.sup/.ass/.srt/.vtt/.wav/.mkv/.mp4/.bin` 在 `packages/` 下零命中）。相关的仓库事实：

- 唯一入库二进制：`example/macos/Runner/Assets.xcassets/AppIcon.appiconset/*.png`（6 个）。
- 相反政策的先例：`example/integration_test/route_samples/*.mp4` **不入库**（`.gitignore:22-25`：「only its README is tracked」）。
- `.gitattributes:1` = `* -text`（F10）。

**最小约定建议**：
1. 文件由"复制本轮产物"落盘（研究 T3；产物在系统临时目录，`sha256 f621317a…`、1,683 B——CLAIMED · 研究 Q6，本次未见该文件）；**不要**手写二进制、不要入库 `make-sup.py`（裁定 ⑧）。
2. 测试侧完整性断言走 F3 方案 (a)：字节数 + 结构魔数；sha256 写进 README 并在 PLAN verify 里 `sha256sum` 留证。
3. 落盘后核对 `git status` 显示为新增、且 `git diff --stat`（暂存后）显示 `Bin`（git 靠前 8 KB 内的 NUL 自动判二进制——CLAIMED · git 常识）。

---

### 3.9 `packages/mpv_kit/test/fixtures/pgs/README.md`（fixture 文档）

**Analog（exact）:** `example/integration_test/route_samples/README.md:1-22`（全文）：

```markdown
# Route samples

Test media for `integration_test/macos_route_test.dart` (Phase 13, HWD-04).
This directory is declared as an asset directory in `example/pubspec.yaml`,
so it must exist on every platform checkout; only this README is tracked.

The media files are generated, never committed:

- `h264-8bit.mp4` - libx264, yuv420p
- `hevc-8bit.mp4` - libx265, yuv420p
- `hevc-10bit.mp4` - libx265, yuv420p10le (Main10)

All three are 640x360, 30 fps, 4 s, one keyframe per 30 frames, at most
1 MiB. The `Generate route samples` step of `.github/workflows/macos-route.yml`
creates them on the macos-15 runner with Homebrew ffmpeg and records the
ffmpeg version plus each file's codec, pix_fmt and byte count as
`ROUTE-SAMPLES` lines. To run the test locally on a Mac, generate the files
with the same commands as that step.

The samples are plain test media. They are encoded with GPL encoders
(x264/x265) on purpose and never enter the LGPL libmpv bundle.
```

- **照抄**：结构 = 标题 → "给哪个测试用 / 哪个 Phase / 哪条需求" → 文件清单（名 + 规格）→ 怎么产生、怎么复现 → 许可 / 合规声明（最后一段的写法）。英文。
- **不照抄**：「媒体不入库、只跟踪 README」的政策句（第 4-5 行、第 7 行）——本目录相反，样本入库（裁定 ⑧）；「用 CI 步骤现造样本」的描述——本样本是审查过的脚本产物。
- Phase 38 的 README 按研究 Q6 处方写：来源（mpv#18676 正文内嵌脚本，经人工审查）、审查日期与审查人、sha256、字节数、字幕档期 2–6 / 8–12 / 14–18 s、**DTS 全 0 的局限**、脚本不入库。

---

### 3.10 `tools/check_patches.sh`（门禁脚本；batch）——修改

**Analog（exact）:** 自身。注释风格 `tools/check_patches.sh:14-16`：

```bash
# Exclusions: only .git and .gitignore. Anything else that would need
# excluding must be added here with an explicit justification comment --
# silent exclusions defeat the gate.
```

与 `:69-81`：

```bash
# patch leaves .orig/.rej artifacts when hunks fail or shift; they are not
# part of the provenance comparison.
find "$tmp/mpv" -name '*.orig' -o -name '*.rej' | while read -r f; do rm -f "$f"; done

# Exclusions: .git (the clone's metadata) and .gitignore (vendored tree has
# its own upstream .gitignore state committed as part of vendoring).
if ! diff -r --exclude=.git --exclude=.gitignore "$tmp/mpv" "$root/native/mpv"; then
  echo "CHECK-PATCHES FAIL: native/mpv differs from base($base_desc) + patches" >&2
  echo "CHECK-PATCHES FAIL: base $(git -C "$tmp/mpv" rev-parse HEAD), ${#patches[@]} patches applied" >&2
  exit 1
fi

echo "PATCH-DRIFT OK base=$(git -C "$tmp/mpv" rev-parse HEAD) patches=${#patches[@]}"
```

**照抄 / 改动要点**：
- **照抄**风格：`#` 注释为完整英文句子、行宽 ≤ 80、` -- ` 作破折号；理由写在被解释的那一行**上方**。
- 脚本自带的规矩（`:14-16`）：新增排除项**必须**配一条明确的理由注释。所以改动是三处文本：`:14` 的清单句、`:73-74` 的理由注释、`:75` 追加 `--exclude=.mimosa`。
- **草案（非原文；措辞可调，语义取自研究 Q9）**：`:75` 改为
  `if ! diff -r --exclude=.git --exclude=.gitignore --exclude=.mimosa "$tmp/mpv" "$root/native/mpv"; then`
- **不照抄 / 不做**：不改门禁语义；不把 `.mimosa` 加进 `.gitignore`（清理归 REL-13，研究 Pitfall 8）；不动 `:36-57` 的 clone 逻辑。
- 行长度提示：改后的 `:75` 会超过 80 列；现文件里 `:66`、`:71` 也早已超 80 列，属于既有风格，不必为它换行。
- 验证：先跑一次**红**（`Only in native/mpv: .mimosa`）再改、改后跑出绿（研究 T2）——需要网络与本地代理，**子 agent 执行器是否有网络授权由编排者定**（本次未运行）。

---

### 3.11 `tools/sub_lines_probe.c`（探针；C；request-response + event-driven）——仅方案 A'

**Analog:** `tools/d3d11_probe/d3d11_caps_probe.cpp:1-46`（`tools/` 下独立探针的文件头与退出码姿态）+ `native/tests/stream_bridge_test.c`（C 写法；**保护面，只读参考，绝不改**）。

`tools/d3d11_probe/d3d11_caps_probe.cpp:1-8`（原文）：

```cpp
// d3d11_caps_probe.cpp - read-only D3D11 capability probe (Phase 14, plan 14-01).
//
// Purpose: replace guesses about the D3D11 runtime behaviour that the Windows
// D3D11 render backend depends on with measured data. For every DXGI adapter
// (software adapters included) and once more for D3D_DRIVER_TYPE_WARP, one
// "CAPS" line is printed on stdout:
//
//   CAPS host=<--host> adapter="<description>" luid=<hex> driver=<kind> key=value ...
```

`tools/d3d11_probe/d3d11_caps_probe.cpp:36-46`（原文）：

```cpp
// The probe only collects data: every failed step is recorded and the next
// one runs; the exit code is always 0. It writes no files.
//
// Build (MSVC, from a vcvars64 prompt):
//   cl /nologo /EHsc /std:c++17 /W4 /WX /O2 tools\d3d11_probe\d3d11_caps_probe.cpp ^
//      d3d11.lib dxgi.lib /Fe:d3d11_caps_probe.exe
// Build (MSYS2 clang++, CLANG64 / CLANGARM64):
//   clang++ -std=c++17 -O1 tools/d3d11_probe/d3d11_caps_probe.cpp -ld3d11 -ldxgi \
//      -o d3d11_caps_probe.exe
// Run:
//   d3d11_caps_probe.exe --host rtx4060-local
```

- **照抄**：首行 `文件名 - 一句话用途 (Phase, plan)`；`Purpose:` 段；**输出行格式示例**（一行一记录、机器可切分）；`Build:` / `Run:` 段把编译与运行命令写进文件头；"只收集数据、退出码恒 0"的姿态声明（与 F13 的 house 姿态一致）。
- C 测试约定（`.claude/CLAUDE.md:213-218`，VERIFIED 读到条文）：C11、`warning_level=3` + `werror=true`、返回 0 过 / 1 败 / 77 跳过、文件头写明测试证明什么、`// --- Name ----` 分节、4 空格缩进、指针星号贴变量名。`native/tests/meson.build:1-3` 原文：

```meson
project('mpv_kit_native_tests', ['c', 'cpp'],
        default_options: ['c_std=c11', 'cpp_std=c++17', 'warning_level=3',
                          'werror=true'])
```

`native/tests/stream_bridge_test.c:1-18`（文件头原文）：

```c
// stream_bridge test: exercises the asynchronous custom-stream bridge
// (include/mpv/stream_bridge.h) through the public client API only.
//
//  1. "membridge://" serves a small in-memory WAV. request_fn only enqueues;
//     a separate host thread answers every request (mpv_kit_stream_begin +
//     mpv_kit_stream_complete), like a Dart isolate would. Playback must
//     reach MPV_EVENT_END_FILE with reason EOF and no error.
//     Every successful OPEN must be followed by exactly one CLOSE.
//  2. A host that rejects OPEN (id <= 0) makes the load fail cleanly.
//  3. loadfile + immediate stop, repeated: the stop cancel races the stream
//     close (the cancel-after-close use-after-free shows up under ASan).
//  4. "pending://" never answers. While mpv's demuxer thread is blocked on
//     the OPEN request, mpv_kit_stream_shutdown() must release it (load
//     fails cleanly), request_fn must never run afterwards, and stale
//     request ids must be ignored.
//
// Runs headless (vo=null, ao=null); meant to run under ASan/UBSan too.
// Exit codes: 0 pass, 1 failure.
```

`native/tests/stream_bridge_test.c:93-94`：

```c
#define FAIL(...) do { fprintf(stderr, "FAIL: " __VA_ARGS__); fputc('\n', stderr); return 1; } while (0)
static void step(const char *what) { fprintf(stderr, "[stream_bridge] %s\n", what); }
```

`native/tests/stream_bridge_test.c:269-293`（有界等事件的 C 写法——用 `mpv_get_time_us` 做截止时间、`mpv_wait_event(mpv, 0.25)` 轮询事件队列）：

```c
// --- mpv helpers -----------------------------------------------------------
// Waits for the next END_FILE; *loaded tells whether FILE_LOADED preceded it.
static int wait_end_file(mpv_handle *mpv, double timeout_s,
                         mpv_event_end_file *out, bool *loaded)
{
    const int64_t deadline = mpv_get_time_us(mpv) + (int64_t)(timeout_s * 1e6);
    if (loaded)
        *loaded = false;
    while (mpv_get_time_us(mpv) < deadline) {
        mpv_event *ev = mpv_wait_event(mpv, 0.25);
        if (ev->event_id == MPV_EVENT_LOG_MESSAGE) {
            mpv_event_log_message *m = ev->data;
            fprintf(stderr, "  mpv[%s] %s: %s", m->level, m->prefix, m->text);
        } else if (ev->event_id == MPV_EVENT_FILE_LOADED) {
            if (loaded)
                *loaded = true;
        } else if (ev->event_id == MPV_EVENT_END_FILE) {
            *out = *(mpv_event_end_file *)ev->data;
            return 0;
        } else if (ev->event_id == MPV_EVENT_SHUTDOWN) {
            return -1;
        }
    }
    return -1;
}
```

`native/tests/stream_bridge_test.c:332-350`（创建与初始化）：

```c
int main(void)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    setvbuf(stderr, NULL, _IONBF, 0);
    make_wav();
    mutex_init(&host_lock);
    cond_init(&host_cond);

    mpv_handle *mpv = mpv_create();
    if (!mpv)
        FAIL("mpv_create");
    mpv_set_option_string(mpv, "vo", "null");
    mpv_set_option_string(mpv, "ao", "null");
    mpv_set_option_string(mpv, "ao-null-untimed", "yes");
    mpv_set_option_string(mpv, "idle", "yes");
    mpv_set_option_string(mpv, "demuxer-lavf-format", "wav");
    if (mpv_initialize(mpv) < 0)
        FAIL("mpv_initialize");
    mpv_request_log_messages(mpv, "warn");
```

- **照抄**：`mpv_create` → `mpv_set_option_string` → `mpv_initialize` 的顺序；`setvbuf` 无缓冲；`FAIL`/`step` 两个宏；带截止时间的事件等待；`#include <mpv/client.h>`（`stream_bridge_test.c:28`）；内存 WAV 的 C 写法在 `stream_bridge_test.c:96-126`（探针可自造载体，不必入库 WAV）。
- **头文件位置**：vendored 树里是 `native/mpv/include/mpv/client.h`（VERIFIED · `git ls-files`；`native/mpv/libmpv/` **不存在**）。CI 里 `meson install` 也会把它装到 `prefix/include`（CLAIMED · 由 `native-verify.yml:719` 的 `--prefix` 推断）。
- **不照抄**：`stream_bridge_test.c` 里与流桥相关的任何东西（`mpv_kit_stream_*`、宿主线程）；不要把探针放进 `native/tests/`（保护面 → 门 1 停点 (c)）。
- **退出码语义要规划者定**（见 F13）：若沿用 d3d11 探针"只收集数据"的姿态，UBSan 命中时进程自行中止（退出码非 0），CI 步骤必须把它当数据；若沿用 `stream_bridge_test.c` 的 0/1 语义，一次"命中"就会让 sanitizers job 永久变红。

---

### 3.12 `.github/workflows/native-verify.yml`（CI；修改）——仅方案 A'

**Analog（exact）:** 同一 job 的现有步骤 `.github/workflows/native-verify.yml:715-736`：

```yaml
      - name: Build libmpv (debug, ASan + UBSan)
        env:
          PKG_CONFIG_PATH: ${{ github.workspace }}/deps/lib/pkgconfig
        run: |
          meson setup out native/mpv             -Dlibmpv=true -Dcplayer=false -Dgpl=false             -Dvulkan=enabled -Dlua=disabled -Djavascript=disabled             -Drubberband=disabled -Dtests=false             --buildtype=debug -Db_sanitize=address,undefined -Db_lundef=false             --prefix="$PWD/prefix" --libdir=lib -Dgl=enabled -Degl=enabled -Dplain-gl=enabled
          meson compile -C out
          meson install -C out
          # GL render API must really be configured on (not just by default).
          for f in GL EGL; do
            grep -q "^#define HAVE_$f 1" out/config.h || { echo "CONFIG-GL missing HAVE_$f"; exit 1; }
          done
          echo "CONFIG-GL ok"
      - name: Native tests under sanitizers (lavapipe)
        env:
          PKG_CONFIG_PATH: ${{ github.workspace }}/prefix/lib/pkgconfig:${{ github.workspace }}/deps/lib/pkgconfig
          LD_LIBRARY_PATH: ${{ github.workspace }}/prefix/lib:${{ github.workspace }}/deps/lib
          ASAN_OPTIONS: detect_leaks=0:halt_on_error=1
          UBSAN_OPTIONS: print_stacktrace=1:halt_on_error=1
        run: |
          vulkaninfo --summary || true
          meson setup tests-out native/tests --buildtype=debug             -Db_sanitize=address,undefined -Db_lundef=false
          meson test -C tests-out --print-errorlogs --verbose --timeout-multiplier 3             || { cat tests-out/meson-logs/testlog.txt; exit 1; }
```

- **照抄**：新步骤插在 `:736` 之后、`:738` 的 `macos:` 之前；`env:` 四项原样（`PKG_CONFIG_PATH` / `LD_LIBRARY_PATH` / `ASAN_OPTIONS` / `UBSAN_OPTIONS`）；sanitizer 标志与 `:735` 同为 `-Db_sanitize=address,undefined`（ad-hoc `cc` 对应 `-fsanitize=address,undefined`）；链接 `-L"$PWD/prefix/lib" -lmpv`、运行时 `LD_LIBRARY_PATH="$PWD/prefix/lib:$PWD/deps/lib"`；步骤名用 `- name: <祈使句>`。
- **无先例的部分**：工作流里**没有**任何 ad-hoc `cc`/`-fsanitize` 编译行（VERIFIED · `git grep` 只命中 meson 行与 `:731-732`）——新步骤的编译行是新写法。
- 注意 `:719`、`:735-736` 的多行命令在源文件里是**一长行**（多个空格相连），不是 YAML 折行；新步骤保持同样写法即可。
- 改 `.github/` 需用户点头（研究 U-A）；推送 = 用户决定（U-B）。

---

### 3.13 / 3.14 `packages/mpv_kit/lib/src/core/mpv.dart`、`packages/mpv_kit_video/lib/src/video_controller.dart`（纯格式化）

**Analog:** 无代码先例。两文件**不手改**，只由 `dart format` 落盘；证明与门禁命令在研究 CE-1 / CE-2（CLAIMED · 本次未运行 `dart format`）。本节不贴片段——执行器不需要"照抄"任何代码，只需要不碰它们。

- 相关事实（VERIFIED）：`.gitattributes:1` = `* -text`；`.claude/CLAUDE.md:133-135`（格式是期望不是门禁；CI 不跑 `--set-exit-if-changed`）；`mpv.dart:1111` 有 `// ignore: close_sinks`（格式化不会动它）。
- 这两个文件在保护面内，只做已授权的纯格式化（裁定 ⑤）；diff 出现任何非空白 / 非尾逗号变化 = 门 1 停点 (c)。

---

## 4. Shared Patterns（跨文件）

### 4.1 文件头、import、`library;`、助手导入

**Source:** `packages/mpv_kit/test/player_test.dart:1-11`（§3.1a）、`format_matrix_test.dart:5-8`、`x9_orphan_core_test.dart:12-14`、`lifecycle_test.dart:11-14`
**Apply to:** 所有新建 Dart 测试文件与 `subtitle_probe.dart`

注释顺序固定：`// 文件说明` → `@TestOn('vm')` →（可选 `@Tags([...])`、`@Timeout(...)`）→ `library;` → 空行 → imports（`dart:` → `package:`，组间空行）。

- `format_matrix_test.dart:5-8`：

```dart
@TestOn('vm')
@Tags(['format'])
@Timeout(Duration(minutes: 5))
library;
```

- `@Timeout`：文件级只有 `format_matrix_test.dart:7` 与 `lifecycle_test.dart:13` 用；用例级先例 `f2_repro_test.dart:132`：`}, timeout: const Timeout(Duration(minutes: 15)));`。现有真实 libmpv 套件（`player_test`、`playlist_test`、`thumbnail_test`）**都不设** `@Timeout`（VERIFIED · grep）。`package:test` 默认每用例 30 s 是我的常识，仓库内无法核实——UNVERIFIED；单个探针用例若串了很多次 seek，按 `f2_repro_test.dart:132` 的写法给该用例显式 `timeout`。
- **助手导入（新约定，无先例）**：`import 'fixtures/subtitle_probe.dart';`，放在 `package:` 组之后、单独一行。理由：不碰 `lib/`；`package:lints/recommended.yaml` 的 `avoid_relative_lib_imports` 只管 `lib/` 下的文件（CLAIMED · lint 常识）；文件名不以 `_test.dart` 结尾，`dart test` 不会把它当测试收集（CLAIMED · package:test 默认只收集 `*_test.dart`；与仓库里 `test/fixtures/*_cell.dart` 从不被直接收集的实况一致）。

### 4.2 缺库即失败头

**Source:** `packages/mpv_kit_video/test/controller_channel_test.dart:31-40`
**Apply to:** 每个新探针 `*_test.dart` 的 `main()` 开头

```dart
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

- **照抄**：`final available = _libmpvAvailable();` 起的四行判断（**不照抄**第一行 `TestWidgetsFlutterBinding…`，那是 Flutter 的）。错误文本保留 `MPV_KIT_LIBMPV_PATH` 提示。`skip` 变量按需用（见下）。
- 同包内的等价写法 `library_test.dart:84-97`（在一个 `test()` 里：REQUIRE 已设 → `fail`，否则 `markTestSkipped` 带原因）：

```dart
  test('with neither an explicit path nor the env var, defaults resolve', () {
    final env = Platform.environment['MPV_KIT_LIBMPV_PATH'];
    try {
      loaded = MpvLibrary.open();
    } on MpvLibraryNotFound catch (e) {
      if (Platform.environment['MPV_KIT_REQUIRE_LIBMPV'] != null) {
        fail(
          'libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not '
          'be loaded: ${e.attempts}',
        );
      }
      markTestSkipped('libmpv not available locally: ${e.attempts}');
      return;
    }
```

- 函数形态 `failure_injection_test.dart:71-85`（`_skipWithoutStreamBridge`，"required by CI → fail，否则带明确原因 skip"）。
- **更严的同包姿态（可选用）**：`thumbnail_test.dart:9-13`、`playlist_test.dart:1-2`、`dispose_probe_test.dart:1-2`、`handle_lease_test.dart:4-8` 的文件头都写「Fails loudly if libmpv cannot be loaded (no silent skip)」——它们**没有任何守卫**，缺库时 `Mpv.create` / `Player(...)` 在 `setUp` 里直接抛 `MpvLibraryNotFound`。探针若要"本地缺库也绝不静默绿"，直接照这个姿态：**不写守卫**。
- **反例（不照抄）**：`player_test.dart:51-58`（`on Object` 宽捕获 + 不认 `MPV_KIT_REQUIRE_LIBMPV`）、`:625`、`:695`（`skip: _libmpvMissing ? 'libmpv not available' : null`）、`event_pump_test.dart:13-20, 27`。
- 文件头注释写明姿态（照 `playlist_test.dart:1-2`）：

```dart
// Real-libmpv playlist tests (headless, vo=null, ao=null).
// Fails loudly if libmpv cannot be loaded (no silent skip).
```

### 4.3 等待模式（全部有界）

**Source / Apply to:** 所有探针；每个等待都带 `.timeout(...)`

| 等什么 | 先例（原文已在上文贴出） | 位置 |
|---|---|---|
| 文件加载 / seek 完成 | 订阅先行 `PlaybackRestartEvent` → 动作 → `await` | `thumbnail_test.dart:376-381`、`:671-679` |
| 核心进入空闲 | `player.mpv.events.firstWhere((e) => e is IdleEvent).timeout(…)` | `playlist_test.dart:66-73` |
| 开始播放 | `observeProperty('core-idle').firstWhere((v) => v == false).timeout(…)` 订阅在 `loadfile` 之前 | `mpv_test.dart:572-581`、`f2_cell.dart:133-141` |
| 某个 `Player` 状态满足条件 | `_until(state, predicate)`（10 s） | `player_test.dart:15-17`、`playlist_test.dart:15-17` |
| 拉取读数满足条件（异步命令之后） | `_pollUntil(ok, description)`（10 s、25 ms 步长、超时 `fail`） | `playlist_test.dart:19-26`；`stream_bridge_test.dart:112-119` |
| EOF | `await _until(player.completed, (c) => c)` | `player_test.dart:99-102` |
| 文件已加载 | `core.events.firstWhere((e) => e is FileLoadedEvent).timeout(_timeout)` 订阅在 `loadfile` 之前 | `thumbnail_test.dart:700-702`（grep 定位；未读上下文） |

`f2_cell.dart:130-141`（"事件驱动收敛、不轮询"的助手形态原文）：

```dart
/// Loads a looping local WAV on [parent] and waits until the core reports
/// playing through the owner's own event pump (event-driven convergence, no
/// polling — the marker follows the existing `_busyCore` shape).
Future<void> _busyCore(Mpv parent, String wavPath) async {
  final playing = parent
      .observeProperty('core-idle')
      .firstWhere((v) => v == false)
      .timeout(_playingBound);
  parent.setPropertyString('loop-file', 'inf');
  parent.command(['loadfile', wavPath]);
  await playing;
}
```

**优先级**：事件驱动（订阅先行 / `_until`）→ 有界轮询（`_pollUntil`）→ 绝不 `Future.delayed` 后断言。
**坑**：`PlaybackRestartEvent` 在首次加载时也会发——先等完加载的那一个，再为 seek 另订阅一次（`thumbnail_test.dart:659-664` 然后 `:673-677`，两次各自订阅）。

### 4.4 属性读法

**Source:** `packages/mpv_kit/lib/src/core/mpv.dart:748-801`
**Apply to:** 所有探针的观测点

```dart
  /// `mpv_get_property`（MPV_FORMAT_NODE）。
  Object? getProperty(String name) {
    _ensureAlive();
    return using((a) {
      final node = a<MpvNode>();
      _check(
        bindings.getProperty(
          handle,
          name.toNativeUtf8(allocator: a),
          MpvFormat.node,
          node.cast(),
        ),
        'get_property($name)',
      );
      try {
        return readNode(node);
      } finally {
        bindings.freeNodeContents(node);
      }
    });
  }

  /// 读取属性，不可用/不存在时返回 null 而不是抛错。
  Object? tryGetProperty(String name) {
    // Guard at this entry too: the inner `on MpvException` must not be able to
    // convert a post-dispose StateError into a silent null.
    _ensureAlive();
    try {
      return getProperty(name);
    } on MpvException catch (e) {
      if (e.error == MpvError.propertyUnavailable ||
          e.error == MpvError.propertyNotFound) {
        return null;
      }
      rethrow;
    }
  }

  /// `mpv_get_property_string` / `mpv_get_property_osd_string`。
  String? getPropertyString(String name, {bool osd = false}) {
    _ensureAlive();
    return using((a) {
      final n = name.toNativeUtf8(allocator: a);
      final p = osd
          ? bindings.getPropertyOsdString(handle, n)
          : bindings.getPropertyString(handle, n);
      if (p == nullptr) return null;
      try {
        return readUtf8(p);
      } finally {
        bindings.free(p.cast());
      }
    });
  }
```

| 观测点 | 用哪个 | 理由 |
|---|---|---|
| `sub-text`（文本轨） | `getPropertyString('sub-text') ?? ''` | 恒存在；字符串形态 |
| `sub-start` / `sub-end`（位图轨） | `tryGetProperty(...)`；`null` = 无 | 可能 UNAVAILABLE，`getProperty` 会抛 `MpvException` |
| `sid` / `secondary-sid` 原值 | `getProperty(...)`（`int` 或 `false`） | 恒存在；`Player.subtitleTrack` 把 `false` 映成 `null`（`player.dart:1967`） |
| 选项回读 | `getPropertyString(name)` | `thumbnail_test.dart:66-80` 的说明：选项用字符串形态回读最稳 |
| `track-list` 明细 | `player.tracks[i].raw['…']`（`models.dart:100-101`） | 不必自己 cast |

写：`setProperty(name, value)`（`mpv.dart:707`）、`setPropertyString`（`:723`）；两者同步返回，HARD 重建在返回前完成（CLAIMED · 研究 CE-4）。

**不要**把 `Player.subtitleText`（观察流，`player.dart:230`、`:626`）当探针观测点（研究 Pattern 2）。

### 4.5 样本与临时目录

**Source:** `player_test.dart:60-66`、`anime4k_api_test.dart:30-43`、`thumbnail_test.dart:653-656`
**Apply to:** `subtitle_probe.dart` + 各探针

```dart
      final dir = Directory.systemTemp.createTempSync('mpv_kit_s2c_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final wav = File('${dir.path}${Platform.pathSeparator}ref.wav');
      wav.writeAsBytesSync(_wavBytes());
```

- 套件级目录：`setUpAll` / `tearDownAll`；用例级目录：`addTearDown(() => dir.deleteSync(recursive: true))`。
- 所有文本样本（`.ass` / `.srt` / `.vtt`）运行时写进临时目录，内容自写（研究处方；第三方附件不入库）。
- `addTearDown` 先例汇总：`addTearDown(p.dispose)`（`player_test.dart:486`）、`addTearDown(player.dispose)`（`playlist_test.dart:68`）、`addTearDown(core.dispose)`（`thumbnail_test.dart:370`）、`addTearDown(sub.cancel)`（`playlist_test.dart:226`；对应 lint `cancel_subscriptions`，`analysis_options.yaml:22`）。

### 4.6 keep-open

- `Player` 默认 `'keep-open': 'yes'`（`player.dart:129`）；用户 `options` 最后展开、覆盖默认（`player.dart:153-155`）。
- 写法先例：`'keep-open': 'no'`（`playlist_test.dart:513`）、`'keep-open': 'always'`（`thumbnail_test.dart:35`）。
- `keep-open-pause` 零先例 → P0 钉死（研究 U1；机制 `playloop.c:990-1011` 为 CLAIMED）。

### 4.7 "探针 = 记录，守卫 = 断言"

**Source:** `x9_orphan_core_test.dart:5-11`、`dispose_probe_test.dart:51-57`、`f2_repro_test.dart:88-93`、`thumbnail_test.dart:82-93`
**Apply to:** P1 / P2 / P3 / P5（记录"命中 / 不复现"）；P6 / P7 / P0（断言）

探针测试的通过条件应是"**前提成立且观测到了一个确定的值**"（证据行 `SUBI-PROBE {…}` 打进日志），而**不是**"必须命中"或"必须不命中"——否则一旦上游修了或本 bundle 不复现，测试就会反过来变红，掩盖真实结论。前提类断言（mpv-version 含 `0.42.0`、`sub-text` 在 seek 后可读、PGS 样本被 demuxer 接受）用 `expect`，`reason:` 里写清楚失败含义（先例 `player_test.dart:644-646`）。回归守卫（P6 / P7）才用 `expect` 钉具体值。

### 4.8 分析器与 lint 约束

**Source:** `packages/mpv_kit/analysis_options.yaml`（全文 24 行）、`.claude/CLAUDE.md:138-141`、`:172-174`

```yaml
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true

linter:
  rules:
    - prefer_final_locals
    - prefer_single_quotes
    - unawaited_futures
    - cancel_subscriptions
    - close_sinks
    - always_declare_return_types
```

- 局部变量一律 `final`；字符串单引号；顶层/私有函数显式返回类型（先例 `String? _pinnedValue(Mpv core, String name)`、`void probe(...)`、`Future<void> _pollUntil(...)`）。
- 被丢弃的 future 写 `unawaited(...)`（先例 `player_test.dart:406`：`unawaited(p.dispose());`）；先订阅再 await 的写法（`final restarted = …firstWhere(…)` 然后 `await restarted;`）不会触发 `unawaited_futures`。
- 零 `// ignore:`（F4）。无 `TODO` / `FIXME` / `HACK`（`.claude/CLAUDE.md:195`）。
- 等待必须有界（§4.3）。
- 验证命令（研究 CE-3 的三条 env 先在同一条 Bash 命令里导出——CLAIMED）：`cd packages/mpv_kit && dart analyze --fatal-infos && dart test test/<probe>_test.dart`。

### 4.9 `dart_test.yaml` tag

`packages/mpv_kit/dart_test.yaml:1-9`（全文）：

```yaml
tags:
  format:
  failure-injection:
  lifecycle:
    # Process-wide RSS delta only means something when this suite is the only
    # one loaded, so the tag default keeps plain `dart test` and the coverage
    # step from executing the soak. Run it explicitly, naming the file:
    #   dart test test/lifecycle_test.dart -t lifecycle --run-skipped
    skip: "RSS soak: run explicitly with dart test test/lifecycle_test.dart -t lifecycle --run-skipped"
```

**新探针不加 tag**：默认 `dart test` 必须在六条 CI 腿真跑（`SKILL.md:115` 规则 1；F12）。

### 4.10 注释语言

`.claude/CLAUDE.md:187-189`：`packages/mpv_kit/test/*.dart` 以英文为主 → **新探针注释用英文**（研究 C11）。本次读到的测试文件头注释都是英文（`mpv_test.dart:18` 有一行中文 doc 注释是既有例外，不照抄）。`.sup` 的 README 也英文（§3.9）。`tools/check_patches.sh` 的注释英文。

### 4.11 真实 bundle 的 CI 写法（参考，不改）

`.github/workflows/native-verify.yml:116-129`：`dart-lang/setup-dart@v1` → `MPV_KIT_LIBMPV_PATH` 指向 `prefix/lib/libmpv.so.2` → `dart analyze --fatal-infos` → `coverage:test_with_coverage` → 80% 门。`.github/workflows/flutter-plugin.yml:97-104`（Windows 用 `cygpath -w`，并写 `MPV_KIT_REQUIRE_LIBMPV=1`）。本机写法 `README.md:87-101`（显式路径 + 目录进 `PATH`；Git Bash 下 `PATH` 用 POSIX 形式）。

---

## 5. No Analog Found

| 文件 | 角色 | 数据流 | 原因 | 规划者怎么办 |
|---|---|---|---|---|
| `packages/mpv_kit/test/fixtures/pgs/sub.sup` | fixture（二进制） | file-I/O | 仓库没有任何测试二进制 fixture；同目录政策的先例（`route_samples`）是"媒体不入库" | 用研究 Q6 处方 + §3.8 最小约定；完整性断言按 F3 方案 (a) |
| `packages/mpv_kit/test/fixtures/subtitle_probe.dart` 的**文件种类** | test-support | — | `test/fixtures/` 现有 5 个文件全是子进程脚本，无被 import 的助手；test 目录零相对 import | 段落照抄 §3.1；导入写法按 §4.1 新约定 |
| `tools/sub_lines_probe.c` 的 **CI 编译行** | 探针 | — | 工作流里没有任何 ad-hoc `cc` / `-fsanitize` 编译步骤 | 照 §3.12 的 env 与链接路径写；`-std=c11 -Wall -Wextra -Werror` 对应 meson `warning_level=3`（对应关系 CLAIMED · meson 常识） |
| `keep-open-pause: no` 的写法 | — | — | `git grep "keep-open"` 零命中 `keep-open-pause` | P0 建第一个先例（§3.7） |
| `mpv.dart` / `video_controller.dart` 的纯格式化 | lib | — | 仓库无"纯 `dart format`"提交先例（F9） | 流程用研究 CE-1 / CE-2；提交类型 `style` |

---

## 6. 总表：文件 → 先例 → 照抄 / 不照抄

| 文件 | 最近先例（`path:line`，全部 VERIFIED） | 照抄 | 不照抄 |
|---|---|---|---|
| `test/fixtures/subtitle_probe.dart` | `playlist_test.dart:15-55`（`_until`、`_writeSilentWav`）；`thumbnail_test.dart:376-381`（订阅先行）、`:82-93`（证据行）；`controller_channel_test.dart:22-29`（窄捕获探测）；`player.dart:1980-1981`（`_maps`） | WAV 写出整段；`_until`；订阅先行 + `.timeout`；证据行结构；`on MpvLibraryNotFound`；`v is List<Object?>` 的类型判断 | `player_test.dart:55` 的 `on Object`；在第五个文件里再复制一份 `_writeSilentWav`；import `package:test/test.dart`（助手不断言时） |
| `test/sub_redecode_probe_test.dart` | `player_test.dart:1-11, 60-66, 110-123`；`thumbnail_test.dart:671-679`；`player.dart:893-897` | 文件头/`setUpAll`/`setUp`/`tearDown`；`open(play:false)`→等 `duration`；seek→等 restart→读值；`getPropertyString(...) ?? ''` | `_lavfi` 作精确 seek 载体；`Future.delayed` 后断言；`Player.subtitleText` 当观测点 |
| `test/sub_reload_probe_test.dart` | `playlist_test.dart:15-26, 66-84, 91-95, 510-514`；`player_test.dart:191-196`；`player.dart:1263-1265, 1966-1967` | `_until` 等新 tid；`_pollUntil` 作退路；按 basename 比 `external-filename`；`player.addSubtitle`；`getProperty('secondary-sid')` 看原值 | 用 `Player.subtitleTrack` 判断"变成 no"；全路径字符串相等断言 |
| `test/pgs_seek_probe_test.dart` | `thumbnail_test.dart:671-679`；`f2_repro_test.dart:96-99`（`test/fixtures/...` CWD 相对路径）；`mpv.dart:771-784` | `'test/fixtures/pgs/sub.sup'` 相对路径；`tryGetProperty('sub-start')`；seek→等 restart→读值 | `format_matrix_test.dart:20-25` 的"样本缺失就 skip"；对位图轨读 `sub-text` |
| `test/sub_webvtt_probe_test.dart` | 同 `sub_redecode_probe_test.dart` | 同上 | 同上 |
| `test/sub_regression_guard_test.dart` | `player_test.dart:627-655`；`hwdec_defaults_test.dart:1-6, 29-31` | 裸 `Mpv.create` 与 `Player` 对照读默认值；`reason:` 写同步位置；文件头一句话说明 pin 什么 | `player_test.dart:695` 的 `skip:` 尾巴 |
| P0 前提钉死测试（文件名待定） | `thumbnail_test.dart:408-423, 28-39, 66-80`；`player_test.dart:99-102`；`anime4k_api_test.dart:30-43` | 选项字符串回读；`player.completed` 等 EOF；临时目录 | `_lavfi` 当可控时长载体；未回读就测 `keep-open-pause: no` 的效果 |
| `test/fixtures/pgs/sub.sup` | 无（仓库零测试二进制 fixture；`.gitattributes:1` `* -text`） | 复制研究产物入库；README 记 sha256 | 手写二进制；入库 `make-sup.py`；在测试里引 `package:crypto`（F3） |
| `test/fixtures/pgs/README.md` | `example/integration_test/route_samples/README.md:1-22` | 结构：用途/清单/规格/怎么产生/合规声明；英文 | 「媒体不入库、只跟踪 README」的政策句（本目录相反）；「CI 现造样本」的描述 |
| `tools/check_patches.sh` | 自身 `:14-16`、`:69-81` | 注释风格（英文整句、` -- `、理由在上方）；新增排除项配理由注释（脚本自己的规矩） | 改门禁语义；把 `.mimosa` 加进 `.gitignore`；动 clone 逻辑 |
| `tools/sub_lines_probe.c`（A'） | `tools/d3d11_probe/d3d11_caps_probe.cpp:1-8, 36-46`；`native/tests/stream_bridge_test.c:1-18, 93-94, 269-293, 332-350`；`native/tests/meson.build:1-3` | 文件头（Purpose / 输出行格式 / Build / Run / 退出码姿态）；`mpv_create`→`set_option_string`→`mpv_initialize`；带截止时间的 `mpv_wait_event` 循环；`FAIL`/`step` 宏；C11、4 空格 | 流桥相关代码；把文件放进 `native/tests/`；改动 `native/tests/` 任何文件 |
| `.github/workflows/native-verify.yml`（A'） | 自身 `:715-736` | `env:` 四项原样；`-fsanitize=address,undefined` 与 `-Db_sanitize` 对应；`-L"$PWD/prefix/lib" -lmpv`；插在 `:736` 后 | 把探针退出码直接当门禁而不先决定语义（F13） |
| `lib/src/core/mpv.dart`（纯格式化） | 无代码先例；`style` 类型提交先例 `ec857e8` | 只跑 `dart format`；提交信息注明"纯格式化" | 手改任何一行；把 `mpv.dart:1111` 的 `// ignore:` 当成可以照抄的样子 |
| `lib/src/video_controller.dart`（纯格式化） | 同上 | 同上 | 同上 |

---

## 7. Metadata

**Analog search scope:** `packages/mpv_kit/test/`（29 个 `*_test.dart` + `test/fixtures/` 5 个，全部 `git ls-files` 确认已跟踪）、`packages/mpv_kit_video/test/controller_channel_test.dart`、`packages/mpv_kit/lib/src/core/mpv.dart`、`packages/mpv_kit/lib/src/player/player.dart`、`packages/mpv_kit/lib/src/player/models.dart`、`packages/mpv_kit/{pubspec.yaml, analysis_options.yaml, dart_test.yaml}`、`tools/`（`git ls-files` 全列）、`native/tests/`（`meson.build`、`stream_bridge_test.c`；只读）、`.github/workflows/{native-verify, flutter-plugin}.yml`、`example/integration_test/route_samples/README.md`、`.gitattributes`、`.gitignore`、`README.md`、`CLAUDE.md`、`.claude/CLAUDE.md`、`.claude/skills/mpv-kit-task-router/SKILL.md`。
**Files scanned（完整读）:** `player_test.dart`、`f2_repro_test.dart`、`dispose_probe_test.dart`、`x9_orphan_core_test.dart`、`library_test.dart`、`lifecycle_test.dart`、`hwdec_defaults_test.dart`、`format_matrix_test.dart`、`fixtures/{open_probe, dispose_with_children, f2_cell}.dart`、`tools/check_patches.sh`、`native/tests/meson.build`、`dart_test.yaml`、`analysis_options.yaml`、`pubspec.yaml`、`route_samples/README.md`。**（定点读）:** `thumbnail_test.dart`（1-96、118-147、356-425、640-687）、`playlist_test.dart`（1-95、496-527）、`mpv_test.dart`（1-60、555-602）、`controller_channel_test.dart`（1-75）、`failure_injection_test.dart`（1-95）、`stream_bridge_test.dart`（84-128）、`handle_lease_test.dart`（1-50）、`anime4k_api_test.dart`（1-50）、`event_pump_test.dart`（1-40）、`mpv.dart`（700-834、910-929、1100-1115）、`player.dart`（112-176、215-264、472-501、786-847、884-901、1248-1273、1958-1992）、`models.dart`（56-130）、`native-verify.yml`（1-135、680-754）、`flutter-plugin.yml`（76-123）、`stream_bridge_test.c`（1-130、262-361）、`d3d11_caps_probe.cpp`（1-70）。
**只读命令:** `git ls-files`、`git grep`、`git status --porcelain`、`git log`、`wc -l`、`ls`。未运行：`dart` / `flutter` / `python` / `bash tools/*` / `gh` / 任何测试。
**Pattern extraction date:** 2026-12-28
