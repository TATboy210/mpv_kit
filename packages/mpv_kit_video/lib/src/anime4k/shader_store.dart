import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Thrown when vendored Anime4K assets or their cached copies fail integrity
/// checks or cannot be resolved.
final class Anime4kAssetException implements Exception {
  Anime4kAssetException(
    this.message, {
    this.fileName,
    this.expectedSha256,
    this.actualSha256,
  });

  final String message;
  final String? fileName;
  final String? expectedSha256;
  final String? actualSha256;

  @override
  String toString() {
    final buf = StringBuffer('Anime4kAssetException: $message');
    if (fileName != null) buf.write(' (file: $fileName)');
    if (expectedSha256 != null) buf.write(' [expected: $expectedSha256');
    if (actualSha256 != null) {
      buf.write(
        expectedSha256 != null
            ? ', actual: $actualSha256]'
            : ' [actual: $actualSha256]',
      );
    } else if (expectedSha256 != null) {
      buf.write(']');
    }
    return buf.toString();
  }
}

/// Manages extracting vendored Anime4K GLSL shaders from Flutter package assets
/// into a per-user cache directory with per-file SHA-256 verification.
///
/// All returned filesystem paths are absolute and use forward slashes (`/`),
/// matching libmpv's `config=no` path requirements (no `~~/` expansion;
/// `mp_mkdirp` splits on `/` only).
final class Anime4kShaderStore {
  Anime4kShaderStore({
    AssetBundle? bundle,
    String? cacheDir,
    @visibleForTesting String? os,
    @visibleForTesting Map<String, String>? environment,
  }) : _bundle = bundle ?? rootBundle,
       _overrideCacheDir = cacheDir,
       _os = os,
       _environment = environment;

  /// Pinned upstream Anime4K release tag.
  static const String version = 'v4.0.1';

  /// Flutter package-asset prefix for vendored Anime4K files.
  static const String assetPrefix = 'packages/mpv_kit_video/assets/anime4k';

  /// Manifest file bundled alongside the GLSL assets.
  static const String manifestFileName = 'MANIFEST.txt';

  static int _tempSeq = 0;

  final AssetBundle _bundle;
  final String? _overrideCacheDir;
  final String? _os;
  final Map<String, String>? _environment;

  /// Lowercase hex SHA-256 digest of [bytes].
  static String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

  static final RegExp _windowsDriveAbs = RegExp(r'^[A-Za-z]:/');
  static final RegExp _windowsDriveRootOnly = RegExp(r'^[A-Za-z]:$');
  static final RegExp _windowsUncAbs = RegExp(r'^//[^/]+/[^/]+');
  static final RegExp _safeAssetName = RegExp(r'^[A-Za-z0-9._-]+$');

  /// Per-user cache directory for vendored Anime4K shaders, normalized to
  /// forward slashes with a trailing `/`, or `null` when the environment
  /// supplies no usable absolute cache root.
  ///
  /// Relative paths and mpv `~~` pseudo-paths are rejected (per XDG Base
  /// Directory spec, a relative `XDG_CACHE_HOME` falls back to `$HOME/.cache`).
  static String? defaultCacheDir({
    @visibleForTesting String? os,
    @visibleForTesting Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final system = os ?? Platform.operatingSystem;
    final base = switch (system) {
      'windows' => _absoluteBase(env['LOCALAPPDATA'], system),
      'macos' => _join(_absoluteBase(env['HOME'], system), 'Library/Caches'),
      _ =>
        _absoluteBase(env['XDG_CACHE_HOME'], system) ??
            _join(_absoluteBase(env['HOME'], system), '.cache'),
    };
    if (base == null) return null;
    final normalized = _stripTrailingSlashes(_normalizeSlashes(base));
    if (normalized.isEmpty) return null;
    return '$normalized/mpv_kit/anime4k/$version/';
  }

  /// Parses `MANIFEST.txt` (`<sha256>  ./<path>` lines) into filename -> hash.
  ///
  /// Empty lines and `#`-prefixed comment lines are skipped defensively. Any
  /// malformed line or unsafe relative path throws [Anime4kAssetException].
  static Map<String, String> parseManifest(String text) {
    final out = <String, String>{};
    final linePattern = RegExp(r'^([0-9a-f]{64}) [ *]?(.+)$');
    for (final rawLine in text.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final match = linePattern.firstMatch(line);
      if (match == null) {
        throw Anime4kAssetException('Malformed manifest line: $line');
      }
      var path = match.group(2)!;
      if (path.startsWith('./')) {
        path = path.substring(2);
      }
      _validateAssetName(path);
      out[path] = match.group(1)!;
    }
    return out;
  }

  /// Resolves the normalized cache directory (absolute, forward slashes,
  /// trailing `/`), or `null` when no override was provided and the environment
  /// supplies no usable absolute base.
  ///
  /// Throws [Anime4kAssetException] if an explicit `cacheDir` override is
  /// relative, empty, or uses mpv's `~~` config-dir prefix (`config=no`).
  String? resolveCacheDir() {
    final override = _overrideCacheDir;
    if (override != null) {
      final system = _os ?? Platform.operatingSystem;
      final normalized = _normalizeSlashes(override.trim());
      if (normalized.isEmpty ||
          normalized.startsWith('~~') ||
          !_isAbsolutePath(normalized, system)) {
        throw Anime4kAssetException(
          'Anime4K cache directory must be an absolute path '
          '(got: $override)',
        );
      }
      final stripped = _stripTrailingSlashes(normalized);
      if (stripped.isEmpty ||
          (system == 'windows' && _windowsDriveRootOnly.hasMatch(stripped))) {
        throw Anime4kAssetException(
          'Anime4K cache directory must not be a bare root (got: $override)',
        );
      }
      return '$stripped/';
    }
    return defaultCacheDir(os: _os, environment: _environment);
  }

  /// Loads and parses the bundled `MANIFEST.txt`.
  Future<Map<String, String>> loadManifest() async {
    final String text;
    try {
      text = await _bundle.loadString('$assetPrefix/$manifestFileName');
    } on Object catch (e) {
      throw Anime4kAssetException(
        'Failed to load $manifestFileName from asset bundle: $e',
        fileName: manifestFileName,
      );
    }
    return parseManifest(text);
  }

  /// Ensures every file in [assetNames] exists in the per-user cache directory
  /// and matches its SHA-256 entry in `MANIFEST.txt`.
  ///
  /// Existing cached files whose SHA-256 already matches are reused without
  /// rewriting. Missing or mismatched files are copied from the asset bundle
  /// and verified afterwards. If any file fails verification or copying, every
  /// file written during this call is deleted before throwing
  /// [Anime4kAssetException], so the cache is never left with half-verified
  /// outputs from this call.
  ///
  /// Returns the absolute forward-slash filesystem paths in the same order as
  /// [assetNames].
  Future<List<String>> ensureAll(List<String> assetNames) async {
    if (assetNames.isEmpty) return const <String>[];

    final cacheDir = resolveCacheDir();
    if (cacheDir == null) {
      throw Anime4kAssetException(
        'Unable to resolve per-user cache directory for Anime4K shaders',
      );
    }
    final manifest = await loadManifest();

    for (final name in assetNames) {
      _validateAssetName(name);
      if (!manifest.containsKey(name)) {
        throw Anime4kAssetException(
          'Asset is not listed in $manifestFileName',
          fileName: name,
        );
      }
    }

    final baseDir = _stripTrailingSlashes(cacheDir);
    await Directory(baseDir).create(recursive: true);

    final staged = <(File temp, String target)>[];
    final uniqueNames = <String>{};

    try {
      for (final name in assetNames) {
        if (!uniqueNames.add(name)) continue;
        final expected = manifest[name]!;
        final targetPath = '$baseDir/$name';
        final targetFile = File(targetPath);

        if (await targetFile.exists()) {
          final existingHash = sha256Hex(await targetFile.readAsBytes());
          if (existingHash == expected) {
            continue;
          }
        }

        final ByteData data;
        try {
          data = await _bundle.load('$assetPrefix/$name');
        } on Object catch (e) {
          throw Anime4kAssetException(
            'Failed to load shader asset from bundle: $e',
            fileName: name,
          );
        }
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );

        final actualMem = sha256Hex(bytes);
        if (actualMem != expected) {
          throw Anime4kAssetException(
            'Bundled shader asset SHA-256 mismatch',
            fileName: name,
            expectedSha256: expected,
            actualSha256: actualMem,
          );
        }

        final tempFile = File('$targetPath.tmp.$pid.${_tempSeq++}');
        staged.add((tempFile, targetPath));
        await tempFile.writeAsBytes(bytes, flush: true);

        // Verify staged bytes on disk BEFORE publishing to targetPath so no
        // unverified file is ever visible at targetPath.
        final actualDisk = sha256Hex(await tempFile.readAsBytes());
        if (actualDisk != expected) {
          throw Anime4kAssetException(
            'Staged shader file SHA-256 mismatch',
            fileName: name,
            expectedSha256: expected,
            actualSha256: actualDisk,
          );
        }
      }

      for (final (tempFile, targetPath) in staged) {
        await tempFile.rename(targetPath);
      }

      return <String>[for (final name in assetNames) '$baseDir/$name'];
    } on Object {
      // Only remove temp staging files created by this call — never delete
      // already-published cache files that concurrent callers may be using.
      for (final (tempFile, _) in staged) {
        await _deleteQuietly(tempFile);
      }
      rethrow;
    }
  }

  /// Re-verifies cached shader files under [dir] against the bundled
  /// `MANIFEST.txt`.
  ///
  /// When [assetNames] is provided, checks every file in [assetNames].
  /// Otherwise checks every `.glsl` entry declared in `MANIFEST.txt`.
  Future<bool> verifyCached(String dir, {Iterable<String>? assetNames}) async {
    final system = _os ?? Platform.operatingSystem;
    final normalized = _normalizeSlashes(dir.trim());
    if (normalized.isEmpty ||
        normalized.startsWith('~~') ||
        !_isAbsolutePath(normalized, system)) {
      return false;
    }
    final baseDir = _stripTrailingSlashes(normalized);
    if (baseDir.isEmpty) return false;
    final manifest = await loadManifest();
    final targets =
        assetNames ?? manifest.keys.where((k) => k.endsWith('.glsl'));
    var checkedAny = false;
    for (final name in targets) {
      checkedAny = true;
      final expected = manifest[name];
      if (expected == null) return false;
      final file = File('$baseDir/$name');
      if (!await file.exists()) return false;
      final actual = sha256Hex(await file.readAsBytes());
      if (actual != expected) return false;
    }
    return checkedAny;
  }

  static void _validateAssetName(String name) {
    if (name.isEmpty ||
        name == '.' ||
        name == '..' ||
        name.contains('..') ||
        !_safeAssetName.hasMatch(name)) {
      throw Anime4kAssetException(
        'Invalid Anime4K asset filename',
        fileName: name,
      );
    }
  }

  static String? _absoluteBase(String? raw, String system) {
    final trimmed = _nonEmpty(raw?.trim());
    if (trimmed == null) return null;
    final normalized = _normalizeSlashes(trimmed);
    if (!_isAbsolutePath(normalized, system)) return null;
    final stripped = _stripTrailingSlashes(normalized);
    if (stripped.isEmpty) return null;
    if (system == 'windows' && _windowsDriveRootOnly.hasMatch(stripped)) {
      return null;
    }
    return stripped;
  }

  static bool _isAbsolutePath(String normalized, String system) {
    if (normalized.isEmpty || normalized.startsWith('~~')) return false;
    if (system == 'windows') {
      return _windowsDriveAbs.hasMatch(normalized) ||
          _windowsUncAbs.hasMatch(normalized);
    }
    return normalized.startsWith('/');
  }

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } on FileSystemException {
      // Best-effort cleanup during error recovery.
    }
  }

  static String? _nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;

  static String? _join(String? base, String child) =>
      _nonEmpty(base) == null ? null : '$base/$child';

  static String _normalizeSlashes(String path) => path.replaceAll(r'\', '/');

  static String _stripTrailingSlashes(String path) {
    var end = path.length;
    while (end > 0 && path.codeUnitAt(end - 1) == 0x2F /* '/' */ ) {
      end--;
    }
    return path.substring(0, end);
  }
}
