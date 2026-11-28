class_name PuffExitConfirmPanel
extends PanelContainer

signal cancel_requested
signal confirm_requested


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 28, 24, 28, 24)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	box.add_child(PuffUIParts.label("结束本局？", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	box.add_child(PuffUIParts.label("当前进度不会保存。", "body_sm", PuffDesignTokens.color("ink_soft").to_html()))
	box.add_child(PuffUIParts.spacer(8))
	var cancel := PuffUIParts.button("继续本局", PuffDesignTokens.color("primary").to_html(), false, "button_md", 68)
	cancel.accessibility_description = "取消结束，回到暂停页"
	cancel.pressed.connect(func() -> void: cancel_requested.emit())
	box.add_child(cancel)
	var confirm := PuffUIParts.button("结束", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	confirm.accessibility_description = "确认结束本局并返回港口"
	confirm.pressed.connect(func() -> void: confirm_requested.emit())
	box.add_child(confirm)
