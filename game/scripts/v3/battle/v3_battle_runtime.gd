class_name V3BattleRuntime
extends RefCounted

var profile: Dictionary
var run: Dictionary
var random_source: V3RandomSource
var state: Dictionary = {}
var equipment_data: Dictionary
var spell_data: Dictionary
var enemy_data: Dictionary

func _init(profile_value: Dictionary, run_value: Dictionary, source: V3RandomSource) -> void:
	profile = profile_value
	run = run_value
	random_source = source
	equipment_data = V3RuleConfig.equipment()
	spell_data = V3RuleConfig.spells()
	enemy_data = V3RuleConfig.enemies()

func start(encounter: Dictionary) -> Dictionary:
	var enemies: Array[Dictionary] = []
	var spawn_index := 0
	for enemy_id: Variant in encounter.get("enemy_ids", []):
		var definition := V3RuleConfig.by_id(enemy_data.get("enemies", []), str(enemy_id))
		if definition.is_empty():
			continue
		spawn_index += 1
		definition["instance_id"] = "%s_%d" % [str(enemy_id), spawn_index]
		definition["hp"] = int(definition.get("max_hp", 1))
		definition["pending_strong_attack"] = false
		enemies.append(definition)
	state = {
		"status": "active",
		"round": 1,
		"enemies": enemies,
		"player_guarding": false,
		"escape_allowed": not bool(encounter.get("boss_id", "") != "") and bool(encounter.get("escape_allowed", true)),
		"boss_id": str(encounter.get("boss_id", "")),
		"log": ["境界が閉じ、戦闘が始まった。"],
		"last_timeline": [],
		"xp_reward": 0
	}
	return state.duplicate(true)

func available_commands() -> Dictionary:
	return {
		"attack": true,
		"magic": profile.get("unlocked_spell_ids", []).duplicate(),
		"item": run.get("inventory", {}).duplicate(true),
		"defend": true,
		"escape": bool(state.get("escape_allowed", false))
	}

func player_action_speed(action: Dictionary) -> int:
	var base_speed := int(V3PlayerModel.derived_stats(profile, run).speed)
	match str(action.get("type", "attack")):
		"defend": return base_speed + 30
		"item": return base_speed + 12
		"escape": return base_speed + 10
		"magic": return base_speed - 5
		_: return base_speed

func preview_timeline(action: Dictionary) -> Array[Dictionary]:
	var actions: Array[Dictionary] = [{"actor_id":"player","actor_name":str(profile.get("name", "旅人")),"speed":player_action_speed(action),"action":action.duplicate(true),"player":true,"spawn_order":0}]
	var spawn_order := 1
	for enemy: Dictionary in _living_enemies():
		actions.append({"actor_id":str(enemy.instance_id),"actor_name":str(enemy.name),"speed":int(enemy.speed),"action":_choose_enemy_action(enemy),"player":false,"spawn_order":spawn_order})
		spawn_order += 1
	actions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.speed) == int(b.speed):
			if bool(a.player) != bool(b.player):
				return bool(a.player)
			return int(a.spawn_order) < int(b.spawn_order)
		return int(a.speed) > int(b.speed)
	)
	return actions

func submit_action(action: Dictionary) -> Dictionary:
	if str(state.get("status", "")) != "active":
		return {"ok": false, "error": "battle_not_active"}
	var validation := _validate_action(action)
	if not bool(validation.get("ok", false)):
		return validation
	state.player_guarding = false
	var timeline := preview_timeline(action)
	state.last_timeline = timeline.duplicate(true)
	var results: Array[Dictionary] = []
	for entry: Dictionary in timeline:
		if str(state.status) != "active":
			break
		if bool(entry.player):
			results.append(_execute_player_action(entry.action))
		else:
			var enemy := _enemy_by_instance(str(entry.actor_id))
			if not enemy.is_empty() and int(enemy.hp) > 0:
				results.append(_execute_enemy_action(enemy, entry.action))
		_check_end()
	_sync_run()
	var completed_round := int(state.round)
	if str(state.status) == "active":
		state.round = int(state.round) + 1
	return {
		"ok": true,
		"round": completed_round,
		"timeline": timeline,
		"results": results,
		"status": str(state.status),
		"xp_reward": int(state.xp_reward),
		"player_hp": int(run.hp),
		"player_mp": int(run.mp),
		"erosion": int(run.get("erosion", 0))
	}

func attack_hit_rate(target: Dictionary) -> int:
	var weapon := _weapon()
	return clampi(90 + int(weapon.get("accuracy_modifier", 0)) - int(target.get("evasion", 0)), 5, 95)

func _validate_action(action: Dictionary) -> Dictionary:
	var action_type := str(action.get("type", ""))
	if action_type not in ["attack", "magic", "item", "defend", "escape"]:
		return {"ok": false, "error": "unknown_action"}
	if action_type == "escape" and not bool(state.get("escape_allowed", false)):
		return {"ok": false, "error": "escape_not_allowed"}
	if action_type == "magic":
		var spell := _spell(str(action.get("spell_id", "")))
		if spell.is_empty() or str(spell.id) not in profile.get("unlocked_spell_ids", []):
			return {"ok": false, "error": "spell_locked"}
		if int(run.get("mp", 0)) < int(spell.get("mp_cost", 0)):
			return {"ok": false, "error": "not_enough_mp"}
	if action_type == "item":
		if int(run.get("inventory", {}).get(str(action.get("item_id", "")), 0)) <= 0:
			return {"ok": false, "error": "item_missing"}
	return {"ok": true}

func _execute_player_action(action: Dictionary) -> Dictionary:
	match str(action.get("type", "attack")):
		"attack": return _player_attack(action)
		"magic": return _player_magic(action)
		"item": return _player_item(action)
		"defend":
			state.player_guarding = true
			_log("%sは防御姿勢を取った。" % str(profile.get("name", "旅人")))
			return {"actor":"player","type":"defend","guarding":true}
		"escape": return _player_escape()
	return {"actor":"player","type":"none"}

func _player_attack(action: Dictionary) -> Dictionary:
	var target := _target(action)
	if target.is_empty():
		return {"actor":"player","type":"attack","skipped":true}
	var hit_rate := attack_hit_rate(target)
	var roll := random_source.d100()
	var hit := roll <= hit_rate
	var critical_rate := clampi(5 + int(_weapon().get("critical_bonus", 0)), 0, 50)
	var critical := hit and roll <= mini(hit_rate, critical_rate)
	var damage := 0
	if hit:
		damage = _weapon_damage(target, critical)
		target.hp = maxi(0, int(target.hp) - damage)
		_log("%sへ%dダメージ%s" % [str(target.name), damage, "（会心）" if critical else ""])
	else:
		_log("攻撃は空を切った。")
	return {"actor":"player","type":"attack","target_id":str(target.instance_id),"hit_rate":hit_rate,"roll":roll,"hit":hit,"critical":critical,"damage":damage}

func _weapon_damage(target: Dictionary, critical: bool) -> int:
	var weapon := _weapon()
	var abilities: Dictionary = profile.get("base_abilities", {})
	var scaled := 0.0
	for ability_id: Variant in weapon.get("scaling", {}):
		scaled += float(abilities.get(str(ability_id), 3)) * float(weapon.scaling[ability_id])
	var raw := float(weapon.get("power", 1)) + scaled + float(V3PlayerModel.derived_stats(profile, run).attack_bonus)
	if critical:
		raw *= 1.5
	return maxi(1, int(round(raw)) - int(target.get("defense", 0)))

func _player_magic(action: Dictionary) -> Dictionary:
	var spell := _spell(str(action.get("spell_id", "")))
	run.mp = int(run.mp) - int(spell.get("mp_cost", 0))
	run.erosion = clampi(int(run.get("erosion", 0)) + int(spell.get("erosion", 0)), 0, 100)
	var abilities: Dictionary = profile.get("base_abilities", {})
	var amount := float(spell.get("power", 0))
	for ability_id: Variant in spell.get("scaling", {}):
		amount += float(abilities.get(str(ability_id), 3)) * float(spell.scaling[ability_id])
	var final_amount := int(round(amount))
	if str(spell.get("kind", "damage")) == "heal":
		var maximum := int(V3PlayerModel.derived_stats(profile, run).max_hp)
		var before := int(run.hp)
		run.hp = mini(maximum, before + final_amount)
		_log("%sを唱え、生命を%d回復した。" % [str(spell.name), int(run.hp) - before])
		return {"actor":"player","type":"magic","spell_id":str(spell.id),"healing":int(run.hp)-before,"mp_cost":int(spell.mp_cost),"erosion":int(spell.get("erosion",0))}
	var target := _target(action)
	if target.is_empty():
		return {"actor":"player","type":"magic","skipped":true}
	var damage := maxi(1, final_amount - int(target.get("magic_defense", 0)))
	target.hp = maxi(0, int(target.hp) - damage)
	_log("%sが%sを穿ち、%dダメージ。" % [str(spell.name), str(target.name), damage])
	return {"actor":"player","type":"magic","spell_id":str(spell.id),"target_id":str(target.instance_id),"damage":damage,"mp_cost":int(spell.mp_cost),"erosion":int(spell.get("erosion",0))}

func _player_item(action: Dictionary) -> Dictionary:
	var item_id := str(action.get("item_id", ""))
	var item := V3RuleConfig.by_id(equipment_data.get("items", []), item_id)
	var inventory: Dictionary = run.get("inventory", {})
	inventory[item_id] = int(inventory.get(item_id, 0)) - 1
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	run.inventory = inventory
	var amount := int(item.get("power", 0))
	if str(item.get("kind", "")) == "heal":
		run.hp = mini(int(V3PlayerModel.derived_stats(profile, run).max_hp), int(run.hp) + amount)
	else:
		run.mp = mini(int(V3PlayerModel.derived_stats(profile, run).max_mp), int(run.mp) + amount)
	_log("%sを使った。" % str(item.get("name", item_id)))
	return {"actor":"player","type":"item","item_id":item_id,"amount":amount}

func _player_escape() -> Dictionary:
	var fastest := 0
	for enemy: Dictionary in _living_enemies():
		fastest = maxi(fastest, int(enemy.speed))
	var rate := clampi(50 + int(floor((float(V3PlayerModel.derived_stats(profile, run).speed) - fastest) / 2.0)), 10, 95)
	var roll := random_source.d100()
	var success := roll <= rate
	if success:
		state.status = "escaped"
		_log("境界の裂け目へ逃げ込んだ。")
	else:
		_log("退路を見失った。")
	return {"actor":"player","type":"escape","rate":rate,"roll":roll,"success":success}

func _choose_enemy_action(enemy: Dictionary) -> Dictionary:
	if bool(enemy.get("pending_strong_attack", false)):
		return {"type":"strong_attack","power_multiplier":1.8}
	if bool(enemy.get("boss", false)) and (int(state.get("round", 1)) - 1) % maxi(2, int(enemy.get("telegraph_every", 3))) == 0:
		return {"type":"telegraph"}
	return {"type":"attack","power_multiplier":1.0}

func _execute_enemy_action(enemy: Dictionary, action: Dictionary) -> Dictionary:
	if str(action.get("type", "")) == "telegraph":
		enemy.pending_strong_attack = true
		_log("%sが腕を持ち上げた。次の一撃が来る。" % str(enemy.name))
		return {"actor":str(enemy.instance_id),"type":"telegraph"}
	if str(action.get("type", "")) == "strong_attack":
		enemy.pending_strong_attack = false
	var hit_rate := clampi(int(enemy.get("accuracy", 80)) - int(V3PlayerModel.derived_stats(profile, run).evasion), 5, 95)
	var roll := random_source.d100()
	var hit := roll <= hit_rate
	var damage := 0
	if hit:
		var defense := int(V3PlayerModel.derived_stats(profile, run).physical_defense)
		damage = maxi(1, int(round(float(enemy.get("attack", 1)) * float(action.get("power_multiplier", 1.0)))) - defense)
		if bool(state.get("player_guarding", false)):
			damage = maxi(1, int(ceil(damage * 0.5)))
		run.hp = maxi(0, int(run.hp) - damage)
		_log("%sの攻撃。%dダメージ。" % [str(enemy.name), damage])
	else:
		_log("%sの攻撃をかわした。" % str(enemy.name))
	return {"actor":str(enemy.instance_id),"type":str(action.type),"hit_rate":hit_rate,"roll":roll,"hit":hit,"damage":damage,"guarded":bool(state.get("player_guarding",false))}

func _check_end() -> void:
	if int(run.get("hp", 0)) <= 0:
		state.status = "defeat"
		run.status = "dead"
		_log("身体が崩れ、視界がノクスの部屋へ巻き戻る。")
		return
	if _living_enemies().is_empty():
		state.status = "victory"
		var xp := 0
		for enemy: Dictionary in state.enemies:
			xp += int(enemy.get("xp", 0))
		state.xp_reward = xp
		_log("戦闘に勝利した。")

func _sync_run() -> void:
	var stats := V3PlayerModel.derived_stats(profile, run)
	run.hp = clampi(int(run.get("hp", 0)), 0, int(stats.max_hp))
	run.mp = clampi(int(run.get("mp", 0)), 0, int(stats.max_mp))

func _weapon() -> Dictionary:
	return V3RuleConfig.by_id(equipment_data.get("weapons", []), str(run.get("equipment", {}).get("weapon", "weapon_sword")))

func _spell(spell_id: String) -> Dictionary:
	return V3RuleConfig.by_id(spell_data.get("spells", []), spell_id)

func _living_enemies() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for enemy: Dictionary in state.get("enemies", []):
		if int(enemy.get("hp", 0)) > 0:
			result.append(enemy)
	return result

func _enemy_by_instance(instance_id: String) -> Dictionary:
	for enemy: Dictionary in state.get("enemies", []):
		if str(enemy.get("instance_id", "")) == instance_id:
			return enemy
	return {}

func _target(action: Dictionary) -> Dictionary:
	var requested := str(action.get("target_id", ""))
	if not requested.is_empty():
		var chosen := _enemy_by_instance(requested)
		if not chosen.is_empty() and int(chosen.hp) > 0:
			return chosen
	var living := _living_enemies()
	return living[0] if not living.is_empty() else {}

func _log(message: String) -> void:
	(state.log as Array).append(message)
	while (state.log as Array).size() > 12:
		(state.log as Array).pop_front()
