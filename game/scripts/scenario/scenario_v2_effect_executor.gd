class_name ScenarioV2EffectExecutor
extends RefCounted

const OriginalBoundaryKnowledge = preload("res://scripts/rules/v2/original_boundary_knowledge.gd")
const OriginalGrowthCore = preload("res://scripts/rules/v2/original_growth_core.gd")
const OriginalInvestigatorCore = preload("res://scripts/rules/v2/original_investigator_core.gd")
const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")

var config: OriginalRuleConfig


func _init(config_value: OriginalRuleConfig = null) -> void:
	config = config_value if config_value != null else OriginalRuleConfig.new()


func apply_all(
		effects: Array,
		save_data: Dictionary,
		investigator: Dictionary,
		session: Dictionary,
		scenario: Dictionary,
		handling_erosion_breakpoint: bool = false
	) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for effect_value in effects:
		if not effect_value is Dictionary:
			continue
		var once_key := str(effect_value.get("effect_once_key", ""))
		if bool(effect_value.get("once_per_session", false)):
			var applied_once: Dictionary = session.get("applied_once_effects", {})
			if once_key.is_empty():
				once_key = _fallback_once_key(effect_value)
			if applied_once.has(once_key):
				var skipped := {
					"type": str(effect_value.get("type", "")),
					"applied": false,
					"skipped_once": true,
					"effect_once_key": once_key
				}
				events.append(skipped)
				continue
		var event := apply(
			effect_value, save_data, investigator, session, scenario,
			handling_erosion_breakpoint
		)
		if bool(effect_value.get("once_per_session", false)):
			var applied_once: Dictionary = session.get("applied_once_effects", {})
			applied_once[once_key] = true
			session["applied_once_effects"] = applied_once
			event["effect_once_key"] = once_key
		events.append(event)
		var runtime_events: Array = session.get("runtime_events", [])
		runtime_events.append(event.duplicate(true))
		session["runtime_events"] = runtime_events
	return events


static func _fallback_once_key(effect: Dictionary) -> String:
	return "effect:%s:%s" % [
		str(effect.get("type", "unknown")),
		str(effect.get("amount", effect.get("status_id", effect.get("flag_id", "once"))))
	]


func apply(
		effect: Dictionary,
		save_data: Dictionary,
		investigator: Dictionary,
		session: Dictionary,
		scenario: Dictionary,
		handling_erosion_breakpoint: bool = false
	) -> Dictionary:
	var effect_type := str(effect.get("type", ""))
	var event := {"type": effect_type, "applied": false}
	match effect_type:
		"modify_vitality":
			var result := OriginalInvestigatorCore.modify_vitality(config, investigator, int(effect.get("amount", 0)))
			event.merge(result, true)
			event.applied = int(result.get("before", 0)) != int(result.get("after", 0)) or bool(result.get("entered_downed", false))
		"modify_focus":
			var derived: Dictionary = investigator.get("derived", {})
			var before := int(derived.get("focus_current", 0))
			var after := clampi(before + int(effect.get("amount", 0)), 0, int(derived.get("focus_max", before)))
			derived["focus_current"] = after
			investigator["derived"] = derived
			event.merge({"before": before, "after": after, "applied": before != after}, true)
		"modify_erosion":
			var has_handler: bool = scenario.get("erosion_breakpoint", {}) is Dictionary and not scenario.get("erosion_breakpoint", {}).is_empty()
			var erosion_result := OriginalInvestigatorCore.modify_erosion(
				config, investigator, int(effect.get("amount", 0)), has_handler
			)
			event.merge(erosion_result, true)
			event.applied = int(erosion_result.get("before", 0)) != int(erosion_result.get("after", 0))
			if bool(erosion_result.get("breakpoint_triggered", false)) and has_handler and not handling_erosion_breakpoint:
				var handler_events := apply_all(
					scenario.get("erosion_breakpoint", {}).get("effects", []),
					save_data, investigator, session, scenario, true
				)
				event["breakpoint_events"] = handler_events
		"modify_boundary_knowledge":
			var knowledge_result := OriginalBoundaryKnowledge.add_from_special_source(
				config, investigator, int(effect.get("amount", 0)),
				str(effect.get("reason", scenario.get("scenario_id", "scenario_v2")))
			)
			event.merge(knowledge_result, true)
		"add_status":
			event.applied = _add_unique(investigator.get("statuses", []), str(effect.get("status_id", "")))
		"remove_status":
			event.applied = _erase_value(investigator.get("statuses", []), str(effect.get("status_id", "")))
		"add_item":
			event.applied = _add_item(investigator, session, effect)
		"remove_item":
			event.applied = _remove_item(investigator, session, str(effect.get("item_id", "")))
		"learn_magic":
			var learned: Array = investigator.get("magic", {}).get("learned_magic_ids", [])
			event.applied = _add_unique(learned, str(effect.get("magic_id", "")))
			investigator.get("magic", {})["learned_magic_ids"] = learned
		"add_growth_points":
			var before_growth := int(investigator.get("progression", {}).get("unspent_growth_points", 0))
			var after_growth := OriginalGrowthCore.add_growth_points(investigator, int(effect.get("amount", 0)))
			event.merge({"before": before_growth, "after": after_growth, "applied": before_growth != after_growth}, true)
		"set_flag":
			var flags: Dictionary = session.get("flags", {})
			var flag_id := str(effect.get("flag_id", ""))
			var old_value: Variant = flags.get(flag_id)
			flags[flag_id] = effect.get("value", true)
			session["flags"] = flags
			event.applied = old_value != flags[flag_id]
		"unset_flag":
			var unset_flags: Dictionary = session.get("flags", {})
			event.applied = unset_flags.erase(str(effect.get("flag_id", "")))
			session["flags"] = unset_flags
		"set_scenario_state":
			var old_state := str(session.get("scenario_state", ""))
			session["scenario_state"] = str(effect.get("state", ""))
			event.applied = old_state != str(session.scenario_state)
		"apply_loss":
			var old_reason := str(session.get("pending_loss_reason", ""))
			session["pending_loss_reason"] = str(effect.get("loss_reason", "scenario_specific"))
			event.applied = old_reason != str(session.pending_loss_reason)
		"recover_downed":
			event.applied = OriginalInvestigatorCore.recover_downed(
				config, investigator, true, bool(effect.get("add_critical_injury", false))
			)
		"page_fragment_hook", "ending_archive_hook":
			var hooks: Array = session.get("hooks", [])
			var hook := {
				"type": effect_type,
				"hook_id": str(effect.get("hook_id", "")),
				"metadata": effect.get("metadata", {}).duplicate(true)
			}
			hooks.append(hook)
			session["hooks"] = hooks
			event.applied = true
			# Ending hooks are consumed exactly once by ScenarioEndingRewardService.
		"modify_nox_affinity":
			var protagonist: Dictionary = save_data.get("protagonist", {})
			var before_affinity := int(protagonist.get("nox_affinity", 0))
			var after_affinity := before_affinity + int(effect.get("amount", 0))
			protagonist["nox_affinity"] = after_affinity
			save_data["protagonist"] = protagonist
			event.merge({"before": before_affinity, "after": after_affinity, "applied": before_affinity != after_affinity}, true)
	return event


func _add_item(investigator: Dictionary, session: Dictionary, effect: Dictionary) -> bool:
	var item_id := str(effect.get("item_id", ""))
	var slot := str(effect.get("inventory_slot", "scenario"))
	if slot == "scenario":
		return _add_unique(session.get("scenario_inventory", []), item_id)
	var inventory: Dictionary = investigator.get("inventory", {})
	if slot in ["weapon", "armor", "relic"]:
		var changed := str(inventory.get(slot, "")) != item_id
		inventory[slot] = item_id
		investigator["inventory"] = inventory
		return changed
	var values: Array = inventory.get(slot, [])
	var applied := _add_unique(values, item_id)
	inventory[slot] = values
	investigator["inventory"] = inventory
	return applied


func _remove_item(investigator: Dictionary, session: Dictionary, item_id: String) -> bool:
	var applied := _erase_value(session.get("scenario_inventory", []), item_id)
	var inventory: Dictionary = investigator.get("inventory", {})
	for scalar_slot in ["weapon", "armor", "relic"]:
		if str(inventory.get(scalar_slot, "")) == item_id:
			inventory[scalar_slot] = ""
			applied = true
	for list_slot in ["tools", "consumables"]:
		applied = _erase_value(inventory.get(list_slot, []), item_id) or applied
	investigator["inventory"] = inventory
	return applied


func _add_unique(values: Array, value: String) -> bool:
	if value.is_empty() or value in values:
		return false
	values.append(value)
	return true


func _erase_value(values: Array, value: String) -> bool:
	var index := values.find(value)
	if index < 0:
		return false
	values.remove_at(index)
	return true
