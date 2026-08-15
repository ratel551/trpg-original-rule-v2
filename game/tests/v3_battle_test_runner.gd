extends SceneTree

const AbilityCore = preload("res://scripts/v3/rules/v3_ability_core.gd")
const PlayerModel = preload("res://scripts/v3/models/v3_player_model.gd")
const RandomSource = preload("res://scripts/v3/rules/v3_random_source.gd")
const BattleRuntime = preload("res://scripts/v3/battle/v3_battle_runtime.gd")

var assertions := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)

func equal(actual: Variant, expected: Variant, message: String) -> void:
	expect(actual == expected, "%s expected=%s actual=%s" % [message, expected, actual])

func make_pair(weapon_id: String = "weapon_sword") -> Array:
	var abilities := AbilityCore.create_default()
	abilities = AbilityCore.set_value(abilities, "strength", 8)
	abilities = AbilityCore.set_value(abilities, "agility", 7)
	abilities = AbilityCore.set_value(abilities, "intelligence", 6)
	var profile := PlayerModel.create_profile("戦う旅人", abilities, weapon_id)
	return [profile, PlayerModel.create_run(profile, "battle_test", 7)]

func _run() -> void:
	print("Original Rule v3 battle tests")
	var pair := make_pair()
	var profile: Dictionary = pair[0]
	var run: Dictionary = pair[1]
	var battle := BattleRuntime.new(profile, run, RandomSource.new(1, [50, 50, 50, 50]))
	var started := battle.start({"enemy_ids":["enemy_boundary_hound","enemy_lantern_mite"]})
	equal((started.enemies as Array).size(), 2, "one to two enemies supported")
	var timeline := battle.preview_timeline({"type":"attack"})
	expect(bool(timeline[0].player), "faster player acts first")
	var target: Dictionary = started.enemies[0]
	equal(battle.attack_hit_rate(target), 87, "hit is 90 + weapon modifier - evasion")

	var tie_pair := make_pair("weapon_sword")
	var tie_profile: Dictionary = tie_pair[0]
	var tie_run: Dictionary = tie_pair[1]
	# agility 4 would be speed 40; direct test equipment speed yields player first on an equal timeline.
	tie_profile.base_abilities.agility = 5
	var tie_battle := BattleRuntime.new(tie_profile, tie_run, RandomSource.new(2, [50]))
	tie_battle.start({"enemy_ids":["enemy_boundary_hound"]})
	tie_battle.state.enemies[0].speed = tie_battle.player_action_speed({"type":"attack"})
	expect(bool(tie_battle.preview_timeline({"type":"attack"})[0].player), "speed tie favors player")

	var guard_pair := make_pair("weapon_staff")
	var guard_profile: Dictionary = guard_pair[0]
	var guard_run: Dictionary = guard_pair[1]
	guard_profile.base_abilities.agility = 3
	var guard_battle := BattleRuntime.new(guard_profile, guard_run, RandomSource.new(3, [1]))
	guard_battle.start({"enemy_ids":["enemy_boundary_hound"]})
	var guard_timeline := guard_battle.preview_timeline({"type":"defend"})
	expect(bool(guard_timeline[0].player), "defend speed +30 acts before enemy")
	var guard_result := guard_battle.submit_action({"type":"defend"})
	var enemy_result: Dictionary = guard_result.results[1]
	expect(bool(enemy_result.guarded), "guard applies to incoming attack")
	equal(int(enemy_result.damage), 2, "guard halves damage after defense")

	var crit_pair := make_pair()
	var crit_battle := BattleRuntime.new(crit_pair[0], crit_pair[1], RandomSource.new(4, [1, 100]))
	crit_battle.start({"enemy_ids":["enemy_boundary_hound"]})
	var crit_result := crit_battle.submit_action({"type":"attack"})
	expect(bool(crit_result.results[0].critical), "roll within five is critical")
	expect(int(crit_result.results[0].damage) > 0, "critical deals damage")

	var magic_pair := make_pair()
	var magic_profile: Dictionary = magic_pair[0]
	var magic_run: Dictionary = magic_pair[1]
	var magic_battle := BattleRuntime.new(magic_profile, magic_run, RandomSource.new(5, [100]))
	magic_battle.start({"enemy_ids":["enemy_boundary_hound"]})
	var mp_before := int(magic_run.mp)
	var magic_result := magic_battle.submit_action({"type":"magic","spell_id":"spell_ember_lance"})
	equal(int(magic_run.mp), mp_before - 3, "attack magic consumes MP")
	expect(int(magic_result.results[0].damage) > 0, "attack magic deals damage")
	magic_run.hp = 10
	magic_battle.submit_action({"type":"magic","spell_id":"spell_mending_word"})
	expect(int(magic_run.hp) > 10, "healing magic restores HP")
	magic_profile.unlocked_spell_ids.append("spell_black_page")
	var erosion_before := int(magic_run.erosion)
	magic_battle.submit_action({"type":"magic","spell_id":"spell_black_page"})
	equal(int(magic_run.erosion), erosion_before + 8, "forbidden magic adds erosion")

	var boss_pair := make_pair()
	var boss_battle := BattleRuntime.new(boss_pair[0], boss_pair[1], RandomSource.new(6, [50]))
	boss_battle.start({"enemy_ids":["boss_first_gate"],"boss_id":"boss_first_gate"})
	var boss_timeline := boss_battle.preview_timeline({"type":"defend"})
	var telegraph_found := false
	for entry in boss_timeline:
		if str(entry.action.get("type", "")) == "telegraph": telegraph_found = true
	expect(telegraph_found, "boss strong action is telegraphed")
	expect(not bool(boss_battle.available_commands().escape), "boss escape is disabled")

	var death_pair := make_pair("weapon_staff")
	death_pair[1].hp = 1
	var death_battle := BattleRuntime.new(death_pair[0], death_pair[1], RandomSource.new(7, [1]))
	death_battle.start({"enemy_ids":["enemy_boundary_hound"]})
	var death_result := death_battle.submit_action({"type":"magic","spell_id":"spell_mending_word"})
	# Healing acts slower than the hound; if it survives, force an attack round to cover death deterministically.
	if str(death_result.status) == "active":
		death_pair[1].hp = 1
		death_result = death_battle.submit_action({"type":"attack"})
	equal(str(death_result.status), "defeat", "HP zero ends run battle")
	equal(str(death_pair[1].status), "dead", "death stored in run")

	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
