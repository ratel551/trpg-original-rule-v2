class_name SaveV2Model
extends RefCounted

const SAVE_VERSION := 2


static func create_new(
		protagonist_name: String,
		protagonist_id: String = "",
		timestamp: String = ""
	) -> Dictionary:
	var now := timestamp if not timestamp.is_empty() else Time.get_datetime_string_from_system(true)
	var resolved_id := protagonist_id if not protagonist_id.is_empty() else _make_id("protagonist")
	return {
		"save_version": SAVE_VERSION,
		"saved_at": now,
		"protagonist": {
			"protagonist_id": resolved_id,
			"name": protagonist_name.strip_edges(),
			"nox_affinity": 0,
			"active_investigator_id": null,
			"page_fragments": 0,
			"pages": 0,
			"unlocked_scenarios": [],
			"ending_archive": [],
			"encyclopedia": [],
			"investigator_archive": [],
			"global_progress": {},
			"settings": {},
			"created_at": now,
			"updated_at": now
		},
		"investigators": {},
		"active_session": {},
		"scenario_history": {},
		"migration_log": []
	}


static func scenario_history_entry(
		schema_major: int,
		scenario_id: String,
		data: Dictionary = {}
	) -> Dictionary:
	var major := maxi(1, schema_major)
	var entry := data.duplicate(true)
	entry["schema_major"] = major
	entry["scenario_id"] = scenario_id
	entry["scenario_key"] = "v%d:%s" % [major, scenario_id]
	return entry


static func record_scenario_history(
		save_data: Dictionary,
		schema_major: int,
		scenario_id: String,
		data: Dictionary = {}
	) -> String:
	var entry := scenario_history_entry(schema_major, scenario_id, data)
	var key := str(entry.get("scenario_key", ""))
	var history: Dictionary = save_data.get("scenario_history", {})
	history[key] = entry
	save_data["scenario_history"] = history
	return key


static func _make_id(prefix: String) -> String:
	return "%s_%d" % [prefix, Time.get_ticks_usec()]
