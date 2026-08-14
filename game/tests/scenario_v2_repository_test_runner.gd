extends SceneTree

const ScenarioRepository = preload("res://scripts/scenario/scenario_repository.gd")

var assertions := 0
var failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Checkpoint D scenario v2 repository tests")
	var repository := ScenarioRepository.new()
	repository.load_all()
	_expect(repository.errors.is_empty(), "all scenario directories load: %s" % [repository.errors])
	_expect(repository.has_scenario_version("SCN_001", 1), "v1 SCN_001 explicitly available")
	_expect(repository.has_scenario_version("SCN_001", 2), "formal v2 SCN_001 available after Checkpoint E")
	_expect(repository.has_scenario_version("DEV_TEST_V2", 2), "development v2 explicitly available")
	_expect(repository.get_scenario_version("DEV_TEST_V2", 1).is_empty(), "major mismatch never falls back")
	_expect(repository.get_scenario_version("DEV_TEST_V2", 3).is_empty(), "unsupported major rejected")
	_expect_equal(int(repository.get_scenario_version("SCN_001", 1).get("schema_major", 1)), 1, "explicit v1 lookup")
	_expect_equal(int(repository.get_scenario_version("DEV_TEST_V2", 2).schema_major), 2, "explicit v2 lookup")
	_expect(repository.get_scenario("DEV_TEST_V2").is_empty(), "legacy ID API cannot return v2")
	_expect_equal(repository.list_by_major(2, false).size(), 2, "production v2 list contains formal SCN_001/002")
	_expect_equal(repository.list_by_major(2, true).size(), 3, "debug v2 list adds development fixture")
	_expect_equal(repository.list_by_major(1, false).size(), 3, "production v1 list unchanged")
	_expect_equal(repository.list_by_major(3, true).size(), 0, "unsupported major list empty")
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


func _expect_equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s: expected=%s actual=%s" % [message, expected, actual])
