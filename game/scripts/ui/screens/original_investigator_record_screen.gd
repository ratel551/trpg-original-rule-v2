class_name OriginalInvestigatorRecordScreen
extends VBoxContainer

signal growth_requested(skill_id: String)
signal relic_equip_requested(relic_id: String)
signal relic_unequip_requested
signal back_requested

const SkillCatalog = preload("res://scripts/rules/v2/original_skill_catalog.gd")
const ABILITY_NAMES := {
	"body": "体躯", "agility": "機敏", "sense": "感覚",
	"intellect": "知性", "will": "意志", "social": "対人"
}

var _catalog := SkillCatalog.new()


func setup(investigator: Dictionary, mobile: bool) -> void:
	name = "OriginalInvestigatorRecordScreen"
	add_theme_constant_override("separation", UIPalette.SPACE_MD)
	var heading := SectionHeading.new()
	heading.setup("INVESTIGATOR ARCHIVE / 現場記録", "探索者記録簿")
	add_child(heading)
	if mobile:
		_apply_ledger_ink(heading)
	else:
		_apply_archive_light(heading)
	if investigator.is_empty():
		add_child(UIFactory.label("活動中の探索者はいません。", &"ArchiveBody"))
		return
	if mobile:
		_build_mobile(investigator)
	else:
		_build_desktop(investigator)
	var back := TextChoice.new()
	back.setup(0, "拠点へ戻る", func() -> void: back_requested.emit(), false, mobile)
	if mobile:
		_apply_ledger_ink(back)
	add_child(back)


func _build_desktop(investigator: Dictionary) -> void:
	var wide := DisplayServer.window_get_size().x >= 1500
	var top_space := Control.new()
	top_space.custom_minimum_size.y = 92 if wide else 58
	top_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_space)
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(columns)
	var profile_panel := _ledger_column(440 if wide else 290, false, true)
	columns.add_child(profile_panel)
	var profile := VBoxContainer.new()
	profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	profile_panel.add_child(profile)
	_build_profile(profile, investigator)
	_apply_pc_ledger_ink(profile)
	columns.add_child(_vertical_rule())

	var center_panel := _ledger_column(520 if wide else 420, not wide, true)
	columns.add_child(center_panel)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	center_panel.add_child(center)
	_build_skills(center, investigator)
	center.add_child(BrassDivider.new())
	_build_growth(center, investigator)
	_apply_pc_ledger_ink(center)
	columns.add_child(_vertical_rule())

	var equipment_panel := _ledger_column(390 if wide else 280, false)
	columns.add_child(equipment_panel)
	var equipment := VBoxContainer.new()
	equipment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipment.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	equipment_panel.add_child(equipment)
	_build_equipment(equipment, investigator)


func _build_mobile(investigator: Dictionary) -> void:
	var profile := VBoxContainer.new()
	profile.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(profile)
	_build_profile(profile, investigator)
	_apply_ledger_ink(profile)
	add_child(BrassDivider.new())
	var skills := VBoxContainer.new()
	skills.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(skills)
	_build_skills(skills, investigator)
	_apply_ledger_ink(skills)
	add_child(BrassDivider.new())
	var growth := VBoxContainer.new()
	add_child(growth)
	_build_growth(growth, investigator, true)
	_apply_ledger_ink(growth)
	add_child(BrassDivider.new())
	var equipment := VBoxContainer.new()
	equipment.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(equipment)
	_build_equipment(equipment, investigator)
	_apply_ledger_ink(equipment)


func _build_profile(parent: VBoxContainer, investigator: Dictionary) -> void:
	_add_heading(parent, "INVESTIGATOR / 探索者")
	var investigator_name := UIFactory.label(str(investigator.get("name", "名称未登録")), &"ArchiveTitle", false)
	FormalTypography.configure_label(investigator_name, &"scenario_title", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
	parent.add_child(investigator_name)
	parent.add_child(UIFactory.label(
		"%s　%d歳" % [str(investigator.get("occupation_display_name", "探索者")), int(investigator.get("age", 0))],
		&"ArchiveMeta", false
	))
	parent.add_child(BrassDivider.new())
	_add_heading(parent, "ABILITY / 能力")
	var abilities: Dictionary = investigator.get("abilities", {})
	for ability_id in ["body", "agility", "sense", "intellect", "will", "social"]:
		_add_key_value(parent, ABILITY_NAMES[ability_id], str(int(abilities.get(ability_id, 0))))
	parent.add_child(BrassDivider.new())
	_add_heading(parent, "CONDITION / 現在値")
	var derived: Dictionary = investigator.get("derived", {})
	_add_key_value(parent, "生命力", "%d / %d" % [int(derived.get("vitality_current", 0)), int(derived.get("vitality_max", 0))])
	_add_key_value(parent, "集中力", "%d / %d" % [int(derived.get("focus_current", 0)), int(derived.get("focus_max", 0))])
	_add_key_value(parent, "侵食", str(int(derived.get("erosion", 0))), true)
	_add_key_value(parent, "境界知識", str(int(derived.get("boundary_knowledge", 0))))


func _build_skills(parent: VBoxContainer, investigator: Dictionary) -> void:
	_add_heading(parent, "SKILLS / 技能記録")
	var mobile := DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE
	var skills: Dictionary = investigator.get("skills", {})
	var rows: Array[Dictionary] = []
	for skill_id_value in skills.keys():
		var skill_id := str(skill_id_value)
		var skill_value: Dictionary = skills.get(skill_id, {}) if skills.get(skill_id, {}) is Dictionary else {}
		var level := int(skill_value.get("level", 0))
		if level <= 0:
			continue
		var definition := _catalog.get_skill(skill_id)
		rows.append({"name": str(definition.get("display_name", skill_id)), "level": level})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.level) > int(b.level) if int(a.level) != int(b.level) else str(a.name) < str(b.name)
	)
	if rows.is_empty():
		parent.add_child(UIFactory.label("記録された技能はありません。", &"ArchiveMeta"))
		return
	var grid := GridContainer.new()
	grid.columns = 2 if mobile else 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UIPalette.SPACE_LG)
	grid.add_theme_constant_override("v_separation", UIPalette.SPACE_XS)
	parent.add_child(grid)
	for row in rows:
		var label_text := str(row.name) if mobile else "%s　　Lv %d" % [str(row.name), int(row.level)]
		var label := UIFactory.label(label_text, &"ArchiveBody", false)
		FormalTypography.configure_label(label, &"skill_row", mobile)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		if mobile:
			var level_label := UIFactory.label("Lv %d" % int(row.level), &"ArchiveResourceValue", false)
			FormalTypography.configure_label(level_label, &"resource_label", true)
			grid.add_child(level_label)


func _build_growth(parent: VBoxContainer, investigator: Dictionary, compact: bool = false) -> void:
	var growth := OriginalGrowthPanel.new()
	growth.setup(investigator, compact)
	growth.growth_requested.connect(func(skill_id: String) -> void: growth_requested.emit(skill_id))
	parent.add_child(growth)


func _build_equipment(parent: VBoxContainer, investigator: Dictionary) -> void:
	var mobile := DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE
	var inventory: Dictionary = investigator.get("inventory", {})
	_add_heading(parent, "EQUIPMENT / 装備")
	_add_key_value(parent, "武器", _display_or_none(inventory.get("weapon", "")))
	_add_key_value(parent, "防具", _display_or_none(inventory.get("armor", "")))
	_add_key_value(parent, "道具", _count_or_none(inventory.get("tools", [])))
	parent.add_child(BrassDivider.new())
	_add_heading(parent, "RELIC / 遺物")
	var relics: Array = inventory.get("relics", [])
	var equipped_id := str(inventory.get("relic", ""))
	if relics.is_empty():
		parent.add_child(UIFactory.label("未所持", &"ArchiveMeta", false))
	for relic_value in relics:
		if not relic_value is Dictionary:
			continue
		var relic: Dictionary = relic_value
		var relic_id := str(relic.get("id", ""))
		var relic_name := UIFactory.label(str(relic.get("display_name", relic_id)), &"ArchiveBody")
		FormalTypography.configure_label(relic_name, &"item_name", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
		parent.add_child(relic_name)
		var choice := TextChoice.new()
		if relic_id == equipped_id:
			choice.setup(1, "装備中 — 外す", func() -> void: relic_unequip_requested.emit(), false, mobile)
		else:
			choice.setup(1, "装備する", func() -> void: relic_equip_requested.emit(relic_id), false, mobile)
		parent.add_child(choice)
	parent.add_child(BrassDivider.new())
	_add_heading(parent, "MAGIC / 術式")
	var learned: Array = investigator.get("magic", {}).get("learned_magic_ids", [])
	parent.add_child(UIFactory.label("未習得" if learned.is_empty() else "\n".join(learned), &"ArchiveMeta"))
	parent.add_child(BrassDivider.new())
	_add_heading(parent, "PERSISTENT STATUS / 永続状態")
	var statuses: Array = investigator.get("statuses", [])
	parent.add_child(UIFactory.label("なし" if statuses.is_empty() else _status_text(statuses), &"ArchiveMeta"))


func _add_heading(parent: VBoxContainer, title: String) -> void:
	parent.add_child(UIFactory.label(title, &"ArchiveSectionHeading", false))


func _add_key_value(parent: VBoxContainer, key: String, value: String, danger: bool = false) -> void:
	if DisplayServer.window_get_size().x >= UIPalette.BREAKPOINT_MOBILE:
		var combined := UIFactory.label("%s　　%s" % [key, value], &"ArchiveBody", false)
		FormalTypography.configure_label(combined, &"stat_row", false)
		if danger:
			combined.add_theme_color_override("font_color", UIPalette.BOUNDARY_VIOLET)
		parent.add_child(combined)
		return
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := UIFactory.label(key, &"ArchiveMeta", false)
	FormalTypography.configure_label(label, &"stat_row", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var number := UIFactory.label(value, &"ArchiveResourceValue", false)
	FormalTypography.configure_label(number, &"resource_label", DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE)
	if danger:
		number.modulate = UIPalette.BOUNDARY_VIOLET
	row.add_child(number)
	parent.add_child(row)


func _ledger_column(minimum_width: float, expand: bool, parchment_wash: bool = false) -> PanelContainer:
	var column := PanelContainer.new()
	column.custom_minimum_size.x = minimum_width
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL if expand else Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.content_margin_left = 18
	style.content_margin_top = 14
	style.content_margin_right = 18
	style.content_margin_bottom = 14
	style.bg_color = UIPalette.PARCHMENT_WASH if parchment_wash else Color.TRANSPARENT
	column.add_theme_stylebox_override("panel", style)
	return column


func _vertical_rule() -> VSeparator:
	var divider := VSeparator.new()
	divider.modulate = UIPalette.ARCHIVE_BRASS_LINE
	divider.custom_minimum_size.x = 1
	return divider


func _apply_ledger_ink(root: Node) -> void:
	if root is Label:
		(root as Label).add_theme_color_override("font_color", UIPalette.PARCHMENT_INK)
	elif root is Button:
		var button := root as Button
		button.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK)
		button.add_theme_color_override("font_hover_color", Color("#1E1A15"))
		button.add_theme_color_override("font_pressed_color", Color("#1E1A15"))
	for child in root.get_children():
		_apply_ledger_ink(child)


func _apply_pc_ledger_ink(root: Node) -> void:
	if root is Label:
		var label := root as Label
		label.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK_STRONG)
		label.add_theme_color_override("font_outline_color", Color(0.88, 0.80, 0.65, 0.20))
		label.add_theme_constant_override("outline_size", 1)
	for child in root.get_children():
		_apply_pc_ledger_ink(child)


func _apply_archive_light(root: Node) -> void:
	if root is Label:
		(root as Label).add_theme_color_override("font_color", UIPalette.ARCHIVE_TEXT)
	for child in root.get_children():
		_apply_archive_light(child)


func _display_or_none(value: Variant) -> String:
	var text := str(value)
	return "なし" if text.is_empty() else text


func _count_or_none(value: Variant) -> String:
	return "なし" if not value is Array or value.is_empty() else "%d点" % value.size()


func _status_text(statuses: Array) -> String:
	var labels: PackedStringArray = []
	for status in statuses:
		if status is Dictionary:
			labels.append(str(status.get("display_name", status.get("id", "状態"))))
		else:
			labels.append(str(status))
	return "\n".join(labels)
