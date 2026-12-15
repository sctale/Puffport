# 泡泡港回收队 v0.9.4 — 准备页右侧裁切与滑动修复

- Android 7+ / `arm64-v8a`；`Puffport-v0.9.4.apk`，versionCode 20。
- SHA-256：`d1481b33f3748a91ad921a2c8ffac77e8c652957d7a3bbf1c2c917163269113f`
- GitHub Release：https://github.com/sctale/Puffport/releases/tag/v0.9.4

## 修复
- 准备页只保留纵向滚动，禁用横向拖动；触摸拖动显式处理（卡片上也能滚，拖动不误选武器、不卡按下态）；武器库列宽扣掉纵向滚动条并多留余量。
- 右侧“当前配装 / 出发”不再被裁切；手机 19.5:9 / 20:9 与 16:9 均完整。
- 新增准备页横向溢出门禁断言（LAYOUT 1291×2）。

## 许可
代码 MIT；原创美术与音频 CC BY 4.0。
