extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/production_finish"
const SAVE_PATH := "user://tests/production_finish_capture.json"

var _app_state: Node
var _main: Control
var _original_save_service: SaveService
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	_app_state = root.get_node("AppState")
	_original_save_service = _app_state.save_service
	_cleanup()
	_app_state.save_service = SaveService.new(SAVE_PATH)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	_new_investigator("仕上げ確認 探索者")
	_main.call("_show_home")
	await process_frame
	await process_frame
	await _capture("01_first_tutorial_1600x900.png")
	root.content_scale_size = Vector2i(430, 932)
	root.size = Vector2i(430, 932)
	await process_frame
	await _capture("02_first_tutorial_430x932.png")
	var tutorial: Variant = _main.get("_tutorial_overlay")
	if is_instance_valid(tutorial):
		tutorial.call("_finish")
	await process_frame

	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	_new_investigator("空室確認 探索者")
	_app_state.player_account.global_progress.tutorial_completed = true
	if not _app_state.start_scenario("SCN_001"):
		_fail("SCN_001 could not start")
	else:
		_app_state.scenario_session.current_scene_id = "s_manager"
		_main.call("_show_scenario_play")
		await _capture("03_scn001_manager.png")

	_new_investigator("蒐集確認 探索者")
	_app_state.player_account.global_progress.tutorial_completed = true
	if not _app_state.start_scenario("SCN_002"):
		_fail("SCN_002 could not start")
	else:
		_main.call("_show_scenario_play")
		await _capture("04_scn002_gate_multiple_npcs.png")

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup()
	print("Production finish captures: %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)


func _new_investigator(investigator_name: String) -> void:
	_app_state.new_game("production finish capture")
	_app_state.create_investigator(investigator_name, 30, "investigator", {
		"STR": 10, "CON": 10, "POW": 12, "DEX": 10,
		"APP": 10, "SIZ": 10, "INT": 12, "EDU": 12
	})


func _capture(file_name: String) -> void:
	var story_panel: Variant = _main.get("_active_story_panel")
	if is_instance_valid(story_panel) and story_panel.has_method("reveal_all"):
		story_panel.call("reveal_all")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(
		"%s/%s" % [OUTPUT_DIR, file_name]
	)
	if result != OK:
		_fail("capture failed: %s" % file_name)


func _fail(message: String) -> void:
	_failed = true
	push_error(message)


func _cleanup() -> void:
	var absolute := ProjectSettings.globalize_path(SAVE_PATH)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
