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
	sound_button = PuffUIParts.button("声音", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	sound_button.pressed.connect(func() -> void: sound_requested.emit())
	box.add_child(sound_button)
	motion_button = PuffUIParts.button("动效", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	motion_button.pressed.connect(func() -> void: motion_requested.emit())
	box.add_child(motion_button)
	text_button = PuffUIParts.button("大字", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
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
	if sound_button != null:
		sound_button.text = "声音" if sound_enabled else "✓静音"
		PuffTheme.sync_button_accessibility(sound_button, "声音已开启，按下关闭" if sound_enabled else "声音已关闭，按下开启")
	if motion_button != null:
		motion_button.text = "✓动效" if reduced_motion else "动效"
		PuffTheme.sync_button_accessibility(motion_button, "减少动画已开启，按下恢复动效" if reduced_motion else "减少动画已关闭，按下关闭脉冲、呼吸和闪烁")
	if text_button != null:
		text_button.text = "✓大字" if large_text else "大字"
		PuffTheme.sync_button_accessibility(text_button, "大字号已开启，按下恢复" if large_text else "大字号已关闭，按下放大文字")
