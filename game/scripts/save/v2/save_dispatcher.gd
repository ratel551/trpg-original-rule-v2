class_name SaveDispatcher
extends RefCounted

const LegacySaveLoader = preload("res://scripts/save/v2/legacy_save_loader.gd")
const SaveV2Loader = preload("res://scripts/save/v2/save_v2_loader.gd")

var legacy_loader: LegacySaveLoader
var v2_loader: SaveV2Loader


func _init(
		legacy_loader_value: LegacySaveLoader = null,
		v2_loader_value: SaveV2Loader = null
	) -> void:
	legacy_loader = legacy_loader_value if legacy_loader_value != null else LegacySaveLoader.new()
	v2_loader = v2_loader_value if v2_loader_value != null else SaveV2Loader.new()


func load(source: Dictionary) -> Dictionary:
	if source.is_empty():
		return {"success": false, "errors": ["save_is_empty"]}
	if not source.has("save_version"):
		return legacy_loader.load(source)
	match int(source.get("save_version", 0)):
		1:
			return legacy_loader.load(source)
		2:
			return v2_loader.load(source)
		_:
			return {"success": false, "errors": ["unsupported_save_version"]}


static func runtime_id_for_session(session: Dictionary) -> String:
	if session.is_empty():
		return ""
	return "legacy" if int(session.get("schema_major", 1)) == 1 else "original"
