extends SceneTree

const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const Economy = preload("res://scripts/save/v2/page_economy_service.gd")

class FixedRandom:
	extends RefCounted
	func sample_1_to_100() -> int: return 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var flow := Flow.new()
	flow.new_game("Midgame Review")
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_age(draft, 27)
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	flow.register_created_investigator(drafts.finalize(draft, "inv_windows_relic", "2026-08-14T00:00:00Z").investigator)
	flow.set_prologue("complete", true)
	Economy.new().grant_fragments(flow.saves.data, 10, "development_midgame_review_page")
	flow.draw_scenario("windows_midgame_draw")
	flow.start_scenario("SCN_002", FixedRandom.new())
	var choices := [
		["choice_intro_enter", ""], ["choice_foyer_gallery", ""],
		["choice_gallery_corridor", ""], ["choice_corridor_index", ""],
		["choice_index_resolution", ""], ["choice_resolution_release", ""]
	]
	var result: Dictionary = {}
	for value in choices:
		result = flow.choose(str(value[0]), str(value[1]))
		if not bool(result.get("success", false)):
			push_error("route failed at %s: %s" % [value[0], result])
			quit(1)
			return
	var saved := flow.saves.save_game()
	print("Prepared relic save: ending=%s relic=%s saved=%s" % [
		result.get("ending_id", ""), result.get("relic_reward", {}).get("relic_id", ""), saved.get("success", false)
	])
	quit(0 if bool(saved.get("success", false)) else 1)
