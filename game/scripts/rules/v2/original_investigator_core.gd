class_name OriginalInvestigatorCore
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const OriginalBoundaryKnowledge = preload("res://scripts/rules/v2/original_boundary_knowledge.gd")
const OriginalLossReason = preload("res://scripts/rules/v2/original_loss_reason.gd")

const DOWNED := "downed"
const EROSION_COLLAPSE := "erosion_collapse"
const CRITICAL_INJURY := "critical_injury"


static func vitality_max(config: OriginalRuleConfig, body: int) -> int:
	var safe_body := clampi(
		body,
		config.integer("ability_min"),
		config.integer("ability_max")
	)
	return (
		config.integer("vitality_base")
		+ safe_body * config.integer("vitality_per_body")
	)


static func focus_max(config: OriginalRuleConfig, will: int) -> int:
	var safe_will := clampi(
		will,
		config.integer("ability_min"),
		config.integer("ability_max")
	)
	return (
		config.integer("focus_base")
		+ safe_will * config.integer("focus_per_will")
	)


static func initialize_resources(
		config: OriginalRuleConfig,
		investigator: Dictionary
	) -> void:
	var abilities: Dictionary = investigator.get("abilities", {})
	var max_vitality := vitality_max(config, int(abilities.get("body", 0)))
	var max_focus := focus_max(config, int(abilities.get("will", 0)))
	if investigator.get("derived") is Dictionary:
		var derived: Dictionary = investigator.get("derived", {})
		derived["vitality_max"] = max_vitality
		derived["vitality_current"] = clampi(
			int(derived.get("vitality_current", max_vitality)), 0, max_vitality
		)
		derived["focus_max"] = max_focus
		derived["focus_current"] = clampi(
			int(derived.get("focus_current", max_focus)), 0, max_focus
		)
		derived["erosion"] = clampi(
			int(derived.get("erosion", config.integer("erosion_min"))),
			config.integer("erosion_min"),
			config.integer("erosion_max")
		)
		investigator["derived"] = derived
		if not investigator.get("statuses", []) is Array:
			investigator["statuses"] = []
		OriginalBoundaryKnowledge.initialize(config, investigator)
		return
	var resources: Dictionary = investigator.get("resources", {})
	resources["max_vitality"] = max_vitality
	resources["vitality"] = clampi(
		int(resources.get("vitality", max_vitality)), 0, max_vitality
	)
	resources["max_focus"] = max_focus
	resources["focus"] = clampi(
		int(resources.get("focus", max_focus)), 0, max_focus
	)
	resources["erosion"] = clampi(
		int(resources.get("erosion", config.integer("erosion_min"))),
		config.integer("erosion_min"),
		config.integer("erosion_max")
	)
	investigator["resources"] = resources
	if not investigator.get("states", []) is Array:
		investigator["states"] = []
	OriginalBoundaryKnowledge.initialize(config, investigator)


static func erosion_state(config: OriginalRuleConfig, erosion: int) -> String:
	var state := ""
	for threshold_value in config.erosion_thresholds():
		if not threshold_value is Dictionary:
			continue
		if erosion >= int(threshold_value.get("minimum", 0)):
			state = str(threshold_value.get("state", state))
	return state


static func modify_vitality(
		config: OriginalRuleConfig,
		investigator: Dictionary,
		amount: int
	) -> Dictionary:
	initialize_resources(config, investigator)
	var use_derived := investigator.get("derived") is Dictionary
	var resources: Dictionary = investigator.get("derived", {}) if use_derived else investigator.get("resources", {})
	var current_key := "vitality_current" if use_derived else "vitality"
	var maximum_key := "vitality_max" if use_derived else "max_vitality"
	var before := int(resources.get(current_key, 0))
	var after := clampi(
		before + amount,
		0,
		int(resources.get(maximum_key, 0))
	)
	resources[current_key] = after
	if use_derived:
		investigator["derived"] = resources
	else:
		investigator["resources"] = resources
	var entered_downed := false
	if after <= 0:
		entered_downed = _add_state(investigator, DOWNED)
	return {
		"before": before,
		"after": after,
		"entered_downed": entered_downed,
		"event": "downed" if entered_downed else "vitality_changed"
	}


static func recover_downed(
		config: OriginalRuleConfig,
		investigator: Dictionary,
		explicitly_allowed: bool,
		add_critical_injury: bool = false
	) -> bool:
	if not explicitly_allowed or DOWNED not in _states(investigator):
		return false
	var use_derived := investigator.get("derived") is Dictionary
	var resources: Dictionary = investigator.get("derived", {}) if use_derived else investigator.get("resources", {})
	var current_key := "vitality_current" if use_derived else "vitality"
	var maximum_key := "vitality_max" if use_derived else "max_vitality"
	resources[current_key] = mini(
		config.integer("downed_recovery_vitality"),
		int(resources.get(maximum_key, config.integer("downed_recovery_vitality")))
	)
	if use_derived:
		investigator["derived"] = resources
	else:
		investigator["resources"] = resources
	_states(investigator).erase(DOWNED)
	if add_critical_injury:
		_add_state(investigator, CRITICAL_INJURY)
	return true


static func modify_erosion(
		config: OriginalRuleConfig,
		investigator: Dictionary,
		amount: int,
		has_scenario_handler: bool = false
	) -> Dictionary:
	initialize_resources(config, investigator)
	var use_derived := investigator.get("derived") is Dictionary
	var resources: Dictionary = investigator.get("derived", {}) if use_derived else investigator.get("resources", {})
	var before := int(resources.get("erosion", 0))
	var after := clampi(
		before + amount,
		config.integer("erosion_min"),
		config.integer("erosion_max")
	)
	resources["erosion"] = after
	if use_derived:
		investigator["derived"] = resources
	else:
		investigator["resources"] = resources
	var breakpoint_triggered := false
	var event := "erosion_changed"
	if (
		after >= config.integer("erosion_max")
		and not bool(investigator.get("erosion_breakpoint_triggered", false))
	):
		breakpoint_triggered = true
		investigator["erosion_breakpoint_triggered"] = true
		event = "erosion_breakpoint"
		if not has_scenario_handler:
			_add_state(investigator, EROSION_COLLAPSE)
	return {
		"before": before,
		"after": after,
		"erosion_state": erosion_state(config, after),
		"event": event,
		"breakpoint_triggered": breakpoint_triggered,
		"scenario_handler_priority": breakpoint_triggered and has_scenario_handler,
		"fallback_collapse_applied": (
			breakpoint_triggered
			and not has_scenario_handler
			and EROSION_COLLAPSE in _states(investigator)
		)
	}


static func clear_erosion_collapse(
		investigator: Dictionary,
		explicitly_allowed: bool
	) -> bool:
	if (
		not explicitly_allowed
		or EROSION_COLLAPSE not in _states(investigator)
	):
		return false
	_states(investigator).erase(EROSION_COLLAPSE)
	return true


static func can_take_normal_action(investigator: Dictionary) -> bool:
	if bool(investigator.get("loss", {}).get("is_lost", false)):
		return false
	if str(investigator.get("status", "ACTIVE")) == "LOST":
		return false
	var states := _states(investigator)
	return DOWNED not in states and EROSION_COLLAPSE not in states


static func resolve_unrecovered_loss(investigator: Dictionary) -> String:
	var states := _states(investigator)
	if EROSION_COLLAPSE in states:
		return OriginalLossReason.EROSION_TRANSFORMATION
	if DOWNED in states:
		return OriginalLossReason.DEATH
	return ""


static func finalize_unrecovered_loss(investigator: Dictionary) -> bool:
	var reason := resolve_unrecovered_loss(investigator)
	return not reason.is_empty() and OriginalLossReason.mark_lost(investigator, reason)


static func _add_state(investigator: Dictionary, state_id: String) -> bool:
	var states := _states(investigator)
	if state_id in states:
		return false
	states.append(state_id)
	if int(investigator.get("schema_major", 1)) == 2 and investigator.has("statuses"):
		investigator["statuses"] = states
	else:
		investigator["states"] = states
	return true


static func _states(investigator: Dictionary) -> Array:
	if int(investigator.get("schema_major", 1)) == 2 and investigator.has("statuses"):
		return investigator.get("statuses", [])
	return investigator.get("states", [])
