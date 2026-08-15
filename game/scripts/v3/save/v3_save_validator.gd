class_name V3SaveValidator
extends RefCounted

static func validate(save_data: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if int(save_data.get("save_version", 0)) != 3:
		errors.append("save_version must be 3")
	if str(save_data.get("ruleset_id", "")) != "original_rule_v3":
		errors.append("ruleset_id must be original_rule_v3")
	var profile: Dictionary = save_data.get("profile", {})
	if profile.is_empty():
		errors.append("profile is required")
	else:
		errors.append_array(V3AbilityCore.validate(profile.get("base_abilities", {})))
		for key in ["unlocked_spell_ids", "persistent_relic_ids", "boss_kill_ids"]:
			if not profile.get(key, []) is Array:
				errors.append("profile.%s must be an array" % key)
	var run: Dictionary = save_data.get("active_run", {})
	if not run.is_empty():
		for key in ["run_id", "seed", "level", "xp", "hp", "mp", "erosion", "depth", "inventory", "equipment", "money", "status"]:
			if not run.has(key):
				errors.append("active_run.%s is required" % key)
		if int(run.get("level", 0)) < 1:
			errors.append("active_run.level must be at least 1")
		if int(run.get("erosion", 0)) < 0 or int(run.get("erosion", 0)) > 100:
			errors.append("active_run.erosion out of range")
	return errors
