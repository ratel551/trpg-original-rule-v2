extends SceneTree

const InvestigatorRegistryService = preload("res://scripts/save/v2/investigator_registry_service.gd")
const OriginalInvestigatorDraft = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const OriginalScenarioRuntime = preload("res://scripts/scenario/original_scenario_runtime.gd")
const SaveV2Loader = preload("res://scripts/save/v2/save_v2_loader.gd")
const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const ScenarioRepository = preload("res://scripts/scenario/scenario_repository.gd")
const ScenarioV2Validator = preload("res://scripts/scenario/scenario_v2_validator.gd")

const V1_SCN001_SHA256 := "146EB4D5A67D8DD744CE9EA38D7AA33E0109BE95AE1F4D3B8443EB58C17C474C"
const V1_SCN002_SHA256 := "71CEFBDD026A95325D05F30A3C80EAF3246F9EC3CF7BC8B9B68070F56F7CA6BD"
const V1_SCN003_SHA256 := "975822D25EDB6254ABB6981554D6C9B712A50AB6817462B0BE399FF39A2AA86F"


class FixedRandomSource:
	extends RefCounted
	var values: Array[int] = []
	var calls := 0
	func _init(source_values: Array[int]) -> void:
		values = source_values.duplicate()
	func sample_1_to_100() -> int:
		calls += 1
		return values.pop_front() if not values.is_empty() else 1


var assertions := 0
var failures: Array[String] = []
var scenario: Dictionary
var drafts := OriginalInvestigatorDraft.new()
var registry := InvestigatorRegistryService.new()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Checkpoint E SCN_001 canonical v2 tests")
	scenario = _load_json("res://data/scenarios_v2/SCN_001.json")
	_test_identity_schema_and_v1_immutability()
	_test_static_reachability_and_clue_routes()
	_test_all_scenes_and_mechanics()
	_test_access_fallback_after_failed_checks()
	_test_all_endings()
	_test_save_resume()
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


func _test_identity_schema_and_v1_immutability() -> void:
	_expect(not scenario.is_empty(), "SCN_001 v2 JSON parses")
	var errors := ScenarioV2Validator.new().validate(scenario)
	_expect(errors.is_empty(), "SCN_001 v2 validator: %s" % [errors])
	_expect_equal(str(scenario.scenario_id), "SCN_001", "scenario identity preserved")
	_expect_equal(int(scenario.schema_major), 2, "schema major explicit")
	_expect_equal(str(scenario.ruleset_id), "original_rule_system_v1", "ruleset explicit")
	_expect_equal(scenario.scenes.size(), 10, "ten story scenes retained")
	_expect_equal(scenario.endings.size(), 6, "six endings retained")
	_expect(not bool(scenario.development_only), "formal v2 scenario is production-visible")
	_expect_equal(_sha256("res://data/scenarios/SCN_001.json"), V1_SCN001_SHA256, "v1 SCN_001 unchanged")
	_expect_equal(_sha256("res://data/scenarios/SCN_002.json"), V1_SCN002_SHA256, "v1 SCN_002 unchanged")
	_expect_equal(_sha256("res://data/scenarios/SCN_003.json"), V1_SCN003_SHA256, "v1 SCN_003 unchanged")
	var repository := ScenarioRepository.new()
	repository.load_all()
	_expect(repository.errors.is_empty(), "repository validates all scenarios: %s" % [repository.errors])
	_expect(repository.has_scenario_version("SCN_001", 1), "v1 SCN_001 remains available")
	_expect(repository.has_scenario_version("SCN_001", 2), "v2 SCN_001 formally available")
	_expect_equal(int(repository.get_scenario_version("SCN_001", 1).get("schema_major", 1)), 1, "v1 lookup remains v1")
	_expect_equal(int(repository.get_scenario_version("SCN_001", 2).schema_major), 2, "v2 lookup remains v2")
	_expect_equal(repository.list_by_major(2, false).size(), 2, "formal SCN_001/002 are production v2")


func _test_static_reachability_and_clue_routes() -> void:
	var scene_ids: Array[String] = []
	var ending_references: Dictionary = {}
	for scene_value in scenario.scenes:
		var scene: Dictionary = scene_value
		scene_ids.append(str(scene.scene_id))
		for choice_value in scene.choices:
			var ending_id := str(choice_value.get("ending_id", ""))
			if not ending_id.is_empty():
				ending_references[ending_id] = true
	for check_value in scenario.checks:
		for outcome_value in check_value.outcomes.values():
			var ending_id := str(outcome_value.get("ending_id", ""))
			if not ending_id.is_empty():
				ending_references[ending_id] = true
	_expect_equal(scene_ids.size(), 10, "all scene IDs unique")
	for ending_value in scenario.endings:
		_expect(ending_references.has(str(ending_value.ending_id)), "ending referenced by route: %s" % ending_value.ending_id)
	var mandatory: Dictionary = scenario.metadata.mandatory_clues
	_expect_equal(mandatory.size(), 4, "four clue concepts documented")
	_expect(mandatory.flag_clue_routine.size() >= 4, "routine clue has redundant routes")
	_expect(mandatory.flag_clue_promise.size() >= 3, "promise clue has redundant routes")
	_expect(mandatory.flag_clue_absence.size() >= 3, "absence clue has redundant routes")
	_expect_equal(mandatory.flag_clue_closure, ["chk_living_closure"], "closure requires synthesis check")
	var check_ids: Array[String] = []
	for check_value in scenario.checks:
		check_ids.append(str(check_value.check_id))
	for clue_routes_value in mandatory.values():
		for check_id_value in clue_routes_value:
			_expect(str(check_id_value) in check_ids, "mandatory clue route check exists: %s" % check_id_value)
	_expect(_find_check("chk_manager_key").type == "skill_any", "manager key uses canonical skill_any")
	_expect(_find_check("chk_neighbor_reassure").type == "skill_any", "neighbor dialogue uses skill_any")
	_expect(_find_check("chk_phone_truth").type == "skill_any", "phone dialogue uses skill_any")
	_expect(_find_check("chk_sync_evade").ability_id == "agility", "escape redesigned for new ability")
	_expect(_find_check("chk_sync_will").ability_id == "will", "psychological resistance uses will")


func _test_all_scenes_and_mechanics() -> void:
	var context := _context([1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	_expect_equal(str(runtime.session.current_scene_id), "scene_intro", "starts at intro")
	_expect("item_flashlight" in runtime.session.scenario_inventory, "start grants flashlight")
	_expect("item_bandage" in runtime.session.scenario_inventory, "start grants bandage")
	_go(runtime, "choice_intro_examine", "scene_entrance")
	var mailbox := runtime.choose("choice_entrance_mailbox")
	_expect_equal(str(mailbox.outcome_id), "resonance", "mailbox fixed RNG resonance")
	_expect(bool(runtime.session.flags.flag_clue_absence), "mailbox grants absence clue")
	_expect(bool(runtime.session.flags.flag_clue_promise), "mailbox resonance grants promise clue")
	_go(runtime, "choice_entrance_manager", "scene_manager")
	var key := runtime.choose("choice_manager_key", "persuasion")
	_expect(bool(key.success), "manager skill_any succeeds")
	_expect_equal(str(key.selected_skill_id), "persuasion", "only selected manager skill used")
	_expect("persuasion" in runtime.session.used_skill_ids, "selected persuasion registered")
	_expect("deception" not in runtime.session.used_skill_ids, "unselected deception excluded")
	_expect(bool(runtime.session.flags.flag_has_key), "manager grants key flag")
	_expect("item_key_305" in runtime.session.scenario_inventory, "manager grants key item")
	var records := runtime.choose("choice_manager_records")
	_expect(bool(records.success), "records check resolves")
	_expect(bool(runtime.session.flags.flag_clue_routine), "records resonance grants routine clue")
	_go(runtime, "choice_manager_hallway", "scene_hallway")
	_expect_equal(int(runtime.investigator.derived.erosion), 2, "hallway exposure adds redesigned erosion")
	var tracks := runtime.choose("choice_hallway_tracks")
	_expect(bool(tracks.success), "tracks check resolves")
	_expect_equal(int(runtime.investigator.derived.boundary_knowledge), 1, "systematic resonance can grant boundary knowledge")
	_go(runtime, "choice_hallway_neighbor", "scene_neighbor")
	var reassure := runtime.choose("choice_neighbor_reassure", "psychology")
	_expect(bool(reassure.success), "neighbor skill_any resolves")
	_expect("psychology" in runtime.session.used_skill_ids, "neighbor selected skill registered")
	_expect("item_chizuru_number" in runtime.session.scenario_inventory, "neighbor grants phone number")
	_go(runtime, "choice_neighbor_phone", "scene_phone")
	var phone := runtime.choose("choice_phone_truth", "persuasion")
	_expect(bool(phone.success), "phone skill_any resolves")
	_go(runtime, "choice_phone_return", "scene_living")
	_expect_equal(int(runtime.investigator.derived.erosion), 6, "living exposure adds four erosion")
	var search := runtime.choose("choice_living_search")
	_expect(bool(search.success), "living investigation resolves")
	_expect("item_fukase_notebook" in runtime.session.scenario_inventory, "notebook discovered")
	var closure := runtime.choose("choice_living_closure")
	_expect(bool(closure.success), "mandatory clue synthesis resolves")
	_expect(bool(runtime.session.flags.flag_clue_closure), "closure clue unlocked")
	_go(runtime, "choice_living_kitchen", "scene_kitchen")
	var before_vitality := int(runtime.investigator.derived.vitality_current)
	var hazard := runtime.choose("choice_kitchen_dark")
	_expect(bool(hazard.success), "automatic kitchen hazard resolves")
	_expect_equal(str(hazard.outcome_id), "severance", "hazard uses automatic failure outcome")
	_expect_equal(int(runtime.investigator.derived.vitality_current), before_vitality - 1, "kitchen damage is vitality -1")
	_expect("status_wound_minor" in runtime.investigator.statuses, "kitchen applies temporary wound status")
	var treat := runtime.choose("choice_kitchen_treat")
	_expect(bool(treat.success), "medicine check resolves")
	_expect_equal(int(runtime.investigator.derived.vitality_current), before_vitality, "medicine restores vitality")
	_expect("status_wound_minor" not in runtime.investigator.statuses, "medicine clears wound status")
	_expect("item_bandage" not in runtime.session.scenario_inventory, "medicine consumes bandage")
	_go(runtime, "choice_kitchen_return", "scene_living")
	var cleanup := runtime.choose("choice_living_cleanup")
	_expect(bool(cleanup.success), "cleanup automatic action resolves")
	_expect_equal(int(context.rng.calls), 9, "automatic cleanup and hazard do not consume RNG")
	_go(runtime, "choice_living_climax", "scene_climax")
	_expect(int(runtime.investigator.derived.erosion) >= 16, "climax exposure accumulates erosion")
	_go(runtime, "choice_climax_sit", "scene_sync")
	_expect(int(runtime.investigator.derived.erosion) >= 24, "sync exposure accumulates erosion")
	var linger := runtime.choose("choice_sync_will")
	_expect(bool(linger.success), "will escape reaches ending")
	_expect_equal(str(linger.ending_id), "end_linger", "will escape reaches linger")
	_expect("echo_of_empty_room" in runtime.investigator.statuses, "linger grants persistent status")
	_expect_equal(int(runtime.investigator.progression.unspent_growth_points), 3, "linger grants growth")
	_expect_equal(_fragment_hook_amount(runtime.session), 3, "linger carries special fragment hook")
	var visited: Dictionary = runtime.session.scene_entry_counts
	for scene_id in ["scene_intro", "scene_entrance", "scene_manager", "scene_hallway", "scene_neighbor", "scene_phone", "scene_living", "scene_kitchen", "scene_climax", "scene_sync"]:
		_expect(visited.has(scene_id), "full route reaches scene: %s" % scene_id)


func _test_access_fallback_after_failed_checks() -> void:
	var context := _context([91, 91, 91])
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	_go(runtime, "choice_intro_manager", "scene_manager")
	var key := runtime.choose("choice_manager_key", "persuasion")
	_expect_equal(str(key.outcome_id), "severance", "manager can refuse the key")
	_go(runtime, "choice_manager_hallway", "scene_hallway")
	var lock := runtime.choose("choice_hallway_lock")
	_expect_equal(str(lock.outcome_id), "severance", "tool attempt can fail")
	_go(runtime, "choice_hallway_neighbor", "scene_neighbor")
	var reassure := runtime.choose("choice_neighbor_reassure", "psychology")
	_expect_equal(str(reassure.outcome_id), "severance", "neighbor reassurance can fail")
	_expect(bool(runtime.session.flags.get("flag_neighbor_help", false)), "failed access route still provides a physical fallback")
	_go(runtime, "choice_neighbor_return", "scene_hallway")
	var available_ids: Array[String] = []
	for choice in runtime.available_choices():
		available_ids.append(str(choice.get("choice_id", "")))
	_expect("choice_hallway_enter" in available_ids, "all failed access checks cannot soft-lock SCN_001")
	_go(runtime, "choice_hallway_enter", "scene_living")


func _test_all_endings() -> void:
	var cases := [
		{"ending": "end_release", "fragment": 4, "growth": 4, "lost": false},
		{"ending": "end_partial", "fragment": 2, "growth": 3, "lost": false},
		{"ending": "end_survive", "fragment": 2, "growth": 2, "lost": false},
		{"ending": "end_flee", "fragment": 2, "growth": 1, "lost": false},
		{"ending": "end_linger", "fragment": 3, "growth": 3, "lost": false},
		{"ending": "end_vanish", "fragment": 1, "growth": 0, "lost": true}
	]
	for case in cases:
		var context := _context([1, 1, 1, 1, 1, 1])
		var runtime: OriginalScenarioRuntime = context.runtime
		runtime.start()
		_prepare_climax(runtime, str(case.ending))
		var result: Dictionary
		match str(case.ending):
			"end_release": result = runtime.choose("choice_climax_release")
			"end_partial": result = runtime.choose("choice_climax_partial")
			"end_survive": result = runtime.choose("choice_climax_survive")
			"end_flee": result = runtime.choose("choice_climax_flee")
			"end_linger":
				runtime.choose("choice_climax_sit")
				result = runtime.choose("choice_sync_evade")
			"end_vanish":
				runtime.choose("choice_climax_sit")
				result = runtime.choose("choice_sync_vanish")
		_expect(bool(result.success), "ending route succeeds: %s" % case.ending)
		_expect_equal(str(result.ending_id), str(case.ending), "correct ending reached")
		_expect_equal(bool(result.lost), bool(case.lost), "ending loss classification")
		_expect_equal(_fragment_hook_amount(runtime.session), int(case.fragment), "ending fragment hook amount")
		_expect_equal(int(context.save.protagonist.page_fragments), int(case.fragment), "ending formally grants page fragments")
		_expect(bool(result.get("ending_reward", {}).get("applied", false)), "ending reward service applies once")
		_expect_equal(int(runtime.investigator.progression.unspent_growth_points), int(case.growth), "ending growth amount")
		_expect(context.save.scenario_history.has("v2:SCN_001"), "ending updates v2 history")
		_expect_equal(context.save.protagonist.ending_archive.size(), 1, "ending archive records once")
		if bool(case.lost):
			_expect(context.save.protagonist.active_investigator_id == null, "loss clears active investigator")
			_expect_equal(context.save.protagonist.investigator_archive.size(), 1, "loss archives investigator")
			_expect_equal(str(runtime.investigator.loss.loss_reason), "disappearance", "vanish loss reason")
		else:
			_expect_equal(str(context.save.protagonist.active_investigator_id), "scn001_v2_investigator", "survivor remains active")


func _test_save_resume() -> void:
	var context := _context([1, 1, 1])
	var runtime: OriginalScenarioRuntime = context.runtime
	runtime.start()
	runtime.choose("choice_intro_manager")
	var key := runtime.choose("choice_manager_key", "persuasion")
	_expect(bool(key.success), "pre-save skill_any resolved")
	var calls_before := int(context.rng.calls)
	var loaded := SaveV2Loader.new().load(JSON.parse_string(JSON.stringify(context.save)))
	_expect(bool(loaded.success), "SCN_001 v2 active save validates: %s" % [loaded.get("errors", [])])
	var resumed_rng := FixedRandomSource.new([100])
	var resumed := OriginalScenarioRuntime.new(loaded.payload, scenario, resumed_rng)
	_expect(resumed.is_ready(), "SCN_001 runtime resumes")
	_expect(bool(resumed.start().resumed), "resume does not re-enter scene")
	_expect_equal(str(resumed.session.current_scene_id), "scene_manager", "current scene restored")
	_expect(resumed.session.resolved_checks.has("chk_manager_key"), "resolved key check restored")
	_expect("item_key_305" in resumed.session.scenario_inventory, "key inventory restored")
	var retry := resumed.choose("choice_manager_key", "deception")
	_expect(not bool(retry.success), "resolved choice cannot rerun")
	_expect_equal(int(resumed_rng.calls), 0, "resume never rerolls resolved check")
	_expect_equal(calls_before, 1, "initial check consumed exactly one roll")


func _prepare_climax(runtime: OriginalScenarioRuntime, ending_id: String) -> void:
	runtime.choose("choice_intro_manager")
	runtime.choose("choice_manager_key", "persuasion")
	runtime.choose("choice_manager_hallway")
	runtime.choose("choice_hallway_enter")
	if ending_id == "end_release":
		runtime.choose("choice_living_search")
		runtime.choose("choice_living_closure")
	elif ending_id == "end_partial":
		runtime.choose("choice_living_search")
	elif ending_id == "end_survive":
		runtime.choose("choice_living_cleanup")
	runtime.choose("choice_living_climax")


func _go(runtime: OriginalScenarioRuntime, choice_id: String, scene_id: String) -> void:
	var result := runtime.choose(choice_id)
	_expect(bool(result.success), "navigation succeeds: %s" % choice_id)
	_expect_equal(str(runtime.session.current_scene_id), scene_id, "navigation target: %s" % choice_id)


func _context(rolls: Array[int]) -> Dictionary:
	var save := SaveV2Model.create_new("SCN001 主人公", "scn001_v2_protagonist", "2026-08-13T17:00:00Z")
	var investigator := _make_investigator()
	var registration := registry.register_investigator(save, investigator, true)
	_expect(bool(registration.success), "fixture investigator registered: %s" % [registration.get("errors", [])])
	var rng := FixedRandomSource.new(rolls)
	var runtime := OriginalScenarioRuntime.new(save, scenario, rng)
	_expect(runtime.is_ready(), "SCN_001 runtime initializes: %s" % [runtime.initialization_errors])
	return {"save": save, "runtime": runtime, "rng": rng}


func _make_investigator() -> Dictionary:
	var draft := drafts.create()
	drafts.set_name(draft, "SCN001 探索者")
	drafts.set_age(draft, 31)
	drafts.set_occupation(draft, "journalist")
	for unused in range(5): drafts.increase_ability(draft, "body")
	for unused in range(5): drafts.increase_ability(draft, "will")
	for unused in range(2): drafts.increase_ability(draft, "sense")
	drafts.allocate_occupation_skill(draft, "investigation", 3)
	drafts.allocate_occupation_skill(draft, "observation", 3)
	drafts.allocate_occupation_skill(draft, "persuasion", 2)
	drafts.allocate_occupation_skill(draft, "psychology", 2)
	drafts.allocate_free_skill(draft, "listening", 2)
	drafts.allocate_free_skill(draft, "craft", 1)
	drafts.allocate_free_skill(draft, "intuition", 1)
	drafts.allocate_free_skill(draft, "evasion", 1)
	var result := drafts.finalize(draft, "scn001_v2_investigator", "2026-08-13T17:00:00Z")
	_expect(bool(result.success), "fixture investigator finalizes: %s" % [result.get("errors", [])])
	return result.investigator


func _fragment_hook_amount(session: Dictionary) -> int:
	var total := 0
	for hook_value in session.get("hooks", []):
		if hook_value is Dictionary and str(hook_value.get("type", "")) == "page_fragment_hook":
			total += int(hook_value.get("metadata", {}).get("amount", 0))
	return total


func _find_check(check_id: String) -> Dictionary:
	for check_value in scenario.checks:
		if str(check_value.check_id) == check_id:
			return check_value
	return {}


func _load_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _sha256(path: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(FileAccess.get_file_as_bytes(path))
	return context.finish().hex_encode().to_upper()
