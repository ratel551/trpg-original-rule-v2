extends SceneTree

const AbilityCore = preload("res://scripts/v3/rules/v3_ability_core.gd")
const RandomSource = preload("res://scripts/v3/rules/v3_random_source.gd")
const PlayerModel = preload("res://scripts/v3/models/v3_player_model.gd")
const EventDirector = preload("res://scripts/v3/journey/v3_event_director.gd")
const JourneyRuntime = preload("res://scripts/v3/journey/v3_journey_runtime.gd")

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

func _profile_and_run() -> Array:
	var abilities := AbilityCore.create_default()
	abilities = AbilityCore.set_value(abilities, "knowledge", 8)
	abilities = AbilityCore.set_value(abilities, "agility", 7)
	abilities = AbilityCore.set_value(abilities, "appearance", 6)
	var profile := PlayerModel.create_profile("検証者", abilities)
	return [profile, PlayerModel.create_run(profile, "journey_test", 91)]

func _run() -> void:
	print("Original Rule v3 Journey tests")
	var pair := _profile_and_run()
	var profile: Dictionary = pair[0]
	var run: Dictionary = pair[1]
	var runtime := JourneyRuntime.new(profile, run, RandomSource.new(4, [1, 20, 30, 40, 50, 60]))
	for depth in range(1, 10):
		var advanced := runtime.advance()
		expect(bool(advanced.ok), "advance succeeds at depth %d" % depth)
		expect(not (advanced.event as Dictionary).is_empty(), "exactly one event exists at depth %d" % depth)
		equal(int(run.depth), depth, "depth increments once")
		var choices := runtime.available_choices()
		expect(not choices.is_empty(), "event always has available choice")
		var receipt := runtime.resolve_choice(str(choices[0].id))
		expect(bool(receipt.ok), "choice resolves")
		if not (runtime.state.active_battle as Dictionary).is_empty():
			runtime.complete_battle(true, 1)
		equal((runtime.state.current_event as Dictionary).size(), 0, "event clears after resolution")
	var boss := runtime.advance()
	equal(int(boss.depth), 10, "boss depth")
	equal(str(boss.event.category), "boss", "depth 10 is boss")
	equal(str(boss.event.id), "event_boss_first_gate", "fixed boss event")
	runtime.resolve_choice("challenge")
	expect(not (runtime.state.active_battle as Dictionary).is_empty(), "boss starts battle")
	runtime.complete_battle(true, 55, "boss_first_gate")
	expect("boss_first_gate" in profile.boss_kill_ids, "boss kill is persistent")
	var depth_eleven := runtime.advance()
	equal(int(depth_eleven.depth), 11, "can continue to depth 11")

	var catalog: Array = V3RuleConfig.events().get("events", [])
	var director := EventDirector.new(RandomSource.new(1, [1]), catalog)
	var history := [{"category":"battle"},{"category":"battle"}]
	for index in range(30):
		var selected := director.select_event(5, history, profile, run)
		expect(str(selected.category) != "battle", "third same category is forbidden")
	var treasure := V3RuleConfig.by_id(catalog, "event_treasure_coffer")
	var gated_runtime := JourneyRuntime.new(profile, PlayerModel.create_run(profile, "gate", 1), RandomSource.new(1, [1]), [treasure])
	gated_runtime.advance()
	var ids: Array[String] = []
	for choice in gated_runtime.available_choices():
		ids.append(str(choice.id))
	expect("break_lock" not in ids, "ability-gated choice is hidden")
	var first := gated_runtime.resolve_choice("open_carefully")
	var hp_after := int(gated_runtime.run.hp)
	var duplicate := gated_runtime.resolve_choice("open_carefully")
	equal(str(first.transaction_id), str(duplicate.transaction_id), "transaction receipt is idempotent")
	equal(int(gated_runtime.run.hp), hp_after, "duplicate does not reapply effects")
	expect(not (first.effect_receipt.effects as Array).is_empty(), "failure or success has gameplay effects")

	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
