/// INTERNAL shared pinned headless worker option set (Phase 34; 34-RESEARCH
/// §4; D2 budgets; D2-R1 revision).
///
/// NOT exported by the package barrel (deliberate): this file is an internal
/// single-source constant consumed by BOTH `MpvWorkerFetchAdapter` and the
/// compat relay worker (`_CompatRelayWorker`) — 34-09 H2's structural
/// anti-drift fix. The pre-34-09 shape was two hand-copied maps; the compat
/// copy drifted (it lacked `vd-lavc-threads`), which is exactly the defect
/// class one shared constant eliminates. No public-API face: the barrel
/// never re-exports this file, so the api-freeze surface is untouched.
///
/// Value provenance (D2-R1, 34-08): `vd-lavc-threads=2` — without it mpv's
/// default is auto = av_cpu_count()+1 capped at 16, and software-decoding
/// one 4K HEVC Main10 row costs ≈ +711–745 MB Working Set on a
/// 16-logical-core machine (34-07 numeric acceptance FAIL,
/// ladder-attributed); pinned at 2 the same row is ≈ +219–233 MB — the only
/// value that fits the 250 MB per-core gate intent — at +~17% on 4K rounds
/// and no penalty on SD. The pin also makes the decoder term
/// machine-independent (it no longer scales with core count). The remaining
/// thumbfast recipe speed candidates (`vd-lavc-fast` / `skiploopfilter` /
/// `sws-scaler` / `msg-level`) are still NOT adopted: the ladder showed
/// threads is the single memory driver, so the other knobs stay out
/// (single-variable discipline). This pin is memory-first engine policy,
/// deliberately distinct from the Player's playback-first size tiers
/// (`Player.decoderThreadsForTesting`).
library;

/// The §4 pinned worker option set every thumbnail worker core is born with
/// (bare `Mpv.create(secureDefaults: true, options: mpvPinnedWorkerOptions)`
/// — X3: never a Player, never a createClient sub-client). Treat the values
/// as frozen engine policy: changing one changes every thumbnail worker
/// core's memory/decode shape at once, by design.
const Map<String, String> mpvPinnedWorkerOptions = <String, String>{
  'vo': 'null',
  'ao': 'null',
  'hwdec': 'no',
  'vd-lavc-threads': '2',
  'demuxer-max-bytes': '33554432',
  'demuxer-max-back-bytes': '10485760',
  'pause': 'yes',
  'keep-open': 'always',
  'access-references': 'no',
  'idle': 'yes',
  'terminal': 'no',
};
