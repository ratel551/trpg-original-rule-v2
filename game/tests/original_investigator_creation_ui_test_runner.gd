extends SceneTree
const Screen = preload("res://scripts/ui/screens/original_investigator_creation_screen.gd")
var assertions := 0
var failures := []

func _init():
	var s = Screen.new()
	root.add_child(s)
	s.setup(null, {}, "久世 真琴", false)
	verify(s.stage_count() == 7, "seven stages")
	verify(s.protagonist_name != str(s.draft.name), "protagonist and investigator are distinct")
	verify(s.set_basic_info("雨宮 澪", 27), "basic info accepted")
	verify(s.next_stage(), "occupation stage")
	verify(s.draft_service.occupation_catalog.occupations.size() == 12, "occupation master used")
	verify(s.select_occupation("doctor"), "occupation selected")
	verify(s.next_stage(), "ability stage")
	verify(s.draft_service.ability_points_remaining(s.draft) == 12, "ability remainder")
	for id in ["body", "will"]:
		for i in range(5): s.change_ability(id, 1)
	for i in range(2): s.change_ability("sense", 1)
	verify(int(s.draft.abilities.body) == 8, "ability cap eight")
	verify(s.draft_service.ability_points_remaining(s.draft) == 0, "ability pool exhausted")
	verify(s.next_stage(), "occupation skill stage")
	var allowed = s.visible_skill_ids("occupation")
	verify("medicine" in allowed and "shooting" not in allowed, "occupation filters skills")
	verify(s.skill_display_line("medicine") == "医療　／　知性", "ability relation shown")
	for id in ["medicine", "academics"]:
		for i in range(4): s.change_skill(id, "occupation", 1)
	for i in range(2): s.change_skill("psychology", "occupation", 1)
	verify(s.draft_service.occupation_points_remaining(s.draft) == 0, "occupation pool exhausted")
	verify(not s.change_skill("medicine", "occupation", 1), "skill cap enforced")
	verify(s.next_stage(), "free skill stage")
	verify(s.visible_skill_ids("free").size() == 21, "all free skills")
	for i in range(4): s.change_skill("observation", "free", 1)
	s.change_skill("tracking", "free", 1)
	verify(s.draft_service.free_points_remaining(s.draft) == 0, "free pool exhausted")
	verify(s.next_stage(), "review stage")
	verify(s.can_advance(), "complete draft")
	var result = s.finalize_creation("inv_f", "2026-08-13T00:00:00Z")
	assertions += 4
	if result.is_empty(): failures.append("creation succeeds")
	if str(result.get("name", "")) != "雨宮 澪": failures.append("name persisted")
	if int(result.get("skills", {}).get("medicine", {}).get("level", -1)) != 4: failures.append("skills persisted")
	if s.current_stage() != "create": failures.append("creation stage")
	print("Checkpoint F: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
	return

func verify(value: bool, message: String):
	assertions += 1
	if not value: failures.append(message)
