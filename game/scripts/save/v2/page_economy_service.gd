class_name PageEconomyService
extends RefCounted

const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")

var config: OriginalRuleConfig


func _init(config_value: OriginalRuleConfig = null) -> void:
	config = config_value if config_value != null else OriginalRuleConfig.new()


func grant_fragments(save_data: Dictionary, amount: int, reward_key: String) -> Dictionary:
	if int(save_data.get("save_version", 0)) != 2:
		return {"success": false, "applied": false, "error": "save_v2_required"}
	if amount < 0:
		return {"success": false, "applied": false, "error": "negative_fragment_reward"}
	if reward_key.strip_edges().is_empty():
		return {"success": false, "applied": false, "error": "reward_key_required"}
	var protagonist_value: Variant = save_data.get("protagonist")
	if not protagonist_value is Dictionary:
		return {"success": false, "applied": false, "error": "protagonist_required"}
	var protagonist: Dictionary = protagonist_value
	var progress: Dictionary = protagonist.get("global_progress", {})
	var ledger: Dictionary = progress.get("page_reward_ledger", {})
	if ledger.has(reward_key):
		return {
			"success": true, "applied": false, "duplicate": true,
			"reward_key": reward_key,
			"page_fragments": int(protagonist.get("page_fragments", 0)),
			"pages": int(protagonist.get("pages", 0)),
			"pages_gained": 0
		}
	var before_fragments := int(protagonist.get("page_fragments", 0))
	var before_pages := int(protagonist.get("pages", 0))
	var total_fragments := before_fragments + amount
	var fragments_per_page := config.integer("page_fragments_per_page")
	var pages_gained := total_fragments / fragments_per_page
	var remaining_fragments := total_fragments % fragments_per_page
	protagonist["page_fragments"] = remaining_fragments
	protagonist["pages"] = before_pages + pages_gained
	ledger[reward_key] = {
		"fragments_granted": amount,
		"pages_gained": pages_gained,
		"remaining_fragments": remaining_fragments
	}
	progress["page_reward_ledger"] = ledger
	protagonist["global_progress"] = progress
	save_data["protagonist"] = protagonist
	return {
		"success": true, "applied": true, "duplicate": false,
		"reward_key": reward_key,
		"fragments_granted": amount,
		"fragments_before": before_fragments,
		"page_fragments": remaining_fragments,
		"pages_before": before_pages,
		"pages": before_pages + pages_gained,
		"pages_gained": pages_gained
	}


func spend_pages(save_data: Dictionary, amount: int, transaction_key: String) -> Dictionary:
	if int(save_data.get("save_version", 0)) != 2:
		return {"success": false, "applied": false, "error": "save_v2_required"}
	if amount <= 0 or transaction_key.strip_edges().is_empty():
		return {"success": false, "applied": false, "error": "invalid_page_spend"}
	var protagonist: Dictionary = save_data.get("protagonist", {})
	var progress: Dictionary = protagonist.get("global_progress", {})
	var ledger: Dictionary = progress.get("page_spend_ledger", {})
	if ledger.has(transaction_key):
		return {"success": true, "applied": false, "duplicate": true, "pages": int(protagonist.get("pages", 0))}
	var before := int(protagonist.get("pages", 0))
	if before < amount:
		return {"success": false, "applied": false, "error": "insufficient_pages", "pages": before, "required": amount}
	protagonist["pages"] = before - amount
	ledger[transaction_key] = {"pages_spent": amount, "pages_after": before - amount}
	progress["page_spend_ledger"] = ledger
	protagonist["global_progress"] = progress
	save_data["protagonist"] = protagonist
	return {"success": true, "applied": true, "duplicate": false, "pages_before": before, "pages": before - amount, "pages_spent": amount}
