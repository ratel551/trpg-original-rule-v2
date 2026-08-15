extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/original_rule_v3_vertical_slice_2026-08-15"
const GameFlow = preload("res://scripts/v3/core/v3_game_flow.gd")
const SaveService = preload("res://scripts/v3/save/v3_save_service.gd")

var main: Control
var screen: V3GameScreen
var captures := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.call("_show_v3_mode")
	await process_frame
	screen = main._active_v3_screen
	screen.flow = GameFlow.new(SaveService.new("user://v3_capture_%d/save.json" % OS.get_process_id()))
	var fixtures := [
		["introduction", "01_nox_introduction_1600x900.png"],
		["ability_allocation", "02_ability_allocation_1600x900.png"],
		["diagnosis", "03_nox_diagnosis_1600x900.png"],
		["hub", "04_v3_hub_1600x900.png"],
		["journey", "05_journey_1600x900.png"],
		["normal_event", "06_normal_event_1600x900.png"],
		["ability_check", "07_ability_check_1600x900.png"],
		["battle", "08_battle_1600x900.png"],
		["treasure", "09_treasure_1600x900.png"],
		["library", "10_library_1600x900.png"],
		["town", "11_town_1600x900.png"],
		["boss", "12_boss_1600x900.png"],
		["death", "13_death_reconstruction_1600x900.png"]
	]
	for fixture in fixtures:
		screen.debug_show(str(fixture[0]))
		await capture(str(fixture[1]))
	print("Original Rule v3 captures: %d files, %s" % [captures, "FAILED" if failed else "OK"])
	quit(1 if failed else 0)

func capture(file_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png("%s/%s" % [OUTPUT_DIR, file_name])
	if error != OK:
		failed = true
		push_error("capture failed: %s" % file_name)
	else:
		captures += 1
