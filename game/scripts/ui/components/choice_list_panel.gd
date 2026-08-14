class_name ChoiceListPanel
extends PanelContainer

signal choice_requested(choice_id: String)

var _buttons: Array[Button] = []
var _choice_ids: Array[String] = []
var _initially_disabled: Array[bool] = []
var _locked := false

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	if not _buttons.is_empty():
		_buttons[0].grab_focus()

func setup(
	choices: Array,
	compact: bool = false,
	cinematic: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	_buttons.clear()
	_choice_ids.clear()
	_initially_disabled.clear()
	_locked = false
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	add_child(content)
	if not cinematic:
		content.add_child(UIFactory.section_label(
			"ACTIONS  /  1–9で選択"
		))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", UIPalette.SPACE_SM)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var index := 0
	for choice_value in choices:
		if not choice_value is Dictionary:
			continue
		var choice: Dictionary = choice_value
		var choice_id := str(choice.get("choice_id", ""))
		var enabled := bool(choice.get("enabled", true))
		var reason := str(
			choice.get(
				"disabled_reason",
				choice.get("disabled_reason", "条件を満たしていません")
			)
		)
		var label_text := str(choice.get("label", "行動する"))
		var success_display := str(choice.get("success_display", "")).strip_edges()
		if not success_display.is_empty():
			label_text += "\n    %s" % success_display
		var prefix := "%d  " % (index + 1) if index < 9 else "   "
		if not enabled and not reason.is_empty():
			label_text += "\n    利用不可：%s" % reason
		var variation: StringName = (
			&"NoxDangerChoiceButton"
			if _looks_dangerous(label_text)
			else &"NoxChoiceButton"
		)
		var button: Button
		if cinematic:
			button = TextChoice.new()
			button.setup(index + 1, label_text, func() -> void: _request(choice_id), not enabled, true)
		else:
			button = UIFactory.button(prefix + label_text, func() -> void: _request(choice_id), variation, not enabled)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if cinematic:
			button.custom_minimum_size.y = 70 if compact else 74
		if not cinematic: button.add_theme_font_size_override("font_size", 19)
		if not enabled:
			button.tooltip_text = reason
		elif not str(choice.get("success_detail", "")).is_empty():
			button.tooltip_text = str(choice.get("success_detail", ""))
		button.mouse_entered.connect(func() -> void:
			UISoundHooks.new().request(UISoundHooks.CHOICE_HOVER)
		)
		list.add_child(button)
		_buttons.append(button)
		_choice_ids.append(choice_id)
		_initially_disabled.append(not enabled)
		index += 1
	var scroll_height := 250.0 if compact else 220.0
	if cinematic:
		scroll_height = minf(230.0, maxf(96.0, index * 50.0))
	content.add_child(UIFactory.scroll_for(list, scroll_height))

func activate_number(number: int) -> bool:
	var index := number - 1
	if (
		index < 0
		or index >= _buttons.size()
		or _buttons[index].disabled
		or _locked
	):
		return false
	_buttons[index].pressed.emit()
	return true

func focus_relative(direction: int) -> bool:
	if _buttons.is_empty():
		return false
	var current := -1
	for index in _buttons.size():
		if _buttons[index].has_focus():
			current = index
			break
	var next := clampi(
		(current if current >= 0 else 0) + direction,
		0,
		_buttons.size() - 1
	)
	_buttons[next].grab_focus()
	return true

func unlock() -> void:
	_locked = false
	for index in _buttons.size():
		_buttons[index].disabled = _initially_disabled[index]


func lock() -> void:
	_locked = true
	for button in _buttons:
		button.disabled = true

func _request(choice_id: String) -> void:
	if _locked:
		return
	_locked = true
	for button in _buttons:
		button.disabled = true
	choice_requested.emit(choice_id)

static func _looks_dangerous(text: String) -> bool:
	for warning_word in [
		"消える", "留まる", "残り続ける", "従う", "取り込まれる",
		"永遠", "警告を無視"
	]:
		if warning_word in text:
			return true
	return false
