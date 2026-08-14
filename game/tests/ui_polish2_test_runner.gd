extends SceneTree

const SkillOverlay = preload("res://scripts/ui/components/original_skill_selection_overlay.gd")
const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const InvestigationScreen = preload("res://scripts/ui/screens/nox_investigation_screen.gd")
const BoundaryPanel = preload("res://scripts/ui/components/boundary_ring_check_panel.gd")
const DrawGrimoire = preload("res://scripts/ui/components/scenario_draw_grimoire.gd")
const RewardPanel = preload("res://scripts/ui/components/original_return_reward_panel.gd")
const PageRestore = preload("res://scripts/ui/components/page_restoration_overlay.gd")
const GrowthPanel = preload("res://scripts/ui/components/original_growth_panel.gd")
const VisualResolver = preload("res://scripts/ui/presenters/visual_asset_resolver.gd")
const Typography = preload("res://scripts/ui/theme/formal_typography.gd")

var assertions := 0
var failures: Array[String] = []


func _init() -> void:
	_test_skill_overlay()
	_test_mobile_first_view()
	_test_boundary()
	_test_draw_and_rewards()
	_test_growth_and_backgrounds()
	_test_text_safe_areas()
	print("UI Polish 2: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _test_skill_overlay() -> void:
	var drafts := Drafts.new()
	var overlay := SkillOverlay.new()
	root.add_child(overlay)
	overlay.setup([
		{"skill_id":"investigation", "skill_level":3, "final_success_rate":74},
		{"skill_id":"psychology", "skill_level":1, "final_success_rate":53}
	], drafts.skill_catalog, true)
	expect(not has_type(overlay, "AcceptDialog"), "skill_any has no AcceptDialog")
	expect(has_named(overlay, "TranslucentSkillList"), "skill_any uses translucent list")
	expect(find_text(overlay, "調査") and find_text(overlay, "74%"), "skill options readable")
	overlay.free()


func _test_mobile_first_view() -> void:
	var drafts := Drafts.new()
	var draft := drafts.create()
	drafts.set_name(draft, "雨宮 澪")
	drafts.set_occupation(draft, "journalist")
	drafts.apply_recommended_build(draft)
	var investigator: Dictionary = drafts.finalize(draft, "inv_ui2", "2026-08-14T00:00:00Z").investigator
	var screen := InvestigationScreen.new()
	root.add_child(screen)
	screen.setup({
		"schema_major":2, "scenario_title":"空室の灯", "location_name":"三階廊下",
		"body":"灯りの下に、濡れた足跡が続いている。", "npc_name":"", "investigator":investigator,
		"session":{}, "clues":[], "items":[], "objective":"次の行動を選ぶ",
		"choices":[{"choice_id":"a","label":"扉越しに耳を澄ます"},{"choice_id":"b","label":"足跡を追う"},{"choice_id":"c","label":"管理人室へ戻る"}],
		"reveal_story_immediately":true
	}, {}, true, false)
	var text := collect_text(screen)
	expect("三階廊下" in text and "濡れた足跡" in text, "mobile location and body visible")
	expect("生命 " in text and "集中 " in text and "侵食 " in text, "mobile compact resource line")
	expect(count_type(screen, "NoxMeter") == 0, "mobile HUD has no resource meters")
	screen.free()


func _test_boundary() -> void:
	var panel := BoundaryPanel.new()
	panel.setup({"final_success_rate":74,"random_value":23,"result":"resonance","automatic":false})
	expect(panel.custom_minimum_size.x >= 470, "desktop boundary enlarged")
	expect(panel.ring.custom_minimum_size.x >= 390, "boundary ring enlarged")
	expect(BoundaryPanel.duration_for({"result":"connection","automatic":false}, "normal") >= 0.55, "normal tempo retained")
	expect(BoundaryPanel.duration_for({"result":"resonance","automatic":false}, "normal") >= 0.85, "resonance beat retained")
	panel.free()


func _test_draw_and_rewards() -> void:
	var grimoire := DrawGrimoire.new()
	root.add_child(grimoire)
	grimoire.setup()
	expect(grimoire.custom_minimum_size.x >= 680, "desktop grimoire enlarged")
	grimoire.result = {"success":true,"was_duplicate":false,"title":"蒐集家の家","rarity":"R","danger":"中","tendency":"調査 / 記録 / 遺物"}
	grimoire._finish()
	expect("新しい記録" in grimoire.title_label.text and "蒐集家の家" in grimoire.title_label.text, "draw result hierarchy")
	grimoire.free()
	var reward := RewardPanel.new()
	root.add_child(reward)
	reward.setup({
		"lost": false,
		"ending_reward": {"fragments_before":6,"page_fragments":0,"fragments_granted":4,"pages_before":0,"pages":1,"pages_gained":1},
		"relic_reward": {},
		"ending_effect_events": [{"type":"modify_boundary_knowledge","applied":true,"before":1,"after":2}]
	}, 4, false)
	reward.settle_immediately()
	expect(find_text(reward, "GROWTH POINTS") and find_text(reward, "+4"), "return growth reward")
	expect(find_text(reward, "6 → 0") and find_text(reward, "COMPLETED PAGES"), "return page restoration")
	expect(find_text(reward, "GROWTH POINTS") and find_text(reward, "PAGE FRAGMENTS"), "desktop reward keeps growth and fragment rows")
	expect(find_text(reward, "COMPLETED PAGES") and find_text(reward, "RELIC / 遺物"), "desktop reward keeps page and relic rows")
	expect(find_text(reward, "SPECIAL REWARD") and find_text(reward, "境界知識 +1"), "desktop reward exposes existing special reward event")
	reward.free()
	var zero_reward := RewardPanel.new()
	root.add_child(zero_reward)
	zero_reward.setup({"lost":false,"ending_reward":{},"relic_reward":{}}, 0, false)
	zero_reward.settle_immediately()
	expect(find_text(zero_reward, "GROWTH POINTS") and find_text(zero_reward, "+0"), "zero reward preserves desktop structure")
	expect(find_text(zero_reward, "なし"), "zero relic and special reward are explicit")
	zero_reward.free()
	var page := PageRestore.new()
	root.add_child(page)
	page.setup(1)
	expect(find_text(page, "頁を復元した"), "page restore presentation")
	page.free()


func _test_growth_and_backgrounds() -> void:
	var drafts := Drafts.new()
	var draft := drafts.create(); drafts.set_name(draft,"雨宮 澪"); drafts.set_occupation(draft,"journalist"); drafts.apply_recommended_build(draft)
	var investigator: Dictionary = drafts.finalize(draft,"inv_g","2026-08-14T00:00:00Z").investigator
	investigator.progression.unspent_growth_points = 5
	investigator.progression.growth_eligible_skill_ids = ["investigation"]
	var growth := GrowthPanel.new(); root.add_child(growth); growth.setup(investigator)
	expect(find_text(growth, "調査") and find_text(growth, "成長"), "growth skill is visually actionable")
	growth.free()
	var resolver := VisualResolver.new()
	var manager := resolver.resolve("SCN_001", {"scene_id":"scene_manager","background_id":"loc_manager"})
	var hallway := resolver.resolve("SCN_001", {"scene_id":"scene_hallway","background_id":"loc_hallway_3f"})
	expect(str(manager.background_image) != str(hallway.background_image), "background_id resolves distinct locations")


func _test_text_safe_areas() -> void:
	for rule_id in [
		&"navigation", &"choice", &"archive_row", &"story_body",
		&"stat_row", &"skill_row", &"grimoire_action",
		&"scenario_title", &"item_name", &"status_label", &"resource_label"
	]:
		var definition := Typography.rule(rule_id, false)
		var safe: Vector4 = definition.get("safe", Vector4.ZERO)
		expect(not definition.is_empty(), "%s text rule exists" % rule_id)
		expect(safe.x > 0.0 and safe.y > 0.0 and safe.z > 0.0 and safe.w > 0.0, "%s safe area is positive" % rule_id)
	expect(int(Typography.rule(&"navigation").get("min", 0)) >= 18, "navigation shrink floor is readable")
	expect(int(Typography.rule(&"choice").get("lines", 0)) == 2, "choice is capped to two lines")
	expect(int(Typography.rule(&"scenario_title").get("lines", 0)) == 2, "scenario title is capped to two lines")
	expect(int(Typography.rule(&"story_body").get("lines", -1)) == 0, "story body retains variable height")


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)

func collect_text(node: Node) -> String:
	var result := ""
	if node is Label or node is Button or node is RichTextLabel: result += str(node.text) + "\n"
	for child in node.get_children(): result += collect_text(child)
	return result

func find_text(node: Node, fragment: String) -> bool: return fragment in collect_text(node)
func has_named(node: Node, value: String) -> bool:
	if node.name == value: return true
	for child in node.get_children():
		if has_named(child, value): return true
	return false
func has_type(node: Node, type_name: String) -> bool:
	if node.get_class() == type_name: return true
	for child in node.get_children():
		if has_type(child, type_name): return true
	return false
func count_type(node: Node, type_name: String) -> int:
	var total := 1 if node.get_class() == type_name or (type_name == "NoxMeter" and node is NoxMeter) else 0
	for child in node.get_children(): total += count_type(child, type_name)
	return total
