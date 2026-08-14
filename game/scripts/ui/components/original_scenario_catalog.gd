class_name OriginalScenarioCatalog
extends VBoxContainer

signal launch_requested(scenario_id: String)

var _entries: Array = []
var _detail_host: VBoxContainer
var _mobile := false


func setup(entries: Array, mobile: bool) -> void:
	_entries = entries
	_mobile = mobile
	add_theme_constant_override("separation", UIPalette.SPACE_MD)
	if mobile:
		_build_mobile()
	else:
		_build_desktop()


func _build_desktop() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", UIPalette.SPACE_LG)
	add_child(columns)
	var index_panel := PanelContainer.new()
	index_panel.custom_minimum_size.x = 455
	FormalUIAssets.apply_sidebar(index_panel, "panel_sidebar_a")
	columns.add_child(index_panel)
	var index := VBoxContainer.new()
	index.add_theme_constant_override("separation", 2)
	index_panel.add_child(index)
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	FormalUIAssets.apply_panel(detail_panel, "panel_archive")
	columns.add_child(detail_panel)
	_detail_host = VBoxContainer.new()
	_detail_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_host.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	detail_panel.add_child(_detail_host)
	for entry_value in _entries:
		if not entry_value is Dictionary: continue
		var entry: Dictionary = entry_value
		var row := ArchiveListRow.new()
		row.setup(_title(entry), _index_meta(entry), func() -> void: _show_detail(entry))
		index.add_child(row)
	if not _entries.is_empty() and _entries[0] is Dictionary:
		_show_detail(_entries[0])


func _build_mobile() -> void:
	for entry_value in _entries:
		if not entry_value is Dictionary: continue
		var entry: Dictionary = entry_value
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", UIPalette.SPACE_XS)
		var archive_row := ArchiveListRow.new()
		archive_row.setup(_title(entry), _index_meta(entry), func() -> void: _replace_mobile_with_detail(entry))
		row.add_child(archive_row)
		add_child(row)
		add_child(BrassDivider.new())


func _replace_mobile_with_detail(entry: Dictionary) -> void:
	for child in get_children(): child.queue_free()
	var back := TextChoice.new(); back.setup(0, "目録へ戻る", func() -> void:
		for child in get_children(): child.queue_free()
		_build_mobile())
	add_child(back)
	_detail_host = VBoxContainer.new()
	_detail_host.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(_detail_host)
	_show_detail(entry)


func _show_detail(entry: Dictionary) -> void:
	if not is_instance_valid(_detail_host): return
	for child in _detail_host.get_children(): child.queue_free()
	var scenario: Dictionary = entry.get("scenario", {})
	_detail_host.add_child(UIFactory.label("ARCHIVE DETAIL / 調査記録", &"ArchiveSectionHeading", false))
	var title := UIFactory.label(_title(entry), &"ArchiveTitle")
	FormalTypography.configure_label(title, &"scenario_title", _mobile)
	_detail_host.add_child(title)
	var metadata := HFlowContainer.new()
	metadata.name = "ScenarioMetadata"
	metadata.add_theme_constant_override("h_separation", UIPalette.SPACE_MD)
	metadata.add_theme_constant_override("v_separation", UIPalette.SPACE_XS)
	metadata.add_child(ArchiveMetadataBadge.rarity(entry.get("rarity", "N"), _mobile))
	metadata.add_child(ArchiveMetadataBadge.danger(entry.get("danger", "不明"), _mobile))
	metadata.add_child(UIFactory.label(_state(entry), &"ArchiveResourceValue", false))
	_detail_host.add_child(metadata)
	_detail_host.add_child(UIFactory.label(
		"傾向　%s" % entry.get("recommended_tendency", "調査"), &"ArchiveMeta"
	))
	_detail_host.add_child(BrassDivider.new())
	_detail_host.add_child(UIFactory.label(str(scenario.get("summary", "")), &"ArchiveBody"))
	_detail_host.add_child(UIFactory.label(
		"想定時間　%d分" % int(scenario.get("estimated_minutes", 0)), &"ArchiveMeta"
	))
	var disabled := not bool(entry.get("unlocked", false)) or bool(entry.get("used_by_investigator", false)) or bool(entry.get("final_scenario", false))
	var launch := TextChoice.new()
	launch.setup(1, "この事件へ出発する", func() -> void: launch_requested.emit(str(scenario.get("scenario_id", ""))), disabled)
	_detail_host.add_child(launch)


func _title(entry: Dictionary) -> String:
	return UIFactory.public_text(str(entry.get("scenario", {}).get("title", "未解放の記録")))


func _index_meta(entry: Dictionary) -> String:
	return "%s / 危険度 %s　　%s　　%s" % [
		entry.get("rarity", "N"), entry.get("danger", "不明"),
		entry.get("recommended_tendency", "調査"), _state(entry)
	]


func _state(entry: Dictionary) -> String:
	if bool(entry.get("final_scenario", false)): return "最終記録 / 未実装"
	if bool(entry.get("used_by_investigator", false)): return "この探索者は調査済み"
	if bool(entry.get("completed", false)): return "帰還記録あり"
	if bool(entry.get("unlocked", false)): return "調査可能"
	if bool(entry.get("drawable", false)): return "未解放"
	return "封印中"
