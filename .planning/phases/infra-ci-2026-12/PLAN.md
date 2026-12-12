---
phase: infra-ci-2026-12
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - .github/workflows/native-verify.yml
  - .planning/phases/infra-ci-2026-12/DECISIONS.md
  - .planning/phases/infra-ci-2026-12/PLAN.md
autonomous: false
estimate:
  tokens: 24000
  tasks: 3
  confidence: high
must_haves:
  truths:
    - "三个登记缺陷一次修复、恰一个提交（ci(infra): restore integration shards and stage windows DLL deps），且只触及 .github/workflows/native-verify.yml 一个文件：MD-01（linux 集成分支去掉第二个 `cd example`——bash -e 下第二步确定性死在 real_plugin_test 之后、stale_handle 从未在 linux 腿启动）、WINDOWS #14（windows 原生套件前按 #12 在档选项补 staging：ntldd -R prefix/bin/libmpv-2.dll 的完整 msys2 闭包 → stage-native/ 并 PATH 前置，套件启动不再依赖 runner 镜像漂移）、GAP-H2（integration-test job 的 macos shard 恢复——matrix 条目按 3d127e5 删除前的原样（runner macos-15 / artifact libmpv-verify-macos-macos-macos-15 / libname libmpv.2.dylib）加回并带 `continue-on-error: true`；needs 保持 [linux, windows, hwdec-samples] 不变——绝不回退 3d127e5 的解耦，GAP-H2 零步取消不得再 skip-gate linux/windows 腿）"
    - "EXP 重算并显式声明：门禁腿集不变 = linux build ×2（ubuntu-24.04 / ubuntu-24.04-arm）+ windows build ×2（windows-2025 / windows-11-arm）四条 Dart 腿 + integration-test 门禁两腿（linux / windows）= **EXP=6**；recorded-not-gated 集合从 2 条（macos-15 / macos-15-intel Dart 腿）增至 3 条（+ 恢复的 macos-15 integration shard——RULING HOSTED-LEGS pending(GAP-H2) 记录不门禁；needs 解耦下 macos artifact 缺失/迟到的 shard 红腿只记录、不使 workflow 红）"
    - "修复不越界：native/、goldens（build/phase24/goldens、golden-freeze-29 清单）、产品代码、pubspec、tools/ 零改动；macos 死分支（integration-test 步内 macos case 与 macOS branch-libmpv 步）除 shard 恢复使其复活外零触碰；无任何无关 workflow 重构"
    - "本地门在新尖端重走全绿（含 deferred-items 在档的机器负载敏感如实记账）：dart analyze/test（mpv_kit）、flutter analyze/test（mpv_kit_video）、golden `ALL rc=0` + sha256 15/15、api_freeze 零变化"
    - "推送闸门是阻塞式人工裁定（Task 3 checkpoint:decision, blocking-human）：未经用户按闸门时审阅的尖端 sha 批准，绝不 git push、绝不 gh workflow run；本周期单次派发预算 = 一次 workflow_dispatch、attempt=1、零 rerun；DECISIONS § 节按 33-07 §B 形制落盘但**裁定前不提交**"
    - "STATE 注记只经 `state update` 写入，绝不手编 state.json"
  artifacts:
    - path: ".github/workflows/native-verify.yml"
      provides: "三缺陷修复：linux stale-handle 腿可运行、windows 原生套件 DLL 闭包自举、macos integration shard 恢复（记录不门禁）"
      contains: "continue-on-error: true"
    - path: ".planning/phases/infra-ci-2026-12/DECISIONS.md"
      provides: "§ 推送闸门小节（33-07 §B 形制）：范围清单、拟批尖端、job 枚举、EXP=6、派发纪律——裁定前不提交"
      contains: "EXP=6"
  key_links:
    - from: ".planning/WINDOWS.md"
      to: ".github/workflows/native-verify.yml"
      via: "#12/#14 在档的 windows dependency-DLL staging 选项与 0xc0000135 第三次复发签名（8/21 套件 = render_vk_smoke* / stream_bridge / render_d3d11_smoke*）"
    - from: ".planning/phases/33-life-c-6-method-channel/33-REVIEW.md"
      to: ".github/workflows/native-verify.yml"
      via: "MD-01 的行号定位（:333-334）与建议修复形（去第二个 cd example；windows 分支单 cd + 裸命令为正确模式）"
    - from: ".planning/phases/33-life-c-6-method-channel/33-DECISIONS.md"
      to: ".planning/phases/infra-ci-2026-12/DECISIONS.md"
      via: "RULING INFRA defer / GAP-H2 / RULING HOSTED-LEGS two-shard basis 与 §B 形制先例；恢复 shard = 本周期用户已授权的受保护 .github 改动"
  prohibitions:
    - statement: "未经 Task 3 阻塞式检查点的用户尖端 sha 批准，不得执行 git push、gh workflow run 或任何对外动作；批准前 DECISIONS.md 不提交"
      status: unresolved
    - statement: "本周期派发预算 = 一次：attempt 必须 = 1、零 rerun、零重推；红腿照实入账交用户裁定，绝不改测试/守卫/workflow 去换绿腿"
      status: unresolved
    - statement: "修复只动 .github/workflows/native-verify.yml 且恰三处：native/、goldens、产品代码、pubspec、tools/、macos 死分支语义零触碰；needs 行逐字不变"
      status: unresolved
---

<objective>
Route A pending-fact 清算的授权跨阶段 CI-gates 迷你周期：修复 WINDOWS.md 在档的三个 `.github` 登记缺陷（33-REVIEW MD-01 linux 集成腿 `cd example` 重复；WINDOWS #14 windows 原生套件 0xc0000135 DLL_NOT_FOUND 第三次复发——按 #12 在档选项 stage 依赖 DLL；33-DECISIONS GAP-H2 macos integration shard 恢复、记录不门禁），然后在新尖端重走本地推送闸门，在阻塞式检查点呈报拟批尖端与派发内容——下一次（也是本周期唯一一次）派发同时携带 MD-02 产品修复与可工作的 integration shards。

Purpose: 三缺陷全部有在档裁定指向本周期（RULING INFRA defer → WINDOWS #14「follow-up = user-authorized fix cycle」；MD-01 deferred 条目「needs a user-authorized workflow change, a re-walked push gate, and a new dispatch」；GAP-H2「恢复 shard = 经用户授权的受保护 .github 改动」）。本迷你周期非 roadmap phase：STATE 只经 `state update` 注记。

Output: `ci(infra)` 修复提交一个；`DECISIONS.md` § 推送闸门小节（不提交，待裁定）；检查点呈报（拟批尖端 sha + job 枚举 + 期望门禁腿）。
</objective>

<context>
@.planning/WINDOWS.md（#12 DLL-staging 在档选项、#14 第三次 0xc0000135 复发——run 48962727631，Ok 10/Fail 8/Skipped 3）
@.planning/phases/33-life-c-6-method-channel/33-REVIEW.md（MD-01 全文与建议修复形）
@.planning/phases/33-life-c-6-method-channel/33-DECISIONS.md（RULING INFRA defer、GAP-H2、RULING HOSTED-LEGS two-shard basis、§B 推送闸门形制先例、EXP=6 实测口径）
@.planning/phases/33-life-c-6-method-channel/deferred-items.md（MD-01 条目 + 机器负载敏感记账先例：full dart test 非 reliably green，具名门禁为准）
@.github/workflows/native-verify.yml（三处修复落点：integration-test job 头注释 :233-238 / matrix :241-256 / linux case :333-334 / windows smoke 步 :830-834；Dart staging 步 :835-844 是 ntldd 机制先例）
</context>

<tasks>

<task id="1" type="auto">
  <name>三缺陷修复——恰一个提交，只触及 native-verify.yml</name>
  <files>.github/workflows/native-verify.yml</files>
  <behavior>
    **Edit A（MD-01，linux case :333-334）**：第二行 `cd example && xvfb-run -a flutter test integration_test/stale_handle_test.dart -d linux` → `xvfb-run -a flutter test integration_test/stale_handle_test.dart -d linux`（同一 run: 块内 cwd 已在 example/；windows 分支 :351-353 的「单 cd + 裸命令」为正确模式，不动）。

    **Edit B（WINDOWS #14，windows job render_vk smoke 步 :830-834）**：`meson setup tests-out native/tests` 与 `meson test` 之间插入 DLL 闭包 staging（复用本文件 Dart staging 步 :835-844 的已验证 ntldd 机制，纯加行）：
    ```yaml
              # WINDOWS #12/#14 (infra-ci 2026-12): the libmpv-loading suites
              # (render_vk_smoke*, stream_bridge, render_d3d11_smoke*) resolve
              # libmpv-2.dll and its transitive msys2 closure at process start;
              # since run 48805988907 part of that closure no longer resolves from
              # PATH (0xc0000135 STATUS_DLL_NOT_FOUND, 8/21 suites, deterministic
              # across 48841230651/48962727631 while 48589215323 was green on the
              # same workflow — runner-image drift). Stage the full closure the
              # same way the Dart-test step below does and put it ahead of the
              # system PATH, so suite startup stops depending on image drift.
              mkdir -p stage-native
              ntldd -R prefix/bin/libmpv-2.dll | tr -d '\r' \
                | grep -iE '[\/](clang64|clangarm64)[\/]bin[\/]' \
                | sed -E 's/.*=> (.*) \(0x[0-9a-fA-F]+\)$/\1/' \
                | while read -r dll; do cp "$(cygpath -u "$dll")" stage-native/; done
              ls stage-native
              export PATH="$PWD/stage-native:$PWD/prefix/bin:$PATH"
    ```
    （grep 过滤已覆盖 CLANG64/CLANGARM64 两个 matrix 腿；空结果时行为退化为现状——无新增失败面。）

    **Edit C（GAP-H2 shard 恢复，integration-test job :233-238 注释与 :253-255 matrix 注释）**：
    - needs 行 `needs: [linux, windows, hwdec-samples]` **逐字不动**；其上 5 行注释替换为 8 行新注释（needs 保持解耦的理由 + shard 已恢复为记录不门禁 + 恢复门禁的条件）。
    - matrix 的 3 行 GAP-H2 注释替换为：4 行新注释 + 按 3d127e5 删除前原样的条目 + `continue-on-error: true`：
    ```yaml
              # GAP-H2: macos shard restored (infra-ci 2026-12), RECORDED-not-gated:
              # continue-on-error=true keeps the workflow green when the hosted
              # macos build is cancelled or its artifact lags (needs is decoupled);
              # rows are data points pending(GAP-H2) per RULING HOSTED-LEGS.
              - runner: macos-15
                target: macos
                artifact: libmpv-verify-macos-macos-15
                libname: libmpv.2.dylib
                continue-on-error: true
    ```
    - 步内 macos case 分支（:336-349）与 macOS branch-libmpv 步（:384-416）本身零改动（shard 恢复使其复活即全部目的）。
  </behavior>
  <verify>
    自动断言（全部通过才算 done）：
    1. 提交恰触及一个文件：`git show --name-only --format: HEAD` 输出恰为 `.github/workflows/native-verify.yml`。
    2. 行数断言：`git show --numstat --format: HEAD` == `34  9  …native-verify.yml`（+34/−9：Edit A +1/−1、Edit B +16/−0、Edit C +17/−8）。`git show -U0` 的全部 hunk 头落在且仅落在三个具名区域（integration-test job 头+matrix、linux case 第二行、windows smoke 步内）。
    3. MD-01 断言：「Real-plugin integration test」步的 run 块内 `cd example` 恰出现 1 次（linux case 第一行）；`grep -c 'cd example && xvfb-run'` 文件级计数不变（其余 linux 步各自独立 shell、原样正确）。
    4. GAP-H2 断言：`grep -n 'needs: \[linux, windows, hwdec-samples\]'` 恰 1 行且内容逐字不变；integration-test matrix 条目恰 3 个（linux/windows/macos）；matrix 内 `continue-on-error: true` 恰 1 处；macos 条目三字段与 3d127e5 删除前逐字相等（`git show 3d127e5^:.github/workflows/native-verify.yml` 对照）。
    5. WINDOWS #14 断言：windows smoke 步含 `stage-native` staging（ntldd 行）且位于 `meson test` 之前；Dart staging 步（stage/ 版）逐字不变。
    6. YAML 语法可解析（python -c yaml.safe_load 或等价）；steps/jobs 顶层键数与基线一致（零 job 增删）。
    7. 保护面：`git show --name-only HEAD` 无 native/、tools/、packages/、pubspec、goldens 路径。
  </verify>
  <fails_when>任何断言失败；提交触及第二文件；needs 行有 diff；macos 条目字段与删除前不一致；出现无关重构（步重排、注释改写超出三处）。</fails_when>
  <done>提交 `ci(infra): restore integration shards and stage windows DLL deps` 在 feat/mpv-master-upgrade 上，七项断言全绿，hash 记入 Task 2 呈报。</done>
</task>

<task id="2" type="auto">
  <name>新尖端本地闸门重走 + § 推送闸门小节落盘（不提交）+ STATE 注记</name>
  <files>.planning/phases/infra-ci-2026-12/DECISIONS.md</files>
  <behavior>
    1. yml sanity 断言（打印证据）：matrix 枚举（linux ×2 / windows ×2 / macos ×2 build 腿 + integration-test ×3 shard）；EXP=6 显式复述；无重复 `cd example`（断言 3 复跑）；提交 numstat +34/−9 复跑。
    2. `cd packages/mpv_kit && dart analyze --fatal-infos && dart test`——全套件。**在档先例如实适用**（deferred-items 2026-12-12）：dispose_probe C5-PROBE 行数条对机器负载敏感、全套件非 reliably green——若该 suite 因行数条红：逐行记录行数、对照在档条目定性为既有机器态（非本周期回归），再单跑 `dart test test/dispose_probe_test.dart` 之外的具名门禁佐证；除此之外任何红 = STOP 呈报，绝不调测试换绿。
    3. `cd packages/mpv_kit_video && flutter analyze --fatal-infos && flutter test`。
    4. golden：`bash build/phase24/goldens/run_all.sh` 末行 `ALL rc=0`；仓库根 `sha256sum -c .planning/milestones/v0.1.9-phases/29-bugcln/evidence/golden-freeze-29.sha256` 全 15 行 OK。
    5. api_freeze：`dart test test/api_freeze_test.dart` 绿 + `git diff 7fcc4ed -- <player.dart> <api_freeze_test.dart>` 零 diff（33 §B 同基线）。
    6. 追加 `## §. 推送闸门——授权清算周期、单次派发`（33-07 §B 形制）到 `.planning/phases/infra-ci-2026-12/DECISIONS.md`：待推送清单（`git log --oneline origin/feat/mpv-master-upgrade..HEAD` 逐提交 `git show --stat`，含 33 复审修复链 be649bd..9945ecd + 本周期提交）；拟批尖端 40 位 + 7 位短 sha；job 枚举（build 6 腿 + integration-test 3 shard，其中 macos shard continue-on-error）；**EXP=6 显式重算声明**；recorded-not-gated 集合（macos-15 / macos-15-intel Dart 腿 + macos-15 integration shard）；已知风险四类（陈旧地址真实崩溃、windows 原生红腿——staging 修复未被托管 run 验证前按红腿记账、慢 runner、GAP-H2 shard 红腿只记录）；派发纪律（一次 dispatch、attempt=1、零 rerun、推送只快进）；**文件保持未提交**（批准后裁定行随 docs 提交落盘）。
    7. STATE 注记：`gsd_run`/`gsd-tools` 的 `state update` 写入闸门等待状态（字段=infra_ci_gate，值含拟批短 sha 与 pending-ruling 标记）；绝不手编 state.json。
  </behavior>
  <verify>golden 末行 `ALL rc=0`；sha256 15/15 OK；两个 analyze 零问题；api_freeze 绿且基线零 diff；§ 小节含拟批尖端两形 sha 与 EXP=6；`git status` 显示 DECISIONS.md 为未提交修改；state.json 经 state update 更新（updated_at 变化、无手编痕迹）。</verify>
  <fails_when>golden/sha256/analyze/test/api_freeze 任一失败且不属 deferred-items 在档机器态签名；§ 小节缺尖端 sha 或 EXP 声明；DECISIONS.md 被提交；state.json 被手编。</fails_when>
  <done>全部门禁数字呈报、§ 小节落盘未提交、STATE 注记完成、Task 1 提交 hash 与拟批尖端冻结。</done>
</task>

<task id="3" type="checkpoint:decision" gate="blocking-human">
  <name>推送闸门——阻塞式人工裁定（单次派发预算）</name>
  <behavior>STOP。按 checkpoint_return_format 呈报：拟批尖端 sha（40 位 + 7 位短）、派发将运行的内容（job 枚举 + 期望门禁腿 EXP=6 + recorded-not-gated 集合）、待推送提交清单摘要、本地门禁数字。批准语义 = 接受该尖端快进推送 + 唯一一次 workflow_dispatch（attempt=1）；批准后继续流程只允许触及 .planning/ 的文档提交（裁定行落盘）再推送派发。暂缓语义 = RULING PUSH: hold。任何情况下未经批准不 push、不 dispatch。</behavior>
  <options>
    - approve（推荐）——批准尖端快进推送 + 单次派发（后续 continuation 落盘裁定行 → 推送 → `gh workflow run native-verify.yml` 一次）
    - hold——暂缓；尖端保持本地，DECISIONS § 小节追加 RULING PUSH: hold
    - revise——修复内容需调整；停回 Task 1 重走（消耗预算前重走闸门）
  </options>
  <auto_select>无（blocking-human，绝不自动批准）</auto_select>
</task>

</tasks>

<verification>
1. Task 1 七项断言 + Task 2 全部门禁数字绿（或 deferred-items 在档签名如实记账）。
2. `git log origin/feat/mpv-master-upgrade..HEAD --oneline` 清单 = 33 复审修复链 + 本周期提交，无意外路径。
3. DECISIONS.md 未提交、含 § 小节；state.json 含 state update 注记。
4. 停在检查点——远端与派发零动作。
</verification>

<success_criteria>
三缺陷修复已提交（恰一文件、+34/−9、三处具名区域）；新尖端本地门禁重走完成并呈报（EXP=6 重算声明在案）；§ 推送闸门小节落盘未提交；阻塞式检查点呈报拟批尖端与派发内容；推送/派发零执行。
</success_criteria>
