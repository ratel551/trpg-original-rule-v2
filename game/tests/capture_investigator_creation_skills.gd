extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/investigator_creation_skills"
const SAVE_PATH := "user://tests/investigator_creation_capture.json"

var _app_state: Node
var _main: Control
var _original_save_service: SaveService
var _service: InvestigatorCreationService
var _capture_count := 0
var _failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(OUTPUT_DIR)
	)
	_app_state = root.get_node("AppState")
	_original_save_service = _app_state.save_service
	_cleanup(SAVE_PATH)
	_app_state.save_service = SaveService.new(SAVE_PATH)
	_app_state.new_game("探索者作成レビュー")
	_service = _app_state.investigator_service.creation_service
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame

	for size_value in [
		Vector2i(1600, 900),
		Vector2i(1280, 720),
		Vector2i(430, 932)
	]:
		await _set_size(size_value)
		var suffix := "%dx%d" % [size_value.x, size_value.y]
		var base := _base_draft()

		await _show_and_capture(base, "occupation", "occupation_select_%s.png" % suffix)
		await _show_and_capture(
			base, "occupation_skills", "occupation_skill_select_%s.png" % suffix
		)
		await _show_and_capture(
			base, "occupation_points", "occupation_allocation_%s.png" % suffix
		)
		await _show_and_capture(
			base, "occupation_points", "skill_detail_%s.png" % suffix
		)
		await _show_and_capture(
			base, "occupation_points", "auto_before_%s.png" % suffix
		)

		var occupation_auto := base.duplicate(true)
		_service.auto_distribute(occupation_auto, "occupation")
		await _show_and_capture(
			occupation_auto, "occupation_points", "auto_after_%s.png" % suffix
		)
		await _show_and_capture(
			occupation_auto, "interest_points", "interest_allocation_%s.png" % suffix
		)

		await _show_draft(base, "review")
		var creation_screen := _find_creation_screen(_main)
		if creation_screen != null:
			creation_screen.call("_attempt_confirm")
		await _capture("unused_warning_%s.png" % suffix)

		var complete := occupation_auto.duplicate(true)
		_service.auto_distribute(complete, "interest")
		await _show_and_capture(
			complete, "review", "final_review_%s.png" % suffix
		)

	_main.queue_free()
	_app_state.save_service = _original_save_service
	_app_state.player_account = {}
	_app_state.investigator = {}
	_app_state.scenario_session = {}
	_app_state.active_runner = null
	_cleanup(SAVE_PATH)
	print("Investigator creation captures: %d files, %s" % [
		_capture_count, "FAILED" if _failed else "OK"
	])
	quit(1 if _failed else 0)

func _base_draft() -> Dictionary:
	var attributes := {
		"STR": 11, "CON": 12, "POW": 13, "DEX": 12,
		"APP": 10, "SIZ": 11, "INT": 14, "EDU": 15
	}
	var draft := _service.new_draft("篠崎 澪", 30, attributes)
	draft["attribute_sets"] = [attributes.duplicate(true)]
	draft["selected_attribute_index"] = 0
	_service.set_occupation(draft, "investigator")
	_service.auto_select_occupation_skills(draft)
	return draft

func _show_and_capture(
		draft: Dictionary,
		stage: String,
		file_name: String
	) -> void:
	await _show_draft(draft, stage)
	await _capture(file_name)

func _show_draft(draft: Dictionary, stage: String) -> void:
	var staged := draft.duplicate(true)
	staged["stage"] = stage
	_app_state.player_account["investigator_creation_draft"] = staged
	_main.call("_show_investigator_creation")
	await process_frame
	await process_frame

func _set_size(size_value: Vector2i) -> void:
	root.content_scale_size = size_value
	root.size = size_value
	await process_frame
	await process_frame

func _capture(file_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("%s/%s" % [OUTPUT_DIR, file_name])
	if result != OK:
		_failed = true
		push_error("Screenshot failed: %s" % file_name)
	else:
		_capture_count += 1

func _find_creation_screen(node: Node) -> InvestigatorCreationScreen:
	if node is InvestigatorCreationScreen:
		return node
	for child in node.get_children():
		var found := _find_creation_screen(child)
		if found != null:
			return found
	return null

func _cleanup(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	for suffix in ["", ".tmp", ".bak1", ".bak2", ".bak3"]:
		var candidate: String = absolute + suffix
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
