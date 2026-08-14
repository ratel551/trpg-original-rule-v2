extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/original_rule_v2_vertical_slice"
const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")

var main: Control
var app_state: Node
var captures := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	app_state = root.get_node("AppState")
	var path := "user://tests/capture_original_v2_pid_%d.json" % OS.get_process_id()
	app_state.original_flow = Flow.new(SaveFacade.new(SafeStorage.new(path)))
	app_state.use_original_v2 = true
	app_state.original_flow.new_game("久遠 真澄")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	await set_size(Vector2i(1600, 900))
	main.call("_show_original_investigator_creation")
	await capture("pc_investigator_creation_1600x900.png")
	await set_size(Vector2i(430, 932))
	main.call("_show_original_investigator_creation")
	await capture("mobile_investigator_creation_430x932.png")

	app_state.original_flow.register_created_investigator(make_investigator())
	app_state.original_flow.set_prologue("complete", true)
	await set_size(Vector2i(1600, 900))
	main.call("_show_original_home")
	await capture("pc_nox_hub_1600x900.png")
	await set_size(Vector2i(430, 932))
	main.call("_show_original_home")
	await capture("mobile_nox_hub_430x932.png")

	app_state.original_flow.start_scenario("SCN_001")
	await set_size(Vector2i(1600, 900))
	main.call("_show_original_scenario_play")
	await capture("pc_investigation_1600x900.png")
	await set_size(Vector2i(430, 932))
	main.call("_show_original_scenario_play")
	await capture("mobile_investigation_430x932.png")

	await set_size(Vector2i(1600, 900))
	show_boundary_fixture()
	await capture("pc_boundary_ring_1600x900.png")
	await set_size(Vector2i(430, 932))
	show_boundary_fixture()
	await capture("mobile_boundary_ring_430x932.png")

	print("Original Rule v2 captures: %d files, %s" % [captures, "FAILED" if failed else "OK"])
	quit(1 if failed else 0)

func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_age(draft, 27)
	drafts.set_occupation(draft, "journalist")
	for i in range(5):
		drafts.increase_ability(draft, "body")
	for i in range(5):
		drafts.increase_ability(draft, "will")
	for i in range(2):
		drafts.increase_ability(draft, "sense")
	drafts.allocate_occupation_skill(draft, "investigation", 3)
	drafts.allocate_occupation_skill(draft, "observation", 3)
	drafts.allocate_occupation_skill(draft, "persuasion", 2)
	drafts.allocate_occupation_skill(draft, "psychology", 2)
	drafts.allocate_free_skill(draft, "listening", 2)
	drafts.allocate_free_skill(draft, "craft", 1)
	drafts.allocate_free_skill(draft, "intuition", 1)
	drafts.allocate_free_skill(draft, "evasion", 1)
	return drafts.finalize(draft, "inv_capture_v2", "2026-08-13T00:00:00Z").investigator

func show_boundary_fixture() -> void:
	main.call("_clear_screen")
	main.call("_activate_archive_backdrop", 0.38)
	main.call("_heading", "境界判定", "確定済みの観測値を円環上へ投影します。")
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.custom_minimum_size.y = 520
	var panel := BoundaryRingCheckPanel.new()
	panel.setup({
		"schema_major": 2,
		"check_id": "chk_capture",
		"final_success_rate": 68,
		"random_value": 67,
		"result": "connection",
		"is_critical_margin": true,
		"automatic": false,
	}, BoundaryRingCheckPanel.MODE_SKIP)
	panel.settle_immediately()
	center.add_child(panel)
	main._screen.add_child(center)

func set_size(value: Vector2i) -> void:
	root.content_scale_size = value
	root.size = value
	await process_frame
	await process_frame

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
