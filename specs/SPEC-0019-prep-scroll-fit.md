# SPEC-0019 — 准备页右侧裁切与滑动修复

状态：完成（0.9.4，2026-12-16）
输入：用户真机截图（2048×945 截图 / 2340×1080 屏幕）：准备页只显示 4 列，右侧“当前配装/出发”被裁，滑动异常。

## 根因

- `library_scroll` 是纵向 ScrollContainer，但 `main_row` 的最小宽度按“外层宽度 − 48”精确计算，没有扣纵向滚动条与安全余量；Android 上实际可用宽度略小，内容比滚动视口宽约 12–20 设计像素。
- ScrollContainer 默认允许横向滚动：右侧面板被裁，手指上下滑时容易变成横向拖动。

## 改动

- [x] `library_scroll.horizontal_scroll_mode = DISABLED`，只保留纵向滚动；`scroll_deadzone = 10`、`follow_focus = false`。
- [x] 准备页 `_input` 显式处理触摸拖动滚动（卡片按钮上也能滚，8 px 死区；拖动结束不吞 release、下一帧前忽略卡片 pressed，不误选、不卡按下态）。
- [x] `left_column` 最小宽度多留 24 设计像素（扣滚动条 + 余量）；右侧面板吃剩余宽度，不再被裁。
- [x] `layout_probe` 增加断言：准备页 `h_scroll.max_value <= scroll.size.x + 1`（4 个 prep 屏，布局计数 1287→1291）。
- [x] 复测 2048×945 / 2000×945：4 列时右侧面板完整落在 1523 宽画布内；5 列时右侧面板完整；16:9 与 2400×1080 均通过。

## 验收

- [x] `LAYOUT_OK 1291×2`；`SHOT_OK 18`。
- [x] `build.ps1 -VersionCode 20` 出 `Puffport-v0.9.4.apk`，`APK_OK`；推送 GitHub、发布简短 Release、同步工坊。
