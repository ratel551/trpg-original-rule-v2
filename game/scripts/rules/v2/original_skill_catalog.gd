class_name OriginalSkillCatalog
extends RefCounted

const DEFAULT_PATH := "res://data/rules/v2/skills.json"
const ABILITY_IDS := ["body", "agility", "sense", "intellect", "will", "social"]
const REQUIRED_FIELDS := [
	"id", "display_name", "ability_id", "category", "min_level",
	"max_level", "creation_allowed", "growth_allowed", "description"
]

var schema_major := 0
var master_version := ""
var skills: Array[Dictionary] = []
var errors: Array[String] = []
var _by_id: Dictionary = {}


func _init(path: String = DEFAULT_PATH, override_data: Dictionary = {}) -> void:
	var data := override_data.duplicate(true) if not override_data.is_empty() else _load_json(path)
	_load(data)


func is_valid() -> bool:
	return errors.is_empty()


func get_skill(skill_id: String) -> Dictionary:
	return _by_id.get(skill_id, {})


func has_skill(skill_id: String) -> bool:
	return _by_id.has(skill_id)


func all_skill_ids() -> Array[String]:
	var result: Array[String] = []
	for skill in skills:
		result.append(str(skill.get("id", "")))
	return result


func creation_skill_ids() -> Array[String]:
	var result: Array[String] = []
	for skill in skills:
		if bool(skill.get("creation_allowed", false)):
			result.append(str(skill.get("id", "")))
	return result


func snapshot_for(skill_id: String) -> Dictionary:
	var skill := get_skill(skill_id)
	if skill.is_empty():
		return {}
	return {
		"display_name": str(skill.get("display_name", "")),
		"ability_id": str(skill.get("ability_id", "")),
		"category": str(skill.get("category", "")),
		"min_level": int(skill.get("min_level", 0)),
		"max_level": int(skill.get("max_level", 0)),
		"creation_allowed": bool(skill.get("creation_allowed", false)),
		"growth_allowed": bool(skill.get("growth_allowed", false))
	}


func _load(data: Dictionary) -> void:
	errors.clear()
	skills.clear()
	_by_id.clear()
	schema_major = int(data.get("schema_major", 0))
	master_version = str(data.get("master_version", ""))
	if schema_major != 2:
		errors.append("schema_major_must_be_2")
	if master_version.is_empty():
		errors.append("master_version_required")
	var source: Variant = data.get("skills", [])
	if not source is Array:
		errors.append("skills_must_be_array")
		return
	for index in range(source.size()):
		var value: Variant = source[index]
		if not value is Dictionary:
			errors.append("skill_must_be_object:%d" % index)
			continue
		var skill: Dictionary = value.duplicate(true)
		_validate_skill(skill, index)
		var skill_id := str(skill.get("id", ""))
		if skill_id.is_empty():
			continue
		if _by_id.has(skill_id):
			errors.append("duplicate_skill_id:%s" % skill_id)
			continue
		if skill_id == "boundary_knowledge":
			errors.append("boundary_knowledge_must_not_be_a_skill")
			continue
		_by_id[skill_id] = skill
		skills.append(skill)


func _validate_skill(skill: Dictionary, index: int) -> void:
	for field in REQUIRED_FIELDS:
		if not skill.has(field):
			errors.append("skill_field_required:%d:%s" % [index, field])
	var skill_id := str(skill.get("id", ""))
	if skill_id.is_empty():
		errors.append("skill_id_required:%d" % index)
	if str(skill.get("display_name", "")).strip_edges().is_empty():
		errors.append("skill_display_name_required:%s" % skill_id)
	var ability_id := str(skill.get("ability_id", ""))
	if ability_id not in ABILITY_IDS:
		errors.append("invalid_skill_ability:%s:%s" % [skill_id, ability_id])
	if str(skill.get("category", "")) not in ABILITY_IDS:
		errors.append("invalid_skill_category:%s" % skill_id)
	var minimum := int(skill.get("min_level", -1))
	var maximum := int(skill.get("max_level", -1))
	if minimum != 0 or maximum != 5 or minimum > maximum:
		errors.append("invalid_skill_level_range:%s" % skill_id)
	if not skill.get("creation_allowed") is bool:
		errors.append("creation_allowed_must_be_bool:%s" % skill_id)
	if not skill.get("growth_allowed") is bool:
		errors.append("growth_allowed_must_be_bool:%s" % skill_id)
	if str(skill.get("description", "")).strip_edges().is_empty():
		errors.append("skill_description_required:%s" % skill_id)


static func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}
