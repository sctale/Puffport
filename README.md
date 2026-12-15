# 泡泡港回收队 · Puffport

面向 8–12 岁孩子的 **2.5D 斜俯视 low-poly 搜集返航游戏**。带上提灯机器人「豆豆」，在 72×52 米的漂浮回收港里探索、搜集物资，拿到能量核心后甩开回收巨像，平安回到码头。

全部角色、场景、8 把原创科幻枪械、音效和音乐均由本项目自制。没有广告、内购、抽卡、排行榜或网络请求。

![泡泡港回收队](assets/previews/keyart.jpg)

## 下载

- **最新版本**：[GitHub Releases](https://github.com/sctale/Puffport/releases/latest)（Android 7+，`arm64-v8a`）
- **SCTale 工坊**：[下载页](https://pocket-workshop-oepevwxacy6.qoder.zone/#puffport)
- 安装包、版本号、体积与 SHA-256 以 Releases 页面为准。

## 怎么玩

- **探索 → 搜集 → 返航**：靠近发光物资自动拾取；背包 6 格，豆豆 2 格。
- **找到能量核心**后巨像会被惊动，沿箭头回到码头，在返航门里站 2 秒。
- 准备页标题栏可切换「旧码头 / 夜航回收港」；夜航是 180° 逆向重排的夜间版，路线与出生点相反。
- **触屏**：左摇杆移动；右侧开火（前方 30° 扇形自动锁定最近机器人，按住开火拖动可手动瞄准）、冲刺、换枪、工具。
- **键盘（调试）**：WASD/方向键移动，空格冲刺，J 开火，Q 换枪，E 工具，R 换弹，Esc 暂停。

## 特色

- 8 把原创科幻枪械，各有不可替代的定位；半自动轻点单发、按住连发。
- 2 张可切换地图（旧码头 / 夜航回收港）、5 个风格分区、4 类机器人、10 种可登记物资；带回核心才算通关。
- 宽容的儿童向反馈：护盾 8 格、受击方向提示、低护盾警示、减少动画与大字模式。
- 60 Hz 固定步长模拟，可 headless 逐字节复现；Android arm64 横屏。

## 开发

Godot 4.7.2 + Android SDK + JDK 17。构建与验证全部走本地脚本，没有 GitHub Actions：

```powershell
godot --headless --path . --import
powershell -ExecutionPolicy Bypass -File .\tools\build.ps1 -VersionCode <见 data/release.json>
powershell -ExecutionPolicy Bypass -File .\tools\verify_apk.ps1 -Apk .\Puffport-v<版本>.apk
```

20 道门禁覆盖数值、移动、布局、存档、流程、武器、截图、无障碍与 APK 验签；18 张关键截图由 `tools/shots.ps1` 一条命令重建。

## 文档

- [CHANGELOG](CHANGELOG.md)：逐版本变更与验证记录
- [DESIGN.md](DESIGN.md)：设计系统与视觉契约
- [SCREEN_SPEC.md](SCREEN_SPEC.md)：页面、状态与 HUD 规格
- [specs/](specs/)：每轮改动的 SPEC 与验收
- [docs/](docs/)：发布说明与验收记录

## 许可

- 代码：MIT，见 [LICENSE](LICENSE)
- 原创美术与音频：CC BY 4.0，见 [LICENSE-ASSETS.md](LICENSE-ASSETS.md) 与 [assets/LICENSE-MANIFEST.md](assets/LICENSE-MANIFEST.md)
