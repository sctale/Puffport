class_name PuffUIParts
extends RefCounted

# UI 组件共享构建器：页面只负责组合与业务状态，不再复制样式代码。


static func label(text: String, size_role: Variant = "body_md", ink: String = "", bold: bool = false) -> Label:
	return PuffTheme.make_label(text, size_role, ink, bold)


static func button(text: String, accent: String = "", filled: bool = true, size_role: Variant = "button_md", min_height: float = -1.0) -> Button:
	return PuffTheme.make_button(text, accent, filled, size_role, min_height)


static func margin(container: MarginContainer, left: int, top: int, right: int, bottom: int) -> void:
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)


static func spacer(height: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	return node


static func expander() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


static func h_expander() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func full_screen() -> Control:
	var control := Control.new()
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


static func scroll(horizontal: bool = false) -> ScrollContainer:
	var node := ScrollContainer.new()
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if horizontal else ScrollContainer.SCROLL_MODE_DISABLED
	node.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	node.follow_focus = true
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


static func panel_style(bg: String, border: String = "", border_width: int = 0, radius: int = 16, shadow: bool = false, padding: int = 0) -> StyleBoxFlat:
	return PuffTheme.stylebox(bg, border, border_width, radius, shadow, padding)


static func setting_button(name_text: String, enabled: bool, action: String) -> Button:
	var button := PuffUIParts.button("%s：%s %s" % [name_text, "开" if enabled else "关", "●" if enabled else "○"], PuffDesignTokens.color("success").to_html() if enabled else PuffDesignTokens.color("border").to_html(), false, "button_sm", 68)
	var normal := button.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	normal.bg_color = PuffDesignTokens.color("surface_mint") if enabled else PuffDesignTokens.color("surface")
	normal.border_color = PuffDesignTokens.color("success") if enabled else PuffDesignTokens.color("border")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_color_override("font_color", PuffDesignTokens.color("success") if enabled else PuffDesignTokens.color("ink_soft"))
	button.accessibility_name = "%s：%s" % [name_text, "开" if enabled else "关"]
	button.accessibility_description = "%s，按下%s" % [button.accessibility_name, "关闭" if enabled else "开启"]
	button.set_meta("setting_action", action)
	return button


static func chip(text: String, bg: String, ink: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	var box := panel_style(bg, "", 0, PuffDesignTokens.radius("full", 999), false, 0)
	box.content_margin_left = int(PuffDesignTokens.spacing("sm", 12))
	box.content_margin_right = int(PuffDesignTokens.spacing("sm", 12))
	box.content_margin_top = int(PuffDesignTokens.spacing("xxs", 4))
	box.content_margin_bottom = int(PuffDesignTokens.spacing("xxs", 4))
	panel.add_theme_stylebox_override("panel", box)
	panel.add_child(label(text, "caption", ink, true))
	return panel
