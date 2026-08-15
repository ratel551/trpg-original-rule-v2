class_name V3JourneyRuntime
extends RefCounted

var profile: Dictionary
var run: Dictionary
var random_source: V3RandomSource
var director: V3EventDirector
var state: Dictionary
var receipts: Dictionary = {}

func _init(profile_value: Dictionary, run_value: Dictionary, source: V3RandomSource, events: Array = []) -> void:
	profile = profile_value
	run = run_value
	random_source = source
	director = V3EventDirector.new(source, events)
	state = {
		"current_depth": int(run.get("depth", 0)),
		"current_event": {},
		"recent_event_history": run.get("event_history", []).duplicate(true),
		"current_run_seed": int(run.get("seed", 1)),
		"current_player": run,
		"active_battle": {},
		"run_inventory": run.get("inventory", {}),
		"run_flags": run.get("flags", {})
	}

func advance() -> Dictionary:
	if not (state.current_event as Dictionary).is_empty() or not (state.active_battle as Dictionary).is_empty():
		return {"ok": false, "error": "current_event_unresolved"}
	state.current_depth = int(state.current_depth) + 1
	run.depth = int(state.current_depth)
	profile.maximum_depth = maxi(int(profile.get("maximum_depth", 0)), int(run.depth))
	var event := director.select_event(int(run.depth), state.recent_event_history, profile, run)
	if event.is_empty():
		return {"ok": false, "error": "event_generation_failed"}
	event["event_instance_id"] = "%s:%d:%s" % [str(run.get("run_id", "run")), int(run.depth), str(event.get("id", "event"))]
	event["resolved"] = false
	state.current_event = event
	return {"ok": true, "event": event.duplicate(true), "depth": int(run.depth)}

func available_choices() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	var event: Dictionary = state.current_event
	if event.is_empty():
		return available
	var abilities: Dictionary = profile.get("base_abilities", {})
	for raw_choice: Variant in event.get("choices", []):
		if not raw_choice is Dictionary:
			continue
		var choice: Dictionary = raw_choice
		if choice.has("minimum_ability"):
			var gate: Dictionary = choice.minimum_ability
			if int(abilities.get(str(gate.get("ability", "")), 0)) < int(gate.get("value", 0)):
				continue
		if int(run.get("money", 0)) < int(choice.get("minimum_run_money", 0)):
			continue
		var visible := choice.duplicate(true)
		if choice.has("ability"):
			visible["success_rate"] = V3AbilityCheck.success_rate(
				int(abilities.get(str(choice.ability), 3)),
				int(choice.get("modifier", 0)),
				V3AbilityCheck.difficulty_value(choice.get("difficulty", "normal"))
			)
		available.append(visible)
	return available

func resolve_choice(choice_id: String) -> Dictionary:
	var event: Dictionary = state.current_event
	if event.is_empty():
		if state.has("last_receipt") and str(state.last_receipt.get("choice_id", "")) == choice_id:
			return (state.last_receipt as Dictionary).duplicate(true)
		return {"ok": false, "error": "no_current_event"}
	var choice := _find_choice(choice_id, available_choices())
	if choice.is_empty():
		return {"ok": false, "error": "choice_unavailable"}
	var transaction_id := "%s:%s" % [str(event.event_instance_id), choice_id]
	if receipts.has(transaction_id):
		return (receipts[transaction_id] as Dictionary).duplicate(true)
	var check_result := {}
	var successful := true
	if choice.has("ability"):
		var ability_id := str(choice.ability)
		check_result = V3AbilityCheck.resolve(
			"%s:%s" % [str(event.event_instance_id), choice_id], ability_id,
			int(profile.get("base_abilities", {}).get(ability_id, 3)),
			int(choice.get("modifier", 0)), choice.get("difficulty", "normal"), random_source
		)
		successful = bool(check_result.success)
	var effects: Array = choice.get("success_effects", []) if successful else choice.get("failure_effects", [])
	var effect_receipt := V3EffectExecutor.apply_all(effects, profile, run)
	var receipt := {
		"ok": true,
		"transaction_id": transaction_id,
		"event_id": str(event.get("id", "")),
		"choice_id": choice_id,
		"check": check_result,
		"success": successful,
		"effect_receipt": effect_receipt,
		"event_complete": (effect_receipt.battle_request as Dictionary).is_empty()
	}
	receipts[transaction_id] = receipt.duplicate(true)
	state["last_receipt"] = receipt.duplicate(true)
	var transactions: Array = run.get("resolved_transactions", [])
	transactions.append(transaction_id)
	run.resolved_transactions = transactions
	if not (effect_receipt.battle_request as Dictionary).is_empty():
		state.active_battle = effect_receipt.battle_request.duplicate(true)
	else:
		_finish_current_event({"choice_id": choice_id, "success": successful})
	if int(run.get("hp", 0)) <= 0:
		run.status = "dead"
	return receipt

func complete_battle(victory: bool, xp: int = 0, boss_id: String = "") -> Dictionary:
	if (state.active_battle as Dictionary).is_empty():
		return {"ok": false, "error": "no_active_battle"}
	var growth := {}
	if victory:
		growth = V3PlayerModel.add_xp(profile, run, xp)
		if not boss_id.is_empty():
			var defeated: Array = profile.get("boss_kill_ids", [])
			if boss_id not in defeated:
				defeated.append(boss_id)
			profile.boss_kill_ids = defeated
		_finish_current_event({"battle_victory": true, "boss_id": boss_id})
	else:
		run.hp = 0
		run.status = "dead"
	state.active_battle = {}
	return {"ok": true, "victory": victory, "growth": growth, "dead": str(run.get("status", "")) == "dead"}

func _finish_current_event(result: Dictionary) -> void:
	var event: Dictionary = state.current_event
	if event.is_empty():
		return
	var history_entry := {
		"event_id": str(event.get("id", "")),
		"category": str(event.get("category", "")),
		"depth": int(run.get("depth", 0)),
		"result": result.duplicate(true)
	}
	(state.recent_event_history as Array).append(history_entry)
	while (state.recent_event_history as Array).size() > 12:
		(state.recent_event_history as Array).pop_front()
	run.event_history = (state.recent_event_history as Array).duplicate(true)
	state.current_event = {}

func _find_choice(choice_id: String, choices: Array) -> Dictionary:
	for choice: Variant in choices:
		if choice is Dictionary and str(choice.get("id", "")) == choice_id:
			return (choice as Dictionary).duplicate(true)
	return {}
