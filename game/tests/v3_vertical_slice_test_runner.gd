extends SceneTree

const AbilityCore = preload("res://scripts/v3/rules/v3_ability_core.gd")
const GameFlow = preload("res://scripts/v3/core/v3_game_flow.gd")
const SaveService = preload("res://scripts/v3/save/v3_save_service.gd")

var assertions := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition: failures.append(message)

func _run() -> void:
	print("Original Rule v3 vertical slice playthrough")
	var flow := GameFlow.new(SaveService.new("user://v3_slice_%d/save.json" % OS.get_process_id()))
	var abilities := AbilityCore.create_default()
	abilities = AbilityCore.set_value(abilities, "strength", 8)
	abilities = AbilityCore.set_value(abilities, "constitution", 8)
	abilities = AbilityCore.set_value(abilities, "willpower", 5)
	expect(bool(flow.new_game("完走者", abilities, "weapon_sword").ok), "new game")
	expect(bool(flow.begin_journey(777).ok), "start journey")
	var categories_seen := {}
	for expected_depth in range(1, 11):
		var advanced := flow.advance()
		expect(bool(advanced.ok), "advance depth %d" % expected_depth)
		expect(not (advanced.event as Dictionary).is_empty(), "event exists depth %d" % expected_depth)
		categories_seen[str(advanced.event.category)] = true
		var choice_id := choose_event_choice(flow)
		expect(not choice_id.is_empty(), "available choice depth %d" % expected_depth)
		var receipt := flow.resolve_event_choice(choice_id)
		expect(bool(receipt.ok), "resolve event depth %d" % expected_depth)
		while flow.battle != null:
			var run: Dictionary = flow.save_data.active_run
			var stats := V3PlayerModel.derived_stats(flow.save_data.profile, run)
			var action := {"type":"attack","target_id":first_target(flow)}
			if int(run.hp) < int(stats.max_hp) / 2 and int(run.mp) >= 3:
				action = {"type":"magic","spell_id":"spell_mending_word","target_id":first_target(flow)}
			elif int(run.hp) < int(stats.max_hp) / 3 and int(run.inventory.get("item_red_tincture",0)) > 0:
				action = {"type":"item","item_id":"item_red_tincture"}
			var battle_result := flow.battle_action(action)
			expect(bool(battle_result.ok), "battle action depth %d" % expected_depth)
			if str(battle_result.status) == "defeat":
				failures.append("playable build died at depth %d" % expected_depth)
				break
		if str(flow.save_data.active_run.get("status", "")) == "dead": break
		expect((flow.journey.state.current_event as Dictionary).is_empty(), "event is complete depth %d" % expected_depth)
	if str(flow.save_data.active_run.get("status", "")) != "dead":
		expect(int(flow.save_data.active_run.depth) == 10, "boss depth completed")
		expect("boss_first_gate" in flow.save_data.profile.boss_kill_ids, "boss record persisted")
		var eleven := flow.advance()
		expect(bool(eleven.ok) and int(eleven.depth) == 11, "depth 11 opens")
	expect(categories_seen.has("boss"), "boss category seen")
	expect(categories_seen.size() >= 3, "weighted director produced varied events")
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)

func choose_event_choice(flow: GameFlow) -> String:
	var event: Dictionary = flow.journey.state.current_event
	var preferred := {"battle":"engage","boss":"challenge","treasure":"leave","library":"close_book","town":"depart","anomaly":"endure"}
	var wanted := str(preferred.get(str(event.category), ""))
	for choice in flow.journey.available_choices():
		if str(choice.id) == wanted: return wanted
	var choices := flow.journey.available_choices()
	return str(choices[0].id) if not choices.is_empty() else ""

func first_target(flow: GameFlow) -> String:
	for enemy: Dictionary in flow.battle.state.enemies:
		if int(enemy.hp) > 0: return str(enemy.instance_id)
	return ""
