import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mpv_kit_video/src/anime4k/shader_store.dart';

final class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets);

  final Map<String, Uint8List> assets;
  final Map<String, int> loadCounts = <String, int>{};

  @override
  Future<ByteData> load(String key) async {
    loadCounts[key] = (loadCounts[key] ?? 0) + 1;
    final bytes = assets[key];
    if (bytes == null) {
      throw StateError('Asset not found: $key');
    }
    return ByteData.sublistView(bytes);
  }
}

void main() {
  group('Anime4kShaderStore.defaultCacheDir', () {
    String? dir(String os, Map<String, String> env) =>
        Anime4kShaderStore.defaultCacheDir(os: os, environment: env);

    test('Windows uses LOCALAPPDATA normalized to forward slashes', () {
      expect(
        dir('windows', {'LOCALAPPDATA': r'C:\Users\a\AppData\Local'}),
        'C:/Users/a/AppData/Local/mpv_kit/anime4k/v4.0.1/',
      );
    });

    test('Windows preserves spaces and normalizes backslashes', () {
      final resolved = dir('windows', {
        'LOCALAPPDATA': r'C:\Users\First Last\AppData\Local',
      });
      expect(
        resolved,
        'C:/Users/First Last/AppData/Local/mpv_kit/anime4k/v4.0.1/',
      );
      expect(resolved, isNot(contains(r'\')));
    });

    test('macOS uses ~/Library/Caches', () {
      expect(
        dir('macos', {'HOME': '/Users/a'}),
        '/Users/a/Library/Caches/mpv_kit/anime4k/v4.0.1/',
      );
    });

    test('Linux prefers XDG_CACHE_HOME and falls back to ~/.cache', () {
      expect(
        dir('linux', {'XDG_CACHE_HOME': '/x', 'HOME': '/home/a'}),
        '/x/mpv_kit/anime4k/v4.0.1/',
      );
      expect(
        dir('linux', {'XDG_CACHE_HOME': '', 'HOME': '/home/a'}),
        '/home/a/.cache/mpv_kit/anime4k/v4.0.1/',
      );
    });

    test('returns null when environment provides no cache root', () {
      expect(dir('windows', const {}), isNull);
      expect(dir('macos', const {'HOME': ''}), isNull);
      expect(dir('linux', const {'XDG_CACHE_HOME': '', 'HOME': ''}), isNull);
    });
  });

  group('Anime4kShaderStore.parseManifest', () {
    final hashA = Anime4kShaderStore.sha256Hex(utf8.encode('shader-a'));
    final hashB = Anime4kShaderStore.sha256Hex(utf8.encode('shader-b'));

    test('parses standard bundle manifest lines', () {
      final manifest = Anime4kShaderStore.parseManifest(
        '$hashA  ./Anime4K_Clamp_Highlights.glsl\n'
        '$hashB  ./Anime4K_Restore_CNN_M.glsl\n',
      );
      expect(manifest, {
        'Anime4K_Clamp_Highlights.glsl': hashA,
        'Anime4K_Restore_CNN_M.glsl': hashB,
      });
    });

    test('defensively skips blank lines and # comments', () {
      final manifest = Anime4kShaderStore.parseManifest(
        '# provenance comment\n'
        '\n'
        '   # indented comment\n'
        '$hashA  ./Anime4K_Clamp_Highlights.glsl\r\n'
        '\n',
      );
      expect(manifest, {'Anime4K_Clamp_Highlights.glsl': hashA});
    });

    test('throws Anime4kAssetException on malformed lines', () {
      expect(
        () => Anime4kShaderStore.parseManifest('not-a-valid-hash  ./a.glsl\n'),
        throwsA(isA<Anime4kAssetException>()),
      );
      expect(
        () => Anime4kShaderStore.parseManifest('$hashA  ../escape.glsl\n'),
        throwsA(isA<Anime4kAssetException>()),
      );
      expect(
        () => Anime4kShaderStore.parseManifest('$hashA  sub/dir.glsl\n'),
        throwsA(isA<Anime4kAssetException>()),
      );
    });

    test('bundled assets/anime4k/MANIFEST.txt parses and matches disk', () {
      final assetDir = Directory('assets/anime4k');
      final manifestFile = File('${assetDir.path}/MANIFEST.txt');
      expect(manifestFile.existsSync(), isTrue);

      final manifest = Anime4kShaderStore.parseManifest(
        manifestFile.readAsStringSync(),
      );
      final glslEntries = manifest.keys
          .where((name) => name.endsWith('.glsl'))
          .toList();
      expect(glslEntries.length, 14);
      expect(manifest.containsKey('Anime4K_Restore_CNN_Soft_S.glsl'), isTrue);
      expect(manifest.containsKey('LICENSE'), isTrue);

      for (final MapEntry(key: name, value: expected) in manifest.entries) {
        final file = File('${assetDir.path}/$name');
        expect(file.existsSync(), isTrue, reason: 'missing $name');
        expect(
          Anime4kShaderStore.sha256Hex(file.readAsBytesSync()),
          expected,
          reason: 'sha256 mismatch for $name',
        );
      }
    });
  });

  group('Anime4kShaderStore.ensureAll & verifyCached', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('anime4k_store_test_');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    _MemoryAssetBundle makeBundle(
      Map<String, List<int>> shaderBytes, {
      Map<String, String>? manifestHashOverrides,
    }) {
      final manifestLines = StringBuffer();
      final assets = <String, Uint8List>{};
      for (final MapEntry(key: name, value: bytes) in shaderBytes.entries) {
        final hash =
            manifestHashOverrides?[name] ?? Anime4kShaderStore.sha256Hex(bytes);
        manifestLines.writeln('$hash  ./$name');
        assets['${Anime4kShaderStore.assetPrefix}/$name'] = Uint8List.fromList(
          bytes,
        );
      }
      assets['${Anime4kShaderStore.assetPrefix}/${Anime4kShaderStore.manifestFileName}'] =
          Uint8List.fromList(utf8.encode(manifestLines.toString()));
      return _MemoryAssetBundle(assets);
    }

    test(
      'copies to spaced cache dir with forward-slash paths and skips hits',
      () async {
        final bytesA = utf8.encode('//!HOOK MAIN\nvec4 hook() { return MAIN_tex(MAIN_pos); }\n');
        final bytesB = utf8.encode('//!HOOK MAIN\nvec4 hook() { return vec4(1.0); }\n');
        final bundle = makeBundle({
          'Anime4K_A.glsl': bytesA,
          'Anime4K_B.glsl': bytesB,
        });
        final spacedDir = '${tempRoot.path}${Platform.pathSeparator}First Last${Platform.pathSeparator}cache';
        final store = Anime4kShaderStore(bundle: bundle, cacheDir: spacedDir);

        final paths1 = await store.ensureAll(const [
          'Anime4K_A.glsl',
          'Anime4K_B.glsl',
        ]);
        expect(paths1, hasLength(2));
        for (final p in paths1) {
          expect(p, isNot(contains(r'\')));
          expect(p, contains('First Last'));
          expect(File(p).existsSync(), isTrue);
        }
        expect(
          bundle.loadCounts['${Anime4kShaderStore.assetPrefix}/Anime4K_A.glsl'],
          1,
        );
        expect(
          bundle.loadCounts['${Anime4kShaderStore.assetPrefix}/Anime4K_B.glsl'],
          1,
        );

        // Second call hits cache and does not re-read shader assets.
        final paths2 = await store.ensureAll(const [
          'Anime4K_A.glsl',
          'Anime4K_B.glsl',
        ]);
        expect(paths2, paths1);
        expect(
          bundle.loadCounts['${Anime4kShaderStore.assetPrefix}/Anime4K_A.glsl'],
          1,
        );
        expect(
          bundle.loadCounts['${Anime4kShaderStore.assetPrefix}/Anime4K_B.glsl'],
          1,
        );

        expect(await store.verifyCached(spacedDir), isTrue);
      },
    );

    test('recopies when a cached file is truncated or corrupted', () async {
      final bytesA = utf8.encode('shader-a-complete-payload');
      final bytesB = utf8.encode('shader-b-complete-payload');
      final bundle = makeBundle({
        'Anime4K_A.glsl': bytesA,
        'Anime4K_B.glsl': bytesB,
      });
      final store = Anime4kShaderStore(
        bundle: bundle,
        cacheDir: tempRoot.path,
      );

      final paths = await store.ensureAll(const [
        'Anime4K_A.glsl',
        'Anime4K_B.glsl',
      ]);

      // Corrupt cached file A on disk.
      File(paths[0]).writeAsBytesSync(utf8.encode('truncated'), flush: true);
      expect(await store.verifyCached(tempRoot.path), isFalse);

      // ensureAll detects mismatch on A, recopies A, and leaves B untouched.
      await store.ensureAll(const ['Anime4K_A.glsl', 'Anime4K_B.glsl']);
      expect(
        bundle.loadCounts['${Anime4kShaderStore.assetPrefix}/Anime4K_A.glsl'],
        2,
      );
      expect(
        bundle.loadCounts['${Anime4kShaderStore.assetPrefix}/Anime4K_B.glsl'],
        1,
      );
      expect(File(paths[0]).readAsBytesSync(), bytesA);
      expect(await store.verifyCached(tempRoot.path), isTrue);
    });

    test(
      'throws Anime4kAssetException and deletes partial files on verify mismatch',
      () async {
        final bytesA = utf8.encode('valid-shader-a');
        final bytesB = utf8.encode('corrupted-shader-b-from-bundle');
        final expectedHashB = Anime4kShaderStore.sha256Hex(
          utf8.encode('expected-shader-b'),
        );
        final actualHashB = Anime4kShaderStore.sha256Hex(bytesB);
        final bundle = makeBundle(
          {'Anime4K_A.glsl': bytesA, 'Anime4K_B.glsl': bytesB},
          manifestHashOverrides: {'Anime4K_B.glsl': expectedHashB},
        );
        final store = Anime4kShaderStore(
          bundle: bundle,
          cacheDir: tempRoot.path,
        );

        Anime4kAssetException? caught;
        try {
          await store.ensureAll(const ['Anime4K_A.glsl', 'Anime4K_B.glsl']);
        } on Anime4kAssetException catch (e) {
          caught = e;
        }

        expect(caught, isNotNull);
        expect(caught!.fileName, 'Anime4K_B.glsl');
        expect(caught.expectedSha256, expectedHashB);
        expect(caught.actualSha256, actualHashB);

        // Neither A nor B may remain on disk after a failed ensureAll.
        expect(File('${tempRoot.path}/Anime4K_A.glsl').existsSync(), isFalse);
        expect(File('${tempRoot.path}/Anime4K_B.glsl').existsSync(), isFalse);
      },
    );

    test(
      'cleans up already-written files if a later asset fails to load',
      () async {
        final bytesA = utf8.encode('valid-shader-a');
        final hashA = Anime4kShaderStore.sha256Hex(bytesA);
        final hashMissing = Anime4kShaderStore.sha256Hex(
          utf8.encode('missing-shader'),
        );
        final bundle = _MemoryAssetBundle({
          '${Anime4kShaderStore.assetPrefix}/${Anime4kShaderStore.manifestFileName}':
              Uint8List.fromList(
                utf8.encode(
                  '$hashA  ./Anime4K_A.glsl\n'
                  '$hashMissing  ./Anime4K_Missing.glsl\n',
                ),
              ),
          '${Anime4kShaderStore.assetPrefix}/Anime4K_A.glsl':
              Uint8List.fromList(bytesA),
        });
        final store = Anime4kShaderStore(
          bundle: bundle,
          cacheDir: tempRoot.path,
        );

        await expectLater(
          store.ensureAll(const ['Anime4K_A.glsl', 'Anime4K_Missing.glsl']),
          throwsA(
            isA<Anime4kAssetException>().having(
              (e) => e.fileName,
              'fileName',
              'Anime4K_Missing.glsl',
            ),
          ),
        );
        expect(File('${tempRoot.path}/Anime4K_A.glsl').existsSync(), isFalse);
      },
    );

    test('rejects assets not declared in MANIFEST.txt before copying', () async {
      final bundle = makeBundle({'Anime4K_A.glsl': utf8.encode('shader-a')});
      final store = Anime4kShaderStore(
        bundle: bundle,
        cacheDir: tempRoot.path,
      );

      await expectLater(
        store.ensureAll(const ['Anime4K_A.glsl', 'Anime4K_Unknown.glsl']),
        throwsA(
          isA<Anime4kAssetException>().having(
            (e) => e.fileName,
            'fileName',
            'Anime4K_Unknown.glsl',
          ),
        ),
      );
      expect(File('${tempRoot.path}/Anime4K_A.glsl').existsSync(), isFalse);
    });
  });
}
