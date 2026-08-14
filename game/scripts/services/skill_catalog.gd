class_name SkillCatalog
extends RefCounted

const DATA_PATH := "res://data/skills/skills.json"

var categories: Array[Dictionary] = []
var skills: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _by_name: Dictionary = {}

func _init(path: String = DATA_PATH) -> void:
	var data: Variant = _load_json(path)
	if data is Dictionary:
		for category_value in data.get("categories", []):
			if category_value is Dictionary:
				categories.append(category_value)
		for skill_value in data.get("skills", []):
			if skill_value is Dictionary:
				var skill: Dictionary = skill_value
				skills.append(skill)
				_by_id[str(skill.get("skill_id", ""))] = skill
				_by_name[str(skill.get("display_name", ""))] = skill

func get_skill(skill_id: String) -> Dictionary:
	return _by_id.get(skill_id, {})

func get_skill_by_name(display_name: String) -> Dictionary:
	return _by_name.get(display_name, {})

func resolve_skill(value: String) -> Dictionary:
	var by_id := get_skill(value)
	return by_id if not by_id.is_empty() else get_skill_by_name(value)

func skill_id_for_name(display_name: String) -> String:
	return str(get_skill_by_name(display_name).get("skill_id", ""))

func category_name(category_id: String) -> String:
	for category in categories:
		if str(category.get("category_id", "")) == category_id:
			return str(category.get("display_name", category_id))
	return category_id

func base_value(skill: Dictionary, attributes: Dictionary) -> int:
	if str(skill.get("base_value_type", "fixed")) == "formula":
		return _evaluate_formula(str(skill.get("formula", "")), attributes)
	return maxi(0, int(skill.get("base_value", 0)))

func base_value_by_id(skill_id: String, attributes: Dictionary) -> int:
	return base_value(get_skill(skill_id), attributes)

func normal_allocatable_skills() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for skill in skills:
		if bool(skill.get("allocation_allowed", false)):
			result.append(skill)
	return result

func is_growth_allowed(skill_name_or_id: String) -> bool:
	var skill := resolve_skill(skill_name_or_id)
	return not skill.is_empty() and bool(skill.get("growth_allowed", false))

func build_base_totals(attributes: Dictionary) -> Dictionary:
	var totals := {}
	for skill in skills:
		totals[str(skill.get("display_name", ""))] = base_value(skill, attributes)
	return totals

static func _evaluate_formula(formula: String, attributes: Dictionary) -> int:
	var compact := formula.replace(" ", "").to_upper()
	var regex := RegEx.new()
	regex.compile("^([A-Z]+)\\*(\\d+)$")
	var matched := regex.search(compact)
	if matched == null:
		return 0
	var attribute_name := matched.get_string(1)
	var multiplier := int(matched.get_string(2))
	return maxi(0, int(attributes.get(attribute_name, 0)) * multiplier)

static func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(file.get_as_text())
