---
phase: 39-subt
plan: "06"
status: complete
completed: 2027-01-02
requirements-completed: [SUBS-01, SUBS-02, SUBS-03]
---

# 39-06 · 同步、导航与按需文本

## Gate-1 裁定

2027-01-02 · a-enum-result ·「返回枚举，区分已请求、无轨、无播放时间（推荐）」

提交 `dac1fdd6`。根据 [mpv #19084](https://github.com/mpv-player/mpv/issues/19084)、[IINA #4882](https://github.com/iina/iina/issues/4882)、[mpv #13514](https://github.com/mpv-player/mpv/pull/13514) 及 command.c:6390–6438，导航返回请求状态。先检查 time-pos，因为空闲时 sid 可为 auto。无时间、无主轨分别返回 noPlaybackTime、noSubtitleTrack。requested 只表示已请求，解码器或事件不可用时仍可能无位移。

实测正延迟使字幕晚出现，在同一播放器切换文件时保持。seekToSubtitle 前后跳转并等待重启，stepSubtitle 修改延迟而保持位置。对 0、1、−1、100 记录回包，不承诺越界语义。subtitleAssText 在空档归一为 null。

本地守卫输出 `tick-list-size=38 bound-total=37 bound-tick=3 -> sub-text,time-pos,video-params sub-text/ass-bound=false`，与基线相同。未新增高频观察者。
