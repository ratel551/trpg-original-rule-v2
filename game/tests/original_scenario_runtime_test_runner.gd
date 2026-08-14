extends SceneTree

const OriginalInvestigatorDraft = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalScenarioRuntime = preload("res://scripts/scenario/original_scenario_runtime.gd")
const SaveV2Loader = preload("res://scripts/save/v2/save_v2_loader.gd")
const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const InvestigatorRegistryService = preload("res://scripts/save/v2/investigator_registry_service.gd")
const ScenarioRepository = preload("res://scripts/scenario/scenario_repository.gd")
const ScenarioRuntimeDispatcher = preload("res://scripts/scenario/scenario_runtime_dispatcher.gd")
const ScenarioV2Validator = preload("res://scripts/scenario/scenario_v2_validator.gd")


class FixedRandomSource:
	extends RefCounted
	var values: Array[int] = []
	var calls := 0

	func _init(source_values: Array[int]) -> void:
		values = source_values.duplicate()

	func sample_1_to_100() -> int:
		calls += 1
		return values.pop_front() if not values.is_empty() else 50


var assertions := 0
var failures: Array[String] = []
var drafts := OriginalInvestigatorDraft.new()
var registry := InvestigatorRegistryService.new()
var scenario: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Original Scenario Runtime / DEV_TEST_V2 tests")
	scenario = _load_json("res://data/scenarios_v2/DEV_TEST_V2.json")
	_test_fixture_and_dispatcher()
	_test_four_outcomes()
	_test_skill_any_and_used_skill()
	_test_automatic_checks()
	_test_resources_breakpoint_downed_recovery_and_ending()
	_test_erosion_fallback()
	_test_loss_archive()
	_test_save_resume_without_reroll()
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s: expected=%s actual=%s" % [message, expected, actual])


func _test_fixture_and_dispatcher() -> void:
	_expect(not scenario.is_empty(), "DEV_TEST_V2 JSON parses")
	var errors := ScenarioV2Validator.new().validate(scenario)
	_expect(errors.is_empty(), "DEV_TEST_V2 validates: %s" % [errors])
	_expect_equal(ScenarioRuntimeDispatcher.runtime_id_for_scenario(scenario), "original", "v2 routes to original runtime")
	var repository := ScenarioRepository.new()
	repository.load_all()
	_expect(repository.errors.is_empty(), "repository loads v1 and v2 directories: %s" % [repository.errors])
	_expect(not repository.get_scenario_by_identity("DEV_TEST_V2", 2).is_empty(), "repository exposes v2 composite identity")
	_expect(repository.get_scenario("DEV_TEST_V2").is_empty(), "development v2 cannot leak into legacy index")
	_expect_equal(ScenarioRuntimeDispatcher.runtime_id_for_scenario(repository.get_scenario("SCN_001")), "legacy", "v1 routes to legacy runtime")
	var original_context := _runtime_context(50)
	var dispatched := ScenarioRuntimeDispatcher.create(original_context.save, scenario, original_context.rng)
	_expect(bool(dispatched.success), "dispatcher constructs original runtime: %s" % [dispatched.errors])
	_expect(dispatched.runtime is OriginalScenarioRuntime, "dispatcher returns dedicated runtime type")
	var legacy_dispatch := ScenarioRuntimeDispatcher.create(original_context.save, repository.get_scenario("SCN_001"))
	_expect(not bool(legacy_dispatch.success), "legacy path requires existing runtime factory rather than mixing logic")
	_expect_equal(str(legacy_dispatch.errors[0]), "legacy_runtime_factory_required", "legacy factory requirement explicit")


func _test_four_outcomes() -> void:
	var cases := [
		{"roll": 1, "outcome": "resonance", "scene": "scene_resonance", "flag": "flag_resonance"},
		{"roll": 50, "outcome": "connection", "scene": "scene_connection", "flag": "flag_connection"},
		{"roll": 80, "outcome": "severance", "scene": "scene_severance", "flag": "flag_severance"},
		{"roll": 100, "outcome": "erosion", "scene": "scene_erosion", "flag": ""}
	]
	for case in cases:
		var context := _runtime_context(int(case.roll))
		var runtime: OriginalScenarioRuntime = context.runtime
		_expect(bool(runtime.start().success), "normal outcome runtime starts")
		var result := runtime.choose("choice_normal")
		_expect(bool(result.success), "normal check resolves for %s" % case.outcome)
		_expect_equal(str(result.outcome_id), str(case.outcome), "fixed RNG maps to expected outcome")
		_expect_equal(str(runtime.session.current_scene_id), str(case.scene), "outcome navigates to expected scene")
		_expect_equal(int(context.rng.calls), 1, "normal check consumes RNG exactly once")
		_expect_equal(int(result.roll.get("final_success_rate", 0)), 69, "structured skill level contributes to probability")
		_expect("observation" in runtime.session.used_skill_ids, "normal check records used skill in session")
		_expect("observation" in runtime.investigator.progression.used_skills_current_scenario, "normal check records used skill in investigator")
		if not str(case.flag).is_empty():
			_expect(bool(runtime.session.flags.get(case.flag, false)), "outcome effect flag applied")
		if str(case.outcome) == "erosion":
			_expect_equal(int(runtime.investigator.derived.erosion), 5, "erosion outcome effect applied")


func _test_skill_any_and_used_skill() -> void:
	var context := _runtime_context(50)
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	var invalid := runtime.choose("choice_skill_any", "investigation")
	_expect(not bool(invalid.success), "skill_any rejects a non-candidate")
	_expect_equal(str(invalid.error), "skill_any_selection_required", "skill_any selection error is explicit")
	_expect_equal(int(context.rng.calls), 0, "invalid skill selection does not roll")
	var result := runtime.choose("choice_skill_any", "listening")
	_expect(bool(result.success), "skill_any accepts candidate")
	_expect_equal(str(result.selected_skill_id), "listening", "skill_any stores selected skill")
	_expect_equal(str(result.roll.ability_id), "sense", "skill_any resolves candidate ability from master")
	_expect("listening" in runtime.session.used_skill_ids, "selected skill registered")
	_expect("observation" not in runtime.session.used_skill_ids, "unselected skill not registered")
	_expect("listening" in runtime.investigator.progression.used_skills_current_scenario, "investigator progression stores selected skill")
	_expect("observation" not in runtime.investigator.progression.used_skills_current_scenario, "investigator progression excludes unselected skill")
	_expect_equal(int(context.rng.calls), 1, "accepted skill_any rolls once")


func _test_automatic_checks() -> void:
	for case in [
		{"choice": "choice_auto_success", "outcome": "connection", "scene": "scene_connection"},
		{"choice": "choice_auto_failure", "outcome": "severance", "scene": "scene_severance"}
	]:
		var context := _runtime_context(1)
		var runtime: OriginalScenarioRuntime = context.runtime
		runtime.start()
		var result := runtime.choose(str(case.choice))
		_expect(bool(result.success), "%s resolves" % case.choice)
		_expect_equal(str(result.outcome_id), str(case.outcome), "%s dispatches correct outcome" % case.choice)
		_expect_equal(str(runtime.session.current_scene_id), str(case.scene), "%s navigation" % case.choice)
		_expect(bool(result.roll.automatic), "%s marked automatic" % case.choice)
		_expect_equal(int(context.rng.calls), 0, "%s does not consume RNG" % case.choice)
		_expect(runtime.session.used_skill_ids.is_empty(), "%s does not register growth skill" % case.choice)


func _test_resources_breakpoint_downed_recovery_and_ending() -> void:
	var context := _runtime_context(50)
	var save: Dictionary = context.save
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	var initial_focus := int(runtime.investigator.derived.focus_current)
	var result := runtime.choose("choice_resources")
	_expect(bool(result.success), "resource effects execute")
	_expect_equal(str(runtime.session.current_scene_id), "scene_recovery", "resource branch navigates")
	_expect_equal(int(runtime.investigator.derived.vitality_current), 0, "vitality reaches zero")
	_expect(OriginalInvestigatorCore.DOWNED in runtime.investigator.statuses, "zero vitality applies downed")
	_expect_equal(int(runtime.investigator.derived.focus_current), initial_focus - 2, "focus change applies")
	_expect_equal(int(runtime.investigator.derived.erosion), 100, "erosion clamps at limit")
	_expect(bool(runtime.investigator.erosion_breakpoint_triggered), "erosion breakpoint triggers once")
	_expect("status_breakpoint" in runtime.investigator.statuses, "scenario breakpoint handler has priority")
	_expect(OriginalInvestigatorCore.EROSION_COLLAPSE not in runtime.investigator.statuses, "handler prevents fallback collapse")
	_expect(bool(runtime.session.flags.flag_breakpoint), "breakpoint handler sets scenario flag")
	_expect_equal(int(runtime.investigator.derived.boundary_knowledge), 1, "boundary knowledge special-source effect applies")
	_expect("status_battered" in runtime.investigator.statuses, "temporary status applies during scenario")
	_expect("item_test_token" in runtime.session.scenario_inventory, "scenario item saved in session")
	_expect("magic_test_sight" in runtime.investigator.magic.learned_magic_ids, "magic learn effect applies")
	_expect_equal(str(runtime.session.scenario_state), "resource_test", "scenario state effect applies")
	_expect_equal(int(save.protagonist.nox_affinity), 1, "Nox affinity effect applies")
	_expect_equal(int(save.protagonist.page_fragments), 0, "page fragment hook grants no unimplemented reward")
	_expect_equal(str(runtime.session.hooks[0].hook_id), "hook_page_placeholder", "page fragment placeholder hook recorded")
	var recovery := runtime.choose("choice_recover")
	_expect(bool(recovery.success), "explicit downed recovery and ending succeed")
	_expect_equal(int(runtime.investigator.derived.vitality_current), 1, "downed recovery vitality")
	_expect(OriginalInvestigatorCore.DOWNED not in runtime.investigator.statuses, "recovery clears downed")
	_expect(OriginalInvestigatorCore.CRITICAL_INJURY in runtime.investigator.statuses, "recovery may add critical injury")
	_expect("item_test_token" not in runtime.session.scenario_inventory, "remove item effect applies")
	_expect("status_battered" not in runtime.investigator.statuses, "temporary scenario status clears at ending")
	_expect("status_test_mark" in runtime.investigator.statuses, "persistent ending status remains")
	_expect_equal(int(runtime.investigator.progression.unspent_growth_points), 2, "growth points accumulate")
	_expect_equal(str(runtime.session.session_state), "COMPLETED", "survival ending completes session")
	_expect(save.active_session.is_empty(), "completed active session is cleared")
	_expect_equal(str(save.protagonist.active_investigator_id), str(runtime.investigator.investigator_id), "surviving investigator stays active")
	_expect(save.scenario_history.has("v2:DEV_TEST_V2"), "save scenario history records composite key")
	_expect_equal(str(save.scenario_history["v2:DEV_TEST_V2"].ending_id), "end_recovered", "save history records ending")
	_expect_equal(runtime.investigator.scenario_history.size(), 1, "investigator scenario history updated")
	_expect_equal(save.protagonist.ending_archive.size(), 1, "protagonist ending archive updated")
	_expect_equal(runtime.session.hooks.size(), 2, "ending/archive hook recorded alongside page hook")


func _test_erosion_fallback() -> void:
	var fallback_scenario := scenario.duplicate(true)
	fallback_scenario.erase("erosion_breakpoint")
	var context := _runtime_context(50, fallback_scenario)
	var runtime: OriginalScenarioRuntime = context.runtime
	_expect(runtime.is_ready(), "fallback scenario remains valid")
	runtime.start()
	runtime.choose("choice_resources")
	_expect_equal(int(runtime.investigator.derived.erosion), 100, "fallback reaches erosion limit")
	_expect(OriginalInvestigatorCore.EROSION_COLLAPSE in runtime.investigator.statuses, "missing scenario handler applies core erosion collapse")
	_expect("status_breakpoint" not in runtime.investigator.statuses, "fallback does not fabricate scenario handler status")


func _test_loss_archive() -> void:
	var context := _runtime_context(50)
	var save: Dictionary = context.save
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	OriginalGrowthCore.add_growth_points(runtime.investigator, 7)
	var result := runtime.choose("choice_loss")
	_expect(bool(result.success), "loss ending completes")
	_expect(bool(result.lost), "loss ending marked lost")
	_expect_equal(str(result.loss_reason), "death", "loss reason retained")
	_expect(bool(runtime.investigator.loss.is_lost), "investigator snapshot marked lost")
	_expect_equal(int(runtime.investigator.progression.unspent_growth_points), 0, "loss erases unspent growth")
	_expect(save.protagonist.active_investigator_id == null, "loss clears active investigator")
	_expect(save.active_session.is_empty(), "loss clears active session")
	_expect_equal(save.protagonist.investigator_archive.size(), 1, "loss archives investigator")
	_expect_equal(str(save.protagonist.investigator_archive[0].loss_reason), "death", "archive stores loss reason")
	_expect_equal(str(runtime.session.session_state), "LOST", "runtime session records terminal loss")
	_expect(save.scenario_history.has("v2:DEV_TEST_V2"), "loss still records scenario history")
	_expect_equal(save.protagonist.ending_archive.size(), 1, "loss ending recorded in protagonist archive")


func _test_save_resume_without_reroll() -> void:
	var context := _runtime_context(50)
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	var first := runtime.choose("choice_resume")
	_expect(bool(first.success), "resume path initial check succeeds")
	_expect_equal(str(runtime.session.current_scene_id), "scene_resume", "resume path reaches target scene")
	_expect_equal(int(context.rng.calls), 1, "initial resume check rolls once")
	var parsed: Variant = JSON.parse_string(JSON.stringify(context.save))
	var loaded := SaveV2Loader.new().load(parsed)
	_expect(bool(loaded.success), "active v2 session survives JSON save/load: %s" % [loaded.get("errors", [])])
	var resumed_rng := FixedRandomSource.new([1])
	var dispatched := ScenarioRuntimeDispatcher.create(loaded.payload, scenario, resumed_rng)
	_expect(bool(dispatched.success), "dispatcher recreates runtime from active save")
	var resumed: OriginalScenarioRuntime = dispatched.runtime
	var start_result := resumed.start()
	_expect(bool(start_result.success), "resumed runtime starts")
	_expect(bool(start_result.resumed), "start identifies existing scene state")
	_expect_equal(str(resumed.session.current_scene_id), "scene_resume", "scene restored")
	_expect(resumed.session.resolved_checks.has("chk_resume"), "resolved check payload restored")
	_expect("investigation" in resumed.session.used_skill_ids, "used skill restored")
	var retry := resumed.choose("choice_retry_resume")
	_expect(not bool(retry.success), "resolved check cannot execute again through another choice")
	_expect_equal(str(retry.error), "check_already_resolved", "reroll prevention error explicit")
	_expect_equal(int(resumed_rng.calls), 0, "resume does not consume RNG for resolved check")
	var ending := resumed.choose("choice_end_resume")
	_expect(bool(ending.success), "resumed session can continue to ending")
	_expect_equal(int(resumed.investigator.progression.unspent_growth_points), 3, "ending rewards apply after resume")
	_expect(loaded.payload.active_session.is_empty(), "resumed completion clears active session")


func _runtime_context(roll: int, scenario_value: Dictionary = {}) -> Dictionary:
	var selected_scenario := scenario if scenario_value.is_empty() else scenario_value
	var save := SaveV2Model.create_new("Runtime Tester", "protagonist_runtime", "2026-08-13T16:00:00Z")
	var investigator := _make_investigator("runtime_investigator")
	var registration := registry.register_investigator(save, investigator, true)
	_expect(bool(registration.success), "runtime fixture investigator registers: %s" % [registration.get("errors", [])])
	var rng := FixedRandomSource.new([roll])
	var runtime := OriginalScenarioRuntime.new(save, selected_scenario, rng)
	_expect(runtime.is_ready(), "runtime fixture initializes: %s" % [runtime.initialization_errors])
	return {"save": save, "rng": rng, "runtime": runtime}


func _make_investigator(investigator_id: String) -> Dictionary:
	var draft := drafts.create()
	drafts.set_name(draft, "Runtime Investigator")
	drafts.set_age(draft, 28)
	drafts.set_occupation(draft, "journalist")
	for unused in range(5):
		drafts.increase_ability(draft, "body")
	for unused in range(5):
		drafts.increase_ability(draft, "will")
	for unused in range(2):
		drafts.increase_ability(draft, "sense")
	drafts.allocate_occupation_skill(draft, "investigation", 3)
	drafts.allocate_occupation_skill(draft, "observation", 3)
	drafts.allocate_occupation_skill(draft, "persuasion", 2)
	drafts.allocate_occupation_skill(draft, "psychology", 2)
	drafts.allocate_free_skill(draft, "listening", 3)
	drafts.allocate_free_skill(draft, "stealth", 2)
	var result := drafts.finalize(draft, investigator_id, "2026-08-13T16:00:00Z")
	_expect(bool(result.success), "runtime investigator fixture finalizes: %s" % [result.get("errors", [])])
	return result.investigator


func _load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
