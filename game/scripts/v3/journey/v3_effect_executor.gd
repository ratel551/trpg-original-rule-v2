class_name V3EffectExecutor
extends RefCounted

static func apply_all(effects: Array, profile: Dictionary, run: Dictionary) -> Dictionary:
	var applied: Array[Dictionary] = []
	var battle_request := {}
	for raw_effect: Variant in effects:
		if not raw_effect is Dictionary:
			continue
		var effect: Dictionary = raw_effect
		var effect_type := str(effect.get("type", ""))
		var receipt := {"type": effect_type, "applied": true}
		var stats := V3PlayerModel.derived_stats(profile, run)
		match effect_type:
			"modify_hp", "restore_hp":
				var amount := int(effect.get("amount", 0))
				run.hp = clampi(int(run.get("hp", 0)) + amount, 0, int(stats.max_hp))
				receipt["after"] = int(run.hp)
			"restore_mp":
				run.mp = clampi(int(run.get("mp", 0)) + int(effect.get("amount", 0)), 0, int(stats.max_mp))
				receipt["after"] = int(run.mp)
			"heal_full":
				run.hp = int(stats.max_hp)
			"restore_mp_full":
				run.mp = int(stats.max_mp)
			"modify_erosion":
				run.erosion = clampi(int(run.get("erosion", 0)) + int(effect.get("amount", 0)), 0, 100)
				receipt["after"] = int(run.erosion)
			"add_run_money":
				run.money = maxi(0, int(run.get("money", 0)) + int(effect.get("amount", 0)))
				receipt["after"] = int(run.money)
			"spend_run_money":
				var cost := maxi(0, int(effect.get("amount", 0)))
				if int(run.get("money", 0)) < cost:
					receipt.applied = false
				else:
					run.money = int(run.money) - cost
				receipt["after"] = int(run.money)
			"add_run_item":
				var item_id := str(effect.get("item_id", ""))
				var inventory: Dictionary = run.get("inventory", {})
				inventory[item_id] = int(inventory.get(item_id, 0)) + maxi(1, int(effect.get("amount", 1)))
				run.inventory = inventory
				receipt["item_id"] = item_id
			"unlock_spell":
				var spell_id := str(effect.get("spell_id", ""))
				var unlocked: Array = profile.get("unlocked_spell_ids", [])
				if spell_id not in unlocked:
					unlocked.append(spell_id)
				profile.unlocked_spell_ids = unlocked
				receipt["spell_id"] = spell_id
			"add_boundary_knowledge":
				profile.boundary_knowledge = maxi(0, int(profile.get("boundary_knowledge", 0)) + int(effect.get("amount", 0)))
				receipt["after"] = int(profile.boundary_knowledge)
			"set_run_flag":
				var flags: Dictionary = run.get("flags", {})
				flags[str(effect.get("flag", ""))] = effect.get("value", true)
				run.flags = flags
			"grant_persistent_relic":
				var relic_id := str(effect.get("relic_id", ""))
				var relics: Array = profile.get("persistent_relic_ids", [])
				if relic_id not in relics:
					relics.append(relic_id)
				profile.persistent_relic_ids = relics
			"start_battle":
				battle_request = effect.duplicate(true)
				battle_request.erase("type")
			"":
				receipt.applied = false
			_:
				receipt.applied = false
		applied.append(receipt)
	return {"effects": applied, "battle_request": battle_request}
