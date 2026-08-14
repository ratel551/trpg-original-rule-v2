extends SceneTree

const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const Economy = preload("res://scripts/save/v2/page_economy_service.gd")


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
	flow.register_created_investigator(drafts.finalize(draft, "inv_windows_midgame", "2026-08-14T00:00:00Z").investigator)
	flow.set_prologue("complete", true)
	# Represents SCN_001's normal four-fragment reward plus the development-only
	# review supplement allowed by Checkpoint O.  Conversion is still performed
	# by the production economy service.
	Economy.new().grant_fragments(flow.saves.data, 4, "v2:SCN_001:end_release")
	Economy.new().grant_fragments(flow.saves.data, 6, "development_midgame_review_supplement")
	var saved := flow.saves.save_game()
	print("Prepared Windows review save: success=%s pages=%d fragments=%d" % [
		bool(saved.get("success", false)), flow.protagonist().get("pages", -1), flow.protagonist().get("page_fragments", -1)
	])
	quit(0 if bool(saved.get("success", false)) else 1)
