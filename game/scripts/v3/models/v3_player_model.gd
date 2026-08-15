class_name V3PlayerModel
extends RefCounted

static func create_profile(player_name: String, abilities: Dictionary, initial_weapon_id: String = "weapon_sword") -> Dictionary:
	return {
		"player_id": "v3_protagonist",
		"name": player_name.strip_edges() if not player_name.strip_edges().is_empty() else "名もなき旅人",
		"base_abilities": abilities.duplicate(true),
		"initial_weapon_id": initial_weapon_id,
		"unlocked_spell_ids": ["spell_ember_lance", "spell_mending_word"],
		"persistent_relic_ids": [],
		"encyclopedia_ids": [],
		"boundary_knowledge": 0,
		"permanent_currency": 0,
		"hub_flags": {},
		"nox_flavor_flags": {},
		"maximum_depth": 0,
		"boss_kill_ids": [],
		"reconstruction_count": 0
	}

static func create_run(profile: Dictionary, run_id: String, seed_value: int) -> Dictionary:
	var run := {
		"run_id": run_id,
		"seed": seed_value,
		"level": 1,
		"xp": 0,
		"hp": 1,
		"mp": 1,
		"erosion": 0,
		"depth": 0,
		"inventory": {"item_red_tincture": 1},
		"equipment": {"weapon": str(profile.get("initial_weapon_id", "weapon_sword")), "armor": "armor_travel_coat", "relic": ""},
		"money": 12,
		"buffs": [],
		"debuffs": [],
		"flags": {},
		"event_history": [],
		"resolved_transactions": [],
		"status": "active"
	}
	var derived := derived_stats(profile, run)
	run.hp = derived.max_hp
	run.mp = derived.max_mp
	return run

static func derived_stats(profile: Dictionary, run: Dictionary = {}) -> Dictionary:
	var abilities: Dictionary = profile.get("base_abilities", {})
	var level := maxi(1, int(run.get("level", 1)))
	var equipment_data := V3RuleConfig.equipment()
	var equipped: Dictionary = run.get("equipment", {})
	var armor := V3RuleConfig.by_id(equipment_data.get("armors", []), str(equipped.get("armor", "")))
	var weapon := V3RuleConfig.by_id(equipment_data.get("weapons", []), str(equipped.get("weapon", "")))
	var size_value := int(abilities.get("size", 3))
	var willpower := int(abilities.get("willpower", 3))
	var agility := int(abilities.get("agility", 3))
	return {
		"max_hp": 20 + int(abilities.get("constitution", 3)) * 4 + size_value * 2 + (level - 1) * 4,
		"max_mp": 10 + willpower * 3 + int(abilities.get("intelligence", 3)) * 2 + (level - 1) * 2,
		"physical_defense": int(armor.get("defense", 0)) + size_value + int(floor((level - 1) / 2.0)),
		"magic_defense": int(armor.get("magic_defense", 0)) + willpower + int(floor((level - 1) / 2.0)),
		"speed": agility * 10 + int(weapon.get("speed_modifier", 0)) + int(armor.get("speed_modifier", 0)),
		"evasion": mini(35, 5 + agility * 2),
		"attack_bonus": level - 1
	}

static func xp_for_level(level: int) -> int:
	var thresholds: Array = V3RuleConfig.rules().get("level", {}).get("xp_thresholds", [0])
	if level <= 1:
		return 0
	if level - 1 < thresholds.size():
		return int(thresholds[level - 1])
	return int(thresholds[-1]) + (level - thresholds.size()) * 160

static func add_xp(profile: Dictionary, run: Dictionary, amount: int) -> Dictionary:
	var before := int(run.get("level", 1))
	run.xp = int(run.get("xp", 0)) + maxi(0, amount)
	while int(run.level) < 99 and int(run.xp) >= xp_for_level(int(run.level) + 1):
		run.level = int(run.level) + 1
	var after := int(run.level)
	if after > before:
		var old_stats := derived_stats(profile, {"level": before, "equipment": run.get("equipment", {})})
		var new_stats := derived_stats(profile, run)
		run.hp = int(run.get("hp", 0)) + int(new_stats.max_hp) - int(old_stats.max_hp)
		run.mp = int(run.get("mp", 0)) + int(new_stats.max_mp) - int(old_stats.max_mp)
	return {"before_level": before, "after_level": after, "gained_xp": maxi(0, amount), "leveled_up": after > before}
