class_name NoxScenarioRow
extends PanelContainer

signal details_requested(scenario_id: String)


func setup(
	scenario: Dictionary,
	attempted: bool,
	completed: bool,
	discovered_count: int,
	compact: bool,
	recommended: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	theme_type_variation = &"NoxScenarioRow"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var layout: BoxContainer = (
		VBoxContainer.new() if compact else HBoxContainer.new()
	)
	layout.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(layout)

	var marker := VBoxContainer.new()
	marker.custom_minimum_size.x = 84 if not compact else 0
	marker.add_child(UIFactory.label(
		(
			"最初の調査"
			if recommended
			else ("完了" if completed else ("調査済み" if attempted else "未調査"))
		),
		&"NoxSectionLabel"
	))
	marker.add_child(UIFactory.label(
		"%d / %d" % [
			discovered_count,
			scenario.get("endings", []).size()
		],
		&"NoxCaptionLabel"
	))
	layout.add_child(marker)

	var information := VBoxContainer.new()
	information.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	information.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	information.add_child(UIFactory.label(
		UIFactory.public_text(str(scenario.get("title", ""))),
		&"NoxScenarioTitle"
	))
	information.add_child(UIFactory.label(
		UIFactory.public_text(str(scenario.get("summary", ""))),
		&"NoxBodyLabel"
	))
	information.add_child(UIFactory.label(
		"想定 %d分　　難易度 %s　　発見済みエンディング %d / %d" % [
			int(scenario.get("estimated_minutes", 0)),
			UIFactory.public_text(str(scenario.get("difficulty", "不明"))),
			discovered_count,
			scenario.get("endings", []).size()
		],
		&"NoxCaptionLabel"
	))
	layout.add_child(information)

	var open_button := NoxMenuButton.new()
	open_button.custom_minimum_size.x = 105 if not compact else 0
	open_button.setup(
		"調査記録を開く　›",
		func() -> void:
			details_requested.emit(str(scenario.get("scenario_id", "")))
	)
	layout.add_child(open_button)
