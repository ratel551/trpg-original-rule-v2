class_name SaveService
extends RefCounted

const CURRENT_VERSION := 1
const BACKUP_COUNT := 3

var save_path: String
var last_error: String = ""

func _init(path: String = "user://saves/save_v1.json") -> void:
	save_path = path

func save_all(
		player_account: Dictionary,
		investigator: Dictionary,
		scenario_session: Dictionary
	) -> bool:
	last_error = ""
	var base_dir := save_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))
	var payload := {
		"save_version": CURRENT_VERSION,
		"saved_at": ModelFactory.now_iso(),
		"player_account": player_account,
		"investigator": investigator,
		"scenario_session": scenario_session
	}
	var absolute_path := ProjectSettings.globalize_path(save_path)
	var temporary_path := absolute_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		last_error = "一時セーブファイルを作成できません。"
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()
	if not _rotate_backups(absolute_path):
		return false
	var rename_error := DirAccess.rename_absolute(temporary_path, absolute_path)
	if rename_error != OK:
		last_error = "セーブファイルを置換できません: %s" % error_string(rename_error)
		return false
	return true

func load_all() -> Dictionary:
	last_error = ""
	var loaded := _load_path(ProjectSettings.globalize_path(save_path))
	if not loaded.is_empty():
		return loaded
	for generation in range(1, BACKUP_COUNT + 1):
		loaded = _load_path(ProjectSettings.globalize_path(save_path) + ".bak%d" % generation)
		if not loaded.is_empty():
			last_error = "内部バックアップ%dから復旧しました。" % generation
			return loaded
	return {}

func has_save() -> bool:
	if FileAccess.file_exists(save_path):
		return true
	for generation in range(1, BACKUP_COUNT + 1):
		if FileAccess.file_exists(save_path + ".bak%d" % generation):
			return true
	return false

func delete_all() -> bool:
	last_error = ""
	var absolute_path := ProjectSettings.globalize_path(save_path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute_path + str(suffix)
		if not FileAccess.file_exists(candidate):
			continue
		var remove_error := DirAccess.remove_absolute(candidate)
		if remove_error != OK:
			last_error = "セーブデータを削除できません: %s" % error_string(
				remove_error
			)
			return false
	return true

func _load_path(absolute_path: String) -> Dictionary:
	if not FileAccess.file_exists(absolute_path):
		return {}
	var file := FileAccess.open(absolute_path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		last_error = "セーブデータがJSONオブジェクトではありません。"
		return {}
	if int(parsed.get("save_version", 0)) != CURRENT_VERSION:
		last_error = "未対応のセーブバージョンです。"
		return {}
	if not _has_valid_envelope(parsed):
		last_error = "セーブデータの内部構造が壊れています。"
		return {}
	return parsed


static func _has_valid_envelope(parsed: Dictionary) -> bool:
	for key in ["player_account", "investigator", "scenario_session"]:
		if not parsed.get(key) is Dictionary:
			return false
	var account: Dictionary = parsed.get("player_account", {})
	if account.is_empty() or not account.get("settings", {}) is Dictionary:
		return false
	var investigator: Dictionary = parsed.get("investigator", {})
	if not investigator.is_empty():
		if (
			not investigator.get("derived_stats", {}) is Dictionary
			or not investigator.get("skills", {}) is Dictionary
			or not investigator.get("inventory", []) is Array
			or not investigator.get("conditions", []) is Array
		):
			return false
	var session: Dictionary = parsed.get("scenario_session", {})
	if not session.is_empty():
		if (
			not session.get("flags", {}) is Dictionary
			or not session.get("roll_history", []) is Array
			or not session.get("event_log", []) is Array
		):
			return false
	return true

func _rotate_backups(absolute_path: String) -> bool:
	var oldest := absolute_path + ".bak%d" % BACKUP_COUNT
	if FileAccess.file_exists(oldest):
		var remove_error := DirAccess.remove_absolute(oldest)
		if remove_error != OK:
			last_error = "古いバックアップを整理できません。"
			return false
	for generation in range(BACKUP_COUNT - 1, 0, -1):
		var source := absolute_path + ".bak%d" % generation
		var destination := absolute_path + ".bak%d" % (generation + 1)
		if FileAccess.file_exists(source):
			var move_error := DirAccess.rename_absolute(source, destination)
			if move_error != OK:
				last_error = "バックアップを更新できません。"
				return false
	if FileAccess.file_exists(absolute_path):
		var backup_error := DirAccess.rename_absolute(absolute_path, absolute_path + ".bak1")
		if backup_error != OK:
			last_error = "現セーブをバックアップできません。"
			return false
	return true
