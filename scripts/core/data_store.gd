class_name PuffData
extends RefCounted

# 统一读取 data/ 下的 JSON，并在加载时给出明确错误。

const TUNING_PATH := "res://data/tuning.json"
const WEAPONS_PATH := "res://data/weapons.json"
const MODULES_PATH := "res://data/modules.json"
const ITEMS_PATH := "res://data/items.json"
const ROBOTS_PATH := "res://data/robots.json"
const LEVEL_01_PATH := "res://data/levels/level_01.json"

static var _cache: Dictionary = {}


static func read_json(path: String) -> Variant:
	if _cache.has(path):
		return _cache[path]
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("无法打开数据文件: %s" % path)
		return null
	var text := file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("JSON 解析失败: %s" % path)
		return null
	_cache[path] = parsed
	return parsed


static func tuning() -> Dictionary:
	return read_json(TUNING_PATH) as Dictionary


static func weapons_doc() -> Dictionary:
	return read_json(WEAPONS_PATH) as Dictionary


static func modules_doc() -> Dictionary:
	return read_json(MODULES_PATH) as Dictionary


static func items_doc() -> Dictionary:
	return read_json(ITEMS_PATH) as Dictionary


static func robots_doc() -> Dictionary:
	return read_json(ROBOTS_PATH) as Dictionary


static func level(level_id: String = "level_01") -> Dictionary:
	if level_id == "level_01":
		return read_json(LEVEL_01_PATH) as Dictionary
	var path := "res://data/levels/%s.json" % level_id
	return read_json(path) as Dictionary


static func weapon_list() -> Array:
	return weapons_doc().get("weapons", [])


static func weapons() -> Dictionary:
	var result := {}
	for weapon in weapon_list():
		result[str(weapon["id"])] = weapon
	return result


static func module_list() -> Array:
	return modules_doc().get("modules", [])


static func modules() -> Dictionary:
	var result := {}
	for module in module_list():
		result[str(module["id"])] = module
	return result


static func tool_list() -> Array:
	return modules_doc().get("tools", [])


static func tools() -> Dictionary:
	var result := {}
	for tool in tool_list():
		result[str(tool["id"])] = tool
	return result


static func items() -> Dictionary:
	var result := {}
	for item in items_doc().get("items", []):
		result[str(item["id"])] = item
	return result


static func robots() -> Dictionary:
	var result := {}
	for robot in robots_doc().get("robots", []):
		result[str(robot["id"])] = robot
	return result


static func default_loadout() -> Dictionary:
	return {
		"weapons": [
			{"id": "rifle", "optic": "optic_steady", "part": "part_mag"},
			{"id": "shotgun", "optic": "optic_rapid", "part": "part_mag"}
		],
		"tool": "bubble"
	}
