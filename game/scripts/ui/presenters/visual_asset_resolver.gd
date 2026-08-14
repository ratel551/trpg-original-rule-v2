class_name VisualAssetResolver
extends RefCounted

const MAPPING_PATH := "res://data/ui/visual_mappings.json"
const VisualAssets = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")

var _mappings: Dictionary = {}
var _catalog := VisualAssets.new()

func _init() -> void:
	if not FileAccess.file_exists(MAPPING_PATH):
		return
	var file := FileAccess.open(MAPPING_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_mappings = parsed

func resolve(scenario_id: String, scene: Dictionary) -> Dictionary:
	var scenario_map: Dictionary = _mappings.get(scenario_id, {})
	var scene_key := str(scene.get("scene_id", ""))
	var background_key := str(scene.get("background_id", scene.get("metadata", {}).get("background_id", "")))
	var defaults: Dictionary = scenario_map.get("_default", {})
	var mapped: Dictionary = defaults.duplicate(true)
	var background_mapping: Dictionary = scenario_map.get(background_key, {})
	mapped.merge(background_mapping, true)
	var scene_mapping: Dictionary = scenario_map.get(scene_key, {})
	mapped.merge(scene_mapping, true)
	var background_variant := _background_variant(scene_key)
	var manifest_background := _catalog.resolve_entity_path(
		scenario_id,
		background_key,
		["background"],
		background_variant,
		str(mapped.get("background_image", ""))
	)
	var portrait_ids: Array = mapped.get("character_portrait_ids", []).duplicate()
	if portrait_ids.is_empty():
		var speaker_id := str(scene.get("metadata", {}).get("speaker_id", ""))
		if not speaker_id.is_empty():
			portrait_ids.append(speaker_id)
	return {
		"background_image": manifest_background,
		"portrait_image": str(mapped.get("portrait_image", "")),
		"overlay_image": str(mapped.get("overlay_image", "")),
		"illustration_image": str(mapped.get("illustration_image", "")),
		"character_portrait_ids": portrait_ids,
		"voice_cue": str(mapped.get("voice_cue", "")),
		"ambience": str(mapped.get("ambience", "")),
		"objective": str(mapped.get("objective", ""))
	}


func asset_path(asset_id: String, fallback: String = "") -> String:
	return _catalog.resolve_path(asset_id, fallback)


func entity_path(
	scenario_id: String,
	entity_id: String,
	types: Array = [],
	variant: String = "",
	fallback: String = ""
	) -> String:
	return _catalog.resolve_entity_path(
		scenario_id, entity_id, types, variant, fallback
	)


func _background_variant(scene_id: String) -> String:
	if scene_id in [
		"s_climax", "s_sync_check", "scene_climax", "scene_sync",
		"s_lost_warning", "s_lost_confirm", "scene_lost_warning",
		"scene_lost_confirm"
	]:
		return "abnormal"
	return ""
