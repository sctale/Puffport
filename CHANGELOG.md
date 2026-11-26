# CHANGELOG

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
