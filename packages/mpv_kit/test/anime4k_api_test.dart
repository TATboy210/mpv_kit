// Headless read-back tests for Player.setAnime4kChain / clearAnime4kChain.
//
// Requires libmpv: set MPV_KIT_LIBMPV_PATH or have it on the loader path.
@TestOn('vm')
library;

import 'dart:io';

import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

bool get _libmpvMissing {
  try {
    MpvLibrary.open();
    return false;
  } on Object {
    return true;
  }
}

String _toForwardSlash(String path) => path.replaceAll('\\', '/');

void main() {
  late Player player;
  late Directory tmp;
  late String shaderA;
  late String shaderB;
  late String shaderC;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('mpv_kit_anime4k_test');
    final fA = File('${tmp.path}/shader_a.glsl')..writeAsStringSync('// a\n');
    final fB = File('${tmp.path}/shader_b.glsl')..writeAsStringSync('// b\n');
    final fC = File('${tmp.path}/shader_c.glsl')..writeAsStringSync('// c\n');
    shaderA = _toForwardSlash(fA.path);
    shaderB = _toForwardSlash(fB.path);
    shaderC = _toForwardSlash(fC.path);
  });

  tearDownAll(() => tmp.deleteSync(recursive: true));

  setUp(() => player = Player(options: const {'vo': 'null', 'ao': 'null'}));
  tearDown(() => player.dispose());

  group('Player Anime4K node-array API', () {
    test('probe: vo=null accepts node-array glsl-shaders write and read-back', () {
      final chain = <String>[shaderA, shaderB];
      player.setAnime4kChain(chain);
      expect(player.mpv.getProperty('glsl-shaders'), equals(chain));
    });

    test('setAnime4kChain atomically replaces previous chain without residue', () {
      final first = <String>[shaderA, shaderB];
      final second = <String>[shaderC];

      player.setAnime4kChain(first);
      expect(player.mpv.getProperty('glsl-shaders'), equals(first));

      player.setAnime4kChain(second);
      expect(player.mpv.getProperty('glsl-shaders'), equals(second));
    });

    test('clearAnime4kChain empties glsl-shaders read-back', () {
      player.setAnime4kChain(<String>[shaderA, shaderB]);
      expect(player.mpv.getProperty('glsl-shaders'), hasLength(2));

      player.clearAnime4kChain();
      expect(player.mpv.getProperty('glsl-shaders'), isEmpty);
    });

    test('calling setters after dispose throws StateError', () async {
      await player.dispose();
      expect(() => player.setAnime4kChain(<String>[shaderA]), throwsStateError);
      expect(() => player.clearAnime4kChain(), throwsStateError);
    });
  }, skip: _libmpvMissing ? 'libmpv not available' : null);
}
