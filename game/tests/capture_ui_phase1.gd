extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/ui_phase1"
const SAVE_PATH := "user://tests/trpg_ui_phase1_capture.json"

var _app_state: Node
var _main: Control
var _original_save_service: SaveService
var _failed := false
var _capture_count := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(OUTPUT_DIR)
	)
	_app_state = root.get_node("AppState")
	_original_save_service = _app_state.save_service
	_cleanup_save_files(SAVE_PATH)
	_app_state.save_service = SaveService.new(SAVE_PATH)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	await _set_size(Vector2i(1600, 900))

	_main.call("_show_title")
	await _capture("title.png")
	_main.call("_show_player_creation")
	await _capture("player_creation.png")
	_main.call("_show_settings", Callable(_main, "_show_title"))
	await _capture("settings.png")

	_new_investigator("保存画面 探索者")
	_main.call("_show_save_select")
	await _capture("save_select.png")
	_main.call("_show_records")
	await _capture("records.png")
	_main.call("_show_history")
	await _capture("historical_investigators.png")
	_main.call("_show_investigator_creation")
	await _capture("investigator_creation.png")

	_new_investigator("シナリオ選択 探索者")
	_main.call("_show_scenario_select")
	await _capture("scenario_list.png")
	_main.call("_show_scenario_detail", "SCN_001")
	await _capture("scenario_detail.png")

	_new_investigator("空室の灯 探索者")
	_start_scenario("SCN_001")
	_show_longest_scene()
	_main.call("_show_scenario_play")
	await _capture("scn001_investigation.png")
	await _capture("long_text.png")
	await _set_size(Vector2i(1280, 720))
	_main.call("_show_scenario_play")
	await _capture("investigation_1280x720.png")
	await _set_size(Vector2i(1600, 900))
	_main.call("_show_scenario_play")
	await _capture("investigation_1600x900.png")
	await _set_size(Vector2i(900, 900))
	_main.call("_show_scenario_play")
	await _capture("square_900x900.png")
	await _set_size(Vector2i(430, 932))
	_main.call("_show_scenario_play")
	await _capture("narrow_430x932.png")
	await _set_size(Vector2i(1600, 900))

	_add_collection_and_status_fixtures()
	_main.call("_show_collection_screen")
	await _capture("clues.png")
	var collection := _find_first(_main, CollectionPanel) as CollectionPanel
	if collection != null:
		collection.call("_show_entries", collection._items, false)
	await _capture("items.png")
	_main.call("_show_investigator_status")
	await _capture("investigator_status.png")
	_main.call("_show_log_screen")
	await _capture("history_log.png")

	_new_investigator("蒐集家の家 探索者")
	_start_scenario("SCN_002")
	_app_state.choose("s_intro_c1")
	_main.call("_show_scenario_play")
	await _capture("scn002_investigation.png")
	_show_scene_with_most_choices()
	_main.call("_show_scenario_play")
	await _capture("many_choices.png")
	if not _show_scene_with_disabled_choice():
		_show_disabled_choice_fixture()
	else:
		_main.call("_show_scenario_play")
	await _capture("disabled_choice.png")

	await _capture_roll_states()

	_new_investigator("任意退去 探索者")
	_start_scenario("SCN_002")
	_app_state.choose("s_intro_c1")
	_main.call("_show_scenario_play")
	var exit_choice := _find_exit_choice()
	if exit_choice.is_empty():
		_failed = true
		push_error("Voluntary exit choice was not found")
	else:
		_main.call("_resolve_choice", exit_choice)
	await _capture("voluntary_exit.png")
	_close_dialogs()

	_new_investigator("生還画面 探索者")
	_start_scenario("SCN_001")
	_force_ending(false)
	_main.call("_show_ending")
	await _capture("ending.png")

	_new_investigator("ロスト画面 探索者")
	_start_scenario("SCN_001")
	_force_ending(true)
	_main.call("_show_ending")
	await _capture("lost.png")

	await _set_size(Vector2i(430, 932))
	_main.call("_show_title")
	await _capture("title_430x932.png")
	_main.call("_show_player_creation")
	await _capture("player_creation_430x932.png")
	_main.call("_show_investigator_creation")
	await _capture("investigator_creation_430x932.png")
	_main.call("_show_investigator_status")
	await _capture("investigator_status_430x932.png")
	_main.call("_show_settings", Callable(_main, "_show_title"))
	await _capture("settings_430x932.png")
	_main.call("_show_records")
	await _capture("records_430x932.png")
	_main.call("_show_history")
	await _capture("historical_investigators_430x932.png")
	_main.call("_show_scenario_detail", "SCN_001")
	await _capture("scenario_detail_430x932.png")

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup_save_files(SAVE_PATH)
	print(
		"UI phase 1 captures: %d files, %s" % [
			_capture_count,
			"FAILED" if _failed else "OK"
		]
	)
	quit(1 if _failed else 0)

func _new_investigator(investigator_name: String) -> void:
	_app_state.new_game("UIフェーズ1画面確認")
	_app_state.create_investigator(
		investigator_name,
		30,
		"investigator",
		{
			"STR": 10, "CON": 11, "POW": 12, "DEX": 11,
			"APP": 10, "SIZ": 10, "INT": 13, "EDU": 12
		}
	)

func _start_scenario(scenario_id: String) -> void:
	if not _app_state.start_scenario(scenario_id):
		_failed = true
		push_error(_app_state.last_message)

func _show_longest_scene() -> void:
	var longest: Dictionary = {}
	for scene_value in _app_state.current_scenario().get("scenes", []):
		if (
			scene_value is Dictionary
			and str(scene_value.get("body", "")).length()
			> str(longest.get("body", "")).length()
		):
			longest = scene_value
	if not longest.is_empty():
		_app_state.scenario_session.current_scene_id = str(
			longest.get("scene_id", "")
		)

func _show_scene_with_most_choices() -> void:
	var selected: Dictionary = {}
	var maximum := -1
	for scene_value in _app_state.current_scenario().get("scenes", []):
		if not scene_value is Dictionary:
			continue
		var count: int = scene_value.get("choices", []).size()
		if bool(scene_value.get("allow_voluntary_exit", false)):
			count += 1
		if count > maximum:
			maximum = count
			selected = scene_value
	if not selected.is_empty():
		_app_state.scenario_session.current_scene_id = str(
			selected.get("scene_id", "")
		)

func _show_scene_with_disabled_choice() -> bool:
	for scene_value in _app_state.current_scenario().get("scenes", []):
		if not scene_value is Dictionary:
			continue
		_app_state.scenario_session.current_scene_id = str(
			scene_value.get("scene_id", "")
		)
		for choice_value in _app_state.active_runner.available_choices():
			if choice_value is Dictionary and not bool(
				choice_value.get("enabled", true)
			):
				return true
	return false

func _show_disabled_choice_fixture() -> void:
	_main.call("_clear_screen")
	_main.call(
		"_heading",
		"選択肢表示確認",
		"条件を満たしていない行動も、理由と共に確認できます。"
	)
	var choices := ChoiceListPanel.new()
	choices.setup([
		{
			"choice_id": "fixture_enabled",
			"label": "周囲を確認する",
			"enabled": true
		},
		{
			"choice_id": "fixture_disabled",
			"label": "鍵のかかった扉を開ける",
			"enabled": false,
			"disabled_reason": "対応する鍵を所持していません"
		}
	])
	_main._screen.add_child(choices)

func _add_collection_and_status_fixtures() -> void:
	var scenario: Dictionary = _app_state.current_scenario()
	var context: Dictionary = _app_state.active_runner._context()
	var clues: Array = scenario.get("clues", [])
	if not clues.is_empty():
		EffectExecutor.new().apply({
			"type": "add_clue",
			"clue_id": str(clues[0].get("clue_id", ""))
		}, context)
	var items: Array = scenario.get("items", [])
	if not items.is_empty():
		EffectExecutor.new().apply({
			"type": "add_item",
			"item_id": str(items[0].get("item_id", ""))
		}, context)
	var statuses: Array = scenario.get("statuses", [])
	if not statuses.is_empty():
		EffectExecutor.new().apply({
			"type": "add_status",
			"status_id": str(statuses[0].get("status_id", "")),
			"scope": "investigator"
		}, context)
	EffectExecutor.new().apply({"type": "damage_hp", "amount": 1}, context)
	EffectExecutor.new().apply({"type": "damage_san", "amount": 1}, context)
	EffectExecutor.new().apply({
		"type": "add_nox_affinity",
		"amount": 1
	}, context)

func _capture_roll_states() -> void:
	var rolls := [
		[
			"dice_start.png",
			{
				"skill": "目星", "target": 55, "roll": 32,
				"rank": DiceService.SUCCESS, "check_type": "skill"
			},
			false
		],
		[
			"dice_success.png",
			{
				"skill": "目星", "target": 55, "roll": 32,
				"rank": DiceService.SUCCESS, "check_type": "skill"
			},
			true
		],
		[
			"dice_failure.png",
			{
				"skill": "聞き耳", "target": 45, "roll": 78,
				"rank": DiceService.FAILURE, "check_type": "skill"
			},
			true
		],
		[
			"san_check.png",
			{
				"skill": "SAN", "target": 60, "roll": 72,
				"rank": DiceService.FAILURE, "check_type": "san",
				"resource_loss": 2
			},
			true
		]
	]
	for roll_value in rolls:
		_main.call("_clear_screen")
		_main.call("_activate_current_backdrop", 0.48)
		_main.call(
			"_heading",
			"技能判定",
			"判定結果は色だけでなく、文字と記号で表示されます。"
		)
		var center := CenterContainer.new()
		center.custom_minimum_size.y = 520
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var panel := DiceRollPanel.new()
		if bool(roll_value[2]):
			panel.settle_immediately(roll_value[1])
		else:
			panel.setup(roll_value[1])
		center.add_child(panel)
		_main._screen.add_child(center)
		await _capture(roll_value[0])

func _find_exit_choice() -> String:
	for scene_value in _app_state.current_scenario().get("scenes", []):
		if not scene_value is Dictionary:
			continue
		if bool(scene_value.get("allow_voluntary_exit", false)):
			_app_state.scenario_session.current_scene_id = str(
				scene_value.get("scene_id", "")
			)
			return "%s_exit" % str(scene_value.get("scene_id", ""))
	return ""

func _force_ending(lost: bool) -> void:
	for ending_value in _app_state.current_scenario().get("endings", []):
		if (
			ending_value is Dictionary
			and bool(ending_value.get("lost", false)) == lost
		):
			_app_state.active_runner.force_ending(
				str(ending_value.get("ending_id", ""))
			)
			return
	_failed = true
	push_error("Ending fixture was not found")

func _set_size(size_value: Vector2i) -> void:
	root.content_scale_size = size_value
	root.size = size_value
	await process_frame
	await process_frame

func _capture(file_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("%s/%s" % [OUTPUT_DIR, file_name])
	if result != OK:
		_failed = true
		push_error("Screenshot failed: %s" % file_name)
	else:
		_capture_count += 1

func _close_dialogs() -> void:
	for child in _main.get_children():
		if child is AcceptDialog:
			child.queue_free()

func _find_first(node: Node, script_class: Variant) -> Node:
	if is_instance_of(node, script_class):
		return node
	for child in node.get_children():
		var found := _find_first(child, script_class)
		if found != null:
			return found
	return null

func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
