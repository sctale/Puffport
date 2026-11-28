# 泡泡港回收队 v0.7.2

武器选择页重做与手动瞄准。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.7.2.apk`（42.08 MB）。
- **SHA-256**：`5d180622cb527ae1abeed0e48d3ddc4ffc636071d153ea38b63f87d6dadb03a7`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.7.2

## 这一版改了什么

- 重做为“选择武器 / 武器库 + 当前配装”双栏布局，强化标题、留白与主次。
- 武器卡改为大图标、名称、定位、威力/射速数值和主副徽章，去掉细碎 meter 堆叠。
- 模块/工具与主副槽改为流式换行，大字模式不再撑破页面。
- 修复 `PuffAppUI.current_loadout` 与准备页组件状态分叉，选卡/切槽/模块/工具/出发数据一致。
- 移除最近敌人自动锁敌；子弹只朝移动方向，停步时保持最后朝向。
- HUD 准星始终显示当前瞄准方向；靶场与关卡提示同步改为“朝移动方向射击”。
- 更新手动瞄准回归与测试 bot 路线策略，不恢复自动瞄准。
- 武器页普通/大字、16:9/20:9 截图已检查；`LAYOUT_OK 1070`。
- `FLOW_OK 53`、`SYSTEMS_OK 110`、`SIM_OK 20/20`、`VERIFY_OK 497`、`WEAPONS_OK 8`、`CONTENT_OK 46`、`SHOT_OK 15`、`ART_OK 8`。
- APK：`com.sctale.puffport`，versionCode 14，versionName 0.7.2，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.08 MB，SHA-256 `5d180622cb527ae1abeed0e48d3ddc4ffc636071d153ea38b63f87d6dadb03a7`。
- 真实 arm64/TalkBack 未验收。

## 说明

本文件由 CHANGELOG 的 0.7.2 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.7.2`。
