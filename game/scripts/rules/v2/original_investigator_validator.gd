class_name OriginalInvestigatorValidator
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalOccupationCatalog = preload("res://scripts/rules/v2/original_occupation_catalog.gd")
const OriginalAbilityAllocationCore = preload("res://scripts/rules/v2/original_ability_allocation_core.gd")
const OriginalSkillAllocationCore = preload("res://scripts/rules/v2/original_skill_allocation_core.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")

var config: OriginalRuleConfig
var skill_catalog: OriginalSkillCatalog
var occupation_catalog: OriginalOccupationCatalog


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


func validate_final_draft(draft: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var name := str(draft.get("name", "")).strip_edges()
	if name.is_empty():
		errors.append("name_required")
	elif name.length() > config.integer("investigator_name_max_length"):
		errors.append("name_too_long")
	var age := int(draft.get("age", 0))
	if age < config.integer("investigator_age_min") or age > config.integer("investigator_age_max"):
		errors.append("age_out_of_range")
	var occupation_id := str(draft.get("occupation_id", ""))
	var occupation := occupation_catalog.get_occupation(occupation_id)
	if occupation.is_empty():
		errors.append("occupation_required")
	var abilities_value: Variant = draft.get("abilities", {})
	if not abilities_value is Dictionary:
		errors.append("abilities_must_be_object")
	else:
		_append_errors(errors, OriginalAbilityAllocationCore.validate_final(
			config, abilities_value
		).get("errors", []))
	var allocations_value: Variant = draft.get("skill_allocations", {})
	if not allocations_value is Dictionary:
		errors.append("skill_allocations_must_be_object")
	else:
		_validate_skill_allocations(errors, allocations_value, occupation)
	return {"valid": errors.is_empty(), "errors": errors}


func validate_investigator(
		investigator: Dictionary,
		require_current_master: bool = true,
		verify_derived_formula: bool = true
	) -> Dictionary:
	var errors: Array[String] = []
	if int(investigator.get("schema_major", 0)) != 2:
		errors.append("schema_major_must_be_2")
	if str(investigator.get("ruleset_id", "")) != "original_rule_system_v1":
		errors.append("ruleset_id_invalid")
	if str(investigator.get("investigator_id", "")).is_empty():
		errors.append("investigator_id_required")
	var name := str(investigator.get("name", "")).strip_edges()
	if name.is_empty() or name.length() > config.integer("investigator_name_max_length"):
		errors.append("investigator_name_invalid")
	var age := int(investigator.get("age", 0))
	if age < config.integer("investigator_age_min") or age > config.integer("investigator_age_max"):
		errors.append("investigator_age_invalid")
	if str(investigator.get("occupation_id", "")).is_empty():
		errors.append("investigator_occupation_id_required")
	if str(investigator.get("occupation_display_name", "")).strip_edges().is_empty():
		errors.append("investigator_occupation_display_name_required")
	var abilities: Variant = investigator.get("abilities", {})
	if not abilities is Dictionary:
		errors.append("investigator_abilities_invalid")
	else:
		_validate_saved_abilities(errors, abilities)
	var skills: Variant = investigator.get("skills", {})
	if not skills is Dictionary:
		errors.append("investigator_skills_invalid")
	else:
		_validate_saved_skills(errors, skills, require_current_master)
	var derived: Variant = investigator.get("derived", {})
	if not derived is Dictionary:
		errors.append("investigator_derived_invalid")
	else:
		_validate_derived(errors, derived, abilities if abilities is Dictionary else {}, verify_derived_formula)
	_validate_container_shapes(errors, investigator)
	var loss: Variant = investigator.get("loss", {})
	if not loss is Dictionary:
		errors.append("investigator_loss_invalid")
	elif bool(loss.get("is_lost", false)) and not OriginalLossReason.is_valid(str(loss.get("loss_reason", ""))):
		errors.append("investigator_loss_reason_invalid")
	if str(investigator.get("created_at", "")).is_empty():
		errors.append("created_at_required")
	if str(investigator.get("updated_at", "")).is_empty():
		errors.append("updated_at_required")
	return {"valid": errors.is_empty(), "errors": errors}


func _validate_skill_allocations(
		errors: Array[String],
		allocations: Dictionary,
		occupation: Dictionary
	) -> void:
	var occupation_allocations: Variant = allocations.get("occupation_allocations", {})
	var free_allocations: Variant = allocations.get("free_allocations", {})
	if not occupation_allocations is Dictionary or not free_allocations is Dictionary:
		errors.append("skill_allocation_pools_must_be_objects")
		return
	var allowed: Array = occupation.get("allowed_occupation_skills", [])
	var creation_ids := skill_catalog.creation_skill_ids()
	for pool_value in [occupation_allocations, free_allocations]:
		for skill_id_value in pool_value.keys():
			var skill_id := str(skill_id_value)
			if skill_id == "boundary_knowledge":
				errors.append("boundary_knowledge_not_allocatable")
				continue
			var skill := skill_catalog.get_skill(skill_id)
			if skill.is_empty():
				errors.append("unknown_skill:%s" % skill_id)
			elif not bool(skill.get("creation_allowed", false)):
				errors.append("skill_not_creation_allowed:%s" % skill_id)
			if int(pool_value.get(skill_id_value, 0)) < 0:
				errors.append("negative_skill_allocation:%s" % skill_id)
	for skill_id_value in occupation_allocations.keys():
		if str(skill_id_value) not in allowed:
			errors.append("occupation_skill_not_allowed:%s" % skill_id_value)
	for skill_id_value in free_allocations.keys():
		if str(skill_id_value) not in creation_ids:
			errors.append("free_skill_not_allowed:%s" % skill_id_value)
	_append_errors(errors, OriginalSkillAllocationCore.validate_final(
		config, allocations
	).get("errors", []))
	var all_ids: Array = occupation_allocations.keys()
	for skill_id in free_allocations.keys():
		if skill_id not in all_ids:
			all_ids.append(skill_id)
	for skill_id_value in all_ids:
		var level := OriginalSkillAllocationCore.skill_level(allocations, str(skill_id_value))
		if level < 0 or level > config.integer("creation_skill_cap"):
			errors.append("creation_skill_level_invalid:%s" % skill_id_value)


func _validate_saved_abilities(errors: Array[String], abilities: Dictionary) -> void:
	for ability_id in OriginalAbilityAllocationCore.ABILITY_IDS:
		if not abilities.has(ability_id):
			errors.append("missing_saved_ability:%s" % ability_id)
			continue
		var value := int(abilities.get(ability_id, 0))
		if value < config.integer("ability_min") or value > config.integer("ability_max"):
			errors.append("saved_ability_out_of_range:%s" % ability_id)
	for key in abilities.keys():
		if str(key) not in OriginalAbilityAllocationCore.ABILITY_IDS:
			errors.append("unknown_saved_ability:%s" % key)


func _validate_saved_skills(
		errors: Array[String],
		skills: Dictionary,
		require_current_master: bool
	) -> void:
	if require_current_master:
		for current_skill_id in skill_catalog.all_skill_ids():
			if not skills.has(current_skill_id):
				errors.append("missing_saved_skill:%s" % current_skill_id)
	for skill_id_value in skills.keys():
		var skill_id := str(skill_id_value)
		var value: Variant = skills.get(skill_id_value)
		if skill_id == "boundary_knowledge":
			errors.append("boundary_knowledge_must_not_be_saved_as_skill")
		if require_current_master and not skill_catalog.has_skill(skill_id):
			errors.append("unknown_saved_skill:%s" % skill_id)
		if not value is Dictionary:
			errors.append("saved_skill_must_be_object:%s" % skill_id)
			continue
		var entry: Dictionary = value
		var level := int(entry.get("level", -1))
		var occupation_points := int(entry.get("occupation_points", -1))
		var free_points := int(entry.get("free_points", -1))
		var growth_levels := int(entry.get("growth_levels", -1))
		var growth_points_spent := int(entry.get("growth_points_spent", -1))
		if occupation_points < 0 or free_points < 0 or growth_levels < 0 or growth_points_spent < 0:
			errors.append("saved_skill_breakdown_negative:%s" % skill_id)
		if level != occupation_points + free_points + growth_levels:
			errors.append("saved_skill_level_mismatch:%s" % skill_id)
		if level < config.integer("skill_min") or level > config.integer("skill_max"):
			errors.append("saved_skill_level_out_of_range:%s" % skill_id)


func _validate_derived(
		errors: Array[String],
		derived: Dictionary,
		abilities: Dictionary,
		verify_formula: bool
	) -> void:
	for key in [
		"vitality_max", "vitality_current", "focus_max", "focus_current",
		"erosion", "boundary_knowledge"
	]:
		if not derived.has(key):
			errors.append("missing_derived_value:%s" % key)
	if int(derived.get("vitality_current", -1)) < 0 or int(derived.get("vitality_current", 0)) > int(derived.get("vitality_max", -1)):
		errors.append("vitality_current_invalid")
	if int(derived.get("focus_current", -1)) < 0 or int(derived.get("focus_current", 0)) > int(derived.get("focus_max", -1)):
		errors.append("focus_current_invalid")
	if int(derived.get("erosion", -1)) < config.integer("erosion_min") or int(derived.get("erosion", 0)) > config.integer("erosion_max"):
		errors.append("erosion_invalid")
	if int(derived.get("boundary_knowledge", -1)) < config.integer("boundary_knowledge_min") or int(derived.get("boundary_knowledge", 0)) > config.integer("boundary_knowledge_max"):
		errors.append("boundary_knowledge_invalid")
	if verify_formula and not abilities.is_empty():
		if int(derived.get("vitality_max", -1)) != OriginalInvestigatorCore.vitality_max(config, int(abilities.get("body", 0))):
			errors.append("vitality_max_formula_mismatch")
		if int(derived.get("focus_max", -1)) != OriginalInvestigatorCore.focus_max(config, int(abilities.get("will", 0))):
			errors.append("focus_max_formula_mismatch")


static func _validate_container_shapes(errors: Array[String], investigator: Dictionary) -> void:
	if not investigator.get("progression", {}) is Dictionary:
		errors.append("progression_invalid")
	else:
		var progression: Dictionary = investigator.get("progression", {})
		if int(progression.get("unspent_growth_points", -1)) < 0:
			errors.append("unspent_growth_points_invalid")
		if not progression.get("used_skills_current_scenario", []) is Array:
			errors.append("used_skills_current_scenario_invalid")
		if progression.has("growth_eligible_skill_ids") and not progression.get("growth_eligible_skill_ids") is Array:
			errors.append("growth_eligible_skill_ids_invalid")
		if not progression.get("relic_reward_ledger", {}) is Dictionary:
			errors.append("relic_reward_ledger_invalid")
	var inventory: Variant = investigator.get("inventory", {})
	if not inventory is Dictionary:
		errors.append("inventory_invalid")
	else:
		for key in ["tools", "consumables", "relics"]:
			if not inventory.get(key, []) is Array:
				errors.append("inventory_%s_invalid" % key)
		var relic_ids: Array[String] = []
		for relic_value in inventory.get("relics", []):
			if not relic_value is Dictionary:
				errors.append("inventory_relic_entry_invalid")
				continue
			var relic: Dictionary = relic_value
			for field in ["id", "display_name", "description", "rarity", "effect", "source_scenario", "acquired_at"]:
				if not relic.has(field): errors.append("inventory_relic_field_required:%s" % field)
			var relic_id := str(relic.get("id", ""))
			if relic_id.is_empty() or relic_id in relic_ids: errors.append("inventory_relic_id_invalid:%s" % relic_id)
			relic_ids.append(relic_id)
		var equipped_relic := str(inventory.get("relic", ""))
		if not equipped_relic.is_empty() and equipped_relic not in relic_ids:
			errors.append("equipped_relic_not_owned:%s" % equipped_relic)
	var magic: Variant = investigator.get("magic", {})
	if not magic is Dictionary or not magic.get("learned_magic_ids", []) is Array:
		errors.append("magic_invalid")
	if not investigator.get("statuses", []) is Array:
		errors.append("statuses_invalid")
	if not investigator.get("scenario_history", []) is Array:
		errors.append("scenario_history_invalid")


static func _append_errors(target: Array[String], values: Variant) -> void:
	if not values is Array:
		return
	for value in values:
		target.append(str(value))
