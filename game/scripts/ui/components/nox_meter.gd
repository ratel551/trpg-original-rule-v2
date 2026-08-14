class_name NoxMeter
extends VBoxContainer


func setup(
	label_text: String,
	current_value: int,
	maximum_value: int,
	variation: StringName
	) -> void:
	for child in get_children():
		child.queue_free()
	add_theme_constant_override("separation", 3)

	var header := HBoxContainer.new()
	header.add_child(UIFactory.label(
		label_text,
		&"NoxCaptionLabel",
		false
	))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	header.add_child(UIFactory.label(
		"%d / %d" % [current_value, maximum_value],
		&"NoxValueLabel",
		false
	))
	add_child(header)

	var bar := ProgressBar.new()
	bar.theme_type_variation = variation
	bar.custom_minimum_size.y = 3
	bar.show_percentage = false
	bar.max_value = max(1, maximum_value)
	bar.value = clampi(current_value, 0, maximum_value)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
