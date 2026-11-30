/// Release bundles the build hook may download, pinned by sha256.
///
/// Regenerate with `dart run tools/pin_bundles.dart <tag>` after the release
/// workflow published a tag: it reads the release's SHA256SUMS. A target
/// missing here has no prebuilt bundle; the hook then emits no assets and
/// mpv_kit falls back to `MPV_KIT_LIBMPV_PATH` / the system libmpv.
library;

/// GitHub release tag the pinned bundles belong to.
///
/// v0.1.6-pre is the official mpv v0.42.0 base (client API 2.6) with the
/// Vulkan render patches 0001/0004 in their 0.42-era form: the private
/// render param is `MPV_RENDER_PARAM_VULKAN_RENDERER` again, as upstream
/// defines it — the master-snapshot `MPV_RENDER_PARAM_ACTIVE_RENDERER`
/// rename is gone. `native/patches/UPSTREAM.md` documents the reverse
/// rebase back onto the official tag. D-01: this is a prerelease bundle;
/// promotion to a stable release is a Phase 28, separately approved step.
const bundleTag = 'v0.1.6-pre';

/// Download location of the bundle for [target] (e.g. `windows-x64`).
Uri bundleUrl(String target) => Uri.https(
  'github.com',
  '/TATboy210/mpv_kit/releases/download/$bundleTag/libmpv-$target.tar.gz',
);

/// sha256 of `libmpv-<target>.tar.gz`, keyed by target (release v0.1.6-pre
/// SHA256SUMS).
const bundleSha256 = <String, String>{
  'linux-arm64': 'c5d2122572516a82faaf4b645105ff23ca0498c2911432ed6f3897c7ab1651c4',
  'linux-x64': '6e55db4567a48aa2101d2cb809cccd010a91a59e2df06e60893a75edf20d0fac',
  'macos-arm64': '2f6797834f688b439910e659b771837702d3be82fa4cb6ac1c2fad4cc113d920',
  'macos-x64': '21b6afc915298b2b296f022a17c4c61ac1f02c6bdcddc1338bbdf471e6170cc0',
  'windows-arm64': 'aaf83448d94bbed4837e1c4d8dd0a9420d359f9c79458339eb1b8fdfa9402566',
  'windows-x64': '41c28eaecf2ca5dc12add03a58bd0b47aeabf2925799b1332c86e6b642e7f798',
};
