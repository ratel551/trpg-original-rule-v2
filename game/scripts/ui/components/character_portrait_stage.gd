class_name CharacterPortraitStage
extends Control

var portrait_row: HBoxContainer


func _init() -> void:
	custom_minimum_size = Vector2.ZERO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1


func setup(
	portraits: Array[Control],
	mobile: bool = false,
	compact: bool = false
	) -> void:
	for child in get_children():
		child.queue_free()
	var portrait_height := 0.0
	for portrait in portraits:
		portrait_height = maxf(
			portrait_height,
			portrait.custom_minimum_size.y
		)
	var overlap := 10.0 if compact else (12.0 if mobile else 18.0)

	var center := CenterContainer.new()
	center.name = "PortraitCenter"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchor(SIDE_LEFT, 0.0)
	center.set_anchor(SIDE_TOP, 0.0)
	center.set_anchor(SIDE_RIGHT, 1.0)
	center.set_anchor(SIDE_BOTTOM, 0.0)
	center.offset_top = -portrait_height + overlap
	center.offset_bottom = overlap
	add_child(center)

	portrait_row = HBoxContainer.new()
	portrait_row.name = "PortraitRow"
	portrait_row.alignment = BoxContainer.ALIGNMENT_CENTER
	portrait_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_row.add_theme_constant_override(
		"separation",
		UIPalette.SPACE_XS if mobile else UIPalette.SPACE_SM
	)
	center.add_child(portrait_row)
	for portrait in portraits:
		portrait.size_flags_vertical = Control.SIZE_SHRINK_END
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait_row.add_child(portrait)


func portrait_count() -> int:
	return portrait_row.get_child_count() if portrait_row != null else 0
