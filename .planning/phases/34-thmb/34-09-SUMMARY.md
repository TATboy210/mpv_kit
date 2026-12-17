# Phase 34 Fix Cycle 34-09 — Summary（收口简版）

- **Date:** 2026-12-17
- **Input:** 34-REVIEW.md（0C/3H/5M/12L）@ b1ce830
- **Result:** **3 H + 3 M fixed（6/6 指派条目），14 registered deferred（M3、M4、L1–L12）**

## 计数

| 桶 | fixed | deferred |
|----|-------|----------|
| High (H1–H3) | 3 | 0 |
| Medium (M1–M5) | 3 (M1/M2/M5) | 2 (M3/M4) |
| Low (L1–L12) | 0 | 12 |

- H1、H3 按「requires human verification」口径标注（竞态/失效联动逻辑——建议人验复核，详见 34-09-FIXCYCLE.md）；其余 fixed。
- 34-04-SUMMARY:139 的 D3 失实声明的更正记录（append-only）落在 34-09-FIXCYCLE.md「34-04-SUMMARY 失实声明更正记录」节。

## 提交链

```
b1ce830  (34-gates review baseline)
c5231af  fix(34-09): M1 cancel removes the _jobsByKey registration
60dd3b1  fix(34-09): M5 malformed pregenerate items map to seekFailure with parameter-shape detail
a34d5be  fix(34-09): H2 compat relay worker pins vd-lavc-threads=2 via shared mpvPinnedWorkerOptions
1468fe4  fix(34-09): H3 wire the D3 (size,mtime) probe into the production cache; invalidation clears the probe memo
9a5ffcd  fix(34-09): H1 round identity guards after every await (stop included); raced probe faces never memoized
084623e  fix(34-09): M2 facade dispose/parent-close stops own batches; owned engine cancelAll; injected engine untouched
<docs>   docs(34-09): fix cycle complete — 3H/3M fixed, 14 deferred
```

## 套件结果（单跑，本机主 checkout；use_worktrees=false）

- `packages/mpv_kit`: `dart analyze --fatal-infos` clean；`dart test` = **333 passed / 17 skipped / 1 failed**（唯一失败 = dispose_probe_test WINDOWS #16 既有基线，deferred-items 在案，未重跑）；`dart test test/api_freeze_test.dart` = passed。
- `packages/mpv_kit_video`: `flutter analyze --fatal-infos` clean；`flutter test` = **107 passed**。
- TDD：六条全 RED→GREEN；证据 `.gsd/tdd-evidence/34-09/`（red/green run 日志 + record JSON；分类器无 Dart 适配器——语义判定照实披露于各 record）。

## 工件

- `34-09-FIXCYCLE.md`（逐条修法/提交/测试证据 + 34-04 更正记录 + 偏离披露）
- `deferred-items.md`（追加「34-09 fix cycle deferrals」小节：14 条逐项登记 + L5/L12 与本周期修复面的交界注记）
- 本文件。

## 红线复核

未 push；`.github/`、`native/`、`build/`、goldens 零触碰；历史 SUMMARY/VALIDATION 只追加不改写；34-VALIDATION（NOT-VALIDATED）未动；零新增依赖；单次派发本运行内完成。

_Fixer: gsd-code-fixer_
