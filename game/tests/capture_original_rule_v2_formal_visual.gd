extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/original_rule_v2_formal_visual"
const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const Economy = preload("res://scripts/save/v2/page_economy_service.gd")

class FixedRandom:
	extends RefCounted
	func sample_1_to_100() -> int: return 23

var main: Control
var flow: Flow
var captures := 0
var failed := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for folder in ["checkpoint_01", "checkpoint_02", "checkpoint_03", "checkpoint_04", "checkpoint_05", "checkpoint_06/pc", "checkpoint_06/mobile"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/%s" % [OUTPUT_DIR, folder]))
	var app_state := root.get_node("AppState")
	flow = Flow.new(SaveFacade.new(SafeStorage.new("user://tests/formal_visual_%d.json" % OS.get_process_id())))
	app_state.original_flow = flow
	app_state.use_original_v2 = true
	flow.new_game("久遠 真澄")
	flow.register_created_investigator(make_investigator())
	flow.set_prologue("complete", true)
	Economy.new().grant_fragments(flow.saves.data, 20, "formal_visual_reference")
	flow.draw_scenario("formal_visual_draw")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame

	await checkpoint_components()
	await pair("hub", func(): main.call("_show_original_home"), "checkpoint_02")
	await pair("scenario_list", func(): main.call("_show_original_scenario_select"), "checkpoint_06")
	await pair("grimoire", func(): main.call("_show_original_grimoire"), "checkpoint_05")

	flow.start_scenario("SCN_002", FixedRandom.new())
	await pair("investigation", func(): main.call("_show_original_scenario_play"), "checkpoint_03")
	flow.choose("choice_intro_enter")
	await skill_any_pair()
	await boundary_pair()

	await investigator_pairs()
	await return_reward_pair()
	print("Formal visual captures: %d files, %s" % [captures, "FAILED" if failed else "OK"])
	quit(1 if failed else 0)


func checkpoint_components() -> void:
	for layout in _layouts():
		await set_size(layout.size)
		main.call("_clear_screen")
		main.call("_activate_archive_backdrop", 0.36)
		var host: VBoxContainer = main._screen
		var heading := SectionHeading.new(); heading.setup("DESIGN SYSTEM / 共通意匠", "調査記録の構成要素"); host.add_child(heading)
		var body := UIFactory.label("古い調査事務所、乾いた紙、細い真鍮線。\n情報は箱ではなく、余白と罫線で静かに分かれる。", &"ArchiveBody"); host.add_child(body)
		host.add_child(BrassDivider.new())
		var status := StatusInline.new(); status.setup(flow.active_investigator()); host.add_child(status)
		var resource := ResourceCounter.new(); resource.setup("頁片", "7 / 10", "あと3片で頁を復元"); host.add_child(resource)
		var row := ArchiveListRow.new(); row.setup("空室の灯", "危険度 低　／　帰還記録あり", func() -> void: pass, true); host.add_child(row)
		var choice := TextChoice.new(); choice.setup(1, "封じられた扉を調べる", func() -> void: pass); host.add_child(choice)
		var parchment := ParchmentPanel.new(); parchment.custom_minimum_size.y = 120
		var note := UIFactory.label("ARCHIVE NOTE\n境界の向こうにあるものを、こちら側の尺度だけで測らないこと。", &"ArchiveBody")
		note.modulate = UIPalette.PARCHMENT_INK; parchment.add_child(note); host.add_child(parchment)
		await capture_many(["checkpoint_01/theme_components_%s.png" % layout.suffix])


func pair(base_name: String, show_screen: Callable, checkpoint: String) -> void:
	for layout in _layouts():
		await set_size(layout.size)
		show_screen.call()
		await create_timer(0.45).timeout
		await capture_many([
			"%s/%s_%s.png" % [checkpoint, base_name, layout.suffix],
			"checkpoint_06/%s/%s_%s.png" % [layout.folder, base_name, layout.suffix]
		])


func skill_any_pair() -> void:
	for layout in _layouts():
		await set_size(layout.size)
		main.call("_show_original_scenario_play")
		main.call("_resolve_original_choice", "choice_foyer_catalog")
		await process_frame
		await capture_many([
			"checkpoint_03/skill_any_%s.png" % layout.suffix,
			"checkpoint_06/%s/skill_any_%s.png" % [layout.folder, layout.suffix]
		])
		if is_instance_valid(main._active_skill_overlay):
			main._active_skill_overlay.queue_free()
			main._active_skill_overlay = null
		await process_frame
		main._input_locked = false


func boundary_pair() -> void:
	for layout in _layouts():
		await set_size(layout.size)
		main.call("_show_original_scenario_play")
		var overlay := ColorRect.new()
		overlay.color = UIPalette.ARCHIVE_INK
		overlay.color.a = 0.92
		overlay.z_index = 180
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		main.add_child(overlay)
		var center := CenterContainer.new(); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); overlay.add_child(center)
		var panel := BoundaryRingCheckPanel.new()
		panel.setup({
			"schema_major": 2, "check_id": "chk_formal_visual", "final_success_rate": 74,
			"random_value": 23, "result": "resonance", "automatic": false,
			"modifiers": {"ability": 36, "skill": 33, "relic": 5, "relic_label": "欠番の索引片"}
		}, BoundaryRingCheckPanel.MODE_SKIP)
		panel.settle_immediately()
		center.add_child(panel)
		await capture_many([
			"checkpoint_03/boundary_%s.png" % layout.suffix,
			"checkpoint_06/%s/boundary_%s.png" % [layout.folder, layout.suffix]
		])
		overlay.queue_free()
		await process_frame


func investigator_pairs() -> void:
	var investigator := flow.active_investigator()
	for layout in _layouts():
		await set_size(layout.size)
		investigator.progression.unspent_growth_points = 0
		investigator.progression.growth_eligible_skill_ids = []
		main.call("_show_original_investigator_status")
		await capture_many([
			"checkpoint_04/investigator_%s.png" % layout.suffix,
			"checkpoint_06/%s/investigator_%s.png" % [layout.folder, layout.suffix]
		])
		investigator.progression.unspent_growth_points = 4
		investigator.progression.growth_eligible_skill_ids = ["observation", "investigation"]
		main.call("_show_original_investigator_status")
		await process_frame
		if layout.folder == "mobile":
			main._root_scroll.scroll_vertical = 620
			await process_frame
		await capture_many([
			"checkpoint_04/growth_%s.png" % layout.suffix,
			"checkpoint_06/%s/growth_%s.png" % [layout.folder, layout.suffix]
		])


func return_reward_pair() -> void:
	main._original_last_ending_result = {
		"lost": false,
		"ending": {
			"title": "灯を残して",
			"text": "扉の向こうに残る気配を知りながら、探索者は事務所へ帰還した。",
			"effects": [{"type": "add_growth_points", "amount": 3}]
		},
		"ending_reward": {
			"fragments_before": 7, "page_fragments": 10,
			"pages_before": 0, "pages": 1, "pages_gained": 0
		},
		"relic_reward": {"applied": false, "duplicate": false}
	}
	for layout in _layouts():
		await set_size(layout.size)
		main.call("_show_original_ending")
		await create_timer(1.0).timeout
		await capture_many(["checkpoint_06/%s/return_reward_%s.png" % [layout.folder, layout.suffix]])


func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_age(draft, 27)
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	return drafts.finalize(draft, "inv_formal_visual", "2026-08-14T00:00:00Z").investigator


func _layouts() -> Array[Dictionary]:
	return [
		{"size": Vector2i(1600, 900), "suffix": "1600x900", "folder": "pc"},
		{"size": Vector2i(1280, 720), "suffix": "1280x720", "folder": "pc"},
		{"size": Vector2i(430, 932), "suffix": "430x932", "folder": "mobile"}
	]


func set_size(value: Vector2i) -> void:
	root.content_scale_size = value
	root.size = value
	await process_frame
	await process_frame


func capture_many(relative_paths: Array[String]) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	for relative_path in relative_paths:
		var error := image.save_png("%s/%s" % [OUTPUT_DIR, relative_path])
		if error != OK:
			failed = true
			push_error("capture failed: %s" % relative_path)
		else:
			captures += 1
