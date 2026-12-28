/// `Mpv` — libmpv client API 的 1:1 低层封装。
///
/// Thread model: all methods are synchronous FFI calls that libmpv documents
/// as thread-safe. Events are delivered on the owning isolate's event loop:
/// mpv's wakeup callback (any native thread) posts to a
/// `NativeCallable.listener`, which drains `mpv_wait_event(0)` until empty.
library;

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:meta/meta.dart';

import '../ffi/bindings.dart';
import '../ffi/library.dart';
import '../generated/option_types.dart';
import 'errors.dart';
import 'events.dart';
import 'handle_lease.dart';
import 'node.dart';
import 'stream_bridge.dart';

/// 一个 mpv 客户端（主句柄或通过 [createClient] 派生的子客户端）。
final class Mpv {
  Mpv._(this.bindings, this.handle, {required bool owner, Mpv? parent})
    : _owner = owner,
      _parent = parent {
    _wakeup = NativeCallable<MpvWakeupFn>.listener(_onWakeup);
    bindings.setWakeupCallback(handle, _wakeup.nativeFunction, nullptr);
  }

  /// 创建一个未初始化的 mpv 实例（对应 `mpv_create`）。
  ///
  /// [options] are applied before `mpv_initialize` (only init-time options
  /// such as `config`, `vo`, `hwdec` need this). Pass `initialize: false` to
  /// set further options with [setOption] before calling [initialize].
  /// Secure defaults: `load-scripts=no`, `ytdl=no`, `config=no`,
  /// `input-default-bindings=no`, `osc=no` — external code execution must be
  /// re-enabled explicitly by the caller.
  factory Mpv.create({
    String? libraryPath,
    Map<String, String> options = const {},
    bool secureDefaults = true,
    bool initialize = true,
  }) {
    final b = MpvLibrary.open(path: libraryPath);
    final h = b.create();
    if (h == nullptr) {
      throw const MpvException(
        -2,
        'mpv_create returned NULL',
        operation: 'create',
      );
    }
    final mpv = Mpv._(b, h, owner: true);
    try {
      if (secureDefaults) {
        for (final e in secureDefaultOptions.entries) {
          if (options.containsKey(e.key)) continue;
          try {
            mpv.setOptionString(e.key, e.value);
          } on MpvException catch (err) {
            // Builds without Lua have no `ytdl`/`osc` options: the feature is
            // absent, so there is nothing to disable.
            if (err.error != MpvError.optionNotFound) rethrow;
            _recordIgnoredOption(mpv, e.key, err);
          }
        }
      }
      for (final e in options.entries) {
        try {
          mpv.setOptionString(e.key, e.value);
        } on MpvException catch (err) {
          // The option pack (see Player) carries enhancement options that
          // newer mpv versions added; an older libmpv — or a build with the
          // feature compiled out — reports optionNotFound. The feature is
          // absent, so there is nothing to set: keep the rest and continue
          // (same contract as secureDefaults above).
          if (err.error == MpvError.optionNotFound) {
            _recordIgnoredOption(mpv, e.key, err);
            continue;
          }
          // optionError 意味着“选项存在、值不合法”——典型场景是 mpv 0.42
          // 改了取值语义，旧版二进制不认新值（MPV_ERROR_OPTION_ERROR）。
          // 按 [_optionValueCompat] 退回语义等价的旧值；旧值也失败则视为
          // 该特性缺失，记录后继续（不得让整个 Player 创建硬失败）。
          final fallback = _optionValueCompat[e.key]?[e.value];
          if (fallback == null) rethrow;
          try {
            mpv.setOptionString(e.key, fallback);
            mpv.compatOptionFallbacks[e.key] = fallback;
          } on MpvException catch (fallbackErr) {
            if (fallbackErr.error != MpvError.optionNotFound &&
                fallbackErr.error != MpvError.optionError) {
              rethrow;
            }
            _recordIgnoredOption(mpv, e.key, fallbackErr);
          }
        }
      }
      if (initialize) mpv.initialize();
    } on Object {
      mpv.dispose();
      rethrow;
    }
    return mpv;
  }

  /// 默认关闭的“执行外部代码/读取用户配置”类选项。
  static const secureDefaultOptions = <String, String>{
    'config': 'no',
    'load-scripts': 'no',
    'ytdl': 'no',
    'input-default-bindings': 'no',
    'input-vo-keyboard': 'no',
    'osc': 'no',
  };

  /// mpv 0.42 选项语义变化的兼容表：`选项名 -> {新值 -> 语义等价旧值}`。
  ///
  /// 0.42 起部分选项的取值语义变化（见 mpv `DOCS/interface-changes.rst`），
  /// 旧版 libmpv 对新值报 `optionError`（选项存在、值不合法）。这里把
  /// 新值映射回旧值，保证同一份代码在 0.41/0.42 二进制上都可用：
  ///
  /// - `hwdec-extra-frames=auto`：0.42 把该选项从“软解缓冲总帧数”改为
  ///   “解码器额外帧数”，并新增 `auto`（按 VO 帧保留推导；不开插帧时
  ///   恒为 6，见 `video/decode/vd_lavc.c` 的 `OPT_CHOICE`）。旧版是纯
  ///   int，语义上 `auto ≈ 6`（Player 文档同此结论）。
  static const _optionValueCompat = <String, Map<String, String>>{
    'hwdec-extra-frames': {'auto': '6'},
  };

  /// 底层绑定表（高级用法：直接调用未封装的符号）。
  final MpvBindings bindings;

  /// 原始 `mpv_handle*`，可传给渲染插件等原生代码。
  final Pointer<MpvHandle> handle;

  final bool _owner;

  /// The client this one was derived from via [createClient]; null for the
  /// owner, and cleared once this client is disposed.
  Mpv? _parent;

  /// Live clients derived from this one via [createClient].
  ///
  /// `mpv_terminate_destroy` waits until the core has no clients left (weak
  /// ones included, `mp_shutdown_clients` in client.c), and only this isolate
  /// can destroy them — so [dispose] must take them down first or it blocks
  /// forever.
  final _children = <Mpv>{};
  late final NativeCallable<MpvWakeupFn> _wakeup;
  final _events = StreamController<MpvEventData>.broadcast(sync: true);
  final _pending = <int, Completer<Object?>>{};
  final _observers = <int, StreamController<Object?>>{};

  /// Invoked when a registered stream source's open/read/seek/close throws.
  ///
  /// `Player` installs this to surface source failures on `Player.errors`
  /// with the original exception identity (OBS-01); direct
  /// [registerStreamProtocol] users may install their own. The mpv-facing
  /// error codes are unchanged — reporting is purely additive.
  void Function(String operation, Object error, StackTrace stackTrace)?
  onSourceError;

  final _streamBridges = <StreamBridge>[];
  var _nextId = 1;

  /// Drain bounds: after this many events or this much wall time, the rest of
  /// the queue is drained from a zero-duration timer, so timers, method
  /// channels and other isolate work get a turn during log floods or bursts.
  static const int _drainEventBudget = 256;
  static const int _drainTimeBudgetUs = 2000;
  Timer? _drainTimer;
  bool _drainScheduled = false;
  var _disposed = false;
  var _nativeEntries = 0;

  /// 全部事件流（广播）。
  Stream<MpvEventData> get events => _events.stream;

  /// 句柄是否已销毁。
  bool get isDisposed => _disposed;

  /// 通过存活检查、进入 native 边界的调用次数（仅测试使用）。
  ///
  /// It increments only after the `_disposed` check passes, so a rejected
  /// post-dispose call can never be mistaken for a native entry.
  @visibleForTesting
  int get nativeEntriesForTesting => _nativeEntries;

  // ---------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------

  /// `mpv_initialize`。
  void initialize() {
    _ensureAlive();
    _check(bindings.initialize(handle), 'initialize');
  }

  /// `mpv_client_name`。
  String get clientName {
    _ensureAlive();
    return readUtf8(bindings.clientName(handle));
  }

  /// `mpv_client_id`。
  int get clientId {
    _ensureAlive();
    return bindings.clientId(handle);
  }

  /// `mpv_get_time_ns`（mpv 内部单调时钟）。
  int get timeNs {
    _ensureAlive();
    return bindings.getTimeNs(handle);
  }

  /// `mpv_create_client` / `mpv_create_weak_client`：派生共享同一核心的子客户端。
  Mpv createClient(String name, {bool weak = false}) {
    _ensureAlive();
    final h = using((a) {
      final n = name.toNativeUtf8(allocator: a);
      return weak
          ? bindings.createWeakClient(handle, n)
          : bindings.createClient(handle, n);
    });
    if (h == nullptr) {
      throw const MpvException(
        -2,
        'client creation failed',
        operation: 'create_client',
      );
    }
    final child = Mpv._(bindings, h, owner: false, parent: this);
    _children.add(child);
    return child;
  }

  /// `mpv_load_config_file`。
  void loadConfigFile(String path) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.loadConfigFile(handle, path.toNativeUtf8(allocator: a)),
        'load_config_file($path)',
      ),
    );
  }

  /// 销毁句柄。主句柄使用 `mpv_terminate_destroy` 终止核心。
  ///
  /// Idempotent. Pending futures complete with an error and observer streams
  /// are closed. Disposing a client also disposes every client created from
  /// it with [createClient], recursively, before its own handle is destroyed.
  ///
  /// The destroy itself runs synchronously on the calling isolate; the
  /// Phase 32 async entry [disposeAsync] bounds the blocking segments
  /// instead (same six-step ordering, split verbatim into
  /// `_disposePrologue`/`_disposeEpilogue`).
  ///
  /// If a create lease is still outstanding (a video-controller create is
  /// in flight on this core), this entry reports it and proceeds (LIFE-07;
  /// 33-DECISIONS §A D3): the synchronous entry cannot wait — no blocking,
  /// no deferred destroy — so the in-flight create lands typed (StateError)
  /// when it resumes and rolls its texture back through the channel.
  /// [disposeAsync] is the guarded path.
  void dispose() {
    if (_disposed) return;
    _disposePrologue();
    // Phase 33 (C-#6, LIFE-07; 33-DECISIONS §A D3): the synchronous entry
    // cannot wait (no blocking, no deferred destroy), so an outstanding
    // create lease is reported and the destroy proceeds — the in-flight
    // create lands typed (StateError) when it resumes and rolls its texture
    // back. The async entry (disposeAsync) is the guarded path.
    if (MpvCreateLease.outstanding(this) > 0) {
      developer.log(
        'mpv_kit: dispose() proceeding with an outstanding create lease — '
        'the synchronous entry cannot wait; discard-and-report',
        level: 900,
      );
    }
    (_owner ? bindings.terminateDestroy : bindings.destroy)(handle);
    _disposeEpilogue();
    // Phase 32 (RULING D2): a [coreDisposed] waiter created before this
    // synchronous teardown resolves here — the destroy call above has
    // returned, so the core handle is gone.
    _completeCoreDisposed();
  }

  /// 异步拆除入口（Phase 32 C-#5；RULING D1=v1+v3、D2 adopt、D3 name）。
  ///
  /// Runs the same six-step teardown ordering as [dispose] — the prologue
  /// and epilogue are the moved-verbatim private methods — but the destroy
  /// step is carried by the libmpv handshake (RULING D1=v1): the core is
  /// asked to `quit` and the owner waits for `MPV_EVENT_SHUTDOWN` on a
  /// temporary watch child client, an event-loop wait that does not hold
  /// this isolate, before the residual `mpv_terminate_destroy` runs on the
  /// calling (platform) thread. On healthy cores the measured blocking
  /// segments stay far below the Phase 32 target (blockTargetUs=90000,
  /// asserted by the C5 tests and observable via
  /// `disposePlatformBlockUsForTesting`); a core wedged inside native code
  /// can still hold the calling thread inside the FFI call itself, which
  /// Dart cannot interrupt.
  ///
  /// Idempotent like [dispose] and never throws: a second call completes
  /// normally instead of raising [StateError] — deliberately different
  /// from [getPropertyAsync], which gates through `_ensureAlive`.
  ///
  /// Completion is NOT core disposal (RULING D2 window): this future
  /// returns once this call's teardown steps have run, at most one
  /// coreDisposed bound (120000 µs) after the handshake; on timeout it
  /// returns anyway while the teardown keeps going, and the abandonment is
  /// reported through [developer.log] — a teardown wedged in native code
  /// is discarded and reported, never killed (sdk#46680: an isolate
  /// blocked in foreign code cannot be interrupted; no `Isolate.kill` and
  /// no native-finalizer fallback, per the Phase 32 ruling). [coreDisposed]
  /// is the explicit wait for the destroy call itself.
  ///
  /// A create lease still held by an in-flight video-controller create is
  /// waited here after the prologue (LIFE-07; 33-DECISIONS §A D3), bounded
  /// by the create-scale bound (`_createLeaseBoundUs`, 10 s — the create
  /// round trip is driver-scale, not teardown-scale): on timeout the wait
  /// is abandoned and reported, and the teardown continues —
  /// discard-and-report, never throws. A create landing during this wait
  /// fails typed at its assembly (the core reports disposed) and rolls its
  /// texture back while the destroy is held off; the joint-acceptance hook
  /// barrier in player.dart ("hooks stay first") has already completed
  /// before this entry runs.
  Future<void> disposeAsync() async {
    if (_disposed) return;
    final coreGone = _coreDisposed ??= Completer<void>();
    final prologueSw = Stopwatch()..start();
    _disposePrologue();
    final prologueUs = prologueSw.elapsedMicroseconds;

    // Phase 33 (C-#6, LIFE-07; 33-DECISIONS §A D3): an in-flight create holds
    // a lease on this core. The prologue above has already quiesced the pump
    // and bridges (synchronously — no await happened before it, so concurrent
    // disposeAsync re-entry stays impossible), and a create landing during
    // this wait now fails typed at its assembly (the core reports disposed)
    // and rolls its texture back through the channel while the destroy is
    // still held off.
    //
    // The wait is bounded by _createLeaseBoundUs (10 s), NOT the Phase 32
    // coreDisposed bound (120000 µs). The D2/D3 bound measures core-teardown
    // latency; a create round trip measures DRIVER init — a cold vulkan
    // mpv_render_context_create takes 1–2 s, so 120 ms abandoned the wait
    // deterministically on real GPUs and let quit/terminate_destroy race the
    // plugin's worker thread while it was still inside
    // mpv_render_context_create (silent fast-fail on that worker thread —
    // the stale-handle integration crash of 33-04, five-for-five
    // reproductions, static root cause). Holding off the destroy until the
    // lease clears also guarantees the typed landing's channel `_release`
    // rollback completes against a LIVE core, closing the
    // rollback-vs-torn-down-core window by construction. Still bounded,
    // still discard-and-report, never throws.
    await MpvCreateLease.waitIdle(this).timeout(
      const Duration(microseconds: _createLeaseBoundUs),
      onTimeout: () {
        developer.log(
          'mpv_kit: disposeAsync saw an outstanding create lease beyond the '
          'create-lease bound (${_createLeaseBoundUs ~/ 1000000} s); '
          'abandoning the wait and continuing the teardown — '
          'discard-and-report',
          level: 900,
        );
      },
    );

    // --- RULING D1 (v1): libmpv handshake -------------------------------
    // The prologue stopped this client's pump (drain continuation
    // cancelled, `_disposed` short-circuits `_onWakeup` — the facts the F1
    // primitive exposes via pumpStoppedForTesting): no native thread can
    // re-enter Dart through the owning client from here, so the handshake
    // runs against a silent pump instead of the live-pump window that
    // produced the F1 use-after-free (pending zero-timer drain
    // continuation x freed handle, 0xC0000005).
    final handshakeSw = Stopwatch()..start();
    var handshakeUs = 0;
    Future<void>? shutdownWait;
    Mpv? watch;
    if (_owner) {
      // The public createClient/commandString are closed by the prologue's
      // `_disposed` gate — that is by design; the handshake uses the
      // internal direct forms.
      final h = using((a) {
        final n = 'c5-dispose-watch'.toNativeUtf8(allocator: a);
        return bindings.createClient(handle, n);
      });
      if (h != nullptr) {
        // The watch child's own pump (its own NativeCallable.listener) is
        // live even though the owner's pump is stopped: SHUTDOWN crosses
        // the silent owner pump via this independent client — the A6
        // contract the 32-01 probe verified (RESEARCH §2.4: after the
        // prologue no callback can re-enter the owning client, so a
        // separate client is the only receiver).
        final w = Mpv._(bindings, h, owner: false, parent: this);
        _children.add(w);
        watch = w;
        shutdownWait = w.events
            .firstWhere((e) => e is ShutdownEvent)
            .then<void>(
              (_) {},
              // A watch-side failure must not throw out of a teardown:
              // the carrier continues either way (discard-and-report).
              onError: (Object _) {},
            );
      } else {
        developer.log(
          'mpv_kit: disposeAsync could not create the watch client; '
          'continuing without the handshake wait',
          level: 900,
        );
      }
      // `quit` is a synchronous command (client.c:440): the dispatch below
      // is one of the measured blocking segments, not a non-blocking
      // signal (core-busy dispatch queues, cf. #9385 mechanism).
      using((a) {
        final rc = bindings.commandString(
          handle,
          'quit'.toNativeUtf8(allocator: a),
        );
        if (rc < 0) {
          developer.log(
            'mpv_kit: disposeAsync quit dispatch failed with $rc; '
            'continuing the carrier',
            level: 900,
          );
        }
      });
      handshakeUs = handshakeSw.elapsedMicroseconds;
      // The SHUTDOWN wait pumps this isolate's event loop — it does not
      // block the platform thread. Bounded by the RULING D2 bound; on
      // timeout the wait is abandoned and reported, and the carrier
      // continues (the residual destroy below still tears the core down).
      await shutdownWait?.timeout(
        const Duration(microseconds: _coreDisposedBoundUs),
        onTimeout: () {
          developer.log(
            'mpv_kit: disposeAsync saw no MPV_EVENT_SHUTDOWN within '
            '${_coreDisposedBoundUs ~/ 1000} ms (wedged core?); abandoning '
            'the wait and continuing the carrier — discard-and-report, '
            'never Isolate.kill (sdk#46680)',
            level: 900,
          );
        },
      );
    }

    // --- Residual step 5 + epilogue (still on the calling thread) -------
    // The numeric gate covers this segment: the v1 composition of the
    // metric is quit (above) + residual (here), target blockTargetUs=90000
    // (RULING T-BLOCK). After the handshake the exit chain has already
    // consumed most of the join (client.h:529-532 official async-destroy
    // path); mp_destroy's data-dependent cleanup remains on this thread
    // (main.c:178-220, #12294/#12566).
    final epilogueSw = Stopwatch()..start();
    // The core needs zero clients to terminate (client.c:561-563): take
    // the watch down before the destroy.
    watch?.dispose();
    (_owner ? bindings.terminateDestroy : bindings.destroy)(handle);
    _disposeEpilogue();
    final epilogueUs = epilogueSw.elapsedMicroseconds;

    // --- D4 minimal observation seam + RULING D2 bounded wait -----------
    // Measurement contract: max(prologue, handshake sync part, closing
    // tail). The SHUTDOWN wait above is not a blocking segment (event-loop
    // pump); a helper (v2) carrier would add a spawn segment and a helper
    // wall — the v1 composition is quit + residual, both inside these
    // segments.
    var blockUs = prologueUs;
    if (handshakeUs > blockUs) blockUs = handshakeUs;
    if (epilogueUs > blockUs) blockUs = epilogueUs;
    _lastDisposeBlockUs = blockUs;
    if (!coreGone.isCompleted) coreGone.complete();
    // RULING D2 (adopt, bound 120000 µs): the explicit bounded wait. In
    // the v1 carrier the destroy ran synchronously above, so this resolves
    // immediately; the bound is structural so the completion semantics —
    // return within the bound even if a teardown wedges, abandonment
    // reported, coreDisposed stays the explicit wait — hold for any
    // carrier of this entry.
    await coreGone.future.timeout(
      const Duration(microseconds: _coreDisposedBoundUs),
      onTimeout: () {
        developer.log(
          'mpv_kit: disposeAsync exceeded the coreDisposed bound '
          '(${_coreDisposedBoundUs ~/ 1000} ms); returning while the '
          'teardown continues — discard-and-report, never killed '
          '(sdk#46680)',
          level: 900,
        );
      },
    );
  }

  /// Explicit bounded wait for the core teardown (RULING D2 adopt: bound
  /// 120000 µs; the entry is named by RULING D3 as [disposeAsync]).
  ///
  /// Completes once the destroy call of the running (or most recent)
  /// teardown has returned — for the owner that is `mpv_terminate_destroy`,
  /// i.e. the core handle is gone (`client.h:523-524`: nothing may call
  /// into the context any more). `disposeAsync()` returning — and therefore
  /// `Player.dispose()` returning — does NOT mean the core has vanished;
  /// this getter is the explicit wait for that window.
  ///
  /// OBS-02 discipline: the returned future is marked handled, because the
  /// caller may never await it. If the core is already destroyed, the
  /// returned future is already complete.
  Future<void> get coreDisposed {
    if (_disposed && _coreDisposed == null) {
      // A synchronous [dispose] already ran and nobody held a waiter: the
      // destroy call has returned, so the wait is already satisfied.
      return Future<void>.value();
    }
    final f = (_coreDisposed ??= Completer<void>()).future;
    f.ignore(); // caller may never await: no unhandled error (OBS-02)
    return f;
  }

  /// Completes when the destroy call of a teardown has returned; created
  /// lazily by [coreDisposed] or [disposeAsync], completed by whichever
  /// teardown runs first (see `_completeCoreDisposed` for the synchronous
  /// path).
  Completer<void>? _coreDisposed;

  /// RULING D2 bound in microseconds (120000 µs = 120 ms; 32-DECISIONS.md
  /// §B, recorded 2026-12-12): bounds the SHUTDOWN wait of the v1
  /// handshake and the structural wait of [disposeAsync].
  static const int _coreDisposedBoundUs = 120000;

  /// Create-scale bound for the [disposeAsync] create-lease wait (10 s).
  ///
  /// A create lease must cover the full method-channel create round trip,
  /// which is driver-scale, not teardown-scale: a cold vulkan
  /// `mpv_render_context_create` takes 1–2 s. Bounding it with the
  /// teardown-scale [_coreDisposedBoundUs] (120 ms) abandoned the wait
  /// deterministically on real GPUs and let the handshake destroy the core
  /// while the plugin's worker thread was still inside
  /// `mpv_render_context_create` — a silent fast-fail on that worker
  /// thread (the stale-handle integration crash, 33-04; five-for-five
  /// reproductions, static root cause).
  static const int _createLeaseBoundUs = 10000000;

  int? _lastDisposeBlockUs;

  void _completeCoreDisposed() {
    final c = _coreDisposed;
    if (c != null && !c.isCompleted) c.complete();
  }

  /// 六步关闭次序的序言（Phase 32 C-#5 拆分，逐字承载 `dispose()` 原第
  /// 1–4 步；次序是 LIFE-03 的保护骨架，不得改写）：`_disposed` 置位 +
  /// 停泵 → 子客户端递归销毁 → 置空 wakeup → 每桥 shutdown。返回后本
  /// client 不可能再被 native 回调进入（wakeup 已置空、桥已 shutdown，
  /// `client.c:380-384` 与 patch 0006:46-49）——这是把第 5 步交给任何
  /// 载体的完整安全前提。
  void _disposePrologue() {
    _disposed = true;
    _drainTimer?.cancel();
    _drainTimer = null;
    _drainScheduled = false;
    // Children first: the core cannot terminate while any client is alive,
    // and each child's dispose shuts down its own stream bridges and calls
    // `mpv_destroy`. `_disposed` is already set, so no child can be added
    // meanwhile; iterate a snapshot because each child unlinks itself.
    for (final c in _children.toList()) {
      c.dispose();
    }
    _parent?._children.remove(this);
    _parent = null;
    // Order matters: null the wakeup callback while the handle is still alive
    // (calling it after `mpv_terminate_destroy` would be a use-after-free),
    // then let mpv threads blocked on Dart stream sources return, then destroy
    // the core, and only then close the `NativeCallable` — once the core is
    // gone no native thread can invoke it any more.
    bindings.setWakeupCallback(handle, nullptr, nullptr);
    // Unblock mpv threads waiting on Dart stream sources, or destroying the
    // core would wait for them forever (this isolate is busy right here).
    for (final b in _streamBridges) {
      b.shutdown();
    }
  }

  /// 六步关闭次序的尾声（Phase 32 C-#5 拆分，逐字承载 `dispose()` 原第
  /// 6–7 步）：关 NativeCallable → 桥 close → pending 以 StateError 完成
  /// → observers/events 收尾。只能在第 5 步（core 销毁）之后运行——core
  /// 没了才可能安全 close 回调（close 后再被调用是 UB，ffi.dart:509-512）。
  void _disposeEpilogue() {
    _wakeup.close();
    for (final b in _streamBridges) {
      b.close();
    }
    _streamBridges.clear();
    for (final c in _pending.values) {
      c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
      c.completeError(StateError('mpv handle disposed'));
    }
    _pending.clear();
    // Closing an observer controller runs its `onCancel`, which removes the
    // entry from `_observers`; iterate a snapshot so that mutation cannot
    // corrupt the iteration.
    for (final c in _observers.values.toList()) {
      _closeIfOpen(c);
    }
    _observers.clear();
    _closeIfOpen(_events);
  }

  // ---------------------------------------------------------------------
  // Options
  // ---------------------------------------------------------------------

  /// `mpv_set_option_string`。
  void setOptionString(String name, String value) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.setOptionString(
          handle,
          name.toNativeUtf8(allocator: a),
          value.toNativeUtf8(allocator: a),
        ),
        'set_option($name)',
      ),
    );
  }

  /// `mpv_set_option`（MPV_FORMAT_NODE）。
  void setOption(String name, Object? value) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.setOption(
          handle,
          name.toNativeUtf8(allocator: a),
          MpvFormat.node,
          writeNode(value, a).cast(),
        ),
        'set_option($name)',
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Commands
  // ---------------------------------------------------------------------

  /// `mpv_command_node`：执行命令并返回结果。
  ///
  /// [args] may be a positional list (`['loadfile', path]`) or a named map
  /// (`{'_name': 'loadfile', 'url': path}`).
  Object? command(Object args) {
    _ensureAlive();
    return using((a) {
      final result = a<MpvNode>();
      _check(
        bindings.commandNode(handle, writeNode(args, a), result),
        'command(${_describe(args)})',
      );
      try {
        return readNode(result);
      } finally {
        bindings.freeNodeContents(result);
      }
    });
  }

  /// `mpv_command_string`：解析 input.conf 语法的命令串。
  void commandString(String command) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.commandString(handle, command.toNativeUtf8(allocator: a)),
        'command_string($command)',
      ),
    );
  }

  /// `mpv_command_node_async`：异步命令，结果经 COMMAND_REPLY 事件返回。
  ///
  /// Returns a [MpvAsyncCommand] whose `abort()` maps to
  /// `mpv_abort_async_command`.
  MpvAsyncCommand commandAsync(Object args) {
    _ensureAlive();
    final id = _allocId();
    final c = Completer<Object?>();
    _pending[id] = c;
    using((a) {
      final rc = bindings.commandNodeAsync(handle, id, writeNode(args, a));
      if (rc < 0) {
        _pending.remove(id);
        c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
        c.completeError(_error(rc, 'command_async(${_describe(args)})'));
      }
    });
    return MpvAsyncCommand._(this, id, c.future);
  }

  // ---------------------------------------------------------------------
  // Properties
  // ---------------------------------------------------------------------

  /// `mpv_set_property`（MPV_FORMAT_NODE，自动类型转换）。
  void setProperty(String name, Object? value) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.setProperty(
          handle,
          name.toNativeUtf8(allocator: a),
          MpvFormat.node,
          writeNode(value, a).cast(),
        ),
        'set_property($name)',
      ),
    );
  }

  /// `mpv_set_property_string`。
  void setPropertyString(String name, String value) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.setPropertyString(
          handle,
          name.toNativeUtf8(allocator: a),
          value.toNativeUtf8(allocator: a),
        ),
        'set_property($name)',
      ),
    );
  }

  /// `mpv_del_property`。
  void deleteProperty(String name) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.delProperty(handle, name.toNativeUtf8(allocator: a)),
        'del_property($name)',
      ),
    );
  }

  /// `mpv_get_property`（MPV_FORMAT_NODE）。
  Object? getProperty(String name) {
    _ensureAlive();
    return using((a) {
      final node = a<MpvNode>();
      _check(
        bindings.getProperty(
          handle,
          name.toNativeUtf8(allocator: a),
          MpvFormat.node,
          node.cast(),
        ),
        'get_property($name)',
      );
      try {
        return readNode(node);
      } finally {
        bindings.freeNodeContents(node);
      }
    });
  }

  /// 读取属性，不可用/不存在时返回 null 而不是抛错。
  Object? tryGetProperty(String name) {
    // Guard at this entry too: the inner `on MpvException` must not be able to
    // convert a post-dispose StateError into a silent null.
    _ensureAlive();
    try {
      return getProperty(name);
    } on MpvException catch (e) {
      if (e.error == MpvError.propertyUnavailable ||
          e.error == MpvError.propertyNotFound) {
        return null;
      }
      rethrow;
    }
  }

  /// `mpv_get_property_string` / `mpv_get_property_osd_string`。
  String? getPropertyString(String name, {bool osd = false}) {
    _ensureAlive();
    return using((a) {
      final n = name.toNativeUtf8(allocator: a);
      final p = osd
          ? bindings.getPropertyOsdString(handle, n)
          : bindings.getPropertyString(handle, n);
      if (p == nullptr) return null;
      try {
        return readUtf8(p);
      } finally {
        bindings.free(p.cast());
      }
    });
  }

  /// `mpv_set_property_async`。
  Future<void> setPropertyAsync(String name, Object? value) {
    _ensureAlive();
    final id = _allocId();
    final c = Completer<Object?>();
    _pending[id] = c;
    using((a) {
      final rc = bindings.setPropertyAsync(
        handle,
        id,
        name.toNativeUtf8(allocator: a),
        MpvFormat.node,
        writeNode(value, a).cast(),
      );
      if (rc < 0) {
        _pending.remove(id);
        c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
        c.completeError(_error(rc, 'set_property_async($name)'));
      }
    });
    return c.future;
  }

  /// `mpv_get_property_async`。
  Future<Object?> getPropertyAsync(String name) {
    _ensureAlive();
    final id = _allocId();
    final c = Completer<Object?>();
    _pending[id] = c;
    using((a) {
      final rc = bindings.getPropertyAsync(
        handle,
        id,
        name.toNativeUtf8(allocator: a),
        MpvFormat.node,
      );
      if (rc < 0) {
        _pending.remove(id);
        c.future.ignore(); // abandoned reply: no unhandled error (OBS-02)
        c.completeError(_error(rc, 'get_property_async($name)'));
      }
    });
    return c.future;
  }

  /// `mpv_observe_property`：返回属性值变化流（立即推送一次当前值）。
  ///
  /// Cancelling the last subscription calls `mpv_unobserve_property`.
  Stream<Object?> observeProperty(String name) {
    _ensureAlive();
    final id = _allocId();
    late final StreamController<Object?> controller;
    controller = StreamController<Object?>(
      sync: true,
      onListen: () {
        // A stream created before dispose but listened to afterwards must not
        // enter native code: the handle has already been destroyed.
        if (_disposed) {
          controller.addError(StateError('Mpv has been disposed'));
          unawaited(controller.close());
          return;
        }
        // Past the check: this subscription is the native entry point.
        _nativeEntries++;
        using((a) {
          final rc = bindings.observeProperty(
            handle,
            id,
            name.toNativeUtf8(allocator: a),
            MpvFormat.node,
          );
          if (rc < 0) {
            controller.addError(_error(rc, 'observe_property($name)'));
            unawaited(controller.close());
          } else {
            _observers[id] = controller;
          }
        });
      },
      onCancel: () {
        if (_observers.remove(id) != null && !_disposed) {
          bindings.unobserveProperty(handle, id);
        }
      },
    );
    return controller.stream;
  }

  /// Reads [option] (see `MpvOptions`) as its Dart type; null when the
  /// value is unavailable (e.g. `no` for an optional number).
  T? getOptionValue<T extends Object>(MpvOption<T> option) {
    _ensureAlive();
    final Object? v = switch (option.type) {
      MpvOptionType.flag => switch (tryGetProperty(option.name)) {
        final bool b => b,
        _ => null,
      },
      MpvOptionType.integer => switch (tryGetProperty(option.name)) {
        final int i => i,
        final double d => d.round(),
        _ => null,
      },
      MpvOptionType.real => switch (tryGetProperty(option.name)) {
        final num n => n.toDouble(),
        _ => null,
      },
      MpvOptionType.choice ||
      MpvOptionType.string => getPropertyString(option.name),
    };
    return v is T ? v : null;
  }

  /// Sets [option] at runtime after checking the declared choices/range.
  /// Init-only options must be passed to [Mpv.create] instead.
  void setOptionValue<T extends Object>(MpvOption<T> option, T value) {
    _ensureAlive();
    option.check(value);
    switch (value) {
      case final String s:
        setPropertyString(option.name, s);
      default:
        setProperty(option.name, value);
    }
  }

  /// Serves `protocol://` URIs from Dart: mpv asks [open] for a
  /// [MpvStreamSource] whenever such a URI is loaded (e.g. `loadfile
  /// dart://movie`). Useful for encrypted files, in-memory media or custom
  /// network transports. One registration per protocol and core.
  ///
  /// Throws [UnsupportedError] if the loaded libmpv lacks the mpv_kit stream
  /// bridge, [MpvException] if the protocol is taken.
  void registerStreamProtocol(String protocol, MpvStreamOpener open) {
    _ensureAlive();
    final bridge = StreamBridge.register(bindings, handle, protocol, open);
    // Captured at register time: Player installs onSourceError in its
    // constructor, before any protocol can be registered on it.
    bridge.onSourceError = (operation, error, stackTrace) =>
        onSourceError?.call(operation, error, stackTrace);
    _streamBridges.add(bridge);
  }

  // ---------------------------------------------------------------------
  // Events, logs, hooks
  // ---------------------------------------------------------------------

  /// `mpv_request_log_messages`（`no`/`fatal`/`error`/`warn`/`info`/`v`/`debug`/`trace`）。
  void requestLogMessages(String minLevel) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.requestLogMessages(
          handle,
          minLevel.toNativeUtf8(allocator: a),
        ),
        'request_log_messages($minLevel)',
      ),
    );
  }

  /// `mpv_request_event`：启用/禁用某类事件。
  void requestEvent(int eventId, {required bool enable}) {
    _ensureAlive();
    _check(
      bindings.requestEvent(handle, eventId, enable ? 1 : 0),
      'request_event($eventId)',
    );
  }

  /// `mpv_hook_add`：注册 hook（如 `on_load`）；在 [events] 上收到
  /// [HookEvent] 后必须调用 [hookContinue]。
  void hookAdd(String name, {int priority = 0}) {
    _ensureAlive();
    using(
      (a) => _check(
        bindings.hookAdd(
          handle,
          _allocId(),
          name.toNativeUtf8(allocator: a),
          priority,
        ),
        'hook_add($name)',
      ),
    );
  }

  /// `mpv_hook_continue`。
  void hookContinue(int id) {
    _ensureAlive();
    _check(bindings.hookContinue(handle, id), 'hook_continue');
  }

  /// `mpv_wakeup`：打断阻塞中的 wait_event。
  void wakeup() {
    _ensureAlive();
    bindings.wakeup(handle);
  }

  /// `mpv_wait_async_requests`：阻塞直到所有异步请求完成（慎用：阻塞当前 isolate）。
  void waitAsyncRequests() {
    _ensureAlive();
    bindings.waitAsyncRequests(handle);
  }

  /// Options ignored at create time because this libmpv build does not know
  /// them (`optionNotFound`), formatted `name (error)` (OBS-04 seam: the
  /// tolerance that keeps newer-mpv options compatible must not hide typos).
  @visibleForTesting
  final List<String> ignoredOptionsForTesting = [];

  /// 创建时因 mpv 版本语义差异回退的选项：`选项名 -> 实际生效的旧值`。
  ///
  /// 见 [_optionValueCompat]。诊断与下游逻辑（如 Player 的 auto-tune）
  /// 用它判断“本构建上 auto 的实际取值”；空 Map 表示未发生任何回退。
  final Map<String, String> compatOptionFallbacks = {};

  /// `mpv_error_string`。纯查找,dispose 后仍然可用（IN-02）。
  String errorString(int code) => readUtf8(bindings.errorString(code));

  static void _recordIgnoredOption(Mpv mpv, String name, MpvException err) {
    mpv.ignoredOptionsForTesting.add('$name (${err.message})');
    developer.log(
      'mpv_kit: option "$name" not found in this libmpv build; ignored',
      level: 900,
    );
  }

  /// `mpv_event_name`。纯查找,dispose 后仍然可用（IN-02）。
  String eventName(int eventId) => readUtf8(bindings.eventName(eventId));

  // ---------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------

  /// Rejects calls against a destroyed handle before any FFI entry.
  ///
  /// Every public method that can reach the native handle starts with this
  /// check, so a late timer or widget callback becomes a catchable
  /// [StateError] instead of a process-level use-after-free. The counter is
  /// incremented only past the check: a rejected call is never a native entry.
  void _ensureAlive() {
    if (_disposed) throw StateError('Mpv has been disposed');
    _nativeEntries++;
  }

  int _allocId() => _nextId++;

  /// 唤醒回调：在本 isolate 上排空事件队列（非阻塞）。
  ///
  /// 单个事件解码失败或 `_dispatch` 自身抛错绝不允许中断排空（OBS-02）——
  /// 队列里排在其后的所有事件都会丢失。同步广播监听器抛错由 Dart stream
  /// 交给 zone，不会从 `add()` 逸出。两类失败分别 containment 后继续。
  void _onWakeup(Pointer<Void> _) {
    if (_disposed || _drainScheduled) return;
    _drain();
  }

  /// Drains the client queue in bounded chunks.
  ///
  /// mpv only clears its `need_wakeup` flag when the queue is empty, so the
  /// drain must always reach [MpvEventId.none]. When the budget is hit the
  /// continuation is scheduled with a zero-duration timer (not a microtask):
  /// that lets timers and platform-channel callbacks run before the rest of
  /// a burst, instead of a log flood holding the isolate indefinitely.
  void _drain() {
    final clock = Stopwatch()..start();
    var processed = 0;
    var more = false;
    while (!_disposed) {
      final p = bindings.waitEvent(handle, 0);
      if (p == nullptr || p.ref.eventId == MpvEventId.none) break;
      _handleRawEvent(p);
      processed++;
      if (processed >= _drainEventBudget ||
          clock.elapsedMicroseconds >= _drainTimeBudgetUs) {
        more = true;
        break;
      }
    }
    if (_disposed || !more) return;
    _drainScheduled = true;
    _drainTimer = Timer(Duration.zero, () {
      _drainTimer = null;
      _drainScheduled = false;
      if (!_disposed) _drain();
    });
  }

  void _handleRawEvent(Pointer<MpvEvent> p) {
    MpvEventData event;
    try {
      event = MpvEventData.decode(p);
    } on Object catch (e, s) {
      // A reply that cannot be decoded must fail its awaiting future, not
      // leave it pending forever: open/seek/screenshot await these.
      final pending = _pending.remove(p.ref.replyUserdata);
      if (pending != null) {
        pending.future.ignore();
        pending.completeError(
          MpvException(
            MpvError.generic.code,
            'mpv reply event could not be decoded: $e',
            operation: 'decode_event',
          ),
          s,
        );
        return;
      }
      // Otherwise the value belongs to an observer (Player._bind forwards
      // it to Player.errors); the controller's lifecycle stays with
      // observeProperty, so it is not closed here.
      // ignore: close_sinks
      final observer = _observers[p.ref.replyUserdata];
      if (observer != null && !observer.isClosed) {
        try {
          observer.addError(e, s);
        } on Object {
          _logDroppedEvent(e);
        }
      } else {
        _logDroppedEvent(e);
      }
      return;
    }
    try {
      _dispatch(event);
    } on Object catch (e) {
      // Contains a throw from _dispatch itself (e.g. a controller closed by
      // teardown between the isClosed check and add). A sync broadcast
      // listener that throws is reported to the zone by the stream, not here.
      _logDroppedEvent(e);
    }
  }

  void _logDroppedEvent(Object e) {
    // 900 = WARNING in dart:developer's log levels.
    developer.log('mpv_kit: dropped malformed event: $e', level: 900);
  }

  void _dispatch(MpvEventData event) {
    switch (event) {
      case PropertyChangeEvent(:final replyUserdata, :final value):
        // The controller may already be closed by teardown while a late event
        // is still draining; adding to it would throw into the event loop.
        _addIfOpen(_observers[replyUserdata], value);
      case GetPropertyReplyEvent(
        :final replyUserdata,
        :final error,
        :final value,
        :final name,
      ):
        _complete(replyUserdata, error, value, 'get_property_async($name)');
      case SetPropertyReplyEvent(:final replyUserdata, :final error):
        _complete(replyUserdata, error, null, 'set_property_async');
      case CommandReplyEvent(:final replyUserdata, :final error, :final result):
        _complete(replyUserdata, error, result, 'command_async');
      default:
        break;
    }
    if (!_events.isClosed) _events.add(event);
  }

  /// Adds [value] to [observer] unless teardown already closed it.
  static void _addIfOpen(StreamController<Object?>? observer, Object? value) {
    if (observer != null && !observer.isClosed) observer.add(value);
  }

  /// Closes [controller] unless it is already closed.
  ///
  /// [dispose] may be re-entered from a synchronous [events] listener, i.e.
  /// while the sync broadcast controller is still firing. Dart rejects
  /// `close()` at that moment with a [StateError] and leaves the controller
  /// open — and because `_disposed` is already true, a second [dispose] cannot
  /// retry. Catch only that error and retry once on the next microtask, after
  /// the dispatch has unwound; this is the single close path allowed to retry.
  static void _closeIfOpen<T>(StreamController<T> controller) {
    if (controller.isClosed) return;
    try {
      unawaited(controller.close());
    } on StateError {
      scheduleMicrotask(() {
        if (!controller.isClosed) unawaited(controller.close());
      });
    }
  }

  void _complete(int id, int err, Object? value, String op) {
    final c = _pending.remove(id);
    if (c == null) return;
    if (err < 0) {
      // Mark the reply future handled: a caller that dropped it must not
      // produce an unhandled async error (OBS-02); listeners added later
      // still receive the error.
      c.future.ignore();
      c.completeError(_error(err, op));
    } else {
      c.complete(value);
    }
  }

  MpvException _error(int code, String op) =>
      MpvException(code, readUtf8(bindings.errorString(code)), operation: op);

  void _check(int rc, String op) {
    if (rc < 0) throw _error(rc, op);
  }

  static String _describe(Object args) => switch (args) {
    final List<Object?> l when l.isNotEmpty => '${l.first}',
    final Map<String, Object?> m => '${m['name']}',
    _ => '?',
  };
}

/// 进行中的异步命令。
final class MpvAsyncCommand {
  MpvAsyncCommand._(this._mpv, this.id, this.result);

  final Mpv _mpv;

  /// reply_userdata。
  final int id;

  /// 命令结果（失败时以 [MpvException] 完成）。
  final Future<Object?> result;

  /// `mpv_abort_async_command`：尽力中止（结果仍会以错误或成功完成）。
  void abort() {
    if (!_mpv.isDisposed) _mpv.bindings.abortAsyncCommand(_mpv.handle, id);
  }
}

/// Phase 32 (C-#5) observation seams on [Mpv], as same-library extension
/// members so that the class-reflection freeze test (`api_freeze_test.dart`)
/// stays untouched — extensions are not class declarations, so the frozen
/// assertions do not see them and the additive registration lives in the
/// freeze file beside `_seams` (`_extensionSeamsPhase32`). Same-library
/// placement is what lets these getters read the private teardown state.
extension MpvDisposeObservationForTesting on Mpv {
  /// Explicit pump-stop primitive (Phase 32, Finding F1 — RULING D1=v1
  /// carries the pump halt as an observable teardown-contract face instead
  /// of an incidental prologue side effect).
  ///
  /// True exactly when this client's event pump is fully stopped:
  /// `_disposed` short-circuits `_onWakeup` (a wakeup posted before the
  /// callback was nulled is dropped), the pending zero-timer drain
  /// continuation is cancelled and the re-arm flag is clear — the same
  /// facts the dispose prologue establishes at the top of
  /// `_disposePrologue` (formerly `mpv.dart:259-262`). Combined with
  /// prologue step 3 (wakeup callback nulled while the handle was still
  /// alive, `client.c:380-384`), this is what makes the `disposeAsync`
  /// handshake safe: after the prologue a pending `Mpv._drain`
  /// continuation can never touch a freed handle — the F1 0xC0000005
  /// window (probe evidence crash-run-wer-retry.log, 2026-12-11).
  @visibleForTesting
  bool get pumpStoppedForTesting =>
      _disposed && _drainTimer == null && !_drainScheduled;

  /// Longest platform-thread blocking stretch of the last teardown, in
  /// microseconds (Phase 32 LIFE-02 seam; the D4 minimal observation set —
  /// the only measurement port this phase adds).
  ///
  /// Measurement contract: the max of the three in-teardown Stopwatches —
  /// the prologue segment, the handshake synchronous part (watch client +
  /// `quit` dispatch) and the closing tail (watch disposal + residual
  /// destroy + epilogue). The SHUTDOWN event wait is not a blocking
  /// segment: it pumps this isolate's event loop. Unlike a helper (v2)
  /// carrier there is no spawn segment and no helper wall here — the v1
  /// composition of the metric is quit + residual, both inside the
  /// segments above. Null until the first async teardown runs.
  @visibleForTesting
  int? get disposePlatformBlockUsForTesting => _lastDisposeBlockUs;
}
