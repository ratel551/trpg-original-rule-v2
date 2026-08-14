class_name UIFactory
extends RefCounted

static func label(
	text: String,
	variation: StringName = &"",
	autowrap: bool = true
	) -> Label:
	var result := Label.new()
	result.text = text
	result.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART
		if autowrap
		else TextServer.AUTOWRAP_OFF
	)
	if not variation.is_empty():
		result.theme_type_variation = variation
	return result

static func button(
	text: String,
	callback: Callable,
	variation: StringName = &"",
	disabled: bool = false
	) -> Button:
	var result := Button.new()
	result.text = text
	result.disabled = disabled
	result.custom_minimum_size.y = 50
	result.focus_mode = Control.FOCUS_ALL
	if not variation.is_empty():
		result.theme_type_variation = variation
	result.pressed.connect(callback)
	return result

static func panel_content(
	variation: StringName = &"",
	separation: int = UIPalette.SPACE_SM
	) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not variation.is_empty():
		panel.theme_type_variation = variation
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", separation)
	panel.add_child(content)
	return content

static func panel_from_content(content: Control) -> PanelContainer:
	return content.get_parent() as PanelContainer

static func separator() -> HSeparator:
	var result := HSeparator.new()
	result.modulate = UIPalette.BORDER
	return result

static func section_label(text: String) -> Label:
	var result := label(text.to_upper(), &"SectionLabel")
	result.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return result

static func scroll_for(control: Control, minimum_height: float = 0.0) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = minimum_height
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(control)
	return scroll

static func translated_category(category: String) -> String:
	match category:
		"tool":
			return "道具"
		"key_item":
			return "重要品"
		"consumable":
			return "消耗品"
		_:
			return "所持品"

static func public_text(text: String) -> String:
	var result := text.replace("**", "")
	var scene_note := RegEx.new()
	scene_note.compile("[（(]対応シーン[:：][^）)]+[）)]")
	return scene_note.sub(result, "", true).strip_edges()
