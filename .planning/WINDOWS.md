---
schema_version: 1
open_count: 4
waived_count: 0
fixed_count: 1
total_count: 5
last_updated: 2026-12-02T04:22:48.518Z
---

# Broken Windows Ledger

> Cross-phase defect register. With `workflow.windows_enforce` enabled, `/gsd-ship` blocks while `open_count > 0`.
> Waive with `gsd-tools windows waive <id> "<reason>"` (reason required).
> Mark fixed with `gsd-tools windows fixed <id>`.

| id | phase | kind | file | line | description | status | reason | recorded_at | resolved_at |
|----|-------|------|------|------|-------------|--------|--------|-------------|-------------|
| 1 | 10 | deviation | example/integration_test/impeller_smoke_test.dart | 226 | 10-02 harness part-1 readiness gate is unsatisfiable: it requires a resize event that only setSize produces, so the D-05 workload never runs | open |  | 2026-10-24T17:52:23.481Z |  |
| 2 | 10 | unrun-verify | .planning/phases/10-composition-spike/10-07-PLAN.md |  | 10-07 Task 2 (single-point fix + 10-round proof) not executed: Task 1 diagnosis is not-reproduced; soak abort did not recur | open |  | 2026-10-25T05:15:18.779Z |  |
| 3 | 12 | unrun-verify | .planning/phases/12-renderbackend-seam/12-06-PLAN.md |  | 12-06 Task 2 CI gate (integration-test reason regex on 52341e1) not awaited at user request | fixed |  | 2026-10-26T13:34:09.399Z | 2026-10-27T02:04:54.892Z |
| 4 | 24 | unrun-verify | .planning/milestones/v0.1.8-phases/24-lcyc/evidence/ci-runs.txt | 22 | macOS integration-test cell (BACKEND-MATRIX platform=macos + W10 first-run v0.1.6-pre) never ran: hosted-runner infra cancel x2 (GAP-H2); open for Phase 24 VERIFICATION | open |  | 2026-11-30T18:05:47.291Z |  |
| 5 | 26 | unrun-verify | .github/workflows/native-verify.yml | 473 | GAP-H2-recurrence (26-04): native-verify run 46702119232 on 352606d had macos (macos-15) build job 142838220726 infra-cancelled (runner_name empty, steps=0), skipping dependent integration-test job 142848972092 including the 3 Linux A4K steps (lavapipe/llvmpipe/software); retries stopped per escalation rule, open for Phase 26 VERIFICATION | fixed | Closed by 3d127e5 (integration-test decoupled from macos) + run 46828916093 on headSha 3d127e5: 12/12 green, all 3 Linux A4K legs executed (vulkan/gpu-next 12 chains cache=288 files; opengl/gpu 12 chains cache=408; software gate ok typed reason); windows leg BACKEND-MATRIX ok + REQUIRE-HWDEC-NEGATIVE ok; macos-15-intel attempt-1 playlist flake passed on rerun | 2026-12-02T04:22:48.518Z | 2026-12-02T08:05:00.000Z |

````json
[
  {
    "id": 1,
    "kind": "deviation",
    "phase": "10",
    "file": "example/integration_test/impeller_smoke_test.dart",
    "line": 226,
    "description": "10-02 harness part-1 readiness gate is unsatisfiable: it requires a resize event that only setSize produces, so the D-05 workload never runs",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-10-24T17:52:23.481Z",
    "resolved_at": null,
    "milestone": "v2.0"
  },
  {
    "id": 2,
    "kind": "unrun-verify",
    "phase": "10",
    "file": ".planning/phases/10-composition-spike/10-07-PLAN.md",
    "line": null,
    "description": "10-07 Task 2 (single-point fix + 10-round proof) not executed: Task 1 diagnosis is not-reproduced; soak abort did not recur",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-10-25T05:15:18.779Z",
    "resolved_at": null,
    "milestone": "v2.0"
  },
  {
    "id": 3,
    "kind": "unrun-verify",
    "phase": "12",
    "file": ".planning/phases/12-renderbackend-seam/12-06-PLAN.md",
    "line": null,
    "description": "12-06 Task 2 CI gate (integration-test reason regex on 52341e1) not awaited at user request",
    "status": "fixed",
    "reason": "",
    "recorded_at": "2026-10-26T13:34:09.399Z",
    "resolved_at": "2026-10-27T02:04:54.892Z",
    "milestone": "v3.0"
  },
  {
    "id": 4,
    "kind": "unrun-verify",
    "phase": "24",
    "file": ".planning/milestones/v0.1.8-phases/24-lcyc/evidence/ci-runs.txt",
    "line": 22,
    "description": "macOS integration-test cell (BACKEND-MATRIX platform=macos + W10 first-run v0.1.6-pre) never ran: hosted-runner infra cancel x2 (GAP-H2); open for Phase 24 VERIFICATION",
    "status": "open",
    "reason": "",
    "recorded_at": "2026-11-30T18:05:47.291Z",
    "resolved_at": null,
    "milestone": "v0.1.8"
  },
  {
    "id": 5,
    "kind": "unrun-verify",
    "phase": "26",
    "file": ".github/workflows/native-verify.yml",
    "line": 473,
    "description": "GAP-H2-recurrence (26-04): native-verify run 46702119232 on 352606d had macos (macos-15) build job 142838220726 infra-cancelled (runner_name empty, steps=0), skipping dependent integration-test job 142848972092 including the 3 Linux A4K steps (lavapipe/llvmpipe/software); retries stopped per escalation rule, open for Phase 26 VERIFICATION",
    "status": "fixed",
    "reason": "Closed by 3d127e5 (integration-test decoupled from macos builds) + workflow_dispatch run 46828916093 on headSha 3d127e5: 12/12 jobs success incl. integration-test (ubuntu-24.04) job 143298399795 with all 3 Linux A4K legs executed green (vulkan/gpu-next chainsPassed=12 cacheFiles=288; opengl/gpu chainsPassed=12 cacheFiles=408; software softwareGateOk=true typed reason) and integration-test (windows-2025) job 143298474636 (BACKEND-MATRIX d3d11/software ok, vulkan typed unavailable, REQUIRE-HWDEC-NEGATIVE ok exit=1). macos-15-intel attempt-1 single playlist concurrency test flake (playlist_test.dart:601) passed on --failed rerun (228/2 skip).",
    "recorded_at": "2026-12-02T04:22:48.518Z",
    "resolved_at": "2026-12-02T08:05:00.000Z",
    "milestone": "v0.1.8"
  }
]
````
