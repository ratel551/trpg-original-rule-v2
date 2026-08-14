class_name ScenarioRunner
extends RefCounted

var scenario: Dictionary
var account: Dictionary
var investigator: Dictionary
var session: Dictionary
var dice: DiceService
var conditions := ConditionEvaluator.new()
var effects := EffectExecutor.new()
var last_roll: Dictionary = {}
var growth_results: Array[Dictionary] = []

func _init(
		scenario_data: Dictionary,
		player_account: Dictionary,
		investigator_data: Dictionary,
		session_data: Dictionary,
		dice_service: DiceService
	) -> void:
	scenario = scenario_data
	account = player_account
	investigator = investigator_data
	session = session_data
	dice = dice_service
	if not investigator.has("condition_metadata"):
		investigator["condition_metadata"] = {}
	if not session.has("scene_history"):
		session["scene_history"] = []
	if not session.has("pending_rolls"):
		session["pending_rolls"] = []
	if not session.has("event_log"):
		session["event_log"] = []
	if not session.has("temporary_statuses"):
		session["temporary_statuses"] = []

func start(starting_item_ids: Variant = null) -> void:
	InvestigatorService.set_status(investigator, "IN_SCENARIO")
	for item_value in scenario.get("items", []):
		if not item_value is Dictionary or not bool(item_value.get("start_owned", false)):
			continue
		var item_id := str(item_value.get("item_id", ""))
		if starting_item_ids == null or item_id in starting_item_ids:
			_add_unique(session.temporary_items, item_id)
	_enter_current_scene()

func current_scene() -> Dictionary:
	return _find_by_id(
		scenario.get("scenes", []),
		"scene_id",
		str(session.get("current_scene_id", ""))
	)

func available_choices() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for choice_value in current_scene().get("choices", []):
		var choice: Dictionary = choice_value
		if conditions.evaluate(choice.get("visible_conditions", []), _context()):
			var display := choice.duplicate(true)
			display["enabled"] = conditions.evaluate(
				choice.get("enabled_conditions", []),
				_context()
			)
			result.append(display)
	var scene := current_scene()
	if bool(scene.get("allow_voluntary_exit", false)):
		result.append(_voluntary_exit_choice(scene))
	return result

func choose(choice_id: String, selected_skill_option: String = "") -> Dictionary:
	if str(session.get("session_state", "")) != "ACTIVE":
		return {"error": "セッションは終了しています。"}
	var choice := _find_choice(choice_id)
	if choice.is_empty():
		return {"error": "選択肢がありません。"}
	if not conditions.evaluate(choice.get("visible_conditions", []), _context()):
		return {"error": "表示条件を満たしていません。"}
	if not conditions.evaluate(choice.get("enabled_conditions", []), _context()):
		return {"error": str(choice.get("disabled_reason", "選択できません。"))}
	var check_id := str(choice.get("required_check", ""))
	var check: Dictionary = {}
	if not check_id.is_empty():
		check = _find_by_id(scenario.get("checks", []), "check_id", check_id)
		if check.is_empty():
			return {"error": "判定定義がありません: %s" % check_id}
		if (
			not selected_skill_option.is_empty()
			and selected_skill_option not in check.get("target_skill", [])
		):
			return {"error": "この判定では選択できない技能です: %s" % selected_skill_option}
		if (
			str(check.get("type", "")) == "skill_any"
			and str(check.get("selection_mode", "")) == "player_select"
			and selected_skill_option.is_empty()
			and str(choice.get("check_skill_option", "")).is_empty()
		):
			return {"error": "使用する技能を選択してください。"}
	var source_scene_id := str(session.get("current_scene_id", ""))
	var pre_rolls: Array[Dictionary] = []
	for pre_check_value in choice.get("pre_check_ids", []):
		var pre_check_id := str(pre_check_value)
		if bool(session.flags.get("_check_completed_%s" % pre_check_id, false)):
			continue
		var pre_check := _find_by_id(
			scenario.get("checks", []), "check_id", pre_check_id
		)
		if not pre_check.is_empty():
			var pre_result := _perform_check(pre_check, "", "pre_check")
			if not pre_result.roll.is_empty():
				pre_rolls.append(pre_result.roll)
	effects.apply_all(choice.get("immediate_effects", []), _context())
	var branch: Dictionary = {}
	last_roll = {}
	if not check_id.is_empty():
		var skill_option := (
			selected_skill_option
			if not selected_skill_option.is_empty()
			else str(choice.get("check_skill_option", ""))
		)
		var check_result := _perform_check(
			check,
			skill_option,
			"choice"
		)
		last_roll = check_result.roll
		branch = check_result.branch
	else:
		branch = choice.get("result_branches", {}).get("default", {})
	session.choice_history.append({
		"choice_id": choice_id,
		"label": str(choice.get("label", "")),
		"scene_id": source_scene_id,
		"roll_id": str(last_roll.get("roll_id", "")),
		"at": ModelFactory.now_iso()
	})
	session.event_log.append({
		"type": "choice",
		"choice_id": choice_id,
		"label": str(choice.get("label", "")),
		"scene_id": source_scene_id,
		"result_text": str(branch.get("text", "")),
		"roll": last_roll.duplicate(true),
		"pre_rolls": pre_rolls.duplicate(true),
		"at": ModelFactory.now_iso()
	})
	_apply_branch(branch, bool(choice.get("return_to_previous_scene", false)))
	var enter_rolls: Array[Dictionary] = []
	if str(session.get("ending_id", "")).is_empty():
		enter_rolls = _enter_current_scene()
	else:
		_finish()
	session.revision = int(session.get("revision", 0)) + 1
	return {
		"roll": last_roll,
		"pre_rolls": pre_rolls,
		"enter_rolls": enter_rolls,
		"branch": branch,
		"ending": ending()
	}

func ending() -> Dictionary:
	return _find_by_id(
		scenario.get("endings", []),
		"ending_id",
		str(session.get("ending_id", ""))
	)

func force_ending(ending_id: String) -> void:
	session.ending_id = ending_id
	_finish()

func consume_pending_rolls() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for roll_value in session.get("pending_rolls", []):
		if roll_value is Dictionary:
			result.append(roll_value)
	session.pending_rolls.clear()
	return result

func _perform_check(
	check: Dictionary,
	selected_option: String = "",
	source: String = "choice"
	) -> Dictionary:
	var check_id := str(check.get("check_id", ""))
	var check_type := str(check.get("type", "skill"))
	if check_type in ["action", "hazard"]:
		session.flags["_check_failed_%s" % check_id] = false
		session.flags["_check_completed_%s" % check_id] = true
		return {
			"roll": {},
			"branch": check.get("result_branches", {}).get("success", {})
		}
	var target := _resolve_check_target(check, selected_option)
	var roll := dice.roll_d100(str(target.label), int(target.value))
	roll["check_id"] = check_id
	roll["check_type"] = check_type
	var failed := str(roll.rank) in [DiceService.FAILURE, DiceService.FUMBLE]
	session.flags["_check_failed_%s" % check_id] = failed
	session.flags["_check_completed_%s" % check_id] = true
	if check_type == "san":
		var loss_expression: Variant = (
			check.get("success_loss", 0)
			if DiceService.is_success(str(roll.rank))
			else check.get("failure_loss", 0)
		)
		var loss := dice.roll_expression(loss_expression)
		roll["resource_loss"] = loss
	else:
		GrowthService.mark_from_roll(
			session,
			roll,
			bool(check.get("growth_eligible", true))
			and investigator.get("skills", {}).has(str(roll.get("skill", "")))
			and SkillCatalog.new().is_growth_allowed(str(roll.get("skill", "")))
		)
	session.roll_history.append(roll.duplicate(true))
	session.event_log.append({
		"type": "roll",
		"source": source,
		"check_id": check_id,
		"roll": roll.duplicate(true),
		"at": str(roll.get("created_at", ModelFactory.now_iso()))
	})
	if check_type == "san" and int(roll.get("resource_loss", 0)) > 0:
		effects.apply(
			{"type": "damage_san", "amount": int(roll.resource_loss)},
			_context()
		)
	var branch: Dictionary = check.get("result_branches", {}).get(str(roll.rank), {})
	return {"roll": roll, "branch": branch}

func _resolve_check_target(check: Dictionary, selected_option: String = "") -> Dictionary:
	var source_options: Variant = check.get("target_skill", [])
	var options: Array = (
		source_options if source_options is Array else [source_options]
	)
	if not selected_option.is_empty() and selected_option in options:
		return _resolve_target_option(selected_option)
	var best := {"label": "未定義", "value": 0}
	for option_value in options:
		var option := str(option_value)
		var candidate := _resolve_target_option(option)
		if int(candidate.value) > int(best.value):
			best = candidate
	return best

func _resolve_target_option(option: String) -> Dictionary:
	if option == "@SAN":
		return {"label": "SAN", "value": int(investigator.get("current_san", 0))}
	if option == "@IDEA":
		return {
			"label": "アイデア",
			"value": int(investigator.get("derived_stats", {}).get("idea", 0))
		}
	if option == "@LUCK":
		return {
			"label": "幸運",
			"value": int(investigator.get("derived_stats", {}).get("luck", 0))
		}
	if option == "@KNOWLEDGE":
		return {
			"label": "知識",
			"value": int(investigator.get("derived_stats", {}).get("knowledge", 0))
		}
	if option.begins_with("@") and "*" in option:
		var expression := option.trim_prefix("@").split("*")
		if expression.size() == 2:
			var stat_name := str(expression[0])
			var multiplier := int(expression[1])
			return {
				"label": "%s×%d" % [stat_name, multiplier],
				"value": int(investigator.get("attributes", {}).get(stat_name, 0)) * multiplier
			}
	return {
		"label": option,
		"value": int(investigator.get("skills", {}).get(option, 0))
	}

func _apply_branch(branch: Dictionary, return_to_previous: bool = false) -> void:
	effects.apply_all(branch.get("effects", []), _context())
	var next_scene := str(branch.get("next_scene_id", ""))
	var current_id := str(session.get("current_scene_id", ""))
	if return_to_previous or next_scene == "prev":
		if not session.scene_history.is_empty():
			session.current_scene_id = str(session.scene_history.pop_back())
	elif not next_scene.is_empty() and next_scene != current_id:
		session.scene_history.append(current_id)
		session.current_scene_id = next_scene
	var ending_id := str(branch.get("ending_id", ""))
	if not ending_id.is_empty():
		session.ending_id = ending_id

func _enter_current_scene() -> Array[Dictionary]:
	var enter_rolls: Array[Dictionary] = []
	var scene := current_scene()
	if scene.is_empty():
		return enter_rolls
	var visited_key := "_visited_%s" % str(scene.get("scene_id", ""))
	var should_apply := (
		not bool(session.flags.get(visited_key, false))
		or str(scene.get("revisit_policy", "once")) == "always"
	)
	if should_apply:
		session.event_log.append({
			"type": "scene",
			"scene_id": str(scene.get("scene_id", "")),
			"body": str(scene.get("body", "")),
			"at": ModelFactory.now_iso()
		})
		effects.apply_all(scene.get("enter_effects", []), _context())
		session.flags[visited_key] = true
		var enter_check_id := str(scene.get("enter_check_id", ""))
		if (
			not enter_check_id.is_empty()
			and not bool(
				session.flags.get(
					"_check_completed_%s" % enter_check_id,
					false
				)
			)
		):
			var check := _find_by_id(scenario.get("checks", []), "check_id", enter_check_id)
			if not check.is_empty():
				var check_result := _perform_check(check, "", "scene_enter")
				var roll: Dictionary = check_result.roll
				enter_rolls.append(roll)
				session.pending_rolls.append(roll.duplicate(true))
	var terminal := str(scene.get("terminal_ending_id", ""))
	if not terminal.is_empty():
		session.ending_id = terminal
		_finish()
	return enter_rolls

func _finish() -> void:
	if bool(session.get("growth_applied", false)):
		return
	var ending_data := ending()
	if ending_data.is_empty():
		return
	var is_lost := bool(ending_data.get("lost", false))
	effects.apply_all(ending_data.get("on_reach_effects", []), _context())
	session.session_state = "LOST" if is_lost else "COMPLETED"
	if is_lost:
		_clear_lost_investigator_statuses()
		InvestigatorService.mark_lost(investigator)
	else:
		InvestigatorService.set_status(investigator, "ACTIVE")
		for item_id in session.get("temporary_items", []):
			_add_unique(investigator.inventory, str(item_id))
	var scenario_id := str(scenario.get("scenario_id", ""))
	_add_unique(investigator.attempted_scenarios, scenario_id)
	_add_unique(account.completed_scenarios, scenario_id)
	var ending_id := str(ending_data.get("ending_id", ""))
	_add_unique(account.discovered_endings, ending_id)
	for title_value in ending_data.get("titles", []):
		_add_unique(account.titles, str(title_value))
	growth_results = GrowthService.apply_growth(investigator, session, dice)
	session["growth_applied"] = true
	if is_lost:
		account.historical_investigators.append({
			"investigator_id": investigator.investigator_id,
			"name": investigator.name,
			"occupation_id": investigator.occupation_id,
			"status": "LOST",
			"lost_in": scenario_id,
			"ending_id": ending_id
		})

func _context() -> Dictionary:
	return {
		"scenario_id": scenario.get("scenario_id", ""),
		"scenario": scenario,
		"account": account,
		"investigator": investigator,
		"session": session,
		"dice": dice
	}

func _find_choice(choice_id: String) -> Dictionary:
	var choice := _find_by_id(
		current_scene().get("choices", []), "choice_id", choice_id
	)
	if not choice.is_empty():
		return choice
	var scene := current_scene()
	if (
		bool(scene.get("allow_voluntary_exit", false))
		and choice_id == str(_voluntary_exit_choice(scene).get("choice_id", ""))
	):
		return _voluntary_exit_choice(scene)
	return {}

func _voluntary_exit_choice(scene: Dictionary) -> Dictionary:
	return {
		"choice_id": "%s_exit" % str(scene.get("scene_id", "")),
		"label": str(scene.get("voluntary_exit_label", "退去する")),
		"visible_conditions": [],
		"enabled_conditions": [],
		"disabled_reason": "",
		"required_check": "",
		"immediate_effects": [],
		"result_branches": {
			"default": {
				"effects": [],
				"ending_id": str(scene.get("exit_ending_id", ""))
			}
		}
	}

func _clear_lost_investigator_statuses() -> void:
	for status_value in scenario.get("statuses", []):
		if (
			status_value is Dictionary
			and str(status_value.get("scope", "")) == "investigator"
			and bool(status_value.get("lost_on_investigator_lost", false))
		):
			investigator.get("conditions", []).erase(
				str(status_value.get("status_id", ""))
			)

static func _find_by_id(values: Array, key: String, identifier: String) -> Dictionary:
	for value in values:
		if value is Dictionary and str(value.get(key, "")) == identifier:
			return value
	return {}

static func _add_unique(values: Array, value: String) -> void:
	if not value.is_empty() and value not in values:
		values.append(value)
