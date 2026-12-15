class_name PuffHomeScreen
extends Control

signal start_requested
signal info_requested
signal collection_requested
signal sound_requested
signal motion_requested
signal text_requested

var primary_button: Button
var collection_button: Button
var sound_button: Button
var motion_button: Button
var text_button: Button
var best_label: Label
var runs_label: Label
var home_panel: PanelContainer
var home_scroll: ScrollContainer
var home_scroll_hint: Label


func _ready() -> void:
	name = "Home"
	size = Vector2(1280, 720)
	_build()


func _build() -> void:
	var panel := PanelContainer.new()
	home_panel = panel
	panel.position = Vector2(44, 20)
	panel.custom_minimum_size = Vector2(636, 680)
	panel.size = Vector2(636, 680)
	panel.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface").to_html(), 0.945, PuffDesignTokens.color("border").to_html(), 1, PuffDesignTokens.radius("xl", 32), true))
	add_child(panel)
	var margin := MarginContainer.new()
	PuffUIParts.margin(margin, 28, 20, 28, 20)
	panel.add_child(margin)
	var scroll := PuffUIParts.scroll()
	home_scroll = scroll
	margin.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 10)
	box.add_child(brand)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(44, 44)
	icon.texture = load("res://assets/icons/app_icon.svg") as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(icon)
	var brand_text := PuffUIParts.label("原创企划 · 8–12 岁", "caption", PuffDesignTokens.color("ink_soft").to_html(), true)
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.add_child(brand_text)
	brand.add_child(PuffUIParts.h_expander())
	brand.add_child(PuffUIParts.chip("无内购", PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("success").to_html()))

	box.add_child(PuffUIParts.spacer(4))
	box.add_child(PuffUIParts.label("泡泡港回收队", "heading_md", PuffDesignTokens.color("ink").to_html(), true))
	var subtitle := PuffUIParts.label("带上豆豆，拿核心，赶在巨像醒来前返航。", "body_sm", PuffDesignTokens.color("ink_soft").to_html())
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(540, 32)
	box.add_child(subtitle)

	box.add_child(PuffUIParts.spacer(4))
	var mission := PanelContainer.new()
	mission.add_theme_stylebox_override("panel", PuffUIParts.panel_style(PuffDesignTokens.color("surface_mint").to_html(), PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("md", 16)))
	box.add_child(mission)
	var mission_margin := MarginContainer.new()
	PuffUIParts.margin(mission_margin, 12, 8, 12, 8)
	mission.add_child(mission_margin)
	var mission_label := PuffUIParts.label("目标：拿到能量核心，回码头。", "caption", PuffDesignTokens.color("success").to_html(), true)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_margin.add_child(mission_label)
	box.add_child(PuffUIParts.spacer(4))
	primary_button = PuffUIParts.button("开始回收", PuffDesignTokens.color("coral_action").to_html(), true, "button_lg", 68)
	primary_button.pressed.connect(func() -> void: start_requested.emit())
	box.add_child(primary_button)
	var secondary := HBoxContainer.new()
	secondary.add_theme_constant_override("separation", 8)
	box.add_child(secondary)
	var info_button := PuffUIParts.button("玩法", PuffDesignTokens.color("primary").to_html(), false, "button_sm", 68)
	info_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_button.accessibility_description = "打开三步玩法与操作说明"
	info_button.pressed.connect(func() -> void: info_requested.emit())
	secondary.add_child(info_button)
	collection_button = PuffUIParts.button("图鉴", PuffDesignTokens.color("mint").to_html(), false, "button_sm", 68)
	collection_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	collection_button.pressed.connect(func() -> void: collection_requested.emit())
	secondary.add_child(collection_button)
	var settings := GridContainer.new()
	settings.columns = 3
	settings.add_theme_constant_override("h_separation", 8)
	settings.add_theme_constant_override("v_separation", 8)
	box.add_child(settings)
	sound_button = PuffUIParts.setting_button("声音", true, "声音")
	sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_button.pressed.connect(func() -> void: sound_requested.emit())
	settings.add_child(sound_button)
	motion_button = PuffUIParts.setting_button("减少动画", false, "减少动画")
	motion_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	motion_button.pressed.connect(func() -> void: motion_requested.emit())
	settings.add_child(motion_button)
	text_button = PuffUIParts.setting_button("大字模式", false, "大字模式")
	text_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_button.pressed.connect(func() -> void: text_requested.emit())
	settings.add_child(text_button)
	box.add_child(PuffUIParts.expander())

	var best_card := PanelContainer.new()
	best_card.add_theme_stylebox_override("panel", _translucent_style(PuffDesignTokens.color("surface_mint").to_html(), 1.0, PuffDesignTokens.color("border_strong").to_html(), 1, PuffDesignTokens.radius("lg", 24), false))
	box.add_child(best_card)
	var best_margin := MarginContainer.new()
	PuffUIParts.margin(best_margin, 16, 10, 16, 10)
	best_card.add_child(best_margin)
	var best_box := VBoxContainer.new()
	best_box.add_theme_constant_override("separation", 2)
	best_margin.add_child(best_box)
	best_box.add_child(PuffUIParts.label("本机最佳", "caption", PuffDesignTokens.color("ink_soft").to_html(), true))
	best_label = PuffUIParts.label("0 分", "heading_md", PuffDesignTokens.color("success").to_html(), true)
	best_box.add_child(best_label)
	runs_label = PuffUIParts.label("还没有出发记录", "caption", PuffDesignTokens.color("ink_soft").to_html())
	best_box.add_child(runs_label)
	home_scroll_hint = PuffUIParts.label("↓ 设置与最佳在下方", "caption", PuffDesignTokens.color("primary").to_html(), true)
	home_scroll_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_scroll_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_scroll_hint.visible = false
	add_child(home_scroll_hint)
	home_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _update_home_scroll_hint())

func _update_home_scroll_hint() -> void:
	if home_scroll == null or home_scroll_hint == null:
		return
	var bar := home_scroll.get_v_scroll_bar()
	var has_overflow := bar.max_value > bar.min_value + 1.0
	var at_bottom := home_scroll.scroll_vertical >= int(bar.max_value - home_scroll.size.y) - 4
	home_scroll_hint.visible = has_overflow and not at_bottom
	var panel_width := home_panel.size.x if home_panel != null else 636.0
	home_scroll_hint.position = Vector2(44.0 + (panel_width - 260.0) * 0.5, 20.0 + 680.0 - 34.0)


func apply_stage_width(stage_width: float) -> void:
	# 宽屏只加宽左侧卡片，右侧留给港口场景；16:9 保持 636。
	if home_panel == null:
		return
	size = Vector2(stage_width, 720.0)
	var width := clampf(stage_width * 0.42, 636.0, 760.0)
	home_panel.custom_minimum_size.x = width
	home_panel.size.x = width
	if home_scroll_hint != null:
		home_scroll_hint.position = Vector2(44.0 + (width - 260.0) * 0.5, 20.0 + 680.0 - 34.0)
	call_deferred("_update_home_scroll_hint")


func set_data(data: Dictionary) -> void:
	if best_label == null:
		return
	var best := int(data.get("best_score", 0))
	var runs := int(data.get("runs", 0))
	var successes := int(data.get("successes", 0))
	best_label.text = "%d 分" % best
	runs_label.text = "成功返航 %d 次 · 共出发 %d 次" % [successes, runs] if runs > 0 else "还没有出发记录"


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


func _translucent_style(hex: String, alpha: float, border: String = "", border_width: int = 1, radius: int = 28, shadow: bool = true) -> StyleBoxFlat:
	var box := PuffUIParts.panel_style(hex, border, border_width, radius, shadow, 0)
	box.bg_color.a = alpha
	return box
