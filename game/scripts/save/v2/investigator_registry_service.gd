class_name InvestigatorRegistryService
extends RefCounted

const OriginalInvestigatorValidator = preload("res://scripts/rules/v2/original_investigator_validator.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")

var investigator_validator: OriginalInvestigatorValidator
var loss_reward_hook: Callable


func _init(
		investigator_validator_value: OriginalInvestigatorValidator = null,
		loss_reward_hook_value: Callable = Callable()
	) -> void:
	investigator_validator = (
		investigator_validator_value
		if investigator_validator_value != null
		else OriginalInvestigatorValidator.new()
	)
	loss_reward_hook = loss_reward_hook_value


func register_investigator(
		save_data: Dictionary,
		investigator: Dictionary,
		activate: bool = true
	) -> Dictionary:
	var validation := investigator_validator.validate_investigator(investigator, false, false)
	if not bool(validation.get("valid", false)):
		return {"success": false, "errors": validation.get("errors", [])}
	if bool(investigator.get("loss", {}).get("is_lost", false)):
		return {"success": false, "errors": ["lost_investigator_cannot_be_registered_active"]}
	var investigator_id := str(investigator.get("investigator_id", ""))
	var investigators: Dictionary = save_data.get("investigators", {})
	if investigators.has(investigator_id):
		return {"success": false, "errors": ["investigator_id_already_exists"]}
	investigators[investigator_id] = {
		"record_type": "original_v2",
		"schema_major": 2,
		"snapshot": investigator.duplicate(true)
	}
	save_data["investigators"] = investigators
	if activate:
		var activation := activate_investigator(save_data, investigator_id)
		if not bool(activation.get("success", false)):
			investigators.erase(investigator_id)
			return activation
	_touch_protagonist(save_data)
	return {"success": true, "errors": [], "investigator_id": investigator_id}


func activate_investigator(save_data: Dictionary, investigator_id: String) -> Dictionary:
	var active_session: Dictionary = save_data.get("active_session", {})
	if (
		not active_session.is_empty()
		and str(active_session.get("investigator_id", "")) != investigator_id
	):
		return {"success": false, "errors": ["another_investigator_has_active_session"]}
	var record: Dictionary = save_data.get("investigators", {}).get(investigator_id, {})
	if record.is_empty():
		return {"success": false, "errors": ["investigator_not_found"]}
	if _record_is_lost(record):
		return {"success": false, "errors": ["lost_investigator_cannot_be_activated"]}
	var protagonist: Dictionary = save_data.get("protagonist", {})
	protagonist["active_investigator_id"] = investigator_id
	save_data["protagonist"] = protagonist
	_touch_protagonist(save_data)
	return {"success": true, "errors": [], "investigator_id": investigator_id}


func archive_lost_investigator(
		save_data: Dictionary,
		investigator_id: String,
		loss_reason: String,
		lost_at: String,
		lost_scenario_id: String
	) -> Dictionary:
	if not OriginalLossReason.is_valid(loss_reason):
		return {"success": false, "errors": ["loss_reason_invalid"]}
	var record: Dictionary = save_data.get("investigators", {}).get(investigator_id, {})
	if record.is_empty():
		return {"success": false, "errors": ["investigator_not_found"]}
	if str(record.get("record_type", "")) != "original_v2":
		return {"success": false, "errors": ["legacy_loss_must_use_legacy_runtime"]}
	var investigator: Dictionary = record.get("snapshot", {})
	if bool(investigator.get("loss", {}).get("is_lost", false)):
		return {"success": false, "errors": ["investigator_already_lost"]}
	OriginalLossReason.mark_lost(
		investigator, loss_reason, lost_at, lost_scenario_id
	)
	investigator["updated_at"] = lost_at
	record["snapshot"] = investigator
	var protagonist: Dictionary = save_data.get("protagonist", {})
	if str(protagonist.get("active_investigator_id", "")) == investigator_id:
		protagonist["active_investigator_id"] = null
	var archive: Array = protagonist.get("investigator_archive", [])
	archive.append({
		"investigator_id": investigator_id,
		"name": str(investigator.get("name", "")),
		"occupation": str(investigator.get("occupation_display_name", investigator.get("occupation_id", ""))),
		"schema_major": 2,
		"created_at": str(investigator.get("created_at", "")),
		"lost_at": lost_at,
		"loss_reason": loss_reason,
		"last_scenario": lost_scenario_id,
		"summary_snapshot": investigator.duplicate(true)
	})
	protagonist["investigator_archive"] = archive
	save_data["protagonist"] = protagonist
	save_data["active_session"] = {}
	_touch_protagonist(save_data, lost_at)
	if loss_reward_hook.is_valid():
		loss_reward_hook.call(save_data, investigator_id, loss_reason)
	return {"success": true, "errors": [], "archive_entry": archive.back()}


static func _record_is_lost(record: Dictionary) -> bool:
	var snapshot: Dictionary = record.get("snapshot", {})
	if str(record.get("record_type", "")) == "original_v2":
		return bool(snapshot.get("loss", {}).get("is_lost", false))
	return str(snapshot.get("status", "")) == "LOST"


static func _touch_protagonist(save_data: Dictionary, timestamp: String = "") -> void:
	var protagonist: Dictionary = save_data.get("protagonist", {})
	protagonist["updated_at"] = timestamp if not timestamp.is_empty() else Time.get_datetime_string_from_system(true)
	save_data["protagonist"] = protagonist
