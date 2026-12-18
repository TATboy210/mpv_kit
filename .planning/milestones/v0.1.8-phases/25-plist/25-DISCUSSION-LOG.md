# Phase 25: PLIST 播放列表 API - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.

**Date:** 2026-12-01
**Phase:** 25-plist
**Areas discussed:** open() 语义, 其余四项确认

---

## open() 语义（PLIST-02）

| Option | Description | Selected |
|--------|-------------|----------|
| A 保持 replace | 现状不动，--autocreate-playlist 自助用法入文档；零新 API 面 | ✓ |
| B 暴露参数 | open 加参数或新增 openAuto | |
| C 改默认 | 破坏现有行为 | |

**User's choice:** A 保持 replace
**Notes:** "不暴露"理由（autocreate 是 mpv 既有选项、下游经 options 面可自启）写入 PLIST-02 决策记录

---

## 其余四项

| Option | Description | Selected |
|--------|-------------|----------|
| 按既定确认 | insert/removeById/元数据/文档按已批准需求定义执行 | ✓ |
| 再聊别的 | 深入其他细节 | |

**User's choice:** 按既定确认
**Notes:** duration 属性缺失诚实为空（mpv playlist/N 无 duration 字段的事实）已随 D-03 记录

---

## Claude's Discretion

- 方法签名与文件放置、事件流实现机制、竞态注入方式、文档落点、测试编排

## Deferred Ideas

- 7 条渲染域遗留 todo 不折（噪音）；无新增 deferred
