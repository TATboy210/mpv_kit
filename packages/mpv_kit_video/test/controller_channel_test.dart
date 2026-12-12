// MpvVideoController against a fake platform channel (headless libmpv,
// vo=null). Skipped when no libmpv can be loaded (MPV_KIT_LIBMPV_PATH) —
// unless MPV_KIT_REQUIRE_LIBMPV is set (CI): a missing library is then a
// failure, never a silent skip.
//
// Printing is the report channel for the lease evidence rows (the create
// lease lifecycle group below prints LEASE-PROBE lines into the test log;
// same posture as the integration suite's ignore_for_file: avoid_print).
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_video/mpv_kit_video.dart';

const _channel = MethodChannel('mpv_kit_video');

bool _libmpvAvailable() {
  try {
    MpvLibrary.open();
    return true;
  } on MpvLibraryNotFound {
    return false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final available = _libmpvAvailable();
  if (!available && Platform.environment['MPV_KIT_REQUIRE_LIBMPV'] != null) {
    fail(
      'libmpv is required by CI (MPV_KIT_REQUIRE_LIBMPV) but could not '
      'be loaded — set MPV_KIT_LIBMPV_PATH (see README)',
    );
  }
  final skip = available ? null : 'libmpv not available';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  // Assigned in setUp only when libmpv is available; the tests that use it
  // are skipped otherwise.
  late Player player;
  var hasPlayer = false;

  setUp(() {
    if (skip != null) return;
    calls = [];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'create') {
        return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
      }
      return null;
    });
    player = Player(options: const {'vo': 'null', 'ao': 'null'});
    hasPlayer = true;
  });

  tearDown(() async {
    if (hasPlayer) await player.dispose();
    hasPlayer = false;
    messenger.setMockMethodCallHandler(_channel, null);
  });

  /// Delivers a native -> Dart "event" call as the plugin would.
  Future<void> nativeEvent(String kind, [String message = '']) =>
      messenger.handlePlatformMessage(
        _channel.name,
        _channel.codec.encodeMethodCall(
          MethodCall('event', {
            'textureId': 7,
            'kind': kind,
            'message': message,
          }),
        ),
        (_) {},
      );

  test('create passes renderer and symbols, parses the result', () async {
    final c = await MpvVideoController.create(
      player,
      renderer: MpvVideoRenderer.gpu,
    );
    expect(c.textureId, 7);
    expect(c.backend, MpvVideoBackend.vulkan);
    expect(c.reason, 'vulkan (x)');
    // create 加上初始的 getDisplayRefreshRate 探测,按方法名过滤。
    final args = calls.firstWhere((c) => c.method == 'create').arguments as Map;
    expect(args['renderer'], 'gpu');
    expect((args['symbols'] as List).length, 9);
    expect((args['symbols'] as List).every((s) => s is int && s != 0), isTrue);
    // The shader cache directory is configured before creation.
    expect(player.mpv.getProperty('gpu-shader-cache-dir'), isNotEmpty);
  }, skip: skip);

  test(
    'malformed create result throws PlatformException and releases the texture',
    () async {
      final shapes = <Map<String, Object?>>[
        {'backend': 'vulkan', 'reason': 'x'},
        {'textureId': 'x', 'backend': 'vulkan', 'reason': 'x'},
        {'textureId': 7, 'backend': 'garbage', 'reason': 'x'},
        {'textureId': 7, 'backend': 'vulkan', 'reason': 5},
      ];
      for (final shape in shapes) {
        messenger.setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          if (call.method == 'create') return shape;
          return null;
        });
        await expectLater(
          MpvVideoController.create(player),
          throwsA(
            isA<PlatformException>().having(
              (e) => e.code,
              'code',
              'render_init',
            ),
          ),
        );
      }
      // Only the shapes carrying an int textureId can release the native
      // context; the wrong-typed-textureId shapes cannot name it.
      expect(calls.where((m) => m.method == 'dispose'), hasLength(2));
    },
    skip: skip,
  );

  test(
    'malformed create result without textureId cannot release native resources',
    () async {
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') {
          return {'backend': 'vulkan', 'reason': 'x'};
        }
        return null;
      });
      await expectLater(
        MpvVideoController.create(player),
        throwsA(isA<PlatformException>()),
      );
      expect(calls.where((m) => m.method == 'dispose'), isEmpty);
      // Nothing was registered, so player disposal adds no controller teardown.
      await player.dispose();
      expect(calls.where((m) => m.method == 'dispose'), isEmpty);
    },
    skip: skip,
  );

  test(
    'create rolls back when the player dies mid-create, retry succeeds',
    () async {
      // Hold the create response until the player core is gone, so the later
      // create steps (initial refresh-rate sync) hit a disposed mpv.
      final gate = Completer<void>();
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'create':
            await gate.future;
            return {
              'textureId': 7,
              'backend': 'vulkan',
              'reason': 'vulkan (x)',
            };
          case 'getDisplayRefreshRate':
            return 60.0;
          default:
            return null;
        }
      });
      final createFuture = MpvVideoController.create(player);
      await player.dispose();
      gate.complete();
      await expectLater(createFuture, throwsA(isA<StateError>()));
      expect(calls.where((m) => m.method == 'dispose'), hasLength(1));
      // A retry on a live player succeeds and leaves exactly one live hook.
      final player2 = Player(options: const {'vo': 'null', 'ao': 'null'});
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') {
          return {'textureId': 8, 'backend': 'vulkan', 'reason': 'vulkan (y)'};
        }
        return null;
      });
      try {
        final c = await MpvVideoController.create(player2);
        expect(c.textureId, 8);
        final disposedBefore = calls.where((m) => m.method == 'dispose').length;
        await player2.dispose();
        expect(
          calls.where((m) => m.method == 'dispose').length,
          disposedBefore + 1,
        );
      } finally {
        if (!player2.mpv.isDisposed) await player2.dispose();
      }
    },
    skip: skip,
  );

  test('setSize ignores repeats and invalid sizes', () async {
    final c = await MpvVideoController.create(player);
    await c.setSize(640, 360);
    await c.setSize(640, 360);
    await c.setSize(0, 10);
    expect(calls.where((m) => m.method == 'setSize'), hasLength(1));
  }, skip: skip);

  test('dispose closes events even when the native call throws', () async {
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'dispose') {
        throw PlatformException(code: 'render_init', message: 'gone');
      }
      if (call.method == 'create') {
        return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
      }
      return null;
    });
    final c = await MpvVideoController.create(player);
    final done = Completer<void>();
    c.events.listen((_) {}, onDone: done.complete);
    await expectLater(c.dispose(), throwsA(isA<PlatformException>()));
    await done.future.timeout(const Duration(seconds: 5));
    await c.dispose();
  }, skip: skip);

  test('resize during dispose does not surface an uncaught error', () async {
    final gate = Completer<void>();
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'setSize') {
        await gate.future;
        throw PlatformException(code: 'no_texture', message: 'gone');
      }
      if (call.method == 'create') {
        return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
      }
      return null;
    });
    final c = await MpvVideoController.create(player);
    // MpvVideo issues resize through unawaited(...), so a post-dispose
    // failure must be dropped by the controller, not reach the zone.
    unawaited(c.setSize(640, 360));
    await c.dispose();
    gate.complete();
    await pumpEventQueue();
  }, skip: skip);

  test('resize failure on a live controller still throws', () async {
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'setSize') {
        throw PlatformException(code: 'no_texture', message: 'unknown');
      }
      if (call.method == 'create') {
        return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
      }
      return null;
    });
    final c = await MpvVideoController.create(player);
    await expectLater(c.setSize(640, 360), throwsA(isA<PlatformException>()));
    await c.dispose();
  }, skip: skip);

  test('resize and dispose interleave 100 rounds without sticking', () async {
    // Hold every setSize in flight until the round ends, so dispose always
    // races a pending resize like MpvVideo's debounced requests do.
    final gates = <Completer<void>>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'create':
          return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
        case 'setSize':
          final gate = Completer<void>();
          gates.add(gate);
          await gate.future;
          return null;
        default:
          return null;
      }
    });
    for (var round = 0; round < 100; round++) {
      final c = await MpvVideoController.create(player);
      final done = Completer<void>();
      c.events.listen((e) {
        // Every 10th round disposes re-entrantly from inside the listener.
        if (round % 10 == 0) unawaited(c.dispose());
      }, onDone: done.complete);
      unawaited(c.setSize(640, 360));
      if (round % 10 != 0) {
        await c.dispose();
      } else {
        await nativeEvent('resize', '1x1');
        await pumpEventQueue();
      }
      await done.future.timeout(const Duration(seconds: 5));
      // A controller recreated in the same texture id routes events and
      // accepts new sizes — no stuck state left behind.
      final fresh = await MpvVideoController.create(player);
      final freshGot = <MpvVideoEventKind>[];
      final freshSub = fresh.events.listen((e) => freshGot.add(e.kind));
      await nativeEvent('resize', '1x1');
      await pumpEventQueue();
      expect(freshGot, contains(MpvVideoEventKind.resize));
      await freshSub.cancel();
      await fresh.dispose();
      for (final gate in List.of(gates)) {
        if (!gate.isCompleted) gate.complete();
      }
      gates.clear();
      await pumpEventQueue();
    }
    // Restore an ungated mock: the final controller must respond to sizes
    // immediately (the gated handler above is only for the in-flight rounds).
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'create') {
        return {'textureId': 7, 'backend': 'vulkan', 'reason': 'vulkan (x)'};
      }
      return null;
    });
    final last = await MpvVideoController.create(player);
    await last.setSize(2, 2);
    await last.setSize(3, 3);
    expect(
      calls
          .where((m) => m.method == 'setSize')
          .map((m) => (m.arguments as Map)['width']),
      containsAll([2, 3]),
    );
    await last.dispose();
  }, skip: skip);

  test('create/dispose cycles do not accumulate hooks', () async {
    for (var i = 0; i < 100; i++) {
      final c = await MpvVideoController.create(player);
      final done = Completer<void>();
      c.events.listen((_) {}, onDone: done.complete);
      await c.dispose();
      await done.future.timeout(const Duration(seconds: 5));
    }
    final disposeCount = calls.where((m) => m.method == 'dispose').length;
    expect(disposeCount, 100);
    // A create still works while the player is alive.
    final last = await MpvVideoController.create(player);
    final lastDone = Completer<void>();
    last.events.listen((_) {}, onDone: lastDone.complete);
    await last.dispose();
    await lastDone.future.timeout(const Duration(seconds: 5));
    final total = calls.where((m) => m.method == 'dispose').length;
    expect(total, 101);
    // No leaked hooks: player disposal adds no controller teardown calls.
    await player.dispose();
    expect(calls.where((m) => m.method == 'dispose').length, total);
  }, skip: skip);

  test('native events are routed and deviceLost marks it broken', () async {
    final c = await MpvVideoController.create(player);
    final got = <MpvVideoEvent>[];
    final sub = c.events.listen(got.add);
    await nativeEvent('resize', '640x360');
    await nativeEvent('something_new');
    await nativeEvent('device_lost', 'gone');
    await pumpEventQueue();
    expect(got.map((e) => e.kind), [
      MpvVideoEventKind.resize,
      MpvVideoEventKind.unknown,
      MpvVideoEventKind.deviceLost,
    ]);
    expect(got.first.toString(), 'MpvVideoEvent(resize: 640x360)');
    expect(c.isBroken, isTrue);
    await sub.cancel();
  }, skip: skip);

  test(
    'display refresh rate follows the window but not a user value',
    () async {
      final c = await MpvVideoController.create(player);
      c.syncDisplayRefreshRate(144);
      expect(player.mpv.getProperty('display-fps-override'), 144);
      c.syncDisplayRefreshRate(60);
      expect(player.mpv.getProperty('display-fps-override'), 60);
      player.mpv.setProperty('display-fps-override', 75.0);
      c.syncDisplayRefreshRate(120);
      expect(player.mpv.getProperty('display-fps-override'), 75);
    },
    skip: skip,
  );

  test('setIccProfile toggles icc-profile-auto', () async {
    final c = await MpvVideoController.create(player);
    await c.setIccProfile(Uint8List.fromList([1, 2, 3]));
    expect(player.mpv.getProperty('icc-profile-auto'), isTrue);
    await c.setIccProfile(null);
    expect(player.mpv.getProperty('icc-profile-auto'), isFalse);
    expect(calls.where((m) => m.method == 'setIccProfile'), hasLength(2));
  }, skip: skip);

  test('player.dispose disposes the controller exactly once', () async {
    final c = await MpvVideoController.create(player);
    await player.dispose();
    await c.dispose();
    expect(calls.where((m) => m.method == 'dispose'), hasLength(1));
  }, skip: skip);

  testWidgets('MpvVideo renders into its whole box before any video size', (
    tester,
  ) async {
    // Contain uses a fixed render target: the texture is the box, whether or
    // not mpv has reported the video geometry yet.
    final c = await MpvVideoController.create(player);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MpvVideo(controller: c),
      ),
    );
    expect(find.byType(Texture), findsOneWidget);
    expect(
      tester.getSize(find.byType(Texture)),
      tester.getSize(find.byType(MpvVideo)),
    );
  }, skip: skip != null);

  testWidgets('MpvVideo renders the box and mpv letterboxes the video', (
    tester,
  ) async {
    final c = await tester.runAsync(() => MpvVideoController.create(player));
    await tester.runAsync(() async {
      await player.open('av://lavfi:testsrc=size=320x180:rate=10');
      while (player.videoParams.value?.width == null) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 400,
            height: 400,
            child: MpvVideo(controller: c!),
          ),
        ),
      ),
    );
    await tester.pump();
    // Fixed target: the texture is the whole 400x400 box, not the video rect.
    expect(tester.getSize(find.byType(Texture)), const Size(400, 400));
    // The first size is applied without waiting for the debounce.
    await tester.runAsync(pumpEventQueue);
    final sizes = calls.where((m) => m.method == 'setSize').toList();
    // The whole box at dpr 3 (400x400 logical); mpv letterboxes the 320x180
    // video inside it, so a file switch never changes this request.
    expect(sizes.single.arguments, containsPair('width', 1200));
    expect(sizes.single.arguments, containsPair('height', 1200));
  }, skip: skip != null);

  test(
    'create maps every private GPU wire name to MpvVideoBackend.vulkan',
    () async {
      // ADR 0004: d3d11/opengl/vulkan are private wire names of the GPU
      // zero-copy backend; the real API stays visible as reason's first token.
      for (final name in const ['d3d11', 'opengl', 'vulkan']) {
        // Realistic reason: the OpenGL backend is served by vo_gpu (renderer
        // gpu), never gpu-next, so a log grep for `opengl (gpu-next)` only
        // matches a real defect (15-06 gate).
        final renderer = name == 'opengl' ? 'gpu' : 'gpu-next';
        final reason = '$name ($renderer) on test';
        messenger.setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          if (call.method == 'create') {
            return {'textureId': 7, 'backend': name, 'reason': reason};
          }
          return null;
        });
        final c = await MpvVideoController.create(player);
        final got = <MpvVideoEventKind>[];
        final sub = c.events.listen((e) => got.add(e.kind));
        await nativeEvent('resize', '1x1');
        await pumpEventQueue();
        expect(c.backend, MpvVideoBackend.vulkan, reason: name);
        expect(c.reason, reason);
        expect(
          got,
          isNot(contains(MpvVideoEventKind.softwareFallback)),
          reason: name,
        );
        expect(got, contains(MpvVideoEventKind.resize), reason: name);
        await sub.cancel();
        await c.dispose();
      }
    },
    skip: skip,
  );

  group('softwareFallback delivery (VER-01)', () {
    const reason = 'software (sw) on cpu; vulkan/gpu-next unavailable: test';

    setUp(() {
      if (skip != null) return;
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') {
          return {'textureId': 7, 'backend': 'software', 'reason': reason};
        }
        return null;
      });
    });

    test(
      'goes to the first listener, which subscribes after create, once',
      () async {
        // create returns before any listener can exist, so the event used to be
        // added to an async broadcast stream with no subscriber and lost.
        final c = await MpvVideoController.create(player);
        final first = <MpvVideoEvent>[];
        final second = <MpvVideoEvent>[];
        final sub1 = c.events.listen(first.add);
        await pumpEventQueue();
        final sub2 = c.events.listen(second.add);
        await nativeEvent('resize', '1x1');
        await pumpEventQueue();
        final fallbacks = first
            .where((e) => e.kind == MpvVideoEventKind.softwareFallback)
            .map((e) => e.message)
            .toList();
        expect(fallbacks, ['rendering in software: $reason']);
        // Only the first listener gets it; later ones see only new events.
        expect(second.map((e) => e.kind), [MpvVideoEventKind.resize]);
        await sub1.cancel();
        await sub2.cancel();
        await c.dispose();
      },
      skip: skip,
    );

    test('is dropped with the stream when no one ever listened', () async {
      final c = await MpvVideoController.create(player);
      await c.dispose();
      final got = await c.events.toList().timeout(const Duration(seconds: 5));
      expect(got, isEmpty);
    }, skip: skip);
  });

  test('unknown backend wire names still throw render_init and release the '
      'texture', () async {
    // Exact match only: case variants, empty, unknown APIs and garbage are
    // protocol breaks (STAB-04), never a silent downgrade.
    for (final name in const ['D3D11', '', 'metal', 'garbage']) {
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') {
          return {'textureId': 7, 'backend': name, 'reason': 'x'};
        }
        return null;
      });
      await expectLater(
        MpvVideoController.create(player),
        throwsA(
          isA<PlatformException>().having((e) => e.code, 'code', 'render_init'),
        ),
        reason: name,
      );
    }
    expect(calls.where((m) => m.method == 'dispose'), hasLength(4));
  }, skip: skip);

  test(
    'concurrent creates validate their own responses independently',
    () async {
      final player2 = Player(options: const {'vo': 'null', 'ao': 'null'});
      try {
        final first = player.mpv.handle.address;
        // Hold both create calls until both are in flight, so the two
        // validations really overlap.
        final bothArrived = Completer<void>();
        var creates = 0;
        messenger.setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          if (call.method != 'create') return null;
          if (++creates == 2) bothArrived.complete();
          await bothArrived.future;
          final handle = (call.arguments as Map)['handle'];
          return handle == first
              ? {
                  'textureId': 7,
                  'backend': 'd3d11',
                  'reason': 'd3d11 (gpu) on test',
                }
              : {'textureId': 8, 'backend': 'garbage', 'reason': 'x'};
        });
        final goodFuture = MpvVideoController.create(player);
        final badFuture = MpvVideoController.create(player2);
        final c = await goodFuture.timeout(const Duration(seconds: 5));
        await expectLater(
          badFuture,
          throwsA(
            isA<PlatformException>().having(
              (e) => e.code,
              'code',
              'render_init',
            ),
          ),
        );
        expect(c.textureId, 7);
        expect(c.backend, MpvVideoBackend.vulkan);
        expect(c.reason, 'd3d11 (gpu) on test');
        // Only the malformed response's texture was released.
        final disposed = calls.where((m) => m.method == 'dispose').toList();
        expect(disposed, hasLength(1));
        expect((disposed.single.arguments as Map)['textureId'], 8);
        // The healthy controller still receives its events.
        final got = <MpvVideoEventKind>[];
        final sub = c.events.listen((e) => got.add(e.kind));
        await nativeEvent('resize', '640x360');
        await pumpEventQueue();
        expect(got, [MpvVideoEventKind.resize]);
        await sub.cancel();
      } finally {
        await player2.dispose();
      }
    },
    skip: skip,
  );

  test('renderer names round-trip', () {
    for (final r in MpvVideoRenderer.values) {
      expect(MpvVideoRenderer.tryParse(r.wireName), r);
    }
    expect(MpvVideoRenderer.tryParse('vulkan'), isNull);
  });
  group('hwdec c-lite (dev.9)', () {
    Future<MpvVideoController> createWith(String reason) {
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') {
          return {'textureId': 9, 'backend': 'vulkan', 'reason': reason};
        }
        return null;
      });
      return MpvVideoController.create(player);
    }

    test('a d3d11 backend prunes the dead vulkan probe while idle', () async {
      final c = await createWith('d3d11 (gpu-next) on test');
      addTearDown(c.dispose);
      expect(
        player.mpv.getPropertyString('hwdec'),
        defaultHwdecForBackend(Platform.operatingSystem, 'd3d11'),
      );
    });

    test('a vulkan backend keeps the platform list', () async {
      final c = await createWith('vulkan (gpu-next) on test');
      addTearDown(c.dispose);
      expect(
        player.mpv.getPropertyString('hwdec'),
        defaultHwdecFor(Platform.operatingSystem),
      );
    });

    test('a user hwdec override is never rewritten', () async {
      player.mpv.setPropertyString('hwdec', 'no');
      final c = await createWith('d3d11 (gpu-next) on test');
      addTearDown(c.dispose);
      expect(player.mpv.getPropertyString('hwdec'), 'no');
    });

    test('a loaded file is not reinited', () async {
      await player.open('av://lavfi:testsrc2=size=160x90:rate=5:duration=4');
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (player.idle.value && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(player.idle.value, isFalse, reason: 'the source never loaded');
      final c = await createWith('d3d11 (gpu-next) on test');
      addTearDown(c.dispose);
      expect(
        player.mpv.getPropertyString('hwdec'),
        defaultHwdecFor(Platform.operatingSystem),
      );
    });
  });

  // Phase 33 (C-#6, LIFE-07): the five create exits each hold and clear a
  // create lease (33-DECISIONS §A D1/D2), Nyquist style — one deterministic
  // zero-outstanding boolean per exit — plus the three dispose
  // interleavings: the two D3 checkpoints on both teardown entries, and the
  // phase-33 review MD-02 drain-window landing (the typed-landing guard
  // refuses it before anything is registered). The controlled reply (the
  // gate Completer in the mock messenger) is the only convergence device
  // here: no timed waits, no timers, no polling of our own.
  group('create lease lifecycle (controlled reply)', () {
    // Prints one exit evidence row (house format; key order is the contract,
    // and the compact token in this source is what the CI gates grep):
    // LEASE-PROBE {"schema":"lease-exit-1","exit":"success","outstanding":0}
    void exitProbe(String exit) {
      final row = jsonEncode(<String, Object?>{
        'schema': 'lease-exit-1',
        'exit': exit,
        'outstanding': MpvCreateLease.outstanding(player.mpv),
        'os': Platform.operatingSystem,
      });
      print('LEASE-PROBE $row');
    }

    test('exit 1: a successful create leaves the lease cleared', () async {
      final c = await MpvVideoController.create(player);
      expect(c.textureId, 7);
      expect(MpvCreateLease.outstanding(player.mpv), 0);
      // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"success","outstanding":0}
      exitProbe('success');
      addTearDown(c.dispose);
      addTearDown(player.dispose);
    }, skip: skip);

    test('exit 2: sync dispose during an in-flight create reports, and the '
        'create lands typed with a single rollback dispose', () async {
      final gate = Completer<void>();
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'create':
            await gate.future;
            return {
              'textureId': 7,
              'backend': 'vulkan',
              'reason': 'vulkan (x)',
            };
          case 'getDisplayRefreshRate':
            return 60.0;
          default:
            return null;
        }
      });
      final createFuture = MpvVideoController.create(player);
      // Same synchronous segment, reply still held by the gate: the
      // synchronous teardown entry reports the outstanding lease and
      // proceeds with the destroy (33-DECISIONS §A D3, report-and-proceed).
      player.mpv.dispose();
      gate.complete();
      // D2: the resumed create lands typed at its assembly (_ensureAlive),
      // never a crash.
      await expectLater(createFuture, throwsA(isA<StateError>()));
      // The rollback freed the texture through the channel exactly once,
      // while the destroy had already run (the release is bookkeeping and
      // the channel action stays orthogonal — §A D1).
      expect(calls.where((m) => m.method == 'dispose'), hasLength(1));
      expect(MpvCreateLease.outstanding(player.mpv), 0);
      // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"assembly","outstanding":0}
      exitProbe('assembly');
    }, skip: skip);

    test(
      'exit 3: every malformed response shape leaves the lease cleared',
      () async {
        final shapes = <Map<String, Object?>>[
          {'backend': 'vulkan', 'reason': 'x'},
          {'textureId': 'x', 'backend': 'vulkan', 'reason': 'x'},
          {'textureId': 7, 'backend': 'garbage', 'reason': 'x'},
          {'textureId': 7, 'backend': 'vulkan', 'reason': 5},
        ];
        for (final shape in shapes) {
          messenger.setMockMethodCallHandler(_channel, (call) async {
            calls.add(call);
            if (call.method == 'create') return shape;
            return null;
          });
          await expectLater(
            MpvVideoController.create(player),
            throwsA(
              isA<PlatformException>().having(
                (e) => e.code,
                'code',
                'render_init',
              ),
            ),
          );
        }
        expect(MpvCreateLease.outstanding(player.mpv), 0);
        // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"protocol","outstanding":0}
        exitProbe('protocol');
      },
      skip: skip,
    );

    test('exit 4: a native error response passes through the codec and '
        'clears the lease', () async {
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        if (call.method == 'create') {
          // A3's first verification: the native bad_args arrival form, with
          // the D4 verbatim message shape, crosses the codec untouched.
          throw PlatformException(code: 'bad_args', message: 'symbols/handle');
        }
        return null;
      });
      await expectLater(
        MpvVideoController.create(player),
        throwsA(
          isA<PlatformException>().having((e) => e.code, 'code', 'bad_args'),
        ),
      );
      expect(MpvCreateLease.outstanding(player.mpv), 0);
      // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"native-error","outstanding":0}
      exitProbe('native-error');
    }, skip: skip);

    test('exit 5: a channel-level failure clears the lease', () async {
      // No handler registered: the MissingPluginException family — the
      // plugin-absent / engine-tearing-down arrival form. setUp reinstalls
      // the default mock for the next test, so nothing new to restore here.
      messenger.setMockMethodCallHandler(_channel, null);
      await expectLater(
        MpvVideoController.create(player),
        throwsA(isA<MissingPluginException>()),
      );
      expect(MpvCreateLease.outstanding(player.mpv), 0);
      // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"channel","outstanding":0}
      exitProbe('channel');
    }, skip: skip);

    test('dispose before the reply lands: the lease wait is satisfied by '
        'the release', () async {
      final gate = Completer<void>();
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'create':
            await gate.future;
            return {
              'textureId': 7,
              'backend': 'vulkan',
              'reason': 'vulkan (x)',
            };
          case 'getDisplayRefreshRate':
            return 60.0;
          default:
            return null;
        }
      });
      final createFuture = MpvVideoController.create(player);
      // The hook barrier is empty, so the async teardown entry enters its
      // bounded lease wait right after the prologue. Drain the event queue
      // so the teardown deterministically parks at the lease wait first
      // (the player stages are microtask hops away; without the drain the
      // release below could resume the create before the prologue ran).
      final disposed = player.dispose();
      await pumpEventQueue();
      // Release the reply while the destroy is still held off: the create
      // resumes, lands typed (StateError) at the assembly, rolls the texture
      // back through the channel, and its finally clears the lease — which
      // is exactly what satisfies the teardown's lease wait (D3
      // wait-then-proceed), far inside the bound, so no discard fires.
      // The expectation attaches BEFORE the release: the create errors
      // during the disposed wait's event turns, and an unlistened error
      // future would surface as an unhandled zone error instead.
      final createFailure = expectLater(
        createFuture,
        throwsA(isA<StateError>()),
      );
      gate.complete();
      await disposed.timeout(const Duration(seconds: 30));
      await createFailure;
      expect(MpvCreateLease.outstanding(player.mpv), 0);
      // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"wait-satisfied","outstanding":0}
      exitProbe('wait-satisfied');
    }, skip: skip);

    test(
      'dispose past the bound: the lease wait is discarded and reported',
      () async {
        final gate = Completer<void>();
        messenger.setMockMethodCallHandler(_channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'create':
              await gate.future;
              return {
                'textureId': 7,
                'backend': 'vulkan',
                'reason': 'vulkan (x)',
              };
            case 'getDisplayRefreshRate':
              return 60.0;
            default:
              return null;
          }
        });
        final createFuture = MpvVideoController.create(player);
        // The reply is never released while the teardown runs: disposeAsync's
        // lease wait hits the create-scale bound (_createLeaseBoundUs, 10 s —
        // the create round trip is driver-scale, not teardown-scale), abandons
        // with a report (discard-and-report, 33-DECISIONS §A D3) and the
        // teardown proceeds. This await is on the tested bound itself — the
        // one timed wait the plan allows, never a sleep or poll of our own.
        final disposed = player.dispose();
        await disposed.timeout(const Duration(seconds: 30));
        gate.complete();
        await expectLater(createFuture, throwsA(isA<StateError>()));
        // A fresh create on the torn-down player fails typed at the first
        // property touch (_applyShaderCacheDir), before the lease and the
        // channel are ever reached.
        await expectLater(
          MpvVideoController.create(player),
          throwsA(isA<StateError>()),
        );
        expect(MpvCreateLease.outstanding(player.mpv), 0);
        // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"discard-and-report","outstanding":0}
        exitProbe('discard-and-report');
      },
      skip: skip,
    );

    test('a create landing inside the dispose-hook drain window fails typed and '
        'rolls back (review MD-02)', () async {
      final replyGate = Completer<void>();
      final hookGate = Completer<void>();
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'create':
            await replyGate.future;
            return {
              'textureId': 7,
              'backend': 'vulkan',
              'reason': 'vulkan (x)',
            };
          case 'getDisplayRefreshRate':
            // The MD-02 trigger shape: no determinable rate — the initial
            // refresh-rate sync then early-returns without ever touching
            // the core (flutter #158721), and the vulkan backend skips the
            // d3d11-only hwdec prune, so no assembly step reaches
            // _ensureAlive on its own.
            return 0.0;
          default:
            return null;
        }
      });
      final createFuture = MpvVideoController.create(player);
      // A blocking hook parks the teardown inside the drain window: the
      // hook table is already drained (copy+clear in Player._dispose)
      // while the mpv core still reports alive (isDisposed only turns
      // true in disposeAsync's prologue). A create landing here is the
      // hook-loss window the D3 rationale named — its dispose hook would
      // be appended into the drained table and can never run.
      player.addDisposeHook(() async {
        await hookGate.future;
      });
      addTearDown(() {
        if (!hookGate.isCompleted) hookGate.complete();
      });
      // Attach before the reply is released: the landing errors during the
      // parked teardown's event turns, and an unlistened error future
      // would surface as an unhandled zone error (the 33-02 lesson).
      final createFailure = expectLater(
        createFuture,
        throwsA(isA<StateError>()),
      );
      final disposed = player.dispose();
      await pumpEventQueue();
      replyGate.complete();
      await pumpEventQueue();
      // The typed landing happened while the teardown is still parked in
      // the drain window — the mpv core is still alive here, so the
      // isDisposed gate alone could not have caught it: only the drain
      // marker (handle_lease.dart, review MD-02) can. (A zombie assembly —
      // the pre-fix hole — would have completed this future with a live
      // controller instead, its hook lost in the drained table.)
      expect(player.mpv.isDisposed, isFalse);
      await createFailure;
      // The rollback freed the texture through the channel exactly once,
      // while the teardown was still parked in the window; the throw
      // precedes the live entry and the dispose hook, so nothing was ever
      // registered.
      expect(calls.where((m) => m.method == 'dispose'), hasLength(1));
      hookGate.complete();
      await disposed.timeout(const Duration(seconds: 30));
      expect(MpvCreateLease.outstanding(player.mpv), 0);
      // Evidence: LEASE-PROBE {"schema":"lease-exit-1","exit":"drain-window","outstanding":0}
      exitProbe('drain-window');
    }, skip: skip);
  });
}
