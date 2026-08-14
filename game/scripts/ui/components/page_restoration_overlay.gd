class_name PageRestorationOverlay
extends Control

signal presentation_finished

var progress := 0.0
var _finished := false


func setup(pages_gained: int) -> void:
	name = "PageRestorationOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 190
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veil := ColorRect.new()
	veil.color = Color(0.015, 0.012, 0.018, 0.68)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	center.add_child(text)
	var title := UIFactory.label("頁を復元した", &"NoxLocationLabel", false)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(title)
	var detail := UIFactory.label("10片が一枚の頁へ収束した　／　頁 +%d" % pages_gained, &"NoxBodyLabel")
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_child(detail)
	queue_redraw()


func present() -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_set_progress, 0.0, 1.0, 0.92)
	await tween.finished
	_finished = true
	presentation_finished.emit()
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.18)
	await fade.finished
	queue_free()


func _set_progress(value: float) -> void:
	progress = value
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5 + Vector2(0, -82)
	var settle := smoothstep(0.0, 0.82, progress)
	for index in 10:
		var angle := TAU * float(index) / 10.0 + 0.35
		var distance := (1.0 - settle) * (105.0 + float(index % 3) * 24.0)
		var fragment_center := center + Vector2.from_angle(angle) * distance
		var fragment_size := Vector2(14, 20) * (1.0 - settle * 0.58)
		draw_rect(Rect2(fragment_center - fragment_size * 0.5, fragment_size), Color(0.65, 0.58, 0.44, 0.36 + settle * 0.3), true)
	var page_size := Vector2(112, 150) * settle
	if page_size.x > 1.0:
		draw_rect(Rect2(center - page_size * 0.5, page_size), Color(0.48, 0.43, 0.34, 0.46 + settle * 0.25), true)
		draw_rect(Rect2(center - page_size * 0.5, page_size), UIPalette.NOX_BRASS, false, 1.2)
		for line_index in 6:
			var y := center.y - page_size.y * 0.28 + line_index * 15.0
			draw_line(Vector2(center.x - page_size.x * 0.3, y), Vector2(center.x + page_size.x * 0.3, y), Color(UIPalette.NOX_BRASS_BRIGHT, 0.35), 1.0)

