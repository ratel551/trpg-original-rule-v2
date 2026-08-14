extends SceneTree

const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const EndingRewards = preload("res://scripts/scenario/scenario_ending_reward_service.gd")

class FixedRandom:
	extends RefCounted
	func sample_1_to_100() -> int:
		return 1

var assertions := 0
var failures: Array[String] = []
var save_path := "user://tests/original_vertical_slice_final_qa_pid_%d.json" % OS.get_process_id()


func _init() -> void:
	var flow := make_flow()
	expect(bool(flow.new_game("QA Protagonist").get("success", false)), "new game succeeds")
	expect(bool(flow.register_created_investigator(make_investigator()).get("success", false)), "investigator registration succeeds")
	flow.set_prologue("complete", true)
	expect(bool(flow.start_scenario("SCN_001", FixedRandom.new()).get("success", false)), "formal v2 scenario starts")

	for step in [
		["choice_intro_manager", ""],
		["choice_manager_key", "persuasion"],
		["choice_manager_hallway", ""],
		["choice_hallway_enter", ""],
		["choice_living_search", ""],
		["choice_living_closure", ""],
		["choice_living_climax", ""],
	]:
		var result := flow.choose(str(step[0]), str(step[1]))
		expect(bool(result.get("success", false)), "pre-ending step succeeds: %s" % step[0])

	expect(str(flow.runtime.current_scene().get("scene_id", "")) == "scene_climax", "save reaches ending boundary")
	expect(str(flow.saves.data.get("active_session", {}).get("session_state", "")) == "ACTIVE", "pre-ending session is persisted as active")
	var check_count: int = flow.runtime.session.get("resolved_checks", {}).size()
	var choice_count: int = flow.runtime.session.get("resolved_choices", {}).size()

	var resumed := make_flow()
	var load_result := resumed.load_game()
	expect(bool(load_result.get("success", false)) and bool(load_result.get("resumed", false)), "ending-boundary save resumes")
	expect(str(resumed.runtime.current_scene().get("scene_id", "")) == "scene_climax", "reload preserves ending boundary scene")
	expect(resumed.runtime.session.get("resolved_checks", {}).size() == check_count, "reload does not rerun resolved checks")
	expect(resumed.runtime.session.get("resolved_choices", {}).size() == choice_count, "reload does not rerun resolved choices")

	var ending_result := resumed.choose("choice_climax_release")
	expect(bool(ending_result.get("success", false)), "ending resolves after reload")
	expect(str(ending_result.get("ending_id", "")) == "end_release", "expected ending resolves")
	expect(int(ending_result.get("ending_reward", {}).get("fragments_granted", -1)) == 4, "ending grants four fragments once")
	expect(int(resumed.protagonist().get("page_fragments", -1)) == 4, "fragment balance saved")
	expect(resumed.saves.data.get("active_session", {}).is_empty(), "completed active session closes")
	expect(resumed.saves.data.get("scenario_history", {}).has("v2:SCN_001"), "v2 scenario history is namespaced")

	var after_ending := make_flow()
	var after_load := after_ending.load_game()
	expect(bool(after_load.get("success", false)) and not bool(after_load.get("resumed", true)), "completed game reloads without replaying session")
	expect(int(after_ending.protagonist().get("page_fragments", -1)) == 4, "reward survives post-ending reload")

	var ending := find_ending(resumed.current_scenario, "end_release")
	var duplicate_receipt := EndingRewards.new().apply_ending_reward(after_ending.saves.data, resumed.current_scenario, ending, {})
	expect(bool(duplicate_receipt.get("success", false)) and not bool(duplicate_receipt.get("applied", true)), "duplicate ending reward is idempotent")
	expect(int(after_ending.protagonist().get("page_fragments", -1)) == 4, "duplicate receipt cannot increase balance")

	print("Checkpoint L final QA: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func make_flow() -> Flow:
	return Flow.new(SaveFacade.new(SafeStorage.new(save_path)))


func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "QA Investigator")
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
	return drafts.finalize(draft, "inv_final_qa", "2026-08-13T00:00:00Z").investigator


func find_ending(scenario: Dictionary, ending_id: String) -> Dictionary:
	for value in scenario.get("endings", []):
		if value is Dictionary and str(value.get("ending_id", "")) == ending_id:
			return value
	return {}


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)
