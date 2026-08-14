class_name ScenarioRepository
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")
const ScenarioV2Validator = preload("res://scripts/scenario/scenario_v2_validator.gd")

## The legacy index deliberately remains v1-only so existing callers cannot
## accidentally start a v2 scenario through ScenarioRunner.
var scenarios: Dictionary = {}
var scenarios_by_identity: Dictionary = {}
var errors: Array[String] = []
var validator := ScenarioValidator.new()
var v2_validator := ScenarioV2Validator.new()


func load_all(
		path: String = "res://data/scenarios",
		v2_path: String = "res://data/scenarios_v2"
	) -> void:
	scenarios.clear()
	scenarios_by_identity.clear()
	errors.clear()
	_load_directory(path, true)
	if DirAccess.dir_exists_absolute(v2_path):
		_load_directory(v2_path, false)


func _load_directory(path: String, legacy_index: bool) -> void:
	var directory := DirAccess.open(path)
	if directory == null:
		errors.append("scenario_directory_unavailable:%s" % path)
		return
	for file_name in directory.get_files():
		if not file_name.ends_with(".json"):
			continue
		var file := FileAccess.open(path.path_join(file_name), FileAccess.READ)
		if file == null:
			errors.append("scenario_file_unavailable:%s" % file_name)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		var validation_errors: Array[String] = _validator_for(parsed).validate(parsed)
		if not validation_errors.is_empty():
			for validation_error in validation_errors:
				errors.append("%s: %s" % [file_name, validation_error])
			continue
		_add_validated_scenario(parsed, legacy_index)


func add_scenario(scenario: Dictionary, include_in_legacy_index: bool = false) -> Array[String]:
	var validation_errors: Array[String] = _validator_for(scenario).validate(scenario)
	if validation_errors.is_empty():
		_add_validated_scenario(scenario, include_in_legacy_index)
	return validation_errors


func _add_validated_scenario(scenario: Dictionary, legacy_index: bool) -> void:
	var major := ScenarioIdentity.schema_major(scenario)
	var identity := ScenarioIdentity.key_for_scenario(scenario)
	if scenarios_by_identity.has(identity):
		errors.append("duplicate_scenario_identity:%s" % identity)
		return
	scenarios_by_identity[identity] = scenario
	if legacy_index and major == 1:
		scenarios[str(scenario.scenario_id)] = scenario


func _validator_for(scenario: Variant) -> RefCounted:
	return v2_validator if ScenarioIdentity.schema_major(scenario) == 2 else validator


func list_all(include_development: bool = OS.has_feature("debug")) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for scenario_value in scenarios.values():
		var scenario: Dictionary = scenario_value
		if include_development or not bool(scenario.get("development_only", false)):
			result.append(scenario)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("title", "")) < str(right.get("title", ""))
	)
	return result


func list_all_versions(include_development: bool = OS.has_feature("debug")) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for scenario_value in scenarios_by_identity.values():
		var scenario: Dictionary = scenario_value
		if include_development or not bool(scenario.get("development_only", false)):
			result.append(scenario)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return ScenarioIdentity.key_for_scenario(left) < ScenarioIdentity.key_for_scenario(right)
	)
	return result


func get_scenario(scenario_id: String) -> Dictionary:
	# Legacy compatibility only. New callers must use get_scenario_version().
	return scenarios.get(scenario_id, {})


func get_scenario_by_identity(scenario_id: String, schema_major: int) -> Dictionary:
	return get_scenario_version(scenario_id, schema_major)


func get_scenario_version(scenario_id: String, schema_major: int) -> Dictionary:
	if schema_major not in [1, 2]:
		return {}
	return scenarios_by_identity.get(ScenarioIdentity.key(scenario_id, schema_major), {})


func has_scenario_version(scenario_id: String, schema_major: int) -> bool:
	return not get_scenario_version(scenario_id, schema_major).is_empty()


func list_by_major(
		schema_major: int,
		include_development: bool = OS.has_feature("debug")
	) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if schema_major not in [1, 2]:
		return result
	for scenario_value in scenarios_by_identity.values():
		var scenario: Dictionary = scenario_value
		if ScenarioIdentity.schema_major(scenario) != schema_major:
			continue
		if include_development or not bool(scenario.get("development_only", false)):
			result.append(scenario)
	result.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		return str(left.get("title", "")) < str(right.get("title", ""))
	)
	return result


func all_item_definitions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var known_ids: Array[String] = []
	for scenario in scenarios.values():
		for item_value in scenario.get("items", []):
			if not item_value is Dictionary:
				continue
			var item_id := str(item_value.get("item_id", ""))
			if item_id.is_empty() or item_id in known_ids:
				continue
			known_ids.append(item_id)
			result.append(item_value)
	return result


func find_item(item_id: String) -> Dictionary:
	for item in all_item_definitions():
		if str(item.get("item_id", "")) == item_id:
			return item
	return {}
