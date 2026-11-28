# SPEC-0013 — UI 稳定基线模块化重构

状态：进行中
版本目标：0.7.1 / VersionCode 13
日期：2026-11-28

## 用户反馈

- v0.7.0 UI 完全坏掉，要求重构。
- 用户选择“回到 0.6.2 稳定版”作为推荐基线。

## 已完成的基线恢复

- `scripts/ui/app_ui.gd`、`run_hud.gd`、`theme.gd`、`meter.gd`、`weapon_card.gd`、`scripts/main.gd` 已恢复到 v0.6.2 结构。
- 保留当前语义 token 与主 CTA/稀有度对比度修复。
- 基线回归：`DESIGN_OK 29`、`LAYOUT_OK 394`（1280×720 与 2400×1080，标准/大字）、`FLOW_OK 48`。

## 目标

- 在 v0.6.2 稳定视觉与布局上做架构重构，不继续叠加未经验证的视觉改版。
- 将 `PuffAppUI` 从近 1800 行的页面组装文件拆成独立屏幕组件。
- 保留 `main.gd`、测试和外部脚本使用的公共字段/方法，避免玩法层感知 UI 重构。
- 统一面板、按钮、滚动、焦点、返回栈和动态状态行为，消除页面级复制。
- 重构后逐屏达到 v0.6.2 基线外观，并保留已修复的对比度与无障碍契约。

## 架构边界

### `PuffAppUI`（编排层）

- 负责根画布、安全区、等比缩放、主题刷新。
- 负责创建/持有屏幕组件、转发信号、显示/隐藏页面。
- 负责弹窗栈、背景焦点禁用、关闭恢复和系统返回。
- 不再包含各页面的具体构建代码。

### 独立屏幕组件

- `PuffHomeScreen`：首页、最佳成绩、设置按钮。
- `PuffPrepScreen`：武器库、主副槽、模块、工具、试射/出发。
- `PuffBagPanel`：满包选择与背包摘要。
- `PuffResultPanel`：成功/失败结算。
- `PuffCollectionPanel`：回收图鉴。
- `PuffInfoPanel`：三步玩法与操作说明。
- `PuffPausePanel`：暂停与设置。
- `PuffExitConfirmPanel`：退出确认。
- `PuffRunHud`：保持独立，只做接口与共享样式对齐，不恢复 v0.7.0 的可疑视觉层。

### 共享 UI 基础

- `PuffUIParts`：label、button、panel、margin、spacer、scroll、chip 等静态构建 helper。
- 页面组件只组合 helper 与业务数据，不复制样式逻辑。
- 所有数值来自 `data/design_tokens.json`。

## 兼容契约

- 保留 `PuffAppUI` 现有 public 字段别名：`home_screen`、`prep_screen`、`run_hud`、`overlay_host`、`design_root`、`home_primary_button`、`home_motion_button`、`home_text_button`、`home_collection_button`、`prep_cards`、`prep_module_buttons`、`prep_tool_buttons`、`prep_details_box`、`prep_details_button`、`current_loadout`、`pause_panel`、`bag_panel`、`result_panel`、`collection_panel`、`collection_grid`。
- 保留现有信号与 `main.gd` 调用方法。
- 测试通过公共接口验证，不直接依赖页面内部布局。

## 实施顺序

1. [x] 建立 `PuffUIParts` 共享 helper。
2. [x] 提取首页组件并接入 `PuffAppUI`。
3. [x] 提取准备页组件并接入。
4. [x] 提取背包/结算/图鉴/说明组件。
5. [x] 提取暂停/退出确认组件。
6. [x] 将弹窗栈与焦点管理集中到编排层。
7. [x] 恢复 `PuffRunHud` 的 v0.6.2 视觉，只保留共享 token 与安全修复。
8. [x] 更新设计/屏幕规范与 `design.qa.yaml`。
9. [x] 扩展布局与流程探针，覆盖所有组件和公共接口。

## 验收

- 重构后各页与 v0.6.2 基线截图一致，除非属于明确记录的对比度/文案修复。
- `PuffAppUI` 不再包含 `_build_home/_build_prep/_build_*_panel` 等页面实现。
- 每个屏幕组件可独立实例化、刷新、显示/隐藏。
- 所有现有 `FLOW_OK` 路径保持通过。
- 标准/大字、16:9/2400×1080、非零安全区、焦点与返回栈通过。
- 无脚本错误、无 ObjectDB/资源泄漏。
- APK 0.7.1 / versionCode 13 验签通过并发布。

## 非目标

- 不重新设计视觉风格，不修改玩法、武器数值、背包规则和返航规则。
- 不引入第三方 UI 库、新字体、联网、广告或内购。
- 不为了让测试通过而隐藏内容或降低验收。

## 验证记录

- `PuffAppUI` 已移除全部页面 `_build_*` 实现，仅保留编排、弹窗、焦点、信号与结果彩带。
- 新增 8 个屏幕组件与 `PuffUIParts`；`main.gd` 公共信号/方法和测试别名保持不变。
- 17 屏普通/大字截图已重拍，与 v0.6.2 基线结构一致；背包仅保留决策文案与对比度修复。
- `LAYOUT_OK 810`（1280×720 与 2400×1080，标准/大字、焦点陷阱）、`FLOW_OK 48`、`DESIGN_OK 29`、`SYSTEMS_OK 107`、`WEAPONS_OK 8`、`CONTENT_OK 46`、`SHOT_OK 15`、`ART_OK 8`。
- APK 实测：`com.sctale.puffport` / 0.7.1 / versionCode 13 / `arm64-v8a`；v2/v3 签名，证书 `CN=Puffport`，zipalign 通过，横屏，无 INTERNET/ACCESS_NETWORK_STATE。
- APK 大小 42.08 MB，SHA-256 `652986dce3ba4df2436da22030ec14ae3911367d7aa4834ea2dfc5e993f1d7ed`。
- 提交 `68194ce` 已推送，GitHub Release `v0.7.1` 资产摘要一致，工坊线上 `site-data.js` 已核验为 0.7.1，两条加速节点 6/6 可用；真实 arm64/TalkBack 仍未验收。
