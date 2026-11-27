class_name PuffDesignTokens
extends RefCounted

const PATH := "res://data/design_tokens.json"
static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed as Dictionary if parsed is Dictionary else {}
	return _data


static func color(role: String, fallback: Color = Color.WHITE) -> Color:
	var colors: Dictionary = data().get("colors", {})
	return Color.from_string(str(colors.get(role, fallback.to_html())), fallback)


static func font_size(role: String, fallback: float = 24.0, large_text: bool = false) -> int:
	var typography: Dictionary = data().get("typography", {})
	var value := int(round(float(typography.get(role, fallback))))
	return int(round(value * (1.25 if large_text else 1.0)))


static func spacing(role: String, fallback: float = 8.0) -> float:
	var values: Dictionary = data().get("spacing", {})
	return float(values.get(role, fallback))


static func radius(role: String, fallback: float = 16.0) -> int:
	var values: Dictionary = data().get("rounded", {})
	return int(values.get(role, fallback))


static func motion(role: String, fallback: float = 0.16) -> float:
	if PuffAccessibility.reduced_motion:
		return 0.0
	var values: Dictionary = data().get("motion", {})
	return float(values.get(role, fallback))


static func touch_min() -> float:
	var values: Dictionary = data().get("touch", {})
	return float(values.get("min_design", 68.0))


static func material(role: String) -> Dictionary:
	var values: Dictionary = data().get("materials", {})
	return values.get(role, {}) as Dictionary
