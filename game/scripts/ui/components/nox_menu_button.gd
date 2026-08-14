class_name NoxMenuButton
extends Button

const TEXT_RULE := &"navigation"


func setup(
	label_text: String,
	callback: Callable,
	disabled_value: bool = false
	) -> void:
	text = label_text
	theme_type_variation = &"NoxMenuButton"
	FormalUIAssets.apply_navigation(self)
	var safe := FormalTypography.safe_area(TEXT_RULE)
	custom_minimum_size.y = 26.0 + safe.y + safe.w
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	autowrap_mode = TextServer.AUTOWRAP_OFF
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	disabled = disabled_value
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if callback.is_valid():
		pressed.connect(callback)
	resized.connect(_fit_single_line)
	call_deferred("_fit_single_line")


func _fit_single_line() -> void:
	var mobile := size.x < 420.0
	var definition := FormalTypography.rule(TEXT_RULE, mobile)
	set_meta("formal_text_rule", TEXT_RULE)
	var base_size := int(definition.get("font_size", 21))
	var safe: Vector4 = definition.get("safe", Vector4.ZERO)
	var available := maxf(1.0, size.x - safe.x - safe.z)
	var font := get_theme_font("font")
	var selected_size := base_size
	while selected_size > int(definition.get("min", 18)) and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, selected_size).x > available:
		selected_size -= 1
	add_theme_font_size_override("font_size", selected_size)
