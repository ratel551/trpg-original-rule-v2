class_name OriginalReturnRewardPanel
extends VBoxContainer

signal reward_se_requested(hook_id: String)

var _revealed: Array[CanvasItem] = []
var _reveal_tween: Tween


func setup(result: Dictionary, growth_gained: int, mobile_override: Variant = null) -> void:
	name = "OriginalReturnRewardPanel"
	add_theme_constant_override("separation", UIPalette.SPACE_SM)
	var mobile := (
		DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE
		if mobile_override == null
		else bool(mobile_override)
	)
	if mobile:
		_setup_mobile_legacy(result, growth_gained)
	else:
		_setup_desktop_ledger(result, growth_gained)


func _setup_desktop_ledger(result: Dictionary, growth_gained: int) -> void:
	var lost := bool(result.get("lost", false))
	var reward: Dictionary = result.get("ending_reward", {})
	var relic_reward: Dictionary = result.get("relic_reward", {})
	var ledger := PanelContainer.new()
	ledger.name = "DesktopRewardLedger"
	ledger.custom_minimum_size.x = 1040
	ledger.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ledger_style := StyleBoxFlat.new()
	ledger_style.bg_color = Color(0.82, 0.75, 0.61, 0.20)
	ledger_style.border_width_left = 1
	ledger_style.border_width_top = 1
	ledger_style.border_width_right = 1
	ledger_style.border_width_bottom = 1
	ledger_style.border_color = Color(0.25, 0.20, 0.13, 0.52)
	ledger_style.content_margin_left = 30
	ledger_style.content_margin_top = 18
	ledger_style.content_margin_right = 30
	ledger_style.content_margin_bottom = 20
	ledger.add_theme_stylebox_override("panel", ledger_style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	ledger.add_child(content)
	var heading := _paper_label(
		"LOST RECORD / 喪失報酬" if lost else "FIELD REWARD / 帰還報酬",
		&"ArchiveSectionHeading"
	)
	content.add_child(heading)
	content.add_child(BrassDivider.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UIPalette.SPACE_XL)
	grid.add_theme_constant_override("v_separation", UIPalette.SPACE_SM)
	content.add_child(grid)

	var fragments_before := int(reward.get("fragments_before", reward.get("page_fragments", 0)))
	var fragments_after := int(reward.get("page_fragments", fragments_before))
	var pages_before := int(reward.get("pages_before", reward.get("pages", 0)))
	var pages_after := int(reward.get("pages", pages_before))
	var pages_gained := int(reward.get("pages_gained", maxi(0, pages_after - pages_before)))
	var fragments_gained := int(reward.get(
		"fragments_granted",
		maxi(0, fragments_after - fragments_before + pages_gained * 10)
	))
	_reward_row(grid, "GROWTH POINTS / 成長点", "+%d" % growth_gained)
	_reward_row(grid, "PAGE FRAGMENTS / 頁片", "+%d　（%d → %d）" % [fragments_gained, fragments_before, fragments_after])
	_reward_row(grid, "COMPLETED PAGES / 完成頁", "+%d　（%d → %d）" % [pages_gained, pages_before, pages_after])
	var relic_text := "なし"
	if bool(relic_reward.get("applied", false)):
		var relic: Dictionary = relic_reward.get("relic", {})
		relic_text = "%s　［%s］" % [
			str(relic.get("display_name", "未知の遺物")),
			str(relic.get("rarity", "N"))
		]
	elif bool(relic_reward.get("duplicate", false)):
		relic_text = "獲得済み（重複なし）"
	_reward_row(grid, "RELIC / 遺物", relic_text)
	_reward_row(grid, "SPECIAL REWARD / 特別報酬", _special_reward_text(result))
	_add_reveal(ledger)
	call_deferred("_start_desktop_reveal", pages_gained > 0, bool(relic_reward.get("applied", false)))


func _setup_mobile_legacy(result: Dictionary, growth_gained: int) -> void:
	var lost := bool(result.get("lost", false))
	var reward: Dictionary = result.get("ending_reward", {})
	var relic_reward: Dictionary = result.get("relic_reward", {})
	_add_reveal(UIFactory.label("RETURN RECORD / 帰還" if not lost else "LOST RECORD / 喪失", &"ArchiveSectionHeading", false))
	_add_reveal(UIFactory.label("成長点　+%d" % growth_gained, &"ArchiveTitle", false))
	_add_reveal(BrassDivider.new())
	var fragments_before := int(reward.get("fragments_before", reward.get("page_fragments", 0)))
	var fragments_after := int(reward.get("page_fragments", fragments_before))
	_add_reveal(UIFactory.label("頁片　%d → %d" % [fragments_before, fragments_after], &"ArchiveResourceValue", false))
	if int(reward.get("pages_gained", 0)) > 0:
		_add_reveal(UIFactory.label("―― 頁が復元された ――", &"ArchiveBody"))
		_add_reveal(UIFactory.label("頁　%d → %d" % [int(reward.get("pages_before", 0)), int(reward.get("pages", 0))], &"ArchiveResourceValue", false))
	if bool(relic_reward.get("applied", false)):
		var relic: Dictionary = relic_reward.get("relic", {})
		_add_reveal(BrassDivider.new())
		_add_reveal(UIFactory.label("RELIC / 遺物", &"ArchiveSectionHeading", false))
		var relic_line := HFlowContainer.new()
		relic_line.add_theme_constant_override("separation", UIPalette.SPACE_SM)
		relic_line.add_child(ArchiveMetadataBadge.rarity(relic.get("rarity", "N")))
		var relic_name := UIFactory.label(str(relic.get("display_name", "未知の遺物")), &"ArchiveTitle")
		FormalTypography.configure_label(relic_name, &"item_name", true)
		relic_line.add_child(relic_name)
		_add_reveal(relic_line)
	elif bool(relic_reward.get("duplicate", false)):
		_add_reveal(UIFactory.label("遺物　獲得済みの記録", &"ArchiveMeta"))
	call_deferred("_start_reveal", int(reward.get("pages_gained", 0)) > 0, bool(relic_reward.get("applied", false)))


func _reward_row(grid: GridContainer, title: String, value: String) -> void:
	var title_label := _paper_label(title, &"ArchiveMeta")
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(title_label)
	var value_label := _paper_label(value, &"ArchiveResourceValue")
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value_label.custom_minimum_size.x = 360
	grid.add_child(value_label)


func _paper_label(text_value: String, variation: StringName) -> Label:
	var label := UIFactory.label(text_value, variation, false)
	label.add_theme_color_override("font_color", UIPalette.PARCHMENT_INK_STRONG)
	label.add_theme_color_override("font_outline_color", Color(0.90, 0.82, 0.67, 0.18))
	label.add_theme_constant_override("outline_size", 1)
	return label


func _special_reward_text(result: Dictionary) -> String:
	var direct := str(result.get("special_reward", result.get("ending", {}).get("metadata", {}).get("special_reward", ""))).strip_edges()
	if not direct.is_empty():
		return direct
	var rewards: PackedStringArray = []
	for event_value in result.get("ending_effect_events", []):
		if not event_value is Dictionary or not bool(event_value.get("applied", false)):
			continue
		var event: Dictionary = event_value
		var amount := int(event.get("after", 0)) - int(event.get("before", 0))
		match str(event.get("type", "")):
			"modify_boundary_knowledge": rewards.append("境界知識 %+d" % amount)
			"modify_erosion": rewards.append("侵食 %+d" % amount)
			"add_status": rewards.append("永続状態を獲得")
			"learn_magic": rewards.append("術式を習得")
	return "なし" if rewards.is_empty() else "／".join(rewards)


func settle_immediately() -> void:
	if is_instance_valid(_reveal_tween): _reveal_tween.kill()
	for item in _revealed: item.modulate.a = 1.0


func _add_reveal(item: CanvasItem) -> void:
	item.modulate.a = 0.0
	add_child(item)
	_revealed.append(item)


func _start_reveal(page_restored: bool, relic_gained: bool) -> void:
	_reveal_tween = create_tween()
	for index in _revealed.size():
		var item := _revealed[index]
		_reveal_tween.tween_property(item, "modulate:a", 1.0, 0.18)
		if index == 1: _reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.REWARD_GROWTH))
		if index == 3: _reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.REWARD_FRAGMENT))
	if page_restored: _reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.PAGE_RESTORED))
	if relic_gained: _reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.REWARD_RELIC))


func _start_desktop_reveal(page_restored: bool, relic_gained: bool) -> void:
	_reveal_tween = create_tween()
	for item in _revealed:
		_reveal_tween.tween_property(item, "modulate:a", 1.0, 0.32)
	_reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.REWARD_GROWTH))
	_reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.REWARD_FRAGMENT))
	if page_restored: _reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.PAGE_RESTORED))
	if relic_gained: _reveal_tween.tween_callback(func(): reward_se_requested.emit(UISoundHooks.REWARD_RELIC))
