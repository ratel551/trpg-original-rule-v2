class_name OriginalRuleRuntime
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalRandomSource = preload("res://scripts/rules/v2/original_random_source.gd")
const OriginalSuccessRateCalculator = preload("res://scripts/rules/v2/original_success_rate_calculator.gd")
const OriginalResultResolver = preload("res://scripts/rules/v2/original_result_resolver.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalRelicService = preload("res://scripts/rules/v2/original_relic_service.gd")

var config: OriginalRuleConfig
var random_source: Variant


func _init(
		config_value: OriginalRuleConfig = null,
		random_source_value: Variant = null
	) -> void:
	config = config_value if config_value != null else OriginalRuleConfig.new()
	random_source = (
		random_source_value
		if random_source_value != null
		else OriginalRandomSource.new()
	)


func resolve_check(
		check: Dictionary,
		investigator: Dictionary,
		session: Dictionary,
		external_modifiers: Dictionary = {}
	) -> Dictionary:
	var automatic := _automatic_result(check)
	if not automatic.is_empty():
		return _automatic_payload(check, automatic)
	var ability_id := str(check.get("ability_id", ""))
	var skill_id := str(check.get("skill_id", ""))
	var ability_value := int(
		investigator.get("abilities", {}).get(ability_id, config.integer("ability_min"))
	)
	var skill_level := _skill_level(
		investigator.get("skills", {}).get(skill_id, config.integer("skill_min"))
	)
	var relic_modifier := OriginalRelicService.check_modifier(investigator, skill_id)
	var equipment_modifier := (
		int(external_modifiers.get("equipment", 0))
		+ int(relic_modifier.get("amount", 0))
	)
	var calculation := OriginalSuccessRateCalculator.calculate(
		config,
		ability_value,
		skill_level,
		str(check.get("difficulty", "normal")),
		equipment_modifier,
		int(external_modifiers.get("status", 0)),
		int(check.get("scenario_modifier", 0))
			+ int(external_modifiers.get("scenario", 0))
	)
	var resolved := OriginalResultResolver.resolve(
		config,
		calculation,
		random_source
	)
	if resolved.has("error"):
		return resolved
	var modifier_payload: Dictionary = calculation.get("modifiers", {}).duplicate(true)
	modifier_payload["relic"] = int(relic_modifier.get("amount", 0))
	modifier_payload["relic_label"] = str(relic_modifier.get("label", ""))
	var registered := false
	if bool(check.get("records_skill_use", true)) and not skill_id.is_empty():
		registered = OriginalGrowthCore.register_used_skill(session, skill_id)
	return {
		"schema_major": config.integer("schema_major"),
		"check_id": str(check.get("check_id", "")),
		"ability_id": ability_id,
		"skill_id": skill_id,
		"raw_success_rate": int(calculation.get("raw_success_rate", 0)),
		"final_success_rate": int(calculation.get("final_success_rate", 0)),
		"difficulty": str(calculation.get("difficulty", "")),
		"random_value": int(resolved.get("random_value", 0)),
		"result": str(resolved.get("result", "")),
		"is_critical_margin": bool(resolved.get("is_critical_margin", false)),
		"modifiers": modifier_payload,
		"used_skill_registered": registered,
		"automatic": false
	}


func _skill_level(value: Variant) -> int:
	if value is Dictionary:
		return int(value.get("level", config.integer("skill_min")))
	return int(value)


static func _automatic_result(check: Dictionary) -> String:
	if (
		bool(check.get("automatic_success", false))
		or str(check.get("resolution_mode", "")) == "automatic_success"
	):
		return OriginalResultResolver.CONNECTION
	if (
		bool(check.get("automatic_failure", false))
		or str(check.get("resolution_mode", "")) == "automatic_failure"
	):
		return OriginalResultResolver.SEVERANCE
	return ""


func _automatic_payload(check: Dictionary, result: String) -> Dictionary:
	var success := result == OriginalResultResolver.CONNECTION
	return {
		"schema_major": config.integer("schema_major"),
		"check_id": str(check.get("check_id", "")),
		"ability_id": str(check.get("ability_id", "")),
		"skill_id": str(check.get("skill_id", "")),
		"raw_success_rate": 100 if success else 0,
		"final_success_rate": 100 if success else 0,
		"difficulty": str(check.get("difficulty", "normal")),
		"random_value": 0,
		"result": result,
		"is_critical_margin": false,
		"modifiers": {},
		"used_skill_registered": false,
		"automatic": true
	}
