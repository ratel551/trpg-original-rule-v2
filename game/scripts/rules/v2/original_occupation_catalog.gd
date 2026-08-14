class_name OriginalOccupationCatalog
extends RefCounted

const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalAbilityAllocationCore = preload("res://scripts/rules/v2/original_ability_allocation_core.gd")
const DEFAULT_PATH := "res://data/rules/v2/occupations.json"
const REQUIRED_FIELDS := [
	"id", "display_name", "description", "allowed_occupation_skills",
	"recommended_skills", "optional_skill_groups", "free_slots",
	"recommended_abilities", "recommended_occupation_skill_allocations",
	"recommended_free_skill_allocations"
]

var schema_major := 0
var master_version := ""
var occupations: Array[Dictionary] = []
var errors: Array[String] = []
var skill_catalog: OriginalSkillCatalog
var _by_id: Dictionary = {}


func _init(
		skill_catalog_value: OriginalSkillCatalog = null,
		path: String = DEFAULT_PATH,
		override_data: Dictionary = {}
	) -> void:
	skill_catalog = skill_catalog_value if skill_catalog_value != null else OriginalSkillCatalog.new()
	var data := override_data.duplicate(true) if not override_data.is_empty() else _load_json(path)
	_load(data)


func is_valid() -> bool:
	return errors.is_empty() and skill_catalog.is_valid()


func get_occupation(occupation_id: String) -> Dictionary:
	return _by_id.get(occupation_id, {})


func has_occupation(occupation_id: String) -> bool:
	return _by_id.has(occupation_id)


func all_occupation_ids() -> Array[String]:
	var result: Array[String] = []
	for occupation in occupations:
		result.append(str(occupation.get("id", "")))
	return result


func _load(data: Dictionary) -> void:
	errors.clear()
	occupations.clear()
	_by_id.clear()
	schema_major = int(data.get("schema_major", 0))
	master_version = str(data.get("master_version", ""))
	if schema_major != 2:
		errors.append("schema_major_must_be_2")
	if master_version.is_empty():
		errors.append("master_version_required")
	var source: Variant = data.get("occupations", [])
	if not source is Array:
		errors.append("occupations_must_be_array")
		return
	for index in range(source.size()):
		var value: Variant = source[index]
		if not value is Dictionary:
			errors.append("occupation_must_be_object:%d" % index)
			continue
		var occupation: Dictionary = value.duplicate(true)
		_validate_occupation(occupation, index)
		var occupation_id := str(occupation.get("id", ""))
		if occupation_id.is_empty():
			continue
		if _by_id.has(occupation_id):
			errors.append("duplicate_occupation_id:%s" % occupation_id)
			continue
		_by_id[occupation_id] = occupation
		occupations.append(occupation)


func _validate_occupation(occupation: Dictionary, index: int) -> void:
	for field in REQUIRED_FIELDS:
		if not occupation.has(field):
			errors.append("occupation_field_required:%d:%s" % [index, field])
	var occupation_id := str(occupation.get("id", ""))
	if occupation_id.is_empty():
		errors.append("occupation_id_required:%d" % index)
	if str(occupation.get("display_name", "")).strip_edges().is_empty():
		errors.append("occupation_display_name_required:%s" % occupation_id)
	if str(occupation.get("description", "")).strip_edges().is_empty():
		errors.append("occupation_description_required:%s" % occupation_id)
	_validate_skill_list(occupation_id, "allowed_occupation_skills", occupation.get("allowed_occupation_skills", []))
	_validate_skill_list(occupation_id, "recommended_skills", occupation.get("recommended_skills", []))
	var allowed: Array = occupation.get("allowed_occupation_skills", [])
	for skill_id in occupation.get("recommended_skills", []):
		if skill_id not in allowed:
			errors.append("recommended_skill_not_allowed:%s:%s" % [occupation_id, skill_id])
	var groups: Variant = occupation.get("optional_skill_groups", [])
	if not groups is Array:
		errors.append("optional_skill_groups_must_be_array:%s" % occupation_id)
	else:
		var group_ids: Array[String] = []
		for group_value in groups:
			if not group_value is Dictionary:
				errors.append("optional_skill_group_must_be_object:%s" % occupation_id)
				continue
			var group: Dictionary = group_value
			var group_id := str(group.get("group_id", ""))
			if group_id.is_empty() or group_id in group_ids:
				errors.append("invalid_optional_group_id:%s:%s" % [occupation_id, group_id])
			else:
				group_ids.append(group_id)
			var group_skills: Variant = group.get("skill_ids", [])
			_validate_skill_list(occupation_id, "optional_group:%s" % group_id, group_skills)
			var count := int(group.get("count", -1))
			if count < 0 or not group_skills is Array or count > group_skills.size():
				errors.append("invalid_optional_group_count:%s:%s" % [occupation_id, group_id])
			if group_skills is Array:
				for skill_id in group_skills:
					if skill_id not in allowed:
						errors.append("optional_skill_not_allowed:%s:%s" % [occupation_id, skill_id])
	var free_slots := int(occupation.get("free_slots", -1))
	if free_slots < 0:
		errors.append("free_slots_must_be_non_negative:%s" % occupation_id)
	_validate_recommended_build(occupation, occupation_id)


func _validate_recommended_build(occupation: Dictionary, occupation_id: String) -> void:
	var abilities: Variant = occupation.get("recommended_abilities", {})
	if not abilities is Dictionary:
		errors.append("recommended_abilities_must_be_object:%s" % occupation_id)
	else:
		var total := 0
		for ability_id in OriginalAbilityAllocationCore.ABILITY_IDS:
			var value := int(abilities.get(ability_id, -1))
			if value < 3 or value > 8:
				errors.append("recommended_ability_invalid:%s:%s" % [occupation_id, ability_id])
			total += maxi(0, value)
		if total != 30:
			errors.append("recommended_ability_total_invalid:%s" % occupation_id)
	var occupation_allocations: Variant = occupation.get("recommended_occupation_skill_allocations", {})
	var free_allocations: Variant = occupation.get("recommended_free_skill_allocations", {})
	if not occupation_allocations is Dictionary or not free_allocations is Dictionary:
		errors.append("recommended_skill_allocations_must_be_objects:%s" % occupation_id)
		return
	var occupation_total := 0
	var free_total := 0
	for skill_id_value in occupation_allocations.keys():
		var skill_id := str(skill_id_value)
		var amount := int(occupation_allocations.get(skill_id_value, 0))
		occupation_total += amount
		if skill_id not in occupation.get("allowed_occupation_skills", []) or amount < 0:
			errors.append("recommended_occupation_skill_invalid:%s:%s" % [occupation_id, skill_id])
	for skill_id_value in free_allocations.keys():
		var skill_id := str(skill_id_value)
		var amount := int(free_allocations.get(skill_id_value, 0))
		free_total += amount
		if skill_catalog.get_skill(skill_id).is_empty() or amount < 0:
			errors.append("recommended_free_skill_invalid:%s:%s" % [occupation_id, skill_id])
		if amount + int(occupation_allocations.get(skill_id, 0)) > 4:
			errors.append("recommended_creation_cap_exceeded:%s:%s" % [occupation_id, skill_id])
	if occupation_total != 10:
		errors.append("recommended_occupation_total_invalid:%s" % occupation_id)
	if free_total != 5:
		errors.append("recommended_free_total_invalid:%s" % occupation_id)


func _validate_skill_list(occupation_id: String, field: String, value: Variant) -> void:
	if not value is Array:
		errors.append("occupation_skill_list_required:%s:%s" % [occupation_id, field])
		return
	var known: Array[String] = []
	for skill_id_value in value:
		var skill_id := str(skill_id_value)
		if skill_id in known:
			errors.append("duplicate_skill_reference:%s:%s:%s" % [occupation_id, field, skill_id])
			continue
		known.append(skill_id)
		var skill := skill_catalog.get_skill(skill_id)
		if skill.is_empty():
			errors.append("unknown_skill_reference:%s:%s:%s" % [occupation_id, field, skill_id])
		elif not bool(skill.get("creation_allowed", false)):
			errors.append("non_creation_skill_reference:%s:%s" % [occupation_id, skill_id])


static func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}
