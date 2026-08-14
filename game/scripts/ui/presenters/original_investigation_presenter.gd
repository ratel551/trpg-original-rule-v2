class_name OriginalInvestigationPresenter
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalSkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const OriginalSkillCheckSelection = preload("res://scripts/rules/v2/original_skill_check_selection.gd")
const VisualAssets = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")

const MODE_DETAIL := "detail"
const MODE_IMMERSIVE := "immersive"


static func build(
		scenario: Dictionary,
		scene: Dictionary,
		investigator: Dictionary,
		session: Dictionary,
		choices: Array,
		estimate_mode: String = MODE_DETAIL
	) -> Dictionary:
	var decorated_choices: Array[Dictionary] = []
	for choice_value in choices:
		if not choice_value is Dictionary:
			continue
		decorated_choices.append(_decorate_choice(
			choice_value, scenario, investigator, estimate_mode
		))
	var speaker_name := str(scene.get("metadata", {}).get("speaker_name", ""))
	var background_id := str(scene.get("metadata", {}).get("background_id", ""))
	return {
		"scenario_id": str(scenario.get("scenario_id", "")),
		"schema_major": 2,
		"ruleset_id": str(scenario.get("ruleset_id", "")),
		"scenario_title": str(scenario.get("title", "")),
		"location_name": str(scene.get("title", "現在地")),
		"background_id": background_id,
		"npc_name": speaker_name,
		"character_portrait_id": str(scene.get("metadata", {}).get("speaker_id", "")),
		"character_portrait_ids": [],
		"body": str(scene.get("text", "")),
		"investigator": investigator,
		"session": session,
		"statuses": _status_names(scenario, investigator),
		"choices": decorated_choices,
		"clues": _collection_entries(
			scenario, session, "evidence"
		),
		"items": _collection_entries(
			scenario, session, "item"
		),
		"event_log": session.get("runtime_events", []).duplicate(true),
		"objective": _objective_text(decorated_choices),
		"estimate_mode": estimate_mode
	}


static func _collection_entries(
	scenario: Dictionary,
	session: Dictionary,
	kind: String
	) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var scenario_id := str(scenario.get("scenario_id", ""))
	var catalog := VisualAssets.new()
	if kind == "item":
		for item_id_value in session.get("scenario_inventory", []):
			var item_id := str(item_id_value)
			var definition := _find_by_id(scenario.get("items", []), "item_id", item_id)
			var image_path := catalog.resolve_entity_path(
				scenario_id, item_id, ["item_icon", "evidence"]
			)
			result.append({
				"entity_id": item_id,
				"name": str(definition.get("name", "名称不明")),
				"description": str(definition.get("description", "調査中に取得した所持品。")),
				"found_location": "調査地点",
				"related_person": "記録なし",
				"read": true,
				"usable": true,
				"consumable": str(definition.get("item_type", "")) == "consumable",
				"persistent": str(definition.get("item_type", "")) == "relic",
				"image_path": image_path
			})
		return result
	var flags: Dictionary = session.get("flags", {})
	var included: Dictionary = {}
	for entry in catalog.entries_for_scope(scenario_id, "evidence"):
		var entity_id := str(entry.get("entity_id", ""))
		if not entity_id.begins_with("clue_"):
			continue
		var flag_id := "flag_%s" % entity_id.trim_prefix("clue_")
		var alternate_flag_id := "f_%s" % entity_id
		if not bool(flags.get(flag_id, false)) and not bool(flags.get(alternate_flag_id, false)):
			continue
		if included.has(entity_id):
			continue
		included[entity_id] = true
		result.append({
			"entity_id": entity_id,
			"name": _evidence_name(entry),
			"description": str(entry.get("use", "調査によって確認された手掛かり。")),
			"found_location": str(scene_title_for_entity(scenario, entity_id)),
			"related_person": "調査記録",
			"read": true,
			"image_path": catalog.resolve_path(str(entry.get("asset_id", "")))
		})
	return result


static func _evidence_name(entry: Dictionary) -> String:
	var use_text := str(entry.get("use", "手掛かり"))
	var separator := use_text.find("・")
	return use_text.substr(0, separator) if separator > 0 else use_text


static func scene_title_for_entity(scenario: Dictionary, _entity_id: String) -> String:
	return str(scenario.get("title", "調査地点"))


static func _decorate_choice(
		choice: Dictionary,
		scenario: Dictionary,
		investigator: Dictionary,
		estimate_mode: String
	) -> Dictionary:
	var result := choice.duplicate(true)
	result["label"] = str(choice.get("text", "行動する"))
	result["enabled"] = true
	var check_id := str(choice.get("check_id", ""))
	if check_id.is_empty():
		return result
	var check := _find_by_id(scenario.get("checks", []), "check_id", check_id)
	if check.is_empty():
		return result
	var check_type := str(check.get("type", ""))
	if check_type == "automatic_success":
		result["success_display"] = "判定不要"
		result["success_rate"] = 100
		return result
	if check_type == "automatic_failure":
		result["success_display"] = "結果は確定している"
		result["success_rate"] = 0
		return result
	var candidate_ids: Array = (
		check.get("skill_ids", [])
		if check_type == "skill_any"
		else [str(check.get("skill_id", ""))]
	)
	var selection := OriginalSkillCheckSelection.build(
		OriginalRuleConfig.new(),
		OriginalSkillCatalog.new(),
		investigator,
		candidate_ids,
		str(candidate_ids[0]) if not candidate_ids.is_empty() else "",
		str(check.get("difficulty", "normal")),
		int(check.get("scenario_modifier", 0))
	)
	var candidates: Array = selection.get("candidates", [])
	if candidates.is_empty():
		return result
	var best: Dictionary = candidates[0]
	for candidate in candidates:
		if int(candidate.get("final_success_rate", 0)) > int(best.get("final_success_rate", 0)):
			best = candidate
	var rate := int(best.get("final_success_rate", 0))
	result["success_rate"] = rate
	result["estimate_skill_id"] = str(best.get("skill_id", ""))
	result["check_type"] = check_type
	result["skill_candidates"] = candidates
	result["success_breakdown"] = best.get("modifiers", {}).duplicate(true)
	result["success_display"] = (
		"成功率 %d%%" % rate
		if estimate_mode == MODE_DETAIL
		else immersive_estimate(rate)
	)
	if check_type == "skill_any":
		result["success_display"] += "　／　技能選択"
	else:
		result["success_detail"] = _breakdown_text(best)
	return result


static func _breakdown_text(candidate: Dictionary) -> String:
	var modifiers: Dictionary = candidate.get("modifiers", {})
	if modifiers.is_empty(): return ""
	var relic_text := ""
	if int(modifiers.get("relic", 0)) != 0:
		relic_text = "\n遺物（%s）  %+d%%" % [
			str(modifiers.get("relic_label", "装備中")), int(modifiers.get("relic", 0))
		]
	return "能力 %d  %+d%%\n技能 Lv%d  %+d%%\n基礎  %+d%%\n難度  %+d%%%s\n────────\n成功率  %d%%" % [
		int(candidate.get("ability_value", 0)), int(modifiers.get("ability", 0)),
		int(candidate.get("skill_level", 0)), int(modifiers.get("skill", 0)),
		int(modifiers.get("base", 0)), int(modifiers.get("difficulty", 0)),
		relic_text,
		int(candidate.get("final_success_rate", 0))
	]


static func immersive_estimate(rate: int) -> String:
	if rate >= 85: return "極めて有望"
	if rate >= 65: return "有望"
	if rate >= 45: return "五分"
	if rate >= 25: return "困難"
	return "望みは薄い"


static func _status_names(scenario: Dictionary, investigator: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for status_id_value in investigator.get("statuses", []):
		var status := _find_by_id(scenario.get("statuses", []), "status_id", str(status_id_value))
		result.append(str(status.get("name", status_id_value)))
	return result


static func _objective_text(choices: Array[Dictionary]) -> String:
	return "周囲の状況を確認する" if choices.is_empty() else "次の行動を選ぶ"


static func _find_by_id(values: Array, key: String, identifier: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key, "")) == identifier:
			return value
	return {}
