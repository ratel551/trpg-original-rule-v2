extends SceneTree

const ScenarioV2Validator = preload("res://scripts/scenario/scenario_v2_validator.gd")
const ScenarioRepository = preload("res://scripts/scenario/scenario_repository.gd")
const ScenarioValidator = preload("res://scripts/scenario/scenario_validator.gd")
const V1_SCHEMA_SHA256 := "01A77EC749C817D2BC0D4089158DC1128D8B6B4E73572B17EBF280349F5900FD"

var assertions := 0
var failures: Array[String] = []
var validator := ScenarioV2Validator.new()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("canonical scenario schema 2.0 / validator tests")
	_test_schema_artifact()
	_test_valid_minimal()
	_test_invalid_schema_version()
	_test_invalid_ability()
	_test_invalid_skill()
	_test_invalid_difficulty()
	_test_invalid_outcome()
	_test_invalid_effect()
	_test_skill_any()
	_test_automatic_checks()
	_test_same_id_coexistence()
	_test_v1_validator_regression()
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func _expect_error(errors: Array[String], prefix: String, message: String) -> void:
	var matched := false
	for error in errors:
		if error.begins_with(prefix):
			matched = true
			break
	_expect(matched, "%s: errors=%s" % [message, errors])


func _test_schema_artifact() -> void:
	var schema_path := "res://data/config/scenario_v2.schema.json"
	_expect(FileAccess.file_exists(schema_path), "v2 schema artifact exists")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(schema_path))
	_expect(parsed is Dictionary, "v2 schema parses")
	if parsed is Dictionary:
		_expect_equal(str(parsed.get("title", "")), "Nox Talis canonical scenario schema 2.0 (draft)", "v2 schema remains explicitly draft")
		_expect(parsed.get("$defs", {}) is Dictionary, "v2 schema has reusable definitions")
	_expect_equal(_sha256("res://data/config/scenario.schema.json"), V1_SCHEMA_SHA256, "canonical v1 schema unchanged")


func _test_valid_minimal() -> void:
	var fixture := _minimal_v2()
	var errors := validator.validate(fixture)
	_expect(errors.is_empty(), "minimal v2 accepted: %s" % [errors])
	_expect_equal(int(fixture.schema_major), 2, "fixture major is explicit")
	_expect_equal(str(fixture.ruleset_id), "original_rule_system_v1", "fixture ruleset explicit")


func _test_invalid_schema_version() -> void:
	var fixture := _minimal_v2()
	fixture.erase("schema_version")
	var errors := validator.validate(fixture)
	_expect_error(errors, "missing_root_field:schema_version", "missing schema version rejected")
	_expect_error(errors, "invalid_schema_version", "missing schema cannot silently default to v1")


func _test_invalid_ability() -> void:
	var fixture := _minimal_v2()
	fixture.checks[0].ability_id = "luck"
	_expect_error(validator.validate(fixture), "invalid_ability:", "unsupported ability rejected")


func _test_invalid_skill() -> void:
	var fixture := _minimal_v2()
	fixture.checks[0].skill_id = "spot_hidden"
	_expect_error(validator.validate(fixture), "invalid_skill:", "legacy or unknown skill rejected")


func _test_invalid_difficulty() -> void:
	var fixture := _minimal_v2()
	fixture.checks[0].difficulty = "impossible"
	_expect_error(validator.validate(fixture), "invalid_difficulty:", "unknown difficulty rejected")


func _test_invalid_outcome() -> void:
	var fixture := _minimal_v2()
	fixture.checks[0].outcomes.erase("erosion")
	_expect_error(validator.validate(fixture), "missing_outcome:chk_test:erosion", "all four result outcomes required")


func _test_invalid_effect() -> void:
	var fixture := _minimal_v2()
	fixture.scenes[0].enter_effects = [{"type": "change_san", "amount": -1}]
	_expect_error(validator.validate(fixture), "invalid_effect:change_san", "legacy or unknown effect rejected")
	fixture = _minimal_v2()
	fixture.scenes[0].enter_effects = [{"type": "modify_vitality"}]
	_expect_error(validator.validate(fixture), "effect_requires_integer_amount:", "numeric effect amount required")


func _test_skill_any() -> void:
	var fixture := _minimal_v2()
	fixture.checks[0].type = "skill_any"
	fixture.checks[0].erase("ability_id")
	fixture.checks[0].erase("skill_id")
	fixture.checks[0].skill_ids = ["observation", "listening"]
	_expect(validator.validate(fixture).is_empty(), "valid skill_any accepted")
	fixture.checks[0].skill_ids = ["observation", "unknown_skill"]
	_expect_error(validator.validate(fixture), "invalid_skill:", "skill_any validates every option")
	fixture.checks[0].skill_ids = []
	_expect_error(validator.validate(fixture), "skill_any_requires_skills:", "skill_any cannot be empty")


func _test_automatic_checks() -> void:
	for check_type in ["automatic_success", "automatic_failure"]:
		var fixture := _minimal_v2()
		fixture.checks[0].type = check_type
		fixture.checks[0].erase("ability_id")
		fixture.checks[0].erase("skill_id")
		fixture.checks[0].records_skill_use = false
		_expect(validator.validate(fixture).is_empty(), "%s accepted" % check_type)
		fixture.checks[0].skill_id = "observation"
		_expect_error(validator.validate(fixture), "automatic_check_must_not_define_skill:", "%s cannot register a skill" % check_type)


func _test_same_id_coexistence() -> void:
	var repository := ScenarioRepository.new()
	repository.load_all("res://data/scenarios", "res://data/nonexistent_v2_fixture")
	_expect(repository.errors.is_empty(), "legacy repository loads before coexistence test: %s" % [repository.errors])
	var legacy_count := repository.list_all().size()
	var legacy := repository.get_scenario("SCN_001")
	_expect(not legacy.is_empty(), "legacy SCN_001 retained")
	var fixture := _minimal_v2()
	fixture.scenario_id = "SCN_001"
	_expect(repository.add_scenario(fixture).is_empty(), "v2 with legacy ID can be added")
	_expect(not repository.get_scenario_by_identity("SCN_001", 1).is_empty(), "v1 composite identity resolves")
	_expect(not repository.get_scenario_by_identity("SCN_001", 2).is_empty(), "v2 composite identity resolves")
	_expect_equal(int(repository.get_scenario_by_identity("SCN_001", 1).get("schema_major", 1)), 1, "v1 identity stays v1")
	_expect_equal(int(repository.get_scenario_by_identity("SCN_001", 2).schema_major), 2, "v2 identity stays v2")
	_expect_equal(repository.get_scenario("SCN_001"), legacy, "legacy index is not overwritten by v2")
	_expect_equal(repository.list_all().size(), legacy_count, "legacy list size is unchanged")
	_expect_equal(repository.list_all_versions().size(), legacy_count + 1, "version-aware list adds the v2 identity")


func _test_v1_validator_regression() -> void:
	var v1_validator := ScenarioValidator.new()
	for scenario_id in ["SCN_001", "SCN_002", "SCN_003"]:
		var path := "res://data/scenarios/%s.json" % scenario_id
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_expect(parsed is Dictionary, "%s v1 JSON parses" % scenario_id)
		if parsed is Dictionary:
			_expect(v1_validator.validate(parsed).is_empty(), "%s still passes v1 validator" % scenario_id)
			_expect(int(parsed.get("schema_major", 1)) != 2, "%s was not rewritten as v2" % scenario_id)


func _minimal_v2() -> Dictionary:
	var ending_destination := {"ending_id": "end_test"}
	return {
		"schema_version": "2.0",
		"schema_major": 2,
		"ruleset_id": "original_rule_system_v1",
		"scenario_id": "DEV_VALIDATOR_V2",
		"scenario_version": "0.1.0",
		"title": "Validator fixture",
		"summary": "Minimal canonical v2 fixture.",
		"development_only": true,
		"initial_scene_id": "scene_start",
		"statuses": [],
		"items": [],
		"magic": [],
		"scenes": [{
			"scene_id": "scene_start",
			"title": "Start",
			"text": "Test.",
			"enter_effects": [],
			"choices": [{
				"choice_id": "choice_test",
				"text": "Roll",
				"conditions": [],
				"effects": [],
				"check_id": "chk_test"
			}]
		}],
		"checks": [{
			"check_id": "chk_test",
			"type": "original_check",
			"ability_id": "sense",
			"skill_id": "observation",
			"difficulty": "normal",
			"scenario_modifier": 0,
			"modifiers": [],
			"records_skill_use": true,
			"outcomes": {
				"resonance": _outcome(ending_destination),
				"connection": _outcome(ending_destination),
				"severance": _outcome(ending_destination),
				"erosion": _outcome(ending_destination)
			}
		}],
		"endings": [{
			"ending_id": "end_test",
			"title": "End",
			"text": "Finished.",
			"lost": false,
			"conditions": [],
			"effects": []
		}]
	}


func _outcome(destination: Dictionary) -> Dictionary:
	var result := {"text": "Outcome.", "effects": []}
	result.merge(destination, true)
	return result


func _sha256(path: String) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(FileAccess.get_file_as_bytes(path))
	return context.finish().hex_encode().to_upper()


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s: expected=%s actual=%s" % [message, expected, actual])
