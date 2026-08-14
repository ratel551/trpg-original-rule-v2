class_name SafeSaveV2Service
extends RefCounted

const BACKUP_COUNT := 3
const SaveDispatcher = preload("res://scripts/save/v2/save_dispatcher.gd")
const SaveV2Loader = preload("res://scripts/save/v2/save_v2_loader.gd")

var save_path: String
var dispatcher: SaveDispatcher
var v2_loader: SaveV2Loader
var last_error := ""
var last_recovery_source := ""


func _init(
		path: String = "user://saves/save_v2.json",
		dispatcher_value: SaveDispatcher = null,
		v2_loader_value: SaveV2Loader = null
	) -> void:
	save_path = path
	dispatcher = dispatcher_value if dispatcher_value != null else SaveDispatcher.new()
	v2_loader = v2_loader_value if v2_loader_value != null else SaveV2Loader.new()


func save(save_data: Dictionary) -> Dictionary:
	last_error = ""
	last_recovery_source = ""
	var candidate := save_data.duplicate(true)
	candidate["save_version"] = 2
	candidate["saved_at"] = Time.get_datetime_string_from_system(true)
	var validation := v2_loader.load(candidate)
	if not bool(validation.get("success", false)):
		last_error = "保存前validationに失敗しました: %s" % [validation.get("errors", [])]
		return {"success": false, "errors": validation.get("errors", [])}
	var absolute_path := ProjectSettings.globalize_path(save_path)
	DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir())
	var temporary_path := absolute_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		last_error = "temporary saveを作成できません。"
		return {"success": false, "errors": ["temporary_write_failed"]}
	file.store_string(JSON.stringify(candidate, "\t"))
	file.flush()
	file.close()
	var temporary_validation := _load_and_dispatch(temporary_path)
	if not bool(temporary_validation.get("success", false)) or str(temporary_validation.get("source_format", "")) != "save_v2":
		DirAccess.remove_absolute(temporary_path)
		last_error = "temporary saveの再読込validationに失敗しました。"
		return {"success": false, "errors": temporary_validation.get("errors", ["temporary_validation_failed"])}
	if not _rotate_backups(absolute_path):
		DirAccess.remove_absolute(temporary_path)
		return {"success": false, "errors": ["backup_rotation_failed"]}
	var replace_error := DirAccess.rename_absolute(temporary_path, absolute_path)
	if replace_error != OK:
		_restore_current_from_backup(absolute_path)
		last_error = "current saveを置換できません: %s" % error_string(replace_error)
		return {"success": false, "errors": ["atomic_replace_failed"]}
	return {"success": true, "errors": [], "path": save_path}


func load() -> Dictionary:
	last_error = ""
	last_recovery_source = ""
	var absolute_path := ProjectSettings.globalize_path(save_path)
	var candidates := [absolute_path]
	for generation in range(1, BACKUP_COUNT + 1):
		candidates.append(absolute_path + ".bak%d" % generation)
	var encountered := false
	var collected_errors: Array = []
	for index in range(candidates.size()):
		var candidate: String = candidates[index]
		if not FileAccess.file_exists(candidate):
			continue
		encountered = true
		var loaded := _load_and_dispatch(candidate)
		if bool(loaded.get("success", false)):
			last_recovery_source = "current" if index == 0 else "backup_%d" % index
			if index > 0:
				last_error = "%sから復旧しました。" % last_recovery_source
			loaded["source"] = last_recovery_source
			loaded["recovered"] = index > 0
			return loaded
		collected_errors.append({"source": candidate, "errors": loaded.get("errors", [])})
	last_error = "有効なsaveがありません。" if not encountered else "currentと全backupが破損しています。"
	return {
		"success": false,
		"errors": ["save_not_found"] if not encountered else ["all_save_generations_invalid"],
		"details": collected_errors,
		"fatal_recovery_required": encountered
	}


func has_any_save() -> bool:
	if FileAccess.file_exists(save_path):
		return true
	for generation in range(1, BACKUP_COUNT + 1):
		if FileAccess.file_exists(save_path + ".bak%d" % generation):
			return true
	return false


func delete_all() -> bool:
	last_error = ""
	var absolute_path := ProjectSettings.globalize_path(save_path)
	for suffix_value in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute_path + str(suffix_value)
		if FileAccess.file_exists(candidate):
			var error := DirAccess.remove_absolute(candidate)
			if error != OK:
				last_error = "save generationを削除できません。"
				return false
	return true


func _load_and_dispatch(absolute_path: String) -> Dictionary:
	if not FileAccess.file_exists(absolute_path):
		return {"success": false, "errors": ["file_not_found"]}
	var file := FileAccess.open(absolute_path, FileAccess.READ)
	if file == null:
		return {"success": false, "errors": ["file_open_failed"]}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {"success": false, "errors": ["save_json_invalid"]}
	var parsed: Variant = parser.data
	if not parsed is Dictionary:
		return {"success": false, "errors": ["save_json_invalid"]}
	return dispatcher.load(parsed)


func _rotate_backups(absolute_path: String) -> bool:
	var oldest := absolute_path + ".bak%d" % BACKUP_COUNT
	if FileAccess.file_exists(oldest):
		if DirAccess.remove_absolute(oldest) != OK:
			last_error = "最古backupを整理できません。"
			return false
	for generation in range(BACKUP_COUNT - 1, 0, -1):
		var source := absolute_path + ".bak%d" % generation
		var destination := absolute_path + ".bak%d" % (generation + 1)
		if FileAccess.file_exists(source):
			if DirAccess.rename_absolute(source, destination) != OK:
				last_error = "backupをローテーションできません。"
				return false
	if FileAccess.file_exists(absolute_path):
		if DirAccess.rename_absolute(absolute_path, absolute_path + ".bak1") != OK:
			last_error = "current saveをbackupできません。"
			return false
	return true


func _restore_current_from_backup(absolute_path: String) -> void:
	var backup := absolute_path + ".bak1"
	if not FileAccess.file_exists(absolute_path) and FileAccess.file_exists(backup):
		DirAccess.rename_absolute(backup, absolute_path)
