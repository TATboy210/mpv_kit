import 'package:mpv_kit/mpv_kit.dart';
import 'package:test/test.dart';

/// Exact 14-file Anime4K v4.0.1 covering set verified in Plan 26-01.
const _verified14Files = <String>{
  'Anime4K_AutoDownscalePre_x2.glsl',
  'Anime4K_AutoDownscalePre_x4.glsl',
  'Anime4K_Clamp_Highlights.glsl',
  'Anime4K_Restore_CNN_M.glsl',
  'Anime4K_Restore_CNN_S.glsl',
  'Anime4K_Restore_CNN_Soft_M.glsl',
  'Anime4K_Restore_CNN_Soft_S.glsl',
  'Anime4K_Restore_CNN_Soft_VL.glsl',
  'Anime4K_Restore_CNN_VL.glsl',
  'Anime4K_Upscale_CNN_x2_M.glsl',
  'Anime4K_Upscale_CNN_x2_S.glsl',
  'Anime4K_Upscale_CNN_x2_VL.glsl',
  'Anime4K_Upscale_Denoise_CNN_x2_M.glsl',
  'Anime4K_Upscale_Denoise_CNN_x2_VL.glsl',
};

/// Expected chain lengths from upstream `GLSL_Instructions.md` @ v4.0.1
/// (verified in 26-01-SUMMARY.md: A/B=6, C=5, A+A/B+B=7, C+A=6).
const _expectedLengths = <Anime4kMode, int>{
  Anime4kMode.a: 6,
  Anime4kMode.b: 6,
  Anime4kMode.c: 5,
  Anime4kMode.aa: 7,
  Anime4kMode.bb: 7,
  Anime4kMode.ca: 6,
};

void main() {
  group('Anime4kChain', () {
    test('all 12 (mode, variant) chains are non-empty, unique, and in 14-file set', () {
      final union = <String>{};
      var rowCount = 0;

      for (final mode in Anime4kMode.values) {
        for (final variant in Anime4kVariant.values) {
          rowCount++;
          final chain = Anime4kChain.forMode(mode, variant);
          expect(chain, isNotEmpty, reason: '$mode/$variant must be non-empty');
          expect(
            chain.length,
            _expectedLengths[mode],
            reason: '$mode/$variant expected length ${_expectedLengths[mode]}',
          );
          expect(
            Anime4kChain.validateNoRepeat(chain),
            isTrue,
            reason: '$mode/$variant must not repeat any shader file',
          );
          expect(
            chain.toSet().length,
            chain.length,
            reason: '$mode/$variant has duplicate entries',
          );
          for (final file in chain) {
            expect(
              _verified14Files,
              contains(file),
              reason: '$mode/$variant references unverified file $file',
            );
          }
          union.addAll(chain);
        }
      }

      expect(rowCount, 12);
      expect(
        union,
        _verified14Files,
        reason: 'Union of all 12 chains must equal the exact 14-file set',
      );
    });

    test('Mode A Fast matches upstream official low-end template verbatim', () {
      expect(
        Anime4kChain.forMode(Anime4kMode.a, Anime4kVariant.fast),
        const [
          'Anime4K_Clamp_Highlights.glsl',
          'Anime4K_Restore_CNN_M.glsl',
          'Anime4K_Upscale_CNN_x2_M.glsl',
          'Anime4K_AutoDownscalePre_x2.glsl',
          'Anime4K_AutoDownscalePre_x4.glsl',
          'Anime4K_Upscale_CNN_x2_S.glsl',
        ],
      );
    });

    test('secondary modes place AutoDownscalePre_x2/x4 before 2nd Restore', () {
      // A+A HQ
      expect(
        Anime4kChain.forMode(Anime4kMode.aa, Anime4kVariant.hq),
        const [
          'Anime4K_Clamp_Highlights.glsl',
          'Anime4K_Restore_CNN_VL.glsl',
          'Anime4K_Upscale_CNN_x2_VL.glsl',
          'Anime4K_AutoDownscalePre_x2.glsl',
          'Anime4K_AutoDownscalePre_x4.glsl',
          'Anime4K_Restore_CNN_M.glsl',
          'Anime4K_Upscale_CNN_x2_M.glsl',
        ],
      );
      // B+B Fast (confirms Soft_S)
      expect(
        Anime4kChain.forMode(Anime4kMode.bb, Anime4kVariant.fast),
        const [
          'Anime4K_Clamp_Highlights.glsl',
          'Anime4K_Restore_CNN_Soft_M.glsl',
          'Anime4K_Upscale_CNN_x2_M.glsl',
          'Anime4K_AutoDownscalePre_x2.glsl',
          'Anime4K_AutoDownscalePre_x4.glsl',
          'Anime4K_Restore_CNN_Soft_S.glsl',
          'Anime4K_Upscale_CNN_x2_S.glsl',
        ],
      );
      // C+A HQ (6 files, Restore_CNN_M)
      expect(
        Anime4kChain.forMode(Anime4kMode.ca, Anime4kVariant.hq),
        const [
          'Anime4K_Clamp_Highlights.glsl',
          'Anime4K_Upscale_Denoise_CNN_x2_VL.glsl',
          'Anime4K_AutoDownscalePre_x2.glsl',
          'Anime4K_AutoDownscalePre_x4.glsl',
          'Anime4K_Restore_CNN_M.glsl',
          'Anime4K_Upscale_CNN_x2_M.glsl',
        ],
      );
      // C+A Fast (6 files, Restore_CNN_S)
      expect(
        Anime4kChain.forMode(Anime4kMode.ca, Anime4kVariant.fast),
        const [
          'Anime4K_Clamp_Highlights.glsl',
          'Anime4K_Upscale_Denoise_CNN_x2_M.glsl',
          'Anime4K_AutoDownscalePre_x2.glsl',
          'Anime4K_AutoDownscalePre_x4.glsl',
          'Anime4K_Restore_CNN_S.glsl',
          'Anime4K_Upscale_CNN_x2_S.glsl',
        ],
      );
    });

    test('validateNoRepeat detects duplicate shader filenames', () {
      expect(
        Anime4kChain.validateNoRepeat(const [
          'Anime4K_Clamp_Highlights.glsl',
          'Anime4K_Clamp_Highlights.glsl',
        ]),
        isFalse,
      );
      expect(Anime4kChain.validateNoRepeat(const []), isTrue);
    });
  });

  group('Anime4kGate.resolve', () {
    test('allows vulkan, d3d11, and opengl when backend is not software', () {
      for (final reason in const [
        'vulkan (gpu-next) on NVIDIA GeForce RTX 4060',
        'd3d11 (gpu) on Intel UHD Graphics',
        'opengl (gpu) on llvmpipe',
      ]) {
        final decision = Anime4kGate.resolve(reason, 'vulkan');
        expect(decision.supported, isTrue, reason: 'should allow "$reason"');
        expect(decision.reason, isEmpty);
      }
    });

    test('rejects software backend enum regardless of reason string', () {
      final decision = Anime4kGate.resolve(
        'vulkan (gpu-next) on GPU',
        'software',
      );
      expect(decision.supported, isFalse);
      expect(decision.reason, isNotEmpty);
    });

    test('rejects software first token in reason string', () {
      final decision = Anime4kGate.resolve(
        'software (sw) on cpu; vulkan/gpu-next unavailable: no device',
        'vulkan',
      );
      expect(decision.supported, isFalse);
      expect(decision.reason, isNotEmpty);
    });

    test('rejects empty or unknown reason without guessing (STAB-04)', () {
      for (final reason in const ['', '   ', 'metal (gpu-next) on M1', 'foo']) {
        final decision = Anime4kGate.resolve(reason, 'vulkan');
        expect(decision.supported, isFalse, reason: 'must not guess "$reason"');
        expect(decision.reason, contains('unknown'));
      }
    });
  });
}
