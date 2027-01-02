# Phase 39 接口清理报告

## 范围与裁定

按 2026-12-27 裁定③，CLEAN 并入 SUBT，以本报告结案。复核后两项删除建议均不成立。基线 `f5cfc7e8`，验证版本 `1b353128`。本阶段没有删除公共成员，没有引入原生补丁。

## 候选一 · 保留四项 OPT_REPLACED 别名

| 生成成员 | packages/mpv_kit/lib/src/generated/options.dart | native/mpv/options/options.c |
| --- | ---: | ---: |
| subAssForceStyle | 4851 | 351 |
| subAssHinting | 4858 | 339 |
| subAssLineSpacing | 4874 | 321 |
| subAssShaper | 4910 | 341 |

四项均为有效的 OPT_REPLACED 别名。生成文件和对外 API 保持不变。

## 候选二 · 保留未知轨类型映射

selectTrack 对 MpvTrackType.unknown 使用 sid 的行为由 test/api_surface_test.dart:184-186 固定，也予以保留。

## addSubtitle flags 简化前后对照

Before (f5cfc7e8)

```dart
  Future<void> addSubtitle(String url, {bool select = true}) =>
      mpv.commandAsync(['sub-add', url, select ? 'select' : 'auto']).result;
```

After (1b353128)

```dart
  Future<void> addSubtitle(
    String url, {
    bool select = true,
    String? title,
    String? lang,
    MpvSubtitleAddMode? mode,
  }) {
    final flags =
        mode ?? (select ? MpvSubtitleAddMode.select : MpvSubtitleAddMode.auto);
    return mpv.commandAsync([
      'sub-add',
      url,
      flags.value,
      if (title != null || lang != null) title ?? '',
      ?lang,
    ]).result;
  }
```

原表达式 `select ? 'select' : 'auto'` 改为 `mode ?? (select ? MpvSubtitleAddMode.select : MpvSubtitleAddMode.auto)`，传递 `flags.value`。旧调用产生完全相同的 select 和 auto。显式 cached 命中时复用原轨，不改元数据，不读盘。没有将其与 auto 组合。

## 零公共成员删除的证据

- MpvTrack 增加 forced、image、externalFilename，addSubtitle 增加 title、lang、mode。
- 新增 MpvSubtitleAddMode 与 MpvSubtitleNavigationResult。
- api_freeze_test 的 Player 集合只增加 removeSubtitle、reloadSubtitle、rescanExternalFiles、seekToSubtitle、stepSubtitle 和 subtitleAssText 六项。反射成员扣除既有测试接缝后仍与基线相等。
- 包分析与测试通过。核心 mpv.dart、视频控制器和原生层、native、.github 对基线差异为空，没有 0013 补丁。CI 证据见 39-VERIFICATION.md。

## 未做事项与 UNVERIFIED 清单

用户选择仅记录受信输入的实测范围。未验证 16 MiB 以上行为、大载荷逐字尾部、跨平台最大容量、并发导航和越界定位保证。字幕空档已测，ASS 排版归一化未系统测试。image 是静图标志，PGS 以 codec 判定。sub-ass-prune-delay 与跳句的交互留给 Phase 41。Mimosa 的 scanner_enobufs 无法提供完整扫描结果，本报告不作安全认证。
