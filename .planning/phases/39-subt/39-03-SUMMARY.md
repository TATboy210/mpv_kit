---
phase: 39-subt
plan: "03"
status: complete
completed: 2027-01-02
requirements-completed: [SUBT-04, SUBT-05, SUBT-06]
---

# 39-03 · 移除、重载与扫描

提交 `dac1fdd6`。removeSubtitle 在实时轨道表里校验外部轨后同步移除。rescanExternalFiles 默认传 keep-selection，调用方可显式选择 reselect。

[mpv #16580](https://github.com/mpv-player/mpv/issues/16580) 和 Phase 38 的复现说明 sub-reload 可能改变主次轨。首次回归发现实际 sid 已是 3 时 options/sid 仍为 2，直接写 2 不生效。现在先核对播放条目和文件名，必要时将选项与实时轨对齐，再按主、次顺序恢复。重名取最后一条匹配轨。id 可复用，标题可能回退到文件名。重载期间调用方需串行处理选轨和换片。

真实库 14 项通过，包括未选中轨、禁用状态、主次轨先后重载、重复路径、内嵌轨拒绝、两种扫描模式。证据在本机 evidence/39-03-restore.txt 和 39-03-aligned.txt。
