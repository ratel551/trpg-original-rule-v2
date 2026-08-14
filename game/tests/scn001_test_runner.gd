extends SceneTree

var assertions := 0
var failures := 0

func _initialize() -> void:
	print("SCN_001 integration tests")
	_test_contract()
	_test_all_endings()
	_test_release_fallback()
	_test_explicit_recheck()
	_test_low_skill_route()
	_test_selected_skill_and_growth()
	_test_growth_routes()
	_test_finalized_mechanics()
	_test_save_migration()
	_test_voluntary_exit_contract()
	_test_interruption_reload()
	print("%d assertions, %d failures" % [assertions, failures])
	quit(1 if failures > 0 else 0)

func _test_contract() -> void:
	var scenario := _load_scenario()
	_expect(not scenario.is_empty(), "SCN_001 can be loaded")
	_expect_equal(str(scenario.get("scenario_id", "")), "SCN_001", "scenario ID")
	_expect_equal(str(scenario.get("schema_version", "")), "1.0", "canonical schema")
	_expect_equal(str(scenario.get("source_schema_version", "")), "0.2-draft", "source schema retained")
	_expect_equal(str(scenario.get("scenario_version", "")), "v0.2", "scenario version retained")
	_expect_equal(scenario.get("scenes", []).size(), 10, "all scenes imported")
	_expect_equal(scenario.get("endings", []).size(), 6, "all endings imported")
	_expect_equal(scenario.get("npcs", []).size(), 4, "all NPCs imported")
	_expect_equal(scenario.get("locations", []).size(), 5, "all locations imported")
	_expect_equal(scenario.get("checks", []).size(), 21, "all finalized checks imported")
	_expect_equal(scenario.get("statuses", []).size(), 2, "temporary and persistent statuses imported")
	_expect(ScenarioValidator.new().validate(scenario).is_empty(), "canonical scenario validates")
	_expect(not bool(scenario.get("development_only", true)), "formal scenario is not development-only")
	var source_files: Array[String] = []
	for source_value in scenario.get("metadata", {}).get("source_manifest", []):
		source_files.append(str(source_value.get("file", "")))
	_expect_equal(source_files.size(), 14, "all formal source files are fingerprinted")
	_expect("integration_manifest.md" in source_files, "integration manifest is fingerprinted")
	var ignored_requirements: Array = scenario.get("metadata", {}).get(
		"ignored_legacy_requirements",
		[]
	)
	_expect_equal(ignored_requirements.size(), 0, "all finalized requirements are canonical")
	for scene_value in scenario.get("scenes", []):
		_expect(not str(scene_value.get("body", "")).is_empty(), "scene body imported: %s" % scene_value.get("scene_id", ""))
	for ending_value in scenario.get("endings", []):
		_expect(not str(ending_value.get("body", "")).is_empty(), "ending body imported: %s" % ending_value.get("ending_id", ""))
	for clue_value in scenario.get("clues", []):
		if bool(clue_value.get("required", false)):
			_expect(clue_value.get("paths", []).size() >= 2, "required clue has multiple paths")
	var choice_ids: Array[String] = []
	for scene_value in scenario.get("scenes", []):
		for choice_value in scene_value.get("choices", []):
			choice_ids.append(str(choice_value.get("choice_id", "")))
	for expected_id in [
		"s_intro_c1", "s_intro_c2", "s_entrance_c3",
		"s_room_living_c3", "s_climax_c1", "s_climax_c5",
		"s_sync_check_c1", "s_sync_check_c2"
	]:
		_expect(expected_id in choice_ids, "manifest choice ID retained: %s" % expected_id)
	var check_ids: Array[String] = []
	for check_value in scenario.get("checks", []):
		check_ids.append(str(check_value.get("check_id", "")))
	for expected_id in [
		"s_entrance_k1", "s_manager_k1", "s_hallway_3f_san",
		"s_hallway_3f_k3", "s_room_living_k3", "s_room_kitchen_k2",
		"s_climax_san", "s_sync_check_k1", "s_sync_check_san"
	]:
		_expect(expected_id in check_ids, "manifest check ID retained: %s" % expected_id)
	var repository := ScenarioRepository.new()
	repository.load_all()
	var formal_ids: Array[String] = []
	for scenario_value in repository.list_all(false):
		formal_ids.append(str(scenario_value.get("scenario_id", "")))
	_expect("SCN_001" in formal_ids, "formal list contains SCN_001")
	_expect("DEV_TEST_001" not in formal_ids, "formal list excludes DEV_TEST_001")
	var bad_flag_reference := scenario.duplicate(true)
	bad_flag_reference.scenes[0].choices[0].enabled_conditions.append({
		"type": "flag",
		"key": "missing_formal_flag",
		"operator": "eq",
		"value": true
	})
	var bad_flag_errors := ScenarioValidator.new().validate(bad_flag_reference)
	_expect(
		_contains_fragment(bad_flag_errors, "missing_formal_flag"),
		"runtime validator rejects nonexistent flag reference"
	)

func _test_all_endings() -> void:
	var routes := {
		"e_release": [
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["action_s_room_living_k1", 1],
			["action_s_room_living_k2", 1],
			["s_room_living_c3", 1],
			["s_climax_c1", 0]
		],
		"e_partial": [
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["action_s_manager_k2", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["s_room_living_c3", 1],
			["s_climax_c2", 0]
		],
		"e_survive": [
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["action_s_room_living_k3", 0],
			["s_room_living_c3", 1],
			["s_climax_c3", 0]
		],
		"e_flee": [
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["s_room_living_c3", 1],
			["s_climax_c4", 0]
		],
		"e_linger": [
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["s_room_living_c3", 1],
			["s_climax_c5", 0],
			["action_s_sync_check_k1_o1", 1]
		],
		"e_vanish": [
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["s_room_living_c3", 1],
			["s_climax_c5", 0],
			["action_s_sync_check_k1_o1", 100],
			["s_sync_check_c2", 0]
		]
	}
	for ending_id in routes:
		var fixture := _new_fixture("route_%s" % ending_id)
		_play_route(fixture.runner, fixture.dice, routes[ending_id])
		_expect_equal(str(fixture.runner.session.get("ending_id", "")), ending_id, "route reaches %s" % ending_id)
		_expect_equal(
			str(fixture.runner.session.get("session_state", "")),
			"LOST" if ending_id == "e_vanish" else "COMPLETED",
			"session state for %s" % ending_id
		)
		_expect("SCN_001" in fixture.runner.investigator.get("attempted_scenarios", []), "attempt is permanent")
		_expect(ending_id in fixture.runner.account.get("discovered_endings", []), "ending discovery is permanent")
		_expect(not InvestigatorService.can_attempt(fixture.runner.investigator, "SCN_001"), "same investigator cannot retry")
		if ending_id == "e_vanish":
			_expect_equal(str(fixture.runner.investigator.get("status", "")), "LOST", "vanish loses investigator")
			_expect(fixture.runner.growth_results.is_empty(), "lost investigator receives no growth")
		else:
			_expect_equal(str(fixture.runner.investigator.get("status", "")), "ACTIVE", "survivor becomes active")
			_expect("item_flashlight" in fixture.runner.investigator.get("inventory", []), "survivor retains items")

func _test_release_fallback() -> void:
	var fixture := _new_fixture("release_fallback")
	_play_route(fixture.runner, fixture.dice, [
		["s_intro_c1", 0],
		["action_s_entrance_k1", 1],
		["s_entrance_c1", 0],
		["action_s_manager_k1_o1", 1],
		["action_s_manager_k2", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["s_room_living_c3", 1]
	])
	_expect(not bool(fixture.runner.session.flags.get("f_clue_closure", false)), "fallback route has no closure flag")
	_expect(bool(fixture.runner.session.flags.get("f_clue_routine", false)), "fallback route has routine")
	_expect(bool(fixture.runner.session.flags.get("f_clue_promise", false)), "fallback route has promise")
	var available_ids := _available_ids(fixture.runner)
	_expect("s_climax_c1" in available_ids, "I-note fallback unlocks release")
	fixture.runner.choose("s_climax_c1")
	_expect_equal(str(fixture.runner.session.get("ending_id", "")), "e_release", "fallback reaches release")

func _test_explicit_recheck() -> void:
	var fixture := _new_fixture("recheck")
	fixture.runner.choose("s_intro_c1")
	fixture.dice.force_next_roll(100)
	fixture.runner.choose("action_s_entrance_k1")
	_expect("s_entrance_c3" in _available_ids(fixture.runner), "failed entrance check exposes authored recheck")
	fixture.dice.force_next_roll(1)
	var retry_result: Dictionary = fixture.runner.choose("s_entrance_c3")
	_expect(not retry_result.has("error"), "authored recheck can roll")
	_expect(bool(fixture.runner.session.flags.get("f_clue_absence", false)), "recheck can acquire clue")
	_expect("s_entrance_c3" not in _available_ids(fixture.runner), "successful recheck is hidden")

func _test_selected_skill_and_growth() -> void:
	var fixture := _new_fixture("selected_skill")
	_play_route(fixture.runner, fixture.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c1", 0]
	])
	var check := _find_by_id(fixture.runner.scenario.get("checks", []), "check_id", "s_neighbor_k1")
	var selected_skill := str(check.get("target_skill", [])[1])
	fixture.dice.force_next_roll(1)
	var result: Dictionary = fixture.runner.choose("action_s_neighbor_k1_o2")
	_expect_equal(str(result.get("roll", {}).get("skill", "")), selected_skill, "selected OR skill is actually rolled")
	_expect(selected_skill in fixture.runner.session.get("growth_marks", []), "actual rolled skill is marked for growth")
	_expect_equal(fixture.runner.session.get("growth_marks", []).count(selected_skill), 1, "growth mark is deduplicated")

	var stat_fixture := _new_fixture("stat_growth")
	_play_route(stat_fixture.runner, stat_fixture.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 10],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["s_room_living_c3", 1],
		["s_climax_c5", 0]
	])
	var marks_before_stat: Array = stat_fixture.runner.session.get(
		"growth_marks", []
	).duplicate()
	_play_route(stat_fixture.runner, stat_fixture.dice, [
		["action_s_sync_check_k1_o2", 1]
	])
	_expect_equal(
		stat_fixture.runner.session.get("growth_marks", []),
		marks_before_stat,
		"derived-stat roll is not a skill growth target"
	)

func _test_low_skill_route() -> void:
	var fixture := _new_fixture("low_skill")
	_play_route(fixture.runner, fixture.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k2", 100],
		["action_s_manager_k3", 100],
		["action_s_manager_k1_o1", 10],
		["s_manager_c2", 1],
		["action_s_hallway_3f_k1", 100],
		["action_s_hallway_3f_k2", 100],
		["s_hallway_3f_c2", 1],
		["action_s_room_living_k3", 0],
		["s_room_living_c3", 1],
		["s_climax_c3", 0]
	])
	_expect_equal(str(fixture.runner.session.get("ending_id", "")), "e_survive", "multiple failures do not block survival")
	_expect_equal(str(fixture.runner.session.get("session_state", "")), "COMPLETED", "low-skill route completes")

func _test_growth_routes() -> void:
	var fumble := _new_fixture("fumble_growth")
	var library_check := _find_by_id(
		fumble.runner.scenario.get("checks", []),
		"check_id",
		"s_manager_k2"
	)
	var library_skill := str(library_check.get("target_skill", [])[0])
	_play_route(fumble.runner, fumble.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k2", 100],
		["action_s_manager_k1_o1", 10],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["s_room_living_c3", 1],
		["s_climax_c4", 0]
	])
	_expect(library_skill in fumble.runner.session.get("growth_marks", []), "fumble marks SCN skill")
	_expect_equal(fumble.runner.growth_results.size(), 1, "surviving fumble route applies one growth")
	var fumble_growth: Dictionary = fumble.runner.growth_results[0]
	_expect_equal(str(fumble_growth.get("skill", "")), library_skill, "fumbled skill grows")
	_expect(int(fumble_growth.get("amount", 0)) in range(1, 11), "fumble growth is 1D10")

	var critical := _new_fixture("critical_growth")
	var living_check := _find_by_id(
		critical.runner.scenario.get("checks", []),
		"check_id",
		"s_room_living_k1"
	)
	var spot_skill := str(living_check.get("target_skill", [])[0])
	_play_route(critical.runner, critical.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["action_s_room_living_k1", 1],
		["s_room_living_c2", 0],
		["action_s_hallway_3f_k2", 100],
		["s_hallway_3f_c2", 0],
		["s_room_living_c3", 1],
		["s_climax_c4", 0]
	])
	_expect_equal(critical.runner.session.get("growth_marks", []).count(spot_skill), 1, "repeated 1/100 marks same skill once")
	var spot_growth_count := 0
	for growth_value in critical.runner.growth_results:
		if str(growth_value.get("skill", "")) == spot_skill:
			spot_growth_count += 1
	_expect_equal(spot_growth_count, 1, "duplicate critical/fumble receives one growth roll")

func _test_finalized_mechanics() -> void:
	var scenario := _load_scenario()
	var expected_san := {
		"s_hallway_3f_san": [0, 1],
		"s_room_living_san": [1, "1D3"],
		"s_climax_san": [1, "1D4"],
		"s_sync_check_san": ["1D3", "1D6"]
	}
	for check_id in expected_san:
		var check := _find_by_id(scenario.checks, "check_id", check_id)
		_expect(not check.is_empty(), "final SAN check exists: %s" % check_id)
		_expect_equal(check.get("success_loss"), expected_san[check_id][0], "SAN success loss: %s" % check_id)
		_expect_equal(check.get("failure_loss"), expected_san[check_id][1], "SAN failure loss: %s" % check_id)
		_expect(not bool(check.get("growth_eligible", true)), "SAN never grows: %s" % check_id)

	var injury := _new_fixture("injury", ["item_bandage"])
	_play_route(injury.runner, injury.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["s_room_living_c1", 0]
	])
	var hp_before := int(injury.runner.investigator.current_hp)
	_expect("action_s_room_kitchen_k2" in _available_ids(injury.runner), "dark kitchen hazard is available without flashlight")
	var hazard_result: Dictionary = injury.runner.choose("action_s_room_kitchen_k2")
	_expect(not hazard_result.has("error"), "kitchen hazard resolves")
	_expect_equal(int(injury.runner.investigator.current_hp), hp_before - 1, "kitchen damage is fixed HP-1")
	_expect("wound_minor" in injury.runner.session.temporary_statuses, "kitchen adds wound_minor")
	injury.dice.force_next_roll(1)
	var aid_result: Dictionary = injury.runner.choose("action_s_room_kitchen_k3")
	_expect(not aid_result.has("error"), "first aid resolves")
	_expect_equal(int(injury.runner.investigator.current_hp), hp_before, "first aid restores HP+1")
	_expect("wound_minor" not in injury.runner.session.temporary_statuses, "first aid clears wound_minor")
	_expect("item_bandage" not in injury.runner.session.temporary_items, "first aid consumes bandage")

	var manager_key := _new_fixture("manager_key")
	_play_route(manager_key.runner, manager_key.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o2", 1]
	])
	_expect(bool(manager_key.runner.session.flags.get("f_has_key", false)), "fasttalk route grants key flag")
	_expect("item_key" in manager_key.runner.session.temporary_items, "fasttalk route grants key item")
	_expect_equal(str(manager_key.runner.last_roll.skill), "言いくるめ", "selected key skill is rolled")

	var lockpick := _new_fixture("lockpick")
	_play_route(lockpick.runner, lockpick.dice, [
		["s_intro_c1", 0],
		["s_entrance_c2", 1],
		["action_s_hallway_3f_k3", 1]
	])
	_expect(bool(lockpick.runner.session.flags.get("f_lock_picked", false)), "locksmith grants alternate entry")
	_expect(lockpick.runner.choose("s_hallway_3f_c2").get("error", "").is_empty(), "locksmith route enters room")

	var neighbor := _new_fixture("neighbor_entry")
	_play_route(neighbor.runner, neighbor.dice, [
		["s_intro_c1", 0],
		["s_entrance_c2", 1],
		["s_hallway_3f_c1", 0],
		["action_s_neighbor_k1_o1", 1],
		["s_neighbor_c1", 0]
	])
	_expect(bool(neighbor.runner.session.flags.get("f_neighbor_help", false)), "neighbor grants alternate entry")
	_expect(neighbor.runner.choose("s_hallway_3f_c2").get("error", "").is_empty(), "neighbor route enters room")

	var phone := _new_fixture("phone_return")
	_play_route(phone.runner, phone.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["action_s_room_living_k1", 1],
		["s_room_living_c2", 0],
		["s_hallway_3f_c1", 0],
		["s_neighbor_c2", 0]
	])
	_expect("item_phone_number" in phone.runner.session.temporary_items, "notebook automatically grants phone number")
	_expect_equal(str(phone.runner.session.current_scene_id), "s_phone_sister", "phone scene entered")
	var return_result: Dictionary = phone.runner.choose("s_phone_sister_c1")
	_expect(not return_result.has("error"), "return_to_previous_scene resolves")
	_expect_equal(str(phone.runner.session.current_scene_id), "s_neighbor", "phone returns to exact previous scene")

	var linger := _new_fixture("linger_effect")
	var san_before := int(linger.runner.investigator.current_san)
	_play_route(linger.runner, linger.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["s_room_living_c3", 1],
		["s_climax_c5", 0],
		["action_s_sync_check_k1_o1", 1]
	])
	_expect("echo_of_empty_room" in linger.runner.investigator.conditions, "e_linger grants persistent echo status")
	_expect(
		linger.runner.investigator.condition_metadata.has("echo_of_empty_room"),
		"persistent echo metadata is saved with investigator"
	)
	_expect(int(linger.runner.investigator.current_san) <= san_before - 3, "scene SAN and e_linger SAN are applied")
	_expect(int(linger.runner.investigator.current_san) >= san_before - 8, "e_linger SAN remains in defined bounds")
	InvestigatorService.mark_lost(linger.runner.investigator)
	_expect(
		"echo_of_empty_room" not in linger.runner.investigator.conditions,
		"echo status is removed if investigator is later lost"
	)

	var vanish := _new_fixture("vanish_san")
	_play_route(vanish.runner, vanish.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1],
		["s_hallway_3f_c2", 1],
		["s_room_living_c3", 1],
		["s_climax_c5", 0],
		["action_s_sync_check_k1_o1", 100],
		["s_sync_check_c2", 0]
	])
	var sync_san_count := 0
	var san_history_complete := true
	for roll_value in vanish.runner.session.roll_history:
		if str(roll_value.get("check_id", "")) == "s_sync_check_san":
			sync_san_count += 1
		if (
			str(roll_value.get("check_type", "")) == "san"
			and not roll_value.has("resource_loss")
		):
			san_history_complete = false
	_expect_equal(sync_san_count, 1, "pre-choice sync SAN runs exactly once")
	_expect(san_history_complete, "SAN roll history preserves resource loss")
	_expect("@SAN" not in vanish.runner.session.growth_marks, "SAN is never a growth target")

func _test_save_migration() -> void:
	var latest := _load_scenario()
	var legacy := latest.duplicate(true)
	legacy.scenario_version = "v0.1"
	legacy.source_schema_version = "0.1-draft"
	legacy.erase("statuses")
	var legacy_phone := _find_by_id(legacy.scenes, "scene_id", "s_phone_sister")
	var legacy_return := _find_by_id(legacy_phone.choices, "choice_id", "s_phone_sister_c1")
	legacy_return.return_to_previous_scene = false
	legacy_return.result_branches = {
		"default": {"effects": [], "next_scene_id": "prev"}
	}
	var legacy_check := _find_by_id(legacy.checks, "check_id", "s_entrance_k1")
	legacy_check.target_skill = "目星"

	var session := ModelFactory.new_scenario_session(legacy, "legacy_investigator")
	session.current_scene_id = "s_hallway_3f"
	session.flags["_visited_s_intro"] = true
	session.flags["f_clue_absence"] = true
	session.roll_history.append({
		"roll_id": "legacy_roll_1",
		"check_id": "s_entrance_k1",
		"skill": "目星",
		"rank": "success"
	})
	session.pending_rolls.append({
		"roll_id": "legacy_roll_1",
		"check_id": "s_entrance_k1",
		"skill": "目星",
		"rank": "success",
		"resource_loss": 1
	})
	session.choice_history.append({"choice_id": "s_intro_c1"})
	var old_roll_count: int = session.roll_history.size()
	var old_choice_count: int = session.choice_history.size()
	_expect(ScenarioMigration.migrate_session(session, latest), "legacy session migration is applied")
	_expect_equal(str(session.scenario_version), "v0.2", "scenario snapshot migrates to v0.2")
	_expect_equal(str(session.current_scene_id), "s_hallway_3f", "migration preserves current scene")
	_expect(bool(session.flags.get("_visited_s_intro", false)), "migration preserves visited flags")
	_expect(bool(session.flags.get("f_clue_absence", false)), "migration preserves resolved results")
	_expect_equal(session.roll_history.size(), old_roll_count, "migration does not rerun checks")
	_expect_equal(
		int(session.roll_history[0].get("resource_loss", 0)),
		1,
		"pending roll details are restored into roll history"
	)
	var has_roll_event := false
	for event_value in session.event_log:
		if event_value is Dictionary and str(event_value.get("type", "")) == "roll":
			has_roll_event = true
			break
	_expect(
		has_roll_event,
		"legacy roll history receives displayable roll events"
	)
	_expect_equal(session.choice_history.size(), old_choice_count, "migration does not rerun choices")
	_expect(bool(session.flags.get("_check_completed_s_entrance_k1", false)), "roll history becomes completed-check marker")
	_expect_equal(session.migration_log.size(), 1, "migration is auditable")
	_expect(not bool(session.migration_log[0].reran_resolved_results), "migration records no result replay")
	var migrated_phone := _find_by_id(session.scenario_snapshot.scenes, "scene_id", "s_phone_sister")
	var migrated_return := _find_by_id(migrated_phone.choices, "choice_id", "s_phone_sister_c1")
	_expect(bool(migrated_return.return_to_previous_scene), "prev migrates to explicit return field")
	var migrated_linger := _find_by_id(session.scenario_snapshot.endings, "ending_id", "e_linger")
	_expect_equal(migrated_linger.on_reach_effects.size(), 2, "e_linger finalized effects are added")
	var migrated_hallway := _find_by_id(session.scenario_snapshot.scenes, "scene_id", "s_hallway_3f")
	var migrated_entry := _find_by_id(migrated_hallway.choices, "choice_id", "s_hallway_3f_c2")
	_expect_equal(migrated_entry.enabled_conditions[0].conditions.size(), 3, "three explicit room-entry routes migrate")

	var structure_only := {"schema_version": "1", "checks": [{"id": "s_test_k1", "target_skill": "目星"}], "scenes": [{
		"scene_id": "s_test",
		"choices": [{"choice_id": "s_test_c1", "result_branches": {
			"default": {"effects": [], "next_scene_id": "prev"}
		}}]
	}]}
	var structure_session := {
		"session_state": "ACTIVE",
		"scenario_id": "TEST",
		"scenario_snapshot": structure_only,
		"flags": {},
		"roll_history": []
	}
	_expect(ScenarioMigration.migrate_session(structure_session), "legacy structural migration runs")
	_expect_equal(str(structure_only.schema_version), "1.0", "legacy schema number normalizes")
	_expect(structure_only.checks[0].target_skill is Array, "legacy check target normalizes to array")
	_expect(bool(structure_only.scenes[0].choices[0].return_to_previous_scene), "legacy prev branch normalizes")
	_expect(not structure_only.scenes[0].choices[0].result_branches.default.has("next_scene_id"), "legacy prev token is removed")

func _test_voluntary_exit_contract() -> void:
	var scenario := _load_scenario().duplicate(true)
	var intro := _find_by_id(scenario.scenes, "scene_id", "s_intro")
	intro.allow_voluntary_exit = true
	intro.exit_ending_id = "e_flee"
	intro.voluntary_exit_label = "調査をやめて帰る"
	var fixture := _new_fixture_from_scenario(scenario, "voluntary_exit")
	_expect("s_intro_exit" in _available_ids(fixture.runner), "allow_voluntary_exit exposes exit action")
	var result: Dictionary = fixture.runner.choose("s_intro_exit")
	_expect(not result.has("error"), "voluntary exit action resolves")
	_expect_equal(str(fixture.runner.session.ending_id), "e_flee", "voluntary exit reaches declared ending")
	_expect_equal(str(fixture.runner.session.session_state), "COMPLETED", "voluntary exit completes session")

	var invalid := scenario.duplicate(true)
	_find_by_id(invalid.scenes, "scene_id", "s_intro").exit_ending_id = "e_missing"
	_expect(
		_contains_fragment(ScenarioValidator.new().validate(invalid), "e_missing"),
		"validator rejects missing voluntary-exit ending"
	)

func _test_interruption_reload() -> void:
	var fixture := _new_fixture("interruption")
	_play_route(fixture.runner, fixture.dice, [
		["s_intro_c2", 0],
		["action_s_manager_k1_o1", 1],
		["s_manager_c2", 1]
	])
	var event_count: int = fixture.runner.session.get("event_log", []).size()
	var revision: int = int(fixture.runner.session.get("revision", 0))
	var save_path := "user://tests/scn001_interruption.json"
	_cleanup_save_files(save_path)
	var save := SaveService.new(save_path)
	_expect(save.save_all(fixture.runner.account, fixture.runner.investigator, fixture.runner.session), "interrupted session saves")
	var loaded := save.load_all()
	var resumed := ScenarioRunner.new(
		loaded.scenario_session.scenario_snapshot,
		loaded.player_account,
		loaded.investigator,
		loaded.scenario_session,
		DiceService.new(9001)
	)
	_expect_equal(str(resumed.session.get("current_scene_id", "")), "s_hallway_3f", "position reloads")
	_expect_equal(resumed.session.get("event_log", []).size(), event_count, "reload does not duplicate log")
	_expect_equal(int(resumed.session.get("revision", 0)), revision, "revision reloads")
	_expect_equal(str(resumed.session.get("scenario_version", "")), "v0.2", "in-progress version remains frozen")
	resumed.dice.force_next_roll(1)
	var result: Dictionary = resumed.choose("s_hallway_3f_c2")
	_expect(not result.has("error"), "reloaded session continues")
	_expect_equal(str(resumed.session.get("current_scene_id", "")), "s_room_living", "reloaded route advances")
	_expect(save.save_all(resumed.account, resumed.investigator, resumed.session), "second scene interruption saves")
	var second_loaded := save.load_all()
	_expect_equal(
		str(second_loaded.scenario_session.get("current_scene_id", "")),
		"s_room_living",
		"second scene position reloads"
	)
	_cleanup_save_files(save_path)

func _new_fixture(label: String, starting_items: Variant = null) -> Dictionary:
	var scenario := _load_scenario()
	return _new_fixture_from_scenario(scenario, label, starting_items)

func _new_fixture_from_scenario(
		scenario: Dictionary,
		label: String,
		starting_items: Variant = null
	) -> Dictionary:
	var dice := DiceService.new(4242)
	var account := ModelFactory.new_player_account("SCN_001 tests")
	var service := InvestigatorService.new(dice)
	var investigator := service.create_investigator(
		label,
		30,
		"investigator",
		_standard_attributes()
	)
	var session := ModelFactory.new_scenario_session(scenario, investigator.get("investigator_id", ""))
	var runner := ScenarioRunner.new(scenario, account, investigator, session, dice)
	runner.start(starting_items)
	return {"runner": runner, "dice": dice}

func _play_route(runner: ScenarioRunner, dice: DiceService, route: Array) -> void:
	for step_value in route:
		var step: Array = step_value
		if int(step[1]) > 0:
			dice.force_next_roll(int(step[1]))
		var result: Dictionary = runner.choose(str(step[0]))
		_expect(not result.has("error"), "route step succeeds: %s" % step[0])

func _available_ids(runner: ScenarioRunner) -> Array[String]:
	var result: Array[String] = []
	for choice_value in runner.available_choices():
		result.append(str(choice_value.get("choice_id", "")))
	return result

func _load_scenario() -> Dictionary:
	var file := FileAccess.open("res://data/scenarios/SCN_001.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func _standard_attributes() -> Dictionary:
	return {
		"STR": 10, "CON": 10, "POW": 10, "DEX": 10,
		"APP": 10, "SIZ": 10, "INT": 10, "EDU": 10
	}

func _find_by_id(values: Array, key: String, identifier: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key, "")) == identifier:
			return value
	return {}

func _contains_fragment(values: Array[String], fragment: String) -> bool:
	for value in values:
		if fragment in value:
			return true
	return false

func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + suffix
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
