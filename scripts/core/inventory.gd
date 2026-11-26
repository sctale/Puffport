class_name PuffInventory
extends RefCounted

var capacity: int
var items: Array[Dictionary] = []


func _init(slot_count: int) -> void:
	capacity = slot_count


func used_slots() -> int:
	var total := 0
	for item in items:
		total += int(item.get("slots", 1))
	return total


func free_slots() -> int:
	return capacity - used_slots()


func can_add(template: Dictionary) -> bool:
	return free_slots() >= int(template.get("slots", 1))


func add_item(template: Dictionary, source_id: String = "") -> bool:
	if not can_add(template):
		return false
	var entry := template.duplicate(true)
	entry["source_id"] = source_id
	items.append(entry)
	return true


func make_entry(template: Dictionary, source_id: String) -> Dictionary:
	var entry := template.duplicate(true)
	entry["source_id"] = source_id
	return entry


func replace_lowest(template: Dictionary, source_id: String) -> Dictionary:
	if items.is_empty():
		return {}
	var low_index := 0
	var low_score := INF
	for i in items.size():
		var value := float(items[i].get("value", 0))
		var slots := maxi(1, int(items[i].get("slots", 1)))
		var score := value / float(slots)
		if score < low_score:
			low_score = score
			low_index = i
	var removed: Dictionary = items.pop_at(low_index)
	var entry := make_entry(template, source_id)
	items.append(entry)
	return removed


func lowest_by_value() -> Dictionary:
	if items.is_empty():
		return {}
	var low_index := 0
	var low_value := INF
	for i in items.size():
		var value := float(items[i].get("value", 0))
		if value < low_value:
			low_value = value
			low_index = i
	return items[low_index]


func total_value() -> int:
	var total := 0
	for item in items:
		total += int(item.get("value", 0))
	return total


func has_core() -> bool:
	for item in items:
		if str(item.get("id", "")) == "core":
			return true
	return false


func copy_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item in items:
		result.append(item.duplicate(true))
	return result


func clear() -> void:
	items.clear()
