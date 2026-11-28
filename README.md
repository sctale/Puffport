# 泡泡港回收队 · Puffport

面向 8–12 岁孩子的 2.5D 斜俯视 low-poly 搜集返航游戏。带上提灯机器人「豆豆」，在 72×52 米的漂浮回收港里上下左右探索，摸到能量核心后惊动回收巨像，抢在它合拢钳爪前回到码头。

全部角色、场景、8 把原创科幻枪械、音效和音乐均由本项目自制；没有使用任何商业游戏的素材，也没有广告、内购、抽卡、排行榜或网络请求。

> 首个里程碑是 **Android 可安装垂直切片**，不是微信小游戏。微信移植与性能专项优化暂不列入本阶段。

![泡泡港回收队](assets/previews/keyart.jpg)

## 下载

- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.9.0
- SCTale 工坊下载页：https://pocket-workshop-oepevwxacy6.qoder.zone/#puffport
- 本地最新 APK：`Puffport-v0.9.0.apk`（Android arm64，26.88 MB，versionCode 16，SHA-256 `cd43967158a5b520a2de265d70129aed860aa6ca90954b5adaf61150bfd81e9f`）
- 当前 Android 验收状态：20 道本地门禁、16:9 与严格 20:9 布局探针、窗口模式原生无障碍元素通过；arm64 真机触屏与 TalkBack 待下载者补验。

## v0.9.0：节奏、武器分档与包体

- 护盾 8 格 / 无敌 1.8 s，本局 165 s、追逐 26 s；返航门 2 s，门口 6 m 无近战。
- 8 把枪重新分档，弹药上限 `弹匣×2`、击杀回补 6%；盾盾转身 90°/s，绕后打背面。
- 星级只看分数；提前返航按剩余追逐秒数给分；结算改“打中 N 次”；失败文案分死因。
- 首次进关三段式引导；小地图物资/危险点；减少动画仍有静态受伤提示；徽章与图鉴 ★。
- 字体子集 17.77 MB → 0.79 MB，BGM 转 OGG，APK 不再包含原字体/WAV/预览图。

## v0.8.0：全量 Review 修复与验收重建

- 修复三条会骗人的玩法规则：敌方弹丸只在实际命中时扣护盾；电磁钉枪连点不再绕过冷却；换包时被换下的物资真的落在地上。
- 敌人碰撞改用平面纵深，出生点不再卡进墙体；返航门受击会明确提示“被撞开了”；满包面板不再冻结追逐倒计时。
- 画面地基：相机降到约 40°、顶部加入视差远景，地面拼缝降权，主光开启阴影，机器人与巨像的俯视识别重做。
- UI 硬伤：结束本局降为危险次级、HUD 四个操作改为真实按钮、顶部面板不再叠压、准备页裁切与结果页裸字号修复。
- 验收重建：删除 SIM 无敌、新增真实生存回归与存档迁移测试；截图带 sidecar、源码哈希与新鲜度；版本号/证书/权限硬断言；门禁按计数把关。
- 修复存档类型判定：JSON 数字按 float 解析，旧档、`.bak` 与未来版本保护均按真实类型工作。

## v0.7.2：武器页重做与手动瞄准

- 武器页重做为“武器库 + 当前配装”双栏布局，大图标、少数字、明确主副状态。
- 修复准备页公共配装别名与组件状态分叉，选卡、切槽、模块、工具和出发数据一致。
- 移除自动锁敌，子弹朝移动方向/最后朝向射击，HUD 显示方向准星。

## v0.7.1：UI 稳定基线模块化重构

- 恢复 v0.6.2 稳定页面结构，`PuffAppUI` 收敛为编排层。
- 首页、准备、背包、结算、图鉴、说明、暂停、退出确认拆为独立屏幕组件。
- 新增 `PuffUIParts` 共享构建器，保留玩法层公共接口与现有测试契约。

## v0.7.0：页面与 UI 全面优化

- 首页、准备、HUD、背包、结算、图鉴、说明、暂停与退出确认统一视觉层级和状态表达。
- 主 CTA/稀有度文字对比度、弹窗焦点陷阱、HUD 可访问操作、设置开关与背包返回行为全面修复。
- 标准/大字、16:9/严格 2400×1080、运行时切换、安全区和动态 HUD 状态纳入门禁。

## v0.6.0：Design Review 全面修复

- 修复隐形碰撞、枪体重复、巨像贴地、返回栈和透明 overdraw。
- 玩家与机器人动作完整起止；8 枪特效分化并加入完整生命周期。
- UI 支持键盘焦点、可访问名称、大字模式和减少动画；对比度、字号、触控与选中状态全面提升。
- 建立正式 `DESIGN.md`、`SCREEN_SPEC.md`、`design.qa.yaml` 与统一 token。

## v0.5.1：地面手感、大字号 UI 与武器特效

- 移动加入渐进加速、快速减速和转向加速度，基础速度略降，减少漂浮感。
- UI 标签最小 18px、按钮最小 20px；HUD 与准备/满包/结算/图鉴面板全面放大。
- 8 把枪拥有独立枪口、拖尾与命中特效，弹道形状不再只换颜色。
- 新增脚下尘土、脚步声和完整长度弹道显示。

## v0.5.0：全面精修

- 修复物资高度、满包返回卡死、巨像追逐方向、隔墙爆炸/控制、敌人追墙发呆、命中率超过 100% 等 correctness 问题。
- 重做材质与光照语言，强化主角剪影、港口修补细节和 8 把枪的功能轮廓。
- 准备页改为渐进披露，当前武器独立展示；HUD 信息层级与次要字号提升。
- 加入 projectile 对象池、静态 MultiMesh 合批、颜色量化、脚步音效和追逐音乐强度过渡。
- 运行预算：1,072 网格节点、1,753 实例、53,016 tris、308 materials；两轮看图打磨与 15fps 录屏验收完成。

## v0.4.1：移动与动作连续性优化

- 参照萌兽峡谷加入 60Hz 固定模拟的渲染插值，玩家、豆豆、机器人和相机使用连续位置，低帧率不再整步跳动。
- 主循环先推进模拟再更新画面；俯视相机与玩家共用同一插值坐标，不增加二次平滑。
- 步态按实际位移推进，贴墙不原地跑步；停止时平滑收步，转身走最短角度。
- 冲刺拉伸、落地收招与开火后坐连续叠加；基础移动速度、斜向速度、自动瞄准和碰撞规则不变。
- 新增 15fps 位移连续性、相机同步、暂停/重开和贴墙动画回归。

## v0.4.0：五轮全量打磨

这一版不是单点修补，而是把同一款完整游戏连续打磨五遍；每一轮都覆盖代码、UI、人物、武器、背包、玩法、画面和验收。

### 代码与交互

- 修正纵向弹道表现：`box_between` 从旧侧视的绕 Z 旋转改为沿局部 Z 轴 `Basis.looking_at`，向上/下/斜向射击不再看起来横飞。
- 键盘 `W/↑` 与触屏统一为屏幕向上 = 地图 y−；新增键盘方向与弹道朝向回归。
- 背包换物按“价值/格”一次腾出足够格数，永不丢核心；换不下时禁用换包。
- 磁力钩改为要求视线、吸到脚边；声波改径向推开并按碰撞回退；满护盾修理包留地；“先放着”可回头再拾取。
- 双枪打空 5 秒后，港口无人机送来应急弹药，避免孩子陷入无枪可用。
- 存档先备份再替换，替换失败自动回滚；BoxMesh/QuadMesh 共享缓存，地板拼缝改用 MultiMesh。
- 工具数值、精英倍率、弹药与应急参数全部进入 JSON，并新增武器 DPS/备弹校验。

### UI 与流程

- 全站最小字号抬到 13px，HUD 关键信息 16–36px；16:9 与 20:9 均检查无重叠。
- 首页/准备/满包/结算/图鉴重做：目标卡、推荐配装、武器定位、主副武器对比、有效数据（含模块与弹匣）。
- 满包面板加入 6+2 格子条、当前背包/豆豆清单、物品描述、价值/格、换包方案与“换后格数”。
- 结算页：分数滚动、星级、评价、四格统计、图鉴 NEW、成功彩带、失败下一步。
- HUD 常驻 ①②③ 步骤：移动 → 找核心 → 返航；小地图在拿核心后画返航连线；巨像横幅 2 秒后收为紧凑条。
- 面板淡入/缩放转场；追逐低时间屏幕边缘脉冲；受击闪屏；暂停/说明/图鉴面板重新排版。

### 人物与场景

- 小泡头部减噪：去掉嘴/鼻/腮红小件，突出护目镜、围巾和泡泡罐；待机眨眼、冲刺 squash + 拖尾、开火后坐、受击闪盾。
- 四种机器人各自眉眼/嘴型；攻击前摇有警戒圈；精英敌人有金色光晕、金血条与双倍弹药。
- 原创回收巨像增加双眼、眉檐、格栅嘴、侧舷回收徽记；进画位置移到玩家左侧，不再被 HUD 压住。
- 五区地面语言：码头木板/绳圈/油漆线、阁楼木板/游戏垫、中庭石纹/圆形花坛/长椅、管廊金属板/地面管、回收塔冷色钢板/分拣带/警示线。
- 返航门与核心增加远距离光柱；拿核心后地面点亮返航箭头；核心拾取有金环仪式。
- 相机 31°、角色 1.12 倍、环境轻量色彩校正；软接触影与边缘光保留。

### 武器与背包

- 重绘 8 个武器图标：深描边、主色枪身、强调色枪口、统一叶片徽记；准备页可一眼区分。
- 武器面板显示弹匣条、低弹警示、换弹/蓄力进度、副武器名；命中盾牌飘出“被挡下”。
- 8 把枪均有独立弹道/音色/后坐；榴弹与电磁钉枪保留范围/穿透差异；靶场免费试射。
- 6 个模块 + 3 个工具都有明确数值；工具冷却显示剩余秒数。
- 图鉴未发现用问号剪影，发现后显示描述与 NEW；顶部显示收集进度条。

### 玩法

- 核心房新增西侧维修门：可从回收塔西侧直接回中庭，也可走原北门；返航箭头与最短路线同步。
- 首件物资移到出生点 2.4 米内；第一段遭遇与第一场战斗都落在前 60 秒。
- 巨像追逐 26 秒、18 台机器人、6+2 格背包按 20 局无头 bot 校准；巨像只做压力表现，不参与碰撞。
- 失败只保留普通物资；能量核心必须真正返航才算带回，豆豆也不能在失败时替玩家登记核心。
- 成功评价用星级与“满载而归/稳稳返航/安全返航”正向表达；失败文案说明下一步。

### 画面验证

- 15 张固定截图：首页、准备、行动、战斗、靶场、满包、成功、失败、追逐、图鉴、说明、暂停、返航、温室中庭、回收塔。
- Android x86_64 模拟器：触屏下拖进入阁楼、上拖回码头；开火弹匣 42→35；换枪到雷荚 L-5；demo 自动通关与护盾耗尽失败各走通一次。
- 模拟器约 15–17 fps（ARM 转译/软件渲染，仅基线）；arm64 真机待测。

## 已完成

- **完整闭环**：港口 → 准备/试射 → 2.5D 回收港探索 → 搜集与满包取舍 → 巨像追逐 → 返航门 → 结算/图鉴/重试。
- **8 把原创枪械**：露珠 P-1、蜂鸟 S-2、风雀 F-7、蒲公英 D-4、青鹭 M-6、雷荚 L-5、云鲸 G-8、穿云 R-3。每把有独立弹道、射速、扩散、射程、换弹、音色与低模外观。
- **简易改装**：3 个瞄具模块 + 3 个机件模块，每把枪各装 2 个；出发前任选 8 把中的 2 把，并带 1 件工具。
- **4 种机器人 + 精英**：罐罐、洒洒、盾盾、吊吊；被击败后散成彩色零件并消失，没有血液、死亡镜头或尸骸。
- **伙伴豆豆**：浮动跟随、自动泡泡网、能额外寄存 2 格物资；失败时优先保住普通物资。
- **儿童向操作**：子弹朝移动方向/最后朝向射击、宽命中、大按钮、二维摇杆、冲刺、自动换弹、弹尽自动切枪、应急弹药、失败不播放死亡画面。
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
- **目标**：到地图右下回收塔的最里间拿到能量核心，再回到左上码头返航门里站住 2 秒。
- **失败**：护盾耗尽、倒计时结束或被回收巨像追上；失败只保留普通物资，玩家背包/豆豆背包里的核心必须真正返航才算带回。

## 从源码构建 Android APK

要求：Godot 4.7.2、JDK 17、Android SDK build-tools 36、release keystore，以及 `tools/audio_gen.py` 所需的 Python 3 与 numpy。

```powershell
# 只在首次需要：重新合成原创音频
python tools\audio_gen.py

# release keystore 与密码放在已被 .gitignore 排除的
# keystore\puffport-release.keystore
# keystore.properties

# 一键：导入资产 → 全部门禁 → 导出签名 APK → 校验 → 根目录 Puffport-v<版本>.apk
powershell -ExecutionPolicy Bypass -File .\tools\build.ps1 -VersionCode 15
```

构建脚本只使用本地流程，**没有 GitHub Actions**。APK 固定命名为 `Puffport-v<version>.apk`，签名证书 `CN=Puffport`，包名 `com.sctale.puffport`。v0.9.0 使用 `-VersionCode 16`，版本号与 VersionCode 的映射只写在 `data/release.json`，脚本会拒绝漏传或倒退的版本号。

## 测试与门禁

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\build.ps1 -VersionCode 15 -GateOnly  # 19 道门禁 + 计数比对
godot --headless --path . --script res://tools/verify_numbers.gd   # VERIFY_OK 493
godot --headless --path . --script res://tests/sim_headless.gd     # SIM_OK 20/20
godot --headless --path . --script res://tests/survival_headless.gd # SURVIVE_OK 20/20
godot --headless --path . --script res://tests/weapons_headless.gd # WEAPONS_OK 8
godot --headless --path . --script res://tests/systems_headless.gd # SYSTEMS_OK 193
godot --headless --path . --script res://tests/save_migrate_headless.gd # SAVE_MIGRATE_OK 45
godot --headless --path . --script res://tests/flow_headless.gd    # FLOW_OK 61
godot --headless --path . --script res://tools/design_audit.gd     # DESIGN_OK 29
godot --headless --path . --script res://tools/layout_probe.gd     # LAYOUT_OK 1220
godot --headless --path . --script res://tools/accessibility_probe.gd # A11Y_OK 339
python tools\content_check.py                                     # CONTENT_OK 51
python tools\shot_check.py                                        # SHOT_OK 18 + sidecar
godot --headless --path . --script res://tools/art_report.gd      # ART_OK 22 + PERF_OK 1
```

自动化之外还必须验收：APK 签名 v2/v3、包名、versionCode/name、`arm64-v8a`、无 INTERNET 权限、横屏、首次冷启动与成功/失败一局。截图由 `tools/shots.ps1` 一条命令重建到 `docs/shots/`（不进入 Git），每张图旁有 `{version, git_head, seed, sha256, source_hash}` sidecar。

## 设计系统与无障碍

- 正式设计契约：`DESIGN.md`；页面与状态规范：`SCREEN_SPEC.md`；Design QA 配置：`design.qa.yaml`。
- 语义色、字号、间距、圆角、材质、动效与触控尺寸统一来自 `data/design_tokens.json`。
- 支持键盘焦点、可访问名称、大字模式与减少动画；设置随本地存档持久化。
- 构建前运行 `godot --headless --path . --script res://tools/design_audit.gd`，校验对比度、字号、触控、枪体与碰撞表现。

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
