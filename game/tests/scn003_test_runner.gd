extends SceneTree

var assertions := 0
var failures := 0


func _initialize() -> void:
	print("SCN_003 integration tests")
	_test_contract()
	_test_source_mapping()
	_test_all_endings()
	_test_combat_routes()
	_test_growth_contract()
	_test_voluntary_exit()
	_test_return_to_previous_scene()
	_test_interruption_reload()
	_test_v11_content_migration()
	print("%d assertions, %d failures" % [assertions, failures])
	quit(1 if failures > 0 else 0)


func _test_contract() -> void:
	var scenario := _load_scenario()
	_expect(not scenario.is_empty(), "SCN_003 loads")
	_expect_equal(str(scenario.get("scenario_id", "")), "SCN_003", "scenario ID")
	_expect_equal(str(scenario.get("schema_version", "")), "1.0", "schema version")
	_expect_equal(str(scenario.get("scenario_version", "")), "v1.1", "scenario version")
	_expect(not bool(scenario.get("development_only", true)), "formal scenario")
	_expect_equal(scenario.get("scenes", []).size(), 17, "17 scenes")
	_expect_equal(_choice_count(scenario), 93, "93 authored choices")
	_expect_equal(scenario.get("checks", []).size(), 27, "27 checks")
	_expect_equal(scenario.get("locations", []).size(), 9, "9 locations")
	_expect_equal(scenario.get("npcs", []).size(), 5, "5 NPCs")
	_expect_equal(scenario.get("clues", []).size(), 6, "6 clues")
	_expect_equal(scenario.get("items", []).size(), 9, "9 items")
	_expect_equal(scenario.get("endings", []).size(), 10, "10 endings")
	_expect_equal(scenario.get("statuses", []).size(), 2, "2 statuses")
	_expect(ScenarioValidator.new().validate(scenario).is_empty(), "runtime validation")
	var types := {"skill": 0, "skill_any": 0, "skill_or_characteristic": 0, "san": 0}
	for check_value in scenario.checks:
		types[str(check_value.type)] = int(types.get(str(check_value.type), 0)) + 1
		for rank in ["critical", "special", "success", "failure", "fumble"]:
			_expect(check_value.result_branches.has(rank), "five-rank branch: %s/%s" % [check_value.check_id, rank])
		if str(check_value.type) == "san":
			_expect(not bool(check_value.growth_eligible), "SAN growth disabled: %s" % check_value.check_id)
	_expect_equal(types.skill, 4, "4 skill checks")
	_expect_equal(types.skill_any, 10, "10 skill_any checks")
	_expect_equal(types.skill_or_characteristic, 7, "7 mixed checks")
	_expect_equal(types.san, 6, "6 SAN checks")
	var exit_scenes := 0
	for scene_value in scenario.scenes:
		_expect(not str(scene_value.get("body", "")).is_empty(), "scene body: %s" % scene_value.scene_id)
		if bool(scene_value.get("allow_voluntary_exit", false)):
			exit_scenes += 1
			_expect_equal(str(scene_value.get("exit_ending_id", "")), "e_evacuate", "exit target: %s" % scene_value.scene_id)
	_expect_equal(exit_scenes, 4, "4 voluntary exit scenes")
	var lost_ids: Array[String] = []
	for ending_value in scenario.endings:
		if bool(ending_value.get("lost", false)):
			lost_ids.append(str(ending_value.ending_id))
	lost_ids.sort()
	_expect_equal(lost_ids, ["e_into_calm", "e_slain"], "only two warned lost endings")
	var repository := ScenarioRepository.new()
	repository.load_all()
	_expect(repository.errors.is_empty(), "repository loads SCN_003")
	var formal_ids: Array[String] = []
	for value in repository.list_all(false):
		formal_ids.append(str(value.scenario_id))
	_expect("SCN_001" in formal_ids, "SCN_001 remains listed")
	_expect("SCN_002" in formal_ids, "SCN_002 remains listed")
	_expect("SCN_003" in formal_ids, "SCN_003 is listed")


func _test_source_mapping() -> void:
	var imported := _load_scenario()
	var source := _load_json_absolute(ProjectSettings.globalize_path(
		"res://../シナリオ/03_完成/SCN_003_凪の鐘/scenario.json"
	))
	_expect(not source.is_empty(), "formal source JSON is readable")
	_expect_equal(source.get("scenes", []).size(), imported.get("scenes", []).size(), "source scene count")
	_expect_equal(_choice_count(source), _choice_count(imported), "source choice count")
	_expect_equal(source.get("checks", []).size(), imported.get("checks", []).size(), "source check count")
	_expect_equal(source.get("endings", []).size(), imported.get("endings", []).size(), "source ending count")
	_expect_equal(source, imported, "canonical import preserves the formal source")


func _test_all_endings() -> void:
	var ending_steps := {
		"e_return": [["s_bell_platform_c1", 0], ["s_ring_bell_c1", 0], ["s_ring_bell_c2", 0], ["s_ring_bell_c3", 0], ["action_s_ring_bell_k1_o1", 1], ["s_ring_bell_c4", 0]],
		"e_still_bell": [["s_bell_platform_c1", 0], ["s_ring_bell_c1", 0], ["s_ring_bell_c2", 0], ["s_ring_bell_c3", 0], ["action_s_ring_bell_k1_o1", 1], ["s_ring_bell_c5", 1]],
		"e_seal": [["s_bell_platform_c2", 0], ["action_s_break_plate_k1_o1", 1]],
		"e_sacrifice": [["s_bell_platform_c3", 0]],
		"e_widen": [["s_bell_platform_c4", 0]],
		"e_profit": [["s_bell_platform_c5", 0]],
		"e_into_calm": [["s_bell_platform_c6", 1], ["s_into_calm_c2", 0]],
		"e_slay": [["s_bell_platform_c7", 0], ["s_combat_prep_c3", 1], ["action_s_combat_k1_o1", 1], ["action_s_combat_k2_o1", 1]],
		"e_slain": [["s_bell_platform_c7", 0], ["s_combat_prep_c3", 1], ["action_s_combat_k1_o1", 1], ["action_s_combat_k2_o1", 100], ["action_s_combat_k3_o1", 100]]
	}
	var reached_scenes: Dictionary = {}
	for ending_id in ending_steps:
		var fixture := _new_fixture("ending_%s" % ending_id)
		_play_route(fixture.runner, fixture.dice, _full_route_to_bell())
		_play_route(fixture.runner, fixture.dice, ending_steps[ending_id])
		_expect_equal(str(fixture.runner.session.ending_id), ending_id, "route reaches %s" % ending_id)
		_expect_equal(str(fixture.runner.session.session_state), "LOST" if ending_id in ["e_into_calm", "e_slain"] else "COMPLETED", "state for %s" % ending_id)
		_expect("SCN_003" in fixture.runner.investigator.attempted_scenarios, "attempt recorded: %s" % ending_id)
		_expect("SCN_003" in fixture.runner.account.completed_scenarios, "account completion: %s" % ending_id)
		_expect(ending_id in fixture.runner.account.discovered_endings, "ending discovery: %s" % ending_id)
		_expect(not InvestigatorService.can_attempt(fixture.runner.investigator, "SCN_003"), "retry blocked: %s" % ending_id)
		for scene_id in fixture.runner.session.scene_history:
			reached_scenes[str(scene_id)] = true
		reached_scenes[str(fixture.runner.session.current_scene_id)] = true
		if ending_id == "e_still_bell":
			_expect("heard_the_still_bell" in fixture.runner.investigator.conditions, "still bell status persists")
			_expect(fixture.runner.investigator.condition_metadata.has("heard_the_still_bell"), "still bell metadata persists")
		if ending_id == "e_slain":
			_expect_equal(str(fixture.runner.investigator.status), "LOST", "combat death loses investigator")
			_expect_equal(fixture.runner.account.historical_investigators.size(), 1, "combat death is archived")
	for scene_value in _load_scenario().scenes:
		if str(scene_value.scene_id) != "s_playback":
			_expect(reached_scenes.has(str(scene_value.scene_id)), "scene reached by concrete route: %s" % scene_value.scene_id)

	var exit_fixture := _new_fixture("ending_e_evacuate")
	exit_fixture.runner.choose("s_intro_c2")
	var exit_result: Dictionary = exit_fixture.runner.choose("s_harbor_exit")
	_expect(not exit_result.has("error"), "e_evacuate route resolves")
	_expect_equal(str(exit_fixture.runner.session.ending_id), "e_evacuate", "route reaches e_evacuate")


func _test_combat_routes() -> void:
	var assisted := _new_fixture("assisted_combat")
	_play_route(assisted.runner, assisted.dice, _full_route_to_bell())
	_play_route(assisted.runner, assisted.dice, [
		["s_bell_platform_c7", 0], ["s_combat_prep_c1", 0],
		["s_combat_prep_c3", 1], ["s_combat_c_npc", 0], ["s_combat_c_coop", 0]
	])
	_expect_equal(str(assisted.runner.session.ending_id), "e_slay", "earned Kaito support defeats the vessel")
	_expect(bool(assisted.runner.session.flags.get("f_kaito_fights", false)), "Kaito support flag is earned")

	var seal := _new_fixture("researched_combat")
	_play_route(seal.runner, seal.dice, _full_route_to_bell())
	_play_route(seal.runner, seal.dice, [
		["s_bell_platform_c7", 0], ["action_s_combat_prep_k1_o1", 1],
		["s_combat_prep_c3", 1], ["s_combat_c_sound", 0], ["s_combat_c_seal", 0]
	])
	_expect_equal(str(seal.runner.session.ending_id), "e_seal", "research and Makihara expose a sealing route")
	_expect(bool(seal.runner.session.flags.get("f_weak_exposed", false)), "counterphase exposes weakness")

	var escape := _new_fixture("combat_escape")
	_play_route(escape.runner, escape.dice, _full_route_to_bell())
	_play_route(escape.runner, escape.dice, [
		["s_bell_platform_c7", 0], ["s_combat_prep_c2", 0],
		["s_combat_prep_c3", 1], ["s_combat_c_flee0a", 0]
	])
	_expect_equal(str(escape.runner.session.ending_id), "e_evacuate", "prepared escape works before attacking")
	_expect_equal(_roll_count(escape.runner.session.roll_history, "s_combat_k1"), 0, "escape does not force a combat roll")


func _test_growth_contract() -> void:
	var veteran := _new_fixture("veteran_growth")
	_play_route(veteran.runner, veteran.dice, _full_route_to_bell())
	_play_route(veteran.runner, veteran.dice, [
		["s_bell_platform_c7", 0], ["s_combat_prep_c3", 1],
		["action_s_combat_k1_o1", 1], ["action_s_combat_k2_o1", 1]
	])
	_expect_equal(veteran.runner.session.growth_marks.count("回避"), 1, "used combat skill grows once")
	_expect("@STR*5" not in veteran.runner.session.growth_marks, "derived STR never grows")
	_expect("@SAN" not in veteran.runner.session.growth_marks, "SAN never grows")
	var str_route := _new_fixture("derived_combat")
	_play_route(str_route.runner, str_route.dice, _full_route_to_bell())
	_play_route(str_route.runner, str_route.dice, [
		["s_bell_platform_c7", 0], ["s_combat_prep_c3", 1],
		["action_s_combat_k1_o2", 1], ["action_s_combat_k2_o2", 1]
	])
	_expect_equal(str(str_route.runner.session.ending_id), "e_slay", "STR route can defeat fixed boss")
	_expect("回避" not in str_route.runner.session.growth_marks, "unused evasion does not grow")
	_expect("@STR*5" not in str_route.runner.session.growth_marks, "derived combat choice remains ineligible")


func _test_voluntary_exit() -> void:
	var expected := ["s_harbor", "s_prepare", "s_bell_platform", "s_combat_prep"]
	for scene_id in expected:
		var fixture := _new_fixture("exit_%s" % scene_id)
		_play_route(fixture.runner, fixture.dice, _full_route_to_bell())
		if scene_id == "s_harbor":
			fixture = _new_fixture("exit_harbor")
			fixture.runner.choose("s_intro_c2")
		elif scene_id == "s_prepare":
			fixture = _new_fixture("exit_prepare")
			_play_route(fixture.runner, fixture.dice, _full_route_to_prepare())
		elif scene_id == "s_combat_prep":
			fixture.runner.choose("s_bell_platform_c7")
		_expect("%s_exit" % scene_id in _available_ids(fixture.runner), "voluntary exit available: %s" % scene_id)
		var result: Dictionary = fixture.runner.choose("%s_exit" % scene_id)
		_expect(not result.has("error"), "voluntary exit resolves: %s" % scene_id)
		_expect_equal(str(fixture.runner.session.ending_id), "e_evacuate", "voluntary exit ending: %s" % scene_id)


func _test_return_to_previous_scene() -> void:
	var fixture := _new_fixture("return_previous")
	_play_route(fixture.runner, fixture.dice, [
		["s_intro_c1", 1], ["action_s_ship_k2_o1", 1], ["s_ship_c1", 0], ["s_playback_c1", 0]
	])
	_expect_equal(str(fixture.runner.session.current_scene_id), "s_playback", "playback stays open")
	fixture.runner.choose("s_playback_c2")
	_expect_equal(str(fixture.runner.session.current_scene_id), "s_ship", "return_to_previous_scene returns to ship")
	_expect_equal(_roll_count(fixture.runner.session.roll_history, "s_ship_san"), 1, "return does not repeat ship SAN")


func _test_interruption_reload() -> void:
	var fixture := _new_fixture("combat_resume", 4)
	_play_route(fixture.runner, fixture.dice, _full_route_to_bell())
	_play_route(fixture.runner, fixture.dice, [
		["s_bell_platform_c7", 0], ["s_combat_prep_c2", 0],
		["s_combat_prep_c3", 1], ["action_s_combat_k1_o1", 1]
	])
	var save_path := "user://tests/scn003_combat_resume.json"
	_cleanup_save_files(save_path)
	var save := SaveService.new(save_path)
	_expect(save.save_all(fixture.runner.account, fixture.runner.investigator, fixture.runner.session), "combat checkpoint saves")
	var before := _snapshot(fixture.runner)
	var loaded := save.load_all()
	var resumed := ScenarioRunner.new(loaded.scenario_session.scenario_snapshot, loaded.player_account, loaded.investigator, loaded.scenario_session, DiceService.new(9303))
	var persisted_before: Dictionary = JSON.parse_string(JSON.stringify(before))
	_expect_equal(_snapshot(resumed), persisted_before, "combat checkpoint reload is exact")
	_expect_equal(_roll_count(resumed.session.roll_history, "s_combat_k1"), 1, "completed first strike is not rerolled")
	_expect("action_s_combat_k1_o1" not in _available_ids(resumed), "completed first strike is hidden after reload")
	resumed.dice.force_next_roll(1)
	var result: Dictionary = resumed.choose("action_s_combat_k2_o1")
	_expect(not result.has("error"), "resumed decisive strike resolves")
	_expect_equal(str(resumed.session.ending_id), "e_slay", "resumed combat reaches victory")
	_expect_equal(_roll_count(resumed.session.roll_history, "s_combat_k1"), 1, "resume never duplicates first strike")
	_cleanup_save_files(save_path)


func _test_v11_content_migration() -> void:
	var fixture := _new_fixture("v11_migration")
	fixture.runner.choose("s_intro_c1")
	var legacy_session: Dictionary = fixture.runner.session.duplicate(true)
	legacy_session["scenario_version"] = "v1.0"
	legacy_session.scenario_snapshot["scenario_version"] = "v1.0"
	var roll_count_before: int = legacy_session.roll_history.size()
	var choice_count_before: int = legacy_session.choice_history.size()
	_expect(
		ScenarioMigration.migrate_session(legacy_session, _load_scenario()),
		"v1.0進行中セーブをv1.1本文へ移行"
	)
	_expect_equal(str(legacy_session.scenario_version), "v1.1", "session version updates")
	_expect_equal(legacy_session.roll_history.size(), roll_count_before, "migration does not rerun rolls")
	_expect_equal(legacy_session.choice_history.size(), choice_count_before, "migration preserves choices")
	_expect(
		str(legacy_session.scenario_snapshot.scenes[0].body).contains("片瀬「"),
		"migration receives expanded NPC dialogue"
	)


func _full_route_to_prepare() -> Array:
	var route := _full_route_to_bell()
	route.pop_back()
	return route


func _full_route_to_bell() -> Array:
	return [
		["s_intro_c1", 1],
		["action_s_ship_k1_o1", 1], ["action_s_ship_k2_o1", 1],
		["s_ship_c1", 0], ["s_playback_c1", 0], ["s_playback_c2", 0], ["s_ship_c2", 0],
		["action_s_harbor_k1_o1", 1],
		["s_harbor_c2", 0], ["action_s_hall_k1_o1", 1], ["action_s_hall_k2_o1", 1], ["s_hall_c1", 0],
		["s_harbor_c1", 0], ["action_s_miwa_house_k1_o1", 1], ["action_s_miwa_house_k2_o1", 1],
		["s_miwa_house_c1", 0], ["s_miwa_house_c3", 0], ["s_miwa_house_c2", 0],
		["s_harbor_c3", 0], ["action_s_belfry_k1_o1", 1], ["action_s_belfry_k2_o1", 1], ["s_belfry_c1", 0],
		["s_harbor_c4", 0], ["action_s_lighthouse_k1_o1", 1], ["action_s_lighthouse_k2_o1", 1], ["s_lighthouse_c1", 0],
		["s_harbor_c5", 1], ["action_s_cave_k1_o1", 1], ["s_cave_c2", 0],
		["s_harbor_c6", 1], ["action_s_breakwater_k1_o1", 1], ["action_s_breakwater_k2_o1", 1],
		["s_breakwater_c1", 0], ["s_breakwater_c2", 0],
		["s_harbor_c8", 0], ["action_s_prepare_k1_o1", 1], ["s_prepare_c1", 1]
	]


func _snapshot(runner: ScenarioRunner) -> Dictionary:
	return {
		"scene": runner.session.current_scene_id,
		"flags": runner.session.flags.duplicate(true),
		"clues": runner.session.clues.duplicate(true),
		"items": runner.session.temporary_items.duplicate(true),
		"statuses": runner.session.temporary_statuses.duplicate(true),
		"rolls": runner.session.roll_history.duplicate(true),
		"choices": runner.session.choice_history.duplicate(true),
		"history": runner.session.scene_history.duplicate(true),
		"events": runner.session.event_log.duplicate(true),
		"hp": runner.investigator.current_hp,
		"san": runner.investigator.current_san,
		"mp": runner.investigator.current_mp,
		"nox": runner.account.nox_affinity,
		"revision": runner.session.revision
	}


func _new_fixture(label: String, affinity: int = 0) -> Dictionary:
	var scenario := _load_scenario()
	var dice := DiceService.new(3003)
	var account := ModelFactory.new_player_account("SCN_003 tests")
	account.nox_affinity = affinity
	var service := InvestigatorService.new(dice)
	var investigator := service.create_investigator(label, 30, "investigator", _attributes())
	var session := ModelFactory.new_scenario_session(scenario, str(investigator.investigator_id))
	var runner := ScenarioRunner.new(scenario, account, investigator, session, dice)
	runner.start()
	return {"runner": runner, "dice": dice}


func _play_route(runner: ScenarioRunner, dice: DiceService, route: Array) -> void:
	for step_value in route:
		var step: Array = step_value
		if int(step[1]) > 0:
			dice.force_next_roll(int(step[1]))
		var result: Dictionary = runner.choose(str(step[0]))
		_expect(not result.has("error"), "route step: %s" % step[0])


func _available_ids(runner: ScenarioRunner) -> Array[String]:
	var ids: Array[String] = []
	for value in runner.available_choices():
		ids.append(str(value.choice_id))
	return ids


func _roll_count(rolls: Array, check_id: String) -> int:
	var count := 0
	for value in rolls:
		if value is Dictionary and str(value.get("check_id", "")) == check_id:
			count += 1
	return count


func _choice_count(scenario: Dictionary) -> int:
	var count := 0
	for scene_value in scenario.get("scenes", []):
		count += scene_value.get("choices", []).size()
	return count


func _load_scenario() -> Dictionary:
	return _load_json_absolute(ProjectSettings.globalize_path("res://data/scenarios/SCN_003.json"))


func _load_json_absolute(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}


func _attributes() -> Dictionary:
	return {"STR": 10, "CON": 10, "POW": 10, "DEX": 10, "APP": 10, "SIZ": 10, "INT": 10, "EDU": 10}


func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if condition:
		return
	failures += 1
	push_error(message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s (actual=%s expected=%s)" % [message, actual, expected])
