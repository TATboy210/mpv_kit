---
phase: 39-subt
plan: "04"
status: complete
completed: 2027-01-02
requirements-completed: [SUBT-03, SUBS-04]
---

# 39-04 · 内存字幕和特殊路径

## Gate-1 裁定

2027-01-02 · a-doc-only ·「只记录实测范围，不设 API 硬上限（推荐）」

提交 `c5aa966d`、`7d23ca7a`。用户裁定只写实测范围，不设置 API 硬上限。六档 1 KiB 至 16 MiB 分别见 39-02。最大档测试仅核验首行标记和两条读取路径。仅使用受信输入。

Windows 10 项通过，见本机 evidence/39-04.txt。可 seek WAV 在 1、2.5、4、5.5 秒逐一显示 one 至 four，7 秒为空。中文、emoji、百分号逐字保留。三类本机路径原样读回，复用和重复加载的轨数符合预期。释放后操作返回可处理异常，打开过渡期允许命令成功或受控失败，随后仍可播放。SUBT-09 的跨平台结果统一见 39-VERIFICATION.md。
