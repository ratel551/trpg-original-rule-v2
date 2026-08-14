extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/scn003_integration"
const SAVE_PATH := "user://tests/scn003_capture.json"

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

	_new_investigator()
	_main.call("_show_scenario_select")
	await _capture("01_scenario_list.png")
	if not _app_state.start_scenario("SCN_003"):
		_fail("SCN_003 could not start")
	else:
		_main.call("_show_scenario_play")
		await _advance_to_dialogue_page()
		await _capture("02_harbor_intro.png")
		_main.call("_present_roll", {
			"skill": "聞き耳", "target": 55, "roll": 38,
			"rank": DiceService.SUCCESS, "check_type": "skill"
		})
		await process_frame
		await _capture("07_dice_overlay.png")
		var dice_panel: Variant = _main.get("_active_dice_panel")
		if is_instance_valid(dice_panel):
			dice_panel.set("_skip_requested", true)
		await create_timer(0.9).timeout
		await _show_scene("s_miwa_house", "03_kaito.png")
		await _show_scene("s_belfry", "04_makihara.png")
		_app_state.scenario_session.flags["f_combat_phase"] = 0
		_app_state.scenario_session.flags["f_escape_ready"] = true
		_app_state.scenario_session.flags["f_kaito_fights"] = true
		_app_state.scenario_session.temporary_items.append("item_harpoon")
		await _show_scene("s_combat", "05_crossing_vessel.png")
		root.content_scale_size = Vector2i(430, 932)
		root.size = Vector2i(430, 932)
		_main.call("_show_scenario_play")
		await process_frame
		await _capture("06_combat_mobile.png")

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup()
	print("SCN_003 captures: %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)


func _new_investigator() -> void:
	_app_state.new_game("SCN_003 capture")
	_app_state.player_account.global_progress.tutorial_completed = true
	_app_state.create_investigator("凪の鐘 確認探索者", 30, "investigator", {
		"STR": 13, "CON": 11, "POW": 12, "DEX": 13,
		"APP": 10, "SIZ": 11, "INT": 12, "EDU": 12
	})


func _show_scene(scene_id: String, file_name: String) -> void:
	_app_state.scenario_session.current_scene_id = scene_id
	_main.call("_show_scenario_play")
	await _advance_to_dialogue_page()
	await _capture(file_name)


func _advance_to_dialogue_page() -> void:
	await create_timer(0.4).timeout
	var story_panel: Variant = _main.get("_active_story_panel")
	if not is_instance_valid(story_panel):
		return
	story_panel.call("reveal_all")
	if story_panel.call("has_unread_pages"):
		story_panel.call("advance_page")
		story_panel.call("reveal_all")


func _capture(file_name: String) -> void:
	# Scene content fades in for presentation; capture its settled state.
	await create_timer(0.4).timeout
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
