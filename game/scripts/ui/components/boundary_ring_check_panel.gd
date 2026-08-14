class_name BoundaryRingCheckPanel
extends PanelContainer

signal special_se_requested(hook_id: String)
signal presentation_finished(result: Dictionary)

const MODE_NORMAL := "normal"
const MODE_FAST := "fast"
const MODE_SKIP := "skip"
const VALID_MODES := [MODE_NORMAL, MODE_FAST, MODE_SKIP]
const RESULT_LABELS := {
	"resonance": "共鳴", "connection": "接続",
	"severance": "断絶", "erosion": "侵食"
}

var ring: BoundaryRingVisual
var result_label: Label
var detail_label: Label
var presented_result: Dictionary = {}
var presentation_mode := MODE_NORMAL
var animation_duration := 0.0
var is_presenting := false


func _init() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	custom_minimum_size = Vector2(470, 420)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(result: Dictionary, mode: String = MODE_NORMAL) -> void:
	for child in get_children():
		child.queue_free()
	presented_result = result.duplicate(true)
	presentation_mode = mode if mode in VALID_MODES else MODE_NORMAL
	animation_duration = duration_for(result, presentation_mode)
	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	ring = BoundaryRingVisual.new()
	var mobile := is_inside_tree() and get_viewport_rect().size.x < UIPalette.BREAKPOINT_MOBILE
	custom_minimum_size = Vector2(400, 380) if mobile else Vector2(470, 390)
	ring.custom_minimum_size = Vector2(370, 270) if mobile else Vector2(410, 310)
	ring.setup(result)
	content.add_child(ring)
	result_label = UIFactory.label("境界を観測中", &"NoxLocationLabel", false)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(result_label)
	detail_label = UIFactory.label(
		"成功領域 %d%%" % int(result.get("final_success_rate", 0)),
		&"NoxCaptionLabel", false
	)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(detail_label)


func present(result: Dictionary, mode: String = MODE_NORMAL) -> void:
	setup(result, mode)
	if presentation_mode == MODE_SKIP or bool(result.get("automatic", false)):
		settle_immediately(result)
		presentation_finished.emit(presented_result.duplicate(true))
		return
	is_presenting = true
	if str(result.get("result", "")) == "resonance":
		special_se_requested.emit("boundary_resonance")
	elif str(result.get("result", "")) == "erosion":
		special_se_requested.emit("boundary_erosion")
	var elapsed := 0.0
	while elapsed < animation_duration:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		ring.set_progress(clampf(elapsed / maxf(animation_duration, 0.001), 0.0, 1.0))
	settle_immediately(result)
	is_presenting = false
	presentation_finished.emit(presented_result.duplicate(true))


func settle_immediately(result: Dictionary = {}) -> void:
	if not result.is_empty() and presented_result.is_empty():
		setup(result, MODE_SKIP)
	if ring != null:
		ring.set_progress(1.0)
	var outcome := str(presented_result.get("result", ""))
	if result_label != null:
		result_label.text = str(RESULT_LABELS.get(outcome, "判定完了"))
		result_label.add_theme_color_override("font_color", outcome_color(outcome))
	if detail_label != null:
		detail_label.text = "観測値 %02d　／　境界 %02d" % [
			int(presented_result.get("random_value", 0)),
			int(presented_result.get("final_success_rate", 0))
		]
		if bool(presented_result.get("is_critical_margin", false)):
			detail_label.text += "　境界近傍"


static func duration_for(result: Dictionary, mode: String) -> float:
	if mode == MODE_SKIP or bool(result.get("automatic", false)):
		return 0.0
	var outcome := str(result.get("result", ""))
	var normal := 0.58
	if bool(result.get("is_critical_margin", false)):
		normal = 0.68
	if outcome == "resonance":
		normal = 0.96
	elif outcome == "erosion":
		normal = 0.92
	return normal if mode == MODE_NORMAL else minf(normal * 0.48, 0.34)


static func outcome_text(outcome: String) -> String:
	return str(RESULT_LABELS.get(outcome, "判定完了"))


static func outcome_color(outcome: String) -> Color:
	match outcome:
		"resonance": return Color("#8E86DA")
		"connection": return UIPalette.NOX_BRASS_BRIGHT
		"erosion": return UIPalette.NOX_DANGER
		"severance": return Color("#AAA495")
		_: return UIPalette.NOX_TEXT_MUTED


class BoundaryRingVisual extends Control:
	var result: Dictionary = {}
	var progress := 0.0
	var ring_asset: TextureRect

	func _init() -> void:
		custom_minimum_size = Vector2(260, 190)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring_asset = TextureRect.new()
		ring_asset.name = "FormalBoundaryRingAsset"
		ring_asset.texture = FormalUIAssets.texture("boundary_ring_01")
		ring_asset.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring_asset.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ring_asset.modulate = Color(1.0, 1.0, 1.0, 0.78)
		ring_asset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring_asset.show_behind_parent = true
		ring_asset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(ring_asset)

	func setup(value: Dictionary) -> void:
		result = value.duplicate(true)
		progress = 0.0
		queue_redraw()

	func set_progress(value: float) -> void:
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()

	func final_angle() -> float:
		return value_angle(int(result.get("random_value", 1)))

	func displayed_angle() -> float:
		var target := final_angle()
		if progress >= 1.0:
			return target
		var critical_pause := bool(result.get("is_critical_margin", false)) and progress > 0.66 and progress < 0.79
		if critical_pause:
			return value_angle(int(result.get("final_success_rate", 50)))
		var eased := 1.0 - pow(1.0 - progress, 3.0)
		return target + (1.0 - eased) * TAU * (3.0 + progress)

	static func value_angle(value: int) -> float:
		return -PI / 2.0 + (clampi(value, 1, 100) - 1) / 100.0 * TAU

	func _draw() -> void:
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.31
		var threshold := clampi(int(result.get("final_success_rate", 0)), 0, 100)
		var start := -PI / 2.0
		var boundary := start + threshold / 100.0 * TAU
		draw_arc(center, radius, start, boundary, 64, Color(UIPalette.NOX_BRASS, 0.82), 4.5, true)
		draw_arc(center, radius, boundary, start + TAU, 64, Color(0.20, 0.17, 0.19, 0.78), 4.5, true)
		draw_arc(center, radius + 22.0, 0.0, TAU, 96, Color(UIPalette.BOUNDARY_VIOLET, 0.42), 1.2, true)
		var outcome := str(result.get("result", ""))
		var glow := BoundaryRingCheckPanel.outcome_color(outcome)
		var settled := smoothstep(0.35, 1.0, progress)
		for light_index in 12:
			var light_angle := TAU * float(light_index) / 12.0 + progress * 0.22
			var light_alpha := 0.22 + 0.34 * settled * (0.55 + 0.45 * sin(float(light_index) * 1.7 + progress * 5.0))
			draw_circle(center + Vector2.from_angle(light_angle) * (radius * 0.70), 1.3 + settled, Color(glow, light_alpha))
		if outcome == "resonance":
			var settle := clampf((progress - 0.62) / 0.38, 0.0, 1.0)
			for glow_index in range(5, 0, -1):
				draw_circle(center, radius * 0.12 * float(glow_index), Color(0.42, 0.36, 0.72, settle * 0.035))
			for ring_offset in [18.0, 30.0, 43.0]:
				draw_arc(center, radius + ring_offset * (1.0 - settle * 0.35), 0.0, TAU, 96, Color("#665BA8", 0.35 + settle * 0.35), 1.0 + settle, true)
			for i in 16:
				var a := TAU * float(i) / 16.0 + progress * (1.0 if i % 2 == 0 else -0.65)
				var particle_radius := radius * (1.55 - settle * (0.95 + float(i % 3) * 0.08))
				draw_circle(center + Vector2.from_angle(a) * particle_radius, 1.6 + settle, Color("#A79EEF", 0.45 + settle * 0.4))
		var boundary_point := center + Vector2.from_angle(boundary) * radius
		draw_line(center + Vector2.from_angle(boundary) * (radius - 14.0), boundary_point + Vector2.from_angle(boundary) * 14.0, UIPalette.NOX_TEXT_MUTED, 2.0)
		var point := center + Vector2.from_angle(displayed_angle()) * radius
		var point_color := BoundaryRingCheckPanel.outcome_color(outcome)
		draw_circle(point, 7.0 if progress >= 1.0 else 5.0, point_color)
		if outcome == "connection":
			draw_circle(center, 4.5 + settled * 2.0, Color(point_color, 0.45 + settled * 0.35))
		elif outcome == "severance":
			var cut_angle := displayed_angle()
			draw_line(
				center + Vector2.from_angle(cut_angle) * (radius - 18.0),
				center + Vector2.from_angle(cut_angle) * (radius + 28.0),
				Color(0.015, 0.012, 0.014, 0.96), 7.0
			)
		elif outcome == "erosion":
			var frozen := clampf((progress - 0.58) / 0.22, 0.0, 1.0)
			for dot_index in 9:
				var dot_angle := TAU * float(dot_index) / 9.0
				draw_circle(center + Vector2.from_angle(dot_angle) * (radius * 0.68), 1.8, Color(0.06, 0.04, 0.05, 0.35 + frozen * 0.55))
			for offset in [-0.24, -0.08, 0.11, 0.27]:
				var middle := center + Vector2.from_angle(displayed_angle() + offset) * (radius * 0.36)
				var end := center + Vector2.from_angle(displayed_angle() + offset + sin(progress * 26.0) * 0.05) * (radius * 0.82)
				draw_polyline(PackedVector2Array([center, middle + Vector2(4, -3), end]), Color(0.015, 0.01, 0.015, 0.92), 2.4)
				draw_polyline(PackedVector2Array([center, middle + Vector2(4, -3), end]), UIPalette.NOX_DANGER, 0.8)
