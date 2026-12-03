/// Release bundles the build hook may download, pinned by sha256.
///
/// Regenerate with `dart run tools/pin_bundles.dart <tag>` after the release
/// workflow published a tag: it reads the release's SHA256SUMS. A target
/// missing here has no prebuilt bundle; the hook then emits no assets and
/// mpv_kit falls back to `MPV_KIT_LIBMPV_PATH` / the system libmpv.
library;

/// GitHub release tag the pinned bundles belong to.
///
/// v0.1.8 is the official mpv v0.42.0 base (client API 2.6) with the
/// Vulkan render patches 0001/0004 in their 0.42-era form: the private
/// render param is `MPV_RENDER_PARAM_VULKAN_RENDERER` again, as upstream
/// defines it — the master-snapshot `MPV_RENDER_PARAM_ACTIVE_RENDERER`
/// rename is gone. `native/patches/UPSTREAM.md` documents the reverse
/// rebase back onto the official tag.
const bundleTag = 'v0.1.9';

/// Download location of the bundle for [target] (e.g. `windows-x64`).
Uri bundleUrl(String target) => Uri.https(
  'github.com',
  '/TATboy210/mpv_kit/releases/download/$bundleTag/libmpv-$target.tar.gz',
);

/// sha256 of `libmpv-<target>.tar.gz`, keyed by target (release v0.1.8
/// SHA256SUMS).
const bundleSha256 = <String, String>{
  'linux-arm64': '775fb22721424de3fbfc465a1cf9c40ef141025e5077013fc5d4461c5aaf55d5',
  'linux-x64': '3f9f9a018f328a35275ca4e85baeb96af8017f7ea49e313aa5357bcc8d17bbc0',
  'macos-arm64': '8b8ba26606b96ae23b7dd9106b834913bf3d71ff5a355ec4b1c35133f18c917c',
  'macos-x64': '6029d6983079710faf5a97ca5fb7a1b3899d6549d8ea1ef1ff3ce59c9ad7fabf',
  'windows-arm64': '9c3c99ebf73ab2ef0c0ad751f4ab9113b65e3eaa10ef183f5223879b101c83de',
  'windows-x64': '64b3bfeabeb5fa9deace003d5237df32eda64c919145639927bedbd00347caea',
};
