---
phase: 37
review: 37-REVIEW.md
titles: json
findings:
  - id: IN-08
    severity: info
    disposition: fixed
    title: "路由表「门」列与门 2 的显式外推不一致（行 33 / 35 / 36 / 39 对比行 79、146、149）"
  - id: IN-09
    severity: info
    disposition: fixed
    title: "证据清单未覆盖若干无标签事实"
  - id: IN-10
    severity: info
    disposition: fixed
    title: "路由行「内存 / 性能测量」的工具列只有指标、没有工具，且未标 UNVERIFIED"
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "路由表「调试」行未挂门 2，与条文「每个社区问题或缺陷」及本 Skill「用法」第 3 条自相矛盾"
  - id: IN-01
    severity: info
    disposition: fixed
    title: "`gsd-code-reviewer（wave:post）` 与本项目实际运行点不符"
  - id: IN-02
    severity: info
    disposition: fixed
    title: "Mimosa「仅在用户明确要求时运行」与示例行的「Mimosa（提交钩子）」未区分两种机制"
  - id: IN-03
    severity: info
    disposition: fixed
    title: "Phantom requirement — 门 2 被标到非缺陷任务上"
  - id: IN-04
    severity: info
    disposition: fixed
    title: "`read_first` 适用范围前后不一"
  - id: IN-05
    severity: info
    disposition: fixed
    title: "`gsd_run skill-manifest` 未带「同一条 Bash 命令里先定义启动器」的说明"
  - id: IN-06
    severity: info
    disposition: fixed
    title: "未标注来源的断言配方 `pause == false && core-idle == false`"
  - id: IN-07
    severity: info
    disposition: fixed
    title: "两处引用卫生问题"
open: 0
total: 11
recorded: 2026-12-27T17:50:01.412Z
hand_edited: "2026-12-28 IN-08 / IN-09 / IN-10 open → fixed（修订轮次 2，正本提交 6fd7846，详见 37-REVIEW-FIX.md 文末）"
---

# Phase 37: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| IN-08 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-09 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-10 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| WR-01 | warning | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-01 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-02 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-03 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-04 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-05 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-06 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |
| IN-07 | info | fixed | 37-REVIEW-FIX.md (not in the current review) |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
