class_name SaveV2Validator
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")
const OriginalInvestigatorValidator = preload("res://scripts/rules/v2/original_investigator_validator.gd")

var investigator_validator: OriginalInvestigatorValidator


func _init(investigator_validator_value: OriginalInvestigatorValidator = null) -> void:
	investigator_validator = (
		investigator_validator_value
		if investigator_validator_value != null
		else OriginalInvestigatorValidator.new()
	)


func validate(save_data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	if int(save_data.get("save_version", 0)) != 2:
		errors.append("save_version_must_be_2")
	var protagonist_value: Variant = save_data.get("protagonist")
	if not protagonist_value is Dictionary:
		errors.append("protagonist_required")
		return {"valid": false, "errors": errors}
	var protagonist: Dictionary = protagonist_value
	_validate_protagonist(errors, protagonist)
	var investigators_value: Variant = save_data.get("investigators")
	if not investigators_value is Dictionary:
		errors.append("investigators_required")
		return {"valid": false, "errors": errors}
	var investigators: Dictionary = investigators_value
	_validate_investigators(errors, investigators)
	var active_id_value: Variant = protagonist.get("active_investigator_id")
	if active_id_value != null and not active_id_value is String:
		errors.append("active_investigator_id_must_be_string_or_null")
	var active_id := "" if active_id_value == null else str(active_id_value)
	if not active_id.is_empty():
		if not investigators.has(active_id):
			errors.append("active_investigator_missing:%s" % active_id)
		else:
			var record: Dictionary = investigators.get(active_id, {})
			if _record_is_lost(record):
				errors.append("lost_investigator_cannot_be_active:%s" % active_id)
	_validate_active_session(errors, save_data.get("active_session", {}), investigators, active_id)
	_validate_history(errors, save_data.get("scenario_history", {}))
	if not save_data.get("migration_log", []) is Array:
		errors.append("migration_log_must_be_array")
	return {"valid": errors.is_empty(), "errors": errors}


func _validate_protagonist(errors: Array[String], protagonist: Dictionary) -> void:
	for field in [
		"protagonist_id", "name", "nox_affinity", "active_investigator_id",
		"page_fragments", "pages", "unlocked_scenarios", "ending_archive",
		"encyclopedia", "investigator_archive", "global_progress", "created_at",
		"updated_at"
	]:
		if not protagonist.has(field):
			errors.append("protagonist_field_required:%s" % field)
	if str(protagonist.get("protagonist_id", "")).is_empty():
		errors.append("protagonist_id_required")
	if str(protagonist.get("name", "")).strip_edges().is_empty():
		errors.append("protagonist_name_required")
	if int(protagonist.get("page_fragments", -1)) < 0:
		errors.append("page_fragments_invalid")
	if int(protagonist.get("pages", -1)) < 0:
		errors.append("pages_invalid")
	for field in ["unlocked_scenarios", "ending_archive", "encyclopedia", "investigator_archive"]:
		if not protagonist.get(field, []) is Array:
			errors.append("protagonist_array_invalid:%s" % field)
	if not protagonist.get("global_progress", {}) is Dictionary:
		errors.append("global_progress_invalid")


func _validate_investigators(errors: Array[String], investigators: Dictionary) -> void:
	for investigator_id_value in investigators.keys():
		var investigator_id := str(investigator_id_value)
		var record_value: Variant = investigators.get(investigator_id_value)
		if not record_value is Dictionary:
			errors.append("investigator_record_must_be_object:%s" % investigator_id)
			continue
		var record: Dictionary = record_value
		var record_type := str(record.get("record_type", ""))
		var snapshot_value: Variant = record.get("snapshot")
		if not snapshot_value is Dictionary:
			errors.append("investigator_snapshot_required:%s" % investigator_id)
			continue
		var snapshot: Dictionary = snapshot_value
		if str(snapshot.get("investigator_id", "")) != investigator_id:
			errors.append("investigator_record_id_mismatch:%s" % investigator_id)
		if record_type == "original_v2":
			if int(record.get("schema_major", 0)) != 2:
				errors.append("v2_investigator_record_major_invalid:%s" % investigator_id)
			var validation := investigator_validator.validate_investigator(snapshot, false, false)
			if not bool(validation.get("valid", false)):
				for error in validation.get("errors", []):
					errors.append("v2_investigator_invalid:%s:%s" % [investigator_id, error])
		elif record_type == "legacy_v1":
			if int(record.get("schema_major", 0)) != 1:
				errors.append("legacy_investigator_record_major_invalid:%s" % investigator_id)
			if int(snapshot.get("schema_major", 1)) != 1:
				errors.append("legacy_investigator_major_invalid:%s" % investigator_id)
			if snapshot.has("abilities") and not snapshot.has("attributes"):
				errors.append("legacy_investigator_was_converted:%s" % investigator_id)
		else:
			errors.append("investigator_record_type_invalid:%s" % investigator_id)


func _validate_active_session(
		errors: Array[String],
		session_value: Variant,
		investigators: Dictionary,
		active_id: String
	) -> void:
	if not session_value is Dictionary:
		errors.append("active_session_must_be_object")
		return
	var session: Dictionary = session_value
	if session.is_empty():
		return
	if not session.has("schema_major"):
		errors.append("active_session_schema_major_required")
		return
	var major := ScenarioIdentity.session_schema_major(session)
	if int(session.get("schema_major", 0)) not in [1, 2]:
		errors.append("active_session_schema_major_unsupported")
	var scenario_id := str(session.get("scenario_id", ""))
	if scenario_id.is_empty():
		errors.append("active_session_scenario_id_required")
	var expected_key := ScenarioIdentity.key(scenario_id, major)
	if str(session.get("scenario_key", "")) != expected_key:
		errors.append("active_session_scenario_key_invalid")
	var session_investigator_id := str(session.get("investigator_id", ""))
	if session_investigator_id.is_empty() or not investigators.has(session_investigator_id):
		errors.append("active_session_investigator_missing")
		return
	if active_id != session_investigator_id:
		errors.append("active_session_investigator_not_active")
	var record: Dictionary = investigators.get(session_investigator_id, {})
	var expected_type := "legacy_v1" if major == 1 else "original_v2"
	if str(record.get("record_type", "")) != expected_type:
		errors.append("active_session_runtime_mismatch")


static func _validate_history(errors: Array[String], history_value: Variant) -> void:
	if not history_value is Dictionary:
		errors.append("scenario_history_must_be_object")
		return
	for key_value in history_value.keys():
		var key := str(key_value)
		var entry_value: Variant = history_value.get(key_value)
		if not entry_value is Dictionary:
			errors.append("scenario_history_entry_invalid:%s" % key)
			continue
		var entry: Dictionary = entry_value
		if int(entry.get("schema_major", 0)) not in [1, 2]:
			errors.append("scenario_history_major_unsupported:%s" % key)
		var expected := ScenarioIdentity.key(
			str(entry.get("scenario_id", "")),
			int(entry.get("schema_major", 0))
		)
		if key != expected or str(entry.get("scenario_key", "")) != expected:
			errors.append("scenario_history_key_invalid:%s" % key)


static func _record_is_lost(record: Dictionary) -> bool:
	var snapshot: Dictionary = record.get("snapshot", {})
	if str(record.get("record_type", "")) == "original_v2":
		return bool(snapshot.get("loss", {}).get("is_lost", false))
	return str(snapshot.get("status", "")) == "LOST"
