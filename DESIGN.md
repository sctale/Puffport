---
version: alpha
name: Puffport
description: 日光漂浮回收港的儿童向低模 2.5D 游戏设计系统；覆盖 UI、角色、场景、VFX、动效与无障碍。
colors:
  primary: "#2E7D7A"
  on-primary: "#FFF9E9"
  ink: "#173C3A"
  muted: "#365B57"
  canvas: "#FFF9E9"
  surface: "#FFF9E9"
  surface-elevated: "#FFFCF2"
  surface-mint: "#EAF7F1"
  surface-warm: "#FFF8E8"
  surface-soft: "#F4EAD6"
  mint: "#9EE7D6"
  coral-action: "#F28C7A"
  coral-text: "#A94738"
  on-action: "#173C3A"
  gold-action: "#FFD166"
  gold-text: "#7A5112"
  danger: "#A63D32"
  success: "#1F6F5F"
  warning: "#7A5112"
  hairline: "#D8C9AC"
  border-warm: "#E3CAA6"
  focus: "#FFD166"
typography:
  display-lg:
    fontFamily: "Noto Sans SC"
    fontSize: 56px
    fontWeight: 700
    lineHeight: 1.1
    letterSpacing: 0px
  heading-lg:
    fontFamily: "Noto Sans SC"
    fontSize: 40px
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: 0px
  heading-md:
    fontFamily: "Noto Sans SC"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: 0px
  body-lg:
    fontFamily: "Noto Sans SC"
    fontSize: 28px
    fontWeight: 400
    lineHeight: 1.4
    letterSpacing: 0px
  body-md:
    fontFamily: "Noto Sans SC"
    fontSize: 24px
    fontWeight: 400
    lineHeight: 1.4
    letterSpacing: 0px
  body-sm:
    fontFamily: "Noto Sans SC"
    fontSize: 22px
    fontWeight: 400
    lineHeight: 1.35
    letterSpacing: 0px
  caption:
    fontFamily: "Noto Sans SC"
    fontSize: 20px
    fontWeight: 400
    lineHeight: 1.3
    letterSpacing: 0px
  button-lg:
    fontFamily: "Noto Sans SC"
    fontSize: 30px
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: 0px
  button-md:
    fontFamily: "Noto Sans SC"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 1.2
    letterSpacing: 0px
  hud-lg:
    fontFamily: "Noto Sans SC"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: 0px
rounded:
  none: 0px
  xs: 8px
  sm: 12px
  md: 16px
  lg: 24px
  xl: 32px
  full: 999px
spacing:
  xxs: 4px
  xs: 8px
  sm: 12px
  md: 16px
  lg: 24px
  xl: 32px
  xxl: 48px
components:
  button-primary:
    backgroundColor: "{colors.coral-action}"
    textColor: "{colors.ink}"
    typography: "{typography.button-lg}"
    rounded: "{rounded.lg}"
    padding: "12px 24px"
    height: 68px
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.primary}"
    typography: "{typography.button-md}"
    rounded: "{rounded.lg}"
    padding: "10px 20px"
    height: 68px
  button-primary-disabled:
    backgroundColor: "{colors.hairline}"
    textColor: "{colors.muted}"
    typography: "{typography.button-md}"
    rounded: "{rounded.lg}"
    height: 68px
  card-weapon:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.body-md}"
    rounded: "{rounded.lg}"
    padding: "12px"
    width: 170px
    height: 176px
  dialog:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.body-md}"
    rounded: "{rounded.xl}"
    padding: "24px"
  hud-objective:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.canvas}"
    typography: "{typography.hud-lg}"
    rounded: "{rounded.md}"
    padding: "12px 18px"
    height: 68px
  badge-selected:
    backgroundColor: "{colors.mint}"
    textColor: "{colors.ink}"
    typography: "{typography.caption}"
    rounded: "{rounded.sm}"
    padding: "4px 8px"
  meter:
    backgroundColor: "{colors.hairline}"
    textColor: "{colors.ink}"
    typography: "{typography.caption}"
    rounded: "{rounded.xs}"
    height: 12px
  toast:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.canvas}"
    typography: "{typography.body-md}"
    rounded: "{rounded.md}"
    padding: "12px 20px"
---

## Overview

Puffport 是面向 8–12 岁儿童的原创低模 2.5D 搜集返航游戏。视觉必须同时满足：安全明亮、港口机械可读、动作清楚、手机远距离可读。设计母题来自回收港的吊机、货柜、管线、泡泡罐、围巾与返航门，不依赖通用霓虹科幻。

## Colors

- 奶油色 `{colors.canvas}` 是页面与亮场景基底。
- 薄荷 `{colors.mint}` 与深青 `{colors.primary}` 构成结构、伙伴、返航和可交互状态。
- 珊瑚 `{colors.coral-action}` 只用于动作与主 CTA；珊瑚文字使用更深的 `{colors.coral-text}`。
- 金色 `{colors.gold-action}` 表示能量、目标与焦点；金色文字使用 `{colors.gold-text}`。
- 深青 `{colors.ink}` 用于 HUD 与信息面板，保证高对比。
- 彩色不能作为唯一状态语义；必须同时使用文字、形状、图标或动画。

## Typography

- 只使用随包 Noto Sans SC；标题靠字重和字号分层，不增加第二字体。
- 设计分辨率最小正文为 24px，HUD 次要信息为 22px，按钮为 24–30px。
- 大字模式按 1.25 倍缩放；控件必须换行或扩展，不允许截断。
- 3D Label 使用同一语义层级，但像素尺寸单独登记，避免与 UI 字号混用。

## Layout

- 基准画布 1280×720，支持 16:9 与 20:9。
- 使用 4/8/12/16/24/32/48 间距阶梯；相关内容比无关内容更近。
- 首页首屏只保留一个主 CTA；准备页采用“武器库 → 当前枪 → 改装详情”的渐进披露。
- HUD 关键状态分布在四角，中央保留玩法平面；提示条不遮挡目标、小地图或角色。
- 机器人俯视剪影必须可区分，五官外凸并增加顶面识别层；巨像与玩家重叠时必须降低遮挡。

## Elevation & Depth

- 面板使用轻量阴影和细描边，不堆叠厚重渐变。
- 2D UI 阴影：`{colors.ink}`，透明度约 0.18，尺寸 8，Y 偏移 4。
- 3D 场景使用方向主光、薄荷补光、奶油轮廓光和接触影；主光开启 1024 阴影图，移动体保留统一方向的软接触影。
- 玩法相机约 40° 俯视，顶部保留 12–15% 视差远景；地面拼缝降权，结构主要由落影、色块与贴花表达。
- 透明玻璃使用背面剔除；返航门与温室限制透明壳层数量。

## Shapes

- 小元素 `{rounded.xs}`，卡片 `{rounded.lg}`，弹窗 `{rounded.xl}`，圆形按钮 `{rounded.full}`。
- 同一组件类型必须使用同一圆角和描边层级。

## Components

- `{components.button-primary}`：主 CTA；按压时位移 2px 并加深；焦点环使用 `{colors.focus}`。
- `{components.button-secondary}`：返回、设置、次要操作；禁用态不得捕获焦点。
- `{components.card-weapon}`：选中时显示“✓ 主/✓ 副”形状徽章，不能只靠边框颜色。
- `{components.dialog}`：打开时聚焦首个动作，关闭后恢复原焦点；返回键关闭最上层。
- 弹窗声明 `ROLE_DIALOG`、模态标记、无障碍名称与可聚焦控件路径；背景控件退出焦点链。
- 武器卡使用大图标、紧凑数值和明确主副徽章；模块/工具允许流式换行。
- `{components.hud-objective}`：目标、下一步和距离同卡显示；不与其他提示重叠。
- `{components.meter}`：轨道高度至少 12px，并显示数值或文字，不只靠颜色长度。
- `{components.toast}`：短句、单事件、不堆叠；关键提示同时提供静态形状。

## Do's and Don'ts

- Do：先保证儿童可读，再增加氛围细节。
- Do：所有交互控件可键盘聚焦，有可访问名称和可见焦点。
- Do：动作必须有起峰、峰值、收尾，不能瞬间跳姿态。
- Do：碰撞体、装饰和特效都服务空间可读性。
- Don't：用紫色/蓝色霓虹作为默认科幻语言。
- Don't：用低对比彩色文字传达稀有度、分数或选中状态。
- Don't：在页面文件里散落新颜色、字号、圆角或阴影。
- Don't：逐发无限创建节点/Tween；高频效果必须复用或限额。

## Responsive Behavior

- 20:9 设备保持中央玩法区域，HUD 四角靠安全区收缩。
- 触控热区设计宽度至少 68px，对应 2400×1080 / 420dpi 下约 48dp。
- 大字模式 1.25 倍；弹窗改为纵向滚动或缩短文案，不截断按钮。
- 准备页底栏、背包操作、说明关闭、结算返回等关键动作固定在滚动区外。
- 返回键、键盘焦点与触屏路径必须到达同一功能。

## UI Architecture

- `PuffAppUI` 只负责根画布、安全区、缩放、页面切换、弹窗栈、焦点与信号转发。
- 首页、准备、背包、结算、图鉴、说明、暂停、退出确认分别位于 `scripts/ui/screens/`，独立构建与刷新。
- `PuffUIParts` 集中 label、button、panel、margin、spacer、scroll 与 chip 构建，页面不得复制样式逻辑。
- `PuffRunHud` 保持独立表现层；玩法层只通过 `PuffAppUI` 公共信号与方法和 UI 交互。

## Known Gaps

- 真实 arm64、TalkBack、户外强光与 200% 系统字号仍需设备复核。
- 2D UI 与 3D 场景共享语义色，但 3D 受光照影响，允许登记后的材质色差。
- 碰撞坐标、地图几何和图标归一化属于领域数值，不做机械 token 化。
