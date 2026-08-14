class_name ScenarioDrawService
extends RefCounted

const DEFAULT_POOL_PATH := "res://data/rules/v2/scenario_draw_pool.json"
const RARITIES := ["N", "R", "SR", "SSR", "EX"]
const OriginalRandomSource = preload("res://scripts/rules/v2/original_random_source.gd")
const OriginalRuleConfig = preload("res://scripts/rules/v2/original_rule_config.gd")
const PageEconomyService = preload("res://scripts/save/v2/page_economy_service.gd")
const ScenarioRepository = preload("res://scripts/scenario/scenario_repository.gd")

var config: OriginalRuleConfig
var repository: ScenarioRepository
var random_source: Variant
var pool: Dictionary
var economy: PageEconomyService


func _init(
		config_value: OriginalRuleConfig = null,
		repository_value: ScenarioRepository = null,
		random_source_value: Variant = null,
		pool_override: Dictionary = {}
	) -> void:
	config = config_value if config_value != null else OriginalRuleConfig.new()
	repository = repository_value if repository_value != null else ScenarioRepository.new()
	if repository.list_by_major(2, true).is_empty():
		repository.load_all()
	random_source = random_source_value if random_source_value != null else OriginalRandomSource.new()
	pool = pool_override.duplicate(true) if not pool_override.is_empty() else _load_pool()
	economy = PageEconomyService.new(config)


func eligible_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in pool.get("entries", []):
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if int(entry.get("schema_major", 0)) != 2:
			continue
		var rarity := str(entry.get("rarity", ""))
		if rarity not in RARITIES:
			continue
		var scenario := repository.get_scenario_version(str(entry.get("scenario_id", "")), 2)
		if scenario.is_empty() or bool(scenario.get("development_only", false)):
			continue
		var accepted := entry.duplicate(true)
		accepted["scenario_key"] = "v2:%s" % str(entry.get("scenario_id", ""))
		accepted["title"] = str(scenario.get("title", ""))
		var metadata: Dictionary = scenario.get("metadata", {})
		accepted["danger"] = str(entry.get("danger", metadata.get("danger", "不明")))
		accepted["tendency"] = str(entry.get("tendency", metadata.get("recommended_tendency", "調査")))
		accepted["reward_tendency"] = str(entry.get("reward_tendency", metadata.get("reward_tendency", "成長・頁片")))
		result.append(accepted)
	return result


func draw(save_data: Dictionary, draw_id: String) -> Dictionary:
	if int(save_data.get("save_version", 0)) != 2:
		return {"success": false, "applied": false, "error": "save_v2_required"}
	if draw_id.strip_edges().is_empty():
		return {"success": false, "applied": false, "error": "draw_id_required"}
	var protagonist: Dictionary = save_data.get("protagonist", {})
	var progress: Dictionary = protagonist.get("global_progress", {})
	var draw_ledger: Dictionary = progress.get("scenario_draw_ledger", {})
	if draw_ledger.has(draw_id):
		var receipt: Dictionary = draw_ledger.get(draw_id, {}).duplicate(true)
		receipt["success"] = true
		receipt["applied"] = false
		receipt["duplicate_request"] = true
		return receipt
	var draw_config := config.scenario_draw_config()
	var cost := int(draw_config.get("page_cost", 1))
	if int(protagonist.get("pages", 0)) < cost:
		return {"success": false, "applied": false, "error": "insufficient_pages", "required": cost}
	var candidates := eligible_entries()
	if candidates.is_empty():
		return {"success": false, "applied": false, "error": "no_eligible_scenarios"}
	var selected := _select_candidate(candidates, draw_config.get("rarity_rates", {}))
	if selected.is_empty():
		return {"success": false, "applied": false, "error": "candidate_selection_failed"}
	var spend := economy.spend_pages(save_data, cost, "scenario_draw:%s" % draw_id)
	if not bool(spend.get("applied", false)):
		return spend
	protagonist = save_data.get("protagonist", {})
	var unlocked: Array = protagonist.get("unlocked_scenarios", [])
	var scenario_key := str(selected.get("scenario_key", ""))
	var was_duplicate := scenario_key in unlocked
	var fragment_result := {}
	if was_duplicate:
		var amount := int(draw_config.get("duplicate_fragment_compensation", {}).get(str(selected.rarity), 0))
		fragment_result = economy.grant_fragments(save_data, amount, "scenario_draw_duplicate:%s" % draw_id)
	else:
		unlocked.append(scenario_key)
		protagonist["unlocked_scenarios"] = unlocked
		save_data["protagonist"] = protagonist
	var receipt := {
		"success": true, "applied": true, "duplicate_request": false,
		"draw_id": draw_id, "scenario_id": str(selected.scenario_id),
		"scenario_key": scenario_key, "title": str(selected.title),
		"rarity": str(selected.rarity), "was_duplicate": was_duplicate,
		"danger": str(selected.get("danger", "不明")),
		"tendency": str(selected.get("tendency", "調査")),
		"reward_tendency": str(selected.get("reward_tendency", "成長・頁片")),
		"page_cost": cost, "fragment_compensation": int(fragment_result.get("fragments_granted", 0))
	}
	protagonist = save_data.get("protagonist", {})
	progress = protagonist.get("global_progress", {})
	draw_ledger = progress.get("scenario_draw_ledger", {})
	draw_ledger[draw_id] = receipt.duplicate(true)
	progress["scenario_draw_ledger"] = draw_ledger
	protagonist["global_progress"] = progress
	save_data["protagonist"] = protagonist
	return receipt


func _select_candidate(candidates: Array[Dictionary], rates: Dictionary) -> Dictionary:
	var available_rarities: Array[String] = []
	var total := 0
	for rarity in RARITIES:
		for candidate in candidates:
			if str(candidate.get("rarity", "")) == rarity:
				available_rarities.append(rarity)
				total += maxi(0, int(rates.get(rarity, 0)))
				break
	if total <= 0:
		return {}
	var rarity_roll := 1 + ((clampi(int(random_source.sample_1_to_100()), 1, 100) - 1) * total) / 100
	var selected_rarity := available_rarities[0]
	var cursor := 0
	for rarity in available_rarities:
		cursor += int(rates.get(rarity, 0))
		if rarity_roll <= cursor:
			selected_rarity = rarity
			break
	var matching: Array[Dictionary] = []
	for candidate in candidates:
		if str(candidate.get("rarity", "")) == selected_rarity:
			matching.append(candidate)
	var index := ((clampi(int(random_source.sample_1_to_100()), 1, 100) - 1) * matching.size()) / 100
	return matching[mini(index, matching.size() - 1)].duplicate(true)


func _load_pool() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DEFAULT_POOL_PATH))
	return parsed if parsed is Dictionary else {}
