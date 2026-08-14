extends SceneTree

const SaveV2Model = preload("res://scripts/save/v2/save_v2_model.gd")
const SaveV2Validator = preload("res://scripts/save/v2/save_v2_validator.gd")
const LegacySaveLoader = preload("res://scripts/save/v2/legacy_save_loader.gd")
const SaveV2Loader = preload("res://scripts/save/v2/save_v2_loader.gd")
const SaveDispatcher = preload("res://scripts/save/v2/save_dispatcher.gd")
const InvestigatorRegistryService = preload("res://scripts/save/v2/investigator_registry_service.gd")
const SafeSaveV2Service = preload("res://scripts/save/v2/safe_save_v2_service.gd")
const SaveV2Facade = preload("res://scripts/save/v2/save_v2_facade.gd")
const OriginalInvestigatorDraft = preload("res://scripts/rules/v2/original_investigator_draft.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")
const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")

const TEST_SAVE_PATH := "user://tests/save_v2_phase3.json"

var assertions := 0
var failures: Array[String] = []
var dispatcher := SaveDispatcher.new()
var validator := SaveV2Validator.new()
var registry := InvestigatorRegistryService.new()
var drafts := OriginalInvestigatorDraft.new()


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("Save / Player / Investigator Phase 3 tests")
	_cleanup()
	_test_new_save_and_protagonist()
	_test_facade_entry_point()
	_test_dispatcher_and_legacy_migration()
	_test_v2_investigator_registration_and_roundtrip()
	_test_scenario_identity_and_runtime_dispatch()
	_test_loss_archive_and_irreversibility()
	_test_validation_failures()
	_test_safe_write_backups_and_recovery()
	_cleanup()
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


func _test_new_save_and_protagonist() -> void:
	var save := SaveV2Model.create_new("  久世  ", "protagonist_test", "2026-08-13T14:00:00Z")
	_expect_equal(int(save.save_version), 2, "new save version 2")
	_expect_equal(str(save.protagonist.protagonist_id), "protagonist_test", "protagonist ID")
	_expect_equal(str(save.protagonist.name), "久世", "protagonist name trimmed")
	_expect(save.protagonist.active_investigator_id == null, "active investigator may be null")
	_expect_equal(int(save.protagonist.nox_affinity), 0, "new nox affinity")
	_expect_equal(int(save.protagonist.page_fragments), 0, "new page fragments")
	_expect_equal(int(save.protagonist.pages), 0, "new pages")
	_expect(save.protagonist.unlocked_scenarios is Array, "unlock collection")
	_expect(save.protagonist.ending_archive is Array, "ending archive")
	_expect(save.protagonist.encyclopedia is Array, "encyclopedia")
	_expect(save.protagonist.investigator_archive is Array, "investigator archive")
	_expect(save.investigators is Dictionary, "investigator collection")
	_expect(save.active_session is Dictionary, "active session container")
	_expect(save.scenario_history is Dictionary, "scenario history container")
	_expect(bool(validator.validate(save).valid), "new save validates")


func _test_facade_entry_point() -> void:
	var storage := SafeSaveV2Service.new(TEST_SAVE_PATH)
	var facade := SaveV2Facade.new(storage)
	var created := facade.new_game("Facade", "protagonist_facade", "2026-08-13T14:00:00Z")
	_expect(bool(created.success), "facade creates game")
	_expect(facade.active_investigator_record().is_empty(), "facade starts without investigator")
	var registered := facade.register_investigator(_make_v2_investigator("facade_inv"), true)
	_expect(bool(registered.success), "facade registers investigator")
	_expect_equal(str(facade.data.protagonist.active_investigator_id), "facade_inv", "facade activates investigator")
	_expect_equal(str(facade.active_investigator_record().record_type), "original_v2", "facade resolves active record")
	_expect(bool(facade.save_game().success), "facade saves through safe storage")
	var second := SaveV2Facade.new(storage)
	_expect(bool(second.load_game().success), "facade loads through dispatcher")
	_expect_equal(str(second.data.protagonist.active_investigator_id), "facade_inv", "facade load restores active reference")
	storage.delete_all()


func _test_dispatcher_and_legacy_migration() -> void:
	var legacy := _legacy_fixture(false)
	_expect(not legacy.has("save_version"), "legacy fixture has no version")
	var normalized := dispatcher.load(legacy)
	_expect(bool(normalized.success), "no-version legacy dispatches: %s" % [normalized.get("errors", [])])
	_expect_equal(str(normalized.source_format), "legacy_v1", "legacy loader selected")
	var save: Dictionary = normalized.payload
	_expect_equal(int(save.save_version), 2, "legacy normalized to save v2 envelope")
	_expect_equal(str(save.protagonist.protagonist_id), "player_legacy", "legacy player ID retained")
	_expect_equal(str(save.protagonist.name), "旧主人公", "legacy protagonist name retained")
	_expect_equal(int(save.protagonist.nox_affinity), 6, "legacy nox affinity retained")
	_expect_equal(save.protagonist.ending_archive, ["e_return", "e_linger"], "legacy endings retained")
	_expect_equal(save.protagonist.encyclopedia, ["old_entry"], "legacy encyclopedia retained")
	_expect_equal(save.protagonist.global_progress, {"prologue_completed": true}, "legacy global progress retained")
	_expect_equal(int(save.protagonist.page_fragments), 0, "no retroactive page fragments")
	_expect_equal(int(save.protagonist.pages), 0, "no retroactive pages")
	_expect_equal(str(save.protagonist.active_investigator_id), "legacy_inv", "legacy investigator active")
	_expect(save.investigators.has("legacy_inv"), "legacy investigator record exists")
	var record: Dictionary = save.investigators.legacy_inv
	_expect_equal(str(record.record_type), "legacy_v1", "legacy record type")
	_expect_equal(int(record.schema_major), 1, "legacy investigator major")
	_expect_equal(record.snapshot.attributes, legacy.investigator.attributes, "all legacy attributes retained")
	_expect_equal(record.snapshot.skills, legacy.investigator.skills, "all legacy skills retained")
	_expect_equal(int(record.snapshot.current_san), 43, "legacy SAN retained")
	_expect_equal(int(record.snapshot.current_mp), 9, "legacy MP retained")
	_expect(not record.snapshot.has("abilities"), "legacy abilities not auto-converted")
	_expect_equal(int(save.active_session.schema_major), 1, "legacy active session major supplied")
	_expect_equal(str(save.active_session.scenario_key), "v1:SCN_001", "legacy active scenario identity")
	_expect_equal(save.active_session.flags, legacy.scenario_session.flags, "resolved flags retained")
	_expect_equal(save.active_session.roll_history, legacy.scenario_session.roll_history, "resolved rolls retained without rerun")
	_expect_equal(str(SaveDispatcher.runtime_id_for_session(save.active_session)), "legacy", "legacy runtime selected")
	_expect(save.scenario_history.has("v1:SCN_001"), "legacy history major supplied")
	_expect(save.scenario_history.has("v1:SCN_002"), "second legacy history supplied")
	_expect_equal(save.scenario_history.size(), 2, "legacy history is collision-safe")
	_expect_equal(int(save.migration_log[0].retroactive_page_fragments), 0, "migration records no retroactive reward")
	_expect(not bool(save.migration_log[0].converted_investigator_stats), "migration records no stat conversion")
	_expect(bool(validator.validate(save).valid), "normalized legacy save validates")
	var versioned_legacy := _legacy_fixture(true)
	_expect_equal(int(versioned_legacy.save_version), 1, "versioned legacy fixture")
	_expect(bool(dispatcher.load(versioned_legacy).success), "save version 1 uses legacy loader")
	var lost_legacy := _legacy_fixture(false)
	lost_legacy.investigator.status = "LOST"
	lost_legacy.investigator["loss_reason"] = "disappearance"
	lost_legacy.investigator["lost_at"] = "2026-08-02T00:00:00Z"
	lost_legacy.scenario_session.session_state = "COMPLETED"
	var lost_normalized := dispatcher.load(lost_legacy)
	_expect(bool(lost_normalized.success), "lost legacy save normalizes")
	_expect(lost_normalized.payload.protagonist.active_investigator_id == null, "lost legacy is not active")
	_expect(lost_normalized.payload.active_session.is_empty(), "completed legacy session not treated active")
	_expect_equal(str(lost_normalized.payload.legacy_session_snapshot.scenario_id), "SCN_001", "completed legacy session snapshot retained")
	_expect_equal(lost_normalized.payload.protagonist.investigator_archive.size(), 2, "lost legacy added to existing archive")
	_expect_equal(str(lost_normalized.payload.protagonist.investigator_archive[1].summary_snapshot.current_san), "43", "lost legacy full snapshot archived")
	var unsupported := dispatcher.load({"save_version": 99})
	_expect(not bool(unsupported.success), "unsupported version rejected")
	_expect("unsupported_save_version" in unsupported.errors, "unsupported version error")


func _test_v2_investigator_registration_and_roundtrip() -> void:
	var save := SaveV2Model.create_new("主人公", "protagonist_register", "2026-08-13T14:00:00Z")
	save.protagonist.nox_affinity = 9
	save.protagonist.page_fragments = 4
	save.protagonist.pages = 1
	save.protagonist.unlocked_scenarios = ["v1:SCN_001"]
	var assets_before := {
		"nox_affinity": save.protagonist.nox_affinity,
		"page_fragments": save.protagonist.page_fragments,
		"pages": save.protagonist.pages,
		"unlocked_scenarios": save.protagonist.unlocked_scenarios.duplicate(true)
	}
	var investigator := _make_v2_investigator("v2_inv")
	investigator.progression.unspent_growth_points = 7
	investigator.derived.vitality_current = 19
	investigator.derived.focus_current = 8
	investigator.derived.erosion = 42
	investigator.derived.boundary_knowledge = 3
	investigator.inventory.weapon = "item_revolver"
	investigator.inventory.tools = ["item_flashlight"]
	investigator.inventory.consumables = ["item_bandage"]
	investigator.magic.learned_magic_ids = ["magic_boundary_sight"]
	investigator.statuses = ["status_echo"]
	investigator.scenario_history = [{"scenario_key": "v2:SCN_TEST"}]
	var registration := registry.register_investigator(save, investigator, true)
	_expect(bool(registration.success), "v2 investigator registered: %s" % [registration.get("errors", [])])
	_expect_equal(str(save.protagonist.active_investigator_id), "v2_inv", "new investigator activated")
	_expect(save.investigators.has("v2_inv"), "v2 investigator collection record")
	_expect_equal(str(save.investigators.v2_inv.record_type), "original_v2", "v2 record type")
	_expect_equal(int(save.investigators.v2_inv.schema_major), 2, "v2 record major")
	_expect_equal(int(save.protagonist.nox_affinity), int(assets_before.nox_affinity), "registration keeps nox affinity")
	_expect_equal(int(save.protagonist.page_fragments), int(assets_before.page_fragments), "registration keeps fragments")
	_expect_equal(int(save.protagonist.pages), int(assets_before.pages), "registration keeps pages")
	_expect_equal(save.protagonist.unlocked_scenarios, assets_before.unlocked_scenarios, "registration keeps unlocks")
	_expect(bool(validator.validate(save).valid), "registered save validates")
	var encoded := JSON.stringify(save)
	var parsed: Variant = JSON.parse_string(encoded)
	var loaded := SaveV2Loader.new().load(parsed)
	_expect(bool(loaded.success), "v2 save loader roundtrip: %s" % [loaded.get("errors", [])])
	var restored: Dictionary = loaded.payload.investigators.v2_inv.snapshot
	_expect_equal(restored.abilities, investigator.abilities, "v2 abilities roundtrip")
	_expect_equal(restored.skills, investigator.skills, "v2 skill breakdown roundtrip")
	_expect_equal(str(restored.occupation_id), str(investigator.occupation_id), "v2 occupation roundtrip")
	_expect_equal(restored.derived, investigator.derived, "v2 derived roundtrip")
	_expect_equal(int(restored.progression.unspent_growth_points), 7, "v2 growth roundtrip")
	_expect_equal(restored.inventory, investigator.inventory, "v2 inventory roundtrip")
	_expect_equal(restored.magic, investigator.magic, "v2 magic roundtrip")
	_expect_equal(restored.statuses, investigator.statuses, "v2 statuses roundtrip")
	_expect_equal(restored.scenario_history, investigator.scenario_history, "v2 investigator history roundtrip")
	_expect_equal(restored.loss, investigator.loss, "v2 loss roundtrip")
	_expect_equal(str(restored.created_at), str(investigator.created_at), "created timestamp roundtrip")
	_expect_equal(str(restored.updated_at), str(investigator.updated_at), "updated timestamp roundtrip")
	var duplicate := registry.register_investigator(save, investigator, false)
	_expect(not bool(duplicate.success), "duplicate investigator ID rejected")


func _test_scenario_identity_and_runtime_dispatch() -> void:
	var save := SaveV2Model.create_new("Identity", "protagonist_identity", "2026-08-13T14:00:00Z")
	var investigator := _make_v2_investigator("identity_inv")
	registry.register_investigator(save, investigator, true)
	SaveV2Model.record_scenario_history(save, 1, "SCN_001", {"completed": true})
	SaveV2Model.record_scenario_history(save, 2, "SCN_001", {"completed": false})
	_expect(save.scenario_history.has("v1:SCN_001"), "v1 history key")
	_expect(save.scenario_history.has("v2:SCN_001"), "v2 history key")
	_expect_equal(save.scenario_history.size(), 2, "same ID histories coexist")
	_expect_equal(int(save.scenario_history["v1:SCN_001"].schema_major), 1, "v1 history major")
	_expect_equal(int(save.scenario_history["v2:SCN_001"].schema_major), 2, "v2 history major")
	save.active_session = {
		"schema_major": 2,
		"scenario_id": "SCN_001",
		"scenario_key": "v2:SCN_001",
		"investigator_id": "identity_inv",
		"session_state": "ACTIVE",
		"scenario_snapshot": {"schema_version": "2.0", "scenario_id": "SCN_001"}
	}
	_expect_equal(str(SaveDispatcher.runtime_id_for_session(save.active_session)), "original", "v2 runtime selected")
	_expect(bool(validator.validate(save).valid), "v2 active session validates")
	_expect(not ScenarioIdentity.can_auto_migrate(save.active_session, {
		"scenario_id": "SCN_001", "schema_version": "1.0"
	}), "v2 to v1 cross-major blocked")
	var legacy_save: Dictionary = dispatcher.load(_legacy_fixture(false)).payload
	_expect(not ScenarioIdentity.can_auto_migrate(legacy_save.active_session, {
		"scenario_id": "SCN_001", "schema_version": "2.0"
	}), "v1 active snapshot to v2 blocked")
	_expect_equal(str(legacy_save.active_session.scenario_snapshot.schema_version), "1.0", "v1 snapshot retained")
	var wrong_runtime := save.duplicate(true)
	wrong_runtime.active_session.schema_major = 1
	wrong_runtime.active_session.scenario_key = "v1:SCN_001"
	_expect(not bool(validator.validate(wrong_runtime).valid), "v1 session with v2 investigator rejected")


func _test_loss_archive_and_irreversibility() -> void:
	var save := SaveV2Model.create_new("Archive", "protagonist_archive", "2026-08-13T14:00:00Z")
	save.protagonist.nox_affinity = 11
	save.protagonist.page_fragments = 5
	var investigator := _make_v2_investigator("lost_inv")
	investigator.progression.unspent_growth_points = 8
	registry.register_investigator(save, investigator, true)
	save.active_session = {
		"schema_major": 2, "scenario_id": "SCN_LOSS", "scenario_key": "v2:SCN_LOSS",
		"investigator_id": "lost_inv", "session_state": "ACTIVE"
	}
	var result := registry.archive_lost_investigator(
		save, "lost_inv", OriginalLossReason.EROSION_TRANSFORMATION,
		"2026-08-13T15:00:00Z", "SCN_LOSS"
	)
	_expect(bool(result.success), "lost investigator archived")
	_expect(save.protagonist.active_investigator_id == null, "loss clears active investigator")
	_expect(save.active_session.is_empty(), "loss clears active session")
	_expect_equal(int(save.protagonist.nox_affinity), 11, "loss keeps protagonist affinity")
	_expect_equal(int(save.protagonist.page_fragments), 5, "loss does not grant or remove fragments")
	var lost: Dictionary = save.investigators.lost_inv.snapshot
	_expect(bool(lost.loss.is_lost), "loss flag saved")
	_expect_equal(str(lost.loss.loss_reason), OriginalLossReason.EROSION_TRANSFORMATION, "loss reason saved")
	_expect_equal(str(lost.loss.lost_at), "2026-08-13T15:00:00Z", "lost timestamp saved")
	_expect_equal(str(lost.loss.lost_scenario_id), "SCN_LOSS", "lost scenario saved")
	_expect_equal(int(lost.progression.unspent_growth_points), 0, "loss erases growth points")
	_expect_equal(save.protagonist.investigator_archive.size(), 1, "archive entry added")
	var archive: Dictionary = save.protagonist.investigator_archive[0]
	_expect_equal(str(archive.investigator_id), "lost_inv", "archive investigator ID")
	_expect_equal(str(archive.name), str(lost.name), "archive name")
	_expect_equal(int(archive.schema_major), 2, "archive major")
	_expect_equal(str(archive.loss_reason), OriginalLossReason.EROSION_TRANSFORMATION, "archive reason")
	_expect_equal(str(archive.last_scenario), "SCN_LOSS", "archive last scenario")
	_expect_equal(archive.summary_snapshot, lost, "archive complete snapshot")
	_expect(not bool(registry.activate_investigator(save, "lost_inv").success), "lost investigator cannot reactivate")
	_expect(not bool(registry.archive_lost_investigator(
		save, "lost_inv", OriginalLossReason.DEATH,
		"2026-08-13T16:00:00Z", "SCN_OTHER"
	).success), "loss archive cannot duplicate")
	_expect(bool(validator.validate(save).valid), "post-loss save validates")


func _test_validation_failures() -> void:
	var base := SaveV2Model.create_new("Validate", "protagonist_validate", "2026-08-13T14:00:00Z")
	var invalid_active := base.duplicate(true)
	invalid_active.protagonist.active_investigator_id = "missing"
	_expect(not bool(validator.validate(invalid_active).valid), "missing active investigator rejected")
	var invalid_active_type := base.duplicate(true)
	invalid_active_type.protagonist.active_investigator_id = 123
	_expect(not bool(validator.validate(invalid_active_type).valid), "non-string active investigator ID rejected")
	var lost_active := base.duplicate(true)
	var lost := _make_v2_investigator("lost_active")
	lost.loss.is_lost = true
	lost.loss.loss_reason = OriginalLossReason.DEATH
	lost_active.investigators["lost_active"] = {"record_type": "original_v2", "schema_major": 2, "snapshot": lost}
	lost_active.protagonist.active_investigator_id = "lost_active"
	_expect(not bool(validator.validate(lost_active).valid), "lost active investigator rejected")
	var missing_major := base.duplicate(true)
	var investigator := _make_v2_investigator("major_inv")
	registry.register_investigator(missing_major, investigator, true)
	missing_major.active_session = {
		"scenario_id": "SCN_X", "scenario_key": "v1:SCN_X",
		"investigator_id": "major_inv", "session_state": "ACTIVE"
	}
	_expect(not bool(validator.validate(missing_major).valid), "v2 save active session requires explicit major")
	var unsupported_major := missing_major.duplicate(true)
	unsupported_major.active_session.schema_major = 3
	unsupported_major.active_session.scenario_key = "v3:SCN_X"
	_expect(not bool(validator.validate(unsupported_major).valid), "unsupported active session major rejected")
	var malformed := SaveV2Loader.new().load({"save_version": 2, "protagonist": "broken"})
	_expect(not bool(malformed.success), "malformed v2 save rejected")
	var invalid_history := base.duplicate(true)
	invalid_history.scenario_history["SCN_001"] = {
		"schema_major": 1, "scenario_id": "SCN_001", "scenario_key": "SCN_001"
	}
	_expect(not bool(validator.validate(invalid_history).valid), "non-composite history key rejected")
	var wrong_record_major := base.duplicate(true)
	var wrong_record_investigator := _make_v2_investigator("wrong_major")
	wrong_record_major.investigators["wrong_major"] = {
		"record_type": "original_v2", "schema_major": 1,
		"snapshot": wrong_record_investigator
	}
	_expect(not bool(validator.validate(wrong_record_major).valid), "v2 record major mismatch rejected")


func _test_safe_write_backups_and_recovery() -> void:
	var service := SafeSaveV2Service.new(TEST_SAVE_PATH)
	service.delete_all()
	var save := SaveV2Model.create_new("Generation 0", "protagonist_backup", "2026-08-13T14:00:00Z")
	_expect(bool(service.save(save).success), "initial safe save")
	_expect(FileAccess.file_exists(TEST_SAVE_PATH), "current save exists")
	_expect(not FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"), "temporary removed after success")
	for generation in range(1, 4):
		save.protagonist.name = "Generation %d" % generation
		_expect(bool(service.save(save).success), "safe save generation %d" % generation)
	_expect(FileAccess.file_exists(TEST_SAVE_PATH + ".bak1"), "backup 1 exists")
	_expect(FileAccess.file_exists(TEST_SAVE_PATH + ".bak2"), "backup 2 exists")
	_expect(FileAccess.file_exists(TEST_SAVE_PATH + ".bak3"), "backup 3 exists")
	var loaded := service.load()
	_expect(bool(loaded.success), "current generation loads")
	_expect_equal(str(loaded.source), "current", "current source reported")
	_expect_equal(str(loaded.payload.protagonist.name), "Generation 3", "current newest generation")
	var absolute := ProjectSettings.globalize_path(TEST_SAVE_PATH)
	var before_invalid := FileAccess.get_file_as_string(TEST_SAVE_PATH)
	var backup_before_invalid := FileAccess.get_file_as_string(TEST_SAVE_PATH + ".bak1")
	var invalid := save.duplicate(true)
	invalid.protagonist.active_investigator_id = "missing"
	_expect(not bool(service.save(invalid).success), "validation failure rejects write")
	_expect_equal(FileAccess.get_file_as_string(TEST_SAVE_PATH), before_invalid, "validation failure keeps current bytes")
	_expect_equal(FileAccess.get_file_as_string(TEST_SAVE_PATH + ".bak1"), backup_before_invalid, "validation failure keeps healthy backup")
	_expect(not FileAccess.file_exists(TEST_SAVE_PATH + ".tmp"), "failed validation leaves no temporary")
	_write_text(absolute, "{broken current")
	var recovered := service.load()
	_expect(bool(recovered.success), "backup fallback succeeds")
	_expect(bool(recovered.recovered), "backup recovery flag")
	_expect_equal(str(recovered.source), "backup_1", "backup 1 selected first")
	_expect_equal(str(recovered.payload.protagonist.name), "Generation 2", "backup 1 content")
	_expect("backup_1" in service.last_error, "backup recovery logged")
	for suffix in ["", ".bak1", ".bak2", ".bak3"]:
		_write_text(absolute + suffix, "not json")
	var all_broken := service.load()
	_expect(not bool(all_broken.success), "all corrupt generations fail")
	_expect(bool(all_broken.fatal_recovery_required), "all corrupt returns recovery state")
	_expect("all_save_generations_invalid" in all_broken.errors, "all corrupt error")
	service.delete_all()
	var no_save := service.load()
	_expect(not bool(no_save.success), "missing save fails")
	_expect(not bool(no_save.fatal_recovery_required), "missing save is not corrupt recovery")


func _legacy_fixture(with_version: bool) -> Dictionary:
	var fixture := {
		"saved_at": "2026-08-01T10:00:00Z",
		"player_account": {
			"player_id": "player_legacy",
			"display_name": "旧主人公",
			"nox_affinity": 6,
			"completed_scenarios": ["SCN_001", "SCN_002"],
			"discovered_endings": ["e_return", "e_linger"],
			"encyclopedia": ["old_entry"],
			"historical_investigators": [{"investigator_id": "older_inv", "name": "過去探索者"}],
			"global_progress": {"prologue_completed": true},
			"settings": {"text_speed": 1.0},
			"created_at": "2026-07-01T00:00:00Z",
			"updated_at": "2026-08-01T10:00:00Z"
		},
		"investigator": {
			"investigator_id": "legacy_inv",
			"name": "旧探索者",
			"age": 35,
			"occupation_id": "journalist",
			"attributes": {"STR": 11, "CON": 12, "POW": 9, "DEX": 10, "APP": 8, "SIZ": 13, "INT": 14, "EDU": 15},
			"derived_stats": {"idea": 70, "luck": 45, "knowledge": 75, "max_hp": 13, "max_san": 99, "max_mp": 9},
			"skills": {"目星": 65, "図書館": 70},
			"skill_breakdown": {"spot_hidden": {"final_value": 65}},
			"current_hp": 12,
			"current_san": 43,
			"current_mp": 9,
			"inventory": ["old_key"],
			"conditions": ["echo_of_empty_room"],
			"status": "ACTIVE"
		},
		"scenario_session": {
			"session_id": "session_legacy",
			"scenario_id": "SCN_001",
			"investigator_id": "legacy_inv",
			"session_state": "ACTIVE",
			"scenario_snapshot": {"scenario_id": "SCN_001", "schema_version": "1.0", "scenario_version": "v0.2"},
			"flags": {"_check_completed_k1": true},
			"roll_history": [{"check_id": "k1", "result": "success"}],
			"event_log": []
		}
	}
	if with_version:
		fixture["save_version"] = 1
	return fixture


func _make_v2_investigator(investigator_id: String) -> Dictionary:
	var draft := drafts.create()
	drafts.set_name(draft, "新探索者")
	drafts.set_age(draft, 28)
	drafts.set_occupation(draft, "journalist")
	for unused in range(5):
		drafts.increase_ability(draft, "body")
	for unused in range(5):
		drafts.increase_ability(draft, "will")
	for unused in range(2):
		drafts.increase_ability(draft, "sense")
	drafts.allocate_occupation_skill(draft, "investigation", 3)
	drafts.allocate_occupation_skill(draft, "observation", 3)
	drafts.allocate_occupation_skill(draft, "persuasion", 2)
	drafts.allocate_occupation_skill(draft, "psychology", 2)
	drafts.allocate_free_skill(draft, "investigation", 1)
	drafts.allocate_free_skill(draft, "stealth", 4)
	var result := drafts.finalize(draft, investigator_id, "2026-08-13T14:00:00Z")
	return result.investigator


func _write_text(absolute_path: String, content: String) -> void:
	var file := FileAccess.open(absolute_path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _cleanup() -> void:
	SafeSaveV2Service.new(TEST_SAVE_PATH).delete_all()
