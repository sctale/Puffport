# 泡泡港回收队 · Puffport

面向 8–12 岁孩子的横版 2.5D low-poly 搜集返航游戏。带上提灯机器人「豆豆」，在风暴封港前探索漂浮回收港，搜集物资、沿楼梯探索多层高台、和失控的维护机器人战斗，然后在码头返航。

全部角色、场景、8 把原创科幻枪械、音效和音乐均由本项目自制；没有使用任何商业游戏的素材，也没有广告、内购、抽卡、排行榜或网络请求。

> 首个里程碑是 **Android 可安装垂直切片**，不是微信小游戏。微信移植与性能专项优化暂不列入本阶段。

![泡泡港回收队](assets/previews/keyart.jpg)

## 下载

- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.2.0
- SCTale 工坊下载页：https://pocket-workshop-oepevwxacy6.qoder.zone/#puffport
- v0.2.0 APK：`Puffport-v0.2.0.apk`（Android arm64，40.89 MB，SHA-256 `e1775e4f7be25f3f2b45d3a301d395776178c3a30866bd6abd4e4aabe3c9215e`）
- 当前 Android 真机验收状态：待连接 arm64 手机补验；x86_64 模拟器已用最终包完成无跳跃自动通关。

## v0.2.0 重点更新

- **真正有上下空间的地图**：主地面 0–242 米连续，7 层高台、9 段楼梯；入口先上 2 米高台再下回地面。
- **不需要跳沟**：每级台阶 0.20–0.22 米，角色自动迈上去；落地不掉血，没有坠落失败。
- **能量核心搬到回收塔顶**（约 192 米、6.5 米高），沿塔内楼梯上去即可，不要求跳跃。
- **角色重做**：收藏品头身比、分层夹克、护目镜、围巾、玻璃泡泡罐、头部侧转、落地压缩和新的待机/跑动细节。
- **场景重做**：区域分色地面、空中温室塔、云团、远景浮岛、热气球；核心 HUD 增加上下箭头。
- 豆豆放大，4 种机器人配色与金属玩具材质重做。

## 已完成

- **完整闭环**：港口 → 准备/试射 → 240 米立体关卡（7 层高台、9 段楼梯）→ 搜集与满包取舍 → 返航门 → 结算/重试。
- **8 把原创枪械**：露珠 P-1、蜂鸟 S-2、风雀 F-7、蒲公英 D-4、青鹭 M-6、雷荚 L-5、云鲸 G-8、穿云 R-3。每把有独立弹道、射速、扩散、射程、换弹、音色与低模外观。
- **简易改装**：3 个瞄具模块 + 3 个机件模块，每把枪各装 2 个；出发前任选 8 把中的 2 把，并带 1 件工具。
- **4 种机器人**：罐罐、洒洒、盾盾、吊吊。被击败后散成彩色零件并消失，没有血液、死亡镜头或尸骸。
- **伙伴豆豆**：浮动跟随、自动泡泡网、能额外寄存 2 格物资；失败时优先保住豆豆的物资。
- **儿童向操作**：自动瞄准、宽命中、大按钮、自动迈台阶、跳跃缓冲、自动换弹、弹尽自动切枪、无掉落伤害。
- **立体但不需要跳沟**：地面连续，9 段楼梯连接 7 层高台；全程只按左右也能到达塔顶核心。
- **本地存档**：最佳成绩、出发次数、声音开关、上次配装。
- **原创声音**：[`tools/audio_gen.py`](tools/audio_gen.py) 合成 1 段 BGM 与 22 个 SFX。

## 画面

| 立体关卡 | 试射台 |
|---|---|
| ![立体关卡](assets/previews/combat.jpg) | ![试射台](assets/previews/range.jpg) |

| 准备 | 结算 |
|---|---|
| ![准备](assets/previews/prep.jpg) | ![结算](assets/previews/result.jpg) |

## 操作

- **触屏**：左下拖动移动；右下开火、跳跃、切枪、工具；右上暂停。
- **键盘调试**：`A/D` 或方向键移动，`Space`/`K` 跳跃，`J` 开火，`Q` 换枪，`E` 工具，`R` 换弹，`Esc` 暂停。
- **目标**：沿楼梯上到约 192 米处的回收塔顶，带回 1 枚能量核心，然后在 232 米码头返航门内站住 2.5 秒。

## 从源码构建 Android APK

要求：Godot 4.7.2、JDK 17、Android SDK build-tools 36、release keystore，以及 `tools/audio_gen.py` 所需的 Python 3 与 numpy。

```powershell
# 只在首次需要：重新合成原创音频
python tools\audio_gen.py

# release keystore 与密码放在已被 .gitignore 排除的
# keystore\puffport-release.keystore
# keystore.properties

# 一键：导入资产 → 全部门禁 → 导出签名 APK → 校验 → 根目录 Puffport-v<版本>.apk
powershell -ExecutionPolicy Bypass -File .\tools\build.ps1 -VersionCode 1
```

构建脚本只使用本地流程，**没有 GitHub Actions**。APK 固定命名为 `Puffport-v<version>.apk`，签名证书 `CN=Puffport`，包名 `com.sctale.puffport`。v0.2.0 使用 `-VersionCode 2`。

## 测试与门禁

```powershell
godot --headless --path . --script res://tools/verify_numbers.gd   # VERIFY_OK
godot --headless --path . --script res://tests/sim_headless.gd     # SIM_OK 20 局
godot --headless --path . --script res://tests/weapons_headless.gd # WEAPONS_OK 8 把
godot --headless --path . --script res://tests/systems_headless.gd # SYSTEMS_OK
godot --headless --path . --script res://tests/flow_headless.gd    # FLOW_OK
python tools\content_check.py                                     # CONTENT_OK
python tools\shot_check.py                                        # SHOT_OK
godot --headless --path . --script res://tools/art_report.gd      # ART_OK
```

自动化之外还必须验收：APK 签名 v2/v3、包名、versionCode/name、`arm64-v8a`、无 INTERNET 权限、横屏、首次冷启动与成功/失败一局。固定截图保存在 `docs/shots/`（不进入 Git）。

## 目录

```
scripts/core/       无节点依赖的固定步长玩法真值
scripts/view/       procedural low-poly 场景、角色与 VFX
scripts/ui/         触屏 HUD、准备/结算/满包界面
scripts/audio/      原创 BGM 与 SFX 导演
data/               武器、模块、物资、机器人、关卡 JSON
assets/             原创运行资产、字体、字体许可证、资产清单
tools/              本地构建、校验、音频生成、图标生成
tests/              headless 回归
specs/              需求规格与验收记录
```

## 许可

- 代码：[MIT](LICENSE)
- 原创美术与音频：[CC BY 4.0](LICENSE-ASSETS.md)
- Noto Sans SC：[SIL Open Font License 1.1](assets/fonts/OFL-NotoSansSC.txt)
- 资产来源清单：[assets/LICENSE-MANIFEST.md](assets/LICENSE-MANIFEST.md)

游戏名称与标志不随开源许可授权。《三角洲行动》及其他商业游戏只作为通用玩法类型参考，本项目与其不存在关联，也没有使用其素材。
