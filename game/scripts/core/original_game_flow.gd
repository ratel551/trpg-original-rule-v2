class_name OriginalGameFlow
extends RefCounted

const OriginalInvestigatorDraft = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const OriginalScenarioRuntime = preload("res://scripts/scenario/original_scenario_runtime.gd")
const SaveV2Facade = preload("res://scripts/save/v2/save_v2_facade.gd")
const ScenarioRepository = preload("res://scripts/scenario/scenario_repository.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalRelicService = preload("res://scripts/rules/v2/original_relic_service.gd")
const ScenarioDrawService = preload("res://scripts/scenario/scenario_draw_service.gd")
const PageEconomyService = preload("res://scripts/save/v2/page_economy_service.gd")

var saves: SaveV2Facade
var repository: ScenarioRepository
var drafts := OriginalInvestigatorDraft.new()
var runtime: OriginalScenarioRuntime
var current_scenario: Dictionary = {}
var last_result: Dictionary = {}
var draw_service: ScenarioDrawService


func _init(save_facade: SaveV2Facade = null, repository_value: ScenarioRepository = null) -> void:
	saves = save_facade if save_facade != null else SaveV2Facade.new()
	repository = repository_value if repository_value != null else ScenarioRepository.new()
	repository.load_all()
	draw_service = ScenarioDrawService.new(null, repository)


func has_save() -> bool:
	return saves.storage.has_any_save()


func new_game(protagonist_name: String) -> Dictionary:
	last_result = saves.new_game(protagonist_name)
	if not bool(last_result.get("success", false)):
		return last_result
	var protagonist: Dictionary = saves.data.get("protagonist", {})
	protagonist["unlocked_scenarios"] = ["v2:SCN_001"]
	protagonist["global_progress"] = {
		"prologue_stage": "meeting", "prologue_completed": false
	}
	saves.data["protagonist"] = protagonist
	saves.save_game()
	return {"success": true, "protagonist": protagonist}


func load_game() -> Dictionary:
	last_result = saves.load_game()
	if not bool(last_result.get("success", false)):
		return last_result
	runtime = null
	current_scenario = {}
	var session: Dictionary = saves.data.get("active_session", {})
	if str(session.get("session_state", "")) == "ACTIVE" and int(session.get("schema_major", 0)) == 2:
		current_scenario = session.get("scenario_snapshot", {})
		if current_scenario.is_empty():
			current_scenario = repository.get_scenario_version(str(session.get("scenario_id", "")), 2)
		if not current_scenario.is_empty():
			runtime = OriginalScenarioRuntime.new(saves.data, current_scenario)
			var resumed := runtime.start()
			if not bool(resumed.get("success", false)):
				return resumed
	return {"success": true, "resumed": runtime != null}


func protagonist() -> Dictionary:
	return saves.data.get("protagonist", {})


func active_investigator() -> Dictionary:
	var record := saves.active_investigator_record()
	return record.get("snapshot", {})


func prologue_stage() -> String:
	return str(protagonist().get("global_progress", {}).get("prologue_stage", "meeting"))


func prologue_completed() -> bool:
	return bool(protagonist().get("global_progress", {}).get("prologue_completed", false))


func set_prologue(stage: String, completed: bool) -> void:
	var owner := protagonist()
	var progress: Dictionary = owner.get("global_progress", {})
	progress["prologue_stage"] = stage
	progress["prologue_completed"] = completed
	owner["global_progress"] = progress
	saves.data["protagonist"] = owner
	saves.save_game()


func set_motive(motive_id: String, motive_label: String) -> void:
	var owner := protagonist()
	var progress: Dictionary = owner.get("global_progress", {})
	progress["investigator_motive"] = motive_id
	progress["investigator_motive_label"] = motive_label
	owner["global_progress"] = progress
	saves.data["protagonist"] = owner
	saves.save_game()


func create_investigator(draft: Dictionary) -> Dictionary:
	var result := drafts.finalize(draft)
	if not bool(result.get("success", false)):
		return result
	var registration := saves.register_investigator(result.investigator, true)
	if bool(registration.get("success", false)):
		saves.save_game()
	return registration.merged({"investigator": result.investigator}, true)


func register_created_investigator(investigator: Dictionary) -> Dictionary:
	var registration := saves.register_investigator(investigator, true)
	if bool(registration.get("success", false)):
		saves.save_game()
	return registration


func available_scenarios() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var unlocked: Array = protagonist().get("unlocked_scenarios", [])
	for scenario in repository.list_by_major(2, false):
		if "v2:%s" % str(scenario.get("scenario_id", "")) in unlocked:
			result.append(scenario)
	return result


func start_scenario(scenario_id: String, random_source: Variant = null) -> Dictionary:
	var scenario := repository.get_scenario_version(scenario_id, 2)
	if scenario.is_empty() or bool(scenario.get("development_only", false)):
		return {"success": false, "error": "formal_v2_scenario_required"}
	if "v2:%s" % scenario_id not in protagonist().get("unlocked_scenarios", []):
		return {"success": false, "error": "scenario_locked"}
	current_scenario = scenario
	var active := active_investigator()
	var scenario_key := "v2:%s" % scenario_id
	for history_value in active.get("scenario_history", []):
		if history_value is Dictionary and str(history_value.get("scenario_key", "")) == scenario_key:
			return {"success": false, "error": "scenario_already_attempted_by_investigator", "scenario_key": scenario_key}
	if not active.is_empty():
		active.get("progression", {})["used_skills_current_scenario"] = []
	runtime = OriginalScenarioRuntime.new(saves.data, scenario, random_source)
	last_result = runtime.start()
	if bool(last_result.get("success", false)):
		saves.save_game()
	return last_result


func choose(choice_id: String, selected_skill_id: String = "") -> Dictionary:
	if runtime == null:
		return {"success": false, "error": "runtime_required"}
	last_result = runtime.choose(choice_id, selected_skill_id)
	if bool(last_result.get("success", false)):
		saves.save_game()
	return last_result


func return_to_hub() -> void:
	# Keep the completed runtime as an in-memory ending receipt until it is
	# replaced by a new scenario or a reload. Immediate release after archive
	# can stall Godot 4.6 while shared nested Dictionaries are being reclaimed.
	# Ending resolution already atomically saved the completed state.
	pass


func grow_skill(skill_id: String) -> Dictionary:
	var investigator := active_investigator()
	if investigator.is_empty():
		return {"success": false, "applied": false, "error": "active_investigator_required"}
	var eligibility := OriginalGrowthCore.completed_scenario_eligibility(investigator)
	var result := OriginalGrowthCore.spend_for_skill(
		OriginalRuleConfig.new(), investigator, eligibility, skill_id
	)
	result["success"] = bool(result.get("applied", false))
	if bool(result.get("applied", false)):
		investigator["updated_at"] = Time.get_datetime_string_from_system(true)
		var saved := saves.save_game()
		if not bool(saved.get("success", false)):
			result["success"] = false
			result["error"] = "save_failed"
	return result


func eligible_draw_count() -> int:
	return draw_service.eligible_entries().size()


func draw_scenario(draw_id: String) -> Dictionary:
	var result := draw_service.draw(saves.data, draw_id)
	if bool(result.get("applied", false)):
		saves.save_game()
	return result


func development_review_enabled() -> bool:
	# This switch is deliberately unavailable in release exports and absent from
	# normal debug sessions.  It only exists to make the long midgame review
	# route reproducible with mouse input in a dedicated development run.
	return OS.is_debug_build() and "--midgame-review" in OS.get_cmdline_args()


func grant_development_fragments(amount: int = 10) -> Dictionary:
	if not development_review_enabled():
		return {"success": false, "applied": false, "error": "development_review_required"}
	var result := PageEconomyService.new().grant_fragments(
		saves.data, amount, "development_midgame_review_fragments"
	)
	if bool(result.get("applied", false)):
		saves.save_game()
	return result


func equip_relic(relic_id: String) -> Dictionary:
	var investigator := active_investigator()
	if investigator.is_empty():
		return {"success": false, "applied": false, "error": "active_investigator_required"}
	var result := OriginalRelicService.equip(investigator, relic_id)
	if bool(result.get("success", false)) and bool(result.get("applied", false)):
		saves.save_game()
	return result


func unequip_relic() -> Dictionary:
	var investigator := active_investigator()
	if investigator.is_empty():
		return {"success": false, "applied": false, "error": "active_investigator_required"}
	var result := OriginalRelicService.unequip(investigator)
	if bool(result.get("success", false)) and bool(result.get("applied", false)):
		saves.save_game()
	return result


func scenario_library_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var protagonist_unlocks: Array = protagonist().get("unlocked_scenarios", [])
	var investigator := active_investigator()
	for scenario in repository.list_by_major(2, false):
		var key := "v2:%s" % str(scenario.get("scenario_id", ""))
		var attempted := false
		for history_value in investigator.get("scenario_history", []):
			if history_value is Dictionary and str(history_value.get("scenario_key", "")) == key:
				attempted = true
				break
		var metadata: Dictionary = scenario.get("metadata", {})
		entries.append({
			"scenario": scenario,
			"scenario_key": key,
			"unlocked": key in protagonist_unlocks,
			"completed": saves.data.get("scenario_history", {}).has(key),
			"used_by_investigator": attempted,
			"rarity": str(metadata.get("rarity", "N")),
			"danger": str(metadata.get("danger", "不明")),
			"recommended_tendency": str(metadata.get("recommended_tendency", "調査")),
			"final_scenario": bool(metadata.get("final_scenario", false)),
			"drawable": _is_in_draw_pool(str(scenario.get("scenario_id", "")))
		})
	return entries


func _is_in_draw_pool(scenario_id: String) -> bool:
	for entry in draw_service.eligible_entries():
		if str(entry.get("scenario_id", "")) == scenario_id:
			return true
	return false
