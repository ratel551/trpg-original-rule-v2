extends SceneTree

const Config = preload("res://scripts/rules/v2/original_rule_config.gd")
const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const DrawService = preload("res://scripts/scenario/scenario_draw_service.gd")
const DrawPanel = preload("res://scripts/ui/components/scenario_draw_panel.gd")
const DrawGrimoire = preload("res://scripts/ui/components/scenario_draw_grimoire.gd")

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


func _init() -> void:
	var config := Config.new()
	expect(config.is_valid(), "draw config validates")
	var draw_config := config.scenario_draw_config()
	var total := 0
	for rarity in DrawService.RARITIES:
		total += int(draw_config.rarity_rates[rarity])
		expect(draw_config.duplicate_fragment_compensation.has(rarity), "compensation configured: %s" % rarity)
	expect(total == 100, "rarity rates total 100")
	expect(int(draw_config.page_cost) == 1, "one page per draw")

	var rng := FixedRandom.new([99, 50, 1, 1, 1, 1])
	var service := DrawService.new(config, null, rng)
	var eligible := service.eligible_entries()
	expect(eligible.size() == 1, "only one formal v2 scenario currently eligible")
	expect(str(eligible[0].scenario_id) == "SCN_002", "SCN_002 is eligible")
	expect(str(eligible[0].scenario_key) == "v2:SCN_002", "versioned unlock key")
	expect(str(eligible[0].rarity) == "R", "rarity is data-driven")
	expect("DEV_TEST_V2" not in JSON.stringify(eligible), "development fixture excluded")

	var insufficient := SaveV2Model.create_new("主人公", "draw_none")
	var rng_before := rng.calls
	var no_page := service.draw(insufficient, "draw_no_page")
	expect(str(no_page.error) == "insufficient_pages", "insufficient pages safe")
	expect(int(insufficient.protagonist.pages) == 0, "failed draw consumes nothing")
	expect(rng.calls == rng_before, "failed draw does not consume RNG")

	var save := SaveV2Model.create_new("主人公", "draw_new")
	save.protagonist.pages = 1
	var first := service.draw(save, "draw_first")
	expect(bool(first.success) and bool(first.applied), "draw succeeds")
	expect(str(first.scenario_id) == "SCN_002", "draw returns next scenario")
	expect(not bool(first.was_duplicate), "first unlock is new")
	expect(int(save.protagonist.pages) == 0, "one page consumed")
	expect(save.protagonist.unlocked_scenarios == ["v2:SCN_002"], "formal scenario unlocked")
	expect("DEV_TEST_V2" not in JSON.stringify(save.protagonist.unlocked_scenarios), "dev scenario never unlocked")
	var replay := service.draw(save, "draw_first")
	expect(bool(replay.duplicate_request), "same draw id is idempotent")
	expect(int(save.protagonist.pages) == 0, "idempotent replay consumes nothing")

	var duplicate_save := SaveV2Model.create_new("主人公", "draw_duplicate")
	duplicate_save.protagonist.pages = 1
	duplicate_save.protagonist.page_fragments = 9
	duplicate_save.protagonist.unlocked_scenarios = ["v2:SCN_002"]
	var duplicate := service.draw(duplicate_save, "draw_duplicate_1")
	expect(bool(duplicate.was_duplicate), "duplicate detected")
	expect(int(duplicate.fragment_compensation) == 3, "R duplicate compensation from config")
	expect(int(duplicate_save.protagonist.pages) == 1, "duplicate fragments auto-convert after page cost")
	expect(int(duplicate_save.protagonist.page_fragments) == 2, "duplicate conversion remainder")
	expect(duplicate_save.protagonist.unlocked_scenarios.size() == 1, "duplicate does not duplicate unlock")
	var duplicate_replay := service.draw(duplicate_save, "draw_duplicate_1")
	expect(bool(duplicate_replay.duplicate_request), "duplicate result receipt persists")
	expect(int(duplicate_save.protagonist.page_fragments) == 2, "duplicate compensation never repeats")

	var bad_pool := {"schema_major":2, "entries":[
		{"scenario_id":"DEV_TEST_V2", "schema_major":2, "rarity":"EX"},
		{"scenario_id":"SCN_MISSING", "schema_major":2, "rarity":"SSR"},
		{"scenario_id":"SCN_001", "schema_major":1, "rarity":"N"}
	]}
	var empty_service := DrawService.new(config, service.repository, FixedRandom.new([1]), bad_pool)
	expect(empty_service.eligible_entries().is_empty(), "dev, missing, and v1 pool entries rejected")
	var safe_save := SaveV2Model.create_new("主人公", "draw_safe")
	safe_save.protagonist.pages = 2
	var no_candidate := empty_service.draw(safe_save, "draw_safe_1")
	expect(str(no_candidate.error) == "no_eligible_scenarios", "candidate shortage reported")
	expect(int(safe_save.protagonist.pages) == 2, "candidate shortage does not spend")

	var panel := DrawPanel.new()
	panel.setup(0, 1)
	expect(panel.draw_button.disabled, "draw UI disables without pages")
	panel.setup(1, 0)
	expect(panel.draw_button.disabled, "draw UI disables without candidates")
	panel.setup(1, 1)
	expect(not panel.draw_button.disabled, "draw UI enables when safe")
	panel.show_result(first)
	expect("蒐集家の家" in panel.result_label.text and "記録を獲得" in panel.result_label.text, "minimal UI shows unlock")
	panel.show_result(duplicate)
	expect("既知の記録" in panel.result_label.text and "頁片3" in panel.result_label.text, "minimal UI shows duplicate compensation")
	panel.free()

	var grimoire := DrawGrimoire.new()
	get_root().add_child(grimoire)
	grimoire.setup()
	expect(grimoire.skip_button != null and grimoire.skip_button.visible, "grimoire presentation is skippable")
	grimoire.result = first
	grimoire._finish()
	expect("新しい記録" in grimoire.title_label.text and "蒐集家の家" in grimoire.title_label.text, "grimoire reveals event and title")
	expect("希少度：R" in grimoire.detail_label.text and "危険度" in grimoire.detail_label.text and "傾向" in grimoire.detail_label.text, "grimoire explains archive context")
	grimoire.free()
	var duplicate_grimoire := DrawGrimoire.new()
	get_root().add_child(duplicate_grimoire)
	duplicate_grimoire.setup()
	duplicate_grimoire.result = duplicate
	duplicate_grimoire._finish()
	expect("既知の記録だった" in duplicate_grimoire.title_label.text and "3片の頁片" in duplicate_grimoire.detail_label.text, "grimoire worldbuilding explains duplicate")
	duplicate_grimoire.free()

	print("Checkpoint M: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)
