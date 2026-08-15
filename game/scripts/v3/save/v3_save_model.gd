class_name V3SaveModel
extends RefCounted

static func create_new(profile: Dictionary) -> Dictionary:
	return {
		"save_version": 3,
		"ruleset_id": "original_rule_v3",
		"profile": profile.duplicate(true),
		"active_run": {},
		"reward_ledger": [],
		"metadata": {"created_unix": int(Time.get_unix_time_from_system()), "updated_unix": int(Time.get_unix_time_from_system())}
	}

static func touch(save_data: Dictionary) -> void:
	var metadata: Dictionary = save_data.get("metadata", {})
	metadata["updated_unix"] = int(Time.get_unix_time_from_system())
	save_data.metadata = metadata
