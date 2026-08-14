extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/nox_portrait_review"

var _main: Control
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(OUTPUT_DIR)
	)
	var app_state := root.get_node("AppState")
	app_state.new_game("ノクス立ち絵レビュー")
	app_state.create_investigator(
		"立ち絵確認 探索者",
		30,
		"investigator",
		{
			"STR": 10, "CON": 10, "POW": 12, "DEX": 11,
			"APP": 10, "SIZ": 10, "INT": 13, "EDU": 12
		}
	)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	for size_value in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(430, 932)]:
		await _set_size(size_value)
		var suffix := "%dx%d" % [size_value.x, size_value.y]
		_main.call("_show_home")
		await _capture("nox_hub_%s.png" % suffix)
		_main.call("_show_scenario_select")
		await _capture("scenario_list_%s.png" % suffix)
		_show_combat_dialogue(size_value.x < int(UIPalette.BREAKPOINT_MOBILE))
		await _capture("nox_combat_dialogue_%s.png" % suffix)
	_main.queue_free()
	print("Nox portrait review: %s" % ("FAILED" if _failed else "OK"))
	quit(1 if _failed else 0)


func _set_size(size_value: Vector2i) -> void:
	root.content_scale_size = size_value
	root.size = size_value
	await process_frame
	await process_frame


func _capture(file_name: String) -> void:
	await create_timer(0.26).timeout
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("%s/%s" % [OUTPUT_DIR, file_name])
	if result != OK:
		_failed = true
		push_error("Screenshot failed: %s" % file_name)


func _show_combat_dialogue(mobile: bool) -> void:
	_main.call("_clear_screen")
	_main.call("_activate_nox_backdrop", "", 0.34)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main._screen.add_child(spacer)
	var margins := MarginContainer.new()
	if not mobile:
		margins.add_theme_constant_override("margin_left", 260)
		margins.add_theme_constant_override("margin_right", 260)
	var dialogue := NoxDialoguePanel.new()
	dialogue.setup(
		"ノクス",
		"「それ以上は近づくな。今度は、ぼくが頁を閉じる」",
		"戦闘状態では1枚目の立ち絵へ自動的に切り替わります。",
		NoxPortrait.Mode.COMBAT,
		mobile
	)
	margins.add_child(dialogue)
	_main._screen.add_child(margins)
