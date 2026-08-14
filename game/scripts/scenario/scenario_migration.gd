class_name ScenarioMigration
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")

const CANONICAL_SCHEMA_VERSION := "1.0"

static func migrate_session(
		session: Dictionary,
		latest_scenario: Dictionary = {}
	) -> bool:
	var changed := ScenarioIdentity.ensure_session_schema_major(session)
	if not session.has("temporary_statuses"):
		session["temporary_statuses"] = []
		changed = true
	if not session.has("migration_log"):
		session["migration_log"] = []
		changed = true
	if not session.has("event_log"):
		session["event_log"] = []
		changed = true
	if not session.has("pending_rolls"):
		session["pending_rolls"] = []
		changed = true
	changed = _restore_pending_roll_details(session) or changed
	changed = _restore_roll_events(session) or changed

	var snapshot: Dictionary = session.get("scenario_snapshot", {})
	if not snapshot.is_empty():
		changed = _normalize_legacy_snapshot(snapshot) or changed

	for roll_value in session.get("roll_history", []):
		if not roll_value is Dictionary:
			continue
		var check_id := str(roll_value.get("check_id", ""))
		if check_id.is_empty():
			continue
		var completed_key := "_check_completed_%s" % check_id
		if not bool(session.get("flags", {}).get(completed_key, false)):
			session.flags[completed_key] = true
			changed = true

	var can_upgrade_scenario := (
		str(session.get("session_state", "")) == "ACTIVE"
		and not latest_scenario.is_empty()
		and str(latest_scenario.get("scenario_id", ""))
			== str(session.get("scenario_id", ""))
		and ScenarioIdentity.can_auto_migrate(session, latest_scenario)
	)
	if can_upgrade_scenario:
		var old_version := str(
			snapshot.get(
				"scenario_version",
				session.get("scenario_version", "")
			)
		)
		var latest_version := str(latest_scenario.get("scenario_version", ""))
		if not latest_version.is_empty() and old_version != latest_version:
			session["scenario_snapshot"] = latest_scenario.duplicate(true)
			session["scenario_version"] = latest_version
			session.migration_log.append({
				"type": "scenario_snapshot_upgrade",
				"from_version": old_version,
				"to_version": latest_version,
				"preserved_fields": [
					"current_scene_id", "flags", "clues", "temporary_items",
					"temporary_statuses", "roll_history", "choice_history",
					"scene_history", "event_log"
				],
				"reran_resolved_results": false,
				"at": ModelFactory.now_iso()
			})
			changed = true
	return changed


static func _restore_pending_roll_details(session: Dictionary) -> bool:
	var changed := false
	var roll_history: Array = session.get("roll_history", [])
	for pending_value in session.get("pending_rolls", []):
		if not pending_value is Dictionary:
			continue
		var pending: Dictionary = pending_value
		var pending_id := str(pending.get("roll_id", ""))
		if pending_id.is_empty():
			continue
		for roll_value in roll_history:
			if (
				roll_value is Dictionary
				and str(roll_value.get("roll_id", "")) == pending_id
			):
				for key in pending.keys():
					if not roll_value.has(key):
						roll_value[key] = pending[key]
						changed = true
				break
	return changed


static func _restore_roll_events(session: Dictionary) -> bool:
	var known_roll_ids: Array[String] = []
	for event_value in session.get("event_log", []):
		if not event_value is Dictionary or str(event_value.get("type", "")) != "roll":
			continue
		var event_roll: Dictionary = event_value.get("roll", {})
		var event_roll_id := str(event_roll.get("roll_id", ""))
		if not event_roll_id.is_empty() and event_roll_id not in known_roll_ids:
			known_roll_ids.append(event_roll_id)
	var changed := false
	for roll_value in session.get("roll_history", []):
		if not roll_value is Dictionary:
			continue
		var roll_id := str(roll_value.get("roll_id", ""))
		if roll_id.is_empty() or roll_id in known_roll_ids:
			continue
		session.event_log.append({
			"type": "roll",
			"source": "migrated",
			"check_id": str(roll_value.get("check_id", "")),
			"roll": roll_value.duplicate(true),
			"at": str(roll_value.get("created_at", ModelFactory.now_iso()))
		})
		known_roll_ids.append(roll_id)
		changed = true
	return changed

static func _normalize_legacy_snapshot(snapshot: Dictionary) -> bool:
	var changed := false
	if str(snapshot.get("schema_version", "")) == "1":
		snapshot["schema_version"] = CANONICAL_SCHEMA_VERSION
		changed = true
	if not snapshot.has("statuses"):
		snapshot["statuses"] = []
		changed = true
	for check_value in snapshot.get("checks", []):
		if not check_value is Dictionary:
			continue
		if not check_value.has("check_id") and check_value.has("id"):
			check_value["check_id"] = str(check_value["id"])
			changed = true
		var targets: Variant = check_value.get("target_skill", [])
		if not targets is Array:
			check_value["target_skill"] = [targets] if str(targets) else []
			changed = true
		if not check_value.has("type"):
			check_value["type"] = "skill"
			changed = true
	for scene_value in snapshot.get("scenes", []):
		if not scene_value is Dictionary:
			continue
		if not scene_value.has("allow_voluntary_exit"):
			scene_value["allow_voluntary_exit"] = false
			changed = true
		if not scene_value.has("exit_ending_id"):
			scene_value["exit_ending_id"] = ""
			changed = true
		for choice_value in scene_value.get("choices", []):
			if not choice_value is Dictionary:
				continue
			if not choice_value.has("return_to_previous_scene"):
				choice_value["return_to_previous_scene"] = false
				changed = true
			for branch_value in choice_value.get("result_branches", {}).values():
				if (
					branch_value is Dictionary
					and str(branch_value.get("next_scene_id", "")) == "prev"
				):
					branch_value.erase("next_scene_id")
					choice_value["return_to_previous_scene"] = true
					changed = true
	return changed
