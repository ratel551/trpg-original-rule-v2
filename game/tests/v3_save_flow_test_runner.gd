extends SceneTree

const AbilityCore = preload("res://scripts/v3/rules/v3_ability_core.gd")
const SaveService = preload("res://scripts/v3/save/v3_save_service.gd")
const GameFlow = preload("res://scripts/v3/core/v3_game_flow.gd")

var assertions := 0
var failures: Array[String] = []
var test_path := "user://v3_test/save_v3_test.json"

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition: failures.append(message)

func equal(actual: Variant, expected: Variant, message: String) -> void:
	expect(actual == expected, "%s expected=%s actual=%s" % [message, expected, actual])

func _run() -> void:
	print("Original Rule v3 save and flow tests")
	var service := SaveService.new(test_path)
	var flow := GameFlow.new(service)
	var abilities := AbilityCore.create_default()
	abilities = AbilityCore.set_value(abilities, "strength", 8)
	abilities = AbilityCore.set_value(abilities, "constitution", 8)
	abilities = AbilityCore.set_value(abilities, "willpower", 5)
	var created := flow.new_game("再構成者", abilities, "weapon_dagger")
	expect(bool(created.ok), "new v3 game saves")
	equal(int(flow.save_data.save_version), 3, "v3 save identity")
	equal(str(flow.save_data.ruleset_id), "original_rule_v3", "v3 ruleset identity")
	var begun := flow.begin_journey(12345)
	expect(bool(begun.ok), "journey begins")
	equal(int(begun.run.level), 1, "run starts level one")
	equal(str(begun.run.equipment.weapon), "weapon_dagger", "initial weapon selected")
	flow.save_data.profile.unlocked_spell_ids.append("spell_black_page")
	flow.save_data.profile.persistent_relic_ids.append("relic_empty_frame")
	flow.save_data.profile.boundary_knowledge = 4
	flow.save_data.profile.permanent_currency = 19
	flow.save_data.active_run.level = 4
	flow.save_data.active_run.xp = 120
	flow.save_data.active_run.inventory["temporary_sword"] = 1
	flow.save_data.active_run.equipment.weapon = "weapon_staff"
	flow.save_data.active_run.hp = 0
	flow.save_data.active_run.status = "dead"
	flow._save_runtime()
	var reconstructed := flow.reconstruct()
	expect(bool(reconstructed.ok), "dead protagonist reconstructs")
	equal(int(flow.save_data.profile.reconstruction_count), 1, "reconstruction count persists")
	expect("spell_black_page" in flow.save_data.profile.unlocked_spell_ids, "unlocked magic persists")
	expect("relic_empty_frame" in flow.save_data.profile.persistent_relic_ids, "persistent relic persists")
	equal(int(flow.save_data.profile.boundary_knowledge), 4, "boundary knowledge persists")
	equal(int(flow.save_data.profile.permanent_currency), 19, "permanent currency persists")
	expect((flow.save_data.active_run as Dictionary).is_empty(), "dead run data clears")
	var second := flow.begin_journey(54321)
	equal(int(second.run.level), 1, "reconstructed run resets level")
	equal(int(second.run.depth), 0, "reconstructed run resets depth")
	expect(not second.run.inventory.has("temporary_sword"), "normal run equipment and inventory are lost")
	equal(str(second.run.equipment.weapon), "weapon_dagger", "new body uses persistent initial weapon")
	var loaded_flow := GameFlow.new(service)
	var loaded := loaded_flow.load_game()
	expect(bool(loaded.ok), "save loads")
	equal(int(loaded_flow.save_data.profile.reconstruction_count), 1, "profile roundtrip")
	equal(int(loaded_flow.save_data.active_run.level), 1, "run roundtrip")
	expect(loaded_flow.journey != null, "journey runtime restores")
	equal(SaveService.SAVE_PATH, "user://saves/save_v3.json", "v3 uses separate path")
	expect(SaveService.SAVE_PATH != "user://saves/save_v1.json", "v1 path untouched")
	expect(SaveService.SAVE_PATH != "user://saves/save_v2.json", "v2 path untouched")
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)
