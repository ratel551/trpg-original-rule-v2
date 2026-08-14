class_name InvestigationPresenter
extends RefCounted

static func build(
	scenario: Dictionary,
	scene: Dictionary,
	investigator: Dictionary,
	session: Dictionary,
	choices: Array,
	global_item_definitions: Array = [],
	portrait_override: Array = []
	) -> Dictionary:
	var portrait_ids := _portrait_ids(str(scene.get(
		"character_portrait_id", ""
	)))
	if not portrait_override.is_empty():
		portrait_ids.clear()
		for value in portrait_override:
			var portrait_id := str(value).strip_edges()
			if not portrait_id.is_empty() and portrait_id not in portrait_ids:
				portrait_ids.append(portrait_id)
	var npc_names: Array[String] = []
	for portrait_id in portrait_ids:
		var npc_name := _definition_name(
			portrait_id,
			scenario.get("npcs", []),
			"npc_id",
			""
		)
		if not npc_name.is_empty() and npc_name not in npc_names:
			npc_names.append(npc_name)
	var visible_item_ids: Array = session.get("temporary_items", []).duplicate()
	for carried_value in session.get("carried_items", []):
		if carried_value not in visible_item_ids:
			visible_item_ids.append(carried_value)
	var item_definitions: Array = scenario.get("items", []).duplicate()
	for definition in global_item_definitions:
		if definition not in item_definitions:
			item_definitions.append(definition)
	return {
		"scenario_id": str(scenario.get("scenario_id", "")),
		"scenario_title": str(scenario.get("title", "")),
		"location_name": _definition_name(
			str(scene.get("background_id", "")),
			scenario.get("locations", []),
			"location_id",
			"現在地"
		),
		"npc_name": "／".join(npc_names),
		"character_portrait_id": "|".join(portrait_ids),
		"character_portrait_ids": portrait_ids,
		"body": str(scene.get("body", "")),
		"investigator": investigator,
		"elapsed_time": int(session.get("elapsed_time", 0)),
		"statuses": _status_names(scenario, investigator, session),
		"choices": choices,
		"clues": _collection_entries(
			session.get("clues", []),
			scenario.get("clues", []),
			"clue_id",
			true,
			scenario
		),
		"items": _collection_entries(
			visible_item_ids,
			item_definitions,
			"item_id",
			false,
			scenario
		),
		"event_log": session.get("event_log", []),
		"objective": _objective_text(session, choices)
	}


static func _portrait_ids(encoded: String) -> Array[String]:
	var result: Array[String] = []
	for value in encoded.split("|", false):
		var portrait_id := str(value).strip_edges()
		if not portrait_id.is_empty() and portrait_id not in result:
			result.append(portrait_id)
	return result

static func _definition_name(
	identifier: String,
	definitions: Array,
	id_key: String,
	fallback: String
	) -> String:
	if identifier.is_empty():
		return fallback
	for value in definitions:
		if value is Dictionary and str(value.get(id_key, "")) == identifier:
			return UIFactory.public_text(str(value.get("name", fallback)))
	# Presentation assets may use a scenario-specific suffix while canonical
	# NPC IDs remain shared and stable (for example npc_kuze_scn003).
	var marker := identifier.rfind("_scn")
	if marker > 0 and identifier.substr(marker + 4).is_valid_int():
		var canonical_identifier := identifier.substr(0, marker)
		for value in definitions:
			if (
				value is Dictionary
				and str(value.get(id_key, "")) == canonical_identifier
			):
				return UIFactory.public_text(str(value.get("name", fallback)))
	return fallback

static func _status_names(
	scenario: Dictionary,
	investigator: Dictionary,
	session: Dictionary
	) -> Array[String]:
	var result: Array[String] = []
	var identifiers: Array = []
	identifiers.append_array(investigator.get("conditions", []))
	identifiers.append_array(session.get("temporary_statuses", []))
	for identifier_value in identifiers:
		var identifier := str(identifier_value)
		var found := false
		for status_value in scenario.get("statuses", []):
			if (
				status_value is Dictionary
				and str(status_value.get("status_id", "")) == identifier
			):
				result.append(str(status_value.get("name", "状態変化")))
				found = true
				break
		if not found:
			var metadata: Dictionary = investigator.get(
				"condition_metadata", {}
			).get(identifier, {})
			result.append(str(metadata.get("name", "継続中の状態")))
	return result

static func _collection_entries(
	identifiers: Array,
	definitions: Array,
	id_key: String,
	is_clue: bool,
	scenario: Dictionary
	) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for identifier_value in identifiers:
		var identifier := str(identifier_value)
		for definition_value in definitions:
			if (
				definition_value is Dictionary
				and str(definition_value.get(id_key, "")) == identifier
			):
				var definition: Dictionary = definition_value
				var entry := {
					"name": UIFactory.public_text(str(
						definition.get("name", "名称不明")
					)),
					"description": (
						"調査によって確認された手掛かり。"
						if is_clue
						else "%sとして取得した。" % UIFactory.translated_category(
							str(definition.get("category", ""))
						)
					),
					"found_location": _source_location(
						definition,
						is_clue,
						scenario
					),
					"related_person": "記録なし",
					"read": true,
					"usable": not is_clue,
					"consumable": (
						str(definition.get("category", "")) == "consumable"
					),
					"persistent": not is_clue
				}
				result.append(entry)
				break
	return result

static func _source_location(
	definition: Dictionary,
	is_clue: bool,
	scenario: Dictionary
	) -> String:
	var source_scene := ""
	if is_clue:
		var paths: Array = definition.get("paths", [])
		if paths.size() > 1:
			return "複数の調査地点"
		if not paths.is_empty() and paths[0] is Dictionary:
			source_scene = str(paths[0].get("scene", ""))
	else:
		source_scene = str(definition.get("source", ""))
	for scene_value in scenario.get("scenes", []):
		if (
			scene_value is Dictionary
			and str(scene_value.get("scene_id", "")) == source_scene
		):
			return _definition_name(
				str(scene_value.get("background_id", "")),
				scenario.get("locations", []),
				"location_id",
				"調査地点"
			)
	return "調査地点"

static func _objective_text(session: Dictionary, choices: Array) -> String:
	if choices.is_empty():
		return "周囲の状況を確認する"
	if int(session.get("elapsed_time", 0)) > 0:
		return "得られた情報を整理し、次の行動を選ぶ"
	return "調査を開始する"
