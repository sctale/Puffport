# CHANGELOG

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
