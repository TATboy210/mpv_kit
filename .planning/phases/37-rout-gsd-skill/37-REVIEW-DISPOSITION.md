---
phase: 37
review: 37-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: open
    title: "路由表「调试」行未挂门 2，与条文「每个社区问题或缺陷」及本 Skill「用法」第 3 条自相矛盾"
  - id: IN-01
    severity: info
    disposition: open
    title: "`gsd-code-reviewer（wave:post）` 与本项目实际运行点不符"
  - id: IN-02
    severity: info
    disposition: open
    title: "Mimosa「仅在用户明确要求时运行」与示例行的「Mimosa（提交钩子）」未区分两种机制"
  - id: IN-03
    severity: info
    disposition: open
    title: "Phantom requirement — 门 2 被标到非缺陷任务上"
  - id: IN-04
    severity: info
    disposition: open
    title: "`read_first` 适用范围前后不一"
  - id: IN-05
    severity: info
    disposition: open
    title: "`gsd_run skill-manifest` 未带「同一条 Bash 命令里先定义启动器」的说明"
  - id: IN-06
    severity: info
    disposition: open
    title: "未标注来源的断言配方 `pause == false && core-idle == false`"
  - id: IN-07
    severity: info
    disposition: open
    title: "两处引用卫生问题"
open: 8
total: 8
recorded: 2026-12-27T16:51:42.830Z
---

# Phase 37: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | open | - |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
| IN-04 | info | open | - |
| IN-05 | info | open | - |
| IN-06 | info | open | - |
| IN-07 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
