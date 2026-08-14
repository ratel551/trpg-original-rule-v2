class_name ScenarioRuntimeDispatcher
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")
const OriginalScenarioRuntime = preload("res://scripts/scenario/original_scenario_runtime.gd")

const LEGACY_RUNTIME := "legacy"
const ORIGINAL_RUNTIME := "original"


static func runtime_id_for_scenario(scenario: Dictionary) -> String:
	return ORIGINAL_RUNTIME if ScenarioIdentity.schema_major(scenario) == 2 else LEGACY_RUNTIME


static func runtime_id_for_session(session: Dictionary) -> String:
	return ORIGINAL_RUNTIME if ScenarioIdentity.session_schema_major(session) == 2 else LEGACY_RUNTIME


static func create(
		save_data: Dictionary,
		scenario: Dictionary,
		random_source: Variant = null,
		legacy_factory: Callable = Callable()
	) -> Dictionary:
	var runtime_id := runtime_id_for_scenario(scenario)
	if runtime_id == ORIGINAL_RUNTIME:
		var runtime := OriginalScenarioRuntime.new(save_data, scenario, random_source)
		return {
			"success": runtime.is_ready(),
			"runtime_id": runtime_id,
			"runtime": runtime,
			"errors": runtime.initialization_errors.duplicate()
		}
	if legacy_factory.is_valid():
		return {
			"success": true,
			"runtime_id": runtime_id,
			"runtime": legacy_factory.call(scenario),
			"errors": []
		}
	return {
		"success": false,
		"runtime_id": runtime_id,
		"runtime": null,
		"errors": ["legacy_runtime_factory_required"]
	}
