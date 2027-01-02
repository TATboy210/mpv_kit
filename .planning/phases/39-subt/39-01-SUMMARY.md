---
phase: 39-subt
plan: "01"
status: complete
completed: 2027-01-02
requirements-completed: [SUBT-01]
---

# 39-01 · 轨道字段和外挂元数据

提交 `e5500147`、`4b10d1c2`。MpvTrack 的命名字段 forced、image、externalFilename 在缺键时分别为 false、false、null。保留 const 构造与 raw。addSubtitle 只传语言时用空标题占位。

实测固定库给 plain.srt 自动推断标题，修正了初版测试预期，见 native/mpv/player/loadfile.c:1040–1050。轨道、模型和公开接口联测通过 73 项，原始记录保存在本机 evidence/39-01-title.txt。

## 改动前的影响面

仓库图服务没有注册本项目，使用本机只读图索引。分析基线现对应 `f5cfc7e8`。player.dart 的直接反向引用涉及 core/handle_lease.dart。models.dart 涉及 thumbnail_models.dart、thumbnail_engine.dart、thumbnail_compat.dart 和 thumbnail_cache_test.dart。测试文件未发现直接反向调用。player、models、models_test、subtitle_probe、api_freeze 各有 110、30、589、55、15 条未解析出边，故以包级分析和真实库回归补充图索引。
