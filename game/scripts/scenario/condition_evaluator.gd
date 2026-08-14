class_name ConditionEvaluator
extends RefCounted

const COMPARISON_OPERATORS := ["eq", "ne", "gt", "gte", "lt", "lte"]

func evaluate(condition: Variant, context: Dictionary) -> bool:
	if condition == null:
		return true
	if condition is Array:
		for child in condition:
			if not evaluate(child, context):
				return false
		return true
	if not condition is Dictionary:
		return false
	if condition.is_empty():
		return true
	var condition_type := str(condition.get("type", ""))
	match condition_type:
		"all":
			return evaluate(condition.get("conditions", []), context)
		"any":
			for child in condition.get("conditions", []):
				if evaluate(child, context):
					return true
			return false
		"not":
			return not evaluate(condition.get("condition"), context)
		"flag":
			return _compare(
				context.get("session", {}).get("flags", {}).get(str(condition.get("key", ""))),
				condition.get("operator", "eq"),
				condition.get("value")
			)
		"has_clue":
			return str(condition.get("clue_id", "")) in context.get("session", {}).get("clues", [])
		"has_item":
			var item_id := str(condition.get("item_id", ""))
			var session: Dictionary = context.get("session", {})
			var persistent_items: Array = (
				session.get("carried_items", [])
				if session.has("carried_items")
				else context.get("investigator", {}).get("inventory", [])
			)
			return (
				item_id in session.get("temporary_items", [])
				or item_id in persistent_items
			)
		"has_status":
			var status_id := str(condition.get("status_id", ""))
			if str(condition.get("scope", "session")) == "investigator":
				return (
					status_id
					in context.get("investigator", {}).get("conditions", [])
				)
			return (
				status_id
				in context.get("session", {}).get("temporary_statuses", [])
			)
		"skill":
			return _compare(
				int(context.get("investigator", {}).get("skills", {}).get(str(condition.get("key", "")), 0)),
				condition.get("operator", "eq"),
				condition.get("value", 0)
			)
		"stat":
			return _compare(
				int(context.get("investigator", {}).get("attributes", {}).get(str(condition.get("key", "")), 0)),
				condition.get("operator", "eq"),
				condition.get("value", 0)
			)
		"resource":
			var resource_key := "current_%s" % str(condition.get("key", "")).to_lower()
			return _compare(
				int(context.get("investigator", {}).get(resource_key, 0)),
				condition.get("operator", "eq"),
				condition.get("value", 0)
			)
		"elapsed_time":
			return _compare(
				int(context.get("session", {}).get("elapsed_time", 0)),
				condition.get("operator", "eq"),
				condition.get("value", 0)
			)
		"previous_choice":
			var history: Array = context.get("session", {}).get("choice_history", [])
			var last_choice := "" if history.is_empty() else str(history.back().get("choice_id", ""))
			return _compare(last_choice, condition.get("operator", "eq"), condition.get("value", ""))
		"attempt_state":
			var attempted: bool = (
				str(context.get("scenario_id", ""))
				in context.get("investigator", {}).get("attempted_scenarios", [])
			)
			return _compare(attempted, condition.get("operator", "eq"), condition.get("value", false))
	return false

func _compare(left: Variant, operator_value: Variant, right: Variant) -> bool:
	var operator := str(operator_value)
	if operator not in COMPARISON_OPERATORS:
		return false
	match operator:
		"eq":
			return left == right
		"ne":
			return left != right
	if not _is_orderable_pair(left, right):
		return false
	var comparison := 0
	if left < right:
		comparison = -1
	elif left > right:
		comparison = 1
	match operator:
		"gt":
			return comparison > 0
		"gte":
			return comparison >= 0
		"lt":
			return comparison < 0
		"lte":
			return comparison <= 0
	return false

func _is_orderable_pair(left: Variant, right: Variant) -> bool:
	var left_type := typeof(left)
	var right_type := typeof(right)
	var numeric_types := [TYPE_INT, TYPE_FLOAT]
	return (
		(left_type in numeric_types and right_type in numeric_types)
		or (left_type == TYPE_STRING and right_type == TYPE_STRING)
	)
