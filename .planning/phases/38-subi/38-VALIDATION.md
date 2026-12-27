---
phase: "38"
slug: "subi"
# status lifecycle: draft (seeded by plan-phase) → validated (set by validate-phase §6)
# audit-milestone §5.5 distinguishes NOT-VALIDATED (draft) from PARTIAL (validated + nyquist_compliant: false) (#2117)
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-12-28"
---

# Phase 38 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> 来源：`38-RESEARCH.md` `## Validation Architecture`（探针总表 P0–P12、Sampling Rate、Wave 0 Gaps、只能人工或只能 CI 的项）。全部「运行期命中 / 不复现」结论在本文件写作时仍为 UNVERIFIED——由执行期探针钉死。

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `package:test` 1.31.1（`packages/mpv_kit/test/`，`dart test`）；`flutter_test`（`packages/mpv_kit_video/test/`，SUBI-01 的通道套件复验）；C 探针（仅 SUBI-03 且用户选方案 A' 时：`cc -fsanitize=address,undefined` 链接 CI 的 instrumented libmpv） |
| **Config file** | `packages/mpv_kit/dart_test.yaml`（tags `format` / `failure-injection` / `lifecycle`）；`analysis_options.yaml` 每包一份（strict 模式，零 `// ignore:`） |
| **Quick run command** | `cd packages/mpv_kit && dart test test/<probe>_test.dart`（先在同一条 Bash 命令里导出真实 bundle 的三条 env：`PATH` 前置 hook 缓存 lib 目录、`MPV_KIT_LIBMPV_PATH`、`MPV_KIT_REQUIRE_LIBMPV=1`——`38-RESEARCH.md` CE-3） |
| **Full suite command** | `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`（CI 写法 `.github/workflows/native-verify.yml:810`，coverage 门 ≥ 80% `:130`）；另 `cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test` |
| **Estimated runtime** | ~30 seconds / 探针文件（估计值，UNVERIFIED——在 P0 实测后回填；真实 bundle 探针不得用 sleep 等待） |

---

## Sampling Rate

- **After every task commit:** Run 该任务对应的探针文件 `dart test test/<file>` + `dart analyze --fatal-infos`
- **After every plan wave:** Run `cd packages/mpv_kit && dart test`（全套）+ `flutter test`（`packages/mpv_kit_video`）
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** ~60 seconds（全套运行时长以 Wave 1 首次全量实测为准）

---

## Per-Task Verification Map

> 任务 ID 在 PLAN 定稿后回填（plan-phase §8 / §13）；下表先按研究的探针编号登记映射关系，避免遗漏。

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| （PLAN 定稿后回填） | — | — | SUBI-01…08 | T-38-NN（PLAN `<threat_model>`） | 见各 PLAN | dart test / shell gate / C sanitizer | 见 `38-RESEARCH.md` CE-1、CE-2、CE-3、CE-5、CE-6 | ❌ W0 | ⬜ pending |

探针编号 ↔ 需求 ↔ 文件（来自 `38-RESEARCH.md` 探针总表）：

| 探针 | 需求 | 文件（研究推荐结构） | 运行环境 |
|---|---|---|---|
| P0 前提钉死 | ROUT-05 | `test/fixtures/subtitle_probe.dart` + P0 测试 | 本机 + 六条 CI Dart 腿 |
| P1-A/B/C/D/N/S（#19022 / #19050 家族） | SUBI-02、SUBI-04 | `test/sub_redecode_probe_test.dart` | 本机 + 六腿 |
| P2（#16580） | SUBI-02 | `test/sub_reload_probe_test.dart` | 本机 + 六腿 |
| P3（#18676） | SUBI-02、SUBI-07 | `test/pgs_seek_probe_test.dart` + `test/fixtures/pgs/sub.sup` | 本机 + 六腿 |
| P4（#19053） | SUBI-03 | `tools/sub_lines_probe.c`（仅方案 A'） | 只能 CI（sanitizers job） |
| P5（#15172 外挂 VTT） | SUBI-04 | `test/sub_webvtt_probe_test.dart` | 本机 + 六腿（外挂） |
| P6（#18286 默认 SDR）、P7（#18532 / #18856 守卫） | SUBI-06 | `test/sub_regression_guard_test.dart` | 本机 + 六腿 |
| P8（模糊临时内存）、P9（DirectWrite） | SUBI-04 | 非 `dart test`：PowerShell 按 PID 采样 | 本机 Windows 真机 |
| P11（SUBI-01 纯格式化） | SUBI-01 | PROOF-A / PROOF-B + golden 13 套 + 通道套件 | 本机；三平台 CI 需推送 |
| P12（SUBI-08） | SUBI-08 | `bash tools/check_patches.sh`（经代理） | 本机（需网络） |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `packages/mpv_kit/test/fixtures/subtitle_probe.dart` — 共享助手（订阅先行的 `PlaybackRestartEvent`、缺库即失败头、WAV / ASS 写出、`subTextLines`、`trackRows`）
- [ ] `packages/mpv_kit/test/fixtures/pgs/sub.sup` + `README.md` — 合成 PGS 样本（1,683 B，sha256 `f621317a…`，DTS 全 0 的局限写明）
- [ ] P0 前提钉死测试（`mpv-version` 含 0.42.0、`keep-open-pause: no` 的运行期效果、`vo=null` 下 `sub-text` 拉取有效）
- [ ] `tools/sub_lines_probe.c` + `.github/workflows/native-verify.yml` sanitizers job 新增一步（仅用户对 U-A 选方案 A' 时）
- [ ] CI 推送 / 派发（编排者，需用户决定——U-B）

*现有基础设施不能覆盖全部需求：仓库现有字幕相关 Dart 测试只碰 `sub-delay` / `sub-visibility`，没有任何字幕内容断言（`38-RESEARCH.md` Q2）。*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| #19053 在 Linux sanitizers 上的行为 | SUBI-03 | 只能 CI：sanitizers job 当前只跑 `native/tests`（0 个字幕测试）；探针落点需用户裁定（U-A） | 用户选定方案后由编排者派发，归档 sanitizer 日志原文；命中 = UBSan 报 `null pointer passed as argument 1`（`sub/dec_sub.c:628` / `:632`）并中止 |
| 三平台通道套件与六条 CI Dart 腿的结论 | SUBI-01 | 需要推送（常设约束：不推送） | 用户批准推送后编排者派发 `flutter-plugin.yml` / `native-verify.yml`，归档 run id 与各腿结论；未推送则记「因环境没跑」 |
| DirectWrite 引用泄漏（Private Bytes 斜率） | SUBI-04 | 只能本机 Windows 真机（DirectWrite provider 只在 Windows bundle） | 测试打印自身 `dartvm.exe` PID → PowerShell `Get-Process -Id <pid>` 每 200 ms 采样，N 次 create/dispose 为 X 轴；只记录是否线性增长 |
| libass 模糊临时内存量级 | SUBI-04 | 只能本机 Windows 真机取可靠数字 | `\blur` 重型 `.ass` 场景下采样 Working Set / Private Bytes；只记录量级，旋钮 `sub-blur` / `sub-gauss` 默认 0 不落地（裁定 ⑦） |
| 内嵌 ASS 轨的 MKV、内嵌 VTT 的 MKV 变体 | SUBI-02、SUBI-04 | 本机无 ffmpeg；CI 只有 `hwdec-samples` / `macos` / `windows` job 有；是否加造样 job 需用户裁定（U-C） | 外挂变体不复现时再议；未裁定前记 UNVERIFIED |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 60s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
