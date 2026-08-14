extends SceneTree

const BoundaryPanel = preload("res://scripts/ui/components/boundary_ring_check_panel.gd")
const CreationScreen = preload("res://scripts/ui/screens/original_investigator_creation_screen.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const FeedbackOverlay = preload("res://scripts/ui/components/original_feedback_overlay.gd")
const Flow = preload("res://scripts/core/original_game_flow.gd")
const GrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const GrowthPanel = preload("res://scripts/ui/components/original_growth_panel.gd")
const PageEconomy = preload("res://scripts/save/v2/page_economy_service.gd")
const PagePanel = preload("res://scripts/ui/components/original_page_panel.gd")
const Presenter = preload("res://scripts/ui/presenters/original_investigation_presenter.gd")
const SaveFacade = preload("res://scripts/save/v2/save_v2_facade.gd")
const SafeStorage = preload("res://scripts/save/v2/safe_save_v2_service.gd")

class FixedRandom:
	extends RefCounted
	var value := 1
	func _init(v: int = 1): value = v
	func sample_1_to_100() -> int: return value

var assertions := 0
var failures: Array[String] = []
var save_path := "user://tests/polish1_%d.json" % OS.get_process_id()


func _init() -> void:
	test_revisit_once_and_save()
	test_recommended_builds()
	test_growth_and_pages()
	test_ui_contracts()
	print("Polish 1: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func test_revisit_once_and_save() -> void:
	var flow := make_flow()
	expect(bool(flow.new_game("Polish").success), "new game")
	expect(bool(flow.register_created_investigator(make_investigator()).success), "register")
	expect(bool(flow.start_scenario("SCN_001", FixedRandom.new()).success), "start")
	expect(bool(flow.choose("choice_intro_manager").success), "manager")
	expect(bool(flow.choose("choice_manager_hallway").success), "first hallway")
	expect(int(flow.runtime.investigator.derived.erosion) == 2, "first hallway +2")
	expect(bool(flow.runtime.session.applied_once_effects.has("once_hallway_boundary_exposure")), "once key recorded")
	expect(bool(flow.choose("choice_hallway_neighbor").success), "neighbor")
	expect(bool(flow.choose("choice_neighbor_return").success), "return hallway")
	expect(int(flow.runtime.investigator.derived.erosion) == 2, "second hallway +0")
	var resumed := make_flow()
	expect(bool(resumed.load_game().success), "load")
	expect(str(resumed.runtime.current_scene().scene_id) == "scene_hallway", "resumed hallway")
	expect(int(resumed.runtime.investigator.derived.erosion) == 2, "load no rerun")
	expect(bool(resumed.choose("choice_hallway_entrance").success), "return entrance")
	expect(bool(resumed.choose("choice_entrance_hallway").success), "third hallway")
	expect(int(resumed.runtime.investigator.derived.erosion) == 2, "third hallway +0")
	var fresh := Flow.new(SaveFacade.new(SafeStorage.new("user://tests/polish1_fresh_%d.json" % OS.get_process_id())))
	expect(bool(fresh.new_game("Fresh").success), "fresh new game")
	expect(bool(fresh.register_created_investigator(make_investigator("fresh_inv")).success), "fresh register")
	expect(bool(fresh.start_scenario("SCN_001", FixedRandom.new()).success), "fresh start")
	fresh.choose("choice_intro_manager")
	fresh.choose("choice_manager_hallway")
	expect(int(fresh.runtime.investigator.derived.erosion) == 2, "new session first exposure")


func test_recommended_builds() -> void:
	var drafts := Drafts.new()
	expect(drafts.occupation_catalog.occupations.size() == 12, "twelve occupations")
	for occupation in drafts.occupation_catalog.occupations:
		var draft := drafts.create()
		drafts.set_name(draft, "推奨 %s" % occupation.id)
		drafts.set_occupation(draft, str(occupation.id))
		var result := drafts.apply_recommended_build(draft)
		expect(bool(result.applied), "recommended applies: %s" % occupation.id)
		expect(drafts.ability_points_remaining(draft) == 0, "ability complete: %s" % occupation.id)
		expect(drafts.occupation_points_remaining(draft) == 0, "occupation complete: %s" % occupation.id)
		expect(drafts.free_points_remaining(draft) == 0, "free complete: %s" % occupation.id)
		expect(drafts.can_finalize(draft), "recommended validates: %s" % occupation.id)
		var first_skill := str(occupation.recommended_free_skill_allocations.keys()[0])
		expect(bool(drafts.deallocate_free_skill(draft, first_skill).applied), "recommended remains editable: %s" % occupation.id)
		expect(not drafts.can_finalize(draft), "manual edit updates validation: %s" % occupation.id)


func test_growth_and_pages() -> void:
	var investigator := make_investigator("growth_inv")
	investigator.progression.unspent_growth_points = 11
	investigator.progression.growth_eligible_skill_ids = ["observation"]
	var eligibility := GrowthCore.completed_scenario_eligibility(investigator)
	expect(GrowthCore.can_grow(Drafts.new().config, investigator, eligibility, "observation"), "used skill eligible")
	expect(not GrowthCore.can_grow(Drafts.new().config, investigator, eligibility, "persuasion"), "unused skill excluded")
	var before := int(investigator.skills.observation.level)
	var grown := GrowthCore.spend_for_skill(Drafts.new().config, investigator, eligibility, "observation")
	expect(bool(grown.applied), "growth applied")
	expect(int(investigator.skills.observation.level) == before + 1, "level increased")
	expect(int(grown.cost) == Drafts.new().config.growth_cost(before), "correct growth cost")
	investigator.skills.observation.level = 5
	investigator.skills.observation.growth_levels = 2
	investigator.skills.observation.occupation_points = 3
	investigator.skills.observation.free_points = 0
	expect(not GrowthCore.can_grow(Drafts.new().config, investigator, eligibility, "observation"), "level five cap")
	var save := {"save_version":2,"protagonist":{"page_fragments":9,"pages":0,"global_progress":{}}}
	var receipt := PageEconomy.new().grant_fragments(save, 1, "polish_page")
	expect(int(receipt.pages_gained) == 1, "ten fragments to page")
	expect(int(save.protagonist.page_fragments) == 0, "fragment remainder")
	expect(int(save.protagonist.pages) == 1, "page balance")
	var replay := PageEconomy.new().grant_fragments(save, 1, "polish_page")
	expect(not bool(replay.applied), "reward no double grant")


func test_ui_contracts() -> void:
	var investigator := make_investigator("ui_inv")
	investigator.progression.unspent_growth_points = 3
	investigator.progression.growth_eligible_skill_ids = ["observation"]
	var growth := GrowthPanel.new()
	root.add_child(growth)
	growth.setup(investigator)
	var growth_text := collect_text(growth)
	expect("未使用成長点　3" in growth_text, "growth points shown")
	expect("観察" in growth_text and "成功率補正 +8%" in growth_text, "growth details shown")
	var pages := PagePanel.new()
	root.add_child(pages)
	pages.setup(2, 0, 1)
	var page_text := collect_text(pages)
	expect("頁片 2 / 10" in page_text, "2/10 shown")
	expect("10片集まると1頁" in page_text, "conversion explained")
	expect("1頁で新しい記録" in page_text, "page purpose explained")
	expect(pages.draw_button.disabled, "zero page draw disabled")
	pages.setup(0, 1, 1)
	expect(not pages.draw_button.disabled, "one page draw enabled")
	var feedback := FeedbackOverlay.new()
	root.add_child(feedback)
	feedback.setup("侵食 +2", "境界が近づく。　侵食 14 / 100", "erosion")
	expect("侵食 +2" in collect_text(feedback), "erosion notification")
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenarios_v2/SCN_001.json"))
	var manager: Dictionary = scenario.scenes[2]
	var model := Presenter.build(scenario, manager, investigator, {}, manager.choices, Presenter.MODE_DETAIL)
	expect(model.choices[0].skill_candidates.size() == 2, "skill any candidates")
	for candidate in model.choices[0].skill_candidates:
		expect(candidate.has("final_success_rate"), "skill candidate rate")
		expect(candidate.get("modifiers", {}) is Dictionary and not candidate.modifiers.is_empty(), "skill candidate breakdown")
	var normal := {"result":"connection","automatic":false,"is_critical_margin":false}
	var critical := normal.duplicate(true); critical.is_critical_margin = true
	var resonance := normal.duplicate(true); resonance.result = "resonance"
	var erosion := normal.duplicate(true); erosion.result = "erosion"
	expect(BoundaryPanel.duration_for(normal, BoundaryPanel.MODE_NORMAL) >= 0.55 and BoundaryPanel.duration_for(normal, BoundaryPanel.MODE_NORMAL) <= 0.70, "normal timing")
	expect(BoundaryPanel.duration_for(critical, BoundaryPanel.MODE_NORMAL) > BoundaryPanel.duration_for(normal, BoundaryPanel.MODE_NORMAL), "critical pause")
	expect(BoundaryPanel.duration_for(resonance, BoundaryPanel.MODE_NORMAL) >= 0.85 and BoundaryPanel.duration_for(resonance, BoundaryPanel.MODE_NORMAL) <= 1.0, "resonance timing")
	expect(BoundaryPanel.duration_for(erosion, BoundaryPanel.MODE_NORMAL) >= 0.85 and BoundaryPanel.duration_for(erosion, BoundaryPanel.MODE_NORMAL) <= 1.0, "erosion timing")
	var app_source := FileAccess.get_file_as_string("res://scripts/ui/app_controller.gd")
	expect("_show_dialog(BoundaryRingCheckPanel.outcome_text" not in app_source, "normal result modal removed")
	expect("OriginalFeedbackOverlay" in app_source, "inline feedback wired")
	growth.queue_free(); pages.queue_free(); feedback.queue_free()


func make_flow() -> Flow:
	return Flow.new(SaveFacade.new(SafeStorage.new(save_path)))


func make_investigator(id: String = "polish_inv") -> Dictionary:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	return drafts.finalize(draft, id, "2026-08-13T00:00:00Z").investigator


func collect_text(node: Node) -> String:
	var parts: PackedStringArray = []
	if node is Label or node is Button: parts.append(str(node.text))
	for child in node.get_children(): parts.append(collect_text(child))
	return "\n".join(parts)


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)
