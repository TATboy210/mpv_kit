# Deferred Items — Phase 26 (A4K Anime4K)

Out-of-scope pre-existing findings discovered during plan execution (not modified in-plan per scope boundary):

1. **Pre-existing analyzer `info` in `example/integration_test/anime4k_smoke_test.dart:22:8`**
   - **Discovered during:** Plan 26-05 Task 1/Task 3 (`cd example && flutter analyze`)
   - **Message:** `info - The import of 'package:mpv_kit_video/src/anime4k/shader_store.dart' is unnecessary because all of the used elements are also provided by the import of 'package:mpv_kit_video/mpv_kit_video.dart'.` (`unnecessary_import`)
   - **Origin:** Added in Plan 26-01 before Plan 26-03 re-exported `src/anime4k/shader_store.dart` from `package:mpv_kit_video/mpv_kit_video.dart`.
   - **Impact:** Does not affect `example/lib/` or `example/test/` (`flutter analyze lib test` reports 0 issues); can be cleaned up in a follow-up sweep.
