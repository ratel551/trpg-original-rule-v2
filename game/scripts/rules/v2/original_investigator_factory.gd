class_name OriginalInvestigatorFactory
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalOccupationCatalog = preload("res://scripts/rules/v2/original_occupation_catalog.gd")
const OriginalInvestigatorValidator = preload("res://scripts/rules/v2/original_investigator_validator.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")

var config: OriginalRuleConfig
var skill_catalog: OriginalSkillCatalog
var occupation_catalog: OriginalOccupationCatalog
var validator: OriginalInvestigatorValidator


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


func create_from_draft(
		draft: Dictionary,
		investigator_id: String = "",
		timestamp: String = ""
	) -> Dictionary:
	var validation := validator.validate_final_draft(draft)
	if not bool(validation.get("valid", false)):
		return {"success": false, "errors": validation.get("errors", [])}
	var occupation := occupation_catalog.get_occupation(str(draft.get("occupation_id", "")))
	var allocations: Dictionary = draft.get("skill_allocations", {})
	var occupation_allocations: Dictionary = allocations.get("occupation_allocations", {})
	var free_allocations: Dictionary = allocations.get("free_allocations", {})
	var skills := {}
	for skill in skill_catalog.skills:
		var skill_id := str(skill.get("id", ""))
		var occupation_points := int(occupation_allocations.get(skill_id, 0))
		var free_points := int(free_allocations.get(skill_id, 0))
		skills[skill_id] = {
			"level": occupation_points + free_points,
			"occupation_points": occupation_points,
			"free_points": free_points,
			"growth_levels": 0,
			"growth_points_spent": 0,
			"master_snapshot": skill_catalog.snapshot_for(skill_id)
		}
	var abilities: Dictionary = draft.get("abilities", {}).duplicate(true)
	var created_at := timestamp if not timestamp.is_empty() else Time.get_datetime_string_from_system(true)
	var resolved_id := investigator_id if not investigator_id.is_empty() else _make_id()
	var vitality_max := OriginalInvestigatorCore.vitality_max(config, int(abilities.get("body", 0)))
	var focus_max := OriginalInvestigatorCore.focus_max(config, int(abilities.get("will", 0)))
	var investigator := {
		"investigator_data_version": 2,
		"ruleset_id": "original_rule_system_v1",
		"schema_major": 2,
		"investigator_id": resolved_id,
		"name": str(draft.get("name", "")).strip_edges(),
		"age": int(draft.get("age", 0)),
		"occupation_id": str(occupation.get("id", "")),
		"occupation_display_name": str(occupation.get("display_name", "")),
		"occupation_snapshot": occupation.duplicate(true),
		"abilities": abilities,
		"skills": skills,
		"derived": {
			"vitality_max": vitality_max,
			"vitality_current": vitality_max,
			"focus_max": focus_max,
			"focus_current": focus_max,
			"erosion": config.integer("erosion_min"),
			"boundary_knowledge": config.integer("boundary_knowledge_min")
		},
		"progression": {
			"unspent_growth_points": 0,
			"used_skills_current_scenario": [],
			"growth_eligible_skill_ids": [],
			"last_completed_scenario_key": "",
			"relic_reward_ledger": {}
		},
		"inventory": {
			"weapon": "",
			"armor": "",
			"tools": [],
			"relic": "",
			"relics": [],
			"consumables": []
		},
		"magic": {"learned_magic_ids": []},
		"statuses": [],
		"scenario_history": [],
		"loss": {
			"is_lost": false,
			"loss_reason": "",
			"lost_at": "",
			"lost_scenario_id": ""
		},
		"created_at": created_at,
		"updated_at": created_at
	}
	var investigator_validation := validator.validate_investigator(investigator)
	if not bool(investigator_validation.get("valid", false)):
		return {"success": false, "errors": investigator_validation.get("errors", [])}
	return {"success": true, "errors": [], "investigator": investigator}


static func _make_id() -> String:
	return "investigator_v2_%d" % Time.get_ticks_usec()
