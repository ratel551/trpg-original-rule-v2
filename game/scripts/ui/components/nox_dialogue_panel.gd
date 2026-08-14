class_name NoxDialoguePanel
extends VBoxContainer


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)


func setup(
	speaker: String,
	line: String,
	description: String = "",
	portrait_mode = NoxPortrait.Mode.NORMAL,
	mobile: bool = false,
	compact: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	NoxPortrait.add_above_dialogue(
		self,
		portrait_mode,
		mobile,
		compact
	)

	var dialogue_window := PanelContainer.new()
	dialogue_window.theme_type_variation = &"NoxDialoguePanel"
	dialogue_window.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(dialogue_window)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", UIPalette.SPACE_XS)
	dialogue_window.add_child(content)
	content.add_child(UIFactory.label(speaker, &"NoxSectionLabel"))
	content.add_child(UIFactory.label(
		line,
		&"NoxCaptionLabel" if compact else &"NoxDialogueLabel"
	))
	if not description.is_empty():
		content.add_child(UIFactory.label(description, &"NoxCaptionLabel"))
