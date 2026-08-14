class_name NoxInvestigationScreen
extends VBoxContainer

signal choice_requested(choice_id: String)

var story_panel: StoryTextPanel
var mobile_layout := false


func setup(
	view_model: Dictionary,
	callbacks: Dictionary,
	mobile: bool,
	short_screen: bool = false
	) -> ChoiceListPanel:
	mobile_layout = mobile
	for child in get_children():
		child.queue_free()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UIPalette.SPACE_SM)

	_build_header(view_model, callbacks, mobile)
	_add_objective(view_model, mobile)

	var visual_space := Control.new()
	visual_space.custom_minimum_size.y = (
		20 if mobile else (170 if short_screen else 340)
	)
	visual_space.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if mobile else Control.SIZE_EXPAND_FILL
	visual_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(visual_space)

	var story := StoryTextPanel.new()
	story_panel = story
	story.theme_type_variation = &"ArchiveStoryPanel"
	story.setup(
		str(view_model.get("location_name", "")),
		str(view_model.get("body", "")),
		str(view_model.get("npc_name", "")),
		mobile,
		short_screen,
		true,
		float(view_model.get("text_speed", 1.0)),
		bool(view_model.get("reveal_story_immediately", true))
	)
	var story_display: Control = story
	var character_portrait_id := str(
		view_model.get("character_portrait_id", "")
	)
	var npc_name := str(view_model.get("npc_name", ""))
	var portrait_ids: Array = view_model.get(
		"character_portrait_ids",
		[character_portrait_id] if not character_portrait_id.is_empty() else []
	)
	var portrait_controls: Array[Control] = []
	var scenario_id := str(view_model.get("scenario_id", ""))
	for portrait_id_value in portrait_ids:
		var portrait_id := str(portrait_id_value)
		if NoxPortrait.is_nox_character(portrait_id, npc_name):
			var nox_portrait := NoxPortrait.new()
			nox_portrait.setup(
				NoxPortrait.mode_for_character_id(portrait_id),
				mobile,
				short_screen
			)
			portrait_controls.append(nox_portrait)
		else:
			var portrait := CharacterPortrait.new()
			if portrait.setup(portrait_id, mobile, short_screen, scenario_id):
				portrait_controls.append(portrait)
			else:
				portrait.free()
	if not portrait_controls.is_empty():
		var nox_stage := VBoxContainer.new()
		nox_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nox_stage.add_theme_constant_override("separation", 0)
		var portrait_stage := CharacterPortraitStage.new()
		portrait_stage.setup(portrait_controls, mobile, short_screen)
		nox_stage.add_child(portrait_stage)
		nox_stage.add_child(story)
		story_display = nox_stage
	add_child(_centered(story_display, mobile, short_screen))

	var choices := ChoiceListPanel.new()
	choices.theme_type_variation = &"ArchiveChoiceListPanel"
	choices.setup(view_model.get("choices", []), mobile, true)
	choices.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if story.has_unread_pages():
		choices.visible = false
		story.reading_completed.connect(func() -> void:
			choices.visible = true
		)
	choices.choice_requested.connect(
		func(id: String) -> void: choice_requested.emit(id)
	)
	add_child(_centered(choices, mobile, short_screen))
	if mobile:
		var status := NoxStatusSummary.new()
		var session: Dictionary = view_model.get("session", {})
		status.setup(
			view_model.get("investigator", {}), session,
			view_model.get("clues", []).size(), view_model.get("items", []).size(),
			true
		)
		add_child(status)
	return choices


func _add_objective(view_model: Dictionary, mobile: bool) -> void:
	var objective := str(view_model.get("objective", "")).strip_edges()
	if objective.is_empty():
		return
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ArchiveStoryPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content: BoxContainer = (
		VBoxContainer.new() if mobile else HBoxContainer.new()
	)
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	panel.add_child(content)
	content.add_child(UIFactory.label("現在の目的", &"NoxSectionLabel", false))
	var objective_label := UIFactory.label(objective, &"NoxBodyLabel")
	objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(objective_label)
	add_child(_centered(panel, mobile, false))


func _centered(
	control: Control,
	mobile: bool,
	short_screen: bool
	) -> MarginContainer:
	var margins := MarginContainer.new()
	margins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not mobile:
		var side_margin := 72 if short_screen else 220
		margins.add_theme_constant_override("margin_left", side_margin)
		margins.add_theme_constant_override("margin_right", side_margin)
	margins.add_child(control)
	return margins


func _build_header(
	view_model: Dictionary,
	callbacks: Dictionary,
	mobile: bool
	) -> void:
	var header: BoxContainer = (
		VBoxContainer.new() if mobile else HBoxContainer.new()
	)
	header.add_theme_constant_override(
		"separation",
		UIPalette.SPACE_XS if mobile else UIPalette.SPACE_MD
	)
	add_child(header)
	var navigation := HBoxContainer.new() if mobile else header
	var hub := NoxMenuButton.new()
	hub.setup("‹　拠点", callbacks.get("hub", Callable()))
	navigation.add_child(hub)
	if mobile:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		navigation.add_child(spacer)
		_add_header_actions(navigation, callbacks)
		header.add_child(navigation)

	var location := VBoxContainer.new()
	location.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not mobile:
		location.add_child(UIFactory.label(
			"調査記録　／　%s" % str(
				view_model.get("scenario_title", "")
			),
			&"NoxSectionLabel"
		))
	location.add_child(UIFactory.label(
		str(view_model.get("location_name", "")),
		&"NoxLocationLabel"
	))
	header.add_child(location)

	if not mobile:
		var investigator: Dictionary = view_model.get("investigator", {})
		if int(view_model.get("schema_major", 1)) == 2:
			var derived: Dictionary = investigator.get("derived", {})
			var status_label := UIFactory.label(
				"%s　 生命力 %d/%d　 集中力 %d/%d　 侵食 %d" % [
					investigator.get("name", "探索者"),
					derived.get("vitality_current", 0), derived.get("vitality_max", 0),
					derived.get("focus_current", 0), derived.get("focus_max", 0),
					derived.get("erosion", 0)
				],
				&"NoxValueLabel", false
			)
			FormalTypography.configure_label(status_label, &"status_label", false)
			header.add_child(status_label)
		else:
			var legacy_status := UIFactory.label(
				"%s　 HP %d　 SAN %d　 MP %d" % [
					investigator.get("name", "探索者"),
					investigator.get("current_hp", 0),
					investigator.get("current_san", 0),
					investigator.get("current_mp", 0)
				],
				&"NoxValueLabel", false
			)
			FormalTypography.configure_label(legacy_status, &"status_label", false)
			header.add_child(legacy_status)

	if mobile:
		return
	_add_header_actions(header, callbacks)


func _add_header_actions(
	header: BoxContainer,
	callbacks: Dictionary
	) -> void:
	for definition in [
		["手掛かり", callbacks.get("collection", Callable())],
		["記録", callbacks.get("records", Callable())]
	]:
		var button := NoxMenuButton.new()
		button.setup(definition[0], definition[1])
		header.add_child(button)
