class_name InvestigatorCreationScreen
extends VBoxContainer

signal draft_changed(draft: Dictionary)
signal creation_confirmed(draft: Dictionary)
signal cancel_requested

const STAGES := [
	"basic_info",
	"attributes",
	"occupation",
	"occupation_skills",
	"occupation_points",
	"interest_points",
	"review"
]
const STAGE_LABELS := [
	"基本情報",
	"能力値",
	"職業",
	"職業技能",
	"職業ポイント",
	"興味ポイント",
	"最終確認"
]

var _service: InvestigatorCreationService
var _draft: Dictionary
var _mobile: bool
var _attribute_roll_callback: Callable
var _allow_unused: bool
var _message: Label
var _content: VBoxContainer
var _unused_overlay: ColorRect

func setup(
		service: InvestigatorCreationService,
		draft: Dictionary,
		mobile: bool,
		attribute_roll_callback: Callable = Callable(),
		allow_unused: bool = false
	) -> void:
	_service = service
	_draft = draft if not draft.is_empty() else service.new_draft()
	_mobile = mobile
	_attribute_roll_callback = attribute_roll_callback
	_allow_unused = allow_unused
	if str(_draft.get("stage", "")) not in STAGES:
		_draft["stage"] = "basic_info"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UIPalette.SPACE_SM)
	_build_shell()

func current_draft() -> Dictionary:
	return _draft

func uses_mobile_layout() -> bool:
	return _mobile

func show_stage(stage: String) -> void:
	if stage in STAGES:
		_change_stage(stage)

func _exit_tree() -> void:
	_dismiss_unused_overlay()

func _build_shell() -> void:
	for child in get_children():
		child.queue_free()
	var title_row := HBoxContainer.new()
	var title_stack := VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 0)
	title_stack.add_child(UIFactory.label(
		"Investigator Record", &"NoxLatinTitle", false
	))
	title_stack.add_child(UIFactory.label(
		"探索者作成", &"NoxCaptionLabel", false
	))
	title_row.add_child(title_stack)
	var title_spacer := Control.new()
	title_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_spacer)
	if not _mobile:
		title_row.add_child(UIFactory.label(
			"NOX ARCHIVE　／　PERSONNEL FILE",
			&"NoxLatinCaption",
			false
		))
	add_child(title_row)
	add_child(UIFactory.label(
		"怪異に名前や記憶を書き換えられても帰還できるよう、出発前のあなたをノクスの台帳へ固定します。能力・職業・技能は、この世界に自分をつなぎ止める記録です。",
		&"NoxCaptionLabel"
	))

	add_child(_build_progress())
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(_content)
	_build_stage()

func _build_progress() -> Control:
	if _mobile:
		var mobile_progress := VBoxContainer.new()
		var index := STAGES.find(str(_draft.get("stage", "basic_info")))
		mobile_progress.add_child(UIFactory.label(
			"STEP %d / %d　%s" % [index + 1, STAGES.size(), STAGE_LABELS[index]],
			&"NoxSectionLabel",
			false
		))
		var progress := ProgressBar.new()
		progress.min_value = 0
		progress.max_value = STAGES.size()
		progress.value = index + 1
		progress.show_percentage = false
		progress.custom_minimum_size.y = 3
		mobile_progress.add_child(progress)
		return mobile_progress
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	var current_index := STAGES.find(str(_draft.get("stage", "basic_info")))
	for index in STAGES.size():
		var variation := &"NoxSectionLabel" if index == current_index else &"NoxCaptionLabel"
		row.add_child(UIFactory.label(
			"%02d　%s" % [index + 1, STAGE_LABELS[index]],
			variation,
			false
		))
	return row

func _build_stage() -> void:
	match str(_draft.get("stage", "basic_info")):
		"basic_info":
			_build_basic_info()
		"attributes":
			_build_attributes()
		"occupation":
			_build_occupation()
		"occupation_skills":
			_build_occupation_skills()
		"occupation_points":
			_build_allocation(InvestigatorCreationService.OCCUPATION_KIND)
		"interest_points":
			_build_allocation(InvestigatorCreationService.INTEREST_KIND)
		"review":
			_build_review()

func _build_basic_info() -> void:
	_add_stage_heading(
		"基本情報",
		"調査記録に残す名前と年齢を入力してください。入力内容は途中保存されます。"
	)
	var panel_content := UIFactory.panel_content(&"NoxDialoguePanel")
	var panel := UIFactory.panel_from_content(panel_content)
	panel.custom_minimum_size.x = 320
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(panel)
	panel_content.add_child(UIFactory.label("探索者名", &"NoxSectionLabel", false))
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "名前"
	name_edit.max_length = 30
	name_edit.text = str(_draft.get("name", ""))
	name_edit.text_changed.connect(func(value: String) -> void:
		_draft["name"] = value
		_emit_change()
	)
	panel_content.add_child(name_edit)
	panel_content.add_child(UIFactory.label("年齢", &"NoxSectionLabel", false))
	var age := SpinBox.new()
	age.min_value = 15
	age.max_value = 99
	age.value = int(_draft.get("age", 28))
	age.value_changed.connect(func(value: float) -> void:
		_draft["age"] = int(value)
		_emit_change()
	)
	panel_content.add_child(age)
	_message = UIFactory.label("", &"NoxCaptionLabel")
	panel_content.add_child(_message)
	_add_navigation(func() -> void:
		cancel_requested.emit()
	, func() -> void:
		if str(_draft.get("name", "")).strip_edges().is_empty():
			_message.text = "探索者名を入力してください。"
			return
		_change_stage("attributes")
	)

func _build_attributes() -> void:
	_add_stage_heading(
		"能力値",
		"能力値セットは最大5回生成できます。採用する1組を選んでください。"
	)
	var layout: BoxContainer = VBoxContainer.new() if _mobile else HBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	_content.add_child(layout)
	var controls_content := UIFactory.panel_content(&"NoxDialoguePanel")
	var controls_panel := UIFactory.panel_from_content(controls_content)
	controls_panel.custom_minimum_size.x = 300
	layout.add_child(controls_panel)
	var attribute_sets: Array = _draft.get("attribute_sets", [])
	var count_label := UIFactory.label(
		"生成済み %d / 5" % attribute_sets.size(), &"NoxValueLabel", false
	)
	controls_content.add_child(count_label)
	var roll_button := UIFactory.button(
		"能力値セットを生成",
		_generate_attribute_set,
		&"NoxChoiceButton",
		attribute_sets.size() >= 5
	)
	controls_content.add_child(roll_button)
	controls_content.add_child(UIFactory.label(
		"職業技能ポイントは EDU×20、興味ポイントは INT×10 です。",
		&"NoxCaptionLabel"
	))

	var list_content := UIFactory.panel_content(&"NoxDialoguePanel")
	var list_panel := UIFactory.panel_from_content(list_content)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(list_panel)
	if attribute_sets.is_empty():
		list_content.add_child(UIFactory.label(
			"まだ能力値セットがありません。", &"NoxBodyLabel"
		))
	else:
		var selected_index := int(_draft.get("selected_attribute_index", -1))
		for index in attribute_sets.size():
			var attributes: Dictionary = attribute_sets[index]
			var selected := index == selected_index
			var button := UIFactory.button(
				("%s SET %d　%s" % [
					"◆" if selected else "◇",
					index + 1,
					_format_attributes(attributes)
				]),
				_select_attribute_set.bind(index),
				&"NoxMenuButton"
			)
			list_content.add_child(button)
			if selected:
				list_content.add_child(UIFactory.label(
					_format_attribute_detail(attributes), &"NoxCaptionLabel"
				))
	_message = UIFactory.label("", &"NoxCaptionLabel")
	_content.add_child(_message)
	_add_navigation(func() -> void:
		_change_stage("basic_info")
	, func() -> void:
		if _draft.get("attributes", {}).is_empty():
			_message.text = "能力値セットを生成し、1組選択してください。"
			return
		_change_stage("occupation")
	)

func _generate_attribute_set() -> void:
	var sets: Array = _draft.get("attribute_sets", [])
	if sets.size() >= 5:
		return
	if not _attribute_roll_callback.is_valid():
		return
	var generated: Dictionary = _attribute_roll_callback.call()
	sets.append(generated)
	_draft["attribute_sets"] = sets
	if int(_draft.get("selected_attribute_index", -1)) < 0:
		_draft["selected_attribute_index"] = 0
		_draft["attributes"] = sets[0].duplicate(true)
	_emit_change()
	_build_shell()

func _select_attribute_set(index: int) -> void:
	var sets: Array = _draft.get("attribute_sets", [])
	if index < 0 or index >= sets.size():
		return
	var attributes: Dictionary = sets[index]
	_draft["selected_attribute_index"] = index
	_draft["attributes"] = attributes.duplicate(true)
	_emit_change()
	_build_shell()

func _build_occupation() -> void:
	_add_stage_heading(
		"職業",
		"固定技能と選択枠は職業データから構成されます。職業ごとのコード分岐はありません。"
	)
	var selected_id := str(_draft.get("occupation_id", ""))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	for occupation in _service.occupations:
		var occupation_id := str(occupation.get("occupation_id", ""))
		var selected := occupation_id == selected_id
		var button := UIFactory.button(
			"%s %s　—　%s" % [
				"◆" if selected else "◇",
				occupation.get("display_name", occupation_id),
				occupation.get("description", "")
			],
			_request_occupation_change.bind(occupation_id),
			&"NoxMenuButton"
		)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(button)
	_content.add_child(UIFactory.scroll_for(list, 390 if not _mobile else 470))
	_message = UIFactory.label("", &"NoxCaptionLabel")
	_content.add_child(_message)
	_add_navigation(func() -> void:
		_change_stage("attributes")
	, func() -> void:
		if str(_draft.get("occupation_id", "")).is_empty():
			_message.text = "職業を選択してください。"
			return
		_change_stage("occupation_skills")
	)

func _request_occupation_change(occupation_id: String) -> void:
	var current := str(_draft.get("occupation_id", ""))
	var has_allocations := (
		_service.points_used(_draft, InvestigatorCreationService.OCCUPATION_KIND) > 0
		or _service.points_used(_draft, InvestigatorCreationService.INTEREST_KIND) > 0
	)
	if not current.is_empty() and current != occupation_id and has_allocations:
		var dialog := ConfirmationDialog.new()
		dialog.title = "職業の変更"
		dialog.dialog_text = "職業を変更すると、選択済み技能とすべての配分をリセットします。"
		dialog.ok_button_text = "変更する"
		dialog.cancel_button_text = "戻る"
		add_child(dialog)
		dialog.confirmed.connect(func() -> void:
			_apply_occupation(occupation_id)
			dialog.queue_free()
		)
		dialog.canceled.connect(dialog.queue_free)
		dialog.popup_centered(Vector2i(560, 240))
	else:
		_apply_occupation(occupation_id)

func _apply_occupation(occupation_id: String) -> void:
	_service.set_occupation(_draft, occupation_id)
	_emit_change()
	_build_shell()

func _build_occupation_skills() -> void:
	var occupation := _service.get_occupation(str(_draft.get("occupation_id", "")))
	_add_stage_heading(
		"職業技能の選択",
		"%s　—　%s" % [
			occupation.get("display_name", ""),
			occupation.get("description", "")
		]
	)
	var fixed_names: PackedStringArray = []
	for skill_id_value in occupation.get("occupation_skill_ids", []):
		var skill := _service.catalog.get_skill(str(skill_id_value))
		fixed_names.append(str(skill.get("display_name", skill_id_value)))
	_content.add_child(UIFactory.label(
		"固定職業技能　%s" % (
			"なし" if fixed_names.is_empty() else "／".join(fixed_names)
		),
		&"NoxBodyLabel"
	))

	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	var groups: Array = occupation.get("selectable_skill_groups", [])
	for group_index in groups.size():
		var group: Dictionary = groups[group_index]
		var selected: Array = _draft.get("occupation_group_selections", {}).get(
			str(group_index), []
		)
		var group_box := VBoxContainer.new()
		group_box.add_child(UIFactory.label(
			"選択枠 %d　以下から%d個（%d / %d）" % [
				group_index + 1,
				int(group.get("count", 0)),
				selected.size(),
				int(group.get("count", 0))
			],
			&"NoxSectionLabel",
			false
		))
		var grid := GridContainer.new()
		grid.columns = 2 if _mobile else 4
		for skill_id_value in group.get("skill_ids", []):
			var skill_id := str(skill_id_value)
			var skill := _service.catalog.get_skill(skill_id)
			var check := CheckButton.new()
			check.text = str(skill.get("display_name", skill_id))
			check.button_pressed = skill_id in selected
			check.toggled.connect(func(pressed: bool) -> void:
				_toggle_group_skill(group_index, skill_id, pressed)
			)
			grid.add_child(check)
		group_box.add_child(grid)
		choices.add_child(group_box)
	var free_needed := int(occupation.get("free_choice_count", 0))
	if free_needed > 0:
		var free_selected: Array = _draft.get("occupation_free_selections", [])
		var free_box := VBoxContainer.new()
		free_box.add_child(UIFactory.label(
			"自由選択　通常技能から%d個（%d / %d）" % [
				free_needed, free_selected.size(), free_needed
			],
			&"NoxSectionLabel",
			false
		))
		var free_grid := GridContainer.new()
		free_grid.columns = 2 if _mobile else 5
		for skill in _service.catalog.normal_allocatable_skills():
			var skill_id := str(skill.get("skill_id", ""))
			var check := CheckButton.new()
			check.text = str(skill.get("display_name", skill_id))
			check.button_pressed = skill_id in free_selected
			check.toggled.connect(func(pressed: bool) -> void:
				_toggle_free_skill(skill_id, pressed)
			)
			free_grid.add_child(check)
		free_box.add_child(free_grid)
		choices.add_child(free_box)
	if groups.is_empty() and free_needed == 0:
		choices.add_child(UIFactory.label(
			"この職業には選択枠がありません。固定技能を確認して進んでください。",
			&"NoxCaptionLabel"
		))
	_content.add_child(UIFactory.scroll_for(choices, 330))
	var auto_select := UIFactory.button(
		"推奨構成で選択枠を埋める",
		_auto_select_occupation_skills,
		&"NoxChoiceButton"
	)
	auto_select.custom_minimum_size.y = 40
	_content.add_child(auto_select)
	_message = UIFactory.label("", &"NoxCaptionLabel")
	_content.add_child(_message)
	_add_navigation(func() -> void:
		_change_stage("occupation")
	, func() -> void:
		var errors := _service.occupation_selection_errors(_draft)
		if not errors.is_empty():
			_message.text = "\n".join(errors)
			return
		_change_stage("occupation_points")
	)

func _auto_select_occupation_skills() -> void:
	_service.auto_select_occupation_skills(_draft)
	_emit_change()
	_build_shell()

func _toggle_group_skill(group_index: int, skill_id: String, pressed: bool) -> void:
	var selections: Array = _draft.get("occupation_group_selections", {}).get(
		str(group_index), []
	).duplicate()
	var occupation := _service.get_occupation(str(_draft.get("occupation_id", "")))
	var group: Dictionary = occupation.get("selectable_skill_groups", [])[group_index]
	var needed := int(group.get("count", 0))
	if pressed and skill_id not in selections and selections.size() < needed:
		selections.append(skill_id)
	elif not pressed:
		selections.erase(skill_id)
	_service.set_group_selection(_draft, group_index, selections)
	_emit_change()
	_build_shell()

func _toggle_free_skill(skill_id: String, pressed: bool) -> void:
	var selections: Array = _draft.get("occupation_free_selections", []).duplicate()
	var occupation := _service.get_occupation(str(_draft.get("occupation_id", "")))
	var needed := int(occupation.get("free_choice_count", 0))
	if pressed and skill_id not in selections and selections.size() < needed:
		selections.append(skill_id)
	elif not pressed:
		selections.erase(skill_id)
	_service.set_free_selections(_draft, selections)
	_emit_change()
	_build_shell()

func _build_allocation(kind: String) -> void:
	var total := (
		InvestigatorCreationService.occupation_point_total(
			_draft.get("attributes", {})
		)
		if kind == InvestigatorCreationService.OCCUPATION_KIND
		else InvestigatorCreationService.interest_point_total(
			_draft.get("attributes", {})
		)
	)
	_add_stage_heading(
		"職業技能ポイントの割り振り"
		if kind == InvestigatorCreationService.OCCUPATION_KIND
		else "興味ポイントの割り振り",
		(
			"EDU×20 = %d。選択した職業技能だけに配分できます。" % total
			if kind == InvestigatorCreationService.OCCUPATION_KIND
			else "INT×10 = %d。クトゥルフ神話を除く通常技能へ配分できます。" % total
		)
	)
	var editor := SkillAllocationEditor.new()
	editor.setup(_service, _draft, kind, _mobile)
	editor.draft_changed.connect(func(draft: Dictionary) -> void:
		_draft = draft
		_emit_change()
	)
	_content.add_child(editor)
	_message = UIFactory.label("", &"NoxCaptionLabel")
	_content.add_child(_message)
	_add_navigation(func() -> void:
		_change_stage(
			"occupation_skills"
			if kind == InvestigatorCreationService.OCCUPATION_KIND
			else "occupation_points"
		)
	, func() -> void:
		_change_stage(
			"interest_points"
			if kind == InvestigatorCreationService.OCCUPATION_KIND
			else "review"
		)
	)

func _build_review() -> void:
	_add_stage_heading(
		"最終確認",
		"探索者の記録を確認してください。確定後も、成長による技能上昇は内訳へ記録されます。"
	)
	var occupation := _service.get_occupation(str(_draft.get("occupation_id", "")))
	var attributes: Dictionary = _draft.get("attributes", {})
	var occupation_total := InvestigatorCreationService.occupation_point_total(attributes)
	var interest_total := InvestigatorCreationService.interest_point_total(attributes)
	var occupation_used := _service.points_used(
		_draft, InvestigatorCreationService.OCCUPATION_KIND
	)
	var interest_used := _service.points_used(
		_draft, InvestigatorCreationService.INTEREST_KIND
	)
	var overview_content := UIFactory.panel_content(&"NoxDialoguePanel")
	var overview_panel := UIFactory.panel_from_content(overview_content)
	_content.add_child(overview_panel)
	overview_content.add_child(UIFactory.label(
		"%s　／　%s　／　%d歳" % [
			_draft.get("name", ""),
			occupation.get("display_name", ""),
			int(_draft.get("age", 28))
		],
		&"NoxNameLabel"
	))
	overview_content.add_child(UIFactory.label(
		_format_attributes(attributes), &"NoxBodyLabel"
	))
	overview_content.add_child(UIFactory.label(
		"HP %d　SAN %d　MP %d　｜　Idea %d　Luck %d　Knowledge %d" % [
			ceili(float(int(attributes.get("CON", 0)) + int(attributes.get("SIZ", 0))) / 2.0),
			int(attributes.get("POW", 0)) * 5,
			int(attributes.get("POW", 0)),
			int(attributes.get("INT", 0)) * 5,
			int(attributes.get("POW", 0)) * 5,
			int(attributes.get("EDU", 0)) * 5
		],
		&"NoxValueLabel"
	))
	overview_content.add_child(UIFactory.label(
		"職業ポイント %d / %d　｜　興味ポイント %d / %d" % [
			occupation_used, occupation_total, interest_used, interest_total
		],
		&"NoxBodyLabel"
	))

	var selected_names: PackedStringArray = []
	for skill_id in _service.occupation_skill_ids(_draft):
		selected_names.append(str(_service.catalog.get_skill(skill_id).get(
			"display_name", skill_id
		)))
	overview_content.add_child(UIFactory.label(
		"職業技能　%s" % "／".join(selected_names), &"NoxCaptionLabel"
	))

	var skill_lines: PackedStringArray = []
	for category in _service.catalog.categories:
		var category_id := str(category.get("category_id", ""))
		var category_parts: PackedStringArray = []
		for skill in _service.catalog.skills:
			if str(skill.get("category", "")) != category_id:
				continue
			var skill_id := str(skill.get("skill_id", ""))
			category_parts.append("%s %d" % [
				skill.get("display_name", skill_id),
				_service.final_value(_draft, skill_id)
			])
		if not category_parts.is_empty():
			skill_lines.append("%s　%s" % [
				category.get("display_name", category_id),
				"　／　".join(category_parts)
			])
	var skills_label := UIFactory.label(
		"\n".join(skill_lines), &"NoxCaptionLabel"
	)
	_content.add_child(UIFactory.scroll_for(skills_label, 240))

	var errors := _service.validation_errors(_draft, false)
	_message = UIFactory.label(
		"上限超過なし。すべての作成値は技能定義から検証されています。"
		if errors.is_empty()
		else "\n".join(errors),
		&"NoxCaptionLabel"
	)
	_content.add_child(_message)
	_add_navigation(func() -> void:
		_change_stage("interest_points")
	, _attempt_confirm, "探索者を確定")

func _attempt_confirm() -> void:
	var structural_errors := _service.validation_errors(_draft, true)
	if not structural_errors.is_empty():
		_message.text = "\n".join(structural_errors)
		return
	var occupation_remaining := _service.points_remaining(
		_draft, InvestigatorCreationService.OCCUPATION_KIND
	)
	var interest_remaining := _service.points_remaining(
		_draft, InvestigatorCreationService.INTEREST_KIND
	)
	if occupation_remaining <= 0 and interest_remaining <= 0:
		creation_confirmed.emit(_draft)
		return
	_show_unused_points_overlay(occupation_remaining, interest_remaining)

func _show_unused_points_overlay(
		occupation_remaining: int,
		interest_remaining: int
	) -> void:
	_dismiss_unused_overlay()
	_unused_overlay = ColorRect.new()
	_unused_overlay.name = "UnusedPointsOverlay"
	_unused_overlay.color = UIPalette.NOX_INK
	_unused_overlay.color.a = 0.78
	_unused_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_unused_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().root.add_child(_unused_overlay)
	_unused_overlay.theme = _find_inherited_theme()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_unused_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"NoxDialoguePanel"
	panel.custom_minimum_size = Vector2(
		360 if _mobile else 620,
		260
	)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	panel.add_child(content)
	content.add_child(UIFactory.label("未使用ポイント", &"NoxNameLabel", false))
	content.add_child(UIFactory.label(
		"職業技能ポイントが%dポイント残っています。\n興味ポイントが%dポイント残っています。" % [
			occupation_remaining, interest_remaining
		],
		&"NoxBodyLabel"
	))
	var buttons: BoxContainer = (
		VBoxContainer.new() if _mobile else HBoxContainer.new()
	)
	buttons.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	content.add_child(buttons)
	buttons.add_child(UIFactory.button(
		"割り振りへ戻る",
		_return_from_unused.bind(occupation_remaining),
		&"BackButton"
	))
	buttons.add_child(UIFactory.button(
		"自動配分する",
		_auto_fill_unused.bind(occupation_remaining, interest_remaining),
		&"NoxChoiceButton"
	))
	if _allow_unused:
		buttons.add_child(UIFactory.button(
			"残したまま確定する",
			_confirm_with_unused,
			&"NoxChoiceButton"
		))

func _return_from_unused(occupation_remaining: int) -> void:
	_dismiss_unused_overlay()
	_change_stage(
		"occupation_points" if occupation_remaining > 0 else "interest_points"
	)

func _auto_fill_unused(
		occupation_remaining: int,
		interest_remaining: int
	) -> void:
	if occupation_remaining > 0:
		_service.auto_distribute(
			_draft, InvestigatorCreationService.OCCUPATION_KIND
		)
	if interest_remaining > 0:
		_service.auto_distribute(
			_draft, InvestigatorCreationService.INTEREST_KIND
		)
	_emit_change()
	_dismiss_unused_overlay()
	_build_shell()

func _confirm_with_unused() -> void:
	_dismiss_unused_overlay()
	creation_confirmed.emit(_draft)

func _dismiss_unused_overlay() -> void:
	if is_instance_valid(_unused_overlay):
		_unused_overlay.queue_free()
	_unused_overlay = null

func _find_inherited_theme() -> Theme:
	var current: Control = self
	while current != null:
		if current.theme != null:
			return current.theme
		current = current.get_parent_control()
	return null

func _add_stage_heading(title: String, description: String) -> void:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	stack.add_child(UIFactory.label(title, &"NoxHubTitle", false))
	stack.add_child(UIFactory.label(description, &"NoxCaptionLabel"))
	_content.add_child(stack)

func _add_navigation(
		back_callback: Callable,
		next_callback: Callable,
		next_label: String = "次へ"
	) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	var back := UIFactory.button("一つ前へ戻る", back_callback, &"BackButton")
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	var next := UIFactory.button(next_label, next_callback, &"NoxChoiceButton")
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(next)
	_content.add_child(row)

func _change_stage(stage: String) -> void:
	_draft["stage"] = stage
	_emit_change()
	_build_shell()

func _emit_change() -> void:
	_draft["updated_at"] = ModelFactory.now_iso()
	draft_changed.emit(_draft)

func _format_attributes(attributes: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in ["STR", "CON", "POW", "DEX", "APP", "SIZ", "INT", "EDU"]:
		parts.append("%s %d" % [key, int(attributes.get(key, 0))])
	return "　".join(parts)

func _format_attribute_detail(attributes: Dictionary) -> String:
	var hp := ceili(float(
		int(attributes.get("CON", 0)) + int(attributes.get("SIZ", 0))
	) / 2.0)
	return "HP %d　SAN %d　MP %d　｜　職業 %d　興味 %d" % [
		hp,
		int(attributes.get("POW", 0)) * 5,
		int(attributes.get("POW", 0)),
		InvestigatorCreationService.occupation_point_total(attributes),
		InvestigatorCreationService.interest_point_total(attributes)
	]
