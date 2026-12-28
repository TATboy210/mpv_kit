---
phase: 38-subi
plan: 04
subsystem: testing
tags: [subtitles, sanitizers, ci, libmpv, probe, sub-lines, mpv#19053, SUBI-03]

# Dependency graph
requires:
  - phase: 38-subi
    provides: U-A 用户裁定（a-prime，编排者派发前核对）；38-02 已返回并记账（d57a676）
provides:
  - "「U-A 裁定」小节（任务 1）"
  - "tools/sub_lines_probe.c（C11，退出码 0/1/77）——全仓库唯一读 sub-lines 的代码，sanitizers job 专用探针"
  - ".github/workflows/native-verify.yml sanitizers job 新步骤「Record sub-lines probe under sanitizers (record-only)」（只记录不判定）"
affects: [38-05, 38-06]

# Actuals (#2632) — chars/4 over the realized diff: probe 11380 B + inserted workflow block 791 B.
# commits = git rev-list --count d57a676..HEAD = 2：其中 1 条是编排者的计划勘误提交 45ed90e（docs，不属于本计划的任务提交），本计划自己的任务提交 1 条（623fd6f）。
actuals:
  tokens: 3043
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: ["记录型 CI 步骤：编译行在 set +e 之前（编译失败 = 步骤失败），只有探针调用被 set +e 包住；退出码与 sanitizer 输出是数据，不是门禁"]

key-files:
  created: [tools/sub_lines_probe.c]
  modified: [.github/workflows/native-verify.yml]

key-decisions:
  - "U-A = a-prime（用户 2026-12-28「按推荐」）；只走 A′ 分支，未扩做、未改选"
  - "读 sub-lines 结果前先查 node.format 再读 u.list（client.h 契约；避免探针自身的类型混淆读在 ASan 下变成假命中）"
  - "MSVC 语法门的命令写法由编排者勘误（45ed90e，判据不变）：cmd 的 call 对参数二次解析让 ^ 转义失效，且两条传输路径会折叠反斜杠对——改为临时 .cmd 包装 + 带引号路径"

patterns-established: []

requirements-completed: [SUBI-03]   # 探针与 CI 步骤已入库、本地门全绿；sanitizer 的真实结论待 38-06 推送后归档（推送前 UNVERIFIED）——是否据此勾选 Complete 由编排者裁定

# Coverage metadata (#1602)
coverage:
  - id: D1
    description: "「U-A 裁定」留档：选项 id a-prime、用户原话与日期、a-prime 的 cons 原文（任务 1）"
    requirement: SUBI-03
    verification:
      - kind: other
        ref: "test -f .planning/phases/38-subi/38-04-SUMMARY.md && grep -q -F 'a-prime' … && grep -q -F '按照你推荐的来吧' … && grep -q -F '2026-12-28' …（exit 0）"
        status: pass
    human_judgment: false
  - id: D2
    description: "tools/sub_lines_probe.c + sanitizers job 记录型步骤（任务 2，提交 623fd6f）"
    requirement: SUBI-03
    verification:
      - kind: other
        ref: "38-04-PLAN.md 任务 2 verify：行 215、218（勘误后 MSVC /W4 /WX /Zs）、221、224、227、230、233、236、239 各 exit 0；提交后守护门行 242 exit 0"
        status: pass
    human_judgment: true
    rationale: "本地门只能证明 MSVC 语法检查与 YAML 解析；sanitizer 的真实运行与全部 CI 腿在推送前 UNVERIFIED（归 38-06），记录范围与结论表写法需人工 / 编排者确认。"

duration: 38min
completed: 2026-12-28
status: complete
plan_head_before: d57a67697d9a4ebe3fbabc3fd5d274b0920cd61d
plan_head_after: 623fd6f971ee1e454f9fa287c6e428df8bc6c3d2
commits: 2
---

# Phase 38 Plan 04: SUBI-03 sanitizer 探针 Summary

**`tools/sub_lines_probe.c`（只用 libmpv 客户端接口读空轨 `sub-lines`，退出码 0 / 1 / 77）+ `native-verify.yml` sanitizers job 的只记录不判定步骤已提交（`623fd6f`）；U-A 裁定 a-prime 留档；sanitizer 的真实结论待推送后由 38-06 归档。**

## Performance

- **Duration:** 约 38 min 墙钟（2026-12-28T14:43:22Z → 15:20:57Z；含首次停下后等待编排者裁定的时间，执行器自身的活动时间更短）
- **Started:** 2026-12-28T14:43:22Z（22:43:22 +0800）
- **Completed:** 2026-12-28T15:20:57Z（提交后守护门通过）
- **Tasks:** 2 / 2
- **Files modified:** 2（`tools/sub_lines_probe.c` 新建 257 行；`.github/workflows/native-verify.yml` +14 / −0）

## Accomplishments

- 用户对 U-A 的裁定原文（a-prime、原话、日期、cons 原文）留档。
- C11 探针 `tools/sub_lines_probe.c`：`vo=null` / `ao=null` / `ao-null-untimed=yes` / `idle=yes` / `keep-open=yes` / `sub-file=<空 .ass>` → `loadfile <2 秒 WAV>` → 等 `MPV_EVENT_PLAYBACK_RESTART` → 读 `sid` → `mpv_get_property("sub-lines", MPV_FORMAT_NODE, …)` → stdout 恰一行 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>`；读到数据恒 0、未到达空轨读路径 77、跑不起来 1。
- sanitizers job 新步骤「Record sub-lines probe under sanitizers (record-only)」：同一套 `-fsanitize=address,undefined` 编译并链接 `prefix/` 的 instrumented libmpv；`set +e` 只包探针调用，退出码经 `SUBLINES-PROBE exit=$rc` 写进日志。
- 全部本地门绿（MSVC `/W4 /WX /Zs`、YAML 解析、位置、保护面与手写 `lib/` 零改动、提交后零改动守护）。

## U-A 裁定

- **裁定日期**：2026-12-28
- **选项 id**：`a-prime`（A′：`tools/sub_lines_probe.c` + sanitizers job 加一步，只记录不判定——按研究推荐）
- **用户原话（一字不改；「U-C」之后是两个空格）**：`三个决定：U-A、U-B、U-C  这部分按照你推荐的来吧，要求更加简洁更加高效`
- **来源**：`38-04-PLAN.md` 任务 1 `<context>`（编排者派发前核对：U-A 已裁定 = a-prime）。执行器没有就 U-A 提问、没有呈报选项。
- **选项 `a-prime` 的 `<cons>` 原文**（含「SUBI-03 记录范围」；逐字抄自 `38-04-PLAN.md` 任务 1 `<option id="a-prime">`）：

  > 要改门禁工作流 `.github/workflows/native-verify.yml`（新增一个 ad-hoc `cc` 编译行，工作流里此前无先例）；需一次推送派发验证（U-B）。**SUBI-03 记录范围**：只拿到 Linux sanitizers（GCC / glibc）一处的结论；macOS（libSystem）与 Windows（UCRT）上的实际行为保持 UNVERIFIED（U7 列的三平台只覆盖一个）；六条普通腿的「无可见影响」没有记录点（研究 P4 行原设计的后半部分不在本选项内）——结论表 #19053 行按 38-05 任务 3 的规格写成「Linux-sanitizers(glibc) 结论 + macOS / Windows UNVERIFIED（U7）」

- **执行落点**：任务 2 只走 A′ 分支；没有扩做成组合选项，也没有改选其余任何一个选项（e / a / b / d 的停下分支均未进入）。其余选项的原文与各自的 SUBI-03 记录范围留在 `38-04-PLAN.md` 任务 1 备查，本 SUMMARY 不重复、不执行。
- **用户若事后改选**：执行器停下报告编排者另行规划；本计划不改选。

## Task Commits

- **任务 1**（记录 U-A 裁定）：无提交——不改任何仓库文件，交付物是本 SUMMARY 的「U-A 裁定」小节。
- **任务 2**（探针 + 工作流步骤）：`623fd6f` — `ci(native-verify): sanitizers job 记录 #19053 的 sub-lines 探针（SUBI-03，只记录不判定；U-A 裁定 A'）`；`--name-only` 恰为 `tools/sub_lines_probe.c` 与 `.github/workflows/native-verify.yml`；无文件删除。
- 落在 `d57a676..HEAD` 区间内的另一条提交：`45ed90e` — `docs(phase-38): 勘误 38-04 的 MSVC 语法检查门命令（编排者修正，判据不变）`（编排者的计划勘误，只改 `38-04-PLAN.md`，不是本计划的任务提交）。
- **Plan metadata：** 无——SUMMARY 与 STATE / ROADMAP / REQUIREMENTS 由编排者统一提交（编排者指定的偏差）。

## SUBI-03 证据

### 本机门禁（勘误后）原始输出

执行方式：Git Bash、仓库根；第 218 与 242 行的命令文本由 shell 直接从 `38-04-PLAN.md` 对应行提取（去掉 `<automated>` 标签）后执行，不经手抄，所以不存在改写或传输折叠。

| 计划行 | 计划自编号 / 运行器全文编号 | 门 | 结果 | 原始输出 |
|---|---|---|---|---|
| 169 | 任务 1 / #1 | SUMMARY 三锚点 | exit 0 | — |
| 215 | #1 / #2 | `test -f tools/sub_lines_probe.c` | exit 0 | — |
| 218 | #2 / #3 | MSVC `/W4 /WX /Zs`（勘误后命令） | **exit 0** | `sub_lines_probe.c`（仅此一行） |
| 221 | #3 / #4 | 七个源码锚点 | exit 0 | — |
| 224 | #4 / #5 | 步骤名恰 1 处 | exit 0 | — |
| 227 | #5 / #6 | 位置：native tests 之后、`macos:` 之前 | exit 0 | `native-tests=727 record=737 macos=752` |
| 230 | #6 / #7 | PyYAML 解析 + 步骤在 sanitizers job | exit 0 | — |
| 233 | #7 / #8 | 步骤块四锚点 | exit 0 | — |
| 236 | #8 / #9 | `native/tests` 相对 37d7f15 零改动 | exit 0 | — |
| 239 | #9 / #10 | 手写 `packages/*/lib` 零处 `sub-lines` | exit 0 | — |
| 242 | #10 / #11 | 提交后零改动守护（提交 `623fd6f` 之后运行） | exit 0 | — |

第 218 行实际执行的命令文本（原样）与输出：

```bash
test -f tools/sub_lines_probe.c && bs='\' && v="D:${bs}vs community${bs}VC${bs}Auxiliary${bs}Build${bs}vcvars64.bat" && w="$(mktemp --suffix=.cmd)" && printf '@echo off\r\ncall "%s" -vcvars_ver=14.44 >nul 2>&1 || exit /b 99\r\ncl -nologo -std:c11 -W4 -WX -Zs -I%s %s\r\nexit /b %%ERRORLEVEL%%\r\n' "$v" "native${bs}mpv${bs}include" "tools${bs}sub_lines_probe.c" > "$w" && out="$(cmd //c "$(cygpath -w "$w")" 2>&1)"; rc=$?; [ -n "${w:-}" ] && rm -f "$w"; tail -n 5 <<<"$out"; test "$rc" -eq 0
```
```text
sub_lines_probe.c
L218 rc=0
```

提交命令（计划第 208 行原样）的返回信封：

```text
{
  "committed": true,
  "hash": "623fd6f",
  "reason": "committed"
}
```

### 工作流 diff 的插入块原文（相对 37d7f15：14 行插入、0 行删除；既有行一字未动）

```yaml
      - name: Record sub-lines probe under sanitizers (record-only)
        env:
          PKG_CONFIG_PATH: ${{ github.workspace }}/prefix/lib/pkgconfig:${{ github.workspace }}/deps/lib/pkgconfig
          LD_LIBRARY_PATH: ${{ github.workspace }}/prefix/lib:${{ github.workspace }}/deps/lib
          ASAN_OPTIONS: detect_leaks=0:halt_on_error=1
          UBSAN_OPTIONS: print_stacktrace=1:halt_on_error=1
        run: |
          mkdir -p "$RUNNER_TEMP/subi"
          cc -std=c11 -Wall -Wextra -Werror -g -fsanitize=address,undefined -I native/mpv/include tools/sub_lines_probe.c $(pkg-config --libs mpv) -o "$PWD/sub_lines_probe"
          set +e
          "$PWD/sub_lines_probe" "$RUNNER_TEMP/subi"
          rc=$?
          set -e
          echo "SUBLINES-PROBE exit=$rc"
```

语义：编译行在 `set +e` 之前（编译失败 = 步骤失败）；只有探针调用被 `set +e` 包住，退出码与 sanitizer 输出是数据。`env:` 四项与「Native tests under sanitizers」逐字相同。key_links：步骤名在工作流命中 1 处、在探针源码命中 0 处；探针 `#include <mpv/client.h>`（`tools/sub_lines_probe.c:73`）。

### sanitizer 真实结论

**因环境没跑（未推送）。** 本机无 sanitizers 工具链，探针也**没有在本机对真实 bundle 运行过**（研究对「在非 sanitizer 构建上触发同一处未定义行为」没有安全结论，U7）。归档归 38-06：run id、`SUBLINES-PROBE exit=<rc>` 行、探针自己打出的 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>` 行与 sanitizer 报告原文。

**本分支的记录范围（A′）：只有 Linux sanitizers（glibc）一处有记录点；macOS（libSystem）/ Windows（UCRT）的实际行为与六条普通腿的「无可见影响」保持 UNVERIFIED（U7）。**

读法备忘（供 38-05 结论表与 38-06 归档照抄）：`SUBLINES-PROBE exit=0` 且探针那行 `count=0` = 读到了空轨、无 sanitizer 报告；sanitizer 报告并中止（可能没有探针自己的输出行）= 命中，日志原文进结论表；`exit=77`，或探针那行 `rc` 为负 / `count=-1`，或 `exit=1` = 探针没到达空轨读路径或没跑起来 → 只能写「未覆盖（UNVERIFIED）」，**不得**写成「无 sanitizer 报告」。

### 影响面留痕（ROUT-06；编排者在派发前实跑，经派发提示词转交——执行器未运行任何图谱 / `gh` / Mimosa 查询）

工具原话（`get_impact_radius_tool`，repo_root `D:/mpv_kit`，max_depth 2，detail_level standard，图谱建于 HEAD `d57a676`，`head_matches_build: true`）：

- status: ok; risk: low; unmatched_files: ["tools/sub_lines_probe.c"]; unmatched_files_total: 1（该文件派发时尚不存在——任务 2 才创建，所以「未索引」是自然结果，不是问题）。
- summary: "Blast radius for 2 changed file(s):\n  - 191 nodes directly changed\n  - 0 nodes impacted (within 2 hops)\n  - 0 additional files affected\n  - 1 requested file(s) are not indexed: tools/sub_lines_probe.c\n  - Also truncated: 40 edges, 91 changed nodes, 0 impacted files omitted"
- resolution "all"; unresolved_call_sites 0; graph built_at_sha d57a67697d9a4ebe3fbabc3fd5d274b0920cd61d, updated 2026-12-28T22:35:45。

编排者的解读（原样复述、不加延伸）：191 个直接变更节点是 `native-verify.yml` 自身的 YAML 路径节点；2 跳之内仓库里没有别的东西引用该工作流文件（代码不 import 工作流）；探针文件是新的。图谱对「GitHub 会不会接受这个新 job」不置一词——每条 CI 腿在用户的推送裁定（计划 38-06）之前一律 UNVERIFIED。

### Mimosa 钩子结论

本机 Mimosa 插件的 PreToolUse 钩子在本轮没有拦截任何 Write / Edit / Bash 调用。提交 `623fd6f` 为普通提交：`core.hooksPath` 未设、`.git/hooks/pre-commit` 在位、未用 `--no-verify`，钩子按配置运行；提交工具的输出里**没有任何扫描结论**（既非完整、也非 `scanner_enobufs`），因此本 SUMMARY 不对项目安全性作任何声明。

## 过程记录：首次停下与编排者勘误

1. 首次运行原写法的门 2（`call D:\vs^ community\…\vcvars64.bat … >nul 2>&1 && cl …`）：exit 1、输出为空（`cl` 从未运行）。执行器按常设约束停下：零提交、不改判据、不重试，SUMMARY 记为 `halted` 并四段呈报。
2. **已验证的根因**（编排者复核，附对照实验）：触发点是 cmd 的 `call` 对参数做**第二次解析**——`^` 在第一次解析已被吃掉，第二次解析时那个空格又成了分隔符，`call` 去找名为 `D:\vs` 的程序；报错被 `>nul 2>&1` 吞掉，`&&` 后面的 `cl` 被短路。对照 D1：同一路径不加 `call` 直接 `cmd //c` → vcvars 正常初始化、退出 0；对照 D2：带 `^` 的写法放进纯 `.cmd` 脚本里用 `call` → 同样报 `'D:\vs' 不是内部或外部命令`、RC=1。VS 环境本身完好（带引号调用 vcvars 退出 0）。
3. 第二个坑（编排者实测）：Bash 工具与 node → `bash -c` 两条传输路径都会把「不在引号前的反斜杠对」折叠成一个反斜杠，所以门禁命令文本里不能出现反斜杠对。
4. **执行者原先的根因猜测「安装路径含空格让 VS 脚本截断」不成立，在此撤回。** 执行者诊断中仍然成立的事实：VS 安装完整（标准 C 头在 Windows SDK `10.0.26100.0\ucrt\`，是 VS 2022 的正常布局）；那次 `INCLUDE` 未定义是因为 vcvars 根本没被成功调用；手工补 `INCLUDE` 后探针 `/W4 /WX /Zs` 零诊断（当时的诊断，现已被真正的门通过取代）。
5. 编排者勘误：提交 `45ed90e` 只改 `38-04-PLAN.md` 第 218–220 行（门命令 + fails_when + VALIDATED 标记），判据不变——同一个 `vcvars64.bat`、`-vcvars_ver=14.44`、`cl -nologo -std:c11 -W4 -WX -Zs`、include 路径、被检文件一字未改；唯一行为变化是 vcvars 初始化失败由「静默短路」改为显式退出 99。编排者同时披露：规划期这条门只做过 `bash -n`，vcvars 那一半从未真正执行；这是编排者做的工具链修正，用户可否决。
6. 裁定后的续跑：重跑任务 2 全部 verify 条目一次 → 全绿 → `623fd6f` → 提交后守护门（第 242 行）exit 0。

## Files Created/Modified

- `tools/sub_lines_probe.c` - 257 行、11380 字节、C11。只用 libmpv 客户端接口读空轨 `sub-lines`；stdout 恰一行 `SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>`，stderr 为 `SUBLINES-STEP` 进度行；退出码 0（读到数据）/ 77（未到达空轨读路径）/ 1（探针跑不起来）。全仓库唯一允许读 `sub-lines` 的代码。
- `.github/workflows/native-verify.yml` - `sanitizers` job 新增一步「Record sub-lines probe under sanitizers (record-only)」（14 行插入）。

## Decisions Made

- 读 `sub-lines` 结果前先查 `node.format`（见 Deviations 第 2 行）。
- 其余按计划执行，无额外决定。

## Deviations from Plan

| # | 类型 | 内容 | 验证 / 落点 |
|---|---|---|---|
| 1 | 编排者指定的偏差 | SUMMARY 只写不提交；未触碰 `.planning/STATE.md` / `ROADMAP.md` / `REQUIREMENTS.md`；跳过 `roadmap update-plan-progress`、`state.*`、`update_requirements` 与 execute-plan.md 的最终元数据提交（编排者在波次后统一记账） | 已遵从 |
| 2 | [Rule 1 - Bug] 读 `sub-lines` 结果前先查 `node.format` | 计划写的是 `count = node.u.list ? node.u.list->num : -1`；`client.h:781-797` 规定 `format` 决定联合体哪个成员可读，直接读 `u.list` 在非列表格式下是类型混淆读——对一个「以 sanitizer 输出为数据」的探针，这会在 ASan 下变成探针自身的假命中。改为只对 `MPV_FORMAT_NODE_ARRAY` / `MPV_FORMAT_NODE_MAP` 读 `u.list`（计划里的表达式原样保留在条件内）。预期情形（NODE_ARRAY，`command.c:3582` `node_init(node, MPV_FORMAT_NODE_ARRAY, NULL)`）结果与计划写法相同 | `tools/sub_lines_probe.c`，提交 `623fd6f`；门 3、门 218 通过 |
| 3 | 首次停下（无自动修复） | 原门命令自身缺陷（`call` 二次解析）→ exit 1 空输出 → 停下、零提交、不改判据、不重试 | 见「过程记录」第 1–2 条 |
| 4 | **编排者勘误 (i)** | 门禁命令写法修正：提交 `45ed90e`；原因 = `call` 二次解析 + 两条传输路径折叠反斜杠对；判据不变；编排者决定、用户可否决 | 勘误后第 218 行 exit 0 |
| 5 | **执行者重跑 (ii)** | 在编排者裁定后重跑任务 2 的 verify 一次（首次因门禁命令自身缺陷停下，零提交）。这不是「重跑直到绿」：判据未变、命令写法变了，且重跑前先停下汇报并等裁定 | 全绿 → `623fd6f` |
| 6 | 记账未做 | 本执行器没有 `gsd_run` 启动器，未向 `.planning/WINDOWS.md` 追加任何条目；留给编排者 | 待编排者 |

**Total deviations:** 1 auto-fixed（Rule 1）；2 orchestrator-directed（记账归属、门禁命令勘误）；1 halt（已由裁定解除）；1 bookkeeping left to the orchestrator。**Impact on plan:** 探针与工作流步骤与计划一致，仅一处防御性收紧；门禁判据未变。

## Issues Encountered

- 原写法的 MSVC 门在本机不可通过（`call` 二次解析）——已由编排者勘误解决，详见「过程记录」。
- 第一次写探针时把文件头里本机 `Build:` 行的 `-WX` 敲成了 `/WX`，在任何门运行之前已改正。
- `gsd-tools` 提交时打印 `warning: unknown config key(s) in .planning/config.json: quick_branch_template`——宿主配置的既有告警，与本计划无关，未处理。

## User Setup Required

None - no external service configuration required.

## Unverified（未验证项）

- sanitizer 的真实运行结论（Linux sanitizers job）：因环境没跑（未推送）。
- 全部 CI 腿（含 sanitizers 腿上 `cc -Wall -Wextra -Werror` 的 GCC 专有警告、`pkg-config --libs mpv` 在该 job 的解析）：UNVERIFIED，推送前不得写任何 CI 结论。
- `keep-open=yes` 下 2 秒载波播完后空字幕轨仍被选中（`sid` 可读）——没人测过；不成立时探针按 77 姿态如实报未覆盖。
- macOS（libSystem）/ Windows（UCRT）与六条普通腿的「无可见影响」：UNVERIFIED（U7）。

## Next Phase Readiness

- 38-05：结论表 #19053 行按任务 3 的逐平台规格写——Linux-sanitizers(glibc) 段目前「因环境没跑（未推送）」，macOS / Windows 与六条普通腿 UNVERIFIED（U7）。
- 38-06：U-B 推送检查点；若用户裁定推送，归档 `sanitizers` job 的 run id、`SUBLINES-PROBE exit=<rc>` 行、探针自己的输出行与 sanitizer 报告原文；未推送则保持 MISSING。读法见上文「读法备忘」。
- 无阻塞项；探针未在本机对真实 bundle 运行过（按计划设计）。

## Self-Check: PASSED

- 文件在位：`tools/sub_lines_probe.c`、`.github/workflows/native-verify.yml`、`.planning/phases/38-subi/38-04-SUMMARY.md`（均 FOUND）。
- 提交在位：`623fd6f`、`45ed90e` 均为 HEAD 的祖先；`git rev-list --count d57a676..HEAD` = 2（编排者勘误 1 + 本计划任务提交 1）；HEAD = `623fd6f971ee1e454f9fa287c6e428df8bc6c3d2`（= plan_head_after）。
- `.planning/STATE.md` / `ROADMAP.md` / `REQUIREMENTS.md`：`git status --porcelain` 为空，执行器未触碰；SUMMARY 未提交（编排者负责）。
- 任务 1 的门在最终 SUMMARY 上重跑：exit 0；用户原话（含两个空格）逐字命中。
- 提交后守护门（计划第 242 行）在 SUMMARY 写完后复跑：exit 0；本计划路径的工作树为空。
- 临时文件：门禁自身的 `.cmd` 包装已由门禁删除；执行器唯一的产物（提交输出捕获日志）已删除；`%TEMP%` 下无残留。

---
*Phase: 38-subi*
*Completed: 2026-12-28*
