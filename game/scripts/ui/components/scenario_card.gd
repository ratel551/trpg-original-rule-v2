class_name ScenarioCard
extends PanelContainer

signal details_requested(scenario_id: String)

func setup(
	scenario: Dictionary,
	attempted: bool,
	completed: bool,
	discovered_count: int
	) -> void:
	for child in get_children():
		child.queue_free()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var content := BoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_LG)
	add_child(content)
	var image_frame := PanelContainer.new()
	image_frame.custom_minimum_size = Vector2(230, 180)
	var image_label := UIFactory.label(
		"CASE FILE\n%s" % UIFactory.public_text(str(
			scenario.get("title", "")
		)),
		&"SectionLabel"
	)
	image_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	image_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	image_frame.add_child(image_label)
	content.add_child(image_frame)
	var information := VBoxContainer.new()
	information.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	information.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	content.add_child(information)
	information.add_child(UIFactory.label(
		UIFactory.public_text(str(scenario.get("title", ""))),
		&"MetricLabel"
	))
	information.add_child(UIFactory.label(
		UIFactory.public_text(str(scenario.get("summary", ""))),
		&"CaptionLabel"
	))
	var danger_metadata := ArchiveMetadataBadge.new()
	danger_metadata.setup(
		FormalUIAssets.danger_asset_id(scenario.get("danger_level", "不明")),
		"想定 %d分  /  難易度 %s  /  ロスト危険度 %s" % [
			int(scenario.get("estimated_minutes", 0)),
			str(scenario.get("difficulty", "")),
			str(scenario.get("danger_level", ""))
		],
		&"CaptionLabel"
	)
	information.add_child(danger_metadata)
	var progress := (
		"完了"
		if completed
		else ("挑戦済み" if attempted else "初回")
	)
	information.add_child(UIFactory.label(
		"%s  /  発見済みエンディング %d / %d  /  継続探索者対応" % [
			progress,
			discovered_count,
			scenario.get("endings", []).size()
		],
		&"ClueLabel"
	))
	information.add_child(UIFactory.button(
		"シナリオ詳細",
		func() -> void: details_requested.emit(
			str(scenario.get("scenario_id", ""))
		)
	))

func set_compact(compact: bool) -> void:
	var content := get_child(0) as BoxContainer if get_child_count() > 0 else null
	if content != null:
		content.vertical = compact
