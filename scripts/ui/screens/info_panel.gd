class_name PuffInfoPanel
extends PanelContainer

signal close_requested


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style("#FFF8E8", "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 30, 24, 30, 24)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)
	var scroll := PuffUIParts.scroll()
	layout.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	box.add_child(PuffUIParts.label("三步玩法", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	box.add_child(PuffUIParts.label("搜集、取舍，再平安返航。", "body_sm", PuffDesignTokens.color("ink_soft").to_html()))
	box.add_child(PuffUIParts.spacer(4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(_step("1", "探索", "靠近发光物资自动拾取。背包 6 格，豆豆 2 格。", PuffDesignTokens.color("surface").to_html()))
	row.add_child(_step("2", "开路", "选 2 把枪。前方 30° 扇形内自动锁定最近机器人；按住开火拖动可单独瞄准。盾牌只挡正面，绕侧或声波推/云鲸破盾。", PuffDesignTokens.color("surface_mint").to_html()))
	row.add_child(_step("3", "返航", "找到核心后沿箭头回返航门，站 2 秒。", PuffDesignTokens.color("surface").to_html()))
	box.add_child(PuffUIParts.spacer(4))
	var controls := PuffUIParts.label("触屏：左摇杆移动，右侧开火（前方 30° 自动锁定，按住拖动可手动瞄准）、冲刺、换枪、工具。\n键盘：WASD/方向键移动，空格冲刺，J 开火，Q 换枪，E 工具，R 换弹，Esc 暂停。", "caption", PuffDesignTokens.color("ink_soft").to_html())
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(controls)
	var version := str(ProjectSettings.get_setting("application/config/version", "0.0.1"))
	box.add_child(PuffUIParts.label("v%s · MIT / CC BY 4.0 · 原创美术与音频" % version, "caption", PuffDesignTokens.color("ink_soft").to_html()))
	box.add_child(PuffUIParts.expander())
	var close := PuffUIParts.button("知道了", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	close.accessibility_description = "关闭玩法说明"
	close.pressed.connect(func() -> void: close_requested.emit())
	layout.add_child(close)


func _step(number: String, title: String, body: String, bg: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", PuffUIParts.panel_style(bg, "#E3D2B5", 1, 18))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 16, 14, 16, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	box.add_child(PuffUIParts.label(number, "heading_md", PuffDesignTokens.color("coral_text").to_html(), true))
	box.add_child(PuffUIParts.label(title, "body_md", PuffDesignTokens.color("ink").to_html(), true))
	var body_label := PuffUIParts.label(body, "body_sm", PuffDesignTokens.color("ink_soft").to_html())
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.custom_minimum_size = Vector2(0, 84)
	box.add_child(body_label)
	return panel
