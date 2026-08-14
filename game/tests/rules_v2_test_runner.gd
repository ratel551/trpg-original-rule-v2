extends SceneTree

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSuccessRateCalculator = preload("res://scripts/rules/v2/original_success_rate_calculator.gd")
const OriginalResultResolver = preload("res://scripts/rules/v2/original_result_resolver.gd")
const OriginalRuleRuntime = preload("res://scripts/rules/v2/original_rule_runtime.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalSkillAllocationCore = preload("res://scripts/rules/v2/original_skill_allocation_core.gd")
const OriginalBoundaryKnowledge = preload("res://scripts/rules/v2/original_boundary_knowledge.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")
const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")

var assertions := 0
var failures: Array[String] = []
var config: OriginalRuleConfig


class SequenceRandom:
	extends RefCounted
	var values: Array[int] = []
	var calls := 0

	func _init(sequence: Array[int]) -> void:
		values = sequence.duplicate()

	func sample_1_to_100() -> int:
		calls += 1
		return values.pop_front() if not values.is_empty() else 50


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Original Rule Core Phase 1 tests")
	config = OriginalRuleConfig.new()
	_test_config()
	_test_success_rate()
	_test_results_and_rng()
	_test_resources_and_erosion()
	_test_downed_and_loss()
	_test_growth_and_boundary_knowledge()
	_test_skill_creation_allocation()
	_test_schema_identity_and_migration_guard()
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


func _test_config() -> void:
	_expect(config.is_valid(), "rule config is valid")
	_expect_equal(str(config.values.get("rule_system_id", "")), "original_rule_system_v1", "ruleset ID")
	_expect_equal(config.integer("schema_major"), 2, "schema major")
	_expect_equal(config.integer("base_success_rate"), 30, "base success rate")
	_expect_equal(config.integer("ability_modifier_per_point"), 5, "ability modifier")
	_expect_equal(config.integer("skill_modifier_per_level"), 8, "skill modifier")
	_expect_equal(config.integer("min_success_rate"), 5, "minimum success rate")
	_expect_equal(config.integer("max_success_rate"), 95, "maximum success rate")
	_expect_equal(config.integer("resonance_rate"), 3, "resonance rate")
	_expect_equal(config.integer("erosion_rate"), 3, "erosion rate")
	_expect_equal(config.integer("critical_margin"), 3, "critical margin")
	_expect_equal(config.integer("creation_ability_base"), 3, "creation ability base")
	_expect_equal(config.integer("creation_bonus_points"), 12, "creation bonus points")
	_expect_equal(config.integer("creation_ability_cap"), 8, "creation ability cap")
	_expect_equal(config.integer("skill_min"), 0, "minimum skill level")
	_expect_equal(config.integer("skill_max"), 5, "maximum skill level")
	_expect_equal(config.integer("creation_skill_cap"), 4, "creation skill cap")
	_expect_equal(config.integer("occupation_skill_points"), 10, "occupation skill points")
	_expect_equal(config.integer("free_skill_points"), 5, "free skill points")
	_expect_equal(config.integer("page_fragments_per_page"), 10, "page fragment conversion")


func _test_success_rate() -> void:
	var expected := {
		"easy": 71,
		"normal": 61,
		"hard": 46,
		"extreme": 31,
		"anomalous": 16
	}
	for difficulty_id in expected:
		var result := OriginalSuccessRateCalculator.calculate(
			config, 5, 2, difficulty_id
		)
		_expect_equal(
			int(result.raw_success_rate),
			int(expected[difficulty_id]),
			"raw success rate %s" % difficulty_id
		)
		_expect_equal(
			int(result.final_success_rate),
			int(expected[difficulty_id]),
			"final success rate %s" % difficulty_id
		)
	var minimum := OriginalSuccessRateCalculator.calculate(
		config, 1, 0, "anomalous"
	)
	_expect_equal(int(minimum.raw_success_rate), -20, "minimum raw rate")
	_expect_equal(int(minimum.final_success_rate), 5, "minimum clamp")
	var maximum := OriginalSuccessRateCalculator.calculate(
		config, 10, 5, "easy"
	)
	_expect_equal(int(maximum.raw_success_rate), 120, "maximum raw rate")
	_expect_equal(int(maximum.final_success_rate), 95, "maximum clamp")
	var modified := OriginalSuccessRateCalculator.calculate(
		config, 5, 2, "normal", 10, -5, 7
	)
	_expect_equal(int(modified.raw_success_rate), 73, "all modifiers are included")
	_expect_equal(int(modified.modifiers.equipment), 10, "equipment modifier payload")
	_expect_equal(int(modified.modifiers.status), -5, "status modifier payload")
	_expect_equal(int(modified.modifiers.scenario), 7, "scenario modifier payload")
	_expect_equal(int(modified.modifiers.difficulty), -10, "difficulty modifier payload")


func _test_results_and_rng() -> void:
	var investigator := {
		"abilities": {"sense": 5},
		"skills": {"observation": 2}
	}
	var check := {
		"check_id": "s_test_k1",
		"ability_id": "sense",
		"skill_id": "observation",
		"difficulty": "normal",
		"records_skill_use": true
	}
	var auto_rng := SequenceRandom.new([1])
	var auto_runtime := OriginalRuleRuntime.new(config, auto_rng)
	var automatic_success := check.duplicate(true)
	automatic_success["automatic_success"] = true
	var auto_session := {"used_skill_ids": []}
	var auto_success_result := auto_runtime.resolve_check(
		automatic_success, investigator, auto_session
	)
	_expect_equal(auto_success_result.result, OriginalResultResolver.CONNECTION, "automatic success")
	_expect(bool(auto_success_result.automatic), "automatic success flag")
	_expect_equal(int(auto_success_result.random_value), 0, "automatic success has no random value")
	_expect_equal(auto_rng.calls, 0, "automatic success consumes no RNG")
	_expect(auto_session.used_skill_ids.is_empty(), "automatic success records no used skill")
	var automatic_failure := check.duplicate(true)
	automatic_failure["automatic_failure"] = true
	var auto_failure_result := auto_runtime.resolve_check(
		automatic_failure, investigator, {"used_skill_ids": []}
	)
	_expect_equal(auto_failure_result.result, OriginalResultResolver.SEVERANCE, "automatic failure")
	_expect_equal(auto_rng.calls, 0, "automatic failure consumes no RNG")

	var cases := [
		[3, OriginalResultResolver.RESONANCE],
		[50, OriginalResultResolver.CONNECTION],
		[70, OriginalResultResolver.SEVERANCE],
		[98, OriginalResultResolver.EROSION]
	]
	for case_value in cases:
		var injected := SequenceRandom.new([int(case_value[0])])
		var runtime := OriginalRuleRuntime.new(config, injected)
		var session := {"used_skill_ids": []}
		var result := runtime.resolve_check(check, investigator, session)
		_expect_equal(result.result, case_value[1], "resolved result at %d" % case_value[0])
		_expect_equal(int(result.random_value), int(case_value[0]), "injected RNG value")
		_expect_equal(injected.calls, 1, "RNG called exactly once")
		_expect_equal(int(result.raw_success_rate), 61, "result raw success payload")
		_expect_equal(int(result.final_success_rate), 61, "result final success payload")
		_expect_equal(int(result.schema_major), 2, "result schema major payload")
		_expect_equal(str(result.check_id), "s_test_k1", "result check ID payload")
		_expect_equal(str(result.ability_id), "sense", "result ability payload")
		_expect_equal(str(result.skill_id), "observation", "result skill payload")
		_expect(bool(result.used_skill_registered), "used skill registered")
		_expect_equal(session.used_skill_ids, ["observation"], "only resolved skill stored")

	var margin_rng := SequenceRandom.new([64])
	var margin_result := OriginalRuleRuntime.new(config, margin_rng).resolve_check(
		check, investigator, {"used_skill_ids": []}
	)
	_expect(bool(margin_result.is_critical_margin), "critical margin is detected")
	_expect_equal(margin_result.result, OriginalResultResolver.SEVERANCE, "critical margin does not alter result")
	var outside_margin := OriginalRuleRuntime.new(
		config, SequenceRandom.new([65])
	).resolve_check(check, investigator, {"used_skill_ids": []})
	_expect(not bool(outside_margin.is_critical_margin), "outside critical margin")
	_expect_equal(outside_margin.result, OriginalResultResolver.SEVERANCE, "outside margin result")


func _test_resources_and_erosion() -> void:
	_expect_equal(OriginalInvestigatorCore.vitality_max(config, 5), 20, "vitality calculation")
	_expect_equal(OriginalInvestigatorCore.focus_max(config, 5), 8, "focus calculation")
	var investigator := {
		"abilities": {"body": 5, "will": 5},
		"resources": {},
		"states": [],
		"status": "ACTIVE"
	}
	OriginalInvestigatorCore.initialize_resources(config, investigator)
	_expect_equal(int(investigator.resources.vitality), 20, "initial vitality")
	_expect_equal(int(investigator.resources.max_vitality), 20, "maximum vitality")
	_expect_equal(int(investigator.resources.focus), 8, "initial focus")
	_expect_equal(int(investigator.resources.max_focus), 8, "maximum focus")
	_expect_equal(int(investigator.resources.erosion), 0, "initial erosion")
	_expect_equal(int(investigator.resources.boundary_knowledge), 0, "initial boundary knowledge")
	var thresholds := {
		0: "stable", 24: "stable", 25: "unease", 49: "unease",
		50: "eroding", 74: "eroding", 75: "near_collapse",
		99: "near_collapse", 100: "limit"
	}
	for erosion_value in thresholds:
		_expect_equal(
			OriginalInvestigatorCore.erosion_state(config, erosion_value),
			thresholds[erosion_value],
			"erosion threshold %d" % erosion_value
		)
	investigator.resources.erosion = 99
	var before_limit := OriginalInvestigatorCore.modify_erosion(
		config, investigator, 0
	)
	_expect_equal(int(before_limit.after), 99, "erosion remains 99")
	_expect(not bool(before_limit.breakpoint_triggered), "99 does not trigger breakpoint")
	var limit := OriginalInvestigatorCore.modify_erosion(config, investigator, 1)
	_expect_equal(int(limit.after), 100, "erosion reaches 100")
	_expect_equal(str(limit.event), "erosion_breakpoint", "erosion breakpoint event")
	_expect(bool(limit.breakpoint_triggered), "erosion breakpoint triggered")
	_expect(bool(limit.fallback_collapse_applied), "fallback erosion collapse")
	_expect(OriginalInvestigatorCore.EROSION_COLLAPSE in investigator.states, "collapse state applied")
	_expect(not OriginalInvestigatorCore.can_take_normal_action(investigator), "collapse blocks normal action")
	var repeated := OriginalInvestigatorCore.modify_erosion(config, investigator, 5)
	_expect(not bool(repeated.breakpoint_triggered), "breakpoint is not duplicated")
	_expect(not OriginalInvestigatorCore.clear_erosion_collapse(investigator, false), "collapse needs explicit recovery")
	_expect(OriginalInvestigatorCore.clear_erosion_collapse(investigator, true), "collapse can be explicitly recovered")
	_expect(OriginalInvestigatorCore.can_take_normal_action(investigator), "action restored after collapse recovery")

	var handled := {
		"abilities": {"body": 3, "will": 3},
		"resources": {"erosion": 99},
		"states": [],
		"status": "ACTIVE"
	}
	var handled_result := OriginalInvestigatorCore.modify_erosion(
		config, handled, 1, true
	)
	_expect(bool(handled_result.scenario_handler_priority), "scenario erosion handler has priority")
	_expect(not bool(handled_result.fallback_collapse_applied), "handler suppresses fallback collapse")
	_expect(OriginalInvestigatorCore.EROSION_COLLAPSE not in handled.states, "handler leaves collapse to scenario")


func _test_downed_and_loss() -> void:
	var investigator := {
		"abilities": {"body": 4, "will": 4},
		"resources": {"vitality": 2},
		"states": [],
		"status": "ACTIVE",
		"growth_points": 7
	}
	var downed := OriginalInvestigatorCore.modify_vitality(
		config, investigator, -20
	)
	_expect_equal(int(downed.after), 0, "vitality cannot go below zero")
	_expect(bool(downed.entered_downed), "downed transition")
	_expect(OriginalInvestigatorCore.DOWNED in investigator.states, "downed state stored")
	_expect(not OriginalInvestigatorCore.can_take_normal_action(investigator), "downed blocks action")
	_expect_equal(OriginalInvestigatorCore.resolve_unrecovered_loss(investigator), OriginalLossReason.DEATH, "unrecovered downed death reason")
	_expect(not OriginalInvestigatorCore.recover_downed(config, investigator, false), "downed recovery must be explicit")
	_expect(OriginalInvestigatorCore.recover_downed(config, investigator, true, true), "explicit downed recovery")
	_expect_equal(int(investigator.resources.vitality), 1, "downed recovery vitality")
	_expect(OriginalInvestigatorCore.DOWNED not in investigator.states, "downed removed on recovery")
	_expect(OriginalInvestigatorCore.CRITICAL_INJURY in investigator.states, "critical injury can be added")
	_expect(OriginalInvestigatorCore.can_take_normal_action(investigator), "recovered investigator can act")

	var lost := {
		"states": [OriginalInvestigatorCore.DOWNED],
		"status": "ACTIVE",
		"growth_points": 9
	}
	_expect(OriginalInvestigatorCore.finalize_unrecovered_loss(lost), "unrecovered downed finalizes loss")
	_expect_equal(str(lost.status), "LOST", "lost status")
	_expect_equal(str(lost.loss_reason), OriginalLossReason.DEATH, "death loss reason stored")
	_expect_equal(int(lost.growth_points), 0, "growth points disappear on loss")
	var eroded := {
		"states": [OriginalInvestigatorCore.EROSION_COLLAPSE],
		"status": "ACTIVE",
		"growth_points": 4
	}
	_expect_equal(OriginalInvestigatorCore.resolve_unrecovered_loss(eroded), OriginalLossReason.EROSION_TRANSFORMATION, "erosion collapse loss reason")
	_expect(OriginalInvestigatorCore.finalize_unrecovered_loss(eroded), "erosion collapse finalizes loss")
	_expect_equal(str(eroded.loss_reason), OriginalLossReason.EROSION_TRANSFORMATION, "erosion transformation stored")
	for reason in OriginalLossReason.ALL:
		_expect(OriginalLossReason.is_valid(reason), "valid loss reason %s" % reason)
	_expect(not OriginalLossReason.is_valid("unknown"), "unknown loss reason rejected")


func _test_growth_and_boundary_knowledge() -> void:
	var investigator := {
		"skills": {"observation": 0, "listening": 4},
		"growth_points": 0,
		"resources": {"boundary_knowledge": 0}
	}
	_expect_equal(OriginalGrowthCore.add_growth_points(investigator, 3), 3, "growth points awarded")
	_expect_equal(OriginalGrowthCore.add_growth_points(investigator, 2), 5, "growth points carry over")
	for level in range(0, 5):
		var expected_costs := [1, 2, 3, 5, 8]
		_expect_equal(
			OriginalGrowthCore.growth_cost(config, level),
			expected_costs[level],
			"growth cost level %d" % level
		)
	_expect(OriginalGrowthCore.is_creation_level_valid(config, 4), "creation permits level 4")
	_expect(not OriginalGrowthCore.is_creation_level_valid(config, 5), "creation rejects level 5")
	var session_one := {"used_skill_ids": []}
	_expect(OriginalGrowthCore.register_used_skill(session_one, "observation"), "used skill registered")
	_expect(not OriginalGrowthCore.register_used_skill(session_one, "observation"), "used skill deduplicated")
	_expect_equal(session_one.used_skill_ids, ["observation"], "scenario used skill list")
	_expect(OriginalGrowthCore.can_grow(config, investigator, session_one, "observation"), "used skill can grow")
	var first_growth := OriginalGrowthCore.spend_for_skill(
		config, investigator, session_one, "observation"
	)
	_expect(bool(first_growth.applied), "growth applied")
	_expect_equal(int(investigator.skills.observation), 1, "skill level increased")
	_expect_equal(int(investigator.growth_points), 4, "growth cost deducted")
	var next_session := {"used_skill_ids": []}
	_expect(not OriginalGrowthCore.can_grow(config, investigator, next_session, "observation"), "past usage is not permanent eligibility")
	_expect(not bool(OriginalGrowthCore.spend_for_skill(config, investigator, next_session, "observation").applied), "unused current scenario skill cannot grow")
	_expect(OriginalGrowthCore.register_used_skill(next_session, "listening"), "level 4 skill usage")
	investigator.growth_points = 8
	_expect(OriginalGrowthCore.can_grow(config, investigator, next_session, "listening"), "level 4 can grow with 8 points")
	var level_five := OriginalGrowthCore.spend_for_skill(
		config, investigator, next_session, "listening"
	)
	_expect_equal(int(level_five.after), 5, "growth can reach level 5")
	_expect_equal(int(investigator.skills.listening), 5, "level 5 stored")
	investigator.growth_points = 100
	_expect(not OriginalGrowthCore.can_grow(config, investigator, next_session, "listening"), "skill level 5 is maximum")
	_expect(not OriginalGrowthCore.register_used_skill(next_session, "boundary_knowledge"), "boundary knowledge is not a normal skill")
	_expect(not OriginalGrowthCore.can_grow(config, investigator, next_session, "boundary_knowledge"), "boundary knowledge cannot use growth points")
	var no_reason := OriginalBoundaryKnowledge.add_from_special_source(
		config, investigator, 1, ""
	)
	_expect(not bool(no_reason.applied), "boundary knowledge requires a reason")
	var special := OriginalBoundaryKnowledge.add_from_special_source(
		config, investigator, 2, "禁書の体系を理解した"
	)
	_expect(bool(special.applied), "special source adds boundary knowledge")
	_expect_equal(int(investigator.resources.boundary_knowledge), 2, "boundary knowledge stored")
	OriginalBoundaryKnowledge.add_from_special_source(
		config, investigator, 100, "特殊エンディング"
	)
	_expect_equal(int(investigator.resources.boundary_knowledge), 10, "boundary knowledge maximum")


func _test_skill_creation_allocation() -> void:
	var state := OriginalSkillAllocationCore.create_state()
	var occupation_skills := ["investigation", "medicine", "persuasion"]
	var normal_skills := ["investigation", "medicine", "persuasion", "stealth"]
	var occupation_result := OriginalSkillAllocationCore.set_allocation(
		config, state, "investigation", "occupation", 4,
		occupation_skills, normal_skills
	)
	_expect(bool(occupation_result.applied), "occupation points apply to allowed skill")
	_expect_equal(OriginalSkillAllocationCore.skill_level(state, "investigation"), 4, "creation skill level")
	var cap_failure := OriginalSkillAllocationCore.set_allocation(
		config, state, "investigation", "free", 1,
		occupation_skills, normal_skills
	)
	_expect(not bool(cap_failure.applied), "combined allocation cannot exceed creation Lv4")
	_expect_equal(OriginalSkillAllocationCore.skill_level(state, "investigation"), 4, "failed allocation is atomic")
	var unauthorized := OriginalSkillAllocationCore.set_allocation(
		config, state, "stealth", "occupation", 1,
		occupation_skills, normal_skills
	)
	_expect(not bool(unauthorized.applied), "occupation points reject unauthorized skill")
	var free_result := OriginalSkillAllocationCore.set_allocation(
		config, state, "stealth", "free", 4,
		occupation_skills, normal_skills
	)
	_expect(bool(free_result.applied), "free points apply to normal skill")
	var boundary_failure := OriginalSkillAllocationCore.set_allocation(
		config, state, "boundary_knowledge", "free", 1,
		occupation_skills, normal_skills
	)
	_expect(not bool(boundary_failure.applied), "boundary knowledge rejects normal allocation")
	_expect(bool(OriginalSkillAllocationCore.set_allocation(
		config, state, "medicine", "occupation", 3,
		occupation_skills, normal_skills
	).applied), "second occupation allocation")
	_expect(bool(OriginalSkillAllocationCore.set_allocation(
		config, state, "persuasion", "occupation", 3,
		occupation_skills, normal_skills
	).applied), "occupation pool reaches ten")
	_expect(bool(OriginalSkillAllocationCore.set_allocation(
		config, state, "persuasion", "free", 1,
		occupation_skills, normal_skills
	).applied), "free pool reaches five")
	var final_result := OriginalSkillAllocationCore.validate_final(config, state)
	_expect(bool(final_result.valid), "complete skill allocation validates")
	_expect_equal(int(final_result.occupation_points_used), 10, "occupation pool uses ten")
	_expect_equal(int(final_result.free_points_used), 5, "free pool uses five")
	var over_pool := OriginalSkillAllocationCore.set_allocation(
		config, state, "medicine", "free", 2,
		occupation_skills, normal_skills
	)
	_expect(not bool(over_pool.applied), "free pool cannot exceed five")


func _test_schema_identity_and_migration_guard() -> void:
	_expect_equal(ScenarioIdentity.schema_major("1.0"), 1, "v1 schema major")
	_expect_equal(ScenarioIdentity.schema_major("2.0"), 2, "v2 schema major")
	_expect_equal(ScenarioIdentity.schema_major("v2.3"), 2, "prefixed schema major")
	_expect_equal(ScenarioIdentity.schema_major(""), 1, "missing schema defaults to v1")
	_expect_equal(ScenarioIdentity.key("SCN_001", 1), "v1:SCN_001", "v1 scenario identity")
	_expect_equal(ScenarioIdentity.key("SCN_001", 2), "v2:SCN_001", "v2 scenario identity")
	var old_session := {
		"scenario_id": "SCN_001",
		"scenario_version": "v0.2",
		"session_state": "ACTIVE",
		"scenario_snapshot": {
			"scenario_id": "SCN_001",
			"schema_version": "1.0",
			"scenario_version": "v0.2",
			"checks": [],
			"scenes": [],
			"statuses": []
		},
		"flags": {},
		"roll_history": [],
		"event_log": [],
		"pending_rolls": []
	}
	_expect_equal(ScenarioIdentity.session_schema_major(old_session), 1, "old save missing major is v1")
	_expect(ScenarioIdentity.ensure_session_schema_major(old_session), "old save schema major migrated")
	_expect_equal(int(old_session.schema_major), 1, "old save stores v1 major")
	_expect(not ScenarioIdentity.ensure_session_schema_major(old_session), "schema major migration is idempotent")
	var v2_scenario := {
		"scenario_id": "SCN_001",
		"schema_version": "2.0",
		"scenario_version": "v2.0"
	}
	_expect(not ScenarioIdentity.can_auto_migrate(old_session, v2_scenario), "cross-major migration blocked")
	ScenarioMigration.migrate_session(old_session, v2_scenario)
	_expect_equal(str(old_session.scenario_version), "v0.2", "cross-major scenario version unchanged")
	_expect_equal(str(old_session.scenario_snapshot.schema_version), "1.0", "cross-major snapshot unchanged")
	var v1_latest := {
		"scenario_id": "SCN_001",
		"schema_version": "1.0",
		"scenario_version": "v0.3",
		"checks": [],
		"scenes": [],
		"statuses": []
	}
	_expect(ScenarioIdentity.can_auto_migrate(old_session, v1_latest), "same-major migration allowed")
	_expect(ScenarioMigration.migrate_session(old_session, v1_latest), "same-major migration applied")
	_expect_equal(str(old_session.scenario_version), "v0.3", "same-major version upgraded")
	var created := ModelFactory.new_scenario_session(v1_latest, "investigator_test")
	_expect_equal(int(created.schema_major), 1, "new v1 session stores schema major")
	var repository := ScenarioRepository.new()
	repository.load_all()
	_expect(not repository.get_scenario("SCN_001").is_empty(), "legacy repository lookup retained")
	_expect(not repository.get_scenario_by_identity("SCN_001", 1).is_empty(), "identity repository lookup")
	_expect(not repository.get_scenario_by_identity("SCN_001", 2).is_empty(), "formal v2 identity coexists separately")
