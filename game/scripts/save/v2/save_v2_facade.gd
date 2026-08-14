class_name SaveV2Facade
extends RefCounted

const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const SafeSaveV2Service = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const InvestigatorRegistryService = preload("res://scripts/save/v2/investigator_registry_service.gd")
const SaveV2Validator = preload("res://scripts/save/v2/save_v2_validator.gd")

var storage: SafeSaveV2Service
var registry: InvestigatorRegistryService
var validator: SaveV2Validator
var data: Dictionary = {}
var last_result: Dictionary = {}


func _init(
		storage_value: SafeSaveV2Service = null,
		registry_value: InvestigatorRegistryService = null,
		validator_value: SaveV2Validator = null
	) -> void:
	storage = storage_value if storage_value != null else SafeSaveV2Service.new()
	registry = registry_value if registry_value != null else InvestigatorRegistryService.new()
	validator = validator_value if validator_value != null else SaveV2Validator.new()


func new_game(
		protagonist_name: String,
		protagonist_id: String = "",
		timestamp: String = ""
	) -> Dictionary:
	data = SaveV2Model.create_new(protagonist_name, protagonist_id, timestamp)
	last_result = {"success": true, "payload": data}
	return last_result


func load_game() -> Dictionary:
	last_result = storage.load()
	if bool(last_result.get("success", false)):
		data = last_result.get("payload", {}).duplicate(true)
	return last_result


func save_game() -> Dictionary:
	var validation := validator.validate(data)
	if not bool(validation.get("valid", false)):
		last_result = {"success": false, "errors": validation.get("errors", [])}
		return last_result
	last_result = storage.save(data)
	return last_result


func register_investigator(investigator: Dictionary, activate: bool = true) -> Dictionary:
	last_result = registry.register_investigator(data, investigator, activate)
	return last_result


func activate_investigator(investigator_id: String) -> Dictionary:
	last_result = registry.activate_investigator(data, investigator_id)
	return last_result


func archive_lost_investigator(
		investigator_id: String,
		loss_reason: String,
		lost_at: String,
		lost_scenario_id: String
	) -> Dictionary:
	last_result = registry.archive_lost_investigator(
		data, investigator_id, loss_reason, lost_at, lost_scenario_id
	)
	return last_result


func active_investigator_record() -> Dictionary:
	var protagonist: Dictionary = data.get("protagonist", {})
	var value: Variant = protagonist.get("active_investigator_id")
	if value == null:
		return {}
	return data.get("investigators", {}).get(str(value), {})
