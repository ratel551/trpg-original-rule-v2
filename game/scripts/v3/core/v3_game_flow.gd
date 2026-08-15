class_name V3GameFlow
extends RefCounted

var save_service: V3SaveService
var save_data: Dictionary = {}
var random_source: V3RandomSource
var journey: V3JourneyRuntime
var battle: V3BattleRuntime

func _init(service: V3SaveService = null) -> void:
	save_service = service if service != null else V3SaveService.new()

func has_save() -> bool:
	return save_service.exists()

func new_game(player_name: String, abilities: Dictionary, initial_weapon_id: String) -> Dictionary:
	var errors := V3AbilityCore.validate(abilities)
	if not errors.is_empty():
		return {"ok": false, "error": "invalid_abilities", "errors": errors}
	var profile := V3PlayerModel.create_profile(player_name, abilities, initial_weapon_id)
	save_data = V3SaveModel.create_new(profile)
	journey = null
	battle = null
	var save_result := save_service.save(save_data)
	return {"ok": bool(save_result.get("ok", false)), "profile": profile, "save": save_result}

func load_game() -> Dictionary:
	var loaded := save_service.load()
	if not bool(loaded.get("ok", false)):
		return loaded
	save_data = loaded.data
	_restore_runtime()
	return {"ok": true, "profile": save_data.profile, "active_run": save_data.active_run, "recovered_from_backup": loaded.get("recovered_from_backup", 0)}

func begin_journey(seed_value: int = 0) -> Dictionary:
	if save_data.is_empty():
		return {"ok": false, "error": "no_profile"}
	var seed_to_use := seed_value if seed_value != 0 else int(Time.get_unix_time_from_system())
	var run_id := "run_%d_%d" % [int(save_data.profile.get("reconstruction_count", 0)), seed_to_use]
	var run := V3PlayerModel.create_run(save_data.profile, run_id, seed_to_use)
	save_data.active_run = run
	random_source = V3RandomSource.new(seed_to_use)
	journey = V3JourneyRuntime.new(save_data.profile, run, random_source)
	battle = null
	_save_runtime()
	return {"ok": true, "run": run}

func advance() -> Dictionary:
	if journey == null:
		return {"ok": false, "error": "no_active_journey"}
	var result := journey.advance()
	_save_runtime()
	return result

func resolve_event_choice(choice_id: String) -> Dictionary:
	if journey == null:
		return {"ok": false, "error": "no_active_journey"}
	var receipt := journey.resolve_choice(choice_id)
	if bool(receipt.get("ok", false)) and not (journey.state.active_battle as Dictionary).is_empty():
		battle = V3BattleRuntime.new(save_data.profile, save_data.active_run, random_source)
		battle.start(journey.state.active_battle)
	_save_runtime()
	return receipt

func battle_action(action: Dictionary) -> Dictionary:
	if battle == null:
		return {"ok": false, "error": "no_active_battle"}
	var result := battle.submit_action(action)
	if str(result.get("status", "")) == "victory":
		var boss_id := str(journey.state.active_battle.get("boss_id", ""))
		result["journey_result"] = journey.complete_battle(true, int(result.get("xp_reward", 0)), boss_id)
		battle = null
	elif str(result.get("status", "")) == "defeat":
		result["journey_result"] = journey.complete_battle(false)
		battle = null
	elif str(result.get("status", "")) == "escaped":
		result["journey_result"] = journey.complete_battle(true, 0)
		battle = null
	_save_runtime()
	return result

func reconstruct() -> Dictionary:
	if save_data.is_empty() or (save_data.active_run as Dictionary).is_empty() or str(save_data.active_run.get("status", "")) != "dead":
		return {"ok": false, "error": "reconstruction_not_available"}
	var previous_run: Dictionary = save_data.active_run.duplicate(true)
	save_data.profile.reconstruction_count = int(save_data.profile.get("reconstruction_count", 0)) + 1
	save_data.active_run = {}
	journey = null
	battle = null
	save_service.save(save_data)
	return {
		"ok": true,
		"lost_level": int(previous_run.get("level", 1)),
		"lost_depth": int(previous_run.get("depth", 0)),
		"reconstruction_count": int(save_data.profile.reconstruction_count),
		"persistent_profile": save_data.profile
	}

func _save_runtime() -> Dictionary:
	if not save_data.get("active_run", {}).is_empty() and journey != null:
		var run: Dictionary = save_data.active_run
		run["journey_state"] = {
			"current_event": journey.state.current_event.duplicate(true),
			"active_battle": journey.state.active_battle.duplicate(true),
			"recent_event_history": journey.state.recent_event_history.duplicate(true)
		}
		run["rng_state"] = random_source.snapshot_state()
		run["battle_state"] = battle.state.duplicate(true) if battle != null else {}
	V3SaveModel.touch(save_data)
	return save_service.save(save_data)

func _restore_runtime() -> void:
	journey = null
	battle = null
	var run: Dictionary = save_data.get("active_run", {})
	if run.is_empty():
		return
	random_source = V3RandomSource.new(int(run.get("seed", 1)))
	if run.has("rng_state"):
		random_source.restore_state(int(run.rng_state))
	journey = V3JourneyRuntime.new(save_data.profile, run, random_source)
	var stored_journey: Dictionary = run.get("journey_state", {})
	if not stored_journey.is_empty():
		journey.state.current_event = stored_journey.get("current_event", {}).duplicate(true)
		journey.state.active_battle = stored_journey.get("active_battle", {}).duplicate(true)
		journey.state.recent_event_history = stored_journey.get("recent_event_history", []).duplicate(true)
	var stored_battle: Dictionary = run.get("battle_state", {})
	if not stored_battle.is_empty():
		battle = V3BattleRuntime.new(save_data.profile, run, random_source)
		battle.state = stored_battle.duplicate(true)
