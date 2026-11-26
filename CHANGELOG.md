# CHANGELOG

## [0.3.1] — 2026-11-26

移动方向与跟手手感修复。

### 修复

- 修正 2.5D 摇杆垂直方向：屏幕向上/`W`/`↑` = 地图 y-，向下/`S`/`↓` = 地图 y+；此前上下相反。
- 摇杆改为固定底座，方向始终从固定中心计算，不再把摇杆重置到触点。
- 摇杆加入 0.12 死区，超过后归一化为全速；斜向不会比直向更快。
- 俯视相机改为直接跟随玩家，移除二次平滑，消除角色与镜头之间的滑动滞后。
- 朝向拆分：移动且未开火时面向移动方向，开火/停住时面向自动瞄准目标；`dir` 继续供豆豆跟随。
- 开局把两台重装机器人移出出生点，保留一只远处教程敌人；新增开火提示，避免儿童开场被三台机器人围住。
- 失败结算区分 `shields` / `time` / `pursuit` 文案，护盾耗尽不再显示“风暴先到了”。

### 验证

- 门禁：`VERIFY_OK 425`、`SIM_OK 20/20`、`WEAPONS_OK 8`、`SYSTEMS_OK 19`、`FLOW_OK 25`、`CONTENT_OK 34`、`SHOT_OK 10`、`ART_OK 5`。
- 设备触屏实测：从固定摇杆向下拖，角色从旧码头进入西侧阁楼、核心距离从 55 m 变为 54 m；向上拖回到码头方向、距离回到 55 m，确认方向不再反转。
- APK：`com.sctale.puffport`，versionCode 4，versionName 0.3.1，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，
  无 INTERNET/ACCESS_NETWORK_STATE；41.24 MB，SHA-256 `c5a593c4bf08b73bc43bacb8273eb6deffe467591105329cec53d181ab91b200`。
- 真实 arm64 手机的触屏手感仍需下载者首轮测试；未标记为真机已验收。

## [0.3.0] — 2026-11-26

地图从横版侧视改为 2.5D 斜俯视；加入巨像追逐、物资稀有度和回收图鉴。

### 变更

- 关卡重做为 72×52 m 的 2.5D 斜俯视地图：旧码头、温室中庭、管线区、回收塔、西侧阁楼，房间/门洞/侧室/捷径可上下左右探索。
- 玩家改为二维摇杆移动与冲刺；移除跳跃/跳沟，墙体 AABB 阻挡移动与子弹，相机从后上方固定俯视跟随。
- HUD 新增常驻小地图、房间名与二维核心/返航门箭头；固定侧视 HUD 改为俯视布局。
- 拿到能量核心会唤醒原创回收巨像，40 秒追逐窗口；超时失败保留豆豆物资。巨像只做表现，不参与碰撞。
- 10 件物资加入普通/稀有/史诗/传说品级与颜色；稀有以上拾取有漂浮 3D 标签与追加音效。
- 新增回收图鉴：首页 0/10 入口、10 件物资网格、带回次数；存档 schema 升到 2 并兼容旧存档。
- 试射台重做为俯视训练房，近距靶子含罐罐/盾盾/吊吊/洒洒；新增 chase/collection 固定截图，共 10 张。
- 重新生成 README 预览与工坊素材；保留 8 把枪、模块、豆豆、失败保留和返航闭环。

### 验证

- `VERIFY_OK checks=420`、`SIM_OK runs=20`（二维 waypoint 自动通关）、`WEAPONS_OK 8`、`SYSTEMS_OK 19`、`FLOW_OK 24`、`CONTENT_OK 34`、`SHOT_OK 10`、`ART_OK 5`。
- APK：`com.sctale.puffport`，versionCode 3，versionName 0.3.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，
  无 INTERNET/ACCESS_NETWORK_STATE；40.94 MB，SHA-256 `ee5f8a1930e56be0a1e36505696401c28b645ad7ae58da3f6a8fffe256f68953`。
- 最终包 Android x86_64 模拟器：无按键自动通关 success，score 120、15 kills；约 10–21 fps（模拟器 ARM 转译，仅基线）。
- 真实 arm64 手机：待下载者首轮安装测试；未标记为真机已验收。

## [0.2.0] — 2026-11-26

立体关卡与角色/场景美术重置。

### 变更

- 主地面 0–242 m 连续无沟；新增 7 层高台与 9 段楼梯；`max_step_up=0.30`，小台阶自动迈上。
- 入口改为“先上 2 m 高台、再从右侧楼梯下地面”的纵向教学，不要求孩子跳跃。
- 能量核心移到 192 m 回收塔顶（y≈6.5），沿楼梯上下即可；HUD 核心箭头新增上下方向。
- 重做玩家小泡：收藏品头身比、分层夹克、护目镜、围巾、玻璃泡泡罐、头部侧转、落地压缩、跑动细节。
- 重做豆豆比例与 4 种机器人的配色/材质；扩大豆豆以提升可读性。
- 场景加入区域分色地面、空中温室塔、云团、远景浮岛与热气球；温室玻璃棚增加结构框与内部灯。
- 更新首页、准备/试射与 8 张固定截图；工坊展示素材同步。

### 验证

- `VERIFY_OK checks=275`、`SIM_OK runs=20`（全程无跳跃输入，20/20 success、20 kills）、
  `WEAPONS_OK 8`、`SYSTEMS_OK 13`、`FLOW_OK 21`、`CONTENT_OK 31`、`SHOT_OK 8`、`ART_OK 5`。
- APK：`com.sctale.puffport`，versionCode 2，versionName 0.2.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，
  无 INTERNET/ACCESS_NETWORK_STATE；40.89 MB，SHA-256 `e1775e4f7be25f3f2b45d3a301d395776178c3a30866bd6abd4e4aabe3c9215e`。
- Android x86_64 模拟器：最终包无跳跃自动通关 success，score 223，20 kills；约 20–24 fps（模拟器 ARM 转译，仅作基线）。
- 真实 arm64 手机：待下载者首轮安装测试；未标记为真机已验收。

## [0.1.0] — 2026-11-26

首个 Android 垂直切片。

### 新增

- 港口首页、准备/试射、240 米关卡、满包选择、成功/失败结算与重试。
- 8 把原创科幻枪械、6 个模块、主副武器、自动瞄准与自动换弹。
- 罐罐、洒洒、盾盾、吊吊四种机器人，可被击败并以彩色零件散开消失。
- 豆豆跟随、自动泡泡网、2 格寄存、失败保留规则。
- 能量核心目标、返航门驻留、4 分钟倒计时、路线分歧与 14 个物资点。
- 原创 low-poly 场景与角色、枪械图标、VFX、BGM 与 SFX。
- 本地存档、触屏/键盘输入、暂停与声音开关。
- headless 数值、20 局玩法、8 把武器、系统行为与 UI 流程回归。
- GitHub 开源与 SCTale 工坊发布资料。

### 验证

- `VERIFY_OK` / `SIM_OK` / `WEAPONS_OK` / `SYSTEMS_OK` / `FLOW_OK` / `CONTENT_OK` / `SHOT_OK` / `ART_OK`
- APK：`com.sctale.puffport`，versionCode 1，versionName 0.1.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET 权限。
- Android x86_64 模拟器：冷启动、首页、准备、试射、自动通关（success，score 214，约 26–34 fps）、结算。
- 真实 arm64 手机：待连接设备后补验（见 README / 发布说明）。

### 产物

- `Puffport-v0.1.0.apk`：40.74 MB
- SHA-256：`05d654997bfc11ca6eec0aab4968d8a7175487468c515fc04f6238dce11adfed`
