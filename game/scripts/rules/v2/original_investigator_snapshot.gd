class_name OriginalInvestigatorSnapshot
extends RefCounted

const OriginalInvestigatorValidator = preload("res://scripts/rules/v2/original_investigator_validator.gd")


static func make_snapshot(investigator: Dictionary) -> Dictionary:
	return investigator.duplicate(true)


static func serialize(investigator: Dictionary) -> String:
	return JSON.stringify(make_snapshot(investigator), "\t")


static func deserialize(
		json_text: String,
		validator: OriginalInvestigatorValidator = null
	) -> Dictionary:
	var parsed: Variant = JSON.parse_string(json_text)
	if not parsed is Dictionary:
		return {"success": false, "errors": ["snapshot_must_be_object"]}
	_normalize_numeric_types(parsed)
	_normalize_progression_fields(parsed)
	var active_validator := validator if validator != null else OriginalInvestigatorValidator.new()
	var validation := active_validator.validate_investigator(parsed, false, false)
	if not bool(validation.get("valid", false)):
		return {"success": false, "errors": validation.get("errors", [])}
	return {
		"success": true,
		"errors": [],
		"investigator": parsed.duplicate(true)
	}


static func _normalize_numeric_types(investigator: Dictionary) -> void:
	for key in ["investigator_data_version", "schema_major", "age"]:
		if investigator.has(key):
			investigator[key] = int(investigator[key])
	var abilities: Dictionary = investigator.get("abilities", {})
	for key in abilities.keys():
		abilities[key] = int(abilities[key])
	for skill_value in investigator.get("skills", {}).values():
		if not skill_value is Dictionary:
			continue
		for key in [
			"level", "occupation_points", "free_points", "growth_levels",
			"growth_points_spent"
		]:
			if skill_value.has(key):
				skill_value[key] = int(skill_value[key])
		var master_snapshot: Dictionary = skill_value.get("master_snapshot", {})
		for key in ["min_level", "max_level"]:
			if master_snapshot.has(key):
				master_snapshot[key] = int(master_snapshot[key])
	var derived: Dictionary = investigator.get("derived", {})
	for key in [
		"vitality_max", "vitality_current", "focus_max", "focus_current",
		"erosion", "boundary_knowledge"
	]:
		if derived.has(key):
			derived[key] = int(derived[key])
	var progression: Dictionary = investigator.get("progression", {})
	if progression.has("unspent_growth_points"):
		progression["unspent_growth_points"] = int(progression["unspent_growth_points"])


static func _normalize_progression_fields(investigator: Dictionary) -> void:
	var progression: Dictionary = investigator.get("progression", {})
	if not progression.has("growth_eligible_skill_ids"):
		var history: Array = investigator.get("scenario_history", [])
		progression["growth_eligible_skill_ids"] = (
			history.back().get("used_skill_ids", []).duplicate(true)
			if not history.is_empty() and history.back() is Dictionary else []
		)
	if not progression.has("last_completed_scenario_key"):
		var history: Array = investigator.get("scenario_history", [])
		progression["last_completed_scenario_key"] = (
			str(history.back().get("scenario_key", ""))
			if not history.is_empty() and history.back() is Dictionary else ""
		)
	investigator["progression"] = progression
