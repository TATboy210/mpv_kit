# Phase 36: REL v0.1.10 自动发布 - Pattern Map

**Mapped:** 2026-12-18
**Files analyzed:** 8（Phase 36 无新建产品源文件——交付物按 REL-03/04/05 + 阶段注意拆为 8 个工作产物：release.yml publish job 编辑 + 版本 bump 集 + 发布门前置复验门 + 逐步发布链执行与证据 + bundle pin + pub.dev 三包发布 + SI 出货面验收采样（PROVISIONAL）+ 失败即停汇报记录）
**Analogs found:** 8 / 8（7 个 exact，1 个 role-match——本阶段的执行先例全部在仓内：v0.1.8 Phase 28 的 28-03/28-04 命令级发布记录（同链最近一次完整成功运行）、v0.1.9 的 bump/pin 提交形状与结果记录、P35 移交的收尾树门禁；无「机制无先例」文件，唯「CI 同版工具链的出货面 SI 采样」无仓内执行先例，见 No Analog Found）

**分支核对:** `feat/mpv-master-upgrade` @ `16d03d3`（2026-12-18，本文件在此树上产出）。**推送状态核对（映射时以 remote-tracking reflog 为准，修正 35-04 移交的时点性表述）：** `origin/feat/mpv-master-upgrade` = `16d03d3`（reflog「update by push」2026-12-18 21:40:08 +0800，当日 19:29–21:40 三次 push：0f232c6→65adff4→16d03d3）；35-04-SUMMARY:88 的「分支未推送」在其写作时点（13:1x）为真，已被 35-gates 收口期的推送取代。P31-35 产品提交已在 origin；未推送增量 = 本文件等 planning 文档提交。**注意：推送该分支不触发任何 CI**（release.yml 仅 tag 触发 :17-19；flutter-plugin.yml/native-verify.yml 仅 main push + PR）——hosted 腿对 P31-35 代码至今零运行（无触发面，非零授权），闭合仍归 P36 发布链。
**Tracked-source gate (#3645):** 全部模拟路径经 `git ls-files` 逐个核验为 tracked（release.yml、tools/pin_bundles.dart、tools/check_consistency.dart、SECURITY.md、bundles.dart、bundle_test.dart、28-03/28-04-SUMMARY、28-VERIFICATION、29-01-SUMMARY、35-BASELINE/35-04-SUMMARY/35-VALIDATION/35-SECURITY、五期 VERIFICATION、golden-freeze-29.sha256、native/tests/golden/*.txt、MILESTONES/PROJECT/ROADMAP/REQUIREMENTS）。两个 untracked 陷阱已排除：
1. `.planning/phases/30-context7/30-SUPPLY-CHAIN-EVIDENCE.md`——30-02-PLAN:124 的门面声明其 LOCAL-ONLY（gate 显式断言 `git ls-files` 为空），**不列为模拟对象**；tracked 的供应链证据面是 30-VERIFICATION.md 与 SECURITY.md 自身。
2. `.planning/phases/35-perf/evidence/`（35 期 golden 日志，gitignore 内本地不提交）与 `build/phase24/goldens/run_all.sh`（untracked 本机脚本）——沿用 34/35-PATTERNS S11 纪律：只写命令不列为模拟对象；tracked 校验面 = `native/tests/golden/*.txt` + `golden-freeze-29.sha256`。

## File Classification

| 交付物 | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| REL-03 `release.yml` publish job 编辑（.github 保护面，授权来源见 S0） | config（CI workflow） | event-driven（v* tag push → publish job） | `.github/workflows/release.yml:380-434`（现状逐段）+ `29-01-SUMMARY.md:88` IN-01 residual 链 + `28-03-SUMMARY.md:98`（手工转正命令现状的反面） | exact |
| REL-05 版本 bump 集（3 pubspec + mpv_kit_libs CHANGELOG **新节** + README 状态行） | config | — | `acefae1`（v0.1.9 bump 提交 diff 形状）+ `81c828c`/`35a2025`（v0.1.8 bump + pre-tag README amendment） | exact |
| REL-04 发布门前置复验（golden 两门 + 五期 VERIFICATION + 一致性门） | config（门禁） | batch | `35-04-SUMMARY.md:65`（收尾树 golden 两门命令与结果）+ ROADMAP:728（「任何一项为红即停，不进入 tag」）+ `native/tests/golden/*.txt` + `golden-freeze-29.sha256` | exact |
| REL-04 逐步发布链执行 + 证据记录（push → tag → Release → pin → pub） | service（对外发布动作序列） | event-driven + request-response | `28-03-SUMMARY.md`（v0.1.8 全链命令级：推送/tag/CI run/转正/验证）+ `28-04-SUMMARY.md`（pub dry-run → 逐包 --force → live API）+ `MILESTONES.md:5`（v0.1.9 结果级记录） | exact |
| REL-05 bundle pin（`bundles.dart` 只经 pin_bundles.dart 重写）+ SECURITY.md SC-3 更新 | service（工具驱动重写 + 文档随动） | file-I/O | `tools/pin_bundles.dart` 全文 + `886bb35`（v0.1.9 pin diff——**prose 注释未更新的反面先例**）+ `28-03-SUMMARY.md:102-108`（v0.1.8 pin 的完整验证四件套）+ `SECURITY.md:40` SC-3 现状 | exact |
| REL-04 pub.dev 三包发布（不可逆） | service | request-response | `28-04-SUMMARY.md:64`（verify 命令形态）+ `:57`（依赖顺序 mpv_kit → mpv_kit_libs → mpv_kit_video）+ `28-VERIFICATION.md:164`（三包发布时间戳顺序证据） | exact |
| SI 出货面验收采样（CI 同版工具链 3.50.0，PROVISIONAL 待用户确认） | utility（测量） | batch | `35-BASELINE.md` §9（移交原文）+ §7.3（C1' 单变量排除法——方法先例）+ `.planning/v0.1.1/BASELINE.md:18-20`（门禁口径采样协议） | role-match |
| REL-04 失败即停汇报记录（任一步红即停） | config（证据文档节） | — | `35-BASELINE.md:183-191`（Gate 判定节——「停下汇报已履行」的逐字形态）+ 32 期 caveat 标注形态 | exact |

---

## Analog 映射：v0.1.9 发布链逐步先例（直系先例，同链上一次成功运行）

v0.1.9（2026-12-04）与本阶段同构：同为 v0.1.10 线上前一版、同样带 IN-01 residual（手工转正）、同样 SECURITY.md/pin 文档滞后。**提交级形状（`git log` 已核验）：**

| 步 | 提交/动作 | 时间（+0800） | 内容 | P36 对应 |
|----|-----------|------|------|----------|
| 1 | `acefae1` | 00:39 | bump：3 pubspec 0.1.8→0.1.9 + 3 CHANGELOG 新节 + README 状态行（7 文件 +30/−4） | REL-05 bump 集（注意：mpv_kit_libs 本次 CHANGELOG **没有** 0.1.10 节，见 §2） |
| 2 | `6cda92d` | 02:07 | release CI 修复（clang -Wkeyword-macro，macos-arm64 leg）→ **annotated tag `v0.1.9` 打在此提交**（`git cat-file -t` = tag） | tag 打在发布候选 HEAD |
| 3 | （CI run） | ~02:2x–02:5x | release.yml 六目标 + publish job 创建 **prerelease** | — |
| 4 | `886bb35` | 02:56 | pin `bundles.dart`→v0.1.9（**仅 bundleTag + 4 行 sha**，prose 注释未动） | REL-05 pin（prose 必须同步，见 §5） |
| 5 | `gh release edit v0.1.9 --prerelease=false --latest` | （仓内无命令级记录） | 手工转正（IN-01 residual 强制步骤） | REL-03 的编辑正是为消除此步 |
| 6 | `dart pub publish --force` ×3 依赖顺序 | （仓内无命令级记录） | pub.dev 三包 0.1.9 | REL-04 末步 |

结果级记录（tracked）：`MILESTONES.md:5`「以 GitHub Release `v0.1.9`（stable + Latest，8 资产 + SHA256SUMS）、bundle pin `v0.1.9`、pub.dev `mpv_kit` / `mpv_kit_libs` / `mpv_kit_video` 0.1.9 发布」；`PROJECT.md:172`「✓ Release v0.1.9 stable + Latest + pin + pub.dev 三包 0.1.9 — 2026-12-04」。**v0.1.9 链的命令级细节仓内只有 v0.1.8 有（28-03/28-04），P36 证据记录按 28 期命令级形状落档。**

### 命令级直系先例：v0.1.8 Phase 28（同链最完整记录）

**28-03-SUMMARY.md:57 链条头条（逐字）：**

> **Bumped all three `mpv_kit` packages to `0.1.8`, published and cryptographically verified stable GitHub Release `v0.1.8` from amended HEAD `35a2025` (CI run `47044800893` all 7/7 jobs green, 8 assets, `sha256sum -c SHA256SUMS` 7/7 OK), and pinned `packages/mpv_kit_libs/lib/src/bundles.dart` to `v0.1.8` via `tools/pin_bundles.dart` (`5518f03`, `PINS OK tag=v0.1.8 targets=6`), completing REL-01 strictly before REL-02.**

**推送先于 tag（28-03-SUMMARY:64 逐字）：** 「branch `feat/mpv-master-upgrade` pushed (`b305e8c..35a2025`, 9 commits); annotated tag `v0.1.8` -> `35a2025`; CI run `47044800893` 7/7 green; Release `v0.1.8` verified & promoted (`prerelease: false`)」——7 job = 6 目标腿 + publish（28-03-SUMMARY:80-87 逐行列出 6 腿 + publish 各自 run id）。**P36 对应：先推 `16d03d3..发布候选` 全部分支增量（含 P31-35 未推送提交），再打 annotated tag。**

**手工转正命令（28-03-SUMMARY:98 逐字——REL-03 要消除的步骤现状）：**

```
gh release edit v0.1.8 --prerelease=false --notes "..."
```

（注意：v0.1.8 记录只带 `--prerelease=false`；`--latest` 形态来自 PROJECT.md:241 与 ROADMAP:715 的手工转正描述——v0.1.9 转正带 `--latest`。REL-03 编辑的 `--latest` 语义见 §1 裁定点。）

**发布摘要七门核对（28-VERIFICATION.md:149-151 Data-Flow Trace 逐字摘录——REL-04 SC2 的「SHA256SUMS 与归档、API digest 一致」验收形态）：**

```markdown
| GitHub Release `v0.1.8` `SHA256SUMS` | 7 archive SHA-256 digests | CI run `47044800893` `publish` job | Yes — matches GitHub asset `digest` metadata 7/7 bit-for-bit | FLOWING |
| `packages/mpv_kit_libs/lib/src/bundles.dart` | `bundleTag` & `bundleSha256` (6 targets) | `tools/pin_bundles.dart v0.1.8` reading live `SHA256SUMS` | Yes — matches live `SHA256SUMS` 6/6 bit-for-bit; `pin_bundles --check` green | FLOWING |
| `pub.dev` published `mpv_kit* 0.1.8` | `latest.version` & `archive_sha256` | `https://pub.dev/api/packages/{...}` | Yes — live API returns `0.1.8` for all 3 packages matching recorded digests | FLOWING |
```

**pin 先于 pub 的时间戳证明（28-VERIFICATION.md:141 逐字——ROADMAP:726「bundle pin 提交先于 pub 发布」的实证形状）：** 「`5518f03` (`06:45:44Z`) preceded `pub.dev` upload (`07:11:47Z`)」。

**pub 三包顺序证据（28-VERIFICATION.md:164 逐字）：** 「All 3 `latest.version == "0.1.8"`, published in dependency order `07:10:44Z -> 07:11:47Z -> 07:12:44Z`」。

---

## Pattern Assignments

### 1. REL-03 `release.yml` publish job 编辑（config，event-driven，.github 保护面）

**Analog：** `.github/workflows/release.yml` 自身现状逐段（全文 434 行已读）+ residual 链三个节点。

**publish job 现状逐段（:380-392 摘录逐字）：**

```yaml
  publish:
    if: startsWith(github.ref, 'refs/tags/v')
    needs: [linux, macos, windows]
    runs-on: ubuntu-24.04
    permissions:
      contents: write
    # A new v* tag push queues behind an in-flight publish instead of
    # canceling it: canceling would orphan release assets mid-upload.
    # Scoped to this job so the build jobs above keep running in parallel.
    concurrency:
      group: release-publish-${{ github.ref_name }}
      cancel-in-progress: false
```

**REL-03 改动点定位（Create release 步 :427-434 摘录逐字）：**

```yaml
      - name: Create release
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          gh release create "$GITHUB_REF_NAME" release/* \
            --repo "$GITHUB_REPOSITORY" --title "$GITHUB_REF_NAME" \
            --prerelease \
            --notes "GPL-3.0+ libmpv (official mpv v0.42.0 base, Vulkan render patches 0001/0004 in 0.42-era form, client API 2.6, FFmpeg 8.1.3, CD/DVD/Blu-ray/UHD HDMV) for mpv_kit. Prerelease bundle; promotion to a stable release is a later, separately approved step. Verify downloads against SHA256SUMS; the corresponding source is sources-$GITHUB_REF_NAME.tar.gz."
```

**行号漂移警示（planner 必须采纳当前 HEAD 锚点）：** ROADMAP SC1 写「第 425 行」是 **tag v0.1.9 时刻**的锚点（`git show 6cda92d:.github/workflows/release.yml` 中 `--prerelease` 在 :425）；其后 8f3076c（+6 行 concurrency）与 92a4012（+8 行 apt 缓解）使其漂移——**当前 HEAD `16d03d3`：`gh release create` 在 :431，`--prerelease` 在 :433，notes 串在 :434**。28 期时代锚点为 :417/:419（28-03-PLAN.md:133、23-REVIEW-DISPOSITION.md:9）。P36 计划引用一律按 :431-:434。

**REL-03 是双位点编辑，不是单旗标：**
1. **:433 `--prerelease \`**——机械删除点。
2. **:434 notes 串内的句子「Prerelease bundle; promotion to a stable release is a later, separately approved step.」**——若只删旗标，Release 页摘要仍自我宣告 prerelease 姿态（与 stable + Latest 状态自相矛盾）。REL-03 编辑必须同步改写该句（参考替代：「Verify downloads against SHA256SUMS; the corresponding source is sources-$GITHUB_REF_NAME.tar.gz.」保留即可）。
3. **`--latest` 裁定点（planner 定）：** 手工转正形态是 `gh release edit <tag> --prerelease=false --latest`（PROJECT.md:241、ROADMAP:715 逐字），但 v0.1.8 记录的转正命令只带 `--prerelease=false`（28-03-SUMMARY:98）。GitHub 对非 prerelease Release 的 Latest 语义存在自动指派路径（make_latest legacy 语义）；要在 publish job 一次性达成「stable + Latest」最贴近现状语义的写法是 `gh release create ... --latest`（替换 `--prerelease \`）。planner 裁定：显式 `--latest`（复刻手工转正双参数语义、可验证 `gh release view` 的 `isLatest`）vs 只删 `--prerelease` 依赖自动指派（验证面同样存在）。**本文件不裁定，只摆先例。**

**residual 链（REL-03 的立项出处，三节点逐字）：**
- `23-REVIEW-DISPOSITION.md:9`：「IN-01 | INFO | release.yml `--prerelease` 对所有未来 v* tag 无条件生效…28-03 以 `gh release edit --prerelease=false` 将 v0.1.8 晋升正式版（实例级晋升为该阶段用户批准方案；release.yml:419 `--prerelease` 触发器仍在 → v0.1.9 发布必须重复晋升步骤，29-TRIAGE §1 IN-01 residual 条款）」
- `29-01-SUMMARY.md:88`：「IN-01 residual clause (§1): v0.1.9 release MUST repeat the stable-promotion step (release.yml:419 `--prerelease` trigger remains).」
- `PROJECT.md:241`：「**发布流程残留**：`release.yml` 的 publish job 仍无条件 `--prerelease`，转正须手工 `gh release edit <tag> --prerelease=false --latest`；`SECURITY.md` 的 SC-3 行仍写 `v0.1.8` pin（v0.1.10 发布阶段随 pin 一并更新）。」

**其他不可破坏的现状约束（同文件已核验）：** publish 触发门 `if: startsWith(github.ref, 'refs/tags/v')`（:381）与 `workflow_dispatch`（:20）构成 **无 tag 干跑面**——dispatch 不触发 publish（ref 非 tag），可作 REL-03 编辑后的「构建面」 hosted 验证手段（六目标腿全跑但不产生 Release）；publish 步前面的资产自证（:412 `sha256sum *.tar.gz > SHA256SUMS`、:417-425 逐 bundle grep SHA256SUMS + MANIFEST.txt 校验）REL-03 不许触碰（SHA256SUMS/MANIFEST 自证流程不变，ROADMAP:727）。

---

### 2. REL-05 版本 bump 集（config）

**Analog A（v0.1.9 bump 提交形状——`acefae1` diff 已核验）：** 7 文件：3 × `packages/*/pubspec.yaml`（`version: 0.1.8` → `0.1.9`）+ 3 × `packages/*/CHANGELOG.md` 新节 + `README.md` 状态行（「> Status: early development (`0.1.8`). APIs may change.」→ `0.1.9`，README.md:7 现值 0.1.9）。

**Analog B（pre-tag README amendment 先例——`35a2025` 逐字提交题）：** 「docs(28-03): bump root README status line to 0.1.8 (clears check_consistency mpv-version-readme-foreign warning)」——28-03-SUMMARY.md:74 逐字：「During Task 2 pre-flight checks, `dart run tools/check_consistency.dart` surfaced a pre-existing failure (`mpv-version-readme-foreign`: root `README.md` line 8 still listed `0.1.5`). Before tagging, commit `35a2025` … landed on `feat/mpv-master-upgrade`, bringing `tools/check_consistency.dart` to `13/13`」。

**P36 现状增量（映射时已核验，与 v0.1.9 的关键差异）：**
- **mpv_kit / mpv_kit_video CHANGELOG 已有 `## 0.1.10` 节**（P31-35 逐条累积；`packages/mpv_kit/CHANGELOG.md:1`、`packages/mpv_kit_video/CHANGELOG.md:1`——bump 提交对这两包主要是**追写**缺失行，而非开新节）。
- **mpv_kit_libs CHANGELOG 没有 `## 0.1.10` 节**（`grep -c` = 0；现顶节为 `## 0.1.9`「Bundle pin target updated to release `v0.1.9` …」）——P36 bump 必须为其**新建** 0.1.10 节（内容按 0.1.9 节形状：pin 更新声明 + 六目标 SHA-256 经 pin_bundles.dart 校验）。
- 3 pubspec 现值 `version: 0.1.9`（`packages/mpv_kit/pubspec.yaml:6` 等三处已核验）。
- **一致性门现状：** `dart run tools/check_consistency.dart` 在 `16d03d3` 实跑 **12 条命名不变量全 ok + 末行 `CONSISTENCY: all invariants hold`**（28 期记录口径「13/13」即此输出面）。**注意工具不校验三包版本互等或 CHANGELOG 节计数**——`ownVersion`（check_consistency.dart:49-51）只用于 `mpv-version-readme-foreign` 的误报豁免；三包一致与「每包恰一节 `## 0.1.10`」是 28 期 verifier 人工核对面（28-03-SUMMARY:122-123 Self-Check 形态），P36 证据记录照此自检。

---

### 3. REL-04 发布门前置复验（config，门禁）

**Analog（P35 收尾树 golden 两门——P36 复验命令与判定形状）：** `35-04-SUMMARY.md:65` 逐字：「**golden 复验（零改动仍复验——34 期裁定延续）**：`bash build/phase24/goldens/run_all.sh` 末行 **ALL rc=0**（13 个渲染测试全 rc=0）；`sha256sum -c golden-freeze-29.sha256` **15 行全 OK**（零非 OK 行）」。tracked 校验面：`native/tests/golden/*.txt`（9 文件）+ `.planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256`。

**门禁原文（ROADMAP:728 逐字）：**「golden / 门禁复验以 Phase 35 结束时的最终代码树为准；任何一项为红即停，不进入 tag。」收尾树 = `0f232c6`（35-04-SUMMARY:89：「其后 .planning 文档增量不影响产品面」——P36 的 REL-03/REL-05 编辑**会**改产品面外文件（.github、pubspec、CHANGELOG、SECURITY.md），planner 须在门禁记录里写明收尾树基点与 P36 编辑的关系：golden 面只覆盖 native/tests/golden 渲染产物，P36 编辑不触及 native/，复验对发布候选树执行即合规）。

**五期 VERIFICATION 全绿面（全部 tracked 已核验）：** `.planning/phases/{31-flke-playlist,32-life-c-5-mpv-dispose,33-life-c-6-method-channel,34-thmb,35-perf}/*-VERIFICATION.md` + 35-VALIDATION.md Per-Task Map。**hosted 腿移交行**（35-04-SUMMARY:112 逐字）：「三平台 hosted CI 腿（真实 libmpv 测试 + integration 的 linux/windows/macOS 跑法）在本阶段**零运行**：分支未推送……移交：推送后 hosted 全绿，或由 Phase 36 发布链的 release.yml 六目标 CI + publish 门在收尾树上闭合」。

**⚠ hosted 腿闭合的口径差（planner 必裁）：** release.yml 的 Dart 测试腿只跑 `packages/mpv_kit` 的 `dart test -x format` + `test/format_matrix_test.dart`（:175-189 / :257-271 / :357-374，对打包 bundle 真实 libmpv）——**不含** flutter-plugin.yml 的 `flutter analyze --fatal-infos` + `flutter test` + integration 腿（flutter-plugin.yml:116-117/:139/:154；触发面 push 仅 main + PR，:8-10）。若按移交字面把 hosted 腿闭合归给 release.yml 六目标，证据记录必须如实标注覆盖差；若要全闭合，需对发布候选提交 dispatch flutter-plugin.yml（workflow_dispatch 面，:11）或推 main/开 PR——顺序与授权归 planner。

---

### 4. REL-04 逐步发布链执行 + 证据记录（service）

**Analog：** 28-03/28-04-SUMMARY（命令级，见 §Analog 映射节）+ 28-04-SUMMARY 的门前 verify 命令形态。

**dry-run 门前命令（28-04-SUMMARY.md:64 逐字——REL-04 pub 门前核查的机器门形状）：**

```
dart run tools/pin_bundles.dart --check | grep -q 'PINS OK tag=v0.1.8 targets=6' && (cd packages/mpv_kit && dart pub publish --dry-run) && (cd packages/mpv_kit_libs && dart pub publish --dry-run) && (cd packages/mpv_kit_video && dart pub publish --dry-run)
```

结果面（28-04-SUMMARY:30 逐字）：「all 3 dry-runs exited `0` (0 warnings, 1 hint each)」——hint = non-incremental version 提示，照实记录不算红。

**发布授权面变化（ROADMAP:730 逐字）：**「门禁全绿即自动发布（用户 2026-12-04 授权，取代「逐次明确 go」规则）；任何失败立即停下汇报，绝不推红。」与 v0.1.8 的 per-checkpoint approve-stable/approve-push/approve-all-three 审计 trail（28-03-SUMMARY:67-70）不同——P36 的证据记录改为**门禁证据链**（每步的前置门输出 + 步本身输出），不是逐次批准记录；但 ROADMAP:722「不为演练『失败即停』而制造真实失败或真实发布」禁止人为演练红。

**证据文档落点先例：** 28-03/28-04-SUMMARY 的「Task Status 表 + 审计 trail + Verification Record + Compliance & Red-Line + Self-Check」五节结构（28-03-SUMMARY:59-128）——P36 发布链 SUMMARY 照此结构落 `.planning/phases/36-rel/`。

---

### 5. REL-05 bundle pin + SECURITY.md SC-3 更新（service，file-I/O）

**Analog A（工具全文——唯一合法重写路径）：** `tools/pin_bundles.dart`。头注（:1-8 逐字）：

```dart
// Pins the release bundles of TAG in packages/mpv_kit_libs/lib/src/bundles.dart.
//
// usage:
//   dart run tools/pin_bundles.dart <tag>      rewrite the pins
//   dart run tools/pin_bundles.dart --check    verify pins against the
//                                              pinned tag's SHA256SUMS (CI)
// Reads the release's SHA256SUMS (published by the release workflow).
// Uses HTTPS_PROXY when set.
```

**数据源约束（:18-21 逐字——tag → Release → pin 顺序的结构性强制证据）：**

```dart
  final url = Uri.https(
    'github.com',
    '/TATboy210/mpv_kit/releases/download/$tag/SHA256SUMS',
  );
```

pin 的输入是 **Release 已发布资产 SHA256SUMS**（:7「published by the release workflow」）——pin 物理上不可能先于 GitHub Release 创建。`--check` 面（:47-74）输出契约：`PINS OK tag=v0.1.10 targets=6`（双向校验：pinned 缺失 :54、值不等 :56-58、多 pin :63-65 都算 FAIL）。重写面（:77-91）只动两个 RegExp 块（`const bundleTag = '...'` 与 `const bundleSha256 = <String, String>{...};`），**prose 注释不在工具重写面内**。

**Analog B（v0.1.9 pin diff——反面先例）：** `886bb35` 只改 `bundleTag` 行 + 4 行 sha（linux 两 sha 与 v0.1.8 相同未变），**doc 注释两处遗留 v0.1.8 陈旧文案**——现 HEAD `bundles.dart:11`「v0.1.8 is the official mpv v0.42.0 base …」与 :25-26「(release v0.1.8 SHA256SUMS)」仍在。**对照正面先例 28-03-SUMMARY:102-103 逐字：**「`HTTPS_PROXY=http://127.0.0.1:7897 dart run tools/pin_bundles.dart v0.1.8` -> `pinned 6 bundles of v0.1.8` (zero hand-edited SHA-256 values). **Doc comments:** Updated `packages/mpv_kit_libs/lib/src/bundles.dart` lines 11–17 and 26–27 from `v0.1.6-pre` to `v0.1.8`, dropping the prerelease promotion note.」——**P36 pin 按 v0.1.8 形状执行：pin 提交内同步更新 prose 注释（:11-16 改写为 v0.1.10 姿态描述、:25-26 的「release v0.1.8 SHA256SUMS」改 v0.1.10），并顺带清掉 v0.1.9 遗留的陈旧文案**；生成数据（tag + sha 值）零手改（ROADMAP:727「只经 `dart run tools/pin_bundles.dart` 重写（不手改）」）。

**pin 四件套验证（28-03-SUMMARY:104-108 逐字形状）：** `--check` → `PINS OK`；`(cd packages/mpv_kit_libs && dart test test/bundle_test.dart)` → `27/27`（bundle_test.dart:459 断言「bundleTarget covers the six release targets only」——六目标集有测试锚）；`flutter analyze packages/mpv_kit_libs` → 0 issues；commit + push。

**SECURITY.md SC-3 现状（:40 逐字——REL-05 改动点）：**

```markdown
| SC-3 | libmpv bundle download chain: `packages/mpv_kit_libs/lib/src/bundles.dart` pins `bundleTag` v0.1.8 and a sha256 per release target; `packages/mpv_kit_libs/hook/build.dart` downloads the pinned tarball at app build time | `dart run tools/pin_bundles.dart --check` | `PINS OK tag=v0.1.8 targets=6` | matches expected (2026-12-03) | verified |
```

改动 = 三处 `v0.1.8` → `v0.1.10` + Actual 列日期戳更新（重跑 `--check` 后照实填）。**联动面（planner 注意）：** SC-1/SC-2/SC-5 行的「matches expected (2026-12-03)」日期戳同批陈旧（SC-1 的 PATCH-DRIFT 行、SC-5 的 anime4k 15/15）——REL-05 逐字只要求 SC-3；其余行是否随发布复验刷新由 planner 裁定（最小读法 = 只动 SC-3，其余行日期戳如实保留并注记）。另 :71 threats_open 印证行（「as of 2026-12-03 at commit `77301cc…`」）为时点声明，pin 更新不改变 threats_open=0 语义。

---

### 6. REL-04 pub.dev 三包发布（service，request-response，不可逆）

**Analog：** 28-04-SUMMARY。**执行形状（:57 逐字）：**「authorizing live dart pub publish --force in strict dependency order (mpv_kit -> mpv_kit_libs -> mpv_kit_video)」——依赖顺序硬约束（`mpv_kit_video` 依赖 `mpv_kit`，pub 消费者路径：mpv_kit_libs 的 hook 在**消费者构建时**下载 pin 的 bundle，故 pin 先于 pub 是消费者取得到 bundle 的前提，ROADMAP:186 同款论证逐字：「pub 发布的源码必须已含钉到 dev.5 的 `bundles.dart`，否则 pub 消费者取不到 dev.5 bundle，所以 pin 提交先于 pub 发布」）。

**发布后 live 验证（28-VERIFICATION.md:164 形状）：** `curl -fsSL https://pub.dev/api/packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}` → 3 × `latest.version == "0.1.10"` + 三包 publish 时间戳顺序。**前置反向核对：** 发布前同 API 应返回 3 × `latest.version == "0.1.9"`（30-02-SUMMARY:86 形状「pub.dev API 3x `latest.version == 0.1.8` rc=0」——证明「上一版」与「本版」分界，防重复发布误判）。

**dry-run 输出面（28-04-SUMMARY:56 逐字）：**「`PINS OK tag=v0.1.8 targets=6`; all 3 dry-runs exited `0` (0 warnings, 1 hint each); automated verify exited `0`」。

---

### 7. SI 出货面验收采样（utility，PROVISIONAL——planner 裁定点）

**移交原文（35-BASELINE.md:193-205 §9 摘录逐字）：**

```markdown
**新事实（35-03 归因窗 §7.3 派生面 1 + release.yml:17）：**
…
2. **发布产物工具链 = CI 钉定 3.50.0**（release.yml:17 `FLUTTER_VERSION: 3.50.0`），非本地测量所用
   的 3.50.3——本地 FAIL 判定的工具链面不出货。

**编排器临时处置（PROVISIONAL，用户返回后可改）：** 本地 SI FAIL 判定维持不撤（严格读法照旧）；
新增注释：SI 门在**出货面**的验收 = P36 期用 CI 同版工具链（3.50.0）构建的 release 样本补一次
小采集（预期 ≈v0.1.1 形态 → SI 门可达）——该项列入 P36 计划输入。备选（未取）：钉回本地工具链
重采基线（今日三 run 作废，~1h 重工）；不加注维持原样（发布面问题留给 P36）。
```

**⚠ 引用漂移警示（映射时已核验）：** §9 所引「release.yml:17 `FLUTTER_VERSION: 3.50.0`」**不成立**——`release.yml` 全文无 FLUTTER_VERSION（`git log -S FLUTTER_VERSION` 对 release.yml 零历史；其 Dart 腿用 `dart-lang/setup-dart@v1` :175/:257/:357）。该 pin 实际位于 **`flutter-plugin.yml:17`**（`FLUTTER_VERSION: 3.50.0`）与 `macos-route.yml:19`。移交的**事实**（CI 钉定 3.50.0）成立，**file:line 锚点**错——P36 计划引用一律改锚到 flutter-plugin.yml:17 并注记 35-BASELINE §9 的漂移。

**方法先例（role-match 理由）：** 采样协议照 v0.1.1 门禁口径（`.planning/v0.1.1/BASELINE.md:18-20` 逐字：「`Get-Process` `WorkingSet64` and `PrivateMemorySize64` every 5 s for 600 s … Working Set is the gate metric; private memory is recorded for attribution only」）；「CI 同版工具链」的单变量隔离方法先例 = 35-BASELINE §7.3 C1' 排除法（v0.1.1 树 × 当前工具链 × 同 DLL 字节，:155-162）——但 C1' 隔离的是**本地工具链变量**，「CI 同版 3.50.0 构建出货样本」无仓内执行先例（见 No Analog Found）。

**落点建议（见 §P36 特有注意 2）：** 采集对象 = Flutter 3.50.0 本地 `flutter build windows --release` 的 example 样本（v0.1.1 口径：HUD 可见、`MPV_KIT_EXAMPLE_AO=null`、10 min 稳定窗）；**无任何 CI 腿产出 release example app 产物**（flutter-plugin.yml 腿是 `flutter build --debug` :68 + 测试），故「release 样本」只能本地构建，3.50.0 需本地可切（fvm/直装）——planner 裁定工具面。

---

### 8. REL-04 失败即停汇报记录（config）

**Analog（「停下汇报已履行」的逐字形态——P35 SI FAIL 裁定节）：** `35-BASELINE.md:183-191` 摘录逐字：

```markdown
## Gate 判定（用户裁定，2026-12-18 逐字）

**裁定：「SI 读法（严格）」** —— 250 MB 硬门按 SI 读法（250 MB = 238.42 MiB）判定。
三 run 峰值 244.5 / 248.2 / 244.9 MiB 全部超门 6.1 / 9.8 / 6.5 MiB（27/64/39 样本越线）→
**判定：FAIL（停下汇报已履行——本节即汇报记录；未调参、未重跑）**。
```

**移植方式：** P36 任一步红的汇报记录 = 同形态节（门名 + 判定 + 「停下汇报已履行——本节即汇报记录」+ 未重跑未调参声明 + 停在何步 + 后续未执行的步清单），落发布链 SUMMARY；REL-04 SC3 的「未推送红色提交、未在门禁未绿时执行对外发布动作」对照面 = `git log`/`gh` 状态快照（unpushed commit 数、无新 tag/Release/pin/pub 动作证据）。

---

## Shared Patterns

### S0. 保护面纪律——release.yml 属 .github，REL-03 授权来源逐字
**Source:** ROADMAP:715（SC1 原文）+ ROADMAP REL-03 条目 REQUIREMENTS.md:138
**Apply to:** REL-03 全部编辑

`.github` 保护面的本阶段授权来源 = ROADMAP REL-03/SC1 条目本身（ROADMAP:715 逐字：「`release.yml` 的 publish job 不再无条件带 `--prerelease`（当前 `gh release create` 处的第 425 行）；GitHub Release `v0.1.10` 以 stable + Latest 出现在 Releases 页面，不再依赖手工 `gh release edit <tag> --prerelease=false --latest` 转正」）。**授权范围仅限 publish job 的 Release 创建参数面（:431-:434）；六目标构建腿、资产自证面（:397-426）、concurrency 面（:386-391）不在授权内——零触碰。**

### S1. 发布链顺序的结构性强制（tag → Release → pin → pub 不可换）
**Source:** tools/pin_bundles.dart:7/:18-21（pin 输入 = 已发布 SHA256SUMS）+ ROADMAP:726（「bundle pin 提交先于 pub 发布」）+ 28-VERIFICATION.md:141（时间戳证明）+ ROADMAP:186（v0.1.8 论证逐字）
**Apply to:** REL-04 全链

**只有 pub 是不可撤回步**（ROADMAP:725）；tag/Release/pin 均可撤销（23-03-PLAN.md:115 逐字：「pin 指向与 release 转正都是一次元数据操作（gh release edit --prerelease=false 即转正；删除预发布 tag 即回退）」）。**结构性强制：** pin 的数据源是 publish job 发布的 SHA256SUMS → pin 必在 Release 后；pub 源码须含新 pin → pub 必在 pin 提交后。故 **tag →（六目标 CI + publish job）→ pin 提交 → pub** 四步顺序无裁量空间；裁量只在**门前**（golden/VERIFICATION/SI 采样在 tag 前）与 branch push 时刻（origin 须含发布候选 HEAD——映射时 origin = `16d03d3` 已推送，见分支核对节；35-04-SUMMARY:88 的「未推送」为写作时点状态）。tag 打在**发布候选 HEAD**（含 REL-03 编辑与 bump），不在收尾树 `0f232c6` 本身——门禁复验对象是收尾树，tag 对象是候选树，两树差异 = P36 的 .github/pubspec/CHANGELOG/SECURITY.md 增量（planner 在门禁记录写明此两树关系）。

### S2. 生成数据零手改 + 自证流程不变
**Source:** ROADMAP:727（「`bundles.dart` 只经 `dart run tools/pin_bundles.dart` 重写（不手改），sha256+MANIFEST 自证流程不变；PATCH-DRIFT 字节级门禁不变」）+ release.yml:412-425（publish 自证面）+ 28-03-SUMMARY:102（zero hand-edited SHA-256 values）
**Apply to:** bundle pin + REL-03 编辑 + 全阶段

prose 注释更新（§5）与生成数据重写是两类动作：前者手改合法（v0.1.8 先例），后者只经工具。PATCH-DRIFT 门（`bash tools/check_patches.sh` → `PATCH-DRIFT OK base=b0841e8c… patches=7`）在发布门前照 30-02 形状复跑（30-02-PLAN:21 逐字含该命令与代理前提「online via relay 127.0.0.1:7897」——pin/check/PATCH-DRIFT 三者都需网络，an unreachable relay is a halt）。

### S3. 门前核查清单形态（机器门 grep 串）
**Source:** 28-04-SUMMARY.md:64（verify 命令链）+ 30-02-PLAN.md:21（门输出契约逐字：「pin_bundles --check -> PINS OK tag=v0.1.8 targets=6 (exit 0); … check_patches.sh -> PATCH-DRIFT OK base=… patches=7 (exit 0); bundle_test -> rc 0 with `+27: All tests passed!`; pub.dev API -> all three packages latest.version 0.1.8」）+ 35-04-SUMMARY:100-104（verify 门字面短语自捕先例：「门的意图（字面收据串在档）本就满足，措辞对齐后三门重跑全过」）
**Apply to:** pub 前门前 + 全链每步

每门 = 一条可 grep 的输出契约串 + exit code；清单见 §P36 特有注意 1。

### S4. 诚实记录 + PROVISIONAL 标注
**Source:** 35-BASELINE §9 标题（「PROVISIONAL，用户返回后可改」）+ 35-SECURITY honesty note 形态（31-SECURITY.md:54 逐字形态「It is NOT a claim that the whole repository is secure」）+ ROADMAP:720（「不为演练『失败即停』而制造真实失败或真实发布」）
**Apply to:** SI 采样 + 证据记录

SI 采样未获用户确认前保持 PROVISIONAL 标注入计划（「P36 计划输入 += CI 3.50.0 release 工具链小采集（BASELINE §9 PROVISIONAL，待用户确认）」35-04-SUMMARY:89 逐字）；执行时 coverage/口径照实（单次采集、无误配丢弃记附录照 35-BASELINE §7.4 形态）。

---

## §P36 特有注意（planner 专节）

### 1. 不可逆步的门前核查清单形态（pub.dev 前，逐项可 grep）

按 S3 形态，pub 门前清单（每项带命令 + 期望串 + 判定来源行）：

| # | 门 | 命令（形态） | 期望输出 | 来源 |
|---|----|--------------|----------|------|
| 1 | 六目标 CI + publish 全绿 | `gh run view <run-id>` | 7/7 jobs success（6 腿 + publish） | 28-03-SUMMARY:80-87 形状 |
| 2 | golden 复验（收尾树） | `bash build/phase24/goldens/run_all.sh` + `sha256sum -c golden-freeze-29.sha256` | ALL rc=0；15 行全 OK | 35-04-SUMMARY:65 |
| 3 | 五期 VERIFICATION 全绿 + hosted 腿闭合证据 | 读五个 VERIFICATION + run 记录 | 全绿 + hosted 行闭合方式注记 | §3 口径差 |
| 4 | SHA256SUMS 与 API digest 一致 | `curl …/releases/download/v0.1.10/SHA256SUMS` + GitHub API asset digest 对照 | 7/7 bit-for-bit | 28-VERIFICATION:149 |
| 5 | pin 工具校验 | `dart run tools/pin_bundles.dart --check` | `PINS OK tag=v0.1.10 targets=6` | pin_bundles.dart:73 |
| 6 | bundle 完整性套件 | `dart test test/bundle_test.dart` | `+27: All tests passed!` | 28-03-SUMMARY:106 |
| 7 | pin 提交已推送（先于 pub） | `git log origin/feat/mpv-master-upgrade` | pin commit 在远端 HEAD 祖先内 | 28-VERIFICATION:141 时间戳先例 |
| 8 | pub dry-run ×3 | `(cd packages/mpv_kit && dart pub publish --dry-run)` ×3 | exit 0, 0 warnings（1 hint 照实记） | 28-04-SUMMARY:64 |
| 9 | pub 上界反向核对 | `curl -fsSL https://pub.dev/api/packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}` | 3 × `latest.version == "0.1.9"`（证明 0.1.10 未发布过） | 30-02-SUMMARY:86 形状 |
| 10 | REL-05 文档面就位 | `grep` 三 CHANGELOG `## 0.1.10`（mpv_kit_libs 为新增节）+ SECURITY.md SC-3 行含 v0.1.10 + README 状态行 0.1.10 | 全命中 | REL-05 + §2 增量 |
| 11 | 一致性门 | `dart run tools/check_consistency.dart` | `CONSISTENCY: all invariants hold` | §2（12 命名 + 末行） |
| 12 | 三包版本互等自检 | `grep '^version:' packages/*/pubspec.yaml` | 3 × `0.1.10` | 28-03-SUMMARY:122（check_consistency 不校验此项，人工门） |

任何一项红 → 停（S4 汇报形态），tag/Release/pin/pub 一步都不进（ROADMAP:717）。

### 2. SI 验收采样的落点建议

- **先后：** 建议置于**发布门前、tag 前**（门禁纪律「任何一项为红即停，不进入 tag」ROADMAP:728 的自然延伸——SI 判定属门禁输入；若采在 Release 后，红结论将落在一个已创建的 Release 上，虽可撤销但违背门前门形态）。PROVISIONAL 状态未获用户确认时：planner 二选一——(a) 待用户确认后纳入门禁；(b) 作为条件任务排入计划但标注「用户确认前不执行」，**不得**在未确认时静默跳过或静默执行。
- **构建面事实（已核验）：** 无 CI 腿产出 release-mode example 产物（flutter-plugin.yml:68 是 `--debug`）；「CI 同版工具链」的落地 = 本地用 Flutter **3.50.0**（flutter-plugin.yml:17 锚点，非 35-BASELINE §9 所写的 release.yml:17）构建 release 样本。工具链可切性（fvm/直装 3.50.0）是 planner 裁定的前置检查项。
- **口径：** v0.1.1 门禁口径（WS 门 + Private 归因、10 min、单次采集声明、误配丢弃记附录）；SI 读法照 35-BASELINE Gate 判定（250 MB = 238.42 MiB）。**判定是「出货面验收」不是撤回 P35 FAIL**——35-BASELINE §9 逐字「本地 SI FAIL 判定维持不撤」。

### 3. tag / Release / pin / pub 先后不可换（浓缩）

`push 分支 → tag（候选 HEAD）→ 六目标 CI + publish job 创建 Release → pin 提交（读已发布 SHA256SUMS；prose 注释同步更新）→ push pin → pub 依赖顺序 ×3`。顺序证据链：pin_bundles.dart:7/:18-21（数据源）+ ROADMAP:726（pin 先于 pub）+ ROADMAP:724-727（四条阶段注意原文）。**tag 前须保证 origin 已含发布候选 HEAD**——映射时 origin = `16d03d3`（reflog「update by push」2026-12-18 21:40 +0800），未推送增量仅 planning 文档，pre-tag push 体量极小；35-04-SUMMARY:88 的「分支未推送」是写作时点状态，已过时（见分支核对节）。push 本身不是对外发布动作（ROADMAP:717 列举的对外动作 = tag / Release / pin / pub），且推送该分支不触发 CI（三 workflow 触发面：tag / main+PR）——hosted 腿闭合仍靠 P36 发布链腿或显式 dispatch；dispatch 与否归 planner（§3 口径差）。

---

## No Analog Found

| 交付物 | Role | Data Flow | Reason / Planner 指引 |
|------|------|-----------|------------------------|
| SI 采样的「CI 同版工具链（3.50.0）出货样本构建与采集」 | utility | batch | **仓内零执行先例**：方法面有 C1' 单变量排除法（35-BASELINE §7.3）与 v0.1.1 采样协议，但两者对象都是本地工具链/本地树；「以 CI 钉定版本为自由变量在发布候选树上采集」无先例。风险吸收建议：照 C1' 记录形状（配置四元组 + 前后数值 + 恒等式核对）落档；工具链版本写进头注（BASELINE.md:7「Flutter: 3.47.9 stable / Dart 3.13.7」形状）；方差门槛不适用（单次小采集 + §7.4 误配附录形态即可，除非用户确认时另设门槛）。

其余 7 个交付物全部有仓内先例；本阶段无「机制无先例」文件。

---

## Metadata

**Analog search scope:** `.github/workflows/`（release.yml 全文、flutter-plugin.yml、native-verify.yml 触发面）、`tools/`（pin_bundles.dart、check_consistency.dart 全文）、`SECURITY.md`、`packages/mpv_kit_libs/lib/src/bundles.dart` + `test/bundle_test.dart` 关键行、`.planning/milestones/v0.1.8-phases/28-legal/`（28-03/28-04-SUMMARY、28-VERIFICATION 关键节）、`.planning/milestones/v0.1.9-phases/`（29-01-SUMMARY/29-TRIAGE IN-01 行、30-context7 门面）、`.planning/phases/35-perf/`（35-04-SUMMARY、35-BASELINE §7-§9）、`.planning/{ROADMAP,REQUIREMENTS,PROJECT,MILESTONES,STATE}.md` 关键节、git 提交考古（acefae1/886bb35/35a2025/6cda92d/8f3076c/92a4012 diff + tag 对象类型 + `git log -S` FLUTTER_VERSION）
**Files scanned:** 约 30 个（git log/grep/show 12 次 + git ls-files/check-ignore/cat-file 5 次 + 全文/分段 Read 10 次 + check_consistency.dart 实跑 1 次（只读校验器，12 不变量全绿））
**Tracked-source gate:** 模拟面全部 tracked（逐一核验，见文件头）；两个 untracked 陷阱（30-SUPPLY-CHAIN-EVIDENCE.md LOCAL-ONLY、35 期 evidence/ 与 run_all.sh）已排除并注明。
**Line drift note:** ① `release.yml` 的 `--prerelease`：ROADMAP SC1 锚点 :425 = tag v0.1.9 时刻；当前 HEAD `16d03d3` 为 **:433**（gh release create :431、notes :434）——8f3076c（+6 行 concurrency）与 92a4012（+8 行 apt 缓解）所致；28 期锚点 :417/:419。② 35-BASELINE §9 的「release.yml:17 FLUTTER_VERSION」引用不成立，实锚 `flutter-plugin.yml:17`（release.yml 无 FLUTTER_VERSION，Dart 腿用 setup-dart）。③ P36 计划一律按 HEAD 行号引用并注记两处漂移。
**版本面现状（映射时核验）：** 3 pubspec = 0.1.9；mpv_kit / mpv_kit_video CHANGELOG 已有 `## 0.1.10` 节（P31-35 累积）；**mpv_kit_libs CHANGELOG 无 0.1.10 节**（bump 须新建）；bundles.dart `bundleTag = 'v0.1.9'`（:17）+ prose 注释两处遗留 v0.1.8 文案（:11-16、:25-26）；SECURITY.md SC-3 行 = :40（三处 v0.1.8 + 日期戳 2026-12-03）；check_consistency 12 不变量全绿。
**Pattern extraction date:** 2026-12-18
**Planner 输入衔接:** 裁定面清单——(a) REL-03 的 `--latest` 写法（显式 flag vs 自动指派）与 notes 串改写文本；(b) SI 采样纳入门禁的方式（PROVISIONAL 待确认：待确认后入 / 条件任务）与工具链可切性前置；(c) hosted 腿闭合口径（release.yml 六目标腿 vs 补 dispatch flutter-plugin.yml）；(d) SECURITY.md SC-1/SC-2/SC-5 日期戳是否随 SC-3 同批刷新。本文件只供形状与先例，不定裁定。
