extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/nox_prologue_review"
const SAVE_PATH := "user://tests/nox_prologue_capture.json"

var _app_state: Node
var _main: Control
var _original_save_service: SaveService
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	_app_state = root.get_node("AppState")
	_original_save_service = _app_state.save_service
	_cleanup()
	_app_state.save_service = SaveService.new(SAVE_PATH)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	await _set_size(Vector2i(1600, 900))
	_app_state.new_game("雨宮 朔")
	_main.call("_show_nox_prologue", false)
	await process_frame
	await _capture("01_invitation_1600x900.png")
	var prologue := _find_prologue(_main)
	if prologue != null:
		prologue.call("_next")
		prologue.call("_next")
	await _capture("02_why_investigator_1600x900.png")

	_app_state.create_investigator("雨宮 朔", 27, "investigator", {
		"STR": 10, "CON": 11, "POW": 12, "DEX": 11,
		"APP": 10, "SIZ": 10, "INT": 13, "EDU": 12
	})
	_main.call("_set_prologue_progress", "registered", false)
	_main.call("_show_nox_prologue", true)
	await process_frame
	prologue = _find_prologue(_main)
	if prologue != null:
		prologue.call("_next")
	await _capture("03_motive_1600x900.png")

	await _set_size(Vector2i(430, 932))
	_main.call("_show_nox_prologue", false)
	await process_frame
	prologue = _find_prologue(_main)
	if prologue != null:
		prologue.call("_next")
		prologue.call("_next")
	await _capture("04_why_investigator_430x932.png")

	await _set_size(Vector2i(1600, 900))
	_app_state.investigator["attempted_scenarios"] = ["SCN_001"]
	_app_state.player_account["completed_scenarios"] = ["SCN_001"]
	_app_state.player_account["global_progress"]["tutorial_completed"] = true
	_app_state.player_account["global_progress"]["prologue_completed"] = true
	_main.call("_show_home")
	await process_frame
	await _capture("05_first_return_1600x900.png")

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup()
	print("Nox prologue captures: %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)


func _set_size(size_value: Vector2i) -> void:
	root.content_scale_size = size_value
	root.size = size_value
	await process_frame
	await process_frame


func _capture(file_name: String) -> void:
	await create_timer(0.35).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(
		"%s/%s" % [OUTPUT_DIR, file_name]
	)
	if result != OK:
		_failed = true
		push_error("Screenshot failed: %s" % file_name)


func _find_prologue(node: Node) -> NoxPrologueScreen:
	if node is NoxPrologueScreen:
		return node as NoxPrologueScreen
	for child in node.get_children():
		var found := _find_prologue(child)
		if found != null:
			return found
	return null


func _cleanup() -> void:
	var absolute := ProjectSettings.globalize_path(SAVE_PATH)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + str(suffix)
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
