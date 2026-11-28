class_name PuffPlatformInfo
extends RefCounted

# 首版 Android 单平台边界。未来移植只在这里新增能力，不把平台分支写进玩法。


static func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


static func is_android() -> bool:
	return OS.has_feature("android")


static func safe_insets(control_size: Vector2) -> Dictionary:
	if control_size.x <= 0.0 or control_size.y <= 0.0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	# 桌面窗口的安全区会把任务栏算进来，导致整页被缩到 0.961；只在移动端吃安全区。
	if not is_mobile():
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or screen.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var sx := control_size.x / float(screen.x)
	var sy := control_size.y / float(screen.y)
	return {
		"left": maxf(0.0, float(safe.position.x) * sx),
		"top": maxf(0.0, float(safe.position.y) * sy),
		"right": maxf(0.0, float(screen.x - safe.position.x - safe.size.x) * sx),
		"bottom": maxf(0.0, float(screen.y - safe.position.y - safe.size.y) * sy)
	}


static func quit_app() -> void:
	get_tree_quit()


static func get_tree_quit() -> void:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		(loop as SceneTree).quit()
