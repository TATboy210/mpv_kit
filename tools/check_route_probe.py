#!/usr/bin/env python3
"""Parity verdict for the macOS route probe (Phase 13, MAC-02).

Compares the final ROUTE-PIXEL reading of the HEAD plugin with the one of the
pre-Phase-12 plugin (3a5f450), both measured by `macos_route_test.dart` on the
same runner, with the same libmpv, Flutter SDK and test file.

Two channels, then one conclusion:
  ROUTE-PARITY        RepaintBoundary.toImage reading (tolerance based)
  ROUTE-FRAME-PARITY  IOSurface frame statistics from the plugin's diagnostic
                      probe (robust non-black bounds only)
  ROUTE-SC2           pixel=proven channel=toImage|iosurface, or
                      pixel=not-achieved (a conclusion, not a failure)

Usage (repo root):
  python tools/check_route_probe.py HEAD_LOG PRE12_LOG
  python tools/check_route_probe.py --self-test

Both log paths are contained before any file is opened: a path that
resolves outside the invocation working directory (e.g. through a `..`
component) or names no existing file is rejected with a ROUTE-PARITY
REJECT line and the usage-error exit code.

Exit codes: 0 ok, 1 verdict failed, 2 usage error (a containment
rejection is a usage error).
"""
import json
import os
import sys

# Parity tolerances for the toImage channel. Both trees run the same libmpv,
# the same Flutter SDK, the same test file and the same paused first frame at
# the same scale, so their texture regions should be almost pixel-identical;
# the tolerances only absorb sampling differences. They were committed before
# the first CI run and must not be adjusted after seeing a result (a changed
# tolerance needs the observed values and a user decision on record).
PARITY_MAX_NONBLACK_DELTA = 0.02
PARITY_MAX_MEAN_DELTA = 4.0

# Robust bounds of the IOSurface frame channel. A frame below the minimum is
# black; from the robust bound up it is plainly bright. A paused testsrc2
# frame has nearly every pixel non-black (ratio about 1.0) and a black frame
# is about 0, so 0.5 leaves a wide margin: even a reading that mixes in part
# of another frame (both are the same paused picture) cannot cross it.
# Statistics read after the probe is armed may be torn, so they are only an
# approximate non-black call, never an exact value. The toImage tolerances
# above are unaffected: that channel reads the composited result and does not
# go through the buffer the probe keeps.
FRAME_MIN_NONBLACK = 0.01
FRAME_ROBUST_NONBLACK = 0.5

TEXTURE_VISIBLE = "texture-visible"
INDETERMINATE = "indeterminate"
MEAN_KEYS = ("meanR", "meanG", "meanB")


def raw_json_after(line, label):
    """Parses the JSON object that follows `label ` in `line`, or None."""
    at = line.find(label + " ")
    if at < 0:
        return None
    brace = line.find("{", at + len(label))
    if brace < 0:
        return None
    try:
        value, _ = json.JSONDecoder().raw_decode(line[brace:])
    except ValueError:
        return None
    return value if isinstance(value, dict) else None


def final_pixel_record(text, tree):
    """The single `"final": true` ROUTE-PIXEL record of `tree`, or an error.

    Returns (record, None) or (None, reason).
    """
    finals = []
    for line in text.splitlines():
        record = raw_json_after(line, "ROUTE-PIXEL")
        if record is not None and record.get("final") is True:
            finals.append(record)
    if not finals:
        return None, f"missing final ROUTE-PIXEL in the {tree} log"
    if len(finals) > 1:
        return None, f"{len(finals)} final ROUTE-PIXEL records in the {tree} log"
    if finals[0].get("tree") != tree:
        return None, (f"final ROUTE-PIXEL of the {tree} log has "
                      f"tree={finals[0].get('tree')!r}")
    return finals[0], None


def fmt(value):
    return f"{value:.4f}"


def pixel_verdict(head_text, pre12_text):
    """Returns (ok, line, informative) for the toImage channel."""
    head, why = final_pixel_record(head_text, "head")
    if head is None:
        return False, f"ROUTE-PARITY FAIL {why}", False
    pre12, why = final_pixel_record(pre12_text, "pre12")
    if pre12 is None:
        return False, f"ROUTE-PARITY FAIL {why}", False
    head_vis = head.get("visibility")
    pre12_vis = pre12.get("visibility")
    if INDETERMINATE in (head_vis, pre12_vis):
        return (False, f"ROUTE-PARITY FAIL indeterminate head={head_vis} "
                f"pre12={pre12_vis}", False)
    if head_vis != pre12_vis:
        return (False, f"ROUTE-PARITY FAIL visibility head={head_vis} "
                f"pre12={pre12_vis}", False)
    if head_vis != TEXTURE_VISIBLE:
        # Same classification, but the toImage channel does not see the
        # macOS external texture: consistency is NOT proven on this channel.
        return (True, f"ROUTE-PARITY ok head={head_vis} pre12={pre12_vis} "
                "informative=no dNonBlack=n/a dMeanMax=n/a", False)
    head_tex = head.get("texture") or {}
    pre12_tex = pre12.get("texture") or {}
    try:
        d_non_black = abs(head_tex["nonBlackRatio"] - pre12_tex["nonBlackRatio"])
        d_means = {k: abs(head_tex[k] - pre12_tex[k]) for k in MEAN_KEYS}
    except (KeyError, TypeError):
        return (False, "ROUTE-PARITY FAIL texture statistics missing from a "
                "texture-visible record", False)
    d_mean_max = max(d_means.values())
    if d_non_black > PARITY_MAX_NONBLACK_DELTA:
        return (False, f"ROUTE-PARITY FAIL nonBlack dNonBlack={fmt(d_non_black)} "
                f"limit={PARITY_MAX_NONBLACK_DELTA}", False)
    if d_mean_max > PARITY_MAX_MEAN_DELTA:
        worst = max(d_means, key=d_means.get)
        return (False, f"ROUTE-PARITY FAIL mean {worst} "
                f"dMeanMax={fmt(d_mean_max)} limit={PARITY_MAX_MEAN_DELTA}",
                False)
    return (True, f"ROUTE-PARITY ok head={head_vis} pre12={pre12_vis} "
            f"informative=yes dNonBlack={fmt(d_non_black)} "
            f"dMeanMax={fmt(d_mean_max)}", True)


def compare_pixel(head_text, pre12_text):
    """Returns (ok, line)."""
    ok, line, _ = pixel_verdict(head_text, pre12_text)
    return ok, line


def final_frame_record(text, tree):
    """The single ROUTE-FRAME record of `tree`, or (None, reason)."""
    records = []
    for line in text.splitlines():
        record = raw_json_after(line, "ROUTE-FRAME")
        if record is not None:
            records.append(record)
    if not records:
        return None, f"missing ROUTE-FRAME in the {tree} log"
    if len(records) > 1:
        return None, f"{len(records)} ROUTE-FRAME records in the {tree} log"
    if records[0].get("tree") != tree:
        return None, (f"ROUTE-FRAME of the {tree} log has "
                      f"tree={records[0].get('tree')!r}")
    return records[0], None


def flag(value):
    """JSON-style boolean text (`true` / `false`) for verdict lines."""
    return "true" if value else "false"


def frame_label(record):
    """`captured/<nonBlackRatio>` for a captured frame, else `none`."""
    if not record.get("captured"):
        return "none"
    return f"captured/{record.get('nonBlackRatio')}"


def frame_verdict(head_text, pre12_text):
    """Returns (ok, line, informative, blind_reason) for the IOSurface channel.

    Only two robust bounds decide, never the exact numbers: a frame is black
    below FRAME_MIN_NONBLACK and plainly bright from FRAME_ROBUST_NONBLACK.
    The nonBlackRatio / mean deltas are printed for the record but do not
    take part in the verdict, because statistics read after the probe is
    armed may be torn and are only good for a non-black / approximate call.
    """
    head, why = final_frame_record(head_text, "head")
    if head is None:
        return False, f"ROUTE-FRAME-PARITY FAIL {why}", False, None
    pre12, why = final_frame_record(pre12_text, "pre12")
    if pre12 is None:
        return False, f"ROUTE-FRAME-PARITY FAIL {why}", False, None
    if not (head.get("supported") is True and pre12.get("supported") is True):
        return (False, "ROUTE-FRAME-PARITY FAIL supported "
                f"head={flag(head.get('supported'))} "
                f"pre12={flag(pre12.get('supported'))}", False, None)
    head_cap = head.get("captured") is True
    pre12_cap = pre12.get("captured") is True
    if head_cap != pre12_cap:
        return (False, "ROUTE-FRAME-PARITY FAIL captured "
                f"head={flag(head_cap)} pre12={flag(pre12_cap)}", False, None)
    if not head_cap:
        return (True, "ROUTE-FRAME-PARITY ok head=none pre12=none "
                "informative=no dNonBlack=n/a dMeanMax=n/a", False,
                "probe-channels-blind")
    head_nb = head.get("nonBlackRatio")
    pre12_nb = pre12.get("nonBlackRatio")
    try:
        d_non_black = abs(head_nb - pre12_nb)
        d_mean_max = max(abs(head[k] - pre12[k]) for k in MEAN_KEYS)
    except (KeyError, TypeError):
        return (False, "ROUTE-FRAME-PARITY FAIL statistics missing from a "
                "captured ROUTE-FRAME", False, None)
    deltas = f"dNonBlack={fmt(d_non_black)} dMeanMax={fmt(d_mean_max)}"
    labels = f"head={frame_label(head)} pre12={frame_label(pre12)}"
    if head_nb >= FRAME_ROBUST_NONBLACK and pre12_nb >= FRAME_ROBUST_NONBLACK:
        return (True, f"ROUTE-FRAME-PARITY ok {labels} informative=yes "
                f"{deltas}", True, None)
    if head_nb < FRAME_MIN_NONBLACK and pre12_nb < FRAME_MIN_NONBLACK:
        return (True, f"ROUTE-FRAME-PARITY ok {labels} informative=no "
                f"{deltas}", False, "frames-black")
    # One tree black and the other bright, or a frame in between: a partly
    # black frame cannot support a conclusion either way.
    return (False, f"ROUTE-FRAME-PARITY FAIL nonblack head={head_nb} "
            f"pre12={pre12_nb}", False, None)


def sc2_line(pixel_informative, frame_informative, blind_reason):
    """The one-line SC2 pixel conclusion."""
    if pixel_informative:
        return "ROUTE-SC2 pixel=proven channel=toImage"
    if frame_informative:
        # Proves the frame handed to Flutter; how the compositor samples it
        # is still not observed.
        return "ROUTE-SC2 pixel=proven channel=iosurface"
    reason = blind_reason or "probe-channels-blind"
    return f"ROUTE-SC2 pixel=not-achieved reason={reason}"


def evaluate(head_text, pre12_text):
    """Returns (exit code, output lines) for one pair of logs.

    Any parity FAIL gives exit 1 and no ROUTE-SC2 line. `pixel=not-achieved`
    is a conclusion, not a failure: it exits 0 and is for 13-05 / 13-06 to
    hand to the user.
    """
    pixel_ok, pixel_text, pixel_informative = pixel_verdict(
        head_text, pre12_text)
    frame_ok, frame_text, frame_informative, blind = frame_verdict(
        head_text, pre12_text)
    lines = [pixel_text, frame_text]
    if not (pixel_ok and frame_ok):
        return 1, lines
    lines.append(sc2_line(pixel_informative, frame_informative, blind))
    return 0, lines


def pixel_line(tree, read, final, visibility, tex=None):
    """Builds one ROUTE-PIXEL line the way the Dart test prints it."""
    region = None
    if tex is not None:
        non_black, mean_r, mean_g, mean_b = tex
        region = {
            "nonBlackRatio": non_black,
            "greenFraction": 0.0,
            "meanR": mean_r,
            "meanG": mean_g,
            "meanB": mean_b,
        }
    record = {
        "tree": tree,
        "read": read,
        "final": final,
        "visibility": visibility,
        "texture": region,
        "control": {"nonBlackRatio": 1.0},
        "background": {"nonBlackRatio": 1.0},
        "image": "640x360",
    }
    return "ROUTE-PIXEL " + json.dumps(record, separators=(",", ":"))


def frame_line(tree, supported=True, captured=True, non_black=0.99,
               mean_g=110.0):
    """Builds one ROUTE-FRAME line the way the Dart test prints it."""
    record = {
        "tree": tree,
        "supported": supported,
        "captured": captured,
        "format": "32BGRA" if captured else None,
        "width": 640 if captured else None,
        "height": 360 if captured else None,
        "nonBlackRatio": non_black if captured else None,
        "meanR": 100.0 if captured else None,
        "meanG": mean_g if captured else None,
        "meanB": 120.0 if captured else None,
    }
    return "ROUTE-FRAME " + json.dumps(record, separators=(",", ":"))


def log_of(tree, visibility, tex=None, with_final=True, frame=None):
    """A three-read log; the third read is the final one unless omitted.

    `frame` is a dict of frame_line() keyword arguments, or None for a log
    without a ROUTE-FRAME line.
    """
    lines = ["flutter: noise line"]
    for read in (1, 2, 3):
        final = with_final and read == 3
        lines.append(pixel_line(tree, read, final, visibility, tex))
    if frame is not None:
        lines.append(frame_line(tree, **frame))
    return "\n".join(lines) + "\n"


STATS = (0.99, 100.0, 110.0, 120.0)
STATS_G5 = (0.99, 100.0, 115.0, 120.0)
NOT_COMPOSITED = "texture-not-composited"
VISIBLE_TEXT = "texture-visible"

# Frame readings: a bright frame, a black frame, no capture.
BRIGHT = {"non_black": 0.99}
BRIGHT_97_G6 = {"non_black": 0.97, "mean_g": 116.0}
BLACK = {"non_black": 0.0}
PARTIAL = {"non_black": 0.3}
NOT_CAPTURED = {"captured": False}


def pixel_pair(head_vis, pre12_vis, head_frame, pre12_frame, tex=None):
    """Two logs whose toImage reads agree (visible with stats, else none)."""
    return (log_of("head", head_vis, tex, frame=head_frame),
            log_of("pre12", pre12_vis, tex, frame=pre12_frame))


# Each case: (name, [scenario, ...]); a scenario is
# (head log, pre12 log, expected exit code, [line prefixes that must appear]).
# Cases 7-14 may use two scenarios; every scenario must hold.
CASES = [
    # --- cases 1-6: toImage channel ---
    ("visible-identical", [(
        log_of("head", VISIBLE_TEXT, STATS, frame=BRIGHT),
        log_of("pre12", VISIBLE_TEXT, STATS, frame=BRIGHT), 0,
        ["ROUTE-PARITY ok head=texture-visible pre12=texture-visible "
         "informative=yes"])]),
    ("black-vs-visible", [(
        log_of("head", "texture-composited-black", STATS),
        log_of("pre12", VISIBLE_TEXT, STATS), 1,
        ["ROUTE-PARITY FAIL visibility head=texture-composited-black "
         "pre12=texture-visible"])]),
    ("not-composited-both", [(
        log_of("head", NOT_COMPOSITED, frame=BRIGHT),
        log_of("pre12", NOT_COMPOSITED, frame=BRIGHT), 0,
        ["ROUTE-PARITY ok head=texture-not-composited "
         "pre12=texture-not-composited informative=no"])]),
    ("missing-final", [(
        log_of("head", VISIBLE_TEXT, STATS),
        log_of("pre12", VISIBLE_TEXT, STATS, with_final=False), 1,
        ["ROUTE-PARITY FAIL missing final ROUTE-PIXEL"])]),
    ("mean-delta", [(
        log_of("head", VISIBLE_TEXT, STATS),
        log_of("pre12", VISIBLE_TEXT, STATS_G5), 1,
        ["ROUTE-PARITY FAIL mean"])]),
    ("indeterminate", [(
        log_of("head", "indeterminate"),
        log_of("pre12", VISIBLE_TEXT, STATS), 1,
        ["ROUTE-PARITY FAIL indeterminate"])]),
    # --- cases 7-11: IOSurface frame channel ---
    ("frame-tearing-tolerated", [(
        *pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, BRIGHT, BRIGHT_97_G6), 0,
        ["ROUTE-FRAME-PARITY ok head=captured/0.99 pre12=captured/0.97 "
         "informative=yes"])]),
    ("frame-captured-differs", [(
        *pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, NOT_CAPTURED, BRIGHT), 1,
        ["ROUTE-FRAME-PARITY FAIL captured head=false pre12=true"])]),
    ("frame-neither-captured", [(
        *pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, NOT_CAPTURED,
                    NOT_CAPTURED), 0,
        ["ROUTE-FRAME-PARITY ok head=none pre12=none informative=no"])]),
    ("frame-nonblack-bounds", [
        (*pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED,
                     {"non_black": 0.97}, BLACK), 1,
         ["ROUTE-FRAME-PARITY FAIL nonblack head=0.97 pre12=0.0"]),
        (*pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, BRIGHT, PARTIAL), 1,
         ["ROUTE-FRAME-PARITY FAIL nonblack head=0.99 pre12=0.3"]),
    ]),
    ("frame-unsupported", [(
        *pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED,
                    {"supported": False, "captured": False}, BRIGHT), 1,
        ["ROUTE-FRAME-PARITY FAIL supported"])]),
    # --- cases 12-14: SC2 conclusion ---
    ("sc2-toimage", [(
        *pixel_pair(VISIBLE_TEXT, VISIBLE_TEXT, BRIGHT, BRIGHT, tex=STATS), 0,
        ["ROUTE-SC2 pixel=proven channel=toImage"])]),
    ("sc2-iosurface", [(
        *pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, BRIGHT, BRIGHT), 0,
        ["ROUTE-SC2 pixel=proven channel=iosurface"])]),
    ("sc2-not-achieved", [
        (*pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, NOT_CAPTURED,
                     NOT_CAPTURED), 0,
         ["ROUTE-SC2 pixel=not-achieved reason=probe-channels-blind"]),
        (*pixel_pair(NOT_COMPOSITED, NOT_COMPOSITED, BLACK, BLACK), 0,
         ["ROUTE-SC2 pixel=not-achieved reason=frames-black"]),
    ]),
]

# Containment cases (MIM-431): the two argv paths must be validated before
# any open(). Scenarios keep the CASES tuple shape, but the head/pre12
# slots carry PATHS here, not log text, and each pair runs through
# load_logs() — the same validation+read path main() uses. The expected
# result is always the exit-2 usage contract with one ROUTE-PARITY REJECT
# line naming the rule.
CONTAINMENT_CASES = [
    ("path-outside-root", [
        (os.path.join(os.pardir, "outside.log"),
         os.path.join(os.pardir, "elsewhere.log"), 2,
         ["ROUTE-PARITY REJECT outside-root"]),
    ]),
    ("path-nonexistent", [
        (os.path.join("nonexistent-dir", "a.log"),
         os.path.join("nonexistent-dir", "b.log"), 2,
         ["ROUTE-PARITY REJECT no-such-file"]),
    ]),
]


def reject_line(path, rule):
    """The one-line containment rejection for `path` under `rule`."""
    return (f"ROUTE-PARITY REJECT {rule}: {path} "
            "(paths must resolve inside the working directory "
            "and name an existing file)")


def read_contained(path):
    """Reads `path` under the containment rule, or returns a rejection.

    Returns (text, None) or (None, rejection line). The rule (MIM-431):
    after normalization the path must resolve inside the invocation
    working directory (no `..` escape) and name an existing file. Nothing
    is opened unless both hold.
    """
    resolved = os.path.abspath(path)
    try:
        escaped = os.path.relpath(resolved, os.getcwd()).startswith("..")
    except ValueError:
        # Other drive (Windows) / unreachable share: outside by construction.
        escaped = True
    if escaped:
        return None, reject_line(path, "outside-root")
    if not os.path.isfile(resolved):
        return None, reject_line(path, "no-such-file")
    with open(resolved, encoding="utf-8", errors="replace") as f:
        return f.read(), None


def load_logs(head_path, pre12_path):
    """Validates both argv paths, reads them, and evaluates.

    Returns (rc, lines): the exit-2 containment rejection (one
    ROUTE-PARITY line) before any open(), or evaluate()'s verdict on the
    two texts.
    """
    head, reject = read_contained(head_path)
    if reject is not None:
        return 2, [reject]
    pre12, reject = read_contained(pre12_path)
    if reject is not None:
        return 2, [reject]
    return evaluate(head, pre12)


def self_test():
    failed = []
    for runner, cases in ((evaluate, CASES), (load_logs, CONTAINMENT_CASES)):
        for name, scenarios in cases:
            for head, pre12, want_rc, want_prefixes in scenarios:
                rc, lines = runner(head, pre12)
                missing = [w for w in want_prefixes
                           if not any(line.startswith(w) for line in lines)]
                if rc != want_rc or missing:
                    failed.append(f"{name}: rc={rc} (want {want_rc}) "
                                  f"missing={missing} lines={lines}")
    if failed:
        for entry in failed:
            print(f"ROUTE-PARITY self-test FAIL {entry}")
        return 1
    print(f"ROUTE-PARITY self-test ok "
          f"cases={len(CASES) + len(CONTAINMENT_CASES)}")
    return 0


def main(argv):
    if argv == ["--self-test"]:
        return self_test()
    if len(argv) != 2:
        print(__doc__)
        return 2
    rc, lines = load_logs(argv[0], argv[1])
    for line in lines:
        print(line)
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
