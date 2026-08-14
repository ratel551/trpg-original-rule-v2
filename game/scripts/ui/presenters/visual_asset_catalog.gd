class_name VisualAssetCatalog
extends RefCounted

const MANIFEST_PATH := "res://data/assets/assets_manifest.json"

var manifest_version := ""
var load_error := ""
var _assets_by_id: Dictionary = {}
var _assets_by_entity: Dictionary = {}


func _init(manifest_path: String = MANIFEST_PATH) -> void:
	_load_manifest(manifest_path)


func is_ready() -> bool:
	return load_error.is_empty() and not _assets_by_id.is_empty()


func asset(asset_id: String) -> Dictionary:
	return _assets_by_id.get(asset_id, {}).duplicate(true)


func resolve_path(asset_id: String, fallback: String = "") -> String:
	var entry: Dictionary = _assets_by_id.get(asset_id, {})
	var result := _entry_path(entry, fallback)
	if not result.is_empty():
		return result
	if str(entry.get("entity_id", "")) == "nox" and asset_id != "nox_normal":
		return _entry_path(_assets_by_id.get("nox_normal", {}), fallback)
	return ""


func resolve_entity_path(
	scenario_id: String,
	entity_id: String,
	types: Array = [],
	variant: String = "",
	fallback: String = ""
	) -> String:
	var entry := find_entity(scenario_id, entity_id, types, variant)
	return _entry_path(entry, fallback)


func find_entity(
	scenario_id: String,
	entity_id: String,
	types: Array = [],
	variant: String = ""
	) -> Dictionary:
	if entity_id.strip_edges().is_empty():
		return {}
	var entries: Array = []
	entries.append_array(_assets_by_entity.get(_entity_key(scenario_id, entity_id), []))
	entries.append_array(_assets_by_entity.get(_entity_key("shared", entity_id), []))
	var best: Dictionary = {}
	var best_score := -1
	for value in entries:
		if not value is Dictionary:
			continue
		var candidate: Dictionary = value
		if not types.is_empty() and str(candidate.get("type", "")) not in types:
			continue
		var candidate_variant := str(candidate.get("variant", ""))
		if not variant.is_empty() and candidate_variant != variant:
			continue
		var score := _entry_score(candidate)
		if candidate_variant in ["neutral", "normal", "default"]:
			score += 2
		if score > best_score:
			best = candidate
			best_score = score
	return best.duplicate(true)


func entries_for_scope(scenario_id: String, type_filter: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for value in _assets_by_id.values():
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		if str(entry.get("scope", "")) != scenario_id:
			continue
		if not type_filter.is_empty() and str(entry.get("type", "")) != type_filter:
			continue
		result.append(entry.duplicate(true))
	return result


func _load_manifest(manifest_path: String) -> void:
	if not FileAccess.file_exists(manifest_path):
		load_error = "visual asset manifest is missing: %s" % manifest_path
		return
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		load_error = "visual asset manifest cannot be opened: %s" % manifest_path
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		load_error = "visual asset manifest is not a JSON object"
		return
	manifest_version = str(parsed.get("manifest_version", ""))
	for value in parsed.get("assets", []):
		if not value is Dictionary:
			continue
		var entry: Dictionary = value
		var asset_id := str(entry.get("asset_id", ""))
		if asset_id.is_empty():
			continue
		_assets_by_id[asset_id] = entry.duplicate(true)
		var scope := str(entry.get("scope", "shared"))
		var entity_id := str(entry.get("entity_id", ""))
		if entity_id.is_empty():
			continue
		var key := _entity_key(scope, entity_id)
		if not _assets_by_entity.has(key):
			_assets_by_entity[key] = []
		_assets_by_entity[key].append(entry.duplicate(true))


func _entry_path(entry: Dictionary, fallback: String) -> String:
	if not entry.is_empty():
		var stable_path := str(entry.get("path", ""))
		if not stable_path.is_empty() and ResourceLoader.exists(stable_path):
			return stable_path
		for candidate_value in entry.get("existing_candidates", []):
			var candidate := str(candidate_value)
			if not candidate.is_empty() and ResourceLoader.exists(candidate):
				return candidate
	if not fallback.is_empty() and ResourceLoader.exists(fallback):
		return fallback
	return ""


func _entry_score(entry: Dictionary) -> int:
	var score := 0
	match str(entry.get("status", "planned")):
		"approved": score += 30
		"candidate": score += 20
		"planned": score += 10
	var stable_path := str(entry.get("path", ""))
	if not stable_path.is_empty() and ResourceLoader.exists(stable_path):
		score += 8
	for candidate_value in entry.get("existing_candidates", []):
		if ResourceLoader.exists(str(candidate_value)):
			score += 4
			break
	return score


func _entity_key(scope: String, entity_id: String) -> String:
	return "%s|%s" % [scope, entity_id]
