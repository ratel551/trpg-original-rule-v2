class_name InvestigatorStatusPanel
extends PanelContainer

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func setup(
	investigator: Dictionary,
	statuses: Array,
	elapsed_time: int,
	compact: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	content.add_child(UIFactory.section_label("INVESTIGATOR"))
	var name_label := UIFactory.label(
		str(investigator.get("name", "探索者")),
		&"NoxNameLabel"
	)
	content.add_child(name_label)
	var max_hp := int(
		investigator.get("derived_stats", {}).get("max_hp", 0)
	)
	var max_mp := int(
		investigator.get("derived_stats", {}).get("max_mp", 0)
	)
	var metrics: BoxContainer = (
		HBoxContainer.new()
		if not compact
		else VBoxContainer.new()
	)
	metrics.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	content.add_child(metrics)
	metrics.add_child(UIFactory.label(
		"HP %d / %d" % [int(investigator.get("current_hp", 0)), max_hp],
		&"HPLabel",
		false
	))
	metrics.add_child(UIFactory.label(
		"SAN %d" % int(investigator.get("current_san", 0)),
		&"SANLabel",
		false
	))
	metrics.add_child(UIFactory.label(
		"MP %d / %d" % [int(investigator.get("current_mp", 0)), max_mp],
		&"MPLabel",
		false
	))
	content.add_child(UIFactory.separator())
	content.add_child(UIFactory.label(
		"経過時間  %d" % elapsed_time,
		&"CaptionLabel"
	))
	var status_text := (
		"状態  異常なし"
		if statuses.is_empty()
		else "状態  %s" % "、".join(statuses)
	)
	content.add_child(UIFactory.label(status_text, &"StatusLabel"))
