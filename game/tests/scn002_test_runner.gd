extends SceneTree

var assertions := 0
var failures := 0

func _initialize() -> void:
	print("SCN_002 integration tests")
	_test_contract()
	_test_source_mapping()
	_test_all_endings()
	_test_required_clues_and_failures()
	_test_roll_and_growth_contract()
	_test_nox_affinity()
	_test_resources_and_revisit_san()
	_test_voluntary_exit()
	_test_interruption_reload()
	print("%d assertions, %d failures" % [assertions, failures])
	quit(1 if failures > 0 else 0)

func _test_contract() -> void:
	var scenario := _load_scenario()
	_expect(not scenario.is_empty(), "SCN_002 loads")
	_expect_equal(str(scenario.get("scenario_id", "")), "SCN_002", "scenario ID")
	_expect_equal(str(scenario.get("schema_version", "")), "1.0", "schema version")
	_expect_equal(str(scenario.get("scenario_version", "")), "v1.0", "scenario version")
	_expect(not bool(scenario.get("development_only", true)), "formal scenario")
	_expect_equal(scenario.get("scenes", []).size(), 13, "13 scenes")
	_expect_equal(_choice_count(scenario), 49, "49 authored choices")
	_expect_equal(scenario.get("checks", []).size(), 21, "21 checks")
	_expect_equal(scenario.get("locations", []).size(), 9, "9 locations")
	_expect_equal(scenario.get("npcs", []).size(), 4, "4 NPCs")
	_expect_equal(scenario.get("clues", []).size(), 5, "5 clues")
	_expect_equal(scenario.get("endings", []).size(), 7, "7 endings")
	_expect_equal(scenario.get("statuses", []).size(), 2, "2 statuses")
	_expect(ScenarioValidator.new().validate(scenario).is_empty(), "runtime validation")
	_expect(not scenario.has("open_questions"), "no open questions")
	var types := {"skill": 0, "skill_any": 0, "skill_or_characteristic": 0, "san": 0, "characteristic": 0}
	for check_value in scenario.checks:
		types[str(check_value.type)] = int(types.get(str(check_value.type), 0)) + 1
	_expect_equal(types.san, 4, "4 SAN checks")
	_expect_equal(types.characteristic, 3, "3 derived checks")
	_expect_equal(types.skill + types.skill_any + types.skill_or_characteristic, 14, "14 skill-capable checks")
	for check_value in scenario.checks:
		if str(check_value.type) in ["san", "characteristic"]:
			_expect(not bool(check_value.growth_eligible), "non-skill growth disabled: %s" % check_value.check_id)
		for rank in ["critical", "special", "success", "failure", "fumble"]:
			_expect(check_value.result_branches.has(rank), "five-rank branch: %s/%s" % [check_value.check_id, rank])
	var repository := ScenarioRepository.new()
	repository.load_all()
	_expect(repository.errors.is_empty(), "repository loads without error")
	var formal_ids: Array[String] = []
	for value in repository.list_all(false):
		formal_ids.append(str(value.scenario_id))
	_expect("SCN_001" in formal_ids, "SCN_001 remains listed")
	_expect("SCN_002" in formal_ids, "SCN_002 is listed")
	_expect("DEV_TEST_001" not in formal_ids, "development scenario remains separated")

func _test_source_mapping() -> void:
	var imported := _load_scenario()
	var source_path := ProjectSettings.globalize_path(
		"res://../シナリオ/03_完成/SCN_002_蒐集家の家/scenario.json"
	)
	var markdown_path := ProjectSettings.globalize_path(
		"res://../シナリオ/03_完成/SCN_002_蒐集家の家/scenes.md"
	)
	var source := _load_json_absolute(source_path)
	var markdown := _read_absolute(markdown_path)
	_expect(not source.is_empty(), "formal source JSON is readable")
	_expect(not markdown.is_empty(), "formal scenes Markdown is readable")
	_expect_equal(source.scenes.size(), imported.scenes.size(), "source scene count")
	_expect_equal(_choice_count(source), _choice_count(imported), "source choice count")
	_expect_equal(source.checks.size(), imported.checks.size(), "source check count")
	_expect_equal(source.endings.size(), imported.endings.size(), "source ending count")
	for source_scene in source.scenes:
		var imported_scene := _find_by_id(imported.scenes, "scene_id", str(source_scene.scene_id))
		_expect_equal(str(imported_scene.body), str(source_scene.body), "scene body mapping: %s" % source_scene.scene_id)
		_expect(str(source_scene.body) in markdown, "scene body exists in Markdown: %s" % source_scene.scene_id)
		for source_choice in source_scene.choices:
			var imported_choice := _find_by_id(imported_scene.choices, "choice_id", str(source_choice.choice_id))
			_expect_equal(str(imported_choice.label), str(source_choice.label), "choice mapping: %s" % source_choice.choice_id)
			_expect(str(source_choice.choice_id) in markdown, "choice ID in Markdown: %s" % source_choice.choice_id)
	for check_value in source.checks:
		_expect(str(check_value.check_id) in markdown, "check ID in Markdown: %s" % check_value.check_id)
	var endings_markdown := _read_absolute(ProjectSettings.globalize_path(
		"res://../シナリオ/03_完成/SCN_002_蒐集家の家/endings.md"
	))
	for ending_value in source.endings:
		_expect(str(ending_value.ending_id) in endings_markdown, "ending ID in Markdown: %s" % ending_value.ending_id)

func _test_all_endings() -> void:
	var routes := {
		"e_escape": [["s_intro_c1", 0], ["s_foyer_c5", 0]],
		"e_rescue": [["s_intro_c1", 0], ["s_foyer_c4", 0], ["action_s_guestroom_k1", 1], ["s_guestroom_c1", 0]],
		"e_profit": [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["s_index_room_c1", 0], ["s_resolution_c3", 0]],
		"e_curator": [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["action_s_index_room_k1", 1], ["s_index_room_c1", 0], ["s_resolution_c4", 0]],
		"e_release": [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["action_s_index_room_k2", 1], ["s_index_room_c1", 0], ["s_resolution_c1", 0]],
		"e_seal": [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["action_s_index_room_k2", 1], ["s_index_room_c1", 0], ["s_resolution_c2", 0]],
		"e_cataloged": [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["s_index_room_c1", 0], ["s_resolution_c5", 0], ["s_lost_warning_c2", 0], ["s_lost_confirm_c2", 0]]
	}
	for ending_id in routes:
		var fixture := _new_fixture("ending_%s" % ending_id)
		_play_route(fixture.runner, fixture.dice, routes[ending_id])
		_expect_equal(str(fixture.runner.session.ending_id), ending_id, "route reaches %s" % ending_id)
		_expect_equal(str(fixture.runner.session.session_state), "LOST" if ending_id == "e_cataloged" else "COMPLETED", "state for %s" % ending_id)
		_expect("SCN_002" in fixture.runner.investigator.attempted_scenarios, "attempt recorded: %s" % ending_id)
		_expect("SCN_002" in fixture.runner.account.completed_scenarios, "account completion: %s" % ending_id)
		_expect(ending_id in fixture.runner.account.discovered_endings, "ending discovery: %s" % ending_id)
		_expect(not InvestigatorService.can_attempt(fixture.runner.investigator, "SCN_002"), "retry blocked: %s" % ending_id)
		if ending_id == "e_cataloged":
			_expect_equal(str(fixture.runner.investigator.status), "LOST", "cataloged loses investigator")
			_expect_equal(fixture.runner.account.historical_investigators.size(), 1, "lost history recorded")
		else:
			_expect_equal(str(fixture.runner.investigator.status), "ACTIVE", "survivor active")
		if ending_id == "e_curator":
			_expect("keeper_of_blank_index" in fixture.runner.investigator.conditions, "curator status persists")
			_expect(fixture.runner.investigator.condition_metadata.has("keeper_of_blank_index"), "curator metadata persists")

func _test_required_clues_and_failures() -> void:
	var scenario := _load_scenario()
	var expected := [3, 3, 4, 5, 2]
	for index in scenario.clues.size():
		_expect(bool(scenario.clues[index].required), "clue is required")
		_expect_equal(scenario.clues[index].paths.size(), expected[index], "clue path count")
	var fixture := _new_fixture("low_skill")
	_play_route(fixture.runner, fixture.dice, [
		["s_intro_c1", 0],
		["action_s_foyer_k1", 100],
		["s_foyer_c1", 100],
		["action_s_gallery_k1", 100],
		["action_s_gallery_k2", 99],
		["s_gallery_c3", 0],
		["s_foyer_c2", 0],
		["action_s_study_k1", 99],
		["action_s_study_k2", 100],
		["s_study_c1", 0],
		["action_s_west_archive_k1", 100],
		["action_s_west_archive_k2", 99],
		["s_west_archive_c1", 100],
		["action_s_impossible_corridor_k1", 100],
		["action_s_impossible_corridor_k2", 99],
		["s_impossible_corridor_c1", 0],
		["action_s_index_room_k1", 100],
		["action_s_index_room_k2", 99],
		["s_index_room_c1", 0],
		["s_resolution_c2", 0]
	])
	_expect_equal(str(fixture.runner.session.ending_id), "e_seal", "multiple failures reach partial solution")
	_expect_equal(fixture.runner.session.clues.size(), 5, "multiple failures retain all clues")
	_expect(int(fixture.runner.session.elapsed_time) >= 90, "failures advance time")
	_expect(int(fixture.runner.investigator.current_hp) < int(fixture.runner.investigator.derived_stats.max_hp), "failure can cost HP")
	_expect_equal(str(fixture.runner.session.session_state), "COMPLETED", "low-skill route completes")

func _test_roll_and_growth_contract() -> void:
	var scenario := _load_scenario()
	var ranks := [[1, DiceService.CRITICAL], [5, DiceService.SPECIAL], [20, DiceService.SUCCESS], [90, DiceService.FAILURE], [100, DiceService.FUMBLE]]
	for pair in ranks:
		var fixture := _new_fixture("rank_%s" % pair[1])
		_play_route(fixture.runner, fixture.dice, [["s_intro_c1", 0]])
		fixture.dice.force_next_roll(int(pair[0]))
		var result: Dictionary = fixture.runner.choose("action_s_foyer_k1")
		_expect_equal(str(result.roll.rank), str(pair[1]), "fixed D100 rank %s" % pair[1])
	var growth := _new_fixture("growth")
	_play_route(growth.runner, growth.dice, [
		["s_intro_c1", 0],
		["action_s_foyer_k1", 1],
		["s_foyer_c1", 1],
		["action_s_gallery_k1", 100]
	])
	_expect_equal(growth.runner.session.growth_marks.count("目星"), 1, "same skill growth deduplicated")
	_expect("心理学" not in growth.runner.session.growth_marks, "unselected skill does not grow")
	_expect("@SAN" not in growth.runner.session.growth_marks, "SAN never grows")
	var alternate := _new_fixture("alternate_skill")
	alternate.runner.choose("s_intro_c1")
	alternate.dice.force_next_roll(1)
	var alternate_result: Dictionary = alternate.runner.choose(
		"action_s_foyer_k1",
		"鍵開け"
	)
	_expect_equal(str(alternate_result.roll.skill), "鍵開け", "alternate skill_any option is selectable")
	_expect("鍵開け" in alternate.runner.session.growth_marks, "selected alternate skill grows")
	_expect("目星" not in alternate.runner.session.growth_marks, "unselected primary skill does not grow")
	var invalid_result: Dictionary = alternate.runner.choose(
		"action_s_foyer_k1",
		"神話技能"
	)
	_expect(invalid_result.has("error"), "invalid skill_any option is rejected")
	var characteristic := _new_fixture("characteristic")
	_play_route(characteristic.runner, characteristic.dice, [["s_intro_c1", 0], ["action_s_foyer_k2", 1]])
	_expect(characteristic.runner.session.growth_marks.is_empty(), "IDEA does not grow")
	var derived := _new_fixture("derived")
	var chase_check := _find_by_id(scenario.checks, "check_id", "s_chase_k1")
	derived.dice.force_next_roll(1)
	derived.runner._perform_check(chase_check, "@POW*5")
	_expect(derived.runner.session.growth_marks.is_empty(), "POW times five does not grow")

func _test_nox_affinity() -> void:
	var restore := _new_fixture("nox_restore", 7)
	_play_route(restore.runner, restore.dice, [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c1", 0]])
	_expect_equal(int(restore.runner.account.nox_affinity), 8, "Mio restoration adds one cumulatively")
	_expect("s_gallery_c1" not in _available_ids(restore.runner), "Mio affinity choice is one-shot")
	var second: Dictionary = restore.runner.choose("s_gallery_c1")
	_expect(second.has("error"), "Mio affinity cannot reapply")
	_expect_equal(int(restore.runner.account.nox_affinity), 8, "blocked repeat does not add")
	_expect(_choice_event_has_reason(restore.runner.session.event_log, "s_gallery_c1"), "Mio reason remains in event log")
	var save_path := "user://tests/scn002_nox.json"
	_cleanup_save_files(save_path)
	var save := SaveService.new(save_path)
	_expect(save.save_all(restore.runner.account, restore.runner.investigator, restore.runner.session), "pre-ending affinity saves")
	var loaded := save.load_all()
	_expect_equal(int(loaded.player_account.nox_affinity), 8, "affinity persists before ending")
	var resumed := ScenarioRunner.new(loaded.scenario_session.scenario_snapshot, loaded.player_account, loaded.investigator, loaded.scenario_session, DiceService.new(91))
	_expect_equal(int(resumed.account.nox_affinity), 8, "resume does not re-add affinity")
	_cleanup_save_files(save_path)

	var rescue := _new_fixture("nox_rescue", 7)
	_play_route(rescue.runner, rescue.dice, [["s_intro_c1", 0], ["s_foyer_c4", 0], ["action_s_guestroom_k1", 1], ["s_guestroom_c1", 0]])
	_expect_equal(int(rescue.runner.account.nox_affinity), 8, "assistant rescue adds one")
	_expect(_choice_event_has_reason(rescue.runner.session.event_log, "s_guestroom_c1"), "rescue reason logged")

	var profit := _new_fixture("nox_profit", 7)
	_play_route(profit.runner, profit.dice, [["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["s_index_room_c1", 0], ["s_resolution_c3", 0]])
	_expect_equal(int(profit.runner.account.nox_affinity), 6, "profit subtracts one")
	_expect(_choice_event_has_reason(profit.runner.session.event_log, "s_resolution_c3"), "profit reason logged")

func _test_resources_and_revisit_san() -> void:
	var cautious := _new_fixture("san_cautious")
	var san_start := int(cautious.runner.investigator.current_san)
	var mp_start := int(cautious.runner.investigator.current_mp)
	_play_route(cautious.runner, cautious.dice, [
		["s_intro_c1", 0],
		["s_foyer_c1", 1],
		["s_gallery_c3", 0],
		["s_foyer_c3", 1],
		["s_dining_c1", 1]
	])
	var loss := san_start - int(cautious.runner.investigator.current_san)
	_expect(loss >= 1 and loss <= 4, "cautious SAN loss is about one to four")
	_expect_equal(int(cautious.runner.investigator.current_mp), mp_start, "MP unchanged")
	var gallery_count := _roll_count(cautious.runner.session.roll_history, "s_gallery_san")
	var san_before_revisit := int(cautious.runner.investigator.current_san)
	cautious.runner.choose("s_impossible_corridor_c2")
	cautious.runner.choose("s_foyer_c1")
	_expect_equal(_roll_count(cautious.runner.session.roll_history, "s_gallery_san"), gallery_count, "gallery SAN does not rerun")
	_expect_equal(int(cautious.runner.investigator.current_san), san_before_revisit, "revisit does not double SAN")

	var chase := _new_fixture("san_chase")
	var before := int(chase.runner.investigator.current_san)
	_play_route(chase.runner, chase.dice, [
		["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c2", 1],
		["s_impossible_corridor_c1", 0], ["s_index_room_c2", 100],
		["action_s_chase_k1", 99], ["s_chase_c1", 0]
	])
	var chase_loss := before - int(chase.runner.investigator.current_san)
	_expect(chase_loss >= 1 and chase_loss <= 5, "chase adds at most one D3 to route SAN")
	_expect_equal(int(chase.runner.investigator.current_mp), int(chase.runner.investigator.derived_stats.max_mp), "chase does not alter MP")

func _test_voluntary_exit() -> void:
	var fixture := _new_fixture("voluntary")
	fixture.runner.choose("s_intro_c1")
	_expect("s_foyer_exit" in _available_ids(fixture.runner), "foyer exposes shared exit")
	_expect("s_intro_exit" not in _available_ids(_new_fixture("intro_exit").runner), "intro has no shared exit")
	var result: Dictionary = fixture.runner.choose("s_foyer_exit")
	_expect(not result.has("error"), "shared exit resolves")
	_expect_equal(str(fixture.runner.session.ending_id), "e_escape", "shared exit reaches e_escape")
	_expect_equal(str(fixture.runner.session.session_state), "COMPLETED", "shared exit completes")
	_expect("SCN_002" in fixture.runner.investigator.attempted_scenarios, "exit records attempt")
	_expect(not InvestigatorService.can_attempt(fixture.runner.investigator, "SCN_002"), "exit blocks retry")

func _test_interruption_reload() -> void:
	var checkpoints := [
		[["s_intro_c1", 0]],
		[["s_intro_c1", 0], ["action_s_foyer_k1", 1]],
		[["s_intro_c1", 0], ["s_foyer_c1", 1], ["s_gallery_c1", 0], ["s_gallery_c2", 1], ["s_impossible_corridor_c1", 0], ["action_s_index_room_k1", 1]]
	]
	for index in checkpoints.size():
		var fixture := _new_fixture("resume_%d" % index, 3)
		_play_route(fixture.runner, fixture.dice, checkpoints[index])
		var save_path := "user://tests/scn002_resume_%d.json" % index
		_cleanup_save_files(save_path)
		var save := SaveService.new(save_path)
		_expect(save.save_all(fixture.runner.account, fixture.runner.investigator, fixture.runner.session), "checkpoint saves %d" % index)
		var before := _snapshot(fixture.runner)
		var loaded := save.load_all()
		var resumed := ScenarioRunner.new(loaded.scenario_session.scenario_snapshot, loaded.player_account, loaded.investigator, loaded.scenario_session, DiceService.new(700 + index))
		var after := _snapshot(resumed)
		var persisted_before: Dictionary = JSON.parse_string(JSON.stringify(before))
		_expect_equal(after, persisted_before, "checkpoint reload is exact %d" % index)
		_expect_equal(_roll_count(resumed.session.roll_history, "s_gallery_san"), _roll_count(fixture.runner.session.roll_history, "s_gallery_san"), "SAN roll count preserved %d" % index)
		_expect_equal(int(resumed.account.nox_affinity), int(fixture.runner.account.nox_affinity), "Nox preserved %d" % index)
		_cleanup_save_files(save_path)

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
	var dice := DiceService.new(4242)
	var account := ModelFactory.new_player_account("SCN_002 tests")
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

func _choice_event_has_reason(events: Array, choice_id: String) -> bool:
	for value in events:
		if value is Dictionary and str(value.get("type", "")) == "choice" and str(value.get("choice_id", "")) == choice_id:
			return str(value.get("result_text", "")).begins_with("理由:")
	return false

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
	return _load_json_absolute(ProjectSettings.globalize_path("res://data/scenarios/SCN_002.json"))

func _load_json_absolute(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed if parsed is Dictionary else {}

func _read_absolute(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return "" if file == null else file.get_as_text()

func _attributes() -> Dictionary:
	return {"STR": 10, "CON": 10, "POW": 10, "DEX": 10, "APP": 10, "SIZ": 10, "INT": 10, "EDU": 10}

func _find_by_id(values: Array, key: String, identifier: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key, "")) == identifier:
			return value
	return {}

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
