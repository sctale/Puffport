# 泡泡港回收队 v0.6.1

移动手感十轮优化：恢复直接响应、统一输入契约、修复贴墙发黏，并复查动画、相机与无障碍。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.6.1.apk`（42.06 MB）。
- **SHA-256**：`2c4fecd81e5a7bc12266d1655965c947f020ccb588a883cebd02f7b51b2c73de`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.6.1

## 这一版改了什么

- 普通移动改为输入直接决定速度：首帧即走、松手即停、转向即时；60Hz 固定步长与渲染插值继续负责顺滑。
- 触屏、键盘与 bot 共用死区和单位方向，斜向速度与四向一致。
- 碰撞被挡住的轴同步清零速度，贴墙后立即转向不再被旧速度拖住；沿墙滑动保持未受阻轴速度。
- 冲刺与击退规则不变，结束后按当前输入恢复普通移动，无回弹或残留爆冲。
- 步幅起峰/收尾拆分为独立响应；顶视相机直接锁定玩家渲染位置，7 帧探针最大屏幕漂移 0.000px。
- 修复“减少动画”模式跳过豆豆位置更新的问题；豆豆仍跟随，只关闭漂浮、转环与呼吸。
- 新增 `MOVEMENT_OK 22` 与 `MOVEMENT_VISUAL` 构建门禁，覆盖起步、停止、转向、贴墙、冲刺、摇杆、15fps 和相机稳定性。
- 门禁：`VERIFY_OK 497`、`MOVEMENT_OK 22`、`MOVEMENT_VISUAL frames=7`、`SIM_OK 20/20`、`SYSTEMS_OK 107`、`WEAPONS_OK 8`、`FLOW_OK 48`、`DESIGN_OK 17`、`CONTENT_OK 37`、`SHOT_OK 15`、`ART_OK 8`。
- 移动联系表 `docs/shots/movement_061_contact.jpg` 已检查；15fps 最大位移误差 0.000002m，无回跳。
- APK：`com.sctale.puffport`，versionCode 10，versionName 0.6.1，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.06 MB，SHA-256 `2c4fecd81e5a7bc12266d1655965c947f020ccb588a883cebd02f7b51b2c73de`。
- 真实 arm64 与 TalkBack 未验收，由下载者真机验证。

## 说明

本文件由 CHANGELOG 的 0.6.1 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.6.1`。
