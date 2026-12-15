# 泡泡港回收队 v0.9.2 — 上线前宽屏与大字体收口

上线前复扫修的三处首屏问题：20:9 准备页/首页的居中窄栏、大字准备页的卡片裁字、首页大字下最佳成绩滚出首屏。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.9.2.apk`（Android 7+，versionCode 18）。
- **SHA-256**：`dd4e72258d33a00343041d2f6f10cd13cbb3402bb0a70e02c2a6aa8c94ff6837`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.9.2

## 这一版改了什么

- 20:9 不再把 1280×720 画布等比居中：宽屏按高度定标、画布横向铺到 1280–1760 设计像素；首页卡片加宽到 636–760，准备页面板铺满、武器库 5 列（≥1560 设计宽），弹窗居中于当前画布。
- 首页卡片 648→680、上移到 y=20，首屏保住主 CTA 与三个开关；仍溢出时显示“↓ 设置与最佳在下方”，滚到底隐藏。
- 大字准备页改 3 列、卡宽 216；名称不再被截断，连/单发写进定位行；`layout_probe` 按实际列数检查首排。

## 验证范围

- `LAYOUT_OK 1251×2`、`MOVEMENT_OK 37`、`SYSTEMS_OK 198`、`FLOW_OK 62`、`A11Y_OK 344`、`SHOT_OK 18`；20 道门禁全绿。
- APK：versionCode 18，versionName 0.9.2，`arm64-v8a`，v2/v3 签名，无 INTERNET/ACCESS_NETWORK_STATE，横屏。
- **arm64 真机与 TalkBack 仍待下载者补验。**

## 开源许可

- 代码：MIT。
- 原创美术与音频：CC BY 4.0。
