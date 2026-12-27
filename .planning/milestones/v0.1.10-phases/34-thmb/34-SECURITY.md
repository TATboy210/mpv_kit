---
phase: "34"
slug: "thmb-playlist-thumbnails"
audit: "secure-phase (threat-model conformance)"
date: "2026-12-17"
head: "f153502"
range: "fe8b0c0..f153502"
verdict: "SECURED"
threats_closed: 7
threats_total: 7
threats_open: 0
---

# Phase 34 — Security Audit（34-SECURITY）

**审计形态：** 威胁模型核对（GSD secure-phase）——对 8 个 PLAN 的 `<threat_model>` 登记威胁逐条核实缓解在实现代码中真实存在（file:line + 测试指针）。**不是全量漏洞扫描，不对「项目整体安全」下结论**；判定只覆盖登记威胁的缓解状态。审计只读：产品代码与测试零改动，golden 只运行不修改，`native/`、`build/`、`.github/` 零触碰。

**范围声明（必读）：**
- 产品面 diff 范围 = `fe8b0c0..f153502 -- packages/ example/`（17 文件 +8368/−3，逐文件核对与声明一致）。
- **本机证据范围：** Phase 34 提交未推送，hosted CI 腿零运行（继承 34-NYQUIST.md 范围限定）；本文引用的门禁/测试 green 均指本机单跑证据（`.planning/tmp/thmb-03/gates-3408/`，2026-12-17 23:13–23:22，只读引用，未重跑）。
- **扫描限制披露：** 本机 Mimosa 预提交扫描近期两次 `scanner_enobufs` 未完成；本审计未运行任何扫描器，全部结论来自人工逐文件核对与定向 grep，不引用任何扫描器输出。

---

## 第一证：零新增依赖（T-34-SC 前置核实）

`git diff fe8b0c0..f153502 -- '**/pubspec.yaml'` = **空**（本审计现场复算）。`pubspec.lock` 同不在 diff 集。测试替身全部手写：`mockito`/`mocktail` 在 `packages/mpv_kit/` 与 `packages/mpv_kit_video/` 全目录（yaml + dart）零匹配（本审计现场 grep）；魔数断言为手写字节常量（`thumbnail_test.dart:1063-1067` SOI/EOI；`thumbnail_compat.dart:619` `_magicMatches`）；34-05 依赖负向门 `grep crypto|image lib/src/thumbnail/` = 0（34-05-SUMMARY:69）。

---

## 逐威胁核对表

| ID | 类别 | 严重度 | 缓解位置（file:line） | 测试指针 | 判定 |
|----|------|--------|----------------------|----------|------|
| T-34-SC | Tampering（依赖安装） | high | 零安装任务 ×8 计划；pubspec 零改动（本审计第一证）；mock 包零引入；crypto/image 负向门 | 本审计现场复算 ×3 + 34-05-SUMMARY:69 门禁行 | **mitigated** |
| T-34-01 | Tampering（worker 选项面漂移） | medium | `thumbnail_engine.dart:763-775`（`_workerOptions` static const 唯一实现点，12 项）；`:743-745` 构造只收 libraryPath/slot——调用方零选项注入口；`:796-801` 唯一 worker 构造路径 | `thumbnail_test.dart:1468-1500` worker core 读回 11 项（probe `'checked': 11` @:1497）；thumbnail/ 负向门（createClient/Isolate. = 0，34-04-PLAN verify §109 + 34-04-SUMMARY） | **mitigated** |
| T-34-02 | Information Disclosure（不可信 URI 引用展开/网络拉取） | medium | `thumbnail_engine.dart:830-839` networkStream 预检在 `_ensureCore()`/任何 loadfile 之前；`:832` `_isNetworkSource` 白名单（file/av/盘符/裸路径，`thumbnail_compat.dart:711-726` 同分类）；`:772` `access-references: 'no'` 钉死；`:1099`/`:1250` URI 经 loadfile **数组形命令参数**传递，零 shell 拼接；loadfile 选项串仅含引擎自算整数（start=钳制秒值, vf=scale=w/h） | `thumbnail_test.dart:1423` `loadfileCountForTesting == 0` 零 loadfile 断言；`:1400-1405` typed networkStream；`:1484` access-references 读回；`:735-773` S5 .m3u 引用隔离实测（END_FILE、引用文件不入 playlist）；34-07 真机面同一引擎路径 | **mitigated** |
| T-34-03 | Information Disclosure（临时 JPEG 中继残留/被枚举） | medium | `thumbnail_compat.dart:685-693` 路径 = `systemTemp + mpv_kit_thumb_$pid.${seq}.$ext`——**无任何外部可控插值**（pid + 内部计数器 + 固定后缀）；`:654-659` 单一 finally 覆盖五出口（成功/写败/读败/超时取消/dispose——异步回合继续执行仍清理）；`:697-705` `_deleteQuietly` 幂等 | `thumbnail_test.dart:2038-2074` 门面五出口零残留（成功/损坏/dispose 竞争三路径 × `mpv_kit_thumb_` 前缀目录扫描）；`:1033-1090` S11 中继机制 + 魔数 + 零残留；`:1131-1135` 损坏输入零 sidecar | **mitigated** |
| T-34-04 | Denial of Service（解码/预生成窗口内存） | high | 四环链全在案：① 34-07 数值门 FAIL（`34-VALIDATION.md` Numeric Acceptance：增量 816,738,304 > 111,149,056，超标停下汇报，未调参重跑）；② D2-R1 修订行（`34-DECISIONS.md:17`，date=2026-12-17，append-only 原 FAIL 保留）；③ worker 钉 `'vd-lavc-threads': '2'`（`thumbnail_engine.dart:767`）；④ 单次重采 PASS（VALIDATION Post-fix：增量 324,915,200 < 413,138,944 = 预算 78.6%，丢帧 0/0，无重跑择优）。辅助钉入：demuxer 32 MiB/10 MiB（`:768-769`）、LRU 64 MiB（`thumbnail_cache.dart:92`）、`maxConcurrent` 默认 1 且下限钳制（`thumbnail_engine.dart:146,152`）、fit-in-box 永不放大 | `thumbnail_test.dart:1487-1493` `vd-lavc-threads=='2'` 读回（checked 11 组）；`thumbnail_cache_test.dart` 33/33（预算/去重/失效）；gates-3408 G2a/G3a rc=0 | **mitigated** |
| T-34-05 | Denial of Service (UI)（异常穿透） | medium | `thumbnail_provider.dart:129-131` `case final MpvThumbnailFailure failure: throw failure;`——**原类型对象**抛入 `MultiFrameImageStreamCompleter` reportError 通道（机制 pin 在类 doc :7-11）；`thumbnail_widget.dart:20,54-58,108` sealed 三态快照，失败态携带 typed reason 渲染，零 builder 注入面 | `thumbnail_video_test.dart:282-310` typed 对象恰一次到 listener、零未捕获异常（测试自然通过即零穿透证明）；`:339+` 三态渲染；`thumbnail_test.dart:1434-1466` dispatch 故障兜底 typed seekFailure 零抛 + 引擎不中毒；真机面：不存在文件 `fileError -13` → typed 显示、应用存活（34-07-SUMMARY:140） | **mitigated** |
| T-34-06 | Elevation of Execution（恶意媒体触发脚本/config 执行） | medium | `core/mpv.dart:112-119` `secureDefaultOptions` 六项（config/load-scripts/ytdl/input-default-bindings/input-vo-keyboard/osc 全 no）；`thumbnail_engine.dart:797-801` worker 唯一构造路径硬编码 `secureDefaults: true`，`_workerOptions` 不含六项中任何键（无覆写路径）；构造不接受调用方选项 | `mpv_test.dart:121-126` 工厂级执行面三项读回（load-scripts=false、config=false、ytdl=null-or-false）；`thumbnail_test.dart:1468-1500` worker §4 读回（含 hwdec=='no'）；`:1092-1135` S12 损坏文件 typed 失败零 sidecar | **mitigated**（注 1） |
| T-34-02(缓存键) | （D3 键面，跨计划核对项） | — | `thumbnail_cache.dart:47-63` 键 = normalized-source \| t \| box；外部可控值（源字符串）仅经 `_normalize`（反斜杠归一 + ./ 剥离）进**键**，键只用作 LRU map/eviction 流身份——零路径/命令落点；临时路径（T-34-03）与 loadfile 参数（T-34-02）均无键参与 | `thumbnail_cache_test.dart` 键面/失效断言 | **mitigated** |
| api 冻结面 | （G4 保护面，核对项） | — | 两 barrel 只增 export（`mpv_kit.dart` +4、`mpv_kit_video.dart` +4，零既有行修改，本审计现场 diff 复核）；新公开 API 全部在 thumbnail 命名空间 | api_freeze_test.dart 在案；gates-3408 `G4-api_freeze rc=0`（2026-12-17） | **mitigated** |

**注 1（诚实披露，非缺口）：** 34-04-PLAN:99 的 Task 1 Test 5 规格逐字只要求 worker 读回 vo/demuxer-max-bytes/hwdec 三项——交付测试（11 项）超出规格；secureDefaults 六项的**工厂级**读回在 mpv_test.dart（执行相关三项），六项在 worker core 上的整体读回无单一测试。缓解本体（硬编码 `secureDefaults: true` + 无覆写路径）在正确边界代码在场，故判定 mitigated；如需纵深，后续可在 worker 读回组追加六项断言（不阻塞）。

---

## Threat Flags 核对

8 个 SUMMARY 的威胁标志声明全部为 None/None-new（34-01:118-120、34-02:111-113、34-03:160、34-04:141-143、34-06:187；34-05/07/08 无该节，以 T-34 合规行替代——34-05-SUMMARY:18,69、34-07-SUMMARY:295-296、34-08-SUMMARY:146-147）。本审计对 17 文件产品 diff 独立复核：新增面全部落在 thumbnail 命名空间（engine/cache/models/compat/provider/widget/image/facade + 测试）、barrel 只增 export、player.dart/models.dart 为 34-02 的 D8 `format` 只增参数（api_freeze 零漂移覆盖）、example 仅 debug_playback_sections.dart 接入。**无 unregistered flag。**

## 判定外事项（非威胁，登记在案的既有 pending）

hosted CI 腿（THMB-01/09）、THMB-09 用户亲验、S13 Linux/macOS parity、dispose_probe_test WINDOWS #16 既有基线——均为验证范围项，已在 34-NYQUIST.md/deferred-items.md 登记，不属威胁模型缓解缺口，不因本判定消除。

---

**Verdict: SECURED** — 7/7 登记威胁 mitigated，threats_open = 0。无 ESCALATE 项。
