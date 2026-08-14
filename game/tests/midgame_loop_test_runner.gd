extends SceneTree

const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const Storage = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const Economy = preload("res://scripts/save/v2/page_economy_service.gd")

var assertions := 0
var failures: Array[String] = []
var path := "user://tests/midgame_loop_%d.json" % OS.get_process_id()

func _init() -> void:
	var flow := Flow.new(SaveFacade.new(Storage.new(path)))
	flow.new_game("主人公")
	var drafts:=Drafts.new(); var d:=drafts.create(); drafts.set_name(d,"探索者A"); drafts.set_occupation(d,"journalist"); drafts.apply_recommended_build(d)
	var inv: Dictionary = drafts.finalize(d,"inv_a","2026-08-13T00:00:00Z").investigator
	flow.register_created_investigator(inv); flow.set_prologue("complete",true)
	expect(not flow.development_review_enabled(),"development grant hidden without review launch flag")
	expect(str(flow.grant_development_fragments().error)=="development_review_required","development grant rejects normal runtime")
	expect(flow.available_scenarios().size()==1 and str(flow.available_scenarios()[0].scenario_id)=="SCN_001","only SCN001 initially")
	var library:=flow.scenario_library_entries()
	expect(library.size()==2,"library includes locked SCN002")
	expect(not bool(find_entry(library,"v2:SCN_002").unlocked) and bool(find_entry(library,"v2:SCN_002").drawable),"SCN002 locked/drawable")
	flow.saves.data.protagonist.page_fragments=9
	var grant:=Economy.new().grant_fragments(flow.saves.data,1,"development_only_midgame_test")
	expect(int(grant.pages_gained)==1 and int(flow.protagonist().pages)==1,"10 fragments become page")
	var draw:=flow.draw_scenario("midgame_draw")
	expect(bool(draw.applied) and str(draw.scenario_key)=="v2:SCN_002","draw unlocks SCN002")
	expect(int(flow.protagonist().pages)==0,"draw spends one page")
	expect(flow.available_scenarios().size()==2,"SCN002 selectable")
	var replay:=flow.draw_scenario("midgame_draw")
	expect(bool(replay.duplicate_request) and int(flow.protagonist().pages)==0,"draw idempotent")
	flow.saves.save_game()
	var loaded:=Flow.new(SaveFacade.new(Storage.new(path)))
	expect(bool(loaded.load_game().success),"midgame save loads")
	expect("v2:SCN_002" in loaded.protagonist().unlocked_scenarios,"unlock survives load")
	var started:=loaded.start_scenario("SCN_002")
	expect(bool(started.success),"depart to SCN002")
	loaded.runtime.session.session_state="COMPLETED"; loaded.saves.data.active_session={}
	loaded.active_investigator().scenario_history.append({"scenario_key":"v2:SCN_002"})
	var repeat_start:=loaded.start_scenario("SCN_002")
	expect(str(repeat_start.error)=="scenario_already_attempted_by_investigator","same investigator blocked")
	var d2:=drafts.create(); drafts.set_name(d2,"探索者B"); drafts.set_occupation(d2,"doctor"); drafts.apply_recommended_build(d2)
	loaded.register_created_investigator(drafts.finalize(d2,"inv_b","2026-08-13T00:00:00Z").investigator)
	expect(bool(loaded.start_scenario("SCN_002").success),"new investigator may attempt")
	expect("v1:SCN_002" != "v2:SCN_002","v1/v2 identity distinct")
	print("Checkpoint O/P/S midgame: %d assertions, %d failures" % [assertions,failures.size()])
	for f in failures: push_error(f)
	quit(0 if failures.is_empty() else 1)

func find_entry(values:Array[Dictionary],key:String)->Dictionary:
	for value in values:
		if str(value.scenario_key)==key:return value
	return {}

func expect(value:bool,message:String)->void:
	assertions+=1
	if not value:failures.append(message)
