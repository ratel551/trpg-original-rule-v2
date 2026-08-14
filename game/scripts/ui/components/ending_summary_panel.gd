class_name EndingSummaryPanel
extends PanelContainer

func _init() -> void:
	theme_type_variation = &"MajorPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func setup(
	ending: Dictionary,
	investigator: Dictionary,
	growth_results: Array,
	status_names: Array,
	discovered_count: int,
	total_endings: int,
	newly_discovered: bool = true
	) -> void:
	for child in get_children():
		child.queue_free()
	var lost := bool(ending.get("lost", false))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	content.add_child(UIFactory.section_label(
		"INVESTIGATOR LOST" if lost else "CASE CLOSED"
	))
	var title := UIFactory.label(
		str(ending.get("name", "ENDING")),
		&"EndingTitle"
	)
	content.add_child(title)
	content.add_child(UIFactory.label(
		str(ending.get("classification", "")),
		&"StatusLabel" if lost else &"ClueLabel"
	))
	content.add_child(UIFactory.separator())
	var body := RichTextLabel.new()
	body.selection_enabled = true
	body.context_menu_enabled = true
	body.fit_content = true
	var body_text := str(ending.get("body", ""))
	body.custom_minimum_size.y = clampf(
		ceili(float(body_text.length()) / 52.0) * 30.0,
		90.0,
		180.0
	)
	body.text = body_text
	content.add_child(body)
	content.add_child(UIFactory.separator())
	content.add_child(UIFactory.label(
		"結果  %s" % ("ロスト" if lost else "生還"),
		&"StatusLabel" if lost else &"ClueLabel"
	))
	content.add_child(UIFactory.label(
		"HP変化  終了時 %d  /  SAN変化  終了時 %d  /  MP %d" % [
			int(investigator.get("current_hp", 0)),
			int(investigator.get("current_san", 0)),
			int(investigator.get("current_mp", 0))
		],
		&"MetricLabel"
	))
	var growth_parts: PackedStringArray = []
	for growth_value in growth_results:
		if growth_value is Dictionary:
			growth_parts.append("%s +%d（%d → %d）" % [
				growth_value.get("skill", ""),
				growth_value.get("amount", 0),
				growth_value.get("before", 0),
				growth_value.get("after", 0)
			])
	content.add_child(UIFactory.label(
		"成長判定  %s" % (
			"対象なし"
			if growth_parts.is_empty()
			else "、".join(growth_parts)
		),
		&"CaptionLabel"
	))
	content.add_child(UIFactory.label(
		"取得状態  %s" % (
			"なし" if status_names.is_empty() else "、".join(status_names)
		),
		&"CaptionLabel"
	))
	var titles: Array = ending.get("titles", [])
	content.add_child(UIFactory.label(
		"取得称号  %s" % (
			"なし" if titles.is_empty() else "、".join(titles)
		),
		&"CaptionLabel"
	))
	content.add_child(UIFactory.label(
		"%s  /  発見済み %d / %d" % [
			(
				"新しく発見したエンディング"
				if newly_discovered
				else "発見済みエンディングへ到達"
			),
			discovered_count,
			total_endings
		],
		&"ClueLabel"
	))
