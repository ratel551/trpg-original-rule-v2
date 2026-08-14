class_name ScenarioV2Validator
extends RefCounted

const OriginalAbilityAllocationCore = preload("res://scripts/rules/v2/original_ability_allocation_core.gd")
const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")

const REQUIRED_ROOT := [
	"schema_version", "schema_major", "ruleset_id", "scenario_id",
	"scenario_version", "title", "summary", "initial_scene_id",
	"scenes", "checks", "endings"
]
const CHECK_TYPES := ["original_check", "skill_any", "automatic_success", "automatic_failure"]
const OUTCOME_IDS := ["resonance", "connection", "severance", "erosion"]
const EFFECT_TYPES := [
	"modify_vitality", "modify_focus", "modify_erosion",
	"modify_boundary_knowledge", "add_status", "remove_status",
	"add_item", "remove_item", "learn_magic", "add_growth_points",
	"set_flag", "unset_flag", "set_scenario_state", "apply_loss",
	"recover_downed", "page_fragment_hook", "modify_nox_affinity",
	"ending_archive_hook"
]
const CONDITION_TYPES := [
	"all", "any", "not", "flag_equals", "resource_compare",
	"status_present", "item_present", "used_skill", "investigator_active"
]
const COMPARISON_OPERATORS := ["eq", "ne", "gt", "gte", "lt", "lte"]
const LOSS_REASONS := [
	"death", "mental_collapse", "erosion_transformation", "disappearance",
	"otherworld_remaining", "scenario_specific"
]

var config := OriginalRuleConfig.new()
var skill_catalog := OriginalSkillCatalog.new()


func validate(scenario: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not scenario is Dictionary:
		return ["root_must_be_object"]
	for key in REQUIRED_ROOT:
		if not scenario.has(key):
			errors.append("missing_root_field:%s" % key)
	if str(scenario.get("schema_version", "")) != "2.0":
		errors.append("invalid_schema_version")
	if int(scenario.get("schema_major", -1)) != 2:
		errors.append("invalid_schema_major")
	if str(scenario.get("ruleset_id", "")) != "original_rule_system_v1":
		errors.append("invalid_ruleset_id")
	for key in ["scenario_id", "scenario_version", "title", "initial_scene_id"]:
		if str(scenario.get(key, "")).strip_edges().is_empty():
			errors.append("empty_root_field:%s" % key)
	if not scenario.get("scenes", null) is Array or scenario.get("scenes", []).is_empty():
		errors.append("scenes_must_be_non_empty_array")
		return errors
	if not scenario.get("checks", null) is Array:
		errors.append("checks_must_be_array")
	if not scenario.get("endings", null) is Array or scenario.get("endings", []).is_empty():
		errors.append("endings_must_be_non_empty_array")
		return errors

	var scene_ids := _collect_ids(scenario.get("scenes", []), "scene_id", "scene", errors)
	var check_ids := _collect_ids(scenario.get("checks", []), "check_id", "check", errors)
	var ending_ids := _collect_ids(scenario.get("endings", []), "ending_id", "ending", errors)
	var status_ids := _collect_ids(scenario.get("statuses", []), "status_id", "status", errors)
	var item_ids := _collect_ids(scenario.get("items", []), "item_id", "item", errors)
	var magic_ids := _collect_ids(scenario.get("magic", []), "magic_id", "magic", errors)
	if str(scenario.get("initial_scene_id", "")) not in scene_ids:
		errors.append("missing_initial_scene_reference:%s" % scenario.get("initial_scene_id", ""))

	for check_value in scenario.get("checks", []):
		_validate_check(check_value, scene_ids, ending_ids, status_ids, item_ids, magic_ids, errors)
	var choice_ids: Array[String] = []
	for scene_value in scenario.get("scenes", []):
		_validate_scene(scene_value, scene_ids, check_ids, ending_ids, status_ids, item_ids, magic_ids, choice_ids, errors)
	for ending_value in scenario.get("endings", []):
		_validate_ending(ending_value, status_ids, item_ids, magic_ids, errors)
	if scenario.has("erosion_breakpoint"):
		var breakpoint_definition: Variant = scenario.get("erosion_breakpoint")
		if not breakpoint_definition is Dictionary:
			errors.append("erosion_breakpoint_must_be_object")
		else:
			_validate_effects(breakpoint_definition.get("effects", null), status_ids, item_ids, magic_ids, errors)
	_validate_reachability(scenario, scene_ids, errors)
	return errors


func _validate_scene(
		value: Variant, scene_ids: Array[String], check_ids: Array[String],
		ending_ids: Array[String], status_ids: Array[String], item_ids: Array[String],
		magic_ids: Array[String], choice_ids: Array[String], errors: Array[String]
	) -> void:
	if not value is Dictionary:
		errors.append("scene_must_be_object")
		return
	var scene: Dictionary = value
	var scene_id := str(scene.get("scene_id", ""))
	for field in ["title", "text"]:
		if not scene.has(field) or not scene.get(field) is String:
			errors.append("scene_missing_string:%s:%s" % [scene_id, field])
	if not scene.get("choices", null) is Array:
		errors.append("scene_choices_must_be_array:%s" % scene_id)
		return
	_validate_conditions(scene.get("conditions", []), status_ids, item_ids, errors)
	_validate_effects(scene.get("enter_effects", []), status_ids, item_ids, magic_ids, errors)
	for choice_value in scene.get("choices", []):
		if not choice_value is Dictionary:
			errors.append("choice_must_be_object:%s" % scene_id)
			continue
		var choice: Dictionary = choice_value
		var choice_id := str(choice.get("choice_id", ""))
		if choice_id.is_empty():
			errors.append("choice_missing_id:%s" % scene_id)
		elif choice_id in choice_ids:
			errors.append("duplicate_choice_id:%s" % choice_id)
		else:
			choice_ids.append(choice_id)
		if str(choice.get("text", "")).is_empty():
			errors.append("choice_missing_text:%s" % choice_id)
		_validate_conditions(choice.get("conditions", []), status_ids, item_ids, errors)
		_validate_effects(choice.get("effects", []), status_ids, item_ids, magic_ids, errors)
		_validate_destination(choice, scene_ids, ending_ids, "choice:%s" % choice_id, errors)
		var check_id := str(choice.get("check_id", ""))
		if not check_id.is_empty() and check_id not in check_ids:
			errors.append("missing_check_reference:%s" % check_id)
		if check_id.is_empty() and not _has_destination(choice) and choice.get("effects", []).is_empty():
			errors.append("choice_has_no_action:%s" % choice_id)


func _validate_check(
		value: Variant, scene_ids: Array[String], ending_ids: Array[String],
		status_ids: Array[String], item_ids: Array[String], magic_ids: Array[String],
		errors: Array[String]
	) -> void:
	if not value is Dictionary:
		errors.append("check_must_be_object")
		return
	var check: Dictionary = value
	var check_id := str(check.get("check_id", ""))
	var check_type := str(check.get("type", ""))
	if check_type not in CHECK_TYPES:
		errors.append("invalid_check_type:%s:%s" % [check_id, check_type])
	if str(check.get("difficulty", "")) not in OriginalRuleConfig.REQUIRED_DIFFICULTIES:
		errors.append("invalid_difficulty:%s" % check_id)
	if check.has("scenario_modifier") and not _is_integer_number(check.get("scenario_modifier")):
		errors.append("scenario_modifier_must_be_integer:%s" % check_id)
	_validate_modifiers(check.get("modifiers", []), check_id, errors)
	if check_type == "original_check":
		_validate_ability(str(check.get("ability_id", "")), check_id, errors)
		_validate_skill(str(check.get("skill_id", "")), check_id, errors)
	elif check_type == "skill_any":
		var skill_ids: Variant = check.get("skill_ids", [])
		if not skill_ids is Array or skill_ids.is_empty():
			errors.append("skill_any_requires_skills:%s" % check_id)
		else:
			var seen: Array[String] = []
			for skill_id_value in skill_ids:
				var skill_id := str(skill_id_value)
				_validate_skill(skill_id, check_id, errors)
				if skill_id in seen:
					errors.append("duplicate_skill_option:%s:%s" % [check_id, skill_id])
				seen.append(skill_id)
	elif check_type in ["automatic_success", "automatic_failure"]:
		if check.has("skill_id") or check.has("skill_ids") or check.has("ability_id"):
			errors.append("automatic_check_must_not_define_skill:%s" % check_id)
	var outcomes: Variant = check.get("outcomes", null)
	if not outcomes is Dictionary:
		errors.append("check_outcomes_must_be_object:%s" % check_id)
		return
	for outcome_id in OUTCOME_IDS:
		if not outcomes.has(outcome_id):
			errors.append("missing_outcome:%s:%s" % [check_id, outcome_id])
			continue
		var outcome: Variant = outcomes.get(outcome_id)
		if not outcome is Dictionary:
			errors.append("outcome_must_be_object:%s:%s" % [check_id, outcome_id])
			continue
		if not outcome.has("text") or not outcome.get("text") is String:
			errors.append("outcome_missing_text:%s:%s" % [check_id, outcome_id])
		_validate_effects(outcome.get("effects", []), status_ids, item_ids, magic_ids, errors)
		_validate_destination(outcome, scene_ids, ending_ids, "outcome:%s:%s" % [check_id, outcome_id], errors)
	for key in outcomes.keys():
		if str(key) not in OUTCOME_IDS:
			errors.append("unknown_outcome:%s:%s" % [check_id, key])


func _validate_ending(
		value: Variant, status_ids: Array[String], item_ids: Array[String],
		magic_ids: Array[String], errors: Array[String]
	) -> void:
	if not value is Dictionary:
		errors.append("ending_must_be_object")
		return
	var ending: Dictionary = value
	var ending_id := str(ending.get("ending_id", ""))
	for field in ["title", "text", "lost"]:
		if not ending.has(field):
			errors.append("ending_missing_field:%s:%s" % [ending_id, field])
	if ending.has("lost") and not ending.get("lost") is bool:
		errors.append("ending_lost_must_be_bool:%s" % ending_id)
	if bool(ending.get("lost", false)) and str(ending.get("loss_reason", "")) not in LOSS_REASONS:
		errors.append("lost_ending_requires_reason:%s" % ending_id)
	_validate_conditions(ending.get("conditions", []), status_ids, item_ids, errors)
	_validate_effects(ending.get("effects", []), status_ids, item_ids, magic_ids, errors)


func _validate_modifiers(value: Variant, check_id: String, errors: Array[String]) -> void:
	if not value is Array:
		errors.append("modifiers_must_be_array:%s" % check_id)
		return
	for modifier_value in value:
		if not modifier_value is Dictionary:
			errors.append("modifier_must_be_object:%s" % check_id)
			continue
		if str(modifier_value.get("source", "")) not in ["equipment", "status", "scenario"]:
			errors.append("invalid_modifier_source:%s" % check_id)
		if not _is_integer_number(modifier_value.get("amount", null)):
			errors.append("modifier_amount_must_be_integer:%s" % check_id)


func _validate_ability(ability_id: String, check_id: String, errors: Array[String]) -> void:
	if ability_id not in OriginalAbilityAllocationCore.ABILITY_IDS:
		errors.append("invalid_ability:%s:%s" % [check_id, ability_id])


func _validate_skill(skill_id: String, check_id: String, errors: Array[String]) -> void:
	if skill_id.is_empty() or skill_catalog.get_skill(skill_id).is_empty():
		errors.append("invalid_skill:%s:%s" % [check_id, skill_id])


func _validate_destination(
		value: Dictionary, scene_ids: Array[String], ending_ids: Array[String],
		context: String, errors: Array[String]
	) -> void:
	var destinations := 0
	var next_scene_id := str(value.get("next_scene_id", ""))
	var ending_id := str(value.get("ending_id", ""))
	if not next_scene_id.is_empty():
		destinations += 1
		if next_scene_id not in scene_ids:
			errors.append("missing_scene_reference:%s:%s" % [context, next_scene_id])
	if not ending_id.is_empty():
		destinations += 1
		if ending_id not in ending_ids:
			errors.append("missing_ending_reference:%s:%s" % [context, ending_id])
	if bool(value.get("return_to_previous_scene", false)):
		destinations += 1
	if destinations > 1:
		errors.append("multiple_destinations:%s" % context)


func _has_destination(value: Dictionary) -> bool:
	return (
		not str(value.get("next_scene_id", "")).is_empty()
		or not str(value.get("ending_id", "")).is_empty()
		or bool(value.get("return_to_previous_scene", false))
	)


func _validate_conditions(
		value: Variant, status_ids: Array[String], item_ids: Array[String], errors: Array[String]
	) -> void:
	if not value is Array:
		errors.append("conditions_must_be_array")
		return
	for condition_value in value:
		_validate_condition(condition_value, status_ids, item_ids, errors)


func _validate_condition(
		value: Variant, status_ids: Array[String], item_ids: Array[String], errors: Array[String]
	) -> void:
	if not value is Dictionary:
		errors.append("condition_must_be_object")
		return
	var condition: Dictionary = value
	var condition_type := str(condition.get("type", ""))
	if condition_type not in CONDITION_TYPES:
		errors.append("invalid_condition:%s" % condition_type)
		return
	if condition_type in ["all", "any"]:
		_validate_conditions(condition.get("conditions", null), status_ids, item_ids, errors)
	elif condition_type == "not":
		_validate_condition(condition.get("condition", null), status_ids, item_ids, errors)
	elif condition_type == "flag_equals" and str(condition.get("flag_id", "")).is_empty():
		errors.append("flag_condition_requires_id")
	elif condition_type == "resource_compare":
		if str(condition.get("resource", "")) not in ["vitality", "focus", "erosion", "boundary_knowledge", "growth_points"]:
			errors.append("invalid_condition_resource")
		if str(condition.get("operator", "")) not in COMPARISON_OPERATORS:
			errors.append("invalid_condition_operator")
		if not condition.has("value"):
			errors.append("resource_condition_requires_value")
	elif condition_type == "status_present" and str(condition.get("status_id", "")) not in status_ids:
		errors.append("missing_status_reference:%s" % condition.get("status_id", ""))
	elif condition_type == "item_present" and str(condition.get("item_id", "")) not in item_ids:
		errors.append("missing_item_reference:%s" % condition.get("item_id", ""))
	elif condition_type == "used_skill":
		_validate_skill(str(condition.get("skill_id", "")), "condition", errors)


func _validate_effects(
		value: Variant, status_ids: Array[String], item_ids: Array[String],
		magic_ids: Array[String], errors: Array[String]
	) -> void:
	if not value is Array:
		errors.append("effects_must_be_array")
		return
	for effect_value in value:
		if not effect_value is Dictionary:
			errors.append("effect_must_be_object")
			continue
		var effect: Dictionary = effect_value
		var effect_type := str(effect.get("type", ""))
		if effect_type not in EFFECT_TYPES:
			errors.append("invalid_effect:%s" % effect_type)
			continue
		if bool(effect.get("once_per_session", false)) and str(effect.get("effect_once_key", "")).is_empty():
			errors.append("once_effect_requires_key:%s" % effect_type)
		if effect_type in ["modify_vitality", "modify_focus", "modify_erosion", "modify_boundary_knowledge", "add_growth_points", "modify_nox_affinity"]:
			if not _is_integer_number(effect.get("amount", null)):
				errors.append("effect_requires_integer_amount:%s" % effect_type)
		elif effect_type in ["add_status", "remove_status"]:
			if str(effect.get("status_id", "")) not in status_ids:
				errors.append("missing_status_reference:%s" % effect.get("status_id", ""))
		elif effect_type in ["add_item", "remove_item"]:
			if str(effect.get("item_id", "")) not in item_ids:
				errors.append("missing_item_reference:%s" % effect.get("item_id", ""))
		elif effect_type == "learn_magic":
			if str(effect.get("magic_id", "")) not in magic_ids:
				errors.append("missing_magic_reference:%s" % effect.get("magic_id", ""))
		elif effect_type in ["set_flag", "unset_flag"] and str(effect.get("flag_id", "")).is_empty():
			errors.append("effect_requires_flag_id:%s" % effect_type)
		elif effect_type == "set_scenario_state" and str(effect.get("state", "")).is_empty():
			errors.append("effect_requires_state")
		elif effect_type == "apply_loss" and str(effect.get("loss_reason", "")) not in LOSS_REASONS:
			errors.append("invalid_loss_reason")
		elif effect_type in ["page_fragment_hook", "ending_archive_hook"] and str(effect.get("hook_id", "")).is_empty():
			errors.append("effect_requires_hook_id:%s" % effect_type)


func _collect_ids(
		values: Variant, key: String, label: String, errors: Array[String]
	) -> Array[String]:
	var result: Array[String] = []
	if not values is Array:
		errors.append("%ss_must_be_array" % label)
		return result
	for value in values:
		if not value is Dictionary:
			errors.append("%s_must_be_object" % label)
			continue
		var identifier := str(value.get(key, ""))
		if identifier.is_empty():
			errors.append("%s_missing_id" % label)
		elif identifier in result:
			errors.append("duplicate_%s_id:%s" % [label, identifier])
		else:
			result.append(identifier)
	return result


func _validate_reachability(scenario: Dictionary, scene_ids: Array[String], errors: Array[String]) -> void:
	var reachable: Dictionary = {str(scenario.get("initial_scene_id", "")): true}
	var changed := true
	while changed:
		changed = false
		for scene_value in scenario.get("scenes", []):
			if not scene_value is Dictionary:
				continue
			var scene: Dictionary = scene_value
			if not reachable.has(str(scene.get("scene_id", ""))):
				continue
			for choice_value in scene.get("choices", []):
				if choice_value is Dictionary:
					changed = _add_reachable_destination(choice_value, reachable) or changed
					var check_id := str(choice_value.get("check_id", ""))
					if not check_id.is_empty():
						var check := _find_by_id(scenario.get("checks", []), "check_id", check_id)
						for outcome_value in check.get("outcomes", {}).values():
							if outcome_value is Dictionary:
								changed = _add_reachable_destination(outcome_value, reachable) or changed
	for scene_id in scene_ids:
		if not reachable.has(scene_id):
			errors.append("unreachable_scene:%s" % scene_id)


func _add_reachable_destination(value: Dictionary, reachable: Dictionary) -> bool:
	var target := str(value.get("next_scene_id", ""))
	if target.is_empty() or reachable.has(target):
		return false
	reachable[target] = true
	return true


func _find_by_id(values: Array, key: String, identifier: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key, "")) == identifier:
			return value
	return {}


func _is_integer_number(value: Variant) -> bool:
	if value is int:
		return true
	return value is float and is_equal_approx(float(value), roundf(float(value)))
