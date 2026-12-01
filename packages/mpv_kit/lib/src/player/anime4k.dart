/// Anime4K v4.0.1 模式、变体、官方 12 链表与纯函数渲染器门控判定。
///
/// 本文件属于纯 Dart 层（`mpv_kit`）：不依赖 Flutter、不做文件 I/O。
/// 链表中保存相对资产文件名；绝对正斜杠路径的资产解包与缓存由
/// `mpv_kit_video` 的 `Anime4kShaderStore` 负责。
library;

/// Anime4K v4.0.1 预设模式。
///
/// 一级模式（[a]、[b]、[c]）适用于大多数片源；二级模式（[aa]、[bb]、[ca]）
/// 仅在目标分辨率相对源视频放大比 ≥ 2x 时具有明显收益。
enum Anime4kMode {
  /// 模式 A（Restore → Upscale → Upscale）：针对高压缩/低清晰度 1080p 或 720p 动漫的强恢复链。
  a,

  /// 模式 B（Restore_Soft → Upscale → Upscale）：柔和恢复链，适用于轻微振铃/模糊的现代动漫。
  b,

  /// 模式 C（Upscale+Denoise → Upscale）：去噪放大链，适用于干净或带噪点的高清片源。
  c,

  /// 模式 A+A（Restore → Upscale → AutoDownscalePre → Restore → Upscale）：二级强恢复链；仅在 ≥ 2x 放大比时有益。
  aa,

  /// 模式 B+B（Restore_Soft → Upscale → AutoDownscalePre → Restore_Soft → Upscale）：二级柔和恢复链；仅在 ≥ 2x 放大比时有益。
  bb,

  /// 模式 C+A（Upscale+Denoise → AutoDownscalePre → Restore → Upscale）：二级去噪+恢复链；仅在 ≥ 2x 放大比时有益。
  ca,
}

/// Anime4K v4.0.1 强度变体。
///
/// 上游 v4.0.1 官方仅提供两档预设：
/// - [fast]：对应上游 low-end 预设（首段 M / 末段 S），也是手动启用的默认变体（D-02）。
/// - [hq]：对应上游 high-end 预设（首段 VL / 末段 M）。
///
/// 上游文档中的 S/M/L/VL/UL 是单阶段卷积网络的成本模型词汇（每升一档约 2x 耗时），
/// 而 12 条官方模式链仅使用 S/M/VL 14 个文件（v4.0.1 不存在 UL 文件）。
enum Anime4kVariant {
  /// 低开销预设（上游 low-end preset，手动路径默认值）。
  fast,

  /// 高质量预设（上游 high-end preset，适用于中高端独立 GPU）。
  hq,
}

/// Anime4K v4.0.1 官方 12 条着色器链（纯 const 表，相对资产文件名）。
///
/// 链序逐行核对自上游 `GLSL_Instructions.md` @ `v4.0.1`：
/// - 所有 12 条链仅引用已 vendoring 的 14 文件覆盖集；
/// - 每条链内任一文件至多出现一次（上游硬规则）；
/// - 二级模式（A+A / B+B / C+A）中 `AutoDownscalePre_x2` 与 `AutoDownscalePre_x4`
///   位于第二段 `Restore` 之前；C+A 为 6 文件链。
abstract final class Anime4kChain {
  static const _clamp = 'Anime4K_Clamp_Highlights.glsl';
  static const _pre2 = 'Anime4K_AutoDownscalePre_x2.glsl';
  static const _pre4 = 'Anime4K_AutoDownscalePre_x4.glsl';

  static const _restoreVl = 'Anime4K_Restore_CNN_VL.glsl';
  static const _restoreM = 'Anime4K_Restore_CNN_M.glsl';
  static const _restoreS = 'Anime4K_Restore_CNN_S.glsl';

  static const _restoreSoftVl = 'Anime4K_Restore_CNN_Soft_VL.glsl';
  static const _restoreSoftM = 'Anime4K_Restore_CNN_Soft_M.glsl';
  static const _restoreSoftS = 'Anime4K_Restore_CNN_Soft_S.glsl';

  static const _upscaleVl = 'Anime4K_Upscale_CNN_x2_VL.glsl';
  static const _upscaleM = 'Anime4K_Upscale_CNN_x2_M.glsl';
  static const _upscaleS = 'Anime4K_Upscale_CNN_x2_S.glsl';

  static const _upscaleDenoiseVl = 'Anime4K_Upscale_Denoise_CNN_x2_VL.glsl';
  static const _upscaleDenoiseM = 'Anime4K_Upscale_Denoise_CNN_x2_M.glsl';

  /// 12 条 (mode, variant) 链的 const 查找表。
  static const Map<(Anime4kMode, Anime4kVariant), List<String>> chains = {
    // --- HQ (Higher-end GPU) ---
    (Anime4kMode.a, Anime4kVariant.hq): [
      _clamp,
      _restoreVl,
      _upscaleVl,
      _pre2,
      _pre4,
      _upscaleM,
    ],
    (Anime4kMode.b, Anime4kVariant.hq): [
      _clamp,
      _restoreSoftVl,
      _upscaleVl,
      _pre2,
      _pre4,
      _upscaleM,
    ],
    (Anime4kMode.c, Anime4kVariant.hq): [
      _clamp,
      _upscaleDenoiseVl,
      _pre2,
      _pre4,
      _upscaleM,
    ],
    (Anime4kMode.aa, Anime4kVariant.hq): [
      _clamp,
      _restoreVl,
      _upscaleVl,
      _pre2,
      _pre4,
      _restoreM,
      _upscaleM,
    ],
    (Anime4kMode.bb, Anime4kVariant.hq): [
      _clamp,
      _restoreSoftVl,
      _upscaleVl,
      _pre2,
      _pre4,
      _restoreSoftM,
      _upscaleM,
    ],
    (Anime4kMode.ca, Anime4kVariant.hq): [
      _clamp,
      _upscaleDenoiseVl,
      _pre2,
      _pre4,
      _restoreM,
      _upscaleM,
    ],

    // --- Fast (Lower-end GPU) ---
    (Anime4kMode.a, Anime4kVariant.fast): [
      _clamp,
      _restoreM,
      _upscaleM,
      _pre2,
      _pre4,
      _upscaleS,
    ],
    (Anime4kMode.b, Anime4kVariant.fast): [
      _clamp,
      _restoreSoftM,
      _upscaleM,
      _pre2,
      _pre4,
      _upscaleS,
    ],
    (Anime4kMode.c, Anime4kVariant.fast): [
      _clamp,
      _upscaleDenoiseM,
      _pre2,
      _pre4,
      _upscaleS,
    ],
    (Anime4kMode.aa, Anime4kVariant.fast): [
      _clamp,
      _restoreM,
      _upscaleM,
      _pre2,
      _pre4,
      _restoreS,
      _upscaleS,
    ],
    (Anime4kMode.bb, Anime4kVariant.fast): [
      _clamp,
      _restoreSoftM,
      _upscaleM,
      _pre2,
      _pre4,
      _restoreSoftS,
      _upscaleS,
    ],
    (Anime4kMode.ca, Anime4kVariant.fast): [
      _clamp,
      _upscaleDenoiseM,
      _pre2,
      _pre4,
      _restoreS,
      _upscaleS,
    ],
  };

  /// 返回指定 [mode] 与 [variant] 的有序相对着色器文件名列表。
  static List<String> forMode(
    Anime4kMode mode, [
    Anime4kVariant variant = Anime4kVariant.fast,
  ]) {
    final chain = chains[(mode, variant)]!;
    assert(validateNoRepeat(chain), 'Anime4K chain contains duplicate shaders');
    return chain;
  }

  /// 校验着色器链中不包含重复文件（上游规则：每文件每链至多一次）。
  static bool validateNoRepeat(List<String> chain) {
    final seen = <String>{};
    for (final file in chain) {
      if (!seen.add(file)) return false;
    }
    return true;
  }
}

/// 渲染器门控判定结果：指示当前渲染后端是否支持 GLSL 着色器链。
final class Anime4kGateDecision {
  /// 构造一次门控判定结果。
  const Anime4kGateDecision({
    required this.supported,
    required this.reason,
  });

  /// 为 `true` 表示当前为已知 GPU 后端，可安全下发 `glsl-shaders`。
  final bool supported;

  /// 不支持时的人类可读原因；支持时为空字符串。
  final String reason;
}

/// Anime4K 渲染器门控纯函数判定。
///
/// mpv 在软件渲染器上写入 `glsl-shaders` 会被静默忽略；本门控在纯 Dart 层
/// 钉死「软件后端或未知渲染器一律返回 unsupported」的判定规则，供 `mpv_kit_video`
/// 的 facade 与集成测试共用。
abstract final class Anime4kGate {
  /// 支持 `glsl-shaders` 的已知 GPU 图形 API 首 token 集合。
  ///
  /// 注意：`mpv_kit` 不能 import `mpv_kit_video`，此集合须与
  /// `packages/mpv_kit_video/lib/src/backend_api.dart` 中的 `_knownApis`
  /// （去除 `software`）保持同步。
  static const _supportedGpuApis = <String>{'d3d11', 'opengl', 'vulkan'};

  /// 依据渲染器 [reason]（ADR 0004 语法）与冻结枚举名 [backendName] 判定是否支持 Anime4K。
  ///
  /// - [backendName] 为 `'software'` → unsupported；
  /// - [reason] 首 token 为 `'software'` → unsupported；
  /// - [reason] 为空或首 token 不在 `{d3d11, opengl, vulkan}` → unsupported（不猜，STAB-04）；
  /// - 其余情况 → supported。
  static Anime4kGateDecision resolve(String reason, String backendName) {
    if (backendName == 'software') {
      return const Anime4kGateDecision(
        supported: false,
        reason: 'software renderer does not support GLSL shaders',
      );
    }

    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      return const Anime4kGateDecision(
        supported: false,
        reason: 'renderer identity unknown (empty reason)',
      );
    }

    final api = trimmed.split(' ').first;
    if (api == 'software') {
      return const Anime4kGateDecision(
        supported: false,
        reason: 'software renderer does not support GLSL shaders',
      );
    }

    if (!_supportedGpuApis.contains(api)) {
      return Anime4kGateDecision(
        supported: false,
        reason: 'renderer identity unknown ($api)',
      );
    }

    return const Anime4kGateDecision(supported: true, reason: '');
  }
}
