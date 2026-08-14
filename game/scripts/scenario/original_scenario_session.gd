class_name OriginalScenarioSession
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")


static func create(
		scenario: Dictionary,
		investigator: Dictionary,
		session_id: String = "",
		timestamp: String = ""
	) -> Dictionary:
	var now := timestamp if not timestamp.is_empty() else Time.get_datetime_string_from_system(true)
	var scenario_id := str(scenario.get("scenario_id", ""))
	var resolved_session_id := session_id if not session_id.is_empty() else "session_v2_%d" % Time.get_ticks_usec()
	return {
		"session_id": resolved_session_id,
		"schema_major": 2,
		"scenario_id": scenario_id,
		"scenario_key": ScenarioIdentity.key(scenario_id, 2),
		"scenario_version": str(scenario.get("scenario_version", "")),
		"ruleset_id": str(scenario.get("ruleset_id", "")),
		"investigator_id": str(investigator.get("investigator_id", "")),
		"session_state": "ACTIVE",
		"current_scene_id": str(scenario.get("initial_scene_id", "")),
		"scene_history": [],
		"scene_entry_counts": {},
		"applied_once_effects": {},
		"flags": {},
		"scenario_state": "active",
		"resolved_checks": {},
		"resolved_choices": {},
		"used_skill_ids": [],
		"scenario_inventory": [],
		"runtime_events": [],
		"hooks": [],
		"pending_loss_reason": "",
		"ending_id": "",
		"started_at": now,
		"updated_at": now,
		"resource_snapshot": investigator.get("derived", {}).duplicate(true),
		"inventory_snapshot": investigator.get("inventory", {}).duplicate(true),
		"status_snapshot": investigator.get("statuses", []).duplicate(true),
		"progression_snapshot": investigator.get("progression", {}).duplicate(true),
		"scenario_snapshot": scenario.duplicate(true)
	}


static func sync_investigator(session: Dictionary, investigator: Dictionary) -> void:
	session["resource_snapshot"] = investigator.get("derived", {}).duplicate(true)
	session["inventory_snapshot"] = investigator.get("inventory", {}).duplicate(true)
	session["status_snapshot"] = investigator.get("statuses", []).duplicate(true)
	session["progression_snapshot"] = investigator.get("progression", {}).duplicate(true)
	session["updated_at"] = Time.get_datetime_string_from_system(true)
