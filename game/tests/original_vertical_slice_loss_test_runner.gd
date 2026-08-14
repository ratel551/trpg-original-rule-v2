extends SceneTree

const Flow = preload("res://scripts/core/original_game_flow.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")

class FixedRandom:
	extends RefCounted
	func sample_1_to_100() -> int: return 1

var assertions := 0
var failures: Array[String] = []
var save_path := "user://tests/original_vertical_slice_loss_pid_%d.json" % OS.get_process_id()

func _init() -> void:
	var flow := Flow.new(SaveFacade.new(SafeStorage.new(save_path)))
	flow.new_game("久世 真琴")
	flow.register_created_investigator(make_investigator())
	flow.set_prologue("complete", true)
	flow.start_scenario("SCN_001", FixedRandom.new())
	flow.choose("choice_intro_manager")
	flow.choose("choice_manager_key", "persuasion")
	flow.choose("choice_manager_hallway")
	flow.choose("choice_hallway_enter")
	flow.choose("choice_living_climax")
	flow.choose("choice_climax_sit")
	var lost := flow.choose("choice_sync_vanish")
	expect(bool(lost.success) and bool(lost.lost), "loss ending resolves")
	expect(int(lost.ending_reward.fragments_granted) == 1, "loss reward exactly one")
	expect(flow.protagonist().active_investigator_id == null, "loss clears active investigator")
	expect(flow.protagonist().investigator_archive.size() == 1, "lost investigator archived")
	expect(str(flow.protagonist().investigator_archive[0].investigator_id) == "inv_lost", "correct investigator archived")
	expect(int(flow.protagonist().page_fragments) == 1, "loss fragments survive archive")
	print("Checkpoint K loss: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func make_investigator() -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "有馬 朔")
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
	return drafts.finalize(draft, "inv_lost", "2026-08-13T00:00:00Z").investigator

func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)
