extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/original_rule_v2_midgame"
const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const Economy = preload("res://scripts/save/v2/page_economy_service.gd")
const Relics = preload("res://scripts/rules/v2/original_relic_service.gd")

var main: Control
var app_state: Node
var captures := 0
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	app_state = root.get_node("AppState")
	var path := "user://tests/capture_midgame_pid_%d.json" % OS.get_process_id()
	app_state.original_flow = Flow.new(SaveFacade.new(SafeStorage.new(path)))
	app_state.use_original_v2 = true
	var flow = app_state.original_flow
	flow.new_game("久遠 真澄")
	flow.register_created_investigator(make_investigator())
	flow.set_prologue("complete", true)
	# Reproduce the formal 10-fragment conversion, then obtain SCN_002 through
	# the real draw service.  The capture harness never writes the user save.
	flow.saves.data.protagonist.page_fragments = 6
	Economy.new().grant_fragments(flow.saves.data, 4, "capture_scn001_reward")
	var draw_result: Dictionary = flow.draw_scenario("capture_midgame_draw")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	await set_size(Vector2i(1600, 900))
	main.call("_show_original_home")
	await capture("pc_hub_after_page_1600x900.png")
	main.call("_present_scenario_draw", draw_result)
	await create_timer(2.2).timeout
	await capture("pc_grimoire_result_1600x900.png")
	await create_timer(1.0).timeout
	main.call("_show_original_scenario_select")
	await capture("pc_scenario_library_1600x900.png")

	await set_size(Vector2i(430, 932))
	main.call("_show_original_scenario_select")
	await capture("mobile_scenario_library_430x932.png")
	var mobile_result: Dictionary = draw_result.duplicate(true)
	main.call("_present_scenario_draw", mobile_result)
	await create_timer(2.2).timeout
	await capture("mobile_grimoire_result_430x932.png")
	await create_timer(1.0).timeout

	flow.start_scenario("SCN_002")
	await set_size(Vector2i(1600, 900))
	main.call("_show_original_scenario_play")
	await capture("pc_scn002_departure_1600x900.png")
	await set_size(Vector2i(430, 932))
	main.call("_show_original_scenario_play")
	await capture("mobile_scn002_departure_430x932.png")

	var scenario: Dictionary = flow.current_scenario
	var relic_definition: Dictionary = {}
	for item_value in scenario.get("items", []):
		if item_value is Dictionary and str(item_value.get("item_type", "")) == "relic":
			relic_definition = item_value.duplicate(true)
			break
	relic_definition["source_scenario"] = "SCN_002"
	Relics.acquire(flow.active_investigator(), relic_definition, "capture_relic", "2026-08-13T00:00:00Z")
	flow.equip_relic(str(relic_definition.get("id", "")))
	await set_size(Vector2i(1600, 900))
	main.call("_show_original_investigator_status")
	await capture("pc_relic_equipped_1600x900.png")
	await set_size(Vector2i(430, 932))
	main.call("_show_original_investigator_status")
	await capture("mobile_relic_equipped_430x932.png")

	print("Midgame loop captures: %d files, %s" % [captures, "FAILED" if failed else "OK"])
	quit(1 if failed else 0)


func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_age(draft, 27)
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	return drafts.finalize(draft, "inv_midgame_capture", "2026-08-13T00:00:00Z").investigator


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
