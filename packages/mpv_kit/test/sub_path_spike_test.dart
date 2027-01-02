@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

List<Map<String, Object?>> _rows(Player player) =>
    (player.mpv.getProperty('track-list') as List)
        .whereType<Map<String, Object?>>()
        .where((t) => t['type'] == 'sub' && t['external'] == true)
        .toList();

void _clear(Player player) {
  for (final t in _rows(player)) {
    player.mpv.command(['sub-remove', t['id']]);
  }
  expect(_rows(player).length, 0);
}

Future<void> _reply(Player player, String url) async {
  await player.mpv.commandAsync(['sub-add', url]).result;
  final row = _rows(player).firstOrNull;
  final sid = player.mpv.getProperty('sid');
  bool matches(MpvTrack t) => t.type == MpvTrackType.sub && t.external;
  MpvTrack? projected;
  try {
    final tracks = await until(player.tracks, (ts) => ts.any(matches));
    projected = tracks.firstWhere(matches);
  } on TimeoutException {
    // Absence of a projection is an observation.
  }
  _row('reply-order', {
    'visibleAtReply': row != null,
    'sidAtReply': sid,
    'eventArrived': projected != null,
    'projectionMatches':
        projected != null &&
        projected.id == row?['id'] &&
        projected.externalFilename == row?['external-filename'],
  });
  _clear(player);
}

void _row(String probe, Map<String, Object?> data) =>
    probeRow('subt-path-1', {'probe': probe, ...data});

void main() {
  final skip = realBundleRequired();
  test(
    'record external path and selection observations',
    () async {
      stdout.encoding = utf8;
      final dir = Directory.systemTemp.createTempSync('subt39-path-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final player = Player(options: const {'vo': 'null', 'ao': 'null'});
      addTearDown(player.dispose);
      _row('self', {
        'pid': pid,
        'libmpv': Platform.environment['MPV_KIT_LIBMPV_PATH'],
        'dart': Platform.version,
        'carrier': 'WAV 8 kHz mono, 8 s',
        'frameSize': null,
      });

      await openAndWaitRestart(player, writeSilentWav(dir, 'carrier.wav'));
      final awkward = createAwkwardPathDir(dir);
      final sample = writeSequentialSrt(awkward, 'probe.srt');
      final m = player.mpv;
      await _reply(player, sample);

      for (final (kind, name) in [
        ('space', 'a b.srt'),
        ('chinese', '字幕.srt'),
        ('percent', '100%20.srt'),
      ]) {
        final path = writeSequentialSrt(awkward, name);
        String? error;
        try {
          await m.commandAsync(['sub-add', path, 'select']).result;
        } on MpvException catch (e) {
          error = e.message;
        }
        final row = _rows(player).firstOrNull;
        _row('path', {
          'kind': kind,
          'path': path,
          'externalFilename': row?['external-filename'],
          'sameAsGiven': row?['external-filename'] == path,
          'sidSwitched': row != null && m.getProperty('sid') == row['id'],
          'ok': row != null,
          'error': error,
        });
        _clear(player);
      }

      for (final (probe, flags) in [
        ('cached', 'cached'),
        ('select-twice', 'select'),
        ('auto-cached', 'auto+cached'),
      ]) {
        try {
          await m.commandAsync([
            'sub-add',
            sample,
            'select',
            'Original',
            'eng',
          ]).result;
          final before = _rows(player);
          final id = before.firstOrNull?['id'];
          player.selectTrack(MpvTrackType.sub, null);
          await m.commandAsync([
            'sub-add',
            sample,
            flags,
            'Replacement',
            'chi',
          ]).result;
          final after = _rows(player);
          final sid = m.getProperty('sid');
          final original = after.where((t) => t['id'] == id).firstOrNull;
          _row(probe, {
            'trackCountBefore': before.length,
            'trackCountAfter': after.length,
            'sidIsOriginal': sid == id,
            'sidSwitched': after.any((t) => t['id'] == sid),
            'titleIgnored':
                sid == id &&
                original?['title'] == 'Original' &&
                original?['lang'] == 'eng',
            'ok': after.isNotEmpty,
            'error': null,
          });
        } on MpvException catch (e) {
          _row(probe, {'ok': false, 'error': e.message});
        } finally {
          _clear(player);
        }
      }
    },
    skip: skip,
    timeout: const Timeout(probeTimeout),
  );
}
