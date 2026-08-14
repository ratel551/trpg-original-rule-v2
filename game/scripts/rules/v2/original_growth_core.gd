class_name OriginalGrowthCore
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")

const BOUNDARY_KNOWLEDGE_ID := "boundary_knowledge"


static func register_used_skill(session: Dictionary, skill_id: String) -> bool:
	if skill_id.is_empty() or skill_id == BOUNDARY_KNOWLEDGE_ID:
		return false
	var used: Array = _used_skill_ids(session)
	if skill_id in used:
		return false
	used.append(skill_id)
	if session.get("progression") is Dictionary:
		session.progression["used_skills_current_scenario"] = used
	else:
		session["used_skill_ids"] = used
	return true


static func add_growth_points(investigator: Dictionary, amount: int) -> int:
	var before := _growth_points(investigator)
	var after := before + maxi(0, amount)
	_set_growth_points(investigator, after)
	return after


static func growth_cost(config: OriginalRuleConfig, current_level: int) -> int:
	return config.growth_cost(current_level)


static func is_creation_level_valid(
		config: OriginalRuleConfig,
		level: int
	) -> bool:
	return (
		level >= config.integer("skill_min")
		and level <= config.integer("creation_skill_cap")
	)


static func can_grow(
		config: OriginalRuleConfig,
		investigator: Dictionary,
		session: Dictionary,
		skill_id: String
	) -> bool:
	if skill_id.is_empty() or skill_id == BOUNDARY_KNOWLEDGE_ID:
		return false
	if skill_id not in _used_skill_ids(session):
		return false
	var skills: Dictionary = investigator.get("skills", {})
	if not skills.has(skill_id):
		return false
	var level := _skill_level(skills.get(skill_id), config)
	if level < config.integer("skill_min") or level >= config.integer("skill_max"):
		return false
	var skill_value: Variant = skills.get(skill_id)
	if (
		skill_value is Dictionary
		and not bool(skill_value.get("master_snapshot", {}).get("growth_allowed", true))
	):
		return false
	var cost := growth_cost(config, level)
	return cost >= 0 and _growth_points(investigator) >= cost


static func spend_for_skill(
		config: OriginalRuleConfig,
		investigator: Dictionary,
		session: Dictionary,
		skill_id: String
	) -> Dictionary:
	if not can_grow(config, investigator, session, skill_id):
		return {"applied": false, "skill_id": skill_id}
	var skills: Dictionary = investigator.get("skills", {})
	var skill_value: Variant = skills.get(skill_id)
	var before := _skill_level(skill_value, config)
	var cost := growth_cost(config, before)
	var after := mini(config.integer("skill_max"), before + 1)
	if skill_value is Dictionary:
		skill_value["level"] = after
		skill_value["growth_levels"] = int(skill_value.get("growth_levels", 0)) + 1
		skill_value["growth_points_spent"] = int(skill_value.get("growth_points_spent", 0)) + cost
		skills[skill_id] = skill_value
	else:
		skills[skill_id] = after
	investigator["skills"] = skills
	_set_growth_points(investigator, _growth_points(investigator) - cost)
	return {
		"applied": true,
		"skill_id": skill_id,
		"before": before,
		"after": after,
		"cost": cost,
		"remaining_growth_points": _growth_points(investigator)
	}


static func completed_scenario_eligibility(investigator: Dictionary) -> Dictionary:
	var eligible: Array = investigator.get("progression", {}).get(
		"growth_eligible_skill_ids", []
	)
	if eligible.is_empty():
		var history: Array = investigator.get("scenario_history", [])
		if not history.is_empty() and history.back() is Dictionary:
			eligible = history.back().get("used_skill_ids", [])
	return {
		"used_skill_ids": eligible.duplicate(true)
	}


static func _used_skill_ids(container: Dictionary) -> Array:
	if container.get("progression") is Dictionary:
		return container.progression.get("used_skills_current_scenario", [])
	return container.get("used_skill_ids", [])


static func _growth_points(investigator: Dictionary) -> int:
	if investigator.get("progression") is Dictionary:
		return maxi(0, int(investigator.progression.get("unspent_growth_points", 0)))
	return maxi(0, int(investigator.get("growth_points", 0)))


static func _set_growth_points(investigator: Dictionary, value: int) -> void:
	if investigator.get("progression") is Dictionary:
		investigator.progression["unspent_growth_points"] = maxi(0, value)
	else:
		investigator["growth_points"] = maxi(0, value)


static func _skill_level(value: Variant, config: OriginalRuleConfig) -> int:
	if value is Dictionary:
		return int(value.get("level", config.integer("skill_min")))
	return int(value)
