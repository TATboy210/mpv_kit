---
phase: 39-subt
status: passed
score: 13/13 requirements verified
verified: 2027-01-02
verified_commit: 1b3531283c00b2610a1842ef96ab789d5b67ea3f
---

# Phase 39 轨道管理与同步导航验收

## 本机 Windows x64

固定 v0.1.10 bundle，真实 libmpv，缺库即失败。15 个 Dart 文件通过格式检查，包级 analyze --fatal-infos 无问题。10 个聚焦套件 113 项全部通过。全套测试 421 项通过，2 项按配置跳过，分别为需要外部格式样本的测试和独立运行的 RSS 长测。

全套测试中的既有 dispose_probe_test 将 I-helper:idle 和 I-helper:busy 两个隔离子进程异常记录为 C5-FINDING。前者触发原生 canary 断言，后者退出码为 1。它们是销毁方案的诊断数据，不计作通过的子进程。X9 探针也记录了既有 orphanLeaked 行为。此阶段没有修改销毁实现。字幕过渡测试在同一进程中正常完成。

| 需求 | 核验依据 |
| --- | --- |
| SUBT-01 | sub_track_api_test、models_test 验证内嵌和外挂轨道、缺键默认值、const 构造。 |
| SUBT-02 | sub_add_flags_test 验证旧调用、同路径复用、标题和语言、显式模式优先级。 |
| SUBT-03 / SUBS-04 | sub_memory_test 用 WAV、无扩展名 SRT 和五个精确时间点，另测中文、emoji、百分号、16 MiB 首行。 |
| SUBT-04 至 SUBT-06 | sub_track_manage_test 的 14 项覆盖移除、主次轨恢复、拒绝错误目标、两种扫描模式。 |
| SUBT-07 / SUBT-08 | api_freeze_test、api_surface_test 和 39-CLEAN-REPORT.md。冻结基线仅新增六项。 |
| SUBT-09 | sub_path_test 覆盖三种特殊路径、重复加载、释放后调用和打开过渡期。跨平台执行结果见下表。 |
| SUBS-01 | sub_delay_spike_test 记录正值延后、跨文件保持、微秒往返。 |
| SUBS-02 / SUBS-03 | sub_navigation_test 区分跳转和调整延迟，验证空闲、无轨、ASS 事件及空档。TICK 交集 3 个，未绑定 sub-text/ass。 |

## 托管验证

[native-verify 第一次执行](https://github.com/TATboy210/mpv_kit/actions/runs/53318364612) 使用开发分支上的上述提交。未向发布分支推送本阶段内容，未修改 CI 或原生代码。

| 平台与执行记录 | Dart 测试 | mpv_kit 行覆盖率 |
| --- | --- | --- |
| [Linux x64](https://github.com/TATboy210/mpv_kit/actions/runs/53318364612/job/165121075291) | 通过 | 89.5% |
| [Linux ARM64](https://github.com/TATboy210/mpv_kit/actions/runs/53318364612/job/165121075046) | 通过 | 89.7% |
| [Windows x64](https://github.com/TATboy210/mpv_kit/actions/runs/53318364612/job/165121075031) | 通过 | 未收集 |
| [Windows ARM64](https://github.com/TATboy210/mpv_kit/actions/runs/53318364612/job/165121074869) | 通过 | 未收集 |
| [macOS ARM64](https://github.com/TATboy210/mpv_kit/actions/runs/53318364612/job/165121074960) | 通过 | 未收集 |

逐项核对五个作业日志，均包含 sub_track_api、sub_track_manage、sub_add_flags、sub_memory、sub_path、sub_navigation 和 sub_cli_alias_hint 七个测试文件。Linux 两项覆盖率均超过 80%。以上实测满足 SUBT-09。CI 使用验证构建，本机使用发布包，两类构建的依赖版本可不同。

补丁漂移、原生 sanitizer 与视频包覆盖率检查均通过。上表只统计实际执行字幕测试的必需平台。工作流另有示例集成测试及仅作记录的 Intel macOS 任务，各自的状态以运行页面为准。
