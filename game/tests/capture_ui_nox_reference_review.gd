extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/ui_nox_reference_review"
const SAVE_PATH := "user://tests/trpg_ui_nox_reference_capture.json"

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
	_app_state.new_game("ノクスUIレビュー")
	_app_state.create_investigator(
		"久世 澄香",
		31,
		"investigator",
		{
			"STR": 10, "CON": 11, "POW": 12, "DEX": 11,
			"APP": 10, "SIZ": 10, "INT": 13, "EDU": 12
		}
	)
	if not _app_state.start_scenario("SCN_001"):
		_failed = true
		push_error(_app_state.last_message)

	_add_review_events()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	for size_value in [
		Vector2i(1600, 900),
		Vector2i(1280, 720),
		Vector2i(430, 932)
	]:
		await _set_size(size_value)
		var suffix := "%dx%d" % [size_value.x, size_value.y]

		_main.call("_show_home")
		await _capture("nox_hub_%s.png" % suffix)

		_main.call("_show_scenario_select")
		await _capture("scenario_list_%s.png" % suffix)

		_show_first_mapped_scene()
		_main.call("_show_scenario_play")
		await _capture("investigation_%s.png" % suffix)

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup_save_files(SAVE_PATH)
	print(
		"Nox visual review captures: %d files, %s" % [
			_capture_count,
			"FAILED" if _failed else "OK"
		]
	)
	quit(1 if _failed else 0)


func _add_review_events() -> void:
	var log: Array = _app_state.scenario_session.get("event_log", [])
	log.append({"type": "scene"})
	log.append({"type": "add_clue"})
	log.append({"type": "damage_san"})
	log.append({"type": "add_status"})
	log.append({"type": "add_nox_affinity"})


func _show_first_mapped_scene() -> void:
	for scene_value in _app_state.current_scenario().get("scenes", []):
		if (
			scene_value is Dictionary
			and not str(scene_value.get("background_id", "")).is_empty()
		):
			_app_state.scenario_session.current_scene_id = str(
				scene_value.get("scene_id", "")
			)
			return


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


func _cleanup_save_files(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
