# Embedded subtitle samples

Synthetic Matroska files with embedded subtitle tracks for
`test/sub_redecode_probe_test.dart` (Phase 38, SUBI-02; probes mpv#19022 on
**embedded** tracks) and `test/sub_webvtt_probe_test.dart` (SUBI-04; probes
mpv#15172 on an embedded two-track file).

Paths are written relative to the package root, because `dart test` runs
with the package directory as its working directory:
`test/fixtures/subtitles/<name>.mkv`.

Files:

- `embedded_ass.mkv` - **102,783 bytes**, SHA-256
  `cab38ae48c8a04b5b5f8430c42fd77f40635363330f5b7c8aec89452d9a44605`
- `embedded_srt.mkv` - **102,154 bytes**, SHA-256
  `03104e92c1965b2b076718bf74e1ad9077b511a5e45e32070850cc57db6b7c12`
- `embedded_vtt.mkv` - **102,278 bytes**, SHA-256
  `350ca768b5f47f6788ef38385bec85f2a0528c4a92cef35cea2e385378de032a`

## Specification

Matroska container, 10 s each. Video: 160x90 MPEG-4 Part 2 at 10 fps
(40 kbps, `testsrc2` test pattern). Audio: AAC mono, 22050 Hz, 16 kbps
(`sine`, 440 Hz).

- `embedded_ass.mkv` / `embedded_srt.mkv`: one default subtitle track with
  three mutually overlapping subtitles -- `A: alpha line`, `B: bravo line`,
  `C: charlie line` -- all timed `00:00:00.500` -> `00:00:07.500`.
- `embedded_vtt.mkv`: two WebVTT tracks with the same window -- T1 (eng,
  default, `::cue(.t1)` yellow serif, text `VTT1 line`) and T2 (deu,
  `::cue(.t2)` cyan monospace, text `VTT2 line`).

## Source

All subtitle text was written for this repository (no third-party text);
picture and sound come from ffmpeg's built-in `testsrc2` / `sine` generators.
The generating tool was a portable ffmpeg n8.1.4 (LGPL v3 build, BtbN
`ffmpeg-n8.1-latest-win64-lgpl-8.1`, `n8.1.4-49-gaa9f7a5289-20261227`),
downloaded on 2026-12-28 into an isolated directory outside the repository
and run once, inside that directory only. Its zip (SHA-256
`eec1c2bc65c4f85934c548ec9c2fb8e6056d2d60e9c850b696a394484504d3a2`) matches
the release page `checksums.sha256` -- an integrity check against the
publisher's list, not a signature check. **The ffmpeg binary, the source
subtitle text files and no script are committed.**

## Regeneration

Paths are relative to a scratch directory that holds `src/embedded.ass`,
`src/embedded.srt`, `src/track1.vtt` and `src/track2.vtt`. A different ffmpeg
version will not produce the same bytes; the SHA-256 values of the committed
files above are authoritative.

```
ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=160x90:rate=10" -f lavfi -i "sine=frequency=440:sample_rate=22050" -i src/embedded.ass -map 0:v -map 1:a -map 2:s -t 10 -c:v mpeg4 -b:v 40k -maxrate 60k -bufsize 120k -c:a aac -b:a 16k -ac 1 -c:s ass -disposition:s:0 default -metadata:s:s:0 language=eng embedded_ass.mkv
```

The same command with `-i src/embedded.srt` instead of `-i src/embedded.ass`,
`-c:s srt` instead of `-c:s ass`, and the output name `embedded_srt.mkv`.

```
ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=160x90:rate=10" -f lavfi -i "sine=frequency=440:sample_rate=22050" -i src/track1.vtt -i src/track2.vtt -map 0:v -map 1:a -map 2:s -map 3:s -t 10 -c:v mpeg4 -b:v 40k -maxrate 60k -bufsize 120k -c:a aac -b:a 16k -ac 1 -c:s webvtt -disposition:s:0 default -metadata:s:s:0 language=eng -metadata:s:s:0 title=T1 -metadata:s:s:1 language=deu -metadata:s:s:1 title=T2 embedded_vtt.mkv
```

## Observed behavior

Pre-tested by the orchestrator on 2026-12-28 with the real bundle (mpv
v0.42.0, `vo=null`; evidence location:
`.planning/phases/37-rout-gsd-skill/37-01-SUMMARY.md:459`). On the embedded
ASS / SRT track, seeking into the file and then changing `sub-ass-override`
(a HARD update that rebuilds the subtitle track) leaves only one of the three
lines, and one more seek restores them -- the structure of mpv#19022. Reading
0 lines after seeking past 7.5 s is normal (the subtitle window ends there);
a probe must not count it as a hit. `sub-reload` on an embedded track returns
a command error (the manual states it only works on external subtitle files).

## Limitation

Synthetic media only. `vo=null` shows no rendering, so nothing here verifies
styling -- the `::cue` colors and fonts in `embedded_vtt.mkv` are for a
real-window check, not for headless probes.

## Compliance

No third-party code or binary enters the repository. `.gitattributes` is
`* -text`, so the files are stored byte for byte.
