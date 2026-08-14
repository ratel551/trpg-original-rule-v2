class_name NoxScenarioListScreen
extends VBoxContainer

signal details_requested(scenario_id: String)


func setup(
	scenarios: Array,
	investigator: Dictionary,
	account: Dictionary,
	back: Callable,
	mobile: bool,
	short_screen: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UIPalette.SPACE_MD)

	var header := HBoxContainer.new()
	var back_button := NoxMenuButton.new()
	back_button.setup("‹　拠点へ戻る", back)
	header.add_child(back_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(UIFactory.label(
		"調査記録",
		&"NoxMobileTitle" if mobile else &"NoxHubTitle",
		false
	))
	add_child(header)
	add_child(UIFactory.label(
		(
			"事件記録から、次の調査を選ぶ。"
			if mobile
			else "シナリオ一覧。ノクスが保管する事件記録から、次に踏み込む場所を選んでください。"
		),
		&"NoxBodyLabel"
	))
	add_child(UIFactory.separator())

	var records := VBoxContainer.new()
	records.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	var first_assignment: bool = investigator.get("attempted_scenarios", []).is_empty()
	var recommended_id := ""
	var recommended_title := ""
	if first_assignment and not scenarios.is_empty() and scenarios[0] is Dictionary:
		recommended_id = str(scenarios[0].get("scenario_id", ""))
		recommended_title = UIFactory.public_text(str(scenarios[0].get("title", "")))
	for scenario_value in scenarios:
		if not scenario_value is Dictionary:
			continue
		var scenario: Dictionary = scenario_value
		var scenario_id := str(scenario.get("scenario_id", ""))
		var attempted: bool = scenario_id in investigator.get(
			"attempted_scenarios", []
		)
		var completed: bool = scenario_id in account.get(
			"completed_scenarios", []
		)
		var discovered_count := 0
		for ending_value in scenario.get("endings", []):
			if (
				ending_value is Dictionary
				and str(ending_value.get("ending_id", ""))
				in account.get("discovered_endings", [])
			):
				discovered_count += 1
		var row := NoxScenarioRow.new()
		row.setup(
			scenario,
			attempted,
			completed,
			discovered_count,
			mobile,
			first_assignment and scenario_id == recommended_id
		)
		row.details_requested.connect(
			func(id: String) -> void: details_requested.emit(id)
		)
		records.add_child(row)
	add_child(records)

	var breathing_room := Control.new()
	breathing_room.custom_minimum_size.y = (
		0
		if short_screen
		else (110 if not mobile else 36)
	)
	breathing_room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(breathing_room)
	var guidance := VBoxContainer.new()
	guidance.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	guidance.add_child(UIFactory.separator())
	var nox_line := NoxDialoguePanel.new()
	nox_line.setup(
		"ノクス",
		(
			"「最初は『%s』から始めよう。異常を見て、選び、生きて戻る基本が分かる」" % recommended_title
			if first_assignment and not recommended_title.is_empty()
			else "「選ばなかった扉も、消えるわけではない」"
		),
		(
			"『最初の調査』と記された事件記録を開いてください。"
			if first_assignment
			else ""
		),
		NoxPortrait.Mode.NORMAL,
		mobile,
		true
	)
	guidance.add_child(nox_line)
	add_child(guidance)
