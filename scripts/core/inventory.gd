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


func lowest_by_value() -> Dictionary:
	# 仅供界面展示；核心永不作为可丢弃候选。
	var low_index := -1
	var low_value := INF
	for i in items.size():
		if str(items[i].get("id", "")) == "core":
			continue
		var value := float(items[i].get("value", 0))
		if value < low_value:
			low_value = value
			low_index = i
	return items[low_index] if low_index >= 0 else {}


func plan_swap(template: Dictionary) -> Dictionary:
	# 计算“为了放进新物资，需要放下哪些旧物资”。
	# 规则：按价值/格从低到高腾格，核心永不丢；单件放不进时允许一次放下多件。
	var slots := maxi(1, int(template.get("slots", 1)))
	var need := slots - free_slots()
	if need <= 0:
		return {"fits": true, "entries": [], "indices": [], "freed": 0, "need": 0}
	var candidates: Array[Dictionary] = []
	for i in items.size():
		if str(items[i].get("id", "")) == "core":
			continue
		var item_slots := maxi(1, int(items[i].get("slots", 1)))
		candidates.append({
			"index": i,
			"entry": items[i],
			"slots": item_slots,
			"score": float(items[i].get("value", 0)) / float(item_slots)
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(float(a["score"]) - float(b["score"])) > 0.001:
			return float(a["score"]) < float(b["score"])
		return int(a["index"]) < int(b["index"])
	)
	var entries: Array[Dictionary] = []
	var indices: Array[int] = []
	var freed := 0
	for candidate in candidates:
		if freed >= need:
			break
		entries.append(candidate["entry"] as Dictionary)
		indices.append(int(candidate["index"]))
		freed += int(candidate["slots"])
	return {
		"fits": freed >= need,
		"entries": entries,
		"indices": indices,
		"freed": freed,
		"need": need
	}


func apply_swap(template: Dictionary, source_id: String) -> Array[Dictionary]:
	# 先按 plan_swap 移除，再放入新物资；调用方必须检查 fits。
	var plan := plan_swap(template)
	if not bool(plan["fits"]):
		return []
	var removed: Array[Dictionary] = []
	var indices: Array = (plan["indices"] as Array).duplicate()
	indices.sort()
	indices.reverse()
	for raw_index in indices:
		var index := int(raw_index)
		var removed_entry: Dictionary = items[index]
		items.remove_at(index)
		removed.append(removed_entry)
	items.append(make_entry(template, source_id))
	return removed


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
