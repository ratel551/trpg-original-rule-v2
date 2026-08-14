class_name OriginalAbilityAllocationCore
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const ABILITY_IDS := ["body", "agility", "sense", "intellect", "will", "social"]


static func create_state(config: OriginalRuleConfig) -> Dictionary:
	var abilities := {}
	for ability_id in ABILITY_IDS:
		abilities[ability_id] = config.integer("creation_ability_base")
	return abilities


static func bonus_points_used(config: OriginalRuleConfig, abilities: Dictionary) -> int:
	var total := 0
	for ability_id in ABILITY_IDS:
		total += maxi(
			0,
			int(abilities.get(ability_id, config.integer("creation_ability_base")))
			- config.integer("creation_ability_base")
		)
	return total


static func bonus_points_remaining(config: OriginalRuleConfig, abilities: Dictionary) -> int:
	return maxi(
		0,
		config.integer("creation_bonus_points") - bonus_points_used(config, abilities)
	)


static func increase(
		config: OriginalRuleConfig,
		abilities: Dictionary,
		ability_id: String
	) -> bool:
	if ability_id not in ABILITY_IDS or bonus_points_remaining(config, abilities) <= 0:
		return false
	var current := int(abilities.get(ability_id, config.integer("creation_ability_base")))
	if current >= config.integer("creation_ability_cap"):
		return false
	abilities[ability_id] = current + 1
	return true


static func decrease(
		config: OriginalRuleConfig,
		abilities: Dictionary,
		ability_id: String
	) -> bool:
	if ability_id not in ABILITY_IDS:
		return false
	var current := int(abilities.get(ability_id, config.integer("creation_ability_base")))
	if current <= config.integer("creation_ability_base"):
		return false
	abilities[ability_id] = current - 1
	return true


static func validate_final(config: OriginalRuleConfig, abilities: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	for key in abilities.keys():
		if str(key) not in ABILITY_IDS:
			errors.append("unknown_ability:%s" % key)
	for ability_id in ABILITY_IDS:
		if not abilities.has(ability_id):
			errors.append("missing_ability:%s" % ability_id)
			continue
		var value := int(abilities.get(ability_id, 0))
		if (
			value < config.integer("creation_ability_base")
			or value > config.integer("creation_ability_cap")
		):
			errors.append("ability_out_of_creation_range:%s" % ability_id)
	var used := bonus_points_used(config, abilities)
	if used != config.integer("creation_bonus_points"):
		errors.append("ability_bonus_points_incomplete")
	var expected_total := (
		ABILITY_IDS.size() * config.integer("creation_ability_base")
		+ config.integer("creation_bonus_points")
	)
	var actual_total := 0
	for ability_id in ABILITY_IDS:
		actual_total += int(abilities.get(ability_id, 0))
	if actual_total != expected_total:
		errors.append("ability_total_invalid")
	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"bonus_points_used": used,
		"bonus_points_remaining": maxi(0, config.integer("creation_bonus_points") - used),
		"total": actual_total
	}
