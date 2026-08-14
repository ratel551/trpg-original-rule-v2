extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/ui_asset_implementation_review_2026-08-15"
const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const Economy = preload("res://scripts/save/v2/page_economy_service.gd")

class FixedRandom:
	extends RefCounted
	func sample_1_to_100() -> int: return 1

var main: Control
var app_state: Node
var flow: Flow
var captures := 0
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR + "/pc"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR + "/mobile"))
	app_state = root.get_node("AppState")
	var path := "user://tests/current_ui_catalog_%d.json" % OS.get_process_id()
	flow = Flow.new(SaveFacade.new(SafeStorage.new(path)))
	app_state.original_flow = flow
	app_state.use_original_v2 = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	await pair("01_title", func(): main.call("_show_title"))
	await pair("02_player_name", func(): main.call("_show_player_creation"))

	flow.new_game("久遠 真澄")
	await pair("03_nox_prologue", func(): main.call("_show_original_nox_prologue", false))
	await pair("04_investigator_creation", func(): main.call("_show_original_investigator_creation"))

	flow.register_created_investigator(make_investigator())
	flow.set_prologue("complete", true)
	Economy.new().grant_fragments(flow.saves.data, 10, "capture_current_ui_page")
	flow.saves.save_game()
	await pair("05_nox_hub", func(): main.call("_show_original_home"))
	await pair("06_grimoire", func(): main.call("_show_original_grimoire"))

	var draw_result: Dictionary = flow.draw_scenario("capture_current_ui_draw")
	# The reveal tween lasts 2.33 seconds. Capture after `_finish()` has populated
	# the title, detail, and metadata, but before the overlay closes at 3.18 seconds.
	await pair_async("07_grimoire_result", func(): main.call("_present_scenario_draw", draw_result), 2.55)
	await pair("08_scenario_library", func(): main.call("_show_original_scenario_select"))

	flow.start_scenario("SCN_002", FixedRandom.new())
	await pair("09_scn002_investigation", func(): main.call("_show_original_scenario_play"))
	flow.choose("choice_intro_enter")
	await capture_skill_dialog_pair()
	await capture_boundary_pair()

	var ending_result: Dictionary = {}
	for choice_id in [
		"choice_foyer_gallery", "choice_gallery_corridor", "choice_corridor_index",
		"choice_index_resolution", "choice_resolution_release"
	]:
		ending_result = flow.choose(choice_id)
	main._original_last_ending_result = ending_result.duplicate(true)
	await pair("12_ending_reward", func(): main.call("_show_original_ending"))
	flow.return_to_hub()
	main._original_last_ending_result = {}
	flow.equip_relic("relic_missing_index")
	await pair("13_investigator_relic", func(): main.call("_show_original_investigator_status"))
	await pair("14_settings", func(): main.call("_show_settings", Callable(main, "_show_original_home")))

	print("Current UI catalog: %d files, %s" % [captures, "FAILED" if failed else "OK"])
	quit(1 if failed else 0)


func pair(base_name: String, show_screen: Callable) -> void:
	await set_size(Vector2i(1600, 900))
	show_screen.call()
	await capture("pc/%s_1600x900.png" % base_name)
	await set_size(Vector2i(430, 932))
	show_screen.call()
	await capture("mobile/%s_430x932.png" % base_name)


func pair_async(base_name: String, show_screen: Callable, wait_seconds: float) -> void:
	await set_size(Vector2i(1600, 900))
	show_screen.call()
	await create_timer(wait_seconds).timeout
	await capture("pc/%s_1600x900.png" % base_name)
	await create_timer(1.0).timeout
	await set_size(Vector2i(430, 932))
	show_screen.call()
	await create_timer(wait_seconds).timeout
	await capture("mobile/%s_430x932.png" % base_name)
	await create_timer(1.0).timeout


func capture_skill_dialog_pair() -> void:
	for layout in [
		{"size": Vector2i(1600, 900), "path": "pc/10_skill_any_selection_1600x900.png"},
		{"size": Vector2i(430, 932), "path": "mobile/10_skill_any_selection_430x932.png"}
	]:
		await set_size(layout.size)
		main.call("_show_original_scenario_play")
		main.call("_resolve_original_choice", "choice_foyer_catalog")
		await process_frame
		await capture(layout.path)
		for child in main.get_children():
			if child is AcceptDialog:
				child.queue_free()
		await process_frame
		main._input_locked = false


func capture_boundary_pair() -> void:
	for layout in [
		{"size": Vector2i(1600, 900), "path": "pc/11_boundary_check_1600x900.png"},
		{"size": Vector2i(430, 932), "path": "mobile/11_boundary_check_430x932.png"}
	]:
		await set_size(layout.size)
		main.call("_show_original_scenario_play")
		var overlay := ColorRect.new()
		overlay.color = UIPalette.NOX_INK
		overlay.color.a = 0.9
		overlay.z_index = 100
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		main.add_child(overlay)
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.add_child(center)
		var panel := BoundaryRingCheckPanel.new()
		panel.setup({
			"schema_major": 2, "check_id": "chk_ui_catalog",
			"final_success_rate": 74, "random_value": 23,
			"result": "resonance", "automatic": false,
			"modifiers": {"ability": 36, "skill": 33, "relic": 5, "relic_label": "欠番の索引片"}
		}, BoundaryRingCheckPanel.MODE_SKIP)
		panel.settle_immediately()
		center.add_child(panel)
		await capture(layout.path)
		overlay.queue_free()
		await process_frame


func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_age(draft, 27)
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	return drafts.finalize(draft, "inv_current_ui_catalog", "2026-08-14T00:00:00Z").investigator


func set_size(value: Vector2i) -> void:
	root.content_scale_size = value
	root.size = value
	await process_frame
	await process_frame


func capture(relative_path: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var error := image.save_png("%s/%s" % [OUTPUT_DIR, relative_path])
	if error != OK:
		failed = true
		push_error("capture failed: %s" % relative_path)
	else:
		captures += 1
