class_name CollectionPanel
extends PanelContainer

var _clues: Array = []
var _items: Array = []
var _list: VBoxContainer

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func setup(clues: Array, items: Array, compact: bool = false) -> void:
	_clues = clues
	_items = items
	for child in get_children():
		child.queue_free()
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	content.add_child(UIFactory.section_label("EVIDENCE"))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	content.add_child(tabs)
	var clue_button := UIFactory.button(
		"手掛かり  %d" % _clues.size(),
		func() -> void: _show_entries(_clues, true),
		&"BackButton"
	)
	var item_button := UIFactory.button(
		"所持品  %d" % _items.size(),
		func() -> void: _show_entries(_items, false),
		&"BackButton"
	)
	clue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(clue_button)
	tabs.add_child(item_button)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	content.add_child(UIFactory.scroll_for(
		_list,
		180.0 if compact else 260.0
	))
	_show_entries(_clues, true)

func _show_entries(entries: Array, clues: bool) -> void:
	if not is_instance_valid(_list):
		return
	for child in _list.get_children():
		child.queue_free()
	if entries.is_empty():
		_list.add_child(UIFactory.label(
			"まだ%sはありません。" % ("手掛かり" if clues else "所持品"),
			&"CaptionLabel"
		))
		return
	for entry_value in entries:
		if not entry_value is Dictionary:
			continue
		var entry: Dictionary = entry_value
		var card := UIFactory.panel_content()
		var image_path := str(entry.get("image_path", ""))
		if not image_path.is_empty() and ResourceLoader.exists(image_path):
			var evidence_image := TextureRect.new()
			evidence_image.texture = load(image_path) as Texture2D
			evidence_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			evidence_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			evidence_image.custom_minimum_size = Vector2(0, 180)
			evidence_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(evidence_image)
		card.add_child(UIFactory.label(
			str(entry.get("name", "名称不明")),
			&"ClueLabel" if clues else &"NoxNameLabel"
		))
		card.add_child(UIFactory.label(
			str(entry.get("description", "")),
			&"CaptionLabel"
		))
		card.add_child(UIFactory.label(
			"発見場所  %s" % str(entry.get("found_location", "調査地点")),
			&"CaptionLabel"
		))
		if clues:
			card.add_child(UIFactory.label(
				"関連人物  %s  /  %s" % [
					str(entry.get("related_person", "記録なし")),
					"既読" if bool(entry.get("read", true)) else "未読"
				],
				&"CaptionLabel"
			))
		if not clues:
			var traits: PackedStringArray = []
			traits.append(
				"使用可能"
				if bool(entry.get("usable", false))
				else "使用不可"
			)
			if bool(entry.get("consumable", false)):
				traits.append("消耗品")
			if bool(entry.get("persistent", false)):
				traits.append("終了後に保持")
			card.add_child(UIFactory.label(
				"・".join(traits),
				&"CaptionLabel"
			))
		_list.add_child(UIFactory.panel_from_content(card))
