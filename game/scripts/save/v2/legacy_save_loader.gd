class_name LegacySaveLoader
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")
const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const SaveV2Validator = preload("res://scripts/save/v2/save_v2_validator.gd")


func load(source: Dictionary) -> Dictionary:
	var validation_errors := _validate_legacy_envelope(source)
	if not validation_errors.is_empty():
		return {"success": false, "errors": validation_errors}
	var account: Dictionary = source.get("player_account", {}).duplicate(true)
	var investigator: Dictionary = source.get("investigator", {}).duplicate(true)
	var session: Dictionary = source.get("scenario_session", {}).duplicate(true)
	var now := str(source.get("saved_at", Time.get_datetime_string_from_system(true)))
	var protagonist_id := str(account.get("player_id", ""))
	if protagonist_id.is_empty():
		protagonist_id = "protagonist_legacy_%d" % absi(JSON.stringify(account).hash())
	var protagonist := {
		"protagonist_id": protagonist_id,
		"name": str(account.get("display_name", account.get("name", "Player"))),
		"nox_affinity": int(account.get("nox_affinity", 0)),
		"active_investigator_id": null,
		"page_fragments": 0,
		"pages": 0,
		"unlocked_scenarios": account.get("scenario_unlocks", []).duplicate(true),
		"ending_archive": account.get("discovered_endings", []).duplicate(true),
		"encyclopedia": account.get("encyclopedia", []).duplicate(true),
		"investigator_archive": account.get("historical_investigators", []).duplicate(true),
		"global_progress": account.get("global_progress", {}).duplicate(true),
		"settings": account.get("settings", {}).duplicate(true),
		"created_at": str(account.get("created_at", now)),
		"updated_at": str(account.get("updated_at", now)),
		"legacy_account_snapshot": account
	}
	var investigators := {}
	if not investigator.is_empty():
		var investigator_id := str(investigator.get("investigator_id", ""))
		if investigator_id.is_empty():
			investigator_id = "legacy_investigator_%d" % absi(JSON.stringify(investigator).hash())
			investigator["investigator_id"] = investigator_id
		investigator["schema_major"] = 1
		investigators[investigator_id] = {
			"record_type": "legacy_v1",
			"schema_major": 1,
			"snapshot": investigator
		}
		var session_is_active := str(session.get("session_state", "")) == "ACTIVE"
		if str(investigator.get("status", "ACTIVE")) != "LOST" or session_is_active:
			protagonist["active_investigator_id"] = investigator_id
		elif not _archive_contains(protagonist.investigator_archive, investigator_id):
			protagonist.investigator_archive.append(_legacy_archive_entry(investigator, session))
	if not session.is_empty():
		var session_major := ScenarioIdentity.session_schema_major(session)
		session["schema_major"] = session_major
		session["scenario_key"] = ScenarioIdentity.key(
			str(session.get("scenario_id", "")), session_major
		)
		if str(session.get("investigator_id", "")).is_empty() and protagonist.active_investigator_id != null:
			session["investigator_id"] = str(protagonist.active_investigator_id)
	var active_session := session if str(session.get("session_state", "")) == "ACTIVE" else {}
	var normalized := {
		"save_version": 2,
		"saved_at": now,
		"protagonist": protagonist,
		"investigators": investigators,
		"active_session": active_session,
		"scenario_history": _normalize_history(account),
		"legacy_session_snapshot": session,
		"migration_log": [{
			"type": "legacy_save_normalized",
			"source_save_version": int(source.get("save_version", 0)),
			"converted_investigator_stats": false,
			"retroactive_page_fragments": 0,
			"at": now
		}]
	}
	var normalized_validation := SaveV2Validator.new().validate(normalized)
	if not bool(normalized_validation.get("valid", false)):
		return {"success": false, "errors": normalized_validation.get("errors", [])}
	return {"success": true, "errors": [], "payload": normalized, "source_format": "legacy_v1"}


static func _validate_legacy_envelope(source: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var version := int(source.get("save_version", 1))
	if source.has("save_version") and version != 1:
		errors.append("legacy_save_version_invalid")
	for key in ["player_account", "investigator", "scenario_session"]:
		if not source.get(key, {}) is Dictionary:
			errors.append("legacy_field_invalid:%s" % key)
	if source.get("player_account", {}).is_empty():
		errors.append("legacy_player_account_required")
	return errors


static func _normalize_history(account: Dictionary) -> Dictionary:
	var history := {}
	for value in account.get("completed_scenarios", []):
		var scenario_id := ""
		var data := {"completed": true, "source": "legacy_v1"}
		if value is Dictionary:
			scenario_id = str(value.get("scenario_id", ""))
			data.merge(value, true)
		else:
			scenario_id = str(value)
		if scenario_id.is_empty():
			continue
		var entry := SaveV2Model.scenario_history_entry(1, scenario_id, data)
		history[str(entry.scenario_key)] = entry
	return history


static func _legacy_archive_entry(investigator: Dictionary, session: Dictionary) -> Dictionary:
	return {
		"investigator_id": str(investigator.get("investigator_id", "")),
		"name": str(investigator.get("name", "")),
		"occupation": str(investigator.get("occupation_id", "")),
		"schema_major": 1,
		"created_at": str(investigator.get("created_at", "")),
		"lost_at": str(investigator.get("lost_at", "")),
		"loss_reason": str(investigator.get("loss_reason", "scenario_specific")),
		"last_scenario": str(session.get("scenario_id", "")),
		"summary_snapshot": investigator.duplicate(true)
	}


static func _archive_contains(archive: Array, investigator_id: String) -> bool:
	for value in archive:
		if value is Dictionary and str(value.get("investigator_id", "")) == investigator_id:
			return true
	return false
