# PGS subtitle sample

Synthetic PGS (Presentation Graphic Stream, the Blu-ray bitmap subtitle
format) sample for `test/pgs_seek_probe_test.dart` (Phase 38, SUBI-07; probes
mpv#18676 -- an external `.sup` shows no subtitle after seeking into it). The
probe loads it with `sub-add` and reads `sub-start` / `sub-end`.

The path is written relative to the package root, because `dart test` runs
with the package directory as its working directory.

Files:

- `test/fixtures/pgs/sub.sup` - **1,683 bytes**, SHA-256
  `f621317ad8c2eb1a1a9be243e987a64df83c46c93d83b0a06b57969b48b98832`

## Structure

24 segments = 6 PCS (0x16) + 6 WDS (0x17) + 3 PDS (0x14) + 3 object data
(0x15) + 6 END (0x80). PTS (ms) = {2000, 6000, 8000, 12000, 14000, 18000}.
Three display windows -- 2-6 s / 8-12 s / 14-18 s -- each followed by a
clear set.

## Limitation

DTS is zero for every segment, unlike a real Blu-ray `.sup`. This is enough
to reproduce the structure of #18676 (the reporter reproduced it with this
sample; CLAIMED, per the issue body), but it cannot be used to judge whether
PR #18911 works on a real `.sup`, and it does not represent the memory
profile of the MEM phase.

## Source and review

The script embedded in the mpv#18676 issue body (`make-sup.py`; only
`import struct`; writes `sub.sup` in the current directory; no network, no
subprocess), reviewed line by line on 2026-12-28 by the orchestrator, then
run with `python -I` in an empty temporary directory. **The script itself is
not committed** (user ruling, REQUIREMENTS.md:164). Regeneration: copy from
the orchestrator's local copy, or re-run the reviewed script after a fresh
manual review.

## Compliance

Synthetic data only; no third-party code or binary enters the repository.
`.gitattributes` is `* -text`, so the file is stored byte for byte.
