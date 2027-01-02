---
phase: 39-subt
plan: "05"
status: complete
completed: 2027-01-02
requirements-completed: [SUBT-02]
---

# 39-05 · 缓存复用模式

## Gate-1 裁定

2027-01-02 · a-enum-mode · 用户要求「调查开源社区上相关的问题与需求还有相关代码，然后做决定」。按授权调研后选择枚举，保留 select。

[IINA #250](https://github.com/iina/iina/issues/250) 描述了重复添加外挂的问题。对照 IINA PlayerCore.swift、media-kit 的 real.dart 和 [mpv 0.42 命令文档](https://github.com/mpv-player/mpv/blob/v0.42.0/DOCS/man/input.rst)，选择显式三态 MpvSubtitleAddMode。实测 auto+cached 等同重复加载，故不叠加布尔标志。cached 命中同一路径时选中原轨，忽略新标题和语言，也不重新读盘。

## CLEAN：addSubtitle flags 简化前后对照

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

提交 `dac1fdd6`。原表达式 `select ? 'select' : 'auto'` 改为 `mode ?? (select ? MpvSubtitleAddMode.select : MpvSubtitleAddMode.auto)`，传递 `flags.value`。省略 mode 的旧调用继续产生原字符串，显式 mode 优先。sub_add_flags_test 的五种组合均通过。
