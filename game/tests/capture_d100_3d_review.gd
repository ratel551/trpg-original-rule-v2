extends SceneTree

const OUTPUT_DIR := "res://docs/screenshots/d100_3d_review"


func _initialize() -> void:
	call_deferred("_capture_review")


func _capture_review() -> void:
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.theme = load("res://ui/theme/trpg_theme.tres")
	root.add_child(host)

	var background := ColorRect.new()
	background.color = UIPalette.NOX_BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(center)

	var panel := DiceRollPanel.new()
	panel.settle_immediately({
		"skill": "目星",
		"target": 55,
		"roll": 42,
		"rank": DiceService.SUCCESS,
		"check_type": "skill"
	})
	center.add_child(panel)
	await _wait_for_3d()
	await _save("d100_settled_1600x900.png")

	panel.setup({
		"skill": "聞き耳",
		"target": 45,
		"roll": 78,
		"rank": DiceService.FAILURE,
		"check_type": "skill"
	})
	panel._d100_view.start_roll(78, 1.35)
	await create_timer(0.52).timeout
	await _save("d100_rolling_1600x900.png")
	panel._d100_view.settle(78)
	await _wait_for_3d()
	await _save("d100_failure_1600x900.png")
	quit()


func _wait_for_3d() -> void:
	for frame in 8:
		await process_frame
	await create_timer(0.12).timeout


func _save(file_name: String) -> void:
	var absolute_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var image := root.get_viewport().get_texture().get_image()
	var error := image.save_png("%s/%s" % [absolute_dir, file_name])
	if error != OK:
		push_error("Screenshot save failed: %s" % error)
	await process_frame
