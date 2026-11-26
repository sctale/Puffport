class_name PuffLoadout
extends RefCounted

var weapon_slots: Array[Dictionary] = []
var tool_id := "bubble"
var _weapons: Dictionary = {}
var _modules: Dictionary = {}
var _tools: Dictionary = {}


func _init(loadout_data: Dictionary = {}, weapons: Dictionary = {}, modules: Dictionary = {}, tools: Dictionary = {}) -> void:
	_weapons = weapons if not weapons.is_empty() else PuffData.weapons()
	_modules = modules if not modules.is_empty() else PuffData.modules()
	_tools = tools if not tools.is_empty() else PuffData.tools()
	if not loadout_data.is_empty():
		apply(loadout_data)
	else:
		apply(PuffData.default_loadout())


func apply(loadout_data: Dictionary) -> void:
	weapon_slots.clear()
	var source_weapons: Array = loadout_data.get("weapons", [])
	for i in 2:
		var fallback := "rifle" if i == 0 else "shotgun"
		var raw: Dictionary = source_weapons[i] if i < source_weapons.size() else {}
		var id := str(raw.get("id", fallback))
		if not _weapons.has(id):
			id = fallback
		var optic := str(raw.get("optic", "optic_steady" if i == 0 else "optic_rapid"))
		var part := str(raw.get("part", "part_mag"))
		if not _modules.has(optic) or str(_modules[optic].get("slot", "")) != "optic":
			optic = "optic_steady"
		if not _modules.has(part) or str(_modules[part].get("slot", "")) != "part":
			part = "part_mag"
		weapon_slots.append({"id": id, "optic": optic, "part": part})
	# 不允许两把完全相同的武器，第二个槽自动换成下一把。
	if weapon_slots[0]["id"] == weapon_slots[1]["id"]:
		for weapon in PuffData.weapon_list():
			if str(weapon["id"]) != weapon_slots[0]["id"]:
				weapon_slots[1]["id"] = str(weapon["id"])
				break
	tool_id = str(loadout_data.get("tool", "bubble"))
	if not _tools.has(tool_id):
		tool_id = "bubble"


func effective_weapon(slot_index: int) -> Dictionary:
	var slot: Dictionary = weapon_slots[clampi(slot_index, 0, 1)]
	var base: Dictionary = _weapons[str(slot["id"])].duplicate(true)
	var spread_mult := 1.0
	var range_mult := 1.0
	var damage_mult := 1.0
	var interval_mult := 1.0
	var mag_mult := 1.0
	var move_spread_mult := 1.0
	for module_id in [slot.get("optic", ""), slot.get("part", "")]:
		if not _modules.has(str(module_id)):
			continue
		var module: Dictionary = _modules[str(module_id)]
		spread_mult *= float(module.get("spread_mult", 1.0))
		range_mult *= float(module.get("range_mult", 1.0))
		damage_mult *= float(module.get("damage_mult", 1.0))
		interval_mult *= float(module.get("fire_interval_mult", 1.0))
		mag_mult *= float(module.get("mag_mult", 1.0))
		move_spread_mult *= float(module.get("move_spread_mult", 1.0))
	base["spread_deg"] = float(base.get("spread_deg", 0.0)) * spread_mult
	base["range"] = float(base.get("range", 10.0)) * range_mult
	base["damage"] = float(base.get("damage", 1.0)) * damage_mult
	base["fire_interval"] = maxf(0.035, float(base.get("fire_interval", 0.2)) * interval_mult)
	base["mag"] = maxi(1, int(round(float(base.get("mag", 1)) * mag_mult)))
	base["move_spread_mult"] = move_spread_mult
	base["slot_index"] = slot_index
	return base


func tool() -> Dictionary:
	return _tools.get(tool_id, PuffData.tool_list()[0])


func to_dict() -> Dictionary:
	return {
		"weapons": [
			{
				"id": str(weapon_slots[0]["id"]),
				"optic": str(weapon_slots[0]["optic"]),
				"part": str(weapon_slots[0]["part"])
			},
			{
				"id": str(weapon_slots[1]["id"]),
				"optic": str(weapon_slots[1]["optic"]),
				"part": str(weapon_slots[1]["part"])
			}
		],
		"tool": tool_id
	}
