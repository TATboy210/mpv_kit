# Phase 26 Review Dispositions

Source: `26-REVIEW.md` (2 BLOCKER / 7 WARNING / 6 INFO, 18 files, 2026-12-01) — all 2B+7W+4 adjacent INFO resolved in commits `c2e8a91` / `97aa58f` / `a46aa66` (2026-12-02).

| # | Severity | Finding | Disposition | Notes |
|---|----------|---------|-------------|-------|
| CR-01 | BLOCKER | `Anime4kAutoTier` 覆盖检测缺陷：手动 disable 后 `videoParams` 重新开启 + `stop()` 写回旧快照 | **fixed** `c2e8a91` | 移除 `live.isEmpty` 旁路；覆盖检测严格比对 live 链 vs `_lastAppliedChain ?? _manualSnapshot` + `_opSeq`；手动关闭永久 `isOverridden = true` |
| CR-02 | BLOCKER | `_runSingleTick` 跨 `await ensureAll` 后不重查代次/实时链，覆写并发手动设置 | **fixed** `c2e8a91` | await 返回后同步重查 `_running`/`_overridden`/`_generation`/renderer gate/`_opSeq`/live 基线，过期即中止零多余写入 |
| WR-01 | WARNING | `ensureAll` sha 校验前 rename（未验证文件发布窗口）+ 并发回滚误删他人缓存 | **fixed** `97aa58f` | 内存字节与 `.tmp` 落盘均先验 SHA 再 rename；回滚只删本调用创建的 `.tmp` |
| WR-02 | WARNING | cache 目录未校验绝对路径/`~~` 前缀 | **fixed** `97aa58f` | 绝对路径 + `~~` 校验：相对 XDG 回退 `$HOME/.cache`；相对/空/根/`~~` override 抛 `Anime4kAssetException` |
| WR-03 | WARNING | `enable()`/`disable()` 无并发串行保护 | **fixed** `c2e8a91` | 单调 `_opSeq` 守卫；被取代的慢 enable 中止且不覆写新状态 |
| WR-04 | WARNING | `stop()` 只捕 StateError、清理不在 finally | **fixed** `c2e8a91` | 捕获 StateError+MpvException；清理入 finally；新增 `stop({rollback})` 供手动交接 |
| WR-05 | WARNING | 面板 `_actionError` 覆盖 supported / 重绑不清 / 非 live 不 setState / 1s 轮询竞态 | **fixed** `a46aa66` | 独立红色错误行、`_rebindGen` 清理、`_syncAfterAction()`、`_inFlightActions` 门控轮询 |
| WR-06 | WARNING | integration-test job 无 timeout-minutes | **fixed** `a46aa66` | job 90min + 三条 A4K 步骤 30/30/15min |
| WR-07 | WARNING(necessity) | software 分支与 `Anime4kGate.resolve` 完全等价 | **fixed** `a46aa66` | `_evaluateGateValues` 直接委托 gate，删除未用 import |
| IN-01/02/03/06 | INFO | custom(N) 状态、宽高保持 ≥2x fit、文件名字符校验、CHANGELOG 路径脱敏 | **fixed** `a46aa66`/`97aa58f` | 全部采纳 |

Post-fix gates: `flutter analyze` 0 issues；unit suites 58/58；api_freeze 9/9（Player autoTier 引用 = 0）；负面门 0 匹配；protected native diff empty。
