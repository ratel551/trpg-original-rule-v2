class_name ArchiveListRow
extends Button

const TEXT_RULE := &"archive_row"

func setup(title: String, meta: String, callback: Callable, selected: bool = false) -> void:
	theme_type_variation = &"ArchiveListRow"
	FormalUIAssets.apply_archive_row(self)
	var mobile := DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE
	var definition := FormalTypography.rule(TEXT_RULE, mobile)
	var safe: Vector4 = definition.get("safe", Vector4.ZERO)
	custom_minimum_size.y = float(definition.get("font_size", 19)) * 2.0 + safe.y + safe.w
	text = "%s\n%s" % [title, meta]
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	FormalTypography.configure_button(self, TEXT_RULE, mobile)
	button_pressed = selected
	toggle_mode = true
	pressed.connect(callback)
