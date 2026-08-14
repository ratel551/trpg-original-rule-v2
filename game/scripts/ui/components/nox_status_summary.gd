class_name NoxStatusSummary
extends PanelContainer


func setup(
	investigator: Dictionary,
	session: Dictionary,
	clue_count: int,
	item_count: int,
	compact: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	theme_type_variation = &"NoxOverlayPanel"

	var content := VBoxContainer.new()
	content.add_theme_constant_override(
		"separation",
		UIPalette.SPACE_SM if not compact else UIPalette.SPACE_XS
	)
	add_child(content)

	var derived: Dictionary = investigator.get("derived_stats", {})
	if int(investigator.get("schema_major", 1)) == 2:
		_setup_original(content, investigator, clue_count, item_count, compact)
		return
	if compact:
		var identity := HBoxContainer.new()
		identity.add_theme_constant_override(
			"separation",
			UIPalette.SPACE_XS
		)
		identity.add_child(UIFactory.label(
			"探索者",
			&"NoxSectionLabel",
			false
		))
		identity.add_child(UIFactory.label(
			str(investigator.get("name", "未登録")),
			&"NoxNameLabel",
			false
		))
		var identity_spacer := Control.new()
		identity_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		identity.add_child(identity_spacer)
		identity.add_child(UIFactory.label(
			"手掛かり %d　所持品 %d" % [clue_count, item_count],
			&"NoxCaptionLabel",
			false
		))
		content.add_child(identity)

		var compact_metrics := HBoxContainer.new()
		compact_metrics.add_theme_constant_override(
			"separation",
			UIPalette.SPACE_SM
		)
		content.add_child(compact_metrics)
		_add_meter(
			compact_metrics,
			"HP",
			int(investigator.get("current_hp", 0)),
			int(derived.get(
				"max_hp",
				investigator.get("current_hp", 1)
			)),
			&"NoxHPBar"
		)
		_add_meter(
			compact_metrics,
			"SAN",
			int(investigator.get("current_san", 0)),
			int(derived.get("max_san", 99)),
			&"NoxSANBar"
		)
		_add_meter(
			compact_metrics,
			"MP",
			int(investigator.get("current_mp", 0)),
			int(derived.get(
				"max_mp",
				investigator.get("current_mp", 1)
			)),
			&"NoxMPBar"
		)
		return

	content.add_child(UIFactory.label(
		"探索者",
		&"NoxSectionLabel",
		false
	))
	content.add_child(UIFactory.label(
		str(investigator.get("name", "未登録")),
		&"NoxNameLabel",
		false
	))

	var hp := NoxMeter.new()
	hp.setup(
		"HP",
		int(investigator.get("current_hp", 0)),
		int(derived.get("max_hp", investigator.get("current_hp", 1))),
		&"NoxHPBar"
	)
	content.add_child(hp)
	var san := NoxMeter.new()
	san.setup(
		"SAN",
		int(investigator.get("current_san", 0)),
		int(derived.get("max_san", 99)),
		&"NoxSANBar"
	)
	content.add_child(san)
	var mp := NoxMeter.new()
	mp.setup(
		"MP",
		int(investigator.get("current_mp", 0)),
		int(derived.get("max_mp", investigator.get("current_mp", 1))),
		&"NoxMPBar"
	)
	content.add_child(mp)

	content.add_child(UIFactory.separator())
	content.add_child(UIFactory.label(
		"手掛かり　%d\n所持品　　%d" % [clue_count, item_count],
		&"NoxCaptionLabel"
	))
	var status_names: Array[String] = []
	var status_metadata: Dictionary = investigator.get(
		"condition_metadata", {}
	)
	for status_value in investigator.get("conditions", []):
		var metadata: Dictionary = status_metadata.get(str(status_value), {})
		status_names.append(UIFactory.public_text(str(
			metadata.get("name", "継続中の状態")
		)))
	content.add_child(UIFactory.label(
		"永続状態　%s" % (
			"なし" if status_names.is_empty() else "、".join(status_names)
		),
		&"NoxCaptionLabel"
	))
	var scenario_title := str(session.get("scenario_title", ""))
	if scenario_title.is_empty():
		scenario_title = "待機中"
	content.add_child(UIFactory.label(
		"現在　　　%s" % UIFactory.public_text(scenario_title),
		&"NoxCaptionLabel"
	))


func _setup_original(
		content: VBoxContainer,
		investigator: Dictionary,
		clue_count: int,
		item_count: int,
		compact: bool
	) -> void:
	var derived: Dictionary = investigator.get("derived", {})
	if compact:
		content.add_child(UIFactory.label(
			"生命 %d/%d　集中 %d/%d　侵食 %d" % [
				int(derived.get("vitality_current", 0)), int(derived.get("vitality_max", 1)),
				int(derived.get("focus_current", 0)), int(derived.get("focus_max", 1)),
				int(derived.get("erosion", 0))
			],
			&"NoxValueLabel", false
		))
		return
	content.add_child(UIFactory.label(
		"探索者　%s" % str(investigator.get("name", "未登録")),
		&"NoxNameLabel", false
	))
	var metrics: BoxContainer = VBoxContainer.new()
	metrics.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	content.add_child(metrics)
	_add_meter(metrics, "生命力", int(derived.get("vitality_current", 0)), int(derived.get("vitality_max", 1)), &"NoxHPBar")
	_add_meter(metrics, "集中力", int(derived.get("focus_current", 0)), int(derived.get("focus_max", 1)), &"NoxMPBar")
	_add_meter(metrics, "侵食", int(derived.get("erosion", 0)), 100, &"NoxSANBar")
	var boundary := int(derived.get("boundary_knowledge", 0))
	if boundary > 0:
		content.add_child(UIFactory.label("境界知識　%d" % boundary, &"NoxCaptionLabel", false))
	content.add_child(UIFactory.label(
		"手掛かり %d　所持品 %d" % [clue_count, item_count],
		&"NoxCaptionLabel", false
	))


func _add_meter(
	parent: Control,
	label_text: String,
	current_value: int,
	maximum_value: int,
	variation: StringName
	) -> void:
	var meter := NoxMeter.new()
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.setup(
		label_text,
		current_value,
		maximum_value,
		variation
	)
	parent.add_child(meter)
