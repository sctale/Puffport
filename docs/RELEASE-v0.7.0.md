# 泡泡港回收队 v0.7.0

页面与 UI 全面优化：视觉层级、交互语义、焦点、设置、HUD 与响应式回归。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.7.0.apk`（42.07 MB）。
- **SHA-256**：`bc8f4d80c58e7d22bf4a65646d53738035b03148132ea8e744e4ae29ac628cc4`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.7.0

## 这一版改了什么

- 首页标题升级为 display 层级；玩法/图鉴/设置收敛为三个大入口，设置状态统一显示开/关。
- 准备页增加武器总数与下滑提示，武器卡和数值条按字号自适应，底栏始终固定。
- HUD 护盾增加“护盾 6/6”，空格增加静态斜线，冲刺冷却显示秒数，Toast 自动换行。
- 背包主按钮显示“换下 N 件，腾 N 格”，背包/豆豆摘要分行，返回等于先放着并继续。
- 结算统计改为 2×2 大卡，明确“剩余时间/带回种类”，失败副标题不再重复原因。
- 图鉴未发现卡去掉重复问号；三步玩法统一为探索/开路/返航；退出确认把继续本局设为主操作。
- 主 CTA 和稀有度文字按实际对比度取色；正文最小字号统一到 caption token。
- 弹窗加入焦点陷阱，关闭恢复原焦点；滚动区启用 follow_focus。
- HUD 六个动作增加真实可聚焦控件、可访问名称、描述和焦点环，触屏绘制保持不变。
- 动态按钮文字、禁用原因、展开状态和设置开关同步到可访问描述。
- `DESIGN_OK 29`、`LAYOUT_OK 532`（1280×720 与严格 2400×1080，标准/大字、运行时切换、HUD、安全区、焦点陷阱）。
- 18 屏普通/大字联系表、6 个动态 HUD 状态联系表已检查。
- 完整门禁：`VERIFY_OK 497`、`MOVEMENT_OK 22`、`MOVEMENT_VISUAL frames=7`、`SIM_OK 20/20`、`SYSTEMS_OK 107`、`WEAPONS_OK 8`、`FLOW_OK 48`、`CONTENT_OK 37`、`SHOT_OK 15`、`ART_OK 8`。
- APK：`com.sctale.puffport`，versionCode 12，versionName 0.7.0，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.07 MB，SHA-256 `bc8f4d80c58e7d22bf4a65646d53738035b03148132ea8e744e4ae29ac628cc4`。
- 真实 arm64/TalkBack 未验收。

## 说明

本文件由 CHANGELOG 的 0.7.0 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.7.0`。
