class_name PuffPausePanel
extends PanelContainer

signal resume_requested
signal home_requested
signal sound_requested
signal motion_requested
signal text_requested

var sound_button: Button
var motion_button: Button
var text_button: Button


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 24, 16, 24, 16)
	add_child(margin)
	var scroll := PuffUIParts.scroll()
	margin.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)
	box.add_child(PuffUIParts.label("已暂停", "heading_lg", PuffDesignTokens.color("ink").to_html(), true))
	box.add_child(PuffUIParts.label("时间已停止。", "body_sm", PuffDesignTokens.color("ink_soft").to_html()))
	var resume := PuffUIParts.button("继续", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	resume.accessibility_description = "继续当前回收行动"
	resume.pressed.connect(func() -> void: resume_requested.emit())
	box.add_child(resume)
	sound_button = PuffUIParts.setting_button("声音", true, "声音")
	sound_button.pressed.connect(func() -> void: sound_requested.emit())
	box.add_child(sound_button)
	motion_button = PuffUIParts.setting_button("减少动画", false, "减少动画")
	motion_button.pressed.connect(func() -> void: motion_requested.emit())
	box.add_child(motion_button)
	text_button = PuffUIParts.setting_button("大字模式", false, "大字模式")
	text_button.pressed.connect(func() -> void: text_requested.emit())
	box.add_child(text_button)
	var home := PuffUIParts.button("回港口", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	home.accessibility_description = "打开结束本局确认"
	home.pressed.connect(func() -> void: home_requested.emit())
	box.add_child(home)
	box.add_child(PuffUIParts.expander())
	var hint := PuffUIParts.label("返回键继续；结束本局需确认。", "caption", PuffDesignTokens.color("ink_soft").to_html())
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func refresh_settings(sound_enabled: bool, reduced_motion: bool, large_text: bool) -> void:
	_refresh_setting(sound_button, "声音", sound_enabled)
	_refresh_setting(motion_button, "减少动画", reduced_motion)
	_refresh_setting(text_button, "大字模式", large_text)


func _refresh_setting(button: Button, name_text: String, value: bool) -> void:
	if button == null:
		return
	button.text = "%s：%s %s" % [name_text, "开" if value else "关", "●" if value else "○"]
	button.accessibility_name = "%s：%s" % [name_text, "开" if value else "关"]
	button.accessibility_description = "%s，按下%s" % [button.accessibility_name, "关闭" if value else "开启"]
	var normal := button.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	normal.bg_color = PuffDesignTokens.color("surface_mint") if value else PuffDesignTokens.color("surface")
	normal.border_color = PuffDesignTokens.color("success") if value else PuffDesignTokens.color("border")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_color_override("font_color", PuffDesignTokens.color("success") if value else PuffDesignTokens.color("ink_soft"))
