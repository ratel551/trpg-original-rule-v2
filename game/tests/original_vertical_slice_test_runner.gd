extends SceneTree

const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")

class FixedRandom:
	extends RefCounted
	var values: Array[int]
	var calls := 0
	func _init(v: Array[int]): values = v.duplicate()
	func sample_1_to_100() -> int:
		calls += 1
		return values.pop_front() if not values.is_empty() else 1

var assertions := 0
var failures: Array[String] = []
var save_path := "user://tests/original_vertical_slice_pid_%d.json" % OS.get_process_id()


func _init() -> void:
	var flow := make_flow()
	var new_result := flow.new_game("久世 真琴")
	expect(bool(new_result.success), "new v2 game")
	expect(str(flow.protagonist().name) == "久世 真琴", "protagonist identity")
	expect(flow.active_investigator().is_empty(), "protagonist is not an investigator")
	expect(flow.protagonist().unlocked_scenarios == ["v2:SCN_001"], "starter scenario unlocked")
	expect(flow.prologue_stage() == "meeting" and not flow.prologue_completed(), "prologue begins")
	flow.set_motive("truth", "知らないままではいられない")
	flow.set_prologue("creation", false)
	expect(str(flow.protagonist().global_progress.investigator_motive) == "truth", "motive belongs to protagonist")

	var investigator := make_investigator("雨宮 澪", "inv_vertical")
	var registration := flow.register_created_investigator(investigator)
	expect(bool(registration.success), "v2 investigator registered")
	expect(str(flow.active_investigator().name) == "雨宮 澪", "investigator has distinct identity")
	expect(str(flow.protagonist().name) != str(flow.active_investigator().name), "protagonist and investigator not conflated")
	flow.set_prologue("complete", true)
	expect(flow.prologue_completed(), "prologue completes")
	var available := flow.available_scenarios()
	expect(available.size() == 1 and str(available[0].scenario_id) == "SCN_001", "only formal unlocked v2 scenario listed")

	var rng := FixedRandom.new([1, 1, 1, 1])
	var started := flow.start_scenario("SCN_001", rng)
	expect(bool(started.success), "SCN_001 v2 starts")
	expect(int(flow.runtime.session.schema_major) == 2, "v2 runtime session")
	expect(str(flow.runtime.current_scene().scene_id) == "scene_intro", "initial scene")
	expect(bool(flow.choose("choice_intro_manager").success), "navigate to manager")
	var key := flow.choose("choice_manager_key", "persuasion")
	expect(bool(key.success) and str(key.selected_skill_id) == "persuasion", "skill_any selection resolves")
	expect(str(key.roll.result) == "resonance", "new result vocabulary")
	expect(int(rng.calls) == 1, "one internal RNG call")
	expect(flow.runtime.session.resolved_checks.has("chk_manager_key"), "check result stored before save")

	var resumed := make_flow()
	var load_result := resumed.load_game()
	expect(bool(load_result.success) and bool(load_result.resumed), "active v2 scenario resumes")
	resumed.runtime.rule_runtime.random_source = FixedRandom.new([1, 1])
	expect(str(resumed.runtime.current_scene().scene_id) == "scene_manager", "resume current scene")
	expect(resumed.runtime.session.resolved_checks.has("chk_manager_key"), "resolved check survives reload")
	var repeat := resumed.choose("choice_manager_key", "deception")
	expect(not bool(repeat.success), "resolved selection cannot rerun")

	expect(bool(resumed.choose("choice_manager_hallway").success), "manager to hallway")
	expect(bool(resumed.choose("choice_hallway_enter").success), "key opens room")
	expect(bool(resumed.choose("choice_living_search").success), "search living room")
	expect(bool(resumed.choose("choice_living_closure").success), "understand closure")
	expect(bool(resumed.choose("choice_living_climax").success), "enter climax")
	var ending := resumed.choose("choice_climax_release")
	expect(bool(ending.success) and str(ending.ending_id) == "end_release", "complete resolution ending")
	expect(not bool(ending.lost), "survival ending")
	expect(int(ending.ending_reward.fragments_granted) == 4, "ending grants fragments")
	expect(int(resumed.protagonist().page_fragments) == 4, "protagonist owns fragments")
	expect(int(resumed.runtime.investigator.progression.unspent_growth_points) == 4, "investigator owns growth")
	expect(str(resumed.protagonist().active_investigator_id) == "inv_vertical", "survivor remains active")
	expect(resumed.saves.data.active_session.is_empty(), "completed session closed")
	resumed.return_to_hub()
	expect(str(resumed.active_investigator().name) == "雨宮 澪", "same investigator available at hub")

	var prologue_source := FileAccess.get_file_as_string("res://scripts/ui/screens/nox_prologue_screen.gd")
	expect("主人公名と探索者名は別々" in prologue_source, "prologue explains identity separation")
	expect("HP、SAN" not in prologue_source, "v2 registered prologue removes legacy resource wording")
	var controller_source := FileAccess.get_file_as_string("res://scripts/ui/app_controller.gd")
	expect("_present_original_check" in controller_source and "BoundaryRingCheckPanel" in controller_source, "actual UI uses boundary presentation")
	expect("OriginalInvestigationPresenter.build" in controller_source, "actual UI uses v2 investigation presenter")
	expect("_show_original_ending" in controller_source and "_finish_original_ending" in controller_source, "ending returns to hub")

	print("Checkpoint K: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func make_flow() -> Flow:
	return Flow.new(SaveFacade.new(SafeStorage.new(save_path)))


func make_investigator(name: String, investigator_id: String) -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, name)
	drafts.set_occupation(draft, "journalist")
	for i in range(5): drafts.increase_ability(draft, "body")
	for i in range(5): drafts.increase_ability(draft, "will")
	for i in range(2): drafts.increase_ability(draft, "sense")
	drafts.allocate_occupation_skill(draft, "investigation", 3)
	drafts.allocate_occupation_skill(draft, "observation", 3)
	drafts.allocate_occupation_skill(draft, "persuasion", 2)
	drafts.allocate_occupation_skill(draft, "psychology", 2)
	drafts.allocate_free_skill(draft, "listening", 2)
	drafts.allocate_free_skill(draft, "craft", 1)
	drafts.allocate_free_skill(draft, "intuition", 1)
	drafts.allocate_free_skill(draft, "evasion", 1)
	return drafts.finalize(draft, investigator_id, "2026-08-13T00:00:00Z").investigator


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)
