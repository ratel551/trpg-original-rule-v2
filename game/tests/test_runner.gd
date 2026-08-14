extends SceneTree

var _assertions: int = 0
var _failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	print("TRPG headless tests")
	_test_d100_rules()
	_test_attribute_generation()
	_test_condition_evaluation()
	_test_carried_item_rules()
	_test_effect_execution()
	_test_growth_rules()
	_test_scenario_validation()
	_test_scenario_end_to_end()
	_test_lost_end_to_end()
	_test_save_round_trip()
	await _test_ui_smoke()
	print("%d assertions, %d failures" % [_assertions, _failures.size()])
	for failure in _failures:
		push_error(failure)
	quit(1 if not _failures.is_empty() else 0)

func _expect(condition: bool, message: String) -> void:
	_assertions += 1
	if not condition:
		_failures.append(message)

func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s | expected=%s actual=%s" % [message, expected, actual])

func _test_d100_rules() -> void:
	_expect_equal(DiceService.evaluate_rank(1, 0), "critical", "1は常にクリティカル")
	_expect_equal(DiceService.special_threshold(52), 10, "スペシャル境界は5分の1を切り捨て")
	_expect_equal(DiceService.evaluate_rank(10, 52), "special", "境界値はスペシャル")
	_expect_equal(DiceService.evaluate_rank(11, 52), "success", "境界超過かつ技能値以下は成功")
	_expect_equal(DiceService.evaluate_rank(52, 52), "success", "技能値と同値は成功")
	_expect_equal(DiceService.evaluate_rank(53, 52), "failure", "技能値超過は失敗")
	_expect_equal(DiceService.evaluate_rank(100, 100), "fumble", "100は常にファンブル")
	var dice := DiceService.new(123)
	dice.force_next_roll(42)
	var result := dice.roll_d100("目星", 50)
	_expect_equal(result.roll, 42, "固定D100出目")
	_expect(not str(result.roll_id).is_empty(), "判定結果にroll_idがある")

func _test_attribute_generation() -> void:
	var service := InvestigatorService.new(DiceService.new(456))
	var sets: Array[Dictionary] = []
	for index in 5:
		sets.append(service.roll_attribute_set())
	_expect_equal(sets.size(), 5, "能力値履歴は5セット")
	for attributes in sets:
		for key in ["STR", "CON", "POW", "DEX", "APP"]:
			_expect(int(attributes[key]) in range(3, 19), "%sは3D6範囲" % key)
		for key in ["SIZ", "INT"]:
			_expect(int(attributes[key]) in range(8, 19), "%sは2D6+6範囲" % key)
		_expect(int(attributes.EDU) in range(6, 22), "EDUは3D6+3範囲")
	var selected := sets[3].duplicate(true)
	_expect_equal(selected, sets[3], "セット間交換なしで一式を選択")
	var investigator := service.create_investigator("範囲試験", 30, "investigator", {
		"STR": 10, "CON": 11, "POW": 12, "DEX": 10,
		"APP": 10, "SIZ": 12, "INT": 13, "EDU": 14
	})
	_expect_equal(investigator.derived_stats.max_hp, 12, "HP端数は切り上げ")
	_expect_equal(investigator.current_san, 60, "SANはPOW×5")
	_expect_equal(investigator.current_mp, 12, "MPはPOW")

func _test_condition_evaluation() -> void:
	var evaluator := ConditionEvaluator.new()
	var context := {
		"scenario_id": "S1",
		"session": {
			"flags": {"door": 2},
			"clues": ["C1"],
			"temporary_items": ["I1"],
			"elapsed_time": 15,
			"choice_history": [{"choice_id": "A"}]
		},
		"investigator": {
			"skills": {"目星": 60},
			"attributes": {"STR": 12},
			"current_hp": 8,
			"inventory": [],
			"attempted_scenarios": ["S1"]
		}
	}
	_expect(evaluator.evaluate({"type": "flag", "key": "door", "operator": "gte", "value": 2}, context), "flag比較")
	_expect(evaluator.evaluate({"type": "has_clue", "clue_id": "C1"}, context), "手掛かり条件")
	_expect(evaluator.evaluate({"type": "has_item", "item_id": "I1"}, context), "アイテム条件")
	_expect(evaluator.evaluate({"type": "skill", "key": "目星", "operator": "gte", "value": 50}, context), "技能比較")
	_expect(evaluator.evaluate({"type": "stat", "key": "STR", "operator": "eq", "value": 12}, context), "能力比較")
	_expect(evaluator.evaluate({"type": "resource", "key": "HP", "operator": "gt", "value": 0}, context), "HP比較")
	_expect(evaluator.evaluate({"type": "elapsed_time", "operator": "lte", "value": 15}, context), "経過時間比較")
	_expect(evaluator.evaluate({"type": "previous_choice", "operator": "eq", "value": "A"}, context), "直前選択肢比較")
	_expect(evaluator.evaluate({"type": "attempt_state", "operator": "eq", "value": true}, context), "挑戦状態比較")
	_expect(evaluator.evaluate({"type": "all", "conditions": [
		{"type": "has_clue", "clue_id": "C1"},
		{"type": "not", "condition": {"type": "has_clue", "clue_id": "C2"}}
	]}, context), "安全な論理条件")
	_expect(not evaluator.evaluate({"type": "script", "value": "true"}, context), "未許可条件は拒否")

func _test_carried_item_rules() -> void:
	var evaluator := ConditionEvaluator.new()
	var investigator := {"inventory": ["persistent_item"]}
	var legacy_session := {"temporary_items": []}
	var context := {"investigator": investigator, "session": legacy_session}
	var condition := {"type": "has_item", "item_id": "persistent_item"}
	_expect(evaluator.evaluate(condition, context), "legacy session keeps inventory compatibility")
	var session := {
		"flags": {}, "clues": [], "temporary_items": [],
		"carried_items": [], "temporary_statuses": [],
		"event_log": [], "revision": 0
	}
	context.session = session
	_expect(not evaluator.evaluate(condition, context), "unselected item is unavailable")
	session.carried_items.append("persistent_item")
	_expect(evaluator.evaluate(condition, context), "selected carried item is available")
	EffectExecutor.new().apply(
		{"type": "remove_item", "item_id": "persistent_item"}, context
	)
	_expect("persistent_item" not in session.carried_items, "consumed item leaves session")
	_expect("persistent_item" not in investigator.inventory, "consumed item leaves inventory")

func _test_effect_execution() -> void:
	var executor := EffectExecutor.new()
	var account := {"nox_affinity": 0}
	var investigator := {
		"current_hp": 10, "current_san": 50, "current_mp": 10,
		"derived_stats": {"max_hp": 12, "max_san": 99, "max_mp": 12},
		"inventory": ["old"]
	}
	var session := {
		"flags": {}, "clues": [], "temporary_items": [],
		"elapsed_time": 0, "growth_marks": [], "event_log": [], "revision": 0,
		"current_scene_id": "a", "ending_id": ""
	}
	var context := {"account": account, "investigator": investigator, "session": session}
	executor.apply_all([
		{"type": "set_flag", "key": "open", "value": true},
		{"type": "increment_flag", "key": "count", "amount": 2},
		{"type": "add_clue", "clue_id": "C"},
		{"type": "add_item", "item_id": "I"},
		{"type": "damage_hp", "amount": 3},
		{"type": "damage_san", "amount": 4},
		{"type": "spend_mp", "amount": 2},
		{"type": "advance_time", "amount": 15},
		{"type": "move_scene", "scene_id": "b"},
		{"type": "mark_growth", "skill": "目星"},
		{"type": "add_nox_affinity", "amount": 1}
	], context)
	_expect_equal(session.flags.open, true, "フラグ設定")
	_expect_equal(session.flags.count, 2, "フラグ加算")
	_expect_equal(session.clues, ["C"], "手掛かり取得")
	_expect_equal(session.temporary_items, ["I"], "アイテム取得")
	_expect_equal(investigator.current_hp, 7, "HP減少")
	_expect_equal(investigator.current_san, 46, "SAN減少")
	_expect_equal(investigator.current_mp, 8, "MP減少")
	_expect_equal(session.elapsed_time, 15, "時間増加")
	_expect_equal(session.current_scene_id, "b", "シーン遷移")
	_expect_equal(session.growth_marks, ["目星"], "成長マーク")
	_expect_equal(account.nox_affinity, 1, "ノクス親密度")
	executor.apply({"type": "remove_item", "item_id": "I"}, context)
	_expect(session.temporary_items.is_empty(), "アイテム消費")
	executor.apply({"type": "clear_flag", "key": "open"}, context)
	_expect(not session.flags.has("open"), "フラグ解除")

func _test_growth_rules() -> void:
	var session := {"growth_marks": []}
	_expect(GrowthService.mark_growth(session, "目星"), "最初の成長マーク")
	_expect(not GrowthService.mark_growth(session, "目星"), "成長マーク重複防止")
	_expect(not GrowthService.mark_from_roll(session, {"roll": 20, "skill": "聞き耳"}), "通常成功では成長しない")
	_expect(GrowthService.mark_from_roll(session, {"roll": 100, "skill": "聞き耳"}), "100失敗も成長対象")
	var investigator := {"status": "ACTIVE", "skills": {"目星": 50, "聞き耳": 40}}
	var growth := GrowthService.apply_growth(investigator, session, DiceService.new(789))
	_expect_equal(growth.size(), 2, "対象技能ごとに成長")
	for result in growth:
		_expect(int(result.amount) in range(1, 11), "成長量は1D10")
	investigator.status = "LOST"
	_expect(GrowthService.apply_growth(investigator, session, DiceService.new(1)).is_empty(), "ロスト時は成長しない")

func _test_scenario_validation() -> void:
	var scenario := _load_scenario()
	var validator := ScenarioValidator.new()
	_expect(validator.validate(scenario).is_empty(), "開発用シナリオは正常")
	var invalid_scene := scenario.duplicate(true)
	invalid_scene.checks[0].result_branches.success.next_scene_id = "missing_scene"
	_expect(_contains_error(validator.validate(invalid_scene), "scene_id"), "存在しないscene_id参照を検出")
	var invalid_ending := scenario.duplicate(true)
	invalid_ending.scenes[0].choices[1].result_branches.default.ending_id = "missing_ending"
	_expect(_contains_error(validator.validate(invalid_ending), "ending_id"), "存在しないending_id参照を検出")
	var invalid_item := scenario.duplicate(true)
	invalid_item.scenes[1].choices[0].immediate_effects[0].item_id = "missing_item"
	_expect(_contains_error(validator.validate(invalid_item), "item_id"), "存在しないitem_id参照を検出")
	var invalid_clue := scenario.duplicate(true)
	invalid_clue.checks[0].result_branches.success.effects[1].clue_id = "missing_clue"
	_expect(_contains_error(validator.validate(invalid_clue), "clue_id"), "存在しないclue_id参照を検出")
	var invalid_root := scenario.duplicate(true)
	invalid_root.erase("title")
	_expect(_contains_error(validator.validate(invalid_root), "title"), "必須項目不足を検出")

func _test_scenario_end_to_end() -> void:
	var scenario := _load_scenario()
	var dice := DiceService.new(111)
	dice.force_next_roll(10)
	var service := InvestigatorService.new(dice)
	var account := ModelFactory.new_player_account("試験")
	var investigator := service.create_investigator("生還試験", 30, "investigator", {
		"STR": 10, "CON": 10, "POW": 10, "DEX": 10,
		"APP": 10, "SIZ": 10, "INT": 10, "EDU": 10
	})
	var session := ModelFactory.new_scenario_session(scenario, investigator.investigator_id)
	var runner := ScenarioRunner.new(scenario, account, investigator, session, dice)
	runner.start()
	_expect_equal(investigator.status, "IN_SCENARIO", "開始時ステータス")
	_expect_equal(session.elapsed_time, 5, "開始シーン効果")
	var first := runner.choose("inspect_wall")
	_expect_equal(first.roll.rank, "special", "判定成功分岐")
	_expect_equal(session.current_scene_id, "panel", "成功時シーン分岐")
	_expect("observation_note" in session.clues, "成功時手掛かり取得")
	_expect("test_lamp" in session.temporary_items, "成功時アイテム取得")
	var has_roll_event := false
	for event_value in session.event_log:
		if event_value is Dictionary and str(event_value.get("type", "")) == "roll":
			has_roll_event = true
			break
	_expect(
		has_roll_event,
		"判定を独立した履歴イベントへ記録"
	)
	_expect_equal(session.elapsed_time, 20, "遷移先の時間効果")
	var before_mp: int = investigator.current_mp
	runner.choose("seal_panel")
	_expect_equal(session.session_state, "COMPLETED", "エンディング到達")
	_expect_equal(investigator.status, "ACTIVE", "生還後ステータス")
	_expect_equal(investigator.current_mp, before_mp - 2, "エンディング経路でMP消費")
	_expect("test_lamp" not in session.temporary_items, "エンディング経路でアイテム消費")
	_expect("DEV_TEST_001" in investigator.attempted_scenarios, "挑戦済み記録")
	_expect("sealed" in account.discovered_endings, "エンディング発見記録")
	_expect(not InvestigatorService.can_attempt(investigator, "DEV_TEST_001"), "同じ探索者の再挑戦防止")

func _test_lost_end_to_end() -> void:
	var scenario := _load_scenario()
	var dice := DiceService.new(222)
	dice.force_next_roll(100)
	var service := InvestigatorService.new(dice)
	var account := ModelFactory.new_player_account("試験")
	var investigator := service.create_investigator("ロスト試験", 30, "medical", {
		"STR": 10, "CON": 10, "POW": 10, "DEX": 10,
		"APP": 10, "SIZ": 10, "INT": 10, "EDU": 10
	})
	var session := ModelFactory.new_scenario_session(scenario, investigator.investigator_id)
	var runner := ScenarioRunner.new(scenario, account, investigator, session, dice)
	runner.start()
	runner.choose("inspect_wall")
	_expect_equal(session.session_state, "LOST", "ファンブル分岐でロスト")
	_expect_equal(investigator.status, "LOST", "ロスト状態")
	_expect(runner.growth_results.is_empty(), "ロスト探索者は成長しない")
	InvestigatorService.set_status(investigator, "ACTIVE")
	_expect_equal(investigator.status, "LOST", "ロストは不可逆")
	_expect_equal(account.historical_investigators.size(), 1, "歴代探索者へ記録")

func _test_save_round_trip() -> void:
	var save_path := "user://tests/trpg_test_save.json"
	_cleanup_save_files(save_path)
	var service := SaveService.new(save_path)
	var account := ModelFactory.new_player_account("保存試験")
	var investigator := {
		"status": "ACTIVE", "name": "保存探索者",
		"derived_stats": {}, "skills": {}, "inventory": [],
		"conditions": []
	}
	var session := {
		"session_state": "ACTIVE", "revision": 3,
		"flags": {}, "roll_history": [], "event_log": []
	}
	_expect(service.save_all(account, investigator, session), "セーブ成功")
	var loaded := service.load_all()
	_expect_equal(loaded.player_account, _json_round_trip(account), "PlayerAccountロード一致")
	_expect_equal(loaded.investigator, _json_round_trip(investigator), "Investigatorロード一致")
	_expect_equal(loaded.scenario_session, _json_round_trip(session), "ScenarioSessionロード一致")
	account.display_name = "更新後"
	_expect(service.save_all(account, investigator, session), "更新セーブ成功")
	_expect(FileAccess.file_exists(save_path + ".bak1"), "内部バックアップ生成")
	var absolute := ProjectSettings.globalize_path(save_path)
	var old_file := FileAccess.open(absolute, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"save_version": 0}))
	old_file.close()
	var recovered := service.load_all()
	_expect_equal(recovered.player_account.display_name, "保存試験", "不正現行データからバックアップ復旧")
	var malformed_file := FileAccess.open(absolute, FileAccess.WRITE)
	malformed_file.store_string(JSON.stringify({
		"save_version": 1,
		"player_account": "broken",
		"investigator": {},
		"scenario_session": {}
	}))
	malformed_file.close()
	var structure_recovered := service.load_all()
	_expect_equal(
		structure_recovered.player_account.display_name,
		"保存試験",
		"version 1でも内部構造破損時はバックアップ復旧"
	)
	var unsupported_path := "user://tests/trpg_unsupported_save.json"
	_cleanup_save_files(unsupported_path)
	var unsupported_file := FileAccess.open(unsupported_path, FileAccess.WRITE)
	unsupported_file.store_string(JSON.stringify({"save_version": 999}))
	unsupported_file.close()
	_expect(SaveService.new(unsupported_path).load_all().is_empty(), "未知セーブバージョンを拒否")
	_cleanup_save_files(save_path)
	_cleanup_save_files(unsupported_path)

func _test_ui_smoke() -> void:
	var test_save_path := "user://tests/trpg_ui_smoke_save.json"
	_cleanup_save_files(test_save_path)
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	var app_state: Node = root.get_node("AppState")
	var original_save_service: SaveService = app_state.save_service
	app_state.save_service = SaveService.new(test_save_path)
	app_state.new_game("UI試験")
	var attributes := {
		"STR": 10, "CON": 10, "POW": 10, "DEX": 10,
		"APP": 10, "SIZ": 10, "INT": 10, "EDU": 10
	}
	app_state.create_investigator("UI探索者", 30, "engineer", attributes)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_expect(main.get_child_count() >= 2, "タイトル画面をインスタンス化")
	main.call("_show_investigator_status")
	_expect(_tree_contains_text(main, "探索者ステータス"), "探索者ステータス画面を構築")
	main.call("_show_home")
	_expect(_tree_contains_text(main, "NOX ARCHIVE"), "拠点画面を構築")
	main.call("_show_scenario_select")
	_expect(_tree_contains_text(main, "調査記録"), "シナリオ一覧画面を構築")
	main.call("_show_scenario_detail", "DEV_TEST_001")
	_expect(_tree_contains_text(main, "持ち込みアイテム"), "シナリオ詳細画面を構築")
	_expect(app_state.start_scenario("DEV_TEST_001"), "UI用シナリオ開始")
	main.call("_show_scenario_play")
	_expect(_tree_contains_text(main, "壁面を調べる"), "プレイ画面と選択肢を構築")
	main.call("_show_debug")
	_expect(_tree_contains_text(main, "開発ビルド限定"), "デバッグ画面を構築")
	app_state.active_runner.force_ending("escape")
	main.call("_show_ending")
	_expect(_tree_contains_text(main, "撤退"), "エンディング画面を構築")
	main.queue_free()
	await process_frame
	app_state.save_service = original_save_service
	app_state.player_account = {}
	app_state.investigator = {}
	app_state.scenario_session = {}
	app_state.active_runner = null
	_cleanup_save_files(test_save_path)

func _load_scenario() -> Dictionary:
	var file := FileAccess.open("res://data/scenarios/DEV_TEST_001.json", FileAccess.READ)
	return JSON.parse_string(file.get_as_text())

func _contains_error(errors: Array[String], fragment: String) -> bool:
	for error in errors:
		if fragment in error:
			return true
	return false

func _json_round_trip(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))

func _tree_contains_text(node: Node, fragment: String) -> bool:
	if node is Label and fragment in node.text:
		return true
	if node is Button and fragment in node.text:
		return true
	for child in node.get_children():
		if _tree_contains_text(child, fragment):
			return true
	return false

func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + suffix
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
