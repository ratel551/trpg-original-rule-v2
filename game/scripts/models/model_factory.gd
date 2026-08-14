class_name ModelFactory
extends RefCounted

const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")

static var _id_counter: int = 0

static func make_id(prefix: String) -> String:
	_id_counter += 1
	return "%s_%d_%d" % [prefix, Time.get_unix_time_from_system() * 1000.0, _id_counter]

static func now_iso() -> String:
	return Time.get_datetime_string_from_system(true)

static func new_player_account(display_name: String) -> Dictionary:
	var now := now_iso()
	return {
		"save_version": 1,
		"player_id": make_id("player"),
		"display_name": display_name,
		"created_at": now,
		"updated_at": now,
		"global_progress": {
			"tutorial_completed": false,
			"prologue_completed": false,
			"prologue_stage": "meeting",
			"investigator_motive": "",
			"investigator_motive_label": ""
		},
		"discovered_endings": [],
		"completed_scenarios": [],
		"titles": [],
		"encyclopedia": [],
		"historical_investigators": [],
		"nox_affinity": 0,
		"settings": {
			"bgm_volume": 0.8,
			"se_volume": 0.8,
			"voice_volume": 0.8,
			"text_speed": 1.0,
			"skip_read": false,
			"allow_unused_creation_points": false
		}
	}

static func new_investigator(
		investigator_name: String,
		age: int,
		occupation_id: String,
		attributes: Dictionary,
		skills: Dictionary,
		skill_breakdown: Dictionary = {},
		occupation_skill_ids: Array[String] = []
	) -> Dictionary:
	var con: int = int(attributes.get("CON", 0))
	var siz: int = int(attributes.get("SIZ", 0))
	var pow_value: int = int(attributes.get("POW", 0))
	var int_value: int = int(attributes.get("INT", 0))
	var edu: int = int(attributes.get("EDU", 0))
	var max_hp: int = ceili(float(con + siz) / 2.0)
	return {
		"investigator_id": make_id("investigator"),
		"name": investigator_name,
		"age": age,
		"occupation_id": occupation_id,
		"attributes": attributes.duplicate(true),
		"derived_stats": {
			"idea": int_value * 5,
			"luck": pow_value * 5,
			"knowledge": edu * 5,
			"max_hp": max_hp,
			"max_san": 99,
			"max_mp": pow_value
		},
		"skills": skills.duplicate(true),
		"skill_breakdown": skill_breakdown.duplicate(true),
		"occupation_skill_ids": occupation_skill_ids.duplicate(),
		"skill_data_version": 1,
		"current_hp": max_hp,
		"current_san": pow_value * 5,
		"current_mp": pow_value,
		"inventory": [],
		"clues": [],
		"magic": [],
		"conditions": [],
		"condition_metadata": {},
		"elapsed_days": 0,
		"attempted_scenarios": [],
		"status": "ACTIVE"
	}

static func new_scenario_session(scenario: Dictionary, investigator_id: String) -> Dictionary:
	return {
		"session_id": make_id("session"),
		"scenario_id": str(scenario.get("scenario_id", "")),
		"schema_major": ScenarioIdentity.schema_major(scenario),
		"scenario_version": str(
			scenario.get("scenario_version", scenario.get("schema_version", "1"))
		),
		"investigator_id": investigator_id,
		"current_scene_id": str(scenario.get("initial_scene_id", "")),
		"flags": {},
		"clues": [],
		"temporary_items": [],
		"carried_items": [],
		"temporary_statuses": [],
		"elapsed_time": 0,
		"growth_marks": [],
		"roll_history": [],
		"choice_history": [],
		"event_log": [],
		"scene_history": [],
		"pending_rolls": [],
		"session_state": "ACTIVE",
		"ending_id": "",
		"scenario_snapshot": scenario.duplicate(true),
		"revision": 0
	}
