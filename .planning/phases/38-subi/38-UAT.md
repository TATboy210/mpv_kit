---
status: pending
phase: 38-subi
source: [38-VERIFICATION.md]
started: 2026-12-31T10:31:22Z
updated: 2026-12-31T10:31:22Z
---

> **先读这一段。** 第 1–5 项是**真实窗口里用眼睛看**的项：所有探针都在 `vo=null`（不渲染画面）下运行，只读属性、没有画面证据，所以这几项只能由人看。样本在 `D:\mpv_kit-uat\`（说明见该目录的 `README.md`）。第 6 项请你确认编排者的记录；第 7 项已由编排者在本机实测通过。看完后把每一项的结论告诉编排者（「1、2、3 通过」或「第 5 项接受为 override」之类的话即可），编排者负责把 `result:` 落成 `pass` / `fail`。

## Current Test

number: 1
name: 真实窗口：字幕组特效字幕的保真度
awaiting: 用户

## Tests

### 1. 真实窗口：字幕组特效字幕的保真度
test: 用播放器打开 `D:\mpv_kit-uat\carrier_720p.mkv`，加载外挂字幕 `effects.ass`，从头播放到结尾。
expected: 四句字幕都出现：第 1 句淡入淡出 + 轻微模糊 + 描边；第 2 句从左向右移动，并与第 1 句同屏；第 3 句放大并变色；第 4 句明显模糊。字体不出现方块 / 缺字，没有整句消失。
result: pending
verdict_by: 用户（真实窗口）

### 2. 真实窗口：WebVTT 的样式级与元数据
test: (a) `carrier_720p.mkv` + 外挂 `metadata.vtt`；(b) 直接打开 `embedded_vtt.mkv` 并在两条内嵌轨之间切换。
expected: 两条字幕文本正确（`Cue one text` / `Cue two text`）；`::cue { color: yellow; }` 生效（文字是黄色）；画面上**不出现** NOTE 块的那句话，也不出现 `::cue` / `STYLE` 这类样式源码。
result: pending
verdict_by: 用户（真实窗口）

### 3. 真实窗口：重模糊 ASS 的观感
test: `carrier_720p.mkv` + 外挂 `blur_heavy.ass`（20 行重叠、`\blur12`–`\blur31`）。
expected: 画面上出现多条带模糊边缘的字幕，模糊程度随 `\blur` 数值变化；没有崩溃、卡死或整屏空白。（内存量级不在本项：本阶段只在 160x90 下量过，真实尺寸归 Phase 41。）
result: pending
verdict_by: 用户（真实窗口）

### 4. 真实窗口：#18676 现象（PGS 拖动后字幕不显示）
test: `carrier_720p.mkv` + 外挂 `D:\mpv_kit-uat\sub.sup`（PGS 位图字幕样本）。先正常播放到 2 秒处确认有字幕，然后拖动进度条到 4 秒处。
expected: 拖到 4 秒处时字幕**不显示**（这是 mpv 0.42.0 的已知问题 #18676，探针已在属性层证实）；拖回 2 秒处字幕恢复显示。文档配方「每次拖动后重载字幕」由 Phase 39 的 `reloadSubtitle` 落地，App 侧目前没有入口，本项只看现象。
result: pending
verdict_by: 用户（真实窗口）

### 5. 真实窗口：内嵌字幕轨的显示（#19022 家族）
test: 打开 `embedded_ass.mkv`（内嵌 ASS 轨），以及 `carrier_720p.mkv` + 外挂 `effects.ass`，各播放一遍。
expected: 内嵌轨与外挂轨都能正常显示，同屏多行不丢行。**说明**：#19022 的现象是「改了重建字幕轨的选项之后同屏重叠事件丢失」，需要改 mpv 选项，App 侧现在没有入口；探针已证实「内嵌轨命中 / 外挂轨不复现 / 轻推 seek 可恢复」。如果你认为这一项现在无法在真实窗口里看全，可以明确说「接受为 override」，编排者会按你的原话记进 `38-VERIFICATION.md` 的 overrides。
result: pending
verdict_by: 用户（真实窗口，或 override）

### 6. 确认：11 条判断层禁令的执行器行为面
test: 编排者提供记录，请你确认。
expected: 执行器没有运行 `gh` / curl / ffmpeg / 第三方脚本；没有推送、打 tag、建 / 切分支；没有编辑 ROADMAP.md / REQUIREMENTS.md / STATE.md；没有对 PotPlayer 做逆向。依据：各计划派发提示词的禁令 + 六份 SUMMARY 的偏差表与自检 + 38-06 的六道收尾守护门（分支未变、HEAD 无 tag、提交范围在允许清单内、宿主文件零提交、证据目录零提交、零补丁 / 零 vendored 改动，全部 exit 0）+ 四轮推送都由用户明确裁定。
result: pending
verdict_by: 用户（确认编排者记录）

### 7. 缺库时失败而不是跳过（`MPV_KIT_REQUIRE_LIBMPV=1`）——编排者本机实测
test: `cd packages/mpv_kit && MPV_KIT_LIBMPV_PATH='D:\nonexistent\libmpv-2.dll' MPV_KIT_REQUIRE_LIBMPV=1 dart test test/sub_probe_precondition_test.dart`（对照：去掉 `MPV_KIT_REQUIRE_LIBMPV`）。
expected: 设了变量 → 测试失败（退出码 1）；不设 → 全部跳过（退出码 0）。
result: pass
verdict_by: 编排者本机实测（2026-12-31）
evidence:
  - 设了变量：`Failed to load "test/sub_probe_precondition_test.dart": Bad state: libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not be loaded — set MPV_KIT_LIBMPV_PATH (see README)`；`00:00 +0 -1: Some tests failed.`；退出码 1。
  - 不设：`Skip: libmpv not available` ×4；`00:00 +0 ~4: All tests skipped.`；退出码 0。
  - 原始输出：`.planning/tmp/p38/g1-require.txt`、`.planning/tmp/p38/g1-norequire.txt`（不入库）。
  - 局限：这只证明机制有效；`native-verify.yml` 三条 Dart 测试步骤带上这个变量之后的**绿路径**仍要等下一次 CI 才算验证过（`d294bd1` 晚于第 4 轮的 head）。

## Summary

total: 7
passed: 1
issues: 0
pending: 6
skipped: 0

## Gaps

- 第 1–5 项需要真实窗口；第 6 项需要用户确认。第 5 项若无法在真实窗口看全，可由用户明确接受为 override。
- 已知、不在本次验收范围内的项：#19050 播放中 / 内嵌变体未探（Phase 40）；P8 真实尺寸与 DirectWrite 句柄随访（Phase 41）；macOS(libSystem) / Windows(UCRT) 的 sanitizer 段无记录点（U7）；Intel macOS 腿的 Homebrew 环境问题（用户裁定不改工作流）。
