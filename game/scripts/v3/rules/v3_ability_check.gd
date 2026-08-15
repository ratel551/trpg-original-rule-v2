class_name V3AbilityCheck
extends RefCounted

static func success_rate(ability_value: int, modifier: int, difficulty: int) -> int:
	return clampi(25 + ability_value * 8 + modifier - difficulty, 5, 95)

static func difficulty_value(difficulty: Variant) -> int:
	if difficulty is int or difficulty is float:
		return int(difficulty)
	return int(V3RuleConfig.rules().get("difficulty", {}).get(str(difficulty), 10))

static func resolve(check_id: String, ability_id: String, ability_value: int, modifier: int, difficulty: Variant, random_source: V3RandomSource) -> Dictionary:
	var rate := success_rate(ability_value, modifier, difficulty_value(difficulty))
	var roll := random_source.d100()
	return {
		"check_id": check_id,
		"ability": ability_id,
		"ability_value": ability_value,
		"success_rate": rate,
		"roll": roll,
		"success": roll <= rate
	}
