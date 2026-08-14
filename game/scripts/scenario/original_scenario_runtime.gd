class_name OriginalScenarioRuntime
extends RefCounted

const InvestigatorRegistryService = preload("res://scripts/save/v2/investigator_registry_service.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")
const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalRelicService = preload("res://scripts/rules/v2/original_relic_service.gd")
const OriginalRuleRuntime = preload("res://scripts/rules/v2/original_rule_runtime.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalScenarioSession = preload("res://scripts/scenario/original_scenario_session.gd")
const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")
const ScenarioEndingRewardService = preload("res://scripts/scenario/scenario_ending_reward_service.gd")
const ScenarioV2ConditionEvaluator = preload("res://scripts/scenario/scenario_v2_condition_evaluator.gd")
const ScenarioV2EffectExecutor = preload("res://scripts/scenario/scenario_v2_effect_executor.gd")
const ScenarioV2Validator = preload("res://scripts/scenario/scenario_v2_validator.gd")

var save_data: Dictionary
var scenario: Dictionary
var investigator: Dictionary
var session: Dictionary
var config: OriginalRuleConfig
var rule_runtime: OriginalRuleRuntime
var condition_evaluator := ScenarioV2ConditionEvaluator.new()
var effect_executor: ScenarioV2EffectExecutor
var skill_catalog := OriginalSkillCatalog.new()
var registry := InvestigatorRegistryService.new()
var ending_reward_service := ScenarioEndingRewardService.new()
var initialization_errors: Array[String] = []


func _init(
		save_data_value: Dictionary,
		scenario_value: Dictionary,
		random_source: Variant = null
	) -> void:
	save_data = save_data_value
	scenario = scenario_value
	config = OriginalRuleConfig.new()
	rule_runtime = OriginalRuleRuntime.new(config, random_source)
	effect_executor = ScenarioV2EffectExecutor.new(config)
	initialization_errors = ScenarioV2Validator.new().validate(scenario)
	if not initialization_errors.is_empty():
		return
	if ScenarioIdentity.schema_major(scenario) != 2:
		initialization_errors.append("scenario_runtime_requires_schema_major_2")
		return
	var investigator_id := str(save_data.get("protagonist", {}).get("active_investigator_id", ""))
	var record: Dictionary = save_data.get("investigators", {}).get(investigator_id, {})
	if str(record.get("record_type", "")) != "original_v2":
		initialization_errors.append("active_original_investigator_required")
		return
	investigator = record.get("snapshot", {})
	if bool(investigator.get("loss", {}).get("is_lost", false)):
		initialization_errors.append("lost_investigator_cannot_start_scenario")
		return
	var active: Dictionary = save_data.get("active_session", {})
	if not active.is_empty():
		if str(active.get("scenario_key", "")) != ScenarioIdentity.key_for_scenario(scenario):
			initialization_errors.append("different_active_session_exists")
			return
		if str(active.get("investigator_id", "")) != investigator_id:
			initialization_errors.append("active_session_investigator_mismatch")
			return
		session = active
	else:
		session = OriginalScenarioSession.create(scenario, investigator)
		save_data["active_session"] = session
	_sync()


func is_ready() -> bool:
	return initialization_errors.is_empty()


func start() -> Dictionary:
	if not is_ready():
		return {"success": false, "errors": initialization_errors.duplicate()}
	if str(session.get("session_state", "")) != "ACTIVE":
		return {"success": false, "errors": ["session_not_active"]}
	var scene_id := str(session.get("current_scene_id", scenario.get("initial_scene_id", "")))
	if int(session.get("scene_entry_counts", {}).get(scene_id, 0)) == 0:
		return _enter_scene(scene_id, true)
	_sync()
	return {"success": true, "resumed": true, "scene": current_scene()}


func current_scene() -> Dictionary:
	return _find_by_id(scenario.get("scenes", []), "scene_id", str(session.get("current_scene_id", "")))


func available_choices() -> Array[Dictionary]:
	var choices: Array[Dictionary] = []
	var resolved: Dictionary = session.get("resolved_choices", {})
	for choice_value in current_scene().get("choices", []):
		if choice_value is Dictionary and not resolved.has(str(choice_value.get("choice_id", ""))) and condition_evaluator.all_match(
			choice_value.get("conditions", []), save_data, investigator, session
		):
			choices.append(choice_value)
	return choices


func choose(choice_id: String, selected_skill_id: String = "") -> Dictionary:
	if not is_ready():
		return {"success": false, "errors": initialization_errors.duplicate()}
	if str(session.get("session_state", "")) != "ACTIVE":
		return {"success": false, "error": "session_not_active"}
	var choice := _find_by_id(current_scene().get("choices", []), "choice_id", choice_id)
	if choice.is_empty():
		return {"success": false, "error": "choice_not_found"}
	if not condition_evaluator.all_match(choice.get("conditions", []), save_data, investigator, session):
		return {"success": false, "error": "choice_conditions_not_met"}
	var resolved_choices: Dictionary = session.get("resolved_choices", {})
	if resolved_choices.has(choice_id):
		return {
			"success": false,
			"error": "choice_already_resolved",
			"previous_result": resolved_choices.get(choice_id, {}).duplicate(true)
		}
	var result := {"success": true, "choice_id": choice_id, "effect_events": []}
	var check_id := str(choice.get("check_id", ""))
	if not check_id.is_empty():
		var preflight := _validate_check_request(check_id, selected_skill_id)
		if not bool(preflight.get("success", false)):
			return preflight
	result.effect_events = effect_executor.apply_all(
		choice.get("effects", []), save_data, investigator, session, scenario
	)
	if not check_id.is_empty():
		var check_result := _resolve_check(check_id, selected_skill_id)
		if not bool(check_result.get("success", false)):
			return check_result
		result.merge(check_result, true)
		if str(session.get("session_state", "")) == "ACTIVE" and not bool(check_result.get("navigated", false)):
			result.merge(_apply_destination(choice), true)
	else:
		result.merge(_apply_destination(choice), true)
	resolved_choices[choice_id] = result.duplicate(true)
	session["resolved_choices"] = resolved_choices
	_sync()
	return result


func _validate_check_request(check_id: String, selected_skill_id: String) -> Dictionary:
	var resolved_checks: Dictionary = session.get("resolved_checks", {})
	if resolved_checks.has(check_id):
		return {
			"success": false,
			"error": "check_already_resolved",
			"previous_result": resolved_checks.get(check_id, {}).duplicate(true)
		}
	var check := _find_by_id(scenario.get("checks", []), "check_id", check_id)
	if check.is_empty():
		return {"success": false, "error": "check_not_found"}
	var check_type := str(check.get("type", ""))
	if check_type == "skill_any" and selected_skill_id not in check.get("skill_ids", []):
		return {"success": false, "error": "skill_any_selection_required"}
	if (
		check_type == "original_check"
		and not selected_skill_id.is_empty()
		and selected_skill_id != str(check.get("skill_id", ""))
	):
		return {"success": false, "error": "selected_skill_not_allowed"}
	return {"success": true}


func _resolve_check(check_id: String, selected_skill_id: String) -> Dictionary:
	var resolved_checks: Dictionary = session.get("resolved_checks", {})
	if resolved_checks.has(check_id):
		return {
			"success": false,
			"error": "check_already_resolved",
			"previous_result": resolved_checks.get(check_id, {}).duplicate(true)
		}
	var source_check := _find_by_id(scenario.get("checks", []), "check_id", check_id)
	if source_check.is_empty():
		return {"success": false, "error": "check_not_found"}
	var runtime_check := source_check.duplicate(true)
	var check_type := str(runtime_check.get("type", ""))
	if check_type == "skill_any":
		if selected_skill_id not in runtime_check.get("skill_ids", []):
			return {"success": false, "error": "skill_any_selection_required"}
		var skill_definition := skill_catalog.get_skill(selected_skill_id)
		runtime_check["skill_id"] = selected_skill_id
		runtime_check["ability_id"] = str(skill_definition.get("ability_id", ""))
	elif check_type == "original_check":
		if not selected_skill_id.is_empty() and selected_skill_id != str(runtime_check.get("skill_id", "")):
			return {"success": false, "error": "selected_skill_not_allowed"}
	elif check_type == "automatic_success":
		runtime_check["resolution_mode"] = "automatic_success"
	elif check_type == "automatic_failure":
		runtime_check["resolution_mode"] = "automatic_failure"
	var external_modifiers := {"equipment": 0, "status": 0, "scenario": 0}
	for modifier_value in runtime_check.get("modifiers", []):
		if modifier_value is Dictionary:
			var source := str(modifier_value.get("source", ""))
			external_modifiers[source] = int(external_modifiers.get(source, 0)) + int(modifier_value.get("amount", 0))
	var roll := rule_runtime.resolve_check(runtime_check, investigator, session, external_modifiers)
	if roll.has("error"):
		return {"success": false, "error": str(roll.error)}
	var used_skill_id := str(roll.get("skill_id", ""))
	if bool(runtime_check.get("records_skill_use", true)) and not bool(roll.get("automatic", false)):
		OriginalGrowthCore.register_used_skill(investigator, used_skill_id)
	var outcome_id := str(roll.get("result", ""))
	var outcome: Dictionary = source_check.get("outcomes", {}).get(outcome_id, {})
	var outcome_events := effect_executor.apply_all(
		outcome.get("effects", []), save_data, investigator, session, scenario
	)
	var result := {
		"success": true,
		"check_id": check_id,
		"selected_skill_id": used_skill_id,
		"roll": roll,
		"outcome_id": outcome_id,
		"outcome": outcome.duplicate(true),
		"outcome_effect_events": outcome_events,
		"navigated": false
	}
	var destination := _apply_destination(outcome)
	result.merge(destination, true)
	resolved_checks[check_id] = result.duplicate(true)
	session["resolved_checks"] = resolved_checks
	return result


func _apply_destination(value: Dictionary) -> Dictionary:
	var ending_id := str(value.get("ending_id", ""))
	if not ending_id.is_empty():
		var ending_result := _finish_ending(ending_id)
		ending_result["navigated"] = bool(ending_result.get("success", false))
		return ending_result
	var next_scene_id := str(value.get("next_scene_id", ""))
	if not next_scene_id.is_empty():
		var scene_result := _enter_scene(next_scene_id, true)
		scene_result["navigated"] = bool(scene_result.get("success", false))
		return scene_result
	if bool(value.get("return_to_previous_scene", false)):
		var history: Array = session.get("scene_history", [])
		if history.size() < 2:
			return {"success": false, "error": "no_previous_scene", "navigated": false}
		history.pop_back()
		var target := str(history.back())
		session["scene_history"] = history
		var return_result := _enter_scene(target, false)
		return_result["navigated"] = bool(return_result.get("success", false))
		return return_result
	return {"success": true, "navigated": false}


func _enter_scene(scene_id: String, append_history: bool) -> Dictionary:
	var scene := _find_by_id(scenario.get("scenes", []), "scene_id", scene_id)
	if scene.is_empty():
		return {"success": false, "error": "scene_not_found:%s" % scene_id}
	if not condition_evaluator.all_match(scene.get("conditions", []), save_data, investigator, session):
		return {"success": false, "error": "scene_conditions_not_met:%s" % scene_id}
	session["current_scene_id"] = scene_id
	var history: Array = session.get("scene_history", [])
	if append_history:
		history.append(scene_id)
	session["scene_history"] = history
	var counts: Dictionary = session.get("scene_entry_counts", {})
	counts[scene_id] = int(counts.get(scene_id, 0)) + 1
	session["scene_entry_counts"] = counts
	var events := effect_executor.apply_all(
		scene.get("enter_effects", []), save_data, investigator, session, scenario
	)
	_sync()
	return {"success": true, "scene": scene, "scene_enter_effect_events": events}


func _finish_ending(ending_id: String) -> Dictionary:
	var ending := _find_by_id(scenario.get("endings", []), "ending_id", ending_id)
	if ending.is_empty():
		return {"success": false, "error": "ending_not_found:%s" % ending_id}
	if not condition_evaluator.all_match(ending.get("conditions", []), save_data, investigator, session):
		return {"success": false, "error": "ending_conditions_not_met:%s" % ending_id}
	var ending_events := effect_executor.apply_all(
		ending.get("effects", []), save_data, investigator, session, scenario
	)
	var ending_reward := ending_reward_service.apply_ending_reward(
		save_data, scenario, ending, session
	)
	var relic_reward := _apply_relic_reward(ending)
	var progression: Dictionary = investigator.get("progression", {})
	progression["growth_eligible_skill_ids"] = session.get("used_skill_ids", []).duplicate(true)
	progression["last_completed_scenario_key"] = ScenarioIdentity.key_for_scenario(scenario)
	investigator["progression"] = progression
	var unresolved_loss := OriginalInvestigatorCore.resolve_unrecovered_loss(investigator)
	var loss_reason := str(ending.get("loss_reason", session.get("pending_loss_reason", unresolved_loss)))
	var is_lost := bool(ending.get("lost", false)) or not loss_reason.is_empty()
	if is_lost and loss_reason.is_empty():
		loss_reason = OriginalLossReason.SCENARIO_SPECIFIC
	session["session_state"] = "LOST" if is_lost else "COMPLETED"
	session["ending_id"] = ending_id
	_record_ending(ending, is_lost, loss_reason)
	_clear_temporary_statuses()
	_sync()
	var archive_result := {"success": true}
	if is_lost:
		archive_result = registry.archive_lost_investigator(
			save_data, str(investigator.get("investigator_id", "")), loss_reason,
			Time.get_datetime_string_from_system(true), str(scenario.get("scenario_id", ""))
		)
	else:
		save_data["active_session"] = {}
	return {
		"success": bool(archive_result.get("success", false)),
		"ending_id": ending_id,
		"ending": ending.duplicate(true),
		"lost": is_lost,
		"loss_reason": loss_reason,
		"ending_effect_events": ending_events,
		"ending_reward": ending_reward,
		"relic_reward": relic_reward,
		"archive_result": archive_result
	}


func _apply_relic_reward(ending: Dictionary) -> Dictionary:
	var relic_id := str(ending.get("metadata", {}).get("relic_reward_id", ""))
	if relic_id.is_empty():
		return {"success": true, "applied": false}
	var definition := _find_by_id(scenario.get("items", []), "item_id", relic_id)
	if definition.is_empty() or str(definition.get("item_type", "")) != "relic":
		return {"success": false, "applied": false, "error": "relic_definition_missing"}
	var normalized := definition.duplicate(true)
	normalized["id"] = relic_id
	normalized["source_scenario"] = ScenarioIdentity.key_for_scenario(scenario)
	return OriginalRelicService.acquire(
		investigator, normalized,
		"%s:%s:%s" % [ScenarioIdentity.key_for_scenario(scenario), str(ending.get("ending_id", "")), relic_id]
	)


func _record_ending(ending: Dictionary, is_lost: bool, loss_reason: String) -> void:
	var scenario_id := str(scenario.get("scenario_id", ""))
	var ending_id := str(ending.get("ending_id", ""))
	var history_entry := {
		"scenario_version": str(scenario.get("scenario_version", "")),
		"ending_id": ending_id,
		"lost": is_lost,
		"loss_reason": loss_reason,
		"used_skill_ids": session.get("used_skill_ids", []).duplicate(true),
		"completed_at": Time.get_datetime_string_from_system(true)
	}
	SaveV2Model.record_scenario_history(save_data, 2, scenario_id, history_entry)
	var investigator_history: Array = investigator.get("scenario_history", [])
	investigator_history.append(SaveV2Model.scenario_history_entry(2, scenario_id, history_entry))
	investigator["scenario_history"] = investigator_history
	var protagonist: Dictionary = save_data.get("protagonist", {})
	var ending_archive: Array = protagonist.get("ending_archive", [])
	var archive_key := "%s:%s" % [ScenarioIdentity.key(scenario_id, 2), ending_id]
	var already_recorded := false
	for entry_value in ending_archive:
		if entry_value is Dictionary and str(entry_value.get("archive_key", "")) == archive_key:
			already_recorded = true
			break
	if not already_recorded:
		ending_archive.append({
			"archive_key": archive_key,
			"scenario_key": ScenarioIdentity.key(scenario_id, 2),
			"ending_id": ending_id,
			"title": str(ending.get("title", "")),
			"lost": is_lost
		})
	protagonist["ending_archive"] = ending_archive
	save_data["protagonist"] = protagonist


func _clear_temporary_statuses() -> void:
	var temporary: Array[String] = []
	for status_value in scenario.get("statuses", []):
		if status_value is Dictionary and str(status_value.get("persistence", "")) == "temporary":
			temporary.append(str(status_value.get("status_id", "")))
	for status_id in temporary:
		investigator.get("statuses", []).erase(status_id)


func _sync() -> void:
	if investigator.is_empty() or session.is_empty():
		return
	OriginalScenarioSession.sync_investigator(session, investigator)
	var investigator_id := str(investigator.get("investigator_id", ""))
	var investigators: Dictionary = save_data.get("investigators", {})
	var record: Dictionary = investigators.get(investigator_id, {})
	record["snapshot"] = investigator
	investigators[investigator_id] = record
	save_data["investigators"] = investigators
	if str(session.get("session_state", "")) == "ACTIVE":
		save_data["active_session"] = session


func _find_by_id(values: Array, key: String, identifier: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key, "")) == identifier:
			return value
	return {}
