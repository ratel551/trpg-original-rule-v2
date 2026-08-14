class_name OriginalGrimoireScreen
extends VBoxContainer

signal draw_requested
signal back_requested


func setup(protagonist: Dictionary, eligible_count: int, mobile: bool) -> void:
	name = "OriginalGrimoireScreen"
	add_theme_constant_override("separation", UIPalette.SPACE_MD)
	if mobile:
		_build_mobile(protagonist, eligible_count)
	else:
		_build_desktop(protagonist, eligible_count)


func _build_desktop(protagonist: Dictionary, eligible_count: int) -> void:
	var stage := HBoxContainer.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation", UIPalette.SPACE_XL)
	add_child(stage)
	var book_space := Control.new()
	book_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_space.custom_minimum_size.x = 850 if DisplayServer.window_get_size().x >= 1500 else 600
	stage.add_child(book_space)
	var record_panel := PanelContainer.new()
	record_panel.theme_type_variation = &"ArchiveStoryPanel"
	record_panel.custom_minimum_size = Vector2(410, 540)
	stage.add_child(record_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	record_panel.add_child(content)
	_build_content(content, protagonist, eligible_count)


func _build_mobile(protagonist: Dictionary, eligible_count: int) -> void:
	var book_space := Control.new()
	book_space.custom_minimum_size.y = 360
	add_child(book_space)
	var record_panel := PanelContainer.new()
	record_panel.theme_type_variation = &"ArchiveStoryPanel"
	add_child(record_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	record_panel.add_child(content)
	_build_content(content, protagonist, eligible_count)


func _build_content(parent: VBoxContainer, protagonist: Dictionary, eligible_count: int) -> void:
	var heading := SectionHeading.new()
	heading.setup("GRIMOIRE / 境界記録", "ノクスの魔導書")
	parent.add_child(heading)
	parent.add_child(UIFactory.label("頁に眠る、まだ見ぬ事件の記録。", &"ArchiveMeta"))
	parent.add_child(BrassDivider.new())
	var resource_row := HFlowContainer.new()
	resource_row.add_theme_constant_override("h_separation", UIPalette.SPACE_LG)
	resource_row.add_theme_constant_override("v_separation", UIPalette.SPACE_SM)
	parent.add_child(resource_row)
	_add_resource(resource_row, "復元頁", str(protagonist.get("pages", 0)), "所持頁")
	_add_resource(resource_row, "頁片", "%d / 10" % int(protagonist.get("page_fragments", 0)), "10片で1頁")
	_add_resource(resource_row, "未読記録", str(eligible_count), "抽出可能")
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spacer)
	var draw := TextChoice.new()
	draw.setup(1, "記録を開く", func() -> void: draw_requested.emit(), int(protagonist.get("pages", 0)) < 1 or eligible_count < 1)
	draw.name = "GrimoireOpenAction"
	FormalTypography.configure_button(draw, &"grimoire_action", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
	parent.add_child(draw)
	if not draw.disabled:
		call_deferred("_start_draw_pulse", draw)
	var back := TextChoice.new()
	back.setup(0, "拠点へ戻る", func() -> void: back_requested.emit())
	parent.add_child(back)


func _start_draw_pulse(action: Button) -> void:
	if not is_instance_valid(action) or not action.is_inside_tree():
		return
	var pulse := action.create_tween().set_loops()
	pulse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(action, "modulate", Color(0.9, 0.86, 1.0, 1.0), 1.25)
	pulse.tween_property(action, "modulate", Color.WHITE, 1.25)


func _add_resource(parent: Control, title: String, value: String, hint: String) -> void:
	var counter := ResourceCounter.new()
	counter.setup(title, value, hint)
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(counter)
