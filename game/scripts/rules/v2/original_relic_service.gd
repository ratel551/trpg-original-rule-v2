class_name OriginalRelicService
extends RefCounted


static func acquire(
		investigator: Dictionary,
		definition: Dictionary,
		reward_key: String,
		acquired_at: String = ""
	) -> Dictionary:
	if reward_key.strip_edges().is_empty():
		return {"success": false, "applied": false, "error": "reward_key_required"}
	var relic_id := str(definition.get("id", definition.get("item_id", "")))
	if relic_id.is_empty():
		return {"success": false, "applied": false, "error": "relic_id_required"}
	var progression: Dictionary = investigator.get("progression", {})
	var ledger: Dictionary = progression.get("relic_reward_ledger", {})
	if ledger.has(reward_key):
		return {
			"success": true, "applied": false, "duplicate": true,
			"relic_id": relic_id
		}
	var inventory: Dictionary = investigator.get("inventory", {})
	var owned: Array = inventory.get("relics", [])
	for value in owned:
		if value is Dictionary and str(value.get("id", "")) == relic_id:
			ledger[reward_key] = {"relic_id": relic_id, "duplicate": true}
			progression["relic_reward_ledger"] = ledger
			investigator["progression"] = progression
			return {"success": true, "applied": false, "duplicate": true, "relic_id": relic_id}
	var relic := {
		"id": relic_id,
		"display_name": str(definition.get("display_name", definition.get("name", relic_id))),
		"description": str(definition.get("description", "")),
		"rarity": str(definition.get("rarity", "N")),
		"effect": definition.get("effect", {}).duplicate(true),
		"source_scenario": str(definition.get("source_scenario", "")),
		"acquired_at": acquired_at if not acquired_at.is_empty() else Time.get_datetime_string_from_system(true)
	}
	owned.append(relic)
	inventory["relics"] = owned
	investigator["inventory"] = inventory
	ledger[reward_key] = {"relic_id": relic_id, "duplicate": false}
	progression["relic_reward_ledger"] = ledger
	investigator["progression"] = progression
	return {"success": true, "applied": true, "duplicate": false, "relic_id": relic_id, "relic": relic}


static func equip(investigator: Dictionary, relic_id: String) -> Dictionary:
	var relic := find_owned(investigator, relic_id)
	if relic.is_empty():
		return {"success": false, "applied": false, "error": "relic_not_owned"}
	var inventory: Dictionary = investigator.get("inventory", {})
	if str(inventory.get("relic", "")) == relic_id:
		return {"success": true, "applied": false, "duplicate": true, "relic_id": relic_id}
	var previous := str(inventory.get("relic", ""))
	inventory["relic"] = relic_id
	investigator["inventory"] = inventory
	return {"success": true, "applied": true, "relic_id": relic_id, "previous_relic_id": previous}


static func unequip(investigator: Dictionary) -> Dictionary:
	var inventory: Dictionary = investigator.get("inventory", {})
	var previous := str(inventory.get("relic", ""))
	if previous.is_empty():
		return {"success": true, "applied": false, "duplicate": true}
	inventory["relic"] = ""
	investigator["inventory"] = inventory
	return {"success": true, "applied": true, "relic_id": previous}


static func find_owned(investigator: Dictionary, relic_id: String) -> Dictionary:
	for value in investigator.get("inventory", {}).get("relics", []):
		if value is Dictionary and str(value.get("id", "")) == relic_id:
			return value
	return {}


static func equipped(investigator: Dictionary) -> Dictionary:
	return find_owned(investigator, str(investigator.get("inventory", {}).get("relic", "")))


static func check_modifier(investigator: Dictionary, skill_id: String) -> Dictionary:
	var relic := equipped(investigator)
	if relic.is_empty():
		return {"amount": 0, "label": ""}
	var effect: Dictionary = relic.get("effect", {})
	if str(effect.get("type", "")) != "success_rate_modifier":
		return {"amount": 0, "label": ""}
	var skill_ids: Array = effect.get("skill_ids", [])
	if not skill_ids.is_empty() and skill_id not in skill_ids:
		return {"amount": 0, "label": ""}
	return {
		"amount": int(effect.get("amount", 0)),
		"label": str(relic.get("display_name", relic.get("id", "遺物"))),
		"relic_id": str(relic.get("id", ""))
	}
