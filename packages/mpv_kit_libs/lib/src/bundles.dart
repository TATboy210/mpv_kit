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
const bundleTag = 'v0.1.8';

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
  'macos-arm64': '30bb9734b63ecf85348b49862d22dd65aac8405a605cf3821454fcb9527efe37',
  'macos-x64': 'd16817ca087b52b9138505499cab7e61adcc3fda0abd7e52ce7da7116bdcadd3',
  'windows-arm64': '900b9bc92a06e2538f6a586ab59c95dc48e841b4472cdb3216032f6bdd325ea8',
  'windows-x64': 'ff492c8ccb2b909fb115c4b96fb32b883f3d66161e00b8eba81dea67937712d8',
};
