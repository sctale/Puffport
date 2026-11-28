extends SceneTree

# UI 文案门禁：导出可见文案，与 specs/ui-copy.md 的正则契约及裸字号调用点比对。

var failures: Array[String] = []
var visible: Array[String] = []
var checks := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	PuffAccessibility.reduced_motion = false
	PuffAccessibility.large_text = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_collect(main.ui.root)
	# 两种开/关状态都进入导出，避免门禁只覆盖默认值。
	main.ui._on_sound_pressed()
	main.ui._on_motion_pressed()
	main.ui._on_text_pressed()
	_collect(main.ui.root)
	main.ui._on_sound_pressed()
	main.ui._on_motion_pressed()
	main.ui._on_text_pressed()
	main.open_prep()
	await process_frame
	_collect(main.ui.root)
	main.open_home()
	main.ui.show_info()
	await process_frame
	_collect(main.ui.root)
	main.ui.hide_overlay_only()
	main.start_run(PuffData.default_loadout(), false)
	await process_frame
	_collect(main.ui.root)
	main.sim.paused = true
	main.ui.open_pause_overlay()
	await process_frame
	_collect(main.ui.root)
	main.ui._home_from_pause()
	await process_frame
	_collect(main.ui.root)
	main.ui.hide_overlay_only()
	main.ui.result_component.show_result({
		"success": true, "reason": "return", "score": 20,
		"items": [PuffData.items()["star_seed"].duplicate(true)], "kept": [],
		"has_core": false, "collection": {"found": 1, "total": 10, "new": 1}
	})
	main.ui._show_overlay(main.ui.result_panel, "result", 0.74)
	await process_frame
	_collect(main.ui.root)
	main.ui.hide_overlay_only()
	main.open_home()
	main.ui.show_collection()
	await process_frame
	_collect(main.ui.root)

	var source := FileAccess.get_file_as_string("res://scripts/ui/run_hud.gd")
	_append_drawn_strings(source)
	var combined := "\n".join(visible)
	var contract := _read_contract()
	for key in contract:
		var pattern := str(contract[key])
		checks += 1
		var regex := RegEx.new()
		if regex.compile(pattern) != OK or regex.search(combined) == null:
			failures.append("UI_COPY missing %s /%s/" % [key, pattern])
	for forbidden in ["✓静音", "✓动效", "✓大字", "弹少", "①", "②", "③"]:
		checks += 1
		if combined.contains(forbidden):
			failures.append("UI_COPY forbidden %s" % forbidden)
	var stale_title := RegEx.new()
	stale_title.compile("三步玩(?!法)")
	checks += 1
	if stale_title.search(combined) != null:
		failures.append("UI_COPY forbidden 三步玩（缺少“法”）")
	_audit_raw_font_sizes()
	var export := {
		"visible": visible,
		"contract": contract,
		"checks": checks,
		"failures": failures
	}
	var file := FileAccess.open("user://ui_text_export.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(export, "\t"))
	file.close()
	main._stop_simulation()
	main.audio.stop_music()
	await create_timer(0.1).timeout
	main.queue_free()
	await process_frame
	if failures.is_empty():
		print("UI_TEXT_OK visible=%d contract=%d checks=%d raw_font=0 export=user://ui_text_export.json" % [visible.size(), contract.size(), checks])
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("UI_TEXT_FAIL visible=%d contract=%d checks=%d failures=%d" % [visible.size(), contract.size(), checks, failures.size()])
		quit(1)


func _read_contract() -> Dictionary:
	var output: Dictionary = {}
	var text := FileAccess.get_file_as_string("res://specs/ui-copy.md")
	var inside := false
	for line in text.split("\n"):
		if line.strip_edges() == "```text":
			inside = true
			continue
		if inside and line.strip_edges() == "```":
			break
		if not inside:
			continue
		var parts := line.strip_edges().split("|", false, 1)
		if parts.size() == 2:
			output[str(parts[0]).strip_edges()] = str(parts[1]).strip_edges()
	return output


func _collect(node: Node) -> void:
	if node is Control and not (node as Control).is_visible_in_tree():
		return
	if node is Label and not (node as Label).text.is_empty():
		_append((node as Label).text)
	elif node is Button and not (node as Button).text.is_empty():
		_append((node as Button).text)
	elif node is RichTextLabel and not (node as RichTextLabel).text.is_empty():
		_append((node as RichTextLabel).text)
	for child in node.get_children():
		_collect(child)


func _append(value: String) -> void:
	if not visible.has(value):
		visible.append(value)
	var normalized := value
	var formats := RegEx.new()
	formats.compile('%[-+0-9.]*[dsf]')
	normalized = formats.sub(normalized, "0", true)
	if not visible.has(normalized):
		visible.append(normalized)


func _append_drawn_strings(source: String) -> void:
	var regex := RegEx.new()
	regex.compile('"([^"\\n]*[一-龥][^"\\n]*)"')
	for result in regex.search_all(source):
		_append(str(result.get_string(1)))


func _audit_raw_font_sizes() -> void:
	var files := DirAccess.get_files_at("res://scripts/ui")
	for name in files:
		if not name.ends_with(".gd"):
			continue
		var source := FileAccess.get_file_as_string("res://scripts/ui/" + name)
		_audit_raw_source(source, name)
		_audit_raw_source(FileAccess.get_file_as_string("res://scripts/ui/screens/" + name), "screens/" + name)


func _audit_raw_source(source: String, path: String) -> void:
	if source.is_empty():
		return
	for pattern in ['font_size\\(\\s*[0-9]+', '(make_label|label)\\([^,\\n]+,\\s*[0-9]+\\s*[,)]', 'make_button\\([^,\\n]+,[^,\\n]+,[^,\\n]+,\\s*[0-9]+\\s*[,)]']:
		var regex := RegEx.new()
		regex.compile(pattern)
		for result in regex.search_all(source):
			checks += 1
			failures.append("UI_COPY raw font size %s: %s" % [path, result.get_string(0)])
