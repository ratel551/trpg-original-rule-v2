extends SceneTree

const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const Presenter = preload("res://scripts/ui/presenters/original_investigation_presenter.gd")
const InvestigationScreen = preload("res://scripts/ui/screens/nox_investigation_screen.gd")
const StatusSummary = preload("res://scripts/ui/components/nox_status_summary.gd")

var assertions := 0
var failures: Array[String] = []


func _init() -> void:
	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenarios_v2/SCN_001.json"))
	var investigator := make_investigator()
	var scene: Dictionary = scenario.scenes[1]
	var session := {"schema_major": 2, "scenario_inventory": [], "runtime_events": []}
	var detail := Presenter.build(scenario, scene, investigator, session, scene.choices, Presenter.MODE_DETAIL)
	expect(int(detail.schema_major) == 2, "v2 view model tagged")
	expect(str(detail.body) == str(scene.text), "v2 text mapped")
	expect(str(detail.location_name) == str(scene.title), "v2 location mapped")
	expect(str(detail.choices[0].label) == str(scene.choices[0].text), "v2 choice text mapped")
	expect(int(detail.choices[0].success_rate) == 79, "success estimate uses core calculator")
	expect(str(detail.choices[0].success_display) == "成功率 79%", "detail estimate")
	var immersive := Presenter.build(scenario, scene, investigator, session, scene.choices, Presenter.MODE_IMMERSIVE)
	expect(str(immersive.choices[0].success_display) == "有望", "immersive estimate")
	expect(Presenter.immersive_estimate(95) == "極めて有望", "top estimate wording")
	expect(Presenter.immersive_estimate(5) == "望みは薄い", "low estimate wording")

	var manager: Dictionary = scenario.scenes[2]
	var manager_model := Presenter.build(scenario, manager, investigator, session, manager.choices, Presenter.MODE_DETAIL)
	expect(str(manager_model.choices[0].check_type) == "skill_any", "skill_any advertised")
	expect(manager_model.choices[0].skill_candidates.size() == 2, "all OR skills listed")
	expect("技能選択" in str(manager_model.choices[0].success_display), "skill selection is clear")

	var screen := InvestigationScreen.new()
	root.add_child(screen)
	screen.setup(detail, {}, false, false)
	var v2_text := collect_text(screen)
	expect("生命力" in v2_text, "desktop v2 vitality visible")
	expect("集中力" in v2_text, "desktop v2 focus visible")
	expect("侵食" in v2_text, "desktop v2 erosion visible")
	expect(" HP " not in v2_text, "desktop v2 hides HP")
	expect(" SAN " not in v2_text, "desktop v2 hides SAN")
	expect(" MP " not in v2_text, "desktop v2 hides MP")
	expect("成功率 79%" in v2_text, "choice estimate rendered")

	var v2_status := StatusSummary.new()
	v2_status.setup(investigator, session, 0, 0, true)
	var status_text := collect_text(v2_status)
	expect("生命" in status_text and "集中" in status_text and "侵食" in status_text, "compact v2 status")
	expect("境界知識" not in status_text, "zero boundary knowledge omitted")
	investigator.derived.boundary_knowledge = 2
	var learned_status := StatusSummary.new()
	learned_status.setup(investigator, session, 0, 0, true)
	expect("境界知識" not in collect_text(learned_status), "compact HUD keeps boundary knowledge contextual")

	var legacy := StatusSummary.new()
	legacy.setup({"name":"旧探索者", "current_hp":8, "current_san":45, "current_mp":7, "derived_stats":{"max_hp":10,"max_san":60,"max_mp":10}}, {}, 0, 0, true)
	var legacy_text := collect_text(legacy)
	expect("HP" in legacy_text and "SAN" in legacy_text and "MP" in legacy_text, "legacy resources retained")
	expect("侵食" not in legacy_text, "legacy does not leak v2 resource")
	root.remove_child(screen)
	screen.free()
	v2_status.free()
	learned_status.free()
	legacy.free()

	print("Checkpoint G: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func make_investigator() -> Dictionary:
	var drafts = Drafts.new()
	var draft = drafts.create()
	drafts.set_name(draft, "雨宮 澪")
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
	return drafts.finalize(draft, "inv_g", "2026-08-13T00:00:00Z").investigator


func collect_text(node: Node) -> String:
	var parts: PackedStringArray = []
	if node is Label or node is Button:
		parts.append(str(node.text))
	for child in node.get_children():
		parts.append(collect_text(child))
	return "\n".join(parts)


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)
