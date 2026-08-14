class_name ScenarioV2ConditionEvaluator
extends RefCounted


func all_match(
		conditions: Array,
		save_data: Dictionary,
		investigator: Dictionary,
		session: Dictionary
	) -> bool:
	for condition_value in conditions:
		if not matches(condition_value, save_data, investigator, session):
			return false
	return true


func matches(
		condition_value: Variant,
		save_data: Dictionary,
		investigator: Dictionary,
		session: Dictionary
	) -> bool:
	if not condition_value is Dictionary:
		return false
	var condition: Dictionary = condition_value
	match str(condition.get("type", "")):
		"all":
			return all_match(condition.get("conditions", []), save_data, investigator, session)
		"any":
			for child in condition.get("conditions", []):
				if matches(child, save_data, investigator, session):
					return true
			return false
		"not":
			return not matches(condition.get("condition", {}), save_data, investigator, session)
		"flag_equals":
			return session.get("flags", {}).get(str(condition.get("flag_id", ""))) == condition.get("value")
		"resource_compare":
			return _compare(
				_resource_value(str(condition.get("resource", "")), investigator),
				condition.get("value"),
				str(condition.get("operator", "eq"))
			)
		"status_present":
			return str(condition.get("status_id", "")) in investigator.get("statuses", [])
		"item_present":
			return _has_item(investigator, session, str(condition.get("item_id", "")))
		"used_skill":
			return str(condition.get("skill_id", "")) in session.get("used_skill_ids", [])
		"investigator_active":
			return str(save_data.get("protagonist", {}).get("active_investigator_id", "")) == str(investigator.get("investigator_id", ""))
	return false


func _resource_value(resource_id: String, investigator: Dictionary) -> int:
	var derived: Dictionary = investigator.get("derived", {})
	match resource_id:
		"vitality":
			return int(derived.get("vitality_current", 0))
		"focus":
			return int(derived.get("focus_current", 0))
		"erosion":
			return int(derived.get("erosion", 0))
		"boundary_knowledge":
			return int(derived.get("boundary_knowledge", 0))
		"growth_points":
			return int(investigator.get("progression", {}).get("unspent_growth_points", 0))
	return 0


func _has_item(investigator: Dictionary, session: Dictionary, item_id: String) -> bool:
	if item_id in session.get("scenario_inventory", []):
		return true
	var inventory: Dictionary = investigator.get("inventory", {})
	if str(inventory.get("weapon", "")) == item_id or str(inventory.get("armor", "")) == item_id or str(inventory.get("relic", "")) == item_id:
		return true
	return item_id in inventory.get("tools", []) or item_id in inventory.get("consumables", [])


func _compare(left: Variant, right: Variant, operator: String) -> bool:
	match operator:
		"eq": return left == right
		"ne": return left != right
		"gt": return left > right
		"gte": return left >= right
		"lt": return left < right
		"lte": return left <= right
	return false
