extends SceneTree

const Drafts = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const Registry = preload("res://scripts/save/v2/investigator_registry_service.gd")
const Runtime = preload("res://scripts/scenario/original_scenario_runtime.gd")
const SaveModel = preload("res://scripts/save/v2/save_v2_model.gd")
const SaveLoader = preload("res://scripts/save/v2/save_v2_loader.gd")
const Validator = preload("res://scripts/scenario/scenario_v2_validator.gd")

const V1_SCHEMA_SHA := "01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD"
const V1_SCN001_SHA := "146EB4D5A67D8DD744CE9EA38D7AA33E0109BE95AE1F4D3B8443EB58C17C474C"
const V1_SCN002_SHA := "71CEFBDD026A95325D05F30A3C80EAF3246F9EC3CF7BC8B9B68070F56F7CA6BD"
const V1_SCN003_SHA := "975822D25EDB6254ABB6981554D6C9B712A50AB6817462B0BE399FF39A2AA86F"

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
var scenario: Dictionary
var drafts := Drafts.new()
var registry := Registry.new()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	scenario = _json("res://data/scenarios_v2/SCN_002.json")
	_test_static_contract()
	_test_full_route_and_save_resume()
	_test_all_endings()
	print("Checkpoint N/Q SCN_002 v2: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _test_static_contract() -> void:
	expect(Validator.new().validate(scenario).is_empty(), "SCN_002 validates: %s" % [Validator.new().validate(scenario)])
	expect(int(scenario.schema_major) == 2 and str(scenario.scenario_id) == "SCN_002", "v2 identity")
	expect(scenario.scenes.size() == 13, "13 scenes retained")
	expect(scenario.endings.size() == 7, "7 endings retained")
	expect(scenario.metadata.mandatory_clues.size() == 5, "five mandatory clue concepts")
	for routes in scenario.metadata.mandatory_clues.values():
		expect(routes.size() >= 2, "mandatory clue has redundant routes")
	var scene_ids: Array[String] = []
	for scene in scenario.scenes: scene_ids.append(str(scene.scene_id))
	expect(scene_ids.duplicate().size() == 13, "scene IDs present")
	var referenced_endings: Dictionary = {}
	for scene in scenario.scenes:
		for choice in scene.choices:
			if not str(choice.get("ending_id", "")).is_empty(): referenced_endings[str(choice.ending_id)] = true
	for check in scenario.checks:
		for outcome in check.outcomes.values():
			if not str(outcome.get("ending_id", "")).is_empty(): referenced_endings[str(outcome.ending_id)] = true
	for ending in scenario.endings: expect(referenced_endings.has(str(ending.ending_id)), "ending reachable: %s" % ending.ending_id)
	expect(_sha("res://data/config/scenario.schema.json") == V1_SCHEMA_SHA, "v1 schema unchanged")
	expect(_sha("res://data/scenarios/SCN_001.json") == V1_SCN001_SHA, "v1 SCN001 unchanged")
	expect(_sha("res://data/scenarios/SCN_002.json") == V1_SCN002_SHA, "v1 SCN002 unchanged")
	expect(_sha("res://data/scenarios/SCN_003.json") == V1_SCN003_SHA, "v1 SCN003 unchanged")
	var relic := _find(scenario.items, "item_id", "relic_missing_index")
	expect(str(relic.item_type) == "relic" and int(relic.effect.amount) == 5, "relic definition")
	expect("investigation" in relic.effect.skill_ids and "appraisal" in relic.effect.skill_ids, "relic skill scope")


func _test_full_route_and_save_resume() -> void:
	var c := context([1,1,1,1,1,1,1,1,1,1])
	var r: Runtime = c.runtime
	r.start()
	go(r,"choice_intro_enter","scene_foyer")
	var catalog := r.choose("choice_foyer_catalog","investigation")
	expect(str(catalog.selected_skill_id) == "investigation", "skill_any selected skill")
	expect("investigation" in r.session.used_skill_ids and "appraisal" not in r.session.used_skill_ids, "only selected skill grows")
	r.choose("choice_foyer_map")
	go(r,"choice_foyer_gallery","scene_gallery")
	expect(int(r.investigator.derived.erosion) == 2, "gallery erosion")
	r.choose("choice_gallery_portraits")
	r.choose("choice_gallery_name")
	expect(int(c.save.protagonist.nox_affinity) == 1, "Mio restoration affinity")
	go(r,"choice_gallery_return","scene_foyer")
	go(r,"choice_foyer_study","scene_study")
	r.choose("choice_study_journal","investigation")
	go(r,"choice_study_archive","scene_west_archive")
	r.choose("choice_archive_rule","appraisal")
	var unlock := r.choose("choice_archive_unlock","technology")
	expect(bool(unlock.success), "archive skill_any")
	go(r,"choice_archive_corridor","scene_impossible_corridor")
	expect("status_catalog_shadow" in r.investigator.statuses, "temporary status applied")
	r.choose("choice_corridor_rule","intuition")
	go(r,"choice_corridor_index","scene_index_room")
	r.choose("choice_index_truth","investigation")
	var before_save_erosion := int(r.investigator.derived.erosion)
	var loaded := SaveLoader.new().load(JSON.parse_string(JSON.stringify(c.save)))
	expect(bool(loaded.success), "active SCN002 save validates")
	var resumed := Runtime.new(loaded.payload, scenario, FixedRandom.new([1,1]))
	expect(bool(resumed.start().resumed), "SCN002 resumes without re-entry")
	expect(int(resumed.investigator.derived.erosion) == before_save_erosion, "erosion survives save")
	resumed.choose("choice_index_method","investigation")
	go(resumed,"choice_index_resolution","scene_resolution")
	var end := resumed.choose("choice_resolution_release")
	expect(str(end.ending_id) == "end_release" and not bool(end.lost), "release ending")
	expect(int(resumed.investigator.progression.unspent_growth_points) == 5, "growth reward")
	expect(int(loaded.payload.protagonist.page_fragments) == 6, "fragment reward")
	expect(int(resumed.investigator.derived.boundary_knowledge) >= 1, "boundary knowledge reward")
	expect(resumed.investigator.inventory.relics.size() == 1, "relic acquired")
	expect(str(resumed.investigator.inventory.relics[0].id) == "relic_missing_index", "correct relic")
	expect("status_catalog_shadow" not in resumed.investigator.statuses, "temporary status cleared")
	var repeated := resumed._apply_relic_reward(_find(scenario.endings,"ending_id","end_release"))
	expect(bool(repeated.duplicate) and not bool(repeated.applied), "relic reward idempotent")


func _test_all_endings() -> void:
	var cases := [
		{"id":"end_release","lost":false,"fragments":6,"growth":5,"choice":"choice_resolution_release"},
		{"id":"end_seal","lost":false,"fragments":4,"growth":4,"choice":"choice_resolution_seal"},
		{"id":"end_profit","lost":false,"fragments":5,"growth":3,"choice":"choice_resolution_profit"},
		{"id":"end_curator","lost":false,"fragments":5,"growth":5,"choice":"choice_resolution_curator"},
		{"id":"end_cataloged","lost":true,"fragments":1,"growth":0,"choice":"choice_confirm_catalog"},
		{"id":"end_escape","lost":false,"fragments":2,"growth":2,"choice":"choice_foyer_exit"},
		{"id":"end_rescue","lost":false,"fragments":4,"growth":4,"choice":"choice_guest_rescue"}
	]
	for case in cases:
		var c := context([1,1,1,1])
		var r: Runtime = c.runtime
		r.start(); r.choose("choice_intro_enter")
		var result: Dictionary
		match str(case.id):
			"end_escape": result = r.choose("choice_foyer_exit")
			"end_rescue":
				r.choose("choice_foyer_guest"); r.choose("choice_guest_contact","persuasion")
				result = r.choose("choice_guest_rescue")
			"end_cataloged":
				r.choose("choice_foyer_gallery"); r.choose("choice_gallery_corridor"); r.choose("choice_corridor_index"); r.choose("choice_index_resolution"); r.choose("choice_resolution_catalog"); r.choose("choice_warning_continue")
				result = r.choose("choice_confirm_catalog")
			_:
				r.choose("choice_foyer_gallery"); r.choose("choice_gallery_corridor"); r.choose("choice_corridor_index"); r.choose("choice_index_resolution")
				result = r.choose(str(case.choice))
		expect(bool(result.success) and str(result.ending_id) == str(case.id), "ending reached: %s" % case.id)
		expect(bool(result.lost) == bool(case.lost), "loss classification: %s" % case.id)
		expect(int(c.save.protagonist.page_fragments) == int(case.fragments), "fragments: %s" % case.id)
		expect(int(r.investigator.progression.unspent_growth_points) == int(case.growth), "growth: %s" % case.id)
		if str(case.id) == "end_rescue": expect(int(c.save.protagonist.nox_affinity) == 1, "rescue affinity")
		if str(case.id) == "end_profit": expect(int(c.save.protagonist.nox_affinity) == -1, "profit affinity")
		if bool(case.lost):
			expect(c.save.protagonist.active_investigator_id == null, "lost investigator archived")
			expect(str(r.investigator.loss.loss_reason) == "otherworld_remaining", "loss reason")


func context(rolls: Array[int]) -> Dictionary:
	var save := SaveModel.create_new("SCN002 主人公", "p2", "2026-08-13T00:00:00Z")
	var draft := drafts.create(); drafts.set_name(draft,"SCN002 探索者"); drafts.set_age(draft,31); drafts.set_occupation(draft,"journalist")
	var recommended := drafts.apply_recommended_build(draft)
	expect(bool(recommended.applied), "recommended fixture")
	var built := drafts.finalize(draft,"inv2","2026-08-13T00:00:00Z")
	expect(bool(built.success), "fixture finalized")
	expect(bool(registry.register_investigator(save,built.investigator,true).success), "fixture registered")
	var runtime := Runtime.new(save,scenario,FixedRandom.new(rolls))
	expect(runtime.is_ready(), "runtime ready: %s" % [runtime.initialization_errors])
	return {"save":save,"runtime":runtime}


func go(runtime: Runtime, choice_id: String, scene_id: String) -> void:
	var result := runtime.choose(choice_id)
	expect(bool(result.success), "navigate %s" % choice_id)
	expect(str(runtime.session.current_scene_id) == scene_id, "target %s" % scene_id)


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)


func _find(values: Array, key: String, id: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key,"")) == id: return value
	return {}


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func _sha(path: String) -> String:
	var h := HashingContext.new(); h.start(HashingContext.HASH_SHA256); h.update(FileAccess.get_file_as_bytes(path))
	return h.finish().hex_encode().to_upper()
