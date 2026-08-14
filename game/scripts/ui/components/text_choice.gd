class_name TextChoice
extends Button

const TEXT_RULE := &"choice"

func setup(index: int, label_text: String, callback: Callable, disabled_value: bool = false, quiet: bool = false) -> void:
	theme_type_variation = &"ArchiveTextChoice"
	if not quiet:
		FormalUIAssets.apply_choice(self)
	var mobile := DisplayServer.window_get_size().x < UIPalette.BREAKPOINT_MOBILE
	var definition := FormalTypography.rule(TEXT_RULE, mobile)
	var safe: Vector4 = definition.get("safe", Vector4.ZERO)
	custom_minimum_size.y = float(definition.get("font_size", 20)) * 2.0 + safe.y + safe.w
	text = "%d.  %s" % [index, label_text]
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	FormalTypography.configure_button(self, TEXT_RULE, mobile)
	disabled = disabled_value
	pressed.connect(callback)
