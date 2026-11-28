extends SceneTree

# 设计契约与视觉正确性门禁：token 对比度、字号、触控、文档、枪体与碰撞表现。


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var checks := 0
	var failures := 0
	for path in ["res://DESIGN.md", "res://SCREEN_SPEC.md", "res://design.qa.yaml", "res://data/design_tokens.json"]:
		checks += 1
		if not FileAccess.file_exists(path):
			failures += 1
			push_error("DESIGN missing %s" % path)
	var tokens := PuffDesignTokens.data()
	var colors: Dictionary = tokens.get("colors", {})
	var contrast_pairs := [
		["ink", "canvas", 4.5],
		["ink_soft", "canvas", 4.5],
		["coral_text", "canvas", 4.5],
		["gold_text", "canvas", 4.5],
		["on_primary", "primary", 4.5],
		["focus", "ink", 3.0]
	]
	for pair in contrast_pairs:
		var a := str(colors.get(pair[0], ""))
		var b := str(colors.get(pair[1], ""))
		var ratio := _contrast(Color.from_string(a, Color.BLACK), Color.from_string(b, Color.WHITE))
		checks += 1
		if ratio < float(pair[2]):
			failures += 1
			push_error("DESIGN contrast %s/%s %.2f < %.2f" % [a, b, ratio, float(pair[2])])
	checks += 1
	if PuffDesignTokens.font_size("body_md") < 24 or PuffDesignTokens.font_size("body_sm") < 22:
		failures += 1
		push_error("DESIGN body type scale too small")
	checks += 1
	if PuffDesignTokens.font_size("button_md") < 24:
		failures += 1
		push_error("DESIGN button type scale too small")
	checks += 1
	if PuffDesignTokens.font_size("caption") < 20:
		failures += 1
		push_error("DESIGN caption type scale too small")
	checks += 1
	if PuffDesignTokens.touch_min() < 68.0:
		failures += 1
		push_error("DESIGN touch target too small")
	var sample_button := PuffTheme.make_button("测试")
	checks += 1
	if sample_button.focus_mode == Control.FOCUS_NONE or sample_button.accessibility_name.is_empty() or sample_button.custom_minimum_size.y < PuffDesignTokens.touch_min():
		failures += 1
		push_error("DESIGN button accessibility contract failed")
	sample_button.free()
	var action_button := PuffTheme.make_button("开始", PuffDesignTokens.color("coral_action").to_html(), true, "button_lg")
	var action_bg: Color = action_button.get_theme_stylebox("normal").bg_color
	var action_ink: Color = action_button.get_theme_color("font_color")
	checks += 1
	if _contrast(action_ink, action_bg) < 3.0:
		failures += 1
		push_error("DESIGN primary CTA contrast %.2f < 3.0" % _contrast(action_ink, action_bg))
	action_button.free()
	for item in PuffData.items_doc().get("items", []):
		var rarity_hex := str(item.get("rarity_color", "#E4D3B8"))
		var rarity_ink := PuffTheme.accessible_ink(rarity_hex, PuffDesignTokens.color("surface"), 4.5)
		var ratio := _contrast(PuffTheme.color(rarity_ink), PuffDesignTokens.color("surface"))
		checks += 1
		if ratio < 4.5:
			failures += 1
			push_error("DESIGN rarity contrast %s %.2f < 4.5" % [str(item.get("id", "")), ratio])
	var normal_size := PuffTheme.font_size("body_md")
	PuffAccessibility.large_text = true
	var large_size := PuffTheme.font_size("body_md")
	PuffAccessibility.large_text = false
	checks += 1
	if large_size <= normal_size:
		failures += 1
		push_error("DESIGN large text mode does not scale typography")

	var gun := PuffWeaponVisual.new()
	root.add_child(gun)
	gun.setup(PuffData.weapons()["pistol"])
	var first_count := _mesh_count(gun)
	gun.setup(PuffData.weapons()["pistol"])
	var second_count := _mesh_count(gun)
	checks += 1
	if first_count == 0 or first_count != second_count or gun.muzzle == null:
		failures += 1
		push_error("DESIGN weapon setup duplicates or loses parts")
	gun.queue_free()

	var map_root := Node3D.new()
	root.add_child(map_root)
	var level := PuffData.level("level_01")
	PuffTopdownMap.build(map_root, level, null)
	var expected := 0
	for wall in level.get("walls", []):
		if str(wall.get("kind", "")) == "blocker":
			expected += 1
	checks += 1
	if PuffTopdownMap.blocker_visual_count != expected:
		failures += 1
		push_error("DESIGN blocker visuals mismatch")
	map_root.queue_free()
	await process_frame
	if failures == 0:
		print("DESIGN_OK checks=%d" % checks)
		quit(0)
	else:
		print("DESIGN_FAIL checks=%d failures=%d" % [checks, failures])
		quit(1)


func _mesh_count(node: Node) -> int:
	var count := 0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		count += 1
	return count


func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminance(c: Color) -> float:
	var values := [c.r, c.g, c.b]
	for i in values.size():
		values[i] = values[i] / 12.92 if values[i] <= 0.04045 else pow((values[i] + 0.055) / 1.055, 2.4)
	return 0.2126 * values[0] + 0.7152 * values[1] + 0.0722 * values[2]
