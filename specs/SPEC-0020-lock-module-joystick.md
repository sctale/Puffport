# SPEC-0020 — 自动锁定、装备改造修复、摇杆防卡

状态：完成（0.9.5，2026-12-16）
版本目标：0.9.5

## 1. 前方 30° 扇形自动锁定

- [x] `_update_aim` 以“拖动覆盖 / 移动方向 / 最后朝向”为基准，在 ±15°（总 30°）、12 m、有视线内选最近机器人锁定；`aim_target` 记录目标。
- [x] 扇形外保持手动方向；按住开火拖动仍可手动瞄准（以拖动方向为基准）。

## 2. 装备改造修复

- [x] 根因：`_make_module_button` / `_make_tool_button` 从未 `pressed.connect`，点击只改外观不写配装；flow 测试点的是默认模块（optic_steady / bubble），所以此前误绿。
- [x] 接线 `pressed` → `_select_module` / `_select_tool`；`_refresh` 发 `loadout_changed`，主界面 `current_loadout` 与出发数据同步。
- [x] flow 测试改点非默认模块（optic_focus）和工具（sonic），验证公共配装真的变化。

## 3. 人物有时走不动

- [x] 根因：满包/暂停会 `_release_all()` 清掉摇杆；关闭面板后手指仍按着也不会恢复，必须抬起重按。
- [x] `_release_all(preserve_stick)`：暂停/满包/禁用时保留仍按住的摇杆与 `stick_vector`，只清开火/瞄准；`_input` 在面板期间也处理抬起事件，抬指后清空，避免关闭面板后自动走。
- [x] `movement_probe` 新增 3 条断言：满包清不掉仍按住的摇杆、关闭后恢复、期间抬指清空。

## 4. 验收

- [x] `MOVEMENT_OK 40`、`SYSTEMS_OK 200`、`FLOW_OK 62`、`LAYOUT_OK 1291×2`、`A11Y_OK 350`、`UI_TEXT_OK 34`、`SIM_OK 20`、`WEAPONS_OK 8`。
- [x] 18 张截图 + sidecar；`SHOT_OK 18`。
- [x] `build.ps1 -VersionCode 21` 出 `Puffport-v0.9.5.apk`，`APK_OK`；推送 GitHub、发布 Release、同步工坊。
- [x] README/CHANGELOG/SCREEN_SPEC/SPEC 同步 + tag。

## 5. 发布记录（2026-12-16）

- GitHub Release `v0.9.5`（Latest）：`Puffport-v0.9.5.apk`，28,198,488 字节，SHA-256 `07dc243cc75441768e502c07ff57c40ca5c6fe255edcfb81bd5ef6bfeede9137`。
- 工坊 `site-data.js` 的 puffport 条目升到 0.9.5；`verify-site.mjs` 联网检查：GitHub 直链 7/7 200、gh-proxy.com 7/7 可用；**未通过项**：ghfast.top 本机不可达（已知，用户要求保留两条加速节点，备用保留不删），按 `--skip-links` 通过后发布。
