# Phase 34 决策记录（34-DECISIONS）

**用途：** 本文件是 Phase 34 唯一认可的阶段级决策来源。后续计划的验证门从 `- DECISION D<n>:` 标记行动态提取依据（行首标记逐字消费，不硬编码进代码或测试）；阶段内各计划的分支判断、升级裁定与数据边界都以本文件的标记行为准——除本文件外，任何计划不得把会话内口头结论当作裁定依据。

**消费方式：**

- 34-01 写入 §A（D1..D11 planner 定稿）与 spike 追加行（mode-A 形态、S2c 裁决、S1 主/回退分支结论、SC1 收口索引）；
- 34-03 起只读引用（验证门从 `- DECISION D<n>:` 标记行提取依据，不硬编码）；
- 执行期若需修订决策：追加带日期的修订行，不改写旧行（审计 trail 保持单调）。

---

## A. planner 定稿——D1..D11（34-RESEARCH §Decisions Needed 全部标注 planner 裁定，2026-12-13 定稿）

- DECISION D1: default-time-position=percent-10pct syntax=--start=10% resolver=mpv-native fallback=duration-preread-absolute-seconds(A7-fail-path) compat-facade-default=timeMs-1000(D11-dual-defaults) | 理由：ffmpegthumbnailer 10% 主源（34-RESEARCH §6 #5）；0 秒黑帧由比例默认避开（D4）；百分比由 mpv 解析，失败回退 Dart 侧读 duration 算绝对秒（引擎本就持有 duration 面）。 | date=2026-12-13
- DECISION D2: cache-lru-budget-bytes=67108864 demuxer-max-bytes=33554432 demuxer-max-back-bytes=10485760 finalize=windows-numeric-acceptance-may-adjust(34-07-records) | 理由：研究建议初值（64 MiB LRU / 32 MiB demuxer）；并发默认 1（X5 裁定不重开）；250 MB Working Set 门禁由 34-07 数值验收回填定稿。 | date=2026-12-13
- DECISION D3: cache-key=normalized-source|t=<resolved-time-ms>|box=<maxW>x<maxH> invalidation=local-file-size+mtime excludes=MpvPlaylistEntry.id(ruling-2026-12-04) non-file-uri=no-invalidation(documented) | 理由：X6 三案归一；id 不透明且仅实例内有效（裁定）。 | date=2026-12-13
- DECISION D4: black-frame-detection=none avoidance=default-percent-position(D1) failure=typed-failure reserved=threshold-field(AF-06-v2+) | 理由：v0.1.10 只做「默认比例避开 + 失败态」，不做首帧非黑选帧。 | date=2026-12-13
- DECISION D5: engine-class=ThumbnailEngine(mpv_kit) convenience-class=MpvThumbnails(mpv_kit_video) compat-class=MpvThumbnailCompat(mpv_kit) | 理由：RESEARCH §Architecture Patterns 与 FEATURES 命名统一（D5 两案中 ARCHITECTURE 案）。 | date=2026-12-13
- DECISION D6: worker-host=single-resident-headless-core creation=lazy idle-self-destruct=timer-30s(injectable, zero=disabled) pool=lazy-per-slot-only-if-maxConcurrent>1 ruling=no-static-singleton(2026-12-04) | 理由：并发默认 1 天然串行；idle Timer 是机会性内存回收、不参与任何正确性等待（S5 无轮询纪律不适用于机会性回收）。 | date=2026-12-13
- DECISION D7: mode-B-seek-reuse=not-implemented-this-phase spike=S2c-recorded-only(enable-only-if-S2c-reliable-all-platforms-AND-mode-A-inadequate) | 理由：mode-A 结构性无 stale-frame 窗口、是完备回退；S2c 结论落记录行供后续阶段重评。 | date=2026-12-13
- DECISION D8: screenshot-format-param=enum MpvScreenshotFormat{bgr0,bgra,rgba,rgba64} default=current-behavior(video-flag,bgr0) placement=player/models.dart owner=34-02 additivity=optional-named-param-zero-drift | 理由：参数表词汇逐字 command.c:7893-7897；只增不破（THMB-10）。 | date=2026-12-13
- DECISION D9: failure-reason-enum=audioOnly|noVideoTrack|unsupportedContent|networkStream|seekFailure|corruptOrDrm|timeout|cancelled|disposed classification=no-video-track-plus-audio=audioOnly; no-video-track-no-audio=noVideoTrack; video-track-duration-le-0=unsupportedContent; non-file-scheme=networkStream(pre-load-reject); loadfile/seek-fail=seekFailure; unreadable-or-drm=corruptOrDrm | 理由：六类失败源 + 三类生命周期（null-vs-typed 学习映射，34-RESEARCH §6）。 | date=2026-12-13
- DECISION D10: compat-signature=thumbnailData({required String video, int? maxWidth, int? maxHeight, int timeMs=1000, int quality=85, ThumbnailFormat format=ThumbnailFormat.jpeg}) -> Future<Uint8List?> never-throws null-on-failure holder=instance-owned-engine(no-static-singleton) class=MpvThumbnailCompat owner=34-05 | 理由：签名近似 + 语义等同（steering P0 验收栏，机械替换落点）。 | date=2026-12-13
- DECISION D11: out-of-range-clamp=t=min(timeMs, duration-500ms) epsilon=500ms absorbed-by=engine(app-zero-branches) duration-source=probe-round-properties verdict=independent-of-S10-result | 理由：A9 机制链 + S10 实测记录并行；ε 半秒覆盖末帧半帧窗口。 | date=2026-12-13
