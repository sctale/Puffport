# 泡泡港回收队 v0.7.1

UI 稳定基线模块化重构：恢复 v0.6.2 页面结构，拆分独立屏幕组件。

## 下载

- **平台**：Android 7+，`arm64-v8a`。
- **安装包**：`Puffport-v0.7.1.apk`（42.08 MB）。
- **SHA-256**：`652986dce3ba4df2436da22030ec14ae3911367d7aa4834ea2dfc5e993f1d7ed`
- GitHub Releases：https://github.com/sctale/Puffport/releases/tag/v0.7.1

## 这一版改了什么

- `PuffAppUI` 从近 1800 行页面组装文件收敛为编排层，只负责根画布、缩放、页面切换、弹窗栈、焦点和信号转发。
- 首页、准备、背包、结算、图鉴、说明、暂停、退出确认拆为 `scripts/ui/screens/` 独立组件。
- 新增 `PuffUIParts` 共享构建器，统一按钮、面板、边距、滚动、chip 和文本样式。
- 保留 `main.gd` 与测试使用的公共字段/方法别名，玩法层无需感知 UI 重构。
- `PuffRunHud` 恢复 v0.6.2 稳定视觉，不保留 v0.7.0 的可疑视觉层。
- 主 CTA 与稀有度文字对比度修复。
- 弹窗焦点陷阱、关闭恢复、滚动 follow_focus。
- 背包动态可访问名称与“腾出格数”决策文案。
- 重构后 17 屏普通/大字联系表与 v0.6.2 基线一致。
- `LAYOUT_OK 810`（1280×720 与 2400×1080，标准/大字、焦点陷阱）。
- `FLOW_OK 48`、`DESIGN_OK 29`、`SYSTEMS_OK 107`、`WEAPONS_OK 8`、`CONTENT_OK 46`、`SHOT_OK 15`、`ART_OK 8`。
- APK：`com.sctale.puffport`，versionCode 13，versionName 0.7.1，`arm64-v8a`，v2/v3 签名，证书 `CN=Puffport`，无 INTERNET/ACCESS_NETWORK_STATE；42.08 MB，SHA-256 `652986dce3ba4df2436da22030ec14ae3911367d7aa4834ea2dfc5e993f1d7ed`。
- 真实 arm64/TalkBack 未验收。

## 说明

本文件由 CHANGELOG 的 0.7.1 条目整理，详细验证记录见 `CHANGELOG.md` 与对应本地 tag `v0.7.1`。
