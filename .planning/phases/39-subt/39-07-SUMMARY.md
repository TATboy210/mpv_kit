---
phase: 39-subt
plan: "07"
status: complete
completed: 2027-01-02
requirements-completed: [SUBT-07, SUBT-08]
---

# 39-07 · 创建选项提醒、文档与接口清理

## Gate-1 裁定

2027-01-02 · b-player-factory ·「在 Player 创建时记录提醒，保留原行为（推荐）」

实现 `dac1fdd6`，英文使用说明 `1b353128`。[mpv #4558](https://github.com/mpv-player/mpv/issues/4558) 涉及运行时加载字幕。结合 options/m_config_frontend.c:361–363,699 以及 options/options.c:561,563,730,732,734,740，区分了 CLI 别名、创建选项和加载命令。

实测创建时 sub-file 与 sub-files-append 均被忽略，sub-files 生效，open 的单文件参数 sub-file 也可用。Player 对六种别名只记录选项名和可用替代名，保留忽略行为。测试覆盖上述两条可用路线及静默忽略的兼容性。README 收录 PGS 每次 seek 后重载的配方和受信输入限制。

见 39-CLEAN-REPORT.md 与 39-VERIFICATION.md。冻结清单只增加六个 Player 成员。多个计划同时修改同一组接口，统一提交实现和对应测试，拆分了两项载荷与路径回归及文档。
