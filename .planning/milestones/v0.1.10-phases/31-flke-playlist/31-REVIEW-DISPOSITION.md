---
phase: 31
review: 31-REVIEW.md
reviewed_at: "2026-12-10"
counts:
  critical: 0
  high: 0
  medium: 1
  low: 1
  total: 2
---

# Phase 31 Review Disposition

Advisory disposition of `31-REVIEW.md` findings (execute:post code-review capability). Rows default to `open`; triage rationale recorded where known.

| # | Severity | Location | Title | Status | Triage |
|---|----------|----------|-------|--------|--------|
| 1 | medium | `packages/mpv_kit/CHANGELOG.md:1` + `packages/mpv_kit/pubspec.yaml:6` | CHANGELOG announces `## 0.1.10` while pubspec still declares `version: 0.1.9` | open (deferred by design) | The 0.1.10 section was the user's Gate B ruling (RULING CHANGELOG = new-0.1.10-section, 2026-12-05); the pubspec version bump belongs to the milestone's release chain (Phase 36, same precedent as phase 30's `acefae1` where entry + bump shipped together at release). Not an omission of this phase; must be resolved before any `pub.dev` publish in Phase 36. |
| 2 | low | `packages/mpv_kit/lib/src/player/player.dart:1044-1054, 1834-1841` + `test/playlist_test.dart:104-112` | dartdoc cites upstream mpv line ranges (`misc/dispatch.c:283-286`, `142-147`, `client.h:127-129`) that can silently drift on mpv upgrades | open | Deliberate trade-off from RULING D1/D3: the citations anchor the ordering claims to vendored source (`native/mpv/`), verified at audit time (T-31-01/T-31-11); the behavior itself is pinned by the FLKE-01/FLKE-04 tests, which fail honestly if upstream semantics change. Re-anchoring on mpv upgrade is a future-phase task (vendor bump re-verification), not a defect here. |

**Counts by status:** open 2 (1 deferred-by-design, 1 future-phase task) · fixed 0 · wontfix 0.

**Non-blocking:** advisory capability — execution proceeds to the verifier regardless.
