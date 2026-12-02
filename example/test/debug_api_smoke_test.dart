// Smoke tests for the APIs the debug panel drives, against a real libmpv core
// with no video output and no audio device. Requires MPV_KIT_LIBMPV_PATH
// pointing at a libmpv build; without it the whole group is skipped, so the
// default `flutter test` run stays hermetic.
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_example/debug_command_option_browser.dart' as browser;
import 'package:mpv_kit_example/debug_stream_source.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

/// Path to the libmpv build under test, or null to skip the group.
final _libmpv = Platform.environment['MPV_KIT_LIBMPV_PATH'];

/// Core options: no window, no audio device, and keep the file open so the
/// duration stays readable after playback.
const _quietOptions = {
  'vo': 'null',
  'ao': 'null',
  'idle': 'yes',
  'keep-open': 'yes',
  'terminal': 'no',
};

/// Polls [read] until it returns a non-null value or [timeout] elapses.
Future<T> _poll<T extends Object>(
  T? Function() read, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    final value = read();
    if (value != null) return value;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('condition not met within $timeout');
}

/// Duration of the loaded file in seconds, or null while unknown.
double? _durationSeconds(Mpv mpv) {
  final v = mpv.tryGetProperty('duration');
  return v is num && v > 0 ? v.toDouble() : null;
}

void main() {
  final skip = _libmpv == null
      ? 'set MPV_KIT_LIBMPV_PATH to a libmpv build to run the smoke tests'
      : null;

  group('debug API smoke (real libmpv)', () {
    late Mpv mpv;
    late Directory tmp;

    setUp(() {
      mpv = Mpv.create(libraryPath: _libmpv, options: _quietOptions);
      tmp = Directory.systemTemp.createTempSync('dbg_smoke');
    });

    tearDown(() {
      mpv.dispose();
      tmp.deleteSync(recursive: true);
    });

    /// Writes the built-in tone to a temp file for the file-protocol tests.
    String writeToneFile() {
      final path = '${tmp.path}${Platform.pathSeparator}tone.wav';
      File(path).writeAsBytesSync(buildToneWav());
      return path;
    }

    test('reports API version 2 and a named client', () {
      expect(MpvLibrary.apiVersion(mpv.bindings).$1, 2);
      expect(mpv.clientName, isNotEmpty);
      expect(mpv.clientId, greaterThan(0));
    });

    test('round-trips a property through typed and string setters', () {
      mpv.setProperty('volume', 42);
      expect((mpv.getProperty('volume') as num).round(), 42);

      mpv.setPropertyString('volume', '17');
      expect((mpv.getProperty('volume') as num).round(), 17);
    });

    test('raises MpvException with propertyNotFound for unknown names', () {
      expect(
        () => mpv.getProperty('no-such-property-xyz'),
        throwsA(
          isA<MpvException>().having(
            (e) => e.error,
            'error',
            MpvError.propertyNotFound,
          ),
        ),
      );
    });

    test(
      'tryGetProperty returns null for unknown names instead of throwing',
      () {
        expect(mpv.tryGetProperty('no-such-property-xyz'), isNull);
      },
    );

    test('typed option read returns the Dart type of the option', () {
      expect(mpv.getOptionValue(MpvOptions.mute), isFalse);
      final speed = mpv.getOptionValue(MpvOptions.speed);
      expect(speed, isA<double>());
    });

    test('setOptionValue rejects out-of-range values before mpv sees them', () {
      const ranged = MpvOption<double>(
        'volume',
        MpvOptionType.real,
        min: 0,
        max: 130,
      );
      expect(() => mpv.setOptionValue(ranged, 200.0), throwsArgumentError);
      mpv.setOptionValue(ranged, 50.0);
      expect((mpv.getProperty('volume') as num).round(), 50);
    });

    test('setOptionValue rejects choices outside the declared list', () {
      const choice = MpvOption<String>(
        'video-sync',
        MpvOptionType.choice,
        choices: ['audio', 'display-resample', 'desync'],
      );
      expect(() => mpv.setOptionValue(choice, 'bogus'), throwsArgumentError);
    });

    test('catalog command runs through commandAsync and completes', () async {
      final command = mpv.commandAsync(['show-text', 'smoke', '10']);
      await expectLater(command.result, completes);
    });

    test('observeProperty emits the current value and later changes', () async {
      mpv.setProperty('pause', true);
      final values = <Object?>[];
      final sub = mpv.observeProperty('pause').listen(values.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 100));
      mpv.setProperty('pause', false);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(values.first, isTrue);
      expect(values.last, isFalse);
    });

    test('eventName maps ids to mpv event names', () {
      expect(mpv.eventName(6), 'start-file');
      expect(mpv.eventName(7), 'end-file');
    });

    test('errorString describes a known error code', () {
      expect(mpv.errorString(MpvError.propertyNotFound.code), isNotEmpty);
    });

    test('Node codec round-trips scalars, lists and maps', () {
      const sample = <String, Object?>{
        'name': 'mpv_kit',
        'count': 3,
        'flags': [true, false],
        'nested': {'k': 'v'},
      };
      final back = using<Object?>(
        (arena) => readNode(writeNode(sample, arena)),
      );
      expect(back, sample);
    });

    test('a sub-client has its own id and is disposed with its parent', () {
      final child = mpv.createClient('smoke-child');
      expect(child.clientId, isNot(mpv.clientId));
      expect(child.isDisposed, isFalse);

      mpv.dispose();
      expect(child.isDisposed, isTrue);
      // setUp creates a fresh core for the next test; keep tearDown quiet.
      mpv = Mpv.create(libraryPath: _libmpv, options: _quietOptions);
    });

    test('a sub-client can read and write properties of the core', () {
      final child = mpv.createClient('smoke-prop');
      addTearDown(child.dispose);

      child.setProperty('volume', 23);
      expect((mpv.getProperty('volume') as num).round(), 23);
    });

    test('loadConfigFile applies options from a config file', () {
      final conf = File('${tmp.path}${Platform.pathSeparator}smoke.conf')
        ..writeAsStringSync('volume=33\n');
      mpv.loadConfigFile(conf.path);
      expect((mpv.getProperty('volume') as num).round(), 33);
    });

    test('built-in tone plays through the dbgtone memory protocol', () async {
      mpv.registerStreamProtocol(toneProtocol, openDebugTone);
      mpv.command(['loadfile', '$toneProtocol://tone']);

      final seconds = await _poll(() => _durationSeconds(mpv));
      expect(seconds, closeTo(toneSeconds.toDouble(), 0.5));
    });

    test('a second registration of the same protocol is rejected', () {
      mpv.registerStreamProtocol(toneProtocol, openDebugTone);
      expect(
        () => mpv.registerStreamProtocol(toneProtocol, openDebugTone),
        throwsA(isA<MpvException>()),
      );
    });

    test('a local file plays through the dbgfile seekable protocol', () async {
      final path = writeToneFile();
      mpv.registerStreamProtocol(fileProtocol, openDebugFile);
      mpv.command(['loadfile', '$fileProtocol://$path']);

      final seconds = await _poll(() => _durationSeconds(mpv));
      expect(seconds, closeTo(toneSeconds.toDouble(), 0.5));
    });

    test(
      'a missing file on dbgfile fails the load instead of hanging',
      () async {
        mpv.registerStreamProtocol(fileProtocol, openDebugFile);
        final errors = <MpvPlaybackError>[];
        final sub = Player.wrap(mpv).errors.listen(errors.add);
        addTearDown(sub.cancel);

        mpv.command(['loadfile', '$fileProtocol://Z:/no/such/file.wav']);
        await _poll(() => errors.isEmpty ? null : true);
        expect(errors, isNotEmpty);
      },
    );

    test(
      'a hook on the sub-client fires and is released by hookContinue',
      () async {
        final path = writeToneFile();
        final child = mpv.createClient('smoke-hooks');
        addTearDown(child.dispose);

        final hooks = <HookEvent>[];
        final sub = child.events.listen((e) {
          if (e is HookEvent) {
            hooks.add(e);
            child.hookContinue(e.id);
          }
        });
        addTearDown(sub.cancel);
        child.hookAdd('on_load');

        mpv.command(['loadfile', path]);

        await _poll(() => hooks.isEmpty ? null : true);
        expect(hooks.single.name, 'on_load');
        // The load only completes once the hook was continued.
        final seconds = await _poll(() => _durationSeconds(mpv));
        expect(seconds, closeTo(toneSeconds.toDouble(), 0.5));
      },
    );

    test('the browser skips commands that would end the core', () {
      // Guards the Commands page: these must never be offered as runnable.
      expect(browser.refusedCommands, containsAll(['quit', 'run']));
    });
  }, skip: skip);
}
