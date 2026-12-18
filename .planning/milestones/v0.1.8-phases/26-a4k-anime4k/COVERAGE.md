# API Coverage — Phase 26 A4K Anime4K

> Full coverage by default. Opt-outs are explicit, reasoned decisions.

**No external API integration:** 本阶段集成的 Anime4K v4.0.1 是 vendored MIT 静态 GLSL 资产（上游 git tag `v4.0.1` 固定、构建期一次性 vendoring、运行时零网络调用）；所有运行时交互走本地 libmpv 属性面（`mpv_set_property` / `MPV_FORMAT_NODE`，符号已在 FFI 绑定中）。不引入任何外部服务、SDK 或网络 API。REQUIREMENTS/ROADMAP 中的「typed 开关/模式 API」是 mpv_kit 自身的 Dart 公共 API，不是外部 API 集成。

 Detector agreement note: phase scope mentions "typed API" (self API) and "Anime4K" (vendored asset pack) — neither is an external API/SDK/service integration; the declaration above is the reasoned opt-out per the api-coverage gate contract.

| capability | decision | reason |
|---|---|---|
| (none — no external API surface exists) | OPT-OUT | vendored static assets + local libmpv property API only; no runtime network, no external service |
