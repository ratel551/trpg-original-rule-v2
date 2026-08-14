class_name ScenarioEndingRewardService
extends RefCounted

const PageEconomyService = preload("res://scripts/save/v2/page_economy_service.gd")
const ScenarioIdentity = preload("res://scripts/scenario/scenario_identity.gd")

var page_economy := PageEconomyService.new()


func apply_ending_reward(
		save_data: Dictionary,
		scenario: Dictionary,
		ending: Dictionary,
		session: Dictionary
	) -> Dictionary:
	if ScenarioIdentity.schema_major(scenario) != 2:
		return {"success": true, "applied": false, "legacy_ignored": true}
	var ending_id := str(ending.get("ending_id", ""))
	if ending_id.is_empty():
		return {"success": false, "applied": false, "error": "ending_id_required"}
	var fragments := _fragment_amount(ending)
	var reward_key := "%s:%s" % [ScenarioIdentity.key_for_scenario(scenario), ending_id]
	var result := page_economy.grant_fragments(save_data, fragments, reward_key)
	result["scenario_key"] = ScenarioIdentity.key_for_scenario(scenario)
	result["ending_id"] = ending_id
	result["lost"] = bool(ending.get("lost", false))
	session["ending_reward"] = result.duplicate(true)
	return result


static func _fragment_amount(ending: Dictionary) -> int:
	for effect_value in ending.get("effects", []):
		if effect_value is Dictionary and str(effect_value.get("type", "")) == "page_fragment_hook":
			return maxi(0, int(effect_value.get("metadata", {}).get("amount", 0)))
	return maxi(0, int(ending.get("metadata", {}).get("reward_fragments", 0)))
