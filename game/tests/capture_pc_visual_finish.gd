extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/pc_visual_finish_2026-08-15/after"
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	root.content_scale_size = Vector2i(1600, 900)
	root.size = Vector2i(1600, 900)
	app_state = root.get_node("AppState")
	var save_path := "user://tests/pc_visual_finish_%d.json" % OS.get_process_id()
	flow = Flow.new(SaveFacade.new(SafeStorage.new(save_path)))
	app_state.original_flow = flow
	app_state.use_original_v2 = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	flow.new_game("久遠 真澄")
	flow.register_created_investigator(make_investigator())
	flow.set_prologue("complete", true)
	flow.saves.save_game()
	main.call("_show_original_home")
	await capture("01_hub_1600x900.png")

	main.call("_show_original_investigator_status")
	await capture("02_investigator_1600x900.png")

	Economy.new().grant_fragments(flow.saves.data, 10, "pc_visual_finish_page")
	var draw_result: Dictionary = flow.draw_scenario("pc_visual_finish_draw")
	if not bool(draw_result.get("success", false)):
		failed = true
		push_error("draw failed: %s" % draw_result)
	var start_result: Dictionary = flow.start_scenario("SCN_002", FixedRandom.new())
	if not bool(start_result.get("success", false)):
		failed = true
		push_error("start failed: %s" % start_result)
	var intro_result: Dictionary = flow.choose("choice_intro_enter")
	if not bool(intro_result.get("success", false)):
		failed = true
		push_error("intro failed: %s" % intro_result)
	var checked: Dictionary = flow.choose("choice_foyer_catalog", "investigation")
	if not bool(checked.get("success", false)):
		failed = true
		push_error("check failed: %s" % checked)
	main.call("_show_original_scenario_play")
	await capture_boundary(checked.get("roll", {}))

	var ending_result: Dictionary = {}
	for choice_id in [
		"choice_foyer_gallery", "choice_gallery_corridor", "choice_corridor_index",
		"choice_index_resolution", "choice_resolution_release"
	]:
		ending_result = flow.choose(choice_id)
		if not bool(ending_result.get("success", false)):
			failed = true
			push_error("route failed at %s: %s" % [choice_id, ending_result])
			break
	main._original_last_ending_result = ending_result.duplicate(true)
	main.call("_show_original_ending")
	await create_timer(0.75).timeout
	await capture("04_return_reward_1600x900.png")

	flow.return_to_hub()
	main._original_last_ending_result = {}
	flow.equip_relic("relic_missing_index")
	main.call("_show_original_investigator_status")
	await capture("05_growth_1600x900.png")

	print("PC visual finish: %d files, %s" % [captures, "FAILED" if failed else "OK"])
	quit(1 if failed else 0)


func capture_boundary(check_result: Dictionary) -> void:
	var payload := check_result.duplicate(true)
	if payload.is_empty():
		payload = {
			"schema_major": 2, "check_id": "chk_pc_visual_finish",
			"final_success_rate": 74, "random_value": 23,
			"result": "resonance", "automatic": false
		}
	var overlay := ColorRect.new()
	overlay.color = Color(UIPalette.NOX_INK, 0.86)
	overlay.z_index = 100
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := BoundaryRingCheckPanel.new()
	panel.setup(payload, BoundaryRingCheckPanel.MODE_SKIP)
	panel.settle_immediately()
	center.add_child(panel)
	await capture("03_boundary_1600x900.png")
	overlay.queue_free()
	await process_frame


func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_age(draft, 27)
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	return drafts.finalize(draft, "inv_pc_visual_finish", "2026-08-15T00:00:00Z").investigator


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
