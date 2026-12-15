# SPEC-0018 — 上线热修：第二关 + UI 根尺寸

状态：完成（0.9.3，2026-12-16）
版本目标：0.9.3

## 1. UI 热修

- [x] 修复 `PuffHomeScreen` / `PuffPrepScreen` 根 Control 尺寸为 0：详情弹窗的遮罩/全屏点击拦截此前是 0×0；现在首页 1280×720、准备页随画布宽度（20:9 为 1760×720），弹窗遮罩真实铺满并挡住底层点击。
- [x] 详情弹窗随画布宽度居中；`apply_stage_width` 同步页面 `size`。

## 2. 第二关：夜航回收港

- [x] 新增 `data/levels/level_02.json`：72×52 m 的 180° 逆向重排关卡（夜间配色、反向的出生点/返航门/核心/路线、18 台机器人、15 个物资点）。
- [x] 准备页标题栏新增「关卡 · 旧码头 / 夜航回收港」切换按钮；选择写入存档 `level_id`，下一局与重试沿用。
- [x] `PuffRunSim` 按当前关卡加载；`save_store` 默认与校验 `level_id`。
- [x] 关卡 2 可加载、可渲染、可推进 60 帧；`level_01` 全部回归不变。

## 3. 验收

- [x] `LAYOUT_OK 1287×2`、`A11Y_OK 350`、`UI_TEXT_OK 34`、`FLOW_OK 62`、`SYSTEMS_OK 198`、`SAVE_MIGRATE_OK 45`、`SIM_OK 20`。
- [x] 18 张截图 + sidecar；`SHOT_OK 18`。
- [x] `build.ps1 -VersionCode 19` 出 `Puffport-v0.9.3.apk`，`APK_OK`；推送 GitHub、发布简短 Release、同步工坊。
- [x] README/CHANGELOG/SCREEN_SPEC 同步 + 提交 tag。
