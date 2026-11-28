# Puffport UI 文案契约（SPEC-0015 A3）

本文件是 `tools/ui_text_gate.gd` 的比对源。每行 `键名 | 正则` 为必须可见的文案；动态数字用 `[0-9]+` 表示。

```text
app_title | 泡泡港回收队
info_title | 三步玩法
step_explore | 探索
step_clear | 开路
step_return | 返航
home_mission | 目标：拿到能量核心，回左上码头。
setting_sound_on | 声音：开 ●
setting_sound_off | 声音：关 ○
setting_motion_on | 减少动画：开 ●
setting_motion_off | 减少动画：关 ○
setting_text_on | 大字模式：开 ●
setting_text_off | 大字模式：关 ○
exit_loss | 结束会丢掉 [0-9]+ 件物资 · 本局 [0-9]+ 分。
exit_keep | 回港口只保留已登记的图鉴。
exit_continue | 继续本局
exit_confirm | 结束本局
prep_title | 选择武器
prep_scroll_hint | ↓ 滑动查看
result_items | 带回清单
hud_objective_core | 目标 · 找到能量核心
hud_objective_gate | 目标 · 返航门
hud_gate_interrupted | 被撞开了，重新站好
hud_magazine | 弹匣
hud_reserve | 备用
hud_low_ammo | 弹药不足
hud_shields | 护盾 [0-9]+/[0-9]+
```

## 禁止文案

- `✓静音`、`✓动效`、`✓大字`：三种打勾语义曾发生反转。
- `弹少`：统一为“弹药不足”。
- `三步玩`：统一为“三步玩法”。
- HUD 目标中的 `①②③`：玩法步骤与当前目标必须属于不同语义体系。

## 导出

门禁将首页、准备、玩法、HUD、暂停、结束确认、结果、图鉴的可见 Label/Button/RichTextLabel 文案导出到 `user://ui_text_export.json`，并输出 `UI_TEXT_OK visible=N contract=M raw_font=0`。HUD 为自绘文案，另从 `run_hud.gd` 源码提取字面量参与比对。
