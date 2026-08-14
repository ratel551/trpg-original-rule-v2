extends SceneTree

const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const SaveV2Validator = preload("res://scripts/save/v2/save_v2_validator.gd")
const PageEconomy = preload("res://scripts/save/v2/page_economy_service.gd")
const EndingRewards = preload("res://scripts/scenario/scenario_ending_reward_service.gd")

var assertions := 0
var failures: Array[String] = []


func _init() -> void:
	var economy := PageEconomy.new()
	var save := SaveV2Model.create_new("主人公", "protagonist_i", "2026-08-13T00:00:00Z")
	save.protagonist.page_fragments = 9
	var first := economy.grant_fragments(save, 4, "v2:TEST:end_a")
	expect(bool(first.success) and bool(first.applied), "fragment reward applies")
	expect(int(save.protagonist.pages) == 1, "ten fragments automatically convert")
	expect(int(save.protagonist.page_fragments) == 3, "conversion keeps remainder")
	expect(int(first.pages_gained) == 1, "conversion reported")
	var duplicate := economy.grant_fragments(save, 4, "v2:TEST:end_a")
	expect(bool(duplicate.success) and not bool(duplicate.applied), "duplicate is harmless")
	expect(bool(duplicate.duplicate), "duplicate reported")
	expect(int(save.protagonist.pages) == 1 and int(save.protagonist.page_fragments) == 3, "duplicate changes nothing")
	var second := economy.grant_fragments(save, 7, "v2:TEST:end_b")
	expect(bool(second.applied), "different ending reward applies")
	expect(int(save.protagonist.pages) == 2 and int(save.protagonist.page_fragments) == 0, "second reward converts exactly")
	expect(save.protagonist.global_progress.page_reward_ledger.size() == 2, "reward ledger persisted in protagonist")
	expect(not bool(economy.grant_fragments(save, -1, "bad").success), "negative reward rejected")
	expect(not bool(economy.grant_fragments({}, 1, "bad").success), "non-v2 save rejected")
	var roundtrip: Dictionary = JSON.parse_string(JSON.stringify(save))
	expect(roundtrip.protagonist.global_progress.page_reward_ledger.size() == 2, "ledger survives save roundtrip")
	expect(bool(SaveV2Validator.new().validate(roundtrip).valid), "rewarded save remains valid")
	var after_reload_duplicate := economy.grant_fragments(roundtrip, 4, "v2:TEST:end_a")
	expect(bool(after_reload_duplicate.duplicate), "reload does not enable double reward")

	var scenario: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/scenarios_v2/SCN_001.json"))
	var rewards := EndingRewards.new()
	var expected := {"end_release":4, "end_partial":2, "end_survive":2, "end_flee":2, "end_linger":3, "end_vanish":1}
	for ending in scenario.endings:
		var ending_save := SaveV2Model.create_new("主人公", "p_%s" % ending.ending_id)
		var session := {"schema_major":2}
		var reward := rewards.apply_ending_reward(ending_save, scenario, ending, session)
		expect(bool(reward.success) and bool(reward.applied), "ending reward applies: %s" % ending.ending_id)
		expect(int(reward.fragments_granted) == int(expected[ending.ending_id]), "ending amount: %s" % ending.ending_id)
		expect(int(ending_save.protagonist.page_fragments) == int(expected[ending.ending_id]), "asset updated: %s" % ending.ending_id)
		expect(str(session.ending_reward.ending_id) == str(ending.ending_id), "session receipt: %s" % ending.ending_id)
		var repeated := rewards.apply_ending_reward(ending_save, scenario, ending, session)
		expect(bool(repeated.duplicate) and not bool(repeated.applied), "ending idempotent: %s" % ending.ending_id)
		if bool(ending.get("lost", false)):
			expect(int(ending_save.protagonist.page_fragments) == 1, "loss still grants exactly once")

	var v1_save := SaveV2Model.create_new("主人公", "legacy_guard")
	var v1_result := rewards.apply_ending_reward(v1_save, {"scenario_id":"SCN_001", "schema_major":1}, {"ending_id":"e_clear", "metadata":{"reward_fragments":99}}, {})
	expect(bool(v1_result.legacy_ignored), "v1 ending ignored")
	expect(int(v1_save.protagonist.page_fragments) == 0 and int(v1_save.protagonist.pages) == 0, "no v1 retroactive reward")

	var spending := SaveV2Model.create_new("主人公", "spend")
	spending.protagonist.pages = 2
	var spend := economy.spend_pages(spending, 1, "draw_1")
	expect(bool(spend.applied) and int(spending.protagonist.pages) == 1, "page spend is atomic")
	expect(bool(economy.spend_pages(spending, 1, "draw_1").duplicate), "page spend idempotent")
	expect(not bool(economy.spend_pages(spending, 2, "draw_2").success), "insufficient pages safe")
	expect(int(spending.protagonist.pages) == 1, "failed spend keeps balance")

	print("Checkpoint I: %d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func expect(value: bool, message: String) -> void:
	assertions += 1
	if not value: failures.append(message)
