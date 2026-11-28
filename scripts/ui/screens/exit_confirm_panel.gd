class_name PuffExitConfirmPanel
extends PanelContainer

signal cancel_requested
signal confirm_requested

var loss_label: Label
var run_sim: PuffRunSim


func _ready() -> void:
	visible = false
	_build()


func _build() -> void:
	add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface").to_html(), "#E3CAAB", 1, 30, true, 0))
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 28, 20, 28, 20)
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	box.add_child(PuffUIParts.label("结束本局？", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	loss_label = PuffUIParts.label("结束会丢掉 0 件物资 · 本局 0 分。\n回港口只保留已登记的图鉴。", "body_sm", PuffDesignTokens.color("ink_soft").to_html())
	loss_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(loss_label)
	var cancel := PuffUIParts.button("继续本局", PuffDesignTokens.color("coral_action").to_html(), true, "button_md", 68)
	cancel.accessibility_name = "继续本局"
	cancel.accessibility_description = "首选操作：取消结束，回到暂停页"
	cancel.pressed.connect(func() -> void: cancel_requested.emit())
	box.add_child(cancel)
	var confirm := PuffUIParts.button("结束本局", PuffDesignTokens.color("danger").to_html(), false, "button_md", 68)
	confirm.accessibility_description = "危险操作：确认结束本局并返回港口，当前物资和分数不会保留"
	confirm.pressed.connect(func() -> void: confirm_requested.emit())
	box.add_child(confirm)


func set_run_data(value: PuffRunSim) -> void:
	run_sim = value
	_refresh_loss()


func _refresh_loss() -> void:
	if loss_label == null:
		return
	var count := 0
	var score := 0
	if run_sim != null:
		count = run_sim.inventory.items.size() + run_sim.partner_inventory.items.size()
		score = run_sim.inventory.total_value() + run_sim.partner_inventory.total_value()
		if run_sim.time_left > float(run_sim.tuning.get("score_fast_before", 30.0)):
			score += int(run_sim.tuning.get("score_bonus_fast", 10))
	loss_label.text = "结束会丢掉 %d 件物资 · 本局 %d 分。\n回港口只保留已登记的图鉴。" % [count, score]
