class_name OriginalSuccessRateCalculator
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")


static func calculate(
		config: OriginalRuleConfig,
		ability_value: int,
		skill_level: int,
		difficulty_id: String,
		equipment_modifier: int = 0,
		status_modifier: int = 0,
		scenario_modifier: int = 0
	) -> Dictionary:
	var ability := clampi(
		ability_value,
		config.integer("ability_min"),
		config.integer("ability_max")
	)
	var skill := clampi(
		skill_level,
		config.integer("skill_min"),
		config.integer("skill_max")
	)
	var base := config.integer("base_success_rate")
	var ability_total := ability * config.integer("ability_modifier_per_point")
	var skill_total := skill * config.integer("skill_modifier_per_level")
	var difficulty_value := config.difficulty_modifier(difficulty_id)
	var raw := (
		base
		+ ability_total
		+ skill_total
		+ equipment_modifier
		+ status_modifier
		+ scenario_modifier
		- difficulty_value
	)
	var final_rate := clampi(
		raw,
		config.integer("min_success_rate"),
		config.integer("max_success_rate")
	)
	return {
		"raw_success_rate": raw,
		"final_success_rate": final_rate,
		"difficulty": difficulty_id,
		"modifiers": {
			"base": base,
			"ability_value": ability,
			"ability": ability_total,
			"skill_level": skill,
			"skill": skill_total,
			"equipment": equipment_modifier,
			"status": status_modifier,
			"scenario": scenario_modifier,
			"difficulty": -difficulty_value
		}
	}
