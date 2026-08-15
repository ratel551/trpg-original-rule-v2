class_name V3SaveService
extends RefCounted

const SAVE_PATH := "user://saves/save_v3.json"
const BACKUP_COUNT := 3

var path: String

func _init(save_path: String = SAVE_PATH) -> void:
	path = save_path

func exists() -> bool:
	return FileAccess.file_exists(path)

func save(save_data: Dictionary) -> Dictionary:
	var errors := V3SaveValidator.validate(save_data)
	if not errors.is_empty():
		return {"ok": false, "error": "validation_failed", "errors": errors}
	V3SaveModel.touch(save_data)
	var absolute_dir := ProjectSettings.globalize_path(path.get_base_dir())
	var dir_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		return {"ok": false, "error": "directory_create_failed"}
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "temporary_open_failed"}
	file.store_string(JSON.stringify(save_data, "  "))
	file.flush()
	file.close()
	var verification := _read_path(temporary)
	if not bool(verification.get("ok", false)):
		return {"ok": false, "error": "temporary_validation_failed"}
	_rotate_backups()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak1"))
	var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path))
	if rename_error != OK:
		return {"ok": false, "error": "atomic_replace_failed", "code": rename_error}
	return {"ok": true, "path": path}

func load() -> Dictionary:
	var current := _read_path(path)
	if bool(current.get("ok", false)):
		return current
	for index in range(1, BACKUP_COUNT + 1):
		var backup := _read_path(path + ".bak%d" % index)
		if bool(backup.get("ok", false)):
			backup["recovered_from_backup"] = index
			return backup
	return {"ok": false, "error": "no_valid_v3_save"}

func _read_path(candidate: String) -> Dictionary:
	if not FileAccess.file_exists(candidate):
		return {"ok": false, "error": "missing"}
	var file := FileAccess.open(candidate, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "open_failed"}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {"ok": false, "error": "invalid_json"}
	var errors := V3SaveValidator.validate(parsed)
	if not errors.is_empty():
		return {"ok": false, "error": "validation_failed", "errors": errors}
	return {"ok": true, "data": parsed}

func _rotate_backups() -> void:
	for index in range(BACKUP_COUNT, 1, -1):
		var older := path + ".bak%d" % (index - 1)
		var newer := path + ".bak%d" % index
		if FileAccess.file_exists(older):
			if FileAccess.file_exists(newer):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(newer))
			DirAccess.rename_absolute(ProjectSettings.globalize_path(older), ProjectSettings.globalize_path(newer))
	if FileAccess.file_exists(path + ".bak1"):
		if FileAccess.file_exists(path + ".bak2"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".bak2"))
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".bak1"), ProjectSettings.globalize_path(path + ".bak2"))
