class_name OriginalRuleConfig
extends RefCounted

const DEFAULT_PATH := "res://data/rules/original_rule_system_v1.json"
const REQUIRED_NUMERIC_KEYS := [
	"schema_major",
	"base_success_rate",
	"ability_modifier_per_point",
	"skill_modifier_per_level",
	"min_success_rate",
	"max_success_rate",
	"resonance_rate",
	"erosion_rate",
	"critical_margin",
	"ability_min",
	"ability_max",
	"creation_ability_base",
	"creation_bonus_points",
	"creation_ability_cap",
	"skill_min",
	"skill_max",
	"creation_skill_cap",
	"occupation_skill_points",
	"free_skill_points",
	"investigator_name_max_length",
	"investigator_age_min",
	"investigator_age_max",
	"vitality_base",
	"vitality_per_body",
	"focus_base",
	"focus_per_will",
	"downed_recovery_vitality",
	"erosion_min",
	"erosion_max",
	"boundary_knowledge_min",
	"boundary_knowledge_max",
	"page_fragments_per_page"
]
const REQUIRED_DIFFICULTIES := ["easy", "normal", "hard", "extreme", "anomalous"]

var values: Dictionary = {}
var errors: Array[String] = []


func _init(path: String = DEFAULT_PATH, override_values: Dictionary = {}) -> void:
	if not override_values.is_empty():
		values = override_values.duplicate(true)
	else:
		values = _load_json(path)
	_validate()


func is_valid() -> bool:
	return errors.is_empty()


func integer(key: String) -> int:
	return int(values.get(key, 0))


func difficulty_modifier(difficulty_id: String) -> int:
	return int(values.get("difficulty_modifiers", {}).get(difficulty_id, 0))


func growth_cost(current_level: int) -> int:
	var next_level := current_level + 1
	return int(values.get("growth_cost", {}).get(
		"%d_to_%d" % [current_level, next_level],
		-1
	))


func erosion_thresholds() -> Array:
	return values.get("erosion_thresholds", []).duplicate(true)


func scenario_draw_config() -> Dictionary:
	return values.get("scenario_draw", {}).duplicate(true)


func _validate() -> void:
	errors.clear()
	if values.is_empty():
		errors.append("Original Rule Configを読み込めません。")
		return
	if str(values.get("rule_system_id", "")) != "original_rule_system_v1":
		errors.append("rule_system_idが不正です。")
	for key in REQUIRED_NUMERIC_KEYS:
		if not values.has(key) or not values[key] is int and not values[key] is float:
			errors.append("数値設定がありません: %s" % key)
	var difficulties: Variant = values.get("difficulty_modifiers", {})
	if not difficulties is Dictionary:
		errors.append("difficulty_modifiersはobjectである必要があります。")
	else:
		for difficulty_id in REQUIRED_DIFFICULTIES:
			if not difficulties.has(difficulty_id):
				errors.append("難易度設定がありません: %s" % difficulty_id)
	var costs: Variant = values.get("growth_cost", {})
	if not costs is Dictionary or costs.size() != 5:
		errors.append("growth_costは5段階必要です。")
	if not values.get("erosion_thresholds", []) is Array:
		errors.append("erosion_thresholdsは配列である必要があります。")
	var draw: Variant = values.get("scenario_draw", {})
	if not draw is Dictionary:
		errors.append("scenario_drawはobjectである必要があります。")
	else:
		var rates: Dictionary = draw.get("rarity_rates", {})
		var compensation: Dictionary = draw.get("duplicate_fragment_compensation", {})
		var total_rate := 0
		for rarity in ["N", "R", "SR", "SSR", "EX"]:
			if int(rates.get(rarity, -1)) < 0:
				errors.append("scenario_draw rateがありません: %s" % rarity)
			if int(compensation.get(rarity, -1)) < 0:
				errors.append("duplicate compensationがありません: %s" % rarity)
			total_rate += maxi(0, int(rates.get(rarity, 0)))
		if total_rate != 100:
			errors.append("scenario_draw rate合計は100である必要があります。")
		if int(draw.get("page_cost", 0)) <= 0:
			errors.append("scenario_draw page_costが不正です。")


static func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}
