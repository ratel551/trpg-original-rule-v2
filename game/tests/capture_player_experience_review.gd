extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/player_experience_review"
const SAVE_PATH := "user://tests/player_experience_review.json"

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

	_main.call("_show_title")
	await _capture("01_title.png")

	_new_investigator("体験確認・灯", 12)
	_main.call("_show_scenario_detail", "SCN_001")
	await _capture("02_scn001_preparation.png")
	if not _app_state.start_scenario("SCN_001", [], ["item_bandage"]):
		_fail("SCN_001 could not start")
	else:
		_play([
			["s_intro_c2", 0],
			["action_s_manager_k1_o1", 1],
			["s_manager_c2", 1],
			["s_hallway_3f_c2", 1],
			["s_room_living_c1", 0]
		])
		_app_state.acknowledge_pending_rolls()
		_main.call("_show_scenario_play")
		await _capture("03_scn001_dark_kitchen.png")
		var hp_before := int(_app_state.investigator.get("current_hp", 0))
		var injury: Dictionary = _app_state.choose("action_s_room_kitchen_k2")
		if injury.has("error") or int(_app_state.investigator.current_hp) != hp_before - 1:
			_fail("SCN_001 kitchen injury was not a playable HP-1 route")
		_main.call("_show_scenario_play")
		await _capture("04_scn001_injury_followup.png")

	_new_investigator("体験確認・目録", 12)
	if not _app_state.start_scenario("SCN_002"):
		_fail("SCN_002 could not start")
	else:
		_play([
			["s_intro_c1", 0],
			["s_foyer_c1", 1],
			["s_gallery_c2", 1],
			["s_impossible_corridor_c1", 0],
			["s_index_room_c1", 0],
			["s_resolution_c5", 0]
		])
		_app_state.acknowledge_pending_rolls()
		_main.call("_show_scenario_play")
		await _capture("05_scn002_lost_warning.png")
		_app_state.choose("s_lost_warning_c2")
		_main.call("_show_scenario_play")
		await _capture("06_scn002_lost_confirm.png")
		_app_state.choose("s_lost_confirm_c2")
		_main.call("_show_ending")
		await _capture("07_scn002_lost_result.png")

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup()
	print("Player experience review captures: %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)


func _new_investigator(name: String, pow_value: int) -> void:
	_app_state.new_game("player experience review")
	_app_state.create_investigator(name, 30, "investigator", {
		"STR": 10, "CON": 10, "POW": pow_value, "DEX": 10,
		"APP": 10, "SIZ": 10, "INT": 12, "EDU": 12
	})


func _play(route: Array) -> void:
	for step_value in route:
		var step: Array = step_value
		if int(step[1]) > 0:
			_app_state.dice.force_next_roll(int(step[1]))
		var result: Dictionary = _app_state.choose(str(step[0]))
		if result.has("error"):
			_fail("route failed at %s: %s" % [step[0], result.error])
			return


func _capture(file_name: String) -> void:
	if is_instance_valid(_main):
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
