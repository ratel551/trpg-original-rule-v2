class_name OriginalInvestigatorDraft
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalOccupationCatalog = preload("res://scripts/rules/v2/original_occupation_catalog.gd")
const OriginalAbilityAllocationCore = preload("res://scripts/rules/v2/original_ability_allocation_core.gd")
const OriginalSkillAllocationCore = preload("res://scripts/rules/v2/original_skill_allocation_core.gd")
const OriginalInvestigatorValidator = preload("res://scripts/rules/v2/original_investigator_validator.gd")
const OriginalInvestigatorFactory = preload("res://scripts/rules/v2/original_investigator_factory.gd")

var config: OriginalRuleConfig
var skill_catalog: OriginalSkillCatalog
var occupation_catalog: OriginalOccupationCatalog
var validator: OriginalInvestigatorValidator
var factory: OriginalInvestigatorFactory


func _init(
		config_value: OriginalRuleConfig = null,
		skill_catalog_value: OriginalSkillCatalog = null,
		occupation_catalog_value: OriginalOccupationCatalog = null
	) -> void:
	config = config_value if config_value != null else OriginalRuleConfig.new()
	skill_catalog = skill_catalog_value if skill_catalog_value != null else OriginalSkillCatalog.new()
	occupation_catalog = (
		occupation_catalog_value
		if occupation_catalog_value != null
		else OriginalOccupationCatalog.new(skill_catalog)
	)
	validator = OriginalInvestigatorValidator.new(config, skill_catalog, occupation_catalog)
	factory = OriginalInvestigatorFactory.new(config, skill_catalog, occupation_catalog)


func create() -> Dictionary:
	return {
		"draft_version": 2,
		"schema_major": 2,
		"name": "",
		"age": 28,
		"occupation_id": "",
		"abilities": OriginalAbilityAllocationCore.create_state(config),
		"skill_allocations": OriginalSkillAllocationCore.create_state()
	}


func set_name(draft: Dictionary, value: String) -> bool:
	if value.length() > config.integer("investigator_name_max_length"):
		return false
	draft["name"] = value
	return true


func set_age(draft: Dictionary, value: int) -> bool:
	if value < config.integer("investigator_age_min") or value > config.integer("investigator_age_max"):
		return false
	draft["age"] = value
	return true


func set_occupation(draft: Dictionary, occupation_id: String) -> bool:
	if not occupation_catalog.has_occupation(occupation_id):
		return false
	var changed := str(draft.get("occupation_id", "")) != occupation_id
	draft["occupation_id"] = occupation_id
	if changed:
		reset_skills(draft)
	return true


func increase_ability(draft: Dictionary, ability_id: String) -> bool:
	return OriginalAbilityAllocationCore.increase(
		config, draft.get("abilities", {}), ability_id
	)


func decrease_ability(draft: Dictionary, ability_id: String) -> bool:
	return OriginalAbilityAllocationCore.decrease(
		config, draft.get("abilities", {}), ability_id
	)


func reset_abilities(draft: Dictionary) -> void:
	draft["abilities"] = OriginalAbilityAllocationCore.create_state(config)


func allocate_occupation_skill(
		draft: Dictionary,
		skill_id: String,
		amount: int = 1
	) -> Dictionary:
	return _change_skill_allocation(draft, skill_id, OriginalSkillAllocationCore.OCCUPATION_POOL, amount)


func deallocate_occupation_skill(
		draft: Dictionary,
		skill_id: String,
		amount: int = 1
	) -> Dictionary:
	return _change_skill_allocation(draft, skill_id, OriginalSkillAllocationCore.OCCUPATION_POOL, -amount)


func allocate_free_skill(
		draft: Dictionary,
		skill_id: String,
		amount: int = 1
	) -> Dictionary:
	return _change_skill_allocation(draft, skill_id, OriginalSkillAllocationCore.FREE_POOL, amount)


func deallocate_free_skill(
		draft: Dictionary,
		skill_id: String,
		amount: int = 1
	) -> Dictionary:
	return _change_skill_allocation(draft, skill_id, OriginalSkillAllocationCore.FREE_POOL, -amount)


func reset_skills(draft: Dictionary) -> void:
	draft["skill_allocations"] = OriginalSkillAllocationCore.create_state()


func apply_recommended_build(draft: Dictionary) -> Dictionary:
	var occupation := occupation_catalog.get_occupation(str(draft.get("occupation_id", "")))
	if occupation.is_empty():
		return {"applied": false, "error": "occupation_required"}
	draft["abilities"] = occupation.get("recommended_abilities", {}).duplicate(true)
	draft["skill_allocations"] = {
		"occupation_allocations": occupation.get(
			"recommended_occupation_skill_allocations", {}
		).duplicate(true),
		"free_allocations": occupation.get(
			"recommended_free_skill_allocations", {}
		).duplicate(true)
	}
	var validation := validate_draft(draft)
	return {
		"applied": bool(validation.get("valid", false)) and bool(validation.get("complete", false)),
		"errors": validation.get("errors", []),
		"incomplete": validation.get("incomplete", [])
	}


func validate_draft(draft: Dictionary) -> Dictionary:
	var final_validation := validator.validate_final_draft(draft)
	var incomplete_codes := [
		"name_required", "occupation_required", "ability_bonus_points_incomplete",
		"ability_total_invalid", "occupation_points_incomplete", "free_points_incomplete"
	]
	var errors: Array[String] = []
	var incomplete: Array[String] = []
	for error_value in final_validation.get("errors", []):
		var error := str(error_value)
		if error in incomplete_codes:
			incomplete.append(error)
		else:
			errors.append(error)
	return {
		"valid": errors.is_empty(),
		"complete": errors.is_empty() and incomplete.is_empty(),
		"errors": errors,
		"incomplete": incomplete
	}


func can_finalize(draft: Dictionary) -> bool:
	return bool(validator.validate_final_draft(draft).get("valid", false))


func finalize(
		draft: Dictionary,
		investigator_id: String = "",
		timestamp: String = ""
	) -> Dictionary:
	return factory.create_from_draft(draft, investigator_id, timestamp)


func ability_points_remaining(draft: Dictionary) -> int:
	return OriginalAbilityAllocationCore.bonus_points_remaining(
		config, draft.get("abilities", {})
	)


func occupation_points_remaining(draft: Dictionary) -> int:
	return maxi(
		0,
		config.integer("occupation_skill_points")
		- _allocation_sum(draft, "occupation_allocations")
	)


func free_points_remaining(draft: Dictionary) -> int:
	return maxi(
		0,
		config.integer("free_skill_points")
		- _allocation_sum(draft, "free_allocations")
	)


func _change_skill_allocation(
		draft: Dictionary,
		skill_id: String,
		pool_id: String,
		delta: int
	) -> Dictionary:
	var occupation := occupation_catalog.get_occupation(str(draft.get("occupation_id", "")))
	if occupation.is_empty():
		return {"applied": false, "error": "occupation_required"}
	var allocations: Dictionary = draft.get("skill_allocations", {})
	var field := "occupation_allocations" if pool_id == OriginalSkillAllocationCore.OCCUPATION_POOL else "free_allocations"
	var current := int(allocations.get(field, {}).get(skill_id, 0))
	var requested := current + delta
	return OriginalSkillAllocationCore.set_allocation(
		config,
		allocations,
		skill_id,
		pool_id,
		requested,
		occupation.get("allowed_occupation_skills", []),
		skill_catalog.creation_skill_ids()
	)


static func _allocation_sum(draft: Dictionary, field: String) -> int:
	var total := 0
	for value in draft.get("skill_allocations", {}).get(field, {}).values():
		total += maxi(0, int(value))
	return total
