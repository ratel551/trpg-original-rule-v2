class_name NoxHubScreen
extends VBoxContainer

var _menu_buttons: Array[NoxMenuButton] = []

func setup(
	investigator: Dictionary,
	session: Dictionary,
	event_log: Array,
	clue_count: int,
	item_count: int,
	has_active_scenario: bool,
	callbacks: Dictionary,
	mobile: bool,
	dense: bool = false,
	completed_scenario_count: int = 0
	) -> void:
	for child in get_children():
		child.queue_free()
	_menu_buttons.clear()
	set_meta("has_investigator", not investigator.is_empty())
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(
		"separation",
		UIPalette.SPACE_SM if mobile else UIPalette.SPACE_MD
	)

	var heading := HBoxContainer.new()
	var identity := VBoxContainer.new()
	identity.add_theme_constant_override("separation", 0)
	identity.add_child(UIFactory.label("Nox’s Base", &"NoxLatinTitle", false))
	identity.add_child(UIFactory.label("ノクスの拠点", &"NoxCaptionLabel", false))
	heading.add_child(identity)
	var title_spacer := Control.new()
	title_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title_spacer)
	heading.add_child(UIFactory.label(
		(
			"帰還地点"
			if mobile
			else "NOX ARCHIVE　／　帰還地点"
		),
		&"NoxCaptionLabel",
		false
	))
	add_child(heading)

	if mobile:
		_build_mobile(
			investigator,
			session,
			clue_count,
			item_count,
			has_active_scenario,
			callbacks,
			completed_scenario_count
		)
	else:
		_build_desktop(
			investigator,
			session,
			event_log,
			clue_count,
			item_count,
			has_active_scenario,
			callbacks,
			dense,
			completed_scenario_count
		)
	call_deferred("_focus_first_menu")


func _build_desktop(
	investigator: Dictionary,
	session: Dictionary,
	event_log: Array,
	clue_count: int,
	item_count: int,
	has_active_scenario: bool,
	callbacks: Dictionary,
	dense: bool,
	completed_scenario_count: int
	) -> void:
	var stage := HBoxContainer.new()
	stage.custom_minimum_size.y = 220 if dense else 300
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation", UIPalette.SPACE_LG)
	add_child(stage)

	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 265
	menu.add_theme_constant_override(
		"separation",
		3 if dense else 12
	)
	stage.add_child(menu)
	menu.add_child(UIFactory.label(
		"調査メニュー",
		&"NoxSectionLabel",
		false
	))
	for definition in _menu_definitions(
		has_active_scenario,
		callbacks
	):
		var button := NoxMenuButton.new()
		button.setup(definition.label, definition.callback, definition.disabled)
		menu.add_child(button)
		_menu_buttons.append(button)
	var menu_spacer := Control.new()
	menu_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_child(menu_spacer)
	if not dense:
		menu.add_child(UIFactory.label(
			"◌　記録は失われない。\n　　ただし、戻る者は変わる。",
			&"NoxCaptionLabel"
		))

	var room := Control.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(room)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 290
	right.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	stage.add_child(right)
	var status := NoxStatusSummary.new()
	status.setup(
		investigator,
		session,
		clue_count,
		item_count,
		dense
	)
	right.add_child(status)
	var recent := NoxRecentLog.new()
	recent.setup(event_log)
	var records_callback: Callable = callbacks.get("records", Callable())
	if records_callback.is_valid():
		recent.more_requested.connect(records_callback)
	right.add_child(recent)

	var first_assignment: bool = investigator.get("attempted_scenarios", []).is_empty()
	var first_return: bool = completed_scenario_count == 1 and not has_active_scenario
	add_child(_wrap_dialogue(_dialogue_panel(
		"ノクス",
		(
			"「最初の事件記録を選ぼう。概要と危険度を読み、必ず帰るつもりで準備しな」"
			if first_assignment
			else (
				"「帰ってきたな。これで記録は予防ではなく、君が生きて持ち帰った経験になった」"
				if first_return
				else "「戻ったか。急ぐ必要はない。次に開く扉を、よく選べ」"
			)
		),
		(
			"『シナリオを選ぶ』から最初の調査へ進めます。推奨事件には『最初の調査』と記されています。"
			if first_assignment
			else (
				"技能の成長、傷、残った状態を確認してから、次の事件記録を選べます。"
				if first_return
				else "ここはシナリオの合間に戻る調査拠点です。左の記録から行動を選んでください。"
			)
		),
		false
	), false, dense))


func _build_mobile(
	investigator: Dictionary,
	session: Dictionary,
	clue_count: int,
	item_count: int,
	has_active_scenario: bool,
	callbacks: Dictionary,
	completed_scenario_count: int
	) -> void:
	var status := NoxStatusSummary.new()
	status.setup(investigator, session, clue_count, item_count, true)
	add_child(status)

	var room := Control.new()
	room.custom_minimum_size.y = 240
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	var first_assignment: bool = investigator.get("attempted_scenarios", []).is_empty()
	var first_return: bool = completed_scenario_count == 1 and not has_active_scenario
	add_child(_dialogue_panel(
		"ノクス",
		(
			"「最初の事件記録を選ぼう。必ず帰るつもりで準備しな」"
			if first_assignment
			else (
				"「帰ってきたな。生きて持ち帰った経験を、次へつなごう」"
				if first_return
				else "「次に開く扉を、よく選べ」"
			)
		),
		(
			"『シナリオを選ぶ』へ。推奨事件には『最初の調査』と表示されます。"
			if first_assignment
			else (
				"技能、傷、残った状態を確認してから次の事件へ進めます。"
				if first_return
				else "調査拠点。記録と装備を整えてから探索へ向かえます。"
			)
		),
		true
	))

	var menu := GridContainer.new()
	menu.columns = 2
	menu.add_theme_constant_override("h_separation", UIPalette.SPACE_XS)
	menu.add_theme_constant_override("v_separation", UIPalette.SPACE_XS)
	add_child(menu)
	for definition in _menu_definitions(
		has_active_scenario,
		callbacks
	):
		var button := NoxMenuButton.new()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.setup(definition.label, definition.callback, definition.disabled)
		menu.add_child(button)
		_menu_buttons.append(button)


func _wrap_dialogue(
	control: Control,
	mobile: bool,
	dense: bool
	) -> MarginContainer:
	var margins := MarginContainer.new()
	margins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not mobile:
		margins.add_theme_constant_override("margin_left", 185 if dense else 285)
		margins.add_theme_constant_override("margin_right", 205 if dense else 315)
	margins.add_child(control)
	return margins


func _focus_first_menu() -> void:
	for button in _menu_buttons:
		if not button.disabled:
			button.grab_focus()
			return


func _dialogue_panel(
	speaker: String,
	line: String,
	description: String,
	mobile: bool
	) -> Control:
	var panel := NoxDialoguePanel.new()
	panel.setup(
		speaker,
		line,
		description,
		NoxPortrait.Mode.NORMAL,
		mobile
	)
	return panel


func _menu_definitions(
	has_active_scenario: bool,
	callbacks: Dictionary
	) -> Array[Dictionary]:
	return [
		{
			"label": "探索を続ける",
			"callback": callbacks.get("continue", Callable()),
			"disabled": not has_active_scenario
		},
		{
			"label": "シナリオを選ぶ",
			"callback": callbacks.get("scenarios", Callable()),
			"disabled": false
		},
		{
			"label": "記録を見る",
			"callback": callbacks.get("records", Callable()),
			"disabled": false
		},
		{
			"label": "手掛かり",
			"callback": callbacks.get("clues", Callable()),
			"disabled": not has_active_scenario
		},
		{
			"label": "所持品",
			"callback": callbacks.get("items", Callable()),
			"disabled": not has_active_scenario
		},
		{
			"label": "探索者",
			"callback": callbacks.get("investigator", Callable()),
			"disabled": investigator_is_missing()
		},
		{
			"label": "操作の手引き",
			"callback": callbacks.get("tutorial", Callable()),
			"disabled": false
		},
		{
			"label": "設定",
			"callback": callbacks.get("settings", Callable()),
			"disabled": false
		},
		{
			"label": "セーブ",
			"callback": callbacks.get("save", Callable()),
			"disabled": investigator_is_missing()
		},
		{
			"label": "タイトルへ戻る",
			"callback": callbacks.get("title", Callable()),
			"disabled": false
		}
	]


func investigator_is_missing() -> bool:
	return not get_meta("has_investigator", true)
