# Quick 261126-pwq：mpv_kit 0.1.6（切换卡顿复现与修复 + 续播可选 API）

Source: approved plan `C:\Users\REDACTED\.claude\plans\mpv-kit-api-shimmering-pie.md`.

## Tasks

1. **续播可选 API（不改现有签名）**
   - `packages/mpv_kit/lib/src/player/`：新增值类 `MpvResumeOptions`（`enabled`、`saveOnQuit`、`watchLaterDir`、`checkMtime`），映射到 `resume-playback`、`save-position-on-quit`、`watch-later-dir`、`resume-playback-check-mtime`。
   - `Player` 工厂新增可选命名参数 `resume: MpvResumeOptions?`，合并进现有 options（保持 `...options` 覆盖顺序）。
   - 导出加入 `packages/mpv_kit/lib/mpv_kit.dart`。
   - 测试：`packages/mpv_kit/test/` 为选项映射补单元测试（AAA）。
   - Verify: `dart analyze --fatal-infos`、`dart test`（mpv_kit）。

2. **版本与文档**
   - `packages/{mpv_kit,mpv_kit_libs,mpv_kit_video}/pubspec.yaml` 版本改为 `0.1.6`，依赖约束同步。
   - 三包 `CHANGELOG.md` 补 0.1.6 条目。
   - 更新 `CLAUDE.md` 与 `.claude/CLAUDE.md` 的"公共 API 冻结"约束：允许新增可选 API，不破坏现有签名。

3. **切换卡顿复现（BLOCKED：外网下载需人工批准）**
   - 样片下载被 egress hook 拦截（`cdn.truefilesize.com`）。需要用户批准，或手动提供竖屏/横屏样片。
   - 复现入口：`example/integration_test/switch_resize_test.dart`，Windows `flutter test ... -d windows`。
   - 只有复现后才进入修复（候选：`mpv_video.dart` 的 `_requestSize` 立即 setSize；`vulkan_backend.cc` 的 `AllocateRing` 复用）。

## Out of scope for this run
- Native 渲染环修改（依赖步骤 3 的复现数据）。
