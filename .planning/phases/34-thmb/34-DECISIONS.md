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
- DECISION D2-R1（D2 的带日期修订——34-07 数值验收 FAIL 的裁定收口，按本文件头部修订规则追加，原行不改）：worker_pins_vd-lavc-threads=2(MpvWorkerFetchAdapter._workerOptions, 34-08) budget_model_gains_decoder_term worst_case_attributable_peak_increment=111149056+301989888=413138944B decoder_term=288MiB(301989888B) absolute_250MB_gate_rescoped=per-core-attributable-reading | 依据：(a) 用户委托逐字「只要能够全面高效的解决即可，你推荐哪个」→ 编排器按全面/高效准则选定方案A（钉 threads + 修订预算 + 单次重采）；(b) 34-07 根因阶梯（2026-12-13）：mpv 默认 threads=0 → av_cpu_count()+1 封顶 16（av_common.c mp_set_avcodec_threads），4K HEVC Main10 软解一行 ≈ +711–745 MB；threads=2 ≈ +219–233 MB（4K 回合 +~17%、360p 无惩罚），是唯一塞进原 250 MB 单核门意图的钉入值；(c) 原 D2 预算只含主动声明缓冲，解码工作集（分辨率×位深×线程数+参考帧）不在模型内——即使 threads=1 一行 4K Main10 仍 +242016256 B（2.18×）；解码项 = 288 MiB（锚点：threads=1 最坏实测单行增量 242016256 B + ~25% 滞留/瞬态余量）；(d) 进程级 250 MB 不可达（worker-only 360p-only 进程地板 ≈260 MB = Dart 运行时 + libmpv 平台项，非核归因），门改按单核可归因增量读。重采：修复后验收对单次采集一次，对修订预算判定（34-08）；2026-12-13 的 FAIL 记录保留为历史。 | date=2026-12-17
- DECISION D3: cache-key=normalized-source|t=<resolved-time-ms>|box=<maxW>x<maxH> invalidation=local-file-size+mtime excludes=MpvPlaylistEntry.id(ruling-2026-12-04) non-file-uri=no-invalidation(documented) | 理由：X6 三案归一；id 不透明且仅实例内有效（裁定）。 | date=2026-12-13
- DECISION D4: black-frame-detection=none avoidance=default-percent-position(D1) failure=typed-failure reserved=threshold-field(AF-06-v2+) | 理由：v0.1.10 只做「默认比例避开 + 失败态」，不做首帧非黑选帧。 | date=2026-12-13
- DECISION D5: engine-class=ThumbnailEngine(mpv_kit) convenience-class=MpvThumbnails(mpv_kit_video) compat-class=MpvThumbnailCompat(mpv_kit) | 理由：RESEARCH §Architecture Patterns 与 FEATURES 命名统一（D5 两案中 ARCHITECTURE 案）。 | date=2026-12-13
- DECISION D6: worker-host=single-resident-headless-core creation=lazy idle-self-destruct=timer-30s(injectable, zero=disabled) pool=lazy-per-slot-only-if-maxConcurrent>1 ruling=no-static-singleton(2026-12-04) | 理由：并发默认 1 天然串行；idle Timer 是机会性内存回收、不参与任何正确性等待（S5 无轮询纪律不适用于机会性回收）。 | date=2026-12-13
- DECISION D7: mode-B-seek-reuse=not-implemented-this-phase spike=S2c-recorded-only(enable-only-if-S2c-reliable-all-platforms-AND-mode-A-inadequate) | 理由：mode-A 结构性无 stale-frame 窗口、是完备回退；S2c 结论落记录行供后续阶段重评。 | date=2026-12-13
- DECISION D8: screenshot-format-param=enum MpvScreenshotFormat{bgr0,bgra,rgba,rgba64} default=current-behavior(video-flag,bgr0) placement=player/models.dart owner=34-02 additivity=optional-named-param-zero-drift | 理由：参数表词汇逐字 command.c:7893-7897；只增不破（THMB-10）。 | date=2026-12-13
- DECISION D9: failure-reason-enum=audioOnly|noVideoTrack|unsupportedContent|networkStream|seekFailure|corruptOrDrm|timeout|cancelled|disposed classification=no-video-track-plus-audio=audioOnly; no-video-track-no-audio=noVideoTrack; video-track-duration-le-0=unsupportedContent; non-file-scheme=networkStream(pre-load-reject); loadfile/seek-fail=seekFailure; unreadable-or-drm=corruptOrDrm | 理由：六类失败源 + 三类生命周期（null-vs-typed 学习映射，34-RESEARCH §6）。 | date=2026-12-13
- DECISION D10: compat-signature=thumbnailData({required String video, int? maxWidth, int? maxHeight, int timeMs=1000, int quality=85, ThumbnailFormat format=ThumbnailFormat.jpeg}) -> Future<Uint8List?> never-throws null-on-failure holder=instance-owned-engine(no-static-singleton) class=MpvThumbnailCompat owner=34-05 | 理由：签名近似 + 语义等同（steering P0 验收栏，机械替换落点）。 | date=2026-12-13
- DECISION D11: out-of-range-clamp=t=min(timeMs, duration-500ms) epsilon=500ms absorbed-by=engine(app-zero-branches) duration-source=probe-round-properties verdict=independent-of-S10-result | 理由：A9 机制链 + S10 实测记录并行；ε 半秒覆盖末帧半帧窗口。 | date=2026-12-13

### B. spike 追加行（34-01 执行期落盘，2026-12-13；行形制同 §A，后续计划只读引用）

- DECISION D12: mode-A-form=loadfile(replace)+file-local-start+pinned-pause+PLAYBACK_RESTART-readiness vf-ordering=set-before-loadfile(runtime-vf-after-restart-does-not-refilter-held-frame) variant-b=frames1+keep-open+RESTART(latency-parity-14-16ms, plane-equal-per-t, endfile-suppressed-by-keep-open-2-events-were-replacement-stops) | 依据：S2a 双变体 t∈{1,2,3} time-pos 精确 + 跨变体全平面字节等价 + 耗时记录（thmb-s2a-1 行）；pause 变体在就绪时刻无 EOF/推进状态机，为引擎默认形态（D6 常驻 core 每回合） | date=2026-12-13
- DECISION D13: S2c-verdict=mode-B-not-enabled(lavfi-matrix-seeks-unreliable: rate1-lands-eof-pos-3.0-with-stale-vo-frame, rate30-off-target-1.0-lands-1.6, t1-hits=stale-frame-coincidence; real-seekable-file-lands-exact-0.2/0.4/0.2) | 依据：thmb-s2c-1 记录行（命中率/落点/real-file 对照，记录-not-断言）；D7 本阶段不实现维持，mode-A 为完备默认；mode-B 帧身份在 lavfi 矩阵上不可验证——后续重评需真实 seekable 媒体 | date=2026-12-13
- DECISION D14: S1-verdict=main-branch(vf=scale-reaches-screenshot-raw-under-vo-null: 160x90-measured, fallback-branch-not-taken) | 依据：thmb-spike-1 S1 行 + 34-RESEARCH §1.2 机制链（software fallback → vo_get_current_frame = vf 链后帧）；回退分支（全尺寸 + instantiateCodec target）不触发，S9 按分支条件跳过（skipped-by-verdict） | date=2026-12-13
- DECISION D15: SC1-closure=S1:main-branch-160x90 S2a:dual-variant-match S2c:recorded-mode-B-not-enabled S3:alpha-230400/230400-at-0xFF S4:stride-always-positive(2560/1472/2560>=w*4) S5:reference-isolation-enforced S6:w-h-swapped-360x640-upright S7:drift-0+range-endpoints-pinned(black-0/16,white-235/255) S8:rgba-available S9:skipped-by-verdict S10:out-of-range-mpv-lands-last-frame-restart+clamp-absorbed(2.5-lands-3.0) S11:runtime-quality-writable+jpeg-magic+zero-residue S12:typed-endfile-error-zero-throw | 依据：thumbnail_test.dart 一次全绿 2026-12-13（S13 parity 属 34-05，本计划不含） | date=2026-12-13

**实测注记（附录，非裁定行）：** lavfi 合成矩阵的 duration 属性在 FILE_LOADED 读 1.0、RESTART 后读 3.0（真实容器读真值——WAV 4.0，S2c 行）；D11 的 duration 预读路径在真实文件上可靠，lavfi 数值仅作合成源注记。

### C. 收口裁定（34-gates，2026-12-17→18 过夜窗口）

- RULING (delegated, push-gate tip): 推送 `feat/mpv-master-upgrade` 至 origin（fast-forward，fe8b0c0..HEAD；含 34-01..09 全部工件 + WINDOWS #15 workflow 修复 bfdb72a + 三门禁/verifier 工件）——单次派发，推送后 CI attempt 1 判定不重跑 | 依据：用户过夜委托逐字「自动推进任务，我睡觉去了」（2026-12-17→18 窗口，同 12-13 窗口条款：编排器可代批推送门 tip，红线不变——禁 force-push、禁 pub.dev、本地红即停） | date=2026-12-18

- RULING (user 2026-12-18): 「解决当前问题清单里的问题，看看社区里有没有人反馈相关问题，看看社区有没有提出解决问题的方法」——按晨报建议清单执行：(a) `phase complete` 批准（P33 先例 + windows 双腿已绿 + hosted 数据点在案）；(b) S13 机器面按「记录不门禁」收口（社区定性 = WTS_E_FAILEDEXTRACTION 官方码，引擎直接解码即正解）；(c) hosted 三红形态的社区对照修复授权（apt 源防护 / intel record-only / path-3 Duration.zero）+ 新授权周期验证派发 | date=2026-12-18
