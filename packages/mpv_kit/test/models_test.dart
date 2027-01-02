// Pure-Dart unit tests: node parsing of the Player models, error mapping,
// option validation, event decoding from hand-built native structs and the
// in-memory stream source. None of these need libmpv.
@TestOn('vm')
library;

import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

void main() {
  group('MpvTrack.fromNode', () {
    test('reads forced, image and external-filename from the same node', () {
      final node = <String, Object?>{
        'id': 3,
        'type': 'sub',
        'forced': true,
        'image': true,
        'external-filename': '/tmp/a b/字幕.srt',
      };
      final t = MpvTrack.fromNode(node);
      expect(t.forced, isTrue);
      expect(t.image, isTrue);
      expect(t.externalFilename, '/tmp/a b/字幕.srt');
      expect(t.raw, same(node));
    });

    test('subtitle fields can be absent', () {
      final t = MpvTrack.fromNode({'type': 'sub'});
      expect(t.forced, isFalse);
      expect(t.image, isFalse);
      expect(t.externalFilename, isNull);
    });

    test('const tracks keep their defaults', () {
      const t = MpvTrack(id: 1, type: MpvTrackType.sub);
      expect(t.forced, isFalse);
      expect(t.image, isFalse);
      expect(t.externalFilename, isNull);
    });

    test('parses every documented field', () {
      final node = <String, Object?>{
        'id': 2,
        'type': 'audio',
        'title': 'Commentary',
        'lang': 'en',
        'codec': 'aac',
        'selected': true,
        'default': true,
        'external': true,
        'demux-w': 1920.0, // doubles are rounded
        'demux-h': 1080,
        'demux-channel-count': 6,
      };
      final t = MpvTrack.fromNode(node);
      expect(t.id, 2);
      expect(t.type, MpvTrackType.audio);
      expect(t.title, 'Commentary');
      expect(t.lang, 'en');
      expect(t.codec, 'aac');
      expect(t.selected, isTrue);
      expect(t.isDefault, isTrue);
      expect(t.external, isTrue);
      expect(t.width, 1920);
      expect(t.height, 1080);
      expect(t.channels, 6);
      expect(t.raw, same(node));
    });

    test('maps every type and tolerates missing fields', () {
      expect(MpvTrack.fromNode({'type': 'video'}).type, MpvTrackType.video);
      expect(MpvTrack.fromNode({'type': 'sub'}).type, MpvTrackType.sub);
      final t = MpvTrack.fromNode({'type': 'data', 'id': 'x'});
      expect(t.type, MpvTrackType.unknown);
      expect(t.id, -1);
      expect(t.selected, isFalse);
      expect(t.width, isNull);
    });
  });

  group('MpvPlaylistEntry', () {
    test('fromNode parses every documented field', () {
      final e = MpvPlaylistEntry.fromNode({
        'filename': 'a.mkv',
        'title': 'A',
        'current': true,
        'playing': true,
        'duration': 12.5,
        'id': 7,
      });
      expect(e.filename, 'a.mkv');
      expect(e.title, 'A');
      expect(e.current, isTrue);
      expect(e.isCurrent, isTrue);
      expect(e.playing, isTrue);
      expect(e.duration, const Duration(milliseconds: 12500));
      expect(e.id, 7);
    });

    test('fromNode is honestly empty when fields are omitted', () {
      final empty = MpvPlaylistEntry.fromNode(const {});
      expect(empty.filename, '');
      expect(empty.title, isNull);
      expect(empty.current, isFalse);
      expect(empty.isCurrent, isFalse);
      expect(empty.playing, isFalse);
      expect(empty.duration, isNull);
      expect(empty.id, isNull);
    });

    test('fromNode tolerates wrong types, negative, non-finite, and '
        'overflowing numbers without throwing', () {
      final bad = MpvPlaylistEntry.fromNode({
        'filename': 123,
        'title': 456,
        'current': 'yes',
        'playing': 1,
        'duration': 'soon',
        'id': 'seven',
      });
      expect(bad.filename, '');
      expect(bad.title, isNull);
      expect(bad.current, isFalse);
      expect(bad.isCurrent, isFalse);
      expect(bad.playing, isFalse);
      expect(bad.duration, isNull);
      expect(bad.id, isNull);

      for (final hostile in <Object?>[
        double.nan,
        double.infinity,
        double.negativeInfinity,
        -0.001,
        -5.0,
        1e305,
        1e20,
      ]) {
        final e = MpvPlaylistEntry.fromNode({
          'filename': 'f.mkv',
          'duration': hostile,
          'id': hostile,
        });
        expect(e.duration, isNull, reason: 'hostile duration $hostile');
        if (hostile is double && (!hostile.isFinite || hostile.abs() > 1e19)) {
          expect(e.id, isNull, reason: 'hostile id $hostile');
        }
      }

      // Zero duration is finite and non-negative.
      final zero = MpvPlaylistEntry.fromNode({
        'filename': 'z.mkv',
        'duration': 0.0,
      });
      expect(zero.duration, Duration.zero);
    });

    test('value equality, hashCode, and toString', () {
      const a = MpvPlaylistEntry(
        filename: 'a.mkv',
        title: 'A',
        current: true,
        playing: true,
        duration: Duration(seconds: 5),
        id: 7,
      );
      const b = MpvPlaylistEntry(
        filename: 'a.mkv',
        title: 'A',
        current: true,
        playing: true,
        duration: Duration(seconds: 5),
        id: 7,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(
        a.toString(),
        contains('MpvPlaylistEntry(a.mkv, title: A, current, playing'),
      );
      expect(
        a,
        isNot(
          const MpvPlaylistEntry(
            filename: 'a.mkv',
            title: 'A',
            current: true,
            playing: false,
            duration: Duration(seconds: 5),
            id: 7,
          ),
        ),
      );
      expect(
        a,
        isNot(
          const MpvPlaylistEntry(
            filename: 'a.mkv',
            title: 'A',
            current: true,
            playing: true,
            duration: Duration(seconds: 6),
            id: 7,
          ),
        ),
      );
      expect(
        a,
        isNot(
          const MpvPlaylistEntry(
            filename: 'a.mkv',
            title: 'A',
            current: false,
            playing: true,
            duration: Duration(seconds: 5),
            id: 7,
          ),
        ),
      );
      expect(
        a,
        isNot(
          const MpvPlaylistEntry(
            filename: 'a.mkv',
            title: 'A',
            current: true,
            playing: true,
            duration: Duration(seconds: 5),
            id: 8,
          ),
        ),
      );
    });
  });

  test('MpvChapter.fromNode converts seconds to Duration', () {
    final c = MpvChapter.fromNode({'time': 1.5, 'title': 'Intro'});
    expect(c.time, const Duration(milliseconds: 1500));
    expect(c.title, 'Intro');
    expect(MpvChapter.fromNode(const {}).time, Duration.zero);
  });

  test('MpvAudioParams.fromNode', () {
    final p = MpvAudioParams.fromNode({
      'format': 'floatp',
      'samplerate': 44100,
      'channels': 'stereo',
      'channel-count': 2,
    });
    expect(p.format, 'floatp');
    expect(p.sampleRate, 44100);
    expect(p.channels, 'stereo');
    expect(p.channelCount, 2);
    expect(MpvAudioParams.fromNode({}).sampleRate, isNull);
  });

  test('MpvAudioDevice value semantics', () {
    final a = MpvAudioDevice.fromNode({'name': 'auto', 'description': 'Auto'});
    expect(a, const MpvAudioDevice(name: 'auto', description: 'Auto'));
    expect(
      a.hashCode,
      const MpvAudioDevice(name: 'auto', description: 'Auto').hashCode,
    );
    expect(a.toString(), 'MpvAudioDevice(auto: Auto)');
    expect(MpvAudioDevice.fromNode({}).name, '');
  });

  group('MpvDemuxerCacheState.fromNode', () {
    test('parses every documented field', () {
      final s = MpvDemuxerCacheState.fromNode({
        'cache-end': 12.5,
        'reader-pts': 2.0,
        'cache-duration': 10.5,
        'fw-bytes': 1000,
        'total-bytes': 3000,
        'file-cache-bytes': 4096,
        'raw-input-rate': 125000,
        'eof': true,
        'underrun': false,
        'idle': true,
        'bof-cached': true,
        'eof-cached': false,
        'seekable-ranges': [
          {'start': 20.0, 'end': 30.0},
          {'start': 0.0, 'end': 12.5},
        ],
      })!;
      expect(s.cacheEnd, const Duration(milliseconds: 12500));
      expect(s.readerPts, const Duration(seconds: 2));
      expect(s.cacheDuration, const Duration(milliseconds: 10500));
      expect(s.forwardBytes, 1000);
      expect(s.totalBytes, 3000);
      expect(s.fileCacheBytes, 4096);
      expect(s.rawInputRate, 125000);
      expect([s.eof, s.underrun, s.idle], [true, false, true]);
      expect([s.bofCached, s.eofCached], [true, false]);
      // Sorted by start; mpv's own order is arbitrary.
      expect(s.seekableRanges, const [
        MpvSeekableRange(
          start: Duration.zero,
          end: Duration(milliseconds: 12500),
        ),
        MpvSeekableRange(
          start: Duration(seconds: 20),
          end: Duration(seconds: 30),
        ),
      ]);
      expect(
        () => s.seekableRanges.add(s.seekableRanges.first),
        throwsUnsupportedError,
      );
    });

    test('non-map input (property unavailable) is null', () {
      expect(MpvDemuxerCacheState.fromNode(null), isNull);
      expect(MpvDemuxerCacheState.fromNode('x'), isNull);
      expect(MpvDemuxerCacheState.fromNode(const [1]), isNull);
    });

    test('missing keys, wrong types and hostile numbers never throw', () {
      final s = MpvDemuxerCacheState.fromNode({
        'cache-end': double.nan,
        'reader-pts': double.infinity,
        'cache-duration': 'soon',
        'fw-bytes': -5,
        'total-bytes': double.nan,
        'raw-input-rate': double.negativeInfinity,
        'eof': 'yes',
        'seekable-ranges': [
          {'start': 5.0, 'end': 1.0}, // inverted
          {'start': double.nan, 'end': 3.0},
          {'start': 1.0},
          'not a map',
          {'start': 1.0, 'end': 2.0},
        ],
      })!;
      expect(s.cacheEnd, isNull);
      expect(s.readerPts, isNull);
      expect(s.cacheDuration, isNull);
      expect(s.forwardBytes, 0);
      expect(s.totalBytes, 0);
      expect(s.rawInputRate, isNull);
      expect(s.eof, isFalse);
      expect(s.seekableRanges, const [
        MpvSeekableRange(
          start: Duration(seconds: 1),
          end: Duration(seconds: 2),
        ),
      ]);
      expect(MpvDemuxerCacheState.fromNode({}), const MpvDemuxerCacheState());
    });

    test('caps an oversized seekable-ranges list', () {
      final s = MpvDemuxerCacheState.fromNode({
        'seekable-ranges': [
          for (var i = 0; i < 10000; i++) {'start': i * 1.0, 'end': i + 0.5},
        ],
      })!;
      expect(
        s.seekableRanges,
        hasLength(MpvDemuxerCacheState.maxSeekableRanges),
      );
    });

    test('value semantics', () {
      Map<String, Object?> node() => {
        'fw-bytes': 7,
        'seekable-ranges': [
          {'start': 0.0, 'end': 1.0},
        ],
      };
      final a = MpvDemuxerCacheState.fromNode(node());
      final b = MpvDemuxerCacheState.fromNode(node());
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(MpvDemuxerCacheState.fromNode({'fw-bytes': 7})));
      expect(a.toString(), contains('fw: 7 B'));
    });
  });

  test('album art tracks and replay gain values', () {
    expect(
      MpvTrack.fromNode({
        'id': 1,
        'type': 'video',
        'albumart': true,
      }).isAlbumArt,
      isTrue,
    );
    expect(MpvReplayGain.values.map((g) => g.value), ['no', 'track', 'album']);
  });

  test('MpvVideoParams.fromNode', () {
    final node = <String, Object?>{
      'w': 3840,
      'h': 2160,
      'pixelformat': 'p010',
      'primaries': 'bt.2020',
      'gamma': 'pq',
      'rotate': 90,
      'aspect': 16 / 9,
    };
    final p = MpvVideoParams.fromNode(node);
    expect((p.width, p.height), (3840, 2160));
    expect((p.pixelFormat, p.primaries, p.gamma), ('p010', 'bt.2020', 'pq'));
    expect(p.rotate, 90);
    expect(p.aspect, closeTo(1.7778, 1e-4));
    expect(p.raw, same(node));
    final empty = MpvVideoParams.fromNode(const {'aspect': 2});
    expect((empty.width, empty.rotate, empty.aspect), (null, 0, 2.0));
  });

  group('MpvScreenshot.fromNode', () {
    test('parses a well-formed node', () {
      final data = Uint8List(4 * 2 * 3);
      final s = MpvScreenshot.fromNode({
        'w': 2,
        'h': 3,
        'stride': 8,
        'format': 'rgba64',
        'data': data,
      });
      expect(s, isNotNull);
      expect((s!.width, s.height, s.stride, s.format), (2, 3, 8, 'rgba64'));
      expect(s.data, same(data));
    });

    test('defaults the format to bgr0', () {
      final s = MpvScreenshot.fromNode({
        'w': 1,
        'h': 1,
        'stride': 4,
        'data': Uint8List(4),
      });
      expect(s?.format, 'bgr0');
    });

    test('rejects malformed nodes', () {
      expect(MpvScreenshot.fromNode(null), isNull);
      expect(MpvScreenshot.fromNode('x'), isNull);
      expect(MpvScreenshot.fromNode({'w': 1, 'h': 1, 'stride': 4}), isNull);
      expect(
        MpvScreenshot.fromNode({'w': 1, 'stride': 4, 'data': Uint8List(4)}),
        isNull,
      );
    });
  });

  test('MpvMediaInfo and MpvPlaybackError hold their values', () {
    const info = MpvMediaInfo(
      path: '/a.mkv',
      width: 640,
      fps: 25,
      audioChannels: 2,
      duration: Duration(seconds: 3),
    );
    expect(
      (info.path, info.width, info.fps, info.audioChannels),
      ('/a.mkv', 640, 25.0, 2),
    );
    expect(info.hwdec, isNull);
    const err = MpvPlaybackError(
      error: MpvError.loadingFailed,
      message: 'loading failed',
      playlistEntryId: 3,
    );
    expect(err.toString(), 'MpvPlaybackError(loadingFailed: loading failed)');
    expect(MpvVideoAdjustment.values.map((a) => a.property), [
      'brightness',
      'contrast',
      'saturation',
      'gamma',
      'hue',
    ]);
  });

  group('errors', () {
    test('MpvError.fromCode maps known and unknown codes', () {
      for (final e in MpvError.values) {
        if (e == MpvError.unknown) continue;
        expect(MpvError.fromCode(e.code), e);
      }
      expect(MpvError.fromCode(-12345), MpvError.unknown);
    });

    test('MpvException exposes the typed error and formats itself', () {
      const withOp = MpvException(
        -8,
        'property not found',
        operation: 'get_property(foo)',
      );
      expect(withOp.error, MpvError.propertyNotFound);
      expect(
        withOp.toString(),
        'MpvException(propertyNotFound @ get_property(foo)): property not found',
      );
      const bare = MpvException(-20, 'error running command');
      expect(bare.toString(), 'MpvException(generic): error running command');
    });

    test('MpvLibraryNotFound lists every attempt', () {
      final e = MpvLibraryNotFound({'a.dll': 'not found', 'b.dll': 'bad'});
      final s = e.toString();
      expect(s, contains('a.dll: not found'));
      expect(s, contains('b.dll: bad'));
      expect(s, contains('MPV_KIT_LIBMPV_PATH'));
      expect(MpvLibrary.defaultNames, isNotEmpty);
    });
  });

  group('MpvOption.check', () {
    const range = MpvOption<double>(
      'volume',
      MpvOptionType.real,
      min: 0,
      max: 100,
    );
    const choiceRange = MpvOption<String>(
      'aid',
      MpvOptionType.choice,
      choices: ['no', 'auto'],
      min: 0,
      max: 10,
    );
    const choiceOnly = MpvOption<String>(
      'mode',
      MpvOptionType.choice,
      choices: ['a', 'b'],
    );
    const openEnded = MpvOption<int>('n', MpvOptionType.integer, min: 1);

    test('numeric ranges', () {
      range.check(0);
      range.check(100);
      expect(() => range.check(-1), throwsArgumentError);
      expect(() => range.check(100.5), throwsArgumentError);
      openEnded.check(1 << 40);
      expect(() => openEnded.check(0), throwsArgumentError);
    });

    test('choices, optionally with numeric strings in range', () {
      choiceRange.check('auto');
      choiceRange.check('3');
      expect(() => choiceRange.check('11'), throwsArgumentError);
      expect(() => choiceRange.check('bogus'), throwsArgumentError);
      choiceOnly.check('a');
      expect(() => choiceOnly.check('1'), throwsArgumentError);
    });

    test('string options are not validated; toString is the name', () {
      const s = MpvOption<String>('title', MpvOptionType.string);
      s.check('anything');
      expect(s.toString(), 'title');
      expect(MpvOptions.volume.toString(), 'volume');
    });
  });

  test('MpvCatalogEntry.toString is the name', () {
    const e = MpvCatalogEntry('pause', 'Pause playback.', writable: true);
    expect(e.toString(), 'pause');
    expect(e.writable, isTrue);
  });

  test('EndFileReason.fromCode', () {
    expect(EndFileReason.fromCode(0), EndFileReason.eof);
    expect(EndFileReason.fromCode(4), EndFileReason.error);
    expect(EndFileReason.fromCode(99), EndFileReason.unknown);
  });

  group('MpvMemoryStreamSource', () {
    test('reads, seeks with clamping and reports its size', () {
      final src = MpvMemoryStreamSource(Uint8List.fromList([1, 2, 3, 4, 5]));
      expect(src.size, 5);
      expect(src.read(2), [1, 2]);
      expect(src.read(10), [3, 4, 5]);
      expect(src.read(10), isEmpty); // EOF
      expect(src.seek(1), 1);
      expect(src.read(1), [2]);
      expect(src.seek(-5), 0);
      expect(src.seek(99), 5);
      src.close();
    });
  });

  group('MpvEventData.decode', () {
    // Builds an mpv_event in native memory, as libmpv would hand it out.
    MpvEventData decode(
      Arena a,
      int id, {
      int error = 0,
      int ud = 0,
      Pointer<Void>? data,
    }) {
      final e = a<MpvEvent>();
      e.ref
        ..eventId = id
        ..error = error
        ..replyUserdata = ud
        ..data = data ?? nullptr;
      return MpvEventData.decode(e);
    }

    test('payload-less events map to their classes', () {
      using((a) {
        expect(decode(a, MpvEventId.shutdown), isA<ShutdownEvent>());
        expect(decode(a, MpvEventId.fileLoaded), isA<FileLoadedEvent>());
        expect(decode(a, MpvEventId.idle), isA<IdleEvent>());
        expect(decode(a, MpvEventId.tick), isA<TickEvent>());
        expect(decode(a, MpvEventId.videoReconfig), isA<VideoReconfigEvent>());
        expect(decode(a, MpvEventId.audioReconfig), isA<AudioReconfigEvent>());
        expect(decode(a, MpvEventId.seek), isA<SeekEvent>());
        expect(
          decode(a, MpvEventId.playbackRestart),
          isA<PlaybackRestartEvent>(),
        );
        expect(decode(a, MpvEventId.queueOverflow), isA<QueueOverflowEvent>());
        final set = decode(a, MpvEventId.setPropertyReply, ud: 9, error: -8);
        expect(set, isA<SetPropertyReplyEvent>());
        expect((set.replyUserdata, set.error), (9, -8));
        final cmd = decode(a, MpvEventId.commandReply, ud: 3);
        expect(cmd, isA<CommandReplyEvent>());
        expect((cmd as CommandReplyEvent).result, isNull);
      });
    });

    test('unknown ids are preserved for forward compatibility', () {
      using((a) {
        final e = decode(a, 999);
        expect(e, isA<UnknownEvent>());
        expect((e as UnknownEvent).eventId, 999);
      });
    });

    test('client messages copy every argument', () {
      using((a) {
        final args = a<Pointer<Utf8>>(2);
        args[0] = 'hello'.toNativeUtf8(allocator: a);
        args[1] = 'wörld'.toNativeUtf8(allocator: a);
        final msg = a<MpvEventClientMessage>();
        msg.ref
          ..numArgs = 2
          ..args = args;
        final e = decode(a, MpvEventId.clientMessage, data: msg.cast());
        expect((e as ClientMessageEvent).args, ['hello', 'wörld']);
      });
    });

    test('log, start-file, end-file and hook payloads', () {
      using((a) {
        final log = a<MpvEventLogMessage>();
        log.ref
          ..prefix = 'cplayer'.toNativeUtf8(allocator: a)
          ..level = 'warn'.toNativeUtf8(allocator: a)
          ..text = 'careful\n'.toNativeUtf8(allocator: a)
          ..logLevel = 30;
        final l = decode(a, MpvEventId.logMessage, data: log.cast());
        expect(l, isA<LogMessageEvent>());

        final start = a<MpvEventStartFile>()..ref.playlistEntryId = 5;
        final s = decode(a, MpvEventId.startFile, data: start.cast());
        expect((s as StartFileEvent).playlistEntryId, 5);

        final end = a<MpvEventEndFile>();
        end.ref
          ..reason = 4
          ..error = -13
          ..playlistEntryId = 5
          ..playlistInsertId = 0
          ..playlistInsertNumEntries = 0;
        final ef = decode(a, MpvEventId.endFile, data: end.cast());
        expect(ef, isA<EndFileEvent>());

        final hook = a<MpvEventHook>();
        hook.ref
          ..name = 'on_load'.toNativeUtf8(allocator: a)
          ..id = 42;
        final h = decode(a, MpvEventId.hook, data: hook.cast()) as HookEvent;
        expect((h.name, h.id), ('on_load', 42));
      });
    });

    test('property events: format NONE means unavailable', () {
      using((a) {
        final prop = a<MpvEventProperty>();
        prop.ref
          ..name = 'duration'.toNativeUtf8(allocator: a)
          ..format = MpvFormat.none
          ..data = nullptr;
        final c = decode(a, MpvEventId.propertyChange, data: prop.cast());
        expect((c as PropertyChangeEvent).name, 'duration');
        expect(c.value, isNull);
        final g = decode(a, MpvEventId.getPropertyReply, data: prop.cast());
        expect((g as GetPropertyReplyEvent).name, 'duration');
      });
    });

    test('property events with a node value', () {
      using((a) {
        final prop = a<MpvEventProperty>();
        prop.ref
          ..name = 'track-list'.toNativeUtf8(allocator: a)
          ..format = MpvFormat.node
          ..data = writeNode([
            {'id': 1, 'type': 'video'},
          ], a).cast();
        final c = decode(a, MpvEventId.propertyChange, data: prop.cast());
        expect((c as PropertyChangeEvent).value, [
          {'id': 1, 'type': 'video'},
        ]);
      });
    });

    test('a property event decodes its node exactly once (PERF-01)', () {
      using((a) {
        final prop = a<MpvEventProperty>();
        prop.ref
          ..name = 'time-pos'.toNativeUtf8(allocator: a)
          ..format = MpvFormat.node
          ..data = writeNode(1.234, a).cast();
        final e = a<MpvEvent>();
        e.ref
          ..eventId = MpvEventId.propertyChange
          ..error = 0
          ..replyUserdata = 1
          ..data = prop.cast();
        final before = MpvEventData.propDecodesForTesting;
        MpvEventData.decode(e);
        expect(
          MpvEventData.propDecodesForTesting - before,
          1,
          reason: 'the name/value pair must come from a single _prop call',
        );
      });
    });
  });

  group('nodes', () {
    test('every supported value round-trips', () {
      using((a) {
        final value = <String, Object?>{
          'null': null,
          'flag': true,
          'int': -(1 << 40),
          'double': 0.25,
          'string': 'ünïcode',
          'list': [1, 'two', false],
          'bytes': Uint8List.fromList([0, 255, 7]),
        };
        expect(readNode(writeNode(value, a)), value);
      });
    });

    test('unknown formats are rejected', () {
      using((a) {
        final n = a<MpvNode>()..ref.format = 1234;
        expect(() => readNode(n), throwsUnsupportedError);
      });
    });
  });

  group('MpvPlaylistEvent value semantics', () {
    const a = MpvPlaylistEntry(filename: 'a.mkv', id: 1);
    const b = MpvPlaylistEntry(filename: 'b.mkv', id: 2);
    const c = MpvPlaylistEntry(filename: 'c.mkv', id: 3);

    MpvPlaylistEntry entryWith(String filename, {int? id, String? title}) =>
        MpvPlaylistEntry.fromNode({
          'filename': filename,
          'id': ?id,
          'title': ?title,
        });

    test('entries added/removed compare by content and copy defensively', () {
      final mutable = [a, b];
      final e1 = MpvPlaylistEntriesAdded(entries: mutable, snapshot: mutable);
      mutable.add(c);
      expect(
        e1.entries,
        hasLength(2),
        reason: 'snapshot is copied unmodifiable',
      );

      final e2 = MpvPlaylistEntriesAdded(entries: [a, b], snapshot: [a, b]);
      expect(e1, equals(e2));
      expect(e1.hashCode, e2.hashCode);
      expect(e1, isNot(MpvPlaylistEntriesAdded(entries: [a], snapshot: [a])));
      expect(e1.toString(), contains('MpvPlaylistEntriesAdded'));

      final r1 = MpvPlaylistEntriesRemoved(entries: [b], snapshot: [a]);
      final r2 = MpvPlaylistEntriesRemoved(entries: [b], snapshot: [a]);
      expect(r1, equals(r2));
      expect(r1.hashCode, r2.hashCode);
      expect(r1, isNot(e1));
      expect(r1.toString(), contains('MpvPlaylistEntriesRemoved'));
    });

    test('reordered, entry updated compare by value', () {
      final r1 = MpvPlaylistReordered(snapshot: [b, a]);
      final r2 = MpvPlaylistReordered(snapshot: [b, a]);
      expect(r1, equals(r2));
      expect(r1.hashCode, r2.hashCode);
      expect(r1, isNot(MpvPlaylistReordered(snapshot: [a, b])));
      expect(r1.toString(), contains('MpvPlaylistReordered'));

      const u1 = MpvPlaylistEntryUpdated(previous: a, entry: b);
      const u2 = MpvPlaylistEntryUpdated(previous: a, entry: b);
      expect(u1, equals(u2));
      expect(u1.hashCode, u2.hashCode);
      expect(u1, isNot(const MpvPlaylistEntryUpdated(previous: b, entry: a)));
      expect(u1.toString(), contains('MpvPlaylistEntryUpdated'));
    });

    test('current/playing changed compare position and id fields', () {
      const c1 = MpvPlaylistCurrentChanged(
        previousIndex: 0,
        index: 1,
        playlistEntryId: 7,
      );
      const c2 = MpvPlaylistCurrentChanged(
        previousIndex: 0,
        index: 1,
        playlistEntryId: 7,
      );
      expect(c1, equals(c2));
      expect(c1.hashCode, c2.hashCode);
      expect(
        c1,
        isNot(const MpvPlaylistCurrentChanged(previousIndex: 0, index: 1)),
      );
      expect(c1.toString(), contains('MpvPlaylistCurrentChanged'));
      expect(c1.toString(), contains('id: 7'));

      const p1 = MpvPlaylistPlayingChanged(
        previousIndex: 0,
        index: -1,
        playlistEntryId: 7,
        endReason: EndFileReason.redirect,
      );
      const p2 = MpvPlaylistPlayingChanged(
        previousIndex: 0,
        index: -1,
        playlistEntryId: 7,
        endReason: EndFileReason.redirect,
      );
      expect(p1, equals(p2));
      expect(p1.hashCode, p2.hashCode);
      expect(
        p1,
        isNot(
          const MpvPlaylistPlayingChanged(
            previousIndex: 0,
            index: -1,
            playlistEntryId: 7,
            endReason: EndFileReason.eof,
          ),
        ),
      );
      expect(p1.toString(), contains('MpvPlaylistPlayingChanged'));
      expect(p1.toString(), contains('endReason'));
    });

    test('a sealed switch can enumerate every event kind', () {
      final events = <MpvPlaylistEvent>[
        MpvPlaylistEntriesAdded(entries: [a], snapshot: [a]),
        MpvPlaylistEntriesRemoved(entries: [b], snapshot: [a]),
        MpvPlaylistReordered(snapshot: [b, a]),
        MpvPlaylistEntryUpdated(
          previous: a,
          entry: entryWith('a.mkv', id: 1, title: 'T'),
        ),
        const MpvPlaylistCurrentChanged(previousIndex: -1, index: 0),
        const MpvPlaylistPlayingChanged(previousIndex: -1, index: 0),
      ];
      final kinds = <String>{};
      for (final e in events) {
        switch (e) {
          case MpvPlaylistEntriesAdded():
            kinds.add('added');
          case MpvPlaylistEntriesRemoved():
            kinds.add('removed');
          case MpvPlaylistReordered():
            kinds.add('reordered');
          case MpvPlaylistEntryUpdated():
            kinds.add('updated');
          case MpvPlaylistCurrentChanged():
            kinds.add('current');
          case MpvPlaylistPlayingChanged():
            kinds.add('playing');
        }
      }
      expect(kinds, hasLength(6));
    });
  });

  group('Player.diffPlaylistSnapshotsForTesting', () {
    MpvPlaylistEntry e(
      String filename, {
      int? id,
      String? title,
      double? duration,
    }) => MpvPlaylistEntry.fromNode({
      'filename': filename,
      'id': ?id,
      'title': ?title,
      'duration': ?duration,
    });

    test(
      'empty to populated yields one EntriesAdded with the full snapshot',
      () {
        final current = [e('a.mkv', id: 1), e('b.mkv', id: 2)];
        final events = Player.diffPlaylistSnapshotsForTesting(
          previous: const [],
          current: current,
        );
        expect(events, hasLength(1));
        final added = events.single as MpvPlaylistEntriesAdded;
        expect(added.entries.map((e) => e.filename), ['a.mkv', 'b.mkv']);
        // The snapshot is copied unmodifiable, so it is content-equal but not
        // the same instance.
        expect(added.snapshot, equals(current));
        expect(
          () => added.snapshot.add(e('z.mkv', id: 9)),
          throwsUnsupportedError,
        );
      },
    );

    test('removal yields EntriesRemoved with the vanished entry', () {
      final events = Player.diffPlaylistSnapshotsForTesting(
        previous: [e('a.mkv', id: 1), e('b.mkv', id: 2)],
        current: [e('a.mkv', id: 1)],
      );
      expect(events, hasLength(1));
      final removed = events.single as MpvPlaylistEntriesRemoved;
      expect(removed.entries.single.id, 2);
      expect(removed.snapshot, hasLength(1));
    });

    test('same id set in a new order yields exactly one Reordered', () {
      final events = Player.diffPlaylistSnapshotsForTesting(
        previous: [e('a.mkv', id: 1), e('b.mkv', id: 2), e('c.mkv', id: 3)],
        current: [e('c.mkv', id: 3), e('b.mkv', id: 2), e('a.mkv', id: 1)],
      );
      expect(events, hasLength(1));
      expect(events.single, isA<MpvPlaylistReordered>());
    });

    test(
      'redirect: vanished old id plus a new id batch emits Removed then Added',
      () {
        final events = Player.diffPlaylistSnapshotsForTesting(
          previous: [e('list.m3u', id: 10)],
          current: [e('w1.wav', id: 11), e('w2.wav', id: 12)],
        );
        expect(events, hasLength(2));
        final removed = events[0] as MpvPlaylistEntriesRemoved;
        final added = events[1] as MpvPlaylistEntriesAdded;
        expect(removed.entries.single.filename, 'list.m3u');
        expect(added.entries.map((e) => e.filename), ['w1.wav', 'w2.wav']);
      },
    );

    test('same-id metadata changes emit EntryUpdated per entry', () {
      final events = Player.diffPlaylistSnapshotsForTesting(
        previous: [e('a.mkv', id: 1), e('b.mkv', id: 2)],
        current: [
          e('a.mkv', id: 1, title: 'Alpha'),
          e('b.mkv', id: 2, duration: 3.5),
        ],
      );
      final updates = events.whereType<MpvPlaylistEntryUpdated>().toList();
      expect(updates, hasLength(2));
      expect(updates[0].previous.title, isNull);
      expect(updates[0].entry.title, 'Alpha');
      expect(updates[1].previous.duration, isNull);
      expect(updates[1].entry.duration, const Duration(milliseconds: 3500));
    });

    test('identical snapshots and flag-only flips yield no events', () {
      final list = [e('a.mkv', id: 1, title: 'T')];
      expect(
        Player.diffPlaylistSnapshotsForTesting(previous: list, current: list),
        isEmpty,
      );
      expect(
        Player.diffPlaylistSnapshotsForTesting(
          previous: list,
          current: List.of(list),
        ),
        isEmpty,
      );
      // current/playing flag flips are carried by the typed position events,
      // not by EntryUpdated.
      final flipped = [
        MpvPlaylistEntry.fromNode({
          'filename': 'a.mkv',
          'id': 1,
          'title': 'T',
          'current': true,
          'playing': true,
        }),
      ];
      expect(
        Player.diffPlaylistSnapshotsForTesting(
          previous: list,
          current: flipped,
        ),
        isEmpty,
      );
    });

    test('id-less entries fall back to position pairing and never throw', () {
      // Same position pairs up; the appended id-less entry is new.
      var events = Player.diffPlaylistSnapshotsForTesting(
        previous: [e('a.mkv'), e('b.mkv')],
        current: [e('a.mkv'), e('b.mkv'), e('c.mkv')],
      );
      expect(events, hasLength(1));
      expect(events.single, isA<MpvPlaylistEntriesAdded>());

      // Swapping id-less entries cannot be detected as a reorder: positional
      // keys are identical in both snapshots. The fallback instead honestly
      // reports what each position now holds — never throwing.
      events = Player.diffPlaylistSnapshotsForTesting(
        previous: [e('a.mkv'), e('b.mkv')],
        current: [e('b.mkv'), e('a.mkv')],
      );
      expect(events.whereType<MpvPlaylistReordered>(), isEmpty);
      expect(
        events.whereType<MpvPlaylistEntryUpdated>().map(
          (u) => (u.previous.filename, u.entry.filename),
        ),
        containsAllInOrder([('a.mkv', 'b.mkv'), ('b.mkv', 'a.mkv')]),
      );

      // A real id equal to a list position must not collide with the
      // positional fallback keys.
      events = Player.diffPlaylistSnapshotsForTesting(
        previous: [e('x.mkv'), e('y.mkv', id: 1)],
        current: [e('x.mkv'), e('y.mkv', id: 1), e('z.mkv', id: 2)],
      );
      expect(
        events.whereType<MpvPlaylistEntriesRemoved>(),
        isEmpty,
        reason: 'pos-keyed x must not be considered removed by the id=1 entry',
      );
    });
  });

  group('Player.applyPlaylistMoveForTesting (playlist-move paradox)', () {
    test(
      'forward move paradox: index1 < index2 lands before the target entry',
      () {
        expect(
          Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 0, 2),
          ['B', 'A', 'C', 'D'],
          reason: 'A lands at index 1, not 2 — inserted before the original C',
        );
      },
    );

    test('adjacent forward move is a no-op', () {
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 0, 1), [
        'A',
        'B',
        'C',
        'D',
      ]);
    });

    test('moving to the end requires to == length', () {
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 0, 4), [
        'B',
        'C',
        'D',
        'A',
      ]);
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 0, 3), [
        'B',
        'C',
        'A',
        'D',
      ]);
    });

    test('backward move lands exactly at index2', () {
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 2, 0), [
        'C',
        'A',
        'B',
        'D',
      ]);
    });

    test('adjacent backward move swaps', () {
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 1, 0), [
        'B',
        'A',
        'C',
        'D',
      ]);
    });

    test('moving around the current entry and the playing entry itself', () {
      // current = index 1 (B): move the entry after current before it.
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 2, 1), [
        'A',
        'C',
        'B',
        'D',
      ]);
      // Move the playing entry itself backward past one entry.
      expect(Player.applyPlaylistMoveForTesting(['A', 'B', 'C', 'D'], 1, 3), [
        'A',
        'C',
        'B',
        'D',
      ]);
      // Same-position move is a copy, not the same instance.
      final items = ['A', 'B'];
      final moved = Player.applyPlaylistMoveForTesting(items, 1, 1);
      expect(moved, items);
      expect(moved, isNot(same(items)));
    });

    test('works for any element type and rejects out-of-range from', () {
      expect(Player.applyPlaylistMoveForTesting([1, 2, 3], 0, 2), [2, 1, 3]);
      expect(
        () => Player.applyPlaylistMoveForTesting(['A'], -1, 0),
        throwsRangeError,
      );
      expect(
        () => Player.applyPlaylistMoveForTesting(['A'], 1, 0),
        throwsRangeError,
      );
      expect(
        () => Player.applyPlaylistMoveForTesting(['A'], 1, 99),
        throwsRangeError,
      );
    });
  });
}
