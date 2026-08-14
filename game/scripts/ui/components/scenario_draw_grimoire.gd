class_name ScenarioDrawGrimoire
extends Control

const VisualAssets = preload("res://scripts/ui/presenters/visual_asset_catalog.gd")
signal presentation_finished

var reveal_progress := 0.0
var result: Dictionary = {}
var _tween: Tween
var _finished := false
var title_label: Label
var detail_label: Label
var skip_button: Button
var _book_texture: Texture2D
var metadata_row: HFlowContainer


func setup(mobile: bool = false) -> void:
	custom_minimum_size = Vector2(680, 545) if not mobile else Vector2(390, 410)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var book_path := VisualAssets.new().resolve_path("grimoire_open_blank")
	if not book_path.is_empty():
		_book_texture = load(book_path) as Texture2D
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	content.alignment = BoxContainer.ALIGNMENT_END
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	title_label = UIFactory.label("ノクスの魔導書", &"NoxLocationLabel")
	FormalTypography.configure_label(title_label, &"scenario_title", mobile)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title_label)
	detail_label = UIFactory.label("頁が、まだ記されていない事件を探している。", &"NoxBodyLabel")
	FormalTypography.configure_label(detail_label, &"story_body", mobile)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(detail_label)
	metadata_row = HFlowContainer.new()
	metadata_row.name = "DrawMetadata"
	metadata_row.visible = false
	metadata_row.alignment = FlowContainer.ALIGNMENT_CENTER
	metadata_row.add_theme_constant_override("h_separation", UIPalette.SPACE_MD)
	metadata_row.add_theme_constant_override("v_separation", UIPalette.SPACE_XS)
	content.add_child(metadata_row)
	skip_button = UIFactory.button("演出をスキップ", _skip, &"BackButton")
	skip_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(skip_button)
	queue_redraw()


func show_archive_preview() -> void:
	reveal_progress = 1.0
	title_label.text = "閉じられていない記録"
	detail_label.text = "頁は静かに呼吸している。\n開く記録を選ぶのは、いつも人間の側だ。"
	skip_button.visible = false
	queue_redraw()


func present(draw_result: Dictionary) -> void:
	result = draw_result.duplicate(true)
	_finished = false
	reveal_progress = 0.0
	title_label.text = "ノクスの魔導書"
	detail_label.text = "頁が、まだ記されていない事件を探している。"
	metadata_row.visible = false
	queue_redraw()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_set_progress, 0.0, 0.28, 0.55)
	_tween.tween_interval(0.18)
	_tween.tween_method(_set_progress, 0.28, 0.68, 0.82)
	_tween.tween_method(_set_progress, 0.68, 1.0, 0.78)
	await _tween.finished
	_finish()


func _set_progress(value: float) -> void:
	reveal_progress = value
	if reveal_progress < 0.3:
		detail_label.text = "古い紙葉が、乾いた音を立てて開く。"
	elif reveal_progress < 0.7:
		detail_label.text = "文字と光の断片が、一枚の頁へ収束していく。"
	queue_redraw()


func _skip() -> void:
	if _finished: return
	if _tween != null and _tween.is_valid(): _tween.kill()
	reveal_progress = 1.0
	queue_redraw()
	_finish()


func _finish() -> void:
	if _finished: return
	_finished = true
	skip_button.visible = false
	if not bool(result.get("success", false)):
		title_label.text = "頁は閉じた"
		detail_label.text = "記録を開けない。――%s" % str(result.get("error", "不明な理由"))
		metadata_row.visible = false
	else:
		if bool(result.get("was_duplicate", false)):
			title_label.text = "既知の記録だった"
			detail_label.text = "頁が崩れ、%d片の頁片へ戻った。" % int(result.get("fragment_compensation", 0))
		else:
			title_label.text = "新しい記録 / %s" % str(result.get("title", "新しい記録"))
			detail_label.text = "希少度：%s\n危険度：%s\n傾向：%s" % [
				str(result.get("rarity", "N")), str(result.get("danger", "不明")),
				str(result.get("tendency", "調査"))
			]
			for child in metadata_row.get_children():
				child.queue_free()
			metadata_row.add_child(ArchiveMetadataBadge.rarity(result.get("rarity", "N"), size.x < 500.0))
			metadata_row.add_child(ArchiveMetadataBadge.danger(result.get("danger", "不明"), size.x < 500.0))
			metadata_row.visible = true
	presentation_finished.emit()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.40)
	var open_amount := smoothstep(0.0, 0.28, reveal_progress)
	var glow_amount := smoothstep(0.55, 1.0, reveal_progress)
	var available_half := maxf(155.0, minf(300.0, size.x * 0.43))
	var book_half := Vector2(available_half * open_amount, minf(190.0, size.y * 0.31))
	var ink := UIPalette.ARCHIVE_INK
	var brass := UIPalette.ARCHIVE_BRASS
	var paper := UIPalette.PARCHMENT
	var violet := UIPalette.BOUNDARY_VIOLET
	violet.a = 0.22 + glow_amount * 0.36
	for ring in range(3):
		var ring_color := violet
		ring_color.a = violet.a / float(ring + 1)
		draw_arc(center, 80.0 + ring * 34.0 + glow_amount * 18.0, 0.0, TAU, 96, ring_color, 1.2)
	if _book_texture != null and open_amount > 0.08:
		var target_width := available_half * 2.0
		var ratio := float(_book_texture.get_height()) / maxf(1.0, float(_book_texture.get_width()))
		var target_size := Vector2(target_width, minf(size.y * 0.62, target_width * ratio))
		draw_texture_rect(
			_book_texture,
			Rect2(center - target_size * 0.5, target_size),
			false,
			Color(1.0, 1.0, 1.0, open_amount)
		)
		return
	draw_rect(Rect2(center - Vector2(book_half.x, book_half.y), Vector2(book_half.x, book_half.y * 2.0)), ink, true)
	draw_rect(Rect2(center + Vector2(0, -book_half.y), Vector2(book_half.x, book_half.y * 2.0)), ink, true)
	draw_line(center + Vector2(0, -book_half.y), center + Vector2(0, book_half.y), brass, 2.0)
	for side in [-1.0, 1.0]:
		var outer := center + Vector2(side * book_half.x, -book_half.y)
		draw_line(outer, outer + Vector2(0, book_half.y * 2.0), brass, 1.5)
		for line_index in range(9):
			var y := center.y - book_half.y + 28.0 + line_index * 28.0
			draw_line(center + Vector2(side * 24.0, y - center.y), center + Vector2(side * (book_half.x - 24.0), y - center.y), Color(paper, 0.22), 1.0)
	if reveal_progress > 0.28 and reveal_progress < 0.72:
		var phase := fmod(reveal_progress * 28.0, 1.0)
		for page_index in range(5):
			var offset := (float(page_index) + phase) * 12.0
			draw_arc(center + Vector2(0, -8), 70.0 + offset, -1.45, -0.1, 28, Color(paper, 0.35), 1.1)
	if glow_amount > 0.0:
		for particle_index in range(18):
			var angle := float(particle_index) / 18.0 * TAU + reveal_progress * 1.7
			var distance := (1.0 - glow_amount) * 160.0 + 30.0 + float(particle_index % 4) * 9.0
			var point := center + Vector2(cos(angle), sin(angle)) * distance
			var particle_color := UIPalette.BOUNDARY_VIOLET
			particle_color.a = 0.55
			draw_circle(point, 1.4 + glow_amount, particle_color)
