class_name OriginalSkillSelectionOverlay
extends MarginContainer

signal skill_selected(skill_id: String)
signal cancelled

var _buttons: Array[Button] = []


func setup(candidates: Array, skill_catalog, mobile: bool) -> void:
	name = "OriginalSkillSelectionOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 160
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("margin_left", 16 if mobile else 32)
	add_theme_constant_override("margin_right", 16 if mobile else 32)
	add_theme_constant_override("margin_top", 20 if mobile else 32)
	add_theme_constant_override("margin_bottom", 20 if mobile else 32)

	var veil := ColorRect.new()
	veil.color = Color(0.015, 0.014, 0.012, 0.72)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "TranslucentSkillList"
	panel.theme_type_variation = &"ArchiveStoryPanel"
	FormalUIAssets.apply_panel(panel, "panel_archive")
	panel.custom_minimum_size.x = 390 if mobile else 480
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	panel.add_child(content)
	var heading := SectionHeading.new()
	heading.setup("SKILL CHECK / 判定記録", "使用する技能を選択")
	content.add_child(heading)
	content.add_child(UIFactory.label(
		"実際に選んだ技能だけが成長対象として記録されます。",
		&"ArchiveMeta"
	))
	content.add_child(BrassDivider.new())

	var index := 1
	for candidate_value in candidates:
		if not candidate_value is Dictionary:
			continue
		var candidate: Dictionary = candidate_value
		var skill_id := str(candidate.get("skill_id", ""))
		var definition: Dictionary = skill_catalog.get_skill(skill_id)
		var button := TextChoice.new()
		button.setup(index, "%s　　Lv%d　　成功率 %d%%" % [
				definition.get("display_name", skill_id),
				int(candidate.get("skill_level", 0)),
				int(candidate.get("final_success_rate", 0))
			],
			func() -> void: skill_selected.emit(skill_id))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 54 if mobile else 50
		content.add_child(button)
		_buttons.append(button)
		index += 1

	var cancel_button := TextChoice.new()
	cancel_button.setup(0, "選択を戻る", func() -> void: cancelled.emit())
	content.add_child(cancel_button)
	call_deferred("_focus_first")


func _focus_first() -> void:
	if not _buttons.is_empty():
		_buttons[0].grab_focus()
