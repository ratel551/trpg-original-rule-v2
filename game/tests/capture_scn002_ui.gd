extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/scn002"
const SAVE_PATH := "user://tests/scn002_capture.json"

var _app_state: Node
var _main: Control
var _original_save_service: SaveService
var _capture_failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	_app_state = root.get_node("AppState")
	_original_save_service = _app_state.save_service
	_app_state.save_service = SaveService.new(SAVE_PATH)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	_new_investigator("画面確認 探索者")
	_main.call("_show_scenario_select")
	await _capture("scenario_list.png")
	_main.call("_show_scenario_detail", "SCN_002")
	await _capture("scenario_detail.png")

	_start_scenario()
	_app_state.choose("s_intro_c1")
	_main.call("_show_scenario_play")
	await _capture("investigation.png")
	root.content_scale_size = Vector2i(480, 800)
	root.size = Vector2i(480, 800)
	_main.call("_show_scenario_play")
	await _capture("narrow_investigation.png")
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	_main.call("_show_scenario_play")
	await process_frame

	_app_state.dice.force_next_roll(1)
	_main.call("_resolve_choice", "action_s_foyer_k1")
	await _capture("skill_selection.png")
	var skill_dialog := _find_dialog("使用する技能を選択")
	var skill_buttons: Array[Button] = []
	if skill_dialog != null:
		for child in skill_dialog.get_children():
			if child is VBoxContainer:
				for button_value in child.get_children():
					if button_value is Button:
						skill_buttons.append(button_value)
	if skill_buttons.size() != 2:
		_capture_failed = true
		push_error("skill_any selection buttons were not rendered")
	else:
		skill_buttons[1].pressed.emit()
	await process_frame
	if str(_app_state.active_runner.last_roll.get("skill", "")) != "鍵開け":
		_capture_failed = true
		push_error("skill_any UI did not pass the selected skill")
	await _capture("check_result.png")
	_close_dialogs()

	_app_state.dice.force_next_roll(1)
	_app_state.choose("s_foyer_c1")
	_app_state.choose("s_gallery_c1")
	_app_state.dice.force_next_roll(1)
	_app_state.choose("s_gallery_c2")
	_app_state.choose("s_impossible_corridor_c1")
	_app_state.dice.force_next_roll(1)
	_app_state.choose("action_s_index_room_k1")
	_main.call("_show_scenario_play")
	await _capture("clues_and_items.png")

	_new_investigator("任意退去 確認者")
	_start_scenario()
	_app_state.choose("s_intro_c1")
	_main.call("_show_scenario_play")
	_main.call("_resolve_choice", "s_foyer_exit")
	await _capture("voluntary_exit_confirmation.png")
	_close_dialogs()
	await process_frame
	_main.call("_commit_choice", "s_foyer_exit")
	_close_dialogs()
	_main.call("_show_ending")
	await _capture("survival_ending.png")

	_new_investigator("ロスト 確認者")
	_start_scenario()
	_app_state.choose("s_intro_c1")
	_app_state.dice.force_next_roll(1)
	_app_state.choose("s_foyer_c1")
	_app_state.dice.force_next_roll(1)
	_app_state.choose("s_gallery_c2")
	_app_state.choose("s_impossible_corridor_c1")
	_app_state.choose("s_index_room_c1")
	_app_state.choose("s_resolution_c5")
	_app_state.choose("s_lost_warning_c2")
	_app_state.choose("s_lost_confirm_c2")
	_main.call("_show_ending")
	await _capture("lost_ending.png")

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_cleanup_save_files(SAVE_PATH)
	print("SCN_002 UI captures: %s" % ("FAILED" if _capture_failed else "OK"))
	quit(1 if _capture_failed else 0)

func _new_investigator(investigator_name: String) -> void:
	_app_state.new_game("SCN_002 UI verification")
	_app_state.create_investigator(investigator_name, 30, "investigator", {
		"STR": 10,
		"CON": 10,
		"POW": 10,
		"DEX": 10,
		"APP": 10,
		"SIZ": 10,
		"INT": 10,
		"EDU": 10
	})

func _start_scenario() -> void:
	if not _app_state.start_scenario("SCN_002"):
		_capture_failed = true
		push_error(_app_state.last_message)

func _capture(file_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("%s/%s" % [OUTPUT_DIR, file_name])
	if result != OK:
		_capture_failed = true
		push_error("Screenshot failed: %s" % file_name)

func _close_dialogs() -> void:
	for child in _main.get_children():
		if child is AcceptDialog:
			child.queue_free()

func _find_dialog(title: String) -> AcceptDialog:
	for child in _main.get_children():
		if child is AcceptDialog and str(child.title) == title:
			return child
	return null

func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
