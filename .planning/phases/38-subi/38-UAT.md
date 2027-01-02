---
status: complete
phase: 38-subi
source: [38-VERIFICATION.md]
started: 2026-12-31T10:31:22Z
updated: 2027-01-02T10:14:00Z
---

> 2027-01-02 用户裁定第 1–5 项「接受实测结果及已知限制，收尾」，第 6 项「接受记录，第 6 项通过」。以下保留原预期和实测差异。第 2、4 项按用户接受的限制结案，未宣称播放器已修复。第 7 项沿用 2026-12-31 本机对照。
>
> 路由：真实 bundle 测试与文档收尾 → mpv-kit-task-router → 编排者使用本机 libmpv 客户端、Dart SDK、Git 和 GSD 验证摘要。无 packages/ 改动。Windows x64，pin v0.1.10，mpv 0.42.0 + FFmpeg 8.1.3，gpu-next / D3D11，960×540。通过 `screenshot-to-file … window` 采集窗口输出，结合轨道属性逐帧核对。跳转用暂停态 absolute+exact，等待 playback-restart。未覆盖 Flutter 界面手势或纹理合成。
>
> 本机证据（不入库）在 `build/p38-uat/`，含 `index.html`、31 张 PNG、`run.txt`、`extra.txt`、`guards.json` 和 `dart-sdk.txt`。样本来自 `D:\mpv_kit-uat\`，内嵌 SRT 来自仓库。PGS 及两份内嵌 MKV 的 SHA-256 与仓库样本说明一致。

## Current Test

number: 7
name: 全部 7 项已裁定，已接受的限制见第 2、4、5 项
awaiting: none

## Tests

### 1. 真实窗口：字幕组特效字幕的保真度
test: 用播放器打开 `D:\mpv_kit-uat\carrier_720p.mkv`，加载外挂字幕 `effects.ass`，从头播放到结尾。
expected: 四句字幕都出现：第 1 句淡入淡出 + 轻微模糊 + 描边；第 2 句从左向右移动，并与第 1 句同屏；第 3 句放大并变色；第 4 句明显模糊。字体不出现方块 / 缺字，没有整句消失。
result: pass
verdict_by: 用户（2027-01-02，接受实测结果及已知限制）
evidence: VERIFIED · run.txt:1–10，1-*.png。第一句淡入、描边、淡出可见。第二句从左侧部分出画移至完整同屏，未见缺字方框。第三句由小变大，始终红色。effects.ass 第三句仅对缩放做时间插值，颜色为固定红色，原预期中的动态变色不适用。第四句有明显模糊。

### 2. 真实窗口：WebVTT 的样式级与元数据
test: (a) `carrier_720p.mkv` + 外挂 `metadata.vtt`；(b) 直接打开 `embedded_vtt.mkv` 并在两条内嵌轨之间切换。
expected: 两条字幕文本正确（`Cue one text` / `Cue two text`）；`::cue { color: yellow; }` 生效（文字是黄色）；画面上**不出现** NOTE 块的那句话，也不出现 `::cue` / `STYLE` 这类样式源码。
result: pass
verdict_by: 用户（2027-01-02，接受实测结果及已知限制）
evidence: VERIFIED · run.txt:11–17，2-*.png。两条外挂正文正确，内嵌轨 1 → 2 → 1 分别显示 VTT1、VTT2、VTT1，未见 NOTE、STYLE 或 cue id 泄漏。外挂指定的黄色以及内嵌两轨的黄、青色均未呈现，实见白字。字体差异未证实。用户接受样式偏差，保留为已知限制。

### 3. 真实窗口：重模糊 ASS 的观感
test: `carrier_720p.mkv` + 外挂 `blur_heavy.ass`（20 行重叠、`\blur12`–`\blur31`）。
expected: 画面上出现多条带模糊边缘的字幕，模糊程度随 `\blur` 数值变化；没有崩溃、卡死或整屏空白。（内存量级不在本项：本阶段只在 160x90 下量过，真实尺寸归 Phase 41。）
result: pass
verdict_by: 用户（2027-01-02，接受实测结果及已知限制）
evidence: VERIFIED · run.txt:18–20，3-stack.png / 3-after.png。1.0 s 属性含 20 行，窗口内可见 01–09 和不同宽度的模糊边缘。2.5 s 已正常清屏并继续播放，无崩溃、卡死或空白。未对画外各行或 Phase 41 内存作判定。

### 4. 真实窗口：#18676 现象（PGS 拖动后字幕不显示）
test: `carrier_720p.mkv` + 外挂 `D:\mpv_kit-uat\sub.sup`（PGS 位图字幕样本）。先正常播放到 2 秒处确认有字幕，然后拖动进度条到 4 秒处。
expected: 拖到 4 秒处时字幕**不显示**（这是 mpv 0.42.0 的已知问题 #18676，探针已在属性层证实）；拖回 2 秒处字幕恢复显示。文档配方「每次拖动后重载字幕」由 Phase 39 的 `reloadSubtitle` 落地，App 侧目前没有入口，本项只看现象。
result: pass
verdict_by: 用户（2027-01-02，接受实测结果及已知限制）
evidence: VERIFIED · run.txt:21–25，extra.txt:1–6，4-*.png。2.3 s 顺播可见蓝底白框，跳到 4 s 后消失，回到 2 s 再播放到 2.5 s 仍未恢复。原预期的回跳恢复不成立。另以 20 s 灰底 Y4M 覆盖完整时间轴，4 s 与 14.5 s 均先读空，分别 sub-reload 后位图恢复，sub-start 回到 2 s / 14 s。用户接受每次跳转后重载的限制。

### 5. 真实窗口：内嵌字幕轨的显示（#19022 家族）
test: 打开 `embedded_ass.mkv`（内嵌 ASS 轨），以及 `carrier_720p.mkv` + 外挂 `effects.ass`，各播放一遍。
expected: 内嵌轨与外挂轨都能正常显示，同屏多行不丢行。**说明**：#19022 的现象是「改了重建字幕轨的选项之后同屏重叠事件丢失」，需要改 mpv 选项，App 侧现在没有入口；探针已证实「内嵌轨命中 / 外挂轨不复现 / 轻推 seek 可恢复」。如果你认为这一项现在无法在真实窗口里看全，可以明确说「接受为 override」，编排者会按你的原话记进 `38-VERIFICATION.md` 的 overrides。
result: pass
verdict_by: 用户（2027-01-02，接受实测结果及已知限制）
evidence: VERIFIED · run.txt:4–5、26–29，extra.txt:7–10，5-*.png。外挂同屏两句正常。内嵌 ASS / SRT 在 3 s 均有三行，暂停改 sub-ass-override 从 scale 到 force 后仅剩 C，精确跳到 3.01 s 再回 3 s 恢复三行。画面从上到下 C/B/A 变为 B/A/C，ASS 字号随覆盖模式变化。已验证内容恢复，未承诺原顺序或样式完全恢复。

### 6. 确认：11 条判断层禁令的执行器行为面
test: 编排者提供记录，请你确认。
expected: 执行器没有运行 `gh` / curl / ffmpeg / 第三方脚本；没有推送、打 tag、建 / 切分支；没有编辑 ROADMAP.md / REQUIREMENTS.md / STATE.md；没有对 PotPlayer 做逆向。依据：各计划派发提示词的禁令 + 六份 SUMMARY 的偏差表与自检 + 38-06 的六道收尾守护门（分支未变、HEAD 无 tag、提交范围在允许清单内、宿主文件零提交、证据目录零提交、零补丁 / 零 vendored 改动，全部 exit 0）+ 四轮推送都由用户明确裁定。
result: pass
verdict_by: 用户（2027-01-02，接受记录）
evidence: VERIFIED · 38-06-SUMMARY.md:441–446，guards.json:1–9。重新核对 37d7f15..4ad7dbb，分支符合、HEAD 无 tag，允许清单外、宿主文件、证据目录和原生补丁及 vendored 改动均为空。历史命令的行为面由用户接受现有记录，Git 仅能佐证可观察结果。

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
passed: 7
issues: 0
pending: 0
skipped: 0

## Gaps

- 无待裁定项。第 2、4 项保留原预期差异，第 5 项记录恢复后行序变化。后续文档和样式策略见 38-CONCLUSIONS.md。
- 已知、不在本次验收范围内的项：#19050 播放中 / 内嵌变体未探（Phase 40）；P8 真实尺寸与 DirectWrite 句柄随访（Phase 41）；macOS(libSystem) / Windows(UCRT) 的 sanitizer 段无记录点（U7）；Intel macOS 腿的 Homebrew 环境问题（用户裁定不改工作流）。
