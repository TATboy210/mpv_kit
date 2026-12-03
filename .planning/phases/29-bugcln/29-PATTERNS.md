# Phase 29: 死代码与潜伏 bug 清理 - Pattern Map

**Mapped:** 2026-12-03
**Files analyzed:** 7 named fix targets + 5 dead-code sweep surfaces + 2 ledger formats + 1 tooling invocation
**Analogs found:** 7 / 7 named targets (all in-file or in-repo); 1 gap (concurrency group — no in-repo precedent)

## Overriding Rule: READ-EXCEPT-SURGICAL (D-01)

ALL of `packages/mpv_kit_video/src/**`, `native/tests/**` fixture fixtures, and
`packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp` are **protected surface**.
Per D-01 (29-CONTEXT.md) edits are allowed ONLY at the named defect lines, one
rule at a time, with the golden re-verification gate (Section "D-01 Golden Gate"
below) after every surgical fix. Architecture, interface shapes, lifecycle
semantics: zero touch. Every plan touching these files must include an
"architecture zero-touch proof": the diff's line distance from the nearest
architecture interface (RenderBackend virtual methods, method-channel contract
at `mpv_kit_video_plugin.cpp:3-16`, ring invariants at
`video_renderer.cc:460-969` / `video_renderer.h:211-277`).

The ring-invariant modification rule from CONCERNS.md:100 is the precedent:
"Change one ring rule at a time; rerun the native golden/fault suites
(`native/tests/video_renderer_golden_*.cc`, `*_fault_test.cc`, `*_retire_twice`)
on every target."

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `packages/mpv_kit_video/src/video_renderer.cc:573-583` (#4 PickBackBuffer) | native render-core (render thread) | streaming (frame ring) | in-file failure family: `failed_before_render` path (840-849) + `SkipFrame()` (727-739); test host `native/tests/video_renderer_fault_test.cc` | exact (in-file) — SURGICAL |
| `packages/mpv_kit/lib/src/core/events.dart:42,78,86` (#10 null guards) | model / FFI decoder | event-driven transform | in-file guard: line 50 (`commandReply` null-check); test host `packages/mpv_kit/test/event_pump_test.dart:60-81` | exact (in-file) |
| `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:380-390` (#12 PendingEvent) | platform plugin controller | event-driven (render thread → platform thread marshal) | in-file: PostEvent's own guards (382, 387-389) + destructor ownership move (173-183) + dispose `UnregisterTexture` callback (272-284) | exact (in-file) — SURGICAL |
| `tools/check_route_probe.py:431` (Mimosa path containment) | CLI verification tool | batch (log-file analysis) | in-file usage guard + open() calls (414-423); exit-code contract (19) | role-match (in-file) |
| `tools/gen_options.dart` (IN-03 counter) | codegen utility | transform (option table → Dart) | in-file counter `count` (57, 83, 87) vs header `${names.length}` (49) | exact (in-file) |
| `native/patches/UPSTREAM.md:37` (WR-01) | documentation ledger | static doc | the per-patch table row itself (lines 35-44); fix = one cell's text | exact |
| `.github/workflows/release.yml` publish job 372-420 (IN-02 concurrency) | CI workflow config | batch (tag-triggered publish) | in-repo guard analogs: job `if:`+`permissions:` (release.yml:22-23, 372-377), `timeout-minutes` (native-verify.yml:232,479,493,508; macos-route.yml:25) | partial — NO in-repo concurrency analog exists (grep across `.github/workflows/*.yml`: zero hits) |

## Pattern Assignments

### `packages/mpv_kit_video/src/video_renderer.cc:573-583` (#4, native, streaming) — SURGICAL

**Analog 1 — the failure family the fix joins** (`RenderOnce` failed-allocation path, lines 829-849):

```cpp
        } else {
          ring_w_ = ring_h_ = 0;
          retired_front_ = Frame{};  // AllocTargets freed everything
          failed_before_render = true;
        }
      }
      ...
    if (failed_before_render) {
      SkipFrame();  // mpv still waits for this frame to be consumed
      if (render_backend_->device_removed()) {
        *error += " (device removed)";
        return RenderResult::kDeviceLost;
      }
      return RenderResult::kFailed;
    }
```

This is the exact "skip this frame and degrade" semantics CONCERNS.md action 4
prescribes for #4. The defective code today (lines 573-583):

```cpp
int VideoRenderer::PickBackBuffer() {
  // Never the frame being displayed, a frame waiting to be taken, the one
  // the compositor holds, or one it may still be sampling (quarantined).
  for (int i = 0; i < ring_size_; i++) {
    bool busy = i == front_ || i == queued_ || i == in_use_;
    for (int q = 0; q < quarantine_count_; q++) busy = busy || i == quarantine_[q];
    if (!busy) return i;
  }
  assert(false && "ring_size_ leaves one image free");
  return 0;
}
```

**Analog 2 — `SkipFrame()` itself (lines 727-739)**: the mechanism a `-1`
return must route into:

```cpp
void VideoRenderer::SkipFrame() {
  // No target size yet (widget not laid out), hidden, or backing off after
  // a failure: let mpv advance its frame state without drawing. vo_libmpv
  // still expects a render call and a swap for every frame.
  int skip = 1;
  mpv_render_param params[] = {
      {MPV_RENDER_PARAM_SKIP_RENDERING, &skip},
      {MPV_RENDER_PARAM_INVALID, nullptr},
  };
  AssertRenderThread();
  api_.render_context_render(render_ctx_, params);
  ReportSwaps(1);
}
```

**Analog 3 — the other in-RenderOnce skip sites the fix must match in style**
(pipelined Wait failure, lines 853-865): `SkipFrame(); *error = ...; return
RenderResult::kFailed;`. Call site of PickBackBuffer is `RenderOnce` line 791
(`back = PickBackBuffer();` under the renderer mutex) — the -1 handling must
satisfy the same vo_libmpv frame-consumption contract as every sibling path.

**Prescribed fix (verbatim from CONCERNS.md:193):** "replace `assert(false);
return 0;` (`video_renderer.cc:581-582`) with skip-this-frame semantics
(return -1 and let `RenderOnce` issue `SkipFrame`), so an invariant violation
degrades to a dropped frame instead of writing into a buffer the compositor may
be sampling; add a fault test for ring exhaustion on the 8K fallback-ring path."

### Fault-test host: `native/tests/video_renderer_fault_test.cc` (788 lines)

**Scenario pattern** (e.g. `RuntimeAllocFailsPersistRecreateSameBackend`,
lines 694-714): a `void Xxx(Run& run)` function builds `Platform p(FullChain())`,
injects failure via `p.apis["d3d11"].alloc_fail_width = kWidth`, drives
`MakeRenderer`/`Start`/`SetSize`/`SyncThrough`/`Teardown`.

**Registration** (lines 716-732):

```cpp
struct ScenarioDef {
  const char* name;
  void (*fn)(Run&);
};

const ScenarioDef kScenarios[] = {
    {"create-device-lost-next-api", CreateDeviceLostNextApi},
    ...
    {"runtime-alloc-fails-persist-recreate-same-backend",
     RuntimeAllocFailsPersistRecreateSameBackend},
};
```

**Golden comparison** (main, lines 758-787): each scenario's trace lines are
compared against the frozen fixture `native/tests/golden/fault.txt` via
`golden::CompareGolden`; invariants via `golden::Images().TakeViolations()`.

**Consequence the planner must plan for:** the #4 fix intentionally changes
traces (a new skip path on ring exhaustion) → `golden/fault.txt` (and any
sw/vk fixture line the new code path can emit) must be **deliberately
re-frozen** with a supersession note in the freeze manifest header. Precedent:
Phase 24's `golden-freeze-24.sha256` header comments recording the supersession
chain and the GAP-H1 exception (24-VERIFICATION.md:81: "15 行清单 + 2 行头注释
（supersession 链 + GAP-H1 例外如实注明）"). This is the documented-refreeze
pattern, NOT a silent fixture regeneration.

### `packages/mpv_kit/lib/src/core/events.dart:42,78,86` (#10, model, event-driven)

**Analog — the existing null guard in the same switch** (line 50, `commandReply`):

```dart
      case MpvEventId.commandReply:
        return CommandReplyEvent(
          ud,
          err,
          data == nullptr ? null : readNode(data.cast<MpvEventCommand>().cast()),
        );
```

The three defect sites lack the identical guard:

- Line 42 (getPropertyReply): `final (name, value) = _prop(data.cast());`
- Line 78 (propertyChange): `final (name, value) = _prop(data.cast());`
- Line 86 (hook): `readUtf8(data.cast<MpvEventHook>().ref.name), data.cast<MpvEventHook>().ref.id`

Fix = copy the line-50 `data == nullptr ? ... : ...` shape to each site (what
"null" means per site is a plan decision: null-safe default vs UnknownEvent
degradation). CONCERNS.md:18 documents mpv's contract says data is never null
for these IDs — the guard is defense-in-depth, not behavior change (D-02: still
needs a fault test proving the improvement).

**Test host** — `packages/mpv_kit/test/event_pump_test.dart:60-81`, the
decode-failure containment test:

```dart
  test('an undecodable reply fails its future instead of hanging', () async {
    final mpv = _create();
    addTearDown(mpv.dispose);
    final cmd = mpv.commandAsync(['expand-text', 'abc']);
    debugEventDecodeFailure = (p) => p.ref.replyUserdata == cmd.id
        ? StateError('injected decode failure')
        : null;
    addTearDown(() => debugEventDecodeFailure = null);
    await expectLater(
      cmd.result,
      throwsA(
        isA<MpvException>().having(
          (e) => e.operation,
          'operation',
          'decode_event',
        ),
      ),
    );
    debugEventDecodeFailure = null;
    // The drain keeps working after the contained failure.
    expect(await mpv.commandAsync(['expand-text', 'abc']).result, isNotNull);
  }, skip: skip);
```

Note `debugEventDecodeFailure` (defined in `src/core/event_decode_hook.dart`,
invoked at `events.dart:26-30`) injects a thrown failure BEFORE decode — it
cannot produce a null `data` pointer. A null-data fault test needs either a new
`@visibleForTesting` seam beside `propDecodesForTesting` (events.dart:95-96 is
the established test-seam pattern) or a decode-hook variant; plan accordingly.
Headless real-libmpv tests here follow the `_libmpvMissing` skip guard
(event_pump_test.dart:13-20).

### `packages/mpv_kit_video/windows/mpv_kit_video_plugin.cpp:380-390` (#12) — SURGICAL

**The defect site** (lines 379-390):

```cpp
  /// Any thread. The window procedure delegate takes ownership.
  void PostEvent(int64_t texture_id, const char* kind,
                 const std::string& message) {
    if (texture_id < 0) return;
    HWND view = registrar_->GetView() ? registrar_->GetView()->GetNativeWindow()
                                      : nullptr;
    HWND root = view ? GetAncestor(view, GA_ROOT) : nullptr;
    auto* e = new PendingEvent{texture_id, kind, message};
    if (!root || !PostMessageW(root, event_message_, 0,
                               reinterpret_cast<LPARAM>(e)))
      delete e;
  }
```

Existing leak: if PostMessageW succeeds but the window is destroyed before the
queued message dispatches (teardown racing), the PendingEvent leaks. CONCERNS.md:20.

**Analog 1 — in-function guard pattern** (line 382): early-return on dead
instance `if (texture_id < 0) return;` — the same shape an added
"plugin/plugin-destroyed" guard takes.

**Analog 2 — the file's ownership-transfer idiom** (destructor, lines 173-183):

```cpp
  ~MpvKitVideoPlugin() override {
    registrar_->UnregisterTopLevelWindowProcDelegate(window_proc_id_);
    for (auto& [id, inst] : instances_) {
      // Ownership moves to the unregister completion, exactly like the
      // dispose path: a raster callback may still run after Unregister.
      Instance* raw = inst.release();
      Stop(raw);
      textures_->UnregisterTexture(id, [raw] { delete raw; });
    }
    instances_.clear();
  }
```

**Analog 3 — the consumer side** (window proc delegate, lines 156-170): the
delegate takes ownership via `std::unique_ptr<PendingEvent> e(
reinterpret_cast<PendingEvent*>(lparam));` — any fix must keep this consumer
contract intact (architecture zero-touch) and only close the
queued-message-vs-teardown hole (e.g. drain on delegate unregister, or a
plugin-lifetime flag consulted before `delete`/dispatch — plan decides).

### `tools/check_route_probe.py:431` (Mimosa path containment)

**The defect surface** (main entry, lines 414-431 — line 431 is the module
entry `sys.exit(main(sys.argv[1:]))`):

```python
def main(argv):
    if argv == ["--self-test"]:
        return self_test()
    if len(argv) != 2:
        print(__doc__)
        return 2
    with open(argv[0], encoding="utf-8", errors="replace") as f:
        head = f.read()
    with open(argv[1], encoding="utf-8", errors="replace") as f:
        pre12 = f.read()
```

`open(argv[...])` accepts any path with no containment. Mimosa hand-off
(29-CONTEXT.md: check_route_probe.py:431 路径收容). Fix = validate/restrict the
two log paths before `open` (plan decides the containment rule; candidates:
must exist under the invocation cwd / must match the ROUTE log naming the
docstring declares).

**In-file analogs to copy:**

- Usage-error guard + exit-code contract (lines 18-19 docstring: "Exit codes:
  0 ok, 1 verdict failed, 2 usage error"; lines 417-419 return 2) — the new
  containment rejection should follow this contract (a distinct exit code or
  the usage path, plan decides; keep `--self-test` dispatch first, line 415-416).
- The self-test CASES table (lines 327-393) is the established way this file
  proves behavior changes: any containment rejection gets a new case entry
  (`("path-outside-root", [...], 2, ["..."])` shape) so `python
  tools/check_route_probe.py --self-test` stays the verification command.

### `tools/gen_options.dart` (IN-03 counter)

**The defect** (23-REVIEW-DISPOSITION.md:11): "options.dart 注释计数 833 ≠ consts
817（gen_options `names.length` 既有口径）". The header comment claims
`names.length` (all option names) while `count` only increments for options
that survive both skip filters (non-identifiable names line 60, non-map
option-info line 62).

**In-file analogs — the two counting sites:**

Header (line 49):

```dart
      ..writeln('/// Every option of the bundled mpv (${names.length}), typed.')
```

Counter (lines 57, 83, 87):

```dart
    var count = 0;
    ...
      count++;
    ...
    stdout.writeln('wrote $count options to $_out');
```

Fix = single-caliber counting: emit the real member count in the header (move
the header write after the loop, or count skips), keep the stdout line
consistent, and regenerate `packages/mpv_kit/lib/src/generated/options.dart`.
Verification: `dart analyze` on the generated file + the regenerated header
number equals the static-const count (grep-able assertion).

### `native/patches/UPSTREAM.md:37` (WR-01)

**The defect** (23-REVIEW-DISPOSITION.md:7): the 0001 row attributes the
`MPV_RENDER_PARAM_VULKAN_RENDERER` (0x6d6b0003) define+doc to patch 0001; it
actually lives in patch 0004's hunks (`render_vk.h` — see row 0004 at line 40
which already says "gpu-next render backend, ... the get_info report answering
`MPV_RENDER_PARAM_VULKAN_RENDERER`").

**Analog = the table itself** (lines 35-44). The fix edits ONE cell of row 0001
("What changed in this reverse rebase" column), keeping the 3-column shape and
the surrounding rows byte-identical. This is a ledger-accuracy fix: PATCH-DRIFT
(`bash tools/check_patches.sh`) does not read prose, so the only verification is
the corrected statement matching `native/patches/0004-*.patch` content
(grep the define in the patch files as the evidence command).

### `.github/workflows/release.yml` publish job (IN-02 residual)

**Residual per D-03:** the timeout part is handled (timeout-minutes exists in
native-verify.yml:232,479,493,508 and macos-route.yml:25); what remains is a
concurrency group for the publish job (23-REVIEW-DISPOSITION.md:10: "publish 无
concurrency 组").

**In-repo guard analogs to imitate in style** (there is NO concurrency usage
anywhere — this will be the repo's first):

- Job-level gating (release.yml:372-377):

```yaml
  publish:
    if: startsWith(github.ref, 'refs/tags/v')
    needs: [linux, macos, windows]
    runs-on: ubuntu-24.04
    permissions:
      contents: write
```

- Least-privilege top-level permissions (release.yml:22-23): `permissions:
  contents: read`.

**No-analog note:** the concurrency group has no in-repo precedent. The planner
should specify the GitHub Actions standard form directly at the publish job
level — `concurrency: { group: release-publish-${{ github.ref_name }},
cancel-in-progress: false }` — with `cancel-in-progress: false` REQUIRED (a
new tag push must queue behind an in-flight publish, never cancel it, or the
release artifacts race). Scope the group narrowly (publish job) vs
workflow-level so the linux/macos/windows build jobs keep running in parallel.

## D-01 Golden Gate (mandatory re-verification analog, Phase 24)

Every surgical fix on the protected surface re-runs the exact Phase 24 LCYC
gate (source: 24-VERIFICATION.md — all commands verifier-reproduced there):

| Gate | Command | Expected |
|------|---------|----------|
| Golden suite (local runner) | `bash build/phase24/goldens/run_all.sh` | 13× rc=0, `ALL rc=0`, exit 0 |
| Freeze manifest | `sha256sum -c .planning/phases/24-lcyc/evidence/golden-freeze-24.sha256` | 15× `: OK` (after deliberate re-freeze: updated manifest, supersession noted) |
| CI equivalent | `meson test -C tests-out --print-errorlogs --verbose` (native-verify.yml:105,675,731,832) | all golden/fault targets ok |
| Dart local gates | `dart test` in `packages/mpv_kit` (api_freeze_test, mpv_test StateError suite 29 entries, failure_injection_test 9, lifecycle_test isolated tag) | `All tests passed` (t0-local-gates.log pattern: 4×) |
| Zero-touch proof | `git diff <pre-phase-sha> -- packages/mpv_kit_video/src native/tests` restricted to the named defect lines | diff contains ONLY the surgical hunks (pattern: 24-VERIFICATION.md:143 used `git diff 04392c9 -- packages/mpv_kit_video/src native/tests bindings.dart soak_memory.dart` empty) |

Hardware-tier gates (4K endurance, RTX soak) stay layered per Phase 24
(VERIFICATION.md:146: real-machine items only on RTX hardware sessions) —
phase 29 plans should invoke them only if a fix touches a runtime path the
golden suite cannot observe, and record the decision either way.

## Shared Patterns

### Ledger format for per-item dispositions (fixed / documented-wontfix / filed)
**Source:** `.planning/phases/23-vendor/23-REVIEW-DISPOSITION.md:5-11`
**Apply to:** the phase 29 disposition record for all CONCERNS #1-#13 + WR/IN items + todos

```markdown
| # | Severity | Finding | Disposition | Notes |
|---|----------|---------|-------------|-------|
| WR-01 | WARNING | UPSTREAM.md:37 将 ... 错记在补丁 0001 名下（实际在 0004） | **open** | 账本准确性；... |
```

Disposition column values for phase 29: `fixed (<commit> + <test>)` /
`documented-wontfix (<reason>)` / `filed (<tracking location>)` /
`fixed-by-28` (for #2 README, IN-01 prerelease, WR-02 CHANGELOG, IN-02 timeout
part per D-03). Header must state source inventory + counts like line 3 does.

### Secondary ledger: WINDOWS.md
**Source:** `.planning/WINDOWS.md:16-22` (table) + JSON mirror (24-91)
**Apply to:** filed items whose tracking location is the broken-windows register
Columns: `id | phase | kind | file | line | description | status | reason |
recorded_at | resolved_at`; update via `gsd-tools windows fixed <id>` (header
lines 12-14). open_count>0 blocks `/gsd-ship` — file only items meant to block.

### Tertiary ledger: CONCERNS.md status annotations
**Source:** `.planning/codebase/CONCERNS.md:7-21` (Summary Risk Table)
**Apply to:** wontfix/filed annotations recorded in the source inventory itself
(an approved Claude discretion per 29-CONTEXT.md). Precedent for cross-references
between ledgers: WR-02's note "UPSTREAM.md 已有台账记录兜底" (23-REVIEW-DISPOSITION:8).

### FFI-boundary defense-in-depth
**Source:** `events.dart:50` (guard), `events.dart:95-96` (`@visibleForTesting`
test seam), `video_controller.dart:196-213` strict protocol validation (cited
by CONCERNS.md:177)
**Apply to:** #10 fix + any sweep-driven change near FFI decode paths. A null
guard at a decode site is never a behavior change; it needs an injected-fault
test to prove the degradation path (event_pump_test.dart:60-81 shape).

### CLI tool self-test contract
**Source:** `check_route_probe.py` (docstring lines 15-19 usage + exit codes;
`--self-test` dispatch 415-416; CASES table 327-393; self-test print line 410
`ROUTE-PARITY self-test ok cases=N`)
**Apply to:** check_route_probe.py:431 containment fix. Also the house style
for any tools/ change: verdict lines are prefixed (`ROUTE-PARITY ...`),
self-testable, exit-code documented.

### Dead-code sweep tooling invocation
**Source:** CLAUDE.md code-review-graph section + `.claude/skills/refactor-safely/SKILL.md`
(`refactor_tool mode="dead_code"`, `find_large_functions_tool`,
`get_impact_radius_tool` before deletion) + REQUIREMENTS.md:68 BUGCLN-01 +
PROJECT.md:28
**Apply to:** the sweep plans.

```text
refactor_tool mode="dead_code"          # scope queries to packages/
find_large_functions_tool               # split candidates (secondary)
get_impact_radius_tool                  # per deletion candidate, before removing
```

Scope discipline: the knowledge graph is dominated by the vendored tree
(`native/mpv/`, 917 tracked files — CONCERNS.md:15, tech-debt section line 26);
every query must be scoped to `packages/` (plus `example/lib`, `tools/`) so
hits are project code. Protected surface (`packages/mpv_kit_video/src`,
`native/tests` golden fixtures) entries are REPORT-ONLY: listed then excluded
with a stated reason (BUGCLN-01: "触及保护面的清单条目全部剔除并注明").

### D-02 segmentation in success criteria wording
**Source:** 29-CONTEXT.md D-02
**Apply to:** every plan's SC section. Dead-code removal claims "zero behavior
change, provable" (verification = analyze/test re-green, no snapshot change);
defect fixes claim "improvement proven per-item by test" (fault test / guard
test per item). Never the old blanket "行为零变化".

## No Analog Found

| File/Surface | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `release.yml` concurrency group (IN-02) | CI config | batch | No `concurrency:` key exists in any of the 4 workflows (grep across `.github/workflows/*.yml`: zero hits). Use the GitHub Actions standard with `cancel-in-progress: false`; style siblings are release.yml:372-377 (`if:`/`permissions:`) and the timeout-minutes precedents. |

## Metadata

**Analog search scope:** `packages/mpv_kit_video/src`, `packages/mpv_kit_video/windows`,
`packages/mpv_kit/lib/src/core`, `packages/mpv_kit/test`, `native/tests`,
`native/patches`, `tools/`, `.github/workflows/`, `.planning/{phases/23-vendor,
phases/24-lcyc, codebase}`, `.planning/WINDOWS.md`
**Files read in full:** video_renderer.cc (971), events.dart (380),
mpv_kit_video_plugin.cpp (522), check_route_probe.py (431), gen_options.dart
(124), release.yml (420), event_pump_test.dart (108), CONCERNS.md (207),
WINDOWS.md (92), 24-VERIFICATION.md (218), 23-REVIEW-DISPOSITION.md (14);
targeted: UPSTREAM.md:1-80, video_renderer_fault_test.cc:689-788
**Pattern extraction date:** 2026-12-03
