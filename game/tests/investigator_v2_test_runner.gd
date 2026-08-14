extends SceneTree

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalOccupationCatalog = preload("res://scripts/rules/v2/original_occupation_catalog.gd")
const OriginalAbilityAllocationCore = preload("res://scripts/rules/v2/original_ability_allocation_core.gd")
const OriginalSkillAllocationCore = preload("res://scripts/rules/v2/original_skill_allocation_core.gd")
const OriginalInvestigatorValidator = preload("res://scripts/rules/v2/original_investigator_validator.gd")
const OriginalInvestigatorDraft = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const OriginalInvestigatorSnapshot = preload("res://scripts/rules/v2/original_investigator_snapshot.gd")
const OriginalSkillCheckSelection = preload("res://scripts/rules/v2/original_skill_check_selection.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalBoundaryKnowledge = preload("res://scripts/rules/v2/original_boundary_knowledge.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")

var assertions := 0
var failures: Array[String] = []
var config: OriginalRuleConfig
var skills: OriginalSkillCatalog
var occupations: OriginalOccupationCatalog
var drafts: OriginalInvestigatorDraft
var validator: OriginalInvestigatorValidator


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Original Investigator Model Phase 2 tests")
	config = OriginalRuleConfig.new()
	skills = OriginalSkillCatalog.new()
	occupations = OriginalOccupationCatalog.new(skills)
	drafts = OriginalInvestigatorDraft.new(config, skills, occupations)
	validator = OriginalInvestigatorValidator.new(config, skills, occupations)
	_test_skill_master()
	_test_occupation_master()
	_test_draft_and_abilities()
	_test_skill_allocations_and_finalize()
	_test_validation_rejections()
	_test_snapshot_round_trip_and_protagonist_separation()
	_test_skill_any_selection_shape()
	_test_phase1_core_on_structured_investigator()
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


func _test_skill_master() -> void:
	_expect(skills.is_valid(), "skill master validates: %s" % [skills.errors])
	_expect_equal(skills.schema_major, 2, "skill master schema major")
	_expect_equal(skills.skills.size(), 21, "skill master count")
	_expect_equal(skills.all_skill_ids().size(), 21, "skill IDs are unique")
	_expect(not skills.has_skill("boundary_knowledge"), "boundary knowledge is separate")
	for skill in skills.skills:
		var skill_id := str(skill.get("id", ""))
		_expect(not skill_id.is_empty(), "skill ID exists")
		_expect(str(skill.get("display_name", "")).length() > 0, "skill display name %s" % skill_id)
		_expect(str(skill.get("ability_id", "")) in OriginalSkillCatalog.ABILITY_IDS, "skill ability %s" % skill_id)
		_expect(str(skill.get("category", "")) in OriginalSkillCatalog.ABILITY_IDS, "skill category %s" % skill_id)
		_expect_equal(int(skill.get("min_level", -1)), 0, "skill min %s" % skill_id)
		_expect_equal(int(skill.get("max_level", -1)), 5, "skill max %s" % skill_id)
		_expect(skill.get("creation_allowed") is bool, "creation flag type %s" % skill_id)
		_expect(skill.get("growth_allowed") is bool, "growth flag type %s" % skill_id)
		_expect(bool(skill.get("creation_allowed", false)), "creation allowed %s" % skill_id)
		_expect(bool(skill.get("growth_allowed", false)), "growth allowed %s" % skill_id)
		_expect(str(skill.get("description", "")).length() > 0, "skill description %s" % skill_id)
		var snapshot := skills.snapshot_for(skill_id)
		_expect_equal(str(snapshot.get("ability_id", "")), str(skill.get("ability_id", "")), "skill snapshot ability %s" % skill_id)
	var duplicate_data := {
		"schema_major": 2,
		"master_version": "test",
		"skills": [skills.skills[0].duplicate(true), skills.skills[0].duplicate(true)]
	}
	_expect(not OriginalSkillCatalog.new("", duplicate_data).is_valid(), "duplicate skill IDs rejected")
	var invalid_ability := skills.skills[0].duplicate(true)
	invalid_ability["ability_id"] = "luck"
	_expect(not OriginalSkillCatalog.new("", {
		"schema_major": 2, "master_version": "test", "skills": [invalid_ability]
	}).is_valid(), "unknown skill ability rejected")
	var boundary_skill := skills.skills[0].duplicate(true)
	boundary_skill["id"] = "boundary_knowledge"
	_expect(not OriginalSkillCatalog.new("", {
		"schema_major": 2, "master_version": "test", "skills": [boundary_skill]
	}).is_valid(), "boundary knowledge master entry rejected")


func _test_occupation_master() -> void:
	_expect(occupations.is_valid(), "occupation master validates: %s" % [occupations.errors])
	_expect_equal(occupations.schema_major, 2, "occupation master schema major")
	_expect_equal(occupations.occupations.size(), 12, "occupation count")
	_expect_equal(occupations.all_occupation_ids().size(), 12, "occupation IDs unique")
	for occupation in occupations.occupations:
		var occupation_id := str(occupation.get("id", ""))
		_expect(not occupation_id.is_empty(), "occupation ID")
		_expect(str(occupation.get("display_name", "")).length() > 0, "occupation display %s" % occupation_id)
		_expect(str(occupation.get("description", "")).length() > 0, "occupation description %s" % occupation_id)
		_expect(occupation.get("allowed_occupation_skills") is Array, "allowed list %s" % occupation_id)
		_expect(occupation.get("recommended_skills") is Array, "recommended list %s" % occupation_id)
		_expect(occupation.get("optional_skill_groups") is Array, "optional groups %s" % occupation_id)
		_expect(int(occupation.get("free_slots", -1)) >= 0, "free slots %s" % occupation_id)
		for skill_id_value in occupation.get("allowed_occupation_skills", []):
			var skill_id := str(skill_id_value)
			_expect(skills.has_skill(skill_id), "occupation skill exists %s:%s" % [occupation_id, skill_id])
			_expect(bool(skills.get_skill(skill_id).get("creation_allowed", false)), "occupation skill allocatable %s:%s" % [occupation_id, skill_id])
		for skill_id_value in occupation.get("recommended_skills", []):
			_expect(skill_id_value in occupation.get("allowed_occupation_skills", []), "recommendation is allowed %s" % occupation_id)
	var invalid_occupation := occupations.occupations[0].duplicate(true)
	invalid_occupation["id"] = "invalid"
	invalid_occupation["allowed_occupation_skills"] = ["unknown_skill"]
	invalid_occupation["recommended_skills"] = []
	invalid_occupation["optional_skill_groups"] = []
	_expect(not OriginalOccupationCatalog.new(skills, "", {
		"schema_major": 2, "master_version": "test", "occupations": [invalid_occupation]
	}).is_valid(), "unknown occupation skill rejected")


func _test_draft_and_abilities() -> void:
	_expect_equal(config.integer("investigator_name_max_length"), 30, "name length is data-driven")
	_expect_equal(config.integer("investigator_age_min"), 18, "minimum age is data-driven")
	_expect_equal(config.integer("investigator_age_max"), 90, "maximum age is data-driven")
	var draft := drafts.create()
	_expect_equal(int(draft.schema_major), 2, "draft schema major")
	_expect_equal(int(draft.age), 28, "draft default age")
	for ability_id in OriginalAbilityAllocationCore.ABILITY_IDS:
		_expect_equal(int(draft.abilities.get(ability_id, 0)), 3, "ability starts at 3: %s" % ability_id)
	_expect_equal(drafts.ability_points_remaining(draft), 12, "twelve bonus points initially")
	_expect(not drafts.can_finalize(draft), "empty draft cannot finalize")
	var draft_validation := drafts.validate_draft(draft)
	_expect(bool(draft_validation.valid), "incomplete draft remains structurally valid")
	_expect(not bool(draft_validation.complete), "incomplete draft is not complete")
	_expect(drafts.set_name(draft, "  雨宮 澪  "), "Japanese name accepted")
	_expect(not drafts.set_name(draft, "あ".repeat(31)), "name over 30 rejected")
	_expect_equal(str(draft.name), "  雨宮 澪  ", "rejected name does not replace draft")
	_expect(drafts.set_age(draft, 18), "minimum age accepted")
	_expect(drafts.set_age(draft, 90), "maximum age accepted")
	_expect(not drafts.set_age(draft, 17), "age below minimum rejected")
	_expect(not drafts.set_age(draft, 91), "age above maximum rejected")
	_expect(drafts.set_age(draft, 28), "age restored")
	_expect(not drafts.decrease_ability(draft, "body"), "abilities cannot fall below base")
	for unused in range(5):
		_expect(drafts.increase_ability(draft, "body"), "body allocation")
	_expect_equal(int(draft.abilities.body), 8, "creation ability cap 8")
	_expect(not drafts.increase_ability(draft, "body"), "cannot exceed ability cap")
	for unused in range(5):
		_expect(drafts.increase_ability(draft, "will"), "will allocation")
	for unused in range(2):
		_expect(drafts.increase_ability(draft, "sense"), "sense allocation")
	_expect_equal(drafts.ability_points_remaining(draft), 0, "all ability points used")
	_expect(not drafts.increase_ability(draft, "social"), "cannot exceed total bonus pool")
	var ability_validation := OriginalAbilityAllocationCore.validate_final(config, draft.abilities)
	_expect(bool(ability_validation.valid), "final abilities validate")
	_expect_equal(int(ability_validation.total), 30, "final ability total 30")
	_expect(drafts.decrease_ability(draft, "sense"), "allocated ability can decrease")
	_expect(not drafts.can_finalize(draft), "missing ability point prevents finalize")
	_expect(drafts.increase_ability(draft, "sense"), "ability point restored")
	drafts.reset_abilities(draft)
	_expect_equal(drafts.ability_points_remaining(draft), 12, "ability reset")


func _test_skill_allocations_and_finalize() -> void:
	var draft := _make_complete_draft()
	_expect(drafts.can_finalize(draft), "complete draft can finalize")
	_expect_equal(drafts.occupation_points_remaining(draft), 0, "occupation ten points used")
	_expect_equal(drafts.free_points_remaining(draft), 0, "free five points used")
	var result := drafts.finalize(draft, "investigator_v2_test", "2026-08-13T12:00:00Z")
	_expect(bool(result.success), "draft finalizes: %s" % [result.get("errors", [])])
	var investigator: Dictionary = result.get("investigator", {})
	_expect(bool(validator.validate_investigator(investigator).valid), "created investigator validates")
	_expect_equal(int(investigator.schema_major), 2, "investigator schema major")
	_expect_equal(str(investigator.ruleset_id), "original_rule_system_v1", "investigator ruleset")
	_expect_equal(str(investigator.name), "雨宮 澪", "name trimmed at finalize")
	_expect_equal(int(investigator.age), 28, "age stored")
	_expect_equal(str(investigator.occupation_id), "journalist", "occupation ID stored")
	_expect_equal(str(investigator.occupation_display_name), "記者", "occupation display stored")
	_expect_equal(int(investigator.skills.investigation.level), 4, "occupation and free points stack")
	_expect_equal(int(investigator.skills.investigation.occupation_points), 3, "occupation breakdown stored")
	_expect_equal(int(investigator.skills.investigation.free_points), 1, "free breakdown stored")
	_expect_equal(int(investigator.skills.investigation.growth_levels), 0, "growth levels start zero")
	_expect_equal(int(investigator.skills.investigation.growth_points_spent), 0, "growth spend starts zero")
	_expect_equal(int(investigator.skills.stealth.level), 4, "free skill level stored")
	_expect_equal(int(investigator.skills.medicine.level), 0, "unallocated master skill snapshotted")
	_expect_equal(investigator.skills.size(), 21, "all master skills stored self-contained")
	_expect_equal(int(investigator.derived.vitality_max), 26, "vitality max from body 8")
	_expect_equal(int(investigator.derived.vitality_current), 26, "vitality current initialized")
	_expect_equal(int(investigator.derived.focus_max), 11, "focus max from will 8")
	_expect_equal(int(investigator.derived.focus_current), 11, "focus current initialized")
	_expect_equal(int(investigator.derived.erosion), 0, "erosion initialized")
	_expect_equal(int(investigator.derived.boundary_knowledge), 0, "boundary initialized")
	_expect_equal(int(investigator.progression.unspent_growth_points), 0, "growth points initialized")
	_expect_equal(investigator.progression.used_skills_current_scenario, [], "used skill session starts empty")
	_expect(not bool(investigator.loss.is_lost), "loss starts false")
	_expect_equal(str(investigator.loss.loss_reason), "", "loss reason starts empty")
	_expect(investigator.inventory is Dictionary, "inventory is structured")
	_expect(investigator.inventory.tools is Array, "tool slots are array")
	_expect(investigator.inventory.consumables is Array, "consumables are array")
	_expect(investigator.magic.learned_magic_ids is Array, "magic IDs are array")
	_expect(investigator.statuses is Array, "statuses are array")
	_expect(investigator.scenario_history is Array, "scenario history is array")


func _test_validation_rejections() -> void:
	var draft := drafts.create()
	_expect(drafts.set_name(draft, "Test"), "name set")
	_expect(drafts.set_occupation(draft, "journalist"), "occupation set")
	_complete_abilities(draft)
	var outside := drafts.allocate_occupation_skill(draft, "melee", 1)
	_expect(not bool(outside.applied), "occupation point outside allowed list rejected")
	var boundary := drafts.allocate_free_skill(draft, "boundary_knowledge", 1)
	_expect(not bool(boundary.applied), "boundary knowledge allocation rejected")
	_expect(bool(drafts.allocate_occupation_skill(draft, "investigation", 4).applied), "occupation allocation to cap")
	var level_five := drafts.allocate_free_skill(draft, "investigation", 1)
	_expect(not bool(level_five.applied), "creation Lv5 rejected")
	_expect(not drafts.can_finalize(draft), "unused skill points prevent finalize")
	var unfinished := drafts.finalize(draft, "invalid", "2026-08-13T12:00:00Z")
	_expect(not bool(unfinished.success), "factory refuses unfinished draft")
	var corrupted := _make_complete_draft()
	corrupted.skill_allocations.occupation_allocations["unknown"] = 1
	corrupted.skill_allocations.occupation_allocations["persuasion"] = 1
	var unknown_validation := validator.validate_final_draft(corrupted)
	_expect(not bool(unknown_validation.valid), "unknown skill rejected")
	_expect("unknown_skill:unknown" in unknown_validation.errors, "unknown skill error reported")
	var negative := _make_complete_draft()
	negative.skill_allocations.free_allocations["stealth"] = -1
	var negative_validation := validator.validate_final_draft(negative)
	_expect(not bool(negative_validation.valid), "negative allocation rejected")
	_expect("negative_skill_allocation:stealth" in negative_validation.errors, "negative allocation error reported")
	var mismatch_result := drafts.finalize(_make_complete_draft(), "investigator_mismatch", "2026-08-13T12:00:00Z")
	var mismatch: Dictionary = mismatch_result.investigator
	mismatch.skills.observation.level = 2
	_expect(not bool(validator.validate_investigator(mismatch).valid), "skill level breakdown mismatch rejected")


func _test_snapshot_round_trip_and_protagonist_separation() -> void:
	var protagonist := {
		"player_id": "player_test",
		"nox_affinity": 7,
		"page_fragments": 9,
		"page": 2,
		"scenario_unlocks": ["SCN_001"],
		"ending_archive": ["e_return"],
		"encyclopedia": ["entry_test"]
	}
	var protagonist_before := protagonist.duplicate(true)
	var result := drafts.finalize(_make_complete_draft(), "investigator_roundtrip", "2026-08-13T12:00:00Z")
	_expect(bool(result.success), "roundtrip investigator created")
	_expect_equal(protagonist, protagonist_before, "factory does not mutate protagonist")
	var original: Dictionary = result.investigator
	var encoded := OriginalInvestigatorSnapshot.serialize(original)
	_expect(not encoded.is_empty(), "snapshot serialized")
	var decoded := OriginalInvestigatorSnapshot.deserialize(encoded, validator)
	_expect(bool(decoded.success), "snapshot deserialized: %s" % [decoded.get("errors", [])])
	var loaded: Dictionary = decoded.investigator
	_expect_equal(int(loaded.schema_major), 2, "roundtrip schema major")
	_expect_equal(loaded.abilities, original.abilities, "roundtrip abilities")
	_expect_equal(str(loaded.occupation_id), str(original.occupation_id), "roundtrip occupation")
	_expect_equal(str(loaded.occupation_display_name), str(original.occupation_display_name), "roundtrip occupation display")
	_expect_equal(loaded.skills, original.skills, "roundtrip skill breakdown")
	_expect_equal(loaded.derived, original.derived, "roundtrip derived values")
	loaded.skills.observation.master_snapshot.display_name = "旧版の観察名"
	var changed_master_roundtrip := OriginalInvestigatorSnapshot.deserialize(
		OriginalInvestigatorSnapshot.serialize(loaded), validator
	)
	_expect(bool(changed_master_roundtrip.success), "snapshot loads independently of display master")
	_expect_equal(str(changed_master_roundtrip.investigator.skills.observation.master_snapshot.display_name), "旧版の観察名", "snapshotted display metadata retained")
	var v1_like := original.duplicate(true)
	v1_like.erase("schema_major")
	_expect(not bool(OriginalInvestigatorSnapshot.deserialize(
		OriginalInvestigatorSnapshot.serialize(v1_like), validator
	).success), "v2 snapshot requires schema major")


func _test_skill_any_selection_shape() -> void:
	var result := drafts.finalize(_make_complete_draft(), "investigator_selection", "2026-08-13T12:00:00Z")
	var investigator: Dictionary = result.investigator
	var selection := OriginalSkillCheckSelection.build(
		config,
		skills,
		investigator,
		["observation", "investigation", "unknown", "observation"],
		"investigation",
		"normal",
		5
	)
	_expect_equal(selection.candidate_skill_ids, ["observation", "investigation"], "skill_any candidates normalized")
	_expect_equal(selection.candidates.size(), 2, "skill_any candidate records")
	_expect_equal(str(selection.selected_skill_id), "investigation", "skill_any selected skill")
	_expect_equal(str(selection.selected_ability_id), "intellect", "skill_any selected ability")
	_expect_equal(int(selection.selected_skill_level), 4, "skill_any selected level")
	_expect_equal(int(selection.raw_success_rate), 72, "skill_any raw success rate")
	_expect_equal(int(selection.final_success_rate), 72, "skill_any final success rate")
	var none := OriginalSkillCheckSelection.build(
		config, skills, investigator, ["observation"], "medicine"
	)
	_expect_equal(str(none.selected_skill_id), "", "selection outside candidates rejected")
	_expect_equal(int(none.final_success_rate), 0, "unselected success rate remains empty")


func _test_phase1_core_on_structured_investigator() -> void:
	var result := drafts.finalize(_make_complete_draft(), "investigator_core_bridge", "2026-08-13T12:00:00Z")
	var investigator: Dictionary = result.investigator
	_expect_equal(OriginalGrowthCore.add_growth_points(investigator, 5), 5, "structured growth points awarded")
	_expect_equal(int(investigator.progression.unspent_growth_points), 5, "structured growth points stored")
	_expect(OriginalGrowthCore.register_used_skill(investigator, "observation"), "structured used skill registered")
	_expect_equal(investigator.progression.used_skills_current_scenario, ["observation"], "structured used skill stored")
	_expect(OriginalGrowthCore.can_grow(config, investigator, investigator, "observation"), "structured skill can grow")
	var growth := OriginalGrowthCore.spend_for_skill(config, investigator, investigator, "observation")
	_expect(bool(growth.applied), "structured growth applied")
	_expect_equal(int(investigator.skills.observation.level), 4, "structured skill level increased")
	_expect_equal(int(investigator.skills.observation.growth_levels), 1, "growth level source tracked")
	_expect_equal(int(investigator.skills.observation.growth_points_spent), 5, "growth point spend tracked")
	_expect_equal(int(investigator.progression.unspent_growth_points), 0, "structured growth cost deducted")
	var boundary := OriginalBoundaryKnowledge.add_from_special_source(
		config, investigator, 2, "体系的な真相理解"
	)
	_expect(bool(boundary.applied), "structured boundary knowledge applied")
	_expect_equal(int(investigator.derived.boundary_knowledge), 2, "structured boundary knowledge stored")
	var downed := OriginalInvestigatorCore.modify_vitality(config, investigator, -999)
	_expect(bool(downed.entered_downed), "structured investigator enters downed")
	_expect_equal(int(investigator.derived.vitality_current), 0, "structured vitality reaches zero")
	_expect("downed" in investigator.statuses, "downed stored in statuses")
	_expect(not OriginalInvestigatorCore.can_take_normal_action(investigator), "downed structured investigator cannot act")
	_expect(OriginalInvestigatorCore.recover_downed(config, investigator, true, true), "structured downed recovery")
	_expect_equal(int(investigator.derived.vitality_current), 1, "structured recovery vitality one")
	_expect("critical_injury" in investigator.statuses, "structured critical injury stored")
	OriginalGrowthCore.add_growth_points(investigator, 8)
	_expect(OriginalLossReason.mark_lost(
		investigator, OriginalLossReason.DISAPPEARANCE,
		"2026-08-13T13:00:00Z", "SCN_V2_TEST"
	), "structured loss applied")
	_expect(bool(investigator.loss.is_lost), "structured loss flag")
	_expect_equal(str(investigator.loss.loss_reason), OriginalLossReason.DISAPPEARANCE, "structured loss reason")
	_expect_equal(str(investigator.loss.lost_scenario_id), "SCN_V2_TEST", "structured loss scenario")
	_expect_equal(int(investigator.progression.unspent_growth_points), 0, "loss erases structured growth points")
	_expect(not OriginalInvestigatorCore.can_take_normal_action(investigator), "lost structured investigator cannot act")


func _make_complete_draft() -> Dictionary:
	var draft := drafts.create()
	drafts.set_name(draft, "  雨宮 澪  ")
	drafts.set_age(draft, 28)
	drafts.set_occupation(draft, "journalist")
	_complete_abilities(draft)
	drafts.allocate_occupation_skill(draft, "investigation", 3)
	drafts.allocate_occupation_skill(draft, "observation", 3)
	drafts.allocate_occupation_skill(draft, "persuasion", 2)
	drafts.allocate_occupation_skill(draft, "psychology", 2)
	drafts.allocate_free_skill(draft, "investigation", 1)
	drafts.allocate_free_skill(draft, "stealth", 4)
	return draft


func _complete_abilities(draft: Dictionary) -> void:
	for unused in range(5):
		drafts.increase_ability(draft, "body")
	for unused in range(5):
		drafts.increase_ability(draft, "will")
	for unused in range(2):
		drafts.increase_ability(draft, "sense")
