class_name OriginalSkillCheckSelection
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalSuccessRateCalculator = preload("res://scripts/rules/v2/original_success_rate_calculator.gd")
const OriginalRelicService = preload("res://scripts/rules/v2/original_relic_service.gd")


static func build(
		config: OriginalRuleConfig,
		skill_catalog: OriginalSkillCatalog,
		investigator: Dictionary,
		candidate_skill_ids: Array,
		selected_skill_id: String = "",
		difficulty: String = "normal",
		scenario_modifier: int = 0
	) -> Dictionary:
	var candidates: Array[Dictionary] = []
	var known_ids: Array[String] = []
	for skill_id_value in candidate_skill_ids:
		var skill_id := str(skill_id_value)
		if skill_id in known_ids:
			continue
		var skill := skill_catalog.get_skill(skill_id)
		if skill.is_empty():
			continue
		known_ids.append(skill_id)
		var ability_id := str(skill.get("ability_id", ""))
		var ability_value := int(investigator.get("abilities", {}).get(ability_id, 0))
		var skill_level := int(investigator.get("skills", {}).get(skill_id, {}).get("level", 0))
		var relic_modifier := OriginalRelicService.check_modifier(investigator, skill_id)
		var calculation := OriginalSuccessRateCalculator.calculate(
			config, ability_value, skill_level, difficulty,
			int(relic_modifier.get("amount", 0)), 0, scenario_modifier
		)
		var modifier_payload: Dictionary = calculation.get("modifiers", {}).duplicate(true)
		modifier_payload["relic"] = int(relic_modifier.get("amount", 0))
		modifier_payload["relic_label"] = str(relic_modifier.get("label", ""))
		candidates.append({
			"skill_id": skill_id,
			"display_name": str(skill.get("display_name", "")),
			"ability_id": ability_id,
			"ability_value": ability_value,
			"skill_level": skill_level,
			"raw_success_rate": int(calculation.get("raw_success_rate", 0)),
			"final_success_rate": int(calculation.get("final_success_rate", 0)),
			"modifiers": modifier_payload
		})
	var selected := {}
	for candidate in candidates:
		if str(candidate.get("skill_id", "")) == selected_skill_id:
			selected = candidate.duplicate(true)
			break
	return {
		"candidate_skill_ids": known_ids,
		"candidates": candidates,
		"selected_skill_id": str(selected.get("skill_id", "")),
		"selected_ability_id": str(selected.get("ability_id", "")),
		"selected_skill_level": int(selected.get("skill_level", 0)),
		"raw_success_rate": int(selected.get("raw_success_rate", 0)),
		"final_success_rate": int(selected.get("final_success_rate", 0)),
		"difficulty": difficulty,
		"scenario_modifier": scenario_modifier
	}
