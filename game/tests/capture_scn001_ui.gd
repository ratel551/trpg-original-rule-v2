extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var app_state: Node = root.get_node("AppState")
	var original_save_service: SaveService = app_state.save_service
	app_state.save_service = SaveService.new("user://tests/scn001_capture.json")
	app_state.new_game("画面確認")
	app_state.create_investigator("灯野 綴", 29, "investigator", {
		"STR": 10, "CON": 11, "POW": 12, "DEX": 11,
		"APP": 10, "SIZ": 10, "INT": 13, "EDU": 12
	})
	if not app_state.start_scenario("SCN_001"):
		push_error(app_state.last_message)
		quit(1)
		return
	app_state.dice.force_next_roll(1)
	app_state.choose("s_intro_c1")
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.call("_show_scenario_play")
	await process_frame
	await process_frame
	var image := root.get_texture().get_image()
	var result := image.save_png("res://docs/screenshots/scn001/play_entrance.png")
	main.queue_free()
	app_state.save_service = original_save_service
	_cleanup("user://tests/scn001_capture.json")
	quit(0 if result == OK else 1)

func _cleanup(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + suffix
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
