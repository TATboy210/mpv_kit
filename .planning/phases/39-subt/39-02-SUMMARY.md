---
phase: 39-subt
plan: "02"
subsystem: testing
status: complete
tags: [libmpv, subtitles, windows]
requires: [39-01]
provides: [subtitle-fixtures, memory-observations, path-observations, delay-observations]
affects: [39-04, 39-05, 39-06, 39-07]
tech-stack:
  added: []
  patterns: [event-driven probes, exact seek]
key-files:
  created:
    - packages/mpv_kit/test/sub_memory_spike_test.dart
    - packages/mpv_kit/test/sub_path_spike_test.dart
    - packages/mpv_kit/test/sub_delay_spike_test.dart
  modified:
    - packages/mpv_kit/test/fixtures/subtitle_probe.dart
key-decisions:
  - "16 MiB 仅为本次观测最大载荷。公开契约留给 39-04。"
duration: 4 min
completed: 2027-01-02
plan_head_before: 4b10d1c2efce052789807e9b45dc18b22c4b0d6f
plan_head_after: 6943f3e2b89a12aa407cc91c8aca1bf79540ae8e
actuals:
  tokens: 4209
  tasks: 3
  commits: 3
---

# Phase 39 Plan 02 · 内存字幕、外挂路径与延迟探针

Windows x64，Dart 3.14.3，固定 v0.1.10 bundle，真实 libmpv，强制缺库失败。载体为 8 秒单声道 WAV，暂停精确跳转后等待 playback-restart。每档运行一次，只断言前提与清场。以下行号均指本机 `evidence/` 目录，证据不入库。

## 实测与交接

- **affcd650 · VERIFIED**，`spike-memory.txt:4–15`。1、64、256 KiB 和 1、4、16 MiB 全部读到外部字幕轨及首行标记。没有验证超出 16 MiB 的行为，也没有逐字验证大载荷的尾部。无扩展名 SRT 自动识别，中文与四字节 emoji、字面量百分号及 `%20` 原样读回。hex 流可加载。与 `native/mpv/stream/stream_memory.c:21–40` 的前缀及复制逻辑一致。39-04 决定文档范围。
- **dc783118 · VERIFIED**，`spike-path.txt:4–11`。空格、中文和百分号三类 Windows 绝对路径均逐字读回并选中。同路径关闭字幕再用 cached 选择，轨数 1 → 1，原 id 被重新选中，原 title/lang 保留。select 与 auto+cached 对照均为 1 → 2，选中新轨。参见 `native/mpv/player/command.c:5671–5687,6747–6785`。两项回复时序观察均在命令返回时看到了新轨和 sid=1，后续投影一致。不能推出事件始终早于命令回复。
- **6943f3e2 · VERIFIED**，`spike-delay.txt:4–9`。+0.5 s 后 0.3 s 无字，1.2 s 和 1.7 s 显示 one，方向为延后。sub-start 前后均读回 0.5。与 `native/mpv/sub/dec_sub.c:109–123` 的时间换算一致。打开 B 再回 A 均保留 +0.5 s，1,234,567 和 −250,000 微秒精确往返。归零后 sub-step 1 将延迟调至约 −0.811 s，播放位置保持 1.199875 s。

## 验证与偏差

- 三个探针文件各 1/1 通过。四个涉及文件分别运行 `dart analyze --fatal-infos` 均无问题。Phase 38 前提 4/4，另五份旧探针和守卫 18/18 通过，见 `39-02-pre-updated.txt` 与 `39-02-regression.txt`。
- 首次预检发现 Directory.createSync 返回 void，改用级联后再验证。首次加载前提失败与修正后的输出均保留。包级分析在并行工作期间曾报告其他计划的代码问题，见 `39-02-pre-analysis.txt` 及 `39-02-analysis.txt`，已交编排者统一复核。
- 添加 1.7 s 观测点以排除时间轴未移动的情况。回复时序先在新播放器上测，避免前一轨滞后的投影。探针只输出载荷长度和匹配结果。
- 由编排者在共享工作树按任务提交。零产品改动以本计划的 `4b10d1c2..6943f3e2` 为准，原计划的 f5cfc7e8 会包含 39-01 的改动。编排者提供的本地索引记录显示 subtitle_probe.dart 14 节点、直接反向边 0、未解析 55。其余平台记录见 39-VERIFICATION.md。

## Self-Check: PASSED

四个测试路径与三个提交均已核实。提交范围只含上述四个文件，`git diff --check 4b10d1c2..6943f3e2` 无输出。
