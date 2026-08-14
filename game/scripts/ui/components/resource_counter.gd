class_name ResourceCounter
extends VBoxContainer

const LABEL_RULE := &"status_label"
const VALUE_RULE := &"resource_label"

func setup(label_text: String, value_text: String, hint: String = "") -> void:
	custom_minimum_size.x = 112
	add_theme_constant_override("separation", 2)
	var mobile := DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE
	var label := UIFactory.label(label_text, &"ArchiveMeta", false)
	FormalTypography.configure_label(label, LABEL_RULE, mobile)
	add_child(label)
	var value := UIFactory.label(value_text, &"ArchiveResourceValue", false)
	FormalTypography.configure_label(value, VALUE_RULE, mobile)
	add_child(value)
	if not hint.is_empty():
		var hint_label := UIFactory.label(hint, &"ArchiveMeta", false)
		FormalTypography.configure_label(hint_label, LABEL_RULE, mobile)
		add_child(hint_label)
