@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

import 'fixtures/subtitle_probe.dart';

const _prefix = '1\n00:00:00,500 --> 00:00:01,500\n';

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
  try {
    await player.mpv.commandAsync(['sub-add', url]).result;
  } on MpvException catch (e) {
    _row('reply-order', {
      'visibleAtReply': false,
      'sidAtReply': null,
      'eventArrived': false,
      'projectionMatches': false,
      'error': e.message,
    });
    _clear(player);
    return;
  }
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

Future<({bool ok, String text, String? error})> _sample(
  Player player,
  String url,
) async {
  try {
    await player.mpv.commandAsync(['sub-add', url]).result;
    final ok = _rows(player).isNotEmpty;
    await seekAndWaitRestart(player, const Duration(seconds: 1));
    return (
      ok: ok,
      text: player.mpv.getPropertyString('sub-text') ?? '',
      error: null,
    );
  } on MpvException catch (e) {
    // The operation can include the URL and thus the entire subtitle.
    return (ok: _rows(player).isNotEmpty, text: '', error: e.message);
  } finally {
    _clear(player);
  }
}

void _row(String probe, Map<String, Object?> data) =>
    probeRow('subt-mem-1', {'probe': probe, ...data});

void main() {
  final skip = realBundleRequired();
  test(
    'record memory stream observations',
    () async {
      stdout.encoding = utf8;
      final dir = Directory.systemTemp.createTempSync('subt39-memory-');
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

      final wav = writeSilentWav(dir, 'carrier.wav');
      await openAndWaitRestart(player, wav);
      const short = '${_prefix}example\n';
      final url = memorySubtitleUrl(short);
      // Use the first track in a fresh player to exclude stale projections.
      await _reply(player, url);
      for (final bytes in [
        1024,
        64 << 10,
        256 << 10,
        1 << 20,
        4 << 20,
        16 << 20,
      ]) {
        final start = '${_prefix}PAYLOAD-MARKER $bytes\n';
        final srt = '$start${'X' * (bytes - start.length - 1)}\n';
        final size = utf8.encode(srt).length;
        expect(size, bytes);
        final result = await _sample(player, memorySubtitleUrl(srt));
        _row('payload', {
          'bytes': size,
          'ok': result.ok,
          'marker': result.text.contains('PAYLOAD-MARKER $bytes'),
          'error': result.error,
        });
      }

      final noExt = await _sample(player, url);
      bool? fallbackOk;
      if (!noExt.ok) {
        final fallback = Player(
          options: const {'vo': 'null', 'ao': 'null', 'sub-demuxer': 'srt'},
        );
        addTearDown(fallback.dispose);
        await openAndWaitRestart(fallback, wav);
        fallbackOk = (await _sample(fallback, url)).ok;
      }
      _row('probe-noext', {
        'ok': noExt.ok,
        'error': noExt.error,
        'fallbackOk': fallbackOk,
      });
      for (final (name, value) in [
        ('nonascii', '中文字幕 🌏'),
        ('percent', '100%20 字幕\n%'),
      ]) {
        final srt = '$_prefix$value\n';
        final result = await _sample(player, memorySubtitleUrl(srt));
        _row(name, {
          'ok': result.ok,
          'error': result.error,
          'bytes': utf8.encode(srt).length,
          'exact': value == result.text,
        });
      }
      final hex = utf8
          .encode(short)
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      final sample = await _sample(player, 'hex://$hex');
      _row('hex', {'ok': sample.ok, 'error': sample.error});
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
