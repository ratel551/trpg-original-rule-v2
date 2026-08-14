extends SceneTree

var _assertions := 0
var _failures: Array[String] = []
var _catalog := SkillCatalog.new()
var _service := InvestigatorCreationService.new(_catalog)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("Investigator creation and formal skill tests")
	_test_data_integrity()
	_test_catalog_and_points()
	_test_allocations()
	_test_occupation_selection()
	_test_roll_boundaries()
	_test_skill_any_san_and_derived()
	_test_growth_metadata()
	_test_save_draft_and_migration()
	_test_final_structure_and_mythos()
	_test_app_state_finalization()
	await _test_creation_screen()
	print("%d assertions, %d failures" % [_assertions, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(1 if not _failures.is_empty() else 0)

func _expect(condition: bool, message: String) -> void:
	_assertions += 1
	if not condition:
		_failures.append(message)

func _equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s | expected=%s actual=%s" % [
		message, expected, actual
	])

func _test_data_integrity() -> void:
	var skill_ids: Array[String] = []
	var display_names: Array[String] = []
	var category_ids: Array[String] = []
	for category in _catalog.categories:
		category_ids.append(str(category.get("category_id", "")))
	for skill in _catalog.skills:
		var skill_id := str(skill.get("skill_id", ""))
		var display_name := str(skill.get("display_name", ""))
		_expect(not skill_id.is_empty(), "skill id required")
		_expect(skill_id not in skill_ids, "skill id unique: %s" % skill_id)
		_expect(not display_name.is_empty(), "skill display name required: %s" % skill_id)
		_expect(display_name not in display_names, "skill display name unique: %s" % display_name)
		_expect(str(skill.get("category", "")) in category_ids, "skill category valid: %s" % skill_id)
		_expect(int(skill.get("creation_cap", -1)) >= 0, "skill creation cap valid: %s" % skill_id)
		_expect(int(skill.get("absolute_cap", -1)) >= int(skill.get("creation_cap", 0)), "absolute cap valid: %s" % skill_id)
		skill_ids.append(skill_id)
		display_names.append(display_name)
	var occupation_ids: Array[String] = []
	for occupation in _service.occupations:
		var occupation_id := str(occupation.get("occupation_id", ""))
		_expect(not occupation_id.is_empty(), "occupation id required")
		_expect(occupation_id not in occupation_ids, "occupation id unique: %s" % occupation_id)
		_expect(not str(occupation.get("display_name", "")).is_empty(), "occupation name required: %s" % occupation_id)
		var references_valid := true
		for skill_id_value in occupation.get("occupation_skill_ids", []):
			references_valid = references_valid and str(skill_id_value) in skill_ids
		for group_value in occupation.get("selectable_skill_groups", []):
			var group: Dictionary = group_value
			references_valid = (
				references_valid
				and int(group.get("count", 0)) <= group.get("skill_ids", []).size()
			)
			for skill_id_value in group.get("skill_ids", []):
				references_valid = references_valid and str(skill_id_value) in skill_ids
		for skill_id_value in occupation.get("recommended_skills", []):
			references_valid = references_valid and str(skill_id_value) in skill_ids
		_expect(references_valid, "occupation skill references valid: %s" % occupation_id)
		occupation_ids.append(occupation_id)

func _test_catalog_and_points() -> void:
	_equal(_catalog.skills.size(), 33, "skill catalog count")
	_equal(_service.occupations.size(), 11, "occupation catalog count")
	_equal(InvestigatorCreationService.occupation_point_total({"EDU": 10}), 200, "EDU10")
	_equal(InvestigatorCreationService.occupation_point_total({"EDU": 15}), 300, "EDU15")
	_equal(InvestigatorCreationService.occupation_point_total({"EDU": 21}), 420, "EDU21 safe")
	_equal(InvestigatorCreationService.occupation_point_total({"EDU": -5}), 0, "negative EDU safe")
	_equal(InvestigatorCreationService.interest_point_total({"INT": 10}), 100, "INT10")
	_equal(InvestigatorCreationService.interest_point_total({"INT": 16}), 160, "INT16")
	_equal(_catalog.base_value_by_id("dodge", {"DEX": 12}), 24, "formula base")
	_equal(_catalog.base_value_by_id("cthulhu_mythos", {}), 0, "mythos base")
	_expect(
		not bool(ModelFactory.new_player_account("default").settings.allow_unused_creation_points),
		"unused points disabled by default"
	)

func _test_allocations() -> void:
	var draft := _ready_draft()
	_equal(_service.set_points(draft, "spot_hidden", "occupation", 30), 30, "occupation allocation")
	_equal(_service.set_points(draft, "medicine", "occupation", 20), 0, "nonoccupation denied")
	_equal(_service.set_points(draft, "medicine", "interest", 20), 20, "interest allocation")
	_equal(_service.set_points(draft, "cthulhu_mythos", "interest", 20), 0, "mythos denied")
	_equal(_service.set_points(draft, "idea", "interest", 20), 0, "derived denied")
	_equal(_service.set_points(draft, "spot_hidden", "occupation", 999), 55, "creation cap corrected")
	_equal(_service.final_value(draft, "spot_hidden"), 80, "creation cap 80")
	_equal(_service.add_points(draft, "spot_hidden", "occupation", -5), 50, "subtract five")
	_equal(_service.add_points(draft, "spot_hidden", "occupation", -999), 0, "not below zero")

	var remaining_draft := _ready_draft({"EDU": 1, "INT": 1})
	_service.set_points(remaining_draft, "spot_hidden", "occupation", 999)
	_equal(_service.points_used(remaining_draft, "occupation"), 20, "not beyond remaining")
	_equal(_service.points_remaining(remaining_draft, "occupation"), 0, "remaining zero")
	_service.reset_points(remaining_draft, "occupation")
	_equal(_service.points_used(remaining_draft, "occupation"), 0, "stage reset")

	var auto := _ready_draft()
	_equal(_service.auto_distribute(auto, "occupation"), 200, "occupation auto uses all")
	_equal(_service.auto_distribute(auto, "interest"), 120, "interest auto uses all")
	_equal(_service.points_remaining(auto, "occupation"), 0, "occupation auto remaining")
	_equal(_service.points_remaining(auto, "interest"), 0, "interest auto remaining")
	_service.reset_points(auto, "interest")
	_equal(_service.points_used(auto, "occupation"), 200, "interest reset preserves occupation")
	_equal(_service.points_used(auto, "interest"), 0, "interest reset")
	_service.reset_all(auto)
	_equal(_service.points_used(auto, "occupation"), 0, "all reset occupation")
	_equal(_service.points_used(auto, "interest"), 0, "all reset interest")
	var warnings := _service.validation_errors(auto, false)
	_expect(_contains(warnings, "職業技能ポイント"), "unused occupation warning")
	_expect(_contains(warnings, "興味ポイント"), "unused interest warning")
	_equal(_service.validation_errors(auto, true).size(), 0, "unused allowed by setting")
	var edu21 := _ready_draft({"EDU": 21})
	_equal(_service.auto_distribute(edu21, "occupation"), 420, "EDU21 auto safe")

func _test_occupation_selection() -> void:
	var draft := _service.new_draft("選択試験", 28, _attributes())
	_service.set_occupation(draft, "investigator")
	_expect("spot_hidden" in _service.occupation_skill_ids(draft), "fixed occupation skill")
	_expect(not _service.occupation_selection_errors(draft).is_empty(), "selection shortage")
	_service.auto_select_occupation_skills(draft)
	_equal(_service.occupation_selection_errors(draft).size(), 0, "groups auto selected")
	_equal(_service.occupation_skill_ids(draft).size(), 8, "fixed plus selected count")

	var freelancer := _service.new_draft("自由試験", 28, _attributes())
	_service.set_occupation(freelancer, "freelancer")
	_service.auto_select_occupation_skills(freelancer)
	_equal(freelancer.occupation_free_selections.size(), 8, "free choice count")
	_equal(_service.occupation_selection_errors(freelancer).size(), 0, "free choice complete")
	_expect("cthulhu_mythos" not in freelancer.occupation_free_selections, "mythos not free choice")

	_service.auto_distribute(draft, "occupation")
	_service.set_points(draft, "medicine", "interest", 10)
	_expect(_service.points_used(draft, "occupation") > 0, "points exist before occupation change")
	_service.set_occupation(draft, "medical")
	_equal(_service.points_used(draft, "occupation"), 0, "occupation change resets occupation")
	_equal(_service.points_used(draft, "interest"), 0, "occupation change resets interest")
	_equal(draft.occupation_group_selections.size(), 0, "occupation change resets selections")

func _test_roll_boundaries() -> void:
	_equal(DiceService.special_threshold(0), 0, "zero special threshold")
	_equal(DiceService.special_threshold(52), 10, "floor fifth")
	_equal(DiceService.evaluate_rank(1, 0), "critical", "one always critical")
	_equal(DiceService.evaluate_rank(10, 52), "special", "special boundary")
	_equal(DiceService.evaluate_rank(11, 52), "success", "normal success")
	_equal(DiceService.evaluate_rank(53, 52), "failure", "failure")
	_equal(DiceService.evaluate_rank(100, 100), "fumble", "hundred always fumble")
	_equal(DiceService.evaluate_rank(2, 0), "failure", "skill zero")
	_equal(DiceService.evaluate_rank(80, 80), "success", "skill eighty")
	_equal(DiceService.evaluate_rank(99, 99), "success", "skill ninety nine")

func _test_skill_any_san_and_derived() -> void:
	var investigator := _formal_investigator()
	var account := ModelFactory.new_player_account("判定試験")
	var dice := DiceService.new(100)
	var scenario := _check_scenario("skill_any", ["目星", "心理学"])
	var session := ModelFactory.new_scenario_session(scenario, investigator.investigator_id)
	var runner := ScenarioRunner.new(scenario, account, investigator, session, dice)
	runner.start()
	_expect(runner.choose("do_check").has("error"), "skill_any requires player selection")
	dice.force_next_roll(1)
	var result := runner.choose("do_check", "心理学")
	_equal(result.roll.skill, "心理学", "skill_any selected skill")
	_expect("心理学" in session.growth_marks, "selected skill growth mark")
	_expect("目星" not in session.growth_marks, "unselected skill not marked")

	investigator = _formal_investigator()
	dice = DiceService.new(101)
	scenario = _check_scenario("san", "@SAN")
	session = ModelFactory.new_scenario_session(scenario, investigator.investigator_id)
	runner = ScenarioRunner.new(scenario, account, investigator, session, dice)
	runner.start()
	dice.force_next_roll(40)
	result = runner.choose("do_check")
	_equal(result.roll.target, investigator.current_san, "SAN current target")
	_equal(session.growth_marks.size(), 0, "SAN no growth")

	for option in ["@IDEA", "@LUCK", "@KNOWLEDGE"]:
		investigator = _formal_investigator()
		dice = DiceService.new(102)
		scenario = _check_scenario("skill", option)
		session = ModelFactory.new_scenario_session(scenario, investigator.investigator_id)
		runner = ScenarioRunner.new(scenario, account, investigator, session, dice)
		runner.start()
		dice.force_next_roll(1)
		result = runner.choose("do_check")
		var field: String = option.trim_prefix("@").to_lower()
		_equal(result.roll.target, investigator.derived_stats[field], "%s target" % option)
		_equal(session.growth_marks.size(), 0, "%s no growth" % option)

func _test_growth_metadata() -> void:
	var session := {"growth_marks": []}
	_expect(GrowthService.mark_growth(session, "目星"), "normal skill can mark")
	_expect(not GrowthService.mark_growth(session, "目星"), "growth mark deduplicated")
	_expect(not GrowthService.mark_growth(session, "クトゥルフ神話"), "mythos cannot mark")
	_expect(not GrowthService.mark_growth(session, "シナリオ専用"), "unknown cannot mark")
	var investigator := _formal_investigator()
	var before := int(investigator.skills["目星"])
	var results := GrowthService.apply_growth(investigator, session, DiceService.new(222))
	_equal(results.size(), 1, "one growth result")
	_expect(int(investigator.skills["目星"]) > before, "flat total grows")
	_equal(
		investigator.skill_breakdown.spot_hidden.current_value,
		investigator.skills["目星"],
		"breakdown current grows"
	)
	_expect(investigator.skill_breakdown.spot_hidden.growth_points > 0, "growth points recorded")
	investigator.status = "LOST"
	_equal(GrowthService.apply_growth(investigator, session, DiceService.new()).size(), 0, "lost no growth")

func _test_save_draft_and_migration() -> void:
	var path := "user://tests/investigator_creation_save.json"
	_cleanup(path)
	var save := SaveService.new(path)
	var account := ModelFactory.new_player_account("途中保存")
	var draft := _ready_draft()
	_service.set_points(draft, "spot_hidden", "occupation", 30)
	draft["stage"] = "occupation_points"
	account["investigator_creation_draft"] = draft
	_expect(save.save_all(account, {}, {}), "draft save")
	var loaded := save.load_all()
	_equal(loaded.player_account.investigator_creation_draft.stage, "occupation_points", "draft stage")
	_equal(
		_service.points_used(loaded.player_account.investigator_creation_draft, "occupation"),
		30,
		"draft points"
	)
	_equal(
		_service.allocated_points(
			loaded.player_account.investigator_creation_draft,
			"spot_hidden",
			"occupation"
		),
		30,
		"resume does not alter points"
	)
	var interest_draft := _ready_draft()
	_service.auto_distribute(interest_draft, "occupation")
	_service.set_points(interest_draft, "medicine", "interest", 30)
	interest_draft["stage"] = "interest_points"
	account["investigator_creation_draft"] = interest_draft
	_expect(save.save_all(account, {}, {}), "interest draft save")
	loaded = save.load_all()
	_equal(
		loaded.player_account.investigator_creation_draft.stage,
		"interest_points",
		"interest draft stage"
	)
	_equal(
		_service.allocated_points(
			loaded.player_account.investigator_creation_draft,
			"medicine",
			"interest"
		),
		30,
		"interest draft points"
	)

	var legacy := {
		"name": "旧探索者",
		"attributes": _attributes(),
		"skills": {"目星": 61, "図書館": 48, "独自技能": 7},
		"derived_stats": {"max_san": 99},
		"current_san": 50
	}
	var old_totals: Dictionary = legacy.skills.duplicate(true)
	var investigator_service := InvestigatorService.new(DiceService.new())
	_expect(investigator_service.migrate_legacy_investigator(legacy), "legacy migration runs")
	_equal(legacy.skills, old_totals, "legacy totals exactly preserved")
	_equal(legacy.skill_breakdown.spot_hidden.base_value, 25, "legacy base calculated")
	_equal(legacy.skill_breakdown.spot_hidden.legacy_allocated_points, 36, "legacy difference")
	_equal(legacy.skill_breakdown.spot_hidden.occupation_points, 0, "legacy occupation not guessed")
	_equal(legacy.skill_breakdown.spot_hidden.interest_points, 0, "legacy interest not guessed")
	_expect(not investigator_service.migrate_legacy_investigator(legacy), "migration idempotent")
	_cleanup(path)

func _test_final_structure_and_mythos() -> void:
	var draft := _ready_draft()
	_service.auto_distribute(draft, "occupation")
	_service.auto_distribute(draft, "interest")
	_equal(_service.validation_errors(draft, false).size(), 0, "complete draft valid")
	var investigator_service := InvestigatorService.new(DiceService.new())
	var investigator := investigator_service.create_investigator(
		draft.name, draft.age, draft.occupation_id, draft.attributes, draft
	)
	_equal(investigator.skills["目星"], investigator.skill_breakdown.spot_hidden.current_value, "flat and breakdown")
	_equal(investigator.skill_breakdown.spot_hidden.legacy_allocated_points, 0, "new has no legacy allocation")
	_equal(investigator.occupation_skill_ids.size(), 8, "selected occupation skills saved")
	_equal(investigator.derived_stats.idea, 60, "Idea INT times five")
	_equal(investigator.derived_stats.luck, 60, "Luck POW times five")
	_equal(investigator.derived_stats.knowledge, 50, "Knowledge EDU times five")
	_equal(investigator_service.add_special_skill_points(investigator, "cthulhu_mythos", 7), 7, "special mythos increase")
	_equal(investigator.derived_stats.max_san, 92, "max SAN recalculated")
	_equal(investigator.skill_breakdown.cthulhu_mythos.special_points, 7, "special points recorded")
	_equal(investigator.skill_breakdown.cthulhu_mythos.occupation_points, 0, "mythos occupation zero")
	_equal(investigator.skill_breakdown.cthulhu_mythos.interest_points, 0, "mythos interest zero")

func _test_creation_screen() -> void:
	var screen := InvestigatorCreationScreen.new()
	var draft := _ready_draft()
	screen.setup(_service, draft, false, func() -> Dictionary:
		return _attributes()
	)
	root.add_child(screen)
	await process_frame
	_expect(_tree_contains_text(screen, "探索者作成"), "creation screen title")
	_expect(_tree_contains_text(screen, "基本情報"), "basic stage")
	screen.show_stage("occupation")
	await process_frame
	_expect(_tree_contains_text(screen, "現地調査員"), "occupation list")
	_service.auto_distribute(draft, "occupation")
	screen.call("_request_occupation_change", "medical")
	await process_frame
	var occupation_dialog := _find_class(screen, "ConfirmationDialog")
	_expect(occupation_dialog != null, "occupation change confirmation")
	if occupation_dialog != null:
		occupation_dialog.queue_free()
	screen.show_stage("occupation_skills")
	await process_frame
	_expect(_tree_contains_text(screen, "固定職業技能"), "occupation skill selection")
	screen.show_stage("occupation_points")
	await process_frame
	_expect(_tree_contains_text(screen, "職業技能ポイント"), "occupation allocation screen")
	_expect(_tree_contains_text(screen, "基本 25"), "skill row breakdown")
	screen.show_stage("interest_points")
	await process_frame
	_expect(_tree_contains_text(screen, "興味ポイント"), "interest allocation screen")
	screen.show_stage("review")
	await process_frame
	screen.call("_attempt_confirm")
	await process_frame
	_expect(
		root.get_node_or_null("UnusedPointsOverlay") != null,
		"unused warning overlay"
	)
	screen.queue_free()
	await process_frame

	var mobile := InvestigatorCreationScreen.new()
	mobile.setup(_service, _ready_draft(), true, func() -> Dictionary:
		return _attributes()
	)
	root.add_child(mobile)
	await process_frame
	_expect(mobile.uses_mobile_layout(), "mobile layout flag")
	_expect(_tree_contains_text(mobile, "STEP 1 / 7"), "mobile progress")
	mobile.queue_free()
	await process_frame

	var allow_unused_screen := InvestigatorCreationScreen.new()
	allow_unused_screen.setup(
		_service,
		_ready_draft(),
		false,
		func() -> Dictionary:
			return _attributes(),
		true
	)
	root.add_child(allow_unused_screen)
	allow_unused_screen.show_stage("review")
	await process_frame
	allow_unused_screen.call("_attempt_confirm")
	await process_frame
	_expect(
		_tree_contains_text(root, "残したまま確定する"),
		"unused confirmation appears only when allowed"
	)
	allow_unused_screen.queue_free()
	await process_frame

func _test_app_state_finalization() -> void:
	var path := "user://tests/investigator_creation_app_state.json"
	_cleanup(path)
	var app_state: Node = root.get_node("AppState")
	var original_save_service: SaveService = app_state.save_service
	app_state.save_service = SaveService.new(path)
	app_state.new_game("確定試験")
	var draft := _ready_draft()
	_service.auto_distribute(draft, "occupation")
	_service.auto_distribute(draft, "interest")
	_expect(app_state.save_creation_draft(draft), "AppState draft autosave")
	app_state.create_investigator(
		draft.name, draft.age, draft.occupation_id, draft.attributes, draft
	)
	_expect(not app_state.player_account.has("investigator_creation_draft"), "draft cleared on finalization")
	_expect(app_state.investigator.has("skill_breakdown"), "formal breakdown finalized")
	var loaded: Dictionary = app_state.save_service.load_all()
	_equal(
		loaded.investigator.skills,
		_json_round_trip(app_state.investigator.skills),
		"finalized skills saved"
	)
	app_state.save_service = original_save_service
	app_state.player_account = {}
	app_state.investigator = {}
	app_state.scenario_session = {}
	app_state.active_runner = null
	_cleanup(path)

func _ready_draft(overrides: Dictionary = {}) -> Dictionary:
	var attributes := _attributes()
	attributes.merge(overrides, true)
	var draft := _service.new_draft("配分試験", 28, attributes)
	_service.set_occupation(draft, "investigator")
	_service.auto_select_occupation_skills(draft)
	return draft

func _formal_investigator() -> Dictionary:
	var draft := _ready_draft()
	_service.auto_distribute(draft, "occupation")
	_service.auto_distribute(draft, "interest")
	return InvestigatorService.new(DiceService.new()).create_investigator(
		draft.name, draft.age, draft.occupation_id, draft.attributes, draft
	)

func _attributes() -> Dictionary:
	return {
		"STR": 10, "CON": 10, "POW": 12, "DEX": 11,
		"APP": 10, "SIZ": 12, "INT": 12, "EDU": 10
	}

func _check_scenario(check_type: String, target: Variant) -> Dictionary:
	return {
		"scenario_id": "TEST_SKILL_FORMAL",
		"scenario_version": "1",
		"initial_scene_id": "start",
		"scenes": [{
			"scene_id": "start",
			"body": "test",
			"choices": [{
				"choice_id": "do_check",
				"text": "判定",
				"required_check": "check",
				"result_branches": {}
			}]
		}, {
			"scene_id": "done",
			"body": "done",
			"terminal_ending_id": "end"
		}],
		"checks": [{
			"check_id": "check",
			"type": check_type,
			"selection_mode": "player_select" if check_type == "skill_any" else "automatic",
			"target_skill": target,
			"growth_eligible": true,
			"success_loss": 0,
			"failure_loss": 0,
			"result_branches": {
				"critical": {"next_scene_id": "done"},
				"special": {"next_scene_id": "done"},
				"success": {"next_scene_id": "done"},
				"failure": {"next_scene_id": "done"},
				"fumble": {"next_scene_id": "done"}
			}
		}],
		"endings": [{"ending_id": "end", "title": "end", "lost": false}]
	}

func _contains(values: Array[String], fragment: String) -> bool:
	for value in values:
		if fragment in value:
			return true
	return false

func _tree_contains_text(node: Node, fragment: String) -> bool:
	if node is Label and fragment in node.text:
		return true
	if node is Button and fragment in node.text:
		return true
	if node is LineEdit and fragment in node.placeholder_text:
		return true
	for child in node.get_children():
		if _tree_contains_text(child, fragment):
			return true
	return false

func _find_class(node: Node, class_name_value: String) -> Node:
	if node.get_class() == class_name_value:
		return node
	for child in node.get_children():
		var found := _find_class(child, class_name_value)
		if found != null:
			return found
	return null

func _cleanup(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + suffix
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)

func _json_round_trip(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))
