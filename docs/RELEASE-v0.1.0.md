# 泡泡港回收队 v0.1.0 — Android 垂直切片

给 8–12 岁孩子的横版 2.5D low-poly 搜集返航小游戏。带提灯机器人「豆豆」进入漂浮回收港，在风暴前找到能量核心、搜集物资，再回到码头。

![泡泡港首页](https://raw.githubusercontent.com/sctale/Puffport/main/assets/previews/home.jpg)

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.1.0.apk`（40.74 MB）。
- **SHA-256**：`05d654997bfc11ca6eec0aab4968d8a7175487468c515fc04f6238dce11adfed`
- 首次安装需要在系统里允许浏览器或文件管理器安装未知来源应用。

## 本版内容

- 港口 → 准备/靶场 → 240 米关卡 → 满包取舍 → 返航门 → 结算/重试完整闭环。
- 8 把原创科幻枪械，任选 2 把；每把有独立射速、扩散、射程、换弹与音色。
- 6 个武器模块、3 选 1 工具；自动瞄准、空仓自动换弹、弹尽自动切枪。
- 4 种失控机器人，可被击败并散成彩色零件消失；没有血液、死亡镜头或尸骸。
- 豆豆自动泡泡网、2 格寄存；返航失败也会优先保住豆豆的物资。
- 原创 low-poly 角色/场景/枪械、1 段 BGM、22 个 SFX、OFL 中文字体。

## 验证范围

- 自动化门禁：`VERIFY_OK 284`、`SIM_OK 20/20`、`WEAPONS_OK 8`、`SYSTEMS_OK 13`、`FLOW_OK 21`、`CONTENT_OK`、`SHOT_OK 8`、`ART_OK`。
- APK：包名 `com.sctale.puffport`，versionCode 1，versionName 0.1.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE 权限，横屏。
- Android x86_64 模拟器：完成冷启动、首页、准备、触屏移动/开火/暂停，以及一次含搜集与返航的完整自动通关；运行基线约 26–34 fps。
- **arm64 真机：由下载者进行首轮安装和游玩测试；在收到反馈前不标记为“真机已验收”。**

## 已知限制

- 本版是垂直切片，不是完整长线游戏。
- 微信小游戏移植、性能专项优化、正式应用商店上架不在本版本。
- 当前只在开发机的 x86_64 模拟器完成完整通关；请以实际 arm64 Android 手机表现作为最终参考。

## 开源许可

- 代码：MIT。
- 原创美术与音频：CC BY 4.0。
- 字体：Noto Sans SC，SIL Open Font License 1.1。
- 资产来源见仓库 `assets/LICENSE-MANIFEST.md`。

《三角洲行动》及其他商业游戏只作为通用玩法类型参考，本项目与其不存在关联，也没有使用其素材。
