class_name OriginalHubScreen
extends VBoxContainer

signal draw_requested(draw_id: String)

var _first_action: Control


func setup(
	protagonist: Dictionary,
	investigator: Dictionary,
	eligible_draw_count: int,
	callbacks: Dictionary,
	mobile: bool,
	has_active_scenario: bool
	) -> void:
	name = "OriginalHubScreen"
	add_theme_constant_override("separation", UIPalette.SPACE_MD)
	var heading := SectionHeading.new()
	heading.setup("拠点モード / NOX PRIVATE OFFICE", "Nox’s Base")
	add_child(heading)
	if mobile:
		_build_mobile(protagonist, investigator, eligible_draw_count, callbacks, has_active_scenario)
	else:
		_build_desktop(protagonist, investigator, eligible_draw_count, callbacks, has_active_scenario)
	call_deferred("_focus_first")


func _build_desktop(protagonist: Dictionary, investigator: Dictionary, eligible: int, callbacks: Dictionary, active: bool) -> void:
	var columns := HBoxContainer.new()
	columns.custom_minimum_size.y = 620
	columns.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	add_child(columns)

	var navigation_panel := PanelContainer.new()
	navigation_panel.custom_minimum_size.x = 250
	FormalUIAssets.apply_sidebar(navigation_panel, "panel_sidebar_a", 0.72)
	columns.add_child(navigation_panel)
	var navigation := VBoxContainer.new()
	navigation.add_theme_constant_override("separation", 3)
	navigation_panel.add_child(navigation)
	navigation.add_child(UIFactory.label("NOX\n禁書調査事務所", &"NoxLatinTitle"))
	navigation.add_child(BrassDivider.new())
	_add_nav(navigation, "探索を続ける", callbacks.get("continue", Callable()), not active)
	_add_nav(navigation, "記録を選ぶ", callbacks.get("scenarios", Callable()))
	_add_nav(navigation, "魔導書", callbacks.get("grimoire", Callable()))
	_add_nav(navigation, "探索者・成長", callbacks.get("investigator", Callable()), investigator.is_empty())
	_add_nav(navigation, "調査記録", callbacks.get("archive", Callable()))
	_add_nav(navigation, "設定", callbacks.get("settings", Callable()))
	var nav_space := Control.new(); nav_space.size_flags_vertical = Control.SIZE_EXPAND_FILL; navigation.add_child(nav_space)
	_add_nav(navigation, "セーブ", callbacks.get("save", Callable()), investigator.is_empty())
	_add_nav(navigation, "タイトルへ戻る", callbacks.get("title", Callable()))

	var office := VBoxContainer.new()
	office.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	office.alignment = BoxContainer.ALIGNMENT_END
	columns.add_child(office)
	var portrait := NoxPortrait.new(); portrait.setup(NoxPortrait.Mode.NORMAL, false, false)
	portrait.custom_minimum_size = Vector2(455, 510)
	office.add_child(portrait)
	var line := UIFactory.label(_nox_line(protagonist), &"NoxDialogueLabel")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	office.add_child(line)

	var ledger_panel := PanelContainer.new()
	ledger_panel.custom_minimum_size.x = 305
	FormalUIAssets.apply_sidebar(ledger_panel, "panel_sidebar_b", 0.72)
	columns.add_child(ledger_panel)
	var ledger := VBoxContainer.new()
	ledger.add_theme_constant_override("separation", UIPalette.SPACE_MD)
	ledger_panel.add_child(ledger)
	_build_right_ledger(ledger, protagonist, investigator, eligible, callbacks)


func _build_mobile(protagonist: Dictionary, investigator: Dictionary, eligible: int, callbacks: Dictionary, active: bool) -> void:
	var portrait := NoxPortrait.new(); portrait.setup(NoxPortrait.Mode.NORMAL, true, true)
	portrait.custom_minimum_size = Vector2(150, 170)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(portrait)
	var line := UIFactory.label(_nox_line(protagonist), &"NoxDialogueLabel")
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(line)
	var resources := HBoxContainer.new(); resources.add_theme_constant_override("separation", UIPalette.SPACE_MD); add_child(resources)
	_add_resource(resources, "頁片", "%d / 10" % int(protagonist.get("page_fragments", 0)))
	_add_resource(resources, "頁", str(protagonist.get("pages", 0)))
	if not investigator.is_empty():
		var status := StatusInline.new(); status.setup(investigator); add_child(status)
	var menu := VBoxContainer.new(); menu.add_theme_constant_override("separation", 2); add_child(menu)
	_add_nav(menu, "探索を続ける", callbacks.get("continue", Callable()), not active)
	_add_nav(menu, "記録を選ぶ", callbacks.get("scenarios", Callable()))
	_add_nav(menu, "魔導書を開く", callbacks.get("grimoire", Callable()))
	_add_nav(menu, "探索者・成長", callbacks.get("investigator", Callable()), investigator.is_empty())
	_add_nav(menu, "調査記録", callbacks.get("archive", Callable()))
	_add_nav(menu, "設定", callbacks.get("settings", Callable()))


func _build_right_ledger(parent: VBoxContainer, protagonist: Dictionary, investigator: Dictionary, eligible: int, callbacks: Dictionary) -> void:
	var investigator_heading := SectionHeading.new(); investigator_heading.setup("ACTIVE INVESTIGATOR / 探索者"); parent.add_child(investigator_heading)
	if investigator.is_empty():
		parent.add_child(UIFactory.label("活動中の探索者はいません。", &"ArchiveBody"))
	else:
		parent.add_child(UIFactory.label(str(investigator.get("name", "探索者")), &"ArchiveTitle"))
		var status := StatusInline.new(); status.setup(investigator); parent.add_child(status)
	parent.add_child(BrassDivider.new())
	var page_row := HBoxContainer.new(); page_row.add_theme_constant_override("separation", UIPalette.SPACE_LG); parent.add_child(page_row)
	_add_resource(page_row, "頁片", "%d / 10" % int(protagonist.get("page_fragments", 0)), "あと%d片" % (10 - int(protagonist.get("page_fragments", 0))))
	_add_resource(page_row, "復元頁", str(protagonist.get("pages", 0)))
	parent.add_child(BrassDivider.new())
	var objective := SectionHeading.new(); objective.setup("NEXT OBJECTIVE / 次の行動"); parent.add_child(objective)
	parent.add_child(UIFactory.label(_objective(protagonist, eligible), &"ArchiveBody"))
	var open := TextChoice.new(); open.setup(1, "新しい記録を開く", callbacks.get("grimoire", Callable()), int(protagonist.get("pages", 0)) < 1 or eligible < 1); parent.add_child(open)
	var choose := TextChoice.new(); choose.setup(2, "記録を選ぶ", callbacks.get("scenarios", Callable())); parent.add_child(choose)


func _add_nav(parent: Control, label_text: String, callback: Callable, disabled: bool = false) -> void:
	var button := NoxMenuButton.new(); button.setup(label_text, callback, disabled); parent.add_child(button)
	if _first_action == null and not disabled: _first_action = button


func _add_resource(parent: Control, title: String, value: String, hint: String = "") -> void:
	var counter := ResourceCounter.new(); counter.setup(title, value, hint); counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL; parent.add_child(counter)


func _nox_line(protagonist: Dictionary) -> String:
	var fragments := int(protagonist.get("page_fragments", 0)); var pages := int(protagonist.get("pages", 0))
	if pages > 0: return "「頁がある。次の記録を開こうか」"
	if fragments > 0: return "「あと%d片。帰還を重ねれば、頁になる」" % (10 - fragments)
	return "「選んで、踏み込んで、生きて戻る。それが最初の仕事だ」"


func _objective(protagonist: Dictionary, eligible: int) -> String:
	if int(protagonist.get("pages", 0)) > 0 and eligible > 0: return "復元した頁で、新しい事件記録を開ける。"
	var fragments := int(protagonist.get("page_fragments", 0))
	if fragments > 0: return "あと%d片で、ひとつの頁が復元される。" % (10 - fragments)
	return "調査記録を選び、最初の事件から帰還する。"


func _focus_first() -> void:
	if is_instance_valid(_first_action): _first_action.grab_focus()
