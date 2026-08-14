class_name SkillAllocationEditor
extends VBoxContainer

signal draft_changed(draft: Dictionary)

var _service: InvestigatorCreationService
var _draft: Dictionary
var _kind: String
var _mobile: bool
var _points_label: Label
var _category_filter: OptionButton
var _search: LineEdit
var _list: ItemList
var _detail: VBoxContainer
var _direct_input: SpinBox
var _skill_ids: Array[String] = []
var _selected_skill_id: String = ""
var _updating_input := false

func setup(
		service: InvestigatorCreationService,
		draft: Dictionary,
		kind: String,
		mobile: bool
	) -> void:
	_service = service
	_draft = draft
	_kind = kind
	_mobile = mobile
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UIPalette.SPACE_SM)
	_build()

func _build() -> void:
	var heading: BoxContainer = (
		VBoxContainer.new() if _mobile else HBoxContainer.new()
	)
	heading.add_child(UIFactory.label(
		"職業技能ポイント" if _kind == InvestigatorCreationService.OCCUPATION_KIND
		else "興味ポイント",
		&"NoxNameLabel",
		false
	))
	if not _mobile:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(spacer)
	_points_label = UIFactory.label("", &"NoxValueLabel", false)
	heading.add_child(_points_label)
	add_child(heading)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	_category_filter = OptionButton.new()
	_category_filter.custom_minimum_size.x = 150
	_category_filter.add_item("すべて")
	_category_filter.set_item_metadata(0, "")
	for category in _service.catalog.categories:
		_category_filter.add_item(str(category.get("display_name", "")))
		_category_filter.set_item_metadata(
			_category_filter.item_count - 1,
			str(category.get("category_id", ""))
		)
	_category_filter.item_selected.connect(func(_index: int) -> void:
		_refresh_list()
	)
	filters.add_child(_category_filter)
	_search = LineEdit.new()
	_search.placeholder_text = "技能名を検索"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_value: String) -> void:
		_refresh_list()
	)
	filters.add_child(_search)
	add_child(filters)

	var body: BoxContainer = (
		VBoxContainer.new() if _mobile else HBoxContainer.new()
	)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	add_child(body)

	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(0 if _mobile else 590, 205 if _mobile else 390)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_item_selected)
	body.add_child(_list)

	var detail_panel := PanelContainer.new()
	detail_panel.theme_type_variation = &"NoxDialoguePanel"
	detail_panel.custom_minimum_size.x = 290 if not _mobile else 0
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	detail_panel.add_child(_detail)
	body.add_child(detail_panel)

	var batch := HBoxContainer.new()
	batch.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	batch.add_child(_small_button("この段階をリセット", func() -> void:
		_service.reset_points(_draft, _kind)
		_emit_and_refresh()
	))
	batch.add_child(_small_button("おすすめ自動配分", func() -> void:
		_service.auto_distribute(_draft, _kind)
		_emit_and_refresh()
	))
	if not _mobile:
		batch.add_child(_small_button("職業のみリセット", func() -> void:
			_service.reset_points(
				_draft, InvestigatorCreationService.OCCUPATION_KIND
			)
			_emit_and_refresh()
		))
		batch.add_child(_small_button("興味のみリセット", func() -> void:
			_service.reset_points(
				_draft, InvestigatorCreationService.INTEREST_KIND
			)
			_emit_and_refresh()
		))
		batch.add_child(_small_button("全技能リセット", func() -> void:
			_service.reset_all(_draft)
			_emit_and_refresh()
		))
	add_child(batch)
	_refresh_all()

func _refresh_all() -> void:
	var total := (
		InvestigatorCreationService.occupation_point_total(
			_draft.get("attributes", {})
		)
		if _kind == InvestigatorCreationService.OCCUPATION_KIND
		else InvestigatorCreationService.interest_point_total(
			_draft.get("attributes", {})
		)
	)
	var used := _service.points_used(_draft, _kind)
	_points_label.text = "残り %d　／　使用 %d / %d" % [total - used, used, total]
	_refresh_list()
	_refresh_detail()

func _refresh_list() -> void:
	if _list == null:
		return
	var selected_before := _selected_skill_id
	_list.clear()
	_skill_ids.clear()
	var category := str(_category_filter.get_item_metadata(
		_category_filter.selected
	)) if _category_filter.selected >= 0 else ""
	var query := _search.text.strip_edges().to_lower()
	var occupation_ids := _service.occupation_skill_ids(_draft)
	for skill in _service.catalog.skills:
		var skill_id := str(skill.get("skill_id", ""))
		var eligible := (
			skill_id in occupation_ids
			if _kind == InvestigatorCreationService.OCCUPATION_KIND
			else bool(skill.get("allocation_allowed", false))
			and bool(skill.get("interest_allowed", false))
		)
		if not eligible:
			continue
		if not category.is_empty() and str(skill.get("category", "")) != category:
			continue
		var display_name := str(skill.get("display_name", skill_id))
		if not query.is_empty() and query not in display_name.to_lower():
			continue
		var base := _service.catalog.base_value(
			skill, _draft.get("attributes", {})
		)
		var occupation_points := _service.allocated_points(
			_draft, skill_id, InvestigatorCreationService.OCCUPATION_KIND
		)
		var interest_points := _service.allocated_points(
			_draft, skill_id, InvestigatorCreationService.INTEREST_KIND
		)
		var final := base + occupation_points + interest_points
		var occupation_mark := "◆" if skill_id in occupation_ids else "　"
		_list.add_item(
			"%s %s　基本 %d　職業 +%d　興味 +%d　最終 %d　上限 %d" % [
				occupation_mark,
				display_name,
				base,
				occupation_points,
				interest_points,
				final,
				int(skill.get("creation_cap", 80))
			]
		)
		_skill_ids.append(skill_id)
	if selected_before in _skill_ids:
		var selected_index := _skill_ids.find(selected_before)
		_list.select(selected_index)
	elif not _skill_ids.is_empty():
		_selected_skill_id = _skill_ids[0]
		_list.select(0)
	else:
		_selected_skill_id = ""

func _refresh_detail() -> void:
	if _detail == null:
		return
	for child in _detail.get_children():
		child.queue_free()
	var skill := _service.catalog.get_skill(_selected_skill_id)
	if skill.is_empty():
		_detail.add_child(UIFactory.label(
			"カテゴリまたは検索条件に一致する技能がありません。",
			&"NoxCaptionLabel"
		))
		return
	var skill_id := _selected_skill_id
	var base := _service.catalog.base_value(skill, _draft.get("attributes", {}))
	var occupation_points := _service.allocated_points(
		_draft, skill_id, InvestigatorCreationService.OCCUPATION_KIND
	)
	var interest_points := _service.allocated_points(
		_draft, skill_id, InvestigatorCreationService.INTEREST_KIND
	)
	var current_kind_points := _service.allocated_points(_draft, skill_id, _kind)
	var final := base + occupation_points + interest_points
	var occupation_mark := (
		"職業技能"
		if skill_id in _service.occupation_skill_ids(_draft)
		else "通常技能"
	)
	_detail.add_child(UIFactory.label(
		str(skill.get("display_name", skill_id)), &"NoxNameLabel", false
	))
	_detail.add_child(UIFactory.label(
		"%s　／　%s" % [
			_service.catalog.category_name(str(skill.get("category", ""))),
			occupation_mark
		],
		&"NoxSectionLabel",
		false
	))
	_detail.add_child(UIFactory.label(
		str(skill.get("description", "")), &"NoxCaptionLabel"
	))
	_detail.add_child(UIFactory.separator())
	_detail.add_child(UIFactory.label(
		"基本 %d　職業 +%d　興味 +%d\n最終 %d　／　作成時上限 %d" % [
			base,
			occupation_points,
			interest_points,
			final,
			int(skill.get("creation_cap", 80))
		],
		&"NoxBodyLabel"
	))

	var controls := GridContainer.new()
	controls.columns = 4
	controls.add_theme_constant_override("h_separation", UIPalette.SPACE_XS)
	controls.add_theme_constant_override("v_separation", UIPalette.SPACE_XS)
	for definition in [
		{"label": "−5", "delta": -5},
		{"label": "−1", "delta": -1},
		{"label": "+1", "delta": 1},
		{"label": "+5", "delta": 5}
	]:
		var delta := int(definition.delta)
		controls.add_child(_small_button(str(definition.label), func() -> void:
			_service.add_points(_draft, skill_id, _kind, delta)
			_emit_and_refresh()
		))
	_detail.add_child(controls)

	var direct_row := HBoxContainer.new()
	direct_row.add_child(UIFactory.label("直接入力", &"NoxCaptionLabel", false))
	_direct_input = SpinBox.new()
	_direct_input.min_value = 0
	_direct_input.max_value = 999
	_direct_input.value = current_kind_points
	_direct_input.allow_greater = false
	_direct_input.allow_lesser = false
	_direct_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_direct_input.value_changed.connect(func(value: float) -> void:
		if _updating_input:
			return
		_service.set_points(_draft, skill_id, _kind, int(value))
		_emit_and_refresh()
	)
	direct_row.add_child(_direct_input)
	_detail.add_child(direct_row)

	var utility := HBoxContainer.new()
	utility.add_child(_small_button("最大まで", func() -> void:
		_service.set_points(_draft, skill_id, _kind, 999)
		_emit_and_refresh()
	))
	utility.add_child(_small_button("この技能をリセット", func() -> void:
		_service.set_points(_draft, skill_id, _kind, 0)
		_emit_and_refresh()
	))
	_detail.add_child(utility)

func _on_item_selected(index: int) -> void:
	if index < 0 or index >= _skill_ids.size():
		return
	_selected_skill_id = _skill_ids[index]
	_refresh_detail()

func _emit_and_refresh() -> void:
	draft_changed.emit(_draft)
	_refresh_all()

func _small_button(text: String, callback: Callable) -> Button:
	var button := UIFactory.button(text, callback, &"NoxChoiceButton")
	button.custom_minimum_size.y = 38
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button
