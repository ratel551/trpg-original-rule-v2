class_name ScenarioIdentity
extends RefCounted


static func schema_major(value: Variant) -> int:
	if value is Dictionary:
		if value.has("schema_major"):
			return maxi(1, int(value.get("schema_major", 1)))
		return schema_major(str(value.get("schema_version", "1.0")))
	var text := str(value).strip_edges().trim_prefix("v")
	if text.is_empty():
		return 1
	var major_text := text.split(".", false)[0]
	return maxi(1, int(major_text)) if major_text.is_valid_int() else 1


static func key(scenario_id: String, major: int) -> String:
	return "v%d:%s" % [maxi(1, major), scenario_id]


static func key_for_scenario(scenario: Dictionary) -> String:
	return key(str(scenario.get("scenario_id", "")), schema_major(scenario))


static func session_schema_major(session: Dictionary) -> int:
	if session.has("schema_major"):
		return schema_major(session)
	var snapshot: Dictionary = session.get("scenario_snapshot", {})
	return schema_major(snapshot) if not snapshot.is_empty() else 1


static func ensure_session_schema_major(session: Dictionary) -> bool:
	if session.has("schema_major"):
		return false
	session["schema_major"] = session_schema_major(session)
	return true


static func can_auto_migrate(
		session: Dictionary,
		latest_scenario: Dictionary
	) -> bool:
	if latest_scenario.is_empty():
		return false
	return (
		session_schema_major(session)
		== schema_major(latest_scenario)
	)
