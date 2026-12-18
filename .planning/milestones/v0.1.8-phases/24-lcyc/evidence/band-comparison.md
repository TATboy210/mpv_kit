# Phase 24 LCYC-02 — Band Comparison vs Phase 17 VER-04 (D-03)

**Session:** 2026-12-01, RTX 4060 Laptop GPU (driver 617.42 / 32.0.16.1742 — **same as band**, W3: no difference), HEAD `04392c9e98d75db87a384775d9bdd094030ae5dc`, pinned dylib v0.1.6-pre (official mpv 0.42.0, client API 2.6, libmpv-2.dll MANIFEST sha `387bda7e…`; band consumed the Phase 16 release bundle, sha `e63ccc2a…` — W2, by-design vintage delta).
**Comparison base:** Phase 17 VER-04 rendered rows (`docs/perf/fallback-uhd-regression.md:128-156`) — the like-for-like base per 24-RESEARCH open question 4. Phase 4 doc cited for metric-gate definitions only.
**Ledger:** `.planning/phases/24-lcyc/evidence/rtx-runs.txt` (12 rows, never-overwrite; every number below is anchored there or in the raw `rtx-*.log` / `*.vram.csv`).
**Method:** all numbers from the harness's own machine-verdict lines (BENCH/SOAK/PROBE/HWDEC-REQUIRE), wrapper-stamped, executor-tee'd into `t2-preflight.log` / `t3-soak.log` / `t3-endurance.log`. Pre-registered thresholds unchanged after measurement.

## SC2 — forced-backend matrix (VER-02) reason byte-compare

| Run | Expected (17 VER-02 registered, verbatim) | Result |
|---|---|---|
| `mx-d3d11` | `d3d11 (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU; vulkan/gpu-next unavailable: excluded by MPV_KIT_VIDEO_API=d3d11` | exit=0, `expect_match=yes`, nonBlackRatio 1.0 → 1.0, second controller same backend |
| `mx-vulkan` | `vulkan (gpu-next) on NVIDIA GeForce RTX 4060 Laptop GPU` | exit=0, `expect_match=yes`, 1.0 → 1.0 |
| `mx-software` | `software (sw) on cpu; <all four GPU candidates excluded by MPV_KIT_VIDEO_API=software>` | exit=0, `expect_match=yes`, 1.0 → 1.0 |

All three reason strings **byte-equal** the Phase 17 registered expectations on the real 2.6 dylib (grammar, chain order, device name all reproduced). Harness-path smoke `smoke-60`: exit=0, `rendered:true`, 0 drops (60 s 4K lavfi render).

## VER-04 — 4K 1800 s rendered, per-metric rows

Band rows quoted from `fallback-uhd-regression.md:138-140` (d3d11 attempt 3 / vulkan / hevc-d3d11).

| Metric | Band: d3d11 a3 | **24-02: d3d11 a2** | Δ | Band: vulkan | **24-02: vulkan** | Δ | Band: hevc-d3d11 | **24-02: hevc-d3d11** | Δ |
|---|---|---|---|---|---|---|---|---|---|
| frameDropCountFinal | 0 | **0** | same | 0 | **0** | same | 0 | **0** | same |
| decoderFrameDropCountFinal | 0 | **0** | same | 0 | **0** | same | 0 | **0** | same |
| voDelayedFrameCountMax | 0 | **0** | same | 0 | **0** | same | 0 | **0** | same |
| avsyncPeakAbs (s) | 1.480e-05 | **4.020e-05** | worse (+2.5 µs, W7) | 1.980e-05 | **2.620e-05** | worse (+0.6 µs, W7) | n/a (file source) | **n/a** (null, file source) | same |
| totalAvsyncChangeFinal | −0.0333 s | **−0.0333 s** | same | −0.0333 s | **−0.0333 s** | same | n/a | **n/a** | same |
| renderErrors / deviceLost | 0 / false | **0 / false** | same | 0 / false | **0 / false** | same | 0 / false | **0 / false** | same |
| estimatedVfFpsFinal | 30.0 | **30.0** | same | 30.0 | **30.0** | same | 30.0 | **30.0** | same |
| example-in-front rows | 1777/1779 | **1249/1799** (69%; brief TaskBarHero/ZCode/Deskrawl/SimplePlayer foregrounds — 0 drops anyway, W5 note) | — | 1773/1775 | **1767/1793** (98.6%) | — | 1774/1775 | **86/1802** (4.8% — window covered by an idle `simple_player_flutter` 93% of the run, display ON, **still 0 drops**, W5 note) | — |
| loopsSeen / hwdecCurrentFinal | — | — | — | — | — | — | 179 / d3d11va | **179 / d3d11va** (HWDEC-REQUIRE ok ×2, zero-copy at first-frame and end) | same |
| process VRAM (LocalUsage, recorded not judged) | 7.8 → 464.5 max, last 419.8 | **0.6 → 457.1 max, last 412.3** | same shape | 7.8 → 559.2 max | **7.8 → 551.7 max, last 507.0** | same shape | ~1123 → 1168.4 max | **0 → 1161.4 max, last 1116.0** | same shape |

**Recorded environment-fail row (not part of the like-for-like verdict):** `uhd4k-1800-d3d11 attempt=1 exit=1 standby_during=506@04:11:58Z` — display-off + LockApp from t≈224 s (monitor-idle timer 180 s fired under hands-off), `frameDropCountFinal=14` with a healthy render path (decoder/renderErrors/deviceLost/voDelayed all clean). W5-class environment fact, never silently re-run; the user-approved `--attempt 2` repeat passed with 0 drops (this table's d3d11 column). Evidence: ledger rows + `rtx-uhd4k-1800-d3d11.log` + `t3-endurance.log` EXEC ANALYSIS.

**Gate summary (harness's own fixed gates, exit=0 rows):** three green 4K 1800 s rendered rows (d3d11 attempt 2, vulkan, hevc-d3d11) — `run=uhd4k-* exit=0` ×3 in the ledger — plus `run=hwdec-neg exit=0` with `REQUIRE-HWDEC-NEGATIVE ok required=d3d11va api=software exit=1` (guard fails loudly where zero-copy cannot exist; 17-04 precedent reproduced). The t3-endurance tee stream carries 4 `BENCH` lines total: 3 green verdict rows + the attempt-1 environment-fail row required to stay visible by the never-overwrite backstop (T-24-06).

## VER-04 — 100-round soaks, per-backend rows

Band rows quoted from `fallback-uhd-regression.md:167-171`.

| Backend | Band rounds/s | **24-02 rounds/s** | Band RSS late | **24-02 RSS late** | RSS verdict | Band VRAM | **24-02 VRAM verdict** |
|---|---|---|---|---|---|---|---|
| d3d11 | 100 / 39.2 | **100 / 46.9** | +12.6 flat | **+7.1** | flat | flat | **flat** (late −0.1) |
| vulkan | 100 / 38.4 | **100 / 62.7** | +13.4 flat | **−17.8** | flat | flat | **growth (late +33.8) — W12**, tail not increasing |
| software | 100 / 30.9 | **100 / 37.0** | +7.9 flat | **−0.3** | flat | flat | **flat** (late −0.2) |

Soak durations run longer than the band (W1 candidate — Flutter 3.50.1 cadence; all ≥30 s gate met; not a gated metric). All SOAK machine-gate fields green ×3: `rounds=100, renderErrors=0, deviceLost=0, idleSoak=0, apiMismatches=0`; `lastControllerFrame=not-presented` ×3 (recorded-only D-02 boundary, same as band). VRAM curves (dedicated MiB): d3d11 191.9…191.8; vulkan 178.2…218.9 (single late-point spike, W12); software 168.5…108.9.

## Vintage rows (fixed, W1/W2/W3)

| Item | Band (Phase 17) | 24-02 | Status |
|---|---|---|---|
| W1 Flutter | 3.47.8 stable | 3.50.1 stable (Dart 3.14.0) | by-design vintage; soak-duration shift candidate; recorded per-run (`rtx-prep.txt:8`) |
| W2 libmpv | Phase 16 release bundle, `libmpv-2.dll` e63ccc2a… | v0.1.6-pre official 0.42.0 (client API 2.6), archive pin 41c28eae…, MANIFEST sha 387bda7e…, libs=44, `app_copy=same` | by-design (the re-baseline itself); identity proven per session (`t2-preflight.log`) |
| W3 driver | 617.42 | 32.0.16.1742 = 617.42 | **no difference** (`rtx-prep.txt:7`) |

W11 (ubuntu soak allocator `MALLOC_ARENA_MAX=1` measurement premise, b34a402) re-affirmed unchanged in `expected-differences.md`; this session's numbers are Windows-default-allocator records and are not mixed with ubuntu CI numbers.

## D-03 conclusion (this phase does NOT declare a re-baseline)

Like-for-like verdict rows: **d3d11, vulkan and hevc-d3d11 all reproduce the band's zero-drop 4K × 1800 s result**, with same-shape VRAM curves, 0/0 vo-delayed, bounded avsync change, and a byte-identical SC2 reason matrix; soaks reproduce RSS-flat ×3 with 2/3 VRAM flat. Recorded deviations, all ledgered BEFORE any re-baseline claim: W1 (toolchain vintage + soak-duration shift candidate), W5 (display-idle/lock occlusion failure reproduced once, conditionally closed by attempt 2), W7 (avsyncPeakAbs +2.5/+0.6 µs), W12 (soak-vulkan dedicated-VRAM single-point growth by the pre-registered rule), W4 (no #15099-lineage late growth anywhere). Per D-03, the re-baseline decision belongs to the user via Phase 24 VERIFICATION.md — this document only presents the deltas with evidence.

*Phase: 24-lcyc · plan 24-02 · session 2026-12-01T03:29:07Z → 06:41:50Z (UTC)*
