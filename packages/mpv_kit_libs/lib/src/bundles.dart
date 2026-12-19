/// Release bundles the build hook may download, pinned by sha256.
///
/// Regenerate with `dart run tools/pin_bundles.dart <tag>` after the release
/// workflow published a tag: it reads the release's SHA256SUMS. A target
/// missing here has no prebuilt bundle; the hook then emits no assets and
/// mpv_kit falls back to `MPV_KIT_LIBMPV_PATH` / the system libmpv.
library;

/// GitHub release tag the pinned bundles belong to.
///
/// v0.1.10 is the official mpv v0.42.0 base (client API 2.6) with the
/// Vulkan render patches 0001/0004 in their 0.42-era form: the private
/// render param is `MPV_RENDER_PARAM_VULKAN_RENDERER` again, as upstream
/// defines it — the master-snapshot `MPV_RENDER_PARAM_ACTIVE_RENDERER`
/// rename is gone. `native/patches/UPSTREAM.md` documents the reverse
/// rebase back onto the official tag.
const bundleTag = 'v0.1.10';

/// Download location of the bundle for [target] (e.g. `windows-x64`).
Uri bundleUrl(String target) => Uri.https(
  'github.com',
  '/TATboy210/mpv_kit/releases/download/$bundleTag/libmpv-$target.tar.gz',
);

/// sha256 of `libmpv-<target>.tar.gz`, keyed by target (release v0.1.10
/// SHA256SUMS).
const bundleSha256 = <String, String>{
  'linux-arm64': 'bd7f568fda7cf35442b31c47025c33a6402b5af619a58d6cfea68e3e34a3f2da',
  'linux-x64': '3d90e5546941f710657420de33fd722d7ed511e42c5b2acbde7b88db9859db0b',
  'macos-arm64': 'ad2787f075c7b1212926a38f20fb0f6a40d5d9eb05c836bf299879d6a334cca3',
  'macos-x64': '3ab8d427899f5258fc3bd543fb0a386b9051a13e76df0192a2beff30e5d897ff',
  'windows-arm64': '34e299055bacaa0fe292726e05b74b9478a80b95f67cfb5164cf33e0289e6985',
  'windows-x64': '72e4e73b307225f406aa9008d0831f3c03ce1b988ec4d42d52add0f7b2a169a8',
};
