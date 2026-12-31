---
phase: 38
review: 38-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "`tools/sub_lines_probe.c` 丢弃了文件头自称「required」的 `keep-open=yes` 等五个选项写入的返回值"
  - id: WR-02
    severity: warning
    disposition: fixed
    title: "新加的 record-only 步骤没有任何墙钟上界，探针挂死时 `SUBLINES-PROBE exit=$rc` 永远不会被记录"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "`openAndWaitRestart` / `seekAndWaitRestart` 在 `open` / `seek` 抛错时把 `restarted` 未来丢在一边，30 秒后变成未处理的异步错误"
  - id: WR-04
    severity: warning
    disposition: fixed
    title: "`sub_reload_probe_test.dart` 步骤 4 的观察窗口谓词与它自己声称的含义相反，超时无法区分「未变」与「已变」"
  - id: IN-01
    severity: info
    disposition: fixed
    title: "`sub-lines` 的 `MPV_FORMAT_NODE_MAP` 分支与 `count = -1` 回退在当前 vendored mpv 上不可达（死分支）"
  - id: IN-02
    severity: info
    disposition: fixed
    title: "文件头 keep-open 段落说「会在仍然 exit 0 的情况下什么都没测到」，与代码和自己的退出码表矛盾"
  - id: IN-03
    severity: info
    disposition: fixed
    title: "`wait_playback_restart` 把 SHUTDOWN 与超时都报成 \"timeout\""
  - id: IN-04
    severity: info
    disposition: skipped
    title: "CI 追加的 `SUBLINES-PROBE exit=$rc` 与探针自己的 `SUBLINES-PROBE count=…` 共用同一前缀"
  - id: IN-05
    severity: info
    disposition: fixed
    title: "`mem_probe_cell.dart` 的 PowerShell 采样没有平台守卫，非 Windows 宿主会以 `ProcessException` 崩在 `_sample` / `_processName` 里"
  - id: IN-06
    severity: info
    disposition: fixed
    title: "`_SubStartWatch.errors` 只收不看，观察流上的错误不会进证据行"
  - id: IN-07
    severity: info
    disposition: fixed
    title: "内嵌样本的泄漏标记是泛化猜测，`metadataLeaked: false` 的否定强度被高估"
  - id: IN-08
    severity: info
    disposition: fixed
    title: "`--exclude=.mimosa` 是必要且安全的，但脚本没有强制它所依赖的「未跟踪」前提"
  - id: IN-09
    severity: info
    disposition: fixed
    title: "`probeRow` 无条件追加 `os`，会静默覆盖调用方自带的同名键"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "P7 守卫的 FFmpeg ≥ 9 分支只剩一个否定断言，「字幕根本没读到」也会绿"
  - id: IN-10
    severity: info
    disposition: fixed
    title: "探针文件头的退出码表没有跟上 WR-01 / IN-03 新增的两条 exit 1 路径"
  - id: IN-11
    severity: info
    disposition: fixed
    title: "探针步骤的 `timeout 120` 没有 `-k`，注释也只覆盖 0 / 77 / 1 / 124"
  - id: IN-12
    severity: info
    disposition: fixed
    title: "`check_patches.sh` 的 `.mimosa` 门只匹配「`.mimosa` 目录下的路径」"
  - id: IN-13
    severity: info
    disposition: fixed
    title: "`observeErrors` 只在成功路径进证据行（IN-06 的残留）"
  - id: IN-14
    severity: info
    disposition: fixed
    title: "`_p7Reason` 的指示在 FFmpeg 9 升级路径上已经不可达"
open: 0
total: 19
recorded: 2026-12-31T08:04:48Z
hand_edited: "2026-12-31 编排者按 37-REVIEW-DISPOSITION.md 的格式手写（未运行 code-review-disposition 的围栏）；两轮审查的发现合并记录（第一轮 13 条 + 复审新增 6 条）；IN-04 = skipped（用户 2026-12-31 裁定不改字符串，消费端按 exit= / count= 区分）"
---

# Phase 38: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| WR-02 | warning | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| WR-03 | warning | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| WR-04 | warning | fixed | 38-REVIEW.md（复审裁定 fixed，取舍成立）+ 38-REVIEW-FIX.md |
| IN-01 | info | fixed | 38-REVIEW.md（复审裁定 fixed，只补注释）+ 38-REVIEW-FIX.md |
| IN-02 | info | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| IN-03 | info | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| IN-04 | info | skipped | 38-REVIEW.md（still open，按裁定）；38-REVIEW-FIX.md「Skipped Issues」 |
| IN-05 | info | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| IN-06 | info | fixed | 38-REVIEW.md（复审裁定 fixed，残留见 IN-13）+ 38-REVIEW-FIX.md |
| IN-07 | info | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| IN-08 | info | fixed | 38-REVIEW.md（复审裁定 fixed，残留见 IN-12）+ 38-REVIEW-FIX.md |
| IN-09 | info | fixed | 38-REVIEW.md（复审裁定 fixed）+ 38-REVIEW-FIX.md |
| WR-05 | warning | fixed | 38-REVIEW-FIX.md（第二轮） |
| IN-10 | info | fixed | 38-REVIEW-FIX.md（第二轮） |
| IN-11 | info | fixed | 38-REVIEW-FIX.md（第二轮） |
| IN-12 | info | fixed | 38-REVIEW-FIX.md（第二轮） |
| IN-13 | info | fixed | 38-REVIEW-FIX.md（第二轮） |
| IN-14 | info | fixed | 38-REVIEW-FIX.md（第二轮） |

两轮审查：第一轮 `52968c8`（0 Critical / 4 Warning / 9 Info）→ 修订九个提交；复审 `7962b89`（0 Critical / 1 Warning / 5 Info，第一轮 13 条里 12 条 fixed、IN-04 按裁定不改、无回退）→ 第二轮修订五个提交。复审之后没有再做第三轮审查；本台账按复审的裁定与 `38-REVIEW-FIX.md` 记录。第二轮修订中只有 WR-05 的末句断言与 IN-11 的 `timeout -k` 需要 CI 验证（第四轮 run 52928217507）。

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
