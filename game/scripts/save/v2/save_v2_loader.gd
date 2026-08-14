class_name SaveV2Loader
extends RefCounted

const OriginalInvestigatorSnapshot = preload("res://scripts/rules/v2/original_investigator_snapshot.gd")
const SaveV2Validator = preload("res://scripts/save/v2/save_v2_validator.gd")

var validator: SaveV2Validator


func _init(validator_value: SaveV2Validator = null) -> void:
	validator = validator_value if validator_value != null else SaveV2Validator.new()


func load(source: Dictionary) -> Dictionary:
	if int(source.get("save_version", 0)) != 2:
		return {"success": false, "errors": ["save_version_must_be_2"]}
	var payload := source.duplicate(true)
	_normalize_numeric_types(payload)
	var validation := validator.validate(payload)
	if not bool(validation.get("valid", false)):
		return {"success": false, "errors": validation.get("errors", [])}
	return {"success": true, "errors": [], "payload": payload, "source_format": "save_v2"}


static func _normalize_numeric_types(payload: Dictionary) -> void:
	payload["save_version"] = int(payload.get("save_version", 0))
	var protagonist_value: Variant = payload.get("protagonist", {})
	if not protagonist_value is Dictionary:
		return
	var protagonist: Dictionary = protagonist_value
	for key in ["nox_affinity", "page_fragments", "pages"]:
		if protagonist.has(key):
			protagonist[key] = int(protagonist[key])
	var investigators_value: Variant = payload.get("investigators", {})
	if not investigators_value is Dictionary:
		return
	for record_value in investigators_value.values():
		if not record_value is Dictionary:
			continue
		record_value["schema_major"] = int(record_value.get("schema_major", 0))
		var snapshot: Dictionary = record_value.get("snapshot", {})
		if str(record_value.get("record_type", "")) == "original_v2":
			OriginalInvestigatorSnapshot._normalize_numeric_types(snapshot)
			OriginalInvestigatorSnapshot._normalize_progression_fields(snapshot)
			var inventory: Dictionary = snapshot.get("inventory", {})
			if not inventory.has("relics"):
				inventory["relics"] = []
			snapshot["inventory"] = inventory
			var progression: Dictionary = snapshot.get("progression", {})
			if not progression.has("relic_reward_ledger"):
				progression["relic_reward_ledger"] = {}
			snapshot["progression"] = progression
		elif snapshot.has("schema_major"):
			snapshot["schema_major"] = int(snapshot["schema_major"])
	var session: Dictionary = payload.get("active_session", {})
	if session.has("schema_major"):
		session["schema_major"] = int(session["schema_major"])
	for entry_value in payload.get("scenario_history", {}).values():
		if entry_value is Dictionary and entry_value.has("schema_major"):
			entry_value["schema_major"] = int(entry_value["schema_major"])
