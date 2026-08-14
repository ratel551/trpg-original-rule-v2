class_name OriginalSkillAllocationCore
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const BOUNDARY_KNOWLEDGE_ID := "boundary_knowledge"
const OCCUPATION_POOL := "occupation"
const FREE_POOL := "free"


static func create_state() -> Dictionary:
	return {
		"occupation_allocations": {},
		"free_allocations": {}
	}


static func set_allocation(
		config: OriginalRuleConfig,
		state: Dictionary,
		skill_id: String,
		pool_id: String,
		points: int,
		occupation_skill_ids: Array,
		normal_skill_ids: Array
	) -> Dictionary:
	if skill_id.is_empty() or skill_id == BOUNDARY_KNOWLEDGE_ID:
		return _failure(skill_id, pool_id, "skill_not_allocatable")
	if points < 0:
		return _failure(skill_id, pool_id, "negative_allocation")
	if pool_id == OCCUPATION_POOL and skill_id not in occupation_skill_ids:
		return _failure(skill_id, pool_id, "not_an_occupation_skill")
	if pool_id == FREE_POOL and skill_id not in normal_skill_ids:
		return _failure(skill_id, pool_id, "not_a_normal_skill")
	if pool_id != OCCUPATION_POOL and pool_id != FREE_POOL:
		return _failure(skill_id, pool_id, "unknown_pool")

	var occupation: Dictionary = state.get("occupation_allocations", {}).duplicate(true)
	var free: Dictionary = state.get("free_allocations", {}).duplicate(true)
	var target: Dictionary = occupation if pool_id == OCCUPATION_POOL else free
	target[skill_id] = points
	var total_level := int(occupation.get(skill_id, 0)) + int(free.get(skill_id, 0))
	if total_level > config.integer("creation_skill_cap"):
		return _failure(skill_id, pool_id, "creation_skill_cap_exceeded")
	var pool_limit := (
		config.integer("occupation_skill_points")
		if pool_id == OCCUPATION_POOL
		else config.integer("free_skill_points")
	)
	if _sum_allocations(target) > pool_limit:
		return _failure(skill_id, pool_id, "pool_points_exceeded")

	state["occupation_allocations"] = occupation
	state["free_allocations"] = free
	return {
		"applied": true,
		"skill_id": skill_id,
		"pool": pool_id,
		"points": points,
		"skill_level": total_level,
		"occupation_points_used": _sum_allocations(occupation),
		"free_points_used": _sum_allocations(free)
	}


static func skill_level(state: Dictionary, skill_id: String) -> int:
	return (
		int(state.get("occupation_allocations", {}).get(skill_id, 0))
		+ int(state.get("free_allocations", {}).get(skill_id, 0))
	)


static func validate_final(config: OriginalRuleConfig, state: Dictionary) -> Dictionary:
	var occupation: Dictionary = state.get("occupation_allocations", {})
	var free: Dictionary = state.get("free_allocations", {})
	var occupation_used := _sum_allocations(occupation)
	var free_used := _sum_allocations(free)
	var errors: Array[String] = []
	if occupation_used != config.integer("occupation_skill_points"):
		errors.append("occupation_points_incomplete")
	if free_used != config.integer("free_skill_points"):
		errors.append("free_points_incomplete")
	var skill_ids: Array = occupation.keys()
	for skill_id in free.keys():
		if skill_id not in skill_ids:
			skill_ids.append(skill_id)
	for skill_id in skill_ids:
		if str(skill_id) == BOUNDARY_KNOWLEDGE_ID:
			errors.append("boundary_knowledge_allocated")
		elif skill_level(state, str(skill_id)) > config.integer("creation_skill_cap"):
			errors.append("creation_skill_cap_exceeded:%s" % skill_id)
	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"occupation_points_used": occupation_used,
		"free_points_used": free_used
	}


static func _sum_allocations(allocations: Dictionary) -> int:
	var total := 0
	for value in allocations.values():
		total += maxi(0, int(value))
	return total


static func _failure(skill_id: String, pool_id: String, error: String) -> Dictionary:
	return {
		"applied": false,
		"skill_id": skill_id,
		"pool": pool_id,
		"error": error
	}
