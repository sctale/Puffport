# 泡泡港回收队 · Puffport

面向 8–12 岁孩子的 2.5D 斜俯视 low-poly 搜集返航游戏。带上提灯机器人「豆豆」，在 72×52 米的漂浮回收港里上下左右探索，摸到能量核心后惊动回收巨像，抢在它合拢钳爪前回到码头。

全部角色、场景、8 把原创科幻枪械、音效和音乐均由本项目自制；没有使用任何商业游戏的素材，也没有广告、内购、抽卡、排行榜或网络请求。

> 首个里程碑是 **Android 可安装垂直切片**，不是微信小游戏。微信移植与性能专项优化暂不列入本阶段。

![泡泡港回收队](assets/previews/keyart.jpg)

## 下载

- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.3.1
- SCTale 工坊下载页：https://pocket-workshop-oepevwxacy6.qoder.zone/#puffport
- v0.3.1 APK：`Puffport-v0.3.1.apk`（Android arm64，41.24 MB，SHA-256 `c5a593c4bf08b73bc43bacb8273eb6deffe467591105329cec53d181ab91b200`）
- 当前 Android 真机验收状态：待连接 arm64 手机补验；x86_64 模拟器已用最终包完成自动通关。

## v0.3.1 操作修复

- 修正垂直方向：摇杆向下/`S`/`↓` 向屏幕下方走，摇杆向上/`W`/`↑` 向屏幕上方走；斜向不加速。
- 摇杆改为固定底座，方向始终从固定中心计算；死区 12%，过了死区就全速响应。
- 相机直接跟随角色，去掉二次平滑造成的“角色先走、镜头后追”。
- 移动时角色面向移动方向，开火时才转向自动瞄准目标；豆豆继续跟在移动方向后方。
- 开局不再让三台机器人同时围住出生点；护盾耗尽/超时/巨像追逐的失败文案分别显示。

## v0.3.0 重点更新

- **地图改成真正的 2.5D 斜俯视**：72×52 米，5 个区域、房间/门洞/侧室/捷径；左摇杆上下左右和斜向移动，不再是一条从左到右的走廊。
- **小地图与房间名**：右上角常驻地图，标出玩家、能量核心和返航门；HUD 核心箭头支持二维方向。
- **冲刺代替跳跃**：右下大按钮冲刺，带冷却；没有跳跃、没有深沟、没有坠落失败。
- **回收巨像追逐**：拿到核心后巨像醒来，40 秒内沿 2.5D 地图回到码头；失败也保住豆豆的物资。
- **物资稀有度与回收图鉴**：普通/稀有/史诗/传说，拾取有品级颜色与漂浮反馈；成功带回或豆豆护住的物资进入图鉴。
- **边界**：只借鉴搜打撤/追逐/摸金的通用结构，没有使用参考作品的狗主角、巨人形象、地图、UI、音频或广告体系；角色仍是小泡和豆豆。

## 已完成

- **完整闭环**：港口 → 准备/试射 → 2.5D 回收港探索 → 搜集与满包取舍 → 巨像追逐 → 返航门 → 结算/图鉴/重试。
- **8 把原创枪械**：露珠 P-1、蜂鸟 S-2、风雀 F-7、蒲公英 D-4、青鹭 M-6、雷荚 L-5、云鲸 G-8、穿云 R-3。每把有独立弹道、射速、扩散、射程、换弹、音色与低模外观。
- **简易改装**：3 个瞄具模块 + 3 个机件模块，每把枪各装 2 个；出发前任选 8 把中的 2 把，并带 1 件工具。
- **4 种机器人**：罐罐、洒洒、盾盾、吊吊。被击败后散成彩色零件并消失，没有血液、死亡镜头或尸骸。
- **伙伴豆豆**：浮动跟随、自动泡泡网、能额外寄存 2 格物资；失败时优先保住豆豆的物资。
- **儿童向操作**：自动瞄准最近可见目标、宽命中、大按钮、二维摇杆、冲刺、自动换弹、弹尽自动切枪、失败不播放死亡画面。
- **回收图鉴**：图鉴 0/10 起，记录带回次数；不交易、不抽卡、不产生数值成长。
- **本地存档**：最佳成绩、出发次数、声音开关、上次配装、已收集图鉴。
- **原创声音**：[`tools/audio_gen.py`](tools/audio_gen.py) 合成 1 段 BGM 与 22 个 SFX。

## 画面

| 2.5D 回收港 | 温室遭遇 |
|---|---|
| ![回收港](assets/previews/map.jpg) | ![温室遭遇](assets/previews/combat.jpg) |

| 试射台 | 结算与图鉴 |
|---|---|
| ![试射台](assets/previews/range.jpg) | ![结算](assets/previews/result.jpg) |

## 操作

- **触屏**：左下摇杆上下左右移动；右下开火、冲刺、切枪、工具；右上暂停。
- **键盘调试**：`WASD` 或方向键移动，`Space`/`K` 冲刺，`J` 开火，`Q` 换枪，`E` 工具，`R` 换弹，`Esc` 暂停。
- **目标**：到地图右下回收塔的最里间拿到能量核心，再回到左上码头返航门里站住 2.5 秒。
- **失败**：护盾耗尽、倒计时结束或被回收巨像追上；豆豆的 2 格物资会保留，玩家背包中的核心必须真正返航才算带回。

## 从源码构建 Android APK

要求：Godot 4.7.2、JDK 17、Android SDK build-tools 36、release keystore，以及 `tools/audio_gen.py` 所需的 Python 3 与 numpy。

```powershell
# 只在首次需要：重新合成原创音频
python tools\audio_gen.py

# release keystore 与密码放在已被 .gitignore 排除的
# keystore\puffport-release.keystore
# keystore.properties

# 一键：导入资产 → 全部门禁 → 导出签名 APK → 校验 → 根目录 Puffport-v<版本>.apk
powershell -ExecutionPolicy Bypass -File .\tools\build.ps1 -VersionCode 3
```

构建脚本只使用本地流程，**没有 GitHub Actions**。APK 固定命名为 `Puffport-v<version>.apk`，签名证书 `CN=Puffport`，包名 `com.sctale.puffport`。v0.3.1 使用 `-VersionCode 4`。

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
scripts/view/       procedural low-poly 场景、角色、2.5D 地图与 VFX
scripts/ui/         触屏 HUD、小地图、准备/结算/满包/图鉴界面
scripts/audio/      原创 BGM 与 SFX 导演
data/               武器、模块、物资、机器人、俯视地图 JSON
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

游戏名称与标志不随开源许可授权。《三角洲行动》《修勾逃生巨人危机》等商业游戏只作为通用玩法类型参考，本项目与其不存在关联，也没有使用其角色、地图、素材或广告体系。
