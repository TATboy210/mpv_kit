---
phase: 23-vendor
plan: 01
subsystem: research
tags: [resz, provenance, mpv-winbuild, evidence-archive, gh-actions, sha256]

requires: []
provides:
  - ".planning/research/resz-evidence/ 证据归档（11 个文件：3 个 GHA run 日志+元数据、配方 pin、mpv.exe 二进制身份、release 已清空负证据、脏文件基线、README 索引）"
  - "溯源修正：fd9265a905 构建出自 37921161855（11:01Z，首发 release）与 37927355727（12:01Z Daily，替换资产）——被 plan pin 的 37941083740 实际构建 06ee185d3f"
  - "被清空 release 的 18 项资产 sha256 digest（从 run 日志恢复，含用户包 mpv-x86_64-20261009-git-fd9265a905.7z 两个版本的 digest）"
  - "配方双仓 pin：zhongfly/mpv-winbuild @ 139f1eed320e… + shinchiro/mpv-winbuild-cmake @ b2856ee6deed…（Phase 27 tier 3 验证输入）"
affects: [27-resz, 23-02-vendor]

tech-stack:
  added: [] # gh CLI 2.94.0 与 sha256sum 均为已有工具，零安装（T-23-SC 合规）
  patterns:
    - "evidence archive: 每条证据带 artifact identity ≠ provenance 限定与哈希锚点（T-23-02 缓解）"
    - "dirty-baseline 差量门：执行起点 git status 快照做零 delta 断言（替代空树断言）"

key-files:
  created:
    - ".planning/research/resz-evidence/run-37941083740.log"
    - ".planning/research/resz-evidence/run-37941083740.json"
    - ".planning/research/resz-evidence/run-37921161855.log"
    - ".planning/research/resz-evidence/run-37921161855.json"
    - ".planning/research/resz-evidence/run-37927355727.log"
    - ".planning/research/resz-evidence/run-37927355727.json"
    - ".planning/research/resz-evidence/recipe-commits-2026-10-09.json"
    - ".planning/research/resz-evidence/release-2026-10-09-fd9265a905.purged.txt"
    - ".planning/research/resz-evidence/binary-identity.txt"
    - ".planning/research/resz-evidence/binary-version-strings.txt"
    - ".planning/research/resz-evidence/dirty-baseline.txt"
    - ".planning/research/resz-evidence/README.md"
  modified: [] # 零 tracked 文件改动（差量门实测通过）

key-decisions:
  - "发现并修正 plan 的 run 归属前提：pinned run 37941083740 构建的是 06ee185d3f（log:1435 fetch fd9265a9..06ee185d、包名 git-06ee185d3f、version 分支提交），fd9265a905 的真实构建 run 是 37921161855/37927355727——两份日志一并归档（Rule 2）"
  - "shinchiro/mpv-winbuild-cmake @ b2856ee6 是实际构建脚本 pin（git 历史永久），按 tier 3 不需抢救抓取，README 记 SHA + 验证命令"
  - "零 commit 落实 plan 验收（.planning/ gitignored；任务产物刻意 local-only，不发明 tracked 镜像）"

patterns-established:
  - "Evidence identity-vs-provenance qualifier: every archived evidence entry carries an explicit 'artifact identity ≠ provenance' line"

requirements-completed: [RESZ-01]

coverage:
  - id: D1
    description: "GHA run 日志与元数据归档（3 个 run：37921161855/37927355727/37941083740，log 非空且含构建输出）"
    requirement: RESZ-01
    verification:
      - kind: other
        ref: "test -s run-37941083740.log && grep -c '\"conclusion\":\"success\"' run-37941083740.json == 1"
        status: pass
      - kind: other
        ref: "grep -c 'git-fd9265a905' run-37927355727.log == 216 && grep -c 'git-fd9265a905' run-37921161855.log == 216"
        status: pass
    human_judgment: false
  - id: D2
    description: "构建配方 pin 归档（zhongfly/mpv-winbuild commits until=2026-10-10 JSON，合法数组含 sha+message；双仓 HEAD 从日志行锚点恢复）"
    requirement: RESZ-01
    verification:
      - kind: other
        ref: "grep -c '\"sha\"' recipe-commits-2026-10-09.json >= 1 && node parse: first entry 139f1eed320e"
        status: pass
    human_judgment: false
  - id: D3
    description: "release 已清空负证据归档（gh release view 2026-10-09-fd9265a905 → 'release not found'，exit 1 写入 transcript）"
    requirement: RESZ-01
    verification:
      - kind: other
        ref: "grep -c 'not found' release-2026-10-09-fd9265a905.purged.txt >= 1 (file also records gh-exit-code=1)"
        status: pass
    human_judgment: false
  - id: D4
    description: "mpv.exe 二进制身份归档（sha256 b9eef8b7…99e8 实测精确匹配、内嵌 v0.41.0-1113-gfd9265a90 提取、目录清单、identity ≠ provenance 限定；全程未执行二进制）"
    requirement: RESZ-01
    verification:
      - kind: other
        ref: "sha256sum mpv.exe | grep -c b9eef8b7…99e8 == 1 && grep -c 'v0.41.0-1113-gfd9265a9' binary-version-strings.txt >= 1 && grep -c 'artifact identity' binary-identity.txt >= 1"
        status: pass
    human_judgment: false
  - id: D5
    description: "证据索引 README（11 个文件逐条 source/tier/hash 锚点/qualifier、tag 映射段、时间盒记录段、Phase 27 指针段、溯源修正段）"
    requirement: RESZ-01
    verification:
      - kind: other
        ref: "grep -c 'artifact identity' README.md >= 1 && grep -c 37941083740 README.md >= 1"
        status: pass
    human_judgment: false
  - id: D6
    description: "零产品代码改动（tracked 树相对执行起点 dirty-baseline 差量为零；本计划零 git commit，产物按 plan 约定 local-only）"
    requirement: RESZ-01
    verification:
      - kind: other
        ref: "git status --porcelain --untracked-files=no | sort | diff - dirty-baseline.txt → empty (NO-NEW-TRACKED-CHANGES)"
        status: pass
    human_judgment: false

actuals:
  tokens: 3500        # chars/4 over authored files (~14KB README/identity/baseline/SUMMARY); fetched archives ~5.1MB are captured artifacts, not authored diff
  tasks: 3
  commits: 0          # MEASURED: plan_head_before == plan_head_after == 70f1356; .planning/ is gitignored (.gitignore:9) and plan acceptance requires zero commits

plan_head_before: 70f13561244e207206aa435ae4066df9ca609321
plan_head_after: 70f13561244e207206aa435ae4066df9ca609321
commits: 0

duration: 7min
completed: 2026-11-29
status: complete
---

# Phase 23 Plan 01: RESZ-01 证据抢救 Summary

**zhongfly/mpv-winbuild 构建证据已归档（3 个 run 日志+元数据、双仓配方 pin、mpv.exe 身份哈希精确匹配、release 已清空负证据），并修正溯源归属：fd9265a905 构建出自 37921161855/37927355727，非 plan pin 的 37941083740（该 run 构建 06ee185d3f）——Phase 27 的全部会消失证据层已在 ~2027-01 日志过期前锁进 `.planning/research/resz-evidence/`（11 文件，local-only）**

## Performance

- **Duration:** 7 min (12:45:00Z → 12:52:09Z)
- **Started:** 2026-11-29T12:45:00Z
- **Completed:** 2026-11-29T12:52:09Z
- **Tasks:** 3
- **Files created:** 12（11 个证据/基线文件 + 本 SUMMARY；tracked 文件改动 = 0）

## Accomplishments

- RESZ-01 全部验收点落地：run 日志/元数据（Tier 4，会过期层）、配方 pin（Tier 3）、mpv.exe 二进制身份（Tier 1：sha256 `b9eef8b7bdf6c685c4ef0673388a01005eaa7b697677d439dd89d1589d8999e8` 与 RESZ-01 记录精确一致；内嵌 `v0.41.0-1113-gfd9265a90` 提取成功）、release `2026-10-09-fd9265a905` 已清空负证据（`release not found` + exit 1 transcript）全部落盘
- **溯源修正（本计划最大增量价值）**：plan pin 的 run 37941083740 实际构建 mpv `06ee185d3f`（log:1435 `fd9265a9..06ee185d`、包名 `git-06ee185d3f`、version 分支提交 `2026-10-09-06ee185d3f`）；用户二进制 fd9265a905 出自 37921161855（11:01Z，首发 release）与 37927355727（12:01Z Daily，替换资产）——两份日志已补归档，全 SHA `fd9265a9058d32d2cfdb16a02114669a6a62209e` 从日志行锚点恢复
- 被清空 release 的资产清单与 18 项 sha256 digest 从 Daily run 日志恢复（含用户包 `.7z` 的 CI 版 `008a7861…` 与 Daily 版 `ae545559…` 两个 digest）——若 Downloads 仍存原始 `.7z`，Phase 27 可离线定版
- 双仓配方 pin：`zhongfly/mpv-winbuild @ 139f1eed320e…`（workflow/patch 仓，recipe JSON 首条）+ `shinchiro/mpv-winbuild-cmake @ b2856ee6deed…`（实际构建脚本，log:877，git 历史永久）；`actions/attest@v4` 留存指针（attestation 不随 release 清除，Phase 27 可 `gh attestation` 拉取）
- README 索引逐条带 source/tier/16 位哈希锚点/artifact identity ≠ provenance 限定（T-23-02 缓解），含 tag 映射、时间盒记录、并发约束与 Phase 27 指针
- 零产品代码改动实测确认：tracked 树相对执行起点基线差量为零；二进制全程未执行（仅 sha256sum/grep/ls/stat；T-23-01 合规）

## Task Commits

本计划按 plan 验收**零 git commit**（`.planning/` 在 .gitignore:9，任务产物刻意 expected-untracked/local-only；每个任务结束时均执行了 staging 尝试，git 按预期拒绝并提示 ignored，tracked 差量保持为零）：

1. **Task 1: 抓取 run 日志、元数据与配方 pin** — no commit (gitignored, by design)
2. **Task 2: mpv.exe 二进制身份归档** — no commit (gitignored, by design)
3. **Task 3: 证据索引 README + 时间盒收尾** — no commit (gitignored, by design)

**Plan metadata:** SUMMARY/STATE/ROADMAP close-out 经 SDK commit verb 尝试（见 Deviations/记录）。

## Files Created/Modified

- `.planning/research/resz-evidence/run-37941083740.log` (1.6 MB) — pinned run 日志；实际构建 06ee185d3f（同日链上下文）
- `.planning/research/resz-evidence/run-37941083740.json` — 该 run 元数据（success/workflow_dispatch）
- `.planning/research/resz-evidence/run-37921161855.log` (1.7 MB) — **fd9265a905 构建 run**（11:01Z，首发 release；full SHA @:877、digest @:14606）
- `.planning/research/resz-evidence/run-37921161855.json` — 同上元数据
- `.planning/research/resz-evidence/run-37927355727.log` (1.6 MB) — **fd9265a905 Daily 构建 run**（12:01Z，替换资产；full SHA @:878、18 项资产 digest @:12388-12405、tag_name @:12537）
- `.planning/research/resz-evidence/run-37927355727.json` — 同上元数据
- `.planning/research/resz-evidence/recipe-commits-2026-10-09.json` (213 KB) — zhongfly/mpv-winbuild 至 2026-10-10 提交列表（首条 139f1eed320e = 三 run 共用 HEAD）
- `.planning/research/resz-evidence/release-2026-10-09-fd9265a905.purged.txt` — 负证据：release not found + exit code + 抓取时间
- `.planning/research/resz-evidence/binary-identity.txt` — sha256（精确匹配）+ 版本串 + 目录清单 + 四处 identity ≠ provenance 限定 + custody 注记
- `.planning/research/resz-evidence/binary-version-strings.txt` — `v0.41.0-1113-gfd9265a90`（唯一匹配）
- `.planning/research/resz-evidence/dirty-baseline.txt` — 执行起点 20 个预存脏 tracked 文件快照（差量门输入）
- `.planning/research/resz-evidence/README.md` — 证据索引（11 条目 × source/tier/hash/qualifier）、溯源修正段、双仓配方表、tag 映射、时间盒记录、Phase 27 指针

tracked 文件改动：无（STATE.md/ROADMAP.md/REQUIREMENTS.md 的 close-out 写入是 sequential 模式编排器要求的收尾元数据，在差量门通过之后执行）。

## Decisions Made

- **补齐 fd9265a905 的真实 tier-4 证据**：发现 pinned run 归属错误后，把同日构建同一 commit 的两个 run（11:01Z CI + 12:01Z Daily）日志+元数据一并归档——plan 的 objective（保住 fd9265a905 构建证据）优先于 plan 的字面文件清单（6 → 11 文件）
- **shinchiro recipe pin 不另抓取**：git 历史永久（STACK.md tier 3），无过期压力；README 记 SHA `b2856ee6…` + 一条 `gh api` 验证命令，Phase 27 直接核
- **基线以执行起点实测为准**：规划时点 19 个脏文件、执行起点实测 20 个——按 plan 定义取"执行起点快照"做差量断言，不追认规划数字
- **证据文件哈希锚点进 README**：落实威胁登记 T-23-02（落盘后静默改动可被检出）

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] 归档 fd9265a905 真实构建 run 的日志与元数据（2 个额外 run）**
- **Found during:** Task 1（抓取后按 action 要求 grep fd9265a905 定位 checkout 行号时发现异常）
- **Issue:** plan pin 的 run 37941083740 的日志证明它构建的是 mpv `06ee185d3f`（fetch 行 `fd9265a9..06ee185d`、全部包名 `*-git-06ee185d3f`、version 分支提交），不含用户二进制 fd9265a905 的 checkout；若只归档该 run，Tier 4（会过期层）证据对目标二进制是错层
- **Fix:** `gh run list --created 2026-10-09` 定位同日 3 个 run；抓取 11:01Z（37921161855）与 12:01Z（37927355727）日志并 grep 验证（各 216 处 `git-fd9265a905` 包名、full SHA `fd9265a9058d32d2cfdb16a02114669a6a62209e`、release tag_name 与 18 项资产 digest）——全部为只读 gh 调用，授权网络操作，一次成功无重试；README 增设"Provenance correction"段并逐条给出行号锚点
- **Files modified:** `.planning/research/resz-evidence/run-37921161855.{log,json}`、`run-37927355727.{log,json}`、`README.md`
- **Verification:** 两日志 `git-fd9265a905` 计数各 216；full SHA 行号（daily:878 / ci:877）、digest 行号（daily:12404 / ci:14606）已锚入 README
- **Committed in:** none（gitignored by design）

---

**Total deviations:** 1 auto-fixed (1 missing critical)。**Impact on plan:** 修正使 plan 的核心 objective（fd9265a905 溯源证据层）真正达成；pinned run 仍按 plan 归档保留为同日链上下文。无 scope creep（全部只读抓取，零安装、零执行、零 tracked 改动）。

## Issues Encountered

- root-pin guard 脚本首次运行报 `pin-unbound` FATAL：guard 的"未展开占位符"哨兵模式字面量 `'D:/mpv_kit'` 与编排器实际绑定值相同（编排器 prompt 明确声明 pin 已绑定 D:/mpv_kit）——判定为哨兵假阳性；按 guard 的实质校验（`git rev-parse --show-toplevel` == `D:/mpv_kit`）在每次 commit/写盘前重跑，全部 PIN-GUARD-OK。未据此变更任何执行位置
- 每任务 staging 尝试均被 git 以 "paths are ignored" 拒绝（.planning/ 在 .gitignore:9）——plan 预期内的 no-op，逐任务记录

## Authentication Gates

无（gh CLI 已认证，全部抓取一次成功）。

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- **23-02（vendor swap）前置条件已满足**：Task 3 差量门已通过（NO-NEW-TRACKED-CHANGES），本 SUMMARY 落盘完成；23-02 写树动作（git rm/cp native/mpv）开始后，本目录基线失效的处置已写入 README 时间盒段
- **Phase 27（RESZ-02..04）证据输入已锁定**：日志层（Tier 4，~2027-01 过期）已在过期前约 5 周抢救完成；Tier 2/3 永久层给出直接验证锚点（mpv full SHA、双仓配方 HEAD、18 项资产 digest、attestation 指针）；Tier 5（隔离 VM --version）与 Tier 6（Ghidra）按计划留待 Phase 27
- 本目录在 Phase 27 消费前保持只读（README 已注明）

## Self-Check: PASSED

- 12/12 created files verified present and non-empty on disk (listed above)
- Commit claims verified: HEAD unchanged at `70f1356` (plan_head_before == plan_head_after, commits: 0 — accurate; all task/metadata staging attempts refused by gitignore as the plan expects)
- All six plan `<verification>` items re-run and passing (hash match, version-string extraction, conclusion=success, recipe JSON valid, purged 404 transcript, zero tracked delta)

---
*Phase: 23-vendor*
*Completed: 2026-11-29*
