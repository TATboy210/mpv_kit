// Phase 31 / FLKE research probe, part 3 (2026-12-04): does an idle core
// spin? Correlates process CPU time with the lone-sync-read latency seen in
// probe2 D (avg 125 us), which static reading of misc/dispatch.c does not
// predict (mp_dispatch_lock() never signals a sleeping target thread).
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

Future<double> _cpuSeconds() async {
  final r = await Process.run('powershell', [
    '-NoProfile',
    '-Command',
    '(Get-Process -Id $pid).TotalProcessorTime.TotalSeconds',
  ]);
  return double.parse((r.stdout as String).trim());
}

void main() {
  test('CPU idle-core spin check (Player) + lone sync read latency', () async {
    final p = Player(options: const {'vo': 'null', 'ao': 'null'});
    await p.mpv.events
        .firstWhere((e) => e is IdleEvent)
        .timeout(const Duration(seconds: 10));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final cpu0 = await _cpuSeconds();
    final w0 = Stopwatch()..start();
    await Future<void>.delayed(const Duration(seconds: 3));
    final wall = w0.elapsedMicroseconds / 1e6;
    final cpu1 = await _cpuSeconds();
    // ignore: avoid_print
    print('CPU Player-idle wall_s=${wall.toStringAsFixed(2)} '
        'cpu_s=${(cpu1 - cpu0).toStringAsFixed(2)}');
    var sum = 0, max = 0;
    const k = 30;
    for (var i = 0; i < k; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final sw = Stopwatch()..start();
      p.mpv.getProperty('idle-active');
      final us = sw.elapsedMicroseconds;
      sum += us;
      if (us > max) max = us;
    }
    // ignore: avoid_print
    print('CPU Player loneSyncRead avg_us=${sum ~/ k} max_us=$max');
    await p.dispose();

    final m = Mpv.create(options: const {'vo': 'null', 'ao': 'null'});
    await m.events
        .firstWhere((e) => e is IdleEvent)
        .timeout(const Duration(seconds: 10));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final cpu2 = await _cpuSeconds();
    final w1 = Stopwatch()..start();
    await Future<void>.delayed(const Duration(seconds: 3));
    final wall1 = w1.elapsedMicroseconds / 1e6;
    final cpu3 = await _cpuSeconds();
    // ignore: avoid_print
    print('CPU rawMpv-idle wall_s=${wall1.toStringAsFixed(2)} '
        'cpu_s=${(cpu3 - cpu2).toStringAsFixed(2)}');
    var sum2 = 0, max2 = 0;
    for (var i = 0; i < k; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final sw = Stopwatch()..start();
      m.getProperty('idle-active');
      final us = sw.elapsedMicroseconds;
      sum2 += us;
      if (us > max2) max2 = us;
    }
    // ignore: avoid_print
    print('CPU rawMpv loneSyncRead avg_us=${sum2 ~/ k} max_us=$max2');
    m.dispose();
  }, timeout: const Timeout(Duration(seconds: 90)));
}
