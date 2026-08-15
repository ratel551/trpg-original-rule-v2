class_name V3RuleConfig
extends RefCounted

const RULES_PATH := "res://data/v3/rules.json"
const EQUIPMENT_PATH := "res://data/v3/equipment.json"
const SPELLS_PATH := "res://data/v3/spells.json"
const ENEMIES_PATH := "res://data/v3/enemies.json"
const EVENTS_PATH := "res://data/v3/events.json"

static func load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

static func rules() -> Dictionary:
	return load_json(RULES_PATH)

static func equipment() -> Dictionary:
	return load_json(EQUIPMENT_PATH)

static func spells() -> Dictionary:
	return load_json(SPELLS_PATH)

static func enemies() -> Dictionary:
	return load_json(ENEMIES_PATH)

static func events() -> Dictionary:
	return load_json(EVENTS_PATH)

static func by_id(entries: Array, wanted_id: String) -> Dictionary:
	for entry: Variant in entries:
		if entry is Dictionary and str(entry.get("id", "")) == wanted_id:
			return (entry as Dictionary).duplicate(true)
	return {}

static func validate_all() -> PackedStringArray:
	var errors := PackedStringArray()
	var rule_data := rules()
	var required := ["strength", "constitution", "willpower", "agility", "appearance", "size", "intelligence", "knowledge"]
	if rule_data.get("ability_ids", []) != required:
		errors.append("ability_ids must match the frozen v3 order")
	for path in [EQUIPMENT_PATH, SPELLS_PATH, ENEMIES_PATH, EVENTS_PATH]:
		if load_json(path).is_empty():
			errors.append("invalid or empty data: %s" % path)
	var event_ids := {}
	for event: Variant in events().get("events", []):
		if not event is Dictionary:
			errors.append("event must be an object")
			continue
		var event_id := str(event.get("id", ""))
		if event_id.is_empty() or event_ids.has(event_id):
			errors.append("invalid or duplicate event id: %s" % event_id)
		event_ids[event_id] = true
		for choice: Variant in event.get("choices", []):
			if not choice is Dictionary:
				continue
			if choice.has("ability") and (choice.get("success_effects", []) as Array).is_empty():
				errors.append("checked choice needs success effects: %s" % str(choice.get("id", "")))
			if choice.has("ability") and (choice.get("failure_effects", []) as Array).is_empty():
				errors.append("checked choice needs failure effects: %s" % str(choice.get("id", "")))
	return errors
