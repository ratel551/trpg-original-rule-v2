extends SceneTree

const AbilityCore = preload("res://scripts/v3/rules/v3_ability_core.gd")
const AbilityCheck = preload("res://scripts/v3/rules/v3_ability_check.gd")
const RandomSource = preload("res://scripts/v3/rules/v3_random_source.gd")
const RuleConfig = preload("res://scripts/v3/rules/v3_rule_config.gd")
const PlayerModel = preload("res://scripts/v3/models/v3_player_model.gd")

var assertions := 0
var failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)

func _equal(actual: Variant, expected: Variant, message: String) -> void:
	_expect(actual == expected, "%s expected=%s actual=%s" % [message, expected, actual])

func _run() -> void:
	print("Original Rule v3 base rule tests")
	_expect(RuleConfig.validate_all().is_empty(), "all v3 data validates")
	var abilities := AbilityCore.create_default()
	_equal(abilities.size(), 8, "eight abilities")
	_equal(AbilityCore.remaining_points(abilities), 12, "twelve creation points")
	abilities = AbilityCore.set_value(abilities, "strength", 8)
	abilities = AbilityCore.set_value(abilities, "constitution", 8)
	abilities = AbilityCore.set_value(abilities, "willpower", 5)
	_equal(AbilityCore.spent_points(abilities), 12, "all points spent")
	_equal(AbilityCore.set_value(abilities, "agility", 8).agility, 3, "overspend is atomic")
	_expect(AbilityCore.validate(abilities).is_empty(), "valid total 36")
	var invalid := abilities.duplicate(true)
	invalid.strength = 9
	_expect(not AbilityCore.validate(invalid).is_empty(), "cap 8 enforced")
	var profile := PlayerModel.create_profile("旅人", abilities)
	var run := PlayerModel.create_run(profile, "run_test", 7)
	var stats := PlayerModel.derived_stats(profile, run)
	_equal(int(stats.max_hp), 20 + 8 * 4 + 3 * 2, "HP formula")
	_equal(int(stats.max_mp), 10 + 5 * 3 + 3 * 2, "MP formula")
	_equal(int(stats.physical_defense), 2 + 3, "physical defense formula")
	_equal(int(stats.magic_defense), 2 + 5, "magic defense formula")
	_equal(int(stats.speed), 30, "speed formula")
	_equal(int(stats.evasion), 11, "evasion formula")
	_equal(AbilityCheck.success_rate(1, -100, 30), 5, "check minimum clamp")
	_equal(AbilityCheck.success_rate(20, 100, 0), 95, "check maximum clamp")
	_equal(AbilityCheck.success_rate(6, 0, 10), 63, "check formula")
	var rng_a := RandomSource.new(44)
	var rng_b := RandomSource.new(44)
	for index in range(12):
		_equal(rng_a.d100(), rng_b.d100(), "deterministic d100 %d" % index)
	var scripted := RandomSource.new(1, [41])
	var check := AbilityCheck.resolve("check_test", "knowledge", 6, 0, "normal", scripted)
	_equal(int(check.success_rate), 63, "check receipt rate")
	_equal(int(check.roll), 41, "check receipt roll")
	_expect(bool(check.success), "check succeeds")
	var diagnosis := AbilityCore.diagnosis(abilities)
	_expect(str(diagnosis.comment).length() > 0, "Nox diagnosis exists")
	PlayerModel.add_xp(profile, run, 25)
	_equal(int(run.level), 2, "level up")
	_equal(int(PlayerModel.derived_stats(profile, run).max_hp), int(stats.max_hp) + 4, "level HP bonus")
	print("%d assertions, %d failures" % [assertions, failures.size()])
	for failure in failures:
		push_error(failure)
	quit(0 if failures.is_empty() else 1)
