// sub_lines_probe.c - records what libmpv does when sub-lines is read on an empty subtitle track (Phase 38, plan 38-04, SUBI-03; mpv#19053).
//
// Purpose: mpv#19053. Reading the sub-lines property on a subtitle track that
// holds no events reaches sub_get_lines() (native/mpv/sub/dec_sub.c:622-637),
// which calls qsort() twice on res->entries (:628 and :632). On an empty track
// the sd_ass get_lines() implementation (native/mpv/sub/sd_ass.c:1031-1067)
// yields entries == NULL and num_entries == 0, i.e. qsort(NULL, 0, ...) - a
// null pointer passed as argument 1, which is undefined behaviour. Whether
// UBSan reports and aborts on that call is UNVERIFIED until this probe has run
// on the CI sanitizers build; this file is the instrument that answers it.
//
// THIS FILE IS A REPRODUCTION INSTRUMENT, NOT A SAFETY ASSERTION. It reaches
// the empty-track read path with nothing but the public libmpv client API,
// prints one line and exits. It never judges what libmpv returned: "UBSan
// reported nothing" is a result exactly as "UBSan aborted the process" is.
// When UBSan aborts, the abort IS the finding - the exit status and the
// sanitizer report are recorded verbatim by the CI step that runs this probe;
// this probe does not evaluate them.
//
// Output (stdout, exactly one line):
//   SUBLINES-PROBE count=<n> sid=<v> rc=<mpv_status>
//     count  number of entries in the sub-lines list; an empty track should
//            report 0; -1 = the empty-track read path was not reached
//     sid    id of the current subtitle track when sub-lines was read;
//            "n/a" = no subtitle track was selected
//     rc     status of mpv_get_property("sub-lines"); negative = the property
//            was unavailable (no current subtitle track)
// Progress lines go to stderr as "SUBLINES-STEP <what>"; mpv log messages
// (warn and above) are echoed to stderr unchanged.
//
// Exit codes (C test convention: 0 pass / 1 fail / 77 skip):
//   0   data was read - sub-lines was read on the selected subtitle track,
//       whatever count is. This includes "no sanitizer report" as a result.
//   77  NOT covered - the empty-track read path was not reached, so nothing
//       was measured: no subtitle track is selected (reading sid returned a
//       negative status), or sub-lines is unavailable (negative status), or
//       the probe's input files could not be written, or no directory was
//       given. 77 means "no data"; it never means "no sanitizer report".
//   1   the probe itself could not run: mpv_create, mpv_initialize or loadfile
//       failed, any option write was rejected (vo / ao / ao-null-untimed /
//       idle / keep-open / sub-files), the core shut down before
//       MPV_EVENT_PLAYBACK_RESTART, or the event did not arrive within 10 s.
//       A sanitizer abort (UBSan halt_on_error) also ends here.
//
// keep-open=yes is required. The carrier is only 2 s and under
// ao-null-untimed=yes the null audio output drains its buffer immediately
// (native/mpv/audio/out/ao_null.c), so without keep-open the file finishes
// within milliseconds; mpv goes idle and uninit_demuxer()
// (native/mpv/player/loadfile.c) tears every track down, after which sub-lines
// is merely "unavailable" and the probe would measure nothing and return 77
// (not covered). With keep-open the file stops at its end and the tracks
// stay, so a read after MPV_EVENT_PLAYBACK_RESTART (before or after EOF - a
// timing nobody has measured) still finds the empty track.
//
// Build (CI sanitizers job; the same -fsanitize flags as the instrumented
// libmpv it probes, so probe and library share one sanitizer runtime). One
// line on purpose: a // comment that ends with a backslash is a multi-line
// comment to GCC (-Wcomment), which -Werror turns into a compile error
// (MSVC /W4 /WX does not warn; CI run 52370763709 failed on exactly that).
//   cc -std=c11 -Wall -Wextra -Werror -g -fsanitize=address,undefined -I native/mpv/include tools/sub_lines_probe.c $(pkg-config --libs mpv) -o sub_lines_probe
// Build (local, MSVC syntax check only - /Zs emits no object file):
//   cl -nologo -std:c11 -W4 -WX -Zs -Inative\mpv\include tools\sub_lines_probe.c
// Run:
//   sub_lines_probe <tmpdir>      (writes carrier.wav and empty.ass there)

#ifdef _MSC_VER
// MSVC deprecates fopen() (C4996, an error under /WX). This is the flag the
// vendored mpv build itself uses for MSVC (native/mpv/meson.build).
#define _CRT_SECURE_NO_WARNINGS
#endif

#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include <mpv/client.h>

// --- Exit codes and reporting ----------------------------------------------
#define EXIT_OK 0
#define EXIT_FAIL 1
#define EXIT_SKIP 77

#define FAIL(...) do { fprintf(stderr, "FAIL: " __VA_ARGS__); fputc('\n', stderr); return EXIT_FAIL; } while (0)
#define SKIP(...) do { fprintf(stderr, "SKIP(77): " __VA_ARGS__); fputc('\n', stderr); return EXIT_SKIP; } while (0)
static void step(const char *what) { fprintf(stderr, "SUBLINES-STEP %s\n", what); }

// --- Input files ------------------------------------------------------------
// Paths are joined with snprintf(); anything longer is reported, not truncated.
#define PROBE_PATH_MAX 4096

static char carrier_path[PROBE_PATH_MAX];
static char sub_path[PROBE_PATH_MAX];

// An ASS script that is only a header and has no [Events] section: the
// external subtitle track it is meant to create holds zero events - the
// "empty track" of #19053.
static const char empty_ass[] =
    "[Script Info]\n"
    "ScriptType: v4.00+\n";

// 2 s of 8 kHz mono PCM s16: long enough for the tracks to be set up and
// kept (keep-open=yes), short enough to keep the probe fast.
#define WAV_RATE 8000
#define WAV_SECONDS 2
#define WAV_SAMPLES (WAV_RATE * WAV_SECONDS)
#define WAV_DATA_BYTES (WAV_SAMPLES * 2)
#define WAV_BYTES (44 + WAV_DATA_BYTES)
static unsigned char wav[WAV_BYTES];

static int join_path(char *out, size_t size, const char *dir, const char *name)
{
    int n = snprintf(out, size, "%s/%s", dir, name);
    return n >= 0 && (size_t)n < size;
}

static void put_le(unsigned char *p, uint32_t v, int n)
{
    for (int i = 0; i < n; i++)
        p[i] = (unsigned char)(v >> (8 * i));
}

static void make_wav(void)
{
    unsigned char *h = wav;
    memcpy(h, "RIFF", 4);
    put_le(h + 4, WAV_BYTES - 8, 4);
    memcpy(h + 8, "WAVEfmt ", 8);
    put_le(h + 16, 16, 4);
    put_le(h + 20, 1, 2);       // PCM
    put_le(h + 22, 1, 2);       // mono
    put_le(h + 24, WAV_RATE, 4);
    put_le(h + 28, WAV_RATE * 2, 4);
    put_le(h + 32, 2, 2);       // block align
    put_le(h + 34, 16, 2);      // bits per sample
    memcpy(h + 36, "data", 4);
    put_le(h + 40, WAV_DATA_BYTES, 4);
    // Square wave so the payload is not trivially all zeros.
    for (int i = 0; i < WAV_SAMPLES; i++) {
        int16_t s = (i / 20) % 2 ? 4000 : -4000;
        put_le(h + 44 + 2 * i, (uint16_t)s, 2);
    }
}

// Returns 0 when every byte was written and the file closed cleanly.
static int write_file(const char *path, const void *data, size_t size)
{
    FILE *f = fopen(path, "wb");
    if (!f)
        return -1;
    size_t written = fwrite(data, 1, size, f);
    // Close before judging, so that a flush error on close is caught as well.
    int closed = fclose(f);
    return written == size && closed == 0 ? 0 : -1;
}

// --- mpv helpers ------------------------------------------------------------
// Waits (bounded) for MPV_EVENT_PLAYBACK_RESTART and echoes log messages.
// Returns 0 when the event arrived; -1 when the deadline passed; -2 when the
// core shut down first (reported separately, review IN-03).
static int wait_playback_restart(mpv_handle *mpv, double timeout_s)
{
    const int64_t deadline = mpv_get_time_us(mpv) + (int64_t)(timeout_s * 1e6);
    while (mpv_get_time_us(mpv) < deadline) {
        mpv_event *ev = mpv_wait_event(mpv, 0.25);
        if (ev->event_id == MPV_EVENT_LOG_MESSAGE) {
            mpv_event_log_message *m = ev->data;
            fprintf(stderr, "  mpv[%s] %s: %s", m->level, m->prefix, m->text);
        } else if (ev->event_id == MPV_EVENT_PLAYBACK_RESTART) {
            return 0;
        } else if (ev->event_id == MPV_EVENT_SHUTDOWN) {
            return -2;
        } else if (ev->event_id == MPV_EVENT_END_FILE) {
            // Recorded only: under keep-open the carrier should not end
            // before PLAYBACK_RESTART; if it does, the reason is the data.
            mpv_event_end_file *ef = ev->data;
            fprintf(stderr, "  mpv END_FILE reason=%d error=%d\n", (int)ef->reason, ef->error);
        }
    }
    return -1;
}

// --- The probe --------------------------------------------------------------
// Drives one mpv instance into the empty-track read path and prints the one
// output line. Returns the exit code; never judges what libmpv returned.
static int probe(mpv_handle *mpv)
{
    // Every option write is checked (review WR-01): the header calls
    // keep-open=yes required, and a silently rejected option would make
    // "measured under the documented configuration" indistinguishable from
    // "the configuration never took effect" in the one output line.
    static const struct { const char *name; const char *value; } opts[] = {
        { "vo", "null" },
        { "ao", "null" },
        { "ao-null-untimed", "yes" },
        { "idle", "yes" },
        { "keep-open", "yes" },   // required, see header
    };
    for (size_t i = 0; i < sizeof opts / sizeof opts[0]; i++) {
        int e = mpv_set_option_string(mpv, opts[i].name, opts[i].value);
        if (e < 0)
            FAIL("%s: %s", opts[i].name, mpv_error_string(e));
    }
    // Runtime option name on purpose: "sub-file" is a CLI-only alias
    // (options.c:730, m_option.h:788-791, m_config_frontend.c:361-364) that
    // mpv_set_option_string reports as "option not found" (client.c:1058).
    int err = mpv_set_option_string(mpv, "sub-files", sub_path);
    if (err < 0)
        FAIL("sub-files: %s", mpv_error_string(err));
    if (mpv_initialize(mpv) < 0)
        FAIL("mpv_initialize");
    mpv_request_log_messages(mpv, "warn");

    step("loadfile carrier.wav replace");
    const char *cmd[] = { "loadfile", carrier_path, "replace", NULL };
    err = mpv_command(mpv, cmd);
    if (err < 0)
        FAIL("loadfile: %s", mpv_error_string(err));
    int waited = wait_playback_restart(mpv, 10.0);
    if (waited == -2)
        FAIL("mpv shut down before MPV_EVENT_PLAYBACK_RESTART");
    if (waited < 0)
        FAIL("timeout waiting for MPV_EVENT_PLAYBACK_RESTART");

    // The empty subtitle track must still be the selected one at this point.
    step("read sid");
    int64_t sid = -1;
    int rc = mpv_get_property(mpv, "sid", MPV_FORMAT_INT64, &sid);
    if (rc < 0) {
        printf("SUBLINES-PROBE count=-1 sid=n/a rc=%d\n", rc);
        step("no selected subtitle track: not covered (77)");
        return EXIT_SKIP;
    }

    // The read under test: on an empty track this is qsort(NULL, 0, ...).
    step("read sub-lines");
    mpv_node node;
    memset(&node, 0, sizeof node);
    rc = mpv_get_property(mpv, "sub-lines", MPV_FORMAT_NODE, &node);
    if (rc < 0) {
        printf("SUBLINES-PROBE count=-1 sid=%" PRId64 " rc=%d\n", sid, rc);
        step("sub-lines unavailable: not covered (77)");
        return EXIT_SKIP;
    }
    // An empty track comes back as MPV_FORMAT_NODE_ARRAY with num == 0. The
    // union member is only read for list formats (client.h contract); anything
    // else is reported as count=-1 and never guessed. The MAP arm and the
    // NULL-list fallback are defensive only: mpv's mp_property_sub_lines always
    // builds a NODE_ARRAY with a non-NULL list (player/command.c,
    // misc/node.c:19-30), so on the vendored tree only the ARRAY arm runs
    // (review IN-01).
    int count = -1;
    if (node.format == MPV_FORMAT_NODE_ARRAY || node.format == MPV_FORMAT_NODE_MAP)
        count = node.u.list ? node.u.list->num : -1;
    printf("SUBLINES-PROBE count=%d sid=%" PRId64 " rc=%d\n", count, sid, rc);
    mpv_free_node_contents(&node);
    return EXIT_OK;
}

int main(int argc, char **argv)
{
    setvbuf(stdout, NULL, _IONBF, 0);
    setvbuf(stderr, NULL, _IONBF, 0);

    if (argc < 2)
        SKIP("usage: %s <tmpdir>", argv[0]);
    if (!join_path(carrier_path, sizeof carrier_path, argv[1], "carrier.wav") ||
        !join_path(sub_path, sizeof sub_path, argv[1], "empty.ass"))
        SKIP("path too long under %s", argv[1]);
    make_wav();
    step("write carrier.wav and empty.ass");
    if (write_file(carrier_path, wav, sizeof wav) < 0 ||
        write_file(sub_path, empty_ass, sizeof empty_ass - 1) < 0)
        SKIP("cannot write the probe files under %s", argv[1]);

    mpv_handle *mpv = mpv_create();
    if (!mpv)
        FAIL("mpv_create");
    // From here on the handle is destroyed on every path.
    int rc = probe(mpv);
    mpv_terminate_destroy(mpv);
    return rc;
}
