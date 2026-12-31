// Real-libmpv P3 probe for mpv#18676 (headless, vo=null, ao=null): after a
// paused exact seek into an external PGS `.sup`, is there a current subtitle?
// Fails loudly if libmpv cannot be loaded (no silent skip).
//
// Recording instrument, not a safety assertion: `expect` pins the
// preconditions only — the sample's structure, the demuxer accepting it, the
// sequential control reading the 2-6 s window (the probe can see a subtitle
// at all) and `sub-start` being unavailable right before the first reload.
// The seek / reload / reseek / reload-again readings are recorded as read.
//
// Bitmap tracks carry no text, so `sub-text` is always empty for them; the
// only usable observables are `sub-start` / `sub-end` (get_times,
// sd_lavc.c:613), both possibly unavailable and therefore read through
// tryGetProperty. `sub-text` is still recorded on the seek row as the
// counter-check. The sample's DTS is zero on every segment, unlike a real
// Blu-ray `.sup`: enough to reproduce the structure, not enough to judge a
// fix for real `.sup` files (fixtures/pgs/README.md).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

const _caseTimeout = Timeout(Duration(minutes: 2));
const _options = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'keep-open-pause': 'no',
};

/// Package-relative on purpose: `dart test` runs with the package root as
/// its working directory, and the sample is committed (38-01) — so a missing
/// file is a failure, never a skip.
const _supPath = 'test/fixtures/pgs/sub.sup';

/// Bound for every "did `sub-start` change after the reload" wait. Running
/// out of it is a recorded observation, never a failure.
const _reloadWindow = Duration(seconds: 10);

late Directory _tmp;
late String _wav;

void main() {
  final skip = realBundleRequired();
  setUpAll(() {
    _tmp = Directory.systemTemp.createTempSync('mpv_kit_subprobe_p3');
    _wav = writeSilentWav(_tmp, 'media.wav', seconds: 20);
  });
  tearDownAll(() => _tmp.deleteSync(recursive: true));

  // No skip here: the structure check needs no libmpv.
  group('P3 #18676 sample integrity', () {
    test('sub.sup is the committed 1683-byte, 24-segment PGS sample', () {
      final file = File(_supPath);
      expect(
        file.existsSync(),
        isTrue,
        reason:
            '$_supPath is missing — it is a committed read-only sample '
            '(38-01) and is never regenerated here',
      );
      final bytes = file.readAsBytesSync();
      expect(bytes.length, 1683);

      // Walk segment by segment: 2-byte magic `PG`, 4-byte big-endian PTS,
      // 4-byte big-endian DTS, 1-byte type, 2-byte big-endian payload length,
      // then the payload. A malformed segment fails the structure itself.
      final data = ByteData.sublistView(bytes);
      final typeCounts = <int, int>{};
      final ptsMs = <int>{};
      var offset = 0;
      var segments = 0;
      var dtsAllZero = true;
      while (offset < bytes.length) {
        expect(
          bytes.length - offset,
          greaterThanOrEqualTo(13),
          reason: 'truncated segment header at byte $offset',
        );
        expect(
          data.getUint8(offset),
          0x50,
          reason:
              'segment $segments at byte $offset does not start with '
              "the two-byte magic 'PG' (0x50 0x47)",
        );
        expect(data.getUint8(offset + 1), 0x47, reason: 'same as above');
        final pts = data.getUint32(offset + 2, Endian.big);
        final dts = data.getUint32(offset + 6, Endian.big);
        final type = data.getUint8(offset + 10);
        final length = data.getUint16(offset + 11, Endian.big);
        typeCounts[type] = (typeCounts[type] ?? 0) + 1;
        // 90 kHz clock -> milliseconds.
        ptsMs.add(pts ~/ 90);
        if (dts != 0) dtsAllZero = false;
        offset += 13 + length;
        segments++;
      }
      expect(offset, bytes.length, reason: 'segments must consume the file');
      expect(segments, 24);
      // PCS (0x16) x6, WDS (0x17) x6, PDS (0x14) x3, object data (0x15) x3,
      // END (0x80) x6.
      expect(typeCounts, {0x16: 6, 0x17: 6, 0x14: 3, 0x15: 3, 0x80: 6});
      expect(ptsMs, {2000, 6000, 8000, 12000, 14000, 18000});
      // Recorded, not asserted: a real Blu-ray `.sup` has a non-zero DTS on
      // every segment. This sample is enough to reproduce the structure of
      // the issue, not to judge a fix against real `.sup` files.
      probeRow('subi-18676-1', {
        'probe': 'fixture',
        'bytes': bytes.length,
        'segments': segments,
        'dtsAllZero': dtsAllZero,
      });
    });
  });

  group('P3 #18676 (real libmpv)', () {
    test(
      'sequential control: no seek, play into the 2-6 s window, pause, read',
      () async {
        final p = _newPlayer();
        await _loadPgs(p);
        // The orchestrator's control: never seek, play from the start into
        // the first display window, then pause and read. The decoder has
        // been fed every segment during playback, so the paused read is a
        // valid value with no further wait.
        p.mpv.setProperty('pause', false);
        await until(
          p.position,
          (pos) => !pos.isNegative && pos >= const Duration(seconds: 3),
        );
        p.mpv.setProperty('pause', true);
        final se = subStartEnd(p);
        expect(
          se?.start,
          2.0,
          reason:
              'the probe cannot see the subtitle at all: sequential '
              'playback into the 2-6 s window read sub-start ${se?.start} '
              '(the sub-start / sub-end observables are unusable)',
        );
        probeRow('subi-18676-1', {
          'probe': 'sequential',
          'start': se?.start,
          'end': se?.end,
          'timePos': p.mpv.getProperty('time-pos'),
        });
      },
      timeout: _caseTimeout,
    );

    test('paused seek into the 2-6 s window, then sub-reload, reseek, '
        'reload again', () async {
      final p = _newPlayer();
      await _loadPgs(p);
      final sidBefore = p.mpv.getProperty('sid');
      expect(
        sidBefore,
        1,
        reason:
            'precondition: the .sup must be the selected main subtitle '
            '(sid read $sidBefore)',
      );

      // Seek hit criterion: 4.0 s lies inside the 2-6 s window, yet there
      // is no current subtitle (sub-start unavailable). Recorded, not
      // asserted: a non-null start is the "does not reproduce" reading.
      await seekAndWaitRestart(p, const Duration(milliseconds: 4000));
      final seekSe = subStartEnd(p);
      probeRow('subi-18676-1', {
        'probe': 'seek',
        'at': 4.0,
        'start': seekSe?.start,
        'timePos': p.mpv.getProperty('time-pos'),
        'hit': seekSe?.start == null,
        'subTextLines': subTextLines(p),
      });

      // First half of the recipe: `sub-reload`. Subscribe FIRST, take the
      // initial push (expected unavailable — pinned below), then send the
      // command and wait for the stream to leave null, bounded. The wait is
      // on `sub-start` itself, never on the track list: this probe has one
      // subtitle track, so the re-added file gets tid 1 back and the
      // track-list comes out identical (no tracks event at all).
      final w1 = _SubStartWatch(p);
      var restored1 = true;
      try {
        final initial = await w1.initial;
        expect(
          initial,
          isNull,
          reason:
              'precondition: sub-start must be unavailable right before '
              'the reload — only then does waiting for a change mean '
              'anything (initial push read $initial)',
        );
        await p.mpv.commandAsync(['sub-reload']).result;
        try {
          await w1.restored;
        } on TimeoutException {
          restored1 = false;
        }
      } on Object catch (err) {
        // The normal row is printed only on the success path; without this a
        // failure here (initial push timed out, precondition failed) would
        // leave the stream errors nowhere in the evidence (review IN-13).
        probeRow('subi-18676-1', {
          'probe': 'reload',
          'error': err.toString(),
          'observeErrors': [for (final e in w1.errors) e.toString()],
        });
        rethrow;
      } finally {
        await w1.cancel();
      }
      final reloadSe = subStartEnd(p);
      probeRow('subi-18676-1', {
        'probe': 'reload',
        'start': reloadSe?.start,
        'timePos': p.mpv.getProperty('time-pos'),
        'sidBefore': sidBefore,
        'sidAfter': p.mpv.getProperty('sid'),
        'restored': restored1,
        // Stream errors would otherwise vanish from the evidence (review
        // IN-06): "the observer never got established" and "sub-start stayed
        // unavailable" would look the same.
        'observeErrors': [for (final e in w1.errors) e.toString()],
      });

      // Second half of the recipe: seek elsewhere (reseek), then reload
      // once more on the same Player (reload-again). Both readings are
      // recorded whatever they are.
      await seekAndWaitRestart(p, const Duration(milliseconds: 14500));
      final reseekSe = subStartEnd(p);
      probeRow('subi-18676-1', {
        'probe': 'reseek',
        'at': 14.5,
        'start': reseekSe?.start,
        'timePos': p.mpv.getProperty('time-pos'),
      });
      final w2 = _SubStartWatch(p);
      var restored2 = true;
      try {
        // The initial push is the pre-reload reading; it is taken here so
        // the wait below only sees values pushed after it.
        await w2.initial;
        await p.mpv.commandAsync(['sub-reload']).result;
        try {
          await w2.restored;
        } on TimeoutException {
          restored2 = false;
        }
      } on Object catch (err) {
        probeRow('subi-18676-1', {
          'probe': 'reload-again',
          'error': err.toString(),
          'observeErrors': [for (final e in w2.errors) e.toString()],
        });
        rethrow;
      } finally {
        await w2.cancel();
      }
      final againSe = subStartEnd(p);
      probeRow('subi-18676-1', {
        'probe': 'reload-again',
        'startBefore': reseekSe?.start,
        'start': againSe?.start,
        'timePos': p.mpv.getProperty('time-pos'),
        'restored': restored2,
        'observeErrors': [for (final e in w2.errors) e.toString()],
      });
    }, timeout: _caseTimeout);
  }, skip: skip);
}

/// A paused, never-played Player with the probe's pinned options; disposed
/// through `addTearDown` so every case owns exactly its own core.
Player _newPlayer() {
  final p = Player(options: _options);
  addTearDown(p.dispose);
  return p;
}

/// Opens the 20 s WAV paused and adds the PGS sample; resolves once the
/// selected main subtitle is the PGS track. The track is identified by
/// `codec`, never by `image`: 0.42.0's `track-list` reports `image: false`
/// for a PGS track too — that flag means a still picture (set at
/// demux_lavf.c:809), not a bitmap subtitle. Not appearing within the bound
/// means this bundle's `sup` demuxer does not accept the DTS-all-zero
/// sample (U6): the probe is not covered, and the sample is never swapped.
Future<void> _loadPgs(Player p) async {
  await openAndWaitRestart(p, _wav, play: false);
  await p.addSubtitle(_supPath);
  try {
    await until(
      p.tracks,
      (l) => l.any(
        (t) =>
            t.type == MpvTrackType.sub &&
            t.selected &&
            t.codec == 'hdmv_pgs_subtitle',
      ),
    );
  } on TimeoutException {
    fail(
      'this bundle did not accept the DTS-all-zero PGS sample within 10 s — '
      'no selected hdmv_pgs_subtitle track appeared (U6); not covered',
    );
  }
}

/// Subscribe-first watcher for `sub-start` around a `sub-reload`.
///
/// `observeProperty` pushes the current value once on subscription, then
/// every change. [initial] is that first push (= the reading before the
/// command); [restored] resolves on the first non-null value pushed AFTER it
/// and throws [TimeoutException] when `sub-start` never became available
/// within [_reloadWindow]. Everything the stream produced is kept in
/// [values] for the record.
class _SubStartWatch {
  _SubStartWatch(Player p) : _changes = p.mpv.observeProperty('sub-start') {
    _sub = _changes.listen(_onValue, onError: errors.add);
  }

  final Stream<Object?> _changes;
  late final StreamSubscription<Object?> _sub;
  final values = <Object?>[];
  final errors = <Object>[];
  final _initial = Completer<Object?>();
  final _restored = Completer<void>();

  void _onValue(Object? v) {
    if (values.isEmpty) _initial.complete(v);
    values.add(v);
    if (values.length > 1 && v != null && !_restored.isCompleted) {
      _restored.complete();
    }
  }

  Future<Object?> get initial => _initial.future.timeout(_reloadWindow);
  Future<void> get restored => _restored.future.timeout(_reloadWindow);

  Future<void> cancel() => _sub.cancel();
}
