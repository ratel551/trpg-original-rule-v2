class_name ScenarioValidator
extends RefCounted

const REQUIRED_ROOT := [
	"scenario_id", "schema_version", "title", "summary",
	"difficulty", "danger_level", "estimated_minutes",
	"initial_scene_id", "scenes", "endings"
]

func validate(scenario: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not scenario is Dictionary:
		return ["ルートはJSONオブジェクトである必要があります。"]
	for key in REQUIRED_ROOT:
		if not scenario.has(key):
			errors.append("必須項目がありません: %s" % key)
	if not scenario.get("scenes", []) is Array or scenario.get("scenes", []).is_empty():
		errors.append("scenesは1件以上必要です。")
		return errors
	var scene_ids := _collect_ids(scenario.get("scenes", []), "scene_id", "scene", errors)
	var ending_ids := _collect_ids(scenario.get("endings", []), "ending_id", "ending", errors)
	var item_ids := _collect_ids(scenario.get("items", []), "item_id", "item", errors)
	var clue_ids := _collect_ids(scenario.get("clues", []), "clue_id", "clue", errors)
	var check_ids := _collect_ids(scenario.get("checks", []), "check_id", "check", errors)
	var status_ids := _collect_ids(
		scenario.get("statuses", []), "status_id", "status", errors
	)
	var initial_scene := str(scenario.get("initial_scene_id", ""))
	if initial_scene not in scene_ids:
		errors.append("initial_scene_idが存在しません: %s" % initial_scene)
	for scene_value in scenario.get("scenes", []):
		if not scene_value is Dictionary:
			errors.append("sceneはオブジェクトである必要があります。")
			continue
		var scene: Dictionary = scene_value
		if str(scene.get("body", "")).is_empty():
			errors.append("scene本文が空です: %s" % scene.get("scene_id", ""))
		var terminal := str(scene.get("terminal_ending_id", ""))
		if not terminal.is_empty() and terminal not in ending_ids:
			errors.append("存在しないending_id参照です: %s" % terminal)
		var exit_ending := str(scene.get("exit_ending_id", ""))
		if (
			bool(scene.get("allow_voluntary_exit", false))
			and exit_ending not in ending_ids
		):
			errors.append("任意退去のending_idが存在しません: %s" % exit_ending)
		_validate_conditions(scene.get("visible_conditions", []), errors)
		_validate_effects(scene.get("enter_effects", []), scene_ids, ending_ids, item_ids, clue_ids, errors)
		for choice_value in scene.get("choices", []):
			if not choice_value is Dictionary:
				errors.append("choiceはオブジェクトである必要があります。")
				continue
			var choice: Dictionary = choice_value
			if str(choice.get("choice_id", "")).is_empty() or str(choice.get("label", "")).is_empty():
				errors.append("choice_idとlabelは必須です。")
			var required_check := str(choice.get("required_check", ""))
			if not required_check.is_empty() and required_check not in check_ids:
				errors.append("存在しないcheck_id参照です: %s" % required_check)
			for pre_check_value in choice.get("pre_check_ids", []):
				if str(pre_check_value) not in check_ids:
					errors.append(
						"存在しないpre_check_id参照です: %s" % pre_check_value
					)
			_validate_conditions(choice.get("visible_conditions", []), errors)
			_validate_conditions(choice.get("enabled_conditions", []), errors)
			_validate_effects(choice.get("immediate_effects", []), scene_ids, ending_ids, item_ids, clue_ids, errors)
			for branch_value in choice.get("result_branches", {}).values():
				if branch_value is Dictionary:
					_validate_branch(branch_value, scene_ids, ending_ids, item_ids, clue_ids, errors)
	for check_value in scenario.get("checks", []):
		if check_value is Dictionary:
			if str(check_value.get("type", "")) not in [
				"skill", "skill_any", "characteristic",
				"skill_or_characteristic", "san", "action", "hazard"
			]:
				errors.append(
					"未対応のcheck typeです: %s" % check_value.get("type", "")
				)
			for branch_value in check_value.get("result_branches", {}).values():
				if branch_value is Dictionary:
					_validate_branch(branch_value, scene_ids, ending_ids, item_ids, clue_ids, errors)
	for ending_value in scenario.get("endings", []):
		if ending_value is Dictionary:
			_validate_conditions(ending_value.get("requirements", []), errors)
			_validate_effects(
				ending_value.get("on_reach_effects", []),
				scene_ids, ending_ids, item_ids, clue_ids, errors
			)
	_validate_flag_references(scenario, errors)
	_validate_status_references(scenario, status_ids, errors)
	return errors

func _validate_status_references(
		scenario: Dictionary,
		status_ids: Array[String],
		errors: Array[String]
	) -> void:
	var references: Dictionary = {}
	_collect_status_references(scenario, references)
	for status_id_value in references:
		var status_id := str(status_id_value)
		if status_id not in status_ids:
			errors.append("存在しないstatus_id参照です: %s" % status_id)

func _collect_status_references(value: Variant, references: Dictionary) -> void:
	if value is Dictionary:
		if str(value.get("type", "")) in [
			"add_status", "remove_status", "has_status"
		]:
			references[str(value.get("status_id", ""))] = true
		for child in value.values():
			_collect_status_references(child, references)
	elif value is Array:
		for child in value:
			_collect_status_references(child, references)

func _validate_flag_references(
		scenario: Dictionary,
		errors: Array[String]
	) -> void:
	var known: Dictionary = {}
	for flag_value in scenario.get("flags", []):
		if flag_value is Dictionary:
			known[str(flag_value.get("flag_id", ""))] = true
	var references: Dictionary = {}
	_collect_flag_references(scenario.get("scenes", []), known, references)
	_collect_flag_references(scenario.get("checks", []), known, references)
	for identifier_value in references:
		var identifier := str(identifier_value)
		if (
			not known.has(identifier)
			and not identifier.begins_with("_check_")
			and not identifier.begins_with("_visited_")
		):
			errors.append("存在しないflag参照です: %s" % identifier)

func _collect_flag_references(
		value: Variant,
		known: Dictionary,
		references: Dictionary
	) -> void:
	if value is Dictionary:
		if str(value.get("type", "")) == "set_flag":
			known[str(value.get("key", ""))] = true
		if str(value.get("type", "")) == "flag":
			references[str(value.get("key", ""))] = true
		for child_value in value.values():
			_collect_flag_references(child_value, known, references)
	elif value is Array:
		for child_value in value:
			_collect_flag_references(child_value, known, references)

func _collect_ids(
		values: Variant,
		key: String,
		label: String,
		errors: Array[String]
	) -> Array[String]:
	var result: Array[String] = []
	if not values is Array:
		errors.append("%s一覧は配列である必要があります。" % label)
		return result
	for value in values:
		if not value is Dictionary:
			errors.append("%sはオブジェクトである必要があります。" % label)
			continue
		var identifier := str(value.get(key, ""))
		if identifier.is_empty():
			errors.append("%sに%sがありません。" % [label, key])
		elif identifier in result:
			errors.append("%sが重複しています: %s" % [key, identifier])
		else:
			result.append(identifier)
	return result

func _validate_branch(
		branch: Dictionary,
		scene_ids: Array[String],
		ending_ids: Array[String],
		item_ids: Array[String],
		clue_ids: Array[String],
		errors: Array[String]
	) -> void:
	var next_scene := str(branch.get("next_scene_id", ""))
	if not next_scene.is_empty() and next_scene != "prev" and next_scene not in scene_ids:
		errors.append("存在しないscene_id参照です: %s" % next_scene)
	var ending_id := str(branch.get("ending_id", ""))
	if not ending_id.is_empty() and ending_id not in ending_ids:
		errors.append("存在しないending_id参照です: %s" % ending_id)
	_validate_effects(branch.get("effects", []), scene_ids, ending_ids, item_ids, clue_ids, errors)

func _validate_effects(
		effects: Variant,
		scene_ids: Array[String],
		ending_ids: Array[String],
		item_ids: Array[String],
		clue_ids: Array[String],
		errors: Array[String]
	) -> void:
	if not effects is Array:
		errors.append("effectsは配列である必要があります。")
		return
	for effect_value in effects:
		if not effect_value is Dictionary:
			errors.append("effectはオブジェクトである必要があります。")
			continue
		var effect: Dictionary = effect_value
		var effect_type := str(effect.get("type", ""))
		if effect_type not in EffectExecutor.ALLOWED_EFFECTS:
			errors.append("未対応のeffectです: %s" % effect_type)
		elif effect_type == "move_scene" and str(effect.get("scene_id", "")) not in scene_ids:
			errors.append("存在しないscene_id参照です: %s" % effect.get("scene_id", ""))
		elif effect_type == "trigger_ending" and str(effect.get("ending_id", "")) not in ending_ids:
			errors.append("存在しないending_id参照です: %s" % effect.get("ending_id", ""))
		elif effect_type in ["add_item", "remove_item"] and str(effect.get("item_id", "")) not in item_ids:
			errors.append("存在しないitem_id参照です: %s" % effect.get("item_id", ""))
		elif effect_type in ["add_clue", "remove_clue"] and str(effect.get("clue_id", "")) not in clue_ids:
			errors.append("存在しないclue_id参照です: %s" % effect.get("clue_id", ""))

func _validate_conditions(conditions: Variant, errors: Array[String]) -> void:
	if not conditions is Array:
		errors.append("conditionsは配列である必要があります。")
		return
	for condition_value in conditions:
		_validate_condition(condition_value, errors)

func _validate_condition(condition_value: Variant, errors: Array[String]) -> void:
	if not condition_value is Dictionary:
		errors.append("conditionはオブジェクトである必要があります。")
		return
	var condition: Dictionary = condition_value
	var condition_type := str(condition.get("type", ""))
	var allowed := [
		"all", "any", "not", "flag", "has_clue", "has_item", "has_status",
		"skill", "stat", "resource", "elapsed_time",
		"previous_choice", "attempt_state"
	]
	if condition_type not in allowed:
		errors.append("未対応のconditionです: %s" % condition_type)
		return
	if condition_type in ["all", "any"]:
		_validate_conditions(condition.get("conditions", []), errors)
	elif condition_type == "not":
		_validate_condition(condition.get("condition"), errors)
	elif condition_type in ["flag", "skill", "stat", "resource", "elapsed_time", "previous_choice", "attempt_state"]:
		if str(condition.get("operator", "eq")) not in ConditionEvaluator.COMPARISON_OPERATORS:
			errors.append("未対応の比較演算子です: %s" % condition.get("operator", ""))
