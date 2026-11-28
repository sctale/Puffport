# 泡泡港回收队 v0.5.1

移动地面感、儿童可读 UI 与 8 枪特效分化。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.5.1.apk`（42.01 MB）。
- **SHA-256**：`f6788a9dfa17a98d945a8e46efd1d38f22d8b3795d9e393261299392ba1e9848`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.5.1

## 这一版改了什么

- 基础移动速度 5.6→5.2，加入渐进加速、快速减速与转向加速度；起步和停止不再像飘移。
- 新增脚下尘土与脚步声反馈，步态继续由实际位移驱动。
- UI 标签最小 18px、按钮最小 20px/56vp；HUD 目标、背包、小地图、巨像、武器状态与冷却全面放大。
- 准备页文案缩短，满包/结算/图鉴/说明面板加大，保持 16:9 与 20:9 可读。
- 8 把枪新增独立 VFX 风格：水滴、针线、羽形、扇形、长矛、弹链、鲸形榴弹、电磁链。
- 命中事件携带 weapon id，枪口、拖尾和命中形状按武器分化；弹道保留完整长度，不再缩成小点。
- 门禁：`VERIFY_OK 497`、`SIM_OK 20/20`、`SYSTEMS_OK 58`、`WEAPONS_OK 8`、`FLOW_OK 40`、`CONTENT_OK 34`、`SHOT_OK 15`、`ART_OK 8`。
- 15fps 移动录屏、15 屏大字号 UI 联系表、8 枪特效探针联系表均已检查。
- APK：`com.sctale.puffport`，versionCode 8，versionName 0.5.1，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.01 MB，SHA-256 `f6788a9dfa17a98d945a8e46efd1d38f22d8b3795d9e393261299392ba1e9848`。
- Android 模拟器安装 0.5.1 后冷启动进入首页，大字号 UI 正常；设备截图保存在 `docs/shots/device_v0.5.1_home.png`。真实 arm64 手机未验收。

## 说明

本文件由 CHANGELOG 的 0.5.1 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.5.1`。
