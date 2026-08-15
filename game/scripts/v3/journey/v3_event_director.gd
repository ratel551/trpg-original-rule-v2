class_name V3EventDirector
extends RefCounted

var random_source: V3RandomSource
var event_catalog: Array = []

func _init(source: V3RandomSource, events: Array = []) -> void:
	random_source = source
	event_catalog = events.duplicate(true) if not events.is_empty() else V3RuleConfig.events().get("events", []).duplicate(true)

func select_event(depth: int, recent_history: Array, profile: Dictionary, run: Dictionary) -> Dictionary:
	if depth > 0 and depth % 10 == 0:
		return V3RuleConfig.by_id(event_catalog, "event_boss_first_gate")
	var blocked_category := ""
	if recent_history.size() >= 2:
		var last_category := str(recent_history[-1].get("category", ""))
		if last_category == str(recent_history[-2].get("category", "")):
			blocked_category = last_category
	var candidates: Array[Dictionary] = []
	var total_weight := 0
	for raw_event: Variant in event_catalog:
		if not raw_event is Dictionary:
			continue
		var event: Dictionary = raw_event
		var category := str(event.get("category", ""))
		if category == "boss" or category == blocked_category:
			continue
		if depth < int(event.get("minimum_depth", 1)):
			continue
		if event.has("maximum_depth") and depth > int(event.maximum_depth):
			continue
		var weight := maxi(1, int(event.get("weight", 1)))
		if category == "battle" and recent_history.size() >= 2 and str(recent_history[-1].get("category", "")) == "battle" and str(recent_history[-2].get("category", "")) == "battle":
			weight = maxi(1, int(round(weight * 0.2)))
		var since_safe := _events_since_any(recent_history, ["town", "rest"])
		if category in ["town", "rest"] and since_safe >= 4:
			weight *= 3
		var derived := V3PlayerModel.derived_stats(profile, run)
		var hp_ratio := float(run.get("hp", 1)) / maxf(1.0, float(derived.get("max_hp", 1)))
		if hp_ratio <= 0.35 and category in ["town", "rest"]:
			weight *= 3
		var until_boss := 10 - (depth % 10)
		if until_boss <= 2 and category in ["town", "rest", "treasure"]:
			weight = int(round(weight * 1.5))
		candidates.append({"event": event, "weight": weight})
		total_weight += weight
	if candidates.is_empty():
		return _fallback_event(depth)
	var ticket := random_source.range_int(1, total_weight)
	for candidate in candidates:
		ticket -= int(candidate.weight)
		if ticket <= 0:
			return (candidate.event as Dictionary).duplicate(true)
	return (candidates[-1].event as Dictionary).duplicate(true)

func _events_since_any(history: Array, categories: Array) -> int:
	var count := 0
	for index in range(history.size() - 1, -1, -1):
		if str(history[index].get("category", "")) in categories:
			return count
		count += 1
	return count

func _fallback_event(depth: int) -> Dictionary:
	for event: Variant in event_catalog:
		if event is Dictionary and str(event.get("category", "")) != "boss" and depth >= int(event.get("minimum_depth", 1)):
			return (event as Dictionary).duplicate(true)
	return {}
